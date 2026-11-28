-- V107: crouch by crouching, seated play and a height offset.
--
-- Crouch: your standing head height is remembered (the highest your head has
-- been; "Set my standing height" resets it). When your head is DROP below it
-- the game's own crouch is switched on, and off again when you stand up.
-- The game lowers its camera when it crouches, and you have already lowered
-- your head yourself, so the view would drop twice: the game's own drop is
-- measured and given back through UEVR's camera height.
--
-- Seated: adds SEAT cm to the camera height so a seated player stands in the
-- game, and switches physical crouch off (use the button).
-- Height offset: plain cm added on top, for anyone who wants to be taller or
-- shorter.
--
-- One owner for UEVR's camera height: the player's own value is remembered
-- and everything here is added to it; it is put back when all is off, and at
-- the next start if the game was closed with something added.
--
-- Pure decisions here; the game and UEVR calls are handed in.
local M={}
M.DROP=0.28       -- m below standing height that counts as a crouch
M.RISE=0.17       -- m below standing height at which you count as standing again
M.SEAT=0          -- V152: seated keeps the standing view (42 cm put the head far too high)
M.TOGGLE_GAP=0.45 -- s between crouch switches
M.MAX_MISSES=2    -- switches in a row that may fail to change what the game reports
M.MAX_COMP=90     -- cm; a measured drop beyond this is not believed
M.VEHICLE_CM=-8   -- V274: cm the view goes down while you sit in a vehicle. V281: -30 was too low ("bring about 75% up")
local function clamp(v,lo,hi) if v<lo then return lo elseif v>hi then return hi end;return v end
function M.new(d)
 local s=d.settings
 if s.crouch==nil then s.crouch=true end
 if s.seated==nil then s.seated=false end
 if s.comp==nil then s.comp=true end
 s.height=clamp(tonumber(s.height) or 0,-60,60)
 -- V274: in a vehicle the view sits this much lower (your head went through the roof sitting
 -- upright: the game's seated eye plus your real standing head height). Negative = lower.
 if s.vehicle_cm==nil then s.vehicle_cm=M.VEHICLE_CM end
 -- V281: an untouched V274 value (-30) becomes the new one, once
 if s.v281~=true then s.v281=true;if tonumber(s.vehicle_cm)==-30 then s.vehicle_cm=M.VEHICLE_CM end end
 s.vehicle_cm=clamp(tonumber(s.vehicle_cm) or M.VEHICLE_CM,-80,20)
 local self={standing=nil,want=false,last_toggle=-10,toggles=0,applied=0,comp=0,status='',since=0}
 function self:recover()
  local m=s.camera
  if type(m)=='table' and m.open==true and tonumber(m.base) then
   pcall(d.set_camera,tonumber(m.base));m.open=false;pcall(d.save)
   d.log('POSTURE: UEVR camera height was left changed by an earlier session; put back to '..tostring(m.base))
  end
 end
 function self:set_standing() self.standing=nil;self.since=0 end
 local function camera(extra)
  if math.abs(extra-self.applied)<0.5 then return end
  if self.base==nil then
   local ok,v=pcall(d.get_camera)
   self.base=ok and tonumber(v) or 0
  end
  if extra~=0 and not (type(s.camera)=='table' and s.camera.open) then s.camera={base=self.base,open=true};pcall(d.save) end
  pcall(d.set_camera,self.base+extra)
  self.applied=extra
  if extra==0 then
   if type(s.camera)=='table' then s.camera.open=false;pcall(d.save) end
   self.base=nil
  end
 end
 -- head_y: head height in the room (m); busy: a menu / PC / death, nothing is switched then.
 function self:frame(dt,head_y,busy)
  dt=clamp(tonumber(dt) or 0.011,0.001,0.1)
  local now=d.now()
  local crouching=false
  pcall(function() crouching=d.is_crouching()==true end)
  if head_y and not busy then
   self.since=self.since+dt
   -- Standing height: the highest the head has been (after a moment to settle).
   if self.since>1.0 and (not self.standing or head_y>self.standing) then self.standing=head_y end
   if s.crouch and not s.seated and self.standing then
    local below=self.standing-head_y
    if below>=M.DROP then self.want=true elseif below<=M.RISE then self.want=false end
    -- V108: the V107 run switched crouch every 0.45 s for as long as the
    -- player stayed down, because the game never reported "crouching" through
    -- the name that was read. If switching does not change what the game
    -- reports, it stops (after leaving the game as it found it).
    if self.want==crouching then self.misses=0;self.blind=0 end
    if self.want~=crouching and not self.broken and now-self.last_toggle>=M.TOGGLE_GAP then
     self.misses=(self.misses or 0)+1
     if self.misses>M.MAX_MISSES then
      self.broken=true
      if (self.blind or 0)%2==1 then pcall(d.toggle_crouch) end
      d.log('POSTURE: the game does not report crouching after it is switched; physical crouch is off for this session')
      return
     end
     self.last_toggle=now
     self.blind=(self.blind or 0)+1
     local ok,why=pcall(d.toggle_crouch)
     self.toggles=self.toggles+1
     if self.toggles<=6 or not ok then d.log(string.format('POSTURE: %s | head_below_standing_cm=%.0f | ok=%s%s',self.want and 'crouch' or 'stand up',below*100,tostring(ok),ok and '' or (' | '..tostring(why)))) end
    end
   end
  end
  -- The game's own camera drop while crouched, given back.
  local comp=0
  if s.comp and s.crouch and not s.seated then
   local ok,drop=pcall(d.crouch_drop,crouching)
   if ok and tonumber(drop) and drop>1 and drop<=M.MAX_COMP then comp=drop end
  end
  self.comp=comp
  local riding=false
  pcall(function() riding=d.in_vehicle and d.in_vehicle()==true end)
  if riding then comp=0 end
  self.riding=riding
  camera(s.height+(s.seated and M.SEAT or 0)+comp+(riding and s.vehicle_cm or 0))
  self.status=string.format('%s%s | camera +%.0f cm',riding and 'In a vehicle' or (s.seated and 'Seated' or (crouching and 'Crouching' or 'Standing')),
   self.standing and string.format(' | standing head height %.2f m',self.standing) or '',self.applied)
 end
 function self:shutdown() camera(0) end
 return self
end
return M
