-- Controller-ray mouse projection for headset-following viewport UMG and
-- direct stereo-correct in-world computer WidgetComponents.
--
-- V23 used uevrlib's cached MotionController component. Abiotic's RIGHT root
-- can keep a valid location while its component rotation remains at the
-- viewport centre, even though UEVR/OpenXR continues reporting a healthy raw
-- RIGHT pose. V3.1.1 owns one invisible, local-only raw pose anchor for the
-- selected pointer hand plus one raw HMD reference. The controller ray is
-- intersected with a plane that follows the live HMD view, so UI_FollowView
-- cannot collapse the cursor to the centre. No hand, shared controller actor,
-- gameplay aim, native HUD layer or replicated component is reparented. The
-- world-widget mode renders only a tiny surface cursor on the active computer;
-- it never renders a beam or writes the desktop cursor position.

local uevrUtils = require("libs/uevr_utils")

local M = {}
local status = {
    enabled = false,
    reticle_tracking = false,
    hand = Handed.Right,
    pose_source = "raw_controller_live_hmd_plane",
    projection_mode = "live_hmd_view_plane",
    pose_anchor = nil,
    pose_state = nil,
    pose_hand = nil,
    pose_anchor_creates = 0,
    pose_failures = 0,
    projection_failures = 0,
    projection_clamps = 0,
    hmd_anchor = nil,
    hmd_state = nil,
    hmd_anchor_creates = 0,
    hmd_failures = 0,
    view_plane_distance_cm = 200.0,
    vertical_fov_degrees = 45.0,
    viewport_x = nil,
    viewport_y = nil,
    viewport_scale = 1.0,
    next_viewport_refresh = 0.0,
    world_widget_active = false,
    world_widget_interaction = nil,
    world_widget_target = nil,
    world_widget_cursor_dot = nil,
    world_widget_cursor_material = nil,
    world_widget_presses = 0,
    world_widget_press_misses = 0,
    world_widget_failures = 0,
    world_widget_hovering = false,
    world_widget_hover_updates = 0,
    world_widget_direct_hits = 0,
    world_widget_direct_misses = 0,
    world_widget_direct_failures = 0,
    world_widget_direct_hit_active = false,
    world_widget_click_activations = 0,
    world_offset = { X = 0.0, Y = 0.0, Z = 0.0 },
    next_pose_retry = 0.0,
    next_hmd_retry = 0.0,
    last_x = nil,
    last_y = nil,
    last_u = nil,
    last_v = nil,
    updates = 0
}

-- V94: smoothing + steady click for the viewport cursor (menus and the PC).
-- Pure arithmetic in libs/abiotic_pointer_filter; if it cannot be loaded or
-- ever fails, the raw cursor is used exactly as before.
local pointer_filter = nil
-- V103: when a menu stands in the room, the runtime says where its panel is
-- (seen from the head: x right, y up, z back, metres) and the ray is aimed at
-- that instead of at a plane in front of the face.
local plane_provider = nil
pcall(function() pointer_filter = require("libs/abiotic_pointer_filter").new({ steady = true, smooth = 0.6 }) end)
-- V194: aim along the controller's AIM ray on every controller (see libs/abiotic_aim_offset.lua)
local aim_fix = nil
pcall(function()
    local lib = require("libs/abiotic_aim_offset")
    local reply = nil
    uevr.sdk.callbacks.on_lua_event(function(name, data) if name == "AFVR194_AIM" then reply = data end end)
    aim_fix = lib.new({
        ask = function()
            reply = nil
            uevr.api:dispatch_custom_event("AFVR194_AIM", "")
            return reply
        end,
        log = function(m) pcall(function() uevrUtils.print("[AbioticFactorVR-V3.1.1.3] " .. m) end); pcall(print, "[AbioticFactorVR-V3.1.1.3] " .. m) end,
    })
end)

local world_hit_result = uevrUtils.get_reuseable_struct_object("ScriptStruct /Script/Engine.HitResult")
local custom_hit_result = uevrUtils.get_reuseable_struct_object("ScriptStruct /Script/Engine.HitResult")
local custom_miss_result = uevrUtils.get_reuseable_struct_object("ScriptStruct /Script/Engine.HitResult")
local ensure_pose_anchor
local ensure_hmd_anchor
local function now_clock() return os.clock() end
-- V221: see libs/abiotic_pointer_source.lua
local pointer_source_lib, pointer_source = nil, nil
do
    local ok, lib = pcall(require, "libs/abiotic_pointer_source")
    if ok and type(lib) == "table" then pointer_source_lib = lib; pointer_source = lib.new() end
end

local function valid(object)
    local ok, result = pcall(function() return uevrUtils.getValid(object) end)
    return ok and result ~= nil
end

local function raw_vec3(x, y, z)
    local value = UEVR_Vector3f.new()
    value.x, value.y, value.z = x, y, z
    return value
end

local function raw_quat(x, y, z, w)
    local value = UEVR_Quaternionf.new()
    value.x, value.y, value.z, value.w = x, y, z, w
    return value
end

local function dot(a, b)
    return (a.X or 0.0) * (b.X or 0.0)
        + (a.Y or 0.0) * (b.Y or 0.0)
        + (a.Z or 0.0) * (b.Z or 0.0)
end

local function vector_between(a, b)
    return {
        X = (a.X or 0.0) - (b.X or 0.0),
        Y = (a.Y or 0.0) - (b.Y or 0.0),
        Z = (a.Z or 0.0) - (b.Z or 0.0)
    }
end

local function point_on_ray(origin, direction, distance)
    return uevrUtils.vector(
        (origin.X or 0.0) + (direction.X or 0.0) * distance,
        (origin.Y or 0.0) + (direction.Y or 0.0) * distance,
        (origin.Z or 0.0) + (direction.Z or 0.0) * distance
    )
end

local function mark_local_only(component)
    if not valid(component) then return end
    pcall(function()
        if component.SetIsReplicated ~= nil then component:SetIsReplicated(false) end
        if component.SetCollisionEnabled ~= nil then component:SetCollisionEnabled(0, false) end
    end)
    pcall(function()
        local owner = component:GetOwner()
        if valid(owner) then
            if owner.SetReplicates ~= nil then owner:SetReplicates(false) end
            if owner.SetReplicateMovement ~= nil then owner:SetReplicateMovement(false) end
        end
    end)
end

local function destroy_world_widget_cursor_dot()
    if valid(status.world_widget_cursor_dot) then
        pcall(function()
            uevrUtils.detachAndDestroyComponent(status.world_widget_cursor_dot, true, true)
        end)
    end
    status.world_widget_cursor_dot = nil
    status.world_widget_cursor_material = nil
end

local function ensure_world_widget_cursor_dot()
    if valid(status.world_widget_cursor_dot) then return true end
    local dot_component = nil
    pcall(function()
        dot_component = uevrUtils.createStaticMeshComponent(
            "StaticMesh /Engine/EngineMeshes/Sphere.Sphere",
            { visible = true, collisionEnabled = false, tag = "AbioticVR_V31_1_3_PC_ScreenCursor" }
        )
    end)
    if not valid(dot_component) then return false end
    mark_local_only(dot_component)
    pcall(function() dot_component:SetCollisionEnabled(0, false) end)
    pcall(function() dot_component:SetGenerateOverlapEvents(false) end)
    pcall(function() dot_component:SetCastShadow(false) end)
    pcall(function() dot_component:SetRenderInMainPass(true) end)
    pcall(function() dot_component.bRenderInDepthPass = false end)
    pcall(function() dot_component:SetTranslucentSortPriority(10000) end)
    pcall(function()
        uevrUtils.set_component_relative_scale(dot_component, { X = 0.006, Y = 0.006, Z = 0.006 })
    end)
    pcall(function()
        local base = uevrUtils.getLoadedAsset(
            "Material /Engine/BasicShapes/BasicShapeMaterial.BasicShapeMaterial"
        )
        if valid(base) then
            dot_component:SetMaterial(0, base)
            local dynamic = dot_component:CreateDynamicMaterialInstance(
                0,
                base,
                "AbioticVR_V31_1_3_PC_ScreenCursorMaterial"
            )
            if valid(dynamic) then
                local green = uevrUtils.color_from_rgba(0.02, 1.0, 0.05, 1.0)
                dynamic:SetVectorParameterValue("Color", green)
                dynamic:SetVectorParameterValue("BaseColor", green)
                status.world_widget_cursor_material = dynamic
            end
        end
    end)
    dot_component:SetVisibility(false, true)
    dot_component:SetHiddenInGame(true, true)
    status.world_widget_cursor_dot = dot_component
    return true
end

local function destroy_world_widget_interaction()
    destroy_world_widget_cursor_dot()
    if valid(status.world_widget_interaction) then
        pcall(function()
            uevrUtils.detachAndDestroyComponent(status.world_widget_interaction, true, true)
        end)
    end
    status.world_widget_interaction = nil
    status.world_widget_hovering = false
    status.world_widget_direct_hit_active = false
end

local function ensure_world_widget_interaction()
    if not status.world_widget_active then return false end
    if not ensure_pose_anchor then return false end
    if not valid(status.pose_anchor) then return false end
    if valid(status.world_widget_interaction) then
        local parent = nil
        pcall(function() parent = status.world_widget_interaction.AttachParent end)
        if valid(parent) then return true end
        destroy_world_widget_interaction()
    end
    local component = nil
    local ok = pcall(function()
        component = uevrUtils.create_component_of_class(
            "Class /Script/UMG.WidgetInteractionComponent",
            true,
            uevrUtils.get_transform(),
            false,
            nil,
            "AbioticVR_V23_5_WristWidgetPointer"
        )
        if not valid(component) then error("failed to create WidgetInteractionComponent") end
        mark_local_only(component)
        component.VirtualUserIndex = 99
        component.PointerIndex = status.hand == Handed.Left and 1 or 2
        -- ECollisionChannel.ECC_Visibility is 3. V23.2 used 1
        -- (ECC_WorldDynamic), which is an object type rather than the trace
        -- channel blocked by Unreal's UI collision profile.
        component.TraceChannel = 3
        component.InteractionDistance = 1000.0
        -- Custom source lets us feed the panel hit directly. Geometry between
        -- the controller and menu (walls, chests, benches) cannot steal it.
        component.InteractionSource = 3 -- EWidgetInteractionSource.Custom
        component.bEnableHitTesting = true
        component.bShowDebug = false
        local attached = component:K2_AttachTo(
            status.pose_anchor,
            uevrUtils.fname_from_string("None"),
            0,
            false
        )
        if attached == false then error("failed to attach WidgetInteractionComponent") end
        uevrUtils.set_component_relative_transform(
            component,
            { X = 0.0, Y = 0.0, Z = 0.0 },
            { Pitch = 0.0, Yaw = 0.0, Roll = 0.0 },
            { X = 1.0, Y = 1.0, Z = 1.0 }
        )
        -- This component renders nothing while bShowDebug=false. Keeping the
        -- component visible avoids engine-version-specific hidden tick gates.
        component:SetVisibility(true, false)
        component:SetHiddenInGame(false, false)
        component:SetComponentTickEnabled(true)
        component:Activate(true)
    end)
    if not ok or not valid(component) then
        if valid(component) then
            pcall(function() uevrUtils.detachAndDestroyComponent(component, true, true) end)
        end
        status.world_widget_failures = status.world_widget_failures + 1
        return false
    end
    status.world_widget_interaction = component
    ensure_world_widget_cursor_dot()
    return true
end

local function destroy_pose_anchor()
    destroy_world_widget_interaction()
    if valid(status.pose_anchor) then
        pcall(function() UEVR_UObjectHook.remove_motion_controller_state(status.pose_anchor) end)
        pcall(function() uevrUtils.detachAndDestroyComponent(status.pose_anchor, true, true) end)
    end
    status.pose_anchor = nil
    status.pose_state = nil
    status.pose_hand = nil
end

ensure_pose_anchor = function()
    if valid(status.pose_anchor)
        and status.pose_state ~= nil
        and status.pose_hand == status.hand then
        return true
    end

    local now = os.clock()
    if now < (status.next_pose_retry or 0.0) then return false end
    status.next_pose_retry = now + 1.0
    destroy_pose_anchor()

    local anchor, state = nil, nil
    local ok = pcall(function()
        anchor = uevrUtils.create_component_of_class(
            "Class /Script/Engine.SceneComponent",
            true,
            uevrUtils.get_transform(),
            false,
            nil,
            "AbioticVR_V23_1_PointerPose"
        )
        if not valid(anchor) then error("failed to create pointer pose anchor") end
        mark_local_only(anchor)
        state = UEVR_UObjectHook.get_or_add_motion_controller_state(anchor)
        if state == nil then error("UEVR returned no pointer motion state") end
        state:set_hand(AFVR_HANDS.physical(status.hand)) -- V346
        state:set_location_offset(raw_vec3(0.0, 0.0, 0.0))
        -- Identity keeps the controller's native aim basis. The -90-degree Z
        -- correction used by the visible hand mesh is intentionally absent.
        state:set_rotation_offset(raw_quat(0.0, 0.0, 0.0, 1.0))
        state:set_permanent(true)
    end)
    if not ok or not valid(anchor) or state == nil then
        if valid(anchor) then
            pcall(function() UEVR_UObjectHook.remove_motion_controller_state(anchor) end)
            pcall(function() uevrUtils.detachAndDestroyComponent(anchor, true, true) end)
        end
        status.pose_failures = status.pose_failures + 1
        return false
    end

    status.pose_anchor = anchor
    status.pose_state = state
    status.pose_hand = status.hand
    status.pose_anchor_creates = status.pose_anchor_creates + 1
    status.next_pose_retry = 0.0
    return true
end

local function destroy_hmd_anchor()
    if valid(status.hmd_anchor) then
        pcall(function() UEVR_UObjectHook.remove_motion_controller_state(status.hmd_anchor) end)
        pcall(function() uevrUtils.detachAndDestroyComponent(status.hmd_anchor, true, true) end)
    end
    status.hmd_anchor = nil
    status.hmd_state = nil
end

ensure_hmd_anchor = function()
    if valid(status.hmd_anchor) and status.hmd_state ~= nil then return true end
    local now = os.clock()
    if now < (status.next_hmd_retry or 0.0) then return false end
    status.next_hmd_retry = now + 1.0
    destroy_hmd_anchor()

    local anchor, state = nil, nil
    local ok = pcall(function()
        anchor = uevrUtils.create_component_of_class(
            "Class /Script/Engine.SceneComponent",
            true,
            uevrUtils.get_transform(),
            false,
            nil,
            "AbioticVR_V31_1_LiveHMDPointerView"
        )
        if not valid(anchor) then error("failed to create live HMD pointer reference") end
        mark_local_only(anchor)
        state = UEVR_UObjectHook.get_or_add_motion_controller_state(anchor)
        if state == nil then error("UEVR returned no live HMD pointer state") end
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
        status.hmd_failures = status.hmd_failures + 1
        return false
    end
    status.hmd_anchor = anchor
    status.hmd_state = state
    status.hmd_anchor_creates = status.hmd_anchor_creates + 1
    status.next_hmd_retry = 0.0
    return true
end

function M.setHand(hand)
    local selected = hand == Handed.Left and Handed.Left or Handed.Right
    if selected ~= status.hand then
        status.hand = selected
        status.next_pose_retry = 0.0
        destroy_pose_anchor()
    end
end

local function hide_world_widget_cursor_dot()
    if valid(status.world_widget_cursor_dot) then
        pcall(function() status.world_widget_cursor_dot:SetVisibility(false, true) end)
        pcall(function() status.world_widget_cursor_dot:SetHiddenInGame(true, true) end)
    end
end

local function submit_custom_miss()
    hide_world_widget_cursor_dot()
    status.world_widget_hovering = false
    status.world_widget_direct_hit_active = false
    if not valid(status.world_widget_interaction) then return false end
    local ok = pcall(function()
        custom_miss_result.bBlockingHit = false
        custom_miss_result.Distance = 0.0
        status.world_widget_interaction:SetCustomHitResult(custom_miss_result)
    end)
    if ok then
        status.world_widget_direct_misses = status.world_widget_direct_misses + 1
    else
        status.world_widget_direct_failures = status.world_widget_direct_failures + 1
    end
    return false
end

local function update_direct_world_widget_hit(origin, pointer_rotation)
    local target = status.world_widget_target
    local interaction = status.world_widget_interaction
    if not valid(target) or not valid(interaction) then return submit_custom_miss() end

    local center, panel_rotation, direction = nil, nil, nil
    local panel_normal, panel_right, panel_up = nil, nil, nil
    local scale, draw_size = nil, nil
    local prepared = pcall(function()
        center = target:K2_GetComponentLocation()
        panel_rotation = target:K2_GetComponentRotation()
        direction = kismet_math_library:GetForwardVector(pointer_rotation)
        panel_normal = kismet_math_library:GetForwardVector(panel_rotation)
        panel_right = kismet_math_library:GetRightVector(panel_rotation)
        panel_up = kismet_math_library:GetUpVector(panel_rotation)
        scale = target:K2_GetComponentScale()
        draw_size = target.DrawSize
    end)
    if not prepared or center == nil or direction == nil or panel_normal == nil
        or panel_right == nil or panel_up == nil or scale == nil or draw_size == nil then
        status.world_widget_direct_failures = status.world_widget_direct_failures + 1
        return submit_custom_miss()
    end

    local denominator = dot(direction, panel_normal)
    if math.abs(denominator) < 0.0001 then return submit_custom_miss() end
    local to_panel = vector_between(center, origin)
    local distance = dot(to_panel, panel_normal) / denominator
    if distance <= 0.0 or distance > 1000.0 then return submit_custom_miss() end

    local impact = point_on_ray(origin, direction, distance)
    local delta = vector_between(impact, center)
    local width_cm = math.abs(tonumber(draw_size.X) or 0.0)
        * math.abs(tonumber(scale.Y) or tonumber(scale.X) or 0.0)
    local height_cm = math.abs(tonumber(draw_size.Y) or 0.0)
        * math.abs(tonumber(scale.Z) or tonumber(scale.X) or 0.0)
    if width_cm <= 0.001 or height_cm <= 0.001 then return submit_custom_miss() end
    local u = 0.5 + dot(delta, panel_right) / width_cm
    local v = 0.5 - dot(delta, panel_up) / height_cm
    if u < 0.0 or u > 1.0 or v < 0.0 or v > 1.0 then return submit_custom_miss() end

    local hit_normal = denominator > 0.0 and {
        X = -(panel_normal.X or 0.0),
        Y = -(panel_normal.Y or 0.0),
        Z = -(panel_normal.Z or 0.0)
    } or {
        X = panel_normal.X or 0.0,
        Y = panel_normal.Y or 0.0,
        Z = panel_normal.Z or 0.0
    }
    local ok = pcall(function()
        custom_hit_result.bBlockingHit = true
        custom_hit_result.bStartPenetrating = false
        custom_hit_result.Time = distance / 1000.0
        custom_hit_result.Distance = distance
        custom_hit_result.Location = impact
        custom_hit_result.ImpactPoint = impact
        custom_hit_result.Normal = uevrUtils.vector(hit_normal.X, hit_normal.Y, hit_normal.Z)
        custom_hit_result.ImpactNormal = uevrUtils.vector(hit_normal.X, hit_normal.Y, hit_normal.Z)
        custom_hit_result.TraceStart = uevrUtils.vector(origin.X, origin.Y, origin.Z)
        custom_hit_result.TraceEnd = impact
        custom_hit_result.Component = target
        custom_hit_result.Actor = target:GetOwner()
        interaction:SetCustomHitResult(custom_hit_result)
    end)
    if not ok then
        status.world_widget_direct_failures = status.world_widget_direct_failures + 1
        return submit_custom_miss()
    end

    if ensure_world_widget_cursor_dot() then
        local cursor_location = uevrUtils.vector(
            (impact.X or 0.0) + hit_normal.X * 0.4,
            (impact.Y or 0.0) + hit_normal.Y * 0.4,
            (impact.Z or 0.0) + hit_normal.Z * 0.4
        )
        pcall(function()
            status.world_widget_cursor_dot:K2_SetWorldLocation(
                cursor_location,
                false,
                world_hit_result,
                false
            )
            status.world_widget_cursor_dot:SetVisibility(true, true)
            status.world_widget_cursor_dot:SetHiddenInGame(false, true)
        end)
    end
    status.world_widget_direct_hits = status.world_widget_direct_hits + 1
    status.world_widget_direct_hit_active = true
    return true
end

function M.updateMousePosition()
    local player_controller = uevr.api:get_player_controller(0)
    if player_controller == nil or not ensure_pose_anchor() then return false end

    if status.world_widget_active then
        if ensure_world_widget_interaction() then
            local location, rotation = nil, nil
            pcall(function()
                location = status.pose_anchor:K2_GetComponentLocation()
                rotation = status.pose_anchor:K2_GetComponentRotation()
            end)
            if location == nil or rotation == nil then
                status.world_widget_failures = status.world_widget_failures + 1
                return false
            end
            local offset = status.world_offset or { X = 0.0, Y = 0.0, Z = 0.0 }
            local world_origin = uevrUtils.vector(
                (location.X or 0.0) + (offset.X or 0.0),
                (location.Y or 0.0) + (offset.Y or 0.0),
                (location.Z or 0.0) + (offset.Z or 0.0)
            )
            pcall(function()
                -- Some Unreal builds reset these reflected properties after
                -- component registration. Refresh the small interaction state
                -- just before its tick, matching uevrlib's established path.
                status.world_widget_interaction.VirtualUserIndex = 99
                status.world_widget_interaction.PointerIndex = status.hand == Handed.Left and 1 or 2
                status.world_widget_interaction.TraceChannel = 3
                status.world_widget_interaction.InteractionDistance = 1000.0
                status.world_widget_interaction.InteractionSource = 3
                status.world_widget_interaction.bEnableHitTesting = true
                status.world_widget_interaction:K2_SetWorldLocation(
                    world_origin,
                    false,
                    world_hit_result,
                    false
                )
                status.world_widget_interaction:K2_SetWorldRotation(rotation, false, world_hit_result, false)
            end)
            -- V156: a fingertip near the screen aims the cursor (touch the screen)
            status.touch_active = false
            if status.touch_provider ~= nil and valid(status.world_widget_target) then
                pcall(function()
                    local tip = status.touch_provider()
                    if tip == nil then return end
                    local target = status.world_widget_target
                    local center = target:K2_GetComponentLocation()
                    local prot = target:K2_GetComponentRotation()
                    local n = kismet_math_library:GetForwardVector(prot)
                    local r = kismet_math_library:GetRightVector(prot)
                    local up = kismet_math_library:GetUpVector(prot)
                    local scale = target:K2_GetComponentScale()
                    local ds = target.DrawSize
                    local w = math.abs(tonumber(ds.X) or 0) * math.abs(tonumber(scale.Y) or tonumber(scale.X) or 0)
                    local h = math.abs(tonumber(ds.Y) or 0) * math.abs(tonumber(scale.Z) or tonumber(scale.X) or 0)
                    if w <= 0.001 or h <= 0.001 then return end
                    local function dotp(a, b) return a.X * b.X + a.Y * b.Y + a.Z * b.Z end
                    local side = dotp({ X = location.X - center.X, Y = location.Y - center.Y, Z = location.Z - center.Z }, n) >= 0 and 1 or -1
                    local d = { X = tip.X - center.X, Y = tip.Y - center.Y, Z = tip.Z - center.Z }
                    local depth = dotp(d, n) * side
                    local uu = 0.5 + dotp(d, r) / w
                    local vv = 0.5 - dotp(d, up) / h
                    status.touch_depth = depth
                    if uu < 0 or uu > 1 or vv < 0 or vv > 1 or depth > 6.0 or depth < -6.0 then return end
                    local nv = { X = n.X * side, Y = n.Y * side, Z = n.Z * side }
                    world_origin = uevrUtils.vector(tip.X + nv.X * 10, tip.Y + nv.Y * 10, tip.Z + nv.Z * 10)
                    rotation = kismet_math_library:Conv_VectorToRotator(uevrUtils.vector(-nv.X, -nv.Y, -nv.Z))
                    status.world_widget_interaction:K2_SetWorldLocation(world_origin, false, world_hit_result, false)
                    status.world_widget_interaction:K2_SetWorldRotation(rotation, false, world_hit_result, false)
                    status.touch_active = true
                end)
            end
            local direct_hit = update_direct_world_widget_hit(world_origin, rotation)
            local hovering = false
            pcall(function()
                hovering = valid(status.world_widget_interaction.HoveredWidgetComponent)
            end)
            status.world_widget_hovering = hovering
            if hovering then
                status.world_widget_hover_updates = status.world_widget_hover_updates + 1
            end
            status.updates = status.updates + 1
            return direct_hit
        end
        status.world_widget_failures = status.world_widget_failures + 1
        return false
    end

    local location, rotation, direction = nil, nil, nil
    local pose_ok = pcall(function()
        location = status.pose_anchor:K2_GetComponentLocation()
        rotation = status.pose_anchor:K2_GetComponentRotation()
        direction = kismet_math_library:GetForwardVector(rotation)
    end)
    if not pose_ok or location == nil or direction == nil then
        status.pose_failures = status.pose_failures + 1
        return false
    end

    if not ensure_hmd_anchor() then
        status.projection_failures = status.projection_failures + 1
        return false
    end
    local hmd_location, hmd_rotation = nil, nil
    local hmd_forward, hmd_right, hmd_up = nil, nil, nil
    local view_ok = pcall(function()
        hmd_location = status.hmd_anchor:K2_GetComponentLocation()
        hmd_rotation = status.hmd_anchor:K2_GetComponentRotation()
        hmd_forward = kismet_math_library:GetForwardVector(hmd_rotation)
        hmd_right = kismet_math_library:GetRightVector(hmd_rotation)
        hmd_up = kismet_math_library:GetUpVector(hmd_rotation)
    end)
    if not view_ok or hmd_location == nil or hmd_forward == nil
        or hmd_right == nil or hmd_up == nil then
        status.hmd_failures = status.hmd_failures + 1
        status.projection_failures = status.projection_failures + 1
        return false
    end
    -- V194: when UEVR moves the anchor with the grip pose, turn the ray to the aim pose
    local shared_v38 = _G.AbioticFactorVR_V38
    if aim_fix ~= nil and not (shared_v38 and shared_v38.afvr_pointer_aim == false) then
        local side = status.hand == Handed.Left and "L" or "R"
        pcall(function() aim_fix:sample(now_clock(), side, dot(direction, hmd_forward)) end)
        local turned = nil
        pcall(function()
            turned = aim_fix:direction(side, direction,
                kismet_math_library:GetRightVector(rotation), kismet_math_library:GetUpVector(rotation))
        end)
        if turned ~= nil then
            direction = turned
            status.aim_turned = (status.aim_turned or 0) + 1
        end
        status.aim_mode = aim_fix.mode or "deciding"
    end

    local viewport_x = status.viewport_x
    local viewport_y = status.viewport_y
    local viewport_scale = status.viewport_scale or 1.0
    local now = os.clock()
    if viewport_x == nil or viewport_y == nil or now >= (status.next_viewport_refresh or 0.0) then
        local viewport = nil
        pcall(function()
            viewport = WidgetLayoutLibrary:GetViewportSize(uevrUtils.get_world())
            viewport_scale = tonumber(WidgetLayoutLibrary:GetViewportScale(uevrUtils.get_world())) or 1.0
        end)
        viewport_x = viewport ~= nil and tonumber(viewport.X) or nil
        viewport_y = viewport ~= nil and tonumber(viewport.Y) or nil
        status.next_viewport_refresh = now + 1.0
    end
    if viewport_x == nil or viewport_y == nil or viewport_x <= 1.0 or viewport_y <= 1.0 then
        status.projection_failures = status.projection_failures + 1
        return false
    end
    status.viewport_x, status.viewport_y = viewport_x, viewport_y
    status.viewport_scale = math.max(0.01, viewport_scale)

    -- Intersect the controller ray with a plane centred on the live HMD view.
    -- The 45-degree vertical span matches the proven uevrlib viewport pointer
    -- mapping. The live viewport aspect keeps Slate input and the visible
    -- crosshair on the same coordinate system.
    local plane_distance = status.view_plane_distance_cm
    local plane_center = {
        X = (hmd_location.X or 0.0) + (hmd_forward.X or 0.0) * plane_distance,
        Y = (hmd_location.Y or 0.0) + (hmd_forward.Y or 0.0) * plane_distance,
        Z = (hmd_location.Z or 0.0) + (hmd_forward.Z or 0.0) * plane_distance
    }
    local plane_forward, plane_right, plane_up = hmd_forward, hmd_right, hmd_up
    local half_height = plane_distance * math.tan(math.rad(status.vertical_fov_degrees * 0.5))
    local half_width = half_height * viewport_x / viewport_y
    local placed = nil
    if plane_provider ~= nil then
        pcall(function() placed = plane_provider(viewport_x / viewport_y) end)
    end
    status.projection_mode = placed and "menu_panel_in_room" or "live_hmd_view_plane"
    if placed and placed.world == true then
        -- V230: the tilting tablet gives its screen in world space directly
        status.projection_mode = "tilting_tablet"
        plane_center = placed.center
        plane_forward, plane_right, plane_up = placed.away, placed.right, placed.up
        half_height, half_width = placed.half_height, placed.half_width
    elseif placed then
        local cm = 100.0 * (tonumber(placed.world_scale) or 1.0)
        local function to_world(p)
            return {
                X = hmd_right.X * p.x + hmd_up.X * p.y - hmd_forward.X * p.z,
                Y = hmd_right.Y * p.x + hmd_up.Y * p.y - hmd_forward.Y * p.z,
                Z = hmd_right.Z * p.x + hmd_up.Z * p.y - hmd_forward.Z * p.z
            }
        end
        local c = to_world(placed.center)
        plane_center = { X = hmd_location.X + c.X * cm, Y = hmd_location.Y + c.Y * cm, Z = hmd_location.Z + c.Z * cm }
        plane_forward, plane_right, plane_up = to_world(placed.away), to_world(placed.right), to_world(placed.up)
        half_height, half_width = placed.half_height * cm, placed.half_width * cm
    end
    -- where a ray meets the menu, as u,v (0..1 across it); nil = it does not
    local function menu_hit(from, along)
        local denominator = dot(along, plane_forward)
        if denominator <= 0.01 then return nil end
        local ray_distance = dot(vector_between(plane_center, from), plane_forward) / denominator
        if ray_distance <= 0.0 then return nil end
        local delta = vector_between(point_on_ray(from, along, ray_distance), plane_center)
        local hu = 0.5 + dot(delta, plane_right) / (2.0 * half_width)
        local hv = 0.5 - dot(delta, plane_up) / (2.0 * half_height)
        if hu ~= hu or hv ~= hv then return nil end
        return hu, hv
    end
    local u, v = menu_hit(location, direction)
    -- V221: never a stuck cursor. When the controller's ray cannot be used (it
    -- misses the menu, or the pose is frozen) the cursor follows where you look.
    if pointer_source ~= nil then
        local head_u, head_v = nil, nil
        if placed then head_u, head_v = menu_hit(hmd_location, hmd_forward) end
        local mode = shared_v38 and shared_v38.afvr_pointer_source or 1
        local ok_src, src, su, sv, changed = pcall(pointer_source_lib.choose, pointer_source, now, mode, u, v, direction, head_u, head_v)
        if ok_src then
            u, v = su, sv
            status.pointer_source = src
            status.pointer_source_switches = pointer_source.switches
            status.pointer_head_frames = pointer_source.head_frames
            status.pointer_frozen = pointer_source.frozen
            if changed and (status.pointer_source_logs or 0) < 12 then
                status.pointer_source_logs = (status.pointer_source_logs or 0) + 1
                print("[AbioticFactorVR-Pointer] MENU CURSOR now follows "..(src == "head"
                    and ("where you LOOK (" .. tostring(pointer_source.why) .. "); the trigger still clicks")
                    or "the RIGHT controller again").." | switches="..tostring(pointer_source.switches))
            end
        end
    end
    if u == nil or v == nil then
        status.projection_failures = status.projection_failures + 1
        return false
    end
    local unclamped_u, unclamped_v = u, v
    u = math.max(0.005, math.min(0.995, u))
    v = math.max(0.005, math.min(0.995, v))
    if u ~= unclamped_u or v ~= unclamped_v then
        status.projection_clamps = status.projection_clamps + 1
    end
    status.raw_u, status.raw_v = u, v
    if pointer_filter ~= nil then
        local filter_ok, fu, fv = pcall(pointer_filter.apply, pointer_filter, u, v, now)
        if filter_ok and fu ~= nil and fv ~= nil and fu == fu and fv == fv then
            u = math.max(0.005, math.min(0.995, fu))
            v = math.max(0.005, math.min(0.995, fv))
        end
    end
    local x, y = u * viewport_x, v * viewport_y
    local set_ok = true
    if status.enabled then
        set_ok = pcall(function() player_controller:SetMouseLocation(x, y) end)
    end
    if not set_ok then
        status.projection_failures = status.projection_failures + 1
        return false
    end
    status.last_x, status.last_y = x, y
    status.last_u, status.last_v = u, v
    status.updates = status.updates + 1
    return true
end

-- Compatibility entry point for older adapter calls. V23.5 intentionally has
-- no world-locked/full-menu projection path; viewport projection is permanent.
function M.setWorldLocked(_state, _distance_m, _size_m)
    return true
end

function M.setWorldWidgetInteraction(state)
    status.world_widget_active = state == true
    if not status.world_widget_active then
        destroy_world_widget_interaction()
        status.world_widget_target = nil
        status.world_widget_hovering = false
        return true
    end
    if not ensure_pose_anchor() then return false end
    return ensure_world_widget_interaction()
end

function M.setWorldWidgetTarget(component)
    status.world_widget_target = valid(component) and component or nil
    if status.world_widget_target == nil then submit_custom_miss() end
    return status.world_widget_target ~= nil
end

-- V156: fn() -> the right index fingertip (world) or nil; touching a screen clicks it
function M.setTouchProvider(fn)
    status.touch_provider = type(fn) == "function" and fn or nil
end

-- V156: is the finger aiming at the screen right now, and how far in front of it (cm)
function M.getTouch()
    return status.world_widget_active == true and status.touch_active == true, status.touch_depth
end

function M.setWorldOffset(offset)
    if type(offset) ~= "table" then
        status.world_offset = { X = 0.0, Y = 0.0, Z = 0.0 }
        return
    end
    status.world_offset = {
        X = tonumber(offset.X) or 0.0,
        Y = tonumber(offset.Y) or 0.0,
        Z = tonumber(offset.Z) or 0.0
    }
end

local pointer_key = nil
local function left_mouse_key()
    if pointer_key == nil then
        pointer_key = uevrUtils.get_reuseable_struct_object("ScriptStruct /Script/InputCore.Key")
        pointer_key.KeyName = uevrUtils.fname_from_string("LeftMouseButton")
    end
    return pointer_key
end

function M.pointerPress()
    if not status.world_widget_active or not ensure_world_widget_interaction() then return false end
    local hovering = false
    pcall(function() hovering = valid(status.world_widget_interaction.HoveredWidgetComponent) end)
    status.world_widget_hovering = hovering
    local can_activate = hovering or status.world_widget_direct_hit_active == true
    if not can_activate then
        status.world_widget_press_misses = status.world_widget_press_misses + 1
        return false
    end
    -- Some Abiotic inventory controls commit only when Slate receives a full
    -- click in one interaction callback. Keep the custom controller hit and
    -- emit the down/up pair together.
    pcall(function()
        if status.world_widget_interaction.SimulatePointerMovement ~= nil then
            status.world_widget_interaction:SimulatePointerMovement()
        end
    end)
    local ok = pcall(function()
        status.world_widget_interaction:PressPointerKey(left_mouse_key())
        status.world_widget_interaction:ReleasePointerKey(left_mouse_key())
    end)
    if ok then
        status.world_widget_presses = status.world_widget_presses + 1
        status.world_widget_click_activations = status.world_widget_click_activations + 1
    end
    return ok
end

function M.pointerRelease()
    if not status.world_widget_active or not ensure_world_widget_interaction() then return false end
    return pcall(function()
        status.world_widget_interaction:ReleasePointerKey(left_mouse_key())
    end)
end

function M.enable(state)
    status.enabled = state == true
    if not status.enabled and not status.reticle_tracking then
        destroy_pose_anchor()
        destroy_hmd_anchor()
    else
        ensure_pose_anchor()
        ensure_hmd_anchor()
    end
end

function M.setReticleTrackingEnabled(state)
    status.reticle_tracking = state == true
    if not status.reticle_tracking and not status.enabled then
        destroy_pose_anchor()
        destroy_hmd_anchor()
    elseif status.reticle_tracking then
        ensure_pose_anchor()
        ensure_hmd_anchor()
    end
end

function M.isEnabled()
    return status.enabled == true
end

-- V94: analogue trigger (0-1) of the pointer hand, as often as it is read.
function M.setTrigger(value)
    if pointer_filter ~= nil then pointer_filter:trigger(value, os.clock()) end
end

function M.setPlaneProvider(fn)
    plane_provider = type(fn) == "function" and fn or nil
end

function M.setFilter(steady, smooth)
    if pointer_filter == nil then return false end
    pointer_filter.settings.steady = steady ~= false
    pointer_filter.settings.smooth = math.max(0.0, math.min(1.0, tonumber(smooth) or 0.6))
    return true
end

function M.getFilter()
    return pointer_filter
end

function M.getStatus()
    return status
end

uevrUtils.registerPreLevelChangeCallback(function()
    status.enabled = false
    status.reticle_tracking = false
    M.setWorldLocked(false)
    M.setWorldWidgetInteraction(false)
    destroy_pose_anchor()
    destroy_hmd_anchor()
end)

uevr.params.sdk.callbacks.on_script_reset(function()
    status.enabled = false
    status.reticle_tracking = false
    M.setWorldLocked(false)
    M.setWorldWidgetInteraction(false)
    destroy_pose_anchor()
    destroy_hmd_anchor()
end)

uevr.sdk.callbacks.on_pre_engine_tick(function(_engine, _delta)
    if status.enabled or status.reticle_tracking then M.updateMousePosition() end
end)

return M
