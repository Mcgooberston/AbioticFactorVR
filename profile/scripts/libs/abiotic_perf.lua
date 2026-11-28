-- Abiotic Factor VR V251: the performance monitor.
-- One shared table every script of the mod reports to. OFF by default: while
-- off, add() returns at once and time() only calls the function it was given.
--
-- What it measures: the time the mod's own Lua scripts take (two clock reads
-- around a piece of work). What it does NOT measure: the game's own work, the
-- graphics card and UEVR itself. The frame time (from the game) minus the
-- mod's script time is shown as "everything else".
--
-- The clock has 1 ms steps. One call is therefore coarse (0 or 1 ms), but the
-- sum over a few seconds is good, and a peak of 2 ms or more is a real stall.
--
-- Rows whose name starts with "script:" are whole callbacks of one script
-- (reported by the V205 profiler, which stands in front of every script).
-- They add up to the mod's total. All other rows are parts INSIDE those
-- callbacks; they are listed to show where the time goes and are not added
-- to the total again.
local M={}
M.WINDOW=2.0      -- seconds per reading shown in the menu
M.LOG_EVERY=30.0  -- seconds between PERF lines in the log (only while on)
M.SLOW_MS=2.0     -- a call this long counts as a stall
-- parts that are only the sum of other parts (never listed)
M.SUMS={pre=true,post=true,all_pre=true,all_post=true}
M.LABELS={
 origin='Hidden game gun follows the VR gun',
 pawn='Hands and held item: full check',
 pawn_fast='Hands and held item: short check',
 pawn_skim='Hands and held item: change check only',
 pawn_walk='Whole character look: listing its parts',
 pawn_slice='Whole character look: a slice of its parts',
 pointer='Menu pointer state',
 hud='HUD upkeep (twice a second)',
 hud_scan='HUD: listing every game widget',
 hud_slice='HUD: looking through the widget list',
 grip='Grip pose',
 support='Two-handed grip (left hand on the gun)',
 body_arms='Body: arms and elbows',
 point_assist='Pointing help',
 log_lines='Diagnostic lines written to the log',
}
local function label(name)
 return M.LABELS[name] or name
end
function M.new(o)
 o=o or {}
 local clock=o.clock or os.clock
 local self={on=false,rows={},order={},frames=0,frame_sum=0,frame_worst=0,started=nil,last=nil,
  log_frames=0,log_sum=0,log_worst=0,log_started=nil,readings=0}
 local function row(name)
  local r=self.rows[name]
  if not r then
   r={name=name,top=name:sub(1,7)=='script:',n=0,t=0,max=0,slow=0,ln=0,lt=0,lmax=0,lslow=0,peak=0}
   self.rows[name]=r;self.order[#self.order+1]=r
  end
  return r
 end
 local function put(name,seconds)
  local r=row(name)
  r.n=r.n+1;r.t=r.t+seconds
  if seconds>r.max then r.max=seconds end
  if seconds*1000>=M.SLOW_MS then r.slow=r.slow+1 end
 end
 function self:add(name,seconds)
  if not self.on then return end
  put(name,seconds or 0)
 end
 local function finish(name,t0,...)
  put(name,clock()-t0)
  return ...
 end
 -- time one call. Off: just the call.
 function self:time(name,fn,...)
  if not self.on then return fn(...) end
  return finish(name,clock(),fn(...))
 end
 function self:set(on)
  on=on==true
  if on==self.on then return end
  self.on=on
  for _,r in ipairs(self.order) do r.n=0;r.t=0;r.max=0;r.slow=0;r.ln=0;r.lt=0;r.lmax=0;r.lslow=0;r.peak=0 end
  self.frames=0;self.frame_sum=0;self.frame_worst=0;self.started=nil;self.last=nil
  self.log_frames=0;self.log_sum=0;self.log_worst=0;self.log_started=nil
 end
 -- close the window: self.last = the reading
 function self:roll()
  local frames=self.frames
  local reading={frames=frames,rows={},scripts={},mod_ms=0,frame_ms=0,fps=0,worst_ms=self.frame_worst*1000,seconds=self.frame_sum}
  if frames>0 then
   reading.frame_ms=self.frame_sum*1000/frames
   reading.fps=self.frame_sum>0 and frames/self.frame_sum or 0
  end
  for _,r in ipairs(self.order) do
   if r.n>0 then
    if r.max>r.peak then r.peak=r.max end
    local e={name=r.name,label=label(r.name),calls=r.n,total_ms=r.t*1000,
     per_frame_ms=frames>0 and r.t*1000/frames or 0,
     per_second=self.frame_sum>0 and r.n/self.frame_sum or 0,
     each_ms=r.t*1000/r.n,peak_ms=r.max*1000,session_peak_ms=r.peak*1000,slow=r.slow}
    if r.top then reading.mod_ms=reading.mod_ms+e.per_frame_ms;reading.scripts[#reading.scripts+1]=e
    elseif not M.SUMS[r.name] then reading.rows[#reading.rows+1]=e
    elseif r.name=='pre' or r.name=='post' then reading.core_ms=(reading.core_ms or 0)+e.per_frame_ms end
   end
   r.ln=r.ln+r.n;r.lt=r.lt+r.t;r.lslow=r.lslow+r.slow
   if r.max>r.lmax then r.lmax=r.max end
   r.n=0;r.t=0;r.max=0;r.slow=0
  end
  table.sort(reading.rows,function(a,b) return a.total_ms>b.total_ms end)
  table.sort(reading.scripts,function(a,b) return a.total_ms>b.total_ms end)
  -- no whole-script rows (the profiler script could not stand in): the core script's own total is the floor
  if #reading.scripts==0 and reading.core_ms then reading.mod_ms=reading.core_ms;reading.partial=true end
  reading.rest_ms=math.max(0,reading.frame_ms-reading.mod_ms)
  self.log_frames=self.log_frames+frames;self.log_sum=self.log_sum+self.frame_sum
  if self.frame_worst>self.log_worst then self.log_worst=self.frame_worst end
  self.frames=0;self.frame_sum=0;self.frame_worst=0
  self.last=reading;self.readings=self.readings+1
  return reading
 end
 -- once a frame, with the game's frame time. Returns true when a new reading is ready.
 function self:frame(delta)
  if not self.on then return false end
  local dt=tonumber(delta) or 0
  if dt<=0 or dt>1 then return false end   -- loading screens and pauses are not frames
  local now=clock()
  self.started=self.started or now
  self.log_started=self.log_started or now
  self.frames=self.frames+1;self.frame_sum=self.frame_sum+dt
  if dt>self.frame_worst then self.frame_worst=dt end
  if now-self.started>=M.WINDOW then
   self.started=now
   self:roll()
   return true
  end
  return false
 end
 -- the reading as menu lines
 function self:lines(max_rows)
  local d=self.last
  if not d or d.frames<1 then return {'Measuring... (walk around for a few seconds)'} end
  local out={}
  out[#out+1]=string.format('Whole frame: %.1f ms = %.0f frames a second (slowest frame %.0f ms)',d.frame_ms,d.fps,d.worst_ms)
  out[#out+1]=string.format("The mod's scripts: %s%.2f ms a frame = %.0f pct of the frame%s",d.partial and 'at least ' or '',d.mod_ms,d.frame_ms>0 and 100*d.mod_ms/d.frame_ms or 0,
   d.partial and ' (main script only)' or '')
  out[#out+1]=string.format('Everything else (the game, the graphics card, UEVR): %.1f ms a frame - not the mod',d.rest_ms)
  local s={}
  for i=1,math.min(4,#d.scripts) do s[#s+1]=string.format('%s %.2f',d.scripts[i].label:gsub('^script:',''),d.scripts[i].per_frame_ms) end
  out[#out+1]='By script (ms a frame): '..(#s>0 and table.concat(s,' | ') or 'not timed (the profiler script is not running)')
  out[#out+1]='Parts, costliest first (ms a frame | times a second | ms each | longest):'
  for i=1,math.min(max_rows or 10,#d.rows) do
   local e=d.rows[i]
   out[#out+1]=string.format('%.2f | %s | %.0f a second | %.2f each | longest %.0f ms%s',e.per_frame_ms,e.label,e.per_second,e.each_ms,e.session_peak_ms,
    e.slow>0 and string.format(' | %d stalls of %d ms or more',e.slow,M.SLOW_MS) or '')
  end
  return out
 end
 -- one log line for the last LOG_EVERY seconds (nil when it is not time yet)
 function self:log_line(force)
  if not self.on or not self.log_started then return nil end
  local now=clock()
  if not force and now-self.log_started<M.LOG_EVERY then return nil end
  self.log_started=now
  local frames=self.log_frames
  if frames<1 then return nil end
  local total,parts,scripts=0,{},{}
  local list={}
  for _,r in ipairs(self.order) do if r.ln>0 then list[#list+1]=r end end
  table.sort(list,function(a,b) return a.lt>b.lt end)
  for _,r in ipairs(list) do
   local text=string.format('%s=%.3f/frame (%d calls, %.2f each, longest %.0f, stalls %d)',r.name:gsub('^script:',''),r.lt*1000/frames,r.ln,r.lt*1000/r.ln,r.lmax*1000,r.lslow)
   if r.top then total=total+r.lt;scripts[#scripts+1]=text
   elseif not M.SUMS[r.name] then parts[#parts+1]=text end
  end
  local frame_ms=self.log_sum*1000/frames
  local line=string.format('PERF | %.0f s | fps=%.0f | frame_ms=%.2f (slowest %.0f) | mod_scripts_ms=%.3f (%.1f pct of the frame) | everything_else_ms=%.2f (game, GPU, UEVR: not the mod) | SCRIPTS: %s | PARTS: %s',
   self.log_sum,self.log_sum>0 and frames/self.log_sum or 0,frame_ms,self.log_worst*1000,total*1000/frames,frame_ms>0 and 100*(total*1000/frames)/frame_ms or 0,
   math.max(0,frame_ms-total*1000/frames),table.concat(scripts,'; '),table.concat(parts,'; '))
  for _,r in ipairs(self.order) do r.ln=0;r.lt=0;r.lmax=0;r.lslow=0 end
  self.log_frames=0;self.log_sum=0;self.log_worst=0
  return line
 end
 return self
end
-- the one monitor all scripts share
function M.shared()
 local g=_G.AbioticFactorVR_V38
 if type(g)~='table' then g={};_G.AbioticFactorVR_V38=g end
 if type(g.afvr_perf)~='table' or type(g.afvr_perf.add)~='function' then g.afvr_perf=M.new() end
 return g.afvr_perf
end
return M
