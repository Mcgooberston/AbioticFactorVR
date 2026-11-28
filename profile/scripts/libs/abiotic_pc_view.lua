-- V97: the world stays still while an in-game PC is open.
--
-- What went wrong (V96 run): with UEVR's aim method on "right controller",
-- UEVR turns the game's view direction with the controller every frame and,
-- to keep the picture steady, turns its own view offset the opposite way by
-- the same amount. At a PC the core pins the game's view direction (so the
-- view cannot wander behind the screen) - 6795 repairs in 6795 frames - which
-- leaves only UEVR's opposite turn: the whole world swings against every
-- sideways movement of the right hand.
--
-- While a PC is open UEVR's aim is therefore switched off (aim method 0,
-- "game"). UEVR then leaves both the view direction and its offset alone;
-- head movement still works as always, and the hands, the pointer and the
-- clicks do not depend on the aim method. The player's own aim method comes
-- back the moment the PC closes, and at the next start if the game was closed
-- (or UEVR saved its settings) with a PC open.
--
-- Pure decisions here; UEVR calls are handed in.
local M={}
M.OFF=0 -- UEVR's "game" aim method: UEVR does not touch the view direction
function M.new(d)
 local s=d.settings
 if s.still_view==nil then s.still_view=true end
 local self={base=nil,reasserts=0,sessions=0,status='No PC open'}
 function self:opened()
  if self.base then return end
  if s.still_view==false then self.status='Off (switch in the menu)';return end
  -- A two-hand grip may have changed the aim method; let it put its own back first.
  if d.release then pcall(d.release) end
  local ok,method=pcall(d.get)
  method=ok and tonumber(method) or nil
  if not method then d.log('PC VIEW: UEVR aim method could not be read; the view is left as it is');return end
  if method==M.OFF then
   -- V123: aim already off (e.g. left so by a game that was closed mid-menu). With
   -- d.assume (the main menu) the view is still held, and that method comes back on leaving.
   if not d.assume then self.status='Aim already off';return end
   self.base=d.assume;self.reasserts=0;self.sessions=self.sessions+1
   s.aim={base=d.assume,open=true};pcall(d.save)
   self.status='World held still (aim was already off)'
   d.log(string.format('PC VIEW: world held still | UEVR aim was already off; method %d comes back when the PC is closed',d.assume))
   return
  end
  local set_ok,err=pcall(d.set,M.OFF)
  if not set_ok then d.log('PC VIEW: UEVR aim could not be switched off: '..tostring(err));return end
  self.base=method;self.reasserts=0;self.sessions=self.sessions+1
  self.repairs_at_open=d.repairs and d.repairs() or nil
  s.aim={base=method,open=true};pcall(d.save)
  self.status='World held still (aim paused)'
  d.log(string.format('PC VIEW: world held still | UEVR aim method %d -> %d while the PC is open',method,M.OFF))
 end
 -- Every frame while the PC is open: nothing else may switch the aim back on.
 function self:frame()
  if not self.base then return end
  local ok,method=pcall(d.get)
  if ok and tonumber(method)~=M.OFF then
   pcall(d.set,M.OFF);self.reasserts=self.reasserts+1
  end
 end
 function self:closed(reason)
  if not self.base then self.status='No PC open';return end
  local base=self.base
  self.base=nil
  local ok,err=pcall(d.set,base)
  if type(s.aim)=='table' then s.aim.open=false end
  pcall(d.save)
  local repairs='n/a'
  if self.repairs_at_open and d.repairs then repairs=tostring((d.repairs() or 0)-self.repairs_at_open) end
  d.log(string.format('PC VIEW: aim method back to %d | reason=%s | ok=%s | switched_off_again=%d | view_direction_repairs_while_open=%s%s',
   base,tostring(reason),tostring(ok),self.reasserts,repairs,ok and '' or (' | error='..tostring(err))))
  self.status='No PC open'
 end
 return self
end
-- At start: an aim method left switched off by an earlier session. Returns
-- the method to put back, or nil.
function M.leftover(current,memory)
 current=tonumber(current)
 if current~=M.OFF or type(memory)~='table' or memory.open~=true then return nil end
 local base=tonumber(memory.base)
 if not base or base==M.OFF then return nil end
 return base
end
return M
