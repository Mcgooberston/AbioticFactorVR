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
 -- (V341: crossbows, bows and the quill rifle are no longer in this list - the game's own table below has them.)
 {tokens={'laser','energy','beam','deatom','disintegrat','atomiz','thrower','vacuum','spray','hose','extinguisher'},back=0,rise=0,side=0,tau=0.05},
 {tokens={'shotgun','blunderbuss','scrapshot','boomstick'},back=4.5,rise=9,side=1.5,tau=0.11},
 {tokens={'launcher','rocket','cannon'},back=5.0,rise=8,side=1.0,tau=0.15},
 {tokens={'magnum','revolver','deagle'},back=3.0,rise=10,side=1.5,tau=0.09},
 {tokens={'pistol','handgun','9mm','sidearm'},back=2.2,rise=6,side=1.0,tau=0.07},
 {tokens={'smg','rifle','carbine','assault','lmg','_ar','machinegun'},back=1.4,rise=2.5,side=0.8,tau=0.06},
}
M.DEFAULT={back=2.0,rise=4,side=0.8,tau=0.08}

-- V341 ("use FModel to add the correct amount of recoil to all ranged weapons. The in game
-- amount of recoil"): the game's own numbers, read from its files.
--
-- Every weapon row of ItemTable_Weapons has a RecoilAmount. What the game does with it on a
-- shot (Abiotic_PlayerCharacter: TriggerRecoilTimelines / DetermineRecoilOutcome):
--   * the gun's aim rises by 3.0 x a curve that peaks at 0.962 after 0.15 s and is back at 0
--     after 0.25 s  -> 2.9 degrees, THE SAME FOR EVERY GUN;
--   * if RecoilAmount > 0, for 0.08 s the view is pushed every frame: up by 1/8 (x 2.5, the
--     game's legacy look scale = 0.31 degrees a frame, about 1.6 degrees at 60 frames a second,
--     the same for every gun), and sideways by a random amount up to RecoilAmount x 0.5 / 8
--     (x 2.5) a frame - about 0.78 degrees per point of RecoilAmount, left or right.
--     (Both shrink with the character's shooting skill: up to half, sideways to a tenth.)
-- So in the game the WEAPON decides how far the shot throws the aim sideways; the rise is one
-- size for all. Here that becomes our visible gun's kick: rise 2.9 + 1.6 degrees, sideways
-- 0.78 x RecoilAmount degrees. The push back along the barrel is the mod's own (the game only
-- has an animation for it), sized by the same RecoilAmount: 0.3 + 0.6 cm per point.
-- RecoilAmount 0 (flamethrower, electro thrower, vacuum): no kick at all, as in the game.
-- A model shared by a weapon's upgrades has the base weapon's amount.
M.GAME_RISE=2.9
M.GAME_CLIMB=1.56
M.GAME_SIDE=0.78
M.GAME_BACK0,M.GAME_BACK=0.3,0.6
M.GAME_TAU=0.085
M.GAME={
 ['sk_crossbow_lodestone']=0.1, -- crossbow_lode 0.1
 ['sk_disklauncher']=1, -- disc_launcher 1, disc_launcher_U1 1
 ['sk_doublebarrelshotgun']=7, -- shotgun_doublebarrel 7, shotgun_doublebarrel_U1 7
 ['sk_electrothrower']=0, -- electrothrower 0
 ['sk_energypistol']=0.1, -- pistol_energy 0.1, pistol_energy_U1 0.1
 ['sk_flamethrower']=0, -- flamethrower 0
 ['sk_gatekeeperassaultrifle']=2, -- rifle_assault 2
 ['sk_glove_mage']=1, -- offhand_mageglove 1
 ['sk_heavylaser']=0.6, -- heavy_laser 0.6
 ['sk_magbow']=1, -- crossbow_science 1, crossbow_magbow_U1 1
 ['sk_netlauncher']=1, -- net_launcher 1
 ['sk_officecrossbow_u1']=0.1, -- crossbow_U1 0.1
 ['sk_pipepistol']=0.4, -- pistol_pipe 0.4, pistol_pipe_U1 0.4
 ['sk_pistol_gatekeeper']=5, -- pistol_gk 5
 ['sk_rifle_groupe']=3, -- rifle_groupe 3
 ['sk_rifle_groupe_u1']=3, -- rifle_groupe_U1 3
 ['sk_rocketlauncher']=0.2, -- rocketlauncher 0.2
 ['sk_shotgun_military_fix']=5, -- shotgun_military 5
 ['sk_shotgun_military_u1']=5.35, -- shotgun_military_U1 5.35, shotgun_military_U2 5
 ['sk_smg']=3, -- smg_military 3
 ['sk_smg_u1']=3, -- smg_military_U1 3, smg_military_U2 3
 ['sk_sniper_rifle_u1']=2.5, -- rifle_sniper_U1 2.5, rifle_sniper_U2 2
 ['sk_sniperrifle']=3, -- rifle_sniper 3
 ['sk_weapon_magnum']=5, -- magnum_military 5
 ['sk_weapon_magnum_u1']=5, -- magnum_military_U1 5
 ['sk_weapon_officecrossbow']=0.1, -- crossbow 0.1
 ['sk_weapon_pistol_security_bw']=2.5, -- pistol_security 2.5
 ['sk_weapon_pistol_security_tapedlight_bw']=2.4, -- pistol_security_flashlight 2.4
 ['sk_weapon_pistol_security_u1']=2.2, -- pistol_security_U1 2.2
 ['sk_weapon_pistol_security_u2']=2, -- pistol_security_U2 2
 ['sk_weapon_quillrifle_new']=0.7, -- quillrifle 0.7
 ['sk_weapon_shotgun_makeshift']=4, -- scrapshot 4
 ['sk_weapon_shotgun_makeshift_fl']=3.9, -- scrapshot_flashlight 3.9, scrapshot_U1 3.9
 ['sk_weapon_vacuum']=0, -- vacuum 0, vacuum_U2 0
 ['sm_crossbow_lodestone']=0.1, -- crossbow_lode 0.1
 ['sm_disklauncher']=1, -- disc_launcher 1, disc_launcher_U1 1
 ['sm_electrothrower']=0, -- electrothrower 0
 ['sm_energypistol']=0.1, -- pistol_energy 0.1, pistol_energy_U1 0.1
 ['sm_flamethrower']=0, -- flamethrower 0
 ['sm_gatekeeperassaultrifle']=2, -- rifle_assault 2
 ['sm_gkpistol']=5, -- pistol_gk 5
 ['sm_glove_mage']=1, -- offhand_mageglove 1
 ['sm_heavylaser']=0.6, -- heavy_laser 0.6
 ['sm_magbow']=1, -- crossbow_science 1, crossbow_magbow_U1 1
 ['sm_netgun']=1, -- net_launcher 1
 ['sm_officecrossbow']=0.1, -- crossbow 0.1
 ['sm_officecrossbow_u1']=0.1, -- crossbow_U1 0.1
 ['sm_pipepistol']=0.4, -- pistol_pipe 0.4, pistol_pipe_U1 0.4
 ['sm_rifle_groupe']=3, -- rifle_groupe 3
 ['sm_rifle_groupe_u1']=3, -- rifle_groupe_U1 3
 ['sm_rocketlauncher']=0.2, -- rocketlauncher 0.2
 ['sm_shotgun_doublebarrel']=7, -- shotgun_doublebarrel 7, shotgun_doublebarrel_U1 7
 ['sm_shotgun_military']=5, -- shotgun_military 5
 ['sm_shotgun_military_u1']=5.35, -- shotgun_military_U1 5.35, shotgun_military_U2 5
 ['sm_smg_military']=3, -- smg_military 3
 ['sm_smg_u1']=3, -- smg_military_U1 3, smg_military_U2 3
 ['sm_sniper_rifle_u1']=2.5, -- rifle_sniper_U1 2.5, rifle_sniper_U2 2
 ['sm_sniperrifle']=3, -- rifle_sniper 3
 ['sm_weapon_magnum']=5, -- magnum_military 5
 ['sm_weapon_magnum_u1']=5, -- magnum_military_U1 5
 ['sm_weapon_pistol_security']=2.5, -- pistol_security 2.5
 ['sm_weapon_pistol_security_tapedlight']=2.4, -- pistol_security_flashlight 2.4
 ['sm_weapon_pistol_security_u1']=2.2, -- pistol_security_U1 2.2
 ['sm_weapon_pistol_security_u2']=2, -- pistol_security_U2 2
 ['sm_weapon_quillrifle']=0.7, -- quillrifle 0.7
 ['sm_weapon_shotgun_makeshift']=4, -- scrapshot 4
 ['sm_weapon_shotgun_makeshift_fl']=3.9, -- scrapshot_flashlight 3.9, scrapshot_U1 3.9
 ['sm_weapon_vacuum']=0, -- vacuum 0, vacuum_U2 0
}
local game_profiles={}
-- the game's RecoilAmount for a held model (by the model's own name), or nil
function M.game_amount(asset)
 local name=string.lower(tostring(asset or '')):match('([%w_]+)$')
 return name and M.GAME[name] or nil
end
M.SUPPORTED=0.45 -- left hand on the foregrip
M.MAX_STACK=2.2  -- full auto: the kick builds up to at most this many shots

function M.profile(asset)
 local l=string.lower(tostring(asset or ''))
 -- beams and streams first (see the first row of PROFILES): they "fire" many times a second
 -- here, and a kick on each of those shook the gun without end (V262). No kick.
 for _,t in ipairs(M.PROFILES[1].tokens) do if l:find(t,1,true) then return M.PROFILES[1] end end
 -- V341: then the game's own amount
 local r=M.game_amount(asset)
 if r then
  local p=game_profiles[r]
  if not p then
   if r<=0 then p={back=0,rise=0,side=0,tau=0.05,game=r}
   else p={back=M.GAME_BACK0+M.GAME_BACK*r,rise=M.GAME_RISE+M.GAME_CLIMB,side=M.GAME_SIDE*r,tau=M.GAME_TAU,game=r} end
   game_profiles[r]=p
  end
  return p
 end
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
