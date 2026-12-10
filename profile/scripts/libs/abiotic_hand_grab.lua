-- V203: grabbing world items with your hand - the numbers only (no engine calls).
--
-- World space, cm, quaternions {X,Y,Z,W}. A "pose" is {T={X,Y,Z},Q={X,Y,Z,W}}.
--   rel = M.relative(hand,item)   at the grab: where the item is in the hand
--   M.compose(hand,rel)           every frame: where the item is now
-- so the item stays exactly where you took hold of it and turns with your wrist.
local M={VERSION='V203'}
M.REACH=14          -- cm from the palm to the item's surface to be able to grab
M.PULL_IN=0.10      -- s the item takes to settle against the palm
M.THROW_WINDOW=0.09 -- s of hand movement a throw is measured over
M.THROW_MIN=70      -- cm/s: slower than this is a drop
M.THROW_MAX=1600    -- cm/s
M.THROW_GAIN=1.15   -- a real arm stops early; this makes a throw feel as strong as it was
M.LEASH=250         -- cm (joined games as a guest): further than this from where the item lies, it is let go
M.STOW_SIDE=0.34    -- m from the head, sideways/back
M.STOW_DOWN=0.22    -- m below the head at most
M.STOW_FRONT=0.06   -- m in front of the head at most

local function qmul(a,b)
 return {X=a.W*b.X+a.X*b.W+a.Y*b.Z-a.Z*b.Y,
         Y=a.W*b.Y-a.X*b.Z+a.Y*b.W+a.Z*b.X,
         Z=a.W*b.Z+a.X*b.Y-a.Y*b.X+a.Z*b.W,
         W=a.W*b.W-a.X*b.X-a.Y*b.Y-a.Z*b.Z}
end
local function qconj(q) return {X=-q.X,Y=-q.Y,Z=-q.Z,W=q.W} end
local function qrot(q,v)
 local x,y,z,w=q.X,q.Y,q.Z,q.W
 local cx,cy,cz=y*v.Z-z*v.Y,z*v.X-x*v.Z,x*v.Y-y*v.X
 local dx,dy,dz=y*cz-z*cy,z*cx-x*cz,x*cy-y*cx
 return {X=v.X+2*(w*cx+dx),Y=v.Y+2*(w*cy+dy),Z=v.Z+2*(w*cz+dz)}
end
local function qnorm(q)
 local n=math.sqrt(q.X*q.X+q.Y*q.Y+q.Z*q.Z+q.W*q.W)
 if n<1e-9 then return {X=0,Y=0,Z=0,W=1} end
 return {X=q.X/n,Y=q.Y/n,Z=q.Z/n,W=q.W/n}
end
M.qmul,M.qrot,M.qconj=qmul,qrot,qconj

function M.relative(hand,item)
 local inv=qconj(hand.Q)
 return {T=qrot(inv,{X=item.T.X-hand.T.X,Y=item.T.Y-hand.T.Y,Z=item.T.Z-hand.T.Z}),Q=qnorm(qmul(inv,item.Q))}
end
function M.compose(hand,rel)
 local t=qrot(hand.Q,rel.T)
 return {T={X=hand.T.X+t.X,Y=hand.T.Y+t.Y,Z=hand.T.Z+t.Z},Q=qnorm(qmul(hand.Q,rel.Q))}
end
-- The item settles into the hand: the point you touched (in the hand's space)
-- comes to the palm over PULL_IN seconds. rel0 = at the grab, touch = that point
-- relative to the hand (nil: no settling). p = seconds since the grab.
function M.settled(rel0,touch,p)
 if not touch then return rel0 end
 local k=math.max(0,math.min(1,p/M.PULL_IN));k=1-(1-k)*(1-k)
 return {T={X=rel0.T.X-touch.X*k,Y=rel0.T.Y-touch.Y*k,Z=rel0.T.Z-touch.Z*k},Q=rel0.Q}
end
-- hist: {{t=,X=,Y=,Z=},...} newest last (world cm). Returns the throw velocity
-- (cm/s) and its speed; a slow release gives 0,0,0.
function M.throw_velocity(hist,t)
 local c=hist[#hist]
 if not c then return {X=0,Y=0,Z=0},0 end
 local a=nil
 for i=#hist-1,1,-1 do
  if t-hist[i].t>M.THROW_WINDOW then break end
  a=hist[i]
 end
 if not a or c.t-a.t<0.02 then return {X=0,Y=0,Z=0},0 end
 local dt=c.t-a.t
 local v={X=(c.X-a.X)/dt*M.THROW_GAIN,Y=(c.Y-a.Y)/dt*M.THROW_GAIN,Z=(c.Z-a.Z)/dt*M.THROW_GAIN}
 local s=math.sqrt(v.X*v.X+v.Y*v.Y+v.Z*v.Z)
 if s<M.THROW_MIN then return {X=0,Y=0,Z=0},0 end
 if s>M.THROW_MAX then local k=M.THROW_MAX/s;v={X=v.X*k,Y=v.Y*k,Z=v.Z*k};s=M.THROW_MAX end
 return v,s
end
function M.keep_history(hist,sample)
 hist[#hist+1]=sample
 while #hist>0 and sample.t-hist[1].t>M.THROW_WINDOW+0.08 do table.remove(hist,1) end
end
-- Room space (metres, y up). Is the hand over a shoulder (beside or behind the
-- head, about head height)? Letting go there puts the item in your backpack.
function M.over_shoulder(hand,head,fwd)
 local dx,dy,dz=hand.x-head.x,hand.y-head.y,hand.z-head.z
 if dy<-M.STOW_DOWN or dy>0.30 then return false end
 local n=math.sqrt(fwd.x*fwd.x+fwd.z*fwd.z);if n<0.05 then return false end
 local front=(dx*fwd.x+dz*fwd.z)/n
 if front>M.STOW_FRONT then return false end
 return math.sqrt(dx*dx+dz*dz)<=M.STOW_SIDE
end
-- can the palm take hold of an item whose middle is at `centre` with this radius?
function M.in_reach(palm,centre,radius)
 local dx,dy,dz=centre.X-palm.X,centre.Y-palm.Y,centre.Z-palm.Z
 return math.sqrt(dx*dx+dy*dy+dz*dz)-math.max(0,radius or 0)<=M.REACH
end
return M
