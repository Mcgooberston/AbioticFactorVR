-- V124: flush wrists. One full copy of the game's first-person arms (both
-- sleeves) is posed every frame from the game's own arm animation, then each
-- arm is bent (two-bone IK: upper arm, forearm) so its hand lands exactly on
-- the VR hand. Hand and sleeve are one mesh, so there is no gap at the wrist.
-- The VR hands keep doing everything else (grips, two-hand hold, fits); they
-- are only hidden from view while this copy is shown.
-- Pure maths and decisions here; UE access is handed in (M.new).
local M={}
M.SLIDE=25 -- cm the shoulder may slide toward a hand that is out of reach

local function add(a,b) return {X=a.X+b.X,Y=a.Y+b.Y,Z=a.Z+b.Z} end
local function sub(a,b) return {X=a.X-b.X,Y=a.Y-b.Y,Z=a.Z-b.Z} end
local function mul(a,k) return {X=a.X*k,Y=a.Y*k,Z=a.Z*k} end
local function dot(a,b) return a.X*b.X+a.Y*b.Y+a.Z*b.Z end
local function cross(a,b) return {X=a.Y*b.Z-a.Z*b.Y,Y=a.Z*b.X-a.X*b.Z,Z=a.X*b.Y-a.Y*b.X} end
local function len(a) return math.sqrt(dot(a,a)) end
local function unit(a) local n=len(a);if n<1e-9 then return nil end;return mul(a,1/n) end
M.add,M.sub,M.mul,M.dot,M.cross,M.len,M.unit=add,sub,mul,dot,cross,len,unit

-- Quaternions {X,Y,Z,W} (Unreal's FQuat layout).
function M.qmul(a,b)
 return {W=a.W*b.W-a.X*b.X-a.Y*b.Y-a.Z*b.Z,
  X=a.W*b.X+a.X*b.W+a.Y*b.Z-a.Z*b.Y,
  Y=a.W*b.Y-a.X*b.Z+a.Y*b.W+a.Z*b.X,
  Z=a.W*b.Z+a.X*b.Y-a.Y*b.X+a.Z*b.W}
end
function M.qrot(q,v)
 local u={X=q.X,Y=q.Y,Z=q.Z}
 local t=mul(cross(u,v),2)
 return add(add(v,mul(t,q.W)),cross(u,t))
end
-- Shortest rotation taking direction a onto direction b.
function M.from_to(a,b)
 a,b=unit(a),unit(b)
 if not a or not b then return {X=0,Y=0,Z=0,W=1} end
 local d=dot(a,b)
 if d>0.999999 then return {X=0,Y=0,Z=0,W=1} end
 if d<-0.999999 then
  local axis=unit(cross(a,{X=1,Y=0,Z=0})) or unit(cross(a,{X=0,Y=1,Z=0}))
  return {X=axis.X,Y=axis.Y,Z=axis.Z,W=0}
 end
 local c=cross(a,b)
 local q={X=c.X,Y=c.Y,Z=c.Z,W=1+d}
 local n=math.sqrt(q.X*q.X+q.Y*q.Y+q.Z*q.Z+q.W*q.W)
 return {X=q.X/n,Y=q.Y/n,Z=q.Z/n,W=q.W/n}
end

-- Elbow position for shoulder s, wrist target t, upper length a, fore length b,
-- bending toward pole (a direction). Returns elbow, reach (0..1+), stretched?
function M.elbow(s,t,a,b,pole)
 local st=sub(t,s)
 local d=len(st)
 local n=unit(st) or {X=1,Y=0,Z=0}
 local max=(a+b)*0.9999
 local stretched=d>max
 local dc=math.max(math.abs(a-b)+1e-3,math.min(d,max))
 local along=(a*a-b*b+dc*dc)/(2*dc)
 local h=math.sqrt(math.max(0,a*a-along*along))
 local p=sub(pole,mul(n,dot(pole,n)))
 p=unit(p) or unit(cross(n,{X=0,Y=0,Z=1})) or {X=0,Y=1,Z=0}
 return add(add(s,mul(n,along)),mul(p,h)),d/(a+b),stretched
end

-- The new world rotations for one arm.
-- pose: {upper={pos,rot}, lower={pos,rot}, hand={pos,rot}} (current world pose of the copy)
-- target: {pos,rot} (the VR hand bone), pole: direction the elbow bends toward
-- Returns {upper_rot, lower_rot, hand_rot, hand_pos, elbow, reach, stretched, a, b}
function M.solve(pose,target,pole)
 local pu,pl,ph=pose.upper.pos,pose.lower.pos,pose.hand.pos
 local a,b=len(sub(pl,pu)),len(sub(ph,pl))
 if a<1 or b<1 then return nil,'arm bones too short ('..string.format('%.1f / %.1f cm',a,b)..')' end
 -- Out of reach: the shoulder slides toward the hand (at most M.SLIDE cm) so the
 -- hand never pulls away from the sleeve.
 local shoulder=pu
 local st=sub(target.pos,pu)
 local d=len(st)
 local max=(a+b)*0.999
 if d>max then
  local n=unit(st)
  local slide=math.min(d-max,M.SLIDE)
  shoulder=add(pu,mul(n,slide))
  pl=add(pl,mul(n,slide));ph=add(ph,mul(n,slide))
  pu=shoulder
 end
 local e,reach,stretched=M.elbow(pu,target.pos,a,b,pole)
 local q1=M.from_to(sub(pl,pu),sub(e,pu))
 local upper=M.qmul(q1,pose.upper.rot)
 local lower_now=M.qmul(q1,pose.lower.rot)
 local fore_now=M.qrot(q1,sub(ph,pl))
 local q2=M.from_to(fore_now,sub(target.pos,e))
 local lower=M.qmul(q2,lower_now)
 return {upper_pos=shoulder,shoulder_moved=shoulder~=pose.upper.pos,upper_rot=upper,lower_rot=lower,hand_rot=target.rot,hand_pos=target.pos,elbow=e,reach=reach,stretched=stretched,a=a,b=b}
end

-- Elbow direction: down, and out to the arm's own side.
function M.pole(side_right_vector,is_left)
 local s=is_left and -1 or 1
 return unit(add({X=0,Y=0,Z=-1},mul(side_right_vector,0.45*s))) or {X=0,Y=0,Z=-1}
end

return M
