-- V160: choose a slot on the game's round hotbar by moving your hand.
-- When the wheel opens, where your hand is becomes its middle; moving the hand
-- towards a slot points the wheel at it (like pushing a thumbstick that way).
-- Pure logic: room positions in metres in, a stick value (-1..1) out.
local M={}
M.DEAD=0.025 -- metres from the middle that choose nothing
M.FULL=0.07  -- metres for a full push

-- centre/hand: {x,y,z} room metres; right/up: the wheel's axes (unit vectors)
function M.stick(centre,hand,right,up)
 local dx,dy,dz=hand.x-centre.x,hand.y-centre.y,hand.z-centre.z
 local sx=dx*right.x+dy*right.y+dz*right.z
 local sy=dx*up.x+dy*up.y+dz*up.z
 local len=math.sqrt(sx*sx+sy*sy)
 if len<M.DEAD then return 0,0,false end
 local k=math.min(1,len/M.FULL)/len
 return sx*k,sy*k,true
end

-- The wheel's axes facing the head: right = flat right of the gaze, up = world up.
-- f: the head's forward {x,y,z} (room: -z forward, y up)
function M.axes(f)
 local fx,fz=f.x,f.z
 local n=math.sqrt(fx*fx+fz*fz)
 if n<1e-4 then return {x=1,y=0,z=0},{x=0,y=1,z=0} end
 fx,fz=fx/n,fz/n
 -- right of forward (x right, -z forward): (-fz, 0, fx)
 return {x=-fz,y=0,z=fx},{x=0,y=1,z=0}
end

-- V161: which of n slots the stick points at; slot 0 is at the top, the rest
-- follow clockwise (or anticlockwise)
function M.slot(x,y,n,clockwise)
 n=tonumber(n) or 0
 if n<=0 or (x==0 and y==0) then return nil end
 local a=math.atan(x,y) -- 0 = up, + = towards the right
 if clockwise==false then a=-a end
 local seg=2*math.pi/n
 return math.floor((a+seg/2)/seg)%n
end

-- V343 ("the radial wheel is great but a bit jittery, lets add some smoothing"). The 2026-12-10
-- log shows the chosen slot going 0 -> 9 -> 8 -> 9 with the hand nearly still: every tremble of
-- the hand across a border between two slots changed the slot (and buzzed), and the highlight
-- shook with the hand. Three things:
--  * the hand's place is smoothed before it becomes a direction (hand tremble is about 10 Hz;
--    SMOOTH_S takes most of it out for about 60 ms of delay; a clear, fast move is followed at once);
--  * the dead zone has an inner edge: a hand resting on its rim no longer flickers between
--    "nothing" and a slot;
--  * a slot once chosen is kept until the hand is clearly in the next one (STICK_DEG past the border).
M.SMOOTH_S=0.06
M.FAST=0.03       -- metres in one frame: a real move, not a tremble
M.DEAD_OUT=0.018  -- metres: back to "nothing" only inside this (in at M.DEAD)
M.STICK_DEG=7
function M.smooth_new() return {} end
-- as M.stick, with a state s kept while the wheel is open; dt in seconds
function M.smooth(s,centre,hand,right,up,dt)
 local dx,dy,dz=hand.x-centre.x,hand.y-centre.y,hand.z-centre.z
 local sx=dx*right.x+dy*right.y+dz*right.z
 local sy=dx*up.x+dy*up.y+dz*up.z
 if not s.x then s.x,s.y=sx,sy
 else
  dt=tonumber(dt) or 0.011
  if dt<0.001 then dt=0.001 elseif dt>0.05 then dt=0.05 end
  local k=1-math.exp(-dt/M.SMOOTH_S)
  local jump=math.sqrt((sx-s.x)^2+(sy-s.y)^2)
  if jump>M.FAST then k=math.max(k,0.6) end
  s.x=s.x+(sx-s.x)*k;s.y=s.y+(sy-s.y)*k
 end
 local len=math.sqrt(s.x*s.x+s.y*s.y)
 if len<(s.on and M.DEAD_OUT or M.DEAD) then s.on=false;return 0,0,false end
 s.on=true
 local k=math.min(1,len/M.FULL)/len
 return s.x*k,s.y*k,true
end
-- as M.slot, but the slot in s is kept until the direction is clearly inside another one
function M.slot_sticky(s,x,y,n,clockwise)
 local want=M.slot(x,y,n,clockwise)
 if want==nil then return s.slot end
 if s.slot~=nil and s.n==n and want~=s.slot then
  local a=math.atan(x,y)
  if clockwise==false then a=-a end
  local seg=2*math.pi/n
  local off=(a-s.slot*seg+math.pi)%(2*math.pi)-math.pi -- how far the direction is from the kept slot's middle
  if math.abs(off)<=seg/2+math.rad(M.STICK_DEG) then return s.slot end
 end
 s.slot,s.n=want,n
 return want
end

return M
