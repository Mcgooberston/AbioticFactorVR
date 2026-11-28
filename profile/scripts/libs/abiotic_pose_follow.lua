-- V96: the visible gun follows the game's own (hidden) gun for as long as the
-- game is really animating it.
--
-- Before V96 the barrel script copied the hidden gun's pose onto the visible
-- gun for a fixed number of controller polls: 180 after the reload button, 10
-- after a shot. A reload that runs longer than that (slow reloads at low
-- skill, shell-by-shell reloads, a reload the game started by itself on an
-- empty magazine, a shot fired during a reload) was cut off part-way, and the
-- visible gun stayed in that half-finished pose until the next shot.
--
-- Now the copying is driven by what the game is doing:
--  * the character's own "is reloading" flag, and
--  * whether the hidden gun is playing an animation,
-- and it goes on for a short tail after both have stopped, so the last thing
-- copied is always the gun at rest.
--
-- The fixed windows in the barrel script are untouched; this only adds to them.
-- Pure decisions here; the game calls are handed in.
local M={}
M.TAIL=0.75        -- s of copying after the last sign of animation (covers the blend back to rest)
M.RELOAD_MIN=1.0   -- s of copying after the reload button, signs or no signs
M.FIRE_MIN=0.30    -- s after a shot
M.RESUME=0.30      -- s after a menu closes: catch up with whatever happened meanwhile
M.IDLE_CHECK=0.10  -- s between looks for an animation nobody announced
M.HOLD=1.0         -- s of doing nothing after a copy was refused (the pair is not the held weapon)
M.MAX_SIGN=40      -- a sign that stays on longer than this is not believed until it goes off once
M.MAX_LOGGED=30       -- reloads
M.MAX_LOGGED_OTHER=8  -- shots and other animations
M.OLD_RELOAD_POLLS=180 -- the fixed window before V96, for the log
function M.new(d)
 local self={active=false,hold_until=-100,stop_at=0,checked=-100,runs=0,logged=0,logged_other=0,copies_total=0,
  reload_on=nil,anim_on=nil,reload_untrusted=false,anim_untrusted=false,status='idle'}
 local run=nil
 local function finish(now,reason)
  if not run then self.active=false;return end
  local lasted=now-run.started
  self.active=false;self.status='idle'
  -- Every reload is worth a line; the rest only a few times.
  local is_reload=run.kind=='reload' or run.kind=='game reload'
  local count=is_reload and 'logged' or 'logged_other'
  if self[count]<(is_reload and M.MAX_LOGGED or M.MAX_LOGGED_OTHER) then
   self[count]=self[count]+1
   local old='not reached'
   if run.old_window then old=string.format('%.2fs',run.old_window) end
   d.log(string.format('POSE FOLLOW end | started_by=%s | reason=%s | lasted=%.2fs | copies=%d | game_reloading_for=%.2fs | gun_animating_for=%.2fs | fixed_window_before_v96=%s%s',
    run.kind,tostring(reason),lasted,run.copies,run.reload_time,run.anim_time,
    run.kind=='reload' and old or 'n/a',
    (run.kind=='reload' and run.old_window and lasted>run.old_window+M.TAIL) and ' (the old window would have stopped early)' or ''))
  end
  run=nil
 end
 -- kind: 'reload' (button), 'fire' (trigger), 'resume' (a menu closed).
 function self:event(kind,now)
  local keep=kind=='reload' and M.RELOAD_MIN or (kind=='fire' and M.FIRE_MIN or M.RESUME)
  if now+keep>self.stop_at then self.stop_at=now+keep end
  if kind=='reload' then self.reload_polls=0;self.reload_pressed=now end
  if run then
   if kind=='reload' then run.kind='reload' end
  elseif kind=='reload' or not self.pending_kind then self.pending_kind=kind end
 end
 -- One sign: believed unless it has been on without a break for too long.
 local function sign(name,value,now)
  local on_key,untrusted_key=name..'_on',name..'_untrusted'
  if value~=true then self[on_key]=nil;self[untrusted_key]=false;return false end
  if not self[on_key] then self[on_key]=now end
  if now-self[on_key]>M.MAX_SIGN then
   if not self[untrusted_key] then
    self[untrusted_key]=true
    if self.logged<M.MAX_LOGGED then
     self.logged=self.logged+1
     d.log(string.format('POSE FOLLOW: "%s" has been on for %.0fs without a break; ignored until it goes off once',name=='reload' and 'game is reloading' or 'gun is animating',M.MAX_SIGN))
    end
   end
   return false
  end
  return true
 end
 -- Every controller poll while a gun is held. copied: the barrel script's own
 -- fixed window already copied the pose on this poll.
 function self:poll(now,copied)
  if self.reload_polls then
   self.reload_polls=self.reload_polls+1
   if self.reload_polls==M.OLD_RELOAD_POLLS then
    if run then run.old_window=now-(self.reload_pressed or now) end
    self.reload_polls=nil
   end
  end
  local reloading,animating=false,false
  if now<self.hold_until then return false end
  if self.active or now-self.checked>=M.IDLE_CHECK then
   local step=math.min(0.25,math.max(0,now-self.checked))
   self.checked=now
   local ok,r,a=pcall(d.signals)
   if ok then
    reloading,animating=sign('reload',r,now),sign('anim',a,now)
    if run then
     if reloading then run.reload_time=run.reload_time+step end
     if animating then run.anim_time=run.anim_time+step end
    end
   end
   if (reloading or animating) and now+M.TAIL>self.stop_at then self.stop_at=now+M.TAIL end
  end
  local want=now<self.stop_at
  if want and not self.active then
   self.active=true;self.runs=self.runs+1
   run={kind=self.pending_kind or ((reloading and 'game reload') or 'game animation'),started=now,copies=0,reload_time=0,anim_time=0}
   self.pending_kind=nil
   self.status='following ('..run.kind..')'
  end
  if not self.active then self.pending_kind=nil;return false end
  if not want then finish(now,'animation over');return false end
  if not copied then
   local ok,done=pcall(d.copy)
   if not ok or done==false then
    -- The pair is no longer the held weapon: stop at once and quietly.
    self.stop_at=0;self.hold_until=now+M.HOLD;finish(now,'weapon changed');return false
   end
  end
  run.copies=run.copies+1;self.copies_total=self.copies_total+1
  return true
 end
 -- The held weapon changed or the world is going away.
 function self:cancel(now,reason)
  self.stop_at=0;self.pending_kind=nil;self.reload_polls=nil;self.hold_until=-100
  self.reload_on=nil;self.anim_on=nil;self.reload_untrusted=false;self.anim_untrusted=false
  if self.active then finish(now or (run and run.started) or 0,reason or 'cancelled') end
 end
 return self
end
return M
