-- V214: bullets go where the barrel points.
--
-- Read from the game's own blueprint (Abiotic_PlayerCharacter, "Local Do Ranged
-- Attack"): a bullet is a line from the CAMERA along the forward of a small
-- helper on the camera called AimSwayNode. The gun model plays no part. In VR
-- that is "where your head looks", not where the gun points.
--
-- So the helper is turned, every frame a gun is held, to look from the camera
-- at the point the barrel is aimed at (first thing on the barrel's own line).
-- The game then fires its normal shot (damage, spread, hit effects, multiplayer)
-- and it lands on that point.
--
--   AimSwayRotationCenter  the game's own "rest" turn of the helper: the game
--                          re-applies it (+ its sway) every tick, so it is set too
--   ProjectileSpawnLocation arrows / bolts / rockets start here: moved to the muzzle
--
-- Everything is put back when the gun is put away. No engine calls in the maths.
local M={VERSION='V271'}
M.RANGE=20000      -- cm looked along the barrel
M.FAR=5000         -- cm: aim point when the barrel points at nothing
M.TRACE_HZ=30      -- how often the barrel's line is traced (the point between is reused)
M.NEAR=25          -- cm: closer aim points than this from the camera are not used
M.EPS=0.02         -- degrees: smaller changes are not written
M.RECOIL_MAX=25    -- degrees: the most the game's own recoil may lift the aim

local function unit(v)
 local n=math.sqrt(v.X*v.X+v.Y*v.Y+v.Z*v.Z)
 if n<1e-6 then return nil end
 return {X=v.X/n,Y=v.Y/n,Z=v.Z/n},n
end
-- Unreal rotator (degrees) -> its forward
function M.forward(r)
 local p,y=math.rad(r.Pitch or 0),math.rad(r.Yaw or 0)
 return {X=math.cos(p)*math.cos(y),Y=math.cos(p)*math.sin(y),Z=math.sin(p)}
end
-- Unreal rotator -> quaternion (FRotator::Quaternion)
function M.quat(r)
 local p,y,ro=math.rad(r.Pitch or 0)/2,math.rad(r.Yaw or 0)/2,math.rad(r.Roll or 0)/2
 local sp,cp,sy,cy,sr,cr=math.sin(p),math.cos(p),math.sin(y),math.cos(y),math.sin(ro),math.cos(ro)
 return {X=cr*sp*sy-sr*cp*cy,Y=-cr*sp*cy-sr*cp*sy,Z=cr*cp*sy-sr*sp*cy,W=cr*cp*cy+sr*sp*sy}
end
-- turn v by the inverse of q (world direction -> the parent's own space)
function M.unrotate(q,v)
 local x,y,z,w=-q.X,-q.Y,-q.Z,q.W
 local cx,cy,cz=y*v.Z-z*v.Y,z*v.X-x*v.Z,x*v.Y-y*v.X
 local dx,dy,dz=y*cz-z*cy,z*cx-x*cz,x*cy-y*cx
 return {X=v.X+2*(w*cx+dx),Y=v.Y+2*(w*cy+dy),Z=v.Z+2*(w*cz+dz)}
end
-- a direction -> the rotator that looks along it (no roll)
function M.look(d)
 return {Pitch=math.deg(math.asin(math.max(-1,math.min(1,d.Z)))),Yaw=math.deg(math.atan(d.Y,d.X)),Roll=0}
end
local function turn(a,b) return math.abs(((a-b)+180)%360-180) end
function M.same(a,b,eps)
 return a and b and turn(a.Pitch,b.Pitch)<=eps and turn(a.Yaw,b.Yaw)<=eps and turn(a.Roll or 0,b.Roll or 0)<=eps
end
-- muzzle, barrel (unit), dist (cm along the barrel to the first thing, nil = nothing),
-- camera, parent (rotator of the helper's parent)
-- -> rel (rotator for the helper, in its parent), dir (world), point
function M.solve(muzzle,barrel,dist,camera,parent)
 local reach=dist or M.FAR
 local point={X=muzzle.X+barrel.X*reach,Y=muzzle.Y+barrel.Y*reach,Z=muzzle.Z+barrel.Z*reach}
 local dir,len=unit({X=point.X-camera.X,Y=point.Y-camera.Y,Z=point.Z-camera.Z})
 -- point too close to the eye (gun at your face) or behind the barrel: use the barrel itself
 if not dir or len<M.NEAR or dir.X*barrel.X+dir.Y*barrel.Y+dir.Z*barrel.Z<0.5 then dir=barrel end
 local rel=M.look(M.unrotate(M.quat(parent),dir))
 return rel,dir,point
end

-- d: valid(o), pawn(), anchor() (barrel component: location + forward), ranged() (bool),
--    trace(pawn,a,b) -> hit point or nil, set_relative_rotation(c,r), set_world_location(c,v),
--    set_relative_location(c,v), log(s), clock()
function M.new(d)
 local self={active=nil,writes=0,traces=0,failures=0,frames=0,center_ok=nil,enabled=true,projectile=true,recoil=1,recoil_peak=0}
 local function xyz(v) return v and {X=v.X,Y=v.Y,Z=v.Z} or nil end
 local function pyr(r) return r and {Pitch=r.Pitch,Yaw=r.Yaw,Roll=r.Roll} or nil end
 function self:restore()
  local a=self.active;self.active=nil
  if not a then return end
  pcall(function()
   if not d.valid(a.pawn) then return end
   if a.center then local c=a.pawn.AimSwayRotationCenter;c.Pitch=a.center.Pitch;c.Yaw=a.center.Yaw;c.Roll=a.center.Roll end
   if d.valid(a.node) and a.node_rel then d.set_relative_rotation(a.node,a.node_rel) end
   if d.valid(a.spawn) and a.spawn_rel and a.spawn_moved then d.set_relative_location(a.spawn,a.spawn_rel) end
  end)
  d.log('TRUE AIM: put back (gun away)')
 end
 function self:update()
  if not self.enabled or self.broken then if self.active then self:restore() end;return false end
  local pawn=d.pawn()
  local anchor=d.ranged() and d.anchor() or nil
  if not d.valid(pawn) or not d.valid(anchor) then if self.active then self:restore() end;return false end
  local ok,err=pcall(function()
   local a=self.active
   if a and a.pawn~=pawn then self:restore();a=nil end
   if not a then
    local node,cam=pawn.AimSwayNode,pawn.FirstPersonCamera
    -- V271: the helper's own parent is the real camera; the FirstPersonCamera variable can be
    -- the hand-pointing stand-in for part of a frame (libs/abiotic_point_redirect.lua)
    pcall(function() local par=node.AttachParent;if d.valid(par) then cam=par end end)
    if not d.valid(node) or not d.valid(cam) then error('the game helper (AimSwayNode / FirstPersonCamera) was not found') end
    a={pawn=pawn,node=node,cam=cam,spawn=pawn.ProjectileSpawnLocation,
       center=pyr(pawn.AimSwayRotationCenter),node_rel=pyr(node.RelativeRotation),next_trace=0}
    if d.valid(a.spawn) then a.spawn_rel=xyz(a.spawn.RelativeLocation) end
    self.active=a
    d.log(string.format('TRUE AIM: on | bullets follow the barrel | game_rest_turn=%.1f,%.1f,%.1f | projectile_start_moved=%s',
     a.center and a.center.Pitch or 0,a.center and a.center.Yaw or 0,a.center and a.center.Roll or 0,tostring(self.projectile and d.valid(a.spawn))))
   end
   local muzzle=xyz(anchor:K2_GetComponentLocation())
   local barrel=M.forward(anchor:K2_GetComponentRotation())
   local now=d.clock()
   if now>=a.next_trace then
    a.next_trace=now+1/M.TRACE_HZ
    self.traces=self.traces+1
    local from={X=muzzle.X+barrel.X*3,Y=muzzle.Y+barrel.Y*3,Z=muzzle.Z+barrel.Z*3}
    local to={X=muzzle.X+barrel.X*M.RANGE,Y=muzzle.Y+barrel.Y*M.RANGE,Z=muzzle.Z+barrel.Z*M.RANGE}
    local p=d.trace(pawn,from,to)
    if p then
     a.dist=math.max(3,(p.X-muzzle.X)*barrel.X+(p.Y-muzzle.Y)*barrel.Y+(p.Z-muzzle.Z)*barrel.Z)
    else a.dist=nil end
   end
   local camera=xyz(a.cam:K2_GetComponentLocation())
   local rel,dir,point=M.solve(muzzle,barrel,a.dist,camera,a.cam:K2_GetComponentRotation())
   a.dir=dir;a.point=point
   self.frames=self.frames+1
   -- the game's own rest turn (it re-applies this each tick)
   if self.center_ok~=false then
    local c=pawn.AimSwayRotationCenter
    c.Pitch=rel.Pitch;c.Yaw=rel.Yaw;c.Roll=0
    if self.center_ok==nil then
     local back=pawn.AimSwayRotationCenter
     self.center_ok=math.abs((back.Yaw or 1e9)-rel.Yaw)<0.01 and math.abs((back.Pitch or 1e9)-rel.Pitch)<0.01
     d.log('TRUE AIM: game rest turn accepted='..tostring(self.center_ok))
    end
   end
   -- and the helper itself, now (a shot this frame is worked out before the game's tick).
   -- V215: with the game's own recoil on top (AimRecoilAdditive: the lift the
   -- game gives the aim after each shot; V214 wiped it, so guns had no recoil)
   local lift=(tonumber(pawn.AimRecoilAdditive) or 0)*(tonumber(self.recoil) or 1)
   if lift~=lift then lift=0 end
   lift=math.max(-M.RECOIL_MAX,math.min(M.RECOIL_MAX,lift))
   if math.abs(lift)>self.recoil_peak then self.recoil_peak=math.abs(lift) end
   local now_rel={Pitch=math.max(-89.9,math.min(89.9,rel.Pitch+lift)),Yaw=rel.Yaw,Roll=0}
   if not M.same(pyr(a.node.RelativeRotation),now_rel,M.EPS) then
    d.set_relative_rotation(a.node,now_rel);self.writes=self.writes+1
   end
   if self.projectile and d.valid(a.spawn) then d.set_world_location(a.spawn,muzzle);a.spawn_moved=true end
  end)
  if not ok then
   self.failures=self.failures+1
   if self.failures<=3 then d.log('TRUE AIM failed: '..tostring(err)) end
   if self.failures>=20 then self.broken=true;self:restore();d.log('TRUE AIM: switched off after repeated failures (the game aims as before)') end
  end
  return ok
 end
 -- degrees between the helper's real forward and the wanted one (for the report)
 function self:check()
  local a=self.active
  if not a or not a.dir or not d.valid(a.node) then return nil end
  local out=nil
  pcall(function()
   local f=M.forward(a.node:K2_GetComponentRotation())
   out=math.deg(math.acos(math.max(-1,math.min(1,f.X*a.dir.X+f.Y*a.dir.Y+f.Z*a.dir.Z))))
  end)
  return out
 end
 return self
end
return M
