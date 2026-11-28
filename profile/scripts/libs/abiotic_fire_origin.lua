-- One cached hidden ranged mesh follows the accepted visual weapon transform.
-- Keeps FPArms parent/socket; restores original absolute flags and local fit on unequip.
-- Native game muzzle sockets/effect emitters now share the visible saved fit.
local M={}
M.FULL_EVERY=0.10 -- V251: seconds between full updates while the light update runs
local function vec(v,keys)
 if not v then return nil end
 local t={};for _,k in ipairs(keys) do local n=tonumber(v[k]);if not n or n~=n or math.abs(n)>1e8 then return nil end;t[k]=n end;return t
end
local xyz={'X','Y','Z'};local pyr={'Pitch','Yaw','Roll'}
local function same(a,b,keys,tolerance)
 if not a or not b then return false end
 for _,k in ipairs(keys) do local delta=a[k]-b[k];if keys==pyr then delta=(delta+180)%360-180 end;if math.abs(delta)>tolerance then return false end end;return true
end
function M.new(d)
 local self={active=nil,updates=0,failures=0,restores=0}
 function self:restore()
  local a=self.active;self.active=nil
  if a and d.valid(a.source) and d.key(d.property(a.source,'AttachParent'))==a.parent
   and (not d.asset or d.asset(a.source)==a.asset) then
   local ok=pcall(function() a.source:SetAbsolute(a.absolute_location,a.absolute_rotation,a.absolute_scale);d.set_relative(a.source,a.location,a.rotation,a.scale) end)
   if ok then self.restores=self.restores+1 else self.failures=self.failures+1 end
  elseif a and d.valid(a.source) then
   -- The game already reparented/dropped this object. Preserve its NEW world pose,
   -- release our absolute flags, and never apply the old equipped local transform.
   local ok=pcall(function()
    local l=vec(d.location(a.source),xyz);local r=vec(d.rotation(a.source),pyr)
    if d.property(a.source,'bAbsoluteLocation')==true and d.property(a.source,'bAbsoluteRotation')==true and d.property(a.source,'bAbsoluteScale')==true then
     a.source:SetAbsolute(a.absolute_location,a.absolute_rotation,a.absolute_scale)
     d.set_pose(a.source,l,r)
    end
   end)
   if not ok then self.failures=self.failures+1 end
  end
 end
 function self:reset() self:restore();self.failed={};self.context_failed=false end
 -- V251: the light update. The full update below makes about thirty reads of
 -- the game every frame a gun is held (0.45 ms a frame in the V249 log). Most
 -- of them cannot change from one frame to the next: is this still the same
 -- world, pawn, gun and mesh, the gun's size, its "absolute" flags, where the
 -- muzzle sits inside the gun. The light update keeps those from the last full
 -- update and reads only what moves with the hand: where the VR gun's muzzle
 -- is now. The full update still runs M.FULL_EVERY seconds, on every frame
 -- while d.precise() says so (around a shot), and at once when anything the
 -- light update checks is not as expected. d.light()==false: always full.
 function self:light_update()
  local a=self.active
  local c=a and a.cache
  if not c or not d.light or not d.clock then return nil end
  local ok_light,light=pcall(d.light)
  if not ok_light or light~=true then return nil end
  if d.precise then local ok_p,p=pcall(d.precise);if not ok_p or p==true then return nil end end
  if d.clock()-c.at>=M.FULL_EVERY then return nil end
  local source,proxy=a.source,c.proxy
  if not d.valid(source) or not d.valid(proxy) then return nil end
  if d.key(d.property(source,'AttachParent'))~=a.parent then return nil end
  local done=false
  local ok=pcall(function()
   local l,r
   if a.socket and c.local_rot and c.local_tip then
    r=vec(d.root_rotation(d.socket_world_rotation(proxy,a.socket),c.local_rot),pyr)
    local target=vec(d.socket_location(proxy,a.socket),xyz)
    if not r or not target then return end
    local tip=c.local_tip
    local offset=d.rotate({X=tip.X*c.scale.X,Y=tip.Y*c.scale.Y,Z=tip.Z*c.scale.Z},r)
    l={X=target.X-offset.X,Y=target.Y-offset.Y,Z=target.Z-offset.Z}
   elseif not a.socket then
    l=vec(d.location(proxy),xyz);r=vec(d.rotation(proxy),pyr)
   end
   if not l or not r then return end
   if not same(l,c.l,xyz,.001) or not same(r,c.r,pyr,.01) then d.set_pose(source,l,r);c.l=l;c.r=r;self.updates=self.updates+1 end
   done=true
  end)
  if ok and done then self.light_updates=(self.light_updates or 0)+1;return true end
  return nil
 end
 function self:update()
  if self:light_update() then return true end
  -- A temporary possession gap must pause without touching cached UObjects or
  -- losing the original absolute flags needed for normal lifecycle restoration.
  if d.allowed then
   local ok,allowed=pcall(d.allowed)
   if not ok or not allowed then return false end
  end
  if self.context_failed then return false end
  local ok_context,proxy,asset,source,_,category=pcall(d.context)
  if not ok_context then self.context_failed=true;self.failures=self.failures+1;self:restore();d.log('FIRE ORIGIN context disabled after error: '..tostring(proxy));return false end
  if not d.valid(proxy) or not d.valid(source) then self:restore();return false end
  -- Scope to actual ranged weapons, excluding tools, items and melee lasers.
  local name=tostring(asset or ''):lower()
  if category~='ranged' and not name:find('/weapons/ranged/',1,true) then self:restore();return false end
  if self.failed[d.key(source)] then return false end
  local a=self.active
  if a and (d.key(a.source)~=d.key(source) or a.proxy~=d.key(proxy) or a.parent~=d.key(d.property(source,'AttachParent'))) then self:restore();a=nil end
  if not a then
   a={source=source,asset=asset,proxy=d.key(proxy),parent=d.key(d.property(source,'AttachParent')),
    location=vec(d.property(source,'RelativeLocation'),xyz),rotation=vec(d.property(source,'RelativeRotation'),pyr),scale=vec(d.property(source,'RelativeScale3D'),xyz),
    absolute_location=d.property(source,'bAbsoluteLocation')==true,absolute_rotation=d.property(source,'bAbsoluteRotation')==true,absolute_scale=d.property(source,'bAbsoluteScale')==true}
   if not a.location or not a.rotation or not a.scale or not a.parent then return false end
   local ok,err=pcall(function() source:SetAbsolute(true,true,true) end)
   if not ok then self.failures=self.failures+1;if not self.failed[d.key(source)] then self.failed[d.key(source)]=true;d.log('FIRE ORIGIN unavailable: '..tostring(err)) end;return false end
   if d.resolve_socket then
    local sok,socket=pcall(d.resolve_socket,proxy);if sok then a.socket=socket end
   end
   if d.on_first then pcall(d.on_first,a,source,proxy,asset) end -- V216: the game's own placement, before it is replaced
   self.active=a;d.log('FIRE ORIGIN: hidden ranged mesh follows current controller-owned visual fit | native_parent_preserved=true | asset='..tostring(asset))
  end
  local ok,err=pcall(function()
   local l=vec(d.location(proxy),xyz);local r=vec(d.rotation(proxy),pyr)
   if not l or not r then error('invalid visible pose') end
   if d.property(source,'bAbsoluteLocation')~=true or d.property(source,'bAbsoluteRotation')~=true or d.property(source,'bAbsoluteScale')~=true then source:SetAbsolute(true,true,true) end
   local current_l=vec(d.location(source),xyz);local current_r=vec(d.rotation(source),pyr)
   local cache_rot,cache_tip=nil,nil
   local raw_scale=d.scale(proxy)
   local scale=vec(raw_scale,xyz);local current_scale=vec(d.scale(source),xyz)
   if scale and not same(scale,current_scale,xyz,.0001) then if d.set_scale then d.set_scale(source,scale) else source:SetRelativeScale3D(raw_scale) end end
   -- Component pivots are not muzzle origins. Match the actual source socket
   -- to the visible barrel, compensating animated/baked socket displacement.
   if a.socket and d.socket_local and d.socket_location and scale then
    if d.root_rotation and d.socket_world_rotation and d.socket_local_rotation then
     local local_rot=d.socket_local_rotation(source,a.socket)
     r=vec(d.root_rotation(d.socket_world_rotation(proxy,a.socket),local_rot),pyr) or r
     -- a plain copy: the game's own struct must not be kept across frames
     local q={X=tonumber(local_rot.X or local_rot.x),Y=tonumber(local_rot.Y or local_rot.y),Z=tonumber(local_rot.Z or local_rot.z),W=tonumber(local_rot.W or local_rot.w)}
     if q.X and q.Y and q.Z and q.W then cache_rot=q end
    end
    local target=vec(d.socket_location(proxy,a.socket),xyz)
    local local_tip=vec(d.socket_local(source,a.socket),xyz)
    cache_tip=local_tip
    if target and local_tip then
     local offset=d.rotate({X=local_tip.X*scale.X,Y=local_tip.Y*scale.Y,Z=local_tip.Z*scale.Z},r)
     l={X=target.X-offset.X,Y=target.Y-offset.Y,Z=target.Z-offset.Z}
    end
   end
   if not same(l,current_l,xyz,.001) or not same(r,current_r,pyr,.01) then d.set_pose(source,l,r);self.updates=self.updates+1 end
   -- V251: what the light update may reuse until the next full update
   a.cache=nil
   if scale and d.clock then a.cache={at=d.clock(),proxy=proxy,scale=scale,l=l,r=r,local_rot=cache_rot,local_tip=cache_tip} end
  end)
  if not ok then self.failures=self.failures+1;if not self.failed[d.key(source)] then self.failed[d.key(source)]=true;d.log('FIRE ORIGIN pose failed: '..tostring(err)) end;self:restore() end
  return ok
 end
 self.failed={}
 return self
end
return M
