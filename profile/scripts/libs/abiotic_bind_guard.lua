-- V187/V188: keeps the VR laser pointer from saving "Left Mouse Button" into a
-- keybind, while still letting a VR player set one. The game's rebind box
-- (AutoSettings UBindCapturePrompt) takes the next mouse button or key.
-- While that box is open and the VR pointer is in use, the guard:
--   * never presses the left mouse button (a click already down is released
--     only after the box has gone),
--   * hands the select trigger to the game again once it has been let go, so
--     any controller button, the trigger included, can be the new key,
--   * closes the box with Escape after WAIT seconds if nothing was pressed.
-- V187 closed the box at once, which left no time to press anything.
-- Pure logic: the caller supplies the lookups and the key presses.
local M={}
M.POLL=0.2          -- s between looks for the box
M.RETRY_CLASS=5     -- s before looking for the class again when not loaded
M.WAIT=12           -- s the box may stay open
M.CLASS='Class /Script/AutoSettingsInput.BindCapturePrompt'

-- d={find_class=fn(name)->class|nil, instances=fn(class)->list, on_screen=fn(obj)->bool,
--    escape=fn()->bool, release=fn(), log=fn(text)}
function M.new(d)
 local g={open=false,cls=nil,next_poll=0,next_class=0,escaped=false,opened_at=0,
  held_release=false,trigger_free=false,cancels=0,opens=0}
 local function look(now)
  if not g.cls then
   if now<g.next_class then return false end
   g.next_class=now+M.RETRY_CLASS
   local ok,c=pcall(d.find_class,M.CLASS)
   if not ok or not c then return false end
   g.cls=c
  end
  local ok,list=pcall(d.instances,g.cls)
  if not ok or type(list)~='table' then return false end
  for _,o in ipairs(list) do
   local ok2,vis=pcall(d.on_screen,o)
   if ok2 and vis then return true end
  end
  return false
 end
 -- Call every input poll while the VR pointer is in use.
 -- Returns blocking, trigger_to_game:
 --   blocking: the box is open, the caller must not press the mouse
 --   trigger_to_game: leave the select trigger alone so the game can take it
 function g:update(now,pointer_on,mouse_down,trigger_down)
  self.last=now
  if now>=self.next_poll then
   self.next_poll=now+M.POLL
   local was=self.open
   self.open=look(now)
   if self.open and not was then
    self.opens=self.opens+1;self.escaped=false;self.opened_at=now;self.trigger_free=false
    if d.log then d.log('REBIND GUARD: the game is waiting for a new key | press a controller button within '..M.WAIT..' s | vr_pointer='..tostring(pointer_on)) end
   elseif was and not self.open then
    if d.log then d.log('REBIND GUARD: the rebind box closed | after_s='..string.format('%.1f',now-self.opened_at)) end
   end
  end
  if not self.open then
   if self.held_release then self.held_release=false;pcall(d.release) end
   return false,false
  end
  if not pointer_on then return false,false end
  if mouse_down then self.held_release=true end
  if not trigger_down then self.trigger_free=true end
  if not self.escaped and now-self.opened_at>=M.WAIT then
   self.escaped=true
   local ok,sent=pcall(d.escape)
   if ok and sent~=false then
    self.cancels=self.cancels+1
    if d.log then d.log('REBIND GUARD: nothing pressed, closed the rebind box with Escape | cancels='..self.cancels) end
   end
  end
  return true,self.trigger_free
 end
 return g
end
return M
