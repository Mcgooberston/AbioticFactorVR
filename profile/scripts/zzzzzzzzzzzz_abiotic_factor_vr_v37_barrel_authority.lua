-- Abiotic Factor VR V3.1.1.38.2 - EVENT-DRIVEN PER-WEAPON FX + POSE RELAY
--
-- V37.4 uses the structural 224607 bridge, so the actual V23 visible weapon
-- proxy can finally be resolved on a fire edge. Laser/beam/muzzle FX are then
-- moved visually to that proxy without changing projectile/gameplay authority.
--
-- PERFORMANCE
-- * no pre-engine-tick callback
-- * no periodic weapon scan
-- * no global UObject / Actor / SceneComponent scan
-- * one bounded local-pawn source lookup on trigger press
-- * max four source AttachChildren passes during early trigger polls
-- * source tree capped at 64 nodes per pass
--
-- MUZZLE ORIGIN
-- * if the gameplay effect's authored socket exists on the visible proxy, keep it
--   exactly (socket + relative transform)
-- * otherwise, if the visible proxy has an authored muzzle/barrel socket, attach
--   there and zero ONLY the positional offset; authored FX rotation/scale remain
-- * otherwise preserve the original root-relative transform as fallback

local TAG="[AbioticFactorVR-V38.29.75-BarrelFXAuthority] "
local function log(m)
    local s=TAG..tostring(m)
    local ok=pcall(function() uevr.params.functions.log_info(s) end)
    if not ok then print(s) end
end

local ok_utils,uevrUtils=pcall(require,"libs/uevr_utils")
local ok_bridge,bridge=pcall(require,"libs/afvr_v37_weapon_bridge")
if not ok_utils or not ok_bridge or uevrUtils==nil or bridge==nil then log("FATAL: bridge/uevrlib unavailable");return end

local barrel_rotation=require("libs/abiotic_barrel_rotation").new(uevrUtils)
-- V96: keeps the visible gun in step with the game's reload / fire animation
-- for as long as the game really plays it (libs/abiotic_pose_follow).
local ok_follow,pose_follow_lib=pcall(require,"libs/abiotic_pose_follow")
local follow=nil
local api=uevr.api
local callbacks=uevr.sdk.callbacks
local SHARED=_G.AbioticFactorVR_V38
if type(SHARED)~="table" then SHARED={};_G.AbioticFactorVR_V38=SHARED end
local function behavior(asset)
    if type(SHARED.getBehaviorProfile)=="function" then
        local ok,v=pcall(SHARED.getBehaviorProfile,asset,"ranged");if ok and type(v)=="table" then return v end
    end
    return nil
end
local function fire_haptic(asset)
    if uevrUtils.triggerHapticVibration==nil or SHARED.combat_haptics_enabled==false then return end
    local p=behavior(asset);local scale=(p and tonumber(p.haptic_scale)) or 1.0
    scale=scale*math.max(.10,math.min(1.50,tonumber(SHARED.combat_haptics_intensity) or 1.0))
    local l=string.lower(tostring(asset or ""));local amp=.32;local dur=.028;local freq=320
    if string.find(l,"shotgun",1,true) then amp=.62;dur=.055;freq=190
    elseif string.find(l,"magnum",1,true) or string.find(l,"revolver",1,true) then amp=.50;dur=.045;freq=220
    elseif string.find(l,"rifle",1,true) then amp=.40;dur=.036;freq=260
    elseif string.find(l,"smg",1,true) then amp=.26;dur=.022;freq=360
    elseif string.find(l,"laser",1,true) then amp=.22;dur=.020;freq=440
    elseif string.find(l,"pistol",1,true) then amp=.33;dur=.030;freq=330 end
    pcall(function() uevrUtils.triggerHapticVibration(Handed.Right,0,dur,freq,math.max(.02,math.min(1.0,amp*scale))) end)
end
local S={
    actor_component_class=nil,trigger_down=false,trigger_poll=0,burst_stage=0,reload_down=false,
    source=nil,proxy=nil,pawn=nil,asset=nil,proxy_muzzle_socket=nil,
    barrel_base_anchor=nil,barrel_anchor=nil,barrel_anchor_proxy_key=nil,barrel_anchor_mode="none",moved={},
    trigger_presses=0,trigger_releases=0,source_tree_scans=0,tree_nodes=0,effect_candidates=0,
    direct_effects=0,nested_visual_branches=0,unsafe_nested_skips=0,
    relays=0,relay_failures=0,restores=0,proxy_failures=0,
    deferred_burst_scans=0,late_relay_successes=0,
    authored_socket_relays=0,muzzle_socket_relays=0,root_fallback_relays=0,
    pose_copy_attempts=0,pose_copy_successes=0,pose_copy_failures=0,pose_log_emitted=false,
    downward_fx_repairs=0,downward_fx_failures=0,post_release_polls=0,pose_burst_remaining=0,
}

local function valid(o) return bridge.valid(o) end
local function addr(o) return bridge.address(o) end
local function prop(o,k) return bridge.prop(o,k) end
local function name(o) return bridge.name(o) end
local function fname(v) return bridge.fname(v) end

local function get_pawn()
    local p=nil;pcall(function() p=api:get_local_pawn(0) end);if valid(p) then return p end
    local pc=nil;pcall(function() pc=api:get_player_controller(0) end)
    if valid(pc) then pcall(function() p=pc:GetPawn() end);if valid(p) then return p end;p=prop(pc,"AcknowledgedPawn");if valid(p) then return p end end
    return nil
end

local function components(actor)
    if not valid(actor) then return nil end
    if S.actor_component_class==nil then pcall(function() S.actor_component_class=api:find_uobject("Class /Script/Engine.ActorComponent") end) end
    if S.actor_component_class==nil then return nil end
    local list=nil;pcall(function() list=actor:GetComponentsByClass(S.actor_component_class) end)
    if list==nil then pcall(function() list=actor:K2_GetComponentsByClass(S.actor_component_class) end) end
    return list
end

local function ranged(asset)
    local l=string.lower(tostring(asset or ""))
    return string.find(l,"/weapons/ranged/",1,true)~=nil or string.find(l,"pistol",1,true)~=nil
        or string.find(l,"rifle",1,true)~=nil or string.find(l,"shotgun",1,true)~=nil
        or string.find(l,"laser",1,true)~=nil or string.find(l,"magnum",1,true)~=nil
        or string.find(l,"revolver",1,true)~=nil or string.find(l,"crossbow",1,true)~=nil
        or string.find(l,"thrower",1,true)~=nil or string.find(l,"vacuum",1,true)~=nil
        or string.find(l,"machinegun",1,true)~=nil or string.find(l,"minigun",1,true)~=nil -- V223
        or (string.find(l,"/weapons/",1,true)~=nil and string.find(l,"/weapons/melee/",1,true)==nil and string.find(l,"lmg",1,true)~=nil)
end

local function world_is_current()
    if type(SHARED.isHeldWorldCurrent)~="function" then return true end
    local ok,current=pcall(SHARED.isHeldWorldCurrent)
    return ok and current==true
end
local function cancel_pending_work()
    S.pose_burst_remaining=0;S.post_release_polls=0;S.burst_stage=0
    S.trigger_poll=0;S.trigger_down=false;S.reload_down=false
    if follow then follow:cancel(os.clock(),"weapon put away or changed") end
end
local function current_pair()
    if not world_is_current() then return false end
    if type(SHARED.getHeldTrackingContext)~="function" then return false end
    local ok,proxy,asset,source,pawn,category=pcall(SHARED.getHeldTrackingContext)
    return ok and proxy~=nil and source~=nil and addr(proxy)==addr(S.proxy)
        and addr(source)==addr(S.source) and tostring(asset)==tostring(S.asset)
        and addr(pawn)==addr(S.pawn) and (category==nil or category=="ranged")
end

local function find_source_now()
    if not world_is_current() then return nil,nil,nil end
    if SHARED.getHeldTrackingContext then
        local ok,proxy,asset,source,pawn,category=pcall(SHARED.getHeldTrackingContext)
        if ok and valid(proxy) and valid(source) and (category=="ranged" or ranged(asset)) then return pawn,source,asset end
        return nil,nil,nil -- Core ownership is authoritative, including its unavailable/travel state.
    end
    local pawn=get_pawn();if not valid(pawn) then return nil,nil,nil end
    local list=components(pawn);if list==nil then return pawn,nil,nil end
    local fp=nil
    for _,c in pairs(list) do if string.find(string.lower(name(c)),".fparms",1,true) then fp=c;break end end
    if not valid(fp) then return pawn,nil,nil end
    local fpaddr=addr(fp)
    for _,c in pairs(list) do
        if addr(prop(c,"AttachParent"))==fpaddr and string.lower(fname(prop(c,"AttachSocketName")))=="r_gun" then
            local asset=bridge.meshAsset(c);if ranged(asset) then return pawn,c,asset end
        end
    end
    return pawn,nil,nil
end

local function is_effect(c)
    if not valid(c) then return false end
    local cls="";pcall(function() cls=string.lower(name(c:get_class())) end)
    local visual=string.find(cls,"niagaracomponent",1,true) or string.find(cls,"particlesystemcomponent",1,true) or string.find(cls,"trailcomponent",1,true)
    -- Traversal is already restricted to the equipped source subtree. Runtime
    -- Niagara components are often anonymous (NiagaraComponent_123), so name
    -- filtering silently skipped every flash in the latest log.
    return visual~=nil
end

local function safe_visual_branch(c)
    if not valid(c) then return false end
    local n=string.lower(name(c));local cls="";pcall(function() cls=string.lower(name(c:get_class())) end)
    if string.find(cls,"niagaracomponent",1,true) or string.find(cls,"particlesystemcomponent",1,true) or string.find(cls,"trailcomponent",1,true) then return true end
    return string.find(n,"laser",1,true) or string.find(n,"beam",1,true) or string.find(n,"tracer",1,true)
        or string.find(n,"muzzlefx",1,true) or string.find(n,"muzzle_fx",1,true)
        or string.find(n,"muzzleflash",1,true) or string.find(n,"muzzle_flash",1,true)
end

local function save_component(c)
    return {component=c,parent=prop(c,"AttachParent"),socket=fname(prop(c,"AttachSocketName")),
        location=bridge.copyVec(prop(c,"RelativeLocation")),rotation=bridge.copyRot(prop(c,"RelativeRotation")),scale=bridge.copyVec(prop(c,"RelativeScale3D"))}
end

local function restore_matching(beams_only)
    for key,e in pairs(S.moved) do
        if e~=nil and (not beams_only or e.is_beam==true) then
            if valid(e.component) and valid(e.parent) then
                pcall(function()
                    e.component:K2_AttachTo(e.parent,uevrUtils.fname_from_string(e.socket~="" and e.socket or "None"),0,false)
                    if uevrUtils.set_component_relative_transform~=nil then uevrUtils.set_component_relative_transform(e.component,e.location,e.rotation,e.scale) end
                end)
                S.restores=S.restores+1
            end
            S.moved[key]=nil
        end
    end
end
local function restore_all() restore_matching(false) end

local function beam_like(hint)
    local l=string.lower(tostring(hint or ""))
    return string.find(l,"laser",1,true)~=nil or string.find(l,"beam",1,true)~=nil
        or string.find(l,"tracer",1,true)~=nil or string.find(l,"emitterbeam",1,true)~=nil
end

local function apply_profile_fx_offset(c,hint)
    if not valid(c) or not valid(S.proxy) then return true end
    local p=behavior(S.asset) or {}
    -- Local offset is applied after reparenting so per-weapon tuning follows the gun.
    local rel=bridge.copyVec(prop(c,"RelativeLocation"))
    rel.X=(rel.X or 0)+(tonumber(p.fx_forward_cm) or 0)
    rel.Y=(rel.Y or 0)+(tonumber(p.fx_right_cm) or 0)
    rel.Z=(rel.Z or 0)+(tonumber(p.fx_up_cm) or 0)
    pcall(function() if uevrUtils.set_component_relative_location~=nil then uevrUtils.set_component_relative_location(c,rel) end end)
    if beam_like(hint) then return true end
    local down=math.max(0,math.min(30,tonumber(p.fx_world_down_cm) or 0))
    if down<=0 then return true end
    local loc=bridge.getWorldLocation(c);if loc==nil then return false end
    local target={X=(loc.X or 0),Y=(loc.Y or 0),Z=(loc.Z or 0)-down}
    local ok=pcall(function() c:K2_SetWorldLocation(target,false,nil,false) end)
    if not ok then ok=pcall(function() c:SetWorldLocation(target) end) end
    if ok then S.downward_fx_repairs=S.downward_fx_repairs+1 else S.downward_fx_failures=S.downward_fx_failures+1 end
    return ok
end

local function destroy_barrel_anchor()
    -- Child and base may intentionally be the same component in the resilient
    -- single-stage fallback. Never destroy the same SceneComponent twice.
    local same=false
    if valid(S.barrel_anchor) and valid(S.barrel_base_anchor) then
        same=addr(S.barrel_anchor)==addr(S.barrel_base_anchor)
    end
    if valid(S.barrel_anchor) then pcall(function() uevrUtils.detachAndDestroyComponent(S.barrel_anchor,true,true) end) end
    if valid(S.barrel_base_anchor) and not same then pcall(function() uevrUtils.detachAndDestroyComponent(S.barrel_base_anchor,true,true) end) end
    S.barrel_anchor=nil;S.barrel_base_anchor=nil;S.barrel_anchor_proxy_key=nil;S.barrel_anchor_mode="none"
    S.barrel_anchor_single_stage=false;S.barrel_anchor_base_rel=nil;S.barrel_offset_last=nil
end

local function acquire_current_visible_proxy(force)
    local proxy,asset,source,pawn=nil,nil,nil,nil
    pcall(function() proxy,asset,source,pawn=bridge.findCurrentHeldProxy(force==true) end)
    if not valid(proxy) and force~=true then
        pcall(function() proxy,asset,source,pawn=bridge.findCurrentHeldProxy(true) end)
    end
    if valid(proxy) then
        S.proxy=proxy;S.asset=asset or S.asset;S.source=source or S.source;S.pawn=pawn or S.pawn
        S.proxy_muzzle_socket=bridge.findMuzzleSocket(proxy)
        return true
    end
    return false
end

local function current_muzzle_offset()
    local p=behavior(S.asset) or {}
    -- Old hand-box compensation is not a barrel-local calibration. Preserve
    -- stored values, but require a new explicit edit before using them.
    if p.barrel_relative_offset_v73~=true then return 0,0,0 end
    -- V38.17.2: XYZ is authoritative regardless of the legacy virtual-muzzle
    -- toggle. If the user has saved offsets, the real FX owner must use them.
    return tonumber(p.virtual_muzzle_forward_cm) or 0,
        tonumber(p.virtual_muzzle_right_cm) or 0,
        tonumber(p.virtual_muzzle_up_cm) or 0
end

local function apply_barrel_user_offset()
    if not valid(S.barrel_anchor) then return false end
    local ox,oy,oz=current_muzzle_offset()
    local target={X=ox,Y=oy,Z=oz}
    if S.barrel_anchor_single_stage==true and type(S.barrel_anchor_base_rel)=="table" then
        target.X=(tonumber(S.barrel_anchor_base_rel.X) or 0)+ox
        target.Y=(tonumber(S.barrel_anchor_base_rel.Y) or 0)+oy
        target.Z=(tonumber(S.barrel_anchor_base_rel.Z) or 0)+oz
    end
    local ok,err=pcall(function()
        if uevrUtils.set_component_relative_location~=nil then
            uevrUtils.set_component_relative_location(S.barrel_anchor,target)
        else
            S.barrel_anchor:SetRelativeLocation(uevrUtils.vector(target.X,target.Y,target.Z))
        end
    end)
    if ok then
        S.barrel_offset_writes=(tonumber(S.barrel_offset_writes) or 0)+1
        local sig=string.format("%.2f,%.2f,%.2f",ox,oy,oz)
        if S.barrel_offset_last~=sig then
            S.barrel_offset_last=sig
            log("LIVE MUZZLE XYZ APPLIED | weapon="..tostring(S.asset).." | offset_cm="..sig
                .." | affects=muzzle_flash+laser+preview | anchor="..tostring(S.barrel_anchor_mode)
                .." | single_stage="..tostring(S.barrel_anchor_single_stage==true))
        end
    else
        S.barrel_anchor_fail_stage="user_offset_write"
        S.barrel_anchor_last_error=tostring(err)
        log("BARREL ANCHOR WRITE FAILED | stage=user_offset_write | error="..tostring(err))
    end
    return ok
end

local function ensure_barrel_anchor(force_reacquire)
    if force_reacquire==true then acquire_current_visible_proxy(true)
    elseif not valid(S.proxy) then acquire_current_visible_proxy(false) end
    if not valid(S.proxy) then
        S.barrel_anchor_fail_stage="no_visible_proxy"
        return false
    end
    local proxy_key=addr(S.proxy)

    if valid(S.barrel_base_anchor) and valid(S.barrel_anchor) and S.barrel_anchor_proxy_key==proxy_key then
        local ox,oy,oz=current_muzzle_offset()
        if S.barrel_offset_last==string.format("%.2f,%.2f,%.2f",ox,oy,oz) then return true end
        return apply_barrel_user_offset()
    end

    destroy_barrel_anchor()
    S.barrel_anchor_fail_stage="none";S.barrel_anchor_last_error="none"
    local base_anchor=nil
    local ok_create,create_err=pcall(function()
        base_anchor=uevrUtils.create_component_of_class(
            "Class /Script/Engine.SceneComponent",true,uevrUtils.get_transform(),false,nil,"AbioticVR_V38172_BarrelBase")
    end)
    if not ok_create or not valid(base_anchor) then
        S.barrel_anchor_fail_stage="base_create";S.barrel_anchor_last_error=tostring(create_err or "invalid component")
        log("BARREL ANCHOR FAILED | stage=base_create | error="..tostring(S.barrel_anchor_last_error))
        return false
    end

    -- Primary capture path: temporarily snap the base to the visible gun's
    -- authored Muzzle socket, then KeepWorld reattach it to the weapon root.
    -- This captures the socket transform once without leaving FX parented to an
    -- animated slide/bolt/socket.
    local captured=false
    if S.proxy_muzzle_socket~=nil and bridge.hasSocket(S.proxy,S.proxy_muzzle_socket) then
        local ok_socket,socket_err=pcall(function()
            local attached=base_anchor:K2_AttachTo(S.proxy,uevrUtils.fname_from_string(tostring(S.proxy_muzzle_socket)),0,false)
            if attached==false then error("socket attach returned false") end
            if uevrUtils.set_component_relative_location~=nil then
                uevrUtils.set_component_relative_location(base_anchor,{X=0,Y=0,Z=0})
            end
            if uevrUtils.set_component_relative_rotation~=nil then
                uevrUtils.set_component_relative_rotation(base_anchor,{Pitch=0,Yaw=0,Roll=0})
            end
            attached=base_anchor:K2_AttachTo(S.proxy,uevrUtils.fname_from_string("None"),1,false)
            if attached==false then error("KeepWorld root reattach returned false") end
        end)
        if ok_socket then
            captured=true;S.barrel_anchor_mode="captured_visible_muzzle_socket"
        else
            S.barrel_anchor_fail_stage="socket_capture";S.barrel_anchor_last_error=tostring(socket_err)
            log("BARREL ANCHOR SOCKET CAPTURE FALLBACK | error="..tostring(socket_err))
        end
    end

    -- Proven V38.15 fallback: root attach plus independent world setters. A
    -- location/rotation setter failure is logged but never destroys the anchor.
    if not captured then
        local ok_root,root_err=pcall(function()
            local attached=base_anchor:K2_AttachTo(S.proxy,uevrUtils.fname_from_string("None"),0,false)
            if attached==false then error("root attach returned false") end
        end)
        if not ok_root then
            S.barrel_anchor_fail_stage="base_attach";S.barrel_anchor_last_error=tostring(root_err)
            log("BARREL ANCHOR FAILED | stage=base_attach | error="..tostring(root_err))
            pcall(function() uevrUtils.detachAndDestroyComponent(base_anchor,true,true) end)
            return false
        end
        if S.proxy_muzzle_socket~=nil and bridge.hasSocket(S.proxy,S.proxy_muzzle_socket) then
            local wl=bridge.getSocketLocation(S.proxy,S.proxy_muzzle_socket)
            local wr=bridge.getSocketRotation(S.proxy,S.proxy_muzzle_socket)
            if wl~=nil then
                local lok,lerr=pcall(function() base_anchor:K2_SetWorldLocation(wl,false,nil,false) end)
                if not lok then log("BARREL ANCHOR NONFATAL | stage=world_location | error="..tostring(lerr)) end
            end
            if wr~=nil then
                local rok,rerr=pcall(function() base_anchor:K2_SetWorldRotation(wr,false,nil,false) end)
                if not rok then log("BARREL ANCHOR NONFATAL | stage=world_rotation | error="..tostring(rerr)) end
            end
            S.barrel_anchor_mode="captured_visible_muzzle_socket_v3815_fallback"
        else
            if SHARED.getHeldBarrelPose and SHARED.setBarrelAnchorPose then
                local tip,rotation=SHARED.getHeldBarrelPose()
                if tip and rotation then
                    local ok_tip,err=pcall(SHARED.setBarrelAnchorPose,base_anchor,tip,rotation)
                    if not ok_tip then
                        log("BARREL TIP FAILED | "..tostring(err))
                        pcall(function() uevrUtils.detachAndDestroyComponent(base_anchor,true,true) end)
                        return false
                    end
                    S.barrel_anchor_mode="visible_weapon_bounds_tip"
                else
                    log("BARREL TIP unavailable; refusing controller/root-origin FX fallback")
                    pcall(function() uevrUtils.detachAndDestroyComponent(base_anchor,true,true) end)
                    return false
                end
            else
                S.barrel_anchor_mode="proxy_root_fallback" -- Legacy/test host without core barrel API.
            end
        end
    end

    S.barrel_base_anchor=base_anchor
    S.barrel_anchor_proxy_key=proxy_key

    -- Cache the zero-user-offset base relation before creating the editable child.
    S.barrel_anchor_base_rel=bridge.copyVec(prop(base_anchor,"RelativeLocation")) or {X=0,Y=0,Z=0}

    local offset_anchor=nil
    local ok_child,child_err=pcall(function()
        offset_anchor=uevrUtils.create_component_of_class(
            "Class /Script/Engine.SceneComponent",true,uevrUtils.get_transform(),false,nil,"AbioticVR_V38172_MuzzleUserOffset")
        if not valid(offset_anchor) then error("offset anchor create failed") end
        local attached=offset_anchor:K2_AttachTo(base_anchor,uevrUtils.fname_from_string("None"),0,false)
        if attached==false then error("offset anchor attach returned false") end
        if uevrUtils.set_component_relative_rotation~=nil then
            uevrUtils.set_component_relative_rotation(offset_anchor,{Pitch=0,Yaw=0,Roll=0})
        end
    end)

    if ok_child and valid(offset_anchor) then
        S.barrel_anchor=offset_anchor;S.barrel_anchor_single_stage=false
        S.barrel_anchor_mode=tostring(S.barrel_anchor_mode).."_editable_child"
    else
        -- Never return stable_anchor=none just because the optional child failed.
        -- The proven V38.15 base becomes the real FX owner and receives an
        -- absolute base+XYZ relative offset instead.
        if valid(offset_anchor) then pcall(function() uevrUtils.detachAndDestroyComponent(offset_anchor,true,true) end) end
        S.barrel_anchor=base_anchor;S.barrel_anchor_single_stage=true
        S.barrel_anchor_mode=tostring(S.barrel_anchor_mode).."_single_stage_fallback"
        S.barrel_anchor_fail_stage="editable_child_fallback"
        S.barrel_anchor_last_error=tostring(child_err or "invalid child")
        log("BARREL ANCHOR CHILD FALLBACK | using proven single-stage owner | error="..tostring(S.barrel_anchor_last_error))
    end

    apply_barrel_user_offset()
    local ox,oy,oz=current_muzzle_offset()
    log("STABLE BARREL ANCHOR V38.17.2 | mode="..tostring(S.barrel_anchor_mode)
        .." | weapon="..tostring(S.asset).." | socket="..tostring(S.proxy_muzzle_socket or "none")
        .." | editable_offset_cm="..string.format("%.2f,%.2f,%.2f",ox,oy,oz)
        .." | stable_anchor_valid="..tostring(valid(S.barrel_anchor))
        .." | animated_bone_parent=false")
    return valid(S.barrel_anchor)
end

function SHARED.refreshBarrelFxAnchor()
    -- UI slider edits always force-current proxy resolution. This prevents a
    -- still-valid previous gun proxy from receiving the new muzzle calibration.
    acquire_current_visible_proxy(true)
    if not valid(S.proxy) then return false end
    return ensure_barrel_anchor(true)
end

function SHARED.getBarrelFxAnchor(force_refresh)
    if force_refresh==true then SHARED.refreshBarrelFxAnchor() end
    if valid(S.barrel_anchor) then return S.barrel_anchor end
    return nil
end

function SHARED.clearBarrelFxAnchor()
    cancel_pending_work() -- Stop reload/fire tails BEFORE any component cleanup.
    restore_all()
    destroy_barrel_anchor()
    S.proxy=nil;S.source=nil;S.asset=nil;S.proxy_muzzle_socket=nil
end

local function copy_weapon_pose_once()
    if not current_pair() then cancel_pending_work();return false end
    if not valid(S.source) or not valid(S.proxy) then return false end
    S.pose_copy_attempts=S.pose_copy_attempts+1
    local ok=false
    if S.proxy.CopyPoseFromSkeletalComponent~=nil then
        ok=pcall(function() S.proxy:CopyPoseFromSkeletalComponent(S.source) end)
    end
    if ok then
        S.pose_copy_successes=S.pose_copy_successes+1
        -- V125: manual reload keeps the magazine / slide it moved
        if type(SHARED.afterWeaponPoseCopy)=="function" then pcall(SHARED.afterWeaponPoseCopy) end
        if not S.pose_log_emitted then S.pose_log_emitted=true;log("FX POSE -> VR GUN | event-burst CopyPoseFromSkeletalComponent active") end
    else
        S.pose_copy_failures=S.pose_copy_failures+1
        if not S.pose_log_emitted then S.pose_log_emitted=true;log("FX POSE unavailable on this proxy/source pair; FX relocation remains active") end
    end
    return ok
end

local function relay_component(c,effect_hint)
    if not valid(c) or not valid(S.proxy) then return false end
    local key=addr(c);if key==nil then return false end
    -- V198: the laser module keeps the game's beam part on the barrel itself
    if type(SHARED.afvr_laser_owned)=="table" and SHARED.afvr_laser_owned[key] then return true end
    if S.moved[key]~=nil and addr(prop(c,"AttachParent"))==addr(S.barrel_anchor) then return true end
    local e=S.moved[key] or save_component(c);if not valid(e.parent) then return false end
    e.is_beam=beam_like(effect_hint);S.moved[key]=e

    -- V38.11: muzzle flash + laser/beam share one stable barrel authority.
    -- Never parent fire FX directly to an animated weapon bone/socket.
    if not ensure_barrel_anchor() then S.relay_failures=S.relay_failures+1;S.moved[key]=nil;return false end
    local socket="None";local location={X=0,Y=0,Z=0};local rotation=e.rotation;local scale=e.scale
    -- Root-attached effects already carry their authored axis correction.
    -- Convert that weapon-root orientation into the new muzzle-anchor basis.
    -- Otherwise socket rotation is applied a second time (vacuum points skyward).
    if addr(e.parent)==addr(S.source) and (e.socket=="None" or e.socket=="" or e.socket==nil) and bridge.getWorldRotation then
        local rok,adjusted=pcall(function()
            return barrel_rotation.effect(bridge.getWorldRotation(S.barrel_anchor),bridge.getWorldRotation(S.proxy),e.rotation)
        end)
        if rok and adjusted then rotation=adjusted end
    end
    -- V223: an effect the game puts on its own named part of the gun (the
    -- vacuum's air funnel on "Funnel", charge glows on "ChargeFX") keeps that
    -- part's place and direction on the gun you see. Before, it was given the
    -- muzzle's axes instead, so the vacuum's air stream pointed straight up.
    -- Read once here; the effect still hangs on the steady barrel anchor.
    local own_part=nil
    if addr(e.parent)==addr(S.source) and e.socket~=nil and e.socket~="" and e.socket~="None"
        and e.socket~=tostring(S.proxy_muzzle_socket) and not e.is_beam
        and bridge.hasSocket(S.proxy,e.socket) and bridge.getWorldRotation then
        local pok,perr=pcall(function()
            -- Measured from the muzzle before your own muzzle X/Y/Z, so that
            -- slider still moves this effect together with the flash.
            local from=S.barrel_anchor
            if S.barrel_anchor_single_stage~=true and valid(S.barrel_base_anchor) then from=S.barrel_base_anchor end
            local anchor_rot=bridge.getWorldRotation(from)
            local part_rot=bridge.getSocketRotation(S.proxy,e.socket)
            if anchor_rot==nil or part_rot==nil then error("rotation unavailable") end
            rotation=barrel_rotation.effect(anchor_rot,part_rot,e.rotation)
            own_part="direction"
            local anchor_at=bridge.getWorldLocation(from)
            local part_at=bridge.getSocketLocation(S.proxy,e.socket)
            local size=nil;pcall(function() size=from:K2_GetComponentScale() end)
            if anchor_at~=nil and part_at~=nil then
                local at=barrel_rotation.place(anchor_at,anchor_rot,size,part_at,60)
                if at then location=at;own_part="place+direction" end
            end
        end)
        if not pok and S.own_part_error~=tostring(perr) then
            S.own_part_error=tostring(perr);log("FX OWN PART unavailable | socket="..tostring(e.socket).." | "..tostring(perr))
        end
    end
    local mode="stable_barrel_anchor:"..tostring(S.barrel_anchor_mode)
    local ok=pcall(function()
        c:K2_AttachTo(S.barrel_anchor,uevrUtils.fname_from_string("None"),0,false)
        if uevrUtils.set_component_relative_transform~=nil then uevrUtils.set_component_relative_transform(c,location,rotation,scale) end
    end)
    -- Stable barrel anchor is already the calibrated origin; do not add the old FX positional offset.
    if ok then
        S.relays=S.relays+1
        log("FX -> VR GUN | component="..name(c)
            .." | effect="..tostring(effect_hint or "fx")
            .." | mode="..mode.." | socket="..tostring(socket or "None")
            .." | position_zeroed_at_muzzle="..tostring(mode=="visible_muzzle_socket")
            .." | original_socket="..tostring(e.socket).." | FX_rotation="..tostring(rotation.Pitch)..","..tostring(rotation.Yaw)..","..tostring(rotation.Roll)
            .." | own_part="..tostring(own_part or "no")
            ..(own_part and string.format(" | at_cm=%.1f,%.1f,%.1f",location.X,location.Y,location.Z) or "")
            .." | profile_fx=true"
            .." | virtual_muzzle="..tostring(mode=="virtual_muzzle"))
        return true
    end
    S.moved[key]=nil;S.relay_failures=S.relay_failures+1;return false
end

local function scan_source_tree_and_relay(source)
    if not valid(source) or not valid(S.proxy) then return 0 end
    S.source_tree_scans=S.source_tree_scans+1;local before=S.relays
    local queue={};local children=prop(source,"AttachChildren")
    if children~=nil then for _,child in pairs(children) do if valid(child) then queue[#queue+1]={node=child,root=child,parent=source} end end end
    local qi=1;local visited={};local count=0
    while qi<=#queue and count<64 do
        local item=queue[qi];qi=qi+1;local node=item.node;local key=addr(node)
        if valid(node) and key~=nil and not visited[key] then
            visited[key]=true;count=count+1;S.tree_nodes=S.tree_nodes+1
            if is_effect(node) then
                S.effect_candidates=S.effect_candidates+1
                if addr(item.parent)==addr(source) then S.direct_effects=S.direct_effects+1;relay_component(node,name(node))
                elseif safe_visual_branch(item.root) then S.nested_visual_branches=S.nested_visual_branches+1;relay_component(item.root,name(node))
                else S.unsafe_nested_skips=S.unsafe_nested_skips+1 end
            end
            local kids=prop(node,"AttachChildren")
            if kids~=nil then for _,child in pairs(kids) do if valid(child) then queue[#queue+1]={node=child,root=item.root,parent=node} end end end
        end
    end
    return S.relays-before
end

-- V96: what the game itself says about the hidden gun. Two cheap reads.
local function animation_signals()
    local reloading,animating=false,false
    if valid(S.pawn) then
        local ok,v=pcall(function() return S.pawn.IsReloading end);reloading=ok and v==true
    end
    if valid(S.source) then
        -- A montage on the gun's own animation (reload, fire, inspect). A gun
        -- that plays plain animations instead reports through IsPlaying.
        local ok,v=pcall(function()
            local instance=S.source:GetAnimInstance()
            if valid(instance) and instance:IsAnyMontagePlaying()==true then return true end
            if tonumber(S.source.AnimationMode)==1 then return S.source:IsPlaying()==true end
            return false
        end)
        animating=ok and v==true
    end
    return reloading,animating
end
if ok_follow and type(pose_follow_lib)=="table" then
    follow=pose_follow_lib.new({log=log,signals=animation_signals,copy=function() return copy_weapon_pose_once() end})
else
    log("POSE FOLLOW unavailable ("..tostring(pose_follow_lib).."); fixed reload / fire windows only, as before V96")
end

local function acquire_fire_context()
    local pawn,source,asset=find_source_now();S.pawn=pawn;S.source=source;S.asset=asset
    if not valid(source) then return false end
    local new_proxy=bridge.findProxy(source,pawn,false)
    if not valid(new_proxy) then S.proxy_failures=S.proxy_failures+1;log("FX: visible V23 proxy not found | weapon="..tostring(asset));return false end
    if addr(S.proxy)~=addr(new_proxy) then destroy_barrel_anchor() end
    S.proxy=new_proxy
    S.proxy_muzzle_socket=bridge.findMuzzleSocket(S.proxy)
    -- Capture only after the source pose populates the proxy's socket bones.
    copy_weapon_pose_once()
    ensure_barrel_anchor(false)
    if S.last_context_log~=tostring(addr(S.proxy))..tostring(addr(S.source)) then
    S.last_context_log=tostring(addr(S.proxy))..tostring(addr(S.source))
    log("FX CONTEXT | weapon="..tostring(asset).." | proxy="..name(S.proxy).." | muzzle_socket="..tostring(S.proxy_muzzle_socket or "none").." | stable_anchor="..tostring(S.barrel_anchor_mode).." | user_offset="..tostring(S.barrel_offset_last or "0,0,0"))
    end
    return true
end

local function on_fire_press()
    if SHARED.syncFireOrigin then pcall(SHARED.syncFireOrigin) end
    -- V96: a shot during a reload no longer shortens the reload's own window.
    S.trigger_poll=0;S.burst_stage=0;S.post_release_polls=0;S.pose_burst_remaining=math.max(tonumber(S.pose_burst_remaining) or 0,10)
    if not acquire_fire_context() then return end
    if follow then follow:event("fire",os.clock()) end
    fire_haptic(S.asset)
    copy_weapon_pose_once()
    scan_source_tree_and_relay(S.source);S.burst_stage=1
end

local BURST_POLLS={2,5,9}
local function maybe_deferred_scan()
    if not valid(S.source) or not valid(S.proxy) or S.burst_stage>#BURST_POLLS then return end
    local threshold=BURST_POLLS[S.burst_stage];if S.trigger_poll<threshold then return end
    local before=S.relays;S.deferred_burst_scans=S.deferred_burst_scans+1
    copy_weapon_pose_once()
    local added=scan_source_tree_and_relay(S.source);if added>0 and before==0 then S.late_relay_successes=S.late_relay_successes+1 end
    S.burst_stage=S.burst_stage+1
end

callbacks.on_xinput_get_state(function(_retval,_user,state)
    if _user~=nil and tonumber(_user)~=0 then return end
    if state==nil or state.Gamepad==nil then return end
    if SHARED.isWeaponInputBlocked then
        local ok,blocked=pcall(SHARED.isWeaponInputBlocked)
        if ok and blocked then
            S.reload_down=false;S.trigger_down=false;S.pose_burst_remaining=0;S.post_release_polls=0
            S.was_blocked=true;return
        end
    end
    if S.was_blocked then
        -- V96: a menu was open. Whatever the gun did meanwhile, copy where it is now.
        S.was_blocked=false
        if follow and valid(S.source) and valid(S.proxy) then follow:event("resume",os.clock()) end
    end
    if not world_is_current() then cancel_pending_work();return end
    if (S.pose_burst_remaining>0 or S.trigger_down or S.post_release_polls>0) and not current_pair() then
        cancel_pending_work();return
    end
    -- Xbox/Quest X reload. Short event window, never a permanent pose-copy loop.
    local reload=((tonumber(state.Gamepad.wButtons) or 0) & 0x4000)~=0
    if reload and not S.reload_down then
        S.reload_down=true
        if SHARED.syncFireOrigin then pcall(SHARED.syncFireOrigin) end
        if acquire_fire_context() then
            S.pose_burst_remaining=180;copy_weapon_pose_once()
            if follow then follow:event("reload",os.clock()) end
        end
    elseif not reload then S.reload_down=false end
    local down=(tonumber(state.Gamepad.bRightTrigger) or 0)>=128
    if down and not S.trigger_down then
        S.trigger_down=true;S.trigger_presses=S.trigger_presses+1;on_fire_press()
    elseif down and S.trigger_down then
        S.trigger_poll=S.trigger_poll+1;maybe_deferred_scan()
    elseif not down and S.trigger_down then
        S.trigger_down=false;S.trigger_releases=S.trigger_releases+1
        -- V38.11: keep beams AND muzzle flashes on the stable barrel anchor through
        -- their short post-fire visual tail. Early restore was a visible laser jump.
        S.post_release_polls=18
    end

    local copied=false
    if S.pose_burst_remaining>0 and valid(S.source) and valid(S.proxy) then
        copy_weapon_pose_once();S.pose_burst_remaining=math.max(0,S.pose_burst_remaining-1);copied=true
    end
    -- V96: go on copying while the game is still reloading / animating the gun,
    -- and a little longer, so the visible gun always ends at rest.
    if follow and valid(S.source) and valid(S.proxy) then follow:poll(os.clock(),copied) end
    if not S.trigger_down and S.post_release_polls>0 then
        S.post_release_polls=S.post_release_polls-1;S.trigger_poll=S.trigger_poll+1
        maybe_deferred_scan()
        if S.post_release_polls<=0 then
            S.trigger_poll=0;S.burst_stage=0 -- Do not cancel a concurrently running reload pose window; FX stay at the corrected weapon until unequip
        end
    end
end)

log("V38.17.2 MUZZLE RUNTIME | socket capture is resilient | legacy XYZ excluded until explicitly edited | single-stage fallback prevents stable_anchor=none")
uevr.params.sdk.callbacks.on_script_reset(function() SHARED.clearBarrelFxAnchor() end)

log("Loaded V38.17.2 resilient stable barrel FX authority + PROTECTED weapon animation relay.")
log("FX ALIGNMENT V38.17.2: visible Muzzle socket -> stable root base -> LIVE editable XYZ child -> muzzle flash + laser + preview; no animated-bone parenting during fire.")
log("ANIMATION: event-burst weapon CopyPose remains, but FX origin is decoupled from animated sockets so slide/bolt animation cannot move the barrel FX anchor.")
log("PROTECTED FEATURE V38.13: flat-game firing animation relay (pistol slide / SMG action / crossbow animation) is release-critical and must not be removed by future cleanup.")
log("HAPTICS: weapon-class recoil pulse with per-weapon scale; gameplay fire/projectile authority unchanged.")
log("V96 POSE FOLLOW: the visible gun copies the hidden gun while the game reports a reload or a playing gun animation (+0.75 s); looked for 10 times a second while a fired / reloaded gun is held.")
log("PERFORMANCE: fire/reload-edge XInput-bursts only | max source tree passes=4 | max nodes/pass=64 | engine_tick_callbacks=0 | global_scans=0.")
