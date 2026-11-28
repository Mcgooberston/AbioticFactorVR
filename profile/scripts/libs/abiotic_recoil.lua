-- V156: recoil kick on our visible gun. Pure logic (no game calls).
-- Each shot pushes the gun back along its barrel and tips the muzzle up; it
-- springs back to where the hand holds it within a tenth of a second or so.
-- Steadied with the left hand on the foregrip the kick is much smaller.
local M={}

-- back: cm along the barrel, rise: degrees muzzle up, side: degrees (random
-- left/right), tau: seconds to settle (time constant)
M.PROFILES={
 -- V262: looked for FIRST. The laser pistol's model is "LaserPistol/SK_EnergyPistol": it matched
 -- "pistol" below before "laser" and kicked 6 degrees on every tick of its beam (2026-11-22 log:
 -- 11 kicks, 230 frames of the gun being pushed about while the beam was on).
 -- Beams, streams, crossbows / bows and the quill rifle: no kick (as in the flat game).
 {tokens={'laser','energy','beam','deatom','disintegrat','atomiz','thrower','vacuum','spray','hose','extinguisher','crossbow','bow','quill'},back=0,rise=0,side=0,tau=0.05},
 {tokens={'shotgun','blunderbuss','scrapshot','boomstick'},back=4.5,rise=9,side=1.5,tau=0.11},
 {tokens={'launcher','rocket','cannon'},back=5.0,rise=8,side=1.0,tau=0.15},
 {tokens={'magnum','revolver','deagle'},back=3.0,rise=10,side=1.5,tau=0.09},
 {tokens={'pistol','handgun','9mm','sidearm'},back=2.2,rise=6,side=1.0,tau=0.07},
 {tokens={'smg','rifle','carbine','assault','lmg','_ar','machinegun'},back=1.4,rise=2.5,side=0.8,tau=0.06},
}
M.DEFAULT={back=2.0,rise=4,side=0.8,tau=0.08}
M.SUPPORTED=0.45 -- left hand on the foregrip
M.MAX_STACK=2.2  -- full auto: the kick builds up to at most this many shots

function M.profile(asset)
 local l=string.lower(tostring(asset or ''))
 for _,p in ipairs(M.PROFILES) do
  for _,t in ipairs(p.tokens) do if l:find(t,1,true) then return p end end
 end
 return M.DEFAULT
end

function M.new(settings)
 local self={back=0,rise=0,side=0,tau=0.08,shots=0,settings=settings or {}}
 -- strength: 0 = off, 1 = normal, 2 = double
 function self:strength()
  local s=tonumber(self.settings.strength);if s==nil then s=1 end
  return math.max(0,math.min(2,s))
 end
 function self:shot(asset,supported,rand)
  local p=M.profile(asset)
  local k=self:strength()*(supported and M.SUPPORTED or 1)
  if k<=0 or (p.back<=0 and p.rise<=0) then return false end
  rand=rand or math.random
  self.tau=p.tau
  self.back=math.min(self.back+p.back*k,p.back*k*M.MAX_STACK)
  self.rise=math.min(self.rise+p.rise*k,p.rise*k*M.MAX_STACK)
  self.side=self.side+(rand()*2-1)*p.side*k
  self.side=math.max(-p.side*k*M.MAX_STACK,math.min(p.side*k*M.MAX_STACK,self.side))
  self.shots=self.shots+1
  return true
 end
 -- advance by dt seconds; returns back(cm), rise(deg), side(deg)
 function self:step(dt)
  dt=math.max(0,math.min(0.1,tonumber(dt) or 0))
  local f=math.exp(-dt/math.max(0.01,self.tau))
  self.back,self.rise,self.side=self.back*f,self.rise*f,self.side*f
  if math.abs(self.back)<0.01 and math.abs(self.rise)<0.02 and math.abs(self.side)<0.02 then
   self.back,self.rise,self.side=0,0,0
  end
  return self.back,self.rise,self.side
 end
 function self:active() return self.back~=0 or self.rise~=0 or self.side~=0 end
 function self:clear() self.back,self.rise,self.side=0,0,0 end
 return self
end

-- ---- math (Unreal conventions: X forward, Y right, Z up, pitch + = nose up) ----
local rad=math.pi/180
function M.quat_from_rotator(r)
 local p,y,ro=(r.Pitch or 0)*rad/2,(r.Yaw or 0)*rad/2,(r.Roll or 0)*rad/2
 local SP,CP=math.sin(p),math.cos(p)
 local SY,CY=math.sin(y),math.cos(y)
 local SR,CR=math.sin(ro),math.cos(ro)
 return {X=CR*SP*SY-SR*CP*CY,Y=-CR*SP*CY-SR*CP*SY,Z=CR*CP*SY-SR*SP*CY,W=CR*CP*CY+SR*SP*SY}
end
function M.rotator_from_quat(q)
 local X,Y,Z,W=q.X,q.Y,q.Z,q.W
 local sing=Z*X-W*Y
 local yy=2*(W*Z+X*Y);local yx=1-2*(Y*Y+Z*Z)
 local yaw=math.atan(yy,yx)/rad
 local pitch,roll
 local TH=0.4999995
 if sing<-TH then
  pitch=-90;roll=-yaw-2*math.atan(X,W)/rad
 elseif sing>TH then
  pitch=90;roll=yaw-2*math.atan(X,W)/rad
 else
  pitch=math.asin(2*sing)/rad
  roll=math.atan(-2*(W*X+Y*Z),1-2*(X*X+Y*Y))/rad
 end
 local function norm(a) a=(a+180)%360-180;return a end
 return {Pitch=norm(pitch),Yaw=norm(yaw),Roll=norm(roll)}
end
function M.quat_mul(a,b)
 return {
  X=a.W*b.X+a.X*b.W+a.Y*b.Z-a.Z*b.Y,
  Y=a.W*b.Y-a.X*b.Z+a.Y*b.W+a.Z*b.X,
  Z=a.W*b.Z+a.X*b.Y-a.Y*b.X+a.Z*b.W,
  W=a.W*b.W-a.X*b.X-a.Y*b.Y-a.Z*b.Z}
end
function M.quat_axis(ax,deg)
 local n=math.sqrt(ax.X*ax.X+ax.Y*ax.Y+ax.Z*ax.Z)
 if n<1e-6 then return {X=0,Y=0,Z=0,W=1} end
 local s=math.sin(deg*rad/2)/n
 return {X=ax.X*s,Y=ax.Y*s,Z=ax.Z*s,W=math.cos(deg*rad/2)}
end
function M.rotate(q,v)
 local ux,uy,uz,w=q.X,q.Y,q.Z,q.W
 local tx=2*(uy*v.Z-uz*v.Y);local ty=2*(uz*v.X-ux*v.Z);local tz=2*(ux*v.Y-uy*v.X)
 return {X=v.X+w*tx+(uy*tz-uz*ty),Y=v.Y+w*ty+(uz*tx-ux*tz),Z=v.Z+w*tz+(ux*ty-uy*tx)}
end
local function cross(a,b) return {X=a.Y*b.Z-a.Z*b.Y,Y=a.Z*b.X-a.X*b.Z,Z=a.X*b.Y-a.Y*b.X} end
local function unit(v)
 local n=math.sqrt(v.X*v.X+v.Y*v.Y+v.Z*v.Z)
 if n<1e-6 then return nil end
 return {X=v.X/n,Y=v.Y/n,Z=v.Z/n}
end

-- The gun's relative place in its parent with the kick on top.
-- base_loc/base_rot: where the hand holds it; barrel: the barrel direction in
-- the gun's own space (towards the muzzle); back/rise/side from step().
function M.kicked(base_loc,base_rot,barrel,back,rise,side)
 local d=unit(barrel);if not d then return base_loc,base_rot end
 -- the gun's own "up", square to the barrel
 local up={X=0,Y=0,Z=1}
 local dot=d.X*up.X+d.Y*up.Y+d.Z*up.Z
 up=unit({X=up.X-d.X*dot,Y=up.Y-d.Y*dot,Z=up.Z-d.Z*dot}) or {X=1,Y=0,Z=0}
 local q=M.quat_from_rotator(base_rot)
 local lo={X=-d.X*back+up.X*back*0.15,Y=-d.Y*back+up.Y*back*0.15,Z=-d.Z*back+up.Z*back*0.15}
 local po=M.rotate(q,lo)
 local loc={X=base_loc.X+po.X,Y=base_loc.Y+po.Y,Z=base_loc.Z+po.Z}
 -- muzzle up: turn the barrel towards "up"; side: about "up"
 local kick=M.quat_mul(M.quat_axis(up,side),M.quat_axis(cross(d,up),rise))
 local rot=M.rotator_from_quat(M.quat_mul(q,kick))
 return loc,rot
end

return M
