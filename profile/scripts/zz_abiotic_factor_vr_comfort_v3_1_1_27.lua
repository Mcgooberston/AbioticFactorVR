if not pcall(require,"libs/abiotic_build") or type(rawget(_G,"AFVR_LOG_INFO"))~="function" then rawset(_G,"AFVR_LOG_INFO",function(s) uevr.params.functions.log_info(s) end) end -- V344: one log for every script (libs/abiotic_build.lua)
-- Abiotic Factor VR V3.1.1.38.7 - WEAPON-SWITCH-SAFE WORLD RETICULE OWNER
--
-- One gameplay reticle owner only. Uses uevrlib's documented reticule lifecycle:
-- create if absent, update on pre-engine tick, RIGHT_CONTROLLER target method.
-- UI distance is METERS; Unreal/uevrlib receives centimeters.
-- Native W_HUD_Crosshair remains available to V23 only as the menu pointer.

local TAG = "[AbioticFactorVR-V3.1.1.38.13-ReticleSingletonSafe] "
local function log(msg)
    local line=TAG..tostring(msg)
    local ok=pcall(function() AFVR_LOG_INFO(line) end)
    if not ok then print(line) end
end

local ok_configui,configui=pcall(require,"libs/configui")
local ok_reticule,reticule=pcall(require,"libs/reticule")
local ok_utils,uevrUtils=pcall(require,"libs/uevr_utils")
local ok_controllers,controllers=pcall(require,"libs/controllers")
if not ok_configui or not ok_reticule or not ok_utils or not ok_controllers or configui==nil or reticule==nil or uevrUtils==nil or controllers==nil then
    log("FATAL: required configui/reticule/uevr_utils module unavailable")
    return
end

local CFG={enabled=true,size=3.0,distance_m=6000.0}
local S={create_elapsed=1.0,heartbeat_elapsed=0.0,creates=0,create_failures=0,updates=0,update_failures=0,hidden=nil,last_force_hide=false,styled_component=nil,
    hidden_track_elapsed=0.0,hidden_tracking_updates=0,context_transitions=0,restore_updates=0,last_context_hide=nil,
    last_held_key=nil,switch_refresh_frames=0,switch_refreshes=0,watchdog_elapsed=0.0,watchdog_bad=0,watchdog_resets=0,last_ray_error_deg=0.0}
local SHARED=_G.AbioticFactorVR_V38
if type(SHARED)~="table" then SHARED={};_G.AbioticFactorVR_V38=SHARED end
local callbacks=uevr.sdk.callbacks
-- V308: UEVR runs this folder's scripts with the MOST z's first (seen in its log: the order is
-- the file names upper-cased, where "Z" sorts before "_"), so this script - two z's - is the
-- LAST to load, and a controller callback made here is the last one of the mod. It keeps what
-- the game is finally given, per controller slot, for the buttons check
-- (libs/abiotic_input_reach.lua). V307 had this in the index script, which loads sixth.
callbacks.on_xinput_get_state(function(_retval,user_index,state)
    if state==nil then return end
    local pad=state.Gamepad
    if pad==nil then return end
    local final=SHARED.afvr_final_pad
    if not final then final={};SHARED.afvr_final_pad=final end
    final[tonumber(user_index) or 0]=pad.wButtons
end)
local api=uevr.api

local function bind(id,fn) pcall(function() configui.onCreateOrUpdate(id,fn) end) end
local function set_hidden(v,force)
    v=v==true
    -- reticule.update()/target refresh can internally revive visibility without
    -- updating our Lua cache. Hidden contexts therefore reassert every frame;
    -- visible contexts keep the cheap cached transition behavior.
    if not force and not v and S.hidden==v then return end
    local ok=pcall(function() reticule.setHidden(v) end)
    if ok then S.hidden=v end
end
local function cursor_visible()
    local pc=nil;pcall(function() pc=api:get_player_controller(0) end)
    if pc==nil then return false end
    local v=false;pcall(function() v=pc.bShowMouseCursor==true end);return v
end
local function hide_for_context()
    local category=tostring(SHARED.held_category or "none")
    local asset=SHARED.held_asset
    local mode=1
    if asset~=nil and type(SHARED.reticleMode)=="function" then
        local ok,v=pcall(SHARED.reticleMode,asset,category)
        if ok then mode=math.max(1,math.min(3,tonumber(v) or 1)) end
    end
    if mode==2 then return false,"force_show" end
    if mode==3 then return true,"force_hide" end
    -- User default: reticle is useful for melee, tools and held items, but ranged weapons
    -- use their physical barrel/laser/sights.
    -- V337 ("make the reticle we built turn off when you have nothing in your hands at all"):
    -- with nothing held there is nothing to aim; the pointing finger shows what is used.
    if category=="none" or category=="nil" or category=="" then return true,"auto_empty_off" end
    return category=="ranged",category=="ranged" and "auto_ranged_off" or "auto_context_on"
end

local function apply_options()
    pcall(function()
        if reticule.ReticuleTargetMethod~=nil and reticule.ReticuleTargetMethod.RIGHT_CONTROLLER~=nil then
            reticule.setTargetMethod(reticule.ReticuleTargetMethod.RIGHT_CONTROLLER)
        end
        reticule.setDistance(math.max(100.0,CFG.distance_m*100.0))
        reticule.setScale(CFG.size)
    end)
end
local function held_key()
    return tostring(SHARED.held_category or "none") .. "|" .. tostring(SHARED.held_asset or "none")
end

local function ray_error_deg(component)
    if component==nil or controllers.getControllerLocation==nil or controllers.getControllerDirection==nil then return nil end
    local o,d,p=nil,nil,nil
    pcall(function() o=controllers.getControllerLocation(Handed.Right) end)
    pcall(function() d=controllers.getControllerDirection(Handed.Right) end)
    pcall(function() p=component:K2_GetComponentLocation() end)
    if o==nil or d==nil or p==nil then return nil end
    local vx=(p.X or 0)-(o.X or 0);local vy=(p.Y or 0)-(o.Y or 0);local vz=(p.Z or 0)-(o.Z or 0)
    local vl=math.sqrt(vx*vx+vy*vy+vz*vz);local dl=math.sqrt((d.X or 0)^2+(d.Y or 0)^2+(d.Z or 0)^2)
    if vl<1.0 or dl<0.001 then return nil end
    local dot=(vx*(d.X or 0)+vy*(d.Y or 0)+vz*(d.Z or 0))/(vl*dl)
    dot=math.max(-1.0,math.min(1.0,dot))
    return math.deg(math.acos(dot))
end

local function style_component()
    local c=nil;pcall(function() c=reticule.getComponent() end)
    if c==nil or c==S.styled_component then return end
    S.styled_component=c
    pcall(function()
        c:SetCastShadow(false)
        c:SetRenderInMainPass(true)
        c.BoundsScale=20
        local base=uevrUtils.find_required_object("Material /Engine/EngineMaterials/EmissiveMeshMaterial.EmissiveMeshMaterial")
        if base~=nil then
            c:SetMaterial(0,base)
            local d=c:CreateDynamicMaterialInstance(0,base,"AbioticVR_TealReticle")
            if d~=nil then
                -- V292: the game's own crosshair colour (W_HUD_Crosshair CenterDot, FModel: linear
                -- 0.445, 0.947, 1.0 = #B2F9FF), asked: "teal ... the same color as the in game one for
                -- ranged weapons". x1.6: bright enough to read, not so bright that it turns white.
                -- (Was pure green 0,8,0.)
                local green=uevrUtils.color_from_rgba(0.445*1.6,0.947*1.6,1.0*1.6,1.0)
                d:SetVectorParameterValue("Color",green)
                d:SetVectorParameterValue("BaseColor",green)
                d:SetVectorParameterValue("EmissiveColor",green)
                d:SetVectorParameterValue("TintColorAndOpacity",green)
                pcall(function() d:SetScalarParameterValue("EmissiveStrength",20.0) end)
            end
        end
    end)
end
local function ensure_created()
    local component=nil
    pcall(function() component=reticule.getComponent() end)
    local exists=uevrUtils.getValid(component)~=nil
    if exists then style_component();return true end
    -- A stale Lua singleton after travel must not block recreation.
    pcall(function() reticule.reset() end)
    -- create() is a no-op while hidden, so unhide immediately before creation.
    pcall(function() reticule.setHidden(false) end);S.hidden=false
    apply_options()
    local ok,res=pcall(function() return reticule.createFromMesh("DEFAULT",{scale={0.008,0.008,0.008}}) end)
    local now=false;pcall(function() now=reticule.exists()==true end)
    if ok and now then
        S.creates=S.creates+1;S.styled_component=nil;style_component()
        log("WORLD RETICLE CREATED | backend=official_jbusfield | target=RIGHT_CONTROLLER | distance="..string.format("%.0fm",CFG.distance_m).." | size="..string.format("%.2f",CFG.size)
            .." | held="..tostring(SHARED.held_category or "none"))
        return true
    end
    S.create_failures=S.create_failures+1
    if S.create_failures<=3 or S.create_failures%10==0 then log("WORLD RETICLE CREATE FAILED | count="..tostring(S.create_failures).." | result="..tostring(res)) end
    return false
end

local function force_backend_refresh(reason,recreate)
    -- V38.13 SINGLETON SAFETY: jbusfield reticule.reset() clears the Lua owner but
    -- does not reliably destroy the existing world component in this title. Recreating
    -- after a chest/menu transition therefore leaves the old dot floating in the world.
    -- Never recreate a still-valid component. Refresh its target backend in-place.
    local component=nil
    pcall(function() component=reticule.getComponent() end)
    if uevrUtils.getValid(component)==nil then
        S.styled_component=nil;S.hidden=nil;S.create_elapsed=1.0
        ensure_created()
    elseif recreate then
        S.watchdog_resets=S.watchdog_resets+1
        -- A tiny reversible distance write exercises the same backend path that the
        -- user's manual distance adjustment used to repair stale targeting, but does
        -- not allocate a second reticle component.
        pcall(function() reticule.setDistance(math.max(100.0,CFG.distance_m*100.0+1.0)) end)
    end
    apply_options()
    local ok=pcall(function() reticule.update(nil,nil,CFG.distance_m*100.0,{CFG.size,CFG.size,CFG.size},nil,true) end)
    if ok then S.updates=S.updates+1 else S.update_failures=S.update_failures+1 end
    if reason~=nil then
        S.switch_refreshes=S.switch_refreshes+1
        log("RETICLE BACKEND REFRESH | reason="..tostring(reason).." | recreate="..tostring(recreate==true)
            .." | held="..tostring(SHARED.held_category or "none"))
    end
    return ok
end

bind("afvr_v31_reticle_enabled",function(v) CFG.enabled=v~=false end)
bind("afvr_v384_reticle_size",function(v) CFG.size=math.max(0.25,math.min(8.0,tonumber(v) or 3.0));apply_options() end)
bind("afvr_v384_reticle_distance_m",function(v) CFG.distance_m=math.max(1.0,math.min(10000.0,tonumber(v) or 6000.0));apply_options() end)

-- Legacy centimeter ID is accepted only as compatibility input; it is no longer shown.
bind("afvr_v31_reticle_distance",function(v)
    local n=tonumber(v)
    -- Compatibility only for the historical 600000 cm reset checkpoint.
    if n~=nil and math.abs(n-600000.0)<1.0 then CFG.distance_m=6000.0;apply_options() end
end)
pcall(function() configui.onUpdate("afvr_v31_reticle_reset",function()
    configui.setValue("afvr_v384_reticle_size",3.0)
    configui.setValue("afvr_v384_reticle_distance_m",6000.0)
end) end)

-- V38.28.2 one-time old-default migration. ConfigUI persists the slider value;
-- users carrying the former 4.0 factory value are moved to the new 3.0 default.
-- Any other custom value is preserved.
pcall(function()
    if configui.getValue~=nil then
        local current=tonumber(configui.getValue("afvr_v384_reticle_size"))
        if current~=nil and math.abs(current-4.0)<0.0001 then
            configui.setValue("afvr_v384_reticle_size",3.0)
            CFG.size=3.0
            log("RETICLE DEFAULT MIGRATION V38.28.2 | old=4.0 | new=3.0")
        end
    end
end)

apply_options()
callbacks.on_pre_engine_tick(function(_engine,delta)
    delta=tonumber(delta) or 0.0
    S.create_elapsed=S.create_elapsed+delta
    S.heartbeat_elapsed=S.heartbeat_elapsed+delta
    S.hidden_track_elapsed=S.hidden_track_elapsed+delta
    S.watchdog_elapsed=S.watchdog_elapsed+delta
    local context_hide,context_reason=hide_for_context()
    local hide=(not CFG.enabled) or cursor_visible() or context_hide
    local hk=held_key()
    local weapon_transition=(S.last_held_key~=nil and S.last_held_key~=hk)
    if S.last_held_key==nil then S.last_held_key=hk end
    if weapon_transition then
        S.last_held_key=hk
        S.switch_refresh_frames=6
        -- This deliberately runs the same option setters that revive the reticle
        -- when the user changes distance, then forces an immediate live pose update.
        force_backend_refresh("weapon_switch",false)
    end
    local transitioned=(S.last_context_hide~=nil and S.last_context_hide~=hide)
    if S.last_context_hide==nil or transitioned then
        if S.last_context_hide~=nil then S.context_transitions=S.context_transitions+1 end
        S.last_context_hide=hide
        -- Reassert the controller target/options whenever ownership changes.
        apply_options()
    end
    if not hide and S.create_elapsed>=1.0 then S.create_elapsed=0.0;ensure_created() end

    local component=nil;pcall(function() component=reticule.getComponent() end)
    local exists=uevrUtils.getValid(component)~=nil
    if exists then
        if S.switch_refresh_frames>0 then
            S.switch_refresh_frames=S.switch_refresh_frames-1
            apply_options()
            local rok=pcall(function() reticule.update(nil,nil,CFG.distance_m*100.0,{CFG.size,CFG.size,CFG.size},nil,true) end)
            if rok then S.updates=S.updates+1 else S.update_failures=S.update_failures+1 end
        end
        -- Never park the reticle transform when it is hidden for a ranged weapon
        -- or menu. Keep it warm at 20 Hz while context-hidden (unless the reticle is globally disabled), then update immediately
        -- BEFORE unhiding so the first visible frame is at the live RIGHT pose.
        local should_update=(not hide) or transitioned or (CFG.enabled and S.hidden_track_elapsed>=0.05)
        if should_update then
            S.hidden_track_elapsed=0.0
            local ok=pcall(function() reticule.update(nil,nil,CFG.distance_m*100.0,{CFG.size,CFG.size,CFG.size},nil,true) end)
            if ok then
                S.updates=S.updates+1
                if hide then S.hidden_tracking_updates=S.hidden_tracking_updates+1 end
                if transitioned and not hide then S.restore_updates=S.restore_updates+1 end
            else
                S.update_failures=S.update_failures+1
            end
        end
    end
    if exists and not hide and S.watchdog_elapsed>=0.10 then
        S.watchdog_elapsed=0.0
        local err=ray_error_deg(component)
        if err~=nil then
            S.last_ray_error_deg=err
            if err>12.0 then S.watchdog_bad=S.watchdog_bad+1 else S.watchdog_bad=0 end
            if S.watchdog_bad>=2 then
                -- If the world dot is no longer on the RIGHT-controller ray, the
                -- reticule backend has stale target state. One event-driven recreate
                -- is cheaper and safer than leaving a frozen dot in the world.
                force_backend_refresh("ray_watchdog_"..string.format("%.1fdeg",err),true)
                S.watchdog_bad=0
                component=nil;pcall(function() component=reticule.getComponent() end)
                exists=uevrUtils.getValid(component)~=nil
            end
        end
    end

    -- Visibility is applied after transform refresh. This prevents the old
    -- ranged->melee stale/frozen world position and guarantees immediate restore.
    set_hidden(hide,hide==true)
    if transitioned and not hide then
        pcall(function() reticule.setHidden(false) end);S.hidden=false
    end

    if S.heartbeat_elapsed>=10.0 then
        S.heartbeat_elapsed=0.0
        local component=nil;pcall(function() component=reticule.getComponent() end)
        log("HEARTBEAT | component_valid="..tostring(uevrUtils.getValid(component)~=nil)
            .." | hidden="..tostring(S.hidden==true)
            .." | creates="..tostring(S.creates)
            .." | create_failures="..tostring(S.create_failures)
            .." | updates="..tostring(S.updates)
            .." | update_failures="..tostring(S.update_failures)
            .." | distance_m="..string.format("%.1f",CFG.distance_m)
            .." | distance_cm="..string.format("%.0f",CFG.distance_m*100.0)
            .." | size="..string.format("%.2f",CFG.size)
            .." | held="..tostring(SHARED.held_category or "none")
            .." | context="..tostring(context_reason)
            .." | context_transitions="..tostring(S.context_transitions)
            .." | hidden_tracking_updates="..tostring(S.hidden_tracking_updates)
            .." | restore_updates="..tostring(S.restore_updates)
            .." | switch_refreshes="..tostring(S.switch_refreshes)
            .." | switch_refresh_frames="..tostring(S.switch_refresh_frames)
            .." | ray_error_deg="..string.format("%.1f",S.last_ray_error_deg or 0.0)
            .." | watchdog_resets="..tostring(S.watchdog_resets))
    end
end)

log("RETICLE OWNER V38.28.2 HOTFIX: singleton-safe official jbusfield world reticule | RIGHT controller | default size=3.0 | default=6000 meters | AUTO: ranged OFF, everything else ON | hidden reticle stays warm at 20Hz; every weapon switch replays the distance/target backend refresh; visible ray watchdog recreates only on proven stale alignment")
