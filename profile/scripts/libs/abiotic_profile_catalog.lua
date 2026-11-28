-- Canonical placement groups. Legacy names are migration inputs, never UI entries.
local M={}
M.tags={'pistol','revolver','smg','rifle','shotgun','laser_pistol','heavy_energy','crossbow','bow','magbow','disk_launcher','net_launcher','rocket_launcher','flamethrower','vacuum','throwing_dart','grenade','thrown_explosive','living_ranged',
'spear','pickaxe','hatchet_axe','hammer','knife','tech_blade','sword','baton_club','flail','crowbar','wrench','drill','flashlight','scanner','screwdriver','fishing_rod','gauntlet','shield',
'item_cookware_pot','item_cookware_pan','item_cup','item_bottle','item_can','item_small_container','item_case','item_document','item_fish','item_food_small','item_food_bowl','item_food_packaged','item_food_raw','item_ingredient','item_syringe','item_bandage','item_splint','item_medical','item_electronic','item_teleporter','item_electronic_component','item_creature_part','item_creature','item_long_material','item_resource','item_artifact','item_headwear','item_helmet','item_clothing','item_ammo','item_key','item_light','item_optic','item_pack','item_trinket','item_wearable_body','item_wearable_limb','item_misc'}
M.known={};for _,tag in ipairs(M.tags) do M.known[tag]=true end
function M.session_category(asset)
 local text=tostring(asset):lower():gsub('[^%w]','')
 for _,entry in ipairs({{'slushiebomb','thrown_explosive'},{'personalteleporter','item_teleporter'},{'drilllabs','drill'},{'magbow','magbow'}}) do
  if text:find(entry[1],1,true) then return entry[2] end
 end
end
function M.generic_session_category(asset)
 local raw=tostring(asset):lower();local text=raw:gsub('[^%w]','')
 if raw:find('/models/weapons/',1,true) or raw:find('/items/tools/',1,true) then return nil end
 if raw:find('/characters/armor/',1,true) or raw:find('/items/armor/',1,true) or raw:find('/items/clothing/',1,true) or raw:find('/characters/clothing/',1,true) then
  if text:find('helmet',1,true) or text:find('yetihelm',1,true) then return 'item_helmet' end
  if text:find('folded',1,true) or text:find('shirt',1,true) or text:find('jacket',1,true) then return 'item_clothing' end
  if text:find('legs',1,true) or text:find('boots',1,true) or text:find('gloves',1,true) or text:find('sleeves',1,true) then return 'item_wearable_limb' end
  if raw:find('/clothing/',1,true) then return 'item_clothing' end
 end
 if raw:find('/items/ammo/',1,true) then return 'item_ammo' end
 if text:find('orderornatekey',1,true) or raw:find('sm_key_',1,true) then return 'item_key' end
 if text:find('parchment',1,true) then return 'item_document' end
end
function M.asset_tag(asset)
 local generic=M.generic_session_category(asset);if generic then return generic end
 local session=M.session_category(asset);if session then return session end
 local a=tostring(asset or ''):lower():gsub('[^%w]','')
 local function has(x) return a:find(x,1,true)~=nil end
 -- Most specific ranged family first, including upgrade paths and machine
 -- pistols. Item/ammo assets cannot claim a weapon family by their name alone.
 local raw=tostring(asset or ''):lower()
 if not raw:find('/models/items/',1,true) then
  if has('smg') or has('submachine') or has('machinepistol') then return 'smg' end
  if has('crossbow') then return 'crossbow' end
  if has('shotgun') or has('scattergun') then return 'shotgun' end
 end
 for _,pair in ipairs({{'magbow','magbow'},{'disklauncher','disk_launcher'},{'netlauncher','net_launcher'},{'rocketlauncher','rocket_launcher'},{'flamethrower','flamethrower'},{'vacuum','vacuum'},
 {'energypistol','laser_pistol'},{'laserpistol','laser_pistol'},{'magnum','revolver'},{'throwingdart','throwing_dart'},{'lasergrenade','grenade'},{'screwdriver','screwdriver'},{'flask','item_bottle'},{'fishglue','item_small_container'},{'mgtfragment','item_artifact'},{'gloweye','item_creature_part'},{'shieldgenerator','item_electronic'},{'coil02','item_electronic_component'},{'snowgloves','item_wearable_limb'},{'smithgloves','item_wearable_limb'},{'paintbucket','item_case'},{'shiv','knife'},{'quantumpick','pickaxe'},{'pipewrench','wrench'},{'pitchfork','spear'},{'acidmace','baton_club'},{'deskleg','baton_club'},{'flail','flail'},{'ratscanner','scanner'},{'fishingrod','fishing_rod'},{'constructiongauntlet','gauntlet'},
 {'syringe','item_syringe'},{'bandage','item_bandage'},{'legsplint','item_splint'},{'fishfilet','item_food_raw'},{'fishliver','item_food_raw'},{'potato','item_food_raw'},{'alienwheat','item_ingredient'},{'eggplant','item_food_raw'},{'mre01','item_food_packaged'},{'votvburger','item_food_small'},{'icecream','item_food_small'},{'candycane','item_food_small'},{'queenbee','item_creature'},{'eyeball','item_creature_part'},{'radiopack','item_pack'},{'yetihelm','item_headwear'}}) do
  if has(pair[1]) then return pair[2] end
 end
end
function M.canonical(tag,asset)
 local special=M.asset_tag(asset);if special then return special end
 if tag=='held_item' then return 'item_misc' end
 if tag=='item_food' then return 'item_food_small' end
 if M.known[tag] then return tag end
 -- No per-asset pseudo categories: unknown assets keep exact fits and a misc default.
 return 'item_misc'
end
return M
