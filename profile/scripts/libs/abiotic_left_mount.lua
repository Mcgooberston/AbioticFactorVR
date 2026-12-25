-- V130: one mount point that UEVR itself keeps on the LEFT controller, for
-- things carried in the left hand (shield, magazine).
--
-- Why not attach to the VR left hand mesh: that mesh is a mirror of the right
-- hand (negative scale). Anything attached to it inherits the mirror, and its
-- rotation then turns the wrong way when the hand turns ("insane rotation",
-- the same old problem held items had). The mount is a plain SceneComponent
-- with scale 1, placed every frame by UEVR's own controller tracking (the same
-- way the hands are tracked), so it never touches the game's invisible arms.
--
-- Children are attached with "keep world", so where they appear is decided by
-- where they were when attached; the mount's own offset to the controller does
-- not matter. ready() is false until UEVR has placed the mount once.
local M={}

local function valid(u,o)
 if o==nil then return false end
 local ok,v=pcall(function() return u.getValid(o) end)
 return ok and v~=nil
end

-- (Re)binds UEVR's tracking. Called again every 2 s: a controller reset in
-- another script can clear every UEVR controller state.
local function bind(pv)
 local st=UEVR_UObjectHook.get_or_add_motion_controller_state(pv)
 if st==nil then error('UEVR gave no controller state') end
 st:set_hand(require('libs/abiotic_handedness').physical((Handed and Handed.Left) or 0)) -- V346
 local v=UEVR_Vector3f.new();v.x,v.y,v.z=0,0,0
 local q=UEVR_Quaternionf.new();q.x,q.y,q.z,q.w=0,0,0,1
 st:set_location_offset(v);st:set_rotation_offset(q)
 st:set_permanent(true)
end
function M.get(u,log)
 if valid(u,M.pivot) then
  local now=os.clock()
  if now>=(M.rebind or 0) then M.rebind=now+2;pcall(bind,M.pivot) end
  return M.pivot
 end
 M.pivot,M.made,M.start=nil,nil,nil
 local pv=nil
 local ok,err=pcall(function()
  pv=u.create_component_of_class('Class /Script/Engine.SceneComponent',true,u.get_transform(),false,nil,'AbioticVR_V130_LeftMount')
  if not valid(u,pv) then error('mount not created') end
  pcall(function() pv:SetComponentTickEnabled(false) end)
  bind(pv)
 end)
 if not ok then
  if valid(u,pv) then pcall(function() u.detachAndDestroyComponent(pv,true,true) end) end
  if log then log('LEFT MOUNT could not be made: '..tostring(err)) end
  return nil
 end
 M.pivot,M.made=pv,os.clock()
 local p=pv:K2_GetComponentLocation();M.start={X=p.X,Y=p.Y,Z=p.Z}
 if log then log('LEFT MOUNT made | tracked by UEVR on the left controller | scale=1') end
 return pv
end

-- true once UEVR has moved it from where it was made
function M.ready(u)
 local pv=M.pivot
 if not valid(u,pv) or not M.start then return false end
 if M.moved then return true end
 local ok,p=pcall(function() return pv:K2_GetComponentLocation() end)
 if ok and p and (math.abs(p.X-M.start.X)+math.abs(p.Y-M.start.Y)+math.abs(p.Z-M.start.Z))>0.01 then M.moved=true end
 if not M.moved and os.clock()-(M.made or 0)>1.0 then M.moved=true end
 return M.moved==true
end

function M.drop(u)
 local pv=M.pivot;M.pivot,M.made,M.start,M.moved=nil,nil,nil,nil
 if valid(u,pv) then
  pcall(function() UEVR_UObjectHook.remove_motion_controller_state(pv) end)
  pcall(function() u.detachAndDestroyComponent(pv,true,true) end)
 end
end

return M
