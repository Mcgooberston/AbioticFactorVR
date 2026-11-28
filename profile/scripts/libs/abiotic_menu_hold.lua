-- V188: a pause/menu button for controllers that have none (Valve Index).
-- Hold the LEFT stick click with the stick centred for HOLD seconds: the game
-- gets Start for PULSE seconds. With the stick pushed (sprinting) nothing
-- happens. One Start per hold. Pure logic on XInput numbers.
local M={}
M.HOLD=0.7;M.PULSE=0.15;M.CENTRE=9000
M.LEFT_THUMB=0x0040;M.START=0x0010
function M.new()
 local h={since=nil,fired=false,pulse_until=0,starts=0}
 -- returns add_start, drop_thumb
 function h:update(now,buttons,lx,ly,enabled)
  local down=enabled~=false and (buttons&M.LEFT_THUMB)~=0
  local centred=math.abs(lx or 0)<M.CENTRE and math.abs(ly or 0)<M.CENTRE
  if not down or not centred then
   if not down then self.fired=false end
   self.since=nil
   return now<self.pulse_until,false
  end
  self.since=self.since or now
  if not self.fired and now-self.since>=M.HOLD then
   self.fired=true;self.pulse_until=now+M.PULSE;self.starts=self.starts+1
  end
  return now<self.pulse_until,self.fired
 end
 return h
end
return M
