if not pcall(require,"libs/abiotic_build") or type(rawget(_G,"AFVR_LOG_INFO"))~="function" then rawset(_G,"AFVR_LOG_INFO",function(s) uevr.params.functions.log_info(s) end) end -- V344: one log for every script (libs/abiotic_build.lua)
-- Abiotic Factor VR V38.29.77 - CURRENT EXACT/TYPE RESET CHECKPOINT
-- First launch snapshots the CURRENT live weapon editor JSON. The update package
-- intentionally does not ship those live profile files, so user XYZ/PYR/scale
-- tuning made immediately before installing this build becomes the reset/public
-- baseline losslessly. No UObject scans, no tick callback and no transform writes.

local TAG="[AbioticFactorVR-V38.29.77-ProfileDefaults] "
local function log(m)
    local text=TAG..tostring(m)
    local ok=pcall(function() AFVR_LOG_INFO(text) end)
    if not ok then print(text) end
end
local ok_configui,configui=pcall(require,"libs/configui")
local LIVE_EXACT="abiotic_vr_v21_exact_weapon_profiles.json"
local LIVE_TYPE="abiotic_vr_v23_4_weapon_type_profiles.json"
local SNAP_EXACT="abiotic_vr_v38_29_77_exact_weapon_reset_defaults.json"
local SNAP_TYPE="abiotic_vr_v38_29_77_type_weapon_reset_defaults.json"
local LIVE_CATEGORY="abiotic_vr_v38_29_66_category_profiles.json"
local SNAP_CATEGORY="abiotic_vr_v38_29_77_category_reset_defaults.json"

local function load(path)
    local f=io.open(path,"rb")
    if not f then return nil end
    local size=f:seek("end") or 0
    f:close()
    if size<=1 then return nil end
    local ok,value=pcall(function() return json.load_file(path) end)
    return ok and type(value)=="table" and value or nil
end
local function dump(path,value)
    if type(value)~="table" then return false end
    local ok,err=pcall(function() return json.dump_file(path,value,4) end)
    if not ok then log("SAVE FAILED | "..tostring(path).." | "..tostring(err)) end
    return ok and err~=false
end
local function count(t)
    local n=0
    if type(t)=="table" then for _ in pairs(t) do n=n+1 end end
    return n
end
local function publish()
    local shared=_G.AbioticFactorVR_V38
    if type(shared)~="table" then shared={};_G.AbioticFactorVR_V38=shared end
    -- Keep the established shared table names so the core reset UI consumes the
    -- newest checkpoint without needing a second reset implementation.
    shared.exact_reset_defaults_v38285=load(SNAP_EXACT) or {}
    shared.type_reset_defaults_v38285=load(SNAP_TYPE) or {}
    shared.category_reset_defaults_v382965=load(SNAP_CATEGORY) or {}
    shared.weapon_default_checkpoint="V38.29.77_CURRENT_LIVE_SAVED_PROFILES"
end
local function snapshot(force)
    local shared=_G.AbioticFactorVR_V38
    if force and type(shared)=="table" and shared.flushProfileSaves then shared.flushProfileSaves() end
    if type(shared)=="table" and shared.prepareCategoryDefaults then shared.prepareCategoryDefaults() end
    local exact=load(LIVE_EXACT)
    local types=load(LIVE_TYPE)
    local old_exact=load(SNAP_EXACT)
    local old_types=load(SNAP_TYPE)
    local wrote_exact=exact~=nil and (force or old_exact==nil)
    local wrote_types=types~=nil and (force or old_types==nil)
    if wrote_exact then wrote_exact=dump(SNAP_EXACT,exact) end
    if wrote_types then wrote_types=dump(SNAP_TYPE,types) end
    local categories=load(LIVE_CATEGORY)
    if categories and (force or not load(SNAP_CATEGORY)) then dump(SNAP_CATEGORY,categories) end
    publish()
    log("CURRENT PROFILE DEFAULTS "..((wrote_exact or wrote_types) and "SAVED" or "already frozen")
        .." | exact="..tostring(count(exact))
        .." | types="..tostring(count(types))
        .." | source=current_live_JSON"
        .." | startup_transform_writes=0")
end
local function restore_files()
    local shared=_G.AbioticFactorVR_V38
    if type(shared)=="table" and shared.flushProfileSaves then shared.flushProfileSaves() end
    local exact=load(SNAP_EXACT)
    local types=load(SNAP_TYPE)
    local a=exact and dump(LIVE_EXACT,exact) or false
    local b=types and dump(LIVE_TYPE,types) or false
    local categories=load(SNAP_CATEGORY)
    if categories then dump(LIVE_CATEGORY,categories) end
    publish()
    log("DEFAULT PROFILE FILES RESTORED | exact="..tostring(a).." | types="..tostring(b)
        .." | reinject/restart required before weapon editor reload")
end

local shared=_G.AbioticFactorVR_V38
local ready=type(shared)=="table" and type(shared.refreshGenericDefaultsV77)=="function" and shared.refreshGenericDefaultsV77()
if ready then snapshot(false) else log("V76 checkpoint postponed until saved profile/category preparation succeeds") end

if ok_configui and configui~=nil then
    pcall(function() configui.onUpdate("afvr_v376_snapshot_weapon_profiles",function() snapshot(true) end) end)
    pcall(function() configui.onUpdate("afvr_v376_restore_weapon_profiles",function() restore_files() end) end)
end

log("Loaded V38.29.77 current-live profile freezer | latest weapon XYZ/PYR/scale become reset defaults | exact_profile_wins=true | family_defaults_preserved=true")
