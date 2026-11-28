-- One-time saved-profile edit only. UI Direction X maps to rotation.Pitch.
local M={}
local catalog=require('libs/abiotic_profile_catalog')
local ranged={pistol=true,revolver=true,smg=true,rifle=true,shotgun=true,laser_pistol=true,heavy_energy=true,crossbow=true,bow=true,magbow=true,disk_launcher=true,net_launcher=true,rocket_launcher=true,flamethrower=true,vacuum=true,throwing_dart=true,living_ranged=true}
function M.is_ranged(p,key)
 if type(p)~='table' then return false end
 local asset=tostring(p.asset or p.source_asset or key or '')
 local raw=asset:lower()
 local special=catalog.asset_tag(asset)
 if special and not ranged[special] then return false end
 if raw:find('/weapons/melee/',1,true) or raw:find('/models/items/',1,true) then return false end
 if p.category=='melee' or p.category=='held_item' then return false end
 if p.placement_category and catalog.known[p.placement_category] and not ranged[p.placement_category] then return false end
 if special and ranged[special] then return true end
 if raw:find('/weapons/ranged/',1,true) or raw:find('/weapons/guns/',1,true) then return true end
 return ranged[key]==true or ranged[p.placement_category]==true or ranged[p.type_tag]==true or p.category=='ranged' or p.family=='ranged' or p.family=='living_ranged'
end
function M.apply(profiles)
 local changed=0
 for key,p in pairs(profiles or {}) do
  if M.is_ranged(p,key) and type(p.rotation)=='table' and p.rotation.Pitch~=-171 then
   p.rotation.Pitch=-171;changed=changed+1
  end
 end
 return changed
end
function M.run()
 local function log(s) pcall(function() uevr.params.functions.log_info('[AbioticFactorVR-RangedDirectionX] '..s) end) end
 local function read(path)
  local f=io.open(path,'rb');if not f then return nil end
  local size=f:seek('end') or 0;f:close();if size<2 then return nil end
  local ok,v=pcall(json.load_file,path);return ok and type(v)=='table' and v or nil
 end
 local function equal(a,b)
  if type(a)~=type(b) then return false end
  if type(a)~='table' then return a==b end
  for k,v in pairs(a) do if not equal(v,b[k]) then return false end end
  for k in pairs(b) do if a[k]==nil then return false end end
  return true
 end
 local function write(path,v)
  local ok,result=pcall(json.dump_file,path,v,4)
  return ok and result~=false and equal(read(path),v)
 end
 local done='abiotic_vr_ranged_direction_x_minus171_applied.json'
 local marker=read(done);if marker and marker.applied then return true end
 local paths={
  'abiotic_vr_v21_exact_weapon_profiles.json',
  'abiotic_vr_v23_4_weapon_type_profiles.json',
  'abiotic_vr_v38_29_66_category_profiles.json',
  'abiotic_vr_v38_29_77_exact_weapon_reset_defaults.json',
  'abiotic_vr_v38_29_77_type_weapon_reset_defaults.json',
  'abiotic_vr_v38_29_77_category_reset_defaults.json'}
 local tables={};for _,path in ipairs(paths) do tables[path]=read(path) end
 if not tables[paths[1]] then log('No live exact profiles found; edit postponed.');return false end
 local backup='abiotic_vr_before_ranged_direction_x_minus171.json'
 if not read(backup) and not write(backup,tables) then log('Backup failed; no profiles edited.');return false end
 local total=0
 for _,path in ipairs(paths) do
  local value=tables[path]
  if value then
   local changed=M.apply(value)
   if changed>0 and not write(path,value) then log('Write failed: '..path..'; retry on restart.');return false end
   total=total+changed
  end
 end
 if not write(done,{applied=true,direction_x=-171,changed_profiles=total}) then log('Marker failed; retry on restart.');return false end
 log('Applied Direction X / Pitch=-171 to ranged profiles only | changed='..total..' | all_other_fields_preserved=true')
 return true
end
return M
