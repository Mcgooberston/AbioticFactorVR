-- V345: the line at the top of Start Here that says whether the required UE4SS companion
-- (AFVRBridge) is there. Pure text; the check itself is in ..._v156_recoil_touch.lua.
local M={VERSION='V345'}
M.PARTS='melee hits, punches, use by touch, shots from the barrel and muzzle flashes'
M.HOW='Close the game, copy the ue4ss folder from REQUIRED_UE4SS_COMPANION in the mod zip into the game\'s Win64 folder, start again.'
-- state: 'fine' | 'old' | 'missing'; version: the companion's (nil = older than V313); needs: the lowest that works
function M.text(state,version,needs)
 if state=='fine' then return 'UE4SS companion: found (V'..tostring(version)..').' end
 if state=='old' then
  return '!! UE4SS COMPANION TOO OLD ('..(version and ('V'..tostring(version)) or 'older than V313')..', this version needs V'..tostring(needs)
   ..' or later): '..M.PARTS..' may not work. '..M.HOW
 end
 if state=='missing' then
  return '!! UE4SS COMPANION NOT FOUND: '..M.PARTS..' do NOT work without it. Install UE4SS for Abiotic Factor first. '..M.HOW
 end
 return 'UE4SS companion: not checked yet (it is checked once you are in the game)'
end
return M
