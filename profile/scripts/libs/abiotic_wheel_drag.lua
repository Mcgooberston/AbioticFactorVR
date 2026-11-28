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

return M
