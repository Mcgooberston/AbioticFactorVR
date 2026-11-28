-- Gameplay crosshair is separate from the menu cursor and VR surface dot.
local M={}
function M.gameplay(text)
 text=tostring(text or ''):lower()
 return text:find('crosshair',1,true)~=nil or text:find('cross_hair',1,true)~=nil
  or text:find('reticle',1,true)~=nil or text:find('reticule',1,true)~=nil
  or text:find('aimdot',1,true)~=nil or text:find('aim_dot',1,true)~=nil
  or text:find('aimpoint',1,true)~=nil
end
-- V82: W_HUD_Crosshair doubles as the RIGHT-controller pointer in menus. It
-- must be recognised from the widget's own name, because the same widget is
-- reachable both as a root and as a child of W_PlayerHUD_Main.
function M.menu_pointer(text)
 return tostring(text or ''):lower():find('w_hud_crosshair',1,true)~=nil
end
function M.opacity(entry,mode,original)
 -- W_HUD_Crosshair is also the existing menu pointer. Hide gameplay only.
 if entry.gameplay and entry.menu_pointer~=true then return 0 end
 if entry.gameplay and mode~='viewport' and mode~='pc_viewport' then return 0 end
 if mode=='inactive' or mode=='world_widget' then return 0 end
 return original or 1
end
return M
