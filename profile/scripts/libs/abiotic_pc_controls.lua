-- V94: using an in-game PC with the RIGHT stick.
--
-- While a PC is open the core already takes the RIGHT stick away from the
-- game (so the view cannot turn behind the screen). That leaves the stick
-- free, and this gives it two jobs:
--  * up / down    : scroll the list the pointer is over;
--  * left / right : make the whole screen smaller / bigger, live.
-- The screen is also shown bigger than the normal menus for as long as the PC
-- is open. The size is UEVR's own "UI size"; the player's own value is put
-- back the moment the PC closes (and at the next start if the game was closed
-- with a PC open).
--
-- Pure decisions here; the game calls are handed in.
local M={}
M.DEAD=0.25            -- stick travel ignored for scrolling
M.ZOOM_DEAD=0.6        -- sideways travel needed to resize (deliberate push)
M.SCROLL_SPEED=1500    -- list pixels per second at full stick
M.ZOOM_SPEED=0.6       -- size steps per second at full stick
M.ZOOM_MIN,M.ZOOM_MAX=1.0,2.5
local function clamp(x,low,high) if x<low then return low elseif x>high then return high end return x end
function M.new(d)
 local s=d.settings
 if s.zoom_enabled==nil then s.zoom_enabled=true end
 if s.scroll==nil then s.scroll=true end
 if s.zoom_stick==nil then s.zoom_stick=true end
 s.zoom=clamp(tonumber(s.zoom) or 1.5,M.ZOOM_MIN,M.ZOOM_MAX)
 local self={open=false,axis=nil,dirty=false,applied=nil,scroll_calls=0,scroll_moves=0,zoom_changes=0,sessions=0,status='No PC open'}
 local function apply_zoom()
  local want=s.zoom_enabled and s.zoom or 1.0
  if self.applied==want then return end
  local ok,real=pcall(d.set_zoom,want)
  if ok then
   self.real=tonumber(real) or want
   -- UEVR has a largest UI size: the setting never runs past what is shown,
   -- so pushing the stick back the other way responds at once.
   if s.zoom_enabled and self.real<want-0.001 then s.zoom=math.max(M.ZOOM_MIN,self.real);want=s.zoom end
   self.applied=want
  else d.log('PC CONTROLS: size could not be set: '..tostring(real)) end
 end
 function self:opened()
  if self.open then return end
  self.open=true;self.axis=nil;self.applied=nil;self.sessions=self.sessions+1
  local ok,err=pcall(d.begin)
  if not ok then d.log('PC CONTROLS: begin failed: '..tostring(err)) end
  apply_zoom()
  d.log(string.format('PC CONTROLS on | screen_size=x%.2f (asked x%.2f) | stick_scroll=%s | stick_resize=%s',
   self.real or 1,s.zoom_enabled and s.zoom or 1,tostring(s.scroll),tostring(s.zoom_stick)))
 end
 function self:closed(reason)
  if not self.open then return end
  self.open=false;self.axis=nil;self.applied=nil
  local ok,err=pcall(d.finish)
  if not ok then d.log('PC CONTROLS: the normal screen size could not be put back: '..tostring(err)) end
  if self.dirty then self.dirty=false;pcall(d.save) end
  d.log(string.format('PC CONTROLS off | reason=%s | scroll_calls=%d | scroll_moves=%d | size_changes=%d',
   tostring(reason),self.scroll_calls,self.scroll_moves,self.zoom_changes))
  self.status='No PC open'
 end
 -- Every frame while the PC is open. x,y: RIGHT stick, -1..1, up is +y.
 function self:frame(dt,x,y)
  if not self.open then return end
  dt=clamp(tonumber(dt) or 0,0,0.1)
  x=clamp(tonumber(x) or 0,-1,1);y=clamp(tonumber(y) or 0,-1,1)
  local ax,ay=math.abs(x),math.abs(y)
  -- One job at a time: the axis that was pushed first keeps the stick until it
  -- is let go, so scrolling never resizes and resizing never scrolls.
  if self.axis=='y' and ay<M.DEAD*0.8 then self.axis=nil end
  if self.axis=='x' and ax<M.ZOOM_DEAD*0.8 then self.axis=nil end
  if not self.axis then
   if s.scroll and ay>=M.DEAD and ay>=ax then self.axis='y'
   elseif s.zoom_stick and s.zoom_enabled and ax>=M.ZOOM_DEAD and ax>ay*1.5 then self.axis='x' end
  end
  if self.axis=='y' and s.scroll then
   local amount=((ay-M.DEAD)/(1-M.DEAD))^1.6*M.SCROLL_SPEED*dt
   if amount>0 then
    -- Stick up shows what is above: the scroll offset goes down.
    local ok,moved=pcall(d.scroll,(y>0 and -1 or 1)*amount,dt)
    self.scroll_calls=self.scroll_calls+1
    if ok and moved then self.scroll_moves=self.scroll_moves+1 end
    if not ok and not self.scroll_fault then self.scroll_fault=true;d.log('PC CONTROLS: scrolling failed: '..tostring(moved)) end
   end
  elseif self.axis=='x' then
   local before=s.zoom
   s.zoom=clamp(s.zoom+(x>0 and 1 or -1)*((ax-M.ZOOM_DEAD)/(1-M.ZOOM_DEAD)+0.25)*M.ZOOM_SPEED*dt,M.ZOOM_MIN,M.ZOOM_MAX)
   if s.zoom~=before then self.dirty=true;self.zoom_changes=self.zoom_changes+1;apply_zoom() end
  elseif self.dirty then
   -- Stick released after a resize: remember the size.
   self.dirty=false;pcall(d.save)
  end
  if self.applied~=(s.zoom_enabled and s.zoom or 1.0) then apply_zoom() end
  self.status=string.format('PC open: screen x%.2f%s',self.real or 1,self.axis=='y' and ', scrolling' or (self.axis=='x' and ', resizing' or ''))
 end
 return self
end
-- Which UI size to use for a zoom, and whether a saved UEVR value is one of
-- ours left behind (the game was closed, or UEVR saved its settings, with a
-- PC open). base: the player's own UI size.
function M.zoomed_size(base,zoom,max_size)
 return math.min(tonumber(max_size) or 10,(tonumber(base) or 0)*(tonumber(zoom) or 1))
end
function M.leftover(current,memory)
 current=tonumber(current)
 if not current or type(memory)~='table' then return nil end
 local base=tonumber(memory.base)
 if not base or base<=0 then return nil end
 if memory.open==true and math.abs(current-base)>0.0005 then return base end
 local zoomed=tonumber(memory.zoomed)
 if zoomed and math.abs(zoomed-base)>0.005 and math.abs(current-zoomed)<0.0015 then return base end
 return nil
end
return M
