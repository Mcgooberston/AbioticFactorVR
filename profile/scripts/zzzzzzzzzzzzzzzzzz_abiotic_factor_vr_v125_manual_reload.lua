if not pcall(require,"libs/abiotic_build") or type(rawget(_G,"AFVR_LOG_INFO"))~="function" then rawset(_G,"AFVR_LOG_INFO",function(s) uevr.params.functions.log_info(s) end) end -- V344: one log for every script (libs/abiotic_build.lua)
-- Abiotic Factor VR V125: manual reload (the rules are in libs/abiotic_manual_reload.lua).
-- This file is the game side: where the magazine, slide and left shoulder are,
-- the magazine you hold, and the game's own reload when a new one goes in.
local TAG="[AbioticFactorVR-V125-ManualReload] "
local function log(m)
    local s=TAG..tostring(m)
    local ok=pcall(function() AFVR_LOG_INFO(s) end)
    if not ok then print(s) end
end

local ok_u,u=pcall(require,"libs/uevr_utils")
local ok_c,controllers=pcall(require,"libs/controllers")
local ok_l,lib=pcall(require,"libs/abiotic_manual_reload")
local ok_m,LM=pcall(require,"libs/abiotic_left_mount") -- V130: UEVR-tracked, unmirrored left-hand mount
if not ok_m then LM=nil end
if not ok_u or not ok_c or not ok_l or type(lib)~="table" then
    log("unavailable: "..tostring(not ok_l and lib or (not ok_c and controllers or u)));return
end
local api=uevr.api
local vr=uevr.params.vr
local callbacks=uevr.sdk.callbacks
local SHARED=_G.AbioticFactorVR_V38
if type(SHARED)~="table" then SHARED={};_G.AbioticFactorVR_V38=SHARED end
local LEFT=(Handed and Handed.Left) or 0
local RIGHT=(Handed and Handed.Right) or 1
local WORLD,COMPONENT=0,1
local LB,X_BUTTON=0x0100,0x4000

local G={proxy=nil,source=nil,asset=nil,pawn=nil,gun=nil,cache={},hide=false,hand=nil,falling={},
    slide_rest=nil,slide_pull=nil,pending=nil,press_x=0,our_reload_until=-1,f=nil,errors=0,
    vec=nil,quat=nil,hvec=nil,hquat=nil,was_shoulder=false,report=0,km=nil,on=false}

local function valid(o)
    if o==nil then return false end
    local ok,v=pcall(function() return u.getValid(o) end)
    return ok and v~=nil
end
local function addr(o) if o==nil then return nil end local ok,a=pcall(function() return o:get_address() end);return ok and a or nil end
local function peek(o,k) local ok,v=pcall(function() return o[k] end);if ok then return v end;return nil end
local function fname(s) return u.fname_from_string(s) end
local function xyz(v) if v==nil then return nil end return {X=tonumber(v.X) or 0,Y=tonumber(v.Y) or 0,Z=tonumber(v.Z) or 0} end
local function add(a,b,k) k=k or 1;return {X=a.X+b.X*k,Y=a.Y+b.Y*k,Z=a.Z+b.Z*k} end
local function err(where,e)
    G.errors=G.errors+1
    if G.errors<=12 then log("error in "..where..": "..tostring(e)) end
end
local function bone_name(b)
    local n=nil
    pcall(function() n=b:to_string() end)
    return tostring(n or b)
end
local function now() return os.clock() end

-- ---- the gun ------------------------------------------------------------------
local EXCLUDE={"shotgun","crossbow","bow","revolver","magnum","laser","thrower","vacuum","flare","nail","spray","launcher",
    "pipe","quill","scrap","makeshift","antique","blunderbuss"} -- V138: no physical reload for these
local function family(asset)
    local l=string.lower(tostring(asset or ""))
    for _,x in ipairs(EXCLUDE) do if l:find(x,1,true) then return nil end end
    if l:find("rifle",1,true) or l:find("smg",1,true) or l:find("carbine",1,true) or l:find("assault",1,true) then return "rifle" end
    if l:find("pistol",1,true) or l:find("handgun",1,true) or l:find("9mm",1,true) then return "pistol" end
    return nil
end

-- Bones of the visible gun, once per weapon model.
local function gun_info(proxy,asset)
    local k=tostring(asset)
    local info=G.cache[k]
    if info then return info end
    info={family=family(asset),names={}}
    pcall(function()
        local n=tonumber(proxy:GetNumBones()) or 0
        for i=0,n-1 do
            local b=proxy:GetBoneName(i);local s=bone_name(b)
            info.names[#info.names+1]=s
            local l=string.lower(s)
            if i>0 and not info.mag and not l:find("magnum",1,true)
                and (l=="mag" or l:find("magazine",1,true) or l:find("^mag[_%d%.]") or l:find("[_%.]mag$") or l:find("[_%.]mag[_%d%.]") or l:find("clip",1,true) or l:find("drum",1,true)) then
                info.mag=s
            end
            if i>0 and not info.slide and (l:find("slide",1,true) or l:find("bolt",1,true) or l:find("charg",1,true) or l:find("pump",1,true)) then
                info.slide=s
            end
        end
    end)
    -- V138: only guns whose model really has a magazine to pull (the name-only
    -- fallback brought in the pipe pistol and the quill rifle), and never the
    -- excluded kinds (shotguns, pipe pistol, scrapshot with or without light).
    local excluded=false
    do local l=string.lower(tostring(asset or ""));for _,x in ipairs(EXCLUDE) do if l:find(x,1,true) then excluded=true end end end
    info.on=info.mag~=nil and not excluded
    -- V279: crossbows reload by hand their own way (libs/abiotic_manual_reload.lua, "bow"):
    -- the bolt is what comes from the shoulder, the string is what is pulled. Bones from the
    -- game's models: office crossbow root_crossbow / trigger / latch / string / xbowbolt / body;
    -- lodestone crossbow Handle / Trigger / Magazine / String.
    do
        local l=string.lower(tostring(asset or ""))
        if l:find("crossbow",1,true) or l:find("magbow",1,true) then
            local str,bolt,magb=nil,nil,nil
            for i,s in ipairs(info.names) do
                local b=string.lower(s)
                if i>1 then
                    if not str and b:find("string",1,true) then str=s end
                    if not bolt and (b:find("bolt",1,true) or b:find("arrow",1,true)) then bolt=s end
                    if not magb and b:find("mag",1,true) then magb=s end
                end
            end
            if str then
                info.bow=true;info.slide=str;info.mag=bolt or magb
                info.on=true
            end
        end
    end
    G.cache[k]=info
    local list=table.concat(info.names,",",1,math.min(#info.names,48))
    log(string.format("GUN | asset=%s | manual_reload=%s | magazine_bone=%s | slide_bone=%s | family=%s | crossbow=%s | bones(%d)=%s",
        tostring(asset):match("[^/%.]+$") or tostring(asset),tostring(info.on),tostring(info.mag),tostring(info.slide),tostring(info.family),tostring(info.bow==true),#info.names,list))
    -- V247: this gun's own reload sounds, loaded now so the first reload has them
    if info.on and type(SHARED.afvrGunSoundPrepare)=="function" then pcall(SHARED.afvrGunSoundPrepare,asset) end
    return info
end

local function controller(hand)
    local c=nil
    pcall(function() c=controllers.getController(hand,true) end)
    return valid(c) and c or nil
end

-- V126: the palm of the VISIBLE left hand (the arm mesh's l_hand bone, 60% of
-- the way to the middle finger). The controller itself is elsewhere (V125: the
-- magazine floated where the hidden body hand would be).
local function left_arm()
    local h=nil
    pcall(function() h=package.loaded["libs/hands"].getHandComponent(LEFT,"Arms") end)
    return valid(h) and h or nil
end
local function palm()
    local h=left_arm()
    if not h then return nil,nil end
    local k=addr(h)
    if G.palm_key~=k then
        G.palm_key=k;G.palm_bones=nil
        pcall(function()
            local mid=nil
            local n=tonumber(h:GetNumBones()) or 0
            for i=0,n-1 do
                local s=bone_name(h:GetBoneName(i));local l=string.lower(s)
                if not mid and l:find("middle",1,true) and not (l:find("right",1,true) or l:match("_r$") or l:match("^r_") or l:match("_r_")) then mid=s end
            end
            G.palm_bones={hand=fname("l_hand"),mid=mid and fname(mid) or nil,mid_name=mid}
        end)
    end
    local b=G.palm_bones
    if not b then return nil,nil end
    local p=nil
    pcall(function()
        local a=xyz(h:GetSocketLocation(b.hand))
        if b.mid then
            local m=xyz(h:GetSocketLocation(b.mid))
            p={X=a.X+(m.X-a.X)*0.6,Y=a.Y+(m.Y-a.Y)*0.6,Z=a.Z+(m.Z-a.Z)*0.6}
        else p=a end
    end)
    if p and not G.palm_logged then
        G.palm_logged=true
        local c=controller(LEFT);local cl=c and xyz(c:K2_GetComponentLocation())
        local dcm=cl and math.sqrt((p.X-cl.X)^2+(p.Y-cl.Y)^2+(p.Z-cl.Z)^2) or -1
        log(string.format("LEFT PALM | hand_bone=l_hand | middle_bone=%s | palm_to_controller_cm=%.0f",tostring(b.mid_name),dcm))
    end
    return p,h
end

-- Left hand over the left shoulder (room space, metres, relative to the head).
SHARED.afvrLeftPalm=function() local p=palm();return p end -- V169: the flick reload's rounds sit where magazines do
local function rotate(q,v)
    local ux,uy,uz,w=q.x,q.y,q.z,q.w
    local tx=2*(uy*v.z-uz*v.y);local ty=2*(uz*v.x-ux*v.z);local tz=2*(ux*v.y-uy*v.x)
    return {x=v.x+w*tx+(uy*tz-uz*ty),y=v.y+w*ty+(uz*tx-ux*tz),z=v.z+w*tz+(ux*ty-uy*tx)}
end
local function at_shoulder()
    local ok,res=pcall(function()
        G.vec=G.vec or UEVR_Vector3f.new();G.quat=G.quat or UEVR_Quaternionf.new()
        G.hvec=G.hvec or UEVR_Vector3f.new();G.hquat=G.hquat or UEVR_Quaternionf.new()
        vr.get_pose(vr.get_hmd_index(),G.hvec,G.hquat)
        vr.get_pose(vr.get_left_controller_index(),G.vec,G.quat)
        local f=rotate(G.hquat,{x=0,y=0,z=-1})
        local n=math.sqrt(f.x*f.x+f.z*f.z);if n<0.05 then return false end
        local fx,fz=f.x/n,f.z/n
        local rx,ry,rz=G.vec.x-G.hvec.x,G.vec.y-G.hvec.y,G.vec.z-G.hvec.z
        local ahead=rx*fx+rz*fz
        local side=rx*(-fz)+rz*fx     -- + right, - left
        local below=-ry
        return side<=-0.06 and side>=-0.50 and below>=-0.15 and below<=0.45 and ahead<=0.15 and ahead>=-0.40
    end)
    return ok and res==true
end

-- ---- what the lib asks for -------------------------------------------------
-- V176: the left trigger read straight from the controller (another script zeroes
-- the gamepad's left trigger before this one sees it: "left trigger isn't working")
local function left_trigger()
    local on=false
    pcall(function()
        G.trig_handle=G.trig_handle or vr.get_action_handle("/actions/default/in/Trigger")
        on=vr.is_action_active(G.trig_handle,vr.get_left_joystick_source())==true
    end)
    return on
end
SHARED.afvrLeftTrigger=left_trigger
-- V173: the game's own sounds for the magazine reload (the flick-reload script sets this up)
local function gun_sound(action)
    if type(SHARED.afvrGunSound)~="function" then return end
    -- V312: a crossbow plays its own string and bolt sounds and nothing borrowed (libs/abiotic_gun_sounds)
    local loc=nil
    pcall(function() local l=G.proxy:K2_GetComponentLocation();loc={X=l.X,Y=l.Y,Z=l.Z} end)
    pcall(SHARED.afvrGunSound,action,G.asset,loc)
end
local function haptic(kind)
    if kind=="insert" then gun_sound("mag_in") elseif kind=="rack" then gun_sound("rack") elseif kind=="drop" then gun_sound("drop") end
    local function buzz(hand,delay,dur,freq,amp) pcall(function() u.triggerHapticVibration(hand,delay,dur,freq,amp) end) end
    if kind=="grab" then buzz(LEFT,0,0.04,200,0.45)
    elseif kind=="insert" then buzz(LEFT,0,0.07,120,0.9);buzz(RIGHT,0,0.06,120,0.6)
    elseif kind=="rack" then buzz(LEFT,0,0.05,150,0.8);buzz(RIGHT,0,0.05,150,0.7)
    elseif kind=="empty" then buzz(LEFT,0,0.03,300,0.3);buzz(LEFT,0.09,0.03,300,0.3)
    elseif kind=="zone" then buzz(LEFT,0,0.015,250,0.2)
    elseif kind=="drop" then buzz(LEFT,0,0.02,200,0.25) end
end

local function hide_gun_mag()
    local info=G.info
    if not info or not info.mag or not valid(G.proxy) then return end
    pcall(function() G.proxy:SetBoneScaleByName(fname(info.mag),u.vector(0.001,0.001,0.001),COMPONENT) end)
end
local function show_gun_mag()
    local info=G.info
    if not info or not info.mag or not valid(G.proxy) then return end
    local done=false
    if valid(G.source) and G.proxy.CopyPoseFromSkeletalComponent~=nil then
        done=pcall(function() G.proxy:CopyPoseFromSkeletalComponent(G.source) end)
    end
    if not done and G.mag_scale then
        pcall(function() G.proxy:SetBoneScaleByName(fname(info.mag),u.vector(G.mag_scale.X,G.mag_scale.Y,G.mag_scale.Z),COMPONENT) end)
    end
end
local function gun_mag(show)
    if show then G.hide=false;show_gun_mag();return true end
    local info=G.info
    if info and info.mag and valid(G.proxy) then
        pcall(function() G.mag_scale=xyz(G.proxy:GetBoneTransformByName(fname(info.mag),COMPONENT).Scale3D) end)
    end
    G.hide=true;hide_gun_mag()
    gun_sound("mag_out")
    return true
end

local function destroy(c) if valid(c) then pcall(function() u.detachAndDestroyComponent(c,true,true) end) end end

-- Where the magazine well is (world).
local function well(rc_loc,fwd,up)
    local info=G.info
    if info and info.mag and valid(G.proxy) then
        local p=nil;pcall(function() p=xyz(G.proxy:GetSocketLocation(fname(info.mag))) end)
        if p then return p end
    end
    if not rc_loc or not fwd or not up then return nil end
    if info and info.family=="rifle" then return add(add(rc_loc,fwd,12),up,-9) end
    return add(add(rc_loc,fwd,1),up,-9)
end
local function slide_point(rc_loc,fwd,up)
    local info=G.info
    if info and info.slide and valid(G.proxy) then
        local p=nil;pcall(function() p=xyz(G.proxy:GetSocketLocation(fname(info.slide))) end)
        if p then return p end
    end
    if not rc_loc or not fwd or not up then return nil end
    if info and info.family=="rifle" then return add(add(rc_loc,fwd,5),up,7) end
    return add(add(rc_loc,fwd,0),up,8)
end

-- The magazine in the left hand: the gun's own magazine (a copy of the gun with
-- everything but the magazine bone shrunk away), or a plain block for guns
-- whose model has no magazine bone.
-- V129: the magazine hangs from a pivot at the palm of the tracked VR left hand.
-- The Public Page "MAGAZINE IN YOUR HAND" buttons move / turn that pivot.
local function drop_pivot()
    destroy(G.pivot);G.pivot=nil;G.pivot_base=nil;G.fit_key=nil
    -- V135: and the hand opens again
    if G.gripped then G.gripped=false;pcall(function() if type(SHARED.afvrLeftGrip)=="function" then SHARED.afvrLeftGrip(false) end end) end
end
local function apply_fit()
    if not valid(G.pivot) or not G.pivot_base then return end
    -- V137: each gun its own place
    local f=nil
    pcall(function() if type(SHARED.afvrMagFit)=="function" then f=SHARED.afvrMagFit() end end)
    f=f or SHARED.afvr_mag_fit
    local l=type(f)=="table" and type(f.loc)=="table" and f.loc or {}
    local r=type(f)=="table" and type(f.rot)=="table" and f.rot or {}
    local lx,ly,lz=tonumber(l.X) or 0,tonumber(l.Y) or 0,tonumber(l.Z) or 0
    local rp,ry,rr=tonumber(r.Pitch) or 0,tonumber(r.Yaw) or 0,tonumber(r.Roll) or 0
    local key=string.format("%.2f,%.2f,%.2f,%.1f,%.1f,%.1f",lx,ly,lz,rp,ry,rr)
    if key==G.fit_key then return end
    G.fit_key=key
    local b=G.pivot_base
    -- V133: the buttons move it in real cm (one relative unit on the scaled bone socket is not 1 cm)
    local k=1/(G.pivot_unit or 1)
    pcall(function() G.pivot:K2_SetRelativeLocationAndRotation(u.vector(b.X+lx*k,b.Y+ly*k,b.Z+lz*k),u.rotator(rp,ry,rr),false,{},true) end)
end
local function hand_mag(kind)
    if kind==nil then destroy(G.hand);G.hand=nil;drop_pivot();G.preview=false;return true end
    destroy(G.hand);G.hand=nil;drop_pivot();G.preview=false
    local lc=controller(LEFT)
    if not lc then return false end
    local palm_at,arm=palm()
    local palm=palm_at or xyz(lc:K2_GetComponentLocation())
    -- V130: hang it from the left mount (scale 1, tracked by UEVR). The VR hand
    -- mesh is mirrored; children of it turned the wrong way.
    -- V131: mounted like a held item in the left hand: on the core's left wrist
    -- anchor of the tracked VR hand, with a relative place and a relative scale
    -- for that parent (V130's UEVR mount moved differently from held items).
    local anchor=nil
    pcall(function() if type(SHARED.afvrLeftAnchor)=="function" then anchor=SHARED.afvrLeftAnchor() end end)
    if not valid(anchor) then anchor=nil end
    local hand_comp=anchor or arm or lc
    local holder=nil
    local pok,perr=pcall(function()
        local pv=u.create_component_of_class("Class /Script/Engine.SceneComponent",true,u.get_transform(),false,nil,"AbioticVR_V129_MagPivot")
        if not valid(pv) then error("pivot not created") end
        -- V132: on the LIVE l_hand bone of the tracked hand, so turning the wrist
        -- turns it in the palm (the anchor is a still copy of that bone's rest place).
        local lhand=anchor and peek(anchor,"AttachParent") or nil
        local frame=nil
        if valid(lhand) then
            pv:K2_AttachTo(lhand,fname("l_hand"),0,false)
            frame=lhand:GetSocketTransform(fname("l_hand"),0)
            hand_comp=lhand
        else
            pv:K2_AttachTo(hand_comp,fname("None"),0,false)
            frame=hand_comp:K2_GetComponentToWorld()
        end
        G.km=G.km or u.find_default_instance("Class /Script/Engine.KismetMathLibrary")
        local rl=G.km:InverseTransformLocation(frame,u.vector(palm.X,palm.Y,palm.Z))
        rl={X=rl.X,Y=rl.Y,Z=rl.Z}
        pv:K2_SetRelativeLocationAndRotation(u.vector(rl.X,rl.Y,rl.Z),u.rotator(0,0,0),false,{},true)
        -- V133: scale 1 in the world against the real parent (the bone socket is scaled)
        pv:SetWorldScale3D(u.vector(1,1,1))
        G.pivot_unit=1
        pcall(function()
            local sc=frame.Scale3D
            local a=(math.abs(sc.X)+math.abs(sc.Y)+math.abs(sc.Z))/3
            if a>1e-4 then G.pivot_unit=a end
        end)
        G.pivot,G.pivot_base=pv,{X=rl.X,Y=rl.Y,Z=rl.Z}
        holder=pv
    end)
    if not pok or not holder then err("magazine pivot",perr);drop_pivot();holder=hand_comp end
    local info=G.info
    local c=nil
    if info and info.mag and valid(G.source) and valid(G.proxy) then
        local ok,e=pcall(function()
            -- V279: a crossbow's bolt is taken from the model's own rest pose (the empty
            -- crossbow the game shows may have its bolt shrunk away or moved)
            local bow=info.bow==true
            c=u.createPoseableMeshFromSkeletalMesh(G.source,{useDefaultPose=bow,showDebug=false,tag="AbioticVR_V125_Magazine"})
            if not valid(c) then error("copy not created") end
            pcall(function() c:SetCollisionEnabled(0,false) end)
            pcall(function() c:SetCastShadow(false) end)
            c:K2_SetWorldTransform(G.proxy:K2_GetComponentToWorld(),false,{},true)
            if bow then pcall(function() c:ResetAllBoneTransforms() end) else pcall(function() c:CopyPoseFromSkeletalComponent(G.source) end) end
            local mag=fname(info.mag)
            local cs=c:GetBoneTransformByName(mag,COMPONENT)
            c:SetBoneScaleByName(c:GetBoneName(0),u.vector(0.001,0.001,0.001),COMPONENT)
            c:SetBoneTransformByName(mag,cs,COMPONENT)
            -- V135: ONE hand pose for every magazine (pulled out of the gun or taken
            -- from the shoulder): the magazine bone is put exactly on the palm pivot,
            -- facing the pivot's way. The Public Page buttons turn / move the pivot,
            -- so a setting made once fits both. (Before, it kept the gun's angle at
            -- the moment of the grab, so the two never matched.)
            local half=0
            G.km=G.km or u.find_default_instance("Class /Script/Engine.KismetMathLibrary")
            local km=G.km
            local sv=c:K2_GetComponentScale()
            local sc=(math.abs(sv.X)+math.abs(sv.Y)+math.abs(sv.Z))/3
            local bt=c:GetSocketTransform(mag,2) -- magazine bone in the copy's own space
            local bl=bt.Translation
            local bone=km:MakeTransform(u.vector(bl.X*sc,bl.Y*sc,bl.Z*sc),u.rotatorFromQuat(bt.Rotation.X,bt.Rotation.Y,bt.Rotation.Z,bt.Rotation.W),u.vector(1,1,1))
            local hl,hr=holder:K2_GetComponentLocation(),holder:K2_GetComponentRotation()
            local want=km:MakeTransform(u.vector(hl.X,hl.Y,hl.Z),hr,u.vector(1,1,1))
            local w=km:ComposeTransforms(km:InvertTransform(bone),want)
            local wr=u.rotatorFromQuat(w.Rotation.X,w.Rotation.Y,w.Rotation.Z,w.Rotation.W)
            c:K2_SetWorldTransform(km:MakeTransform(w.Translation,wr,u.vector(sc,sc,sc)),false,{},true)
            local attached=c:K2_AttachTo(holder,fname("None"),1,false)
            if (G.attach_logs or 0)<4 then
                G.attach_logs=(G.attach_logs or 0)+1
                local hn="?";pcall(function() hn=holder:get_fname():to_string() end)
                log("MAGAZINE in the left hand | attached_to="..hn.." | attached="..tostring(attached).." | middle_held_cm_below_top="..half.." | wrist_bone_scale="..string.format("%.3f",G.pivot_unit or -1))
            end
            c:SetVisibility(true,true);c:SetHiddenInGame(false,true)
        end)
        if not ok then err("magazine copy",e);destroy(c);c=nil end
    end
    if not c then
        local ok,e=pcall(function()
            c=u.createStaticMeshComponent("StaticMesh /Engine/BasicShapes/Cube.Cube",{visible=true,collisionEnabled=false,tag="AbioticVR_V125_Magazine"})
            if not valid(c) then error("block not created") end
            pcall(function() c:SetCastShadow(false) end)
            -- V135: the same hand pose every time (the palm pivot's place and turn)
            local hl,hr=holder:K2_GetComponentLocation(),holder:K2_GetComponentRotation()
            c:SetWorldScale3D(u.vector(0.03,0.025,0.11))
            c:K2_SetWorldLocationAndRotation(u.vector(hl.X,hl.Y,hl.Z),hr,false,{},true)
            c:K2_AttachTo(holder,fname("None"),1,false)
        end)
        if not ok then err("magazine block",e);destroy(c);return false end
    end
    -- V134: plain, undistorted surfaces like held items. The game gun's
    -- view-model shaders drew the magazine toward the game's invisible
    -- first-person arms and over our own arms and body.
    pcall(function() if type(SHARED.afvrAlignMaterials)=="function" then SHARED.afvrAlignMaterials(c) end end)
    G.hand=c;G.hand_at=now()
    apply_fit()
    -- V135: the left hand closes around it (support-grip finger pose)
    pcall(function() if type(SHARED.afvrLeftGrip)=="function" then G.gripped=SHARED.afvrLeftGrip(true) end end)
    return true
end

local function drop()
    local c=G.hand;G.hand=nil
    if not valid(c) then drop_pivot();return end
    pcall(function() c:K2_DetachFromComponent(1,1,1,true) end)
    drop_pivot()
    G.falling[#G.falling+1]={c=c,t=0,vz=0}
end
local function fall_frame(dt)
    for i=#G.falling,1,-1 do
        local f=G.falling[i]
        f.t=f.t+dt;f.vz=f.vz-980*dt
        local gone=f.t>0.8 or not valid(f.c)
        if not gone then
            pcall(function()
                local p=xyz(f.c:K2_GetComponentLocation())
                f.c:K2_SetWorldLocation(u.vector(p.X,p.Y,p.Z+f.vz*dt),false,{},true)
            end)
        else
            destroy(f.c);table.remove(G.falling,i)
        end
    end
end

local function apply_slide()
    local info=G.info
    if not info or not info.slide or not G.slide_rest or not valid(G.proxy) then return end
    pcall(function()
        local p=G.slide_rest
        if G.slide_pull and G.slide_pull>0 and info.bow and G.bow_loaded and G.bow_loaded.string then
            -- V279: toward where the game itself holds the string when loaded (seen on this crossbow)
            local k=math.min(1,G.slide_pull/lib.BOW_MAX)
            local q=G.bow_loaded.string
            p={X=p.X+(q.X-p.X)*k,Y=p.Y+(q.Y-p.Y)*k,Z=p.Z+(q.Z-p.Z)*k}
        elseif G.slide_pull and G.slide_pull>0 and G.slide_dir then
            p=add(p,G.slide_dir,-G.slide_pull)
        end
        G.proxy:SetBoneLocationByName(fname(info.slide),u.vector(p.X,p.Y,p.Z),COMPONENT)
    end)
end
local function slide(pull)
    local info=G.info
    if not info or not info.slide or not valid(G.proxy) then return end
    if pull==nil then
        -- V279: a cocked crossbow's string stays back until the game has loaded it
        if info.bow and G.bow_wait then G.slide_pull=lib.BOW_MAX;apply_slide();return end
        G.slide_pull=nil;apply_slide();G.slide_rest=nil;return
    end
    if not G.slide_rest then
        pcall(function() G.slide_rest=xyz(G.proxy:GetBoneLocationByName(fname(info.slide),COMPONENT)) end)
        -- the hand's "back" in the gun's own axes
        pcall(function()
            G.km=G.km or u.find_default_instance("Class /Script/Engine.KismetMathLibrary")
            local rc=controller(RIGHT)
            G.slide_dir=xyz(G.km:InverseTransformDirection(G.proxy:K2_GetComponentToWorld(),rc:GetForwardVector()))
        end)
    end
    G.slide_pull=pull
    apply_slide()
end

local function weapon() return valid(G.pawn) and peek(G.pawn,"ItemInHand_BP") or nil end
local function rounds()
    local w=weapon()
    return w and tonumber(peek(w,"CurrentRoundsInMagazine")) or nil
end
local function inventory()
    local w=weapon()
    if not valid(w) then return nil end
    local has,count,ammo={},{},{}
    local ok,e=pcall(function() w:InventoryHasAmmoForCurrentWeapon(false,has,count,ammo) end)
    if not ok then err("inventory check",e);return nil end
    G.last_count=count.result
    if has.result==nil then return nil end
    return has.result==true
end

-- A new magazine went in: the game's own reload, which takes the ammo from the inventory.
local function reload()
    local w=weapon()
    local before=rounds()
    local method="button"
    local auth=false
    if not pcall(function() auth=G.pawn:HasAuthority()==true end) then auth=tonumber(peek(G.pawn,"Role"))==3 end
    if auth and valid(G.pawn) then
        local ok,e=pcall(function() G.pawn:TryReloadGunMagazine(false,false,{}) end)
        if ok then method="direct" else err("direct reload",e) end
    end
    -- V314: not the host ("manually reloading does everything visually correct but doesn't
    -- actually reload", five of five on the PC that joined): the reload was started by pressing
    -- the game's reload BUTTON for it, which did nothing there. Now the game's own reload is
    -- started directly (ReloadWeapon - what that button runs, read in the game's blueprint);
    -- the button is only pressed if that call cannot be made.
    if method=="button" and valid(G.pawn) then
        local ok,e=pcall(function() G.pawn:ReloadWeapon() end)
        if ok then method="game reload";G.our_reload_until=now()+6 else err("game reload",e) end
    end
    if method=="button" then G.press_x=4;G.our_reload_until=now()+6 end
    G.pending={at=now(),before=before,method=method,max=w and tonumber(peek(w,"MaxMagazineSize")) or nil,count=G.last_count}
    if G.info and G.info.bow then G.bow_wait=now() end -- V279
    return method
end

local R=lib.new({log=log,haptic=haptic,gun_mag=gun_mag,hand_mag=hand_mag,drop=drop,slide=slide,inventory=inventory,reload=reload})
SHARED.afvrManualReload=R

-- Pose copies (shots, game reloads) reset the gun's bones; put ours back.
SHARED.afterWeaponPoseCopy=function()
    if G.hide then hide_gun_mag() end
    if G.slide_pull then apply_slide() end
end

local function drop_all(why)
    G.bow_wait=nil;G.bow_empty_since=nil
    R:reset(why)
    destroy(G.hand);G.hand=nil;drop_pivot();G.preview=false
    G.hide=false;G.slide_rest=nil;G.slide_pull=nil
end

local function context()
    if SHARED.afvr_manual_reload==false or SHARED.afvr_menu_open==true then return nil end
    if type(SHARED.getHeldTrackingContext)~="function" then return nil end
    local ok,proxy,asset,source,pawn,category=pcall(SHARED.getHeldTrackingContext)
    if not ok or not valid(proxy) or not valid(source) or category~="ranged" then return nil end
    return proxy,asset,source,pawn
end

-- V137: every gun (with or without a magazine to pull)
--  * the left trigger never scopes / aims a gun (asked for: no left-trigger scoping)
--  * the muzzle flash: the game's own flash is drawn with view-model shaders at
--    the game's invisible first-person body (the UE4SS companion now stops it);
--    a short light flash is made at the visible VR gun's own Muzzle socket instead.
-- V279: "move the fake muzzle flash into the gun and make it smaller, less bright. Its very
-- bad for flashing lights in face." The light now sits 3 cm INSIDE the barrel (it was 7 cm out
-- in front), reaches 22 cm (was 60) and is about a fifth as bright; Start Here has a slider
-- (0 = no flash at all).
G.FLASH_OUT_CM=-3
G.FLASH_RADIUS=22
local function flash_light(proxy)
    if valid(G.flash) and addr(G.flash_on)==addr(proxy) then return G.flash end
    destroy(G.flash);G.flash=nil
    local ok,e=pcall(function()
        local l=u.create_component_of_class("Class /Script/Engine.PointLightComponent",true,u.get_transform(),false,nil,"AbioticVR_V137_MuzzleLight")
        if not valid(l) then error("light not created") end
        pcall(function() l:SetIntensityUnits(2) end) -- lumens
        pcall(function() l:SetIntensity(1200) end) -- V140: was 6000 (too bright / too big)
        pcall(function() l:SetAttenuationRadius(G.FLASH_RADIUS) end) -- V140: 180 -> 60; V279: 22
        pcall(function() l:SetLightColor({R=1.0,G=0.62,B=0.28,A=1.0},true) end)
        pcall(function() l:SetCastShadows(false) end)
        local sock="None"
        pcall(function() if proxy:DoesSocketExist(fname("Muzzle")) then sock="Muzzle" end end)
        l:K2_AttachTo(proxy,fname(sock),2,false)
        l:SetVisibility(false,false)
        G.flash,G.flash_on,G.flash_lm=l,proxy,1200
        log("MUZZLE LIGHT ready on the visible gun | socket="..sock)
    end)
    if not ok then err("muzzle light",e) end
    return G.flash
end
-- V139: the game gun's own child meshes (quills of the quill rifle, shells...)
-- belong to the game's INVISIBLE gun and must never be shown there. They are
-- kept out of view, and our own copies of them are put on the VISIBLE VR gun,
-- at the same socket and place, with plain surfaces. Their show / hide (ammo
-- left) follows the game's every few frames.
G.parts={}
local function drop_parts()
    for _,pt in ipairs(G.parts or {}) do
        -- V160: our own gun is drawn again if a full-model copy stood in for it
        if pt.proxy and valid(pt.proxy) then pcall(function() pt.proxy:SetRenderInMainPass(true) end) end
        destroy(pt.copy)
        if valid(pt.orig) then pcall(function() pt.orig:SetRenderInMainPass(true);pt.orig:SetRenderInDepthPass(true) end) end
    end
    G.parts={};G.parts_key=nil
end
local function place_part(copy,orig,source)
    G.km=G.km or u.find_default_instance("Class /Script/Engine.KismetMathLibrary")
    local km=G.km
    local rel=km:ComposeTransforms(orig:K2_GetComponentToWorld(),km:InvertTransform(source:K2_GetComponentToWorld()))
    copy:K2_SetRelativeTransform(rel,false,{},true)
end
-- V145: every OTHER mesh of this weapon on the game's invisible arms (the
-- quill rifle's loose quills were drawn by the game with view-model shaders,
-- floating beside our gun): found by the weapon's own folder, kept out of view.
G.hidden_parts={}
local function hide_game_parts(source,asset)
    G.hidden_parts={}
    local folder=tostring(asset or ""):match("(/Game/.*/)[^/]*$")
    local parent=nil;pcall(function() parent=source:GetAttachParent() end)
    local mc=u.get_class("Class /Script/Engine.MeshComponent")
    local seen,names={},{}
    local tokens={}
    local la=tostring(asset or ""):lower()
    if la:find("quill",1,true) then tokens[#tokens+1]="quill" end
    G.part_dump=(#tokens>0) and {} or nil
    G.ammo_parts={}
    local function consider(c,ammo_only)
        if not valid(c) or addr(c)==addr(source) or seen[addr(c)] then return end
        -- V159: never our own copies (they hang under our visible gun)
        local mine=false;pcall(function() local p=c:GetAttachParent();mine=p~=nil and G.proxy_addr~=nil and addr(p)==G.proxy_addr end)
        if mine then return end
        seen[addr(c)]=true
        local is_mesh=false;pcall(function() is_mesh=c:is_a(mc)==true end)
        if not is_mesh then return end
        local path=""
        pcall(function()
            local a=c.SkeletalMeshAsset or c.SkinnedAsset or c.SkeletalMesh or c.StaticMesh
            if a then path=a:get_full_name() end
        end)
        local child_of_gun=false
        pcall(function() local p=c:GetAttachParent();child_of_gun=p~=nil and addr(p)==addr(source) end)
        -- V158: the quill rifle's loaded quills are their own meshes (ammo, not in
        -- the gun's folder), left visible by the game on its invisible arms
        local n="";pcall(function() n=c:get_fname():to_string() end)
        local own=nil;pcall(function() own=c:GetOwner():get_fname():to_string() end)
        local lp,ln,lo=path:lower(),n:lower(),tostring(own or ""):lower()
        local ammo=false
        for _,tk in ipairs(tokens) do if lp:find(tk,1,true) or ln:find(tk,1,true) or lo:find(tk,1,true) then ammo=true end end
        if G.part_dump and #G.part_dump<24 then G.part_dump[#G.part_dump+1]=n.."("..(path:match("([^/%.]+)$") or "?")..",owner="..tostring(own)..")" end
        if ammo_only and not ammo then return end
        if child_of_gun or ammo or (folder and path:find(folder,1,true)) then
            pcall(function() c:SetRenderInMainPass(false);c:SetRenderInDepthPass(false);c:SetCastShadow(false) end)
            G.hidden_parts[#G.hidden_parts+1]=c
            if ammo then G.ammo_parts[addr(c)]=true end
            local n="?";pcall(function() n=c:get_fname():to_string() end)
            names[#names+1]=n.."("..(path:match("([^/%.]+)$") or "?")..")"
        end
    end
    pcall(function() for _,c in pairs(source:GetChildrenComponents(true) or {}) do consider(c) end end)
    if valid(parent) then pcall(function() for _,c in pairs(parent:GetChildrenComponents(true) or {}) do consider(c) end end) end
    -- V158: and the weapon actor's meshes - V159: only the quill rifle's quills
    -- (other guns' whole models are meshes there too: copying them doubled the gun)
    if #tokens>0 then pcall(function()
        local owner=source:GetOwner()
        if valid(owner) then for _,c in pairs(owner:K2_GetComponentsByClass(mc) or {}) do consider(c,true) end end
    end) end
    if G.part_dump then log("GAME GUN PARTS seen (quill rifle) | "..table.concat(G.part_dump," , ")) end
    if (G.hide_logs or 0)<10 then
        G.hide_logs=(G.hide_logs or 0)+1
        log("GAME GUN PARTS kept out of view | weapon_folder="..tostring(folder).." | "..(#names>0 and table.concat(names,",",1,math.min(#names,10)) or "none found"))
    end
end
local function build_parts(source,proxy,asset)
    local key=tostring(addr(source))..'|'..tostring(addr(proxy))
    if G.parts_key==key then return end
    drop_parts();G.parts_key=key
    G.proxy_addr=addr(proxy)
    pcall(hide_game_parts,source,asset)
    local smc=u.get_class("Class /Script/Engine.StaticMeshComponent")
    local names={}
    -- V262: the quill rifle's quills have their own code (quill_frame): never copied here
    local quill_gun=tostring(asset or ""):lower():find("quill",1,true)~=nil
    pcall(function()
        local kids=source:GetChildrenComponents(true)
        for _,c in pairs(kids or {}) do
            local is_static=false
            pcall(function() is_static=c:is_a(smc)==true end)
            if valid(c) and is_static and not quill_gun then
                local ok,e=pcall(function()
                    local mesh=c.StaticMesh
                    if not mesh then return end
                    local copy=u.createStaticMeshComponent(mesh,{visible=true,collisionEnabled=false,tag="AbioticVR_V139_GunPart"})
                    if not valid(copy) then return end
                    pcall(function() copy:SetCastShadow(false) end)
                    -- V141: placed by where the part really is on the game gun (world,
                    -- relative to the gun), not by its own relative place: parts on
                    -- parts (the quills) are relative to another part, which floated
                    -- them beside the gun (V140 screenshots).
                    copy:K2_AttachTo(proxy,fname("None"),0,false)
                    place_part(copy,c,source)
                    pcall(function() if type(SHARED.afvrAlignMaterials)=="function" then SHARED.afvrAlignMaterials(copy) end end)
                    pcall(function() c:SetRenderInMainPass(false);c:SetRenderInDepthPass(false) end)
                    G.parts[#G.parts+1]={orig=c,copy=copy,source=source}
                    local n="?";pcall(function() n=c:get_fname():to_string() end);names[#names+1]=n
                end)
                if not ok then err("gun part copy",e) end
            end
        end
    end)
    -- V155: the game's OTHER meshes of this weapon (found by its folder, on the
    -- invisible arms - the quill rifle's loaded quills) were only hidden, so the
    -- quills were missing from our gun. They are now copied onto our visible gun
    -- too, at the same place relative to the gun, shown and hidden with the game's.
    -- V262: not for the quill rifle. What this found there was the character's third-person
    -- rifle model (NODE_AddStaticMeshComponent-12, "owner no see"), not the quills: a copy of the
    -- whole rifle was put on the gun and, when the game showed that model, our own gun was hidden.
    if not quill_gun then pcall(function()
        local done={}
        for _,pt in ipairs(G.parts) do done[addr(pt.orig)]=true end
        local skc=u.get_class("Class /Script/Engine.SkinnedMeshComponent")
        local list=G.hidden_parts or {}
        local seen_asset={}
        for li=#list,1,-1 do
            local c=list[li]
            -- V159: only the quill rifle's loose quills (not whole gun models)
            -- V160: one copy per model (the newest), never two of the same
            local akey=nil;pcall(function() local a=c.StaticMesh or c.SkinnedAsset;akey=a and a:get_full_name() end)
            local dup=akey~=nil and seen_asset[akey]
            if akey then seen_asset[akey]=true end
            if valid(c) and not dup and not done[addr(c)] and G.ammo_parts and G.ammo_parts[addr(c)] then
                local ok,e=pcall(function()
                    local copy=nil
                    local is_static=false;pcall(function() is_static=c:is_a(smc)==true end)
                    if is_static then
                        if not c.StaticMesh then return end
                        copy=u.createStaticMeshComponent(c.StaticMesh,{visible=true,collisionEnabled=false,tag="AbioticVR_V155_GunPart"})
                    else
                        local is_skin=false;pcall(function() is_skin=c:is_a(skc)==true end)
                        if not is_skin then return end
                        copy=u.createPoseableMeshFromSkeletalMesh(c,{useDefaultPose=false,showDebug=false,tag="AbioticVR_V155_GunPart"})
                    end
                    if not valid(copy) then return end
                    pcall(function() copy:SetCastShadow(false) end)
                    copy:K2_AttachTo(proxy,fname("None"),0,false)
                    place_part(copy,c,source)
                    pcall(function() if type(SHARED.afvrAlignMaterials)=="function" then SHARED.afvrAlignMaterials(copy) end end)
                    G.parts[#G.parts+1]={orig=c,copy=copy,source=source,proxy=proxy}
                    local n="?";pcall(function() n=c:get_fname():to_string() end);names[#names+1]=n.."(loose)"
                end)
                if not ok then err("loose gun part copy",e) end
            end
        end
    end) end
    if #names>0 and (G.parts_logs or 0)<10 then
        G.parts_logs=(G.parts_logs or 0)+1
        log("GUN PARTS copied onto the visible gun (the game's own stay hidden) | "..table.concat(names,",",1,math.min(#names,12)))
    end
end
local function sync_parts()
    for _,c in ipairs(G.hidden_parts or {}) do
        if valid(c) then pcall(function() if c.bRenderInMainPass~=false then c:SetRenderInMainPass(false);c:SetRenderInDepthPass(false) end end) end
    end
    for _,pt in ipairs(G.parts or {}) do
        if valid(pt.orig) and valid(pt.copy) then
            pcall(function()
                local vis=pt.orig:IsVisible()==true and pt.orig.bHiddenInGame~=true
                pt.copy:SetVisibility(vis,false)
                -- V160: the game's quill rifle model (with its quills) replaces ours
                -- while the game shows it: one rifle, not two
                if pt.proxy and valid(pt.proxy) and pt.shown~=vis then
                    pt.shown=vis
                    pt.proxy:SetRenderInMainPass(not vis)
                    log("QUILL RIFLE: "..(vis and "the game's model with its quills is shown on your gun" or "our gun model is shown"))
                end
                place_part(pt.copy,pt.orig,pt.source)
                if pt.orig.bRenderInMainPass~=false then pt.orig:SetRenderInMainPass(false);pt.orig:SetRenderInDepthPass(false) end
            end)
        end
    end
end
-- V262: the quill rifle's quills, as the game makes them (FModel, Abiotic_Weapon_QuillRifle):
-- a moment after the rifle is drawn the WEAPON makes 9 quill meshes
-- (SM_Exor_WeaponQuill_Side_01) and fastens them to the sockets T1-T3, L1-L3, R1-R3 of the
-- game's first-person gun; "LoadAmmoVisuals" shows as many as there are rounds
-- (order T1,T2,T3,R1,R2,R3,L1,L2,L3). They are drawn with the flat screen's weapon-view
-- material switch on, at the game's hidden gun: in VR they float beside the gun you see.
-- Before V262 the mod looked for them once, at the moment of the draw - before they exist -
-- and at the character's meshes (which gave the third-person rifle model, not the quills).
-- Now: the weapon's own quill meshes are looked for until all are found (every 0.3 s, up
-- to 8 s after the draw), kept out of view, and one copy of each is fastened to the SAME
-- socket of the gun you see (so they move with its bones); each copy is shown exactly when
-- the game shows its own (rounds left, fired, reloaded).
G.QUILL_COUNT=9
local function quill_drop()
    local q=G.quills
    G.quills=nil
    if not q then return end
    for _,pt in ipairs(q.parts) do
        destroy(pt.copy)
        if valid(pt.orig) then pcall(function() pt.orig:SetRenderInMainPass(true);pt.orig:SetRenderInDepthPass(true) end) end
    end
end
local function quill_frame(t,proxy,pawn)
    local key=tostring(addr(proxy))
    local q=G.quills
    if not q or q.key~=key then
        quill_drop()
        q={key=key,parts={},have={},found=0,next=t+0.15,stop=t+8.0,looks=0,tick=0};G.quills=q
    end
    if q.found<G.QUILL_COUNT and t>=q.next and t<=q.stop then
        q.next=t+0.3;q.looks=q.looks+1
        local before=q.found
        local ok,e=pcall(function()
            local w=pawn.ItemInHand_BP
            if not valid(w) then return end
            G.smc=G.smc or u.get_class("Class /Script/Engine.StaticMeshComponent")
            for _,c in pairs(w:K2_GetComponentsByClass(G.smc) or {}) do
                local a=addr(c)
                if valid(c) and a~=nil and not q.have[a] then
                    local mesh=c.StaticMesh
                    local mname="";pcall(function() mname=mesh:get_fname():to_string():lower() end)
                    local sock="None";pcall(function() sock=c:GetAttachSocketName():to_string() end)
                    if mesh~=nil and mname:find("quill",1,true) then
                        -- the game's own is never right in VR: out of view whether or not a copy can be made
                        q.have[a]=true;q.found=q.found+1
                        pcall(function() c:SetRenderInMainPass(false);c:SetRenderInDepthPass(false) end)
                        local pt={orig=c,sock=sock,vis=false}
                        q.parts[#q.parts+1]=pt
                        local has=false
                        if sock~="None" and sock~="" then pcall(function() has=proxy:DoesSocketExist(fname(sock))==true end) end
                        if has then
                            local copy=u.createStaticMeshComponent(mesh,{visible=true,collisionEnabled=false,tag="AbioticVR_V262_Quill"})
                            if valid(copy) then
                                pcall(function() copy:SetCastShadow(false) end)
                                -- 3 = snap to the socket, its size included (as the game fastens its own)
                                copy:K2_AttachTo(proxy,fname(sock),3,false)
                                pcall(function() u.set_component_relative_transform(copy,{X=0,Y=0,Z=0},{Pitch=0,Yaw=0,Roll=0},{X=1,Y=1,Z=1}) end)
                                pcall(function() if type(SHARED.afvrAlignMaterials)=="function" then SHARED.afvrAlignMaterials(copy) end end)
                                local vis=true;pcall(function() vis=c:IsVisible()==true end)
                                pcall(function() copy:SetVisibility(vis,false) end)
                                pt.copy=copy;pt.vis=vis
                                q.copies=(q.copies or 0)+1
                            end
                        end
                    end
                end
            end
        end)
        if not ok then err("quills",e) end
        if q.found~=before or (t+0.3>q.stop and q.found<G.QUILL_COUNT and not q.short_logged) then
            if q.found==before then q.short_logged=true end
            G.quill_logs=(G.quill_logs or 0)+1
            if G.quill_logs<=8 then
                local names={}
                for _,pt in ipairs(q.parts) do names[#names+1]=pt.sock..(pt.copy and "" or "(no copy)") end
                log("QUILLS | the game's quill meshes found="..q.found.." of "..G.QUILL_COUNT.." (kept out of view) | copies on the gun you see="..tostring(q.copies or 0)
                    .." | sockets="..table.concat(names,",").." | looks="..q.looks)
            end
        end
    end
    -- shown exactly when the game shows its own; the game's own stay out of view
    q.tick=q.tick+1
    if q.tick%6==0 then
        local shown=0
        for _,pt in ipairs(q.parts) do
            if valid(pt.orig) then
                pcall(function()
                    if pt.orig.bRenderInMainPass~=false then pt.orig:SetRenderInMainPass(false);pt.orig:SetRenderInDepthPass(false) end
                    if valid(pt.copy) then
                        local vis=pt.orig:IsVisible()==true
                        if vis~=pt.vis then pt.vis=vis;pt.copy:SetVisibility(vis,false) end
                    end
                end)
                if pt.vis then shown=shown+1 end
            end
        end
        if q.shown~=shown then
            q.shown=shown
            G.quill_show_logs=(G.quill_show_logs or 0)+1
            if G.quill_show_logs<=12 then log("QUILLS shown="..shown.." of "..tostring(q.copies or 0)) end
        end
    end
end
local function ranged_frame(t)
    G.ranged=false;G.throwable=false
    if type(SHARED.getHeldTrackingContext)~="function" then G.energy=false;G.energy_key=nil;return end
    local ok,proxy,asset,source,pawn,category=pcall(SHARED.getHeldTrackingContext)
    if not ok or category~="ranged" or not valid(proxy) then
        if G.parts_key then pcall(drop_parts) end
        if G.quills then pcall(quill_drop) end
        if valid(G.flash) then pcall(function() G.flash:SetVisibility(false,false) end) end
        G.flash_rounds=nil
        G.energy=false;G.energy_key=nil
        return
    end
    G.ranged=true
    local lname=tostring(asset or ""):lower()
    -- V143: grenades and other throwables: hold the trigger, swing, let go
    -- V153: "throw" also matched the FLAMEthrower / ELECTROthrower (held fire was cut off): throwers are guns
    G.throwable=lname:find("grenade",1,true)~=nil or (lname:find("throw",1,true)~=nil and lname:find("thrower",1,true)==nil) or lname:find("molotov",1,true)~=nil
        or lname:find("dynamite",1,true)~=nil or lname:find("bomb",1,true)~=nil or lname:find("flashbang",1,true)~=nil
    -- V143: the quill rifle's quills are BONES of the gun, which the game shows,
    -- hides and moves on its own (invisible) gun. Our visible copy was left in
    -- its default pose (quills floating beside it): it now copies the game
    -- gun's pose every frame.
    -- V144: only the quill bones, one by one (plain bone reads / writes), and
    -- only once the gun has been in the hand for a second (V143 copied the
    -- whole pose from the first frame; the game crashed loading in)
    if G.QUILL_POSE and valid(source) and lname:find("quill",1,true) then
        local key=tostring(addr(proxy))
        if G.quill_key~=key then G.quill_key=key;G.quill_since=t;G.quill_bones=nil;G.quill_hidden=nil end
        if t-(G.quill_since or t)>=1.0 then
            -- V155: the game's gun is never drawn, and a skeletal mesh that is not drawn
            -- stops animating (its quills stay in the default pose we copied). It is
            -- told to keep animating while unseen.
            if G.quill_tick_key~=key then
                G.quill_tick_key=key
                local okt=pcall(function() source.VisibilityBasedAnimTickOption=0 end)
                pcall(function() source:SetComponentTickEnabled(true) end)
                local opt=nil;pcall(function() opt=source.VisibilityBasedAnimTickOption end)
                log("QUILL POSE: the game's gun keeps animating while hidden | set="..tostring(okt).." | option="..tostring(opt))
            end
            if not G.quill_bones then
                G.quill_bones={}
                pcall(function()
                    local n=tonumber(proxy:GetNumBones()) or 0
                    for i=0,n-1 do
                        local b=proxy:GetBoneName(i)
                        local nm=tostring(b:to_string())
                        local l=nm:lower()
                        -- V157: the arms that carry the quills too, never the root (parents come first)
                        if i>0 and (l:find("quill",1,true) or l:match("^arm%d")) then G.quill_bones[#G.quill_bones+1]=nm end
                    end
                end)
                log("QUILL POSE: "..#G.quill_bones.." quill bones follow the game's gun")
            end
            local sample=G.quill_sample_key~=key and t-(G.quill_since or t)>=3.0
            if sample then G.quill_sample_key=key end
            G.quill_hidden=G.quill_hidden or {}
            local lines={}
            for i,nm in ipairs(G.quill_bones) do
                pcall(function()
                    local fn=fname(nm)
                    local tr=source:GetSocketTransform(fn,2)
                    if sample then
                        local mine=proxy:GetSocketTransform(fn,2)
                        local a,b=tr.Translation,mine.Translation
                        lines[#lines+1]=string.format("%s g=%.0f,%.0f,%.0f s%.2f o=%.0f,%.0f,%.0f",nm,a.X,a.Y,a.Z,tr.Scale3D.X,b.X,b.Y,b.Z)
                    end
                    proxy:SetBoneTransformByName(fn,tr,1)
                    -- V157: the game may hide a fired quill instead of moving it
                    local hid=false;pcall(function() hid=source:IsBoneHiddenByName(fn)==true end)
                    if G.quill_hidden[nm]~=hid then
                        G.quill_hidden[nm]=hid
                        if hid then proxy:HideBoneByName(fn,0) else proxy:UnHideBoneByName(fn) end
                    end
                    if sample and hid then lines[#lines]=lines[#lines].." HIDDEN" end
                end)
            end
            if sample then log("QUILL POSE bones | "..table.concat(lines," | ")) end
        end
    end
    -- V158: quills loaded later (reload) are new meshes: look again every 2 s
    local qr=nil
    if G.QUILL_RESCAN and lname:find("quill",1,true) then -- V262: off
        pcall(function() qr=tonumber(pawn.ItemInHand_BP.CurrentRoundsInMagazine) end)
        if qr and G.quill_r and qr>G.quill_r then G.quill_rescan=t+0.4;G.quill_rescan2=t+2.0 end
        G.quill_r=qr
        if G.quill_rescan2 and t>=G.quill_rescan2 and not G.quill_rescan then G.quill_rescan=t;G.quill_rescan2=nil end
    end
    if valid(source) and lname:find("quill",1,true) and G.quill_rescan and t>=G.quill_rescan then
        G.quill_rescan=nil
        local known={}
        for _,c in ipairs(G.hidden_parts or {}) do known[addr(c)]=true end
        for _,pt in ipairs(G.parts or {}) do known[addr(pt.copy)]=true end
        G.proxy_addr=addr(proxy)
        local fresh=0
        pcall(function()
            local mc=u.get_class("Class /Script/Engine.MeshComponent")
            local function look(list)
                for _,c in pairs(list or {}) do
                    local mine=false;pcall(function() local p=c:GetAttachParent();mine=p~=nil and addr(p)==addr(proxy) end)
                    if valid(c) and not mine and not known[addr(c)] and addr(c)~=addr(source) then
                        local is_mesh=false;pcall(function() is_mesh=c:is_a(mc)==true end)
                        if is_mesh then
                            local txt=""
                            pcall(function() txt=c:get_fname():to_string() end)
                            pcall(function() local a=c.StaticMesh or c.SkeletalMeshAsset or c.SkinnedAsset;if a then txt=txt..a:get_full_name() end end)
                            pcall(function() txt=txt..c:GetOwner():get_fname():to_string() end)
                            if txt:lower():find("quill",1,true) then fresh=fresh+1 end
                        end
                    end
                end
            end
            local parent=source:GetAttachParent()
            if valid(parent) then look(parent:GetChildrenComponents(true)) end
            look(source:GetChildrenComponents(true))
            local owner=source:GetOwner()
            if valid(owner) then look(owner:K2_GetComponentsByClass(mc)) end
        end)
        if fresh>0 then G.parts_key=nil;log("QUILLS: "..fresh.." new quill meshes found, copied onto our gun") end
    end
    if valid(source) then pcall(build_parts,source,proxy,asset) end
    if lname:find("quill",1,true) and valid(pawn) then pcall(quill_frame,t,proxy,pawn) elseif G.quills then pcall(quill_drop) end
    G.parts_tick=(G.parts_tick or 0)+1
    if G.parts_tick%6==0 then pcall(sync_parts) end
    local w=valid(pawn) and peek(pawn,"ItemInHand_BP") or nil
    local r=w and tonumber(peek(w,"CurrentRoundsInMagazine")) or nil
    local key=tostring(addr(proxy))
    -- V234: beam weapons (laser pistol, heavy laser, deatomizer...). They fire a
    -- beam, so no muzzle flash is made for them; and their left trigger is a
    -- function of the gun itself (the deatomizer's overdrive), not a scope, so
    -- it is passed on to the game.
    if G.energy_key~=key then
        G.energy_key=key
        local e=false
        for _,token in ipairs({"laser","energy","deatom","disintegrat","atomiz"}) do if lname:find(token,1,true) then e=true end end
        local class=""
        if valid(w) then
            pcall(function() class=tostring(w:get_class():get_full_name()):lower() end)
            if class:find("laser",1,true) or class:find("deatom",1,true) then e=true end
            if not e then pcall(function() if w.Request_ToggleOverdrive~=nil then e=true end end) end
        end
        G.energy=e
        if e then
            G.energy_logs=(G.energy_logs or 0)+1
            if G.energy_logs<=6 then log("BEAM WEAPON | no muzzle flash is made; the LEFT trigger is the gun's own function | "..tostring(asset).." | "..class) end
        end
    end
    -- V220: a shot is seen by the game's own "last time fired" (set by the game
    -- for every shot of every gun). The rounds in the magazine were used before;
    -- in the V216-V218 play tests they did not go down while firing (6 pistol
    -- shots, an SMG burst: no kick, no flash) and only "changed" when the gun
    -- was swapped. Rounds are still used when the game gives no fire time.
    local fired=valid(pawn) and tonumber(peek(pawn,"LastTimeFiredWeapon")) or nil
    if G.flash_key~=key then G.flash_key=key;G.flash_rounds=r;G.flash_fired=fired;G.flash_since=os.clock();return end
    local shots=0
    if fired then
        -- the game also moves this time when a gun is drawn and for melee / throws:
        -- only counted with the trigger down just now, and not in the first 0.6 s of a draw
        if G.flash_fired and fired>G.flash_fired+0.0005
            and os.clock()-(G.flash_since or 0)>0.6 and os.clock()-(G.rt_at or -10)<0.5 then shots=1 end
        G.flash_fired=fired
    elseif r and G.flash_rounds and r<G.flash_rounds then shots=G.flash_rounds-r end
    if shots>0 then
        G.shots_seen=(G.shots_seen or 0)+shots
        if G.shots_seen<=3 then log("SHOT SEEN | by="..(fired and "the game's fire time" or "rounds in the magazine").." | kick and muzzle flash follow | total="..G.shots_seen) end
    end
    -- V157: organic guns (the quill rifle) have no muzzle flash
    local organic=lname:find("quill",1,true)~=nil or G.energy==true -- V234: nor do beam weapons
        or lname:find("bow",1,true)~=nil -- V262: nor crossbows and bows (they fire a bolt, there is no powder)
    if shots>0 then
        -- V156: recoil (its own script). V262: none for beam weapons, the quill rifle, crossbows
        -- and bows (asked for: they work as in the flat game; the laser pistol was kicked on
        -- every tick of its beam, which threw the beam about)
        if not organic and type(SHARED.afvrOnShot)=="function" then pcall(SHARED.afvrOnShot,asset,proxy,shots) end
        local l=not organic and flash_light(proxy) or nil
        if valid(l) then
            -- V140: the light sits a few cm OUT of the barrel (it lit the gun and
            -- the hand from the socket, which read as "too far back")
            pcall(function()
                local m=proxy:GetSocketLocation(fname("Muzzle"))
                local o=proxy:K2_GetComponentLocation()
                local dx,dy,dz=m.X-o.X,m.Y-o.Y,m.Z-o.Z
                local n=math.sqrt(dx*dx+dy*dy+dz*dz)
                -- V170: shotguns (antique, scrapshot, pipe guns): the gun's origin is well below
                -- the barrel, so "out along origin->muzzle" also went up; their light goes out
                -- along the gun's own forward and sits 3 cm lower
                local sg=lname:find("shotgun",1,true) or lname:find("scrap",1,true) or lname:find("pipe",1,true) or lname:find("antique",1,true) or lname:find("doublebarrel",1,true)
                if sg then
                    local fw=proxy:GetForwardVector();local up=proxy:GetUpVector()
                    -- the barrel's way along the gun's forward (+/-)
                    local sgn=(fw.X*dx+fw.Y*dy+fw.Z*dz)>=0 and 1 or -1
                    local k=G.FLASH_OUT_CM*sgn
                    l:K2_SetWorldLocation(u.vector(m.X+fw.X*k-up.X*3,m.Y+fw.Y*k-up.Y*3,m.Z+fw.Z*k-up.Z*3),false,{},true)
                elseif n>1 then local k=G.FLASH_OUT_CM/n;l:K2_SetWorldLocation(u.vector(m.X+dx*k,m.Y+dy*k,m.Z+dz*k),false,{},true) end
            end)
            -- V141: pistols stay as they are (liked); rifles and fast fire are
            -- dimmer (the AR was too bright: many flashes in a row)
            local nm=tostring(asset or ""):lower()
            local rifle=nm:find("rifle",1,true) or nm:find("smg",1,true) or nm:find("carbine",1,true) or nm:find("_ar",1,true) or nm:find("assault",1,true) or nm:find("lmg",1,true)
            local fast=G.flash_last and (t-G.flash_last)<0.25
            G.flash_last=t
            -- V157: toned down a little (was 1200 / 500 / 350). V279: 1000 / 420 / 300 -> 200 / 90 / 70,
            -- times the player's own setting (0 = no flash)
            local lm=200
            if rifle then lm=90 end
            if fast then lm=math.min(lm,70) end
            local own=tonumber(SHARED.afvr_flash_bright) or 1
            if own<0 then own=0 elseif own>3 then own=3 end
            lm=lm*own
            if G.flash_lm~=lm then G.flash_lm=lm;pcall(function() l:SetIntensity(lm) end) end
            if lm>0.5 then pcall(function() l:SetVisibility(true,false) end);G.flash_off=t+0.04 end
        end
    end
    G.flash_rounds=r
    if G.flash_off and t>=G.flash_off then
        G.flash_off=nil
        if valid(G.flash) then pcall(function() G.flash:SetVisibility(false,false) end) end
    end
end

local last=now()
-- V146: body holsters (right hip, over the right shoulder); see libs/abiotic_holsters.lua
local ok_h,holsters_lib=pcall(require,"libs/abiotic_holsters")
local RB=0x0200
local HOL=nil
if ok_h then
    HOL=holsters_lib.new({log=log,
        haptic=function(kind)
            local function buzz(dur,freq,amp) pcall(function() u.triggerHapticVibration(RIGHT,0,dur,freq,amp) end) end
            if kind=="zone" then buzz(0.012,260,0.18)
            elseif kind=="store" then buzz(0.05,140,0.7)
            elseif kind=="draw" then buzz(0.06,110,0.85)
            else buzz(0.02,320,0.25) end
        end,
        current_slot=function()
            local pawn=api:get_local_pawn(0)
            local v=nil
            pcall(function() v=tonumber(pawn.CurrentHotbarSlotSelected) end)
            if v==nil then pcall(function() v=tonumber(pawn.LastSelectedHotbarSlot) end) end
            return v
        end,
        holding=function()
            if type(SHARED.getHeldTrackingContext)~="function" then return false end
            local ok,proxy=pcall(SHARED.getHeldTrackingContext)
            return ok and valid(proxy)
        end,
        equip=function(index)
            local pawn=api:get_local_pawn(0)
            local inv=peek(pawn,"CharacterHotbarInventory")
            if not valid(inv) then return false end
            pawn:RefreshSelectedHotbarSlot(inv,index,false,true,false,false)
            return true
        end,
        put_away=function()
            local pawn=api:get_local_pawn(0)
            pawn:HolsterItems()
            return true
        end})
end
local function holster_frame()
    if not HOL then return end
    if SHARED.afvr_menu_open==true then HOL:frame(nil,false);return end
    G.hvec=G.hvec or UEVR_Vector3f.new();G.hquat=G.hquat or UEVR_Quaternionf.new()
    vr.get_pose(vr.get_hmd_index(),G.hvec,G.hquat)
    local head={x=G.hvec.x,y=G.hvec.y,z=G.hvec.z}
    local q=G.hquat
    -- the head's flat forward (-z turned by the head)
    local x,y,z,w=q.x,q.y,q.z,q.w
    local fx,fz=-(2*(x*z+w*y)),-(1-2*(x*x+y*y))
    local n=math.sqrt(fx*fx+fz*fz)
    if n<0.05 then HOL:frame(nil,false);return end
    vr.get_pose(vr.get_right_controller_index(),G.hvec,G.hquat)
    local rel={x=G.hvec.x-head.x,y=G.hvec.y-head.y,z=G.hvec.z-head.z}
    local grip=false
    pcall(function()
        G.grip_handle=G.grip_handle or vr.get_action_handle("/actions/default/in/Grip")
        grip=vr.is_action_active(G.grip_handle,vr.get_right_joystick_source())==true
    end)
    HOL:frame(holsters_lib.local_pos(rel,{x=fx/n,z=fz/n}),grip)
    G.hol_report=(G.hol_report or 0)+1
    if G.hol_report>=3600 then G.hol_report=0;log(HOL:report_line()) end
end
-- V148: grab the wrist HUD parts (and the wrist health bar) with the RIGHT
-- hand and move them anywhere around the wrist. Reach to a panel, squeeze right
-- grip, move it, let go: the new place is saved into that panel's own position
-- and direction settings (the same ones the sliders change).
G.WG_REACH=7 -- cm from the right INDEX FINGERTIP to a panel's middle (V149: was 12 cm from the palm)
local function right_hand_mesh()
    local h=nil
    pcall(function() h=package.loaded["libs/hands"].getHandComponent(RIGHT,"Arms") end)
    return valid(h) and h or nil
end
local function right_palm_transform()
    local h=right_hand_mesh()
    if not h then return nil end
    local tr=nil
    pcall(function() tr=h:GetSocketTransform(fname("r_hand"),0) end)
    if tr==nil then pcall(function() tr=h:K2_GetComponentToWorld() end) end
    return tr
end
-- V149: you point at the panel you want with your index finger
local function right_fingertip()
    local h=right_hand_mesh()
    if not h then return nil end
    local k=tostring(addr(h))
    if G.tip_key~=k then
        G.tip_key=k;G.tip_bone=nil
        pcall(function()
            local n=tonumber(h:GetNumBones()) or 0
            local best=nil
            for i=0,n-1 do
                local s=bone_name(h:GetBoneName(i));local l=string.lower(s)
                local left=l:find("left",1,true) or l:match("_l$") or l:match("^l_") or l:match("_l_")
                if l:find("index",1,true) and not left then best=s end -- the last one is the tip
            end
            if best then G.tip_bone=fname(best);log("WRIST GRAB: pointing with the right index finger bone "..best) end
        end)
    end
    local p=nil
    if G.tip_bone then pcall(function() p=h:GetSocketLocation(G.tip_bone) end) end
    if p==nil then local tr=right_palm_transform();p=tr and tr.Translation or nil end
    return p
end
SHARED.afvrRightFingertip=right_fingertip -- V156: touch screens and buttons
SHARED.afvrRightPalm=right_palm_transform
-- the panel under your finger grows a little, so you can see which one you will grab
local function wg_highlight(it)
    local old=G.wg_lit
    if old and (not it or old.key~=tostring(addr(it.component))) then
        if valid(old.component) and old.scale then pcall(function() old.component:SetRelativeScale3D(old.scale) end) end
        G.wg_lit=nil
    end
    if it and not G.wg_lit then
        local sc=nil;pcall(function() local v=it.component.RelativeScale3D;sc=u.vector(v.X,v.Y,v.Z) end)
        if sc then
            G.wg_lit={component=it.component,scale=sc,key=tostring(addr(it.component))}
            pcall(function() it.component:SetRelativeScale3D(u.vector(sc.X*1.3,sc.Y*1.3,sc.Z*1.3)) end)
        end
    end
end
local function wrist_items()
    local list={}
    pcall(function()
        local api=_G.AbioticFactorVR_V38
        if api and api.wristLayers then for _,it in ipairs(api.wristLayers()) do list[#list+1]=it end end
    end)
    if type(SHARED.afvrWristExtras)=="table" then
        for _,it in pairs(SHARED.afvrWristExtras) do if type(it)=="table" and valid(it.component) then list[#list+1]=it end end
    end
    return list
end
local function wrist_grab_frame()
    local grip=false
    pcall(function()
        G.grip_handle=G.grip_handle or vr.get_action_handle("/actions/default/in/Grip")
        grip=vr.is_action_active(G.grip_handle,vr.get_right_joystick_source())==true
    end)
    local pressed=grip and not G.wg_grip
    G.wg_grip=grip
    -- V280: off unless switched on in Start Here ("still too hard ... turn this ability off by default")
    if SHARED.afvr_wrist_grab~=true or SHARED.afvr_menu_open==true or (HOL and HOL:claims()) then
        if G.wg then G.wg=nil end
        if G.wg_lit then wg_highlight(nil) end
        G.wg_hover=nil
        return
    end
    G.km=G.km or u.find_default_instance("Class /Script/Engine.KismetMathLibrary")
    local km=G.km
    if G.wg then
        local it=G.wg.item
        if not valid(it.component) then G.wg=nil;return end
        local hand=right_palm_transform()
        if grip and hand then
            pcall(function() it.component:K2_SetWorldTransform(km:ComposeTransforms(G.wg.rel,hand),false,{},true) end)
            return
        end
        -- let go: keep it there
        local l,r=it.component.RelativeLocation,it.component.RelativeRotation
        local loc={X=l.X,Y=l.Y,Z=l.Z};local rot={Pitch=r.Pitch,Yaw=r.Yaw,Roll=r.Roll}
        local ok=true
        if type(it.save)=="function" then ok=pcall(it.save,loc,rot)
        else
            local cfg=package.loaded["libs/configui"]
            ok=cfg~=nil and pcall(function()
                if it.loc_id then cfg.setValue(it.loc_id,{loc.X,loc.Y,loc.Z}) end
                if it.rot_id then cfg.setValue(it.rot_id,{rot.Pitch,rot.Yaw,rot.Roll}) end
            end)
        end
        pcall(function() u.triggerHapticVibration(RIGHT,0,0.04,160,0.55) end)
        log(string.format("WRIST GRAB: %s placed | position=%.1f,%.1f,%.1f | direction=%.0f,%.0f,%.0f | saved=%s",tostring(it.kind),loc.X,loc.Y,loc.Z,rot.Pitch,rot.Yaw,rot.Roll,tostring(ok)))
        G.wg=nil
        return
    end
    local hand=right_palm_transform()
    if not hand then wg_highlight(nil);return end
    local hp=right_fingertip() or hand.Translation
    -- V152: POINT at the panel you want: a line from the palm through the index
    -- fingertip, up to 35 cm out. The panel nearest that line (within 6 cm of
    -- it) is the one; touching a panel with the fingertip also picks it. The
    -- current choice is kept unless another one is clearly nearer.
    local pp=hand.Translation
    local rx,ry,rz=hp.X-pp.X,hp.Y-pp.Y,hp.Z-pp.Z
    local rl=math.sqrt(rx*rx+ry*ry+rz*rz)
    if rl>0.5 then rx,ry,rz=rx/rl,ry/rl,rz/rl else rx,ry,rz=0,0,0 end
    local best,bd=nil,math.huge
    local cur_key=G.wg_hover
    for _,it in ipairs(wrist_items()) do
        local okv,vis=pcall(function() return it.component:IsVisible() end)
        if not okv or vis~=false then
            local okp,p=pcall(function() return it.component:K2_GetComponentLocation() end)
            if okp and p then
                local dx,dy,dz=p.X-hp.X,p.Y-hp.Y,p.Z-hp.Z
                local touch=math.sqrt(dx*dx+dy*dy+dz*dz)
                local score=math.huge
                if touch<=G.WG_REACH then score=touch*0.5 end
                local t=dx*rx+dy*ry+dz*rz
                if rl>0.5 and t>-2 and t<35 then
                    local px,py,pz=dx-rx*t,dy-ry*t,dz-rz*t
                    local off=math.sqrt(px*px+py*py+pz*pz)
                    if off<=6 then score=math.min(score,off+t*0.04) end
                end
                if score<math.huge and tostring(addr(it.component))==cur_key then score=score*0.7 end
                if score<bd then best,bd=it,score end
            end
        end
    end
    wg_highlight(best)
    local key=best and tostring(addr(best.component)) or nil
    if key~=G.wg_hover then
        G.wg_hover=key
        if best then pcall(function() u.triggerHapticVibration(RIGHT,0,0.012,300,0.2) end) end
    end
    if pressed and best then
        wg_highlight(nil) -- back to its own size before it is carried
        local okr,rel=pcall(function() return km:ComposeTransforms(best.component:K2_GetComponentToWorld(),km:InvertTransform(hand)) end)
        if okr and rel then
            G.wg={item=best,rel=rel}
            pcall(function() u.triggerHapticVibration(RIGHT,0,0.03,200,0.5) end)
            G.wg_logs=(G.wg_logs or 0)+1
            if G.wg_logs<=20 then log("WRIST GRAB: holding "..tostring(best.kind).." | let go to keep it there") end
        end
    end
end
callbacks.on_pre_engine_tick(function()
    local t=now();local dt=math.min(0.1,t-last);last=t
    pcall(ranged_frame,t)
    pcall(holster_frame)
    pcall(wrist_grab_frame)
    local ok,e=pcall(function()
        fall_frame(dt)
        local proxy,asset,source,pawn=context()
        if not proxy then
            if G.proxy then drop_all("no gun in hand (or a menu is open)") end
            G.proxy,G.asset,G.source,G.pawn,G.info=nil,nil,nil,nil,nil
            G.f=nil;G.on=false
            return
        end
        if addr(proxy)~=addr(G.proxy) or tostring(asset)~=tostring(G.asset) then
            if G.proxy then drop_all("weapon changed") end
            G.proxy,G.asset=proxy,asset
            G.info=gun_info(proxy,asset)
        end
        local bow=G.info~=nil and G.info.bow==true
        if not G.info or not G.info.on or (bow and SHARED.afvr_bow_reload==false) then
            if G.on and bow then drop_all("crossbow manual reload switched off") end
            R.bow=false;G.f=nil;G.on=false;return
        end
        G.on=true
        R.bow=bow
        G.source,G.pawn=source,pawn
        -- The game reloading by itself (reload button): everything back, the game does it.
        local reloading=peek(pawn,"IsReloading")==true
        if reloading and t>G.our_reload_until and R.state~="in" then drop_all("the game is reloading (button)") end
        -- V279: crossbows
        if bow then
            local r=rounds()
            if G.bow_key~=tostring(asset) then G.bow_key=tostring(asset);G.bow_loaded=nil;G.bow_empty_since=nil end
            if r and r>0 then
                G.bow_empty_since=nil
                if G.bow_wait then
                    G.bow_wait=nil;G.slide_pull=nil;G.slide_rest=nil
                    pcall(function() if valid(G.source) and G.proxy.CopyPoseFromSkeletalComponent~=nil then G.proxy:CopyPoseFromSkeletalComponent(G.source) end end)
                    log("CROSSBOW loaded | rounds="..tostring(r))
                end
                -- loaded another way (reload button) while it waited for a bolt
                if R.state=="empty" then R:reset("the crossbow is loaded") end
                -- where the game holds the string on a loaded crossbow (for the pull you see)
                if not G.bow_loaded and not reloading and not R.slide and not R.needs_rack then
                    G.bow_seen=(G.bow_seen or 0)+dt
                    if G.bow_seen>0.6 then
                        pcall(function()
                            local s=xyz(G.proxy:GetBoneLocationByName(fname(G.info.slide),COMPONENT))
                            G.bow_loaded={string=s}
                            log(string.format("CROSSBOW string place when loaded | %.2f,%.2f,%.2f (gun space)",s.X,s.Y,s.Z))
                        end)
                        if not G.bow_loaded then G.bow_loaded={} end
                    end
                else G.bow_seen=0 end
            elseif r and r<=0 and not reloading and not G.bow_wait and R.state=="in" and not R.needs_rack and not R.slide then
                -- fired (or picked up empty): after a moment it counts as empty and waits for a bolt
                G.bow_empty_since=G.bow_empty_since or t
                if t-G.bow_empty_since>=0.35 then G.bow_empty_since=nil;R:bow_empty() end
            else G.bow_empty_since=nil end
            -- the game did not load it (no bolt after all, reload refused): start again
            if G.bow_wait and t-G.bow_wait>8 and not reloading then
                G.bow_wait=nil;G.slide_pull=nil;apply_slide();G.slide_rest=nil
                log("CROSSBOW: the game did not load it within 8 s; take a bolt again")
            end
        end
        -- Did the new magazine fill the gun?
        local p=G.pending
        if p and bow and reloading and t-p.at<8 then p=nil end -- V279: a crossbow's own reload takes its time
        -- (the game's own reload fills the gun when its reload time is over, not at once)
        if p and t-p.at>=(p.method=="direct" and 0.3 or 3.5) then
            G.pending=nil
            local after=rounds()
            local filled=after and p.before and (after>p.before or (p.max and after>=p.max))
            log(string.format("reload result | method=%s | rounds %s -> %s of %s | inventory_count_before=%s | filled=%s",
                p.method,tostring(p.before),tostring(after),tostring(p.max),tostring(p.count),tostring(filled==true)))
            if not filled and p.method=="direct" then
                G.press_x=4;G.our_reload_until=t+6
                log("direct reload did not fill the magazine; the game's own reload (button) runs instead")
            end
        end
        if G.hide then hide_gun_mag() end
        if G.slide_pull then apply_slide() end
        -- V129: Public Page adjusting: the fit, and a magazine to look at while adjusting
        apply_fit()
        local want_preview=SHARED.afvr_mag_preview==true and R.state=="in" and not R.slide and not bow
        if want_preview and not valid(G.hand) then
            if hand_mag("new") then G.preview=true;G.hand_at=nil end
        elseif G.preview and not want_preview and R.state=="in" then
            hand_mag(nil)
        end
        -- V127: where the held magazine really is, a few times
        if G.hand_at and t-G.hand_at>0.4 and valid(G.hand) and (G.where_logs or 0)<4 then
            G.hand_at=nil;G.where_logs=(G.where_logs or 0)+1
            pcall(function()
                local p=G.info and G.info.mag and xyz(G.hand:GetSocketLocation(fname(G.info.mag))) or xyz(G.hand:K2_GetComponentLocation())
                local function dist(q) if not q then return -1 end return math.sqrt((p.X-q.X)^2+(p.Y-q.Y)^2+(p.Z-q.Z)^2) end
                local pa=palm()
                local c=controller(LEFT);local cl=c and xyz(c:K2_GetComponentLocation())
                local gh=nil;pcall(function() gh=xyz(pawn.FPArms:GetSocketLocation(fname("l_hand"))) end)
                log(string.format("MAGAZINE WHERE | top_to_VR_palm_cm=%.0f | to_left_controller_cm=%.0f | to_game_hidden_left_hand_cm=%.0f",dist(pa),dist(cl),dist(gh)))
            end)
        end
        -- Positions for this frame (the grip itself is read below and in the input callback).
        local lc,rc=controller(LEFT),controller(RIGHT)
        if not lc or not rc then G.f=nil;return end
        local hand=palm() or xyz(lc:K2_GetComponentLocation())
        local rl=xyz(rc:K2_GetComponentLocation())
        local fwd=xyz(rc:GetForwardVector());local up=xyz(rc:GetUpVector())
        local sh=at_shoulder()
        if R.state=="empty" and sh and not G.was_shoulder then haptic("zone") end
        G.was_shoulder=sh
        -- V175: the LEFT TRIGGER grabs (not the grip / bumper), seen by the input callback just before
        local grip=left_trigger()
        if not grip and G.x_grab_at and t-G.x_grab_at<0.25 then grip=G.x_grab==true end
        local sp=slide_point(rl,fwd,up)
        -- V279: a crossbow's bolt goes on at the string
        local f={grip=grip,hand=hand,mag=bow and sp or well(rl,fwd,up),slide=sp,at_shoulder=sh,forward=fwd,rounds=rounds()}
        -- the input callback decided on the zones from the last frame's places
        -- a squeeze that let go of the foregrip (two-handed hold) is not a grab
        if G.skip_press then if not grip then G.skip_press=false end;grip=false end
        local use=G.f or f
        use.grip=grip;use.rounds=f.rounds
        R:frame(use)
        G.f=f
    end)
    if not ok then err("frame",e) end
    G.report=G.report+dt
    if G.report>=60 then
        G.report=0
        if R.ejects>0 or R.pulls>0 or R.racks>0 or R.no_ammo>0 then log(R:report_line()) end
    end
end)

callbacks.on_xinput_get_state(function(_,pad,state)
    -- V143: release to throw. While a throwable is in the hand the trigger is
    -- held back from the game; letting go sends a short press, so the game
    -- throws at the moment of release (the UE4SS companion then gives the item
    -- your hand's speed and direction).
    -- V146: a right grip that started at a holster is not the game's
    if _G.AbioticFactorVR_V38 and _G.AbioticFactorVR_V38.afvr_in_vehicle==true then return end -- V256: in a vehicle every input is the game's
    if state and state.Gamepad and ((HOL and HOL:claims()) or G.wg) then state.Gamepad.wButtons=state.Gamepad.wButtons&(~RB) end
    if state and state.Gamepad then
        if (tonumber(state.Gamepad.bRightTrigger) or 0)>30 then G.rt_at=os.clock() end -- V220: for "was that a shot?"
        local rt=(tonumber(state.Gamepad.bRightTrigger) or 0)>=100
        if G.throwable and not R:holding() then
            if rt then
                if not G.th_hold then G.th_hold=true;G.th_holds=(G.th_holds or 0)+1;if G.th_holds<=6 then log("THROW: trigger held, swing and let go") end end
                state.Gamepad.bRightTrigger=0
            elseif G.th_hold then
                G.th_hold=false;G.th_send=4
                if G.th_holds<=6 then log("THROW: let go -> the game throws now") end
            end
        else G.th_hold=false end
        if (G.th_send or 0)>0 then G.th_send=G.th_send-1;state.Gamepad.bRightTrigger=255 end
    end
    if not state or not state.Gamepad or not G.on then
        if state and state.Gamepad and G.press_x>0 then
            G.press_x=G.press_x-1;state.Gamepad.wButtons=state.Gamepad.wButtons|X_BUTTON
        end
        if state and state.Gamepad and G.ranged then
            if G.energy then if left_trigger() then state.Gamepad.bLeftTrigger=255 end -- V234
            else state.Gamepad.bLeftTrigger=0 end -- V137: no scoping
        end
        return
    end
    pcall(function()
        -- V175: only the LEFT TRIGGER grabs magazines and the slide (asked: "left
        -- trigger not left bumper"); the bumper stays the game's (hotbar wheel)
        local lt=(tonumber(state.Gamepad.bLeftTrigger) or 0)>=128
        local grip=lt or left_trigger()
        G.x_grab,G.x_grab_at=grip,now()
        local edge=grip and not G.x_grip
        if edge and SHARED.afvr_support_active==true and not R:holding() then G.skip_press=true end
        G.x_grip=grip
        -- a squeeze that starts in a grab zone is ours until let go (holding the
        -- trigger to scope and then moving near the magazine is not)
        if edge then G.latch=(not G.skip_press) and G.f~=nil and R:zone(G.f)~=nil end
        if not grip then G.latch=false end
        -- while it holds a magazine / the slide, or starts a grab, the game sees
        -- neither the left bumper (weapon wheel) nor the left trigger (scope / aim)
        if grip and not G.skip_press and (R:holding() or G.latch) then
            state.Gamepad.bLeftTrigger=0
        end
        -- no magazine (or an empty chamber): the gun does not fire
        if R:block_fire() then state.Gamepad.bRightTrigger=0 end
        -- V137: the left trigger never scopes / aims a gun (our grab already read it)
        if G.ranged then
            -- V234: a beam weapon's left trigger is its own function (not while a grab is going on)
            if G.energy and not (grip and not G.skip_press and (R:holding() or G.latch)) then
                if left_trigger() then state.Gamepad.bLeftTrigger=255 end
            else state.Gamepad.bLeftTrigger=0 end
        end
        if G.press_x>0 then G.press_x=G.press_x-1;state.Gamepad.wButtons=state.Gamepad.wButtons|X_BUTTON end
    end)
end)

callbacks.on_script_reset(function()
    pcall(drop_all,"script reset")
    destroy(G.flash);G.flash=nil
    pcall(drop_parts)
    pcall(quill_drop)
    if LM then pcall(LM.drop,u) end
    for _,f in ipairs(G.falling) do destroy(f.c) end
    G.falling={}
end)

log("V125 MANUAL RELOAD ready | pull the magazine with LEFT grip, take a new one over the LEFT shoulder, push it in, rack the slide | X still reloads as before | V279: crossbows - bolt over the LEFT shoulder, onto the string, pull the string back")
