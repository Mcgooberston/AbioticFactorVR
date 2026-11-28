-- V94: a steadier menu / PC pointer.
--
-- The pointer is the place where the RIGHT controller's ray meets a flat
-- screen in front of the head, as u,v from 0 to 1. Two things made it hard to
-- hit small buttons:
--  * the hand is never still, so the cursor trembles;
--  * squeezing the trigger moves the hand, so the cursor slides off the
--    button between "I am on it" and the click.
-- This module sits between that raw u,v and the cursor that is set:
--  * smoothing that is strong while the hand only shakes and opens up as it
--    really moves, so sweeps across the screen do not lag (V225, see below);
--  * steady click: from the moment the trigger starts to move, the cursor is
--    held where it was. It stays held through the click and a moment after
--    the release (the button-up must land on the same button). Moving the
--    hand clearly while holding turns it into a drag and the cursor follows
--    again, so drag and drop in the inventory still works.
-- Pure arithmetic: no game calls, nothing per frame except a few numbers.
local M={}
M.PRESS=0.06           -- trigger travel (0-1) that starts the hold; a click needs 0.5
M.LINGER=0.12          -- seconds the hold outlasts the release
M.DRAG=0.035           -- cursor travel (fraction of the screen) that turns a hold into a drag
M.EASE_RATE=18         -- how fast the cursor rejoins the hand after a hold (per second)
-- V225: the smoothing follows how the hand MOVES, not how far the cursor is
-- from it. Before, anything more than 0.6 % of the screen away from the cursor
-- counted as a move and was let through, and hand shake is bigger than that,
-- so the shake came through. Now:
--  * shake goes back and forth, so its averaged speed is near zero: it gets
--    the full smoothing (a low-pass at SLOWEST..SLOW Hz, set by the slider);
--  * a real move has a steady speed: the filter opens with that speed, so the
--    cursor keeps up (the "one euro" filter, Casiez et al. 2012);
--  * a cursor left far behind (a flick) catches up at once.
M.SLOWEST=0.5          -- Hz passed with the slider at 1
M.SLOW=6.0             -- Hz passed with the slider just above 0
M.SPEED_GAIN=12        -- Hz added per (screen width per second) of steady speed
M.SPEED_AVERAGE=1.0    -- Hz: how the speed itself is averaged (shake cancels out)
M.SPEED_FLOOR=0.08     -- screen widths per second that still count as standing still (what is left of shake)
M.BEHIND=0.02          -- cursor this far (fraction of the screen) behind the hand: start catching up
M.BEHIND_GAIN=330      -- Hz added per screen fraction beyond that
local function clamp(x,low,high) if x<low then return low elseif x>high then return high end return x end
local function blend(dt,hz) local w=6.283185307*hz*dt;return w/(1+w) end
-- the Hz a still cursor is smoothed at, from the slider (0-1)
function M.still_hz(smooth)
 smooth=clamp(tonumber(smooth) or 0.5,0,1)
 return M.SLOWEST+(M.SLOW-M.SLOWEST)*(1-smooth)*(1-smooth)
end
function M.new(settings)
 local s=settings or {}
 local self={settings=s,fu=nil,fv=nil,t=nil,hold=nil,trigger_value=0,trigger_time=-1000,last_high=-1000,
  ease_u=0,ease_v=0,holds=0,drags=0,held_frames=0,frames=0}
 function self:reset()
  self.fu=nil;self.fv=nil;self.t=nil;self.hold=nil;self.ease_u=0;self.ease_v=0
  self.ru=nil;self.rv=nil;self.su=0;self.sv=0
  self.trigger_value=0;self.trigger_time=-1000;self.last_high=-1000
 end
 -- value: analogue trigger 0-1 of the pointer hand, as often as it is read.
 function self:trigger(value,now)
  value=clamp(tonumber(value) or 0,0,1);now=tonumber(now) or 0
  self.trigger_value=value;self.trigger_time=now
  if value>=M.PRESS then self.last_high=now end
 end
 function self:holding() return self.hold~=nil and self.hold.drag~=true end
 function self:apply(u,v,now)
  u=tonumber(u);v=tonumber(v);now=tonumber(now) or 0
  if not u or not v or u~=u or v~=v then return u,v end
  self.frames=self.frames+1
  local smooth=clamp(tonumber(s.smooth) or 0.5,0,1)
  local dt=self.t and (now-self.t) or nil
  if not self.fu or not dt or dt<0 or dt>0.25 then
   -- First sample, or the pointer was away: start from where the hand is.
   self.fu=u;self.fv=v;self.hold=nil;self.ease_u=0;self.ease_v=0;dt=0
   self.ru=u;self.rv=v;self.su=0;self.sv=0
  elseif smooth<=0.001 then
   self.fu=u;self.fv=v;self.ru=u;self.rv=v;self.su=0;self.sv=0
  else
   dt=clamp(dt,0.001,0.1)
   -- the hand's speed, averaged so that shake (back and forth) cancels out
   local a=blend(dt,M.SPEED_AVERAGE)
   self.su=(self.su or 0)+((u-(self.ru or u))/dt-(self.su or 0))*a
   self.sv=(self.sv or 0)+((v-(self.rv or v))/dt-(self.sv or 0))*a
   self.ru=u;self.rv=v
   local speed=math.max(0,math.sqrt(self.su*self.su+self.sv*self.sv)-M.SPEED_FLOOR)
   local du,dv=u-self.fu,v-self.fv
   local behind=math.sqrt(du*du+dv*dv)
   -- Hand tremor is about 8-12 Hz; at the default 0.5 a still cursor passes
   -- about 1.9 Hz, which takes four fifths of it out.
   local hz=M.still_hz(smooth)+M.SPEED_GAIN*speed+M.BEHIND_GAIN*math.max(0,behind-M.BEHIND)
   local k=blend(dt,hz)
   self.fu=self.fu+du*k;self.fv=self.fv+dv*k
  end
  self.t=now
  local out_u,out_v=self.fu,self.fv
  local frozen=false
  if s.steady~=false then
   -- The trigger must keep being read: if readings stop (menu closed
   -- mid-press) the hold ends by itself after the same short linger.
   local pressed=(now-self.last_high)<=M.LINGER
   if pressed then
    local h=self.hold
    if not h then
     h={u=self.fu+self.ease_u,v=self.fv+self.ease_v,drag=false}
     self.hold=h;self.holds=self.holds+1
    end
    if not h.drag then
     local du,dv=self.fu-h.u,self.fv-h.v
     if math.sqrt(du*du+dv*dv)>M.DRAG then
      -- A deliberate move while holding: a drag. Rejoin the hand smoothly.
      h.drag=true;self.drags=self.drags+1
      self.ease_u=h.u-self.fu;self.ease_v=h.v-self.fv
     else
      out_u,out_v=h.u,h.v;frozen=true;self.held_frames=self.held_frames+1
     end
    end
   elseif self.hold then
    if not self.hold.drag then self.ease_u=self.hold.u-self.fu;self.ease_v=self.hold.v-self.fv end
    self.hold=nil
   end
  elseif self.hold then
   self.hold=nil;self.ease_u=0;self.ease_v=0
  end
  if not frozen and (self.ease_u~=0 or self.ease_v~=0) then
   local k=math.exp(-M.EASE_RATE*dt)
   self.ease_u=self.ease_u*k;self.ease_v=self.ease_v*k
   if math.abs(self.ease_u)<0.0005 and math.abs(self.ease_v)<0.0005 then self.ease_u=0;self.ease_v=0 end
   out_u=out_u+self.ease_u;out_v=out_v+self.ease_v
  end
  return clamp(out_u,0,1),clamp(out_v,0,1)
 end
 function self:report_line()
  return string.format('POINTER FILTER | steady=%s | smooth=%.2f | frames=%d | holds=%d | drags=%d | held_frames=%d',
   tostring(s.steady~=false),clamp(tonumber(s.smooth) or 0.5,0,1),self.frames,self.holds,self.drags,self.held_frames)
 end
 return self
end
return M
