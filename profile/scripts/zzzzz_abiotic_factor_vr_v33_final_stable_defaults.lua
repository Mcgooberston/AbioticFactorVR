if not pcall(require,"libs/abiotic_build") or type(rawget(_G,"AFVR_LOG_INFO"))~="function" then rawset(_G,"AFVR_LOG_INFO",function(s) uevr.params.functions.log_info(s) end) end -- V344: one log for every script (libs/abiotic_build.lua)
-- Abiotic Factor VR V3.1.1.33 - FINAL STABLE DEFAULT / RESET FREEZE
--
-- Purpose:
--   * Freeze the exact user-approved settings from the final V31/V23 test log.
--   * Make existing V23 reset buttons resolve to this final checkpoint.
--   * Add one clear FINAL reset panel.
--   * Preserve exact per-weapon profiles and the physical watch.
--
-- Performance/safety:
--   * NO pre-engine-tick callback.
--   * NO stereo callback.
--   * NO XInput callback.
--   * NO controller polling.
--   * NO UObject scans.
--   * NO render repair loop.
--   * NO automatic startup transform writes.
--   * Reset writes occur ONLY when the user presses a reset button.
--
-- This script intentionally loads after V23/V25/V27/V31 so duplicate
-- ConfigUI onUpdate reset callbacks run last and these final values win.

local TAG = "[AbioticFactorVR-V3.1.1.33-FINAL] "

local function log(msg)
    local line = TAG .. tostring(msg)
    local ok = pcall(function() AFVR_LOG_INFO(line) end)
    if not ok then print(line) end
end

local ok_configui, configui = pcall(require, "libs/configui")
if not ok_configui or configui == nil then
    log("FATAL: libs/configui unavailable; V23 remains untouched.")
    return
end

-- FINAL APPROVED CHECKPOINT.
local D = {
    hands = {
        both_location = {0.0, 0.0, 0.0},
        left_location = {-3.295, -0.500, 11.250},
        left_rotation = {161.0, -117.0, 179.0},
        right_location_delta = {0.0, 0.0, 0.0},
        -- V23 mirror => RIGHT ~= 365,-95,-181
        right_rotation_delta = {204.0, -212.0, -2.0},
    },

    weapon = {
        ranged_location = {-0.2, 0.4, 0.1},
        ranged_rotation = {0.0, -180.0, 65.0},
        melee_location = {-0.3, 0.6, -2.2},
        melee_rotation = {-67.0, 85.0, -180.0},
        hatchet_location = {-0.3, 1.4, 0.1},
        hatchet_rotation = {-67.0, 98.0, -180.0},
        laser_katana_location = {2.8, 4.7, 1.5},
        laser_katana_rotation = {-44.0, 166.0, -159.0},
    },

    hud = {
        hotbar =       {enabled=true, hand=1, loc={-2.8,7.4,-14.8}, rot={17.0,89.0,-92.0}, scale=0.049},
        body =         {enabled=true, hand=1, loc={3.1,4.1,-5.3}, rot={163.0,-93.0,87.0}, scale=0.057},
        temperature =  {enabled=true, hand=1, loc={7.3,-0.4,6.5}, rot={15.0,93.0,-91.0}, scale=0.057},
        ammo =         {enabled=true, hand=2, loc={-0.4,0.0,0.3}, rot={-7.0,86.0,102.0}, scale=0.001},

        notifications = {enabled=true, hand=1, loc={46.3,2.8,6.8}, rot={18.0,94.0,-91.0}, scale=0.059},
        recipe =        {enabled=true, hand=1, loc={31.8,-0.4,4.5}, rot={17.0,89.0,-92.0}, scale=0.045},
        quest =         {enabled=true, hand=1, loc={11.8,4.0,-4.7}, rot={17.0,89.0,-92.0}, scale=0.048},
        buffs =         {enabled=true, hand=1, loc={11.6,2.6,-3.5}, rot={15.0,88.0,-93.0}, scale=0.042},
        pinned_recipes ={enabled=true, hand=1, loc={5.7,6.2,-10.6}, rot={17.0,89.0,-92.0}, scale=0.053},
        cooking =       {enabled=false, hand=2, loc={0.0,-0.2,5.0}, rot={-5.0,85.0,78.0}, scale=0.014}, -- native head HUD only
        chat =          {enabled=true, hand=1, loc={4.0,-6.9,23.3}, rot={17.0,89.0,-92.0}, scale=0.028},
        subtitles =     {enabled=true, hand=1, loc={14.3,1.0,-3.6}, rot={18.0,85.0,-95.0}, scale=0.045},
    },

    public = {
        hud_opacity = 1.0,
        pointer_enabled = true,
        pointer_hand = 2,       -- RIGHT
        pointer_select = 1,
        hud_follows_view = true,
        hide_screen_effects = true,
        right_hand_visibility = 3,
        haptics_enabled = true,
        haptics_intensity = 0.60,
        haptic_hold_enabled = true,
        haptic_use_enabled = true,
        restore_right_a = true,
        pc_thumb_speed = 1500.0,
        experimental_gestures = false,
        gesture_reload_x = false,
    },

    reticle = {
        -- V23 current appearance.
        gameplay_circle_scale = 0.25,
        color_mode = 2,         -- GREEN
        brightness = 5.0,
        v23_max_draw_cm = 600000.0,

        -- Proven V31 in-place jbusfield wrapper. Tracking mechanism unchanged.
        v31_enabled = true,
        v31_size = 3.0,
        v31_distance_cm = 600000.0,
    },
}

-- V65 approved final HUD checkpoint from the latest test log.
D.hud.body={enabled=true, hand=1, loc={2.6,2.3,6.3}, rot={-79.0,90.0,-92.0}, scale=0.061000000685453}
D.hud.temperature={enabled=true, hand=1, loc={6.5,5.0,7.4}, rot={-81.0,90.0,-92.0}, scale=0.057000000029802}
D.hud.ammo={enabled=true, hand=2, loc={-30.3,1.1,29.9}, rot={-7.0,54.0,116.0}, scale=0.10000000149012}
D.hud.notifications={enabled=true, hand=1, loc={46.3,2.8,6.8}, rot={-93.0,94.0,-91.0}, scale=0.059}
D.hud.recipe={enabled=true, hand=1, loc={47.4,-0.4,4.5}, rot={-79.0,89.0,-92.0}, scale=0.045}
D.hud.quest={enabled=true, hand=1, loc={12.4,4.1,6.6}, rot={-78.0,90.0,-91.0}, scale=0.048}
D.hud.buffs={enabled=true, hand=1, loc={11.7,6.2,7.3}, rot={-81.0,90.0,-92.0}, scale=0.042}
D.hud.pinned_recipes={enabled=true, hand=1, loc={25.4,6.3,9.0}, rot={-76.0,89.0,-91.0}, scale=0.053}
D.hud.chat={enabled=true, hand=1, loc={-3.5,8.5,7.1}, rot={-86.0,90.0,-92.0}, scale=0.028}
D.hud.subtitles={enabled=true, hand=1, loc={14.3,1.0,-3.6}, rot={18.0,85.0,-95.0}, scale=0.045}
D.hud.hotbar={enabled=true, hand=1, loc={0.8,-11.7,4.4}, rot={-81.0,90.0,-92.0}, scale=0.049}

local function set(id, value)
    local ok, err = pcall(function() configui.setValue(id, value) end)
    if not ok then
        log("RESET WRITE FAILED | id=" .. tostring(id) .. " | " .. tostring(err))
    end
    return ok
end

local function bind(button_id, fn)
    local ok, err = pcall(function() configui.onUpdate(button_id, fn) end)
    if not ok then log("RESET BIND FAILED | id=" .. tostring(button_id) .. " | " .. tostring(err)) end
end

local function clear_live_left_overlay()
    set("afjb_v3111_live_left_enabled", false)
    set("afjb_v3111_live_left_location", {0.0,0.0,0.0})
    set("afjb_v3111_live_left_rotation", {0.0,0.0,0.0})
end

local function reset_hands_position()
    clear_live_left_overlay()
    set("afjb_v23810_both_location", D.hands.both_location)
    set("afjb_v23810_left_location", D.hands.left_location)
    set("afjb_v23810_right_location_delta", D.hands.right_location_delta)
    log("FINAL HAND POSITION: LEFT=-3.295,-0.500,11.250 | RIGHT=-3.295,+0.500,11.250")
end

local function reset_hands_rotation()
    clear_live_left_overlay()
    set("afjb_v23810_left_rotation", D.hands.left_rotation)
    set("afjb_v23810_right_rotation_delta", D.hands.right_rotation_delta)
    log("FINAL HAND ROTATION: LEFT=161,-117,179 | RIGHT mirror~=365,-95,-181")
end

local function reset_hands_all()
    reset_hands_position()
    reset_hands_rotation()
end

local function reset_weapon_families()
    local w = D.weapon
    set("afjb_v2_ranged_location", w.ranged_location)
    set("afjb_v2_ranged_rotation", w.ranged_rotation)
    set("afjb_v2_melee_location", w.melee_location)
    set("afjb_v2_melee_rotation", w.melee_rotation)
    set("afjb_v19_hatchet_location", w.hatchet_location)
    set("afjb_v19_hatchet_rotation", w.hatchet_rotation)
    set("afjb_v19_laser_katana_location", w.laser_katana_location)
    set("afjb_v19_laser_katana_rotation", w.laser_katana_rotation)
    log("FINAL WEAPON FAMILY DEFAULTS restored | exact per-weapon profiles preserved")
end

local function reset_hotbar()
    local h = D.hud.hotbar
    set("afjb_v3_wrist_hotbar", h.enabled)
    set("afjb_v22_hotbar_hand", h.hand)
    set("afjb_v3_hotbar_location", h.loc)
    set("afjb_v3_hotbar_rotation", h.rot)
    set("afjb_v3_hotbar_scale", h.scale)
end

local function reset_body()
    local h = D.hud.body
    set("afjb_v23_body_enabled", h.enabled)
    set("afjb_v23_body_hand", h.hand)
    set("afjb_v23_body_location", h.loc)
    set("afjb_v23_body_rotation", h.rot)
    set("afjb_v23_body_scale", h.scale)
end

local function reset_temperature()
    local h = D.hud.temperature
    set("afjb_v5_wrist_temperature", h.enabled)
    set("afjb_v22_temperature_hand", h.hand)
    set("afjb_v5_temperature_location", h.loc)
    set("afjb_v5_temperature_rotation", h.rot)
    set("afjb_v5_temperature_scale", h.scale)
end

local function reset_ammo()
    local h = D.hud.ammo
    set("afjb_v5_wrist_ammo", h.enabled)
    set("afjb_v22_ammo_hand", h.hand)
    set("afjb_v5_ammo_location", h.loc)
    set("afjb_v5_ammo_rotation", h.rot)
    set("afjb_v5_ammo_scale", h.scale)
end

local EXTRA = {"notifications","recipe","quest","buffs","pinned_recipes","chat","subtitles"}

local function reset_extra(kind)
    local h = D.hud[kind]
    local p = "afjb_v22_" .. kind
    set(p .. "_enabled", h.enabled)
    set(p .. "_hand", h.hand)
    set(p .. "_location", h.loc)
    set(p .. "_rotation", h.rot)
    set(p .. "_scale", h.scale)
end

local function reset_all_hud()
    reset_hotbar()
    reset_body()
    reset_temperature()
    reset_ammo()
    for _, kind in ipairs(EXTRA) do reset_extra(kind) end
    set("afjb_v19_hud_opacity", D.public.hud_opacity)
    log("FINAL WRIST HUD: current 11 secondary layers + hotbar checkpoint restored")
end

local function reset_public()
    local p = D.public
    set("afjb_v23_pointer_enabled", p.pointer_enabled)
    set("afjb_v31_pointer_hand", p.pointer_hand)
    set("afjb_v23_pointer_select", p.pointer_select)
    set("afjb_quick_hud_follows_view_v31", p.hud_follows_view)
    set("afjb_quick_hide_screen_effects", p.hide_screen_effects)
    set("afjb_v23811_right_hand_visibility", p.right_hand_visibility)
    set("afjb_v23811_haptics_enabled", p.haptics_enabled)
    set("afjb_v23811_haptics_intensity", p.haptics_intensity)
    set("afjb_v23812_haptic_hold_enabled", p.haptic_hold_enabled)
    set("afjb_v23812_haptic_use_enabled", p.haptic_use_enabled)
    set("afjb_v3_restore_a", p.restore_right_a)
    set("afjb_v3118_pc_thumb_speed", p.pc_thumb_speed)
    set("afjb_v31123_gestures_enabled", p.experimental_gestures)
    set("afjb_v31123_gesture_reload_x", p.gesture_reload_x)
    log("FINAL PUBLIC/INPUT defaults restored | gestures=false | RIGHT A repair=true")
end

local function reset_reticle()
    local r = D.reticle
    -- V23 world reticule appearance only; does not alter its tracking owner.
    set("afjb_v12_aim_laser", true)
    set("afjb_v31119_gameplay_circle_scale", r.gameplay_circle_scale)
    set("afjb_v31123_reticule_color", r.color_mode)
    set("afjb_v31123_reticule_brightness", r.brightness)
    set("afjb_v31123_reticule_distance", r.v23_max_draw_cm)

    -- V31/V33 in-place reticule wrapper.
    set("afvr_v31_reticle_enabled", r.v31_enabled)
    set("afvr_v384_reticle_size", r.v31_size)
    set("afvr_v384_reticle_distance_m", (tonumber(r.v31_distance_cm) or 600000.0) / 100.0)
    set("afvr_v31_reticle_size", r.v31_size)
    set("afvr_v383_reticle_distance_m", (tonumber(r.v31_distance_cm) or 600000.0) / 100.0)
    set("afvr_v31_reticle_distance", r.v31_distance_cm)
    log("FINAL RETICLE: green | size=3.0 | distance=600000cm (6000m) | auto ranged=OFF | non-ranged=ON | tracking unchanged")
end

local function reset_everything_final()
    reset_hands_all()
    reset_weapon_families()
    reset_all_hud()
    reset_public()
    reset_reticle()
    log("FINAL RESET ALL COMPLETE | exact weapon profiles preserved | watch untouched | no continuous work added")
end

-- V37.8: reset buttons are hosted on the consolidated companion page.

-- V33 panel.
bind("afvr_v33_reset_hands", reset_hands_all)
bind("afvr_v33_reset_weapons", reset_weapon_families)
bind("afvr_v33_reset_hud", reset_all_hud)
bind("afvr_v33_reset_reticle", reset_reticle)
bind("afvr_v33_reset_public", reset_public)
bind("afvr_v33_reset_all", reset_everything_final)

-- Existing V23 public/advanced reset buttons: V23's callback executes first,
-- then this later-loaded callback restores the final checkpoint last.
bind("afjb_quick_restore_hands", reset_hands_all)
bind("afjb_quick_fix_hud", reset_all_hud)
bind("afjb_quick_reset_public", function()
    reset_public()
    reset_reticle()
end)
bind("afjb_quick_restore_all", reset_everything_final)
bind("afjb_reset", reset_everything_final)
bind("afjb_v23_reset_all", function()
    reset_all_hud()
    reset_public()
    reset_reticle()
end)

-- Existing individual hand resets.
bind("afjb_v20_reset_both_location", function() set("afjb_v23810_both_location", D.hands.both_location) end)
bind("afjb_v20_reset_left_location", function()
    clear_live_left_overlay()
    set("afjb_v23810_left_location", D.hands.left_location)
end)
bind("afjb_v20_reset_left_rotation", function()
    clear_live_left_overlay()
    set("afjb_v23810_left_rotation", D.hands.left_rotation)
end)
bind("afjb_v20_reset_right_location_delta", function() set("afjb_v23810_right_location_delta", D.hands.right_location_delta) end)
bind("afjb_v20_reset_right_rotation_delta", function() set("afjb_v23810_right_rotation_delta", D.hands.right_rotation_delta) end)

-- Existing weapon-family reset buttons.
bind("afjb_v20_reset_ranged_location", function() set("afjb_v2_ranged_location", D.weapon.ranged_location) end)
bind("afjb_v20_reset_ranged_rotation", function() set("afjb_v2_ranged_rotation", D.weapon.ranged_rotation) end)
bind("afjb_v20_reset_melee_location", function() set("afjb_v2_melee_location", D.weapon.melee_location) end)
bind("afjb_v20_reset_melee_rotation", function() set("afjb_v2_melee_rotation", D.weapon.melee_rotation) end)
bind("afjb_v20_reset_hatchet_location", function() set("afjb_v19_hatchet_location", D.weapon.hatchet_location) end)
bind("afjb_v20_reset_hatchet_rotation", function() set("afjb_v19_hatchet_rotation", D.weapon.hatchet_rotation) end)
bind("afjb_v20_reset_laser_katana_location", function() set("afjb_v19_laser_katana_location", D.weapon.laser_katana_location) end)
bind("afjb_v20_reset_laser_katana_rotation", function() set("afjb_v19_laser_katana_rotation", D.weapon.laser_katana_rotation) end)

-- Existing main HUD reset buttons.
bind("afjb_v3115_reset_hotbar_group", reset_hotbar)
bind("afjb_v23_reset_body", reset_body)
bind("afjb_v3115_reset_temperature_group", reset_temperature)
bind("afjb_v19_reset_ammo", reset_ammo)

bind("afjb_v20_reset_wrist_hotbar", function() set("afjb_v3_wrist_hotbar", D.hud.hotbar.enabled) end)
bind("afjb_v22_reset_hotbar_hand", function() set("afjb_v22_hotbar_hand", D.hud.hotbar.hand) end)
bind("afjb_v20_reset_hotbar_location", function() set("afjb_v3_hotbar_location", D.hud.hotbar.loc) end)
bind("afjb_v20_reset_hotbar_rotation", function() set("afjb_v3_hotbar_rotation", D.hud.hotbar.rot) end)
bind("afjb_v20_reset_hotbar_scale", function() set("afjb_v3_hotbar_scale", D.hud.hotbar.scale) end)

bind("afjb_v20_reset_wrist_temperature", function() set("afjb_v5_wrist_temperature", D.hud.temperature.enabled) end)
bind("afjb_v22_reset_temperature_hand", function() set("afjb_v22_temperature_hand", D.hud.temperature.hand) end)
bind("afjb_v20_reset_temperature_location", function() set("afjb_v5_temperature_location", D.hud.temperature.loc) end)
bind("afjb_v20_reset_temperature_rotation", function() set("afjb_v5_temperature_rotation", D.hud.temperature.rot) end)
bind("afjb_v20_reset_temperature_scale", function() set("afjb_v5_temperature_scale", D.hud.temperature.scale) end)

bind("afjb_v20_reset_wrist_ammo", function() set("afjb_v5_wrist_ammo", D.hud.ammo.enabled) end)
bind("afjb_v22_reset_ammo_hand", function() set("afjb_v22_ammo_hand", D.hud.ammo.hand) end)
bind("afjb_v20_reset_ammo_location", function() set("afjb_v5_ammo_location", D.hud.ammo.loc) end)
bind("afjb_v20_reset_ammo_rotation", function() set("afjb_v5_ammo_rotation", D.hud.ammo.rot) end)
bind("afjb_v20_reset_ammo_scale", function() set("afjb_v5_ammo_scale", D.hud.ammo.scale) end)

-- Body individual reset is represented by its complete group in V23.
-- Extra HUD generic reset IDs.
for _, kind in ipairs(EXTRA) do
    local k = kind
    local h = D.hud[k]
    local p = "afjb_v22_" .. k
    bind(p .. "_reset_enabled", function() set(p .. "_enabled", h.enabled) end)
    bind(p .. "_reset_hand", function() set(p .. "_hand", h.hand) end)
    bind(p .. "_reset_location", function() set(p .. "_location", h.loc) end)
    bind(p .. "_reset_rotation", function() set(p .. "_rotation", h.rot) end)
    bind(p .. "_reset_scale", function() set(p .. "_scale", h.scale) end)
    bind(p .. "_reset_group", function() reset_extra(k) end)
end

-- Existing visual/input resets.
bind("afjb_v20_reset_hud_opacity", function() set("afjb_v19_hud_opacity", D.public.hud_opacity) end)
bind("afjb_v20_reset_restore_a", function() set("afjb_v3_restore_a", D.public.restore_right_a) end)
bind("afjb_v20_reset_show_right_hand", function() set("afjb_v23811_right_hand_visibility", D.public.right_hand_visibility) end)
bind("afjb_v31119_reset_gameplay_circle_scale", function() set("afjb_v31119_gameplay_circle_scale", D.reticle.gameplay_circle_scale) end)
bind("afjb_v31123_reset_reticule_color", function() set("afjb_v31123_reticule_color", D.reticle.color_mode) end)
bind("afvr_v31_reticle_reset", reset_reticle)

log("Loaded FINAL V33 reset/default freeze.")
log("RUNTIME OWNERSHIP: reset callbacks only | startup transform writes=0 | engine_tick_callbacks=0 | controller polls=0.")
log("FINAL CHECKPOINT: hands + weapon families + wrist HUD + input + reticle saved as reset defaults; exact weapon profiles/watch preserved.")
