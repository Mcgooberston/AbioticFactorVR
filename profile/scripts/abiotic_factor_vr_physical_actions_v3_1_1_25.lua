if not pcall(require,"libs/abiotic_build") or type(rawget(_G,"AFVR_LOG_INFO"))~="function" then rawset(_G,"AFVR_LOG_INFO",function(s) uevr.params.functions.log_info(s) end) end -- V344: one log for every script (libs/abiotic_build.lua)
-- Abiotic Factor VR - Physical Actions V3.1.1.25.25 TRUE MELEE 2.4 + V38.29.15 DELIBERATE ARC GATE
-- RIGHT controller remains primary. Experimental two-hand support is removed; LEFT Grip remains reserved for the hotbar.
--
-- V38.3 keeps Abiotic native reload authority while replacing the old strict gesture gate.
--
-- Melee V25.5:
--   * resolves V23's visible melee proxy
--   * enables QUERY-ONLY overlap on that visible weapon
--   * requires real RIGHT-hand swing velocity
--   * requires physical contact where overlap information is available
--   * temporarily aligns Abiotic's HIDDEN gameplay melee source to the visible
--     VR weapon at the contact/attack moment
--   * then issues Abiotic's native RIGHT-trigger attack so its own damage,
--     durability, status effects, enemy reactions and multiplayer path remain
--     authoritative
--   * one target/contact activation per swing/rearm cycle
--
-- This is not custom ApplyDamage. Damage numbers are never invented here.
--
-- If a weapon mesh exposes no overlap collision, V25.5 falls back to the
-- existing deliberate V25.4 physical swing trigger for compatibility.
--
-- RIGHT grip is NEVER consumed/rebound/modified.

local TAG="[AbioticFactorVR-PhysicalActions-V3.1.1.25.25-TrueMelee24-V38.29.15] "

local function log(m)
    local s=TAG..tostring(m)
    local ok=pcall(function() AFVR_LOG_INFO(s) end)
    if not ok then print(s) end
end

local ok_utils,uevrUtils=pcall(require,"libs/uevr_utils")
local ok_controllers,controllers=pcall(require,"libs/controllers")
local ok_configui,configui=pcall(require,"libs/configui")
local ok_bridge,bridge=pcall(require,"libs/afvr_v37_weapon_bridge")
if not ok_utils or not ok_controllers or not ok_bridge
    or uevrUtils==nil or controllers==nil or bridge==nil then
    log("FATAL: required uevrlib/V37 bridge unavailable")
    return
end

local api=uevr.api
local callbacks=uevr.sdk.callbacks

local CFG={
    physical_reload_enabled=false, -- V82: reload is button-only unless the player turns gestures back on
    true_contact_melee_enabled=true,
    haptics_enabled=true,
    haptics_intensity=1.0,
    reload_sensitivity=1.0,
    melee_sensitivity=0.70,
    context_ammo_mode=2, -- 1=V23/default, 2=ranged-only, 3=off
    context_hud_enabled=true,
    context_hud_mode=2, -- 2=balanced/native transient, 3=minimal static; checkbox OFF = manual
    context_ammo_base_enabled=true,
    reload_zone_preview=false,
    grip_pose_enabled=true,
    grip_pose_show_hand=true,
    grip_pose_strength=1.0,
    grip_pose_reverse=false,
    grip_alignment_enabled=true,

    reload_arm_distance_cm=18.0,
    reload_pull_distance_cm=17.0,
    reload_downward_cm=7.0,
    reload_release_distance_cm=30.0,
    reload_timeout_s=1.20,
    reload_cooldown_s=0.85,

    melee_swing_speed_cm_s=200.0,
    melee_right_speed_cm_s=190.0,
    melee_right_over_left_ratio=1.20,
    melee_min_excursion_cm=13.0,
    melee_rearm_speed_cm_s=48.0,
    melee_rearm_hold_s=0.14,
    melee_cooldown_s=0.46,

    -- Contact-melee additions
    melee_contact_source_align_s=0.115,
    melee_no_overlap_fallback=true,
    melee_overlap_probe_grace_s=0.12,
    melee_contact_arm_speed_cm_s=145.0,
    melee_contact_commit_speed_cm_s=200.0,
    melee_contact_min_excursion_cm=13.0,
    melee_contact_memory_s=0.12,

    -- Virtual weapon-tip sweep.
    melee_tip_sweep_enabled=true,
    melee_tip_radius_cm=12.5,
    melee_tip_min_swing_speed_cm_s=120.0,
    melee_tip_trace_channel=0,
    melee_tip_sample_a=0.55,
    melee_tip_sample_b=0.78,
    melee_tip_sample_c=1.00,

    -- Native Arc Pilot motion-authentication gates.
    melee_turn_stick_block_enabled=true,
    melee_turn_stick_threshold=9000,
    melee_move_stick_threshold=6500,

    -- Deliberate right-arm swing.
    melee_arm_relative_speed_cm_s=160.0,
    melee_arm_right_speed_cm_s=180.0,
    melee_arm_excursion_cm=10.0,

    -- While moving with LEFT stick, demand stronger right-hand dominance.
    melee_move_right_over_left_ratio=1.35,
    melee_move_min_excursion_cm=12.0,

    -- Ignore equip/switch tracking discontinuities.
    melee_switch_grace_s=0.20,

    -- V25.13: arc-weapon motion authentication.
    -- These values DO NOT perform collision. They only decide when a real
    -- hammer/club/axe/sword-style physical arc should start Abiotic's own
    -- native melee swing.
    -- V38.29.14 deliberate arc gate. Angular motion proves weapon rotation,
    -- but a sword/axe/hammer/club must ALSO travel through real space. This
    -- prevents a small wrist twist from firing Abiotic's native attack.
    melee_arc_relative_angular_speed_deg_s=300.0,
    melee_arc_right_angular_speed_deg_s=325.0,
    melee_arc_excursion_deg=24.0,
    melee_arc_head_speed_cm_s=220.0,
    melee_arc_min_hand_speed_cm_s=60.0,
    melee_arc_strong_head_speed_cm_s=99999.0, -- retired angular-only bypass
    melee_arc_rearm_angular_speed_deg_s=95.0,

    -- Short integrated arc window. Scalar peaks only: no frame-history table
    -- allocations. V38.29.14 requires a real RIGHT-hand translation peak too.
    melee_arc_window_s=0.13,
    melee_arc_window_idle_reset_s=0.055,
    melee_arc_window_min_motion_deg_s=100.0,
    melee_arc_window_min_angle_deg=22.0,
    melee_arc_window_peak_relative_deg_s=260.0,
    melee_arc_window_peak_right_deg_s=280.0,
    melee_arc_window_peak_head_cm_s=210.0,
    melee_arc_window_min_hand_cm_s=50.0,
    melee_arc_window_strong_head_cm_s=99999.0, -- retired angular-only bypass

    -- Arc weapons rearm a little faster after an obvious completed chop.
    -- Thrust/spear retains the exact V25.12 48cm/s / 0.14s behavior.
    melee_arc_rearm_linear_speed_cm_s=75.0,
    melee_arc_rearm_right_speed_cm_s=110.0,
    melee_arc_rearm_angular_relaxed_deg_s=135.0,
    melee_arc_rearm_hold_s=0.085,

    -- Companion-side vehicle transition backoff. This does not edit V23; it
    -- simply prevents this physical-actions companion from competing with the
    -- core while V23 is rebuilding the player after a pawn/vehicle swap.
    no_fparms_scan_interval_s=0.80,
    post_fparms_quiet_s=0.35,

    injected_input_polls=2,
    windup_below_head_cm=8.0, -- V294: weapon hand this far below the eyes or higher = raised
    windup_drop_s=0.45,       -- V294: lowered this long without a swing = let go
    synthetic_attack_release_polls=2,
    melee_thrust_extension_speed_cm_s=80.0,
    melee_thrust_retract_rearm_cm=5.5,
    melee_thrust_rearm_fallback_s=0.48,
    melee_thrust_retract_deadzone_cm=1.25,
    melee_cycle_release_watchdog_s=0.35,
    melee_cycle_recovery_watchdog_s=0.90,
    held_scan_interval_s=0.40,
    controller_cache_refresh_s=1.50,
    ranged_reload_sample_interval_s=(1.0/45.0),
    disable_legacy_v23_gestures=true,
}


-- V38 companion runtime settings are persisted without ConfigUI saveFile. This
-- avoids the empty-JSON first-launch parse seen in log(10).
local SETTINGS_FILE="abiotic_vr_v38_runtime_settings.json"
local settings_dirty=false
local settings_elapsed=0
local function file_nonempty(path)
    local f=io.open(path,"rb");if not f then return false end
    local n=f:seek("end") or 0;f:close();return n>1
end
local function load_runtime_settings()
    if not file_nonempty(SETTINGS_FILE) then return end
    local ok,v=pcall(function() return json.load_file(SETTINGS_FILE) end)
    if not ok or type(v)~="table" then return end
    if v.physical_reload_enabled~=nil then CFG.physical_reload_enabled=v.physical_reload_enabled==true end
    -- V82: the player asked for button-only reloads. Switch a saved "on" off
    -- once; the checkbox still works afterwards and its choice is kept.
    if tostring(v.reload_button_only_version or "")~="82" then
        CFG.physical_reload_enabled=false
        settings_dirty=true;settings_elapsed=999
        log("V82 RELOAD: physical reload gesture switched off; reload with the game's button. Re-enable under Physical reload if wanted.")
    end
    if v.true_contact_melee_enabled~=nil then CFG.true_contact_melee_enabled=v.true_contact_melee_enabled==true end
    if v.haptics_enabled~=nil then CFG.haptics_enabled=v.haptics_enabled==true end
    CFG.haptics_intensity=math.max(.10,math.min(1.50,tonumber(v.haptics_intensity) or CFG.haptics_intensity))
    CFG.reload_sensitivity=math.max(.60,math.min(1.60,tonumber(v.reload_sensitivity) or CFG.reload_sensitivity))
    CFG.melee_sensitivity=math.max(.60,math.min(1.60,tonumber(v.melee_sensitivity) or CFG.melee_sensitivity))
    if v.hand_fit_combat_version~="38.29.27" then
        CFG.melee_sensitivity=math.min(CFG.melee_sensitivity,0.70)
        settings_dirty=true;settings_elapsed=999
        log("V38.29.27 MELEE: deliberate swing sensitivity=0.70; saved lower sensitivity preserved")
    end
    CFG.context_ammo_mode=math.max(1,math.min(3,tonumber(v.context_ammo_mode) or CFG.context_ammo_mode))
    if v.context_ammo_base_enabled~=nil then CFG.context_ammo_base_enabled=v.context_ammo_base_enabled==true end
    if v.context_hud_enabled~=nil then CFG.context_hud_enabled=v.context_hud_enabled==true end
    CFG.context_hud_mode=math.max(2,math.min(3,tonumber(v.context_hud_mode) or CFG.context_hud_mode))
    if v.grip_pose_enabled~=nil then CFG.grip_pose_enabled=v.grip_pose_enabled==true end
    if tostring(v.native_hand_runtime_version or "") ~= "38.22" then
        CFG.grip_pose_enabled=true
        settings_dirty=true
        settings_elapsed=999
        log("V38.28.2 RC MIGRATION: controller-owned hand root; game-authored finger donor with cached-game fallback")
    end
    if v.grip_pose_show_hand~=nil then CFG.grip_pose_show_hand=v.grip_pose_show_hand~=false end
    CFG.grip_pose_strength=math.max(0.0,math.min(6.0,tonumber(v.grip_pose_strength) or CFG.grip_pose_strength))
    if v.grip_pose_reverse~=nil then CFG.grip_pose_reverse=v.grip_pose_reverse==true end
    if v.grip_alignment_enabled~=nil then CFG.grip_alignment_enabled=v.grip_alignment_enabled~=false end
end
local function mark_settings_dirty() settings_dirty=true;settings_elapsed=0 end
local function flush_runtime_settings(delta,force)
    if not settings_dirty then return end
    settings_elapsed=settings_elapsed+(tonumber(delta) or 0)
    if not force and settings_elapsed<0.55 then return end
    local payload={physical_reload_enabled=CFG.physical_reload_enabled,true_contact_melee_enabled=CFG.true_contact_melee_enabled,
        haptics_enabled=CFG.haptics_enabled,haptics_intensity=CFG.haptics_intensity,
        reload_sensitivity=CFG.reload_sensitivity,melee_sensitivity=CFG.melee_sensitivity,
        context_ammo_mode=CFG.context_ammo_mode,context_ammo_base_enabled=CFG.context_ammo_base_enabled,
        context_hud_enabled=CFG.context_hud_enabled,context_hud_mode=CFG.context_hud_mode,
        grip_pose_enabled=CFG.grip_pose_enabled,grip_pose_show_hand=CFG.grip_pose_show_hand,
        grip_pose_strength=CFG.grip_pose_strength,grip_pose_reverse=CFG.grip_pose_reverse,
        native_hand_runtime_version="38.22",hand_fit_combat_version="38.29.27",reload_button_only_version="82"}
    local ok=pcall(function() json.dump_file(SETTINGS_FILE,payload,4) end)
    if ok then settings_dirty=false;settings_elapsed=0 end
end
load_runtime_settings()
if CFG.context_hud_enabled then CFG.context_ammo_mode=2 end

local S={
    actor_component_class=nil,
    pawn=nil,fp_arms=nil,held_component=nil,held_asset=nil,held_category="none",held_core_family=nil,
    proxy=nil,
    proxy_overlap_enabled=false,
    proxy_overlap_supported=false,

    scan_elapsed=0,

    left_pos=nil,right_pos=nil,last_left=nil,last_right=nil,last_relative=nil,quiet_relative=nil,
    relative_speed=0,right_speed=0,left_speed=0,

    melee_armed=true,
    melee_rearm_elapsed=0,
    melee_cooldown=0,
    melee_count=0,
    melee_contacts=0,
    melee_contact_actor="none",
    melee_overlap_checks=0,
    melee_overlap_nonempty=0,
    melee_overlap_empty_fast=0,
    melee_component_overlap_checks=0,
    melee_component_contacts=0,
    melee_new_contact_hits=0,
    melee_preexisting_rejects=0,
    melee_swing_phase=false,

    -- V25.7 virtual tip/blade sweep state
    kismet_system=nil,
    kismet_init_attempted=false,
    kismet_sphere_trace_available=false,
    tip_direction_sign=1.0,
    tip_length_cm=65.0,
    last_proxy_root=nil,
    last_tip_a=nil,
    last_tip_b=nil,
    last_tip_c=nil,
    tip_sweep_attempts=0,
    tip_sweep_hits=0,
    tip_sweep_failures=0,
    tip_sweep_self_rejects=0,
    tip_rotational_speed=0.0,
    tip_true_swing_speed=0.0,

    right_turn_stick_x=0,
    left_move_stick_x=0,
    left_move_stick_y=0,
    locomotion_active=false,
    turn_blocked_contacts=0,
    locomotion_rejects=0,
    switch_grace_rejects=0,
    melee_switch_grace_remaining=0.0,
    arm_swing_candidates=0,
    rotational_swing_candidates=0,
    trace_gated_frames=0,
    overlap_gated_queries=0,

    native_arc_triggers=0,
    native_arc_running_rejects=0,
    native_arc_turn_rejects=0,
    native_arc_switch_rejects=0,
    native_arc_rearms=0,
    synthetic_attack_releases=0,
    thrust_direction_rejects=0,
    thrust_retract_rearms=0,
    thrust_extension_speed_cm_s=0.0,
    thrust_attack_separation_cm=0.0,
    thrust_attack_relative=nil,
    thrust_attack_axis=nil,
    thrust_retract_progress_cm=0.0,
    thrust_rearm_elapsed=0.0,
    attack_cycle="READY",
    attack_cycle_strikes=0,
    attack_cycle_releases=0,
    attack_cycle_recoveries=0,
    attack_cycle_elapsed=0.0,
    attack_cycle_watchdog_releases=0,
    attack_cycle_watchdog_rearms=0,
    attack_cycle_watchdog_resets=0,

    -- V25.13 arc-motion state. This is motion-only; no hit queries.
    left_rot=nil,right_rot=nil,last_left_rot=nil,last_right_rot=nil,
    right_angular_speed_deg_s=0.0,
    relative_angular_speed_deg_s=0.0,
    arc_angular_excursion_deg=0.0,
    virtual_head_speed_cm_s=0.0,
    melee_motion_family="thrust",
    melee_style="standard",
    melee_trigger_mode="none",
    style_rejects=0,
    native_arc_rotational_candidates=0,
    native_arc_linear_candidates=0,
    native_arc_window_candidates=0,

    arc_window_elapsed=0.0,
    arc_window_idle=0.0,
    arc_window_angle=0.0,
    arc_window_peak_relative=0.0,
    arc_window_peak_right=0.0,
    arc_window_peak_head=0.0,
    arc_window_peak_hand=0.0,

    character_fp_available=false,
    post_fparms_quiet_remaining=0.0,
    transition_backoff_events=0,
    transition_resume_events=0,

    tip_rotational_frame_delta=0.0,
    current_excursion=0.0,
    swing_candidate=false,
    arm_candidate=false,
    rotational_candidate=false,
    melee_contact_set={},
    melee_contact_age={},

    -- hidden gameplay melee source alignment window
    melee_source_saved=nil,
    melee_source_align_remaining=0,

    reload_armed=false,
    reload_arm_left=nil,
    reload_arm_right=nil,
    reload_arm_sep=0,
    reload_away_dir=nil,
    reload_last_left=nil,
    reload_last_speed=0,
    reload_elapsed=0,
    reload_cooldown=0,
    reload_count=0,
    reload_timeouts=0,
    reload_direction_rejects=0,
    reload_quick_completions=0,
    reload_pull_completions=0,
    reload_zone_world=nil,
    reload_zone_marker=nil,
    reload_zone_marker_creates=0,
    reload_zone_marker_failures=0,
    reload_zone_preview_updates=0,
    native_arc_inertia_rejects=0,
    context_ammo_updates=0,
    context_hud_updates=0,
    context_hud_base_captured=false,
    context_temperature_base=true,

    attack_polls=0,attack_release_polls=0,reload_polls=0,
    menu_active=false,heartbeat_elapsed=0,

    controller_cache={},controller_cache_age={},
    controller_position_samples=0,controller_lookup_refreshes=0,
    inactive_tracking_frames=0,ranged_sample_elapsed=0,
    ranged_sample_frames=0,ranged_sample_skips=0,reload_cooldown_tracking_skips=0,

    -- V38.28.2 RC natural foregrip support state. Proximity detection piggybacks the
    -- existing 45 Hz ranged controller sample. Per-frame updates occur only
    -- while a support grip is actively engaged.

    legacy_gesture_disable_elapsed=0,
    legacy_gesture_disable_attempted=false,
    user_right_trigger_down=false,manual_trigger_animation_requests=0,
}

-- V38 shared event bus. V38.28.2 RC keeps RIGHT root controller-owned, uses game-authored finger donor only, and keeps experimental two-hand support removed; scope remains retired.
local SHARED=_G.AbioticFactorVR_V38
if type(SHARED)~="table" then SHARED={};_G.AbioticFactorVR_V38=SHARED end
SHARED.combat_haptics_enabled=CFG.haptics_enabled
SHARED.combat_haptics_intensity=CFG.haptics_intensity
SHARED.grip_pose_enabled=CFG.grip_pose_enabled
SHARED.grip_pose_show_hand=CFG.grip_pose_show_hand
SHARED.grip_pose_strength=CFG.grip_pose_strength
SHARED.grip_pose_reverse=CFG.grip_pose_reverse
SHARED.grip_alignment_enabled=CFG.grip_alignment_enabled
SHARED.applyGripPose=function(style)
    local core=_G.AbioticFactorVR_Core
    if type(core)~="table" or type(core.apply_one_hand_grip_pose)~="function" then return false end
    if CFG.grip_pose_enabled~=true then
        if core.grip_pose_last~=nil and core.grip_pose_last~="none" and core.grip_pose_last~="open" then
            pcall(core.apply_one_hand_grip_pose,"open")
        end
        if type(core.refresh_right_hand_item_visibility)=="function" then pcall(core.refresh_right_hand_item_visibility) end
        return true
    end
    local ok,res=false,false
    local resolved=tostring(style or "open")
    -- V307: this used to try core.update_right_hand_from_game_pose first. That call failed
    -- on every use (it read a name before it existed), so the line below is what has always
    -- run. The failing call and its function are gone; the result is the same.
    local has_item=S.held_category~="none" and S.held_asset~=nil
    if has_item and type(core.request_ranged_hand_pose_burst)=="function" then
        pcall(core.request_ranged_hand_pose_burst,"hand_profile_ui",3)
    end
    ok,res=pcall(core.apply_one_hand_grip_pose,resolved)
    if type(core.refresh_right_hand_item_visibility)=="function" then pcall(core.refresh_right_hand_item_visibility) end
    return ok and res==true
end

local function apply_context_ammo_policy(category,reason)
    if not ok_configui or configui==nil then return end
    local mode=math.max(1,math.min(3,tonumber(CFG.context_ammo_mode) or 1))
    if mode==1 then
        return
    elseif mode==2 then
        pcall(function() configui.setValue("afjb_v5_wrist_ammo",category=="ranged") end)
    else
        pcall(function() configui.setValue("afjb_v5_wrist_ammo",false) end)
    end
    S.context_ammo_updates=(tonumber(S.context_ammo_updates) or 0)+1
end

local function capture_context_hud_base_once()
    if S.context_hud_base_captured or not ok_configui or configui==nil or configui.getValue==nil then return end
    local ok_t,t=pcall(function() return configui.getValue("afjb_v5_wrist_temperature") end)
    if ok_t and t~=nil then S.context_temperature_base=t~=false end
    local ok_a,a=pcall(function() return configui.getValue("afjb_v5_wrist_ammo") end)
    if ok_a and a~=nil then CFG.context_ammo_base_enabled=a~=false end
    S.context_hud_base_captured=true
end

local function apply_context_hud_policy(category,reason)
    if not ok_configui or configui==nil then return end
    capture_context_hud_base_once()
    if not CFG.context_hud_enabled then
        -- Manual mode restores the user's pre-context static visibility.
        pcall(function() configui.setValue("afjb_v5_wrist_temperature",S.context_temperature_base==true) end)
        pcall(function() configui.setValue("afjb_v5_wrist_ammo",CFG.context_ammo_base_enabled==true) end)
        S.context_hud_updates=S.context_hud_updates+1
        return
    end

    -- Context HUD 2.0 remains event-driven. Transient game-owned layers
    -- (notifications/quest/buffs/recipes/chat/subtitles/cooking) keep Abiotic's
    -- native visibility timing. We only gate static wrist clutter on held-item
    -- transitions, so there is still no widget polling loop.
    CFG.context_ammo_mode=2
    apply_context_ammo_policy(category,reason)
    local mode=math.max(2,math.min(3,tonumber(CFG.context_hud_mode) or 2))
    if mode==3 then
        -- Minimal: temperature is hidden as a static panel; all transient
        -- warnings remain game-owned and are not suppressed.
        pcall(function() configui.setValue("afjb_v5_wrist_temperature",false) end)
    else
        pcall(function() configui.setValue("afjb_v5_wrist_temperature",S.context_temperature_base==true) end)
    end
    S.context_hud_updates=S.context_hud_updates+1
end

local function publish_held_authority()
    SHARED.held_asset=S.held_asset
    SHARED.held_category=S.held_category
    SHARED.held_component=S.held_component
    SHARED.held_generation=(tonumber(SHARED.held_generation) or 0)+1
    apply_context_hud_policy(S.held_category,"held_changed")
    if type(SHARED.onHeldChanged)=="function" then
        pcall(SHARED.onHeldChanged,S.held_asset,S.held_category)
    end
end

local function valid(o) return bridge.valid(o) end
local function addr(o) return bridge.address(o) end
local function prop(o,k) return bridge.prop(o,k) end
local function name(o) return bridge.name(o) end

local function fname(v)
    if v==nil then return "" end
    local s=nil
    pcall(function() s=v:to_string() end)
    return s~=nil and tostring(s) or tostring(v)
end

local function vcopy(v)
    if v==nil then return nil end
    return {X=tonumber(v.X) or 0,Y=tonumber(v.Y) or 0,Z=tonumber(v.Z) or 0}
end
local function vsub(a,b)
    return {X=(a.X or 0)-(b.X or 0),Y=(a.Y or 0)-(b.Y or 0),Z=(a.Z or 0)-(b.Z or 0)}
end
local function vlen(v)
    return math.sqrt((v.X or 0)^2+(v.Y or 0)^2+(v.Z or 0)^2)
end
local function vdist(a,b)
    if a==nil or b==nil then return nil end
    return vlen(vsub(a,b))
end
local function vdot(a,b)
    if a==nil or b==nil then return 0 end
    return (a.X or 0)*(b.X or 0)+(a.Y or 0)*(b.Y or 0)+(a.Z or 0)*(b.Z or 0)
end
local function vnorm(v)
    local l=v and vlen(v) or 0
    if l<0.0001 then return nil end
    return {X=(v.X or 0)/l,Y=(v.Y or 0)/l,Z=(v.Z or 0)/l}
end

local function rcopy(r)
    if r==nil then return nil end
    return {
        Pitch=tonumber(r.Pitch) or 0,
        Yaw=tonumber(r.Yaw) or 0,
        Roll=tonumber(r.Roll) or 0
    }
end

local function angle_delta_deg(a,b)
    local d=(tonumber(a) or 0)-(tonumber(b) or 0)
    -- V333: no loop here. A broken reading (infinite or huge) made "while d>180" run for ever.
    if d~=d or d>1e6 or d<-1e6 then return 0 end
    d=(d+180)%360-180
    return d
end

local function rotation_delta_components(now,last)
    if now==nil or last==nil then return 0,0,0 end
    return
        angle_delta_deg(now.Pitch,last.Pitch),
        angle_delta_deg(now.Yaw,last.Yaw),
        angle_delta_deg(now.Roll,last.Roll)
end

local function angular_magnitude(x,y,z)
    return math.sqrt((x or 0)^2+(y or 0)^2+(z or 0)^2)
end

local function get_cached_controller(hand,delta)
    local age=(tonumber(S.controller_cache_age[hand]) or 999)+(tonumber(delta) or 0)
    local c=S.controller_cache[hand]
    if valid(c) and age<CFG.controller_cache_refresh_s then
        S.controller_cache_age[hand]=age
        return c
    end
    c=nil
    pcall(function() c=controllers.getController(hand,true) end)
    S.controller_cache[hand]=valid(c) and c or nil
    S.controller_cache_age[hand]=0
    S.controller_lookup_refreshes=S.controller_lookup_refreshes+1
    return S.controller_cache[hand]
end

local function get_pos(hand,delta)
    local c=get_cached_controller(hand,delta)
    if not valid(c) then return nil end
    local loc=nil
    pcall(function() loc=c:K2_GetComponentLocation() end)
    if loc~=nil then S.controller_position_samples=S.controller_position_samples+1 end
    return vcopy(loc)
end

local function get_rot(hand,delta)
    local c=get_cached_controller(hand,delta)
    if not valid(c) then return nil end
    local rot=nil
    pcall(function() rot=c:K2_GetComponentRotation() end)
    return rcopy(rot)
end

local function get_basis(hand,delta)
    local c=get_cached_controller(hand,delta)
    if not valid(c) then return nil,nil,nil end
    local f,r,u=nil,nil,nil
    pcall(function() f=c:GetForwardVector() end)
    pcall(function() r=c:GetRightVector() end)
    pcall(function() u=c:GetUpVector() end)
    return vcopy(f),vcopy(r),vcopy(u)
end

local function get_pawn()
    local p=nil
    pcall(function() p=api:get_local_pawn(0) end)
    if valid(p) then return p end
    local pc=nil
    pcall(function() pc=api:get_player_controller(0) end)
    if valid(pc) then
        pcall(function() p=pc:GetPawn() end)
        if valid(p) then return p end
        p=prop(pc,"AcknowledgedPawn")
        if valid(p) then return p end
    end
    return nil
end

local function components(actor)
    if not valid(actor) then return nil end
    if S.actor_component_class==nil then
        pcall(function()
            S.actor_component_class=api:find_uobject("Class /Script/Engine.ActorComponent")
        end)
    end
    if S.actor_component_class==nil then return nil end
    local list=nil
    pcall(function() list=actor:GetComponentsByClass(S.actor_component_class) end)
    if list==nil then pcall(function() list=actor:K2_GetComponentsByClass(S.actor_component_class) end) end
    return list
end

local function classify(asset)
    if asset==nil then return "tool" end
    local l=string.lower(asset)

    -- V37.7 RANGE AUTHORITY: explicit ranged paths/tokens MUST win before
    -- generic melee-name tokens. SK_PipePistol contains "pipe", which
    -- previously matched the melee list first and made a ranged pistol fire
    -- when physically swung. Never let a /Weapons/Ranged/ asset enter melee.
    if string.find(l,"/weapons/ranged/",1,true)
        or string.find(l,"/weapons/guns/",1,true)
        or string.find(l,"pistol",1,true)
        or string.find(l,"rifle",1,true)
        or string.find(l,"shotgun",1,true)
        or string.find(l,"crossbow",1,true)
        or string.find(l,"revolver",1,true)
        or string.find(l,"magnum",1,true) then
        return "ranged"
    end
    -- V138: the Antique Shotgun and other old-style guns (keep in step with the core)
    for _,t in ipairs({"blunderbuss","musket","flintlock","antique","boomstick","doublebarrel","double_barrel","scattergun","handcannon","machinegun","machine_gun","minigun"}) do
        if string.find(l,t,1,true) then return "ranged" end
    end

    if string.find(l,"/weapons/melee/",1,true) then return "melee" end
    -- V223: a machine gun from another mod (JotunLMG); only inside a weapons folder
    if string.find(l,"/weapons/",1,true) and string.find(l,"lmg",1,true) then return "ranged" end
    local melee={"hammer","mallet","pickaxe","wrench","crowbar","spear","scepter","sceptre","knife",
        "sword","baton","club","sledge","umbrella","oar","mop","pipe","deskleg","hatchet","katana","pitchfork",
        "saber","sabre","dagger","machete","_axe","/axe/"}
    for _,t in ipairs(melee) do if string.find(l,t,1,true) then return "melee" end end
    return "tool"
end


local function melee_motion_family(asset,core_family)
    local l=string.lower(tostring(asset or ""))
    local cf=string.lower(tostring(core_family or ""))

    -- V38.29.13 FAMILY LOCK:
    -- Only explicit point-first weapons are allowed to use spear/thrust physics.
    -- Do not ever fall unknown melee back to thrust; that made swords/axes feel
    -- like spears whenever a newly-authored asset missed a name token.
    if string.find(l,"shield",1,true) or string.find(cf,"shield",1,true) then
        return "none"
    end
    if string.find(l,"spear",1,true)
        or string.find(l,"pitchfork",1,true)
        or string.find(l,"sceptre",1,true)
        or string.find(l,"scepter",1,true)
        or string.find(l,"pike",1,true)
        or string.find(l,"lance",1,true) then
        return "thrust"
    end

    -- Core families are authoritative when the mesh name is generic.
    if string.find(cf,"laser_katana",1,true)
        or string.find(cf,"tech_blade",1,true)
        or string.find(cf,"hatchet_axe",1,true) then
        return "arc"
    end

    -- Sword/slash, axe/chop, hammer/heavy and club/tool melee all authenticate
    -- by a real controller swing arc. Linear hand travel alone cannot trigger them.
    local arc={
        "hammer","mallet","pickaxe","wrench","crowbar","sword","katana",
        "laserblade","laser_blade","saber","sabre","machete","baton","club",
        "sledge","umbrella","oar","mop","pipe","deskleg","hatchet",
        "_axe","/axe/"," axe","axe_"
    }
    for _,t in ipairs(arc) do
        if string.find(l,t,1,true) then return "arc" end
    end

    -- Knives/daggers keep the existing stab-oriented linear behavior. All other
    -- unknown melee defaults to a standard swing arc rather than spear behavior.
    if string.find(l,"knife",1,true) or string.find(l,"dagger",1,true) then return "thrust" end
    return "arc"
end

local function melee_style(asset,core_family)
    local l=string.lower(tostring(asset or ""))
    local cf=string.lower(tostring(core_family or ""))
    if string.find(l,"shield",1,true) or string.find(cf,"shield",1,true) then return "shield" end
    if string.find(l,"spear",1,true) or string.find(l,"pitchfork",1,true) or string.find(l,"sceptre",1,true) or string.find(l,"scepter",1,true) or string.find(l,"pike",1,true) or string.find(l,"lance",1,true) then return "thrust" end
    if string.find(l,"knife",1,true) or string.find(l,"dagger",1,true) then return "knife" end
    if string.find(l,"sledge",1,true) or string.find(l,"hammer",1,true) or string.find(l,"mallet",1,true) then return "heavy_arc" end
    if string.find(l,"hatchet",1,true) or string.find(l,"pickaxe",1,true) or string.find(l,"_axe",1,true) or string.find(l,"/axe/",1,true) or string.find(l," axe",1,true) or string.find(l,"axe_",1,true) or string.find(cf,"hatchet_axe",1,true) then return "chop" end
    if string.find(l,"katana",1,true) or string.find(l,"sword",1,true) or string.find(l,"saber",1,true) or string.find(l,"sabre",1,true) or string.find(l,"machete",1,true) or string.find(cf,"laser_katana",1,true) or string.find(cf,"tech_blade",1,true) then return "slash" end
    if string.find(l,"crowbar",1,true) or string.find(l,"pipe",1,true) or string.find(l,"club",1,true) or string.find(l,"baton",1,true) or string.find(l,"wrench",1,true) or string.find(l,"oar",1,true) or string.find(l,"mop",1,true) then return "blunt_arc" end
    return melee_motion_family(asset,core_family)=="thrust" and "thrust" or "standard_arc"
end

local STYLE={
    shield={motion=1.00,angular=1.00,excursion=1.00,cooldown=1.00,haptic=0.0,min_hand=99999,min_excursion=99999},
    thrust={motion=1.00,angular=1.00,excursion=1.00,cooldown=1.00,haptic=0.82,min_hand=0,min_excursion=0},
    knife={motion=0.84,angular=0.92,excursion=0.62,cooldown=0.70,haptic=0.68,min_hand=75,min_current_hand=65,min_excursion=4.0},
    -- min_hand/min_excursion are deliberate real-space gates. They are kept
    -- family-specific so swords stay quicker than axes/heavy hammers without
    -- allowing wrist-only rotations to attack.
    heavy_arc={motion=1.22,angular=1.18,excursion=1.42,cooldown=1.36,haptic=1.30,min_hand=145,min_current_hand=130,min_excursion=16.0},
    chop={motion=1.10,angular=1.08,excursion=1.20,cooldown=1.12,haptic=1.14,min_hand=130,min_current_hand=120,min_excursion=14.0},
    -- V38.29.15: Katana/sword slash must be an intentional arm swing.
    slash={motion=1.08,angular=1.08,excursion=1.08,cooldown=1.00,haptic=0.94,min_hand=145,min_current_hand=130,min_excursion=15.0},
    blunt_arc={motion=1.07,angular=1.06,excursion=1.12,cooldown=1.08,haptic=1.07,min_hand=95,min_current_hand=85,min_excursion=10.0},
    standard_arc={motion=1.02,angular=1.02,excursion=1.02,cooldown=1.00,haptic=1.00,min_hand=90,min_current_hand=80,min_excursion=9.0},
}
local function current_behavior()
    if type(SHARED.getBehaviorProfile)=="function" then
        local ok,v=pcall(SHARED.getBehaviorProfile,S.held_asset,S.held_category)
        if ok and type(v)=="table" then return v end
    end
    return nil
end
local function style_params()
    local st=S.melee_style or melee_style(S.held_asset,S.held_core_family)
    if type(SHARED.resolveMeleeStyle)=="function" then
        local ok,v=pcall(SHARED.resolveMeleeStyle,S.held_asset,S.held_category)
        if ok and type(v)=="string" and STYLE[v]~=nil then st=v end
    end
    local p=STYLE[st] or STYLE.standard_arc
    S.melee_style=st
    local b=current_behavior();local weapon_scale=b and tonumber(b.melee_motion_scale) or 1.0
    local global_sens=math.max(0.60,math.min(1.60,tonumber(CFG.melee_sensitivity) or 1.0))
    -- Lower required-motion scale = easier; sensitivity >1 also makes gestures easier.
    local gate=math.max(0.55,math.min(1.8,(weapon_scale or 1.0)/global_sens))
    return p,gate,st
end
local function behavior_num(key,fallback)
    local b=current_behavior();local n=b and tonumber(b[key]) or nil
    return n or fallback
end

local function reload_zone_world(right,delta)
    if right==nil then return nil end
    local f,r,u=get_basis(Handed.Right,delta)
    if f==nil or r==nil or u==nil then return vcopy(right) end
    local forward=behavior_num("reload_zone_forward_cm",0.0)
    local sideways=behavior_num("reload_zone_right_cm",0.0)
    local up=behavior_num("reload_zone_up_cm",0.0)
    return {
        X=(right.X or 0)+(f.X or 0)*forward+(r.X or 0)*sideways+(u.X or 0)*up,
        Y=(right.Y or 0)+(f.Y or 0)*forward+(r.Y or 0)*sideways+(u.Y or 0)*up,
        Z=(right.Z or 0)+(f.Z or 0)*forward+(r.Z or 0)*sideways+(u.Z or 0)*up,
    }
end

local function destroy_reload_zone_marker()
    if valid(S.reload_zone_marker) then
        pcall(function() uevrUtils.detachAndDestroyComponent(S.reload_zone_marker,true,true) end)
    end
    S.reload_zone_marker=nil
end

local function ensure_reload_zone_marker()
    if not CFG.reload_zone_preview then destroy_reload_zone_marker();return false end
    if valid(S.reload_zone_marker) then return true end
    local marker=nil
    local ok=pcall(function()
        marker=uevrUtils.createStaticMeshComponent(
            "StaticMesh /Engine/EngineMeshes/Sphere.Sphere",
            {visible=true,collisionEnabled=false,tag="AbioticVR_V386_ReloadZoneMarker"}
        )
    end)
    if not ok or not valid(marker) then
        S.reload_zone_marker_failures=S.reload_zone_marker_failures+1
        return false
    end
    S.reload_zone_marker=marker
    S.reload_zone_marker_creates=S.reload_zone_marker_creates+1
    pcall(function() marker:SetIsReplicated(false) end)
    pcall(function() marker:SetCollisionEnabled(0,false) end)
    pcall(function() marker:SetGenerateOverlapEvents(false) end)
    pcall(function() marker:SetCastShadow(false) end)
    pcall(function()
        if uevrUtils.set_component_relative_scale~=nil then
            uevrUtils.set_component_relative_scale(marker,{X=.035,Y=.035,Z=.035})
        else
            marker:SetRelativeScale3D(uevrUtils.vector(.035,.035,.035))
        end
    end)
    pcall(function()
        local mat=uevrUtils.find_required_object("Material /Engine/EngineMaterials/EmissiveMeshMaterial.EmissiveMeshMaterial")
        if mat~=nil then marker:SetMaterial(0,mat) end
    end)
    return true
end

local function update_reload_zone_marker(zone)
    if not CFG.reload_zone_preview or S.held_category~="ranged" or zone==nil then
        destroy_reload_zone_marker();return
    end
    if not ensure_reload_zone_marker() then return end
    pcall(function()
        S.reload_zone_marker:K2_SetWorldLocation(
            uevrUtils.vector(zone.X or 0,zone.Y or 0,zone.Z or 0),false,nil,false
        )
    end)
    S.reload_zone_preview_updates=S.reload_zone_preview_updates+1
end

local function virtual_arc_radius_cm(asset)
    local l=string.lower(tostring(asset or ""))
    if string.find(l,"hammer",1,true) or string.find(l,"mallet",1,true)
        or string.find(l,"hatchet",1,true) or string.find(l,"axe",1,true)
        or string.find(l,"pickaxe",1,true) then return 58.0 end
    if string.find(l,"sword",1,true) or string.find(l,"katana",1,true)
        or string.find(l,"saber",1,true) or string.find(l,"sabre",1,true) then
        return 82.0
    end
    if string.find(l,"club",1,true) or string.find(l,"baton",1,true)
        or string.find(l,"crowbar",1,true) or string.find(l,"pipe",1,true)
        or string.find(l,"oar",1,true) or string.find(l,"mop",1,true) then
        return 70.0
    end
    return 62.0
end

local function menu_active()
    local pc=nil
    pcall(function() pc=api:get_player_controller(0) end)
    if not valid(pc) then return false end
    local c=prop(pc,"bShowMouseCursor")
    return c==true or tonumber(c)==1
end

local function haptic(hand,dur,freq,amp,style_mul)
    if not CFG.haptics_enabled or uevrUtils.triggerHapticVibration==nil then return end
    local b=current_behavior();local weapon=(b and tonumber(b.haptic_scale)) or 1.0
    local global=math.max(0.10,math.min(1.50,tonumber(CFG.haptics_intensity) or 1.0))
    local final=math.max(0.02,math.min(1.0,(amp or .45)*weapon*global*(style_mul or 1.0)))
    pcall(function() uevrUtils.triggerHapticVibration(hand,0,dur or .04,freq or 500,final) end)
end

local function cancel_reload()
    S.reload_armed=false
    S.reload_arm_left=nil
    S.reload_arm_right=nil
    S.reload_arm_sep=0
    S.reload_away_dir=nil
    S.reload_last_left=nil
    S.reload_last_speed=0
    S.reload_elapsed=0
end

-- V38.28.2 RC: experimental two-hand support removed from runtime.

local function restore_melee_source()
    -- V25.11: gameplay-source transform writes retired for performance.
    S.melee_source_saved=nil
    S.melee_source_align_remaining=0
end

local reset_virtual_tips
local melee_length_for_asset

local RADIAL=require("libs/abiotic_melee_radial").new(uevr.params.vr)
-- V198: swings are judged from the hand's movement in the room, against the head
local MOTION=nil
pcall(function() MOTION=require("libs/abiotic_melee_motion").new(uevr.params.vr) end)
local MOTION_ZERO_ROT={Pitch=0,Yaw=0,Roll=0}
-- V116: the game's swing is aimed at the weapon tip (see libs/abiotic_melee_aim.lua).
local function aim_vec(v) if v==nil then return nil end;local ok,x,y,z=pcall(function() return v.X,v.Y,v.Z end);if ok and x then return {X=x,Y=y,Z=z} end;return nil end
-- V117: bridge to the UE4SS companion mod (ue4ss/Mods/AFVRBridge).
local BRIDGE=require("libs/abiotic_ue4ss_bridge").new({
    valid=function(o) return valid(o) end,key=function(o) return addr(o) end,
    log=function(m) log(m) end,
    pawn=function() return S.pawn end,
    create=function(pawn)
        return uevrUtils.create_component_of_class("Class /Script/Engine.SceneComponent",true,nil,false,pawn)
    end,
    scale=function(c,s) c:SetRelativeScale3D(uevrUtils.vector(s)) end,
    place=function(c,loc,rot)
        local hit=rawget(_G,"reusable_hit_result")
        c:K2_SetWorldLocation(uevrUtils.vector(loc),false,hit,true)
        c:K2_SetWorldRotation(uevrUtils.rotator(rot),false,hit,true)
    end,
})
-- V121: a second marker carries the VR gun's barrel (where arrows / bolts start).
local MUZZLE=require("libs/abiotic_ue4ss_bridge").new({
    mark=require("libs/abiotic_ue4ss_bridge").MUZZLE_MARK,name="gun barrel",
    valid=function(o) return valid(o) end,key=function(o) return addr(o) end,
    log=function(m) log(m) end,
    pawn=function() return S.pawn end,
    create=function(pawn)
        return uevrUtils.create_component_of_class("Class /Script/Engine.SceneComponent",true,nil,false,pawn)
    end,
    scale=function(c,s) c:SetRelativeScale3D(uevrUtils.vector(s)) end,
    place=function(c,loc,rot)
        local hit=rawget(_G,"reusable_hit_result")
        c:K2_SetWorldLocation(uevrUtils.vector(loc),false,hit,true)
        c:K2_SetWorldRotation(uevrUtils.rotator(rot),false,hit,true)
    end,
})
local THROW_YAW_KEY=nil
local HAND_THROW_YAW=45 -- keep in step with the companion (TH.YAW)
-- V140: throwing with your real arm. A third marker carries the right hand's
-- velocity (cm/s, world axes) in its RELATIVE location (it is only a data
-- carrier, nothing is drawn). The UE4SS companion gives a thrown item that
-- velocity a moment after the game launches it. The peak of the last 0.12 s is
-- used, so letting go just after the fastest point still throws hard.
local THROW=require("libs/abiotic_ue4ss_bridge").new({
    mark=require("libs/abiotic_ue4ss_bridge").THROW_MARK,name="throw speed",
    valid=function(o) return valid(o) end,key=function(o) return addr(o) end,
    log=function(m) log(m) end,
    pawn=function() return S.pawn end,
    create=function(pawn)
        return uevrUtils.create_component_of_class("Class /Script/Engine.SceneComponent",true,nil,false,pawn)
    end,
    scale=function(c,s) c:SetRelativeScale3D(uevrUtils.vector(s)) end,
    place=function(c,vel,rot)
        local hit=rawget(_G,"reusable_hit_result")
        c:K2_SetRelativeLocation(uevrUtils.vector(vel),false,hit,true)
        -- V345: the marker's relative yaw tells the companion whether the hand's velocity
        -- is to be used (HAND_THROW_YAW) or the game's own throw kept (0). Written when it changes.
        local key=tostring(addr(c)).."|"..tostring(rot and rot.Yaw)
        if THROW_YAW_KEY~=key and rot then
            c:K2_SetRelativeRotation(uevrUtils.rotator(rot),false,hit,true)
            THROW_YAW_KEY=key
        end
    end,
})
local THROW_S={samples={},logs=0}
-- V202: a fourth marker carries the whole blade for the UE4SS contact hits:
-- location = the blade's base (the hand), rotation = towards the tip, Roll =
-- the blade's length in cm. With it the companion checks the WHOLE blade (and
-- its sweep), not only the tip: a sword's edge striking a wall counts.
local BLADE=require("libs/abiotic_ue4ss_bridge").new({
    mark=require("libs/abiotic_ue4ss_bridge").BLADE_MARK,name="weapon blade",
    valid=function(o) return valid(o) end,key=function(o) return addr(o) end,
    log=function(m) log(m) end,
    pawn=function() return S.pawn end,
    create=function(pawn)
        return uevrUtils.create_component_of_class("Class /Script/Engine.SceneComponent",true,nil,false,pawn)
    end,
    scale=function(c,s) c:SetRelativeScale3D(uevrUtils.vector(s)) end,
    place=function(c,loc,rot)
        local hit=rawget(_G,"reusable_hit_result")
        c:K2_SetWorldLocation(uevrUtils.vector(loc),false,hit,true)
        c:K2_SetWorldRotation(uevrUtils.rotator(rot),false,hit,true)
    end,
})
-- V328: a wide weapon head (sledgehammer, axe, pickaxe, mace ...) is given to the companion as
-- one or two more lines, written like the blade: location = one end of the head, rotation =
-- towards its other end, Roll = its length in cm. The companion (V328 or later) follows those
-- ends too, so the head hits what the HEAD goes into, not what the handle's line meets.
local HEADS={}
for i,mark in ipairs(require("libs/abiotic_ue4ss_bridge").HEAD_MARKS) do
    HEADS[i]=require("libs/abiotic_ue4ss_bridge").new({
        mark=mark,name="weapon head "..i,
        valid=function(o) return valid(o) end,key=function(o) return addr(o) end,
        log=function(m) log(m) end,
        pawn=function() return S.pawn end,
        create=function(pawn)
            return uevrUtils.create_component_of_class("Class /Script/Engine.SceneComponent",true,nil,false,pawn)
        end,
        scale=function(c,s) c:SetRelativeScale3D(uevrUtils.vector(s)) end,
        place=function(c,loc,rot)
            local hit=rawget(_G,"reusable_hit_result")
            c:K2_SetWorldLocation(uevrUtils.vector(loc),false,hit,true)
            c:K2_SetWorldRotation(uevrUtils.rotator(rot),false,hit,true)
        end,
    })
end
local HEAD_ROT,HEAD_LOC={Pitch=0,Yaw=0,Roll=0},{X=0,Y=0,Z=0}
-- head = nil, or the head's edges in the world: {{a={X,Y,Z},b={X,Y,Z}}, ...}
local function publish_heads(head,make)
    for i=1,#HEADS do
        local l=head and head[i]
        local m=HEADS[i]
        if l then
            local dx,dy,dz=l.b.X-l.a.X,l.b.Y-l.a.Y,l.b.Z-l.a.Z
            local len=math.sqrt(dx*dx+dy*dy+dz*dz)
            if len>=2 then
                HEAD_ROT.Pitch=math.deg(math.asin(math.max(-1,math.min(1,dz/len))));HEAD_ROT.Yaw=math.deg(math.atan(dy,dx));HEAD_ROT.Roll=math.min(179,len)
                HEAD_LOC.X,HEAD_LOC.Y,HEAD_LOC.Z=l.a.X,l.a.Y,l.a.Z
                m:publish(HEAD_ROT,HEAD_LOC)
                if S.v328_told~=S.held_asset and (S.v328_logs or 0)<12 then S.v328_told=S.held_asset;S.v328_logs=(S.v328_logs or 0)+1;log(string.format("MELEE WEAPON HEAD | %s | its head is %.0f cm wide: the head's own edges are given to the UE4SS companion",tostring(S.held_asset):match("([^%./]+)$") or "?",len)) end
            else l=nil end
        end
        -- hidden when there is no head. (make: a melee weapon is held - the markers are made
        -- then, so the companion finds them at once and not on a later look)
        if not l and (m.active or (make and m.component==nil)) then m:publish(nil,nil) end
    end
end
-- V330: PUNCHES. With nothing in your hands each fist is given to the companion as a short line
-- (wrist to knuckles, from the core: SHARED.afvr_fists). The companion (V330 or later) sends
-- the game's own unarmed hit when a fist goes into something fast, along the forearm.
-- Off: SHARED.afvr_punch=false.
local FISTS={}
for _,side in ipairs({"R","L"}) do
    FISTS[side]={speed=0,m=require("libs/abiotic_ue4ss_bridge").new({
        mark=require("libs/abiotic_ue4ss_bridge").FIST_MARKS[side],name=(side=="R" and "right" or "left").." fist",
        valid=function(o) return valid(o) end,key=function(o) return addr(o) end,
        log=function(m) log(m) end,
        pawn=function() return S.pawn end,
        create=function(pawn)
            return uevrUtils.create_component_of_class("Class /Script/Engine.SceneComponent",true,nil,false,pawn)
        end,
        scale=function(c,sc) c:SetRelativeScale3D(uevrUtils.vector(sc)) end,
        place=function(c,loc,rot)
            local hit=rawget(_G,"reusable_hit_result")
            c:K2_SetWorldLocation(uevrUtils.vector(loc),false,hit,true)
            c:K2_SetWorldRotation(uevrUtils.rotator(rot),false,hit,true)
        end,
    })}
end
local FIST_ROT={Pitch=0,Yaw=0,Roll=0}
local function publish_fists()
    local on=SHARED.afvr_punch~=false and (tonumber(SHARED.afvr_companion_version) or 0)>=330
        and S.held_category=="none" and not S.menu_active and valid(S.pawn)
    local fists=SHARED.afvr_fists
    local now=os.clock()
    for side,F in pairs(FISTS) do
        local e=on and fists and fists[side] or nil
        if side=="R" and SHARED.afvr_hand_grab_holding==true then e=nil end -- an item is in that hand
        local shown=false
        if e and e.at and now-e.at<0.08 then
            local b,t=e.base,e.tip
            local dx,dy,dz=t.X-b.X,t.Y-b.Y,t.Z-b.Z
            local len=math.sqrt(dx*dx+dy*dy+dz*dz)
            if len>=3 and len<=40 then
                FIST_ROT.Pitch=math.deg(math.asin(math.max(-1,math.min(1,dz/len))));FIST_ROT.Yaw=math.deg(math.atan(dy,dx));FIST_ROT.Roll=len
                F.m:publish(FIST_ROT,b)
                shown=true
                -- how fast this fist is moving (which hand gets the buzz when a punch lands)
                if F.px and F.pt and now>F.pt then
                    local v=math.sqrt((t.X-F.px)^2+(t.Y-F.py)^2+(t.Z-F.pz)^2)/(now-F.pt)
                    F.speed=math.max(v,F.speed*0.8)
                end
                F.px,F.py,F.pz,F.pt=t.X,t.Y,t.Z,now
                if not S.v330_told then S.v330_told=true;log("PUNCH | fists are given to the UEVR companion V"..tostring(SHARED.afvr_companion_version).." | an empty hand that goes into something fast, along the forearm, is a punch") end
            end
        end
        if not shown then
            F.px=nil;F.speed=F.speed*0.8
            -- made as soon as you are empty-handed, so the companion finds them at once
            if F.m.active or (on and F.m.component==nil) then F.m:publish(nil,nil) end
        end
    end
end
-- V323: DIRECT HITS. With a UE4SS companion of V323 or later the weapon itself hits what it
-- goes into (the companion follows the blade and sends the game's real hit for the exact
-- point). This script then no longer presses the attack button for a swing or a touch - that
-- started the game's own swing, which hit late and where its line met, "like a guess".
-- The blade's length is given to the companion as a NEGATIVE roll to ask for it. With an
-- older companion everything stays as it was. Shields keep the old way.
local function direct_melee()
    if (tonumber(SHARED.afvr_companion_version) or 0)<325 then return false end -- V325: 323 and 324 judged every strike "already inside"
    return not tostring(S.held_asset or ""):lower():find("shield",1,true)
end
local function publish_blade()
    local t=SHARED.afvr_melee_tip
    if S.held_category~="melee" or S.menu_active or not t or not t.base or os.clock()-(t.at or -10)>0.25 then BLADE:publish(nil,nil);publish_heads(nil);return end
    local b=t.base
    local dx,dy,dz=t.X-b.X,t.Y-b.Y,t.Z-b.Z
    local len=math.sqrt(dx*dx+dy*dy+dz*dz)
    if len<5 then BLADE:publish(nil,nil);publish_heads(nil);return end
    local rot={Pitch=math.deg(math.asin(math.max(-1,math.min(1,dz/len)))),Yaw=math.deg(math.atan(dy,dx)),Roll=math.min(179,len)}
    if direct_melee() then
        rot.Roll=-rot.Roll
        if not S.v323_told then S.v323_told=true;log("MELEE DIRECT HITS | asked of the UE4SS companion V"..tostring(SHARED.afvr_companion_version).." | the weapon hits what it goes into; no attack button is pressed for swings or touches") end
    end
    BLADE:publish(rot,{X=b.X,Y=b.Y,Z=b.Z})
    publish_heads(rot.Roll<0 and t.head or nil,rot.Roll<0) -- only with direct hits
end
local function publish_throw()
    if S.menu_active or not valid(S.pawn) or S.held_category==nil then THROW:publish(nil,nil);THROW_S.samples={};return end
    local p=nil
    pcall(function() p=get_pos(Handed.Right,0) end)
    if not p then THROW:publish(nil,nil);return end
    local t=os.clock()
    local list=THROW_S.samples
    list[#list+1]={t=t,p=p}
    while #list>1 and t-list[1].t>0.2 do table.remove(list,1) end
    -- velocity over ~3 frames, peak of the last 0.12 s
    local best,bs=nil,-1
    for i=#list,2,-1 do
        local a=list[i];if t-a.t>0.12 then break end
        local j=i-1
        while j>1 and a.t-list[j].t<0.03 do j=j-1 end
        local b=list[j];local dt=a.t-b.t
        if dt>0.005 then
            local v={X=(a.p.X-b.p.X)/dt,Y=(a.p.Y-b.p.Y)/dt,Z=(a.p.Z-b.p.Z)/dt}
            local sp=math.sqrt(v.X*v.X+v.Y*v.Y+v.Z*v.Z)
            if sp>bs then best,bs=v,sp end
        end
    end
    THROW_S.speed=bs>0 and bs or 0
    if best then THROW:publish({Pitch=0,Yaw=SHARED.afvr_hand_throw==true and HAND_THROW_YAW or 0,Roll=0},best) else THROW:publish(nil,nil) end
end
-- V141: feedback from the game, through the UE4SS companion. It counts the
-- game's CONFIRMED melee hits in the "feedback" marker's relative location X;
-- each new one is a strong, short buzz in the hand that holds the weapon
-- (the swing that connected), scaled by how fast the tip was moving.
local FEEDBACK=require("libs/abiotic_ue4ss_bridge").new({
    mark=require("libs/abiotic_ue4ss_bridge").FEEDBACK_MARK,name="game feedback",
    valid=function(o) return valid(o) end,key=function(o) return addr(o) end,
    log=function(m) log(m) end,
    pawn=function() return S.pawn end,
    create=function(pawn)
        return uevrUtils.create_component_of_class("Class /Script/Engine.SceneComponent",true,nil,false,pawn)
    end,
    scale=function(c,s) c:SetRelativeScale3D(uevrUtils.vector(s)) end,
    place=function() end,
})
-- V336: the real melee hit is sent from here (see libs/abiotic_strike.lua for why). The
-- companion writes the line of a strike into the "strike" marker; this side traces it again
-- into a real hit result and makes the game's own hit calls with it.
local STRIKE_MARKER=require("libs/abiotic_ue4ss_bridge").new({
    mark=require("libs/abiotic_ue4ss_bridge").STRIKE_MARK,name="strike line",
    valid=function(o) return valid(o) end,key=function(o) return addr(o) end,
    log=function(m) log(m) end,
    pawn=function() return S.pawn end,
    create=function(pawn)
        return uevrUtils.create_component_of_class("Class /Script/Engine.SceneComponent",true,nil,false,pawn)
    end,
    scale=function(c,s) c:SetRelativeScale3D(uevrUtils.vector(s)) end,
    place=function() end,
})
local STRIKE_HIT=nil
local STRIKE=require("libs/abiotic_strike").new({
    valid=function(o) return valid(o) end,
    log=function(m) log(m) end,
    pawn=function() return S.pawn end,
    feedback=function() return FEEDBACK.component end,
    marker=function() return STRIKE_MARKER.component end,
    item=function(pawn) local i=nil;pcall(function() i=pawn.ItemInHand_BP end);return i end,
    trace=function(pawn,ax,ay,az,bx,by,bz,item)
        local make=rawget(_G,"Vector3d") or rawget(_G,"Vector3f")
        if not make then return nil end
        -- its own hit result (the shared one is written by every other trace of the mod)
        STRIKE_HIT=STRIKE_HIT or uevrUtils.get_struct_object("ScriptStruct /Script/Engine.HitResult")
        if STRIKE_HIT==nil then return nil end
        local dx,dy,dz=bx-ax,by-ay,bz-az
        local len=math.sqrt(dx*dx+dy*dy+dz*dz)
        if len<0.01 then return nil end
        local ignore=valid(item) and {pawn,item} or {pawn}
        -- channel 3: the game's own melee channel ("Bullet"; creatures block it)
        local hit=uevrUtils.getLineTraceHitResult(make.new(ax,ay,az),make.new(dx/len,dy/len,dz/len),3,false,ignore,nil,len,false,STRIKE_HIT)
        return hit
    end,
    -- V340: a stab and a cut feel different in the hand (see libs/abiotic_strike.lua)
    feel=function(kind,windup)
        if kind=="punch" or not CFG.haptics_enabled or uevrUtils.triggerHapticVibration==nil then return end
        local k=windup and 1.5 or 1.0
        local two=SHARED.afvr_two_hand_melee==true
        if kind=="stab" then
            -- one hard knock, and its echo
            haptic(Handed.Right,.030*k,300,1.0,1.0)
            pcall(function() uevrUtils.triggerHapticVibration(Handed.Right,.055,.020,190,.45) end)
            if two then haptic(Handed.Left,.030*k,300,.6,1.0) end
        else
            -- a longer, lower drag
            haptic(Handed.Right,.100*k,95,.8,1.0)
            if two then haptic(Handed.Left,.100*k,95,.5,1.0) end
        end
    end,
    describe=function(hit)
        local dt=uevrUtils.getCleanHitResult(hit)
        local a=dt and dt.Actor
        if not valid(a) then return "nothing named" end
        local n,c="?","?"
        pcall(function() n=a:get_fname():to_string() end)
        pcall(function() c=a:get_class():get_fname():to_string() end)
        return n.." ("..c..")"..(dt.BoneName and dt.BoneName~="None" and (" bone "..tostring(dt.BoneName)) or "")
    end,
})
-- V336: a held gun that touches a wall clinks (the game's impact sound; never a hit). The core
-- stops the gun at the wall and knows the point; it goes to the companion in the "clink"
-- marker's relative location (a new point = a new touch).
local CLINK=require("libs/abiotic_ue4ss_bridge").new({
    mark=require("libs/abiotic_ue4ss_bridge").CLINK_MARK,name="gun touch",
    valid=function(o) return valid(o) end,key=function(o) return addr(o) end,
    log=function(m) log(m) end,
    pawn=function() return S.pawn end,
    create=function(pawn)
        return uevrUtils.create_component_of_class("Class /Script/Engine.SceneComponent",true,nil,false,pawn)
    end,
    scale=function(c,s) c:SetRelativeScale3D(uevrUtils.vector(s)) end,
    place=function(c,p,_rot)
        local hit=rawget(_G,"reusable_hit_result")
        c:K2_SetRelativeLocation(uevrUtils.vector(p),false,hit,true)
    end,
})
local CLINK_S={at=nil,last=-10,sent=0,next=0,rot={Pitch=0,Yaw=0,Roll=0}}
local function publish_clink()
    -- both markers exist from the start (looked after twice a second), so the companion finds
    -- them on its first look
    local now=os.clock()
    if now>=CLINK_S.next then CLINK_S.next=now+0.5;STRIKE_MARKER:ensure();CLINK:ensure() end
    local t=SHARED.afvr_gun_touch
    if type(t)~="table" or t.at==CLINK_S.at then return end
    CLINK_S.at=t.at
    if SHARED.afvr_gun_clink==false or S.held_category~="ranged" or S.menu_active then return end
    if now-CLINK_S.last<0.25 or now-(tonumber(t.at) or 0)>0.2 then return end
    CLINK_S.last=now
    if CLINK:publish(CLINK_S.rot,t) then
        CLINK_S.sent=CLINK_S.sent+1
        if CLINK_S.sent<=6 then log(string.format("GUN CLINK | the gun touched something at %.0f cm/s: the point is given to the UE4SS companion (the game's impact sound, no hit) | total=%d",tonumber(t.speed) or 0,CLINK_S.sent)) end
    end
end
local FB={hits=nil,buzzes=0,menu=nil,menu_ticks=0}
local function feedback_frame()
    -- the swing's peak tip speed, fading over ~0.4 s (the game confirms a hit a moment after the swing)
    local now=os.clock();local dt=math.max(0,now-(FB.t or now));FB.t=now
    FB.peak=math.max((FB.peak or 0)*math.exp(-dt/0.4),tonumber(S.tip_true_swing_speed) or 0,tonumber(THROW_S.speed) or 0) -- V143: the hand's own speed too (tip speed read 0)
    S.v141_tip_speed=FB.peak
    local c=FEEDBACK:ensure()
    if not valid(c) then return end
    local n=nil
    -- V201: Y = widgets the game has made (the companion counts them), Z = the
    -- companion's once-a-second count (it is running). Read by the HUD pass.
    pcall(function()
        local r=c.RelativeLocation
        n=tonumber(r.X)
        local y,z=tonumber(r.Y),tonumber(r.Z)
        local w=SHARED.afvr_widget_events or {}
        SHARED.afvr_widget_events=w
        if z and z~=w.alive_count then w.alive_count=z;w.alive_at=os.clock() end
        if y and y>=0 and y~=w.made then w.made=y;w.changed_at=os.clock() end
    end)
    if n==nil then return end
    if FB.hits==nil or n<FB.hits then FB.hits=n;return end
    if n>FB.hits then
        FB.hits=n
        local speed=tonumber(S.v141_tip_speed) or 0
        local amp=math.max(0.55,math.min(1.0,0.55+speed/900))
        -- V330: a punch is felt in the fist that threw it
        local hand=Handed.Right
        if S.held_category=="none" and FISTS.L.speed>FISTS.R.speed then hand=Handed.Left end
        haptic(hand,.085,140,amp,1.0)
        FB.buzzes=FB.buzzes+1
        if FB.buzzes<=12 then log(string.format("MELEE HIT FELT | the game confirmed a hit | buzz=%.2f | tip_speed_cm_s=%.0f | total=%d",amp,speed,FB.buzzes)) end
    end
end
-- V141: menus react: a soft double tick when one opens, a single one when it closes.
local function menu_feedback()
    local open=S.menu_active==true
    if FB.menu==nil then FB.menu=open;return end
    if open==FB.menu then return end
    FB.menu=open
    if open then
        haptic(Handed.Right,.018,320,.30,1.0)
        FB.second_tick=os.clock()+0.07
    else
        haptic(Handed.Right,.022,220,.26,1.0)
    end
    FB.menu_ticks=FB.menu_ticks+1
    if FB.menu_ticks<=6 then log("MENU REACTION | "..(open and "opened: double tick" or "closed: single tick")) end
end
local function menu_feedback_tick()
    if FB.second_tick and os.clock()>=FB.second_tick then
        FB.second_tick=nil
        haptic(Handed.Right,.018,320,.30,1.0)
    end
end
local function publish_muzzle()
    if S.held_category~="ranged" or S.menu_active or type(SHARED.getBarrelFxAnchor)~="function" then MUZZLE:publish(nil,nil);return end
    local a=SHARED.getBarrelFxAnchor()
    if not valid(a) then MUZZLE:publish(nil,nil);return end
    local l=aim_vec(a:K2_GetComponentLocation())
    local r=a:K2_GetComponentRotation()
    if l and r then MUZZLE:publish({Pitch=r.Pitch,Yaw=r.Yaw,Roll=r.Roll},l) else MUZZLE:publish(nil,nil) end
    -- V123: once per gun, how far the barrel point is from the right hand
    if l and S.v123_muzzle_logged~=S.held_asset and (S.v123_muzzle_logs or 0)<12 then
        local hand=nil
        pcall(function() hand=get_pos(Handed.Right,0) end)
        if hand then
            S.v123_muzzle_logged=S.held_asset;S.v123_muzzle_logs=(S.v123_muzzle_logs or 0)+1
            log(string.format("GUN BARREL POINT | barrel_to_right_hand_cm=%.0f | item=%s",vdist(l,hand) or -1,tostring(S.held_asset or ''):match('([^%./]+)$') or '?'))
        end
    end
end
local AIM=require("libs/abiotic_melee_aim").new({
    publish=function(rot,target) BRIDGE:publish(rot,target) end,
    now=os.clock,log=function(m) log(m) end,
    camera=function()
        local loc=nil
        pcall(function()
            local pc=api:get_player_controller(0)
            local cm=pc and pc.PlayerCameraManager
            if cm then loc=aim_vec(cm:GetCameraLocation()) end
        end)
        if loc==nil and valid(S.pawn) then
            -- fallback: the pawn's eyes
            pcall(function()
                local p=aim_vec(S.pawn:K2_GetActorLocation())
                local eye=tonumber(S.pawn.BaseEyeHeight) or 60
                if p then loc={X=p.X,Y=p.Y,Z=p.Z+eye} end
            end)
        end
        return loc
    end,
    tip=function()
        if S.last_tip_c then return S.last_tip_c end
        -- V117: the melee-wall code knows the tip even when this script found no weapon proxy
        local t=SHARED.afvr_melee_tip
        if t and os.clock()-(t.at or -10)<0.25 then return t end
        return nil
    end,
    swinging=function()
        if not valid(S.pawn) then return nil end
        local ok,v=pcall(function() return S.pawn.PerformingMeleeSwing end)
        if ok and type(v)=="boolean" then return v end
        return nil
    end,
    get_rotation=function()
        if not valid(S.pawn) then return nil end
        local ok,r=pcall(function() local x=S.pawn.LastMeleeSwingRotation;return {Pitch=x.Pitch,Yaw=x.Yaw,Roll=x.Roll} end)
        return ok and r or nil
    end,
    set_rotation=function(r)
        if not valid(S.pawn) then return false end
        return (pcall(function() S.pawn.LastMeleeSwingRotation={Pitch=r.Pitch,Yaw=r.Yaw,Roll=r.Roll} end))
    end,
    hits=function()
        if not valid(S.pawn) then return nil end
        local list=nil
        pcall(function()
            local arr=S.pawn.ActorsHitThisMeleeSwing
            if arr==nil then return end
            list={}
            for _,a in ipairs(arr) do if valid(a) then list[#list+1]=name(a) end end
        end)
        return list
    end,
})
local function reset_motion()
    RADIAL:reset()
    S.last_left=nil;S.last_right=nil;S.last_relative=nil;S.quiet_relative=nil
    S.last_left_rot=nil;S.last_right_rot=nil
    S.left_rot=nil;S.right_rot=nil
    S.relative_speed=0;S.right_speed=0;S.left_speed=0
    S.right_angular_speed_deg_s=0
    S.relative_angular_speed_deg_s=0
    S.arc_angular_excursion_deg=0
    S.virtual_head_speed_cm_s=0
    S.arc_window_elapsed=0
    S.arc_window_idle=0
    S.arc_window_angle=0
    S.arc_window_peak_relative=0
    S.arc_window_peak_right=0
    S.arc_window_peak_head=0
    S.arc_window_peak_hand=0
    S.melee_trigger_mode="none"
    S.melee_armed=true;S.melee_rearm_elapsed=0
    S.attack_cycle="READY";S.attack_cycle_elapsed=0;S.thrust_attack_relative=nil;S.thrust_attack_axis=nil;S.thrust_retract_progress_cm=0
    S.melee_contact_actor="none"
    S.melee_swing_phase=false
    S.melee_contact_set={}
    S.melee_contact_age={}
    restore_melee_source()
    reset_virtual_tips()
end

local function disable_legacy()
    if not CFG.disable_legacy_v23_gestures or S.legacy_gesture_disable_attempted then return end
    S.legacy_gesture_disable_attempted=true
    if not ok_configui or configui==nil or configui.setValue==nil then return end
    pcall(function() configui.setValue("afjb_v31123_gestures_enabled",false) end)
    pcall(function() configui.setValue("afjb_v31123_gesture_reload_x",false) end)
end


local function scan_held()
    local pawn=get_pawn()
    if not valid(pawn) then
        if S.character_fp_available then
            S.transition_backoff_events=S.transition_backoff_events+1
        end
        S.character_fp_available=false
        S.pawn=nil;S.fp_arms=nil;S.held_component=nil;S.held_asset=nil;S.held_category="none";S.proxy=nil
        publish_held_authority()
        cancel_reload();reset_motion();return
    end
    S.pawn=pawn

    local list=components(pawn)
    if list==nil then return end
    local fp=nil
    for _,c in pairs(list) do
        local n=string.lower(name(c))
        if string.find(n,".fparms",1,true) then fp=c break end
    end

    if not valid(fp) then
        if S.character_fp_available then
            S.transition_backoff_events=S.transition_backoff_events+1
            log("VEHICLE/POSSESSION BACKOFF: FPArms unavailable; physical-action discovery suspended")
        end
        S.character_fp_available=false
        S.fp_arms=nil
        S.held_component=nil;S.held_asset=nil;S.held_category="none";S.proxy=nil
        publish_held_authority()
        cancel_reload();reset_motion()
        return
    end

    if not S.character_fp_available then
        S.character_fp_available=true
        S.post_fparms_quiet_remaining=CFG.post_fparms_quiet_s
        S.transition_resume_events=S.transition_resume_events+1
        S.fp_arms=fp
        log("VEHICLE/POSSESSION BACKOFF: FPArms returned; deferring companion held-item discovery "
            ..string.format("%.2fs",CFG.post_fparms_quiet_s))
        return
    end
    S.fp_arms=fp

    if S.post_fparms_quiet_remaining>0 then return end

    local found,asset,cat=nil,nil,"none"
    local authority="direct_r_gun"
    -- V38.29.7: consume the already-resolved visual-core held state first.
    -- This is what makes fallback-detected Laser Katana / Hatchet / Axe /
    -- Pitchfork profiles participate in True Melee without adding another
    -- component or UObject scan.
    local core_family=nil
    local core=_G.AbioticFactorVR_Core
    if type(core)=="table" and type(core.get_current_held_state)=="function" then
        local ok,st=pcall(core.get_current_held_state)
        if ok and type(st)=="table" and st.asset~=nil and tostring(st.category or "none")~="none" then
            found=st.component;asset=tostring(st.asset);cat=tostring(st.category or classify(st.asset));core_family=st.family;authority="visual_core"
        end
    end
    if asset==nil then
        local fpaddr=addr(fp)
        for _,c in pairs(list) do
            local parent=prop(c,"AttachParent")
            local socket=string.lower(fname(prop(c,"AttachSocketName")))
            if addr(parent)==fpaddr and socket=="r_gun" then
                local a=bridge.meshAsset(c)
                if a~=nil then found=c;asset=a;cat=classify(a);break end
            end
        end
    end

    local changed=addr(found)~=addr(S.held_component) or asset~=S.held_asset or cat~=S.held_category or core_family~=S.held_core_family
    if changed then
        restore_melee_source()
        S.held_component=found
        S.held_asset=asset
        S.held_category=found~=nil and cat or "none"
        S.held_core_family=core_family
        cancel_reload();reset_motion();S.ranged_sample_elapsed=0
        S.melee_switch_grace_remaining=CFG.melee_switch_grace_s
        S.proxy=nil
        S.melee_motion_family=
            S.held_category=="melee"
            and melee_motion_family(S.held_asset,S.held_core_family)
            or "none"
        S.melee_style=S.held_category=="melee" and melee_style(S.held_asset,S.held_core_family) or "none"

        publish_held_authority()
        log("HELD: category="..tostring(S.held_category)
            .." | asset="..tostring(S.held_asset or "none")
            .." | melee_motion_family="..tostring(S.melee_motion_family)
            .." | melee_style="..tostring(S.melee_style)
            .." | core_family="..tostring(S.held_core_family or "none")
            .." | authority="..tostring(authority)
            .." | melee_proxy_scan=false")
    else
        S.held_component=found
        S.held_asset=asset
        S.held_category=found~=nil and cat or "none"
        S.held_core_family=core_family or S.held_core_family
        SHARED.held_asset=S.held_asset
        SHARED.held_category=S.held_category
        SHARED.held_component=S.held_component
    end
end

local function arm_reload(left,zone,sep)
    S.reload_armed=true
    S.reload_arm_left=vcopy(left)
    S.reload_arm_right=vcopy(zone)
    S.reload_arm_sep=tonumber(sep) or 0
    S.reload_away_dir=vnorm(vsub(left,zone))
    S.reload_last_left=vcopy(left)
    S.reload_last_speed=0
    S.reload_elapsed=0
    haptic(Handed.Left,.018,650,.22)
    -- V38.20: manual reload never mutates the RIGHT-hand skeleton/root.
    log("PHYSICAL RELOAD 2.2: armed | separation_cm="..string.format("%.1f",sep or 0)
        .." | completion=natural_away_or_quick_pull | zone=weapon_calibrated_right_controller_basis | world_down_required=false | right_grip_required=false")
end

local function complete_reload(pull,drop,sep,away_progress,speed,mode)
    S.reload_count=S.reload_count+1;S.reload_cooldown=CFG.reload_cooldown_s
    S.reload_polls=CFG.injected_input_polls
    if mode=="quick_pull" then S.reload_quick_completions=S.reload_quick_completions+1
    else S.reload_pull_completions=S.reload_pull_completions+1 end
    cancel_reload()
    haptic(Handed.Left,.055,900,.62,1.0)
    -- V38.20: keep the calibrated RIGHT grip frozen through reload completion.
    log("PHYSICAL RELOAD 2.2: completed -> game X | count="..S.reload_count
        .." | mode="..tostring(mode)
        .." | pull_cm="..string.format("%.1f",pull or 0)
        .." | optional_down_cm="..string.format("%.1f",drop or 0)
        .." | separation_cm="..string.format("%.1f",sep or 0)
        .." | away_progress_cm="..string.format("%.1f",away_progress or 0)
        .." | left_speed_cm_s="..string.format("%.1f",speed or 0)
        .." | right_grip_untouched=true")
end

local function update_reload(delta,left,right)
    if not CFG.physical_reload_enabled or S.held_category~="ranged" or S.menu_active then cancel_reload();destroy_reload_zone_marker();return end
    if S.reload_cooldown>0 or left==nil or right==nil then return end
    local zone=reload_zone_world(right,delta)
    S.reload_zone_world=zone
    update_reload_zone_marker(zone)
    local sep=vdist(left,zone);if sep==nil then return end
    local sens=math.max(0.60,math.min(1.60,tonumber(CFG.reload_sensitivity) or 1.0))
    local arm=behavior_num("reload_arm_cm",CFG.reload_arm_distance_cm)*sens
    local pull_req=behavior_num("reload_pull_cm",CFG.reload_pull_distance_cm)/sens
    local legacy_release=behavior_num("reload_release_cm",CFG.reload_release_distance_cm)
    local sep_gain_req=behavior_num("reload_separation_gain_cm",math.max(6.0,math.min(12.0,legacy_release*0.25)))/sens
    local quick_velocity=behavior_num("reload_quick_velocity_cm_s",95.0)/sens
    if not S.reload_armed then
        if sep<=arm then arm_reload(left,zone,sep) end
        return
    end
    S.reload_elapsed=S.reload_elapsed+delta
    if S.reload_elapsed>CFG.reload_timeout_s then S.reload_timeouts=S.reload_timeouts+1;cancel_reload();return end

    local pull_vec=vsub(left,S.reload_arm_left)
    local pull=vlen(pull_vec)
    local drop=(S.reload_arm_left.Z or 0)-(left.Z or 0)
    local sep_gain=sep-(tonumber(S.reload_arm_sep) or sep)
    local away_progress=S.reload_away_dir and vdot(pull_vec,S.reload_away_dir) or sep_gain
    local speed=0
    if S.reload_last_left~=nil and delta>0.0001 then speed=(vdist(left,S.reload_last_left) or 0)/delta end
    S.reload_last_left=vcopy(left);S.reload_last_speed=speed

    -- Natural reload: LEFT hand must make meaningful progress AWAY from the
    -- weapon/right hand. Downward movement is accepted but is no longer a gate.
    local direction_ok=away_progress>=math.max(2.5,pull_req*0.32) or sep_gain>=sep_gain_req
    local pull_complete=pull>=pull_req and sep_gain>=sep_gain_req and direction_ok
    local quick_complete=speed>=quick_velocity
        and pull>=math.max(5.0,pull_req*0.55)
        and sep_gain>=math.max(4.0,sep_gain_req*0.70)
        and direction_ok

    if pull_complete then complete_reload(pull,drop,sep,away_progress,speed,"pull_away");return end
    if quick_complete then complete_reload(pull,drop,sep,away_progress,speed,"quick_pull");return end
    if pull>=pull_req and not direction_ok then S.reload_direction_rejects=S.reload_direction_rejects+1 end

    -- Only cancel when the hand returns deep into the weapon after arming.
    if S.reload_elapsed>0.20 and sep<=math.max(6.0,arm*0.55) and pull<3.0 then cancel_reload() end
end



melee_length_for_asset = function(asset)
    local l=string.lower(tostring(asset or ""))

    if string.find(l,"spear",1,true)
        or string.find(l,"sceptre",1,true)
        or string.find(l,"scepter",1,true) then
        return 118.0
    end

    if string.find(l,"katana",1,true)
        or string.find(l,"sword",1,true)
        or string.find(l,"saber",1,true)
        or string.find(l,"sabre",1,true) then
        return 88.0
    end

    if string.find(l,"oar",1,true)
        or string.find(l,"mop",1,true)
        or string.find(l,"crowbar",1,true)
        or string.find(l,"industrialclub",1,true)
        or string.find(l,"baton",1,true)
        or string.find(l,"club",1,true)
        or string.find(l,"pipe",1,true) then
        return 72.0
    end

    if string.find(l,"pickaxe",1,true)
        or string.find(l,"hammer",1,true)
        or string.find(l,"mallet",1,true)
        or string.find(l,"hatchet",1,true)
        or string.find(l,"_axe",1,true)
        or string.find(l,"/axe/",1,true) then
        return 58.0
    end

    if string.find(l,"knife",1,true) then
        return 36.0
    end

    if string.find(l,"umbrella",1,true)
        or string.find(l,"deskleg",1,true)
        or string.find(l,"wrench",1,true) then
        return 60.0
    end

    return 66.0
end






reset_virtual_tips = function()
    S.last_proxy_root=nil
    S.last_tip_a=nil
    S.last_tip_b=nil
    S.last_tip_c=nil
    S.tip_rotational_speed=0
    S.tip_true_swing_speed=0
end








local function update_melee(delta,left,right)
    -- A long frame is a discontinuity, not a faster swing. Discard this sample
    -- without rearming a strike that is already in progress.
    if delta>0.080 then
        S.last_left=nil;S.last_right=nil;S.last_relative=nil
        S.last_left_rot=nil;S.last_right_rot=nil;S.quiet_relative=nil
        S.arc_window_elapsed=0;S.arc_window_angle=0;S.arc_angular_excursion_deg=0
        S.arc_window_peak_relative=0;S.arc_window_peak_right=0
        S.arc_window_peak_head=0;S.arc_window_peak_hand=0
        S.current_excursion=0;S.swing_candidate=false
        RADIAL:reset()
        reset_virtual_tips()
        S.melee_hitch_rejects=(S.melee_hitch_rejects or 0)+1
        return
    end
    if not CFG.true_contact_melee_enabled
        or S.held_category~="melee"
        or S.menu_active then
        reset_motion()
        return
    end

    if left==nil or right==nil then
        reset_motion()
        return
    end

    if S.melee_switch_grace_remaining>0 then
        S.melee_switch_grace_remaining=math.max(0,S.melee_switch_grace_remaining-delta)
    end

    local relative=vsub(right,left)
    local family=S.melee_motion_family
    if family==nil or family=="none" then
        family=melee_motion_family(S.held_asset,S.held_core_family)
        S.melee_motion_family=family
    end
    if S.melee_style==nil or S.melee_style=="none" then S.melee_style=melee_style(S.held_asset,S.held_core_family) end
    if family=="none" then
        reset_motion()
        S.melee_trigger_mode="disabled_nonweapon_family"
        return
    end
    local sp,gate,resolved_style=style_params()
    S.melee_style=resolved_style

    local left_rot,right_rot=nil,nil
    if family=="arc" then
        -- V198: in room mode the weapon hand's own turning counts (the left hand's no longer does)
        left_rot=S.melee_room_motion and MOTION_ZERO_ROT or get_rot(Handed.Left,delta)
        right_rot=get_rot(Handed.Right,delta)
        S.left_rot=left_rot;S.right_rot=right_rot
    end

    if S.last_relative==nil or S.last_left==nil or S.last_right==nil
        or (family=="arc" and (S.last_left_rot==nil or S.last_right_rot==nil
            or left_rot==nil or right_rot==nil)) then
        S.last_relative=vcopy(relative)
        S.last_left=vcopy(left);S.last_right=vcopy(right)
        S.quiet_relative=vcopy(relative);S.current_excursion=0
        if family=="arc" then
            S.last_left_rot=rcopy(left_rot);S.last_right_rot=rcopy(right_rot)
            S.arc_angular_excursion_deg=0
        end
        return
    end

    local dt=math.max(.004,delta)
    local radial_speed=family=="arc" and RADIAL:sample(dt) or nil
    local relative_step=vsub(relative,S.last_relative)
    local rs=(vlen(relative_step) or 0)/dt
    local rrs=(vdist(right,S.last_right) or 0)/dt
    local ls=(vdist(left,S.last_left) or 0)/dt
    local relative_axis=vnorm(relative)
    local thrust_extension_speed=relative_axis and (vdot(relative_step,relative_axis)/dt) or 0.0

    -- V198: no arm moves a hand at 20 m/s: this is a tracking jump, not a swing
    -- (same handling as a long frame: the sample is dropped, nothing fires or rearms)
    if rrs>2000 or rs>2000 then
        S.last_left=nil;S.last_right=nil;S.last_relative=nil
        S.last_left_rot=nil;S.last_right_rot=nil;S.quiet_relative=nil
        S.arc_window_elapsed=0;S.arc_window_angle=0;S.arc_angular_excursion_deg=0
        S.arc_window_peak_relative=0;S.arc_window_peak_right=0
        S.arc_window_peak_head=0;S.arc_window_peak_hand=0
        S.current_excursion=0;S.swing_candidate=false
        RADIAL:reset()
        reset_virtual_tips()
        S.melee_jump_rejects=(S.melee_jump_rejects or 0)+1
        return
    end
    S.relative_speed=rs;S.right_speed=rrs;S.left_speed=ls
    S.thrust_extension_speed_cm_s=thrust_extension_speed
    S.last_relative=vcopy(relative);S.last_left=vcopy(left);S.last_right=vcopy(right)
    if S.quiet_relative==nil then S.quiet_relative=vcopy(relative) end
    S.current_excursion=vdist(relative,S.quiet_relative) or 0

    local relative_ang_speed=0
    local right_ang_speed=0
    local virtual_head_speed=0
    local relative_delta=0

    if family=="arc" then
        local rdp,rdy,rdr=rotation_delta_components(right_rot,S.last_right_rot)
        local ldp,ldy,ldr=rotation_delta_components(left_rot,S.last_left_rot)
        right_ang_speed=angular_magnitude(rdp,rdy,rdr)/dt

        local rel_dp=rdp-ldp
        local rel_dy=rdy-ldy
        local rel_dr=rdr-ldr
        relative_delta=angular_magnitude(rel_dp,rel_dy,rel_dr)
        relative_ang_speed=relative_delta/dt

        S.arc_angular_excursion_deg=(tonumber(S.arc_angular_excursion_deg) or 0)+relative_delta
        local radius=virtual_arc_radius_cm(S.held_asset)
        virtual_head_speed=math.rad(relative_ang_speed)*radius

        S.last_left_rot=rcopy(left_rot);S.last_right_rot=rcopy(right_rot)
    else
        S.last_left_rot=nil;S.last_right_rot=nil
        S.arc_angular_excursion_deg=0
        S.arc_window_elapsed=0;S.arc_window_idle=0;S.arc_window_angle=0
        S.arc_window_peak_relative=0;S.arc_window_peak_right=0
        S.arc_window_peak_head=0;S.arc_window_peak_hand=0
    end

    S.right_angular_speed_deg_s=right_ang_speed
    S.relative_angular_speed_deg_s=relative_ang_speed
    S.virtual_head_speed_cm_s=virtual_head_speed

    local turn_active=
        CFG.melee_turn_stick_block_enabled
        and math.abs(tonumber(S.right_turn_stick_x) or 0)>=CFG.melee_turn_stick_threshold

    S.locomotion_active=
        math.abs(tonumber(S.left_move_stick_x) or 0)>=CFG.melee_move_stick_threshold
        or math.abs(tonumber(S.left_move_stick_y) or 0)>=CFG.melee_move_stick_threshold

    -- Preserve V25.12 spear/thrust path exactly.
    local linear_base=
        rs>=CFG.melee_arm_relative_speed_cm_s*sp.motion*gate
        and rrs>=CFG.melee_arm_right_speed_cm_s*sp.motion*gate
        and S.current_excursion>=CFG.melee_arm_excursion_cm*sp.excursion*gate

    if family=="thrust" and linear_base then
        local required_extension=CFG.melee_thrust_extension_speed_cm_s*sp.motion*gate
        if thrust_extension_speed<required_extension then
            S.thrust_direction_rejects=S.thrust_direction_rejects+1
            linear_base=false
        end
    end

    local linear_moving=linear_base
    if S.locomotion_active then
        linear_moving=linear_base
            and S.current_excursion>=CFG.melee_move_min_excursion_cm*sp.excursion*gate
            and rrs>=math.max(CFG.melee_arm_right_speed_cm_s,ls*CFG.melee_move_right_over_left_ratio)
    end

    local linear_candidate=family=="thrust"
        and (not turn_active)
        and S.melee_switch_grace_remaining<=0
        and linear_moving

    -- V25.14: integrate a short physical hammer/club arc. The old direct gate
    -- remains, but we also accept a coherent 130ms burst whose peak velocity,
    -- accumulated angle and virtual head speed happened on neighboring frames.
    if family=="arc" then
        local window_motion=relative_ang_speed>=CFG.melee_arc_window_min_motion_deg_s*sp.angular*gate
            or virtual_head_speed>=120.0

        if turn_active or S.melee_switch_grace_remaining>0 then
            S.arc_window_elapsed=0;S.arc_window_idle=0;S.arc_window_angle=0
            S.arc_window_peak_relative=0;S.arc_window_peak_right=0
            S.arc_window_peak_head=0;S.arc_window_peak_hand=0
        elseif window_motion then
            if S.arc_window_elapsed<=0 or S.arc_window_elapsed>CFG.melee_arc_window_s then
                S.arc_window_elapsed=0;S.arc_window_idle=0;S.arc_window_angle=0
                S.arc_window_peak_relative=0;S.arc_window_peak_right=0
                S.arc_window_peak_head=0;S.arc_window_peak_hand=0
            end
            S.arc_window_elapsed=S.arc_window_elapsed+dt
            S.arc_window_idle=0
            S.arc_window_angle=S.arc_window_angle+relative_delta
            S.arc_window_peak_relative=math.max(S.arc_window_peak_relative,relative_ang_speed)
            S.arc_window_peak_right=math.max(S.arc_window_peak_right,right_ang_speed)
            S.arc_window_peak_head=math.max(S.arc_window_peak_head,virtual_head_speed)
            S.arc_window_peak_hand=math.max(S.arc_window_peak_hand,rrs)
        elseif S.arc_window_elapsed>0 then
            S.arc_window_idle=S.arc_window_idle+dt
            if S.arc_window_idle>=CFG.melee_arc_window_idle_reset_s then
                S.arc_window_elapsed=0;S.arc_window_idle=0;S.arc_window_angle=0
                S.arc_window_peak_relative=0;S.arc_window_peak_right=0
                S.arc_window_peak_head=0;S.arc_window_peak_hand=0
            end
        end
    end

    local arc_direct=false
    local arc_window=false
    if family=="arc" then
        arc_direct=
            relative_ang_speed>=CFG.melee_arc_relative_angular_speed_deg_s*sp.angular*gate
            and right_ang_speed>=CFG.melee_arc_right_angular_speed_deg_s*sp.angular*gate
            and S.arc_angular_excursion_deg>=CFG.melee_arc_excursion_deg*sp.excursion*gate
            and virtual_head_speed>=CFG.melee_arc_head_speed_cm_s*sp.motion*gate
            -- V38.29.14: no angular/virtual-tip-only bypass. The controller
            -- itself must translate fast enough to represent a real arm swing.
            and rrs>=CFG.melee_arc_min_hand_speed_cm_s*sp.motion*gate

        arc_window=
            S.arc_window_elapsed>0
            and S.arc_window_elapsed<=CFG.melee_arc_window_s
            and S.arc_window_angle>=CFG.melee_arc_window_min_angle_deg*sp.excursion*gate
            and S.arc_window_peak_relative>=CFG.melee_arc_window_peak_relative_deg_s*sp.angular*gate
            and S.arc_window_peak_right>=CFG.melee_arc_window_peak_right_deg_s*sp.angular*gate
            and S.arc_window_peak_head>=CFG.melee_arc_window_peak_head_cm_s*sp.motion*gate
            and S.arc_window_peak_hand>=CFG.melee_arc_window_min_hand_cm_s*sp.motion*gate
    end

    local arc_base=arc_direct or arc_window
    local arc_moving=arc_base
    local physical_hand_peak=math.max(rrs,tonumber(S.arc_window_peak_hand) or 0.0)
    if S.locomotion_active and arc_base then
        -- Locomotion can make both controllers move quickly together. Require
        -- unmistakable RIGHT-hand translation; angular/tip speed cannot pass
        -- this gate by itself.
        arc_moving=physical_hand_peak>=70.0*sp.motion*gate
            and S.current_excursion>=5.0*sp.excursion*gate
    end

    local inertia_scale=math.max(0.65,math.min(1.80,behavior_num("melee_inertia_scale",1.0)))
    local min_hand=(tonumber(sp.min_hand) or 0)*inertia_scale*gate
    local min_current_hand=(tonumber(sp.min_current_hand) or 0)*inertia_scale*gate
    local min_excursion=(tonumber(sp.min_excursion) or 0)*inertia_scale*gate
    -- V38.29.15: a stale/high 130ms peak cannot authenticate a later wrist
    -- flick by itself. Require meaningful live RIGHT-controller translation.
    local inertia_ok=family~="arc" or (physical_hand_peak>=min_hand
        and rrs>=min_current_hand
        and S.current_excursion>=min_excursion)

    local arc_candidate=family=="arc"
        and (not turn_active)
        and S.melee_switch_grace_remaining<=0
        and arc_moving
        and inertia_ok
        and RADIAL:allows_strike(radial_speed,(tonumber(sp.min_excursion) or 10)*0.9)

    if family=="arc" and arc_moving and not inertia_ok then
        S.native_arc_inertia_rejects=S.native_arc_inertia_rejects+1
    end
    if family=="arc" and radial_speed~=nil and radial_speed< -30.0 then
        -- Pulling the weapon back is preparation, not an attack. Clear peaks
        -- accumulated during that inward motion so they cannot fire on the
        -- following quiet frame.
        S.arc_window_elapsed=0;S.arc_window_angle=0;S.arc_window_idle=0
        S.arc_window_peak_relative=0;S.arc_window_peak_right=0
        S.arc_window_peak_head=0;S.arc_window_peak_hand=0
    end

    S.arm_candidate=linear_candidate
    S.rotational_candidate=arc_candidate
    S.swing_candidate=linear_candidate or arc_candidate

    if linear_candidate then
        S.arm_swing_candidates=S.arm_swing_candidates+1
        S.native_arc_linear_candidates=S.native_arc_linear_candidates+1
    end
    if arc_candidate then
        S.rotational_swing_candidates=S.rotational_swing_candidates+1
        S.native_arc_rotational_candidates=S.native_arc_rotational_candidates+1
        if arc_window and not arc_direct then
            S.native_arc_window_candidates=S.native_arc_window_candidates+1
        end
    end

    local any_base=(family=="thrust" and linear_base) or (family=="arc" and arc_base)
    if any_base and turn_active then S.native_arc_turn_rejects=S.native_arc_turn_rejects+1 end
    if any_base and S.melee_switch_grace_remaining>0 then
        S.native_arc_switch_rejects=S.native_arc_switch_rejects+1
    end
    if any_base and S.locomotion_active and not (linear_moving or arc_moving) then
        S.native_arc_running_rejects=S.native_arc_running_rejects+1
    end

    if not S.melee_armed then
        local calm=false
        local rearm_hold=CFG.melee_rearm_hold_s
        S.thrust_rearm_elapsed=(tonumber(S.thrust_rearm_elapsed) or 0)+delta
        if family=="arc" then
            calm=rs<=CFG.melee_arc_rearm_linear_speed_cm_s
                and rrs<=CFG.melee_arc_rearm_right_speed_cm_s
                and relative_ang_speed<=CFG.melee_arc_rearm_angular_relaxed_deg_s
            rearm_hold=CFG.melee_arc_rearm_hold_s
        else
            calm=rs<=CFG.melee_rearm_speed_cm_s
                and rrs<=math.max(CFG.melee_rearm_speed_cm_s*1.5,80.0)
        end

        local thrust_retracted=false
        local thrust_progress=0.0
        if family=="thrust" and S.thrust_attack_relative~=nil and S.thrust_attack_axis~=nil then
            -- Measure pullback in the strike axis itself. This is stable even
            -- if the LEFT hand/body also moves and prevents sideways wobble
            -- from accidentally rearming another spear attack.
            local recovery_delta=vsub(relative,S.thrust_attack_relative)
            thrust_progress=-vdot(recovery_delta,S.thrust_attack_axis)
            if math.abs(thrust_progress)<CFG.melee_thrust_retract_deadzone_cm then thrust_progress=0 end
            S.thrust_retract_progress_cm=thrust_progress
            thrust_retracted=thrust_progress>=CFG.melee_thrust_retract_rearm_cm
        end
        local thrust_fallback=family=="thrust"
            and S.thrust_rearm_elapsed>=CFG.melee_thrust_rearm_fallback_s
            and calm

        if family=="thrust" and S.melee_cooldown<=0 and (thrust_retracted or thrust_fallback) then
            S.melee_armed=true;S.melee_rearm_elapsed=0;S.thrust_rearm_elapsed=0
            S.quiet_relative=vcopy(relative);S.current_excursion=0
            S.thrust_attack_separation_cm=0;S.thrust_attack_relative=nil;S.thrust_attack_axis=nil
            S.attack_cycle="READY";S.attack_cycle_elapsed=0;S.attack_cycle_recoveries=S.attack_cycle_recoveries+1
            S.native_arc_rearms=S.native_arc_rearms+1
            if thrust_retracted then S.thrust_retract_rearms=S.thrust_retract_rearms+1 end
            return
        end

        if calm then
            S.melee_rearm_elapsed=S.melee_rearm_elapsed+delta
            if family~="thrust" and S.melee_rearm_elapsed>=rearm_hold and S.melee_cooldown<=0 then
                S.melee_armed=true;S.melee_rearm_elapsed=0;S.thrust_rearm_elapsed=0
                S.quiet_relative=vcopy(relative);S.current_excursion=0
                S.arc_angular_excursion_deg=0
                S.arc_window_elapsed=0;S.arc_window_idle=0;S.arc_window_angle=0
                S.arc_window_peak_relative=0;S.arc_window_peak_right=0
                S.arc_window_peak_head=0;S.arc_window_peak_hand=0
                S.native_arc_rearms=S.native_arc_rearms+1
                S.attack_cycle="READY";S.attack_cycle_elapsed=0;S.attack_cycle_recoveries=S.attack_cycle_recoveries+1
            end
        else
            S.melee_rearm_elapsed=0
        end
        return
    end

    if not S.swing_candidate then
        local angular_quiet=family~="arc"
            or relative_ang_speed<=CFG.melee_arc_rearm_angular_speed_deg_s
        if rs<=CFG.melee_rearm_speed_cm_s and rrs<=80.0 and angular_quiet then
            S.quiet_relative=vcopy(relative);S.current_excursion=0
            S.arc_angular_excursion_deg=0
        end
        return
    end

    local trigger_mode="linear"
    if arc_candidate and not linear_candidate then
        trigger_mode=(arc_window and not arc_direct) and "arc_window" or "arc_rotation"
    elseif arc_candidate and linear_candidate then
        trigger_mode=(arc_window and not arc_direct) and "arc_window_plus_linear" or "arc_plus_linear"
    elseif family=="thrust" then
        trigger_mode="thrust_linear"
    end
    S.melee_trigger_mode=trigger_mode

    S.melee_count=S.melee_count+1
    S.native_arc_triggers=S.native_arc_triggers+1
    S.melee_cooldown=CFG.melee_cooldown_s*(sp.cooldown or 1.0)
    S.attack_polls=CFG.injected_input_polls
    S.attack_release_polls=0
    -- V323: with direct hits a swing presses nothing (a held charged attack is still let go)
    local v323_direct=direct_melee() and not S.windup_hold
    if v323_direct then S.attack_polls=0;S.v323_swings=(S.v323_swings or 0)+1 end
    if S.windup_hold then
        -- V294: the button has been held since the weapon was raised: the swing lets it go
        local held_s=os.clock()-(S.windup_at or os.clock())
        S.windup_hold=false
        S.attack_polls=0
        S.attack_release_polls=CFG.synthetic_attack_release_polls
        S.windup_strikes=(S.windup_strikes or 0)+1
        haptic(Handed.Left,.045,200,.6,sp.haptic or 1.0)
        log(string.format("MELEE WIND-UP | swing: charged attack let go after %.2f s | times=%d",held_s,S.windup_strikes))
    end
    S.melee_armed=false;S.melee_rearm_elapsed=0
    if not v323_direct then pcall(function() AIM:start(nil) end) end
    S.thrust_rearm_elapsed=0
    S.attack_cycle="STRIKE";S.attack_cycle_elapsed=0;S.attack_cycle_strikes=S.attack_cycle_strikes+1
    -- The tracked weapon already follows the real swing. Only a genuine
    -- manual RIGHT-trigger press requests the authored animation layer.
    if family=="thrust" then
        S.thrust_attack_separation_cm=vlen(relative) or 0
        S.thrust_attack_relative=vcopy(relative)
        S.thrust_attack_axis=vnorm(relative)
        S.thrust_retract_progress_cm=0
    else
        S.thrust_attack_separation_cm=0;S.thrust_attack_relative=nil;S.thrust_attack_axis=nil;S.thrust_retract_progress_cm=0
    end

    if v323_direct then -- nothing was started: no buzz, no line in the log
        S.arc_window_elapsed=0;S.arc_window_idle=0;S.arc_window_angle=0
        S.arc_window_peak_relative=0;S.arc_window_peak_right=0
        S.arc_window_peak_head=0;S.arc_window_peak_hand=0
        return
    end
    haptic(Handed.Right,.030,260,.35,sp.haptic or 1.0)

    log("NATIVE ARC PHYSICAL SWING"
        .." | count="..S.native_arc_triggers
        .." | family="..tostring(family)
        .." | style="..tostring(S.melee_style)
        .." | motion_gate_scale="..string.format("%.2f",gate)
        .." | inertia_scale="..string.format("%.2f",math.max(0.65,math.min(1.80,behavior_num("melee_inertia_scale",1.0))))
        .." | trigger_mode="..trigger_mode
        .." | judged_in="..(S.melee_room_motion and "room" or "world")
        .." | right_radial_cm_s="..string.format("%.1f",radial_speed or 0)
        .." | raw_grip_travel_cm="..string.format("%.1f",RADIAL.travel_cm or 0)
        .." | relative_speed_cm_s="..string.format("%.1f",rs)
        .." | right_speed_cm_s="..string.format("%.1f",rrs)
        .." | physical_hand_peak_cm_s="..string.format("%.1f",physical_hand_peak or rrs)
        .." | left_speed_cm_s="..string.format("%.1f",ls)
        .." | excursion_cm="..string.format("%.1f",S.current_excursion)
        .." | relative_angular_deg_s="..string.format("%.1f",relative_ang_speed)
        .." | right_angular_deg_s="..string.format("%.1f",right_ang_speed)
        .." | angular_excursion_deg="..string.format("%.1f",S.arc_angular_excursion_deg or 0)
        .." | arc_window_angle_deg="..string.format("%.1f",S.arc_window_angle or 0)
        .." | arc_window_peak_deg_s="..string.format("%.1f",S.arc_window_peak_relative or 0)
        .." | virtual_head_speed_cm_s="..string.format("%.1f",virtual_head_speed)
        .." | locomotion_active="..tostring(S.locomotion_active)
        .." | native_damage_authority=true"
        .." | custom_collision_queries=0"
        .." | custom_damage_calls=0")

    S.arc_window_elapsed=0;S.arc_window_idle=0;S.arc_window_angle=0
    S.arc_window_peak_relative=0;S.arc_window_peak_right=0
    S.arc_window_peak_head=0;S.arc_window_peak_hand=0
end

local function update_attack_cycle_watchdog(delta)
    if S.attack_cycle=="READY" then S.attack_cycle_elapsed=0;return end
    S.attack_cycle_elapsed=(tonumber(S.attack_cycle_elapsed) or 0)+(tonumber(delta) or 0)

    -- If XInput stops polling during an attack transition, never leave physical
    -- melee permanently latched. This does not create another attack; it only
    -- returns the local gesture state to recovery/ready.
    if S.attack_cycle=="STRIKE" and S.attack_cycle_elapsed>=CFG.melee_cycle_release_watchdog_s then
        S.attack_polls=0;S.attack_release_polls=0
        S.attack_cycle="RECOVERY";S.attack_cycle_elapsed=0
        S.attack_cycle_watchdog_resets=S.attack_cycle_watchdog_resets+1
        return
    end
    if S.attack_cycle=="GAME_RELEASE" and S.attack_cycle_elapsed>=CFG.melee_cycle_release_watchdog_s then
        S.attack_release_polls=0
        S.attack_cycle="RECOVERY";S.attack_cycle_elapsed=0
        S.attack_cycle_watchdog_releases=S.attack_cycle_watchdog_releases+1
        return
    end
    if S.attack_cycle=="RECOVERY" and S.held_category=="melee"
        and not S.melee_armed and S.melee_cooldown<=0
        and S.attack_cycle_elapsed>=CFG.melee_cycle_recovery_watchdog_s then
        S.melee_armed=true;S.melee_rearm_elapsed=0;S.thrust_rearm_elapsed=0
        S.thrust_attack_separation_cm=0;S.thrust_attack_relative=nil;S.thrust_attack_axis=nil
        S.thrust_retract_progress_cm=0;S.quiet_relative=S.last_relative and vcopy(S.last_relative) or S.quiet_relative
        S.current_excursion=0;S.attack_cycle="READY";S.attack_cycle_elapsed=0
        S.attack_cycle_recoveries=S.attack_cycle_recoveries+1
        S.attack_cycle_watchdog_rearms=S.attack_cycle_watchdog_rearms+1
    end
end

callbacks.on_post_engine_tick(function()
    pcall(function() AIM:frame() end)
    pcall(STRIKE.frame,STRIKE) -- V336: a strike the companion found in this frame's tick is sent now
end)
-- V340: eat, drink and heal by gesture (libs/abiotic_consume.lua). The hand with the item at
-- your mouth (healing items: or at your other hand) presses the game's use button for you.
-- Looked at 30 times a second, and only while something that can be eaten or used to heal
-- is in the hand. Off: SHARED.afvr_consume=false.
local CONSUME=nil
local CONSUME_LIB=nil
pcall(function()
    CONSUME_LIB=require("libs/abiotic_consume")
    CONSUME=CONSUME_LIB.new({now=os.clock,log=function(m) log(m) end,buzz=function() haptic(Handed.Right,.030,200,.5,1.0) end})
end)
local CONSUME_S={asset=nil,kind=nil,acc=0,errs=0}
local function consume_tick(delta)
    if not CONSUME or SHARED.afvr_consume==false then return end
    local c=CONSUME_S
    local kind=nil
    if not S.menu_active and S.held_asset~=nil and S.held_category~="ranged" and S.held_category~="melee" and S.held_category~="none"
        and SHARED.afvr_in_vehicle~=true then
        if c.asset~=S.held_asset then
            c.asset=S.held_asset;c.kind=CONSUME_LIB.kind(S.held_asset)
            if c.kind and (c.told or 0)<6 then
                c.told=(c.told or 0)+1
                log("USE BY GESTURE | "..tostring(S.held_asset):match("([^%./]+)$").." | "..(c.kind=="heal" and "healing: bring it to your mouth or your other hand" or "food or drink: bring it to your mouth"))
            end
        end
        kind=c.kind
    else c.asset=nil;c.kind=nil end
    if not kind then CONSUME:idle();return end
    c.acc=c.acc+(tonumber(delta) or 0)
    if c.acc<1/30 then return end
    c.acc=0
    local vr=uevr.params.vr
    c.hp=c.hp or UEVR_Vector3f.new();c.hq=c.hq or UEVR_Quaternionf.new()
    c.rp=c.rp or UEVR_Vector3f.new();c.lp=c.lp or UEVR_Vector3f.new();c.q2=c.q2 or UEVR_Quaternionf.new()
    vr.get_pose(vr.get_hmd_index(),c.hp,c.hq)
    vr.get_pose(vr.get_right_controller_index(),c.rp,c.q2)
    vr.get_pose(vr.get_left_controller_index(),c.lp,c.q2)
    local head={x=c.hp.x,y=c.hp.y,z=c.hp.z}
    local hand={x=c.rp.x,y=c.rp.y,z=c.rp.z}
    local other={x=c.lp.x,y=c.lp.y,z=c.lp.z}
    -- no tracking: nothing
    if (head.x==0 and head.y==0 and head.z==0) or (hand.x==0 and hand.y==0 and hand.z==0) then CONSUME:idle();return end
    if other.x==0 and other.y==0 and other.z==0 then other=nil end
    CONSUME:frame(kind,hand,CONSUME_LIB.mouth(head,{w=c.hq.w,x=c.hq.x,y=c.hq.y,z=c.hq.z}),other)
end

callbacks.on_pre_engine_tick(function(_engine,delta)
    -- V117: a touch found by the melee-wall code steers the swing too
    pcall(function()
        -- V305: the solid world's own touch point (where the weapon's end or middle met
        -- something), handled exactly like the older touch below
        local solid=SHARED.afvr_solid_touch
        if solid and solid.at~=S.v305_solid_seen then
            S.v305_solid_seen=solid.at;AIM:note_impact(solid,"surface")
            if (tonumber(solid.speed) or 0)>=(CFG.melee_touch_hit_speed_cm_s or 140) then S.v206_touch_wait={t=solid,at=os.clock()} end
        end
        local t=SHARED.afvr_melee_touch
        if t and t.at~=S.v117_touch_seen then
            S.v117_touch_seen=t.at;AIM:note_impact(t,"surface")
            -- V120: a fast touch is a hit (the touch buzz used to come without one)
            -- V206: from 140 cm/s (was 250: a third of the touches on a wall were
            -- too slow or came during the pause after the last hit and were lost).
            -- A touch that comes during that pause now waits for it (0.45 s at most).
            if (tonumber(t.speed) or 0)>=(CFG.melee_touch_hit_speed_cm_s or 140) then S.v206_touch_wait={t=t,at=os.clock()} end
        end
        local waiting=S.v206_touch_wait
        if waiting and (os.clock()-waiting.at>0.45 or S.held_category~="melee") then
            if S.held_category=="melee" then S.touch_lost=(S.touch_lost or 0)+1 end
            S.v206_touch_wait=nil;waiting=nil
        end
        -- V323: with direct hits a touch presses nothing: the companion hits the exact point itself
        if waiting and direct_melee() then S.v206_touch_wait=nil;waiting=nil end
        if waiting then
            local t=waiting.t
            if S.held_category=="melee" and not S.menu_active
                and S.melee_cooldown<=0 and S.attack_polls<=0 and S.melee_switch_grace_remaining<=0
                and not tostring(S.held_asset or ""):lower():find("shield",1,true) then
                S.v206_touch_wait=nil
                if os.clock()-waiting.at>0.02 then S.touch_waited=(S.touch_waited or 0)+1 end
                local sp=style_params()
                S.melee_count=S.melee_count+1;S.touch_hits=(S.touch_hits or 0)+1
                S.melee_cooldown=CFG.melee_cooldown_s*(sp.cooldown or 1.0)
                S.attack_polls=CFG.injected_input_polls;S.attack_release_polls=0
                S.melee_armed=false;S.melee_rearm_elapsed=0
                S.attack_cycle="STRIKE";S.attack_cycle_elapsed=0
                AIM:start("surface")
                if S.touch_hits<=25 then
                    log(string.format("TOUCH HIT | count=%d | tip_speed_cm_s=%.0f | waited_ms=%.0f | the touch started the game's attack, aimed at the touch point",S.touch_hits,tonumber(t.speed) or 0,(os.clock()-waiting.at)*1000))
                end
            end
        end
    end)
    pcall(function() AIM:frame() end)
    pcall(publish_muzzle)
    pcall(publish_throw)
    pcall(publish_blade)
    pcall(publish_fists)
    pcall(publish_clink)
    pcall(feedback_frame)
    pcall(menu_feedback_tick)
    -- V137: the melee aim marker exists as soon as a melee weapon is held, so the
    -- UE4SS companion finds it on its first search (failed searches were hitches)
    if S.held_category=="melee" and not S.v137_aim_marker then
        S.v137_aim_marker=true
        pcall(function() BRIDGE:ensure() end)
    end
    if S.held_category~="melee" then S.v137_aim_marker=nil end
    delta=tonumber(delta) or 0
    if type(SHARED.flushBehaviorSave)=="function" then pcall(SHARED.flushBehaviorSave,delta,false) end
    flush_runtime_settings(delta,false)
    if delta<=0 then return end
    S.menu_active=menu_active()
    pcall(menu_feedback)

    if not S.legacy_gesture_disable_attempted then
        S.legacy_gesture_disable_elapsed=S.legacy_gesture_disable_elapsed+delta
        if S.legacy_gesture_disable_elapsed>=1.50 then disable_legacy() end
    end

    S.reload_cooldown=math.max(0,S.reload_cooldown-delta)
    S.melee_cooldown=math.max(0,S.melee_cooldown-delta)
    S.post_fparms_quiet_remaining=math.max(0,S.post_fparms_quiet_remaining-delta)
    update_attack_cycle_watchdog(delta)
    do -- V340
        local ok,err=pcall(consume_tick,delta)
        if not ok and CONSUME_S.errs<3 then CONSUME_S.errs=CONSUME_S.errs+1;log("USE BY GESTURE | a frame failed: "..tostring(err)) end
    end

    S.scan_elapsed=S.scan_elapsed+delta
    local scan_interval=S.character_fp_available and CFG.held_scan_interval_s or CFG.no_fparms_scan_interval_s
    if S.scan_elapsed>=scan_interval then S.scan_elapsed=0;scan_held() end

    local action_tracking_needed=not S.menu_active and (S.held_category=="ranged" or S.held_category=="melee")
    local tracking_sampled=false
    local left,right=nil,nil

    if not S.menu_active and S.held_category=="melee" then
        -- V198: the swing is judged in the room (head and right hand from the
        -- headset's own tracking). The game-world controller places are the
        -- fallback when those cannot be read. Off: SHARED.afvr_melee_room=false
        local head_room,hand_room=nil,nil
        if MOTION and SHARED.afvr_melee_room~=false then head_room,hand_room=MOTION:sample() end
        local room=head_room~=nil and hand_room~=nil
        -- V294: two-handed WIND-UP. With the weapon in both hands, raising your weapon hand to
        -- head height holds the game's attack button (the game charges its power attack);
        -- the swing lets it go, so the charged blow lands with the swing. Lowered again
        -- without a swing: let go (the game then makes its ordinary attack).
        -- Room: Y is up (cm). Off: SHARED.afvr_windup=false.
        do
            local two=room and SHARED.afvr_two_hand_melee==true and SHARED.afvr_windup~=false
            local raised=two and hand_room.Y>=head_room.Y-CFG.windup_below_head_cm
            local t_now=os.clock()
            if raised and not S.windup_hold and S.attack_polls<=0 and S.attack_release_polls<=0 and (S.melee_cooldown or 0)<=0 then
                S.windup_hold=true;S.windup_at=t_now;S.windup_low_at=nil
                S.windups=(S.windups or 0)+1
                haptic(Handed.Right,.020,120,.25,1.0)
                if S.windups<=6 then log("MELEE WIND-UP | weapon raised in both hands: attack held (charging) | times="..S.windups) end
            elseif S.windup_hold then
                if raised then S.windup_low_at=nil
                else
                    S.windup_low_at=S.windup_low_at or t_now
                    if not two or t_now-S.windup_low_at>=CFG.windup_drop_s then
                        S.windup_hold=false
                        S.attack_release_polls=CFG.synthetic_attack_release_polls
                        S.windup_dropped=(S.windup_dropped or 0)+1
                        if S.windup_dropped<=6 then log("MELEE WIND-UP | lowered without a swing: attack let go | times="..S.windup_dropped) end
                    end
                end
            end
        end
        if room~=(S.melee_room_motion==true) then
            -- the two sources do not share a space: start the motion history again
            S.last_left=nil;S.last_right=nil;S.last_relative=nil;S.quiet_relative=nil
            S.last_left_rot=nil;S.last_right_rot=nil
            S.melee_room_motion=room
            S.melee_room_switches=(S.melee_room_switches or 0)+1
            if S.melee_room_switches<=6 then
                log("MELEE MOTION | judged from="..(room and "the room (right hand against the head)" or "the game world (right hand against the left hand)").." | switches="..S.melee_room_switches)
            end
        end
        if room then
            tracking_sampled=true
            S.left_pos=nil;S.right_pos=nil
            update_melee(delta,head_room,hand_room)
        else
            left=get_pos(Handed.Left,delta);right=get_pos(Handed.Right,delta)
            tracking_sampled=left~=nil and right~=nil
            S.left_pos=left;S.right_pos=right
            update_melee(delta,left,right)
        end
        cancel_reload();S.ranged_sample_elapsed=0

    elseif not S.menu_active and S.held_category=="ranged" then
        update_melee(delta,nil,nil)
        if S.reload_cooldown>0 then
            S.reload_cooldown_tracking_skips=S.reload_cooldown_tracking_skips+1
            S.ranged_sample_elapsed=0
        else
            S.ranged_sample_elapsed=S.ranged_sample_elapsed+delta
            if S.ranged_sample_elapsed>=CFG.ranged_reload_sample_interval_s then
                local dt=S.ranged_sample_elapsed;S.ranged_sample_elapsed=0
                left=get_pos(Handed.Left,dt);right=get_pos(Handed.Right,dt)
                tracking_sampled=left~=nil and right~=nil
                if tracking_sampled then S.ranged_sample_frames=S.ranged_sample_frames+1 end
                S.left_pos=left;S.right_pos=right
                update_reload(dt,left,right)
            else
                S.ranged_sample_skips=S.ranged_sample_skips+1
            end
        end
    else
        S.inactive_tracking_frames=S.inactive_tracking_frames+1
        S.ranged_sample_elapsed=0;S.left_pos=nil;S.right_pos=nil
        cancel_reload();update_melee(delta,nil,nil)
    end

    S.heartbeat_elapsed=S.heartbeat_elapsed+delta
    if S.heartbeat_elapsed>=30 then
        S.heartbeat_elapsed=0
        local st=bridge.stats()
        log("HEARTBEAT"
            .." | held="..S.held_category
            .." | menu="..tostring(S.menu_active)
            .." | tracking_needed="..tostring(action_tracking_needed)
            .." | tracking_sampled_this_frame="..tostring(tracking_sampled)
            .." | proxy="..tostring(valid(S.proxy))
            .." | overlap_supported="..tostring(S.proxy_overlap_supported)
            .." | overlap_enabled="..tostring(S.proxy_overlap_enabled)
            .." | overlap_checks="..S.melee_overlap_checks
            .." | component_overlap_checks="..S.melee_component_overlap_checks
            .." | contacts="..S.melee_contacts
            .." | component_contacts="..S.melee_component_contacts
            .." | new_contact_hits="..S.melee_new_contact_hits
            .." | preexisting_rejects="..S.melee_preexisting_rejects
            .." | melee_hitch_rejects="..tostring(S.melee_hitch_rejects or 0)
            .." | swing_phase="..tostring(S.melee_swing_phase)
            .." | tip_length_cm="..string.format("%.1f",S.tip_length_cm or 0)
            .." | tip_rot_speed="..string.format("%.1f",S.tip_rotational_speed or 0)
            .." | tip_true_speed="..string.format("%.1f",S.tip_true_swing_speed or 0)
            .." | tip_sweep_attempts="..S.tip_sweep_attempts
            .." | tip_sweep_hits="..S.tip_sweep_hits
            .." | tip_sweep_failures="..S.tip_sweep_failures
            .." | "..AIM:report_line()
            .." | "..BRIDGE:report_line()
            .." | muzzle "..MUZZLE:report_line()
            .." | right_turn_stick_x="..tostring(S.right_turn_stick_x or 0)
            .." | turn_blocked_contacts="..S.turn_blocked_contacts
            .." | locomotion_active="..tostring(S.locomotion_active)
            .." | melee_motion_family="..tostring(S.melee_motion_family)
            .." | trigger_mode="..tostring(S.melee_trigger_mode)
            .." | arm_candidates="..S.arm_swing_candidates
            .." | rotational_candidates="..S.rotational_swing_candidates
            .." | relative_angular_deg_s="..string.format("%.1f",S.relative_angular_speed_deg_s or 0)
            .." | right_angular_deg_s="..string.format("%.1f",S.right_angular_speed_deg_s or 0)
            .." | arc_excursion_deg="..string.format("%.1f",S.arc_angular_excursion_deg or 0)
            .." | virtual_head_speed_cm_s="..string.format("%.1f",S.virtual_head_speed_cm_s or 0)
            .." | native_arc_linear_candidates="..S.native_arc_linear_candidates
            .." | native_arc_rotational_candidates="..S.native_arc_rotational_candidates
            .." | native_arc_window_candidates="..S.native_arc_window_candidates
            .." | arc_window_angle="..string.format("%.1f",S.arc_window_angle or 0)
            .." | arc_window_peak="..string.format("%.1f",S.arc_window_peak_relative or 0)
            .." | vehicle_backoff_events="..S.transition_backoff_events
            .." | vehicle_resume_events="..S.transition_resume_events
            .." | native_arc_triggers="..S.native_arc_triggers
            .." | native_arc_running_rejects="..S.native_arc_running_rejects
            .." | melee_judged_in="..(S.melee_room_motion and "room" or "world")
            .." | melee_jump_rejects="..tostring(S.melee_jump_rejects or 0)
            .." | room_pose_errors="..tostring(MOTION and (MOTION.errors+MOTION.untracked) or "n/a")
            .." | arc_backstroke_rejects="..RADIAL.backstroke_rejects
            .." | arc_grip_travel_rejects="..RADIAL.travel_rejects
            .." | arc_raw_grip_travel_cm="..string.format("%.1f",RADIAL.travel_cm or 0)
            .." | arc_radial_speed_cm_s="..string.format("%.1f",RADIAL.speed or 0)
            .." | arc_radial_samples_errors="..RADIAL.errors
            .." | native_arc_inertia_rejects="..S.native_arc_inertia_rejects
            .." | native_arc_turn_rejects="..S.native_arc_turn_rejects
            .." | native_arc_switch_rejects="..S.native_arc_switch_rejects
            .." | native_arc_rearms="..S.native_arc_rearms
            .." | synthetic_attack_releases="..S.synthetic_attack_releases
            .." | attack_cycle="..tostring(S.attack_cycle)
            .." | attack_cycle_strikes="..S.attack_cycle_strikes
            .." | attack_cycle_releases="..S.attack_cycle_releases
            .." | attack_cycle_recoveries="..S.attack_cycle_recoveries
            .." | attack_cycle_elapsed="..string.format("%.2f",S.attack_cycle_elapsed or 0)
            .." | attack_watchdog_releases="..S.attack_cycle_watchdog_releases
            .." | attack_watchdog_rearms="..S.attack_cycle_watchdog_rearms
            .." | attack_watchdog_resets="..S.attack_cycle_watchdog_resets
            .." | thrust_direction_rejects="..S.thrust_direction_rejects
            .." | thrust_retract_rearms="..S.thrust_retract_rearms
            .." | thrust_retract_progress_cm="..string.format("%.1f",S.thrust_retract_progress_cm or 0)
            .." | thrust_extension_cm_s="..string.format("%.1f",S.thrust_extension_speed_cm_s or 0)
            .." | CUSTOM_TIP_TRACES=0"
            .." | CUSTOM_OVERLAP_QUERIES=0"
            .." | MELEE_PROXY_SCANS=0"
            .." | overlap_empty_fast="..S.melee_overlap_empty_fast
            .." | swings="..S.melee_count
            .." | reloads="..S.reload_count
            .." | reload_timeouts="..S.reload_timeouts
            .." | reload_direction_rejects="..S.reload_direction_rejects
            .." | reload_quick="..S.reload_quick_completions
            .." | reload_pull="..S.reload_pull_completions
            .." | reload_zone_preview="..tostring(CFG.reload_zone_preview)
            .." | reload_zone_marker_creates="..S.reload_zone_marker_creates
            .." | reload_zone_marker_failures="..S.reload_zone_marker_failures
            .." | reload_zone_preview_updates="..S.reload_zone_preview_updates
            .." | context_hud_mode="..tostring(CFG.context_hud_enabled and CFG.context_hud_mode or 1)
            .." | context_hud_updates="..S.context_hud_updates
            .." | context_ammo_updates="..S.context_ammo_updates
            .." | controller_samples="..S.controller_position_samples
            .." | proxy_scans="..st.scans
            .." | proxy_hits="..st.hits
            .." | proxy_misses="..st.misses
            .." | manual_trigger_animation_requests="..tostring(S.manual_trigger_animation_requests or 0)
            .." | custom_damage_calls=0")
    end
end)

callbacks.on_xinput_get_state(function(_retval,_user,state)
    if state==nil or state.Gamepad==nil then return end

    -- V38.28.2: observe the RAW user RIGHT-trigger edge before any synthetic
    -- physical-melee injection below. This keeps manual-trigger animation and
    -- physical-swing attack state in one input owner. The real trigger is never
    -- consumed or rewritten by this observer.
    local raw_user_right_trigger=(tonumber(state.Gamepad.bRightTrigger) or 0)>=128
    if not S.menu_active and S.held_category=="melee" and raw_user_right_trigger and not S.user_right_trigger_down then
        if type(SHARED.requestMeleeWeaponAnimation)=="function" then
            pcall(SHARED.requestMeleeWeaponAnimation,"manual_RIGHT_trigger",20)
            S.manual_trigger_animation_requests=(tonumber(S.manual_trigger_animation_requests) or 0)+1
        end
    end
    S.user_right_trigger_down=raw_user_right_trigger

    -- Thumbsticks are read-only. LEFT trigger is never consumed; Abiotic owns normal ADS/scope behavior.
    S.right_turn_stick_x=tonumber(state.Gamepad.sThumbRX) or 0
    S.left_move_stick_x=tonumber(state.Gamepad.sThumbLX) or 0
    S.left_move_stick_y=tonumber(state.Gamepad.sThumbLY) or 0

    local blocked=S.menu_active or S.held_category=="none"

    -- V340: the item was brought to your mouth: "use" is held for a quarter second
    if CONSUME and not blocked and CONSUME:pressing(os.clock()) then state.Gamepad.bRightTrigger=255 end

    -- Scope experiment removed in V38. LEFT trigger passes through unchanged.

    if S.reload_polls>0 then
        if not blocked and S.held_category=="ranged" then
            pcall(function() uevrUtils.pressButton(state,XINPUT_GAMEPAD_X) end)
            S.reload_polls=S.reload_polls-1
        else S.reload_polls=0 end
    end

    -- V294: wind-up - the attack is held while the weapon is raised in both hands
    if S.windup_hold then
        if not blocked and S.held_category=="melee" and SHARED.afvr_two_hand_melee==true then
            if (tonumber(state.Gamepad.bRightTrigger) or 0)<255 then state.Gamepad.bRightTrigger=255 end
            return
        end
        S.windup_hold=false
    end
    if S.attack_polls>0 then
        if not blocked and S.held_category=="melee" then
            local cur=tonumber(state.Gamepad.bRightTrigger) or 0
            if cur<255 then state.Gamepad.bRightTrigger=255 end
            S.attack_polls=S.attack_polls-1
            if S.attack_polls<=0 then
                S.attack_release_polls=CFG.synthetic_attack_release_polls
                S.attack_cycle="GAME_RELEASE";S.attack_cycle_elapsed=0
            end
        else S.attack_polls=0;S.attack_release_polls=0 end
    elseif S.attack_release_polls>0 then
        if not blocked and S.held_category=="melee" then
            local raw=tonumber(state.Gamepad.bRightTrigger) or 0
            -- Never suppress a real user trigger press. Otherwise emit an
            -- explicit button-up edge so enemy-hit recovery cannot leave
            -- Abiotic's melee action latched between physical swings.
            if raw<32 then
                state.Gamepad.bRightTrigger=0
                S.attack_release_polls=S.attack_release_polls-1
                S.synthetic_attack_releases=S.synthetic_attack_releases+1
                if S.attack_release_polls<=0 then
                    S.attack_cycle="RECOVERY";S.attack_cycle_elapsed=0;S.attack_cycle_releases=S.attack_cycle_releases+1
                end
            else
                S.attack_release_polls=0
                S.attack_cycle="RECOVERY";S.attack_cycle_elapsed=0;S.attack_cycle_releases=S.attack_cycle_releases+1
            end
        else S.attack_release_polls=0 end
    end
end)

if ok_configui and configui~=nil then
    -- V38: one companion page. No saveFile field: this avoids ConfigUI creating
    -- an empty JSON and then attempting to parse it on first launch.
    local definition={{
        panelLabel="Abiotic VR - Gameplay & Maintenance",
        layout={
            {widgetType="text",label="Public release: RIGHT hand stays controller-owned. Two-hand support is paused/removed; LEFT Grip remains reserved for the hotbar. PC shared-view behavior is unchanged; scope support remains disabled."},

            {widgetType="tree_node",id="afvr_v38_combat_tree",label="COMBAT / NATIVE FEEL",initialOpen=true},
            {widgetType="checkbox",id="afvr_v38_melee_enabled",label="Physical melee",initialValue=true},
            {widgetType="drag_float",id="afvr_v38_melee_sensitivity",label="Swing sensitivity (lower = harder)",speed=0.02,range={0.60,1.60},initialValue=0.70,width=260},
            {widgetType="checkbox",id="afvr_v38_reload_enabled",label="Physical reload gesture (off = button only)",initialValue=false},
            {widgetType="drag_float",id="afvr_v38_reload_sensitivity",label="Reload gesture sensitivity",speed=0.02,range={0.60,1.60},initialValue=1.0,width=260},
            {widgetType="checkbox",id="afvr_v38_haptics_enabled",label="Companion combat haptics",initialValue=true},
            {widgetType="drag_float",id="afvr_v38_haptics_intensity",label="Companion haptic strength",speed=0.02,range={0.10,1.50},initialValue=1.0,width=260},
            {widgetType="checkbox",id="afvr_v386_grip_pose_enabled",label="Native RIGHT-hand weapon grip animation",initialValue=true},
            {widgetType="checkbox",id="afvr_v388_grip_pose_show_hand",label="Show RIGHT hand while grip poses are enabled",initialValue=true},
            {widgetType="text",label="Melee styles are automatic: thrust / knife / heavy / chop / slash / blunt. V38.7 True Melee 2.4 adds a stuck-cycle watchdog to READY > STRIKE > RELEASE > RECOVERY; Abiotic still owns damage."},
            {widgetType="tree_pop"},

            {widgetType="tree_node",id="afvr_v38_weapon_behavior_tree",label="CURRENT WEAPON BEHAVIOR",initialOpen=false},
            {widgetType="text",label="These values edit only the weapon currently in your hand. Weapon XYZ/rotation/size stay in the existing V23 editor."},
            {widgetType="drag_float",id="afvr_v38_fx_forward",label="Fire FX Forward offset (cm)",speed=0.10,range={-30,30},initialValue=0.0,width=260},
            {widgetType="drag_float",id="afvr_v38_fx_right",label="Fire FX Right offset (cm)",speed=0.10,range={-30,30},initialValue=0.0,width=260},
            {widgetType="drag_float",id="afvr_v38_fx_up",label="Fire FX Up offset (cm)",speed=0.10,range={-30,30},initialValue=0.0,width=260},
            {widgetType="drag_float",id="afvr_v38_fx_down",label="Non-beam world-down correction (cm)",speed=0.10,range={0,30},initialValue=15.0,width=280},
            {widgetType="checkbox",id="afvr_v381_virtual_muzzle_enabled",label="Enable per-weapon muzzle FX XYZ",initialValue=true},
            {widgetType="drag_float",id="afvr_v381_muzzle_forward",label="Muzzle FX Forward (cm)",speed=0.10,range={-80,120},initialValue=0.0,width=270},
            {widgetType="drag_float",id="afvr_v381_muzzle_right",label="Muzzle FX Right (cm)",speed=0.10,range={-60,60},initialValue=0.0,width=270},
            {widgetType="drag_float",id="afvr_v381_muzzle_up",label="Muzzle FX Up (cm)",speed=0.10,range={-60,60},initialValue=0.0,width=270},
            {widgetType="checkbox",id="afvr_v381_muzzle_preview",label="Show LIVE muzzle FX origin marker",initialValue=false},
            {widgetType="drag_float",id="afvr_v38_reload_arm",label="Reload arm distance (cm)",speed=0.10,range={8,35},initialValue=18.0,width=260},
            {widgetType="drag_float",id="afvr_v38_reload_pull",label="Reload pull distance (cm)",speed=0.10,range={5,35},initialValue=17.0,width=260},
            {widgetType="drag_float",id="afvr_v38_reload_release",label="Legacy reload separation reference (cm)",speed=0.10,range={12,55},initialValue=30.0,width=280},
            {widgetType="drag_float",id="afvr_v381_reload_sep_gain",label="Reload separation GAIN needed (cm)",speed=0.10,range={4,20},initialValue=8.0,width=290},
            {widgetType="drag_float",id="afvr_v381_reload_quick_velocity",label="Quick-pull velocity (cm/s)",speed=1.0,range={50,220},initialValue=95.0,width=280},
            {widgetType="drag_float",id="afvr_v386_reload_zone_forward",label="Reload zone Forward (cm)",speed=0.10,range={-60,60},initialValue=0.0,width=270},
            {widgetType="drag_float",id="afvr_v386_reload_zone_right",label="Reload zone Right (cm)",speed=0.10,range={-60,60},initialValue=0.0,width=270},
            {widgetType="drag_float",id="afvr_v386_reload_zone_up",label="Reload zone Up (cm)",speed=0.10,range={-60,60},initialValue=0.0,width=270},
            {widgetType="checkbox",id="afvr_v386_reload_zone_preview",label="Show temporary reload-zone center marker",initialValue=false},
            {widgetType="text",label="Calibrate the reload marker at the magazine/loading point. Physical reload arms when the LEFT hand enters this per-weapon zone, then completes on a natural pull-away."},
            {widgetType="drag_float",id="afvr_v38_melee_motion_scale",label="Melee required-motion scale (lower = easier)",speed=0.02,range={0.65,1.60},initialValue=1.0,width=300},
            {widgetType="drag_float",id="afvr_v381_melee_inertia_scale",label="Melee weight / inertia scale",speed=0.02,range={0.65,1.80},initialValue=1.0,width=280},
            {widgetType="combo",id="afvr_v38_melee_style",label="Melee style override",selections={"Automatic","Thrust","Knife","Heavy Arc","Chop","Slash","Blunt Arc","Standard Arc"},initialValue=1,width=260},
            {widgetType="combo",id="afvr_v38_weapon_reticle_mode",label="Gameplay reticle for CURRENT weapon",selections={"Automatic","Force show","Force hide"},initialValue=1,width=280},
            {widgetType="drag_float",id="afvr_v38_weapon_haptic_scale",label="Weapon haptic scale",speed=0.02,range={0.20,1.80},initialValue=1.0,width=260},
            {widgetType="button",id="afvr_v38_behavior_save",label="SAVE weapon-behavior checkpoint",size={330,30}},
            {widgetType="button",id="afvr_v38_behavior_reset",label="RESTORE weapon-behavior checkpoint",size={330,30}},
            {widgetType="button",id="afvr_v38_behavior_factory_reset",label="Factory reset CURRENT weapon behavior",size={330,30}},
            {widgetType="text",label="These checkpoints cover behavior/FX only. Weapon XYZ/PYR profiles control placement; finger grip is automatic."},
            {widgetType="tree_pop"},

            {widgetType="tree_node",id="afvr_v38_hud_tree",label="WRIST HUD / QUICK POLISH",initialOpen=false},
            {widgetType="checkbox",id="afvr_v384_context_hud",label="Context-aware wrist HUD 2.0 (event-driven)",initialValue=true},
            {widgetType="combo",id="afvr_v386_context_hud_mode",label="Context HUD layout",selections={"Balanced / native transient","Minimal static"},initialValue=1,width=290},
            {widgetType="combo",id="afvr_v381_context_ammo",label="AMMO HUD visibility",selections={"Use V23 setting","Ranged weapon only","Always off"},initialValue=2,width=270},
            {widgetType="text",label="Balanced keeps your Temperature baseline and makes Ammo ranged-only. Minimal hides the static Temperature panel while transient notifications/quest/buffs/recipes/chat/subtitles remain game-owned. No widget polling loop is added."},
            {widgetType="text",label="WRIST HUD PRESETS only toggle existing V23 layers; all saved XYZ/rotation/scale values are preserved."},
            {widgetType="button",id="afvr_v382_hud_minimal",label="Minimal HUD",size={160,28}},
            {widgetType="same_line"},{widgetType="button",id="afvr_v382_hud_balanced",label="Balanced HUD",size={160,28}},
            {widgetType="same_line"},{widgetType="button",id="afvr_v382_hud_full",label="Full HUD",size={160,28}},
            {widgetType="text",label="ESSENTIALS"},
            {widgetType="checkbox",id="afvr_v382_hud_hotbar",label="Hotbar",initialValue=false},
            {widgetType="checkbox",id="afvr_v382_hud_body",label="Body damage",initialValue=true},
            {widgetType="checkbox",id="afvr_v382_hud_temperature",label="Temperature",initialValue=true},
            {widgetType="checkbox",id="afvr_v382_hud_ammo",label="Ammo",initialValue=true},
            {widgetType="text",label="STATUS / ACTIVITY"},
            {widgetType="checkbox",id="afvr_v382_hud_notifications",label="Notifications",initialValue=true},
            {widgetType="checkbox",id="afvr_v382_hud_quest",label="Quest",initialValue=true},
            {widgetType="checkbox",id="afvr_v382_hud_buffs",label="Buffs",initialValue=true},
            {widgetType="text",label="OPTIONAL"},
            {widgetType="checkbox",id="afvr_v382_hud_recipe",label="Recipe alerts",initialValue=true},
            {widgetType="checkbox",id="afvr_v382_hud_pinned_recipes",label="Pinned recipes",initialValue=true},
            {widgetType="checkbox",id="afvr_v382_hud_chat",label="Chat",initialValue=true},
            {widgetType="checkbox",id="afvr_v382_hud_subtitles",label="Subtitles",initialValue=true},
            {widgetType="text",label="Cooking prompts always stay in Abiotic Factor's normal head HUD and are never wrist-mounted."},
            {widgetType="text",label="Minimal = essentials only. Balanced = essentials + notifications/quest/buffs. Full = every existing wrist layer. No positions are reset."},
            {widgetType="checkbox",id="afvr_v38_outline_hotbar",label="HOTBAR adjustment outline",initialValue=false},
            {widgetType="checkbox",id="afvr_v38_outline_body",label="BODY adjustment outline",initialValue=false},
            {widgetType="checkbox",id="afvr_v38_outline_temperature",label="TEMPERATURE adjustment outline",initialValue=false},
            {widgetType="checkbox",id="afvr_v38_outline_ammo",label="AMMO adjustment outline",initialValue=false},
            {widgetType="checkbox",id="afvr_v38_outline_notifications",label="NOTIFICATIONS adjustment outline",initialValue=false},
            {widgetType="checkbox",id="afvr_v38_outline_recipe",label="RECIPE adjustment outline",initialValue=false},
            {widgetType="checkbox",id="afvr_v38_outline_quest",label="QUEST adjustment outline",initialValue=false},
            {widgetType="checkbox",id="afvr_v38_outline_buffs",label="BUFFS adjustment outline",initialValue=false},
            {widgetType="checkbox",id="afvr_v38_outline_pinned_recipes",label="PINNED RECIPES adjustment outline",initialValue=false},
            {widgetType="checkbox",id="afvr_v38_outline_chat",label="CHAT adjustment outline",initialValue=false},
            {widgetType="checkbox",id="afvr_v38_outline_subtitles",label="SUBTITLES adjustment outline",initialValue=false},
            {widgetType="text",label="These proxy the existing V23 editor outlines; no new HUD scan or per-frame drawing loop is added."},
            {widgetType="tree_pop"},

            {widgetType="tree_node",id="afvr_v38_reticle_tree",label="RETICLE",initialOpen=false},
            {widgetType="checkbox",id="afvr_v31_reticle_enabled",label="Extended gameplay reticle",initialValue=true},
            {widgetType="slider_float",id="afvr_v384_reticle_size",label="Gameplay reticle size",speed=0.01,range={0.25,8.0},initialValue=3.0},
            {widgetType="slider_float",id="afvr_v384_reticle_distance_m",label="Gameplay reticle maximum distance (meters)",speed=10.0,range={1.0,10000.0},initialValue=6000.0},
            {widgetType="text",label="Automatic policy: ON for empty hand / melee / tools / held items; OFF for ranged. Per-weapon Force Show/Hide still overrides."},
            {widgetType="button",id="afvr_v31_reticle_reset",label="Reset reticle to 3.0 / 6000m",size={300,28}},
            {widgetType="tree_pop"},

            {widgetType="tree_node",id="afvr_v38_profiles_tree",label="WEAPON PROFILE DEFAULTS",initialOpen=false},
            {widgetType="button",id="afvr_v376_snapshot_weapon_profiles",label="Save CURRENT V23 weapon profiles as reset defaults",size={410,30}},
            {widgetType="button",id="afvr_v376_restore_weapon_profiles",label="Restore saved V23 weapon-profile defaults",size={390,30}},
            {widgetType="tree_pop"},

            {widgetType="tree_node",id="afvr_v38_reset_tree",label="RESET / MAINTENANCE",initialOpen=false},
            {widgetType="button",id="afvr_v33_reset_hands",label="Reset Hands to FINAL Defaults",size={310,30}},
            {widgetType="button",id="afvr_v33_reset_weapons",label="Reset Weapon FAMILY Defaults",size={310,30}},
            {widgetType="button",id="afvr_v33_reset_hud",label="Reset Wrist HUD to FINAL Defaults",size={310,30}},
            {widgetType="button",id="afvr_v33_reset_public",label="Reset Input / Visual Defaults",size={310,30}},
            {widgetType="button",id="afvr_v33_reset_all",label="RESET ALL - FINAL STABLE DEFAULTS",size={350,34}},
            {widgetType="tree_pop"},
        }
    }}
    require("libs/abiotic_wrist_ui").consolidate(definition,json,log)
    -- V93: every section on this page starts closed, and the wrist rows this
    -- script has just handed to the Wrist HUD page are folded into sections
    -- there (layout rows only; see libs/abiotic_menu_sections.lua).
    pcall(function()
        local sections=require("libs/abiotic_menu_sections")
        sections.apply(definition,log)
        local wrist=require("libs/abiotic_wrist_ui").destination
        if wrist then sections.apply({wrist},log) end
    end)
    pcall(function() configui.create(definition) end)
    pcall(function()
        configui.setValue("afvr_v38_melee_enabled",CFG.true_contact_melee_enabled,true)
        configui.setValue("afvr_v38_melee_sensitivity",CFG.melee_sensitivity,true)
        configui.setValue("afvr_v38_reload_enabled",CFG.physical_reload_enabled,true)
        configui.setValue("afvr_v38_reload_sensitivity",CFG.reload_sensitivity,true)
        configui.setValue("afvr_v38_haptics_enabled",CFG.haptics_enabled,true)
        configui.setValue("afvr_v38_haptics_intensity",CFG.haptics_intensity,true)
        configui.setValue("afvr_v381_context_ammo",CFG.context_ammo_mode,true)
        configui.setValue("afvr_v384_context_hud",CFG.context_hud_enabled,true)
        configui.setValue("afvr_v386_context_hud_mode",math.max(1,math.min(2,(CFG.context_hud_mode or 2)-1)),true)
        configui.setValue("afvr_v386_grip_pose_enabled",CFG.grip_pose_enabled,true)
        configui.setValue("afvr_v388_grip_pose_show_hand",CFG.grip_pose_show_hand,true)
        configui.setValue("afvr_v386_reload_zone_preview",CFG.reload_zone_preview,true)
    end)
    local function bind(id,fn) pcall(function() configui.onCreateOrUpdate(id,fn) end) end
    bind("afvr_v38_melee_enabled",function(v) CFG.true_contact_melee_enabled=v~=false;mark_settings_dirty() end)
    bind("afvr_v38_melee_sensitivity",function(v) CFG.melee_sensitivity=math.max(.60,math.min(1.60,tonumber(v) or 1.0));mark_settings_dirty() end)
    bind("afvr_v38_reload_enabled",function(v) CFG.physical_reload_enabled=v~=false;mark_settings_dirty() end)
    bind("afvr_v38_reload_sensitivity",function(v) CFG.reload_sensitivity=math.max(.60,math.min(1.60,tonumber(v) or 1.0));mark_settings_dirty() end)
    bind("afvr_v38_haptics_enabled",function(v) CFG.haptics_enabled=v~=false;SHARED.combat_haptics_enabled=CFG.haptics_enabled;mark_settings_dirty() end)
    bind("afvr_v38_haptics_intensity",function(v) CFG.haptics_intensity=math.max(.10,math.min(1.50,tonumber(v) or 1.0));SHARED.combat_haptics_intensity=CFG.haptics_intensity;mark_settings_dirty() end)
    bind("afvr_v384_context_hud",function(v)
        CFG.context_hud_enabled=v~=false
        if CFG.context_hud_enabled then
            CFG.context_ammo_mode=2
            pcall(function() configui.setValue("afvr_v381_context_ammo",2,true) end)
        end
        apply_context_hud_policy(S.held_category,"ui")
        mark_settings_dirty()
    end)
    bind("afvr_v386_context_hud_mode",function(v)
        CFG.context_hud_mode=(math.max(1,math.min(2,tonumber(v) or 1))+1)
        apply_context_hud_policy(S.held_category,"ui_mode")
        mark_settings_dirty()
    end)
    bind("afvr_v386_grip_pose_enabled",function(v)
        CFG.grip_pose_enabled=v==true
        SHARED.grip_pose_enabled=CFG.grip_pose_enabled
        if type(SHARED.applyGripPose)=="function" then
            local pose=type(SHARED.resolveGripPose)=="function" and SHARED.resolveGripPose(S.held_asset,S.held_category) or "open"
            pcall(SHARED.applyGripPose,pose)
        end
        if type(SHARED.applyCurrentGripAlignment)=="function" then pcall(SHARED.applyCurrentGripAlignment) end
        mark_settings_dirty()
    end)
    bind("afvr_v388_grip_pose_show_hand",function(v)
        CFG.grip_pose_show_hand=v~=false;SHARED.grip_pose_show_hand=CFG.grip_pose_show_hand
        local core=_G.AbioticFactorVR_Core;if type(core)=="table" and type(core.refresh_right_hand_item_visibility)=="function" then pcall(core.refresh_right_hand_item_visibility) end
        mark_settings_dirty()
    end)
    bind("afvr_v386_reload_zone_preview",function(v)
        CFG.reload_zone_preview=v==true
        if not CFG.reload_zone_preview then destroy_reload_zone_marker() end
    end)
    bind("afvr_v381_context_ammo",function(v)
        local old_mode=math.max(1,math.min(3,tonumber(CFG.context_ammo_mode) or 1))
        local new_mode=math.max(1,math.min(3,tonumber(v) or 1))
        if old_mode==1 and new_mode~=1 and configui.getValue~=nil then
            local ok,current=pcall(function() return configui.getValue("afjb_v5_wrist_ammo") end)
            if ok then CFG.context_ammo_base_enabled=current~=false end
        end
        if new_mode==1 and old_mode~=1 then
            pcall(function() configui.setValue("afjb_v5_wrist_ammo",CFG.context_ammo_base_enabled==true) end)
        end
        CFG.context_ammo_mode=new_mode
        if new_mode~=1 then apply_context_ammo_policy(S.held_category,"ui") end
        mark_settings_dirty()
    end)
    local hud_proxy_map={
        afvr_v382_hud_hotbar="afjb_v3_wrist_hotbar",
        afvr_v382_hud_body="afjb_v23_body_enabled",
        afvr_v382_hud_temperature="afjb_v5_wrist_temperature",
        afvr_v382_hud_ammo="afjb_v5_wrist_ammo",
        afvr_v382_hud_notifications="afjb_v22_notifications_enabled",
        afvr_v382_hud_recipe="afjb_v22_recipe_enabled",
        afvr_v382_hud_quest="afjb_v22_quest_enabled",
        afvr_v382_hud_buffs="afjb_v22_buffs_enabled",
        afvr_v382_hud_pinned_recipes="afjb_v22_pinned_recipes_enabled",
        afvr_v382_hud_chat="afjb_v22_chat_enabled",
        afvr_v382_hud_subtitles="afjb_v22_subtitles_enabled",
    }
    local function set_hud_proxy(proxy,target,value)
        pcall(function() configui.setValue(proxy,value==true,true) end)
        pcall(function() configui.setValue(target,value==true) end)
    end
    for proxy,target in pairs(hud_proxy_map) do
        local ok,current=pcall(function() return configui.getValue(target) end)
        if ok and current~=nil then pcall(function() configui.setValue(proxy,current~=false,true) end) end
        bind(proxy,function(v) pcall(function() configui.setValue(target,v==true) end) end)
    end
    local function apply_hud_preset(mode)
        local enabled={hotbar=true,body=true,temperature=true,ammo=true,
            notifications=false,quest=false,buffs=false,recipe=false,pinned_recipes=false,chat=false,subtitles=false}
        if mode=="balanced" or mode=="full" then
            enabled.notifications=true;enabled.quest=true;enabled.buffs=true
        end
        if mode=="full" then
            enabled.recipe=true;enabled.pinned_recipes=true;enabled.chat=true;enabled.subtitles=true
        end
        for proxy,target in pairs(hud_proxy_map) do
            local key=string.gsub(proxy,"afvr_v382_hud_","")
            set_hud_proxy(proxy,target,enabled[key]==true)
        end
        log("WRIST HUD PRESET: "..string.upper(mode).." | transforms_preserved=true | new_scans=0")
    end
    pcall(function() configui.onUpdate("afvr_v382_hud_minimal",function() apply_hud_preset("minimal") end) end)
    pcall(function() configui.onUpdate("afvr_v382_hud_balanced",function() apply_hud_preset("balanced") end) end)
    pcall(function() configui.onUpdate("afvr_v382_hud_full",function() apply_hud_preset("full") end) end)

    local outline_map={
        afvr_v38_outline_hotbar="afjb_quick_preview_hotbar_v3112",afvr_v38_outline_body="afjb_quick_preview_body_v3112",
        afvr_v38_outline_temperature="afjb_quick_preview_temperature_v3112",afvr_v38_outline_ammo="afjb_quick_preview_ammo_v3112",
        afvr_v38_outline_notifications="afjb_v3112_notifications_preview",afvr_v38_outline_recipe="afjb_v3112_recipe_preview",
        afvr_v38_outline_quest="afjb_v3112_quest_preview",afvr_v38_outline_buffs="afjb_v3112_buffs_preview",
        afvr_v38_outline_pinned_recipes="afjb_v3112_pinned_recipes_preview",
        afvr_v38_outline_chat="afjb_v3112_chat_preview",afvr_v38_outline_subtitles="afjb_v3112_subtitles_preview",
    }
    for proxy,target in pairs(outline_map) do bind(proxy,function(v) pcall(function() configui.setValue(target,v==true) end) end) end
end

uevr.params.sdk.callbacks.on_script_reset(function()
    pcall(function() BRIDGE:shutdown() end)
    pcall(function() MUZZLE:shutdown() end)
    S.attack_polls=0;S.attack_release_polls=0;S.reload_polls=0;S.thrust_attack_separation_cm=0;S.thrust_rearm_elapsed=0;cancel_reload();destroy_reload_zone_marker();reset_motion()
    if type(SHARED.applyGripPose)=="function" then pcall(SHARED.applyGripPose,"open") end
    if type(SHARED.flushBehaviorSave)=="function" then pcall(SHARED.flushBehaviorSave,0,true) end
    settings_dirty=true;settings_elapsed=999;flush_runtime_settings(0,true)
end)



log("Loaded Physical Actions V25.23 / V38.29.8; True Melee 2.4 now consumes the visual core held-weapon authority, including fallback-detected melee.")
log("MELEE 2.4: ranged-first classification + weight/inertia gates; heavy/chop weapons require real hand travel in addition to angular motion; Abiotic damage authority unchanged.")
log("PHYSICAL RELOAD 2.2: near-weapon arm + natural pull-away / quick-pull completion; world-down is optional; RIGHT grip untouched.")
log("INPUT: LEFT trigger passes through unchanged; physical melee now emits an explicit synthetic RIGHT-trigger release edge after every injected attack. Real user trigger presses are never suppressed.")
log("TRUE MELEE V38.9: thrust attacks require positive hand-extension direction and rearm after pullback; a non-attacking watchdog recovers stuck STRIKE/RELEASE/RECOVERY states.")
log("V38.29.13: arc weapon families cannot trigger from straight linear hand travel; only thrust family uses spear-style extension/retraction.")
log("V38.29.15: arc attacks require deliberate controller travel plus LIVE right-hand speed; Katana/sword no longer commits from a short wrist flick or stale arc-window peak.")
log("CONTEXT HUD 2.0: event-driven ranged Ammo policy plus Balanced/Minimal static wrist layouts; native transient notifications/quest/buffs remain game-owned.")
log("GRIP HAND V38.28.2 RC: exact-item XYZ/PYR preserved; game-authored fingers; rigid parent-translation fine tune; trigger/reload hand-root writes=0.")
log("UI V38.28.2 RC: weapon behavior and RIGHT-hand grip pages only; experimental two-hand page removed.")
log("PERFORMANCE V38.28.2 RC: two-hand detection/pivot/clone paths removed; ranged 45Hz sample is physical-reload only; no scope SceneCapture; no new UObject scan loop.")

log("V38.28.2 RC STARTUP AUDIT | module=PHYSICAL_ACTIONS | true_melee=FROZEN_2.4 | two_hand=REMOVED | right_hand_primary=true | fire_reload_hand_writes=0 | PC_path=unchanged | manual_trigger_melee_animation=physical_actions_raw_edge | stale_TH_refs=0")


log("V38.28.2 HOTFIX: removed all stale two-hand runtime calls left behind by two-hand deletion; held discovery / weapon switching can no longer abort on missing TH runtime.")

log("V38.29.13 MELEE FAMILY LOCK | katana_sword=arc_slash_only | hatchet_axe=arc_chop_only | hammer=arc_heavy | club=arc_blunt | pitchfork_spear=thrust_only | shield=no_physical_attack | unknown_melee=arc | linear_candidate_thrust_only=true | extra_world_scans=0")
log("V38.29.15 DELIBERATE ARC GATE | wrist_only_rejected=true | slash_min_travel_cm=15.0 | slash_live_speed_cm_s=130 | chop_min_travel_cm=14.0 | chop_live_speed_cm_s=120 | heavy_min_travel_cm=16.0 | heavy_live_speed_cm_s=130 | angular_only_bypass=false | locomotion_translation_gate=true | native_damage_authority=true | extra_world_scans=0 | extra_engine_ticks=0")
