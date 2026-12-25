if not pcall(require,"libs/abiotic_build") or type(rawget(_G,"AFVR_LOG_INFO"))~="function" then rawset(_G,"AFVR_LOG_INFO",function(s) uevr.params.functions.log_info(s) end) end -- V344: one log for every script (libs/abiotic_build.lua)
-- V78 rollback: restore saved tables before the unchanged V77 core reads them.
require("libs/abiotic_rollback_v78").run()
require("libs/abiotic_ranged_direction_x").run()
-- Abiotic Factor VR V38.29.64: cooked world-material trial; accepted watch/hand geometry unchanged.
-- Abiotic Factor VR V3.1.1.38.29.4 - Direct Public Defaults / Expanded Weapon Families / Left Shields / Living Ranged / Larger PC HUD
-- V38.29.17 DIRECT BUILD: V38.29.12 held persistence preserved; refreshed held-item defaults + HARD PC control-rotation lock + reliable headset centering.
-- Exact per-weapon profiles remain highest priority; new weapons inherit tested semantic family defaults.
-- Shields use LEFT-hand visual ownership. Explicit living ranged weapons use RIGHT-hand ranged ownership.
-- PC overlay render scale defaults to 1.15x only while the in-game computer overlay is active.
-- V38.1 CORE OPTIMIZER: render guard is now write-on-drift, not write-every-pass.
-- No hand/weapon/HUD calibration values are changed by this optimizer.
--
-- The final wrist-HUD transforms from log(20260830-184603) are now the reset
-- checkpoint. Interaction prompts remain native and can never be mounted to a
-- wrist. Body Diagram placement has moved onto the shared wrist-HUD page.
-- The raw RIGHT pointer remains independent from the pawn/camera. Ordinary
-- menus use the working headset-plane projection; nearby in-world computer
-- WidgetComponents use a direct controller ray so one physical screen hit is
-- shared by both eyes. Candidate scans run only on cursor activation/retry.
--
-- V23.8.12.1 corrects the general Use haptic binding: Abiotic uses RIGHT
-- bumper for Use/Interact, while RIGHT A is jump. The A repair remains exactly
-- button-only and no longer participates in haptic feedback.
--
-- V23.8.12 extends the proven V23.8.11 haptic path without touching tracking,
-- transforms or the watch: a held RIGHT trigger now produces rate-limited
-- category feedback, while a general Use/Interact pulse confirms containers,
-- vehicles, doors, terminals and other ordinary use attempts.
--
-- V23.8.11 adds two isolated VR-experience features without touching the
-- validated hand/HUD transforms: configurable OpenXR controller haptics for
-- right-hand weapon actions and menu clicks, plus three RIGHT-hand visibility
-- modes (always show, hide for ranged only, hide for every held item). The
-- physical watch, its native use/toggle function and all wrist behavior are
-- intentionally unchanged.
--
-- V23.8.10 fixes the reset failure proven by log(20260819-161243): a live
-- hand-calibration rebuild discarded the direct raw OpenXR requirement and
-- silently recreated both hands on the native MotionController basis. The
-- rebuild now explicitly preserves/rebinds direct raw tracking. Fresh hand
-- control IDs discard the corrupted V23.8.9 saved calibration once, while the
-- approved LEFT 178/-107/179 and mirrored RIGHT 382/-105/-177 values remain.
-- The verified wrist checkpoint now includes the user's final Quest/Buffs/
-- Pinned XYZ values captured before the broken Reset All ran. Public visual
-- reset no longer remounts the HUD or touches hands/weapons.
--
-- V23.8.9 saves the user-tuned Notifications/Quest/Buffs/Pinned wrist sizes as
-- the new working reset checkpoint. Public Reset All restores that checkpoint
-- plus the proven LEFT 178/-107/179 and mirrored RIGHT 382/-105/-177 hands,
-- but only queues the safe tracked-pair rebuild when calibration is actually
-- different. Repair wrist HUD continues to remount the current saved profile.
--
-- V23.8.8 lets the cached native reticle reach 200% brightness. Public Repair
-- and Reset now detach/remount the currently saved wrist-HUD profile without
-- overwriting its XYZ/rotation/scale. Only the explicit Advanced full reset
-- returns wrist-HUD placement to the immutable V23.8 factory checkpoint.
--
-- V23.8.7.1 moves the two V23.8.7 helpers onto the existing V234 table. This
-- keeps the main chunk at V23.8.6's proven local-variable count and avoids the
-- embedded UEVR Lua "too many local variables" compile failure.
--
-- V23.8.7 adds public reticle brightness control and makes every public reset
-- preserve the user's currently working hand XYZ/rotation and weapon transforms.
-- The advanced full calibration reset remains available only on its clearly
-- labeled Advanced page.
--
-- V23.8.6 adds a public native-reticle color selector, retires the nonworking
-- wrist-hotbar click option, and gives every repair/reset button one guarded
-- wrist-HUD restore path. Public HUD-hide controls are removed, while the
-- exact-weapon editor is reorganized without changing profile behavior.
--
-- V23.8.5 caches the exact W_HUD_Crosshair after one discovery pass. It does
-- not keep walking every live UMG tree or rewriting the widget every second.
-- The default native-reticle scale is raised from 2x to 3x and is adjustable.
--
-- V23.8.4 retired the separate world-space aim sphere and instead enlarges
-- and tints the existing game/UEVR UMG reticle visual in place. The native
-- RIGHT-controller screen projection remains the sole position authority.
--
-- V23.8 preserves the watch's original FPArms-relative authored transform
-- across same-world vehicle possession. Cleanup restores that exact baseline
-- before the component is released, so the returning character never captures
-- a KeepWorld vehicle offset as the new LEFT-wrist origin.
--
-- V23.7 removes the complete W_PlayerHUD_Main wrist-mount experiment and
-- preserves the separately targeted wrist HUD widgets from the V23.5 golden
-- build. It also treats same-world pawn swaps (vehicle enter/exit) as a
-- temporary possession transition: generated hands, watch and held-item
-- anchors are rebuilt only after the character FPArms return, while the raw
-- OpenXR tracking requirement survives the transition cleanup.
--
-- V23.5 removes spatial/world-locked full menus completely. Gameplay panels
-- remain in Abiotic/UEVR's controller-following viewport presentation. The
-- LEFT controller is the pointer default, and a lightweight visible-panel
-- self-check continuously restores viewport mouse projection when inventory,
-- crafting, storage or another cursor HUD replaces the previous panel.
--
-- V23 is built directly from the user-confirmed V22 HUD/hand baseline. It adds
-- a dedicated LEFT-wrist body diagram, reversible per-component HUD hiding,
-- and a menu-only controller pointer for inventory, crafting, containers and
-- other cursor-driven panels. V21 exact-weapon profiles and all tracking/aim
-- behavior remain unchanged.
--
-- V20 is built directly from the user-confirmed V19 single-player/multiplayer
-- tracking and aim baseline. It adds readable direction labels, an independent
-- reset for every adjustable setting, and dedicated Hatchet/Axe plus Laser
-- Katana/TechSceptre calibration without changing V19's 6DoF architecture.
--
-- V19 locks the user-confirmed V18 single-player/multiplayer tracking and aim
-- from log(20260809-064106). The visible hands stay LEFT 178/-107/179 and
-- mirrored RIGHT 382/-105/-177. The exact 224607 aim reference and V18 raw
-- OpenXR multiplayer recovery are unchanged. Ranged and ordinary-melee values
-- are updated to the final working values in 064106. Hatchet/axe and laser
-- katana/TechSceptre assets receive independent manual transforms without
-- restoring animation, authored-pivot, outline, forearm, or FPArms ownership.
--
-- jbusfield's unmodified uevrlib owns controller creation. On multiplayer
-- ClientRestart, only the local generated hand components receive direct raw
-- UEVR/OpenXR states; those states are explicitly removed during pawn/world
-- teardown. Nothing here reparents or destroys UEVR MotionController actors.
--
-- log(20260809-050537) showed a repeat join where both visible raw hands were
-- roughly 2.1 km from FPArms. If BOTH hands remain over three metres away, V19
-- creates a local raw-HMD anchor and applies one shared world-space translation
-- after UEVR refreshes the poses. Per-hand position, separation and rotation
-- remain raw 6DoF. Generated hands, weapon and wrist HUD never replicate.

local TAG = "[AbioticFactorVR-V3.1.1.3] "

local function log(message)
    local line = TAG .. tostring(message)
    local ok = pcall(function() AFVR_LOG_INFO(line) end)
    if not ok then print(line) end
end

local ok_utils, uevrUtils = pcall(require, "libs/uevr_utils")
local ok_controllers, controllers = pcall(require, "libs/controllers")
local ok_hands, hands = pcall(require, "libs/hands")
local ok_configui, configui = pcall(require, "libs/configui")
local ok_widget, widgetTools = pcall(require, "libs/widget")
local ok_mouse, vrMouse = pcall(require, "libs/mouse")
local ok_keyboard, keyboard = pcall(require, "libs/keyboard")

if not ok_utils or not ok_controllers or not ok_hands
    or not ok_configui or not ok_widget or not ok_mouse or not ok_keyboard then
    log("FATAL: official uevrlib failed to load | utils=" .. tostring(ok_utils)
        .. " controllers=" .. tostring(ok_controllers)
        .. " hands=" .. tostring(ok_hands)
        .. " configui=" .. tostring(ok_configui)
        .. " widget=" .. tostring(ok_widget)
        .. " mouse=" .. tostring(ok_mouse)
        .. " keyboard=" .. tostring(ok_keyboard))
    error("Abiotic Factor jbusfield hand adapter could not load uevrlib")
end

local api = uevr.api
local callbacks = uevr.sdk.callbacks

local S = {
    -- User-confirmed aligned rendering baseline; normal artwork remains an
    -- explicit A/B option until its actual displacement parameter is known.
    hand_material_probe_enabled = true,
    watch_face_mode = "native",
    plain_aligned_surfaces = false,
    actor_component_class = nil,
    pawn_key = nil,
    pawn_resolution = "none",
    world_key = nil,
    transition_active = false,
    transition_reason = nil,
    missing_pawn_time = 0.0,
    hand_recovery_attempts = 0,
    hand_recovery_successes = 0,
    controller_world_rebuilds = 0,
    last_hand_recovery_log = 0.0,
    client_restart_pawn = nil,
    client_restart_count = 0,
    possession_raw_tracking_required = false,
    possession_transition_count = 0,
    waiting_for_character_pawn = false,
    vehicle_exit_recoveries = 0,
    held_mount_deferred = 0,
    player_controller_class = nil,
    local_pawn = nil,
    dedicated_raw_tracking = false,
    raw_tracking_components = {},
    raw_tracking_states = {},
    raw_grip_references = {},
    raw_grip_reference_states = {},
    raw_grip_reference_retry = {},
    raw_hand_attach_retry = {},
    controller_owned_hands = true,
    controller_profile = 1,
    controller_parent_attachments = 0,
    controller_parent_failures = 0,
    controller_hand_mounts = {},
    hand_forward_world = nil,
    hand_forward_basis_updates = 0,
    hand_turn_active_until = 0,
    raw_tracking_logged = {},
    raw_tracking_repairs = 0,
    raw_tracking_failures = 0,
    raw_tracking_rebinds = 0,
    raw_tracking_mode = "native_motion_controller",
    raw_last_location = {},
    raw_motion_samples = { [Handed.Left] = 0, [Handed.Right] = 0 },
    raw_offworld_scans = 0,
    raw_world_rebase_active = false,
    raw_world_rebase_attempts = 0,
    raw_world_rebase_offset = nil,
    raw_world_previous_offset = nil,
    raw_world_hand_offsets = {},
    raw_world_rebase_guard_repairs = 0,
    raw_world_rebase_guard_rejects = 0,
    raw_world_rebase_applies = 0,
    raw_world_rebase_frozen_applies = 0,
    raw_world_rebase_failures = 0,
    raw_world_rebase_settled = false,
    raw_world_rebase_settle_events = 0,
    raw_world_rebase_settled_writes = 0,
    raw_world_rebase_origin_samples = 0,
    raw_world_rebase_anchor_releases = 0,
    raw_hmd_anchor = nil,
    raw_hmd_state = nil,
    net_mode = "unknown",
    fp_arms = nil,
    scan_timer = 0.0,
    heartbeat_timer = 0.0,
    render_guard_timer = 0.0,
    hands_created_for = nil,
    removed_motion_states = {},
    hidden_body = {},
    watch = nil,
    watch_widget = nil,
    watch_light = nil,
    watch_source_parent = nil,
    watch_source_socket = nil,
    watch_transform = nil,
    watch_child_transforms = {},
    watch_logged = {},
    watch_vehicle_baseline_preserves = 0,
    watch_game_parent_restores = 0,
    watch_left_parent_repairs = 0,
    held_component = nil,
    held_visual = nil,
    held_asset = nil,
    held_category = nil,
    held_family = nil,
    held_profile_key = nil,
    weapon_profiles = {},
    weapon_profiles_loaded = false,
    weapon_type_profiles = {},
    weapon_type_profiles_loaded = false,
    held_weapon_type_tag = "none",
    weapon_profile_ui_sync = false,
    weapon_editor_refreshing = false,
    weapon_editor_keys = {},
    weapon_editor_selected_key = nil,
    held_proxy_kind = nil,
    held_scale = nil,
    held_scale_repairs = 0,
    held_expected_scale = nil,
    -- V38.28.3: Abiotic can briefly move the active source away from FPArms/r_gun
    -- during equip/use transitions. Keep the already-valid local proxy alive for
    -- a bounded grace window instead of blinking invisible on the first miss.
    held_detach_grace_ticks = 0,
    held_detach_grace_starts = 0,
    held_detach_grace_recovers = 0,
    held_detach_grace_expires = 0,
    -- V38.29.6: fallback-detected authored descendants can remain valid player
    -- components while equip/use animation temporarily moves them away from
    -- FPArms. Track that ownership explicitly instead of applying the old
    -- direct-r_gun 0.6 second lifetime rule to them.
    held_contextual_descendant = false,
    held_source_seen_in_pawn_scan = false,
    held_contextual_holds = 0,
    held_contextual_ui_holds = 0,
    held_proxy_recreates = 0,
    -- Local wrist-bone sanity guard. This never touches controller/world transforms.
    right_wrist_guard = nil,
    right_wrist_guard_checks = 0,
    right_wrist_guard_repairs = 0,
    right_wrist_guard_failures = 0,
    right_wrist_guard_last_delta = 0.0,
    weapon_profile_clipboard = nil,
    held_source_transform = nil,
    held_source_state = nil,
    held_parent_logged = nil,
    held_orientation_mode = "none",
    held_root_bone = nil,
    held_root_transform = nil,
    held_root_lock_successes = 0,
    held_root_lock_failures = 0,
    held_root_lock_logged = false,
    held_root_translation_clamps = 0,
    aim_reference_anchor = nil,
    aim_reference_parent = nil,
    aim_reference_transform = nil,
    aim_reference_failures = 0,
    aim_reference_captures = 0,
    shield_anchor = nil,
    shield_anchor_parent = nil,
    shield_anchor_transform = nil,
    shield_anchor_failures = 0,
    shield_anchor_captures = 0,
    held_native_motion_active = false,
    held_native_motion_samples = 0,
    held_native_motion_failures = 0,
    held_native_motion_clamps = 0,
    held_native_source_to_hand_cm = nil,
    held_native_last_source_location = nil,
    held_native_last_hand_location = nil,
    held_native_last_source_rotation = nil,
    held_native_last_hand_rotation = nil,
    held_native_last_applied_location = nil,
    held_native_motion_logged = false,
    held_native_tracking_confidence = 0,
    aim_laser = nil,
    aim_laser_material = nil,
    aim_laser_logged = false,
    aim_laser_muzzle_socket = nil,
    aim_laser_socket_asset = nil,
    aim_laser_origin_mode = "none",
    aim_laser_target_mode = "none",
    aim_alignment_degrees = nil,
    native_reticle_overlays = {},
    native_reticle_overlay_count = 0,
    native_reticle_scan_count = 0,
    native_reticle_logged = {},
    native_reticle_pointer_active = false,
    native_reticle_pointer_updates = 0,
    native_reticle_pointer_restores = 0,
    native_reticle_pointer_failures = 0,
    native_reticle_pc_hidden = false,
    native_reticle_gameplay_hidden = false,
    legacy_aim_dot_cleanup_done = false,
    hand_calibration_rebuild_pending = false,
    hand_calibration_rebuild_elapsed = 0.0,
    hand_calibration_rebuilds = 0,
    projectile_effect_repairs = 0,
    projectile_effect_logged = {},
    right_hand_hidden = false,
    haptic_right_trigger_down = false,
    haptic_trigger_hold_elapsed = 0.0,
    haptic_use_down = false,
    haptic_pulses = 0,
    haptic_ranged_pulses = 0,
    haptic_melee_pulses = 0,
    haptic_tool_pulses = 0,
    haptic_menu_pulses = 0,
    haptic_use_pulses = 0,
    haptic_sustained_pulses = 0,
    haptic_failures = 0,
    haptic_last_kind = "none",
    a_action_handles = {},
    a_raw_seen = false,
    a_action_seen = false,
    a_restore_seen = false,
    a_press_repairs = 0,
    a_release_repairs = 0,
    a_action_down = false,
    a_repair_polls = 0,
    a_repair_edges = 0,
    -- Native RIGHT A is never consumed. On generic cursor screens (including
    -- respawn/death UI), a separate additive LCLICK bridge can confirm the
    -- currently pointed widget while the native A bit still reaches Abiotic.
    a_menu_confirm_down = false,
    a_menu_confirm_clicks = 0,
    render_guard_repairs = 0,
    render_guard_seen = {},
    render_guard_passes = 0,
    render_guard_skipped_healthy = 0,
    render_guard_hidden_skips = 0,
    render_guard_hidden_repairs = 0,
    render_guard_stable_elapsed = 0.0,
    render_guard_interval = 0.10,
    render_guard_by_label = {},
    hotbar_original = nil,
    hotbar_original_visibility = nil,
    hotbar_widget = nil,
    hotbar_component = nil,
    hotbar_class_name = nil,
    hotbar_original_parent = nil,
    hotbar_original_opacity = nil,
    hotbar_scan_reported = false,
    hotbar_live_instance = false,
    wrist_layers = {},
    left_wrist_hud_anchor = nil,
    left_wrist_hud_anchor_parent = nil,
    left_wrist_hud_anchor_creates = 0,
    left_wrist_hud_anchor_failures = 0,
    right_wrist_hud_anchor = nil,
    right_wrist_hud_anchor_parent = nil,
    right_wrist_hud_anchor_creates = 0,
    right_wrist_hud_anchor_failures = 0,
    right_wrist_anchor_key = nil,
    right_wrist_socket = "r_watch",
    right_wrist_socket_available = nil,
    wrist_layer_scan_reported = {},
    hud_tree_logged_for = nil,
    hud_scan_timer = 0.0,
    hud_widget_scan_elapsed = 2.0,
    hud_widget_scan_count = 0,
    -- Native cooking/pot info remains game-owned. We cache the real UMG widget
    -- and change only its RenderTransform scale, preserving its parent/position.
    native_cooking_widget = nil,
    native_cooking_original_scale = nil,
    native_cooking_scale_repairs = 0,
    native_cooking_discovery_scans = 0,
    native_cooking_cleanup_done = false,
    wrist_hud_reset_in_progress = false,
    wrist_preview_frames = {},
    wrist_preview_material = nil,
    wrist_preview_creations = 0,
    wrist_preview_failures = 0,
    live_left_hand_updates = 0,
    live_left_hand_failures = 0,
    menu_hud_original_opacity = {},
    menu_hud_count = 0,
    menu_hud_logged = {},
    hidden_hud_widgets = {},
    hidden_hud_count = 0,
    vr_pointer_active = false,
    vr_pointer_menu = "none",
    vr_pointer_was_select_down = false,
    pointer_input_frame = 0,
    pointer_trigger_hand = nil,
    dpad_touch_previous = nil,
    dpad_touch_repairs = 0,
    vr_pointer_native_mouse_down = false,
    vr_pointer_native_mouse_presses = 0,
    vr_pointer_native_mouse_releases = 0,
    vr_pointer_native_mouse_failures = 0,
    vr_pointer_native_mouse_fallbacks = 0,
    vr_pointer_clicks = 0,
    vr_pointer_activations = 0,
    vr_pointer_rearms = 0,
    vr_pointer_panel_checks = 0,
    vr_pointer_panel_detections = 0,
    vr_pointer_next_panel_check = 0.0,
    vr_pointer_detected_panel = "none",
    vr_pointer_mode = "inactive",
    vr_pointer_world_target = nil,
    vr_pointer_world_target_name = "none",
    vr_pointer_world_scans = 0,
    vr_pointer_world_matches = 0,
    vr_pointer_world_arm_failures = 0,
    vr_pointer_session_arms = 0,
    vr_pointer_idle_tracking_disables = 0,
    vr_pointer_tracking_enabled = false,
    vr_pointer_world_next_scan = 0.0,
    vr_pointer_world_activation_scans = 0,
    vr_pointer_world_class = nil,
    vr_pointer_world_last_best = "none",
    vr_pointer_world_last_score = -999,
    vr_pointer_look_guarded = false,
    vr_pointer_look_was_ignored = false,
    vr_pointer_look_changed = false,
    vr_pointer_look_assertions = 0,
    vr_pointer_look_releases = 0,
    vr_pointer_look_release_still_ignored = 0,
    pc_overlay_active = false,
    pc_overlay_component = nil,
    pc_overlay_widget = nil,
    pc_overlay_activations = 0,
    pc_overlay_restores = 0,
    pc_overlay_failures = 0,
    pc_overlay_centered = false,
    pc_overlay_center_x = nil,
    pc_overlay_center_y = nil,
    pc_overlay_center_failures = 0,
    pc_overlay_slot_w = nil,
    pc_overlay_slot_h = nil,
    pc_overlay_base_w = nil,
    pc_overlay_base_h = nil,
    pc_overlay_effective_scale = 1.0,
    pc_overlay_size_source = "none",
    pc_look_axis_blocks = 0,
    pc_view_rotation_lock = nil,
    pc_view_rotation_lock_controller = nil,
    pc_view_rotation_lock_captures = 0,
    pc_view_rotation_lock_repairs = 0,
    pc_view_rotation_lock_failures = 0,
    respawn_click_pulses = 0,
    respawn_click_failures = 0,
    pc_overlay_original_scale_x = nil,
    pc_overlay_original_scale_y = nil,
    held_owner_hand = "RIGHT",
    living_ranged_active = false,
    living_pose_elapsed = 0.0,
    living_pose_root = nil,
    living_pose_lib = nil,
    living_pose_updates = 0,
    pc_cursor_x = nil,
    pc_cursor_y = nil,
    pc_thumb_x = 0,
    pc_thumb_y = 0,
    pc_cursor_updates = 0,
    -- PC discovery is armed by an observed world-interaction candidate (RB or X).
    -- Neither button is rebound: Abiotic still owns Use/chests/reload. The detector
    -- only watches a rising edge, then requires an actual OperatingSystem widget
    -- and rejects storage/inventory panels before activating the PC overlay.
    pc_use_arm_until = 0.0,
    pc_use_arms = 0,
    pc_use_any_down = false,
    pc_use_last_input = "none",
    default_snapshot = nil,
    settings = {
        -- Independent position-fit defaults. Applied through native tracking,
        -- never by changing the skeletal root or writing a world transform.
        -- V38.29.37 reset positions from the 20260927-200007 heartbeat.
        -- Stable pivot mode separates this fitting translation from wrist rotation.
        both_location = { X = 0.0, Y = 0.0, Z = 0.0 },
        left_location = { X = -2.620, Y = 33.080, Z = 30.440 },
        left_rotation = { Pitch = 178.0, Yaw = -107.0, Roll = 179.0 },
        -- Fresh independent offsets. They never feed mirrored_right_calibration,
        -- so opt-in live LEFT tuning cannot move or rebuild the RIGHT hand.
        live_left_hand_tuning = false,
        live_left_location_delta = { X = 0.0, Y = 0.0, Z = 0.0 },
        live_left_rotation_delta = { Pitch = 0.0, Yaw = 0.0, Roll = 0.0 },
        right_location_delta = { X = -11.920, Y = 18.560, Z = -0.360 },
        -- User-approved mirror from log(20260809-050537): RIGHT 382/-105/-177.
        right_rotation_delta = { Pitch = 204.0, Yaw = -212.0, Roll = 2.0 },
        -- V38.29.20 direct per-hand calibration. Existing saved mirror settings
        -- remain the migration source until the dedicated panel is first used.
        independent_hand_calibration = false,
        independent_left_location = nil,
        independent_right_location = nil,
        independent_left_rotation = nil,
        independent_right_rotation = nil,
        -- Final ranged values from known-good log(20260809-064106).
        ranged_location = { X = -0.2, Y = 0.4, Z = 0.1 },
        ranged_rotation = { Pitch = 0.0, Yaw = -180.0, Roll = 75.0 }, -- V148: Roll 75
        ranged_use_authored_orientation = false,
        ranged_authored_rotation_correction = { Pitch = 0.0, Yaw = 0.0, Roll = 0.0 },
        -- Final ordinary-melee values from known-good log(20260809-064106).
        melee_location = { X = -0.3, Y = 0.6, Z = 0.1 },
        melee_rotation = { Pitch = -67.0, Yaw = 85.0, Roll = -180.0 },
        -- Separate absolute transforms. They begin at the ordinary-melee
        -- baseline so V19 changes nothing until the user tunes that family.
        hatchet_location = { X = -0.3, Y = 1.4, Z = 0.1 },
        hatchet_rotation = { Pitch = -67.0, Yaw = 98.0, Roll = -180.0 },
        laser_katana_location = { X = 2.8, Y = 4.7, Z = 1.5 },
        laser_katana_rotation = { Pitch = -44.0, Yaw = 166.0, Roll = -159.0 },
        -- V19 intentionally never accepts FPArms world pose as a visual owner.
        native_outline_motion = false,
        -- 1=always show, 2=hide for ranged only, 3=hide for every held item.
        -- Mode 3 preserves V23.8.10's visible behavior until the user changes it.
        right_hand_visibility_mode = 3,
        haptics_enabled = true,
        haptics_intensity = 0.60,
        haptic_hold_enabled = true,
        haptic_use_enabled = true,
        aim_laser_enabled = true,
        native_reticle_scale = 3.0,
        -- 1=green, 2=red, 3=blue, 4=cyan, 5=yellow, 6=white.
        native_reticle_color = 1,
        -- Multiplies the selected tint only. 1.0 preserves V23.8.6 brightness;
        -- the public slider can raise it to 2.0 or darken it without changing
        -- opacity.
        native_reticle_brightness = 1.0,
        watch_location = { X = 0.0, Y = 0.0, Z = 0.0 },
        watch_rotation = { Pitch = 0.0, Yaw = 0.0, Roll = 0.0 },
        watch_face_location = { X = 0.0, Y = 0.0, Z = 0.0 },
        watch_face_rotation = { Pitch = 0.0, Yaw = 0.0, Roll = 0.0 },
        restore_right_a = true,
        floating_hotbar = false, -- V147: wrist hotbar off by default
        hotbar_hand = 1,
        hotbar_location = { X = -3.4, Y = 7.4, Z = -14.8 },
        hotbar_rotation = { Pitch = 17.0, Yaw = 89.0, Roll = -92.0 },
        hotbar_scale = 0.049,
        floating_health = false,
        health_hand = 1,
        health_location = { X = -6.1, Y = -1.0, Z = -3.4 },
        health_rotation = { Pitch = 11.0, Yaw = 94.0, Roll = -9.0 },
        health_scale = 0.0035,
        -- V23 gives the exact W_PlayerHUD_BodyDiagram its own new saved
        -- profile. This intentionally defaults on so an older saved V19/V22
        -- health=false value cannot leave the bottom-right body icon on the
        -- face HUD again.
        floating_body = true,
        body_hand = 1,
        body_location = { X = -9.0, Y = 14.9, Z = -37.1 },
        body_rotation = { Pitch = 163.0, Yaw = -93.0, Roll = 88.0 },
        body_scale = 0.072,
        floating_temperature = true,
        temperature_hand = 1,
        temperature_location = { X = 1.8, Y = 1.7, Z = 2.3 },
        temperature_rotation = { Pitch = 15.0, Yaw = 93.0, Roll = -91.0 },
        temperature_scale = 0.05,
        floating_ammo = true,
        ammo_hand = 2,
        -- Final single-player values immediately before the dedicated travel in
        -- log(20260809-015624).
        -- V318: the counter's real place on the RIGHT wrist (what the mod showed until the
        -- player pressed Reset: the reset values below were an old, nearly invisible set -
        -- scale 0.001 - "I reset it and its no longer on my right wrist")
        ammo_location = { X = -30.3, Y = 1.1, Z = 29.9 },
        ammo_rotation = { Pitch = -7.0, Yaw = 54.0, Roll = 116.0 },
        ammo_scale = 0.1,
        -- Extra gameplay HUD panels are separate live UserWidgets. Each starts
        -- with its own arm/wrist transform and can be returned to the normal
        -- head-following HUD by clearing its Enable checkbox. Full inventory,
        -- crafting, journal and settings menus are deliberately not detached.
        -- Interaction prompts are intentionally absent: the game owns them
        -- permanently in the native HUD and no UEVR wrist option exists.
        floating_notifications = true,
        notifications_hand = 1,
        notifications_location = { X = 46.3, Y = 2.8, Z = 6.8 },
        notifications_rotation = { Pitch = 18.0, Yaw = 94.0, Roll = -91.0 },
        -- User-approved V23.8.9 scale from log(20260819-155932).
        notifications_scale = 0.059,
        floating_recipe = true,
        recipe_hand = 1,
        recipe_location = { X = 31.8, Y = -0.4, Z = 4.5 },
        recipe_rotation = { Pitch = 17.0, Yaw = 89.0, Roll = -92.0 },
        recipe_scale = 0.026,
        floating_quest = true,
        quest_hand = 1,
        -- Verified pre-reset profile from log(20260819-161243), 09:11:11-09:12:01.
        quest_location = { X = 9.2, Y = 1.9, Z = -2.7 },
        quest_rotation = { Pitch = 17.0, Yaw = 89.0, Roll = -92.0 },
        -- User-approved V23.8.9 scale from log(20260819-155932).
        quest_scale = 0.048,
        floating_buffs = true,
        buffs_hand = 1,
        buffs_location = { X = 7.3, Y = 4.1, Z = -6.7 },
        buffs_rotation = { Pitch = 15.0, Yaw = 88.0, Roll = -93.0 },
        -- User-approved V23.8.9 scale from log(20260819-155932).
        buffs_scale = 0.049,
        floating_pinned_recipes = true,
        pinned_recipes_hand = 1,
        pinned_recipes_location = { X = 5.7, Y = 1.3, Z = -3.4 },
        pinned_recipes_rotation = { Pitch = 17.0, Yaw = 89.0, Roll = -92.0 },
        -- User-approved V23.8.9 scale from log(20260819-155932).
        pinned_recipes_scale = 0.053,
        -- V38.28.3: cooking/pot status stays game-owned in the normal head HUD.
        -- Only the native UMG RenderTransform is scaled; it is never wrist-mounted.
        native_cooking_scale = 1.00,
        floating_cooking = false,
        cooking_hand = 2,
        cooking_location = { X = 0.0, Y = -0.2, Z = 5.0 },
        cooking_rotation = { Pitch = -5.0, Yaw = 85.0, Roll = 78.0 },
        cooking_scale = 0.014,
        floating_chat = true,
        chat_hand = 1,
        chat_location = { X = 4.0, Y = -6.9, Z = 23.3 },
        chat_rotation = { Pitch = 17.0, Yaw = 89.0, Roll = -92.0 },
        chat_scale = 0.014,
        floating_subtitles = true,
        subtitles_hand = 1,
        subtitles_location = { X = 8.4, Y = 1.0, Z = -2.6 },
        subtitles_rotation = { Pitch = 18.0, Yaw = 85.0, Roll = -93.0 },
        subtitles_scale = 0.045,
        -- Hide always takes precedence over arm/wrist mounting. All choices
        -- are reversible and default off so V22's visible HUD is preserved.
        hide_hotbar = false,
        hide_body = false,
        hide_temperature = false,
        hide_ammo = false,
        hide_notifications = false,
        hide_recipe = false,
        hide_quest = false,
        hide_buffs = false,
        hide_pinned_recipes = false,
        hide_cooking = false,
        hide_chat = false,
        hide_subtitles = false,
        hide_condition_bars = false,
        hide_skill_popups = false,
        hide_warning_popups = false,
        hide_voice_indicators = false,
        hide_beta_watermark = false,
        hide_pinned_journals = false,
        hide_continence = false,
        -- Full-screen cold, fatigue, damage and condition vignettes are
        -- uncomfortable in stereo. The useful condition meters stay mounted.
        hide_screen_effects = true,
        -- The raw RIGHT controller drives both menu input and the enhanced
        -- native reticle. Full menus/remaining face HUD follow the headset.
        -- In-world computers alone may show a tiny surface cursor; no laser.
        vr_pointer_enabled = true,
        vr_pointer_hand = 2,
        vr_pointer_select = 1,
        hud_follows_view = true,
        hud_opacity = 1.0,
        pc_hud_scale = 2.30,
        controller_local_left = { X = 0, Y = 0, Z = 0 },
        controller_local_right = { X = 0, Y = 0, Z = 0 },
        -- Temporary editor-only frames are independent per HUD component.
        -- They are created/destroyed only when that component's checkbox or
        -- profile row changes; there is no tick, scan or visibility polling.
        wrist_preview_enabled = {
            hotbar = false,
            body = false,
            temperature = false,
            ammo = false,
            notifications = false,
            recipe = false,
            quest = false,
            buffs = false,
            pinned_recipes = false,
            cooking = false,
            chat = false,
            subtitles = false
        }
    }
}

hands.setAutoCreateHands(false)
hands.setAutoHandleInput(false)
pcall(function() hands.setLogLevel(LogLevel.Info) end)
pcall(function() controllers.setLogLevel(LogLevel.Info) end)

local function clone_value(value)
    if type(value) ~= "table" then return value end
    local result = {}
    for key, child in pairs(value) do result[key] = clone_value(child) end
    return result
end

-- Capture immutable built-in defaults before configui loads the user's saved
-- V19 values. Granular reset buttons must restore the proven baseline, not a
-- possibly mistuned value that happened to be saved at startup.
-- V65 Reset checkpoint: final wrist values from log(20261005-211956).
S.settings.hotbar_location={X=0.8,Y=-11.7,Z=4.4}
S.settings.hotbar_rotation={Pitch=-81.0,Yaw=90.0,Roll=-92.0}
S.settings.hotbar_scale=0.049
S.settings.hotbar_hand=1
S.settings.floating_hotbar=false -- V147: wrist hotbar off by default
S.settings.body_location={X=2.6,Y=2.3,Z=6.3}
S.settings.body_rotation={Pitch=-79.0,Yaw=90.0,Roll=-92.0}
S.settings.body_scale=0.061000000685453
S.settings.body_hand=1
S.settings.floating_body=true
S.settings.temperature_location={X=6.5,Y=5.0,Z=7.4}
S.settings.temperature_rotation={Pitch=-81.0,Yaw=90.0,Roll=-92.0}
S.settings.temperature_scale=0.057000000029802
S.settings.temperature_hand=1
S.settings.floating_temperature=true
S.settings.ammo_location={X=-30.3,Y=1.1,Z=29.9}
S.settings.ammo_rotation={Pitch=-7.0,Yaw=54.0,Roll=116.0}
S.settings.ammo_scale=0.10000000149012
S.settings.ammo_hand=2
S.settings.floating_ammo=true
S.settings.notifications_location={X=46.3,Y=2.8,Z=6.8}
S.settings.notifications_rotation={Pitch=-93.0,Yaw=94.0,Roll=-91.0}
S.settings.notifications_scale=0.059
S.settings.notifications_hand=1
S.settings.floating_notifications=true
S.settings.recipe_location={X=47.4,Y=-0.4,Z=4.5}
S.settings.recipe_rotation={Pitch=-79.0,Yaw=89.0,Roll=-92.0}
S.settings.recipe_scale=0.045
S.settings.recipe_hand=1
S.settings.floating_recipe=true
S.settings.quest_location={X=12.4,Y=4.1,Z=6.6}
S.settings.quest_rotation={Pitch=-78.0,Yaw=90.0,Roll=-91.0}
S.settings.quest_scale=0.048
S.settings.quest_hand=1
S.settings.floating_quest=true
S.settings.buffs_location={X=11.7,Y=6.2,Z=7.3}
S.settings.buffs_rotation={Pitch=-81.0,Yaw=90.0,Roll=-92.0}
S.settings.buffs_scale=0.042
S.settings.buffs_hand=1
S.settings.floating_buffs=true
S.settings.pinned_recipes_location={X=25.4,Y=6.3,Z=9.0}
S.settings.pinned_recipes_rotation={Pitch=-76.0,Yaw=89.0,Roll=-91.0}
S.settings.pinned_recipes_scale=0.053
S.settings.pinned_recipes_hand=1
S.settings.floating_pinned_recipes=true
S.settings.chat_location={X=-3.5,Y=8.5,Z=7.1}
S.settings.chat_rotation={Pitch=-86.0,Yaw=90.0,Roll=-92.0}
S.settings.chat_scale=0.028
S.settings.chat_hand=1
S.settings.floating_chat=true
S.settings.subtitles_location={X=14.3,Y=1.0,Z=-3.6}
S.settings.subtitles_rotation={Pitch=18.0,Yaw=85.0,Roll=-95.0}
S.settings.subtitles_scale=0.045
S.settings.subtitles_hand=1
S.settings.floating_subtitles=true
local FACTORY_DEFAULTS = clone_value(S.settings)

-- Only gameplay-sized HUD UserWidgets belong here. Full-screen inventory,
-- crafting, journal, settings, respawn and server menus remain in UEVR's
-- head-following UI layer so they stay readable and interactive.
local HUD_LAYER_DEFINITIONS = {
    body = {
        label = "BODY DAMAGE DIAGRAM",
        exact = { "w_playerhud_bodydiagram" },
        keywords = { "playerhud_bodydiagram", "bodydiagram" },
        reject = { "inventory", "entry", "slot", "tooltip" },
        draw_width = 640, draw_height = 360
    },
    temperature = {
        label = "COLD / HOT TEMPERATURE",
        exact = { "w_hud_temperaturebar" },
        keywords = { "temperature", "coldhot", "hotcold", "thermal", "thermometer" },
        reject = { "inventory", "entry", "slot", "tooltip" },
        draw_width = 520, draw_height = 220
    },
    ammo = {
        label = "AMMO COUNTER",
        exact = { "w_hud_ammocounter" },
        keywords = { "ammo", "ammunition", "magazine", "rounds" },
        reject = { "inventory", "entry", "slot", "tooltip" },
        draw_width = 520, draw_height = 220
    },
    notifications = {
        label = "POPUPS / NOTIFICATIONS",
        exact = { "w_uipopupoverlay" },
        keywords = { "popupoverlay", "notificationoverlay" },
        reject = { "menu", "yesno", "textinput", "pleasewait" },
        draw_width = 1100, draw_height = 600
    },
    recipe = {
        label = "RECIPE / UNLOCK ALERTS",
        exact = { "w_playerhud_recipevbox" },
        keywords = { "recipevbox", "recipealert", "unlockalert" },
        reject = { "pinned", "inventory", "entry" },
        draw_width = 900, draw_height = 600
    },
    quest = {
        label = "QUEST OBJECTIVES",
        exact = { "w_hud_questobjective" },
        keywords = { "questobjective", "objectivehud" },
        reject = { "entry" },
        draw_width = 900, draw_height = 600
    },
    buffs = {
        label = "BUFF / STATUS ICONS",
        exact = { "w_hud_buffbar" },
        keywords = { "buffbar", "statusbar" },
        reject = { "otherplayer", "entry", "icon" },
        draw_width = 900, draw_height = 280
    },
    pinned_recipes = {
        label = "PINNED RECIPES",
        exact = { "w_playerhud_pinnedrecipeslist", "pinnedrecipeslist" },
        keywords = { "pinnedrecipe" },
        reject = { "entry" },
        draw_width = 900, draw_height = 600
    },
    cooking = {
        label = "COOKING PROMPT",
        exact = { "w_cookingprompt" },
        keywords = { "cookingprompt" },
        reject = {},
        draw_width = 900, draw_height = 350
    },
    chat = {
        label = "TEXT CHAT",
        exact = { "w_textchatbox" },
        keywords = { "textchatbox", "chathud" },
        reject = { "entry" },
        draw_width = 1100, draw_height = 650
    },
    subtitles = {
        label = "SUBTITLES",
        exact = { "w_subtitlemanager" },
        keywords = { "subtitlemanager", "subtitlehud" },
        reject = { "entry" },
        draw_width = 1200, draw_height = 350
    }
}

local HUD_LAYER_ORDER = {
    "body", "temperature", "ammo", "notifications",
    "recipe", "quest", "buffs", "pinned_recipes", "chat", "subtitles"
}

local EXTRA_HUD_LAYER_ORDER = {
    "notifications", "recipe", "quest", "buffs",
    "pinned_recipes", "chat", "subtitles"
}

-- V23 can collapse every mountable panel plus several exact HUD-only classes
-- observed in Abiotic's live widget inventory. Matching is intentionally
-- narrow: inventory/crafting/container menus are never candidates here.
local HUD_HIDE_ORDER = {
    "hotbar", "body", "temperature", "ammo", "notifications",
    "recipe", "quest", "buffs", "pinned_recipes", "chat", "subtitles",
    "condition_bars", "skill_popups", "warning_popups", "voice_indicators",
    "beta_watermark", "pinned_journals", "continence", "screen_effects"
}

local HUD_HIDE_DEFINITIONS = {
    hotbar = {
        label = "HOTBAR",
        exact = { "w_playerhud_hotbar" },
        keywords = { "playerhud_hotbar", "quickbar" },
        reject = { "slot", "entry", "tooltip", "radial" }
    },
    condition_bars = {
        label = "HUNGER / THIRST / CONDITION BARS",
        exact = { "w_hud_playerconditionbar" },
        keywords = { "conditionbar_hunger", "conditionbar_thirst", "playerconditionbar" },
        reject = { "otherplayer", "inventory", "entry" }
    },
    skill_popups = {
        label = "SKILL XP / LEVEL-UP POPUPS",
        exact = { "w_skillxpgain", "w_hud_skillup" },
        keywords = { "skillxpgain", "hud_skillup" },
        reject = { "inventory", "entry" }
    },
    warning_popups = {
        label = "WARNINGS / AUTOSAVE / RADIO POPUPS",
        exact = { "w_playerhud_warningmessage", "w_autosavenotification", "w_radionotification" },
        keywords = { "warningmessage", "autosavenotification", "radionotification" },
        reject = { "settings", "entry" }
    },
    voice_indicators = {
        label = "VOICE / VOIP INDICATORS",
        exact = { "w_voipindicator", "w_voicechat_playerlist", "w_voicechat_player" },
        keywords = { "voipindicator", "voicechat_player" },
        reject = { "settings", "entry" }
    },
    beta_watermark = {
        label = "BETA WATERMARK",
        exact = { "w_betawatermark" }, keywords = { "betawatermark" }, reject = {}
    },
    pinned_journals = {
        label = "PINNED JOURNALS",
        exact = { "w_hud_pinnedjournals" }, keywords = { "pinnedjournals" }, reject = { "entry" }
    },
    continence = {
        label = "CONTINENCE MINIGAME HUD",
        exact = { "w_hud_continenceminigame" }, keywords = { "continenceminigame" }, reject = {}
    },
    screen_effects = {
        label = "VR SCREEN EFFECTS / VIGNETTES",
        exact = {
            "w_playerhud_screenfx", "w_hud_screenfx", "w_playerhud_conditioneffects",
            "w_playerhud_statuseffects", "w_playerhud_vignette", "w_hud_vignette"
        },
        keywords = {
            "screenfx", "screenoverlay", "screenvignette", "conditioneffects",
            "statuseffects", "conditionvignette", "statusvignette", "coldoverlay",
            "frostoverlay", "sleepoverlay", "sleepyoverlay", "fatigueoverlay",
            "drowsyoverlay", "damagevignette", "poisonvignette", "radiationvignette",
            "screen_fx", "screen_overlay", "screen_vignette", "condition_effect",
            "status_effect", "condition_vignette", "status_vignette", "cold_overlay",
            "frost_overlay", "sleep_overlay", "fatigue_overlay", "drowsy_overlay",
            "damage_vignette", "poison_vignette", "radiation_vignette",
            "coldscreen", "frostscreen", "sleepscreen", "fatiguescreen", "damagescreen"
        },
        reject = {
            "inventory", "craft", "popup", "notification", "tooltip", "keybind",
            "temperaturebar", "conditionbar", "buffbar", "indicator", "icon", "entry"
        }
    }
}

local WEAPON_PROFILE_FILE = "abiotic_vr_v21_exact_weapon_profiles.json"
-- Keep later additions behind one local namespace. UEVR's Lua compiler caps
-- active locals in the main chunk at 200; table fields preserve the features
-- while leaving enough compiler headroom for future maintenance.
local V234 = {
    WEAPON_TYPE_PROFILE_FILE = "abiotic_vr_v23_4_weapon_type_profiles.json",
    WEAPON_TYPE_TAGS = {
        { "crossbow", { "crossbow" } },
        { "shotgun", { "shotgun", "scattergun" } },
        { "revolver", { "revolver" } },
        { "smg", { "smg", "submachine", "machinepistol" } },
        { "pistol", { "pistol", "handgun" } },
        { "heavy_energy", { "heavylaser", "electrothrower" } },
        { "rifle", { "rifle", "carbine", "machinegun", "minigun" } }, -- V223: machine guns hold like rifles
        { "living_ranged", { "skink", "livingweapon", "living_weapon", "creaturegun", "creature_gun" } },
        { "spear", { "spear", "javelin", "lance" } },
        { "pickaxe", { "pickaxe", "miningpick" } },
        { "hatchet_axe", { "largehatchet", "large_hatchet", "greataxe", "great_axe", "handaxe", "hand_axe", "hatchet", "battleaxe", "fireaxe", "woodaxe", "axe" } },
        { "hammer", { "sledge", "hammer", "mallet" } },
        { "knife", { "knife", "dagger", "machete" } },
        { "tech_blade", { "laserkatana", "laser_katana", "hardlightsaber", "hardlight_saber", "hardlightblade", "hardlight_blade", "techsceptre", "techscepter", "laserblade", "laser_blade", "energysword", "energy_sword", "energyblade", "energy_blade" } },
        { "sword", { "katana", "sword", "sabre", "saber" } },
        { "baton_club", { "baton", "club", "nightstick", "pipe" } },
        { "crowbar", { "crowbar" } },
        { "wrench", { "wrench" } },
        { "drill", { "drill" } },
        -- Do not use a bare "bow" substring: SK_SoupBowl contains "bow" and
        -- previously polluted the automatic bow baseline in the supplied log.
        { "bow", { "compoundbow", "longbow", "shortbow" } },
        { "flashlight", { "flashlight", "torch" } },
        { "shield", { "shield" } }
    },
    V3827_WEAPON_DEFAULT_SOURCES = {
        pistol = "SkeletalMesh /Game/Models/Weapons/Ranged/LaserPistol/SK_EnergyPistol.SK_EnergyPistol",
        rifle = "SkeletalMesh /Game/Models/Weapons/Ranged/SniperRifle/SK_SniperRifle.SK_SniperRifle",
        smg = "SkeletalMesh /Game/Models/Weapons/Ranged/SMG/SK_SMG.SK_SMG",
        crossbow = "SkeletalMesh /Game/Models/Weapons/Ranged/OfficeCrossbow/SK_OfficeCrossbow_U1.SK_OfficeCrossbow_U1",
        spear = "StaticMesh /Game/Models/Weapons/Melee/TechSpear/SM_Weapon_Melee_TechSpear.SM_Weapon_Melee_TechSpear",
        drill = "StaticMesh /Game/Models/Items/Tools/SM_Drill_Labs.SM_Drill_Labs",
        shield = "StaticMesh /Game/Models/Weapons/Melee/KiteShield/SM_KiteShield.SM_KiteShield",
        heavy_energy = "SkeletalMesh /Game/Models/Weapons/Ranged/HeavyLaser/SK_HeavyLaser.SK_HeavyLaser"
    },
    V3827_WEAPON_EXACT_PROTECTED = {
        ["StaticMesh /Game/Models/Weapons/Melee/KiteShield/SM_KiteShield.SM_KiteShield"] = true,
        ["SkeletalMesh /Game/Models/Weapons/Ranged/HeavyLaser/SK_HeavyLaser.SK_HeavyLaser"] = true,
        ["SkeletalMesh /Game/Models/Weapons/Ranged/Electrothrower/SK_ElectroThrower.SK_ElectroThrower"] = true
    },
    CURSOR_PANEL_INCLUDE = { "inventory", "craft", "container", "storage", "loot",
        "journal", "statusmenu", "playerstatus", "vendor", "terminal",
        "research", "repair", "workbench", "pausemenu" },
    CURSOR_PANEL_REJECT = { "tooltip", "listentry", "listitem", "slot", "row",
        "hotbar", "quickbar", "playerhud_main", "message" }
}
_G.AbioticFactorVR_Core = V234

-- V38.29.7: read-only active held state for sibling modules. This avoids a
-- second weapon classifier/scan and lets Physical Actions consume the exact
-- fallback-detected weapon that the visual core already owns.
function V234.get_current_held_state()
    return {
        component=S.held_component,
        visual=S.held_visual,
        asset=S.held_asset,
        category=S.held_category or "none",
        family=S.held_family,
        contextual=S.held_contextual_descendant==true
    }
end

-- V38.12 authoritative RIGHT-hand resolver. The uevrlib lookup can temporarily
-- return nil after raw-tracking/lifecycle rebases even though the generated
-- PoseableMesh is still alive. Cache the exact component created by V23 and
-- reuse the already-trusted aim-reference parent before asking uevrlib again.
function V234.get_authoritative_right_hand()
    -- V38.13: use the exact access path that successfully exposed all 45/30 bones
    -- in V38.10. Do not gate the uevrlib hand behind getValid()/validate_object;
    -- this runtime can expose a fully writable PoseableMesh through the Lua wrapper
    -- even when that validation helper rejects it after a tracking rebase.
    local hand=nil
    pcall(function() hand=hands.getHandComponent(Handed.Right, "Arms") end)
    if hand~=nil and hand.GetNumBones~=nil and hand.SetBoneRotationByName~=nil then
        S.authoritative_right_hand=hand
        return hand,"uevrlib_direct"
    end
    local candidates={S.authoritative_right_hand,S.aim_reference_parent}
    for _,candidate in ipairs(candidates) do
        if candidate~=nil and candidate.GetNumBones~=nil and candidate.SetBoneRotationByName~=nil then
            S.authoritative_right_hand=candidate
            return candidate,(candidate==S.aim_reference_parent) and "aim_reference_parent" or "cached_created_hand"
        end
    end
    return nil,"unavailable"
end

-- V38.8 one-handed grip poses. Event-driven only: no FPArms animation copy,
-- no IK, and no per-frame finger loop. The authoritative uevrlib RIGHT hand
-- is already a PoseableMeshComponent in the user's runtime log, so this path
-- intentionally avoids the redundant validate_object gate that prevented V38.7
-- from ever reaching the bone API.
function V234.apply_grip_pose_to_resolved_hand(hand, style, hand_source, hand_side)
    local wanted=tostring(style or "open")
    local side=tostring(hand_side or "right");if side~="left" then side="right" end
    if hand==nil or hand.GetNumBones==nil or hand.SetBoneRotationByName==nil then
        V234.grip_pose_failures=(tonumber(V234.grip_pose_failures) or 0)+1
        V234.grip_pose_last_error=string.upper(side).." hand bone API unavailable"
        return false
    end
    -- V38.24: use the SAME parent-relative bone math as jbusfield animation.lua,
    -- but bypass its validate_object() gate. Our generated PoseableMesh has repeatedly
    -- proven writable after switch/vehicle rebases even when validate_object rejects
    -- the Lua wrapper. The old helper could therefore silently no-op while reporting
    -- a successful pcall, leaving the hand flat.
    if V234._kismet_math==nil then
        local km=nil;pcall(function() km=uevrUtils.find_default_instance("Class /Script/Engine.KismetMathLibrary") end)
        V234._kismet_math=km or false
    end
    local km=V234._kismet_math
    if km==false or km==nil then
        V234.grip_pose_failures=(tonumber(V234.grip_pose_failures) or 0)+1
        V234.grip_pose_last_error="KismetMathLibrary unavailable for local finger rotations"
        return false
    end
    local function btxt(b)
        local t=tostring(b or "");pcall(function() if b and b.to_string then t=tostring(b:to_string()) end end);return t
    end
    local function isfinger(n)
        n=string.lower(tostring(n or ""));return n:find("thumb",1,true) or n:find("index",1,true) or n:find("middle",1,true)
            or n:find("ring",1,true) or n:find("pinky",1,true) or n:find("little",1,true)
    end
    local function isside(n)
        n=string.lower(tostring(n or ""))
        if side=="left" then return n:find("left",1,true) or n:match("_l$") or n:match("^l_") end
        return n:find("right",1,true) or n:match("_r$") or n:match("^r_")
    end
    V234.grip_bone_metadata=V234.grip_bone_metadata or setmetatable({},{__mode="k"})
    local hand_cache=V234.grip_bone_metadata[hand] or {}
    V234.grip_bone_metadata[hand]=hand_cache
    local cached=hand_cache[side]
    local bones,count
    if cached then bones=cached.bones;count=cached.count else
        local all={};bones={};count=0
        pcall(function() count=tonumber(hand:GetNumBones()) or 0 end)
        for i=0,count-1 do
            local b=nil;pcall(function() b=hand:GetBoneName(i) end);local n=btxt(b)
            if isfinger(n) then
                local parent=nil;pcall(function() parent=hand:GetParentBone(b) end)
                all[#all+1]={bone=b,name=n,parent=parent}
            end
        end
        for _,e in ipairs(all) do if isside(e.name) then bones[#bones+1]=e end end
        if #bones<10 then bones=all end
        if #bones>=10 then hand_cache[side]={bones=bones,count=count} end
    end
    V234.grip_pose_bone_count=count;V234.grip_pose_finger_bones=#bones;V234.grip_pose_api_available=#bones>0
    V234.grip_pose_hand_source=tostring(hand_source or "resolved")
    if #bones==0 then V234.grip_pose_failures=(tonumber(V234.grip_pose_failures) or 0)+1;V234.grip_pose_last_error="no finger bones";return false end

    local function getlocal(component,bone)
        if component==nil or bone==nil or component.GetParentBone==nil or component.GetBoneTransformByName==nil then return nil,nil end
        local parent=nil;pcall(function() parent=component:GetParentBone(bone) end);if parent==nil then return nil,nil end
        local pt,wt=nil,nil
        pcall(function() pt=component:GetBoneTransformByName(parent,0);wt=component:GetBoneTransformByName(bone,0) end)
        if pt==nil or wt==nil then return nil,nil end
        local rr=nil
        pcall(function()
            local inv=km:InvertTransform(pt)
            local lt=km:ComposeTransforms(wt,inv)
            rr=km:TransformRotation(lt,uevrUtils.rotator(0,0,0))
        end)
        return rr,pt
    end
    local function ad(a,b)
        local d=((tonumber(a) or 0)-(tonumber(b) or 0)+180)%360-180;return math.abs(d)
    end
    V234.grip_pose_local_neutral=V234.grip_pose_local_neutral or {}
    local hk=tostring(hand);V234.grip_pose_local_neutral[hk]=V234.grip_pose_local_neutral[hk] or {}
    local neutral=V234.grip_pose_local_neutral[hk]
    for _,e in ipairs(bones) do
        local key=string.lower(e.name)
        if neutral[key]==nil then
            local rr=getlocal(hand,e.bone)
            if rr then neutral[key]={Pitch=tonumber(rr.Pitch) or 0,Yaw=tonumber(rr.Yaw) or 0,Roll=tonumber(rr.Roll) or 0} end
        end
    end
    local function setlocal(e,rr)
        local parent=e.parent;if parent==nil then return false end
        local pt=nil;pcall(function() pt=hand:GetBoneTransformByName(parent,0) end);if pt==nil then return false end
        local wrote=false
        pcall(function()
            local world_rot=km:TransformRotation(pt,uevrUtils.rotator(rr.Pitch,rr.Yaw,rr.Roll))
            hand:SetBoneRotationByName(e.bone,world_rot,0)
            wrote=true
        end)
        if not wrote then return false end
        -- Confirm the write through the same parent-relative transform. This prevents
        -- a validator/no-op path from being counted as a successful curl again.
        local verify=getlocal(hand,e.bone)
        if verify==nil then return false end
        return (ad(verify.Pitch,rr.Pitch)+ad(verify.Yaw,rr.Yaw)+ad(verify.Roll,rr.Roll))<18.0
    end
    if wanted=="open" then
        V234.grip_pose_needs_refine=false
        V234.grip_fallback_applied=nil
        local writes=0
        for _,e in ipairs(bones) do local n=neutral[string.lower(e.name)];if n and setlocal(e,n) then writes=writes+1 end end
        if writes>0 then V234.grip_pose_last="open";V234.grip_pose_last_error="none";V234.grip_pose_applies=(tonumber(V234.grip_pose_applies) or 0)+1;V234.grip_pose_strength_bones=writes;V234.grip_pose_native_donor="local_neutral";return true end
        V234.grip_pose_last_error="local neutral unavailable";return false
    end

    local shared=_G.AbioticFactorVR_V38
    local strength=math.max(0,math.min(1.5,type(shared)=="table" and tonumber(shared.grip_pose_strength) or 1.0))
    local reverse=(type(shared)=="table" and shared.grip_pose_reverse==true) and -1 or 1
    local function blend_angle(a,b,t)
        a=tonumber(a) or 0;b=tonumber(b) or 0
        local d=(b-a)%360;if d>180 then d=d-360 end
        return a+d*t
    end

    -- V58 donors are measured and cached in joint-local space. A flat equip
    -- frame never writes fingers or overwrites a verified curl. Root/wrist is
    -- untouched and no component-space reference socket is read on the VR hand.
    V234.grip_local_exact=V234.grip_local_exact or {}
    V234.grip_local_family=V234.grip_local_family or {}
    V234.grip_local_last=V234.grip_local_last or {}
    local exact_key=side.."|"..tostring(S.held_asset or "none").."|"..wanted
    local family_key=side.."|"..wanted
    local donor,motion,n,curled={},0,0,0
    -- V322 ("smg ... did not have correct grip pose"): every item takes its OWN grip from the
    -- game. Until V321 the first item of a kind drawn in a session (say the laser pistol) set
    -- the fingers for every other item of that kind (the SMG). The kind's grip is still what
    -- is shown for the moment it takes to read the item's own.
    local frozen=V234.grip_local_exact[exact_key]
    if not frozen and S.fp_arms and S.fp_arms.GetSocketTransform then
        V234.ensure_fp_arms_animation_tick()
        for _,e in ipairs(bones) do
            local key=string.lower(e.name)
            local base=neutral[key]
            if base then
                local ok,rr=pcall(function()
                    local parent=e.parent
                    local bt=S.fp_arms:GetSocketTransform(e.bone,2)
                    local pt=S.fp_arms:GetSocketTransform(parent,2)
                    local lt=km:ComposeTransforms(bt,km:InvertTransform(pt))
                    local q=lt.Rotation
                    return uevrUtils.rotatorFromQuat(q.X,q.Y,q.Z,q.W)
                end)
                if not ok then V234.grip_donor_sample_error=tostring(rr) end
                if ok and rr then
                    donor[key]={Pitch=tonumber(rr.Pitch) or 0,Yaw=tonumber(rr.Yaw) or 0,Roll=tonumber(rr.Roll) or 0}
                    local delta=ad(rr.Pitch,base.Pitch)+ad(rr.Yaw,base.Yaw)+ad(rr.Roll,base.Roll)
                    motion=motion+delta
                    if not key:find("thumb",1,true) and delta>=12 then curled=curled+1 end
                    n=n+1
                end
            end
        end
    end
    if not frozen then
        V234.grip_donor_joints=n;V234.grip_donor_total_motion=motion;V234.grip_donor_curled_joints=curled
        if n>=8 then V234.grip_donor_sample_error="none" end
    end
    local pose,origin,unsettled
    if frozen then
        pose=frozen;origin="static_weapon_style_grip"
    elseif n>=8 and motion>=n*8 and curled>=5 then
        -- V321 ("the hand should be 1 to 1 with the game"): the game's grip used to be kept
        -- from the FIRST look that showed curled fingers - often the middle of the game's
        -- equip animation, so the fingers kept for that kind of item were not the game's
        -- finished grip. It is kept now only once two looks in a row (0.1 s apart) agree,
        -- i.e. the game's hand has stopped moving. Until then the newest look is shown.
        local prev=V234.grip_donor_prev
        local still=false
        if prev and prev.key==exact_key then
            local diff=0
            for k,v in pairs(donor) do
                local p=prev.pose[k]
                if p then diff=diff+ad(v.Pitch,p.Pitch)+ad(v.Yaw,p.Yaw)+ad(v.Roll,p.Roll) end
            end
            still=diff<20
        end
        V234.grip_donor_prev={key=exact_key,pose=donor}
        pose=donor
        if still then
            origin="verified_joint_local_Abiotic_grip"
            V234.grip_local_exact[exact_key]=donor
            V234.grip_local_family[family_key]=donor
            V234.grip_local_last[hk]=donor
            V234.grip_pose_native_donor_hits=(tonumber(V234.grip_pose_native_donor_hits) or 0)+1
            V234.grip_donor_prev=nil
        else
            origin="Abiotic_grip_still_moving";unsettled=true
            V234.grip_pose_moving_looks=(tonumber(V234.grip_pose_moving_looks) or 0)+1
        end
    else
        pose=V234.grip_local_exact[exact_key] or V234.grip_local_family[family_key]
            or V234.grip_local_family[side.."|tool"] or V234.grip_local_family[side.."|pistol"]
            or V234.grip_local_family[side.."|longgun"]
            or V234.grip_local_last[hk]
        origin="cached_joint_local_grip_until_equip_settles"
    end
    if not pose then
        -- Keep the existing finger pose; an invalid donor must not open it.
        V234.grip_pose_last_error="awaiting_valid_Abiotic_FPArms_grip"
        return false
    end
    -- A fallback is already visible; retry only donor acquisition, not all
    -- fifteen finger setters/readbacks on every unsettled equip sample.
    local fallback=origin=="cached_joint_local_grip_until_equip_settles"
    local applied=V234.grip_fallback_applied
    if fallback and applied and applied.hand==hand and applied.pose==pose and applied.style==wanted then
        V234.grip_pose_needs_refine=true
        return true
    end
    local writes=0
    for _,e in ipairs(bones) do
        local key=string.lower(e.name);local target,base=pose[key],neutral[key]
        if target and base then
            local amount=strength*reverse
            local rr={Pitch=blend_angle(base.Pitch,target.Pitch,amount),
                Yaw=blend_angle(base.Yaw,target.Yaw,amount),Roll=blend_angle(base.Roll,target.Roll,amount)}
            if setlocal(e,rr) then writes=writes+1 end
        end
    end
    if writes>=8 and not fallback and not unsettled then V234.grip_local_last[hk]=pose end
    V234.grip_pose_strength_applied=strength
    V234.grip_pose_strength_bones=writes
    V234.grip_pose_native_donor=origin
    V234.grip_pose_last=wanted
    V234.grip_pose_needs_refine=fallback or unsettled==true
    V234.grip_fallback_applied=(fallback and writes>=8) and {hand=hand,pose=pose,style=wanted} or nil
    V234.grip_pose_last_error=writes>=8 and "none" or "joint_local_write_failed"
    V234.grip_pose_applies=(tonumber(V234.grip_pose_applies) or 0)+1
    return writes>=8
end


function V234.apply_one_hand_grip_pose(style)
    local wanted=tostring(style or "open")
    V234.grip_pose_pending=wanted
    V234.grip_pose_attempts=(tonumber(V234.grip_pose_attempts) or 0)+1
    local hand,hand_source=V234.get_authoritative_right_hand()
    local started=os.clock()
    local ok=V234.apply_grip_pose_to_resolved_hand(hand,wanted,hand_source)
    if V234.callback_cost then V234.callback_cost:add("grip",os.clock()-started) end
    return ok
end


-- V38.10 core-owned native hand pose resolution. This does not depend on the
-- behavior-profile companion receiving a secondary held event. Exact behavior
-- overrides are honored when available; otherwise we derive a safe category pose.
function V234.resolve_native_grip_pose(asset_name, category)
    if tostring(category or "none")=="none" then return "open" end
    local shared = _G.AbioticFactorVR_V38
    if type(shared) == "table" and type(shared.resolveGripPose) == "function" then
        local ok, value = pcall(shared.resolveGripPose, tostring(asset_name or ""), tostring(category or "none"))
        if ok and value ~= nil and tostring(value) ~= "auto" then return tostring(value) end
    end
    return V234.grip_style.resolve(asset_name,category)
end

function V234.arm_grip_pose_settle(style, reason)
    V234.grip_pose_pending = tostring(style or "open")
    V234.grip_pose_settle_remaining = 8
    V234.grip_pose_settle_elapsed = 0.0
    V234.grip_pose_settle_waits = 0
    V234.grip_pose_settle_reason = tostring(reason or "event")
    V234.grip_pose_settle_arms = (tonumber(V234.grip_pose_settle_arms) or 0) + 1
end

function V234.apply_core_owned_current_grip(asset_name, category, reason)
    local shared = _G.AbioticFactorVR_V38
    if type(shared) ~= "table" or shared.grip_pose_enabled ~= true then
        V234.grip_pose_last_error = "disabled"
        return false
    end
    local asset_key=tostring(asset_name or S.held_asset or "none")
    shared.grip_pose_strength=1.0
    shared.grip_pose_reverse=false
    local style = V234.resolve_native_grip_pose(asset_name, category)
    shared.current_grip_pose = style

    -- Item placement belongs only to the weapon transform profile.
    -- Automatic grip copies finger rotations; it cannot translate the wrist.
    V234.grip_align_fast=nil
    -- V38.24: show a grip immediately, then replace it with Abiotic's exact
    -- finger-local authored pose during a short equip-settle retry window.
    local has_item = tostring(category or "none") ~= "none"
    local ok = false
    if has_item then
        V234.grip_pose_pending=style;V234.grip_pose_settle_remaining=0
        local pok,pres=pcall(V234.apply_one_hand_grip_pose,style);ok=pok and pres==true
        if not pok then
            V234.grip_pose_last_error="grip_callback_exception:"..tostring(pres)
            if V234.grip_pose_last_exception~=tostring(pres) then
                V234.grip_pose_last_exception=tostring(pres)
                log("GRIP APPLY FAILED: "..tostring(pres))
            end
        end
        V234.authored_finger_retry_remaining=(ok and not V234.grip_pose_needs_refine) and 0 or 15;V234.authored_finger_retry_elapsed=0
        V234.authored_finger_retry_asset=asset_key
        if ok then V234.restore_fp_arms_animation_tick() end
        V234.native_hand_anim_burst_remaining=0
    else
        V234.authored_finger_retry_remaining=0;V234.authored_finger_retry_asset=nil
        V234.arm_grip_pose_settle("open", reason or "held_release")
        ok = V234.apply_one_hand_grip_pose("open")
    end

    pcall(function() V234.capture_right_wrist_rotation_guard("core_grip_apply") end)
    return ok == true
end


-- Compatibility calls deliberately cannot alter the wrist/root skeleton.

function V234.find_right_wrist_bone(hand)
    if hand==nil or hand.GetNumBones==nil then return nil end
    local count=0;pcall(function() count=tonumber(hand:GetNumBones()) or 0 end)
    local fallback=nil
    for i=0,math.max(0,count-1) do
        local b=nil;pcall(function() b=hand:GetBoneName(i) end)
        local n=tostring(b or "");pcall(function() if b and b.to_string then n=tostring(b:to_string()) end end)
        local l=string.lower(n);if i==0 then fallback=b end
        if (string.find(l,"hand_r",1,true) or string.find(l,"r_hand",1,true) or string.find(l,"wrist_r",1,true))
            and not string.find(l,"index",1,true) and not string.find(l,"thumb",1,true)
            and not string.find(l,"middle",1,true) and not string.find(l,"ring",1,true)
            and not string.find(l,"pinky",1,true) and not string.find(l,"little",1,true) then return b end
    end
    return fallback
end

function V234.capture_right_wrist_rotation_guard(reason)
    if tostring(S.held_category or "none")=="none" then V234.right_wrist_guard=nil;return false end
    local hand=select(1,V234.get_authoritative_right_hand());if hand==nil then return false end
    local bone=V234.find_right_wrist_bone(hand);if bone==nil then return false end
    local r=nil;pcall(function() r=hand:GetBoneRotationByName(bone,1) end);if r==nil then return false end
    V234.right_wrist_guard={hand=hand,hand_key=tostring(hand),bone=bone,asset=tostring(S.held_asset or "none"),
        Pitch=tonumber(r.Pitch) or 0,Yaw=tonumber(r.Yaw) or 0,Roll=tonumber(r.Roll) or 0,reason=tostring(reason or "equip")}
    return true
end

function V234.wrapped_angle_delta(a,b)
    local d=((tonumber(a) or 0)-(tonumber(b) or 0)+180.0)%360.0-180.0
    return math.abs(d)
end

function V234.validate_right_wrist_rotation_guard()
    if tostring(S.held_category or "none")=="none" or S.transition_active then return true end
    local g=V234.right_wrist_guard
    if type(g)~="table" or tostring(g.asset or "none")~=tostring(S.held_asset or "none") then
        return V234.capture_right_wrist_rotation_guard("watchdog_recapture")
    end
    if g.hand==nil or tostring(g.hand)~=tostring(g.hand_key) then
        V234.right_wrist_guard_failures=(tonumber(V234.right_wrist_guard_failures) or 0)+1
        V234.right_wrist_guard=nil;return false
    end
    local r=nil;pcall(function() r=g.hand:GetBoneRotationByName(g.bone,1) end)
    if r==nil then V234.right_wrist_guard_failures=(tonumber(V234.right_wrist_guard_failures) or 0)+1;return false end
    V234.right_wrist_guard_checks=(tonumber(V234.right_wrist_guard_checks) or 0)+1
    local dp=V234.wrapped_angle_delta(r.Pitch,g.Pitch);local dy=V234.wrapped_angle_delta(r.Yaw,g.Yaw);local dr=V234.wrapped_angle_delta(r.Roll,g.Roll)
    local delta=math.sqrt(dp*dp+dy*dy+dr*dr);V234.right_wrist_guard_last_delta=delta
    if delta>15.0 then
        local target=uevrUtils.rotator(g.Pitch,g.Yaw,g.Roll)
        local ok=pcall(function() g.hand:SetBoneRotationByName(g.bone,target,1) end)
        if ok then
            V234.right_wrist_guard_repairs=(tonumber(V234.right_wrist_guard_repairs) or 0)+1
            -- Public-release logging throttle: a problematic animated item can
            -- legitimately require repeated 10 Hz wrist repairs. Keep the guard,
            -- but do not turn those repairs into a disk-I/O/log-spam loop.
            local now=os.clock();local asset=tostring(S.held_asset)
            if S.right_wrist_guard_log_asset~=asset or now>=(tonumber(S.right_wrist_guard_next_log) or 0) then
                S.right_wrist_guard_log_asset=asset;S.right_wrist_guard_next_log=now+5.0
                log("RIGHT WRIST GUARD: repaired unexpected local rotation drift | asset="..asset.." | delta_deg="..string.format("%.1f",delta).." | repeated_logs_throttled=5s")
            end
            return false
        end
        V234.right_wrist_guard_failures=(tonumber(V234.right_wrist_guard_failures) or 0)+1
    end
    return true
end

function V234.invalidate_auto_weapon_grip() return false end


function V234.ensure_fp_arms_animation_tick()
    if S.fp_arms==nil then return false end
    local key=tostring(S.fp_arms)
    if type(V234.native_hand_anim_fp_state)=="table" and V234.native_hand_anim_fp_state.key==key then return true end
    V234.restore_fp_arms_animation_tick()
    local state={key=key,mesh=S.fp_arms,visibility_tick=nil,tick_enabled=nil}
    pcall(function() state.visibility_tick=S.fp_arms.VisibilityBasedAnimTickOption end)
    pcall(function() state.tick_enabled=S.fp_arms:IsComponentTickEnabled() end)
    -- UE5 EVisibilityBasedAnimTickOption value 0 is AlwaysTickPoseAndRefreshBones.
    -- We do not make FPArms visible; this only ensures its authored hand pose stays
    -- current while it serves as jbusfield's animation source.
    pcall(function() S.fp_arms.VisibilityBasedAnimTickOption=0 end)
    pcall(function() S.fp_arms:SetComponentTickEnabled(true) end)
    V234.native_hand_anim_fp_state=state
    V234.native_hand_anim_fp_tick_forces=(tonumber(V234.native_hand_anim_fp_tick_forces) or 0)+1
    return true
end

function V234.restore_fp_arms_animation_tick()
    -- V254: the runtime is reading the game's left-hand hold from these arms: they keep animating
    if os.clock()<(tonumber(V234.fp_tick_hold_until) or 0) then return end
    local state=V234.native_hand_anim_fp_state
    if type(state)~="table" or state.mesh==nil then V234.native_hand_anim_fp_state=nil;return end
    pcall(function() if state.visibility_tick~=nil then state.mesh.VisibilityBasedAnimTickOption=state.visibility_tick end end)
    pcall(function() if state.tick_enabled~=nil then state.mesh:SetComponentTickEnabled(state.tick_enabled==true) end end)
    V234.native_hand_anim_fp_state=nil
    V234.native_hand_anim_fp_tick_restores=(tonumber(V234.native_hand_anim_fp_tick_restores) or 0)+1
end

function V234._is_finger_bone_name(name)
    local l=string.lower(tostring(name or ""))
    return string.find(l,"thumb",1,true)~=nil or string.find(l,"index",1,true)~=nil
        or string.find(l,"middle",1,true)~=nil or string.find(l,"ring",1,true)~=nil
        or string.find(l,"pinky",1,true)~=nil or string.find(l,"little",1,true)~=nil
end

function V234._is_right_bone_name(name)
    local l=string.lower(tostring(name or ""))
    return string.find(l,"right",1,true)~=nil or string.match(l,"_r$")~=nil
        or string.match(l,"%.r$")~=nil or string.match(l,"%-r$")~=nil
        or string.match(l,"^r_")~=nil
end

-- V38.18: Abiotic FPArms is now a bounded POSE DONOR, never the persistent
-- owner of the visible VR hand. Only RIGHT-finger rotations are transferred.
-- The generated jbusfield hand root/wrist/controller transform is untouched.
function V234.sample_right_finger_rotations_from_game_pose()
    if tostring(S.held_category or "none")=="none" then return false end
    local hand,source=V234.get_authoritative_right_hand();if hand==nil then V234.native_hand_anim_last_error="RIGHT_hand_unavailable";return false end
    V234.ensure_fp_arms_animation_tick()
    V234.native_hand_anim_attempts=(tonumber(V234.native_hand_anim_attempts) or 0)+1
    local style=V234.resolve_native_grip_pose(S.held_asset,S.held_category)
    local started=os.clock()
    local ok,res=pcall(V234.apply_grip_pose_to_resolved_hand,hand,style,"FPArms_local_donor","right")
    if V234.callback_cost then V234.callback_cost:add("grip",os.clock()-started) end
    if ok and res==true then
        V234.native_hand_anim_updates=(tonumber(V234.native_hand_anim_updates) or 0)+1
        V234.native_hand_anim_last_error="none"
        return true
    end
    V234.native_hand_anim_failures=(tonumber(V234.native_hand_anim_failures) or 0)+1
    V234.native_hand_anim_last_error=ok and tostring(V234.grip_pose_last_error or "local_donor_failed") or ("callback_exception:"..tostring(res))
    return false
end

function V234.request_ranged_hand_pose_burst(reason,_frames)
    V234.native_hand_anim_burst_remaining=0
    V234.native_hand_anim_last_blocked_reason=tostring(reason or "action")
    return true
end


-- V38.18 rotation-only melee animation layer. The approved 224607 aim/profile
-- remains the base. Only the authored FPArms r_gun ROTATION DELTA is blended
-- onto the local weapon proxy during a bounded strike window.
function V234.capture_melee_animation_baseline()
    if tostring(S.held_category or "none")~="melee" or S.fp_arms==nil or uevrUtils.getValid(S.held_visual)==nil then return false end
    if S.fp_arms.GetSocketTransform==nil then return false end
    local t=nil;pcall(function() t=S.fp_arms:GetSocketTransform(uevrUtils.fname_from_string("r_gun"),2) end)
    local q=t and t.Rotation or nil
    if q==nil then return false end
    local sr=nil;pcall(function() sr=uevrUtils.rotatorFromQuat(q.X,q.Y,q.Z,q.W) end)
    local pr=nil;pcall(function() pr=S.held_visual.RelativeRotation end)
    if sr==nil or pr==nil then return false end
    V234.melee_anim_key=tostring(S.held_asset or "none").."|"..tostring(S.held_component).."|"..tostring(S.held_visual)
    V234.melee_anim_source_base={Pitch=tonumber(sr.Pitch) or 0,Yaw=tonumber(sr.Yaw) or 0,Roll=tonumber(sr.Roll) or 0}
    V234.melee_anim_proxy_base={Pitch=tonumber(pr.Pitch) or 0,Yaw=tonumber(pr.Yaw) or 0,Roll=tonumber(pr.Roll) or 0}
    V234.melee_anim_captures=(tonumber(V234.melee_anim_captures) or 0)+1
    V234.melee_anim_last_error="none"
    return true
end

function V234.request_melee_weapon_animation(reason,frames)
    if reason~="manual_RIGHT_trigger" then return false end
    if tostring(S.held_category or "none")~="melee" then return false end
    local key=tostring(S.held_asset or "none").."|"..tostring(S.held_component).."|"..tostring(S.held_visual)
    if V234.melee_anim_key~=key and not V234.capture_melee_animation_baseline() then return false end
    V234.melee_anim_burst_remaining=math.max(tonumber(V234.melee_anim_burst_remaining) or 0,
        math.max(1,math.min(32,tonumber(frames) or 20)))
    V234.melee_anim_reason=tostring(reason or "strike")
    V234.melee_anim_requests=(tonumber(V234.melee_anim_requests) or 0)+1
    return true
end

function V234.update_melee_weapon_animation_layer()
    if (tonumber(V234.melee_anim_burst_remaining) or 0)<=0 then return false end
    if tostring(S.held_category or "none")~="melee" or S.fp_arms==nil or uevrUtils.getValid(S.held_visual)==nil then
        V234.melee_anim_burst_remaining=0
        return false
    end
    V234.ensure_fp_arms_animation_tick()
    local key=tostring(S.held_asset or "none").."|"..tostring(S.held_component).."|"..tostring(S.held_visual)
    if V234.melee_anim_key~=key and not V234.capture_melee_animation_baseline() then
        V234.melee_anim_burst_remaining=0
        return false
    end
    local t=nil;pcall(function() t=S.fp_arms:GetSocketTransform(uevrUtils.fname_from_string("r_gun"),2) end)
    local q=t and t.Rotation or nil
    if q==nil then return false end
    local r=nil;pcall(function() r=uevrUtils.rotatorFromQuat(q.X,q.Y,q.Z,q.W) end)
    if r==nil then return false end
    local b=V234.melee_anim_source_base;local p=V234.melee_anim_proxy_base
    if type(b)~="table" or type(p)~="table" then return false end
    local function ad(a0,b0)
        local d=(tonumber(a0) or 0)-(tonumber(b0) or 0)
        if d~=d or d>1e6 or d<-1e6 then d=0 else d=(d+180)%360-180 end -- V333: no loop (a broken reading would never end it)
        return d
    end
    local dp,dy,dr=ad(r.Pitch,b.Pitch),ad(r.Yaw,b.Yaw),ad(r.Roll,b.Roll)
    local mag=math.sqrt(dp*dp+dy*dy+dr*dr)
    local scale=0.65
    if mag>75.0 and mag>0.001 then scale=scale*(75.0/mag) end
    local target={Pitch=(p.Pitch or 0)+dp*scale,Yaw=(p.Yaw or 0)+dy*scale,Roll=(p.Roll or 0)+dr*scale}
    local ok=pcall(function() uevrUtils.set_component_relative_rotation(S.held_visual,target) end)
    if ok then V234.melee_anim_rotation_writes=(tonumber(V234.melee_anim_rotation_writes) or 0)+1 end
    V234.melee_anim_burst_remaining=math.max(0,(tonumber(V234.melee_anim_burst_remaining) or 0)-1)
    if V234.melee_anim_burst_remaining<=0 then
        pcall(function() uevrUtils.set_component_relative_rotation(S.held_visual,p) end)
        V234.melee_anim_restores=(tonumber(V234.melee_anim_restores) or 0)+1
    end
    return ok
end

if type(_G.AbioticFactorVR_V38)~="table" then _G.AbioticFactorVR_V38={} end
_G.AbioticFactorVR_V38.requestMeleeWeaponAnimation=function(reason,frames) return V234.request_melee_weapon_animation(reason,frames) end

local refresh_weapon_profile_editor

local function family_weapon_defaults(category, family)
    if category == "ranged" then
        return clone_value(S.settings.ranged_location), clone_value(S.settings.ranged_rotation), "ranged"
    end
    if family == "hatchet_axe_manual" then
        return clone_value(S.settings.hatchet_location), clone_value(S.settings.hatchet_rotation), "hatchet_axe"
    end
    if family == "laser_katana_manual" then
        return clone_value(S.settings.laser_katana_location), clone_value(S.settings.laser_katana_rotation), "laser_katana"
    end
    return clone_value(S.settings.melee_location), clone_value(S.settings.melee_rotation), "normal_melee"
end

local function load_weapon_profiles()
    if S.weapon_profiles_loaded then return end
    S.weapon_profiles_loaded = true
    local ok, loaded = pcall(function() return json.load_file(WEAPON_PROFILE_FILE) end)
    if ok and type(loaded) == "table" then
        S.weapon_profiles = loaded
        local stale=V234.profile_provenance and V234.profile_provenance.find(loaded) or {}
        if #stale>0 then
            local archive="abiotic_vr_v38_29_69_legacy_inherited_exact_archive.json"
            local exists=io.open(archive,"rb");local backed=exists~=nil
            if exists then exists:close() else
                local success,result=pcall(json.dump_file,archive,loaded,4);backed=success and result~=false
            end
            if backed then
                V234.profile_provenance.retire(loaded,stale)
                V234.queue_profile_save(WEAPON_PROFILE_FILE,loaded)
                log("POST-HAND-FIX PROFILE CLEANUP: retired inherited exact locks="..#stale.." | full_original_archive="..archive.." | copied/marked/recent_category_fits=preserved")
            else log("POST-HAND-FIX PROFILE CLEANUP skipped: original archive could not be saved") end
        end
    end
end

function V234.load_weapon_type_profiles()
    if S.weapon_type_profiles_loaded then return end
    S.weapon_type_profiles_loaded = true
    local ok, loaded = pcall(function() return json.load_file(V234.WEAPON_TYPE_PROFILE_FILE) end)
    if ok and type(loaded) == "table" then
        local canonical={}
        local names={};for tag in pairs(loaded) do names[#names+1]=tag end;table.sort(names)
        for _,tag in ipairs(names) do
            local fit=loaded[tag]
            if type(fit)=="table" and (V234.profile_catalog.known[tag] or tag=="held_item" or tag=="item_food" or V234.profile_catalog.asset_tag(fit.source_asset)) then
                local source=S.weapon_profiles[fit.source_asset]
                local trusted=not (type(source)=="table" and source.v382969_inherited_cleanup==true)
                local newtag=V234.profile_catalog.canonical(tag,fit.source_asset)
                if trusted and (not canonical[newtag] or tag==newtag) then canonical[newtag]=clone_value(fit);canonical[newtag].tag=newtag end
            end
        end
        local archive="abiotic_vr_v38_29_69_legacy_type_archive.json"
        local exists=io.open(archive,"rb");if exists then exists:close() else pcall(json.dump_file,archive,loaded,4) end
        loaded=canonical
        S.weapon_type_profiles = loaded
        V234.queue_profile_save(V234.WEAPON_TYPE_PROFILE_FILE,loaded)
        local bow_profile = loaded.bow
        local bow_source = string.lower(tostring(type(bow_profile) == "table"
            and bow_profile.source_asset or ""))
        if string.find(bow_source, "soupbowl", 1, true) then
            -- V23.4's substring matcher treated "bowl" as "bow". Remove only
            -- that invalid automatic baseline; the Soup Bowl exact profile and
            -- every other saved exact/type profile remain untouched.
            loaded.bow = nil
            pcall(function()
                json.dump_file(V234.WEAPON_TYPE_PROFILE_FILE, loaded, 4)
            end)
            log("WEAPON TYPE PROFILE: removed invalid Soup Bowl -> BOW automatic baseline")
        end
    end
end

function V234.queue_profile_save(path,value)
    if V234.profile_save_queue then return V234.profile_save_queue:put(path,value) end
    local ok,result=pcall(json.dump_file,path,value,4)
    if not ok or result==false then log("PROFILE SAVE FAILED: "..path.." | "..tostring(result)) end
    return ok and result~=false
end

local function save_weapon_profiles()
    return V234.queue_profile_save(WEAPON_PROFILE_FILE,S.weapon_profiles)
end

function V234.save_weapon_type_profiles()
    return V234.queue_profile_save(V234.WEAPON_TYPE_PROFILE_FILE,S.weapon_type_profiles)
end

local function exact_weapon_key(asset_name)
    local value = tostring(asset_name or "")
    if value == "" or value == "nil" then return nil end
    return value
end

-- V38.28.5 public RC2: generic world pickups are a first-class held-item family.
-- This runs BEFORE weapon token matching so a clipboard/resource/food mesh cannot
-- inherit a melee/tool transform just because the game reports its gameplay
-- category that way. Real tools and all /Models/Weapons/ assets stay excluded.
-- V223: a machine gun from another mod (JotunLMG). "lmg" only counts inside a
-- weapons folder: the letters also sit inside ordinary names.
function V234.v223_machine_gun(lower)
    lower=tostring(lower or "")
    if string.find(lower,"machinegun",1,true) or string.find(lower,"machine_gun",1,true) or string.find(lower,"minigun",1,true) then return true end
    return string.find(lower,"/weapons/",1,true)~=nil and string.find(lower,"/weapons/melee/",1,true)==nil and string.find(lower,"lmg",1,true)~=nil
end
function V234.is_generic_held_item_asset(asset_name)
    local raw=string.lower(tostring(asset_name or ""))
    if raw=="" or raw=="nil" then return false end
    if string.find(raw,"/models/weapons/",1,true) then return false end
    local excluded={
        "/models/items/tools/","drill","flashlight","screwdriver","wrench",
        "hammer","crowbar","scanner","teleporter","vacuum","repairtool"
    }
    for _,token in ipairs(excluded) do
        if string.find(raw,token,1,true) then return false end
    end
    if string.find(raw,"/models/items/",1,true)
        or string.find(raw,"/models/food/",1,true)
        or string.find(raw,"/models/consum",1,true)
        or string.find(raw,"/food/",1,true) then
        return true
    end
    local names={
        "salt","drumstick","potion","flask","rawfood","raw_food","consumable",
        "ingredient","crafting","component","resource","material","chips","chipbag",
        "corn","snack","ration","drink","soda","bottle","jar","canned","can_",
        "_can","tin","meat","vegetable","fruit"
    }
    for _,token in ipairs(names) do
        if string.find(raw,token,1,true) then return true end
    end
    return false
end

-- V38.29.16: ordinary carried objects are grouped by PHYSICAL form, not just
-- the broad gameplay "held_item" bucket. The categories below intentionally
-- describe how something sits in a hand. Exact/manual profiles remain highest
-- priority; these tags are only safe defaults for same-form items.
function V234.held_item_category_tag(asset_name, category)
    local raw=string.lower(tostring(asset_name or ""))
    local cat=string.lower(tostring(category or ""))
    if cat=="ranged" or cat=="shield" or cat=="melee" then return nil end
    if string.find(raw,"/models/weapons/",1,true) then return nil end

    local function has(token) return string.find(raw,token,1,true)~=nil end
    -- A few usable objects live under /Items/Tools/ but behave visually like
    -- ordinary carried objects. Keep this allow-list narrow so fishing rods,
    -- drills and actual tools retain their existing tool/weapon type logic.
    local known_hand_object = has("baitcontainer") or has("binocular")
        or has("clipboard") or has("foglantern") or has("lantern")
        or has("sm_cpu") or has("quantumglass") or has("lodestone")
        or has("heartofcorruption") or has("sm_essence")
    local is_held=(cat=="held_item") or V234.is_generic_held_item_asset(asset_name)
        or has("/models/characters/armor/") or has("/models/characters/npcs/")
        or has("/models/environment/") or known_hand_object
    if not is_held then return nil end

    -- Resolve wearables before cases so BucketHat can never become ITEM_CASE.
    if has("helmet") or has("hat") or has("nvg") or has("goggle") or has("mask") or has("crown") then
        return "item_headwear"
    end
    if has("/backpacks/") or has("backpack") or has("jetpack") or has("jumpack")
        or has("jumppack") or has("ammo_pack") or has("ammopack") then
        return "item_pack"
    end
    if has("/characters/armor/") then
        if has("glove") or has("_arms") or has("_legs") or has("boots") or has("sleeve") then
            return "item_wearable_limb"
        end
        return "item_wearable_body"
    end

    -- Cookware gets its own physical forms. In V38.29.15 a FryingPan could seed
    -- every food item simply because it lived under /Food/Cooking/.
    if has("cookingpot") or has("cookpot") or has("stockpot") or has("_pot_")
        or has("_pot.") then return "item_cookware_pot" end
    if has("fryingpan") or has("frying_pan") or has("skillet") or has("saucepan")
        or has("_pan_") or has("_pan.") then return "item_cookware_pan" end

    if has("clipboard") or has("notebook") or has("manual") or has("document")
        or has("paper_") or has("_paper") or has("book_") or has("_book") then
        return "item_document"
    end
    if has("binocular") or has("monocular") or has("scope_viewer") then return "item_optic" end
    if has("foglantern") or has("lantern") or has("handlamp") or has("hand_lamp") then
        return "item_light"
    end

    -- Small electronic components should not inherit the pose of a walkie-talkie
    -- or battery charger just because all three share /Items/Electronics/.
    if has("sm_cpu") or has("processor") or has("circuit") or has("microchip")
        or has("motherboard") or has("pcb_") or has("_pcb") then
        return "item_electronic_component"
    end
    -- Unusual solid artifacts/chunks share a more central palm presentation than
    -- normal electronics/resources.
    if has("heartofcorruption") or has("quantumglass") or has("lodestone")
        or has("sm_essence") or has("artifact") then return "item_artifact" end

    if has("trinket") or has("petrock") or has("spuddy") or has("doll") then
        return "item_trinket"
    end

    -- Container subtypes are split by shape. This lets a mug, bottle and bait box
    -- each inherit a sensible first-hold pose instead of one broad container seed.
    if has("mug") or has("teacup") or has("coffee_cup") or has("_cup_") or has("_cup.") then
        return "item_cup"
    end
    if has("bottle") or has("flask") or has("fishoil") then return "item_bottle" end
    if has("soda") or has("canned") or has("can_") or has("_can") or has("tin_") or has("_tin") then
        return "item_can"
    end
    if has("baitcontainer") or has("smallcontainer") or has("small_container")
        or has("jar_") or has("_jar") then return "item_small_container" end

    -- Large hand-carried cases/buckets/boxes. Headwear was already resolved above,
    -- so the word bucket can safely identify a real bucket here.
    if has("suitcase") or has("briefcase") or has("toolbox") or has("lunchbox")
        or has("bucket") or has("crate") or has("case_") or has("_case") then
        return "item_case"
    end

    if has("/items/fish/") or has("_fish.") or has("_fish_") then return "item_fish" end
    if has("maki") or has("sushi") or has("antemaki") then return "item_food_small" end
    if has("salad") or has("soup") or has("stew") or has("food_bowl") then return "item_food_bowl" end
    if has("chips") or has("chipbag") or has("snack") or has("ration") or has("packet") then
        return "item_food_packaged"
    end
    if has("ingredient") or has("sm_salt") or has("spice") or has("flour")
        or has("sugar") or has("powder") then return "item_ingredient" end
    if has("meat") or has("vegetable") or has("fruit") or has("corn") or has("drumstick") then
        return "item_food_raw"
    end
    if has("/food/") or has("/models/food/") then return "item_food" end

    if has("/healing/") or has("bandage") or has("syringe") or has("inject")
        or has("medical") or has("medkit") or has("firstaid") then return "item_medical" end

    if has("/electronics/") or has("walkie") or has("battery") or has("charger")
        or has("receptor") or has("transformer") or has("tramkey")
        or has("shoulder_light") or has("flashlight") or has("flash_light") then
        return "item_electronic"
    end

    if has("skull") or has("/gibs/") or has("_gib") or has("gib_") then
        return "item_creature_part"
    end
    if has("/characters/npcs/") then return "item_creature" end

    if has("woodplank") or has("plank") or has("steelcable") or has("cable")
        or has("chains") or has("chain_") then return "item_long_material" end
    if has("/items/nodes/") or has("crystal") or has("resource") or has("material")
        or has("component") then return "item_resource" end

    if has("/models/items/") or cat=="held_item" or has("/models/environment/") then
        return "item_misc"
    end
    return nil
end

function V234.is_item_type_tag(tag)
    return string.sub(string.lower(tostring(tag or "")),1,5)=="item_"
end

function V234.weapon_type_tag_from_asset(asset_name, category, family)
    local special=V234.profile_catalog.asset_tag(asset_name);if special then return special end
    local item_tag=V234.held_item_category_tag(asset_name,category)
    if item_tag~=nil then return V234.profile_catalog.canonical(item_tag,asset_name) end
    -- V263: a modded gun is never a plain item, whatever words are in its name
    local v263_gun=V234.v263_game_kind~=nil and V234.v263_game_kind(asset_name)=="ranged"
    if not v263_gun and V234.is_generic_held_item_asset(asset_name) then return "item_misc" end
    if V234.v223_machine_gun(string.lower(tostring(asset_name or ""))) then return "rifle" end
    local lower = string.lower(tostring(asset_name or "")):gsub("[^%w]", "")
    for _, definition in ipairs(V234.WEAPON_TYPE_TAGS) do
        for _, token in ipairs(definition[2]) do
            if string.find(lower, token, 1, true) then return definition[1] end
        end
    end
    if family == "hatchet_axe_manual" then return "hatchet_axe" end
    if family == "laser_katana_manual" then return "tech_blade" end
    -- V38.28.3: ordinary non-weapon carried objects share the user-approved
    -- Salt baseline. Classification intentionally favors food/consumable paths
    -- (chips, cans, bottles, ingredients, etc.) while excluding real tools.
    if tostring(category or "tool") == "tool" then
        local raw = string.lower(tostring(asset_name or ""))
        local excluded_tool_tokens = {
            "/models/items/tools/", "drill", "flashlight", "screwdriver", "wrench",
            "hammer", "crowbar", "scanner", "teleporter", "vacuum", "repairtool"
        }
        local real_tool = false
        for _, token in ipairs(excluded_tool_tokens) do
            if string.find(raw, token, 1, true) ~= nil then real_tool = true; break end
        end
        local ordinary_item_path = (string.find(raw, "/models/items/", 1, true) ~= nil
                or string.find(raw, "/models/food/", 1, true) ~= nil
                or string.find(raw, "/models/consum", 1, true) ~= nil
                or string.find(raw, "/food/", 1, true) ~= nil)
            and not real_tool
        local held_tokens = {
            "salt", "drumstick", "potion", "flask", "rawfood", "raw_food",
            "food/", "/food", "consumable", "ingredient", "chips", "chipbag",
            "corn", "snack", "ration", "drink", "soda", "bottle", "jar",
            "canned", "can_", "_can", "tin", "meat", "vegetable", "fruit"
        }
        local ordinary_named = false
        if not real_tool then
            for _, token in ipairs(held_tokens) do
                if string.find(raw, token, 1, true) ~= nil then ordinary_named = true; break end
            end
        end
        if ordinary_item_path or ordinary_named then return "item_misc" end
    end
    -- Unknown assets do not share a dangerously broad "tool" transform.
    -- Their stable leaf tag behaves like an exact-only group until a semantic
    -- type is added above.
    local leaf = string.lower(tostring(asset_name or "unknown")):match("([^/%.]+)[^/]*$") or "unknown"
    leaf = leaf:gsub("^[sb][kmp]_", ""):gsub("[^%w]+", "_")
    local compact_leaf = leaf:gsub("_", "")
    if compact_leaf == "bow" or compact_leaf == "weaponbow" then return "bow" end
    if category=="ranged" then return "rifle" end
    if category=="melee" then return "baton_club" end
    if category=="shield" then return "shield" end
    return "item_misc"
end

function V234.numeric_close(a, b, tolerance)
    return math.abs((tonumber(a) or 0.0) - (tonumber(b) or 0.0)) <= (tolerance or 0.0001)
end

function V234.transform_matches(profile, location, rotation, scale)
    if type(profile) ~= "table" or type(profile.location) ~= "table"
        or type(profile.rotation) ~= "table" then return false end
    return V234.numeric_close(profile.location.X, location.X)
        and V234.numeric_close(profile.location.Y, location.Y)
        and V234.numeric_close(profile.location.Z, location.Z)
        and V234.numeric_close(profile.rotation.Pitch, rotation.Pitch, 0.01)
        and V234.numeric_close(profile.rotation.Yaw, rotation.Yaw, 0.01)
        and V234.numeric_close(profile.rotation.Roll, rotation.Roll, 0.01)
        and V234.numeric_close(profile.scale_multiplier, scale or 1.0, 0.0001)
end

function V234.is_weapon_scale_category(category, family, type_tag)
    local c=string.lower(tostring(category or ""))
    local f=string.lower(tostring(family or ""))
    local t=string.lower(tostring(type_tag or ""))
    return c=="ranged" or c=="melee" or c=="shield"
        or t=="shield" or t=="living_ranged"
        or string.find(f,"shield",1,true)~=nil
        or string.find(f,"ranged",1,true)~=nil
end

function V234.unedited_weapon_scale(category, family, type_tag)
    -- V38.29.6: brand-new/automatic weapon profiles start at 1.20x. Exact
    -- profiles the user manually edits keep their authored scale. Held food,
    -- tools and other non-weapon pickups retain their existing family scale.
    if V234.is_weapon_scale_category(category,family,type_tag) then return 1.20 end
    return 1.0
end

function V234.reset_scale_preserving_manual(profile, category, family, type_tag, candidate)
    local fallback=V234.unedited_weapon_scale(category,family,type_tag)
    if type(profile)=="table" and profile.explicit_saved==true then
        return tonumber(candidate) or fallback
    end
    return fallback
end

function V234.copy_profile_pose_without_auto_scale(source, target, category, family, type_tag)
    target.location=clone_value(source.location)
    target.rotation=clone_value(source.rotation)
    target.scale_multiplier=V234.unedited_weapon_scale(category,family,type_tag)
end

function V234.copy_profile_transform(source, target)
    target.location = clone_value(source.location)
    target.rotation = clone_value(source.rotation)
    target.scale_multiplier = math.max(0.10, math.min(3.00,
        tonumber(source.scale_multiplier) or 1.0))
end

function V234.is_salt_profile(profile, key)
    local raw = string.lower(tostring(type(profile)=="table" and (profile.asset or key) or key or ""))
    return string.find(raw, "sm_salt", 1, true) ~= nil
end

function V234.mark_held_item_manual_override(profile, key, value)
    if type(profile)~="table" then return end
    local tag=V234.weapon_type_tag_from_asset(profile.asset or key, profile.category, profile.family)
    if tag=="held_item" and not V234.is_salt_profile(profile,key) then
        profile.held_item_manual_override=value==true
    end
end

function V234.publish_weapon_type_profile(profile, key, force)
    if type(profile) ~= "table" or profile.explicit_saved ~= true then return false end
    V234.load_weapon_type_profiles()
    local tag = V234.weapon_type_tag_from_asset(profile.asset or key, profile.category, profile.family)
    profile.type_tag = tag
    -- V38.28.2: HELD_ITEM is intentionally anchored to Salt. Editing a single
    -- drumstick/flask/food exact profile must not silently move every other held
    -- object. Those exact profiles still save and win for themselves.
    if tag == "held_item" then
        local source_lower = string.lower(tostring(profile.asset or key or ""))
        if string.find(source_lower, "sm_salt", 1, true) == nil then return false end
    end
    local current = S.weapon_type_profiles[tag]
    -- V38.29.16 item-category baselines are deliberately stable. Editing one
    -- odd-shaped exact item must not silently move every future item in that
    -- physical category. The existing explicit "Make selected item TYPE default"
    -- button passes force=true when the user really wants to replace the seed.
    if V234.is_item_type_tag(tag) and type(current)=="table"
        and (current.v382916_category_seed==true or current.v382915_category_seed==true) and force~=true then
        return false
    end
    if type(current) == "table" and current.source_asset == tostring(profile.asset or key)
        and V234.transform_matches(current, profile.location, profile.rotation, profile.scale_multiplier) then
        return false
    end
    if V234.missing_type_lookups then V234.missing_type_lookups[tag]=nil end
    S.weapon_type_profiles[tag] = {
        tag = tag,
        source_asset = tostring(profile.asset or key),
        source_name = tostring(profile.display_name or ""),
        location = clone_value(profile.location),
        rotation = clone_value(profile.rotation),
        scale_multiplier = tonumber(profile.scale_multiplier) or 1.0
    }
    V234.save_weapon_type_profiles()
    if type(current)~="table" or current.source_asset~=tostring(profile.asset or key) then
        log("WEAPON TYPE PROFILE: " .. string.upper(tag).." now inherits from exact asset="..tostring(profile.asset or key))
    end
    return true
end

function V234.seed_weapon_type_profile_from_saved_exact(tag)
    local candidates = {}
    local exact_changed = false
    for key, profile in pairs(S.weapon_profiles) do
        if type(profile) == "table" and type(profile.location) == "table"
            and type(profile.rotation) == "table"
            and V234.weapon_type_tag_from_asset(profile.asset or key, profile.category, profile.family) == tag then
            if profile.explicit_saved == nil then
                local location, rotation = family_weapon_defaults(profile.category, profile.family)
                local inherited=tostring(profile.inherited_from or "")
                local automatic=inherited:find("type:",1,true)==1 or inherited:find("category_",1,true)==1
                profile.explicit_saved = inherited:find("copied_from:",1,true)==1
                    or (not automatic and not V234.transform_matches(profile, location, rotation,
                        V234.unedited_weapon_scale(profile.category,profile.family,tag)))
                exact_changed = true
            end
            if profile.explicit_saved == true then
                table.insert(candidates, { key = key, profile = profile })
            end
        end
    end
    table.sort(candidates, function(a, b)
        if tag == "held_item" then
            local as=string.find(string.lower(tostring(a.key)),"sm_salt",1,true)~=nil
            local bs=string.find(string.lower(tostring(b.key)),"sm_salt",1,true)~=nil
            if as~=bs then return as end
        end
        return tostring(a.key) < tostring(b.key)
    end)
    if #candidates > 0 then
        if V234.is_item_type_tag(tag) then
            -- Use an ACTUAL user-tuned item nearest the category's median XYZ.
            -- This rejects one-off far-away placements as the automatic seed
            -- without changing that item's exact profile.
            local xs,ys,zs={},{},{}
            local held=S.weapon_type_profiles.held_item
            local hx=type(held)=="table" and type(held.location)=="table" and tonumber(held.location.X) or 0
            local hy=type(held)=="table" and type(held.location)=="table" and tonumber(held.location.Y) or 0
            local hz=type(held)=="table" and type(held.location)=="table" and tonumber(held.location.Z) or 0
            local filtered={}
            for _,entry in ipairs(candidates) do
                local p=entry.profile;local l=p.location
                local dx=(tonumber(l.X) or 0)-hx;local dy=(tonumber(l.Y) or 0)-hy;local dz=(tonumber(l.Z) or 0)-hz
                local d=math.sqrt(dx*dx+dy*dy+dz*dz)
                if type(held)~="table" or d<=30.0 then
                    filtered[#filtered+1]=entry
                    xs[#xs+1]=tonumber(l.X) or 0;ys[#ys+1]=tonumber(l.Y) or 0;zs[#zs+1]=tonumber(l.Z) or 0
                end
            end
            if #filtered>0 then
                table.sort(xs);table.sort(ys);table.sort(zs)
                local function median(v)
                    local n=#v;if n==0 then return 0 end
                    if n%2==1 then return v[(n+1)/2] end
                    return (v[n/2]+v[n/2+1])*0.5
                end
                local mx,my,mz=median(xs),median(ys),median(zs)
                local best,bestd=nil,nil
                for _,entry in ipairs(filtered) do
                    local l=entry.profile.location
                    local dx=(tonumber(l.X) or 0)-mx;local dy=(tonumber(l.Y) or 0)-my;local dz=(tonumber(l.Z) or 0)-mz
                    local d=dx*dx+dy*dy+dz*dz
                    if best==nil or d<bestd then best=entry;bestd=d end
                end
                if best then
                    V234.publish_weapon_type_profile(best.profile,best.key,true)
                    local seeded=S.weapon_type_profiles[tag]
                    if type(seeded)=="table" then
                        seeded.v382916_category_seed=true
                        seeded.v382916_seed_method="nearest_to_category_median"
                        V234.save_weapon_type_profiles()
                    end
                end
            end
        else
            V234.publish_weapon_type_profile(candidates[1].profile, candidates[1].key)
        end
    end
    if V234.is_item_type_tag(tag) and type(S.weapon_type_profiles[tag])~="table" then
        local generic=S.weapon_type_profiles.held_item
        if type(generic)=="table" and type(generic.location)=="table" and type(generic.rotation)=="table" then
            S.weapon_type_profiles[tag]={
                tag=tag,source_asset="V38.29.16_GENERIC_HELD_FALLBACK",
                source_name="Safe held-item fallback",
                location=clone_value(generic.location),rotation=clone_value(generic.rotation),
                scale_multiplier=tonumber(generic.scale_multiplier) or 1.0,
                v382916_safe_held_fallback=true,v382916_category_seed=true
            }
            V234.save_weapon_type_profiles()
        end
    end
    if exact_changed then save_weapon_profiles() end
    return S.weapon_type_profiles[tag]
end

-- V38.6 one-time migration: promote the user's latest saved Tech Spear XYZ again.
-- Promote ONLY that saved XYZ position to the SPEAR type baseline and every
-- already-discovered spear exact profile. Rotation and scale are deliberately
-- preserved because the request was specifically for the spear XYZ default.

-- V38.28 first-launch promotion. The update ZIP intentionally does not overwrite
-- the user's live exact/type weapon JSON. Instead we snapshot the exact assets
-- visibly edited in the supplied V38.26 session log, publish their type defaults,
-- and fan those defaults out once to OTHER already-known same-type weapons.
-- Exact protected sources remain untouched; future unseen weapons inherit through
-- the normal type-profile path.

-- V38.28.3 held-item promotion. Older builds sometimes marked generated food
-- profiles explicit merely because they differed from broad tool defaults. That
-- makes chips/cans/flasks stay far to the right even after Salt is promoted.
-- Only the new held_item_manual_override marker protects a non-Salt exact item;
-- everything else in HELD_ITEM is deliberately normalized to the Salt baseline.

-- V38.29.16: refresh physical-form category baselines from the user's CURRENT
-- tuned exact profiles. This intentionally runs again after V38.29.15 so newer
-- edits become the public/reset family defaults. Existing manual exact profiles
-- are never rewritten; only untouched automatic peers can receive the refreshed
-- category seed.

-- V38.6: Reset buttons honor the user's semantic type baseline first.
-- This makes "Reset complete selected weapon profile" actually return a spear
-- to the promoted SPEAR default instead of the broad normal-melee family.
-- It also improves every other saved type baseline without changing old profiles.
function V234.weapon_profile_reset_defaults(profile, key, category, family)
    -- Ordinary held items always reset to the live Salt HELD_ITEM family, not to
    -- an older V38.27 exact checkpoint that may have been captured while the item
    -- was still using the broad tool offset. Salt itself keeps its exact reset.
    V234.load_weapon_type_profiles()
    local reset_tag=V234.weapon_type_tag_from_asset(type(profile)=="table" and (profile.asset or key) or key,
        category or (type(profile)=="table" and profile.category), family or (type(profile)=="table" and profile.family))
    local g=_G.AbioticFactorVR_V38
    -- Untuned automatic profiles reset to the calibrated type/category pose,
    -- rather than resurrecting a stale exact snapshot with the old rotation.
    if type(profile)=="table" and profile.explicit_saved==false then
        local frozen=type(g)=="table" and g.type_reset_defaults_v38285
        local t=type(frozen)=="table" and frozen[reset_tag] or S.weapon_type_profiles[reset_tag]
        local categories=type(g)=="table" and g.category_reset_defaults_v382965
        local reset_category=V234.profile_category(profile,key)
        local c=type(categories)=="table" and categories[reset_category]
        if type(categories)=="table" and (reset_category=="item_misc" or not c) and reset_category:sub(1,5)=="item_" then
            c=categories.__uncategorized_xyz or c
        end
        if c and c.rotation then
            return clone_value(c.location),clone_value(c.rotation),tonumber(c.scale_multiplier) or 1,"v38.29.66_automatic_category:"..reset_tag
        end
        if type(t)=="table" and type(t.location)=="table" and type(t.rotation)=="table" then
            return clone_value(c and c.location or t.location),clone_value(t.rotation),
                V234.unedited_weapon_scale(category or profile.category,family or profile.family,reset_tag),
                "v38.29.65_automatic_type:"..reset_tag
        end
        if c and V234.category_module.xyz(c.location) then
            local _,rotation=family_weapon_defaults(category or profile.category,family or profile.family)
            return clone_value(c.location),rotation,V234.unedited_weapon_scale(category or profile.category,family or profile.family,reset_tag),"v38.29.69_common_item_xyz"
        end
    end
    local newest_exacts=type(g)=="table" and g.exact_reset_defaults_v38285 or nil
    local newest=type(newest_exacts)=="table" and newest_exacts[key] or nil
    local held_manual=type(profile)=="table" and profile.held_item_manual_override==true
    -- RC2 freezes the user's CURRENT exact editor values as the newest public
    -- reset baseline. A manually tuned held item is allowed to keep its own
    -- exact reset; untouched generic pickups still reset to Salt.
    if type(newest)=="table" and type(newest.location)=="table" and type(newest.rotation)=="table"
        and (reset_tag~="held_item" or V234.is_salt_profile(profile,key) or held_manual) then
        return clone_value(newest.location),clone_value(newest.rotation),
            V234.reset_scale_preserving_manual(profile,category or profile.category,family or profile.family,reset_tag,newest.scale_multiplier),
            "v38.28.5_live_exact_default"
    end
    local newest_types=type(g)=="table" and g.type_reset_defaults_v38285 or nil
    local held_reset=(type(newest_types)=="table" and newest_types.held_item) or S.weapon_type_profiles.held_item
    if reset_tag=="held_item" and not V234.is_salt_profile(profile,key) and not held_manual
        and type(held_reset)=="table" and type(held_reset.location)=="table" and type(held_reset.rotation)=="table" then
        return clone_value(held_reset.location),clone_value(held_reset.rotation),tonumber(held_reset.scale_multiplier) or 1.0,"type:held_item(salt)"
    end
    -- V38.28: first launch snapshots the exact weapon values the user tuned in
    -- V38.26 into each protected profile itself. This survives future manual edits
    -- and lets Reset return to the user's approved current calibration without
    -- overwriting the live exact/type profile files during installation.
    local promoted=type(profile)=="table" and profile.v3827_reset_default or nil
    if type(promoted)=="table" and type(promoted.location)=="table" and type(promoted.rotation)=="table" then
        return clone_value(promoted.location),clone_value(promoted.rotation),
            V234.reset_scale_preserving_manual(profile,category or profile.category,family or profile.family,reset_tag,promoted.scale_multiplier),
            "v38.27_live_promoted_default"
    end
    -- V38.7: the user's current exact profiles are a first-class reset checkpoint.
    -- This lets Reset Selected Weapon return to the user's approved per-weapon
    -- calibration before falling back to semantic type or broad family defaults.
    local exacts=type(g)=="table" and g.exact_reset_defaults_v387 or nil
    local e=type(exacts)=="table" and exacts[key] or nil
    if type(e)=="table" and type(e.location)=="table" and type(e.rotation)=="table" then
        return clone_value(e.location),clone_value(e.rotation),
            V234.reset_scale_preserving_manual(profile,category or profile.category,family or profile.family,reset_tag,e.scale_multiplier),
            "v38.7_exact_checkpoint"
    end
    V234.load_weapon_type_profiles()
    local tag = V234.weapon_type_tag_from_asset(
        type(profile) == "table" and (profile.asset or key) or key,
        category or (type(profile) == "table" and profile.category),
        family or (type(profile) == "table" and profile.family))
    local frozen_type=type(newest_types)=="table" and newest_types[tag] or nil
    if type(frozen_type)=="table" and type(frozen_type.location)=="table" and type(frozen_type.rotation)=="table" then
        return clone_value(frozen_type.location),clone_value(frozen_type.rotation),
            V234.reset_scale_preserving_manual(profile,category or (type(profile)=="table" and profile.category),
                family or (type(profile)=="table" and profile.family),tag,frozen_type.scale_multiplier),
            "v38.28.5_type_default:"..tostring(tag)
    end
    local t = S.weapon_type_profiles[tag]
    if type(t) == "table" and type(t.location) == "table" and type(t.rotation) == "table" then
        local reset_scale=V234.unedited_weapon_scale(
            category or (type(profile)=="table" and profile.category),
            family or (type(profile)=="table" and profile.family),tag)
        if type(profile)=="table" and profile.explicit_saved==true then
            reset_scale=tonumber(t.scale_multiplier) or reset_scale
        end
        return clone_value(t.location), clone_value(t.rotation), reset_scale, "type:" .. tostring(tag)
    end
    local loc, rot, inherited = family_weapon_defaults(
        category or (type(profile) == "table" and profile.category),
        family or (type(profile) == "table" and profile.family))
    return loc, rot, V234.unedited_weapon_scale(
        category or (type(profile)=="table" and profile.category),
        family or (type(profile)=="table" and profile.family),tag), inherited
end

function V234.profile_category(profile,key)
    local chosen=profile and profile.placement_category
    if chosen and V234.category_module.known[chosen] then return chosen end
    return V234.weapon_type_tag_from_asset(profile and profile.asset or key,profile and profile.category,profile and profile.family)
end
function V234.load_category_xyz()
    if V234.category_xyz then return end
    local ok,saved=pcall(json.load_file,"abiotic_vr_v38_29_66_category_profiles.json")
    if not ok or type(saved)~="table" then
        local legacy_ok,legacy=pcall(json.load_file,"abiotic_vr_v38_29_62_category_profiles.json")
        saved=legacy_ok and legacy or {}
    end
    load_weapon_profiles();V234.load_weapon_type_profiles()
    V234.category_xyz=V234.category_module.new(saved,S.weapon_profiles,V234.profile_category,function(tag)
        -- A current type source chosen in the editor beats historical log hints.
        local p=S.weapon_type_profiles[tag]
        if type(p)=="table" and p.source_asset then return p.source_asset end
        local logged=V234.category_preferred and V234.category_preferred[tag]
        local source=logged and S.weapon_profiles[logged]
        if type(source)=="table" and source.v382969_inherited_cleanup~=true then return logged end
        return nil
    end)
end
function V234.find_category_xyz(tag,exclude)
    V234.load_category_xyz()
    -- Misc has no meaningful physical category: use the user's most common XYZ.
    -- Known categories with a saved fit retain their full pose and scale.
    if tag=="item_misc" then
        local common=V234.category_xyz:common()
        if common then return common end
    end
    local seed=V234.category_xyz:find(tag,exclude)
    if not seed and type(tag)=="string" and tag:sub(1,5)=="item_" then
        return V234.category_xyz:common()
    end
    return seed
end
function V234.publish_category_xyz(profile,key)
    V234.load_category_xyz()
    local tag=V234.profile_category(profile,key)
    local previous=V234.category_xyz.saved[tag]
    if V234.category_xyz:publish(tag,key,profile.location,profile.rotation,profile.scale_multiplier) then
        profile.category_saved_order=(tonumber(profile.category_saved_order) or 0)+1
        V234.queue_profile_save("abiotic_vr_v38_29_66_category_profiles.json",V234.category_xyz.saved)
        if not previous or previous.source_asset~=key then log("CATEGORY XYZ: "..tag.." source="..key) end
    end
end

function V234.prepare_category_defaults()
    load_weapon_profiles();V234.load_weapon_type_profiles();V234.load_category_xyz()
    for _,tag in ipairs(V234.category_module.tags) do V234.category_xyz:find(tag) end
    V234.category_xyz:common()
    V234.queue_profile_save("abiotic_vr_v38_29_66_category_profiles.json",V234.category_xyz.saved)
    V234.profile_save_queue:flush(true)
end
_G.AbioticFactorVR_V38.prepareCategoryDefaults=V234.prepare_category_defaults

-- V148: Direction Z (Roll) = 75 for every ranged weapon (user request). Once,
-- with a full backup; the base RANGED direction gets the same Roll.
_G.AbioticFactorVR_V38.promoteRangedRoll75=function()
    local done="abiotic_vr_v148_ranged_roll75_applied.json"
    local ok,marker=pcall(json.load_file,done)
    if ok and type(marker)=="table" and marker.applied then return true end
    load_weapon_profiles();V234.load_weapon_type_profiles();V234.load_category_xyz()
    local backup="abiotic_vr_v148_before_ranged_roll75.json"
    local saved_ok,result=pcall(json.dump_file,backup,{exact=S.weapon_profiles,types=S.weapon_type_profiles,categories=V234.category_xyz.saved,ranged_rotation=S.settings.ranged_rotation},4)
    if not saved_ok or result==false then log("RANGED ROLL 75: backup failed; no edits applied");return false end
    local okn,n=pcall(function() return require("libs/abiotic_ranged_roll").apply(S.weapon_profiles,S.weapon_type_profiles,V234.category_xyz.saved,V234.profile_category) end)
    if not okn or type(n)~="table" then log("RANGED ROLL 75: could not apply: "..tostring(n));return false end
    save_weapon_profiles();V234.save_weapon_type_profiles()
    V234.queue_profile_save("abiotic_vr_v38_29_66_category_profiles.json",V234.category_xyz.saved)
    V234.profile_save_queue:flush(true)
    local r=S.settings.ranged_rotation or {Pitch=0,Yaw=-180,Roll=65}
    pcall(function() configui.setValue("afjb_v2_ranged_rotation",{r.Pitch,r.Yaw,75}) end)
    pcall(function() if S.current_weapon_profile_key then V234.refresh_selected_weapon_profile_ui() end end)
    json.dump_file(done,{applied=true,exact=n.exact,types=n.types,categories=n.categories},4)
    log(string.format("RANGED ROLL 75: Direction Z set to 75 | exact=%d | types=%d | categories=%d | base ranged Roll=75 | backup=%s",n.exact,n.types,n.categories,backup))
    return true
end

_G.AbioticFactorVR_V38.refreshSavedCategoriesV76=function()
    local done="abiotic_vr_v38_29_76_categories_applied.json"
    local ok,marker=pcall(json.load_file,done)
    if ok and type(marker)=="table" and marker.applied then return true end
    load_weapon_profiles();V234.load_weapon_type_profiles()
    local backup="abiotic_vr_v38_29_76_before_category_refresh.json"
    local has_backup,previous=pcall(json.load_file,backup)
    if not has_backup or type(previous)~="table" then
        local loaded,categories=pcall(json.load_file,"abiotic_vr_v38_29_66_category_profiles.json")
        local good,result=pcall(json.dump_file,backup,{exact=S.weapon_profiles,types=S.weapon_type_profiles,categories=loaded and categories or {}},4)
        if not good or result==false then log("V76 CATEGORY: backup failed; no changes applied");return false end
    end
    local repaired,removed=V234.category_refresh.apply(S.weapon_profiles,S.weapon_type_profiles,V234.profile_category,V234.profile_catalog.session_category)
    V234.category_xyz=nil
    V234.load_category_xyz()
    -- Rebuild category seeds using current saved fits; corrected groups do not
    -- become preferred fallback sources for unrelated weapon categories.
    V234.prepare_category_defaults()
    save_weapon_profiles();V234.save_weapon_type_profiles()
    V234.profile_save_queue:flush(true)
    if next(V234.profile_save_queue.pending)~=nil then return false end
    local good,result=pcall(json.dump_file,done,{applied=true,reclassified=repaired,invalid_type_sources_removed=removed},4)
    if not good or result==false then return false end
    log("V76 CATEGORY: current saved fits preserved | metadata_repairs="..tostring(repaired).." | invalid_type_sources_removed="..tostring(removed).." | new_groups=thrown_explosive,item_teleporter")
    return true
end

_G.AbioticFactorVR_V38.refreshGenericDefaultsV77=function()
    if not _G.AbioticFactorVR_V38.refreshSavedCategoriesV76() then return false end
    local done="abiotic_vr_v38_29_77_generic_applied.json"
    local ok,marker=pcall(json.load_file,done)
    if ok and type(marker)=="table" and marker.applied then return true end
    load_weapon_profiles();V234.load_weapon_type_profiles();V234.load_category_xyz()
    local backup="abiotic_vr_v38_29_77_before_generic_defaults.json"
    local exists,previous=pcall(json.load_file,backup)
    if not exists or type(previous)~="table" then
        local good,result=pcall(json.dump_file,backup,{exact=S.weapon_profiles,types=S.weapon_type_profiles,categories=V234.category_xyz.saved},4)
        if not good or result==false then log("V77 GENERIC: backup failed; no changes applied");return false end
    end
    local repairs,removed=V234.category_refresh.apply(S.weapon_profiles,S.weapon_type_profiles,V234.profile_category,V234.profile_catalog.generic_session_category)
    V234.category_xyz=nil;V234.load_category_xyz()
    local source="StaticMesh /Game/Models/Items/Ammo/SM_Ammo_9mm_SmallBox.SM_Ammo_9mm_SmallBox"
    if not V234.category_xyz:set_generic(source) then
        log("V77 GENERIC: latest saved generic source missing; checkpoint postponed")
        return false
    end
    -- Latest logged source per group; read full CURRENT local fit from that item.
    for _,key in ipairs({
        "StaticMesh /Game/Models/Characters/Armor/SM_Armor_Helmet_Preacher.SM_Armor_Helmet_Preacher",
        "StaticMesh /Game/Models/Characters/Armor/SM_FloppyHat.SM_FloppyHat",
        "StaticMesh /Game/Models/Characters/Armor/SM_Armor_Forge_Chest.SM_Armor_Forge_Chest",
        "StaticMesh /Game/Models/Characters/Armor/SK_Suit_Fire_folded.SK_Suit_Fire_folded",
        "StaticMesh /Game/Models/Items/Misc/SM_Parchment.SM_Parchment",
        source}) do
        local p=S.weapon_profiles[key]
        if type(p)=="table" and p.explicit_saved==true then
            V234.publish_category_xyz(p,key)
        end
    end
    -- set_generic remains XYZ-only, irrespective of the ammo category's PYR/scale.
    V234.category_xyz:set_generic(source)
    V234.prepare_category_defaults();save_weapon_profiles();V234.save_weapon_type_profiles()
    V234.profile_save_queue:flush(true)
    if next(V234.profile_save_queue.pending)~=nil then return false end
    local good,result=pcall(json.dump_file,done,{applied=true,source_asset=source,metadata_repairs=repairs},4)
    if not good or result==false then return false end
    local xyz=V234.category_xyz:common().location
    log(string.format("V77 GENERIC DEFAULT: latest saved XYZ=%.3f,%.3f,%.3f | source=%s | exact_fits_preserved=true | metadata_repairs=%d",xyz.X,xyz.Y,xyz.Z,source,repairs))
    return true
end

function V234.sync_category_editor(profile,key)
    local tag=V234.profile_category(profile,key)
    local index=1
    if profile.placement_category then
        for i,v in ipairs(V234.category_module.tags) do if v==profile.placement_category then index=i+1;break end end
    end
    configui.setValue("afjb_v382962_weapon_category",index,true)
    local seed=V234.find_category_xyz(tag)
    configui.setLabel("afjb_v382962_category_source","CATEGORY: "..tag.." | Fit source: "..tostring(seed and seed.source_asset or "none saved yet"))
end

local function ensure_exact_weapon_profile(asset_name, category, family)
    load_weapon_profiles()
    V234.load_weapon_type_profiles()
    local key = exact_weapon_key(asset_name)
    if key == nil then return nil, nil end
    local profile = S.weapon_profiles[key]
    local profile_changed = false
    local type_tag = V234.weapon_type_tag_from_asset(asset_name, category, family)
    local category_fit=(type(profile)~="table" or profile.explicit_saved~=true) and V234.find_category_xyz(V234.profile_category(profile,key),key)
    local type_profile = S.weapon_type_profiles[type_tag]
    V234.missing_type_lookups=V234.missing_type_lookups or {}
    if type(type_profile)~="table" and not V234.missing_type_lookups[type_tag] then
        V234.missing_type_lookups[type_tag]=true
        type_profile=V234.seed_weapon_type_profile_from_saved_exact(type_tag)
        if not type_profile then
            type_profile=V234.profile_seeds.find(type_tag,asset_name,category,S.weapon_type_profiles)
            if type_profile then
                S.weapon_type_profiles[type_tag]=type_profile
                V234.save_weapon_type_profiles()
                log("PROFILE SEED: "..type_tag.." from "..tostring(type_profile.inherited_seed_tag))
            end
        end
    end
    if type(profile) ~= "table" or type(profile.location) ~= "table" or type(profile.rotation) ~= "table" then
        local location, rotation, inherited_from = family_weapon_defaults(category, family)
        profile = {
            asset = tostring(asset_name), category = tostring(category or "tool"),
            family = tostring(family or category or "tool"), inherited_from = inherited_from,
            location = location, rotation = rotation,
            scale_multiplier = V234.unedited_weapon_scale(category,family,type_tag),
            type_tag = type_tag, explicit_saved = false
        }
        if type(type_profile) == "table" and type(type_profile.location) == "table"
            and type(type_profile.rotation) == "table" then
            V234.copy_profile_pose_without_auto_scale(type_profile, profile, category, family, type_tag)
            profile.inherited_from = "type:" .. type_tag
        end
        local category_seed=V234.find_category_xyz(type_tag,key)
        if category_seed then
            profile.location=V234.category_module.xyz(category_seed.location)
            profile.inherited_from="category_xyz:"..type_tag.." from "..category_seed.source_asset
            profile.category_xyz_inherited=true
        end
        S.weapon_profiles[key] = profile
        profile_changed = true
        log("WEAPON PROFILE: created exact asset profile | inherited=" .. tostring(profile.inherited_from)
            .. " | owner_hand=" .. tostring(S.held_owner_hand or "RIGHT")
            .. " | living_ranged=" .. tostring(S.living_ranged_active == true)
            .. " | contextual_descendant=" .. tostring(S.held_contextual_descendant == true)
            .. " | asset=" .. tostring(asset_name))
    end
    -- Non-destructive migration for profiles created by V21-V23.
    if tonumber(profile.scale_multiplier) == nil then
        profile.scale_multiplier = V234.unedited_weapon_scale(category,family,type_tag)
        profile_changed = true
    end
    if profile.asset == nil then profile.asset = tostring(asset_name); profile_changed = true end
    if profile.category == nil then profile.category = tostring(category or "tool"); profile_changed = true end
    if profile.family == nil then profile.family = tostring(family or category or "tool"); profile_changed = true end
    if profile.type_tag ~= type_tag then profile.type_tag = type_tag; profile_changed = true end
    if profile.explicit_saved == nil then
        local family_location, family_rotation = family_weapon_defaults(category, family)
        local inherited=tostring(profile.inherited_from or "")
        local automatic=inherited:find("type:",1,true)==1 or inherited:find("category_",1,true)==1
        profile.explicit_saved = inherited:find("copied_from:",1,true)==1
            or (not automatic and not V234.transform_matches(profile, family_location, family_rotation,
                V234.unedited_weapon_scale(category,family,type_tag)))
        profile_changed = true
    end
    -- V38.29.10: every exact held-item transform is authoritative once it exists.
    -- Previous builds repeatedly forced ordinary food/resources/healing items back
    -- onto the shared Salt transform unless a separate manual marker happened to
    -- be set. That could erase/ignore user XYZ tuning and made many objects appear
    -- to float at one generic point. New items may still START from held_item/Salt,
    -- but after the exact profile exists it is never auto-normalized again.
    if profile.explicit_saved~=true then
        local seed=V234.find_category_xyz(V234.profile_category(profile,key),key)
        if seed then
            local xyz=V234.category_module.xyz(seed.location)
            if xyz and (profile.location.X~=xyz.X or profile.location.Y~=xyz.Y or profile.location.Z~=xyz.Z) then
                profile.location=xyz;profile_changed=true
            end
            profile.category_xyz_inherited=true
        end
    end
    if profile.explicit_saved ~= true and not (category_fit and category_fit.rotation) and type_tag ~= "held_item"
        and type(type_profile) == "table" and type(type_profile.location) == "table"
        and type(type_profile.rotation) == "table"
        and not V234.transform_matches(profile, profile.category_xyz_inherited and profile.location or type_profile.location, type_profile.rotation,
            V234.unedited_weapon_scale(category,family,type_tag)) then
        if profile.category_xyz_inherited then
            profile.rotation=clone_value(type_profile.rotation)
            profile.scale_multiplier=V234.unedited_weapon_scale(category,family,type_tag)
        else V234.copy_profile_pose_without_auto_scale(type_profile, profile, category, family, type_tag) end
        profile.inherited_from = "type:" .. type_tag
        profile_changed = true
    end
    if profile.explicit_saved~=true then
        local seed=V234.find_category_xyz(V234.profile_category(profile,key),key)
        if seed and seed.rotation then
            local scale=tonumber(seed.scale_multiplier) or V234.unedited_weapon_scale(category,family,type_tag)
            if not V234.transform_matches(profile,seed.location,seed.rotation,scale) then
                V234.copy_profile_transform(seed,profile);profile_changed=true
            end
            profile.inherited_from="category_fit:"..V234.profile_category(profile,key).." from "..tostring(seed.source_asset)
        elseif seed and seed.explicit_generic and V234.category_module.xyz(seed.location) then
            local xyz=V234.category_module.xyz(seed.location)
            local old=profile.location or {}
            if old.X~=xyz.X or old.Y~=xyz.Y or old.Z~=xyz.Z then
                profile.location=xyz;profile_changed=true
                profile.category_xyz_inherited=true
                profile.inherited_from="generic_xyz:"..tostring(seed.source_asset)
            end
        end
    end
    if profile_changed then save_weapon_profiles() end
    S.held_profile_key = key
    S.held_weapon_type_tag = type_tag
    return profile, key
end

local function current_exact_weapon_profile()
    local key = S.held_profile_key or exact_weapon_key(S.held_asset)
    return key and S.weapon_profiles[key] or nil, key
end

local function readable_weapon_asset_name(profile, key)
    if type(profile) == "table" then
        local custom = tostring(profile.display_name or "")
        custom = custom:match("^%s*(.-)%s*$") or ""
        if custom ~= "" then return custom end
    end
    local asset = tostring((type(profile) == "table" and profile.asset) or key or "Unknown weapon")
    local leaf = asset:match("([^/]+)$") or asset
    leaf = leaf:match("%.([^%.]+)$") or leaf
    leaf = leaf:gsub("^[Ss][Kk]_", ""):gsub("^[Ss][Mm]_", ""):gsub("^[Bb][Pp]_", "")
    leaf = leaf:gsub("_", " ")
    leaf = leaf:gsub("(%l)(%u)", "%1 %2")
    leaf = leaf:gsub("(%a)(%d)", "%1 %2"):gsub("(%d)(%a)", "%1 %2")
    leaf = leaf:gsub("%s+", " "):match("^%s*(.-)%s*$") or leaf
leaf = leaf:gsub("%s+", " "):match("^%s*(.-)%s*$") or leaf
    local lower = string.lower(leaf)
    if lower == "rifle groupe" then leaf = "Groupe Rifle" end
    if leaf == "" then leaf = "Unknown weapon" end
    return leaf
end

local function weapon_profile_selector_label(profile, key)
    local category = string.upper(tostring((type(profile) == "table" and profile.category) or "tool"))
    return "[" .. category .. "] " .. readable_weapon_asset_name(profile, key)
end

local function sync_weapon_profile_editor_ui(profile, key)
    if type(profile) ~= "table" or key == nil then return end
    S.weapon_profile_ui_sync = true
    pcall(function() configui.setValue("afjb_v23_1_weapon_display_name", tostring(profile.display_name or ""), true) end)
    pcall(function() configui.setValue("afjb_v23_1_weapon_location", {
        profile.location.X, profile.location.Y, profile.location.Z
    }, true) end)
    pcall(function() configui.setValue("afjb_v23_1_weapon_rotation", {
        profile.rotation.Pitch, profile.rotation.Yaw, profile.rotation.Roll
    }, true) end)
    pcall(function() configui.setValue("afjb_v23_1_weapon_scale", tonumber(profile.scale_multiplier) or 1.0, true) end)
    pcall(function() configui.setLabel("afjb_v23_1_weapon_title",
        "SELECTED WEAPON: " .. readable_weapon_asset_name(profile, key)) end)
    pcall(function() configui.setLabel("afjb_v23_1_weapon_metadata",
        "TYPE: " .. string.upper(tostring(profile.category or "tool"))
        .. "  |  FAMILY: " .. tostring(profile.family or "tool")
        .. "  |  TAG: " .. string.upper(tostring(profile.type_tag or
            V234.weapon_type_tag_from_asset(profile.asset or key, profile.category, profile.family)))
        .. "  |  MODE: " .. (profile.explicit_saved == true and "EXACT SAVED" or "AUTOMATIC TAG")
        .. "  |  BASELINE: " .. tostring(profile.inherited_from or "unknown")) end)
    pcall(function() configui.setLabel("afjb_v23_1_weapon_asset",
        "EXACT ASSET: " .. tostring(profile.asset or key)) end)
    pcall(V234.sync_category_editor,profile,key)
    S.weapon_profile_ui_sync = false
end

local function set_weapon_editor_enabled(enabled)
    for _, id in ipairs({
        "afjb_v382962_weapon_category", "afjb_v382962_category_use", "afjb_v382962_category_save",
        "afjb_v23_1_weapon_display_name", "afjb_v23_1_weapon_location",
        "afjb_v23_1_weapon_rotation", "afjb_v23_1_weapon_scale",
        "afjb_v23_1_weapon_reset_location", "afjb_v23_1_weapon_reset_rotation",
        "afjb_v23_1_weapon_reset_scale", "afjb_v23_1_weapon_reset_all",
        "afjb_v23_1_weapon_copy", "afjb_v23_1_weapon_paste",
        "afjb_v23_4_weapon_use_auto", "afjb_v23_4_weapon_make_type_default",
        "afjb_v23_1_weapon_log"
    }) do
        pcall(function() configui.disableWidget(id, not enabled) end)
    end
end

refresh_weapon_profile_editor = function(preferred_key)
    load_weapon_profiles()
    local entries = {}
    local migrated_scale = false
    for key, profile in pairs(S.weapon_profiles) do
        if type(profile) == "table" and type(profile.location) == "table" and type(profile.rotation) == "table" then
            if tonumber(profile.scale_multiplier) == nil then
                profile.scale_multiplier = 1.0
                migrated_scale = true
            end
            table.insert(entries, { key = key, profile = profile, label = weapon_profile_selector_label(profile, key) })
        end
    end
    if migrated_scale then save_weapon_profiles() end
    table.sort(entries, function(a, b)
        local al, bl = string.lower(a.label), string.lower(b.label)
        if al == bl then return tostring(a.key) < tostring(b.key) end
        return al < bl
    end)

    S.weapon_editor_keys = {}
    local labels = {}
    for index, entry in ipairs(entries) do
        S.weapon_editor_keys[index] = entry.key
        labels[index] = entry.label
    end
    S.weapon_editor_refreshing = true
    if #entries == 0 then
        configui.setSelections("afjb_v23_1_weapon_selector", { "No profiles yet - equip a weapon" })
        configui.setValue("afjb_v23_1_weapon_selector", 1, true)
        S.weapon_editor_selected_key = nil
        pcall(function() configui.setLabel("afjb_v23_1_weapon_title", "SELECTED WEAPON: none") end)
        pcall(function() configui.setLabel("afjb_v23_1_weapon_metadata", "Equip any weapon or tool once to create its exact profile automatically.") end)
        pcall(function() configui.setLabel("afjb_v23_1_weapon_asset", "EXACT ASSET: none") end)
        set_weapon_editor_enabled(false)
        S.weapon_editor_refreshing = false
        return
    end

    configui.setSelections("afjb_v23_1_weapon_selector", labels)
    local wanted = preferred_key or S.weapon_editor_selected_key or S.held_profile_key
    local selected_index = math.max(1, math.min(#entries,
        math.floor(tonumber(configui.getValue("afjb_v23_1_weapon_selector")) or 1)))
    for index, entry in ipairs(entries) do
        if entry.key == wanted then selected_index = index; break end
    end
    S.weapon_editor_selected_key = entries[selected_index].key
    configui.setValue("afjb_v23_1_weapon_selector", selected_index, true)
    sync_weapon_profile_editor_ui(entries[selected_index].profile, entries[selected_index].key)
    set_weapon_editor_enabled(true)
    S.weapon_editor_refreshing = false
end

local function sync_exact_weapon_profile_ui(profile)
    if type(profile) ~= "table" then return end
    if S.held_profile_key ~= nil then
        S.weapon_editor_selected_key = S.held_profile_key
        if refresh_weapon_profile_editor ~= nil then
            pcall(function() refresh_weapon_profile_editor(S.held_profile_key) end)
        end
    end
end

local function xyz(value)
    return { value.X, value.Y, value.Z }
end

local function pyr(value)
    return { value.Pitch, value.Yaw, value.Roll }
end

local function safe_address(object)
    if object == nil then return nil end
    local ok, value = pcall(function() return object:get_address() end)
    if ok and value ~= nil then return tostring(value) end
    return tostring(object)
end

local function safe_name(object)
    if object == nil then return "" end
    local ok, value = pcall(function() return object:get_short_name() end)
    if ok and value ~= nil then return tostring(value) end
    ok, value = pcall(function() return object:get_full_name() end)
    local full = (ok and value ~= nil) and tostring(value) or tostring(object)
    return full:match("%.([^%.%s]+)$") or full
end

local function safe_full_name(object)
    if object == nil then return "nil" end
    local ok, value = pcall(function() return object:get_full_name() end)
    if ok and value ~= nil then return tostring(value) end
    return tostring(object)
end

local function safe_property(object, property_name)
    if object == nil then return nil end
    local ok, value = pcall(function() return object[property_name] end)
    if ok then return value end
    return nil
end

local function safe_name_value(value)
    if value == nil then return "" end
    local ok, text = pcall(function() return value:to_string() end)
    if ok and text ~= nil then return tostring(text) end
    return tostring(value)
end

local function valid(object)
    local ok, value = pcall(function() return uevrUtils.getValid(object) end)
    return ok and value ~= nil
end

-- V184 performance. A HUD pass hands the same widget list to five readers
-- (hotbar, ten wrist layers, hide groups, cooking, reticle) and each of them
-- asked the engine for every widget's name and class again: about 75 ms every
-- 4 s in the V178 log (hud max_cpu_ms 101-109). While a pass runs, a widget's
-- text and address are read once and reused. The memo lives for one pass only
-- (V234.hud_pass_begin / hud_pass_end), so a destroyed widget whose address
-- is reused later can never be mistaken for the old one.
V234.widget_text_memo=nil
V234.widget_address_memo=nil
function V234.hud_pass_begin() V234.widget_text_memo={};V234.widget_address_memo={};V234.detached_set_now=nil end
function V234.hud_pass_end() V234.widget_text_memo=nil;V234.widget_address_memo=nil;V234.detached_set_now=nil end
-- lower-case "<instance name> <class full name>", or nil for a dead widget
function V234.widget_text(widget)
    local memo=V234.widget_text_memo
    if memo then
        local hit=memo[widget]
        if hit~=nil then return hit or nil end
    end
    local text=false
    if valid(widget) then
        local class_name=""
        pcall(function() class_name=safe_full_name(widget:get_class()) end)
        text=string.lower(safe_name(widget).." "..class_name)
    end
    if memo then memo[widget]=text end
    return text or nil
end
function V234.widget_address(widget)
    local memo=V234.widget_address_memo
    if memo then
        local hit=memo[widget]
        if hit~=nil then return hit end
    end
    local address=safe_address(widget)
    if memo and address~=nil then memo[widget]=address end
    return address
end

_G.AbioticFactorVR_V38.getHeldTrackingContext=function()
    if S.transition_active or not valid(S.held_component) or not valid(S.held_visual) then return nil end
    local current=safe_property(S.held_component,"StaticMesh") or safe_property(S.held_component,"SkeletalMesh") or safe_property(S.held_component,"SkeletalMeshAsset")
    if not valid(current) or safe_full_name(current)~=S.held_asset then return nil end
    return S.held_visual,S.held_asset,S.held_component,S.local_pawn,S.held_category
end

local function both_hands_exist()
    return valid(hands.getHandComponent(Handed.Left, "Arms"))
        and valid(hands.getHandComponent(Handed.Right, "Arms"))
end

-- UEVR's local-pawn shortcut can be temporarily nil after client travel to a
-- dedicated server even though the new PlayerController already possesses a
-- pawn. Resolve through the controller as a fallback so the VR presentation
-- can recover without a Lua/script restart.
local function pawn_from_controller(controller)
    if not valid(controller) then return nil end
    local candidates = {
        { "controller.Pawn", safe_property(controller, "Pawn") },
        { "controller.AcknowledgedPawn", safe_property(controller, "AcknowledgedPawn") },
        { "controller.Character", safe_property(controller, "Character") }
    }
    local getter = nil
    pcall(function() getter = controller:GetPawn() end)
    if valid(getter) then table.insert(candidates, 1, { "controller.GetPawn", getter }) end
    for _, entry in ipairs(candidates) do
        if valid(entry[2]) then return entry[2], entry[1] end
    end
    return nil
end

local function pawn_is_in_current_world(pawn)
    if not valid(pawn) then return false end
    local current_world = nil
    pcall(function() current_world = uevrUtils.get_world() end)
    if not valid(current_world) then return true end
    local pawn_world = nil
    pcall(function() pawn_world = pawn:GetWorld() end)
    if not valid(pawn_world) then return true end
    return safe_address(pawn_world) == safe_address(current_world)
end

function V234.controller_is_local(controller)
    if not valid(controller) then return false end
    local checked, is_local = false, false
    pcall(function()
        is_local = controller:IsLocalController() == true
        checked = true
    end)
    if checked then return is_local end
    local player = safe_property(controller, "Player")
    if valid(player) then
        local class_name = ""
        pcall(function() class_name = safe_full_name(player:get_class()) end)
        if string.find(class_name, "LocalPlayer", 1, true) ~= nil then return true end
    end
    return false
end

function V234.game_instance_local_controller()
    local world = nil
    pcall(function() world = uevrUtils.get_world() end)
    if not valid(world) then return nil end
    local game_instance = safe_property(world, "OwningGameInstance")
    if not valid(game_instance) then game_instance = safe_property(world, "GameInstance") end
    if not valid(game_instance) then return nil end

    local controller = nil
    pcall(function() controller = game_instance:GetFirstLocalPlayerController() end)
    if valid(controller) then return controller end

    local local_players = safe_property(game_instance, "LocalPlayers")
    if local_players ~= nil then
        pcall(function()
            for _, local_player in pairs(local_players) do
                local candidate = safe_property(local_player, "PlayerController")
                if valid(candidate) then
                    controller = candidate
                    break
                end
            end
        end)
    end
    return valid(controller) and controller or nil
end

local function scanned_local_controller()
    if S.player_controller_class == nil then
        S.player_controller_class = api:find_uobject("Class /Script/Engine.PlayerController")
    end
    if S.player_controller_class == nil then return nil end
    local all = nil
    pcall(function()
        all = UEVR_UObjectHook.get_objects_by_class(S.player_controller_class, false)
    end)
    if all == nil then return nil end
    for _, controller in pairs(all) do
        if valid(controller) and V234.controller_is_local(controller) then return controller end
    end
    return nil
end

local function get_local_pawn()
    -- V266: riding a vehicle. The game makes the vehicle your pawn; the character sits in
    -- it, unchanged. Until V265 that was handled like a new world: hands, wrist HUD, watch,
    -- reticle and held item were destroyed on getting in (no hands in a vehicle) and all
    -- built again on getting out (1.2-1.6 s of 130-420 ms frames in the 2026-11-23 log: the
    -- "lag when exiting vehicles"). Now the character stays the mod's pawn for the ride.
    local ride=S.v266_ride
    if ride~=nil then
        if valid(ride.character) and valid(ride.vehicle) and pawn_is_in_current_world(ride.character) then
            return ride.character,"v266_vehicle_ride"
        end
        S.v266_ride=nil
        S.waiting_for_character_pawn=false
        log("VEHICLE RIDE: ended (the vehicle or the character is gone); normal handling from here")
    end
    -- ClientRestart is the authoritative possession event on a network client.
    -- Prefer it while valid so a dedicated-server join does not depend on
    -- api:get_local_pawn(0) becoming populated at exactly the right frame.
    if valid(S.client_restart_pawn) and pawn_is_in_current_world(S.client_restart_pawn) then
        return S.client_restart_pawn, "client_restart.NewPawn"
    end

    local ok, pawn = pcall(function() return api:get_local_pawn(0) end)
    if ok and valid(pawn) and pawn_is_in_current_world(pawn) then
        return pawn, "uevr_local_pawn"
    end

    local controller = nil
    pcall(function() controller = api:get_player_controller(0) end)
    if valid(controller) then
        pawn, ok = pawn_from_controller(controller)
        if valid(pawn) and pawn_is_in_current_world(pawn) then return pawn, ok end
    end

    controller = V234.game_instance_local_controller()
    if valid(controller) then
        local game_pawn, source = pawn_from_controller(controller)
        if valid(game_pawn) and pawn_is_in_current_world(game_pawn) then
            return game_pawn, "game_instance." .. tostring(source or "Pawn")
        end
    end

    controller = scanned_local_controller()
    if valid(controller) then
        local scanned_pawn, source = pawn_from_controller(controller)
        if valid(scanned_pawn) and pawn_is_in_current_world(scanned_pawn) then
            return scanned_pawn, "scanned_local_pc." .. tostring(source or "Pawn")
        end
    end
    return nil, "no_local_possessed_pawn"
end

local function current_world_key()
    local world = nil
    pcall(function() world = uevrUtils.get_world() end)
    if not valid(world) then return nil end
    local persistent = safe_property(world, "PersistentLevel")
    return tostring(safe_address(world) or "world") .. "|" .. tostring(safe_address(persistent) or "level")
end

-- Only weapon bursts/source updates use this cheap identity guard. No actor,
-- component or world-object enumeration is performed here.
_G.AbioticFactorVR_V38.isHeldWorldCurrent=function()
    if S.transition_active or not valid(S.local_pawn) then return false end
    local world_key=current_world_key()
    if world_key==nil or S.world_key~=world_key then return false end
    local live=nil;local ok=pcall(function() live=api:get_local_pawn(0) end)
    return ok and valid(live) and safe_address(live)==safe_address(S.local_pawn)
end

local function controller_root_is_in_current_world(controller)
    if not valid(controller) then return false end
    local current_world = nil
    pcall(function() current_world = uevrUtils.get_world() end)
    if not valid(current_world) then return true end
    local owner = nil
    pcall(function() owner = controller:GetOwner() end)
    if not valid(owner) then return false end
    local owner_world = nil
    pcall(function() owner_world = owner:GetWorld() end)
    if not valid(owner_world) then return true end
    return safe_address(owner_world) == safe_address(current_world)
end

local function direct_component_distance(a, b)
    if not valid(a) or not valid(b) then return nil end
    local ok, distance = pcall(function()
        return uevrUtils.distanceBetween(
            a:K2_GetComponentLocation(),
            b:K2_GetComponentLocation()
        )
    end)
    if ok then return distance end
    return nil
end

local function raw_vec3(x, y, z)
    local value = UEVR_Vector3f.new()
    value.x = x
    value.y = y
    value.z = z
    return value
end

-- Position fitting uses the raw tracking state. Stable-pivot mode converts the
-- saved fit from a per-hand neutral frame before native pose evaluation, so
-- wrist rotation does not turn the fitted translation into a lever arm.
function V234.copy_hand_position(value)
    return {X=tonumber(value.X) or 0,Y=tonumber(value.Y) or 0,Z=tonumber(value.Z) or 0},false
end
S.controller_locked_hands=true
S.hand_forward_cm=30.0
V234.hand_anchor=require("libs/abiotic_hand_anchor").new()
V234.fit_diagnostics=require("libs/abiotic_fit_diagnostics")
function V234.saved_hand_position_offset(hand)
    local cfg = S.settings
    if cfg.independent_hand_calibration == true then
        local direct = hand == Handed.Left and cfg.independent_left_location or cfg.independent_right_location
        if direct ~= nil then
            local bounded=V234.copy_hand_position(direct)
            return bounded
        end
    end
    local both = cfg.both_location
    local base = cfg.left_location
    if hand == Handed.Left then
        local live = cfg.live_left_location_delta
        local enabled = cfg.live_left_hand_tuning == true
        local bounded=V234.copy_hand_position({
            X = both.X + base.X + (enabled and live.X or 0.0),
            Y = both.Y + base.Y + (enabled and live.Y or 0.0),
            Z = both.Z + base.Z + (enabled and live.Z or 0.0)
        })
        return bounded
    end
    local delta = cfg.right_location_delta
    local bounded=V234.copy_hand_position({
        X = both.X + base.X + delta.X,
        Y = both.Y - base.Y + delta.Y,
        Z = both.Z + base.Z + delta.Z
    })
    return bounded
end
function V234.raw_hand_position_offset(hand)
    if S.controller_owned_hands then
        return hand==Handed.Left and S.settings.controller_local_left
            or S.settings.controller_local_right
    end
    -- The native controller state is exact. Visual wrist correction is applied
    -- after tracking in world space, independent of controller rotation.
    if S.controller_locked_hands==true then return {X=0,Y=0,Z=0} end
    return V234.saved_hand_position_offset(hand)
end

V234.profile_catalog=require("libs/abiotic_profile_catalog")
V234.profile_provenance=require("libs/abiotic_profile_provenance")
V234.category_module=require("libs/abiotic_category_profiles")
V234.grip_style=require("libs/abiotic_grip_style")
V234.screen_effect_module=require("libs/abiotic_screen_effect_cache")
V234.category_preferred=require("libs/abiotic_category_preferred")
V234.watch_face_module=require("libs/abiotic_watch_face")
V234.watch_proxy_module=require("libs/abiotic_watch_proxy")
V234.material_module=require("libs/abiotic_material_names")
V234.material_names=V234.material_module.new(callbacks,function(name,data)
    uevr.api:dispatch_custom_event(name,data)
end,log)
V234.world_surface=require("libs/abiotic_world_surface").new({
    valid=valid, property=safe_property, name=safe_full_name, key=safe_address,
    names=V234.material_names, score=V234.material_module.colour_score,
    fname=uevrUtils.fname_from_string, log=log,
    lookup=function(name) return uevr.api:find_uobject(name) end,
    basic=function() return uevrUtils.find_required_object("Material /Engine/BasicShapes/BasicShapeMaterial.BasicShapeMaterial") end,
    color=uevrUtils.color_from_rgba,
    vectors=function(material) return V234.v223_material_colours(material) end,
    solid=function(r,g,b) return V234.v223_solid_picture(r,g,b) end})
-- V223: the colour and glow values a game material sets (its own first, then
-- what it inherits). Read once per material; a few property reads, no scans.
function V234.v223_material_colours(material)
    if not valid(material) then return {} end
    V234.v223_colour_cache=V234.v223_colour_cache or {}
    local id=safe_full_name(material)
    local cached=V234.v223_colour_cache[id]
    if cached then return cached end
    local out,seen={},{}
    local m=material
    for depth=1,8 do
        if not valid(m) then break end
        local read,why=pcall(function()
            -- the shader itself (the last one in the chain) has no such list
            if string.find(safe_full_name(m),"Material ",1,true)==1 then return end
            local values=m.VectorParameterValues
            if values==nil then return end
            local count=#values
            for i=0,math.min(count,48) do
                pcall(function()
                    local v=values[i];if v==nil then return end
                    local info=v.ParameterInfo
                    local name=info and info.Name or v.ParameterName
                    if name==nil then return end
                    local text=tostring(name);pcall(function() text=name:to_string() end)
                    local key=string.lower(text)
                    if seen[key] then return end
                    local c=v.ParameterValue
                    local r,g,b,a=tonumber(c.R),tonumber(c.G),tonumber(c.B),tonumber(c.A)
                    if r and g and b then seen[key]=true;out[#out+1]={name=text,r=r,g=g,b=b,a=a or 1} end
                end)
            end
        end)
        if not read and not out.unreadable then out.unreadable=tostring(why) end
        m=safe_property(m,"Parent")
    end
    -- the game's own live surfaces can change; only fixed assets are remembered
    if not string.find(id,"MaterialInstanceDynamic ",1,true) then
        V234.v223_colour_count=(V234.v223_colour_count or 0)+1
        if V234.v223_colour_count>256 then V234.v223_colour_cache={};V234.v223_colour_count=0 end
        V234.v223_colour_cache[id]=out
    end
    return out
end
-- V223: a tiny one-colour picture, made once per colour and kept while in use.
function V234.v223_solid_picture(r,g,b)
    V234.v223_pictures=V234.v223_pictures or {}
    local key=string.format("%.2f,%.2f,%.2f",r,g,b)
    local have=V234.v223_pictures[key]
    if valid(have) then return have end
    local lib=uevrUtils.find_default_instance("Class /Script/Engine.KismetRenderingLibrary")
    local world=uevrUtils.get_world()
    if not valid(lib) or not valid(world) then return nil end
    local colour=uevrUtils.color_from_rgba(r,g,b,1)
    local made=lib:CreateRenderTarget2D(world,4,4,2,colour,false) -- 2 = plain 8-bit colour
    if not valid(made) then return nil end
    pcall(function() lib:ClearRenderTarget2D(world,made,colour) end)
    V234.v223_picture_count=(V234.v223_picture_count or 0)+1
    if V234.v223_picture_count>96 then V234.v223_pictures={};V234.v223_picture_count=1 end
    V234.v223_pictures[key]=made
    return made
end
V234.callback_cost=require("libs/abiotic_callback_cost").new()
-- V251: the performance monitor (Performance page; off by default). Every
-- stage timed for the log line above is also given to it while it is on.
V234.perf=require("libs/abiotic_perf").shared()
V234.callback_cost.tap=V234.perf
-- V251: how often the hands / held-item pass does its work (Performance page).
-- walk_r / walk_o: every how many passes the whole character is walked again
-- (item on r_gun / anything else); body: every how many of the other passes
-- the upkeep (hands, watch, held item re-applied) runs. The change checks run
-- on EVERY pass (ten a second) at every level, and a change is a full pass at once.
V234.v251_levels={{walk_r=3,walk_o=5,body=1},{walk_r=10,walk_o=10,body=3},{walk_r=20,walk_o=20,body=5}}
function V234.v251_level()
    return V234.v251_levels[tonumber(_G.AbioticFactorVR_V38.afvr_pawn_level) or 2] or V234.v251_levels[2]
end
-- V81: load at startup. UEVR drops the script search path later, so a require() inside a gameplay callback fails (same fault as V70).
V234.native_reticle_policy=require("libs/abiotic_native_reticle_policy")
V234.hud_discovery_cache=require("libs/abiotic_hud_discovery_cache").new(valid)
V234.HUD_SLICE=40 -- V198: widgets read per frame during a routine look
V234.HUD_SLICE_KNOWN=400 -- V251: already-known widgets passed over per frame on a look for new ones
V234.transform_guard=require("libs/abiotic_transform_guard")
V234.profile_seeds=require("libs/abiotic_profile_seeds")
V234.native_fire_origin_enabled=true -- Cached ranged source sockets follow accepted proxy; validated lexical context, no scans/reparenting.
V234.origin_setters=require("libs/abiotic_origin_setters").new(uevrUtils)
V234.barrel_rotation=require("libs/abiotic_barrel_rotation").new(uevrUtils)
V234.category_refresh=require("libs/abiotic_category_refresh")
V234.pistol_defaults=require("libs/abiotic_pistol_defaults")
V234.barrel_bridge=require("libs/afvr_v37_weapon_bridge")
V234.v217_fo_deps={valid=valid,key=safe_address,property=safe_property,
    -- V251: the light update (see the library). Off: _G.AbioticFactorVR_V38.afvr_origin_light=false
    clock=os.clock,
    light=function() return _G.AbioticFactorVR_V38.afvr_origin_light~=false end,
    precise=function() return os.clock()-(S.v205_trigger_at or -10)<0.6 end,
    resolve_socket=function(c) return V234.barrel_bridge.findMuzzleSocket(c) end,
    socket_location=function(c,n) return c:GetSocketLocation(uevrUtils.fname_from_string(n)) end,
    socket_world_rotation=function(c,n) return c:GetSocketRotation(uevrUtils.fname_from_string(n)) end,
    -- V95: the socket must be read relative to the gun itself (space 2,
    -- component). It was read relative to the CHARACTER (space 1, actor), so
    -- every update placed the hidden gun from its own previous position and
    -- it wandered off - measured 4.7 km from the visible gun in the V94 run.
    -- S.v95_socket_space=1 (menu switch) gives the old behaviour back.
    socket_local_rotation=function(c,n) return c:GetSocketTransform(uevrUtils.fname_from_string(n),S.v95_socket_space or 2).Rotation end,
    root_rotation=function(w,l) return V234.barrel_rotation.root(w,l) end,
    socket_local=function(c,n) return c:GetSocketTransform(uevrUtils.fname_from_string(n),S.v95_socket_space or 2).Translation end,
    rotate=function(v,r) return uevrUtils.rotateVector(v,r) end,
    allowed=function() return _G.AbioticFactorVR_V38.isHeldWorldCurrent() end,
    context=function() return _G.AbioticFactorVR_V38.getHeldTrackingContext() end,
    asset=function(c)
        local mesh=safe_property(c,"SkeletalMesh") or safe_property(c,"StaticMesh")
        return valid(mesh) and safe_full_name(mesh) or nil
    end,
    location=function(c) return c:K2_GetComponentLocation() end,rotation=function(c) return c:K2_GetComponentRotation() end,
    scale=function(c) return c:K2_GetComponentScale() end,
    set_pose=function(c,l,r) V234.origin_setters:world(c,l,r) end,
    set_scale=function(c,v) V234.origin_setters:scale(c,v) end,
    set_relative=function(c,l,r,scale) V234.origin_setters:relative(c,l,r,scale) end,log=log,
    -- V216: once per gun, how the GAME holds it and how the VR fit holds it, raw.
    -- (To check whether the game's own grip can place guns without hand-fitting.)
    -- V217: taken 1.5 s and 4 s after the gun is drawn (the V216 reading was on
    -- the first frame: the draw animation was still playing and the VR gun had
    -- not been placed yet).
    on_first=function(a,source,proxy,asset)
        V234.v216_grip_logged=V234.v216_grip_logged or {}
        local key=tostring(asset)
        -- V218: a gun whose game grip is not known yet is also read then (and remembered)
        -- V259: the long GAME GRIP study lines only on request (afvr_grip_study=true)
        local need_log=_G.AbioticFactorVR_V38.afvr_grip_study==true and not V234.v216_grip_logged[key]
        local need_grip=V234.game_grip~=nil and V234.game_grip:wanted(asset)
        if not need_log and not need_grip then return end
        V234.v216_grip_logged[key]=true
        local now=os.clock()
        local due=V234.game_grip_lib and V234.game_grip_lib.DUE or {1.5,4.0}
        V234.v217_grip_pending={a=a,source=source,proxy=proxy,asset=asset,due={now+due[1],now+due[2]},n=0,log=need_log,grip=need_grip}
    end,
    grip_sample=function(a,source,proxy,asset,tag)
        local key=tostring(asset)
        local function nm(f) local out="?";pcall(function() out=f:to_string() end);return out end
        local function v3(v) if not v then return "?" end;return string.format("%.2f,%.2f,%.2f",v.X or v.x or 0,v.Y or v.y or 0,v.Z or v.z or 0) end
        local function r3(r) if not r then return "?" end;return string.format("%.2f,%.2f,%.2f",r.Pitch or 0,r.Yaw or 0,r.Roll or 0) end
        local function q4(q) if not q then return "?" end;return string.format("%.4f,%.4f,%.4f,%.4f",q.X or q.x or 0,q.Y or q.y or 0,q.Z or q.z or 0,q.W or q.w or 1) end
        local function tf(c,name,space)
            local out="?"
            pcall(function() local t=c:GetSocketTransform(uevrUtils.fname_from_string(name),space);out="T="..v3(t.Translation).." Q="..q4(t.Rotation).." S="..v3(t.Scale3D) end)
            return out
        end
        local parent=safe_property(source,"AttachParent")
        local socket="?";pcall(function() socket=nm(source.AttachSocketName) end)
        local parts={"GAME GRIP "..tostring(tag).." | "..tostring(key:match("[^/%.]+$") or key)}
        parts[#parts+1]="game_gun_on="..tostring(valid(parent) and safe_full_name(parent):match("[^%.]+$") or "?").." socket="..socket
        parts[#parts+1]="game_gun_rel loc="..v3(a.location).." rot="..r3(a.rotation).." scale="..v3(a.scale)
        if valid(parent) then
            parts[#parts+1]="game_socket_in_arms "..tf(parent,socket,2)
            parts[#parts+1]="game_r_hand_in_arms "..tf(parent,"r_hand",2)
            parts[#parts+1]="game_r_gun_in_arms "..tf(parent,"r_gun",2)
        end
        local pp=safe_property(proxy,"AttachParent")
        local ps="?";pcall(function() ps=nm(proxy.AttachSocketName) end)
        parts[#parts+1]="vr_gun_on="..tostring(valid(pp) and safe_full_name(pp):match("[^%.]+$") or "?").." socket="..ps
        local pl,pr,psc=nil,nil,nil
        pcall(function() pl=proxy.RelativeLocation;pr=proxy.RelativeRotation;psc=proxy.RelativeScale3D end)
        parts[#parts+1]="vr_gun_rel loc="..v3(pl).." rot="..r3(pr).." scale="..v3(psc)
        if valid(pp) then pcall(function() parts[#parts+1]="vr_gun_parent_world loc="..v3(pp:K2_GetComponentLocation()).." rot="..r3(pp:K2_GetComponentRotation()).." scale="..v3(pp:K2_GetComponentScale()) end) end
        parts[#parts+1]="vr_gun_grip_socket_world "..tf(proxy,"Grip",0).." vr_gun_muzzle_world "..tf(proxy,"Muzzle",0)
        pcall(function() local src=source;parts[#parts+1]="game_gun_world_now loc="..v3(src:K2_GetComponentLocation()).." rot="..r3(src:K2_GetComponentRotation()) end)
        pcall(function() parts[#parts+1]="game_arms_world loc="..v3(parent:K2_GetComponentLocation()).." rot="..r3(parent:K2_GetComponentRotation()).." | game_r_hand_world "..tf(parent,"r_hand",0).." | game_r_gun_world "..tf(parent,"r_gun",0) end)
        pcall(function() parts[#parts+1]="vr_gun_world loc="..v3(proxy:K2_GetComponentLocation()).." rot="..r3(proxy:K2_GetComponentRotation()).." scale="..v3(proxy:K2_GetComponentScale()) end)
        pcall(function()
            local hand=hands.getHandComponent(Handed.Right,"Arms")
            if valid(hand) then
                parts[#parts+1]="vr_hand="..tostring(safe_full_name(hand):match("[^%.]+$"))
                parts[#parts+1]="vr_r_hand_world "..tf(hand,"r_hand",0)
                parts[#parts+1]="vr_r_gun_world "..tf(hand,"r_gun",0)
                parts[#parts+1]="vr_r_hand_in_arms "..tf(hand,"r_hand",2)
                parts[#parts+1]="vr_r_gun_in_arms "..tf(hand,"r_gun",2)
            end
        end)
        log(table.concat(parts," | "))
    end}
V234.fire_origin=require("libs/abiotic_fire_origin").new(V234.v217_fo_deps)
V234.v217_grip_sample=V234.v217_fo_deps.grip_sample
-- V218: guns held the way the game holds them (libs/abiotic_game_grip.lua).
-- Settings: _G.AbioticFactorVR_V38.afvr_game_hold (Public Page > WEAPONS).
V234.game_grip_lib=require("libs/abiotic_game_grip")
V234.game_grip=V234.game_grip_lib.new({
    load=function() return json.load_file(V234.game_grip_lib.FILE) end,
    save=function(t) json.dump_file(V234.game_grip_lib.FILE,t,4) end,log=log})
-- location, rotation (in the hand's own space) for this gun, or nil = its own fit
V234.v218_game_hold=function(asset,kind,fit_rot)
    local grip,short=V234.game_grip:get(asset)
    local l,r,how=V234.game_grip_lib.resolve(_G.AbioticFactorVR_V38.afvr_game_hold,grip,short,kind,fit_rot)
    local sig=tostring(short).."|"..tostring(how)
    if V234.v218_logged~=sig then
        V234.v218_logged=sig
        log(string.format("GAME HOLD | %s | %s%s",tostring(short),tostring(how),
            l and string.format(" | place=%.1f,%.1f,%.1f | turn=%.1f,%.1f,%.1f",l.X,l.Y,l.Z,r.Pitch,r.Yaw,r.Roll) or " | the gun's own fit is used"))
    end
    V234.v218_how=how
    return l,r,how
end
-- V219: the wrist turn. The gun stays straight along the controller; the visible
-- RIGHT hand (its r_hand bone, in the hand model's own space) is turned so it
-- holds the gun exactly as the game does. target=nil puts the bone back.
-- The gun does not move with the bone: its anchor sits on the hand model itself.
V234.v219_wrist_write=function(hand,bone,p,r)
    hand:SetBoneLocationByName(bone,uevrUtils.vector(p.X,p.Y,p.Z),1)
    hand:SetBoneRotationByName(bone,uevrUtils.rotator(r.Pitch,r.Yaw,r.Roll),1)
end
V234.v219_wrist_set=function(target)
    local hand=select(1,V234.get_authoritative_right_hand())
    local st=V234.v219_wrist
    if hand==nil then V234.v219_wrist=nil;return false end
    local bone=V234.find_right_wrist_bone(hand)
    local ref=S.aim_reference_transform
    if bone==nil or type(ref)~="table" or type(ref.location)~="table" or type(ref.rotation)~="table" then
        if not target then V234.v219_wrist=nil end -- nothing to put back onto
        return false
    end
    if not target then
        if not st then return true end
        V234.v219_wrist=nil
        -- a new hand model starts at rest already: only the one that was turned is put back
        if st.hand_key==safe_address(hand) then
            local ok,err=pcall(V234.v219_wrist_write,hand,bone,ref.location,ref.rotation)
            if not ok then log("GAME HOLD wrist: could not put the hand back: "..tostring(err)) end
            V234.right_wrist_guard=nil
        end
        return true
    end
    local ok,err=pcall(V234.v219_wrist_write,hand,bone,target.p,target.r)
    if not ok then
        V234.v219_wrist_failures=(V234.v219_wrist_failures or 0)+1
        if V234.v219_wrist_failures<=3 then log("GAME HOLD wrist: turn failed: "..tostring(err)) end
        return false
    end
    V234.v219_wrist={hand_key=safe_address(hand),p=target.p,r=target.r,q=target.q,asset=S.held_asset}
    -- the wrist watchdog now keeps THIS rotation
    pcall(V234.capture_right_wrist_rotation_guard,"game_hold_wrist")
    return true
end
-- a few times a second: is the hand still turned the way it was set?
V234.v219_wrist_check=function()
    local st=V234.v219_wrist
    if not st then return end
    local now=os.clock()
    if now<(V234.v219_wrist_next or 0) then return end
    V234.v219_wrist_next=now+0.25
    if S.held_asset~=st.asset then V234.v219_wrist_set(nil);return end
    local hand=select(1,V234.get_authoritative_right_hand())
    if hand==nil or safe_address(hand)~=st.hand_key then V234.v219_wrist=nil;return end
    local bone=V234.find_right_wrist_bone(hand);if bone==nil then return end
    local ok,off=pcall(function()
        local t=hand:GetBoneTransformByName(bone,1)
        local l,q=t.Translation,t.Rotation
        local d=math.sqrt((l.X-st.p.X)^2+(l.Y-st.p.Y)^2+(l.Z-st.p.Z)^2)
        local dot=math.abs(q.X*st.q.X+q.Y*st.q.Y+q.Z*st.q.Z+q.W*st.q.W)
        return d>0.3 or dot<0.9997
    end)
    if ok and off then
        V234.v219_wrist_repairs=(V234.v219_wrist_repairs or 0)+1
        pcall(V234.v219_wrist_write,hand,bone,st.p,st.r)
        pcall(V234.capture_right_wrist_rotation_guard,"game_hold_wrist")
    end
end
-- V222: melee weapons, tools and other items. The game's own (hidden) item is
-- where the game holds it; its place and rotation seen from the game's hand
-- bone is the game's grip, whatever socket or offset the game uses.
V234.v222_read_world_grip=function(_,source)
    local parent=safe_property(source,"AttachParent")
    local arms=nil
    local bone=uevrUtils.fname_from_string("r_hand")
    for _=1,3 do
        if not valid(parent) then break end
        local has=false
        pcall(function() has=parent.GetBoneIndex~=nil and parent:GetBoneIndex(bone)~=-1 end)
        if has then arms=parent;break end
        parent=safe_property(parent,"AttachParent")
    end
    if not arms and valid(S.fp_arms) then arms=S.fp_arms end
    if not arms then return nil,nil,"the game's arms were not found for this item" end
    local swinging=false;pcall(function() swinging=S.local_pawn.PerformingMeleeSwing==true end)
    if swinging then return nil,nil,"wait" end
    local h=arms:GetSocketTransform(bone,0)
    local lib=V234.game_grip_lib
    local p,q=lib.relative_world(h.Translation,h.Rotation,source:K2_GetComponentLocation(),lib.quat_from_rotator(source:K2_GetComponentRotation()))
    if not p then return nil,nil,"the reading was not usable (the game's item is not near its hand)" end
    return p,q
end
-- asks for the readings of an item whose game grip is not known yet
V234.v222_want_item_grip=function()
    local asset=S.held_asset
    if asset==nil or not valid(S.held_component) or not valid(S.held_visual) then return end
    local gp=V234.v217_grip_pending
    if gp and gp.asset==asset then return end
    V234.v222_failed=V234.v222_failed or {}
    local short=V234.game_grip_lib.short(asset)
    if V234.v222_failed[short] or not V234.game_grip:wanted(asset) then return end
    local sh=_G.AbioticFactorVR_V38.afvr_game_hold
    if type(sh)=="table" and (sh.on==false or sh.items==false) then return end
    local now=os.clock()
    local due=V234.game_grip_lib.DUE
    V234.v217_grip_pending={kind="world",source=S.held_component,proxy=S.held_visual,asset=asset,due={now+due[1],now+due[2]},n=0,log=false,grip=true,waits=0}
end
-- the game's grip, read now from the hidden first-person arms (nil = not usable)
V234.v218_read_game_grip=function(a,source)
    local parent=safe_property(source,"AttachParent")
    if not valid(parent) then return nil,nil,"the gun is not on the game's arms" end
    local socket="?";pcall(function() socket=source.AttachSocketName:to_string() end)
    if socket~="r_gun" then return nil,nil,"the game holds it on '"..tostring(socket).."', not r_gun" end
    local l,r=a.location or {},a.rotation or {}
    if math.abs(l.X or 0)+math.abs(l.Y or 0)+math.abs(l.Z or 0)>0.05 or math.abs(r.Pitch or 0)+math.abs(r.Yaw or 0)+math.abs(r.Roll or 0)>0.05 then
        return nil,nil,"the game gives this gun an offset of its own"
    end
    local h=parent:GetSocketTransform(uevrUtils.fname_from_string("r_hand"),2)
    local g=parent:GetSocketTransform(uevrUtils.fname_from_string("r_gun"),2)
    local p,q=V234.game_grip_lib.relative(h.Translation,h.Rotation,g.Translation,g.Rotation)
    if not p then return nil,nil,"the reading was not usable" end
    return p,q
end
-- V214: bullets go where the barrel points (see libs/abiotic_true_aim.lua).
-- Off: Public Page, or _G.AbioticFactorVR_V38.afvr_true_aim=false
V234.true_aim=require("libs/abiotic_true_aim").new({valid=valid,
    pawn=function() return S.local_pawn end,
    ranged=function() return S.held_category=="ranged" and not S.transition_active and _G.AbioticFactorVR_V38.isHeldWorldCurrent() end,
    anchor=function() local f=_G.AbioticFactorVR_V38.getBarrelFxAnchor;if type(f)~="function" then return nil end;return f() end,
    trace=function(pawn,a,b)
        V234.v214_ksys=V234.v214_ksys or uevrUtils.find_default_instance("Class /Script/Engine.KismetSystemLibrary")
        V234.v214_hit=V234.v214_hit or uevrUtils.get_reuseable_struct_object("ScriptStruct /Script/Engine.HitResult")
        local hit=V234.v214_hit
        if not V234.v214_ksys or not hit then return nil end
        V234.v214_color=V234.v214_color or {R=0,G=0,B=0,A=0}
        -- channel 3 = the one the game's own bullet line uses
        if V234.v214_ksys:LineTraceSingle(pawn,uevrUtils.vector(a.X,a.Y,a.Z),uevrUtils.vector(b.X,b.Y,b.Z),3,false,{},0,hit,true,V234.v214_color,V234.v214_color,0.0)~=true then return nil end
        local p=hit.ImpactPoint
        local x,y,z=tonumber(p and p.X),tonumber(p and p.Y),tonumber(p and p.Z)
        if not x or not y or not z or (x==0 and y==0 and z==0) then p=hit.Location;x,y,z=tonumber(p and p.X),tonumber(p and p.Y),tonumber(p and p.Z) end
        if not x or not y or not z or x~=x or (x==0 and y==0 and z==0) then
            local dist=tonumber(hit.Distance)
            if not dist or dist<=0 then return nil end
            local dx,dy,dz=b.X-a.X,b.Y-a.Y,b.Z-a.Z;local n=math.sqrt(dx*dx+dy*dy+dz*dz)
            return {X=a.X+dx/n*dist,Y=a.Y+dy/n*dist,Z=a.Z+dz/n*dist}
        end
        return {X=x,Y=y,Z=z}
    end,
    set_relative_rotation=function(c,r) c:K2_SetRelativeRotation(uevrUtils.rotator(r.Pitch,r.Yaw,r.Roll),false,V234.origin_setters:hit_result(),false) end,
    set_world_location=function(c,v) c:K2_SetWorldLocation(uevrUtils.vector(v.X,v.Y,v.Z),false,V234.origin_setters:hit_result(),false) end,
    set_relative_location=function(c,v) c:K2_SetRelativeLocation(uevrUtils.vector(v.X,v.Y,v.Z),false,V234.origin_setters:hit_result(),false) end,
    log=log,clock=os.clock})
-- V236: where the bullets will land (for the scope picture)
_G.AbioticFactorVR_V38.getTrueAimPoint=function()
    local t=V234.true_aim
    local a=t and t.enabled~=false and t.active or nil
    if a and a.point then return a.point end
    return nil
end
-- one due reading of the game's grip (V217 guns, V222 items)
V234.v222_grip_due=function(gp)
    gp.n=gp.n+1
    if gp.grip then
        -- V222: an item is not read during a swing or just after the trigger (it is moving in the hand)
        local busy=gp.kind=="world" and os.clock()-(S.v205_trigger_at or -10)<1.0
        local ok,p,q,why=true,nil,nil,"wait"
        if not busy then ok,p,q,why=pcall(gp.kind=="world" and V234.v222_read_world_grip or V234.v218_read_game_grip,gp.a,gp.source) end
        if ok and not p and why=="wait" and (gp.waits or 0)<20 then
            gp.waits=(gp.waits or 0)+1;gp.n=gp.n-1;gp.due[gp.n+1]=os.clock()+0.5
            return
        end
        if ok and p then
            local changed=V234.game_grip:put(gp.asset,p,q,gp.n>=2)
            log(string.format("GAME HOLD read %d of 2 | %s | place=%.2f,%.2f,%.2f | changed=%s",gp.n,V234.game_grip_lib.short(gp.asset),p.X,p.Y,p.Z,tostring(changed)))
            if changed and V234.v218_reapply then V234.v218_logged=nil;pcall(V234.v218_reapply) end
        else
            log("GAME HOLD read failed | "..V234.game_grip_lib.short(gp.asset).." | "..tostring(ok and why or p).." | its own fit stays")
            gp.grip=false
            if gp.kind=="world" then V234.v222_failed=V234.v222_failed or {};V234.v222_failed[V234.game_grip_lib.short(gp.asset)]=true end
        end
    end
    if gp.log then pcall(V234.v217_grip_sample,gp.a,gp.source,gp.proxy,gp.asset,gp.n==1 and "1.5s" or "4s") end
    if gp.n>=2 then V234.v217_grip_pending=nil end
end
V234.v214_true_aim_tick=function(after)
    local sh=_G.AbioticFactorVR_V38
    if not after then pcall(V234.v219_wrist_check) end
    -- V217: the delayed grip readings
    local gp=V234.v217_grip_pending
    if gp and not after then
        if S.held_asset~=gp.asset or not valid(gp.source) or not valid(gp.proxy) then
            V234.v217_grip_pending=nil
            if gp.n==0 and gp.log and V234.v216_grip_logged then V234.v216_grip_logged[tostring(gp.asset)]=nil end -- put away too soon: read it next time
        elseif os.clock()>=gp.due[gp.n+1] then
            pcall(V234.v222_grip_due,gp)
        end
    end
    local t=V234.true_aim
    t.enabled=sh.afvr_true_aim~=false
    t.projectile=sh.afvr_true_aim_projectile~=false
    t.recoil=tonumber(sh.afvr_true_aim_recoil) or 1
    if not t.active and (S.held_category~="ranged" or not t.enabled) then return end
    -- after the game's tick it is only needed around a shot
    if after and t.active and os.clock()-(S.v205_trigger_at or -10)>=0.6 then return end
    local started=os.clock();t:update();V234.callback_cost:add("aim",os.clock()-started)
end
_G.AbioticFactorVR_V38.isWeaponInputBlocked=function()
    return S.vr_pointer_active==true or S.pc_overlay_active==true or S.respawn_window_active==true or S.transition_active==true
end
_G.AbioticFactorVR_V38.syncFireOrigin=function()
    if not V234.native_fire_origin_enabled then return false end
    return V234.fire_origin:update()
end
V234.profile_save_queue=require("libs/abiotic_profile_save_queue").new(function(path,value)
    return json.dump_file(path,value,4)
end,log)
if callbacks.on_script_reset then callbacks.on_script_reset(function() V234.profile_save_queue:flush(true);pcall(function() V234.true_aim:restore() end);pcall(function() V234.v219_wrist_set(nil) end) end) end
_G.AbioticFactorVR_V38.flushProfileSaves=function() V234.profile_save_queue:flush(true) end
V234.menu_trigger=require("libs/abiotic_menu_trigger").new()
-- V187: the game's rebind box would save the VR pointer's click as "Left Mouse Button".
pcall(function()
    V234.bind_guard=require("libs/abiotic_bind_guard").new({
        find_class=function(name) return uevr.api:find_uobject(name) end,
        instances=function(cls) return cls:get_objects_matching(false) end,
        on_screen=function(o) return o:IsInViewport()==true end,
        escape=function() keyboard.setInput("KeyPress","ESCAPE");return true end,
        release=function() V234.viewport_mouse_button(false);S.vr_pointer_native_mouse_down=false end,
        log=function(t) log(t) end})
end)
-- V96: loaded here, not in the controller callback (see the PC block there).
pcall(function() V234.pc_stick=require("libs/abiotic_stick_hold").new() end)
V234.hand_mount=require("libs/abiotic_hand_mount")
V234.respawn_nav=require("libs/abiotic_respawn_nav").new()
V234.respawn_screen=require("libs/abiotic_respawn_screen")
V234.wrist_pivot = require("libs/abiotic_wrist_pivot").new(uevr.params.vr, callbacks, log, function(name,data)
    uevr.api:dispatch_custom_event(name,data)
end)
function V234.capture_controller_hand_mount(hand,component)
    local ok,t=pcall(function()
        local bone=uevrUtils.fname_from_string(hand==Handed.Left and "l_hand" or "r_hand")
        if component:GetBoneIndex(bone)==-1 then return nil end
        -- PoseableMesh's editable BoneSpaceTransforms are authoritative. The
        -- inherited socket API returned the 53 cm reference pose in V47.
        return component:GetBoneTransformByName(bone,1)
    end)
    local v=ok and t and t.Translation
    local scale=safe_property(component,"RelativeScale3D")
    if not scale then return false end
    local accepted=V234.hand_mount.is_small_mount(v,scale)
    if not accepted then
        -- Never create a long lever from a reference/stale skeletal pose.
        -- Keep controller tracking active at zero model translation instead.
        v={X=0,Y=0,Z=0}
    end
    S.controller_hand_mounts[hand]={component=safe_address(component),
        wrist={X=v.X,Y=v.Y,Z=v.Z},scale={X=scale.X,Y=scale.Y,Z=scale.Z}}
    log("HAND MOUNT: "..(hand==Handed.Left and "LEFT" or "RIGHT")
        .." component_wrist_cm="..string.format("%.3f,%.3f,%.3f",v.X,v.Y,v.Z)
        .." | pose_source=GetBoneTransformByName_component | pose_accepted="..tostring(accepted)
        .." | basis=native_tracking_quaternion | max_automatic_offset_cm=15")
    return true
end
function V234.apply_raw_hand_position_offset(hand)
    if S.controller_owned_hands then
        local component=S.raw_tracking_components[hand]
        local grip=S.raw_grip_references[hand]
        if not valid(component) or not valid(grip)
            or safe_address(safe_property(component,"AttachParent"))~=safe_address(grip) then return false end
        local mount=S.controller_hand_mounts[hand]
        if not mount or mount.component~=safe_address(component) then return false end
        -- V300 solid world: a weapon lying against something turns the hand about the wrist
        local offset=V234.hand_mount.location(mount.wrist,mount.scale,V234.raw_hand_position_offset(hand))
        if not offset then return false end
        -- V299 solid world: a hand stopped by a wall is shown this far from its controller
        local held_back=V234.solid and V234.solid.block[hand]
        if held_back then offset.X=offset.X+held_back.X;offset.Y=offset.Y+held_back.Y;offset.Z=offset.Z+held_back.Z end
        return pcall(function() uevrUtils.set_component_relative_location(component,offset) end)
    end
    local state = S.raw_tracking_states[hand]
    if state == nil then return false end
    local ok,result=pcall(V234.wrist_pivot.bind,V234.wrist_pivot,hand,state,V234.raw_hand_position_offset(hand))
    if not ok then S.raw_tracking_failures=S.raw_tracking_failures+1 end
    return ok and result
end

function V234.apply_all_raw_hand_position_offsets()
    local left_ok = V234.apply_raw_hand_position_offset(Handed.Left)
    local right_ok = V234.apply_raw_hand_position_offset(Handed.Right)
    return left_ok and right_ok
end

local function raw_quat(x, y, z, w)
    local value = UEVR_Quaternionf.new()
    value.x = x
    value.y = y
    value.z = z
    value.w = w
    return value
end

local function mark_component_local_only(component)
    if not valid(component) then return end
    local key=tostring(safe_address(component)).."|"..safe_full_name(component)
    S.local_only_marked=S.local_only_marked or {}
    if S.local_only_marked[key] then return end
    local component_ok=pcall(function()
        if component.SetIsReplicated ~= nil then component:SetIsReplicated(false) end
        component.bReplicates = false
    end)
    local owner = nil
    pcall(function() owner = component:GetOwner() end)
    if valid(owner) then
        local owner_ok=pcall(function()
            owner:SetReplicates(false);owner:SetReplicateMovement(false)
            owner.bReplicates=false;owner.bReplicateMovement=false
        end)
        if component_ok and owner_ok then S.local_only_marked[key]=true end
    end
end

-- UEVR's raw UObjectHook tracking is independent of the Unreal
-- MotionControllerComponent that 021215 proves can stop receiving poses after
-- a dedicated ClientRestart. The -90 Z basis is the already-proven Abiotic raw
-- hand alignment from NativeInputUI v14.x. Rotation calibration remains on the
-- hand skeleton, while XYZ is a rigid offset on this raw tracking component.

local function bind_hand_to_raw_pose(hand, component)
    if not S.dedicated_raw_tracking or not valid(component) then return false end
    mark_component_local_only(component)

    if S.controller_owned_hands then
        local grip=V234.ensure_raw_grip_reference(hand)
        if not valid(grip) then return false end
        local parent=safe_property(component,"AttachParent")
        -- V82: while the two-hand support grip is engaged the LEFT hand is a
        -- child of the RIGHT grip. The support module puts it back on release.
        if hand==Handed.Left and S.v82_support_parent~=nil and valid(parent)
            and safe_address(parent)==S.v82_support_parent then
            S.raw_tracking_components[hand]=component
            return true
        end
        if valid(parent) and safe_address(parent)==safe_address(grip)
            and S.controller_hand_mounts[hand]
            and S.controller_hand_mounts[hand].component==safe_address(component) then
            S.raw_tracking_components[hand]=component
            return true
        end
        if os.clock()<(S.raw_hand_attach_retry[hand] or 0) then return false end
        -- UEVR owns one zero-offset controller pose on the parent. The visible
        -- hand has no second motion state or late world-space correction.
        pcall(function() UEVR_UObjectHook.remove_motion_controller_state(component) end)
        local ok,attached=pcall(function()
            return component:K2_AttachTo(grip,uevrUtils.fname_from_string("None"),0,false)
        end)
        if not ok or attached==false
            or safe_address(safe_property(component,"AttachParent"))~=safe_address(grip) then
            S.controller_parent_failures=S.controller_parent_failures+1
            S.raw_hand_attach_retry[hand]=os.clock()+1.0
            return false
        end
        -- The parent uses the exact quaternion from the previous working raw
        -- hand path. Keep the child identity instead of converting its axes.
        pcall(function()
            uevrUtils.set_component_relative_rotation(component,V234.hand_mount.basis)
        end)
        if not V234.capture_controller_hand_mount(hand,component) then
            S.controller_parent_failures=S.controller_parent_failures+1
            S.raw_hand_attach_retry[hand]=os.clock()+1.0
            return false
        end
        S.raw_tracking_components[hand]=component
        S.raw_tracking_states[hand]=nil
        V234.apply_raw_hand_position_offset(hand)
        S.controller_parent_attachments=S.controller_parent_attachments+1
        log("CONTROLLER HAND: "..(hand==Handed.Left and "LEFT" or "RIGHT")
            .." visual parented to raw grip | local_position="
            .."saved_controller_local"
            .." | child_rotation=identity | parent_basis=native_tracking_quaternion"
            .." | world_forward=0 | owner=UEVR_raw_grip")
        return true
    end

    local parent = safe_property(component, "AttachParent")
    if valid(parent) then
        local detached = false
        pcall(function()
            if component.K2_DetachFromComponent ~= nil then
                component:K2_DetachFromComponent(1, 1, 1)
                detached = true
            end
        end)
        if not detached then
            pcall(function()
                if component.DetachFromParent ~= nil then
                    component:DetachFromParent(true, false)
                    detached = true
                end
            end)
        end
        if not detached or valid(safe_property(component, "AttachParent")) then
            S.raw_tracking_failures = S.raw_tracking_failures + 1
            return false
        end
    end

    -- Bind once per generated component. V12/V16 called get_or_add and rewrote
    -- the state every tick. On a later ClientRestart that could leave a dead
    -- permanent state ahead of the new world component and produce the exact
    -- zero-motion/off-world pair measured in 050537.
    local existing_component = S.raw_tracking_components[hand]
    local existing_state = S.raw_tracking_states[hand]
    if valid(existing_component)
        and safe_address(existing_component) == safe_address(component)
        and existing_state ~= nil then
        V234.apply_raw_hand_position_offset(hand)
        return true
    end
    if valid(existing_component) then
        pcall(function() UEVR_UObjectHook.remove_motion_controller_state(existing_component) end)
        S.raw_tracking_rebinds = S.raw_tracking_rebinds + 1
    end

    local state = nil
    local ok, err = pcall(function()
        state = UEVR_UObjectHook.get_or_add_motion_controller_state(component)
        if state == nil then error("UEVR returned no raw controller state") end
        state:set_hand(AFVR_HANDS.physical(hand)) -- V346
        local offset = V234.raw_hand_position_offset(hand)
        state:set_location_offset(raw_vec3(offset.X, offset.Y, offset.Z))
        state:set_rotation_offset(raw_quat(0.0, 0.0, -0.70710678, 0.70710678))
        -- Keep the raw transform available to weapon/HUD work between stereo
        -- passes. Lifecycle scope is enforced explicitly by removing this state
        -- before the generated component is destroyed on pawn/world changes.
        state:set_permanent(true)
    end)
    if not ok or state == nil then
        S.raw_tracking_failures = S.raw_tracking_failures + 1
        log("RAW-TRACKING: failed to bind "
            .. (hand == Handed.Left and "LEFT" or "RIGHT")
            .. " generated hand | error=" .. tostring(err))
        return false
    end

    S.raw_tracking_components[hand] = component
    S.raw_tracking_states[hand] = state
    V234.apply_raw_hand_position_offset(hand)
    S.raw_tracking_repairs = S.raw_tracking_repairs + 1
    S.raw_tracking_mode = "uevr_raw_openxr"
    local key = tostring(safe_address(component)) .. "|" .. tostring(hand)
    if not S.raw_tracking_logged[key] then
        S.raw_tracking_logged[key] = true
        log("RAW-TRACKING: " .. (hand == Handed.Left and "LEFT" or "RIGHT")
            .. " generated hand -> direct UEVR/OpenXR pose"
            .. " | unreal_parent=none | state_removed_on_world_teardown=true"
            .. " | shared_world_rebase=" .. tostring(S.raw_world_rebase_active)
            .. " | server_replication=false")
    end
    return true
end

local function enforce_raw_hand_tracking()
    if not S.dedicated_raw_tracking or not hands.exists() then return false end
    local left = hands.getHandComponent(Handed.Left, "Arms")
    local right = hands.getHandComponent(Handed.Right, "Arms")
    local left_ok = bind_hand_to_raw_pose(Handed.Left, left)
    local right_ok = bind_hand_to_raw_pose(Handed.Right, right)
    if S.controller_owned_hands and left_ok and right_ok then
        S.raw_tracking_mode="uevr_raw_parented_grip"
    end
    return left_ok and right_ok
end

function V234.clear_raw_hand_tracking()
    V234.destroy_controller_outlines()
    V234.wrist_pivot:unbind()
    for hand = Handed.Left, Handed.Right do
        local component = S.raw_tracking_components[hand]
        if valid(component) then
            pcall(function() UEVR_UObjectHook.remove_motion_controller_state(component) end)
            local grip=S.raw_grip_references[hand]
            if S.controller_owned_hands and valid(grip)
                and safe_address(safe_property(component,"AttachParent"))==safe_address(grip) then
                pcall(function() component:K2_DetachFromComponent(1,1,1) end)
            end
        end
        local grip=S.raw_grip_references[hand]
        if valid(grip) then
            pcall(function() UEVR_UObjectHook.remove_motion_controller_state(grip) end)
            pcall(function() uevrUtils.detachAndDestroyComponent(grip,true,true) end)
        end
    end
    if valid(S.raw_hmd_anchor) then
        pcall(function() UEVR_UObjectHook.remove_motion_controller_state(S.raw_hmd_anchor) end)
        pcall(function() uevrUtils.detachAndDestroyComponent(S.raw_hmd_anchor, true, true) end)
    end
    S.raw_tracking_components = {}
    S.raw_tracking_states = {}
    S.raw_grip_references = {}
    S.raw_grip_reference_states = {}
    S.raw_grip_reference_retry = {}
    S.raw_hand_attach_retry = {}
    S.controller_hand_mounts = {}
    S.hand_forward_world = nil
    S.hand_turn_active_until = 0
    S.fit_probe_pending = nil
    S.hand_material_probe_cache={}
    S.raw_last_location = {}
    S.raw_offworld_scans = 0
    S.raw_world_rebase_active = false
    S.raw_world_rebase_offset = nil
    S.raw_world_previous_offset = nil
    S.raw_world_hand_offsets = {}
    S.raw_world_rebase_settled = false
    S.raw_world_healthy_seen = false
    S.raw_world_healthy_skip_logged = false
    S.raw_hmd_anchor = nil
    S.raw_hmd_state = nil
    S.raw_tracking_mode = "native_motion_controller"
end

local function sample_raw_hand_motion()
    if not S.dedicated_raw_tracking then return end
    for hand = Handed.Left, Handed.Right do
        local component = S.raw_tracking_components[hand]
        if valid(component) then
            local location = nil
            pcall(function() location = component:K2_GetComponentLocation() end)
            if location ~= nil then
                local previous = S.raw_last_location[hand]
                if previous ~= nil then
                    local dx = (location.X or 0.0) - previous.X
                    local dy = (location.Y or 0.0) - previous.Y
                    local dz = (location.Z or 0.0) - previous.Z
                    if math.sqrt(dx * dx + dy * dy + dz * dz) >= 0.05 then
                        S.raw_motion_samples[hand] = (S.raw_motion_samples[hand] or 0) + 1
                    end
                end
                S.raw_last_location[hand] = {
                    X = location.X or 0.0,
                    Y = location.Y or 0.0,
                    Z = location.Z or 0.0
                }
            end
        end
    end
end

local function create_raw_hmd_anchor()
    if valid(S.raw_hmd_anchor) and S.raw_hmd_state ~= nil then return true end
    if valid(S.raw_hmd_anchor) then
        pcall(function() UEVR_UObjectHook.remove_motion_controller_state(S.raw_hmd_anchor) end)
        pcall(function() uevrUtils.detachAndDestroyComponent(S.raw_hmd_anchor, true, true) end)
    end
    S.raw_hmd_anchor = nil
    S.raw_hmd_state = nil

    local anchor = nil
    local state = nil
    local ok, err = pcall(function()
        anchor = uevrUtils.create_component_of_class(
            "Class /Script/Engine.SceneComponent",
            true,
            uevrUtils.get_transform(),
            false,
            nil,
            "AbioticVR_V19_RawHMDAnchor"
        )
        if not valid(anchor) then error("failed to create raw HMD anchor") end
        mark_component_local_only(anchor)
        state = UEVR_UObjectHook.get_or_add_motion_controller_state(anchor)
        if state == nil then error("UEVR returned no HMD motion state") end
        state:set_hand(2)
        state:set_location_offset(raw_vec3(0.0, 0.0, 0.0))
        state:set_rotation_offset(raw_quat(0.0, 0.0, 0.0, 1.0))
        state:set_permanent(true)
    end)
    if not ok or not valid(anchor) or state == nil then
        if valid(anchor) then
            pcall(function() UEVR_UObjectHook.remove_motion_controller_state(anchor) end)
            pcall(function() uevrUtils.detachAndDestroyComponent(anchor, true, true) end)
        end
        S.raw_world_rebase_failures = S.raw_world_rebase_failures + 1
        log("RAW-TRACKING: failed to create local HMD anchor | error=" .. tostring(err))
        return false
    end
    S.raw_hmd_anchor = anchor
    S.raw_hmd_state = state
    return true
end

-- V89: helpers for the experimental body view (libs/abiotic_body_view.lua).
-- Nothing here runs unless that switch is on. The body needs its own head
-- anchor because the one above is removed once the hands have settled.
V234.v89_mark_local_only=mark_component_local_only
V234.v89_create_head_anchor=function()
    local anchor=uevrUtils.create_component_of_class("Class /Script/Engine.SceneComponent",true,uevrUtils.get_transform(),false,nil,"AbioticVR_V89_BodyHeadAnchor")
    if not valid(anchor) then return nil,"component not created" end
    mark_component_local_only(anchor)
    local state=UEVR_UObjectHook.get_or_add_motion_controller_state(anchor)
    if state==nil then
        pcall(function() uevrUtils.detachAndDestroyComponent(anchor,true,true) end)
        return nil,"UEVR returned no HMD motion state"
    end
    state:set_hand(2)
    state:set_location_offset(raw_vec3(0.0,0.0,0.0))
    state:set_rotation_offset(raw_quat(0.0,0.0,0.0,1.0))
    state:set_permanent(true)
    return anchor
end
V234.v89_destroy_tracked=function(component)
    if not valid(component) then return end
    pcall(function() UEVR_UObjectHook.remove_motion_controller_state(component) end)
    pcall(function() uevrUtils.detachAndDestroyComponent(component,true,true) end)
end

-- Independent zero-offset UObjectHook grip points stay authoritative even
-- after the visible hand is translated. Never use the game's MotionController
-- component here: it has previously stopped updating after ClientRestart.
function V234.ensure_raw_grip_reference(hand)
    if valid(S.raw_grip_references[hand]) and S.raw_grip_reference_states[hand] then
        return S.raw_grip_references[hand]
    end
    if os.clock()<(S.raw_grip_reference_retry[hand] or 0) then return nil end
    local previous=S.raw_grip_references[hand]
    if valid(previous) then
        pcall(function() UEVR_UObjectHook.remove_motion_controller_state(previous) end)
        pcall(function() uevrUtils.detachAndDestroyComponent(previous,true,true) end)
    end
    S.raw_grip_references[hand]=nil
    S.raw_grip_reference_states[hand]=nil
    local component,state=nil,nil
    local ok=pcall(function()
        component=uevrUtils.create_component_of_class(
            "Class /Script/Engine.SceneComponent",true,uevrUtils.get_transform(),
            false,nil,hand==Handed.Left and "AbioticVR_LeftRawGrip" or "AbioticVR_RightRawGrip")
        if not valid(component) then error("grip reference creation failed") end
        mark_component_local_only(component)
        state=UEVR_UObjectHook.get_or_add_motion_controller_state(component)
        if not state then error("grip state creation failed") end
        state:set_hand(AFVR_HANDS.physical(hand)) -- V346
        state:set_location_offset(raw_vec3(0,0,0))
        if S.controller_owned_hands then
            state:set_rotation_offset(raw_quat(0,0,-0.70710678,0.70710678))
        else
            state:set_rotation_offset(raw_quat(0,0,0,1))
        end
        state:set_permanent(true)
    end)
    if not ok or not state then
        if valid(component) then
            pcall(function() UEVR_UObjectHook.remove_motion_controller_state(component) end)
            pcall(function() uevrUtils.detachAndDestroyComponent(component,true,true) end)
        end
        V234.hand_anchor.failures=V234.hand_anchor.failures+1
        V234.hand_anchor.last_reason="raw_grip_reference_unavailable"
        S.raw_grip_reference_retry[hand]=os.clock()+1.0
        return nil
    end
    S.raw_grip_references[hand]=component
    S.raw_grip_reference_states[hand]=state
    if S.controller_outlines_enabled then V234.create_controller_outline(hand,component) end
    return component
end

-- Debug visuals are children of the zero-offset native grip, never of a hand
-- bone. Unreal attachment propagation follows tracking with no Lua pose loop.
function V234.destroy_controller_outlines()
    for _,frame in pairs(S.controller_outlines or {}) do
        for _,edge in ipairs(frame.edges) do
            if valid(edge) then pcall(function() uevrUtils.detachAndDestroyComponent(edge,true,true) end) end
        end
    end
    S.controller_outlines={}
end
function V234.create_controller_outline(hand,grip)
    if not S.controller_outlines_enabled or not valid(grip) then return false end
    S.controller_outlines=S.controller_outlines or {}
    if S.controller_outlines[hand] then return true end
    local frame={edges={}}
    S.controller_outlines[hand]=frame
    local ok,err=pcall(function()
        local base=uevrUtils.find_required_object(
            "Material /Engine/EngineMaterials/EmissiveMeshMaterial.EmissiveMeshMaterial")
        local material=nil
        -- A six-centimeter cube centered exactly at the native grip origin.
        for axis=1,3 do
            local other={};for n=1,3 do if n~=axis then other[#other+1]=n end end
            for _,a in ipairs({-3,3}) do for _,b in ipairs({-3,3}) do
                local edge=uevrUtils.createStaticMeshComponent("StaticMesh /Engine/BasicShapes/Cube.Cube",
                    {visible=true,collisionEnabled=false,tag="AbioticVR_ControllerOutline_"..tostring(hand)})
                if not valid(edge) then error("outline edge creation failed") end
                frame.edges[#frame.edges+1]=edge
                mark_component_local_only(edge)
                edge:SetCollisionEnabled(0,false)
                edge:SetGenerateOverlapEvents(false)
                edge:SetCastShadow(false)
                edge:SetComponentTickEnabled(false)
                if edge:K2_AttachTo(grip,uevrUtils.fname_from_string("None"),0,false)==false then
                    error("outline grip attachment failed")
                end
                local p={0,0,0};p[other[1]]=a;p[other[2]]=b
                local scale={0.0025,0.0025,0.0025};scale[axis]=0.06
                uevrUtils.set_component_relative_location(edge,{X=p[1],Y=p[2],Z=p[3]})
                uevrUtils.set_component_relative_rotation(edge,{Pitch=0,Yaw=0,Roll=0})
                edge:SetRelativeScale3D(uevrUtils.vector(scale[1],scale[2],scale[3]))
                if not material and valid(base) then
                    material=edge:CreateDynamicMaterialInstance(0,base,
                        "AbioticVR_ControllerOutlineMaterial_"..tostring(hand))
                    if valid(material) then
                        local color=hand==Handed.Left and uevrUtils.color_from_rgba(0,3,4,1)
                            or uevrUtils.color_from_rgba(4,1.5,0,1)
                        for _,name in ipairs({"Color","BaseColor","EmissiveColor","TintColorAndOpacity"}) do
                            material:SetVectorParameterValue(name,color)
                        end
                    end
                end
                if valid(material) then edge:SetMaterial(0,material)
                elseif valid(base) then edge:SetMaterial(0,base) end
                edge:SetVisibility(true,false)
                edge:SetHiddenInGame(false,false)
                edge:SetRenderInMainPass(true)
                pcall(function() edge.bOwnerNoSee=false;edge.bOnlyOwnerSee=false end)
                pcall(function() edge:GetOwner():SetActorHiddenInGame(false) end)
            end end
        end
    end)
    if not ok then
        for _,edge in ipairs(frame.edges) do
            if valid(edge) then pcall(function() uevrUtils.detachAndDestroyComponent(edge,true,true) end) end
        end
        S.controller_outlines[hand]=nil
        log("CONTROLLER OUTLINE: creation failed | hand="..tostring(hand).." | "..tostring(err))
        return false
    end
    log("CONTROLLER OUTLINE: created | hand="..tostring(hand).." | grip_center_cm=0,0,0 | size_cm=6 | edges=12")
    return true
end

-- Called after UEVR's stereo-pose refresh. The small UObjectHook location
-- offset is intentionally controller-local hand calibration. This late common
-- world translation separately corrects a multiplayer tracking-origin error
-- without changing either hand's raw pose or calibrated reach.
function V234.apply_raw_world_rebase(view_index)
    if S.controller_owned_hands then return false end
    if not S.raw_world_rebase_active or not valid(S.fp_arms) then return false end
    -- UObjectHook refreshes its attachments on the same second-view cadence.
    -- Matching that cadence prevents applying the common delta twice.
    local index = tonumber(view_index) or 0
    if ((index + 1) % 2) ~= 0 then return false end

    -- V38.6 convergence path. Once both visual-hand-to-controller offsets have
    -- been learned safely, the HMD/FPArms origin is no longer sampled every
    -- frame. Controller roots are already the authoritative tracked pose, so
    -- the late correction becomes only: controller world position + frozen
    -- visual calibration. This preserves the repeat-join recovery while
    -- removing the HMD anchor and repeated origin math from the steady state.
    if S.raw_world_rebase_settled == true then
        local applied = 0
        for hand = Handed.Left, Handed.Right do
            local component = S.raw_tracking_components[hand]
            local stable = S.raw_world_hand_offsets[hand]
            local controller = controllers.getController(hand, true)
            if valid(component) and stable ~= nil and valid(controller) then
                local controller_location = nil
                pcall(function() controller_location = controller:K2_GetComponentLocation() end)
                if controller_location ~= nil then
                    local target = {
                        X = (controller_location.X or 0.0) + (stable.X or 0.0),
                        Y = (controller_location.Y or 0.0) + (stable.Y or 0.0),
                        Z = (controller_location.Z or 0.0) + (stable.Z or 0.0)
                    }
                    local finite = target.X == target.X and target.Y == target.Y and target.Z == target.Z
                        and math.abs(target.X) < 10000000.0
                        and math.abs(target.Y) < 10000000.0
                        and math.abs(target.Z) < 10000000.0
                    if finite then
                        local moved = pcall(function()
                            component:K2_SetWorldLocation(
                                uevrUtils.vector(target.X, target.Y, target.Z),
                                false,
                                reusable_hit_result,
                                false
                            )
                        end)
                        if moved then applied = applied + 1 end
                    else
                        S.raw_world_rebase_guard_rejects = S.raw_world_rebase_guard_rejects + 1
                    end
                end
            end
        end
        if applied == 2 then
            S.raw_world_rebase_settled_writes = S.raw_world_rebase_settled_writes + 1
            S.raw_tracking_mode = "uevr_raw_openxr_world_rebased_settled"
            return true
        end
        S.raw_world_rebase_failures = S.raw_world_rebase_failures + 1
        return false
    end

    if not create_raw_hmd_anchor() then return false end

    local hmd_location = nil
    local target_location = nil
    pcall(function() hmd_location = S.raw_hmd_anchor:K2_GetComponentLocation() end)
    pcall(function() target_location = S.fp_arms:K2_GetComponentLocation() end)
    S.raw_world_rebase_origin_samples = S.raw_world_rebase_origin_samples + 1
    if hmd_location == nil or target_location == nil then
        S.raw_world_rebase_failures = S.raw_world_rebase_failures + 1
        return false
    end

    local dx = (target_location.X or 0.0) - (hmd_location.X or 0.0)
    local dy = (target_location.Y or 0.0) - (hmd_location.Y or 0.0)
    local dz = (target_location.Z or 0.0) - (hmd_location.Z or 0.0)
    local distance = math.sqrt(dx * dx + dy * dy + dz * dz)
    if distance < 1.0 or distance > 5000000.0 then
        if distance > 5000000.0 then
            S.raw_world_rebase_failures = S.raw_world_rebase_failures + 1
        end
        return false
    end
    local previous_offset = S.raw_world_previous_offset or { X = 0.0, Y = 0.0, Z = 0.0 }
    S.raw_world_rebase_offset = { X = dx, Y = dy, Z = dz }

    local applied = 0
    for hand = Handed.Left, Handed.Right do
        local component = S.raw_tracking_components[hand]
        if valid(component) then
            local location = nil
            local controller_location = nil
            pcall(function() location = component:K2_GetComponentLocation() end)
            local controller = controllers.getController(hand, true)
            if valid(controller) then
                pcall(function() controller_location = controller:K2_GetComponentLocation() end)
            end
            if location ~= nil then
                local stable = S.raw_world_hand_offsets[hand]
                local target = nil
                local chosen_distance = nil
                if controller_location ~= nil and stable ~= nil then
                    target = {
                        X = (controller_location.X or 0.0) + (stable.X or 0.0),
                        Y = (controller_location.Y or 0.0) + (stable.Y or 0.0),
                        Z = (controller_location.Z or 0.0) + (stable.Z or 0.0)
                    }
                    chosen_distance = math.sqrt(
                        (stable.X or 0.0) ^ 2 + (stable.Y or 0.0) ^ 2 + (stable.Z or 0.0) ^ 2
                    )
                    S.raw_world_rebase_frozen_applies = S.raw_world_rebase_frozen_applies + 1
                else
                    local raw_candidate = {
                        X = (location.X or 0.0) + dx,
                        Y = (location.Y or 0.0) + dy,
                        Z = (location.Z or 0.0) + dz
                    }
                    local already_rebased_candidate = {
                        X = (location.X or 0.0) + dx - (previous_offset.X or 0.0),
                        Y = (location.Y or 0.0) + dy - (previous_offset.Y or 0.0),
                        Z = (location.Z or 0.0) + dz - (previous_offset.Z or 0.0)
                    }
                    target = raw_candidate
                    if controller_location ~= nil then
                        local function candidate_distance(candidate)
                            local cx = candidate.X - (controller_location.X or 0.0)
                            local cy = candidate.Y - (controller_location.Y or 0.0)
                            local cz = candidate.Z - (controller_location.Z or 0.0)
                            return math.sqrt(cx * cx + cy * cy + cz * cz)
                        end
                        local raw_distance = candidate_distance(raw_candidate)
                        local rebased_distance = candidate_distance(already_rebased_candidate)
                        if rebased_distance < raw_distance then
                            target = already_rebased_candidate
                            chosen_distance = rebased_distance
                        else
                            chosen_distance = raw_distance
                        end
                        if chosen_distance > 200.0 then
                            target = {
                                X = controller_location.X or 0.0,
                                Y = controller_location.Y or 0.0,
                                Z = controller_location.Z or 0.0
                            }
                            chosen_distance = 0.0
                            S.raw_world_rebase_guard_repairs = S.raw_world_rebase_guard_repairs + 1
                        end
                        if chosen_distance <= 120.0 and S.raw_world_hand_offsets[hand] == nil then
                            S.raw_world_hand_offsets[hand] = {
                                X = target.X - (controller_location.X or 0.0),
                                Y = target.Y - (controller_location.Y or 0.0),
                                Z = target.Z - (controller_location.Z or 0.0)
                            }
                        end
                    end
                end

                local finite = target.X == target.X and target.Y == target.Y and target.Z == target.Z
                    and math.abs(target.X) < 10000000.0
                    and math.abs(target.Y) < 10000000.0
                    and math.abs(target.Z) < 10000000.0
                if not finite then
                    S.raw_world_rebase_guard_rejects = S.raw_world_rebase_guard_rejects + 1
                    target = nil
                end
                if target ~= nil then
                    local moved = pcall(function()
                        component:K2_SetWorldLocation(
                            uevrUtils.vector(target.X, target.Y, target.Z),
                            false,
                            reusable_hit_result,
                            false
                        )
                    end)
                    if moved then applied = applied + 1 end
                end
            end
        end
    end
    S.raw_world_previous_offset = { X = dx, Y = dy, Z = dz }
    if applied == 2 then
        S.raw_world_rebase_applies = S.raw_world_rebase_applies + 1
        S.raw_tracking_mode = "uevr_raw_openxr_world_rebased"

        -- As soon as both hand offsets are known, retire the temporary HMD
        -- anchor. The direct-controller steady-state above is enough from this
        -- point forward and avoids thousands of redundant HMD/FPArms samples.
        if S.raw_world_hand_offsets[Handed.Left] ~= nil
            and S.raw_world_hand_offsets[Handed.Right] ~= nil then
            S.raw_world_rebase_settled = true
            S.raw_world_rebase_settle_events = S.raw_world_rebase_settle_events + 1
            if valid(S.raw_hmd_anchor) then
                pcall(function() UEVR_UObjectHook.remove_motion_controller_state(S.raw_hmd_anchor) end)
                pcall(function() uevrUtils.detachAndDestroyComponent(S.raw_hmd_anchor, true, true) end)
                S.raw_world_rebase_anchor_releases = S.raw_world_rebase_anchor_releases + 1
            end
            S.raw_hmd_anchor = nil
            S.raw_hmd_state = nil
            log("RAW-TRACKING: shared rebase CONVERGED | controller_roots_now_steady_state=true"
                .. " | hmd_origin_sampling=retired"
                .. " | per_hand_offsets=frozen"
                .. " | server_replication=false")
        end
        return true
    end
    S.raw_world_rebase_failures = S.raw_world_rebase_failures + 1
    return false
end

-- Raw controller states normally arrive already in the possessed pawn's world
-- space. 050537 shows one repeat join where both states instead remained at the
-- tracking origin, over two kilometres from FPArms. Do not guess per-hand
-- offsets: when BOTH hands stay off-world for five scans, enable one common
-- raw-HMD-to-FPArms translation. Controller position, separation, rotation and
-- the approved hand calibration and independent 224607 weapon aim remain intact.
local function recover_offworld_raw_tracking()
    if S.controller_owned_hands then return false end
    if not S.dedicated_raw_tracking or not valid(S.fp_arms) then return false end
    local left = S.raw_tracking_components[Handed.Left]
    local right = S.raw_tracking_components[Handed.Right]
    if not valid(left) or not valid(right) then return false end

    local left_distance = direct_component_distance(left, S.fp_arms)
    local right_distance = direct_component_distance(right, S.fp_arms)
    local both_offworld = left_distance ~= nil and right_distance ~= nil
        and left_distance > 300.0 and right_distance > 300.0

    -- V38.29.19: once this pawn's hands have been observed near BOTH tracked
    -- controller roots and FPArms, a later FPArms excursion (death/respawn or
    -- streaming transition) must not translate the already healthy hands.
    -- The September 24 Steam Frame log shows this exact failure: 11.73 cm
    -- becomes 46.50 cm after the old rebase settled. Fresh off-world joins
    -- still use the existing recovery path before a healthy sample exists.
    if not both_offworld and not S.raw_world_healthy_seen
        and left_distance ~= nil and right_distance ~= nil
        and left_distance < 150.0 and right_distance < 150.0 then
        local lc=controllers.getController(Handed.Left,true)
        local rc=controllers.getController(Handed.Right,true)
        local ld=valid(lc) and direct_component_distance(left,lc) or nil
        local rd=valid(rc) and direct_component_distance(right,rc) or nil
        if ld~=nil and rd~=nil and ld<35.0 and rd<35.0 then
            S.raw_world_healthy_seen=true
        end
    end

    if both_offworld and S.raw_world_healthy_seen and not S.raw_world_rebase_active then
        S.raw_offworld_scans=0
        if not S.raw_world_healthy_skip_logged then
            S.raw_world_healthy_skip_logged=true
            log("RAW-TRACKING: FPArms moved away after healthy local tracking; rebase skipped to preserve both tracked hands")
        end
        return false
    end

    if S.raw_world_rebase_active then
        if S.raw_world_rebase_settled == true then return true end
        return create_raw_hmd_anchor()
    end

    if not both_offworld then
        S.raw_offworld_scans = 0
        return false
    end
    S.raw_offworld_scans = S.raw_offworld_scans + 1
    if S.raw_offworld_scans < 5 then return false end

    S.raw_world_rebase_attempts = S.raw_world_rebase_attempts + 1
    local anchor_ready = create_raw_hmd_anchor()
    S.raw_world_rebase_active = anchor_ready
    S.raw_world_rebase_settled = false
    S.raw_world_previous_offset = nil
    S.raw_world_hand_offsets = {}
    log("RAW-TRACKING: off-world repeat-join shared rebase armed"
        .. " | left_to_FPArms_cm=" .. string.format("%.2f", left_distance)
        .. " | right_to_FPArms_cm=" .. string.format("%.2f", right_distance)
        .. " | raw_hmd_anchor=" .. tostring(anchor_ready)
        .. " | per_hand_offsets=unchanged"
        .. " | server_replication=false")
    return anchor_ready
end

local function get_components(actor)
    if actor == nil then return nil end
    if S.actor_component_class == nil then
        S.actor_component_class = api:find_uobject("Class /Script/Engine.ActorComponent")
    end
    if S.actor_component_class == nil then return nil end
    local ok, components = pcall(function()
        return actor:GetComponentsByClass(S.actor_component_class)
    end)
    if ok and components ~= nil then return components end
    ok, components = pcall(function()
        return actor:K2_GetComponentsByClass(S.actor_component_class)
    end)
    if ok then return components end
    return nil
end

local function should_hide_body_component(name)
    local n = string.lower(tostring(name or ""))
    return n == "charactermesh0"
        or n == "fparms"
        or n == "fplegs"
        or n == "torsomesh"
        or n == "pantsmesh"
        or n == "backpackmesh"
        or n == "headaccessorymesh"
        or n == "beardmesh"
        or n == "headmesh"
        or n == "facemesh"
        or n == "hairmesh"
        or n == "helmetmesh"
        or n == "hatmesh"
        or n == "maskmesh"
        or string.find(n, "hair_", 1, true) == 1
        or string.find(n, "face_", 1, true) == 1
        or string.find(n, "helmet_", 1, true) == 1
        or string.find(n, "hat_", 1, true) == 1
        or string.find(n, "mask_", 1, true) == 1
        or n == "fannypackmesh"
        or n == "bodyshieldmesh"
        or n == "idcardmesh"
        or string.find(n, "fpleg_", 1, true) == 1
        or string.find(n, "armor_", 1, true) == 1
        or string.find(n, "suit", 1, true) ~= nil
end

local function remove_stale_motion_state(component, label)
    if component == nil then return end
    local key = safe_address(component)
    if key == nil or S.removed_motion_states[key] then return end
    pcall(function() UEVR_UObjectHook.remove_motion_controller_state(component) end)
    S.removed_motion_states[key] = true
    log("Removed stale UEVR controller state from " .. tostring(label))
end

V234.v87_game_owns_visible_flag={charactermesh0=true,torsomesh=true,pantsmesh=true,armor_suit=true,
    armor_torso=true,armor_arms=true,armor_legs=true,backpackmesh=true,fannypackmesh=true}
local function suppress_body_component(component, name)
    if component == nil then return end
    remove_stale_motion_state(component, name)
    local key = safe_address(component)
    if key and S.hidden_body[key] then
        local ok,hidden=pcall(function() return component.bHiddenInGame==true and component.bRenderInMainPass==false end)
        if ok and hidden then return end
    end
    -- V87: the game marks worn third-person parts with their "visible" flag, so
    -- that flag is left to the game for those parts. They are hidden exactly as
    -- before by the two calls below (a hidden-in-game part is not drawn).
    if not V234.v87_game_owns_visible_flag[string.lower(tostring(name))] then
        pcall(function() component:SetVisibility(false, false) end)
    end
    pcall(function() component:SetHiddenInGame(true, false) end)
    pcall(function() component:SetRenderInMainPass(false) end)
    pcall(function() component:SetCastShadow(false) end)
    local key = safe_address(component)
    if key ~= nil and not S.hidden_body[key] then
        S.hidden_body[key] = true
        log("Suppressed original local body component: " .. tostring(name))
    end
end

local function component_render_signature(component)
    if not valid(component) then return "invalid" end
    local visible, hidden, render_main, owner_no_see, only_owner_see = nil, nil, nil, nil, nil
    local owner_hidden = nil
    pcall(function() visible = component:IsVisible() end)
    pcall(function() hidden = component.bHiddenInGame == true end)
    pcall(function() render_main = component.bRenderInMainPass ~= false end)
    pcall(function() owner_no_see = component.bOwnerNoSee == true end)
    pcall(function() only_owner_see = component.bOnlyOwnerSee == true end)
    pcall(function()
        local owner = component:GetOwner()
        if valid(owner) then
            if owner.IsHidden ~= nil then
                owner_hidden = owner:IsHidden()
            elseif owner.bHidden ~= nil then
                owner_hidden = owner.bHidden == true
            end
        end
    end)
    return "vis=" .. tostring(visible)
        .. ",hidden=" .. tostring(hidden)
        .. ",main=" .. tostring(render_main)
        .. ",owner_no_see=" .. tostring(owner_no_see)
        .. ",only_owner=" .. tostring(only_owner_see)
        .. ",owner_hidden=" .. tostring(owner_hidden)
end

local function render_signature_is_bad(signature)
    if signature == nil or signature == "invalid" then return false end
    return string.find(signature, "vis=false", 1, true) ~= nil
        or string.find(signature, "hidden=true", 1, true) ~= nil
        or string.find(signature, "main=false", 1, true) ~= nil
        or string.find(signature, "owner_no_see=true", 1, true) ~= nil
        or string.find(signature, "only_owner=true", 1, true) ~= nil
        or string.find(signature, "owner_hidden=true", 1, true) ~= nil
end

-- Local synthetic render components must not inherit a transient multiplayer
-- visibility decision.  This runs after the engine/network tick.  owner_actor
-- is true only for actors created by this VR presentation; never unhide the
-- actual replicated pawn actor through this helper.
local function force_local_render_state(component, label, owner_actor)
    if not valid(component) then return end
    local before = component_render_signature(component)
    if render_signature_is_bad(before) then
        S.render_guard_repairs = S.render_guard_repairs + 1
        local key = tostring(safe_address(component)) .. "|" .. tostring(before)
        if not S.render_guard_seen[key] then
            S.render_guard_seen[key] = true
            log("RENDER-GUARD: corrected " .. tostring(label) .. " | before=" .. tostring(before))
        end
    end
    -- Do not propagate from a parent here. Each intended VR visual is repaired
    -- explicitly so the optional 'hide right hand' setting cannot hide its gun.
    pcall(function() component:SetVisibility(true, false) end)
    pcall(function() component:SetHiddenInGame(false, false) end)
    pcall(function() component:SetRenderInMainPass(true) end)
    pcall(function() component.bOwnerNoSee = false end)
    pcall(function() component.bOnlyOwnerSee = false end)
    pcall(function()
        if component.SetFirstPersonPrimitiveType ~= nil then
            component:SetFirstPersonPrimitiveType(0)
        elseif component.FirstPersonPrimitiveType ~= nil then
            component.FirstPersonPrimitiveType = 0
        end
    end)
    if owner_actor then
        pcall(function()
            local owner = component:GetOwner()
            if valid(owner) then
                if owner.SetActorHiddenInGame ~= nil then owner:SetActorHiddenInGame(false) end
                if owner.SetActorEnableCollision ~= nil then owner:SetActorEnableCollision(false) end
            end
        end)
    end
end

-- V38.1: the dedicated guard used to call force_local_render_state on every
-- checked component even when every property was already correct.  Keep the
-- original force helper for lifecycle/creation calls, but let the recurring
-- guard write ONLY when drift is actually observed.
function V234.repair_local_render_state(component, label, owner_actor)
    if not valid(component) then return false end
    local before = component_render_signature(component)
    if not render_signature_is_bad(before) then
        S.render_guard_skipped_healthy = S.render_guard_skipped_healthy + 1
        return false
    end
    local label_key = tostring(label or "unknown")
    S.render_guard_by_label[label_key] = (tonumber(S.render_guard_by_label[label_key]) or 0) + 1
    force_local_render_state(component, label, owner_actor)
    return true
end

function V234.ensure_local_hidden_state(component)
    if not valid(component) then return false end
    local visible, hidden, render_main = nil, nil, nil
    pcall(function() visible = component:IsVisible() end)
    pcall(function() hidden = component.bHiddenInGame == true end)
    pcall(function() render_main = component.bRenderInMainPass ~= false end)
    if visible == false and hidden == true and render_main == false then
        S.render_guard_hidden_skips = S.render_guard_hidden_skips + 1
        return false
    end
    pcall(function() component:SetVisibility(false, false) end)
    pcall(function() component:SetHiddenInGame(true, false) end)
    pcall(function() component:SetRenderInMainPass(false) end)
    S.render_guard_hidden_repairs = S.render_guard_hidden_repairs + 1
    return true
end

local function vector_from_value(value, fallback)
    if value == nil then return fallback end
    return {
        X = value.X or value.x or fallback.X,
        Y = value.Y or value.y or fallback.Y,
        Z = value.Z or value.z or fallback.Z
    }
end

local function rotation_from_value(value, fallback)
    if value == nil then return fallback end
    return {
        Pitch = value.X or value.x or value.Pitch or fallback.Pitch,
        Yaw = value.Y or value.y or value.Yaw or fallback.Yaw,
        Roll = value.Z or value.z or value.Roll or fallback.Roll
    }
end

local function copy_relative_transform(component)
    if component == nil then return nil end
    local loc = safe_property(component, "RelativeLocation")
    local rot = safe_property(component, "RelativeRotation")
    local scale = safe_property(component, "RelativeScale3D")
    if loc == nil or rot == nil or scale == nil then return nil end
    return {
        location = { X = loc.X, Y = loc.Y, Z = loc.Z },
        rotation = { Pitch = rot.Pitch, Yaw = rot.Yaw, Roll = rot.Roll },
        scale = { X = scale.X, Y = scale.Y, Z = scale.Z }
    }
end

local function apply_relative_transform(component, authored, location_delta, rotation_delta)
    if component == nil or authored == nil then return false end
    location_delta = location_delta or { X = 0.0, Y = 0.0, Z = 0.0 }
    rotation_delta = rotation_delta or { Pitch = 0.0, Yaw = 0.0, Roll = 0.0 }
    V234.transform_guard.apply(component, {
        X=authored.location.X+location_delta.X,Y=authored.location.Y+location_delta.Y,Z=authored.location.Z+location_delta.Z
    }, {
        Pitch=authored.rotation.Pitch+rotation_delta.Pitch,Yaw=authored.rotation.Yaw+rotation_delta.Yaw,Roll=authored.rotation.Roll+rotation_delta.Roll
    }, authored.scale,safe_property,{
        location=uevrUtils.set_component_relative_location,rotation=uevrUtils.set_component_relative_rotation,scale=uevrUtils.set_component_relative_scale})
    return true
end

local function mirrored_right_calibration()
    local left_loc = S.settings.left_location
    local left_rot = S.settings.left_rotation
    local loc_delta = S.settings.right_location_delta
    local rot_delta = S.settings.right_rotation_delta
    return {
        X = left_loc.X + loc_delta.X,
        Y = -left_loc.Y + loc_delta.Y,
        Z = left_loc.Z + loc_delta.Z
    }, {
        Pitch = left_rot.Pitch + rot_delta.Pitch,
        Yaw = -left_rot.Yaw + rot_delta.Yaw,
        Roll = -left_rot.Roll + rot_delta.Roll
    }
end

function V234.effective_hand_rotation(hand)
    local cfg=S.settings
    if cfg.independent_hand_calibration == true then
        local direct=hand==Handed.Left and cfg.independent_left_rotation or cfg.independent_right_rotation
        if direct ~= nil then return { Pitch=direct.Pitch, Yaw=direct.Yaw, Roll=direct.Roll } end
    end
    if hand==Handed.Right then local _,r=mirrored_right_calibration();return r end
    local r=cfg.left_rotation
    local d=cfg.live_left_rotation_delta
    if cfg.live_left_hand_tuning==true then
        return {Pitch=r.Pitch+d.Pitch,Yaw=r.Yaw+d.Yaw,Roll=r.Roll+d.Roll}
    end
    return {Pitch=r.Pitch,Yaw=r.Yaw,Roll=r.Roll}
end

-- Opt-in live tuning is deliberately a V234 method instead of another
-- main-chunk local (UEVR's embedded Lua limit is 200 and this adapter is kept
-- at the proven 195). The values are independent deltas layered only onto the
-- LEFT hand. Rotation remains a skeletal calibration; XYZ is applied rigidly
-- to the existing LEFT raw OpenXR state. This method never touches RIGHT,
-- wrist HUDs or the tracked-pair rebuild flag.
function V234.apply_live_left_hand_tuning()
    if not hands.exists() then return false end
    local cfg = S.settings
    if cfg.independent_hand_calibration==true then return false end
    local enabled = cfg.live_left_hand_tuning == true
    local rot = cfg.live_left_rotation_delta
    local ok, err = pcall(function()
        hands.setRotation(Handed.Left, 1, cfg.left_rotation.Pitch + (enabled and rot.Pitch or 0.0), "Arms")
        hands.setRotation(Handed.Left, 2, cfg.left_rotation.Yaw + (enabled and rot.Yaw or 0.0), "Arms")
        hands.setRotation(Handed.Left, 3, cfg.left_rotation.Roll + (enabled and rot.Roll or 0.0), "Arms")
    end)
    if not ok then
        S.live_left_hand_failures = S.live_left_hand_failures + 1
        log("LIVE LEFT: adjustment failed; RIGHT and tracking basis untouched | error=" .. tostring(err))
        return false
    end
    V234.apply_raw_hand_position_offset(Handed.Left)
    S.live_left_hand_updates = S.live_left_hand_updates + 1
return true
end

local function apply_hand_calibration()
    if not hands.exists() then return end
    S.watch_visual_mount=nil
    local cfg = S.settings
    local left_rotation = V234.effective_hand_rotation(Handed.Left)
    local right_rotation = V234.effective_hand_rotation(Handed.Right)
    pcall(function()
        hands.setRotation(Handed.Left, 1, left_rotation.Pitch, "Arms")
        hands.setRotation(Handed.Left, 2, left_rotation.Yaw, "Arms")
        hands.setRotation(Handed.Left, 3, left_rotation.Roll, "Arms")

        hands.setRotation(Handed.Right, 1, right_rotation.Pitch, "Arms")
        hands.setRotation(Handed.Right, 2, right_rotation.Yaw, "Arms")
        hands.setRotation(Handed.Right, 3, right_rotation.Roll, "Arms")
    end)
    if S.controller_owned_hands then
        for hand=Handed.Left,Handed.Right do
            local component=S.raw_tracking_components[hand]
            if valid(component) then V234.capture_controller_hand_mount(hand,component) end
        end
    end
    V234.apply_all_raw_hand_position_offsets()
    if V234.set_wrist_hud_pose then
        for hand=Handed.Left,Handed.Right do
            local anchor=hand==Handed.Left and S.left_wrist_hud_anchor or S.right_wrist_hud_anchor
            local component=hands.getHandComponent(hand,"Arms")
            if valid(anchor) and valid(component) then
                V234.set_wrist_hud_pose(anchor,component,hand==Handed.Left and "l_hand" or "r_hand")
            end
        end
    end
    -- A legitimate lifecycle rebuild restores saved LEFT-only fine tuning only
    -- when the user has explicitly enabled it. The normal working pair remains
    -- the default and RIGHT still derives solely from the immutable base rows.
    if cfg.live_left_hand_tuning == true and cfg.independent_hand_calibration~=true then
        V234.apply_live_left_hand_tuning()
    end
end

-- The proven generated hands remain the sole tracking/calibration and
-- attachment anchors. The optional V38.29.20 body/arm mesh is visual only.
local function visual_hand_component(hand)
    if hands.exists() then return hands.getHandComponent(hand, "Arms") end
    return nil
end

-- Legacy reference capture helpers remain for compatibility; active weapon
-- mounting reads the editable wrist and never applies this historical pose.
local AIM_REFERENCE_RIGHT_LOCATION = { X = 0.0, Y = 0.0, Z = 0.0 }
local AIM_REFERENCE_RIGHT_ROTATION = { Pitch = 272.0, Yaw = 198.0, Roll = -192.0 }

local function destroy_aim_reference_anchor()
    if valid(S.aim_reference_anchor) then
        if V234.jb_attachments then pcall(V234.jb_attachments.detachAttachmentsFromMesh,S.aim_reference_anchor) end
        pcall(function() uevrUtils.detachAndDestroyComponent(S.aim_reference_anchor, true, true) end)
    end
    S.aim_reference_anchor=nil
    S.aim_reference_parent=nil
    S.aim_reference_transform=nil
end

function V234.destroy_left_shield_anchor()
    if valid(S.shield_anchor) then
        if V234.jb_attachments then pcall(V234.jb_attachments.detachAttachmentsFromMesh,S.shield_anchor) end
        pcall(function() uevrUtils.detachAndDestroyComponent(S.shield_anchor, true, true) end)
    end
    S.shield_anchor=nil
    S.shield_anchor_parent=nil
    S.shield_anchor_transform=nil
end



local function ensure_aim_reference_anchor()
    local right_hand = visual_hand_component(Handed.Right)
    if not valid(right_hand) then return nil end
    if valid(S.aim_reference_anchor)
        and safe_address(S.aim_reference_parent) == safe_address(right_hand) then
        return S.aim_reference_anchor
    end

    destroy_aim_reference_anchor()
    local reference_transform=nil
    local capture_ok,capture_error=pcall(function()
        local t=right_hand:GetBoneTransformByName(uevrUtils.fname_from_string("r_hand"),1)
        local p,q=t.Translation,t.Rotation
        local r=uevrUtils.rotatorFromQuat(q.X,q.Y,q.Z,q.W)
        reference_transform={location={X=p.X,Y=p.Y,Z=p.Z},
            rotation={Pitch=r.Pitch,Yaw=r.Yaw,Roll=r.Roll},scale={X=1,Y=1,Z=1}}
    end)
    if not capture_ok or reference_transform == nil then
        S.aim_reference_failures = S.aim_reference_failures + 1
        log("WEAPON WRIST ANCHOR: failed to capture editable RIGHT wrist | error="
            .. tostring(capture_error))
        return nil
    end

    local anchor = nil
    local ok, err = pcall(function()
        anchor = uevrUtils.create_component_of_class(
            "Class /Script/Engine.SceneComponent",
            true,
            uevrUtils.get_transform(),
            false,
            nil,
            "AbioticVR_V56_EditableWristAnchor"
        )
        if not valid(anchor) then error("failed to create local aim reference component") end
        mark_component_local_only(anchor)
        local attached = anchor:K2_AttachTo(
            right_hand,
            uevrUtils.fname_from_string("None"),
            2,
            false
        )
        if attached == false then error("failed to attach aim reference to RIGHT hand root") end
        uevrUtils.set_component_relative_transform(
            anchor,
            reference_transform.location,
            reference_transform.rotation,
            reference_transform.scale
        )
        pcall(function() anchor:SetComponentTickEnabled(false) end)
    end)
    if not ok or not valid(anchor) then
        if valid(anchor) then
            pcall(function() uevrUtils.detachAndDestroyComponent(anchor, true, true) end)
        end
        S.aim_reference_failures = S.aim_reference_failures + 1
        log("WEAPON WRIST ANCHOR: failed to create editable wrist anchor | error=" .. tostring(err))
        return nil
    end

    S.aim_reference_anchor = anchor
    S.aim_reference_parent = right_hand
    S.aim_reference_transform = reference_transform
    S.aim_reference_captures = S.aim_reference_captures + 1
    log("WEAPON WRIST ANCHOR: editable RIGHT wrist captured under corrected controller-owned hand"
        .. " | pose_source=GetBoneTransformByName_component"
        .. " | animation_copy=false | server_replication=false")
    return anchor
end

-- Shields use the independently calibrated editable LEFT wrist.
function V234.ensure_left_shield_anchor()
    local left_hand=visual_hand_component(Handed.Left)
    if not valid(left_hand) then return nil end
    if valid(S.shield_anchor) and safe_address(S.shield_anchor_parent)==safe_address(left_hand) then
        return S.shield_anchor
    end
    V234.destroy_left_shield_anchor()
    local ok_pose,t=pcall(function()
        return left_hand:GetBoneTransformByName(uevrUtils.fname_from_string("l_hand"),1)
    end)
    if not ok_pose or not t then return nil end
    local q=t.Rotation
    local r=uevrUtils.rotatorFromQuat(q.X,q.Y,q.Z,q.W)
    local mirrored={location={X=t.Translation.X,Y=t.Translation.Y,Z=t.Translation.Z},
        rotation={Pitch=r.Pitch,Yaw=r.Yaw,Roll=r.Roll},scale={X=1,Y=1,Z=1}}
    local anchor=nil
    local ok,err=pcall(function()
        anchor=uevrUtils.create_component_of_class(
            "Class /Script/Engine.SceneComponent",true,uevrUtils.get_transform(),false,nil,
            "AbioticVR_V38296_LeftShieldReference")
        if not valid(anchor) then error("failed to create LEFT shield reference") end
        mark_component_local_only(anchor)
        local attached=anchor:K2_AttachTo(left_hand,uevrUtils.fname_from_string("None"),2,false)
        if attached==false then error("failed to attach LEFT shield reference") end
        uevrUtils.set_component_relative_transform(anchor,mirrored.location,mirrored.rotation,mirrored.scale)
        pcall(function() anchor:SetComponentTickEnabled(false) end)
    end)
    if not ok or not valid(anchor) then
        if valid(anchor) then pcall(function() uevrUtils.detachAndDestroyComponent(anchor,true,true) end) end
        S.shield_anchor_failures=(tonumber(S.shield_anchor_failures) or 0)+1
        log("LEFT SHIELD ANCHOR: creation failed | error="..tostring(err))
        return nil
    end
    S.shield_anchor=anchor
    S.shield_anchor_parent=left_hand
    S.shield_anchor_transform=mirrored
    S.shield_anchor_captures=(tonumber(S.shield_anchor_captures) or 0)+1
    log("LEFT SHIELD ANCHOR: editable LEFT wrist anchor created under tracked LEFT hand | local_only=true | tick=false")
    return anchor
end

-- V38.28 PUBLIC RC: experimental two-hand support is intentionally removed.

-- This is the official uevrlib "Custom" mesh callback.  It gives the library
-- the FPArms asset without making that networked component a transform owner.
function getCustomHandComponent(component_name)
    if component_name == "Arms" and valid(S.fp_arms) then return S.fp_arms end
    return nil
end

local function snapshot_watch(watch)
    if watch == nil then return end
    -- Preserve the first good authored transform throughout a same-world
    -- vehicle possession. The watch was restored with KeepWorld during older
    -- cleanup, so recapturing Relative* after exit baked an arbitrary vehicle
    -- offset into the next LEFT-wrist mount.
    if S.watch_transform == nil then
        local ok, loc = pcall(function() return watch.RelativeLocation end)
        local ok2, rot = pcall(function() return watch.RelativeRotation end)
        local ok3, scale = pcall(function() return watch.RelativeScale3D end)
        if ok and ok2 and ok3 and loc ~= nil and rot ~= nil and scale ~= nil then
            S.watch_transform = {
                location = { X = loc.X, Y = loc.Y, Z = loc.Z },
                rotation = { Pitch = rot.Pitch, Yaw = rot.Yaw, Roll = rot.Roll },
                scale = { X = scale.X, Y = scale.Y, Z = scale.Z }
            }
        end
    end
    local left_now=hands.exists() and visual_hand_component(Handed.Left) or nil
    if not S.watch_world_scale and (not valid(left_now)
        or safe_address(safe_property(watch,"AttachParent"))~=safe_address(left_now)) then
        S.watch_world_scale=V234.world_scale(watch)
    end
    -- The pawn component can be recreated even when the common authored
    -- transform is preserved, so refresh its game-owned parent only while it
    -- is NOT already attached to our generated LEFT hand. Repeated 10 Hz mount
    -- checks must never overwrite FPArms with the temporary visual-hand parent.
    local current_parent = safe_property(watch, "AttachParent")
    local left = hands.exists() and visual_hand_component(Handed.Left) or nil
    if valid(current_parent)
        and (not valid(left) or safe_address(current_parent) ~= safe_address(left)) then
        S.watch_source_parent = current_parent
        pcall(function() S.watch_source_socket = watch.AttachSocketName end)
    end
end

function V234.align_watch_child_geometry(authored,center)
    if not authored or not center then return authored end
    if authored.aligned_geometry then return authored.aligned_transform or authored end
    local p=authored.location
    if not p then return authored end
    local geometry_distance=math.sqrt(center.X*center.X+center.Y*center.Y+center.Z*center.Z)
    local child_distance=math.sqrt(p.X*p.X+p.Y*p.Y+p.Z*p.Z)
    -- A first-person shader can bring remote baked geometry to the component
    -- origin while the native face stays near that origin. Once its shader is
    -- bypassed, the face must inherit the same baked-geometry displacement.
    -- Already geometry-local children are left alone.
    if geometry_distance>15 and child_distance<15 then
        authored.aligned_transform={location={X=p.X+center.X,Y=p.Y+center.Y,Z=p.Z+center.Z},
            rotation=authored.rotation,scale=authored.scale}
        log("WATCH FACE FRAME: mapped native origin child to undeformed watch geometry")
    end
    authored.aligned_geometry=true
    return authored.aligned_transform or authored
end

-- V92: the saved watch position plus an optional extra offset. The body view
-- sets S.v92_watch_extra while sleeves are drawn so the watch sits over them;
-- nil (the default) gives exactly the saved position.
function V234.v92_watch_location()
    local base,extra=S.settings.watch_location,S.v92_watch_extra
    if not extra then return base end
    return {X=base.X+extra.X,Y=base.Y+extra.Y,Z=base.Z+extra.Z}
end
function V234.watch_face_mount(authored,body)
    if not S.watch_face_snap_enabled then return authored end
    local key=tostring(safe_address(body)).."|"..tostring(authored)
    S.watch_face_mounts=S.watch_face_mounts or {}
    if S.watch_face_mounts[key] then return S.watch_face_mounts[key] end
    local ok,result,origin=pcall(function()
        local asset=V234.watch_mesh_asset(body)
        if not valid(asset) then error("watch mesh asset unavailable") end
        local bounds=asset:GetBounds()
        local km=uevrUtils.find_default_instance("Class /Script/Engine.KismetMathLibrary")
        local pose=km:MakeTransform(uevrUtils.vector(0,0,0),
            uevrUtils.rotator(authored.rotation.Pitch,authored.rotation.Yaw,authored.rotation.Roll),uevrUtils.vector(1,1,1))
        local normal=km:TransformLocation(pose,uevrUtils.vector(1,0,0))
        -- V92: which way the watch face points (in the watch body's own space), for the sleeve lift.
        pcall(function() S.v92_watch_face_normal={X=normal.X,Y=normal.Y,Z=normal.Z} end)
        local socket=nil
        -- Prefer an explicitly named face socket; never the old FPArms wrist.
        pcall(function()
            local names=body:GetAllSocketNames()
            for i=1,math.min(#names,64) do
                local name=safe_name_value(names[i]):lower()
                if name:find("face",1,true) or name:find("display",1,true) or name:find("screen",1,true) or name:find("dial",1,true) then
                    local t=body:GetSocketTransform(names[i],2)
                    local v=t and t.Translation
                    local c,e=bounds.Origin,bounds.BoxExtent
                    if v and math.abs(v.X-c.X)<=e.X+2 and math.abs(v.Y-c.Y)<=e.Y+2 and math.abs(v.Z-c.Z)<=e.Z+2 then socket=v;break end
                end
            end
        end)
        return V234.watch_face_module.fit(authored,bounds,normal,socket)
    end)
    if ok and result then
        S.watch_face_mounts[key]=result
        log("WATCH FACE SNAP: "..tostring(origin).." | local_xyz="..string.format("%.3f,%.3f,%.3f",result.location.X,result.location.Y,result.location.Z))
        return result
    end
    if not S.watch_face_mount_warned then S.watch_face_mount_warned=true;log("WATCH FACE SNAP: geometry unavailable | "..tostring(result).."; retaining authored face") end
    return authored
end

local function link_watch_child_to_body(child, label, is_face)
    if not valid(child) or not valid(S.watch) then return false end
    local key = safe_address(child)
    if key == nil then return false end

    local already_parented = safe_address(safe_property(child, "AttachParent"))
        == safe_address(S.watch)
    if not already_parented then
        remove_stale_motion_state(child, label)
        local ok, attached = pcall(function()
            -- KeepWorld on the first attach preserves the game's authored
            -- body-to-face relationship, then Relative* becomes stable.
            return child:K2_AttachTo(
                S.watch,
                uevrUtils.fname_from_string("None"),
                1,
                false
            )
        end)
        if not ok or attached == false then
            log("WATCH: failed to lock " .. tostring(label) .. " to FPWristwatch")
            return false
        end
    end

    if S.watch_child_transforms[key] == nil then
        S.watch_child_transforms[key] = copy_relative_transform(child)
    end
    local authored = S.watch_child_transforms[key]
    if authored and not authored.aligned_geometry then
        local ok,bounds=pcall(function()
            local asset=safe_property(S.watch,"StaticMesh") or safe_property(S.watch,"SkeletalMesh")
            return asset and asset:GetBounds()
        end)
        if ok and bounds then V234.align_watch_child_geometry(authored,bounds.Origin) end
    end
    if authored and S.original_item_materials~=true then
        authored=authored.aligned_transform or authored
    end
    if authored ~= nil then
        if is_face then
            authored=V234.watch_face_mount(authored,S.watch)
            if S.watch_face_snap_enabled then pcall(function() child:SetPivot(uevrUtils.vector_2(0.5,0.5)) end) end
            pcall(function()
                apply_relative_transform(
                    child,
                    authored,
                    S.settings.watch_face_location,
                    S.settings.watch_face_rotation
                )
            end)
        else
            pcall(function() apply_relative_transform(child, authored) end)
        end
    end
    if not S.watch_logged[key] then
        if is_face then
            -- Initialize once. Repeated redraw/render-state forcing caused
            -- watch flicker in older builds, so this is intentionally not an
            -- every-tick operation.
            pcall(function() child:SetRenderInMainPass(true) end)
            pcall(function() child:SetComponentTickEnabled(true) end)
            pcall(function() child:Activate(true) end)
            pcall(function() child:SetTickWhenOffscreen(true) end)
            pcall(function() child:set_property("bTickWhenOffscreen", true) end)
            pcall(function() child:set_property("bManuallyRedraw", false) end)
            pcall(function() child:InitWidget() end)
        end
        S.watch_logged[key] = true
        log("WATCH: " .. tostring(label) .. " locked to physical FPWristwatch body")
    end
    return true
end

-- Read scale in world space before changing attachment parents. Relative scale
-- includes neither socket nor ancestor scale and cannot cross attachment frames.
function V234.world_scale(component)
    local ok,v=pcall(function() return component:K2_GetComponentScale() end)
    if not ok or not v then return nil end
    local result={X=tonumber(v.X),Y=tonumber(v.Y),Z=tonumber(v.Z)}
    for _,axis in ipairs({"X","Y","Z"}) do
        local n=result[axis]
        if not n or n~=n or math.abs(n)<0.000001 or math.abs(n)>10000 then return nil end
    end
    return result
end

function V234.world_scale_text(component)
    local v=V234.world_scale(component)
    return v and string.format("%.6f,%.6f,%.6f",v.X,v.Y,v.Z) or "unavailable"
end

function V234.scale_for_parent(world,parent)
    local scale=V234.world_scale(parent)
    if not world or not scale then return nil end
    return {X=world.X/scale.X,Y=world.Y/scale.Y,Z=world.Z/scale.Z}
end

function V234.watch_mesh_asset(component)
    local static=safe_property(component,"StaticMesh")
    if valid(static) then return static,"static" end
    local skeletal=safe_property(component,"SkeletalMesh") or safe_property(component,"SkeletalMeshAsset")
    if not valid(skeletal) then pcall(function() skeletal=component:GetSkeletalMeshAsset() end) end
    if valid(skeletal) then return skeletal,"skeletal" end
    return nil,nil
end

function V234.capture_watch_visual_mount(left)
    local key=safe_address(left)
    if S.watch_visual_mount and S.watch_visual_mount.component==key then
        return S.watch_visual_mount.transform
    end
    local ok,result=pcall(function()
        local km=uevrUtils.find_default_instance("Class /Script/Engine.KismetMathLibrary")
        local wrist=uevrUtils.fname_from_string("l_hand")
        local current_wrist=left:GetBoneTransformByName(wrist,1)
        if not current_wrist then error("editable wrist transform unavailable") end
        local accepted=S.controller_hand_mounts and S.controller_hand_mounts[Handed.Left]
        if not accepted or accepted.component~=key then error("corrected hand mount not ready") end
        -- Use the accepted plain-hand placement, never a fresh stale/reference
        -- translation from the skeletal API (which can still report 53 cm).
        local wrist_at=accepted.wrist
        if not wrist_at then error("corrected wrist placement unavailable") end
        local a=S.watch_transform
        if not a then error("authored watch transform unavailable") end
        -- Extract only authored watch-to-wrist orientation from the original
        -- skeleton. Actual local geometry bounds determine the new mount pivot.
        -- No original chest position or socket translation enters the mount.
        local source=S.watch_source_parent
        if not valid(source) then error("authored watch parent unavailable") end
        if not S.watch_wrist_local then
            local socket=S.watch_source_socket or uevrUtils.fname_from_string("None")
            local socket_pose=source:GetSocketTransform(socket,0)
            local skeleton=valid(S.fp_arms) and S.fp_arms or source
            local source_wrist=skeleton:GetSocketTransform(wrist,0)
            if not socket_pose or not source_wrist then error("authored wrist relationship unavailable") end
            local authored=km:MakeTransform(uevrUtils.vector(a.location.X,a.location.Y,a.location.Z),
                uevrUtils.rotator(a.rotation.Pitch,a.rotation.Yaw,a.rotation.Roll),
                uevrUtils.vector(a.scale.X,a.scale.Y,a.scale.Z))
            local source_mount=km:ComposeTransforms(authored,socket_pose)
            S.watch_wrist_local=km:ComposeTransforms(source_mount,km:InvertTransform(source_wrist))
        end
        local inherited=V234.scale_for_parent(S.watch_world_scale,left)
        if not inherited then error("watch world scale unavailable") end
        local q=S.watch_wrist_local.Rotation
        local local_rotation=uevrUtils.rotatorFromQuat(q.X,q.Y,q.Z,q.W)
        local orientation=km:MakeTransform(uevrUtils.vector(0,0,0),local_rotation,
            uevrUtils.vector(1,1,1))
        local mounted=km:ComposeTransforms(orientation,current_wrist)
        local oq=mounted.Rotation
        local adjusted=uevrUtils.rotatorFromQuat(oq.X,oq.Y,oq.Z,oq.W)
        local tweak=S.settings and S.settings.watch_rotation or {Pitch=0,Yaw=0,Roll=0}
        adjusted=uevrUtils.rotator(adjusted.Pitch+tweak.Pitch,adjusted.Yaw+tweak.Yaw,adjusted.Roll+tweak.Roll)
        mounted=km:MakeTransform(mounted.Translation,adjusted,uevrUtils.vector(inherited.X,inherited.Y,inherited.Z))
        local mesh=V234.watch_mesh_asset(S.watch)
        if not valid(mesh) then error("watch mesh asset unavailable") end
        local bounds=mesh:GetBounds()
        local center=bounds and bounds.Origin
        if not center then error("watch local geometry bounds unavailable") end
        local center_at=km:TransformLocation(mounted,center)
        local t,q=mounted.Translation,mounted.Rotation
        local r=uevrUtils.rotatorFromQuat(q.X,q.Y,q.Z,q.W)
        -- Centre actual watch geometry, not its often remote authored pivot,
        -- at the editable wrist. Saved watch XYZ remains a local fine tune.
        return {location={X=t.X+wrist_at.X-center_at.X,Y=t.Y+wrist_at.Y-center_at.Y,Z=t.Z+wrist_at.Z-center_at.Z},
            rotation={Pitch=r.Pitch,Yaw=r.Yaw,Roll=r.Roll},scale=inherited}
    end)
    if not ok then
        if S.watch_mount_error~=tostring(result) then
            S.watch_mount_error=tostring(result);log("WATCH WRIST MOUNT: unavailable | "..tostring(result))
        end
        return nil
    end
    S.watch_mount_error=nil
    S.watch_visual_mount={component=key,transform=result}
    local accepted=S.controller_hand_mounts[Handed.Left].wrist
    log("WATCH FIXED FRAME: accepted_left_wrist="..string.format("%.3f,%.3f,%.3f",accepted.X,accepted.Y,accepted.Z)
        .." | relative_body="..string.format("%.3f,%.3f,%.3f",result.location.X,result.location.Y,result.location.Z))
    log("WATCH WRIST MOUNT: watch geometry centre anchored to accepted plain-material LEFT wrist"
        .." | source_world_scale="..string.format("%.6f,%.6f,%.6f",S.watch_world_scale.X,S.watch_world_scale.Y,S.watch_world_scale.Z))
    return result
end

-- Keep presentation meshes in the undeformed geometry space used while
-- fitting V57. Original viewmodel shaders are an explicit comparison option.
-- Cache per component; no queries, MID creation or material writes per frame.
function V234.aligned_item_materials(component,cache,tint)
    if not valid(component) then return cache end
    local key=safe_address(component)
    local aligned=S.original_item_materials~=true
    if not cache or cache.component~=key then
        local ok,materials=pcall(function() return component:GetMaterials() end)
        if not ok or not materials then return nil end
        cache={component=key,materials={},colour={}}
        for i=1,#materials do cache.materials[i]=materials[i] end
    end
    if cache.aligned==aligned then return cache end
    for i,material in ipairs(cache.materials) do
        if aligned and not cache.colour[i] then
            cache.colour[i]=V234.hand_color_surface(component,i-1,material,tint)
        end
        pcall(function() component:SetMaterial(i-1,aligned and (cache.colour[i] or material) or material) end)
    end
    cache.aligned=aligned
    return cache
end
function V234.apply_watch_material_baseline()
    local body=V234.watch_proxy and V234.watch_proxy.current and V234.watch_proxy.current.body or S.watch
    S.watch_material_cache=V234.aligned_item_materials(body,S.watch_material_cache,{0.20,0.13,0.08})
end
function V234.apply_weapon_material_baseline(component)
    if not valid(component) then return end
    local key=safe_address(component)
    S.held_material_cache=S.held_material_cache or {}
    -- V223: held items also take the game's colour values and get a colour on
    -- parts that have no picture. Hands and the watch are left as they were.
    V234.world_surface.item_mode=true
    local ok,cache=pcall(V234.aligned_item_materials,component,S.held_material_cache[key],{0.30,0.32,0.35})
    V234.world_surface.item_mode=false
    if ok then S.held_material_cache[key]=cache
    elseif V234.v223_surface_error~=tostring(cache) then V234.v223_surface_error=tostring(cache);log("HELD SURFACE: build stopped | "..tostring(cache)) end
end

function V234.destroy_watch_snap_proxy()
    if V234.watch_proxy and V234.watch_proxy.current and valid(S.watch_light) and valid(S.watch) then
        pcall(function()
            S.watch_light:K2_AttachTo(S.watch,uevrUtils.fname_from_string("None"),0,false)
            local a=S.watch_child_transforms[safe_address(S.watch_light)]
            if a then apply_relative_transform(S.watch_light,a) end
        end)
    end
    if V234.watch_proxy then V234.watch_proxy:destroy() end
    S.watch_material_cache=nil
end
function V234.mount_watch_snap_proxy(left,wrist_mount)
    if V234.watch_proxy_failure_at and os.clock()-V234.watch_proxy_failure_at<5 then return false end
    if not V234.watch_proxy then
        V234.watch_proxy=V234.watch_proxy_module.new({
            valid=valid,address=safe_address,none=uevrUtils.fname_from_string("None"),log=log,
            destroy=function(c) uevrUtils.detachAndDestroyComponent(c,true,false) end,
            create_body=function(source)
                local asset,kind=V234.watch_mesh_asset(source)
                local c=nil
                if kind=="static" then
                    c=uevrUtils.createStaticMeshComponent(asset,{visible=true,collisionEnabled=false,tag="AbioticVR_WatchSnapBody"})
                elseif kind=="skeletal" then
                    c=uevrUtils.createPoseableMeshFromSkeletalMesh(source,{useDefaultPose=false,showDebug=false,tag="AbioticVR_WatchSnapBody"})
                end
                if valid(c) then
                    pcall(function() c:SetCastShadow(false);c:SetGenerateOverlapEvents(false);c:SetComponentTickEnabled(false) end)
                    if S.watch_material_cache and S.watch_material_cache.component==safe_address(source) then
                        for i,m in ipairs(S.watch_material_cache.materials) do
                            c:SetMaterial(i-1,m);source:SetMaterial(i-1,m)
                        end
                    else uevrUtils.copyMaterials(source,c,false) end
                end
                return c
            end,
            create_face=function(widget,source)
                local c=uevrUtils.createWidgetComponent(widget,{removeFromViewport=false,twoSided=true,
                    drawSize=source:GetDrawSize(),tag="AbioticVR_WatchSnapFace"})
                if valid(c) then
                    pcall(function() c:SetPivot(source:GetPivot()) end)
                    c:SetWidgetSpace(0);c:SetTickWhenOffscreen(false)
                    pcall(function() c:SetCollisionEnabled(0);c:SetCastShadow(false);c:SetGenerateOverlapEvents(false) end)
                end
                return c
            end})
    end
    local p=V234.watch_proxy:ensure(S.watch,S.watch_widget)
    if not p then return false end
    if safe_address(safe_property(p.body,"AttachParent"))~=safe_address(left) then
        if p.body:K2_AttachTo(left,uevrUtils.fname_from_string("None"),0,false)==false then return false end
    end
    apply_relative_transform(p.body,wrist_mount,V234.v92_watch_location())
    local authored=S.watch_child_transforms[safe_address(S.watch_widget)]
    if authored then
        if S.original_item_materials~=true then authored=authored.aligned_transform or authored end
        authored=V234.watch_face_mount(authored,p.body)
        if S.watch_face_snap_enabled then pcall(function() p.face:SetPivot(uevrUtils.vector_2(0.5,0.5)) end) end
        apply_relative_transform(p.face,authored,S.settings.watch_face_location,S.settings.watch_face_rotation)
    end
    if valid(S.watch_light) then
        if safe_address(safe_property(S.watch_light,"AttachParent"))~=safe_address(p.body) then
            S.watch_light:K2_AttachTo(p.body,uevrUtils.fname_from_string("None"),0,false)
        end
        local light=S.watch_child_transforms[safe_address(S.watch_light)]
        if light then apply_relative_transform(S.watch_light,light) end
    end
    V234.apply_watch_material_baseline()
    -- V266: while the game says "viewing the watch" and the face stayed closed, the runtime asks for it open
    V234.watch_proxy:set_face_mode((_G.AbioticFactorVR_V38.afvr_watch_force==true and S.watch_face_mode=="native") and "on" or S.watch_face_mode)
    V234.watch_proxy:hide_sources()
    V234.repair_local_render_state(p.body,"snapped watch body",true)
    if p.face_open then V234.repair_local_render_state(p.face,"snapped watch face",true)
    else V234.ensure_local_hidden_state(p.face) end
    return true
end

local function mount_watch_to_left_hand()
    if not valid(S.watch) or not hands.exists() then return end
    local left = S.raw_tracking_components[Handed.Left]
    if not valid(left) then return end

    if S.watch_proxy_enabled and V234.watch_proxy and V234.watch_proxy.current then
        local wrist_mount=V234.capture_watch_visual_mount(left)
        if wrist_mount then
            local ok,err=pcall(V234.mount_watch_snap_proxy,left,wrist_mount)
            if not ok then V234.watch_proxy_failure_at=os.clock();log(tostring(err):find("live watch widget unavailable",1,true) and "WATCH: waiting for the game's watch face; tried again shortly" or ("WATCH SNAP: "..tostring(err))) end
        end
        return
    end
    -- Important ordering: capture and lock the face/light while the watch body
    -- is still in the game's authored FPArms pose.  V1 moved only the body,
    -- leaving these child components behind in world space.
    if valid(S.watch_widget) then
        link_watch_child_to_body(S.watch_widget, "live Wristwatch face/widget", true)
    end
    if valid(S.watch_light) then
        link_watch_child_to_body(S.watch_light, "WristwatchLight", false)
    end

    snapshot_watch(S.watch)
    local wrist_mount=V234.capture_watch_visual_mount(left)
    if not wrist_mount then return end
    if S.watch_proxy_enabled then
        local ok,result=pcall(V234.mount_watch_snap_proxy,left,wrist_mount)
        if not ok then V234.watch_proxy_failure_at=os.clock();log(tostring(result):find("live watch widget unavailable",1,true) and "WATCH: waiting for the game's watch face; tried again shortly" or ("WATCH SNAP: "..tostring(result))) end
        if ok and result==true then return end
    end
    local already_parented = safe_address(safe_property(S.watch, "AttachParent"))
        == safe_address(left)
    if already_parented then
        local socket=safe_property(S.watch,"AttachSocketName")
        already_parented=socket==nil or safe_name_value(socket)=="None" or safe_name_value(socket)==""
    end
    if not already_parented then
        remove_stale_motion_state(S.watch, "FPWristwatch")
        local ok, attached = pcall(function()
            return S.watch:K2_AttachTo(
                left,
                uevrUtils.fname_from_string("None"),
                0,
                false
            )
        end)
        if not ok or attached == false then
            log("WATCH: failed to mount complete watch assembly to editable LEFT wrist")
            return
        end
        S.watch_left_parent_repairs = S.watch_left_parent_repairs + 1
    end
    if S.watch_transform ~= nil then
        pcall(function()
            apply_relative_transform(
                S.watch,
                wrist_mount,
                V234.v92_watch_location()
            )
        end)
    end
    V234.apply_watch_material_baseline()
    if not S.watch_logged.body then
        V234.audit_alignment_materials(S.watch,"WATCH")
        S.watch_logged.body = true
        log("WATCH: complete body + face + light assembly mounted to editable LEFT wrist")
    end
end

local destroy_wrist_hotbar
local destroy_secondary_wrist_layers
local destroy_aim_laser
local restore_menu_hud_opacity
local restore_hidden_hud_widgets
local restore_native_reticle_enhancement
local set_vr_pointer_active

local function destroy_hands_for_new_pawn(reason)
    if V234.single_held_owner then V234.single_held_owner:reset() end
    if V234.fire_origin then V234.fire_origin:reset() end;if V234.true_aim then V234.true_aim:restore() end
    local fx=_G.AbioticFactorVR_V38;if fx and fx.clearBarrelFxAnchor then pcall(fx.clearBarrelFxAnchor) end
    -- V261: told before the visible item is removed (the laser beam part is taken off it first)
    if fx and fx.afvr_before_held_release then pcall(fx.afvr_before_held_release) end
    -- A same-world ClientRestart is also used when entering and leaving an
    -- Abiotic vehicle. Keep this session-level requirement across cleanup so
    -- the second pawn-change pass cannot silently downgrade rebuilt hands to
    -- the vehicle-altered native MotionController basis.
    -- UI calibration is an in-world presentation rebuild, not a possession
    -- change. V23.8.9 only preserved this flag for vehicle/ClientRestart paths,
    -- so the rebuilt hands fell back to native_motion_controller even though
    -- their numeric rotations looked correct. Keep raw OpenXR mandatory for
    -- this path and let ensure_jbusfield_hands bind the new components again.
    local preserve_raw_tracking = S.possession_raw_tracking_required == true
        or tostring(reason or "") == "safe hand calibration rebuild"
    if valid(S.held_component) and S.held_source_state ~= nil then
        local source_state = S.held_source_state
        pcall(function() S.held_component:SetVisibility(source_state.visible, false) end)
        pcall(function() S.held_component:SetHiddenInGame(source_state.hidden, false) end)
        pcall(function() S.held_component:SetRenderInMainPass(source_state.render_main) end)
        pcall(function() S.held_component:SetCastShadow(source_state.cast_shadow) end)
    end
    if valid(S.held_visual) then
        pcall(function() uevrUtils.detachAndDestroyComponent(S.held_visual, true, true) end)
    end
    V234.destroy_left_shield_anchor()
    destroy_aim_reference_anchor()
    pcall(function()
        if V234.destroy_left_wrist_hud_anchor ~= nil then V234.destroy_left_wrist_hud_anchor() end
        if V234.destroy_right_wrist_hud_anchor ~= nil then V234.destroy_right_wrist_hud_anchor() end
    end)
    if destroy_aim_laser ~= nil then pcall(function() destroy_aim_laser() end) end
    if destroy_wrist_hotbar ~= nil then pcall(function() destroy_wrist_hotbar(false) end) end
    if destroy_secondary_wrist_layers ~= nil then
        pcall(function() destroy_secondary_wrist_layers(false) end)
    end
    pcall(function() V234.destroy_wrist_preview_outlines() end)
    if restore_menu_hud_opacity ~= nil then
        pcall(function() restore_menu_hud_opacity() end)
    end
    if restore_hidden_hud_widgets ~= nil then
        pcall(function() restore_hidden_hud_widgets() end)
    end
    if restore_native_reticle_enhancement ~= nil then
        pcall(function() restore_native_reticle_enhancement() end)
    end
    if set_vr_pointer_active ~= nil then
        pcall(function() set_vr_pointer_active(false, "world transition") end)
    end
    if V234.watch_proxy and V234.watch_proxy.current then V234.destroy_watch_snap_proxy() end
    if valid(S.watch) and S.watch_material_cache and S.watch_material_cache.component==safe_address(S.watch) then
        for i,m in ipairs(S.watch_material_cache.materials) do
            pcall(function() S.watch:SetMaterial(i-1,m) end)
        end
    end
    S.watch_material_cache=nil
    S.watch_visual_mount=nil
    S.watch_face_mounts=nil;S.watch_face_mount_warned=nil
    if valid(S.watch) and valid(S.watch_source_parent) then
        local ok, attached = pcall(function()
            return S.watch:K2_AttachTo(
                S.watch_source_parent,
                S.watch_source_socket or uevrUtils.fname_from_string("None"),
                1,
                false
            )
        end)
        if ok and attached ~= false then
            -- Remove the user wrist offset and restore the game's exact
            -- authored FPArms-relative baseline before releasing ownership.
            -- This is what prevents a vehicle-era KeepWorld transform from
            -- becoming the next wrist origin.
            if S.watch_transform ~= nil then
                pcall(function() apply_relative_transform(S.watch, S.watch_transform) end)
            end
            S.watch_game_parent_restores = S.watch_game_parent_restores + 1
        else
            log("WATCH: failed to restore authored game parent during presentation cleanup")
        end
    end
    V234.clear_raw_hand_tracking()
    -- uevrlib clears its hand table on pre-level-change. If Unreal destroys the
    -- backing actors first, hands.exists() becomes false while stale Lua
    -- references may still remain. Always reset the library state in that case.
    if hands.exists() then
        pcall(function() hands.destroyHands() end)
    else
        pcall(function() hands.reset() end)
    end
    -- V6-compatible controller ownership: forget only the library's cached
    -- table here. Never destroy a LEFT/RIGHT/HMD controller actor from this
    -- adapter. jbusfield's own level callbacks remain the sole owner of those
    -- roots. V7-V9 actor destruction correlated exactly with the new camera
    -- orbit regression reported by the user.
    pcall(function() controllers.resetControllers() end)
    log("LIFECYCLE: adapter released cached controller references only; no MotionController actor destroyed")
    S.hands_created_for = nil
    S.local_pawn = nil
    S.local_only_marked={}
    if V234.profile_save_queue then V234.profile_save_queue:flush(true) end
    if V234.world_surface then V234.world_surface:reset() end
    if V234.component_reads then V234.component_reads:reset() end
    if V234.hud_discovery_cache then V234.hud_discovery_cache:reset() end
    if V234.screen_effect_cache then V234.screen_effect_cache:reset() end
    if V234.callback_cost then V234.callback_cost:report_and_reset() end
    S.dedicated_raw_tracking = preserve_raw_tracking
    S.raw_tracking_mode = "native_motion_controller"
    S.raw_tracking_logged = {}
    S.net_mode = preserve_raw_tracking and "client_restart_recovery" or "unknown"
    S.fp_arms = nil
    S.watch = nil
    S.watch_widget = nil
    S.watch_light = nil
    S.watch_source_parent = nil
    S.watch_source_socket = nil
    S.watch_world_scale = nil
    S.watch_wrist_local = nil
    if preserve_raw_tracking and S.watch_transform ~= nil then
        S.watch_vehicle_baseline_preserves = S.watch_vehicle_baseline_preserves + 1
        log("WATCH VEHICLE RECOVERY: preserved pre-vehicle authored body/face transforms"
            .. " | preserves=" .. tostring(S.watch_vehicle_baseline_preserves))
    else
        S.watch_transform = nil
        S.watch_child_transforms = {}
    end
    S.watch_logged = {}
    S.held_component = nil
    S.held_visual = nil
    S.held_world_scale = nil
    S.held_asset = nil
    S.held_category = nil
    S.held_family = nil
    S.held_profile_key = nil
    S.held_weapon_type_tag = "none"
    S.held_owner_hand = "RIGHT"
    S.held_contextual_descendant = false
    S.held_source_seen_in_pawn_scan = false
    S.living_ranged_active = false
    S.living_pose_root = nil
    S.living_pose_elapsed = 0.0
    S.held_proxy_kind = nil
    S.held_scale = nil
    S.held_expected_scale = nil
    S.held_source_transform = nil
    S.held_source_state = nil
    S.held_parent_logged = nil
    S.held_orientation_mode = "none"
    S.held_root_bone = nil
    S.held_root_transform = nil
    S.held_root_lock_logged = false
    S.aim_reference_anchor = nil
    S.aim_reference_parent = nil
    S.aim_reference_transform = nil
    S.shield_anchor = nil
    S.shield_anchor_parent = nil
    S.shield_anchor_transform = nil
    S.aim_laser = nil
    S.aim_laser_material = nil
    S.aim_laser_logged = false
    S.aim_laser_muzzle_socket = nil
    S.aim_laser_socket_asset = nil
    S.aim_laser_origin_mode = "none"
    S.aim_laser_target_mode = "none"
    S.aim_alignment_degrees = nil
    S.native_reticle_overlays = {}
    S.native_reticle_overlay_count = 0
    S.native_reticle_scan_count = 0
    S.native_reticle_logged = {}
    S.native_reticle_pointer_active = false
    S.native_reticle_pointer_updates = 0
    S.native_reticle_pointer_restores = 0
    S.native_reticle_pointer_failures = 0
    S.right_hand_hidden = false
    S.haptic_right_trigger_down = false
    S.haptic_trigger_hold_elapsed = 0.0
    S.haptic_use_down = false
    S.removed_motion_states = {}
    S.hidden_body = {}
    S.hotbar_original = nil
    S.hotbar_original_visibility = nil
    S.hotbar_widget = nil
    S.hotbar_component = nil
    S.hotbar_class_name = nil
    S.hotbar_original_parent = nil
    S.hotbar_original_opacity = nil
    S.hotbar_scan_reported = false
    S.hotbar_live_instance = false
    S.wrist_layers = {}
    S.wrist_layer_scan_reported = {}
    S.hud_tree_logged_for = nil
    S.menu_hud_original_opacity = {}
    S.menu_hud_count = 0
    S.menu_hud_logged = {}
    S.vr_pointer_detected_panel = "none"
    S.vr_pointer_next_panel_check = 0.0
    if reason ~= nil then S.transition_reason = tostring(reason) end
end

local function begin_world_transition(reason)
    if S.transition_active then return end
    log("LIFECYCLE: presentation invalidated | reason=" .. tostring(reason)
        .. " | waiting for possessed local pawn + FPArms")
    S.transition_active = true
    S.transition_reason = tostring(reason or "unknown")
    S.pawn_key = nil
    S.pawn_resolution = "none"
    S.client_restart_pawn = nil
    S.missing_pawn_time = 0.0
    destroy_hands_for_new_pawn(reason)
end

local function ensure_jbusfield_hands()
    if not valid(S.fp_arms) or not valid(S.local_pawn) then return end
    local source_key = safe_address(S.fp_arms)
    if both_hands_exist() and S.hands_created_for == source_key then
        ensure_aim_reference_anchor()
        return
    end
    if hands.exists() then
        pcall(function() hands.destroyHands() end)
    else
        -- Important for dedicated-server travel: clear invalid entries left by
        -- actors destroyed during map/world teardown before recreating them.
        pcall(function() hands.reset() end)
    end
    S.hand_recovery_attempts = S.hand_recovery_attempts + 1
    local ok, err = pcall(function()
        -- Match the user-confirmed camera-good V6 behavior. Ask uevrlib for the
        -- ordinary tracked roots; never reject/destroy/rebuild them here.
        controllers.createController(Handed.Left)
        controllers.createController(Handed.Right)
        -- V38.17: create the configured hands, then animate the RIGHT ranged hand
        -- from Abiotic's live FPArms through the official jbusfield API. We leave
        -- animationName nil deliberately so a static attachment pose cannot fight
        -- the live weapon-specific animation source.
        pcall(function() hands.setAutoHandleInput(false) end)
        hands.createFromConfig("hands_parameters", "AbioticHands", nil)
    end)
    if not ok then
        log("Hand creation failed: " .. tostring(err))
        return
    end
    if both_hands_exist() then
        S.hands_created_for = source_key
        S.hand_recovery_successes = S.hand_recovery_successes + 1
        S.transition_active = false
        apply_hand_calibration()
        enforce_raw_hand_tracking()
        ensure_aim_reference_anchor()
        mount_watch_to_left_hand()
        V234.apply_hand_material_probe()
        V234.update_wrist_preview_outlines()
        local left = hands.getHandComponent(Handed.Left, "Arms")
        local right = hands.getHandComponent(Handed.Right, "Arms")
        if valid(right) then
            S.authoritative_right_hand = right
            V234.grip_pose_hand_source = "cached_at_hand_creation"
        end
        local shared_grip = _G.AbioticFactorVR_V38
        if type(shared_grip) == "table" and shared_grip.grip_pose_enabled == true then
            -- V38.22 NEUTRAL BASELINE: capture the untouched generated OPEN pose
            -- immediately. If an item is already held after a lifecycle/vehicle
            -- rebuild, schedule a fresh settled authored r_hand + finger capture
            -- instead of injecting a procedural grip.
            pcall(function() V234.apply_one_hand_grip_pose("open") end)
            V234.grip_pose_neutral_captures=(tonumber(V234.grip_pose_neutral_captures) or 0)+1
            V234.grip_pose_settle_remaining=0
            if valid(S.held_component) and valid(S.held_visual) and tostring(S.held_category or "none")~="none" then
                V234.invalidate_auto_weapon_grip("hand_recreated_pending_authored_capture")
                V234.authored_right_grip_recapture_delay_frames=5
                pcall(V234.request_ranged_hand_pose_burst,"hand_recreated",3)
            end
            pcall(function() V234.refresh_right_hand_item_visibility() end)
        end
        log("SUCCESS: official jbusfield hands created | source_pose=DEFAULT_REFERENCE_POSE"
            .. " | left=" .. safe_full_name(left) .. " | right=" .. safe_full_name(right))
        log("Ownership: LEFT hand -> Left MotionController | RIGHT hand -> Right MotionController | FPArms -> no controller")
        log("LIFECYCLE: hands recovered for current local pawn | pawn_source="
            .. tostring(S.pawn_resolution) .. " | attempts=" .. tostring(S.hand_recovery_attempts)
            .. " | successes=" .. tostring(S.hand_recovery_successes))
    else
        if hands.exists() then pcall(function() hands.destroyHands() end) end
        S.hands_created_for = nil
        log("Hand creation returned without BOTH valid hand components; partial hand state destroyed and retry remains armed")
    end
end

V234.component_reads=require("libs/abiotic_component_reads").new({key=safe_address,property=safe_property,full_name=safe_full_name,name=safe_name})
local function mesh_asset_name(component) return V234.component_reads:asset_name(component) end
function V234.mesh_asset(component) return V234.component_reads:asset(component) end

-- V263: weapons added by other mods (the Jotun machine gun and any other). What an item IS
-- was decided by words in its model's name ("rifle", "pistol", "lmg" in a weapons folder...),
-- so a modded gun with another name was taken for a plain carried item: no gun handling at
-- all (no two-handed hold, no fire / reload animation on the gun you see, no kick).
-- Now the game itself is asked: the weapon in the game's hand (ItemInHand_BP) is a gun when
-- its blueprint class descends from the game's gun class (a class name with "Weapon_Gun"),
-- a melee weapon when from "Weapon_Melee". Everything else then follows as for the game's
-- own guns: the right hand's game hold, the left hand where the game's left hand holds it
-- (read a few seconds after it is first held), the gun's fire / reload animation, hands,
-- kick, flash, barrel.
-- Only for models outside the game's own /Game/ folder (or in a /Mods/ folder): nothing
-- changes for the game's own items. Asked once per model and remembered for the session;
-- only believed while the game's first-person item mesh (CurrentFPItemMesh) is that model.
V234.v263_kinds={}
function V234.v263_mod_asset(text)
    local path=tostring(text or ""):match("(/[^%s]+)")
    if not path then return nil end
    local lower=string.lower(path)
    if lower:sub(1,6)~="/game/" or lower:find("/mods/",1,true) or lower:find("/mod/",1,true) then return path end
    return nil
end
function V234.v263_game_kind(text)
    if _G.AbioticFactorVR_V38.afvr_mod_weapons==false then return nil end
    local path=V234.v263_mod_asset(text)
    if not path then return nil end
    local known=V234.v263_kinds[path]
    if known~=nil then return known or nil end
    local pawn=S.local_pawn
    if not valid(pawn) then return nil end
    local weapon=safe_property(pawn,"ItemInHand_BP")
    local fp=safe_property(pawn,"CurrentFPItemMesh")
    if not valid(weapon) or not valid(fp) then return nil end
    local fp_asset=mesh_asset_name(fp)
    if fp_asset==nil or not string.find(fp_asset,path,1,true) then return nil end -- the game's hand holds something else just now
    local kind,chain=false,{}
    pcall(function()
        local class=weapon:get_class()
        for _=1,12 do
            if not class then break end
            local name=class:get_fname():to_string()
            chain[#chain+1]=name
            local lower=string.lower(name)
            if lower:find("weapon_gun",1,true) then kind="ranged";break end
            if lower:find("weapon_melee",1,true) then kind="melee";break end
            class=class:get_super_struct()
        end
    end)
    if #chain==0 then return nil end -- the class could not be read: asked again next time
    V234.v263_kinds[path]=kind
    V234.v263_logs=(V234.v263_logs or 0)+1
    if V234.v263_logs<=12 then
        log("MODDED ITEM | "..tostring(path).." | the game's class: "..table.concat(chain," < ")
            .." | taken as: "..(kind=="ranged" and "a gun" or (kind=="melee" and "a melee weapon" or "a plain item (by its name, as before)")))
    end
    -- held already under another kind (it was seen before the game had it in hand): taken again
    if kind and valid(S.held_component) and S.held_category~=nil and S.held_category~=kind
        and string.find(tostring(S.held_asset or ""),path,1,true) then
        V234.v263_remount=kind
    end
    return kind or nil
end
_G.AbioticFactorVR_V38.afvrModItemKind=function(text) return V234.v263_game_kind(text) end

local function classify_held_item(asset_name)
    if asset_name == nil then return "tool" end
    do
        local game=V234.v263_game_kind(asset_name)
        if game~=nil then return game end
    end
    -- V38.29.11: inventory/world-held objects are first-class held items, not
    -- broad tools. This must happen before the ranged/melee/tool fallback so
    -- direct r_gun items (bandages, suitcases, food, materials, etc.) use the
    -- same persistent controller-held path as authored descendant items.
    local lower = string.lower(asset_name)
    -- V138: guns win before the generic held-item rule (the Antique Shotgun
    -- lives outside /Weapons/ and was treated as a held item, not a gun)
    -- V223: machine guns added by other mods live outside /Weapons/Ranged/ too
    -- (JotunLMG). "lmg" only counts inside a weapons folder: the letters also
    -- sit inside ordinary names.
    if V234.v223_machine_gun(lower) then return "ranged" end
    for _,token in ipairs({"shotgun","blunderbuss","musket","flintlock","antique","boomstick","doublebarrel","double_barrel","scattergun","handcannon"}) do
        if string.find(lower, token, 1, true) ~= nil then return "ranged" end
    end
    if V234.is_generic_held_item_asset(asset_name) then return "held_item" end
    -- V38.6: ranged authority comes first so names such as PipePistol cannot
    -- be stolen by the generic melee token "pipe". Keep this ordering in
    -- sync with PhysicalActions.
    if string.find(lower, "/weapons/ranged/", 1, true) ~= nil
        or string.find(lower, "/weapons/guns/", 1, true) ~= nil
        or string.find(lower, "pistol", 1, true) ~= nil
        or string.find(lower, "rifle", 1, true) ~= nil
        or string.find(lower, "shotgun", 1, true) ~= nil
        or string.find(lower, "crossbow", 1, true) ~= nil
        or string.find(lower, "revolver", 1, true) ~= nil
        or string.find(lower, "magnum", 1, true) ~= nil
        or string.find(lower, "smg", 1, true) ~= nil
        or string.find(lower, "skink", 1, true) ~= nil
        or string.find(lower, "livingweapon", 1, true) ~= nil
        or string.find(lower, "living_weapon", 1, true) ~= nil
        or string.find(lower, "creaturegun", 1, true) ~= nil
        or string.find(lower, "creature_gun", 1, true) ~= nil then
        return "ranged"
    end
    if string.find(lower, "/weapons/melee/", 1, true) ~= nil then return "melee" end
    local melee_tokens = {
        "hammer", "mallet", "pickaxe", "wrench", "crowbar", "spear",
        "scepter", "sceptre", "knife", "sword", "baton", "club",
        "sledge", "umbrella", "oar", "mop", "pipe", "deskleg",
        "hatchet", "largehatchet", "large_hatchet", "greataxe", "great_axe",
        "katana", "saber", "sabre", "hardlight", "techscepter", "techsceptre",
        "laserblade", "laser_blade", "energyblade", "energy_blade", "flail",
        "greatsword", "great_sword", "_axe", "/axe/"
    }
    for _, token in ipairs(melee_tokens) do
        if string.find(lower, token, 1, true) ~= nil then return "melee" end
    end
    return "tool"
end

local function weapon_family_from_asset(asset_name, category)
    if category == "melee" then
        local lower = string.lower(tostring(asset_name or ""))
        -- Abiotic's laser-katana-like weapon has appeared in prior logs as the
        -- TechScepter/SK_TechSceptre asset. Include common future naming too.
        local laser_katana_tokens = {
            "techscepter", "techsceptre", "katana", "laserkatana", "laser_katana",
            "hardlightsaber", "hardlight_saber", "hardlightblade", "hardlight_blade", "laserblade",
            "laser_blade", "lasersword", "laser_sword", "energyblade",
            "energy_blade", "lightsaber", "light_saber"
        }
        for _, token in ipairs(laser_katana_tokens) do
            if string.find(lower, token, 1, true) ~= nil then
                return "laser_katana_manual"
            end
        end

        -- A pickaxe uses the normal-melee calibration even though its asset
        -- name contains "axe". Everything else with a true axe/hatchet mesh
        -- name belongs to the independently adjustable hatchet class.
        if string.find(lower, "pickaxe", 1, true) ~= nil
            or string.find(lower, "pick_axe", 1, true) ~= nil then
            return "melee_calibrated"
        end
        local hatchet_tokens = {
            "largehatchet", "large_hatchet", "greataxe", "great_axe",
            "hatchet", "handaxe", "hand_axe", "battleaxe", "battle_axe",
            "fireaxe", "fire_axe", "woodaxe", "wood_axe", "/axe/",
            "axe_", "_axe.", "sm_axe", "sk_axe", "/axe"
        }
        for _, token in ipairs(hatchet_tokens) do
            if string.find(lower, token, 1, true) ~= nil then
                return "hatchet_axe_manual"
            end
        end
        return "melee_calibrated"
    end
    return category or "tool"
end

local function force_held_item_visible(component)
    if component == nil then return end
    -- V229: put out of sight for a menu on purpose (V228). Showing it here made it blink.
    if V234.v228_lowered ~= nil and V234.v228_lowered.visual == component then return end
    pcall(function()
        if component.SetIsReplicated ~= nil then component:SetIsReplicated(false) end
    end)
    force_local_render_state(component, "held visual proxy", true)
    pcall(function() component:SetComponentTickEnabled(true) end)
    -- This is the sole visible weapon owner, so its shadow is the only weapon
    -- shadow allowed to remain. The hidden FPArms source casts no shadow.
    pcall(function() component:SetCastShadow(true) end)
    pcall(function() component:SetCollisionEnabled(0, false) end)
    pcall(function()
        if component.SetFirstPersonPrimitiveType ~= nil then
            component:SetFirstPersonPrimitiveType(0)
        elseif component.FirstPersonPrimitiveType ~= nil then
            component.FirstPersonPrimitiveType = 0
        end
    end)
end

-- V38.28.5: pivot-independent HELD_ITEM centering.
-- Different Abiotic pickup meshes use very different authored pivots, so copying
-- Salt's component XYZ alone can still leave the visible mesh far to the right.
-- We keep Salt's exact transform as the orientation/scale baseline, then move only
-- the LOCAL VR visual proxy until its rendered bounds center occupies the same
-- parent-local palm point. Gameplay/source components are never moved.
function V234.normalize_held_item_visual_center()
    if not valid(S.held_visual) or not V234.is_generic_held_item_asset(S.held_asset) then return false end
    local key=exact_weapon_key(S.held_asset)
    local profile=type(S.weapon_profiles)=="table" and S.weapon_profiles[key] or nil
    if type(profile)=="table" and profile.held_item_manual_override==true and not V234.is_salt_profile(profile,key) then
        S.held_item_center_retry_remaining=0
        S.held_orientation_mode="held_item_manual_exact"
        return true
    end
    local bounds=safe_property(S.held_visual,"Bounds")
    local origin=bounds and safe_property(bounds,"Origin") or nil
    local parent=safe_property(S.held_visual,"AttachParent")
    if origin==nil or not valid(parent) or parent.K2_GetComponentToWorld==nil then return false end
    if V234._kismet_math==nil then
        local km=nil;pcall(function() km=uevrUtils.find_default_instance("Class /Script/Engine.KismetMathLibrary") end)
        V234._kismet_math=km or false
    end
    local km=V234._kismet_math
    if km==false or km==nil or km.InverseTransformLocation==nil then return false end
    local parent_transform=nil
    pcall(function() parent_transform=parent:K2_GetComponentToWorld() end)
    if parent_transform==nil then return false end
    local center=nil
    local ok,res=pcall(function() return km:InverseTransformLocation(parent_transform,origin) end)
    if ok then center=res end
    if center==nil then return false end
    local cx,cy,cz=tonumber(center.X),tonumber(center.Y),tonumber(center.Z)
    if cx==nil or cy==nil or cz==nil or cx~=cx or cy~=cy or cz~=cz then return false end

    -- Salt itself defines the runtime palm anchor whenever it is encountered.
    if V234.is_salt_profile(profile,key) or string.find(string.lower(tostring(S.held_asset or "")),"sm_salt",1,true) then
        S.held_item_salt_center_anchor={X=cx,Y=cy,Z=cz}
        S.held_item_center_anchor_source="runtime_salt_bounds"
        if S.held_item_center_logged_asset~=tostring(S.held_asset) then
            S.held_item_center_logged_asset=tostring(S.held_asset)
            log("HELD ITEM PALM ANCHOR: captured from Salt visible bounds | parent_local="
                ..string.format("%.3f,%.3f,%.3f",cx,cy,cz).." | runtime_only=true")
        end
        S.held_item_center_retry_remaining=0
        S.held_orientation_mode="held_item_salt_reference"
        return true
    end

    V234.load_weapon_type_profiles()
    local desired=S.held_item_salt_center_anchor
    if type(desired)~="table" then
        local salt=type(S.weapon_type_profiles)=="table" and S.weapon_type_profiles.held_item or nil
        local loc=type(salt)=="table" and salt.location or nil
        if type(loc)=="table" then
            desired={X=tonumber(loc.X) or -0.30,Y=tonumber(loc.Y) or 0.50,Z=tonumber(loc.Z) or 0.15}
            S.held_item_center_anchor_source="salt_profile_fallback"
        else
            desired={X=-0.30,Y=0.50,Z=0.15}
            S.held_item_center_anchor_source="public_salt_fallback"
        end
    end
    local dx=(tonumber(desired.X) or 0)-cx
    local dy=(tonumber(desired.Y) or 0)-cy
    local dz=(tonumber(desired.Z) or 0)-cz
    local distance=math.sqrt(dx*dx+dy*dy+dz*dz)
    if distance>60.0 then
        S.held_item_center_skips=(tonumber(S.held_item_center_skips) or 0)+1
        S.held_item_center_retry_remaining=0
        if S.held_item_center_logged_asset~=tostring(S.held_asset) then
            S.held_item_center_logged_asset=tostring(S.held_asset)
            log("HELD ITEM PALM CENTER: rejected implausible correction | asset="..tostring(S.held_asset)
                .." | delta_cm="..string.format("%.2f",distance))
        end
        return false
    end
    if distance<=0.05 then
        S.held_orientation_mode="held_item_salt_centered"
        return true
    end
    local rel=safe_property(S.held_visual,"RelativeLocation")
    if rel==nil then return false end
    local target={X=(tonumber(rel.X) or 0)+dx,Y=(tonumber(rel.Y) or 0)+dy,Z=(tonumber(rel.Z) or 0)+dz}
    local wrote=pcall(function() uevrUtils.set_component_relative_location(S.held_visual,target) end)
    if not wrote then return false end
    S.held_item_center_repairs=(tonumber(S.held_item_center_repairs) or 0)+1
    S.held_orientation_mode="held_item_salt_centered"
    if S.held_item_center_logged_asset~=tostring(S.held_asset) then
        S.held_item_center_logged_asset=tostring(S.held_asset)
        log("HELD ITEM PALM CENTER: normalized visible bounds to Salt/palm anchor | asset="
            ..tostring(S.held_asset).." | correction_cm="..string.format("%.2f",distance)
            .." | anchor_source="..tostring(S.held_item_center_anchor_source or "unknown"))
    end
    return true
end

local function apply_held_item_transform()
    if not valid(S.held_visual) then return false end
    local category = S.held_category
    local location = S.settings.ranged_location
    local rotation = S.settings.ranged_rotation
    if category == "melee" then
        location = S.settings.melee_location
        rotation = S.settings.melee_rotation
        if S.held_family == "hatchet_axe_manual" then
            location = S.settings.hatchet_location
            rotation = S.settings.hatchet_rotation
        elseif S.held_family == "laser_katana_manual" then
            location = S.settings.laser_katana_location
            rotation = S.settings.laser_katana_rotation
        end
    end
    local exact_profile = ensure_exact_weapon_profile(S.held_asset, category, S.held_family)
    if exact_profile ~= nil then
        location = exact_profile.location
        rotation = exact_profile.rotation
    end
    -- V218: guns in the RIGHT hand are placed the way the game holds them
    -- (the fit's size stays; the fit itself is kept and used when this is off).
    local game_hold=nil
    local wrist_target=nil
    -- V222: melee weapons, tools and every other item in the RIGHT hand too
    -- (they keep the direction of their own fit; see libs/abiotic_game_grip.lua).
    local fit_location,fit_rotation=location,rotation
    local kind=category=="ranged" and "gun" or "item"
    if kind=="item" and S.held_owner_hand~="LEFT" and V234.v222_want_item_grip then pcall(V234.v222_want_item_grip) end
    if category~=nil and category~="none" and S.held_owner_hand~="LEFT" and V234.v218_game_hold then
        local ok,gl,gr,how=pcall(V234.v218_game_hold,S.held_asset,kind,fit_rotation)
        if ok and gl and gr then
            location=gl;rotation=gr;game_hold=how
            -- V219: gun straight along the controller, hand turned at the wrist to hold it as the game does
            local lib=V234.game_grip_lib
            local ref=S.aim_reference_transform
            if lib.wrist_wanted(_G.AbioticFactorVR_V38.afvr_game_hold,how) and type(ref)=="table" then
                local okw,bp,br,turned,moved,bq=pcall(lib.wrist,ref.location,ref.rotation,(V234.game_grip:get(S.held_asset)),gl,gr)
                if okw and bp and turned<=(kind=="gun" and lib.TURN_GUN or lib.TURN_ITEM) and moved<=lib.MOVE_MAX then
                    wrist_target={p=bp,r=br,q=bq}
                    local sig=tostring(S.held_asset).."|"..string.format("%.1f|%.1f",turned,moved)
                    if V234.v219_wrist_logged~=sig then
                        V234.v219_wrist_logged=sig
                        log(string.format("GAME HOLD wrist | %s | hand turned %.0f deg, moved %.1f cm to hold the %s as the game does",lib.short(S.held_asset),turned,moved,kind=="gun" and "straight gun" or "item"))
                    end
                elseif okw and bp then
                    local sig=tostring(S.held_asset).."|no"
                    if V234.v219_wrist_logged~=sig then
                        V234.v219_wrist_logged=sig
                        log(string.format("GAME HOLD wrist | %s | not turned: it would need %.0f deg / %.1f cm%s",lib.short(S.held_asset),turned,moved,kind=="item" and " | its own fit is used" or ""))
                    end
                    -- an item whose fit points too far from the game's hold keeps its own fit entirely
                    if kind=="item" then location=fit_location;rotation=fit_rotation;game_hold=nil;V234.v218_how="own fit (too far from the game's hold)" end
                end
            end
        end
    end
    if V234.v219_wrist_set then pcall(V234.v219_wrist_set,wrist_target) end
    -- Shield profiles stay stored in canonical 224607 coordinates so existing
    -- exact/type defaults remain valid. Presentation mirrors only local Y and
    -- yaw/roll into the LEFT shield reference.
    if S.held_owner_hand=="LEFT" and V234.held_item_is_left_hand_shield(S.held_asset,category) then
        location={X=tonumber(location and location.X) or 0.0,Y=-(tonumber(location and location.Y) or 0.0),Z=tonumber(location and location.Z) or 0.0}
        rotation={Pitch=tonumber(rotation and rotation.Pitch) or 0.0,Yaw=-(tonumber(rotation and rotation.Yaw) or 0.0),Roll=-(tonumber(rotation and rotation.Roll) or 0.0)}
    end
    -- Saved per-item offsets are relative to the editable tracked wrist.
    -- No FPArms world rotation or animation pose overwrites them.
    if S.held_owner_hand=="LEFT" and V234.held_item_is_left_hand_shield(S.held_asset,category) then
        S.held_orientation_mode="left_shield_mirrored_224607"
    elseif game_hold and category ~= "ranged" then
        S.held_orientation_mode = "game_hold_"..tostring(game_hold)
    elseif category == "ranged" then
        S.held_orientation_mode = game_hold and ("game_hold_"..tostring(game_hold)) or (exact_profile and "exact_weapon_profile" or "calibrated_ranged")
    elseif S.held_family == "hatchet_axe_manual" then
        S.held_orientation_mode = "manual_hatchet_axe"
    elseif S.held_family == "laser_katana_manual" then
        S.held_orientation_mode = "manual_laser_katana"
    else
        S.held_orientation_mode = tostring(category or "tool") .. "_calibrated"
    end
    local expected=nil
    if S.held_scale ~= nil then
        local multiplier = exact_profile ~= nil and tonumber(exact_profile.scale_multiplier) or 1.0
        multiplier = math.max(0.10, math.min(3.00, multiplier or 1.0))
        -- V297: "Size of everything you hold" (Start Here: 1x / 1.25x / 1.5x / 2x), on top of
        -- each item's own size. The item's place is scaled with it, so the part your hand
        -- holds stays in your hand and the item grows outward from there. Nothing is
        -- written into any item's saved fit.
        local all=tonumber(_G.AbioticFactorVR_V38.afvr_item_size) or 1.0
        if all~=all then all=1.0 end
        all=math.max(1.0,math.min(2.0,all))
        if all~=1.0 then
            multiplier=multiplier*all
            if location~=nil then
                location={X=(tonumber(location.X) or 0.0)*all,Y=(tonumber(location.Y) or 0.0)*all,Z=(tonumber(location.Z) or 0.0)*all}
            end
        end
        S.held_all_size=all
        expected={X=(S.held_scale.X or 1.0)*multiplier,Y=(S.held_scale.Y or 1.0)*multiplier,Z=(S.held_scale.Z or 1.0)*multiplier}
        S.held_expected_scale=expected
    end
    pcall(function() V234.transform_guard.apply(S.held_visual,location,rotation,expected,safe_property,{
        location=uevrUtils.set_component_relative_location,rotation=uevrUtils.set_component_relative_rotation,scale=uevrUtils.set_component_relative_scale}) end)
    force_held_item_visible(S.held_visual)
    -- V38.29.10: exact per-item XYZ/PYR owns ordinary held-item placement.
    -- Bounds-to-Salt centering is retired; it fought exact profiles and produced
    -- the visible "floating above the hand" behavior on differently shaped items.
    S.held_item_center_retry_remaining=0
    return true
end


V234.v218_reapply=function() if valid(S.held_visual) then return apply_held_item_transform() end end
_G.AbioticFactorVR_V38.afvrReapplyHeld=function() V234.v218_logged=nil;return V234.v218_reapply() end

function V234.validate_held_proxy_scale()
    if not valid(S.held_visual) or type(S.held_expected_scale)~="table" then return true end
    local cur=safe_property(S.held_visual,"RelativeScale3D");if cur==nil then return true end
    local ex=S.held_expected_scale;local cx,cy,cz=tonumber(cur.X),tonumber(cur.Y),tonumber(cur.Z)
    local function bad(c,e) return c==nil or c~=c or math.abs(e or 0)<0.000001 or math.abs(c-(e or 0))>math.max(0.00001,math.abs(e or 0)*0.05) end
    if bad(cx,ex.X) or bad(cy,ex.Y) or bad(cz,ex.Z) then
        pcall(function() uevrUtils.set_component_relative_scale(S.held_visual,{X=ex.X,Y=ex.Y,Z=ex.Z}) end)
        S.held_scale_watchdog_repairs=(tonumber(S.held_scale_watchdog_repairs) or 0)+1
        log("HELD SCALE WATCHDOG: repaired proxy scale before giant-weapon presentation | asset="..tostring(S.held_asset).." | expected="..string.format("%.6f,%.6f,%.6f",ex.X or 0,ex.Y or 0,ex.Z or 0).." | observed="..tostring(cx)..","..tostring(cy)..","..tostring(cz))
        return false
    end
    return true
end

function V234.should_hide_right_hand(has_item)
    if not has_item then return false end
    local shared = _G.AbioticFactorVR_V38
    if type(shared) == "table" and shared.grip_pose_enabled == true and shared.grip_pose_show_hand == true then
        return false
    end
    local mode = math.max(1, math.min(3, tonumber(S.settings.right_hand_visibility_mode) or 3))
    if mode == 1 then return false end
    if mode == 2 then return S.held_category == "ranged" end
    return true
end

function V234.pulse_haptic(hand, duration, frequency, strength, kind)
    if S.settings.haptics_enabled ~= true or S.transition_active then return false end
    if uevrUtils.triggerHapticVibration == nil then
        S.haptic_failures = S.haptic_failures + 1
        return false
    end
    local intensity = math.max(0.10, math.min(1.00, tonumber(S.settings.haptics_intensity) or 0.60))
    local amplitude = math.max(0.05, math.min(1.00, intensity * (tonumber(strength) or 1.0)))
    local ok = pcall(function()
        uevrUtils.triggerHapticVibration(
            hand,
            0.0,
            math.max(0.01, math.min(0.15, tonumber(duration) or 0.04)),
            tonumber(frequency) or 1000.0,
            amplitude
        )
    end)
    if not ok then
        S.haptic_failures = S.haptic_failures + 1
        return false
    end
    kind = tostring(kind or "other")
    S.haptic_pulses = S.haptic_pulses + 1
    S.haptic_last_kind = kind
    if kind == "ranged" then S.haptic_ranged_pulses = S.haptic_ranged_pulses + 1 end
    if kind == "melee" then S.haptic_melee_pulses = S.haptic_melee_pulses + 1 end
    if kind == "tool" then S.haptic_tool_pulses = S.haptic_tool_pulses + 1 end
    if kind == "menu" then S.haptic_menu_pulses = S.haptic_menu_pulses + 1 end
    if kind == "use" then S.haptic_use_pulses = S.haptic_use_pulses + 1 end
    return true
end

function V234.pulse_current_held_action(sustained)
    if S.vr_pointer_active or not valid(S.held_component) then return false end
    local ok = false
    if S.held_category == "ranged" then
        ok = V234.pulse_haptic(Handed.Right, sustained and 0.075 or 0.045,
            1000.0, sustained and 0.72 or 1.00, "ranged")
    elseif S.held_category == "melee" then
        ok = V234.pulse_haptic(Handed.Right, 0.075,
            180.0, sustained and 0.62 or 0.80, "melee")
    else
        ok = V234.pulse_haptic(Handed.Right, sustained and 0.065 or 0.030,
            500.0, sustained and 0.45 or 0.50, "tool")
    end
    if ok and sustained == true then
        S.haptic_sustained_pulses = S.haptic_sustained_pulses + 1
    end
    return ok
end

local function set_right_hand_item_visibility(has_item)
    local should_hide = V234.should_hide_right_hand(has_item)
    local right = visual_hand_component(Handed.Right)
    if valid(right) then
        if should_hide then
            -- Hide ONLY the hand mesh. The held proxy is a sibling under the
            -- same tracked RIGHT component through the hidden aim reference and
            -- must remain visible when the optional hand-visual toggle is off.
            V234.ensure_local_hidden_state(right)
        else
            force_local_render_state(right, "RIGHT hand", true)
        end
    end
    if S.right_hand_hidden ~= should_hide then
        S.right_hand_hidden = should_hide
        log("RIGHT hand visual=" .. (should_hide and "HIDDEN for current held category" or "VISIBLE")
            .. " | visibility_mode=" .. tostring(S.settings.right_hand_visibility_mode)
            .. " | held_category=" .. tostring(S.held_category or "none"))
    end
end

function V234.refresh_right_hand_item_visibility()
    set_right_hand_item_visibility(S.held_component ~= nil)
end

local function restore_held_source_state()
    if not valid(S.held_component) or S.held_source_state == nil then return end
    local state = S.held_source_state
    pcall(function() S.held_component:SetVisibility(state.visible, false) end)
    pcall(function() S.held_component:SetHiddenInGame(state.hidden, false) end)
    pcall(function() S.held_component:SetRenderInMainPass(state.render_main) end)
    pcall(function() S.held_component:SetCastShadow(state.cast_shadow) end)
end

function V234.destroy_held_visual()
    if valid(S.held_visual) and V234.jb_attachments then
        local parent=safe_property(S.held_visual,"AttachParent")
        if valid(parent) then pcall(V234.jb_attachments.detachAttachmentsFromMesh,parent) end
    end
    S.held_material_cache=nil
    if valid(S.held_visual) then
        pcall(function() uevrUtils.detachAndDestroyComponent(S.held_visual, true, true) end)
    end
    S.held_visual = nil
end

local function release_held_item(reason)
    if V234.fire_origin then V234.fire_origin:reset() end;if V234.true_aim then V234.true_aim:restore() end
    if V234.v219_wrist_set then pcall(V234.v219_wrist_set,nil) end
    local fx=_G.AbioticFactorVR_V38;if fx and fx.clearBarrelFxAnchor then pcall(fx.clearBarrelFxAnchor) end
    -- V261: told before the visible item is removed (the laser beam part is taken off it first)
    if fx and fx.afvr_before_held_release then pcall(fx.afvr_before_held_release) end
    pcall(function() V234.invalidate_auto_weapon_grip("held_release:"..tostring(reason)) end)
    if S.held_component ~= nil then
        log("HELD: released visual ownership | reason=" .. tostring(reason)
            .. " | previous=" .. tostring(S.held_asset))
    end
    restore_held_source_state()
    V234.destroy_held_visual()
    S.held_component = nil
    S.held_world_scale = nil
    S.held_asset = nil
    S.held_category = nil
    S.held_family = nil
    S.held_profile_key = nil
    S.held_weapon_type_tag = "none"
    S.held_proxy_kind = nil
    S.held_scale = nil
    S.held_expected_scale = nil
    S.held_detach_grace_ticks = 0
    S.held_contextual_descendant = false
    S.held_source_seen_in_pawn_scan = false
    V234.right_wrist_guard = nil
    S.held_source_transform = nil
    S.held_source_state = nil
    S.held_parent_logged = nil
    S.held_orientation_mode = "none"
    S.held_root_bone = nil
    S.held_root_transform = nil
    S.held_root_lock_logged = false
    S.held_native_motion_active = false
    S.held_native_source_to_hand_cm = nil
    S.held_native_last_source_location = nil
    S.held_native_last_hand_location = nil
    S.held_native_last_source_rotation = nil
    S.held_native_last_hand_rotation = nil
    S.held_native_last_applied_location = nil
    S.held_native_motion_logged = false
    S.held_native_tracking_confidence = 0
    S.aim_laser_muzzle_socket = nil
    S.aim_laser_socket_asset = nil
    S.aim_laser_origin_mode = "none"
    S.aim_laser_target_mode = "none"
    S.aim_alignment_degrees = nil
    V234.authored_finger_retry_remaining=0
    V234.authored_finger_retry_asset=nil
    V234.native_hand_anim_burst_remaining=0
    pcall(function() V234.apply_core_owned_current_grip(nil,"none","held_release") end)
    local shared=_G.AbioticFactorVR_V38
    if shared and shared.onHeldChanged then pcall(shared.onHeldChanged,nil,"none") end
    set_right_hand_item_visibility(false)
end

local function snapshot_held_source(component)
    local visible = true
    local hidden = false
    local render_main = true
    local cast_shadow = true
    pcall(function() visible = component:IsVisible() end)
    pcall(function() hidden = component.bHiddenInGame == true end)
    pcall(function() render_main = component.bRenderInMainPass ~= false end)
    pcall(function() cast_shadow = component.CastShadow ~= false end)
    return {
        visible = visible,
        hidden = hidden,
        render_main = render_main,
        cast_shadow = cast_shadow
    }
end

local function suppress_original_held_visual(component)
    if not valid(component) then return end
    -- Keep the gameplay source alive but give it no visual ownership. Never
    -- propagate visibility to children: muzzle flashes, projectiles, arrows,
    -- bolts, game lasers and other effect children remain game-owned/visible.
    -- V38.1: do not resend identical render writes every render-guard pass.
    local visible, hidden, render_main, cast_shadow = nil, nil, nil, nil
    pcall(function() visible = component:IsVisible() end)
    pcall(function() hidden = component.bHiddenInGame == true end)
    pcall(function() render_main = component.bRenderInMainPass ~= false end)
    pcall(function() cast_shadow = component.CastShadow ~= false end)
    if visible ~= false then pcall(function() component:SetVisibility(false, false) end) end
    if hidden ~= true then pcall(function() component:SetHiddenInGame(true, false) end) end
    if render_main ~= false then pcall(function() component:SetRenderInMainPass(false) end) end
    if cast_shadow ~= false then pcall(function() component:SetCastShadow(false) end) end
end

local function projectile_effect_child(child)
    if not valid(child) then return false end
    local class_name = ""
    pcall(function() class_name = string.lower(safe_full_name(child:get_class())) end)
    local object_name = string.lower(safe_name(child))
    if string.find(class_name, "niagara", 1, true) ~= nil
        or string.find(class_name, "particlesystem", 1, true) ~= nil
        or string.find(class_name, "trail", 1, true) ~= nil then
        return true
    end
    local tokens = {
        "muzzle", "projectile", "tracer", "beam", "laser", "bullet",
        "arrow", "bolt", "magazine", "ammo", "shell", "particle", "trail"
    }
    for _, token in ipairs(tokens) do
        if string.find(object_name, token, 1, true) ~= nil then return true end
    end
    return false
end

local function preserve_gameplay_weapon_effects(component)
    if not valid(component) then return end
    local queue = { component }
    local index = 1
    local visited = 0
    while index <= #queue and visited < 64 do
        local parent = queue[index]
        index = index + 1
        visited = visited + 1
        local children = safe_property(parent, "AttachChildren")
        if children ~= nil then
            for _, child in ipairs(children) do
                if valid(child) then
                    table.insert(queue, child)
                    if projectile_effect_child(child) then
                        pcall(function() child:SetVisibility(true, false) end)
                        pcall(function() child:SetHiddenInGame(false, false) end)
                        pcall(function() child:SetRenderInMainPass(true) end)
                        local key = safe_address(child)
                        if key ~= nil and not S.projectile_effect_logged[key] then
                            S.projectile_effect_logged[key] = true
                            S.projectile_effect_repairs = S.projectile_effect_repairs + 1
                            log("PROJECTILE-VISUAL: preserved Abiotic gameplay effect/ammo child | component="
                                .. tostring(safe_full_name(child)))
                        end
                    end
                end
            end
        end
    end
end

V234.single_held_owner=require("libs/abiotic_held_single_owner").new({valid=valid,key=safe_address,property=safe_property,
    asset=mesh_asset_name,capture=snapshot_held_source,suppress=suppress_original_held_visual,
    restore=function(c,state)
        c:SetVisibility(state.visible,false);c:SetHiddenInGame(state.hidden,false)
        c:SetRenderInMainPass(state.render_main);c:SetCastShadow(state.cast_shadow)
    end,log=log})

local function create_held_visual_proxy(component)
    local started=os.clock()
    local asset, kind = V234.mesh_asset(component)
    if asset == nil then return nil, nil end
    local proxy = nil
    if kind == "static" then
        local ok, value = pcall(function()
            return uevrUtils.createStaticMeshComponent(asset, {
                visible = true,
                collisionEnabled = false,
                tag = "AbioticVR_HeldVisualProxy"
            })
        end)
        if ok then proxy = value end
        if valid(proxy) then
            pcall(function() uevrUtils.copyMaterials(component, proxy, false) end)
        end
    else
        local ok, value = pcall(function()
            return uevrUtils.createPoseableMeshFromSkeletalMesh(component, {
                useDefaultPose = false,
                showDebug = false,
                tag = "AbioticVR_HeldVisualProxy"
            })
        end)
        if ok then proxy = value end
    end
    if valid(proxy) then
        local geometry_done=os.clock()
        V234.audit_alignment_materials(proxy,"HELD "..tostring(asset))
        V234.apply_weapon_material_baseline(proxy)
        force_held_item_visible(proxy)
        log(string.format("HELD BUILD TIMING: geometry_ms=%.2f | material_ms=%.2f | total_cpu_ms=%.2f",
            (geometry_done-started)*1000,(os.clock()-geometry_done)*1000,(os.clock()-started)*1000))
        return proxy, kind
    end
    return nil, kind
end

function V234.component_weapon_identity(component, asset_name)
    local parts = { tostring(asset_name or "") }
    if valid(component) then
        parts[#parts + 1] = safe_name(component)
        local owner = safe_property(component, "Owner")
        if not valid(owner) then pcall(function() owner = component:GetOwner() end) end
        if valid(owner) then
            parts[#parts + 1] = safe_name(owner)
            parts[#parts + 1] = safe_full_name(owner)
        end
        local parent = safe_property(component, "AttachParent")
        local depth = 0
        while valid(parent) and depth < 5 do
            parts[#parts + 1] = safe_name(parent)
            local po = safe_property(parent, "Owner")
            if valid(po) then parts[#parts + 1] = safe_name(po) end
            parent = safe_property(parent, "AttachParent")
            depth = depth + 1
        end
    end
    return table.concat(parts, " ")
end

function V234.held_item_is_left_hand_shield(asset_name, category)
    local lower = string.lower(tostring(asset_name or ""))
    if string.find(lower, "shield", 1, true) ~= nil then return true end
    local tag = V234.weapon_type_tag_from_asset(asset_name, category, weapon_family_from_asset(asset_name, category))
    return tag == "shield"
end

function V234.held_item_is_living_ranged(asset_name, category)
    if tostring(category or "") ~= "ranged" then return false end
    local lower = string.lower(tostring(asset_name or ""))
    return string.find(lower, "skink", 1, true) ~= nil
        or string.find(lower, "livingweapon", 1, true) ~= nil
        or string.find(lower, "living_weapon", 1, true) ~= nil
        or string.find(lower, "creaturegun", 1, true) ~= nil
        or string.find(lower, "creature_gun", 1, true) ~= nil
end

function V234.sync_living_ranged_pose()
    if S.living_ranged_active~=true or not valid(S.held_component) or not valid(S.held_visual) then return false end
    if tostring(S.held_proxy_kind or "")~="skeletal" then return false end
    if S.living_pose_lib==nil then
        local ok,lib=pcall(require,"libs/animation")
        S.living_pose_lib=(ok and type(lib)=="table") and lib or false
    end
    local lib=S.living_pose_lib
    if lib==false or type(lib)~="table" or type(lib.copyDescendantTransforms)~="function" then return false end
    if S.living_pose_root==nil then
        local root=nil
        pcall(function()
            local f=S.held_component:GetBoneName(0)
            if f~=nil then root=f:to_string() end
        end)
        if root==nil or root=="" or root=="None" then return false end
        S.living_pose_root=root
        log("LIVING RANGED: cached active skeletal animation root | root="..tostring(root).." | asset="..tostring(S.held_asset))
    end
    local ok,res=pcall(lib.copyDescendantTransforms,S.held_component,S.held_visual,S.living_pose_root,true)
    if ok and res~=false then
        S.living_pose_updates=(tonumber(S.living_pose_updates) or 0)+1
        return true
    end
    return false
end

-- V38.29.11: persistence is semantic, not dependent on one authored attachment
-- shape. Abiotic can present the SAME Katana/Hatchet/item as direct r_gun on one
-- equip and as a nested FPArms child on another. Treating only descendants as
-- persistent made functionality randomly survive or break after switching.
function V234.held_source_should_persist(identity, asset_name, category, family)
    local raw=tostring(identity or asset_name or "")
    local f=tostring(family or weapon_family_from_asset(raw,category) or "")
    local tag=V234.weapon_type_tag_from_asset(raw,category,f)
    local c=tostring(category or "")
    -- V38.29.12: once a visible gameplay object has been accepted as the active
    -- held source, the LOCAL VR proxy is no longer allowed to die just because
    -- Abiotic removes/reparents that source mesh after the equip animation. The
    -- latest runtime log proves ordinary items leave FPArms several seconds after
    -- equip while they are still the selected item. A newly detected source still
    -- replaces the old proxy immediately, and a destroyed source still releases.
    if c=="held_item" or c=="tool" or c=="melee" or c=="ranged" then return true end
    if V234.is_generic_held_item_asset(asset_name or raw) then return true end
    return f=="laser_katana_manual" or f=="hatchet_axe_manual"
        or tag=="tech_blade" or tag=="hatchet_axe" or tag=="shield"
        or tag=="living_ranged"
end

function V234.attach_held_proxy_to_wrist(proxy,parent)
    if not valid(proxy) or not valid(parent) then return false end
    if V234.jb_attachments==nil then
        local ok,lib=pcall(require,"libs/attachments")
        if not ok then log("WEAPON ATTACHMENT: jbusfield library unavailable | "..tostring(lib));return false end
        V234.jb_attachments=lib
    end
    local ok,result=pcall(V234.jb_attachments.attachToMesh,proxy,parent,"None",nil,{
        detachFromOriginOnGrip=true,maintainWorldPositionOnDetachFromOrigin=false,
        detachFromParentOnRelease=true,maintainWorldPositionOnDetachFromParent=false,
        reattachToOriginOnRelease=false,useCurrentAttachedSocketName=false,
        allowChildVisibilityHandling=false,allowChildHiddenInGameHandling=false,
        allowRenderInMainPassHandling=false,initializeAttachment=false})
    return ok and result==true and safe_address(safe_property(proxy,"AttachParent"))==safe_address(parent)
end

local function mount_held_item_to_right_controller(component, asset_name, category, identity_hint, contextual_descendant)
    local identity = tostring(identity_hint or V234.component_weapon_identity(component, asset_name) or asset_name or "")
    if not valid(component) then return false end
    local new_item = safe_address(S.held_component) ~= safe_address(component)
    -- V38.22 FIX: release the previous item BEFORE resolving/creating any parent
    -- anchors. V38.21 created the two-hand pivot first and release_held_item()
    -- immediately destroyed it, leaving the brand-new proxy attached to a stale
    -- parent until a vehicle/lifecycle rebuild happened.
    if new_item then release_held_item("switching held source") end

    -- V260: light upkeep. This function is called again a few times a second for the
    -- SAME item and re-did everything each time (about 2.2 ms: controllers, anchors,
    -- scale, the game gun hidden again, its effect children walked, the fit applied).
    -- Now it first checks the three things the game can undo - our copy is alive, it
    -- still hangs on the parent it was put on, the game's own item is still hidden -
    -- and returns if all hold. Every V234.V260_HELD_FULL_EVERY-th call still does the
    -- full work. A new item, a new parent or a re-shown game item is the full work at once.
    -- (Fit sliders apply themselves; they do not wait for this.)
    -- Off: _G.AbioticFactorVR_V38.afvr_held_light=false
    if not new_item and _G.AbioticFactorVR_V38.afvr_held_light~=false then
        local k=V234.v260_held
        if k~=nil and k.n<V234.V260_HELD_FULL_EVERY and k.component==safe_address(component)
            and k.category==category and k.asset==asset_name and valid(S.held_visual) then
            local parent=safe_property(S.held_visual,"AttachParent")
            local hidden=nil
            pcall(function() hidden=component.bHiddenInGame==true end)
            if valid(parent) and safe_address(parent)==k.parent and hidden==true then
                k.n=k.n+1
                if contextual_descendant==true then S.held_contextual_descendant=true end
                if (tonumber(S.held_detach_grace_ticks) or 0)>0 then
                    S.held_detach_grace_recovers=(tonumber(S.held_detach_grace_recovers) or 0)+1
                end
                S.held_detach_grace_ticks=0
                V234.v260_held_light=(V234.v260_held_light or 0)+1
                return true
            end
        end
    end
    V234.v260_held=nil

    local right_controller = controllers.getController(Handed.Right, true)
    if not valid(right_controller) then
        pcall(function() controllers.createController(Handed.Right) end)
        right_controller = controllers.getController(Handed.Right, true)
    end
    if not valid(right_controller) then
        log("HELD: cannot mount item because RIGHT MotionController is unavailable")
        return false
    end
    local right_hand = visual_hand_component(Handed.Right)
    local aim_reference = valid(right_hand) and ensure_aim_reference_anchor() or nil

    -- Normal weapons keep the proven 224607 RIGHT aim reference. Shields are a
    -- local visual exception: their gameplay source stays on FPArms/r_gun, but
    -- the VR proxy is owned by the LEFT tracked hand/controller.
    local shield_mount = V234.held_item_is_left_hand_shield(identity, category)
    local visual_parent = valid(aim_reference) and aim_reference
        or (valid(right_hand) and right_hand or right_controller)
    local visual_socket = valid(aim_reference) and "None"
        or (valid(right_hand) and "r_gun" or "None")
    if shield_mount then
        local left_controller=controllers.getController(Handed.Left,true)
        if not valid(left_controller) then
            pcall(function() controllers.createController(Handed.Left) end)
            left_controller=controllers.getController(Handed.Left,true)
        end
        local left_hand=visual_hand_component(Handed.Left)
        local shield_anchor=valid(left_hand) and V234.ensure_left_shield_anchor() or nil
        if valid(shield_anchor) or valid(left_hand) or valid(left_controller) then
            visual_parent=valid(shield_anchor) and shield_anchor or (valid(left_hand) and left_hand or left_controller)
            visual_socket="None"
            S.held_owner_hand="LEFT"
        else
            S.held_owner_hand="RIGHT_FALLBACK"
        end
    else
        S.held_owner_hand = "RIGHT"
    end

    if new_item then
        -- Capture effective world scale before hiding/reparenting any visual.
        -- The old parent/socket can contribute a 100x scale that RelativeScale
        -- alone omits. Convert into the actual new parent frame below.
        S.held_world_scale=V234.world_scale(component)
        local relative=V234.scale_for_parent(S.held_world_scale,visual_parent)
        if not relative then
            log("HELD: source/parent world scale unavailable; retaining native visual | asset="..tostring(asset_name))
            return false
        end
        S.held_scale=relative
        S.held_source_state = snapshot_held_source(component)
        S.held_source_transform = copy_relative_transform(component)
        S.held_component = component
        S.held_asset = asset_name
        S.held_category = category
        S.held_contextual_descendant = contextual_descendant == true
        S.held_family = weapon_family_from_asset(identity, category)
        S.living_ranged_active = V234.held_item_is_living_ranged(identity, category)
        S.living_pose_root = nil
        S.living_pose_elapsed = 0.0
        local exact_profile = ensure_exact_weapon_profile(asset_name, category, S.held_family)
        sync_exact_weapon_profile_ui(exact_profile)
        local proxy, proxy_kind = create_held_visual_proxy(component)
        if not valid(proxy) then
            log("HELD: failed to create local visual proxy | asset=" .. tostring(asset_name))
            S.held_component = nil
            S.held_asset = nil
            S.held_category = nil
            S.held_family = nil
            S.held_profile_key = nil
            S.held_weapon_type_tag = "none"
            S.held_proxy_kind = nil
            S.held_scale = nil
            S.held_source_transform = nil
            S.held_source_state = nil
            return false
        end
        S.held_visual = proxy
        S.held_proxy_kind = proxy_kind
        S.held_parent_logged = nil
        log("HELD: created local " .. tostring(proxy_kind)
            .. " visual proxy | game_source_scale="
            .. string.format("%.6f,%.6f,%.6f", S.held_scale.X, S.held_scale.Y, S.held_scale.Z)
            .. " | source_world_scale="..string.format("%.6f,%.6f,%.6f",S.held_world_scale.X,S.held_world_scale.Y,S.held_world_scale.Z)
            .. " | gameplay source stays on FPArms/r_gun")
    end

    if not new_item and contextual_descendant==true then S.held_contextual_descendant=true end

    if not valid(S.held_visual) and not new_item then
        local repaired, repaired_kind=create_held_visual_proxy(component)
        if valid(repaired) then
            S.held_visual=repaired;S.held_proxy_kind=repaired_kind;S.held_parent_logged=nil
            S.held_proxy_recreates=(tonumber(S.held_proxy_recreates) or 0)+1
            log("HELD: recreated missing/invalid local proxy without requiring weapon switch | asset="..tostring(asset_name))
        end
    end
    if not valid(S.held_visual) then return false end
    -- The game-owned source keeps its native attachment. Only our local proxy is mounted
    -- to the editable tracked wrist. Saved per-item fits remain local.
    local already_parented = safe_address(safe_property(S.held_visual, "AttachParent"))
        == safe_address(visual_parent)
    if not already_parented then
        local ok, attached = pcall(function()
            return V234.attach_held_proxy_to_wrist(S.held_visual,visual_parent)
        end)
        if not ok or attached == false then
            log("HELD: failed to parent local visual proxy to selected VR hand reference/controller | asset="
                .. tostring(asset_name))
            return false
        end
    end

    local relative_scale=V234.scale_for_parent(S.held_world_scale,visual_parent)
    if not relative_scale then return false end
    S.held_scale=relative_scale

    -- Do not hide an explicit living-ranged skeletal source until a valid local
    -- proxy exists. The proxy is already validated above; normal gameplay source
    -- ownership remains untouched.
    suppress_original_held_visual(component)
    preserve_gameplay_weapon_effects(component)
    if (tonumber(S.held_detach_grace_ticks) or 0)>0 then
        S.held_detach_grace_recovers=(tonumber(S.held_detach_grace_recovers) or 0)+1
    end
    S.held_detach_grace_ticks=0
    if S.held_category ~= category then S.held_category = category end
    if S.held_family == nil then S.held_family = weapon_family_from_asset(identity, category) end
    apply_held_item_transform()
    if V234.native_fire_origin_enabled and category=="ranged" then V234.fire_origin:update() end
    if shield_mount then
        set_right_hand_item_visibility(false)
    else
        set_right_hand_item_visibility(true)
    end
    if new_item then
        if category=="melee" and type(V234.capture_melee_animation_baseline)=="function" then
            pcall(V234.capture_melee_animation_baseline)
        end
        if not shield_mount then
            pcall(function() V234.apply_core_owned_current_grip(asset_name, category, "actual_held_source_switch") end)
            pcall(function() V234.capture_right_wrist_rotation_guard("held_source_switch") end)
        end
        -- V38.24 keeps r_hand/root controller-owned. Only finger-local animation
        -- is retried while the equip animation settles. Two-hand acquisition no
        -- longer depends on a pixel-perfect authored l_hand target.
        V234.authored_finger_retry_elapsed=0
        V234.authored_finger_retry_asset=tostring(asset_name)
        V234.authored_right_grip_recapture_delay_frames=0
    end

    local signature = safe_address(S.held_visual) .. "|" .. tostring(category)
    if S.held_parent_logged ~= signature then
        S.held_parent_logged = signature
        local parent_label
        if shield_mount then
            parent_label = valid(S.shield_anchor) and "local LEFT editable wrist reference" or "local LEFT hand/controller fallback"
        else
            parent_label = valid(aim_reference) and "jbusfield editable RIGHT wrist attachment"
                or (valid(right_hand) and "local RIGHT hand r_gun fallback" or "RIGHT MotionController fallback")
        end
        log("HELD: local proxy -> " .. parent_label
            .. " | full_6dof=true | raw_attachment=false | library=uevrlib.attachToMesh | source_reparented=false"
            .. " | category=" .. tostring(category)
            .. " | family=" .. tostring(S.held_family)
            .. " | orientation=" .. tostring(S.held_orientation_mode)
            .. " | root_baseline=" .. tostring(S.held_root_transform ~= nil)
            .. " | authored_transform=false | visible_hand_pose_independent=true"
            .. " | owner_hand=" .. tostring(S.held_owner_hand or "RIGHT")
            .. " | living_ranged=" .. tostring(S.living_ranged_active == true)
            .. " | asset=" .. tostring(asset_name))
    end
    V234.v260_held={component=safe_address(component),category=category,asset=asset_name,parent=safe_address(visual_parent),n=0}
    V234.v260_held_full=(V234.v260_held_full or 0)+1
    return true
end

function V234.held_source_under_fp_arms(component)
    if not valid(component) or not valid(S.fp_arms) then return false,false end
    local source_parent=safe_property(component,"AttachParent")
    local direct=safe_address(source_parent)==safe_address(S.fp_arms)
        and safe_name_value(safe_property(component,"AttachSocketName"))=="r_gun"
    if direct then return true,true end
    local ancestor=source_parent
    local depth=0
    while valid(ancestor) and depth<8 do
        if safe_address(ancestor)==safe_address(S.fp_arms) then return true,false end
        ancestor=safe_property(ancestor,"AttachParent")
        depth=depth+1
    end
    return false,false
end

local function update_existing_held_item()
    if S.held_component==nil then
        set_right_hand_item_visibility(false)
        return
    end
    if not valid(S.held_component) then
        release_held_item("component destroyed")
        return
    end
    if mesh_asset_name(S.held_component)==nil then
        release_held_item("gameplay source mesh cleared on unequip")
        return
    end
    local under_fp,direct_rgun=V234.held_source_under_fp_arms(S.held_component)
    if under_fp then
        local live_asset=S.held_asset or mesh_asset_name(S.held_component)
        local live_identity=V234.component_weapon_identity(S.held_component,live_asset)
        local live_category=S.held_category or classify_held_item(live_identity)
        local live_family=S.held_family or weapon_family_from_asset(live_identity,live_category)
        local persistent=S.held_contextual_descendant==true
            or V234.held_source_should_persist(live_identity,live_asset,live_category,live_family)
        mount_held_item_to_right_controller(
            S.held_component,live_asset,live_category,live_identity,persistent)
        return
    end

    -- Detached gameplay sources can remain alive after dropping. Keeping a
    -- valid UObject indefinitely retains a phantom weapon. A short finite grace
    -- covers equip/menu reparenting; a new active source still wins immediately.
    S.held_detach_grace_ticks=(tonumber(S.held_detach_grace_ticks) or 0)+1
    local max_ticks=3
    if S.held_detach_grace_ticks==1 then
        S.held_detach_grace_starts=(tonumber(S.held_detach_grace_starts) or 0)+1
        log("HELD: source temporarily left active pawn/FPArms path; holding local proxy through equip-transition grace | contextual="
            ..tostring(S.held_contextual_descendant==true).." | asset="..tostring(S.held_asset))
    end
    if S.held_detach_grace_ticks<=max_ticks then
        if not valid(S.held_visual) then
            local live_asset=S.held_asset or mesh_asset_name(S.held_component)
            local live_identity=V234.component_weapon_identity(S.held_component,live_asset)
            mount_held_item_to_right_controller(S.held_component,live_asset,
                S.held_category or classify_held_item(live_identity),live_identity,
                S.held_contextual_descendant==true)
        else
            apply_held_item_transform();force_held_item_visible(S.held_visual)
            if S.held_owner_hand=="LEFT" then set_right_hand_item_visibility(false)
            else set_right_hand_item_visibility(true) end
        end
        return
    end
    S.held_detach_grace_expires=(tonumber(S.held_detach_grace_expires) or 0)+1
    release_held_item("source left active pawn/FPArms path beyond bounded grace")
end

destroy_aim_laser = function()
    if valid(S.aim_laser) then
        pcall(function() uevrUtils.detachAndDestroyComponent(S.aim_laser, true, true) end)
    end
    S.aim_laser = nil
    S.aim_laser_material = nil
    S.aim_laser_logged = false
    S.aim_laser_muzzle_socket = nil
    S.aim_laser_socket_asset = nil
    S.aim_laser_origin_mode = "none"
    S.aim_laser_target_mode = "none"
    S.aim_alignment_degrees = nil
end

local MUZZLE_SOCKET_CANDIDATES = {
    "MuzzleSocket", "Muzzle", "muzzle_socket", "Muzzle_Socket",
    "Barrel_Socket", "barrel_socket", "BarrelSocket", "Barrel",
    "ProjectileSocket", "Projectile", "FireSocket", "WeaponTip", "Tip",
    "ArrowSocket", "BoltSocket", "QuillSocket", "Arrow", "Bolt", "Quill"
}

function V234.component_has_socket(component, socket_name)
    if not valid(component) or socket_name == nil or component.DoesSocketExist == nil then return false end
    local ok, exists = pcall(function()
        return component:DoesSocketExist(uevrUtils.fname_from_string(socket_name))
    end)
    return ok and exists == true
end

local function socket_score(socket_name)
    local lower = string.lower(tostring(socket_name or ""))
    if lower == "muzzlesocket" or lower == "muzzle_socket" then return 100 end
    if string.find(lower, "muzzle", 1, true) ~= nil then return 90 end
    if string.find(lower, "barrel", 1, true) ~= nil then return 80 end
    if string.find(lower, "projectile", 1, true) ~= nil then return 70 end
    if string.find(lower, "fire", 1, true) ~= nil then return 60 end
    if string.find(lower, "tip", 1, true) ~= nil then return 50 end
    return 0
end

local function resolve_muzzle_socket(component)
    if not valid(component) then return nil end
    for _, socket_name in ipairs(MUZZLE_SOCKET_CANDIDATES) do
        if V234.component_has_socket(component, socket_name) then return socket_name end
    end

    local best_name = nil
    local best_score = 0
    pcall(function()
        uevrUtils.getSocketNames(component, function(names)
            for _, value in ipairs(names or {}) do
                local name = safe_name_value(value)
                local score = socket_score(name)
                if score > best_score then
                    best_score = score
                    best_name = name
                end
            end
        end)
    end)
    return best_name
end

local function component_socket_location(component, socket_name)
    if not valid(component) or socket_name == nil or component.GetSocketLocation == nil then return nil end
    local ok, value = pcall(function()
        return component:GetSocketLocation(uevrUtils.fname_from_string(socket_name))
    end)
    if ok then return value end
    return nil
end

local function ensure_muzzle_socket(component)
    if S.aim_laser_socket_asset ~= S.held_asset then
        S.aim_laser_socket_asset = S.held_asset
        S.aim_laser_muzzle_socket = resolve_muzzle_socket(component)
        log("AIM-DOT: weapon muzzle resolution | socket="
            .. tostring(S.aim_laser_muzzle_socket or "bounds_tip")
            .. " | asset=" .. tostring(S.held_asset))
    end
    return S.aim_laser_muzzle_socket
end

local function direction_from_rotation(rotation)
    if rotation == nil then return nil end
    local direction = nil
    pcall(function() direction = kismet_math_library:GetForwardVector(rotation) end)
    return direction
end




local function visual_barrel_tip(component, direction)
    if not valid(component) then return nil, "none" end
    ensure_muzzle_socket(component)

    local socket_location = component_socket_location(component, S.aim_laser_muzzle_socket)
    if socket_location ~= nil then return socket_location, "weapon_muzzle_socket" end

    -- Asset bounds are reflected via GetBounds; SceneComponent.Bounds may be
    -- unavailable to Lua. Cache mesh-local geometry once, transform at use time.
    V234.barrel_bounds_cache=V234.barrel_bounds_cache or {}
    local asset=safe_property(component,"SkeletalMesh") or safe_property(component,"StaticMesh")
    local key=valid(asset) and safe_full_name(asset) or nil
    if key and V234.barrel_bounds_cache[key]==nil then
        V234.barrel_bounds_cache[key]=false
        local ok,b=pcall(function() return asset:GetBounds() end)
        if ok and b then
            local o,e=b.Origin,b.BoxExtent
            if o and e then V234.barrel_bounds_cache[key]={origin={X=o.X,Y=o.Y,Z=o.Z},extent={X=e.X,Y=e.Y,Z=e.Z}} end
        end
    end
    local local_bounds=key and V234.barrel_bounds_cache[key]
    if local_bounds then
        local scale=component:K2_GetComponentScale()
        local rotation=component:K2_GetComponentRotation()
        local root=component:K2_GetComponentLocation()
        local o,e=local_bounds.origin,local_bounds.extent
        -- Forward-most point in local +X; approximate fallback, not an authored muzzle.
        local v=uevrUtils.rotateVector({X=(o.X+e.X*.98)*scale.X,Y=o.Y*scale.Y,Z=o.Z*scale.Z},rotation)
        return uevrUtils.vector(root.X+v.X,root.Y+v.Y,root.Z+v.Z),"mesh_bounds_tip"
    end
    -- Static meshes and a few unusual guns expose no muzzle socket. Their
    -- world bounds still let us choose the furthest point along the actual
    -- RIGHT-controller aim direction, which is a much better barrel-tip
    -- fallback than emitting from the hand pivot.
    local bounds = safe_property(component, "Bounds")
    local origin = bounds and safe_property(bounds, "Origin") or nil
    local extent = bounds and safe_property(bounds, "BoxExtent") or nil
    if origin ~= nil and extent ~= nil and direction ~= nil then
        local projected = math.abs(direction.X or 0.0) * (extent.X or 0.0)
            + math.abs(direction.Y or 0.0) * (extent.Y or 0.0)
            + math.abs(direction.Z or 0.0) * (extent.Z or 0.0)
        return uevrUtils.vector(
            origin.X + direction.X * projected * 0.98,
            origin.Y + direction.Y * projected * 0.98,
            origin.Z + direction.Z * projected * 0.98
        ), "weapon_bounds_tip"
    end
    local location = nil
    pcall(function() location = component:K2_GetComponentLocation() end)
    return location, "weapon_component_origin"
end

_G.AbioticFactorVR_V38.setBarrelAnchorPose=function(c,l,r)
    V234.origin_setters:world(c,l,r)
end
_G.AbioticFactorVR_V38.getHeldBarrelPose=function()
    if not _G.AbioticFactorVR_V38.isHeldWorldCurrent() or S.held_category~="ranged" or not valid(S.held_visual) then return nil end
    local socket=ensure_muzzle_socket(S.held_visual)
    local rotation=nil
    if socket then pcall(function() rotation=S.held_visual:GetSocketRotation(uevrUtils.fname_from_string(socket)) end) end
    if not rotation then pcall(function() rotation=S.held_visual:K2_GetComponentRotation() end) end
    local direction=direction_from_rotation(rotation)
    local location,mode=visual_barrel_tip(S.held_visual,direction)
    -- Never silently claim the component/controller pivot is a barrel.
    if mode=="weapon_component_origin" then return nil end
    return location,rotation
end

function V234.create_single_aim_dot()
    local dot = nil
    pcall(function()
        dot = uevrUtils.createStaticMeshComponent(
            "StaticMesh /Engine/EngineMeshes/Sphere.Sphere",
            { visible = true, collisionEnabled = false, tag = "AbioticVR_RightSurfaceAimDot" }
        )
    end)
    if not valid(dot) then return nil end
    mark_component_local_only(dot)
    pcall(function() dot:SetCollisionEnabled(0, false) end)
    pcall(function() dot:SetGenerateOverlapEvents(false) end)
    pcall(function() dot:SetCastShadow(false) end)
    pcall(function() dot.BoundsScale = 100.0 end)
    pcall(function() dot:SetRenderCustomDepth(false) end)
    pcall(function() dot.bRenderCustomDepth = false end)
    pcall(function() dot.bRenderInDepthPass = true end)
    pcall(function() dot:SetTranslucentSortPriority(10000) end)
    pcall(function()
        local base = uevrUtils.find_required_object(
            "Material /Engine/EngineMaterials/EmissiveMeshMaterial.EmissiveMeshMaterial"
        )
        if not valid(base) then
            base = uevrUtils.getLoadedAsset(
                "Material /Engine/BasicShapes/BasicShapeMaterial.BasicShapeMaterial"
            )
        end
        if valid(base) then
            dot:SetMaterial(0, base)
            local dynamic = dot:CreateDynamicMaterialInstance(0, base, "AbioticVR_RightAimDotMaterial")
            if valid(dynamic) then
                local green = uevrUtils.color_from_rgba(0.02, 8.0, 0.06, 1.0)
                dynamic:SetVectorParameterValue("Color", green)
                dynamic:SetVectorParameterValue("BaseColor", green)
                dynamic:SetVectorParameterValue("EmissiveColor", green)
                dynamic:SetVectorParameterValue("TintColorAndOpacity", green)
                pcall(function() dynamic:SetScalarParameterValue("EmissiveStrength", 25.0) end)
                S.aim_laser_material = dynamic
            end
        end
    end)
    pcall(function()
        controllers.attachComponentToController(Handed.Right, dot, "", 1, false, true)
    end)
    return dot
end

local function right_surface_pointer_pose()
    -- UEVR's built-in HUD reticle is driven by the RIGHT MotionController aim
    -- basis. Use that same origin/direction so this larger overlay sits directly
    -- over the tiny game reticle instead of using a differently rotated hand
    -- or weapon-reference basis.
    local location = controllers.getControllerLocation(Handed.Right)
    local direction = controllers.getControllerDirection(Handed.Right)
    if location ~= nil and direction ~= nil then
        location = uevrUtils.vector(
            location.X + direction.X * 8.0,
            location.Y + direction.Y * 8.0,
            location.Z + direction.Z * 8.0
        )
    end
    S.aim_alignment_degrees = nil
    return location, direction, "right_controller_reticle_origin", "right_controller_reticle_forward"
end

local function update_aim_laser()
    local enabled = S.settings.aim_laser_enabled == true
    if not enabled or not hands.exists() then
        if valid(S.aim_laser) then pcall(function() S.aim_laser:SetVisibility(false, false) end) end
        return
    end

    local start_location, aim_direction, origin_mode, direction_mode = right_surface_pointer_pose()
    if start_location == nil or aim_direction == nil then return end

    local max_distance = 4000.0
    local target = nil
    local ignore_actors = {}
    if valid(S.local_pawn) then table.insert(ignore_actors, S.local_pawn) end
    pcall(function()
        if valid(S.held_visual) then
            local owner = S.held_visual:GetOwner()
            if valid(owner) then table.insert(ignore_actors, owner) end
        end
    end)
    pcall(function()
        target = uevrUtils.getTargetLocation(
            start_location,
            aim_direction,
            0,
            ignore_actors,
            false,
            10.0,
            max_distance
        )
    end)
    local target_mode = direction_mode .. "_surface_hit"
    if target == nil then
        target = uevrUtils.vector(
            start_location.X + aim_direction.X * max_distance,
            start_location.Y + aim_direction.Y * max_distance,
            start_location.Z + aim_direction.Z * max_distance
        )
        target_mode = direction_mode .. "_max_distance"
    end

    if not valid(S.aim_laser) then
        S.aim_laser = V234.create_single_aim_dot()
        if not valid(S.aim_laser) then
            if not S.aim_laser_logged then
                S.aim_laser_logged = true
                log("AIM-DOT: failed to create local surface dot")
            end
            return
        end
    end
    -- Pull the sphere slightly toward the muzzle to prevent wall z-fighting.
    local dot_location = uevrUtils.vector(
        target.X - aim_direction.X * 1.0,
        target.Y - aim_direction.Y * 1.0,
        target.Z - aim_direction.Z * 1.0
    )
    local dx = target.X - start_location.X
    local dy = target.Y - start_location.Y
    local dz = target.Z - start_location.Z
    local distance = math.sqrt(dx * dx + dy * dy + dz * dz)
    -- Maintain an easy-to-see angular size in VR: about 2.5 cm at two metres,
    -- growing on distant walls but capped so it never becomes distracting.
    local dot_scale = math.max(0.025, math.min(0.12, distance / 8000.0))
    pcall(function()
        S.aim_laser:K2_SetWorldLocation(dot_location, false, reusable_hit_result, false)
        S.aim_laser:SetWorldScale3D(uevrUtils.vector(dot_scale, dot_scale, dot_scale))
        S.aim_laser:SetVisibility(true, false)
        S.aim_laser:SetHiddenInGame(false, false)
        S.aim_laser:SetRenderInMainPass(true)
    end)
    mark_component_local_only(S.aim_laser)
    S.aim_laser_origin_mode = origin_mode
    S.aim_laser_target_mode = target_mode
    if not S.aim_laser_logged then
        S.aim_laser_logged = true
        log("RETICLE-OVERLAY: enabled ONE large emissive-green overlay on the built-in RIGHT-controller reticle ray; no beam"
            .. " | origin=" .. tostring(origin_mode)
            .. " | target=" .. tostring(target_mode)
            .. " | server_replication=false | collision=false")
    end
end

-- V23.8.4 deliberately retires the world-space sphere. The authoritative
-- reticle is already positioned by Abiotic/UEVR in screen space, so creating a
-- second world ray can never remain exactly coincident while the head moves.
-- The HUD pass below now enlarges and tints that native widget in place.
local function retire_legacy_world_aim_dots()
    if S.legacy_aim_dot_cleanup_done then return end
    if not hands.exists() then return end
    S.legacy_aim_dot_cleanup_done = true
    local components = {}
    pcall(function()
        components = uevrUtils.find_all_of("Class /Script/Engine.StaticMeshComponent", false) or {}
    end)
    local legacy_tag = uevrUtils.fname_from_string("AbioticVR_RightSurfaceAimDot")
    local removed = 0
    for _, component in pairs(components) do
        if valid(component) then
            local tagged = false
            pcall(function() tagged = component:ComponentHasTag(legacy_tag) == true end)
            if tagged then
                pcall(function() uevrUtils.detachAndDestroyComponent(component, true, true) end)
                removed = removed + 1
            end
        end
    end
    if removed > 0 then
        log("NATIVE RETICLE: removed " .. tostring(removed)
            .. " stale V23.8.2/V23.8.3 world aim-dot component(s)")
    end
end

update_aim_laser = function()
    retire_legacy_world_aim_dots()
    if valid(S.aim_laser) then destroy_aim_laser() end
    S.aim_laser_origin_mode = "native_hud_reticle"
    S.aim_laser_target_mode = "native_hud_reticle"
    -- Turning off the optional VR reticle must not restore the head crosshair.
end

-- Quest right A should normally arrive as XINPUT_GAMEPAD_A.  We do not remap
-- any other button.  This late safeguard only restores the A bit when UEVR's
-- physical RIGHT-A action is active but the game-facing XInput state lost it.
local RIGHT_A_ACTION_PATHS = {
    "/actions/default/in/AButtonRight",
    "/actions/default/in/abuttonright"
}

local function right_a_action_active()
    local vr = uevr.params and uevr.params.vr or nil
    if vr == nil then return false, false end
    local ready = true
    pcall(function() ready = vr.is_runtime_ready() end)
    if not ready then return false, false end
    local source = nil
    pcall(function() source = AFVR_HANDS.right_source() end)
    if source == nil then return false, false end
    local usable = false
    for _, path in ipairs(RIGHT_A_ACTION_PATHS) do
        local handle = S.a_action_handles[path]
        if handle == nil then
            pcall(function() handle = vr.get_action_handle(path) end)
            if handle ~= nil then S.a_action_handles[path] = handle end
        end
        if handle ~= nil then
            usable = true
            local ok, active = pcall(function() return vr.is_action_active(handle, source) end)
            if ok and active == true then return true, true end
        end
    end
    return false, usable
end

local function get_all_user_widgets()
    if WidgetBlueprintLibrary == nil then return {} end
    local widget_class = uevrUtils.get_class("Class /Script/UMG.UserWidget")
    local world = uevrUtils.get_world()
    if widget_class == nil or world == nil then return {} end
    local found = {}
    local ok = pcall(function()
        -- false includes nested UserWidgets, which is required because many
        -- games place the hotbar inside a larger HUD widget.
        WidgetBlueprintLibrary:GetAllWidgetsOfClass(world, found, widget_class, false)
    end)
    if not ok then return {} end
    return found
end

-- Abiotic/UEVR already owns the correct RIGHT-controller-to-screen projection.
-- V23.8.4+ therefore changes only the appearance of that native UMG reticle.
-- Its translation, parent, visibility and input path remain completely game
-- controlled, so head motion and controller tracking cannot diverge from the
-- original cursor as they did with the retired world-space sphere.
local NATIVE_RETICLE_MAX_WIDGETS = 8

local function native_reticle_scale_value()
    return math.max(1.0, math.min(6.0, tonumber(S.settings.native_reticle_scale) or 3.0))
end

local NATIVE_RETICLE_COLORS = {
    { label = "bright_green", rgba = { 0.02, 3.00, 0.06, 1.0 } },
    { label = "bright_red", rgba = { 3.00, 0.02, 0.02, 1.0 } },
    { label = "bright_blue", rgba = { 0.05, 0.20, 3.00, 1.0 } },
    { label = "bright_cyan", rgba = { 0.02, 3.00, 3.00, 1.0 } },
    { label = "bright_yellow", rgba = { 3.00, 3.00, 0.02, 1.0 } },
    { label = "bright_white", rgba = { 3.00, 3.00, 3.00, 1.0 } }
}

local function native_reticle_color_value()
    local selected = math.floor(tonumber(S.settings.native_reticle_color) or 1)
    return math.max(1, math.min(#NATIVE_RETICLE_COLORS, selected))
end

local function native_reticle_color_entry()
    return NATIVE_RETICLE_COLORS[native_reticle_color_value()]
end

function V234.native_reticle_brightness_value()
    return math.max(0.15, math.min(2.0,
        tonumber(S.settings.native_reticle_brightness) or 1.0))
end

local function native_reticle_widget_text(widget)
    return V234.widget_text(widget) or "" -- V184: read once per HUD pass
end

local function native_reticle_keyword_score(text)
    if text == nil or text == "" then return 0 end
    if string.find(text, "reticle", 1, true)
        or string.find(text, "reticule", 1, true)
        or string.find(text, "crosshair", 1, true)
        or string.find(text, "cross_hair", 1, true) then
        return 180
    end
    if string.find(text, "aimpoint", 1, true)
        or string.find(text, "aim_point", 1, true)
        or string.find(text, "aimdot", 1, true)
        or string.find(text, "aim_dot", 1, true) then
        return 160
    end
    if string.find(text, "mousecursor", 1, true)
        or string.find(text, "mouse_cursor", 1, true)
        or string.find(text, "gamecursor", 1, true)
        or string.find(text, "game_cursor", 1, true) then
        return 150
    end
    if string.find(text, "cursor", 1, true) then return 135 end
    if string.find(text, "pointer", 1, true) then return 105 end
    return 0
end

function V234.native_reticle_rejected(text)
    local rejects = {
        "abioticvr_wrist", "hotbar", "button", "keybind", "tooltip",
        "scrollbar", "inventoryslot", "inventory_slot", "recipeslot",
        "recipe_slot", "objective", "notification", "temperature",
        "bodydiagram", "ammo_counter"
    }
    for _, rejected in ipairs(rejects) do
        if string.find(text, rejected, 1, true) then return true end
    end
    return false
end

function V234.native_reticle_candidate_score(widget, root_text)
    if not valid(widget) then return -1 end
    local text = native_reticle_widget_text(widget)
    if V234.native_reticle_rejected(text) then return -1 end

    -- ColorAndOpacity plus SetColorAndOpacity identifies a tintable visual leaf
    -- (normally UImage). Requiring both prevents scaling a whole HUD/menu root.
    local color = safe_property(widget, "ColorAndOpacity")
    local set_color = safe_property(widget, "SetColorAndOpacity")
    local set_scale = safe_property(widget, "SetRenderScale")
    if color == nil or set_color == nil or set_scale == nil then return -1 end

    local own_keyword = native_reticle_keyword_score(text)
    local root_keyword = native_reticle_keyword_score(root_text)
    local image_like = string.find(text, "/script/umg.image", 1, true) ~= nil
        or string.find(text, " image", 1, true) ~= nil
        or string.find(text, "img_", 1, true) ~= nil
        or string.find(text, "image_", 1, true) ~= nil
    local score = own_keyword
    if own_keyword == 0 and root_keyword > 0 and image_like then
        -- W_Cursor/W_Reticle often gives its actual texture child a generic
        -- name such as Image_0. Select that leaf, not the enclosing UserWidget.
        score = 95
    end
    if image_like then score = score + 45 end
    if string.find(text, "userwidget", 1, true)
        or string.find(text, "widgetblueprintgeneratedclass", 1, true) then
        score = score - 35
    end
    return score
end

function V234.copy_linear_color(color)
    if color == nil then return nil end
    local r = tonumber(safe_property(color, "R"))
    local g = tonumber(safe_property(color, "G"))
    local b = tonumber(safe_property(color, "B"))
    local a = tonumber(safe_property(color, "A"))
    if r == nil or g == nil or b == nil or a == nil then return nil end
    return { R = r, G = g, B = b, A = a }
end

local function native_reticle_original_state(widget)
    local transform = safe_property(widget, "RenderTransform")
    local scale = transform and safe_property(transform, "Scale") or nil
    local translation = transform and safe_property(transform, "Translation") or nil
    local scale_x = tonumber(scale and safe_property(scale, "X")) or 1.0
    local scale_y = tonumber(scale and safe_property(scale, "Y")) or 1.0
    local translation_x = tonumber(translation and safe_property(translation, "X")) or 0.0
    local translation_y = tonumber(translation and safe_property(translation, "Y")) or 0.0
    local opacity = tonumber(safe_property(widget, "RenderOpacity")) or 1.0
    local color = V234.copy_linear_color(safe_property(widget, "ColorAndOpacity"))
    if color == nil then return nil end
    return {
        scale_x = scale_x,
        scale_y = scale_y,
        translation_x = translation_x,
        translation_y = translation_y,
        opacity = opacity,
        color = color
    }
end

local function set_native_reticle_appearance(entry)
    if entry == nil or not valid(entry.widget) then return false end
    local state = entry.original
    local scale_multiplier = native_reticle_scale_value()
    local selected_color = native_reticle_color_entry()
    local rgba = selected_color.rgba
    local brightness = V234.native_reticle_brightness_value()
    local tint = uevrUtils.color_from_rgba(
        rgba[1] * brightness,
        rgba[2] * brightness,
        rgba[3] * brightness,
        rgba[4]
    )
    local ok_scale = pcall(function()
        entry.widget:SetRenderScale(uevrUtils.vector_2(
            state.scale_x * scale_multiplier,
            state.scale_y * scale_multiplier
        ))
    end)
    local ok_color = pcall(function() entry.widget:SetColorAndOpacity(tint) end)
    pcall(function() entry.widget:SetRenderOpacity(entry.gameplay and 0.0 or 1.0) end)
    return ok_scale and ok_color
end

restore_native_reticle_enhancement = function()
    for _, entry in pairs(S.native_reticle_overlays) do
        if entry ~= nil and valid(entry.widget) and entry.original ~= nil then
            if V234.v225_game_dot and entry.v225_dot_was ~= nil then pcall(V234.v225_game_dot, entry, false) end
            local state = entry.original
            pcall(function()
                entry.widget:SetRenderScale(uevrUtils.vector_2(state.scale_x, state.scale_y))
            end)
            pcall(function()
                entry.widget:SetRenderTranslation(uevrUtils.vector_2(
                    state.translation_x, state.translation_y
                ))
            end)
            pcall(function()
                entry.widget:SetColorAndOpacity(uevrUtils.color_from_rgba(
                    state.color.R, state.color.G, state.color.B, state.color.A
                ))
            end)
            pcall(function() entry.widget:SetRenderOpacity(state.opacity) end)
        end
    end
    S.native_reticle_overlays = {}
    S.native_reticle_overlay_count = 0
    S.native_reticle_pointer_active = false
    S.native_reticle_pc_hidden = false
    S.native_reticle_gameplay_hidden = false
    S.v80_reticle_discovery_passes = 0
    if V234.v225_remove_own_dot then pcall(V234.v225_remove_own_dot) end
end

local function native_reticle_has_live_target()
    local count = 0
    for address, entry in pairs(S.native_reticle_overlays) do
        if entry == nil or not valid(entry.widget) then
            S.native_reticle_overlays[address] = nil
        else
            count = count + 1
        end
    end
    S.native_reticle_overlay_count = count
    return count > 0
end

local function refresh_native_reticle_appearance()
    if S.settings.aim_laser_enabled ~= true then return end
    for _, entry in pairs(S.native_reticle_overlays) do
        if entry ~= nil and valid(entry.widget) then set_native_reticle_appearance(entry) end
    end
end

-- V225: the menu pointer you see is the game's own crosshair dot, moved to the
-- cursor. Two cases left no pointer at all:
--  * With a loaded gun in hand the game hides that dot (it shows its red laser
--    dot in the world instead; Tick_DynamicAimingCrosshair sets CenterDot to
--    Hidden). Opening a menu with the gun still out: cursor moved, no pointer.
--  * Where the game HUD does not exist (title screen) there is no dot to move.
-- v225_game_dot shows the dot while a menu pointer is up and puts the game's
-- setting back after. v225_own_dot is a dot of the mod's own (a second copy
-- of the game's crosshair widget) for when the HUD has none.
function V234.v225_game_dot(entry,want)
    local dot=safe_property(entry.widget,"CenterDot")
    if not valid(dot) then return end
    if want then
        local vis=nil
        pcall(function() vis=tonumber(dot:GetVisibility()) end)
        if vis==nil then vis=tonumber(safe_property(dot,"Visibility")) end
        if vis==1 or vis==2 then -- collapsed / hidden
            if entry.v225_dot_was==nil then entry.v225_dot_was=vis end
            pcall(function() dot:SetVisibility(4) end) -- shown, never takes clicks
            S.v225_dot_shows=(S.v225_dot_shows or 0)+1
            if S.v225_dot_shows<=6 then log("MENU POINTER: the game had hidden its dot (gun in hand); shown for this menu | times="..S.v225_dot_shows) end
        end
    elseif entry.v225_dot_was~=nil then
        local was=entry.v225_dot_was;entry.v225_dot_was=nil
        pcall(function() dot:SetVisibility(was) end)
    end
end
function V234.v225_remove_own_dot()
    local st=V234.v225_dot
    if st and valid(st.widget) then pcall(function() st.widget:RemoveFromParent() end) end
    if st then st.widget=nil;st.entry=nil;st.shown=false end
    V234.v225_dot_address=nil
end
function V234.v225_own_dot(want,offset_x,offset_y)
    local st=V234.v225_dot
    if not st then st={retry=0,fails=0};V234.v225_dot=st end
    if not want then
        if st.shown or valid(st.widget) then V234.v225_remove_own_dot() end
        return
    end
    -- a new map clears the screen's widgets: one left over from before is dropped and made again
    if valid(st.widget) then
        local on_screen=true
        pcall(function() on_screen=st.widget:IsInViewport()==true end)
        if not on_screen then V234.v225_remove_own_dot();st.retry=0 end
    end
    if not valid(st.widget) then
        st.widget=nil;st.shown=false
        local now=os.clock()
        if now<st.retry or st.fails>=4 then return end
        st.retry=now+3
        local ok,err=pcall(function()
            local name="WidgetBlueprintGeneratedClass /Game/Blueprints/Widgets/HUD/W_HUD_Crosshair.W_HUD_Crosshair_C"
            local class=uevr.api:find_uobject(name)
            if not valid(class) then
                pcall(uevrUtils.getLoadedAsset,name)
                class=uevr.api:find_uobject(name)
            end
            if not valid(class) then error("the game's dot widget is not loaded here") end
            if WidgetBlueprintLibrary==nil then error("widget library unavailable") end
            local widget=WidgetBlueprintLibrary:Create(uevrUtils.get_world(),class,uevr.api:get_player_controller(0))
            if not valid(widget) then error("widget not created") end
            widget:AddToViewport(20000)
            widget:SetVisibility(3) -- drawn, never takes clicks
            local dot=safe_property(widget,"CenterDot")
            if valid(dot) then dot:SetVisibility(4) end
            local stealth=safe_property(widget,"StealthIndicator")
            if valid(stealth) then stealth:SetVisibility(1) end
            local original=native_reticle_original_state(widget)
            if original==nil then original={scale_x=1,scale_y=1,translation_x=0,translation_y=0,opacity=1,color={R=1,G=1,B=1,A=1}} end
            st.entry={widget=widget,original=original,gameplay=false,menu_pointer=true}
            set_native_reticle_appearance(st.entry)
            st.widget=widget;V234.v225_dot_address=safe_address(widget)
        end)
        if not ok then
            st.fails=st.fails+1;st.error=tostring(err)
            if st.fails<=2 then log("MENU POINTER: own dot unavailable | "..tostring(err)) end
            return
        end
        st.fails=0;st.error=nil;st.made=(st.made or 0)+1
        if st.made<=4 then log("MENU POINTER: the mod's own dot is on screen at the cursor | times="..st.made) end
    end
    local o=st.entry.original
    if pcall(function() st.widget:SetRenderTranslation(uevrUtils.vector_2(o.translation_x+(offset_x or 0),o.translation_y+(offset_y or 0))) end) then
        st.shown=true
    end
end

-- V226: one line a second after a menu pointer comes up (first 10 menus): what
-- is drawn as the pointer and why, so a log answers "I see no pointer".
function V234.v226_pointer_report(pointer_up,active,pointer,offset_x,offset_y)
    if not pointer_up then S.v226_up=false;S.v226_due=nil;return end
    local now=os.clock()
    if not S.v226_up then S.v226_up=true;S.v226_due=now+1.0;return end
    if not S.v226_due or now<S.v226_due then return end
    S.v226_due=nil
    S.v226_reports=(S.v226_reports or 0)+1
    if S.v226_reports>10 then return end
    local parts={"MENU POINTER STATE","mode="..tostring(S.vr_pointer_mode).." ("..tostring(S.vr_pointer_menu)..")","dot_moves_with_cursor="..tostring(active)}
    if not active then
        parts[#parts+1]=string.format("why_not: reticle_setting=%s hud_follows_view=%s cursor_tracking=%s cursor_xy=%s,%s",
            tostring(S.settings.aim_laser_enabled),tostring(S.settings.hud_follows_view),tostring(pointer.reticle_tracking),tostring(pointer.last_x),tostring(pointer.last_y))
    end
    parts[#parts+1]=string.format("cursor_px=%.0f,%.0f of %.0fx%.0f scale=%.3f dot_offset=%.0f,%.0f",tonumber(pointer.last_x) or -1,tonumber(pointer.last_y) or -1,
        tonumber(pointer.viewport_x) or -1,tonumber(pointer.viewport_y) or -1,tonumber(pointer.viewport_scale) or -1,offset_x or 0,offset_y or 0)
    local st=V234.v225_dot or {}
    local on_screen="no"
    if valid(st.widget) then pcall(function() on_screen=tostring(st.widget:IsInViewport()) end) end
    parts[#parts+1]="own_dot: made="..tostring(valid(st.widget)).." on_screen="..on_screen.." times="..tostring(st.made or 0).." fails="..tostring(st.fails or 0)..(st.error and (" error="..st.error) or "")
    local found=0
    for _,entry in pairs(S.native_reticle_overlays) do
        if entry~=nil and entry.menu_pointer==true and valid(entry.widget) then
            found=found+1
            local w=entry.widget
            local vis,dotvis,hidden_parent="?","?","none"
            pcall(function() vis=tostring(w:IsVisible()) end)
            local dot=safe_property(w,"CenterDot")
            if valid(dot) then pcall(function() dotvis=tostring(dot:GetVisibility()) end) end
            pcall(function()
                local up=w
                for _=1,8 do
                    up=up:GetParent()
                    if not valid(up) then break end
                    if up:IsVisible()~=true then hidden_parent=safe_name(up);break end
                end
            end)
            parts[#parts+1]="game_dot: visible="..vis.." opacity="..tostring(safe_property(w,"RenderOpacity")).." dot_visibility="..dotvis.." (0/3/4 shown, 1/2 hidden) hidden_parent="..hidden_parent
        end
    end
    if found==0 then parts[#parts+1]="game_dot: none (no HUD here)" end
    local pc=uevr.api:get_player_controller(0)
    if pc~=nil then pcall(function() parts[#parts+1]="game_cursor: shown="..tostring(pc.bShowMouseCursor).." kind="..tostring(pc.CurrentMouseCursor) end) end
    log(table.concat(parts," | "))
end

function V234.update_native_reticle_pointer_position()
    -- An in-world computer needs one physical surface hit shared by both eyes.
    -- Hide only the flat native reticle during that short mode; the mouse
    -- library renders a tiny cursor on the computer screen and no laser.
    if S.vr_pointer_mode == "world_widget" then
        if not S.native_reticle_pc_hidden then
            for _, entry in pairs(S.native_reticle_overlays) do
                if entry ~= nil and valid(entry.widget) then
                    pcall(function() entry.widget:SetRenderOpacity(0.0) end)
                end
            end
            S.native_reticle_pc_hidden = true
        end
        S.native_reticle_pointer_active = false
        pcall(V234.v225_own_dot,false)
        return
    elseif S.native_reticle_pc_hidden then
        for _, entry in pairs(S.native_reticle_overlays) do
            if entry ~= nil and valid(entry.widget) then
                pcall(function() entry.widget:SetRenderOpacity(V234.native_reticle_policy.opacity(entry,S.vr_pointer_mode,1.0)) end)
            end
        end
        S.native_reticle_pc_hidden = false
    end
    local pointer = {}
    pcall(function() pointer = vrMouse.getStatus() or {} end)
    local active = S.settings.aim_laser_enabled == true
        and S.settings.hud_follows_view == true
        and S.vr_pointer_mode == "viewport"
        and pointer.reticle_tracking == true
        and tonumber(pointer.last_x) ~= nil
        and tonumber(pointer.last_y) ~= nil
        and tonumber(pointer.viewport_x) ~= nil
        and tonumber(pointer.viewport_y) ~= nil
        and tonumber(pointer.viewport_x) > 1.0
        and tonumber(pointer.viewport_y) > 1.0
    local viewport_scale = math.max(0.01, tonumber(pointer.viewport_scale) or 1.0)
    local offset_x = active and ((tonumber(pointer.last_x) - tonumber(pointer.viewport_x) * 0.5)
        / viewport_scale) or 0.0
    local offset_y = active and ((tonumber(pointer.last_y) - tonumber(pointer.viewport_y) * 0.5)
        / viewport_scale) or 0.0
    local want_gameplay_hidden = S.vr_pointer_mode == "inactive"
    if want_gameplay_hidden ~= S.native_reticle_gameplay_hidden then
        local shown, hidden = 0, 0
        for _, entry in pairs(S.native_reticle_overlays) do
            if entry ~= nil and valid(entry.widget) then
                local opacity = V234.native_reticle_policy.opacity(entry,S.vr_pointer_mode,1.0)
                if opacity > 0 then shown = shown + 1 else hidden = hidden + 1 end
                pcall(function() entry.widget:SetRenderOpacity(opacity) end)
            end
        end
        S.native_reticle_gameplay_hidden = want_gameplay_hidden
        -- V82: report the opacity actually applied (V81 only reported the mode).
        S.v81_reticle_transition_logs = (S.v81_reticle_transition_logs or 0) + 1
        if S.v81_reticle_transition_logs <= 8 then
            log("V82 RETICLE: pointer_mode=" .. tostring(S.vr_pointer_mode)
                .. " | widgets_shown=" .. shown .. " | widgets_hidden=" .. hidden)
        end
    end
    local changed = false
    local pointer_up = S.vr_pointer_mode == "viewport" or S.vr_pointer_mode == "pc_viewport"
    local game_dot = false
    for _, entry in pairs(S.native_reticle_overlays) do
        if entry ~= nil and valid(entry.widget) and entry.original ~= nil then
            if entry.menu_pointer == true then
                game_dot = true
                pcall(V234.v225_game_dot, entry, pointer_up)
            end
            -- The game may repaint the HUD without replacing the widget.
            -- Check the cached leaf; no discovery or repeated layout writes.
            if entry.gameplay then
                local opacity=V234.native_reticle_policy.opacity(entry,S.vr_pointer_mode,1.0)
                if safe_property(entry.widget,"RenderOpacity") ~= opacity then
                    pcall(function() entry.widget:SetRenderOpacity(opacity) end)
                end
            end
            if active or entry.pointer_override == true then
                local state = entry.original
                local ok = pcall(function()
                    entry.widget:SetRenderTranslation(uevrUtils.vector_2(
                        state.translation_x + offset_x,
                        state.translation_y + offset_y
                    ))
                end)
                if ok then
                    if active then
                        S.native_reticle_pointer_updates = S.native_reticle_pointer_updates + 1
                    elseif entry.pointer_override == true then
                        S.native_reticle_pointer_restores = S.native_reticle_pointer_restores + 1
                    end
                    entry.pointer_override = active
                    changed = true
                else
                    S.native_reticle_pointer_failures = S.native_reticle_pointer_failures + 1
                end
            end
        end
    end
    S.native_reticle_pointer_active = active and changed
    -- V226: the mod's own dot is shown in every menu, not only where the game
    -- has none. The game's dot depends on game state the mod cannot see fully
    -- (a Valve Index player saw no pointer anywhere); the own dot does not.
    -- Both sit on the same spot. Off: _G.AbioticFactorVR_V38.afvr_own_dot=false
    local own_wanted = (_G.AbioticFactorVR_V38 or {}).afvr_own_dot ~= false
    pcall(V234.v225_own_dot, active and (own_wanted or not game_dot), offset_x, offset_y)
    pcall(V234.v226_pointer_report, pointer_up, active, pointer, offset_x, offset_y)
end

function V234.native_reticle_best_candidates(user_widgets)
    -- Cache the menu-pointer leaf AND any separate fixed HUD crosshair.
    -- The previous early return and one-widget limit missed the latter.
    local candidates_by_address = {}
    for _, root in ipairs(user_widgets or {}) do
        if valid(root) and safe_address(root) ~= V234.v225_dot_address then -- V225: not the mod's own dot
            local root_text = native_reticle_widget_text(root)
            local menu_pointer = string.find(root_text,"w_hud_crosshair",1,true)~=nil
            local root_candidates = { root }
            local tree = safe_property(root, "WidgetTree")
            if valid(tree) and safe_property(tree, "GetAllWidgets") ~= nil then
                local children = {}
                pcall(function() tree:GetAllWidgets(children) end)
                for _, child in pairs(children) do
                    if valid(child) then table.insert(root_candidates, child) end
                end
            end

            -- One visual leaf per widget tree prevents multiplying the scale
            -- through both a W_Cursor root and its inner reticle Image.
            local best = nil
            for _, candidate in ipairs(root_candidates) do
                local score = V234.native_reticle_candidate_score(candidate, root_text)
                local candidate_text = native_reticle_widget_text(candidate)
                local gameplay = V234.native_reticle_policy.gameplay(candidate_text)
                    or V234.native_reticle_policy.gameplay(root_text)
                -- V82: W_HUD_Crosshair is ALSO listed inside W_PlayerHUD_Main's tree.
                -- V80/V81 flagged that copy as a plain gameplay crosshair, and
                -- whichever tree was scanned last won, so the menu pointer could be
                -- hidden for good. The flag now follows the widget itself.
                local pointer = menu_pointer or V234.native_reticle_policy.menu_pointer(candidate_text)
                if gameplay and score >= 120 then
                    local address=safe_address(candidate)
                    local existing=address and candidates_by_address[address] or nil
                    if address and pointer and not menu_pointer then
                        candidates_by_address[address]={widget=candidate,score=1000,gameplay=true,menu_pointer=true}
                    elseif address and not pointer and (existing==nil or existing.menu_pointer~=true) then
                        candidates_by_address[address]={widget=candidate,score=score,gameplay=true,menu_pointer=false}
                    end
                end
                if score >= 120 and (best == nil or score > best.score) then
                    best = { widget = candidate, score = menu_pointer and 1000 or score,
                        gameplay=gameplay,menu_pointer=pointer }
                end
            end
            if best ~= nil then
                local address = safe_address(best.widget)
                local existing = address and candidates_by_address[address] or nil
                if address ~= nil and (existing == nil or best.score > existing.score) then
                    candidates_by_address[address] = best
                end
            end
        end
    end

    local candidates = {}
    for _, candidate in pairs(candidates_by_address) do
        table.insert(candidates, candidate)
    end
    table.sort(candidates, function(a, b) return a.score > b.score end)
    return candidates
end

local function apply_native_reticle_enhancement(user_widgets)
    -- Discover/hide the native gameplay crosshair even with the VR dot OFF.

    -- Once the exact native target is cached, do no widget enumeration and no
    -- repeated appearance writes. Merely validating one UObject reference is
    -- cheap and cannot trigger UMG layout invalidation every few seconds.
    if native_reticle_has_live_target() and (S.v80_reticle_discovery_passes or 0) >= 3 then return end

    if user_widgets ~= nil and #user_widgets > 0 then
        S.v80_reticle_discovery_passes = (S.v80_reticle_discovery_passes or 0) + 1
        S.native_reticle_scan_count = S.native_reticle_scan_count + 1
        for _, candidate in ipairs(V234.native_reticle_best_candidates(user_widgets)) do
            if S.native_reticle_overlay_count >= NATIVE_RETICLE_MAX_WIDGETS then break end
            local widget = candidate.widget
            local address = safe_address(widget)
            local known = address ~= nil and S.native_reticle_overlays[address] or nil
            if known ~= nil and candidate.menu_pointer == true and known.menu_pointer ~= true then
                known.menu_pointer = true;known.gameplay = true
            end
            if address ~= nil and S.native_reticle_overlays[address] == nil then
                local original = native_reticle_original_state(widget)
                if original ~= nil then
                    local entry = { widget = widget, original = original, score = candidate.score,
                        gameplay=candidate.gameplay,menu_pointer=candidate.menu_pointer }
                    if set_native_reticle_appearance(entry) then
                        S.native_reticle_overlays[address] = entry
                        S.native_reticle_overlay_count = S.native_reticle_overlay_count + 1
                        if not S.native_reticle_logged[address] then
                            S.native_reticle_logged[address] = true
                            log("NATIVE RETICLE: enhanced existing tracked UMG visual in place"
                                .. " | widget=" .. safe_name(widget)
                                .. " | class=" .. native_reticle_widget_text(widget)
                                .. " | scale_multiplier=" .. tostring(native_reticle_scale_value())
                                .. " | color=" .. native_reticle_color_entry().label
                                .. " | brightness=" .. tostring(V234.native_reticle_brightness_value())
                                .. " | position_source=game_native_outside_menus/right_controller_in_menus"
                                .. " | gameplay=" .. tostring(entry.gameplay) .. " | menu_pointer=" .. tostring(entry.menu_pointer)
                                .. " | world_component=false | recurring_scan=false")
                        end
                    end
                end
            end
        end
    end

    local count = 0
    for _, entry in pairs(S.native_reticle_overlays) do
        if entry ~= nil and valid(entry.widget) then count = count + 1 end
    end
    S.native_reticle_overlay_count = count
    if count == 0 and not S.native_reticle_logged.__none then
        S.native_reticle_logged.__none = true
        log("NATIVE RETICLE: no named reticle/crosshair/cursor UMG image is live yet; world-space dot remains disabled")
    end
end

local function get_top_level_user_widgets()
    if WidgetBlueprintLibrary == nil then return {} end
    local widget_class = uevrUtils.get_class("Class /Script/UMG.UserWidget")
    local world = uevrUtils.get_world()
    if widget_class == nil or world == nil then return {} end
    local found = {}
    local ok = pcall(function()
        -- Top-level-only prevents opacity from multiplying through every nested
        -- inventory/crafting child. One alpha is applied to each viewport root.
        WidgetBlueprintLibrary:GetAllWidgetsOfClass(world, found, widget_class, true)
    end)
    if not ok then return {} end
    return found
end

local function hide_definition(kind)
    return HUD_HIDE_DEFINITIONS[kind] or HUD_LAYER_DEFINITIONS[kind]
end

local function widget_matches_hide_group(widget, kind)
    local definition = hide_definition(kind)
    if definition == nil then return false end
    local text = V234.widget_text(widget) -- V184: read once per HUD pass
    if not text then return false end
    if string.find(text, "abioticvr_wrist", 1, true) then return false end
    for _, rejected in ipairs(definition.reject or {}) do
        if string.find(text, rejected, 1, true) then return false end
    end
    for _, exact in ipairs(definition.exact or {}) do
        if string.find(text, exact, 1, true) then return true end
    end
    for _, keyword in ipairs(definition.keywords or {}) do
        if string.find(text, keyword, 1, true) then return true end
    end
    return false
end

local function restore_hidden_hud_group(kind)
    local entries = S.hidden_hud_widgets[kind]
    if entries == nil then return end
    for _, entry in pairs(entries) do
        if entry ~= nil and valid(entry.widget) and entry.visibility ~= nil then
            pcall(function() entry.widget:SetVisibility(entry.visibility) end)
        end
    end
    S.hidden_hud_widgets[kind] = nil
end

function V234.screen_effect_widget_candidates(user_widgets)
    if not V234.screen_effect_cache then
        V234.screen_effect_cache=V234.screen_effect_module.new({
            valid=valid,key=safe_address,
            matches=function(w) return widget_matches_hide_group(w,"screen_effects") end,
            tree=function(root)
                local name="";pcall(function() name=string.lower(safe_full_name(root:get_class())) end)
                if name:find("w_playerhud_main",1,true) then return safe_property(root,"WidgetTree"),true end
            end,
            current_tree=function(root) return safe_property(root,"WidgetTree") end,
            children=function(tree)
                local out={};if tree.GetAllWidgets then tree:GetAllWidgets(out) end;return out
            end})
    end
    return V234.screen_effect_cache:get(user_widgets)
end

restore_hidden_hud_widgets = function()
    for _, kind in ipairs(HUD_HIDE_ORDER) do restore_hidden_hud_group(kind) end
    S.hidden_hud_count = 0
end

local function apply_hidden_hud_groups(widgets)
    local any_hide_enabled = false
    for _, kind in ipairs(HUD_HIDE_ORDER) do
        if S.settings["hide_" .. kind] == true then
            any_hide_enabled = true
            break
        end
    end
    if not any_hide_enabled then
        if next(S.hidden_hud_widgets) ~= nil then restore_hidden_hud_widgets() end
        S.hidden_hud_count = 0
        return
    end
    -- Face-HUD classes are gameplay widgets. Avoid an expensive nested UMG
    -- enumeration in the main menu, before the generated hands/HUD exist.
    if not hands.exists() then return end

    local hidden_count = 0
    widgets = widgets or get_all_user_widgets()
    local screen_effect_candidates = nil
    for _, kind in ipairs(HUD_HIDE_ORDER) do
        if S.settings["hide_" .. kind] == true then
            local entries = S.hidden_hud_widgets[kind]
            if entries == nil then
                entries = {}
                S.hidden_hud_widgets[kind] = entries
            end
            local candidates = widgets
            if kind == "screen_effects" and V234.hud_slice_active then
                -- V198: a slice is not the whole list: the screen-effect memory
                -- (which forgets every root it is not shown) is left alone
                candidates = {}
            elseif kind == "screen_effects" then
                if screen_effect_candidates == nil then
                    screen_effect_candidates = V234.screen_effect_widget_candidates(widgets)
                end
                candidates = screen_effect_candidates
            end
            for _, widget in ipairs(candidates) do
                if widget_matches_hide_group(widget, kind) then
                    local key = safe_address(widget) or safe_name(widget)
                    local entry = entries[key]
                    if entry == nil then
                        local visibility = nil
                        pcall(function() visibility = widget:GetVisibility() end)
                        if visibility == nil then visibility = safe_property(widget, "Visibility") or 0 end
entry = { widget = widget, visibility = visibility }
                        entries[key] = entry
                        log("HUD HIDE: collapsed " .. tostring((hide_definition(kind) or {}).label or kind)
                            .. " | widget=" .. safe_name(widget))
                    else
                        -- If the game changed its desired state since our last
                        -- pass, remember that state before collapsing again so
                        -- disabling Hide restores the freshest game value.
                        local current_visibility = nil
                        pcall(function() current_visibility = widget:GetVisibility() end)
                        if current_visibility ~= nil and current_visibility ~= 1 then
                            entry.visibility = current_visibility
                        end
                    end
                    local visibility=nil;pcall(function() visibility=widget:GetVisibility() end)
                    if visibility~=1 then pcall(function() widget:SetVisibility(1) end) end -- Collapsed
                    hidden_count = hidden_count + 1
                end
            end
        else
            restore_hidden_hud_group(kind)
        end
    end
    S.hidden_hud_count = hidden_count
end

function V234.enforce_hidden_hud_visibility()
    for kind, entries in pairs(S.hidden_hud_widgets) do
        if S.settings["hide_" .. tostring(kind)] == true then
            for _, entry in pairs(entries) do
                if entry ~= nil and valid(entry.widget) then
                    local current_visibility = nil
                    pcall(function() current_visibility = entry.widget:GetVisibility() end)
                    if current_visibility ~= nil and current_visibility ~= 1 then
                        entry.visibility = current_visibility
                    end
                    if current_visibility~=1 then pcall(function() entry.widget:SetVisibility(1) end) end
                end
            end
        end
    end
end

function V234.detect_open_cursor_panel()
    local now = os.clock()
    if now < (S.vr_pointer_next_panel_check or 0.0) then
        return S.vr_pointer_detected_panel ~= "none", S.vr_pointer_detected_panel
    end
    S.vr_pointer_next_panel_check = now + 0.25
    S.vr_pointer_panel_checks = S.vr_pointer_panel_checks + 1
    for _, widget in ipairs(get_top_level_user_widgets()) do
        if valid(widget) then
            local visible = false
            pcall(function() visible = widget:IsVisible() == true end)
            if visible then
                local class_name = ""
                pcall(function() class_name = safe_name(widget:get_class()) end)
                local text = string.lower(class_name .. " " .. safe_name(widget))
                local rejected = false
                for _, token in ipairs(V234.CURSOR_PANEL_REJECT) do
                    if string.find(text, token, 1, true) then rejected = true; break end
                end
                if not rejected then
                    for _, token in ipairs(V234.CURSOR_PANEL_INCLUDE) do
                        if string.find(text, token, 1, true) then
                            S.vr_pointer_detected_panel = class_name ~= "" and class_name or safe_name(widget)
                            S.vr_pointer_panel_detections = S.vr_pointer_panel_detections + 1
                            return true, S.vr_pointer_detected_panel
                        end
                    end
                end
            end
        end
    end
    S.vr_pointer_detected_panel = "none"
    return false, "none"
end

-- Only a top-level death/respawn screen CLASS may claim navigation. Generic
-- W_MainMenuButton instances can be named "Respawn" in unrelated menus.
function V234.refresh_respawn_window_state()
    local pc=api:get_player_controller(0)
    local cursor=false
    pcall(function() cursor=pc~=nil and pc.bShowMouseCursor==true end)
    if not cursor or S.pc_overlay_active or not hands.exists() then
        S.respawn_dead=false
        S.respawn_window_active=false;S.respawn_window_match="none"
        S.respawn_window_widget=nil
        V234.respawn_nav:reset()
        S.respawn_window_next_scan=0
        S.respawn_window_probe_logged=false
        return
    end
    local now=os.clock()
    if now<(S.respawn_window_next_scan or 0) then
        if S.respawn_window_active then
            local still_visible=false
            pcall(function()
                still_visible=valid(S.respawn_window_widget)
                    and S.respawn_window_widget:IsVisible()==true
            end)
            if not still_visible then
                S.respawn_window_active=false;S.respawn_window_match="none"
                S.respawn_window_widget=nil
                V234.respawn_nav:reset()
                S.respawn_window_next_scan=0
            end
        end
        -- V288: the chooser answers the stick and A on every frame (it used to be stepped only
        -- with the 1 s scan: a flick or a press could take a second, or be lost)
        if S.respawn_dead and S.v211 and (S.v211.move or S.v211.press) and valid(S.v206_respawn_widget) then
            pcall(V234.v211_respawn_pick,S.v206_respawn_widget)
        end
        return
    end
    S.respawn_window_next_scan=now+1.0
    S.respawn_window_scans=(S.respawn_window_scans or 0)+1
    local match=nil
    local matched_widget=nil
    local visible_names={}
    for _,widget in ipairs(get_top_level_user_widgets()) do
        if valid(widget) then
            local visible=false
            pcall(function() visible=widget:IsVisible()==true end)
            if visible then
                local class=""
                pcall(function() class=safe_name(widget:get_class()) end)
                if #visible_names<12 then visible_names[#visible_names+1]=class end
                if V234.respawn_screen.matches(class) then
                    match=class
                    matched_widget=widget
                    break
                end
            end
        end
    end
    -- V197: when you are dead the respawn screen sits INSIDE the game's HUD
    -- (only W_PlayerHUD_Main is a viewport root), so the top-level check never
    -- found it and the respawn place could not be picked. While dead, nested
    -- widgets are searched too, and the RIGHT stick (D-pad) + A also work
    -- alongside the pointer.
    S.respawn_dead=false
    if not match then
        local dead=false
        pcall(function()
            local pawn=api:get_local_pawn(0)
            dead=pawn~=nil and (pawn.IsDead==true or pawn.IsDBNO==true)
        end)
        S.respawn_dead=dead
        -- the nested search runs once per death (it only names the screen in the log)
        -- V288: when you are downed first the list is not there yet; V206 looked once and then
        -- never again, so the chooser did not work after being downed ("sometimes respawn
        -- option doesnt work"). Now it looks again on each scan (1 s) until the list is found.
        if not dead then S.v288_respawn_tries=nil end
        if dead and (not S.respawn_dead_logged or (not S.v206_respawn_widget and (S.v288_respawn_tries or 0)<120)) then
            S.v288_respawn_tries=(S.v288_respawn_tries or 0)+1
            local first_look=not S.respawn_dead_logged
            local nested={}
            pcall(function()
                local widget_class=uevrUtils.get_class("Class /Script/UMG.UserWidget")
                local world=uevrUtils.get_world()
                if WidgetBlueprintLibrary and widget_class and world then
                    WidgetBlueprintLibrary:GetAllWidgetsOfClass(world,nested,widget_class,false)
                end
            end)
            local seen={}
            local inside=nil
            for _,widget in ipairs(nested) do
                if valid(widget) then
                    local visible=false
                    pcall(function() visible=widget:IsVisible()==true end)
                    if visible then
                        local class=""
                        pcall(function() class=safe_name(widget:get_class()) end)
                        local l=string.lower(class)
                        if #seen<20 and (l:find("respawn",1,true) or l:find("death",1,true) or l:find("dead",1,true) or l:find("spawn",1,true) or l:find("bed",1,true)) then seen[#seen+1]=class end
                        if not inside and V234.respawn_screen.matches(class) then inside=class end
                        if not S.v206_respawn_widget and l:find("respawn",1,true) then S.v206_respawn_widget=widget end
                    end
                end
            end
            if first_look or S.v206_respawn_widget then
                S.respawn_dead_logged=true
                log("RESPAWN NAV: you are dead | looks="..tostring(S.v288_respawn_tries).." | screen found inside the HUD="..tostring(inside).." | death/respawn widgets shown="..table.concat(seen,",").." | RIGHT stick=D-pad and A work with the pointer")
            end
        elseif not dead then
            S.respawn_dead_logged=false
            S.v206_respawn_widget=nil;S.v206_respawn_focused=nil
        end
        -- V206: the respawn list sits inside the HUD and never had the controller's
        -- focus, so D-pad / A did nothing on it. Its first button is given the
        -- focus when it appears and whenever the stick is moved; the list's parts
        -- are written to the log once (to find a direct way if this is not enough).
        if dead and S.v206_respawn_widget and (S.v206_respawn_focused==nil or S.v206_refocus) then
            S.v206_refocus=false
            pcall(V234.v206_respawn_focus,S.v206_respawn_widget)
        end
        -- V211: our own chooser on the game's respawn list (names from the game's
        -- W_RespawnOptions, read with FModel). See V234.v211_respawn_pick.
        if dead and S.v206_respawn_widget then pcall(V234.v211_respawn_pick,S.v206_respawn_widget)
        elseif S.v211 then S.v211=nil end
    end
    if match and not S.respawn_window_active then
        log("RESPAWN NAV: visible widget="..tostring(match).." | RIGHT stick=D-pad | A=game confirm | mouse=off")
    elseif not match and S.respawn_window_active then
        log("RESPAWN NAV: widget closed; normal pointer restored")
    end
    if not match and not S.respawn_window_probe_logged then
        S.respawn_window_probe_logged=true
        log("RESPAWN NAV: no top-level death screen class; cursor preserved | viewport_roots="
            ..table.concat(visible_names,","))
    end
    S.respawn_window_active=match~=nil
    S.respawn_window_match=match or "none"
    S.respawn_window_widget=matched_widget
    if not match and not S.respawn_dead then V234.respawn_nav:reset() end
end

function V234.computer_widget_score(component)
    if not valid(component) then return -999, "none", nil end
    local current_world, component_world = nil, nil
    pcall(function() current_world = uevrUtils.get_world() end)
    pcall(function() component_world = component:GetWorld() end)
    if valid(current_world) and valid(component_world)
        and safe_address(current_world) ~= safe_address(component_world) then
        return -999, "other world", nil
    end

    local visible = true
    pcall(function() visible = component:IsVisible() == true end)
    local hidden = false
    pcall(function() hidden = component.bHiddenInGame == true end)
    if not visible or hidden then return -999, "hidden", nil end

    local owner, widget = nil, nil
    pcall(function() owner = component:GetOwner() end)
    widget = safe_property(component, "Widget")
    if not valid(widget) then
        pcall(function() widget = component:GetUserWidgetObject() end)
    end
    if not valid(widget) then return -999, "no live widget", nil end

    local component_class, owner_class, widget_class = "", "", ""
    pcall(function() component_class = safe_full_name(component:get_class()) end)
    pcall(function() owner_class = valid(owner) and safe_full_name(owner:get_class()) or "" end)
    pcall(function() widget_class = safe_full_name(widget:get_class()) end)
    local text = string.lower(
        safe_name(component) .. " " .. component_class .. " "
        .. safe_name(owner) .. " " .. owner_class .. " "
        .. safe_name(widget) .. " " .. widget_class
    )
    local rejects = {
        "abioticvr", "wristwatch", "playerhud", "hud_crosshair", "hotbar",
        "bodydiagram", "temperaturebar", "ammocounter", "popupoverlay",
        "questobjective", "buffbar", "pinnedrecipe", "subtitle", "textchat"
    }
    for _, token in ipairs(rejects) do
        if string.find(text, token, 1, true) then return -999, text, nil end
    end

    -- V38.20.1: the special stereo PC path is ONLY for Abiotic's actual
    -- OperatingSystem WidgetComponent. Generic nearby WidgetComponents (cooking,
    -- storage prompts, monitors, etc.) must never qualify.
    local is_operating_system = string.find(text, "operatingsystem", 1, true)~=nil
        or string.find(text, "operating_system", 1, true)~=nil
    if not is_operating_system then return -999, text, nil end

    local score = 500
    if string.find(text, "computer", 1, true) then score = score + 320 end
    if string.find(text, "terminal", 1, true) then score = score + 280 end
    if string.find(text, "workstation", 1, true) then score = score + 260 end
    if string.find(text, "monitor", 1, true) then score = score + 230 end
    if string.find(text, "desktop", 1, true) then score = score + 190 end
    if string.find(text, "kiosk", 1, true) then score = score + 190 end
    if string.find(text, "pc_", 1, true) or string.find(text, "_pc", 1, true) then
        score = score + 180
    end
    if string.find(text, "screen", 1, true) then score = score + 90 end

    local origin, location = nil, nil
    local hand = S.settings.vr_pointer_hand == 1 and Handed.Left or Handed.Right
    local source = controllers.getController(hand, true)
    if not valid(source) then source = hands.getHandComponent(hand, "Arms") end
    pcall(function() origin = source:K2_GetComponentLocation() end)
    pcall(function() location = component:K2_GetComponentLocation() end)
    local distance = nil
    if origin ~= nil and location ~= nil then
        pcall(function() distance = uevrUtils.distanceBetween(origin, location) end)
    end
    distance = tonumber(distance)
    if distance ~= nil then
        if distance > 650.0 then return -999, text, distance end
        if distance <= 250.0 then score = score + 70
        elseif distance <= 400.0 then score = score + 35 end
    end

    local draw_size = safe_property(component, "DrawSize")
    if draw_size ~= nil
        and (tonumber(safe_property(draw_size, "X")) or 0.0) >= 64.0
        and (tonumber(safe_property(draw_size, "Y")) or 0.0) >= 64.0 then
        score = score + 25
    end
    return score, text, distance
end

function V234.find_nearby_computer_widget()
    local now = os.clock()
    -- While the proven single-view PC overlay is active the WidgetComponent is
    -- intentionally empty (SetWidget(nil)); do not invalidate its cached target
    -- just because GetUserWidgetObject() is temporarily nil.
    if S.pc_overlay_active==true and valid(S.pc_overlay_component) and valid(S.pc_overlay_widget) then
        return S.pc_overlay_component
    end
    if valid(S.vr_pointer_world_target) then
        local score = V234.computer_widget_score(S.vr_pointer_world_target)
        if score >= 180 then return S.vr_pointer_world_target end
        S.vr_pointer_world_target = nil
        S.vr_pointer_world_target_name = "none"
    end
    -- V38.20 PC recovery: bounded retry window while a game cursor is visible.
    -- Two scans was too short for terminals whose OperatingSystem WidgetComponent
    -- appears after the interaction animation. Stop immediately once a PC is found.
    if S.vr_pointer_world_activation_scans >= 8
        or now < (S.vr_pointer_world_next_scan or 0.0) then return nil end
    S.vr_pointer_world_next_scan = now + 0.50
    S.vr_pointer_world_activation_scans = S.vr_pointer_world_activation_scans + 1
    S.vr_pointer_world_scans = S.vr_pointer_world_scans + 1
    if S.vr_pointer_world_class == nil then
        S.vr_pointer_world_class = api:find_uobject("Class /Script/UMG.WidgetComponent")
    end
    if S.vr_pointer_world_class == nil then return nil end

    local components = {}
    pcall(function()
        components = UEVR_UObjectHook.get_objects_by_class(
            S.vr_pointer_world_class,
            false
        ) or {}
    end)
    local best, best_score, best_text, best_distance = nil, -999, "none", nil
    for _, component in pairs(components) do
        local score, text, distance = V234.computer_widget_score(component)
        if score > best_score then
            best, best_score, best_text, best_distance = component, score, text, distance
        end
    end
    S.vr_pointer_world_last_best = best_text
    S.vr_pointer_world_last_score = best_score
    if valid(best) and best_score >= 180 then
        S.vr_pointer_world_target = best
        S.vr_pointer_world_target_name = safe_name(best)
        S.vr_pointer_world_matches = S.vr_pointer_world_matches + 1
        log("VR PC POINTER: cached nearby in-world computer screen"
            .. " | target=" .. tostring(S.vr_pointer_world_target_name)
            .. " | score=" .. tostring(best_score)
            .. " | distance_cm=" .. tostring(best_distance or "unknown")
            .. " | identity=" .. string.sub(tostring(best_text), 1, 300)
            .. " | scan=" .. tostring(S.vr_pointer_world_scans))
        return best
    end
    return nil
end

-- V38.29.16 viewport click bridge. The V38.29.15 runtime log proved that
-- APlayerController:InputKey(LeftMouseButton) is unavailable here (all attempts
-- failed), while keypress_helper is loaded and provides the real mouse path.
-- Keep held KeyDown/KeyUp for draggable menus and generic/respawn/death
-- screens so Unreal receives a complete press and release at the VR cursor.
function V234.viewport_mouse_button(down)
    local ok=false
    pcall(function()
        if down then keyboard.setInput("KeyDown","LCLICK")
        else keyboard.setInput("KeyUp","LCLICK") end
        ok=true
    end)
    if ok then
        if down then S.vr_pointer_native_mouse_presses=(tonumber(S.vr_pointer_native_mouse_presses) or 0)+1
        else S.vr_pointer_native_mouse_releases=(tonumber(S.vr_pointer_native_mouse_releases) or 0)+1 end
        return true
    end
    S.vr_pointer_native_mouse_failures=(tonumber(S.vr_pointer_native_mouse_failures) or 0)+1
    return false
end


function V234.is_generic_respawn_cursor()
    if S.vr_pointer_active~=true or S.pc_overlay_active==true or S.vr_pointer_mode~="viewport" then return false end
    local menu_name=string.lower(tostring(S.vr_pointer_menu or ""))
    return menu_name=="game cursor"
        or string.find(menu_name,"respawn",1,true)~=nil
        or string.find(menu_name,"death",1,true)~=nil
        or string.find(menu_name,"spawn",1,true)~=nil
        or string.find(menu_name,"revive",1,true)~=nil
end

function V234.guard_pointer_look(player_controller)
    if player_controller == nil then return end
    if not S.vr_pointer_look_guarded then
        local ignored = false
        pcall(function() ignored = player_controller:IsLookInputIgnored() == true end)
        S.vr_pointer_look_was_ignored = ignored
        S.vr_pointer_look_guarded = true
    end
    if not S.vr_pointer_look_was_ignored then
        local ignored = false
        pcall(function() ignored = player_controller:IsLookInputIgnored() == true end)
        if not ignored then
            local ok = pcall(function() player_controller:SetIgnoreLookInput(true) end)
            if ok then
                S.vr_pointer_look_changed = true
                S.vr_pointer_look_assertions=(tonumber(S.vr_pointer_look_assertions) or 0)+1
            end
        end
    end
end

function V234.release_pointer_look(player_controller)
    if S.vr_pointer_look_guarded and S.vr_pointer_look_changed
        and not S.vr_pointer_look_was_ignored and player_controller ~= nil then
        local released=pcall(function() player_controller:SetIgnoreLookInput(false) end)
        if released then
            S.vr_pointer_look_releases=(tonumber(S.vr_pointer_look_releases) or 0)+1
            local still_ignored=false
            pcall(function() still_ignored=player_controller:IsLookInputIgnored()==true end)
            if still_ignored then
                -- Diagnostic only. Do NOT call ResetIgnoreLookInput here because a
                -- game-owned menu/cinematic ignore may legitimately still exist.
                S.vr_pointer_look_release_still_ignored=(tonumber(S.vr_pointer_look_release_still_ignored) or 0)+1
            end
        end
    end
    S.vr_pointer_look_guarded = false
    S.vr_pointer_look_was_ignored = false
    S.vr_pointer_look_changed = false
end

function V234.arm_viewport_pointer(player_controller, hand)
    pcall(function() vrMouse.setWorldLocked(false) end)
    pcall(function() vrMouse.setWorldWidgetTarget(nil) end)
    pcall(function() vrMouse.setWorldWidgetInteraction(false) end)
    pcall(function() vrMouse.setHand(hand) end)
    pcall(function() vrMouse.enable(true) end)
    if player_controller ~= nil then
        pcall(function()
            player_controller.bEnableMouseOverEvents = true
            player_controller.bEnableClickEvents = true
            if tonumber(player_controller.CurrentMouseCursor) == 0 then
                player_controller.CurrentMouseCursor = 1
            end
        end)
    end
    pcall(function() vrMouse.updateMousePosition() end)
    S.vr_pointer_rearms = S.vr_pointer_rearms + 1
end

function V234.arm_world_widget_pointer(player_controller, hand, target)
    if not valid(target) then return false end
    pcall(function() vrMouse.setWorldLocked(false) end)
    pcall(function() vrMouse.setHand(hand) end)
    local target_ok = false
    pcall(function() target_ok = vrMouse.setWorldWidgetTarget(target) == true end)
    local interaction_ok = false
    if target_ok then
        pcall(function() interaction_ok = vrMouse.setWorldWidgetInteraction(true) == true end)
    end
    pcall(function() vrMouse.enable(interaction_ok) end)
    if interaction_ok then pcall(function() vrMouse.updateMousePosition() end) end
    if player_controller ~= nil then
        pcall(function()
            player_controller.bEnableMouseOverEvents = true
            player_controller.bEnableClickEvents = true
        end)
    end
    S.vr_pointer_rearms = S.vr_pointer_rearms + 1
    if interaction_ok then
        S.vr_pointer_world_arm_failures = 0
    else
        S.vr_pointer_world_arm_failures = S.vr_pointer_world_arm_failures + 1
        if S.vr_pointer_world_arm_failures >= 2 then
            S.vr_pointer_world_target = nil
            S.vr_pointer_world_target_name = "none"
            S.vr_pointer_world_activation_scans = 8
        end
    end
    return interaction_ok
end

-- V38.29.17 HARD PC VIEW LOCK.
-- SetIgnoreLookInput only blocks normal game look input; UEVR/controller-driven
-- aiming can still update APlayerController.ControlRotation from physical RIGHT
-- controller motion. Capture the control rotation once when the PC opens and
-- restore that exact rotation both before and after the engine tick while the PC
-- viewport owns input. HMD pose remains independent, so the player can look at
-- the PC naturally with their head while the RIGHT controller can only drive the
-- cursor and can never yaw/pitch the game camera. No actor/network transform is
-- written and the lock is cleared immediately when the PC closes.
function V234.capture_pc_view_rotation_lock(player_controller)
    player_controller=player_controller or api:get_player_controller(0)
    if player_controller==nil then
        S.pc_view_rotation_lock_failures=(tonumber(S.pc_view_rotation_lock_failures) or 0)+1
        return false
    end
    local r=nil
    pcall(function()
        if player_controller.GetControlRotation~=nil then r=player_controller:GetControlRotation()
        else r=player_controller.ControlRotation end
    end)
    if r==nil then
        pcall(function()
            local pcm=player_controller.PlayerCameraManager
            if pcm~=nil and pcm.GetCameraRotation~=nil then r=pcm:GetCameraRotation() end
        end)
    end
    if r==nil then
        S.pc_view_rotation_lock_failures=(tonumber(S.pc_view_rotation_lock_failures) or 0)+1
        return false
    end
    S.pc_view_rotation_lock={
        Pitch=tonumber(r.Pitch) or 0.0,
        Yaw=tonumber(r.Yaw) or 0.0,
        Roll=tonumber(r.Roll) or 0.0
    }
    S.pc_view_rotation_lock_controller=safe_address(player_controller)
    S.pc_view_rotation_lock_captures=(tonumber(S.pc_view_rotation_lock_captures) or 0)+1
    return true
end

function V234.enforce_pc_view_rotation_lock()
    if S.pc_overlay_active~=true and S.vr_pointer_mode~="pc_viewport" then return false end
    local pc=api:get_player_controller(0)
    if pc==nil then
        S.pc_view_rotation_lock_failures=(tonumber(S.pc_view_rotation_lock_failures) or 0)+1
        return false
    end
    if type(S.pc_view_rotation_lock)~="table"
        or S.pc_view_rotation_lock_controller~=safe_address(pc) then
        if not V234.capture_pc_view_rotation_lock(pc) then return false end
    end
    -- V38.29.18: NEVER reassert SetIgnoreLookInput from this per-frame lock.
    -- APlayerController uses a stacked ignore counter, so V38.29.17's pre/post
    -- tick calls accumulated hundreds of TRUE pushes while only one FALSE was
    -- issued on exit, permanently disabling right-stick turning afterward.
    -- guard_pointer_look() owns exactly one balanced TRUE/FALSE pair for the
    -- pointer session; this hard lock only restores ControlRotation.
    V234.guard_pointer_look(pc)
    local target=S.pc_view_rotation_lock
    local current=nil
    pcall(function()
        if pc.GetControlRotation~=nil then current=pc:GetControlRotation()
        else current=pc.ControlRotation end
    end)
    local drift=true
    if current~=nil then
        local dp=math.abs((tonumber(current.Pitch) or 0)-(tonumber(target.Pitch) or 0))
        local dy=math.abs((tonumber(current.Yaw) or 0)-(tonumber(target.Yaw) or 0))
        local dr=math.abs((tonumber(current.Roll) or 0)-(tonumber(target.Roll) or 0))
        drift=(dp>0.005 or dy>0.005 or dr>0.005)
    end
    local desired=uevrUtils.rotator(target.Pitch,target.Yaw,target.Roll)
    local ok=false
    if pc.SetControlRotation~=nil then
        ok=pcall(function() pc:SetControlRotation(desired) end)
    end
    if not ok then
        -- Rare SDK builds can expose ControlRotation as a writable reflected
        -- property without the native setter. Try that only as a local fallback.
        ok=pcall(function() pc.ControlRotation=desired end)
    end
    if ok then
        if drift then S.pc_view_rotation_lock_repairs=(tonumber(S.pc_view_rotation_lock_repairs) or 0)+1 end
        return true
    end
    S.pc_view_rotation_lock_failures=(tonumber(S.pc_view_rotation_lock_failures) or 0)+1
    return false
end

function V234.clear_pc_view_rotation_lock()
    S.pc_view_rotation_lock=nil
    S.pc_view_rotation_lock_controller=nil
end

function V234.restore_pc_overlay(reason)
    if S.pc_overlay_active~=true then return true end
    local widget=S.pc_overlay_widget
    local component=S.pc_overlay_component
    local ok=true
    -- V342: giant monitor at the PC - the screen never left its monitor, so nothing is put back here
    -- (the runtime puts the monitor's size and the game's screen pointer back)
    local was_world=S.pc_overlay_world==true
    S.pc_overlay_world=false
    if was_world then widget=nil;component=nil end
    if valid(widget) then
        if widget.SetRenderScale~=nil and S.pc_overlay_original_scale_x~=nil and S.pc_overlay_original_scale_y~=nil then
            pcall(function() widget:SetRenderScale(uevrUtils.vector_2(S.pc_overlay_original_scale_x,S.pc_overlay_original_scale_y)) end)
        end
        ok=pcall(function() if widget.RemoveFromParent~=nil then widget:RemoveFromParent() end end) and ok
    end
    if valid(component) and valid(widget) then
        local attached=pcall(function() component:SetWidget(widget) end)
        ok=attached and ok
        pcall(function() if component.RequestRedraw~=nil then component:RequestRedraw() end end)
        pcall(function() if component.MarkRenderStateDirty~=nil then component:MarkRenderStateDirty() end end)
    end
    S.pc_overlay_active=false;S.pc_overlay_component=nil;S.pc_overlay_widget=nil
    S.pc_overlay_original_scale_x=nil;S.pc_overlay_original_scale_y=nil
    S.pc_overlay_centered=false;S.pc_overlay_center_x=nil;S.pc_overlay_center_y=nil
    S.pc_overlay_center_method="none"
    S.pc_overlay_slot_w=nil;S.pc_overlay_slot_h=nil
    S.pc_overlay_base_w=nil;S.pc_overlay_base_h=nil;S.pc_overlay_effective_scale=1.0
    S.pc_overlay_size_source="none"
    S.pc_cursor_x=nil;S.pc_cursor_y=nil;S.pc_thumb_x=0;S.pc_thumb_y=0
    S.pc_use_arm_until=0.0
    V234.clear_pc_view_rotation_lock()
    S.pc_overlay_restores=(tonumber(S.pc_overlay_restores) or 0)+1
    if was_world then
        log("VR PC OVERLAY: giant monitor session ended | reason="..tostring(reason or "session ended"))
    else
        log("VR PC OVERLAY: restored live OperatingSystem widget to physical computer | reason="..tostring(reason or "session ended"))
    end
    return ok
end

-- V342: the giant monitor could not be used (the runtime says why): the same PC goes on as the
-- floating screen, as up to V341.
function V234.pc_overlay_to_classic(reason)
    if S.pc_overlay_active~=true or S.pc_overlay_world~=true then return false end
    local component=S.pc_overlay_component
    local shared_pc=_G.AbioticFactorVR_V38
    if type(shared_pc)=="table" then shared_pc.afvr_pc_monitor=false end
    S.pc_overlay_active=false;S.pc_overlay_world=false;S.pc_overlay_component=nil;S.pc_overlay_widget=nil
    log("VR PC OVERLAY: giant monitor given up; this PC goes on as the floating screen | reason="..tostring(reason))
    if not valid(component) then return false end
    return V234.activate_pc_overlay(component)==true
end

function V234.center_pc_overlay_in_head_view()
    if S.pc_overlay_world==true then return true end -- V342: the screen is on its monitor, not on the flat picture
    local widget=S.pc_overlay_widget
    if not valid(widget) or widget.SetPositionInViewport==nil then return false end

    local status={}
    pcall(function() status=vrMouse.getStatus() or {} end)
    local vw=tonumber(status.viewport_x);local vh=tonumber(status.viewport_y)
    local dpi=math.max(0.01,tonumber(status.viewport_scale) or 1.0)

    -- V38.29.17: activation can happen before vrMouse has performed its first
    -- viewport refresh. Query UMG directly instead of giving up and leaving the
    -- OperatingSystem widget at its old left-biased slot position.
    if not vw or not vh or vw<=1 or vh<=1 then
        local viewport=nil;local direct_scale=nil
        pcall(function()
            if WidgetLayoutLibrary~=nil then
                viewport=WidgetLayoutLibrary:GetViewportSize(uevrUtils.get_world())
                direct_scale=WidgetLayoutLibrary:GetViewportScale(uevrUtils.get_world())
            end
        end)
        if viewport~=nil then
            vw=tonumber(viewport.X);vh=tonumber(viewport.Y)
            dpi=math.max(0.01,tonumber(direct_scale) or dpi or 1.0)
        end
    end
    if not vw or not vh or vw<=1 or vh<=1 then
        S.pc_overlay_center_failures=(tonumber(S.pc_overlay_center_failures) or 0)+1
        return false
    end

    local logical_w=vw/dpi;local logical_h=vh/dpi
    local bw=tonumber(S.pc_overlay_base_w);local bh=tonumber(S.pc_overlay_base_h)
    local fit=1.0
    if bw and bh and bw>64 and bh>64 then
        local requested=math.max(1.0,math.min(3.0,tonumber(S.settings.pc_hud_scale) or 2.30))
        fit=math.max(0.10,math.min(requested,(logical_w*0.94)/bw,(logical_h*0.90)/bh))
        -- The root render transform scales the whole viewport slot. If we
        -- also enlarge the slot, the two multipliers compound and clip the PC.
        -- Keep its native layout size; the transformed visual bounds fit.
        if widget.SetDesiredSizeInViewport~=nil then
            pcall(function() widget:SetDesiredSizeInViewport(uevrUtils.vector_2(bw,bh)) end)
        end
        if widget.SetRenderScale~=nil then
            pcall(function() widget:SetRenderScale(uevrUtils.vector_2(
                (S.pc_overlay_original_scale_x or 1.0)*fit,
                (S.pc_overlay_original_scale_y or 1.0)*fit)) end)
        end
        S.pc_overlay_slot_w=bw;S.pc_overlay_slot_h=bh
        -- With a centre render pivot, the scaled visual keeps the slot's
        -- centre. An explicit native-size top-left position avoids ambiguity
        -- in SetAlignmentInViewport after a render transform is applied.
        local px=(logical_w-bw)*0.5;local py=(logical_h-bh)*0.5
        local ok=pcall(function()
            if widget.SetAlignmentInViewport~=nil then
                widget:SetAlignmentInViewport(uevrUtils.vector_2(0,0))
            end
            widget:SetPositionInViewport(uevrUtils.vector_2(px,py),false)
        end)
        if ok then
            S.pc_overlay_centered=true
            S.pc_overlay_center_x=logical_w*0.5;S.pc_overlay_center_y=logical_h*0.5
            S.pc_overlay_center_method="native_slot_scaled_pivot"
            S.pc_overlay_effective_scale=fit
            return true
        end
    end
    -- If a PC has no measurable layout yet, retain the V41 alignment path.
    if widget.SetAlignmentInViewport~=nil then
        local ok=pcall(function()
            widget:SetAlignmentInViewport(uevrUtils.vector_2(0.5,0.5))
            widget:SetPositionInViewport(uevrUtils.vector_2(logical_w*0.5,logical_h*0.5),false)
        end)
        if ok then
            S.pc_overlay_centered=true
            S.pc_overlay_center_x=logical_w*0.5;S.pc_overlay_center_y=logical_h*0.5
            S.pc_overlay_center_method="alignment_fallback"
            S.pc_overlay_effective_scale=1.0
            return true
        end
    end
    S.pc_overlay_center_failures=(tonumber(S.pc_overlay_center_failures) or 0)+1
    return false
end

function V234.activate_pc_overlay(component)
    if not valid(component) then return false end
    if S.pc_overlay_active==true and tostring(S.pc_overlay_component)==tostring(component) and valid(S.pc_overlay_widget) then return true end
    -- V342: on the giant monitor the game may rebuild the screen (database terminals do); it is the same PC
    if S.pc_overlay_active==true and S.pc_overlay_world==true and tostring(S.pc_overlay_component)==tostring(component) then
        local again=nil;pcall(function() again=component:GetUserWidgetObject() end)
        if valid(again) then S.pc_overlay_widget=again;return true end
    end
    if S.pc_overlay_active==true then V234.restore_pc_overlay("computer target changed") end
    local widget=nil;pcall(function() widget=component:GetUserWidgetObject() end)
    if not valid(widget) then S.pc_overlay_failures=(tonumber(S.pc_overlay_failures) or 0)+1;return false end
    -- V342: giant monitor at the PC. The screen stays on the real monitor in the world (the runtime
    -- makes it big there and aims the game's own screen pointer with the right hand); nothing goes
    -- onto the flat picture. Off, or given up for this session: the floating screen below.
    local shared_pc=_G.AbioticFactorVR_V38
    local want_world=type(shared_pc)=="table" and shared_pc.afvr_pc_monitor==true
    if want_world and type(shared_pc.afvr_pc_monitor_ok)=="function" then
        -- only for a real terminal the character is using right now (the runtime asks the game);
        -- any other screen in the world that looks like a PC stays the floating screen
        local asked,yes=pcall(shared_pc.afvr_pc_monitor_ok)
        want_world=asked and yes==true
        if not want_world then log("VR PC OVERLAY: giant monitor not used for this screen (the game does not say you are at a terminal); floating screen") end
    end
    if want_world then
        S.pc_overlay_active=true;S.pc_overlay_component=component;S.pc_overlay_widget=widget
        S.pc_overlay_world=true
        S.pc_overlay_original_scale_x=nil;S.pc_overlay_original_scale_y=nil
        pcall(function() V234.capture_pc_view_rotation_lock(api:get_player_controller(0)) end)
        pcall(V234.enforce_pc_view_rotation_lock)
        S.pc_use_arm_until=0.0
        S.pc_overlay_activations=(tonumber(S.pc_overlay_activations) or 0)+1
        S.pc_cursor_x=nil;S.pc_cursor_y=nil;S.pc_thumb_x=0;S.pc_thumb_y=0
        log("VR PC OVERLAY: giant monitor at the PC | the OperatingSystem widget stays on its monitor | cursor_path=game_screen_pointer_aimed_by_the_menu_pointer | pc_look_locked=hard_control_rotation")
        return true
    end
    local original_scale_x,original_scale_y=1.0,1.0
    local rt=safe_property(widget,"RenderTransform")
    local rts=rt and safe_property(rt,"Scale") or nil
    if rts~=nil then
        original_scale_x=tonumber(safe_property(rts,"X")) or 1.0
        original_scale_y=tonumber(safe_property(rts,"Y")) or 1.0
    end
    local ok=pcall(function()
        if widget.RemoveFromParent~=nil then widget:RemoveFromParent() end
        component:SetWidget(nil)
        widget:AddToViewport(100)
        if widget.SetVisibility~=nil then widget:SetVisibility(0) end
        if widget.SetRenderOpacity~=nil then widget:SetRenderOpacity(1.0) end
        if widget.SetRenderTransformPivot~=nil then widget:SetRenderTransformPivot(uevrUtils.vector_2(0.5,0.5)) end
        if widget.SetRenderScale~=nil then
            widget:SetRenderScale(uevrUtils.vector_2(original_scale_x,original_scale_y))
        end
        -- Read size only once when the PC opens. The viewport may not have
        -- valid dimensions yet; the centering function handles that later.
        local desired=nil
        if widget.ForceLayoutPrepass~=nil then pcall(function() widget:ForceLayoutPrepass() end) end
        pcall(function() desired=widget:GetDesiredSize() end)
        local dw=desired and tonumber(desired.X) or nil
        local dh=desired and tonumber(desired.Y) or nil
        if dw and dh and dw>64 and dh>64 then
            S.pc_overlay_size_source="widget_desired_size"
        else
            local draw=safe_property(component,"DrawSize")
            dw=draw and tonumber(safe_property(draw,"X")) or nil
            dh=draw and tonumber(safe_property(draw,"Y")) or nil
            if dw and dh and dw>64 and dh>64 then
                S.pc_overlay_size_source="component_draw_size"
            else
                dw=nil;dh=nil;S.pc_overlay_size_source="unknown"
            end
        end
        S.pc_overlay_base_w=dw;S.pc_overlay_base_h=dh
    end)
    if not ok then
        pcall(function() component:SetWidget(widget) end)
        S.pc_overlay_failures=(tonumber(S.pc_overlay_failures) or 0)+1
        return false
    end
    S.pc_overlay_active=true;S.pc_overlay_component=component;S.pc_overlay_widget=widget
    S.pc_overlay_original_scale_x=original_scale_x;S.pc_overlay_original_scale_y=original_scale_y
    pcall(function() V234.capture_pc_view_rotation_lock(api:get_player_controller(0)) end)
    pcall(V234.enforce_pc_view_rotation_lock)
    pcall(V234.center_pc_overlay_in_head_view)
    S.pc_use_arm_until=0.0
    S.pc_overlay_activations=(tonumber(S.pc_overlay_activations) or 0)+1
    -- Cursor ownership is the same VR viewport-pointer used by the HUD. PC look
    -- axes are blocked only while this overlay is active so the player/camera
    -- cannot yaw or pitch behind the computer UI.
    S.pc_cursor_x=nil;S.pc_cursor_y=nil;S.pc_thumb_x=0;S.pc_thumb_y=0
    log("VR PC OVERLAY: live OperatingSystem widget moved to shared headset viewport | stereo_source=single_UMG_viewport | pc_hud_scale="..tostring(S.settings.pc_hud_scale).." | size_source="..tostring(S.pc_overlay_size_source).." | base="..tostring(S.pc_overlay_base_w or "unknown").."x"..tostring(S.pc_overlay_base_h or "unknown").." | effective_scale="..tostring(S.pc_overlay_effective_scale).." | slot="..tostring(S.pc_overlay_slot_w or "unknown").."x"..tostring(S.pc_overlay_slot_h or "unknown").." | visual="..tostring((S.pc_overlay_slot_w or 0)*S.pc_overlay_effective_scale).."x"..tostring((S.pc_overlay_slot_h or 0)*S.pc_overlay_effective_scale).." | center_method="..tostring(S.pc_overlay_center_method).." | centered_for_head_view="..tostring(S.pc_overlay_centered==true).." | center="..tostring(S.pc_overlay_center_x or "n/a")..","..tostring(S.pc_overlay_center_y or "n/a").." | cursor_path=shared_VR_viewport_pointer | click_path=shared_menu_LCLICK | pc_look_locked=hard_control_rotation | right_controller_camera_rotation=disabled | world_ray_disabled=true")
    return true
end

-- V38.29.6: PC thumbstick cursor path removed; shared viewport pointer is authoritative.

function V234.pointer_menu_active()
    if S.respawn_window_active then return false, "respawn stick navigation", "inactive" end
    if S.settings.vr_pointer_enabled ~= true then V234.restore_pc_overlay("pointer disabled");return false, "disabled", "inactive" end
    -- V199: Public Page "Menus: point and click with the RIGHT controller" off =
    -- menus are used with the sticks and buttons, as with a gamepad in flat screen
    if _G.AbioticFactorVR_V38.afvr_menu_pointer==false then
        if S.pc_overlay_active then V234.restore_pc_overlay("pointer switched off on the Public Page") end
        return false, "switched off on the Public Page (gamepad menus)", "inactive"
    end
    if not hands.exists() or S.local_pawn == nil then
        V234.restore_pc_overlay("main menu / no gameplay pawn")
        -- V131: the main menu (no hands yet) is pointed at with the right controller too
        local pc0=nil;pcall(function() pc0=api:get_player_controller(0) end)
        local cursor=false;pcall(function() cursor=pc0~=nil and pc0.bShowMouseCursor==true end)
        -- V144: on the MainMenu level the "transition" never ends (it waits for a
        -- pawn that the main menu never has), which left the main menu on the
        -- left stick; there it does not block the pointer
        local on_main_menu=string.find(string.lower(tostring(S.v144_level_name or "")),"mainmenu",1,true)~=nil
        if cursor and (S.transition_active~=true or on_main_menu) then return true, "main menu (VR pointer)", "viewport" end
        return false, "main menu / no gameplay pawn", "inactive"
    end
    local player_controller = api:get_player_controller(0)
    if player_controller == nil then V234.restore_pc_overlay("no player controller");return false, "no player controller", "inactive" end

    local cursor_visible = false
    pcall(function() cursor_visible = player_controller.bShowMouseCursor == true end)
    if cursor_visible then
        -- If Abiotic opened a normal inventory/crafting/storage UI, that native
        -- panel wins even when a physical computer happens to be nearby. This is
        -- what lets X remain a valid chest/interact binding without PC hijacking.
        local pc_allowed = S.pc_overlay_active==true
            or os.clock() <= (tonumber(S.pc_use_arm_until) or 0.0)
        if pc_allowed and S.pc_overlay_active~=true then
            local panel_visible,panel_name=V234.detect_open_cursor_panel()
            if panel_visible then
                local pn=string.lower(tostring(panel_name or ""))
                local normal_panel = string.find(pn,"inventory",1,true)~=nil
                    or string.find(pn,"craft",1,true)~=nil
                    or string.find(pn,"container",1,true)~=nil
                    or string.find(pn,"storage",1,true)~=nil
                    or string.find(pn,"loot",1,true)~=nil
                    or string.find(pn,"journal",1,true)~=nil
                    or string.find(pn,"status",1,true)~=nil
                    or string.find(pn,"vendor",1,true)~=nil
                    or string.find(pn,"workbench",1,true)~=nil
                    or string.find(pn,"pause",1,true)~=nil
                if normal_panel then
                    S.pc_use_arm_until=0.0
                    return true, "game cursor: "..tostring(panel_name), "viewport"
                end
            end
        end
        if pc_allowed then
            local computer = V234.find_nearby_computer_widget()
            if valid(computer) and V234.activate_pc_overlay(computer) then
                return true, "in-world PC (VR pointer)", "pc_viewport"
            end
        end
        if S.pc_overlay_active then V234.restore_pc_overlay("computer no longer active") end
        return true, "game cursor", "viewport"
    end
    if S.pc_overlay_active then V234.restore_pc_overlay("game cursor hidden") end
    local panel_visible, panel_name = V234.detect_open_cursor_panel()
    if panel_visible then return true, "panel self-check: " .. tostring(panel_name), "viewport" end
    return false, "game cursor hidden", "inactive"
end


set_vr_pointer_active = function(active, reason, mode)
    active = active == true and S.settings.vr_pointer_enabled == true
    local desired_mode = "inactive"
    if active then
        if mode=="pc_viewport" then desired_mode="pc_viewport"
        elseif mode=="world_widget" then desired_mode="world_widget"
        else desired_mode="viewport" end
    end
    -- PC and ordinary viewport menus share the same configured pointer hand.
    local hand = S.settings.vr_pointer_hand == 1 and Handed.Left or Handed.Right
    local player_controller = api:get_player_controller(0)
    if active == S.vr_pointer_active and desired_mode == S.vr_pointer_mode then
        S.vr_pointer_menu = tostring(reason or S.vr_pointer_menu or "none")
        if active then V234.guard_pointer_look(player_controller) end
        -- V38.4: one pointer arm per menu-session/mode transition. Re-arming
        -- every 10 Hz caused projection-anchor churn and thousands of stale
        -- projection failures even though the cursor appeared stable.
        if not active and S.vr_pointer_look_guarded then
            V234.release_pointer_look(player_controller)
        end
        return
    end

    if V234.hud_discovery_cache then V234.hud_discovery_cache:reset() end
    if V234.screen_effect_cache then V234.screen_effect_cache:reset() end
    -- A can hold the generic mouse button without the configured trigger
    -- select being down. Release that press on every pointer mode transition.
    if S.vr_pointer_native_mouse_down then
        pcall(function() V234.viewport_mouse_button(false) end)
        S.vr_pointer_native_mouse_down=false
    end

    if S.vr_pointer_mode=="pc_viewport" and desired_mode~="pc_viewport" then
        V234.restore_pc_overlay("pointer mode changed")
    end

    if active then
        S.vr_pointer_active = true
        S.vr_pointer_mode = desired_mode
        S.vr_pointer_menu = tostring(reason or "menu")
        S.vr_pointer_activations = S.vr_pointer_activations + 1
        S.vr_pointer_session_arms = S.vr_pointer_session_arms + 1
        pcall(function() vrMouse.setHand(hand) end)
        V234.guard_pointer_look(player_controller)
        if desired_mode == "pc_viewport" then
            -- PC widget is already in the stereo-safe shared viewport, so use
            -- exactly the normal controller-to-cursor path. Look input remains
            -- guarded for the duration of the pointer session.
            V234.arm_viewport_pointer(player_controller,hand)
            pcall(V234.center_pc_overlay_in_head_view)
        elseif desired_mode == "world_widget" then
            if not V234.arm_world_widget_pointer(player_controller,hand,S.vr_pointer_world_target) then
                S.vr_pointer_mode = "viewport";V234.arm_viewport_pointer(player_controller, hand)
            end
        else
            V234.arm_viewport_pointer(player_controller, hand)
        end
        log("VR POINTER: active for " .. S.vr_pointer_menu
            .. " | hand=" .. (hand == Handed.Left and "LEFT" or "RIGHT")
            .. " | mode=" .. tostring(S.vr_pointer_mode)
            .. " | laser=false"
            .. " | hud_follows_view=" .. tostring(S.settings.hud_follows_view == true))
    else
        if S.vr_pointer_was_select_down then
            pcall(function() vrMouse.pointerRelease() end)
            pcall(function() keyboard.setInput("KeyUp", "LCLICK") end)
        end
        S.vr_pointer_was_select_down = false
        S.vr_pointer_native_mouse_down = false
        if S.a_menu_confirm_down then S.a_menu_confirm_down=false end
        if S.pc_overlay_active then V234.restore_pc_overlay(reason or "pointer inactive") end
        pcall(function() vrMouse.setWorldWidgetTarget(nil) end)
        pcall(function() vrMouse.setWorldWidgetInteraction(false) end)
        pcall(function() vrMouse.enable(false) end)
        S.vr_pointer_active = false
        S.vr_pointer_mode = "inactive"
        S.vr_pointer_world_target = nil
        S.vr_pointer_world_target_name = "none"
        S.vr_pointer_world_next_scan = 0.0
        S.vr_pointer_world_activation_scans = 0
        S.vr_pointer_world_arm_failures = 0
        S.vr_pointer_menu = tostring(reason or "none")
        V234.release_pointer_look(player_controller)
        log("VR POINTER: inactive | reason=" .. S.vr_pointer_menu)
    end
end

-- V228: while a menu is open, what the RIGHT hand holds is put out of sight
-- so the hand is free to point (a rifle in the pointing hand made menus, and
-- the tablet most of all, hard to use). Every part is hidden on its own and
-- gets its own earlier state back, so parts the mod keeps hidden stay hidden.
-- (V227's tablet moved the game's inventory screen itself into the world; the
-- screen then no longer got button presses and could not be closed. Removed.
-- The tablet is now made by placing UEVR's menu picture at the LEFT hand: see
-- libs/abiotic_tablet.lua and the runtime.)
function V234.v228_lower_held(want)
    local L=V234.v228_lowered
    local visual=S.held_visual
    if L and (not want or L.visual~=visual or not valid(L.visual)) then
        V234.v228_lowered=nil
        if valid(L.visual) then
            for _,part in ipairs(L.parts) do
                if valid(part.c) then pcall(function() part.c:SetVisibility(part.was,false) end) end
            end
        end
        L=nil
    end
    if not want or not valid(visual) or S.held_owner_hand=="LEFT" then return end
    if L==nil then
        local parts,queue,index={}, {visual}, 1
        while index<=#queue and index<=48 do
            local c=queue[index];index=index+1
            local was=true
            pcall(function() was=c:IsVisible()==true end)
            parts[#parts+1]={c=c,was=was}
            local kids=safe_property(c,"AttachChildren")
            if kids~=nil then pcall(function() for _,kid in ipairs(kids) do if valid(kid) then queue[#queue+1]=kid end end end) end
        end
        for _,part in ipairs(parts) do pcall(function() part.c:SetVisibility(false,false) end) end
        V234.v228_lowered={visual=visual,parts=parts}
        S.v228_lowers=(S.v228_lowers or 0)+1
        if S.v228_lowers<=6 then log("MENU HANDS: what the RIGHT hand holds is out of sight while the menu is open | parts="..#parts.." | "..tostring(S.held_asset)) end
    else
        -- a repair pass may show it again: hide it again
        local shown=false
        pcall(function() shown=L.visual:IsVisible()==true end)
        if shown then for _,part in ipairs(L.parts) do if valid(part.c) then pcall(function() part.c:SetVisibility(false,false) end) end end end
    end
end

function V234.update_vr_pointer()
    pcall(function()
        local on=(_G.AbioticFactorVR_V38 or {}).afvr_menu_lower~=false
        V234.v228_lower_held(on and S.vr_pointer_active==true and S.transition_active~=true
            and (S.vr_pointer_mode=="viewport" or S.vr_pointer_mode=="pc_viewport"))
    end)
    V234.refresh_respawn_window_state()
    local active, reason, mode = V234.pointer_menu_active()
    -- V38.4: the official jbusfield gameplay reticule has its own RIGHT-hand
    -- tracking. vrMouse projection is needed only while an actual menu cursor
    -- is active, so gameplay produces zero pointer projection work and zero
    -- repeated setReticleTrackingEnabled(false) calls.
    local wants_tracking = active==true
    if wants_tracking ~= (S.vr_pointer_tracking_enabled == true) then
        pcall(function() vrMouse.setReticleTrackingEnabled(wants_tracking) end)
        S.vr_pointer_tracking_enabled = wants_tracking
        if not wants_tracking then S.vr_pointer_idle_tracking_disables = S.vr_pointer_idle_tracking_disables + 1 end
    end
    set_vr_pointer_active(active, reason, mode)
end

function V234.is_menu_pointer_active()
    return S.vr_pointer_active == true
end

function V234.hotbar_candidate_score(widget)
    local text = V234.widget_text(widget) -- V184: read once per HUD pass
    if not text then return -999 end
    local score = 0
    if string.find(text, "hotbar", 1, true) then score = score + 120 end
    if string.find(text, "quickbar", 1, true) then score = score + 120 end
    if string.find(text, "quickslot", 1, true) then score = score + 100 end
    if string.find(text, "actionbar", 1, true) then score = score + 100 end
    if string.find(text, "itembar", 1, true) then score = score + 80 end
    if string.find(text, "hud", 1, true) then score = score + 10 end
    if string.find(text, "slot", 1, true) and not string.find(text, "quickslot", 1, true) then
        score = score - 90
    end
    if string.find(text, "entry", 1, true) then score = score - 60 end
    return score
end

function V234.find_hotbar_widget(widgets)
    local best, best_score = nil, -999
    for _, widget in ipairs(widgets or get_all_user_widgets()) do
        local score = V234.hotbar_candidate_score(widget)
        if score > best_score then
            best = widget
            best_score = score
        end
    end
    -- Require an explicit hotbar/quickbar-style name.  A generic HUD is never
    -- detached automatically.
    if best_score < 80 then return nil, best_score end
    return best, best_score
end

function V234.restore_original_hotbar()
    if valid(S.hotbar_original) and S.hotbar_original_visibility ~= nil then
        pcall(function() S.hotbar_original:SetVisibility(S.hotbar_original_visibility) end)
    end
    if valid(S.hotbar_original) and S.hotbar_original_opacity ~= nil then
        pcall(function() S.hotbar_original:SetRenderOpacity(S.hotbar_original_opacity) end)
    end
end

function V234.restore_widget_to_saved_parent(widget, parent)
    if not valid(widget) then return false end
    if valid(parent) and parent.AddChild ~= nil then
        local ok, result = pcall(function() return parent:AddChild(widget) end)
        if ok and result ~= false then return true end
    end
    local ok = pcall(function()
        if widget.IsInViewport == nil or not widget:IsInViewport() then
            widget:AddToViewport(0)
        end
    end)
    return ok
end

function V234.hand_from_setting(value)
    return tonumber(value) == 2 and Handed.Right or Handed.Left
end

function V234.destroy_left_wrist_hud_anchor()
    if valid(S.left_wrist_hud_anchor) then
        pcall(function() uevrUtils.detachAndDestroyComponent(S.left_wrist_hud_anchor, true, true) end)
    end
    S.left_wrist_hud_anchor = nil
    S.left_wrist_hud_anchor_parent = nil
end

function V234.set_wrist_hud_pose(anchor,hand,bone)
    local ok,err=pcall(function()
        local t=hand:GetBoneTransformByName(uevrUtils.fname_from_string(bone),1)
        if not t then error("editable HUD wrist unavailable") end
        local q=t.Rotation
        local r=uevrUtils.rotatorFromQuat(q.X,q.Y,q.Z,q.W)
        local scale=V234.scale_for_parent({X=1,Y=1,Z=1},hand)
        if not scale then error("HUD parent world scale unavailable") end
        uevrUtils.set_component_relative_transform(anchor,t.Translation,r,scale)
    end)
    if not ok then log("HUD: editable wrist pose failed | "..tostring(err)) end
    return ok
end

function V234.sync_left_wrist_hud_anchor()
    local anchor = S.left_wrist_hud_anchor
    local left = visual_hand_component(Handed.Left)
    if not valid(anchor) or not valid(left) then return false end
    return V234.set_wrist_hud_pose(anchor,left,"l_hand")
end

function V234.ensure_left_wrist_hud_anchor()
    local left = visual_hand_component(Handed.Left)
    if not valid(left) then return nil end
    if valid(S.left_wrist_hud_anchor)
        and safe_address(S.left_wrist_hud_anchor_parent) == safe_address(left) then
        return S.left_wrist_hud_anchor
    end

    V234.destroy_left_wrist_hud_anchor()
    local anchor = nil
    local ok, err = pcall(function()
        anchor = uevrUtils.create_component_of_class(
            "Class /Script/Engine.SceneComponent",
            true,
            uevrUtils.get_transform(),
            false,
            nil,
            "AbioticVR_StableLeftWristHUDAnchor"
        )
        if not valid(anchor) then error("stable LEFT wrist HUD anchor creation failed") end
        mark_component_local_only(anchor)
        local attached = anchor:K2_AttachTo(
            left,
            uevrUtils.fname_from_string("None"),
            0,
            false
        )
        if attached == false then error("stable LEFT wrist HUD anchor attachment failed") end
        if not V234.set_wrist_hud_pose(anchor,left,"l_hand") then error("LEFT wrist pose unavailable") end
        pcall(function() anchor:SetComponentTickEnabled(false) end)
    end)
    if not ok or not valid(anchor) then
        if valid(anchor) then
            pcall(function() uevrUtils.detachAndDestroyComponent(anchor, true, true) end)
        end
        S.left_wrist_hud_anchor_failures = S.left_wrist_hud_anchor_failures + 1
        log("HUD: stable LEFT wrist anchor failed | error=" .. tostring(err))
        return nil
    end
    S.left_wrist_hud_anchor = anchor
    S.left_wrist_hud_anchor_parent = left
    S.left_wrist_hud_anchor_creates = S.left_wrist_hud_anchor_creates + 1
    V234.sync_left_wrist_hud_anchor()
    log("HUD: stable LEFT wrist anchor created | parent=editable_l_hand | unit_world_scale=true | live_watch_parent=false | saved HUD Relative* preserved")
    return anchor
end

function V234.destroy_right_wrist_hud_anchor()
    if valid(S.right_wrist_hud_anchor) then
        pcall(function() uevrUtils.detachAndDestroyComponent(S.right_wrist_hud_anchor, true, true) end)
    end
    S.right_wrist_hud_anchor = nil
    S.right_wrist_hud_anchor_parent = nil
end

function V234.ensure_right_wrist_hud_anchor()
    local right = visual_hand_component(Handed.Right)
    if not valid(right) then return nil end

    S.right_wrist_socket="None"

    if valid(S.right_wrist_hud_anchor)
        and safe_address(S.right_wrist_hud_anchor_parent) == safe_address(right) then
        return S.right_wrist_hud_anchor
    end

    V234.destroy_right_wrist_hud_anchor()
    local anchor = nil
    local ok, err = pcall(function()
        anchor = uevrUtils.create_component_of_class(
            "Class /Script/Engine.SceneComponent",
            true,
            uevrUtils.get_transform(),
            false,
            nil,
            "AbioticVR_StableRightWristHUDAnchor"
        )
        if not valid(anchor) then error("stable RIGHT wrist HUD anchor creation failed") end
        mark_component_local_only(anchor)
        local attached = anchor:K2_AttachTo(
            right,
            uevrUtils.fname_from_string(S.right_wrist_socket),
            0,
            false
        )
        if attached == false then error("stable RIGHT wrist HUD anchor attachment failed") end
        if not V234.set_wrist_hud_pose(anchor,right,"r_hand") then error("RIGHT wrist pose unavailable") end
        pcall(function() anchor:SetComponentTickEnabled(false) end)
    end)
    if not ok or not valid(anchor) then
        if valid(anchor) then
            pcall(function() uevrUtils.detachAndDestroyComponent(anchor, true, true) end)
        end
        S.right_wrist_hud_anchor_failures = S.right_wrist_hud_anchor_failures + 1
        log("HUD: stable RIGHT wrist anchor failed | error=" .. tostring(err))
        return nil
    end
    S.right_wrist_hud_anchor = anchor
    S.right_wrist_hud_anchor_parent = right
    S.right_wrist_hud_anchor_creates = S.right_wrist_hud_anchor_creates + 1
    log("HUD: stable RIGHT wrist anchor created | parent=" .. tostring(S.right_wrist_socket)
        .. " | saved HUD Relative* preserved")
    return anchor
end

function V234.arm_wrist_anchor(hand)
    local visual = visual_hand_component(hand)
    if not valid(visual) then return nil, "" end
    if hand == Handed.Left then
        local stable = V234.ensure_left_wrist_hud_anchor()
        if valid(stable) then return stable, "" end
        return visual, "l_watch"
    end
    local stable = V234.ensure_right_wrist_hud_anchor()
    if valid(stable) then return stable, "" end
    -- Fallback only if stable anchor creation fails.
    return visual, S.right_wrist_socket or "r_hand"
end

function V234.attach_widget_component_to_arm_wrist(component, hand)
    if not valid(component) then return false, nil, "" end
    local anchor, socket = V234.arm_wrist_anchor(hand)
    if not valid(anchor) then return false, nil, socket end
    local current_parent = safe_property(component, "AttachParent")
    if safe_address(current_parent) == safe_address(anchor) then
        return true, anchor, socket
    end
    local attached = false
    local ok = pcall(function()
        attached = component:K2_AttachTo(
            anchor,
            uevrUtils.fname_from_string(socket),
            0,
            false
        )
    end)
    return ok and attached ~= false, anchor, socket
end

function V234.hud_opacity_value()
    return math.max(0.15, math.min(1.0, tonumber(S.settings.hud_opacity) or 0.65))
end

function V234.physical_watch_user_widget()
    if not valid(S.watch_widget) or S.watch_widget.GetUserWidgetObject == nil then return nil end
    local user_widget = nil
    pcall(function() user_widget = S.watch_widget:GetUserWidgetObject() end)
    return valid(user_widget) and user_widget or nil
end

-- V184: the addresses of the widgets we moved to the wrists, gathered once
-- (this was up to 24 engine calls for every widget asked about)
function V234.detached_wrist_addresses()
    local set = {}
    if valid(S.hotbar_widget) then
        local a = safe_address(S.hotbar_widget)
        if a ~= nil then set[a] = true end
    end
    for _, layer in pairs(S.wrist_layers) do
        if layer ~= nil and valid(layer.widget) then
            local a = safe_address(layer.widget)
            if a ~= nil then set[a] = true end
        end
    end
    return set
end
function V234.is_detached_wrist_widget(candidate)
    -- a loop over many widgets sets detached_set_now for its own duration
    local set = V234.detached_set_now
    if set == nil then
        if not valid(candidate) then return false end
        set = V234.detached_wrist_addresses()
    end
    local address = V234.widget_address(candidate)
    return address ~= nil and set[address] == true
end

local function apply_menu_hud_opacity()
    local opacity = V234.hud_opacity_value()
    -- Opacity 1.0 is the default and requires no tracking. V23 previously
    -- enumerated every top-level widget twice per second just to reapply 1.0.
    if opacity >= 0.999 then
        if next(S.menu_hud_original_opacity) ~= nil then
            restore_menu_hud_opacity()
        else
            S.menu_hud_count = 0
        end
        return
    end
    local watch_face = V234.physical_watch_user_widget()
    local watch_address = valid(watch_face) and safe_address(watch_face) or nil
    local active_count = 0
    for address, entry in pairs(S.menu_hud_original_opacity) do
        if entry == nil or not valid(entry.widget) then
            S.menu_hud_original_opacity[address] = nil
            S.menu_hud_logged[address] = nil
        end
    end
    for _, user_widget in ipairs(get_top_level_user_widgets()) do
        if valid(user_widget)
            and safe_address(user_widget) ~= watch_address
            and not V234.is_detached_wrist_widget(user_widget) then
            local address = safe_address(user_widget)
            if address ~= nil then
                if S.menu_hud_original_opacity[address] == nil then
                    local original = 1.0
                    pcall(function() original = user_widget:GetRenderOpacity() end)
                    S.menu_hud_original_opacity[address] = {
                        widget = user_widget,
                        opacity = original
                    }
                end
                pcall(function() user_widget:SetRenderOpacity(opacity) end)
                active_count = active_count + 1
                if not S.menu_hud_logged[address] then
                    S.menu_hud_logged[address] = true
                    log("HUD OPACITY: top-level menu/HUD included | widget="
                        .. tostring(safe_full_name(user_widget))
                        .. " | physical_watch=false")
                end
            end
        end
    end
    S.menu_hud_count = active_count
end

restore_menu_hud_opacity = function()
    for _, entry in pairs(S.menu_hud_original_opacity) do
        if entry ~= nil and valid(entry.widget) then
            pcall(function() entry.widget:SetRenderOpacity(entry.opacity or 1.0) end)
        end
    end
    S.menu_hud_original_opacity = {}
    S.menu_hud_count = 0
    S.menu_hud_logged = {}
end

local function apply_vr_hud_opacity()
    local opacity = V234.hud_opacity_value()
    if valid(S.hotbar_widget) then
        pcall(function() S.hotbar_widget:SetRenderOpacity(opacity) end)
    end
    for _, layer in pairs(S.wrist_layers) do
        if layer ~= nil and valid(layer.widget) then
            pcall(function() layer.widget:SetRenderOpacity(opacity) end)
        end
    end
end

destroy_wrist_hotbar = function(restore_to_viewport)
    local original = S.hotbar_original
    if valid(S.hotbar_component) then
        -- Release the live UUserWidget before destroying our world component.
        pcall(function() S.hotbar_component:SetWidget(nil) end)
        pcall(function() uevrUtils.detachAndDestroyComponent(S.hotbar_component, true, true) end)
    end
    if restore_to_viewport ~= false and valid(original) then
        V234.restore_original_hotbar()
        -- Prefer the original HUD panel. AddToViewport is only a fallback if
        -- the original parent cannot accept the child at runtime.
        V234.restore_widget_to_saved_parent(original, S.hotbar_original_parent)
    end
    S.hotbar_original = nil
    S.hotbar_original_visibility = nil
    S.hotbar_widget = nil
    S.hotbar_component = nil
    S.hotbar_class_name = nil
    S.hotbar_original_parent = nil
    S.hotbar_original_opacity = nil
    S.hotbar_live_instance = false
end

local function apply_wrist_hotbar_transform()
    if not valid(S.hotbar_component) then return end
    local hand = V234.hand_from_setting(S.settings.hotbar_hand)
    local attached = V234.attach_widget_component_to_arm_wrist(S.hotbar_component, hand)
    if not attached then return end
    local key=safe_address(S.hotbar_component)
    local setup=S.hotbar_render_key~=key
    local ok=pcall(function()
        local scale=S.settings.hotbar_scale or 0.05
        V234.transform_guard.apply(S.hotbar_component,S.settings.hotbar_location,S.settings.hotbar_rotation,
            {X=scale,Y=scale,Z=scale},safe_property,{
            location=uevrUtils.set_component_relative_location,rotation=uevrUtils.set_component_relative_rotation,scale=uevrUtils.set_component_relative_scale})
        if setup then
            S.hotbar_component:SetComponentTickEnabled(true)
            S.hotbar_component:SetWidgetSpace(0)
            S.hotbar_component:SetTwoSided(true)
            S.hotbar_component:SetManuallyRedraw(false)
            S.hotbar_component:SetTickWhenOffscreen(false)
            S.hotbar_component:SetDrawAtDesiredSize(false)
            S.hotbar_component:SetDrawSize(uevrUtils.vector_2(1400,420))
            S.hotbar_component:RequestRedraw()
        end
    end)
    if ok and setup then S.hotbar_render_key=key;apply_vr_hud_opacity() end
    V234.repair_local_render_state(S.hotbar_component,"HOTBAR wrist HUD",true)
end

function V234.create_wrist_hotbar(original)
    if not valid(original) or not hands.exists() then return false end
    local hotbar_hand = V234.hand_from_setting(S.settings.hotbar_hand)
    local wrist_anchor, wrist_socket = V234.arm_wrist_anchor(hotbar_hand)
    if not valid(wrist_anchor) then return false end
    local class = nil
    pcall(function() class = original:get_class() end)
    if class == nil or WidgetBlueprintLibrary == nil then return false end
    local component = nil
    pcall(function() S.hotbar_original_visibility = original:GetVisibility() end)
    if S.hotbar_original_visibility == nil then
        S.hotbar_original_visibility = safe_property(original, "Visibility") or 0
    end
    pcall(function() S.hotbar_original_opacity = original:GetRenderOpacity() end)
    if S.hotbar_original_opacity == nil then
        S.hotbar_original_opacity = safe_property(original, "RenderOpacity") or 1.0
    end
    pcall(function() S.hotbar_original_parent = original:GetParent() end)
    if S.hotbar_original_parent == nil then
        S.hotbar_original_parent = safe_property(original, "Parent")
    end

    -- W_PlayerHUD_Hotbar is nested inside W_PlayerHUD_Main. RemoveFromViewport
    -- alone does not reliably release a nested UUserWidget from that tree. V4
    -- therefore created a valid WidgetComponent that could still render blank.
    -- RemoveFromParent gives the *same live instance* one clear presentation
    -- owner before the wrist component receives it.
    local detached = pcall(function()
        if original.RemoveFromParent ~= nil then original:RemoveFromParent() end
    end)
    if not detached then
        log("HUD: failed to detach LIVE HOTBAR from W_PlayerHUD_Main; flat HUD left intact")
        S.hotbar_original_parent = nil
        return false
    end

    local ok = pcall(function()
        component = uevrUtils.createWidgetComponent(original, {
            removeFromViewport = false,
            twoSided = true,
            drawSize = uevrUtils.vector_2(1400, 420),
            tag = "AbioticVR_WristHotbar"
        })
    end)
    if not ok or not valid(component) then return false end
    pcall(function()
        if component.SetIsReplicated ~= nil then component:SetIsReplicated(false) end
    end)
    local attached = false
    ok = pcall(function()
        attached = component:K2_AttachTo(
            wrist_anchor,
            uevrUtils.fname_from_string(wrist_socket),
            0,
            false
        )
    end)
    if not ok or attached == false then
        -- Do not strand the game's live hotbar outside the viewport if the
        -- wrist attachment itself fails.
        pcall(function() component:SetWidget(nil) end)
        pcall(function() uevrUtils.detachAndDestroyComponent(component, true, true) end)
        V234.restore_widget_to_saved_parent(original, S.hotbar_original_parent)
        pcall(function() original:SetVisibility(S.hotbar_original_visibility or 0) end)
        pcall(function() original:SetRenderOpacity(S.hotbar_original_opacity or 1.0) end)
        S.hotbar_original_visibility = nil
        S.hotbar_original_parent = nil
        S.hotbar_original_opacity = nil
        return false
    end

    S.hotbar_original = original
    S.hotbar_widget = original
    S.hotbar_component = component
    S.hotbar_live_instance = true
    -- Keep the live widget visible to its WidgetComponent. It is already
    -- removed from the flat viewport, so collapsing it would blank the wrist.
    pcall(function() original:SetVisibility(0) end)
    pcall(function() original:SetTickWhenOffscreen(true) end)
    pcall(function() original:set_property("bTickWhenOffscreen", true) end)
    pcall(function() original:SetRenderOpacity(V234.hud_opacity_value()) end)
    pcall(function() component:SetVisibility(true, true) end)
    pcall(function() component:SetHiddenInGame(false, true) end)
    pcall(function() component:SetRenderInMainPass(true) end)
    pcall(function() component:SetTwoSided(true) end)
    pcall(function()
        if component.SetWindowFocusable ~= nil then component:SetWindowFocusable(true) end
        if component.InitWidget ~= nil then component:InitWidget() end
    end)
    pcall(function() component:SetPivot(uevrUtils.vector_2(0.5, 0.5)) end)
    apply_wrist_hotbar_transform()
    local class_name = safe_full_name(class)
    S.hotbar_class_name = class_name
    log("HUD: LIVE HOTBAR mounted to " .. (hotbar_hand == Handed.Left and "LEFT" or "RIGHT") .. " arm/wrist anchor"
        .. " | anchor=" .. ((hotbar_hand == Handed.Left and valid(S.left_wrist_hud_anchor)) and "StableLeftWristHUDAnchor" or tostring(wrist_socket))
        .. " | class=" .. tostring(class_name) .. " | live_instance=true"
        .. " | rel=" .. string.format("%.3f,%.3f,%.3f", S.settings.hotbar_location.X, S.settings.hotbar_location.Y, S.settings.hotbar_location.Z)
        .. " | rot=" .. string.format("%.1f,%.1f,%.1f", S.settings.hotbar_rotation.Pitch, S.settings.hotbar_rotation.Yaw, S.settings.hotbar_rotation.Roll)
        .. " | scale=" .. tostring(S.settings.hotbar_scale))
    return true
end

local function update_wrist_hotbar(widgets)
    if not S.settings.floating_hotbar or S.settings.hide_hotbar == true then
        if S.hotbar_component ~= nil then destroy_wrist_hotbar() end
        return
    end
    local selected_hand = V234.hand_from_setting(S.settings.hotbar_hand)
    local expected_anchor = V234.arm_wrist_anchor(selected_hand)
    local attached_to_current_wrist = valid(expected_anchor) and valid(S.hotbar_component)
        and safe_address(safe_property(S.hotbar_component, "AttachParent")) == safe_address(expected_anchor)
    if valid(S.hotbar_component) and valid(S.hotbar_original) and attached_to_current_wrist then
        -- This is the live game hotbar; it must stay Visible for the
        -- WidgetComponent even though it is no longer in the flat viewport.
        pcall(function() S.hotbar_original:SetVisibility(0) end)
        apply_wrist_hotbar_transform()
        return
    end
    if S.hotbar_component ~= nil or S.hotbar_original ~= nil then destroy_wrist_hotbar() end
    if not valid(expected_anchor) then return end
    local candidate, score = V234.find_hotbar_widget(widgets)
    if candidate ~= nil then
        if not V234.create_wrist_hotbar(candidate) and not S.hotbar_scan_reported then
            S.hotbar_scan_reported = true
            log("HUD: hotbar candidate found but wrist WidgetComponent creation failed; flat HUD left intact")
        end
    elseif not S.hotbar_scan_reported then
        S.hotbar_scan_reported = true
        log("HUD: no high-confidence hotbar UserWidget found yet (best_score=" .. tostring(score)
            .. "); flat HUD left untouched. Use 'Write HUD widget list' after gameplay HUD appears.")
    end
end

-- Gameplay HUD indicators deliberately use only high-confidence separate
-- UUserWidgets. The generic W_PlayerHUD_Main and every full-screen menu remain
-- head-following; only the selected live child widget moves to an arm/wrist.
local function wrist_layer_spec(kind)
    -- V38.28.2 public rule: W_CookingPrompt is never detached from the native head HUD.
    if kind == "cooking" then return nil end
    local definition = HUD_LAYER_DEFINITIONS[kind]
    if definition == nil then return nil end
    return {
        enabled = S.settings["floating_" .. kind] == true
            and S.settings["hide_" .. kind] ~= true,
        hand = V234.hand_from_setting(S.settings[kind .. "_hand"]),
        location = S.settings[kind .. "_location"],
        rotation = S.settings[kind .. "_rotation"],
        scale = S.settings[kind .. "_scale"],
        draw_size = uevrUtils.vector_2(definition.draw_width, definition.draw_height),
        label = definition.label
    }
end

function V234.wrist_preview_spec(kind)
    if kind == "hotbar" then
        return {
            enabled = S.settings.floating_hotbar == true
                and S.settings.hide_hotbar ~= true,
            hand = V234.hand_from_setting(S.settings.hotbar_hand),
            location = S.settings.hotbar_location,
            rotation = S.settings.hotbar_rotation,
            scale = S.settings.hotbar_scale,
            draw_width = 1400,
            draw_height = 420,
            label = "WRIST HOTBAR"
        }
    end
    local spec = wrist_layer_spec(kind)
    local definition = HUD_LAYER_DEFINITIONS[kind]
    if spec == nil or definition == nil then return nil end
    spec.draw_width = definition.draw_width
    spec.draw_height = definition.draw_height
    return spec
end

-- Event-only widgets can be collapsed or empty until Abiotic triggers them.
-- These local-only cube edges show the saved panel bounds without touching the
-- live UUserWidget. They update only from ConfigUI edits/toggle/lifecycle, so
-- adjustment mode adds no HUD enumeration, visibility polling or frame tick.
-- Material-only A/B test: keeps skeleton, attachment and all tracking intact.
-- It deliberately bypasses the copied first-person material's vertex effects.
function V234.inspect_alignment_material(material, label, log, full_name)
local function read(object, name)
    return pcall(function() return object[name] end)
end

    for _, kind in ipairs({"ScalarParameterValues", "VectorParameterValues", "TextureParameterValues"}) do
        local ok, values = read(material, kind)
        local prefix = "ALIGNMENT ARRAY: " .. label .. " | " .. kind
        if not ok then
            log(prefix .. " | read_error=" .. tostring(values))
        elseif values == nil then
            log(prefix .. " | unavailable")
        else
            local count_ok, count = pcall(function() return #values end)
            if not count_ok then
                log(prefix .. " | count_error=" .. tostring(count))
            else
                log(prefix .. " | count=" .. tostring(count))
                for i = 1, math.min(count, 128) do
                    local entry_ok, err = pcall(function()
                        local value = values[i]
                        local info_ok, info = read(value, "ParameterInfo")
                        local name_ok, name = false, nil
                        if info_ok and info ~= nil then name_ok, name = read(info, "Name") end
                        if not name_ok or name == nil then name_ok, name = read(value, "ParameterName") end
                        if not name_ok or name == nil then error("parameter name unavailable") end
                        local text_name = tostring(name)
                        pcall(function() text_name = name:to_string() end)
                        local value_ok, parameter = read(value, "ParameterValue")
                        if not value_ok then error(parameter) end
                        local text_value = tostring(parameter)
                        if kind == "TextureParameterValues" then text_value = full_name(parameter)
                        elseif kind == "VectorParameterValues" and parameter ~= nil then
                            text_value = tostring(parameter.R) .. "," .. tostring(parameter.G) .. ","
                                .. tostring(parameter.B) .. "," .. tostring(parameter.A)
                        end
                        log("ALIGNMENT PARAM: " .. label .. " | " .. kind .. " | " .. text_name .. "=" .. text_value)
                    end)
                    if not entry_ok then log(prefix .. " | entry=" .. i .. " | error=" .. tostring(err)) end
                end
            end
        end
    end
    -- Reveal relevant reflected field names even when value conversion fails.
    -- Do not traverse referenced assets or execute material functions.
    local ok, err = pcall(function()
        local class = material:get_class()
        local depth, visited = 0, 0
        while class ~= nil and depth < 8 and visited < 256 do
            local property = class:get_child_properties()
            while property ~= nil and visited < 256 do
                visited = visited + 1
                local name = property:get_fname():to_string()
                local lower = string.lower(name)
                if lower:find("param", 1, true) or lower:find("offset", 1, true)
                    or lower:find("fov", 1, true) or lower:find("panini", 1, true) then
                    log("ALIGNMENT FIELD: " .. label .. " | " .. name .. " | " .. property:get_class():get_name())
                end
                property = property:get_next()
            end
            class = class:get_super_struct()
            depth = depth + 1
        end
    end)
    if not ok then log("ALIGNMENT FIELDS: " .. label .. " | error=" .. tostring(err)) end
end


function V234.audit_alignment_materials(component,label)
    if S.material_audit_enabled~=true then return end
    if not valid(component) then return end
    V234.material_audit_seen=V234.material_audit_seen or {}
    local ok,err=pcall(function()
        local materials=component:GetMaterials()
        for slot=1,#materials do
            local material=materials[slot]
            local depth=0
            while valid(material) and depth<8 do
                local key=safe_address(material)
                if V234.material_audit_seen[key] then break end
                V234.material_audit_seen[key]=true
                log("ALIGNMENT MATERIAL: "..label.." | slot="..tostring(slot-1).." | depth="..depth.." | "..safe_full_name(material))
                V234.inspect_alignment_material(material,
                    label.." slot="..tostring(slot-1).." depth="..depth,log,safe_full_name)
                material=safe_property(material,"Parent")
                depth=depth+1
            end
        end
    end)
    if not ok then log("ALIGNMENT AUDIT ERROR: "..label.." | "..tostring(err)) end
end

function V234.hand_color_surface(mesh,slot,original,fallback)
    -- The UI pass-through parent used in V63 is not assumed to support skinning.
    -- Use an existing third-person material, with reflected usage and binding
    -- checks, without changing any accepted geometry or controller transforms.
    local material,reason=nil,"user_selected_plain_geometry"
    if not S.plain_aligned_surfaces then material,reason=V234.world_surface:apply(mesh,slot,original) end
    if material then return material end
    log("ALIGNED SURFACE: slot="..tostring(slot).." | plain_geometry_fallback | reason="..tostring(reason))
    local base=nil
    pcall(function() base=uevrUtils.find_required_object("Material /Engine/BasicShapes/BasicShapeMaterial.BasicShapeMaterial") end)
    return valid(base) and base or nil
end

-- V93: keep_held leaves the item in the hand exactly as it is. The re-skin
-- rebuilds every surface from the materials remembered when the item was
-- first shown. For a held item those can be gone by then (the game replaces
-- them when worn gear changes), which gave a plain untextured weapon until it
-- was switched. Its current surfaces belong to our own copy and stay valid.
function V234.refresh_aligned_surfaces(keep_held)
    for _,cache in pairs(S.hand_material_probe_cache or {}) do cache.colour={} end
    if S.watch_material_cache then S.watch_material_cache.colour={};S.watch_material_cache.aligned=nil end
    if keep_held then
        if next(S.held_material_cache or {})~=nil then
            S.v93_held_surfaces_kept=(S.v93_held_surfaces_kept or 0)+1
            log("HELD SURFACE: kept as it is while hands and watch are re-skinned for new gear | times="..tostring(S.v93_held_surfaces_kept))
        end
    else
        for _,cache in pairs(S.held_material_cache or {}) do cache.colour={};cache.aligned=nil end
    end
    V234.apply_hand_material_probe()
end

function V234.apply_hand_material_probe()
    S.hand_material_probe_cache=S.hand_material_probe_cache or {}
    local base=nil
    if S.hand_material_probe_enabled then
        pcall(function() base=uevrUtils.find_required_object("Material /Engine/BasicShapes/BasicShapeMaterial.BasicShapeMaterial") end)
        if not valid(base) then log("HAND MATERIAL TEST: basic material unavailable");return false end
    end
    for hand=Handed.Left,Handed.Right do
        local mesh=S.raw_tracking_components[hand]
        if valid(mesh) then
            local cache=S.hand_material_probe_cache[hand]
            local key=safe_address(mesh)
            if S.hand_material_probe_enabled and (not cache or cache.component~=key) then
                V234.audit_alignment_materials(mesh,hand==Handed.Left and "LEFT HAND" or "RIGHT HAND")
                local ok,materials=pcall(function() return mesh:GetMaterials() end)
                if ok and materials then
                    cache={component=key,materials={}}
                    for i=1,#materials do cache.materials[i]=materials[i] end
                    S.hand_material_probe_cache[hand]=cache
                    for i,material in ipairs(cache.materials) do
                        log("HAND MATERIAL TEST: original | hand="..tostring(hand).." | slot="..tostring(i-1).." | "..safe_full_name(material))
                    end
                end
            end
            if cache and cache.component==key then
                -- The temporary unmasked material must not introduce shadow or
                -- collision work on the synthetic presentation meshes.
                pcall(function() mesh:SetCastShadow(false) end)
                pcall(function() mesh:SetCollisionEnabled(0,false) end)
                pcall(function() mesh:SetGenerateOverlapEvents(false) end)
                cache.colour=cache.colour or {}
                for i,material in ipairs(cache.materials) do
                    if S.hand_material_probe_enabled and not cache.colour[i] then
                        cache.colour[i]=V234.hand_color_surface and V234.hand_color_surface(mesh,i-1,material) or base
                    end
                    pcall(function() mesh:SetMaterial(i-1,S.hand_material_probe_enabled and cache.colour[i] or material) end)
                end
                log("HAND MATERIAL TEST: "..(S.hand_material_probe_enabled and "ALIGNED COLOUR" or "ORIGINAL").." | hand="..tostring(hand).." | slots="..tostring(#cache.materials))
                if not S.hand_material_probe_enabled then S.hand_material_probe_cache[hand]=nil end
            end
        end
    end
    V234.apply_watch_material_baseline()
    V234.apply_weapon_material_baseline(S.held_visual)
    return true
end

function V234.destroy_wrist_preview_frame(kind)
    local frame = S.wrist_preview_frames[kind]
    if frame == nil then return end
    for _, edge in ipairs(frame.edges or {}) do
        if valid(edge) then
            pcall(function() uevrUtils.detachAndDestroyComponent(edge, true, true) end)
        end
    end
    if valid(frame.anchor) then
        pcall(function() uevrUtils.detachAndDestroyComponent(frame.anchor, true, true) end)
    end
    S.wrist_preview_frames[kind] = nil
end

function V234.destroy_wrist_preview_outlines()
    for kind in pairs(S.wrist_preview_frames) do
        V234.destroy_wrist_preview_frame(kind)
    end
    S.wrist_preview_frames = {}
    S.wrist_preview_material = nil
end

function V234.create_wrist_preview_frame(kind)
    local spec = V234.wrist_preview_spec(kind)
    if spec == nil or not spec.enabled or not hands.exists() then return false end
    V234.destroy_wrist_preview_frame(kind)
    local wrist_anchor, wrist_socket = V234.arm_wrist_anchor(spec.hand)
    if not valid(wrist_anchor) then return false end
    local frame = { anchor = nil, edges = {}, hand = spec.hand }
    local ok, err = pcall(function()
        frame.anchor = uevrUtils.create_component_of_class(
            "Class /Script/Engine.SceneComponent",
            true,
            uevrUtils.get_transform(),
            false,
            nil,
            "AbioticVR_WristPreview_" .. kind
        )
        if not valid(frame.anchor) then error("preview anchor creation failed") end
        mark_component_local_only(frame.anchor)
        local attached = frame.anchor:K2_AttachTo(
            wrist_anchor,
            uevrUtils.fname_from_string(wrist_socket),
            0,
            false
        )
        if attached == false then error("preview wrist attachment failed") end
        for index = 1, 4 do
            local edge = uevrUtils.createStaticMeshComponent(
                "StaticMesh /Engine/BasicShapes/Cube.Cube",
                { visible = true, collisionEnabled = false, tag = "AbioticVR_WristPreviewEdge_" .. kind .. "_" .. tostring(index) }
            )
            if not valid(edge) then error("preview edge creation failed") end
            mark_component_local_only(edge)
            pcall(function() edge:SetCollisionEnabled(0, false) end)
            pcall(function() edge:SetGenerateOverlapEvents(false) end)
            pcall(function() edge:SetCastShadow(false) end)
            pcall(function() edge:SetComponentTickEnabled(false) end)
            if edge:K2_AttachTo(frame.anchor, uevrUtils.fname_from_string("None"), 0, false) == false then
                error("preview edge attachment failed")
            end
            if valid(S.wrist_preview_material) then
                edge:SetMaterial(0, S.wrist_preview_material)
            else
                local base = uevrUtils.find_required_object(
                    "Material /Engine/EngineMaterials/EmissiveMeshMaterial.EmissiveMeshMaterial"
                )
                if valid(base) then
                    edge:SetMaterial(0, base)
                    local dynamic = edge:CreateDynamicMaterialInstance(0, base, "AbioticVR_WristPreviewMaterial")
                    if valid(dynamic) then
                        local cyan = uevrUtils.color_from_rgba(0.0, 7.0, 9.0, 1.0)
                        dynamic:SetVectorParameterValue("Color", cyan)
                        dynamic:SetVectorParameterValue("BaseColor", cyan)
                        dynamic:SetVectorParameterValue("EmissiveColor", cyan)
                        dynamic:SetVectorParameterValue("TintColorAndOpacity", cyan)
                        pcall(function() dynamic:SetScalarParameterValue("EmissiveStrength", 20.0) end)
                        S.wrist_preview_material = dynamic
                    end
                end
            end
            table.insert(frame.edges, edge)
        end
    end)
    if not ok then
        S.wrist_preview_frames[kind] = frame
        V234.destroy_wrist_preview_frame(kind)
        S.wrist_preview_failures = S.wrist_preview_failures + 1
        log("HUD PREVIEW: failed to create " .. tostring(kind) .. " outline | error=" .. tostring(err))
        return false
    end
    S.wrist_preview_frames[kind] = frame
    S.wrist_preview_creations = S.wrist_preview_creations + 1
    return V234.update_wrist_preview_frame(kind)
end

function V234.update_wrist_preview_frame(kind)
    if S.settings.wrist_preview_enabled[kind] ~= true or not hands.exists() then
        V234.destroy_wrist_preview_frame(kind)
        return false
    end
    local spec = V234.wrist_preview_spec(kind)
    if spec == nil or not spec.enabled then
        V234.destroy_wrist_preview_frame(kind)
        return false
    end
    local frame = S.wrist_preview_frames[kind]
    if frame == nil or not valid(frame.anchor) or #(frame.edges or {}) ~= 4 then
        return V234.create_wrist_preview_frame(kind)
    end
    local wrist_anchor, wrist_socket = V234.arm_wrist_anchor(spec.hand)
    if not valid(wrist_anchor) then return false end
    local ok = pcall(function()
        if frame.anchor:K2_AttachTo(wrist_anchor, uevrUtils.fname_from_string(wrist_socket), 0, false) == false then
            error("preview reattachment failed")
        end
        frame.hand = spec.hand
        uevrUtils.set_component_relative_location(frame.anchor, spec.location)
        uevrUtils.set_component_relative_rotation(frame.anchor, spec.rotation)
        uevrUtils.set_component_relative_scale(frame.anchor, { X = spec.scale, Y = spec.scale, Z = spec.scale })
        local width = spec.draw_width
        local height = spec.draw_height
        -- V150: the box fits what the panel actually shows (the widget's own
        -- desired size), not the whole drawing canvas (much bigger for small icons)
        local live = (kind == "hotbar") and S.hotbar_widget or (S.wrist_layers[kind] and S.wrist_layers[kind].widget)
        if valid(live) then
            local ok_size, size = pcall(function() return live:GetDesiredSize() end)
            local w = ok_size and size and tonumber(size.X) or nil
            local h = ok_size and size and tonumber(size.Y) or nil
            if w and h and w > 8 and h > 8 then
                width = math.min(width, w + 24)
                height = math.min(height, h + 24)
                S.wrist_preview_fit = S.wrist_preview_fit or {}
                if S.wrist_preview_fit[kind] ~= string.format("%.0fx%.0f", width, height) then
                    S.wrist_preview_fit[kind] = string.format("%.0fx%.0f", width, height)
                    log("HUD PREVIEW: " .. tostring(kind) .. " outline fitted to the panel | " .. S.wrist_preview_fit[kind]
                        .. " (canvas " .. tostring(spec.draw_width) .. "x" .. tostring(spec.draw_height) .. ")")
                end
            end
        end
        local thickness = math.min(4.0, math.max(0.04, 0.002 / math.max(spec.scale, 0.0001)))
        local depth = math.max(0.02, thickness * 0.5)
        local transforms = {
            { location = { X = 1.0, Y = 0.0, Z = height * 0.5 }, scale = { X = depth, Y = width / 100.0, Z = thickness } },
            { location = { X = 1.0, Y = 0.0, Z = -height * 0.5 }, scale = { X = depth, Y = width / 100.0, Z = thickness } },
            { location = { X = 1.0, Y = width * 0.5, Z = 0.0 }, scale = { X = depth, Y = thickness, Z = height / 100.0 } },
            { location = { X = 1.0, Y = -width * 0.5, Z = 0.0 }, scale = { X = depth, Y = thickness, Z = height / 100.0 } }
        }
        for index, edge in ipairs(frame.edges) do
            if not valid(edge) then error("preview edge became invalid") end
            uevrUtils.set_component_relative_location(edge, transforms[index].location)
            uevrUtils.set_component_relative_rotation(edge, { Pitch = 0.0, Yaw = 0.0, Roll = 0.0 })
            uevrUtils.set_component_relative_scale(edge, transforms[index].scale)
            force_local_render_state(edge, "wrist preview " .. kind, true)
        end
    end)
    if not ok then
        V234.destroy_wrist_preview_frame(kind)
        S.wrist_preview_failures = S.wrist_preview_failures + 1
        return false
    end
    return true
end

function V234.update_wrist_preview_outlines()
    if not hands.exists() then
        V234.destroy_wrist_preview_outlines()
        return false
    end
    V234.update_wrist_preview_frame("hotbar")
    for _, kind in ipairs(HUD_LAYER_ORDER) do
        V234.update_wrist_preview_frame(kind)
    end
    return true
end

function V234.set_wrist_preview_enabled(kind, value)
    if S.settings.wrist_preview_enabled[kind] == nil then return false end
    S.settings.wrist_preview_enabled[kind] = value == true
    V234.update_wrist_preview_frame(kind)
    log("HUD PREVIEW: " .. tostring(kind) .. " outline "
        .. (S.settings.wrist_preview_enabled[kind] and "enabled" or "disabled")
        .. " | widget_scans_added=0 | recurring_checks_added=0")
    return true
end

function V234.disable_all_wrist_previews()
    for kind in pairs(S.settings.wrist_preview_enabled) do
        S.settings.wrist_preview_enabled[kind] = false
        configui.setValue("afjb_v3112_" .. kind .. "_preview", false, true)
    end
    configui.setValue("afjb_quick_preview_hotbar_v3112", false, true)
    configui.setValue("afjb_quick_preview_body_v3112", false, true)
    configui.setValue("afjb_quick_preview_temperature_v3112", false, true)
    configui.setValue("afjb_quick_preview_ammo_v3112", false, true)
    V234.destroy_wrist_preview_outlines()
end

-- V38.28.3 native cooking/pot display -----------------------------------------
-- W_CookingPrompt stays exactly where Abiotic owns it. We scale only its UMG
-- render transform and never RemoveFromParent/create a WidgetComponent.
function V234.restore_native_cooking_scale()
    local w=S.native_cooking_widget;local o=S.native_cooking_original_scale
    if valid(w) and type(o)=="table" and w.SetRenderScale~=nil then
        pcall(function() w:SetRenderScale(uevrUtils.vector_2(o.X,o.Y)) end)
    end
    S.native_cooking_widget=nil;S.native_cooking_original_scale=nil
end

function V234.update_native_cooking_scale(widgets)
    if not valid(S.native_cooking_widget) then
        S.native_cooking_widget=nil;S.native_cooking_original_scale=nil
        local best=nil
        if widgets~=nil and #widgets>0 then
            -- V184: text first (one memo read), the wrist check only for a match
            for _,w in ipairs(widgets) do
                local text=V234.widget_text(w)
                if text and string.find(text,"w_cookingprompt",1,true) and not V234.is_detached_wrist_widget(w) then best=w;break end
            end
        end
        if best~=nil then
            local t=safe_property(best,"RenderTransform");local sc=t and safe_property(t,"Scale") or nil
            S.native_cooking_original_scale={X=tonumber(sc and safe_property(sc,"X")) or 1.0,Y=tonumber(sc and safe_property(sc,"Y")) or 1.0}
            S.native_cooking_widget=best
            log("COOKING HUD: cached native W_CookingPrompt; parent/position remain game-owned | scale_multiplier="..tostring(S.settings.native_cooking_scale or 1.00))
        end
    end
    local w=S.native_cooking_widget;local o=S.native_cooking_original_scale
    if not valid(w) or type(o)~="table" or w.SetRenderScale==nil then return false end
    local m=math.max(0.10,math.min(1.0,tonumber(S.settings.native_cooking_scale) or 1.00))
    local ex,ey=o.X*m,o.Y*m
    local t=safe_property(w,"RenderTransform");local sc=t and safe_property(t,"Scale") or nil
    local cx=tonumber(sc and safe_property(sc,"X"));local cy=tonumber(sc and safe_property(sc,"Y"))
    if cx==nil or cy==nil or math.abs(cx-ex)>0.001 or math.abs(cy-ey)>0.001 then
        local ok=pcall(function() w:SetRenderScale(uevrUtils.vector_2(ex,ey)) end)
        if ok then S.native_cooking_scale_repairs=(tonumber(S.native_cooking_scale_repairs) or 0)+1 end
    end
    return true
end

local function wrist_layer_score(widget, kind)
    local definition = HUD_LAYER_DEFINITIONS[kind]
    if definition == nil then return -999 end
    local text = V234.widget_text(widget) -- V184: read once per HUD pass
    if not text then return -999 end
    if V234.is_detached_wrist_widget(widget) then return -999 end
    if string.find(text, "hotbar", 1, true)
        or string.find(text, "inventory", 1, true)
        or string.find(text, "tooltip", 1, true)
        or string.find(text, "w_keybind", 1, true) then
        return -999
    end
    local score = 0
    if string.find(text, "playerhud", 1, true) then score = score + 25 end
    for _, rejected in ipairs(definition.reject or {}) do
        if string.find(text, rejected, 1, true) then return -999 end
    end
    for _, exact in ipairs(definition.exact or {}) do
        if string.find(text, exact, 1, true) then score = score + 300 end
    end
    for _, keyword in ipairs(definition.keywords or {}) do
        if string.find(text, keyword, 1, true) then score = score + 140 end
    end
    return score
end

function V234.find_wrist_layer_widget(kind, widgets)
    local best, best_score = nil, -999
    -- V184: the set of already-moved widgets cannot change inside this loop
    local outer_set = V234.detached_set_now
    V234.detached_set_now = V234.detached_wrist_addresses()
    for _, widget in ipairs(widgets or get_all_user_widgets()) do
        local score = wrist_layer_score(widget, kind)
        if score > best_score then
            best, best_score = widget, score
        end
    end
    V234.detached_set_now = outer_set
    if best_score < 100 then return nil, best_score end
    return best, best_score
end

local function apply_secondary_wrist_layer_transform(kind)
    local layer = S.wrist_layers[kind]
    if layer == nil or not valid(layer.component) then return end
    local spec = wrist_layer_spec(kind)
    if spec == nil then return end
    local attached = V234.attach_widget_component_to_arm_wrist(layer.component, spec.hand)
    if not attached then return end
    layer.hand = spec.hand
    local key=safe_address(layer.component)
    local setup=layer.presentation_key~=key
    local ok=pcall(function()
        V234.transform_guard.apply(layer.component,spec.location,spec.rotation,
            {X=spec.scale,Y=spec.scale,Z=spec.scale},safe_property,{
            location=uevrUtils.set_component_relative_location,rotation=uevrUtils.set_component_relative_rotation,scale=uevrUtils.set_component_relative_scale})
        if setup then
            layer.component:SetComponentTickEnabled(true)
            layer.component:SetWidgetSpace(0)
            layer.component:SetTwoSided(true)
            layer.component:SetManuallyRedraw(false)
            layer.component:SetTickWhenOffscreen(false)
            layer.component:SetDrawSize(spec.draw_size)
            layer.component:RequestRedraw()
        end
    end)
    if ok and setup then layer.presentation_key=key;apply_vr_hud_opacity() end
    V234.repair_local_render_state(layer.component,string.upper(kind).." wrist HUD",true)
end

-- Scale controls must never reapply rotation.  This is intentionally separate
-- from apply_secondary_wrist_layer_transform(): the V7 ammo scale callback
-- called the full transform path, which could visibly disturb the socket-space
-- orientation while the user was only trying to resize the panel.
local function apply_secondary_wrist_layer_scale(kind)
    local layer = S.wrist_layers[kind]
    if layer == nil or not valid(layer.component) then return end
    local spec = wrist_layer_spec(kind)
    pcall(function()
        uevrUtils.set_component_relative_scale(layer.component, {
            X = spec.scale, Y = spec.scale, Z = spec.scale
        })
        force_local_render_state(layer.component, string.upper(kind) .. " wrist HUD", true)
        if layer.component.RequestRedraw ~= nil then layer.component:RequestRedraw() end
    end)
end

local function destroy_secondary_wrist_layer(kind, restore)
    local layer = S.wrist_layers[kind]
    if layer == nil then return end
    if valid(layer.component) then
        pcall(function() layer.component:SetWidget(nil) end)
        pcall(function() uevrUtils.detachAndDestroyComponent(layer.component, true, true) end)
    end
    if restore ~= false and valid(layer.widget) then
        V234.restore_widget_to_saved_parent(layer.widget, layer.parent)
        if layer.visibility ~= nil then
            pcall(function() layer.widget:SetVisibility(layer.visibility) end)
        end
        if layer.opacity ~= nil then
            pcall(function() layer.widget:SetRenderOpacity(layer.opacity) end)
        end
    end
    S.wrist_layers[kind] = nil
end

destroy_secondary_wrist_layers = function(restore)
    -- Cooking was removed from HUD_LAYER_ORDER in V38.28.2; explicitly clean a
    -- same-process legacy layer so script reloads cannot leave its giant wrist panel.
    destroy_secondary_wrist_layer("cooking", restore)
    for _, kind in ipairs(HUD_LAYER_ORDER) do
        destroy_secondary_wrist_layer(kind, restore)
    end
end

function V234.cleanup_retired_cooking_wrist_component()
    if S.native_cooking_cleanup_done then return true end
    if not hands.exists() then return false end
    local roots={visual_hand_component(Handed.Left),visual_hand_component(Handed.Right),
        controllers.getController(Handed.Left,true),controllers.getController(Handed.Right,true)}
    local queue={};for _,r in ipairs(roots) do if valid(r) then table.insert(queue,r) end end
    local seen={};local visits=0;local removed=0
    while #queue>0 and visits<96 do
        local c=table.remove(queue,1);local addr=safe_address(c)
        if addr~=nil and not seen[addr] then
            seen[addr]=true;visits=visits+1
            local text=string.lower(safe_name(c).." "..safe_full_name(c))
            if string.find(text,"abioticvr_wrist_cooking",1,true) then
                pcall(function() uevrUtils.detachAndDestroyComponent(c,true,true) end);removed=removed+1
            else
                local kids=safe_property(c,"AttachChildren")
                if kids~=nil then for _,k in ipairs(kids) do if valid(k) then table.insert(queue,k) end end end
            end
        end
    end
    destroy_secondary_wrist_layer("cooking",true)
    S.native_cooking_cleanup_done=true
    if removed>0 then log("COOKING HUD: removed retired AbioticVR_Wrist_cooking component(s) | count="..tostring(removed)) end
    return true
end

function V234.create_secondary_wrist_layer(kind, widget)
    if not valid(widget) or not hands.exists() then return false end
    local spec = wrist_layer_spec(kind)
    if spec == nil then return false end
    local wrist_anchor, wrist_socket = V234.arm_wrist_anchor(spec.hand)
    if not valid(wrist_anchor) then return false end
    local visibility, parent, opacity = nil, nil, nil
    pcall(function() visibility = widget:GetVisibility() end)
    pcall(function() parent = widget:GetParent() end)
    pcall(function() opacity = widget:GetRenderOpacity() end)
    if opacity == nil then opacity = safe_property(widget, "RenderOpacity") or 1.0 end
    local detached = pcall(function()
        if widget.RemoveFromParent ~= nil then widget:RemoveFromParent() end
    end)
    if not detached then return false end
    local component = nil
    local ok = pcall(function()
        component = uevrUtils.createWidgetComponent(widget, {
            removeFromViewport = false,
            twoSided = true,
            drawSize = spec.draw_size,
            tag = "AbioticVR_Wrist_" .. kind
        })
    end)
    if not ok or not valid(component) then
        V234.restore_widget_to_saved_parent(widget, parent)
        return false
    end
    pcall(function()
        if component.SetIsReplicated ~= nil then component:SetIsReplicated(false) end
    end)
    local attached = false
    ok = pcall(function()
        attached = component:K2_AttachTo(
            wrist_anchor,
            uevrUtils.fname_from_string(wrist_socket),
            0,
            false
        )
    end)
    if not ok or attached == false then
        pcall(function() component:SetWidget(nil) end)
        pcall(function() uevrUtils.detachAndDestroyComponent(component, true, true) end)
        V234.restore_widget_to_saved_parent(widget, parent)
        return false
    end
    S.wrist_layers[kind] = {
        widget = widget,
        component = component,
        parent = parent,
        visibility = visibility,
        opacity = opacity,
        hand = spec.hand,
        class_name = (function()
            local name = "unknown"
            pcall(function() name = safe_full_name(widget:get_class()) end)
            return name
        end)()
    }
    -- Persistent meters are normally always part of the HUD, so keep the V21
    -- behavior that makes their detached live instance render. Event-driven
    -- panels (notifications, quests, chat, subtitles, etc.) keep
    -- their native visibility state and may still be shown/hidden by the game.
    if kind == "body" or kind == "temperature" or kind == "ammo" then
        pcall(function() widget:SetVisibility(0) end)
    elseif visibility ~= nil then
        pcall(function() widget:SetVisibility(visibility) end)
    end
    pcall(function() widget:SetTickWhenOffscreen(true) end)
    pcall(function() widget:SetRenderOpacity(V234.hud_opacity_value()) end)
    pcall(function() component:SetPivot(uevrUtils.vector_2(0.5, 0.5)) end)
    apply_secondary_wrist_layer_transform(kind)
    log("HUD: LIVE " .. string.upper(kind) .. " widget mounted to "
        .. (spec.hand == Handed.Left and "LEFT" or "RIGHT") .. " arm/wrist"
        .. " | anchor=" .. ((spec.hand == Handed.Left and valid(S.left_wrist_hud_anchor)) and "StableLeftWristHUDAnchor" or tostring(wrist_socket))
        .. " | class=" .. tostring(S.wrist_layers[kind].class_name)
        .. " | instance=" .. safe_name(widget)
        .. " | scale=" .. tostring(spec.scale))
    return true
end

local function update_secondary_wrist_layers(widgets)
    -- The full gameplay HUD does not exist in the main menu. This single guard
    -- removes V23's startup burst of one full widget scan per HUD category.
    if not hands.exists() then return end
    widgets = widgets or get_all_user_widgets()
    for _, kind in ipairs(HUD_LAYER_ORDER) do
        local spec = wrist_layer_spec(kind)
        local layer = S.wrist_layers[kind]
        if spec == nil or not spec.enabled then
            if layer ~= nil then destroy_secondary_wrist_layer(kind, true) end
        elseif layer ~= nil and valid(layer.component) and valid(layer.widget) then
            apply_secondary_wrist_layer_transform(kind)
        else
            if layer ~= nil then destroy_secondary_wrist_layer(kind, false) end
            local candidate, score = V234.find_wrist_layer_widget(kind, widgets)
            if candidate ~= nil then
                if V234.create_secondary_wrist_layer(kind, candidate) then
                    S.wrist_layer_scan_reported[kind] = nil
                end
            elseif not S.wrist_layer_scan_reported[kind] then
                S.wrist_layer_scan_reported[kind] = true
                log("HUD: no separate high-confidence " .. string.upper(kind)
                    .. " UUserWidget found (best_score=" .. tostring(score)
                    .. "); native main HUD remains untouched.")
            end
        end
    end
end

function V234.enforce_local_vr_render_state()
    if not hands.exists() then return end

    local left_controller = controllers.getController(Handed.Left, true)
    local right_controller = controllers.getController(Handed.Right, true)
    V234.repair_local_render_state(left_controller, "LEFT MotionController root", true)
    V234.repair_local_render_state(right_controller, "RIGHT MotionController root", true)

    local left = visual_hand_component(Handed.Left)
    local right = visual_hand_component(Handed.Right)
    V234.repair_local_render_state(left, "LEFT hand", true)

    local should_hide_right = V234.should_hide_right_hand(S.held_component ~= nil)
    if should_hide_right then
        if valid(right) then V234.ensure_local_hidden_state(right) end
    else
        V234.repair_local_render_state(right, "RIGHT hand", true)
    end

    -- Weapon proxies and WidgetComponents are synthetic local render objects.
    -- The watch meshes are game-owned components, so repair their component
    -- flags but never alter the replicated pawn actor's hidden state.
    if not (V234.v228_lowered ~= nil and V234.v228_lowered.visual == S.held_visual) then -- V229: hidden for a menu on purpose
        V234.repair_local_render_state(S.held_visual, "held visual proxy", true)
    end
    if valid(S.held_component) then
        -- The original remains gameplay-owned but fully absent from the visual
        -- and shadow passes. Child effects are deliberately preserved.
        suppress_original_held_visual(S.held_component)
        preserve_gameplay_weapon_effects(S.held_component)
    end
    if valid(S.aim_laser) and S.settings.aim_laser_enabled and hands.exists() then
        V234.repair_local_render_state(S.aim_laser, "RIGHT surface pointer / gun aim dot", true)
    end
    if V234.watch_proxy and V234.watch_proxy.current then
        V234.watch_proxy:sync_face_visibility()
        V234.watch_proxy:hide_sources()
        V234.repair_local_render_state(V234.watch_proxy.current.body,"snapped watch body",true)
        if V234.watch_proxy.current.face_open then
            V234.repair_local_render_state(V234.watch_proxy.current.face,"snapped watch face",true)
        else V234.ensure_local_hidden_state(V234.watch_proxy.current.face) end
    else V234.repair_local_render_state(S.watch, "FPWristwatch body", false) end
    -- V38.2: the game intentionally owns the live watch-face visibility state.
    -- Do not fight it every guard pass; parenting is still repaired elsewhere.
    -- The native watch light is game-owned; never force it back on.
    V234.repair_local_render_state(S.hotbar_component, "HOTBAR wrist HUD", true)
    for kind, layer in pairs(S.wrist_layers) do
        if layer ~= nil then
            V234.repair_local_render_state(layer.component, string.upper(tostring(kind)) .. " wrist HUD", true)
        end
    end
    apply_vr_hud_opacity()
end

function V234.log_hud_widget_inventory()
    local seen = {}
    local count = 0
    log("HUD INVENTORY BEGIN")
    for _, widget in ipairs(get_all_user_widgets()) do
        local class_name = "unknown"
        pcall(function() class_name = safe_full_name(widget:get_class()) end)
        if not seen[class_name] then
            seen[class_name] = true
            count = count + 1
            if count <= 100 then
                log("HUD WIDGET | instance=" .. safe_name(widget)
                    .. " | class=" .. tostring(class_name)
                    .. " | hotbar_score=" .. tostring(V234.hotbar_candidate_score(widget)))
            end
        end
    end
    log("HUD INVENTORY END | unique_userwidget_classes=" .. tostring(count))
end


-- V198: a cheap fingerprint of "what is in the hand": the game's own held-item
-- actor and how many things hang on its first-person arms. Two reads.
function V234.v198_held_signature(pawn)
    local item=safe_address(safe_property(pawn,"ItemInHand_BP"))
    local n=0
    local kids=safe_property(S.fp_arms,"AttachChildren")
    if kids~=nil then pcall(function() for _ in pairs(kids) do n=n+1 end end) end
    return tostring(item).."|"..tostring(n)
end

-- V260: the routine look at the whole character (once a second on Light; nothing
-- has changed, it is a safety net) was one 4-6 ms step. It is now spread out:
--   pass 1 (V234.v260_walk_a): list the parts, keep the body parts hidden, find the
--     first-person arms and the watch - what the full pass's first loop does;
--   the next passes (V234.v260_slice_step): V234.V260_SLICE parts each: which parts
--     hang under the first-person arms, with their model and socket. That list is
--     compared with the one from the look before. Different (or the arms changed)
--     = a real full pass on the next pass, exactly as before V260.
-- A change the cheap checks see is still a real full pass at once.
-- Off: _G.AbioticFactorVR_V38.afvr_walk_slices=false
V234.V260_SLICE=24
V234.V260_HELD_FULL_EVERY=4
function V234.v260_walk_a(pawn,pawn_key)
    local components=get_components(pawn)
    if components==nil then return false end
    local surface_generation=V234.world_surface.generation
    local found_fp_arms=nil
    for _, component in ipairs(components) do
        local name = V234.component_reads:name(component)
        local lower = string.lower(name)
        if lower=="charactermesh0" or lower=="torsomesh" or lower=="pantsmesh"
            or (should_hide_body_component(name) and lower~="fparms" and not lower:find("fp",1,true)) then
            V234.world_surface:capture(component)
        end
        if lower == "fparms" then found_fp_arms = component end
        if lower == "fpwristwatch" then S.watch = component end
        if lower == "wristwatch" then S.watch_widget = component end
        if lower == "wristwatchlight" then S.watch_light = component end
        if should_hide_body_component(name) and not (S.v86_body_keep~=nil and S.v86_body_keep[lower]==true) then suppress_body_component(component, name) end
    end
    S.v260_slice=nil
    if found_fp_arms==nil or safe_address(found_fp_arms)~=safe_address(S.fp_arms) or not valid(S.fp_arms) then
        S.v260_force_full=true -- the arms are not the ones we know: a real full pass decides
        return true
    end
    remove_stale_motion_state(found_fp_arms, "FPArms")
    if V234.world_surface.generation~=surface_generation
        and (next(S.hand_material_probe_cache or {})~=nil or S.watch_material_cache~=nil or next(S.held_material_cache or {})~=nil) then
        V234.refresh_aligned_surfaces(true)
    end
    S.v260_slice={list=components,i=1,total=#components,pawn=pawn_key,parts={},fp=safe_address(S.fp_arms)}
    return true
end
function V234.v260_slice_step(pawn_key)
    local sl=S.v260_slice
    if sl==nil then return end
    if sl.pawn~=pawn_key or not valid(S.fp_arms) or safe_address(S.fp_arms)~=sl.fp then
        S.v260_slice=nil;S.v260_force_full=true
        return
    end
    local last=math.min(sl.total,sl.i+V234.V260_SLICE-1)
    for k=sl.i,last do
        local component=sl.list[k]
        if valid(component) then
            local ancestor=safe_property(component,"AttachParent")
            local depth,under=0,false
            while valid(ancestor) and depth<6 do
                if safe_address(ancestor)==sl.fp then under=true;break end
                ancestor=safe_property(ancestor,"AttachParent")
                depth=depth+1
            end
            if under then
                sl.parts[#sl.parts+1]=tostring(safe_address(component)).."|"..tostring(mesh_asset_name(component))
                    .."|"..tostring(safe_name_value(safe_property(component,"AttachSocketName")))
            end
        end
    end
    sl.i=last+1
    if sl.i>sl.total then
        S.v260_slice=nil
        table.sort(sl.parts)
        local sig=table.concat(sl.parts,";")
        S.v260_walks=(S.v260_walks or 0)+1
        if S.v260_sig~=nil and S.v260_sig~=sig then
            S.v260_sig=nil;S.v260_force_full=true
            S.v260_changes=(S.v260_changes or 0)+1
        else
            S.v260_sig=sig
        end
    end
end
local function scan_local_pawn()
    -- V266: a ride whose end was not announced (looked at ten times a second)
    if S.v266_ride~=nil then
        local live=nil
        pcall(function() live=api:get_local_pawn(0) end)
        if valid(live) and safe_address(live)~=S.v266_ride.vehicle_key then
            local same=safe_address(live)==S.v266_ride.character_key
            S.v266_ride=nil
            S.waiting_for_character_pawn=false
            log("VEHICLE RIDE: out (seen by the pawn check) | same character="..tostring(same))
        end
    end
    local world_key = current_world_key()
    if world_key ~= nil and S.world_key ~= nil and S.world_key ~= world_key then
        begin_world_transition("world/persistent-level changed")
    end
    if world_key ~= nil then S.world_key = world_key end

    local pawn, resolution = get_local_pawn()
    if not valid(pawn) then
        S.missing_pawn_time = S.missing_pawn_time + 0.10
        -- Do not keep stale pawn/hand references through network travel. The
        -- threshold avoids treating a single transient API miss as a travel.
        if S.missing_pawn_time >= 0.30
            and not S.transition_active
            and (S.pawn_key ~= nil or S.hands_created_for ~= nil or hands.exists()) then
            begin_world_transition("local pawn unavailable during travel")
        end
        return
    end
    S.missing_pawn_time = 0.0
    S.local_pawn = pawn
    S.pawn_resolution = resolution or "unknown"
    local pawn_key = safe_address(pawn)
    -- V263: a modded weapon was recognised after it had been taken as a plain item: taken again
    if V234.v263_remount~=nil then
        local kind=V234.v263_remount
        V234.v263_remount=nil
        release_held_item("modded item recognised as "..tostring(kind))
        S.v260_force_full=true
    end
    if S.pawn_key ~= pawn_key then
        if S.pawn_key ~= nil then
            destroy_hands_for_new_pawn("local pawn object changed")
            S.transition_active = true
        end
        S.pawn_key = pawn_key
        log("LIFECYCLE: local pawn acquired; recreating local-only jbusfield hands"
            .. " | source=" .. tostring(S.pawn_resolution)
            .. " | pawn=" .. tostring(pawn_key))
    end

    -- V184 performance: the short pass. This function ran in full ten times a
    -- second and cost 5.2-5.7 ms each time in the V178 log (every component of
    -- the character was read again: its name, parent, socket and mesh). While
    -- the SAME item stays in the hand on the game's own r_gun socket, two
    -- passes out of three now check only that one component and skip the walk.
    -- Anything else (empty hand, an item held some other way, a new character,
    -- a level change, the remembered item gone) is a full pass, as before.
    -- Switch: _G.AbioticFactorVR_V38.afvr_pawn_fast=false (Public Page).
    S.v184_pawn_pass=(S.v184_pawn_pass or 0)+1
    local v251=V234.v251_level()
    local PT=V234.perf
    local fast_asset=nil
    -- V260: when the routine walk is due and nothing has changed, it is spread out (see above)
    local v260_slicing=v251.body>1 and _G.AbioticFactorVR_V38.afvr_walk_slices~=false
    local v260_due_r=S.v184_pawn_pass%v251.walk_r==0
    local v260_due_o=S.v184_pawn_pass%v251.walk_o==0
    local v260_safety=false
    -- Only what the last full pass itself found on r_gun, on this same
    -- character, may be repeated (in a vehicle the full pass finds nothing).
    if _G.AbioticFactorVR_V38.afvr_pawn_fast~=false and (not v260_due_r or v260_slicing) and S.v260_force_full~=true
        and S.v184_rgun_pawn==pawn_key and S.v184_rgun_component~=nil and not S.transition_active
        and valid(S.fp_arms) and valid(S.held_component) then
        local held=S.held_component
        if safe_address(held)==S.v184_rgun_component
            and safe_address(safe_property(held,"AttachParent"))==safe_address(S.fp_arms)
            and safe_name_value(safe_property(held,"AttachSocketName"))=="r_gun" then
            fast_asset=mesh_asset_name(held)
            if fast_asset~=nil and v260_due_r then v260_safety=true end
        end
    end
    -- V198: the same short pass for an EMPTY hand and for an item held some
    -- other way than on r_gun (a flashlight, tools...). Those ran the full walk
    -- ten times a second (3.8 ms each in the V196 log). The full walk now runs
    -- every fifth pass (twice a second), and at once when the game's own held
    -- item (ItemInHand_BP) or the number of things on its first-person arms
    -- changes. Same switch as the V184 short pass.
    local v198_mode=nil
    if fast_asset==nil and _G.AbioticFactorVR_V38.afvr_pawn_fast~=false and (not v260_due_o or v260_slicing) and S.v260_force_full~=true
        and S.v198_stable~=nil and S.v198_stable.pawn==pawn_key and not S.transition_active and valid(S.fp_arms)
        and V234.v198_held_signature(pawn)==S.v198_stable.signature then
        local st=S.v198_stable
        if st.mode=="none" then
            if not valid(S.held_component) and not valid(S.held_visual) then v198_mode="none" end
        elseif valid(S.held_component) and safe_address(S.held_component)==st.component then
            local asset=mesh_asset_name(S.held_component)
            if asset~=nil and asset==st.asset then v198_mode=st.mode;fast_asset=asset end
        end
        if v198_mode~=nil and v260_due_o then v260_safety=true end
    end
    -- V251: nothing changed (the checks above just said so) and the last upkeep
    -- pass finished cleanly: on the lighter levels only every third / fifth
    -- such pass does the upkeep again. The hands themselves are moved by UEVR
    -- every frame, not by this pass, so tracking is not affected.
    -- _G.AbioticFactorVR_V38.afvr_pawn_body_now=true asks for the upkeep at once.
    if v260_safety then
        if V234.v260_walk_a(pawn,pawn_key) then return "walk_a" end
        fast_asset=nil;v198_mode=nil -- the parts could not be listed: the real full pass below
    end
    if (fast_asset~=nil or v198_mode~=nil) and v251.body>1 then
        S.v251_body_tick=(S.v251_body_tick or 0)+1
        if S.v251_body_ok==true and S.v251_body_tick%v251.body~=0
            and _G.AbioticFactorVR_V38.afvr_pawn_body_now~=true then
            if S.v260_slice~=nil then V234.v260_slice_step(pawn_key);return "slice" end
            S.v251_skims=(S.v251_skims or 0)+1
            return "skim"
        end
    end
    S.v251_body_ok=false
    _G.AbioticFactorVR_V38.afvr_pawn_body_now=nil
    local components=nil
    local refresh_surfaces=false
    if fast_asset==nil and v198_mode==nil then
    S.v260_force_full=nil;S.v260_slice=nil;S.v260_sig=nil -- V260: a real full pass
    components = PT:time("pawn: list the character's parts",get_components,pawn)
    if components == nil then return end
    local surface_generation=V234.world_surface.generation
    local found_fp_arms = nil
    local found_watch = nil
    local found_watch_widget = nil
    local found_watch_light = nil
    for _, component in ipairs(components) do
        local name = V234.component_reads:name(component)
        local lower = string.lower(name)
        -- Cached by component identity. Inspect only the local player's real
        -- third-person mesh; never search all loaded objects/materials.
        if lower=="charactermesh0" or lower=="torsomesh" or lower=="pantsmesh"
            or (should_hide_body_component(name) and lower~="fparms" and not lower:find("fp",1,true)) then
            V234.world_surface:capture(component)
        end
        if lower == "fparms" then found_fp_arms = component end
        if lower == "fpwristwatch" then found_watch = component end
        if lower == "wristwatch" then found_watch_widget = component end
        if lower == "wristwatchlight" then found_watch_light = component end
        -- V86: the experimental body view (off by default) lists the parts it is
        -- showing in S.v86_body_keep; with it off this is the same check as before.
        if should_hide_body_component(name) and not (S.v86_body_keep~=nil and S.v86_body_keep[lower]==true) then suppress_body_component(component, name) end
    end
    if found_fp_arms ~= nil then
        S.fp_arms = found_fp_arms
        remove_stale_motion_state(found_fp_arms, "FPArms")
        if S.waiting_for_character_pawn then
            S.waiting_for_character_pawn = false
            S.vehicle_exit_recoveries = S.vehicle_exit_recoveries + 1
            log("VEHICLE RECOVERY: character FPArms returned; rebuilding hands, watch and held-item anchors"
                .. " | recoveries=" .. tostring(S.vehicle_exit_recoveries)
                .. " | raw_tracking_preserved=" .. tostring(S.dedicated_raw_tracking))
        end
    elseif not valid(S.fp_arms) then
        -- The possessed pawn can arrive a few frames before its FP components.
        -- Keep retrying; never bind hands to a remote/server body as fallback.
        return
    end
    if found_watch ~= nil then S.watch = found_watch end
    if found_watch_widget ~= nil then S.watch_widget = found_watch_widget end
    if found_watch_light ~= nil then S.watch_light = found_watch_light end
    refresh_surfaces=V234.world_surface.generation~=surface_generation
        and (next(S.hand_material_probe_cache or {})~=nil or S.watch_material_cache~=nil or next(S.held_material_cache or {})~=nil)
    S.v184_rgun_component=nil;S.v184_rgun_pawn=nil -- set again below if this pass finds an r_gun item
    end -- V184: end of the full walk
    PT:time("pawn: hands exist",ensure_jbusfield_hands)
    if refresh_surfaces then
        V234.refresh_aligned_surfaces(true)
    end
    PT:time("pawn: hands bound to the controllers",enforce_raw_hand_tracking)
    sample_raw_hand_motion()
    recover_offworld_raw_tracking()
    PT:time("pawn: watch on the left hand",mount_watch_to_left_hand)

    -- Hand creation can finish asynchronously. Never create a weapon/melee
    -- proxy on the bare RIGHT MotionController during that gap; doing so uses
    -- the vehicle-modified basis and makes every saved profile appear rotated
    -- or displaced. Wait until the rebuilt 224607 aim reference is valid.
    if not both_hands_exist() or not valid(ensure_aim_reference_anchor()) then
        S.held_mount_deferred = S.held_mount_deferred + 1
        update_aim_laser()
        return
    end

    if v198_mode=="none" then
        -- V198 short pass, empty hand: nothing to mount
        update_aim_laser()
        S.v184_pawn_fast_passes=(S.v184_pawn_fast_passes or 0)+1
        S.v251_body_ok=true
        return true
    end
    if fast_asset~=nil then
        -- V184 short pass: the same calls the full walk makes for an r_gun item
        local component=S.held_component
        S.held_source_seen_in_pawn_scan=true
        local identity = V234.component_weapon_identity(component, fast_asset)
        -- V198: a weapon the full walk found by the fallback keeps the identity it found
        if v198_mode=="weapon" then identity=tostring(S.held_fallback_identity or identity) end
        local category = classify_held_item(identity)
        local family = weapon_family_from_asset(identity, category)
        local persist = V234.held_source_should_persist(identity, fast_asset, category, family)
        if v198_mode=="item" then persist=true end -- as the full walk does for a plain item
        PT:time("pawn: held item re-applied",mount_held_item_to_right_controller,component, fast_asset, category, identity, persist)
        update_aim_laser()
        S.v184_pawn_fast_passes=(S.v184_pawn_fast_passes or 0)+1
        S.v251_body_ok=true
        return true
    end
    local found_held = nil
    local fallback_held = nil
    local fallback_score = -999
    local fallback_item = nil
    local fallback_item_score = -999
    S.held_source_seen_in_pawn_scan=false
    -- V140: the worn shield (gear) is the shield runtime's own copy on our
    -- forearm. The game's first-person shield must never become the "held item"
    -- (when a grenade left the hand the scan promoted it: a tiny shield on the wrist).
    local gear_shield_fp=safe_address(safe_property(pawn,"ShieldComponent_FP"))
    local gear_shield_tp=safe_address(safe_property(pawn,"ShieldComponent_TP"))
    if valid(S.fp_arms) then
        local fp_address = safe_address(S.fp_arms)
        -- V184: read once, not once per component (nothing in the loop changes
        -- the held item before the loop ends)
        local held_address = valid(S.held_component) and safe_address(S.held_component) or nil
        for _, component in ipairs(components) do
          local comp_address=safe_address(component)
          local gear_shield=comp_address~=nil and (comp_address==gear_shield_fp or comp_address==gear_shield_tp)
          if gear_shield then
            if not S.v140_gear_shield_logged then S.v140_gear_shield_logged=true
              log("HELD SCAN: the worn shield is never taken as the held item (it has its own copy on the left forearm)") end
          else
            if held_address~=nil and comp_address==held_address then
                S.held_source_seen_in_pawn_scan=true
            end
            local parent = safe_property(component, "AttachParent")
            local socket = safe_name_value(safe_property(component, "AttachSocketName"))
            local asset = mesh_asset_name(component)
            if safe_address(parent) == fp_address and socket == "r_gun" and asset ~= nil then
                S.v184_rgun_component=comp_address;S.v184_rgun_pawn=pawn_key -- V184: the short pass may repeat this
                found_held = component
                local identity = V234.component_weapon_identity(component, asset)
                local category = classify_held_item(identity)
                local family = weapon_family_from_asset(identity, category)
                local persist = V234.held_source_should_persist(identity, asset, category, family)
                mount_held_item_to_right_controller(component, asset, category, identity, persist)
                break
            end

            if asset ~= nil then
                local lower_asset = string.lower(asset)
                local lower_component = string.lower(V234.component_reads:name(component))
                local reject_text = lower_asset .. " " .. lower_component
                -- V38.29.12: reject the candidate mesh/component itself, not its
                -- parent-chain identity. component_weapon_identity() intentionally
                -- includes FPArms ancestors for classification; searching that whole
                -- string for "fparms/hands" accidentally rejected legitimate nested
                -- held objects simply because they were attached under FPArms.
                local reject = string.find(reject_text,"projectile",1,true) or string.find(reject_text,"magazine",1,true)
                    or string.find(reject_text,"muzzle",1,true) or string.find(reject_text,"attachment",1,true)
                    or string.find(reject_text,"bullet",1,true) or string.find(reject_text,"ammo",1,true)
                    or string.find(reject_text,"scope",1,true) or string.find(reject_text,"shell",1,true)
                    or string.find(reject_text,"fparms",1,true) or string.find(reject_text,"fp_arms",1,true)
                    or string.find(reject_text,"watch",1,true) or string.find(reject_text,"wrist",1,true)
                    or string.find(reject_text,"body",1,true) or string.find(reject_text,"hands",1,true)
                    or string.find(reject_text,"handmesh",1,true) or string.find(reject_text,"armsmesh",1,true)
                local ordinary_asset=string.find(lower_asset,"/models/items/",1,true)
                    or string.find(lower_asset,"/models/characters/armor/",1,true)
                    or string.find(lower_asset,"/models/characters/npcs/",1,true)
                    or string.find(lower_asset,"/models/environment/",1,true)
                if ordinary_asset and component~=S.fp_arms and component~=S.watch
                    and component~=S.watch_widget and component~=S.held_visual
                    and lower_component~="fpwristwatch" and lower_component~="wristwatch" then reject=false end
                if not reject then
                    local ancestor = parent
                    local depth = 0
                    local under_fp = false
                    while valid(ancestor) and depth < 6 do
                        if safe_address(ancestor) == fp_address then under_fp = true; break end
                        ancestor = safe_property(ancestor,"AttachParent")
                        depth = depth + 1
                    end
                    if under_fp then
                        local identity=V234.component_weapon_identity(component,asset)
                        local lower_identity=string.lower(identity)
                        local category=classify_held_item(identity)
                        local family=weapon_family_from_asset(identity,category)
                        local tag=V234.weapon_type_tag_from_asset(identity,category,family)
                        -- Weapons are resolved first and cannot be displaced by the
                        -- universal-item path. This preserves the proven Katana/
                        -- Hatchet/Axe fallback behavior from V38.29.8.
                        local weaponish = string.find(lower_asset,"/models/weapons/",1,true) ~= nil
                            or category == "melee" or category == "ranged"
                            or tag == "shield" or tag == "hatchet_axe" or tag == "tech_blade"
                            or tag == "living_ranged"
                        if weaponish then
                            local score = 1000 + 200 - depth * 10
                            if string.find(lower_asset,"/weapons/melee/",1,true) or string.find(lower_asset,"/weapons/ranged/",1,true) then score=score+80 end
                            if category ~= "tool" then score=score+40 end
                            if tag == "shield" or tag == "hatchet_axe" or tag == "tech_blade" or tag == "living_ranged" then score=score+70 end
                            if score > fallback_score then
                                fallback_held=component;fallback_score=score
                                S.held_fallback_identity=identity
                            end
                        else
                            -- V38.29.12 universal authored-held fallback. Once the
                            -- high-priority weapon path declines a component, ANY
                            -- remaining non-rejected mesh under FPArms may become the
                            -- held-object candidate. This covers items whose asset
                            -- path is not /Models/Items/ (pets, odd resources, quest
                            -- props, utility objects, future content) without adding
                            -- another UObject/world scan. Semantic item paths simply
                            -- score higher than unknown descendants.
                            local score = 120 - depth * 10
                            if V234.is_generic_held_item_asset(asset) then score=score+150 end
                            if string.find(lower_asset,"/models/items/",1,true) then score=score+80 end
                            if string.find(lower_asset,"/food/",1,true) or string.find(lower_asset,"/consum",1,true) then score=score+40 end
                            if string.find(lower_asset,"/models/characters/npcs/",1,true) then score=score+60 end
                            if string.find(lower_identity,"held",1,true) or string.find(lower_identity,"pickup",1,true)
                                or string.find(lower_identity,"inventory",1,true) or string.find(lower_identity,"item",1,true) then score=score+30 end
                            if score > fallback_item_score then
                                fallback_item=component;fallback_item_score=score
                            end
                        end
                    end
                end
            end
          end
        end
        if found_held == nil and valid(fallback_held) then
            local asset = mesh_asset_name(fallback_held)
            if asset ~= nil then
                found_held = fallback_held
                local identity = tostring(S.held_fallback_identity or V234.component_weapon_identity(fallback_held, asset))
                local fallback_key = tostring(safe_address(fallback_held)) .. "|" .. tostring(asset)
                if S.held_fallback_last_log_key ~= fallback_key then
                    S.held_fallback_last_log_key = fallback_key
                    S.held_fallback_detections = (tonumber(S.held_fallback_detections) or 0) + 1
                    local family = weapon_family_from_asset(identity, classify_held_item(identity))
                    local tag = V234.weapon_type_tag_from_asset(identity, classify_held_item(identity), family)
                    log("HELD FALLBACK DETECT: authored FPArms descendant promoted to VR weapon profile | score="..tostring(fallback_score).." | type="..tostring(tag).." | family="..tostring(family).." | asset="..tostring(asset))
                end
                local fallback_category=classify_held_item(identity)
                mount_held_item_to_right_controller(fallback_held, asset, fallback_category, identity,
                    V234.held_source_should_persist(identity,asset,fallback_category,weapon_family_from_asset(identity,fallback_category)))
            end
        elseif found_held == nil and valid(fallback_item) then
            local asset = mesh_asset_name(fallback_item)
            if asset ~= nil then
                found_held = fallback_item
                local identity = V234.component_weapon_identity(fallback_item, asset)
                local fallback_key = "item|"..tostring(safe_address(fallback_item)) .. "|" .. tostring(asset)
                if S.held_fallback_last_log_key ~= fallback_key then
                    S.held_fallback_last_log_key = fallback_key
                    S.held_fallback_detections = (tonumber(S.held_fallback_detections) or 0) + 1
                    log("HELD UNIVERSAL FALLBACK DETECT: authored FPArms descendant promoted to controller-held proxy | score="..tostring(fallback_item_score).." | asset="..tostring(asset))
                end
                local item_category=classify_held_item(identity)
                mount_held_item_to_right_controller(fallback_item, asset, item_category, identity, true)
            end
        end
    end
    if found_held == nil then update_existing_held_item() end
    V234.single_held_owner:update(components,S.fp_arms,S.held_component,S.held_asset,S.held_visual)
    update_aim_laser()
    -- V198: how this full walk ended, for the short pass above
    S.v198_stable=nil
    pcall(function()
        local mode=nil
        if found_held==nil then
            if not valid(S.held_component) and not valid(S.held_visual) then mode="none" end
        elseif S.v184_rgun_component==nil and valid(S.held_component)
            and safe_address(S.held_component)==safe_address(found_held) then
            mode=(found_held==fallback_held) and "weapon" or "item"
        end
        if mode~=nil then
            S.v198_stable={mode=mode,pawn=pawn_key,signature=V234.v198_held_signature(pawn),
                component=found_held~=nil and safe_address(found_held) or nil,
                asset=found_held~=nil and mesh_asset_name(found_held) or nil}
        end
    end)
end

local function component_distance(a, b)
    if not valid(a) or not valid(b) then return nil end
    local ok, value = pcall(function()
        return uevrUtils.distanceBetween(a:K2_GetComponentLocation(), b:K2_GetComponentLocation())
    end)
    if ok then return value end
    return nil
end

local function heartbeat_field(parts, key, value)
    parts[#parts + 1] = " | " .. key .. "=" .. tostring(value)
end

local function heartbeat()
    local left = hands.getHandComponent(Handed.Left, "Arms")
    local right = hands.getHandComponent(Handed.Right, "Arms")
    local visual_left = visual_hand_component(Handed.Left)
    local visual_right = visual_hand_component(Handed.Right)
    local left_controller = controllers.getController(Handed.Left, true)
    local right_controller = controllers.getController(Handed.Right, true)
    local ld = component_distance(left, left_controller)
    local rd = component_distance(right, right_controller)
    local left_hand_to_fp_arms = component_distance(left, S.fp_arms)
    local right_hand_to_fp_arms = component_distance(right, S.fp_arms)
    local left_controller_to_fp_arms = component_distance(left_controller, S.fp_arms)
    local right_controller_to_fp_arms = component_distance(right_controller, S.fp_arms)
    local held_parent = valid(S.held_visual) and safe_property(S.held_visual, "AttachParent") or nil
    local held_parent_is_right_hand = valid(S.held_visual) and valid(visual_right)
        and safe_address(held_parent) == safe_address(visual_right)
    local held_parent_is_right_controller = valid(S.held_visual) and valid(right_controller)
        and safe_address(held_parent) == safe_address(right_controller)
    local held_parent_is_aim_reference = valid(S.held_visual) and valid(S.aim_reference_anchor)
        and safe_address(held_parent) == safe_address(S.aim_reference_anchor)
    local aim_reference_parent_is_right_root = valid(S.aim_reference_anchor) and valid(visual_right)
        and safe_address(safe_property(S.aim_reference_anchor, "AttachParent")) == safe_address(visual_right)
    local source_stays_on_fp_arms = valid(S.held_component) and valid(S.fp_arms)
        and safe_address(safe_property(S.held_component, "AttachParent")) == safe_address(S.fp_arms)
        and safe_name_value(safe_property(S.held_component, "AttachSocketName")) == "r_gun"
    local watch_face_parented = valid(S.watch_widget) and valid(S.watch)
        and safe_address(safe_property(S.watch_widget, "AttachParent")) == safe_address(S.watch)
    local right_location, right_rotation = mirrored_right_calibration()
    local hotbar_parented_to_watch = valid(S.hotbar_component) and valid(S.watch)
        and safe_address(safe_property(S.hotbar_component, "AttachParent")) == safe_address(S.watch)
    local hotbar_parented_to_stable_wrist = valid(S.hotbar_component) and valid(S.left_wrist_hud_anchor)
        and safe_address(safe_property(S.hotbar_component, "AttachParent")) == safe_address(S.left_wrist_hud_anchor)
    local controller_roots_current = controller_root_is_in_current_world(left_controller)
        and controller_root_is_in_current_world(right_controller)
    local left_parentless = valid(left) and not valid(safe_property(left, "AttachParent"))
    local right_parentless = valid(right) and not valid(safe_property(right, "AttachParent"))
    local laser_active = S.settings.aim_laser_enabled == true
        and S.native_reticle_overlay_count > 0
    local ammo_component = S.wrist_layers.ammo ~= nil and S.wrist_layers.ammo.component or nil
    local ammo_actual_rot = valid(ammo_component) and safe_property(ammo_component, "RelativeRotation") or nil
    local ammo_actual_scale = valid(ammo_component) and safe_property(ammo_component, "RelativeScale3D") or nil
    -- Keep every diagnostic from V15, but never build one enormous chained
    -- concatenation expression. UEVR's embedded Lua/Sol parser has a smaller C
    -- stack than the standalone validator; the V15 expression overflowed it
    -- before the adapter could finish loading.
    local parts = { "Heartbeat" }
    heartbeat_field(parts, "hands", hands.exists())
    heartbeat_field(parts, "left_component_to_controller_cm", ld and string.format("%.2f", ld) or "n/a")
    heartbeat_field(parts, "right_component_to_controller_cm", rd and string.format("%.2f", rd) or "n/a")
    heartbeat_field(parts, "left_hand_to_FPArms_cm", left_hand_to_fp_arms and string.format("%.2f", left_hand_to_fp_arms) or "n/a")
    heartbeat_field(parts, "right_hand_to_FPArms_cm", right_hand_to_fp_arms and string.format("%.2f", right_hand_to_fp_arms) or "n/a")
    heartbeat_field(parts, "left_controller_to_FPArms_cm", left_controller_to_fp_arms and string.format("%.2f", left_controller_to_fp_arms) or "n/a")
    heartbeat_field(parts, "right_controller_to_FPArms_cm", right_controller_to_fp_arms and string.format("%.2f", right_controller_to_fp_arms) or "n/a")
    heartbeat_field(parts, "source_pose", "default")
    heartbeat_field(parts, "server_FPArms_position_used", false)
    heartbeat_field(parts, "tracking_mode", S.raw_tracking_mode)
    heartbeat_field(parts, "controller_owned_hands", S.controller_owned_hands)
    heartbeat_field(parts, "controller_parent_attachments", S.controller_parent_attachments)
    heartbeat_field(parts, "controller_parent_failures", S.controller_parent_failures)
    heartbeat_field(parts, "controller_profile", S.controller_profile==2 and "Steam Frame Xbox" or "Quest native")
    heartbeat_field(parts, "dedicated_raw_tracking", S.dedicated_raw_tracking)
    heartbeat_field(parts, "possession_raw_tracking_required", S.possession_raw_tracking_required)
    heartbeat_field(parts, "possession_transitions", S.possession_transition_count)
    heartbeat_field(parts, "waiting_for_character_pawn", S.waiting_for_character_pawn)
    heartbeat_field(parts, "vehicle_exit_recoveries", S.vehicle_exit_recoveries)
    heartbeat_field(parts, "net_mode", S.net_mode)
    heartbeat_field(parts, "left_raw_hand_parentless", left_parentless)
    heartbeat_field(parts, "right_raw_hand_parentless", right_parentless)
    heartbeat_field(parts, "raw_tracking_refreshes", S.raw_tracking_repairs)
    heartbeat_field(parts, "raw_tracking_failures", S.raw_tracking_failures)
    heartbeat_field(parts, "raw_tracking_rebinds", S.raw_tracking_rebinds)
    heartbeat_field(parts, "raw_state_removed_on_world_teardown", true)
    heartbeat_field(parts, "raw_world_rebase_active", S.raw_world_rebase_active)
    heartbeat_field(parts, "raw_world_rebase_attempts", S.raw_world_rebase_attempts)
    heartbeat_field(parts, "raw_world_rebase_applies", S.raw_world_rebase_applies)
    heartbeat_field(parts, "raw_world_rebase_frozen_applies", S.raw_world_rebase_frozen_applies)
    heartbeat_field(parts, "raw_world_rebase_settled", S.raw_world_rebase_settled)
    heartbeat_field(parts, "raw_world_rebase_settle_events", S.raw_world_rebase_settle_events)
    heartbeat_field(parts, "raw_world_rebase_settled_writes", S.raw_world_rebase_settled_writes)
    heartbeat_field(parts, "raw_world_rebase_origin_samples", S.raw_world_rebase_origin_samples)
    heartbeat_field(parts, "raw_world_rebase_anchor_releases", S.raw_world_rebase_anchor_releases)
    heartbeat_field(parts, "raw_world_rebase_failures", S.raw_world_rebase_failures)
    heartbeat_field(parts, "raw_world_rebase_guard_repairs", S.raw_world_rebase_guard_repairs)
    heartbeat_field(parts, "raw_world_rebase_guard_rejects", S.raw_world_rebase_guard_rejects)
    heartbeat_field(parts, "raw_hmd_anchor", valid(S.raw_hmd_anchor))
    heartbeat_field(parts, "raw_world_rebase_offset", S.raw_world_rebase_offset
        and string.format("%.1f,%.1f,%.1f", S.raw_world_rebase_offset.X, S.raw_world_rebase_offset.Y, S.raw_world_rebase_offset.Z)
        or "none")
    heartbeat_field(parts, "left_raw_motion_samples", S.raw_motion_samples[Handed.Left] or 0)
    heartbeat_field(parts, "right_raw_motion_samples", S.raw_motion_samples[Handed.Right] or 0)
    heartbeat_field(parts, "outgoing_VR_replication", false)
    heartbeat_field(parts, "global_aim_method_changed_by_script", false)
    heartbeat_field(parts, "both_hand_raw_tracking_offset", string.format("%.3f,%.3f,%.3f",
        S.settings.both_location.X, S.settings.both_location.Y, S.settings.both_location.Z))
    heartbeat_field(parts, "left_effective_raw_tracking_offset", (function()
        local value = V234.raw_hand_position_offset(Handed.Left)
        return string.format("%.3f,%.3f,%.3f", value.X, value.Y, value.Z)
    end)())
    heartbeat_field(parts, "right_effective_raw_tracking_offset", (function()
        local value = V234.raw_hand_position_offset(Handed.Right)
        return string.format("%.3f,%.3f,%.3f", value.X, value.Y, value.Z)
    end)())
    heartbeat_field(parts, "hand_xyz_skeletal_mutation", false)
    heartbeat_field(parts, "hand_pivot_stable", V234.wrist_pivot.enabled)
    heartbeat_field(parts, "hand_pivot_pose_source", V234.wrist_pivot.pose_source)
    heartbeat_field(parts, "hand_pivot_early_stereo", V234.wrist_pivot.supported)
    heartbeat_field(parts, "hand_pivot_updates", V234.wrist_pivot.updates)
    heartbeat_field(parts, "hand_pivot_failures", V234.wrist_pivot.failures)
    heartbeat_field(parts, "hand_pivot_smoothing_repairs", V234.wrist_pivot.smoothing_repairs)
    heartbeat_field(parts, "hand_pivot_close_fit_updates", V234.wrist_pivot.close_fit_updates)
    heartbeat_field(parts, "hand_pivot_close_fit_active", V234.wrist_pivot.close_fit_active)
    heartbeat_field(parts, "hand_pivot_reach_pose_reads", V234.wrist_pivot.reach_pose_reads)
    heartbeat_field(parts, "hands_direct_grip_pose", S.controller_locked_hands==true)
    heartbeat_field(parts, "raw_grip_left_root_gap_cm", string.format("%.2f",V234.hand_anchor.gap[1]))
    heartbeat_field(parts, "raw_grip_right_root_gap_cm", string.format("%.2f",V234.hand_anchor.gap[2]))
    heartbeat_field(parts, "wrist_grip_anchor_reason", V234.hand_anchor.last_reason)
    heartbeat_field(parts, "wrist_grip_anchor_applies", V234.hand_anchor.applies)
    heartbeat_field(parts, "wrist_grip_already_aligned", V234.hand_anchor.aligned_samples)
    heartbeat_field(parts, "wrist_grip_anchor_rejects", V234.hand_anchor.rejects)
    heartbeat_field(parts, "wrist_grip_anchor_failures", V234.hand_anchor.failures)
    heartbeat_field(parts, "hands_world_forward_cm", S.hand_forward_cm)
    heartbeat_field(parts, "hands_forward_basis_xy", S.hand_forward_world and string.format("%.3f,%.3f",S.hand_forward_world.X,S.hand_forward_world.Y) or "waiting")
    heartbeat_field(parts, "hands_forward_basis_updates", S.hand_forward_basis_updates)
    heartbeat_field(parts, "hands_raw_grip_references", valid(S.raw_grip_references[Handed.Left]) and valid(S.raw_grip_references[Handed.Right]))
    heartbeat_field(parts, "left_saved_hand_fit_xyz", (function() local p=V234.saved_hand_position_offset(Handed.Left);return string.format("%.3f,%.3f,%.3f",p.X,p.Y,p.Z) end)())
    heartbeat_field(parts, "right_saved_hand_fit_xyz", (function() local p=V234.saved_hand_position_offset(Handed.Right);return string.format("%.3f,%.3f,%.3f",p.X,p.Y,p.Z) end)())
    heartbeat_field(parts, "hand_pivot_neutral_saved_left", configui.getValue("afjb_v382927_left_neutral_saved")==true)
    heartbeat_field(parts, "hand_pivot_neutral_saved_right", configui.getValue("afjb_v382927_right_neutral_saved")==true)
    heartbeat_field(parts, "hand_pivot_captures", V234.wrist_pivot.captures)
    heartbeat_field(parts, "hand_calibration_independent", S.settings.independent_hand_calibration==true)
    heartbeat_field(parts, "left_loc", string.format("%.1f,%.1f,%.1f", S.settings.left_location.X, S.settings.left_location.Y, S.settings.left_location.Z))
    heartbeat_field(parts, "left_rot", (function() local r=V234.effective_hand_rotation(Handed.Left);return string.format("%.1f,%.1f,%.1f",r.Pitch,r.Yaw,r.Roll) end)())
    heartbeat_field(parts, "live_left_enabled", S.settings.live_left_hand_tuning == true)
    heartbeat_field(parts, "live_left_loc_delta", string.format("%.2f,%.2f,%.2f", S.settings.live_left_location_delta.X, S.settings.live_left_location_delta.Y, S.settings.live_left_location_delta.Z))
    heartbeat_field(parts, "live_left_rot_delta", string.format("%.1f,%.1f,%.1f", S.settings.live_left_rotation_delta.Pitch, S.settings.live_left_rotation_delta.Yaw, S.settings.live_left_rotation_delta.Roll))
    heartbeat_field(parts, "live_left_updates", S.live_left_hand_updates)
    heartbeat_field(parts, "live_left_failures", S.live_left_hand_failures)
    heartbeat_field(parts, "right_mirrored_from_left", S.settings.independent_hand_calibration~=true)
    heartbeat_field(parts, "right_mirror_loc", string.format("%.1f,%.1f,%.1f", right_location.X, right_location.Y, right_location.Z))
    heartbeat_field(parts, "right_mirror_rot", (function() local r=V234.effective_hand_rotation(Handed.Right);return string.format("%.1f,%.1f,%.1f",r.Pitch,r.Yaw,r.Roll) end)())
    heartbeat_field(parts, "visible_RIGHT_pose_approved", true)
    heartbeat_field(parts, "weapon_aim_reference_pose", "272.0,198.0,-192.0")
    heartbeat_field(parts, "aim_reference_active", valid(S.aim_reference_anchor))
    heartbeat_field(parts, "aim_reference_parent_is_RIGHT_hand_root", aim_reference_parent_is_right_root)
    heartbeat_field(parts, "aim_reference_captures", S.aim_reference_captures)
    heartbeat_field(parts, "aim_reference_failures", S.aim_reference_failures)
    heartbeat_field(parts, "forearm_overlay_present", _G.AbioticVR_IK and _G.AbioticVR_IK.status and _G.AbioticVR_IK.status().active or false)
    heartbeat_field(parts, "animation_pose_copy", false)
    local grip_shared = _G.AbioticFactorVR_V38
    heartbeat_field(parts, "one_hand_grip_enabled", type(grip_shared)=="table" and grip_shared.grip_pose_enabled==true or false)
    heartbeat_field(parts, "one_hand_grip_show_hand", type(grip_shared)=="table" and grip_shared.grip_pose_show_hand==true or false)
    heartbeat_field(parts, "one_hand_grip_pose_last", V234.grip_pose_last or "none")
    heartbeat_field(parts, "one_hand_grip_pose_applies", V234.grip_pose_applies or 0)
    heartbeat_field(parts, "one_hand_grip_pose_attempts", V234.grip_pose_attempts or 0)
    heartbeat_field(parts, "one_hand_grip_pose_failures", V234.grip_pose_failures or 0)
    heartbeat_field(parts, "one_hand_grip_bones", V234.grip_pose_bone_count or 0)
    heartbeat_field(parts, "one_hand_grip_finger_bones", V234.grip_pose_finger_bones or 0)
    heartbeat_field(parts, "one_hand_grip_native_donor", V234.grip_pose_native_donor or "none")
    heartbeat_field(parts, "one_hand_grip_native_donor_hits", V234.grip_pose_native_donor_hits or 0)
    heartbeat_field(parts, "one_hand_grip_strength_applied", V234.grip_pose_strength_applied or 0)
    heartbeat_field(parts, "one_hand_grip_neutral_captures", V234.grip_pose_neutral_captures or 0)
    heartbeat_field(parts, "one_hand_grip_moving_looks", V234.grip_pose_moving_looks or 0)
    heartbeat_field(parts, "one_hand_grip_strength_bones", V234.grip_pose_strength_bones or 0)
    heartbeat_field(parts, "one_hand_grip_last_error", V234.grip_pose_last_error or "none")
    heartbeat_field(parts, "grip_needs_refine", V234.grip_pose_needs_refine==true)
    heartbeat_field(parts, "grip_donor_joints", V234.grip_donor_joints or 0)
    heartbeat_field(parts, "grip_donor_total_motion_deg", V234.grip_donor_total_motion or 0)
    heartbeat_field(parts, "grip_donor_curled_joints", V234.grip_donor_curled_joints or 0)
    heartbeat_field(parts, "grip_donor_sample_error", V234.grip_donor_sample_error or "none")
    heartbeat_field(parts, "screen_effect_tree_walks", V234.screen_effect_cache and V234.screen_effect_cache.walks or 0)
    heartbeat_field(parts, "screen_effect_cache_hits", V234.screen_effect_cache and V234.screen_effect_cache.hits or 0)
    heartbeat_field(parts, "one_hand_grip_core_owner", "V38.17.2")
    heartbeat_field(parts, "one_hand_grip_settle_remaining", V234.grip_pose_settle_remaining or 0)
    heartbeat_field(parts, "one_hand_grip_settle_arms", V234.grip_pose_settle_arms or 0)
    heartbeat_field(parts, "one_hand_grip_settle_writes", V234.grip_pose_settle_writes or 0)
    heartbeat_field(parts, "one_hand_grip_settle_waits", V234.grip_pose_settle_waits or 0)
    heartbeat_field(parts, "one_hand_grip_hand_source", V234.grip_pose_hand_source or "none")
    heartbeat_field(parts, "one_hand_grip_hand_class", V234.grip_pose_hand_class or "unknown")
    heartbeat_field(parts, "one_hand_grip_api_available", V234.grip_pose_api_available == true)
    heartbeat_field(parts, "one_hand_grip_set_failures", V234.grip_pose_set_failures or 0)
    heartbeat_field(parts, "one_hand_grip_axis_failures", V234.grip_pose_axis_failures or 0)
    heartbeat_field(parts, "jbusfield_live_hand_anim", S.held_category=="ranged")
    heartbeat_field(parts, "jbusfield_live_hand_anim_attempts", V234.native_hand_anim_attempts or 0)
    heartbeat_field(parts, "jbusfield_live_hand_anim_updates", V234.native_hand_anim_updates or 0)
    heartbeat_field(parts, "jbusfield_live_hand_anim_failures", V234.native_hand_anim_failures or 0)
    heartbeat_field(parts, "jbusfield_live_hand_anim_callback_failures", V234.native_hand_anim_callback_failures or 0)
    heartbeat_field(parts, "jbusfield_live_hand_anim_callback_error", V234.native_hand_anim_callback_last_logged_error or "none")
    heartbeat_field(parts, "jbusfield_live_hand_anim_observed_writes", V234.native_hand_anim_observed_writes or 0)
    heartbeat_field(parts, "jbusfield_live_hand_anim_last_delta", string.format("%.3f",tonumber(V234.native_hand_anim_last_delta) or 0))
    heartbeat_field(parts, "jbusfield_live_hand_anim_mode", V234.native_hand_anim_compatibility==true and "compatibility" or "native")
    heartbeat_field(parts, "jbusfield_live_hand_anim_error", V234.native_hand_anim_last_error or "none")
    heartbeat_field(parts, "jbusfield_live_hand_anim_fp_tick_forces", V234.native_hand_anim_fp_tick_forces or 0)
    heartbeat_field(parts, "jbusfield_live_hand_anim_fp_tick_restores", V234.native_hand_anim_fp_tick_restores or 0)
    heartbeat_field(parts, "auto_weapon_grip_capture_attempts", V234.auto_weapon_grip_capture_attempts or 0)
    heartbeat_field(parts, "auto_weapon_grip_capture_successes", V234.auto_weapon_grip_capture_successes or 0)
    heartbeat_field(parts, "auto_weapon_grip_capture_failures", V234.auto_weapon_grip_capture_failures or 0)
    heartbeat_field(parts, "auto_weapon_grip_target_delta_cm", V234.auto_weapon_grip_target_delta_cm and string.format("%.2f",V234.auto_weapon_grip_target_delta_cm) or "n/a")
    heartbeat_field(parts, "auto_weapon_grip_writes", V234.auto_weapon_grip_writes or 0)
    heartbeat_field(parts, "auto_weapon_grip_write_failures", V234.auto_weapon_grip_write_failures or 0)
    heartbeat_field(parts, "auto_weapon_grip_last_error", V234.auto_weapon_grip_last_error or "none")
    heartbeat_field(parts, "weapon_grip_align_fast_writes", V234.grip_align_fast_writes or 0)
    heartbeat_field(parts, "weapon_grip_align_fast_failures", V234.grip_align_fast_failures or 0)
    heartbeat_field(parts, "weapon_grip_align_restores", V234.grip_align_restores or 0)
    heartbeat_field(parts, "weapon_grip_align_restore_failures", V234.grip_align_restore_failures or 0)
    heartbeat_field(parts, "one_hand_grip_alignment_rescues", V234.grip_pose_alignment_rescues or 0)
    heartbeat_field(parts, "weapon_grip_align_applies", V234.grip_align_applies or 0)
    heartbeat_field(parts, "weapon_grip_align_failures", V234.grip_align_failures or 0)
    heartbeat_field(parts, "weapon_grip_align_anchor", V234.grip_align_anchor or "none")
    heartbeat_field(parts, "weapon_grip_align_last", V234.grip_align_last or "0,0,0 / 0,0,0")
    heartbeat_field(parts, "weapon_grip_align_error", V234.grip_align_last_error or "none")
    heartbeat_field(parts, "ranged_loc", string.format("%.1f,%.1f,%.1f", S.settings.ranged_location.X, S.settings.ranged_location.Y, S.settings.ranged_location.Z))
    heartbeat_field(parts, "ranged_rot", string.format("%.1f,%.1f,%.1f", S.settings.ranged_rotation.Pitch, S.settings.ranged_rotation.Yaw, S.settings.ranged_rotation.Roll))
    heartbeat_field(parts, "melee_loc", string.format("%.1f,%.1f,%.1f", S.settings.melee_location.X, S.settings.melee_location.Y, S.settings.melee_location.Z))
    heartbeat_field(parts, "melee_rot", string.format("%.1f,%.1f,%.1f", S.settings.melee_rotation.Pitch, S.settings.melee_rotation.Yaw, S.settings.melee_rotation.Roll))
    heartbeat_field(parts, "hatchet_loc", string.format("%.1f,%.1f,%.1f", S.settings.hatchet_location.X, S.settings.hatchet_location.Y, S.settings.hatchet_location.Z))
    heartbeat_field(parts, "hatchet_rot", string.format("%.1f,%.1f,%.1f", S.settings.hatchet_rotation.Pitch, S.settings.hatchet_rotation.Yaw, S.settings.hatchet_rotation.Roll))
    heartbeat_field(parts, "laser_katana_loc", string.format("%.1f,%.1f,%.1f", S.settings.laser_katana_location.X, S.settings.laser_katana_location.Y, S.settings.laser_katana_location.Z))
    heartbeat_field(parts, "laser_katana_rot", string.format("%.1f,%.1f,%.1f", S.settings.laser_katana_rotation.Pitch, S.settings.laser_katana_rotation.Yaw, S.settings.laser_katana_rotation.Roll))
    heartbeat_field(parts, "held", S.held_category or "none")
    heartbeat_field(parts, "held_family", S.held_family or "none")
    heartbeat_field(parts, "held_asset", S.held_asset or "none")
    local exact_profile = current_exact_weapon_profile()
    heartbeat_field(parts, "exact_weapon_profile_active", exact_profile ~= nil)
    heartbeat_field(parts, "exact_weapon_profile_count", (function()
        local count = 0
        for _ in pairs(S.weapon_profiles) do count = count + 1 end
        return count
    end)())
    heartbeat_field(parts, "exact_weapon_profile_source", exact_profile and exact_profile.inherited_from or "none")
    heartbeat_field(parts, "exact_weapon_profile_explicit", exact_profile and exact_profile.explicit_saved == true or false)
    heartbeat_field(parts, "held_weapon_type_tag", exact_profile and exact_profile.type_tag or S.held_weapon_type_tag)
    heartbeat_field(parts, "held_owner_hand", S.held_owner_hand or "RIGHT")
    heartbeat_field(parts, "living_ranged", S.living_ranged_active == true)
    heartbeat_field(parts, "living_pose_updates", S.living_pose_updates or 0)
    heartbeat_field(parts, "pc_hud_scale", string.format("%.2f", tonumber(S.settings.pc_hud_scale) or 2.30))
    local type_profile = exact_profile and S.weapon_type_profiles[exact_profile.type_tag or ""] or nil
    heartbeat_field(parts, "weapon_type_profile_source", type_profile and type_profile.source_asset or "none")
    heartbeat_field(parts, "exact_weapon_profile_name", exact_profile and readable_weapon_asset_name(exact_profile, S.held_profile_key) or "none")
    heartbeat_field(parts, "exact_weapon_scale_multiplier", exact_profile and (tonumber(exact_profile.scale_multiplier) or 1.0) or 1.0)
    heartbeat_field(parts, "held_parent_relative_scale", S.held_scale
        and string.format("%.3f,%.3f,%.3f", S.held_scale.X, S.held_scale.Y, S.held_scale.Z)
        or "none")
    heartbeat_field(parts, "held_actual_world_scale", valid(S.held_visual) and V234.world_scale_text(S.held_visual) or "none")
    heartbeat_field(parts, "watch_actual_world_scale", valid(S.watch) and V234.world_scale_text(S.watch) or "none")
    heartbeat_field(parts, "left_HUD_anchor_world_scale", valid(S.left_wrist_hud_anchor) and V234.world_scale_text(S.left_wrist_hud_anchor) or "none")
    heartbeat_field(parts, "right_HUD_anchor_world_scale", valid(S.right_wrist_hud_anchor) and V234.world_scale_text(S.right_wrist_hud_anchor) or "none")
    heartbeat_field(parts, "held_scale_repairs", S.held_scale_repairs)
    heartbeat_field(parts, "held_scale_watchdog_repairs", S.held_scale_watchdog_repairs or 0)
    heartbeat_field(parts, "held_proxy_recreates", S.held_proxy_recreates or 0)
    heartbeat_field(parts, "held_item_center_repairs", S.held_item_center_repairs or 0)
    heartbeat_field(parts, "held_item_center_skips", S.held_item_center_skips or 0)
    heartbeat_field(parts, "held_item_center_anchor_source", S.held_item_center_anchor_source or "none")
    heartbeat_field(parts, "held_detach_grace_starts", S.held_detach_grace_starts or 0)
    heartbeat_field(parts, "held_detach_grace_recovers", S.held_detach_grace_recovers or 0)
    heartbeat_field(parts, "held_detach_grace_expires", S.held_detach_grace_expires or 0)
    heartbeat_field(parts, "held_contextual_descendant", S.held_contextual_descendant==true)
    heartbeat_field(parts, "held_contextual_holds", S.held_contextual_holds or 0)
    heartbeat_field(parts, "held_contextual_ui_holds", S.held_contextual_ui_holds or 0)
    heartbeat_field(parts, "shield_anchor_active", valid(S.shield_anchor))
    heartbeat_field(parts, "shield_anchor_captures", S.shield_anchor_captures or 0)
    heartbeat_field(parts, "shield_anchor_failures", S.shield_anchor_failures or 0)
    heartbeat_field(parts, "right_wrist_guard_repairs", V234.right_wrist_guard_repairs or 0)
    heartbeat_field(parts, "right_wrist_guard_last_delta", string.format("%.1f",tonumber(V234.right_wrist_guard_last_delta) or 0))
    heartbeat_field(parts, "native_cooking_scale", S.settings.native_cooking_scale or 1.00)
    heartbeat_field(parts, "native_cooking_cached", valid(S.native_cooking_widget))
    heartbeat_field(parts, "native_cooking_scale_repairs", S.native_cooking_scale_repairs or 0)
    heartbeat_field(parts, "held_mount_deferred_until_aim_reference", S.held_mount_deferred)
    heartbeat_field(parts, "held_orientation", S.held_orientation_mode)
    heartbeat_field(parts, "native_outline_world_driver", false)
    heartbeat_field(parts, "wrist_preview_enabled", (function()
        local enabled = {}
        for kind, value in pairs(S.settings.wrist_preview_enabled) do
            if value == true then table.insert(enabled, kind) end
        end
        table.sort(enabled)
        return #enabled > 0 and table.concat(enabled, ",") or "none"
    end)())
    heartbeat_field(parts, "wrist_preview_frames", (function() local count = 0 for _ in pairs(S.wrist_preview_frames) do count = count + 1 end return count end)())
    heartbeat_field(parts, "wrist_preview_creations", S.wrist_preview_creations)
    heartbeat_field(parts, "wrist_preview_failures", S.wrist_preview_failures)
    heartbeat_field(parts, "held_weapon_pose_copy", false)
    heartbeat_field(parts, "single_visible_weapon_owner", true)
    heartbeat_field(parts, "visual_proxy_parent_is_224607_aim_reference", held_parent_is_aim_reference)
    heartbeat_field(parts, "visual_proxy_parent_is_RIGHT_hand_r_gun", held_parent_is_right_hand)
    heartbeat_field(parts, "visual_proxy_controller_fallback", held_parent_is_right_controller)
    heartbeat_field(parts, "gameplay_source_stays_FPArms_r_gun", source_stays_on_fp_arms)
    heartbeat_field(parts, "gameplay_source_render", "{" .. component_render_signature(S.held_component) .. "}")
    heartbeat_field(parts, "aim_laser_enabled", S.settings.aim_laser_enabled)
    heartbeat_field(parts, "aim_laser_active", laser_active)
    heartbeat_field(parts, "aim_laser_count", S.native_reticle_overlay_count)
    heartbeat_field(parts, "aim_laser_origin", S.aim_laser_origin_mode)
    heartbeat_field(parts, "aim_laser_target", S.aim_laser_target_mode)
    heartbeat_field(parts, "native_reticle_overlay_count", S.native_reticle_overlay_count)
    heartbeat_field(parts, "native_reticle_scan_count", S.native_reticle_scan_count)
    heartbeat_field(parts, "native_reticle_scale", native_reticle_scale_value())
    heartbeat_field(parts, "native_reticle_color", native_reticle_color_entry().label)
    heartbeat_field(parts, "native_reticle_brightness", V234.native_reticle_brightness_value())
    heartbeat_field(parts, "native_reticle_recurring_scan", false)
    heartbeat_field(parts, "world_space_aim_dot", false)
    heartbeat_field(parts, "muzzle_alignment_deg", S.aim_alignment_degrees and string.format("%.2f", S.aim_alignment_degrees) or "n/a")
    heartbeat_field(parts, "projectile_effect_children_preserved", S.projectile_effect_repairs)
    heartbeat_field(parts,"fire_origin_source_aligned",V234.fire_origin.active~=nil)
    heartbeat_field(parts,"fire_origin_updates",V234.fire_origin.updates)
    heartbeat_field(parts,"native_fire_origin_enabled",V234.native_fire_origin_enabled)
    heartbeat_field(parts,"native_held_duplicates_hidden",V234.single_held_owner.hidden)
    heartbeat_field(parts,"fire_origin_failures",V234.fire_origin.failures)
    heartbeat_field(parts,"game_hold",V234.v218_how)
    heartbeat_field(parts,"game_hold_wrist_turned",V234.v219_wrist~=nil)
    heartbeat_field(parts,"game_hold_wrist_repairs",V234.v219_wrist_repairs or 0)
    heartbeat_field(parts,"true_aim_on",V234.true_aim.active~=nil)
    heartbeat_field(parts,"true_aim_frames",V234.true_aim.frames)
    heartbeat_field(parts,"true_aim_game_rest_turn_ok",V234.true_aim.center_ok)
    heartbeat_field(parts,"true_aim_helper_off_deg",V234.true_aim:check())
    heartbeat_field(parts,"true_aim_failures",V234.true_aim.failures)
    heartbeat_field(parts,"true_aim_recoil_peak_deg",string.format("%.1f",V234.true_aim.recoil_peak or 0))
    local projectile_origin=_G.AbioticFactorVR_V38.projectile_origin
    heartbeat_field(parts,"projectile_barrel_spawn_updates",projectile_origin and projectile_origin.corrected or 0)
    heartbeat_field(parts,"projectile_barrel_spawn_failures",projectile_origin and projectile_origin.failures or 0)
    heartbeat_field(parts, "right_hand_hidden", S.right_hand_hidden)
    heartbeat_field(parts, "right_hand_visibility_mode", S.settings.right_hand_visibility_mode)
    heartbeat_field(parts, "haptics_enabled", S.settings.haptics_enabled)
    heartbeat_field(parts, "haptics_intensity", S.settings.haptics_intensity)
    heartbeat_field(parts, "haptic_hold_enabled", S.settings.haptic_hold_enabled)
    heartbeat_field(parts, "haptic_use_enabled", S.settings.haptic_use_enabled)
    heartbeat_field(parts, "haptic_use_input", "RB_or_X_auto")
    heartbeat_field(parts, "pc_use_last_input", S.pc_use_last_input or "none")
    heartbeat_field(parts, "haptic_trigger_held", S.haptic_right_trigger_down)
    heartbeat_field(parts, "haptic_pulses", S.haptic_pulses)
    heartbeat_field(parts, "haptic_ranged_pulses", S.haptic_ranged_pulses)
    heartbeat_field(parts, "haptic_melee_pulses", S.haptic_melee_pulses)
    heartbeat_field(parts, "haptic_tool_pulses", S.haptic_tool_pulses)
    heartbeat_field(parts, "haptic_menu_pulses", S.haptic_menu_pulses)
    heartbeat_field(parts, "haptic_use_pulses", S.haptic_use_pulses)
    heartbeat_field(parts, "haptic_sustained_pulses", S.haptic_sustained_pulses)
    heartbeat_field(parts, "haptic_failures", S.haptic_failures)
    heartbeat_field(parts, "haptic_last_kind", S.haptic_last_kind)
    heartbeat_field(parts,"watch_face_mode",S.watch_face_mode)
    heartbeat_field(parts,"local_watch_face_open",V234.watch_proxy and V234.watch_proxy.current and V234.watch_proxy.current.face_open or false)
    heartbeat_field(parts,"profile_json_writes",V234.profile_save_queue.writes)
    heartbeat_field(parts,"profile_json_coalesced",V234.profile_save_queue.coalesced)
    heartbeat_field(parts, "watch_face_parented_to_body", watch_face_parented)
    heartbeat_field(parts, "watch_parented_to_LEFT_hand", valid(S.watch) and valid(visual_left)
        and safe_address(safe_property(S.watch, "AttachParent")) == safe_address(visual_left))
    heartbeat_field(parts, "watch_vehicle_baseline_preserves", S.watch_vehicle_baseline_preserves)
    heartbeat_field(parts, "watch_game_parent_restores", S.watch_game_parent_restores)
    heartbeat_field(parts, "watch_LEFT_parent_repairs", S.watch_left_parent_repairs)
    heartbeat_field(parts, "wrist_hotbar", valid(S.hotbar_component))
    heartbeat_field(parts, "wrist_hotbar_live_instance", S.hotbar_live_instance)
    heartbeat_field(parts, "wrist_hotbar_parent_is_watch", hotbar_parented_to_watch)
    heartbeat_field(parts, "wrist_hotbar_parent_is_stable_wrist", hotbar_parented_to_stable_wrist)
    heartbeat_field(parts, "left_wrist_hud_anchor", valid(S.left_wrist_hud_anchor))
    heartbeat_field(parts, "left_wrist_hud_anchor_creates", S.left_wrist_hud_anchor_creates)
    heartbeat_field(parts, "left_wrist_hud_anchor_failures", S.left_wrist_hud_anchor_failures)
    heartbeat_field(parts, "right_wrist_hud_anchor", valid(S.right_wrist_hud_anchor))
    heartbeat_field(parts, "right_wrist_hud_anchor_creates", S.right_wrist_hud_anchor_creates)
    heartbeat_field(parts, "right_wrist_hud_anchor_failures", S.right_wrist_hud_anchor_failures)
    heartbeat_field(parts, "wrist_hotbar_enabled", S.settings.floating_hotbar)
    heartbeat_field(parts, "wrist_hotbar_hand", V234.hand_from_setting(S.settings.hotbar_hand) == Handed.Left and "LEFT" or "RIGHT")
    heartbeat_field(parts, "right_wrist_socket", S.right_wrist_socket)
    heartbeat_field(parts, "right_wrist_socket_available", S.right_wrist_socket_available)
    heartbeat_field(parts, "wrist_hotbar_loc", string.format("%.3f,%.3f,%.3f", S.settings.hotbar_location.X, S.settings.hotbar_location.Y, S.settings.hotbar_location.Z))
    heartbeat_field(parts, "wrist_hotbar_rot", string.format("%.1f,%.1f,%.1f", S.settings.hotbar_rotation.Pitch, S.settings.hotbar_rotation.Yaw, S.settings.hotbar_rotation.Roll))
    heartbeat_field(parts, "wrist_hotbar_scale", S.settings.hotbar_scale)
    heartbeat_field(parts, "wrist_body", S.wrist_layers.body ~= nil and valid(S.wrist_layers.body.component))
    heartbeat_field(parts, "wrist_body_enabled", S.settings.floating_body)
    heartbeat_field(parts, "wrist_body_loc", string.format("%.3f,%.3f,%.3f", S.settings.body_location.X, S.settings.body_location.Y, S.settings.body_location.Z))
    heartbeat_field(parts, "wrist_body_rot", string.format("%.1f,%.1f,%.1f", S.settings.body_rotation.Pitch, S.settings.body_rotation.Yaw, S.settings.body_rotation.Roll))
    heartbeat_field(parts, "wrist_body_scale", S.settings.body_scale)
    heartbeat_field(parts, "wrist_temperature", S.wrist_layers.temperature ~= nil and valid(S.wrist_layers.temperature.component))
    heartbeat_field(parts, "wrist_temperature_enabled", S.settings.floating_temperature)
    heartbeat_field(parts, "wrist_temperature_loc", string.format("%.3f,%.3f,%.3f", S.settings.temperature_location.X, S.settings.temperature_location.Y, S.settings.temperature_location.Z))
    heartbeat_field(parts, "wrist_temperature_rot", string.format("%.1f,%.1f,%.1f", S.settings.temperature_rotation.Pitch, S.settings.temperature_rotation.Yaw, S.settings.temperature_rotation.Roll))
    heartbeat_field(parts, "wrist_temperature_scale", S.settings.temperature_scale)
    heartbeat_field(parts, "wrist_ammo", S.wrist_layers.ammo ~= nil and valid(S.wrist_layers.ammo.component))
    heartbeat_field(parts, "wrist_ammo_enabled", S.settings.floating_ammo)
    heartbeat_field(parts, "wrist_ammo_loc", string.format("%.3f,%.3f,%.3f", S.settings.ammo_location.X, S.settings.ammo_location.Y, S.settings.ammo_location.Z))
    heartbeat_field(parts, "wrist_ammo_rot", string.format("%.1f,%.1f,%.1f", S.settings.ammo_rotation.Pitch, S.settings.ammo_rotation.Yaw, S.settings.ammo_rotation.Roll))
    heartbeat_field(parts, "wrist_ammo_scale", S.settings.ammo_scale)
    local mounted_hud_layers = 0
    for _, kind in ipairs(HUD_LAYER_ORDER) do
        local layer = S.wrist_layers[kind]
        if layer ~= nil and valid(layer.component) then mounted_hud_layers = mounted_hud_layers + 1 end
        local spec = wrist_layer_spec(kind)
        heartbeat_field(parts, "hud_" .. kind .. "_mounted", layer ~= nil and valid(layer.component))
        heartbeat_field(parts, "hud_" .. kind .. "_hand", spec ~= nil and (spec.hand == Handed.Left and "LEFT" or "RIGHT") or "n/a")
        heartbeat_field(parts, "hud_" .. kind .. "_profile", spec ~= nil and string.format(
            "%.3f,%.3f,%.3f / %.1f,%.1f,%.1f / %s",
            spec.location.X, spec.location.Y, spec.location.Z,
            spec.rotation.Pitch, spec.rotation.Yaw, spec.rotation.Roll,
            tostring(spec.scale)) or "n/a")
    end
    heartbeat_field(parts, "arm_wrist_hud_layers_mounted", mounted_hud_layers)
    heartbeat_field(parts, "face_hud_widgets_hidden", S.hidden_hud_count)
    heartbeat_field(parts, "vr_screen_effects_hidden", S.settings.hide_screen_effects)
    heartbeat_field(parts, "vr_pointer_enabled", S.settings.vr_pointer_enabled)
    heartbeat_field(parts, "vr_pointer_active", S.vr_pointer_active)
    heartbeat_field(parts, "vr_pointer_menu", S.vr_pointer_menu)
    heartbeat_field(parts, "vr_pointer_mode", S.vr_pointer_mode)
    heartbeat_field(parts, "vr_pointer_hand", S.settings.vr_pointer_hand == 1 and "LEFT" or "RIGHT")
    heartbeat_field(parts, "vr_pointer_visual", S.vr_pointer_mode == "world_widget"
        and "pc_surface_reticle_only" or "native_reticle_only")
    heartbeat_field(parts, "vr_pointer_look_guarded", S.vr_pointer_look_guarded)
    heartbeat_field(parts, "vr_pointer_look_changed", S.vr_pointer_look_changed)
    heartbeat_field(parts, "hud_follows_view", S.settings.hud_follows_view)
    heartbeat_field(parts, "vr_pointer_clicks", S.vr_pointer_clicks)
    local pointer_status = {}
    pcall(function() pointer_status = vrMouse.getStatus() or {} end)
    heartbeat_field(parts, "vr_pointer_pose_source", pointer_status.pose_source or "unknown")
    heartbeat_field(parts, "vr_pointer_pose_updates", pointer_status.updates or 0)
    heartbeat_field(parts, "vr_pointer_pose_anchor_creates", pointer_status.pose_anchor_creates or 0)
    heartbeat_field(parts, "vr_pointer_pose_failures", pointer_status.pose_failures or 0)
    heartbeat_field(parts, "vr_pointer_projection_failures", pointer_status.projection_failures or 0)
    heartbeat_field(parts, "vr_pointer_projection_mode", pointer_status.projection_mode or "unknown")
    heartbeat_field(parts, "vr_pointer_reticle_tracking", pointer_status.reticle_tracking == true)
    heartbeat_field(parts, "vr_pointer_projection_clamps", pointer_status.projection_clamps or 0)
    heartbeat_field(parts, "vr_pointer_aim_mode", pointer_status.aim_mode or "none")
    heartbeat_field(parts, "vr_pointer_cursor_source", pointer_status.pointer_source or "none")
    heartbeat_field(parts, "vr_pointer_source_switches", pointer_status.pointer_source_switches or 0)
    heartbeat_field(parts, "vr_pointer_head_frames", pointer_status.pointer_head_frames or 0)
    heartbeat_field(parts, "vr_pointer_controller_frozen", pointer_status.pointer_frozen == true)
    heartbeat_field(parts, "vr_pointer_aim_turned", pointer_status.aim_turned or 0)
    heartbeat_field(parts, "vr_pointer_hmd_anchor_creates", pointer_status.hmd_anchor_creates or 0)
    heartbeat_field(parts, "vr_pointer_hmd_failures", pointer_status.hmd_failures or 0)
    heartbeat_field(parts, "vr_pointer_viewport", string.format("%sx%s@%s",
        tostring(pointer_status.viewport_x or "nil"),
        tostring(pointer_status.viewport_y or "nil"),
        tostring(pointer_status.viewport_scale or "nil")))
    heartbeat_field(parts, "vr_pointer_cursor_uv", string.format("%s,%s",
        tostring(pointer_status.last_u or "nil"),
        tostring(pointer_status.last_v or "nil")))
    heartbeat_field(parts, "native_reticle_pointer_active", S.native_reticle_pointer_active)
    heartbeat_field(parts, "native_reticle_pointer_updates", S.native_reticle_pointer_updates)
    heartbeat_field(parts, "native_reticle_pointer_restores", S.native_reticle_pointer_restores)
    heartbeat_field(parts, "native_reticle_pointer_failures", S.native_reticle_pointer_failures)
    heartbeat_field(parts, "vr_pointer_world_widget_active", pointer_status.world_widget_active == true)
    heartbeat_field(parts, "vr_pointer_world_target", S.vr_pointer_world_target_name)
    heartbeat_field(parts, "pc_overlay_active", S.pc_overlay_active)
    heartbeat_field(parts, "pc_overlay_activations", S.pc_overlay_activations)
    heartbeat_field(parts, "pc_overlay_restores", S.pc_overlay_restores)
    heartbeat_field(parts, "pc_overlay_failures", S.pc_overlay_failures)
    heartbeat_field(parts, "pc_overlay_centered", S.pc_overlay_centered==true)
    heartbeat_field(parts, "pc_overlay_center_method", S.pc_overlay_center_method or "none")
    heartbeat_field(parts, "pc_overlay_center", tostring(S.pc_overlay_center_x or "n/a")..","..tostring(S.pc_overlay_center_y or "n/a"))
    heartbeat_field(parts, "pc_overlay_center_failures", S.pc_overlay_center_failures or 0)
    heartbeat_field(parts, "pc_overlay_size_source", S.pc_overlay_size_source or "none")
    heartbeat_field(parts, "pc_overlay_effective_scale", S.pc_overlay_effective_scale or 1.0)
    heartbeat_field(parts, "pc_look_axis_blocks", S.pc_look_axis_blocks or 0)
    heartbeat_field(parts, "pc_view_rotation_lock_active", type(S.pc_view_rotation_lock)=="table")
    heartbeat_field(parts, "pc_view_rotation_lock_captures", S.pc_view_rotation_lock_captures or 0)
    heartbeat_field(parts, "pc_view_rotation_lock_repairs", S.pc_view_rotation_lock_repairs or 0)
    heartbeat_field(parts, "pc_view_rotation_lock_failures", S.pc_view_rotation_lock_failures or 0)
    heartbeat_field(parts, "pointer_look_assertions", S.vr_pointer_look_assertions or 0)
    heartbeat_field(parts, "pointer_look_releases", S.vr_pointer_look_releases or 0)
    heartbeat_field(parts, "pointer_look_release_still_ignored", S.vr_pointer_look_release_still_ignored or 0)
    heartbeat_field(parts, "pc_use_arms", S.pc_use_arms)
    heartbeat_field(parts, "pc_use_armed", os.clock() <= (tonumber(S.pc_use_arm_until) or 0.0))
    heartbeat_field(parts, "pc_cursor_updates", S.pc_cursor_updates)
    heartbeat_field(parts, "vr_pointer_world_scans", S.vr_pointer_world_scans)
    heartbeat_field(parts, "vr_pointer_world_activation_scans", S.vr_pointer_world_activation_scans)
    heartbeat_field(parts, "vr_pointer_world_matches", S.vr_pointer_world_matches)
    heartbeat_field(parts, "vr_pointer_world_arm_failures", S.vr_pointer_world_arm_failures)
    heartbeat_field(parts, "vr_pointer_world_last_best_score", S.vr_pointer_world_last_score)
    heartbeat_field(parts, "vr_pointer_world_last_best", string.sub(
        tostring(S.vr_pointer_world_last_best or "none"),
        1,
        160
    ))
    heartbeat_field(parts, "vr_pointer_world_widget_hovering", pointer_status.world_widget_hovering == true)
    heartbeat_field(parts, "vr_pointer_world_widget_hover_updates", pointer_status.world_widget_hover_updates or 0)
    heartbeat_field(parts, "vr_pointer_world_widget_presses", pointer_status.world_widget_presses or 0)
    heartbeat_field(parts, "vr_pointer_world_widget_click_activations", pointer_status.world_widget_click_activations or 0)
    heartbeat_field(parts, "vr_pointer_world_widget_press_misses", pointer_status.world_widget_press_misses or 0)
    heartbeat_field(parts, "vr_pointer_world_widget_failures", pointer_status.world_widget_failures or 0)
    heartbeat_field(parts, "vr_pointer_direct_hit_active", pointer_status.world_widget_direct_hit_active == true)
    heartbeat_field(parts, "vr_pointer_direct_hits", pointer_status.world_widget_direct_hits or 0)
    heartbeat_field(parts, "vr_pointer_direct_misses", pointer_status.world_widget_direct_misses or 0)
    heartbeat_field(parts, "vr_pointer_direct_failures", pointer_status.world_widget_direct_failures or 0)
    heartbeat_field(parts, "full_menus_world_detached", false)
    heartbeat_field(parts, "menu_presentation", S.settings.hud_follows_view == true
        and "headset_view_locked_viewport" or "native_viewport")
    heartbeat_field(parts, "ui_follow_view_enforced", S.settings.hud_follows_view == true)
    heartbeat_field(parts, "vr_pointer_rearms", S.vr_pointer_rearms)
    heartbeat_field(parts, "vr_pointer_session_arms", S.vr_pointer_session_arms)
    heartbeat_field(parts, "vr_pointer_idle_tracking_disables", S.vr_pointer_idle_tracking_disables)
    heartbeat_field(parts, "vr_pointer_panel_checks", S.vr_pointer_panel_checks)
    heartbeat_field(parts, "vr_pointer_panel_detections", S.vr_pointer_panel_detections)
    heartbeat_field(parts, "vr_pointer_detected_panel", S.vr_pointer_detected_panel)
    heartbeat_field(parts, "respawn_window_active", S.respawn_window_active==true)
    heartbeat_field(parts, "respawn_window_match", S.respawn_window_match or "none")
    heartbeat_field(parts, "respawn_window_scans", S.respawn_window_scans or 0)
    heartbeat_field(parts, "respawn_stick_pulses", V234.respawn_nav.pulses)
    heartbeat_field(parts, "vr_hud_opacity", V234.hud_opacity_value())
    heartbeat_field(parts, "menu_huds_with_opacity", S.menu_hud_count)
    heartbeat_field(parts, "nested_hud_widget_scans", S.hud_widget_scan_count)
    heartbeat_field(parts, "widget_listings_skipped_nothing_new", S.v201_skips or 0)
    heartbeat_field(parts, "physical_watch_opacity_changed", false)
    heartbeat_field(parts, "ammo_component_rot", ammo_actual_rot and string.format("%.1f,%.1f,%.1f", ammo_actual_rot.Pitch, ammo_actual_rot.Yaw, ammo_actual_rot.Roll) or "n/a")
    heartbeat_field(parts, "ammo_component_scale", ammo_actual_scale and string.format("%.4f,%.4f,%.4f", ammo_actual_scale.X, ammo_actual_scale.Y, ammo_actual_scale.Z) or "n/a")
    heartbeat_field(parts, "lifecycle_transition", S.transition_active)
    heartbeat_field(parts, "pawn_source", S.pawn_resolution)
    heartbeat_field(parts, "hand_recoveries", S.hand_recovery_successes)
    heartbeat_field(parts, "client_restart_events", S.client_restart_count)
    heartbeat_field(parts, "controller_roots_current_world", controller_roots_current)
    heartbeat_field(parts, "controller_world_rebuilds", S.controller_world_rebuilds)
    heartbeat_field(parts,"game_tick_avg_ms",string.format("%.2f",1000*(V234.fit_tick_seconds or 0)/math.max(1,V234.fit_tick_count or 0)))
    heartbeat_field(parts,"game_tick_max_ms",string.format("%.2f",1000*(V234.fit_tick_max or 0)))
    heartbeat_field(parts,"game_ticks_over_25ms",V234.fit_tick_over25 or 0)
    heartbeat_field(parts, "left_render", "{" .. component_render_signature(visual_left) .. "}")
    heartbeat_field(parts, "right_render", "{" .. component_render_signature(visual_right) .. "}")
    heartbeat_field(parts, "held_render", "{" .. component_render_signature(S.held_visual) .. "}")
    heartbeat_field(parts, "left_controller_render", "{" .. component_render_signature(left_controller) .. "}")
    heartbeat_field(parts, "right_controller_render", "{" .. component_render_signature(right_controller) .. "}")
    heartbeat_field(parts, "render_guard_repairs", S.render_guard_repairs)
    heartbeat_field(parts, "render_guard_passes", S.render_guard_passes)
    heartbeat_field(parts, "render_guard_skipped_healthy", S.render_guard_skipped_healthy)
    heartbeat_field(parts, "render_guard_hidden_skips", S.render_guard_hidden_skips)
    heartbeat_field(parts, "render_guard_hidden_repairs", S.render_guard_hidden_repairs)
    heartbeat_field(parts, "render_guard_interval", S.render_guard_interval)
    local guard_label_parts = {}
    for guard_label, guard_count in pairs(S.render_guard_by_label or {}) do
        guard_label_parts[#guard_label_parts + 1] = tostring(guard_label) .. ":" .. tostring(guard_count)
    end
    table.sort(guard_label_parts)
    heartbeat_field(parts, "render_guard_by_label", #guard_label_parts > 0 and table.concat(guard_label_parts, ",") or "none")
    heartbeat_field(parts, "a_raw_seen", S.a_raw_seen)
    heartbeat_field(parts, "a_action_seen", S.a_action_seen)
    heartbeat_field(parts, "a_restored", S.a_restore_seen)
    heartbeat_field(parts, "a_press_repairs", S.a_press_repairs)
    heartbeat_field(parts, "a_repair_edges", S.a_repair_edges)
    heartbeat_field(parts, "a_repair_polls_remaining", S.a_repair_polls)
    heartbeat_field(parts, "a_release_repairs", S.a_release_repairs)
    heartbeat_field(parts, "a_menu_confirm_clicks", S.a_menu_confirm_clicks or 0)
    heartbeat_field(parts, "respawn_click_pulses", S.respawn_click_pulses or 0)
    heartbeat_field(parts, "respawn_click_failures", S.respawn_click_failures or 0)
    heartbeat_field(parts, "viewport_native_mouse_presses", S.vr_pointer_native_mouse_presses or 0)
    heartbeat_field(parts, "viewport_native_mouse_releases", S.vr_pointer_native_mouse_releases or 0)
    heartbeat_field(parts, "menu_trigger_guarded_zero_polls", V234.menu_trigger.guarded_zero_polls)
    heartbeat_field(parts, "dpad_touch_emulation_suppressed", configui.getValue("afjb_v382930_dpad_touch_off")==true)
    heartbeat_field(parts, "dpad_touch_reassertions", S.dpad_touch_repairs or 0)
    heartbeat_field(parts, "viewport_native_mouse_failures", S.vr_pointer_native_mouse_failures or 0)
    heartbeat_field(parts, "viewport_native_mouse_fallbacks", S.vr_pointer_native_mouse_fallbacks or 0)
    heartbeat_field(parts, "thumb_axes_mutated_by_adapter", S.pc_overlay_active==true)
    heartbeat_field(parts, "thumb_axes_mutation_scope", "pc_viewport_only")
    log(table.concat(parts))
end

local panel = {
    {
        panelLabel = "Advanced - Weapon Defaults",
        -- Reuse V19's settings file so the user's working calibration carries
        -- forward. FACTORY_DEFAULTS still provides a fixed per-setting reset.
        saveFile = "abiotic_jbusfield_hands_v19_per_weapon_melee_ammo_fix",
        layout = {
            { widgetType = "text", label = "Weapons, watch and wrist HUD. Calibrate controller hands in the separate Hands page." },
            { widgetType = "text", label = "Adjust LEFT and RIGHT controller hands in Hands - Controller Calibration." },
            { widgetType = "new_line" },

            -- Legacy saved rows remain loaded but are hidden. The new direct
            -- calibration page uses their effective pose as its migration source.
            { widgetType="drag_float3", id="afjb_v23810_both_location", isHidden=true, initialValue={0.150,0,0} },
            { widgetType="drag_float3", id="afjb_v23810_left_location", isHidden=true, initialValue={0,0,0} },
            { widgetType="drag_float3", id="afjb_v23810_left_rotation", isHidden=true, initialValue={178,-107,179} },
            { widgetType="drag_float3", id="afjb_v23810_right_location_delta", isHidden=true, initialValue={0,0,0} },
            { widgetType="drag_float3", id="afjb_v23810_right_rotation_delta", isHidden=true, initialValue={204,-212,2} },
            { widgetType="checkbox", id="afjb_v3111_live_left_enabled", isHidden=true, initialValue=false },
            { widgetType="drag_float3", id="afjb_v3111_live_left_location", isHidden=true, initialValue={0,0,0} },
            { widgetType="drag_float3", id="afjb_v3111_live_left_rotation", isHidden=true, initialValue={0,0,0} },
            { widgetType="button", id="afjb_v3111_live_left_clear", isHidden=true },
            { widgetType="new_line" },

            { widgetType = "text", label = "WEAPONS - one local-only proxy stays on the exact-224607 RIGHT-hand gun-aim reference." },
            { widgetType = "combo", id = "afjb_v23811_right_hand_visibility", label = "RIGHT hand visibility while holding items", selections = { "Always show hand", "Hide for ranged weapons only", "Hide for every held item" }, initialValue = 3, width = 280 },
            { widgetType = "same_line" }, { widgetType = "button", id = "afjb_v20_reset_show_right_hand", label = "Reset only this setting", size = { 150, 24 } },
            { widgetType = "drag_float3", id = "afjb_v2_ranged_location", label = "RANGED weapon position: Forward/Back [X] | Right/Left [Y] | Up/Down [Z]", speed = 0.25, range = { -120.0, 120.0 }, initialValue = { -0.2, 0.4, 0.1 }, width = 300 },
            { widgetType = "same_line" }, { widgetType = "button", id = "afjb_v20_reset_ranged_location", label = "Reset only this setting", size = { 150, 24 } },
            { widgetType = "drag_float3", id = "afjb_v2_ranged_rotation", label = "RANGED weapon direction: Aim Up/Down [Pitch] | Aim Right/Left [Yaw] | Barrel Tilt [Roll]", speed = 1.0, range = { -180.0, 180.0 }, initialValue = { 0.0, -180.0, 75.0 }, width = 300 },
            { widgetType = "same_line" }, { widgetType = "button", id = "afjb_v20_reset_ranged_rotation", label = "Reset only this setting", size = { 150, 24 } },
            { widgetType = "checkbox", id = "afjb_v12_aim_laser", label = "Enlarge + brighten native RIGHT reticle (cached; no aim laser)", initialValue = true },
            { widgetType = "same_line" }, { widgetType = "button", id = "afjb_v20_reset_aim_laser", label = "Reset only this setting", size = { 150, 24 } },
            { widgetType = "drag_float", id = "afjb_v2385_native_reticle_scale", label = "Native RIGHT reticle size multiplier (3x default)", speed = 0.05, range = { 1.0, 6.0 }, initialValue = 3.0, width = 300 },
            { widgetType = "same_line" }, { widgetType = "button", id = "afjb_v2385_reset_reticle_scale", label = "Reset only this setting", size = { 150, 24 } },
            { widgetType = "drag_float3", id = "afjb_v2_melee_location", label = "NORMAL MELEE position: Forward/Back [X] | Right/Left [Y] | Up/Down [Z]", speed = 0.25, range = { -120.0, 120.0 }, initialValue = { -0.3, 0.6, 0.1 }, width = 300 },
            { widgetType = "same_line" }, { widgetType = "button", id = "afjb_v20_reset_melee_location", label = "Reset only this setting", size = { 150, 24 } },
            { widgetType = "drag_float3", id = "afjb_v2_melee_rotation", label = "NORMAL MELEE direction: Tip Up/Down [Pitch] | Turn Right/Left [Yaw] | Handle Tilt [Roll]", speed = 1.0, range = { -180.0, 180.0 }, initialValue = { -67.0, 85.0, -180.0 }, width = 300 },
            { widgetType = "same_line" }, { widgetType = "button", id = "afjb_v20_reset_melee_rotation", label = "Reset only this setting", size = { 150, 24 } },
            { widgetType = "text", label = "Equip a matching exceptional weapon before tuning. These two families do not move normal melee or ranged weapons." },
            { widgetType = "drag_float3", id = "afjb_v19_hatchet_location", label = "HATCHET / AXE CLASS position: Forward/Back [X] | Right/Left [Y] | Up/Down [Z]", speed = 0.10, range = { -120.0, 120.0 }, initialValue = { -0.3, 1.4, 0.1 }, width = 300 },
            { widgetType = "same_line" }, { widgetType = "button", id = "afjb_v20_reset_hatchet_location", label = "Reset only this setting", size = { 150, 24 } },
            { widgetType = "drag_float3", id = "afjb_v19_hatchet_rotation", label = "HATCHET / AXE CLASS direction: Head Up/Down [Pitch] | Turn Right/Left [Yaw] | Handle Tilt [Roll]", speed = 1.0, range = { -180.0, 180.0 }, initialValue = { -67.0, 98.0, -180.0 }, width = 300 },
            { widgetType = "same_line" }, { widgetType = "button", id = "afjb_v20_reset_hatchet_rotation", label = "Reset only this setting", size = { 150, 24 } },
            { widgetType = "drag_float3", id = "afjb_v19_laser_katana_location", label = "LASER KATANA / TECH SCEPTRE CLASS position: Forward/Back [X] | Right/Left [Y] | Up/Down [Z]", speed = 0.10, range = { -120.0, 120.0 }, initialValue = { 2.8, 4.7, 1.5 }, width = 300 },
            { widgetType = "same_line" }, { widgetType = "button", id = "afjb_v20_reset_laser_katana_location", label = "Reset only this setting", size = { 150, 24 } },
            { widgetType = "drag_float3", id = "afjb_v19_laser_katana_rotation", label = "LASER KATANA / TECH SCEPTRE direction: Blade Up/Down [Pitch] | Turn Right/Left [Yaw] | Handle Tilt [Roll]", speed = 1.0, range = { -180.0, 180.0 }, initialValue = { -44.0, 166.0, -159.0 }, width = 300 },
            { widgetType = "same_line" }, { widgetType = "button", id = "afjb_v20_reset_laser_katana_rotation", label = "Reset only this setting", size = { 150, 24 } },
            { widgetType = "new_line" },
            { widgetType = "text", label = "EXACT and automatic type-tag adjustments are on the Advanced - Per-Weapon Profiles tab. Family values above remain fallback baselines." },
            { widgetType = "new_line" },

            { widgetType = "text", label = "WATCH - body, live face and light stay together on the LEFT wrist." },
            { widgetType = "button", id = "afjb_v382961_snap_watch", label = "Snap WHOLE watch to corrected LEFT wrist", size = { 350, 28 } },
            { widgetType = "combo", id = "afjb_v382965_watch_face_mode", label = "Watch face", selections = {"Native game toggle", "Always OFF", "Always ON"}, initialValue = 1, width = 250 },
            { widgetType = "text", label = "Native mode follows the game's watch toggle. OFF pauses the local face's rendering and ticking; watch body stays visible." },
            { widgetType = "checkbox", id = "afjb_v382961_watch_proxy_enabled", label = "Use snapped local watch body and live face", initialValue = false },
            { widgetType = "drag_float3", id = "afjb_v2_watch_location", label = "WATCH assembly position: Forward/Back [X] | Right/Left [Y] | Up/Down [Z]", speed = 0.1, range = { -30.0, 30.0 }, initialValue = { 0.0, 0.0, 0.0 }, width = 300 },
            { widgetType = "same_line" }, { widgetType = "button", id = "afjb_v20_reset_watch_location", label = "Reset only this setting", size = { 150, 24 } },
            { widgetType = "drag_float3", id = "afjb_v2_watch_rotation", label = "WATCH assembly direction: Face Up/Down [Pitch] | Turn Right/Left [Yaw] | Tilt [Roll]", speed = 0.5, range = { -180.0, 180.0 }, initialValue = { 0.0, 0.0, 0.0 }, width = 300 },
            { widgetType = "same_line" }, { widgetType = "button", id = "afjb_v20_reset_watch_rotation", label = "Reset only this setting", size = { 150, 24 } },
            { widgetType = "button", id = "afjb_v382962_snap_watch_face", label = "Snap FACE to watch (keep body position)", size = { 340, 28 } },
            { widgetType = "checkbox", id = "afjb_v382962_watch_face_snap_enabled", label = "Fit live face to watch mesh", initialValue = true },
            { widgetType = "drag_float3", id = "afjb_v2_watch_face_location", label = "WATCH face fine tune: Forward/Back [X] | Right/Left [Y] | Up/Down [Z]", speed = 0.05, range = { -10.0, 10.0 }, initialValue = { 0.0, 0.0, 0.0 }, width = 300 },
            { widgetType = "same_line" }, { widgetType = "button", id = "afjb_v20_reset_watch_face_location", label = "Reset only this setting", size = { 150, 24 } },
            { widgetType = "drag_float3", id = "afjb_v2_watch_face_rotation", label = "WATCH face direction fine tune: Face Up/Down [Pitch] | Turn Right/Left [Yaw] | Tilt [Roll]", speed = 0.5, range = { -90.0, 90.0 }, initialValue = { 0.0, 0.0, 0.0 }, width = 300 },
            { widgetType = "same_line" }, { widgetType = "button", id = "afjb_v20_reset_watch_face_rotation", label = "Reset only this setting", size = { 150, 24 } },
            { widgetType = "new_line" },

            { widgetType = "text", label = "ARM/WRIST HOTBAR - Abiotic's live hotbar can mount to either controller-tracked wrist." },
            { widgetType = "checkbox", id = "afjb_v3_wrist_hotbar", label = "Enable arm/wrist hotbar", initialValue = false },
            { widgetType = "same_line" }, { widgetType = "button", id = "afjb_v20_reset_wrist_hotbar", label = "Reset only this setting", size = { 150, 24 } },
            { widgetType = "checkbox", id = "afjb_v3112_hotbar_preview", label = "Show HOTBAR adjustment outline", initialValue = false },
            { widgetType = "combo", id = "afjb_v22_hotbar_hand", label = "HOTBAR attachment", selections = { "LEFT arm / wrist", "RIGHT arm / wrist" }, initialValue = 1, width = 220 },
            { widgetType = "same_line" }, { widgetType = "button", id = "afjb_v22_reset_hotbar_hand", label = "Reset only this setting", size = { 150, 24 } },
            { widgetType = "drag_float3", id = "afjb_v3_hotbar_location", label = "WRIST HOTBAR position: Forward/Back [X] | Right/Left [Y] | Up/Down [Z]", speed = 0.10, range = { -50.0, 50.0 }, initialValue = xyz(FACTORY_DEFAULTS.hotbar_location), width = 300 },
            { widgetType = "same_line" }, { widgetType = "button", id = "afjb_v20_reset_hotbar_location", label = "Reset only this setting", size = { 150, 24 } },
            { widgetType = "drag_float3", id = "afjb_v3_hotbar_rotation", label = "WRIST HOTBAR direction: Face Up/Down [Pitch] | Turn Right/Left [Yaw] | Tilt [Roll]", speed = 1.0, range = { -180.0, 180.0 }, initialValue = { 17.0, 89.0, -92.0 }, width = 300 },
            { widgetType = "same_line" }, { widgetType = "button", id = "afjb_v20_reset_hotbar_rotation", label = "Reset only this setting", size = { 150, 24 } },
            { widgetType = "drag_float", id = "afjb_v3_hotbar_scale", label = "WRIST HOTBAR size/scale", speed = 0.0005, range = { 0.001, 0.100 }, initialValue = 0.049, width = 300 },
            { widgetType = "same_line" }, { widgetType = "button", id = "afjb_v20_reset_hotbar_scale", label = "Reset only this setting", size = { 150, 24 } },
            { widgetType = "new_line" },

            { widgetType = "text", label = "ARM/WRIST TEMPERATURE - the body diagram has a dedicated profile in the HUD placement panel." },
            { widgetType = "checkbox", id = "afjb_v5_wrist_temperature", label = "Enable cold/hot arm/wrist layer", initialValue = true },
            { widgetType = "same_line" }, { widgetType = "button", id = "afjb_v20_reset_wrist_temperature", label = "Reset only this setting", size = { 150, 24 } },
            { widgetType = "checkbox", id = "afjb_v3112_temperature_preview", label = "Show COLD/HOT adjustment outline", initialValue = false },
            { widgetType = "combo", id = "afjb_v22_temperature_hand", label = "COLD/HOT attachment", selections = { "LEFT arm / wrist", "RIGHT arm / wrist" }, initialValue = 1, width = 220 },
            { widgetType = "same_line" }, { widgetType = "button", id = "afjb_v22_reset_temperature_hand", label = "Reset only this setting", size = { 150, 24 } },
            { widgetType = "drag_float3", id = "afjb_v5_temperature_location", label = "COLD/HOT position: Forward/Back [X] | Right/Left [Y] | Up/Down [Z]", speed = 0.10, range = { -50.0, 50.0 }, initialValue = xyz(FACTORY_DEFAULTS.temperature_location), width = 300 },
            { widgetType = "same_line" }, { widgetType = "button", id = "afjb_v20_reset_temperature_location", label = "Reset only this setting", size = { 150, 24 } },
            { widgetType = "drag_float3", id = "afjb_v5_temperature_rotation", label = "COLD/HOT direction: Face Up/Down [Pitch] | Turn Right/Left [Yaw] | Tilt [Roll]", speed = 1.0, range = { -180.0, 180.0 }, initialValue = { 15.0, 93.0, -93.0 }, width = 300 },
            { widgetType = "same_line" }, { widgetType = "button", id = "afjb_v20_reset_temperature_rotation", label = "Reset only this setting", size = { 150, 24 } },
            { widgetType = "drag_float", id = "afjb_v5_temperature_scale", label = "COLD/HOT size/scale", speed = 0.0005, range = { 0.001, 0.100 }, initialValue = 0.05, width = 300 },
            { widgetType = "same_line" }, { widgetType = "button", id = "afjb_v20_reset_temperature_scale", label = "Reset only this setting", size = { 150, 24 } },
            { widgetType = "new_line" },

            { widgetType = "text", label = "ARM/WRIST AMMO - live ammo/magazine HUD can follow either hand." },
            { widgetType = "checkbox", id = "afjb_v5_wrist_ammo", label = "Enable ammo arm/wrist layer", initialValue = true },
            { widgetType = "same_line" }, { widgetType = "button", id = "afjb_v20_reset_wrist_ammo", label = "Reset only this setting", size = { 150, 24 } },
            { widgetType = "checkbox", id = "afjb_v3112_ammo_preview", label = "Show AMMO adjustment outline", initialValue = false },
            { widgetType = "combo", id = "afjb_v22_ammo_hand", label = "AMMO attachment", selections = { "LEFT arm / wrist", "RIGHT arm / wrist" }, initialValue = 2, width = 220 },
            { widgetType = "same_line" }, { widgetType = "button", id = "afjb_v22_reset_ammo_hand", label = "Reset only this setting", size = { 150, 24 } },
            { widgetType = "drag_float3", id = "afjb_v5_ammo_location", label = "AMMO position: Forward/Back [X] | Right/Left [Y] | Up/Down [Z]", speed = 0.10, range = { -40.0, 40.0 }, initialValue = { -30.3, 1.1, 29.9 }, width = 300 },
            { widgetType = "same_line" }, { widgetType = "button", id = "afjb_v20_reset_ammo_location", label = "Reset only this setting", size = { 150, 24 } },
            { widgetType = "drag_float3", id = "afjb_v5_ammo_rotation", label = "AMMO direction: Face Up/Down [Pitch] | Turn Right/Left [Yaw] | Tilt [Roll]", speed = 1.0, range = { -180.0, 180.0 }, initialValue = { -7.0, 54.0, 116.0 }, width = 300 },
            { widgetType = "same_line" }, { widgetType = "button", id = "afjb_v20_reset_ammo_rotation", label = "Reset only this setting", size = { 150, 24 } },
            { widgetType = "drag_float", id = "afjb_v5_ammo_scale", label = "AMMO size/scale", speed = 0.0005, range = { 0.001, 0.300 }, initialValue = 0.1, width = 300 },
            { widgetType = "same_line" }, { widgetType = "button", id = "afjb_v20_reset_ammo_scale", label = "Reset only this setting", size = { 150, 24 } },
            { widgetType = "button", id = "afjb_v19_reset_ammo", label = "Reset the complete AMMO group", size = { 230, 30 } },
            { widgetType = "new_line" },

            { widgetType = "drag_float", id = "afjb_v19_hud_opacity", label = "ALL VR HUD + MENU transparency/opacity", speed = 0.01, range = { 0.15, 1.0 }, initialValue = 1.0, width = 300 },
            { widgetType = "same_line" }, { widgetType = "button", id = "afjb_v20_reset_hud_opacity", label = "Reset only this setting", size = { 150, 24 } },
            { widgetType = "text", label = "Lower opacity is more transparent. This affects wrist HUDs, inventory, crafting and top-level menus, but not the physical watch face." },
            { widgetType = "button", id = "afjb_v3_hud_inventory", label = "Write HUD widget list", size = { 190, 30 } },
            { widgetType = "new_line" },
            { widgetType = "checkbox", id = "afjb_v3_restore_a", label = "Restore Quest RIGHT A -> game A (button bit only)", initialValue = true },
            { widgetType = "same_line" }, { widgetType = "button", id = "afjb_v20_reset_restore_a", label = "Reset only this setting", size = { 150, 24 } },
            { widgetType = "button", id = "afjb_reset", label = "Restore complete V22 hands/HUD baseline", size = { 315, 32 } },
            { widgetType = "same_line" },
            { widgetType = "button", id = "afjb_log", label = "Write diagnostics", size = { 170, 32 } },
            { widgetType = "text", label = "UEVR profile lock: UI follows the headset, aim stays on RIGHT hand/gun, and Decoupled Pitch remains enabled. Resolution is never changed." },
            { widgetType = "text", label = "Player avatar body, camera, thumbsticks and network pawn transforms are never moved by these controls." }
        }
    }
}

-- Dedicated exact-asset editor. Profiles are populated automatically from the
-- same V21 JSON as weapons/tools are equipped; this tab only improves naming,
-- selection and live adjustment. It creates no second transform owner.
table.insert(panel, {
    id = "abiotic_jbusfield_v23_1_per_weapon_calibration",
    panelLabel = "Advanced - Per-Weapon Profiles",
    saveFile = "abiotic_jbusfield_v23_1_weapon_editor_ui",
    layout = {
        { widgetType = "text", label = "PER-WEAPON PROFILES - adjust one discovered weapon or its automatic weapon-type baseline." },
        { widgetType = "text", label = "An exact saved item wins. Without an exact override, the item uses its recognized type values, then its normal weapon-family fallback." },
        { widgetType = "new_line" },

        { widgetType = "tree_node", id = "afjb_v23_1_weapon_select_tree", label = "1. SELECT A WEAPON", initialOpen = true },
        { widgetType = "combo", id = "afjb_v23_1_weapon_selector", label = "Weapon / held-tool profile", selections = { "No profiles yet - equip a weapon" }, initialValue = 1, width = 420 },
        { widgetType = "button", id = "afjb_v23_1_weapon_select_equipped", label = "Select currently equipped weapon", size = { 245, 28 } },
        { widgetType = "same_line" },
        { widgetType = "button", id = "afjb_v23_1_weapon_refresh", label = "Refresh discovered weapon list", size = { 225, 28 } },
        { widgetType = "new_line" },
        { widgetType = "text", id = "afjb_v23_1_weapon_title", label = "SELECTED WEAPON: none" },
        { widgetType = "text", id = "afjb_v23_1_weapon_metadata", label = "Equip any weapon or tool once to create its exact profile automatically." },
        { widgetType = "text", id = "afjb_v23_1_weapon_asset", label = "EXACT ASSET: none", wrapped = true, textWidth = 110 },
        { widgetType = "input_text", id = "afjb_v23_1_weapon_display_name", label = "Custom clean name (optional)", initialValue = "", width = 330 },
        { widgetType = "tree_pop" },
        { widgetType = "new_line" },

        { widgetType = "tree_node", id = "afjb_v23_1_weapon_transform_tree", label = "2. POSITION, DIRECTION & SIZE", initialOpen = true },
        { widgetType = "text", label = "Position: Forward/Back [X] | Right/Left [Y] | Up/Down [Z]. Direction: Pitch | Yaw | Roll." },
        { widgetType = "combo", id = "afjb_v382962_weapon_category", label = "Placement category", selections = (function()
            local out={"Automatic category"};for _,tag in ipairs(V234.category_module.tags) do out[#out+1]=tag:gsub("_"," ") end;return out
        end)(), initialValue = 1, width = 320 },
        { widgetType = "text", id = "afjb_v382962_category_source", label = "Category Fit source: none selected", wrapped = true },
        { widgetType = "button", id = "afjb_v382962_category_use", label = "Use saved category fit", size = { 250, 26 } },
        { widgetType = "button", id = "afjb_v382962_category_save", label = "Save this fit as category default", size = { 300, 26 } },
        { widgetType = "text", label = "Unset profiles inherit XYZ, rotation and scale from one saved category fit. Existing manually saved exact fits always win." },
        { widgetType = "button", id = "afjb_v382961_weapon_snap", label = "Snap weapon centre to RIGHT controller box", size = { 340, 28 } },
        { widgetType = "button", id = "afjb_v382961_weapon_snap_undo", label = "Undo last snap", size = { 160, 24 } },
        { widgetType = "text", label = "Equip the selected weapon. Snap sets its centre; fine tune the grip with XYZ. Only this exact profile is saved." },
        { widgetType = "drag_float3", id = "afjb_v23_1_weapon_location", label = "Position: Forward/Back [X] | Right/Left [Y] | Up/Down [Z]", speed = 0.10, range = { -120.0, 120.0 }, initialValue = { 0.0, 0.0, 0.0 }, width = 310 },
        { widgetType = "same_line" },
        { widgetType = "button", id = "afjb_v23_1_weapon_reset_location", label = "Reset only position", size = { 165, 24 } },
        { widgetType = "drag_float3", id = "afjb_v23_1_weapon_rotation", label = "Direction: Tip Up/Down [Pitch] | Aim Right/Left [Yaw] | Barrel/Handle Tilt [Roll]", speed = 1.0, range = { -180.0, 180.0 }, initialValue = { 0.0, 0.0, 0.0 }, width = 310 },
        { widgetType = "same_line" },
        { widgetType = "button", id = "afjb_v23_1_weapon_reset_rotation", label = "Reset only direction", size = { 165, 24 } },
        { widgetType = "drag_float", id = "afjb_v23_1_weapon_scale", label = "Size multiplier (automatic weapon default = 1.20x)", speed = 0.01, range = { 0.10, 3.00 }, initialValue = 1.20, width = 310 },
        { widgetType = "same_line" },
        { widgetType = "button", id = "afjb_v23_1_weapon_reset_scale", label = "Reset only size", size = { 165, 24 } },
        { widgetType = "tree_pop" },
        { widgetType = "new_line" },

        { widgetType = "tree_node", id = "afjb_v23_1_weapon_inheritance_tree", label = "3. COPY, PASTE & TYPE VALUES", initialOpen = false },
        { widgetType = "button", id = "afjb_v23_1_weapon_copy", label = "Copy selected weapon adjustments", size = { 255, 30 } },
        { widgetType = "same_line" },
        { widgetType = "button", id = "afjb_v23_1_weapon_paste", label = "Paste onto selected weapon", size = { 230, 30 } },
        { widgetType = "button", id = "afjb_v23_4_weapon_make_type_default", label = "Make selected values the TYPE default", size = { 305, 30 } },
        { widgetType = "same_line" },
        { widgetType = "button", id = "afjb_v23_4_weapon_use_auto", label = "Use automatic TYPE values", size = { 245, 30 } },
        { widgetType = "text", label = "TYPE DEFAULT updates future and non-exact items with the same recognized tag. AUTOMATIC TYPE removes only this item's exact override." },
        { widgetType = "tree_pop" },
        { widgetType = "new_line" },

        { widgetType = "tree_node", id = "afjb_v23_1_weapon_reset_tree", label = "4. RESET & DIAGNOSTICS", initialOpen = false },
        { widgetType = "button", id = "afjb_v23_1_weapon_reset_all", label = "Reset complete selected weapon profile", size = { 300, 30 } },
        { widgetType = "same_line" },
        { widgetType = "button", id = "afjb_v23_1_weapon_log", label = "Write selected profile to log", size = { 220, 30 } },
        { widgetType = "text", label = "Complete reset uses the saved semantic TYPE baseline first (SPEAR, PISTOL, AXE, etc.), then falls back to the broad family baseline. It never changes another weapon." },
        { widgetType = "text", label = "SAFETY: all exact profiles still drive the single local proxy on the hidden 224607 RIGHT-hand aim reference. Projectile effects, gameplay source meshes and server state remain game-owned." },
        { widgetType = "tree_pop" }
    }
})

local hud_profile_layout = {
    { widgetType = "text", label = "V22 moves each LIVE gameplay HUD panel independently. Inventory, crafting, journal and settings stay head-following." },
    { widgetType = "text", label = "Enable = mount on the chosen controller-tracked arm/wrist. Disable = restore that panel to Abiotic's normal head-following HUD." },
    { widgetType = "text", label = "POSITION: Forward(+)/Back(-) [X] | Right(+)/Left(-) [Y] | Up(+)/Down(-) [Z]." },
    { widgetType = "text", label = "ROTATION: Face Up(+)/Down(-) [Pitch] | Turn Right(+)/Left(-) [Yaw] | Tilt Clockwise(+)/Counterclockwise(-) [Roll]." },
    { widgetType = "text", label = "Each component below has its own cyan adjustment outline. Every outline defaults OFF and adds no widget scan or per-frame check." },
    { widgetType = "new_line" }
}

function V234.add_hud_profile_controls(kind)
    local definition = HUD_LAYER_DEFINITIONS[kind]
    local enabled_key = "floating_" .. kind
    local hand_key = kind .. "_hand"
    local location_key = kind .. "_location"
    local rotation_key = kind .. "_rotation"
    local scale_key = kind .. "_scale"
    local prefix = "afjb_v22_" .. kind
    local d = FACTORY_DEFAULTS
    table.insert(hud_profile_layout, { widgetType = "tree_node", id = prefix .. "_tree", label = definition.label, initialOpen = false })
    table.insert(hud_profile_layout, { widgetType = "checkbox", id = prefix .. "_enabled", label = "Attach " .. definition.label .. " to an arm/wrist", initialValue = d[enabled_key] == true })
    table.insert(hud_profile_layout, { widgetType = "same_line" })
    table.insert(hud_profile_layout, { widgetType = "button", id = prefix .. "_reset_enabled", label = "Reset only this setting", size = { 150, 24 } })
    table.insert(hud_profile_layout, { widgetType = "checkbox", id = "afjb_v3112_" .. kind .. "_preview", label = "Show only this component's adjustment outline", initialValue = false })
    table.insert(hud_profile_layout, { widgetType = "combo", id = prefix .. "_hand", label = definition.label .. " attachment", selections = { "LEFT arm / wrist", "RIGHT arm / wrist" }, initialValue = d[hand_key], width = 220 })
    table.insert(hud_profile_layout, { widgetType = "same_line" })
    table.insert(hud_profile_layout, { widgetType = "button", id = prefix .. "_reset_hand", label = "Reset only this setting", size = { 150, 24 } })
    table.insert(hud_profile_layout, { widgetType = "drag_float3", id = prefix .. "_location", label = definition.label .. " position: Forward/Back [X] | Right/Left [Y] | Up/Down [Z]", speed = 0.10, range = { -50.0, 50.0 }, initialValue = xyz(d[location_key]), width = 300 })
    table.insert(hud_profile_layout, { widgetType = "same_line" })
    table.insert(hud_profile_layout, { widgetType = "button", id = prefix .. "_reset_location", label = "Reset only this setting", size = { 150, 24 } })
    table.insert(hud_profile_layout, { widgetType = "drag_float3", id = prefix .. "_rotation", label = definition.label .. " direction: Face Up/Down [Pitch] | Turn Right/Left [Yaw] | Tilt [Roll]", speed = 1.0, range = { -180.0, 180.0 }, initialValue = pyr(d[rotation_key]), width = 300 })
    table.insert(hud_profile_layout, { widgetType = "same_line" })
    table.insert(hud_profile_layout, { widgetType = "button", id = prefix .. "_reset_rotation", label = "Reset only this setting", size = { 150, 24 } })
    table.insert(hud_profile_layout, { widgetType = "drag_float", id = prefix .. "_scale", label = definition.label .. " size/scale", speed = 0.0005, range = { 0.001, 0.100 }, initialValue = d[scale_key], width = 300 })
    table.insert(hud_profile_layout, { widgetType = "same_line" })
    table.insert(hud_profile_layout, { widgetType = "button", id = prefix .. "_reset_scale", label = "Reset only this setting", size = { 150, 24 } })
    table.insert(hud_profile_layout, { widgetType = "button", id = prefix .. "_reset_group", label = "Reset complete " .. definition.label .. " profile", size = { 300, 28 } })
    table.insert(hud_profile_layout, { widgetType = "tree_pop" })
end

-- Body Diagram belongs with every other wrist-HUD placement control. Keep its
-- established V23 IDs so existing saved profiles and callbacks remain valid.
table.insert(hud_profile_layout, { widgetType = "tree_node", id = "afjb_v23_body_tree", label = "BODY DAMAGE DIAGRAM", initialOpen = false })
table.insert(hud_profile_layout, { widgetType = "checkbox", id = "afjb_v23_body_enabled", label = "Attach BODY DAMAGE DIAGRAM to an arm/wrist", initialValue = FACTORY_DEFAULTS.floating_body == true })
table.insert(hud_profile_layout, { widgetType = "checkbox", id = "afjb_v3112_body_preview", label = "Show only the BODY DAMAGE DIAGRAM adjustment outline", initialValue = false })
table.insert(hud_profile_layout, { widgetType = "combo", id = "afjb_v23_body_hand", label = "BODY DAMAGE DIAGRAM attachment", selections = { "LEFT arm / wrist", "RIGHT arm / wrist" }, initialValue = FACTORY_DEFAULTS.body_hand, width = 220 })
table.insert(hud_profile_layout, { widgetType = "drag_float3", id = "afjb_v23_body_location", label = "BODY position: Forward/Back [X] | Right/Left [Y] | Up/Down [Z]", speed = 0.10, range = { -50.0, 50.0 }, initialValue = xyz(FACTORY_DEFAULTS.body_location), width = 300 })
table.insert(hud_profile_layout, { widgetType = "drag_float3", id = "afjb_v23_body_rotation", label = "BODY direction: Face Up/Down [Pitch] | Turn Right/Left [Yaw] | Tilt [Roll]", speed = 1.0, range = { -180.0, 180.0 }, initialValue = pyr(FACTORY_DEFAULTS.body_rotation), width = 300 })
table.insert(hud_profile_layout, { widgetType = "drag_float", id = "afjb_v23_body_scale", label = "BODY size/scale", speed = 0.0005, range = { 0.001, 0.100 }, initialValue = FACTORY_DEFAULTS.body_scale, width = 300 })
table.insert(hud_profile_layout, { widgetType = "button", id = "afjb_v23_reset_body", label = "Reset complete BODY wrist profile", size = { 300, 28 } })
table.insert(hud_profile_layout, { widgetType = "tree_pop" })

for _, kind in ipairs(EXTRA_HUD_LAYER_ORDER) do V234.add_hud_profile_controls(kind) end
table.insert(hud_profile_layout, { widgetType = "new_line" })
table.insert(hud_profile_layout, { widgetType = "tree_node", id = "afjb_v38284_cooking_hud_tree", label = "COOKING / POT INFO (HEAD HUD)", initialOpen = false })
table.insert(hud_profile_layout, { widgetType = "text", label = "Water level, ingredients and cooking status stay in Abiotic's original head-HUD/world position. Only the visual size is changed." })
table.insert(hud_profile_layout, { widgetType = "drag_float", id = "afjb_v38284_cooking_hud_scale", label = "Cooking / pot info HUD size", speed = 0.05, range = { 0.10, 1.00 }, initialValue = FACTORY_DEFAULTS.native_cooking_scale, width = 300 })
table.insert(hud_profile_layout, { widgetType = "same_line" })
table.insert(hud_profile_layout, { widgetType = "button", id = "afjb_v38284_reset_cooking_hud_scale", label = "Reset size", size = { 150, 24 } })
table.insert(hud_profile_layout, { widgetType = "text", label = "Public default: 1.00. This never attaches the cooking display to either wrist." })
table.insert(hud_profile_layout, { widgetType = "tree_pop" })
table.insert(hud_profile_layout, { widgetType = "new_line" })
table.insert(hud_profile_layout, { widgetType = "button", id = "afjb_v22_reset_extra_hud", label = "Reset ALL extra HUD arm/wrist profiles", size = { 320, 32 } })
table.insert(hud_profile_layout, { widgetType = "same_line" })
table.insert(hud_profile_layout, { widgetType = "button", id = "afjb_v22_refresh_hud", label = "Refresh HUD mounts now", size = { 210, 32 } })
table.insert(hud_profile_layout, { widgetType = "text", label = "Interaction prompts always remain in Abiotic's native HUD. Full-screen menus are never moved to an arm." })

table.insert(panel, {
    id = "abiotic_jbusfield_hud_v22_arm_wrist_profiles",
    panelLabel = "Advanced - HUD Component Placement",
    saveFile = "abiotic_jbusfield_hud_v22_arm_wrist_profiles",
    layout = hud_profile_layout
})

local v23_layout = {
    { widgetType = "text", label = "AUTO-REARM RIGHT-HAND MENU POINTER" },
    { widgetType = "text", label = "Body Diagram placement is now on Advanced - HUD Component Placement with the other wrist HUDs." },
    { widgetType = "text", label = "The shared W_PlayerHUD_Main stays native. Inventory, crafting and other main panels are never attached to either wrist." },
    { widgetType = "new_line" }
}

table.insert(v23_layout, { widgetType = "tree_node", id = "afjb_v23_pointer_tree", label = "VR POINTER FOR MENUS", initialOpen = false })
table.insert(v23_layout, { widgetType = "checkbox", id = "afjb_v23_pointer_enabled", label = "Enable direct VR pointer", initialValue = FACTORY_DEFAULTS.vr_pointer_enabled == true })
-- The fresh V3.1 ID applies the requested RIGHT default once without resetting
-- body placement, HUD hiding, exact-item transforms or the select-button choice.
table.insert(v23_layout, { widgetType = "combo", id = "afjb_v31_pointer_hand", label = "Pointer hand", selections = { "LEFT controller", "RIGHT controller" }, initialValue = FACTORY_DEFAULTS.vr_pointer_hand, width = 220 })
table.insert(v23_layout, { widgetType="checkbox",id="afjb_v382930_dpad_touch_off",label="Avoid accidental thumb-touch D-pad",initialValue=true })
table.insert(v23_layout, { widgetType = "combo", id = "afjb_v23_pointer_select", label = "Pointer select button", selections = { "Selected-hand trigger", "A (RIGHT) / X (LEFT)", "Trigger or A/X" }, initialValue = FACTORY_DEFAULTS.vr_pointer_select, width = 260 })
table.insert(v23_layout, { widgetType = "text", label = "Open inventory, crafting, storage/loot boxes, journal, status, vendors, terminals or another cursor panel. Hold trigger and move the RIGHT hand to drag an inventory item." })
-- New ID avoids inheriting an old, saved 1.15x value from the previous slider.
table.insert(v23_layout, { widgetType = "drag_float", id = "afjb_v38_29_42_pc_hud_scale", label = "In-game PC HUD size (next open)", speed = 0.02, range = { 1.00, 3.00 }, initialValue = FACTORY_DEFAULTS.pc_hud_scale, width = 300 })
table.insert(v23_layout, { widgetType = "text", label = "Full menus stay locked to the headset view. The native reticle moves with the RIGHT controller. In-world computers use one small stereo-correct surface cursor only while their screen is active; no laser is drawn." })
table.insert(v23_layout, { widgetType = "button", id = "afjb_v23_reset_pointer", label = "Reset VR pointer settings", size = { 250, 28 } })
table.insert(v23_layout, { widgetType = "tree_pop" })
table.insert(v23_layout, { widgetType = "new_line" })
table.insert(v23_layout, { widgetType = "button", id = "afjb_v23_refresh", label = "Refresh menu pointer", size = { 310, 32 } })
table.insert(v23_layout, { widgetType = "same_line" })
table.insert(v23_layout, { widgetType = "button", id = "afjb_v23_reset_all", label = "Restore stable wrist HUD + pointer", size = { 285, 32 } })

table.insert(panel, {
    id = "abiotic_jbusfield_hud_v23_cleanup_pointer",
    panelLabel = "Advanced - Menu Pointer",
    saveFile = "abiotic_jbusfield_hud_v23_cleanup_pointer",
    layout = v23_layout
})

-- Public-facing page. It intentionally exposes only safe, common controls;
-- the existing calibration and troubleshooting tabs remain unchanged.
table.insert(panel, 1, {
    id = "abiotic_jbusfield_v23_2_quick_settings",
    panelLabel = "Abiotic VR - Public Controls",
    saveFile = "abiotic_jbusfield_v23_2_quick_settings",
    layout = {
        { widgetType = "text", label = "PUBLIC CONTROLS - common VR options grouped by purpose" },
        { widgetType = "text", label = "Exact weapon calibration, HUD XYZ placement and diagnostics remain in the Advanced tabs." },
        { widgetType = "new_line" },

        { widgetType = "tree_node", id = "afjb_quick_pointer_tree", label = "POINTER & INTERACTION", initialOpen = true },
        { widgetType = "checkbox", id = "afjb_quick_pointer", label = "Enable VR pointer", initialValue = true },
        { widgetType = "combo", id = "afjb_quick_pointer_hand_v31", label = "Pointer hand", selections = { "LEFT controller", "RIGHT controller" }, initialValue = 2, width = 220 },
        { widgetType = "combo", id = "afjb_quick_pointer_select", label = "Click input", selections = { "Selected-hand trigger", "A (RIGHT) / X (LEFT)", "Trigger or A/X" }, initialValue = 1, width = 260 },
        { widgetType = "checkbox", id = "afjb_quick_hud_follows_view_v31", label = "Lock full menus + remaining HUD to headset view", initialValue = true },
        { widgetType = "text", label = "The headset owns menu/HUD placement. The RIGHT controller separately owns the native reticle and menu cursor. Hold trigger while moving the hand to drag inventory items. No VR laser is used." },
        { widgetType = "tree_pop" },
        { widgetType = "new_line" },

        { widgetType = "tree_node", id = "afjb_quick_haptics_tree_v23811", label = "CONTROLLER HAPTICS", initialOpen = true },
        { widgetType = "checkbox", id = "afjb_v23811_haptics_enabled", label = "Enable controller haptics", initialValue = true },
        { widgetType = "drag_float", id = "afjb_v23811_haptics_intensity", label = "Haptic strength", speed = 0.02, range = { 0.10, 1.00 }, initialValue = 0.60, width = 280 },
        { widgetType = "checkbox", id = "afjb_v23812_haptic_hold_enabled", label = "Keep vibrating while RIGHT trigger is held", initialValue = true },
        { widgetType = "checkbox", id = "afjb_v23812_haptic_use_enabled", label = "(not used since V312) Vibrate on RIGHT bumper Use / Interact", initialValue = true },
        { widgetType = "text", label = "RIGHT trigger feedback repeats at a capped cadence while held. RIGHT bumper confirms general Use attempts (containers, vehicles, doors and terminals); RIGHT A/jump does not vibrate. Menu clicks pulse the selected pointer hand. No transform is changed." },
        { widgetType = "tree_pop" },
        { widgetType = "new_line" },

        { widgetType = "tree_node", id = "afjb_quick_wrist_tree", label = "WRIST HUD", initialOpen = false },
        { widgetType = "checkbox", id = "afjb_quick_hotbar", label = "Wrist hotbar", initialValue = true },
        { widgetType = "checkbox", id = "afjb_quick_preview_hotbar_v3112", label = "Show HOTBAR adjustment outline", initialValue = false },
        { widgetType = "checkbox", id = "afjb_quick_body", label = "Wrist body-damage diagram", initialValue = true },
        { widgetType = "checkbox", id = "afjb_quick_preview_body_v3112", label = "Show BODY adjustment outline", initialValue = false },
        { widgetType = "checkbox", id = "afjb_quick_temperature", label = "Wrist temperature HUD", initialValue = true },
        { widgetType = "checkbox", id = "afjb_quick_preview_temperature_v3112", label = "Show TEMPERATURE adjustment outline", initialValue = false },
        { widgetType = "checkbox", id = "afjb_quick_ammo", label = "Wrist ammo HUD", initialValue = true },
        { widgetType = "checkbox", id = "afjb_quick_preview_ammo_v3112", label = "Show AMMO adjustment outline", initialValue = false },
        { widgetType = "text", label = "Outlines are independent and default OFF. Advanced HUD pages provide separate outline switches for event-only panels such as quests, buffs and notifications." },
        { widgetType = "drag_float", id = "afjb_quick_hud_opacity", label = "HUD opacity", speed = 0.01, range = { 0.15, 1.0 }, initialValue = 1.0, width = 280 },
        { widgetType = "tree_pop" },
        { widgetType = "new_line" },

        { widgetType = "tree_node", id = "afjb_quick_visual_tree", label = "VR VISUAL PREFERENCES", initialOpen = false },
        { widgetType = "checkbox", id = "afjb_quick_hide_screen_effects", label = "Hide cold / sleep / damage screen vignettes", initialValue = true },
        { widgetType = "checkbox", id = "afjb_quick_aim_reticle_v2387", label = "Enable colored RIGHT reticle (on by default)", initialValue = true },
        { widgetType = "combo", id = "afjb_quick_reticle_color", label = "RIGHT reticle color", selections = { "Bright green", "Bright red", "Bright blue", "Bright cyan", "Bright yellow", "Bright white" }, initialValue = 1, width = 220 },
        { widgetType = "drag_float", id = "afjb_quick_reticle_brightness", label = "RIGHT reticle brightness (100% = original; up to 200%)", speed = 0.02, range = { 0.15, 2.0 }, initialValue = 1.0, width = 300 },
        { widgetType = "combo", id = "afjb_quick_right_hand_visibility_v23811", label = "RIGHT hand while holding items", selections = { "Always show hand", "Hide for ranged weapons only", "Hide for every held item" }, initialValue = 3, width = 280 },
        { widgetType = "tree_pop" },
        { widgetType = "new_line" },

        { widgetType = "tree_node", id = "afjb_quick_repair_tree", label = "REPAIR & RESET", initialOpen = false },
        { widgetType = "button", id = "afjb_quick_fix_hud", label = "Restore VERIFIED working wrist HUD", size = { 310, 32 } },
        { widgetType = "button", id = "afjb_quick_restore_hands", label = "Restore VERIFIED hand tracking", size = { 290, 32 } },
        { widgetType = "button", id = "afjb_quick_reset_public", label = "Reset public features to defaults", size = { 270, 32 } },
        { widgetType = "same_line" },
        { widgetType = "button", id = "afjb_quick_restore_all", label = "Reset all to WORKING defaults", size = { 260, 32 } },
        { widgetType = "text", label = "Visual reset leaves HUD, hands and weapons untouched. Restore HUD uses your final log(20260830-184603) checkpoint. Hand restore rebuilds once and keeps direct raw OpenXR tracking. Reset All applies both verified checkpoints; weapon profiles remain untouched." },
        { widgetType = "tree_pop" }
    }
})

-- Applying hands.setRotation to an already-live skeleton can retarget its root
-- bone and look like controller tracking has become an axis orbit. Rotation
-- edits therefore rebuild once after dragging. XYZ never enters this path: it
-- updates the rigid raw OpenXR component directly without a lifecycle rebuild.
local function request_safe_hand_calibration_rebuild()
    if not hands.exists() then return end
    -- Never allow a UI edit/reset to downgrade the recreated pair to the
    -- native MotionController basis. destroy_hands_for_new_pawn preserves this
    -- requirement for the matching calibration-rebuild reason.
    S.dedicated_raw_tracking = true
    S.hand_calibration_rebuild_pending = true
    S.hand_calibration_rebuild_elapsed = 0.0
end

configui.onCreateOrUpdate("afjb_v3111_live_left_enabled", function(value)
    S.settings.live_left_hand_tuning = value == true
    -- This is the only immediate hand-mutation path. It restores the base LEFT
    -- pose when disabled and never queues a complete-pair lifecycle rebuild.
    V234.apply_live_left_hand_tuning()
    log("LIVE LEFT: " .. (S.settings.live_left_hand_tuning and "enabled" or "disabled/base restored")
        .. " | RIGHT untouched | pair_rebuild_queued=false")
end)
configui.onCreateOrUpdate("afjb_v3111_live_left_location", function(value)
    S.settings.live_left_location_delta = vector_from_value(value, S.settings.live_left_location_delta)
    if S.settings.live_left_hand_tuning == true then
        V234.apply_raw_hand_position_offset(Handed.Left)
        S.live_left_hand_updates = S.live_left_hand_updates + 1
    end
end)
configui.onCreateOrUpdate("afjb_v3111_live_left_rotation", function(value)
    S.settings.live_left_rotation_delta = rotation_from_value(value, S.settings.live_left_rotation_delta)
    if S.settings.live_left_hand_tuning == true then V234.apply_live_left_hand_tuning() end
end)
configui.onUpdate("afjb_v3111_live_left_clear", function()
    configui.setValue("afjb_v3111_live_left_enabled", false)
    configui.setValue("afjb_v3111_live_left_location", { 0.0, 0.0, 0.0 })
    configui.setValue("afjb_v3111_live_left_rotation", { 0.0, 0.0, 0.0 })
    log("LIVE LEFT: disabled and independent offsets cleared; working RIGHT/base calibration preserved")
end)

configui.onCreateOrUpdate("afjb_v23810_both_location", function(value)
    S.settings.both_location = vector_from_value(value, S.settings.both_location)
    V234.apply_all_raw_hand_position_offsets()
end)
configui.onCreateOrUpdate("afjb_v23810_left_location", function(value)
    S.settings.left_location = vector_from_value(value, S.settings.left_location)
    V234.apply_all_raw_hand_position_offsets()
end)
configui.onCreateOrUpdate("afjb_v23810_left_rotation", function(value)
    S.settings.left_rotation = rotation_from_value(value, S.settings.left_rotation)
    request_safe_hand_calibration_rebuild()
end)
configui.onCreateOrUpdate("afjb_v23810_right_location_delta", function(value)
    S.settings.right_location_delta = vector_from_value(value, S.settings.right_location_delta)
    V234.apply_raw_hand_position_offset(Handed.Right)
end)
configui.onCreateOrUpdate("afjb_v23810_right_rotation_delta", function(value)
    S.settings.right_rotation_delta = rotation_from_value(value, S.settings.right_rotation_delta)
    request_safe_hand_calibration_rebuild()
end)
configui.onCreateOrUpdate("afjb_v23811_right_hand_visibility", function(value)
    S.settings.right_hand_visibility_mode = math.max(1, math.min(3, tonumber(value) or 3))
    set_right_hand_item_visibility(S.held_component ~= nil)
end)
configui.onCreateOrUpdate("afjb_v23811_haptics_enabled", function(value)
    S.settings.haptics_enabled = value ~= false
end)
configui.onCreateOrUpdate("afjb_v23811_haptics_intensity", function(value)
    S.settings.haptics_intensity = math.max(0.10, math.min(1.00, tonumber(value) or 0.60))
end)
configui.onCreateOrUpdate("afjb_v23812_haptic_hold_enabled", function(value)
    S.settings.haptic_hold_enabled = value ~= false
    if S.settings.haptic_hold_enabled ~= true then S.haptic_trigger_hold_elapsed = 0.0 end
end)
configui.onCreateOrUpdate("afjb_v23812_haptic_use_enabled", function(value)
    S.settings.haptic_use_enabled = value ~= false
end)
configui.onCreateOrUpdate("afjb_v2_ranged_location", function(value)
    S.settings.ranged_location = vector_from_value(value, S.settings.ranged_location)
    apply_held_item_transform()
    update_aim_laser()
end)
configui.onCreateOrUpdate("afjb_v2_ranged_rotation", function(value)
    S.settings.ranged_rotation = rotation_from_value(value, S.settings.ranged_rotation)
    apply_held_item_transform()
    update_aim_laser()
end)
configui.onCreateOrUpdate("afjb_v12_aim_laser", function(value)
    S.settings.aim_laser_enabled = value == true
    if S.vr_pointer_tracking_enabled ~= (S.vr_pointer_active == true) then
        pcall(function() vrMouse.setReticleTrackingEnabled(S.vr_pointer_active == true) end)
        S.vr_pointer_tracking_enabled = S.vr_pointer_active == true
    end
    update_aim_laser()
    if S.settings.aim_laser_enabled == true then
        -- Arm the one-time discovery immediately rather than waiting for an
        -- unrelated HUD refresh interval.
        S.hud_widget_scan_elapsed = 1000.0 -- V184: "now" (the quiet interval is 20 s)
    end
end)
configui.onCreateOrUpdate("afjb_v2385_native_reticle_scale", function(value)
    S.settings.native_reticle_scale = math.max(1.0, math.min(6.0,
        tonumber(value) or S.settings.native_reticle_scale or 3.0))
    refresh_native_reticle_appearance()
end)
configui.onCreateOrUpdate("afjb_v38284_cooking_hud_scale", function(value)
    S.settings.native_cooking_scale = math.max(0.10, math.min(1.00,
        tonumber(value) or S.settings.native_cooking_scale or 1.00))
    if valid(S.native_cooking_widget) then
        V234.update_native_cooking_scale({})
    else
        -- Re-arm the existing bounded HUD discovery pass. No new scan loop.
        S.hud_widget_scan_elapsed = 1000.0 -- V184: "now" (the quiet interval is 20 s)
    end
end)
configui.onCreateOrUpdate("afjb_quick_reticle_color", function(value)
    S.settings.native_reticle_color = math.max(1, math.min(#NATIVE_RETICLE_COLORS,
        math.floor(tonumber(value) or S.settings.native_reticle_color or 1)))
    refresh_native_reticle_appearance()
end)
configui.onCreateOrUpdate("afjb_quick_reticle_brightness", function(value)
    S.settings.native_reticle_brightness = math.max(0.15, math.min(2.0,
        tonumber(value) or S.settings.native_reticle_brightness or 1.0))
    refresh_native_reticle_appearance()
end)
configui.onCreateOrUpdate("afjb_v2_melee_location", function(value)
    S.settings.melee_location = vector_from_value(value, S.settings.melee_location)
    apply_held_item_transform()
end)
configui.onCreateOrUpdate("afjb_v2_melee_rotation", function(value)
    S.settings.melee_rotation = rotation_from_value(value, S.settings.melee_rotation)
    apply_held_item_transform()
end)
configui.onCreateOrUpdate("afjb_v19_hatchet_location", function(value)
    S.settings.hatchet_location = vector_from_value(value, S.settings.hatchet_location)
    apply_held_item_transform()
end)
configui.onCreateOrUpdate("afjb_v19_hatchet_rotation", function(value)
    S.settings.hatchet_rotation = rotation_from_value(value, S.settings.hatchet_rotation)
    apply_held_item_transform()
end)
configui.onCreateOrUpdate("afjb_v19_laser_katana_location", function(value)
    S.settings.laser_katana_location = vector_from_value(value, S.settings.laser_katana_location)
    apply_held_item_transform()
end)
configui.onCreateOrUpdate("afjb_v19_laser_katana_rotation", function(value)
    S.settings.laser_katana_rotation = rotation_from_value(value, S.settings.laser_katana_rotation)
    apply_held_item_transform()
end)
configui.onCreateOrUpdate("afjb_v21_exact_location", function(value)
    if S.weapon_profile_ui_sync then return end
    local profile = current_exact_weapon_profile()
    if profile == nil then return end
    local was=profile.location
    profile.location = vector_from_value(value, profile.location)
    if V234.v288_changed(was,profile.location,{"X","Y","Z"}) then V234.v288_item_only(profile,S.held_profile_key,true) end
    profile.explicit_saved = true
    V234.mark_held_item_manual_override(profile,S.held_profile_key,true)
    V234.publish_weapon_type_profile(profile, S.held_profile_key)
    save_weapon_profiles()
    apply_held_item_transform()
end)
configui.onCreateOrUpdate("afjb_v21_exact_rotation", function(value)
    if S.weapon_profile_ui_sync then return end
    local profile = current_exact_weapon_profile()
    if profile == nil then return end
    local was=profile.rotation
    profile.rotation = rotation_from_value(value, profile.rotation)
    if V234.v288_changed(was,profile.rotation,{"Pitch","Yaw","Roll"}) then V234.v288_item_only(profile,S.held_profile_key,true) end
    profile.explicit_saved = true
    V234.mark_held_item_manual_override(profile,S.held_profile_key,true)
    V234.publish_weapon_type_profile(profile, S.held_profile_key)
    save_weapon_profiles()
    apply_held_item_transform()
end)

local function reset_current_exact_profile(reset_location, reset_rotation, force_normal_melee)
    local profile, key = current_exact_weapon_profile()
    if profile == nil or key == nil then
        log("WEAPON PROFILE: equip a weapon before using current-profile controls")
        return
    end
    local location, rotation, reset_scale, inherited_from
    if force_normal_melee then
        location, rotation, reset_scale, inherited_from = clone_value(S.settings.melee_location), clone_value(S.settings.melee_rotation), 1.0, "normal_melee_copy"
    else
        location, rotation, reset_scale, inherited_from = V234.weapon_profile_reset_defaults(profile, key, S.held_category, S.held_family)
    end
    if reset_location then profile.location = location end
    if reset_rotation then profile.rotation = rotation end
    profile.inherited_from = inherited_from
    profile.explicit_saved = true
    profile.category = tostring(S.held_category or profile.category or "tool")
    profile.family = tostring(S.held_family or profile.family or "tool")
    profile.type_tag = V234.weapon_type_tag_from_asset(profile.asset or key, profile.category, profile.family)
    if profile.type_tag=="held_item" and tostring(inherited_from or ""):find("type:held_item",1,true)==1 then
        profile.held_item_manual_override=false;profile.explicit_saved=false
    end
    V234.publish_weapon_type_profile(profile, key)
    save_weapon_profiles()
    sync_exact_weapon_profile_ui(profile)
    apply_held_item_transform()
    log("WEAPON PROFILE: updated current exact asset | source=" .. tostring(inherited_from)
        .. " | asset=" .. tostring(S.held_asset))
end

configui.onUpdate("afjb_v21_reset_exact_location", function()
    reset_current_exact_profile(true, false, false)
end)
configui.onUpdate("afjb_v21_reset_exact_rotation", function()
    reset_current_exact_profile(false, true, false)
end)
configui.onUpdate("afjb_v21_reset_exact_all", function()
    reset_current_exact_profile(true, true, false)
end)
configui.onUpdate("afjb_v21_copy_melee_to_exact", function()
    reset_current_exact_profile(true, true, true)
end)
configui.onUpdate("afjb_v21_log_exact_asset", function()
    local profile = current_exact_weapon_profile()
    if profile == nil then
        log("WEAPON PROFILE: no weapon equipped")
        return
    end
    log("WEAPON PROFILE: current exact asset=" .. tostring(S.held_asset)
        .. " | family=" .. tostring(S.held_family)
        .. " | inherited=" .. tostring(profile.inherited_from)
        .. " | XYZ=" .. string.format("%.3f,%.3f,%.3f", profile.location.X, profile.location.Y, profile.location.Z)
        .. " | P/Y/R=" .. string.format("%.1f,%.1f,%.1f", profile.rotation.Pitch, profile.rotation.Yaw, profile.rotation.Roll))
end)

local function selected_weapon_editor_profile()
    local key = S.weapon_editor_selected_key
    if key == nil then return nil, nil end
    local profile = S.weapon_profiles[key]
    if type(profile) ~= "table" then return nil, nil end
    return profile, key
end

local function apply_selected_weapon_profile_if_equipped(key)
    if key ~= nil and key == S.held_profile_key then apply_held_item_transform() end
end

-- V288: an item whose place or direction you change in the editor is held by ITS OWN FIT from
-- then on: the item moves in your hand. Since V222 the game gave the grip and the hand was
-- turned at the wrist to hold it, so the direction sliders turned the hand, wrist and forearm
-- instead of the item ("it should be the normal default option of moving the held item only").
-- "Reset complete selected weapon profile" gives the item back to the game's hold.
V234.v288_item_only=function(profile,key,on)
    local sh=_G.AbioticFactorVR_V38
    local gh=type(sh)=="table" and sh.afvr_game_hold or nil
    if type(gh)~="table" or not V234.game_grip_lib then return end
    if type(gh.own)~="table" then gh.own={} end
    local short=V234.game_grip_lib.short(type(profile)=="table" and profile.asset or key)
    if short==nil or short=="" or (gh.own[short]==true)==(on==true) then return end
    gh.own[short]=(on==true) or nil
    if type(sh.afvr_save_runtime)=="function" then pcall(sh.afvr_save_runtime) end
    if type(sh.afvr_own_fit_changed)=="function" then pcall(sh.afvr_own_fit_changed) end
    log("WEAPON EDITOR: "..tostring(short)..(on and " is now held by its own fit (the editor moves the item, not your hand)" or " is held the way the game holds it again"))
end
V234.v288_changed=function(a,b,keys)
    if type(a)~="table" or type(b)~="table" then return a~=b end
    for _,k in ipairs(keys) do if math.abs((tonumber(a[k]) or 0)-(tonumber(b[k]) or 0))>0.0005 then return true end end
    return false
end
local function save_selected_weapon_editor_profile(profile, key, exact_only)
    if profile == nil or key == nil then return end
    profile.explicit_saved = true
    profile.manual_saved_v382969=true
    profile.type_tag = V234.weapon_type_tag_from_asset(profile.asset or key, profile.category, profile.family)
    V234.mark_held_item_manual_override(profile,key,true)
    S.weapon_profiles[key] = profile
    if V234.category_xyz then V234.category_xyz.common_dirty=true end
    profile.exact_only_saved=exact_only==true
    if not exact_only then
        V234.publish_weapon_type_profile(profile, key)
        V234.publish_category_xyz(profile,key)
    end
    save_weapon_profiles()
    sync_weapon_profile_editor_ui(profile, key)
    apply_selected_weapon_profile_if_equipped(key)
end

function V234.weapon_snap_position(component,reference)
    local parent=safe_property(component,"AttachParent")
    local asset=safe_property(component,"StaticMesh") or safe_property(component,"SkeletalMesh")
    if not valid(parent) or not valid(asset) or not valid(reference) then return nil end
    local km=uevrUtils.find_default_instance("Class /Script/Engine.KismetMathLibrary")
    local target=km:InverseTransformLocation(parent:K2_GetComponentToWorld(),reference:K2_GetComponentLocation())
    local pose=km:MakeTransform(uevrUtils.vector(0,0,0),component.RelativeRotation,component.RelativeScale3D)
    local offset=km:TransformLocation(pose,asset:GetBounds().Origin)
    local location={X=target.X-offset.X,Y=target.Y-offset.Y,Z=target.Z-offset.Z}
    for _,value in pairs(location) do
        if value~=value or math.abs(value)>10000 then return nil end
    end
    return location
end
configui.onUpdate("afjb_v382961_weapon_snap",function()
    local profile,key=selected_weapon_editor_profile()
    if not profile or key~=S.held_profile_key or not valid(S.held_visual) then
        log("WEAPON SNAP: equip the selected weapon first");return
    end
    local parent=safe_property(S.held_visual,"AttachParent")
    if safe_address(parent)~=safe_address(S.aim_reference_anchor) then
        log("WEAPON SNAP: only RIGHT-hand weapons can snap");return
    end
    local ok,location=pcall(V234.weapon_snap_position,S.held_visual,S.raw_grip_references[Handed.Right])
    if not ok or not location then log("WEAPON SNAP: tracked reference or geometry unavailable");return end
    S.weapon_snap_history=S.weapon_snap_history or {}
    S.weapon_snap_history[key]={X=profile.location.X,Y=profile.location.Y,Z=profile.location.Z}
    profile.location=location
    V234.v288_item_only(profile,key,true) -- V290
    save_selected_weapon_editor_profile(profile,key,true)
    log("WEAPON SNAP: saved exact weapon centre at RIGHT controller box; rotation and scale preserved")
end)
configui.onUpdate("afjb_v382961_weapon_snap_undo",function()
    local profile,key=selected_weapon_editor_profile()
    local before=S.weapon_snap_history and S.weapon_snap_history[key]
    if not profile or not before then return end
    profile.location=before;S.weapon_snap_history[key]=nil
    save_selected_weapon_editor_profile(profile,key,true)
end)

configui.onUpdate("afjb_v382962_weapon_category",function(value)
    if S.weapon_profile_ui_sync then return end
    local profile,key=selected_weapon_editor_profile();if not profile then return end
    local index=math.floor(tonumber(value) or 1)
    profile.placement_category=V234.category_module.tags[index-1]
    local seed=V234.find_category_xyz(V234.profile_category(profile,key),key)
    if seed then if seed.rotation then V234.copy_profile_transform(seed,profile) else profile.location=V234.category_module.xyz(seed.location) end end
    save_selected_weapon_editor_profile(profile,key,true)
end)
configui.onUpdate("afjb_v382962_category_use",function()
    local profile,key=selected_weapon_editor_profile();if not profile then return end
    local seed=V234.find_category_xyz(V234.profile_category(profile,key))
    if not seed then log("CATEGORY XYZ: no existing saved profile in this category");return end
    if seed.rotation then V234.copy_profile_transform(seed,profile) else profile.location=V234.category_module.xyz(seed.location) end
    save_selected_weapon_editor_profile(profile,key,true)
end)
configui.onUpdate("afjb_v382962_category_save",function()
    local profile,key=selected_weapon_editor_profile();if not profile then return end
    profile.explicit_saved=true
    V234.publish_category_xyz(profile,key)
    save_weapon_profiles();sync_weapon_profile_editor_ui(profile,key)
end)

configui.onCreateOrUpdate("afjb_v23_1_weapon_selector", function(value)
    if S.weapon_editor_refreshing then return end
    local index = math.max(1, math.floor(tonumber(value) or 1))
    local key = S.weapon_editor_keys[index]
    if key == nil then return end
    local profile = S.weapon_profiles[key]
    if type(profile) ~= "table" then return end
    S.weapon_editor_selected_key = key
    sync_weapon_profile_editor_ui(profile, key)
end)

configui.onCreateOrUpdate("afjb_v23_1_weapon_display_name", function(value)
    if S.weapon_profile_ui_sync then return end
    local profile, key = selected_weapon_editor_profile()
    if profile == nil then return end
    local custom = tostring(value or "")
    profile.display_name = string.find(custom, "%S") ~= nil and custom or nil
    save_weapon_profiles()
    sync_weapon_profile_editor_ui(profile, key)
end)

configui.onCreateOrUpdate("afjb_v23_1_weapon_location", function(value)
    if S.weapon_profile_ui_sync then return end
    local profile, key = selected_weapon_editor_profile()
    if profile == nil then return end
    local was=profile.location
    profile.location = vector_from_value(value, profile.location)
    if V234.v288_changed(was,profile.location,{"X","Y","Z"}) then V234.v288_item_only(profile,key,true) end
    save_selected_weapon_editor_profile(profile, key)
end)

configui.onCreateOrUpdate("afjb_v23_1_weapon_rotation", function(value)
    if S.weapon_profile_ui_sync then return end
    local profile, key = selected_weapon_editor_profile()
    if profile == nil then return end
    local was=profile.rotation
    profile.rotation = rotation_from_value(value, profile.rotation)
    if V234.v288_changed(was,profile.rotation,{"Pitch","Yaw","Roll"}) then V234.v288_item_only(profile,key,true) end
    save_selected_weapon_editor_profile(profile, key)
end)

configui.onCreateOrUpdate("afjb_v23_1_weapon_scale", function(value)
    if S.weapon_profile_ui_sync then return end
    local profile, key = selected_weapon_editor_profile()
    if profile == nil then return end
    profile.scale_multiplier = math.max(0.10, math.min(3.00, tonumber(value) or 1.0))
    save_selected_weapon_editor_profile(profile, key)
end)

local function reset_selected_weapon_editor_profile(reset_location, reset_rotation, reset_scale)
    local profile, key = selected_weapon_editor_profile()
    if profile == nil then
        log("WEAPON EDITOR: no discovered weapon profile selected")
        return
    end
    local location, rotation, default_scale, inherited_from = V234.weapon_profile_reset_defaults(profile, key, profile.category, profile.family)
    if reset_location then profile.location = location end
    if reset_rotation then profile.rotation = rotation end
    if reset_scale then profile.scale_multiplier = default_scale end
    profile.inherited_from = inherited_from
    if V234.weapon_type_tag_from_asset(profile.asset or key,profile.category,profile.family)=="held_item"
        and tostring(inherited_from or ""):find("type:held_item",1,true)==1 then
        profile.held_item_manual_override=false;profile.explicit_saved=false
        S.weapon_profiles[key]=profile;save_weapon_profiles();sync_weapon_profile_editor_ui(profile,key);apply_selected_weapon_profile_if_equipped(key)
    else
        save_selected_weapon_editor_profile(profile, key)
    end
    log("WEAPON EDITOR: reset selected exact profile fields"
        .. " | weapon=" .. readable_weapon_asset_name(profile, key)
        .. " | position=" .. tostring(reset_location)
        .. " | direction=" .. tostring(reset_rotation)
        .. " | size=" .. tostring(reset_scale)
        .. " | baseline=" .. tostring(inherited_from))
end

configui.onUpdate("afjb_v23_1_weapon_reset_location", function()
    reset_selected_weapon_editor_profile(true, false, false)
end)
configui.onUpdate("afjb_v23_1_weapon_reset_rotation", function()
    reset_selected_weapon_editor_profile(false, true, false)
end)
configui.onUpdate("afjb_v23_1_weapon_reset_scale", function()
    reset_selected_weapon_editor_profile(false, false, true)
end)
configui.onUpdate("afjb_v23_1_weapon_reset_all", function()
    do local p0,k0=selected_weapon_editor_profile();if p0~=nil then V234.v288_item_only(p0,k0,false) end end -- V288
    reset_selected_weapon_editor_profile(true, true, true)
end)
configui.onUpdate("afjb_v23_1_weapon_copy", function()
    local profile, key = selected_weapon_editor_profile()
    if profile == nil or key == nil then
        log("WEAPON EDITOR: copy requested with no selected profile")
        return
    end
    S.weapon_profile_clipboard = {
        source_key = key,
        source_name = readable_weapon_asset_name(profile, key),
        location = clone_value(profile.location),
        rotation = clone_value(profile.rotation),
        scale_multiplier = tonumber(profile.scale_multiplier) or 1.0
    }
    log("WEAPON EDITOR: copied adjustments | source="
        .. tostring(S.weapon_profile_clipboard.source_name))
end)
configui.onUpdate("afjb_v23_1_weapon_paste", function()
    local profile, key = selected_weapon_editor_profile()
    local clipboard = S.weapon_profile_clipboard
    if profile == nil or key == nil then
        log("WEAPON EDITOR: paste requested with no selected target profile")
        return
    end
    if type(clipboard) ~= "table" then
        log("WEAPON EDITOR: nothing copied yet; select a source weapon and press Copy first")
        return
    end
    profile.location = clone_value(clipboard.location)
    profile.rotation = clone_value(clipboard.rotation)
    profile.scale_multiplier = math.max(0.10, math.min(3.00,
        tonumber(clipboard.scale_multiplier) or 1.0))
    profile.inherited_from = "copied_from:" .. tostring(clipboard.source_name or "weapon")
    V234.v288_item_only(profile,key,true) -- V290: a pasted fit is the item's own fit too (20:3x log: three pasted items were not)
    save_selected_weapon_editor_profile(profile, key)
    log("WEAPON EDITOR: pasted adjustments | source="
        .. tostring(clipboard.source_name)
        .. " | target=" .. readable_weapon_asset_name(profile, key))
end)
configui.onUpdate("afjb_v23_4_weapon_make_type_default", function()
    local profile, key = selected_weapon_editor_profile()
    if profile == nil or key == nil then
        log("WEAPON TYPE PROFILE: no selected weapon")
        return
    end
    profile.explicit_saved = true
    profile.type_tag = V234.weapon_type_tag_from_asset(profile.asset or key, profile.category, profile.family)
    V234.publish_weapon_type_profile(profile, key, true)
    local forced=S.weapon_type_profiles[profile.type_tag]
    if V234.is_item_type_tag(profile.type_tag) and type(forced)=="table" then
        forced.v382916_category_seed=true
        forced.v382916_seed_method="explicit_make_type_default"
        V234.save_weapon_type_profiles()
    end
    save_weapon_profiles()
    sync_weapon_profile_editor_ui(profile, key)
    log("WEAPON TYPE PROFILE: selected exact values set as automatic "
        .. string.upper(profile.type_tag) .. " baseline")
end)
configui.onUpdate("afjb_v23_4_weapon_use_auto", function()
    local profile, key = selected_weapon_editor_profile()
    if profile == nil or key == nil then
        log("WEAPON TYPE PROFILE: no selected weapon")
        return
    end
    V234.load_weapon_type_profiles()
    local tag = V234.weapon_type_tag_from_asset(profile.asset or key, profile.category, profile.family)
    local type_profile = S.weapon_type_profiles[tag]
    if type(type_profile) == "table" and type(type_profile.location) == "table"
        and type(type_profile.rotation) == "table" then
        V234.copy_profile_pose_without_auto_scale(type_profile, profile, profile.category, profile.family, tag)
        profile.inherited_from = "type:" .. tag
    else
        local location, rotation, inherited_from = family_weapon_defaults(profile.category, profile.family)
        profile.location = location
        profile.rotation = rotation
        profile.scale_multiplier = V234.unedited_weapon_scale(profile.category,profile.family,tag)
        profile.inherited_from = inherited_from
    end
    profile.type_tag = tag
    profile.explicit_saved = false
    if tag=="held_item" then profile.held_item_manual_override=false end
    S.weapon_profiles[key] = profile
    save_weapon_profiles()
    sync_weapon_profile_editor_ui(profile, key)
    apply_selected_weapon_profile_if_equipped(key)
    log("WEAPON TYPE PROFILE: exact override removed; selected item now follows tag=" .. tag)
end)
configui.onUpdate("afjb_v23_1_weapon_refresh", function()
    refresh_weapon_profile_editor(S.weapon_editor_selected_key)
    log("WEAPON EDITOR: refreshed discovered exact-asset profile list")
end)
configui.onUpdate("afjb_v23_1_weapon_select_equipped", function()
    if S.held_profile_key == nil then
        log("WEAPON EDITOR: equip a weapon or held tool first")
        return
    end
    refresh_weapon_profile_editor(S.held_profile_key)
    log("WEAPON EDITOR: selected currently equipped exact asset | asset=" .. tostring(S.held_asset))
end)
configui.onUpdate("afjb_v23_1_weapon_log", function()
    local profile, key = selected_weapon_editor_profile()
    if profile == nil then
        log("WEAPON EDITOR: no discovered weapon profile selected")
        return
    end
    log("WEAPON EDITOR: selected=" .. readable_weapon_asset_name(profile, key)
        .. " | category=" .. tostring(profile.category)
        .. " | family=" .. tostring(profile.family)
        .. " | baseline=" .. tostring(profile.inherited_from)
        .. " | scale=" .. tostring(tonumber(profile.scale_multiplier) or 1.0)
        .. " | XYZ=" .. string.format("%.3f,%.3f,%.3f", profile.location.X, profile.location.Y, profile.location.Z)
        .. " | P/Y/R=" .. string.format("%.1f,%.1f,%.1f", profile.rotation.Pitch, profile.rotation.Yaw, profile.rotation.Roll)
        .. " | asset=" .. tostring(profile.asset or key))
end)
configui.onCreateOrUpdate("afjb_v382965_watch_face_mode",function(value)
    S.watch_face_mode=tonumber(value)==2 and "off" or (tonumber(value)==3 and "on" or "native")
    if V234.watch_proxy then V234.watch_proxy:set_face_mode(S.watch_face_mode) end
end)

configui.onCreateOrUpdate("afjb_v382962_watch_face_snap_enabled",function(value)
    S.watch_face_snap_enabled=value==true;S.watch_face_mounts=nil
    mount_watch_to_left_hand()
end)
configui.onUpdate("afjb_v382962_snap_watch_face",function()
    if not valid(S.watch) then log("WATCH FACE SNAP: enter gameplay first");return end
    configui.setValue("afjb_v2_watch_face_location",{0,0,0})
    configui.setValue("afjb_v382962_watch_face_snap_enabled",true)
    S.watch_face_mounts=nil
    mount_watch_to_left_hand()
end)

configui.onCreateOrUpdate("afjb_v382961_watch_proxy_enabled",function(value)
    S.watch_proxy_enabled=value==true
    if not S.watch_proxy_enabled then V234.destroy_watch_snap_proxy() end
    mount_watch_to_left_hand()
end)
configui.onUpdate("afjb_v382961_snap_watch",function()
    if not valid(S.watch) or not valid(S.raw_tracking_components[Handed.Left]) then
        log("WATCH SNAP: enter gameplay with tracked hands first");return
    end
    -- Keep all HUD and weapon fits. Only assembly/face translation is reset.
    configui.setValue("afjb_v2_watch_location",{0,0,0})
    configui.setValue("afjb_v2_watch_face_location",{0,0,0})
    configui.setValue("afjb_v382961_watch_proxy_enabled",true)
    S.watch_visual_mount=nil
    mount_watch_to_left_hand()
end)

configui.onCreateOrUpdate("afjb_v2_watch_location", function(value)
    S.settings.watch_location = vector_from_value(value, S.settings.watch_location)
    mount_watch_to_left_hand()
    V234.sync_left_wrist_hud_anchor()
end)
configui.onCreateOrUpdate("afjb_v2_watch_rotation", function(value)
    S.settings.watch_rotation = rotation_from_value(value, S.settings.watch_rotation)
    S.watch_visual_mount=nil
    mount_watch_to_left_hand()
    V234.sync_left_wrist_hud_anchor()
end)
configui.onCreateOrUpdate("afjb_v2_watch_face_location", function(value)
    S.settings.watch_face_location = vector_from_value(value, S.settings.watch_face_location)
    mount_watch_to_left_hand()
end)
configui.onCreateOrUpdate("afjb_v2_watch_face_rotation", function(value)
    S.settings.watch_face_rotation = rotation_from_value(value, S.settings.watch_face_rotation)
    mount_watch_to_left_hand()
end)
configui.onCreateOrUpdate("afjb_v3_wrist_hotbar", function(value)
    S.settings.floating_hotbar = value ~= false
    if not S.wrist_hud_reset_in_progress then update_wrist_hotbar() end
    V234.update_wrist_preview_frame("hotbar")
end)
configui.onCreateOrUpdate("afjb_v22_hotbar_hand", function(value)
    S.settings.hotbar_hand = tonumber(value) == 2 and 2 or 1
    apply_wrist_hotbar_transform()
    V234.update_wrist_preview_frame("hotbar")
end)
configui.onCreateOrUpdate("afjb_v3_hotbar_location", function(value)
    S.settings.hotbar_location = vector_from_value(value, S.settings.hotbar_location)
    apply_wrist_hotbar_transform()
    V234.update_wrist_preview_frame("hotbar")
end)
configui.onCreateOrUpdate("afjb_v3_hotbar_rotation", function(value)
    S.settings.hotbar_rotation = rotation_from_value(value, S.settings.hotbar_rotation)
    apply_wrist_hotbar_transform()
    V234.update_wrist_preview_frame("hotbar")
end)
configui.onCreateOrUpdate("afjb_v3_hotbar_scale", function(value)
    S.settings.hotbar_scale = tonumber(value) or S.settings.hotbar_scale
    apply_wrist_hotbar_transform()
    V234.update_wrist_preview_frame("hotbar")
end)
configui.onCreateOrUpdate("afjb_v3112_hotbar_preview", function(value)
    V234.set_wrist_preview_enabled("hotbar", value)
    configui.setValue("afjb_quick_preview_hotbar_v3112", value == true, true)
end)
configui.onCreateOrUpdate("afjb_v3112_temperature_preview", function(value)
    V234.set_wrist_preview_enabled("temperature", value)
    configui.setValue("afjb_quick_preview_temperature_v3112", value == true, true)
end)
configui.onCreateOrUpdate("afjb_v3112_ammo_preview", function(value)
    V234.set_wrist_preview_enabled("ammo", value)
    configui.setValue("afjb_quick_preview_ammo_v3112", value == true, true)
end)
configui.onCreateOrUpdate("afjb_v5_wrist_temperature", function(value)
    S.settings.floating_temperature = value ~= false
    if not S.wrist_hud_reset_in_progress then update_secondary_wrist_layers() end
    V234.update_wrist_preview_frame("temperature")
end)
configui.onCreateOrUpdate("afjb_v22_temperature_hand", function(value)
    S.settings.temperature_hand = tonumber(value) == 2 and 2 or 1
    apply_secondary_wrist_layer_transform("temperature")
    V234.update_wrist_preview_frame("temperature")
end)
configui.onCreateOrUpdate("afjb_v5_temperature_location", function(value)
    S.settings.temperature_location = vector_from_value(value, S.settings.temperature_location)
    apply_secondary_wrist_layer_transform("temperature")
    V234.update_wrist_preview_frame("temperature")
end)
configui.onCreateOrUpdate("afjb_v5_temperature_rotation", function(value)
    S.settings.temperature_rotation = rotation_from_value(value, S.settings.temperature_rotation)
    apply_secondary_wrist_layer_transform("temperature")
    V234.update_wrist_preview_frame("temperature")
end)
configui.onCreateOrUpdate("afjb_v5_temperature_scale", function(value)
    S.settings.temperature_scale = tonumber(value) or S.settings.temperature_scale
    apply_secondary_wrist_layer_scale("temperature")
    V234.update_wrist_preview_frame("temperature")
end)
configui.onCreateOrUpdate("afjb_v5_wrist_ammo", function(value)
    S.settings.floating_ammo = value ~= false
    if not S.wrist_hud_reset_in_progress then update_secondary_wrist_layers() end
    V234.update_wrist_preview_frame("ammo")
end)
configui.onCreateOrUpdate("afjb_v22_ammo_hand", function(value)
    S.settings.ammo_hand = tonumber(value) == 2 and 2 or 1
    apply_secondary_wrist_layer_transform("ammo")
    V234.update_wrist_preview_frame("ammo")
end)
configui.onCreateOrUpdate("afjb_v5_ammo_location", function(value)
    S.settings.ammo_location = vector_from_value(value, S.settings.ammo_location)
    apply_secondary_wrist_layer_transform("ammo")
    V234.update_wrist_preview_frame("ammo")
end)
configui.onCreateOrUpdate("afjb_v5_ammo_rotation", function(value)
    S.settings.ammo_rotation = rotation_from_value(value, S.settings.ammo_rotation)
    apply_secondary_wrist_layer_transform("ammo")
    V234.update_wrist_preview_frame("ammo")
end)
configui.onCreateOrUpdate("afjb_v5_ammo_scale", function(value)
    S.settings.ammo_scale = tonumber(value) or S.settings.ammo_scale
    apply_secondary_wrist_layer_scale("ammo")
    V234.update_wrist_preview_frame("ammo")
end)

for _, configured_kind in ipairs(EXTRA_HUD_LAYER_ORDER) do
    local kind = configured_kind
    local prefix = "afjb_v22_" .. kind
    configui.onCreateOrUpdate("afjb_v3112_" .. kind .. "_preview", function(value)
        V234.set_wrist_preview_enabled(kind, value)
    end)
    configui.onCreateOrUpdate(prefix .. "_enabled", function(value)
        S.settings["floating_" .. kind] = value == true
        if not S.wrist_hud_reset_in_progress then update_secondary_wrist_layers() end
        V234.update_wrist_preview_frame(kind)
    end)
    configui.onCreateOrUpdate(prefix .. "_hand", function(value)
        S.settings[kind .. "_hand"] = tonumber(value) == 2 and 2 or 1
        apply_secondary_wrist_layer_transform(kind)
        V234.update_wrist_preview_frame(kind)
    end)
    configui.onCreateOrUpdate(prefix .. "_location", function(value)
        local key = kind .. "_location"
        S.settings[key] = vector_from_value(value, S.settings[key])
        apply_secondary_wrist_layer_transform(kind)
        V234.update_wrist_preview_frame(kind)
    end)
    configui.onCreateOrUpdate(prefix .. "_rotation", function(value)
        local key = kind .. "_rotation"
        S.settings[key] = rotation_from_value(value, S.settings[key])
        apply_secondary_wrist_layer_transform(kind)
        V234.update_wrist_preview_frame(kind)
    end)
    configui.onCreateOrUpdate(prefix .. "_scale", function(value)
        local key = kind .. "_scale"
        S.settings[key] = tonumber(value) or S.settings[key]
        apply_secondary_wrist_layer_scale(kind)
        V234.update_wrist_preview_frame(kind)
    end)
end

configui.onCreateOrUpdate("afjb_v3112_body_preview", function(value)
    V234.set_wrist_preview_enabled("body", value)
    configui.setValue("afjb_quick_preview_body_v3112", value == true, true)
end)
configui.onCreateOrUpdate("afjb_v23_body_enabled", function(value)
    S.settings.floating_body = value == true
    if not S.wrist_hud_reset_in_progress then
        update_secondary_wrist_layers()
        apply_hidden_hud_groups()
    end
    V234.update_wrist_preview_frame("body")
end)
configui.onCreateOrUpdate("afjb_v23_body_hand", function(value)
    S.settings.body_hand = tonumber(value) == 2 and 2 or 1
    apply_secondary_wrist_layer_transform("body")
    V234.update_wrist_preview_frame("body")
end)
configui.onCreateOrUpdate("afjb_v23_body_location", function(value)
    S.settings.body_location = vector_from_value(value, S.settings.body_location)
    apply_secondary_wrist_layer_transform("body")
    V234.update_wrist_preview_frame("body")
end)
configui.onCreateOrUpdate("afjb_v23_body_rotation", function(value)
    S.settings.body_rotation = rotation_from_value(value, S.settings.body_rotation)
    apply_secondary_wrist_layer_transform("body")
    V234.update_wrist_preview_frame("body")
end)
configui.onCreateOrUpdate("afjb_v23_body_scale", function(value)
    S.settings.body_scale = tonumber(value) or S.settings.body_scale
    apply_secondary_wrist_layer_scale("body")
    V234.update_wrist_preview_frame("body")
end)

configui.onCreateOrUpdate("afjb_v23_pointer_enabled", function(value)
    S.settings.vr_pointer_enabled = value == true
    V234.update_vr_pointer()
end)
configui.onCreateOrUpdate("afjb_v31_pointer_hand", function(value)
    S.settings.vr_pointer_hand = tonumber(value) == 1 and 1 or 2
    local hand = S.settings.vr_pointer_hand == 1 and Handed.Left or Handed.Right
    pcall(function() vrMouse.setHand(hand) end)
    V234.update_vr_pointer()
end)
configui.onCreateOrUpdate("afjb_quick_hud_follows_view_v31", function(value)
    S.settings.hud_follows_view = value ~= false
    pcall(function() uevrUtils.enableUIFollowsView(S.settings.hud_follows_view) end)
end)
configui.onCreateOrUpdate("afjb_v23_pointer_select", function(value)
    local selected = tonumber(value) or 1
    S.settings.vr_pointer_select = math.max(1, math.min(3, selected))
end)
configui.onCreateOrUpdate("afjb_v38_29_42_pc_hud_scale", function(value)
    S.settings.pc_hud_scale = math.max(1.0, math.min(3.0, tonumber(value) or FACTORY_DEFAULTS.pc_hud_scale))
end)
local function reset_v23_body_profile()
    configui.setValue("afjb_v23_body_enabled", FACTORY_DEFAULTS.floating_body)
    configui.setValue("afjb_v23_body_hand", FACTORY_DEFAULTS.body_hand)
    configui.setValue("afjb_v23_body_location", xyz(FACTORY_DEFAULTS.body_location))
    configui.setValue("afjb_v23_body_rotation", pyr(FACTORY_DEFAULTS.body_rotation))
    configui.setValue("afjb_v23_body_scale", FACTORY_DEFAULTS.body_scale)
end

local restore_stable_wrist_hud_checkpoint

local function reset_v23_pointer_controls()
    configui.setValue("afjb_v31_pointer_hand", FACTORY_DEFAULTS.vr_pointer_hand)
    configui.setValue("afjb_v23_pointer_select", FACTORY_DEFAULTS.vr_pointer_select)
    configui.setValue("afjb_quick_hud_follows_view_v31", FACTORY_DEFAULTS.hud_follows_view == true)
    configui.setValue("afjb_v23_pointer_enabled", FACTORY_DEFAULTS.vr_pointer_enabled)
    configui.setValue("afjb_v38_29_42_pc_hud_scale", FACTORY_DEFAULTS.pc_hud_scale)
end

configui.onUpdate("afjb_v23_reset_body", function()
    reset_v23_body_profile()
    log("HUD RESET: restored V23 BODY DAMAGE DIAGRAM LEFT-wrist profile")
end)
configui.onUpdate("afjb_v23_reset_pointer", function()
    reset_v23_pointer_controls()
    log("VR POINTER: restored RIGHT-controller trigger + automatic panel rearm defaults")
end)
configui.onUpdate("afjb_v23_refresh", function()
    V234.update_vr_pointer()
    log("V3.1.1.3: manual menu-pointer refresh requested")
end)
configui.onUpdate("afjb_v23_reset_all", function()
    restore_stable_wrist_hud_checkpoint("advanced wrist HUD reset", true)
    reset_v23_pointer_controls()
    log("DEFAULTS: Advanced reset restored the V3.1.1.3 saved wrist HUD and menu-pointer settings")
end)

configui.onUpdate("afjb_v22_refresh_hud", function()
    update_wrist_hotbar()
    update_secondary_wrist_layers()
    log("HUD: manual arm/wrist mount refresh requested")
end)
configui.onCreateOrUpdate("afjb_v19_hud_opacity", function(value)
    S.settings.hud_opacity = math.max(0.15, math.min(1.0, tonumber(value) or S.settings.hud_opacity))
    apply_vr_hud_opacity()
    apply_menu_hud_opacity()
end)
configui.onCreateOrUpdate("afjb_v3_restore_a", function(value)
    S.settings.restore_right_a = value ~= false
end)
configui.onUpdate("afjb_v3_hud_inventory", function()
    V234.log_hud_widget_inventory()
end)

V234.V152_RESET_MAP = {}
local function register_factory_reset(button_id, widget_id, setting_key, value_kind, label)
    V234.V152_RESET_MAP[#V234.V152_RESET_MAP + 1] = { widget = widget_id, key = setting_key, kind = value_kind }
    configui.onUpdate(button_id, function()
        local default_value = FACTORY_DEFAULTS[setting_key]
        local widget_value = default_value
        if value_kind == "vector" then
            widget_value = xyz(default_value)
        elseif value_kind == "rotation" then
            widget_value = pyr(default_value)
        end
        configui.setValue(widget_id, widget_value)
        log("RESET ONE: restored " .. tostring(label) .. " to its factory baseline")
    end)
end

-- Hands.
register_factory_reset("afjb_v20_reset_both_location", "afjb_v23810_both_location", "both_location", "vector", "BOTH hands position")
register_factory_reset("afjb_v20_reset_left_location", "afjb_v23810_left_location", "left_location", "vector", "LEFT hand position")
register_factory_reset("afjb_v20_reset_left_rotation", "afjb_v23810_left_rotation", "left_rotation", "rotation", "LEFT hand direction")
register_factory_reset("afjb_v20_reset_right_location_delta", "afjb_v23810_right_location_delta", "right_location_delta", "vector", "RIGHT mirror position fine tune")
register_factory_reset("afjb_v20_reset_right_rotation_delta", "afjb_v23810_right_rotation_delta", "right_rotation_delta", "rotation", "RIGHT mirror direction fine tune")

-- Ranged, ordinary melee and exceptional melee families.
register_factory_reset("afjb_v20_reset_show_right_hand", "afjb_v23811_right_hand_visibility", "right_hand_visibility_mode", "scalar", "RIGHT hand held-item visibility mode")
register_factory_reset("afjb_v20_reset_ranged_location", "afjb_v2_ranged_location", "ranged_location", "vector", "RANGED weapon position")
register_factory_reset("afjb_v20_reset_ranged_rotation", "afjb_v2_ranged_rotation", "ranged_rotation", "rotation", "RANGED weapon direction")
register_factory_reset("afjb_v20_reset_aim_laser", "afjb_v12_aim_laser", "aim_laser_enabled", "boolean", "native RIGHT reticle enhancement")
register_factory_reset("afjb_v2385_reset_reticle_scale", "afjb_v2385_native_reticle_scale", "native_reticle_scale", "number", "native RIGHT reticle size")
register_factory_reset("afjb_v20_reset_melee_location", "afjb_v2_melee_location", "melee_location", "vector", "NORMAL MELEE position")
register_factory_reset("afjb_v20_reset_melee_rotation", "afjb_v2_melee_rotation", "melee_rotation", "rotation", "NORMAL MELEE direction")
register_factory_reset("afjb_v20_reset_hatchet_location", "afjb_v19_hatchet_location", "hatchet_location", "vector", "HATCHET / AXE CLASS position")
register_factory_reset("afjb_v20_reset_hatchet_rotation", "afjb_v19_hatchet_rotation", "hatchet_rotation", "rotation", "HATCHET / AXE CLASS direction")
register_factory_reset("afjb_v20_reset_laser_katana_location", "afjb_v19_laser_katana_location", "laser_katana_location", "vector", "LASER KATANA / TECH SCEPTRE CLASS position")
register_factory_reset("afjb_v20_reset_laser_katana_rotation", "afjb_v19_laser_katana_rotation", "laser_katana_rotation", "rotation", "LASER KATANA / TECH SCEPTRE CLASS direction")

-- Watch and wrist HUD layers.
register_factory_reset("afjb_v20_reset_watch_location", "afjb_v2_watch_location", "watch_location", "vector", "WATCH assembly position")
register_factory_reset("afjb_v20_reset_watch_rotation", "afjb_v2_watch_rotation", "watch_rotation", "rotation", "WATCH assembly direction")
register_factory_reset("afjb_v20_reset_watch_face_location", "afjb_v2_watch_face_location", "watch_face_location", "vector", "WATCH face fine tune")
register_factory_reset("afjb_v20_reset_watch_face_rotation", "afjb_v2_watch_face_rotation", "watch_face_rotation", "rotation", "WATCH face direction fine tune")
register_factory_reset("afjb_v20_reset_wrist_hotbar", "afjb_v3_wrist_hotbar", "floating_hotbar", "boolean", "arm/wrist hotbar enabled")
register_factory_reset("afjb_v22_reset_hotbar_hand", "afjb_v22_hotbar_hand", "hotbar_hand", "scalar", "HOTBAR arm/wrist attachment")
register_factory_reset("afjb_v20_reset_hotbar_location", "afjb_v3_hotbar_location", "hotbar_location", "vector", "WRIST HOTBAR position")
register_factory_reset("afjb_v20_reset_hotbar_rotation", "afjb_v3_hotbar_rotation", "hotbar_rotation", "rotation", "WRIST HOTBAR direction")
register_factory_reset("afjb_v20_reset_hotbar_scale", "afjb_v3_hotbar_scale", "hotbar_scale", "scalar", "WRIST HOTBAR size")
register_factory_reset("afjb_v20_reset_wrist_temperature", "afjb_v5_wrist_temperature", "floating_temperature", "boolean", "LEFT cold/hot layer enabled")
register_factory_reset("afjb_v22_reset_temperature_hand", "afjb_v22_temperature_hand", "temperature_hand", "scalar", "COLD/HOT arm/wrist attachment")
register_factory_reset("afjb_v20_reset_temperature_location", "afjb_v5_temperature_location", "temperature_location", "vector", "COLD/HOT position")
register_factory_reset("afjb_v20_reset_temperature_rotation", "afjb_v5_temperature_rotation", "temperature_rotation", "rotation", "COLD/HOT direction")
register_factory_reset("afjb_v20_reset_temperature_scale", "afjb_v5_temperature_scale", "temperature_scale", "scalar", "COLD/HOT size")
register_factory_reset("afjb_v20_reset_wrist_ammo", "afjb_v5_wrist_ammo", "floating_ammo", "boolean", "arm/wrist ammo layer enabled")
register_factory_reset("afjb_v22_reset_ammo_hand", "afjb_v22_ammo_hand", "ammo_hand", "scalar", "AMMO arm/wrist attachment")
register_factory_reset("afjb_v20_reset_ammo_location", "afjb_v5_ammo_location", "ammo_location", "vector", "AMMO position")
register_factory_reset("afjb_v20_reset_ammo_rotation", "afjb_v5_ammo_rotation", "ammo_rotation", "rotation", "AMMO direction")
register_factory_reset("afjb_v20_reset_ammo_scale", "afjb_v5_ammo_scale", "ammo_scale", "scalar", "AMMO size")
register_factory_reset("afjb_v20_reset_hud_opacity", "afjb_v19_hud_opacity", "hud_opacity", "scalar", "ALL VR HUD + MENU opacity")
register_factory_reset("afjb_v38284_reset_cooking_hud_scale", "afjb_v38284_cooking_hud_scale", "native_cooking_scale", "scalar", "COOKING / POT info HUD size")
register_factory_reset("afjb_v20_reset_restore_a", "afjb_v3_restore_a", "restore_right_a", "boolean", "Quest RIGHT A repair")

local function reset_extra_hud_profile(kind)
    local prefix = "afjb_v22_" .. kind
    configui.setValue(prefix .. "_enabled", FACTORY_DEFAULTS["floating_" .. kind])
    configui.setValue(prefix .. "_hand", FACTORY_DEFAULTS[kind .. "_hand"])
    configui.setValue(prefix .. "_location", xyz(FACTORY_DEFAULTS[kind .. "_location"]))
    configui.setValue(prefix .. "_rotation", pyr(FACTORY_DEFAULTS[kind .. "_rotation"]))
    configui.setValue(prefix .. "_scale", FACTORY_DEFAULTS[kind .. "_scale"])
    log("HUD RESET: restored complete " .. tostring(HUD_LAYER_DEFINITIONS[kind].label) .. " arm/wrist profile")
end

for _, configured_kind in ipairs(EXTRA_HUD_LAYER_ORDER) do
    local kind = configured_kind
    local prefix = "afjb_v22_" .. kind
    register_factory_reset(prefix .. "_reset_enabled", prefix .. "_enabled", "floating_" .. kind, "boolean", HUD_LAYER_DEFINITIONS[kind].label .. " enabled")
    register_factory_reset(prefix .. "_reset_hand", prefix .. "_hand", kind .. "_hand", "scalar", HUD_LAYER_DEFINITIONS[kind].label .. " attachment")
    register_factory_reset(prefix .. "_reset_location", prefix .. "_location", kind .. "_location", "vector", HUD_LAYER_DEFINITIONS[kind].label .. " position")
    register_factory_reset(prefix .. "_reset_rotation", prefix .. "_rotation", kind .. "_rotation", "rotation", HUD_LAYER_DEFINITIONS[kind].label .. " direction")
    register_factory_reset(prefix .. "_reset_scale", prefix .. "_scale", kind .. "_scale", "scalar", HUD_LAYER_DEFINITIONS[kind].label .. " size")
    configui.onUpdate(prefix .. "_reset_group", function() reset_extra_hud_profile(kind) end)
end

configui.onUpdate("afjb_v22_reset_extra_hud", function()
    for _, kind in ipairs(EXTRA_HUD_LAYER_ORDER) do reset_extra_hud_profile(kind) end
    log("HUD RESET: restored ALL extra V22 arm/wrist profiles")
end)

local function restore_functional_ammo_values()
    configui.setValue("afjb_v5_wrist_ammo", true)
    configui.setValue("afjb_v5_ammo_location", { -30.3, 1.1, 29.9 })
    configui.setValue("afjb_v5_ammo_rotation", { -7.0, 54.0, 116.0 })
    configui.setValue("afjb_v5_ammo_scale", 0.1)
    log("AMMO: restored the wrist counter | XYZ=-30.3,1.1,29.9 | P/Y/R=-7,54,116 | scale=0.1")
end

configui.onUpdate("afjb_v19_reset_ammo", function()
    restore_functional_ammo_values()
end)

restore_stable_wrist_hud_checkpoint = function(reason, reset_saved_layout)
    local d = FACTORY_DEFAULTS

    -- Restore every original live widget before repairing or resetting it.
    -- Suppressing mount callbacks during the batch prevents partial remounts,
    -- duplicate WidgetComponents and repeated full UMG scans.
    S.wrist_hud_reset_in_progress = true
    V234.disable_all_wrist_previews()
    restore_hidden_hud_widgets()
    restore_menu_hud_opacity()
    destroy_wrist_hotbar(true)
    destroy_secondary_wrist_layers(true)

    configui.setValue("afjb_v2_watch_location", xyz(d.watch_location))
    configui.setValue("afjb_v2_watch_rotation", pyr(d.watch_rotation))
    configui.setValue("afjb_v2_watch_face_location", xyz(d.watch_face_location))
    configui.setValue("afjb_v2_watch_face_rotation", pyr(d.watch_face_rotation))

    -- Callers that explicitly request recovery receive the immutable verified
    -- working checkpoint below. The small public visual reset no longer calls
    -- this remount path at all.
    if reset_saved_layout == true then
        configui.setValue("afjb_v3_wrist_hotbar", d.floating_hotbar)
        configui.setValue("afjb_v22_hotbar_hand", d.hotbar_hand)
        configui.setValue("afjb_v3_hotbar_location", xyz(d.hotbar_location))
        configui.setValue("afjb_v3_hotbar_rotation", pyr(d.hotbar_rotation))
        configui.setValue("afjb_v3_hotbar_scale", d.hotbar_scale)

        configui.setValue("afjb_v23_body_enabled", d.floating_body)
        configui.setValue("afjb_v23_body_hand", d.body_hand)
        configui.setValue("afjb_v23_body_location", xyz(d.body_location))
        configui.setValue("afjb_v23_body_rotation", pyr(d.body_rotation))
        configui.setValue("afjb_v23_body_scale", d.body_scale)

        configui.setValue("afjb_v5_wrist_temperature", d.floating_temperature)
        configui.setValue("afjb_v22_temperature_hand", d.temperature_hand)
        configui.setValue("afjb_v5_temperature_location", xyz(d.temperature_location))
        configui.setValue("afjb_v5_temperature_rotation", pyr(d.temperature_rotation))
        configui.setValue("afjb_v5_temperature_scale", d.temperature_scale)

        configui.setValue("afjb_v5_wrist_ammo", d.floating_ammo)
        configui.setValue("afjb_v22_ammo_hand", d.ammo_hand)
        configui.setValue("afjb_v5_ammo_location", xyz(d.ammo_location))
        configui.setValue("afjb_v5_ammo_rotation", pyr(d.ammo_rotation))
        configui.setValue("afjb_v5_ammo_scale", d.ammo_scale)

        for _, kind in ipairs(EXTRA_HUD_LAYER_ORDER) do
            local prefix = "afjb_v22_" .. kind
            configui.setValue(prefix .. "_enabled", d["floating_" .. kind])
            configui.setValue(prefix .. "_hand", d[kind .. "_hand"])
            configui.setValue(prefix .. "_location", xyz(d[kind .. "_location"]))
            configui.setValue(prefix .. "_rotation", pyr(d[kind .. "_rotation"]))
            configui.setValue(prefix .. "_scale", d[kind .. "_scale"])
        end

        for _, kind in ipairs(HUD_HIDE_ORDER) do S.settings["hide_" .. kind] = false end
        S.settings.hide_screen_effects = d.hide_screen_effects == true
        configui.setValue("afjb_v19_hud_opacity", d.hud_opacity or 1.0)
    end

    -- Mirror the repaired state without firing the public controls again.
    configui.setValue("afjb_quick_hotbar", S.settings.floating_hotbar == true, true)
    configui.setValue("afjb_quick_body", S.settings.floating_body == true, true)
    configui.setValue("afjb_quick_temperature", S.settings.floating_temperature == true, true)
    configui.setValue("afjb_quick_ammo", S.settings.floating_ammo == true, true)
    configui.setValue("afjb_quick_hide_screen_effects", S.settings.hide_screen_effects == true, true)
    configui.setValue("afjb_quick_hud_opacity", tonumber(S.settings.hud_opacity) or 1.0, true)

    S.wrist_hud_reset_in_progress = false
    S.hotbar_scan_reported = false
    S.wrist_layer_scan_reported = {}
    S.hud_scan_timer = 0.50
    S.hud_widget_scan_elapsed = 1000.0 -- V184: "now" (the quiet interval is 20 s)
    apply_vr_hud_opacity()
    log("HUD " .. (reset_saved_layout == true and "VERIFIED-CHECKPOINT RESTORE" or "SAVED-PROFILE REPAIR")
        .. ": originals restored; wrist HUD queued for one clean remount"
        .. " | reason=" .. tostring(reason or "manual")
        .. " | layout_source=" .. (reset_saved_layout == true and "log_20260830_184603_final_checkpoint" or "current_saved_profile")
        .. " | hotbar=" .. (tonumber(S.settings.hotbar_hand) == 2 and "RIGHT " or "LEFT ")
        .. string.format("%.3f,%.3f,%.3f / %.1f,%.1f,%.1f / %s",
            S.settings.hotbar_location.X, S.settings.hotbar_location.Y, S.settings.hotbar_location.Z,
            S.settings.hotbar_rotation.Pitch, S.settings.hotbar_rotation.Yaw, S.settings.hotbar_rotation.Roll,
            tostring(S.settings.hotbar_scale))
        .. " | body=" .. (tonumber(S.settings.body_hand) == 2 and "RIGHT " or "LEFT ")
        .. string.format("%.3f,%.3f,%.3f / %.1f,%.1f,%.1f / %s",
            S.settings.body_location.X, S.settings.body_location.Y, S.settings.body_location.Z,
            S.settings.body_rotation.Pitch, S.settings.body_rotation.Yaw, S.settings.body_rotation.Roll,
            tostring(S.settings.body_scale))
        .. " | temperature=" .. (tonumber(S.settings.temperature_hand) == 2 and "RIGHT " or "LEFT ")
        .. string.format("%.3f,%.3f,%.3f / %.1f,%.1f,%.1f / %s",
            S.settings.temperature_location.X, S.settings.temperature_location.Y, S.settings.temperature_location.Z,
            S.settings.temperature_rotation.Pitch, S.settings.temperature_rotation.Yaw, S.settings.temperature_rotation.Roll,
            tostring(S.settings.temperature_scale))
        .. " | ammo=" .. (tonumber(S.settings.ammo_hand) == 2 and "RIGHT " or "LEFT ")
        .. string.format("%.3f,%.3f,%.3f / %.1f,%.1f,%.1f / %s",
            S.settings.ammo_location.X, S.settings.ammo_location.Y, S.settings.ammo_location.Z,
            S.settings.ammo_rotation.Pitch, S.settings.ammo_rotation.Yaw, S.settings.ammo_rotation.Roll,
            tostring(S.settings.ammo_scale))
        .. " | extra_scales notifications/quest/buffs/pinned="
        .. tostring(S.settings.notifications_scale) .. "/"
        .. tostring(S.settings.quest_scale) .. "/"
        .. tostring(S.settings.buffs_scale) .. "/"
        .. tostring(S.settings.pinned_recipes_scale)
        .. " | hand_tracking_rebuild=false")
end

local function restore_default_snapshot()
    local d = FACTORY_DEFAULTS
    configui.setValue("afjb_v382920_left_xyz", {d.both_location.X+d.left_location.X,d.both_location.Y+d.left_location.Y,d.both_location.Z+d.left_location.Z})
    configui.setValue("afjb_v382920_right_xyz", {d.both_location.X+d.left_location.X+d.right_location_delta.X,d.both_location.Y-d.left_location.Y+d.right_location_delta.Y,d.both_location.Z+d.left_location.Z+d.right_location_delta.Z})
    configui.setValue("afjb_v382920_left_pyr", pyr(d.left_rotation))
    configui.setValue("afjb_v382920_right_pyr", {d.left_rotation.Pitch+d.right_rotation_delta.Pitch,-d.left_rotation.Yaw+d.right_rotation_delta.Yaw,-d.left_rotation.Roll+d.right_rotation_delta.Roll})
    configui.setValue("afjb_v3111_live_left_enabled", false)
    configui.setValue("afjb_v3111_live_left_location", xyz(d.live_left_location_delta))
    configui.setValue("afjb_v3111_live_left_rotation", pyr(d.live_left_rotation_delta))
    configui.setValue("afjb_v23810_both_location", xyz(d.both_location))
    configui.setValue("afjb_v23810_left_location", xyz(d.left_location))
    configui.setValue("afjb_v23810_left_rotation", pyr(d.left_rotation))
    configui.setValue("afjb_v23810_right_location_delta", xyz(d.right_location_delta))
    configui.setValue("afjb_v23810_right_rotation_delta", pyr(d.right_rotation_delta))
    configui.setValue("afjb_v23811_right_hand_visibility", d.right_hand_visibility_mode or 3)
    configui.setValue("afjb_v23811_haptics_enabled", d.haptics_enabled == true)
    configui.setValue("afjb_v23811_haptics_intensity", d.haptics_intensity or 0.60)
    configui.setValue("afjb_v23812_haptic_hold_enabled", d.haptic_hold_enabled == true)
    configui.setValue("afjb_v23812_haptic_use_enabled", d.haptic_use_enabled == true)
    configui.setValue("afjb_v2_ranged_location", xyz(d.ranged_location))
    configui.setValue("afjb_v2_ranged_rotation", pyr(d.ranged_rotation))
    configui.setValue("afjb_v12_aim_laser", d.aim_laser_enabled == true)
    configui.setValue("afjb_v2385_native_reticle_scale", d.native_reticle_scale or 3.0)
    configui.setValue("afjb_v2_melee_location", xyz(d.melee_location))
    configui.setValue("afjb_v2_melee_rotation", pyr(d.melee_rotation))
    configui.setValue("afjb_v19_hatchet_location", xyz(d.hatchet_location))
    configui.setValue("afjb_v19_hatchet_rotation", pyr(d.hatchet_rotation))
    configui.setValue("afjb_v19_laser_katana_location", xyz(d.laser_katana_location))
    configui.setValue("afjb_v19_laser_katana_rotation", pyr(d.laser_katana_rotation))
configui.setValue("afjb_quick_reticle_color", d.native_reticle_color or 1)
    configui.setValue("afjb_quick_reticle_brightness", d.native_reticle_brightness or 1.0)
    restore_stable_wrist_hud_checkpoint("complete mod reset", true)
    configui.setValue("afjb_v3_restore_a", d.restore_right_a)
    if V234.commit_staged_hand_angles then V234.commit_staged_hand_angles() end
    log("DEFAULTS: Advanced full reset restored immutable hands/aim/weapons and the V3.1.1.3 wrist HUD checkpoint")
end

local function sync_quick_settings_from_runtime(include_laser)
    configui.setValue("afjb_quick_pointer", S.settings.vr_pointer_enabled == true, true)
    configui.setValue("afjb_quick_pointer_hand_v31", tonumber(S.settings.vr_pointer_hand) or 2, true)
    configui.setValue("afjb_quick_pointer_select", tonumber(S.settings.vr_pointer_select) or 1, true)
    configui.setValue("afjb_quick_hud_follows_view_v31", S.settings.hud_follows_view == true, true)
    configui.setValue("afjb_quick_hide_screen_effects", S.settings.hide_screen_effects == true, true)
    configui.setValue("afjb_quick_reticle_color", native_reticle_color_value(), true)
    configui.setValue("afjb_quick_reticle_brightness", V234.native_reticle_brightness_value(), true)
    if include_laser then
        configui.setValue("afjb_quick_aim_reticle_v2387", S.settings.aim_laser_enabled == true, true)
    end
    configui.setValue("afjb_quick_right_hand_visibility_v23811", tonumber(S.settings.right_hand_visibility_mode) or 3, true)
    configui.setValue("afjb_v23811_haptics_enabled", S.settings.haptics_enabled == true, true)
    configui.setValue("afjb_v23811_haptics_intensity", tonumber(S.settings.haptics_intensity) or 0.60, true)
    configui.setValue("afjb_v23812_haptic_hold_enabled", S.settings.haptic_hold_enabled == true, true)
    configui.setValue("afjb_v23812_haptic_use_enabled", S.settings.haptic_use_enabled == true, true)
    configui.setValue("afjb_quick_hotbar", S.settings.floating_hotbar == true, true)
    configui.setValue("afjb_quick_body", S.settings.floating_body == true, true)
    configui.setValue("afjb_quick_temperature", S.settings.floating_temperature == true, true)
    configui.setValue("afjb_quick_ammo", S.settings.floating_ammo == true, true)
    configui.setValue("afjb_quick_preview_hotbar_v3112", S.settings.wrist_preview_enabled.hotbar == true, true)
    configui.setValue("afjb_quick_preview_body_v3112", S.settings.wrist_preview_enabled.body == true, true)
    configui.setValue("afjb_quick_preview_temperature_v3112", S.settings.wrist_preview_enabled.temperature == true, true)
    configui.setValue("afjb_quick_preview_ammo_v3112", S.settings.wrist_preview_enabled.ammo == true, true)
    configui.setValue("afjb_quick_hud_opacity", tonumber(S.settings.hud_opacity) or 1.0, true)
end

configui.onCreate("afjb_quick_pointer", function()
    -- The new Quick page loads before legacy advanced pages. Wait until all
    -- existing saved values have applied, then mirror them into Quick. The new
    -- V23.8.7 reticle toggle wins once so this release starts enabled by default.
    uevrUtils.setTimeout(250, function()
        -- The new V23.8.7 ID intentionally starts ON even when an older public
        -- settings file saved the retired V23.8.6 toggle as OFF.
        local laser_default = configui.getValue("afjb_quick_aim_reticle_v2387") ~= false
        sync_quick_settings_from_runtime(false)
        configui.setValue("afjb_v12_aim_laser", laser_default)
        configui.setValue("afjb_quick_aim_reticle_v2387", laser_default, true)
    end)
end)

configui.onUpdate("afjb_quick_pointer", function(value)
    configui.setValue("afjb_v23_pointer_enabled", value == true)
end)
configui.onUpdate("afjb_quick_pointer_hand_v31", function(value)
    configui.setValue("afjb_v31_pointer_hand", tonumber(value) == 1 and 1 or 2)
end)
configui.onUpdate("afjb_quick_pointer_select", function(value)
    configui.setValue("afjb_v23_pointer_select", math.max(1, math.min(3, tonumber(value) or 1)))
end)
configui.onUpdate("afjb_quick_hide_screen_effects", function(value)
    S.settings.hide_screen_effects = value ~= false
    S.hud_widget_scan_elapsed = 1000.0 -- V184: "now" (the quiet interval is 20 s)
    apply_hidden_hud_groups()
end)
configui.onUpdate("afjb_quick_aim_reticle_v2387", function(value)
    configui.setValue("afjb_v12_aim_laser", value == true)
end)
configui.onUpdate("afjb_quick_right_hand_visibility_v23811", function(value)
    configui.setValue("afjb_v23811_right_hand_visibility", math.max(1, math.min(3, tonumber(value) or 3)))
end)
configui.onUpdate("afjb_quick_hotbar", function(value)
    configui.setValue("afjb_v3_wrist_hotbar", value == true)
end)
configui.onUpdate("afjb_quick_body", function(value)
    configui.setValue("afjb_v23_body_enabled", value == true)
end)
configui.onUpdate("afjb_quick_temperature", function(value)
    configui.setValue("afjb_v5_wrist_temperature", value == true)
end)
configui.onUpdate("afjb_quick_ammo", function(value)
    configui.setValue("afjb_v5_wrist_ammo", value == true)
end)
configui.onUpdate("afjb_quick_preview_hotbar_v3112", function(value)
    configui.setValue("afjb_v3112_hotbar_preview", value == true)
end)
configui.onUpdate("afjb_quick_preview_body_v3112", function(value)
    configui.setValue("afjb_v3112_body_preview", value == true)
end)
configui.onUpdate("afjb_quick_preview_temperature_v3112", function(value)
    configui.setValue("afjb_v3112_temperature_preview", value == true)
end)
configui.onUpdate("afjb_quick_preview_ammo_v3112", function(value)
    configui.setValue("afjb_v3112_ammo_preview", value == true)
end)
configui.onUpdate("afjb_quick_hud_opacity", function(value)
    configui.setValue("afjb_v19_hud_opacity", math.max(0.15, math.min(1.0, tonumber(value) or 1.0)))
end)

configui.onUpdate("afjb_quick_fix_hud", function()
    restore_stable_wrist_hud_checkpoint("public verified wrist-HUD restore", true)
    sync_quick_settings_from_runtime(true)
    log("HUD VERIFIED RESTORE: final log(20260830-184603) wrist-HUD checkpoint queued for one clean remount; hands and weapons unchanged")
end)

function V234.restore_proven_hand_checkpoint(reason)
    local d = FACTORY_DEFAULTS
    local c = S.settings
    local mismatch = c.both_location.X ~= d.both_location.X
        or c.both_location.Y ~= d.both_location.Y
        or c.both_location.Z ~= d.both_location.Z
        or c.left_location.X ~= d.left_location.X
        or c.left_location.Y ~= d.left_location.Y
        or c.left_location.Z ~= d.left_location.Z
        or c.left_rotation.Pitch ~= d.left_rotation.Pitch
        or c.left_rotation.Yaw ~= d.left_rotation.Yaw
        or c.left_rotation.Roll ~= d.left_rotation.Roll
        or c.right_location_delta.X ~= d.right_location_delta.X
        or c.right_location_delta.Y ~= d.right_location_delta.Y
        or c.right_location_delta.Z ~= d.right_location_delta.Z
        or c.right_rotation_delta.Pitch ~= d.right_rotation_delta.Pitch
        or c.right_rotation_delta.Yaw ~= d.right_rotation_delta.Yaw
        or c.right_rotation_delta.Roll ~= d.right_rotation_delta.Roll
        or c.live_left_hand_tuning == true
        or c.live_left_location_delta.X ~= 0.0
        or c.live_left_location_delta.Y ~= 0.0
        or c.live_left_location_delta.Z ~= 0.0
        or c.live_left_rotation_delta.Pitch ~= 0.0
        or c.live_left_rotation_delta.Yaw ~= 0.0
        or c.live_left_rotation_delta.Roll ~= 0.0
    local raw_pair_ready = S.dedicated_raw_tracking == true
        and (S.raw_tracking_mode == "uevr_raw_openxr"
            or S.raw_tracking_mode == "uevr_raw_parented_grip"
            or S.raw_tracking_mode == "uevr_raw_openxr_world_rebased")
    if c.independent_hand_calibration==true then mismatch=true end
    if not mismatch and raw_pair_ready then
        log("HAND RESCUE: proven orientation and raw OpenXR basis already active | LEFT=178,-107,179 | RIGHT=382,-105,-177 | rebuild_queued=false")
        return false
    end

    configui.setValue("afjb_v382920_left_xyz", {d.both_location.X+d.left_location.X,d.both_location.Y+d.left_location.Y,d.both_location.Z+d.left_location.Z})
    configui.setValue("afjb_v382920_right_xyz", {d.both_location.X+d.left_location.X+d.right_location_delta.X,d.both_location.Y-d.left_location.Y+d.right_location_delta.Y,d.both_location.Z+d.left_location.Z+d.right_location_delta.Z})
    configui.setValue("afjb_v382920_left_pyr", pyr(d.left_rotation))
    configui.setValue("afjb_v382920_right_pyr", {d.left_rotation.Pitch+d.right_rotation_delta.Pitch,-d.left_rotation.Yaw+d.right_rotation_delta.Yaw,-d.left_rotation.Roll+d.right_rotation_delta.Roll})
    configui.setValue("afjb_v3111_live_left_enabled", false)
    configui.setValue("afjb_v3111_live_left_location", xyz(d.live_left_location_delta))
    configui.setValue("afjb_v3111_live_left_rotation", pyr(d.live_left_rotation_delta))
    configui.setValue("afjb_v23810_both_location", xyz(d.both_location))
    configui.setValue("afjb_v23810_left_location", xyz(d.left_location))
    configui.setValue("afjb_v23810_left_rotation", pyr(d.left_rotation))
    configui.setValue("afjb_v23810_right_location_delta", xyz(d.right_location_delta))
    configui.setValue("afjb_v23810_right_rotation_delta", pyr(d.right_rotation_delta))
    if V234.commit_staged_hand_angles then V234.commit_staged_hand_angles() end
    request_safe_hand_calibration_rebuild()
    log("HAND RESCUE: verified orientation and raw OpenXR rebuild requested"
        .. " | reason=" .. tostring(reason or "manual")
        .. " | LEFT=178,-107,179 | RIGHT=382,-105,-177"
        .. " | default_left_fit_xyz=-2.620,33.080,30.440 | default_right_fit_xyz=-14.540,-14.520,30.080 | skeletal_xyz_mutation=false | tracked_pair_rebuild_queued="
        .. tostring(S.hand_calibration_rebuild_pending == true))
    return true
end

configui.onUpdate("afjb_quick_restore_hands", function()
    V234.restore_proven_hand_checkpoint("public hand-orientation rescue")
end)

function V234.reset_safe_public_settings(reason, reset_wrist_layout)
    -- V23.8.6 incorrectly called the Advanced full reset from the public Reset
    -- All button. That path writes hand and weapon calibration rows,
    -- which queues a tracked-pair rebuild. This shared step is intentionally
    -- limited to HUD, pointer and visual preferences. Reset All invokes the
    -- conditional hand-rescue helper separately after this step completes.
    -- The small public reset is visual-only. It must never detach/remount the
    -- user's working wrist HUD. Reset All explicitly opts into the immutable
    -- verified checkpoint.
    if reset_wrist_layout == true then
        restore_stable_wrist_hud_checkpoint(reason, true)
    end
    reset_v23_pointer_controls()
    for _, kind in ipairs(HUD_HIDE_ORDER) do S.settings["hide_" .. kind] = false end
    S.settings.hide_screen_effects = FACTORY_DEFAULTS.hide_screen_effects == true
    configui.setValue("afjb_v19_hud_opacity", FACTORY_DEFAULTS.hud_opacity or 1.0)
    configui.setValue("afjb_v12_aim_laser", FACTORY_DEFAULTS.aim_laser_enabled == true)
    configui.setValue("afjb_v2385_native_reticle_scale", FACTORY_DEFAULTS.native_reticle_scale or 3.0)
    configui.setValue("afjb_quick_reticle_color", FACTORY_DEFAULTS.native_reticle_color or 1)
    configui.setValue("afjb_quick_reticle_brightness", FACTORY_DEFAULTS.native_reticle_brightness or 1.0)
    configui.setValue("afjb_v23811_right_hand_visibility", FACTORY_DEFAULTS.right_hand_visibility_mode or 3)
    configui.setValue("afjb_v23811_haptics_enabled", FACTORY_DEFAULTS.haptics_enabled == true)
    configui.setValue("afjb_v23811_haptics_intensity", FACTORY_DEFAULTS.haptics_intensity or 0.60)
    configui.setValue("afjb_v23812_haptic_hold_enabled", FACTORY_DEFAULTS.haptic_hold_enabled == true)
    configui.setValue("afjb_v23812_haptic_use_enabled", FACTORY_DEFAULTS.haptic_use_enabled == true)
    configui.setValue("afjb_v3_restore_a", FACTORY_DEFAULTS.restore_right_a)
    sync_quick_settings_from_runtime(true)
    log("QUICK RESET SAFE: wrist HUD remounted and pointer/visual defaults restored"
        .. " | wrist_hud_layout=" .. (reset_wrist_layout == true and "log_20260830_184603_final_checkpoint" or "untouched")
        .. " | hands_changed_by_this_step=false"
        .. " | weapon_transforms_preserved=true"
        .. " | exact_weapon_profiles_preserved=true"
        .. " | hand_rebuild_queued_by_this_step=false")
end

configui.onUpdate("afjb_quick_reset_public", function()
    V234.reset_safe_public_settings("public feature reset", false)
end)
configui.onUpdate("afjb_quick_restore_all", function()
    V234.reset_safe_public_settings("public Reset All working defaults", true)
    V234.restore_proven_hand_checkpoint("public Reset All working defaults")
    log("RESET ALL WORKING DEFAULTS: final log(20260830-184603) wrist-HUD checkpoint plus proven raw-OpenXR hand orientation restored; weapons unchanged")
end)

configui.onUpdate("afjb_reset", function()
    restore_default_snapshot()
end)
configui.onUpdate("afjb_log", function() heartbeat() end)
-- Compatibility for the explicitly global Reset All paths. Individual fit
-- controls below never call this paired lifecycle reset.
function V234.commit_staged_hand_angles()
    local cfg=S.settings
    cfg.independent_left_rotation=rotation_from_value(configui.getValue("afjb_v382920_left_pyr"),V234.effective_hand_rotation(Handed.Left))
    cfg.independent_right_rotation=rotation_from_value(configui.getValue("afjb_v382920_right_pyr"),V234.effective_hand_rotation(Handed.Right))
    cfg.independent_hand_calibration=true
    for _,side in ipairs({"left","right"}) do
        configui.setValue("afjb_v382921_"..side.."_angle_committed",pyr(cfg["independent_"..side.."_rotation"]),true)
        V234.sync_hand_fit_fields(side)
    end
    configui.setValue("afjb_v382920_saved",true,true)
    configui.setValue("afjb_v382921_angles_committed",true,true)
    request_safe_hand_calibration_rebuild()
end
function V234.sync_hand_fit_fields(side)
    local hand=side=="left" and Handed.Left or Handed.Right
    local pos=V234.saved_hand_position_offset(hand)
    local rot=V234.effective_hand_rotation(hand)
    local prefix="afjb_v382927_"..side.."_"
    for _,axis in ipairs({"X","Y","Z"}) do configui.setValue(prefix..axis,pos[axis],true) end
    for _,axis in ipairs({"Pitch","Yaw","Roll"}) do configui.setValue(prefix..axis,rot[axis],true) end
end
function V234.apply_one_hand_fit_angle(side,hand)
    -- An equipped item's own wrist pose must not become the calibration base.
    if hand==Handed.Right and tostring(S.held_category or "none")~="none" then
        log("HAND FIT: put the held item away before applying RIGHT angles")
        return
    end
    local prefix="afjb_v382927_"..side.."_"
    local rotation={Pitch=configui.getValue(prefix.."Pitch") or 0,
        Yaw=configui.getValue(prefix.."Yaw") or 0,Roll=configui.getValue(prefix.."Roll") or 0}
    if hands.exists() then
        local ok,done=pcall(hands.setCalibrationRotation,hand,rotation,"Arms")
        if not ok or not done then log("HAND FIT: "..side.." angle not applied; "..tostring(done));return end
    end
    S.settings["independent_"..side.."_rotation"]=rotation
    if hand==Handed.Left then S.watch_visual_mount=nil end
    if hand==Handed.Right then destroy_aim_reference_anchor() end
    if S.controller_owned_hands and valid(S.raw_tracking_components[hand]) then
        V234.capture_controller_hand_mount(hand,S.raw_tracking_components[hand])
        V234.apply_raw_hand_position_offset(hand)
    end
    local hud_anchor=hand==Handed.Left and S.left_wrist_hud_anchor or S.right_wrist_hud_anchor
    if valid(hud_anchor) and V234.set_wrist_hud_pose then
        V234.set_wrist_hud_pose(hud_anchor,visual_hand_component(hand),hand==Handed.Left and "l_hand" or "r_hand")
    end
    S.settings.independent_hand_calibration=true
    configui.setValue("afjb_v382920_"..side.."_pyr",pyr(rotation),true)
    configui.setValue("afjb_v382921_"..side.."_angle_committed",pyr(rotation),true)
    configui.setValue("afjb_v382921_angles_committed",true,true)
    configui.setValue("afjb_v382920_saved",true,true)
    log("HAND FIT: "..side.." angle applied | other_hand_untouched=true | pair_rebuild=false")
end
function V234.register_hand_fit_handlers(side,hand)
    local prefix="afjb_v382927_"..side.."_"
    configui.onUpdate(prefix.."neutral",function()
        local ok,result=pcall(V234.wrist_pivot.set_neutral,V234.wrist_pivot,hand)
        if ok and result then
            local q=V234.wrist_pivot.hands[hand].ref
            configui.setValue(prefix.."neutral_quat",{q.x,q.y,q.z,q.w},true)
            configui.setValue(prefix.."neutral_saved",true,true)
            local persisted,save_error=pcall(function()
                configui.save(configui.getPanelID(prefix.."neutral_saved"))
            end)
            if not persisted then log("HAND PIVOT: neutral save failed: "..tostring(save_error)) end
        end
        if not ok or not result then log("HAND PIVOT: neutral pose not captured; hand tracking must be active") end
    end)
    local function set_position(pos)
        S.settings["independent_"..side.."_location"]={X=pos.X,Y=pos.Y,Z=pos.Z}
        S.settings.independent_hand_calibration=true
        configui.setValue("afjb_v382920_"..side.."_xyz",xyz(pos),true)
        configui.setValue("afjb_v382920_saved",true,true)
        V234.apply_raw_hand_position_offset(hand)
    end
    local function bind_axis(axis)
        configui.onUpdate(prefix..axis,function(value)
            local pos=V234.saved_hand_position_offset(hand)
            pos[axis]=tonumber(value) or pos[axis]
            set_position(pos)
        end)
    end
    bind_axis("X");bind_axis("Y");bind_axis("Z")
    configui.onUpdate(prefix.."apply",function() V234.apply_one_hand_fit_angle(side,hand) end)
    configui.onUpdate(prefix.."zero",function()
        set_position({X=0,Y=0,Z=0});V234.sync_hand_fit_fields(side)
    end)
    configui.onUpdate(prefix.."reset",function()
        local d=FACTORY_DEFAULTS
        local pos=hand==Handed.Left
            and {X=d.both_location.X+d.left_location.X,Y=d.both_location.Y+d.left_location.Y,Z=d.both_location.Z+d.left_location.Z}
            or {X=d.both_location.X+d.left_location.X+d.right_location_delta.X,Y=d.both_location.Y-d.left_location.Y+d.right_location_delta.Y,Z=d.both_location.Z+d.left_location.Z+d.right_location_delta.Z}
        set_position(pos);V234.sync_hand_fit_fields(side)
    end)
    -- Existing reset/profile paths still target these stored vectors.
    configui.onUpdate("afjb_v382920_"..side.."_xyz",function(value)
        set_position(vector_from_value(value,V234.saved_hand_position_offset(hand)))
        V234.sync_hand_fit_fields(side)
    end)
end
function V234.update_hand_pivot_status()
    configui.setLabel("afjb_v382929_status",S.controller_owned_hands
        and "Each visual hand is parented to its own tracked controller grip"
        or "Legacy hand tracking is active")
end
function V234.install_independent_hand_calibration_ui()
    local layout={
        {widgetType="text",label="Hands follow their own controller grip. Adjust only local mesh fit below."},
        {widgetType="text",id="afjb_v382929_status",label="Wrist correction: checking..."},
        {widgetType="text",label="Zero anchors the visible wrist to the tracked grip. Left and right edits are independent."},
        {widgetType="drag_float3",id="afjb_v382946_local_left",label="LEFT local mesh XYZ (cm)",speed=0.02,range={-15,15},initialValue={0,0,0},width=320},
        {widgetType="button",id="afjb_v382946_reset_left",label="Center LEFT on controller",size={260,26}},
        {widgetType="drag_float3",id="afjb_v382946_local_right",label="RIGHT local mesh XYZ (cm)",speed=0.02,range={-15,15},initialValue={0,0,0},width=320},
        {widgetType="button",id="afjb_v382946_reset_right",label="Center RIGHT on controller",size={260,26}},
        {widgetType="text",label="Hand angles below change mesh pose only. They do not move the tracked grip."}
    }
    for _,side in ipairs({"left","right"}) do
        local title=string.upper(side)
        local prefix="afjb_v382927_"..side.."_"
        layout[#layout+1]={widgetType="tree_node",id=prefix.."tree",label=title.." hand pose (advanced)",initialOpen=false}
        for _,axis in ipairs({"X","Y","Z"}) do
            layout[#layout+1]={widgetType="drag_float",id=prefix..axis,isHidden=true,initialValue=0}
        end
        layout[#layout+1]={widgetType="tree_node",id=prefix.."angle_tree",label=title.." angle adjustment",initialOpen=false}
        for _,axis in ipairs({"Pitch","Yaw","Roll"}) do
            layout[#layout+1]={widgetType="drag_float",id=prefix..axis,label=title.." "..axis,speed=0.25,range={-720,720},initialValue=0,width=260}
        end
        layout[#layout+1]={widgetType="text",label="Put held items away before applying RIGHT angles."}
        layout[#layout+1]={widgetType="button",id=prefix.."apply",label="Apply "..title.." angles only",size={260,28}}
        layout[#layout+1]={widgetType="tree_pop"}
        layout[#layout+1]={widgetType="tree_pop"}
        layout[#layout+1]={widgetType="drag_float4",id=prefix.."neutral_quat",isHidden=true,initialValue={0,0,0,1}}
        layout[#layout+1]={widgetType="checkbox",id=prefix.."neutral_saved",isHidden=true,initialValue=false}
        for _,id in ipairs({"afjb_v382920_"..side.."_xyz","afjb_v382920_"..side.."_pyr","afjb_v382921_"..side.."_angle_committed","afjb_v382926_old_"..side.."_xyz"}) do
            layout[#layout+1]={widgetType="drag_float3",id=id,isHidden=true,initialValue={0,0,0}}
        end
    end
    layout[#layout+1]={widgetType="tree_node",id="afjb_v382938_probe_tree",label="Tracking numbers (optional)",initialOpen=false}
    layout[#layout+1]={widgetType="checkbox",id="afjb_v382964_plain_surfaces",label="Plain aligned surfaces (texture comparison)",initialValue=false}
    layout[#layout+1]={widgetType="button",id="afjb_v382952_plain_material",label="Compare original hand material",size={260,28}}
    layout[#layout+1]={widgetType="text",label="Game texture surfaces start ON when a compatible third-person shader is available. Plain geometry is the fallback. Original material comparison can displace the hand."}
    layout[#layout+1]={widgetType="button",id="afjb_v382950_controller_outlines",label="Show controller outlines",size={260,28}}
    layout[#layout+1]={widgetType="text",label="Cyan = left grip; orange = right grip. Each box is 6 cm wide, centered on the tracked grip. Starts OFF."}
    layout[#layout+1]={widgetType="text",label="Start while testing. Refreshes four times per second; logs up to 20 seconds per start."}
    layout[#layout+1]={widgetType="button",id="afjb_v382938_probe_toggle",label="Start tracking numbers",size={260,28}}
    layout[#layout+1]={widgetType="text",label="With local XYZ at zero, the visible wrist should be on its grip. The mesh root can be elsewhere."}
    layout[#layout+1]={widgetType="text",id="afjb_v382938_probe_left",label="LEFT: stopped"}
    layout[#layout+1]={widgetType="text",id="afjb_v382938_probe_right",label="RIGHT: stopped"}
    layout[#layout+1]={widgetType="tree_pop"}
    for _,id in ipairs({"afjb_v382920_saved","afjb_v382921_angles_committed","afjb_v382926_backup_saved","afjb_v382929_compat_initialized"}) do
        layout[#layout+1]={widgetType="checkbox",id=id,isHidden=true,initialValue=false}
    end
    table.insert(panel,{panelLabel="Hands - Simple Fit",saveFile="abiotic_v38_29_20_independent_hands",layout=layout})
    for _,side in ipairs({"left","right"}) do
        local hand=side=="left" and Handed.Left or Handed.Right
        local id="afjb_v382946_local_"..side
        configui.onCreateOrUpdate(id,function(value)
            local offset=vector_from_value(value,{X=0,Y=0,Z=0})
            S.settings["controller_local_"..side]={
                X=math.max(-15,math.min(15,offset.X)),
                Y=math.max(-15,math.min(15,offset.Y)),
                Z=math.max(-15,math.min(15,offset.Z))}
            V234.apply_raw_hand_position_offset(hand)
        end)
        configui.onUpdate("afjb_v382946_reset_"..side,function()
            configui.setValue(id,{0,0,0})
        end)
    end
    configui.onUpdate("afjb_v382928_stable_pivot",function(value)
        local enabled=V234.wrist_pivot:set_enabled(value)
        if value==true and not enabled then configui.setValue("afjb_v382928_stable_pivot",false,true) end
        V234.update_hand_pivot_status()
    end)
    configui.onUpdate("afjb_v382934_wrist_anchor",function(value)
        S.controller_locked_hands=value~=false
        V234.apply_all_raw_hand_position_offsets()
        V234.update_hand_pivot_status()
        log("HAND TRACKING MODE: "..(S.controller_locked_hands and "visible wrist anchored to controller grip" or "saved custom fit").." | saved_fit_preserved=true")
    end)
    configui.onUpdate("afjb_v382935_forward_cm",function(value)
        S.hand_forward_cm=math.max(0,math.min(60,tonumber(value) or 30.0))
    end)
    configui.onUpdate("afjb_v382936_recenter_forward",function()
        S.hand_forward_world=nil
        log("HAND FORWARD: recenter requested; capture on next stereo frame")
    end)
    configui.onUpdate("afjb_v382938_probe_toggle",function()
        S.fit_probe_enabled=not S.fit_probe_enabled
        S.fit_probe_elapsed=0
        S.fit_probe_due=S.fit_probe_enabled
        S.fit_probe_pending=nil
        S.origin_probe_log_count=0
        S.origin_probe_log_next=0
        configui.setLabel("afjb_v382938_probe_toggle",S.fit_probe_enabled
            and "Stop tracking numbers" or "Start tracking numbers")
        if not S.fit_probe_enabled then
            configui.setLabel("afjb_v382938_probe_left","LEFT: stopped")
            configui.setLabel("afjb_v382938_probe_right","RIGHT: stopped")
        end
    end)
    configui.onUpdate("afjb_v382950_controller_outlines",function()
        S.controller_outlines_enabled=not S.controller_outlines_enabled
        V234.destroy_controller_outlines()
        if S.controller_outlines_enabled then
            for hand=Handed.Left,Handed.Right do
                local grip=V234.ensure_raw_grip_reference(hand)
                V234.create_controller_outline(hand,grip)
            end
        end
        configui.setLabel("afjb_v382950_controller_outlines",S.controller_outlines_enabled
            and "Hide controller outlines" or "Show controller outlines")
        log("CONTROLLER OUTLINE: "..(S.controller_outlines_enabled and "enabled" or "disabled"))
    end)
    configui.onCreateOrUpdate("afjb_v382964_plain_surfaces",function(value)
        local enabled=value==true
        if S.plain_aligned_surfaces==enabled then return end
        S.plain_aligned_surfaces=enabled
        V234.refresh_aligned_surfaces()
    end)
    configui.onUpdate("afjb_v382952_plain_material",function()
        S.hand_material_probe_enabled=not S.hand_material_probe_enabled
        if not V234.apply_hand_material_probe() then S.hand_material_probe_enabled=false end
        configui.setLabel("afjb_v382952_plain_material",S.hand_material_probe_enabled
            and "Compare original hand material" or "Use aligned colour hands")
    end)
    V234.register_hand_fit_handlers("left",Handed.Left)
    V234.register_hand_fit_handlers("right",Handed.Right)
end
V234.install_independent_hand_calibration_ui()
-- V115: the "Controller Profiles" page is gone. One layout (Quest / Rift Touch)
-- is used for every headset; the Steam Frame plays best with it too.
-- One dedicated owner for wrist HUD controls. Migrate persisted values
-- before ConfigUI loads; other files keep their unrelated settings intact.
require("libs/abiotic_wrist_ui").consolidate(panel,json,log)
require("libs/abiotic_hud_recovery").run(json,log)
table.insert(panel[1].layout,{widgetType="checkbox",id="afjb_v382959_original_item_shading",
    label="Original weapon/watch shading (comparison)",initialValue=false})
configui.onCreateOrUpdate("afjb_v382959_original_item_shading",function(value)
    S.original_item_materials=value==true
    V234.apply_watch_material_baseline()
    V234.apply_weapon_material_baseline(S.held_visual)
    mount_watch_to_left_hand()
end)
-- V93: fold long flat runs of controls into sections that start closed. Layout
-- rows only: no control, widget id, saveFile or handler changes (see the lib).
pcall(function() require("libs/abiotic_menu_sections").apply(panel,log) end)
-- V101: the friends' page is made first so it is the top entry in UEVR's
-- list; the runtime fills it in a moment later (same id).
pcall(function() configui.create({{panelLabel="Abiotic VR - Start Here",id="afvr_v100_start_here",layout={{widgetType="text",label="Loading..."}}}}) end)
-- V147: tidy pages (HUD & Menus, Hands & Weapons, Body, Arms & Suits); see libs/abiotic_page_plan.lua
pcall(function() require("libs/abiotic_page_plan").apply(configui,log) end)
configui.create(panel)
S.controller_locked_hands=true
S.hand_forward_cm=0.0
S.controller_profile=1 -- V115: Quest / Rift Touch layout only
-- UEVR's touch-to-D-pad emulation is separate from physical/OpenXR D-pad actions.
-- Disabling it avoids incidental thumbrest contact producing menu commands.
function V234.reassert_dpad_touch_guard()
    local vr=uevr.params.vr
    local now=os.clock()
    if now-(S.dpad_touch_last_check or -100)>1.0 then
        S.dpad_touch_last_check=now
        local ok,value=pcall(function() return vr:get_mod_value("VR_DPadShifting") end)
        if ok and value~="false" and value~="0" then
            if pcall(function() vr.set_mod_value("VR_DPadShifting","false") end) then
                S.dpad_touch_repairs=(S.dpad_touch_repairs or 0)+1
            end
        end
    end
end
function V234.set_dpad_touch_guard(enabled)
    local vr=uevr.params.vr
    if S.dpad_touch_previous==nil then
        pcall(function() S.dpad_touch_previous=vr:get_mod_value("VR_DPadShifting") end)
    end
    if S.dpad_touch_previous==nil then return false end
    local desired=enabled and "false" or S.dpad_touch_previous
    local ok=pcall(function() vr.set_mod_value("VR_DPadShifting",desired) end)
    return ok
end
configui.onUpdate("afjb_v382930_dpad_touch_off",function(value)
    if not V234.set_dpad_touch_guard(value==true) then
        configui.setValue("afjb_v382930_dpad_touch_off",false,true)
    end
end)
-- V115: Quest / Rift Touch is the only layout (exactly what the old "Quest"
-- profile did): UEVR's own D-pad setting is left as the player has it.
configui.setValue("afjb_v382930_dpad_touch_off",false,true)
V234.set_dpad_touch_guard(false)
log("CONTROLLER PROFILE: Quest / Rift Touch (only layout) | face_buttons=native_XInput")
function V234.load_independent_hand_calibration_ui()
    local cfg=S.settings
    if configui.getValue("afjb_v382920_saved")==true then
        local old_left=vector_from_value(configui.getValue("afjb_v382920_left_xyz"),V234.saved_hand_position_offset(Handed.Left))
        local old_right=vector_from_value(configui.getValue("afjb_v382920_right_xyz"),V234.saved_hand_position_offset(Handed.Right))
        cfg.independent_left_location=V234.copy_hand_position(old_left)
        cfg.independent_right_location=V234.copy_hand_position(old_right)
        local committed=configui.getValue("afjb_v382921_angles_committed")==true
        cfg.independent_left_rotation=rotation_from_value(configui.getValue(committed and "afjb_v382921_left_angle_committed" or "afjb_v382920_left_pyr"),V234.effective_hand_rotation(Handed.Left))
        cfg.independent_right_rotation=rotation_from_value(configui.getValue(committed and "afjb_v382921_right_angle_committed" or "afjb_v382920_right_pyr"),V234.effective_hand_rotation(Handed.Right))
        cfg.independent_hand_calibration=true
    else
        configui.setValue("afjb_v382920_left_xyz",xyz(V234.saved_hand_position_offset(Handed.Left)),true)
        configui.setValue("afjb_v382920_right_xyz",xyz(V234.saved_hand_position_offset(Handed.Right)),true)
        configui.setValue("afjb_v382920_left_pyr",pyr(V234.effective_hand_rotation(Handed.Left)),true)
        configui.setValue("afjb_v382920_right_pyr",pyr(V234.effective_hand_rotation(Handed.Right)),true)
    end
    if configui.getValue("afjb_v382921_angles_committed")~=true then
        configui.setValue("afjb_v382921_left_angle_committed",pyr(cfg.independent_left_rotation or V234.effective_hand_rotation(Handed.Left)),true)
        configui.setValue("afjb_v382921_right_angle_committed",pyr(cfg.independent_right_rotation or V234.effective_hand_rotation(Handed.Right)),true)
        configui.setValue("afjb_v382921_angles_committed",true,true)
    end
end
V234.load_independent_hand_calibration_ui()
function V234.restore_saved_neutral(side,hand)
    local prefix="afjb_v382927_"..side.."_"
    if configui.getValue(prefix.."neutral_saved")==true then
        return V234.wrist_pivot:restore_neutral(hand,configui.getValue(prefix.."neutral_quat"))
    end
    return false
end
V234.restore_saved_neutral("left",Handed.Left)
V234.restore_saved_neutral("right",Handed.Right)
-- V28 saved the option OFF when its unsupported Lua-only path failed. Retry
-- once with the native adapter; later manual OFF choices remain untouched.
if configui.getValue("afjb_v382929_compat_initialized")~=true and V234.wrist_pivot.supported then
    configui.setValue("afjb_v382928_stable_pivot",true,true)
    configui.setValue("afjb_v382929_compat_initialized",true,true)
end
if not V234.wrist_pivot:set_enabled(configui.getValue("afjb_v382928_stable_pivot")~=false) then
    configui.setValue("afjb_v382928_stable_pivot",false,true)
end
V234.update_hand_pivot_status()
S.settings.independent_left_location=V234.saved_hand_position_offset(Handed.Left)
S.settings.independent_right_location=V234.saved_hand_position_offset(Handed.Right)
S.settings.independent_left_rotation=V234.effective_hand_rotation(Handed.Left)
S.settings.independent_right_rotation=V234.effective_hand_rotation(Handed.Right)
S.settings.independent_hand_calibration=true
V234.sync_hand_fit_fields("left")
V234.sync_hand_fit_fields("right")
-- Historical broad default promotion retired in V38.29.66.
-- Historical broad default promotion retired in V38.29.66.
-- Historical broad default promotion retired in V38.29.66.
-- Historical broad default promotion retired in V38.29.66.
refresh_weapon_profile_editor(S.held_profile_key)
S.default_snapshot = clone_value(FACTORY_DEFAULTS)
log("DEFAULTS: immutable V22 Reset baseline ready"
    .. " | ranged=" .. string.format("%.1f,%.1f,%.1f", FACTORY_DEFAULTS.ranged_rotation.Pitch, FACTORY_DEFAULTS.ranged_rotation.Yaw, FACTORY_DEFAULTS.ranged_rotation.Roll)
    .. " | melee=" .. string.format("%.1f,%.1f,%.1f", FACTORY_DEFAULTS.melee_rotation.Pitch, FACTORY_DEFAULTS.melee_rotation.Yaw, FACTORY_DEFAULTS.melee_rotation.Roll)
    .. " | hotbar_scale=" .. tostring(FACTORY_DEFAULTS.hotbar_scale)
    .. " | temperature_scale=" .. tostring(FACTORY_DEFAULTS.temperature_scale)
    .. " | ammo_scale=" .. tostring(FACTORY_DEFAULTS.ammo_scale)
    .. " | hud_opacity=" .. tostring(FACTORY_DEFAULTS.hud_opacity))

hands.onCreatedCallback(function(hand, component, component_name)
    pcall(function()
        if component.SetIsReplicated ~= nil then component:SetIsReplicated(false) end
    end)
    pcall(function() component:SetCollisionEnabled(0) end)
    pcall(function() component:SetGenerateOverlapEvents(false) end)
    pcall(function() component:SetCastShadow(false) end)
    log((hand == Handed.Left and "LEFT" or "RIGHT")
        .. " hand created by uevrlib | component=" .. tostring(component_name))
end)

-- Freeze the forward basis in world space during ordinary hand/head motion.
-- Only an intentional turning-stick input allows the player-facing basis to
-- update. The two raw grips continue to track without any positional easing.
function V234.stable_hand_forward()
    local active=os.clock()<(S.hand_turn_active_until or 0)
    if (not S.hand_forward_world or active) and valid(S.local_pawn) then
        local direction=nil
        pcall(function() direction=S.local_pawn:GetActorForwardVector() end)
        local x=tonumber(direction and direction.X)
        local y=tonumber(direction and direction.Y)
        if x and y and x==x and y==y and x*x+y*y>0.64 then
            local basis=S.hand_forward_world or {X=0,Y=0}
            local length=math.sqrt(x*x+y*y)
            basis.X=x/length;basis.Y=y/length
            S.hand_forward_world=basis
            S.hand_forward_basis_updates=S.hand_forward_basis_updates+1
        end
    end
    return S.hand_forward_world
end
function V234.align_raw_hand_roots(view_index)
    if S.controller_owned_hands then return end
    if S.controller_locked_hands~=true or S.raw_world_rebase_active
        or (tonumber(view_index) or -1)~=1 or not both_hands_exist() then return end
    local forward=V234.stable_hand_forward()
    for hand=Handed.Left,Handed.Right do
        local component=S.raw_tracking_components[hand]
        if valid(component) then
            local reference=V234.ensure_raw_grip_reference(hand)
            local ok,root,grip=pcall(function()
                return component:K2_GetComponentLocation(),
                    reference and reference:K2_GetComponentLocation() or nil
            end)
            if ok then
                -- A weapon animation moves the right wrist socket by 5-20 cm.
                -- Chasing that socket translates the entire hand with it.
                -- The raw grip is the sole positional authority for each root.
                local target=V234.hand_anchor:target(hand,root,grip,
                    forward,S.hand_forward_cm)
                if target then
                    local moved=pcall(function()
                        local vectors=S.raw_hand_world_vectors
                        if not vectors then
                            vectors={[Handed.Left]=uevrUtils.vector(0,0,0),
                                [Handed.Right]=uevrUtils.vector(0,0,0)}
                            S.raw_hand_world_vectors=vectors
                        end
                        local position=vectors[hand]
                        position.X=target.X;position.Y=target.Y;position.Z=target.Z
                        component:K2_SetWorldLocation(position,false,reusable_hit_result,false)
                    end)
                    if moved then V234.hand_anchor.applies=V234.hand_anchor.applies+1
                    else V234.hand_anchor.failures=V234.hand_anchor.failures+1 end
                end
            else
                V234.hand_anchor.failures=V234.hand_anchor.failures+1
                V234.hand_anchor.last_reason="raw_world_pose_read_failed"
            end
        end
    end
end

-- Sample after placement on the second stereo eye. Only the opt-in probe
-- performs bone reads; UI labels are updated later on the game thread.
function V234.sample_fit_probe(view_index,world_to_meters,view_position)
    if not S.fit_probe_enabled or not S.fit_probe_due
        or (tonumber(view_index) or -1)~=1 then return end
    S.fit_probe_due=false
    local labels={}
    -- Native runtime poses bypass the generated grip component being tested.
    -- Allocate only when the user starts this optional display.
    local vr=uevr.params.vr
    if not V234.origin_probe_vectors then
        V234.origin_probe_vectors={head=UEVR_Vector3f.new(),grip=UEVR_Vector3f.new(),
            quat=UEVR_Quaternionf.new()}
    end
    local poses=V234.origin_probe_vectors
    local head_ok=pcall(function() vr.get_pose(vr.get_hmd_index(),poses.head,poses.quat) end)
    local scale_ok,scale=pcall(function() return tonumber(vr:get_mod_value("VR_WorldScale")) end)
    local units=scale_ok and scale and tonumber(world_to_meters) and world_to_meters*scale or nil
    local write_log=os.clock()>=(S.origin_probe_log_next or 0) and (S.origin_probe_log_count or 0)<20
    if write_log then
        S.origin_probe_log_next=os.clock()+1
        S.origin_probe_log_count=(S.origin_probe_log_count or 0)+1
    end
    local automatic=not S.controller_owned_hands and S.controller_locked_hands==true
        and not S.raw_world_rebase_active
    local mode=S.controller_owned_hands and "controller" or
        (automatic and "automatic" or
            (S.raw_world_rebase_active and "rebase" or "custom"))
    for hand=Handed.Left,Handed.Right do
        local component=S.raw_tracking_components[hand]
        local reference=S.raw_grip_references[hand]
        if valid(component) and not valid(reference) then
            reference=V234.ensure_raw_grip_reference(hand)
        end
        local root,grip,wrist=nil,nil,nil
        if valid(component) and valid(reference) then
            pcall(function() root=component:K2_GetComponentLocation() end)
            pcall(function() grip=reference:K2_GetComponentLocation() end)
            pcall(function()
                local bone=uevrUtils.fname_from_string(hand==Handed.Left and "l_hand" or "r_hand")
                if component:GetBoneIndex(bone)~=-1 then
                    local pose=component:GetBoneTransformByName(bone,0)
                    wrist=pose and pose.Translation or nil
                end
            end)
        end
        local sample=V234.fit_diagnostics.measure(grip,root,wrist,
            S.hand_forward_world,S.hand_forward_cm,automatic)
        labels[hand]=V234.fit_diagnostics.describe(
            hand==Handed.Left and "LEFT" or "RIGHT",sample,mode)
        local grip_ok=pcall(function()
            local index=hand==Handed.Left and AFVR_HANDS.left_index() or AFVR_HANDS.right_index()
            vr.get_pose(index,poses.grip,poses.quat)
        end)
        local origin=head_ok and grip_ok and V234.fit_diagnostics.measure_origin(
            poses.head,poses.grip,view_position,grip,units) or nil
        labels[hand]=labels[hand]..V234.fit_diagnostics.describe_origin(origin)
        if write_log then log("HAND ORIGIN PROBE: "..labels[hand]:gsub("\n"," | ")) end
    end
    S.fit_probe_pending=labels
end

-- Run after UEVR refreshes both controller-driven components, just before render.
uevrUtils.registerUEVRCallback("postCalculateStereoView", function(
    _device,view_index,_world_to_meters,_view_position,_rotation,_is_double
)
    if not S.controller_owned_hands then
        V234.apply_raw_world_rebase(view_index)
        V234.align_raw_hand_roots(view_index)
    end
    V234.sample_fit_probe(view_index,_world_to_meters,_view_position)
end, -1000)

-- Explicitly synchronize our game-specific cached references with uevrlib's
-- own level lifecycle. This is essential for dedicated-server client travel,
-- where the old hand actors can be destroyed before get_local_pawn(0) starts
-- returning the newly possessed pawn.
uevrUtils.registerUEVRCallback("on_client_restart", function(new_pawn)
    if not valid(new_pawn) then return end
    local controller = safe_property(new_pawn, "Controller")
    if valid(controller) then
        local checked, is_local = false, false
        pcall(function()
            is_local = controller:IsLocalController() == true
            checked = true
        end)
        if checked and not is_local then
            log("LIFECYCLE: ignored ClientRestart for explicitly non-local pawn | pawn=" .. tostring(safe_address(new_pawn)))
            return
        end
    end
    local new_key = safe_address(new_pawn)
    -- V266: into a vehicle, or back out of it into the same character: nothing is rebuilt
    -- (see get_local_pawn). Off: _G.AbioticFactorVR_V38.afvr_vehicle_keep=false
    if _G.AbioticFactorVR_V38.afvr_vehicle_keep~=false then
        local ride=S.v266_ride
        if ride~=nil and new_key==ride.character_key and valid(ride.character) then
            S.v266_ride=nil
            S.waiting_for_character_pawn=false
            S.client_restart_pawn=new_pawn
            S.v266_rides=(S.v266_rides or 0)+1
            log(string.format("VEHICLE RIDE: out | back in the same character after %.0f s; hands, wrist HUD, watch and held item were kept (nothing rebuilt) | rides=%d",
                os.clock()-(ride.at or os.clock()),S.v266_rides))
            return
        end
        if ride~=nil then
            S.v266_ride=nil
            S.waiting_for_character_pawn=false
            log("VEHICLE RIDE: ended by another pawn; normal handling")
        elseif S.pawn_key~=nil and S.pawn_key~=new_key and not S.transition_active
            and valid(S.local_pawn) and valid(S.fp_arms) and pawn_is_in_current_world(S.local_pawn) then
            local class_name=""
            pcall(function() class_name=new_pawn:get_class():get_fname():to_string() end)
            if class_name:lower():find("vehicle",1,true) and not valid(safe_property(new_pawn,"FPArms")) then
                S.v266_ride={vehicle=new_pawn,vehicle_key=new_key,character=S.local_pawn,character_key=S.pawn_key,class=class_name,at=os.clock()}
                S.client_restart_pawn=S.local_pawn
                log("VEHICLE RIDE: in | "..class_name.." | your hands, wrist HUD and watch stay while you drive; nothing is rebuilt on getting out")
                return
            end
        end
    end
    local possession_changed = S.pawn_key ~= nil and S.pawn_key ~= new_key
    if possession_changed then
        S.possession_transition_count = S.possession_transition_count + 1
        S.waiting_for_character_pawn = true
        log("VEHICLE/POSSESSION: local pawn changed; suspending character presentation until FPArms return"
            .. " | from=" .. tostring(S.pawn_key) .. " | to=" .. tostring(new_key)
            .. " | transitions=" .. tostring(S.possession_transition_count))
    end
    if S.pawn_key ~= nil and S.pawn_key ~= new_key and not S.transition_active then
        begin_world_transition("ClientRestart assigned a new local pawn")
    end
    S.client_restart_pawn = new_pawn
    S.client_restart_count = S.client_restart_count + 1
    -- 021215 shows ClientRestart only on the network-client possession path.
    -- From this point the generated visual hands use raw UEVR/OpenXR states;
    -- the Unreal MotionController roots remain untouched for camera safety.
    S.possession_raw_tracking_required = true
    S.dedicated_raw_tracking = true
    S.raw_last_location = {}
    S.raw_motion_samples[Handed.Left] = 0
    S.raw_motion_samples[Handed.Right] = 0
    S.raw_offworld_scans = 0
    S.raw_world_previous_offset = nil
    S.raw_world_hand_offsets = {}
    S.raw_world_rebase_settled = false
    S.raw_world_healthy_seen = false
    S.raw_world_healthy_skip_logged = false
    S.net_mode = "client_restart"
    pcall(function()
        if new_pawn.GetNetMode ~= nil then S.net_mode = tostring(new_pawn:GetNetMode()) end
    end)
    S.scan_timer = 1.0
    log("LIFECYCLE: ClientRestart captured possessed local pawn; immediate recovery scan armed"
        .. " | pawn=" .. tostring(new_key) .. " | events=" .. tostring(S.client_restart_count)
        .. " | dedicated_raw_tracking=true | net_mode=" .. tostring(S.net_mode))
end, 1000)

uevrUtils.registerPreLevelChangeCallback(function(_level, level_name)
    -- World travel receives a fresh ClientRestart if raw tracking is needed.
    -- Clearing the possession-only latch here prevents it leaking into menus
    -- or an unrelated single-player world while preserving vehicle swaps,
    -- which occur inside the current Facility world without this callback.
    S.possession_raw_tracking_required = false
    S.waiting_for_character_pawn = false
    S.client_restart_pawn = nil
    begin_world_transition("pre-level-change:" .. tostring(level_name or "unknown"))
end)
uevrUtils.registerLevelChangeCallback(function(_level, level_name)
    S.world_key = current_world_key()
    S.scan_timer = 1.0 -- force recovery scan on the next engine tick
    S.v144_level_name=tostring(level_name or "")
    log("LIFECYCLE: new level observed | level=" .. tostring(level_name or "unknown")
        .. " | recovery_scan_armed=true")
end)

uevr.params.sdk.callbacks.on_script_reset(function()
    pcall(V234.v228_lower_held,false)
    if S.dpad_touch_previous~=nil then
        pcall(function() uevr.params.vr.set_mod_value("VR_DPadShifting",S.dpad_touch_previous) end)
    end
    V234.wrist_pivot:unbind()
    V234.wrist_pivot:set_enabled(false)
    pcall(function() restore_hidden_hud_widgets() end)
    pcall(function() restore_native_reticle_enhancement() end)
    pcall(function() V234.restore_native_cooking_scale() end)
    pcall(function() set_vr_pointer_active(false, "script reset") end)
    pcall(function() V234.destroy_wrist_preview_outlines() end)
    pcall(function() V234.restore_fp_arms_animation_tick() end)
    pcall(function() V234.invalidate_auto_weapon_grip("script_reset") end)
end)

UEVR_UObjectHook.activate()
log("Loaded. V3.1.1.3 saves the final wrist-HUD checkpoint, keeps interaction prompts native, and adds a stereo-safe in-world computer pointer without changing raw hand tracking.")
log("STACK SAFETY: Heartbeat diagnostics use bounded table fields; V15's oversized concatenation expression is removed.")
log("HAND BASELINE: approved visible pair restored | LEFT=178,-107,179 | RIGHT=382,-105,-177.")
log("HAND RESCUE: restore validates BOTH numeric orientation and the live raw OpenXR tracking basis before deciding whether to rebuild.")
log("LIVE LEFT TUNING: default OFF; independent LEFT-only XYZ/rotation offsets apply only on ConfigUI edits, never mirror RIGHT and never queue a tracked-pair rebuild.")
log("HAPTICS: category-specific RIGHT-trigger feedback repeats at a capped 0.085-second cadence while held; RIGHT-bumper Use and selected-hand menu clicks have separate rising-edge pulses; RIGHT A/jump has no haptic path.")
log("RIGHT HAND VISIBILITY: 1=always show | 2=hide ranged only | 3=hide every held item; default 3 preserves V23.8.10 behavior.")
log("WATCH SAFETY: physical watch pose, face, light and native use/toggle behavior are unchanged; no wrist-facing detector exists.")
log("AIM BASELINE: exact-224607 r_gun reference retained | RIGHT=272,198,-192 | ranged XYZ=-0.2,0.4,0.1 P/Y/R=0,-180,65 | normal melee XYZ=-0.3,0.6,0.1 P/Y/R=-67,85,-180.")
log("PER-WEAPON MELEE: Hatchet/Axe and Laser Katana/TechSceptre use independent live position/direction controls; normal melee is unchanged.")
log("FRIENDLY CALIBRATION: each adjustable row explains positive/negative axis direction and has an independent known-good reset.")
log("Dedicated-server recovery active: ClientRestart + UEVR pawn + PlayerController + GameInstance local-player fallbacks.")
log("VEHICLE RECOVERY: same-world possession changes preserve raw hand tracking and delay held-item mounting until rebuilt hand/aim anchors exist.")
log("WATCH VEHICLE RECOVERY: the pre-vehicle authored watch/face baseline survives same-world possession and is restored before every remount.")
log("CAMERA SAFETY: adapter never destroys or rebuilds LEFT/RIGHT/HMD MotionController actors; jbusfield/UEVR owns all controller roots.")
log("MULTIPLAYER FIX: raw LEFT/RIGHT states bind once per generated hand, are explicitly removed on world teardown, and use repeat-join recovery only when both hands remain off-world.")
log("LOCAL VISUALS: generated hands, one weapon proxy and wrist WidgetComponents have replication disabled; no VR transform is sent to the server.")
log("Dedicated adaptive render guard active: write-on-drift for controllers/hands/weapon/HUD; live watch-face visibility is game-owned in V38.2.")
log("FOREARMS: removed completely; no overlay mesh, pose copy or bright-flash path exists.")
log("SINGLE WEAPON OWNER: FPArms held source remains gameplay-owned but has no visual/shadow pass; one controller-local proxy stays on the hidden 224607 aim reference.")
log("HELD SCALE FIX: local proxies preserve each game source component's effective world scale across parent changes; exact profile size multipliers remain unchanged.")
log("6DOF SAFETY: no FPArms pose, weapon root animation, native outline motion or authored orientation is copied to the local weapon.")
log("NATIVE MENU RETICLE: W_HUD_Crosshair remains a cached menu-pointer visual only; V38.6 gameplay reticle ownership is the jbusfield RIGHT-controller world reticule.")
log("RETICLE PERFORMANCE: gameplay world reticule is owned by V38.6 comfort layer; cached W_HUD_Crosshair discovery re-arms only if its UObject is destroyed.")
log("PROJECTILE VISUALS: Abiotic muzzle flashes, gun lasers, bullets, arrows, bolts, magazines and effect children remain active.")
log("HUD OPACITY: one control still covers wrist layers plus inventory/crafting/top-level menu HUDs; the physical watch face is unchanged.")
log("AMMO BASELINE: RIGHT arm/wrist ammo counter | XYZ=-30.3,1.1,29.9 | P/Y/R=-7,54,116 | scale=0.1 (V320)")
log("WRIST HUD DEFAULTS: log(20261005-025127) final positions/scales are the reset checkpoint for hotbar, body, temperature, ammo, notifications, recipe, quest, buffs, pinned recipes, chat and subtitles. Cooking/pot info remains native head HUD and is never wrist-mounted.")
log("INTERACTION PROMPT: permanently native; no wrist mount, hide, preview or reset setting exists.")
log("BODY WRIST: exact W_PlayerHUD_BodyDiagram remains on the LEFT wrist; all placement controls now live on Advanced - HUD Component Placement.")
log("HUD CLEANUP: every supported face-HUD component has a reversible Hide toggle; hide takes precedence over mounting.")
log("WRIST HUD PREVIEW: default OFF; local cyan bounds update only from ConfigUI/lifecycle events with no widget scan, per-frame check or live UUserWidget mutation.")
log("VR POINTER V38.4 SESSION-ONLY: inventory, crafting, storage/loot boxes, journals and status panels use a live-HMD-relative RIGHT raw OpenXR cursor; title-screen pointer work is disabled.")
log("POINTER VISUAL: menus and the in-world PC share the cached W_HUD_Crosshair/controller viewport pointer. No laser or beam exists.")
log("POINTER LOOK GUARD: menu pointer sessions ignore normal look input; PC mode additionally hard-locks ControlRotation and zeros RIGHT look axes while preserving RIGHT-controller pointer motion.")
log("PC POINTER PERFORMANCE: terminal discovery is bounded to 8 half-second retries only after an RB/X interaction edge while a native game cursor is visible; scan stops once OperatingSystemWidget is cached.")
log("VR POINTER SAFETY: dedicated identity-basis pose anchor is local-only; shared controller roots, visible hands, weapon aim and replication are untouched.")
log("PERFORMANCE: main-menu HUD scans are disabled, in-world PC discovery is bounded to the active cursor session, and each gameplay HUD pass performs at most one nested UMG enumeration.")
log("MENU PRESENTATION: full gameplay panels stay in Abiotic/UEVR's headset-view-locked viewport; no menu widget is detached or world-locked.")
log("MAIN HUD SAFETY: W_PlayerHUD_Main is never detached, cloned or wrist-mounted; inventory, crafting and container panels remain in the native menu layer.")
log("WEAPON EDITOR: exact-item overrides win; recognized type tags inherit position/rotation automatically; new automatic weapon scale=1.20x; manual exact scale always wins.")
log("Temperature=W_HUD_TemperatureBar, ammo=W_HUD_AmmoCounter and body=W_PlayerHUD_BodyDiagram are exact targets; W_Keybind is never accepted as a HUD meter.")
log("A recovery keeps the camera-good V6 button-bit path; generic cursor UI also gets an additive RIGHT-A LCLICK confirm bridge; PC mode alone zeros RIGHT look axes while controller pose remains available to the pointer.")
log("HUD/RETICLE SEPARATION: UI_FollowView=true locks full menus and remaining HUD to the headset; only W_HUD_Crosshair receives the RIGHT-controller Slate offset throughout gameplay.")
log("No FPArms world-pose copy, no held-root pose copy, no MotionController reparenting, no runtime aim-method override.")

-- Quest RIGHT A is jump. This callback retains only the established V6
-- button-bit repair and deliberately has no haptic behavior.
-- V292: the triggers as the controllers give them, kept per controller slot BEFORE anything
-- below changes them. In a menu the pointer takes the RIGHT trigger as its click and empties
-- it; the tablet's "both triggers = resize" was read after that and never saw the RIGHT
-- trigger ("Tablet still doesnt stretch with using trigger on both corners").
callbacks.on_xinput_get_state(function(_retval,user_index,state)
    if state==nil or state.Gamepad==nil then return end
    local sh=_G.AbioticFactorVR_V38
    if type(sh)~="table" then return end
    local t=sh.afvr_true_triggers
    if not t then t={};sh.afvr_true_triggers=t end
    local k=tonumber(user_index) or 0
    local e=t[k]
    if not e then e={};t[k]=e end
    e.lt=tonumber(state.Gamepad.bLeftTrigger) or 0
    e.rt=tonumber(state.Gamepad.bRightTrigger) or 0
    e.at=os.clock()
end)
callbacks.on_xinput_get_state(function(_retval, _user_index, state)
    if state == nil or state.Gamepad == nil or S.controller_profile~=1
        or not S.settings.restore_right_a then return end
    local raw_a = false
    pcall(function() raw_a = uevrUtils.isButtonPressed(state, XINPUT_GAMEPAD_A) end)
    if raw_a then S.a_raw_seen = true end
    local physical_a = right_a_action_active()
    if physical_a then S.a_action_seen = true end

    -- V38.4: arm a tiny repair burst only on the PHYSICAL A rising edge.
    -- The old path repaired on every XInput poll while A stayed held, which
    -- produced hundreds of redundant writes in a short session.
    if physical_a and not S.a_action_down then
        S.a_repair_edges = S.a_repair_edges + 1
        S.a_repair_polls = 2
    elseif not physical_a then
        S.a_repair_polls = 0
    end
    S.a_action_down = physical_a
    if raw_a then S.a_repair_polls = 0 end

    if physical_a and not raw_a and S.a_repair_polls > 0 then
        pcall(function() uevrUtils.pressButton(state, XINPUT_GAMEPAD_A) end)
        S.a_repair_polls = S.a_repair_polls - 1
        S.a_press_repairs = S.a_press_repairs + 1
        if not S.a_restore_seen then
            S.a_restore_seen = true
            log("INPUT: restored physical Quest RIGHT A on rising edge (button bit only; max 2 polls)")
        end
    end
end)

-- Death screen only: let Abiotic's native UI focus handle selection. A virtual
-- D-pad pulse comes from the right stick; the game receives its own A confirm.
V234.respawn_dpad_bits={up=XINPUT_GAMEPAD_DPAD_UP,down=XINPUT_GAMEPAD_DPAD_DOWN,
    left=XINPUT_GAMEPAD_DPAD_LEFT,right=XINPUT_GAMEPAD_DPAD_RIGHT}
-- V188: a pause/menu button for controllers without one (Valve Index): hold
-- the LEFT stick click with the stick centred. Off: shared.afvr_menu_hold=false.
pcall(function() V234.menu_hold=require("libs/abiotic_menu_hold").new() end)
callbacks.on_xinput_get_state(function(_retval,_user_index,state)
    if V234.menu_hold==nil or state==nil or state.Gamepad==nil then return end
    if _G.AbioticFactorVR_V38.afvr_in_vehicle==true then return end -- V256: in a vehicle every input is the game's
    local pad=state.Gamepad
    local shared=_G.AbioticFactorVR_V38
    local on=not (shared and shared.afvr_menu_hold==false)
    local add,drop=V234.menu_hold:update(os.clock(),pad.wButtons or 0,pad.sThumbLX,pad.sThumbLY,on)
    if drop then pad.wButtons=pad.wButtons & ~0x0040 end
    if add then
        pad.wButtons=pad.wButtons | 0x0010
        if V234.menu_hold.logged~=V234.menu_hold.starts then
            V234.menu_hold.logged=V234.menu_hold.starts
            log("MENU HOLD: left stick click held -> Start | count="..tostring(V234.menu_hold.starts))
        end
    end
end)

-- V206: walks a widget and what is inside it (panels, single-content parts and
-- nested user widgets). visit(widget,class_name,depth) returns true to stop.
function V234.v206_widget_walk(root,visit,limit)
    local count=0
    local function go(w,depth)
        if count>=(limit or 160) or not valid(w) then return false end
        count=count+1
        local class="?"
        pcall(function() class=safe_name(w:get_class()) end)
        if visit(w,class,depth)==true then return true end
        local inner=nil
        pcall(function() local tree=w.WidgetTree;if tree~=nil then inner=tree.RootWidget end end)
        if inner~=nil and go(inner,depth+1) then return true end
        local n=0
        pcall(function() n=tonumber(w:GetChildrenCount()) or 0 end)
        for i=0,math.min(n,40)-1 do
            local child=nil
            pcall(function() child=w:GetChildAt(i) end)
            if child~=nil and go(child,depth+1) then return true end
        end
        return false
    end
    go(root,0)
    return count
end
function V234.v206_respawn_focus(widget)
    local pc=api:get_player_controller(0)
    -- already moving through the list: leave the focus where the player put it
    if S.v206_respawn_focused then
        local inside=false
        pcall(function() inside=widget:HasFocusedDescendants()==true or widget:HasAnyUserFocus()==true end)
        if inside then return end
    end
    local first,buttons=nil,0
    local dump=(S.v206_respawn_dumps or 0)<1
    local lines=0
    V234.v206_widget_walk(widget,function(w,class,depth)
        local visible=false
        pcall(function() visible=w:IsVisible()==true end)
        local is_button=class=="Button" or class:find("Button",1,true)~=nil
        if is_button and visible then buttons=buttons+1;if not first then first=w end end
        if dump and lines<70 then
            lines=lines+1
            local name="?";pcall(function() name=w:get_fname():to_string() end)
            log("RESPAWN SCREEN part | "..string.rep("  ",depth)..class.." | "..name.." | visible="..tostring(visible))
        end
        return false
    end,220)
    if dump then S.v206_respawn_dumps=(S.v206_respawn_dumps or 0)+1 end
    local target=first or widget
    local ok_focus=pcall(function() target:SetUserFocus(pc) end)
    pcall(function() target:SetKeyboardFocus() end)
    if S.v206_respawn_focused==nil then
        log("RESPAWN NAV: controller focus given to the respawn list | buttons_found="..buttons.." | focus_call_ok="..tostring(ok_focus).." | RIGHT stick up/down = choose, A = respawn there; the pointer and trigger still work")
    end
    S.v206_respawn_focused=true
end

-- V211: choosing where to respawn without the game's menu focus or its cursor.
-- The respawn list (W_RespawnOptions) has four places, each a button with its
-- own "clicked" function on the list. The ones the game has enabled and is
-- showing are our choices: RIGHT stick up / down moves a yellow highlight, A
-- runs that button's own clicked function - the same thing a mouse click does.
V234.v211_places={
    {button="Button_BedRespawn",label="your bed",click="BndEvt__W_RespawnOptions_RespawnAtBed_K2Node_ComponentBoundEvent_0_OnButtonClickedEvent__DelegateSignature"},
    {button="Button_SectorEntrance",label="sector entrance / punch card",click="BndEvt__W_RespawnOptions_Button_SectorEntrance_K2Node_ComponentBoundEvent_3_OnButtonClickedEvent__DelegateSignature"},
    {button="Button_VignetteRespawn",label="portal entrance",click="BndEvt__W_RespawnOptions_RespawnAtVignette_K2Node_ComponentBoundEvent_2_OnButtonClickedEvent__DelegateSignature"},
    {button="Button_OriginRespawn",label="office (game start)",click="BndEvt__W_RespawnOptions_RespawnAtOrigin_K2Node_ComponentBoundEvent_1_OnButtonClickedEvent__DelegateSignature"},
}
function V234.v211_respawn_pick(widget)
    local st=S.v211
    if not st then st={index=1,list={},next=0,logged=false,clicks=0};S.v211=st end
    local now=os.clock()
    if now>=st.next then
        st.next=now+0.4
        local list={}
        for _,place in ipairs(V234.v211_places) do
            local b=nil
            pcall(function() b=widget[place.button] end)
            if valid(b) then
                local on,shown=false,false
                pcall(function() on=b:GetIsEnabled()==true end)
                pcall(function() shown=b:IsVisible()==true end)
                if on and shown then list[#list+1]={b=b,place=place} end
            end
        end
        st.list=list
        if st.index>#list then st.index=math.max(1,#list) end
        if not st.logged then
            st.logged=true
            local names={}
            for _,e in ipairs(list) do names[#names+1]=e.place.label end
            log("RESPAWN PICK: places you can choose="..(#names>0 and table.concat(names,", ") or "none found").." | RIGHT stick up/down moves the choice (the larger row), A respawns there")
        end
    end
    if #st.list==0 then return end
    if st.move then
        st.index=((st.index-1+st.move)%#st.list)+1
        st.move=nil;st.painted=nil
        pcall(function() uevrUtils.triggerHapticVibration(Handed.Right,0,0.02,220,0.3) end)
    end
    if st.painted~=st.index then
        st.painted=st.index
        -- V288: the game's own colours are left alone (V211 painted the chosen row yellow and
        -- the others white: "the colors arent true to the game"). The chosen row is drawn a
        -- little larger and moved to the right instead; nothing is recoloured.
        for i,e in ipairs(st.list) do
            local chosen=i==st.index
            pcall(function() e.b:SetRenderScale(uevrUtils.vector_2(chosen and 1.06 or 1.0,chosen and 1.06 or 1.0)) end)
            pcall(function() e.b:SetRenderTranslation(uevrUtils.vector_2(chosen and 18.0 or 0.0,0.0)) end)
        end
    end
    if st.press then
        st.press=false
        if now-(st.clicked_at or -10)<1.5 then return end   -- one request, not a burst
        local e=st.list[st.index]
        st.clicked_at=now;st.clicks=st.clicks+1
        local ok,why=pcall(function() local f=widget[e.place.click];f(widget) end)
        log("RESPAWN PICK: chose "..e.place.label.." | the game's own click function ran="..tostring(ok)..(ok and "" or (" | "..tostring(why))))
        pcall(function() uevrUtils.triggerHapticVibration(Handed.Right,0,0.06,150,0.7) end)
    end
end

callbacks.on_xinput_get_state(function(_retval,_user_index,state)
    if not (S.respawn_window_active or S.respawn_dead) or state==nil or state.Gamepad==nil then return end
    -- V288: only the controller slot in use is read. A Steam Frame makes the game read a second
    -- slot (Steam's own gamepad, everything at rest); read in turn with the VR slot it reset the
    -- stick reader every time, so the choice ran through the list on its own.
    do
        local slot=tonumber(_user_index) or 0
        local g=state.Gamepad
        local busy=(tonumber(g.wButtons) or 0)~=0 or math.abs(tonumber(g.sThumbRX) or 0)>8000 or math.abs(tonumber(g.sThumbRY) or 0)>8000
        if busy or S.v288_nav_slot==nil then S.v288_nav_slot=slot end
        if slot~=S.v288_nav_slot then return end
    end
    local direction=V234.respawn_nav:read(state.Gamepad.sThumbRX,
        state.Gamepad.sThumbRY,os.clock())
    -- V211: with our chooser up, the stick and A go to it and not to the game
    local picker=S.v211
    if picker and #picker.list>0 then
        if (direction=="up" or direction=="down") and picker.last_dir~=direction then picker.move=(direction=="down") and 1 or -1 end
        picker.last_dir=direction
        local a_down=false
        pcall(function() a_down=uevrUtils.isButtonPressed(state,XINPUT_GAMEPAD_A)==true end)
        if not a_down and S.controller_profile==1 then pcall(function() a_down=select(1,right_a_action_active())==true end) end
        if a_down and not picker.a_was then picker.press=true end
        picker.a_was=a_down
        state.Gamepad.sThumbRX=0;state.Gamepad.sThumbRY=0
        pcall(function() state.Gamepad.wButtons=state.Gamepad.wButtons&(~XINPUT_GAMEPAD_A) end)
        return
    end
    if direction then S.v206_refocus=true end
    state.Gamepad.sThumbRX=0;state.Gamepad.sThumbRY=0
    if direction then
        pcall(function() uevrUtils.pressButton(state,V234.respawn_dpad_bits[direction]) end)
    end
    local physical_a=false
    if S.controller_profile==1 then
        pcall(function() physical_a=select(1,right_a_action_active())==true end)
    end
    if physical_a then
        pcall(function() uevrUtils.pressButton(state,XINPUT_GAMEPAD_A) end)
    end
end)

-- V38.20.1 remap-safe world-interaction observer. Some Abiotic players use
-- RIGHT bumper while others use X for PCs/chests. We do not rebind either one.
-- A rising RB OR X edge only arms a short PC-discovery window; activation still
-- requires Abiotic's cursor plus an actual OperatingSystem widget, and native
-- storage/inventory panels are rejected first.
callbacks.on_xinput_get_state(function(_retval, _user_index, state)
    if state == nil or state.Gamepad == nil then return end
    local rb_down,x_down=false,false
    pcall(function() rb_down=uevrUtils.isButtonPressed(state,XINPUT_GAMEPAD_RIGHT_SHOULDER)==true end)
    pcall(function() x_down=uevrUtils.isButtonPressed(state,XINPUT_GAMEPAD_X)==true end)
    local use_down=rb_down or x_down
    if not S.vr_pointer_active and use_down and not S.pc_use_any_down then
        S.pc_use_arm_until=os.clock()+4.0
        S.pc_use_arms=(tonumber(S.pc_use_arms) or 0)+1
        S.pc_use_last_input=x_down and "X" or "RB"
        S.vr_pointer_world_activation_scans=0
        S.vr_pointer_world_next_scan=0.0
        -- V312: no buzz of the mod's own for pressing Use (right bumper / X): "clicking the
        -- right bumper still triggers a vibration for no reason". What you feel on a use is
        -- what the game itself plays.
    end
    S.pc_use_any_down=use_down
    S.haptic_use_down=use_down
end)

-- Input-only feedback begins immediately on the RIGHT-trigger rising edge.
-- The engine-tick cadence below continues short pulses while it stays held.
-- Neither path claims a confirmed gameplay hit or writes any transform.
callbacks.on_xinput_get_state(function(_retval, _user_index, state)
    if state == nil or state.Gamepad == nil then return end
    -- An intentional turn may rotate the player-facing world basis. Ordinary
    -- controller movement and head yaw cannot change hand placement.
    if not S.controller_owned_hands and not S.vr_pointer_active
        and not S.pc_overlay_active and not S.respawn_window_active then
        local rx=tonumber(state.Gamepad.sThumbRX) or 0
        if math.abs(rx)>=16000 then S.hand_turn_active_until=os.clock()+0.30 end
    end
    -- V205: when a trigger was last touched (the fire origin is refreshed after the tick only then)
    if (tonumber(state.Gamepad.bRightTrigger) or 0)>8 or (tonumber(state.Gamepad.bLeftTrigger) or 0)>8 then S.v205_trigger_at=os.clock() end
    local trigger_down = (tonumber(state.Gamepad.bRightTrigger) or 0) >= 128
    if not S.vr_pointer_active and not S.respawn_window_active
        and trigger_down and not S.haptic_right_trigger_down
        and valid(S.held_component) then
        V234.pulse_current_held_action(false)
        S.haptic_trigger_hold_elapsed = 0.0
        -- V38.20: trigger input never writes the hand skeleton/root. The grip
        -- stays exactly where the user calibrated it while the weapon's own
        -- firing animation/FX relay remains independently event-driven.
    end
    S.haptic_right_trigger_down = trigger_down
end)

-- Menu-only pointer click injection. The bundled keypress_helper receives
-- these KeyDown/KeyUp custom events and produces a native left mouse button,
-- so Abiotic's own UMG hit testing handles every inventory/crafting/container
-- slot without game-specific button hooks.
callbacks.on_xinput_get_state(function(_retval, _user_index, state)
    if state == nil or state.Gamepad == nil then return end
    local native_right_a=false
    pcall(function() native_right_a=uevrUtils.isButtonPressed(state,XINPUT_GAMEPAD_A)==true end)
    local physical_right_a=false
    if S.controller_profile==1 then
        pcall(function() physical_right_a=(select(1,right_a_action_active())==true) end)
    end
    local right_a_confirm=native_right_a or physical_right_a
    local generic_a_confirm=V234.is_generic_respawn_cursor()
    -- V38.29.21: native B owns the inventory toggle. The previous delayed
    -- Escape fallback saw the cursor after B opened inventory and immediately
    -- closed it; leave this input entirely with the game.
    -- V38.29.16: while a PC is active, the shared pointer moves independently
    -- but RIGHT stick look is consumed at the XInput layer. This is deliberately
    -- PC-only; the stick is untouched immediately after the computer closes.
    if S.pc_overlay_active==true or S.vr_pointer_mode=="pc_viewport" then
        local rx=tonumber(state.Gamepad.sThumbRX) or 0
        local ry=tonumber(state.Gamepad.sThumbRY) or 0
        if rx~=0 or ry~=0 then S.pc_look_axis_blocks=(tonumber(S.pc_look_axis_blocks) or 0)+1 end
        -- V94: the stick the game no longer gets is kept for scrolling and
        -- resizing at the PC (libs/abiotic_pc_controls, read by the runtime).
        -- V96: this callback runs once for every controller the game asks
        -- about. A later controller that answers with a centred stick would
        -- wipe the reading out before it is used (the likely reason the stick
        -- did nothing at a PC in V94 / V95). libs/abiotic_stick_hold keeps the
        -- strongest reading until the runtime has taken it, and counts polls
        -- per controller so the log shows what really arrives.
        if V234.pc_stick then V234.pc_stick:put(rx,ry,os.clock(),_user_index) end
        S.v94_pc_stick_x=rx;S.v94_pc_stick_y=ry;S.v94_pc_stick_at=os.clock()
        state.Gamepad.sThumbRX=0;state.Gamepad.sThumbRY=0
        local pc=api:get_player_controller(0);V234.guard_pointer_look(pc)
    end
    S.pc_thumb_x=0;S.pc_thumb_y=0
    if S.a_menu_confirm_down and (not generic_a_confirm or not right_a_confirm) then
        S.a_menu_confirm_down=false
    end
    if not S.vr_pointer_active or S.settings.vr_pointer_enabled ~= true then
        V234.menu_trigger:reset();S.pointer_trigger_hand=nil
        if S.vr_pointer_native_mouse_down then pcall(function() V234.viewport_mouse_button(false) end) end
        if S.vr_pointer_was_select_down then
            pcall(function() vrMouse.pointerRelease() end)
            pcall(function() keyboard.setInput("KeyUp", "LCLICK") end)
            S.vr_pointer_was_select_down = false
            S.vr_pointer_native_mouse_down = false
        end
        return
    end

    -- V187/V188: while the game waits for a new key, the pointer clicks nothing.
    -- Once the trigger has been let go it goes to the game again, so any
    -- controller button can be the new key. No answer in 12 s: Escape.
    if V234.bind_guard then
        local blocking,to_game=false,false
        local lh=S.settings.vr_pointer_hand == 1
        local tv=lh and state.Gamepad.bLeftTrigger or state.Gamepad.bRightTrigger
        pcall(function() blocking,to_game=V234.bind_guard:update(os.clock(),true,S.vr_pointer_native_mouse_down==true,(tv or 0)>30) end)
        if blocking then
            if not to_game then
                if lh then state.Gamepad.bLeftTrigger=0 else state.Gamepad.bRightTrigger=0 end
            end
            return
        end
    end
    local left_hand = S.settings.vr_pointer_hand == 1
    local pointer_hand=left_hand and Handed.Left or Handed.Right
    if S.pointer_trigger_hand~=pointer_hand then
        V234.menu_trigger:reset();S.pointer_trigger_hand=pointer_hand
    end
    local trigger_value = left_hand and state.Gamepad.bLeftTrigger or state.Gamepad.bRightTrigger
    -- V266: while the LEFT trigger carries the tablet the RIGHT trigger stretches it: no click
    -- V292: also while the LEFT trigger is down on the tablet (the RIGHT one is then the other corner, not a click)
    if not left_hand and (_G.AbioticFactorVR_V38.afvr_tablet_stretch==true or _G.AbioticFactorVR_V38.afvr_tablet_left_down==true) then trigger_value=0 end
    -- V94: steady click needs the trigger travel before it becomes a click.
    if vrMouse.setTrigger~=nil then pcall(vrMouse.setTrigger,(tonumber(trigger_value) or 0)/255) end
    local trigger_down=V234.menu_trigger:read(trigger_value,S.pointer_input_frame)
    local face_button = left_hand and XINPUT_GAMEPAD_X or XINPUT_GAMEPAD_A
    local face_down = false
    pcall(function() face_down = uevrUtils.isButtonPressed(state, face_button) == true end)

    local select_mode = tonumber(S.settings.vr_pointer_select) or 1
    local select_down = trigger_down
    if select_mode == 2 then select_down = face_down end
    if select_mode == 3 then select_down = trigger_down or face_down end

    -- Default select mode is trigger-only. Generic cursor screens additionally
    -- accept RIGHT A as a mouse select. Native A remains untouched.
    local a_already_drives_select=(select_mode==2 or select_mode==3) and face_down
    local generic_mouse_select=V234.is_generic_respawn_cursor()
    local a_mouse_select=generic_mouse_select and right_a_confirm and not a_already_drives_select
    if a_mouse_select and not S.a_menu_confirm_down then
        S.a_menu_confirm_down=true
        S.a_menu_confirm_clicks=(tonumber(S.a_menu_confirm_clicks) or 0)+1
        V234.pulse_haptic(Handed.Right,0.018,1000.0,0.35,"menu")
        if S.a_menu_confirm_clicks==1 then
            log("INPUT: RIGHT A respawn/generic viewport confirm | physical_A_or_native_A=true | native_A_preserved=true | helper_LCLICK_press_release=true | cursor_refreshed_before_press=true")
        end
    end

    if generic_mouse_select then
        -- V38.29.19: the old KeyPress helper reported hundreds of successful
        -- pulses without choosing a respawn location. Use the same proven
        -- down/up lifecycle as ordinary viewport menus; release occurs on the
        -- physical trigger/A release, so UMG receives a complete click.
        local wants_mouse=select_down or a_mouse_select
        if wants_mouse and not S.vr_pointer_native_mouse_down then
            pcall(function() vrMouse.updateMousePosition() end)
            local clicked=V234.viewport_mouse_button(true)
            S.vr_pointer_native_mouse_down=clicked==true
            if clicked then
                S.vr_pointer_clicks=S.vr_pointer_clicks+1
                V234.pulse_haptic(left_hand and Handed.Left or Handed.Right,0.018,1000.0,0.35,"menu")
            end
        elseif not wants_mouse and S.vr_pointer_native_mouse_down then
            pcall(function() V234.viewport_mouse_button(false) end)
            S.vr_pointer_native_mouse_down=false
        end
    elseif select_down and not S.vr_pointer_was_select_down then
        local clicked = true
        if S.vr_pointer_mode == "world_widget" then
            clicked = false
            pcall(function() clicked = vrMouse.pointerPress() == true end)
        else
            -- Inventory/crafting/PC retain press/release semantics for drag.
            pcall(function() vrMouse.updateMousePosition() end)
            clicked=V234.viewport_mouse_button(true)
            S.vr_pointer_native_mouse_down=clicked==true
        end
        if clicked then
            S.vr_pointer_clicks = S.vr_pointer_clicks + 1
            V234.pulse_haptic(left_hand and Handed.Left or Handed.Right, 0.018, 1000.0, 0.35, "menu")
        end
    elseif not select_down and S.vr_pointer_was_select_down then
        if S.vr_pointer_mode == "world_widget" then
            pcall(function() vrMouse.pointerRelease() end)
        else
            if S.vr_pointer_native_mouse_down then
                pcall(function() V234.viewport_mouse_button(false) end)
            else
                pcall(function() keyboard.setInput("KeyUp", "LCLICK") end)
            end
            S.vr_pointer_native_mouse_down=false
        end
    end
    S.vr_pointer_was_select_down = select_down

    -- Suppress only the configured select input and only while a menu pointer
    -- is active. Gameplay weapon triggers and the normal A/X path are never
    -- touched after the panel closes.
    if select_mode == 1 or select_mode == 3 then
        if left_hand then state.Gamepad.bLeftTrigger = 0 else state.Gamepad.bRightTrigger = 0 end
    end
    -- V38.29.5: NEVER consume native A/X while a menu pointer is active.
    -- The prior callback ran after the RIGHT-A repair callback, so select modes
    -- using A could clear XINPUT_GAMEPAD_A again on respawn/menu screens. The
    -- synthetic LCLICK remains additive; Abiotic still receives its native A/X.
end)

-- V260: the twice-a-second HUD upkeep ran its five jobs in one frame (2.3 ms on
-- average, up to 7 ms in the 2026-11-22 log). When there is no widget list to go
-- through (the routine case) they now run over four frames, one stage a frame.
-- A pass that carries a widget list (something is being looked for) runs whole, as before.
-- Off: _G.AbioticFactorVR_V38.afvr_hud_split=false
V234.v260_hud_stages={
    function(none) V234.update_native_cooking_scale(none);update_wrist_hotbar(none) end,
    function(none) update_secondary_wrist_layers(none) end,
    function(none) apply_hidden_hud_groups(none);apply_menu_hud_opacity() end,
    function(none) apply_native_reticle_enhancement(none) end,
}
function V234.v260_hud_step()
    local stage=V234.v260_hud_stages[S.v260_hud_stage or 0]
    if stage==nil then S.v260_hud_stage=nil;return end
    S.v260_hud_stage=S.v260_hud_stage+1
    if V234.v260_hud_stages[S.v260_hud_stage]==nil then S.v260_hud_stage=nil end
    V234.hud_pass_begin()
    local ok,err=pcall(stage,{})
    V234.hud_pass_end()
    if not ok and (V234.v260_hud_errors or 0)<3 then
        V234.v260_hud_errors=(V234.v260_hud_errors or 0)+1
        log("HUD upkeep stage failed: "..tostring(err))
    end
end
-- ---- V299 / V300: solid world ------------------------------------------------
-- "I want the weapons and items, to interact with the world. With the walls with
-- furniture with everything." The VR hands, and the end of what the right hand holds,
-- stop at solid things (libs/abiotic_solid.lua has the how and the limits). Only our own
-- hand models are moved (their place under the controller point); the controller points
-- themselves, aim and every gesture keep reading the real controllers.
-- Off: Start Here > "Solid world", or shared.afvr_solid=false.
V234.solid={hands={},block={},finger={},seen={},seen_n=0,named={},logs=0,sweeps=0,hits=0,frame=0,time=0,
    color={R=0,G=0,B=0,A=0},ignore={},res={},tip_out={},head_out={},pushed={},pushes=0,buzz={},
    mine={},pass={},tmp={},past=0,trace_n=0}
pcall(function()
    V234.solid.lib=require("libs/abiotic_solid")
    V234.solid.arms=require("libs/abiotic_body_arms")
    V234.solid.shapes=require("libs/abiotic_weapon_shapes") -- V328
end)
-- V329: read by the developer tools only (shape view, "mark this moment"); nothing here uses it
_G.AbioticFactorVR_V38.afvr_dev_solid=V234.solid
-- Who was touched.
-- V299-V302 could not tell: the engine keeps the touched part in a "weak pointer", a kind
-- of field UEVR's Lua does not read (it gives nil; checked in UEVR's source, V303). A weak
-- pointer is two numbers - a place in the engine's list of objects and a serial number -
-- so the place is read straight from the result and looked up in that list.
function V234.solid_read_comp(hit)
    local k=V234.solid
    k.last_comp=nil
    if k.comp_off==nil then
        k.comp_off=false
        local prop=hit:get_struct():find_property("Component")
        if prop then k.comp_off=prop:get_offset() end
        k.objects=uevr.api:get_uobject_array()
        log("SOLID: the touched part is read at byte "..tostring(k.comp_off).." of the engine's touch result")
    end
    if not k.comp_off or not k.objects then return end
    local index,serial=hit:read_dword(k.comp_off),hit:read_dword(k.comp_off+4)
    if not index or not serial or serial==0 or index>=0x7FFFFFFF then return end
    -- V304: the list's own entry (with its serial number) cannot be opened from Lua - V303
    -- stopped right here on its first touch. The result is from this very frame, so the
    -- object at that place is the one that was touched; it only has to be a solid part.
    if index>=k.objects:get_object_count() then k.stale=(k.stale or 0)+1;return end
    local comp=k.objects:get_object(index)
    if comp==nil or not valid(comp) then k.stale=(k.stale or 0)+1;return end
    if k.part_class==nil then k.part_class=uevrUtils.get_class("Class /Script/Engine.PrimitiveComponent") or false end
    if k.part_class and not comp:is_a(k.part_class) then k.stale=(k.stale or 0)+1;return end
    k.last_comp=comp
end
-- V305: the same reading for the other scripts (touch-to-use could never tell what a finger
-- touched, for the same reason). Gives the touched part, or nil.
_G.AbioticFactorVR_V38.afvr_hit_component=function(hit)
    if hit==nil or not pcall(V234.solid_read_comp,hit) then return nil end
    return V234.solid.last_comp
end
function V234.solid_read_owner(hit)
    local k=V234.solid
    k.last_actor=nil
    V234.solid_read_comp(hit)
    local c=k.last_comp
    if c~=nil then k.last_actor=c:GetOwner() end
end
function V234.solid_who(hit)
    local k=V234.solid
    k.last_actor=nil
    local ok,err=pcall(V234.solid_read_owner,hit)
    local a=k.last_actor
    if ok and a~=nil and valid(a) then
        if not k.who_way then k.who_way=1;log("SOLID: touched things are recognised") end
        return a
    end
    if not k.who_way then
        k.who_misses=(k.who_misses or 0)+1
        if k.who_misses==1 then log("SOLID: a touched thing was not recognised | "..tostring(ok and "nothing to read" or err)) end
        if k.who_misses==40 and not k.dead then
            -- without this the player's own things and creatures would stop a hand like a wall
            k.dead=true
            log("SOLID: switched off for this session - touched things could not be recognised 40 times, so walls cannot be told from the player's own things | last reason: "..tostring(ok and "nothing to read" or err))
        end
    end
    return nil
end
-- May this actor stop a hand? true = yes; false = people, creatures and anything the
-- player carries; 2 = a loose object (it is pushed instead, V300).
function V234.solid_blocks(actor,hit)
    local k=V234.solid
    local key=safe_address(actor)
    local known=k.seen[key]
    if known~=nil then return known end
    local blocks,name=true,"?"
    pcall(function()
        name=actor:get_class():get_fname():to_string()
        local me=safe_address(k.pawn)
        if key==me then blocks=false;return end
        if k.own and k.own[key] then blocks=false;k.own_hits=(k.own_hits or 0)+1;return end
        if k.pawn_class and actor:is_a(k.pawn_class) then blocks=false;return end
        local owner=actor:GetOwner()
        if valid(owner) and safe_address(owner)==me then blocks=false;k.mine[key]=true;return end
        local parent=actor:GetAttachParentActor()
        if valid(parent) and (safe_address(parent)==me or (k.pawn_class and parent:is_a(k.pawn_class))) then
            blocks=false
            if safe_address(parent)==me then k.mine[key]=true end
            return
        end
        -- made for the player (the game's own copy of the held weapon, tools in use)
        local maker=actor:GetInstigator()
        if valid(maker) and safe_address(maker)==me then blocks=false;k.mine[key]=true;return end
        -- loose things (they fall and roll by themselves) are pushed, where this game is the host
        if k.authority==true and _G.AbioticFactorVR_V38.afvr_solid_push~=false then
            local comp=k.last_comp -- read a moment ago, by solid_who
            k.none=k.none or uevrUtils.fname_from_string("None")
            if valid(comp) and comp:IsSimulatingPhysics(k.none)==true then blocks=2 end
        end
    end)
    if k.seen_n>=400 then k.seen={};k.seen_n=0;k.mine={} end
    k.seen[key]=blocks;k.seen_n=k.seen_n+1
    if not k.named[name] and k.logs<20 then
        k.named[name]=true;k.logs=k.logs+1
        log("SOLID: "..(blocks==true and "a hand or item was stopped by" or (blocks==2 and "a loose object, pushed"
            or "passes through (a person, creature or something carried)")).." | "..name)
    end
    return blocks
end
-- A loose object met by a hand or weapon is given the hand's speed (never more than 2.5 m/s).
function V234.solid_push(actor,hit)
    local k=V234.solid
    local key=safe_address(actor)
    if k.time<(k.pushed[key] or 0) then return end
    k.pushed[key]=k.time+0.08
    local vx,vy,vz=k.vx or 0,k.vy or 0,k.vz or 0
    local speed=math.sqrt(vx*vx+vy*vy+vz*vz)
    if speed<8 then return end
    local scale=math.min(speed,250)/speed*0.8
    if k.last_comp==nil or not valid(k.last_comp) then return end -- read a moment ago, by solid_who
    k.last_comp:AddImpulse(uevrUtils.vector(vx*scale,vy*scale,vz*scale),k.none,true)
    k.pushes=k.pushes+1
    k.push_side=k.side
end
-- The actors our own hand models, controller points and held-item copies live on. They are
-- not the player's character, so the engine's "ignore self" does not cover them.
function V234.solid_own()
    local k=V234.solid
    local own,list={},{}
    local function add(component)
        if not valid(component) then return end
        local owner=nil
        pcall(function() owner=component:GetOwner() end)
        if valid(owner) then
            local key=safe_address(owner)
            if key and not own[key] and key~=safe_address(k.pawn) then own[key]=true;list[#list+1]=owner end
        end
    end
    for hand=Handed.Left,Handed.Right do
        add(S.raw_tracking_components[hand]);add(S.raw_grip_references[hand])
    end
    add(S.held_visual);add(S.aim_reference_anchor)
    k.own=own
    -- V309: things of the player's that a sweep met and passed (see solid_past)
    local keep={}
    for i=1,#k.pass do
        local a=k.pass[i]
        if valid(a) and #keep<12 then
            keep[#keep+1]=a
            if not own[safe_address(a)] then list[#list+1]=a end
        end
    end
    k.pass=keep
    if not k.ignore_failed then k.ignore=list end
end
-- V309: a sweep's first touch was something that never blocks. The engine only reports the
-- FIRST thing a sweep meets, so until now the wall behind it was not seen at all: every
-- sweep that began inside or behind such a thing came back "clear". One of them is attached
-- to the player all the time (Abiotic_PlayerFreezeJail_C, in every log), so with the hand
-- close to the body a weapon went into a wall unnoticed - and was then found inside it.
-- Now the sweep is done again without that thing. The player's own things are left out
-- from then on; a person, creature or loose object only for this one sweep.
-- Gives the list of actors to leave out next.
function V234.solid_past(ignore,actor)
    local k=V234.solid
    k.past=k.past+1
    local key=safe_address(actor)
    if k.mine[key] and not k.ignore_failed and ignore==k.ignore then
        local list=k.ignore
        for i=1,#list do if safe_address(list[i])==key then return list end end
        list[#list+1]=actor
        if #k.pass<12 then k.pass[#k.pass+1]=actor end
        return list
    end
    local t=k.tmp
    if ignore~=t then
        for i=#t,1,-1 do t[i]=nil end
        for i=1,#ignore do t[i]=ignore[i] end
    end
    t[#t+1]=actor
    return t
end
function V234.solid_sweep_raw(ax,ay,az,bx,by,bz,radius)
    local k=V234.solid
    local ignore=k.ignore
    for attempt=1,4 do
        local res,past=V234.solid_sweep_once(ax,ay,az,bx,by,bz,radius,ignore)
        if not past then return res end
        if attempt==4 then return nil end
        ignore=V234.solid_past(ignore,past)
    end
    return nil
end
-- One sweep. Gives the touch (or nil), and - when the first thing met never blocks - that
-- thing, so the sweep can be done again without it.
function V234.solid_sweep_once(ax,ay,az,bx,by,bz,radius,ignore)
    local k=V234.solid
    k.sweeps=k.sweeps+1
    -- V303: back to the engine's own result object. UEVR copies the result into it (a plain
    -- table, V302, only gets a "result" entry, so its touch point read as nothing and the
    -- solid world switched itself off after 30 sweeps).
    local hit=k.hit
    -- V327 ("use the exact ... world models, walls, shelves, furniture, everything"): the sweep
    -- asks for the triangles that are drawn (the engine's "complex" shapes), not the simplified
    -- shapes the game uses for walking into things. Read in the game's model files: furniture
    -- has both - a filing cabinet is one box, a whiteboard on legs one solid block, an office
    -- chair 26 lumps - and every model looked at has its triangles switched on for this.
    -- shared.afvr_solid_exact=false goes back to the simplified shapes.
    if k.ksys:SphereTraceSingle(k.pawn,uevrUtils.vector(ax,ay,az),uevrUtils.vector(bx,by,bz),radius,0,k.exact~=false,
        ignore,0,hit,true,k.color,k.color,0.0)~=true then return nil end
    local p,n=hit.Location,hit.Normal
    if p==nil then error("the engine gave back no touch point") end
    local x,y,z=tonumber(p.X),tonumber(p.Y),tonumber(p.Z)
    -- a touch point must lie on the way that was swept; anything else is not believed
    local reach=math.sqrt((bx-ax)^2+(by-ay)^2+(bz-az)^2)+1
    if not x or not y or not z or math.sqrt((x-ax)^2+(y-ay)^2+(z-az)^2)>reach then
        k.bad=(k.bad or 0)+1
        if k.bad<=3 then log(string.format("SOLID: a touch point off the swept path was ignored | %.0f cm from the start of a %.0f cm sweep",math.sqrt(((x or 0)-ax)^2+((y or 0)-ay)^2+((z or 0)-az)^2),reach-1)) end
        if k.bad>=30 and not k.dead then k.dead=true;log("SOLID: switched off for this session - the engine's touch points cannot be trusted") end
        return nil
    end
    local actor=V234.solid_who(hit)
    if actor~=nil then
        local verdict=V234.solid_blocks(actor,hit)
        if verdict==false then return nil,actor end
        if verdict==2 then pcall(V234.solid_push,actor,hit);return nil,actor end
    elseif not k.who_way then
        -- until touched things can be told apart nothing is stopped (see solid_who)
        return nil
    end
    local res=k.res
    res.x,res.y,res.z=x,y,z
    local nx,ny,nz=tonumber(n and n.X) or 0,tonumber(n and n.Y) or 0,tonumber(n and n.Z) or 0
    if nx*nx+ny*ny+nz*nz<0.25 then
        -- no usable surface direction: straight back along the sweep
        local l=math.max(reach-1,1e-6)
        nx,ny,nz=(ax-bx)/l,(ay-by)/l,(az-bz)/l
    end
    res.nx,res.ny,res.nz=nx,ny,nz
    res.start=hit.bStartPenetrating==true
    res.depth=res.start and tonumber(hit.PenetrationDepth) or nil
    k.hits=k.hits+1
    return res
end
function V234.solid_sweep(ax,ay,az,bx,by,bz,radius)
    local ok,res=pcall(V234.solid_sweep_raw,ax,ay,az,bx,by,bz,radius)
    if ok then return res end
    local k=V234.solid
    k.faults=(k.faults or 0)+1
    if k.faults<=3 then log("SOLID: a sweep failed | "..tostring(res)) end
    if k.faults>=30 and not k.dead then k.dead=true;log("SOLID: switched off for this session after repeated sweep failures") end
    return nil
end
-- The last bone of this hand's middle (or index) finger, found once per hand model.
function V234.solid_finger(hand,comp)
    local k=V234.solid
    local key=safe_address(comp)
    local f=k.finger[hand]
    if f and f.key==key then return f.bone end
    f={key=key};k.finger[hand]=f
    pcall(function()
        local middle,index=nil,nil
        for i=0,comp:GetNumBones()-1 do
            local name=comp:GetBoneName(i):to_string()
            local l=name:lower()
            local left=(l:find("left",1,true) or l:match("_l$") or l:match("^l_") or l:match("_l_"))~=nil
            if left==(hand==Handed.Left) then
                if l:find("middle",1,true) then middle=name elseif l:find("index",1,true) then index=name end
            end
        end
        local best=middle or index
        if best then f.bone=uevrUtils.fname_from_string(best) end
        log("SOLID: "..(hand==Handed.Left and "LEFT" or "RIGHT").." hand measured to | "..tostring(best or "the wrist only (no finger bone found)"))
    end)
    return f.bone
end
-- V327: the hand's own places, found once per hand model: the first bone of the middle
-- finger (knuckle; the palm lies between it and the wrist) and, for thumb, index, middle and
-- little finger, the last two bones (the tip lies a little beyond the last one).
function V234.solid_points(hand,comp)
    local k=V234.solid
    local key=safe_address(comp)
    local f=k.points and k.points[hand]
    if f and f.key==key then return f end
    f={key=key,tips={}}
    k.points=k.points or {}
    k.points[hand]=f
    pcall(function()
        local chains={}
        for i=0,comp:GetNumBones()-1 do
            local name=comp:GetBoneName(i):to_string()
            local l=name:lower()
            local left=(l:find("left",1,true) or l:match("_l$") or l:match("^l_") or l:match("_l_"))~=nil
            if left==(hand==Handed.Left) and l:match("%d$") then
                local finger=(l:find("thumb",1,true) and "thumb") or (l:find("index",1,true) and "index") or (l:find("middle",1,true) and "middle")
                    or ((l:find("pinky",1,true) or l:find("little",1,true)) and "pinky") or nil
                if finger then
                    local c=chains[finger]
                    if not c then c={};chains[finger]=c end
                    c[#c+1]=name
                end
            end
        end
        local told={}
        for _,finger in ipairs({"index","middle","pinky","thumb"}) do
            local c=chains[finger]
            if c and #c>=2 then
                table.sort(c)
                f.tips[#f.tips+1]={a=uevrUtils.fname_from_string(c[#c-1]),b=uevrUtils.fname_from_string(c[#c])}
                told[#told+1]=c[#c]
                if finger=="middle" then f.knuckle=uevrUtils.fname_from_string(c[1]);f.knuckle_name=c[1] end
            end
        end
        log("SOLID: "..(hand==Handed.Left and "LEFT" or "RIGHT").." hand's own places | knuckle="..tostring(f.knuckle_name).." | fingertips beyond: "..(#told>0 and table.concat(told,", ") or "none found"))
    end)
    return f
end
-- Where the held weapon ends, kept in the RIGHT hand's own space (measured again now and
-- then). sq = the hand's rotation, sx.. = the wrist as it is shown.
function V234.solid_measure_tip(item,sq,sx,sy,sz)
    local k=V234.solid
    local px,py,pz,how=nil,nil,nil,"its size"
    local head_list,head_near=nil,nil
    if S.held_category=="ranged" then
        -- the same muzzle the aim uses
        ensure_muzzle_socket(item)
        local m=component_socket_location(item,S.aim_laser_muzzle_socket)
        if m~=nil then px,py,pz,how=m.X-sx,m.Y-sy,m.Z-sz,"its muzzle" end
    end
    if not px then
        -- The far end of the item's longest side, from the model's own size (a component's
        -- live bounds cannot be read from Lua).
        local asset=V234.watch_mesh_asset(item)
        if not valid(asset) then return end
        local bounds=asset:GetBounds()
        local o,e=bounds.Origin,bounds.BoxExtent
        local scale=item:K2_GetComponentScale()
        local ox,oy,oz=o.X*scale.X,o.Y*scale.Y,o.Z*scale.Z
        local ex,ey,ez=math.abs(e.X*scale.X),math.abs(e.Y*scale.Y),math.abs(e.Z*scale.Z)
        local lx,ly,lz=ex,0,0
        if ey>=ex and ey>=ez then lx,ly,lz=0,ey,0 elseif ez>=ex and ez>=ey then lx,ly,lz=0,0,ez end
        local ir=item:K2_GetComponentRotation()
        local iq=k.arms.quat_from_rotator(ir.Pitch,ir.Yaw,ir.Roll)
        local il=item:K2_GetComponentLocation()
        local cx,cy,cz=k.arms.rotate(iq,ox,oy,oz)
        cx,cy,cz=il.X+cx-sx,il.Y+cy-sy,il.Z+cz-sz -- wrist -> the item's middle
        local hx,hy,hz=k.arms.rotate(iq,lx*0.95,ly*0.95,lz*0.95) -- middle -> one end
        local ax,ay,az=cx+hx,cy+hy,cz+hz
        local bx,by,bz=cx-hx,cy-hy,cz-hz
        if ax*ax+ay*ay+az*az>=bx*bx+by*by+bz*bz then px,py,pz=ax,ay,az else px,py,pz=bx,by,bz end
        -- V328: a wide head (sledgehammer, axe, pickaxe ...) is carried as balls too, from the
        -- game's own model files; each is kept as wrist -> ball in the controller point's space
        local shape=k.shapes and S.held_category=="melee" and k.shapes.find(S.held_asset) or nil
        local plen=math.sqrt(px*px+py*py+pz*pz)
        if shape and plen>1 then
            local inv=k.arms.inverse(sq)
            local big=math.max(math.abs(scale.X),math.abs(scale.Y),math.abs(scale.Z))
            local list,far={},0
            for i,ball in ipairs(k.shapes.balls(shape)) do
                local gx,gy,gz=k.arms.rotate(iq,ball[1]*scale.X,ball[2]*scale.Y,ball[3]*scale.Z)
                gx,gy,gz=il.X+gx-sx,il.Y+gy-sy,il.Z+gz-sz
                local r=ball[4]*big
                local along=(gx*px+gy*py+gz*pz)/plen
                local side=math.sqrt(math.max(0,gx*gx+gy*gy+gz*gz-along*along))+r -- how far it stands out from the weapon's line
                if side>far then far=side end
                local jx,jy,jz=k.arms.rotate(inv,gx,gy,gz)
                list[i]={X=jx,Y=jy,Z=jz,r=r}
            end
            head_list,head_near=list,math.min(40,far+3)
        end
    end
    local length=math.sqrt(px*px+py*py+pz*pz)
    if length>170 then return end
    k.head_local,k.head_near=head_list,head_near
    local ix,iy,iz=k.arms.rotate(k.arms.inverse(sq),px,py,pz)
    k.tip_local={X=ix,Y=iy,Z=iz}
    local asset=tostring(S.held_asset)
    if k.tip_logged~=asset and (k.tip_logs or 0)<30 then
        k.tip_logged=asset;k.tip_logs=(k.tip_logs or 0)+1
        log(string.format("SOLID: held item end | %s | %.0f cm from the wrist | from %s%s",asset,length,how,
            head_list and string.format(" | wide head: %d ball(s) of %.1f cm, standing out up to %.0f cm from its line",#head_list,head_list[1].r,(head_near or 3)-3) or ""))
    end
end
-- wrist -> end of the weapon as the controller wants it (world), or nil.
-- q = the controller point's rotation; wx.. = the wrist as wanted; b = what is applied now.
function V234.solid_tip(q,wx,wy,wz,b,steady)
    local k=V234.solid
    local item=S.held_visual
    if not valid(item) or S.held_owner_hand=="LEFT" or not valid(S.aim_reference_anchor)
        or (S.held_category~="ranged" and S.held_category~="melee") then
        k.tip_local=nil;k.tip_key=nil;k.head_local=nil
        return nil
    end
    local key=safe_address(item)
    if k.tip_key~=key or k.time>=(k.tip_next or 0) then
        if k.tip_key~=key then k.tip_local=nil;k.head_local=nil;k.own_at=0 end
        -- held with both hands the weapon is steered by both: measured more often
        k.tip_key=key;k.tip_next=k.time+(steady and 0.1 or 1.0)
        local sx,sy,sz=wx,wy,wz
        if b then
            local ax,ay,az=k.arms.rotate(q,b.X,b.Y,b.Z)
            sx,sy,sz=sx+ax,sy+ay,sz+az
        end
        pcall(V234.solid_measure_tip,item,q,sx,sy,sz)
    end
    local t=k.tip_local
    if not t then return nil end
    local out=k.tip_out
    out.x,out.y,out.z=k.arms.rotate(q,t.X,t.Y,t.Z)
    -- V328: the head's balls, turned with the controller (the same tables every frame)
    local hl=k.head_local
    if hl then
        local ho=k.head_out
        for i=1,#hl do
            local e=ho[i]
            if not e then e={};ho[i]=e end
            e.x,e.y,e.z=k.arms.rotate(q,hl[i].X,hl[i].Y,hl[i].Z)
            e.r=hl[i].r
        end
        for i=#ho,#hl+1,-1 do ho[i]=nil end
        out.head,out.near=ho,k.head_near
    else
        out.head,out.near=nil,nil
    end
    return out
end
-- V309: what a held weapon's two balls are doing, written to the log whenever it changes
-- (at most 90 lines a session). "Held back" is how far the weapon is shown from where the
-- real hand has it; "along the weapon" is that distance measured down its length (minus =
-- towards the player).
function V234.solid_trace(st,dx,dy,dz,tip)
    local k=V234.solid
    local off=math.sqrt(dx*dx+dy*dy+dz*dz)
    if off>(st.tr_max or 0) then st.tr_max=off end
    local te,me=st.tip.ev,st.mid.ev
    if te==st.tr_te and me==st.tr_me then return end
    st.tr_te,st.tr_me=te,me
    if k.trace_n>=90 then return end
    k.trace_n=k.trace_n+1
    local L=math.sqrt(tip.x*tip.x+tip.y*tip.y+tip.z*tip.z)
    local along=L>0 and (dx*tip.x+dy*tip.y+dz*tip.z)/L or 0
    local t=st.tip
    log(string.format("SOLID TRACE %d | end: %s | middle: %s | held back %.1f cm (most since the last line %.1f) | along the weapon %.1f | wanted %.1f cm behind the surface | found inside by %s | surface faces %.2f,%.2f,%.2f | weapon points %.2f,%.2f,%.2f | hand %.0f cm/s | looked past %d",
        k.trace_n,tostring(te),tostring(me),off,st.tr_max or 0,along,tonumber(t.held and t.depth) or 0,tostring(t.sd),
        tonumber(t.held and t.nx) or 0,tonumber(t.held and t.ny) or 0,tonumber(t.held and t.nz) or 0,
        L>0 and tip.x/L or 0,L>0 and tip.y/L or 0,L>0 and tip.z/L or 0,st.speed or 0,k.past))
    st.tr_max=off
end
-- What the controller feels: a tap on a new touch, a light buzz while dragging along.
function V234.solid_feel(hand,st)
    if S.settings.haptics_enabled~=true or _G.AbioticFactorVR_V38.afvr_solid_feel==false then return end
    local k=V234.solid
    if st.tap then
        pcall(uevrUtils.triggerHapticVibration,hand,0,0.03+0.05*st.tap,160,st.tap)
        k.buzz[hand]=k.time+0.12
    elseif st.scrape and k.time>=(k.buzz[hand] or 0) then
        k.buzz[hand]=k.time+0.09
        pcall(uevrUtils.triggerHapticVibration,hand,0,0.02,90,math.min(0.35,0.10+(st.speed or 0)/600))
    end
end
function V234.solid_hand(hand,st,dt,plx,ply,plz)
    local k=V234.solid
    local lib,arms=k.lib,k.arms
    local comp,grip=S.raw_tracking_components[hand],S.raw_grip_references[hand]
    if not valid(comp) or not valid(grip) then st.ux=nil;return end
    local right=hand==Handed.Right
    -- the LEFT hand on a two-handed hold rides on the RIGHT controller point (see solid_support)
    if not right and S.v82_support_parent~=nil then st.ux=nil;lib.reset_hand(st);return end
    if safe_address(safe_property(comp,"AttachParent"))~=safe_address(grip) then st.ux=nil;return end
    -- The wrist as the controller wants it: the hand's saved fit is exactly where the wrist
    -- sits under the controller point, so nothing that is shown has to be read back.
    local gl=grip:K2_GetComponentLocation()
    local rot=grip:K2_GetComponentRotation()
    local q=arms.quat_from_rotator(rot.Pitch,rot.Yaw,rot.Roll)
    local fit=V234.raw_hand_position_offset(hand)
    local fx,fy,fz=arms.rotate(q,tonumber(fit and fit.X) or 0,tonumber(fit and fit.Y) or 0,tonumber(fit and fit.Z) or 0)
    local wx,wy,wz=gl.X+fx,gl.Y+fy,gl.Z+fz
    local b=k.block[hand]
    -- the hand's own speed in the world (what a loose object is pushed with)
    if st.pwx and dt>0 then k.vx,k.vy,k.vz=(wx-st.pwx)/dt,(wy-st.pwy)/dt,(wz-st.pwz)/dt else k.vx,k.vy,k.vz=0,0,0 end
    st.pwx,st.pwy,st.pwz=wx,wy,wz
    k.side=hand
    local owx,owy,owz=wx,wy,wz -- V327: the wrist as it is at this moment (before it is taken ahead)
    -- V330: PUNCHES. An empty hand that is moving is given as a fist (wrist -> just past the
    -- middle knuckle, as shown) to the physical actions script, which passes it to the UE4SS
    -- companion. One bone read, only while the hand moves; nothing while it is still.
    do
        local sh=_G.AbioticFactorVR_V38
        local fists=sh.afvr_fists
        if not fists then fists={};sh.afvr_fists=fists end
        local side=right and "R" or "L"
        local e=fists[side]
        local made=false
        if sh.afvr_punch~=false and S.held_category==nil and not valid(S.held_visual) and (st.speed or 0)>=60
            and S.pc_overlay_active~=true and S.vr_pointer_active~=true and S.transition_active~=true then
            local f=V234.solid_points(hand,comp)
            if f.knuckle then
                local m=comp:GetBoneTransformByName(f.knuckle,0).Translation
                local sx,sy,sz=owx,owy,owz
                if b then
                    local ax,ay,az=arms.rotate(q,b.X,b.Y,b.Z)
                    sx,sy,sz=sx+ax,sy+ay,sz+az
                end
                local kx,ky,kz=m.X-sx,m.Y-sy,m.Z-sz
                local d2=kx*kx+ky*ky+kz*kz
                if d2>=9 and d2<=196 then -- the knuckle is 3 to 14 cm from the wrist
                    if not e then e={base={},tip={}};fists[side]=e end
                    e.base.X,e.base.Y,e.base.Z=sx,sy,sz
                    e.tip.X,e.tip.Y,e.tip.Z=m.X+kx*0.3,m.Y+ky*0.3,m.Z+kz*0.3
                    e.at=os.clock();made=true
                end
            end
        end
        if not made and e then e.at=nil end
    end
    -- V301: what is read here is one frame old by the time it is drawn. While something is
    -- near, the wrist is taken one frame ahead (at most 3 cm), so a hand pushed into a wall
    -- does not sink in by its own speed and spring back.
    if lib.busy(st) then
        local ahead=math.min(dt,k.frame_dt or dt)
        local ax,ay,az=k.vx*ahead,k.vy*ahead,k.vz*ahead
        local al=math.sqrt(ax*ax+ay*ay+az*az)
        if al>3 then ax,ay,az=ax*3/al,ay*3/al,az*3/al end
        wx,wy,wz=wx+ax,wy+ay,wz+az
    end
    -- wrist -> middle of the hand, only while something is near (it reads a finger bone)
    local cx,cy,cz=0,0,0
    local pts=nil
    if st.palm.mode~="free" then
        -- V327: the hand's real places (see libs/abiotic_solid.lua), from its bones as they are
        -- shown now: palm, the middle finger's knuckle and four fingertips
        local f=V234.solid_points(hand,comp)
        if f.knuckle then
            local ox,oy,oz=owx,owy,owz
            if b then
                local ax,ay,az=arms.rotate(q,b.X,b.Y,b.Z)
                ox,oy,oz=ox+ax,oy+ay,oz+az
            end
            local m=comp:GetBoneTransformByName(f.knuckle,0).Translation
            local mx,my,mz=m.X-ox,m.Y-oy,m.Z-oz
            if mx*mx+my*my+mz*mz<=196 then
                cx,cy,cz=mx*0.55,my*0.55,mz*0.55
                pts=st.pts
                if not pts then pts={};st.pts=pts end
                local n=1
                local e=pts[1]
                if not e then e={};pts[1]=e end
                e.x,e.y,e.z,e.r=mx,my,mz,lib.KNUCKLE_R
                for i=1,#f.tips do
                    local t=f.tips[i]
                    local p2=comp:GetBoneTransformByName(t.a,0).Translation
                    local p3=comp:GetBoneTransformByName(t.b,0).Translation
                    local tx,ty,tz=p3.X+(p3.X-p2.X)*0.8-ox,p3.Y+(p3.Y-p2.Y)*0.8-oy,p3.Z+(p3.Z-p2.Z)*0.8-oz
                    if tx*tx+ty*ty+tz*tz<=484 then -- a fingertip is within 22 cm of the wrist
                        n=n+1
                        e=pts[n]
                        if not e then e={};pts[n]=e end
                        e.x,e.y,e.z,e.r=tx,ty,tz,lib.TIP_R
                    end
                end
                for i=#pts,n+1,-1 do pts[i]=nil end
            end
        end
    end
    -- a weapon held with both hands does not turn in the one hand
    local steady=right and (S.v82_support_parent~=nil or _G.AbioticFactorVR_V38.afvr_two_hand_melee==true)
    local tip=right and V234.solid_tip(q,wx,wy,wz,b,steady) or nil
    local pushes=k.pushes
    local dx,dy,dz=lib.frame(st,wx,wy,wz,cx,cy,cz,tip,plx,ply,plz,dt,V234.solid_sweep,pts)
    if k.pushes~=pushes and not st.tap and not st.contact then st.tap=0.25 end -- a nudge is felt too
    if tip then V234.solid_trace(st,dx,dy,dz,tip) end
    V234.solid_feel(hand,st)
    -- V305: where a melee weapon met something, for the game's own attack (a fast touch is a
    -- hit, aimed at that point). The older hand-to-tip check cannot see it any more: the
    -- weapon now stops just short of the surface.
    if right and st.wtouch and S.held_category=="melee" then
        local w=st.wtouch
        _G.AbioticFactorVR_V38.afvr_solid_touch={X=w.x,Y=w.y,Z=w.z,at=os.clock(),speed=w.speed}
        k.touch_logs=(k.touch_logs or 0)+1
        if k.touch_logs<=8 then log(string.format("SOLID: melee weapon met something | %.0f cm/s | passed on as the touch point",w.speed)) end
    end
    -- V336: where a held GUN met something (for a clink: the game's impact sound, never a hit)
    if right and st.wtouch and S.held_category=="ranged" then
        local w=st.wtouch
        _G.AbioticFactorVR_V38.afvr_gun_touch={X=w.x,Y=w.y,Z=w.z,at=os.clock(),speed=w.speed}
    end
    -- (V307: the V300 code that turned the weapon in the hand is gone; nothing had asked
    -- for a turn since V301. The hand is only ever moved, never turned.)
    if dx==0 and dy==0 and dz==0 then
        if b then k.block[hand]=nil;V234.apply_raw_hand_position_offset(hand) end
        return
    end
    local lx,ly,lz=arms.rotate(arms.inverse(q),dx,dy,dz)
    if b and math.abs(b.X-lx)<0.02 and math.abs(b.Y-ly)<0.02 and math.abs(b.Z-lz)<0.02 then return end
    b=b or {}
    b.X,b.Y,b.Z=lx,ly,lz
    k.block[hand]=b
    if not V234.apply_raw_hand_position_offset(hand) then
        -- the hand could not be moved (it is being rebuilt): nothing is held back
        k.block[hand]=nil
        lib.reset_hand(st)
        return
    end
    if not k.first_logged then
        k.first_logged=true
        log(string.format("SOLID: first stop | %s hand held back %.1f cm | sweeps so far=%d",right and "RIGHT" or "LEFT",math.sqrt(dx*dx+dy*dy+dz*dz),k.sweeps))
    end
end
-- Two-handed hold: the LEFT hand was put on the weapon under the RIGHT controller point.
-- When the weapon is held back it has to go with it (same parent, so the same offset).
function V234.solid_support()
    local k=V234.solid
    local left=S.raw_tracking_components[Handed.Left]
    if S.v82_support_parent==nil or not valid(left) then k.support=nil;return end
    local b=k.block[Handed.Right]
    local bx,by,bz=b and b.X or 0,b and b.Y or 0,b and b.Z or 0
    local s=k.support
    if not s or s.parent~=S.v82_support_parent then
        -- just taken hold: the hand was placed on the weapon where it shows now
        k.support={parent=S.v82_support_parent,X=bx,Y=by,Z=bz}
        return
    end
    local mx,my,mz=bx-s.X,by-s.Y,bz-s.Z
    if math.abs(mx)<0.02 and math.abs(my)<0.02 and math.abs(mz)<0.02 then return end
    local rel=safe_property(left,"RelativeLocation")
    if not rel then return end
    uevrUtils.set_component_relative_location(left,{X=rel.X+mx,Y=rel.Y+my,Z=rel.Z+mz})
    s.X,s.Y,s.Z=bx,by,bz
end
function V234.solid_clear()
    local k=V234.solid
    local any=false
    for hand=Handed.Left,Handed.Right do
        local was=k.block[hand]~=nil
        k.block[hand]=nil
        if was then any=true;pcall(V234.apply_raw_hand_position_offset,hand) end
        local st=k.hands[hand]
        if st then
            k.lib.reset_hand(st)
            st.ux=nil;st.pwx=nil;st.acc=0;st.contact=false
        end
    end
    if any then pcall(V234.solid_support) end
end
-- V340 ("I want to actually hold the wheel"): a hand that holds the steering wheel is shown
-- on the wheel's rim, not where the controller is. The runtime (v266) gives the place on the
-- rim in the vehicle's own frame; here it is turned into the world with the vehicle as it
-- stands NOW and the hand is moved there the same way a wall moves it (the offset from its
-- controller point). Nothing is attached to anything; when the wheel is let go the hand is
-- back on its controller. Never further than MAX cm from the real hand.
V234.wheel_hold_max=70
function V234.wheel_hold(k,shared)
    local hold=shared.afvr_wheel_hold
    local now=os.clock()
    local vehicle=type(hold)=="table" and hold.vehicle or nil
    local o,F,R,U=nil,nil,nil,nil
    local any=false
    for hand=Handed.Left,Handed.Right do
        local t=vehicle~=nil and hold[hand==Handed.Left and "L" or "R"] or nil
        local done=false
        if t and now-(tonumber(t.at) or 0)<0.25 and shared.afvr_in_vehicle==true and S.controller_owned_hands==true then
            local grip=S.raw_grip_references[hand]
            if valid(grip) and valid(vehicle) then
                if not o then o,F,R,U=vehicle:K2_GetActorLocation(),vehicle:GetActorForwardVector(),vehicle:GetActorRightVector(),vehicle:GetActorUpVector() end
                local gl=grip:K2_GetComponentLocation()
                local rot=grip:K2_GetComponentRotation()
                local dx=o.X+F.X*t.x+R.X*t.y+U.X*t.z-gl.X
                local dy=o.Y+F.Y*t.x+R.Y*t.y+U.Y*t.z-gl.Y
                local dz=o.Z+F.Z*t.x+R.Z*t.y+U.Z*t.z-gl.Z
                local l=math.sqrt(dx*dx+dy*dy+dz*dz)
                if l>V234.wheel_hold_max then local f=V234.wheel_hold_max/l;dx,dy,dz=dx*f,dy*f,dz*f end
                local q=k.arms.quat_from_rotator(rot.Pitch,rot.Yaw,rot.Roll)
                local lx,ly,lz=k.arms.rotate(k.arms.inverse(q),dx,dy,dz)
                local b=k.block[hand]
                if not (b and b.wheel and math.abs(b.X-lx)<0.02 and math.abs(b.Y-ly)<0.02 and math.abs(b.Z-lz)<0.02) then
                    b=b or {}
                    b.X,b.Y,b.Z,b.wheel=lx,ly,lz,true
                    k.block[hand]=b
                    if not V234.apply_raw_hand_position_offset(hand) then k.block[hand]=nil end
                end
                done=k.block[hand]~=nil
                if done and not k.wheel_told then
                    k.wheel_told=true
                    log(string.format("VEHICLE WHEEL: %s hand shown on the wheel's rim | %.0f cm from its controller",hand==Handed.Right and "RIGHT" or "LEFT",math.min(l,V234.wheel_hold_max)))
                end
            end
        end
        if done then any=true
        elseif k.block[hand] and k.block[hand].wheel then
            k.block[hand]=nil
            pcall(V234.apply_raw_hand_position_offset,hand)
        end
    end
    k.wheel_held=any
end
function V234.solid_tick(delta)
    local k=V234.solid
    local lib=k.lib
    if not lib or not k.arms or k.dead then return end
    local shared=_G.AbioticFactorVR_V38
    delta=tonumber(delta) or 0
    local on=shared.afvr_solid~=false and S.controller_owned_hands==true and delta>0
        and S.transition_active~=true and S.pc_overlay_active~=true and S.vr_pointer_active~=true
        and S.respawn_window_active~=true and shared.afvr_in_vehicle~=true and shared.afvr_menu_open~=true
        and hands.exists()
    if not on then
        if k.was_on then k.was_on=false;V234.solid_clear() end
        if shared.afvr_wheel_hold~=nil or k.wheel_held then V234.wheel_hold(k,shared) end -- V340
        return
    end
    local pawn=get_local_pawn()
    if not valid(pawn) then return end
    local pawn_key=safe_address(pawn)
    if k.pawn_key~=pawn_key then
        V234.solid_clear()
        k.pawn_key=pawn_key;k.seen={};k.seen_n=0;k.mine={};k.pass={};k.hands={};k.finger={};k.support=nil;k.authority=nil;k.pushed={};k.was_on=false;k.own_at=0
    end
    k.pawn=pawn
    k.ksys=k.ksys or uevrUtils.find_default_instance("Class /Script/Engine.KismetSystemLibrary")
    k.hit=k.hit or uevrUtils.get_reuseable_struct_object("ScriptStruct /Script/Engine.HitResult")
    if k.pawn_class==nil then k.pawn_class=uevrUtils.get_class("Class /Script/Engine.Pawn") or false end
    if not k.ksys or not k.hit then return end
    -- loose objects are only pushed where this game decides where they are (single player / host)
    if k.authority==nil then
        k.authority=false
        pcall(function() k.authority=pawn:HasAuthority()==true end)
        log("SOLID: loose objects are "..(k.authority and "pushed (this game is the host)" or "left alone (another player hosts)"))
    end
    k.frame=k.frame+1
    k.time=k.time+delta
    k.frame_dt=delta
    k.exact=shared.afvr_solid_exact~=false
    if k.exact_told~=k.exact then
        k.exact_told=k.exact
        log("SOLID: hands and items are checked against "..(k.exact and "the triangles you see (exact shapes)" or "the game's simplified shapes"))
    end
    -- just switched on, or a new character: one second for tracking to settle (the first
    -- V301 log had a hand "held back 51.7 cm" on its second sweep, straight after spawning)
    if not k.was_on then k.was_on=true;k.warm=k.time+1.0 end
    if k.time<(k.warm or 0) then return end
    -- our own actors, looked up again now and then (hands and held items are rebuilt)
    if k.time>=(k.own_at or 0) then
        k.own_at=k.time+2.0
        pcall(V234.solid_own)
        if k.own_hits and k.own_hits>0 and not k.own_logged then
            k.own_logged=true
            log("SOLID: our own hand or item models answered the sweep and were passed through (the ignore list did not cover them)")
        end
    end
    local plx,ply,plz=nil,nil,nil
    for hand=Handed.Left,Handed.Right do
        local st=k.hands[hand]
        if not st then st=lib.hand();st.acc=0;k.hands[hand]=st end
        st.acc=(st.acc or 0)+delta
        -- open air: each hand on its own alternate frames; near or touching something: every frame
        if (k.frame+hand)%2==0 or lib.busy(st) then
            if not plx then
                local pl=pawn:K2_GetActorLocation()
                plx,ply,plz=pl.X,pl.Y,pl.Z
            end
            local dt=st.acc
            st.acc=0
            if dt>0.25 then st.ux=nil;st.pwx=nil;dt=0.011 end
            V234.solid_hand(hand,st,dt,plx,ply,plz)
        end
    end
    V234.solid_support()
    if k.time>=(k.report_at or 60) then
        k.report_at=k.time+300
        log(string.format("SOLID: so far | sweeps=%d | touches=%d | per frame=%.2f | recognised=%s | not recognised=%d | out of date=%d | own things passed=%d | touch points not believed=%d | loose objects pushed=%d | sweep failures=%d | looked past something that never blocks=%d | own things left out for good=%d",
            k.sweeps,k.hits,k.sweeps/math.max(1,k.frame),tostring(k.who_way~=nil),k.who_misses or 0,k.stale or 0,k.own_hits or 0,k.bad or 0,k.pushes,k.faults or 0,k.past,#k.pass))
    end
end
function V234.solid_tick_safe(delta)
    local ok,err=pcall(V234.solid_tick,delta)
    if ok then return end
    local k=V234.solid
    k.errors=(k.errors or 0)+1
    if k.errors<=3 then log("SOLID: a frame failed | "..tostring(err)) end
    if k.errors>=20 and not k.dead then k.dead=true;pcall(V234.solid_clear);log("SOLID: switched off for this session after repeated failures") end
end

callbacks.on_pre_engine_tick(function(_engine, delta)
    local callback_started=os.clock()
    V234.profile_save_queue:tick(delta)
    if V234.native_fire_origin_enabled and not S.transition_active and S.held_category=="ranged" then
        local started=os.clock();V234.fire_origin:update();V234.callback_cost:add("origin",os.clock()-started)
    end
    V234.perf:time("True aim (bullets from the barrel)",V234.v214_true_aim_tick,false)
    V234.perf:time("Solid world (hands and items stop at walls)",V234.solid_tick_safe,delta)
    if S.fit_probe_enabled and not S.fit_probe_due then
        S.fit_probe_elapsed=(S.fit_probe_elapsed or 0)+math.max(0,tonumber(delta) or 0)
        if S.fit_probe_elapsed>=0.25 then
            S.fit_probe_elapsed=0
            S.fit_probe_due=true
        end
    end
    if S.fit_probe_enabled and S.fit_probe_pending then
        local labels=S.fit_probe_pending
        S.fit_probe_pending=nil
        pcall(function()
            configui.setLabel("afjb_v382938_probe_left",labels[Handed.Left])
            configui.setLabel("afjb_v382938_probe_right",labels[Handed.Right])
        end)
    end
    if delta and delta>0 and hands.exists() then
        V234.callback_cost:frame(delta)
        V234.fit_tick_count=(V234.fit_tick_count or 0)+1
        V234.fit_tick_seconds=(V234.fit_tick_seconds or 0)+delta
        V234.fit_tick_max=math.max(V234.fit_tick_max or 0,delta)
        if delta>0.025 then V234.fit_tick_over25=(V234.fit_tick_over25 or 0)+1 end
    end
    -- HARD PC lock runs inside this existing callback: no extra tick callback.
    -- This catches game-side/controller-side look writes before gameplay update.
    if S.pc_overlay_active==true or S.vr_pointer_mode=="pc_viewport" then pcall(V234.enforce_pc_view_rotation_lock) end
    if S.living_ranged_active==true then
        S.living_pose_elapsed=(tonumber(S.living_pose_elapsed) or 0)+(tonumber(delta) or 0)
        if S.living_pose_elapsed>=0.033 then
            S.living_pose_elapsed=0.0
            pcall(V234.sync_living_ranged_pose)
        end
    end
    -- Static grip acquisition retries only until the first valid pose, then stops.
    if (tonumber(V234.authored_finger_retry_remaining) or 0)>0 then
        if tostring(V234.authored_finger_retry_asset or "none")~=tostring(S.held_asset or "none") then
            V234.authored_finger_retry_remaining=0
        elseif tostring(S.held_category or "none")~="none" and not S.transition_active then
            V234.authored_finger_retry_elapsed=(tonumber(V234.authored_finger_retry_elapsed) or 0)+(tonumber(delta) or 0)
            if V234.authored_finger_retry_elapsed>=0.10 then
            V234.authored_finger_retry_elapsed=0
            local ok,res=pcall(V234.sample_right_finger_rotations_from_game_pose)
            V234.authored_finger_retry_remaining=(ok and res==true and not V234.grip_pose_needs_refine) and 0 or math.max(0,(tonumber(V234.authored_finger_retry_remaining) or 0)-1)
            if V234.authored_finger_retry_remaining==0 then V234.restore_fp_arms_animation_tick() end
            if not ok then V234.native_hand_anim_last_error="local_retry_exception:"..tostring(res) end
            end
        end
    end



    V234.scale_watchdog_elapsed=(tonumber(V234.scale_watchdog_elapsed) or 0)+(tonumber(delta) or 0)
    if V234.scale_watchdog_elapsed>=0.10 then
        V234.scale_watchdog_elapsed=0
        local watchdog_started=os.clock()
        pcall(V234.validate_held_proxy_scale)
        pcall(V234.validate_right_wrist_rotation_guard)
        V234.perf:add("Held item size and wrist guard",os.clock()-watchdog_started)
        if (tonumber(S.held_item_center_retry_remaining) or 0)>0 then
            pcall(V234.normalize_held_item_visual_center)
            S.held_item_center_retry_remaining=math.max(0,(tonumber(S.held_item_center_retry_remaining) or 0)-1)
        end
    end

    -- Legacy native-hand burst is retired; bounded local-joint retry owns equip-time finger updates.
    V234.native_hand_anim_burst_remaining=0

    -- Procedural grip settle is fallback-only. It is not run for held items because
    -- their authored FPArms finger pose is now the default visual source.
    if tostring(S.held_category or "none")=="none" and (tonumber(V234.grip_pose_settle_remaining) or 0) > 0 then
        V234.grip_pose_settle_remaining=0
        pcall(V234.apply_one_hand_grip_pose,"open")
    end
    -- A short fixed cadence feels continuous but caps haptic work at roughly
    -- 12 calls/second. Resetting instead of catching up prevents a frame skip
    -- from emitting a burst of delayed pulses.
    if S.settings.haptic_hold_enabled == true and S.settings.haptics_enabled == true
        and S.haptic_right_trigger_down and not S.vr_pointer_active
        and not S.transition_active and valid(S.held_component) then
        S.haptic_trigger_hold_elapsed = S.haptic_trigger_hold_elapsed + (delta or 0.0)
        if S.haptic_trigger_hold_elapsed >= 0.085 then
            S.haptic_trigger_hold_elapsed = 0.0
            V234.pulse_current_held_action(true)
        end
    else
        S.haptic_trigger_hold_elapsed = 0.0
    end
    if S.hand_calibration_rebuild_pending then
        S.hand_calibration_rebuild_elapsed = S.hand_calibration_rebuild_elapsed + (delta or 0.0)
        if S.hand_calibration_rebuild_elapsed >= 0.50 and hands.exists()
            and not S.transition_active then
            S.hand_calibration_rebuild_pending = false
            S.hand_calibration_rebuild_elapsed = 0.0
            S.hand_calibration_rebuilds = S.hand_calibration_rebuilds + 1
            log("HAND CALIBRATION: rebuilding complete tracked pair after UI edit"
                .. " | rebuild=" .. tostring(S.hand_calibration_rebuilds)
                .. " | live_root_bone_mutation=false")
            begin_world_transition("safe hand calibration rebuild")
        end
    end
    S.pointer_input_frame=(S.pointer_input_frame or 0)+1
    S.scan_timer = S.scan_timer + (delta or 0.0)
    S.heartbeat_timer = S.heartbeat_timer + (delta or 0.0)
    S.hud_scan_timer = S.hud_scan_timer + (delta or 0.0)
    S.hud_widget_scan_elapsed = S.hud_widget_scan_elapsed + (delta or 0.0)
    -- Title/loading screens do not need ten pawn-resolution passes per second.
    -- A 2 Hz idle probe removes the recurring main-menu work while still
    -- detecting gameplay quickly; live gameplay keeps the established 10 Hz.
    local scan_interval = hands.exists() and 0.10 or 0.50
    if S.scan_timer >= scan_interval then
        S.scan_timer = 0.0
        local maintenance_started=os.clock()
        local short_pass=scan_local_pawn()
        V234.callback_cost:add(short_pass=="skim" and "pawn_skim" or (short_pass=="walk_a" and "pawn_walk" or (short_pass=="slice" and "pawn_slice"
            or (short_pass==true and "pawn_fast" or "pawn"))),os.clock()-maintenance_started)
        local pointer_started=os.clock()
        V234.update_vr_pointer()
        V234.callback_cost:add("pointer",os.clock()-pointer_started)
        if configui.getValue("afjb_v382930_dpad_touch_off")==true then
            V234.reassert_dpad_touch_guard()
        end
    end
    -- V38.20 melee animation remains bounded to an actual physical strike.
    -- It runs after the 10 Hz held/proxy maintenance so its rotation-only delta
    -- is the final weapon visual write for this frame.
    if (tonumber(V234.melee_anim_burst_remaining) or 0)>0 then
        pcall(V234.update_melee_weapon_animation_layer)
    end
    if (tonumber(V234.native_hand_anim_burst_remaining) or 0)<=0
        and (tonumber(V234.melee_anim_burst_remaining) or 0)<=0 then
        V234.restore_fp_arms_animation_tick()
    end

    -- V198: one slice of a routine widget look per frame (see below)
    if S.hud_slice then
        local slice_started=os.clock()
        local sl=S.hud_slice
        local chunk={}
        local last=sl.i-1
        if sl.known~=nil then
            -- V251: a look started because NEW widgets were made only has to read
            -- the new ones. A widget met on an earlier look (remembered by its
            -- address) is passed over: one address read instead of its name and
            -- class. Up to V234.HUD_SLICE_KNOWN widgets are passed a frame, at
            -- most V234.HUD_SLICE new ones are read. The once-a-minute look and
            -- every look for a missing panel still read everything.
            local limit=math.min(sl.total,sl.i+V234.HUD_SLICE_KNOWN-1)
            while last<limit and #chunk<V234.HUD_SLICE do
                last=last+1
                local widget=sl.list[last]
                local address=safe_address(widget)
                if address~=nil then
                    if sl.known[address]==nil then chunk[#chunk+1]=widget;sl.fresh=sl.fresh+1 end
                    sl.seen[address]=true
                end
            end
        else
            last=math.min(sl.total,sl.i+V234.HUD_SLICE-1)
            for k=sl.i,last do
                chunk[#chunk+1]=sl.list[k]
                local address=safe_address(sl.list[k])
                if address~=nil then sl.seen[address]=true end
            end
        end
        sl.i=last+1;sl.frames=sl.frames+1
        if sl.i>sl.total then
            S.hud_slice=nil
            S.hud_known_widgets=sl.seen
            if sl.known~=nil then
                S.v251_fresh_looks=(S.v251_fresh_looks or 0)+1
                if S.v251_fresh_looks<=3 then
                    log("HUD SLICE: "..tostring(sl.fresh).." new widgets read out of "..tostring(sl.total).." over "..tostring(sl.frames).." frames (the rest were already known)")
                end
            end
            if (S.hud_slices_started or 0)<=3 then
                log("HUD SLICE: a routine look at "..tostring(sl.total).." widgets was spread over "..tostring(sl.frames).." frames")
            end
        end
        V234.hud_pass_begin();V234.hud_slice_active=true
        local slice_ok,slice_err=pcall(function()
            V234.update_native_cooking_scale(chunk)
            apply_hidden_hud_groups(chunk)
        end)
        V234.hud_slice_active=false;V234.hud_pass_end()
        if not slice_ok then S.hud_slice=nil;error(slice_err,0) end
        V234.callback_cost:add("hud_slice",os.clock()-slice_started)
    end
    if S.v260_hud_stage~=nil then
        local stage_started=os.clock()
        V234.v260_hud_step()
        V234.callback_cost:add("hud",os.clock()-stage_started)
    end
    -- V251: 0.5 s, or 1 s with "HUD upkeep once a second" (Performance tab)
    if S.hud_scan_timer >= (tonumber(_G.AbioticFactorVR_V38.afvr_hud_interval) or 0.50) then
        local hud_started=os.clock()
        S.hud_scan_timer = 0.0
        -- At most ONE nested UMG enumeration is allowed in a HUD pass, and
        -- only when a requested live widget is not mounted yet or a Hide rule
        -- must watch for newly spawned widgets. The prior per-category scans
        -- were the source of the measured main-menu frame stalls.
        local hud_widgets = {}
        if hands.exists() then
            local reticle_widget_scan = not native_reticle_has_live_target()
                or (S.v80_reticle_discovery_passes or 0) < 3
            local needs_widget_scan = S.settings.floating_hotbar == true
                and S.settings.hide_hotbar ~= true
                and (not valid(S.hotbar_component) or not valid(S.hotbar_original))
            local urgent_widget_scan = needs_widget_scan
            if reticle_widget_scan then needs_widget_scan = true end
            local cooking_widget_scan = not valid(S.native_cooking_widget)
            if cooking_widget_scan then needs_widget_scan = true end
            if not needs_widget_scan then
                for _, kind in ipairs(HUD_LAYER_ORDER) do
                    local spec = wrist_layer_spec(kind)
                    local layer = S.wrist_layers[kind]
                    if spec ~= nil and spec.enabled
                        and (layer == nil or not valid(layer.component) or not valid(layer.widget)) then
                        needs_widget_scan = true
                        urgent_widget_scan = true
                        break
                    end
                end
            end
            if not needs_widget_scan then
                for _, kind in ipairs(HUD_HIDE_ORDER) do
                    if S.settings["hide_" .. kind] == true then
                        needs_widget_scan = true
                        break
                    end
                end
            end
            -- Discovery runs only while no valid cached crosshair exists. Once
            -- W_HUD_Crosshair is found, this feature contributes zero recurring
            -- HUD scans; a destroyed/recreated widget automatically re-arms it.
            local widget_scan_interval = reticle_widget_scan and 0.5
                or (urgent_widget_scan and 2.0 or 4.0)
            if cooking_widget_scan and not urgent_widget_scan and not reticle_widget_scan then
                -- V184: the cooking prompt is looked for every 4 s for the first
                -- minute after a (re)load, then every 30 s (each look lists every
                -- widget in the game: a hitch)
                widget_scan_interval=(tonumber(S.native_cooking_discovery_scans) or 0)<15 and 4.0 or 30.0
            end
            -- V184: with everything found, a pass over the SAME remembered list
            -- can only re-check what it already checked (new widgets are only
            -- seen by a full listing). It was 75 ms every 4 s; now every 20 s.
            if not urgent_widget_scan and not reticle_widget_scan and not cooking_widget_scan
                and V234.hud_discovery_cache.widgets~=nil then
                widget_scan_interval=20.0
            end
            -- V201: with the UE4SS companion running, the game itself says when
            -- it makes a widget. Then every widget is listed only after new
            -- ones were made (once the burst settles, 0.4 s), plus a safety look
            -- once a minute; a missing panel, crosshair or cooking prompt cannot
            -- turn up without a new widget, so it no longer triggers a listing
            -- every 0.5-30 s. Without the companion nothing changes.
            -- Off: _G.AbioticFactorVR_V38.afvr_widget_watch=false
            local v201_now=os.clock()
            local we=_G.AbioticFactorVR_V38.afvr_widget_events
            local watched=_G.AbioticFactorVR_V38.afvr_widget_watch~=false and type(we)=="table"
                and we.made~=nil and we.alive_at~=nil and v201_now-we.alive_at<5
            local new_widgets,v201_skip,v201_safety=false,false,false
            if watched then
                if not S.v201_watch_logged then
                    S.v201_watch_logged=true
                    log("HUD WATCH: the UE4SS companion reports new widgets | the mod lists widgets only after new ones appear (and once a minute)")
                end
                new_widgets=we.made~=S.v201_listed_made and v201_now-(we.changed_at or 0)>=0.4
                v201_safety=v201_now-(S.v201_full_at or 0)>=60 or V234.hud_discovery_cache.widgets==nil
                if needs_widget_scan and (urgent_widget_scan or reticle_widget_scan or cooking_widget_scan)
                    and not new_widgets and not v201_safety then
                    v201_skip=true
                    if S.hud_widget_scan_elapsed >= widget_scan_interval then
                        S.v201_skips=(S.v201_skips or 0)+1;S.hud_widget_scan_elapsed=0.0
                    end
                end
            end
            if needs_widget_scan and not v201_skip and (S.hud_widget_scan_elapsed >= widget_scan_interval or new_widgets) then
                -- All 10 wrist layers and cooking/reticle are cached in the
                -- current log; Hide alone must not enumerate the world every 4s.
                local v201_full=urgent_widget_scan or reticle_widget_scan or cooking_widget_scan
                if watched then v201_full=new_widgets or v201_safety end
                local cached=V234.hud_discovery_cache:get(v201_full)
                if cached then hud_widgets=cached else
                    hud_widgets=get_all_user_widgets()
                    V234.hud_discovery_cache:remember(hud_widgets)
                    S.hud_widget_scan_count=S.hud_widget_scan_count+1
                    if watched then S.v201_listed_made=we.made;S.v201_full_at=v201_now end
                    if cooking_widget_scan then S.native_cooking_discovery_scans=(tonumber(S.native_cooking_discovery_scans) or 0)+1 end
                end
                S.hud_widget_scan_elapsed = 0.0
                -- V198: a routine look (nothing missing: only the hide rules and
                -- the cooking prompt read the list) is spread over the next
                -- frames, V234.HUD_SLICE widgets a frame. In one go it was a
                -- 40-100 ms hitch once or twice every 30 s. A look for a missing
                -- wrist panel, hotbar or reticle still runs whole, at once.
                -- Off: _G.AbioticFactorVR_V38.afvr_hud_slice=false
                if _G.AbioticFactorVR_V38.afvr_hud_slice~=false and not urgent_widget_scan and not reticle_widget_scan
                    and #hud_widgets>V234.HUD_SLICE then
                    -- V251: only the new widgets are read when this look was started
                    -- by new widgets (not by the once-a-minute look, which reads all)
                    local known=nil
                    if _G.AbioticFactorVR_V38.afvr_hud_known~=false and watched and new_widgets and not v201_safety
                        and type(S.hud_known_widgets)=="table" then known=S.hud_known_widgets end
                    -- a hide rule or the world changed since the last look: read everything again
                    local hide_sig=tostring(S.world_key)
                    for _,kind in ipairs(HUD_HIDE_ORDER) do if S.settings["hide_"..kind]==true then hide_sig=hide_sig..","..kind end end
                    if hide_sig~=S.v251_hide_sig then S.v251_hide_sig=hide_sig;known=nil end
                    S.hud_slice={list=hud_widgets,i=1,total=#hud_widgets,frames=0,known=known,seen={},fresh=0}
                    S.hud_slices_started=(S.hud_slices_started or 0)+1
                    hud_widgets={}
                end
            end
        end
        pcall(V234.cleanup_retired_cooking_wrist_component)
        if #hud_widgets==0 and hands.exists() and _G.AbioticFactorVR_V38.afvr_hud_split~=false then
            S.v260_hud_stage=1
            V234.v260_hud_step()
            V234.callback_cost:add("hud",os.clock()-hud_started)
        else
        -- V184: one name / class read per widget for all five readers below.
        -- An error in a reader still ends the pass's memo.
        V234.hud_pass_begin()
        local hud_ok,hud_err=pcall(function()
            V234.update_native_cooking_scale(hud_widgets)
            update_wrist_hotbar(hud_widgets)
            update_secondary_wrist_layers(hud_widgets)
            apply_hidden_hud_groups(hud_widgets)
            apply_menu_hud_opacity()
            apply_native_reticle_enhancement(hud_widgets)
        end)
        V234.hud_pass_end()
        if not hud_ok then error(hud_err,0) end
        V234.callback_cost:add(#hud_widgets>0 and "hud_scan" or "hud",os.clock()-hud_started)
        end
    end
    if S.heartbeat_timer >= 30.0 then
        S.heartbeat_timer = 0.0
        -- The full diagnostic line is intentionally large and useful during
        -- gameplay testing, but writing it on the title screen contributed to
        -- the reported menu hitching and carried no hand/HUD information.
        -- V251: the long status line can be turned off (Performance page). The
        -- short cost line stays: it is what a log is read for.
        if hands.exists() then
            local lines_started=os.clock()
            if _G.AbioticFactorVR_V38.afvr_status_lines~=false then heartbeat() end
            log("MOD CALLBACK WINDOW: "..V234.callback_cost:report_and_reset())
            V234.perf:add("log_lines",os.clock()-lines_started)
        end
    end
    V234.callback_cost:add("pre",os.clock()-callback_started)
end)

-- The dedicated client can reapply render/owner visibility during its engine
-- tick. Repair our LOCAL presentation afterward so the game cannot win the
-- final visibility write for generated VR-only components.
callbacks.on_post_engine_tick(function(_engine, _delta)
    local callback_started=os.clock()
    -- V205: the hidden gun was already placed before this tick (pre). The second
    -- placing after the tick is only needed around a shot (flash, shells), so it
    -- runs while a trigger is touched and for 0.6 s after. Was ~0.46 ms every
    -- frame with a gun out. Off: _G.AbioticFactorVR_V38.afvr_origin_post_always=true
    if V234.native_fire_origin_enabled and not S.transition_active and S.held_category=="ranged"
        and (os.clock()-(S.v205_trigger_at or -10)<0.6 or (_G.AbioticFactorVR_V38 or {}).afvr_origin_post_always==true) then
        local started=os.clock();V234.fire_origin:update();V234.callback_cost:add("origin",os.clock()-started)
    end
    V234.perf:time("True aim (bullets from the barrel)",V234.v214_true_aim_tick,true)
    -- Enforce again after the engine/UEVR input update. This is the decisive
    -- pass that prevents physical RIGHT-controller motion from changing the
    -- game ControlRotation while a PC owns the viewport. HMD pose is untouched.
    if S.pc_overlay_active==true or S.vr_pointer_mode=="pc_viewport" then pcall(V234.enforce_pc_view_rotation_lock) end
    -- One cached UMG translation follows the same RIGHT-controller coordinate
    -- used for Slate input. The rest of UI_FollowView remains untouched.
    V234.perf:time("Aim reticle follows the hand",V234.update_native_reticle_pointer_position)
    -- The controller-owned weapon inherits only the hidden exact-224607 aim
    -- reference. No FPArms, arm, outline or animation transform runs here.
    update_aim_laser()
    S.render_guard_timer = S.render_guard_timer + (_delta or 0.0)
    local guard_interval = tonumber(S.render_guard_interval) or 0.10
    if S.transition_active then guard_interval = 0.10 end
    if S.render_guard_timer >= guard_interval then
        local elapsed_guard = S.render_guard_timer
        S.render_guard_timer = 0.0
        S.render_guard_passes = S.render_guard_passes + 1
        local repairs_before = S.render_guard_repairs
        V234.perf:time("VR parts kept visible (guard)",V234.enforce_local_vr_render_state)
        V234.perf:time("Hidden HUD parts kept hidden (guard)",V234.enforce_hidden_hud_visibility)
        if S.render_guard_repairs > repairs_before then
            S.render_guard_stable_elapsed = 0.0
            S.render_guard_interval = 0.10
        else
            S.render_guard_stable_elapsed = S.render_guard_stable_elapsed + elapsed_guard
            -- Keep recovery responsive: stable mode is only 5 Hz, never slower.
            if S.render_guard_stable_elapsed >= 2.0 and not S.transition_active then
                S.render_guard_interval = 0.20
            end
        end
    end
    V234.callback_cost:add("post",os.clock()-callback_started)
end)





log("V38.29.77 APPROVED GRIPS / RELOAD TRAVEL GUARDS | body_hidden=true | hand_owner=UEVR_raw_grip | local_mesh_xyz=independent | automatic_raw_grip_forward_cm=0 | profile="..(S.controller_profile==2 and "Steam Frame Xbox" or "Quest native").." | probe_on=false | respawn_screen=top_level_class_only | unmatched_menu_cursor=preserved | pc_overlay=native_slot_scaled_pivot | pc_hud_scale="..tostring(S.settings.pc_hud_scale).." | neutral_pose=existing_saved_profile | early_stereo_available="..tostring(V234.wrist_pivot.supported).." | pivot_enabled="..tostring(V234.wrist_pivot.enabled).." | pose_source="..V234.wrist_pivot.pose_source)
-- V80 additions use the current raw-grip references and current visual weapon.
-- V81/V82: see libs/abiotic_v80_runtime.lua and reference/V82_NOTES.md.
-- Explicit adapters prevent accidental calls to later-declared local helpers.
V234.v80=require("libs/abiotic_v80_runtime").install({state=S,core=V234,
 utils=uevrUtils,valid=valid,key=safe_address,property=safe_property,
 handed=Handed,controllers=controllers,config=configui,callbacks=callbacks,log=log,mouse=vrMouse})




log("V38.29.77 RELOAD CONTEXT VALIDATION / WORKING GRIPS / TYPED ORIGINS | parent=actual_local_third_person_material | skeletal_usage_checked=true | texture_binding_readback=true | UI_shader_removed=true | watch_and_hand_transforms_unchanged=true | callback_window_timings=true | visuals_require_headset_test=true")

-- V148: the wrist HUD parts for the grab-and-move tool (glue script) and HUD
-- groups that can be hidden entirely (the hotbar: user wants it nowhere).
local V148_LOC_IDS={hotbar={"afjb_v3_hotbar_location","afjb_v3_hotbar_rotation"},
    temperature={"afjb_v5_temperature_location","afjb_v5_temperature_rotation"},
    ammo={"afjb_v5_ammo_location","afjb_v5_ammo_rotation"}}
_G.AbioticFactorVR_V38.wristLayers=function()
    local out={}
    if valid(S.hotbar_component) then
        out[#out+1]={kind="hotbar",component=S.hotbar_component,loc_id=V148_LOC_IDS.hotbar[1],rot_id=V148_LOC_IDS.hotbar[2]}
    end
    for kind,layer in pairs(S.wrist_layers or {}) do
        if type(layer)=="table" and valid(layer.component) then
            local ids=V148_LOC_IDS[kind] or {"afjb_v22_"..kind.."_location","afjb_v22_"..kind.."_rotation"}
            if kind=="body" then ids={"afjb_v23_body_location","afjb_v23_body_rotation"} end
            out[#out+1]={kind=kind,component=layer.component,loc_id=ids[1],rot_id=ids[2]}
        end
    end
    return out
end
_G.AbioticFactorVR_V38.setHudHidden=function(kind,on)
    if type(kind)~="string" then return false end
    local key="hide_"..kind
    if (S.settings[key]==true)==(on==true) then return true end
    S.settings[key]=on==true
    if kind=="hotbar" then pcall(update_wrist_hotbar) end
    pcall(apply_hidden_hud_groups)
    log("HUD HIDE: "..kind.." = "..tostring(on==true))
    return true
end
_G.AbioticFactorVR_V38.leftWristAnchor=function()
    local a,s=V234.arm_wrist_anchor(Handed.Left)
    return a,s
end

-- V152: every reset goes back to the WORKING settings saved on 2026-11-05
-- (abiotic_vr_v152_settings_working.json: hands, weapon bases, wrist HUD, pointer,
-- quick settings). The factory baselines the reset buttons use are replaced by
-- those values; without the file nothing changes.
pcall(function()
    local ok, t = pcall(json.load_file, "abiotic_vr_v152_settings_working.json")
    if ok and type(t) == "table" then
        local function vec(v) if type(v) == "table" then return { X = tonumber(v[1] or v.X or v.x) or 0, Y = tonumber(v[2] or v.Y or v.y) or 0, Z = tonumber(v[3] or v.Z or v.z) or 0 } end end
        local function rot(v) if type(v) == "table" then return { Pitch = tonumber(v[1] or v.Pitch) or 0, Yaw = tonumber(v[2] or v.Yaw) or 0, Roll = tonumber(v[3] or v.Roll) or 0 } end end
        local n = 0
        local extra = {
            { widget = "afjb_v23_body_enabled", key = "floating_body", kind = "boolean" },
            { widget = "afjb_v23_body_hand", key = "body_hand", kind = "scalar" },
            { widget = "afjb_v23_body_location", key = "body_location", kind = "vector" },
            { widget = "afjb_v23_body_rotation", key = "body_rotation", kind = "rotation" },
            { widget = "afjb_v23_body_scale", key = "body_scale", kind = "scalar" },
        }
        for _, kind in ipairs(EXTRA_HUD_LAYER_ORDER) do
            local prefix = "afjb_v22_" .. kind
            extra[#extra + 1] = { widget = prefix .. "_enabled", key = "floating_" .. kind, kind = "boolean" }
            extra[#extra + 1] = { widget = prefix .. "_hand", key = kind .. "_hand", kind = "scalar" }
        end
        local function take(e)
            local v = t[e.widget]
            if v == nil then return end
            if e.kind == "vector" then v = vec(v) elseif e.kind == "rotation" then v = rot(v) end
            if v ~= nil then FACTORY_DEFAULTS[e.key] = v; n = n + 1 end
        end
        for _, e in ipairs(V234.V152_RESET_MAP) do pcall(take, e) end
        for _, e in ipairs(extra) do pcall(take, e) end
        log("V152 RESETS: " .. n .. " reset baselines now point at the saved working settings")
    end
end)

-- V191: LAST input callback of the mod. While the game waits for a new keybind
-- it only REPORTS what each controller slot holds (as UEVR gave it, and as the
-- game gets it after the mod), so a press that does not register can be traced.
-- V189/V190 wrote UEVR's copy back here; on a Steam Frame no button registered
-- any more, so that is off (shared.afvr_bind_raw=true turns it on to compare).
callbacks.on_xinput_get_state(function(_retval,user_index,state)
    local g=V234.bind_guard
    if g==nil or g.open~=true or state==nil or state.Gamepad==nil then return end
    local now=os.clock()
    if now-(g.last or 0)>0.5 then return end
    local shared=_G.AbioticFactorVR_V38
    local slots=shared and shared.afvr_raw_pad
    local slot=tonumber(user_index) or 0
    local raw=type(slots)=="table" and slots[slot] or nil
    local p=state.Gamepad
    if shared and shared.afvr_bind_raw==true and type(raw)=="table" and raw.wButtons~=nil and now-(raw.at or 0)<=0.25 then
        p.wButtons=raw.wButtons;p.bLeftTrigger=raw.bLeftTrigger;p.bRightTrigger=raw.bRightTrigger
        if not g.trigger_free then
            if S.settings.vr_pointer_hand == 1 then p.bLeftTrigger=0 else p.bRightTrigger=0 end
        end
    end
    g.seen=g.seen or {}
    if g.seen_open~=g.opens then g.seen_open=g.opens;g.seen={};g.seen_lines=0 end
    local rb=type(raw)=="table" and raw.wButtons or -1
    local key=tostring(rb).."/"..tostring(p.wButtons).."/"..tostring((p.bLeftTrigger or 0)>30).."/"..tostring((p.bRightTrigger or 0)>30)
    if g.seen[slot]~=key and (g.seen_lines or 0)<40 then
        g.seen[slot]=key;g.seen_lines=(g.seen_lines or 0)+1
        log("REBIND GUARD INPUT | slot="..tostring(slot).." | from_uevr_buttons="..tostring(rb)
            .." | to_game_buttons="..tostring(p.wButtons).." | to_game_triggers="..tostring(p.bLeftTrigger).."/"..tostring(p.bRightTrigger)
            .." | trigger_free="..tostring(g.trigger_free))
    end
end)

-- V340: the two triggers as pedals. lt, rt: 0..255. Returns nil when neither is pulled (the
-- stick drives), else the forward / back travel to give the game (-32767..32767). The first
-- 8 of 255 are play; the rest is spread over the whole travel.
function V234.pedals(lt,rt)
    local function travel(v) v=tonumber(v) or 0;if v<=8 then return 0 end;return math.min(1,(v-8)/247) end
    local gas,back=travel(rt),travel(lt)
    if gas==0 and back==0 then return nil end
    return math.floor((gas-back)*32767+0.5)
end
-- V256: registered last of all (this script loads last): what the game is given this poll,
-- for the VEHICLE CHECK log line. Reads only; changes nothing.
callbacks.on_xinput_get_state(function(_retval,_user_index,state)
    local shared=_G.AbioticFactorVR_V38
    if shared==nil or shared.afvr_in_vehicle~=true or state==nil or state.Gamepad==nil then return end
    local p=state.Gamepad
    -- V266: a hand on the steering wheel steers (runtime v266); the grip buttons that hold
    -- the wheel are not passed on as buttons
    local wheel=shared.afvr_wheel
    local by_wheel=false
    if type(wheel)=="table" and os.clock()-(tonumber(wheel.at) or 0)<0.3 then
        if wheel.x~=nil then p.sThumbLX=math.max(-32767,math.min(32767,math.floor(tonumber(wheel.x) or 0)));by_wheel=true end -- V267: nil = only the grips are kept
        if (tonumber(wheel.mask) or 0)~=0 then p.wButtons=(p.wButtons or 0) & ~wheel.mask end
    end
    -- V325 ("Driving is really hard, it's like all movement is on the left stick. I want
    -- turning to be on the right stick"): in a vehicle the game steers with the LEFT stick's
    -- sideways travel, the same stick that drives forward and back. Now the RIGHT stick steers:
    -- its sideways travel is given to the game as the left stick's, the left stick's own
    -- sideways travel is dropped (forward / back stays on it), and the right stick no longer
    -- turns the view (your head does that). A hand on the steering wheel still steers first.
    if not by_wheel then p.sThumbLX=math.max(-32767,math.min(32767,math.floor(tonumber(p.sThumbRX) or 0))) end
    p.sThumbRX=0
    -- V340 ("I want left trigger to be reverse and right trigger to be gas when in a vehicle
    -- and gripping. Same functionality with sticks when not gripping"): while a hand holds the
    -- wheel the two triggers are the pedals. The game drives with the left stick's forward /
    -- back travel, so a pulled trigger is given to it as that: RIGHT = forward, LEFT = back
    -- (the game brakes first, then reverses), both = the difference. With no trigger pulled
    -- the stick still drives. The game does not get the triggers themselves meanwhile. The
    -- true triggers are read (the VR share script keeps them for every controller slot).
    if type(wheel)=="table" and wheel.held==true and os.clock()-(tonumber(wheel.at) or 0)<0.3 then
        local lt,rt=tonumber(p.bLeftTrigger) or 0,tonumber(p.bRightTrigger) or 0
        local now=os.clock()
        for _,r in pairs(shared.afvr_raw_pad or {}) do
            if type(r)=="table" and now-(tonumber(r.at) or 0)<0.5 then
                lt=math.max(lt,tonumber(r.bLeftTrigger) or 0);rt=math.max(rt,tonumber(r.bRightTrigger) or 0)
            end
        end
        local drive=V234.pedals(lt,rt)
        if drive then p.sThumbLY=drive end
        p.bLeftTrigger=0;p.bRightTrigger=0
        if drive and not V234.v340_pedals_told then
            V234.v340_pedals_told=true
            log(string.format("VEHICLE | hands on the wheel: the triggers are the pedals | LEFT trigger=%d RIGHT trigger=%d -> forward / back given to the game=%d",lt,rt,drive))
        end
    end
    if not V234.v325_drive_told then
        V234.v325_drive_told=true
        log("VEHICLE | steering is on the RIGHT stick (left stick: forward / back only); a hand on the wheel steers first")
    end
    local t=shared.afvr_pad_sent or {}
    t.lx=p.sThumbLX;t.ly=p.sThumbLY;t.lt=p.bLeftTrigger;t.rt=p.bRightTrigger;t.b=p.wButtons
    shared.afvr_pad_sent=t
end)
