-- V94: notice when the headset software stops giving the game the controllers.
--
-- What happened (V93 run, and for a few seconds in V86/V89/V90): while an
-- in-game PC was open the VR runtime took "focus" away from the game
-- (OpenXR session state FOCUSED -> VISIBLE). Without focus the game gets no
-- controller tracking: the hands freeze where they were, UEVR falls back to
-- aiming with the head after 30 s, and it looks as if the whole mod broke.
-- In V93 the focus never came back because the PC was left with its on-screen
-- "log out" button.
--
-- The mod cannot see the session state, but it can see its effects:
--  * both controller poses stop changing completely (a tracked controller
--    always moves a little, even lying on a table); or
--  * both controllers are reported at exactly the same place (what UEVR gives
--    when it has no valid pose: seen in the V90 and V93 logs); or
--  * UEVR itself says it is no longer using the controllers. It does that
--    after 30 s without any button input, and from then on it stops moving
--    the hands and aims with the head - the stage where "everything broke".
-- V95: the last two were added because a 3 s focus loss in the V94 run did not
-- freeze the poses and went unnoticed.
--
-- What this does:
--  * logs TRACKING LOST / TRACKING BACK with what was open and which buttons
--    were pressed just before, so the cause can be pinned down;
--  * checks whether a text field has keyboard focus. The best explanation so
--    far is that a text field on the PC makes Steam bring up its on-screen
--    keyboard, which takes the focus, and that "log out" closes the PC
--    without giving it back;
--  * hands keyboard focus back to the game (the same thing the game does when
--    a menu closes normally) and logs whether tracking returned.
-- It never touches hands, weapons, HUD or any calibration.
local M={}
M.FROZEN_AFTER=0.75      -- seconds of completely unchanged poses = lost
M.RETRY_AFTER={1.5,8.0}  -- seconds after the loss for further release attempts
M.MAX_EDGES=6
M.MAX_LOGGED=40          -- losses written to the log in one session
function M.new(d)
 local log=d.log
 local self={lost=false,frozen=0,clock=0,last=nil,lost_at=nil,losses=0,returns=0,releases=0,
  release_count=0,last_release=nil,pointer_was=false,edges={},mask=0,status='Controllers tracked',longest=0}
 -- mask: the gamepad button bits the game is being given. Only presses are kept.
 function self:buttons(mask)
  mask=math.tointeger(tonumber(mask) or 0) or 0
  if mask==self.mask then return end
  local pressed=mask&~self.mask
  self.mask=mask
  if pressed~=0 then
   local e=self.edges
   e[#e+1]={at=self.clock,bits=pressed}
   if #e>M.MAX_EDGES then table.remove(e,1) end
  end
 end
 local function edges_text()
  local parts={}
  for _,e in ipairs(self.edges) do parts[#parts+1]=string.format('0x%04X %.1fs before',e.bits,self.clock-e.at) end
  return #parts>0 and table.concat(parts,', ') or 'none'
 end
 local function release(why)
  if self.release_count>=1+#M.RETRY_AFTER then return false end
  self.release_count=self.release_count+1;self.releases=self.releases+1
  local ok,err=pcall(d.release_focus)
  self.last_release=self.clock
  if self.losses<=M.MAX_LOGGED or not ok then log(string.format('TRACKING: keyboard focus handed back to the game | attempt=%d | reason=%s | ok=%s%s',
   self.release_count,tostring(why),tostring(ok),ok and '' or (' | error='..tostring(err)))) end
  return ok
 end
 local function context()
  local ok,text=pcall(d.context)
  return ok and tostring(text) or 'context unavailable'
 end
 function self:tick(dt)
  -- A loading hitch must not count as seconds of lost tracking.
  dt=math.max(0,math.min(0.25,tonumber(dt) or 0))
  self.clock=self.clock+dt
  local ok,p=pcall(d.poses)
  if not ok or type(p)~='table' or #p==0 then return end
  local last=self.last
  local same=last~=nil and #last==#p
  if same then
   for i=1,#p do if p[i]~=last[i] then same=false;break end end
  end
  if not last or #last~=#p then last={};self.last=last end
  for i=1,#p do last[i]=p[i] end
  local pointer=d.pointer_active()==true
  -- Both controllers in exactly one place, or UEVR not using them, counts the same as frozen.
  local why='both controller poses stopped changing'
  if not same and #p>=14 and p[1]==p[8] and p[2]==p[9] and p[3]==p[10] then
   same=true;why='both controllers are reported at the same place'
  end
  if not same and d.using then
   local known,using=pcall(d.using)
   if known and using==false then same=true;why='UEVR has stopped using the controllers (no button input reached it for 30 s)' end
  end
  if same then
   self.frozen=self.frozen+dt;self.why=why
  else
   if self.lost then
    local gone=self.clock-self.lost_at
    self.returns=self.returns+1;self.longest=math.max(self.longest,gone)
    if self.losses<=M.MAX_LOGGED then log(string.format('TRACKING BACK | lost_for=%.1fs | focus_releases=%d | since_last_release=%s | %s',
     gone,self.release_count,self.last_release and string.format('%.1fs',self.clock-self.last_release) or 'none',context())) end
    self.status='Controllers tracked'
   end
   self.frozen=0;self.lost=false;self.lost_at=nil;self.release_count=0;self.last_release=nil
  end
  if not self.lost and self.frozen>=M.FROZEN_AFTER then
   self.lost=true;self.lost_at=self.clock-self.frozen;self.losses=self.losses+1
   local field=nil
   local found,name=pcall(d.text_focus)
   if found then field=name end
   if self.losses<=M.MAX_LOGGED then log(string.format('TRACKING LOST | %s | loss=%d | text_field_with_keyboard_focus=%s | buttons_pressed_before=%s | %s',
    tostring(self.why),self.losses,tostring(field or 'none'),edges_text(),context())) end
   self.status='Controllers NOT tracked: '..tostring(self.why)
   if field then release('a text field had keyboard focus')
   elseif not pointer then release('no menu open') end
  elseif self.lost then
   local gone=self.clock-self.lost_at
   if self.pointer_was and not pointer then
    release('menu or PC closed while lost')
   elseif not pointer then
    local due=M.RETRY_AFTER[self.release_count]
    if due and gone>=due then release(string.format('still lost after %.0fs',gone)) end
   end
  end
  self.pointer_was=pointer
 end
 function self:report_line()
  return string.format('TRACKING | lost_now=%s | losses=%d | returns=%d | longest_loss=%.1fs | focus_releases=%d',
   tostring(self.lost),self.losses,self.returns,self.longest,self.releases)
 end
 return self
end
return M
