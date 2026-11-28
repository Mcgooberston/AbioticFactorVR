-- V116: aim the game's own melee swing at the VR weapon tip.
-- Abiotic's melee hit is a few sphere traces swept over SwingDuration around
-- the pawn's LastMeleeSwingRotation, from the camera. The physical swing code
-- only decides WHEN the attack starts, so the hit used to land wherever the
-- head / aim was facing. While a swing is running this writes
-- LastMeleeSwingRotation to point from the camera at:
--   * the exact point the tip touched (when the tip trace found something), or
--   * the weapon tip itself (air swings), updated every frame.
-- Damage, durability, effects and multiplayer stay the game's own: only a
-- direction is changed, and only while the game says a swing is running.
local M={}

M.WAIT_START=0.6   -- s for the game to begin the swing after the press
M.MAX_SWING=1.6    -- s safety stop
M.IMPACT_FRESH=0.25 -- s an impact point counts as "this swing"

local function sub(a,b) return {X=a.X-b.X,Y=a.Y-b.Y,Z=a.Z-b.Z} end
local function len(v) return math.sqrt(v.X*v.X+v.Y*v.Y+v.Z*v.Z) end

-- Unreal rotator (degrees) looking along dir.
function M.look_rotation(dir)
 local l=len(dir)
 if l<1e-3 then return nil end
 local h=math.sqrt(dir.X*dir.X+dir.Y*dir.Y)
 return {Pitch=math.deg(math.atan(dir.Z,h)),Yaw=math.deg(math.atan(dir.Y,dir.X)),Roll=0}
end

local function wrap(a) a=(a+180)%360-180;return a end
function M.angle_between(a,b)
 if not a or not b then return 0 end
 return math.max(math.abs(wrap((a.Yaw or 0)-(b.Yaw or 0))),math.abs(wrap((a.Pitch or 0)-(b.Pitch or 0))))
end

-- d: {now(), log(msg), camera() -> {X,Y,Z}|nil, tip() -> {X,Y,Z}|nil,
--     swinging() -> bool|nil, get_rotation() -> rot|nil, set_rotation(rot) -> bool,
--     hits() -> {names}|nil, publish(rot|nil, target|nil) optional}
function M.new(d)
 local self={d=d,active=nil,swings=0,aimed=0,rewrites=0,failures=0,contact_hits=0,contact_misses=0,
  impact=nil,impact_at=-100,enabled=true,logged=0,max_turn=0}

 function self:note_impact(point,actor_name)
  if point and point.X then self.impact={X=point.X,Y=point.Y,Z=point.Z};self.impact_at=d.now();self.impact_name=actor_name end
  -- a touch just after the press still steers the swing that is running
  local act=self.active
  if act and not act.fixed and self.impact and self.impact_at>=act.started_at then
   act.fixed=self.impact;act.contact=act.contact or actor_name
  end
 end

 -- Called when the physical swing presses the attack.
 function self:start(contact_name)
  if not self.enabled then return end
  local now=d.now()
  local fixed=nil
  if self.impact and now-self.impact_at<=M.IMPACT_FRESH then fixed=self.impact end
  self.active={started_at=now,fixed=fixed,contact=contact_name or (fixed and self.impact_name) or nil,
   seen_swing=false,written=nil,first_game=nil,turn=0,frames=0}
  self.swings=self.swings+1
 end

 function self:stop(why)
  local a=self.active
  if not a then return end
  self.active=nil
  if d.publish then pcall(d.publish,nil,nil) end
  local names=nil
  pcall(function() names=d.hits() end)
  local hit_contact=nil
  if a.contact and names then
   hit_contact=false
   for _,n in ipairs(names) do if n==a.contact then hit_contact=true end end
   if hit_contact then self.contact_hits=self.contact_hits+1 else self.contact_misses=self.contact_misses+1 end
  end
  if self.logged<25 then
   self.logged=self.logged+1
   d.log(string.format('MELEE AIM swing | end=%s | aimed_at=%s | swing_seen=%s | frames_written=%d | moved_from_game_deg=%.0f | game_rewrites=%d | frames_without_tip=%d | frames_without_camera=%d | tip_touched=%s | game_hit=%s | touched_was_hit=%s',
    why,a.fixed and 'touch_point' or 'weapon_tip',tostring(a.seen_swing),a.frames,a.turn,self.rewrites,a.no_target or 0,a.no_camera or 0,tostring(a.contact or 'none'),
    names and (#names>0 and table.concat(names,',') or 'nothing') or 'unknown',tostring(hit_contact)))
  end
 end

 -- Every frame (before the pawn ticks, and again after).
 function self:frame()
  local a=self.active
  if not a then return end
  local now=d.now()
  local swinging=d.swinging()
  if swinging==true then a.seen_swing=true end
  if a.seen_swing and swinging==false then return self:stop('swing finished') end
  if not a.seen_swing and now-a.started_at>M.WAIT_START then return self:stop('game did not swing') end
  if now-a.started_at>M.MAX_SWING then return self:stop('time limit') end
  local cam=d.camera()
  local target=a.fixed or d.tip()
  if not cam then a.no_camera=(a.no_camera or 0)+1;return end
  if not target then a.no_target=(a.no_target or 0)+1;return end
  local rot=M.look_rotation(sub(target,cam))
  if not rot then return end
  local current=d.get_rotation()
  if current then
   if a.written and M.angle_between(current,a.written)>0.5 then
    -- the game wrote its own direction since our last write
    self.rewrites=self.rewrites+1
    a.first_game=a.first_game or current
   elseif not a.written then a.first_game=current end
  end
  -- V117: also handed to the UE4SS companion, which re-applies it straight
  -- after the game's own swing functions run.
  if d.publish then pcall(d.publish,rot,target) end
  if d.set_rotation(rot) then
   a.written=rot;a.frames=a.frames+1;self.aimed=self.aimed+1
   if a.first_game then
    a.turn=math.max(a.turn,M.angle_between(a.first_game,rot))
    self.max_turn=math.max(self.max_turn,a.turn)
   end
  else
   self.failures=self.failures+1
   if self.failures==1 then d.log('MELEE AIM could not write LastMeleeSwingRotation; swings keep the game direction') end
   if self.failures>=20 then self.enabled=false;self.active=nil;if d.publish then pcall(d.publish,nil,nil) end end
  end
 end

 function self:report_line()
  return string.format('MELEE AIM | swings=%d | frames_aimed=%d | game_rewrites=%d | touched_target_hit=%d | touched_target_missed=%d | biggest_turn_deg=%.0f | failures=%d | enabled=%s',
   self.swings,self.aimed,self.rewrites,self.contact_hits,self.contact_misses,self.max_turn,self.failures,tostring(self.enabled))
 end

 return self
end

return M
