-- V98: working scopes with real magnification.
--
-- The flat game zooms by narrowing the camera and putting a scope mask in
-- front of it. A headset's view cannot be narrowed, so in VR that leaves only
-- the mask in your face (V96 / V97 probes: scope on, camera still 90 degrees).
--
-- Here a second camera sits at the muzzle and looks where the game is really
-- aiming (its own aim direction, which UEVR sets from the right controller).
-- Its picture is shown on a small round lens placed where a scope's eyepiece
-- would be, above the weapon hand. The camera's angle is worked out every
-- frame from how big the lens looks to your eye, so the magnification stays
-- what the slider says however near the eye is.
--
-- The second view costs frame time, so it only runs while the lens is close to
-- your eye or the game's own aim button is held. The game's mask is hidden for
-- you while a scoped weapon is held.
--
-- Pure decisions and maths here; the game calls are handed in.
local M={}
-- Weapons that get a scope without being told (part of the mesh name, magnification).
M.KNOWN={{'gatekeeperassaultrifle',2},{'sniper',6},{'magbow',3},{'crossbow',3},{'railrifle',4},{'rail_rifle',4},{'rifle_rail',4}}
M.LEARNED_MAG=4          -- a weapon the game itself scopes that is not in the list
M.MAG_MIN,M.MAG_MAX=1.5,12
M.BACK_CM,M.UP_CM=2,6    -- eyepiece: just behind the hand along the barrel, above the barrel line
                         -- (a controller cannot come as close to the face as a real scope does)
M.NO_MUZZLE_CM=60        -- camera this far ahead of the hand when the gun has no muzzle point
M.AHEAD_CM=3             -- camera this far beyond the muzzle
M.EYE_MIN_CM,M.EYE_MAX_CM=4,80
M.FOV_MIN,M.FOV_MAX=0.5,70
M.HYSTERESIS=1.2         -- switches off this much further away than it switches on
M.MAX_LOGGED=12
local function unit(x,y,z)
 local n=math.sqrt(x*x+y*y+z*z)
 if n~=n or n<1e-6 then return nil end
 return x/n,y/n,z/n,n
end
local function cross(ax,ay,az,bx,by,bz) return ay*bz-az*by,az*bx-ax*bz,ax*by-ay*bx end
-- V235: where the scope glass really is on each scoped gun's model, read from the
-- game's own meshes (FModel model exports, 2026-11-16). Mesh space, cm: x toward
-- the muzzle, z up, the glass is centred left-right. rear = the eyepiece (the end
-- at your eye), front = the far glass; r = radius.
M.SEATS={
 SK_SniperRifle={rear={x=0.04,z=16.23,r=1.22},front={x=34.69,z=16.23,r=2.36}},
 SK_Sniper_Rifle_U1={rear={x=0.04,z=16.23,r=1.22},front={x=34.69,z=16.23,r=2.36}},
 SK_GatekeeperAssaultRifle={rear={x=-1.55,z=16.86,r=1.31},front={x=9.42,z=16.86,r=0.87}},
 SK_Magbow={rear={x=2.25,z=13.67,r=2.14},front={x=35.43,z=13.67,r=1.36}},
 SK_OfficeCrossbow_U1={rear={x=2.43,z=5.33,r=1.38},front={x=9.06,z=5.33,r=1.38}},
}
-- the static-mesh twins of the same guns
M.SEATS.SM_SniperRifle=M.SEATS.SK_SniperRifle
M.SEATS.SM_Sniper_Rifle_U1=M.SEATS.SK_Sniper_Rifle_U1
M.SEATS.SM_GatekeeperAssaultRifle=M.SEATS.SK_GatekeeperAssaultRifle
M.SEATS.SM_Magbow=M.SEATS.SK_Magbow
M.SEATS.SM_OfficeCrossbow_U1=M.SEATS.SK_OfficeCrossbow_U1
M.SEAT_OUT_CM=0.15       -- the picture sits this far out of the rear glass, toward your eye
M.SEAT_SIZE_MIN,M.SEAT_SIZE_MAX=0.5,3
M.SEAT_NEAR_CM=22        -- (V235; replaced in V236 by the two below)
-- V236: a seated scope comes on when your head is BEHIND it, looking down it:
M.SEAT_REACH_CM=45       -- head at most this far behind the eyepiece (along the scope)
M.SEAT_OFF_AXIS_CM=18    -- and at most this far off the scope's line (V238: the headset's middle measured 8-11 cm off it while looking through)
M.SEAT_WIDE_CM=26        -- V259: also on up to this far off the line while the head faces along the barrel
M.SEAT_LOOK_DEG=25       -- V259: "faces along the barrel" = within this angle
-- V266: "lens trigger too low down, side to side is fine". Every "SCOPE on" of the 2026-11-23
-- log came with the head 26 cm off the scope's line: the scope came on at the very edge of the
-- wide zone, while the gun was still far BELOW the eye on its way up. Up and down is now
-- measured on its own: the scope's line may be at most this far below your eye line
-- (sideways keeps the limits above). While it shows, HYSTERESIS applies as before.
M.SEAT_BELOW_CM=13
-- head relative to the eyepiece in the gun's own directions: along (behind the eyepiece),
-- up (+ = your head is above the scope's line) and side
function M.behind3(head,eyepiece,frame)
 local vx,vy,vz=head.X-eyepiece.X,head.Y-eyepiece.Y,head.Z-eyepiece.Z
 local f,u,r=frame.f,frame.u,frame.r
 local along=-(vx*f.X+vy*f.Y+vz*f.Z)
 if not (u and r) then return along,nil,nil end
 return along,vx*u.X+vy*u.Y+vz*u.Z,vx*r.X+vy*r.Y+vz*r.Z
end
M.SEAT_AIM_MAX_DEG=20    -- the scope camera turns toward where the bullets land, up to this far from the scope's line
function M.behind(head,eyepiece,f)
 local vx,vy,vz=eyepiece.X-head.X,eyepiece.Y-head.Y,eyepiece.Z-head.Z
 local along=vx*f.X+vy*f.Y+vz*f.Z
 local px,py,pz=vx-along*f.X,vy-along*f.Y,vz-along*f.Z
 return along,math.sqrt(px*px+py*py+pz*pz)
end
-- The camera frame that looks from `from` at `point`, keeping the gun's up as near as it can.
function M.look_at(from,point,gun_frame)
 local dx,dy,dz,n=unit(point.X-from.X,point.Y-from.Y,point.Z-from.Z)
 if not dx then return nil end
 local f=gun_frame.f
 if dx*f.X+dy*f.Y+dz*f.Z<math.cos(math.rad(M.SEAT_AIM_MAX_DEG)) then return nil end
 local u=gun_frame.u
 local k=u.X*dx+u.Y*dy+u.Z*dz
 local ux,uy,uz=unit(u.X-k*dx,u.Y-k*dy,u.Z-k*dz)
 if not ux then return nil end
 local rx,ry,rz=cross(ux,uy,uz,dx,dy,dz)
 return {f={X=dx,Y=dy,Z=dz},u={X=ux,Y=uy,Z=uz},r={X=rx,Y=ry,Z=rz},bore=gun_frame.bore}
end
-- A point of the gun's model in the world. gun: where the visible gun is
-- (location, its forward / right / up directions, its scale).
function M.seat_point(gun,x,z)
 local k=gun.scale or 1
 local f,u,l=gun.f,gun.u,gun.location
 return {X=l.X+(f.X*x+u.X*z)*k,Y=l.Y+(f.Y*x+u.Y*z)*k,Z=l.Z+(f.Z*x+u.Z*z)*k}
end
-- 'SkeletalMesh /Game/.../SK_SniperRifle.SK_SniperRifle' -> 'SK_SniperRifle'
function M.short(asset)
 local text=tostring(asset or '')
 return text:match('([^%./%s]+)$') or text
end
function M.known_magnification(key)
 local lower=tostring(key or ''):lower()
 for _,entry in ipairs(M.KNOWN) do
  if lower:find(entry[1],1,true) then return entry[2] end
 end
 return nil
end
-- The gun's own frame from three things that are known for every weapon: the
-- weapon hand, the muzzle tip (may be nil) and the aim direction. "Up" is from
-- the hand toward the barrel line, so it rolls with the gun when it is canted.
function M.frame(hand,tip,aim)
 local fx,fy,fz=unit(aim.X,aim.Y,aim.Z)
 if not fx then return nil end
 local ux,uy,uz=nil,nil,nil
 local bore={X=hand.X,Y=hand.Y,Z=hand.Z} -- the point of the barrel line nearest the hand
 if tip then
  local tx,ty,tz=tip.X-hand.X,tip.Y-hand.Y,tip.Z-hand.Z
  local along=tx*fx+ty*fy+tz*fz
  local px,py,pz=tx-along*fx,ty-along*fy,tz-along*fz
  local length
  ux,uy,uz,length=unit(px,py,pz)
  if ux and length>=1.5 then bore={X=hand.X+px,Y=hand.Y+py,Z=hand.Z+pz} else ux=nil end
 end
 if not ux then
  -- No muzzle point, or the barrel runs through the hand: the world's up.
  local along=fz
  ux,uy,uz=unit(-along*fx,-along*fy,1-along*fz)
  if not ux then ux,uy,uz=unit(1,0,0) end -- aiming straight up or down
 end
 local rx,ry,rz=cross(ux,uy,uz,fx,fy,fz)
 return {f={X=fx,Y=fy,Z=fz},u={X=ux,Y=uy,Z=uz},r={X=rx,Y=ry,Z=rz},bore=bore}
end
-- Where the eyepiece is: a default every rifle shares, plus the player's own
-- per-weapon nudges (cm forward, up, right).
function M.eyepiece(frame,weapon)
 local f,u,r,b=frame.f,frame.u,frame.r,frame.bore
 local forward=(tonumber(weapon and weapon.forward) or 0)-M.BACK_CM
 local up=(tonumber(weapon and weapon.up) or 0)+M.UP_CM
 local right=tonumber(weapon and weapon.right) or 0
 return {X=b.X+f.X*forward+u.X*up+r.X*right,Y=b.Y+f.Y*forward+u.Y*up+r.Y*right,Z=b.Z+f.Z*forward+u.Z*up+r.Z*right}
end
-- The camera angle that makes a lens of this size, at this distance from the
-- eye, magnify by this much.
function M.fov(lens_cm,eye_cm,magnification)
 local eye=math.max(M.EYE_MIN_CM,math.min(M.EYE_MAX_CM,tonumber(eye_cm) or 20))
 local mag=math.max(1,tonumber(magnification) or 4)
 local half=((tonumber(lens_cm) or 5)/2)/eye
 return math.max(M.FOV_MIN,math.min(M.FOV_MAX,math.deg(2*math.atan(half/mag))))
end
-- Engine rotation (degrees) for a frame given by its forward, right and up.
function M.rotator_from_axes(x,y,z)
 local pitch=(math.atan2 or math.atan)(x.Z,math.sqrt(x.X*x.X+x.Y*x.Y))
 local yaw=(math.atan2 or math.atan)(x.Y,x.X)
 local sx,sy=-math.sin(yaw),math.cos(yaw)
 local roll=(math.atan2 or math.atan)(z.X*sx+z.Y*sy,y.X*sx+y.Y*sy)
 return {Pitch=math.deg(pitch),Yaw=math.deg(yaw),Roll=math.deg(roll)}
end
-- Everything to place for one frame. turn: quarter turns of the picture;
-- mirror: look at the lens's other face (flips the picture left to right).
function M.layout(frame,eyepiece,tip,hand,options)
 local f,u,r=frame.f,frame.u,frame.r
 -- V99: the camera may look along another line (the game's aim) than the
 -- one the lens is built on (the gun itself).
 local cf=options.camera_frame or frame
 local lens_axes
 if options.mirror then
  lens_axes={u,{X=-r.X,Y=-r.Y,Z=-r.Z},f}
 else
  lens_axes={u,r,{X=-f.X,Y=-f.Y,Z=-f.Z}}
 end
 -- The camera's own up, turned about the aim line if the picture needs it.
 local angle=math.rad((tonumber(options.turn) or 0)*90)
 local c,s=math.cos(angle),math.sin(angle)
 local lens_f=f
 f,u,r=cf.f,cf.u,cf.r
 local cu={X=u.X*c-r.X*s,Y=u.Y*c-r.Y*s,Z=u.Z*c-r.Z*s}
 local crx,cry,crz=cross(cu.X,cu.Y,cu.Z,f.X,f.Y,f.Z)
 local from=tip or {X=hand.X+f.X*M.NO_MUZZLE_CM,Y=hand.Y+f.Y*M.NO_MUZZLE_CM,Z=hand.Z+f.Z*M.NO_MUZZLE_CM}
 local camera={location={X=from.X+f.X*M.AHEAD_CM,Y=from.Y+f.Y*M.AHEAD_CM,Z=from.Z+f.Z*M.AHEAD_CM},
  rotation=M.rotator_from_axes(f,{X=crx,Y=cry,Z=crz},cu)}
 f,u,r=lens_f,frame.u,frame.r
 return {
  lens={location=eyepiece,rotation=M.rotator_from_axes(lens_axes[1],lens_axes[2],lens_axes[3])},
  -- The crosshair sits a hair nearer the eye than the glass.
  cross={location={X=eyepiece.X-f.X*0.12,Y=eyepiece.Y-f.Y*0.12,Z=eyepiece.Z-f.Z*0.12},rotation=M.rotator_from_axes(u,r,{X=-f.X,Y=-f.Y,Z=-f.Z})},
  camera=camera}
end
M.MASK_EVERY=0.25 -- V253: seconds between re-hiding the game's scope mask
function M.new(d)
 local s=d.settings
 if s.enabled==nil then s.enabled=true end
 s.near=math.max(8,math.min(80,tonumber(s.near) or 35))
 s.lens=math.max(2,math.min(12,tonumber(s.lens) or 5))
 s.brightness=math.max(0.2,math.min(8,tonumber(s.brightness) or 2))
 s.turn=math.max(0,math.min(3,math.floor(tonumber(s.turn) or 0)))
 if s.crosshair==nil then s.crosshair=true end
 if s.aim_button==nil then s.aim_button=true end
 s.weapons=type(s.weapons)=='table' and s.weapons or {}
 if s.seated==nil then s.seated=true end -- V235
 s.seat_size=math.max(M.SEAT_SIZE_MIN,math.min(M.SEAT_SIZE_MAX,tonumber(s.seat_size) or 1))
 s.seat_reach=math.max(15,math.min(80,tonumber(s.seat_reach) or M.SEAT_REACH_CM)) -- V236
 if s.v238~=true then s.v238=true;if tonumber(s.seat_off_axis)==10 then s.seat_off_axis=nil end end -- V238: the V236 default was too tight
 s.seat_off_axis=math.max(3,math.min(30,tonumber(s.seat_off_axis) or M.SEAT_OFF_AXIS_CM))
 s.seat_below=math.max(4,math.min(30,tonumber(s.seat_below) or M.SEAT_BELOW_CM)) -- V266
 if s.steady==nil then s.steady=true end
 if s.seat_true_aim==nil then s.seat_true_aim=true end
 local self={key=nil,weapon=nil,parts=nil,identity=nil,showing=false,overlay_hidden=false,uses=0,frames=0,logged=0,failures=0,
  status='No scoped weapon held',why=nil}
 local function fail(where,err)
  self.failures=self.failures+1
  if self.failures<=5 then d.log('SCOPE error in '..where..': '..tostring(err)) end
 end
 local function game_aim(on)
  if self.game_aiming==on then
   if on and d.game_aim then pcall(d.game_aim,true) end -- kept up: the game may drop it
   return
  end
  self.game_aiming=on
  if d.game_aim then pcall(d.game_aim,on) end
 end
 self.set_game_aim=game_aim
 local function hide()
  if self.showing and self.parts then pcall(d.show,self.parts,false) end
  self.showing=false;self.why=nil
  game_aim(false)
 end
 local function overlay(hidden)
  -- V253: asked again every MASK_EVERY s (the game shows its planes again by itself)
  local now=d.now and d.now() or 0
  if self.overlay_hidden==hidden and now-(self.mask_at or -100)<M.MASK_EVERY then return end
  self.mask_at=now
  local ok,err=pcall(d.hide_game_overlay,hidden)
  if ok then self.overlay_hidden=hidden else fail('game scope mask',err) end
 end
 -- V253: the game's flat-screen scope mask (a black ring on planes in front of its camera)
 -- stays hidden for EVERY item while the mod's scopes are on. V252 and before showed it
 -- again for weapons without a scope, and the game then put its mask on your face.
 local function leave()
  hide();overlay(s.enabled~=false)
  if self.key then self.key=nil;self.weapon=nil;pcall(d.changed,nil,nil) end
  self.status='No scoped weapon held'
 end
 local function ensure()
  if self.parts and d.valid(self.parts.lens) and d.identity(self.parts.lens)==self.identity then return self.parts end
  -- V255: what is left of the old parts (the gun took the lens with it) is cleared first
  if self.parts and d.destroy then pcall(d.destroy,self.parts) end
  self.parts=nil;self.identity=nil;self.showing=false
  local ok,parts=pcall(d.create)
  if not ok or not parts or not d.valid(parts.lens) then
   fail('create',ok and 'nothing made' or parts)
   -- Not again every frame: the next try is a few seconds off.
   self.retry_after=(d.now and d.now() or 0)+5
   return nil
  end
  self.parts=parts;self.identity=d.identity(parts.lens)
  return parts
 end
 -- The entry for a weapon; made on first need (in memory only until changed).
 function self:entry(key,create)
  local w=s.weapons[key]
  if not w and create then w={};s.weapons[key]=w end
  return w
 end
 -- Is this weapon scoped, and at what magnification? game: the game itself
 -- has its scope up right now.
 local function scoped(key,game)
  local w=s.weapons[key]
  if w and w.scoped==false then return nil end
  local known=M.known_magnification(key)
  if w and (w.scoped==true or known) then
   w.magnification=math.max(M.MAG_MIN,math.min(M.MAG_MAX,tonumber(w.magnification) or known or M.LEARNED_MAG))
   return w
  end
  if known then
   w=self:entry(key,true);w.magnification=known
   return w
  end
  if game then
   -- The game scopes it: remember that.
   w=self:entry(key,true);w.scoped=true;w.magnification=M.LEARNED_MAG
   pcall(d.save)
   d.log('SCOPE: the game uses a scope on '..key..'; remembered (magnification x'..M.LEARNED_MAG..')')
   return w
  end
  return nil
 end
 -- Every frame, after the game has ticked.
 function self:frame()
  -- V260: asked to be made again (picture size changed)
  if d.remake and d.remake() then
   if self.parts and d.destroy then pcall(d.destroy,self.parts) end
   self.parts=nil;self.identity=nil;self.showing=false
  end
  if s.enabled==false then
   if self.key or self.showing or self.overlay_hidden then leave();self.status='Off' end
   return
  end
  overlay(true) -- V253: always, for every item
  local ok,held=pcall(d.held)
  if not ok then fail('held',held);held=nil end
  if not held then
   if self.key or self.showing then leave() end
   return
  end
  local key=M.short(held.asset)
  local game=false
  pcall(function() game=d.game_scope()==true end)
  if self.game_aiming then game=false end -- V238: that is the mod's own setting, not the player's aim button
  local w=scoped(key,game)
  if not w then
   if self.key or self.showing then leave() end
   self.status=key..': no scope (tick "This weapon has a scope" to add one)'
   if self.unscoped~=key then self.unscoped=key;pcall(d.changed,key,nil) end
   return
  end
  self.unscoped=nil
  if key~=self.key then
   hide()
   self.key=key;self.weapon=w
   pcall(d.changed,key,w)
   if self.logged<M.MAX_LOGGED then
    self.logged=self.logged+1
    d.log(string.format('SCOPE ready | weapon=%s | magnification=x%.1f | lens_cm=%.1f | eyepiece_nudge_cm=forward %.1f, up %.1f, right %.1f | on_within_cm=%.0f | game_mask=hidden for the player',
     key,w.magnification,s.lens,tonumber(w.forward) or 0,tonumber(w.up) or 0,tonumber(w.right) or 0,s.near))
   end
  end
  overlay(true)
  -- V261: no scope picture while a menu or the inventory is open
  local blocked=false
  if d.blocked then pcall(function() blocked=d.blocked()==true end) end
  if blocked then hide();self.status=key..': off while a menu is open';return end
  local ok2,hand,tip,aim,steady=pcall(d.pose)
  local ok3,head=pcall(d.head)
  if not ok2 or not ok3 or not hand or not aim or not head then hide();self.status=key..': waiting for the hand and head positions';return end
  -- V99: the lens is built on the gun's own line (the controller, which the
  -- gun is fixed to) and fastened to the gun by the runtime, so it cannot
  -- float; only the camera follows the game's smoothed aim.
  local frame=M.frame(hand,tip,steady or aim)
  if not frame then hide();return end
  local camera_frame=M.frame(hand,tip,aim) or frame
  local eyepiece=M.eyepiece(frame,w)
  local lens_cm=s.lens
  -- V235: a gun whose scope glass is known: the picture sits in the gun's own
  -- eyepiece, the camera looks down the gun's own scope tube from the far glass.
  local seat_def=s.seated~=false and M.SEATS[key] or nil
  local seat=nil
  if seat_def and d.gun then
   local okg,gun=pcall(d.gun)
   if okg and gun and gun.f and gun.u and gun.r and gun.location then
    local f,u,r=gun.f,gun.u,gun.r
    local nf=(tonumber(w.seat_forward) or 0)-M.SEAT_OUT_CM
    local nu,nr=tonumber(w.seat_up) or 0,tonumber(w.seat_right) or 0
    local rear=M.seat_point(gun,seat_def.rear.x,seat_def.rear.z)
    eyepiece={X=rear.X+f.X*nf+u.X*nu+r.X*nr,Y=rear.Y+f.Y*nf+u.Y*nu+r.Y*nr,Z=rear.Z+f.Z*nf+u.Z*nu+r.Z*nr}
    frame={f=f,u=u,r=r,bore=rear}
    camera_frame=frame
    tip=M.seat_point(gun,seat_def.front.x,seat_def.front.z)
    -- V236: the picture's middle is where the bullets land (the barrel's aim point), not just straight down the scope
    if s.seat_true_aim~=false and d.target then
     local okt,point=pcall(d.target)
     if okt and point then
      local from={X=tip.X+f.X*M.AHEAD_CM,Y=tip.Y+f.Y*M.AHEAD_CM,Z=tip.Z+f.Z*M.AHEAD_CM}
      local cf=M.look_at(from,point,frame)
      if cf then camera_frame=cf;self.aimed=(self.aimed or 0)+1 end
     end
    end
    local size=math.max(M.SEAT_SIZE_MIN,math.min(M.SEAT_SIZE_MAX,tonumber(s.seat_size) or 1))
    lens_cm=2*seat_def.rear.r*(gun.scale or 1)*size
    seat=gun
   end
  end
  if self.seated~=(seat~=nil) or self.seated_key~=key then
   self.seated=seat~=nil;self.seated_key=key
   if self.logged<M.MAX_LOGGED+6 then
    if seat then
     d.log(string.format('SCOPE in the gun\'s own scope tube | weapon=%s | eyepiece_cm=%.1f across | glass at x=%.1f z=%.1f of the model | gun_scale=%.2f | nudge forward %.1f, up %.1f, right %.1f',
      key,lens_cm,seat_def.rear.x,seat_def.rear.z,seat.scale or 1,tonumber(w.seat_forward) or 0,tonumber(w.seat_up) or 0,tonumber(w.seat_right) or 0))
    else
     d.log('SCOPE floating lens (the old way) | weapon='..key..' | '..(seat_def and 'the visible gun could not be read' or (s.seated==false and 'switched off' or 'no scope glass known for this model')))
    end
   end
  end
  local distance=math.sqrt((head.X-eyepiece.X)^2+(head.Y-eyepiece.Y)^2+(head.Z-eyepiece.Z)^2)
  local near_cm=s.near
  local near
  if seat then
   -- V236: on when your head is behind the eyepiece and on (near) the scope's line
   local along,off=M.behind(head,eyepiece,frame.f)
   local k=self.showing and M.HYSTERESIS or 1
   near_cm=tonumber(s.seat_reach) or M.SEAT_REACH_CM
   local limit=(tonumber(s.seat_off_axis) or M.SEAT_OFF_AXIS_CM)*k
   near=along>-3 and along<=near_cm*k and off<=limit
   -- V259: the wider zone. Every "SCOPE on" in the 2026-11-22 log came at 17-18 cm off the
   -- line: right at the 18 cm edge, so the head had to be moved about until it fell inside.
   -- Up to SEAT_WIDE_CM off the line also counts while you look along the barrel (the head
   -- faces within SEAT_LOOK_DEG of where the gun points), which a gun carried low does not do.
   if not near and along>-3 and along<=near_cm*k and off<=M.SEAT_WIDE_CM*k and d.look then
    local ok_l,lf=pcall(d.look)
    if ok_l and lf then
     local dot=lf.X*frame.f.X+lf.Y*frame.f.Y+lf.Z*frame.f.Z
     near=dot>=math.cos(math.rad(self.showing and M.SEAT_LOOK_DEG+10 or M.SEAT_LOOK_DEG))
     if near then self.wide_uses=(self.wide_uses or 0)+(self.showing and 0 or 1) end
    end
   end
   -- V266: not while the scope is still too far below the eye (see SEAT_BELOW_CM)
   local _,up3=M.behind3(head,eyepiece,frame)
   self.up_cm=up3
   if near and up3~=nil and up3>(tonumber(s.seat_below) or M.SEAT_BELOW_CM)*k then
    near=false
    self.low_skips=(self.low_skips or 0)+1
   end
   self.off_axis=off;self.behind_cm=along
  else
   near=distance<=near_cm*(self.showing and M.HYSTERESIS or 1)
  end
  local why=near and 'eye near the lens' or ((game and s.aim_button~=false) and 'aim button' or nil)
  if not why then
   hide()
   if seat then
    self.status=string.format('%s x%.1f: head %.0f cm behind the eyepiece, %.0f cm off its line (on within %.0f behind and %.0f off)',key,w.magnification,
     self.behind_cm or 0,self.off_axis or 0,near_cm,tonumber(s.seat_off_axis) or M.SEAT_OFF_AXIS_CM)
   else
    self.status=string.format('%s x%.1f: lens %.0f cm from your eye (comes on within %.0f)',key,w.magnification,distance,near_cm)
   end
   return
  end
  if self.retry_after and d.now and d.now()<self.retry_after then return end
  local parts=ensure()
  if not parts then self.status='Scope could not be made - see log';return end
  local layout=M.layout(frame,eyepiece,tip,hand,{turn=s.turn,mirror=s.mirror==true,camera_frame=camera_frame})
  -- Anything that moves the lens on the gun changes this; the runtime
  -- fastens the lens again only then.
  layout.signature=string.format('%s|%.2f|%.2f|%.2f|%.2f|%s',key,tonumber(w.forward) or 0,tonumber(w.up) or 0,tonumber(w.right) or 0,s.lens,tostring(s.mirror==true))
  if seat then layout.signature=string.format('seat|%s|%.2f|%.2f|%.2f|%.3f|%s',key,tonumber(w.seat_forward) or 0,tonumber(w.seat_up) or 0,tonumber(w.seat_right) or 0,lens_cm,tostring(s.mirror==true)) end
  local fov=M.fov(lens_cm,distance,w.magnification)
  local placed,err=pcall(d.place,parts,layout,{lens_cm=lens_cm,fov=fov,brightness=s.brightness,crosshair=s.crosshair~=false})
  if not placed then fail('place',err);hide();return end
  self.frames=self.frames+1
  if not self.showing or self.why~=why then
   if not self.showing then
    self.uses=self.uses+1
    pcall(d.show,parts,true)
    if d.buzz then pcall(d.buzz) end -- V260
    if self.uses<=M.MAX_LOGGED then
     local extra=nil
     if d.diagnose then pcall(function() extra=d.diagnose() end) end
     d.log(string.format('SCOPE on | use=%d | weapon=%s | by=%s | eye_to_lens_cm=%.0f | scope_below_eye_cm='..(self.up_cm and string.format('%.0f',self.up_cm) or '?')..' | head_behind_cm=%s off_line_cm=%s | picture_centre=%s | magnification=x%.1f | camera_angle_deg=%.1f | muzzle_point=%s | barrel_above_hand_cm=%.1f%s',
      self.uses,key,why,distance,seat and string.format('%.0f',self.behind_cm or 0) or '-',seat and string.format('%.0f',self.off_axis or 0) or '-',
      seat and (camera_frame~=frame and 'where the bullets land' or 'straight down the scope') or '-',w.magnification,fov,tostring(tip~=nil),
      math.sqrt((frame.bore.X-hand.X)^2+(frame.bore.Y-hand.Y)^2+(frame.bore.Z-hand.Z)^2),extra and (' | '..tostring(extra)) or ''))
    end
   end
   self.showing=true;self.why=why
  end
  game_aim(seat~=nil and s.steady~=false) -- V238
  self.status=string.format('%s x%.1f: scope live (%s), eye %.0f cm from the lens',key,w.magnification,why,distance)
 end
 function self:report_line()
  return string.format('SCOPE | on=%s | uses=%d | frames_live=%d | failures=%d | status=%s',tostring(s.enabled~=false),self.uses,self.frames,self.failures,self.status)
 end
 -- The level is about to change: everything made belongs to the old world.
 function self:forget()
  self.game_aiming=nil
  self.parts=nil;self.identity=nil;self.showing=false;self.why=nil;self.overlay_hidden=false;self.key=nil;self.weapon=nil;self.retry_after=nil
  self.status='No scoped weapon held'
 end
 function self:shutdown()
  leave();game_aim(false);overlay(false)
  if self.parts and d.valid(self.parts.lens) and d.identity(self.parts.lens)==self.identity then pcall(d.destroy,self.parts) end
  self.parts=nil;self.identity=nil
 end
 return self
end
return M
