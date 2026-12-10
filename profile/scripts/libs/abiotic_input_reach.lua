-- V307: do the controller's buttons reach the GAME, and has the game locked the controls?
--
-- Why (V306 run): "I closed a door and my buttons stopped working." The log showed the
-- buttons still arriving in the mod, the hands still tracked, no menu open - and nothing
-- that said whether the GAME was getting the buttons or had locked its own controls. This
-- module answers both from the next log on.
--
--  * INPUT REACH. While a button has been held for a moment (and no menu is open), the game
--    is asked "do you see this button down?". Two "no" in a row = the buttons reach the mod
--    but not the game. That is logged once; after a third "no" keyboard focus is handed back to the game
--    (what the game itself does when a menu closes; the same step the tracking watch has
--    used since V94), at most three times, a few seconds apart.
--  * CONTROL LOCK. Once a second the game's own "controls are locked" switches are read
--    (they are what its button handlers check first). One that stays on for a while is
--    logged, and logged again when it clears.
--
-- Read only apart from that one focus step. Nothing here touches hands, weapons, HUD or
-- calibration. Cost: a handful of comparisons 10 times a second; one question to the game
-- twice a second and only while a button is being held; nine switches read once a second.
local M={}
M.HELD=0.8          -- seconds a button is held before the game is asked
M.ASK_EVERY=0.5     -- seconds between questions
M.MISSES=2          -- "no" answers in a row before it counts (and is logged)
M.FIX_MISSES=3      -- "no" answers in one outage before focus is handed back
M.FIX_GAP=3.0       -- seconds between focus steps
M.FIX_MAX=3         -- focus steps for one outage
M.LOCK_AFTER=5.0    -- a lock is logged when it has been on this long
M.MAX_LOGGED=30
-- Buttons the game maps one to one. Not Start / Back (they open menus) and not the D-pad.
M.KEYS={
 {bit=0x1000,key='Gamepad_FaceButton_Bottom',name='A'},
 {bit=0x2000,key='Gamepad_FaceButton_Right',name='B'},
 {bit=0x4000,key='Gamepad_FaceButton_Left',name='X'},
 {bit=0x8000,key='Gamepad_FaceButton_Top',name='Y'},
 {bit=0x0100,key='Gamepad_LeftShoulder',name='left grip'},
 {bit=0x0200,key='Gamepad_RightShoulder',name='right grip'},
 {bit=0x0040,key='Gamepad_LeftThumbstick',name='left stick click'},
 {bit=0x0080,key='Gamepad_RightThumbstick',name='right stick click'}}
M.LOCKS={'IsDead','IsDBNO','IsSleeping','IsSittingInSeat','PerformingInteraction','IsUsingTerminal','UsingZipline','LockedInPlaceMontage','ClimbingLadder'}
-- d.pads()    -> table slot -> button bits the game is finally given (may be nil)
-- d.ask(key)  -> true / false: does the game see this key down? (error or nil = cannot tell)
-- d.blocked() -> true while a menu, pointer, PC or loading screen is up (cheap; every tick)
-- d.busy()    -> optional, true while one of the game's own wheels is open (asked only
--                just before the game is questioned)
-- d.fix()     -> hand keyboard focus back to the game
-- d.lock(name)-> true / false / nil: one of the game's "controls locked" switches
-- d.context() -> short text for the log
function M.new(d)
 local log=d.log
 local self={clock=0,held={},next_ask=0,misses=0,bad=false,bad_at=nil,outages=0,asked=0,seen=0,unseen=0,
  fixes=0,fix_count=0,last_fix=nil,out_misses=0,cannot=0,off=false,logged=0,
  lock_next=0,locks={},lock_lines=0,status='Buttons reach the game'}
 local function say(text)
  self.logged=self.logged+1
  if self.logged<=M.MAX_LOGGED then log(text) end
 end
 local function context()
  if not d.context then return '' end
  local ok,text=pcall(d.context)
  return ok and (' | '..tostring(text)) or ''
 end
 local function locks_text()
  local on={}
  for _,name in ipairs(M.LOCKS) do if self.locks[name] and self.locks[name].on then on[#on+1]=name end end
  return #on>0 and table.concat(on,'+') or 'none'
 end
 -- the longest-held button in any slot, if it has been held long enough
 local function candidate()
  local best,best_for=nil,0
  for _,h in pairs(self.held) do
   for i,since in pairs(h) do
    local t=self.clock-since
    if t>=M.HELD and t>best_for then best,best_for=M.KEYS[i],t end
   end
  end
  return best,best_for
 end
 local function clear()
  self.misses=0
  for _,h in pairs(self.held) do for i in pairs(h) do h[i]=nil end end
 end
 local function back(why)
  if self.bad then
   say(string.format('INPUT REACH | the game sees the buttons again | out_for=%.1fs | focus_steps=%d | %s',self.clock-(self.bad_at or self.clock),self.fix_count,tostring(why)))
  end
  self.bad=false;self.bad_at=nil;self.misses=0;self.out_misses=0;self.fix_count=0;self.last_fix=nil
  self.status='Buttons reach the game'
 end
 local function fix()
  if self.fix_count>=M.FIX_MAX or not d.fix then return end
  if self.last_fix and self.clock-self.last_fix<M.FIX_GAP then return end
  self.fix_count=self.fix_count+1;self.fixes=self.fixes+1;self.last_fix=self.clock
  local ok,err=pcall(d.fix)
  say(string.format('INPUT REACH: keyboard focus handed back to the game | attempt=%d | ok=%s%s',self.fix_count,tostring(ok),ok and '' or (' | error='..tostring(err))))
 end
 local function lock_step()
  if not d.lock then return end
  for _,name in ipairs(M.LOCKS) do
   local ok,v=pcall(d.lock,name)
   local e=self.locks[name]
   if not e then e={on=false,since=nil,told=false};self.locks[name]=e end
   if ok and v==true then
    if not e.on then e.on=true;e.since=self.clock;e.told=false end
    if not e.told and self.clock-e.since>=M.LOCK_AFTER then
     e.told=true;self.lock_lines=self.lock_lines+1
     if self.lock_lines<=M.MAX_LOGGED then log(string.format('CONTROL LOCK | the game has had its controls locked for %.0fs | by=%s%s',self.clock-e.since,name,context())) end
    end
   elseif e.on then
    if e.told and self.lock_lines<=M.MAX_LOGGED then log(string.format('CONTROL LOCK | cleared | by=%s | was_on_for=%.1fs',name,self.clock-e.since)) end
    e.on=false;e.since=nil;e.told=false
   end
  end
 end
 function self:tick(dt)
  dt=math.max(0,math.min(0.25,tonumber(dt) or 0))
  self.clock=self.clock+dt
  if self.clock>=self.lock_next then self.lock_next=self.clock+1.0;lock_step() end
  if self.off then return end
  if d.blocked()==true then clear();return end
  -- which buttons are held, per slot
  local pads=d.pads()
  if type(pads)~='table' then return end
  for slot,bits in pairs(pads) do
   bits=math.tointeger(tonumber(bits) or 0) or 0
   local h=self.held[slot]
   if not h then h={};self.held[slot]=h end
   for i,k in ipairs(M.KEYS) do
    if (bits&k.bit)~=0 then h[i]=h[i] or self.clock else h[i]=nil end
   end
  end
  if self.clock<self.next_ask then return end
  local k=candidate()
  if not k then
   -- nothing held: an outage stays open (it ends when the game sees a button again)
   self.misses=0
   return
  end
  self.next_ask=self.clock+M.ASK_EVERY
  if d.busy then
   local known,busy=pcall(d.busy)
   if known and busy==true then clear();return end
  end
  local ok,down=pcall(d.ask,k.key)
  if not ok or (down~=true and down~=false) then
   self.cannot=self.cannot+1
   if self.cannot>=5 then self.off=true;say('INPUT REACH: the game cannot be asked which buttons it sees; this check is off | '..tostring(down)) end
   return
  end
  self.asked=self.asked+1
  if down then
   self.seen=self.seen+1
   back('button='..k.name)
   return
  end
  self.unseen=self.unseen+1
  self.misses=self.misses+1
  if self.misses<M.MISSES and not self.bad then return end
  self.out_misses=self.out_misses+1
  if not self.bad then
   self.bad=true;self.bad_at=self.clock;self.outages=self.outages+1
   self.status='Buttons are NOT reaching the game'
   say(string.format('INPUT REACH | the buttons reach the mod but NOT the game | held=%s | controls_locked_by=%s | outage=%d%s',k.name,locks_text(),self.outages,context()))
  end
  if self.out_misses>=M.FIX_MISSES-M.MISSES+1 then fix() end
 end
 function self:report_line()
  return string.format('INPUT REACH | asked=%d | game_saw=%d | game_did_not=%d | outages=%d | focus_steps=%d | out_now=%s | controls_locked_by=%s',
   self.asked,self.seen,self.unseen,self.outages,self.fixes,tostring(self.bad),locks_text())
 end
 return self
end
return M
