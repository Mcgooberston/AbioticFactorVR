-- V308: hand poses for EMPTY hands - open palm, relaxed, point, thumbs up, fist - picked from
-- what the controller senses (fingers touching it, the grip squeezed), the way native VR
-- games do it, and shown to other players.
--
-- Pure logic; the engine is handed in by the caller. Four parts:
--   1. picker   what the controller senses -> which pose (with a short settle time), and
--               whether the touch signals can be trusted at all on these controllers;
--   2. model    a hand's finger bones in their rest pose -> which way each finger curls
--               (worked out from the hand's own shape, so no per-skeleton numbers);
--   3. solve    pose (a curl per finger, 0 = rest .. 1 = closed) -> a rotation per bone;
--   4. encode / decode   the two pose numbers other players are sent.
local M={}

-- pose numbers (also what is sent to other players; 0 = this hand holds something)
M.NONE,M.OPEN,M.RELAXED,M.POINT,M.THUMB,M.FIST=0,1,2,3,4,5
M.NAMES={[0]='holding',[1]='open',[2]='relaxed',[3]='point',[4]='thumbs up',[5]='fist'}
-- curl per finger for each pose: 0 = the hand's rest pose, 1 = closed, below 0 = stretched away
M.CURLS={
 [1]={thumb=-0.15,index=0,middle=0,ring=0,pinky=0},
 [2]={thumb=0.25,index=0.22,middle=0.30,ring=0.36,pinky=0.42},
 [3]={thumb=0.90,index=0,middle=1,ring=1,pinky=1},
 [4]={thumb=-0.45,index=1,middle=1,ring=1,pinky=1},
 [5]={thumb=1,index=1,middle=1,ring=1,pinky=1}}
M.FINGERS={'thumb','index','middle','ring','pinky'}
-- degrees at full curl for the three joints of a finger, knuckle first
M.BEND={74,96,62}
M.THUMB_BEND={34,30,52}
M.SETTLE=0.07      -- s a pose must be wanted before it is taken (sensors flicker)
M.SPEED=11         -- curl units a second (a pose change takes about a tenth of a second)
M.TRIG_ON=0.10     -- trigger travel that counts as "pulling"
M.TRIG_SURE=0.50   -- trigger travel at which a finger is certainly on it

-- ---- small quaternion kit ({X,Y,Z,W}; mul(a,b) = rotation b, then a) ---------------
local sqrt,sin,cos,rad,abs=math.sqrt,math.sin,math.cos,math.rad,math.abs
local function mul(a,b)
 return {X=a.W*b.X+a.X*b.W+a.Y*b.Z-a.Z*b.Y,Y=a.W*b.Y-a.X*b.Z+a.Y*b.W+a.Z*b.X,
  Z=a.W*b.Z+a.X*b.Y-a.Y*b.X+a.Z*b.W,W=a.W*b.W-a.X*b.X-a.Y*b.Y-a.Z*b.Z}
end
local function inv(q) return {X=-q.X,Y=-q.Y,Z=-q.Z,W=q.W} end
local function rot(q,x,y,z)
 local tx,ty,tz=2*(q.Y*z-q.Z*y),2*(q.Z*x-q.X*z),2*(q.X*y-q.Y*x)
 return x+q.W*tx+(q.Y*tz-q.Z*ty),y+q.W*ty+(q.Z*tx-q.X*tz),z+q.W*tz+(q.X*ty-q.Y*tx)
end
local function axis_angle(x,y,z,deg)
 local h=rad(deg)/2;local s=sin(h)
 return {X=x*s,Y=y*s,Z=z*s,W=cos(h)}
end
local function unit(x,y,z)
 local l=sqrt(x*x+y*y+z*z)
 if l<1e-9 then return nil end
 return x/l,y/l,z/l
end
local function cross(ax,ay,az,bx,by,bz) return ay*bz-az*by,az*bx-ax*bz,ax*by-ay*bx end
local function dot(ax,ay,az,bx,by,bz) return ax*bx+ay*by+az*bz end
M.mul,M.inv,M.rot=mul,inv,rot

-- ---- V324: the trigger finger -------------------------------------------------------
-- On a gun the index finger curls a little further as the trigger is pulled, on top of
-- the grip the hand already has (the game's own, or its animation).
M.TRIGGER_PULL={14,48,26} -- degrees more curl on the finger's three joints at a full pull (V334: was 6,22,12 - "didn't curl enough")
M.TRIGGER_SPEED=14       -- pull units a second (a full pull shows in about 0.07 s)
-- The direction a finger curls in, read from the way it is bent now. p1,p2,p3: its three
-- joints, knuckle first, all in one space. nil when it is too straight to tell (< 10 deg).
function M.hinge(p1,p2,p3)
 local ax,ay,az=p2.X-p1.X,p2.Y-p1.Y,p2.Z-p1.Z
 local bx,by,bz=p3.X-p2.X,p3.Y-p2.Y,p3.Z-p2.Z
 local cx,cy,cz=cross(ax,ay,az,bx,by,bz)
 local la,lb,lc=sqrt(ax*ax+ay*ay+az*az),sqrt(bx*bx+by*by+bz*bz),sqrt(cx*cx+cy*cy+cz*cz)
 if la<1e-4 or lb<1e-4 or lc/(la*lb)<0.17 then return nil end
 return {X=cx/lc,Y=cy/lc,Z=cz/lc}
end
-- base: the finger's rotations without a pull, knuckle first, in the space of the hinge n.
-- t: 0..1. Each joint adds its share, so a joint further out is turned by all before it too.
function M.pull(base,n,t,out)
 out=out or {}
 local sum=0
 for j=1,#base do
  sum=sum+(M.TRIGGER_PULL[j] or 0)*t
  out[j]=mul(axis_angle(n.X,n.Y,n.Z,sum),base[j])
 end
 for j=#base+1,#out do out[j]=nil end
 return out
end

-- ---- 2. model ---------------------------------------------------------------------
local function finger_of(name)
 local l=string.lower(tostring(name or ''))
 if l:find('thumb',1,true) then return 'thumb' end
 if l:find('index',1,true) then return 'index' end
 if l:find('middle',1,true) then return 'middle' end
 if l:find('ring',1,true) then return 'ring' end
 if l:find('pinky',1,true) or l:find('little',1,true) then return 'pinky' end
 return nil
end
M.finger_of=finger_of

-- bones: list of {name=, parent=, p={X,Y,Z}, q={X,Y,Z,W}} - the finger bones of ONE hand and
-- the bone they hang from, all in one space (component space), in the hand's REST pose.
-- side: 'left' / 'right'. Returns a model, or nil and why.
function M.model(bones,side)
 if type(bones)~='table' then return nil,'no bones' end
 local by={}
 for _,b in ipairs(bones) do by[b.name]=b end
 -- chains: for each finger its bones, knuckle first (a bone whose parent is not that finger)
 local chains={}
 for _,b in ipairs(bones) do
  local f=finger_of(b.name)
  if f then
   local parent=by[b.parent]
   if not parent or finger_of(parent.name)~=f then chains[f]={b} end
  end
 end
 for f,chain in pairs(chains) do
  local grew=true
  while grew and #chain<4 do
   grew=false
   for _,b in ipairs(bones) do
    if b.parent==chain[#chain].name and finger_of(b.name)==f then chain[#chain+1]=b;grew=true;break end
   end
  end
 end
 for _,f in ipairs(M.FINGERS) do
  if not chains[f] or #chains[f]<2 then return nil,'no '..f..' bones' end
 end
 local hand=by[chains.middle[1].parent]
 if not hand then return nil,'the bone the fingers hang from is missing' end
 local function d3(a,b) return b.p.X-a.p.X,b.p.Y-a.p.Y,b.p.Z-a.p.Z end
 -- along the fingers (the four fingers' own directions, averaged)
 local fx,fy,fz=0,0,0
 for _,f in ipairs({'index','middle','ring','pinky'}) do
  local c=chains[f]
  local x,y,z=unit(d3(c[1],c[#c]))
  if not x then return nil,f..' has no length' end
  fx,fy,fz=fx+x,fy+y,fz+z
 end
 fx,fy,fz=unit(fx,fy,fz)
 if not fx then return nil,'fingers have no common direction' end
 -- across the knuckles, index to little finger, square to the fingers
 local lx,ly,lz=d3(chains.index[1],chains.pinky[1])
 local k=dot(lx,ly,lz,fx,fy,fz)
 lx,ly,lz=unit(lx-fx*k,ly-fy*k,lz-fz*k)
 if not lx then return nil,'knuckles are in one place' end
 -- out of the palm. Unreal's spaces are left-handed: fingers x knuckle-line points out of
 -- the palm on a LEFT hand and out of its back on a RIGHT hand.
 local nx,ny,nz=cross(fx,fy,fz,lx,ly,lz)
 if side=='right' then nx,ny,nz=-nx,-ny,-nz end
 -- two checks from the hand's own shape, for the log (a rest pose is slightly curled, and
 -- the thumb sits on the palm side)
 local bend=0
 for _,f in ipairs({'index','middle','ring','pinky'}) do
  local c=chains[f]
  if #c>=3 then
   local ax,ay,az=d3(c[1],c[2]);local bx,by2,bz=d3(c[2],c[3])
   local cx,cy,cz=cross(ax,ay,az,bx,by2,bz)          -- the way this finger is already bent
   local wx,wy,wz=cross(ax,ay,az,nx,ny,nz)           -- the way it will be curled
   bend=bend+dot(cx,cy,cz,wx,wy,wz)
  end
 end
 local tc=chains.thumb
 local tx,ty,tz=d3(chains.index[1],tc[#tc])
 local model={side=side,hand=hand.name,palm={X=nx,Y=ny,Z=nz},along={X=fx,Y=fy,Z=fz},across={X=lx,Y=ly,Z=lz},
  bend_agrees=bend>0,thumb_agrees=dot(tx,ty,tz,nx,ny,nz)>0,bones={},count=0}
 local size=sqrt((chains.middle[1].p.X-hand.p.X)^2+(chains.middle[1].p.Y-hand.p.Y)^2+(chains.middle[1].p.Z-hand.p.Z)^2)
 for _,f in ipairs(M.FINGERS) do
  local c=chains[f]
  local dx,dy,dz=unit(d3(c[1],c[#c]))
  local ax,ay,az
  if f=='thumb' then
   -- the thumb closes toward the middle of the palm, a little in front of it
   local mx=(chains.index[1].p.X+chains.pinky[1].p.X)/2+nx*size*0.30-c[1].p.X
   local my=(chains.index[1].p.Y+chains.pinky[1].p.Y)/2+ny*size*0.30-c[1].p.Y
   local mz=(chains.index[1].p.Z+chains.pinky[1].p.Z)/2+nz*size*0.30-c[1].p.Z
   local kk=dot(mx,my,mz,dx,dy,dz)
   local ux,uy,uz=unit(mx-dx*kk,my-dy*kk,mz-dz*kk)
   if not ux then return nil,'thumb points at the palm' end
   ax,ay,az=unit(cross(dx,dy,dz,ux,uy,uz))
  else
   ax,ay,az=unit(cross(dx,dy,dz,nx,ny,nz))
  end
  if not ax then return nil,f..' has no curl direction' end
  for j,b in ipairs(c) do
   if j<=3 then
    local parent=by[b.parent]
    local lx2,ly2,lz2=rot(inv(b.q),ax,ay,az) -- the curl direction as this bone sees it
    model.bones[#model.bones+1]={name=b.name,parent=b.parent,finger=f,joint=j,
     rest=mul(inv(parent.q),b.q),axis={X=lx2,Y=ly2,Z=lz2},
     bend=(f=='thumb' and M.THUMB_BEND or M.BEND)[j]}
    model.count=model.count+1
   end
  end
 end
 return model
end

-- ---- 3. solve ---------------------------------------------------------------------
-- curls: {thumb=,index=,middle=,ring=,pinky=}; hand_q: the hand bone's rotation NOW, in the
-- space the answers are wanted in. out: optional list to refill. Returns {{name=,q=},...}
-- parents before children.
function M.solve(model,curls,hand_q,out)
 out=out or {}
 local known={[model.hand]=hand_q}
 for i,b in ipairs(model.bones) do
  local c=tonumber(curls[b.finger]) or 0
  local q=mul(b.rest,axis_angle(b.axis.X,b.axis.Y,b.axis.Z,b.bend*c))
  local world=mul(known[b.parent] or hand_q,q)
  known[b.name]=world
  local o=out[i]
  if not o then o={};out[i]=o end
  o.name=b.name;o.q=world
 end
 for i=#model.bones+1,#out do out[i]=nil end
 return out
end

-- curls move toward a pose at a steady speed; returns true when any curl changed in this
-- call (so the last step, which lands exactly on the pose, is written too)
function M.ease(cur,pose,dt)
 local target=M.CURLS[pose] or M.CURLS[M.OPEN]
 local step=M.SPEED*math.max(0,dt or 0)
 local changed=false
 for _,f in ipairs(M.FINGERS) do
  local c,t=cur[f] or 0,target[f]
  local d=t-c
  if d~=0 then
   changed=true
   if abs(d)<=step then c=t else c=c+(d>0 and step or -step) end
   cur[f]=c
  end
 end
 return changed
end

-- ---- 1. picker --------------------------------------------------------------------
-- A touch signal is only believed once it has been seen to work on these controllers:
-- seen ON at a moment the finger was certainly there, and seen OFF at some time.
-- strict (the trigger: one sensor, one finger): if it is ever OFF while the finger is
-- certainly there for a third of a second, it is not believed for the rest of the session.
-- Not strict (the thumb: several sensors, and the controller may only pass on some of them):
-- being off while a thumb button is pressed proves nothing.
local function trust(strict)
 local t={state='unknown',on=0,off=0,bad=0,strict=strict==true}
 -- value: the signal (true/false/nil); sure: the finger is certainly on the control now
 function t:see(value,sure,dt)
  if self.state=='no' then return end
  if value==nil then return end
  if sure then
   if value then self.on=self.on+1;self.bad=0
   elseif self.strict then
    self.bad=self.bad+(dt or 0)
    if self.bad>=0.33 then self.state='no' end
   end
  elseif not value then self.off=self.off+1 end
  if self.state=='unknown' and self.on>=4 and self.off>=4 then self.state='yes' end
 end
 return t
end
M.trust=trust

-- One hand. update(inp,dt) -> pose number.
-- inp: grip (bool), trig (0..1), index_touch (bool|nil: finger resting on the trigger),
--      thumb_touch (bool|nil: thumb on a button, the stick or the thumb rest),
--      thumb_pressed (bool: a thumb button or the stick is pressed down)
function M.picker()
 local self={pose=M.OPEN,want=M.OPEN,since=0,index=trust(true),thumb=trust(false),changes=0}
 -- V316: the touch signals are also learned while the hand HOLDS something (firing a gun is
 -- the surest "finger on the trigger" there is). Until now they were only learned while the
 -- hand was empty, and a right hand that never pulled its trigger empty never got to pose.
 function self:learn(inp,dt)
  local trig=tonumber(inp.trig) or 0
  self.index:see(inp.index_touch,trig>=M.TRIG_SURE,math.max(0,dt or 0))
  self.thumb:see(inp.thumb_touch,inp.thumb_pressed==true,math.max(0,dt or 0))
 end
 function self:update(inp,dt)
  dt=math.max(0,dt or 0)
  local trig=tonumber(inp.trig) or 0
  self:learn(inp,dt)
  local pulling=trig>=M.TRIG_ON
  -- is the index finger off the trigger / the thumb in the air? nil = cannot tell
  local index_up,thumb_up=nil,nil
  if self.index.state=='yes' then index_up=(not pulling) and inp.index_touch==false end
  if self.thumb.state=='yes' then thumb_up=inp.thumb_pressed~=true and inp.thumb_touch==false end
  -- V310 ("I want them to use capacitive touch only"): the pose comes from where the
  -- fingers are, never from a button on its own. Nothing sensed = the hand stays open.
  -- The grip only turns a hand that already rests on the controller into a fist.
  local want
  if index_up==nil and thumb_up==nil then want=M.OPEN
  -- V314: only ONE of the two fingers can be sensed on this hand: no pointing and no thumbs
  -- up from half the picture (a hand whose trigger touch never arrived showed a thumbs up
  -- whenever the thumb was lifted: "stuck in a thumbs up"). It rests or opens, nothing more.
  elseif index_up==nil or thumb_up==nil then
   local up=index_up==true or thumb_up==true
   want=up and M.OPEN or (inp.grip and M.FIST or M.RELAXED)
  elseif index_up==true and thumb_up==true then want=M.OPEN
  elseif index_up==true then want=M.POINT
  elseif thumb_up==true then want=M.THUMB
  elseif inp.grip then want=M.FIST
  else want=M.RELAXED end
  if want~=self.want then self.want=want;self.since=0 else self.since=self.since+dt end
  if self.pose~=self.want and self.since>=M.SETTLE then self.pose=self.want;self.changes=self.changes+1 end
  return self.pose
 end
 return self
end

-- ---- 4. what other players are sent -------------------------------------------------
-- "AFVRG <number> <left> <right>". Older builds do not know the word and drop the line.
M.TAG='AFVRG'
function M.encode(seq,left,right)
 return string.format('%s %d %d %d',M.TAG,math.floor(tonumber(seq) or 0)%1000000,tonumber(left) or 0,tonumber(right) or 0)
end
function M.decode(text)
 if type(text)~='string' or #text>40 then return nil end
 local seq,l,r=text:match('^AFVRG (%d+) (%d) (%d)$')
 if not seq then return nil end
 l,r=tonumber(l),tonumber(r)
 if l>M.FIST or r>M.FIST then return nil end
 return tonumber(seq),l,r
end
return M
