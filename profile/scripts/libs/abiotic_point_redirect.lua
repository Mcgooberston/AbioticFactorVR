-- V85: point at pickups and chests with the RIGHT hand.
--
-- What the V84 probe showed:
--  * Abiotic_PlayerCharacter_C:InteractTraceCheck first asks the native
--    AbioticTargetingManager:GetBestTarget(), then sphere-traces and
--    line-traces from <a camera component>:K2_GetComponentLocation() along its
--    GetForwardVector(), using the pawn's interaction range.
--  * The game camera sits at the head (pawn x/y, z 220) while the right hand
--    was 45-51 cm away, mostly lower. UEVR gives the game the hand's DIRECTION
--    but not its POSITION, so the game's ray ran parallel to the hand's ray.
--
-- What this does, only while the game is running that check:
--  1. Points the Blueprint's FirstPersonCamera VARIABLE at a spare camera
--     component that rides the right hand, so the Blueprint traces start at
--     the hand. The real camera component is never moved or modified.
--  2. For the duration of the native GetBestTarget call, tells the camera
--     manager's cached view and the pawn's eye height that the view is at the
--     hand, then puts both back in the same call.
-- Rules learned the hard way in this project: the hook body never calls a game
-- function (it only reads/writes reflected properties and cached numbers), it
-- always lets the original run, and everything is restored every frame.
local M={}
local function forward_of(rotator)
 local pitch,yaw=math.rad(tonumber(rotator.Pitch) or 0),math.rad(tonumber(rotator.Yaw) or 0)
 return math.cos(pitch)*math.cos(yaw),math.cos(pitch)*math.sin(yaw),math.sin(pitch)
end
-- Perpendicular distance of point p from the ray origin + t*direction.
function M.off_ray(p,origin,fx,fy,fz)
 local dx,dy,dz=p.X-origin.X,p.Y-origin.Y,p.Z-origin.Z
 local along=dx*fx+dy*fy+dz*fz
 return math.sqrt(math.max(0,dx*dx+dy*dy+dz*dz-along*along)),along
end
function M.new(d)
 local log,valid=d.log,d.valid
 local settings=d.settings
 if settings.hand==nil then settings.hand=true end
 local self={proxy=nil,proxy_grip=nil,swapped=false,original=nil,view=nil,frame=nil,
  hooked=false,calls=0,swaps=0,restores=0,view_patches=0,errors=0,
  last={},target_lines=0,report=0,manager=nil,manager_logged=false,proxy_retry=0}
 local function fail(where,err)
  self.errors=self.errors+1
  if self.errors<=5 then log('POINT REDIRECT error in '..where..': '..tostring(err)) end
 end
 local function fname(o)
  local n=nil;pcall(function() n=o:get_fname():to_string() end)
  return tostring(n or '?')
 end
 local function full(o)
  local n=nil;pcall(function() n=o:get_full_name() end)
  return tostring(n or fname(o))
 end
 local function describe(v)
  local t=type(v)
  if t=='nil' or t=='boolean' or t=='number' or t=='string' then return tostring(v) end
  local class_name=nil
  pcall(function() class_name=fname(v:get_class()) end)
  if class_name and class_name~='?' then return class_name..'/'..fname(v) end
  local x,y,z=nil,nil,nil
  pcall(function() x,y,z=v.X,v.Y,v.Z end)
  if type(x)=='number' and type(y)=='number' and type(z)=='number' then return string.format('(%.1f,%.1f,%.1f)',x,y,z) end
  return t
 end
 -- ---- restore paths ---------------------------------------------------------
 local function restore_camera(why)
  if not self.swapped then return end
  self.swapped=false
  local pawn,original=self.swap_pawn,self.original
  self.swap_pawn=nil;self.original=nil
  if valid(pawn) and valid(original) then
   local ok,err=pcall(d.set_property,pawn,'FirstPersonCamera',original)
   if ok then self.restores=self.restores+1 else fail('camera restore ('..tostring(why)..')',err) end
  end
 end
 local function restore_view()
  local v=self.view;self.view=nil
  if not v then return end
  if v.pov then pcall(function() v.pov.Location=v.location;v.pov.Rotation=v.rotation end) end
  if v.pawn and v.eye_height~=nil then pcall(d.set_property,v.pawn,'BaseEyeHeight',v.eye_height) end
 end
 -- ---- hook bodies: properties and cached numbers only -----------------------
 local function begin_check()
  self.calls=self.calls+1
  local f=self.frame
  if settings.hand==false or not f or not d.ready() or d.blocked() then return end
  local pawn,proxy=f.pawn,self.proxy
  if not valid(pawn) or not valid(proxy) then return end
  if not self.swapped then
   local camera=d.property(pawn,'FirstPersonCamera')
   if valid(camera) and d.key(camera)~=d.key(proxy) then
    self.original=camera;self.swap_pawn=pawn
    d.set_property(pawn,'FirstPersonCamera',proxy)
    self.swapped=true;self.swaps=self.swaps+1
   end
  end
  if self.view==nil then
   local view={}
   local manager=f.camera_manager
   if valid(manager) then
    local pov=d.property(d.property(manager,'CameraCachePrivate'),'POV')
    if pov then
     local l,r=pov.Location,pov.Rotation
     view.pov=pov
     view.location={X=l.X,Y=l.Y,Z=l.Z};view.rotation={Pitch=r.Pitch,Yaw=r.Yaw,Roll=r.Roll}
     pov.Location={X=f.hand.X,Y=f.hand.Y,Z=f.hand.Z}
     pov.Rotation={Pitch=f.rotation.Pitch,Yaw=f.rotation.Yaw,Roll=f.rotation.Roll}
    end
   end
   local eye=d.property(pawn,'BaseEyeHeight')
   if type(eye)=='number' and f.pawn_location then
    view.pawn=pawn;view.eye_height=eye
    d.set_property(pawn,'BaseEyeHeight',f.hand.Z-f.pawn_location.Z)
   end
   self.view=view;self.view_patches=self.view_patches+1
  end
 end
 local function pre_best_target(_,obj)
  local ok,err=pcall(begin_check)
  if not ok then fail('GetBestTarget pre',err);restore_view() end
  if self.manager==nil and obj~=nil then self.manager=obj end
  return true -- the original must ALWAYS run: skipping a native breaks the Blueprint VM
 end
 local function post_best_target()
  local ok,err=pcall(restore_view)
  if not ok then fail('GetBestTarget post',err) end
 end
 local function install_hooks()
  if self.hooked then return end
  self.hooked=true
  local class=d.find_object('Class /Script/AbioticFactor.AbioticTargetingManager')
  local fn=class and class:find_function('GetBestTarget')
  if not fn then log('POINT REDIRECT unavailable: AbioticTargetingManager:GetBestTarget not found; pointing unchanged');self.unavailable=true;return end
  fn:hook_ptr(pre_best_target,post_best_target)
  -- Only this one NATIVE function is hooked. Script functions are left alone
  -- in this first build; the camera variable is restored at the end of the frame.
  log('POINT REDIRECT hook installed | native=AbioticTargetingManager:GetBestTarget | script_hooks=0 | original_always_runs=true')
 end
 -- ---- per-frame work, outside the hooks -------------------------------------
 function self:frame_begin()
  restore_view();restore_camera('frame start')
  self.frame=nil
  if self.unavailable then return end
  local ok,err=pcall(function()
   local pawn,proxy=d.pawn(),self.proxy
   if not valid(pawn) or not valid(proxy) or not d.ready() then return end
   local l=proxy:K2_GetComponentLocation();local r=proxy:K2_GetComponentRotation();local p=pawn:K2_GetActorLocation()
   local pc=d.controller()
   self.frame={pawn=pawn,hand={X=l.X,Y=l.Y,Z=l.Z},rotation={Pitch=r.Pitch,Yaw=r.Yaw,Roll=r.Roll},
    pawn_location={X=p.X,Y=p.Y,Z=p.Z},camera_manager=valid(pc) and d.property(pc,'PlayerCameraManager') or nil}
  end)
  if not ok then fail('frame begin',err) end
 end
 function self:frame_end()
  restore_view();restore_camera('frame end')
 end
 local function ensure_proxy()
  local grip=d.grip()
  if not valid(grip) then return end
  if valid(self.proxy) and self.proxy_grip==d.key(grip) then return end
  if os.clock()<self.proxy_retry then return end
  self.proxy_retry=os.clock()+2
  local proxy=d.create_camera()
  if not valid(proxy) then log('POINT REDIRECT: could not create the hand camera proxy; will retry');return end
  d.attach(proxy,grip)
  self.proxy=proxy;self.proxy_grip=d.key(grip)
  log('POINT REDIRECT: hand camera proxy ready | parent=right raw grip | real FirstPersonCamera untouched')
 end
 local function log_manager()
  if self.manager_logged or self.manager==nil then return end
  self.manager_logged=true
  local m=self.manager
  if not valid(m) then return end
  local class=m:get_class()
  log('POINT MANAGER | object='..full(m)..' | class='..full(class))
  local p,line,count=nil,{},0
  pcall(function() p=class:get_child_properties() end)
  while p and count<80 do
   local n=fname(p);count=count+1
   local kind='?';pcall(function() kind=p:get_class():get_name() end)
   line[#line+1]=n..':'..tostring(kind)..'='..describe(d.property(m,n))
   if #line==6 then log('POINT MANAGER fields | '..table.concat(line,' | '));line={} end
   local nxt=nil;pcall(function() nxt=p:get_next() end);p=nxt
  end
  if #line>0 then log('POINT MANAGER fields | '..table.concat(line,' | ')) end
  local names,fn={},nil
  pcall(function() fn=class:get_children() end)
  while fn and #names<80 do
   names[#names+1]=fname(fn)
   local nxt=nil;pcall(function() nxt=fn:get_next() end);fn=nxt
  end
  log('POINT MANAGER functions | '..table.concat(names,','))
 end
 -- Did the choice follow the hand? Logged for each new target.
 local function sample(pawn)
  local f=self.frame
  for _,name in ipairs({'BestInteractable_InteractA','BestInteractableComponent'}) do
   local value=d.property(pawn,name)
   local text=describe(value)
   if self.last[name]~=text then
    self.last[name]=text
    if value~=nil and text~='nil' and f and self.target_lines<160 then
     local at=nil
     pcall(function() local p=value:K2_GetComponentLocation();at={X=p.X,Y=p.Y,Z=p.Z} end)
     if not at then pcall(function() local p=value:K2_GetActorLocation();at={X=p.X,Y=p.Y,Z=p.Z} end) end
     local extra=''
     if at then
      local hx,hy,hz=forward_of(f.rotation)
      local off_hand,along=M.off_ray(at,f.hand,hx,hy,hz)
      extra=string.format(' | off_hand_ray_cm=%.0f | along_hand_ray_cm=%.0f',off_hand,along)
      local pc=d.controller();local cam,rot=nil,nil
      pcall(function() local manager=pc.PlayerCameraManager;local p=manager:GetCameraLocation();cam={X=p.X,Y=p.Y,Z=p.Z};rot=manager:GetCameraRotation() end)
      if cam and rot then
       local cx,cy,cz=forward_of(rot)
       extra=extra..string.format(' | off_camera_ray_cm=%.0f',(M.off_ray(at,cam,cx,cy,cz)))
      end
     end
     self.target_lines=self.target_lines+1
     log('POINT TARGET | '..name..' -> '..text..extra..' | hand_pointing='..tostring(settings.hand~=false))
    end
   end
  end
 end
 -- About twice a second.
 function self:tick(dt)
  local pawn=d.pawn()
  if not valid(pawn) or not d.ready() then return end
  if not self.unavailable then
   local ok,err=pcall(ensure_proxy);if not ok then fail('proxy',err) end
   if valid(self.proxy) and not self.hooked then
    ok,err=pcall(install_hooks)
    if not ok then fail('hook install',err);self.unavailable=true end
   end
  end
  local ok,err=pcall(log_manager);if not ok then fail('manager dump',err) end
  ok,err=pcall(sample,pawn);if not ok then fail('target sample',err) end
  self.report=self.report+(dt or .5)
  if self.report>=30 then
   self.report=0
   log(string.format('POINT REDIRECT | hand_pointing=%s | checks=%d | camera_swaps=%d | camera_restores=%d | view_patches=%d | errors=%d',
    tostring(settings.hand~=false and not self.unavailable),self.calls,self.swaps,self.restores,self.view_patches,self.errors))
  end
 end
 function self:shutdown() restore_view();restore_camera('shutdown') end
 -- V92: the level is about to change. Everything cached belongs to the old
 -- world; drop it without touching it (a freed address can be reused by an
 -- unrelated object, which then looks valid).
 function self:forget()
  self.swapped=false;self.original=nil;self.swap_pawn=nil;self.view=nil;self.frame=nil
  self.proxy=nil;self.proxy_grip=nil;self.proxy_retry=0;self.last={}
 end
 return self
end
return M
