-- Two-hand support grip: engagement logic only. Engine work is in the adapter.
-- V81: frozen foregrip pose, optional finger curl, session-only fault pause.
-- V82: the LEFT hand is attached rigidly to the weapon hand once (no bone is
-- moved, so nothing stretches) and, for long guns, the adapter steadies the
-- gun. This module decides when to engage and release.
-- V83: releases need the hand to stay away for a moment; steadying no longer
-- steers the gun toward the hand unless two-point aim is switched on.
local M={}
-- Long guns: supported by default.
local families={rifle=30,smg=22,shotgun=32,crossbow=24,heavy_energy=30,
 rocket_launcher=35,flamethrower=30,vacuum=28}
-- Melee: only when the player turns it on. Two-hand melee was removed earlier
-- because one-hand swinging felt better; keep that the default.
local melee={spear=38,hammer=30,sword=26,hatchet_axe=28,tech_blade=26}
M.MAX_FAULTS=3
M.GAME_RADIUS=12 -- V248: cm, engagement distance at the game's own left-hand spot
-- V83 release rules. In the V82 session 38 of 68 grabs ended on the 35 degree
-- rule within about a second, and brief tracking gaps ended others.
M.RELEASE_EXTRA=13    -- cm beyond the engagement distance before letting go
M.RELEASE_HOLD=0.25   -- seconds the hand must stay away; ignores brief swings
M.BREAK_ANGLE=60      -- two-point aim only: weapon hand vs the two-hand line
M.RADIAL_SLACK=16     -- two-point aim only: cm the hand may slide along the gun
M.MIN_HAND_GAP=10     -- two-point aim only: closer and the line is meaningless
-- V294 two-handed melee (the weapon follows both hands, so moving sideways opens no gap)
M.MELEE_SLACK=24      -- cm the LEFT hand may slide along the weapon before it lets go
M.MELEE_MIN_GAP=8     -- cm: hands closer than this let go
function M.distance(a,b)
 if not a or not b then return math.huge end
 return math.sqrt((a.X-b.X)^2+(a.Y-b.Y)^2+(a.Z-b.Z)^2)
end
function M.new(d,settings)
 local self={settings=settings or {},active=nil,candidate=nil,dwell=0,cooldown=0,
  attaches=0,releases=0,failures=0,faults=0,faulted=false,finger_curls=0,steadied=0,
  status='Waiting for a supported weapon'}
 local s=self.settings
 if s.enabled==nil then s.enabled=true end
 if s.melee==nil then s.melee=false end
 if s.stabilise==nil then s.stabilise=true end
 s.radius=math.max(4,math.min(14,tonumber(s.radius) or 9))
 s.exact=s.exact or {};s.family=s.family or {}
 function self:release(reason)
  local a=self.active;self.active=nil;self.dwell=0;self.candidate=nil
  if a then
   local ok,err=pcall(d.detach,a.baseline,a.context)
   if not ok then self.failures=self.failures+1;d.log('SUPPORT detach error: '..tostring(err)) end
   self.releases=self.releases+1;self.cooldown=.35
   d.log('SUPPORT RELEASE: '..tostring(reason))
  end
 end
 function self:profile(c)
  local length=families[c.family] or (s.melee==true and melee[c.family]) or nil
  local saved=s.exact[c.asset] or s.family[c.family]
  -- V248: where the game's own first-person left hand holds this gun, when read
  if s.game_pose~=false and d.game_known and not (saved and saved.enabled==false) and d.game_known(c) then
   return {enabled=true,game=true},length or 30
  end
  return saved,length
 end
 function self:target(c,p,length)
  if p and p.game then return d.game_pose(c) end
  if p and p.pose then return d.world_pose(c,p.pose) end
  return d.default_pose(c,length)
 end
 -- One recoverable error must not switch the feature off for good.
 function self:fault(why)
  self:release('adapter failure');self.faults=self.faults+1
  d.log('SUPPORT error '..self.faults..'/'..M.MAX_FAULTS..': '..tostring(why))
  if self.faults>=M.MAX_FAULTS then
   self.faulted=true;self.status='Paused after errors - see log'
   d.log('SUPPORT paused for this session after repeated errors; saved settings unchanged')
  end
 end
 function self:update(dt)
  dt=math.max(0,math.min(.1,tonumber(dt) or 0));self.cooldown=math.max(0,self.cooldown-dt)
  if self.faulted then return end
  local c=d.context()
  if not s.enabled or not c or c.blocked then self:release('menu / tracking / disabled');return end
  local p,length=self:profile(c)
  if (p and p.enabled==false) or (not p and not length) then self:release('unsupported item');self.status='Support off for this item';return end
  if self.active and self.active.key~=c.key then self:release('weapon or pawn changed') end
  local pose
  if self.active then pose=d.world_pose(c,self.active.pose)
  else pose=self:target(c,p,length or 30) end
  if not pose then self:release('no safe anchor');return end
  local gap=M.distance(c.left,pose.Translation)
  if self.active then
   local a=self.active
   local away,why=false,nil
   if a.steady=='two_point' then
    -- The gun follows both hands, so sideways motion opens no gap. Let go when
    -- the support hand leaves what the weapon hand can hold, or slides off.
    local angle=d.steady_angle()
    local apart=M.distance(c.left,c.right)
    if angle and angle>M.BREAK_ANGLE then away,why=true,string.format('hand left the weapon line (%.0f deg)',angle)
    elseif apart<M.MIN_HAND_GAP then away,why=true,'hands too close for two-point aim'
    elseif math.abs(apart-a.reach)>M.RADIAL_SLACK then away,why=true,string.format('hand pulled away (slid %.0f cm along the gun)',math.abs(apart-a.reach)) end
   elseif a.steady=='melee_line' then
    local apart=M.distance(c.left,c.right)
    if apart<M.MELEE_MIN_GAP then away,why=true,'hands together'
    elseif math.abs(apart-a.reach)>M.MELEE_SLACK then away,why=true,string.format('hand taken off (%.0f cm along the weapon)',math.abs(apart-a.reach)) end
   elseif gap>((a.game and math.max(s.radius,M.GAME_RADIUS)) or s.radius)+M.RELEASE_EXTRA then away,why=true,string.format('hand pulled away (%.0f cm)',gap) end
   if away then
    a.away=a.away+dt
    if a.away>=M.RELEASE_HOLD then self:release(why);self.status='Released';return end
   else a.away=0 end
   if a.steady and s.stabilise==false then self:release('steadying switched off');return end
   -- The curl needs a live game finger pose; retry a few times, never block.
   if not a.fingers and a.finger_tries<5 then
    a.finger_wait=a.finger_wait-dt
    if a.finger_wait<=0 then
     a.finger_wait=1;a.finger_tries=a.finger_tries+1
     local curl_ok,curled=pcall(d.fingers,c)
     if curl_ok and curled==true then a.fingers=true;self.finger_curls=self.finger_curls+1;d.log('SUPPORT fingers curled on retry '..a.finger_tries) end
    end
   end
   self.status=string.format('Supporting %s | %s | controller gap %.1f cm | fingers %s',c.family,
    a.steady=='two_point' and 'aiming along both hands' or (a.steady=='melee_line' and 'held in both hands' or (a.steady and 'steadied' or 'hand only')),gap,a.fingers and 'curled' or 'open')
   return
  end
  -- V248: the game's spot is reached a little more easily (it is exact, so it needs no aiming at)
  local radius=(p and p.game) and math.max(s.radius,M.GAME_RADIUS) or s.radius
  self.status=string.format('%s | move LEFT hand within %.0f cm of %s (gap %.1f)',c.family,radius,(p and p.game) and 'where the game holds it' or 'foregrip',gap)
  if gap>radius or self.cooldown>0 then self.dwell=0;self.candidate=nil;return end
  if self.candidate~=c.key then self.candidate=c.key;self.dwell=0 end
  self.dwell=self.dwell+dt
  if self.dwell<.20 then return end
  local acquire_ok,baseline,fingers=pcall(d.acquire,c)
  if not acquire_ok or not baseline then
   self.failures=self.failures+1;self.cooldown=1;self.dwell=0
   d.log('SUPPORT could not read the LEFT hand: '..tostring(baseline));return
  end
  -- Default grips preserve the player's natural wrist angle at engagement.
  if not (p and (p.pose or p.game)) then pose.Rotation=d.wrist_rotation(c) end
  local frozen_ok,frozen=pcall(d.local_pose,c,pose)
  if not frozen_ok or not frozen then
   self.failures=self.failures+1;self.cooldown=1;self.dwell=0;pcall(d.detach,baseline,c)
   d.log('SUPPORT could not freeze the foregrip pose: '..tostring(frozen));return
  end
  local attached,why=pcall(d.attach,c,pose)
  if not attached or why==false then
   self.failures=self.failures+1;self.cooldown=1;self.dwell=0;pcall(d.detach,baseline,c)
   d.log('SUPPORT could not attach the LEFT hand: '..tostring(why));return
  end
  local reach=frozen.Translation
  reach=math.sqrt(reach.X^2+reach.Y^2+reach.Z^2)
  self.active={game=(p and p.game)==true,context=c,key=c.key,baseline=baseline,pose=frozen,fingers=fingers==true,finger_wait=1,finger_tries=0,steady=false,away=0,reach=reach}
  if fingers==true then self.finger_curls=self.finger_curls+1 end
  self.attaches=self.attaches+1
  local steady,note=false,'switched off'
  if s.stabilise~=false then
   local ok,result,reason,mode=pcall(d.steady_begin,c,frozen)
   steady=ok and result==true and (mode or 'smooth') or false;note=ok and tostring(reason) or ('error: '..tostring(result))
  end
  self.active.steady=steady
  if steady then self.steadied=self.steadied+1 end
  d.log(string.format('SUPPORT ATTACHED: %s | gap_cm=%.1f | fingers=%s | anchor=%s | steady=%s (%s) | hand_mesh=rigid_no_bone_move',
   c.family,gap,tostring(fingers==true),(p and p.game) and 'game' or ((p and p.pose) and 'saved' or 'default'),tostring(steady),note))
 end
 function self:capture(family)
  self:release('calibration');local c=d.context()
  if not c or c.blocked then return false end
  local pose=d.capture(c)
  if not pose then return false end
  local target=family and s.family or s.exact;target[family and c.family or c.asset]={enabled=true,pose=pose}
  d.save(s);self.cooldown=.6;return true
 end
 function self:clear()
  self:release('reset anchor');local c=d.context();if not c then return end
  s.exact[c.asset]=nil;s.family[c.family]=nil;d.save(s)
 end
 return self
end
return M
