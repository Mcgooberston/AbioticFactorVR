-- V218: guns held the way the game holds them (no fitting per gun).
--
-- Measured on the game's own first-person arms: the game puts every gun on the
-- hand's "r_gun" bone with no offset of its own, and the animation moves that
-- bone per gun. So "how the game holds this gun" is one small transform:
-- r_gun seen from r_hand. The VR gun's place is stored in that same r_hand
-- space, so the game's numbers can be used as they are.
--
--   place      always the game's (plus one small shift for all guns)
--   direction  1 = along the controller (one direction for all guns: aiming
--                  feels the same with every gun)
--              2 = exactly as the game turns it (some long guns point across
--                  the body: the game holds them for two hands)
--   size       stays the fit's own
--
-- A gun the game has not been read for yet uses its fit until 1.5 s / 4 s after
-- it is drawn (the draw animation has to finish), then it is remembered.
-- Pure maths and decisions here; engine and file calls are handed in.
local M={VERSION='V222'}
M.FILE='abiotic_vr_v218_game_grips.json'
M.DUE={1.5,4.0}      -- s after the draw: first reading, final reading
M.MAX_CM=25          -- a grip further than this from the wrist is a bad reading
M.TURN_GUN=60        -- degrees: the most the hand is turned for a gun
M.TURN_ITEM=50       -- ... and for a melee weapon, tool or other item (beyond it: the item's own fit)
M.MOVE_MAX=15        -- cm: the most the wrist is moved
M.DEFAULTS={on=true,mode=1,wrist=true,rotation={Pitch=-171,Yaw=75,Roll=75},shift={X=0,Y=0,Z=0}}
-- read on 2026-11-15 (4 s after the draw); p = cm, q = rotation, both in r_hand space
M.SEEDS={
 ['SK_Shotgun_Military_Fix']={p={X=1.47,Y=-6.86,Z=-2.16},q={X=0.47085,Y=-0.52080,Z=-0.45963,W=0.54378}},
 ['SK_SniperRifle']={p={X=0.40,Y=-8.23,Z=-1.92},q={X=0.47084,Y=-0.52081,Z=-0.45974,W=0.54378}},
 ['SK_DoubleBarrelShotgun']={p={X=-0.36,Y=-8.91,Z=-2.29},q={X=0.33454,Y=-0.65723,Z=-0.57337,W=0.35673}},
 ['SK_PipePistol']={p={X=1.50,Y=-8.58,Z=-1.56},q={X=0.39754,Y=-0.63875,Z=-0.53333,W=0.38684}},
 ['SK_Rifle_Groupe_U1']={p={X=0.49,Y=-8.16,Z=-1.38},q={X=0.48827,Y=-0.53459,Z=-0.46572,W=0.50881}},
 ['SK_Weapon_Magnum']={p={X=3.33,Y=-7.92,Z=-1.58},q={X=0.50427,Y=-0.54202,Z=-0.45562,W=0.49429}},
 ['SK_Weapon_Pistol_Security_BW']={p={X=5.00,Y=-7.05,Z=-1.58},q={X=0.50399,Y=-0.53927,Z=-0.43406,W=0.51638}},
 ['SK_SMG_U1']={p={X=5.41,Y=-6.70,Z=-2.11},q={X=0.47085,Y=-0.52084,Z=-0.45962,W=0.54383}},
 ['SK_GatekeeperAssaultRifle']={p={X=2.50,Y=-8.42,Z=-1.54},q={X=0.44443,Y=-0.58538,Z=-0.50683,W=0.45038}},
 ['SK_Crossbow_Lodestone']={p={X=-2.59,Y=-12.34,Z=-2.60},q={X=0.32559,Y=-0.68325,Z=-0.58002,W=0.30137}},
 ['SK_Weapon_QuillRifle_New']={p={X=3.16,Y=-7.71,Z=-1.61},q={X=0.46432,Y=-0.53885,Z=-0.47468,W=0.51824}},
 ['SK_EnergyPistol']={p={X=7.13,Y=-7.33,Z=-1.33},q={X=0.50404,Y=-0.53926,Z=-0.43403,W=0.51645}},
 ['SK_Weapon_Pistol_Security_U2']={p={X=5.00,Y=-7.05,Z=-1.58},q={X=0.50409,Y=-0.53927,Z=-0.43403,W=0.51648}},
 ['SK_Weapon_OfficeCrossbow']={p={X=-1.06,Y=-7.52,Z=-3.25},q={X=0.32556,Y=-0.68321,Z=-0.58005,W=0.30128}},
 ['SK_HeavyLaser']={p={X=1.13,Y=-7.05,Z=-2.42},q={X=0.47088,Y=-0.52081,Z=-0.45970,W=0.54380}},
}

local function qmul(a,b)
 return {X=a.W*b.X+a.X*b.W+a.Y*b.Z-a.Z*b.Y,Y=a.W*b.Y-a.X*b.Z+a.Y*b.W+a.Z*b.X,
         Z=a.W*b.Z+a.X*b.Y-a.Y*b.X+a.Z*b.W,W=a.W*b.W-a.X*b.X-a.Y*b.Y-a.Z*b.Z}
end
local function qinv(q) return {X=-q.X,Y=-q.Y,Z=-q.Z,W=q.W} end
local function qrot(q,v)
 local x,y,z,w=q.X,q.Y,q.Z,q.W
 local cx,cy,cz=y*v.Z-z*v.Y,z*v.X-x*v.Z,x*v.Y-y*v.X
 local dx,dy,dz=y*cz-z*cy,z*cx-x*cz,x*cy-y*cx
 return {X=v.X+2*(w*cx+dx),Y=v.Y+2*(w*cy+dy),Z=v.Z+2*(w*cz+dz)}
end
M.qmul,M.qinv,M.qrot=qmul,qinv,qrot
local function fin(n) n=tonumber(n);return n and n==n and math.abs(n)<1e7 and n or nil end
local function vec(v) if type(v)~='table' and type(v)~='userdata' then return nil end
 local x,y,z=fin(v.X or v.x),fin(v.Y or v.y),fin(v.Z or v.z);if not (x and y and z) then return nil end;return {X=x,Y=y,Z=z} end
local function quat(q) if type(q)~='table' and type(q)~='userdata' then return nil end
 local x,y,z,w=fin(q.X or q.x),fin(q.Y or q.y),fin(q.Z or q.z),fin(q.W or q.w);if not (x and y and z and w) then return nil end
 local n=math.sqrt(x*x+y*y+z*z+w*w);if n<0.5 or n>1.5 then return nil end;return {X=x/n,Y=y/n,Z=z/n,W=w/n} end
M.vec,M.quat=vec,quat
-- Unreal quaternion -> rotator (FQuat::Rotator)
function M.rotator(q)
 local sing=q.Z*q.X-q.W*q.Y
 local yy,yx=2*(q.W*q.Z+q.X*q.Y),1-2*(q.Y*q.Y+q.Z*q.Z)
 local yaw=math.deg(math.atan(yy,yx))
 local pitch,roll
 if sing<-0.4999995 then pitch=-90;roll=-yaw-2*math.deg(math.atan(q.X,q.W))
 elseif sing>0.4999995 then pitch=90;roll=yaw-2*math.deg(math.atan(q.X,q.W))
 else pitch=math.deg(math.asin(2*sing));roll=math.deg(math.atan(-2*(q.W*q.X+q.Y*q.Z),1-2*(q.X*q.X+q.Y*q.Y))) end
 return {Pitch=pitch,Yaw=yaw,Roll=(roll+180)%360-180}
end
-- r_gun seen from r_hand. Both given in the same space (the arms' own): T = place, Q = rotation.
function M.relative(hand_t,hand_q,gun_t,gun_q)
 local ht,hq,gt,gq=vec(hand_t),quat(hand_q),vec(gun_t),quat(gun_q)
 if not (ht and hq and gt and gq) then return nil end
 local p=qrot(qinv(hq),{X=gt.X-ht.X,Y=gt.Y-ht.Y,Z=gt.Z-ht.Z})
 if math.sqrt(p.X*p.X+p.Y*p.Y+p.Z*p.Z)>M.MAX_CM then return nil end
 return p,qmul(qinv(hq),gq)
end
-- the short model name ("SkeletalMesh /Game/.../SK_SMG_U1.SK_SMG_U1" -> "SK_SMG_U1")
function M.short(asset)
 local s=tostring(asset or '')
 return s:match('([^/%.%s]+)$') or s
end
local function num(v,dflt) v=tonumber(v);if v==nil or v~=v then return dflt end;return v end
-- settings: {on, mode, rotation, offset, own={[short]=true}} (nil fields = defaults)
-- grip: {p,q} or nil. Returns location, rotation, how  (nil = use the gun's own fit)
-- V222: kind 'item' = melee weapons, tools and everything else in the right
-- hand. An item keeps the DIRECTION of its own fit (how it points from the
-- controller: swings and tools feel the same); the game gives the grip point,
-- and the hand turns at the wrist to hold it there as the game does.
function M.resolve(settings,grip,short,kind,fit_rot)
 local s=type(settings)=='table' and settings or {}
 if s.on==false then return nil,nil,'off' end
 if kind=='item' and s.items==false then return nil,nil,'items off' end
 if type(s.own)=='table' and s.own[short]==true then return nil,nil,'own fit' end
 if type(grip)~='table' or not vec(grip.p) or not quat(grip.q) then return nil,nil,'not read yet' end
 local p=vec(grip.p)
 if tonumber(s.mode)==2 then return p,M.rotator(quat(grip.q)),'exact' end
 if kind=='item' then
  if type(fit_rot)~='table' then return nil,nil,'no fit direction' end
  return p,{Pitch=num(fit_rot.Pitch,0),Yaw=num(fit_rot.Yaw,0),Roll=num(fit_rot.Roll,0)},'item'
 end
 local o=type(s.shift)=='table' and s.shift or M.DEFAULTS.shift
 local r=type(s.rotation)=='table' and s.rotation or M.DEFAULTS.rotation
 return {X=p.X+num(o.X,0),Y=p.Y+num(o.Y,0),Z=p.Z+num(o.Z,0)},
        {Pitch=num(r.Pitch,M.DEFAULTS.rotation.Pitch),Yaw=num(r.Yaw,M.DEFAULTS.rotation.Yaw),Roll=num(r.Roll,M.DEFAULTS.rotation.Roll)},'controller'
end

-- Unreal rotator (degrees) -> quaternion (FRotator::Quaternion)
function M.quat_from_rotator(r)
 local p,y,ro=math.rad(num(r.Pitch,0))/2,math.rad(num(r.Yaw,0))/2,math.rad(num(r.Roll,0))/2
 local sp,cp,sy,cy,sr,cr=math.sin(p),math.cos(p),math.sin(y),math.cos(y),math.sin(ro),math.cos(ro)
 return {X=cr*sp*sy-sr*cp*cy,Y=-cr*sp*cy-sr*cp*sy,Z=cr*cp*sy-sr*sp*cy,W=cr*cp*cy+sr*sp*sy}
end
-- V219: the wrist turn. The gun stays where the controller points it
-- (place gun_p, rotation gun_r, both in the hand's rest space); the visible
-- hand is turned so that it holds the gun exactly as the game does:
--   hand' o grip = gun   ->   hand' = gun o inverse(grip)
-- rest_p / rest_r: the r_hand bone's rest pose in the hand model's own space.
-- Returns the bone's new place and rotation (rotator) in that same space,
-- and how far it turned (degrees) and moved (cm).
function M.wrist(rest_p,rest_r,grip,gun_p,gun_r)
 local rp,gp=vec(rest_p),vec(gun_p)
 if not rp or not gp or type(rest_r)~='table' or type(gun_r)~='table' or type(grip)~='table' then return nil end
 local Gp,Gq=vec(grip.p),quat(grip.q)
 if not Gp or not Gq then return nil end
 local rq=M.quat_from_rotator(rest_r)
 local aq=qmul(M.quat_from_rotator(gun_r),qinv(Gq))
 local t=qrot(aq,Gp)
 local ap={X=gp.X-t.X,Y=gp.Y-t.Y,Z=gp.Z-t.Z}
 local w=qrot(rq,ap)
 local bq=qmul(rq,aq)
 local turned=math.deg(2*math.acos(math.min(1,math.abs(aq.W))))
 local moved=math.sqrt(ap.X*ap.X+ap.Y*ap.Y+ap.Z*ap.Z)
 return {X=rp.X+w.X,Y=rp.Y+w.Y,Z=rp.Z+w.Z},M.rotator(bq),turned,moved,bq
end
-- is the wrist turn wanted with these settings / this answer of resolve()?
function M.wrist_wanted(settings,how)
 local s=type(settings)=='table' and settings or {}
 return (how=='controller' or how=='item') and s.wrist~=false
end
-- an item in the world: its place / rotation seen from the hand bone, all in world space
-- (hand_q, item_q quaternions). Same result type as relative().
function M.relative_world(hand_t,hand_q,item_t,item_q) return M.relative(hand_t,hand_q,item_t,item_q) end

-- d: load() -> table or nil, save(table), log(s)
function M.new(d)
 local self={learned={},loaded=false,reads=0,bad=0}
 local function load()
  if self.loaded then return end
  self.loaded=true
  local ok,t=pcall(d.load)
  if ok and type(t)=='table' and type(t.grips)=='table' then
   for k,g in pairs(t.grips) do if type(g)=='table' and vec(g.p) and quat(g.q) then self.learned[k]={p=vec(g.p),q=quat(g.q),final=g.final==true} end end
  end
 end
 function self:get(asset)
  load()
  local k=M.short(asset)
  return self.learned[k] or M.SEEDS[k],k
 end
 -- is a reading still wanted for this gun?
 function self:wanted(asset)
  load()
  local k=M.short(asset)
  if M.SEEDS[k] then return false end
  local g=self.learned[k]
  return not (g and g.final)
 end
 -- returns true when the stored grip changed
 function self:put(asset,p,q,final)
  load()
  p,q=vec(p),quat(q)
  if not p or not q then self.bad=self.bad+1;return false end
  local k=M.short(asset)
  local old=self.learned[k]
  self.learned[k]={p=p,q=q,final=final==true}
  self.reads=self.reads+1
  local out={version=M.VERSION,grips={}}
  for name,g in pairs(self.learned) do out.grips[name]={p=g.p,q=g.q,final=g.final} end
  pcall(d.save,out)
  if not old then return true end
  local dot=math.abs(old.q.X*q.X+old.q.Y*q.Y+old.q.Z*q.Z+old.q.W*q.W)
  local dist=math.sqrt((old.p.X-p.X)^2+(old.p.Y-p.Y)^2+(old.p.Z-p.Z)^2)
  return dist>0.05 or dot<0.99999
 end
 return self
end
return M
