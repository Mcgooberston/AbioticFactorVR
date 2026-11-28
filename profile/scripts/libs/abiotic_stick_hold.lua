-- V96: one stick reading per frame out of several controller polls.
--
-- The mod's XInput callback runs for every controller the game (or Steam)
-- asks about, and only one of them carries the VR controller's stick; the
-- others answer with a centred stick. Code that stores "the latest reading"
-- then stores a zero whenever such a poll comes last. That is the likely
-- reason the RIGHT stick did nothing at a PC in V94 / V95 although 226 polls
-- with a pushed stick arrived (not proven: those versions did not log which
-- controller was asked).
--
-- put() is called for every poll and keeps the strongest reading since the
-- last take(); take() is called once a frame. It also counts, so the log can
-- show what really arrived.
local M={}
M.FRESH=0.12 -- s: a reading older than this is not used (and the last one is not repeated)
function M.new()
 local self={x=0,y=0,at=-100,taken=true}
 local function clear()
  self.polls,self.moved,self.by,self.peak_x,self.peak_y,self.frames,self.frames_moved,self.repeats=0,0,{},0,0,0,0,0
 end
 clear()
 -- x,y: raw XInput values (-32768..32767). index: which controller was asked.
 function self:put(x,y,now,index)
  x,y=tonumber(x) or 0,tonumber(y) or 0
  self.polls=self.polls+1
  local key=tostring(index==nil and '?' or index)
  local c=self.by[key]
  if not c then c={polls=0,moved=0};self.by[key]=c end
  c.polls=c.polls+1
  if x~=0 or y~=0 then self.moved=self.moved+1;c.moved=c.moved+1 end
  if math.abs(x)>self.peak_x then self.peak_x=math.abs(x) end
  if math.abs(y)>self.peak_y then self.peak_y=math.abs(y) end
  if self.taken or x*x+y*y>=self.x*self.x+self.y*self.y then self.x,self.y=x,y end
  self.taken=false;self.at=tonumber(now) or 0
 end
 -- Once a frame. Returns x,y in -1..1.
 function self:take(now)
  now=tonumber(now) or 0
  local x,y=0,0
  if not self.taken and now-self.at<M.FRESH then
   x,y=math.max(-1,self.x/32767),math.max(-1,self.y/32767)
   self.last_x,self.last_y,self.last_at=x,y,now
  elseif self.last_at and now-self.last_at<M.FRESH and now-self.at<M.FRESH then
   -- No poll since the last frame (the game polls slower than it draws):
   -- the stick has not been let go, repeat the last reading.
   x,y=self.last_x,self.last_y;self.repeats=self.repeats+1
  end
  self.taken=true
  self.frames=self.frames+1
  if x~=0 or y~=0 then self.frames_moved=self.frames_moved+1 end
  return x,y
 end
 function self:stats()
  local keys={}
  for key in pairs(self.by) do keys[#keys+1]=key end
  table.sort(keys)
  local parts={}
  for _,key in ipairs(keys) do parts[#parts+1]=string.format('%s:%d/%d',key,self.by[key].moved,self.by[key].polls) end
  return string.format('polls=%d | polls_with_stick=%d | by_controller(with_stick/polls)=%s | strongest_x=%.2f | strongest_y=%.2f | frames=%d | frames_with_stick=%d | repeated=%d',
   self.polls,self.moved,#parts>0 and table.concat(parts,' ') or 'none',self.peak_x/32767,self.peak_y/32767,self.frames,self.frames_moved,self.repeats)
 end
 function self:reset_stats() clear() end
 return self
end
return M
