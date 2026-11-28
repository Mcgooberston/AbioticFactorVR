-- Shared visual grip defaults. No controller or weapon transform writes.
local M={}
function M.resolve(asset,category)
 if tostring(category or 'none')=='none' then return 'open' end
 local a=tostring(asset or ''):lower()
 local function has(s) return a:find(s,1,true)~=nil end
 if category=='ranged' then
  if has('smg') or has('submachine') or has('machinepistol') or has('machine_pistol')
   or has('pistol') or has('revolver') or has('magnum') or has('handgun') then return 'pistol' end
  return 'longgun'
 end
 if has('spear') or has('javelin') or has('lance') then return 'longgun' end
 if has('knife') or has('dagger') or has('machete') then return 'knife' end
 if has('sword') or has('katana') or has('saber') or has('sabre') then return 'sword' end
 if has('axe') or has('hatchet') or has('hammer') or has('mallet') or has('sledge') then return 'axe' end
 return 'tool'
end
return M
