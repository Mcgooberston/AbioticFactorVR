-- Restore the pre-V78 saved profile tables before V77 loads them.
-- Startup only; no controller/material/world access and no tick callbacks.
local M={}
function M.run()
 local function log(s)
  local text='[AbioticFactorVR-V77-Rollback] '..s
  if not pcall(function() uevr.params.functions.log_info(text) end) then print(text) end
 end
 local function load(path)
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
 local function save(path,value)
  local ok,result=pcall(json.dump_file,path,value,4)
  return ok and result~=false and equal(load(path),value)
 end
 local done='abiotic_vr_v38_29_78_rollback_to_v77_applied.json'
 local marker=load(done)
 if marker and marker.applied then return true end
 local original=load('abiotic_vr_v38_29_78_before_item_categories.json')
 if not original or type(original.exact)~='table' or type(original.types)~='table' or type(original.categories)~='table' then
  log('Pre-V78 profile backup unavailable; current saved files left intact. V77 code restored.')
  return false
 end
 local paths={exact='abiotic_vr_v21_exact_weapon_profiles.json',types='abiotic_vr_v23_4_weapon_type_profiles.json',categories='abiotic_vr_v38_29_66_category_profiles.json'}
 local archive='abiotic_vr_v38_29_78_before_rollback_archive.json'
 if not load(archive) then
  local current={}
  for key,path in pairs(paths) do current[key]=load(path) end
  if not save(archive,current) then log('Archive failed; saved files left intact.');return false end
 end
 for _,key in ipairs({'exact','types','categories'}) do
  if not save(paths[key],original[key]) then
   log('Restore incomplete: '..paths[key]..'; marker not written, retry on next restart.');return false
  end
 end
 -- Reset options must use the same latest pre-update fits, not older V77 fits.
 for _,entry in ipairs({{'exact','exact_weapon'},{'types','type_weapon'},{'categories','category'}}) do
  local path='abiotic_vr_v38_29_77_'..entry[2]..'_reset_defaults.json'
  if not save(path,original[entry[1]]) then log('Reset checkpoint failed; retry on next restart.');return false end
 end
 if not save(done,{applied=true,source='abiotic_vr_v38_29_78_before_item_categories.json'}) then
  log('Restore completed but marker save failed; retry on next restart.');return false
 end
 log('Restored pre-V78 exact/type/category fits and reset defaults. V77 runtime reinstated; later edits preserved.')
 return true
end
return M
