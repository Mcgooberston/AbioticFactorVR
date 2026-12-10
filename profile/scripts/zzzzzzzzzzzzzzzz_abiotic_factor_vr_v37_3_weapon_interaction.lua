if not pcall(require,"libs/abiotic_build") or type(rawget(_G,"AFVR_LOG_INFO"))~="function" then rawset(_G,"AFVR_LOG_INFO",function(s) uevr.params.functions.log_info(s) end) end -- V344: one log for every script (libs/abiotic_build.lua)
-- Abiotic Factor VR V3.1.1.38.29.17 - WEAPON BEHAVIOR / HELD-ITEM CATEGORY HAND DEFAULTS / AUTHORED FINGER GRIP
-- Direct build: newly encountered same-type weapons inherit the user's tested family hand/grip defaults.
--
-- Purpose:
-- * NO scope/SceneCapture code.
-- * NO scale writes. V23 remains the sole held-scale owner.
-- * Store weapon-specific visual-FX, reload, melee and haptic tuning in a sidecar.
-- * No engine tick. PhysicalActions supplies held-weapon change events and a cheap
--   debounced save pump from its existing tick.

local TAG="[AbioticFactorVR-V3.1.1.38.29.17-BehaviorProfiles] "
local function log(m)
    local s=TAG..tostring(m);local ok=pcall(function() AFVR_LOG_INFO(s) end)
    if not ok then print(s) end
end

local grip_style=require("libs/abiotic_grip_style")
local ok_configui,configui=pcall(require,"libs/configui")
local ok_utils,uevrUtils=pcall(require,"libs/uevr_utils")
local ok_bridge,bridge=pcall(require,"libs/afvr_v37_weapon_bridge")
local FILE="abiotic_vr_v38_weapon_behavior_profiles.json"
local CHECKPOINT_FILE="abiotic_vr_v38_weapon_behavior_checkpoints.json"
local HAND_FILE="abiotic_vr_v38_20_hand_grip_profiles.json"
local HAND_CHECKPOINT_FILE="abiotic_vr_v38_20_hand_grip_checkpoints.json"
local HAND_RESET_DEFAULT_FILE="abiotic_vr_v38_27_hand_reset_defaults.json"
local HAND_TYPE_DEFAULT_FILE="abiotic_vr_v38_27_hand_type_defaults.json"
local SHARED=_G.AbioticFactorVR_V38
if type(SHARED)~="table" then SHARED={};_G.AbioticFactorVR_V38=SHARED end

local profiles={}
local checkpoints={}
local hand_profiles={}
local hand_checkpoints={}
local hand_reset_defaults={}
local hand_type_defaults={}
local hand_clipboard=nil
local hand_dirty=false
local dirty=false
local dirty_elapsed=0
local ui_loading=false
local current_asset=nil
local current_category="none"
local muzzle_preview=false
local muzzle_marker=nil
local muzzle_marker_proxy=nil

local function exists_nonempty(path)
    local f=io.open(path,"rb");if not f then return false end
    local n=f:seek("end") or 0;f:close();return n>1
end
local function safe_load(path)
    if not exists_nonempty(path) then return {} end
    local ok,v=pcall(function() return json.load_file(path) end)
    if ok and type(v)=="table" then return v end
    log("PROFILE LOAD: invalid/empty file ignored; starting with clean table | "..tostring(path))
    return {}
end
local function safe_dump(path,v)
    local ok,err=pcall(function() json.dump_file(path,v,4) end)
    if not ok then log("PROFILE SAVE FAILED | "..tostring(err));return false end
    return true
end
profiles=safe_load(FILE)
checkpoints=safe_load(CHECKPOINT_FILE)
hand_profiles=safe_load(HAND_FILE)
hand_checkpoints=safe_load(HAND_CHECKPOINT_FILE)
hand_reset_defaults=safe_load(HAND_RESET_DEFAULT_FILE)
hand_type_defaults=safe_load(HAND_TYPE_DEFAULT_FILE)

local function clone(t)
    if type(t)~="table" then return t end
    local o={};for k,v in pairs(t) do o[k]=clone(v) end;return o
end
local function contains(s,t) return string.find(string.lower(tostring(s or "")),t,1,true)~=nil end
local function default_style(asset)
    if contains(asset,"spear") or contains(asset,"sceptre") or contains(asset,"scepter") then return "thrust" end
    if contains(asset,"knife") or contains(asset,"dagger") then return "knife" end
    if contains(asset,"sledge") or contains(asset,"hammer") or contains(asset,"mallet") then return "heavy_arc" end
    if contains(asset,"hatchet") or contains(asset,"pickaxe") or contains(asset,"_axe") or contains(asset,"/axe/") then return "chop" end
    if contains(asset,"katana") or contains(asset,"sword") or contains(asset,"saber") or contains(asset,"sabre") or contains(asset,"machete") then return "slash" end
    if contains(asset,"crowbar") or contains(asset,"pipe") or contains(asset,"club") or contains(asset,"baton") or contains(asset,"wrench") or contains(asset,"oar") or contains(asset,"mop") then return "blunt_arc" end
    return "standard"
end
local function default_haptic(asset,category)
    if category=="melee" then
        local st=default_style(asset)
        if st=="heavy_arc" then return 1.25 elseif st=="chop" then return 1.10 elseif st=="knife" then return 0.72 end
        return 1.0
    end
    if contains(asset,"shotgun") then return 1.35 end
    if contains(asset,"magnum") or contains(asset,"revolver") then return 1.20 end
    if contains(asset,"smg") then return 0.78 end
    if contains(asset,"laser") then return 0.72 end
    if contains(asset,"pistol") then return 0.88 end
    if contains(asset,"rifle") then return 1.05 end
    return 1.0
end
local function default_world_down(asset)
    if contains(asset,"crossbow") or contains(asset,"bow") then return 0.0 end
    if contains(asset,"/weapons/ranged/") or contains(asset,"pistol") or contains(asset,"rifle") or contains(asset,"shotgun") or contains(asset,"smg") then return 15.0 end
    return 0.0
end
local function default_profile(asset,category)
    return {
        fx_forward_cm=0.0,fx_right_cm=0.0,fx_up_cm=0.0,fx_world_down_cm=default_world_down(asset),
        virtual_muzzle_enabled=true,virtual_muzzle_forward_cm=0.0,virtual_muzzle_right_cm=0.0,virtual_muzzle_up_cm=0.0,
        reload_arm_cm=18.0,reload_pull_cm=17.0,reload_down_cm=7.0,reload_release_cm=30.0,
        reload_separation_gain_cm=8.0,reload_quick_velocity_cm_s=95.0,
        reload_zone_forward_cm=0.0,reload_zone_right_cm=0.0,reload_zone_up_cm=0.0,
        melee_motion_scale=1.0,melee_inertia_scale=1.0,melee_style="auto",haptic_scale=default_haptic(asset,category),
        grip_pose="auto",reticle_mode=1,
        grip_align_enabled=true,grip_forward_cm=0.0,grip_right_cm=0.0,grip_up_cm=0.0,
        grip_pitch=0.0,grip_yaw=0.0,grip_roll=0.0,
    }
end
local function merge(dst,src)
    for k,v in pairs(src) do if dst[k]==nil then dst[k]=clone(v) end end
    return dst
end
local function profile(asset,category)
    asset=tostring(asset or "")
    if asset=="" or asset=="nil" then return default_profile(asset,category) end
    if type(profiles[asset])~="table" then profiles[asset]=default_profile(asset,category);dirty=true;dirty_elapsed=999 end
    merge(profiles[asset],default_profile(asset,category))
    return profiles[asset]
end
SHARED.getBehaviorProfile=function(asset,category) return profile(asset,category) end

-- V38.20: hand calibration is its own exact-item profile. Weapon aim/scale/FX
-- remain in their existing owners; this sidecar owns only the visible RIGHT hand
-- around the current handle plus finger pose/curl strength.
local function base_hand_profile()
    return {enabled=true,manual_fine_tune=false,controller_xyz_enabled=false,controller_rotation_enabled=false,forward_cm=0.0,right_cm=0.0,up_cm=0.0,
        pitch=0.0,yaw=0.0,roll=0.0,pose="auto",curl_strength=1.0,reverse=false}
end
local function hand_type_tag(asset,category)
    local l=string.lower(tostring(asset or ""))
    if contains(l,"skink") or contains(l,"livingweapon") or contains(l,"living_weapon") or contains(l,"creaturegun") or contains(l,"creature_gun") then return "living_ranged" end
    if contains(l,"crossbow") then return "crossbow" end
    if contains(l,"shotgun") or contains(l,"scattergun") then return "shotgun" end
    if contains(l,"smg") or contains(l,"submachine") then return "smg" end
    if contains(l,"rifle") or contains(l,"carbine") then return "rifle" end
    if contains(l,"revolver") or contains(l,"magnum") then return "revolver" end
    if contains(l,"pistol") or contains(l,"handgun") then return "pistol" end
    if contains(l,"heavylaser") or contains(l,"electrothrower") then return "heavy_energy" end
    if contains(l,"spear") or contains(l,"javelin") or contains(l,"lance") or contains(l,"pitchfork") then return "spear" end
    if contains(l,"fishingrod") or contains(l,"fishing_rod") or contains(l,"fishing rod") then return "fishing_rod" end
    if contains(l,"laserkatana") or contains(l,"laser_katana") or contains(l,"hardlightsaber") or contains(l,"hardlight_saber")
        or contains(l,"hardlightblade") or contains(l,"hardlight_blade") or contains(l,"techsceptre") or contains(l,"techscepter")
        or contains(l,"laserblade") or contains(l,"laser_blade") or contains(l,"energyblade") or contains(l,"energy_blade") then return "tech_blade" end
    if contains(l,"largehatchet") or contains(l,"large_hatchet") or contains(l,"greataxe") or contains(l,"great_axe")
        or contains(l,"hatchet") or contains(l,"handaxe") or contains(l,"hand_axe") or contains(l,"battleaxe") or contains(l,"battle_axe") then return "hatchet_axe" end
    if contains(l,"knife") or contains(l,"dagger") or contains(l,"machete") then return "knife" end
    if contains(l,"katana") or contains(l,"sword") or contains(l,"saber") or contains(l,"sabre") then return "sword" end
    if contains(l,"sledge") or contains(l,"hammer") or contains(l,"mallet") then return "hammer" end
    if contains(l,"crowbar") then return "crowbar" end
    if contains(l,"wrench") then return "wrench" end
    if contains(l,"baton") or contains(l,"club") or contains(l,"nightstick") or contains(l,"deskleg") then return "baton_club" end
    if contains(l,"compoundbow") or contains(l,"longbow") or contains(l,"shortbow") then return "bow" end
    if contains(l,"drill") then return "drill" end
    if contains(l,"shield") then return "shield" end
    -- V38.29.16: mirror the core's expanded physical-form held-item categories so future
    -- same-shape pickups inherit a tuned hand-contact seed as well as a tuned
    -- object transform. Exact hand profiles remain highest priority.
    local core=_G.AbioticFactorVR_Core
    if type(core)=="table" and type(core.held_item_category_tag)=="function" then
        local ok,tag=pcall(core.held_item_category_tag,asset,category)
        if ok and type(tag)=="string" and tag~="" then return tag end
    end
    if (contains(l,"/models/items/") or contains(l,"/models/food/") or contains(l,"/models/consum") or contains(l,"/food/"))
        and not contains(l,"/models/items/tools/") then return "held_item" end
    return nil
end
local function default_hand_profile(asset,category)
    asset=tostring(asset or "")
    local exact=hand_reset_defaults[asset]
    if type(exact)=="table" then return merge(clone(exact),base_hand_profile()) end
    local tag=hand_type_tag(asset,category)
    local typed=tag and hand_type_defaults[tag] or nil
    if type(typed)=="table" then return merge(clone(typed),base_hand_profile()) end
    return base_hand_profile()
end
local function migrate_hand_profile(asset,category)
    local typed=default_hand_profile(asset,category)
    -- If V38.28 RC has an exact/type default, prefer it to legacy behavior-sidecar
    -- grip offsets. This is what lets newly encountered same-type weapons inherit
    -- the user's promoted V38.26 hand calibration automatically.
    if type(hand_reset_defaults[tostring(asset or "")])=="table" then
        typed.v3827_exact_default=true
        return typed
    end
    if hand_type_tag(asset,category)~=nil then
        typed.v3827_type_seed_applied=true
        return typed
    end
    local old=profile(asset,category)
    return {
        enabled=old.grip_align_enabled~=false,manual_fine_tune=false,
        forward_cm=tonumber(old.grip_forward_cm) or 0.0,
        right_cm=tonumber(old.grip_right_cm) or 0.0,
        up_cm=tonumber(old.grip_up_cm) or 0.0,
        pitch=tonumber(old.grip_pitch) or 0.0,
        yaw=tonumber(old.grip_yaw) or 0.0,
        roll=tonumber(old.grip_roll) or 0.0,
        pose=tostring(old.grip_pose or "auto"),curl_strength=1.0,reverse=false,
    }
end
local function hand_profile(asset,category)
    asset=tostring(asset or "")
    if asset=="" or asset=="nil" then return default_hand_profile(asset,category) end
    if type(hand_profiles[asset])~="table" then
        hand_profiles[asset]=migrate_hand_profile(asset,category)
        hand_profiles[asset].controller_xyz_enabled=false
        hand_profiles[asset].controller_rotation_enabled=false
        hand_dirty=true;dirty_elapsed=999
    end
    merge(hand_profiles[asset],default_hand_profile(asset,category))
    return hand_profiles[asset]
end

-- V38.28 RC one-time fan-out. Exact profiles promoted from the supplied V38.26
-- session remain untouched. Other already-known items of a recognized type get
-- the new type seed once; the marker prevents future restarts from overwriting
-- the user's manual corrections. Newly discovered items are seeded by
-- migrate_hand_profile() automatically.
local function promote_hand_type_defaults_once()
    local type_sources={
        pistol="SkeletalMesh /Game/Models/Weapons/Ranged/LaserPistol/SK_EnergyPistol.SK_EnergyPistol",
        rifle="SkeletalMesh /Game/Models/Weapons/Ranged/SniperRifle/SK_SniperRifle.SK_SniperRifle",
        smg="SkeletalMesh /Game/Models/Weapons/Ranged/SMG/SK_SMG.SK_SMG",
        crossbow="SkeletalMesh /Game/Models/Weapons/Ranged/OfficeCrossbow/SK_OfficeCrossbow_U1.SK_OfficeCrossbow_U1",
        spear="StaticMesh /Game/Models/Weapons/Melee/TechSpear/SM_Weapon_Melee_TechSpear.SM_Weapon_Melee_TechSpear",
        drill="StaticMesh /Game/Models/Items/Tools/SM_Drill_Labs.SM_Drill_Labs",
        shield="StaticMesh /Game/Models/Weapons/Melee/KiteShield/SM_KiteShield.SM_KiteShield",
        heavy_energy="SkeletalMesh /Game/Models/Weapons/Ranged/HeavyLaser/SK_HeavyLaser.SK_HeavyLaser"
    }
    local promoted_exact,promoted_types,changed=0,0,0
    local function clean_snapshot(src)
        local v=clone(src);v.v3827_type_seed_applied=nil;v.v3827_exact_default=nil
        v.v3827_reset_promoted=nil;v.v3827_type_source_promoted=nil
        return v
    end
    local function deliberately_tuned(v)
        if type(v)~="table" then return false end
        if v.manual_fine_tune==true or v.reverse==true then return true end
        for _,k in ipairs({"forward_cm","right_cm","up_cm","pitch","yaw","roll"}) do
            if math.abs(tonumber(v[k]) or 0)>0.001 then return true end
        end
        if tostring(v.pose or "auto")~="auto" then return true end
        if math.abs((tonumber(v.curl_strength) or 1.0)-1.0)>0.005 then return true end
        return false
    end

    -- First V38.28 RC launch snapshots the LIVE V38.26 values rather than trusting
    -- only values reconstructed from the log.  Every visibly tuned live hand
    -- profile becomes an exact Reset default, not just the profiles we happened
    -- to recover from log lines.  Markers make this one-time so later corrections
    -- do not silently redefine Reset.
    for asset,live in pairs(hand_profiles) do
        local known_default=type(hand_reset_defaults[tostring(asset)])=="table"
        if type(live)=="table" and live.v3827_reset_promoted~=true and (known_default or deliberately_tuned(live)) then
            hand_reset_defaults[tostring(asset)]=clean_snapshot(live);live.v3827_reset_promoted=true
            promoted_exact=promoted_exact+1;hand_dirty=true
        end
    end
    for tag,asset in pairs(type_sources) do
        local live=hand_profiles[asset]
        if type(live)=="table" and live.v3827_type_source_promoted~=true then
            hand_type_defaults[tag]=clean_snapshot(live);live.v3827_type_source_promoted=true
            promoted_types=promoted_types+1;hand_dirty=true
        end
    end
    if promoted_exact>0 then safe_dump(HAND_RESET_DEFAULT_FILE,hand_reset_defaults) end
    if promoted_types>0 then safe_dump(HAND_TYPE_DEFAULT_FILE,hand_type_defaults) end

    -- Fan the promoted type baselines out once to other already-known matching
    -- items. The exact session profiles above remain protected.
    for asset,p in pairs(hand_profiles) do
        if type(p)=="table" and type(hand_reset_defaults[tostring(asset)])~="table" and p.v3827_type_seed_applied~=true
            and not deliberately_tuned(p) then
            local tag=hand_type_tag(asset,nil);local seed=tag and hand_type_defaults[tag] or nil
            if type(seed)=="table" then
                local replacement=merge(clone(seed),base_hand_profile())
                replacement.v3827_type_seed_applied=true
                hand_profiles[asset]=replacement;changed=changed+1;hand_dirty=true
            end
        end
    end
    if hand_dirty then dirty_elapsed=999;safe_dump(HAND_FILE,hand_profiles) end
    log("V38.28 RC HAND DEFAULT PROMOTION | live_exact_resets="..tostring(promoted_exact).." | live_type_sources="..tostring(promoted_types).." | existing_same_type_profiles_updated="..tostring(changed).." | exact_promoted_profiles_protected=true | existing_manual_profiles_never_overwritten=true | future_same_type_seeded=true")
    return changed+promoted_exact+promoted_types
end
promote_hand_type_defaults_once()

-- V38.28.5 Public RC2: freeze the user's CURRENT hand/finger configuration
-- again under a new marker. This intentionally ignores the older V38.27 marker
-- so all adjustments made during the public-RC tuning session become Reset
-- defaults. It does not change the live pose; it only copies live values into
-- the default files and refreshes semantic type seeds for future weapons.
local function promote_hand_defaults_v38285_once()
    local type_sources={
        pistol="SkeletalMesh /Game/Models/Weapons/Ranged/LaserPistol/SK_EnergyPistol.SK_EnergyPistol",
        rifle="SkeletalMesh /Game/Models/Weapons/Ranged/SniperRifle/SK_SniperRifle.SK_SniperRifle",
        smg="SkeletalMesh /Game/Models/Weapons/Ranged/SMG/SK_SMG.SK_SMG",
        crossbow="SkeletalMesh /Game/Models/Weapons/Ranged/OfficeCrossbow/SK_OfficeCrossbow_U1.SK_OfficeCrossbow_U1",
        spear="StaticMesh /Game/Models/Weapons/Melee/TechSpear/SM_Weapon_Melee_TechSpear.SM_Weapon_Melee_TechSpear",
        drill="StaticMesh /Game/Models/Items/Tools/SM_Drill_Labs.SM_Drill_Labs",
        shield="StaticMesh /Game/Models/Weapons/Melee/KiteShield/SM_KiteShield.SM_KiteShield",
        heavy_energy="SkeletalMesh /Game/Models/Weapons/Ranged/Electrothrower/SK_ElectroThrower.SK_ElectroThrower"
    }
    local function clean(src)
        local v=clone(src)
        for _,k in ipairs({
            "v3827_type_seed_applied","v3827_exact_default","v3827_reset_promoted",
            "v3827_type_source_promoted","v38285_reset_promoted","v38285_type_source_promoted"
        }) do v[k]=nil end
        return v
    end
    local exact_count,type_count=0,0
    for asset,live in pairs(hand_profiles) do
        if type(live)=="table" and live.v38285_reset_promoted~=true then
            hand_reset_defaults[tostring(asset)]=clean(live)
            live.v38285_reset_promoted=true
            exact_count=exact_count+1;hand_dirty=true
            if live.manual_fine_tune==true or tostring(live.pose or "auto")~="auto"
                or math.abs((tonumber(live.curl_strength) or 1.0)-1.0)>0.005 or live.reverse==true then
                log("V38.28.5 HAND DEFAULT SAVED | asset="..tostring(asset)
                    .." | pose="..tostring(live.pose or "auto")
                    .." | curl="..string.format("%.2f",tonumber(live.curl_strength) or 1.0)
                    .." | reverse="..tostring(live.reverse==true)
                    .." | grip="..string.format("%.2f,%.2f,%.2f / %.1f,%.1f,%.1f",
                        tonumber(live.forward_cm) or 0,tonumber(live.right_cm) or 0,tonumber(live.up_cm) or 0,
                        tonumber(live.pitch) or 0,tonumber(live.yaw) or 0,tonumber(live.roll) or 0))
            end
        end
    end
    for tag,asset in pairs(type_sources) do
        local live=hand_profiles[asset]
        if type(live)=="table" and live.v38285_type_source_promoted~=true then
            hand_type_defaults[tag]=clean(live)
            live.v38285_type_source_promoted=true
            type_count=type_count+1;hand_dirty=true
        end
    end
    if exact_count>0 then safe_dump(HAND_RESET_DEFAULT_FILE,hand_reset_defaults) end
    if type_count>0 then safe_dump(HAND_TYPE_DEFAULT_FILE,hand_type_defaults) end
    if hand_dirty then dirty_elapsed=999;safe_dump(HAND_FILE,hand_profiles) end
    log("V38.28.5 HAND/FINGER DEFAULT FREEZE | exact_live_profiles="..tostring(exact_count)
        .." | refreshed_type_seeds="..tostring(type_count)
        .." | live_pose_changed=false | reset_defaults_now_match_current_session=true")
end
promote_hand_defaults_v38285_once()

-- V38.29.6: freeze every current exact hand/grip/finger profile as the new public
-- Reset baseline, then derive semantic family seeds from already-tuned exact
-- profiles. Exact profiles always win; family seeds serve only new weapons.
local function promote_hand_defaults_v38296_once()
    local function clean(src)
        local v=clone(src)
        for _,k in ipairs({
            "v3827_type_seed_applied","v3827_exact_default","v3827_reset_promoted",
            "v3827_type_source_promoted","v38285_reset_promoted","v38285_type_source_promoted",
            "v38296_reset_promoted","v38296_type_source_promoted"
        }) do v[k]=nil end
        return v
    end
    local function tuned_score(v)
        if type(v)~="table" then return -1 end
        local score=0
        if v.manual_fine_tune==true then score=score+100 end
        if tostring(v.pose or "auto")~="auto" then score=score+25 end
        if v.reverse==true then score=score+10 end
        if math.abs((tonumber(v.curl_strength) or 1.0)-1.0)>0.005 then score=score+15 end
        for _,k in ipairs({"forward_cm","right_cm","up_cm","pitch","yaw","roll"}) do
            if math.abs(tonumber(v[k]) or 0)>0.001 then score=score+5 end
        end
        return score
    end
    local exact_count=0
    for asset,live in pairs(hand_profiles) do
        if type(live)=="table" and live.v38296_reset_promoted~=true then
            hand_reset_defaults[tostring(asset)]=clean(live)
            live.v38296_reset_promoted=true
            exact_count=exact_count+1;hand_dirty=true
        end
    end
    local best={};local names={}
    for asset in pairs(hand_profiles) do names[#names+1]=tostring(asset) end
    table.sort(names)
    for _,asset in ipairs(names) do
        local live=hand_profiles[asset];local tag=hand_type_tag(asset,nil);local score=tuned_score(live)
        if tag and score>0 and (best[tag]==nil or score>best[tag].score) then
            best[tag]={asset=asset,profile=live,score=score}
        end
    end
    local type_count=0
    for tag,entry in pairs(best) do
        hand_type_defaults[tag]=clean(entry.profile)
        hand_type_defaults[tag].source_asset=entry.asset
        hand_type_defaults[tag].v38296_family_default=true
        type_count=type_count+1
    end
    if exact_count>0 then safe_dump(HAND_RESET_DEFAULT_FILE,hand_reset_defaults) end
    if type_count>0 then safe_dump(HAND_TYPE_DEFAULT_FILE,hand_type_defaults) end
    if hand_dirty then dirty_elapsed=999;safe_dump(HAND_FILE,hand_profiles) end
    log("V38.29.6 HAND/FINGER DEFAULT FREEZE | exact_live_profiles="..tostring(exact_count)
        .." | semantic_type_seeds="..tostring(type_count)
        .." | exact_profile_wins=true | future_same_type_seeded=true | live_pose_changed=false")
end
promote_hand_defaults_v38296_once()


-- V38.29.9: freeze every CURRENT live hand/grip/finger profile again so all
-- adjustments made after V38.29.7 become the new Reset/public defaults. Then
-- derive a held_item family seed from the best tuned ordinary item for future
-- items that have never been seen before. This writes profile JSON only once;
-- it performs no UObject/world scans and does not change the live pose.
local function promote_hand_defaults_v38299_once()
    local function clean(src)
        local v=clone(src)
        for _,k in ipairs({
            "v3827_type_seed_applied","v3827_exact_default","v3827_reset_promoted",
            "v3827_type_source_promoted","v38285_reset_promoted","v38285_type_source_promoted",
            "v38296_reset_promoted","v38296_type_source_promoted","v38299_reset_promoted"
        }) do v[k]=nil end
        return v
    end
    local function tuned_score(v)
        if type(v)~="table" then return -1 end
        local score=0
        if v.manual_fine_tune==true then score=score+100 end
        if tostring(v.pose or "auto")~="auto" then score=score+25 end
        if v.reverse==true then score=score+10 end
        if math.abs((tonumber(v.curl_strength) or 1.0)-1.0)>0.005 then score=score+15 end
        for _,k in ipairs({"forward_cm","right_cm","up_cm","pitch","yaw","roll"}) do
            if math.abs(tonumber(v[k]) or 0)>0.001 then score=score+5 end
        end
        return score
    end
    local exact_count=0
    local best_held=nil;local best_score=-1;local best_asset=nil
    for asset,live in pairs(hand_profiles) do
        if type(live)=="table" then
            if live.v38299_reset_promoted~=true then
                hand_reset_defaults[tostring(asset)]=clean(live)
                live.v38299_reset_promoted=true
                exact_count=exact_count+1;hand_dirty=true
            end
            if hand_type_tag(asset,nil)=="held_item" then
                local sc=tuned_score(live)
                if sc>best_score then best_score=sc;best_held=clean(live);best_asset=tostring(asset) end
            end
        end
    end
    if best_held and best_score>0 then
        best_held.source_asset=best_asset
        best_held.v38299_family_default=true
        hand_type_defaults.held_item=best_held
    end
    if exact_count>0 then safe_dump(HAND_RESET_DEFAULT_FILE,hand_reset_defaults) end
    if best_held and best_score>0 then safe_dump(HAND_TYPE_DEFAULT_FILE,hand_type_defaults) end
    if hand_dirty then dirty_elapsed=999;safe_dump(HAND_FILE,hand_profiles) end
    log("V38.29.9 HAND/FINGER DEFAULT FREEZE | exact_live_profiles="..tostring(exact_count)
        .." | held_item_family_seed="..tostring(best_asset or "none")
        .." | held_item_seed_score="..tostring(best_score)
        .." | exact_profile_wins=true | live_pose_changed=false")
end
promote_hand_defaults_v38299_once()

-- V38.29.11: capture all hand/grip/finger tuning made after the V38.29.9
-- checkpoint. A new marker is intentionally used so previously frozen profiles
-- are snapshotted again without touching their live values.
local function promote_hand_defaults_v382911_once()
    local function clean(src)
        local v=clone(src)
        for _,k in ipairs({
            "v3827_type_seed_applied","v3827_exact_default","v3827_reset_promoted",
            "v3827_type_source_promoted","v38285_reset_promoted","v38285_type_source_promoted",
            "v38296_reset_promoted","v38296_type_source_promoted","v38299_reset_promoted",
            "v382911_reset_promoted"
        }) do v[k]=nil end
        return v
    end
    local function score(v)
        if type(v)~="table" then return -1 end
        local n=(v.manual_fine_tune==true) and 100 or 0
        if tostring(v.pose or "auto")~="auto" then n=n+25 end
        if v.reverse==true then n=n+10 end
        if math.abs((tonumber(v.curl_strength) or 1.0)-1.0)>0.005 then n=n+15 end
        for _,k in ipairs({"forward_cm","right_cm","up_cm","pitch","yaw","roll"}) do
            if math.abs(tonumber(v[k]) or 0)>0.001 then n=n+5 end
        end
        return n
    end
    local exact_count=0;local best=nil;local best_score=-1;local best_asset=nil
    for asset,live in pairs(hand_profiles) do
        if type(live)=="table" then
            if live.v382911_reset_promoted~=true then
                hand_reset_defaults[tostring(asset)]=clean(live)
                live.v382911_reset_promoted=true
                exact_count=exact_count+1;hand_dirty=true
            end
            if hand_type_tag(asset,nil)=="held_item" then
                local sc=score(live)
                if sc>best_score then best_score=sc;best=clean(live);best_asset=tostring(asset) end
            end
        end
    end
    if best and best_score>0 then
        best.source_asset=best_asset;best.v382911_family_default=true
        hand_type_defaults.held_item=best
    end
    if exact_count>0 then safe_dump(HAND_RESET_DEFAULT_FILE,hand_reset_defaults) end
    if best and best_score>0 then safe_dump(HAND_TYPE_DEFAULT_FILE,hand_type_defaults) end
    if hand_dirty then dirty_elapsed=999;safe_dump(HAND_FILE,hand_profiles) end
    log("V38.29.11 HAND/FINGER DEFAULT FREEZE | exact_live_profiles="..tostring(exact_count)
        .." | held_item_family_seed="..tostring(best_asset or "none")
        .." | exact_profile_wins=true | live_pose_changed=false")
end
promote_hand_defaults_v382911_once()

-- V38.29.16: freeze the user's CURRENT hand/grip/finger values again, then
-- refresh the expanded physical-form category hand seeds. Exact/manual profiles
-- are only copied into reset/default tables; their live values are never changed.
local function promote_hand_defaults_v382916_once()
    local function clean(src)
        local v=clone(src)
        for _,k in ipairs({
            "v3827_type_seed_applied","v3827_exact_default","v3827_reset_promoted",
            "v3827_type_source_promoted","v38285_reset_promoted","v38285_type_source_promoted",
            "v38296_reset_promoted","v38296_type_source_promoted","v38299_reset_promoted",
            "v382911_reset_promoted","v382915_reset_promoted","v382915_item_category_applied",
            "v382916_reset_promoted","v382916_item_category_applied"
        }) do v[k]=nil end
        return v
    end
    local function score(v)
        if type(v)~="table" then return -1 end
        local n=(v.manual_fine_tune==true) and 100 or 0
        if tostring(v.pose or "auto")~="auto" then n=n+25 end
        if v.reverse==true then n=n+10 end
        if math.abs((tonumber(v.curl_strength) or 1.0)-1.0)>0.005 then n=n+15 end
        for _,k in ipairs({"forward_cm","right_cm","up_cm","pitch","yaw","roll"}) do
            if math.abs(tonumber(v[k]) or 0)>0.001 then n=n+5 end
        end
        return n
    end
    local function magnitude(v)
        return math.abs(tonumber(v.forward_cm) or 0)+math.abs(tonumber(v.right_cm) or 0)
            +math.abs(tonumber(v.up_cm) or 0)
    end
    local best={}
    for asset,live in pairs(hand_profiles) do
        local tag=hand_type_tag(asset,nil)
        if type(tag)=="string" and string.sub(tag,1,5)=="item_" and type(live)=="table" then
            local sc=score(live);local mag=magnitude(live);local current=best[tag]
            if sc>0 and (current==nil or sc>current.score or (sc==current.score and mag<current.mag)) then
                best[tag]={asset=tostring(asset),profile=clean(live),score=sc,mag=mag}
            end
        end
    end
    local seeded=0
    for tag,entry in pairs(best) do
        local v=clean(entry.profile);v.source_asset=entry.asset;v.v382916_family_default=true
        hand_type_defaults[tag]=v;seeded=seeded+1
    end
    local known={}
    for asset in pairs(hand_profiles) do
        local tag=hand_type_tag(asset,nil)
        if type(tag)=="string" and string.sub(tag,1,5)=="item_" then known[tag]=true end
    end
    for tag in pairs(known) do
        if type(hand_type_defaults[tag])~="table" and type(hand_type_defaults.held_item)=="table" then
            local v=clean(hand_type_defaults.held_item);v.source_asset="V38.29.16_GENERIC_HELD_HAND_FALLBACK"
            v.v382916_safe_fallback=true;hand_type_defaults[tag]=v;seeded=seeded+1
        end
    end
    local fanout=0
    for asset,live in pairs(hand_profiles) do
        local tag=hand_type_tag(asset,nil);local seed=tag and hand_type_defaults[tag] or nil
        if type(tag)=="string" and string.sub(tag,1,5)=="item_" and type(live)=="table"
            and type(seed)=="table" and live.v382916_item_category_applied~=true
            and live.manual_fine_tune~=true and tostring(live.pose or "auto")=="auto"
            and live.reverse~=true and math.abs((tonumber(live.curl_strength) or 1.0)-1.0)<=0.005 then
            local keep_enabled=live.enabled
            hand_profiles[asset]=clean(seed)
            hand_profiles[asset].enabled=(keep_enabled~=false)
            hand_profiles[asset].v382916_item_category_applied=true
            fanout=fanout+1;hand_dirty=true
        end
    end
    local exact_count=0
    for asset,live in pairs(hand_profiles) do
        if type(live)=="table" and live.v382916_reset_promoted~=true then
            hand_reset_defaults[tostring(asset)]=clean(live)
            live.v382916_reset_promoted=true
            exact_count=exact_count+1;hand_dirty=true
        end
    end
    if exact_count>0 then safe_dump(HAND_RESET_DEFAULT_FILE,hand_reset_defaults) end
    if seeded>0 then safe_dump(HAND_TYPE_DEFAULT_FILE,hand_type_defaults) end
    if hand_dirty then dirty_elapsed=999;safe_dump(HAND_FILE,hand_profiles) end
    log("V38.29.16 HAND/FINGER DEFAULT FREEZE"
        .." | exact_live_profiles="..tostring(exact_count)
        .." | item_category_seeds="..tostring(seeded)
        .." | untouched_same_type_fanout="..tostring(fanout)
        .." | manual_exact_profiles_preserved=true | live_tuned_pose_changed=false")
end
promote_hand_defaults_v382916_once()

-- V38.29.17: the user tuned additional held items after V38.29.16. Freeze the
-- CURRENT exact hand/grip/finger values again and refresh same-physical-form
-- category seeds from those live profiles. Existing live exact profiles are not
-- modified or fanned out here; this only updates Reset/public defaults and the
-- inheritance source used by FUTURE unseen items.
local function promote_hand_defaults_v382917_once()
    local function clean(src)
        local v=clone(src)
        for _,k in ipairs({
            "v3827_type_seed_applied","v3827_exact_default","v3827_reset_promoted",
            "v3827_type_source_promoted","v38285_reset_promoted","v38285_type_source_promoted",
            "v38296_reset_promoted","v38296_type_source_promoted","v38299_reset_promoted",
            "v382911_reset_promoted","v382915_reset_promoted","v382915_item_category_applied",
            "v382916_reset_promoted","v382916_item_category_applied",
            "v382917_reset_promoted","v382917_family_default"
        }) do v[k]=nil end
        return v
    end
    local function score(v)
        if type(v)~="table" then return -1 end
        local n=(v.manual_fine_tune==true) and 100 or 0
        if tostring(v.pose or "auto")~="auto" then n=n+25 end
        if v.reverse==true then n=n+10 end
        if math.abs((tonumber(v.curl_strength) or 1.0)-1.0)>0.005 then n=n+15 end
        for _,k in ipairs({"forward_cm","right_cm","up_cm","pitch","yaw","roll"}) do
            if math.abs(tonumber(v[k]) or 0)>0.001 then n=n+5 end
        end
        return n
    end
    local function magnitude(v)
        return math.abs(tonumber(v.forward_cm) or 0)+math.abs(tonumber(v.right_cm) or 0)
            +math.abs(tonumber(v.up_cm) or 0)
    end

    local best={}
    for asset,live in pairs(hand_profiles) do
        local tag=hand_type_tag(asset,nil)
        if type(tag)=="string" and string.sub(tag,1,5)=="item_" and type(live)=="table" then
            local sc=score(live);local mag=magnitude(live);local current=best[tag]
            if sc>0 and (current==nil or sc>current.score or (sc==current.score and mag<current.mag)) then
                best[tag]={asset=tostring(asset),profile=clean(live),score=sc,mag=mag}
            end
        end
    end

    local seeded=0
    for tag,entry in pairs(best) do
        local v=clean(entry.profile)
        v.source_asset=entry.asset
        v.v382917_family_default=true
        hand_type_defaults[tag]=v
        seeded=seeded+1
    end

    -- Snapshot every current live exact profile, overwriting the older reset
    -- copy so edits made after V38.29.16 become the new public/reset baseline.
    local exact_count=0
    for asset,live in pairs(hand_profiles) do
        if type(live)=="table" then
            hand_reset_defaults[tostring(asset)]=clean(live)
            live.v382917_reset_promoted=true
            exact_count=exact_count+1
        end
    end
    if exact_count>0 then safe_dump(HAND_RESET_DEFAULT_FILE,hand_reset_defaults) end
    if seeded>0 then safe_dump(HAND_TYPE_DEFAULT_FILE,hand_type_defaults) end
    if exact_count>0 then dirty_elapsed=999;safe_dump(HAND_FILE,hand_profiles) end
    log("V38.29.17 HAND/FINGER DEFAULT FREEZE"
        .." | exact_live_profiles="..tostring(exact_count)
        .." | refreshed_item_category_seeds="..tostring(seeded)
        .." | future_same_type_inheritance=true"
        .." | live_tuned_pose_changed=false"
        .." | manual_exact_profiles_preserved=true")
end
promote_hand_defaults_v382917_once()

-- V38.29.7 one-time repair for the fishing-rod switch regression introduced by
-- semantic family expansion. Only untouched zero/default fishing profiles are
-- repaired; any manually tuned exact profile is never overwritten.
local function repair_zero_fishing_hand_profiles_v38297_once()
    local marker=false
    for _,v in pairs(hand_profiles) do if type(v)=="table" and v.v38297_fishing_repair_done==true then marker=true;break end end
    if marker then return end
    local function score(v)
        if type(v)~="table" then return -1 end
        local n=0
        if v.manual_fine_tune==true then n=n+100 end
        if tostring(v.pose or "auto")~="auto" then n=n+20 end
        if v.reverse==true then n=n+10 end
        if math.abs((tonumber(v.curl_strength) or 1)-1)>0.005 then n=n+10 end
        for _,k in ipairs({"forward_cm","right_cm","up_cm","pitch","yaw","roll"}) do if math.abs(tonumber(v[k]) or 0)>0.001 then n=n+5 end end
        return n
    end
    local best=nil;local best_score=-1
    for asset,v in pairs(hand_profiles) do
        if hand_type_tag(asset,nil)=="fishing_rod" then local sc=score(v);if sc>best_score then best=clone(v);best_score=sc end end
    end
    local repaired=0
    if best and best_score>0 then
        for asset,v in pairs(hand_profiles) do
            if hand_type_tag(asset,nil)=="fishing_rod" and score(v)==0 then
                local keep_marker=v.v38296_reset_promoted
                hand_profiles[asset]=clone(best)
                hand_profiles[asset].v38296_reset_promoted=keep_marker
                hand_profiles[asset].v38297_fishing_repair_done=true
                hand_reset_defaults[tostring(asset)]=clone(best)
                repaired=repaired+1;hand_dirty=true
            end
        end
        hand_type_defaults.fishing_rod=clone(best)
        hand_type_defaults.fishing_rod.source_asset="V38.29.7_best_tuned_fishing_rod"
        safe_dump(HAND_TYPE_DEFAULT_FILE,hand_type_defaults)
        if repaired>0 then safe_dump(HAND_RESET_DEFAULT_FILE,hand_reset_defaults) end
    end
    for _,v in pairs(hand_profiles) do if type(v)=="table" and hand_type_tag(v,nil)==nil then break end end
    if hand_dirty then dirty_elapsed=999;safe_dump(HAND_FILE,hand_profiles) end
    log("V38.29.7 FISHING HAND REPAIR | repaired_zero_exact="..tostring(repaired).." | best_tuned_score="..tostring(best_score).." | manual_exact_profiles_preserved=true")
end
repair_zero_fishing_hand_profiles_v38297_once()

-- foregrip segment; profile offsets tune that segment and release behavior.
local STYLE_UI={auto=1,thrust=2,knife=3,heavy_arc=4,chop=5,slash=6,blunt_arc=7,standard_arc=8}
local UI_STYLE={[1]="auto",[2]="thrust",[3]="knife",[4]="heavy_arc",[5]="chop",[6]="slash",[7]="blunt_arc",[8]="standard_arc"}
local GRIP_UI={auto=1,open=2,pistol=3,longgun=4,sword=5,axe=6,knife=7,tool=8}
local UI_GRIP={[1]="auto",[2]="open",[3]="pistol",[4]="longgun",[5]="sword",[6]="axe",[7]="knife",[8]="tool"}
SHARED.resolveMeleeStyle=function(asset,category)
    if tostring(category or "none")=="ranged" then return "standard" end
    local p=profile(asset,category);local st=tostring(p.melee_style or "auto")
    if st=="auto" or STYLE_UI[st]==nil then return default_style(asset) end
    return st
end
SHARED.reticleMode=function(asset,category)
    local p=profile(asset,category);return math.max(1,math.min(3,tonumber(p.reticle_mode) or 1))
end
SHARED.resolveGripPose=function(asset,category)
    return grip_style.resolve(asset,category)
end

local function clamp(v,a,b,d)
    v=tonumber(v);if v==nil then return d end
    if v<a then return a elseif v>b then return b end;return v
end
local UI_FIELDS={
    afvr_v38_fx_forward="fx_forward_cm",afvr_v38_fx_right="fx_right_cm",afvr_v38_fx_up="fx_up_cm",afvr_v38_fx_down="fx_world_down_cm",
    afvr_v38_reload_arm="reload_arm_cm",afvr_v38_reload_pull="reload_pull_cm",afvr_v38_reload_down="reload_down_cm",afvr_v38_reload_release="reload_release_cm",
    afvr_v381_reload_sep_gain="reload_separation_gain_cm",afvr_v381_reload_quick_velocity="reload_quick_velocity_cm_s",
    afvr_v38_melee_motion_scale="melee_motion_scale",afvr_v381_melee_inertia_scale="melee_inertia_scale",afvr_v38_weapon_haptic_scale="haptic_scale",
    afvr_v381_muzzle_forward="virtual_muzzle_forward_cm",afvr_v381_muzzle_right="virtual_muzzle_right_cm",afvr_v381_muzzle_up="virtual_muzzle_up_cm",
    afvr_v386_reload_zone_forward="reload_zone_forward_cm",afvr_v386_reload_zone_right="reload_zone_right_cm",afvr_v386_reload_zone_up="reload_zone_up_cm",
}
local LIMITS={
    fx_forward_cm={-30,30,0},fx_right_cm={-30,30,0},fx_up_cm={-30,30,0},fx_world_down_cm={0,30,0},
    reload_arm_cm={8,35,18},reload_pull_cm={5,35,17},reload_down_cm={1,25,7},reload_release_cm={12,55,30},
    reload_separation_gain_cm={4,20,8},reload_quick_velocity_cm_s={50,220,95},
    melee_motion_scale={0.65,1.60,1},melee_inertia_scale={0.65,1.80,1},haptic_scale={0.2,1.8,1},
    virtual_muzzle_forward_cm={-80,120,0},virtual_muzzle_right_cm={-60,60,0},virtual_muzzle_up_cm={-60,60,0},
    reload_zone_forward_cm={-60,60,0},reload_zone_right_cm={-60,60,0},reload_zone_up_cm={-60,60,0},
}
local HAND_UI_FIELDS={
    afvr_v389_grip_forward="forward_cm",afvr_v389_grip_right="right_cm",afvr_v389_grip_up="up_cm",
    afvr_v389_grip_pitch="pitch",afvr_v389_grip_yaw="yaw",afvr_v389_grip_roll="roll",
    afvr_v3820_hand_curl_strength="curl_strength",
}
local HAND_LIMITS={
    forward_cm={-20,20,0},right_cm={-20,20,0},up_cm={-20,20,0},
    pitch={-180,180,0},yaw={-180,180,0},roll={-180,180,0},curl_strength={0,1.5,1.0},
}
-- One-time V58 Reset checkpoint from CURRENT local files, shared across worlds.
local function freeze_hand_defaults_v58()
    local marker="abiotic_vr_v38_29_58_hand_defaults_checkpoint.json"
    local saved=safe_load(marker)
    if saved.complete==true then return end
    local snapshot=clone(hand_profiles)
    local n=0;for _ in pairs(snapshot) do n=n+1 end
    if n==0 then return end
    if safe_dump(HAND_RESET_DEFAULT_FILE,snapshot) then
        hand_reset_defaults=snapshot
        safe_dump(marker,{complete=true,exact_count=n})
        log("V58 CURRENT HAND DEFAULTS SAVED | exact="..tostring(n).." | live_settings_changed=false")
    end
end
freeze_hand_defaults_v58()

local function marker_valid(o)
    if o==nil or not ok_utils or not ok_bridge then return false end
    return bridge.valid(o)
end
local function destroy_muzzle_marker()
    if marker_valid(muzzle_marker) then pcall(function() uevrUtils.detachAndDestroyComponent(muzzle_marker,true,true) end) end
    muzzle_marker=nil;muzzle_marker_proxy=nil
end
local function update_muzzle_marker()
    if not muzzle_preview or current_asset==nil or not ok_utils or not ok_bridge then destroy_muzzle_marker();return end
    local anchor=nil
    if type(SHARED.getBarrelFxAnchor)=="function" then
        pcall(function() anchor=SHARED.getBarrelFxAnchor(true) end)
    end
    if not marker_valid(anchor) then destroy_muzzle_marker();return end
    if not marker_valid(muzzle_marker) or bridge.address(muzzle_marker_proxy)~=bridge.address(anchor) then
        destroy_muzzle_marker()
        pcall(function()
            muzzle_marker=uevrUtils.createStaticMeshComponent("StaticMesh /Engine/EngineMeshes/Sphere.Sphere",{visible=true,collisionEnabled=false,tag="AbioticVR_V3817_LiveMuzzleFxMarker"})
        end)
        if not marker_valid(muzzle_marker) then muzzle_marker=nil;return end
        muzzle_marker_proxy=anchor
        pcall(function() muzzle_marker:SetIsReplicated(false) end)
        pcall(function() muzzle_marker:SetCollisionEnabled(0,false) end)
        pcall(function() muzzle_marker:SetGenerateOverlapEvents(false) end)
        pcall(function() muzzle_marker:SetCastShadow(false) end)
        pcall(function() muzzle_marker:K2_AttachTo(anchor,uevrUtils.fname_from_string("None"),0,false) end)
        pcall(function()
            if uevrUtils.set_component_relative_scale~=nil then
                uevrUtils.set_component_relative_scale(muzzle_marker,{X=.018,Y=.018,Z=.018})
            else
                muzzle_marker:SetRelativeScale3D(uevrUtils.vector(.018,.018,.018))
            end
        end)
        pcall(function()
            if uevrUtils.set_component_relative_location~=nil then uevrUtils.set_component_relative_location(muzzle_marker,{X=0,Y=0,Z=0}) end
            if uevrUtils.set_component_relative_rotation~=nil then uevrUtils.set_component_relative_rotation(muzzle_marker,{Pitch=0,Yaw=0,Roll=0}) end
        end)
        pcall(function()
            local mat=uevrUtils.find_required_object("Material /Engine/EngineMaterials/EmissiveMeshMaterial.EmissiveMeshMaterial")
            if mat~=nil then muzzle_marker:SetMaterial(0,mat) end
        end)
    end
end

-- Retired: no saved individual profile may move/rotate the tracked hand.
local function apply_grip_alignment() return false end
SHARED.applyCurrentGripAlignment=nil

local function push_current()
    if not ok_configui or configui==nil or current_asset==nil then return end
    local p=profile(current_asset,current_category)
    local h=hand_profile(current_asset,current_category)
    ui_loading=true
    for id,key in pairs(UI_FIELDS) do pcall(function() configui.setValue(id,tonumber(p[key]) or LIMITS[key][3],true) end) end
    pcall(function() configui.setValue("afvr_v38_melee_style",STYLE_UI[tostring(p.melee_style or "auto")] or 1,true) end)
    pcall(function() configui.setValue("afvr_v38_weapon_reticle_mode",math.max(1,math.min(3,tonumber(p.reticle_mode) or 1)),true) end)
    pcall(function() configui.setValue("afvr_v381_virtual_muzzle_enabled",p.virtual_muzzle_enabled==true,true) end)
    pcall(function() configui.setValue("afvr_v381_muzzle_preview",muzzle_preview==true,true) end)
    ui_loading=false
end
SHARED.onHeldChanged=function(asset,category)
    current_asset=tostring(asset or "")
    current_category=tostring(category or "none")
    if current_asset=="" or current_asset=="nil" then
        current_asset=nil;current_category="none";SHARED.current_behavior_asset=nil;SHARED.current_hand_profile_asset=nil;SHARED.current_grip_pose="open";destroy_muzzle_marker()
        if type(SHARED.clearBarrelFxAnchor)=="function" then pcall(SHARED.clearBarrelFxAnchor) end
        if type(SHARED.applyGripPose)=="function" then pcall(SHARED.applyGripPose,"open") end
        apply_grip_alignment()
        return
    end
    local p=profile(current_asset,current_category)
    local h=hand_profile(current_asset,current_category)
    SHARED.current_behavior_asset=current_asset
    SHARED.current_hand_profile_asset=current_asset
    SHARED.current_behavior_style=p.melee_style
    SHARED.current_grip_pose=SHARED.resolveGripPose(current_asset,current_category)
    SHARED.grip_pose_strength=1.0
    SHARED.grip_pose_reverse=false
    push_current()
    local grip_ok=false
    local core=_G.AbioticFactorVR_Core
    if type(core)=="table" and type(core.apply_core_owned_current_grip)=="function" then
        local ok,res=pcall(core.apply_core_owned_current_grip,current_asset,current_category,"behavior_profile_sync");grip_ok=ok and res==true
    elseif type(SHARED.applyGripPose)=="function" then
        local ok,res=pcall(SHARED.applyGripPose,SHARED.current_grip_pose);grip_ok=ok and res==true
    end
    local align_ok=apply_grip_alignment()
    update_muzzle_marker()
    log("CURRENT WEAPON BEHAVIOR | asset="..current_asset.." | style="..tostring(SHARED.resolveMeleeStyle(current_asset,current_category)).." | style_mode="..tostring(p.melee_style).." | reticle_mode="..tostring(p.reticle_mode).." | haptic_scale="..tostring(p.haptic_scale))
    log("CURRENT HAND PROFILE | asset="..current_asset.." | pose="..tostring(h.pose).." | resolved_pose="..tostring(SHARED.current_grip_pose)
        .." | curl="..string.format("%.2f",tonumber(h.curl_strength) or 1.0)
        .." | grip="..string.format("%.2f,%.2f,%.2f / %.1f,%.1f,%.1f",tonumber(h.forward_cm) or 0,tonumber(h.right_cm) or 0,tonumber(h.up_cm) or 0,tonumber(h.pitch) or 0,tonumber(h.yaw) or 0,tonumber(h.roll) or 0)
        .." | root_owner=controller | finger_source=FPArms_local_or_verified_fallback | manual_fine_tune="..tostring(h.manual_fine_tune==true)
        .." | grip_applied="..tostring(grip_ok).." | grip_align="..tostring(align_ok))
end
SHARED.flushBehaviorSave=function(delta,force)
    if not dirty and not hand_dirty then return false end
    dirty_elapsed=dirty_elapsed+(tonumber(delta) or 0)
    if not force and dirty_elapsed<0.55 then return false end
    local ok=true
    if dirty then ok=safe_dump(FILE,profiles) and ok end
    if hand_dirty then ok=safe_dump(HAND_FILE,hand_profiles) and ok end
    if ok then dirty=false;hand_dirty=false;dirty_elapsed=0;return true end
    return false
end

if ok_configui and configui~=nil then
    for id,key in pairs(UI_FIELDS) do
        pcall(function() configui.onCreateOrUpdate(id,function(v)
            if ui_loading or current_asset==nil then return end
            local lim=LIMITS[key];local p=profile(current_asset,current_category)
            p[key]=clamp(v,lim[1],lim[2],lim[3]);dirty=true;dirty_elapsed=0
            if string.find(key,"virtual_muzzle_",1,true) then
                p.barrel_relative_offset_v73=true
                p.virtual_muzzle_enabled=true
                pcall(function() configui.setValue("afvr_v381_virtual_muzzle_enabled",true,true) end)
                if type(SHARED.refreshBarrelFxAnchor)=="function" then pcall(SHARED.refreshBarrelFxAnchor) end
                update_muzzle_marker()
            end
        end) end)
    end
    pcall(function() configui.onCreateOrUpdate("afvr_v381_virtual_muzzle_enabled",function(v)
        if ui_loading or current_asset==nil then return end
        local p=profile(current_asset,current_category);p.virtual_muzzle_enabled=v==true;dirty=true;dirty_elapsed=0;update_muzzle_marker();if type(SHARED.refreshBarrelFxAnchor)=="function" then pcall(SHARED.refreshBarrelFxAnchor) end
    end) end)
    pcall(function() configui.onCreateOrUpdate("afvr_v381_muzzle_preview",function(v)
        if ui_loading then return end
        muzzle_preview=v==true;update_muzzle_marker()
    end) end)
    pcall(function() configui.onCreateOrUpdate("afvr_v38_melee_style",function(v)
        if ui_loading or current_asset==nil then return end
        local p=profile(current_asset,current_category);p.melee_style=UI_STYLE[math.max(1,math.min(8,tonumber(v) or 1))] or "auto";dirty=true;dirty_elapsed=0
        SHARED.current_behavior_style=SHARED.resolveMeleeStyle(current_asset,current_category)
    end) end)
    pcall(function() configui.onCreateOrUpdate("afvr_v38_weapon_reticle_mode",function(v)
        if ui_loading or current_asset==nil then return end
        local p=profile(current_asset,current_category);p.reticle_mode=math.max(1,math.min(3,tonumber(v) or 1));dirty=true;dirty_elapsed=0
    end) end)
    pcall(function() configui.onUpdate("afvr_v38_behavior_save",function()
        if current_asset then
            local p=clone(profile(current_asset,current_category))
            checkpoints[current_asset]=p
            local checkpoint_ok=safe_dump(CHECKPOINT_FILE,checkpoints)
            dirty=true;dirty_elapsed=999;SHARED.flushBehaviorSave(0,true)
            log("CURRENT WEAPON BEHAVIOR CHECKPOINT SAVED | "..current_asset.." | checkpoint_file="..tostring(checkpoint_ok))
        end
    end) end)
    pcall(function() configui.onUpdate("afvr_v38_behavior_reset",function()
        if current_asset then
            local saved=checkpoints[current_asset]
            if type(saved)~="table" then
                log("RESTORE SAVED CHECKPOINT SKIPPED | no checkpoint exists yet | weapon="..current_asset)
                return
            end
            profiles[current_asset]=clone(saved);dirty=true;dirty_elapsed=999
            push_current();update_muzzle_marker()
            SHARED.flushBehaviorSave(0,true)
            log("CURRENT WEAPON BEHAVIOR CHECKPOINT RESTORED | "..current_asset)
        end
    end) end)
    pcall(function() configui.onUpdate("afvr_v38_behavior_factory_reset",function()
        if current_asset then
            profiles[current_asset]=default_profile(current_asset,current_category);dirty=true;dirty_elapsed=999
            push_current();update_muzzle_marker()
            SHARED.flushBehaviorSave(0,true)
            log("CURRENT WEAPON BEHAVIOR FACTORY RESET | hand profile untouched | protected checkpoint preserved | "..current_asset)
        end
    end) end)

end



log("V38.29.7 HAND DEFAULTS | current_live_profiles_frozen=true | semantic_family_seeds=expanded | exact_profile_wins=true | future_same_type_inheritance=true | shield_right_hand_alignment=false")

log("V38.28.5 PUBLIC RC2 STARTUP AUDIT | module=BEHAVIOR_PROFILES | hand_profiles=true | game_authored_finger_grip=true | exact_manual_finetune=true | two_hand_profiles_removed=true | engine_tick_callbacks=0")

log("V38.29.16 HELD ITEM HAND CATEGORIES | expanded_physical_form_seeds=true | current_live_hand_profiles_refrozen=true | manual_exact_wins=true | safe_generic_fallback=true | no_new_engine_tick=true")
log("V38.29.17 HELD ITEM HAND DEFAULTS | newest_live_exact_refrozen=true | physical_form_seeds_refreshed=true | future_same_type_inheritance=true | existing_manual_exact_unchanged=true | no_new_engine_tick=true")
