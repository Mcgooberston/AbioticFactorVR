if not pcall(require,"libs/abiotic_build") or type(rawget(_G,"AFVR_LOG_INFO"))~="function" then rawset(_G,"AFVR_LOG_INFO",function(s) uevr.params.functions.log_info(s) end) end -- V344: one log for every script (libs/abiotic_build.lua)
-- V199: Valve Index trackpad buttons (see libs/abiotic_index_buttons.lua).
-- Public Page switch: "Valve Index: trackpad buttons" (shared.afvr_index_buttons).
local ok_lib,IB=pcall(require,"libs/abiotic_index_buttons")
if not ok_lib then print("[AbioticFactorVR-V199] index buttons lib missing: "..tostring(IB));return end
local vr=uevr.params.vr
-- V308: through UEVR's own log call (print alone never reached log.txt, so which controllers
-- the headset reports - what the hand poses go by - could not be seen in a log)
local function log(t)
    local s="[AbioticFactorVR-V199] "..tostring(t)
    local ok=pcall(function() AFVR_LOG_INFO(s) end)
    if not ok then print(s) end
end
local handles={}
local function handle(name)
    local h=handles[name]
    if h==nil then h=vr.get_action_handle("/actions/default/in/"..name);handles[name]=h end
    return h
end
local function source(hand) if hand=='L' then return vr.get_left_joystick_source() end return vr.get_right_joystick_source() end
local configui=nil
pcall(function() configui=require("libs/configui") end)
local buttons=IB.new({
    ask=function() uevr.api:dispatch_custom_event("AFVR199_PROFILE","") end,
    enabled=function() local s=_G.AbioticFactorVR_V38;return not (s and s.afvr_index_buttons==false) end,
    active=function(name,hand) return vr.is_action_active(handle(name),source(hand)) end,
    buzz=function(hand) vr.trigger_haptic_vibration(0.0,0.05,1.0,1000.0,source(hand)) end,
    log=log,
    status=function(text)
        local s=_G.AbioticFactorVR_V38;if s then s.afvr_controllers_text=text end
        if configui and configui.setLabel then pcall(configui.setLabel,"afvr_v199_ctrl_status",text) end
    end})
_G.AbioticFactorVR_V38=_G.AbioticFactorVR_V38 or {}
_G.AbioticFactorVR_V38.afvr_index=buttons
uevr.sdk.callbacks.on_lua_event(function(name,data)
    if name=="AFVR199_PROFILE" then pcall(buttons.reply,buttons,data) end
end)
uevr.sdk.callbacks.on_pre_engine_tick(function() pcall(buttons.poll,buttons,os.clock()) end)
uevr.sdk.callbacks.on_xinput_get_state(function(retval,user_index,state)
    if state==nil then return end
    pcall(buttons.xinput,buttons,state.Gamepad)
end)
log("loaded | asks the plugin which controllers are in your hands")
