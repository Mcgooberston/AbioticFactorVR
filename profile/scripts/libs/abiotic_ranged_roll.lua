-- V148: user request: Direction Z (barrel tilt / Roll) is 75 for every ranged
-- weapon. Only the Roll of ranged placement profiles is changed; XYZ, pitch,
-- yaw, scale and grips are untouched. Throwables (grenades, darts) are not guns.
local M={}
M.ROLL=75
M.tags={pistol=true,revolver=true,smg=true,rifle=true,shotgun=true,laser_pistol=true,heavy_energy=true,crossbow=true,bow=true,
 magbow=true,disk_launcher=true,net_launcher=true,rocket_launcher=true,flamethrower=true,vacuum=true,living_ranged=true}
local function set(t)
 if type(t)~='table' then return false end
 if type(t.rotation)~='table' then return false end
 t.rotation.Roll=M.ROLL;return true
end
function M.apply(exact,types,categories,classify)
 local n={exact=0,types=0,categories=0}
 for key,v in pairs(exact or {}) do
  -- V149: a profile the classifier cannot read is skipped (V148 stopped on one)
  local ok,tag=pcall(classify,v,key)
  if type(v)=='table' and ok and M.tags[tag] and set(v) then n.exact=n.exact+1 end
 end
 for tag in pairs(M.tags) do
  if set((types or {})[tag]) then n.types=n.types+1 end
  if set((categories or {})[tag]) then n.categories=n.categories+1 end
 end
 return n
end
return M
