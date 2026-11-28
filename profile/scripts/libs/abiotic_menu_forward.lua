-- V180: on the start (main) menu the view stands a bit far back. While the
-- main menu level is loaded, UEVR's camera forward offset is moved forward by
-- s.forward cm; the player's own value is remembered and put back as soon as
-- the menu level is left (and at the next start if the game was closed on the
-- menu). Pure decisions; the UEVR calls are handed in.
-- d={settings, get() -> cm, set(cm), save(), log(msg)}
local M={}
M.DEFAULT=60
M.MAX=200
local function clamp(v,lo,hi) if v<lo then return lo elseif v>hi then return hi end;return v end
function M.new(d)
 local s=d.settings
 s.forward=clamp(tonumber(s.forward) or M.DEFAULT,0,M.MAX)
 local self={applied=0,base=nil,sets=0}
 function self:recover()
  local m=s.camera
  if type(m)=='table' and m.open==true and tonumber(m.base) then
   pcall(d.set,tonumber(m.base));m.open=false;pcall(d.save)
   d.log('MAIN MENU VIEW: UEVR camera forward offset was left moved by an earlier session; put back to '..tostring(m.base))
  end
 end
 -- in_menu: the main menu level is loaded
 function self:frame(in_menu)
  local want=in_menu and s.forward or 0
  if math.abs(want-self.applied)<0.5 then return end
  if self.base==nil then
   local ok,v=pcall(d.get)
   self.base=ok and tonumber(v) or 0
  end
  if want~=0 and not (type(s.camera)=='table' and s.camera.open) then s.camera={base=self.base,open=true};pcall(d.save) end
  pcall(d.set,self.base+want)
  self.applied=want;self.sets=self.sets+1
  if want==0 then
   if type(s.camera)=='table' then s.camera.open=false;pcall(d.save) end
   d.log('MAIN MENU VIEW: camera forward offset put back to '..tostring(self.base))
   self.base=nil
  else
   d.log('MAIN MENU VIEW: view moved '..tostring(want)..' cm forward (player value '..tostring(self.base)..')')
  end
 end
 function self:set_forward(v) s.forward=clamp(tonumber(v) or M.DEFAULT,0,M.MAX);pcall(d.save) end
 function self:shutdown() self:frame(false) end
 return self
end
-- V192: UEVR camera offsets left wrong by an earlier session, checked once at
-- start (after recover). UEVR saves its settings whenever its own menu closes;
-- if that happened on the start menu, the +step forward was saved as if it
-- were the player's value and the next start added step again (60, 120, ...).
-- forward: a whole number of steps is that leftover -> 0.
-- up / right: nothing in this mod or its shipped settings goes past MAX_UP /
-- MAX_RIGHT (a view 13 m under the floor was seen) -> 0.
-- Returns {forward=,right=,up=} holding only the values to write, or nil.
M.MAX_UP=100;M.MAX_RIGHT=50
function M.repair(forward,right,up,step)
 local out,any={},false
 forward=tonumber(forward) or 0;right=tonumber(right) or 0;up=tonumber(up) or 0;step=tonumber(step) or 0
 if step>0 and forward>=step-0.5 then
  local k=forward/step
  if math.abs(k-math.floor(k+0.5))<0.01 then out.forward=0;any=true end
 end
 if math.abs(forward)>M.MAX and out.forward==nil then out.forward=0;any=true end
 if math.abs(up)>M.MAX_UP then out.up=0;any=true end
 if math.abs(right)>M.MAX_RIGHT then out.right=0;any=true end
 return any and out or nil
end
-- the main menu level from a world / level name
function M.is_menu(name) return tostring(name or ''):lower():find('mainmenu',1,true)~=nil end
-- V180: UEVR's own menu (Insert) had shrunk to 0.9 in a player's config; the
-- shipped size is 2.281. Anything below MIN_UEVR_MENU is put back to it.
M.UEVR_MENU_SIZE=2.281
M.MIN_UEVR_MENU=1.5
function M.uevr_menu_size(current)
 local v=tonumber(current)
 if v~=nil and v<M.MIN_UEVR_MENU then return M.UEVR_MENU_SIZE end
 return nil
end
return M
