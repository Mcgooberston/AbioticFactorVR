if not pcall(require,"libs/abiotic_build") or type(rawget(_G,"AFVR_LOG_INFO"))~="function" then rawset(_G,"AFVR_LOG_INFO",function(s) uevr.params.functions.log_info(s) end) end -- V344: one log for every script (libs/abiotic_build.lua)
-- Abiotic Factor VR V3.1.1.35.3 - SAFE UI POINTER BRIDGE / V38.2 RETAINED IDLE BACKOFF
--
-- Regression fix for V35.
--
-- V35 became an authoritative menu owner and could keep the native cursor/menu
-- state alive after gameplay resumed. That caused:
--   * RIGHT-controller turning/hand feel regression
--   * hotbar/radial wheel blinking
--   * menu pointer remaining visible in gameplay
--   * V23 gameplay reticle remaining hidden
--
-- V35.1 is NOT a menu owner.
--
-- Rules:
--   * Abiotic/V23 alone decide when a menu/PC is open or closed.
--   * V35.1 NEVER writes bShowMouseCursor.
--   * V35.1 NEVER writes look/thumbstick/controller input.
--   * V35.1 NEVER enables/disables vrMouse.
--   * V35.1 NEVER performs controller tracking queries.
--   * If the native game cursor is ALREADY visible, it only asks the existing
--     uevrlib viewport pointer to refresh its projected position.
--   * Cursor hidden => absolutely no pointer work.
--
-- Result:
--   Inventory keeps the good RIGHT-controller pointer feel, while gameplay,
--   hotbar wheel, turning, hands and V23 gameplay reticle return to V23 control.

local TAG = "[AbioticFactorVR-V3.1.1.35.4-SafeUI] "

local function log(msg)
    local line = TAG .. tostring(msg)
    local ok = pcall(function() AFVR_LOG_INFO(line) end)
    if not ok then print(line) end
end

local ok_mouse, vrMouse = pcall(require, "libs/mouse")
if not ok_mouse or vrMouse == nil then
    log("FATAL: libs/mouse unavailable; V23 remains sole pointer owner.")
    return
end

local api = uevr.api
local callbacks = uevr.sdk.callbacks

local S = {
    cursor_was_visible = false,
    menu_sessions = 0,
    refresh_frames = 0,
    refresh_failures = 0,
    heartbeat_elapsed = 0.0,
    hidden_poll_elapsed = 0.0,
    hidden_poll_skips = 0,
    visible_without_pointer_session = 0,
}

local function valid(obj)
    return obj ~= nil
end

local function get_pc()
    local pc = nil
    pcall(function() pc = api:get_player_controller(0) end)
    return pc
end

local function cursor_visible(pc)
    if not valid(pc) then return false end
    local visible = false
    pcall(function() visible = pc.bShowMouseCursor == true end)
    return visible
end

local function v23_pointer_session_active()
    local core = _G.AbioticFactorVR_Core
    if type(core) ~= "table" or type(core.is_menu_pointer_active) ~= "function" then return false end
    local ok, active = pcall(core.is_menu_pointer_active)
    return ok and active == true
end

callbacks.on_pre_engine_tick(function(_engine, delta)
    delta = tonumber(delta) or 0.0
    if delta <= 0.0 then return end
    S.heartbeat_elapsed = S.heartbeat_elapsed + delta

    -- V38.2 retained: while the cursor is known hidden, only ask the player controller
    -- 20 times/second. A visible menu still receives a refresh every frame.
    if not S.cursor_was_visible then
        S.hidden_poll_elapsed=S.hidden_poll_elapsed+delta
        if S.hidden_poll_elapsed<0.10 then S.hidden_poll_skips=S.hidden_poll_skips+1;return end
        S.hidden_poll_elapsed=0.0
    end
    local pc = get_pc()
    local visible = cursor_visible(pc)

    local pointer_session = visible and v23_pointer_session_active()
    if visible and pointer_session then
        if not S.cursor_was_visible then
            S.cursor_was_visible = true
            S.menu_sessions = S.menu_sessions + 1
            log("MENU BRIDGE ACTIVE | native cursor already visible | ownership=V23")
        end

        -- Important: direct projection refresh only.
        -- No enable(), no cursor flag writes, no hand/controller mutations.
        local ok = pcall(function()
            -- libs/mouse already updates each engine tick while enabled.
            -- This legacy bridge must not issue a second projection/cursor
            -- write in that same tick during a drag.
            if vrMouse.isEnabled()~=true then vrMouse.updateMousePosition() end
        end)
        if ok then
            S.refresh_frames = S.refresh_frames + 1
        else
            S.refresh_failures = S.refresh_failures + 1
        end
    else
        if visible and not pointer_session then S.visible_without_pointer_session = S.visible_without_pointer_session + 1 end
        if S.cursor_was_visible then
            S.cursor_was_visible = false
            log("MENU BRIDGE INACTIVE | V23 pointer session ended | gameplay untouched")
        end
    end

    if S.heartbeat_elapsed >= 60.0 then
        S.heartbeat_elapsed = 0.0
        log("HEARTBEAT"
            .. " | native_cursor_visible=" .. tostring(visible)
            .. " | menu_sessions=" .. tostring(S.menu_sessions)
            .. " | refresh_frames=" .. tostring(S.refresh_frames)
            .. " | refresh_failures=" .. tostring(S.refresh_failures)
            .. " | visible_without_pointer_session=" .. tostring(S.visible_without_pointer_session)
            .. " | hidden_poll_skips=" .. tostring(S.hidden_poll_skips)
            .. " | cursor_flag_writes=0"
            .. " | vrmouse_enable_writes=0"
            .. " | controller_queries=0"
            .. " | thumbstick_writes=0")
    end
end)

log("Loaded Safe UI Pointer Bridge V35.4 / V38.8 strict menu-session gate.")
log("POLICY: V23 owns menu state + PC + turning; V35.4 refreshes projection only while BOTH the native cursor and V23 menu-pointer session are active; gameplay vrMouse work=0.")
