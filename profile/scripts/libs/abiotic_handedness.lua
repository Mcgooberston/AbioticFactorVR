-- V346: left-handed play, first step.
--
-- The whole mod is written for a weapon in the RIGHT hand: the game puts every item on its
-- right hand, and some 500 places in these scripts say "right" for the weapon hand and
-- "left" for the helping hand. Rewriting each of them is not what this does. It swaps which
-- CONTROLLER each of those words means, in the few places where a word meets a controller:
--
--   * which controller index / input source "right" and "left" are (M.right_index() ...),
--   * which hand a tracked part is bound to (M.physical(hand)),
--   * UEVR's own "swap controller inputs" (buttons, triggers, sticks) and its aim method.
--
-- With the switch on, everything the mod calls the right hand (weapon, pointer, trigger,
-- holsters) is your LEFT hand, and everything it calls the left hand (tablet, magazine,
-- foregrip, hotbar wheel, watch) is your RIGHT hand. Off, every function here returns
-- exactly what the scripts asked UEVR for before, so nothing changes for right-handers.
--
-- The switch is read once at start (data\abiotic_vr_menu.json, see libs/abiotic_build.lua):
-- tracked parts are bound to a hand when they are made, so it takes a game restart.
--
-- NOT done yet (see WHATS_NEW): the hand models are not mirrored, places beside the body
-- (the reload shoulder, holsters) are not mirrored, texts still say RIGHT / LEFT.
local M={VERSION='V346',left=false}

M.LEFT,M.RIGHT,M.HMD=0,1,2 -- UEVR's "Handed" numbers
M.AIM_RIGHT,M.AIM_LEFT,M.AIM_TWO_RIGHT,M.AIM_TWO_LEFT=2,3,4,5 -- UEVR's aim methods

-- the hand a tracked part is really bound to, for the hand the scripts name
function M.physical(hand)
 if not M.left then return hand end
 if hand==M.LEFT then return M.RIGHT end
 if hand==M.RIGHT then return M.LEFT end
 return hand
end
-- the same for sides written as -1 (left) / 1 (right)
function M.side(side)
 if M.left and (side==1 or side==-1) then return -side end
 return side
end
-- UEVR aim methods: {the weapon hand, two hands led by the weapon hand, two hands led by the other}
function M.aim_methods()
 if M.left then return M.AIM_LEFT,M.AIM_TWO_LEFT,M.AIM_TWO_RIGHT end
 return M.AIM_RIGHT,M.AIM_TWO_RIGHT,M.AIM_TWO_LEFT
end
-- an aim method stored by a session with the other handedness -> this session's (others unchanged)
function M.aim_for_session(method)
 method=tonumber(method)
 if method==nil then return nil end
 local weapon,two=M.aim_methods()
 if method==M.AIM_RIGHT or method==M.AIM_LEFT then return weapon end
 if method==M.AIM_TWO_RIGHT or method==M.AIM_TWO_LEFT then return two end
 return method
end

-- ---- the running game (uevr is looked up when called, never when this file loads) -----------
-- v: the UEVR "vr" table when the caller was handed one (libraries tested with stand-ins)
local function vr(v) return v or uevr.params.vr end
function M.right_index(v) v=vr(v);if M.left then return v.get_left_controller_index() end;return v.get_right_controller_index() end
function M.left_index(v) v=vr(v);if M.left then return v.get_right_controller_index() end;return v.get_left_controller_index() end
function M.right_source(v) v=vr(v);if M.left then return v.get_left_joystick_source() end;return v.get_right_joystick_source() end
function M.left_source(v) v=vr(v);if M.left then return v.get_right_joystick_source() end;return v.get_left_joystick_source() end

-- Once at start. was_left: the switch as it was when the mod last set UEVR up (nil = never).
-- Returns what was done, for the log.
function M.apply(get_mod_value,set_mod_value,was_left)
 local done={}
 if M.left then
  if tostring(get_mod_value('VR_SwapControllerInputs'))~='true' then set_mod_value('VR_SwapControllerInputs','true');done[#done+1]='controller inputs swapped' end
 elseif was_left==true then
  set_mod_value('VR_SwapControllerInputs','false');done[#done+1]='controller inputs put back'
 end
 if M.left or was_left==true then
  local now=tonumber(get_mod_value('VR_AimMethod'))
  local want=M.aim_for_session(now)
  if now~=nil and want~=nil and want~=now then set_mod_value('VR_AimMethod',tostring(want));done[#done+1]='aim method '..now..' -> '..want end
 end
 return done
end

rawset(_G,'AFVR_HANDS',M)
return M
