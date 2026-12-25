-- Adapters stay in the core's lexical scope through explicit dependencies.
-- Nothing in this module loads or changes existing hand/weapon/HUD profiles.
--
-- V81: per-frame pose, optional finger curl, pointing assist withdrawn (it
--   hooked a native trace through the caller's frame; see V81_REVIEW.md).
-- V82 (after the first headset test):
--   * "stretches": V80/V81 moved the l_hand BONE to the foregrip, which pulls
--     the skin away from the wrist. The whole LEFT hand component is now
--     attached to the RIGHT grip at the foregrip instead, so it is rigid and
--     rides the weapon with no per-frame writes and no lag.
--   * "doesn't stabilise the gun": while engaged on a long gun, UEVR's own
--     Two Handed (Right) aim method is switched on, so the game aims along
--     both hands, and the RIGHT grip (weapon + weapon hand) is turned each
--     frame, after UEVR places it, to the direction the game is really aiming.
--     Releasing restores the previous aim method.
-- V83 (after the V82 headset test): two-point aim swung the gun toward the
--   hand and let go early, because UEVR can only aim along the line between
--   the hands and real foregrips are not on that line. Default is now a
--   steadier RIGHT-hand aim (see "Steadying" below); two-point is opt-in.
-- V85: pickups/chests are pointed at from the RIGHT hand (abiotic_point_redirect).
-- V86: experimental body view, off by default (abiotic_body_view).
-- V89: the body faces the head; optional arms with elbows (abiotic_body_arms).
-- V91: hoods and helmets are worn on the head (abiotic_body_helmet).
-- V92: everything cached is dropped, untouched, before a level change; twins
--   follow the game's materials; the watch is lifted over a drawn sleeve.
-- V94: tracking watch (VR focus lost at a PC), steadier menu pointer, RIGHT
--   stick scroll / resize at a PC, and a one-off laser weapon probe.
-- V95: the hidden game gun really follows the visible one (the core read its
--   muzzle socket in the wrong space); the probe finds the weapon's own parts.
-- V96: the PC stick reading survives the game's other controller polls
--   (abiotic_stick_hold, filled by the core); arm twins get wide culling
--   bounds; read-only checks: is the body drawn when in view
--   (abiotic_body_drawn), and what the game does for a scoped weapon.
-- V97: the world stays still at a PC (UEVR aim paused while it is open,
--   abiotic_pc_view); laser beams drawn from the visible barrel
--   (abiotic_laser_beam); elbows led by the VR hand's own bones.
-- V98: working scopes (abiotic_scope): a second camera at the muzzle, shown
--   on a lens at the eyepiece; laser line thicker, coloured like the weapon,
--   never culled, with the game's own effect as an option.
local M={}
local FILE='abiotic_vr_v80_support_and_pointing.json'
local support_lib=require('libs/abiotic_support_grip')
local redirect_lib=require('libs/abiotic_point_redirect')
local body_lib=require('libs/abiotic_body_view')
local arms_lib=require('libs/abiotic_body_arms')
local helmet_lib=require('libs/abiotic_body_helmet')
local watch_lib=require('libs/abiotic_tracking_watch')
local reach_lib=require('libs/abiotic_input_reach')
local pc_lib=require('libs/abiotic_pc_controls')
local drawn_lib=require('libs/abiotic_body_drawn')
local view_lib=require('libs/abiotic_pc_view')
local watch_lib=require('libs/abiotic_watch_proxy') -- V343: the look-at-the-watch rule
local monitor_lib=require('libs/abiotic_pc_monitor') -- V342
local beam_lib=require('libs/abiotic_laser_beam')
local wall_lib=require('libs/abiotic_melee_wall')
local weapon_shapes=require('libs/abiotic_weapon_shapes') -- V328
local keyboard_lib=require('libs/abiotic_vr_keyboard')
local place_lib=require('libs/abiotic_wrist_place')
local ui_place_lib=require('libs/abiotic_ui_place')
local hud_lib=require('libs/abiotic_hud_body')
local posture_lib=require('libs/abiotic_posture')
local menu_forward_lib=require('libs/abiotic_menu_forward')
local feel_lib=require('libs/abiotic_feel')
-- Where this file is on disk (the keyboard picture sits next to it).
local HERE=(function()
 -- UEVR's Lua has no debug library; the script search path names the folder.
 local found=nil
 pcall(function()
  local dbg=rawget(_G,'debug')
  if dbg and dbg.getinfo then
   local src=tostring(dbg.getinfo(1,'S').source or '')
   found=src:match('^@?(.*[/\\])[^/\\]*$')
  end
 end)
 if found then return found end
 pcall(function()
  for entry in tostring(package.path):gmatch('[^;]+') do
   local dir=entry:match('^(.*[/\\]scripts[/\\])%?%.lua$')
   if dir and not found then found=dir..'libs\\' end
  end
 end)
 return found
end)()
local scope_lib=require('libs/abiotic_scope')
M.flush_lib=require('libs/abiotic_flush_arms') -- V124
M.live_lib=require('libs/abiotic_live_hands') -- V119 (a field: the main chunk is near its local limit)
M.pose_lib=require('libs/abiotic_hand_pose') -- V308
M.hands_lib=package.loaded['libs/hands']
M.controllers_lib=package.loaded['libs/controllers']
M.left_mount=require('libs/abiotic_left_mount') -- V130
M.guard_lib=require('libs/abiotic_shield_guard') -- V203
M.gfx_lib=require('libs/abiotic_graphics') -- V205
M.colour_lib=require('libs/abiotic_colour') -- V265
M.comfort_lib=require('libs/abiotic_comfort') -- V345
M.outline_lib=require('libs/abiotic_other_outline') -- V224
M.tablet_lib=require('libs/abiotic_tablet') -- V227
local AIM_RIGHT,AIM_TWO_HANDED_RIGHT,AIM_TWO_HANDED_LEFT=require('libs/abiotic_handedness').aim_methods() -- 2,4,5; V346: left-handed 3,5,4
M.MIN_FOREGRIP_CM=15      -- shorter than this is a pistol cup: hand only
M.AXIS_CHECK_DEG=40       -- weapon-hand forward must match the game's aim (it measured 0.2-19 deg live)
M.TWO_POINT_MAX_OFF_AXIS=12 -- two-point aim only for foregrips this close to the aim axis
M.MAX_TURN_DEG=60         -- never turn the weapon further than this
M.MELEE_MIN_HOLD_CM=12     -- V294: two-handed melee needs the hands at least this far apart
local function copy_transform(t)
 if not t then return nil end
 local p,q,s=t.Translation,t.Rotation,t.Scale3D
 return {Translation={X=p.X,Y=p.Y,Z=p.Z},Rotation={X=q.X,Y=q.Y,Z=q.Z,W=q.W},Scale3D={X=s.X,Y=s.Y,Z=s.Z}}
end
-- Plain quaternion maths, identical to Unreal's FQuat conventions.
local function rotate(q,x,y,z)
 local tx,ty,tz=2*(q.Y*z-q.Z*y),2*(q.Z*x-q.X*z),2*(q.X*y-q.Y*x)
 return x+q.W*tx+q.Y*tz-q.Z*ty,y+q.W*ty+q.Z*tx-q.X*tz,z+q.W*tz+q.X*ty-q.Y*tx
end
local function multiply(a,b) -- rotation b, then a
 return {X=a.W*b.X+a.X*b.W+a.Y*b.Z-a.Z*b.Y,Y=a.W*b.Y-a.X*b.Z+a.Y*b.W+a.Z*b.X,
  Z=a.W*b.Z+a.X*b.Y-a.Y*b.X+a.Z*b.W,W=a.W*b.W-a.X*b.X-a.Y*b.Y-a.Z*b.Z}
end
local function forward_of(rotator) -- Unreal FRotator -> unit forward vector
 local pitch,yaw=math.rad(tonumber(rotator.Pitch) or 0),math.rad(tonumber(rotator.Yaw) or 0)
 return math.cos(pitch)*math.cos(yaw),math.cos(pitch)*math.sin(yaw),math.sin(pitch)
end
local function angle_between(ax,ay,az,bx,by,bz)
 local dot=math.max(-1,math.min(1,ax*bx+ay*by+az*bz))
 return math.deg(math.acos(dot)),dot
end
M.rotate,M.multiply,M.forward_of,M.angle_between=rotate,multiply,forward_of,angle_between
-- V98: suits whose hood cannot be seen through get no hood on the head.
-- choices: the player's own per-suit answers (short mesh name -> true/false).
M.OPAQUE_HOODS={'labrat','fire_suit','inquisitor'}
function M.suit_name(asset) return tostring(asset or ''):match('([^%./%s]+)$') or '' end
function M.no_hood(choices,asset)
 local name=M.suit_name(asset)
 if type(choices)=='table' and choices[name]~=nil then return choices[name]==true end
 local lower=name:lower()
 for _,part in ipairs(M.OPAQUE_HOODS) do if lower:find(part,1,true) then return true end end
 return false
end
-- V100: what each reset button on the START HERE page puts back.
M.SCOPES=true -- V101: paused; V234: back as a TEST, off unless switched on (Public Page)
M.KEYBOARD=true -- V337: back, reworked (V104 had scrapped it): opens by the LEFT hand like the tablet, both index fingers type
M.SPEAR=false -- V113: scrapped at the player's request (code stays)
M.RESETS={
 {id='body',label='body, arms and suit hoods',keys={'body'}},
 {id='scopes',label='scopes',keys={'scope'}},
 {id='pc',label='PC screen, pointer and menus',keys={'pc','pointer','menu_view','ui_place','ui_hold','ui_home'}},
 {id='weapon',label='laser, melee and weapon effects',keys={'weapon'}},
 {id='keyboard',label='keyboard',keys={'keyboard'}},
 {id='comfort',label='HUD place, crouch / seated / height, haptics and throws',keys={'hud_body','posture','feel','comfort','hand_throw'}},
 {id='grips',label='two-hand grip positions (your saved positions are lost)',keys={'support','point'}},
 {id='all',label='ALL of the above',keys={'body','scope','pc','pointer','menu_view','ui_place','ui_hold','hud_body','posture','feel','weapon','keyboard','support','point'}}}
function M.install(d)
 local S,V,u,valid=d.state,d.core,d.utils,d.valid
 local left,right=d.handed.Left,d.handed.Right
 local shared=_G.AbioticFactorVR_V38
 local vr=uevr.params.vr
 local data={};local f=io.open(FILE,'rb')
 if f then f:close();local ok,t=pcall(json.load_file,FILE);if ok and type(t)=='table' then data=t end end
 -- V100: areas the player asked to reset (START HERE page) start from defaults.
 if type(data._reset)=='table' then
  local names={}
  -- V152: an area goes back to the saved WORKING settings (abiotic_vr_v152_runtime_working.json),
  -- or, without that file, to how the mod ships
  local working=nil
  pcall(function() local wf=io.open('abiotic_vr_v152_runtime_working.json','rb');if wf then wf:close();working=json.load_file('abiotic_vr_v152_runtime_working.json') end end)
  for key in pairs(data._reset) do data[key]=type(working)=='table' and working[key] or nil;names[#names+1]=tostring(key) end
  data._reset=nil
  d.log('START HERE: reset to defaults at this start | '..table.concat(names,', '))
 end
 data.support=data.support or {};data.point=data.point or {enabled=true,radius=7}
 -- V294: two-handed melee on for everyone once (it had been off since V81); the switch stays yours
 if data.support.v294~=true then data.support.v294=true;data.support.melee=true end
 -- V341 ("two handed melee is a bit off, lets remove it for now, off by default"): switched off once for
 -- everyone; the switch in the menu stays, so it can be tried again when it has been worked on.
 if data.support.v341~=true then data.support.v341=true;data.support.melee=false end -- (saved with the next save; V345: a save() here ran before save existed)
 shared.afvr_windup=data.support.windup~=false
 -- V295: use things by touching them (zzz..._v156_recoil_touch.lua)
 shared.afvr_touch_buttons=data.touch_world~=false;shared.afvr_touch_left=data.touch_left~=false
 shared.afvr_solid=data.solid~=false -- V299: hands and held items stop at walls and furniture
 shared.afvr_solid_push=data.solid_push~=false -- V300: loose objects are pushed
 data.body=type(data.body)=='table' and data.body or {}
 local function save()
  local ok,err=pcall(json.dump_file,FILE,data,4)
  if not ok then d.log('V83 settings save failed: '..tostring(err)) end
 end
 local km=u.find_default_instance('Class /Script/Engine.KismetMathLibrary')
 local bone=u.fname_from_string('l_hand')
 local none=u.fname_from_string('None')
 local function typed(t) return u.get_transform(t.Translation,t.Rotation,t.Scale3D) end
 local function xyz(v) return v and {X=tonumber(v.X) or 0,Y=tonumber(v.Y) or 0,Z=tonumber(v.Z) or 0} end
 -- V280: never while a reload is in the LEFT hand (a magazine or bolt held, the slide or
 -- string held, or a bolt on the crossbow waiting for its string): a squeeze of the left
 -- grip then took hold of the gun instead ("it fucks up the reload"). Only then.
 local function reload_busy()
  local R=shared.afvrManualReload
  if type(R)~='table' then return false end
  local ok,busy=pcall(function() return R:holding()==true or R.needs_rack==true end)
  return ok and busy==true
 end
 local function blocked()
  return S.vr_pointer_active==true or S.pc_overlay_active==true or S.respawn_window_active==true
   or S.transition_active==true or S.controller_owned_hands~=true
   or shared.v80_hotbar_down==true or reload_busy()
 end
 -- The family tag only depends on the held asset; do not rebuild it per frame.
 local family_key,family_tag=nil,nil
 local function family_of(asset,category)
  local key=tostring(asset)..'|'..tostring(category)
  if key~=family_key then family_key=key;family_tag=V.weapon_type_tag_from_asset(asset,category) end
  return family_tag
 end
 local function current()
  if not shared.isHeldWorldCurrent() or blocked() then return nil end
  -- V120: a shield is held by the LEFT hand itself: grabbing it two-handed attached
  -- the left hand (and the shield with it) to the RIGHT hand.
  if tostring(S.held_asset or ''):lower():find('shield',1,true) then return nil end
  -- V136: no two-handed grip on pistols (it got in the way of the manual reload)
  do
   local a=tostring(S.held_asset or ''):lower()
   local tag=tostring(family_of(S.held_asset,S.held_category) or ''):lower()
   for _,w in ipairs({'pistol','revolver','magnum','handgun','flaregun','flare_gun'}) do
    if a:find(w,1,true) or tag:find(w,1,true) then return nil end
   end
  end
  local hand=S.raw_tracking_components[left];local grip=S.raw_grip_references[right]
  local left_grip=S.raw_grip_references[left];local weapon=S.held_visual
  if not valid(hand) or not valid(grip) or not valid(left_grip) or not valid(weapon) then return nil end
  if not hand.GetBoneTransformByName or not hand.K2_SetWorldTransform or not hand.K2_AttachTo then return nil end
  local asset=S.held_asset or ''
  return {hand=hand,grip=grip,left_grip=left_grip,weapon=weapon,asset=asset,family=family_of(asset,S.held_category),
   left=left_grip:K2_GetComponentLocation(),right=grip:K2_GetComponentLocation(),ranged=S.held_category=='ranged',
   key=tostring(d.key(S.local_pawn))..'|'..tostring(d.key(hand))..'|'..tostring(d.key(weapon))..'|'..tostring(S.held_asset)}
 end
 local function world_pose(c,t) return copy_transform(km:ComposeTransforms(typed(t),c.grip:K2_GetComponentToWorld())) end
 local function local_pose(c,t) return copy_transform(km:ComposeTransforms(typed(t),km:InvertTransform(c.grip:K2_GetComponentToWorld()))) end

 -- ---- Steadying -----------------------------------------------------------
 -- 'smooth' (default, V83): the RIGHT hand aims exactly as with one hand, but
 --   UEVR's aim smoothing is turned up while the LEFT hand supports, and the
 --   gun is drawn on that steadier aim. Works wherever the foregrip is.
 -- 'two_point' (opt-in): UEVR Two Handed (Right) aim; the gun follows the line
 --   between the hands. UEVR can only aim along that line, so it is right only
 --   when the foregrip lies on the weapon hand's aim axis. The player's saved
 --   foregrips were 9-42 degrees off it, which is why V82 swung the gun toward
 --   the hand on grab ("pulls the gun left") and then let go.
 local steady={active=false,mode=nil,angle=nil,turns=0,skips=0,failures=0,
  late=d.callbacks.on_post_calculate_stereo_view_offset~=nil}
 steady.can_two_point=steady.late and vr~=nil and vr.set_aim_method~=nil and vr.get_aim_method~=nil
 steady.can_smooth=steady.late and vr~=nil and vr.set_mod_value~=nil and vr.get_mod_value~=nil
 local function mod_value(key)
  local ok,v=pcall(function() return vr:get_mod_value(key) end)
  return ok and v~=nil and v~='' and tostring(v) or nil
 end
 local function steady_speed() return math.max(3,math.min(15,tonumber(data.support.steady_speed) or 7)) end
 local normal=nil -- the player's own aim smoothing; put back on every release
 if steady.can_smooth then
  local speed,interp=mod_value('VR_AimSpeed'),mod_value('VR_AimInterp')
  local stored=data.support.aim_normal
  local now,old=tonumber(speed),type(stored)=='table' and tonumber(stored.speed) or nil
  if now and old and math.abs(now-steady_speed())<1e-3 and math.abs(old-steady_speed())>1e-3 then
   -- The game closed while steadying and UEVR saved the steady value. Undo it.
   normal={speed=tostring(stored.speed),interp=tostring(stored.interp or 'true')}
   pcall(vr.set_mod_value,'VR_AimSpeed',normal.speed);pcall(vr.set_mod_value,'VR_AimInterp',normal.interp)
   d.log('STEADY AIM: leftover steady smoothing found at start; aim speed restored to '..normal.speed)
  elseif now then
   normal={speed=speed,interp=interp or 'true'}
   if type(stored)~='table' or stored.speed~=normal.speed or stored.interp~=normal.interp then data.support.aim_normal=normal;save() end
  else steady.can_smooth=false end
 end
 steady.supported=steady.can_smooth or steady.can_two_point
 local function aim_forward()
  local pc=uevr.api:get_player_controller(0)
  if not valid(pc) then return nil end
  return forward_of(pc:GetControlRotation())
 end
 local function steady_end(reason)
  if not steady.active then return end
  local mode=steady.mode
  steady.active=false;steady.mode=nil;steady.angle=nil
  local note
  if mode=='melee_line' then
   steady.v0=nil;shared.afvr_two_hand_melee=false
   note='one-handed again'
  elseif mode=='two_point' then
   -- Engagement requires Right Controller aim, so that is what comes back.
   local ok,err=pcall(vr.set_aim_method,AIM_RIGHT)
   note='aim_method_restored='..AIM_RIGHT..(ok and '' or (' | restore_error='..tostring(err)))
  else
   local ok1=pcall(vr.set_mod_value,'VR_AimSpeed',normal.speed)
   local ok2=pcall(vr.set_mod_value,'VR_AimInterp',normal.interp)
   note='aim_speed_restored='..normal.speed..((ok1 and ok2) and '' or ' | restore_error=true')
  end
  d.log('STEADY AIM off | mode='..tostring(mode)..' | reason='..tostring(reason)..' | '..note..' | weapon_turns='..steady.turns..' | skipped='..steady.skips)
 end
 local function steady_begin(c,frozen)
  if not steady.supported then return false,'this UEVR build lacks the late-frame callback' end
  -- V294: two-handed MELEE. The weapon is turned about your RIGHT hand so that the place your
  -- LEFT hand took hold of stays in your LEFT hand: it lies along both hands, like a real
  -- spear or sledgehammer. (Guns keep their own steadying below.)
  if not c.ranged then
   if data.support.melee_line==false then return false,'melee: hand only (follow both hands is switched off)' end
   local mp=frozen.Translation
   local mreach=math.sqrt(mp.X*mp.X+mp.Y*mp.Y+mp.Z*mp.Z)
   if mreach<M.MELEE_MIN_HOLD_CM then return false,string.format('left hand only %.0f cm from the weapon hand',mreach) end
   steady.turns=0;steady.skips=0;steady.angle=0
   steady.v0={mp.X/mreach,mp.Y/mreach,mp.Z/mreach}
   steady.active=true;steady.mode='melee_line'
   shared.afvr_two_hand_melee=true
   return true,string.format('the weapon follows both hands | hands %.0f cm apart',mreach),'melee_line'
  end
  local p=frozen.Translation
  local reach=math.sqrt(p.X*p.X+p.Y*p.Y+p.Z*p.Z)
  if reach<M.MIN_FOREGRIP_CM then return false,string.format('foregrip only %.0f cm from the weapon hand',reach) end
  -- The weapon hand's forward axis must be what the game aims along,
  -- otherwise drawing the gun on the aim would point it somewhere else.
  local ax,ay,az=rotate(c.grip:K2_GetComponentToWorld().Rotation,1,0,0)
  local bx,by,bz=aim_forward()
  if not bx then return false,'no player controller' end
  local check=angle_between(ax,ay,az,bx,by,bz)
  if check>M.AXIS_CHECK_DEG then return false,string.format('weapon hand is %.0f deg off the game aim',check) end
  local off_axis=math.deg(math.acos(math.max(-1,math.min(1,p.X/reach))))
  steady.turns=0;steady.skips=0;steady.angle=check
  if data.support.two_point==true and steady.can_two_point
   and off_axis<=M.TWO_POINT_MAX_OFF_AXIS and vr.get_aim_method()==AIM_RIGHT then
   vr.set_aim_method(AIM_TWO_HANDED_RIGHT)
   steady.active=true;steady.mode='two_point'
   return true,string.format('aim along both hands | foregrip %.0f cm, %.0f deg off axis',reach,off_axis),'two_point'
  end
  if not steady.can_smooth then return false,'aim smoothing cannot be adjusted in this UEVR build' end
  local target=steady_speed()
  if (tonumber(normal.speed) or 0)>target then vr.set_mod_value('VR_AimSpeed',string.format('%.6f',target)) end
  vr.set_mod_value('VR_AimInterp','true')
  steady.active=true;steady.mode='smooth'
  return true,string.format('steadier aim, speed %s -> %.1f | foregrip %.0f cm, %.0f deg off axis | axis check %.1f deg',
   tostring(normal.speed),target,reach,off_axis,check),'smooth'
 end
 -- Runs after UEVR has placed the controller-attached components this frame.
 local function steady_apply()
  local grip=S.raw_grip_references[right]
  if not valid(grip) or not shared.isHeldWorldCurrent() then return end
  local t=grip:K2_GetComponentToWorld();local q=t.Rotation
  local ax,ay,az,bx,by,bz
  if steady.mode=='melee_line' then
   -- from the weapon hand to the LEFT controller now, against where the held place points
   local lg=S.raw_grip_references[left]
   if not valid(lg) or not steady.v0 then return end
   local lp=lg:K2_GetComponentLocation()
   bx,by,bz=lp.X-t.Translation.X,lp.Y-t.Translation.Y,lp.Z-t.Translation.Z
   local bn=math.sqrt(bx*bx+by*by+bz*bz)
   if bn<M.MELEE_MIN_HOLD_CM*0.5 then steady.skips=steady.skips+1;return end
   bx,by,bz=bx/bn,by/bn,bz/bn
   ax,ay,az=rotate(q,steady.v0[1],steady.v0[2],steady.v0[3])
  else
   ax,ay,az=rotate(q,1,0,0)
   bx,by,bz=aim_forward()
  end
  if not bx then return end
  local angle,dot=angle_between(ax,ay,az,bx,by,bz)
  steady.angle=angle
  if angle<0.05 then return end
  if steady.mode~='melee_line' and angle>M.MAX_TURN_DEG then steady.skips=steady.skips+1;return end
  if angle>179 then steady.skips=steady.skips+1;return end
  -- Shortest rotation taking the grip's forward onto the game's aim.
  local cx,cy,cz,w=ay*bz-az*by,az*bx-ax*bz,ax*by-ay*bx,1+dot
  local n=math.sqrt(cx*cx+cy*cy+cz*cz+w*w)
  if n<1e-6 then return end
  local turned=multiply({X=cx/n,Y=cy/n,Z=cz/n,W=w/n},q)
  grip:K2_SetWorldTransform(typed({Translation=t.Translation,Rotation=turned,Scale3D=t.Scale3D}),false,V.origin_setters:hit_result(),false)
  steady.turns=steady.turns+1
 end
 if steady.late then
  d.callbacks.on_post_calculate_stereo_view_offset(function(_,view_index)
   -- V107: anything else that must run this late (the body HUD), once per frame.
   if steady.late_extra and (tonumber(view_index) or 0)%2==1 then steady.late_extra() end
   -- V264: a laser weapon's beam part is looked at here too (set only while one is held)
   if steady.late_laser and (tonumber(view_index) or 0)%2==1 then pcall(steady.late_laser) end
   -- UEVR updates attachments on this same view; one pass per frame.
   if not steady.active or (tonumber(view_index) or 0)%2~=1 then return end
   local ok,err=pcall(steady_apply)
   if not ok then
    steady.failures=steady.failures+1
    if steady.failures<=3 then d.log('STEADY AIM turn failed: '..tostring(err)) end
    if steady.failures>=3 then steady_end('repeated errors') end
   end
  end)
 end
 if steady.can_two_point then
  -- A crash while engaged could leave UEVR saved in two-handed aim.
  local ok,method=pcall(vr.get_aim_method)
  if ok and (method==AIM_TWO_HANDED_RIGHT or method==AIM_TWO_HANDED_LEFT) then
   pcall(vr.set_aim_method,AIM_RIGHT);d.log('STEADY AIM: stale two-handed aim method found at start; right-controller aim restored')
  end
 end

 -- ---- LEFT hand: rigid attach to the weapon hand ---------------------------
 local function baseline(c)
  local saved={}
  -- Read only this already-created hand, once on engagement. No actor scans.
  for i=0,c.hand:GetNumBones()-1 do
   local name=c.hand:GetBoneName(i);local text=name:to_string():lower()
   if text:find('thumb',1,true) or text:find('index',1,true)
    or text:find('middle',1,true) or text:find('ring',1,true) or text:find('pinky',1,true) then
    saved[#saved+1]={name=name,pose=copy_transform(c.hand:GetBoneTransformByName(name,1))}
   end
  end
  if #saved==0 then error('LEFT hand has no finger bones to save') end
  local r=d.property(c.hand,'RelativeRotation')
  saved.mount={location=xyz(d.property(c.hand,'RelativeLocation')),
   rotation=r and {Pitch=tonumber(r.Pitch) or 0,Yaw=tonumber(r.Yaw) or 0,Roll=tonumber(r.Roll) or 0},
   scale=xyz(d.property(c.hand,'RelativeScale3D'))}
  if not saved.mount.location or not saved.mount.rotation or not saved.mount.scale then error('LEFT hand mount unreadable') end
  return saved
 end
 local function attach(c,pose)
  -- Component transform that puts the wrist bone exactly on the foregrip pose:
  -- wrist_in_component * component = target  =>  component = inverse(wrist) * target.
  local wrist=c.hand:GetBoneTransformByName(bone,1)
  local wanted=copy_transform(km:ComposeTransforms(km:InvertTransform(wrist),typed(pose)))
  wanted.Scale3D=xyz(c.hand:K2_GetComponentScale())
  S.v82_support_parent=d.key(c.grip)
  c.hand:K2_AttachTo(c.grip,none,1,false) -- keep world position
  if d.key(d.property(c.hand,'AttachParent'))~=d.key(c.grip) then S.v82_support_parent=nil;return false end
  c.hand:K2_SetWorldTransform(typed(wanted),false,V.origin_setters:hit_result(),false)
  V.sync_left_wrist_hud_anchor()
  return true
 end
 local function detach(saved,c)
  steady_end('support released')
  S.v82_support_parent=nil
  -- On travel let the existing core own teardown; never touch stale UObjects.
  if not shared.isHeldWorldCurrent() or not valid(c.hand) or d.key(S.raw_tracking_components[left])~=d.key(c.hand) then return end
  local home=S.raw_grip_references[left]
  if valid(home) and saved.mount then
   c.hand:K2_AttachTo(home,none,0,false) -- keep relative, then restore the exact mount
   V.origin_setters:relative(c.hand,saved.mount.location,saved.mount.rotation,saved.mount.scale)
  end
  for _,b in ipairs(saved) do c.hand:SetBoneTransformByName(b.name,typed(b.pose),1) end
  -- Re-apply the player's current hand fit in case it was edited meanwhile.
  pcall(V.apply_raw_hand_position_offset,left)
  V.sync_left_wrist_hud_anchor()
 end
 -- The core's finger helper supports LEFT but shares RIGHT diagnostics and
 -- its "fallback already applied" memo. Put those back exactly afterwards;
 -- per-hand bone metadata and learned grip caches are kept.
 local function shared_grip_field(k)
  return type(k)=='string' and (k:match('^grip_pose_')~=nil or k:match('^grip_donor_')~=nil or k=='grip_fallback_applied')
 end
 local function curl_fingers(c)
  local fields,neutral={},V.grip_pose_local_neutral
  for k,v in pairs(V) do if shared_grip_field(k) then fields[k]=v end end
  local ok,res=pcall(V.apply_grip_pose_to_resolved_hand,c.hand,'longgun','V80_support','left')
  neutral=neutral or V.grip_pose_local_neutral
  local created={}
  for k in pairs(V) do if shared_grip_field(k) and fields[k]==nil then created[#created+1]=k end end
  for _,k in ipairs(created) do V[k]=nil end
  for k,v in pairs(fields) do V[k]=v end
  -- Keep the captured neutral finger angles (needed to reopen the hand).
  if V.grip_pose_local_neutral==nil then V.grip_pose_local_neutral=neutral end
  return ok and res==true
 end
 -- V135: the LEFT hand closes around a magazine (manual reload script), with the
 -- same finger pose as the support grip, and opens again exactly as it was.
 shared.afvrLeftGrip=function(on)
  local hand=S.raw_tracking_components and S.raw_tracking_components[left] or nil
  if not valid(hand) then return false end
  if on then
   if shared.afvr_left_grip_saved then return true end
   if shared.afvr_support_active==true then return false end
   local saved={}
   for i=0,hand:GetNumBones()-1 do
    local name=hand:GetBoneName(i);local text=name:to_string():lower()
    if text:find('thumb',1,true) or text:find('index',1,true) or text:find('middle',1,true) or text:find('ring',1,true) or text:find('pinky',1,true) then
     saved[#saved+1]={name=name,pose=copy_transform(hand:GetBoneTransformByName(name,1))}
    end
   end
   if #saved==0 then return false end
   shared.afvr_left_grip_saved={hand=d.key(hand),bones=saved}
   return curl_fingers({hand=hand})
  end
  local sv=shared.afvr_left_grip_saved;shared.afvr_left_grip_saved=nil
  if sv and sv.hand==d.key(hand) and not shared.afvr_support_active==true then
   for _,b in ipairs(sv.bones) do pcall(function() hand:SetBoneTransformByName(b.name,typed(b.pose),1) end) end
  end
  return true
 end
 -- ---- V248: the LEFT hand holds a gun where the game's own left hand does -----
 -- The game's hidden first-person arms hold every two-handed gun with the left
 -- hand on its foregrip / pump, animated per gun. Once per gun (a few seconds
 -- after drawing it, when no reload or other animation plays) the game's l_hand
 -- is read relative to its r_gun - the point the gun hangs from, which is where
 -- the VR gun sits too. Grabbing then puts the VR left hand exactly there, and
 -- the fingers take the game's own left finger pose (as before).
 data.support.game_left=type(data.support.game_left)=='table' and data.support.game_left or {}
 if data.support.game_pose==nil then data.support.game_pose=true end
 local support -- (made below; the reader needs to know whether it is holding)
 local v248={asset=nil,since=0,next=0,tries=0,last=nil,done={},logs=0}
 v248.fname={}
 local function bname(n) v248.fname[n]=v248.fname[n] or u.fname_from_string(n);return v248.fname[n] end
 function v248.read()
  local fp=S.fp_arms
  if not valid(fp) then return nil,'no game arms' end
  local src=S.held_component
  if not valid(src) then return nil,'no game gun' end
  local sock='?'
  pcall(function() sock=src.AttachSocketName:to_string() end)
  if sock~='r_gun' then return nil,'the game holds it on '..tostring(sock) end
  local lh=fp:GetSocketTransform(bname('l_hand'),2)
  local rg=fp:GetSocketTransform(bname('r_gun'),2)
  -- V255: the game's r_gun socket carries a x100 scale (the gun hangs on it at x0.01), so
  -- taking it as it is shrank the left hand's offset 100 times: every gun read "0 cm".
  -- The gun's own frame is the socket without its scale.
  local gun_frame=u.get_transform(rg.Translation,rg.Rotation,{X=1,Y=1,Z=1})
  local rel=copy_transform(km:ComposeTransforms(lh,km:InvertTransform(gun_frame)))
  local t=rel.Translation
  local dist=math.sqrt(t.X*t.X+t.Y*t.Y+t.Z*t.Z)
  if dist<8 or dist>80 then return nil,string.format('the game\'s left hand is %.0f cm from the gun (not on it)',dist) end
  -- V259: a hand far to the side of the barrel line is not holding the gun (one-handed pistols read 31 cm off)
  local side=math.sqrt(t.Y*t.Y+t.Z*t.Z)
  if side>v248.SIDE_MAX then return nil,string.format('the game\'s left hand is %.0f cm to the side of the gun (a one-handed hold)',side) end
  -- V255: no "in front" test: which way a gun model points along its socket is not known for every gun
  return rel
 end
 local function close_rel(a,b)
  local ta,tb,qa,qb=a.Translation,b.Translation,a.Rotation,b.Rotation
  local dt=math.sqrt((ta.X-tb.X)^2+(ta.Y-tb.Y)^2+(ta.Z-tb.Z)^2)
  local dot=math.abs(qa.X*qb.X+qa.Y*qb.Y+qa.Z*qb.Z+qa.W*qb.W)
  return dt<1.5 and dot>0.998 -- V254: the game's idle breathing moves the hand a little
 end
 v248.SIDE_MAX=22
 -- V259: saved readings that are not a hold on the gun are dropped once
 if data.support.v259~=true then
  data.support.v259=true
  data.support.game_none=type(data.support.game_none)=='table' and data.support.game_none or {}
  for asset,g in pairs(data.support.game_left or {}) do
   local t=type(g)=='table' and g.t or nil
   if not t or math.sqrt((t.Y or 0)^2+(t.Z or 0)^2)>v248.SIDE_MAX then data.support.game_left[asset]=nil;data.support.game_none[asset]=true end
  end
  save()
 end
 function v248.tick(now)
  if data.support.game_pose==false then return end
  local asset=S.held_category=='ranged' and S.held_asset or nil
  if asset~=v248.asset then v248.asset=asset;v248.since=now;v248.tries=0;v248.last=nil;v248.warm=nil end
  if not asset or v248.done[asset] then return end
  -- V259: a gun that is known (or known to be held one-handed) is never read again: every
  -- draw kept the game's hidden arms animating and read them for seconds ("read again")
  data.support.game_none=type(data.support.game_none)=='table' and data.support.game_none or {}
  if data.support.game_left[asset] or data.support.game_none[asset] then v248.done[asset]=true;return end
  if now-v248.since<3.0 or now<v248.next then return end
  v248.next=now+0.4
  -- the game's arms must be standing still with the gun (no reload / draw / use animation)
  if (support and support.active) or shared.afvr_menu_open==true or S.transition_active==true then return end
  local busy=false
  pcall(function() busy=S.local_pawn.IsReloading==true end)
  if busy then return end
  -- V249: no wait for "no animation" (the game's arms always play one with a gun in hand,
  -- so V248 never read): two readings 0.4 s apart that agree are the gun at rest
  -- V254: the game's hidden arms only animate while the main script lets them (it
  -- switches their animation off again every frame), so every V248-V253 reading saw
  -- an un-animated pose (the sniper's "0 cm"). The arms are kept animating while this
  -- reads (V.fp_tick_hold_until, honoured by the main script); the first look only
  -- starts them.
  V.fp_tick_hold_until=now+1.0
  pcall(V.ensure_fp_arms_animation_tick)
  if not v248.warm or v248.warm_asset~=asset then v248.warm=true;v248.warm_asset=asset;return end
  v248.tries=v248.tries+1
  local ok,rel,why=pcall(v248.read)
  if ok and rel then
   if v248.last and close_rel(rel,v248.last) then
    v248.done[asset]=true
    local t,q=rel.Translation,rel.Rotation
    local old=data.support.game_left[asset]
    data.support.game_left[asset]={t={X=t.X,Y=t.Y,Z=t.Z},q={X=q.X,Y=q.Y,Z=q.Z,W=q.W}}
    save()
    v248.logs=v248.logs+1
    if v248.logs<=20 then d.log(string.format('LEFT HAND GAME HOLD | %s | left hand at %.1f,%.1f,%.1f cm from the grip point | %s',tostring(asset):match('[^/%.]+$') or tostring(asset),t.X,t.Y,t.Z,old and 'read again' or 'new')) end
    return
   end
   v248.last=rel
  else
   v248.last=nil
   if v248.tries==3 and v248.logs<=20 then v248.logs=v248.logs+1;d.log('LEFT HAND GAME HOLD | '..(tostring(asset):match('[^/%.]+$') or tostring(asset))..' | still reading: '..tostring(ok and why or rel)) end
   if v248.tries>=30 then
    v248.done[asset]=true
    data.support.game_none[asset]=true;save() -- V259: not tried again in later sessions
    if v248.logs<=20 then v248.logs=v248.logs+1;d.log('LEFT HAND GAME HOLD | '..(tostring(asset):match('[^/%.]+$') or tostring(asset))..' | not read: '..tostring(ok and why or rel)..(data.support.game_left[asset] and ' | the earlier reading stays' or ' | your own / the default grip is used')) end
   end
  end
 end
 support=support_lib.new({
  game_known=function(c) return data.support.game_left[c.asset]~=nil end,
  game_pose=function(c)
   local g=data.support.game_left[c.asset]
   if not g or not valid(c.weapon) then return nil end
   local rel=u.get_transform({X=g.t.X,Y=g.t.Y,Z=g.t.Z},{X=g.q.X,Y=g.q.Y,Z=g.q.Z,W=g.q.W},{X=1,Y=1,Z=1})
   local t=copy_transform(km:ComposeTransforms(rel,c.weapon:K2_GetComponentToWorld()))
   t.Scale3D={X=1,Y=1,Z=1}
   return t
  end,
  context=current,log=d.log,save=save,
  world_pose=world_pose,local_pose=local_pose,
  default_pose=function(c,length)
   local base=c.grip:K2_GetComponentLocation();local direction=d.controllers.getControllerDirection(right)
   local tip=shared.getHeldBarrelPose and shared.getHeldBarrelPose()
   local position
   if not c.ranged then
    -- V294 melee: take hold anywhere along the weapon - the nearest place to your LEFT hand
    -- on the line from the weapon hand (to its tip when known, else straight ahead)
    local ex,ey,ez
    if tip and support_lib.distance(base,tip)>12 then ex,ey,ez=tip.X-base.X,tip.Y-base.Y,tip.Z-base.Z
    elseif direction then ex,ey,ez=direction.X*length*2,direction.Y*length*2,direction.Z*length*2
    else return nil end
    local len2=ex*ex+ey*ey+ez*ez
    local k=((c.left.X-base.X)*ex+(c.left.Y-base.Y)*ey+(c.left.Z-base.Z)*ez)/math.max(1,len2)
    local len=math.sqrt(len2)
    k=math.max(math.min(0.9,M.MELEE_MIN_HOLD_CM*1.3/len),math.min(0.9,k))
    position={X=base.X+ex*k,Y=base.Y+ey*k,Z=base.Z+ez*k}
   elseif tip and support_lib.distance(base,tip)>12 then
    position={X=base.X+(tip.X-base.X)*.55,Y=base.Y+(tip.Y-base.Y)*.55,Z=base.Z+(tip.Z-base.Z)*.55-3}
   elseif direction then position={X=base.X+direction.X*length,Y=base.Y+direction.Y*length,Z=base.Z+direction.Z*length-3}
   else return nil end
   local t=copy_transform(c.hand:GetBoneTransformByName(bone,0));t.Translation=position
   return t
  end,
  wrist_rotation=function(c) return copy_transform(c.hand:GetBoneTransformByName(bone,0)).Rotation end,
  acquire=function(c)
   local saved=baseline(c)
   return saved,curl_fingers(c)
  end,
  fingers=curl_fingers,
  attach=attach,detach=detach,
  steady_begin=steady_begin,
  steady_angle=function() return steady.active and steady.angle or nil end,
  steady_end=steady_end,
  capture=function(c) return local_pose(c,copy_transform(c.hand:GetBoneTransformByName(bone,0))) end
 },data.support)

 -- Hand pointing for pickups and chests (V85); see libs/abiotic_point_redirect.lua.
 local redirect=redirect_lib.new({log=d.log,valid=valid,key=d.key,property=d.property,settings=data.point,
  set_property=function(object,name,value) object[name]=value end,
  pawn=function() return S.local_pawn end,ready=function() return shared.isHeldWorldCurrent() end,
  -- V271: never while a gun is held. The game's bullet line starts at whatever the
  -- character's FirstPersonCamera variable holds at the shot ("Local Do Ranged Attack":
  -- FirstPersonCamera.K2_GetComponentLocation along AimSwayNode) - while pointing, that is
  -- the stand-in on your right hand, so shots fired in the same frame as a pointing check
  -- started from the hand and missed the barrel's line.
  blocked=function() return S.vr_pointer_active==true or S.pc_overlay_active==true or S.respawn_window_active==true or S.transition_active==true or S.held_category=='ranged' end,
  controller=function() return uevr.api:get_player_controller(0) end,
  grip=function() return S.raw_grip_references[right] end,
  find_object=function(name) return uevr.api:find_uobject(name) end,
  create_camera=function() return u.create_component_of_class('Class /Script/Engine.CameraComponent',true,u.get_transform(),false,nil,'AbioticVR_PointProxy') end,
  attach=function(proxy,grip)
   proxy:K2_AttachTo(grip,none,0,false) -- identity offset: sits on the hand, looks along the aim axis
   -- V264: this stand-in camera now answers "active", like the game's real first-person
   -- camera it stands in for. The character's own blueprint asks FirstPersonCamera.IsActive()
   -- when the held item is refreshed (UpdateTPItemMesh, RefreshSelectedHotbarSlot,
   -- OnRep_ItemInHand_BP); "not active" means "third-person view" to it: it shows the
   -- body's copy of the item to you and hands the weapon that copy as its mesh
   -- (OnMeshComponentReady(TP_ItemInHand,false)). A laser weapon then fastens its beam to
   -- the body copy's muzzle - every time the item refreshes, which while a laser fires is
   -- ten times a second (the battery drains). That was the beam "starting off the gun" and
   -- "flickering / jumping" (LASER FIX lines since V198: fastened to
   -- NODE_AddStaticMeshComponent-12, 16-70 cm from the barrel). The stand-in sits on an
   -- actor of its own, never a view target, so being active changes nothing you see.
   -- Off (as before V264): _G.AbioticFactorVR_V38.afvr_point_proxy_active=false
   local want=shared.afvr_point_proxy_active~=false
   pcall(function() proxy:SetActive(want,false) end)
   local says=nil
   pcall(function() says=proxy:IsActive() end)
   d.log('POINT REDIRECT: stand-in camera answers active='..tostring(says)..' (wanted '..tostring(want)..') | the game keeps its first-person item path while pointing')
  end})

 -- Experimental body view (V86+); see libs/abiotic_body_view.lua. Off by default.
 local fnames={}
 local scale_vecs={} -- V183
 local function fname(text)
  local n=fnames[text]
  if not n then n=u.fname_from_string(text);fnames[text]=n end
  return n
 end
 local function plain(t)
  local p,q=t.Translation,t.Rotation
  return {p={X=p.X,Y=p.Y,Z=p.Z},q={X=q.X,Y=q.Y,Z=q.Z,W=q.W}}
 end
 local one={X=1,Y=1,Z=1}
 -- Proof that a cached object is still the one we made (names carry a unique number).
 local function identity(c)
  local ok,name=pcall(function() return c:get_full_name() end)
  return ok and name or nil
 end
 local function materials_key(c)
  if not c.GetNumMaterials or not c.GetMaterial then return nil end
  local parts={}
  for i=0,math.min(c:GetNumMaterials(),8)-1 do parts[#parts+1]=tostring(d.key(c:GetMaterial(i))) end
  return table.concat(parts,',')
 end
 local function copy_materials(from,to) u.copyMaterials(from,to,false) end
 -- V97: the knuckle bones of a VR hand, found once per hand. Finger roots do
 -- not move when the fingers curl, so they give the hand's own direction.
 local hand_bones={}
 local function knuckles(hand,side)
  local key=tostring(d.key(hand))..(side>0 and 'R' or 'L')
  local found=hand_bones[key]
  if found~=nil then return found or nil end
  local wanted,seen={}, {}
  local mark,mark_end,word=side>0 and 'r_' or 'l_',side>0 and '_r' or '_l',side>0 and 'right' or 'left'
  for i=0,hand:GetNumBones()-1 do
   local name=hand:GetBoneName(i)
   local text=name:to_string():lower()
   if #seen<40 then seen[#seen+1]=text end
   if text:sub(1,2)==mark or text:sub(-2)==mark_end or text:find(mark_end..'_',1,true) or text:find(word,1,true) then
    for _,finger in ipairs({'middle','index','pinky','little','ring'}) do
     if not wanted[finger] and text:find(finger,1,true) then wanted[finger]={name=name,text=text} end
    end
   end
  end
  local middle,index,little=wanted.middle or wanted.ring or wanted.index,wanted.index,wanted.pinky or wanted.little or wanted.ring
  if middle then
   found={middle=middle.name,index=index and little and index~=little and index.name or nil,little=index and little and index~=little and little.name or nil}
   d.log(string.format('BODY ARMS hand bones | %s hand | fingers_from=%s | side_from=%s -> %s',side>0 and 'right' or 'left',
    middle.text,index and index.text or 'none',little and little.text or 'none'))
  else
   found=false
   d.log('BODY ARMS hand bones | '..(side>0 and 'right' or 'left')..' hand | no finger bones found; the controller steers the elbow as before V97 | bones='..table.concat(seen,','))
  end
  hand_bones[key]=found
  return found or nil
 end
 local function direction(a,b)
  local x,y,z=b.X-a.X,b.Y-a.Y,b.Z-a.Z
  local n=math.sqrt(x*x+y*y+z*z)
  if n<0.05 then return nil end
  return {X=x/n,Y=y/n,Z=z/n}
 end
 -- V97: which way the VR hand points (wrist -> knuckles) and where its
 -- little-finger side is (index knuckle -> little-finger knuckle), in the world.
 local function hand_frame(side)
  local hand=S.raw_tracking_components[side>0 and right or left]
  if not valid(hand) then return nil end
  local bones=knuckles(hand,side)
  if not bones then return nil end
  local wrist=hand:GetBoneTransformByName(fname(side>0 and 'r_hand' or 'l_hand'),0).Translation
  local f=direction(wrist,hand:GetBoneTransformByName(bones.middle,0).Translation)
  if not f then return nil end
  local l=nil
  if bones.index and bones.little then
   l=direction(hand:GetBoneTransformByName(bones.index,0).Translation,hand:GetBoneTransformByName(bones.little,0).Translation)
  end
  return {f=f,l=l}
 end
 -- Arms with elbows (V89); see libs/abiotic_body_arms.lua. Off by default.
 local arms_d={log=d.log,valid=valid,key=d.key,settings=data.body,
  identity=identity,materials_key=materials_key,copy_materials=copy_materials,
  arm_bones=function(names) local _,list=body_lib.pick_bones(names,1);return list end,
  bone_names=function(c)
   local out={}
   for i=0,c:GetNumBones()-1 do out[#out+1]=c:GetBoneName(i):to_string():lower() end
   return out
  end,
  -- V284: show / hide whole material sections of a twin by slot name (the body's own hands).
  -- Returns the names done, or nil when none was found or the engine did not take it.
  hand_sections=function(twin,show,names)
   local done={}
   for _,name in ipairs(names) do
    local i=twin:GetMaterialIndex(fname(name))
    if type(i)=='number' and i>=0 then
     twin:ShowMaterialSection(i,0,show==true,0)
     local shown=nil
     pcall(function() shown=twin:IsMaterialSectionShown(i,0) end)
     if shown~=nil and shown~=(show==true) then return nil end
     done[#done+1]=name..'#'..tostring(i)
    end
   end
   if #done==0 then return nil end
   return table.concat(done,' ')
  end,
  create_twin=function(source,root)
   -- Same mesh and materials, left in its reference pose for calibration.
   local twin=u.createPoseableMeshFromSkeletalMesh(source,{manualAttachment=true,useDefaultPose=true,tag='AbioticVR_V89_BodyArms'})
   if not valid(twin) then return nil end
   pcall(V.v89_mark_local_only,twin)
   twin:K2_AttachTo(root,none,0,false) -- keep relative: shares the root part's space, like the original part
   V.origin_setters:relative(twin,{X=0,Y=0,Z=0},{Pitch=0,Yaw=0,Roll=0},one)
   pcall(function() twin:SetCastShadow(false) end)
   -- V96: the engine decides whether to draw a part from a box around the
   -- mesh as it stands, not around where the arms really are; with the body
   -- set back behind the view that box can be wholly behind the camera while
   -- a sleeve is in front of it. Widen it (as the hood twin has since V91).
   pcall(function() twin:SetBoundsScale(5.0) end)
   twin:SetHiddenInGame(true,false) -- shown by the arms module once it is calibrated and posed
   return twin
  end,
  show=function(twin) twin:SetHiddenInGame(false,false) end,
  destroy=function(twin) u.detachAndDestroyComponent(twin,true,true) end,
  bone_component=function(twin,name) return plain(twin:GetBoneTransformByName(fname(name),1)) end,
  bone_world=function(twin,name) return plain(twin:GetBoneTransformByName(fname(name),0)) end,
  copy_pose=function(twin,leader) twin:CopyPoseFromSkeletalComponent(leader) end,
  bone_scale=function(twin,name) return string.format('%.2f',twin:GetBoneTransformByName(fname(name),1).Scale3D.X) end,
  -- V254: one reusable transform (it is copied by the call); a new one was made for every bone of every part, every frame
  set_bone_world=function(twin,name,p,q,scale) twin:SetBoneTransformByName(fname(name),u.get_transform(p,q,scale or one,true),0) end,
  -- V183: the same scale vector is reused (fingers are shrunk every frame)
  set_bone_scale=function(twin,name,size)
   local v=scale_vecs[size]
   if not v then v=u.vector(size,size,size);scale_vecs[size]=v end
   twin:SetBoneScaleByName(fname(name),v,1)
  end,
  neck_bone=function(names) local i=body_lib.pick_bones(names,2);return i and names[i] or nil end,
  chest_bone=function(names) local i=body_lib.pick_bones(names,3);return i and names[i] or nil end,
  -- The tracked controller itself (+X aim, +Y right, +Z up), not the fitted hand mesh.
  controller_rotation=function(side)
   local grip=S.raw_grip_references[side>0 and right or left]
   if not valid(grip) then return nil end
   local q=grip:K2_GetComponentToWorld().Rotation
   return {X=q.X,Y=q.Y,Z=q.Z,W=q.W}
  end,
  hand_frame=hand_frame,
  -- The VR hand's wrist, in the world. side: 1 right, -1 left.
  wrist=function(side)
   local hand=S.raw_tracking_components[side>0 and right or left]
   if not valid(hand) then return nil end
   local p=hand:GetBoneTransformByName(fname(side>0 and 'r_hand' or 'l_hand'),0).Translation
   return {X=p.X,Y=p.Y,Z=p.Z}
  end}
 local arms=arms_lib.new(arms_d)
 -- ---- V185: other VR players' arms and hands ---------------------------------
 -- For each other player who sends their controllers (the V181 share script),
 -- the same arm solve runs on THEIR character: poseable copies of their worn
 -- upper-body parts and of the bare body (it carries the hands) follow their
 -- controllers; the originals are only left out of the picture on this screen
 -- (they keep animating and keep their shadow). Things held in their hands are
 -- moved onto the copy so they stay in the hand. Nothing of this touches your
 -- own body, and everything is put back when a player leaves or stops sending.
 local other={peers={},BACK=8,made=0,EYES=10,SHIFT_MAX=45,
  -- V186: every part of their character that carries bones, so the whole body can be turned
  PARTS={'Mesh','TorsoMesh','PantsMesh','Armor_Suit','Armor_Torso','Armor_Arms','Armor_Legs','Armor_Helmet','HairMesh','BeardMesh','HeadAccessoryMesh'}}
 data.other_arms=type(data.other_arms)=='table' and data.other_arms or {}
 if data.other_arms.on==nil then data.other_arms.on=true end
 if data.other_arms.items==nil then data.other_arms.items=true end
 if data.other_arms.face==nil then data.other_arms.face=true end
 if data.other_arms.head==nil then data.other_arms.head=true end
 if data.other_arms.hands==nil then data.other_arms.hands=true end
 data.other_arms.tilt=math.max(-60,math.min(60,tonumber(data.other_arms.tilt) or 0))
 data.other_arms.roll=math.max(-180,math.min(180,tonumber(data.other_arms.roll) or 0))
 local function other_wrap(a) a=a%360;if a>180 then a=a-360 end;return a end
 -- An original part with a copy standing in: left out of the picture and its
 -- shadow, on this screen only. on=true puts it back as it was.
 -- V224: the two flags below leave one thing drawing: the see-through-walls
 -- outline (Employee Locator, and the outline on a player you look at). The
 -- game draws that from a separate pass (custom depth), so their hidden body
 -- still showed as an outline in the game's pose next to their VR body.
 local function other_show_original(h,on)
  local c=h and h.c
  if not valid(c) then return end
  pcall(function() c:SetRenderInMainPass(on) end)
  pcall(function() c:SetRenderInDepthPass(on) end)
  if h.shadow~=false then pcall(function() c:SetCastShadow(on) end) end
 end
 -- V224: the outline belongs on their VR body only. Every frame, one read per
 -- hidden part: when the game has switched the outline on for it, the switch
 -- is taken off the hidden part. The game switches it on for the copies
 -- itself (they hang on their body like their clothes do); a copy the game
 -- left out gets it from us, with the same colour number, for as long as the
 -- game's own locator outline lasts (10 s after it was last switched on).
 local function other_outline(e,now)
  for prop,h in pairs(e.hidden) do
   local c=h.c
   if valid(c) then
    local on=d.property(c,'bRenderCustomDepth')==true
    if on or h.outline_until then
     local t=e.arms.twins and e.arms.twins[prop]
     local twin=t and t.component
     if not valid(twin) then twin=nil end
     local act=M.outline_lib.step(h,on,twin~=nil and d.property(twin,'bRenderCustomDepth')==true,twin and d.key(twin) or nil,now)
     if act then
      local number=0
      if act.twin_on then
       number=tonumber(d.property(c,'CustomDepthStencilValue')) or 0
       pcall(function() twin:SetCustomDepthStencilValue(number);twin:SetRenderCustomDepth(true) end)
      end
      -- V298: remembered for the watch below (an outline that lasts)
      if on then
       if not e.outline or e.outline.number~=(tonumber(d.property(c,'CustomDepthStencilValue')) or 0) then
        e.outline={number=tonumber(d.property(c,'CustomDepthStencilValue')) or 0}
       end
       e.outline.until_=now+M.outline_lib.SECONDS;e.outline.poll=now+M.outline_lib.POLL
      end
      if act.twin_off then pcall(function() twin:SetRenderCustomDepth(false) end) end
      if act.original_off then
       pcall(function() c:SetRenderCustomDepth(false) end)
       other.outline_taken=(other.outline_taken or 0)+1
       if other.outline_taken<=12 then
        d.log('OTHER PLAYER '..e.id..' | outline taken off their hidden body | part='..prop..' | '
         ..(act.how=='ours' and ('put on their VR body by the mod for '..M.outline_lib.SECONDS..' s, colour number '..number) or 'the game outlines their VR body itself'))
       end
      end
     end
    end
   end
  end
 end
 -- V298: "the outline when someone is using a player tracker only tracks their backpack not the
 -- outline of the character". See libs/abiotic_other_outline.lua watch(). Runs once a second
 -- per player, only while an outline of theirs is being looked after.
 local function other_outline_watch(e,pawn,now)
  local o=e.outline
  if not o or now<(o.poll or 0) then return end
  o.poll=now+M.outline_lib.POLL
  if not o.seen and now>(o.until_ or 0)+1 then e.outline=nil;return end
  other.prim_class=other.prim_class or u.get_class('Class /Script/Engine.PrimitiveComponent')
  local skip={}
  for _,h in pairs(e.hidden) do if valid(h.c) then skip[d.key(h.c)]=true end end
  for _,t in pairs(e.arms.twins or {}) do if t.component and valid(t.component) then skip[d.key(t.component)]=true end end
  local witness=false
  pcall(function()
   local list=pawn:K2_GetComponentsByClass(other.prim_class) or {}
   for _,c in pairs(list) do
    if valid(c) and not skip[d.key(c)] and d.property(c,'bRenderCustomDepth')==true
     and (tonumber(d.property(c,'CustomDepthStencilValue')) or 0)==o.number then witness=true;break end
   end
  end)
  local what=M.outline_lib.watch(o,witness,now)
  if what=='extend' then
   -- every copy is outlined (also one that appeared after the game switched the outline on)
   for prop,h in pairs(e.hidden) do
    local t=e.arms.twins and e.arms.twins[prop]
    local twin=t and t.component
    if valid(twin) then
     if h.outline_twin~=d.key(twin) or d.property(twin,'bRenderCustomDepth')~=true then
      pcall(function() twin:SetCustomDepthStencilValue(o.number);twin:SetRenderCustomDepth(true) end)
     end
     h.outline_twin=d.key(twin);h.outline_until=o.until_
    end
   end
   if not o.said then
    o.said=true
    d.log('OTHER PLAYER '..e.id..' | a lasting outline (tracker): their VR body stays outlined for as long as the game outlines a part of theirs we do not hide | colour number '..tostring(o.number))
   end
  elseif what=='end' then
   for _,h in pairs(e.hidden) do if h.outline_until then h.outline_until=now end end
   d.log('OTHER PLAYER '..e.id..' | the game ended their outline: taken off their VR body')
   e.outline=nil
  end
 end
 local function other_put_back(e,why)
  for key,m in pairs(e.moved) do
   if valid(m.c) and valid(m.from) then pcall(function() m.c:K2_AttachToComponent(m.from,m.socket,0,0,0,false) end) end
   e.moved[key]=nil
  end
  for prop,h in pairs(e.hidden) do
   -- V224: an outline the game is still showing on the copy goes back to their own body
   -- (only one the game put there: the game takes that one off again itself)
   pcall(function()
    local t=e.arms.twins and e.arms.twins[prop]
    local twin=t and t.component
    if valid(h.c) and valid(twin) and M.outline_lib.give_back(h,d.property(twin,'bRenderCustomDepth')==true,d.key(twin)) then
     h.c:SetCustomDepthStencilValue(tonumber(d.property(twin,'CustomDepthStencilValue')) or 0)
     h.c:SetRenderCustomDepth(true)
    end
   end)
   other_show_original(h,true);e.hidden[prop]=nil
  end
  if why then d.log('OTHER PLAYER '..e.id..' | their own body is shown again ('..why..')') end
 end
 -- V186: are YOUR hands still drawn? (reported invisible once while another player's arms showed)
 local function other_own_hands(e,when)
  local parts={}
  for name,side in pairs({left=left,right=right}) do
   local c=S.raw_tracking_components and S.raw_tracking_components[side]
   if valid(c) then
    parts[#parts+1]=string.format('%s: visible=%s hidden_in_game=%s main_pass=%s owner_no_see=%s',name,tostring(d.property(c,'bVisible')),tostring(d.property(c,'bHiddenInGame')),tostring(d.property(c,'bRenderInMainPass')),tostring(d.property(c,'bOwnerNoSee')))
   else parts[#parts+1]=name..': no hand component' end
  end
  d.log('OTHER PLAYER '..e.id..' | your own hands '..when..' | '..table.concat(parts,' | '))
 end
 -- V206: which way round a controller's right axis lifts its nose (worked out
 -- once with the same maths the tilt uses, so the sign cannot be guessed wrong)
 do
  local h=math.rad(45)/2
  local _,_,z=arms_lib.rotate({X=0,Y=math.sin(h),Z=0,W=math.cos(h)},1,0,0)
  other.PITCH_SIGN=z>0 and 1 or -1
 end
 local function other_make(id)
  local e={id=id,targets={},rot={},hidden={},moved={},sync_at=0,settings={arms=true,arm_length=1.15,elbow_wrist=0.15,sleeve_twist=0.7,sleeve_auto=true,sleeve_auto_amount=0.85}}
  local deps={}
  for k,v in pairs(arms_d) do deps[k]=v end
  deps.other_player=true;deps.parts=other.PARTS;deps.settings=e.settings;deps.hand_frame=nil
  deps.log=function(m) d.log('OTHER PLAYER '..id..' | '..m) end
  deps.controller_rotation=function(side) return e.rot[side] end
  deps.wrist=function(side) return e.targets[side] end
  deps.body_turn=function() return e.turn end
  -- V289: "shaky and stuttery still when waving fast". The game turns another player's
  -- character to where their RIGHT hand aims, so waving that hand whips the character round.
  -- Their VR body hung on that character and was turned back each frame by (facing - the
  -- character's turn) - read before the game moved the character for the frame, so always a
  -- frame late: the faster the hand, the bigger the error, and body, arms and hands shook
  -- with it. Now the copy's turn does not come from the character at all: it is set in the
  -- world to the way they really face. Their place still comes from the character.
  e.abs={}
  deps.hold_yaw=function(twin)
   local k=d.key(twin)
   if e.hold==nil then
    if e.abs[k] then
     e.abs[k]=nil
     pcall(function() twin:SetAbsolute(false,false,false) end)
     pcall(function() V.origin_setters:relative(twin,{X=0,Y=0,Z=0},{Pitch=0,Yaw=0,Roll=0},one) end)
    end
    return false
   end
   if e.abs[k]==false then return false end
   -- V293: with "lighter drawing" the copy's PLACE is set in the world as well (their
   -- character's place + the slide under their headset): one call for the whole part instead
   -- of reading and writing its first bone (each bone call walks the whole skeleton).
   local want=e.hold_p and 2 or 1
   if e.abs[k]~=want then
    local ok_a,why=pcall(function() twin:SetAbsolute(want==2,true,false) end)
    if ok_a and want==1 then pcall(function() twin:K2_SetRelativeLocation(u.vector(0,0,0),false,V.origin_setters:hit_result(),false) end) end
    e.abs[k]=ok_a and want or false
    if not e.abs_said then
     e.abs_said=true
     d.log('OTHER PLAYER '..id..' | body held steady in the world (its turn no longer comes from their character'..(want==2 and '; its place set in the world too' or '')..') | ok='..tostring(ok_a)..(ok_a and '' or (' | '..tostring(why)..' | the older way is used')))
    end
    if not ok_a then return false end
   end
   local ok_r
   if want==2 then
    ok_r=pcall(function() twin:K2_SetWorldLocationAndRotation(u.vector(e.hold_p.X,e.hold_p.Y,e.hold_p.Z),u.rotator(0,e.hold,0),false,V.origin_setters:hit_result(),false) end)
   else
    ok_r=pcall(function() twin:K2_SetWorldRotation(u.rotator(0,e.hold,0),false,V.origin_setters:hit_result(),false) end)
   end
   if not ok_r then e.abs[k]=false end
   return ok_r,ok_r and want==2
  end
  -- V293 (a trial, off unless switched on): one part of their copy is posed and the other
  -- parts simply follow its bones, the way the game itself hangs clothes on a body.
  deps.follow=function(twin,lead)
   if lead~=nil and data.other_arms.follow~=true then return false end
   local ok_f=pcall(function() twin:SetLeaderPoseComponent(lead,true,false) end)
   if not ok_f then ok_f=pcall(function() twin:SetMasterPoseComponent(lead,true) end) end
   if lead~=nil and not e.follow_said then
    e.follow_said=true
    d.log('OTHER PLAYER '..id..' | trial: the parts of their copy follow one posed part | ok='..tostring(ok_f))
   end
   return ok_f
  end
  deps.follow_on=function() return data.other_arms.follow==true end
  deps.body_shift=function() return e.shift end
  -- V308: while a hand with fingers is shown on their wrist, their own fixed hand is shrunk away
  deps.hand_hidden=function(sign) local ph=e.ph;return ph~=nil and ph.shown[sign]==true end
  e.wrist={}
  deps.hand_at=function(sign,p) local w=e.wrist[sign];if not w then w={};e.wrist[sign]=w end;w.X,w.Y,w.Z=p.X,p.Y,p.Z;w.fresh=true end
  deps.head_turn=function() return e.look end
  deps.head_bone=function(names) for _,n in ipairs(names) do if n=='head' then return n end end;return nil end
  deps.bone_scale3=function(twin,name) local v=twin:GetBoneTransformByName(fname(name),0).Scale3D;return {X=v.X,Y=v.Y,Z=v.Z} end
  -- their copies cast the shadow (the originals' shadows would face the old way)
  deps.create_twin=function(source,root)
   local twin=arms_d.create_twin(source,root)
   if valid(twin) then pcall(function() twin:SetCastShadow(true) end) end
   return twin
  end
  e.arms=arms_lib.new(deps)
  other.made=other.made+1
  return e
 end
 -- Things attached to a socket of their body (what they hold, a backpack) go
 -- onto the copy of the body, so they turn and move with it.
 -- V210: the left forearm bone of their copy (from the arm chains; l_arm2 here)
 function other.forearm_bone(e)
  local name=nil
  pcall(function() for _,c in ipairs(e.arms.chains or {}) do if c.side==-1 and c.arm2 then name=c.arm2 end end end)
  return name or 'l_arm2'
 end
 local function other_move_items(e,root,twin)
  local kids=d.property(root,'AttachChildren')
  if not kids then return end
  for _,kid in pairs(kids) do
   pcall(function()
    if not valid(kid) then return end
    local socket=d.property(kid,'AttachSocketName')
    local text=socket and socket:to_string() or 'None'
    if text=='None' then return end
    -- V207: the game writes this socket as r_hand or R_Hand depending on the item
    -- (the test PC saw 'R_Hand' for the lantern light, so the light was never aimed)
    local low=string.lower(text)
    -- V197: something found on their own body again was put back there by the
    -- game (it re-attaches what they hold): it goes onto the copy again. Before,
    -- it stayed on their hidden body, which the game animates elsewhere - the
    -- spear / flashlight floated 25-100 cm from their VR hand.
    local again=e.moved[d.key(kid)]~=nil
    -- V210: their shield goes on the forearm of the copy, not its hand. The hand
    -- of the copy turns with their controller, which swung the shield about; a
    -- shield is strapped to the arm. Where it sits on the arm is taken from how
    -- the game holds it on their own body (shield against forearm), once.
    if low=='l_hand' and data.other_arms.shield_forearm~=false and valid(e.pawn_obj) then
     local sc=d.property(e.pawn_obj,'ShieldComponent_TP')
     if sc~=nil and d.key(sc)==d.key(kid) then
      local before=e.moved[d.key(kid)]
      local rel=before and before.shield_rel or nil
      local bone=other.forearm_bone(e)
      if not rel then
       local a=root:GetSocketTransform(fname(bone),0)
       local k=kid:K2_GetComponentToWorld()
       local qa={X=a.Rotation.X,Y=a.Rotation.Y,Z=a.Rotation.Z,W=a.Rotation.W}
       local inv=arms_lib.inverse(qa)
       local x,y,z=arms_lib.rotate(inv,k.Translation.X-a.Translation.X,k.Translation.Y-a.Translation.Y,k.Translation.Z-a.Translation.Z)
       local q=arms_lib.multiply(inv,{X=k.Rotation.X,Y=k.Rotation.Y,Z=k.Rotation.Z,W=k.Rotation.W})
       local r=u.rotatorFromQuat(q.X,q.Y,q.Z,q.W)
       local ws=kid:K2_GetComponentScale()
       rel={X=x,Y=y,Z=z,Pitch=r.Pitch,Yaw=r.Yaw,Roll=r.Roll,sx=ws.X,sy=ws.Y,sz=ws.Z}
       if x*x+y*y+z*z>60*60 then rel=nil end   -- not at their arm: leave it to the hand
      end
      if rel then
       kid:K2_AttachToComponent(twin,fname(bone),0,0,0,false)
       kid:K2_SetRelativeLocationAndRotation(u.vector(rel.X,rel.Y,rel.Z),u.rotator(rel.Pitch,rel.Yaw,rel.Roll),false,V.origin_setters:hit_result(),false)
       -- the copy's forearm is stretched along its length: the shield keeps its own size
       pcall(function() kid:SetAbsolute(false,false,true);kid:SetWorldScale3D(u.vector(rel.sx,rel.sy,rel.sz)) end)
       e.moved[d.key(kid)]={c=kid,from=root,socket=socket,light=false,hand='l',in_hand=false,shield_rel=rel}
       if again then e.reattached=(e.reattached or 0)+1;return end
       e.items_moved=(e.items_moved or 0)+1
       d.log(string.format('OTHER PLAYER %s | their shield is on the forearm of their VR body (%s) | from_the_arm_cm=%.0f,%.0f,%.0f',e.id,bone,rel.X,rel.Y,rel.Z))
       return
      end
     end
    end
    kid:K2_AttachToComponent(twin,socket,0,0,0,false)
    local light=nil
    if again then light=e.moved[d.key(kid)].light end
    if light==nil then
     -- V200: a light in their hand (flashlight) is aimed by us, see other.frame
     local cls='';pcall(function() cls=kid:get_class():get_fname():to_string() end)
     light=(low=='r_hand' or low=='l_hand') and string.find(cls,'Light',1,true)~=nil
    end
    local before=e.moved[d.key(kid)]
    e.moved[d.key(kid)]={c=kid,from=root,socket=socket,light=light,hand=(low=='l_hand') and 'l' or 'r',in_hand=(low=='r_hand' or low=='l_hand'),rel0=before and before.rel0 or nil}
    if again then e.reattached=(e.reattached or 0)+1;return end
    e.items_moved=(e.items_moved or 0)+1
    if e.items_moved<=8 then d.log('OTHER PLAYER '..e.id..' | attached thing follows their VR body | socket='..text..' | '..tostring(V.component_reads:name(kid))) end
   end)
  end
 end
 -- Called by the share script every frame for a player with fresh data.
 -- pose: {h=,l=,r=} each {p={X,Y,Z},r={Pitch,Yaw,Roll}} in the world. yaw: the
 -- way the game turns their character here. face: the way their body really
 -- faces (nil: not known). Returns true while their copy is showing.
 function other.frame(id,pawn,pose,yaw,face)
  if data.other_arms.on==false or not valid(pawn) then
   if other.peers[id] then other.drop(id,'switched off') end
   return false
  end
  local e=other.peers[id]
  if not e then e=other_make(id);other.peers[id]=e end
  e.pawn_obj=pawn -- V241: the object (shield lookup); e.pawn stays the key below
  if e.arms.faulted then
   -- paused after errors: their own body comes back, the markers take over
   if not e.fault_handled then
    e.fault_handled=true
    if e.ph then pcall(M.poses.other_hide,e) end -- V308
    other_put_back(e,'arms paused after errors')
    pcall(e.arms.shutdown,e.arms)
   end
   return false
  end
  local key=d.key(pawn)
  if e.pawn~=key then
   if e.pawn then other_put_back(e,'their character changed');pcall(e.arms.shutdown,e.arms) end
   e.pawn=key;e.sync_at=0
  end
  local root=d.property(pawn,'Mesh')
  if not valid(root) then return false end
  local now=os.clock()
  -- V283: "bodies in multiplayer shake crazy when waving arms". The game turns another
  -- player's character to where their RIGHT hand aims (UEVR aim) - that turn arrives by
  -- network updates, and the game glides the body it draws after them. Their body was
  -- turned to their real facing by (facing - the network turn) while the drawn body was
  -- still gliding: waving the aiming hand made the turn jump every update and the whole
  -- body shook. Now the turn the game is DRAWING is used (the body part's own turn less
  -- the character's fixed body offset), so the correction matches what is on screen.
  do
   local seen=nil
   pcall(function()
    if e.base_yaw==nil then
     e.base_yaw=false
     pcall(function() local r=pawn:GetBaseRotationOffsetRotator();e.base_yaw=tonumber(r.Yaw) or false end)
     if e.base_yaw==false then pcall(function() e.base_yaw=tonumber(root.RelativeRotation.Yaw) or false end) end
     d.log(string.format('OTHER PLAYER %s | body turn taken from the drawn body | body_offset_yaw=%s',e.id,tostring(e.base_yaw)))
    end
    if e.base_yaw then seen=other_wrap(tonumber(root:K2_GetComponentRotation().Yaw)-e.base_yaw) end
   end)
   if seen then
    e.yaw_gap=(e.yaw_gap or 0)+math.abs(other_wrap(yaw-seen));e.yaw_gap_n=(e.yaw_gap_n or 0)+1
    yaw=seen
   end
  end
  if now>=e.sync_at then
   e.sync_at=now+0.5
   local worn,by_prop={},{}
   for _,prop in ipairs(other.PARTS) do
    local c=d.property(pawn,prop)
    if valid(c) then
     local asset=V.component_reads:asset_name(c)
     if asset~=nil and d.property(c,'bVisible')~=false then worn[#worn+1]={prop=prop,component=c,asset=asset};by_prop[prop]=c end
    end
   end
   local ready=e.arms:sync(root,worn) or {}
   for _,prop in ipairs(other.PARTS) do
    local c,h=by_prop[prop],e.hidden[prop]
    if ready[prop] and c then
     if not h or h.c~=c then
      if h then other_show_original(h,true) end
      h={c=c,shadow=d.property(c,'CastShadow')}
      other_show_original(h,false);e.hidden[prop]=h
     end
    elseif h then other_show_original(h,true);e.hidden[prop]=nil end
   end
   -- their body keeps animating while it is left out of the picture
   if ready.Mesh and not e.tick_set then e.tick_set=true;pcall(function() root.VisibilityBasedAnimTickOption=0 end) end
   local twin=ready.Mesh and e.arms.twins.Mesh and e.arms.twins.Mesh.component
   if data.other_arms.items~=false and valid(twin) then other_move_items(e,root,twin)
   elseif next(e.moved) and not valid(twin) then
    for k,m in pairs(e.moved) do if valid(m.c) and valid(m.from) then pcall(function() m.c:K2_AttachToComponent(m.from,m.socket,0,0,0,false) end) end;e.moved[k]=nil end
   end
   if ready.Mesh and not e.checked then e.checked=now;pcall(other_own_hands,e,'as their copy appears')
   elseif e.checked and e.checked~=true and now-e.checked>=6 then e.checked=true;pcall(other_own_hands,e,'6 s later') end
  end
  if not e.arms:active() then
   if e.ph then pcall(M.poses.other_hide,e) end
   return false
  end
  pcall(other_outline,e,now)
  if e.outline then pcall(other_outline_watch,e,pawn,now) end
  -- V197: what they hold is checked 10 times a second (the game can put it back on their own body)
  if data.other_arms.items~=false and now>=(e.items_at or 0) then
   e.items_at=now+0.1
   local twin=e.arms.twins and e.arms.twins.Mesh and e.arms.twins.Mesh.component
   if valid(twin) then pcall(other_move_items,e,root,twin) end
  end
  e.settings.hand_tilt=data.other_arms.tilt
  e.settings.hand_roll=data.other_arms.roll
  e.settings.hand_turns=data.other_arms.hands~=false
  e.settings.flow_wrist=data.other_arms.flow_wrist~=false -- V205: their sleeves turn with their hands
  -- the way their body faces, and their head on it
  local facing=yaw
  e.turn,e.look=nil,nil
  if face and data.other_arms.face~=false then
   facing=face
   local delta=other_wrap(face-yaw)
   if math.abs(delta)>0.5 then e.turn=arms_lib.quat_from_rotator(0,delta,0) end
  end
  -- V289: the turn their copy is held at in the world (nil = the older bone-by-bone turn)
  e.hold=(face and data.other_arms.face~=false and data.other_arms.steady~=false and e.base_yaw) and (facing+e.base_yaw) or nil
  if pose.h and data.other_arms.head~=false then
   local r=pose.h.r
   local around=arms_lib.quat_from_rotator(0,facing,0)
   local own=arms_lib.quat_from_rotator(math.max(-70,math.min(70,r.Pitch)),math.max(-80,math.min(80,other_wrap(r.Yaw-facing))),math.max(-45,math.min(45,r.Roll)))
   e.look=arms_lib.multiply(arms_lib.multiply(around,own),arms_lib.inverse(around))
  end
  -- V193: their body stands under their headset (within 45 cm of where the game has it)
  e.shift=nil
  if pose.h and data.other_arms.under_head~=false then
   pcall(function()
    -- V197: their own body is a skeletal mesh: the head is read as a socket
    -- (bone_world is for the copy only; the slide never ran: avg 0 cm in V196)
    local hp=root:GetSocketLocation(fname('head'))
    local at=root:K2_GetComponentLocation() -- V283: the drawn body (was the network place)
    if not hp or not at then return end
    local ox,oy=hp.X-at.X,hp.Y-at.Y
    local dl=math.rad(other_wrap(facing-yaw))
    local px,py=at.X+ox*math.cos(dl)-oy*math.sin(dl),at.Y+ox*math.sin(dl)+oy*math.cos(dl)
    local fr=math.rad(facing)
    local sx,sy=pose.h.p.X-math.cos(fr)*other.EYES-px,pose.h.p.Y-math.sin(fr)*other.EYES-py
    local len=math.sqrt(sx*sx+sy*sy)
    if len>other.SHIFT_MAX then sx,sy=sx*other.SHIFT_MAX/len,sy*other.SHIFT_MAX/len end
    local last=e.shift_last
    if last then sx,sy=last.X+(sx-last.X)*0.2,last.Y+(sy-last.Y)*0.2 end
    e.shift_last={X=sx,Y=sy};e.shift={X=sx,Y=sy,Z=0}
    e.shift_sum=(e.shift_sum or 0)+math.sqrt(sx*sx+sy*sy);e.shift_n=(e.shift_n or 0)+1
   end)
  end
  -- V193: every 10 s, how far the things in their hands are from their VR hands
  if now-(e.report_at or 0)>=10 then
   e.report_at=now
   pcall(function()
    local parts,held={},0
    for _,m in pairs(e.moved) do
     local text=m.socket and m.socket:to_string() or ''
     text=string.lower(text)
     local side=(text=='r_hand' and 1) or (text=='l_hand' and -1) or nil
     if side and valid(m.c) and pose[side==1 and 'r' or 'l'] then
      held=held+1
      local l=m.c:K2_GetComponentLocation();local t=pose[side==1 and 'r' or 'l'].p
      if #parts<4 then parts[#parts+1]=string.format('%s@%s=%.0f',tostring(V.component_reads:name(m.c)),text,math.sqrt((l.X-t.X)^2+(l.Y-t.Y)^2+(l.Z-t.Z)^2)) end
     end
    end
    local all=0;for _ in pairs(e.moved) do all=all+1 end
    d.log(string.format('OTHER PLAYER %s | CHECK | body_slid_to_headset_avg_cm=%.0f | things_on_copy=%d | in_hands=%d | put_back_on_copy=%d | network_turn_ahead_of_drawn_body_avg_deg=%.1f | cm_from_their_controller: %s',
     e.id,(e.shift_n or 0)>0 and e.shift_sum/e.shift_n or 0,all,held,e.reattached or 0,(e.yaw_gap_n or 0)>0 and e.yaw_gap/e.yaw_gap_n or 0,#parts>0 and table.concat(parts,' ') or 'none'))
    e.shift_sum,e.shift_n=0,0;e.yaw_gap,e.yaw_gap_n=0,0
    local ph=e.ph
    if ph and ((ph.placed or 0)>0 or (ph.unplaced or 0)>0) then
     d.log(string.format('OTHER PLAYER %s | POSE HANDS | set on their arm\'s wrist=%d frames | not set=%d (%s) | arm wrist from where their controller puts the hand, avg cm=%.1f',
      e.id,ph.placed or 0,ph.unplaced or 0,tostring(ph.unplaced_why or '-'),(ph.placed or 0)>0 and ph.off/ph.placed or 0))
     ph.placed,ph.off,ph.unplaced,ph.unplaced_why=0,0,0,nil
    end
   end)
  end
  for side,part in pairs({[1]=pose.r,[-1]=pose.l}) do
   local q=arms_lib.quat_from_rotator(part.r.Pitch,part.r.Yaw,part.r.Roll)
   local ax,ay,az=arms_lib.rotate(q,1,0,0)
   e.rot[side]=q
   -- the wrist sits behind the palm, which is at the controller
   e.targets[side]={X=part.p.X-ax*other.BACK,Y=part.p.Y-ay*other.BACK,Z=part.p.Z-az*other.BACK}
  end
  -- V293: where their copy stands this frame (see hold_yaw)
  e.hold_p=nil
  if e.hold~=nil and data.other_arms.light~=false then
   local rl=root:K2_GetComponentLocation()
   e.hold_p={X=rl.X+(e.shift and e.shift.X or 0),Y=rl.Y+(e.shift and e.shift.Y or 0),Z=rl.Z}
  end
  local started=os.clock()
  local oc=shared.afvr_other_cost
  if not oc then oc={pre=0,arms=0,aim=0};shared.afvr_other_cost=oc end
  oc.pre=(oc.pre or 0)+(started-now) -- V288: see the SHARE COST log line
  -- V308: their hand poses (their own hands have no finger bones). Before the arms, so the
  -- arms know this frame whether their own hand is to be shrunk away.
  if M.poses and (e.ph or shared.afvr_peer_poses) then
   local okp,whyp=pcall(M.poses.other,e,id,pose,now)
   if not okp then
    e.ph=e.ph or {hands={},shown={}}
    if not e.ph.failed then
     e.ph.failed=true
     d.log('OTHER PLAYER '..tostring(id)..' | hand poses off for this player after an error; their own hands are shown | '..tostring(whyp))
    end
    pcall(M.poses.other_hide,e)
   end
  end
  -- V314: a wrist is only used in the frame the arm gave it (see other_place)
  if e.wrist then for _,w in pairs(e.wrist) do w.fresh=false end end
  e.arms:frame(root,facing)
  if e.ph and not e.ph.failed then pcall(M.poses.other_place,e) end
  local after_arms=os.clock()
  oc.arms=(oc.arms or 0)+(after_arms-started)
  -- V200: a flashlight in their hand shines the way their controller points.
  -- The game aims it for its own hand pose; on the VR copy that pointed it at
  -- the ground. Off: data.other_arms.aim_lights=false
  if data.other_arms.aim_lights~=false then
   for _,m in pairs(e.moved) do
    if m.light and valid(m.c) then
     local part=pose[m.hand]
     if part and part.r then
      pcall(function() m.c:K2_SetWorldRotation(u.rotator(part.r.Pitch,part.r.Yaw,part.r.Roll),false,V.origin_setters:hit_result(),false) end)
      if not e.light_logged then
       e.light_logged=true
       d.log('OTHER PLAYER '..e.id..' | the light in their hand now shines where their controller points | '..tostring(V.component_reads:name(m.c)))
      end
     end
    end
   end
  end
  -- V210: a gun in their hand points where their controller points. The game
  -- holds it for its own hand pose; on the VR copy that left the barrel off
  -- the controller's line. With a muzzle socket the gun is turned so the muzzle
  -- looks exactly along the controller (and stands upright with it); without
  -- one it gets the flashlight's tilt. Then data.other_arms.gun_pitch (0) is
  -- added. Once per (re)attach: it then moves with their hand.
  if data.other_arms.aim_guns~=false then
   local extra=tonumber(data.other_arms.gun_pitch) or 0
   for _,m in pairs(e.moved) do
    if m.in_hand and not m.light and m.gun~=false and m.aimed~=extra and valid(m.c) and pose[m.hand] and pose[m.hand].r then
     pcall(function()
      if m.gun==nil then
       local path=''
       pcall(function() local a=m.c.SkeletalMeshAsset or m.c.SkinnedAsset or m.c.StaticMesh;path=a and a:get_full_name() or '' end)
       local ranged=string.find(path,'/Weapons/Ranged/',1,true)~=nil
       local socket=nil
       if ranged then pcall(function() socket=V.barrel_bridge.findMuzzleSocket(m.c) end) end
       m.gun=ranged and (socket or true) or false
       if not m.gun then return end
      end
      local hit=V.origin_setters:hit_result()
      if m.rel0==nil then local r=m.c.RelativeRotation;m.rel0={Pitch=r.Pitch,Yaw=r.Yaw,Roll=r.Roll}
      else m.c:K2_SetRelativeRotation(u.rotator(m.rel0.Pitch,m.rel0.Yaw,m.rel0.Roll),false,hit,false) end
      m.aimed=extra
      local pr=pose[m.hand].r
      local cq=arms_lib.quat_from_rotator(pr.Pitch,pr.Yaw,pr.Roll)
      local now_r=m.c:K2_GetComponentRotation()
      local q=arms_lib.quat_from_rotator(now_r.Pitch,now_r.Yaw,now_r.Roll)
      local off=-1
      local tilt=extra
      if type(m.gun)=='string' then
       local sr=m.c:GetSocketRotation(fname(m.gun))
       local sq=arms_lib.quat_from_rotator(sr.Pitch,sr.Yaw,sr.Roll)
       local ax,ay,az=arms_lib.rotate(sq,1,0,0);local bx,by,bz=arms_lib.rotate(cq,1,0,0)
       off=math.deg(math.acos(math.max(-1,math.min(1,ax*bx+ay*by+az*bz))))
       q=arms_lib.multiply(arms_lib.multiply(cq,arms_lib.inverse(sq)),q)
      else
       -- V213: every gun model's barrel is its own X (the body's gun sockets all turn X along the hand)
       local ax,ay,az=arms_lib.rotate(q,1,0,0);local bx,by,bz=arms_lib.rotate(cq,1,0,0)
       off=math.deg(math.acos(math.max(-1,math.min(1,ax*bx+ay*by+az*bz))))
       q=arms_lib.multiply(arms_lib.arc(ax,ay,az,bx,by,bz),q)
      end
      if tilt~=0 then
       local rx,ry,rz=arms_lib.rotate(cq,0,1,0)
       local half=math.rad(tilt*other.PITCH_SIGN)/2;local sn=math.sin(half)
       q=arms_lib.multiply({X=rx*sn,Y=ry*sn,Z=rz*sn,W=math.cos(half)},q)
      end
      local r=u.rotatorFromQuat(q.X,q.Y,q.Z,q.W)
      m.c:K2_SetWorldRotation(u.rotator(r.Pitch,r.Yaw,r.Roll),false,hit,false)
      e.gun_aims=(e.gun_aims or 0)+1
      if e.gun_aims<=6 then d.log(string.format('OTHER PLAYER %s | their gun now points where their controller points | %s | by=%s | was_off_by_deg=%.0f | extra_tilt=%.0f',
       e.id,tostring(V.component_reads:name(m.c)),type(m.gun)=='string' and ('muzzle socket '..m.gun) or 'its own length (no muzzle socket)',off,extra)) end
     end)
    end
   end
  end
  -- V213: their flashlight points exactly where their controller points.
  -- From the game's files (FModel): the flashlight model's length is its own X
  -- axis, and the body's `r_flashlight` hand socket holds it lens-down out of
  -- the bottom of the fist (about 85 degrees off the hand's length), which is
  -- why it faced the floor on the VR copy. The model is turned so its X looks
  -- along the controller. Only models named ...flashlight... (V206 tilted
  -- everything in a hand that had a light - and the lantern's glow is always
  -- on the right hand, so spears and tools were tilted 45 degrees too).
  -- data.other_arms.light_pitch adds a tilt on top (0).
  local ang=tonumber(data.other_arms.light_pitch) or 0
  if data.other_arms.aim_lights~=false then
   for _,m in pairs(e.moved) do
    if not m.light and m.in_hand and not m.gun and m.torch~=false and m.pitched~=ang and valid(m.c) and pose[m.hand] and pose[m.hand].r then
     pcall(function()
      if m.torch==nil then
       local path=''
       pcall(function() local a=m.c.StaticMesh or m.c.SkeletalMeshAsset or m.c.SkinnedAsset;path=a and a:get_full_name() or '' end)
       m.torch=string.find(string.lower(path),'flashlight',1,true)~=nil
       if not m.torch then return end
      end
      local hit=V.origin_setters:hit_result()
      if m.rel0==nil then local r=m.c.RelativeRotation;m.rel0={Pitch=r.Pitch,Yaw=r.Yaw,Roll=r.Roll}
      else m.c:K2_SetRelativeRotation(u.rotator(m.rel0.Pitch,m.rel0.Yaw,m.rel0.Roll),false,hit,false) end
      m.pitched=ang
      local pr=pose[m.hand].r
      local cq=arms_lib.quat_from_rotator(pr.Pitch,pr.Yaw,pr.Roll)
      local now_r=m.c:K2_GetComponentRotation()
      local q=arms_lib.quat_from_rotator(now_r.Pitch,now_r.Yaw,now_r.Roll)
      local ax,ay,az=arms_lib.rotate(q,1,0,0);local bx,by,bz=arms_lib.rotate(cq,1,0,0)
      local off=math.deg(math.acos(math.max(-1,math.min(1,ax*bx+ay*by+az*bz))))
      q=arms_lib.multiply(arms_lib.arc(ax,ay,az,bx,by,bz),q)
      if ang~=0 then
       local rx,ry,rz=arms_lib.rotate(cq,0,1,0)
       local half=math.rad(ang*other.PITCH_SIGN)/2;local sn=math.sin(half)
       q=arms_lib.multiply({X=rx*sn,Y=ry*sn,Z=rz*sn,W=math.cos(half)},q)
      end
      local r=u.rotatorFromQuat(q.X,q.Y,q.Z,q.W)
      m.c:K2_SetWorldRotation(u.rotator(r.Pitch,r.Yaw,r.Roll),false,hit,false)
      e.light_tilts=(e.light_tilts or 0)+1
      if e.light_tilts<=4 then d.log(string.format('OTHER PLAYER %s | their flashlight now points where their controller points | %s | was_off_by_deg=%.0f | extra_tilt=%.0f',e.id,tostring(V.component_reads:name(m.c)),off,ang)) end
     end)
    end
   end
  end
  if V.callback_cost then V.callback_cost:add('other_arms',os.clock()-started) end
  oc.aim=(oc.aim or 0)+(os.clock()-after_arms)
  return e.arms:active() and not e.arms.faulted
 end
 function other.drop(id,why)
  local e=other.peers[id]
  if not e then return end
  other.peers[id]=nil
  if e.ph then pcall(M.poses.other_drop,e) end -- V308: the hands with fingers made for them
  other_put_back(e,why or 'left')
  pcall(e.arms.shutdown,e.arms)
 end
 function other.drop_all(why) for id in pairs(other.peers) do other.drop(id,why) end end
 -- a level change: forget everything without touching it
 function other.forget() for _,e in pairs(other.peers) do pcall(e.arms.forget,e.arms) end;other.peers={} end
 shared.afvrOtherArms=other
 -- A component UEVR keeps on the headset; made the first time it is needed.
 local head_anchor,head_identity,head_retry,head_ready,head_reported=nil,nil,0,0,false
 local function ensure_head_anchor()
  if not valid(head_anchor) then
   if os.clock()<head_retry then return nil end
   head_retry=os.clock()+2
   local ok,anchor,why=pcall(V.v89_create_head_anchor)
   if not ok or not valid(anchor) then
    if not head_reported then head_reported=true;d.log('BODY FACING: no head anchor ('..tostring(ok and why or anchor)..'); the body turns with the character as before') end
    return nil
   end
   head_anchor=anchor;head_identity=identity(anchor);head_ready=os.clock()+0.25 -- UEVR places it on its next frame
   d.log('BODY FACING: head anchor created')
   return nil
  end
  if os.clock()<head_ready then return nil end
  return head_anchor
 end
 -- Hoods and helmets worn on the head (V91); see libs/abiotic_body_helmet.lua.
 local helmet=helmet_lib.new({log=d.log,valid=valid,key=d.key,settings=data.body,
  identity=identity,materials_key=materials_key,copy_materials=copy_materials,
  anchor=ensure_head_anchor,
  create=function(source,anchor)
   local twin=u.createPoseableMeshFromSkeletalMesh(source,{manualAttachment=true,useDefaultPose=true,tag='AbioticVR_V91_BodyHelmet'})
   if not valid(twin) then return nil end
   pcall(V.v89_mark_local_only,twin)
   twin:SetHiddenInGame(true,false) -- shown once only the head part is left
   twin:K2_AttachTo(anchor,none,0,false)
   pcall(function() twin:SetCastShadow(false) end)
   -- The mesh's own bounds are the whole body above this point; widen them so
   -- the head part is never culled when looking down.
   pcall(function() twin:SetBoundsScale(4.0) end)
   return twin
  end,
  destroy=function(twin) u.detachAndDestroyComponent(twin,true,true) end,
  show=function(twin) twin:SetHiddenInGame(false,false) end,
  bone_names=function(c)
   local out={}
   for i=0,c:GetNumBones()-1 do out[#out+1]=c:GetBoneName(i):to_string():lower() end
   return out
  end,
  head_bone=function(names) local i=body_lib.pick_bones(names,1);return i and names[i] or nil end,
  shoulders=function(names)
   local _,list=body_lib.pick_bones(names,1)
   local right_name,left_name=nil,nil
   for _,i in ipairs(list or {}) do
    local chain=arms_lib.chain(names,i)
    if chain and chain.side>0 then right_name=chain.arm1 elseif chain then left_name=chain.arm1 end
   end
   return right_name,left_name
  end,
  bone_component=function(twin,name) return plain(twin:GetBoneTransformByName(fname(name),1)) end,
  set_bone_scale=function(twin,name,size) twin:SetBoneScaleByName(fname(name),u.vector(size,size,size),1) end,
  place=function(twin,x,y,z,yaw) V.origin_setters:relative(twin,{X=x,Y=y,Z=z},{Pitch=0,Yaw=yaw,Roll=0},one) end})
 local body=body_lib.new({log=d.log,valid=valid,key=d.key,property=d.property,settings=data.body,arms=arms,helmet=helmet,
  -- V299: the watch-height slider shows the height of the outfit now worn
  outfit_changed=function(_,lift) pcall(d.config.setValue,'afvr_v92_watch_lift',lift,true) end,
  pawn=function() return S.local_pawn end,ready=function() return shared.isHeldWorldCurrent() end,
  name=function(c) return V.component_reads:name(c) end,
  asset=function(c) return V.component_reads:asset_name(c) end,
  class=function(c) return c:get_class():get_fname():to_string() end,
  parent=function(c) local p=d.property(c,'AttachParent');return valid(p) and V.component_reads:name(p) or nil end,
  actor_yaw=function(pawn) local ok,r=pcall(function() return pawn:K2_GetActorRotation() end);return ok and r and tonumber(r.Yaw) or nil end,
  -- Where the headset is looking.
  head_rotation=function()
   local anchor=ensure_head_anchor()
   if not anchor then return nil end
   local r=anchor:K2_GetComponentRotation()
   return tonumber(r.Yaw),tonumber(r.Pitch)
  end,
  bones=function(c)
   if not c.GetNumBones or not c.GetBoneName then return nil end
   local out={}
   for i=0,c:GetNumBones()-1 do local name=c:GetBoneName(i);out[#out+1]={name=name,text=name:to_string():lower()} end
   return out
  end,
  call=function(c,fn,...) return c[fn](c,...) end,
  no_hood=function(asset) return M.no_hood(data.body.no_hood,asset) end,
  materials=function(c)
   if not c.GetNumMaterials or not c.GetMaterial then return nil end
   local names={}
   for i=0,math.min(c:GetNumMaterials(),8)-1 do
    local m=c:GetMaterial(i)
    names[#names+1]=i..':'..(valid(m) and m:get_fname():to_string() or '-')
   end
   return table.concat(names,',')
  end,
  -- The core skips its body hiding for exactly these component names.
  set_keep=function(names) S.v86_body_keep=names end,
  -- Extra watch offset (cm along the way the watch face points), in the left
  -- hand's space; nil removes it. The saved watch position is not changed.
  set_watch_lift=function(lift)
   local mount=S.watch_visual_mount and S.watch_visual_mount.transform
   local normal=S.v92_watch_face_normal
   if not lift or not mount or not normal then S.v92_watch_extra=nil;return end
   local length=math.sqrt(normal.X^2+normal.Y^2+normal.Z^2)
   if length<1e-4 then S.v92_watch_extra=nil;return end
   local q=arms_lib.quat_from_rotator(mount.rotation.Pitch,mount.rotation.Yaw,mount.rotation.Roll)
   local x,y,z=arms_lib.rotate(q,normal.X/length,normal.Y/length,normal.Z/length)
   S.v92_watch_extra={X=x*lift,Y=y*lift,Z=z*lift}
  end,
  set_relative=function(c,x,y,z,pitch,yaw,roll)
   c:K2_SetRelativeLocationAndRotation(u.vector(x,y,z),u.rotator(pitch,yaw,roll),false,V.origin_setters:hit_result(),false)
  end})
 -- ---- V96: read-only checks ------------------------------------------------
 local v96={drawn_elapsed=0,scope_logs=0,scope_weapons={},scope_weapon_logs=0,stick_logs=0}
 local drawn=drawn_lib.new({log=d.log,
  drawn=function(c) return c:WasRecentlyRendered(0.25)==true end,
  describe=function(c)
   local function flag(name) local v=d.property(c,name);if v==nil then return '?' end;return v==true and '1' or '0' end
   return string.format('visible=%s hidden_in_game=%s main_pass=%s owner_no_see=%s | bounds_scale=%s',
    flag('bVisible'),flag('bHiddenInGame'),flag('bRenderInMainPass'),flag('bOwnerNoSee'),tostring(d.property(c,'BoundsScale')))
  end})
 -- A few times a second: were the shown body parts drawn when they must be in view?
 local function drawn_sample()
  if not body.on or S.pc_overlay_active==true or S.transition_active==true or not shared.isHeldWorldCurrent() then return end
  local anchor=ensure_head_anchor()
  if not anchor then return end
  local l,f,r=anchor:K2_GetComponentLocation(),anchor:GetForwardVector(),anchor:K2_GetComponentRotation()
  local head,forward={X=l.X,Y=l.Y,Z=l.Z},{X=f.X,Y=f.Y,Z=f.Z}
  local sleeves=false
  for _,hand in ipairs({right,left}) do
   local c=S.raw_tracking_components[hand]
   if valid(c) then
    local w=c:GetBoneTransformByName(fname(hand==right and 'r_hand' or 'l_hand'),0).Translation
    if drawn_lib.in_view(head,forward,w) then sleeves=true end
   end
  end
  local items={}
  for prop,t in pairs(arms.twins or {}) do
   if t.shown and valid(t.component) then items[#items+1]={name=prop..'(sleeves)',component=t.component,kind='sleeve'} end
  end
  for _,e in pairs(body.saved or {}) do
   if e.shown and valid(e.component) then items[#items+1]={name=tostring(e.prop),component=e.component,kind='body'} end
  end
  drawn:sample({pitch=tonumber(r.Pitch) or 0,sleeves=sleeves},items)
 end
 -- A property that may not exist on this object: nil instead of an error.
 local function peek(o,name)
  local ok,v=pcall(function() return o[name] end)
  if ok then return v end
  return nil
 end
 local SCOPE_PLANES={'ScopePlane','ScopePlane_L','ScopePlane_R','ScopePlane_Top','ScopePlane_Bot'}
 -- ---- V94 ------------------------------------------------------------------
 data.pc=type(data.pc)=='table' and data.pc or {}
 data.pointer=type(data.pointer)=='table' and data.pointer or {}
 if data.pointer.steady==nil then data.pointer.steady=true end
 data.pointer.smooth=math.max(0,math.min(1,tonumber(data.pointer.smooth) or 0.5))
 local v104={} -- V342: the in-game PC as a giant monitor (filled further down)
 local v94={poses={},boxes=nil,boxes_at=-100,target=nil,target_at=-100,target_logs=0,pc_open=false,
  watch_elapsed=0,probes=0,probe_due=nil,trigger_down=false,ui={}}
 -- V95: which space the core reads the hidden gun's muzzle socket in.
 -- 2 = relative to the gun (correct), 1 = relative to the character (as before).
 data.weapon=type(data.weapon)=='table' and data.weapon or {}
 if data.weapon.exact_hidden_gun==nil then data.weapon.exact_hidden_gun=true end
 S.v95_socket_space=data.weapon.exact_hidden_gun and 2 or 1
 -- Menu / PC pointer: smoothing and steady click live in libs/mouse (the one
 -- pointer every menu shares); this only hands it the two settings.
 local function apply_pointer_filter()
  if d.mouse and d.mouse.setFilter then pcall(d.mouse.setFilter,data.pointer.steady~=false,data.pointer.smooth) end
 end
 apply_pointer_filter()
 shared.afvr_own_dot=data.pointer.own_dot~=false -- V226
 local function widgets_of(class_name)
  local ok,list=pcall(u.find_all_instances,class_name,false)
  return ok and type(list)=='table' and list or {}
 end
 -- Which text field, if any, has the keyboard right now. Only asked at the
 -- moment tracking is lost.
 local function text_focus()
  for _,class_name in ipairs({'Class /Script/UMG.EditableTextBox','Class /Script/UMG.EditableText',
   'Class /Script/UMG.MultiLineEditableTextBox','Class /Script/UMG.MultiLineEditableText'}) do
   local n=0
   for _,w in pairs(widgets_of(class_name)) do
    n=n+1;if n>400 then break end
    if valid(w) then
     local ok,focus=pcall(function() return w:HasKeyboardFocus()==true or w:HasFocusedDescendants()==true end)
     if ok and focus==true then v94.kb_seen={w=w,at=os.clock()};return identity(w) or class_name end -- V337: the keyboard takes it from here
    end
   end
  end
  return nil
 end
 -- V311: the text chat box must not hold the keyboard. On the second PC the chat box had the
 -- keyboard 17 s after spawning ("our character could not move at the start"): while it has it
 -- the game takes no movement, and the headset software may bring up its own keyboard, which
 -- takes the controllers away. Twice a second the chat box (found once, then only asked) is
 -- checked; if it has the keyboard, the keyboard goes back to the game - what the game itself
 -- does when a menu closes.
 v94.chat={scan_at=0,boxes={},n=0,found=0}
 -- V312: second PC, V311 log: three more freezes with the chat box holding the keyboard and
 -- not one caught - only the first four boxes by name were kept, and those were the game's
 -- patterns for the box, not the one on screen. Now every chat input line that is really in
 -- use is kept (looked for again every 10 s) and asked ten times a second. (What gave the
 -- chat box the keyboard there was the A button bound to "open chat" in the game's own
 -- settings; the players removed that binding. This stays as a safety net.)
 function v94.chat_guard(now)
  local chat=v94.chat
  if data.chat_guard==false then return end
  if v94.kb_shown==true then return end -- V337: the keyboard is up: the chat line may be typed in
  if now>=chat.scan_at then
   chat.scan_at=now+10
   local boxes,n={},0
   for _,w in pairs(widgets_of('Class /Script/UMG.EditableTextBox')) do
    n=n+1;if n>600 or #boxes>=24 then break end
    if valid(w) then
     local name=identity(w)
     if name and name:find('TextChatBox',1,true) and name:find('/Engine/Transient',1,true) then boxes[#boxes+1]=w end
    end
   end
   chat.boxes=boxes
   if #boxes~=chat.found then
    chat.found=#boxes
    d.log('CHAT BOX guard | chat input lines in use='..#boxes..' | looked at '..n..' text boxes')
   end
  end
  for _,box in ipairs(chat.boxes) do
   if valid(box) then
    local ok,focus=pcall(function() return box:HasKeyboardFocus()==true or box:HasFocusedDescendants()==true end)
    if ok and focus==true then
     local done=false
     if WidgetBlueprintLibrary then done=pcall(function() WidgetBlueprintLibrary:SetFocusToGameViewport() end) end
     chat.n=chat.n+1
     if chat.n<=12 then d.log(string.format('CHAT BOX had the keyboard; handed back to the game | time=%d | ok=%s | menu_pointer=%s',chat.n,tostring(done),tostring(S.vr_pointer_mode or 'inactive'))) end
    end
   end
  end
 end
 local watch=watch_lib.new({log=d.log,
  poses=function()
   if not v94.pose_vec then v94.pose_vec=UEVR_Vector3f.new();v94.pose_quat=UEVR_Quaternionf.new() end
   local p,q,out=v94.pose_vec,v94.pose_quat,v94.poses
   vr.get_pose(AFVR_HANDS.left_index(),p,q)
   out[1],out[2],out[3],out[4],out[5],out[6],out[7]=p.x,p.y,p.z,q.x,q.y,q.z,q.w
   vr.get_pose(AFVR_HANDS.right_index(),p,q)
   out[8],out[9],out[10],out[11],out[12],out[13],out[14]=p.x,p.y,p.z,q.x,q.y,q.z,q.w
   return out
  end,
  pointer_active=function() return S.vr_pointer_active==true or S.pc_overlay_active==true end,
  -- UEVR's own verdict. Unknown (nil) until it has used the controllers once
  -- in this session, so the main menu and loading do not count as a loss.
  using=function()
   if vr.is_hmd_active()~=true then return nil end
   local using=vr.is_using_controllers()
   if using==true then v94.used_once=true end
   if not v94.used_once then return nil end
   return using
  end,
  text_focus=text_focus,
  release_focus=function()
   if not WidgetBlueprintLibrary then error('WidgetBlueprintLibrary unavailable') end
   WidgetBlueprintLibrary:SetFocusToGameViewport()
  end,
  context=function()
   local using,hmd,drawing='?','?','?'
   pcall(function() using=tostring(vr.is_using_controllers()) end)
   pcall(function() hmd=tostring(vr.is_hmd_active()) end)
   pcall(function() drawing=tostring(uevr.params.functions.is_drawing_ui()) end)
   return string.format('menu_pointer=%s | pc_open=%s | held=%s | uevr_using_controllers=%s | hmd_active=%s | uevr_menu_open=%s',
    tostring(S.vr_pointer_mode or 'inactive'),tostring(S.pc_overlay_active==true),tostring(S.held_category or 'none'),using,hmd,drawing)
  end})
 -- V307: do the buttons reach the GAME, and has the game locked its controls?
 -- (libs/abiotic_input_reach.lua). Each key has a structure of its own: the shared one
 -- belongs to the menu pointer's click and must never be renamed.
 local reach=reach_lib.new({log=d.log,
  pads=function() return shared.afvr_final_pad end,
  ask=function(key)
   local pc=uevr.api:get_player_controller(0)
   if not valid(pc) then return nil end
   local keys=v94.keys
   if not keys then keys={};v94.keys=keys end
   local k=keys[key]
   if not k then
    k=u.get_struct_object('ScriptStruct /Script/InputCore.Key',false)
    k.KeyName=u.fname_from_string(key)
    keys[key]=k
   end
   return pc:IsInputKeyDown(k)==true
  end,
  blocked=function()
   if S.vr_pointer_active==true or S.pc_overlay_active==true or S.respawn_window_active==true or S.transition_active==true
    or shared.afvr_menu_open==true or not valid(S.local_pawn) then return true end
   local ok,on=pcall(uevr.params.functions.is_drawing_ui)
   return ok and on==true
  end,
  -- asked just before the game is questioned: the game's own wheel (hotbar, emotes) is
  -- open. A wheel is meant to have the buttons, so nothing is asked and nothing is touched.
  busy=function()
   local w=v94.wheel
   return w~=nil and w.wheel_open~=nil and w.wheel_open()==true
  end,
  fix=function()
   if data.input_fix==false then error('switched off in the menu (Controller tracking)') end
   if not WidgetBlueprintLibrary then error('WidgetBlueprintLibrary unavailable') end
   WidgetBlueprintLibrary:SetFocusToGameViewport()
  end,
  lock=function(name)
   local pawn=S.local_pawn
   if not valid(pawn) then return nil end
   return pawn[name]==true
  end,
  context=function() return string.format('held=%s | menu_pointer=%s',tostring(S.held_category or 'none'),tostring(S.vr_pointer_mode or 'inactive')) end})
 -- RIGHT stick at a PC: scroll what the pointer is over, resize the screen.
 -- V96: is this widget, and everything it sits inside, switched on? A list
 -- in a PC program that is not open keeps "visible" on itself.
 function v94.shown_in_tree(w)
  local steps=0
  while valid(w) and steps<48 do
   steps=steps+1
   local ok,vis=pcall(function() return w:IsVisible() end)
   if ok and vis==false then return false end
   local parent=nil
   pcall(function() parent=w:GetParent() end)
   if not valid(parent) then
    -- Top of this widget's own tree: go on with the widget that owns the tree.
    pcall(function()
     local tree=w:get_outer()
     local owner=tree and tree:get_outer()
     if valid(owner) and owner~=w and owner.IsVisible~=nil then parent=owner end
    end)
   end
   w=parent
  end
  return true
 end
 local function scroll(delta)
  local now=os.clock()
  if not v94.boxes or now-v94.boxes_at>3 then
   v94.boxes,v94.lists,v94.boxes_at,v94.target={}, {},now,nil
   local n=0
   for _,b in pairs(widgets_of('Class /Script/UMG.ScrollBox')) do
    n=n+1;if n>600 then break end
    if valid(b) then v94.boxes[#v94.boxes+1]=b end
   end
   n=0
   for _,b in pairs(widgets_of('Class /Script/UMG.ListViewBase')) do
    n=n+1;if n>300 then break end
    if valid(b) then v94.lists[#v94.lists+1]=b end
   end
  end
  if not valid(v94.target) or now-v94.target_at>0.25 then
   v94.target,v94.target_list,v94.target_at=nil,false,now
   local hovered,able=0,0
   for _,b in ipairs(v94.boxes) do
    if valid(b) then
     local ok,over=pcall(function() return b:IsHovered()==true and b:IsVisible()==true end)
     if ok and over then
      hovered=hovered+1
      local ok2,room=pcall(function() return tonumber(b:GetScrollOffsetOfEnd()) end)
      if ok2 and room and room>0.5 then able=able+1;if not v94.target then v94.target=b end end
     end
    end
   end
   local lists=0
   if not v94.target then
    for _,b in ipairs(v94.lists) do
     if valid(b) then
      local ok,over=pcall(function() return b:IsHovered()==true and b:IsVisible()==true end)
      if ok and over then lists=lists+1;if not v94.target then v94.target=b;v94.target_list=true end end
     end
    end
   end
   -- V96: nothing under the pointer scrolls (or the game does not report what
   -- the pointer is over). Take the PC's longest list that is really shown.
   local how=v94.target and 'under the pointer' or 'none'
   if not v94.target then
    local best,most=nil,0.5
    for _,b in ipairs(v94.boxes) do
     if valid(b) then
      local ok,room=pcall(function()
       if not tostring(b:get_full_name()):find('OperatingSystem',1,true) then return nil end
       return tonumber(b:GetScrollOffsetOfEnd())
      end)
      if ok and room and room>most and v94.shown_in_tree(b) then best,most=b,room end
     end
    end
    if best then v94.target=best;how='longest list on the PC (nothing under the pointer scrolls)' end
   end
   -- Logged only when the choice changes (and not for ever): this is what
   -- shows whether the game's lists are found at all.
   local chosen=tostring(v94.target and identity(v94.target) or 'none')
   if chosen~=v94.target_name and v94.target_logs<16 then
    v94.target_logs=v94.target_logs+1;v94.target_name=chosen
    d.log(string.format('PC SCROLL target | scroll_boxes=%d | under_pointer=%d | can_scroll=%d | lists=%d | lists_under_pointer=%d | chosen_by=%s | chosen=%s',
     #v94.boxes,hovered,able,#v94.lists,lists,how,chosen))
   end
  end
  local b=v94.target
  if not valid(b) then return false end
  if v94.target_list then
   -- A list view scrolls in rows, not pixels.
   local at=tonumber(b:GetScrollOffset()) or 0
   local to=math.max(0,at+delta/60)
   if math.abs(to-at)<0.001 then return false end
   b:SetScrollOffset(to);return true
  end
  local at,room=tonumber(b:GetScrollOffset()) or 0,tonumber(b:GetScrollOffsetOfEnd()) or 0
  local to=math.max(0,math.min(room,at+delta))
  if math.abs(to-at)<0.01 then return false end
  b:SetScrollOffset(to);return true
 end
 local function ui_size_text(v) return string.format('%.6f',v) end
 local pc=pc_lib.new({settings=data.pc,log=d.log,save=function() save();pcall(d.config.setValue,'afvr_v94_pc_zoom',data.pc.zoom,true) end,
  scroll=scroll,
  begin=function()
   -- V342: on the giant monitor the PC is not on UEVR's flat picture; its size is the monitor's
   if v104.world_pc and v104.world_pc() then v94.ui.world=true;v94.ui.base=nil;v94.boxes=nil;v94.target=nil;return end
   v94.ui.world=nil
   local current=tonumber(mod_value('UI_Size'))
   if not current or current<=0 then error('UEVR UI size could not be read') end
   v94.ui.base=current;v94.ui.zoomed=nil
   data.pc.ui={base=current,open=true,zoomed=data.pc.ui and data.pc.ui.zoomed or nil};save()
   v94.boxes=nil;v94.target=nil
  end,
  set_zoom=function(z)
   if v94.ui.world then return v104.set_zoom(z) end -- V342
   local base=v94.ui.base
   if not base then error('no PC session') end
   -- V340: on the tablet the PC's size is the tablet's (both triggers); the zoom would fight it
   if v94.pc_on_tablet and v94.pc_on_tablet() then return (v94.ui.zoomed or base)/base end
   local target=pc_lib.zoomed_size(base,z,10)
   -- V103: a menu brought nearer is smaller by the same factor.
   local shown=math.max(0.5,target*((v94.ui_scale and v94.ui_scale()) or 1))
   vr.set_mod_value('UI_Size',ui_size_text(shown))
   if v94.ui_shown then v94.ui_shown(shown) end
   v94.ui.zoomed=target
   return target/base
  end,
  finish=function()
   if v94.ui.world then v94.ui.world=nil;v94.boxes=nil;v94.target=nil;return end -- V342
   local base=v94.ui.base
   v94.boxes=nil;v94.target=nil
   if not base then return end
   vr.set_mod_value('UI_Size',ui_size_text(base))
   data.pc.ui={base=base,open=false,zoomed=v94.ui.zoomed};save()
   v94.ui.base=nil
  end})
 v94.pc=pc
 -- The game was closed, or UEVR saved its settings, while a PC was open: the
 -- player's own UI size is put back before anything else uses it.
 do
  local back=pc_lib.leftover(mod_value('UI_Size'),data.pc.ui)
  if back then
   local ok=pcall(vr.set_mod_value,'UI_Size',ui_size_text(back))
   d.log('PC CONTROLS: UI size was left enlarged by an earlier session; put back to '..ui_size_text(back)..' | ok='..tostring(ok))
  end
  if type(data.pc.ui)=='table' and data.pc.ui.open==true then data.pc.ui.open=false;save() end
 end
 -- ---- V97 ------------------------------------------------------------------
 -- The world stays still at a PC: UEVR's aim is paused while one is open.
 local pc_view=view_lib.new({settings=data.pc,log=d.log,save=save,
  get=function() return vr.get_aim_method() end,
  set=function(method) vr.set_aim_method(method) end,
  release=function() support:release('PC opened');steady_end('PC opened') end,
  repairs=function() return tonumber(S.pc_view_rotation_lock_repairs) or 0 end})
 do
  local ok,method=pcall(vr.get_aim_method)
  local back=ok and view_lib.leftover(method,data.pc.aim) or nil
  if back then
   local set_ok=pcall(vr.set_aim_method,back)
   d.log('PC VIEW: UEVR aim was left switched off by an earlier session; aim method put back to '..tostring(back)..' | ok='..tostring(set_ok))
  end
  if type(data.pc.aim)=='table' and data.pc.aim.open==true then data.pc.aim.open=false;save() end
 end
 -- V98: the same for the main menu (its own memory, so the two never mix).
 data.menu_view=type(data.menu_view)=='table' and data.menu_view or {}
 local menu_view=view_lib.new({assume=2,settings=data.menu_view,log=function(m) d.log((m:gsub('PC VIEW','MENU VIEW'):gsub('the PC is open','the main menu is open'))) end,save=save,
  get=function() return vr.get_aim_method() end,set=function(method) vr.set_aim_method(method) end})
 do
  local ok,method=pcall(vr.get_aim_method)
  local back=ok and view_lib.leftover(method,data.menu_view.aim) or nil
  if back then pcall(vr.set_aim_method,back);d.log('MENU VIEW: UEVR aim was left switched off by an earlier session; aim method put back to '..tostring(back)) end
  if type(data.menu_view.aim)=='table' and data.menu_view.aim.open==true then data.menu_view.aim.open=false;save() end
 end
 -- Laser weapons: the beam is drawn from the barrel you see.
 local v97={laser={asset=nil,at=-10,weapon=nil,effects={}},beam_material=nil}
 -- V264: the beam part of a held laser weapon, looked at once more late in the frame
 -- (after the game has ticked, before the picture is put together). The fix below runs
 -- after the frame is already drawn, so anything the game moved during its tick showed
 -- for one frame - with the game moving it ten times a second that was a visible jump.
 -- One property read a frame, only while a laser weapon is held and its beam is on our
 -- holder. Off: _G.AbioticFactorVR_V38.afvr_laser_late=false
 function v97.late()
  local z=v97.fix
  local w=z and z.late_w
  if not w or z.settled~=w.key or not z.saved or z.anchor_key==nil then return end
  if not valid(w.emitter) or not valid(z.anchor) then steady.late_laser=nil;z.late_w=nil;return end
  local parent=d.property(w.emitter,'AttachParent')
  if valid(parent) and d.key(parent)==z.anchor_key then return end
  w.emitter:K2_AttachTo(z.anchor,none,0,false)
  u.set_component_relative_transform(w.emitter,{X=0,Y=0,Z=0},z.saved.rotation,z.saved.scale)
  z.moves=z.moves+1;z.held_moves=(z.held_moves or 0)+1;z.held_late=(z.held_late or 0)+1
  if (z.late_logs or 0)<6 then
   z.late_logs=(z.late_logs or 0)+1
   d.log('LASER FIX late | the game moved the beam part during its tick (onto '..tostring(valid(parent) and V.component_reads:name(parent) or 'nothing')..'); put back on the barrel before the picture was drawn | times='..tostring(z.held_late))
  end
 end
 -- The game's laser colours in the order its laser part lists them, with
 -- plain values in case the game's own cannot be read.
 local LASER_COLOURS={'White','Blue','Red','Green','Orange','Purple','Yellow','Black','Cyan','Lime','Pink','Brown','Glitch','Lode'}
 local LASER_RGB={White={R=1,G=1,B=1},Blue={R=0.1,G=0.35,B=1},Red={R=1,G=0.08,B=0.06},Green={R=0.1,G=1,B=0.15},Orange={R=1,G=0.45,B=0.05},
  Purple={R=0.6,G=0.15,B=1},Yellow={R=1,G=0.9,B=0.1},Black={R=0.15,G=0.15,B=0.15},Cyan={R=0.1,G=0.9,B=1},Lime={R=0.6,G=1,B=0.1},
  Pink={R=1,G=0.3,B=0.7},Brown={R=0.5,G=0.3,B=0.1},Glitch={R=0.8,G=0.2,B=1},Lode={R=1,G=0.6,B=0.2}}
 local beam=beam_lib.new({settings=data.weapon,log=d.log,valid=valid,identity=identity,
  weapon=function()
   if S.held_category~='ranged' or S.transition_active==true or not shared.isHeldWorldCurrent() then return nil end
   local cache,now=v97.laser,os.clock()
   if cache.asset~=S.held_asset or now-cache.at>1.0 or (cache.weapon and not valid(cache.weapon.actor)) then
    cache.asset=S.held_asset;cache.at=now;cache.weapon=nil
    local actor=valid(S.local_pawn) and d.property(S.local_pawn,'ItemInHand_BP') or nil
    if valid(actor) then
     local emitter,finish=peek(actor,'Niagara_LaserEmitterBeam'),peek(actor,'LaserEndLocation')
     if valid(emitter) and valid(finish) then
      -- V261: only once the gun you SEE is this weapon. The game hands over the new weapon a
      -- moment before the mod has swapped the visible gun; in that moment the beam part was
      -- fastened to the OLD visible gun and destroyed with it (2026-11-22 log: laser pistol
      -- drawn after the magnum; no beam afterwards). Sure signs: the beam part hangs on the
      -- game gun the mod now shows (or already on our holder); otherwise wait a second.
      local id=identity(actor)
      if cache.actor_id~=id then cache.actor_id=id;cache.actor_at=now end
      local parent=d.property(emitter,'AttachParent')
      local pid=valid(parent) and identity(parent) or nil
      local synced=pid~=nil and ((v97.fix~=nil and v97.fix.anchor_id~=nil and pid==v97.fix.anchor_id)
       or (valid(S.held_component) and pid==identity(S.held_component)))
      if not synced then synced=now-(cache.actor_at or now)>=1.0 end
      if synced then cache.weapon={key=id,actor=actor,emitter=emitter,finish=finish}
      else
       cache.at=now-0.85 -- looked at again in 0.15 s
       cache.waits=(cache.waits or 0)+1
       if cache.waits<=3 then d.log('LASER BEAM: waiting for the visible gun to be this weapon | beam_part_on='..tostring(valid(parent) and V.component_reads:name(parent) or 'nothing')) end
      end
     end
    end
   end
   return cache.weapon
  end,
  describe=function(w)
   local effect,world='?','not looked for'
   pcall(function()
    effect=w.emitter:GetAsset():get_full_name()
    -- Is there a version of the same effect that is not made for the flat first-person view?
    local other=effect:gsub('_FP%.','.'):gsub('_FP$','')
    if other~=effect then world=valid(uevr.api:find_uobject(other)) and other or 'none loaded' else world='effect is not a first-person version' end
   end)
   return 'weapon='..tostring(w.key)..' | game_effect='..tostring(effect)..' | same_effect_for_the_world_view='..tostring(world)
  end,
  active=function(w)
   local on=false
   pcall(function() on=w.emitter:IsActive()==true end) -- V261: a lost beam part must not stop the line
   if on then return true end
   return peek(w.actor,'LaserFiring')==true
  end,
  start=function()
   local l,r=shared.getHeldBarrelPose()
   if not l then return nil end
   local x,y,z=forward_of(r)
   return {X=l.X,Y=l.Y,Z=l.Z},{X=x,Y=y,Z=z}
  end,
  finish=function(w) local l=w.finish:K2_GetComponentLocation();return {X=l.X,Y=l.Y,Z=l.Z} end,
  hide_game=function(w,hidden) w.emitter:SetHiddenInGame(hidden,false) end,
  emitter_location=function(w) local l=w.emitter:K2_GetComponentLocation();return {X=l.X,Y=l.Y,Z=l.Z} end,
  -- V198: the game's beam is fastened to the barrel of the gun you see, and kept
  -- there. Since V178 it could start somewhere else (69 cm off on the heavy
  -- laser, 11 cm on the energy pistol). Whatever the game's beam part is
  -- fastened to, it is moved onto a small holder of our own that sits on the
  -- visible gun's barrel; it is checked while the weapon is held and put back
  -- if anything moves it. The first log line says where it was found, which
  -- names the cause. Off: shared.afvr_laser_fix=false
  fix=function(w)
   if shared.afvr_laser_fix==false then return false end
   local z=v97.fix or {logs=0,moves=0,next_place=0,next_check=0}
   v97.fix=z
   -- looked at four times a second once it is in place (nothing else moves it).
   -- V261: every frame while the weapon fires (2026-11-22 log: the heavy laser's beam was
   -- 73 cm off on 6 of 6 checks although it had been fastened - something moves it when firing)
   if z.settled==w.key and os.clock()<z.next_check and peek(w.actor,'LaserFiring')~=true then return true end
   z.next_check=os.clock()+0.25;z.settled=nil
   if z.log_key~=w.key then z.log_key=w.key;z.logs=0 end
   local proxy=nil
   pcall(function() proxy=shared.getHeldTrackingContext() end)
   if not valid(proxy) then return false end
   local l,r=shared.getHeldBarrelPose()
   if not l or not r then return false end
   local now=os.clock()
   -- our holder on the visible gun
   if not (valid(z.anchor) and identity(z.anchor)==z.anchor_id and z.proxy==identity(proxy)) then
    if valid(z.anchor) and identity(z.anchor)==z.anchor_id then pcall(u.detachAndDestroyComponent,z.anchor,true,true) end
    z.anchor=nil
    local c=u.create_component_of_class('Class /Script/Engine.SceneComponent',true,u.get_transform(),false,nil,'AbioticVR_V198_LaserHolder')
    if not valid(c) then return false end
    c:K2_AttachTo(proxy,u.fname_from_string('None'),0,false)
    z.anchor=c;z.anchor_id=identity(c);z.anchor_key=d.key(c);z.proxy=identity(proxy);z.next_place=0
   end
   if now>=z.next_place then
    -- placed on the barrel once, then looked at again every second (it rides the gun in between)
    z.next_place=now+1.0
    local at=z.anchor:K2_GetComponentLocation()
    local off=math.sqrt((at.X-l.X)^2+(at.Y-l.Y)^2+(at.Z-l.Z)^2)
    if off>1.0 then V.origin_setters:world(z.anchor,l,r);z.placed=(z.placed or 0)+1 end
   end
   local parent=d.property(w.emitter,'AttachParent')
   if valid(parent) and identity(parent)==z.anchor_id then
    z.settled=w.key
    -- V264: from now on it is also looked at late in every frame (see v97.late)
    z.late_w=w
    if steady.late and shared.afvr_laser_late~=false then steady.late_laser=v97.late end
    return true
   end
   -- not on our holder (first time, or something moved it back)
   local key=identity(w.emitter)
   local was=w.emitter:K2_GetComponentLocation()
   local was_off=math.sqrt((was.X-l.X)^2+(was.Y-l.Y)^2+(was.Z-l.Z)^2)
   local socket='None';pcall(function() socket=d.property(w.emitter,'AttachSocketName'):to_string() end)
   if not z.saved or z.saved.key~=key then
    local rr,rs=d.property(w.emitter,'RelativeRotation'),d.property(w.emitter,'RelativeScale3D')
    z.saved={key=key,c=w.emitter,parent=parent,socket=socket,
     rotation=rr and {Pitch=rr.Pitch,Yaw=rr.Yaw,Roll=rr.Roll} or {Pitch=0,Yaw=0,Roll=0},
     scale=rs and {X=rs.X,Y=rs.Y,Z=rs.Z} or {X=1,Y=1,Z=1}}
   end
   -- the barrel-effects script leaves a part alone once it is listed here
   shared.afvr_laser_owned=shared.afvr_laser_owned or {}
   pcall(function() shared.afvr_laser_owned[w.emitter:get_address()]=true end)
   w.emitter:K2_AttachTo(z.anchor,u.fname_from_string('None'),0,false)
   u.set_component_relative_transform(w.emitter,{X=0,Y=0,Z=0},z.saved.rotation,z.saved.scale)
   z.moves=z.moves+1
   if z.count_key~=w.key then z.count_key=w.key;z.held_moves=0;z.held_late=0 end
   z.held_moves=(z.held_moves or 0)+1
   if z.logs<3 then
    z.logs=z.logs+1
    local other='none'
    pcall(function()
     local a=shared.getBarrelFxAnchor and shared.getBarrelFxAnchor(false)
     if valid(a) then local p=a:K2_GetComponentLocation();other=string.format('%.0f cm from the barrel',math.sqrt((p.X-l.X)^2+(p.Y-l.Y)^2+(p.Z-l.Z)^2)) end
    end)
    d.log(string.format('LASER FIX | the game\'s beam was fastened to=%s (socket %s) | it was %.0f cm from the barrel you see | now fastened to the visible gun\'s barrel | the barrel-effects holder is=%s | times_moved=%d',
     valid(parent) and tostring(V.component_reads:name(parent)) or 'nothing',tostring(socket),was_off,other,z.moves))
   end
   return true
  end,
  unfix=function()
   local z=v97.fix
   if not z then return end
   steady.late_laser=nil;z.late_w=nil
   -- V264: how often the beam part had to be put back while this weapon was held. 1 is the
   -- draw itself; more means the game still moves it (the cause V264 removes).
   if z.count_key~=nil and (z.sum_logs or 0)<10 then
    z.sum_logs=(z.sum_logs or 0)+1
    d.log(string.format('LASER FIX summary | %s | beam part put on the barrel %d time(s) while held (1 = the draw; more = the game moved it again) | of those caught before the picture was drawn=%d',
     tostring(z.count_key):match('([%w_]+)$') or '?',z.held_moves or 0,z.held_late or 0))
   end
   z.count_key=nil
   local sv=z.saved
   if sv and valid(sv.c) and valid(sv.parent) then
    pcall(function()
     sv.c:K2_AttachTo(sv.parent,u.fname_from_string(sv.socket or 'None'),0,false)
     u.set_component_relative_transform(sv.c,{X=0,Y=0,Z=0},sv.rotation,sv.scale)
    end)
   elseif sv and valid(sv.c) and valid(z.anchor) then
    -- V261: nowhere to put it back: at least off our holder, which is about to be removed
    pcall(function()
     local on=d.property(sv.c,'AttachParent')
     if valid(on) and identity(on)==z.anchor_id then sv.c:K2_DetachFromComponent(1,1,1,false) end
    end)
   end
   z.saved=nil;z.settled=nil;shared.afvr_laser_owned=nil
   if valid(z.anchor) and identity(z.anchor)==z.anchor_id then pcall(u.detachAndDestroyComponent,z.anchor,true,true) end
   z.anchor=nil;z.anchor_id=nil;z.proxy=nil
  end,
  -- V98: the weapon's own colour. The gun says which colour (a number or a
  -- colour); its laser part holds the table of colours by name. The raw
  -- values are logged once per weapon so a wrong guess can be corrected.
  colour=function(w)
   local function rgb(c)
    if type(c)=='number' or type(c)=='string' or type(c)=='boolean' or c==nil then return nil end
    local ok,r,g,b=pcall(function() return tonumber(c.R),tonumber(c.G),tonumber(c.B) end)
    if ok and r and g and b and (r+g+b)>0.01 then return {R=r,G=g,B=b} end
    return nil
   end
   local raw=peek(w.actor,'LaserBeamColor')
   local part=peek(w.actor,'LaserComponent')
   local current=valid(part) and peek(part,'CurrentLaserColor') or nil
   local setting=valid(part) and peek(part,'LaserColor') or nil
   local chosen,source=rgb(raw),'the gun\'s LaserBeamColor'
   if not chosen then chosen,source=rgb(current),'the laser part\'s CurrentLaserColor' end
   if not chosen then
    local index=tonumber(raw) or tonumber(current) or tonumber(setting)
    local name=index and LASER_COLOURS[math.floor(index)+1] or nil
    if name then
     chosen=valid(part) and rgb(peek(part,'LaserColor_'..name)) or nil
     source='colour number '..tostring(index)..' = '..name..(chosen and ' (the game\'s own value)' or ' (built-in value)')
     chosen=chosen or LASER_RGB[name]
    end
   end
   if v97.colour_logged~=w.key then
    v97.colour_logged=w.key
    local function show(v) return type(v)..':'..tostring(type(v)=='number' and v or (rgb(v) and string.format('%.2f,%.2f,%.2f',rgb(v).R,rgb(v).G,rgb(v).B) or v)) end
    d.log('LASER BEAM colour | weapon='..tostring(w.key)..' | LaserBeamColor='..show(raw)..' | CurrentLaserColor='..show(current)..' | LaserColor='..show(setting)
     ..' | used='..(chosen and string.format('%.2f,%.2f,%.2f from %s',chosen.R,chosen.G,chosen.B,source) or 'default red'))
   end
   if chosen then return chosen,source end
   return nil
  end,
  -- V98 (optional): the game's own beam, switched to the version of the same
  -- effect that is not made for the flat first-person view.
  swap=function(w,on)
   local current=w.emitter:GetAsset()
   local name=valid(current) and current:get_full_name() or nil
   if not name then return false,'the beam has no effect set' end
   local memory=v97.laser.effects[w.key] or {}
   v97.laser.effects[w.key]=memory
   if on then
    if name:find('_FP',1,true) then
     local other=name:gsub('_FP%.','.'):gsub('_FP$','')
     local world=uevr.api:find_uobject(other)
     if not valid(world) then return false,'no world-view version of '..name..' is loaded' end
     memory.first_person=name
     w.emitter:SetAsset(world,false)
     return true,other
    end
    -- Already the world-view version (ours, or the game's own choice).
    return true,name
   end
   if memory.first_person and name~=memory.first_person then
    local original=uevr.api:find_uobject(memory.first_person)
    if valid(original) then w.emitter:SetAsset(original,false) end
   end
   return true,memory.first_person
  end,
  create=function()
   -- Whichever plain engine shape this game has loaded (the sphere is the one
   -- the aim dot already uses); it is stretched into a line either way.
   local c,used=nil,nil
   for _,mesh in ipairs({'StaticMesh /Engine/BasicShapes/Cube.Cube','StaticMesh /Engine/BasicShapes/Cylinder.Cylinder',
    'StaticMesh /Engine/BasicShapes/Sphere.Sphere','StaticMesh /Engine/EngineMeshes/Sphere.Sphere'}) do
    local ok,made=pcall(u.createStaticMeshComponent,mesh,{visible=false,collisionEnabled=false,tag='AbioticVR_V97_LaserBeam'})
    if ok and valid(made) then c,used=made,mesh;break end
   end
   if not valid(c) then return nil end
   -- The shape's own size, so the line comes out the right length and width.
   v97.beam_size={X=100,Y=100,Z=100}
   pcall(function()
    local e=c.StaticMesh:GetBounds().BoxExtent
    if e.X>0.5 and e.Y>0.5 and e.Z>0.5 then v97.beam_size={X=e.X*2,Y=e.Y*2,Z=e.Z*2} end
   end)
   d.log(string.format('LASER BEAM line made | shape=%s | shape_size_cm=%.0f,%.0f,%.0f',tostring(used),v97.beam_size.X,v97.beam_size.Y,v97.beam_size.Z))
   pcall(V.v89_mark_local_only,c)
   pcall(function() c:SetCollisionEnabled(0,false) end)
   pcall(function() c:SetGenerateOverlapEvents(false) end)
   pcall(function() c:SetCastShadow(false) end)
   pcall(function() c:SetComponentTickEnabled(false) end)
   -- V98: a long thin box is what the engine's hidden-object test drops
   -- while the view moves; with wide bounds it is always drawn.
   pcall(function() c:SetBoundsScale(100.0) end)
   v97.beam_material=nil
   pcall(function()
    local base=u.find_required_object('Material /Engine/EngineMaterials/EmissiveMeshMaterial.EmissiveMeshMaterial')
    if valid(base) then
     c:SetMaterial(0,base)
     v97.beam_material=c:CreateDynamicMaterialInstance(0,base,'AbioticVR_V97_LaserBeamMaterial')
    end
   end)
   return c
  end,
  set_colour=function(_,colour)
   local m=v97.beam_material
   if not valid(m) then return end
   local r,g,b=1.0,0.12,0.08
   if colour then r,g,b=colour.R,colour.G,colour.B end
   -- Brightened so the line glows whatever the weapon's own colour strength is.
   local k=8/math.max(r,g,b,0.05)
   local value=u.color_from_rgba(r*k,g*k,b*k,1.0)
   for _,name in ipairs({'Color','BaseColor','EmissiveColor','TintColorAndOpacity'}) do pcall(function() m:SetVectorParameterValue(name,value) end) end
   pcall(function() m:SetScalarParameterValue('EmissiveStrength',25.0) end)
  end,
  place=function(c,l,r,scale)
   -- The module works in 100 cm units; convert for the shape actually used.
   local size=v97.beam_size or {X=100,Y=100,Z=100}
   V.origin_setters:world(c,l,r)
   V.origin_setters:scale(c,{X=scale.X*100/size.X,Y=scale.Y*100/size.Y,Z=scale.Z*100/size.Z})
  end,
  show=function(c,on) c:SetVisibility(on,false) end,
  destroy=function(c) u.detachAndDestroyComponent(c,true,true) end})
 -- ---- V101 / V102: a melee weapon hits a wall and stops -----------------------
 local v101={key=nil,ignore={},reported=false,fx_logged=0}
 local function axes_of(c)
  local l,f,r,up,sc=c:K2_GetComponentLocation(),c:GetForwardVector(),c:GetRightVector(),c:GetUpVector(),c:K2_GetComponentScale()
  return {location={X=l.X,Y=l.Y,Z=l.Z},forward={X=f.X,Y=f.Y,Z=f.Z},right={X=r.X,Y=r.Y,Z=r.Z},up={X=up.X,Y=up.Y,Z=up.Z},scale={X=sc.X,Y=sc.Y,Z=sc.Z}}
 end
 local function wall_trace(from,dir,far,full,ignore)
  -- Engine vectors (the trace helper adds and multiplies them).
  local make=rawget(_G,'Vector3d') or rawget(_G,'Vector3f')
  if not make then return nil end
  local hit,where=u.getLineTraceHitResult(make.new(from.X,from.Y,from.Z),make.new(dir.X,dir.Y,dir.Z),0,false,ignore or v101.ignore,nil,far+2,full==true)
  if not hit or not where then return nil end
  return math.sqrt((where.X-from.X)^2+(where.Y-from.Y)^2+(where.Z-from.Z)^2),hit
 end
 -- V139: by default a held melee weapon never moves when it touches something
 if data.weapon.melee_wall_move==nil then data.weapon.melee_wall_move=false end
 local wall=wall_lib.new({settings=data.weapon,log=d.log,now=os.clock,
  -- V328: a weapon with a wide head (sledgehammer, axe, pickaxe ...) brings its head's real edges
  head=function(name) local h=weapon_shapes.find(name);return h and weapon_shapes.lines(h) or nil end,
  buzz=function(strength,time) pcall(V.pulse_haptic,right,time,160.0,strength,'melee') end,
  -- The game's own melee impact effect (sparks / dust and the surface's
  -- sound), played for you only, where the weapon touched.
  fx=function(_,at,dir)
   local pawn=S.local_pawn
   if not valid(pawn) then return false end
   local _,hit=wall_trace({X=at.X-dir.X*8,Y=at.Y-dir.Y*8,Z=at.Z-dir.Z*8},dir,16,true)
   if not hit then error('nothing found at the touch point') end
   local n=hit.ImpactNormal
   local rot=u.rotator(math.deg(math.asin(math.max(-1,math.min(1,n.Z)))),math.deg((math.atan2 or math.atan)(n.Y,n.X)),0)
   -- Blueprint function names may contain spaces; the header dump shows underscores.
   local play,used=nil,nil
   for _,name in ipairs({'Do Melee Impact FX','Do_Melee_Impact_FX','DoMeleeImpactFX'}) do
    local ok,f=pcall(function() return pawn[name] end)
    if ok and f~=nil then play,used=f,name;break end
   end
   if not play then error('the game function for melee impact effects was not found under any expected name') end
   v101.fx_name=used
   play(pawn,u.vector(at.X,at.Y,at.Z),rot,hit.Actor,hit.Component,u.vector(at.X+dir.X*4,at.Y+dir.Y*4,at.Z+dir.Z*4),hit.PhysMaterial,true,false,0,false,u.fname_from_string('None'))
   if v101.fx_logged<3 then
    v101.fx_logged=v101.fx_logged+1
    d.log(string.format('MELEE WALL impact effect played | function=%s | surface=%s | hit=%s',tostring(v101.fx_name),tostring(valid(hit.PhysMaterial) and identity(hit.PhysMaterial) or 'none'),tostring(valid(hit.Component) and identity(hit.Component) or 'none')))
   end
   return true
  end,
  held=function()
   -- V120: shields are held in the LEFT hand; the wall is worked out from the RIGHT one
   if S.held_category~='melee' or tostring(S.held_asset or ''):lower():find('shield',1,true) or S.transition_active==true or S.pc_overlay_active==true or S.vr_pointer_active==true
    or not valid(S.held_visual) or not shared.isHeldWorldCurrent() then return nil end
   local c,grip=S.held_visual,S.raw_grip_references[right]
   if not valid(grip) then return nil end
   local key=identity(c)
   if not key then return nil end
   if v101.key~=key then
    -- Never stop at yourself or at the game's own (hidden) copy of the weapon.
    v101.key=key;v101.ignore={}
    for _,o in ipairs({S.local_pawn,S.held_component,c}) do
     pcall(function()
      local a=o
      if o~=S.local_pawn then a=o:GetOwner() end
      if valid(a) then v101.ignore[#v101.ignore+1]=a end
     end)
    end
    pcall(function() local a=d.property(S.local_pawn,'ItemInHand_BP');if valid(a) then v101.ignore[#v101.ignore+1]=a end end)
   end
   local burst=(tonumber(V.melee_anim_burst_remaining) or 0)>0
   return {key=key,name=tostring(S.held_asset or 'weapon'):match('([^%./]+)$') or 'weapon',animating=burst,
    bounds=function()
     if not valid(c) then return nil end
     for _,name in ipairs({'StaticMesh','SkeletalMeshAsset','SkinnedAsset','SkeletalMesh'}) do
      local ok,b=pcall(function() return c[name]:GetBounds() end)
      if ok and b and b.BoxExtent and (b.BoxExtent.X+b.BoxExtent.Y+b.BoxExtent.Z)>1 then
       return {origin={X=b.Origin.X,Y=b.Origin.Y,Z=b.Origin.Z},extent={X=b.BoxExtent.X,Y=b.BoxExtent.Y,Z=b.BoxExtent.Z}}
      end
     end
    end,
    frame=function() if valid(c) then return axes_of(c) end end,
    grip_frame=function() if valid(grip) then return axes_of(grip) end end,
    -- The calibrated place in the hand. While the game's strike animation is
    -- turning the weapon, its resting direction is the one to go back to.
    relative=function()
     if not valid(c) then return nil end
     local l,r=peek(c,'RelativeLocation'),peek(c,'RelativeRotation')
     if not l or not r then return nil end
     local rest=burst and V.melee_anim_proxy_base or r
     return {location={X=l.X,Y=l.Y,Z=l.Z},rotation={Pitch=rest.Pitch,Yaw=rest.Yaw,Roll=rest.Roll}}
    end,
    set_relative=function(l,r)
     if not valid(c) then return end
     c:K2_SetRelativeLocationAndRotation(u.vector(l.X,l.Y,l.Z),u.rotator(r.Pitch,r.Yaw,r.Roll),false,V.origin_setters:hit_result(),false)
    end,
    -- V123: written RELATIVE to the hand it is attached to, so it rides the
    -- controller's late (render-time) update with the hand. A world write lagged
    -- the hand by the late update every frame: the stutter while dragging.
    set_world=function(l,r)
     if not valid(c) then return end
     local done=false
     pcall(function()
      local parent=d.property(c,'AttachParent')
      if not valid(parent) then return end
      local socket=d.property(c,'AttachSocketName')
      local pw=nil
      local sname=socket and (socket.to_string and socket:to_string() or tostring(socket)) or 'None'
      if sname~='None' and sname~='' then pw=parent:GetSocketTransform(socket,0) else pw=parent:K2_GetComponentToWorld() end
      local want=km:MakeTransform(u.vector(l.X,l.Y,l.Z),u.rotator(r.Pitch,r.Yaw,r.Roll),u.vector(1,1,1))
      local rel=km:ComposeTransforms(want,km:InvertTransform(pw))
      local t,q=rel.Translation,rel.Rotation
      local rr=u.rotatorFromQuat(q.X,q.Y,q.Z,q.W)
      c:K2_SetRelativeLocationAndRotation(u.vector(t.X,t.Y,t.Z),u.rotator(rr.Pitch,rr.Yaw,rr.Roll),false,V.origin_setters:hit_result(),false)
      done=true
     end)
     if not done then c:K2_SetWorldLocationAndRotation(u.vector(l.X,l.Y,l.Z),u.rotator(r.Pitch,r.Yaw,r.Roll),false,V.origin_setters:hit_result(),false) end
    end,
    trace=function(from,dir,far) return (wall_trace(from,dir,far)) end}
  end})
 -- ---- V103: menus stand in the room instead of on the face -------------------
 data.ui_place=type(data.ui_place)=='table' and data.ui_place or {}
 data.ui_hold=type(data.ui_hold)=='table' and data.ui_hold or {}
 local v103={menu=false,since=0,vec=nil,quat=nil,reported=false}
 -- Aim paused while a placed menu (not a PC: that has its own) is open.
 local ui_hold=view_lib.new({settings=data.ui_hold,log=function(m) d.log((m:gsub('PC VIEW','MENU HOLD'):gsub('the PC is open','a menu is open'))) end,save=save,
  get=function() return vr.get_aim_method() end,set=function(method) vr.set_aim_method(method) end})
 do
  local ok,method=pcall(vr.get_aim_method)
  local back=ok and view_lib.leftover(method,data.ui_hold.aim) or nil
  if back then pcall(vr.set_aim_method,back);d.log('MENU HOLD: UEVR aim was left switched off by an earlier session; aim method put back to '..tostring(back)) end
  if type(data.ui_hold.aim)=='table' and data.ui_hold.aim.open==true then data.ui_hold.aim.open=false;save() end
 end
 -- Head, standing origin and view offset in UEVR's room space.
 v103.room_pose=function()
  if not v103.vec then v103.vec=UEVR_Vector3f.new();v103.quat=UEVR_Quaternionf.new() end
  local p,q=v103.vec,v103.quat
  vr.get_pose(vr.get_hmd_index(),p,q)
  local head,rotation={x=p.x,y=p.y,z=p.z},{x=q.x,y=q.y,z=q.z,w=q.w}
  vr.get_standing_origin(p);local origin={x=p.x,y=p.y,z=p.z}
  vr.get_rotation_offset(q)
  return {head=head,head_rotation=rotation,origin=origin,offset={x=q.x,y=q.y,z=q.z,w=q.w}}
 end
 -- V109: the player's own menu / HUD layout, kept in one place. It is never
 -- read back from UEVR while the mod is running (V108: a reading taken while
 -- the HUD mode had its own values in force was stored as "the player's own"
 -- and the main menu ended up 1.9 m off to the right).
 local UI_HOME_KEYS={'UI_FollowView','UI_OverlayType','UI_Distance','UI_X_Offset','UI_Y_Offset','UI_Size','VR_DecoupledPitchUIAdjust'}
 local UI_HOME_DEFAULT={UI_FollowView='true',UI_OverlayType='1',UI_Distance='4.864000',UI_X_Offset='0.000000',UI_Y_Offset='-1.276000',UI_Size='2.905000',VR_DecoupledPitchUIAdjust='true'}
 if type(data.ui_home)~='table' then
  local home={}
  -- A profile the mod has never changed and that follows the view: its values are the player's.
  local untouched=data.ui_place.saved==nil and data.hud_body==nil and data.ui_place.open==nil and mod_value('UI_FollowView')~='false'
  for _,key in ipairs(UI_HOME_KEYS) do home[key]=(untouched and mod_value(key)) or UI_HOME_DEFAULT[key] end
  data.ui_home=home
  d.log('MENU LAYOUT kept | from='..(untouched and 'UEVR as found' or 'the profile\'s own values')..string.format(' | distance=%s | size=%s | sideways=%s | height=%s',home.UI_Distance,home.UI_Size,home.UI_X_Offset,home.UI_Y_Offset))
 end
 for _,key in ipairs(UI_HOME_KEYS) do if data.ui_home[key]==nil then data.ui_home[key]=UI_HOME_DEFAULT[key] end end
 local function ui_home() return data.ui_home end
 local ui_place
 ui_place=ui_place_lib.new({settings=data.ui_place,log=d.log,save=save,home=ui_home,
  get=mod_value,set=function(key,value) vr.set_mod_value(key,tostring(value)) end,
  get_aim=function() return vr.get_aim_method() end,set_aim=function(method) vr.set_aim_method(method) end,
  release=function() support:release('menu opened');steady_end('menu opened') end,
  skip=function() return S.respawn_window_active==true or (S.transition_active==true and menu_view.base==nil) or (v103.tilt_skip~=nil and v103.tilt_skip()) end,
  -- V228: where the tablet goes (nil = this menu opens as the big panel)
  tablet=function(pose,following) return v103.tab_target and v103.tab_target(pose,following) or nil end,
  -- V278: with the true-picture tablet on, the picture is out of sight while UEVR lines up
  prepark=function() return v103.nat_on~=nil and v103.nat_on() and (S.pc_overlay_active~=true or v103.pc_tab()) and menu_view.base==nil end,
  -- Head, standing origin and view offset in UEVR's room space.
  pose=function() return v103.room_pose() end,
  -- Metres of free space straight ahead of the head (nil = nothing nearer than the menu).
  room=function(far)
   local anchor=ensure_head_anchor()
   if not anchor then return nil end
   local l,f=anchor:K2_GetComponentLocation(),anchor:GetForwardVector()
   local n=math.sqrt(f.X*f.X+f.Y*f.Y)
   if n<0.05 then return nil end
   local scale=tonumber(mod_value('VR_WorldScale')) or 1
   local ignore={}
   if valid(S.local_pawn) then ignore[1]=S.local_pawn end
   local hit=wall_trace({X=l.X,Y=l.Y,Z=l.Z},{X=f.X/n,Y=f.Y/n,Z=0},far*100*scale,false,ignore)
   return hit and hit/(100*scale) or nil
  end,
  hold=function(on)
   if on then
    if S.pc_overlay_active==true then pc_view:opened();pc.applied=nil else ui_hold:opened() end
   else ui_hold:closed('menu closed') end
  end})
 -- ---- V107: the always-on HUD ahead of the chest ------------------------------
 data.hud_body=type(data.hud_body)=='table' and data.hud_body or {}
 local hud=hud_lib.new({settings=data.hud_body,log=d.log,save=save,home=ui_home,get=mod_value,set=function(key,value) vr.set_mod_value(key,tostring(value)) end,
  pose=function() return v103.room_pose() end})
 hud:recover()
 -- V240: while the tilting tablet has the inventory the HUD placing pauses (UEVR's picture stays invisible where it is)
 do local frame=hud.frame;hud.frame=function(h,dt) if v103.quad_parked then return end;return frame(h,dt) end end
 -- ---- V146: the game's hotbar wheel at the right hand ---------------------------
 -- The wheel is the game's own (same buttons, same choosing); only where UEVR
 -- draws it changes: at the right hand, small, instead of far ahead.
 if data.hud_body.wheel_at_hand==nil then data.hud_body.wheel_at_hand=true end
 data.hud_body.wheel_size=tonumber(data.hud_body.wheel_size) or 0.45
 -- V160: a bit larger ("slightly larger please"), once; and choosing by moving the hand
 if data.hud_body.v160_wheel_bigger~=true then
  data.hud_body.v160_wheel_bigger=true
  data.hud_body.wheel_size=math.min(0.9,math.max(0.58,data.hud_body.wheel_size*1.3))
  pcall(save)
 end
 if data.hud_body.wheel_drag==nil then data.hud_body.wheel_drag=true end
 if data.hud_body.wheel_bright==nil then data.hud_body.wheel_bright=1.6 end
 local v146={open=false,opens=0}
 do local ok,lib=pcall(require,'libs/abiotic_wheel_drag');v146.drag=ok and lib or nil end
 -- the game's round wheel inside the hotbar wheel widget
 function v146.radial()
  local w=peek(S.local_pawn,'RadialWheel')
  if not valid(w) then return nil,nil end
  local r=peek(w,'SelectionWheel')
  return w,valid(r) and r or nil
 end
 -- V160: brighter (the wheel looked dim) and chosen with the hand
 function v146.wheel_opened()
  pcall(V.pulse_haptic,left,0.08,180.0,1.0,'menu') -- V172: stronger
  local w,r=v146.radial()
  local b=tonumber(data.hud_body.wheel_bright) or 1.6
  if valid(w) then pcall(function() w:SetColorAndOpacity({R=b,G=b,B=b,A=1});w:SetRenderOpacity(1.0) end) end
  v146.centre=nil;v146.index=nil
  if r and data.hud_body.wheel_drag~=false and v146.drag then
   pcall(function() r.bUseCustomInput=true end)
   v146.vec=v146.vec or UEVR_Vector3f.new();v146.quat=v146.quat or UEVR_Quaternionf.new()
   vr.get_pose(AFVR_HANDS.left_index(),v146.vec,v146.quat)
   v146.centre={x=v146.vec.x,y=v146.vec.y,z=v146.vec.z}
   v146.smooth=v146.drag.smooth_new();v146.smooth_at=nil -- V343
   local pose=v103.room_pose()
   v146.right,v146.up=v146.drag.axes(ui_place_lib.rotate(pose.head_rotation,{x=0,y=0,z=-1}))
  end
 end
 function v146.wheel_drag_frame()
  local _,r=v146.radial()
  if not r then return end
  if v146.centre then
   vr.get_pose(AFVR_HANDS.left_index(),v146.vec,v146.quat)
   -- V343: smoothed (hand tremble no longer shakes the highlight or flips between two slots)
   local now=os.clock()
   local step=now-(v146.smooth_at or now);v146.smooth_at=now
   v146.smooth=v146.smooth or v146.drag.smooth_new()
   local x,y,on=v146.drag.smooth(v146.smooth,v146.centre,{x=v146.vec.x,y=v146.vec.y,z=v146.vec.z},v146.right,v146.up,step>0 and step or 0.011)
   -- V161: the game's own path (custom input) did not move the wheel (always the top
   -- slot), so the slot is also set directly from the hand's direction
   -- V163: the wheel's highlight follows its own input direction, which it reads
   -- from the mouse every frame (the middle = the top slot). The mouse is switched
   -- off for it and the hand's direction is handed in instead.
   local fy=v146.flip_y and -y or y
   pcall(function() r.DefaultToMouseIfNoJoystick=false;r.AutoCenterMouse=false;r.bUseCustomInput=true end)
   pcall(function() r:SetCustomInput({X=x,Y=fy}) end)
   if on then pcall(function() r:SetInputDirection({X=x,Y=fy}) end) end
   if on then
    local n=0;pcall(function() n=tonumber(r.Segments) or 0 end)
    if n<=0 then pcall(function() n=#r.Children end) end
    local want=v146.drag.slot_sticky(v146.smooth,x,y,n,v146.clockwise~=false)
    local cur=nil;pcall(function() cur=tonumber(r.Index) end)
    -- the first time the wheel lands on the opposite slot, up/down is the other way round
    if want and cur~=nil and v146.flip_y==nil and n>0 then
     local opp=v146.drag.slot(x,-y,n,true)
     -- V193: only a hand held clearly up or down can tell (level with the middle,
     -- both ways give the same slot, and "not flipped" was locked in by mistake)
     if cur==opp and opp~=want then v146.flip_y=true;d.log('HOTBAR WHEEL: the wheel counts up/down the other way; turned round') 
     elseif cur==want and opp~=want then v146.flip_y=false end
    end
    if want and cur~=want then
     pcall(function() r:SetIndex(want) end)
     local w=v146.radial()
     if valid(w) then pcall(function() w:SelectionChanged(want,cur or 0) end) end
    end
    pcall(function() r:UpdateMaterials() end)
    pcall(function() r:UpdateMaterialVisuals() end)
    if v146.opens<=6 and not v146.raw_logged then
     v146.raw_logged=true
     local raw=nil;pcall(function() raw=r.IndexRaw end)
     d.log('HOTBAR WHEEL input | index_after_direction='..tostring(cur)..' | wanted='..tostring(want)..' | index_raw='..tostring(raw))
    end
    if v146.opens<=6 and want~=v146.logged then
     v146.logged=want
     d.log(string.format('HOTBAR WHEEL hand | x=%.2f y=%.2f | slot=%s of %d | wheel_index_was=%s',x,y,tostring(want),n,tostring(cur)))
    end
   end
  end
  -- a buzz each time the chosen slot changes
  local i=nil;pcall(function() i=tonumber(r.Index) end)
  if i~=nil and v146.index~=nil and i~=v146.index then pcall(V.pulse_haptic,left,0.045,220.0,0.9,'menu') end
  v146.index=i
 end
 function v146.wheel_open()
  local pawn=S.local_pawn
  if not valid(pawn) then return false end
  local w=peek(pawn,'RadialWheel')
  if valid(w) then
   local vis=false
   pcall(function() vis=w:IsInViewport()==true and w:IsVisible()==true end)
   if vis then return true end
  end
  local out={}
  local ok=pcall(function() pawn:IsAnyRadialOpen(out) end)
  if ok and (out.RadialOpen==true or out.result==true) then return true end
  return false
 end
 v94.wheel=v146 -- V307: the input check asks this before it questions the game
 function v146.wheel_frame()
  -- V254: while the wheel is closed the game is asked 20 times a second (every frame cost ~5 calls)
  local now_w=os.clock()
  if data.hud_body.wheel_at_hand~=false and hud.active and not v103.menu then
   if v146.open or now_w>=(v146.poll_at or 0) then v146.poll_at=now_w+0.05;v146.open_seen=v146.wheel_open() end
  else v146.open_seen=false end
  local want=data.hud_body.wheel_at_hand~=false and hud.active and not v103.menu and v146.open_seen==true
  if want and not v146.open then
   v146.open=true;v146.opens=v146.opens+1
   local pose=v103.room_pose()
   v146.vec=v146.vec or UEVR_Vector3f.new();v146.quat=v146.quat or UEVR_Quaternionf.new()
   vr.get_pose(AFVR_HANDS.left_index(),v146.vec,v146.quat) -- V147: the LEFT hand (asked for)
   local p={x=v146.vec.x,y=v146.vec.y,z=v146.vec.z}
   -- a little beyond the hand, toward where you look, and never nearer than 0.55 m
   local f=ui_place_lib.rotate(pose.head_rotation,{x=0,y=0,z=-1})
   -- V172: higher above the hand (easier to see), and never far below your eyes
   -- when the wheel is opened with the hands down
   p={x=p.x+f.x*0.10,y=p.y+0.14,z=p.z+f.z*0.10}
   if p.y<pose.head.y-0.42 then p.y=pose.head.y-0.42 end
   local dx,dy,dz=p.x-pose.head.x,p.y-pose.head.y,p.z-pose.head.z
   local dist=math.sqrt(dx*dx+dy*dy+dz*dz)
   if dist<0.55 and dist>0.01 then local k=0.55/dist;p={x=pose.head.x+dx*k,y=pose.head.y+dy*k,z=pose.head.z+dz*k};dist=0.55 end
   v146.closing=nil
   hud:focus_on(p,data.hud_body.wheel_size*dist/0.6)
   v146.focus_room=p;v146.focus_size=data.hud_body.wheel_size*dist/0.6
   pcall(v146.wheel_opened)
   if v146.opens<=6 then d.log(string.format('HOTBAR WHEEL at your left hand | from_head_m=%.2f | size_m=%.2f',dist,data.hud_body.wheel_size*dist/0.6)) end
  elseif not want and v146.open then
   v146.open=false
   -- V162: the wheel is made invisible first and the view goes back a moment
   -- later (it flashed huge in your face for a frame while closing)
   local w=v146.radial()
   if valid(w) then pcall(function() w:SetRenderOpacity(0.0) end) end
   v146.closing=os.clock()+0.3
   if v146.index~=nil then pcall(V.pulse_haptic,left,0.09,140.0,1.0,'menu') end
   if v146.opens<=6 then d.log('HOTBAR WHEEL closed | slot='..tostring(v146.index)..' | chosen by hand='..tostring(v146.centre~=nil)) end
   v146.centre=nil;v146.index=nil
  elseif want and v146.open then
   pcall(v146.wheel_drag_frame)
  end
  if v146.closing and not v146.open and os.clock()>=v146.closing then
   v146.closing=nil
   hud:focus_off()
  end
 end
 -- ---- V148: a health bar on the wrist (red = health, green = stamina) -------------
 -- The game's health bar is a plain progress bar inside its HUD, which cannot be
 -- moved onto the wrist like the other wrist panels, so this is our own: two thin
 -- glowing bars on the same left wrist anchor as the wrist HUD, filled from the
 -- game's own HealthBar / StaminaBar values. Grab it with the right hand to move it.
 local v148={parts={},health=1,stamina=1}
 v148.LEN=9      -- cm
 v148.TALL=0.8   -- cm per bar
 local function hb_cube(tag,r,g,b)
  local c=u.createStaticMeshComponent('StaticMesh /Engine/BasicShapes/Cube.Cube',{visible=true,collisionEnabled=false,tag=tag})
  if not valid(c) then return nil end
  pcall(V.v89_mark_local_only,c)
  pcall(function() c:SetCollisionEnabled(0,false) end);pcall(function() c:SetCastShadow(false) end);pcall(function() c:SetComponentTickEnabled(false) end)
  pcall(function()
   local base=u.find_required_object('Material /Engine/EngineMaterials/EmissiveMeshMaterial.EmissiveMeshMaterial')
   local m=c:CreateDynamicMaterialInstance(0,base,tag..'_Material')
   local value=u.color_from_rgba(r,g,b,1.0)
   for _,name in ipairs({'Color','BaseColor','EmissiveColor','TintColorAndOpacity'}) do pcall(function() m:SetVectorParameterValue(name,value) end) end
  end)
  return c
 end
 function v148.drop()
  for _,c in pairs(v148.parts) do if valid(c) then pcall(function() u.detachAndDestroyComponent(c,true,true) end) end end
  v148.parts={};v148.root=nil
  if type(shared.afvrWristExtras)=='table' then shared.afvrWristExtras.health_bar=nil end
 end
 function v148.health_values(main)
  local function pct(name)
   local w=peek(main,name);if not valid(w) then return nil end
   local v=nil;pcall(function() v=tonumber(w:GetPercent()) end)
   if v==nil then v=tonumber(peek(w,'Percent')) end
   return v
  end
  v148.health=pct('HealthBar') or v148.health
  v148.stamina=pct('StaminaBar') or v148.stamina
 end
 local function hb_place(c,y_cm,fill)
  fill=math.max(0,math.min(1,tonumber(fill) or 0))
  local len=v148.LEN*math.max(0.001,fill)
  pcall(function()
   c:K2_SetRelativeLocationAndRotation(u.vector(0,-(v148.LEN-len)/2,y_cm),u.rotator(0,0,0),false,{},true)
   c:SetRelativeScale3D(u.vector(0.25/100,len/100,v148.TALL/100))
   c:SetVisibility(fill>0.001,false)
  end)
 end
 function v148.frame()
  if data.wrist_health.on==false then
   if v148.root then v148.drop() end
   return
  end
  -- V154: hidden (not rebuilt) while a menu is open - it was destroyed and made again after every menu
  local hide=v103.menu and true or false
  if valid(v148.root) and v148.hidden~=hide then
   v148.hidden=hide
   pcall(function() v148.root:SetVisibility(not hide,true) end)
  end
  if hide then return end
  -- V254: the bars only change when health or stamina do (read once a second); the
  -- anchor is checked twice a second. It was ~14 calls into the game every frame.
  local now=os.clock()
  if valid(v148.root) and now<(v148.check_at or 0) and v148.placed_h==v148.health and v148.placed_s==v148.stamina then return end
  v148.check_at=now+0.5
  local api=_G.AbioticFactorVR_V38
  if not (api and api.leftWristAnchor) then return end
  local anchor,socket=api.leftWristAnchor()
  if not valid(anchor) then if v148.root then v148.drop() end return end
  if not valid(v148.root) or v148.anchor_key~=identity(anchor) then
   v148.drop()
   local root=nil
   pcall(function() root=u.create_component_of_class('Class /Script/Engine.SceneComponent',true,u.get_transform(),false,nil,'AbioticVR_V148_WristHealth') end)
   if not valid(root) then return end
   pcall(function() root:K2_AttachTo(anchor,u.fname_from_string(socket or 'None'),0,false) end)
   v148.root=root;v148.anchor_key=identity(anchor);v148.parts.root=root;v148.hidden=false;v148.placed_h=nil;v148.placed_s=nil;v148.backs_set=false
   v148.parts.hb=hb_cube('AbioticVR_V148_HealthBack',0.05,0.02,0.02)
   v148.parts.h=hb_cube('AbioticVR_V148_Health',0.95,0.08,0.06)
   v148.parts.sb=hb_cube('AbioticVR_V148_StaminaBack',0.02,0.05,0.02)
   v148.parts.s=hb_cube('AbioticVR_V148_Stamina',0.15,0.85,0.25)
   for k,c in pairs(v148.parts) do if k~='root' and valid(c) then pcall(function() c:K2_AttachTo(root,u.fname_from_string('None'),0,false) end) end end
   local l=data.wrist_health.loc or {X=-4,Y=0,Z=4}
   local r=data.wrist_health.rot or {Pitch=0,Yaw=0,Roll=0}
   pcall(function() root:K2_SetRelativeLocationAndRotation(u.vector(l.X,l.Y,l.Z),u.rotator(r.Pitch,r.Yaw,r.Roll),false,{},true) end)
   shared.afvrWristExtras=type(shared.afvrWristExtras)=='table' and shared.afvrWristExtras or {}
   shared.afvrWristExtras.health_bar={kind='health bar',component=root,save=function(loc,rot)
    data.wrist_health.loc={X=loc.X,Y=loc.Y,Z=loc.Z};data.wrist_health.rot={Pitch=rot.Pitch,Yaw=rot.Yaw,Roll=rot.Roll};save()
   end}
   d.log('WRIST HEALTH BAR made on the left wrist anchor | grab it with the right hand (grip) to move it')
  end
  -- backs a hair behind the fills, fills from the left (V254: set once per bar, below)
  if v148.placed_h~=v148.health or v148.placed_s~=v148.stamina or not v148.backs_set then
   if not v148.backs_set then
    hb_place(v148.parts.hb,v148.TALL*0.6,1);hb_place(v148.parts.sb,-v148.TALL*0.6,1)
    pcall(function() v148.parts.hb:SetRelativeScale3D(u.vector(0.2/100,v148.LEN/100,v148.TALL/100));v148.parts.sb:SetRelativeScale3D(u.vector(0.2/100,v148.LEN/100,v148.TALL/100)) end)
    pcall(function() v148.parts.hb:K2_SetRelativeLocation(u.vector(-0.1,0,v148.TALL*0.6),false,{},true);v148.parts.sb:K2_SetRelativeLocation(u.vector(-0.1,0,-v148.TALL*0.6),false,{},true) end)
    v148.backs_set=true
   end
   hb_place(v148.parts.h,v148.TALL*0.6,v148.health);hb_place(v148.parts.s,-v148.TALL*0.6,v148.stamina)
   v148.placed_h=v148.health;v148.placed_s=v148.stamina
  end
 end
 -- ---- V147: parts of the game's floating HUD that can be hidden -----------------
 -- Found in W_PlayerHUD_Main (the game's HUD): the health / stamina / hunger /
 -- thirst bars (bottom left), the button hints for the item in your hand
 -- ("Reload / zoom / light", bottom right) and the small key icons (backpack,
 -- watch, shield, health panel, emotes). Hidden = see-through (render opacity 0),
 -- nothing is removed; ticking it again brings back the game's own opacity.
 data.hud_parts=type(data.hud_parts)=='table' and data.hud_parts or {}
 local v147={next=0,orig={},found=nil}
 v147.GROUPS={
  {key='hotbar',label='Hotbar on the floating HUD (it still shows in inventories and crafting)',names={'W_PlayerHUD_Hotbar'},menus=true},
  -- V154: the round menu pointer (the game's W_HUD_Crosshair, used as the pointer in menus) stayed after a menu closed
  {key='crosshair',label='Round pointer outside menus (it always shows in menus)',names={'W_HUD_Crosshair'},menus=true},
  -- V150 (user): location, pager and voice stay on the floating HUD
  {key='extras',label='Other small HUD bits (gadget bar, carry weight, sit, name)',names={'Hbox_Gadgets','W_InventoryWeight','SitIcon','PlayerNameText','JumpCDIcon','JumpCDText'}},
  {key='health',label='Health, stamina, hunger and thirst bars on the floating HUD',names={'HealthBar','HealthHeartIcon','HealthArrowVBox','HealthArrowVBox_Down','StaminaBar','StaminaExertionBar','ConditionBar_Hunger','ConditionBar_Thirst'}},
  {key='hints',label='Button hints for the item in your hand (Reload / zoom / light)',names={'W_PlayerHUD_ItemActionList'}},
  {key='keys',label='Key icons (backpack, watch, shield, emotes, journal)',names={'Keybind_Backpack','Keybind_Emote','Keybind_Shield','Keybind_Watch','Icon_Inventory','icon_watch','icon_shield','Icon_RadialWheel_Gestures','JournalPrompt','Journal_Icon'}},
  {key='health_panel',label='Health panel key icon',names={'Keybind_HealthPanel','Icon_RadialWheel_Health'}},
  -- V151 (user: "a few items still floating in my face"): from the log of what the HUD shows
  {key='clutter',label='Pinned journals, big tutorial panel, other players buffs, debug text',names={'W_HUD_PinnedJournals','BigTutorialPanel','OtherPlayerBuffBar','DEBUG_NavMesh','DEBUG_LevelStream','Journal_Icon','JournalPrompt'}},
 }
 -- V148 (user): the hotbar is hidden everywhere, the button hints and key icons are
 -- hidden (all but the health panel), once; every one can be ticked back on.
 if data.v148_hud_defaults~=true then
  data.hud_parts.hotbar=false;data.hud_parts.hints=false;data.hud_parts.keys=false
  data.v148_hud_defaults=true;save()
 end
 -- V149 (user): the other three things still on the floating HUD are hidden too, once
 if data.v149_hud_defaults~=true then data.hud_parts.extras=false;data.v149_hud_defaults=true;save() end
 if data.v151_hud_defaults~=true then data.hud_parts.clutter=false;data.v151_hud_defaults=true;save() end
 if data.v154_hud_defaults~=true then data.hud_parts.crosshair=false;data.v154_hud_defaults=true;save() end
 data.wrist_health=type(data.wrist_health)=='table' and data.wrist_health or {}
 if data.wrist_health.on==nil then data.wrist_health.on=true end
 function v147.hud()
  if valid(v147.main) then return v147.main end
  v147.main=nil
  local cls=nil
  pcall(function() cls=uevr.api:find_uobject('WidgetBlueprintGeneratedClass /Game/Blueprints/Widgets/W_PlayerHUD_Main.W_PlayerHUD_Main_C') end)
  if not cls then return nil end
  pcall(function()
   for _,o in ipairs(cls:get_objects_matching(false) or {}) do
    if valid(o) and not tostring(o:get_full_name()):find('Default__',1,true) then v147.main=o;break end
   end
  end)
  if v147.main and not v147.logged then
   v147.logged=true
   pcall(function()
    local canvas=peek(v147.main,'PrimaryHUDCanvas')
    local shown={}
    for _,c in ipairs(canvas and canvas:GetAllChildren() or {}) do
     if valid(c) then
      local vis=nil;pcall(function() vis=c:IsVisible() end)
      if vis then local n='?';pcall(function() n=c:get_fname():to_string() end);shown[#shown+1]=n end
     end
    end
    d.log('HUD CANVAS visible parts: '..table.concat(shown,','))
   end)
   local have={}
   for _,g in ipairs(v147.GROUPS) do for _,n in ipairs(g.names) do if valid(peek(v147.main,n)) then have[#have+1]=n end end end
   d.log('HUD PARTS found in the game HUD: '..table.concat(have,','))
  end
  return v147.main
 end
 function v147.frame()
  local now=os.clock()
  -- a menu opening or closing is acted on at once (the hotbar shows in menus)
  local menu=v103.menu and true or false
  if menu~=v147.last_menu then v147.last_menu=menu;v147.next=0 end
  if now<v147.next then return end
  v147.next=now+1.0
  -- V148: the hotbar uses the core's own hide (it also keeps it off the wrist)
  -- V149: NOT the core's hide (that also hid the hotbar in inventories and crafting):
  -- only the floating HUD's own hotbar is made see-through, below
  pcall(function() local api=_G.AbioticFactorVR_V38;if api and api.setHudHidden then api.setHudHidden('hotbar',false) end end)
  -- V148: Direction Z 75 on every ranged weapon, once (a while after start, profiles loaded)
  pcall(function() local api=_G.AbioticFactorVR_V38;if api and api.setHudHidden then api.setHudHidden('beta_watermark',data.hud_parts.clutter==false) end end)
  -- V151: the automatic Direction Z step is retired (applied once to the files)
  v147.roll_done=true
  if not v147.roll_done and now>(v147.roll_at or 0) then
   if not v147.roll_at then v147.roll_at=now+12 else
    v147.roll_done=true
    local okr,err=pcall(function() local api=_G.AbioticFactorVR_V38;if api and api.promoteRangedRoll75 then api.promoteRangedRoll75() end end)
    if not okr then d.log('RANGED ROLL 75 failed: '..tostring(err)) end
   end
  end
  local main=v147.hud()
  if not main then return end
  pcall(v148.health_values,main)
  for _,g in ipairs(v147.GROUPS) do
   local show=data.hud_parts[g.key]~=false
   -- the floating health bars go away while the health bar is on the wrist
   if g.key=='health' and data.wrist_health.on~=false then show=false end
   -- the hotbar comes back while an inventory / crafting / chest menu is open
   if g.menus and v103.menu then show=true end
   for _,n in ipairs(g.names) do
    local w=peek(main,n)
    if valid(w) then
     local key=n
     if not show then
      if v147.orig[key]==nil then local o=tonumber(peek(w,'RenderOpacity'));v147.orig[key]=(o and o>0.01) and o or 1 end
      if (tonumber(peek(w,'RenderOpacity')) or 1)>0.001 then pcall(function() w:SetRenderOpacity(0) end) end
     elseif v147.orig[key]~=nil then
      pcall(function() w:SetRenderOpacity(v147.orig[key]) end);v147.orig[key]=nil
     end
    end
   end
  end
 end
 -- V147: the wrist hotbar is off by default (once; the player can tick it back on)
 v147.wrist_hotbar_at=os.clock()+8
 function v147.wrist_hotbar_default()
  if data.v147_wrist_hotbar_off==true or not v147.wrist_hotbar_at or os.clock()<v147.wrist_hotbar_at then return end
  v147.wrist_hotbar_at=nil
  local ok=pcall(d.config.setValue,'afjb_v3_wrist_hotbar',false)
  pcall(d.config.setValue,'afvr_v382_hud_hotbar',false)
  data.v147_wrist_hotbar_off=true;save()
  d.log('WRIST HUD: hotbar on the wrist switched off by default (tick "Hotbar" on the HUD & Menus page to bring it back) | ok='..tostring(ok))
 end
 -- ---- V120: raise a shield to block; held-item jump watch ----------------------
 data.shield=type(data.shield)=='table' and data.shield or {}
 -- ---- V256: in a vehicle the mod stands aside ------------------------------------
 -- When the game gives you a vehicle (the cart is the possessed pawn and the character's
 -- first-person arms are gone) the core waits for the character (S.waiting_for_character_pawn).
 -- Then: no script changes a button, trigger or stick (shared.afvr_in_vehicle, read by
 -- every input callback), our body's arms are hidden and not solved ("arms just forward
 -- stiff"), no crouch switching, and once a second (first 40 times) the log says what the
 -- controller gives, what the game gets and how fast the vehicle goes.
 -- V260: small state for the feel ticks, and two short studies written to the log for the
 -- next round: (1) which game widgets are up while a menu other than the inventory is open
 -- (to put the pause menu on the tilting tablet), (2) how the game counts rounds while a
 -- shotgun reloads (to load shells one at a time). At most 4 + 40 lines a session, asked
 -- 5 times a second and only in those two situations.
 local v260={support_was=false,next=0,menus=0,shells=0,seen={}}
 function v260.study()
  local now=os.clock()
  if now<v260.next then return end
  v260.next=now+0.2
  if shared.afvr_menu_study==true and v260.menus<4 and (v260.tries or 0)<60 and v103.menu and not v103.inv_open() and S.transition_active~=true then -- V262: only when asked for
   v260.tries=(v260.tries or 0)+1 -- at most 60 looks a session
   local found,names={}, {}
   v260.cls=v260.cls or u.get_class('Class /Script/UMG.UserWidget')
   WidgetBlueprintLibrary:GetAllWidgetsOfClass(u.get_world(),found,v260.cls,true)
   for _,w in ipairs(found) do
    if valid(w) then
     local name,vis='?',nil
     pcall(function() name=w:get_class():get_fname():to_string() end)
     pcall(function() vis=w:IsVisible() end)
     if vis==true then names[#names+1]=name end
    end
   end
   table.sort(names)
   local key=table.concat(names,',')
   if not v260.seen[key] then
    v260.seen[key]=true;v260.menus=v260.menus+1
    d.log('MENU STUDY | a menu other than the inventory is open | visible top widgets: '..key)
   end
  end
  local asset=S.held_category=='ranged' and tostring(S.held_asset or '') or ''
  if v260.shells<40 and asset:find('Shotgun',1,true) and valid(S.local_pawn) then
   local reloading=peek(S.local_pawn,'IsReloading')==true
   local rounds=nil
   pcall(function() rounds=tonumber(S.local_pawn.ItemInHand_BP.CurrentRoundsInMagazine) end)
   if reloading~=v260.rel or (reloading and rounds~=v260.rounds) then
    v260.shells=v260.shells+1
    d.log(string.format('SHELL STUDY | %s | reloading=%s | rounds=%s | t=%.2f',asset:match('[^/%.]+$') or asset,tostring(reloading),tostring(rounds),now))
   end
   v260.rel=reloading;v260.rounds=rounds
  end
 end
 local v256={inv=false,hid={},next=0,lines=0}
 function v256.frame()
  local inv=(S.v266_ride~=nil or S.waiting_for_character_pawn==true) and valid(S.local_pawn) -- V266: a kept ride counts
  shared.afvr_in_vehicle=inv
  if inv~=v256.inv then
   v256.inv=inv
   if inv then
    v256.hid={}
    for _,t in pairs(arms.twins or {}) do
     local c=t and t.component
     if valid(c) then
      local hidden=false;pcall(function() hidden=c.bHiddenInGame==true end)
      if not hidden then pcall(function() c:SetHiddenInGame(true,false) end);v256.hid[#v256.hid+1]=c end
     end
    end
    local cls='?';pcall(function() cls=S.local_pawn:get_class():get_fname():to_string() end)
    if S.v266_ride then cls=tostring(S.v266_ride.class) end
    d.log('VEHICLE | in | '..cls..' | buttons, triggers and sticks go to the game untouched; our body arms hidden ('..#v256.hid..')')
   else
    for _,c in ipairs(v256.hid) do if valid(c) then pcall(function() c:SetHiddenInGame(false,false) end) end end
    d.log('VEHICLE | out | our body arms back ('..#v256.hid..')')
    v256.hid={}
   end
  end
  if inv and v256.lines<40 and os.clock()>=v256.next then
   v256.next=os.clock()+1;v256.lines=v256.lines+1
   local raw=M.raw_pad_all(os.clock()) -- V336: every controller slot together (see raw_pad_all)
   local sent=shared.afvr_pad_sent or {}
   local speed=nil
   pcall(function() local v=(S.v266_ride and S.v266_ride.vehicle or S.local_pawn):GetVelocity();speed=math.sqrt(v.X*v.X+v.Y*v.Y+v.Z*v.Z) end)
   local aim=nil;pcall(function() aim=vr.get_aim_method() end)
   d.log(string.format('VEHICLE CHECK | controller: left_stick=%s,%s right_stick=%s,%s LT=%s RT=%s buttons=%s | game got: left_stick=%s,%s LT=%s RT=%s buttons=%s | speed_cm_s=%s | aim_method=%s',
    tostring(raw and raw.sThumbLX),tostring(raw and raw.sThumbLY),tostring(raw and raw.sThumbRX),tostring(raw and raw.sThumbRY),tostring(raw and raw.bLeftTrigger),tostring(raw and raw.bRightTrigger),tostring(raw and raw.wButtons),
    tostring(sent.lx),tostring(sent.ly),tostring(sent.lt),tostring(sent.rt),tostring(sent.b),speed and string.format('%.0f',speed) or '?',tostring(aim)))
  end
 end
 -- ---- V266: a steering wheel you hold ------------------------------------------------
 -- "I want to be able to grab the forklift or whatever vehicle wheel and actually steer."
 -- While you ride (S.v266_ride) your hands are still there. Squeeze a GRIP with that hand
 -- at the steering wheel and move the hand round the wheel: the angle goes to the game as
 -- the left stick's left/right (what the game steers with on a controller; the stick itself
 -- still works when no hand is on the wheel, and forward/back stays on the stick).
 -- Where the wheel is: a part or bone of the vehicle with "steer" in its name; if there is
 -- none, a wheel-sized place in front of your chest, fixed to the vehicle. Full lock at
 -- LOCK_DEG of turn; let go and it runs back to the middle.
 -- The log says what was found (VEHICLE STUDY lists the vehicle's parts once per kind).
 local v266={LOCK_DEG=120,REACH_CM=34,DROP_CM=75,BACK_DEG_S=260,wheel=nil,hands={},angle=0,studied={},logs=0,next_log=0,was_down={}}
 -- V336: what the controllers do, all slots together. (The game reads a second controller slot
 -- on some headsets - Steam's own gamepad, always at rest. The log lines took the first slot
 -- they found and so said "stick 0, buttons 0" while the vehicle was doing 7 m/s.)
 function M.raw_pad_all(now)
  local out=nil
  for _,r in pairs(shared.afvr_raw_pad or {}) do
   if type(r)=='table' and now-(r.at or 0)<0.5 then
    out=out or {sThumbLX=0,sThumbLY=0,sThumbRX=0,sThumbRY=0,bLeftTrigger=0,bRightTrigger=0,wButtons=0}
    for _,k in ipairs({'sThumbLX','sThumbLY','sThumbRX','sThumbRY'}) do
     local v=tonumber(r[k]) or 0
     if math.abs(v)>math.abs(out[k]) then out[k]=v end
    end
    out.bLeftTrigger=math.max(out.bLeftTrigger,tonumber(r.bLeftTrigger) or 0)
    out.bRightTrigger=math.max(out.bRightTrigger,tonumber(r.bRightTrigger) or 0)
    out.wButtons=out.wButtons|(math.tointeger(tonumber(r.wButtons) or 0) or 0)
   end
  end
  return out
 end
 function v266.vec(l) return {x=l.X,y=l.Y,z=l.Z} end
 -- V267: the wheel's place, kept per kind of vehicle in the vehicle's own frame (world units):
 -- centre lx,ly,lz; the wheel's axis ax,ay,az (pointing away from the driver); radius r_cm.
 -- Chosen by the player (both grips, see frame) or, until then, a steering part / a place in
 -- front of the chest.
 function v266.local_of(vehicle,p)
  local o,F,R,U=vehicle:K2_GetActorLocation(),vehicle:GetActorForwardVector(),vehicle:GetActorRightVector(),vehicle:GetActorUpVector()
  local dx,dy,dz=p.x-o.X,p.y-o.Y,p.z-o.Z
  return {x=dx*F.X+dy*F.Y+dz*F.Z,y=dx*R.X+dy*R.Y+dz*R.Z,z=dx*U.X+dy*U.Y+dz*U.Z}
 end
 function v266.dir_local(vehicle,v)
  local F,R,U=vehicle:GetActorForwardVector(),vehicle:GetActorRightVector(),vehicle:GetActorUpVector()
  return {x=v.x*F.X+v.y*F.Y+v.z*F.Z,y=v.x*R.X+v.y*R.Y+v.z*R.Z,z=v.x*U.X+v.y*U.Y+v.z*U.Z}
 end
 function v266.world_of(vehicle,l,is_dir)
  local o,F,R,U=vehicle:K2_GetActorLocation(),vehicle:GetActorForwardVector(),vehicle:GetActorRightVector(),vehicle:GetActorUpVector()
  local x=F.X*l.x+R.X*l.y+U.X*l.z
  local y=F.Y*l.x+R.Y*l.y+U.Y*l.z
  local z=F.Z*l.x+R.Z*l.y+U.Z*l.z
  if is_dir then return {x=x,y=y,z=z} end
  return {x=o.X+x,y=o.Y+y,z=o.Z+z}
 end
 function v266.norm(v) local l=math.sqrt(v.x*v.x+v.y*v.y+v.z*v.z);if l<1e-6 then return nil end;return {x=v.x/l,y=v.y/l,z=v.z/l} end
 function v266.cross(a,b) return {x=a.y*b.z-a.z*b.y,y=a.z*b.x-a.x*b.z,z=a.x*b.y-a.y*b.x} end
 -- UE rotator from three axes (x forward, y right, z up)
 function v266.rot(x,y,z)
  local pitch=math.deg(math.atan(x.z,math.sqrt(x.x*x.x+x.y*x.y)))
  local yaw=math.atan(x.y,x.x)
  local sx,sy=-math.sin(yaw),math.cos(yaw)
  local roll=math.deg(math.atan(z.x*sx+z.y*sy,y.x*sx+y.y*sy))
  return {Pitch=pitch,Yaw=math.deg(yaw),Roll=roll}
 end
 -- V268: the three axes of a UE rotator (FRotationMatrix)
 function v266.rot_axes(r)
  local p,y,ro=math.rad(r.Pitch),math.rad(r.Yaw),math.rad(r.Roll)
  local SP,CP,SY,CY,SR,CR=math.sin(p),math.cos(p),math.sin(y),math.cos(y),math.sin(ro),math.cos(ro)
  return {x=CP*CY,y=CP*SY,z=SP},{x=SR*SP*CY-CR*SY,y=SR*SP*SY+CR*CY,z=-SR*CP},{x=-(CR*SP*CY+SR*SY),y=CY*SR-CR*SP*SY,z=CR*CP}
 end
 -- V268: of a bone's three axes, the one that runs most nearly from the driver's head to it
 -- is the steering column (FModel: every vehicle of the game has a "SteeringWheel" bone;
 -- the forklift's lies 37 cm ahead of the seat, 114 cm up, its column tilted 60 deg); signed
 -- to point away from the driver.
 function v266.column(axes,toward)
  local best,bd=nil,-1
  for _,a in ipairs(axes) do
   local d=a.x*toward.x+a.y*toward.y+a.z*toward.z
   if math.abs(d)>bd then bd=math.abs(d);best=d<0 and {x=-a.x,y=-a.y,z=-a.z} or {x=a.x,y=a.y,z=a.z} end
  end
  return best
 end
 -- the wheel's own axes in the vehicle's frame: x = axis (away from the driver), z = its
 -- "top" (the vehicle's up laid into the wheel's plane), y = right
 function v266.axes(place)
  local x=v266.norm({x=place.ax,y=place.ay,z=place.az}) or {x=1,y=0,z=0}
  local up={x=0,y=0,z=1}
  local d=up.x*x.x+up.y*x.y+up.z*x.z
  local z=v266.norm({x=up.x-d*x.x,y=up.y-d*x.y,z=up.z-d*x.z}) or {x=-1,y=0,z=0}
  return x,v266.cross(z,x),z
 end
 -- V341 ("the grip placement for the wheel is about 6 inches below the actual wheel"): the place
 -- was the wheel's BONE. Read in the game's files (SK_Vehicle_Forklift_Skeleton): that bone
 -- stands at 36.9, 0, 114.0 in the forklift, 86 cm from the driver's eyes, and its Y axis
 -- points straight away from them - it is the turning axis, the column. A bone only has to
 -- lie ON that axis; where along it the rim is, the skeleton does not say. Seen in the
 -- headset the rim is about 15 cm higher than the hands were shown, which along this column
 -- (it climbs 0.86 cm per cm) is 17 cm further up it, towards the driver. So the wheel's place
 -- is the bone carried that far up the column. Per kind of vehicle; data.wheel_up[class] (cm)
 -- overrides. Other vehicles: 0 until they have been looked at (their models are needed).
 v266.UP_COLUMN_CM={ABF_Vehicle_Forklift_C=17}
 function v266.up_column(w,k)
  local P=w.place
  if not P or not w.bone then return 0 end
  local own=type(data.wheel_up)=='table' and tonumber(data.wheel_up[w.class]) or nil
  local up=own or v266.UP_COLUMN_CM[w.class] or 0
  if up~=0 then P.lx,P.ly,P.lz=P.lx-P.ax*up*k,P.ly-P.ay*up*k,P.lz-P.az*up*k end
  w.up_column=up
  return up
 end
 v266.RAISE_BELOW_CM=48 -- V270
 v266.SIT_BELOW_CM=38
 function v266.find(vehicle,k)
  local w={vehicle=vehicle}
  local cls=tostring(S.v266_ride and S.v266_ride.class)
  w.class=cls
  local anchor=ensure_head_anchor()
  local h=anchor and v266.vec(anchor:K2_GetComponentLocation()) or v266.vec(vehicle:K2_GetActorLocation())
  local hl=v266.local_of(vehicle,h)
  data.wheel_places=type(data.wheel_places)=='table' and data.wheel_places or {}
  -- V332 ("real steering ... we had a fake wheel floating above the visual one"): the place is
  -- always the game's own wheel now. No place of your own, no lifting it towards your hands.
  local saved=nil
  if type(saved)=='table' and tonumber(saved.lx) and tonumber(saved.ax) then
   w.place={lx=saved.lx,ly=saved.ly,lz=saved.lz,ax=saved.ax,ay=saved.ay,az=saved.az,r_cm=tonumber(saved.r_cm) or 18}
   w.what='your own place (set with both grips)'
   pcall(function()
    local m=peek(vehicle,'Mesh')
    if valid(m) and m.GetBoneIndex then
     local bn=u.fname_from_string('SteeringWheel')
     if (tonumber(m:GetBoneIndex(bn)) or -1)>=0 then w.bone_comp=m;w.bone=bn;w.bone_text='SteeringWheel' end
    end
   end)
  else
   -- a part or bone named for steering (log only lists them; the place is taken from it)
   local names,bones,found={}, {},nil
   local list={}
   pcall(function() list=vehicle:K2_GetComponentsByClass(u.get_class('Class /Script/Engine.MeshComponent')) or {} end)
   for _,c in ipairs(list) do
    if valid(c) then
     local n,asset='?',''
     pcall(function() n=c:get_fname():to_string() end)
     pcall(function() local m=peek(c,'StaticMesh') or peek(c,'SkeletalMeshAsset') or peek(c,'SkeletalMesh');if valid(m) then asset=m:get_fname():to_string() end end)
     names[#names+1]=n..(asset~='' and ('('..asset..')') or '')
     if not found and (n..' '..asset):lower():find('steer',1,true) then pcall(function() found=v266.vec(c:K2_GetComponentLocation()) end);if found then w.what='part '..n end end
     local nb=0
     pcall(function() nb=tonumber(c:GetNumBones()) or 0 end)
     for i=0,math.min(nb,240)-1 do
      local bn=nil
      pcall(function() bn=c:GetBoneName(i) end)
      local text=bn and bn:to_string() or ''
      local low=text:lower()
      if low:find('steer',1,true) or low:find('wheel',1,true) or low:find('handle',1,true) then bones[#bones+1]=text end
      if low:find('steer',1,true) and not w.bone then
       pcall(function() found=v266.vec(c:GetSocketLocation(bn)) end)
       if found then
        w.what='the game\'s steering wheel (bone '..text..' of '..n..')'
        w.bone_comp=c;w.bone=bn;w.bone_text=text
        pcall(function()
         local r=c:GetSocketRotation(bn)
         local toward=v266.norm({x=found.x-h.x,y=found.y-h.y,z=found.z-h.z})
         if toward then
          local ax,ay,az=v266.rot_axes({Pitch=r.Pitch,Yaw=r.Yaw,Roll=r.Roll})
          w.bone_axis=v266.column({ax,ay,az},toward)
         end
        end)
       end
      end
     end
    end
   end
   if not v266.studied[cls] then
    v266.studied[cls]=true
    d.log(('VEHICLE STUDY | '..cls..' | parts: '..table.concat(names,', ')..' | bones named steer/wheel/handle: '..(#bones>0 and table.concat(bones,', ') or 'none')):sub(1,1500))
   end
   local c
   if found then
    c=v266.local_of(vehicle,found)
    -- V270: the game's wheel sits where the SEATED body's hands are. Your own head is often much
    -- higher (playing standing, or a tall play height), so that wheel looked far too low.
    -- When it is more than RAISE_BELOW_CM under your head it is lifted to SIT_BELOW_CM under it.
    local below=(hl.z-c.z)/k
    w.below=below
    if false then -- V332: never lifted (that put the grab place above the wheel you see)
     c.z=hl.z-v266.SIT_BELOW_CM*k
     w.raised=below-v266.SIT_BELOW_CM
     w.what=w.what..string.format(' | raised %.0f cm to your hands (it was %.0f cm under your head)',w.raised,below)
    end
   else c={x=hl.x+40*k,y=hl.y,z=hl.z-32*k};w.what='a place 40 cm in front of and 32 cm below your head (squeeze both grips away from it for 1.2 s to put it between your hands)' end
   local a=w.bone_axis and v266.dir_local(vehicle,w.bone_axis) or v266.norm({x=c.x-hl.x,y=c.y-hl.y,z=c.z-hl.z}) or {x=1,y=0,z=0}
   w.place={lx=c.x,ly=c.y,lz=c.z,ax=a.x,ay=a.y,az=a.z,r_cm=w.bone and 17 or 18}
   pcall(v266.up_column,w,k) -- V341
  end
  d.log(string.format('VEHICLE WHEEL | %s | steering wheel = %s | radius %.0f cm | %s cm under your head',cls,tostring(w.what),w.place.r_cm,w.below and string.format('%.0f',w.below) or '?'))
  return w
 end
 -- V337: the two grips as the headset reports them (the SteamVR / OpenXR "Grip" action)
 function v266.grips()
  local l,r=false,false
  pcall(function()
   local vr=uevr.params.vr
   v266.grip_handle=v266.grip_handle or vr.get_action_handle('/actions/default/in/Grip')
   l=vr.is_action_active(v266.grip_handle,AFVR_HANDS.left_source())==true
   r=vr.is_action_active(v266.grip_handle,AFVR_HANDS.right_source())==true
  end)
  return l,r
 end
 function v266.centre(w)
  if not valid(w.vehicle) then return nil end
  return v266.world_of(w.vehicle,{x=w.place.lx,y=w.place.ly,z=w.place.lz})
 end
 -- V336 ("can't grip wheel at all"): the wheel's column was chosen at the moment the ride
 -- began, from where your head was THEN - still beside the vehicle, climbing in. From there
 -- the bone's sideways axis can look like the column, and the place to grab lay across the
 -- cab instead of towards you. It is chosen again one second into the ride, from your seat.
 function v266.refresh_axis(w,head)
  if not w.bone or not valid(w.bone_comp) or not valid(w.vehicle) then return end
  local found=v266.vec(w.bone_comp:GetSocketLocation(w.bone))
  local r=w.bone_comp:GetSocketRotation(w.bone)
  local toward=v266.norm({x=found.x-head.x,y=found.y-head.y,z=found.z-head.z})
  if not toward then return end
  local ax,ay,az=v266.rot_axes({Pitch=r.Pitch,Yaw=r.Yaw,Roll=r.Roll})
  local col=v266.column({ax,ay,az},toward)
  if not col then return end
  local a=v266.dir_local(w.vehicle,col)
  local c=v266.local_of(w.vehicle,found)
  local P=w.place
  local same=a.x*P.ax+a.y*P.ay+a.z*P.az
  P.lx,P.ly,P.lz,P.ax,P.ay,P.az=c.x,c.y,c.z,a.x,a.y,a.z
  local k=tonumber(mod_value('VR_WorldScale')) or 1
  do -- V341: the rim is up the column from the bone
   local ok,up=pcall(v266.up_column,w,k)
   if ok and (tonumber(up) or 0)~=0 then d.log(string.format('VEHICLE WHEEL | %s | the wheel\'s rim is taken %.0f cm up its column from the bone (where it is seen in the headset)',tostring(w.class),up)) end
  end
  d.log(string.format('VEHICLE WHEEL | seen from your seat: the wheel is %.0f cm from your head (%.0f cm lower) | its column %s | grab it with a grip anywhere between the wheel and your chest',
   math.sqrt((found.x-head.x)^2+(found.y-head.y)^2+(found.z-head.z)^2)/k,(head.z-found.z)/k,
   same>=0.9 and 'as found when you got in' or string.format('was chosen again (it was %.0f degrees off)',math.deg(math.acos(math.max(-1,math.min(1,same)))))))
 end
 -- how far a point is from the line between two points (world units)
 function v266.seg_dist(p,a,b)
  local abx,aby,abz=b.x-a.x,b.y-a.y,b.z-a.z
  local l2=abx*abx+aby*aby+abz*abz
  local t=l2>1e-6 and ((p.x-a.x)*abx+(p.y-a.y)*aby+(p.z-a.z)*abz)/l2 or 0
  t=math.max(0,math.min(1,t))
  local x,y,z=a.x+abx*t-p.x,a.y+aby*t-p.y,a.z+abz*t-p.z
  return math.sqrt(x*x+y*y+z*z)
 end
 -- V336 ("I want the body to be locked forward relative to the vehicle ... When turning, the
 -- body doesn't follow forward. I can be facing left or right after turning the vehicle."):
 -- the game's camera in a vehicle looks where the view was pointed, not where the vehicle
 -- points, so every bend left you facing out of a side window. Now each frame of a ride the
 -- view is turned by exactly what the vehicle turned (added to the game's own view direction
 -- - the same thing UEVR's snap turn and the right stick do). Your head still looks around
 -- freely. Off: data.vehicle_follow=false or shared.afvr_vehicle_follow=false.
 function v266.follow()
  local ride=S.v266_ride
  if not ride or not valid(ride.vehicle) or data.vehicle_follow==false or shared.afvr_vehicle_follow==false then v266.fol=nil;return end
  local yaw=tonumber(ride.vehicle:K2_GetActorRotation().Yaw)
  if not yaw then return end
  local f=v266.fol
  if not f or f.ride~=ride then
   v266.fol={ride=ride,yaw=yaw,carry=0,total=0,told=0}
   d.log('VEHICLE VIEW | your view turns with the vehicle: you keep facing its front through every bend (your head still looks around)')
   return
  end
  local dl=v266.wrap(yaw-f.yaw);f.yaw=yaw
  if dl~=dl or math.abs(dl)>40 then return end -- the vehicle was put somewhere else: not a turn
  f.carry=f.carry+dl
  if math.abs(f.carry)<0.02 then return end
  local pc=uevr.api:get_player_controller(0)
  if not valid(pc) then return end
  local r=pc:GetControlRotation()
  pc:SetControlRotation(u.rotator(r.Pitch,r.Yaw+f.carry,r.Roll))
  f.total=f.total+math.abs(f.carry);f.carry=0
  if f.told<3 and f.total>=90*(f.told+1) then
   f.told=f.told+1
   d.log(string.format('VEHICLE VIEW | turned with the vehicle so far: %.0f degrees',f.total))
  end
 end
 -- the wheel you see: our own parts, fastened to the vehicle; turns with the wheel's angle
 v266.RIM_PARTS=18
 v266.SIDES={{'LEFT','L'},{'RIGHT','R'}}
 function v266.part(tag,r,g,b)
  local c=u.createStaticMeshComponent('StaticMesh /Engine/BasicShapes/Cylinder.Cylinder',{visible=true,collisionEnabled=false,tag=tag})
  if not valid(c) then return nil end
  pcall(V.v89_mark_local_only,c)
  pcall(function() c:SetCollisionEnabled(0,false) end);pcall(function() c:SetCastShadow(false) end);pcall(function() c:SetComponentTickEnabled(false) end)
  pcall(function()
   local base=u.find_required_object('Material /Engine/EngineMaterials/EmissiveMeshMaterial.EmissiveMeshMaterial')
   local m=c:CreateDynamicMaterialInstance(0,base,tag..'_Material')
   local value=u.color_from_rgba(r,g,b,1.0)
   for _,name in ipairs({'Color','BaseColor','EmissiveColor','TintColorAndOpacity'}) do pcall(function() m:SetVectorParameterValue(name,value) end) end
  end)
  return c
 end
 function v266.drop_visual()
  local vis=v266.vis
  v266.vis=nil
  if not vis then return end
  for _,c in ipairs(vis.parts or {}) do if valid(c) then pcall(u.detachAndDestroyComponent,c,true,true) end end
  for _,c in ipairs({vis.spin,vis.root}) do if valid(c) then pcall(u.detachAndDestroyComponent,c,true,true) end end
  if vis.hid and valid(vis.hid.comp) then pcall(function() vis.hid.comp:UnHideBoneByName(vis.hid.bone) end) end
 end
 function v266.set_rel(c,loc,rot,scale)
  c:K2_SetRelativeLocationAndRotation(u.vector(loc.x,loc.y,loc.z),u.rotator(rot.Pitch,rot.Yaw,rot.Roll),false,V.origin_setters:hit_result(),false)
  if scale then pcall(function() c:SetRelativeScale3D(u.vector(scale[1],scale[2],scale[3])) end) end
 end
 function v266.build_visual(w,k)
  v266.drop_visual()
  if data.wheel_show==false then return end
  local vehicle=w.vehicle
  local parent=nil
  pcall(function() parent=vehicle:K2_GetRootComponent() end)
  if not valid(parent) then return end
  local vis={parts={}}
  pcall(function() vis.root=u.create_component_of_class('Class /Script/Engine.SceneComponent',true,u.get_transform(),false,nil,'AbioticVR_V267_WheelRoot') end)
  pcall(function() vis.spin=u.create_component_of_class('Class /Script/Engine.SceneComponent',true,u.get_transform(),false,nil,'AbioticVR_V267_WheelSpin') end)
  if not valid(vis.root) or not valid(vis.spin) then d.log('VEHICLE WHEEL: the wheel you see could not be made');return end
  v266.vis=vis
  local none=u.fname_from_string('None')
  pcall(function() vis.root:K2_AttachTo(parent,none,0,false) end)
  pcall(function() vis.spin:K2_AttachTo(vis.root,none,0,false) end)
  local P=w.place
  local x,y,z=v266.axes(P)
  -- the vehicle's root may be scaled: our parts are given in world units
  local s=1
  pcall(function() local sc=parent:K2_GetComponentScale();s=math.max(0.01,math.abs(sc.X)) end)
  v266.set_rel(vis.root,{x=P.lx/s,y=P.ly/s,z=P.lz/s},v266.rot(x,y,z),{1/s,1/s,1/s})
  local r=P.r_cm*k
  local n=v266.RIM_PARTS
  local seg=2*math.pi*r/n*1.12
  local X={x=1,y=0,z=0}
  for i=0,n-1 do
   local th=2*math.pi*i/n
   local tang={x=0,y=math.cos(th),z=-math.sin(th)}
   local top=i==0
   local c=v266.part('AbioticVR_V267_WheelRim',top and 0.55 or 0.06,top and 0.07 or 0.06,top and 0.05 or 0.07)
   if valid(c) then
    pcall(function() c:K2_AttachTo(vis.spin,none,0,false) end)
    pcall(v266.set_rel,c,{x=0,y=r*math.sin(th),z=r*math.cos(th)},v266.rot(X,v266.cross(tang,X),tang),{0.028*k,0.028*k,seg/100})
    vis.parts[#vis.parts+1]=c
   end
  end
  for _,deg in ipairs({90,270,180}) do
   local th=math.rad(deg)
   local dir={x=0,y=math.sin(th),z=math.cos(th)}
   local c=v266.part('AbioticVR_V267_WheelSpoke',0.09,0.09,0.1)
   if valid(c) then
    pcall(function() c:K2_AttachTo(vis.spin,none,0,false) end)
    pcall(v266.set_rel,c,{x=0,y=dir.y*r/2,z=dir.z*r/2},v266.rot(X,v266.cross(dir,X),dir),{0.02*k,0.02*k,r/100})
    vis.parts[#vis.parts+1]=c
   end
  end
  local hub=v266.part('AbioticVR_V267_WheelHub',0.08,0.08,0.09)
  if valid(hub) then
   pcall(function() hub:K2_AttachTo(vis.spin,none,0,false) end)
   pcall(v266.set_rel,hub,{x=0,y=0,z=0},v266.rot({x=0,y=0,z=-1},{x=0,y=1,z=0},X),{0.09*k,0.09*k,0.035*k})
   vis.parts[#vis.parts+1]=hub
  end
  vis.angle=nil
  -- V268: the game's own steering wheel never turns (the vehicle's mesh has no animation;
  -- FModel: bNoSkeletonUpdate, no anim class). Ours replaces it: the game's is hidden.
  local hid='no'
  if w.bone_comp and valid(w.bone_comp) and data.wheel_hide_game~=false then
   if pcall(function() w.bone_comp:HideBoneByName(w.bone,0) end) then vis.hid={comp=w.bone_comp,bone=w.bone};hid='yes ('..tostring(w.bone_text)..')' end
  end
  d.log(string.format('VEHICLE WHEEL: the wheel you see made | %d parts | radius %.0f cm | game\'s own wheel hidden=%s',#vis.parts,P.r_cm,hid))
 end
 function v266.turn_visual()
  local vis=v266.vis
  if not vis or not valid(vis.spin) then return end
  local a=math.floor(v266.angle*2+0.5)/2
  if vis.angle==a then return end
  vis.angle=a
  local sign=data.wheel_flip==true and -1 or 1
  pcall(v266.set_rel,vis.spin,{x=0,y=0,z=0},{Pitch=0,Yaw=0,Roll=sign*a})
 end

 function v266.hand_angle(hand,centre,head,up)
  local nx,ny,nz=head.x-centre.x,head.y-centre.y,head.z-centre.z
  local nl=math.sqrt(nx*nx+ny*ny+nz*nz)
  if nl<1e-4 then return nil end
  nx,ny,nz=nx/nl,ny/nl,nz/nl
  local ud=up.x*nx+up.y*ny+up.z*nz
  local e1x,e1y,e1z=up.x-ud*nx,up.y-ud*ny,up.z-ud*nz
  local el=math.sqrt(e1x*e1x+e1y*e1y+e1z*e1z)
  if el<1e-4 then return nil end
  e1x,e1y,e1z=e1x/el,e1y/el,e1z/el
  local e2x,e2y,e2z=ny*e1z-nz*e1y,nz*e1x-nx*e1z,nx*e1y-ny*e1x
  local vx,vy,vz=hand.x-centre.x,hand.y-centre.y,hand.z-centre.z
  local a,b=vx*e1x+vy*e1y+vz*e1z,vx*e2x+vy*e2y+vz*e2z
  if a*a+b*b<1e-6 then return nil end
  return math.deg(math.atan(b,a))
 end
 function v266.wrap(deg) deg=(deg+180)%360-180;return deg end
 -- V340 ("grip works now, I want to actually hold the wheel"): the place on the wheel's rim at
 -- an angle round the column, in the vehicle's own frame. The angle is counted exactly as
 -- v266.hand_angle counts it (0 = the rim's top as the driver sees it), so a hand that takes
 -- the wheel at 40 degrees is shown on the rim at 40 degrees. k: world units per cm.
 function v266.rim_local(place,deg,k)
  local ax,_,az=v266.axes(place)
  local nx,ny,nz=-ax.x,-ax.y,-ax.z -- towards the driver
  local ud=az.x*nx+az.y*ny+az.z*nz
  local e1x,e1y,e1z=az.x-ud*nx,az.y-ud*ny,az.z-ud*nz
  local el=math.sqrt(e1x*e1x+e1y*e1y+e1z*e1z)
  if el<1e-4 then return nil end
  e1x,e1y,e1z=e1x/el,e1y/el,e1z/el
  local e2x,e2y,e2z=ny*e1z-nz*e1y,nz*e1x-nx*e1z,nx*e1y-ny*e1x
  local r=(tonumber(place.r_cm) or 17)*(k or 1)
  local c,sn=math.cos(math.rad(deg))*r,math.sin(math.rad(deg))*r
  return {x=place.lx+e1x*c+e2x*sn,y=place.ly+e1y*c+e2y*sn,z=place.lz+e1z*c+e2z*sn}
 end
 -- V266: "Cant turn on watch ... wasnt visible. It was triggering, I can see the hand animation."
 -- Nothing in the 2026-11-23 log says why. So: whenever the game says you are looking at the
 -- watch (IsViewingWristwatch), 0.6 s later the log gets one line with what each watch part
 -- is doing (first 6 times), and if the face you see is still closed while the game says
 -- "viewing", it is opened for as long as the game says so.
 function v266.flags(c)
  if not valid(c) then return 'gone' end
  local out={}
  pcall(function() out[#out+1]='visible='..tostring(c:IsVisible()) end)
  for _,k in ipairs({'bVisible','bHiddenInGame','bRenderInMainPass','bOwnerNoSee','bOnlyOwnerSee'}) do out[#out+1]=k:sub(2)..'='..tostring(peek(c,k)) end
  pcall(function() local s=c:K2_GetComponentScale();out[#out+1]=string.format('scale=%.3f',s.X) end)
  pcall(function() out[#out+1]='on='..tostring(V.component_reads:name(c:GetAttachParent())) end)
  return table.concat(out,' ')
 end
 -- V266: "TVs are not playing their TV animations." Not known why (no TV is in the exported
 -- game files this project has). A study for the next round: the first 3 different TVs you
 -- point at (the game's own "what am I pointing at", read twice a second) are written to
 -- the log once each: their parts, screen materials, the blueprint's own values, and any
 -- media player's state. Reads only; changes nothing. Off: afvr_tv_study=false
 function v266.tv_study(now)
  if shared.afvr_tv_study==false or (v266.tvs or 0)>=3 or now<(v266.tv_next or 0) then return end
  v266.tv_next=now+0.5
  local pawn=S.local_pawn
  if not valid(pawn) then return end
  local a=peek(pawn,'BestInteractable_InteractA')
  if not valid(a) then return end
  local cls='';pcall(function() cls=a:get_class():get_fname():to_string() end)
  if not cls:find('TV',1,true) then return end
  local key=d.key(a)
  v266.tv_seen=v266.tv_seen or {}
  if v266.tv_seen[key] then return end
  v266.tv_seen[key]=true;v266.tvs=(v266.tvs or 0)+1
  local function short(o) local s='?';pcall(function() s=o:get_fname():to_string() end);return s end
  -- its parts
  local parts={}
  pcall(function()
   for _,c in ipairs(a:K2_GetComponentsByClass(u.get_class('Class /Script/Engine.ActorComponent')) or {}) do
    if valid(c) and #parts<40 then
     local line=short(c)..':'..short(c:get_class())
     pcall(function() line=line..' visible='..tostring(c:IsVisible()) end)
     pcall(function() local m=c:GetMaterial(0);if valid(m) then line=line..' material0='..short(m);local base=m:GetBaseMaterial();if valid(base) then line=line..'<'..short(base)..'>' end end end)
     pcall(function() if c.IsPlaying then line=line..' playing='..tostring(c:IsPlaying()) end end)
     parts[#parts+1]=line
    end
   end
  end)
  d.log(('TV STUDY '..v266.tvs..' | '..cls..' | parts: '..table.concat(parts,' ; ')):sub(1,1800))
  -- the blueprint's own values (this class and the classes above it that are not the engine's)
  local values={}
  pcall(function()
   local c=a:get_class()
   local depth=0
   while c~=nil and depth<4 do
    local cn=short(c)
    if cn=='Actor' or cn=='Object' then break end
    local f=c:get_child_properties()
    local count=0
    while f~=nil and count<120 do
     count=count+1
     local name=f:get_fname():to_string()
     local kind='?';pcall(function() kind=f:get_class():get_fname():to_string() end)
     local v=nil
     if kind=='BoolProperty' or kind=='FloatProperty' or kind=='DoubleProperty' or kind=='IntProperty' or kind=='ByteProperty' or kind=='EnumProperty' or kind=='NameProperty' or kind=='StrProperty' then
      v=tostring(peek(a,name))
     elseif kind=='ObjectProperty' then
      local o=peek(a,name)
      v=valid(o) and (short(o)..':'..short(o:get_class())) or 'none'
      if valid(o) then
       pcall(function() if o.IsPlaying then v=v..' playing='..tostring(o:IsPlaying()) end end)
       pcall(function() if o.GetRate then v=v..' rate='..tostring(o:GetRate()) end end)
       pcall(function() if o.IsLooping then v=v..' looping='..tostring(o:IsLooping()) end end)
       pcall(function() if o.IsPaused then v=v..' paused='..tostring(o:IsPaused()) end end)
      end
     end
     if v~=nil and #values<90 then values[#values+1]=name..'='..v end
     f=f:get_next()
    end
    c=c:get_super_struct();depth=depth+1
   end
  end)
  d.log(('TV STUDY '..v266.tvs..' | values: '..(#values>0 and table.concat(values,' ; ') or 'could not be read')):sub(1,1900))
 end
 function v266.watch_frame(now)
  if now<(v266.watch_next or 0) then return end
  v266.watch_next=now+0.1
  local pawn=S.local_pawn
  if not valid(pawn) or S.transition_active==true then return end
  local viewing=peek(pawn,'IsViewingWristwatch')==true
  local proxy=V.watch_proxy
  -- V335 ("turn on watch when I look at it"): the face comes on when you LOOK at the watch -
  -- it is within 75 cm, where a watch is read (V343: up to 28 degrees to the side, 18 above to 52
  -- below the middle of your view; V335 wanted it within 21 degrees of the middle, which a watch
  -- held up to be read almost never is) and its face is turned towards you (not seen edge-on, as
  -- when the hand holds a gun's front grip) - for a third of a second. It goes off 0.8 s after you look away. Only with
  -- the watch face set to "Native game toggle"; "Always ON / OFF" stay as chosen.
  -- Off: data.watch_look=false.
  do
   local seen=false
   local p=proxy and proxy.current or nil
   if data.watch_look~=false and shared.afvr_watch_look~=false and p and valid(p.face) and (proxy.mode=='native' or v266.gaze_on or v266.watch_forced) then
    pcall(function()
     local anchor=ensure_head_anchor()
     local hl=anchor:K2_GetComponentLocation()
     local wl=p.face:K2_GetComponentLocation()
     local k=tonumber(mod_value('VR_WorldScale')) or 1
     local dx,dy,dz=wl.X-hl.X,wl.Y-hl.Y,wl.Z-hl.Z
     local far=math.sqrt(dx*dx+dy*dy+dz*dz)
     if far>1 and far/k<=watch_lib.LOOK.far_cm then
      -- V343: the rule is in libs/abiotic_watch_proxy.lua (a watch is read with the eyes turned down)
      local ok,_,side,up,square=watch_lib.looked_at(dx,dy,dz,anchor:GetForwardVector(),anchor:GetRightVector(),anchor:GetUpVector(),p.face:GetForwardVector(),v266.gaze_on)
      seen=ok==true
      v266.gaze_far=far/k
      -- held up close and turned to you, yet not counted: said in the log (first 4 times), with the angles
      local K=watch_lib.LOOK.keep
      if not seen and not v266.gaze_on and far/k<=40 and side<=K.side and up<=K.up and up>=-K.down then
       v266.gaze_near=v266.gaze_near or now
       if now-v266.gaze_near>=1.5 and (v266.gaze_miss_logs or 0)<4 then
        v266.gaze_miss_logs=(v266.gaze_miss_logs or 0)+1;v266.gaze_near=now+30
        d.log(string.format('WATCH LOOK: the watch is held up %.0f cm away but is not counted as looked at | %.0f deg to the side, %.0f deg %s the middle of your view | its face turned to you %.2f (needs %.2f)',far/k,side,math.abs(up),up<0 and 'below' or 'above',square,watch_lib.LOOK.square))
       end
      else v266.gaze_near=nil end
     else v266.gaze_near=nil end
    end)
   end
   if seen then
    v266.gaze_lost=nil
    v266.gaze_since=v266.gaze_since or now
    if not v266.gaze_on and now-v266.gaze_since>=0.3 then
     v266.gaze_on=true
     shared.afvr_watch_force=true
     pcall(function() proxy:set_face_mode('on') end)
     v266.gaze_times=(v266.gaze_times or 0)+1
     if v266.gaze_times<=6 then d.log(string.format('WATCH LOOK: on (you looked at it, %.0f cm away) | times=%d',v266.gaze_far or 0,v266.gaze_times)) end
    end
   else
    v266.gaze_since=nil
    if v266.gaze_on then
     v266.gaze_lost=v266.gaze_lost or now
     if now-v266.gaze_lost>=0.8 then
      v266.gaze_on=false;v266.gaze_lost=nil
      if not v266.watch_forced then
       shared.afvr_watch_force=false
       pcall(function() proxy:set_face_mode('native') end)
      end
      if (v266.gaze_times or 0)<=6 then d.log('WATCH LOOK: off (you looked away)') end
     end
    end
   end
  end
  if viewing~=v266.viewing then
   v266.viewing=viewing
   v266.watch_at=viewing and now+0.6 or nil
   if not viewing and v266.watch_forced and proxy then
    v266.watch_forced=false
    if not v266.gaze_on then -- V335: still looked at: it stays on
     shared.afvr_watch_force=false
     pcall(function() proxy:set_face_mode('native') end)
    end
   end
  end
  if not (viewing and v266.watch_at and now>=v266.watch_at) then return end
  v266.watch_at=nil
  local p=proxy and proxy.current or nil
  local open=p and p.face_open==true
  if (v266.watch_logs or 0)<6 then
   v266.watch_logs=(v266.watch_logs or 0)+1
   local far='?'
   pcall(function()
    local a=p.body:K2_GetComponentLocation();local b=M.controllers_lib.getController(left,true):K2_GetComponentLocation()
    far=string.format('%.0f',math.sqrt((a.X-b.X)^2+(a.Y-b.Y)^2+(a.Z-b.Z)^2)/(tonumber(mod_value('VR_WorldScale')) or 1))
   end)
   d.log('WATCH CHECK | the game says you are looking at the watch | face you see open='..tostring(open)..' | mode='..tostring(proxy and proxy.mode)..' | watch you see to left controller cm='..far
    ..' | shown body: '..v266.flags(p and p.body)..' | shown face: '..v266.flags(p and p.face)
    ..' | game body: '..v266.flags(S.watch)..' | game face: '..v266.flags(S.watch_widget))
  end
  if p and not open and (proxy.mode=='native' or v266.gaze_on) and data.watch_force~=false then
   v266.watch_forced=true;shared.afvr_watch_force=true
   pcall(function() proxy:set_face_mode('on') end)
   v266.watch_forces=(v266.watch_forces or 0)+1
   if v266.watch_forces<=4 then d.log('WATCH CHECK: the face was still closed while the game says "viewing"; opened until you stop | times='..v266.watch_forces) end
  end
 end
 function v266.release_all(why)
  if v266.wheel or next(v266.hands) or v266.vis then
   v266.drop_visual()
   v266.wheel=nil;v266.hands={};v266.angle=0;v266.placing=nil;shared.afvr_wheel=nil;shared.afvr_wheel_hold=nil
  end
 end
 -- V267: put the wheel between your hands. Both grips held for PLACE_S with neither hand at
 -- the wheel: the middle between the hands becomes its centre, half their distance its
 -- radius (10-30 cm), facing you. Kept for that kind of vehicle.
 v266.PLACE_S=1.2
 function v266.set_place(w,lp,rp,head,k)
  local c={x=(lp.x+rp.x)/2,y=(lp.y+rp.y)/2,z=(lp.z+rp.z)/2}
  local dist=math.sqrt((lp.x-rp.x)^2+(lp.y-rp.y)^2+(lp.z-rp.z)^2)/k
  local r_cm=math.max(10,math.min(30,dist/2))
  local a=v266.norm({x=c.x-head.x,y=c.y-head.y,z=c.z-head.z}) or {x=1,y=0,z=0}
  local cl=v266.local_of(w.vehicle,c)
  local al=v266.dir_local(w.vehicle,a)
  w.place={lx=cl.x,ly=cl.y,lz=cl.z,ax=al.x,ay=al.y,az=al.z,r_cm=r_cm}
  w.what='your own place (set with both grips)'
  data.wheel_places=type(data.wheel_places)=='table' and data.wheel_places or {}
  data.wheel_places[w.class]={lx=cl.x,ly=cl.y,lz=cl.z,ax=al.x,ay=al.y,az=al.z,r_cm=r_cm}
  save()
  return r_cm
 end
 -- V270: what the vehicle itself is doing, twice a second while you sit in it and the stick or a
 -- trigger is used (and once a second for 3 s after): does the vehicle really move, does your
 -- view move with it, and what the game's drive parts say (frozen / driveable / physics on /
 -- throttle / brake / handbrake / gear / speed). Reads only. Max 120 lines a ride.
 -- V271: UEVR's "roomscale movement" (VR_RoomscaleMovement, on in this profile) moves the
 -- pawn you control to follow your head every frame. In a vehicle that pawn is the vehicle:
 -- the V270 drive check showed the forklift's own speed at 1-8 m/s while the vehicle moved
 -- 0-7 cm per half second - it was put back under your head every frame. While you sit in a
 -- vehicle the setting is switched off and switched back on when you get out. If the game
 -- closes during a ride it is switched back on at the next start (data.roomscale_restore).
 v266.rs={}
 function v266.roomscale_pause(now)
  local riding=S.v266_ride~=nil or (shared.afvr_in_vehicle==true)
  local rs=v266.rs
  if rs.boot==nil then
   rs.boot=true
   if data.roomscale_restore==true then
    pcall(vr.set_mod_value,'VR_RoomscaleMovement','true');data.roomscale_restore=nil;save()
    d.log('VEHICLE ROOMSCALE: switched back on (the game closed during a ride last time)')
   end
  end
  if riding and not rs.off then
   if data.vehicle_roomscale_off==false then return end
   local was=mod_value('VR_RoomscaleMovement')
   if was=='true' or was=='1' then
    local ok=pcall(vr.set_mod_value,'VR_RoomscaleMovement','false')
    rs.off=ok;rs.at=now
    if ok then data.roomscale_restore=true;save() end
    d.log('VEHICLE ROOMSCALE: off while you drive (UEVR moved the vehicle back under your head every frame) | ok='..tostring(ok))
   else rs.off=false;rs.skip=true end
  elseif not riding and (rs.off or rs.skip) then
   if rs.off then
    local ok=pcall(vr.set_mod_value,'VR_RoomscaleMovement','true')
    data.roomscale_restore=nil;save()
    d.log('VEHICLE ROOMSCALE: back on (out of the vehicle) | ok='..tostring(ok))
   end
   rs.off=nil;rs.skip=nil
  end
 end
 v266.drive={lines=0,next=0,quiet_until=0}
 function v266.drive_check(now)
  local ride=S.v266_ride
  local dv=v266.drive
  if not ride or not valid(ride.vehicle) then dv.ride=nil;return end
  if dv.ride~=ride then dv.ride=ride;dv.lines=0;dv.last=nil;dv.first_done=false end
  if dv.lines>=120 or now<dv.next then return end
  local raw=M.raw_pad_all(now)
  local using=raw and (math.abs(tonumber(raw.sThumbLX) or 0)>6000 or math.abs(tonumber(raw.sThumbLY) or 0)>6000 or (tonumber(raw.bLeftTrigger) or 0)>30 or (tonumber(raw.bRightTrigger) or 0)>30)
  if using then dv.quiet_until=now+3 end
  if dv.first_done and now>dv.quiet_until then return end
  dv.next=now+(using and 0.5 or 1)
  local v=ride.vehicle
  local function at(o) local ok,l=pcall(function() return o:K2_GetActorLocation() end);if ok and l then return {x=l.X,y=l.Y,z=l.Z} end end
  local function cm(a,b) if not a or not b then return '?' end;return string.format('%.0f',math.sqrt((a.x-b.x)^2+(a.y-b.y)^2+(a.z-b.z)^2)) end
  local vp,cp=at(v),at(ride.character)
  local hp=nil
  pcall(function() local a=ensure_head_anchor();if valid(a) then hp=v266.vec(a:K2_GetComponentLocation()) end end)
  local camp=nil
  pcall(function() local pc=v.Controller;local l=pc.PlayerCameraManager:GetCameraLocation();camp={x=l.X,y=l.Y,z=l.Z} end)
  local last=dv.last or {}
  local function val(f) local ok,r=pcall(f);if ok and r~=nil then if type(r)=='number' then return string.format('%.2f',r) end;return tostring(r) end;return '?' end
  local mc=nil;pcall(function() mc=v.VehicleMovementComponent or peek(v,'VehicleMovementComponent') end)
  local mesh=nil;pcall(function() mesh=v.Mesh end)
  dv.lines=dv.lines+1;dv.first_done=true
  d.log(string.format('VEHICLE DRIVE | stick=%s,%s LT=%s RT=%s | moved_cm: vehicle=%s seat_body=%s your_head=%s game_camera=%s | frozen=%s driveable=%s physics=%s | throttle=%s brake=%s handbrake=%s gear=%s fwd_speed=%s engine_rpm=%s | seat_body_to_vehicle_cm=%s collision=%s fastened_to=%s',
   tostring(raw and raw.sThumbLX),tostring(raw and raw.sThumbLY),tostring(raw and raw.bLeftTrigger),tostring(raw and raw.bRightTrigger),
   cm(vp,last.v),cm(cp,last.c),cm(hp,last.h),cm(camp,last.cam),
   val(function() return v.FreezeVehicle end),val(function() return v.VehicleDriveable end),val(function() return mesh:IsSimulatingPhysics(u.fname_from_string('None')) end),
   val(function() return mc:GetThrottleInput() end),val(function() return mc:GetBrakeInput() end),val(function() return mc:GetHandbrakeInput() end),
   val(function() return mc:GetCurrentGear() end),val(function() return mc:GetForwardSpeed() end),val(function() return mc:GetEngineRotationSpeed() end),
   cm(vp,cp),val(function() return ride.character.CapsuleComponent:GetCollisionEnabled() end),
   val(function() local r=ride.character:K2_GetRootComponent();local pr=r.AttachParent;return pr:get_fname():to_string()..'@'..pr:GetOwner():get_class():get_fname():to_string() end)))
  dv.last={v=vp,c=cp,h=hp,cam=camp}
 end
 function v266.frame(dt)
  local ride=S.v266_ride
  if not ride or data.wheel_real==false or shared.afvr_real_wheel==false or not valid(ride.vehicle) then v266.release_all();return end
  local now=os.clock()
  local k=tonumber(mod_value('VR_WorldScale')) or 1
  if not v266.wheel or v266.wheel.vehicle~=ride.vehicle then
   v266.release_all()
   v266.wheel=v266.find(ride.vehicle,k)
   -- V332: nothing is drawn and the game's own wheel is never hidden
  end
  local w=v266.wheel
  local anchor=ensure_head_anchor()
  if not anchor then return end
  local head=v266.vec(anchor:K2_GetComponentLocation())
  if not w.seated and now-(tonumber(ride.at) or 0)>=1.0 then w.seated=true;pcall(v266.refresh_axis,w,head) end
  local centre=v266.centre(w)
  if not centre then return end
  local chest={x=head.x,y=head.y,z=head.z-25*k}
  local ax,_,az=v266.axes(w.place)
  local axis=v266.world_of(w.vehicle,ax,true)
  local up=v266.world_of(w.vehicle,az,true)
  local eye={x=centre.x-axis.x*50,y=centre.y-axis.y*50,z=centre.z-axis.z*50} -- seen from the driver's side
  local reach=math.max(22,w.place.r_cm+14)
  local buttons=0
  for _,r in pairs(shared.afvr_raw_pad or {}) do if type(r)=='table' and now-(r.at or 0)<0.5 then buttons=buttons|(tonumber(r.wButtons) or 0) end end
  -- V337 ("still no grabbing the wheel"): the grips were read from the gamepad the game sees.
  -- In the 2026-12-09 session the RIGHT grip was squeezed eight times in the vehicle (the
  -- holsters, which ask the headset itself, logged each one) and not one of them showed
  -- there; the left one showed once and was lost again at once. The grips are now asked of
  -- the headset, the same way the holsters ask.
  do
   local gl,gr=v266.grips()
   if gl then buttons=buttons|0x0100 end
   if gr then buttons=buttons|0x0200 end
  end
  local mask,held,sum=0,0,0
  local pos,near={}, {}
  local both=(buttons&0x0100)~=0 and (buttons&0x0200)~=0
  for _,side in ipairs({{hand=left,bit=0x0100,name='LEFT'},{hand=right,bit=0x0200,name='RIGHT'}}) do
   local c=M.controllers_lib.getController(side.hand,true)
   local st=v266.hands[side.name]
   if valid(c) then
    local p=v266.vec(c:K2_GetComponentLocation())
    pos[side.name]=p
    local far=math.sqrt((p.x-centre.x)^2+(p.y-centre.y)^2+(p.z-centre.z)^2)/k
    -- V332: the wheel sits where the SEATED body's hands are; standing up in the room your hands
    -- are above it. A hand counts as "at the wheel" anywhere on the wheel's own column: within
    -- reach of the column's line, from a little behind the wheel to 70 cm up the column
    -- towards you. The angle round the column is the same wherever on it the hand is.
    local vx,vy,vz=p.x-centre.x,p.y-centre.y,p.z-centre.z
    local up_col=-(vx*axis.x+vy*axis.y+vz*axis.z)/k -- cm towards the driver, along the column
    local side_cm=math.sqrt(math.max(0,far*far-up_col*up_col))
    -- V336: and anywhere within 30 cm of the straight line from the wheel to your chest, or
    -- within 38 cm of the wheel itself - whatever the column was taken to be
    local line_cm=v266.seg_dist(p,centre,chest)/k
    -- V337: 30 -> 45 cm (the one squeeze the log caught was a hand held where a real wheel
    -- would be, 33 cm from that line)
    local at_wheel=(side_cm<=reach and up_col>=-12 and up_col<=70) or line_cm<=45 or far<=45
    local still_on=(side_cm<=v266.DROP_CM and up_col>=-25 and up_col<=95) or line_cm<=90
    near[side.name]=at_wheel
    -- V267: a grip at the wheel is never the game's (no radial menu, nothing else)
    if at_wheel or st then mask=mask|side.bit end
    local down=(buttons&side.bit)~=0
    local a=v266.hand_angle(p,centre,eye,up)
    if st and (not down or not still_on or not a) then
     v266.hands[side.name]=nil;st=nil
     pcall(V.pulse_haptic,side.hand,0.02,120.0,0.4,'menu')
    elseif not st and down and a and at_wheel and not v266.placing then
     st={last=a,rim0=a,w0=v266.angle};v266.hands[side.name]=st -- V340: where on the rim it was taken
     v266.grabs=(v266.grabs or 0)+1
     pcall(V.pulse_haptic,side.hand,0.04,190.0,0.8,'menu')
     if v266.grabs<=8 then d.log(string.format('VEHICLE WHEEL: %s hand on the wheel | %.0f cm from the column, %.0f cm up it from the wheel | times=%d',side.name,side_cm,up_col,v266.grabs)) end
    elseif not st and down and not v266.was_down[side.name] and (v266.miss_logs or 0)<12 then
     -- V336: a grip squeezed that took nothing: the numbers, so the next log says why
     v266.miss_logs=(v266.miss_logs or 0)+1
     d.log(string.format('VEHICLE WHEEL: %s grip squeezed, wheel not taken | the hand is %.0f cm from the wheel, %.0f cm from the line wheel-to-chest, %.0f cm from the column and %.0f cm up it | angle=%s | (it is taken within 45 cm of that line)',
      side.name,far,line_cm,side_cm,up_col,tostring(a and string.format('%.0f',a))))
    end
    v266.was_down[side.name]=down
    if st then
     sum=sum+v266.wrap(a-st.last);st.last=a
     held=held+1
    end
   else
    if st then v266.hands[side.name]=nil end
    if (buttons&side.bit)~=0 and not v266.was_down[side.name] and (v266.nohand_logs or 0)<4 then
     v266.nohand_logs=(v266.nohand_logs or 0)+1
     d.log('VEHICLE WHEEL: '..side.name..' grip squeezed, but that hand\'s controller has no place in the game just now (nothing can be taken)')
    end
    v266.was_down[side.name]=(buttons&side.bit)~=0
   end
  end
  -- both grips away from the wheel: placing it between the hands
  if false and both and held==0 and pos.LEFT and pos.RIGHT and not near.LEFT and not near.RIGHT then -- V332: no placing
   mask=mask|0x0300
   if not v266.placing then v266.placing={at=now,ticks=0} end
   local e=now-v266.placing.at
   local tick=math.floor(e/0.3)
   if tick>v266.placing.ticks and not v266.placing.done then
    v266.placing.ticks=tick
    pcall(V.pulse_haptic,left,0.015,150.0,0.3,'menu');pcall(V.pulse_haptic,right,0.015,150.0,0.3,'menu')
   end
   if e>=v266.PLACE_S and not v266.placing.done then
    v266.placing.done=true
    local r_cm=v266.set_place(w,pos.LEFT,pos.RIGHT,head,k)
    v266.angle=0
    pcall(v266.build_visual,w,k)
    pcall(V.pulse_haptic,left,0.08,220.0,1.0,'menu');pcall(V.pulse_haptic,right,0.08,220.0,1.0,'menu')
    d.log(string.format('VEHICLE WHEEL: placed between your hands for %s | radius %.0f cm (kept for this kind of vehicle)',w.class,r_cm))
   end
  elseif v266.placing then
   if both then mask=mask|0x0300 end
   if not both then v266.placing=nil end
  end
  local before=v266.angle
  if held>0 then
   v266.angle=math.max(-v266.LOCK_DEG,math.min(v266.LOCK_DEG,v266.angle+sum/held))
   if math.floor(v266.angle/15)~=math.floor(before/15) then
    for name,_ in pairs(v266.hands) do pcall(V.pulse_haptic,name=='LEFT' and left or right,0.012,160.0,0.35,'menu') end
   end
  elseif v266.angle~=0 then
   local step=v266.BACK_DEG_S*math.max(0.001,math.min(0.1,tonumber(dt) or 0.011))
   v266.angle=math.abs(v266.angle)<=step and 0 or (v266.angle-step*(v266.angle>0 and 1 or -1))
  end
  pcall(v266.turn_visual)
  if held>0 or v266.angle~=0 or mask~=0 then
   -- V340: held = a hand is on the wheel (then the triggers are gas and reverse, hands script)
   shared.afvr_wheel={x=(held>0 or v266.angle~=0) and v266.angle/v266.LOCK_DEG*32767 or nil,mask=mask,at=now,held=held>0}
  else
   shared.afvr_wheel=nil
  end
  -- V340: a hand that holds the wheel is SHOWN on its rim, where it took it, and goes round
  -- with the wheel. The place is given in the vehicle's own frame; the hands script puts the
  -- hand there with the vehicle as it stands at that moment (a place in the world would be a
  -- frame old, and at speed the hand would trail behind the wheel).
  if held>0 then
   local hold=shared.afvr_wheel_hold
   if type(hold)~='table' or hold.vehicle~=w.vehicle then hold={vehicle=w.vehicle};shared.afvr_wheel_hold=hold end
   for _,key in ipairs(v266.SIDES) do
    local st=v266.hands[key[1]]
    local e=nil
    if st and st.rim0 then
     local l=v266.rim_local(w.place,st.rim0+(v266.angle-st.w0),k)
     if l then e=hold[key[2]] or {};e.x,e.y,e.z,e.at=l.x,l.y,l.z,now end
    end
    hold[key[2]]=e
   end
   if not v266.hold_told then
    v266.hold_told=true
    d.log('VEHICLE WHEEL: a hand that holds the wheel is shown on its rim and goes round with it; while held, RIGHT trigger = gas, LEFT trigger = reverse')
   end
  elseif shared.afvr_wheel_hold~=nil then
   shared.afvr_wheel_hold=nil
  end
  local yaw=nil;pcall(function() yaw=ride.vehicle:K2_GetActorRotation().Yaw end)
  if held>0 and now>=v266.next_log and v266.logs<30 and yaw and v266.yaw_was then
   v266.logs=v266.logs+1;v266.next_log=now+1
   d.log(string.format('VEHICLE WHEEL | wheel_deg=%.0f | sent_to_game_left_right=%.2f | vehicle_turned_deg_last_second=%.0f | hands=%d',
    v266.angle,v266.angle/v266.LOCK_DEG,v266.wrap(yaw-v266.yaw_was),held))
  end
  if now>=(v266.yaw_at or 0) then v266.yaw_at=now+1;v266.yaw_was=yaw end
 end
 local v120={up=false,ups=0,game_yes=0,game_no=0,checked=false,jumps=0,jump_logs=0,last_off=nil,vec=nil,quat=nil}
 -- V269: "a hit was blocked". The shield blueprint (Item_Shield_ParentBP, FModel) answers a
 -- block with Local_DamageBlockedByWeapon -> PlayFirstPersonMontage(Anim_FP_Shield_Impact_Montage)
 -- on the game's arms; that montage being the one playing is the sure sign. RecentlyBlocked
 -- (the arms animation's own flag, V260) is still read too. The montage is asked at most
 -- 10 times a second.
 function v120.block_seen(now)
  local anim=nil
  pcall(function() anim=S.fp_arms:GetAnimInstance() end)
  if not valid(anim) then return false end
  local hit=nil
  pcall(function() hit=peek(anim,'RecentlyBlocked') end)
  if hit==true or (type(hit)=='number' and hit>0) then return true end
  if now<(v120.montage_at or 0) then return v120.montage_hit==true end
  v120.montage_at=now+0.1
  local name=''
  pcall(function()
   local m=anim:GetCurrentActiveMontage()
   if valid(m) then name=m:get_fname():to_string() end
  end)
  v120.montage_hit=name:find('Shield_Impact',1,true)~=nil
  return v120.montage_hit
 end
 function v120.shield_frame()
  -- V121: shields are GEAR in this game (Gear_ShieldBP / ShieldComponent_FP), not the held item
  -- V259: a shield that is not shown on the arm is not raised by where the left hand is
  -- (LEFT trigger stays yours: block or throw with it yourself)
  if data.shield.left_hand==false then
   v120.up=false
   -- V260: felt in the left hand when the game says a hit was blocked (asked 10 times a
   -- second, only while a shield is worn and LEFT trigger is held)
   local now=os.clock()
   if now>=(v120.feel_at or 0) then
    v120.feel_at=now+0.1
    local held=(now-(v103.lt_at or -10)<=0.25) and (v103.lt_value or 0)>0.4
    if held and valid(S.fp_arms) and v120.has_shield() and not shared.afvr_in_vehicle then
     local hit=v120.block_seen(now)
     if hit and not v120.feel_hit then
      v120.feel_blocks=(v120.feel_blocks or 0)+1
      v120.guard_buzz(0.14,90,1.0)
      if v120.feel_blocks<=6 then d.log('SHIELD blocked a hit (LEFT trigger held) | blocks='..v120.feel_blocks) end
     end
     v120.feel_hit=hit
    else v120.feel_hit=false end
   end
   return
  end
  if data.shield.block==false or not v120.has_shield() or v103.menu or v94.pc_open or S.vr_pointer_active==true or (S.held_category=='ranged' and v120.game_out~=true)
   or not valid(S.local_pawn) then v120.up=false;return end -- V204: a gun only stops blocking when the game has put the shield away for it
  -- V203: physical blocking (the plate must really be between you and the threat).
  -- The old "left hand in front of you" rule below is used only when it is
  -- switched off, or the shield's shape could not be read.
  if data.shield.physical~=false and v120.guard_frame() then return end
  local pose=v103.room_pose()
  v120.vec=v120.vec or UEVR_Vector3f.new();v120.quat=v120.quat or UEVR_Quaternionf.new()
  vr.get_pose(AFVR_HANDS.left_index(),v120.vec,v120.quat)
  local h=pose.head;local f=ui_place_lib.rotate(pose.head_rotation,{x=0,y=0,z=-1})
  local n=math.sqrt(f.x*f.x+f.z*f.z);if n<0.05 then return end
  local rx,ry,rz=v120.vec.x-h.x,v120.vec.y-h.y,v120.vec.z-h.z
  local ahead=(rx*f.x+rz*f.z)/n   -- metres in front of the head
  local below=-ry                 -- metres below the head
  local was=v120.up
  -- Up: the left hand well in front of you, above the waist. Down again with a margin.
  if was then v120.up=ahead>=0.15 and below<=0.65 else v120.up=ahead>=0.22 and below<=0.55 end
  if v120.up and not was then v120.ups=v120.ups+1;v120.up_at=os.clock();v120.checked=false end
  -- Does the game agree it is blocking? (checked once per raise, after a moment)
  if v120.up and not v120.checked and os.clock()-(v120.up_at or 0)>0.4 then
   v120.checked=true
   local blocking=nil
   pcall(function() local a=S.fp_arms:GetAnimInstance();blocking=peek(a,'ShieldBlocking') end)
   if blocking~=true then local h=peek(S.local_pawn,'ShieldHeld');if h==true then blocking=true end end
   if blocking==true then v120.game_yes=v120.game_yes+1 else v120.game_no=v120.game_no+1 end
   if v120.game_yes+v120.game_no<=8 then
    d.log(string.format('SHIELD raised | block button held=left trigger | game_says_blocking=%s | in_front_m=%.2f | below_head_m=%.2f',tostring(blocking),ahead,below))
   end
  end
 end
 -- ---- V203: physical shield blocking -------------------------------------------
 -- Numbers in libs/abiotic_shield_guard.lua. Here: where the plate is (the shield
 -- copy on your left arm), where you are (the head anchor), where enemies are.
 -- 20 checks a second, and only while a shield is worn. The game's own block is
 -- what stops the damage (its sounds and effects too): this decides WHEN it is held.
 v120.g={st={},list={},seen={},seen_n=0,logs=0,blocks=0,by_enemy=0,by_front=0}
 function v120.guard_box(m)
  if m.box~=nil then return m.box end
  m.box=false
  for _,c in ipairs({m.proxy,m.game and m.game[1],m.game and m.game[2]}) do
   if valid(c) then
    for _,name in ipairs({'StaticMesh','SkeletalMeshAsset','SkinnedAsset','SkeletalMesh'}) do
     local ok,b=pcall(function() return c[name]:GetBounds() end)
     if ok and b and b.BoxExtent and (b.BoxExtent.X+b.BoxExtent.Y+b.BoxExtent.Z)>1 then
      m.box={origin={X=b.Origin.X,Y=b.Origin.Y,Z=b.Origin.Z},extent={X=b.BoxExtent.X,Y=b.BoxExtent.Y,Z=b.BoxExtent.Z}}
      d.log(string.format('SHIELD plate | model_box_half_size=%.1f,%.1f,%.1f | centre=%.1f,%.1f,%.1f | read_from=%s',
       b.BoxExtent.X,b.BoxExtent.Y,b.BoxExtent.Z,b.Origin.X,b.Origin.Y,b.Origin.Z,name))
      return m.box
     end
    end
   end
  end
  d.log('SHIELD plate: the shield model size could not be read - the old "left hand in front" rule is used')
  return false
 end
 function v120.guard_threats(now,pawn,head)
  local g=v120.g;local GL=M.guard_lib
  if now>=(g.list_at or 0) then
   g.list_at=now+1.0
   local list={}
   pcall(function()
    g.cls=g.cls or u.get_class('Class /Script/Engine.Character')
    local mine='';pcall(function() mine=pawn:get_class():get_fname():to_string() end)
    for _,a in ipairs(UEVR_UObjectHook.get_objects_by_class(g.cls,false) or {}) do
     if valid(a) and a~=pawn then
      local cn='?';pcall(function() cn=a:get_class():get_fname():to_string() end)
      local dead=false
      if cn==mine then dead=true      -- other players are not threats
      else for _,k in ipairs({'IsDead','bIsDead','Dead'}) do if peek(a,k)==true then dead=true;break end end end
      if not dead then
       local l=nil;pcall(function() l=a:K2_GetActorLocation() end)
       if l then
        local dx,dy,dz=l.X-head.X,l.Y-head.Y,l.Z-head.Z;local d2=dx*dx+dy*dy+dz*dz
        if d2<=GL.RANGE*GL.RANGE then
         list[#list+1]={a=a,X=l.X,Y=l.Y,Z=l.Z,d2=d2}
         if not g.seen[cn] and g.seen_n<14 then g.seen[cn]=true;g.seen_n=g.seen_n+1;d.log(string.format('SHIELD sees a possible attacker | %s | %.0f cm away',cn,math.sqrt(d2))) end
        end
       end
      end
     end
    end
   end)
   table.sort(list,function(x,y) return x.d2<y.d2 end)
   for i=#list,9,-1 do list[i]=nil end
   g.list=list
  else
   -- between listings only the nearest few are followed
   for i=1,math.min(4,#g.list) do
    local e=g.list[i]
    if valid(e.a) then pcall(function() local l=e.a:K2_GetActorLocation();e.X,e.Y,e.Z=l.X,l.Y,l.Z end) end
   end
  end
  return g.list
 end
 function v120.guard_buzz(dur,freq,amp) pcall(function() vr.trigger_haptic_vibration(0.0,dur,freq,amp,AFVR_HANDS.left_source()) end) end
 -- true = decided here (v120.up is set); false/nil = not able to, use the old rule
 function v120.guard_frame()
  local m=v120.copy;local g=v120.g
  if not m or not valid(m.proxy) then g.st.up=false;return false end   -- no shield copy on your arm (switched off): the old rule
  local box=v120.guard_box(m)
  if not box then return false end
  local now=os.clock()
  if now<(g.next or 0) then return true end
  g.next=now+0.05
  local anchor=ensure_head_anchor()
  if not anchor then return false end
  local tf,head,fwd=nil,nil,nil
  local ok=pcall(function()
   local w=m.proxy:K2_GetComponentToWorld()
   tf={T={X=w.Translation.X,Y=w.Translation.Y,Z=w.Translation.Z},Q={X=w.Rotation.X,Y=w.Rotation.Y,Z=w.Rotation.Z,W=w.Rotation.W},S={X=w.Scale3D.X,Y=w.Scale3D.Y,Z=w.Scale3D.Z}}
   local l=anchor:K2_GetComponentLocation();head={X=l.X,Y=l.Y,Z=l.Z}
   local f=anchor:GetForwardVector();fwd={X=f.X,Y=f.Y}
  end)
  if not ok or not tf or not head then return false end
  local was=g.st.up==true
  local up,why,part,near=M.guard_lib.decide(g.st,{t=now,tf=tf,box=box,head=head,forward=fwd,threats=v120.guard_threats(now,S.local_pawn,head)})
  v120.up=up
  if up and not was then
   v120.ups=v120.ups+1;v120.up_at=now;v120.checked=false
   if why=='enemy' then g.by_enemy=g.by_enemy+1 else g.by_front=g.by_front+1 end
   v120.guard_buzz(0.02,200,0.25)
   if g.logs<12 then g.logs=g.logs+1
    d.log(string.format('SHIELD covering | between you and=%s | protects=%s | attackers_near=%d',why=='enemy' and 'an attacker' or 'what is in front of you',tostring(part),near)) end
  end
  -- the game says a hit was just blocked: feel it in the shield arm
  local hit=v120.block_seen(now)
  if hit and not g.hit then
   g.blocks=g.blocks+1
   v120.guard_buzz(0.14,90,1.0)
   if g.blocks<=8 then d.log(string.format('SHIELD blocked a hit | shield_was_covering=%s | blocks=%d',tostring(up),g.blocks)) end
  end
  g.hit=hit
  if up and not v120.checked and now-(v120.up_at or 0)>0.4 then
   v120.checked=true
   local blocking=nil
   pcall(function() blocking=peek(S.fp_arms:GetAnimInstance(),'ShieldBlocking') end)
   if blocking~=true and peek(S.local_pawn,'ShieldHeld')==true then blocking=true end
   if blocking==true then v120.game_yes=v120.game_yes+1 else v120.game_no=v120.game_no+1 end
   if v120.game_yes+v120.game_no<=8 then d.log('SHIELD covering | game_says_blocking='..tostring(blocking)) end
  end
  if now>=(g.report or 0) then
   g.report=now+120
   if g.by_enemy+g.by_front>0 then d.log(string.format('SHIELD | physical | covered_from_attacker=%d | covered_front=%d | hits_blocked=%d',g.by_enemy,g.by_front,g.blocks)) end
  end
  return true
 end
 -- V121: the shield (gear) on the VR LEFT hand. The game puts it on its hidden
 -- first-person arms; it is moved to the left hand's wrist anchor, at the same
 -- place relative to the hand as the game's own left hand has it.
 -- V138: the wrist HUD is drawn in front of the shield: while you look at the
 -- top of your left wrist (the controller's top turned toward your eyes and in
 -- front of you), the shield is hidden; it shows again when you turn away.
 -- Physically nothing moves.
 function v120.hud_peek()
  local m=v120.copy
  if not m or not valid(m.proxy) then return end
  local pose=v103.room_pose()
  v120.pvec=v120.pvec or UEVR_Vector3f.new();v120.pquat=v120.pquat or UEVR_Quaternionf.new()
  vr.get_pose(AFVR_HANDS.left_index(),v120.pvec,v120.pquat)
  local h=pose.head;local f=ui_place_lib.rotate(pose.head_rotation,{x=0,y=0,z=-1})
  local tx,ty,tz=h.x-v120.pvec.x,h.y-v120.pvec.y,h.z-v120.pvec.z   -- wrist -> eyes
  local dist=math.sqrt(tx*tx+ty*ty+tz*tz);if dist<0.05 then return end
  tx,ty,tz=tx/dist,ty/dist,tz/dist
  local top=ui_place_lib.rotate(v120.pquat,{x=0,y=1,z=0})
  local facing=top.x*tx+top.y*ty+top.z*tz          -- controller top toward the eyes
  local gaze=-(f.x*tx+f.y*ty+f.z*tz)               -- looking at the wrist
  local was=m.peek==true
  local look
  if was then look=dist<0.75 and facing>0.35 and gaze>0.80 else look=dist<0.65 and facing>0.55 and gaze>0.88 end
  -- V152: off unless asked for (the shield "disappearing sometimes" was this)
  if data.shield.hud_peek~=true then look=false end
  if look~=was then
   m.peek=look
   pcall(function() m.proxy:SetVisibility(m.shown~=false and not look,true) end)
   if (v120.peek_logs or 0)<8 then v120.peek_logs=(v120.peek_logs or 0)+1
    d.log(string.format('SHIELD %s for the wrist HUD | dist_m=%.2f | wrist_top_to_eyes=%.2f | gaze=%.2f',look and 'hidden' or 'shown again',dist,facing,gaze)) end
  end
 end
 function v120.has_shield()
  local pawn=S.local_pawn
  return valid(pawn) and valid(peek(pawn,'Gear_ShieldBP')) and valid(peek(pawn,'ShieldComponent_FP'))
 end
 -- V123: the game's own first-person shield stayed invisible even when moved and
 -- shown (V122 log: visible=true, user: invisible). Like held weapons, a local
 -- copy of it is built and fixed to the VR left hand; the game's shield is left
 -- where the game keeps it (blocking is the game's own, see shield_frame).
 function v120.put_back(why)
  local m=v120.copy;v120.copy=nil
  if not m then return end
  if valid(m.proxy) then pcall(function() u.detachAndDestroyComponent(m.proxy,true,true) end) end
  if valid(m.tp) and m.tp_hidden~=nil then pcall(function() m.tp:SetHiddenInGame(m.tp_hidden,false) end) end
  for _,g in ipairs(m.game or {}) do if valid(g) then v120.unhide(g) end end
  d.log('SHIELD copy removed | '..tostring(why))
 end
 -- V127: RenderInMainPass(false) alone still drew the shape in the depth pass:
 -- the game's first-person shield showed as an all-black shield. Both passes
 -- and the shadow are turned off; its visibility flags stay the game's.
 -- V128: the pass flags still left the game's first-person shield on screen as a
 -- big dark slab (V127 screenshots). It is now also shrunk to nothing (its
 -- own scale is kept and put back); its visibility flags stay the game's.
 v120.scales={}
 function v120.hide(g)
  local k=d.key(g)
  if not v120.scales[k] then pcall(function() local sc=g.RelativeScale3D;v120.scales[k]={X=sc.X,Y=sc.Y,Z=sc.Z} end) end
  pcall(function() g:SetRelativeScale3D(u.vector(0.001,0.001,0.001)) end)
  pcall(function() g:SetRenderInMainPass(false) end)
  pcall(function() g:SetRenderInDepthPass(false) end)
  pcall(function() g:SetCastShadow(false) end)
 end
 function v120.unhide_off()
  local off=v120.off;v120.off=nil
  if off then for _,g in ipairs(off.game or {}) do if valid(g) then v120.unhide(g) end end end
 end
 function v120.unhide(g)
  local sc=v120.scales[d.key(g)];v120.scales[d.key(g)]=nil
  if sc then pcall(function() g:SetRelativeScale3D(u.vector(sc.X,sc.Y,sc.Z)) end) end
  pcall(function() g:SetRenderInMainPass(true) end)
  pcall(function() g:SetRenderInDepthPass(true) end)
  pcall(function() g:SetCastShadow(true) end)
 end
 function v120.hidden_ok(g)
  local sc=peek(g,'RelativeScale3D')
  return peek(g,'bRenderInMainPass')==false and peek(g,'bRenderInDepthPass')==false and sc~=nil and math.abs(sc.X)<0.01
 end
 local function shield_asset(comp)
  for _,k in ipairs({'SkeletalMeshAsset','SkinnedAsset','SkeletalMesh'}) do local a=peek(comp,k);if valid(a) then return a,'skeletal' end end
  local a=peek(comp,'StaticMesh');if valid(a) then return a,'static' end
  return nil,nil
 end
 -- V124: the shield's place on the arm, adjustable from the Public Page (on top of the game's own place)
 data.shield.fit3=type(data.shield.fit3)=='table' and data.shield.fit3 or {} -- V131: held-item mount (fresh: V130's fit was relative to its UEVR mount)
 local function fit() local f=data.shield.fit3;f.loc=f.loc or {X=0,Y=0,Z=0};f.rot=f.rot or {Pitch=0,Yaw=0,Roll=0};return f end
 function v120.apply_fit(m)
  if not m or not valid(m.proxy) then return end
  local f=fit()
  local key=string.format('%.2f,%.2f,%.2f,%.1f,%.1f,%.1f',f.loc.X,f.loc.Y,f.loc.Z,f.rot.Pitch,f.rot.Yaw,f.rot.Roll)
  if m.fit_key==key then return end
  m.fit_key=key
  local b,r=m.base_loc,m.base_rot
  -- V133: buttons move it in real cm; the l_hand bone socket is scaled, so one
  -- relative unit there is not one cm
  if not m.unit then
   m.unit=1
   pcall(function()
    local sc=m.proxy:GetAttachParent():GetSocketTransform(m.proxy:GetAttachSocketName(),0).Scale3D
    local a=(math.abs(sc.X)+math.abs(sc.Y)+math.abs(sc.Z))/3
    if a>1e-4 then m.unit=a end
   end)
  end
  local k=1/m.unit
  pcall(function()
   m.proxy:K2_SetRelativeLocationAndRotation(u.vector(b.X+f.loc.X*k,b.Y+f.loc.Y*k,b.Z+f.loc.Z*k),u.rotator(r.Pitch+f.rot.Pitch,r.Yaw+f.rot.Yaw,r.Roll+f.rot.Roll),false,V.origin_setters:hit_result(),false)
  end)
 end
 function v120.nudge(kind,axis,amount)
  local f=fit()
  if kind=='reset' then data.shield.fit3={};save();if v120.copy then v120.copy.fit_key=nil;v120.apply_fit(v120.copy) end;return end
  local t=kind=='rot' and f.rot or f.loc
  t[axis]=(tonumber(t[axis]) or 0)+amount
  save()
  if v120.copy then v120.apply_fit(v120.copy) end
 end
 -- V126: the shield moves from the wrist to the middle of the forearm and is
 -- fixed to the forearm bone of the VR left arm.
 -- V127: the forearm of OUR body's left arm (the arms twin that reaches the VR
 -- hand). The VR hand mesh's own forearm bone sits on the wrist (V126 log: 0 cm).
 -- V129: everything stays on the controller-tracked VR left hand (never the
 -- game's invisible arms, never the body twin). The shield is moved from the
 -- wrist up the forearm along the hand's own palm->wrist line; the Public Page
 -- buttons fine-tune it from there.
 v120.FOREARM_CM=12
 -- V135: our built body's left forearm (the arms twin, which reaches the tracked
 -- VR wrist). The shield rides that forearm bone so bending the wrist does not
 -- swing it. nil when the body arms are off.
 function v120.forearm_target()
  if not arms or not arms.chains or arms.faulted then return nil end
  local chain=nil
  for _,c in ipairs(arms.chains) do if c.side==-1 then chain=c end end
  if not chain or not chain.arm2 or not chain.hand then return nil end
  for _,t in pairs(arms.twins or {}) do
   if t.shown and valid(t.component) then return t.component,chain end
  end
  return nil
 end
 -- V131: the shield is mounted exactly like a held item in the left hand: on
 -- the core's left wrist anchor (V.ensure_left_shield_anchor, the controller-
 -- tracked VR hand), with a relative place / turn and a relative scale worked
 -- out for that parent (V.scale_for_parent, as the core does for held items).
 -- The V130 UEVR mount moved differently from held items. Default place: 12 cm
 -- up the forearm along the hand's palm->wrist line; Public Page buttons from there.
 function v120.to_forearm(proxy,anchor)
  local hand=peek(anchor,'AttachParent')
  if not valid(hand) then return nil,'no VR left hand' end
  local hb=u.fname_from_string('l_hand')
  local target=nil
  pcall(function()
   if not v120.mid_bone then
    local n=tonumber(hand:GetNumBones()) or 0
    for i=0,n-1 do local b=hand:GetBoneName(i);local nm=tostring(b:to_string());local l=nm:lower()
     if l:find('middle',1,true) and (l:match('^l_') or l:find('left',1,true) or l:match('_l$')) then v120.mid_bone=nm;break end end
   end
   local hp=hand:GetSocketLocation(hb)
   if v120.mid_bone then
    local mp=hand:GetSocketLocation(u.fname_from_string(v120.mid_bone))
    local dx,dy,dz=hp.X-mp.X,hp.Y-mp.Y,hp.Z-mp.Z
    local len=math.sqrt(dx*dx+dy*dy+dz*dz)
    if len>1 then local k=v120.FOREARM_CM/len;target={X=hp.X+dx*k,Y=hp.Y+dy*k,Z=hp.Z+dz*k} end
   end
  end)
  if not target then return nil,'no VR left hand bones' end
  local frame=anchor:K2_GetComponentToWorld()
  if d.key(peek(proxy,'AttachParent'))==d.key(hand) then frame=hand:GetSocketTransform(hb,0) end
  local rel=km:InverseTransformLocation(frame,u.vector(target.X,target.Y,target.Z))
  local rr=proxy.RelativeRotation
  proxy:K2_SetRelativeLocation(u.vector(rel.X,rel.Y,rel.Z),false,V.origin_setters:hit_result(),false)
  -- V135: move it onto our body's forearm when the body arms are shown: same
  -- turn as on the hand, centred 40% of the way from wrist to elbow, fixed to the
  -- forearm bone (keep world, then the real size again).
  local twin,chain=v120.forearm_target()
  if twin then
   local ok,res=pcall(function()
    local fb,hb2=u.fname_from_string(chain.arm2),u.fname_from_string(chain.hand)
    local ep,wp=twin:GetSocketLocation(fb),twin:GetSocketLocation(hb2)
    local dx,dy,dz=ep.X-wp.X,ep.Y-wp.Y,ep.Z-wp.Z
    local len=math.sqrt(dx*dx+dy*dy+dz*dz)
    if len<8 or len>60 then error(string.format('body forearm %.0f cm',len)) end
    local sc=proxy:K2_GetComponentScale()
    proxy:K2_SetWorldLocation(u.vector(wp.X+dx*0.4,wp.Y+dy*0.4,wp.Z+dz*0.4),false,V.origin_setters:hit_result(),false)
    proxy:K2_AttachTo(twin,fb,1,false)
    proxy:SetWorldScale3D(u.vector(math.abs(sc.X),math.abs(sc.Y),math.abs(sc.Z)))
    local rl,r2=proxy.RelativeLocation,proxy.RelativeRotation
    return {twin,string.format('on our body\'s left forearm (%s, forearm %.0f cm)',chain.arm2,len),{X=rl.X,Y=rl.Y,Z=rl.Z},{Pitch=r2.Pitch,Yaw=r2.Yaw,Roll=r2.Roll}}
   end)
   if ok and res then return res[1],res[2],res[3],res[4] end
   d.log('SHIELD forearm: '..tostring(res)..'; staying on the hand')
  end
  v120.on_hand_since=os.clock()
  return peek(proxy,'AttachParent'),string.format('on the live l_hand bone of the tracked left hand, %d cm up the forearm',v120.FOREARM_CM),{X=rel.X,Y=rel.Y,Z=rel.Z},{Pitch=rr.Pitch,Yaw=rr.Yaw,Roll=rr.Roll}
 end
 -- V126: every other copy of this shield that belongs to us is kept out of view
 -- (the game re-creates its FP/TP shield components; the "shield in the right hand").
 function v120.hide_others(m,pawn)
  local now=os.clock()
  if now<(m.hide_next or 0) then return end
  m.hide_next=now+0.5
  m.hidden=m.hidden or {}
  local function consider(c,where)
   if not valid(c) or d.key(c)==d.key(m.proxy) then return end
   local k=d.key(c)
   if m.hidden[k] then
    if not v120.hidden_ok(c) then v120.hide(c) end
    return
   end
   local a=shield_asset(c)
   if not a or d.key(a)~=m.asset_key then return end
   -- only copies that belong to this player: on the player, or on an item the player owns
   local owner=nil;pcall(function() owner=c:GetOwner() end)
   if not valid(owner) then return end
   local mine=d.key(owner)==d.key(pawn)
   if not mine then local oo=nil;pcall(function() oo=owner:GetOwner() end);mine=valid(oo) and d.key(oo)==d.key(pawn) end
   if not mine then return end
   m.hidden[k]=c;m.game[#m.game+1]=c
   v120.hide(c)
   local par='?';pcall(function() par=c:GetAttachParent():get_fname():to_string()..'/'..c:GetAttachSocketName():to_string() end)
   local own='?';pcall(function() own=owner:get_fname():to_string() end)
   if (v120.hide_logs or 0)<12 then v120.hide_logs=(v120.hide_logs or 0)+1
    d.log('SHIELD second copy hidden | found_by='..where..' | component='..tostring(c:get_fname():to_string())..' | owner='..own..' | attached_to='..par) end
  end
  consider(peek(pawn,'ShieldComponent_FP'),'game FP');consider(peek(pawn,'ShieldComponent_TP'),'game TP')
  -- a full search twice (at once, and 3 s later), then only the player's own parts
  -- V137: no world-wide search any more (it froze loading for ~1 s). The
  -- copies are known: on the player, and on the player's shield item actor.
  local list=nil
  pcall(function() list=pawn:K2_GetComponentsByClass(u.get_class('Class /Script/Engine.MeshComponent')) end)
  for _,c in pairs(list or {}) do consider(c,'player') end
  local item=peek(pawn,'Gear_ShieldBP')
  if valid(item) and item.K2_GetComponentsByClass then
   local l2=nil
   pcall(function() l2=item:K2_GetComponentsByClass(u.get_class('Class /Script/Engine.MeshComponent')) end)
   for _,c in pairs(l2 or {}) do consider(c,'shield item') end
  end
 end
 function v120.gear_frame()
  local now=os.clock()
  if now<(v120.gear_next or 0) then return end
  v120.gear_next=now+0.25
  -- V256: the shield on the arm is off for now (player: "never for now"; it did not go away
  -- when it should). Blocking still works (left hand held up in front). Box in SHIELD ON YOUR ARM.
  if data.shield.v256~=true then data.shield.v256=true;data.shield.left_hand=false;save() end
  -- V257: with our copy off, the game's own shields (first person, on its hidden arms;
  -- third person) were shown again and floated in front of you. They stay hidden while
  -- a shield is worn and our copy is off; given back when it is switched on or taken off.
  if data.shield.left_hand==false and v120.has_shield() and S.transition_active~=true and not shared.afvr_in_vehicle then
   if v120.copy then v120.put_back('switched off') end
   local pawn=S.local_pawn
   local asset=shield_asset(peek(pawn,'ShieldComponent_FP'))
   if not asset then asset=shield_asset(peek(pawn,'ShieldComponent_TP')) end
   if asset then
    local off=v120.off
    if not off or off.asset_key~=d.key(asset) or off.pawn~=d.key(pawn) then
     v120.unhide_off()
     off={asset_key=d.key(asset),pawn=d.key(pawn),game={},hidden={}};v120.off=off
     d.log('SHIELD on the arm is off: the game\'s own shields are kept out of view')
    end
    pcall(v120.hide_others,off,pawn)
   end
   return
  end
  if v120.off then v120.unhide_off() end
  if data.shield.left_hand==false or not v120.has_shield() or S.transition_active==true then
   if v120.copy then v120.put_back(data.shield.left_hand==false and 'switched off' or 'no shield') end
   return
  end
  local pawn=S.local_pawn
  local comp=peek(pawn,'ShieldComponent_FP')
  local asset,kind=shield_asset(comp)
  if not asset then return end
  local anchor=V.ensure_left_shield_anchor and V.ensure_left_shield_anchor() or nil
  if not valid(anchor) then return end
  local m=v120.copy
  if m and valid(m.proxy) and m.asset_key==d.key(asset) and d.key(peek(m.proxy,'AttachParent'))==m.parent_key and m.anchor_key==d.key(anchor) then
   pcall(v120.hide_others,m,pawn)
   -- V124: shown only when the game shows its shield (it is put away for two-handed items)
   -- V202: the game can keep its FIRST-person shield hidden while the shield is
   -- out (the copy then stayed invisible: "shields are invisible when worn").
   -- The shield counts as out when the game shows EITHER its first- or its
   -- third-person shield, and always while you block with it.
   local show=true
   local fp_vis,tp_vis=false,false
   pcall(function() fp_vis=comp:IsVisible()==true end)
   pcall(function() local tp=peek(pawn,'ShieldComponent_TP');tp_vis=valid(tp) and tp:IsVisible()==true end)
   local holster=false
   pcall(function() holster=peek(pawn,'TempShieldHolster')==true end)
   -- V204: the game puts the shield away (both its copies hidden) whenever a
   -- two-handed item is held - with a rifle out it was never seen at all
   -- ("shield is invisible"). The copy on your arm now stays while a shield
   -- is worn. Blocking still needs the game to have the shield out.
   v120.game_out=(fp_vis or tp_vis) and not holster
   show=data.shield.always_show~=false or v120.game_out or v120.up==true
   pcall(function()
    if show~=m.shown then
     m.shown=show;m.proxy:SetVisibility(show and not m.peek,true);m.proxy:SetHiddenInGame(not show,true)
     if (v120.show_logs or 0)<20 then v120.show_logs=(v120.show_logs or 0)+1
      d.log('SHIELD '..(show and 'shown on your arm' or 'put away (the game hides it for this item)')..' | game_has_it_out='..tostring(v120.game_out)..' | game_first_person_visible='..tostring(fp_vis)..' | game_third_person_visible='..tostring(tp_vis)..' | holstered='..tostring(holster)..' | blocking='..tostring(v120.up==true)) end
    end
   end)
   -- the game's own copies stay out of view (the second shield in the right hand)
   for _,g in ipairs(m.game) do if valid(g) and not v120.hidden_ok(g) then v120.hide(g) end end
   -- V135: placed on the hand because the body arms were not shown yet
   if m.parent_key~=nil and v120.forearm_target() and d.key(peek(m.proxy,'AttachParent'))~=d.key((v120.forearm_target())) and os.clock()>(m.made or 0)+3 and (v120.forearm_retries or 0)<5 then
    v120.forearm_retries=(v120.forearm_retries or 0)+1
    v120.put_back('our body arm is shown now: moving the shield onto the forearm');return
   end
   -- V127: our body's arms appeared after the shield: move it onto the forearm
   -- V127: where it really is (a few times): next to the VR left hand, or the game's hidden arms?
   if (v120.where_logs or 0)<4 and os.clock()>(m.where_at or (m.made or 0)+3) then
    m.where_at=os.clock()+20;v120.where_logs=(v120.where_logs or 0)+1
    pcall(function()
     local p=m.proxy:K2_GetComponentLocation()
     local function dist(q) if not q then return -1 end return math.sqrt((p.X-q.X)^2+(p.Y-q.Y)^2+(p.Z-q.Z)^2) end
     local vr_hand=nil;pcall(function() vr_hand=anchor:K2_GetComponentLocation() end)
     local game_hand=nil;pcall(function() game_hand=S.fp_arms:GetSocketLocation(u.fname_from_string('l_hand')) end)
     local ctrl=nil;pcall(function() ctrl=M.controllers_lib.getController(left,true):K2_GetComponentLocation() end)
     d.log(string.format('SHIELD WHERE | to_VR_left_wrist_cm=%.0f | to_left_controller_cm=%.0f | to_game_hidden_left_hand_cm=%.0f | parent=%s',dist(vr_hand),dist(ctrl),dist(game_hand),tostring(m.proxy:GetAttachParent():get_fname():to_string())))
    end)
   end
   v120.apply_fit(m)
   return
  end
  if m then v120.put_back('shield changed') end
  -- Where the game holds it, relative to its own left hand.
  local loc,rot,how={X=0,Y=0,Z=0},{Pitch=0,Yaw=0,Roll=0},'default'
  pcall(function()
   local lh=S.fp_arms:GetSocketTransform(u.fname_from_string('l_hand'),0)
   local rel=km:ComposeTransforms(comp:K2_GetComponentToWorld(),km:InvertTransform(lh))
   local t,q=rel.Translation,rel.Rotation
   local dist=math.sqrt(t.X*t.X+t.Y*t.Y+t.Z*t.Z)
   if dist<=60 then
    loc={X=t.X,Y=t.Y,Z=t.Z};local r=u.rotatorFromQuat(q.X,q.Y,q.Z,q.W);rot={Pitch=r.Pitch,Yaw=r.Yaw,Roll=r.Roll};how='as the game holds it'
   else how=string.format('game place %.0f cm from its left hand: default used',dist) end
  end)
  local proxy=nil
  local ok,err=pcall(function()
   if kind=='static' then
    proxy=u.createStaticMeshComponent(asset,{visible=true,collisionEnabled=false,tag='AbioticVR_ShieldCopy'})
    if valid(proxy) then pcall(function() u.copyMaterials(comp,proxy,false) end) end
   else
    proxy=u.createPoseableMeshFromSkeletalMesh(comp,{useDefaultPose=true,showDebug=false,tag='AbioticVR_ShieldCopy'})
   end
   if not valid(proxy) then error('copy not created') end
   pcall(V.v89_mark_local_only,proxy)
   pcall(function() proxy:SetCollisionEnabled(0,false) end)
   -- V134: the game's first-person shield uses view-model shaders, which bend
   -- the drawn mesh toward the game's own (invisible) first-person arms and draw
   -- it over everything. Held items get plain, undistorted surfaces from the core
   -- (aligned_item_materials); the shield copy now gets the same.
   pcall(function() V.aligned_item_materials(proxy,nil,{0.30,0.32,0.35}) end)
   -- V132: on the LIVE l_hand bone of the tracked hand (the wrist pivot turns
   -- that bone; the anchor is a still copy of where it was, so turning the
   -- wrist swung the shield like a strap on the forearm). The anchor sat exactly
   -- on that bone, so the same relative place / turn carries over.
   local lhand=peek(anchor,'AttachParent')
   if valid(lhand) then proxy:K2_AttachTo(lhand,u.fname_from_string('l_hand'),0,false)
   else proxy:K2_AttachTo(anchor,u.fname_from_string('None'),0,false) end
   proxy:K2_SetRelativeLocationAndRotation(u.vector(loc.X,loc.Y,loc.Z),u.rotator(rot.Pitch,rot.Yaw,rot.Roll),false,V.origin_setters:hit_result(),false)
   -- V128: full size. The first-person shield is scaled for the game's camera
   -- (it came out small); the body's shield, or 1, is the real size.
   local sc={X=1,Y=1,Z=1}
   local tp=peek(pawn,'ShieldComponent_TP')
   if valid(tp) then pcall(function() local w=v120.scales[d.key(tp)] or tp.RelativeScale3D;local cs=tp:K2_GetComponentScale();local r=tp.RelativeScale3D
    if math.abs(r.X)>0.01 then sc={X=cs.X,Y=cs.Y,Z=cs.Z} elseif w then sc={X=w.X,Y=w.Y,Z=w.Z} end end) end
   -- V131: relative scale for this parent, as the core does for held items
   -- V133: world scale against the real parent (the l_hand bone socket carries
   -- its own scale, so a scale worked out from the anchor made it huge)
   -- V137: 80 % of the real size (asked for)
   local k=v120.SIZE or 0.8
   proxy:SetWorldScale3D(u.vector(math.abs(sc.X)*k,math.abs(sc.Y)*k,math.abs(sc.Z)*k))
   proxy:SetVisibility(true,true);proxy:SetHiddenInGame(false,true)
   pcall(function() proxy:SetRenderInMainPass(true) end)
  end)
  if not ok then
   if valid(proxy) then pcall(function() u.detachAndDestroyComponent(proxy,true,true) end) end
   v120.copy_failures=(v120.copy_failures or 0)+1
   if v120.copy_failures<=3 then d.log('SHIELD copy could not be made: '..tostring(err)) end
   v120.gear_next=now+5
   return
  end
  local nm={proxy=proxy,asset_key=d.key(asset),base_loc=loc,base_rot=rot,game={comp,peek(pawn,'ShieldComponent_TP')},anchor_key=d.key(anchor),parent_key=d.key(anchor)}
  -- V126: strapped to the left forearm (halfway from the wrist to the elbow), not the wrist
  local fok,parent,fhow,floc,frot=pcall(v120.to_forearm,proxy,anchor)
  nm.made=os.clock()
  if fok and parent then nm.parent_key=d.key(parent);nm.base_loc=floc;nm.base_rot=frot;how=how..' | '..fhow
  else
   -- never left on the mirrored hand: try again shortly
   pcall(function() u.detachAndDestroyComponent(proxy,true,true) end)
   if (v120.mount_fail_logs or 0)<3 then v120.mount_fail_logs=(v120.mount_fail_logs or 0)+1;d.log('SHIELD waiting: '..tostring(fhow or parent)) end
   v120.gear_next=now+1
   return
  end
  nm.scans=0
  -- The third-person copy on the body is hidden while the VR copy is shown.
  nm.tp=peek(pawn,'ShieldComponent_TP')
  if valid(nm.tp) then nm.tp_hidden=peek(nm.tp,'bHiddenInGame')==true;pcall(function() nm.tp:SetHiddenInGame(true,false) end) end
  v120.copy=nm
  v120.copies=(v120.copies or 0)+1
  if v120.copies<=6 then
   d.log(string.format('SHIELD copy on the VR left hand | kind=%s | asset=%s | placed=%s | offset_cm=%.0f,%.0f,%.0f',
    kind,tostring(asset:get_fname():to_string()),how,loc.X,loc.Y,loc.Z))
  end
 end
 -- V122: every visible copy of the held melee weapon, logged when it stops at a wall
 -- (the "double" report); the body's third-person copy is hidden locally.
 function v120.copies_line()
  local out={}
  local function add(label,c)
   if not valid(c) then return end
   local vis,hid,main,ons='?','?','?','?'
   pcall(function() vis=tostring(c:IsVisible()) end)
   pcall(function() hid=tostring(peek(c,'bHiddenInGame')) end)
   pcall(function() main=tostring(peek(c,'bRenderInMainPass')) end)
   pcall(function() ons=tostring(peek(c,'bOwnerNoSee')) end)
   out[#out+1]=string.format('%s(visible=%s hidden=%s main_pass=%s owner_no_see=%s)',label,vis,hid,main,ons)
  end
  add('vr_copy',S.held_visual);add('game_copy',S.held_component)
  local pawn=S.local_pawn
  if valid(pawn) then
   add('body_copy',peek(pawn,'TP_ItemInHand'))
   pcall(function()
    local a=peek(pawn,'ItemInHand_BP')
    if valid(a) then for i,c in ipairs(a:K2_GetComponentsByClass(u.find_required_object('Class /Script/Engine.MeshComponent')) or {}) do if i<=4 then add('item_actor_'..i,c) end end end
   end)
  end
  return table.concat(out,' | ')
 end
 -- V264: the body's own copy of the held item (TP_ItemInHand) is kept out of YOUR view the
 -- game's own way ("owner no see"), never again with "hidden in game".
 -- What went wrong since V122: the copy was hidden-in-game while a melee weapon was held.
 -- The game keeps ONE such part and reuses it for the next items, so it stayed hidden for
 -- the rest of the session. The character's blueprint (UpdateTPItemMesh) asks the copy
 -- IsVisible() - false for a hidden-in-game part - and then rebuilds the copy on every
 -- refresh of the held item and hands it to the weapon as its mesh. A laser weapon
 -- fastens its beam to whatever mesh it is handed: the beam left the barrel for the body
 -- copy's muzzle ten times a second while firing (the battery drains = a refresh). The
 -- old public build V115 has no such hiding, which is why its lasers are right.
 -- Looked at 4 times a second, for every held item; a copy still hidden is given back.
 function v120.hide_body_copy()
  local now=os.clock()
  if now<(v120.body_next or 0) then return end
  v120.body_next=now+0.25
  local pawn=S.local_pawn
  local c=valid(pawn) and peek(pawn,'TP_ItemInHand') or nil
  if not valid(c) then return end
  if peek(c,'bHiddenInGame')==true then
   pcall(function() c:SetHiddenInGame(false,false) end)
   v120.body_unhid=(v120.body_unhid or 0)+1
   if v120.body_unhid<=3 then d.log('HELD COPIES: the body\'s copy of the held item was hidden-in-game; given back to the game (it is kept from your view by owner-no-see) | times='..tostring(v120.body_unhid)) end
  end
  if peek(c,'bOwnerNoSee')~=true then
   -- the game shows it to you in its third-person (emote) view: left alone then
   local third=false
   pcall(function() local cam=peek(pawn,'ThirdPersonCamera');third=valid(cam) and cam:IsActive()==true end)
   if not third then
    pcall(function() c:SetOwnerNoSee(true) end)
    v120.body_nosee=(v120.body_nosee or 0)+1
    if v120.body_nosee<=3 then d.log('HELD COPIES: the game had switched the body\'s copy of the held item on for your own view; switched off again (owner-no-see) | times='..tostring(v120.body_nosee)) end
   end
  end
 end
 function v120.jump_frame()
  if M.v218_sync then pcall(M.v218_sync) end
  -- V124: once per gun, where the flash point is against the VR gun's own muzzle socket
  if S.held_category=='ranged' and v120.muzzle_logged~=S.held_asset and (v120.muzzle_logs or 0)<10 and type(shared.getBarrelFxAnchor)=='function' then
   local a=shared.getBarrelFxAnchor()
   local g=S.held_visual
   if valid(a) and valid(g) then
    v120.muzzle_logged=S.held_asset;v120.muzzle_logs=(v120.muzzle_logs or 0)+1
    pcall(function()
     local al=a:K2_GetComponentLocation();local gl=g:K2_GetComponentLocation()
     local ms=nil;pcall(function() ms=g:GetSocketLocation(u.fname_from_string('Muzzle')) end)
     local hand=S.raw_grip_references[right] and S.raw_grip_references[right]:K2_GetComponentLocation()
     local function cm(x,y) if not x or not y then return -1 end;return math.sqrt((x.X-y.X)^2+(x.Y-y.Y)^2+(x.Z-y.Z)^2) end
     d.log(string.format('GUN FLASH POINT | flash_point_to_gun_muzzle_socket_cm=%.0f | flash_point_to_gun_origin_cm=%.0f | flash_point_to_hand_cm=%.0f | gun_muzzle_to_hand_cm=%.0f | flash_point_parent=%s | item=%s',
      cm(al,ms),cm(al,gl),cm(al,hand),cm(ms,hand),tostring(d.property(a,'AttachParent') and d.property(a,'AttachParent'):get_fname():to_string()),tostring(S.held_asset or ''):match('([^%./]+)$') or '?'))
    end)
   end
  end
  if S.held_category~=nil and S.held_category~='' then pcall(v120.hide_body_copy) end -- V264: every held item, 4 times a second
  if wall.blocked and not v120.was_blocked and (v120.copy_logs or 0)<6 then
   v120.copy_logs=(v120.copy_logs or 0)+1
   d.log('HELD COPIES at a wall | '..v120.copies_line())
  end
  v120.was_blocked=wall.blocked
  local c,grip=S.held_visual,S.raw_grip_references[right]
  if S.held_category~='melee' or not valid(c) or not valid(grip) then v120.last_off=nil;return end
  local a,b=c:K2_GetComponentLocation(),grip:K2_GetComponentLocation()
  local off={X=a.X-b.X,Y=a.Y-b.Y,Z=a.Z-b.Z}
  local last=v120.last_off;v120.last_off=off
  if not last then return end
  local j=math.sqrt((off.X-last.X)^2+(off.Y-last.Y)^2+(off.Z-last.Z)^2)
  if j>=6 then
   v120.jumps=v120.jumps+1
   if v120.jump_logs<15 then
    v120.jump_logs=v120.jump_logs+1
    d.log(string.format('HELD JUMP | moved_against_hand_cm=%.0f | wall=%s | blocked=%s | mode=%s | live_hands=%s | game_anim_burst=%s | item=%s',
     j,tostring(wall.status),tostring(wall.blocked),tostring(wall.mode),tostring(v120.live and v120.live.sides.right and v120.live.sides.right.active),
     tostring((tonumber(V.melee_anim_burst_remaining) or 0)>0),tostring(S.held_asset or ''):match('([^%./]+)$') or '?'))
   end
  end
 end
 -- ---- V119: the VR hands play the game's own hand animations -----------------
 data.live_hands=type(data.live_hands)=='table' and data.live_hands or {}
 local live=(function()
  local zero=nil
  local bone_cache={}
  local function local_rot(t_child,t_parent)
   local lt=km:ComposeTransforms(t_child,km:InvertTransform(t_parent))
   zero=zero or u.rotator(0,0,0)
   local r=km:TransformRotation(lt,zero)
   return {Pitch=tonumber(r.Pitch) or 0,Yaw=tonumber(r.Yaw) or 0,Roll=tonumber(r.Roll) or 0}
  end
  local function is_left(n)
   local l=string.lower(n)
   return l:find('left',1,true)~=nil or l:match('_l$')~=nil or l:match('%.l$')~=nil or l:match('^l_')~=nil
  end
  return M.live_lib.new({now=os.clock,log=d.log,
   enabled=function() return data.live_hands.enabled~=false end,
   -- V321: also while the core is still taking the game's grip for a newly held item (up to
   -- 1.5 s). Copying started before that, remembered the fingers of the item held BEFORE (or an
   -- open hand) as "how they were", and put those back on the new item when the animation ended.
   busy_right=function() return (tonumber(V.grip_pose_settle_remaining) or 0)>0 or (tonumber(V.authored_finger_retry_remaining) or 0)>0 end,
   state=function()
    local fp=S.fp_arms
    if not valid(fp) then return nil end
    pcall(V.ensure_fp_arms_animation_tick)
    local st={held=tostring(S.held_category or 'none')~='none',key=tostring(S.held_asset or 'none'),
     support_left=support.active~=nil,menu=(v103.menu==true or v94.pc_open==true or S.vr_pointer_active==true),
     reloading=valid(S.local_pawn) and peek(S.local_pawn,'IsReloading')==true}
    pcall(function()
     local anim=fp:GetAnimInstance()
     if not anim then return end
     st.montage=anim:IsAnyMontagePlaying()==true
     st.used=peek(anim,'RecentlyUsedItem')==true
     st.punched=peek(anim,'RecentlyPunched')==true
     st.watch=peek(anim,'ViewingWristwatch')==true
    end)
    return st
   end,
   hand=function(side)
    local h=nil
    pcall(function() h=M.hands_lib.getHandComponent(side=='left' and left or right,'Arms') end)
    if (h==nil or h.SetBoneRotationByName==nil) and side=='right' then pcall(function() h=V.get_authoritative_right_hand() end) end
    if h==nil or h.GetNumBones==nil or h.SetBoneRotationByName==nil then return nil end
    return h
   end,
   bones=function(hand,side)
    local key=side..'|'..tostring(hand)
    if bone_cache[key] then return bone_cache[key] end
    local all,mine={},{}
    local count=tonumber(hand:GetNumBones()) or 0
    for i=0,count-1 do
     local b=hand:GetBoneName(i);local n=tostring(b or '')
     pcall(function() if b and b.to_string then n=tostring(b:to_string()) end end)
     if V._is_finger_bone_name(n) then
      local e={bone=b,name=n,parent=hand:GetParentBone(b)}
      all[#all+1]=e
      local right_bone=V._is_right_bone_name(n)
      if (side=='right' and right_bone) or (side=='left' and not right_bone and is_left(n)) then mine[#mine+1]=e end
     end
    end
    local list=#mine>=5 and mine or all
    bone_cache[key]=list
    return list
   end,
   game_local=function(bone,parent)
    local fp=S.fp_arms
    if not valid(fp) or parent==nil then return nil end
    return local_rot(fp:GetSocketTransform(bone,2),fp:GetSocketTransform(parent,2))
   end,
   vr_local=function(hand,bone,parent)
    if parent==nil then return nil end
    return local_rot(hand:GetBoneTransformByName(bone,0),hand:GetBoneTransformByName(parent,0))
   end,
   write=function(hand,bone,parent,r)
    if parent==nil then return false end
    local pt=hand:GetBoneTransformByName(parent,0)
    hand:SetBoneRotationByName(bone,km:TransformRotation(pt,u.rotator(r.Pitch,r.Yaw,r.Roll)),0)
    return true
   end,
   -- V324: a pulled trigger finger is let go before "how the fingers were" is read
   before_capture=function(side) if side=='right' and M.trigger then M.trigger.drop(true,true) end end})
 end)()
 v120.live=live
 -- ---- V124: flush wrists (a full copy of the game's arms, bent onto the VR hands) --
 data.flush=type(data.flush)=='table' and data.flush or {}
 local flush={active=false,frames=0,failures=0,cost=0,logged=0,chains=nil,twin=nil,hidden={}}
 function flush.q(t) local q=t.Rotation;return {X=q.X,Y=q.Y,Z=q.Z,W=q.W} end
 function flush.p(t) local v=t.Translation;return {X=v.X,Y=v.Y,Z=v.Z} end
 function flush.rot(q) local r=u.rotatorFromQuat(q.X,q.Y,q.Z,q.W);return u.rotator(r.Pitch,r.Yaw,r.Roll) end
 function flush.vr_hand(side) local h=nil;pcall(function() h=M.hands_lib.getHandComponent(side=='left' and left or right,'Arms') end);return valid(h) and h or nil end
 function flush.show_vr_hands(show)
  for _,side in ipairs({'left','right'}) do
   local h=flush.vr_hand(side)
   if h then pcall(function() h:SetRenderInMainPass(show);h:SetCastShadow(show) end) end
  end
  -- the experimental body arms pause while the full arms are shown
  arms.faulted=not show and true or nil
 end
 function flush.stop(why)
  if flush.active then
   flush.active=false
   flush.show_vr_hands(true)
   if valid(flush.twin) then pcall(function() flush.twin:SetVisibility(false,false) end) end
   if why and flush.logged<20 then flush.logged=flush.logged+1;d.log('FLUSH ARMS off | '..tostring(why)) end
  end
 end
 function flush.drop(why)
  flush.stop(why)
  if valid(flush.twin) then pcall(function() u.detachAndDestroyComponent(flush.twin,true,true) end) end
  flush.twin=nil;flush.chains=nil;flush.fp_key=nil
 end
 function flush.ensure()
  local fp=S.fp_arms
  if not valid(fp) then return false end
  if valid(flush.twin) and flush.fp_key==d.key(fp) and flush.chains then return true end
  flush.drop(nil)
  local twin=u.createPoseableMeshFromSkeletalMesh(fp,{useDefaultPose=false,showDebug=false,tag='AbioticVR_FlushArms'})
  if not valid(twin) then error('the arms copy could not be made') end
  pcall(function() u.copyMaterials(fp,twin,false) end)
  pcall(V.v89_mark_local_only,twin)
  pcall(function() twin:SetCollisionEnabled(0,false) end)
  pcall(function() twin.bOwnerNoSee=false;twin.bOnlyOwnerSee=false end)
  local chains={}
  for side,hb in pairs({right='r_hand',left='l_hand'}) do
   local hand=u.fname_from_string(hb)
   local lower=twin:GetParentBone(hand)
   local upper=lower and twin:GetParentBone(lower)
   local ln,un=lower and lower:to_string() or 'None',upper and upper:to_string() or 'None'
   if ln=='None' or un=='None' then error(side..' arm chain not found above '..hb) end
   local vr=flush.vr_hand(side)
   local fingers={}
   if vr then
    local count=tonumber(vr:GetNumBones()) or 0
    for i=0,count-1 do
     local b=vr:GetBoneName(i);local n=tostring(b);pcall(function() n=b:to_string() end)
     if V._is_finger_bone_name(n) and ((side=='right')==V._is_right_bone_name(n)) then fingers[#fingers+1]={bone=b,parent=vr:GetParentBone(b)} end
    end
   end
   chains[side]={hand=hand,lower=lower,upper=upper,names=un..' > '..ln..' > '..hb,fingers=fingers}
  end
  flush.twin,flush.chains,flush.fp_key=twin,chains,d.key(fp)
  d.log('FLUSH ARMS copy made | right='..chains.right.names..' | left='..chains.left.names..string.format(' | fingers=%d/%d',#chains.right.fingers,#chains.left.fingers))
  return true
 end
 function flush.frame()
  local want=data.flush.enabled~=false and not flush.off_session and valid(S.local_pawn) and S.transition_active~=true and not v94.pc_open
   and S.respawn_window_active~=true and S.controller_owned_hands~=false
  if not want then flush.stop(data.flush.enabled==false and 'switched off' or nil);return end
  local started=os.clock()
  if not flush.ensure() then flush.stop(nil);return end
  local fp,twin=S.fp_arms,flush.twin
  -- Where the game keeps its arms, level (no head pitch / roll), and its animation pose.
  local l,r=fp:K2_GetComponentLocation(),fp:K2_GetComponentRotation()
  twin:K2_SetWorldLocationAndRotation(u.vector(l.X,l.Y,l.Z),u.rotator(0,r.Yaw,0),false,V.origin_setters:hit_result(),true)
  twin:CopyPoseFromSkeletalComponent(fp)
  local yaw=math.rad(r.Yaw)
  local side_vec={X=-math.sin(yaw),Y=math.cos(yaw),Z=0}
  local reach={}
  for side,c in pairs(flush.chains) do
   local vr=flush.vr_hand(side)
   if not vr then error('no VR '..side..' hand') end
   local t=vr:GetBoneTransformByName(c.hand,0)
   local pose={upper={pos=flush.p(twin:GetBoneTransformByName(c.upper,0)),rot=flush.q(twin:GetBoneTransformByName(c.upper,0))},
    lower={pos=flush.p(twin:GetBoneTransformByName(c.lower,0)),rot=flush.q(twin:GetBoneTransformByName(c.lower,0))},
    hand={pos=flush.p(twin:GetBoneTransformByName(c.hand,0)),rot=flush.q(twin:GetBoneTransformByName(c.hand,0))}}
   local sol,why=M.flush_lib.solve(pose,{pos=flush.p(t),rot=flush.q(t)},M.flush_lib.pole(side_vec,side=='left'))
   if not sol then error(side..': '..tostring(why)) end
   if sol.shoulder_moved then twin:SetBoneLocationByName(c.upper,u.vector(sol.upper_pos.X,sol.upper_pos.Y,sol.upper_pos.Z),0) end
   twin:SetBoneRotationByName(c.upper,flush.rot(sol.upper_rot),0)
   twin:SetBoneRotationByName(c.lower,flush.rot(sol.lower_rot),0)
   twin:SetBoneRotationByName(c.hand,flush.rot(sol.hand_rot),0)
   twin:SetBoneLocationByName(c.hand,u.vector(sol.hand_pos.X,sol.hand_pos.Y,sol.hand_pos.Z),0)
   -- our finger poses (grips, live animations): joint-local, copied across
   for _,f in ipairs(c.fingers) do
    pcall(function()
     local lr=km:ComposeTransforms(vr:GetBoneTransformByName(f.bone,0),km:InvertTransform(vr:GetBoneTransformByName(f.parent,0)))
     local tp=twin:GetBoneTransformByName(f.parent,0)
     twin:SetBoneRotationByName(f.bone,km:TransformRotation(tp,km:TransformRotation(lr,u.rotator(0,0,0))),0)
    end)
   end
   reach[side]=sol
  end
  if not flush.active then
   flush.active=true
   pcall(function() twin:SetVisibility(true,false);twin:SetHiddenInGame(false,false) end)
   flush.show_vr_hands(false)
   if flush.logged<20 then
    flush.logged=flush.logged+1
    d.log(string.format('FLUSH ARMS on | upper/fore cm right=%.0f/%.0f left=%.0f/%.0f',reach.right.a,reach.right.b,reach.left.a,reach.left.b))
   end
  end
  flush.frames=flush.frames+1
  flush.cost=flush.cost+(os.clock()-started)
  flush.slides=(flush.slides or 0)+((reach.right.shoulder_moved and 1 or 0)+(reach.left.shoulder_moved and 1 or 0))
 end
 ui_place:recover()
 -- V221: UEVR stops moving everything that follows a controller after this many
 -- seconds without a button or stick (the menu cursor then froze). 30 -> the longest it allows.
 pcall(function() local was=tonumber(mod_value('VR_MotionControlsInactivityTimer')) or 0;if was<99 then vr.set_mod_value('VR_MotionControlsInactivityTimer','100.000000');d.log('CONTROLLERS: UEVR idle timer set to 100 s (was '..tostring(was)..')') end end)
 -- V109: every start begins from the kept layout, whatever UEVR's file holds.
 do
  local changed={}
  for _,key in ipairs(UI_HOME_KEYS) do
   local now=mod_value(key)
   if now~=nil and now~=data.ui_home[key] and (tonumber(now)==nil or math.abs((tonumber(now) or 0)-(tonumber(data.ui_home[key]) or 0))>0.0005) then
    changed[#changed+1]=key..' '..tostring(now)..' -> '..tostring(data.ui_home[key])
    pcall(vr.set_mod_value,key,data.ui_home[key])
   end
  end
  if #changed>0 then d.log('MENU LAYOUT put back at start | '..table.concat(changed,' | ')) end
 end
 if d.mouse and d.mouse.setPlaneProvider then
  d.mouse.setPlaneProvider(function(aspect)
   local monitor=v104.panel and v104.panel() or nil -- V342: the giant monitor at a PC
   if monitor then return monitor end
   local tilt=v103.tilt_panel and v103.tilt_panel() or nil -- V230
   if tilt then return tilt end
   local panel=ui_place:panel(aspect) or hud:panel(aspect)
   if panel then panel.world_scale=tonumber(mod_value('VR_WorldScale')) or 1 end
   return panel
  end)
 end
 v94.ui_scale=function() return ui_place.scale end
 v94.ui_shown=function(size) ui_place:size_now(size) end
 -- V104: the player's aim method must never stay switched off. V103's log
 -- showed `aim_was=0` for a whole session: UEVR had saved "aim off" into its
 -- own settings while a PC was open in an earlier session, the session that
 -- should have put it back crashed at load, and nothing noticed afterwards -
 -- so the gun followed the right stick like the flat game. Now the method in
 -- use during normal play is remembered, and whenever aim is found off with no
 -- menu, PC or main menu open, it is put back.
 data.aim_home=require('libs/abiotic_handedness').aim_for_session(data.aim_home) -- V346: a stored right-hand aim is not put back in a left-handed session
 local function aim_guard(menu)
  if menu or v94.pc_open or pc_view.base or ui_hold.base or menu_view.base or ui_place.phase~='idle' or S.transition_active==true or S.respawn_window_active==true then v103.aim_checked=nil;return end
  local now=os.clock()
  -- not in the first moment after a menu closes: its own put-back comes first
  if not v103.aim_checked then v103.aim_checked=now+0.5;return end
  if now<v103.aim_checked then return end
  v103.aim_checked=now+1.0
  local ok,method=pcall(vr.get_aim_method)
  method=ok and tonumber(method) or nil
  if not method then return end
  if method==0 then
   local home=(data.aim_home and data.aim_home>=2) and data.aim_home or AIM_RIGHT
   local set_ok=pcall(vr.set_aim_method,home)
   v103.aim_repairs=(v103.aim_repairs or 0)+1
   if v103.aim_repairs<=10 then d.log('AIM GUARD: UEVR aim was switched off with no menu open; put back to method '..tostring(home)..' (right hand) | ok='..tostring(set_ok)) end
  elseif method==AIM_RIGHT and data.aim_home~=method then
   data.aim_home=method;save()
  end
 end
 if steady.late then
  -- As late as possible: after UEVR has worked out this frame's view offset.
  steady.late_extra=function()
   if not hud.active then return end
   local now=os.clock()
   local ok,why=pcall(hud.frame,hud,now-(v103.hud_at or now))
   v103.hud_at=now
   if not ok and not v103.hud_reported then v103.hud_reported=true;d.log('HUD BODY frame failed: '..tostring(why)) end
  end
 end
 -- ---- V107: crouch by crouching, seated play, height; more haptics; throws -----
 data.posture=type(data.posture)=='table' and data.posture or {}
 data.feel=type(data.feel)=='table' and data.feel or {}
 local v107={stand_eye=nil,stand_for=0,hand=nil,reported=false,drop_logged=0}
 local function pawn_flag(name) return valid(S.local_pawn) and peek(S.local_pawn,name)==true end
 local posture=posture_lib.new({settings=data.posture,log=d.log,save=save,now=os.clock,
  in_vehicle=function() return shared.afvr_in_vehicle==true or S.v266_ride~=nil end, -- V274
  -- V108: the engine's own flag first (the V107 name is the animation's, not the character's)
  is_crouching=function()
   local pawn=S.local_pawn
   if not valid(pawn) then return false end
   -- V254: the names this character really has, found once per character
   -- (a name it does not have was a failed lookup every frame)
   if v107.crouch_pawn~=pawn then
    v107.crouch_pawn=pawn;v107.crouch_names={}
    for _,name in ipairs({'bIsCrouched','IsCrouching','Crouched'}) do
     local ok,v=pcall(function() return pawn[name] end)
     if ok and v~=nil then v107.crouch_names[#v107.crouch_names+1]=name end
    end
   end
   for _,name in ipairs(v107.crouch_names) do
    if peek(pawn,name)==true then return true end
   end
   local on=false
   pcall(function() on=pawn.Mesh:GetAnimInstance().IsCrouching==true end)
   return on
  end,
  toggle_crouch=function() S.local_pawn:ToggleCrouch() end,
  get_camera=function() return tonumber(mod_value('VR_CameraUpOffset')) or 0 end,
  set_camera=function(v) vr.set_mod_value('VR_CameraUpOffset',string.format('%.6f',v)) end,
  -- How far the game's own camera has come down from its standing height (cm).
  crouch_drop=function(crouching)
   local pawn=S.local_pawn
   if not valid(pawn) then return 0 end
   local eye=pawn:GetController().PlayerCameraManager:GetCameraLocation().Z-(pawn:K2_GetActorLocation().Z-pawn.CapsuleComponent:GetScaledCapsuleHalfHeight())
   if not crouching then
    v107.stand_for=v107.stand_for+1
    -- standing for a while: this is the standing eye height
    if v107.stand_for>90 then v107.stand_eye=v107.stand_eye and (v107.stand_eye*0.9+eye*0.1) or eye end
   else
    if v107.stand_for>0 and v107.stand_eye and v107.drop_logged<4 then v107.drop_pending=os.clock()+0.8 end
    v107.stand_for=0
   end
   if not v107.stand_eye then return 0 end
   local drop=v107.stand_eye-eye
   if v107.drop_pending and os.clock()>=v107.drop_pending then
    v107.drop_pending=nil;v107.drop_logged=v107.drop_logged+1
    d.log(string.format('POSTURE crouch view | game_camera_came_down_cm=%.0f | standing_eye_height_cm=%.0f',drop,v107.stand_eye))
   end
   return crouching and drop or 0
  end})
 posture:recover()
 -- V180: the start menu view moved forward (UEVR camera forward offset, only while the main menu level is loaded)
 data.menu_forward=type(data.menu_forward)=='table' and data.menu_forward or {}
 local v180={menu=false,world=nil,poll=0}
 local menu_forward=menu_forward_lib.new({settings=data.menu_forward,log=d.log,save=save,
  get=function() return tonumber(mod_value('VR_CameraForwardOffset')) or 0 end,
  set=function(v) vr.set_mod_value('VR_CameraForwardOffset',string.format('%.6f',v)) end})
 menu_forward:recover()
 -- V192: offsets an earlier session left wrong (doubled start-menu forward, a view far under the floor)
 pcall(function()
  local f,r,u=mod_value('VR_CameraForwardOffset'),mod_value('VR_CameraRightOffset'),mod_value('VR_CameraUpOffset')
  local fix=menu_forward_lib.repair(f,r,u,data.menu_forward.forward)
  if fix then
   if fix.forward then vr.set_mod_value('VR_CameraForwardOffset',string.format('%.6f',fix.forward));if type(data.menu_forward.camera)=='table' then data.menu_forward.camera={base=0,open=false} end end
   if fix.right then vr.set_mod_value('VR_CameraRightOffset',string.format('%.6f',fix.right)) end
   if fix.up then vr.set_mod_value('VR_CameraUpOffset',string.format('%.6f',fix.up)) end
   save()
   d.log('CAMERA REPAIR: UEVR camera offsets left wrong by an earlier session | forward='..tostring(f)..' right='..tostring(r)..' up='..tostring(u)..' | put back: forward='..tostring(fix.forward)..' right='..tostring(fix.right)..' up='..tostring(fix.up))
  end
 end)
 -- V180: UEVR's own menu (Insert) back to a readable size if it has shrunk
 pcall(function()
  local now_size=mod_value('UI_Framework_Size')
  local fix=menu_forward_lib.uevr_menu_size(now_size)
  if fix then vr.set_mod_value('UI_Framework_Size',string.format('%.6f',fix));d.log('UEVR MENU: size '..tostring(now_size)..' was too small; set to '..fix) end
 end)
 -- V266: "UEVR menu is really close to my face". Its size had gone from 2.28 to 5.76 at the
 -- same 2.1 m (config.txt, 2026-11-23): two and a half times as big, which reads as "in your
 -- face". Once: a size above 3.5 goes back to 2.3 and a distance under 1.5 m to 2.1 m.
 -- After that the UEVR sliders are yours again.
 pcall(function()
  if data.uevr_menu_v266==true then return end
  data.uevr_menu_v266=true
  local size,dist=tonumber(mod_value('UI_Framework_Size')),tonumber(mod_value('UI_Framework_Distance'))
  local did={}
  if size and size>3.5 then vr.set_mod_value('UI_Framework_Size','2.300000');did[#did+1]='size '..tostring(size)..' -> 2.3' end
  if dist and dist<1.5 then vr.set_mod_value('UI_Framework_Distance','2.100000');did[#did+1]='distance '..tostring(dist)..' -> 2.1' end
  save()
  d.log('UEVR MENU (V266, once): '..(#did>0 and table.concat(did,' | ') or ('left as it is | size='..tostring(size)..' distance='..tostring(dist))))
 end)
 -- the main menu level by name: the level-change callback, plus a once-a-second
 -- look at the world (the first main menu after launch has no level change)
 function v180.frame()
  local now=os.clock()
  if now-v180.poll>=1.0 then
   v180.poll=now
   -- only a NEW world name counts (the level-change callback is ahead of it)
   local n=nil;pcall(function() n=u.get_world():get_full_name() end)
   if n and n~=v180.world then v180.world=n;v180.menu=menu_forward_lib.is_menu(n) end
  end
  menu_forward:frame(v180.menu)
 end
 local feel=feel_lib.new({settings=data.feel,log=d.log,now=os.clock,
  buzz=function(hand,strength,time) pcall(V.pulse_haptic,hand=='left' and left or right,time,160.0,strength,'other') end,
  state=function()
   local pawn=S.local_pawn
   if not valid(pawn) then return nil end
   return {health=tonumber(pawn:GetTotalHealth()),max=tonumber(pawn:GetMaxTotalHealth()),reloading=peek(pawn,'IsReloading')==true,dead=peek(pawn,'IsDead')==true or peek(pawn,'IsDBNO')==true}
  end,
  -- V254: 15 times a second, every frame only while a throw is held
  throw_held=function()
   local now=os.clock()
   if v107.throw_on or now-(v107.throw_at or -1)>=0.066 then v107.throw_at=now;v107.throw_on=pawn_flag('IsWeaponThrowHeld') end
   return v107.throw_on==true
  end,
  throw_progress=function() return tonumber(peek(S.local_pawn,'WeaponHoldThrowProgress')) end,
  set_throw_progress=function(v) S.local_pawn.WeaponHoldThrowProgress=v end})
 -- V254: this cost 0.77 ms every frame (V252 log: the crouch check, the game camera's
 -- height and the dead / down flags were read every frame). Now the crouch and height
 -- work runs 10 times a second, and every frame for 1.5 s after anything about crouching
 -- changed (so the view still follows a crouch smoothly). Dead / down: 5 times a second.
 v107.pf={acc=0,fast_until=0,flags_at=-1,busy_flags=false,toggles=-1,comp=0}
 local function posture_feel_frame(dt,menu)
  local pf=v107.pf
  local now=os.clock()
  local head_y,speed=nil,nil
  pcall(function()
   if not v103.vec then v103.vec=UEVR_Vector3f.new();v103.quat=UEVR_Quaternionf.new() end
   local p,q=v103.vec,v103.quat
   vr.get_pose(vr.get_hmd_index(),p,q);head_y=p.y
   vr.get_pose(AFVR_HANDS.right_index(),p,q)
   local last=v107.hand
   if last and dt and dt>0 then speed=math.sqrt((p.x-last.x)^2+(p.y-last.y)^2+(p.z-last.z)^2)/dt end
   v107.hand={x=p.x,y=p.y,z=p.z}
  end)
  if now-pf.flags_at>=0.2 then pf.flags_at=now;pf.busy_flags=pawn_flag('IsDead') or pawn_flag('IsDBNO') end
  local busy=v256.inv or menu or not valid(S.local_pawn) or S.transition_active==true or S.respawn_window_active==true or menu_view.base~=nil or pf.busy_flags
  pf.acc=pf.acc+(tonumber(dt) or 0)
  local riding=shared.afvr_in_vehicle==true or S.v266_ride~=nil -- V274
  if (data.perf or {}).posture_every_frame==true or now<pf.fast_until or pf.acc>=0.1 or busy~=pf.last_busy or riding~=pf.last_riding then
   pf.last_riding=riding
   posture:frame(math.max(tonumber(dt) or 0,pf.acc),head_y,busy)
   pf.acc=0;pf.last_busy=busy
   local comp=tonumber(posture.comp) or 0
   if posture.toggles~=pf.toggles or math.abs(comp-pf.comp)>0.3 then pf.fast_until=now+1.5 end
   pf.toggles=posture.toggles;pf.comp=comp
  end
  if not busy then feel:frame(dt,speed) end
 end
 -- ---- V228: every in-game menu on a tablet at the LEFT hand ----------------------
 -- See libs/abiotic_tablet.lua. UEVR's menu picture is placed at the hand and
 -- follows it; a dark slab is drawn behind it. PCs, the main menu and the
 -- respawn screen keep the big panel.
 data.tablet=M.tablet_lib.settings(data.tablet)
 v103.tab={parts={},shown=false}
 function v103.tab_aspect()
  local a=nil
  pcall(function() local st=d.mouse.getStatus();a=(tonumber(st.viewport_x) or 0)/(tonumber(st.viewport_y) or 0) end)
  if not a or a~=a or a<0.5 or a>4 then a=16/9 end
  return a
 end
 -- ---- V230: the tablet arrives; TEST: a tablet that turns with the wrist ---------
 -- The tilting tablet shows the game's own inventory screen (inventory, chests,
 -- benches, crafting, journal, trader: one game screen) on a flat panel in the
 -- world that follows the LEFT controller's position and tilt.
 -- How: the game's inventory screen sits inside its HUD. A RetainerBox (an
 -- engine box that draws what is inside it into a picture first) is put
 -- between the two, once, while no menu is open. The screen stays on the
 -- game's flat display, so keys, focus, cursor and clicks are untouched; the
 -- box's picture is also put on a panel in the world. UEVR's own flat picture
 -- is parked out of sight while the tilting tablet is up.
 -- Everything else (pause menu, hand down, any failure) is the upright tablet.
 v103.tilt={fails=0}
 function v103.tilt_name() v103.tilt.fname=v103.tilt.fname or u.fname_from_string('SlateUI');return v103.tilt.fname end
 function v103.tilt_wrap()
  local z=v103.tilt
  local pawn=S.local_pawn
  if not valid(pawn) then return false end
  local inv=peek(pawn,'InventoryReference')
  if not valid(inv) then return false end
  if valid(z.box) and z.inv_id==identity(inv) then
   local same=false
   pcall(function() local p=identity(inv:GetParent());same=p==z.box_id or (z.ov_id~=nil and p==z.ov_id) end)
   if same then
    -- V249: the layer for tooltips / popups, made while no menu is open
    if not valid(z.layer) and not (z.layer_fails and z.layer_fails>=2) and peek(pawn,'IsInventoryOpen')~=true and not v103.menu then pcall(v103.tilt_layer,inv) end
    return true
   end
  end
  if z.fails>=3 or os.clock()<(z.retry or 0) then return false end
  if peek(pawn,'IsInventoryOpen')==true or v103.menu or ui_place.phase~='idle' or S.transition_active==true then return false end
  z.retry=os.clock()+3
  z.box=nil;z.rt=nil;z.inv_id=nil;z.box_id=nil
  local why,made=nil,nil
  local ok,err=pcall(function()
   local parent=inv:GetParent()
   if not valid(parent) then why='the inventory screen has no parent';return end
   local kind=parent:get_class():get_fname():to_string()
   if kind=='RetainerBox' then z.box=parent;why='found the box from before';pcall(function() parent:SetVisibility(4) end);return end -- after a script reset
   -- V249: after a script reset with the popup layer in place: inventory > our overlay > the box
   if kind=='Overlay' then
    local up=nil;pcall(function() up=parent:GetParent() end)
    if valid(up) and up:get_class():get_fname():to_string()=='RetainerBox' then
     z.box=up;z.ov=parent;z.ov_id=identity(parent)
     pcall(function() local c=parent:GetChildAt(1);if valid(c) then z.layer=c end end)
     why='found the box from before (with its popup layer)';pcall(function() up:SetVisibility(4) end);return
    end
   end
   if kind~='Overlay' then why='the inventory screen sits in a '..kind..', not the HUD overlay';return end
   local box=u.spawn_object('Class /Script/UMG.RetainerBox',parent:get_outer())
   if not valid(box) then why='the engine gave no RetainerBox';return end
   made=box
   box:SetVisibility(4) -- V232: 4 = drawn, clicks go to what is inside. V230/V231 used 3, which is "nothing inside can be clicked": that is what made the inventory dead
   local slot=parent:AddChildToOverlay(box)
   if not valid(slot) then why='the box could not be added to the HUD';return end
   slot:SetHorizontalAlignment(0);slot:SetVerticalAlignment(0) -- fill, as the inventory's own slot was
   box:SetContent(inv)
   if identity(inv:GetParent())~=identity(box) then
    why='the inventory screen did not move into the box'
    if not valid(inv:GetParent()) then local back=parent:AddChildToOverlay(inv);back:SetHorizontalAlignment(0);back:SetVerticalAlignment(0) end
    return
   end
   z.box=box
  end)
  if valid(z.box) then
   z.inv_id=identity(inv);z.box_id=identity(z.box)
   if not valid(z.layer) then pcall(v103.tilt_layer,inv) end
   -- V231: the box only draws through a picture while the tilting tablet is up; otherwise it passes straight through
   z.retain=nil;v103.tilt_retain(false)
   d.log('TILT TABLET: the inventory screen is now drawn through a box (its picture can go on the tablet) | '..tostring(why or 'new box'))
   return true
  end
  z.fails=z.fails+1
  if valid(made) then pcall(function() made:RemoveFromParent() end) end
  d.log('TILT TABLET: could not set up ('..tostring(z.fails)..' of 3) | '..tostring(why or err)..' | menus use the upright tablet')
  return false
 end
 -- V231: in V230 the inventory stopped answering once it was drawn through the
 -- box (clicks did nothing, it could not be closed). The box now draws through
 -- a picture only while the tilting tablet is up, switched on a moment AFTER
 -- the game has opened the screen and given it the keyboard, and the screen is
 -- watched: if it loses the keyboard or stops noticing the cursor, the box is
 -- switched back to passing through and the upright tablet takes over.
 function v103.tilt_retain(on)
  local z=v103.tilt
  if not valid(z.box) or z.retain==on then return end
  local ok,err=pcall(function() z.box:SetRetainRendering(on) end)
  if ok then z.retain=on
  else z.broken=true;d.log('TILT TABLET: the box could not be switched '..(on and 'on' or 'off')..' | '..tostring(err)) end
 end
 -- does the inventory screen have the keyboard, and does it notice the cursor?
 function v103.tilt_input()
  local inv=valid(S.local_pawn) and peek(S.local_pawn,'InventoryReference') or nil
  if not valid(inv) then return nil,nil end
  local focus,hover=nil,nil
  pcall(function() local pc=uevr.api:get_player_controller(0);focus=inv:HasUserFocus(pc)==true or inv:HasFocusedDescendants()==true end)
  pcall(function() hover=inv:IsHovered()==true end)
  return focus,hover
 end
 -- give the keyboard back to the inventory screen, the way the game does when it opens it
 function v103.tilt_refocus()
  local inv=valid(S.local_pawn) and peek(S.local_pawn,'InventoryReference') or nil
  if not valid(inv) then return false end
  return (pcall(function() WidgetBlueprintLibrary:SetInputMode_GameAndUIEx(uevr.api:get_player_controller(0),inv,0,true,false) end))
 end
 function v103.tilt_stop(why,session)
  local z=v103.tilt
  z.active=false
  if session then z.broken=true else z.escape=true end
  v103.tilt_retain(false)
  local again=v103.tilt_refocus()
  local focus,hover=v103.tilt_input()
  d.log(string.format('TILT TABLET: stopped (%s) | %s | box passes through again | keyboard given back=%s | has_keyboard_now=%s notices_cursor_now=%s',
   session and 'for this session' or 'for this menu',tostring(why),tostring(again),tostring(focus),tostring(hover)))
 end
 function v103.tilt_watch(now)
  local z=v103.tilt
  local w=z.watch
  if not w then w={start=now,next=now+0.25,bad_focus=0,bad_hover=0,refocused=0};z.watch=w end
  if now<w.next then return end
  w.next=now+0.25
  local focus,hover=v103.tilt_input()
  if hover==true then w.ok_hover=true end
  local before=z.before or {}
  if not w.logged and now-w.start>=0.6 then
   w.logged=true
   z.input_logs=(z.input_logs or 0)+1
   if z.input_logs<=8 then
    d.log(string.format('TILT TABLET INPUT | before the picture: has_keyboard=%s notices_cursor=%s | with the picture: has_keyboard=%s notices_cursor=%s',
     tostring(before[1]),tostring(before[2]),tostring(focus),tostring(hover)))
   end
  end
  -- the keyboard: it had it before, and has lost it for 0.75 s
  if before[1]==true then
   if focus==false then w.bad_focus=w.bad_focus+1 else w.bad_focus=0 end
   if w.bad_focus>=3 then
    w.bad_focus=0
    if w.refocused<1 then
     w.refocused=w.refocused+1
     d.log('TILT TABLET: the inventory screen lost the keyboard; given back once | ok='..tostring(v103.tilt_refocus()))
    else
     -- V276: for this menu only (was the whole session: after a break away from the headset the
     -- game window lost the keyboard once and the tablet never came back until a restart)
     v103.tilt_stop('the inventory screen keeps losing the keyboard while it is drawn through the box',false)
     return
    end
   end
  end
  -- the cursor: it noticed it before, and has not once in 1.5 s since
  if before[2]==true and not w.ok_hover then
   if hover==false then w.bad_hover=w.bad_hover+1 end
   if w.bad_hover>=6 then v103.tilt_stop('the inventory screen does not notice the cursor while it is drawn through the box',false) end -- V276: this menu only
  end
 end
 -- the material the screen panel is drawn with (the engine's own "widget in the world" materials)
 function v103.tilt_base()
  local z=v103.tilt
  if valid(z.base) then return z.base end
  for _,name in ipairs({
   'MaterialInstanceConstant /Engine/EngineMaterials/Widget3DPassThrough_Opaque.Widget3DPassThrough_Opaque',
   'Material /Game/Blueprints/Widgets/ABF_WidgetMaterial.ABF_WidgetMaterial',
   'MaterialInstanceConstant /Engine/EngineMaterials/Widget3DPassThrough_Translucent.Widget3DPassThrough_Translucent',
   'Material /Engine/EngineMaterials/Widget3DPassThrough.Widget3DPassThrough'}) do
   local m=nil
   pcall(function() m=u.find_required_object(name) end)
   if valid(m) then z.base=m;z.base_name=name;return m end
  end
  return nil
 end
 -- Ask the box for its picture (once per opening; it is the same picture
 -- object unless the game rebuilt its HUD). The box only hands its picture to
 -- a material, so one is set for a few frames and taken off again.
 function v103.tilt_acquire(now)
  local z=v103.tilt
  if z.checked or z.no_picture then return end
  if not z.asking then
   local base=v103.tilt_base()
   if not base then z.no_picture=true;d.log('TILT TABLET: no screen material found; menus use the upright tablet');return end
   local ok,err=pcall(function() z.box:SetTextureParameter(v103.tilt_name());z.box:SetEffectMaterial(base) end)
   if not ok then z.no_picture=true;d.log('TILT TABLET: the box took no material | '..tostring(err));return end
   z.asking=now
   return
  end
  local rt=nil
  pcall(function() local mid=z.box:GetEffectMaterial();if valid(mid) then rt=mid:K2_GetTextureParameterValue(v103.tilt_name()) end end)
  if not valid(rt) and now-z.asking<1.5 then return end
  local cleared=pcall(function() z.box:SetEffectMaterial(nil) end)
  local still=nil
  pcall(function() still=z.box:GetEffectMaterial() end)
  z.asking=nil
  if valid(rt) then
   local id=identity(rt)
   if id~=z.rt_id then z.rt=rt;z.rt_id=id;z.rt_set=nil end
   z.checked=true
   z.got=(z.got or 0)+1
   if z.got<=3 then
    local w,h=-1,-1
    pcall(function() w,h=rt.SizeX,rt.SizeY end)
    d.log(string.format('TILT TABLET: picture ready | %sx%s | material=%s | flat_screen_back_to_normal=%s',tostring(w),tostring(h),tostring(z.base_name),tostring(cleared and not valid(still))))
    -- V272: the picture is as big as the game's window. 1707x960 on a 2560x1440 screen = Windows
    -- display scaling 150 pct shrinking the game (UEVR log: "Real backbuffer width: 1707").
    if z.got==1 and tonumber(w) and tonumber(w)<2000 then d.log('TILT TABLET: the picture is small because the game window is small (Windows display scaling). Sharper: AbioticFactor-Win64-Shipping.exe > Properties > Compatibility > Change high DPI settings > Override high DPI scaling: Application') end
   end
  else
   z.misses=(z.misses or 0)+1
   if z.misses>=2 and not valid(z.rt) then z.no_picture=true end
   z.checked=true -- not again this opening
   d.log('TILT TABLET: the box gave no picture ('..tostring(z.misses)..') | menus use the upright tablet'..(z.no_picture and ' for this session' or ' this time'))
  end
 end
 -- where the LEFT controller is and how it is turned, in "world metres" (world cm / (100 x world scale))
 function v103.tilt_hand(cm)
  local c=M.controllers_lib.getController(left,true)
  if not valid(c) then return nil end
  local l,f,r,up=c:K2_GetComponentLocation(),c:GetForwardVector(),c:GetRightVector(),c:GetUpVector()
  return {pos={x=l.X/cm,y=l.Y/cm,z=l.Z/cm},forward={x=f.X,y=f.Y,z=f.Z},right={x=r.X,y=r.Y,z=r.Z},up={x=up.X,y=up.Y,z=up.Z}}
 end

 -- ---- V278: the TRUE-PICTURE tablet ---------------------------------------------
 -- "I want native colors, native pictures. Crisp readable words and descriptions."
 -- A panel drawn in the world can never give that in this game: whatever it shows goes
 -- through the game's picture pipeline - a fixed exposure, the filmic tone curve, bloom
 -- at 7 times the engine's default with no threshold (Abiotic_DefaultPostProcess: every
 -- bright part of the menu lays a haze over the dark parts = "washed out, bright"),
 -- shadow desaturation, then temporal anti-aliasing (soft text). V242-V276 worked on the
 -- curve only.
 -- The flat game's own picture, untouched, is what UEVR hands to the headset as its flat
 -- "UI" picture: exact colours, sharp at the headset's own resolution, steady in the room
 -- even when the game's frame rate dips, and it costs nothing to draw. Until now that
 -- picture could only stand upright ("floating hud"). UEVR can lean it: with decoupled
 -- pitch and its "UI adjust" on, the picture is tilted by the GAME VIEW's pitch (which,
 -- with decoupled pitch, does not tilt what you see). So while the tablet is up:
 --  * UEVR aim is paused as for every menu (so the game view stays where it is put);
 --  * the game view is pitched down by the lean wanted (SetControlRotation; yaw untouched);
 --  * UEVR's distance / offsets put the picture's middle where the tablet's middle is
 --    (libs/abiotic_ui_place.lua: lean_offset, at_point - worked out from the pitch the
 --    game view really has, so the place is right even if the pitch is not taken);
 --  * place, lean and size come from the SAME settings and the same carry / resize code as
 --    the tilting tablet (tilt_frame, grab_step): opens at the LEFT hand, LEFT trigger
 --    carries it, both triggers resize it.
 -- It comes along with the LEFT hand, but holds still while the hand is still (a picture
 -- that copies every tremor of the hand is hard to read, and UEVR's picture moves in steps
 -- at the game's frame rate): libs/abiotic_tablet.lua sticky. "ride" off = it stays in
 -- the room where it opened. Standing still it is kept in ROOM space, so it is steady
 -- however the head moves.
 -- Limits: it keeps facing the way you faced when it opened (UEVR turns the picture by its
 -- view offset, which is only lined up when a menu opens) and cannot roll.
 -- Nothing is wrapped, copied or re-parented: no box, no second picture, no popup scan,
 -- and the inventory keeps the keyboard the normal way (the V230-V276 "screen went dead").
 v103.nat={}
 function v103.nat_on() local T=data.tablet;return T.on==true and T.true_picture~=false end
 -- V340 ("I want pc functionality on the tablet"): an in-game PC's screen is the same flat
 -- picture the inventory is (the hands script moves the PC's own screen onto it), so it can go
 -- on the true-picture tablet too: at the LEFT hand, carried with the LEFT trigger, resized
 -- with both. Two differences from the inventory:
 --  * it stands upright (no lean). The lean is made by pitching the game's view, and at a PC
 --    the game's view is held still on purpose (the PC view lock); nothing here touches it.
 --  * the PC's own zoom (scroll) is not used while it is on the tablet - resize the tablet.
 -- LEFT hand down when the PC opens: the big screen in front of you, as before.
 -- V341: "PC on tablet is a bad idea": off. It is only used when data.tablet.pc is set to true by hand.
 function v103.pc_tab() return S.pc_overlay_active==true and data.tablet.pc==true and v103.nat_on() end
 -- what the tablet is for right now: the inventory, or a PC
 function v103.tab_menu() return v103.pc_tab() or v103.inv_open() end
 v94.pc_on_tablet=function() return v103.nat.up==true and v103.nat.pc==true end
 function v103.nat_decoupled()
  local n=v103.nat
  local now=os.clock()
  if n.dp_at==nil or now-n.dp_at>5 then
   n.dp_at=now
   local v=mod_value('VR_DecoupledPitch')
   n.dp=(v=='true' or v=='1')
   if not n.dp and not n.dp_logged then n.dp_logged=true;d.log('TABLET (true picture): UEVR "decoupled pitch" is off, so the picture cannot lean; it stands upright') end
  end
  return n.dp==true
 end
 -- the game view's pitch now (degrees, up = +) and the player controller
 function v103.nat_pitch()
  local pc=uevr.api:get_player_controller(0)
  if not valid(pc) then return nil,nil end
  local p=nil
  pcall(function() local m=pc.PlayerCameraManager;if valid(m) then p=m:GetCameraRotation().Pitch end end)
  if tonumber(p)==nil then pcall(function() p=pc:GetControlRotation().Pitch end) end
  p=tonumber(p)
  if not p then return nil,pc end
  p=p%360;if p>180 then p=p-360 end
  return p,pc
 end
 -- keeps the game view pitched at want (degrees); returns the pitch it has now
 function v103.nat_hold_pitch(want)
  local n=v103.nat
  local seen,pc=v103.nat_pitch()
  if not valid(pc) or n.pitch_err then return seen end
  local ok,err=pcall(function()
   local r=pc:GetControlRotation()
   local cur=(tonumber(r.Pitch) or 0)%360;if cur>180 then cur=cur-360 end
   if math.abs(cur-want)>0.05 then
    if n.pitch_home==nil then n.pitch_home=cur end -- what it was, for closing
    pc:SetControlRotation(u.rotator(want,r.Yaw,r.Roll));n.sets=(n.sets or 0)+1
   end
  end)
  if not ok and not n.pitch_err then n.pitch_err=true;d.log('TABLET (true picture): the game view could not be pitched; the picture keeps the pitch the game view has | '..tostring(err)) end
  return seen
 end
 -- closing: the game view gets the pitch back that it had (with controller aim UEVR sets it
 -- again anyway; with aim off it would otherwise stay looking down)
 function v103.nat_release_pitch()
  local n=v103.nat
  local home=n.pitch_home
  n.pitch_home=nil
  if home==nil then return end
  pcall(function()
   local pc=uevr.api:get_player_controller(0)
   if not valid(pc) then return end
   local r=pc:GetControlRotation()
   pc:SetControlRotation(u.rotator(home,r.Yaw,r.Roll))
  end)
 end
 -- a frame in world metres -> its middle and its "away" in UEVR's room space (through the head, which is known in both)
 function v103.nat_to_room(pose,anchor,cm,f)
  local l,fw,r,up=anchor:K2_GetComponentLocation(),anchor:GetForwardVector(),anchor:GetRightVector(),anchor:GetUpVector()
  local function dir(v) return ui_place_lib.rotate(pose.head_rotation,{x=v.x*r.X+v.y*r.Y+v.z*r.Z,y=v.x*up.X+v.y*up.Y+v.z*up.Z,z=-(v.x*fw.X+v.y*fw.Y+v.z*fw.Z)}) end
  local rel=dir({x=f.c.x-l.X/cm,y=f.c.y-l.Y/cm,z=f.c.z-l.Z/cm})
  return {x=pose.head.x+rel.x,y=pose.head.y+rel.y,z=pose.head.z+rel.z},dir(f.away)
 end
 -- UEVR's picture as it stands now, as a frame in world metres (nil when no menu is placed)
 function v103.nat_world_frame(aspect,cm)
  local anchor=ensure_head_anchor()
  local panel=anchor and ui_place:panel(aspect) or nil
  if not panel then return nil end
  local l,f,r,upv=anchor:K2_GetComponentLocation(),anchor:GetForwardVector(),anchor:GetRightVector(),anchor:GetUpVector()
  local function dir(p) return {x=r.X*p.x+upv.X*p.y-f.X*p.z,y=r.Y*p.x+upv.Y*p.y-f.Y*p.z,z=r.Z*p.x+upv.Z*p.y-f.Z*p.z} end
  local c=dir(panel.center)
  return {c={x=l.X/cm+c.x,y=l.Y/cm+c.y,z=l.Z/cm+c.z},right=dir(panel.right),up=dir(panel.up),away=dir(panel.away),half_w=panel.half_width,half_h=panel.half_height}
 end
 -- where the picture goes this frame (for the menu placer): point (room), size, lean
 function v103.nat_target(pose,following)
  local T,n,z,lib=data.tablet,v103.nat,v103.tilt,M.tablet_lib
  local now=os.clock()
  local anchor=ensure_head_anchor()
  if not anchor then return nil end
  local cm=100*(tonumber(mod_value('VR_WorldScale')) or 1)
  local aspect=v103.tab_aspect()
  local lean_ok=v103.nat_decoupled() and not v103.pc_tab() -- V340: a PC stands upright
  if not following then
   -- the LEFT hand must be held up and tracked, as for the other tablets (else: the big menu)
   if not lib.hand_ok(v103.left_hand(),pose.head) then return nil end
   local hand=v103.tilt_hand(cm)
   if not hand then return nil end
   local target=lib.tilt_frame(T,hand,aspect)
   n.up=true;n.opened=now;n.frames=0;n.shown_at=nil;n.closing=nil;n.hl=0;n.seen=nil;n.fast_until=now+1;n.said=nil;n.pitch_home=nil
   n.stick={};n.settled=false;n.ride_moving=false
   z.frame=target;z.placed=(T.ride==false) and target or nil;z.grab_rel=nil;z.size=nil;z.at=now
   do -- V288: a trigger already held when it opens does nothing until let go
    local held=((now-(v103.lt_at or -10)<=0.25) and v103.lt_value or 0)>lib.GRAB_OFF
    z.nat_down=held;z.nat_skip=held or nil
   end
   v103.tab.opened=now
   n.dirty=true
   n.opens=(n.opens or 0)+1
   n.pc=v103.pc_tab()
   if n.pc then
    n.pc_opens=(n.pc_opens or 0)+1
    if n.pc_opens<=6 then d.log('TABLET (true picture): an in-game PC is on the tablet (upright; LEFT trigger carries it, both triggers resize it) | times='..n.pc_opens) end
   end
  else
   n.frames=(n.frames or 0)+1
   -- the inventory was closed and opened again within the quarter second the menu takes to count as closed
   if n.closing then n.closing=nil;n.fast_until=now+0.5 end
   local lt=(now-(v103.lt_at or -10)<=0.25) and v103.lt_value or 0
   local rt=(now-(v103.rt_at or -10)<=0.25) and v103.rt_value or 0
   local moving=z.grab_rel~=nil or z.size~=nil
   local riding=T.ride~=false and z.placed==nil
   -- the hand is only read while it comes along with the hand, or a trigger is in use
   if n.shown_at and not n.closing and (moving or riding or lt>0.2 or rt>0.2) then
    local hand=v103.tilt_hand(cm)
    -- V288: HELD in the LEFT hand - it goes exactly where the hand goes (a light glide takes
    -- the shake out), like a tablet you hold. V278-V287 let it stand still until the hand had
    -- moved 4 cm away and then caught up ("float around and move relative to the hand").
    local follows=hand~=nil and riding and not moving
    -- set down in the room: before it is carried or resized again, the frame the carry works
    -- with is made from where the picture is now (the room may have moved through the world)
    if hand and not moving and n.point and not riding and (lt>0.2 or rt>0.2) then
     local wf=v103.nat_world_frame(aspect,cm)
     if wf then wf.half_w,wf.half_h=n.half_w,n.half_h;z.frame=wf;if z.placed then z.placed=wf end end
    end
    local target=follows and lib.tilt_frame(T,hand,aspect) or nil
    local ok_g,held,carrying=pcall(v103.grab_step,now,hand,target)
    if ok_g and held then
     z.frame=carrying and lib.follow_frame(z.frame,held,now-(z.at or now)) or held
    elseif target then z.frame=lib.follow_frame(z.frame,target,now-(z.at or now),lib.HOLD_FOLLOW) end
    z.at=now
    n.ride_moving=false;n.settled=true
    if not ok_g and not n.grab_err then n.grab_err=true;d.log('TABLET (true picture): trigger step failed: '..tostring(held)) end
    if moving or target or z.grab_rel~=nil or z.size~=nil then n.dirty=true;n.fast_until=now+0.5 end
   else
    n.ride_moving=false
    if shared.afvr_tablet_stretch==true then shared.afvr_tablet_stretch=false end
    if lt<=lib.GRAB_OFF then z.nat_down=false;z.nat_skip=nil end -- V288: the trigger was let go while nothing was read
   end
  end
  if n.dirty and z.frame then
   n.dirty=nil
   local point,away=v103.nat_to_room(pose,anchor,cm,z.frame)
   n.point=point
   n.want=lean_ok and lib.lean_of(away) or 0
   n.half_w,n.half_h=z.frame.half_w,z.frame.half_h
  end
  if not n.point then return nil end
  -- the lean: UEVR tilts its picture with the game view's pitch (view down = the picture swings
  -- down and faces up at you). lean_flip: the other way round, should that be how it turns out.
  local lean=nil
  local sgn=(T.lean_flip==true) and 1 or -1
  local settled=true
  if lean_ok then
   if n.seen==nil or now<(n.fast_until or 0) or now>=(n.pitch_at or 0) then
    n.pitch_at=now+0.2
    local seen=v103.nat_hold_pitch(sgn*n.want)
    if seen then n.seen=seen end
   end
   local have=n.seen or (sgn*n.want)
   settled=math.abs(have-sgn*n.want)<0.5
   lean=math.rad(math.max(-30,math.min(85,have*sgn)))
  end
  if not n.shown_at and following and ((n.frames>=2 and settled) or n.frames>=8) then n.shown_at=now end
  local hidden=n.shown_at==nil
  local k=(hidden or T.arrive==false) and 1 or lib.pop(now-n.shown_at)
  local out={point=n.point,size=n.half_h*2*k,width_cm=n.half_w*200,lean=lean,hidden=hidden,native=true}
  n.last=out
  if not hidden and not n.said then
   n.said=true
   if n.opens<=8 then
    local dx,dy,dz=n.point.x-pose.head.x,n.point.y-pose.head.y,n.point.z-pose.head.z
    d.log(string.format('TABLET (true picture): up | wide_cm=%.0f | lean_wanted_deg=%.0f | game_view_pitch_deg=%s (asked %.0f) | settled=%s | frames_out_of_sight=%d | from_eyes_m=%.2f | pitch_writes=%d | stays=%s | times=%d',
     n.half_w*200,n.want or 0,n.seen and string.format('%.1f',n.seen) or '?',sgn*(n.want or 0),tostring(settled),n.frames,math.sqrt(dx*dx+dy*dy+dz*dz),n.sets or 0,tostring(T.ride==false),n.opens))
   end
  end
  return out
 end
 -- the outline while the tablet is carried or resized (V278: "small highlight when moving it
 -- with left hand, showing the outline of the tablet"). k: 0..1; nothing is touched at 0.
 function v103.outline_k(now)
  local n,z=v103.nat,v103.tilt
  local want=(z.grab_rel~=nil or z.size~=nil or n.ride_moving==true) and 1 or 0
  local dt=math.min(0.1,math.max(0,now-(n.hl_at or now)));n.hl_at=now
  local k=n.hl or 0
  if want>k then k=math.min(1,k+dt/0.08) elseif want<k then k=math.max(0,k-dt/0.16) end
  n.hl=k
  return k
 end
 function v103.outline_draw(frame,cm,world,k)
  local t=v103.tab
  if k<=0.001 or data.tablet.outline==false then
   if t.outline_on then
    t.outline_on=false
    for i=1,4 do local c=t.parts['o'..i];if valid(c) then pcall(function() c:SetVisibility(false,false) end) end end
   end
   return
  end
  if not valid(t.parts.o1) then
   if os.clock()<(t.o_retry or 0) then return end
   t.o_retry=os.clock()+3
   for i=1,4 do t.parts['o'..i]=hb_cube('AbioticVR_V278_TabletOutline'..i,0.30,0.85,1.0) end
   if not valid(t.parts.o1) then return end
  end
  local bars=M.tablet_lib.outline(frame,0.01,k)
  local rot=M.tablet_lib.rotator({X=frame.away.x,Y=frame.away.y,Z=frame.away.z},{X=frame.right.x,Y=frame.right.y,Z=frame.right.z})
  local turn=u.rotator(rot.Pitch,rot.Yaw,rot.Roll)
  local hit=V.origin_setters:hit_result()
  for i=1,4 do
   local c,b=t.parts['o'..i],bars[i]
   if valid(c) then
    c:K2_SetWorldLocationAndRotation(u.vector(b.c.x*cm,b.c.y*cm,b.c.z*cm),turn,false,hit,false)
    c:SetWorldScale3D(u.vector(bars.thick*world,b.wide*world,b.tall*world))
    if not t.outline_on then pcall(function() c:SetVisibility(true,false);c:SetHiddenInGame(false,false) end) end
   end
  end
  t.outline_on=true;t.shown=true
 end
 function v103.tab_target(pose,following)
  local T=data.tablet
  local z=v103.tilt
  if T.on~=true then z.active=false;return nil end
  if (S.pc_overlay_active==true and not v103.pc_tab()) or menu_view.base~=nil or S.respawn_window_active==true then z.active=false;return nil end
  -- V262: only the inventory goes on a tablet (V340: and an in-game PC). Every other menu opens as the big floating
  -- menu, as it did before the tablets ("Menu huds shouldnt be tablet only inventory").
  -- data.tablet.others=true (HUD & Menus) = other menus on the upright tablet as in V228-V261.
  local n=v103.nat
  if T.others~=true and not v103.tab_menu() then
   z.active=false
   -- V278: the inventory has gone: its picture leaves the tablet at once (for the quarter
   -- second until the menu counts as closed, the HUD used to be shown on the tablet)
   if following and n.up and n.last then
    if not n.closing then n.closing=os.clock();pcall(v103.nat_release_pitch) end
    return {point=n.last.point,size=n.last.size,width_cm=n.last.width_cm,lean=n.last.lean,hidden=true,native=true}
   end
   return nil
  end
  -- V278: the true-picture tablet (the inventory only)
  if v103.nat_on() and v103.tab_menu() and (not following or n.up) then
   local okn,out=pcall(v103.nat_target,pose,following)
   if not okn then
    n.errors=(n.errors or 0)+1
    if n.errors<=3 then d.log('TABLET (true picture): failed | '..tostring(out)) end
    out=nil
   end
   if out or following then return out end
   n.up=false
   if v103.pc_tab() then z.active=false;return nil end -- V340: LEFT hand down: the big PC screen, as before
  end
  if n.up and not v103.tab_menu() then n.up=false end
  local t=v103.tab
  t.vec=t.vec or UEVR_Vector3f.new();t.quat=t.quat or UEVR_Quaternionf.new()
  vr.get_pose(AFVR_HANDS.left_index(),t.vec,t.quat)
  local hand={x=t.vec.x,y=t.vec.y,z=t.vec.z}
  if not M.tablet_lib.hand_ok(hand,pose.head) then
   -- while it is up it stays where it was; a menu opened with the hand down or not tracked is the big panel
   if not following and (t.misses or 0)<4 then
    t.misses=(t.misses or 0)+1
    d.log(string.format('TABLET: LEFT hand not held up or not tracked (%.2f,%.2f,%.2f); this menu opens as the big panel',hand.x or 0,hand.y or 0,hand.z or 0))
   end
   if not following then z.active=false end
   return nil
  end
  if following and z.broken and not z.closed_for_you and M.tablet_lib.hand_dropped(hand,pose.head) then
   -- V232 last way out: the tilting tablet was stopped and the screen still has no keyboard: close it the game's own way
   t.dropped=t.dropped or os.clock()
   if os.clock()-t.dropped>=M.tablet_lib.ESCAPE_S and v103.tilt_input()==false then
    z.closed_for_you=true
    local ok,err=pcall(function() peek(S.local_pawn,'InventoryReference'):CloseInventorySafely() end)
    d.log('TILT TABLET: the screen still had no keyboard; closed with the game\'s own close | ok='..tostring(ok)..(ok and '' or (' | '..tostring(err))))
   end
  else t.dropped=nil end
  local turn=ui_place_lib.conj(pose.offset)
  local away=ui_place_lib.rotate(turn,{x=0,y=0,z=-1})
  local right=ui_place_lib.rotate(turn,{x=1,y=0,z=0})
  local aspect=v103.tab_aspect()
  local now=os.clock()
  if not following then t.opened=now end
  t.point=M.tablet_lib.follow(following and t.point or nil,M.tablet_lib.centre(T,hand,pose.head,away,right,aspect),now-(t.at or now))
  t.at=now
  local size=M.tablet_lib.height_m(T,aspect)
  -- V230: it rises out of the hand
  local point=t.point
  local grow=nil
  if T.arrive~=false then
   local e=M.tablet_lib.arrive(now-(t.opened or now))
   if e<1 or not following then
    local drop=(T.lift_cm/100+size/2)*(1-e)
    point={x=point.x,y=point.y-drop,z=point.z}
   end
   grow={from=M.tablet_lib.ARRIVE_FROM,s=M.tablet_lib.ARRIVE_S}
  end
  return {point=point,size=size,width_cm=T.width_cm,grow=grow}
 end
 function v103.tab_hide()
  local t=v103.tab
  if not t.shown then return end
  t.shown=false;t.outline_on=false
  for _,c in pairs(t.parts) do if valid(c) then pcall(function() c:SetVisibility(false,false) end) end end
 end
 -- ---- V242: the box's picture with the right colours --------------------------
 -- The box paints the inventory in display-ready colours (every UI picture is).
 -- A screen material in the world reads a picture as raw light, so the mid
 -- tones came out far too bright - "gamma too high", V230-V240; a brightness
 -- setting cannot fix a curve, and nothing set on the box's own picture changes
 -- how it is painted. The engine's canvas, though, can copy one picture onto
 -- another and put a gamma curve on the copy (the target's TargetGamma). So
 -- each frame the box's picture is copied onto a picture of the mod's own with
 -- the display curve taken out, and that copy is what the screen shows.
 -- Before first use the copy is tried on a mid-grey test picture and read back
 -- once: that says whether the curve arrives, and which way round the engine
 -- wants it. If it does not arrive, the picture is copied twice, the second
 -- time multiplied onto itself (colour x colour, nearly the same curve).
 v103.lin={fails=0}
 function v103.lin_ready()
  local L=v103.lin
  if L.lib==false then return false end
  if valid(L.lib) and L.st then return true end
  local ok,err=pcall(function()
   L.lib=u.find_default_instance('Class /Script/Engine.KismetRenderingLibrary')
   if not valid(L.lib) then error('no rendering library') end
   local function v2(x,y) local v=u.get_struct_object('ScriptStruct /Script/CoreUObject.Vector2D',false);v.X=x;v.Y=y;return v end
   L.st={at=v2(0,0),size=v2(4,4),uv0=v2(0,0),uv1=v2(1,1),pivot=v2(0.5,0.5),got=v2(0,0),white=u.color_from_rgba(1,1,1,1,false)}
   pcall(function() L.ctx=u.get_struct_object('ScriptStruct /Script/Engine.DrawToRenderTargetContext',false) end)
  end)
  if not ok then L.lib=false;d.log('TABLET COLOURS: cannot be converted here | '..tostring(err));return false end
  return true
 end
 -- copies picture `src` over the whole of `dst` (w x h); twice = once more, multiplied onto itself
 function v103.lin_draw(src,dst,w,h,twice)
  local L=v103.lin
  local st=L.st
  local world=u.get_world()
  st.size.X=w;st.size.Y=h
  local canvas,ctx={},L.ctx or {}
  L.lib:BeginDrawCanvasToRenderTarget(world,dst,canvas,st.got,ctx)
  local ok,err=pcall(function()
   local c=canvas.result
   if not valid(c) then c=peek(world,'CanvasForRenderingToTarget') end
   if not valid(c) then error('the engine gave no canvas') end
   c:K2_DrawTexture(src,st.at,st.size,st.uv0,st.uv1,st.white,0,0.0,st.pivot) -- 0 = replace
   if twice then c:K2_DrawTexture(src,st.at,st.size,st.uv0,st.uv1,st.white,4,0.0,st.pivot) end -- 4 = multiply
  end)
  -- always closed: the engine keeps the canvas open until this call
  local closed=pcall(function() L.lib:EndDrawCanvasToRenderTarget(world,L.ctx or ctx.result or ctx) end)
  if not closed then L.end_failed=true end
  if not ok then error(err,0) end
  if not closed then error('the canvas could not be closed',0) end
 end
 -- the gamma to ask the copy for, for the chosen curve (2.2 = exactly the flat screen's)
 function v103.lin_gamma()
  local L=v103.lin
  if L.method~='curve' then return 0 end
  local want=math.max(1.4,math.min(3.2,tonumber(data.tablet.contrast) or 2.2))
  if data.tablet.native~=false then want=2.2 end -- V276
  local k=L.k or 1
  if L.invert then return want/k end
  return k/want
 end
 function v103.lin_probe()
  local L=v103.lin
  if L.method then return end
  if not v103.lin_ready() then L.method='off';return end
  local world=u.get_world()
  local base,a,a2,b=nil,nil,nil,nil
  local pa,p2,pb=nil,nil,nil
  local ok,err=pcall(function()
   local grey=u.color_from_rgba(0.5,0.5,0.5,1,false)
   local clear=u.color_from_rgba(0,0,0,0,false)
   local src=L.lib:CreateRenderTarget2D(world,4,4,2,grey,false)  -- 2 = plain 8-bit colour
   local dst=L.lib:CreateRenderTarget2D(world,4,4,6,clear,false) -- 6 = 16-bit float, raw light
   if not valid(src) or not valid(dst) then error('test pictures not made') end
   pcall(function() L.lib:ClearRenderTarget2D(world,src,grey) end)
   local function read(rt)
    local v=nil
    pcall(function() local c=L.lib:ReadRenderTargetRawPixel(world,rt,1,1,true);v=tonumber(c.R) end)
    if v~=nil and v~=v then v=nil end
    -- V243: an 8-bit picture reads back as 0-255 (a float one as 0-1); V242 took 127 for "too bright to test"
    if v~=nil and v>1.5 then v=v/255 end
    return v
   end
   local function power(v) if not v or not base or v<=0.001 or v>=0.999 or base<=0.001 or base>=0.999 then return nil end;return math.log(v)/math.log(base) end
   local function try(gamma,twice) dst.TargetGamma=gamma;v103.lin_draw(src,dst,4,4,twice);return read(dst) end
   base=read(src)
   a=try(1/2.2,false);pa=power(a)
   if pa and pa>1.7 and pa<2.7 then L.method='curve';L.invert=false;L.k=pa/2.2
   elseif pa and pa<0.65 then
    a2=try(2.2,false);p2=power(a2)
    if p2 and p2>1.7 and p2<2.7 then L.method='curve';L.invert=true;L.k=p2/2.2 end
   end
   -- V243: an 8-bit test picture is only ~0.4% exact; a measured curve this close to 2.2 is 2.2
   if L.k and math.abs(L.k-1)<0.08 then L.k=1 end
   if not L.method then
    b=try(0,true);pb=power(b)
    if pb and pb>1.6 and pb<2.4 then L.method='twice' end
   end
   if not L.method then
    -- nothing could be read back: the engine's curve is used unchecked. Read back and unchanged: no way found.
    if base==nil or a==nil then L.method='curve';L.invert=false;L.k=1;L.unchecked=true else L.method='none' end
   end
  end)
  if not ok then L.method=L.end_failed and 'off' or 'none';L.error=tostring(err) end
  local function f(v) return v and string.format('%.3f',v) or '?' end
  L.text=(L.method=='curve' and (L.unchecked and 'converted (could not be checked)' or 'converted by the engine (checked)'))
   or (L.method=='twice' and 'converted (second way; the "contrast" slider has no effect)')
   or 'NOT converted here - see the log'
  d.log(string.format('TABLET COLOURS: test with mid grey | grey=%s | engine curve: %s (power %s)%s | copied twice: %s (power %s) | using=%s%s%s',
   f(base),f(a),f(pa),a2 and (' other way round: '..f(a2)..' (power '..f(p2)..')') or '',f(b),f(pb),tostring(L.method),
   L.method=='curve' and (' invert='..tostring(L.invert)..' k='..f(L.k)) or '',L.error and (' | '..L.error) or ''))
  pcall(function() d.config.setLabel('afvr_v242_colour_status','Tilting tablet colours: '..L.text) end)
 end
 -- the picture to show this frame: the converted copy, or the box's own picture when that cannot be made
 function v103.lin_picture()
  local z,L=v103.tilt,v103.lin
  if not valid(z.rt) then return nil,nil end
  if L.off or data.tablet.convert==false then return z.rt,z.rt_id end
  if not L.method then v103.lin_probe() end
  if L.method~='curve' and L.method~='twice' then return z.rt,z.rt_id end
  local ok,err=pcall(function()
   local now=os.clock()
   if L.src_id~=z.rt_id or not valid(L.rt) or now>=(L.size_at or 0) then
    L.size_at=now+1
    local w,h=1920,1080
    pcall(function() local a,b=tonumber(z.rt.SizeX),tonumber(z.rt.SizeY);if a and b and a>=64 and b>=64 then w,h=a,b end end)
    if not valid(L.rt) or L.w~=w or L.h~=h then
     L.rt=L.lib:CreateRenderTarget2D(u.get_world(),w,h,6,u.color_from_rgba(0,0,0,0,false),false)
     if not valid(L.rt) then error('the copy picture was not made') end
     L.w,L.h=w,h;L.rt_id=identity(L.rt);L.gamma_set=nil
     L.made=(L.made or 0)+1
     if L.made<=4 then d.log(string.format('TABLET COLOURS: copy picture made | %dx%d | way=%s | times=%d',w,h,tostring(L.method),L.made)) end
    end
    L.src_id=z.rt_id
   end
   local g=v103.lin_gamma()
   if L.gamma_set~=g then L.rt.TargetGamma=g;L.gamma_set=g end
   v103.lin_draw(z.rt,L.rt,L.w,L.h,L.method=='twice')
   L.copies=(L.copies or 0)+1
  end)
  if not ok then
   L.fails=L.fails+1
   if L.fails<=3 then d.log('TABLET COLOURS: copy failed ('..L.fails..') | '..tostring(err)) end
   if L.fails>=3 or L.end_failed then
    L.off=true
    d.log('TABLET COLOURS: switched off for this session; the picture is shown as the box makes it (too bright)')
    pcall(function() d.config.setLabel('afvr_v242_colour_status','Tilting tablet colours: NOT converted (it failed) - see the log') end)
   end
   return z.rt,z.rt_id
  end
  return L.rt,L.rt_id
 end
 -- the screen panel of the tilting tablet: a flat panel showing the converted picture.
 -- see-through (like the floating menus: the picture's own transparency) or solid on black.
 -- V265: sharp = the see-through screen drawn MASKED (sharp under the game's TAA; see
 -- libs/abiotic_tablet.lua). The tinted glass behind it and the cursor dot stay translucent
 -- (they ask with sharp=false). The kind handed back is still 'glass' for both.
 function v103.tilt_material(glass,sharp)
  local z=v103.tilt
  z.bases=z.bases or {}
  if sharp==nil then sharp=glass and data.tablet.sharp~=false end
  local key=glass and (sharp and 'glass_sharp' or 'glass') or 'solid'
  local kind=glass and 'glass' or 'solid'
  if valid(z.bases[key]) then return z.bases[key],kind end
  local T='MaterialInstanceConstant /Engine/EngineMaterials/Widget3DPassThrough_Translucent.Widget3DPassThrough_Translucent'
  local O='MaterialInstanceConstant /Engine/EngineMaterials/Widget3DPassThrough_Opaque.Widget3DPassThrough_Opaque'
  local K='MaterialInstanceConstant /Engine/EngineMaterials/Widget3DPassThrough_Masked.Widget3DPassThrough_Masked'
  for _,name in ipairs(glass and (sharp and {K,T} or {T}) or {O}) do
   local m=nil
   pcall(function() m=u.find_required_object(name) end)
   if valid(m) then
    z.bases[key]=m
    if sharp then d.log('TILT TABLET: see-through screen material | '..(name==K and 'masked (sharp)' or 'translucent (no masked material found here; soft)')) end
    return m,kind
   end
  end
  if glass and not z.no_glass_logged then z.no_glass_logged=true;d.log('TILT TABLET: no see-through screen material here; the solid screen is used') end
  local m=v103.tilt_base()
  if m then return m,'solid' end
  return nil,nil
 end
 -- V267: the "sharp" see-through screen of V265 (masked) shows the menu's colours wrong
 -- (half-see-through parts of the picture are cut to all or nothing). Once, back to the
 -- see-through screen with the right colours; the box stays in the menu.
 -- V273: replaced. The marker was dropped by tablet.settings() at every start, so this switched
 -- the sharp screen off every time. Sharp is now on by default (libs/abiotic_tablet.lua).
 if data.tablet.v273_logged~=true then
  data.tablet.v273_logged=true
  d.log('TILT TABLET: sharp screen '..(data.tablet.sharp~=false and 'on' or 'off')..' (V273: on by default)')
 end
 function v103.tilt_screen()
  local z,t=v103.tilt,v103.tab
  local tex,tex_id=v103.lin_picture()
  local glass=data.tablet.see_through~=false
  local sharp=glass and data.tablet.sharp~=false -- V265
  local mode=glass and (sharp and 'sharp' or 'soft') or 'solid'
  if not valid(t.parts.screen) then
   if os.clock()<(z.screen_retry or 0) then return nil end
   z.screen_retry=os.clock()+3
   local base=v103.tilt_material(glass,sharp)
   if not base then return nil end
   local c,shape=nil,'plane'
   pcall(function() c=u.createStaticMeshComponent('StaticMesh /Engine/BasicShapes/Plane.Plane',{visible=false,collisionEnabled=false,tag='AbioticVR_V230_TiltScreen'}) end)
   if not valid(c) then
    shape='cube'
    pcall(function() c=u.createStaticMeshComponent('StaticMesh /Engine/BasicShapes/Cube.Cube',{visible=false,collisionEnabled=false,tag='AbioticVR_V230_TiltScreen'}) end)
   end
   if not valid(c) then z.broken=true;d.log('TILT TABLET: no panel could be made for the screen; menus use the upright tablet');return nil end
   pcall(V.v89_mark_local_only,c)
   pcall(function() c:SetCollisionEnabled(0,false) end);pcall(function() c:SetCastShadow(false) end);pcall(function() c:SetComponentTickEnabled(false) end)
   t.parts.screen=c;z.shape=shape;z.mid=nil;z.kind=nil
   if not valid(t.parts.dot) then
    t.parts.dot=hb_cube('AbioticVR_V230_TiltDot',0.55,1.0,0.6)
    -- V259: drawn after the screen (V253 gave the screen draw order 1; the dot then showed
    -- only through the see-through parts and went under every tile)
    pcall(function() t.parts.dot:SetTranslucentSortPriority(5) end)
   end
   d.log('TILT TABLET: screen panel made | shape='..shape)
  end
  if not valid(z.mid) or z.glass_made~=mode then
   local base,kind=v103.tilt_material(glass,sharp)
   local m=nil
   if base then pcall(function() m=t.parts.screen:CreateDynamicMaterialInstance(0,base,'AbioticVR_V242_TiltScreen_'..kind) end) end
   if not valid(m) then
    if not valid(z.mid) then z.broken=true;d.log('TILT TABLET: the screen panel took no material; menus use the upright tablet');return nil end
   else
    z.mid=m;z.kind=kind;z.shown_id=nil;z.bright_set=nil
    d.log('TILT TABLET: screen | '..(kind=='glass' and ('see-through, '..(sharp and 'sharp' or 'soft')) or 'solid'))
   end
   z.glass_made=mode
  end
  if z.shown_id~=tex_id and valid(tex) then
   pcall(function() z.mid:SetTextureParameterValue(v103.tilt_name(),tex) end)
   pcall(function() z.mid:SetScalarParameterValue(u.fname_from_string('OpacityFromTexture'),z.kind=='glass' and 1.0 or 0.0) end)
   pcall(function() z.mid:SetVectorParameterValue(u.fname_from_string('BackColor'),u.color_from_rgba(0,0,0,z.kind=='glass' and 0.0 or 1.0)) end)
   z.shown_id=tex_id
  end
  local b=tonumber(data.tablet.bright) or 1
  if data.tablet.native~=false then b=1 end -- V276: native colours
  if z.bright_set~=b then
   pcall(function() z.mid:SetVectorParameterValue(u.fname_from_string('TintColorAndOpacity'),u.color_from_rgba(b,b,b,1.0)) end)
   z.bright_set=b
  end
  pcall(v103.tilt_back,tex,tex_id)
  return t.parts.screen
 end
 -- V261: the cursor dot, drawn the same way as the screen itself. The first dot is a solid
 -- little box in front of the screen; it kept going under the tiles (V259's draw order had
 -- no effect on it). This one is a small panel with the screen's own see-through material
 -- and a later draw order (6; screen 1, glass -1), so it is drawn after the screen whatever
 -- the reason was. The box stays as it is behind it. Tried 3 times, then left out.
 function v103.tilt_dot2()
  local z,t=v103.tilt,v103.tab
  if valid(t.parts.dot2) then return t.parts.dot2 end
  if z.dot2_off or os.clock()<(z.dot2_retry or 0) then return nil end
  z.dot2_retry=os.clock()+5
  local ok,err=pcall(function()
   local base,kind=v103.tilt_material(true,false)
   if not base or kind~='glass' then error('no see-through material') end
   local lib=u.find_default_instance('Class /Script/Engine.KismetRenderingLibrary')
   local world=u.get_world()
   local rt=lib:CreateRenderTarget2D(world,8,8,6,u.color_from_rgba(0.55,1.0,0.6,1.0,false),false)
   if not valid(rt) then error('no picture for it') end
   pcall(function() lib:ClearRenderTarget2D(world,rt,u.color_from_rgba(0.55,1.0,0.6,1.0,false)) end)
   local c=u.createStaticMeshComponent('StaticMesh /Engine/BasicShapes/Plane.Plane',{visible=false,collisionEnabled=false,tag='AbioticVR_V261_TiltDot'})
   if not valid(c) then error('no panel') end
   pcall(V.v89_mark_local_only,c)
   pcall(function() c:SetCollisionEnabled(0,false) end);pcall(function() c:SetCastShadow(false) end);pcall(function() c:SetComponentTickEnabled(false) end)
   local m=c:CreateDynamicMaterialInstance(0,base,'AbioticVR_V261_TiltDot')
   if not valid(m) then pcall(u.detachAndDestroyComponent,c,true,true);error('the panel took no material') end
   m:SetTextureParameterValue(v103.tilt_name(),rt)
   -- solid whatever the picture's own see-through says, in the dot's colour
   pcall(function() m:SetScalarParameterValue(u.fname_from_string('OpacityFromTexture'),0.0) end)
   pcall(function() m:SetVectorParameterValue(u.fname_from_string('BackColor'),u.color_from_rgba(0.55,1.0,0.6,1.0)) end)
   pcall(function() m:SetVectorParameterValue(u.fname_from_string('TintColorAndOpacity'),u.color_from_rgba(1,1,1,1.0)) end)
   pcall(function() c:SetTranslucentSortPriority(6) end)
   t.parts.dot2=c;z.dot2_mid=m;z.dot2_rt=rt
   d.log('TILT TABLET: cursor dot made as a see-through panel drawn after the screen (V261)')
  end)
  if not ok then
   z.dot2_tries=(z.dot2_tries or 0)+1
   if z.dot2_tries>=3 then z.dot2_off=true end
   d.log('TILT TABLET: the second cursor dot could not be made ('..tostring(z.dot2_tries)..' of 3 tries) | '..tostring(err))
  end
  return t.parts.dot2
 end
 -- V253: tinted glass behind the see-through screen. The game's menu has see-through
 -- dark backgrounds; on the flat screen there is the game behind them, on the tablet
 -- the bright room shows through and the blacks turn grey ("washed out"). A second,
 -- see-through black panel just behind the screen darkens what shows through;
 -- "Glass darkness" sets how much (0 = clear as before, 1 = black).
 function v103.tilt_back(tex,tex_id)
  local z,t=v103.tilt,v103.tab
  local dark=math.max(0,math.min(1,tonumber(data.tablet.glass_dark) or 0.55))
  if data.tablet.see_through==false or dark<0.01 or z.kind~='glass' then z.back_on=false;return end
  if not valid(t.parts.back) then
   if os.clock()<(z.back_retry or 0) then z.back_on=false;return end
   z.back_retry=os.clock()+5
   local base=v103.tilt_material(true,false)
   local c=nil
   pcall(function() c=u.createStaticMeshComponent('StaticMesh /Engine/BasicShapes/Plane.Plane',{visible=false,collisionEnabled=false,tag='AbioticVR_V253_TiltGlass'}) end)
   if not valid(c) or not base then z.back_on=false;return end
   pcall(V.v89_mark_local_only,c)
   pcall(function() c:SetCollisionEnabled(0,false) end);pcall(function() c:SetCastShadow(false) end);pcall(function() c:SetComponentTickEnabled(false) end)
   local m=nil
   pcall(function() m=c:CreateDynamicMaterialInstance(0,base,'AbioticVR_V253_TiltGlass') end)
   if not valid(m) then pcall(u.detachAndDestroyComponent,c,true,true);z.back_on=false;return end
   t.parts.back=c;z.back_mid=m;z.back_dark=nil;z.back_tex=nil
   -- drawn before the screen (both are see-through, 4 mm apart)
   pcall(function() c:SetTranslucentSortPriority(-1) end)
   pcall(function() t.parts.screen:SetTranslucentSortPriority(1) end)
   d.log('TILT TABLET: tinted glass behind the screen made | darkness='..string.format('%.2f',dark))
  end
  if z.back_tex~=tex_id and valid(tex) then
   pcall(function() z.back_mid:SetTextureParameterValue(v103.tilt_name(),tex) end)
   pcall(function() z.back_mid:SetScalarParameterValue(u.fname_from_string('OpacityFromTexture'),0.0) end)
   pcall(function() z.back_mid:SetVectorParameterValue(u.fname_from_string('BackColor'),u.color_from_rgba(0,0,0,0)) end)
   z.back_tex=tex_id
  end
  if z.back_dark~=dark then
   pcall(function() z.back_mid:SetVectorParameterValue(u.fname_from_string('TintColorAndOpacity'),u.color_from_rgba(0,0,0,dark)) end)
   z.back_dark=dark
  end
  z.back_on=true
 end
 -- ---- V240: the tilting tablet takes the inventory on its own ----------------
 -- One clean tablet and nothing else: while the tilting tablet has the
 -- inventory, UEVR's flat picture is not moved at all (no menu placing, the HUD
 -- placing is only paused) - it is just made invisible where it is, and comes
 -- back exactly as it was when the inventory closes. The world is held still
 -- as for any menu.
 -- V254: "is the inventory open" is read once a frame (it was read three times)
 function v103.inv_open()
  local n=M.frame_no or 0
  if v103.inv_n~=n then v103.inv_n=n;v103.inv_v=valid(S.local_pawn) and peek(S.local_pawn,'IsInventoryOpen')==true end
  return v103.inv_v==true
 end
 function v103.tilt_base_ok()
  local T,z=data.tablet,v103.tilt
  if v103.nat_on() then return false end -- V278: the true-picture tablet has the inventory
  return T.on==true and T.tilt==true and valid(z.box) and not z.broken and not z.escape and not z.no_picture and not z.declined
   and not (z.checked and not valid(z.rt)) and S.pc_overlay_active~=true and menu_view.base==nil and S.respawn_window_active~=true
   and S.transition_active~=true and v103.inv_open()
 end
 -- V243: for a moment after the tilting tablet closes, nothing else shows the menu (the game's inventory
 -- takes a few frames to go; the upright tablet and UEVR's flat picture used to flash up in that time)
 v103.TILT_CLOSE_S=0.5
 function v103.tilt_skip()
  local z=v103.tilt
  return z.taking==true or v103.tilt_base_ok() or (z.closing_until~=nil and os.clock()<z.closing_until)
 end
 -- UEVR's flat picture out of sight where it is (tiny, far below), and back exactly as it was
 function v103.quad_park(on)
  if on==(v103.quad_parked==true) then return end
  if on then
   v103.quad_saved={size=mod_value('UI_Size'),y=mod_value('UI_Y_Offset')}
   pcall(vr.set_mod_value,'UI_Size','0.020000');pcall(vr.set_mod_value,'UI_Y_Offset','-10.000000')
   v103.quad_parked=true
  else
   v103.quad_parked=false
   local q=v103.quad_saved or {}
   if q.size~=nil then pcall(vr.set_mod_value,'UI_Size',tostring(q.size)) end
   if q.y~=nil then pcall(vr.set_mod_value,'UI_Y_Offset',tostring(q.y)) end
   if hud.active then hud.last=nil end
  end
 end
 function v103.left_hand()
  local t=v103.tab
  t.vec=t.vec or UEVR_Vector3f.new();t.quat=t.quat or UEVR_Quaternionf.new()
  vr.get_pose(AFVR_HANDS.left_index(),t.vec,t.quat)
  return {x=t.vec.x,y=t.vec.y,z=t.vec.z}
 end
 function v103.tilt_step(now)
  local z,t=v103.tilt,v103.tab
  local open=v103.inv_open()
  if not open then z.declined=nil;z.escape=nil;z.checked=nil;z.asking=nil;t.dropped=nil;z.closed_for_you=nil end
  local want=v103.tilt_base_ok()
  if want and not z.taking then
   local pose=v103.room_pose()
   local hand=v103.left_hand()
   if not pose or not M.tablet_lib.hand_ok(hand,pose.head) then
    -- hand down or not tracked: this opening is the big menu, as before
    z.declined=true;want=false
    if (t.misses or 0)<4 then t.misses=(t.misses or 0)+1;d.log('TILT TABLET: LEFT hand not held up or not tracked; this inventory opens as the big menu') end
   else
    z.taking=true;t.opened=now;z.watch=nil;z.before=nil
    v103.quad_park(true)
    pcall(function() ui_hold:opened() end)
    z.takes=(z.takes or 0)+1
    if z.takes<=6 then d.log('TILT TABLET: has the inventory | UEVR\'s flat picture made invisible where it is (not moved) | times='..z.takes) end
   end
  end
  if z.taking and not want then
   z.taking=false;z.active=false
   pcall(function() ui_hold:closed('menu closed') end)
   -- V243: UEVR's flat picture stays out of sight a moment longer (see TILT_CLOSE_S)
   if z.escape or z.broken then v103.quad_park(false) else z.closing_until=os.clock()+v103.TILT_CLOSE_S end
  end
  if z.closing_until and not z.taking and os.clock()>=z.closing_until then z.closing_until=nil;v103.quad_park(false) end
  if not z.taking then z.active=false;return end
  if now-(t.opened or now)<0.15 then z.active=false;return end -- V231: the game opens the screen first
  if z.retain~=true then z.before={v103.tilt_input()};z.watch=nil;v103.tilt_retain(true) end
  local tilt=false
  if z.retain==true then
   pcall(v103.tilt_acquire,now)
   tilt=valid(z.rt)
   if tilt then
    local ok,err=pcall(v103.tilt_watch,now)
    if not ok and not z.watch_error then z.watch_error=true;d.log('TILT TABLET: watching failed | '..tostring(err)) end
    tilt=not z.broken and not z.escape
   end
  end
  -- V231: LEFT hand dropped to your side for a moment = the upright tablet for this menu
  if tilt then
   local pose=v103.room_pose()
   if pose and M.tablet_lib.hand_dropped(v103.left_hand(),pose.head) then
    t.dropped=t.dropped or now
    if now-t.dropped>=M.tablet_lib.ESCAPE_S then v103.tilt_stop('you dropped your LEFT hand',false);tilt=false end
   else t.dropped=nil end
  end
  z.active=tilt
  if tilt then local ok,err=pcall(v103.tilt_popups,now);if not ok and not z.popup_error then z.popup_error=true;d.log('TILT TABLET: popups failed | '..tostring(err)) end end
 end
 -- ---- V245: item tooltips, the right-click menu and small popups on the tilting tablet
 -- The game adds these to the screen on their own (AddToViewport), at the mouse
 -- position (SetRenderTranslation in screen units), not inside the inventory
 -- screen - so they were never in the box's picture (FModel: W_InventoryItemSlot
 -- ToggleItemTooltip / TryOpenContextMenu, W_Inventory_ItemContextMenu).
 -- While the tilting tablet is up they are moved into the inventory screen's own
 -- root panel, stretched over it like the screen: the same place, now in the
 -- picture. The game's RemoveFromParent still closes them.
 v103.POPUP_NAMES={'Tooltip','ContextMenu','Popup','SplitStack','Rename','Confirm'}
 v103.POPUP_SKIP={'W_PlayerInventory_Main','W_PlayerHUD_Main','Crosshair'}
 function v103.popup_wanted(name)
  for _,k in ipairs(v103.POPUP_SKIP) do if name:find(k,1,true) then return false end end
  for _,k in ipairs(v103.POPUP_NAMES) do if name:find(k,1,true) then return true end end
  return false
 end
 -- V249: the box holds an overlay of the mod's own: the inventory screen, and above it an
 -- empty full-screen panel for the game's tooltips / menus while the tilting tablet is up
 -- (the inventory's own root is a ScaleBox, which takes one child and would scale them).
 function v103.tilt_layer(inv)
  local z=v103.tilt
  if valid(z.layer) or not valid(z.box) or not valid(inv) then return end
  local ok,err=pcall(function()
   local outer=z.box:get_outer()
   local ov=u.spawn_object('Class /Script/UMG.Overlay',outer)
   local cv=u.spawn_object('Class /Script/UMG.CanvasPanel',outer)
   if not valid(ov) or not valid(cv) then error('the engine gave no overlay / panel') end
   z.box:SetContent(ov)
   local s1=ov:AddChildToOverlay(inv)
   if identity(inv:GetParent())~=identity(ov) then
    z.box:SetContent(inv) -- as it was
    error('the inventory screen did not move into the layer')
   end
   s1:SetHorizontalAlignment(0);s1:SetVerticalAlignment(0)
   local s2=ov:AddChildToOverlay(cv)
   s2:SetHorizontalAlignment(0);s2:SetVerticalAlignment(0)
   pcall(function() ov:SetVisibility(4) end);pcall(function() cv:SetVisibility(4) end)
   z.ov=ov;z.ov_id=identity(ov);z.layer=cv
  end)
  if ok then d.log('TILT TABLET: popup layer made (tooltips and menus go on the tablet)')
  else z.layer_fails=(z.layer_fails or 0)+1;d.log('TILT TABLET: popup layer not made ('..z.layer_fails..' of 2) | '..tostring(err)) end
 end
 function v103.tilt_popups(now)
  local z=v103.tilt
  if now<(z.popup_at or 0) then return end
  z.popup_at=now+0.05
  local inv=valid(S.local_pawn) and peek(S.local_pawn,'InventoryReference') or nil
  if not valid(inv) then return end
  local root=z.layer
  if not valid(root) then return end
  z.popup_cls=z.popup_cls or u.get_class('Class /Script/UMG.UserWidget')
  local found={}
  WidgetBlueprintLibrary:GetAllWidgetsOfClass(u.get_world(),found,z.popup_cls,true)
  for _,w in ipairs(found) do
   if valid(w) then
    local name='?'
    pcall(function() name=w:get_class():get_fname():to_string() end)
    if v103.popup_wanted(name) then
     local kind=root:get_class():get_fname():to_string()
     local ok,err=pcall(function()
      w:RemoveFromParent()
      if kind=='CanvasPanel' then
       local slot=root:AddChildToCanvas(w)
       slot:SetAnchors({Minimum={X=0,Y=0},Maximum={X=1,Y=1}})
       slot:SetOffsets({Left=0,Top=0,Right=0,Bottom=0})
       pcall(function() slot:SetZOrder(1000) end)
      elseif kind=='Overlay' then
       local slot=root:AddChildToOverlay(w)
       slot:SetHorizontalAlignment(0);slot:SetVerticalAlignment(0)
      else error('the inventory screen\'s root is a '..kind) end
     end)
     z.popups=(z.popups or 0)+1
     if not ok then
      -- back on the screen as the game had it
      pcall(function() if not valid(w:GetParent()) then w:AddToViewport(0) end end)
      z.popup_fails=(z.popup_fails or 0)+1
      if z.popup_fails<=3 then d.log('TILT TABLET: '..name..' could not go on the tablet | '..tostring(err)) end
     elseif z.popups<=8 then
      d.log('TILT TABLET: '..name..' moved onto the tablet | root='..kind..' | times='..z.popups)
     end
     -- V260: a light tick in the pointing hand when an item's tooltip comes up
     if ok and data.feel_ticks~=false and name:find('Tooltip',1,true) then
      pcall(V.pulse_haptic,(S.settings.vr_pointer_hand==1) and left or right,0.015,240.0,0.35,'menu')
     end
    end
   end
  end
 end
 -- Draws the device for a frame (libs/abiotic_tablet.lua) given in world
 -- metres: slab, light and, for the tilting tablet, screen and cursor dot.
 function v103.dev_draw(frame,cm,world,with_screen,cursor,opt)
  local t,z=v103.tab,v103.tilt
  if not valid(t.parts.slab) and (data.tablet.frame~=false or (opt and opt.frame==true)) then
   if os.clock()>=(t.retry or 0) then
    t.retry=os.clock()+3
    t.parts.slab=hb_cube('AbioticVR_V228_TabletSlab',0.010,0.012,0.016)
    t.parts.light=hb_cube('AbioticVR_V228_TabletLight',0.05,1.0,0.2)
    if not valid(t.parts.slab) and not t.fail_logged then t.fail_logged=true;d.log('TABLET: the slab behind the picture could not be made; the picture is shown without it') end
   end
  end
  local function at(p) return u.vector(p.x*cm,p.y*cm,p.z*cm) end
  local function D(v) return {X=v.x,Y=v.y,Z=v.z} end
  local hit=V.origin_setters:hit_result()
  local function show(c,on) if valid(c) then pcall(function() c:SetVisibility(on,false);if on then c:SetHiddenInGame(false,false) end end) end end
  local parts=M.tablet_lib.parts(frame,0.01)
  local rot=M.tablet_lib.rotator(D(frame.away),D(frame.right))
  local turn=u.rotator(rot.Pitch,rot.Yaw,rot.Roll)
  local frame_on=data.tablet.frame~=false
  -- V242: the see-through tilting screen has nothing behind it
  if with_screen and data.tablet.see_through~=false then frame_on=false end
  if opt and opt.frame~=nil then frame_on=opt.frame==true end -- V278
  if valid(t.parts.slab) then
   if frame_on then
    t.parts.slab:K2_SetWorldLocationAndRotation(at(parts.slab),turn,false,hit,false)
    t.parts.slab:SetWorldScale3D(u.vector(parts.thick*world,parts.wide*world,parts.tall*world))
   end
   show(t.parts.slab,frame_on)
  end
  if valid(t.parts.light) then
   if frame_on then
    t.parts.light:K2_SetWorldLocationAndRotation(at(parts.light),turn,false,hit,false)
    t.parts.light:SetWorldScale3D(u.vector(0.004*world,0.012*world,0.004*world))
   end
   show(t.parts.light,frame_on)
  end
  local screen=with_screen and v103.tilt_screen() or nil
  if valid(screen) then
   -- panel axes: X = across the screen, Y = down it, Z = toward you
   local down={x=-frame.up.x,y=-frame.up.y,z=-frame.up.z}
   local srot=M.tablet_lib.rotator(D(frame.right),D(down))
   local sx=(data.tablet.flip_x==true and -1 or 1)*frame.half_w*2*world
   local sy=(data.tablet.flip_y==true and -1 or 1)*frame.half_h*2*world
   local centre=frame.c
   local sz=1
   if z.shape=='cube' then sz=0.002;centre=M.tablet_lib.on_screen(frame,0.5,0.5,-0.001) end
   screen:K2_SetWorldLocationAndRotation(at(centre),u.rotator(srot.Pitch,srot.Yaw,srot.Roll),false,hit,false)
   screen:SetWorldScale3D(u.vector(sx,sy,sz))
   show(screen,true)
   -- V253: the tinted glass, 4 mm behind
   if valid(t.parts.back) then
    if z.back_on then
     t.parts.back:K2_SetWorldLocationAndRotation(at(M.tablet_lib.on_screen(frame,0.5,0.5,-0.004)),u.rotator(srot.Pitch,srot.Yaw,srot.Roll),false,hit,false)
     t.parts.back:SetWorldScale3D(u.vector(math.abs(sx),math.abs(sy),1))
    end
    show(t.parts.back,z.back_on==true)
   end
   if valid(t.parts.dot) then
    if cursor then
     t.parts.dot:K2_SetWorldLocationAndRotation(at(M.tablet_lib.on_screen(frame,cursor.u,cursor.v,0.006)),turn,false,hit,false)
     local s=math.max(0.006,frame.half_w*0.022)*world
     t.parts.dot:SetWorldScale3D(u.vector(0.002*world,s,s))
    end
    show(t.parts.dot,cursor~=nil)
   end
   -- V261: the dot that is drawn after the screen
   local okD,errD=pcall(function()
    local d2=cursor and v103.tilt_dot2() or t.parts.dot2
    if not valid(d2) then return end
    if cursor then
     d2:K2_SetWorldLocationAndRotation(at(M.tablet_lib.on_screen(frame,cursor.u,cursor.v,0.004)),u.rotator(srot.Pitch,srot.Yaw,srot.Roll),false,hit,false)
     local s=math.max(0.006,frame.half_w*0.022)*world
     d2:SetWorldScale3D(u.vector(s,s,1))
    end
    show(d2,cursor~=nil)
   end)
   if not okD and not z.dot2_err then z.dot2_err=true;z.dot2_off=true;d.log('TILT TABLET: the second cursor dot failed and is left out | '..tostring(errD)) end
  else
   show(t.parts.screen,false);show(t.parts.dot,false);show(t.parts.back,false);show(t.parts.dot2,false)
  end
  t.shown=true
  return rot
 end
 -- every frame, after the menu placer
 function v103.dev_frame()
  local t,z,T=v103.tab,v103.tilt,data.tablet
  local n=v103.nat
  local now=os.clock()
  -- V278: the true-picture tablet is up from the frame it is placed until the menu placer lets go
  if n.up and ui_place.phase~='placed' and ui_place.phase~='align' then
   n.up=false;n.last=nil;n.point=nil;n.seen=nil;n.closing=nil;n.ride_moving=false
   pcall(v103.nat_release_pitch)
   if (n.opens or 0)<=8 then d.log('TABLET (true picture): closed | pitch_writes='..tostring(n.sets or 0)) end
  end
  do local ok,err=pcall(v103.tilt_step,now);if not ok and not z.step_error then z.step_error=true;d.log('TILT TABLET: step failed | '..tostring(err)) end end
  local up=z.active==true or (ui_place.phase=='placed' and ui_place.tablet==true)
  local world=tonumber(mod_value('VR_WorldScale')) or 1
  local cm=100*world
  if up and not t.up then
   t.up=true;t.landed=false;t.left=nil
   t.arrive_at=z.active and now or t.opened -- V240: it rises from the moment it can be seen
   if T.arrive~=false then pcall(V.pulse_haptic,left,0.07,170.0,0.9,'menu') end
  elseif not up and t.up then
   t.up=false;t.left=now
   z.frame=nil
   -- V252: next time it rises out of the hand again. V260: unless "stays where you left it"
   -- is on: then the place in the room is kept, and used again if it is still within reach (grab_step)
   z.grab_rel=nil;z.size=nil;shared.afvr_tablet_stretch=false
   z.placed=nil -- V277: always opens at your LEFT hand next time (the "stay" option is gone)
   z.watch=nil;z.before=nil
   v103.tilt_retain(false) -- V231
   if T.arrive~=false then pcall(V.pulse_haptic,left,0.04,110.0,0.6,'menu') end
  end
  if not up then
   -- it drops back into the hand
   local e=t.left and t.last and T.arrive~=false and M.tablet_lib.leave(now-t.left) or nil
   if e then
    v103.dev_draw(M.tablet_lib.settle(t.last.frame,e,t.last.drop),t.last.cm,t.last.world,t.last.tilt,nil)
   else
    t.left=nil;t.last=nil
    v103.tab_hide()
    -- TEST: get the inventory screen ready for the tilting tablet (about once a second, never with a menu open)
    if T.on==true and T.tilt==true and not v103.nat_on() and now>=(z.look or 0) then
     z.look=now+1;v103.tilt_wrap()
     -- V242: the colour copy is checked now, with no menu open (it reads a test picture back once: a short stall)
     if valid(z.box) and not v103.lin.method then pcall(v103.lin_probe) end
    end
   end
   return
  end
  local e=T.arrive~=false and M.tablet_lib.arrive(now-(t.arrive_at or t.opened or now)) or 1
  if e>=1 and not t.landed then
   t.landed=true
   if T.arrive~=false then pcall(V.pulse_haptic,left,0.025,230.0,0.5,'menu') end
  end
  local aspect=v103.tab_aspect()
  if z.active then
   local hand=v103.tilt_hand(cm)
   -- V252: carried with the LEFT trigger, or left in the room, or (as before) on the wrist
   local target=hand and M.tablet_lib.tilt_frame(T,hand,aspect) or nil
   local ok_g,held,carrying=pcall(v103.grab_step,now,hand,target)
   if ok_g and held then
    z.frame=carrying and M.tablet_lib.follow_frame(z.frame,held,now-(z.at or now)) or held
   else
    if not hand then return end
    z.frame=M.tablet_lib.follow_frame(z.frame,target,now-(z.at or now))
   end
   z.at=now
   local cursor=nil
   pcall(function() local st=d.mouse.getStatus();if st.last_u and st.last_v then cursor={u=st.last_u,v=st.last_v} end end)
   local drop=T.tilt_lift_cm/100+z.frame.half_h
   local rot=v103.dev_draw(M.tablet_lib.settle(z.frame,e,drop),cm,world,true,cursor)
   -- V278: its outline while it is carried or resized
   do local k=v103.outline_k(now);if k>0.001 or t.outline_on then pcall(v103.outline_draw,z.frame,cm,world,k) end end
   t.last={frame=z.frame,cm=cm,world=world,tilt=true,drop=drop}
   z.shows=(z.shows or 0)+(z.was_active and 0 or 1)
   if not z.was_active and z.shows<=6 then
    d.log(string.format('TILT TABLET: up | wide_cm=%.0f | lean=%.0f | turn=%.0f,%.0f,%.0f | from_controller_cm=%.0f | times=%d',
     T.tilt_width_cm,T.tilt_lean_deg,rot.Pitch,rot.Yaw,rot.Roll,drop*100,z.shows))
   end
   z.was_active=true
   return
  end
  if n.up then
   -- V278: the true-picture tablet. The picture is UEVR's own; drawn in the world are only the
   -- outline while it is moved and, with the solid look chosen, the dark body behind it.
   z.was_active=false;t.last=nil;t.was_up=false
   local k=v103.outline_k(now)
   local solid=T.see_through==false
   if ui_place.parked or (not solid and k<=0.001 and not t.outline_on) then v103.tab_hide();return end
   local frame=v103.nat_world_frame(aspect,cm)
   if not frame then return end
   if solid then v103.dev_draw(frame,cm,world,false,nil,{frame=true}) end
   v103.outline_draw(frame,cm,world,k)
   return
  end
  z.was_active=false;z.frame=nil;z.placed=nil;z.grab_rel=nil;z.size=nil;shared.afvr_tablet_stretch=false
  local anchor=ensure_head_anchor()
  local panel=anchor and ui_place:panel(aspect) or nil
  if not panel then return end
  local l,f,r,upv=anchor:K2_GetComponentLocation(),anchor:GetForwardVector(),anchor:GetRightVector(),anchor:GetUpVector()
  local function dir(p) return {x=r.X*p.x+upv.X*p.y-f.X*p.z,y=r.Y*p.x+upv.Y*p.y-f.Y*p.z,z=r.Z*p.x+upv.Z*p.y-f.Z*p.z} end
  local c=dir(panel.center)
  local frame={c={x=l.X/cm+c.x,y=l.Y/cm+c.y,z=l.Z/cm+c.z},right=dir(panel.right),up=dir(panel.up),away=dir(panel.away),half_w=panel.half_width,half_h=panel.half_height}
  -- the picture itself rises (tab_target); the slab only grows with it
  local rot=v103.dev_draw(M.tablet_lib.settle(frame,e,0),cm,world,false,nil)
  t.last={frame=frame,cm=cm,world=world,tilt=false,drop=T.lift_cm/100+frame.half_h}
  t.shows=(t.shows or 0)+(t.was_up and 0 or 1)
  if not t.was_up and t.shows<=4 then d.log(string.format('TABLET: slab behind the picture | wide_cm=%.0f | tall_cm=%.0f | turn=%.0f,%.0f,%.0f',frame.half_w*200,frame.half_h*200,rot.Pitch,rot.Yaw,rot.Roll)) end
  t.was_up=true
 end
 -- V252: hold the LEFT trigger to carry the tilting tablet, let go to leave it in the room.
 -- It still rises out of the hand each time the inventory opens; it goes back to the hand
 -- when the inventory closes. Off: Menus tab, "Hold LEFT trigger to move the tablet".
 function v103.grab_ok()
  local z=v103.tilt
  -- V278: the true-picture tablet is carried the same way
  if data.tablet.grab==false or not (z.active or (v103.nat.up==true and not v103.nat.closing)) then return false end
  if v103.kb_near==true or v103.kb_carry==true then return false end -- V337: the LEFT hand is on the keyboard: the trigger is the keyboard's
  -- a left-handed menu pointer clicks with the LEFT trigger: then the tablet stays on the hand
  local pointer_left=false
  pcall(function() pointer_left=S.settings.vr_pointer_hand==1 end)
  return not pointer_left
 end
 v103.V260_STAY_REACH_CM=130
 function v103.grab_step(now,hand,target)
  local z,lib=v103.tilt,M.tablet_lib
  local value=(now-(v103.lt_at or -10)<=0.25) and v103.lt_value or 0
  -- V288 (true picture): the tablet is HELD in the LEFT hand when it opens. Pressing the LEFT
  -- trigger then SETS IT DOWN where it is (it floats there). Set down, squeezing the LEFT
  -- trigger takes hold of it for as long as you squeeze; let go and it stays there.
  local nat=v103.nat
  if nat and nat.up==true and not nat.closing then
   local on=v103.grab_ok() and hand~=nil and lib.grab_down(z.nat_down==true,value)
   if on and not z.nat_down and z.placed==nil and z.grab_rel==nil and z.size==nil and (z.frame or target) then
    z.placed=z.frame or target
    z.nat_skip=true
    z.sets=(z.sets or 0)+1
    pcall(V.pulse_haptic,left,0.03,200.0,0.6,'menu')
    if z.sets<=6 then d.log(string.format('TABLET (true picture): LEFT trigger - set down in the room at %.2f,%.2f,%.2f | times=%d',z.placed.c.x,z.placed.c.y,z.placed.c.z,z.sets)) end
   end
   z.nat_down=on
   if not on then z.nat_skip=nil end
  else z.nat_down=nil;z.nat_skip=nil end
  -- V272: resize = BOTH triggers held (either one first), hands on two sides, pull apart to grow,
  -- together to shrink. The tablet stays where it is in the room while you resize (its middle
  -- does not move); let go of either trigger and the size is kept. The LEFT trigger alone still
  -- carries it. (V266's version only worked while the LEFT trigger was already carrying it and
  -- scaled about the left hand; it never started in the 12:50 and 14:48 tests.)
  do
   local rtv=(now-(v103.rt_at or -10)<=0.25) and v103.rt_value or 0
   local sizing=z.size~=nil
   local both=data.tablet.stretch~=false and v103.grab_ok() and hand~=nil
    and lib.grab_down(sizing,value) and lib.grab_down(sizing,rtv)
   local dist=nil
   if both then
    local rc=M.controllers_lib.getController(right,true)
    if valid(rc) then
     local cm=100*(tonumber(mod_value('VR_WorldScale')) or 1)
     local rp=rc:K2_GetComponentLocation()
     dist=math.sqrt((rp.X/cm-hand.pos.x)^2+(rp.Y/cm-hand.pos.y)^2+(rp.Z/cm-hand.pos.z)^2)
    end
   end
   shared.afvr_tablet_stretch=both -- the game and the menu pointer get neither trigger meanwhile
   if both and dist and not sizing and dist>=lib.STRETCH_MIN_M then
    local f=z.frame or target
    if f then
     z.size={d0=dist,w0=tonumber(data.tablet.tilt_width_cm) or 54,f=f}
     z.grab_rel=nil
     z.sizes=(z.sizes or 0)+1
     pcall(V.pulse_haptic,right,0.03,200.0,0.6,'menu');pcall(V.pulse_haptic,left,0.03,200.0,0.6,'menu')
     if z.sizes<=6 then d.log(string.format('TILT TABLET: both triggers - resizing | hands %.0f cm apart | from %.0f cm wide | times=%d',dist*100,z.size.w0,z.sizes)) end
    end
   end
   if z.size then
    if both and dist then
     local L=lib.LIMITS.tilt_width_cm
     local width=math.max(L[1],math.min(L[2],z.size.w0*dist/math.max(0.01,z.size.d0)))
     local k=width/z.size.w0
     local f0=z.size.f
     data.tablet.tilt_width_cm=width
     z.placed={c=f0.c,right=f0.right,up=f0.up,away=f0.away,half_w=f0.half_w*k,half_h=f0.half_h*k}
     return z.placed,false
    end
    z.size=nil
    save()
    -- V307: was "config.setValue" - no such name here, so every resize ended in an error
    -- (logged as "trigger step failed"): no buzz, and the menu slider kept the old size.
    pcall(function() d.config.setValue('afvr_v230_tilt_width',data.tablet.tilt_width_cm,true) end)
    pcall(V.pulse_haptic,right,0.02,140.0,0.5,'menu')
    d.log(string.format('TILT TABLET: resized to %.0f cm wide (kept)',data.tablet.tilt_width_cm))
    -- it stays where it is; the LEFT trigger still held carries it on from here
    z.frame=z.placed
   elseif value>=lib.GRAB_ON and rtv>=lib.GRAB_ON and (z.size_refusals or 0)<4 then
    z.size_refusals=(z.size_refusals or 0)+1
    d.log(string.format('TILT TABLET: both triggers but no resize | hands_cm=%s | switch=%s | carry_ok=%s',dist and string.format('%.0f',dist*100) or '?',tostring(data.tablet.stretch~=false),tostring(v103.grab_ok())))
   end
  end
  local down=v103.grab_ok() and hand~=nil and lib.grab_down(z.grab_rel~=nil,value) and not z.nat_skip
  if down and not z.grab_rel then
   z.grab_rel=lib.to_local(z.frame or target,hand)
   z.grabs=(z.grabs or 0)+1
   pcall(V.pulse_haptic,left,0.03,200.0,0.6,'menu')
   if z.grabs<=6 then d.log('TILT TABLET: picked up with the LEFT trigger | times='..z.grabs) end
  elseif not down and z.grab_rel then
   z.grab_rel=nil
   z.placed=z.frame
   pcall(V.pulse_haptic,left,0.02,140.0,0.5,'menu')
   if (z.grabs or 0)<=6 and z.frame then d.log(string.format('TILT TABLET: left in the room at %.2f,%.2f,%.2f',z.frame.c.x,z.frame.c.y,z.frame.c.z)) end
  end
  if z.grab_rel then
   z.placed=nil
   return lib.from_local(z.grab_rel,hand),true
  end
  -- V260: opening again at the place it was left - only if that is still within reach
  -- (V260_STAY_REACH_CM from the left hand); otherwise it rises out of the hand as usual
  if z.placed and z.frame==nil and hand then
   local p,c=hand.pos,z.placed.c
   local unit=(z.placed.half_w*2)/math.max(1,tonumber(data.tablet.tilt_width_cm) or 54) -- one cm in the frame's units
   local far=math.sqrt((p.x-c.x)^2+(p.y-c.y)^2+(p.z-c.z)^2)/unit
   if far>v103.V260_STAY_REACH_CM then
    z.placed=nil
    d.log(string.format('TILT TABLET: the place it was left is %.0f cm away - back on the hand',far))
   elseif (z.stays or 0)<6 then z.stays=(z.stays or 0)+1;d.log(string.format('TILT TABLET: opened where it was left (%.0f cm from the hand) | times=%d',far,z.stays)) end
  end
  return z.placed,false
 end
 -- for the pointer: the tilting tablet's screen in world space, or nil
 function v103.tilt_panel()
  local z=v103.tilt
  if not (z.active and z.frame) then return nil end
  local world=tonumber(mod_value('VR_WorldScale')) or 1
  local cm=100*world
  local f=z.frame
  local function D(v) return {X=v.x,Y=v.y,Z=v.z} end
  return {world=true,center={X=f.c.x*cm,Y=f.c.y*cm,Z=f.c.z*cm},away=D(f.away),right=D(f.right),up=D(f.up),half_width=f.half_w*cm,half_height=f.half_h*cm}
 end
 -- ---- V342: an in-game PC as a giant monitor where the real one stands ---------------------
 -- See libs/abiotic_pc_monitor.lua. The core leaves the PC's screen on its monitor
 -- (S.pc_overlay_world). Here the monitor's screen part is made big in place, your view is
 -- kept on your own eyes, and the game's own screen pointer (the character's WidgetInteraction
 -- part, which the game aims with the mouse) is aimed at the spot the menu pointer is on - so
 -- hover, click, drag, typing and scrolling are the game's own. Anything that does not work
 -- out -> the floating screen of V341 for the rest of the session (v104.fail), said in the log.
 -- Cost: one property read a frame while the switch is on; with a PC open, the pointer part
 -- and the dot are placed once a frame and three things are checked five times a second.
 function v104.wanted() return data.pc.monitor~=false and v104.failed~=true end
 function v104.world_pc() return S.pc_overlay_active==true and S.pc_overlay_world==true end
 function v104.panel() local m=v104.m;return m and m.stage=='on' and m.panel or nil end
 shared.afvr_pc_monitor=v104.wanted()
 -- asked by the core at the moment it takes a PC: only a terminal the game says you are using
 -- At a terminal? The game's flag, or its screen pointer being switched on (the game does that on
 -- your own PC the moment you sit down; the flag comes from the host and can be a moment later).
 function v104.at_terminal(pawn)
  if not valid(pawn) then return false end
  if peek(pawn,'IsUsingTerminal')==true then return true end
  local wi=peek(pawn,'WidgetInteraction')
  return valid(wi) and peek(wi,'bIsActive')==true
 end
 shared.afvr_pc_monitor_ok=function() return v104.wanted() and v104.at_terminal(S.local_pawn) end
 function v104.vec(v) return {X=tonumber(v.X) or 0,Y=tonumber(v.Y) or 0,Z=tonumber(v.Z) or 0} end
 function v104.rot(r) return {Pitch=tonumber(r.Pitch) or 0,Yaw=tonumber(r.Yaw) or 0,Roll=tonumber(r.Roll) or 0} end
 function v104.key_lmb()
  if not v104.key then
   local k=u.get_struct_object('ScriptStruct /Script/InputCore.Key',false)
   k.KeyName=u.fname_from_string('LeftMouseButton')
   v104.key=k
  end
  return v104.key
 end
 function v104.game_lib()
  if not valid(v104.lib) then v104.lib=u.find_default_instance('Class /Script/AbioticFactor.AbioticFunctionLibrary') end
  return v104.lib
 end
 -- The game moves your view to a camera in front of the monitor (SetViewTargetWithBlend, 0.1 s).
 -- It is put back on your own eyes at once and kept there while the PC is in use.
 function v104.hold_view(pawn,now)
  local z=v104.view
  if now<(z.next or 0) then return z.ok==true end
  local pcx=uevr.api:get_player_controller(0)
  if pcx==nil then return false end
  local target=nil
  pcall(function() target=pcx:GetViewTarget() end)
  if valid(target) and identity(target)==identity(pawn) then
   z.ok=true;z.next=(now-z.since>1.0) and now+0.25 or 0
   return true
  end
  z.ok=false;z.sets=(z.sets or 0)+1
  local ok,err=pcall(function() pcx:SetViewTargetWithBlend(pawn,0.0,0,0.0,false) end)
  if not ok and not z.err then z.err=tostring(err) end
  return false
 end
 -- the real screen as it stands: middle, facing, size
 function v104.read_screen(comp)
  local piv=peek(comp,'Pivot')
  if piv and (math.abs((tonumber(piv.X) or 0.5)-0.5)>0.01 or math.abs((tonumber(piv.Y) or 0.5)-0.5)>0.01) then return nil,'its screen is not centred on its part' end
  local ds=nil
  pcall(function() ds=comp:GetCurrentDrawSize() end)
  if ds==nil or (tonumber(ds.X) or 0)<8 then ds=comp.DrawSize end
  local sc=comp:K2_GetComponentScale()
  return {c=v104.vec(comp:K2_GetComponentLocation()),n=v104.vec(comp:GetForwardVector()),up=v104.vec(comp:GetUpVector()),
   w=(tonumber(ds.X) or 0)*math.abs(tonumber(sc.Y) or 0),h=(tonumber(ds.Y) or 0)*math.abs(tonumber(sc.Z) or 0)}
 end
 -- the screen part made big (or resized) from what was read when the PC opened
 function v104.apply(m)
  -- V343: the kind of terminal (database terminals stand lower and are drawn darker); read again on
  -- every resize so the two sliders act at once
  m.kind=monitor_lib.kind(m.class,data.pc)
  local f,why=monitor_lib.frame(m.screen,m.head,v104.zoom or 1,m.kind.drop_cm)
  if not f then return false,why end
  V.origin_setters:world(m.comp,f.c,monitor_lib.rotation(m.rot,f.turn_deg))
  V.origin_setters:scale(m.comp,{X=m.rel.s.X*f.k,Y=m.rel.s.Y*f.k,Z=m.rel.s.Z*f.k})
  m.f=f;m.panel=monitor_lib.panel(f)
  m.dot_rot=wall_lib.rotator(f.n,{X=-f.right.X,Y=-f.right.Y,Z=-f.right.Z},f.up)
  m.dot_on=false
  v104.tint(m)
  return true
 end
 -- V343: the screen's own picture drawn darker for this kind of terminal (the part's tint; what it
 -- was is put back when the PC closes)
 function v104.tint(m)
  local b=m.kind and m.kind.bright or 1
  if m.tint_set==b or (b>=0.999 and not m.tint_was) then return end
  local ok=pcall(function()
   if not m.tint_was then local t=m.comp.TintColorAndOpacity;m.tint_was={R=tonumber(t.R) or 1,G=tonumber(t.G) or 1,B=tonumber(t.B) or 1,A=tonumber(t.A) or 1} end
   local w=m.tint_was
   m.comp:SetTintColorAndOpacity(u.color_from_rgba(w.R*b,w.G*b,w.B*b,w.A))
  end)
  m.tint_set=b
  if not ok then m.tint_failed=true end
 end
 function v104.place(m,anchor)
  local screen,why=v104.read_screen(m.comp)
  if not screen then return false,why end
  m.screen=screen
  m.rot=v104.rot(m.comp:K2_GetComponentRotation())
  m.rel={l=v104.vec(m.comp.RelativeLocation),r=v104.rot(m.comp.RelativeRotation),s=v104.vec(m.comp.RelativeScale3D)}
  m.class='?'
  pcall(function() m.class=m.comp:GetOwner():get_class():get_fname():to_string() end)
  m.head=anchor and v104.vec(anchor:K2_GetComponentLocation()) or nil
  local ok,why2=v104.apply(m)
  if not ok then return false,why2 end
  local at=v104.vec(m.comp:K2_GetComponentLocation())
  if math.abs(at.X-m.f.c.X)+math.abs(at.Y-m.f.c.Y)+math.abs(at.Z-m.f.c.Z)>1.5 then return false,'the monitor\'s screen could not be moved' end
  -- the game's own screen pointer: from "follows the mouse" to "points where it is put" (0 = World)
  m.wi_src=tonumber(peek(m.wi,'InteractionSource'))
  m.wi_rel={l=v104.vec(m.wi.RelativeLocation),r=v104.rot(m.wi.RelativeRotation),s=v104.vec(m.wi.RelativeScale3D)}
  m.wi.InteractionSource=0
  m.wi_changed=true
  local src=tonumber(peek(m.wi,'InteractionSource'))
  if src~=nil and src~=0 then return false,'the game\'s screen pointer could not be switched over' end
  m.stage='on';m.on_at=os.clock()
  local f,h=m.f,m.head
  d.log(string.format('PC MONITOR on | %s (%s terminal) | real screen %.0f x %.0f cm -> %.0f x %.0f cm (x%.2f) | turned %.0f deg toward you | %.0f cm in front of the real one | %s | lowered by up to %.0f cm | drawn at brightness %.2f%s | game pointer mode was %s | view put back %d times',
   tostring(m.class),m.kind.name,screen.w,screen.h,f.width,f.height,f.k,f.turn_deg,f.pull,
   h and string.format('%.0f cm from your eyes, middle %.0f cm %s them (by itself it would be %.0f cm %s)',(h.X-f.c.X)*f.n.X+(h.Y-f.c.Y)*f.n.Y+(h.Z-f.c.Z)*f.n.Z,math.abs(h.Z-f.c.Z),h.Z>=f.c.Z and 'below' or 'above',math.abs(h.Z-f.own_z),h.Z>=f.own_z and 'below' or 'above') or 'no head place (not turned or lifted)',
   m.kind.drop_cm,m.kind.bright,m.tint_failed and ' (could NOT be set)' or '',
   tostring(m.wi_src),v104.view and v104.view.sets or 0))
  return true
 end
 -- the dot where you point (the mouse arrow is on the flat picture, which is out of sight here)
 function v104.dot_at(m,p)
  if not valid(v104.dot) then
   if not p or os.clock()<(v104.dot_retry or 0) then return end
   v104.dot_retry=os.clock()+5
   local c=hb_cube('AbioticVR_V342_PcDot',0.55,1.0,0.6)
   if not valid(c) then return end
   v104.dot=c;m.dot_on=false
  end
  if not p then
   if m.dot_on~=nil then m.dot_on=nil;v104.dot:SetVisibility(false,false) end
   return
  end
  local f=m.f
  V.origin_setters:world(v104.dot,{X=p.X+f.n.X*0.3,Y=p.Y+f.n.Y*0.3,Z=p.Z+f.n.Z*0.3},m.dot_rot)
  if m.dot_on~=true then
   m.dot_on=true
   local size=math.max(0.6,f.width/100)
   V.origin_setters:scale(v104.dot,{X=0.002,Y=size/100,Z=size/100})
   v104.dot:SetVisibility(true,false)
  end
 end
 function v104.set_zoom(z)
  v104.zoom=z
  local m=v104.m
  if m and m.stage=='on' then v104.apply(m) end
  return z
 end
 function v104.close(why)
  local m=v104.m
  if not m then return end
  v104.m=nil
  if m.click.down and valid(m.wi) then pcall(function() m.wi:ReleasePointerKey(v104.key_lmb()) end) end
  local back='not moved'
  if m.rel and valid(m.comp) and identity(m.comp)==m.comp_id then
   back=pcall(function() V.origin_setters:relative(m.comp,m.rel.l,m.rel.r,m.rel.s) end) and 'put back' or 'NOT put back'
  elseif m.rel then back='gone' end
  if m.tint_was and valid(m.comp) and identity(m.comp)==m.comp_id then
   pcall(function() local w=m.tint_was;m.comp:SetTintColorAndOpacity(u.color_from_rgba(w.R,w.G,w.B,w.A)) end)
  end
  if m.wi_changed and valid(m.wi) then
   pcall(function() m.wi.InteractionSource=m.wi_src or 1 end)
   pcall(function() V.origin_setters:relative(m.wi,m.wi_rel.l,m.wi_rel.r,m.wi_rel.s) end)
  end
  if valid(v104.dot) then pcall(function() v104.dot:SetVisibility(false,false) end) end
  if m.parked then pcall(v103.quad_park,false) end
  if (v104.logs or 0)<24 then
   v104.logs=(v104.logs or 0)+1
   d.log(string.format('PC MONITOR off | reason=%s | stage=%s | open_for=%.1f s | real screen %s | game pointer on the screen in %d of %d checks (could not be read %d) | clicks=%d (not pressed %d, typing cursor not passed on %d) | flat picture hidden again %d times',
    tostring(why),tostring(m.stage),os.clock()-m.at,back,m.watch.hits,m.checks or 0,m.watch.unknown,m.presses or 0,m.press_fails or 0,m.focus_fails or 0,m.reparks or 0))
  end
 end
 -- the level went away with everything in it
 function v104.forget()
  local m=v104.m
  v104.m=nil;v104.view=nil;v104.dot=nil
  if m and m.parked then pcall(v103.quad_park,false) end
 end
 function v104.fail(why)
  v104.failed=true;shared.afvr_pc_monitor=false
  d.log('PC MONITOR: given up for this session ('..tostring(why)..'); PCs are the floating screen, as before V342')
  v104.close('given up')
  pcall(function() d.config.setLabel('afvr_v342_pc_monitor_status','Giant monitor: NOT used this session ('..tostring(why)..'); PCs are the floating screen') end)
  if v104.world_pc() then
   -- the same PC goes on as the floating screen: its size and aim logic start again from UEVR's own values
   if v94.pc_open then v94.pc_open=false;pcall(pc.closed,pc,'giant monitor given up');pcall(pc_view.closed,pc_view,'giant monitor given up') end
   pcall(V.pc_overlay_to_classic,why)
  end
 end
 function v104.step()
  local now=os.clock()
  local pawn=S.local_pawn
  -- (1) at a terminal: your view stays on your own eyes
  local using=v104.wanted() and v104.at_terminal(pawn)
  if using then
   local z=v104.view
   if not z then
    z={since=now};v104.view=z
    -- the core looks for the PC at once (it otherwise waits for its next look, up to half a second)
    S.pc_use_arm_until=now+4.0;S.vr_pointer_world_next_scan=0.0
   end
   if not z.seeded and now-z.since<1.0 and not valid(S.vr_pointer_world_target) then
    local term=peek(pawn,'CurrentTerminal')
    local comp=valid(term) and peek(term,'OperatingSystemWidget') or nil
    if valid(comp) then z.seeded=true;S.vr_pointer_world_target=comp end
   end
   v104.hold_view(pawn,now)
  elseif v104.view then
   local z=v104.view;v104.view=nil
   if (v104.view_logs or 0)<8 then
    v104.view_logs=(v104.view_logs or 0)+1
    d.log(string.format('PC MONITOR: your view was kept on your own eyes for %.1f s | put back %d times%s',now-z.since,z.sets or 0,z.err and (' | error='..z.err) or ''))
   end
  end
  -- (2) the PC itself
  local m=v104.m
  if not v104.world_pc() then
   if m then v104.close('PC closed') end
   return
  end
  if not m then
   local comp=S.pc_overlay_component
   if not valid(comp) then return end
   local wi=valid(pawn) and peek(pawn,'WidgetInteraction') or nil
   if not valid(wi) then return v104.fail('the game\'s screen pointer was not found on your character') end
   m={comp=comp,comp_id=identity(comp),wi=wi,at=now,stage='view',view_frames=0,next_check=0,checks=0,
    watch=monitor_lib.watch_new(),click=monitor_lib.click_new()}
   v104.m=m
  end
  if not valid(m.comp) or not valid(m.wi) then return v104.close('the PC went away') end
  if m.stage=='view' then
   -- UEVR's flat picture goes out of sight once the HUD has let go of it (it would stand in front)
   if not m.parked and not hud.active then v103.quad_park(true);m.parked=true end
   local view_ok=(not using) or (v104.view~=nil and v104.view.ok==true)
   m.view_frames=view_ok and m.view_frames+1 or 0
   local anchor=ensure_head_anchor()
   if (m.view_frames>=3 and anchor) or now-m.at>1.0 then
    if not view_ok then return v104.fail('your view could not be kept where you stand'..((v104.view and v104.view.err) and (' ('..v104.view.err..')') or '')) end
    local ok,why=v104.place(m,anchor)
    if not ok then return v104.fail(why) end
   end
   return
  end
  -- (3) every frame: the game's pointer on the spot the menu pointer is on
  local st=d.mouse.getStatus()
  local uu,vv=st.last_u,st.last_v
  if st.updates~=m.updates then m.updates=st.updates;m.moved_at=now end
  local live=uu~=nil and vv~=nil and now-(m.moved_at or -10)<0.5
  if live then
   local p=monitor_lib.point(m.f,uu,vv)
   local o,r=monitor_lib.aim(m.f,p,2.0)
   V.origin_setters:world(m.wi,o,r)
   v104.dot_at(m,p)
  else v104.dot_at(m,nil) end
  -- the click (see the library: the game presses too, the two never add up)
  local act=monitor_lib.click_step(m.click,S.vr_pointer_was_select_down==true)
  if act=='press' then
   m.presses=(m.presses or 0)+1
   if not pcall(function() m.wi:PressPointerKey(v104.key_lmb()) end) then m.press_fails=(m.press_fails or 0)+1 end
   -- as the game does after its own press: the typing cursor goes to the field that was clicked
   if not pcall(function() v104.game_lib():UpdateWidgetInteractionKeyboardFocus(m.wi) end) then m.focus_fails=(m.focus_fails or 0)+1 end
  elseif act=='release' then
   pcall(function() m.wi:ReleasePointerKey(v104.key_lmb()) end)
   -- once more after the click is over: the mouse click the mod also sends (it lands on the flat
   -- picture's window) can take the typing cursor away from the field that was just clicked
   pcall(function() v104.game_lib():UpdateWidgetInteractionKeyboardFocus(m.wi) end)
  end
  if now>=m.next_check then
   m.next_check=now+0.2;m.checks=m.checks+1
   local hover=nil
   local ok,c=pcall(function() return m.wi:GetHoveredWidgetComponent() end)
   if ok then hover=valid(c) end
   if hover and not m.hover_logged then m.hover_logged=true;d.log(string.format('PC MONITOR: the game\'s pointer is on the screen | %.1f s after it came up',now-m.on_at)) end
   if monitor_lib.watch_step(m.watch,0.2,live and monitor_lib.on_screen(uu,vv),hover)=='fail' then
    return v104.fail('the game\'s screen pointer never reached the screen')
   end
   if not m.parked then
    if not hud.active then v103.quad_park(true);m.parked=true end
   elseif (tonumber(mod_value('UI_Size')) or 0)>0.05 then
    pcall(vr.set_mod_value,'UI_Size','0.020000');pcall(vr.set_mod_value,'UI_Y_Offset','-10.000000');m.reparks=(m.reparks or 0)+1
   end
  end
 end
 -- ---- end of V342 giant monitor ----------------------------------------------------------
 local function ui_place_frame()
  -- V110: the main menu stands in the room as well, once the view has been recentred.
  local main_menu=menu_view.base~=nil and not v103.mm_wait
  -- V117: the main menu has no player body, so the core counts it as "between
  -- worlds" (transition); that used to stop it from being placed at all.
  -- V342: a PC on the giant monitor is in the world; there is no menu picture to place for it
  local menu=((S.vr_pointer_active==true or S.pc_overlay_active==true) and S.transition_active~=true and not v104.world_pc()) or main_menu
  local now=os.clock()
  if menu then v103.since=now end
  -- V107: the HUD goes back to the player's own layout before a menu is placed, and comes back after.
  local tilt_menu=v103.tilt_skip~=nil and v103.tilt_skip() -- V240: the tilting tablet has the inventory: the HUD placing only pauses
  local play=(tilt_menu or (not menu and not v103.menu and not ui_hold.base)) and ui_place.phase=='idle' and not menu_view.base and not v94.pc_open
   and valid(S.local_pawn) and S.respawn_window_active~=true and S.transition_active~=true
  if hud.active and (not play or data.hud_body.enabled==false) then hud:stop(data.hud_body.enabled==false and 'switched off' or 'menu') end
  if play and not hud.active and data.hud_body.enabled~=false and now-v103.since>0.4 then hud:start() end
  -- V146: the game's own hotbar wheel, drawn at the right hand
  M.tp('Menus: hotbar wheel check',v146.wheel_frame)
  pcall(v180.frame)
  M.tp('Menus: HUD parts (once a second)',v147.frame)
  M.tp('Menus: wrist health bar',v148.frame)
  pcall(v147.wrist_hotbar_default)
  if not steady.late then hud:frame(1/72) end
  if menu and not v103.menu then v103.menu=true;v103.tilt_owned=tilt_menu;ui_place:opened()
  elseif not menu and v103.menu and now-v103.since>0.25 then v103.menu=false;v103.tilt_owned=false;ui_place:closed('menu closed') end
  -- V240: the tilting tablet gave the inventory up (hand dropped, no picture...): the upright tablet now
  if v103.menu and v103.tilt_owned and not v103.tilt_skip() then v103.tilt_owned=false;if ui_place.phase=='idle' then ui_place:opened() end end
  M.tp('Menus: placing the menu picture',ui_place.frame,ui_place)
  do
   local ok,why=M.tp('Menus: tablet',v103.dev_frame)
   if not ok then
    v103.tab.errors=(v103.tab.errors or 0)+1
    if v103.tab.errors<=3 then d.log('TABLET: drawing failed | '..tostring(why)) end
    -- the tilting tablet is given up after repeated errors: the upright one takes over
    if v103.tilt.active and v103.tab.errors>=3 then v103.tilt.broken=true;v103.tilt.active=false;d.log('TILT TABLET: switched off for this session after errors; menus use the upright tablet') end
    pcall(v103.tab_hide)
   end
  end
  if ui_hold.base then ui_hold:frame() end
  -- V109: the main menu's aim pause is checked every frame too, and what UEVR is doing there is written down.
  if menu_view.base then
   menu_view:frame()
   v103.mm_check=(v103.mm_check or 0)+1
   if v103.mm_check%144==1 and (v103.mm_lines or 0)<10 then
    v103.mm_lines=(v103.mm_lines or 0)+1
    pcall(function()
     local pose=v103.room_pose()
     local f=ui_place_lib.rotate(ui_place_lib.conj(pose.offset),{x=0,y=0,z=-1})
     local h=ui_place_lib.rotate(pose.head_rotation,{x=0,y=0,z=-1})
     d.log(string.format('MAIN MENU check | aim_method=%s | switched_off_again=%d | view_offset_yaw_deg=%.1f | head_yaw_deg=%.1f | follow_view=%s | sideways=%s',
      tostring(vr.get_aim_method()),menu_view.reasserts,math.deg(math.atan(-f.x,-f.z)),math.deg(math.atan(-h.x,-h.z)),tostring(mod_value('UI_FollowView')),tostring(mod_value('UI_X_Offset'))))
    end)
   end
  else v103.mm_check=nil end
  aim_guard(menu or v103.menu)
 end
 -- ---- V102: a keyboard you poke with your fingers ---------------------------
 data.keyboard=type(data.keyboard)=='table' and data.keyboard or {}
 local v102={panel=nil,panel_id=nil,bars={},ups={},field=nil,field_id=nil,poll=0,size={X=100,Y=100,Z=1},tips={},tips_out={},hands_out={},FAR={X=0,Y=0,Z=-1e6},SIDES={'right','left'}}
 local function kb_alive(c,id) return valid(c) and identity(c)==id end
 local function kb_bar(tag,r,g,b)
  local c=u.createStaticMeshComponent('StaticMesh /Engine/BasicShapes/Cube.Cube',{visible=false,collisionEnabled=false,tag=tag})
  if not valid(c) then return nil end
  pcall(V.v89_mark_local_only,c)
  pcall(function() c:SetCollisionEnabled(0,false) end);pcall(function() c:SetGenerateOverlapEvents(false) end)
  pcall(function() c:SetCastShadow(false) end);pcall(function() c:SetComponentTickEnabled(false) end)
  pcall(function()
   local base=u.find_required_object('Material /Engine/EngineMaterials/EmissiveMeshMaterial.EmissiveMeshMaterial')
   local m=c:CreateDynamicMaterialInstance(0,base,tag..'_Material')
   local value=u.color_from_rgba(r,g,b,1.0)
   for _,name in ipairs({'Color','BaseColor','EmissiveColor','TintColorAndOpacity'}) do pcall(function() m:SetVectorParameterValue(name,value) end) end
  end)
  return {c=c,id=identity(c)}
 end
 -- A thin bar along the bottom edge of a key. tall: cm.
 local function kb_place_bar(bar,k,f,tall)
  if not bar or not kb_alive(bar.c,bar.id) then return end
  if not k or not f then bar.c:SetVisibility(false,false);return end
  local sz=f.size or 1
  local at=keyboard_lib.to_world(k.x+k.w/2,k.y+k.h-(tall/2+0.25)/(keyboard_lib.HEIGHT*sz),f,0.15)
  V.origin_setters:world(bar.c,at,wall_lib.rotator(f.right,{X=f.normal.Y*f.right.Z-f.normal.Z*f.right.Y,Y=f.normal.Z*f.right.X-f.normal.X*f.right.Z,Z=f.normal.X*f.right.Y-f.normal.Y*f.right.X},f.normal))
  V.origin_setters:scale(bar.c,{X=(k.w*keyboard_lib.WIDTH*sz-1.0)/100,Y=tall/100,Z=0.1/100})
  bar.c:SetVisibility(true,false)
 end
 v102.CLASSES={'Class /Script/UMG.EditableTextBox','Class /Script/UMG.MultiLineEditableTextBox','Class /Script/UMG.EditableText','Class /Script/UMG.MultiLineEditableText'}
 -- only: look at one kind of text field (V337: one kind per look, so a look stays small)
 local function kb_text_field(only)
  for i,class_name in ipairs(v102.CLASSES) do
   if only==nil or only==i then
    local n=0
    for _,w in pairs(widgets_of(class_name)) do
     n=n+1;if n>400 then break end
     if valid(w) then
      local ok,focus=pcall(function() return w:HasKeyboardFocus()==true or w:HasFocusedDescendants()==true end)
      if ok and focus==true then return w end
     end
    end
   end
  end
 end
 -- V337: the index fingertip of one of OUR hands: the last index-finger bone, carried on 2 cm to the end of the finger
 function v102.tip(side)
  local hand=M.poses and M.poses.hand and M.poses.hand(side) or nil
  if not hand then return nil end
  local key=tostring(d.key(hand))..side
  local b=v102.tips[key]
  if b==nil then
   b=false
   local mark,mark_end=side=='right' and 'r_' or 'l_',side=='right' and '_r' or '_l'
   local last,prev=nil,nil
   for i=0,hand:GetNumBones()-1 do
    local name=hand:GetBoneName(i);local text=name:to_string():lower()
    if text:find('index',1,true) and (text:sub(1,2)==mark or text:sub(-2)==mark_end or text:find(mark_end..'_',1,true) or text:find(side,1,true)) then prev=last;last={name=name,text=text} end
   end
   if last then b={tip=last.name,before=prev and prev.name or nil};d.log('KEYBOARD fingertip | '..side..' hand | bone='..last.text) end
   v102.tips[key]=b
  end
  if not b then return nil end
  local p=hand:GetSocketLocation(b.tip)
  local x,y,z=p.X,p.Y,p.Z
  if b.before then
   local q=hand:GetSocketLocation(b.before)
   local dx,dy,dz=x-q.X,y-q.Y,z-q.Z;local n=math.sqrt(dx*dx+dy*dy+dz*dz)
   if n>0.2 then x,y,z=x+dx/n*2,y+dy/n*2,z+dz/n*2 end
  end
  return {X=x,Y=y,Z=z}
 end
  -- V102: the index knuckle of each VR hand, carried on along the hand.
 function v102.old_tips()
   local out={}
   for i,side in ipairs({1,-1}) do
    local hand=S.raw_tracking_components[side>0 and right or left]
    local done=false
    if valid(hand) then
     pcall(function()
      local bones=knuckles(hand,side);local hf=hand_frame(side)
      if bones and hf then
       local k=hand:GetBoneTransformByName(bones.index or bones.middle,0).Translation
       out[i]={X=k.X+hf.f.X*9,Y=k.Y+hf.f.Y*9,Z=k.Z+hf.f.Z*9};done=true
      end
     end)
    end
    if not done then
     local grip=S.raw_grip_references[side>0 and right or left]
     if valid(grip) then local g=grip:K2_GetComponentLocation();out[i]={X=g.X,Y=g.Y,Z=g.Z} else out[i]={X=0,Y=0,Z=-1e6} end
    end
   end
   return out
  end
 -- V342 ("the in game pc blocks the keyboard ... make the keyboard the priority texture above all"):
 -- UEVR's flat menu picture is drawn over everything in the world, so a keyboard in the world can
 -- never be in front of it. At a PC the screen is in the world now (giant monitor). For any other
 -- flat picture the keyboard is not opened where the picture would cover it: true when the middle
 -- or the top edge of keyboard frame f, seen from your eyes, is on the flat picture.
 function v102.flat_cover(f)
  if v104.world_pc() or v103.quad_parked==true then return false end
  local st=d.mouse.getStatus and d.mouse.getStatus() or nil
  local aspect=(st and tonumber(st.viewport_x) and tonumber(st.viewport_y) and st.viewport_y>1) and st.viewport_x/st.viewport_y or 16/9
  local panel=ui_place:panel(aspect)
  local anchor=panel and ensure_head_anchor() or nil
  if not anchor then return false end
  local h,fw,rt,up=anchor:K2_GetComponentLocation(),anchor:GetForwardVector(),anchor:GetRightVector(),anchor:GetUpVector()
  local cm=100*(tonumber(mod_value('VR_WorldScale')) or 1)
  for _,at in ipairs(v102.COVER_POINTS) do
   local p=keyboard_lib.to_world(at[1],at[2],f,0)
   local dx,dy,dz=p.X-h.X,p.Y-h.Y,p.Z-h.Z
   -- head space: x right, y up, -z forward
   if ui_place_lib.covers(panel,{x=(dx*rt.X+dy*rt.Y+dz*rt.Z)/cm,y=(dx*up.X+dy*up.Y+dz*up.Z)/cm,z=-(dx*fw.X+dy*fw.Y+dz*fw.Z)/cm}) then return true end
  end
  return false
 end
 v102.COVER_POINTS={{0.5,0.5},{0.5,0.0},{0.0,0.0},{1.0,0.0}}
 local keyboard=keyboard_lib.new({settings=data.keyboard,log=d.log,now=os.clock,
  ensure=function()
   if kb_alive(v102.panel,v102.panel_id) then return true end
   v102.panel=nil
   -- The picture sits next to this file; the profile folder is tried as well.
   local places={}
   if HERE then places[#places+1]=HERE..'abiotic_vr_keyboard.png' end
   pcall(function()
    local appdata=os.getenv('APPDATA')
    if appdata then places[#places+1]=appdata..'\\UnrealVRMod\\AbioticFactor-Win64-Shipping\\scripts\\libs\\abiotic_vr_keyboard.png' end
   end)
   local render=u.find_default_instance('Class /Script/Engine.KismetRenderingLibrary')
   local picture,path=nil,nil
   for _,place in ipairs(places) do
    local ok,made=pcall(function() return render:ImportFileAsTexture2D(u.get_world(),place) end)
    if ok and valid(made) then picture,path=made,place;break end
   end
   if not picture then error('the game could not load the keyboard picture; tried: '..table.concat(places,' ; ')) end
   local c,used=nil,nil
   for _,mesh in ipairs({'StaticMesh /Engine/BasicShapes/Plane.Plane','StaticMesh /Engine/BasicShapes/Cube.Cube'}) do
    pcall(u.getLoadedAsset,mesh)
    local ok,made=pcall(u.createStaticMeshComponent,mesh,{visible=false,collisionEnabled=false,tag='AbioticVR_V102_Keyboard'})
    if ok and valid(made) then c,used=made,mesh;break end
   end
   if not valid(c) then error('no flat shape for the keyboard (engine plane / cube)') end
   v102.size={X=100,Y=100,Z=1}
   pcall(function() local e=c.StaticMesh:GetBounds().BoxExtent;v102.size={X=math.max(1,e.X*2),Y=math.max(1,e.Y*2),Z=math.max(1,e.Z*2)} end)
   pcall(V.v89_mark_local_only,c)
   pcall(function() c:SetCollisionEnabled(0,false) end);pcall(function() c:SetGenerateOverlapEvents(false) end)
   pcall(function() c:SetCastShadow(false) end);pcall(function() c:SetComponentTickEnabled(false) end)
   -- V337: drawn with the engine's "screen in the world" material, the one the tablet's screen uses
   -- (the V102 material had no place for a picture: the panel was a plain glowing board)
   local base,base_name=nil,nil
   for _,name in ipairs({'MaterialInstanceConstant /Engine/EngineMaterials/Widget3DPassThrough_Opaque.Widget3DPassThrough_Opaque',
    'Material /Engine/EngineMaterials/Widget3DPassThrough.Widget3DPassThrough',
    'MaterialInstanceConstant /Engine/EngineMaterials/Widget3DPassThrough_Translucent.Widget3DPassThrough_Translucent'}) do
    local m=nil
    pcall(function() m=u.find_required_object(name) end)
    if valid(m) then base,base_name=m,name;break end
   end
   if not valid(base) then error('no screen material for the keyboard') end
   local material=c:CreateDynamicMaterialInstance(0,base,'AbioticVR_V337_KeyboardMaterial')
   if not valid(material) then error('no material instance for the keyboard') end
   material:SetTextureParameterValue(u.fname_from_string('SlateUI'),picture)
   pcall(function() material:SetScalarParameterValue(u.fname_from_string('OpacityFromTexture'),0.0) end)
   pcall(function() material:SetVectorParameterValue(u.fname_from_string('BackColor'),u.color_from_rgba(0.02,0.02,0.03,1.0)) end)
   pcall(function() material:SetVectorParameterValue(u.fname_from_string('TintColorAndOpacity'),u.color_from_rgba(1,1,1,1.0)) end)
   pcall(function() c:SetTranslucentSortPriority(7) end)
   v102.material_name=base_name
   v102.panel=c;v102.panel_id=identity(c)
   v102.bars={hover=kb_bar('AbioticVR_V102_KeyboardHover',0.2,3.0,6.0),shift=kb_bar('AbioticVR_V102_KeyboardShift',6.0,3.0,0.2)}
   d.log(string.format('KEYBOARD made | shape=%s | shape_size_cm=%.0f,%.0f,%.0f | drawn_with=%s | picture=%s',tostring(used),v102.size.X,v102.size.Y,v102.size.Z,tostring(v102.material_name),path))
   return true
  end,
  show=function(on)
   if on and v102.opened and (v102.open_logs or 0)<12 then v102.open_logs=(v102.open_logs or 0)+1;d.log('KEYBOARD place | opened '..tostring(v102.opened)) end
   if kb_alive(v102.panel,v102.panel_id) then v102.panel:SetVisibility(on,false) end
   if not on then for _,bar in pairs(v102.bars) do if bar and kb_alive(bar.c,bar.id) then bar.c:SetVisibility(false,false) end end end
  end,
  frame_from_head=function(s)
   local anchor=ensure_head_anchor()
   if not anchor then return nil end
   local l,f=anchor:K2_GetComponentLocation(),anchor:GetForwardVector()
   return keyboard_lib.frame_for({X=l.X,Y=l.Y,Z=l.Z},{X=f.X,Y=f.Y,Z=f.Z},s)
  end,
  -- The picture's own direction on the shape is not known in advance, so it
  -- can be turned in quarter turns and mirrored from the menu.
  place=function(f,s)
   if not kb_alive(v102.panel,v102.panel_id) then return end
   local x,up=f.right,f.up
   local turn=math.floor(tonumber(s.turn) or 0)%4
   local ax={{X=x.X,Y=x.Y,Z=x.Z},{X=up.X,Y=up.Y,Z=up.Z},{X=-x.X,Y=-x.Y,Z=-x.Z},{X=-up.X,Y=-up.Y,Z=-up.Z}}
   local mx=ax[turn+1];local n=f.normal
   local my={X=n.Y*mx.Z-n.Z*mx.Y,Y=n.Z*mx.X-n.X*mx.Z,Z=n.X*mx.Y-n.Y*mx.X}
   local w,h=keyboard_lib.WIDTH*(f.size or 1),keyboard_lib.HEIGHT*(f.size or 1)
   if turn%2==1 then w,h=h,w end
   V.origin_setters:world(v102.panel,f.origin,wall_lib.rotator(mx,my,n))
   -- a cube is made 0.3 cm thick; a plane has no thickness to set
   V.origin_setters:scale(v102.panel,{X=w/v102.size.X,Y=(s.mirror==true and -1 or 1)*h/v102.size.Y,Z=v102.size.Z>2 and 0.3/v102.size.Z or 1})
  end,
  -- V337: it opens beside the LEFT hand, facing you (under the tablet when the tablet is up), and stays there in the room.
  frame_open=function(s)
   local anchor=ensure_head_anchor()
   local grip=S.raw_grip_references[left]
   if not anchor or not valid(grip) then return nil end
   local h,g=anchor:K2_GetComponentLocation(),grip:K2_GetComponentLocation()
   local head={X=h.X,Y=h.Y,Z=h.Z}
   local z=v103.tilt
   local tf=z and (z.active or (v103.nat and v103.nat.up==true and not v103.nat.closing)) and (z.frame or z.placed) or nil
   if tf and tf.c and tf.up and tf.half_h then
    local f=nil
    pcall(function()
     local cm=100*(tonumber(mod_value('VR_WorldScale')) or 1)
     local edge={X=(tf.c.x-tf.up.x*tf.half_h)*cm,Y=(tf.c.y-tf.up.y*tf.half_h)*cm,Z=(tf.c.z-tf.up.z*tf.half_h)*cm}
     local dx,dy=head.X-edge.X,head.Y-edge.Y;local n=math.sqrt(dx*dx+dy*dy)
     if n<5 then return end
     local t=math.rad(s.tilt);local half=keyboard_lib.HEIGHT*s.size/2
     local back=half*math.cos(t)+3
     f=keyboard_lib.frame_facing({X=edge.X+dx/n*back,Y=edge.Y+dy/n*back,Z=edge.Z-half*math.sin(t)-3},head,s.tilt,s.size,nil)
    end)
    if f then v102.opened='under the tablet';return f end
   end
   v102.opened='beside the LEFT hand'
   local f=keyboard_lib.frame_at_hand({X=g.X,Y=g.Y,Z=g.Z},head,s)
   -- V342: not where the flat menu picture would be drawn over it: in front of you, below the picture
   local okc,covered=pcall(function() return f~=nil and v102.flat_cover(f) end)
   if okc and covered then
    local fw=anchor:GetForwardVector()
    for _,extra in ipairs({0,10,20,30,40}) do
     local t=keyboard_lib.frame_for(head,{X=fw.X,Y=fw.Y,Z=fw.Z},{tilt=s.tilt,distance=s.distance,drop=s.drop+extra,size=s.size})
     if t and not v102.flat_cover(t) then v102.opened='in front of you, below the flat menu picture (beside the hand the picture would be drawn over it)';return t end
    end
    v102.opened='beside the LEFT hand (the flat menu picture is drawn over it; no free place below it)'
   end
   return f
  end,
  -- both hands, the head and the two triggers (for carrying and resizing)
  hands=function()
   local out,now=v102.hands_out,os.clock()
   out.left,out.right,out.head=nil,nil,nil
   local lg,rg=S.raw_grip_references[left],S.raw_grip_references[right]
   if valid(lg) then local p=lg:K2_GetComponentLocation();out.left={X=p.X,Y=p.Y,Z=p.Z} end
   if valid(rg) then local p=rg:K2_GetComponentLocation();out.right={X=p.X,Y=p.Y,Z=p.Z} end
   local anchor=ensure_head_anchor()
   if anchor then local p=anchor:K2_GetComponentLocation();out.head={X=p.X,Y=p.Y,Z=p.Z} end
   out.lt=(now-(v103.lt_at or -10)<=0.25) and v103.lt_value or 0
   out.rt=(now-(v103.rt_at or -10)<=0.25) and v103.rt_value or 0
   return out
  end,
  save=function() save() end,
  -- V337: BOTH index fingertips of our own hands (1 = right, 2 = left). A hand whose finger bones
  -- are not found falls back to the V102 way below.
  fingertips=function()
   local out=v102.tips_out
   local old=nil
   for i,side in ipairs(v102.SIDES) do
    local p=nil
    pcall(function() p=v102.tip(side) end)
    if not p and side=='right' and type(shared.afvrRightFingertip)=='function' then
     local ok,q=pcall(shared.afvrRightFingertip)
     if ok and q then p={X=q.X,Y=q.Y,Z=q.Z} end
    end
    if not p then old=old or v102.old_tips();p=old[i] end
    out[i]=p or v102.FAR
   end
   return out
  end,
  tick=function(i) pcall(V.pulse_haptic,i==1 and right or left,0.02,320.0,0.45,'menu') end,
  mark=function(k,pressed,f) kb_place_bar(v102.bars.hover,k,f,pressed and 1.4 or 0.45) end,
  mark_shift=function(on,f)
   local key=nil
   if on then for _,k in ipairs(keyboard_lib.keys()) do if k.token=='SHIFT' then key=k end end end
   kb_place_bar(v102.bars.shift,key,f,0.45)
  end,
  -- The text field last seen with the typing cursor gets it back.
  focus=function()
   local w=v102.field
   if not (valid(w) and identity(w)==v102.field_id) then v102.field=nil;return 'none' end
   if w:HasKeyboardFocus()==true or w:HasFocusedDescendants()==true then return 'ok' end
   if (v102.refocus_bad or 0)>=2 then return 'not given back' end
   v102.refocus_at=os.clock()
   w:SetKeyboardFocus()
   return 'refocused'
  end,
  -- A real key press through the helper that already does the mouse clicks.
  send=function(pattern)
   uevr.api:dispatch_custom_event('KeyDown',pattern)
   v102.ups[#v102.ups+1]={pattern=pattern,at=os.clock()+0.05}
  end})
 local function keyboard_frame(dt)
  local now=os.clock()
  -- keys that are down come up again
  if #v102.ups>0 and now>=v102.ups[1].at then
   local up=table.remove(v102.ups,1)
   pcall(function() uevr.api:dispatch_custom_event('KeyUp',up.pattern) end)
  end
  local menu_up=S.vr_pointer_active==true or S.pc_overlay_active==true
  -- V337: a text field got the typing cursor while a menu is open: the keyboard comes up by itself.
  -- (1) the tracking watch saw one at the moment the headset took focus
  local seen=v94.kb_seen
  if seen then
   v94.kb_seen=nil
   if now-seen.at<=1.0 and valid(seen.w) then
    if now-(v102.refocus_at or -10)<=1.5 then
     -- our own "give the cursor back" made the headset take focus: twice and it is not done again
     v102.refocus_bad=(v102.refocus_bad or 0)+1
     if v102.refocus_bad==2 then d.log('KEYBOARD: giving a text field the cursor back makes the headset take focus; not done any more (keys are sent as they are)') end
    end
    v102.field=seen.w;v102.field_id=identity(seen.w)
    if menu_up then keyboard:set_auto(true) end
   end
  end
  -- (2) looked for four times a second while a menu is open or the keyboard is up, one kind of text field per look
  if menu_up or keyboard.shown then
   v102.poll=v102.poll+(dt or 0)
   if v102.poll>=0.25 then
    v102.poll=0;v102.poll_class=(v102.poll_class or 0)%#v102.CLASSES+1
    local ok,w=pcall(kb_text_field,v102.poll_class)
    if ok and w then
     if identity(w)~=v102.field_id then
      v102.field=w;v102.field_id=identity(w)
      d.log('KEYBOARD text field | '..tostring(v102.field_id))
     end
     if menu_up then keyboard:set_auto(true) end
    end
   end
  end
  if v102.menu_was and not menu_up then keyboard:set_auto(false);v102.field=nil;v102.field_id=nil end
  v102.menu_was=menu_up
  -- by hand: RIGHT index fingertip held on the LEFT hand (looked at ten times a second while it is away)
  if keyboard.shown or now>=(v102.gesture_at or 0) then
   v102.gesture_at=now+0.1
   local tip,lp=nil,nil
   pcall(function() tip=v102.tip('right') end)
   local lg=S.raw_grip_references[left]
   if valid(lg) then local p=lg:K2_GetComponentLocation();lp={X=p.X,Y=p.Y,Z=p.Z} end
   local lt=(now-(v103.lt_at or -10)<=0.25) and v103.lt_value or 0
   local rt=(now-(v103.rt_at or -10)<=0.25) and v103.rt_value or 0
   local busy=(tostring(S.held_category or 'none')~='none' and not menu_up) or shared.afvr_in_vehicle==true or S.transition_active==true
    or S.respawn_window_active==true or lt>0.3 or rt>0.3
   keyboard:gesture_step(tip,lp,busy,now)
  end
  keyboard:frame(dt)
  -- what the rest of the mod needs to know
  v94.kb_shown=keyboard.shown==true
  v103.kb_near=keyboard.shown==true and keyboard.near==true
  v103.kb_carry=keyboard.shown==true and keyboard.carry~=nil
  v103.kb_stretch=keyboard.shown==true and keyboard.stretch~=nil
 end
 -- ---- V102: place a wrist HUD part by hand -------------------------------------
 local function wrist_part(kind)
  local c=nil
  if kind=='hotbar' then c=S.hotbar_component
  else local layer=type(S.wrist_layers)=='table' and S.wrist_layers[kind] or nil;c=layer and layer.component or nil end
  if valid(c) then return c end
 end
 local WRIST_IDS={hotbar='afjb_v3_hotbar',body='afjb_v23_body',temperature='afjb_v5_temperature',ammo='afjb_v5_ammo'}
 local wrist_place=place_lib.new({log=d.log,now=os.clock,
  tick=function(n) pcall(V.pulse_haptic,right,n==2 and 0.08 or 0.03,240.0,n==2 and 0.8 or 0.45,'menu') end,
  menu_open=function() local ok,on=pcall(uevr.params.functions.is_drawing_ui);return ok and on==true end,
  hand=function()
   local grip=S.raw_grip_references[right]
   if not valid(grip) then return nil end
   return axes_of(grip)
  end,
  pose=function(kind) local c=wrist_part(kind);if c then return axes_of(c) end end,
  relative=function(kind)
   local c=wrist_part(kind)
   if not c then return nil end
   local l,r=peek(c,'RelativeLocation'),peek(c,'RelativeRotation')
   if not l or not r then return nil end
   return {location={X=l.X,Y=l.Y,Z=l.Z},rotation={Pitch=r.Pitch,Yaw=r.Yaw,Roll=r.Roll}}
  end,
  set_world=function(kind,l,r)
   local c=wrist_part(kind)
   if c then c:K2_SetWorldLocationAndRotation(u.vector(l.X,l.Y,l.Z),u.rotator(r.Pitch,r.Yaw,r.Roll),false,V.origin_setters:hit_result(),false) end
  end,
  set_relative=function(kind,l,r)
   local c=wrist_part(kind)
   if c then c:K2_SetRelativeLocationAndRotation(u.vector(l.X,l.Y,l.Z),u.rotator(r.Pitch,r.Yaw,r.Roll),false,V.origin_setters:hit_result(),false) end
  end,
  -- Into the part's own settings (the Dev pages' position / direction rows):
  -- the core saves them and places the part from them, as it always has.
  commit=function(kind,l,r)
   local prefix=WRIST_IDS[kind] or ('afjb_v22_'..kind)
   local config=d.config
   if config.getValue(prefix..'_location')==nil or config.getValue(prefix..'_rotation')==nil then error('no settings named '..prefix..'_location / _rotation') end
   config.setValue(prefix..'_location',{l.X,l.Y,l.Z})
   config.setValue(prefix..'_rotation',{r.Pitch,r.Yaw,r.Roll})
   return true
  end})
 -- ---- V108: spears point where you aim ---------------------------------------
 local v108={key=nil,rotation=nil,logged={},probe=0,probe_logged=0}
 data.weapon.spear_flip=type(data.weapon.spear_flip)=='table' and data.weapon.spear_flip or {}
 -- V112: one fixed angle per spear. V108-V111 re-aimed the spear every time
 -- the core or the strike animation put its own direction back, using the aim
 -- of that moment: the angle changed every time ("glitching"). Now the angle
 -- in the hand is worked out once (hand still, the game's aim settled), kept
 -- per spear in the settings, and simply put back whenever it is lost.
 data.weapon.spear_rot=type(data.weapon.spear_rot)=='table' and data.weapon.spear_rot or {}
 local function spear_frame()
  if data.weapon.spear_aim==false or S.held_category~='melee' or not valid(S.held_visual) then v108.key=nil;return end
  local asset=tostring(S.held_asset or ''):lower()
  if not asset:find('spear',1,true) then return end
  local c=S.held_visual
  local key=identity(c)
  if not key then return end
  if (tonumber(V.melee_anim_burst_remaining) or 0)>0 or S.vr_pointer_active==true or S.pc_overlay_active==true or wall.blocked or wall.through then return end
  local now=peek(c,'RelativeRotation')
  if not now then return end
  local want=data.weapon.spear_rot[asset]
  if type(want)=='table' and tonumber(want.Pitch) then
   if math.abs(now.Pitch-want.Pitch)>0.05 or math.abs(now.Yaw-want.Yaw)>0.05 or math.abs(now.Roll-want.Roll)>0.05 then
    c:K2_SetRelativeRotation(u.rotator(want.Pitch,want.Yaw,want.Roll),false,V.origin_setters:hit_result(),false)
    if v108.key~=key then v108.key=key;pcall(V.capture_melee_animation_baseline);wall.recorded=-10 end
   end
   return
  end
  -- Not worked out yet for this spear: wait for a still hand and a settled aim.
  if wall.key~=key or not wall.tip_local or not wall.center_local then return end
  local ax,ay,az=aim_forward()
  if not ax then return end
  local last=v108.aim
  v108.aim={X=ax,Y=ay,Z=az}
  if not last or (last.X*ax+last.Y*ay+last.Z*az)<0.99998 then v108.steady=0;return end
  v108.steady=(v108.steady or 0)+1
  if v108.steady<36 then return end
  local f=axes_of(c)
  local tl,ce=wall.tip_local,wall.center_local
  local flip=data.weapon.spear_flip[asset]==true and -1 or 1
  local axis=wall_lib.dir_to_world({X=(tl.X-ce.X)*f.scale.X*flip,Y=(tl.Y-ce.Y)*f.scale.Y*flip,Z=(tl.Z-ce.Z)*f.scale.Z*flip},f)
  local turned,angle=wall_lib.point_along(f,axis,v108.aim)
  if turned then
   local r=wall_lib.rotator(turned.forward,turned.right,turned.up)
   c:K2_SetWorldRotation(u.rotator(r.Pitch,r.Yaw,r.Roll),false,V.origin_setters:hit_result(),false)
  end
  local set=peek(c,'RelativeRotation')
  if not set then return end
  data.weapon.spear_rot[asset]={Pitch=set.Pitch,Yaw=set.Yaw,Roll=set.Roll};save()
  v108.key=key;pcall(V.capture_melee_animation_baseline);wall.recorded=-10
  d.log(string.format('SPEAR AIM set | weapon=%s | turned_deg=%.0f | far_end_forward=%s | kept for this spear',asset:match('([^%./]+)$') or asset,angle or 0,tostring(flip==1)))
 end
 -- Read only: is the game's own copy of the held item being drawn as well?
 -- ---- V98: working scopes -----------------------------------------------------
 data.scope=type(data.scope)=='table' and data.scope or {}
 -- V234: scopes came back switched OFF (they were on by default when paused in V101); the Public Page switch turns them on
 -- V345: working scopes are ON by default. Settings with no scope choice at all (a new install
 -- without the shipped settings file) start with them on; a choice already made is kept.
 if data.scope.v234~=true then data.scope.v234=true;data.scope.enabled=data.scope.enabled==nil end
 local v98={key=nil,bones_logged={}}
 local function quiet_part(c)
  pcall(V.v89_mark_local_only,c)
  pcall(function() c:SetCollisionEnabled(0,false) end)
  pcall(function() c:SetGenerateOverlapEvents(false) end)
  pcall(function() c:SetCastShadow(false) end)
  pcall(function() c:SetComponentTickEnabled(false) end)
  pcall(function() c:SetBoundsScale(20.0) end)
 end
 -- ---- V246: the gun's own scope reticle --------------------------------------
 -- FModel (M_ScopeOverlay_*, T_Scope_*): the game draws a scope as a full-screen
 -- overlay picture (1920x1080: dark outside a round view, a slightly tinted
 -- glass inside, the reticle lines) tinted by the gun's colour (Gatekeeper green,
 -- rail rifle purple, ...). The player's ScopePlane holds the held gun's overlay
 -- material (TryLoad_ItemInHand_ScopeTexture). Its middle square is copied once
 -- per gun onto a picture of the mod's own and shown just in front of the lens.
 -- No overlay (SolidBlack / the engine's Black) = the mod's own crosshair as before.
 v98.RET_UV0={X=0.25,Y=0.0556};v98.RET_UV1={X=0.75,Y=0.9444} -- the round view's square (centre 960,540; half 480 px)
 -- if the scope plane does not have it yet: the overlay the game uses for that gun (FModel), if the game has it loaded
 v98.RET_BY_GUN={{'gatekeeper','GKRifle'},{'rail','RailRifle'},{'ice','IceXRifle'},{'rocket','RocketLauncher'},{'sniper','Military'}}
 function v98.overlay_by_gun()
  local key=tostring(v98.key or ''):lower()
  for _,e in ipairs(v98.RET_BY_GUN) do
   if key:find(e[1],1,true) then
    local m=nil
    pcall(function() m=u.find_required_object('MaterialInstanceConstant /Game/Textures/Scopes/M_ScopeOverlay_'..e[2]..'.M_ScopeOverlay_'..e[2]) end)
    if valid(m) then return m end
    return nil
   end
  end
  return nil
 end
 function v98.overlay()
  local pawn=S.local_pawn
  if not valid(pawn) then return nil end
  local plane=peek(pawn,'ScopePlane')
  local m=nil
  if valid(plane) then pcall(function() m=plane:GetMaterial(0) end) end
  if not valid(m) or identity(m):find('SolidBlack',1,true) then
   local by=v98.overlay_by_gun()
   if not valid(by) then return nil,valid(m) and identity(m) or nil end
   m=by
  end
  local name=identity(m)
  local tex,col=nil,nil
  pcall(function() tex=m:K2_GetTextureParameterValue(u.fname_from_string('ScopeImage')) end)
  if not valid(tex) or identity(tex):find('/Engine/',1,true) then return nil,name end
  pcall(function() local c=m:K2_GetVectorParameterValue(u.fname_from_string('Color'));if c and tonumber(c.R) then col={R=c.R,G=c.G,B=c.B} end end)
  return tex,name,col or {R=1,G=1,B=1}
 end
 -- copies the middle square of the overlay onto parts.ret_rt.
 -- V249: no read-back any more (V246 read pixels back to choose how to copy; the
 -- game froze right there the first time a scope was used: reading a picture
 -- back waits for the renderer, which can wait on the game's own picture
 -- loading). Plain copy (0 = as it is, transparency included).
 function v98.reticle_draw(parts,tex)
  if not v103.lin_ready() then error('no canvas here') end
  local L=v103.lin
  local world=u.get_world()
  if not valid(parts.ret_rt) then
   parts.ret_rt=L.lib:CreateRenderTarget2D(world,1024,1024,2,u.color_from_rgba(0,0,0,0,false),false) -- 2 = 8-bit colour
   if not valid(parts.ret_rt) then error('no reticle picture') end
  end
  local function v2(x,y) local v=u.get_struct_object('ScriptStruct /Script/CoreUObject.Vector2D',false);v.X=x;v.Y=y;return v end
  local canvas,ctx={},L.ctx or {}
  L.lib:BeginDrawCanvasToRenderTarget(world,parts.ret_rt,canvas,v2(0,0),ctx)
  local ok,err=pcall(function()
   local c=canvas.result
   if not valid(c) then c=peek(world,'CanvasForRenderingToTarget') end
   if not valid(c) then error('the engine gave no canvas') end
   c:K2_DrawTexture(tex,v2(0,0),v2(1024,1024),v2(v98.RET_UV0.X,v98.RET_UV0.Y),v2(v98.RET_UV1.X,v98.RET_UV1.Y),u.color_from_rgba(1,1,1,1,false),0,0.0,v2(0.5,0.5))
  end)
  pcall(function() L.lib:EndDrawCanvasToRenderTarget(world,L.ctx or ctx.result or ctx) end)
  if not ok then error(err,0) end
  v98.ret_tried='plain'
  return 0
 end
 -- V250: the game's overlay has a dark ring and dark glass round its view: the scope
 -- picture looked smaller and darker ("the old size was better"). Off by default
 -- (once for everyone); the box in SCOPES turns it back on.
 if data.scope.v250~=true then data.scope.v250=true;data.scope.game_reticle=false;save() end
 if data.scope.reticle_drawing==true then
  data.scope.reticle_drawing=nil;data.scope.game_reticle=false;save()
  d.log('SCOPE reticle: the game stopped while the gun\'s reticle was being made last time; it is switched off (Start Here, WEAPONS)')
 end
 local scope=scope_lib.new({settings=data.scope,log=d.log,save=save,valid=valid,identity=identity,now=os.clock,
  held=function()
   if S.held_category~='ranged' or S.transition_active==true or S.pc_overlay_active==true or not valid(S.held_visual)
    or not shared.isHeldWorldCurrent() then return nil end
   return {asset=S.held_asset}
  end,
  game_scope=function() return valid(S.local_pawn) and peek(S.local_pawn,'UsingSniperScope')==true end,
  -- The weapon hand, the muzzle tip (nil for a gun without one) and the line
  -- the shots follow: the game's own aim direction (UEVR sets it from the
  -- right controller, smoothed); the controller's own direction if that
  -- cannot be read.
  pose=function()
   local grip=S.raw_grip_references[right]
   if not valid(grip) then return nil end
   local g=grip:K2_GetComponentLocation()
   local aim=nil
   local ok,x,y,z=pcall(aim_forward)
   if ok and x then aim={X=x,Y=y,Z=z};v98.aim_from='the game' end
   if not aim then
    local a=d.controllers.getControllerDirection(right)
    if not a then return nil end
    aim={X=a.X,Y=a.Y,Z=a.Z};v98.aim_from='the controller'
   end
   local tip=nil
   local l=shared.getHeldBarrelPose and shared.getHeldBarrelPose() or nil
   if l then tip={X=l.X,Y=l.Y,Z=l.Z} end
   local steady=nil
   local c=d.controllers.getControllerDirection(right)
   if c then steady={X=c.X,Y=c.Y,Z=c.Z} end
   return {X=g.X,Y=g.Y,Z=g.Z},tip,aim,steady
  end,
  -- V238: while a seated scope is up the game is told its scope is in use (it then fires
  -- without spread, as with its own scope), and its scope sway curve is set aside
  game_aim=function(on)
   local pawn=S.local_pawn
   if on then
    if not valid(pawn) then return end
    if v98.aim_pawn~=pawn then
     v98.aim_pawn=pawn;v98.sway_curve=nil
     pcall(function() v98.sway_curve=pawn.ScopeSwayCurve end)
     pcall(function() pawn.ScopeSwayCurve=nil end)
    end
    if peek(pawn,'UsingSniperScope')~=true then pcall(function() pawn.UsingSniperScope=true end) end
   else
    local p=v98.aim_pawn
    v98.aim_pawn=nil
    if valid(p) then
     pcall(function() p.UsingSniperScope=false end)
     if v98.sway_curve~=nil then pcall(function() p.ScopeSwayCurve=v98.sway_curve end) end
     pcall(function() local r=p.ScopeSwayRotation;r.Pitch=0;r.Yaw=0;r.Roll=0 end)
    end
    v98.sway_curve=nil
   end
  end,
  -- V236: where the bullets will land (the core's true aim), for the scope picture's middle
  target=function()
   local f=shared.getTrueAimPoint
   if type(f)~='function' then return nil end
   local p=f()
   if p then return {X=p.X,Y=p.Y,Z=p.Z} end
   return nil
  end,
  -- V235: where the visible gun is and how it is turned (for a scope seated in the gun's own tube)
  gun=function()
   local c=S.held_visual
   if not valid(c) then return nil end
   local l,f,r,up=c:K2_GetComponentLocation(),c:GetForwardVector(),c:GetRightVector(),c:GetUpVector()
   local k=1
   pcall(function() local sc=c:K2_GetComponentScale();k=(math.abs(sc.X)+math.abs(sc.Z))/2 end)
   if not k or k~=k or k<0.05 or k>20 then k=1 end
   return {location={X=l.X,Y=l.Y,Z=l.Z},f={X=f.X,Y=f.Y,Z=f.Z},r={X=r.X,Y=r.Y,Z=r.Z},u={X=up.X,Y=up.Y,Z=up.Z},scale=k}
  end,
  -- For the log: how far the three "where the gun points" answers are apart.
  diagnose=function()
   local function between(a,b)
    if not a or not b then return 'n/a' end
    return string.format('%.1f',(angle_between(a.X,a.Y,a.Z,b.X,b.Y,b.Z)))
   end
   local game,controller,barrel=nil,nil,nil
   pcall(function() local x,y,z=aim_forward();if x then game={X=x,Y=y,Z=z} end end)
   pcall(function() local a=d.controllers.getControllerDirection(right);if a then controller={X=a.X,Y=a.Y,Z=a.Z} end end)
   pcall(function()
    local _,r=shared.getHeldBarrelPose()
    if r then local x,y,z=forward_of(r);barrel={X=x,Y=y,Z=z} end
   end)
   return 'aim_from='..tostring(v98.aim_from)..' | game_aim_vs_controller_deg='..between(game,controller)..' | game_aim_vs_barrel_deg='..between(game,barrel)
  end,
  head=function()
   local anchor=ensure_head_anchor()
   if not anchor then return nil end
   local l=anchor:K2_GetComponentLocation()
   return {X=l.X,Y=l.Y,Z=l.Z}
  end,
  -- V261: no scope picture while the inventory or another menu is open
  blocked=function() return S.vr_pointer_active==true or v103.menu==true or v103.inv_open()==true end,
  -- V260: the picture size was changed: the scope is made again
  remake=function() if v98.remake then v98.remake=nil;return true end;return false end,
  -- V260: a short tick in the gun hand when the scope switches on
  buzz=function() if data.feel_ticks~=false then pcall(V.pulse_haptic,right,0.03,210.0,0.5,'other') end end,
  -- V259: which way the head faces (asked only while the head is in the scope's wider zone)
  look=function()
   local anchor=ensure_head_anchor()
   if not anchor then return nil end
   local f=anchor:GetForwardVector()
   return {X=f.X,Y=f.Y,Z=f.Z}
  end,
  -- The recipe is the one in the bundled libs/scope.lua (jbusfield): a scene
  -- capture into a render target, shown through the engine's emissive
  -- material on a thin cylinder.
  create=function()
   -- V260: 1024 (sharp) or 768 (about 40 % less to draw while you look through it): Performance tab
   local px=data.scope.small_picture==true and 768 or 1024
   v98.picture_px=px
   local target=u.createRenderTarget2D({width=px,height=px,format=6}) -- 6 = 16-bit float colour
   if not valid(target) then error('no picture surface (render target)') end
   pcall(u.getLoadedAsset,'StaticMesh /Engine/BasicShapes/Cylinder.Cylinder')
   local lens=u.createStaticMeshComponent('StaticMesh /Engine/BasicShapes/Cylinder.Cylinder',{visible=false,collisionEnabled=false,tag='AbioticVR_V98_ScopeLens'})
   if not valid(lens) then error('no lens shape (engine cylinder)') end
   quiet_part(lens)
   local base=u.find_required_object('Material /Engine/EngineMaterials/EmissiveMeshMaterial.EmissiveMeshMaterial')
   if not valid(base) then error('no lens material (engine emissive material)') end
   pcall(function() base:set_property('BlendMode',0);base:set_property('TwoSided',false) end)
   local material=lens:CreateDynamicMaterialInstance(0,base,'AbioticVR_V98_ScopeMaterial')
   if not valid(material) then error('no lens material instance') end
   material:SetTextureParameterValue('LinearColor',target)
   local camera=u.createSceneCaptureComponent({visible=false,collisionEnabled=false,tag='AbioticVR_V98_ScopeCamera'})
   if not valid(camera) then error('no scope camera (scene capture)') end
   pcall(V.v89_mark_local_only,camera)
   camera.TextureTarget=target
   -- V255: the scope picture is lit without Lumen (screen-space light and reflections). With
   -- the game's Lumen global illumination on, the scope camera ran a second full Lumen scene
   -- (much graphics memory and frame time). data.scope.full_lighting=true = as before.
   if data.scope.full_lighting~=true then
    local ok_pp=pcall(function()
     local pp=camera.PostProcessSettings
     pp.bOverride_DynamicGlobalIlluminationMethod=true;pp.DynamicGlobalIlluminationMethod=2 -- 2 = screen space
     pp.bOverride_ReflectionMethod=true;pp.ReflectionMethod=2 -- 2 = screen space
     camera.PostProcessSettings=pp
     camera.PostProcessBlendWeight=1.0
    end)
    if not v98.pp_logged then v98.pp_logged=true;d.log('SCOPE camera lighting | lumen=off (screen space) | set='..tostring(ok_pp)) end
   end
   -- Crosshair: two thin black bars just in front of the glass. Optional.
   local bars={}
   pcall(function()
    for i=1,2 do
     local bar=u.createStaticMeshComponent('StaticMesh /Engine/BasicShapes/Cube.Cube',{visible=false,collisionEnabled=false,tag='AbioticVR_V98_ScopeCross'})
     if valid(bar) then
      quiet_part(bar)
      local black=bar:CreateDynamicMaterialInstance(0,base,'AbioticVR_V98_ScopeCrossMaterial'..i)
      if valid(black) then black:SetVectorParameterValue('Color',u.color_from_rgba(0,0,0,1.0)) end
      bars[#bars+1]=bar
     end
    end
   end)
   -- V246: the gun's own reticle: a thin see-through panel just in front of the glass
   local reticle,ret_mid=nil,nil
   pcall(function()
    local glass=u.find_required_object('MaterialInstanceConstant /Engine/EngineMaterials/Widget3DPassThrough_Translucent.Widget3DPassThrough_Translucent')
    if not valid(glass) then return end
    reticle=u.createStaticMeshComponent('StaticMesh /Engine/BasicShapes/Cube.Cube',{visible=false,collisionEnabled=false,tag='AbioticVR_V246_ScopeReticle'})
    if not valid(reticle) then reticle=nil;return end
    quiet_part(reticle)
    ret_mid=reticle:CreateDynamicMaterialInstance(0,glass,'AbioticVR_V246_ScopeReticleMaterial')
    if not valid(ret_mid) then pcall(u.detachAndDestroyComponent,reticle,true,true);reticle=nil;ret_mid=nil end
   end)
   d.log('SCOPE made | picture='..tostring(v98.picture_px)..'x'..tostring(v98.picture_px)..' | lens=engine cylinder | crosshair_bars='..#bars..' | game_reticle_panel='..tostring(reticle~=nil))
   return {lens=lens,material=material,camera=camera,target=target,bars=bars,reticle=reticle,ret_mid=ret_mid}
  end,
  place=function(parts,layout,o)
   local size=o.lens_cm/100
   -- V99: the lens and crosshair are fastened to the gun you see, once, and
   -- then ride it exactly (V98 placed them in the world every frame, a frame
   -- behind the gun and along the game's smoothed aim: they floated).
   local gun=S.held_visual
   local fastened=valid(gun) and parts.signature==layout.signature and parts.gun==d.key(gun)
   if not fastened then
    local function put(c,spot,scale)
     V.origin_setters:world(c,spot.location,spot.rotation)
     V.origin_setters:scale(c,scale)
     if valid(gun) then
      c:K2_AttachTo(gun,none,1,false) -- keep where it is in the world, then ride the gun
      pcall(function() c:SetWorldScale3D(u.vector(scale.X,scale.Y,scale.Z)) end)
     end
    end
    put(parts.lens,layout.lens,{X=size,Y=size,Z=0.001})
    if #parts.bars==2 then
     put(parts.bars[1],layout.cross,{X=size,Y=0.0004,Z=0.0004})
     put(parts.bars[2],layout.cross,{X=0.0004,Y=size,Z=0.0004})
    end
    if valid(parts.reticle) then put(parts.reticle,layout.cross,{X=size,Y=size,Z=0.0002}) end
    if valid(gun) then
     parts.signature=layout.signature;parts.gun=d.key(gun)
     v98.fastened=(v98.fastened or 0)+1
     if v98.fastened<=12 then d.log('SCOPE lens fastened to the gun | '..tostring(layout.signature)) end
    end
   end
   V.origin_setters:world(parts.camera,layout.camera.location,layout.camera.rotation)
   if parts.fov~=o.fov then parts.camera.FOVAngle=o.fov;parts.fov=o.fov end
   if parts.brightness~=o.brightness then
    parts.material:SetVectorParameterValue('Color',u.color_from_rgba(o.brightness,o.brightness,o.brightness,o.brightness))
    parts.brightness=o.brightness
   end
   -- V246: the held gun's own reticle (looked for when the gun changes, then once a second until found)
   if valid(parts.reticle) and data.scope.game_reticle==true then
    local now=os.clock()
    if parts.ret_for~=v98.key or (not parts.ret_ok and now>=(parts.ret_next or 0)) then
     parts.ret_for=v98.key;parts.ret_next=now+1
     local tex,name,col=v98.overlay()
     local ok_id=tex and identity(tex) or nil
     if tex and ok_id~=parts.ret_tex then
      -- V249: a start that never finished (the game stopped during it) switches the gun's reticle off
      data.scope.reticle_drawing=true;save()
      local ok,err=pcall(v98.reticle_draw,parts,tex)
      data.scope.reticle_drawing=nil;save()
      if ok then
       parts.ret_tex=ok_id
       local k=math.max(col.R,col.G,col.B,1)
       pcall(function() parts.ret_mid:SetTextureParameterValue(v103.tilt_name(),parts.ret_rt) end)
       pcall(function() parts.ret_mid:SetScalarParameterValue(u.fname_from_string('OpacityFromTexture'),1.0) end)
       pcall(function() parts.ret_mid:SetVectorParameterValue(u.fname_from_string('BackColor'),u.color_from_rgba(0,0,0,0)) end)
       pcall(function() parts.ret_mid:SetVectorParameterValue(u.fname_from_string('TintColorAndOpacity'),u.color_from_rgba(col.R/k,col.G/k,col.B/k,1.0)) end)
       v98.ret_logs=(v98.ret_logs or 0)+1
       if v98.ret_logs<=8 then d.log(string.format('SCOPE reticle: the gun\'s own | %s | %s | colour=%.2f,%.2f,%.2f | copy=%s',tostring(v98.key),tostring(name),col.R,col.G,col.B,tostring(v98.ret_tried))) end
      else
       parts.ret_tex=nil
       v98.ret_fails=(v98.ret_fails or 0)+1
       if v98.ret_fails<=3 then d.log('SCOPE reticle: could not be copied | '..tostring(err)..' | the mod\'s crosshair is used') end
       if v98.ret_fails>=3 then data.scope.game_reticle_broken=true end
      end
     elseif not tex then
      parts.ret_tex=nil
      if (v98.ret_none_logs or 0)<4 then v98.ret_none_logs=(v98.ret_none_logs or 0)+1;d.log('SCOPE reticle: the game has none for '..tostring(v98.key)..' ('..tostring(name or 'no scope plane')..'); the mod\'s crosshair is used') end
     end
     parts.ret_ok=parts.ret_tex~=nil and data.scope.game_reticle_broken~=true
    end
   else parts.ret_ok=false end
   if parts.ret_shown~=(parts.ret_ok==true) then
    parts.ret_shown=parts.ret_ok==true
    if parts.shown and valid(parts.reticle) then parts.reticle:SetVisibility(parts.ret_shown,false) end
    parts.cross=nil -- the crosshair bars are decided again below
   end
   local cross=o.crosshair and #parts.bars==2 and not parts.ret_shown
   if parts.cross~=cross then
    parts.cross=cross
    if parts.shown then for _,bar in ipairs(parts.bars) do bar:SetVisibility(cross==true,false) end end
   end
  end,
  show=function(parts,on)
   parts.shown=on
   -- V255: the camera first, each part on its own. The lens rides the gun and is destroyed
   -- with it on a weapon switch; V254 and before then failed on the lens and never got to
   -- the camera, which kept drawing the whole scene again every frame (graphics memory and
   -- frame time) for the rest of the session.
   if valid(parts.camera) then pcall(function() parts.camera:SetVisibility(on,false) end) end
   if valid(parts.lens) then pcall(function() parts.lens:SetVisibility(on,false) end) end
   for _,bar in ipairs(parts.bars or {}) do if valid(bar) then pcall(function() bar:SetVisibility(on and parts.cross==true,false) end) end end
   if valid(parts.reticle) then pcall(function() parts.reticle:SetVisibility(on and parts.ret_shown==true,false) end) end
  end,
  -- The game's flat-screen scope mask: five planes in front of its camera.
  hide_game_overlay=function(hidden)
   local pawn=S.local_pawn
   if not valid(pawn) then return end
   for _,name in ipairs(SCOPE_PLANES) do
    local plane=peek(pawn,name)
    if valid(plane) then plane:SetHiddenInGame(hidden,false) end
   end
  end,
  destroy=function(parts)
   -- V255: also what is left after the gun took the lens with it (the camera and both pictures)
   if valid(parts.camera) then pcall(function() parts.camera:SetVisibility(false,false);parts.camera.TextureTarget=nil end) end
   for _,c in ipairs({parts.lens,parts.camera,(parts.bars or {})[1],(parts.bars or {})[2],parts.reticle}) do
    if valid(c) then pcall(u.detachAndDestroyComponent,c,true,true) end -- each part has its own small actor
   end
   local lib=nil
   pcall(function() lib=u.find_default_instance('Class /Script/Engine.KismetRenderingLibrary') end)
   for _,rt in ipairs({parts.target,parts.ret_rt}) do
    if valid(rt) and valid(lib) then pcall(function() lib:ReleaseRenderTarget2D(rt) end) end
   end
   parts.target=nil;parts.ret_rt=nil -- V260: never released twice
   v98.destroyed=(v98.destroyed or 0)+1
   if v98.destroyed<=6 then d.log('SCOPE old parts cleared (camera and pictures released) | times='..v98.destroyed) end
  end,
  -- The held weapon changed: the menu shows that weapon's own values.
  changed=function(key,weapon)
   v98.key=key
   local config=d.config
   pcall(config.setValue,'afvr_v98_scope_this',weapon~=nil,true)
   if weapon then
    pcall(config.setValue,'afvr_v98_scope_mag',weapon.magnification or scope_lib.LEARNED_MAG,true)
    pcall(config.setValue,'afvr_v98_scope_forward',tonumber(weapon.forward) or 0,true)
    pcall(config.setValue,'afvr_v98_scope_up',tonumber(weapon.up) or 0,true)
    pcall(config.setValue,'afvr_v98_scope_right',tonumber(weapon.right) or 0,true)
    pcall(config.setValue,'afvr_v235_seat_forward',tonumber(weapon.seat_forward) or 0,true)
    pcall(config.setValue,'afvr_v235_seat_up',tonumber(weapon.seat_up) or 0,true)
    pcall(config.setValue,'afvr_v235_seat_right',tonumber(weapon.seat_right) or 0,true)
    -- Once per weapon: its bones, in case one marks the scope (a better
    -- starting place for the lens than "above the hand").
    if not v98.bones_logged[key] and valid(S.held_visual) then
     v98.bones_logged[key]=true
     pcall(function()
      local names={}
      for i=0,math.min(S.held_visual:GetNumBones(),60)-1 do names[#names+1]=S.held_visual:GetBoneName(i):to_string() end
      d.log('SCOPE weapon bones | weapon='..tostring(key)..' | bones='..table.concat(names,','))
     end)
    end
   end
  end})
 -- One-off measurement when a laser weapon is fired: where every part of the
 -- weapon really is, compared with the visible muzzle and the hand. Read only.
 local function laser_probe()
  v94.probes=v94.probes+1
  local n=v94.probes
  local proxy,source=S.held_visual,S.held_component
  if not valid(proxy) or not valid(source) then d.log('LASER PROBE '..n..' | no held weapon');return end
  local function where(c)
   if not valid(c) then return nil end
   local ok,l=pcall(function() return c:K2_GetComponentLocation() end)
   return ok and l and {X=l.X,Y=l.Y,Z=l.Z} or nil
  end
  local function socket(c,name)
   local ok,l=pcall(function()
    if c:DoesSocketExist(fname(name))~=true then return nil end
    return c:GetSocketLocation(fname(name))
   end)
   return ok and l and {X=l.X,Y=l.Y,Z=l.Z} or nil
  end
  local function cm(a,b)
   if not a or not b then return 'n/a' end
   return string.format('%.0f',math.sqrt((a.X-b.X)^2+(a.Y-b.Y)^2+(a.Z-b.Z)^2))
  end
  local function short(o)
   local name=o and identity(o) or nil
   if not name then return 'none' end
   return name:match('([^%.:/]+)$') or name
  end
  local function class_of(o)
   local ok,name=pcall(function() return o:get_class():get_fname():to_string() end)
   return ok and name or '?'
  end
  -- A socket name arrives as an engine name object, not as text.
  local function name_text(v)
   if v==nil then return 'None' end
   if type(v)=='string' then return v end
   local ok,text=pcall(function() return v:to_string() end)
   return ok and text or tostring(v)
  end
  local grip=where(S.raw_grip_references and S.raw_grip_references[right])
  local muzzle=socket(proxy,'Muzzle')
  local anchor=nil
  pcall(function() anchor=where(shared.getBarrelFxAnchor and shared.getBarrelFxAnchor(false) or nil) end)
  local head=valid(head_anchor) and where(head_anchor) or nil
  -- How far the hidden gun is turned from the visible one (0 = they point the same way).
  local turned='n/a'
  pcall(function()
   local a,b=source:GetForwardVector(),proxy:GetForwardVector()
   local dot=math.max(-1,math.min(1,a.X*b.X+a.Y*b.Y+a.Z*b.Z))
   turned=string.format('%.0f',math.deg(math.acos(dot)))
  end)
  d.log(string.format('LASER PROBE %d | asset=%s | hidden_gun_socket_space=%s | visible_muzzle_from_hand_cm=%s | barrel_anchor_from_muzzle_cm=%s | hidden_gun_muzzle_from_muzzle_cm=%s | hidden_gun_root_from_hand_cm=%s | hidden_gun_turned_from_visible_deg=%s | visible_gun_root_from_hand_cm=%s | head_from_muzzle_cm=%s',
   n,tostring(S.held_asset),tostring(S.v95_socket_space),cm(muzzle,grip),cm(anchor,muzzle),cm(socket(source,'Muzzle'),muzzle),cm(where(source),grip),turned,cm(where(proxy),grip),cm(head,muzzle)))
  local pawn=d.key(S.local_pawn)
  local actors,seen={}, {}
  local function add(actor)
   if valid(actor) and not seen[d.key(actor)] and #actors<4 then seen[d.key(actor)]=true;actors[#actors+1]=actor end
  end
  -- The weapon is its own actor (V94 run: the gun mesh belongs to the player,
  -- the laser parts to Weapon_Gun_Laser_..._C). It is found through the
  -- player's "item in hand", and through effects already moved to the barrel.
  pcall(function() add(d.property(S.local_pawn,'ItemInHand_BP')) end)
  pcall(function()
   local moved=shared.getBarrelFxAnchor and shared.getBarrelFxAnchor(false)
   local on_anchor=moved and d.property(moved,'AttachChildren')
   if on_anchor then for _,kid in pairs(on_anchor) do if valid(kid) then pcall(function() add(kid:GetOwner()) end) end end end
  end)
  local kids=d.property(source,'AttachChildren')
  if kids then for _,kid in pairs(kids) do if valid(kid) then pcall(function() add(kid:GetOwner()) end) end end end
  pcall(function() add(source:GetOwner()) end)
  local scene=u.get_class('Class /Script/Engine.SceneComponent')
  for _,actor in ipairs(actors) do
   local is_pawn=d.key(actor)==pawn
   local list=nil
   pcall(function() list=actor:K2_GetComponentsByClass(scene) end)
   local shown=0
   for _,c in pairs(list or {}) do
    if valid(c) and shown<40 then
     local name=short(c)
     local lower=name:lower()
     -- On the player only the laser parts are of interest; a weapon is listed whole.
     if not is_pawn or lower:find('laser',1,true) or lower:find('beam',1,true) or lower:find('niagara',1,true) then
      shown=shown+1
      local at=where(c)
      local extra=''
      pcall(function()
       local active=d.property(c,'LaserActive')
       if active~=nil then
        local e=d.property(c,'LaserEnd')
        extra=string.format(' | laser_active=%s | laser_end_from_muzzle_cm=%s | beam_particles=%s',tostring(active),
         e and cm({X=e.X,Y=e.Y,Z=e.Z},muzzle) or 'n/a',short(d.property(c,'NiagaraComponent')))
       end
      end)
      pcall(function()
       if c.GetAsset then extra=extra..' | effect='..short(c:GetAsset())..' | effect_active='..tostring(c:IsActive()) end
      end)
      d.log(string.format('LASER PROBE %d | owner=%s | part=%s | class=%s | attached_to=%s @ %s | from_muzzle_cm=%s | from_hand_cm=%s | from_head_cm=%s | visible=%s | hidden_in_game=%s | absolute_location=%s%s',
       n,short(actor),name,class_of(c),short(d.property(c,'AttachParent')),name_text(d.property(c,'AttachSocketName')),
       cm(at,muzzle),cm(at,grip),cm(at,head),tostring(d.property(c,'bVisible')),tostring(d.property(c,'bHiddenInGame')),
       tostring(d.property(c,'bAbsoluteLocation')),extra))
     end
    end
   end
  end
 end
 -- Before the level changes, everything cached here belongs to a world that is
 -- about to be destroyed. A freed address can be handed to an unrelated new
 -- object that then passes the validity check, so nothing may be touched or
 -- destroyed through these references: they are simply dropped (V92).
 local function forget_world(reason)
  pcall(redirect.forget,redirect)
  pcall(body.forget,body)
  pcall(other.forget)
  head_anchor=nil;head_retry=0;head_ready=0
  S.v92_watch_extra=nil
  -- V94: the PC is gone with the level; the player's UI size comes back.
  if v94.pc_open then v94.pc_open=false;pcall(pc.closed,pc,'level change');pcall(pc_view.closed,pc_view,'level change') end
  pcall(v104.forget) -- V342
  v103.menu=false;pcall(ui_place.closed,ui_place,'level change')
  if v103.tab then v103.tab.shown=false;v103.tab.parts={};v103.tab.point=nil;v103.tab.up=false;v103.tab.last=nil;v103.tab.left=nil end
  if v103.tilt then local z=v103.tilt;z.taking=false;if v103.quad_parked then pcall(v103.quad_park,false) end;z.box=nil;z.rt=nil;z.rt_id=nil;z.inv_id=nil;z.box_id=nil;z.mid=nil;z.back_mid=nil;z.back_tex=nil;z.back_dark=nil;z.frame=nil;z.placed=nil;z.grab_rel=nil;z.active=false;z.checked=nil;z.asking=nil;z.retry=nil;z.retain=nil;z.watch=nil;z.before=nil;z.escape=nil;z.bases=nil;z.shown_id=nil;z.kind=nil;z.glass_made=nil;local L=v103.lin;if L then L.rt=nil;L.rt_id=nil;L.src_id=nil;L.gamma_set=nil;L.fails=0;L.off=nil end end
  pcall(wrist_place.forget,wrist_place)
  pcall(keyboard.forget,keyboard);v102.panel=nil;v102.bars={};v102.field=nil;v102.field_id=nil;v102.ups={};v102.tips={};v94.kb_shown=false;v103.kb_near=false;v103.kb_carry=false;v103.kb_stretch=false
  pcall(wall.forget,wall);wall.last_w=nil;v101.key=nil;v101.ignore={}
  pcall(beam.forget,beam);v97.fix=nil;v97.laser.weapon=nil;v97.laser.asset=nil;v97.laser.effects={};v97.beam_material=nil;v97.colour_logged=nil;hand_bones={}
  pcall(scope.forget,scope)
  v94.boxes=nil;v94.lists=nil;v94.target=nil;v94.probe_due=nil
  d.log('WORLD CHANGE ('..tostring(reason)..'): pointing, body, arms, helmet and head-anchor references dropped; nothing destroyed')
 end
 if u.registerPreLevelChangeCallback then
  u.registerPreLevelChangeCallback(function(_,name)
   forget_world('pre-level-change:'..tostring(name))
   v180.menu=menu_forward_lib.is_menu(name)
   -- V98: the main menu has the same fault as the PC had (the game's view
   -- direction does not follow the hand there, so UEVR's counter-turn swings
   -- the world). Aim is paused for the menu and the view is set facing forward.
   if tostring(name):lower():find('mainmenu',1,true) then
    menu_view:opened()
    -- V110: one recentre only, once UEVR has settled (V109 log: two recentres,
    -- 60 degrees apart, were the main menu's "world moves").
    if menu_view.base then v98.recenter_at=os.clock()+1.5;v103.mm_wait=true end
   else
    menu_view:closed('left the main menu')
   end
  end)
 end
 -- V186: the way YOUR body faces (world yaw), for the share script to send; nil while the body view is off
 shared.afvrBodyFacing=function() if body.on and tonumber(body.facing) then return tonumber(body.facing) end;return nil end
 -- V251: the performance monitor (Performance page, off by default).
 -- M.tp is pcall that also times the call while the monitor is on.
 M.perf=require('libs/abiotic_perf').shared()
 if V.callback_cost and V.callback_cost.tap==nil then V.callback_cost.tap=M.perf end
 function M.tp(name,fn,...)
  local P=M.perf
  if not P.on then return pcall(fn,...) end
  local t0=os.clock()
  local a,b,c,e=pcall(fn,...)
  P:add(name,os.clock()-t0)
  return a,b,c,e
 end
 -- ---- V308: hand poses on EMPTY hands, shown to other players (libs/abiotic_hand_pose.lua) ----
 -- Open palm, relaxed, point, thumbs up, fist - picked from what the controller senses.
 -- Everything hangs off M.poses: this function is close to Lua's limit of 200 names.
 if data.hand_poses==nil then data.hand_poses=true end
 M.poses={lib=M.pose_lib,sides={},handles={},writes=0,changes=0,logged=0,rel={},others_made=0,other_writes=0,
  SIDES={'left','right'},SIGNS={[1]='right',[-1]='left'},inp={left={},right={}}}
 shared.afvr_my_poses={l=0,r=0}
 -- one of UEVR's on/off controller signals for one hand: true / false, nil = cannot be read
 function M.poses.act(name,source)
  local P=M.poses
  local h=P.handles[name]
  if h==nil then
   -- UEVR's names are tried as written and in small letters (as the core does for the A
   -- button); the spelling that is first seen ON is the one used from then on
   h={}
   pcall(function() h.a=vr.get_action_handle('/actions/default/in/'..name) end)
   pcall(function() h.b=vr.get_action_handle('/actions/default/in/'..string.lower(name)) end)
   if h.a==0 then h.a=nil end -- 0 = UEVR does not know a signal of that name
   if h.b==0 then h.b=nil end
   P.handles[name]=h
  end
  if h.use~=nil then
   local ok,on=pcall(vr.is_action_active,h.use,source)
   if not ok then return nil end
   return on==true
  end
  local known=false
  if h.a~=nil then
   local ok,on=pcall(vr.is_action_active,h.a,source)
   if ok then known=true;if on==true then h.use=h.a;return true end end
  end
  if h.b~=nil then
   local ok,on=pcall(vr.is_action_active,h.b,source)
   if ok then known=true;if on==true then h.use=h.b;return true end end
  end
  if not known then return nil end
  return false
 end
 -- are this hand's controllers the Quest / Frame kind, through OpenXR? Only then do the
 -- touch signals mean "thumb on a control" and "finger on the trigger" (the binding file
 -- _interaction_profiles_oculus_touch_controller.json in the profile folder sets that up).
 function M.poses.touch_layout(side)
  local P=M.poses
  local ib=shared.afvr_index
  local text=type(ib)=='table' and ib.last or nil
  if text~=P.layout_text or P.layout==nil then
   P.layout_text=text;P.layout={}
   -- V310: on both test PCs the controller kind could not be read at all ("none OpenXR
   -- functions missing"), so the touch signals were never even looked at. Now only Valve
   -- Index controllers are left out (their touch signals are the trackpad); everywhere
   -- else a signal is believed once it has been seen to work (the picker's own check).
   P.layout.right,P.layout.left=true,true
   if type(text)=='string' and text:match('^(%S+)')=='openxr' then
    P.layout.right=text:match(' R (%S+)')~='/interaction_profiles/valve/index_controller'
    P.layout.left=text:match(' L (%S+)')~='/interaction_profiles/valve/index_controller'
   end
  end
  return P.layout~=nil and P.layout[side]==true
 end
 -- what the controllers sense, both hands (30 times a second)
 function M.poses.sense()
  local P=M.poses
  local now=os.clock()
  local lt,rt,buttons=0,0,0
  local raw=shared.afvr_raw_pad
  if type(raw)=='table' then
   for _,r in pairs(raw) do
    if type(r)=='table' and now-(tonumber(r.at) or 0)<0.3 then
     lt=math.max(lt,tonumber(r.bLeftTrigger) or 0);rt=math.max(rt,tonumber(r.bRightTrigger) or 0)
     buttons=buttons|(math.tointeger(tonumber(r.wButtons) or 0) or 0)
    end
   end
  end
  local ls,rs=AFVR_HANDS.left_source(),AFVR_HANDS.right_source()
  local L,R=P.inp.left,P.inp.right
  L.grip=P.act('Grip',ls)==true;R.grip=P.act('Grip',rs)==true
  L.trig=lt/255;R.trig=rt/255
  L.thumb_pressed=(buttons&0xC040)~=0 -- X, Y, left stick click
  R.thumb_pressed=(buttons&0x3080)~=0 -- A, B, right stick click
  L.index_touch,L.thumb_touch,R.index_touch,R.thumb_touch=nil,nil,nil,nil
  if P.touch_layout('left') then
   L.index_touch=P.act('BButtonTouchLeft',ls)
   -- V309: UEVR's own spelling is "Thumbrest..." (small r, read in its source); V308 asked
   -- for "ThumbRest...", which UEVR does not know, so a thumb on the rest was never seen
   local a,t=P.act('AButtonTouchLeft',ls),P.act('ThumbrestTouchLeft',ls)
   if a~=nil or t~=nil then L.thumb_touch=(a==true or t==true) end
  end
  if P.touch_layout('right') then
   -- V314: one signal for the trigger touch of BOTH hands only ever worked for one of them
   -- (Quest PC: left yes, right never; Steam Frame PC: right yes, left never - the hand that
   -- "stuck in a thumbs up"). Each hand has its own signal now: left = BButtonTouchLeft,
   -- right = BButtonTouchRight. (The old shared one is still read for the right hand so a
   -- controller layout from before V314 keeps working.) The right thumb is AButtonTouchRight
   -- and the thumb rest.
   local i1,i2=P.act('BButtonTouchRight',rs),P.act('BButtonTouchLeft',rs)
   if i1~=nil or i2~=nil then R.index_touch=(i1==true or i2==true) end
   local a,t=P.act('AButtonTouchRight',rs),P.act('ThumbrestTouchRight',rs)
   if a~=nil or t~=nil then R.thumb_touch=(a==true or t==true) end
  end
 end
 function M.poses.hand(side)
  local h=nil
  pcall(function() h=M.hands_lib.getHandComponent(side=='left' and left or right,'Arms') end)
  if h==nil or not valid(h) or h.GetNumBones==nil or h.SetBoneRotationByName==nil then return nil end
  return h
 end
 -- is this hand holding nothing at all, and is nobody else posing its fingers?
 function M.poses.empty(side)
  if S.transition_active==true or flush.active then return false end
  local ls=live.sides and live.sides[side]
  if ls and (ls.active or (tonumber(ls.weight) or 0)>0) then return false end
  if side=='right' then
   return tostring(S.held_category or 'none')=='none' and not valid(S.held_visual) and (tonumber(V.grip_pose_settle_remaining) or 0)<=0
  end
  return support.active==nil and shared.afvr_support_active~=true and shared.afvr_left_grip_saved==nil
   and shared.afvr_two_hand_melee~=true and v120.game_out~=true and v120.up~=true
 end
 -- V311: a menu is open and what the RIGHT hand holds has been put out of sight for it
 -- (V228): the hand is free to point. The item's grip is set again when the menu closes.
 function M.poses.lowered()
  if V.v228_lowered==nil or S.vr_pointer_active~=true then return false end
  if S.transition_active==true or flush.active or (tonumber(V.grip_pose_settle_remaining) or 0)>0 then return false end
  local ls=live.sides and live.sides.right
  return not (ls and (ls.active or (tonumber(ls.weight) or 0)>0))
 end
 -- a hand seen for the first time: its finger bones, and which way each finger curls
 function M.poses.build(st,side,hand)
  local P=M.poses
  -- The core notes every finger's rest angle the first time it poses a hand, and judges every
  -- grip it copies from the game against those notes. That has to happen before anything here
  -- curls a finger. V311: for the RIGHT hand too - on a fresh hand (new level, respawn) the
  -- poses curled the empty hand first, the core then noted a curled hand as "at rest" and held
  -- items got wrong finger grips ("the hand gripping animation is all messed up").
  local function note_rest(h)
   local fields,neutral={},V.grip_pose_local_neutral
   for k,v in pairs(V) do if shared_grip_field(k) then fields[k]=v end end
   pcall(V.apply_grip_pose_to_resolved_hand,h,'open','V308_pose',side)
   neutral=neutral or V.grip_pose_local_neutral
   local created={}
   for k in pairs(V) do if shared_grip_field(k) and fields[k]==nil then created[#created+1]=k end end
   for _,k in ipairs(created) do V[k]=nil end
   for k,v in pairs(fields) do V[k]=v end
   if V.grip_pose_local_neutral==nil then V.grip_pose_local_neutral=neutral end
  end
  note_rest(hand)
  if side=='right' and type(V.get_authoritative_right_hand)=='function' then
   local ok,core_hand=pcall(V.get_authoritative_right_hand)
   if ok and core_hand~=nil and core_hand~=hand and valid(core_hand) then note_rest(core_hand) end
  end
  local list,names,parents={},{},{}
  local want_right=side=='right'
  local function entry(b,n,parent)
   local t=hand:GetBoneTransformByName(b,1)
   local p,q=t.Translation,t.Rotation
   list[#list+1]={name=n,parent=parent,p={X=p.X,Y=p.Y,Z=p.Z},q={X=q.X,Y=q.Y,Z=q.Z,W=q.W}}
   names[n]=b
  end
  for i=0,(tonumber(hand:GetNumBones()) or 0)-1 do
   local b=hand:GetBoneName(i)
   local n=b:to_string()
   if V._is_finger_bone_name(n) and (V._is_right_bone_name(n)==true)==want_right then
    local pb=hand:GetParentBone(b)
    local pn=pb:to_string()
    entry(b,n,pn)
    parents[pn]=pb
   end
  end
  for pn,pb in pairs(parents) do if not names[pn] then entry(pb,pn,'') end end
  local model,why=P.lib.model(list,side)
  if not model then error(tostring(why)) end
  -- every bone of the hand as it is now (empty, at rest): what a copy for another player's
  -- wrist is made from later, whatever this hand is doing by then
  local snapshot={}
  for i=0,(tonumber(hand:GetNumBones()) or 0)-1 do
   local b=hand:GetBoneName(i)
   snapshot[#snapshot+1]={name=b,text=b:to_string(),pose=copy_transform(hand:GetBoneTransformByName(b,1))}
  end
  st.model=model;st.names=names;st.snapshot=snapshot
  pcall(P.measure,side,hand)
  d.log(string.format('HAND POSES | %s hand ready | finger_bones=%d | palm side agrees with: the fingers\' own bend=%s, the thumb=%s | controller_seat_measured=%s',
   side,model.count,tostring(model.bend_agrees),tostring(model.thumb_agrees),tostring(P.rel[side]~=nil)))
 end
 -- where my own hand sits on its controller (other players' hands are seated the same way);
 -- not while a wall is holding the hand back
 function M.poses.measure(side,hand)
  local hid=side=='left' and left or right
  if V.solid and V.solid.block and V.solid.block[hid] then return end
  local c=M.controllers_lib.getController(hid,true)
  if not valid(c) then return end
  local cr,cp=c:K2_GetComponentRotation(),c:K2_GetComponentLocation()
  local hr,hl,hs=hand:K2_GetComponentRotation(),hand:K2_GetComponentLocation(),hand:K2_GetComponentScale()
  local ic=arms_lib.inverse(arms_lib.quat_from_rotator(cr.Pitch,cr.Yaw,cr.Roll))
  local x,y,z=arms_lib.rotate(ic,hl.X-cp.X,hl.Y-cp.Y,hl.Z-cp.Z)
  if x~=x or math.abs(x)+math.abs(y)+math.abs(z)>60 then return end -- not a hand on its controller
  -- V325 ("the host's left hand is still floating and not connected to the body"): how the hand
  -- PART sits on the controller (above) is the same for both hands and differs between our two
  -- PCs (a quarter turn about another axis); the rest of each hand's fit is in its bones. A copy
  -- on another PC has that PC's bones, so the part's seat alone turned it the wrong way. What is
  -- sent now as well is where the hand's own BONE (the one the fingers hang from) sits on the
  -- controller; the other PC puts its copy's hand bone exactly there.
  local bone=nil
  local st=M.poses.sides[side]
  if st and st.model and st.names and st.names[st.model.hand] then
   pcall(function()
    local t=hand:GetBoneTransformByName(st.names[st.model.hand],0)
    local r,l=t.Rotation,t.Translation
    local bx,by,bz=arms_lib.rotate(ic,l.X-cp.X,l.Y-cp.Y,l.Z-cp.Z)
    if bx==bx and math.abs(bx)+math.abs(by)+math.abs(bz)<60 then
     bone={q=arms_lib.multiply(ic,{X=r.X,Y=r.Y,Z=r.Z,W=r.W}),p={X=bx,Y=by,Z=bz}}
    end
   end)
  end
  M.poses.rel[side]={q=arms_lib.multiply(ic,arms_lib.quat_from_rotator(hr.Pitch,hr.Yaw,hr.Roll)),p={X=x,Y=y,Z=z},s={X=hs.X,Y=hs.Y,Z=hs.Z},bone=bone}
  -- V317: other players are sent this seat (see M.poses.other): how MY hand sits on MY controller
  local seat=shared.afvr_my_seat
  if not seat then seat={};shared.afvr_my_seat=seat end
  seat[side]=M.poses.rel[side]
 end
 -- one pass: every finger bone of one hand set for these curls (parents before children)
 function M.poses.write(hand,model,names,cur,out)
  local r=hand:GetBoneTransformByName(names[model.hand],1).Rotation
  local solved=M.poses.lib.solve(model,cur,{X=r.X,Y=r.Y,Z=r.Z,W=r.W},out)
  for i=1,#solved do
   local s=solved[i]
   hand:SetBoneRotationByName(names[s.name],flush.rot(s.q),1)
  end
 end
 function M.poses.rest(st)
  local c=st.cur
  c.thumb,c.index,c.middle,c.ring,c.pinky=0,0,0,0,0
 end
 -- switched off: empty hands go back to their rest pose
 function M.poses.stop()
  local P=M.poses
  for _,side in ipairs(P.SIDES) do
   local st=P.sides[side]
   if st and st.model and st.was_empty and valid(st.hand) then
    P.rest(st)
    pcall(P.write,st.hand,st.model,st.names,st.cur,st.out)
   end
   if st then st.pose=0;st.was_empty=false end
  end
  shared.afvr_my_poses.l=0;shared.afvr_my_poses.r=0
 end
 function M.poses.frame(dt)
  local P=M.poses
  if data.hand_poses==false then
   if P.on then P.on=false;P.stop() end
   return
  end
  P.on=true
  dt=math.max(0,math.min(0.1,tonumber(dt) or 0))
  local now=os.clock()
  local poll=now>=(P.poll_at or 0)
  if poll then
   P.poll_dt=math.min(0.2,now-(P.poll_last or now));P.poll_last=now;P.poll_at=now+0.033
   P.sense()
  end
  for _,side in ipairs(P.SIDES) do
   local st=P.sides[side]
   if not st then st={picker=P.lib.picker(),cur={thumb=0,index=0,middle=0,ring=0,pinky=0},pose=0,out={},errors=0};P.sides[side]=st end
   if poll then
    local hand=P.hand(side)
    local key=hand and d.key(hand) or nil
    if key~=st.key then st.key=key;st.model=nil;st.names=nil;st.snapshot=nil;st.failed=nil;st.was_empty=false;st.errors=0;P.rest(st) end
    st.hand=hand
    local lowered=hand~=nil and side=='right' and P.lowered()
    local empty=hand~=nil and (lowered or P.empty(side))
    if empty and lowered then st.lowered=true end
    -- (a hand is only worked out while it is truly empty and at rest, never around a hidden item)
    if empty and not lowered and not st.model and not st.failed then
     local ok,why=pcall(P.build,st,side,hand)
     if not ok or not st.model then
      st.failed=true;st.model=nil
      d.log('HAND POSES | '..side..' hand: could not be worked out, poses off for this hand | '..tostring(why))
     end
    end
    if empty and st.model then
     if not st.was_empty then st.force=true;st.assert_at=now+3 end -- whoever posed the fingers has just let go
     local inp=P.inp[side]
     local pose=st.picker:update(inp,P.poll_dt)
     -- V311: a menu is open (tablet inventory, any menu the RIGHT hand points at): the empty
     -- right hand points, whatever the fingers rest on
     if side=='right' and (S.vr_pointer_active==true or S.pc_overlay_active==true) then pose=P.lib.POINT end
     -- V337: the keyboard is up: BOTH empty hands point, so either index finger can type
     -- (a hand whose trigger is being pulled - carrying or resizing it - keeps its own pose)
     if v94.kb_shown==true and (tonumber(inp.trig) or 0)<0.3 then pose=P.lib.POINT end
     if pose~=st.pose then
      st.pose=pose;P.changes=P.changes+1
      if P.logged<24 then
       P.logged=P.logged+1
       d.log(string.format('HAND POSES | %s hand | %s | grip=%s trigger=%.2f finger_on_trigger=%s thumb_down=%s thumb_button=%s',side,P.lib.NAMES[pose],
        tostring(inp.grip),inp.trig or 0,tostring(inp.index_touch),tostring(inp.thumb_touch),tostring(inp.thumb_pressed)))
      end
     end
     -- every few seconds the pose is set again (cheap) and the controller seat re-measured
     if now>=(st.assert_at or 0) then st.assert_at=now+3;st.force=true;if not lowered then pcall(P.measure,side,hand) end end
     st.was_empty=true
    else
     if st.was_empty then
      P.rest(st) -- whoever holds the hand now poses it; start from rest next time
      if st.lowered and side=='right' and tostring(S.held_category or 'none')~='none' and valid(S.held_visual) then
       -- the menu closed and the item is back: its own grip, exactly as before the menu
       V.grip_fallback_applied=nil
       pcall(V.apply_one_hand_grip_pose,tostring(shared.current_grip_pose or V.grip_pose_last or 'tool'))
       P.regrips=(P.regrips or 0)+1
      end
     end
     st.lowered=false
     st.was_empty=false;st.pose=0
     if st.picker and st.picker.learn and P.inp[side] then st.picker:learn(P.inp[side],P.poll_dt) end -- V316
    end
    -- the signals are reported once they are trusted (or given up on)
    local ti,tt=st.picker.index.state,st.picker.thumb.state
    if ti~=st.said_index or tt~=st.said_thumb then
     st.said_index,st.said_thumb=ti,tt
     d.log(string.format('HAND POSES | %s hand | touch signals: finger_on_trigger=%s thumb=%s | controller_layout_with_touch=%s',side,ti,tt,tostring(P.touch_layout(side))))
    end
   end
   if st.was_empty and st.pose>0 and st.model then
    local moving=P.lib.ease(st.cur,st.pose,dt)
    if moving or st.force then
     st.force=false
     local ok,why=pcall(P.write,st.hand,st.model,st.names,st.cur,st.out)
     if ok then P.writes=P.writes+1
     else
      st.errors=st.errors+1
      if st.errors>=5 then st.failed=true;st.model=nil;st.was_empty=false;d.log('HAND POSES | '..side..' hand: fingers could not be set, poses off for this hand | '..tostring(why)) end
     end
    end
   end
  end
  local mp=shared.afvr_my_poses
  mp.l=P.sides.left and P.sides.left.was_empty and P.sides.left.pose or 0
  mp.r=P.sides.right and P.sides.right.was_empty and P.sides.right.pose or 0
 end
 -- ---- V324: the trigger finger ----------------------------------------------------------
 -- "I could add a trigger-finger squeeze of our own" - "yes". The game's own firing animation
 -- moves the fingers on some guns (SMG, sniper rifle) and not at all on others (the Gatekeeper
 -- assault rifle: 0 degrees in the V322 log). Now, on every gun, the RIGHT index finger curls
 -- with the trigger - as far as the trigger is pulled, on top of the grip or of the game's
 -- animation. Nothing is asked of the game while the trigger is not touched.
 M.trigger={t=0,applied=0,errors=0,logged=0,cache={},out={}}
 function M.trigger.busy() return (tonumber(V.grip_pose_settle_remaining) or 0)>0 or (tonumber(V.authored_finger_retry_remaining) or 0)>0 end
 -- let the finger go. back=true: put it back the way it was first (the hand keeps this item).
 -- keep=true: the pull itself is remembered (the game's animation is about to take the fingers;
 -- the finger pulls again on top of it in the same frame, so nothing is seen of this)
 function M.trigger.drop(back,keep)
  local T=M.trigger
  if back and T.base and T.applied>0 and valid(T.hand) then
   for j=1,#T.base do pcall(function() T.hand:SetBoneRotationByName(T.bones[j],flush.rot(T.base[j]),1) end) end
  end
  T.base,T.hand,T.bones,T.n,T.key=nil,nil,nil,nil,nil
  T.applied=0
  if not keep then T.t=0 end
 end
 -- the index (and middle) finger's bones of this hand, knuckle first
 function M.trigger.fingers(hand)
  local T=M.trigger
  local key=tostring(hand)
  if T.cache[key]~=nil then return T.cache[key] end
  local found={index={},middle={}}
  for i=0,(tonumber(hand:GetNumBones()) or 0)-1 do
   local b=hand:GetBoneName(i)
   local n=b:to_string()
   if V._is_finger_bone_name(n) and V._is_right_bone_name(n) then
    local f=M.poses.lib.finger_of(n)
    if found[f] then found[f][#found[f]+1]={bone=b,name=n} end
   end
  end
  for _,list in pairs(found) do table.sort(list,function(a,b) return a.name<b.name end) end
  local ok=#found.index>=3
  T.cache[key]=ok and found or false
  return T.cache[key]
 end
 function M.trigger.read(hand,list)
  local q,p={},{}
  for j=1,3 do
   local t=hand:GetBoneTransformByName(list[j].bone,1)
   local r,l=t.Rotation,t.Translation
   q[j]={X=r.X,Y=r.Y,Z=r.Z,W=r.W};p[j]={X=l.X,Y=l.Y,Z=l.Z}
  end
  return q,p
 end
 function M.trigger.frame(dt)
  local T=M.trigger
  local wrote=live.wrote_right==true
  live.wrote_right=nil
  local key=tostring(S.held_asset or 'none')
  if T.key and (T.key~=key or T.busy()) then T.drop(false) end -- the core is posing this hand: its turn
  local want=0
  if S.held_category=='ranged' and T.skip~=key and not T.busy()
    and not (v103.menu==true or v94.pc_open==true or S.vr_pointer_active==true) then
   want=math.max(0,math.min(1,tonumber(M.poses.inp.right.trig) or 0))
   if want<0.02 then want=0 end
  end
  if want<=0 and not T.base then return end -- trigger not touched: nothing to do
  dt=math.max(0,math.min(0.1,tonumber(dt) or 0))
  if not T.base then
   local hand=nil
   pcall(function() hand=M.hands_lib.getHandComponent(right,'Arms') end)
   if hand==nil or hand.SetBoneRotationByName==nil then pcall(function() hand=V.get_authoritative_right_hand() end) end
   if hand==nil or hand.GetNumBones==nil or hand.SetBoneRotationByName==nil then return end
   local f=T.fingers(hand)
   if not f then T.skip=key;return end
   local q,p=T.read(hand,f.index)
   local n,from=M.poses.lib.hinge(p[1],p[2],p[3]),'the index finger\'s own bend'
   if not n and #f.middle>=3 then
    local _,mp=T.read(hand,f.middle)
    n,from=M.poses.lib.hinge(mp[1],mp[2],mp[3]),'the middle finger\'s bend (the index finger is straight)'
   end
   if not n then
    T.skip=key
    if T.logged<12 then T.logged=T.logged+1;d.log('TRIGGER FINGER | '..(key:match('([^%./]+)$') or key)..' | not moved: the fingers are too straight to tell which way they curl') end
    return
   end
   T.hand,T.base,T.n,T.key=hand,q,n,key
   T.bones={f.index[1].bone,f.index[2].bone,f.index[3].bone}
   T.applied,T.again=0,os.clock()
   if T.logged<12 and T.told~=key then
    T.logged=T.logged+1;T.told=key
    d.log('TRIGGER FINGER | '..(key:match('([^%./]+)$') or key)..' | the index finger follows the trigger | curl direction from '..from)
   end
  elseif wrote then
   -- the game's animation (or its end) has just set the fingers: that is what is pulled from now
   if not valid(T.hand) then T.drop(false);return end
   T.base=T.read(T.hand,M.trigger.fingers(T.hand).index)
   T.applied=0
  end
  local step=dt*M.poses.lib.TRIGGER_SPEED
  if T.t<want then T.t=math.min(want,T.t+step) else T.t=math.max(want,T.t-step) end
  local now=os.clock()
  -- written when the pull changes, after the animation wrote, and four times a second while
  -- it is held (so a grip written over it in between does not leave the finger open)
  if math.abs(T.t-T.applied)>0.004 or wrote or (T.t>0 and now-T.again>=0.25) then
   if not valid(T.hand) then T.drop(false);return end
   local out=M.poses.lib.pull(T.base,T.n,T.t,T.out)
   for j=1,#out do T.hand:SetBoneRotationByName(T.bones[j],flush.rot(out[j]),1) end
   T.applied,T.again=T.t,now
   T.writes=(T.writes or 0)+1
  end
  if want<=0 and T.t<=0 then T.drop(false) end -- back where it was: done until the next pull
 end
 function M.poses.report_line()
  local P=M.poses
  local function s(side) local st=P.sides[side];return st and P.lib.NAMES[st.pose or 0] or 'none' end
  local function t(side,which) local st=P.sides[side];return st and st.picker[which].state or 'unknown' end
  return string.format('HAND POSES | left=%s right=%s | changes=%d | finger_passes=%d | finger_on_trigger signal: left=%s right=%s | thumb signal: left=%s right=%s | hands made for other players=%d (finger_passes=%d)',
   s('left'),s('right'),P.changes,P.writes,t('left','index'),t('right','index'),t('left','thumb'),t('right','thumb'),P.others_made,P.other_writes)
 end
 -- ---- other players. Their bodies have no finger bones, so a copy of the mod's own VR
 -- hand is put on each of their wrists while that hand is empty, seated on their
 -- controller the way mine is on mine, and their own fixed hand is shrunk away.
 function M.poses.other_make(side,mine)
  local c=u.createPoseableMeshFromSkeletalMesh(mine.hand,{useDefaultPose=true,showDebug=false,tag='AbioticVR_OtherHand'})
  if not valid(c) then error('the hand copy could not be made') end
  -- every bone as my own hand had it at rest (parents come before children in the list)
  local names={}
  for _,b in ipairs(mine.snapshot) do
   c:SetBoneTransformByName(b.name,typed(b.pose),1)
   names[b.text]=b.name
  end
  local rel=M.poses.rel[side]
  pcall(function() c:SetAbsolute(true,true,true) end)
  c:SetWorldScale3D(u.vector(rel.s.X,rel.s.Y,rel.s.Z))
  pcall(function() c:SetCastShadow(false) end)
  pcall(function() c.BoundsScale=16.0 end)
  pcall(function() c:SetCollisionEnabled(0,false) end)
  c:SetVisibility(false,false)
  -- V310: where the copy's own wrist is inside it, so it can be set exactly on their arm's wrist
  local wl,bq=nil,nil
  local hand_bone=mine.model and mine.model.hand
  for _,b in ipairs(mine.snapshot) do
   if b.text==hand_bone then
    local t=b.pose.Translation;wl={X=t.X*rel.s.X,Y=t.Y*rel.s.Y,Z=t.Z*rel.s.Z}
    -- V325: and how that bone is turned inside the copy
    pcall(function() local r=b.pose.Rotation;bq={X=r.X,Y=r.Y,Z=r.Z,W=r.W} end)
    break
   end
  end
  return {c=c,names=names,cur={thumb=0,index=0,middle=0,ring=0,pinky=0},out={},shown=false,at=os.clock(),wl=wl,bq=bq}
 end
 function M.poses.other_hide(e)
  local ph=e.ph
  if not ph then return end
  for sign,side in pairs(M.poses.SIGNS) do
   local h=ph.hands[side]
   if h and h.shown then h.shown=false;if valid(h.c) then pcall(function() h.c:SetVisibility(false,false) end) end end
   ph.shown[sign]=false
  end
 end
 function M.poses.other_drop(e)
  local ph=e.ph;e.ph=nil
  if not ph then return end
  for _,h in pairs(ph.hands) do if valid(h.c) then pcall(function() u.detachAndDestroyComponent(h.c,true,true) end) end end
 end
 -- every frame for a player whose arms are shown. pose = their controllers in the world.
 function M.poses.other(e,id,pose,now)
  local P=M.poses
  local peers=shared.afvr_peer_poses
  local peer=peers and peers[id]
  local ph=e.ph
  local fresh=data.hand_poses~=false and peer~=nil and now-(tonumber(peer.at) or -10)<3.5 and not (ph and ph.failed)
  if not ph then
   if not fresh then return end
   ph={hands={},shown={}};e.ph=ph
  end
  for sign,side in pairs(P.SIGNS) do
   local want=fresh and (side=='left' and peer.l or peer.r) or 0
   local part=side=='left' and pose.l or pose.r
   local cq=e.rot[sign]
   local h=ph.hands[side]
   local shown=false
   if want>0 and part and cq then
    local mine=P.sides[side]
    local rel=P.rel[side]
    -- V317 ("host hands look broken for non host ... rotates very weird"): a hand shown on
    -- another player's controller was seated the way MY hand sits on MY controller. That is
    -- only right when both players' hands are calibrated alike on the same kind of controller
    -- (Steam Frame vs Quest, own hand calibration vs the defaults: they are not). Each player
    -- now sends how their own hand sits on their own controller, and that seat is used for
    -- their hand: it then stands exactly as it does on their own screen.
    local seat=peer and peer.seat and peer.seat[side]
    if seat and rel then rel={q=seat.q,p=seat.p,s=rel.s} end
    if not h and rel and mine and mine.model and mine.snapshot and valid(mine.hand) then
     h=P.other_make(side,mine)
     ph.hands[side]=h;P.others_made=P.others_made+1
     d.log('OTHER PLAYER '..tostring(id)..' | '..side..' hand: a hand with fingers is now on their wrist (poses) | made='..P.others_made)
    end
    if h and rel and valid(h.c) then
     local mine_model=mine and mine.model or h.model
     if mine_model then
      h.model=mine_model
      local px,py,pz
      local bseat=peer.bone and peer.bone[side]
      if bseat and h.bq and h.wl and h.bq.W then
       -- V325: the copy's hand bone goes where THEIR hand bone is on THEIR controller
       local tq=arms_lib.multiply(cq,bseat.q)
       local tx,ty,tz=arms_lib.rotate(cq,bseat.p.X,bseat.p.Y,bseat.p.Z)
       h.q=arms_lib.multiply(tq,arms_lib.inverse(h.bq))
       local wx,wy,wz=arms_lib.rotate(h.q,h.wl.X,h.wl.Y,h.wl.Z)
       px,py,pz=part.p.X+tx-wx,part.p.Y+ty-wy,part.p.Z+tz-wz
       if not h.bone_told then
        h.bone_told=true
        d.log('OTHER PLAYER '..tostring(id)..' | '..side..' hand: stands as it does on their own screen (their hand bone on their controller)')
       end
      else
       local x,y,z=arms_lib.rotate(cq,rel.p.X,rel.p.Y,rel.p.Z)
       h.q=arms_lib.multiply(cq,rel.q)
       px,py,pz=part.p.X+x,part.p.Y+y,part.p.Z+z
      end
      h.c:K2_SetWorldLocationAndRotation(u.vector(px,py,pz),flush.rot(h.q),false,V.origin_setters:hit_result(),false)
      local cp=h.cp;if not cp then cp={};h.cp=cp end
      cp.X,cp.Y,cp.Z=px,py,pz
      if not h.shown then h.shown=true;h.force=true;h.c:SetVisibility(true,false) end
      local moving=P.lib.ease(h.cur,want,math.max(0,math.min(0.1,now-h.at)))
      h.at=now
      if moving or h.force then h.force=false;P.write(h.c,mine_model,h.names,h.cur,h.out);P.other_writes=P.other_writes+1 end
      shown=true
     end
    end
   end
   if not shown and h and h.shown then
    h.shown=false;h.at=now
    if valid(h.c) then h.c:SetVisibility(false,false) end
   end
   ph.shown[sign]=shown
  end
 end
 -- V310 ("they are not connected to the body they kinda float around near the wrists"):
 -- after their arms are solved, each shown hand is moved so that its own wrist lies exactly
 -- on the wrist of their arm (until now it sat where MY hand sits on MY controller).
 function M.poses.other_place(e)
  local ph=e.ph
  if not ph or not e.wrist then return end
  for sign,side in pairs(M.poses.SIGNS) do
   local h=ph.hands[side]
   local w=e.wrist[sign]
   -- V314 ("hands are extremely far from the wrist on non host"): the hand is only moved onto
   -- the arm's wrist when the arm gave that wrist THIS frame and it is within 25 cm of where
   -- their controller puts the hand. On the PC that joined, the arm wrist was up to 1.5 m
   -- from the controller for seconds at a time (an arm that was not solved that frame left
   -- an old wrist behind, and the hand stayed pinned there). Otherwise the hand stays where
   -- their controller is.
   local x,y,z,off=0,0,0,nil
   if h and h.shown and h.wl and h.q and h.cp and w and w.X and valid(h.c) then
    x,y,z=arms_lib.rotate(h.q,h.wl.X,h.wl.Y,h.wl.Z)
    off=math.sqrt((h.cp.X+x-w.X)^2+(h.cp.Y+y-w.Y)^2+(h.cp.Z+z-w.Z)^2)
   end
   if off and w.fresh==true and off<=25 then
    h.c:K2_SetWorldLocation(u.vector(w.X-x,w.Y-y,w.Z-z),false,V.origin_setters:hit_result(),false)
    ph.placed=(ph.placed or 0)+1
    ph.off=(ph.off or 0)+off
   elseif off then
    ph.unplaced=(ph.unplaced or 0)+1
    ph.unplaced_why=(w.fresh~=true and 'their arm was not worked out that frame') or string.format('their arm ends %.0f cm from their controller',off)
   elseif h and h.shown then
    ph.unplaced=(ph.unplaced or 0)+1
    ph.unplaced_why=(not h.wl and 'no wrist bone in the hand copy') or (not (w and w.X) and 'their arm gave no wrist this frame') or 'hand copy gone'
   end
  end
 end
 d.callbacks.on_pre_engine_tick(function()
  redirect:frame_begin()
  -- Arms are solved before the game ticks, so the twins refresh this frame.
  if body.on and body.root and arms:active() and not v256.inv then
   local started=os.clock()
   arms:frame(body.root.c,body.facing)
   if V.callback_cost then V.callback_cost:add('body_arms',os.clock()-started) end
  end
 end)

 local elapsed,ui_elapsed,report=0,0,0
 local config=d.config
 -- V93: two pages named for what they hold, each folded into sections that
 -- start closed. Every control and every widget id is the same as before;
 -- neither page has a saveFile (the values live in this module's own JSON).
 -- V100: mark areas of the settings file to start from defaults next time.
 local function start_reset(area)
  local ok,err=pcall(json.dump_file,'abiotic_vr_v80_support_and_pointing.before_reset.json',data,4)
  data._reset=type(data._reset)=='table' and data._reset or {}
  for _,key in ipairs(area.keys) do data._reset[key]=true end
  save()
  pcall(config.setLabel,'afvr_v100_reset_status','"'..area.label..'" will be back to defaults the next time the game starts.')
  d.log('START HERE: reset asked for | area='..area.label..' | copy_saved='..tostring(ok)..(ok and '' or (' | '..tostring(err))))
 end
 local function section(id,label) return {widgetType='tree_node',id=id,label=label,initialOpen=false} end
 local function section_end() return {widgetType='tree_pop'} end
 -- V100: the one page for friends. It switches the same things as the dev
 -- pages (through their own controls) and can put areas back to defaults.
 local function start_toggle(id,label,dev_id,on)
  return {widgetType='checkbox',id=id,label=label,initialValue=on},function(v) pcall(config.setValue,dev_id,v==true) end
 end
 -- V152: the wrist HUD back to the saved working position (every wrist HUD setting
 -- the player had on 2026-11-05, abiotic_vr_v152_wrist_hud_working.json)
 local function v152_wrist_reset()
  local ok,t=pcall(json.load_file,'abiotic_vr_v152_wrist_hud_working.json')
  if not ok or type(t)~='table' then d.log('WRIST HUD RESET: the working position file is missing');return end
  local n=0
  for k,v in pairs(t) do if pcall(config.setValue,k,v) then n=n+1 end end
  d.log('WRIST HUD RESET: '..n..' wrist HUD settings back to the working position')
 end
 local start_rows,start_handlers={},{}
 -- V251: controls that are no longer shown (their saved values stay in the settings file)
 local RETIRED={afvr_v184_pawn_fast=true,afvr_v221_gfx_test=true,afvr_v221_gfx_test_text=true,afvr_v185_markers=true,afvr_v181_selftest=true,
  afvr_v230_flip_x=true,afvr_v230_flip_y=true,afvr_v242_colour_status=true,afvr_v152_wrist_reset=true,
  -- V319: "There is a ton of options for features I always want enabled ... remove options to
  -- turn them off". These are always on now; their switches are gone.
  afvr_v299_solid=true,afvr_v300_solid_push=true,afvr_v308_hand_poses=true,afvr_v295_touch_world=true,afvr_v295_touch_left=true,
  afvr_v199_pointer=true,afvr_v228_menu_lower=true,afvr_v266_vehicle_keep=true,afvr_v260_feel_ticks=true,afvr_v181_share=true,
  afvr_v125_manual_reload=true,afvr_v279_bow_reload=true,afvr_v311_chat_guard=true,afvr_v251_p_reload=true,afvr_v251_p_share=true}
 do -- ... and whatever a settings file says, they are on
  for _,k in ipairs({'solid','solid_push','hand_poses','touch_world','touch_left','menu_pointer','menu_lower','vehicle_keep','feel_ticks',
   'vr_share','manual_reload','bow_reload','chat_guard','input_fix'}) do data[k]=true end
  shared.afvr_solid,shared.afvr_solid_push,shared.afvr_touch_buttons,shared.afvr_touch_left=true,true,true,true
  shared.afvr_menu_pointer,shared.afvr_menu_lower,shared.afvr_vehicle_keep,shared.afvr_vr_share=true,true,true,true
  shared.afvr_manual_reload,shared.afvr_bow_reload=true,true
 end
 local function start_add(row,handler)
  if row.id and RETIRED[row.id] then return end
  start_rows[#start_rows+1]=row;if handler then start_handlers[row.id]=handler end
 end
 -- V251: a box on the Performance page that switches an existing setting (both boxes stay in step)
 local perf_pairs={}
 local function perf_mirror(id,label,target,on)
  perf_pairs[#perf_pairs+1]={id=id,target=target}
  start_add({widgetType='checkbox',id=id,label=label,initialValue=on==true},function(v) pcall(config.setValue,target,v==true) end)
 end
 -- V178: ONE button that puts everything back to the working setup (first on the page).
 -- Press twice (within 6 s) so it can't happen by accident. Now: wrist HUD and every
 -- saved setting; at the next start: the mod's own areas (HUD place, hotbar wheel,
 -- body, menus, magazine fit...) and the weapon fits. Copies are saved first.
 local everything={armed_at=-100}
 local function reset_everything()
  local t=os.clock()
  if t-everything.armed_at>6 then
   everything.armed_at=t
   pcall(config.setLabel,'afvr_v178_reset_status','Press it AGAIN to reset everything (within 6 seconds).')
   return
  end
  everything.armed_at=-100
  pcall(json.dump_file,'abiotic_vr_v80_support_and_pointing.before_reset_everything.json',data,4)
  -- 1. the wrist HUD (now)
  pcall(v152_wrist_reset)
  -- 2. every saved setting of the mod's pages (now)
  local n=0
  local ok,t2=pcall(json.load_file,'abiotic_vr_v152_settings_working.json')
  -- V204: never the weapon editor's own boxes. They belong to whichever weapon is
  -- in your hand: setting them stamped an old fit onto that weapon (and its
  -- whole type) - "some weapons went to older defaults".
  local function per_weapon(k) k=tostring(k);return k:find('^afjb_v23_1_weapon_')~=nil or k=='afjb_v382962_weapon_category' end
  if ok and type(t2)=='table' then for k,v in pairs(t2) do if not per_weapon(k) and pcall(config.setValue,k,v) then n=n+1 end end end
  -- 3. the mod's own areas (next start)
  local okw,w=pcall(json.load_file,'abiotic_vr_v152_runtime_working.json')
  data._reset={}
  if okw and type(w)=='table' then for k in pairs(w) do if k~='_reset' then data._reset[k]=true end end
  else for _,key in ipairs(M.RESETS[#M.RESETS].keys) do data._reset[key]=true end end
  save()
  -- 4. the weapon fits (next start, before they are read)
  pcall(json.dump_file,'abiotic_vr_v178_reset_everything_pending.json',{pending=true,asked=os.date and os.date('%Y-%m-%d %H:%M') or ''},4)
  pcall(config.setLabel,'afvr_v178_reset_status','Done. Wrist HUD and settings are back now. Restart the game to finish (HUD, hotbar wheel, body and weapon fits).')
  d.log('RESET EVERYTHING: wrist HUD + '..n..' settings now; mod areas and weapon fits at the next start')
 end
 -- V345: is the required UE4SS companion there? Written by the touch script (..._v156_recoil_touch.lua)
 -- as soon as it knows; a missing or old one used to be a line in log.txt only.
 start_add({widgetType='text',id='afvr_v345_companion',label=tostring(shared.afvr_companion_text or 'UE4SS companion: not checked yet (it is checked once you are in the game)')})
 -- V296: FIRST-TIME SETUP - four questions, first thing on the page (libs/abiotic_setup.lua).
 -- Each answer presses a control that already exists further down; nothing new is switched.
 do
  local okS,setup_lib=pcall(require,'libs/abiotic_setup')
  if okS and type(setup_lib)=='table' then
   data.setup=setup_lib.state(data.setup)
   local function show()
    local text,la,lb=setup_lib.view(data.setup)
    pcall(config.setLabel,'afvr_v296_setup_text',text)
    pcall(config.setLabel,'afvr_v296_setup_a',la or setup_lib.AGAIN)
    pcall(config.setLabel,'afvr_v296_setup_b',lb or ' ')
   end
   local function press(which)
    if data.setup.done then
     if which=='a' then data.setup=setup_lib.restart();save();show();d.log('SETUP: started again') end
     return
    end
    local key=setup_lib.STEPS[data.setup.step].key
    local st,sets,acts=setup_lib.answer(data.setup,which)
    data.setup=st
    for _,pair in ipairs(sets) do pcall(config.setValue,pair[1],pair[2]) end
    for _,act in ipairs(acts) do
     if act=='recentre' then pcall(vr.recenter_view)
     elseif act=='standing' then pcall(function() posture:set_standing() end) end
    end
    save();show()
    d.log('SETUP: '..tostring(key)..' = '..which..(st.done and ' | setup finished' or ''))
   end
   local text,la,lb=setup_lib.view(data.setup)
   start_add({widgetType='text',id='afvr_v296_setup_head',label='=== FIRST-TIME SETUP ==='})
   start_add({widgetType='text',id='afvr_v296_setup_text',label=text})
   start_add({widgetType='button',id='afvr_v296_setup_a',label=la or setup_lib.AGAIN,size={520,40}},function() press('a') end)
   start_add({widgetType='button',id='afvr_v296_setup_b',label=lb or ' ',size={520,40}},function() press('b') end)
   start_add({widgetType='text',label=' '})
   if not data.setup.done then d.log('SETUP: first-time setup is waiting at step '..data.setup.step..' (UEVR menu > Start Here)') end
  else d.log('SETUP: not loaded: '..tostring(setup_lib)) end
 end
 start_add({widgetType='button',id='afvr_v178_reset_everything',label='Reset everything to the working setup',size={440,36}},reset_everything)
 start_add({widgetType='text',id='afvr_v178_reset_status',label='If anything feels wrong, press this twice, then restart the game.'})
 -- V111: the page for everyone. The few things every player needs are at the
 -- top; the rest is in closed sections.
 start_add({widgetType='text',label='The basics are on this page. Other tabs: Performance | HUD & Menus | Hands & Weapons | Body, Arms & Suits | Multiplayer | Advanced (fine tuning; not needed to play).'})

 start_add({widgetType='button',id='afvr_v100_recenter',label='Face forward (recentre the view)'},function() pcall(vr.recenter_view) end)
 start_add({widgetType='checkbox',id='afvr_v100_snap',label='Turn in steps (snap turn) instead of smoothly',initialValue=tostring(mod_value('VR_SnapTurn'))=='true'},
  function(v) pcall(vr.set_mod_value,'VR_SnapTurn',v==true and 'true' or 'false') end)
 start_add({widgetType='checkbox',id='afvr_v107_seated',label='I am playing seated (the view stays as standing; crouch-by-crouching is off)',initialValue=data.posture.seated==true},function(v) data.posture.seated=v==true;save() end)
 start_add({widgetType='button',id='afvr_v107_standing',label='Set my standing height (stand up straight, then press)'},function() posture:set_standing() end)
 -- V297: one size choice for everything you hold (asked: "a bigger held items option ...
 -- 1.25x / 1.5x / 2x size for all items and weapons. Default should be 1 as normal").
 -- The core multiplies each item's own size by shared.afvr_item_size.
 do
  local SIZES={1.0,1.25,1.5,2.0}
  local pick=math.max(1,math.min(#SIZES,math.floor(tonumber(data.item_size) or 1)))
  shared.afvr_item_size=SIZES[pick]
  start_add({widgetType='combo',id='afvr_v297_item_size',label='Size of everything you hold (weapons and items)',selections={'Normal (1x)','1.25x','1.5x','2x'},initialValue=pick,width=220},function(v)
   local i=math.max(1,math.min(#SIZES,math.floor(tonumber(v) or 1)))
   if data.item_size==i and shared.afvr_item_size==SIZES[i] then return end
   data.item_size=i;shared.afvr_item_size=SIZES[i];save()
   if type(shared.afvrReapplyHeld)=='function' then pcall(shared.afvrReapplyHeld) end
   d.log('ITEM SIZE: everything you hold is drawn at '..tostring(SIZES[i])..'x')
  end)
 end
 -- V199: controllers and how menus are used (Valve Index players asked for a way
 -- to use menus without the laser pointer)
 shared.afvr_menu_pointer=data.menu_pointer~=false
 shared.afvr_index_buttons=data.index_buttons~=false
 -- V221: graphics for VR, sent as console commands (libs/abiotic_graphics.lua).
 -- Nothing is read back: on this engine UEVR's console-variable reads are
 -- garbage (that is why V205's presets did nothing).
 -- V222: "Max FPS" is the default (asked for after the V221 test: 45-53 fps -> 63-76).
 -- Once per install, a setup still on "the game's own" is moved to it.
 if data.gfx_default_v222~=true then
  data.gfx_default_v222=true
  if (tonumber(data.graphics) or 1)==1 then data.graphics=3 end
  save()
 end
 -- V264: "Faster" was put in between Balanced and Max FPS; whoever had Max FPS keeps it.
 if data.gfx_v264~=true then
  data.gfx_v264=true
  if (tonumber(data.graphics) or 1)>=3 then data.graphics=4 end
  save()
 end
 data.graphics=math.max(1,math.min(M.gfx_lib.CHOICES,math.floor(tonumber(data.graphics) or 1)))
 M.gfx={st=M.gfx_lib.new(),next=os.clock()+6,logs=0}
 data.render_percent=math.max(M.gfx_lib.PERCENT_MIN,math.min(M.gfx_lib.PERCENT_MAX,tonumber(data.render_percent) or 100))
 -- V265: livelier colours (libs/abiotic_colour.lua), looked after from M.gfx.frame
 data.colour=M.colour_lib.settings(data.colour)
 M.colour=M.colour_lib.new()
 M.colour_deps={u=u,valid=valid,log=d.log}
 -- V345: comfort (libs/abiotic_comfort.lua): snap angle, movement direction, vignette
 data.comfort=M.comfort_lib.settings(data.comfort)
 M.comfort={st=M.comfort_lib.new(),at=os.clock(),snap_at=0,snap=false}
 shared.afvr_hand_throw=data.hand_throw==true
 do
  -- a snap angle that is clearly a mistake (the mod's old config.txt had 1 degree) is put right once
  local fix=M.comfort_lib.angle_fix(mod_value('VR_SnapturnTurnAngle'))
  if data.comfort.snap_angle then fix=data.comfort.snap_angle end
  if fix and tostring(fix)~=tostring(mod_value('VR_SnapturnTurnAngle')) then
   local was=mod_value('VR_SnapturnTurnAngle')
   pcall(vr.set_mod_value,'VR_SnapturnTurnAngle',tostring(fix))
   d.log('COMFORT: snap turn angle set to '..tostring(fix)..' degrees (it was '..tostring(was)..')')
  end
  if data.comfort.move then pcall(vr.set_mod_value,'VR_MovementOrientation',tostring(M.comfort_lib.move_value(data.comfort.move))) end
 end
 function M.comfort.frame()
  local now=os.clock()
  local dt=now-M.comfort.at;M.comfort.at=now
  if data.comfort.vignette~=true and M.comfort.st.level==0 and M.comfort.st.written==nil then return end
  if now>=M.comfort.snap_at then M.comfort.snap_at=now+1.0;M.comfort.snap=tostring(mod_value('VR_SnapTurn'))=='true' end
  local input=M.comfort.st.input
  input.snap=M.comfort.snap
  input.paused=shared.afvr_menu_open==true
  M.comfort_lib.frame(M.comfort.st,data.comfort,M.colour_deps,now,dt)
 end
 function M.gfx.send(cmd)
  local ok,err=pcall(function() uevr.api:execute_command(cmd) end)
  if not ok and not M.gfx.send_error then M.gfx.send_error=tostring(err);d.log('GRAPHICS: commands cannot be sent: '..tostring(err)) end
  return ok
 end
 function M.gfx.apply(why)
  local choice=tonumber(data.graphics) or 1
  shared.afvr_graphics_choice=choice
  local good,bad=M.gfx_lib.apply(M.gfx.st,choice,data.render_percent,M.gfx.send)
  -- V280: crispness (its own choice; cheap switches, see libs/abiotic_graphics.lua)
  do
   local level=M.gfx_lib.sharp_level(data.sharp)
   local sg,sb=0,0
   for _,cmd in ipairs(M.gfx_lib.sharp_commands(M.gfx.st,level)) do if M.gfx.send(cmd) then sg=sg+1 else sb=sb+1 end end
   if sg+sb>0 and (M.gfx.sharp_logs or 0)<8 then M.gfx.sharp_logs=(M.gfx.sharp_logs or 0)+1;d.log(string.format('GRAPHICS crispness %d (%s) | sent=%d | failed=%d',level,why,sg,sb)) end
  end
  local text
  if good+bad==0 then text="Using the game's own graphics settings."
  elseif bad>0 then text=string.format('%d of %d commands could not be sent - see the log.',bad,good+bad)
  else text=string.format('Sent %d commands. If the picture did not change, press the test button below.',good) end
  pcall(config.setLabel,'afvr_v205_gfx_status',text)
  if good+bad>0 and M.gfx.logs<12 then M.gfx.logs=M.gfx.logs+1;d.log(string.format('GRAPHICS choice %d, render size %d pct (%s) | sent=%d | failed=%d | as console commands, nothing read back',choice,data.render_percent,why,good,bad)) end
 end
 function M.gfx.frame()
  local now=os.clock()
  pcall(M.colour_lib.frame,M.colour,data.colour,M.colour_deps,now) -- V265
  -- the test: blurry for 4 s, then back
  if M.gfx.test_until and now>=M.gfx.test_until then
   M.gfx.test_until=nil
   M.gfx.send('r.ScreenPercentage '..tostring(data.render_percent))
   pcall(config.setLabel,'afvr_v221_gfx_test_text','Test over. Did the picture go blurry for a few seconds? Yes = the graphics choices work. No = tell Claude.')
  end
  if now<M.gfx.next then return end
  -- sent again every 2 minutes and after a level load (the game re-applies its own settings then)
  M.gfx.next=now+120
  if M.gfx.st.applied==nil or (tonumber(data.graphics) or 1)~=1 or data.render_percent<100 or M.gfx_lib.sharp_level(data.sharp)~=1 then M.gfx.apply(M.gfx.st.applied==nil and 'start' or 'sent again') end
 end
 -- V251: the Performance tab. Everything here is shown on its own tab (libs/abiotic_page_plan.lua).
 data.perf=type(data.perf)=='table' and data.perf or {}
 if data.perf.v251~=true then
  data.perf.v251=true
  data.perf.level=(data.pawn_fast==false) and 1 or 2   -- whoever switched the lighter checks off keeps the thorough ones
  data.perf.origin_light=true;data.perf.status_lines=true;data.perf.hud_slow=false
  save()
 end
 local function perf_push()
  shared.afvr_pawn_fast=true
  shared.afvr_pawn_level=math.max(1,math.min(3,math.floor(tonumber(data.perf.level) or 2)))
  shared.afvr_origin_light=data.perf.origin_light~=false
  shared.afvr_status_lines=data.perf.status_lines~=false
  shared.afvr_hud_interval=data.perf.hud_slow==true and 1.0 or 0.5
 end
 -- V259 (once): background checks back to Light (the saved choice was Thorough: nine 3-6 ms
 -- stalls a second in the 2026-11-22 log); the shield is not raised by the left hand's place
 -- while it is not shown on the arm (it held LEFT trigger for you, which with a throwable
 -- weapon is "hold to throw"): LEFT trigger is yours for blocking and throwing.
 if data.perf.v259~=true then
  data.perf.v259=true
  if (tonumber(data.perf.level) or 2)<2 then data.perf.level=2 end
  if data.shield.left_hand==false then data.shield.block=false end
  save()
 end
 perf_push()
 d.log('V251 PERFORMANCE | background checks='..({'thorough','light','lightest'})[shared.afvr_pawn_level]..' | hidden gun follow='..(shared.afvr_origin_light and 'light between shots' or 'full every frame')
  ..' | HUD upkeep every '..tostring(shared.afvr_hud_interval)..' s | status lines='..tostring(shared.afvr_status_lines)..' | monitor=off until switched on (Performance tab)')
 M.PERF_ROWS=17
 start_add({widgetType='tree_node',id='afvr_v205_sec_perf',label='FRAME RATE: THE BIG SWITCHES',initialOpen=true})
 start_add({widgetType='text',label="Most of a frame is the game and your graphics card, not this mod. Start with the game's own graphics settings, then these."})
 start_add({widgetType='combo',id='afvr_v205_graphics',label='Graphics for VR',selections=M.gfx_lib.LABELS,initialValue=tonumber(data.graphics) or 1,width=420},function(v) data.graphics=math.max(1,math.min(M.gfx_lib.CHOICES,math.floor(tonumber(v) or 1)));save();M.gfx.apply('chosen') end)
 start_add({widgetType='text',label='From slowest to fastest. "Faster" keeps the bounce lighting that Max FPS switches off, at its cheapest setting.'})
 -- V280
 start_add({widgetType='combo',id='afvr_v280_sharp',label='Crisp picture (world, wrist panels, everything drawn in the world)',selections=M.gfx_lib.SHARP_LABELS,initialValue=M.gfx_lib.sharp_level(data.sharp),width=420},function(v) data.sharp=M.gfx_lib.sharp_level(v);save();M.gfx.apply('crispness') end)
 start_add({widgetType='slider_int',id='afvr_v221_render_percent',label='Render size % (lower = faster and softer; 100 = full)',range={M.gfx_lib.PERCENT_MIN,M.gfx_lib.PERCENT_MAX},initialValue=data.render_percent},function(v)
  data.render_percent=math.max(M.gfx_lib.PERCENT_MIN,math.min(M.gfx_lib.PERCENT_MAX,math.floor((tonumber(v) or 100)+0.5)));save();M.gfx.apply('render size')
 end)
 start_add({widgetType='text',id='afvr_v205_gfx_status',label="Changes at once, for this session only. The game's saved video settings are not touched. Restart the game to undo everything exactly."})
 start_add({widgetType='button',id='afvr_v221_gfx_test',label='Test: make the picture blurry for 4 seconds'},function()
  M.gfx.st.percent_touched=true
  if M.gfx.send('r.ScreenPercentage 50') then M.gfx.test_until=os.clock()+4;pcall(config.setLabel,'afvr_v221_gfx_test_text','Testing: the picture should be blurry now...')
  else pcall(config.setLabel,'afvr_v221_gfx_test_text','The command could not be sent - see the log.') end
  d.log('GRAPHICS test: r.ScreenPercentage 50 for 4 s')
 end)
 start_add({widgetType='text',id='afvr_v221_gfx_test_text',label='If the picture does not go blurry, graphics commands are not reaching the game.'})
 -- V265: livelier colours
 start_add({widgetType='text',label='--- PICTURE COLOURS (costs nothing; boosts the game\'s own look instead of replacing it) ---'})
 start_add({widgetType='checkbox',id='afvr_v265_colour_on',label='Livelier colours (off = exactly the game\'s own colours)',initialValue=data.colour.on~=false},function(v)
  data.colour.on=v==true;data.colour=M.colour_lib.settings(data.colour);save();M.colour.next=0
 end)
 start_add({widgetType='slider_float',id='afvr_v265_colour_sat',label='Colour strength (1 = the game\'s own, 1.2 = default)',range=M.colour_lib.LIMITS.saturation,initialValue=data.colour.saturation},function(v)
  data.colour.saturation=tonumber(v);data.colour=M.colour_lib.settings(data.colour);save();M.colour.next=0
 end)
 start_add({widgetType='slider_float',id='afvr_v265_colour_con',label='Contrast (1 = the game\'s own, 1.08 = default; higher = deeper darks, brighter brights)',range=M.colour_lib.LIMITS.contrast,initialValue=data.colour.contrast},function(v)
  data.colour.contrast=tonumber(v);data.colour=M.colour_lib.settings(data.colour);save();M.colour.next=0
 end)
 start_add({widgetType='button',id='afvr_v265_colour_reset',label='Colours back to the defaults (1.2 / 1.08)'},function()
  data.colour=M.colour_lib.settings({on=true});save();M.colour.next=0
  pcall(config.setValue,'afvr_v265_colour_on',true);pcall(config.setValue,'afvr_v265_colour_sat',data.colour.saturation);pcall(config.setValue,'afvr_v265_colour_con',data.colour.contrast)
 end)
 start_add({widgetType='combo',id='afvr_v251_level',label='Background checks (hands, watch, the item you hold)',width=520,
  selections={'Thorough: all of it re-done 10 times a second (as before V251)','Light (recommended): a change is still seen at once; upkeep 3 times a second','Lightest: upkeep twice a second'},
  initialValue=math.max(1,math.min(3,math.floor(tonumber(data.perf.level) or 2)))},function(v) data.perf.level=math.max(1,math.min(3,math.floor(tonumber(v) or 2)));save();perf_push() end)
 start_add({widgetType='text',label='Your hands and weapon are moved by UEVR every frame at every level; only the mod\'s re-checking is spaced out. If something you hold ever looks wrong for a moment, choose Thorough.'})
 start_add(section_end())
 start_add(section('afvr_v251_sec_features','FEATURES YOU CAN SWITCH OFF TO SAVE FRAME TIME'))
 start_add({widgetType='text',label="Each box really stops that feature's work (it does not just hide it), and takes effect at once. Turn the monitor below on to see what each costs on your PC."})
 start_add({widgetType='text',label='--- Physical interactions ---'})
 start_add({widgetType='checkbox',id='afvr_v299_solid',label='Solid world: your hands and the weapon you hold stop at walls, doors and furniture, and you feel the touch (people and creatures never stop them)',initialValue=data.solid~=false},function(v) data.solid=v==true;shared.afvr_solid=data.solid;save() end)
 start_add({widgetType='checkbox',id='afvr_v300_solid_push',label='Solid world: loose objects are pushed by your hands and weapon (only when you host or play alone)',initialValue=data.solid_push~=false},function(v) data.solid_push=v==true;shared.afvr_solid_push=data.solid_push;save() end)
 start_add({widgetType='checkbox',id='afvr_v308_hand_poses',label='Hand poses on empty hands: open, relaxed, point, thumbs up, fist - from how you hold the controller; other players see them',initialValue=data.hand_poses~=false},function(v) data.hand_poses=v==true;save() end)
 start_add({widgetType='checkbox',id='afvr_v295_touch_world',label='Use things by touching them with an index finger (buttons, levers, doors, containers, pickups)',initialValue=data.touch_world~=false},function(v) data.touch_world=v==true;shared.afvr_touch_buttons=v==true;save() end)
 start_add({widgetType='checkbox',id='afvr_v295_touch_left',label='... with the LEFT hand too',initialValue=data.touch_left~=false},function(v) data.touch_left=v==true;shared.afvr_touch_left=v==true;save() end)
 perf_mirror('afvr_v251_p_wall','Melee weapons stop at walls, and a fast touch is a hit','afvr_v101_wall',data.weapon.melee_wall~=false)
 perf_mirror('afvr_v251_p_shield','Shield: block by holding it up','afvr_v120_shield',data.shield.block~=false)
 perf_mirror('afvr_v251_p_shield_shape','Shield: blocks only where it really covers you (shape check; off = left hand in front)','afvr_v203_shield_physical',data.shield.physical~=false)
 perf_mirror('afvr_v251_p_reload','Manual reload (magazine in your hand)','afvr_v125_manual_reload',data.manual_reload~=false)
 if M.KEYBOARD then perf_mirror('afvr_v251_p_kb','Keyboard comes up by itself when you can type','afvr_v102_kb',data.keyboard.enabled~=false) end
 start_add({widgetType='text',label='--- Hands, body and weapons ---'})
 perf_mirror('afvr_v251_p_live','Hands play the game\'s animations (reload, use, punch)','afvr_v119_live_hands',data.live_hands.enabled~=false)
 perf_mirror('afvr_v251_p_body','Show my body, arms and suit','afvr_v100_body',data.body.enabled==true)
 if M.SCOPES then
  start_add({widgetType='checkbox',id='afvr_v260_scope_small',label='Scope picture a little softer and cheaper to draw (768 instead of 1024)',initialValue=data.scope.small_picture==true},function(v)
   data.scope.small_picture=v==true;save();v98.remake=true
  end)
 end
 if M.SCOPES then perf_mirror('afvr_v251_p_scope','Working scopes (a second camera draws the scope picture while you look through one)','afvr_v100_scopes',data.scope.enabled~=false) end
 perf_mirror('afvr_v251_p_beam','Laser weapons: the beam is drawn from the barrel (off = the game\'s own beam)','afvr_v97_laser_beam',data.weapon.laser_beam~=false)
 start_add({widgetType='checkbox',id='afvr_v251_origin_light',label='Hidden game gun follows the VR gun the light way between shots (recommended; around a shot it is always exact)',initialValue=data.perf.origin_light~=false},function(v) data.perf.origin_light=v==true;save();perf_push() end)
 start_add({widgetType='text',label='--- HUD ---'})
 perf_mirror('afvr_v251_p_hud','HUD sits ahead of your chest (off = stuck to your face)','afvr_v107_hud',data.hud_body.enabled~=false)
 perf_mirror('afvr_v251_p_health','Health bar on your LEFT wrist','afvr_v148_wrist_health',(data.wrist_health or {}).on~=false)
 start_add({widgetType='checkbox',id='afvr_v251_hud_slow',label='HUD upkeep once a second instead of twice (a hidden or wrist HUD part reacts a little later)',initialValue=data.perf.hud_slow==true},function(v) data.perf.hud_slow=v==true;save();perf_push() end)
 start_add({widgetType='text',label='--- Multiplayer and the log ---'})
 perf_mirror('afvr_v251_p_share','Share my head and hands with players who have this mod, and show theirs','afvr_v181_share',data.vr_share~=false)
 perf_mirror('afvr_v251_p_other_arms','Other VR players: show their real arms and hands','afvr_v185_other_arms',data.other_arms.on~=false)
 start_add({widgetType='checkbox',id='afvr_v251_status_lines',label='Long status line in the log every 30 seconds (useful when reporting a problem)',initialValue=data.perf.status_lines~=false},function(v) data.perf.status_lines=v==true;save();perf_push() end)
 start_add(section_end())
 start_add(section('afvr_v251_sec_monitor','PERFORMANCE MONITOR (what the mod costs, part by part)'))
 start_add({widgetType='checkbox',id='afvr_v251_monitor',label='Measure now (starts off every time the game starts; costs almost nothing while off)',initialValue=false},function(v)
  M.perf:set(v==true)
  for i=1,M.PERF_ROWS do pcall(config.setLabel,'afvr_v251_mon_'..i,i==1 and (v==true and 'Measuring... a first reading comes in 2 seconds' or 'Off') or '') end
  d.log('PERFORMANCE MONITOR: '..(v==true and 'on (a reading every 2 s in the menu, a PERF line every 30 s in the log)' or 'off'))
 end)
 start_add({widgetType='text',label="It times the mod's own scripts only. The game's own work, the graphics card and UEVR are NOT in the mod's figure: they are the \"everything else\" line."})
 start_add({widgetType='text',label='Read it while playing normally, then switch a feature off above and watch its line. The clock ticks in 1 ms steps: averages are good, a single "longest" is rough.'})
 for i=1,M.PERF_ROWS do start_add({widgetType='text',id='afvr_v251_mon_'..i,label=i==1 and 'Off' or ''}) end
 start_add(section_end())
 start_add(section('afvr_v199_sec_controls','CONTROLLERS AND MENUS'))
 start_add({widgetType='checkbox',id='afvr_v199_pointer',label='Menus: point and click with the RIGHT controller (off = use the sticks and buttons in menus, like a gamepad in flat screen)',initialValue=data.menu_pointer~=false},function(v) data.menu_pointer=v==true;shared.afvr_menu_pointer=data.menu_pointer;save() end)
 start_add({widgetType='checkbox',id='afvr_v199_index',label='Valve Index: trackpad buttons (press the LEFT trackpad hard = pause menu, touch its bottom = back)',initialValue=data.index_buttons~=false},function(v) data.index_buttons=v==true;shared.afvr_index_buttons=data.index_buttons;save() end)
 -- V221: the menu cursor can follow where you look (see libs/abiotic_pointer_source.lua)
 data.pointer_source=math.max(1,math.min(3,math.floor(tonumber(data.pointer_source) or 1)))
 shared.afvr_pointer_source=data.pointer_source
 start_add({widgetType='combo',id='afvr_v221_pointer_source',label='Menu cursor follows',selections={'Automatic: the RIGHT controller, or where I look when that fails','The RIGHT controller only','Where I look (the trigger clicks)'},initialValue=data.pointer_source,width=420},function(v) data.pointer_source=math.max(1,math.min(3,math.floor(tonumber(v) or 1)));shared.afvr_pointer_source=data.pointer_source;save() end)
 start_add({widgetType='text',id='afvr_v199_ctrl_status',label=tostring(shared.afvr_controllers_text or 'Controllers found: not known yet')})
 start_add(section_end())
 -- V228: every in-game menu on a tablet at the LEFT hand (libs/abiotic_tablet.lua)
 do
  local T=data.tablet
  local L=M.tablet_lib.LIMITS
  local function tablet_set(key,v) data.tablet[key]=v;local clean=M.tablet_lib.settings(data.tablet);for k,val in pairs(clean) do data.tablet[k]=val end;save() end
  if data.menu_lower==nil then data.menu_lower=true end
  shared.afvr_menu_lower=data.menu_lower~=false
  start_add({widgetType='tree_node',id='afvr_v228_sec_tablet',label='MENUS ON A TABLET AT YOUR LEFT HAND',initialOpen=true})
  start_add({widgetType='checkbox',id='afvr_v228_tablet_on',label='The inventory opens on a tablet at your LEFT hand. Off = the big floating menu',initialValue=T.on},function(v) tablet_set('on',v==true) end)
  start_add({widgetType='checkbox',id='afvr_v230_arrive',label='Tablet rises out of your hand with a buzz, and drops back when the menu closes',initialValue=T.arrive~=false},function(v) tablet_set('arrive',v==true) end)
  -- V242: two groups, each saying what it is for (the upright numbers do nothing on the tilting tablet and the other way round)
  -- V278
  start_add({widgetType='text',label='--- THE INVENTORY TABLET ---'})
  start_add({widgetType='checkbox',id='afvr_v278_true_picture',label='True picture: the game\'s own menu picture, leaning like a tablet - exact colours, sharpest text, no cost. LEFT trigger carries it, both triggers resize it. (Off = the old tablet drawn in the world, below)',initialValue=T.true_picture~=false},function(v) tablet_set('true_picture',v==true) end)
  start_add({widgetType='checkbox',id='afvr_v278_lean_flip',label='True picture leans the WRONG way (tips up over your head)? Tick this',initialValue=T.lean_flip==true},function(v) tablet_set('lean_flip',v==true) end)
  start_add({widgetType='checkbox',id='afvr_v278_ride',label='True picture is HELD in your LEFT hand when it opens (LEFT trigger = set it down in the room; squeeze LEFT trigger again = carry it; BOTH triggers = resize). Off = it stays in the room where it opened',initialValue=T.ride~=false},function(v) tablet_set('ride',v==true) end)
  start_add({widgetType='text',label='Size, lean, gap and left / right below are used by both. "See-through" off = a dark tablet body behind the picture.'})
  start_add({widgetType='text',label='--- TILTING TABLET (drawn in the world; used when "True picture" is off) ---'})
  start_add({widgetType='checkbox',id='afvr_v230_tilt',label='Tablet turns with your wrist (off = the inventory on the upright tablet below)',initialValue=T.tilt==true},function(v) tablet_set('tilt',v==true) end)
  start_add({widgetType='checkbox',id='afvr_v262_tablet_others',label='Other menus on the upright tablet too (off = only the inventory is on a tablet; other menus are the big floating menu)',initialValue=T.others==true},function(v) tablet_set('others',v==true) end)
  start_add({widgetType='checkbox',id='afvr_v242_see_through',label='See-through screen, like the floating menus (off = solid dark screen)',initialValue=T.see_through~=false},function(v) tablet_set('see_through',v==true) end)
  start_add({widgetType='checkbox',id='afvr_v265_tablet_sharp',label='Sharp tablet screen (never fuzzy when you move; half see-through parts can look a bit off in colour)',initialValue=T.sharp~=false},function(v) tablet_set('sharp',v==true) end)
  start_add({widgetType='slider_float',id='afvr_v253_glass_dark',label='Glass darkness behind the menu (0 = clear, 1 = black; higher = deeper blacks, less washed out)',range=L.glass_dark,initialValue=T.glass_dark},function(v) tablet_set('glass_dark',tonumber(v)) end)
  start_add({widgetType='checkbox',id='afvr_v276_tablet_native',label='Native colours: exactly the flat game\'s menu colours (the brightness and contrast sliders below do nothing while ticked)',initialValue=T.native~=false},function(v) tablet_set('native',v==true);pcall(function() v103.lin.gamma_set=nil end) end)
  start_add({widgetType='slider_float',id='afvr_v230_tilt_bright',label='Screen brightness',range=L.bright,initialValue=T.bright},function(v) tablet_set('bright',tonumber(v)) end)
  start_add({widgetType='slider_float',id='afvr_v242_contrast',label='Screen contrast (2.2 = same as the flat game; higher = darker and deeper)',range=L.contrast,initialValue=T.contrast},function(v) tablet_set('contrast',tonumber(v)) end)
  start_add({widgetType='text',id='afvr_v242_colour_status',label='Tilting tablet colours: '..tostring(v103.lin and v103.lin.text or 'checked shortly after you load in (tilting tablet on)')})
  start_add({widgetType='checkbox',id='afvr_v252_tablet_grab',label='Hold LEFT trigger to move the tablet; let go to leave it in the room (it comes back to your hand next time)',initialValue=T.grab~=false},function(v) tablet_set('grab',v==true) end)
  start_add({widgetType='checkbox',id='afvr_v266_tablet_stretch',label='Resize: hold BOTH triggers with your hands on two sides of it and pull apart (bigger) or together (smaller)',initialValue=T.stretch~=false},function(v) tablet_set('stretch',v==true) end)
  start_add({widgetType='slider_float',id='afvr_v230_tilt_width',label='Size (cm wide)',range=L.tilt_width_cm,initialValue=T.tilt_width_cm},function(v) tablet_set('tilt_width_cm',tonumber(v)) end)
  start_add({widgetType='slider_float',id='afvr_v230_tilt_lean',label='Lean up toward your face (degrees)',range=L.tilt_lean_deg,initialValue=T.tilt_lean_deg},function(v) tablet_set('tilt_lean_deg',tonumber(v)) end)
  start_add({widgetType='slider_float',id='afvr_v230_tilt_lift',label='Gap above the hand (cm)',range=L.tilt_lift_cm,initialValue=T.tilt_lift_cm},function(v) tablet_set('tilt_lift_cm',tonumber(v)) end)
  start_add({widgetType='slider_float',id='afvr_v230_tilt_side',label='Left / right of the hand (cm)',range=L.tilt_side_cm,initialValue=T.tilt_side_cm},function(v) tablet_set('tilt_side_cm',tonumber(v)) end)
  start_add({widgetType='checkbox',id='afvr_v230_flip_x',label='Picture is mirrored - flip it',initialValue=T.flip_x==true},function(v) tablet_set('flip_x',v==true) end)
  start_add({widgetType='checkbox',id='afvr_v230_flip_y',label='Picture is upside down - flip it',initialValue=T.flip_y==true},function(v) tablet_set('flip_y',v==true) end)
  start_add({widgetType='text',label='--- UPRIGHT TABLET: pause menu, and every menu while the tilting tablet is off ---'})
  start_add({widgetType='slider_float',id='afvr_v228_tablet_width',label='Size (cm wide)',range=L.width_cm,initialValue=T.width_cm},function(v) tablet_set('width_cm',tonumber(v)) end)
  start_add({widgetType='slider_float',id='afvr_v228_tablet_lift',label='Gap above the hand (cm)',range=L.lift_cm,initialValue=T.lift_cm},function(v) tablet_set('lift_cm',tonumber(v)) end)
  start_add({widgetType='slider_float',id='afvr_v228_tablet_forward',label='Beyond the hand, away from you (cm)',range=L.forward_cm,initialValue=T.forward_cm},function(v) tablet_set('forward_cm',tonumber(v)) end)
  start_add({widgetType='slider_float',id='afvr_v228_tablet_side',label='Left / right of the hand (cm)',range=L.side_cm,initialValue=T.side_cm},function(v) tablet_set('side_cm',tonumber(v)) end)
  start_add({widgetType='checkbox',id='afvr_v228_tablet_frame',label='Dark slab behind the picture (also behind the solid tilting screen)',initialValue=T.frame~=false},function(v) tablet_set('frame',v==true) end)
  start_add({widgetType='text',label='---'})
  start_add({widgetType='checkbox',id='afvr_v228_menu_lower',label='In menus, put what your RIGHT hand holds out of sight so the hand is free to point',initialValue=data.menu_lower~=false},function(v) data.menu_lower=v==true;shared.afvr_menu_lower=data.menu_lower;save() end)
  start_add(section_end())
 end
 start_add(section('afvr_v111_sec_menus','FLOATING HUD, HOTBAR WHEEL, HEALTH BAR AND BUTTON HINTS'))
 start_add(start_toggle('afvr_v103_ui','Menus stay in the room in front of you (off = stuck to your face)','afvr_v103_ui_place',data.ui_place.enabled~=false))
 start_add({widgetType='checkbox',id='afvr_v107_hud',label='HUD sits ahead of your chest (off = stuck to your face)',initialValue=data.hud_body.enabled~=false},function(v) data.hud_body.enabled=v==true;save() end)
 start_add({widgetType='checkbox',id='afvr_v146_wheel_hand',label='Hotbar wheel opens at your LEFT hand',initialValue=data.hud_body.wheel_at_hand~=false},function(v) data.hud_body.wheel_at_hand=v==true;save() end)
 start_add({widgetType='slider_float',id='afvr_v146_wheel_size',label='Hotbar wheel size at the hand (m)',range={0.25,0.9},initialValue=tonumber(data.hud_body.wheel_size) or 0.58},function(v) data.hud_body.wheel_size=math.max(0.25,math.min(0.9,tonumber(v) or 0.58));save() end)
 start_add({widgetType='checkbox',id='afvr_v160_wheel_drag',label='Choose a hotbar wheel slot by moving your LEFT hand',initialValue=data.hud_body.wheel_drag~=false},function(v) data.hud_body.wheel_drag=v==true;save() end)
 start_add({widgetType='slider_float',id='afvr_v160_wheel_bright',label='Hotbar wheel brightness',range={1.0,2.5},initialValue=tonumber(data.hud_body.wheel_bright) or 1.6},function(v) data.hud_body.wheel_bright=math.max(1,math.min(2.5,tonumber(v) or 1.6));save() end)
 start_add({widgetType='text',label='Parts of the floating HUD (untick to hide):'})
 for _,g in ipairs(v147.GROUPS) do
  start_add({widgetType='checkbox',id='afvr_v147_hud_'..g.key,label=g.label,initialValue=data.hud_parts[g.key]~=false},function(v) data.hud_parts[g.key]=v==true;save();v147.next=0 end)
 end
 start_add({widgetType='checkbox',id='afvr_v148_wrist_health',label='Health bar on your LEFT wrist (red health, green stamina; grab it with the right grip to move it)',initialValue=(data.wrist_health or {}).on~=false},function(v) data.wrist_health.on=v==true;save();v147.next=0 end)
 start_add({widgetType='button',id='afvr_v148_wrist_health_reset',label='Put the wrist health bar back',size={260,24}},function() data.wrist_health.loc=nil;data.wrist_health.rot=nil;save();pcall(v148.drop) end)
 local function home_slider(id,label,key,lo,hi)
  start_add({widgetType='slider_float',id=id,label=label,range={lo,hi},initialValue=tonumber(data.ui_home[key]) or 0},function(v)
   v=math.max(lo,math.min(hi,tonumber(v) or 0))
   data.ui_home[key]=string.format('%.6f',v);save()
   -- shown at once: the HUD mode restarts from the new values; otherwise UEVR is told directly
   if hud.active then hud:stop('layout changed') elseif ui_place.phase=='idle' then pcall(vr.set_mod_value,key,data.ui_home[key]) end
  end)
 end
 home_slider('afvr_v109_ui_distance','Menus and HUD: distance (m)','UI_Distance',0.5,10)
 start_add({widgetType='slider_float',id='afvr_v206_ui_near',label='Closest a menu or PC screen may come when a wall is behind it (m)',range={0.5,4},initialValue=tonumber(data.ui_place.near) or 1.5},function(v) data.ui_place.near=math.max(0.5,math.min(4,tonumber(v) or 1.5));save() end)
 home_slider('afvr_v109_ui_size','Menus and HUD: size','UI_Size',0.5,10)
 home_slider('afvr_v109_ui_height','Menus and HUD: height (m, down is minus)','UI_Y_Offset',-5,5)
 home_slider('afvr_v109_ui_side','Menus and HUD: sideways (m, right is plus)','UI_X_Offset',-5,5)
 start_add(start_toggle('afvr_v100_pc_big','Bigger screen at in-game PCs','afvr_v94_pc_zoom_on',data.pc.zoom_enabled~=false))
 start_add(start_toggle('afvr_v100_steady','Steady the menu pointer while clicking','afvr_v94_pointer_steady',data.pointer.steady~=false))
 -- V226: the mod's own pointer dot in every menu (the core reads shared.afvr_own_dot)
 start_add({widgetType='checkbox',id='afvr_v226_own_dot',label="Menu pointer: show the mod's own dot in every menu",initialValue=data.pointer.own_dot~=false},function(v)
  data.pointer.own_dot=v==true;shared.afvr_own_dot=data.pointer.own_dot;save()
 end)
 -- V225: the smoothing on the Public Page too (same value as the slider under MENU & PC POINTER)
 start_add({widgetType='slider_float',id='afvr_v225_smooth',label='Menu pointer: smooth out hand shake (0 = off, 1 = strongest)',range={0,1},initialValue=data.pointer.smooth},function(v)
  data.pointer.smooth=math.max(0,math.min(1,tonumber(v) or 0.5));apply_pointer_filter();pcall(config.setValue,'afvr_v94_pointer_smooth',data.pointer.smooth,true);save()
 end)
 start_add(section_end())
 -- V345: comfort
 start_add(section('afvr_v345_sec_comfort','COMFORT (turning, walking direction, vignette, left-handed)'))
 -- V346: left-handed play, first step (libs/abiotic_handedness.lua); read at the next game start
 pcall(function()
  local build=require('libs/abiotic_build')
  start_add({widgetType='checkbox',id='afvr_v346_left_handed',label='EXPERIMENTAL - I am LEFT-HANDED: weapon, trigger and pointer in my LEFT hand; tablet, magazines and the hotbar wheel in my RIGHT. Restart the game after changing it.',initialValue=build.switches.left==true},
   function(v)
    if (v==true)~=(build.switches.left==true) then
     pcall(build.set_left,v==true)
     pcall(config.setLabel,'afvr_v346_left_status','Saved. Close the game and start it again to switch hands.')
     d.log('LEFT-HANDED: switch set to '..tostring(v==true)..' (used from the next game start)')
    end
   end)
  start_add({widgetType='text',id='afvr_v346_left_status',label=build.hands.left and 'Left-handed play is ON. Everything the guide calls RIGHT is your LEFT hand, and the other way round (also the sticks and buttons).' or 'Right-handed play.'})
 end)
 start_add({widgetType='slider_int',id='afvr_v345_snap_angle',label='Snap turn: degrees per step (with "Turn in steps" ticked above)',range=M.comfort_lib.ANGLE_RANGE,initialValue=M.comfort_lib.angle(data.comfort.snap_angle or mod_value('VR_SnapturnTurnAngle'))},function(v)
  data.comfort.snap_angle=M.comfort_lib.angle(v);save()
  pcall(vr.set_mod_value,'VR_SnapturnTurnAngle',tostring(data.comfort.snap_angle))
 end)
 start_add({widgetType='combo',id='afvr_v345_move',label='"Forward" on the LEFT stick is',selections=M.comfort_lib.MOVE_LABELS,initialValue=data.comfort.move or M.comfort_lib.move_choice(mod_value('VR_MovementOrientation')),width=320},function(v)
  data.comfort.move=M.comfort_lib.move_choice(M.comfort_lib.move_value(v));save()
  pcall(vr.set_mod_value,'VR_MovementOrientation',tostring(M.comfort_lib.move_value(data.comfort.move)))
 end)
 start_add({widgetType='checkbox',id='afvr_v345_vignette',label='Comfort vignette: darken the edges of the picture while I move with the stick',initialValue=data.comfort.vignette==true},function(v) data.comfort.vignette=v==true;save() end)
 start_add({widgetType='checkbox',id='afvr_v345_vignette_turn',label='... and while I turn smoothly',initialValue=data.comfort.turning~=false},function(v) data.comfort.turning=v==true;save() end)
 start_add({widgetType='slider_float',id='afvr_v345_vignette_strength',label='Vignette strength (0.2 = light, 1 = strong)',range=M.comfort_lib.STRENGTH_RANGE,initialValue=data.comfort.strength},function(v) data.comfort.strength=tonumber(v);data.comfort=M.comfort_lib.settings(data.comfort);save() end)
 start_add(section_end())
 start_add(section('afvr_v111_sec_body','BODY, HEIGHT AND FEEL'))
 start_add(start_toggle('afvr_v100_body','Show my body, arms and suit','afvr_v86_body',data.body.enabled==true))
 start_add({widgetType='checkbox',id='afvr_v107_crouch',label='Crouch by crouching',initialValue=data.posture.crouch~=false},function(v) data.posture.crouch=v==true;save() end)
 start_add({widgetType='slider_float',id='afvr_v107_height',label='Height offset (cm)',range={-60,60},initialValue=data.posture.height},function(v) data.posture.height=math.max(-60,math.min(60,tonumber(v) or 0));save() end)
 start_add({widgetType='slider_float',id='afvr_v274_vehicle_cm',label='In a vehicle: view lower by (cm, negative = lower)',range={-80,20},initialValue=data.posture.vehicle_cm or -30},function(v) data.posture.vehicle_cm=math.max(-80,math.min(20,tonumber(v) or -30));save() end)
 start_add({widgetType='text',id='afvr_v107_posture_status',label=''})
 start_add({widgetType='slider_float',id='afvr_v180_menu_forward',label='Start menu: move the view forward (cm, 0 = off)',range={0,200},initialValue=tonumber((data.menu_forward or {}).forward) or 60},function(v) menu_forward:set_forward(v) end)
 shared.afvr_vehicle_keep=data.vehicle_keep~=false
 start_add({widgetType='checkbox',id='afvr_v266_vehicle_keep',label='In a vehicle: keep your hands, wrist HUD and watch (nothing is rebuilt when you get out). Off = as before V266',initialValue=data.vehicle_keep~=false},function(v) data.vehicle_keep=v==true;shared.afvr_vehicle_keep=v==true;save() end)
 start_add({widgetType='checkbox',id='afvr_v260_feel_ticks',label='Small ticks in your hands: left hand takes the foregrip, the scope switches on, an item\'s tooltip comes up',initialValue=data.feel_ticks~=false},function(v) data.feel_ticks=v==true;save() end)
 start_add({widgetType='checkbox',id='afvr_v119_live_hands',label='Hands play the game\'s animations (reload, use, punch, watch)',initialValue=data.live_hands.enabled~=false},function(v) data.live_hands.enabled=v==true;save();if not data.live_hands.enabled then pcall(live.stop,live) end end)
 start_add({widgetType='checkbox',id='afvr_v107_feel',label='Feel hits, low health and reloads in your hands',initialValue=data.feel.hurt~=false},function(v) data.feel.hurt=v==true;data.feel.heart=v==true;data.feel.reload=v==true;save() end)
 start_add(section_end())
 -- V181: see other VR players (the script reads shared.afvr_vr_share / afvr_vr_share_selftest)
 shared.afvr_vr_share=data.vr_share~=false
 shared.afvr_vr_share_selftest=false
 start_add({widgetType='tree_node',id='afvr_v181_sec_share',label='SEE OTHER VR PLAYERS',initialOpen=true})
 start_add({widgetType='checkbox',id='afvr_v181_share',label='Share my head and hands with players who have this mod, and show theirs',initialValue=data.vr_share~=false},function(v) data.vr_share=v==true;shared.afvr_vr_share=data.vr_share;save() end)
 start_add({widgetType='checkbox',id='afvr_v185_other_arms',label='Show their real arms and hands following their controllers',initialValue=data.other_arms.on~=false},function(v) data.other_arms.on=v==true;save() end)
 start_add({widgetType='checkbox',id='afvr_v185_other_items',label='Keep what they hold in their VR hand',initialValue=data.other_arms.items~=false},function(v) data.other_arms.items=v==true;save() end)
 start_add({widgetType='checkbox',id='afvr_v186_other_face',label='Turn their body the way they really face',initialValue=data.other_arms.face~=false},function(v) data.other_arms.face=v==true;save() end)
 start_add({widgetType='checkbox',id='afvr_v293_other_light',label='Lighter drawing of other players (fewer engine calls each frame)',initialValue=data.other_arms.light~=false},function(v) data.other_arms.light=v==true;save() end)
 start_add({widgetType='checkbox',id='afvr_v293_other_follow',label='TRIAL: their body parts follow one posed part (much lighter; turn OFF if part of their body freezes or is missing)',initialValue=data.other_arms.follow==true},function(v) data.other_arms.follow=v==true;save() end)
 start_add({widgetType='checkbox',id='afvr_v289_other_steady',label='Hold their body steady (it does not swing or shake with their aiming hand)',initialValue=data.other_arms.steady~=false},function(v) data.other_arms.steady=v==true;save() end)
 start_add({widgetType='checkbox',id='afvr_v186_other_head',label='Their head follows their headset',initialValue=data.other_arms.head~=false},function(v) data.other_arms.head=v==true;save() end)
 start_add({widgetType='checkbox',id='afvr_v210_other_guns',label='Their guns point where their controllers point',initialValue=data.other_arms.aim_guns~=false},function(v) data.other_arms.aim_guns=v==true;save() end)
 start_add({widgetType='slider_float',id='afvr_v210_other_gun_pitch',label='Their guns: extra tilt, nose up (degrees)',range={-60,60},initialValue=tonumber(data.other_arms.gun_pitch) or 0},function(v) data.other_arms.gun_pitch=tonumber(v) or 0;save() end)
 start_add({widgetType='checkbox',id='afvr_v210_other_shield',label='Their shield sits on their forearm',initialValue=data.other_arms.shield_forearm~=false},function(v) data.other_arms.shield_forearm=v==true;save() end)
 start_add({widgetType='slider_float',id='afvr_v206_other_light_pitch',label='Their flashlight: extra tilt, nose up (degrees)',range={-90,90},initialValue=tonumber(data.other_arms.light_pitch) or 0},function(v) data.other_arms.light_pitch=tonumber(v) or 0;save() end)
 start_add({widgetType='checkbox',id='afvr_v205_other_flow',label='Their sleeves turn with their hands (smoother wrists on other players)',initialValue=data.other_arms.flow_wrist~=false},function(v) data.other_arms.flow_wrist=v==true;save() end)
 start_add({widgetType='checkbox',id='afvr_v186_other_hands',label='Their hands turn with their controllers',initialValue=data.other_arms.hands~=false},function(v) data.other_arms.hands=v==true;save() end)
 start_add({widgetType='slider_float',id='afvr_v186_other_roll',label='Their hands: roll (degrees; try 90 or 180 if palms face the wrong way)',range={-180,180},initialValue=data.other_arms.roll or 0},function(v) data.other_arms.roll=math.max(-180,math.min(180,tonumber(v) or 0));save() end)
 start_add({widgetType='slider_float',id='afvr_v185_other_tilt',label='Their hands: tilt up / down (degrees)',range={-60,60},initialValue=data.other_arms.tilt or 0},function(v) data.other_arms.tilt=math.max(-60,math.min(60,tonumber(v) or 0));save() end)
 shared.afvr_vr_share_markers=false
 start_add({widgetType='checkbox',id='afvr_v185_markers',label='Also show the test markers (ball and blocks)',initialValue=false},function(v) shared.afvr_vr_share_markers=v==true end)
 start_add({widgetType='checkbox',id='afvr_v181_selftest',label='Self test: show my own markers 1.5 m in front of me',initialValue=false},function(v) shared.afvr_vr_share_selftest=v==true end)
 start_add({widgetType='text',id='afvr_v181_share_status',label=''})
 start_add(section_end())
 start_add(section('afvr_v111_sec_weapons','WEAPONS'))
 -- V218: guns held the way the game holds them (the core script reads shared.afvr_game_hold)
 do
  local gh=type(data.weapon.game_hold)=='table' and data.weapon.game_hold or {}
  data.weapon.game_hold=gh
  if gh.on==nil then gh.on=true end
  gh.mode=tonumber(gh.mode)==2 and 2 or 1
  gh.rotation=type(gh.rotation)=='table' and gh.rotation or {Pitch=-171,Yaw=75,Roll=75}
  gh.shift=type(gh.shift)=='table' and gh.shift or {X=0,Y=0,Z=0} -- V219 (V218's 'offset' is no longer read)
  if gh.wrist==nil then gh.wrist=true end
  if gh.items==nil then gh.items=true end -- V222: melee weapons, tools and other items too
  gh.own=type(gh.own)=='table' and gh.own or {}
  shared.afvr_game_hold=gh
  shared.afvr_save_runtime=save -- V288: the per-weapon editor switches an edited item to its own fit
  -- V288: UEVR's D-pad shifting on for everyone, once (asked: "Dpad shifting should be on by
  -- default in UEVR for all users"). Switched off again by hand, it stays off.
  if data.v288_dpad~=true then
   local ok_d=pcall(function() vr.set_mod_value('VR_DPadShifting','true') end)
   if ok_d then data.v288_dpad=true;pcall(save);d.log('UEVR D-pad shifting switched on (once; UEVR > Input to change it)') end
  end
  shared.afvr_own_fit_changed=function() M.v218_asset=nil;if type(shared.afvrReapplyHeld)=='function' then pcall(shared.afvrReapplyHeld) end end
  local function again() save();if type(shared.afvrReapplyHeld)=='function' then pcall(shared.afvrReapplyHeld) end end
  local function short() return tostring(S.held_asset or ''):match('([^/%.%s]+)$') end
  M.v218_sync=function()
   if M.v218_asset==S.held_asset then return end
   M.v218_asset=S.held_asset
   local k=short()
   pcall(d.config.setValue,'afvr_v218_own_fit',k~=nil and gh.own[k]==true,true)
  end
  start_add({widgetType='checkbox',id='afvr_v218_game_hold',label='Everything in your RIGHT hand is held the way the game holds it (off = your own fits)',initialValue=gh.on~=false},function(v) gh.on=v==true;again() end)
  start_add({widgetType='checkbox',id='afvr_v222_items',label='Melee weapons, tools and other items too (they keep the direction of your fit; the game gives the grip)',initialValue=gh.items~=false},function(v) gh.items=v==true;again() end)
  start_add({widgetType='checkbox',id='afvr_v219_wrist',label='Turn my hand at the wrist to hold things exactly as the game does (guns stay straight)',initialValue=gh.wrist~=false},function(v) gh.wrist=v==true;again() end)
  start_add({widgetType='combo',id='afvr_v218_game_hold_mode',label='Gun direction',selections={'Straight along my controller (same for every gun)','Exactly as the game turns it (hand not turned)'},initialValue=gh.mode,width=420},function(v) gh.mode=tonumber(v)==2 and 2 or 1;again() end)
  start_add({widgetType='checkbox',id='afvr_v218_own_fit',label='Use my own fit for the thing I am holding now',initialValue=false},function(v)
   local k=short();if not k or S.held_category==nil or S.held_category=='none' then return end
   gh.own[k]=(v==true) or nil;again()
  end)
  local function slider(id,label,tbl,key,lo,hi)
   start_add({widgetType='slider_float',id=id,label=label,range={lo,hi},initialValue=tonumber(tbl[key]) or 0},function(v) tbl[key]=math.max(lo,math.min(hi,tonumber(v) or 0));again() end)
  end
  slider('afvr_v219_gh_x','All guns: move gun and hand together, X (cm)',gh.shift,'X',-6,6)
  slider('afvr_v219_gh_y','All guns: move gun and hand together, Y (cm)',gh.shift,'Y',-6,6)
  slider('afvr_v219_gh_z','All guns: move gun and hand together, Z (cm)',gh.shift,'Z',-6,6)
  slider('afvr_v218_gh_pitch','All guns: direction, pitch',gh.rotation,'Pitch',-180,180)
  slider('afvr_v218_gh_yaw','All guns: direction, yaw',gh.rotation,'Yaw',-180,180)
  slider('afvr_v218_gh_roll','All guns: direction, roll',gh.rotation,'Roll',-180,180)
 end
 -- V214: bullets follow the barrel (the core script reads shared.afvr_true_aim)
 shared.afvr_true_aim=data.weapon.true_aim~=false;shared.afvr_true_aim_projectile=data.weapon.true_aim_projectile~=false
 shared.afvr_true_aim_recoil=tonumber(data.weapon.true_aim_recoil) or 1
 start_add({widgetType='checkbox',id='afvr_v214_true_aim',label='Bullets hit where the barrel points (off = the game aims from your head)',initialValue=data.weapon.true_aim~=false},function(v) data.weapon.true_aim=v==true;shared.afvr_true_aim=data.weapon.true_aim;save() end)
 start_add({widgetType='slider_float',id='afvr_v215_true_aim_recoil',label='Recoil: how much each shot lifts your aim (0 = none, 1 = the game\'s own)',range={0,2},initialValue=tonumber(data.weapon.true_aim_recoil) or 1},function(v) data.weapon.true_aim_recoil=math.max(0,math.min(2,tonumber(v) or 1));shared.afvr_true_aim_recoil=data.weapon.true_aim_recoil;save() end)
 start_add({widgetType='checkbox',id='afvr_v214_true_aim_projectile',label='Arrows, bolts and rockets start at the muzzle',initialValue=data.weapon.true_aim_projectile~=false},function(v) data.weapon.true_aim_projectile=v==true;shared.afvr_true_aim_projectile=data.weapon.true_aim_projectile;save() end)
 start_add(start_toggle('afvr_v101_wall','Melee weapons hit walls and stop','afvr_v101_melee_wall',data.weapon.melee_wall~=false))
 start_add({widgetType='checkbox',id='afvr_v125_manual_reload',label='Manual reload: pull the magazine (LEFT trigger), new one over your LEFT shoulder, push it in, rack',initialValue=data.manual_reload~=false},function(v) data.manual_reload=v==true;shared.afvr_manual_reload=data.manual_reload;save() end)
 -- V280: moving wrist panels by pointing at them is off unless switched on
 start_add({widgetType='checkbox',id='afvr_v280_wrist_grab',label='Move wrist panels by hand: point at one with your RIGHT index finger (it grows), hold RIGHT grip, move, let go. Off = they stay where they are',initialValue=data.wrist_grab==true},function(v) data.wrist_grab=v==true;shared.afvr_wrist_grab=data.wrist_grab;save() end)
 -- V279
 start_add({widgetType='checkbox',id='afvr_v279_bow_reload',label='Crossbows: load by hand - bolt over your LEFT shoulder (LEFT trigger), put it on the string, pull the string back. Off = the game reloads them',initialValue=data.bow_reload~=false},function(v) data.bow_reload=v==true;shared.afvr_bow_reload=data.bow_reload;save() end)
 start_add({widgetType='slider_float',id='afvr_v279_flash_bright',label='Muzzle flash brightness (1 = the new dim flash inside the barrel, 0 = no flash)',range={0,3},initialValue=math.max(0,math.min(3,tonumber(data.flash_bright) or 1))},function(v) data.flash_bright=math.max(0,math.min(3,tonumber(v) or 1));shared.afvr_flash_bright=data.flash_bright;save() end)
 -- V264: the gravity gloves (V179) were removed at the player's request. The switch is held
 -- off so a gravity-gloves script left over from an older install does nothing either.
 shared.afvr_gravity_grab=false
 -- V209: the hand feel (V208) was removed at the player's request; a script left over from an
 -- older install does nothing. (V331: taking items in your hand, V203, is back.)
 shared.afvr_hand_feel=false
 start_add({widgetType='checkbox',id='afvr_v256_shield_arm',label='Show the shield on your left arm (off: not shown; blocking still works)',initialValue=data.shield.left_hand~=false},function(v) data.shield.left_hand=v==true;save() end)
 start_add({widgetType='checkbox',id='afvr_v120_shield',label='Block with your shield by holding it up (no button)',initialValue=data.shield.block~=false},function(v) data.shield.block=v==true;save();if not data.shield.block then v120.up=false end end)
 start_add({widgetType='checkbox',id='afvr_v311_chat_guard',label='Text chat box may not take the keyboard (it froze movement and the controllers)',initialValue=data.chat_guard~=false},function(v) data.chat_guard=v==true;save() end)
 start_add({widgetType='checkbox',id='afvr_v204_shield_always',label='Always show the worn shield on your arm (the game hides it with two-handed weapons)',initialValue=data.shield.always_show~=false},function(v) data.shield.always_show=v==true;save();if v120.copy then v120.copy.shown=nil end end)
 start_add({widgetType='checkbox',id='afvr_v203_shield_physical',label='Shield blocks only where it really covers you (off = left hand in front)',initialValue=data.shield.physical~=false},function(v) data.shield.physical=v==true;save();v120.up=false;v120.g.st={} end)
 start_add({widgetType='checkbox',id='afvr_v107_throw',label='Throw strength from your arm swing',initialValue=data.feel.throw~=false},function(v) data.feel.throw=v==true;save() end)
 -- V345: the thrown item flies the way and as fast as your hand moved (the companion sets it; V345+ companion)
 start_add({widgetType='checkbox',id='afvr_v345_hand_throw',label='Throw with your arm: grenades and spears fly the way your hand moved (off = the game\'s own throw)',initialValue=data.hand_throw==true},function(v) data.hand_throw=v==true;shared.afvr_hand_throw=data.hand_throw;save() end)
 if M.SCOPES then start_add(start_toggle('afvr_v100_scopes','Working scopes (bring the scope to your eye; a magnified picture shows in a lens on the gun)','afvr_v98_scope_on',data.scope.enabled~=false)) end
 start_add(section_end())
 -- V113: angle (and move) the item in your hand, straight from this page.
 -- Each press changes the held item's own profile (the same values as the
 -- Dev weapon editor, which the core saves and applies).
 start_add(section('afvr_v124_sec_shield','SHIELD ON YOUR ARM'))
 start_add({widgetType='text',label='Wear a shield and look at your left arm. Each press turns it 10 degrees or moves it 2 cm; watch which way it goes. Saved for every shield.'})
 do
  local rows={{'rot','Pitch','Tilt +','Tilt -',10},{'rot','Yaw','Turn +','Turn -',10},{'rot','Roll','Roll +','Roll -',10},
   {'loc','X','Move X +','Move X -',2},{'loc','Y','Move Y +','Move Y -',2},{'loc','Z','Move Z +','Move Z -',2}}
  for i,r in ipairs(rows) do
   start_add({widgetType='button',id='afvr_v124_shield_'..i..'a',label=r[3]},function() v120.nudge(r[1],r[2],r[5]) end)
   start_add({widgetType='same_line'})
   start_add({widgetType='button',id='afvr_v124_shield_'..i..'b',label=r[4]},function() v120.nudge(r[1],r[2],-r[5]) end)
  end
  start_add({widgetType='button',id='afvr_v124_shield_reset',label='Reset the shield place'},function() v120.nudge('reset') end)
 start_add({widgetType='checkbox',id='afvr_v152_shield_peek',label='Shield steps aside while you look at your wrist HUD',initialValue=(data.shield or {}).hud_peek==true},function(v) data.shield.hud_peek=v==true;save() end)
 end
 start_add(section_end())
 -- V129: the magazine in the left hand (manual reload), adjusted the same way
 data.mag_fit3=type(data.mag_fit3)=='table' and data.mag_fit3 or {} -- V131: held-item mount
 data.mag_fit3.loc=type(data.mag_fit3.loc)=='table' and data.mag_fit3.loc or {X=0,Y=0,Z=0}
 data.mag_fit3.rot=type(data.mag_fit3.rot)=='table' and data.mag_fit3.rot or {Pitch=0,Yaw=0,Roll=0}
 shared.afvr_mag_fit=data.mag_fit3
 -- V137: every gun keeps its own magazine place (data.mag_fits[<gun model>]).
 -- A gun without one starts from data.mag_fit3 (the old shared setting).
 data.mag_fits=type(data.mag_fits)=='table' and data.mag_fits or {}
 function v120.mag_key() return tostring(S.held_asset or ''):match('([^%./]+)$') or 'default' end
 function v120.mag_fit_for(create)
  local k=v120.mag_key()
  local f=data.mag_fits[k]
  if not f and create then
   local b=data.mag_fit3
   f={loc={X=b.loc.X or 0,Y=b.loc.Y or 0,Z=b.loc.Z or 0},rot={Pitch=b.rot.Pitch or 0,Yaw=b.rot.Yaw or 0,Roll=b.rot.Roll or 0}}
   data.mag_fits[k]=f
  end
  return f or data.mag_fit3
 end
 shared.afvrMagFit=function() return v120.mag_fit_for(false) end
 start_add(section('afvr_v129_sec_mag','MAGAZINE IN YOUR HAND'))
 start_add({widgetType='text',label='Hold a pistol or rifle and tick the box: a magazine appears in your left hand. Each press turns it 10 degrees or moves it 1 cm. Each gun keeps its own.'})
 start_add({widgetType='checkbox',id='afvr_v129_mag_preview',label='Show a magazine in my left hand to adjust it',initialValue=false},function(v) shared.afvr_mag_preview=v==true end)
 do
  local rows={{'rot','Pitch','Tilt +','Tilt -',10},{'rot','Yaw','Turn +','Turn -',10},{'rot','Roll','Roll +','Roll -',10},
   {'loc','X','Move X +','Move X -',1},{'loc','Y','Move Y +','Move Y -',1},{'loc','Z','Move Z +','Move Z -',1}}
  local function mag_nudge(kind,axis,amount)
   local f=v120.mag_fit_for(true)
   if kind=='reset' then f.loc={X=0,Y=0,Z=0};f.rot={Pitch=0,Yaw=0,Roll=0}
   else local t=f[kind];t[axis]=(tonumber(t[axis]) or 0)+amount end
   d.log('MAGAZINE place for '..v120.mag_key()..' | '..string.format('%.0f,%.0f,%.0f cm | %.0f,%.0f,%.0f deg',f.loc.X,f.loc.Y,f.loc.Z,f.rot.Pitch,f.rot.Yaw,f.rot.Roll))
   save()
  end
  for i,r in ipairs(rows) do
   start_add({widgetType='button',id='afvr_v129_mag_'..i..'a',label=r[3]},function() mag_nudge(r[1]=='rot' and 'rot' or 'loc',r[2],r[5]) end)
   start_add({widgetType='same_line'})
   start_add({widgetType='button',id='afvr_v129_mag_'..i..'b',label=r[4]},function() mag_nudge(r[1]=='rot' and 'rot' or 'loc',r[2],-r[5]) end)
  end
  start_add({widgetType='button',id='afvr_v129_mag_reset',label='Reset this gun\'s magazine place'},function() mag_nudge('reset') end)
  -- V138: copy one gun's place and paste it onto another
  start_add({widgetType='button',id='afvr_v138_mag_copy',label='Copy this gun\'s magazine place'},function()
   local f=v120.mag_fit_for(false)
   v120.mag_clip={loc={X=f.loc.X or 0,Y=f.loc.Y or 0,Z=f.loc.Z or 0},rot={Pitch=f.rot.Pitch or 0,Yaw=f.rot.Yaw or 0,Roll=f.rot.Roll or 0},from=v120.mag_key()}
   d.log('MAGAZINE place copied from '..v120.mag_key())
  end)
  start_add({widgetType='same_line'})
  start_add({widgetType='button',id='afvr_v138_mag_paste',label='Paste onto this gun'},function()
   local c=v120.mag_clip
   if not c then d.log('MAGAZINE paste: nothing copied yet');return end
   local f=v120.mag_fit_for(true)
   f.loc={X=c.loc.X,Y=c.loc.Y,Z=c.loc.Z};f.rot={Pitch=c.rot.Pitch,Yaw=c.rot.Yaw,Roll=c.rot.Roll}
   d.log('MAGAZINE place pasted from '..tostring(c.from)..' onto '..v120.mag_key())
   save()
  end)
 end
 start_add(section_end())
 start_add(section('afvr_v113_sec_adjust','ADJUST THE ITEM IN YOUR HAND'))
 start_add({widgetType='text',id='afvr_v113_adjust_status',label='Hold the weapon or tool you want to adjust.'})
 local function nudge(field,axis,amount)
  if not S.held_profile_key then config.setLabel('afvr_v113_adjust_status','Hold a weapon or tool first.');return end
  pcall(config.setValue,'afjb_v23_1_weapon_select_equipped',true)
  local id=field=='angle' and 'afjb_v23_1_weapon_rotation' or 'afjb_v23_1_weapon_location'
  local v=config.getValue(id)
  if v==nil then config.setLabel('afvr_v113_adjust_status','This item has no profile yet; try again in a moment.');return end
  local function part(n,a,b) local x=nil;pcall(function() x=v[a] end);if x==nil then pcall(function() x=v[b] end) end;if x==nil then pcall(function() x=v[n] end) end;return tonumber(x) or 0 end
  local now={part(1,'x','X'),part(2,'y','Y'),part(3,'z','Z')}
  now[axis]=now[axis]+amount
  if field=='angle' then for i=1,3 do now[i]=(now[i]+180)%360-180 end end
  pcall(config.setValue,id,{now[1],now[2],now[3]})
  local name=tostring(S.held_asset or ''):match('([^%./]+)$') or 'item'
  config.setLabel('afvr_v113_adjust_status',field=='angle'
   and string.format('%s: tip %+.0f | turn %+.0f | twist %+.0f',name,now[1],now[2],now[3])
   or string.format('%s: forward %+.1f | right %+.1f | up %+.1f cm',name,now[1],now[2],now[3]))
 end
 local function pair(id_a,label_a,fa,id_b,label_b,fb)
  start_add({widgetType='button',id=id_a,label=label_a,size={150,26}},fa)
  start_add({widgetType='same_line'})
  start_add({widgetType='button',id=id_b,label=label_b,size={150,26}},fb)
 end
 start_add({widgetType='text',label='ANGLE (2 degrees a press)'})
 pair('afvr_v113_tip_up','Tip up',function() nudge('angle',1,2) end,'afvr_v113_tip_down','Tip down',function() nudge('angle',1,-2) end)
 pair('afvr_v113_turn_left','Turn left',function() nudge('angle',2,-2) end,'afvr_v113_turn_right','Turn right',function() nudge('angle',2,2) end)
 pair('afvr_v113_twist_left','Twist left',function() nudge('angle',3,-2) end,'afvr_v113_twist_right','Twist right',function() nudge('angle',3,2) end)
 start_add({widgetType='text',label='POSITION (half a centimetre a press)'})
 pair('afvr_v113_fwd','Forward',function() nudge('place',1,0.5) end,'afvr_v113_back','Back',function() nudge('place',1,-0.5) end)
 pair('afvr_v113_up','Up',function() nudge('place',3,0.5) end,'afvr_v113_down','Down',function() nudge('place',3,-0.5) end)
 pair('afvr_v113_left','Left',function() nudge('place',2,-0.5) end,'afvr_v113_right','Right',function() nudge('place',2,0.5) end)
 pair('afvr_v113_reset_angle','Reset angle',function()
   if not S.held_profile_key then return end
   pcall(config.setValue,'afjb_v23_1_weapon_select_equipped',true);pcall(config.setValue,'afjb_v23_1_weapon_reset_rotation',true)
   config.setLabel('afvr_v113_adjust_status','Angle put back to how the mod ships it.')
  end,'afvr_v113_reset_place','Reset position',function()
   if not S.held_profile_key then return end
   pcall(config.setValue,'afjb_v23_1_weapon_select_equipped',true);pcall(config.setValue,'afjb_v23_1_weapon_reset_location',true)
   config.setLabel('afvr_v113_adjust_status','Position put back to how the mod ships it.')
  end)
 start_add(section_end())
 start_add(section('afvr_v111_sec_wrist','WRIST HUD'))
 -- V318: "For huds I want to be able to adjust xyz for all of them": one X/Y/Z row for the
 -- part picked here (hotbar, body diagram, cold/hot, ammo, notifications, recipe, quest, buffs,
 -- pinned recipes, chat, subtitles). It writes the part's own position setting, and keeps
 -- its own copy so the place is put back at every start.
 function v94.wrist_kind()
  local part=place_lib.PARTS[math.floor(tonumber(config.getValue('afvr_v102_place_part')) or 1)]
  if not part then return nil end
  return part[1],(WRIST_IDS[part[1]] or ('afjb_v22_'..part[1])),part[2]
 end
 function v94.wrist_xyz_show()
  local kind,_,label=v94.wrist_kind()
  local c=kind and wrist_part(kind)
  local l=c and peek(c,'RelativeLocation')
  if not l then config.setLabel('afvr_v318_part_xyz_status',tostring(label or 'That part')..' is not on a wrist right now (hold what makes it show)');return end
  v94.wrist_xyz_quiet=true
  pcall(config.setValue,'afvr_v318_part_xyz',{l.X,l.Y,l.Z})
  v94.wrist_xyz_quiet=false
  config.setLabel('afvr_v318_part_xyz_status',string.format('%s is at %.1f, %.1f, %.1f',tostring(label),l.X,l.Y,l.Z))
 end
 function v94.wrist_xyz_set(v)
  if v94.wrist_xyz_quiet then return end
  local x,y,z=nil,nil,nil
  if type(v)=='table' then x,y,z=v[1] or v.X or v.x,v[2] or v.Y or v.y,v[3] or v.Z or v.z
  else pcall(function() x,y,z=v.X or v.x,v.Y or v.y,v.Z or v.z end) end
  x,y,z=tonumber(x),tonumber(y),tonumber(z)
  local kind,prefix,label=v94.wrist_kind()
  if not (x and y and z and kind) then return end
  if not pcall(config.setValue,prefix..'_location',{x,y,z}) then return end
  data.wrist_xyz=data.wrist_xyz or {}
  data.wrist_xyz[kind]={x,y,z}
  save()
  config.setLabel('afvr_v318_part_xyz_status',string.format('%s moved to %.1f, %.1f, %.1f (kept)',tostring(label),x,y,z))
 end
 -- at the start of a session: the places set with the row above, once each part is there
 function v94.wrist_xyz_restore(now)
  if type(data.wrist_xyz)~='table' or now<(v94.wrist_xyz_at or 0) then return end
  v94.wrist_xyz_at=now+2
  v94.wrist_xyz_done=v94.wrist_xyz_done or {}
  for kind,p in pairs(data.wrist_xyz) do
   if not v94.wrist_xyz_done[kind] and type(p)=='table' and wrist_part(kind) then
    v94.wrist_xyz_done[kind]=true
    local prefix=WRIST_IDS[kind] or ('afjb_v22_'..kind)
    local ok=pcall(config.setValue,prefix..'_location',{tonumber(p[1]) or 0,tonumber(p[2]) or 0,tonumber(p[3]) or 0})
    d.log(string.format('WRIST HUD | %s put at your own place %.1f, %.1f, %.1f | ok=%s',tostring(kind),tonumber(p[1]) or 0,tonumber(p[2]) or 0,tonumber(p[3]) or 0,tostring(ok)))
   end
  end
 end
 start_add({widgetType='combo',id='afvr_v102_place_part',label='Wrist HUD part to move',selections=place_lib.labels(),initialValue=1,width=220},function() v94.wrist_xyz_show() end)
 start_add({widgetType='drag_float3',id='afvr_v318_part_xyz',label='Its position: Forward/Back [X] | Right/Left [Y] | Up/Down [Z]',speed=0.1,range={-80.0,80.0},initialValue={0.0,0.0,0.0},width=300},function(v) v94.wrist_xyz_set(v) end)
 start_add({widgetType='button',id='afvr_v318_part_xyz_read',label='Show where the picked part is now'},function() v94.wrist_xyz_show() end)
 start_add({widgetType='text',id='afvr_v318_part_xyz_status',label='Pick a part, press "Show where it is", then drag X / Y / Z'})
 start_add({widgetType='button',id='afvr_v102_place_grab',label='Grab it (it copies your RIGHT hand; hold both hands still to drop)'},function() wrist_place:grab(config.getValue('afvr_v102_place_part')) end)
 start_add({widgetType='button',id='afvr_v152_wrist_reset2',label='Reset the WRIST HUD to the working position'},function() v152_wrist_reset() end)
 start_add({widgetType='text',id='afvr_v102_place_status',label='Nothing grabbed'})
 start_add(section_end())
 if M.KEYBOARD then
  start_add(section('afvr_v251_sec_kb','KEYBOARD'))
  start_add({widgetType='text',label='Type with either index fingertip. Show / put away: hold your RIGHT index fingertip on your LEFT hand for half a second. Carry: LEFT trigger with the left hand on it. Size: RIGHT trigger as well, pull the hands apart.'})
  start_add(start_toggle('afvr_v102_kb','Keyboard comes up by itself when a text field is selected','afvr_v102_kb_on',data.keyboard.enabled~=false))
  start_add({widgetType='button',id='afvr_v102_kb_toggle',label='Show / put away the keyboard now'},function() keyboard:toggle() end)
  start_add({widgetType='button',id='afvr_v102_kb_here',label='Bring the keyboard to my LEFT hand'},function() pcall(keyboard.place,keyboard) end)
  start_add(section_end())
 end
 start_add(section('afvr_v111_sec_reset','IF SOMETHING BREAKS'))
 -- V344: a short log and fewer tabs for a public build (libs/abiotic_build.lua). An install from
 -- before V344 has neither switch stored: it keeps the full log and every tab.
 do
  local okb,build=pcall(require,'libs/abiotic_build')
  if okb and type(build)=='table' and build.switches then
   start_add({widgetType='checkbox',id='afvr_v344_detailed_log',label='Detailed log (for a bug report: tick it, play until it happens again, send log.txt)',initialValue=build.switches.detailed==true},
    function(v) if (v==true)~=(build.switches.detailed==true) or not build.switches.file then build.switches.file=true;pcall(build.set_detailed,v==true) end end)
   start_add({widgetType='checkbox',id='afvr_v344_show_advanced',label='Show the Advanced and Dev only tabs (fine tuning; from the next game start)',initialValue=build.switches.advanced==true},
    function(v) if (v==true)~=(build.switches.advanced==true) then pcall(build.set_advanced,v==true) end end)
  end
 end
 -- V184 / V251: the lighter held-item check is now the "Background checks" choice on the Performance tab
 -- V188: pause button by holding the left stick click (controllers without a menu button)
 shared.afvr_menu_hold=data.menu_hold~=false
 start_add({widgetType='checkbox',id='afvr_v188_menu_hold',label='Hold LEFT stick click (stick centred) for the pause menu (for controllers with no menu button, like Index)',initialValue=data.menu_hold~=false},function(v) data.menu_hold=v==true;shared.afvr_menu_hold=data.menu_hold;save() end)
 start_add({widgetType='checkbox',id='afvr_v184_pawn_fast',label='Lighter background checks (smoother). Turn off if the item in your hand acts oddly',initialValue=data.pawn_fast~=false},function(v) data.pawn_fast=v==true;shared.afvr_pawn_fast=data.pawn_fast;save() end)
 start_add({widgetType='text',label='A reset puts one area back to the saved working settings. It takes effect the next time the game starts, and a copy of your settings is saved first. Hand, weapon and wrist HUD fitting is not touched by these.'})
 start_add({widgetType='button',id='afvr_v152_wrist_reset',label='Reset the WRIST HUD to the working position (now)'},function() v152_wrist_reset() end)
 for _,area in ipairs(M.RESETS) do
  start_add({widgetType='button',id='afvr_v100_reset_'..area.id,label='Reset: '..area.label},function() start_reset(area) end)
 end
 start_add({widgetType='text',id='afvr_v100_reset_status',label='Nothing reset'})
 start_add(section_end())
 local pages={
 {panelLabel='Abiotic VR - Start Here',id='afvr_v100_start_here',layout=start_rows},
 {panelLabel='Dev only - Abiotic VR - Two-hand grip & Pointing',id='Abiotic VR - Two-hand grip & Pointing',layout={
  {widgetType='text',id='afvr_v80_support_status',label='Waiting for weapon'},
  section('afvr_v93_sec_grip','TWO-HAND GRIP (long guns)'),
  {widgetType='text',label='Bring your LEFT hand to the foregrip of a long gun and hold it there briefly. Pull it away, or squeeze LEFT grip (hotbar), to let go.'},
  {widgetType='checkbox',id='afvr_v80_support',label='Automatic support grips (long guns)',initialValue=data.support.enabled},
  {widgetType='checkbox',id='afvr_v248_game_left',label='LEFT hand holds the gun where the game\'s own left hand does (first person)',initialValue=data.support.game_pose~=false},
  {widgetType='checkbox',id='afvr_v82_support_steady',label='LEFT hand steadies the gun',initialValue=data.support.stabilise~=false},
  {widgetType='slider_float',id='afvr_v83_steady_speed',label='Aim speed while steadied (lower = steadier, heavier)',range={3,15},initialValue=steady_speed()},
  {widgetType='checkbox',id='afvr_v83_two_point',label='Experimental: aim along both hands (in-line foregrips only)',initialValue=data.support.two_point==true},
  {widgetType='checkbox',id='afvr_v81_support_melee',label='Two-handed melee: take hold of a spear, hammer, sword or axe with your LEFT hand too',initialValue=data.support.melee==true},
  {widgetType='checkbox',id='afvr_v294_melee_line',label='Two-handed melee: the weapon follows BOTH hands (off = the LEFT hand only rests on it)',initialValue=data.support.melee_line~=false},
  {widgetType='checkbox',id='afvr_v294_windup',label='Two-handed melee: raise the weapon above your head to wind up a POWER attack, then swing',initialValue=data.support.windup~=false},
  {widgetType='slider_float',id='afvr_v80_radius',label='Support engagement distance (cm)',range={4,14},initialValue=data.support.radius},
  section_end(),
  section('afvr_v93_sec_grip_move','MOVE WHERE THE LEFT HAND HOLDS'),
  {widgetType='text',label='To move the foregrip: disable support, hold LEFT hand where you want it, then save. Existing hand/weapon fit is preserved.'},
  {widgetType='button',id='afvr_v80_capture',label='Save support position for this weapon',size={360,28}},
  {widgetType='button',id='afvr_v80_family',label='Save support position for this category',size={360,28}},
  {widgetType='button',id='afvr_v80_clear',label='Reset current support anchors',size={360,28}},
  section_end(),
  section('afvr_v93_sec_point','POINTING AT ITEMS & CHESTS'),
  {widgetType='checkbox',id='afvr_v85_point_hand',label='Point at items and chests with your RIGHT hand (off = game default, from the head)',initialValue=data.point.hand~=false},
  section_end(),
  section('afvr_v94_sec_pointer','MENU & PC POINTER'),
  {widgetType='checkbox',id='afvr_v94_pointer_steady',label='Steady click: hold the cursor still while the trigger is squeezed',initialValue=data.pointer.steady~=false},
  {widgetType='slider_float',id='afvr_v94_pointer_smooth',label='Pointer smoothing (0 = off, 1 = strongest)',range={0,1},initialValue=data.pointer.smooth},
  section_end(),
  section('afvr_v94_sec_pc','IN-GAME PC'),
  {widgetType='text',label='At a PC the RIGHT stick is free: up / down scrolls the list under the pointer, a firm push left / right makes the screen smaller / bigger.'},
  {widgetType='checkbox',id='afvr_v342_pc_monitor',label='Giant monitor at the PC: the screen stands where the real one is and you stay where you are (off = the floating screen)',initialValue=data.pc.monitor~=false},
  {widgetType='text',id='afvr_v342_pc_monitor_status',label='Giant monitor: '..(data.pc.monitor~=false and 'on (its size is the PC screen size below; RIGHT stick left / right changes it)' or 'off')},
  {widgetType='slider_float',id='afvr_v343_pc_db_drop',label='Database terminals: giant monitor lower by (cm)',range={0,monitor_lib.DROP_MAX_CM},initialValue=monitor_lib.kind('ComputerTerminal_Database_C',data.pc).drop_cm},
  {widgetType='slider_float',id='afvr_v343_pc_db_bright',label='Database terminals: screen brightness (1 = as the game draws it)',range={monitor_lib.BRIGHT_MIN,1},initialValue=monitor_lib.kind('ComputerTerminal_Database_C',data.pc).bright},
  {widgetType='checkbox',id='afvr_v94_pc_zoom_on',label='Bigger screen while a PC is open (your normal menu size comes back when it closes)',initialValue=data.pc.zoom_enabled~=false},
  {widgetType='slider_float',id='afvr_v94_pc_zoom',label='PC screen size (1 = same as other menus)',range={pc_lib.ZOOM_MIN,pc_lib.ZOOM_MAX},initialValue=data.pc.zoom},
  {widgetType='checkbox',id='afvr_v94_pc_scroll',label='RIGHT stick up / down scrolls',initialValue=data.pc.scroll~=false},
  {widgetType='checkbox',id='afvr_v94_pc_zoom_stick',label='RIGHT stick left / right resizes',initialValue=data.pc.zoom_stick~=false},
  {widgetType='checkbox',id='afvr_v103_ui_place',label='Menus, chests and PCs stay in the room in front of you (off = stuck to the face)',initialValue=data.ui_place.enabled~=false},
  {widgetType='text',id='afvr_v103_ui_status',label='No menu open'},
  {widgetType='checkbox',id='afvr_v97_pc_still',label='Hold the world still at a PC (pauses controller aim while it is open)',initialValue=data.pc.still_view~=false},
  {widgetType='text',id='afvr_v94_pc_status',label='No PC open'},
  section_end(),
  section('afvr_v102_sec_kb','KEYBOARD'),
  {widgetType='text',label='A keyboard panel that opens beside your LEFT hand and stays in the room. Push an index fingertip through a key to type it; hold "del" to keep deleting. If the picture is sideways or mirrored, fix it with the two controls at the bottom.'},
  {widgetType='checkbox',id='afvr_v102_kb_on',label='Keyboard comes up by itself when a text field is selected',initialValue=data.keyboard.enabled~=false},
  {widgetType='slider_float',id='afvr_v102_kb_tilt',label='Tilt toward your face (0 = flat like a table, 90 = upright)',range={0,90},initialValue=data.keyboard.tilt},
  {widgetType='slider_float',id='afvr_v102_kb_size',label='Size (also: both triggers, pull the hands apart)',range={0.6,2.2},initialValue=data.keyboard.size},
  {widgetType='slider_int',id='afvr_v102_kb_turn',label='Turn the picture (quarter turns)',range={0,3},initialValue=data.keyboard.turn},
  {widgetType='checkbox',id='afvr_v102_kb_mirror',label='Mirror the picture',initialValue=data.keyboard.mirror==true},
  {widgetType='text',id='afvr_v102_kb_status',label='Keyboard hidden'},
  section_end(),
  section('afvr_v95_sec_weapon','WEAPON EFFECTS'),
  {widgetType='text',label='The game keeps its own hidden copy of the gun; shots, beams and effects come from it. On = it sits exactly on the gun you see. Off = as before V95 (it drifts away).'},
  {widgetType='checkbox',id='afvr_v95_exact_hidden_gun',label='Game gun follows the visible gun exactly',initialValue=data.weapon.exact_hidden_gun~=false},
  {widgetType='checkbox',id='afvr_v97_laser_beam',label='Laser beam drawn from the barrel (off = the game\'s own beam)',initialValue=data.weapon.laser_beam~=false},
  {widgetType='slider_float',id='afvr_v97_laser_thickness',label='Laser beam thickness (cm)',range={0.2,8},initialValue=data.weapon.laser_thickness},
  {widgetType='checkbox',id='afvr_v101_melee_wall',label='Melee weapons feel walls (buzz, and a touch can hit)',initialValue=data.weapon.melee_wall~=false},
  {widgetType='checkbox',id='afvr_v139_melee_wall_move',label='Old style: the weapon stops and slides at walls (moves in your hand)',initialValue=data.weapon.melee_wall_move==true},
  {widgetType='checkbox',id='afvr_v101_melee_wall_buzz',label='Buzz the hand when a melee weapon touches a wall',initialValue=data.weapon.melee_wall_buzz~=false},
  {widgetType='checkbox',id='afvr_v98_laser_game_effect',label='Try the game\'s own beam effect at the barrel instead of the line (experimental)',initialValue=data.weapon.laser_game_effect==true},
  section_end(),
  section('afvr_v98_sec_scope','SCOPES'),
  {widgetType='text',label='Bring the back of the scope to your eye. The picture comes on when the lens is close to your eye, and while the game\'s aim button is held. The values marked "this weapon" belong to the weapon in your hand.'},
  {widgetType='checkbox',id='afvr_v98_scope_on',label='Working scopes',initialValue=data.scope.enabled~=false},
  {widgetType='text',id='afvr_v98_scope_status',label='No scoped weapon held'},
  {widgetType='checkbox',id='afvr_v98_scope_this',label='This weapon has a scope',initialValue=false},
  {widgetType='slider_float',id='afvr_v98_scope_mag',label='Magnification (this weapon)',range={scope_lib.MAG_MIN,scope_lib.MAG_MAX},initialValue=scope_lib.LEARNED_MAG},
  {widgetType='checkbox',id='afvr_v235_seated',label='Picture sits in the gun\'s own scope (sniper, rail rifle, Gatekeeper rifle, magbow, upgraded crossbow). Off = the floating lens',initialValue=data.scope.seated~=false},
  {widgetType='slider_float',id='afvr_v235_seat_size',label='In the gun\'s scope: picture size (1 = the real eyepiece)',range={scope_lib.SEAT_SIZE_MIN,scope_lib.SEAT_SIZE_MAX},initialValue=tonumber(data.scope.seat_size) or 1},
  {widgetType='slider_float',id='afvr_v236_seat_reach',label='In the gun\'s scope: comes on with your head this far behind the eyepiece (cm)',range={15,80},initialValue=tonumber(data.scope.seat_reach) or scope_lib.SEAT_REACH_CM},
  {widgetType='slider_float',id='afvr_v236_seat_off_axis',label='In the gun\'s scope: and at most this far off the scope\'s line (cm)',range={3,25},initialValue=tonumber(data.scope.seat_off_axis) or scope_lib.SEAT_OFF_AXIS_CM},
  {widgetType='slider_float',id='afvr_v266_seat_below',label='In the gun\'s scope: comes on when the scope is at most this far BELOW your eye (cm; smaller = lift the gun higher)',range={4,30},initialValue=tonumber(data.scope.seat_below) or scope_lib.SEAT_BELOW_CM},
  {widgetType='checkbox',id='afvr_v238_steady',label='In the gun\'s scope: shots go dead centre (the game is told its scope is up: no spread, no scope sway)',initialValue=data.scope.steady~=false},
  {widgetType='checkbox',id='afvr_v236_seat_true_aim',label='In the gun\'s scope: the middle of the picture is where the bullet lands',initialValue=data.scope.seat_true_aim~=false},
  {widgetType='slider_float',id='afvr_v235_seat_forward',label='In the gun\'s scope: forward (+) / back (-), cm (this weapon)',range={-10,10},initialValue=0},
  {widgetType='slider_float',id='afvr_v235_seat_up',label='In the gun\'s scope: up (+) / down (-), cm (this weapon)',range={-10,10},initialValue=0},
  {widgetType='slider_float',id='afvr_v235_seat_right',label='In the gun\'s scope: right (+) / left (-), cm (this weapon)',range={-10,10},initialValue=0},
  {widgetType='slider_float',id='afvr_v98_scope_forward',label='Lens forward (+) / back (-), cm (this weapon)',range={-40,40},initialValue=0},
  {widgetType='slider_float',id='afvr_v98_scope_up',label='Lens up (+) / down (-), cm (this weapon)',range={-15,25},initialValue=0},
  {widgetType='slider_float',id='afvr_v98_scope_right',label='Lens right (+) / left (-), cm (this weapon)',range={-15,15},initialValue=0},
  {widgetType='slider_float',id='afvr_v98_scope_lens',label='Lens size (cm)',range={2,12},initialValue=data.scope.lens},
  {widgetType='slider_float',id='afvr_v98_scope_near',label='Comes on when the eye is this close (cm)',range={8,80},initialValue=data.scope.near},
  {widgetType='slider_float',id='afvr_v98_scope_brightness',label='Picture brightness',range={0.2,8},initialValue=data.scope.brightness},
  {widgetType='checkbox',id='afvr_v246_scope_game_reticle',label='The gun\'s own reticle and scope tint from the game (makes the picture smaller and darker)',initialValue=data.scope.game_reticle==true},
  {widgetType='checkbox',id='afvr_v98_scope_crosshair',label='Crosshair on the lens (guns without their own reticle)',initialValue=data.scope.crosshair~=false},
  {widgetType='checkbox',id='afvr_v98_scope_aim_button',label='Also on while the game\'s aim button is held',initialValue=data.scope.aim_button~=false},
  {widgetType='combo',id='afvr_v98_scope_turn',label='If the picture is turned',selections={'Upright as it is','Turn a quarter','Turn upside down','Turn three quarters'},initialValue=(data.scope.turn or 0)+1,width=220},
  {widgetType='checkbox',id='afvr_v98_scope_mirror',label='If the picture is mirrored: flip it',initialValue=data.scope.mirror==true},
  section_end(),
  section('afvr_v94_sec_tracking','CONTROLLER TRACKING'),
  {widgetType='text',label='If the headset software takes focus from the game, the controllers stop being tracked and the hands freeze. The mod logs it and hands keyboard focus back to the game.'},
  {widgetType='text',id='afvr_v94_tracking_status',label='Controllers tracked'},
  {widgetType='text',label='Buttons: if the game stops getting your buttons while your hands still move, the mod logs it and hands keyboard focus back to the game.'},
  {widgetType='text',id='afvr_v307_input_status',label='Buttons reach the game'},
  section_end(),
 }},
 {panelLabel='Dev only - Abiotic VR - Body, Arms & Suits',id='Abiotic VR - Body, Arms & Suits',layout={
  {widgetType='checkbox',id='afvr_v86_body',label='Show my body (experimental; off = hands only, exactly as before)',initialValue=data.body.enabled==true},
  {widgetType='text',id='afvr_v86_body_status',label='Off'},
  section('afvr_v93_sec_body','BODY'),
  {widgetType='text',label='Your own body and worn gear with no head (your VR hands stay). Helmets are never drawn.'},
  {widgetType='slider_float',id='afvr_v86_body_back',label='Body distance behind the view (cm)',range={0,body_lib.MAX_BACK_CM},initialValue=data.body.back},
  {widgetType='checkbox',id='afvr_v89_body_follow',label='Body faces where I look (off = turns with the right hand, as before)',initialValue=data.body.follow_head~=false},
  {widgetType='combo',id='afvr_v88_body_cut',label='Body ends at (normal clothes)',selections=body_lib.CUTS,initialValue=data.body.cut,width=220},
  {widgetType='combo',id='afvr_v88_body_cut_suit',label='Body ends at (full suit on, arms off)',selections=body_lib.CUTS,initialValue=data.body.cut_suit,width=220},
  section_end(),
  section('afvr_v93_sec_arms','ARMS & ELBOWS'),
  {widgetType='checkbox',id='afvr_v89_body_arms',label='Experimental: arms and elbows that follow my hands',initialValue=data.body.arms==true},
  {widgetType='slider_float',id='afvr_v90_arm_length',label='Arm length (1 = the character\'s own, short for most players)',range={0.9,1.6},initialValue=data.body.arm_length},
  {widgetType='slider_float',id='afvr_v90_elbow_wrist',label='Hand turns the elbow (0 = off)',range={0,1},initialValue=data.body.elbow_wrist},
  {widgetType='checkbox',id='afvr_v204_flow_wrist',label='Flowing wrists: the sleeve bends and turns into your hand (off = the older look)',initialValue=data.body.flow_wrist~=false},
  {widgetType='slider_float',id='afvr_v212_flow_turn',label='Flowing wrists: turn the sleeve round on the hand (degrees; 0 = as the body model is built)',range={-180,180},initialValue=tonumber(data.body.flow_turn) or 0},
  {widgetType='checkbox',id='afvr_v142_sleeve_auto',label='Smooth wrists: the sleeve learns its resting turn and follows the wrist',initialValue=data.body.sleeve_auto~=false},
  {widgetType='slider_float',id='afvr_v142_sleeve_auto_amount',label='Smooth wrists: how much the sleeve turns with the wrist',range={0,1},initialValue=data.body.sleeve_auto_amount or 0.85},
  {widgetType='checkbox',id='afvr_v284_clean_wrist',label='Clean wrists: the sleeve\'s cuff keeps its own shape round your hand (long sleeves; off = the older wrist)',initialValue=data.body.clean_wrist~=false},
  {widgetType='slider_float',id='afvr_v183_wrist_width',label='Wrist width where the sleeve meets the hand (1 = flush with the arm, 0 = old pinched look)',range={0,1.3},initialValue=data.body.wrist_width or 1},
  {widgetType='slider_float',id='afvr_v90_sleeve_twist',label='Sleeve turns with the wrist, manual (used when smooth wrists is off)',range={0,1},initialValue=data.body.sleeve_twist},
  {widgetType='slider_float',id='afvr_v90_sleeve_offset',label='Sleeve resting turn (degrees; use if the cuff sits rotated)',range={-180,180},initialValue=data.body.sleeve_twist_offset},
  {widgetType='slider_float',id='afvr_v92_watch_lift',label='Watch: height over your sleeve (cm) - remembered for each outfit you wear',range={0,10},initialValue=data.body.watch_lift},
  section_end(),
  section('afvr_v93_sec_hood','SUIT HOOD (worn on my head)'),
  {widgetType='text',label='Every full suit (hazmat, bee suit and the rest) gets this view. Separate helmets are not shown.'},
  {widgetType='slider_float',id='afvr_v90_helmet',label='Suit hood: size (0 = none)',range={0,2},initialValue=data.body.helmet},
  {widgetType='slider_float',id='afvr_v91_helmet_forward',label='Suit hood: forward (+) or back (cm)',range={-25,25},initialValue=data.body.helmet_forward},
  {widgetType='slider_float',id='afvr_v91_helmet_up',label='Suit hood: up (+) or down (cm)',range={-25,25},initialValue=data.body.helmet_up},
  {widgetType='checkbox',id='afvr_v98_no_hood',label='The suit I am wearing: no hood (I cannot see through it)',initialValue=false},
  section_end(),
 }}}
 -- V101: scopes are paused at the player's request: their menu section is
 -- taken out and nothing of them runs (M.SCOPES=true brings them back).
 for _,gone in ipairs({(not M.SCOPES) and 'afvr_v98_sec_scope' or false,(not M.KEYBOARD) and 'afvr_v102_sec_kb' or false}) do
  if gone then
   for _,page in ipairs(pages) do
    local from,to=nil,nil
    for i,row in ipairs(page.layout) do
     if row.id==gone then from=i elseif from and not to and row.widgetType=='tree_pop' then to=i end
    end
    if from and to then for _=from,to do table.remove(page.layout,from) end end
   end
  end
 end
 config.create(pages)
 config.onUpdate('afvr_v80_capture',function() support:capture(false) end)
 config.onUpdate('afvr_v80_family',function() support:capture(true) end)
 config.onUpdate('afvr_v80_clear',function() support:clear() end)
 config.onCreateOrUpdate('afvr_v80_support',function(v) data.support.enabled=v==true;if not v then support:release('disabled') end;save() end)
 config.onCreateOrUpdate('afvr_v248_game_left',function(v) data.support.game_pose=v==true;support:release('left hand place changed');save() end)
 config.onCreateOrUpdate('afvr_v82_support_steady',function(v) data.support.stabilise=v==true;save() end)
 config.onCreateOrUpdate('afvr_v83_steady_speed',function(v) data.support.steady_speed=math.max(3,math.min(15,tonumber(v) or 7));save() end)
 config.onCreateOrUpdate('afvr_v83_two_point',function(v) data.support.two_point=v==true;save() end)
 config.onCreateOrUpdate('afvr_v81_support_melee',function(v) data.support.melee=v==true;save() end)
 config.onCreateOrUpdate('afvr_v294_melee_line',function(v) data.support.melee_line=v==true;save() end)
 config.onCreateOrUpdate('afvr_v294_windup',function(v) data.support.windup=v==true;shared.afvr_windup=v==true;save() end)
 config.onCreateOrUpdate('afvr_v85_point_hand',function(v) data.point.hand=v==true;save() end)
 config.onCreateOrUpdate('afvr_v94_pointer_steady',function(v) data.pointer.steady=v==true;apply_pointer_filter();save() end)
 config.onCreateOrUpdate('afvr_v94_pointer_smooth',function(v) data.pointer.smooth=math.max(0,math.min(1,tonumber(v) or 0.5));apply_pointer_filter();pcall(config.setValue,'afvr_v225_smooth',data.pointer.smooth,true);save() end)
 -- V109: "the cursor may be too smooth": a setting above 0.3 (1.0 = a sixth of
 -- a second behind the hand) is brought down once; the slider still works.
 if data.pointer.version~=109 then
  data.pointer.version=109
  if (tonumber(data.pointer.smooth) or 0.6)>0.3 then
   d.log('POINTER: smoothing '..tostring(data.pointer.smooth)..' -> 0.3 (once)')
   data.pointer.smooth=0.3;pcall(config.setValue,'afvr_v94_pointer_smooth',0.3);apply_pointer_filter()
  end
  save()
 end
 -- V225: "all my hand jitters come through". The smoothing now follows how the
 -- hand moves (libs/abiotic_pointer_filter), so it takes shake out without
 -- the lag that led to V109. A setting under 0.5 is brought up to 0.5 once.
 if data.pointer.v225~=true then
  data.pointer.v225=true
  if (tonumber(data.pointer.smooth) or 0.5)<0.5 then
   d.log('POINTER: smoothing '..tostring(data.pointer.smooth)..' -> 0.5 (once, new shake filter)')
   data.pointer.smooth=0.5;pcall(config.setValue,'afvr_v94_pointer_smooth',0.5,true);pcall(config.setValue,'afvr_v225_smooth',0.5,true);apply_pointer_filter()
  end
  save()
 end
 config.onCreateOrUpdate('afvr_v342_pc_monitor',function(v)
  data.pc.monitor=v==true;save()
  -- switched on by hand: tried again even if it was given up earlier this session
  if v==true then v104.failed=nil end
  shared.afvr_pc_monitor=v104.wanted()
  pcall(function() config.setLabel('afvr_v342_pc_monitor_status','Giant monitor: '..(v==true and 'on (from the next PC you open)' or 'off (from the next PC you open)')) end)
 end)
 -- V343: the two database terminal sliders act at once on an open terminal
 config.onCreateOrUpdate('afvr_v343_pc_db_drop',function(v) data.pc.monitor_database_drop_cm=math.max(0,math.min(monitor_lib.DROP_MAX_CM,tonumber(v) or 20));save();local m=v104.m;if m and m.stage=='on' then pcall(v104.apply,m) end end)
 config.onCreateOrUpdate('afvr_v343_pc_db_bright',function(v) data.pc.monitor_database_bright=math.max(monitor_lib.BRIGHT_MIN,math.min(1,tonumber(v) or 0.5));save();local m=v104.m;if m and m.stage=='on' then pcall(v104.apply,m) end end)
 config.onCreateOrUpdate('afvr_v94_pc_zoom_on',function(v) data.pc.zoom_enabled=v==true;save() end)
 config.onCreateOrUpdate('afvr_v94_pc_zoom',function(v) data.pc.zoom=math.max(pc_lib.ZOOM_MIN,math.min(pc_lib.ZOOM_MAX,tonumber(v) or 1.5));save() end)
 config.onCreateOrUpdate('afvr_v94_pc_scroll',function(v) data.pc.scroll=v==true;save() end)
 config.onCreateOrUpdate('afvr_v94_pc_zoom_stick',function(v) data.pc.zoom_stick=v==true;save() end)
 config.onCreateOrUpdate('afvr_v103_ui_place',function(v) data.ui_place.enabled=v==true;save() end)
 config.onCreateOrUpdate('afvr_v102_kb_on',function(v) data.keyboard.enabled=v==true;save() end)
 for id,key in pairs({afvr_v102_kb_tilt='tilt',afvr_v102_kb_size='size',afvr_v102_kb_turn='turn'}) do
  config.onUpdate(id,function(v) data.keyboard[key]=tonumber(v) or data.keyboard[key];save();pcall(keyboard.place,keyboard) end)
 end
 config.onUpdate('afvr_v102_kb_mirror',function(v) data.keyboard.mirror=v==true;save();pcall(keyboard.place,keyboard) end)
 config.onCreateOrUpdate('afvr_v97_pc_still',function(v)
  data.pc.still_view=v==true;save()
  -- Switched while a PC is open: act at once.
  if v94.pc_open then if v==true then pc_view:opened() else pc_view:closed('switched off') end end
 end)
 config.onCreateOrUpdate('afvr_v101_melee_wall',function(v) data.weapon.melee_wall=v==true;save() end)
 config.onCreateOrUpdate('afvr_v139_melee_wall_move',function(v) data.weapon.melee_wall_move=v==true;save() end)
 config.onCreateOrUpdate('afvr_v102_melee_wall_fx',function(v) data.weapon.melee_wall_fx=v==true;save() end)
 config.onCreateOrUpdate('afvr_v101_melee_wall_buzz',function(v) data.weapon.melee_wall_buzz=v==true;save() end)
 config.onCreateOrUpdate('afvr_v97_laser_beam',function(v) data.weapon.laser_beam=v==true;save() end)
 config.onCreateOrUpdate('afvr_v97_laser_thickness',function(v) data.weapon.laser_thickness=math.max(0.2,math.min(8,tonumber(v) or beam_lib.DEFAULT_THICKNESS));save() end)
 config.onCreateOrUpdate('afvr_v98_laser_game_effect',function(v) data.weapon.laser_game_effect=v==true;save() end)
 -- Scopes. The four "this weapon" controls write to the weapon in the hand.
 config.onCreateOrUpdate('afvr_v98_scope_on',function(v) data.scope.enabled=v==true;save() end)
 local function scope_weapon(change)
  local key=v98.key
  if not key then return end
  local entry=scope:entry(key,true)
  change(entry)
  save()
 end
 config.onUpdate('afvr_v98_scope_this',function(v) scope_weapon(function(w) w.scoped=v==true end) end)
 config.onUpdate('afvr_v98_scope_mag',function(v) scope_weapon(function(w) w.magnification=math.max(scope_lib.MAG_MIN,math.min(scope_lib.MAG_MAX,tonumber(v) or scope_lib.LEARNED_MAG)) end) end)
 config.onCreateOrUpdate('afvr_v235_seated',function(v) data.scope.seated=v==true;save() end)
 config.onCreateOrUpdate('afvr_v235_seat_size',function(v) data.scope.seat_size=math.max(scope_lib.SEAT_SIZE_MIN,math.min(scope_lib.SEAT_SIZE_MAX,tonumber(v) or 1));save() end)
 config.onCreateOrUpdate('afvr_v236_seat_reach',function(v) data.scope.seat_reach=math.max(15,math.min(80,tonumber(v) or scope_lib.SEAT_REACH_CM));save() end)
 config.onCreateOrUpdate('afvr_v236_seat_off_axis',function(v) data.scope.seat_off_axis=math.max(3,math.min(25,tonumber(v) or scope_lib.SEAT_OFF_AXIS_CM));save() end)
 config.onCreateOrUpdate('afvr_v266_seat_below',function(v) data.scope.seat_below=math.max(4,math.min(30,tonumber(v) or scope_lib.SEAT_BELOW_CM));save() end)
 config.onCreateOrUpdate('afvr_v238_steady',function(v) data.scope.steady=v==true;save() end)
 config.onCreateOrUpdate('afvr_v236_seat_true_aim',function(v) data.scope.seat_true_aim=v==true;save() end)
 config.onUpdate('afvr_v235_seat_forward',function(v) scope_weapon(function(w) w.seat_forward=math.max(-10,math.min(10,tonumber(v) or 0)) end) end)
 config.onUpdate('afvr_v235_seat_up',function(v) scope_weapon(function(w) w.seat_up=math.max(-10,math.min(10,tonumber(v) or 0)) end) end)
 config.onUpdate('afvr_v235_seat_right',function(v) scope_weapon(function(w) w.seat_right=math.max(-10,math.min(10,tonumber(v) or 0)) end) end)
 config.onUpdate('afvr_v98_scope_forward',function(v) scope_weapon(function(w) w.forward=math.max(-40,math.min(40,tonumber(v) or 0)) end) end)
 config.onUpdate('afvr_v98_scope_up',function(v) scope_weapon(function(w) w.up=math.max(-15,math.min(25,tonumber(v) or 0)) end) end)
 config.onUpdate('afvr_v98_scope_right',function(v) scope_weapon(function(w) w.right=math.max(-15,math.min(15,tonumber(v) or 0)) end) end)
 config.onCreateOrUpdate('afvr_v98_scope_lens',function(v) data.scope.lens=math.max(2,math.min(12,tonumber(v) or 5));save() end)
 config.onCreateOrUpdate('afvr_v98_scope_near',function(v) data.scope.near=math.max(8,math.min(80,tonumber(v) or 35));save() end)
 config.onCreateOrUpdate('afvr_v98_scope_brightness',function(v) data.scope.brightness=math.max(0.2,math.min(8,tonumber(v) or 2));save() end)
 config.onCreateOrUpdate('afvr_v98_scope_crosshair',function(v) data.scope.crosshair=v==true;save() end)
 config.onCreateOrUpdate('afvr_v246_scope_game_reticle',function(v) data.scope.game_reticle=v==true;data.scope.game_reticle_broken=nil;save() end)
 config.onCreateOrUpdate('afvr_v98_scope_aim_button',function(v) data.scope.aim_button=v==true;save() end)
 config.onCreateOrUpdate('afvr_v98_scope_turn',function(v) data.scope.turn=math.max(0,math.min(3,math.floor(tonumber(v) or 1)-1));save() end)
 config.onCreateOrUpdate('afvr_v98_scope_mirror',function(v) data.scope.mirror=v==true;save() end)
 -- (V319: the input fix is always on; its switch is gone)
 config.onCreateOrUpdate('afvr_v95_exact_hidden_gun',function(v)
  data.weapon.exact_hidden_gun=v==true;S.v95_socket_space=v==true and 2 or 1;save()
  d.log('FIRE ORIGIN: hidden gun socket space = '..tostring(S.v95_socket_space)..(v==true and ' (exact, relative to the gun)' or ' (as before V95, relative to the character)'))
 end)
 for id,handler in pairs(start_handlers) do config.onUpdate(id,handler) end
 -- V344: the two boxes show what is in force (the switch file may be newer than the saved page)
 pcall(function()
  local build=require('libs/abiotic_build')
  config.setValue('afvr_v344_detailed_log',build.switches.detailed==true,true)
  config.setValue('afvr_v344_show_advanced',build.switches.advanced==true,true)
  config.setValue('afvr_v346_left_handed',build.switches.left==true,true) -- V346
 end)
 -- V251: a change of the setting itself also moves its box on the Performance tab (no callback: no loop)
 for _,pair in ipairs(perf_pairs) do
  config.onUpdate(pair.target,function(v) pcall(config.setValue,pair.id,v==true,true) end)
 end
 config.onCreateOrUpdate('afvr_v86_body',function(v) data.body.enabled=v==true;save() end)
 config.onCreateOrUpdate('afvr_v89_body_follow',function(v) data.body.follow_head=v==true;save() end)
 config.onCreateOrUpdate('afvr_v89_body_arms',function(v) data.body.arms=v==true;save() end)
 local function body_number(id,key,low,high,default)
  config.onCreateOrUpdate(id,function(v) data.body[key]=math.max(low,math.min(high,tonumber(v) or default));save() end)
 end
 body_number('afvr_v90_arm_length','arm_length',0.9,1.6,1.2)
 body_number('afvr_v90_elbow_wrist','elbow_wrist',0,1,0.35)
 body_number('afvr_v90_sleeve_twist','sleeve_twist',0,1,0.7)
 body_number('afvr_v142_sleeve_auto_amount','sleeve_auto_amount',0,1,0.85)
 body_number('afvr_v183_wrist_width','wrist_width',0,1.3,1)
 config.onCreateOrUpdate('afvr_v142_sleeve_auto',function(v) data.body.sleeve_auto=v==true;save() end)
 config.onCreateOrUpdate('afvr_v204_flow_wrist',function(v) data.body.flow_wrist=v==true;save() end)
 config.onCreateOrUpdate('afvr_v284_clean_wrist',function(v) data.body.clean_wrist=v==true;save() end)
 config.onCreateOrUpdate('afvr_v212_flow_turn',function(v) data.body.flow_turn=tonumber(v) or 0;save() end)
 body_number('afvr_v90_sleeve_offset','sleeve_twist_offset',-180,180,0)
 body_number('afvr_v90_helmet','helmet',0,2,1.15)
 -- V299: the watch height is kept for each outfit (what is drawn over the left wrist), so
 -- it can rest on a thin sleeve and on thick armour alike instead of floating over both.
 -- An outfit with no height of its own uses the general one (the value before V299).
 config.onCreateOrUpdate('afvr_v92_watch_lift',function(v)
  v=math.max(0,math.min(10,tonumber(v) or 2.5))
  -- With no outfit known (start-up, arms not drawn) nothing is written: the slider's own
  -- remembered value may belong to the outfit worn last time.
  local outfit=body and body.outfit
  if not outfit then return end
  data.body.watch_lifts=type(data.body.watch_lifts)=='table' and data.body.watch_lifts or {}
  local now=tonumber(data.body.watch_lifts[outfit]) or tonumber(data.body.watch_lift) or 2.5
  if math.abs(now-v)<0.005 then return end
  data.body.watch_lifts[outfit]=v
  d.log(string.format('WATCH HEIGHT | %.1f cm kept for this outfit | %s',v,outfit))
  save()
 end)
 body_number('afvr_v91_helmet_forward','helmet_forward',-25,25,0)
 body_number('afvr_v91_helmet_up','helmet_up',-25,25,0)
 config.onUpdate('afvr_v98_no_hood',function(v)
  local name=M.suit_name(body.suit_asset)
  if name=='' then return end
  data.body.no_hood=type(data.body.no_hood)=='table' and data.body.no_hood or {}
  data.body.no_hood[name]=v==true;save()
  d.log('BODY HELMET: hood '..(v==true and 'not shown' or 'shown')..' for '..name..' (player\'s choice)')
 end)
 config.onCreateOrUpdate('afvr_v88_body_cut',function(v) data.body.cut=math.max(1,math.min(3,math.floor(tonumber(v) or 1)));save() end)
 config.onCreateOrUpdate('afvr_v88_body_cut_suit',function(v) data.body.cut_suit=math.max(1,math.min(3,math.floor(tonumber(v) or 3)));save() end)
 config.onCreateOrUpdate('afvr_v86_body_back',function(v) data.body.back=math.max(0,math.min(body_lib.MAX_BACK_CM,tonumber(v) or 12));save() end)
 config.onCreateOrUpdate('afvr_v80_radius',function(v) data.support.radius=math.max(4,math.min(14,tonumber(v) or 9));save() end)
 M.frame_no=0
 d.callbacks.on_post_engine_tick(function(_,dt)
  M.frame_no=M.frame_no+1
  -- V254: the whole of this callback is timed for the monitor's total (the profiler
  -- script does not see post-tick callbacks, so it was left out of the mod's total)
  local whole=M.perf.on and os.clock() or nil
  M.post_body(dt)
  if whole then M.perf:add('script:runtime (body, menus, tablet, shield, scopes), post_engine_tick',os.clock()-whole) end
 end)
 function M.post_body(dt)
  pcall(v256.frame)
  do local ok,err=pcall(v266.drive_check,os.clock());if not ok and not v266.drive_err then v266.drive_err=true;d.log('VEHICLE DRIVE: stopped | '..tostring(err)) end end
  -- V271: the steering wheel is removed (asked for: drive with the thumbstick). v266.frame is
  -- not run any more: nothing is built, no grip is kept from the game, the stick is never
  -- replaced. A wheel left over from before is taken away once.
  -- V332: steering with your hands on the game's own wheel (v266.frame, reworked: nothing is
  -- drawn, the place is the wheel you see). Its own error switches it off for the session.
  if not v266.frame_err then
   local ok,err=pcall(v266.frame,dt)
   if not ok then
    v266.frame_err=true;shared.afvr_wheel=nil
    pcall(v266.release_all)
    d.log('VEHICLE WHEEL: stopped for this session | '..tostring(err))
   end
  end
  do local ok,err=pcall(v266.roomscale_pause,os.clock());if not ok and not v266.rs_err then v266.rs_err=true;d.log('VEHICLE ROOMSCALE: stopped | '..tostring(err)) end end
  -- V336: the view turns with the vehicle (its own error switches it off for the session)
  if not v266.fol_err then
   local ok,err=pcall(v266.follow)
   if not ok then v266.fol_err=true;v266.fol=nil;d.log('VEHICLE VIEW: stopped for this session | '..tostring(err)) end
  end
  pcall(v266.tv_study,os.clock())
  do local ok,err=pcall(v266.watch_frame,os.clock());if not ok and not v266.watch_err then v266.watch_err=true;d.log('WATCH CHECK: stopped | '..tostring(err)) end end
  pcall(v260.study)
  -- V251: the monitor's reading (every 2 s in the menu, every 30 s in the log); nothing while it is off
  if M.perf.on then
   if M.perf:frame(dt) then
    local lines=M.perf:lines(12)
    for i=1,M.PERF_ROWS do pcall(config.setLabel,'afvr_v251_mon_'..i,lines[i] or '') end
   end
   local line=M.perf:log_line()
   if line then d.log(line) end
  end
  redirect:frame_end()
  if body.on then
   local ok,why=M.tp('Body faces the way you face',body.frame,body,dt)
   if not ok and not body.frame_reported then body.frame_reported=true;d.log('BODY FACING frame failed: '..tostring(why)) end
  end
  elapsed=elapsed+(dt or 0);ui_elapsed=ui_elapsed+(dt or 0);report=report+(dt or 0)
  -- V94: PC stick controls every frame while a PC is open; tracking watch at 10 Hz.
  -- V103: menus stand in the room (before the PC block: a PC's aim pause waits for the line-up).
  do
   local ok,why=M.tp('Menus and tablet placed in the room',ui_place_frame)
   if not ok and not v103.reported then v103.reported=true;d.log('MENU PLACE frame failed: '..tostring(why)) end
  end
  local pc_open=S.pc_overlay_active==true
  local stick=V.pc_stick -- V96: filled by the core for every controller poll
  if pc_open~=v94.pc_open then
   v94.pc_open=pc_open
   if pc_open then
    if stick then stick:reset_stats() end
    pc:opened()
    keyboard:set_pc(true)
    if not ui_place:busy() then pc_view:opened() end
   else
    pc:closed('PC closed')
    keyboard:set_pc(false);v102.field=nil;v102.field_id=nil
    pc_view:closed('PC closed')
    -- What the RIGHT stick really sent while the PC was open.
    if stick and v96.stick_logs<12 then v96.stick_logs=v96.stick_logs+1;d.log('PC STICK | '..stick:stats()) end
   end
  end
  -- V342: the giant monitor at a PC (and your view kept on your own eyes at a terminal)
  do
   local ok,why=M.tp('PC: giant monitor',v104.step)
   if not ok then pcall(v104.fail,'an error: '..tostring(why)) end
  end
  if pc_open then
   pc_view:frame()
   if stick then
    local x,y=stick:take(os.clock())
    pc:frame(dt,x,y)
   else
    local fresh=(os.clock()-(tonumber(S.v94_pc_stick_at) or -10))<0.25
    pc:frame(dt,fresh and (tonumber(S.v94_pc_stick_x) or 0)/32767 or 0,fresh and (tonumber(S.v94_pc_stick_y) or 0)/32767 or 0)
   end
  end
  -- V97: the laser line is placed every frame while a laser weapon fires.
  if not v97.release_hooked then
   v97.release_hooked=true
   -- V261: the core says when the visible item is about to be removed
   shared.afvr_before_held_release=function()
    pcall(beam.held_release,beam)
    v97.laser.at=-10
   end
  end
  do
   local ok,why=M.tp('Laser weapon beam',beam.frame,beam)
   if not ok and not v97.beam_reported then v97.beam_reported=true;d.log('LASER BEAM frame failed: '..tostring(why)) end
  end
  -- V101: a melee weapon's tip rests on a wall instead of going through it.
  do
   local ok,why=M.tp('Melee: weapon stops at walls',wall.frame,wall,dt)
   if not ok and not v101.reported then v101.reported=true;d.log('MELEE WALL frame failed: '..tostring(why)) end
   -- V117: the live weapon tip and the last touch point, for aiming the game's melee swing
   if shared then
    local t=wall.key and wall.last_tip
    local g=wall.key and wall.last_grip
    shared.afvr_melee_tip=t and {X=t.X,Y=t.Y,Z=t.Z,at=os.clock(),base=g and {X=g.X,Y=g.Y,Z=g.Z} or nil,head=wall.last_head} or nil
    if wall.touch then shared.afvr_melee_touch={X=wall.touch.X,Y=wall.touch.Y,Z=wall.touch.Z,at=wall.touch_at,speed=wall.touch_speed} end
   end
  end
  -- V119: hands follow the game's hand animations.
  do
   local ok,why=M.tp('Hands play the game animations',live.frame,live)
   if not ok and not live.reported then live.reported=true;d.log('LIVE HANDS frame failed: '..tostring(why)) end
   -- V308: poses on empty hands (after the animations above: a hand they hold is left alone)
   ok,why=M.tp('Hand poses (empty hands)',M.poses.frame,dt)
   if not ok and not M.poses.reported then M.poses.reported=true;d.log('HAND POSES frame failed: '..tostring(why)) end
   -- V324: the trigger finger (after both: it pulls on top of what they set)
   ok,why=M.tp('Trigger finger',M.trigger.frame,dt)
   if not ok then
    M.trigger.errors=M.trigger.errors+1
    if M.trigger.errors<=3 then d.log('TRIGGER FINGER frame failed: '..tostring(why)) end
    pcall(M.trigger.drop,false)
   end
   ok,why=M.tp('Shield on the forearm',v120.gear_frame)
   if not ok and not v120.gear_reported then v120.gear_reported=true;d.log('SHIELD gear frame failed: '..tostring(why)) end
   ok,why=M.tp('Shield: blocking check',v120.shield_frame)
   pcall(M.gfx.frame) -- V205
   M.tp('Comfort vignette',M.comfort.frame) -- V345
   M.tp('Shield steps aside for the wrist HUD',v120.hud_peek)
   if not ok and not v120.reported then v120.reported=true;v120.up=false;d.log('SHIELD frame failed: '..tostring(why)) end
   ok,why=M.tp('Held item watch (game hold, jumps)',v120.jump_frame)
   if not ok and not v120.jump_reported then v120.jump_reported=true;d.log('HELD JUMP watch failed: '..tostring(why)) end
   -- V125: the full-arms copy is reverted at the player's request (double arms / hands);
   -- the normal hands and arms are kept. The code stays unused in libs/abiotic_flush_arms.lua.
  end
  -- V107: posture (crouch, seated, height), haptics and throws.
  do
   local ok,why=M.tp('Crouch, height and haptic feel',posture_feel_frame,dt,v103.menu or v94.pc_open)
   if not ok and not v107.reported then v107.reported=true;d.log('POSTURE / FEEL frame failed: '..tostring(why)) end
  end
  -- V102: a grabbed wrist HUD part copies the right hand.
  if wrist_place.active then
   local ok,why=pcall(wrist_place.frame,wrist_place,dt)
   if not ok then d.log('WRIST PLACE frame failed: '..tostring(why));pcall(wrist_place.cancel,wrist_place,'error') end
  end
  -- V102: the poke keyboard.
  do
   local ok,why=true,nil
   if M.KEYBOARD then ok,why=M.tp('Poke keyboard',keyboard_frame,dt) end
   if not ok and not v102.reported then v102.reported=true;d.log('KEYBOARD frame failed: '..tostring(why)) end
  end
  -- V108: spears point along the aim; a look for doubled held items.
  do
   local ok,why=true,nil
   if M.SPEAR then ok,why=M.tp('Spear aim',spear_frame) end
   if not ok and not v108.reported then v108.reported=true;d.log('SPEAR AIM frame failed: '..tostring(why)) end
  end
  -- V98: the scope's lens and camera follow the gun every frame.
  do
   local ok,why=true,nil
   if M.SCOPES then ok,why=M.tp('Scopes',scope.frame,scope) end
   if not ok and not v98.reported then v98.reported=true;d.log('SCOPE frame failed: '..tostring(why)) end
  end
  v94.watch_elapsed=v94.watch_elapsed+(dt or 0)
  if v94.watch_elapsed>=0.1 then
   local step=v94.watch_elapsed;v94.watch_elapsed=0
   local ok,why=M.tp('Tracking watch',watch.tick,watch,step)
   if not ok and not v94.watch_reported then v94.watch_reported=true;d.log('TRACKING watch failed: '..tostring(why)) end
   ok,why=M.tp('Input check (do the buttons reach the game)',reach.tick,reach,step)
   if not ok and not v94.reach_reported then v94.reach_reported=true;d.log('INPUT REACH check failed: '..tostring(why)) end
   pcall(v94.wrist_xyz_restore,os.clock())
   ok,why=M.tp('Chat box guard',v94.chat_guard,os.clock())
   if not ok and not v94.chat_reported then v94.chat_reported=true;d.log('CHAT BOX guard failed: '..tostring(why)) end
   -- V96, read only: body-drawn check (5 Hz).
   v96.drawn_elapsed=v96.drawn_elapsed+step
   if v96.drawn_elapsed>=0.2 then
    v96.drawn_elapsed=0
    ok,why=M.tp('Body drawn check',drawn_sample)
    if not ok and not v96.drawn_reported then v96.drawn_reported=true;d.log('BODY DRAWN CHECK failed: '..tostring(why)) end
   end
  end
  if v94.probe_due and os.clock()>=v94.probe_due then
   v94.probe_due=nil
   local ok,why=pcall(laser_probe)
   if not ok then d.log('LASER PROBE failed: '..tostring(why)) end
  end
  -- The hand is attached, not driven, so 30 Hz is enough to decide release.
  if elapsed>=(support.active and 1/30 or 1/15) then
   local step=elapsed;elapsed=0
   local started=os.clock()
   do local ok,err=pcall(v248.tick,os.clock());if not ok and not v248.err then v248.err=true;d.log('LEFT HAND GAME HOLD: reading failed | '..tostring(err)) end end
   local ok,why=pcall(support.update,support,step)
   -- V260: a soft tick in the left hand the moment it takes the foregrip
   local holding=support.active==true
   if holding and not v260.support_was and data.feel_ticks~=false then pcall(V.pulse_haptic,left,0.03,190.0,0.55,'other') end
   v260.support_was=holding
   if V.callback_cost then V.callback_cost:add('support',os.clock()-started) end
   if not ok then support:fault(why) end
  end
  if ui_elapsed>=.5 then
   ui_elapsed=0
   local ok,why=M.tp('Pointing help (twice a second)',redirect.tick,redirect,.5)
   if not ok and not redirect.reported then redirect.reported=true;d.log('POINT REDIRECT tick failed: '..tostring(why)) end
   ok,why=M.tp('Body, arms and suit upkeep (twice a second)',body.tick,body,.5)
   if not ok and not body.reported then body.reported=true;d.log('BODY VIEW tick failed: '..tostring(why)) end
   config.setLabel('afvr_v80_support_status',support.status)
   config.setLabel('afvr_v86_body_status',body.status)
   config.setLabel('afvr_v94_pc_status',pc.status)
   config.setLabel('afvr_v102_kb_status',keyboard.status)
   config.setLabel('afvr_v103_ui_status',ui_place.status)
   config.setLabel('afvr_v107_posture_status',posture.status)
   pcall(config.setLabel,'afvr_v181_share_status',tostring(shared.afvr_vr_share_status or ''))
   config.setLabel('afvr_v102_place_status',wrist_place.status)
   config.setLabel('afvr_v94_tracking_status',watch.status)
   pcall(config.setLabel,'afvr_v307_input_status',reach.status)
   config.setLabel('afvr_v98_scope_status',scope.status)
   -- The "no hood" tick shows the answer for the suit worn now.
   if body.suit_asset~=v98.suit_shown then
    v98.suit_shown=body.suit_asset
    pcall(config.setValue,'afvr_v98_no_hood',body.suit_asset~=nil and M.no_hood(data.body.no_hood,body.suit_asset),true)
   end
   -- V98: once more a moment after the main menu opened, when UEVR has its poses.
   if v98.recenter_at and os.clock()>=v98.recenter_at then
    v98.recenter_at=nil;pcall(vr.recenter_view);v103.mm_wait=nil
    -- V139: the main menu was placed BEFORE this recentre, against the old
    -- standing origin, so it ended up on the floor (log: y=-2.16). Place it
    -- again now, against the new one.
    if v103.menu and ui_place.phase~='idle' then
     pcall(function() ui_place:closed('placed again after the main-menu recentre');ui_place:opened() end)
     d.log('MENU PLACE: main menu placed again after the recentre')
    end
   end
  end
  if report>=30 and (watch.losses>0 or pc.sessions>0) then d.log(watch:report_line()) end
  if report>=30 and (reach.asked>0 or reach.off) then d.log(reach:report_line()) end
  if report>=30 and data.hand_poses~=false and (M.poses.changes>0 or M.poses.others_made>0) then d.log(M.poses.report_line()) end
  if report>=30 and body.on then d.log(drawn:report_line()) end
  if report>=30 and beam.shots>0 then d.log(beam:report_line()) end
  if report>=30 and hud.frames>0 then d.log(hud:report_line()) end
  if report>=30 and (feel.hits>0 or feel.beats>0 or feel.throws>0) then d.log(feel:report_line()) end
  if report>=30 and ui_place.placements>0 then d.log(ui_place:report_line()) end
  if report>=30 and keyboard.typed>0 then d.log(keyboard:report_line()) end
  if report>=30 and wall.contacts>0 then d.log('MELEE WALL | '..wall:stats()) end
  if report>=30 and live.starts>0 then d.log(live:report_line()) end
  if report>=30 and flush.frames>0 then d.log(string.format('FLUSH ARMS | frames=%d | avg_ms=%.2f | shoulder_slides=%d | failures=%d',flush.frames,flush.cost*1000/flush.frames,flush.slides or 0,flush.failures)) end
  if report>=30 and (v120.ups>0 or v120.jumps>0) then d.log(string.format('SHIELD / HELD | shield_raises=%d | game_blocking=%d of %d | held_item_jumps=%d',v120.ups,v120.game_yes,v120.game_yes+v120.game_no,v120.jumps)) end
  if report>=30 and (scope.key or scope.uses>0) then d.log(scope:report_line()) end
  if report>=30 and d.mouse and d.mouse.getFilter then pcall(function() local f=d.mouse.getFilter();if f and f.frames>0 then d.log(f:report_line()) end end) end
  if report>=30 then report=0;d.log(string.format('V83 CHECK | support=%s | engages=%d | steadied_engages=%d | releases=%d | finger_curls=%d | failures=%d | faults=%d | paused=%s | steady_mode_now=%s | turn_failures=%d | status=%s | saved_hand_weapon_xyz_writes=0',tostring(support.active~=nil),support.attaches,support.steadied,support.releases,support.finger_curls,support.failures,support.faults,tostring(support.faulted),tostring(steady.mode),steady.failures,tostring(support.status))) end
 end
 d.callbacks.on_xinput_get_state(function(_,pad_index,state)
  if not state or not state.Gamepad then return end
  -- V94: remember button presses (for the tracking log) and probe a laser
  -- weapon once, a moment after it is first fired.
  pcall(watch.buttons,watch,state.Gamepad.wButtons)
  -- V345: the sticks, for the comfort vignette (read only)
  if data.comfort.vignette==true then local ci=M.comfort.st.input;ci.lx,ci.ly,ci.rx=state.Gamepad.sThumbLX,state.Gamepad.sThumbLY,state.Gamepad.sThumbRX end
  local firing=(tonumber(state.Gamepad.bRightTrigger) or 0)>=128
  if firing and not v94.trigger_down and shared.afvr_laser_probe==true and v94.probes<3 and S.held_category=='ranged'
   and S.vr_pointer_active~=true and tostring(S.held_asset or ''):lower():find('laser',1,true) then
   v94.probe_due=v94.probe_due or (os.clock()+0.6)
  end
  v94.trigger_down=firing
  -- V252: the LEFT trigger carries the tilting tablet. Read from the untouched copy
  -- (other parts of the mod may have changed the state already), any controller slot.
  do
   -- V288: one value per controller slot, and the highest fresh one counts. A Steam Frame
   -- makes the game read a second slot (Steam's own gamepad, triggers at 0); read after the
   -- VR slot it used to overwrite the VR trigger with 0, and the copy other scripts keep is
   -- taken after this callback has already emptied the trigger: the tablet never felt it.
   local now_x=os.clock()
   local slots=v103.pad_slots
   if not slots then slots={};v103.pad_slots=slots end
   local key=tonumber(pad_index) or 0
   local slot=slots[key]
   if not slot then slot={};slots[key]=slot end
   slot.lt=tonumber(state.Gamepad.bLeftTrigger) or 0
   slot.rt=tonumber(state.Gamepad.bRightTrigger) or 0
   slot.at=now_x
   local lt,rtr=0,0
   for _,q in pairs(slots) do
    if now_x-q.at<=0.25 then
     if q.lt>lt then lt=q.lt end
     if q.rt>rtr then rtr=q.rt end
    end
   end
   -- V292: and the values taken before the menu pointer emptied its own trigger (core)
   local true_t=shared.afvr_true_triggers
   if true_t then
    for _,q in pairs(true_t) do
     if now_x-(q.at or -10)<=0.25 then
      if q.lt>lt then lt=q.lt end
      if q.rt>rtr then rtr=q.rt end
     end
    end
   end
   v103.lt_value=lt/255;v103.lt_at=now_x
   v103.rt_value=rtr/255;v103.rt_at=now_x
   shared.afvr_tablet_left_down=data.tablet.stretch~=false and lt>=140 and v103.grab_ok~=nil and v103.grab_ok()==true -- V292: the pointer then does not click with the RIGHT trigger
   if shared.afvr_tablet_stretch==true and not shared.afvr_in_vehicle then state.Gamepad.bRightTrigger=0 end
   -- V337: the keyboard: with the LEFT hand on it the LEFT trigger is its handle; while it is resized the RIGHT trigger is too
   if v103.kb_carry==true then shared.afvr_tablet_left_down=true end
   if (v103.kb_near==true or v103.kb_carry==true) and not shared.afvr_in_vehicle then state.Gamepad.bLeftTrigger=0 end
   if v103.kb_stretch==true and not shared.afvr_in_vehicle then state.Gamepad.bRightTrigger=0 end
   -- while the tilting tablet is up the game does not get the LEFT trigger (it is the tablet's handle)
   if v103.grab_ok and v103.grab_ok() and not shared.afvr_in_vehicle then state.Gamepad.bLeftTrigger=0 end
  end
  -- V120: shield raised -> hold the game's block (left trigger)
  if v120.up and not shared.afvr_in_vehicle then state.Gamepad.bLeftTrigger=255 end
  -- V125: for the manual reload script (its own file)
  shared.afvr_manual_reload=data.manual_reload~=false
  shared.afvr_bow_reload=data.bow_reload~=false -- V279
  shared.afvr_wrist_grab=data.wrist_grab==true -- V280: off unless switched on
  shared.afvr_flash_bright=tonumber(data.flash_bright) or 1 -- V279
  shared.afvr_menu_open=v103.menu==true or v94.pc_open==true or S.vr_pointer_active==true
  shared.afvr_support_active=support.active~=nil
  shared.afvrAlignMaterials=shared.afvrAlignMaterials or function(c) if V.aligned_item_materials then V.aligned_item_materials(c,nil,{0.30,0.32,0.35}) end end
  shared.afvrLeftAnchor=shared.afvrLeftAnchor or function() return V.ensure_left_shield_anchor and V.ensure_left_shield_anchor() or nil end
  shared.afvrScaleForParent=shared.afvrScaleForParent or function(w,p) return V.scale_for_parent and V.scale_for_parent(w,p) or nil end
  -- Read the physical LEFT grip action, independent of controller profile.
  -- No XInput bit is consumed or rebound.
  local down=false
  pcall(function()
   M.grip_handle=M.grip_handle or vr.get_action_handle('/actions/default/in/Grip')
   down=vr.is_action_active(M.grip_handle,AFVR_HANDS.left_source())==true
  end)
  shared.v80_hotbar_down=down
  if shared.v80_hotbar_down then support:release('hotbar') end
 end)
 d.callbacks.on_script_reset(function() pcall(v104.close,'script reset');pcall(other.drop_all,'script reset');pcall(flush.drop,'script reset');pcall(v120.put_back,'script reset');pcall(M.left_mount.drop,u);pcall(live.stop,live);pcall(hud.stop,hud,'script reset');pcall(posture.shutdown,posture);if v94.pc_open then v94.pc_open=false;pcall(pc.closed,pc,'script reset');pcall(pc_view.closed,pc_view,'script reset') end;pcall(beam.shutdown,beam);pcall(scope.shutdown,scope);pcall(menu_view.closed,menu_view,'script reset');pcall(menu_forward.shutdown,menu_forward);support:release('script reset');steady_end('script reset');S.v82_support_parent=nil;redirect:shutdown();body:shutdown();arms:shutdown();helmet:shutdown();if valid(head_anchor) and identity(head_anchor)==head_identity then pcall(V.v89_destroy_tracked,head_anchor) end;S.v92_watch_extra=nil end)
 d.log('V83 support grips ready | left_hand=rigid_attach | steady_aim='..tostring(steady.can_smooth)..' | two_point_aim_optional='..tostring(steady.can_two_point)..' | normal_aim_speed='..tostring(normal and normal.speed)..' | hand_pointing='..tostring(data.point.hand~=false)..' | body_view='..tostring(data.body.enabled==true))
 return {support=support,steady=steady,redirect=redirect,body=body,arms=arms,helmet=helmet,watch=watch,pc=pc,v94=v94,v96=v96,drawn=drawn,pc_view=pc_view,beam=beam,v97=v97,hand_frame=hand_frame,scope=scope,v98=v98}
end
return M
