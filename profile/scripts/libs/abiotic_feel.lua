-- V107: more to feel in your hands, and throws that follow your arm.
--
-- Haptics (the game is asked ten times a second, nothing is hooked):
--  * hurt: both hands, harder for a bigger loss of health;
--  * low health: a heartbeat in both hands, faster the lower it gets;
--  * reload: a tick in both hands when it starts, a firmer one in the weapon
--    hand when it is done.
-- (Which side a hit came from is not known yet; pickups are not known yet.)
--
-- Throwing: the game charges a throw while its throw button is held. While
-- it is held the charge is set from how fast your right hand is moving
-- instead (the fastest it has moved in the last moment), so a hard swing
-- throws far and a flick drops it short. Let go of the button at the end of
-- the swing, as you would let go of the thing.
--
-- Pure decisions here; the game calls are handed in.
local M={}
M.POLL=0.1
M.LOW=0.30          -- part of full health below which the heart beats
M.FULL_THROW=3.2    -- m/s of hand speed for a full-strength throw
M.MIN_THROW=0.12
M.WINDOW=0.22       -- s over which the fastest hand speed counts
M.MAX_LOGGED=12
local function clamp(v,lo,hi) if v<lo then return lo elseif v>hi then return hi end;return v end
function M.new(d)
 local s=d.settings
 if s.hurt==nil then s.hurt=true end
 if s.heart==nil then s.heart=true end
 if s.reload==nil then s.reload=true end
 if s.throw==nil then s.throw=true end
 local self={elapsed=0,health=nil,next_beat=0,dub_at=nil,reloading=false,hits=0,beats=0,throws=0,logged=0,speeds={},held=false}
 local function both(strength,time) pcall(d.buzz,'left',strength,time);pcall(d.buzz,'right',strength,time) end
 -- speed: right hand speed in m/s this frame (nil if not tracked)
 function self:frame(dt,speed)
  dt=clamp(tonumber(dt) or 0.011,0.001,0.1)
  local now=d.now()
  -- second half of a heartbeat
  if self.dub_at and now>=self.dub_at then self.dub_at=nil;both(0.30,0.05) end
  -- throws: every frame while the game's throw is held
  if s.throw then
   local sp=self.speeds
   sp[#sp+1]={at=now,v=tonumber(speed) or 0}
   while sp[1] and now-sp[1].at>M.WINDOW do table.remove(sp,1) end
   local ok,held=pcall(d.throw_held)
   held=ok and held==true
   if held then
    local peak=0
    for _,e in ipairs(sp) do if e.v>peak then peak=e.v end end
    local charge=clamp(peak/M.FULL_THROW,M.MIN_THROW,1)
    local natural=nil
    pcall(function() natural=d.throw_progress() end)
    -- V319 ("you can throw arrows and bolts, the mod blocks them from being thrown"): the
    -- game's own charge keeps building while the throw is held; the hand's speed can only
    -- add to it. Until now a still hand held the charge at the minimum every frame, so an
    -- item thrown by holding the button (bolts, arrows) never built up a throw.
    if natural and natural>charge then charge=math.min(1,natural) end
    pcall(d.set_throw_progress,charge)
    self.charge=charge;self.peak=peak
    if not self.held then self.natural_first=natural end
    self.natural_last=natural
   elseif self.held then
    self.throws=self.throws+1
    if self.logged<M.MAX_LOGGED then
     self.logged=self.logged+1
     d.log(string.format('THROW | hand_speed_m_s=%.1f | charge_set=%.2f | game_charge_first=%s | game_charge_last_read=%s',self.peak or 0,self.charge or 0,tostring(self.natural_first),tostring(self.natural_last)))
    end
   end
   self.held=held
  end
  self.elapsed=self.elapsed+dt
  if self.elapsed<M.POLL then return end
  self.elapsed=0
  local ok,state=pcall(d.state)
  if not ok or type(state)~='table' or not state.health or not state.max or state.max<=0 then self.health=nil;return end
  if state.dead then self.health=nil;self.reloading=false;return end
  if s.hurt and self.health and state.health<self.health-0.5 then
   local part=(self.health-state.health)/state.max
   self.hits=self.hits+1
   both(clamp(0.35+part*6,0.35,1),clamp(0.06+part*0.6,0.06,0.15))
  end
  self.health=state.health
  local part=state.health/state.max
  if s.heart and part<M.LOW and now>=self.next_beat then
   self.beats=self.beats+1
   both(0.45,0.06);self.dub_at=now+0.16
   self.next_beat=now+clamp(0.55+part/M.LOW*0.6,0.55,1.15)
  end
  if s.reload then
   if state.reloading and not self.reloading then both(0.30,0.03)
   elseif self.reloading and not state.reloading then pcall(d.buzz,'right',0.60,0.05) end
  end
  self.reloading=state.reloading==true
 end
 function self:report_line() return string.format('FEEL | hits_felt=%d | heartbeats=%d | throws=%d',self.hits,self.beats,self.throws) end
 return self
end
return M
