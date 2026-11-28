-- Quaternion composition avoids Euler-axis subtraction and double socket turns.
local M={}
local function q(v) return {X=v.X or v.x,Y=v.Y or v.y,Z=v.Z or v.z,W=v.W or v.w} end
local function mul(a,b)
 return {X=a.W*b.X+a.X*b.W+a.Y*b.Z-a.Z*b.Y,Y=a.W*b.Y-a.X*b.Z+a.Y*b.W+a.Z*b.X,
 Z=a.W*b.Z+a.X*b.Y-a.Y*b.X+a.Z*b.W,W=a.W*b.W-a.X*b.X-a.Y*b.Y-a.Z*b.Z}
end
local function inv(a) return {X=-a.X,Y=-a.Y,Z=-a.Z,W=a.W} end
function M.new(u)
 local function toq(r) return q(u.quatFromRotator(r.Pitch,r.Yaw,r.Roll)) end
 local function torot(v) return u.rotatorFromQuat(v.X,v.Y,v.Z,v.W) end
 return {
  root=function(world_socket,local_socket) return torot(mul(toq(world_socket),inv(q(local_socket)))) end,
  effect=function(anchor_world,weapon_world,authored_local) return torot(mul(mul(inv(toq(anchor_world)),toq(weapon_world)),toq(authored_local))) end,
  -- V223: a world point seen from the anchor (anchor rotation and size taken out).
  -- Returns nil when the point is further than limit_cm from the anchor.
  place=function(anchor_location,anchor_world,anchor_scale,world_point,limit_cm)
   local dx,dy,dz=world_point.X-anchor_location.X,world_point.Y-anchor_location.Y,world_point.Z-anchor_location.Z
   if limit_cm and (dx*dx+dy*dy+dz*dz)>limit_cm*limit_cm then return nil end
   local a=inv(toq(anchor_world))
   local r=mul(mul(a,{X=dx,Y=dy,Z=dz,W=0}),inv(a))
   local function size(v) v=tonumber(v) or 1;if math.abs(v)<0.0001 then return 1 end;return v end
   local s=anchor_scale or {}
   return {X=r.X/size(s.X),Y=r.Y/size(s.Y),Z=r.Z/size(s.Z)}
  end
 }
end
return M
