-- AFVRBridge: UE4SS companion for the Abiotic Factor VR (UEVR) mod.
-- Install: <game>\AbioticFactor\Binaries\Win64\ue4ss\Mods\AFVRBridge\
--
-- What it does (only while the UEVR mod asks it to):
--   Melee: the game's hit is a few traces swept around the player's
--   LastMeleeSwingRotation. The UEVR mod puts the direction of the weapon tip
--   (or of the exact spot the tip touched) on a small marker component on the
--   player. Straight after the game's own swing functions run, this copies
--   that direction into LastMeleeSwingRotation, so the game's next hit trace
--   goes where the VR weapon is. Damage, durability, effects and multiplayer
--   stay the game's own.
--   It also logs where each melee hit actually landed versus the VR target.
--
-- Without the UEVR mod running there is no marker and this does nothing.

local TAG="[AFVRBridge] "
local COMPANION_VERSION=345 -- raise whenever this file changes; the VR mod names the lowest one it needs
local MARK={X=0.0123,Y=0.0456,Z=0.0789} -- keep in step with abiotic_ue4ss_bridge.lua (UEVR side)
local PLAYER="/Game/Blueprints/Characters/Abiotic_PlayerCharacter.Abiotic_PlayerCharacter_C"
local MELEE="/Game/Blueprints/Items/Weapons/Abiotic_Weapon_Melee_ParentBP.Abiotic_Weapon_Melee_ParentBP_C"

local CONTACT=nil -- V201, set below
local S={hooked={},applied=0,skipped=0,set_mode=nil,hit_logs=0,hits=0,near=0,marker=nil,marker_owner=nil,scene_class=nil,errors=0}

local function log(msg) print(TAG..msg.."\n") end
local function close(a,b) return math.abs((a or 0)-(b or 0))<0.0005 end

local function ok_obj(o)
    if o==nil then return false end
    local ok,v=pcall(function() return o:IsValid() end)
    return ok and v==true
end

local function is_local_player(pawn)
    if not ok_obj(pawn) then return false end
    local ok,v=pcall(function() return pawn:IsLocallyControlled() end)
    return ok and v==true
end

-- V309: nothing of this mod runs on UE4SS's own timer thread any more once the hooks are in.
-- UE4SS (the 3.0.1 beta builds of autumn 2026) runs LoopAsync / ExecuteWithDelay functions on
-- a second thread WITHOUT the lock its hooks take, in the same Lua state. A function made or
-- run there while the game thread is busy in this mod's hooks (a new area loading, a player
-- joining: hundreds of BeginPlay calls) can corrupt that state - the game then crashes
-- inside UE4SS.dll a moment later (three such crashes on 2026-12-07). So everything timed
-- is now done on the game thread, from hooks that run there anyway: gt_pump() is called at
-- the start of them (the player's own Tick most of all) and does what is due.
local GT={jobs={},n=0,second=0,gun=0,inside=false,every_second=nil,gun_step=nil,tick=false}
-- run fn on the game thread, `seconds` from now (next pump after that)
local function gt_after(seconds,fn)
    GT.n=GT.n+1
    GT.jobs[GT.n]={at=os.clock()+seconds,fn=fn}
end
local function gt_pump()
    if GT.inside then return end
    local now=os.clock()
    if GT.n==0 and now<GT.second and now<GT.gun then return end
    GT.inside=true
    local i=1
    while i<=GT.n do
        local j=GT.jobs[i]
        if now>=j.at then
            GT.jobs[i]=GT.jobs[GT.n];GT.jobs[GT.n]=nil;GT.n=GT.n-1
            pcall(j.fn)
        else i=i+1 end
    end
    if now>=GT.second then
        GT.second=now+1.0
        if GT.every_second then pcall(GT.every_second) end
    end
    if now>=GT.gun then
        GT.gun=now+3.0
        if GT.gun_step then pcall(GT.gun_step) end
    end
    GT.inside=false
end

-- The UEVR mod's markers on this pawn (cached until the pawn changes).
-- which: "aim" (melee swing direction) or "muzzle" (VR gun barrel).
local MARKS={aim=MARK,muzzle={X=0.0234,Y=0.0567,Z=0.0891},throw={X=0.0345,Y=0.0678,Z=0.0912},feedback={X=0.0456,Y=0.0789,Z=0.0123},blade={X=0.0567,Y=0.0891,Z=0.0234},use={X=0.0678,Y=0.0912,Z=0.0345},head1={X=0.0789,Y=0.0123,Z=0.0456},head2={X=0.0891,Y=0.0234,Z=0.0567},fistr={X=0.0912,Y=0.0345,Z=0.0678},fistl={X=0.0123,Y=0.0789,Z=0.0456},strike={X=0.0234,Y=0.0891,Z=0.0567},clink={X=0.0345,Y=0.0912,Z=0.0789}} -- V140: throw = right-hand velocity; V309: use = "press use now"
local cache={}
local function is_mark(c,m)
    local ok,r=pcall(function()
        local s=c.RelativeScale3D
        return close(s.X,m.X) and close(s.Y,m.Y) and close(s.Z,m.Z)
    end)
    return ok and r==true
end
local function find_marker(pawn,which)
    local m=MARKS[which]
    local key=pawn:GetAddress()
    -- V337: one entry per owner. (There was one entry per marker kind: every shot an NPC
    -- fired asked for ITS "muzzle" marker and threw the player's away, and the next look for
    -- the player's walked all the player's parts again - 91 times in one 15-minute session.)
    local slot=cache[which]
    if not slot then slot={n=0,by={}};cache[which]=slot end
    local e=slot.by[key]
    if not e then
        if slot.n>=6 then slot.by={};slot.n=0 end
        e={owner=key,next_wide=0};slot.by[key]=e;slot.n=slot.n+1
    end
    -- V325: a marker kept from before is asked twice a second whether it still IS our marker.
    -- (The VR mod makes a new one when your pawn changes - a vehicle ride - and takes the mark
    -- off the old one; until V324 the old one stayed marked and was read for ever.)
    if ok_obj(e.found) then
        local now=os.clock()
        if now<(e.verify_at or 0) then return e.found end
        e.verify_at=now+0.5
        if is_mark(e.found,m) then return e.found end
        e.next_local=0
        if not e.lost_logged then e.lost_logged=true;log("marker replaced by the VR mod ("..which.."): looking for the new one") end
    end
    e.found=nil
    -- V141: the markers live on the player: look there first (cheap), at most
    -- twice a second, before the slow world-wide search
    if os.clock()>=(e.next_local or 0) then
        -- V328: the head markers do not exist with a VR mod older than V328 (and are only made
        -- once a wide-headed weapon is held): after 6 looks they are looked for every 5 s only
        e.misses=(e.misses or 0)+1
        e.next_local=os.clock()+(((which=="head1" or which=="head2" or which=="fistr" or which=="fistl" or which=="strike" or which=="clink") and e.misses>6) and 5 or 0.5)
        pcall(function()
            S.scene_class=S.scene_class or StaticFindObject("/Script/Engine.SceneComponent")
            local list=pawn:K2_GetComponentsByClass(S.scene_class)
            local function check(c)
                if e.found then return end
                local o=c
                if (type(c)=="userdata" or type(c)=="table") and c.get then pcall(function() o=c:get() end) end
                if ok_obj(o) and is_mark(o,m) then e.found=o end
            end
            local walked=false
            if list and list.ForEach then walked=pcall(function() list:ForEach(function(_,c) check(c) end) end) end
            if not walked then for _,c in ipairs(list or {}) do check(c) end end
        end)
        if e.found then
            e.misses=0
            if not e.local_logged then e.local_logged=true;log("marker found on the player ("..which..")") end
            return e.found
        end
    end
    -- V154: no more world-wide searches (each one froze the game for ~120-150 ms;
    -- the markers are always on the player, found above)
    if true then return nil end
    if os.clock()<e.next_wide then return nil end
    -- V137: each failed search waits longer (10, 20, 40 ... 300 s). A world-wide
    -- search costs 120-160 ms; every 10 s it was a regular hitch.
    e.wait=math.min((e.wait or 5)*2,300)
    e.next_wide=os.clock()+e.wait
    local t0,total=os.clock(),0
    pcall(function()
        local all=FindAllOf("SceneComponent")
        if all then
            for _,c in ipairs(all) do
                total=total+1
                if ok_obj(c) and is_mark(c,m) then e.found=c;break end
            end
        end
    end)
    e.logs=(e.logs or 0)+1
    if e.logs<=5 then
        log(string.format("marker search (%s) | found=%s | scene_components_checked=%d | took_ms=%.0f",which,tostring(e.found~=nil),total,(os.clock()-t0)*1000))
    end
    return e.found
end
local function marker_for(pawn) return find_marker(pawn,"aim") end

local function write_rotation(pawn,r)
    -- Prefer whole-struct assignment; fall back to field writes. Checked once.
    if S.set_mode~="fields" then
        local ok=pcall(function() pawn.LastMeleeSwingRotation={Pitch=r.Pitch,Yaw=r.Yaw,Roll=r.Roll} end)
        if ok and S.set_mode=="table" then return true end
        if ok then
            local back=pawn.LastMeleeSwingRotation
            if close(back.Yaw,r.Yaw) and close(back.Pitch,r.Pitch) then
                S.set_mode="table";log("LastMeleeSwingRotation written as a table");return true
            end
        end
    end
    local ok=pcall(function()
        local cur=pawn.LastMeleeSwingRotation
        cur.Pitch=r.Pitch;cur.Yaw=r.Yaw;cur.Roll=r.Roll
    end)
    if ok and S.set_mode~="fields" then S.set_mode="fields";log("LastMeleeSwingRotation written field by field") end
    return ok
end

-- Copy the VR swing direction into the game's swing, if the UEVR mod is aiming.
local function aim(context,why)
    local ok,err=pcall(function()
        local pawn=context:get()
        if not is_local_player(pawn) then return end
        local m=marker_for(pawn)
        if not m then return end
        if m.bHiddenInGame then S.skipped=S.skipped+1;return end
        local r=m:K2_GetComponentRotation()
        if write_rotation(pawn,r) then
            S.applied=S.applied+1
            if S.applied<=5 or S.applied%200==0 then
                log(string.format("aimed the game's swing | after=%s | yaw=%.1f pitch=%.1f | total=%d",why,r.Yaw,r.Pitch,S.applied))
            end
        end
    end)
    if not ok then
        S.errors=S.errors+1
        if S.errors<=5 then log("aim failed after "..why..": "..tostring(err)) end
    end
end

local function vlen(x,y,z) return math.sqrt(x*x+y*y+z*z) end
local function forward(r)
    local p,y=math.rad(r.Pitch),math.rad(r.Yaw)
    return {X=math.cos(p)*math.cos(y),Y=math.cos(p)*math.sin(y),Z=math.sin(p)}
end

-- V265: guns with no powder (the quill rifle) make no muzzle flash. The UEVR mod
-- makes no light for them (V157), yet a flash was still seen on the quill rifle in
-- the 2026-11-23 test, and none of the effects this bridge moves (V122/V244) came
-- from that gun. So for a short moment after each shot of such a gun:
--  * an effect the game spawns near the VR barrel or the camera is not shown
--    (spawned at a place, or attached to the gun);
--  * every effect spawned in that moment is logged ("NO-FLASH GUN"), and so are the
--    projectile's own parts and the gun's lights, so anything still seen can be
--    named exactly from the next log.
local NOFLASH={tokens={"quill"},until_t=0,gun=nil,pawn=nil,logs=0,hidden=0,part_logs=0,light_logs=0,
    WINDOW=0.35,NEAR_BARREL=120,NEAR_CAMERA=170}
local function noflash_gun(pawn)
    local n=nil
    pcall(function() n=pawn.ItemInHand_BP:GetClass():GetFName():ToString() end)
    if not n then return nil end
    local l=n:lower()
    for _,t in ipairs(NOFLASH.tokens) do if l:find(t,1,true) then return n end end
    return nil
end
local function noflash_active() return os.clock()<NOFLASH.until_t end
local function noflash_each(list,fn)
    local walked=false
    if list and list.ForEach then walked=pcall(function() list:ForEach(function(_,c) fn(c) end) end) end
    if not walked then for _,c in ipairs(list or {}) do fn(c) end end
end
local function noflash_obj(c)
    local o=c
    pcall(function() if c.get then o=c:get() end end)
    return o
end
-- the lights on the game's own gun (a flash can be a light switched on for a moment)
local function noflash_lights(pawn,when)
    if NOFLASH.light_logs>=4 then return end
    NOFLASH.light_logs=NOFLASH.light_logs+1
    pcall(function()
        NOFLASH.light_class=NOFLASH.light_class or StaticFindObject("/Script/Engine.LightComponent")
        local it=pawn.ItemInHand_BP
        if not ok_obj(it) or not NOFLASH.light_class then return end
        local parts={}
        noflash_each(it:K2_GetComponentsByClass(NOFLASH.light_class),function(c)
            local o=noflash_obj(c)
            if not ok_obj(o) then return end
            local nm,vis,inten="?","?","?"
            pcall(function() nm=o:GetFName():ToString() end)
            pcall(function() vis=tostring(o:IsVisible()) end)
            pcall(function() inten=string.format("%.0f",o.Intensity) end)
            parts[#parts+1]=nm.."(visible="..vis..",intensity="..inten..")"
        end)
        log("NO-FLASH GUN lights on the game's gun "..when.." | "..tostring(NOFLASH.gun).." | "..(#parts>0 and table.concat(parts,", ") or "none"))
    end)
end
-- the projectile's own parts (meshes, effects, lights), twice a session
local function noflash_parts(actor)
    if NOFLASH.part_logs>=2 then return end
    NOFLASH.part_logs=NOFLASH.part_logs+1
    pcall(function()
        S.scene_class=S.scene_class or StaticFindObject("/Script/Engine.SceneComponent")
        local parts={}
        noflash_each(actor:K2_GetComponentsByClass(S.scene_class),function(c)
            local o=noflash_obj(c)
            if not ok_obj(o) or #parts>=16 then return end
            local cls,nm,extra,vis="?","?","","?"
            pcall(function() cls=o:GetClass():GetFName():ToString() end)
            pcall(function() nm=o:GetFName():ToString() end)
            pcall(function() local a=o:GetAsset();if a then extra=" asset="..a:GetFName():ToString() end end)
            pcall(function() local i=o.Intensity;if type(i)=="number" then extra=extra..string.format(" intensity=%.0f",i) end end)
            pcall(function() vis=tostring(o:IsVisible()) end)
            parts[#parts+1]=cls..":"..nm..extra.." visible="..vis
        end)
        local n="?"
        pcall(function() n=actor:GetFName():ToString() end)
        log("NO-FLASH GUN projectile parts | "..n.." | "..(#parts>0 and table.concat(parts," ; ") or "none found"))
    end)
end
-- a shot of a no-flash gun: open the moment in which its effects are not shown
local function noflash_arm(pawn,why)
    local n=noflash_gun(pawn)
    if not n then return false end
    local first=not noflash_active()
    NOFLASH.until_t=os.clock()+NOFLASH.WINDOW
    NOFLASH.gun=n;NOFLASH.pawn=pawn
    if first and NOFLASH.light_logs<4 then
        noflash_lights(pawn,"at the shot ("..why..")")
        gt_after(0.06,function() if ok_obj(pawn) then noflash_lights(pawn,"60 ms after the shot") end end)
    end
    return true
end
-- how far a place is from the VR barrel and from the camera; near either = part of the shot
local function noflash_near(at)
    local pawn=NOFLASH.pawn
    local fb,fc=-1,-1
    pcall(function()
        local m=find_marker(pawn,"muzzle")
        if m then local b=m:K2_GetComponentLocation();fb=vlen(at.X-b.X,at.Y-b.Y,at.Z-b.Z) end
    end)
    pcall(function()
        local c=pawn:GetController().PlayerCameraManager:GetCameraLocation()
        fc=vlen(at.X-c.X,at.Y-c.Y,at.Z-c.Z)
    end)
    return (fb>=0 and fb<=NOFLASH.NEAR_BARREL) or (fc>=0 and fc<=NOFLASH.NEAR_CAMERA),fb,fc
end
-- an effect spawned at a place (not attached) while a no-flash gun has just fired
local function noflash_at(kind,system,loc)
    if not noflash_active() then return end
    pcall(function()
        local l=loc:get()
        local at={X=l.X,Y=l.Y,Z=l.Z}
        local name="?"
        pcall(function() name=system:get():GetFName():ToString() end)
        local hide,fb,fc=noflash_near(at)
        if hide then
            -- spawned far below the map: it plays and goes away by itself, unseen
            loc:set({X=at.X,Y=at.Y,Z=at.Z-1000000})
            NOFLASH.hidden=NOFLASH.hidden+1
        end
        if NOFLASH.logs<16 then
            NOFLASH.logs=NOFLASH.logs+1
            log(string.format("NO-FLASH GUN %s effect spawned at a place | %s | %s | from_vr_barrel_cm=%.0f | from_camera_cm=%.0f | %s | hidden_total=%d",
                kind,tostring(NOFLASH.gun),name,fb,fc,hide and "HIDDEN" or "left alone (far away: a hit)",NOFLASH.hidden))
        end
    end)
end
local function angle_to(dir,r)
    if not r then return -1 end
    local f=forward(r)
    local d=math.max(-1,math.min(1,dir.X*f.X+dir.Y*f.Y+dir.Z*f.Z))
    return math.deg(math.acos(d))
end

-- Where the game's melee hit really landed, compared with the VR target.
local function on_hit(context,hit_param)
    pcall(function()
        local weapon=context:get()
        local pawn=nil
        pcall(function() pawn=weapon:GetOwner() end)
        if not is_local_player(pawn) then
            pcall(function() pawn=weapon.Instigator end)
            if not is_local_player(pawn) then return end
        end
        S.hits=S.hits+1
        -- V201: a game hit in the same swing after the contact hit = the game's sweep still ran
        if CONTACT and not CONTACT.in_call and os.clock()>(CONTACT.vr_until or 0) and CONTACT.hit_this_swing then
            CONTACT.game_hits_after=CONTACT.game_hits_after+1
            if CONTACT.game_hits_after<=5 then log("MELEE CONTACT HITS | the game's own sweep also hit in that swing | times="..CONTACT.game_hits_after) end
        end
        -- V141: tell the UEVR mod the hit landed (it buzzes the hand): a counter
        -- in the feedback marker's relative location X
        pcall(function()
            local fm=find_marker(pawn,"feedback")
            if fm then
                local r=fm.RelativeLocation
                fm.RelativeLocation={X=(r.X or 0)+1,Y=r.Y or 0,Z=r.Z or 0}
            end
        end)
        local m=marker_for(pawn)
        local hit=hit_param:get()
        local p=hit.ImpactPoint
        local text=string.format("melee hit at %.0f,%.0f,%.0f",p.X,p.Y,p.Z)
        -- V196: where the game's hit trace ran (start/end), from the camera and the VR target
        pcall(function()
            local ts,te=hit.TraceStart,hit.TraceEnd
            local cam=pawn:GetController().PlayerCameraManager:GetCameraLocation()
            local t=(m and not m.bHiddenInGame) and m:K2_GetComponentLocation() or nil
            text=text..string.format(" | trace_start_from_camera_cm=%.0f | trace_len_cm=%.0f",vlen(ts.X-cam.X,ts.Y-cam.Y,ts.Z-cam.Z),vlen(te.X-ts.X,te.Y-ts.Y,te.Z-ts.Z))
            if t then text=text..string.format(" | trace_start_from_vr_target_cm=%.0f | trace_end_from_vr_target_cm=%.0f",vlen(ts.X-t.X,ts.Y-t.Y,ts.Z-t.Z),vlen(te.X-t.X,te.Y-t.Y,te.Z-t.Z)) end
        end)
        if m and not m.bHiddenInGame then
            local t=m:K2_GetComponentLocation()
            local dx,dy,dz=p.X-t.X,p.Y-t.Y,p.Z-t.Z
            local dist=math.sqrt(dx*dx+dy*dy+dz*dz)
            if dist<=40 then S.near=S.near+1 end
            text=text..string.format(" | distance_from_vr_target_cm=%.0f | near_target=%d of %d",dist,S.near,S.hits)
        else
            text=text.." | vr_target=none (not aimed)"
        end
        -- Which direction did the game's hit follow? (angle from the camera to the hit)
        pcall(function()
            local pc=pawn:GetController()
            local cam=pc.PlayerCameraManager:GetCameraLocation()
            local dx,dy,dz=p.X-cam.X,p.Y-cam.Y,p.Z-cam.Z
            local l=math.sqrt(dx*dx+dy*dy+dz*dz)
            if l<1 then return end
            local dir={X=dx/l,Y=dy/l,Z=dz/l}
            local last=pawn.LastMeleeSwingRotation
            local ctrl=pc:GetControlRotation()
            local vr=(m and not m.bHiddenInGame) and m:K2_GetComponentRotation() or nil
            text=text..string.format(" | hit_dist_from_camera_cm=%.0f | deg_off: swing_rotation=%.0f control_rotation=%.0f vr_aim=%.0f",l,angle_to(dir,last),angle_to(dir,ctrl),angle_to(dir,vr))
        end)
        if S.hit_logs<40 then S.hit_logs=S.hit_logs+1;log(text) end
    end)
end

-- V121: arrows / bolts / other projectiles you fire start at the VR gun's barrel
-- and fly where the gun aims (the game spawns them at the camera).
local P={moved=0,skipped=0,logs=0,errors=0}
local SHOT_LAST=nil -- V196: set by the shot line-up below
local function redirect_projectile(actor)
    if not ok_obj(actor) then return end
    local pawn=nil
    pcall(function() pawn=actor:GetInstigator() end)
    if not is_local_player(pawn) then pcall(function() pawn=actor:GetOwner() end) end
    if not is_local_player(pawn) then return end
    -- only actors that move as projectiles
    local pm=nil
    pcall(function()
        P.class=P.class or StaticFindObject("/Script/Engine.ProjectileMovementComponent")
        if P.class then pm=actor:GetComponentByClass(P.class) end
    end)
    if not ok_obj(pm) then return end
    -- V265: a projectile of a no-flash gun (quill rifle): its moment is open and its parts are logged
    if noflash_arm(pawn,"projectile") then noflash_parts(actor) end
    local m=find_marker(pawn,"muzzle")
    if not m or m.bHiddenInGame then P.skipped=P.skipped+1;return end
    local pc=pawn:GetController()
    local cam=pc.PlayerCameraManager:GetCameraLocation()
    local at=actor:K2_GetActorLocation()
    local from_cam=vlen(at.X-cam.X,at.Y-cam.Y,at.Z-cam.Z)
    if from_cam>150 then P.skipped=P.skipped+1;return end -- already somewhere else: not one of the camera-spawned ones
    local muzzle=m:K2_GetComponentLocation()
    local aim=pc:GetControlRotation()
    local p,y=math.rad(aim.Pitch),math.rad(aim.Yaw)
    local f={X=math.cos(p)*math.cos(y),Y=math.cos(p)*math.sin(y),Z=math.sin(p)}
    -- V196: fly from the barrel to the point the barrel aims at (lined-up shot)
    local L=SHOT_LAST
    if L and L.point and os.clock()-L.at<0.3 then
        local dx,dy,dz=L.point.X-muzzle.X,L.point.Y-muzzle.Y,L.point.Z-muzzle.Z
        local l=vlen(dx,dy,dz)
        if l>20 then
            f={X=dx/l,Y=dy/l,Z=dz/l}
            aim={Pitch=math.deg(math.asin(math.max(-1,math.min(1,f.Z)))),Yaw=math.deg(math.atan(f.Y,f.X)),Roll=0}
        end
    end
    local v=pm.Velocity
    local speed=vlen(v.X,v.Y,v.Z)
    if speed<1 then speed=tonumber(pm.InitialSpeed) or 0 end
    actor:K2_SetActorLocationAndRotation({X=muzzle.X,Y=muzzle.Y,Z=muzzle.Z},{Pitch=aim.Pitch,Yaw=aim.Yaw,Roll=0},false,{},true)
    if speed>0 then pm.Velocity={X=f.X*speed,Y=f.Y*speed,Z=f.Z*speed} end
    P.moved=P.moved+1
    if P.logs<15 then
        P.logs=P.logs+1
        log(string.format("projectile moved to the VR barrel | %s | was_from_camera_cm=%.0f | moved_cm=%.0f | speed=%.0f | total=%d",
            actor:GetFName():ToString(),from_cam,vlen(muzzle.X-at.X,muzzle.Y-at.Y,muzzle.Z-at.Z),speed,P.moved))
    end
end

-- V196: shots line up with the VR barrel. The game works out every shot from
-- the camera along the aim (GetBulletFireAngle), so the bullet travels beside
-- the barrel, 40-60 cm off: up close it missed what the barrel pointed at.
-- After the game has worked out the shot, the barrel's own line is traced to
-- the first thing it meets, and the shot is turned to pass through that point.
-- Spread the game added is kept. Off: SHOT.enabled=false.
local SHOT={enabled=true,logs=0,lined=0,skipped=0,errors=0,MAX_DEG=25,RANGE=100000,last=nil,checks=0}
local function unit3(x,y,z) local l=vlen(x,y,z);if l<1e-6 then return nil end;return {X=x/l,Y=y/l,Z=z/l} end
local function dot3(a,b) return a.X*b.X+a.Y*b.Y+a.Z*b.Z end
local KSL=nil
local function kismet()
    if ok_obj(KSL) then return KSL end
    pcall(function() KSL=StaticFindObject("/Script/Engine.Default__KismetSystemLibrary") end)
    return ok_obj(KSL) and KSL or nil
end
-- first blocking point along a line; nil when nothing is hit
local function trace(pawn,a,b,ignore)
    local k=kismet()
    if not k then return nil end
    local hit={}
    local col={R=0,G=0,B=0,A=0}
    local ok,was=pcall(function() return k:LineTraceSingle(pawn,a,b,0,false,ignore,0,hit,true,col,col,0.0) end)
    if not ok then
        -- some UE4SS builds refuse an ignore list: try without one
        ok,was=pcall(function() return k:LineTraceSingle(pawn,a,b,0,false,{},0,hit,true,col,col,0.0) end)
        if not ok then return nil,"trace failed: "..tostring(was) end
    end
    if not was then return nil end
    local p=nil
    pcall(function() local q=hit.ImpactPoint;p={X=q.X,Y=q.Y,Z=q.Z} end)
    if not p then pcall(function() local q=hit.Location;p={X=q.X,Y=q.Y,Z=q.Z} end) end
    local who="?"
    pcall(function() who=hit.HitObjectHandle.ReferenceObject:Get():GetFName():ToString() end)
    return p,who
end
local function on_fire_angle(self,start,range,_a3,_a4,_a5,dir,_a7,finish)
    if not SHOT.enabled then return end
    local ok,err=pcall(function()
        local pawn=self:get()
        if not is_local_player(pawn) then return end
        local m=find_marker(pawn,"muzzle")
        if not m or m.bHiddenInGame then SHOT.skipped=SHOT.skipped+1;return end
        local s=start:get();s={X=s.X,Y=s.Y,Z=s.Z}
        local d0=dir:get();local d=unit3(d0.X,d0.Y,d0.Z)
        if not d then return end
        local e0=nil;pcall(function() local e=finish:get();e0={X=e.X,Y=e.Y,Z=e.Z} end)
        local len=SHOT.RANGE
        pcall(function() local r=tonumber(range:get());if r and r>100 then len=r end end)
        local bl=m:K2_GetComponentLocation()
        local bf=forward(m:K2_GetComponentRotation())
        if math.deg(math.acos(math.max(-1,math.min(1,dot3(bf,d)))))>SHOT.MAX_DEG then SHOT.skipped=SHOT.skipped+1;return end
        local a={X=bl.X+bf.X*5,Y=bl.Y+bf.Y*5,Z=bl.Z+bf.Z*5}
        local b={X=bl.X+bf.X*len,Y=bl.Y+bf.Y*len,Z=bl.Z+bf.Z*len}
        local ignore={pawn}
        pcall(function() local it=pawn.ItemInHand_BP;if ok_obj(it) then ignore[#ignore+1]=it end end)
        local p,who=trace(pawn,a,b,ignore)
        if not p then p=b;who=who or "nothing (far point)" end
        local nd=unit3(p.X-s.X,p.Y-s.Y,p.Z-s.Z)
        if not nd then return end
        -- keep the game's spread: the end point's offset from the aim, carried over
        local ed=nil
        if e0 then ed=unit3(e0.X-s.X,e0.Y-s.Y,e0.Z-s.Z) end
        local fd=nd
        if ed then
            local sx,sy,sz=ed.X-d.X,ed.Y-d.Y,ed.Z-d.Z
            fd=unit3(nd.X+sx,nd.Y+sy,nd.Z+sz) or nd
        end
        local el=len
        if e0 then el=vlen(e0.X-s.X,e0.Y-s.Y,e0.Z-s.Z);if el<100 then el=len end end
        dir:set({X=nd.X,Y=nd.Y,Z=nd.Z})
        finish:set({X=s.X+fd.X*el,Y=s.Y+fd.Y*el,Z=s.Z+fd.Z*el})
        SHOT.lined=SHOT.lined+1
        SHOT.last={dir=nd,at=os.clock(),point=p}
        SHOT_LAST=SHOT.last
        if SHOT.logs<20 then
            SHOT.logs=SHOT.logs+1
            log(string.format("SHOT LINED UP | moved_deg=%.1f | aim_point_cm=%.0f | barrel_to_shot_start_cm=%.0f | aim_point_on=%s | total=%d",
                math.deg(math.acos(math.max(-1,math.min(1,dot3(d,nd))))),vlen(p.X-bl.X,p.Y-bl.Y,p.Z-bl.Z),vlen(s.X-bl.X,s.Y-bl.Y,s.Z-bl.Z),tostring(who),SHOT.lined))
        end
    end)
    if not ok then
        SHOT.errors=SHOT.errors+1
        if SHOT.errors<=5 then log("shot line-up failed: "..tostring(err)) end
    end
end
-- V214: the exact fix. Read from the game's blueprint ("Local Do Ranged Attack"):
-- a bullet is a line from the camera along the forward of the camera helper
-- AimSwayNode; arrows / bolts start at ProjectileSpawnLocation. Both are set
-- here at the start of every shot (GetWeaponProjectile is the first thing a
-- shot calls), so the game itself fires at the point the VR barrel aims at.
-- The UEVR mod does the same every frame; this makes each shot exact.
local AIMED={enabled=true,logs=0,count=0,errors=0}
local function on_before_shot(self)
    if not AIMED.enabled then return end
    local ok,err=pcall(function()
        local pawn=self:get()
        if not is_local_player(pawn) then return end
        noflash_arm(pawn,"shot") -- V265: the first thing a shot calls
        local m=find_marker(pawn,"muzzle")
        if not m or m.bHiddenInGame then return end
        local node,cam=pawn.AimSwayNode,pawn.FirstPersonCamera
        if not ok_obj(node) or not ok_obj(cam) then return end
        local bl=m:K2_GetComponentLocation()
        local bf=forward(m:K2_GetComponentRotation())
        local a={X=bl.X+bf.X*3,Y=bl.Y+bf.Y*3,Z=bl.Z+bf.Z*3}
        local b={X=bl.X+bf.X*20000,Y=bl.Y+bf.Y*20000,Z=bl.Z+bf.Z*20000}
        local ignore={pawn}
        pcall(function() local it=pawn.ItemInHand_BP;if ok_obj(it) then ignore[#ignore+1]=it end end)
        local p,who=trace(pawn,a,b,ignore)
        if not p then p={X=bl.X+bf.X*5000,Y=bl.Y+bf.Y*5000,Z=bl.Z+bf.Z*5000};who="nothing (far point)" end
        local c=cam:K2_GetComponentLocation()
        local d=unit3(p.X-c.X,p.Y-c.Y,p.Z-c.Z)
        if not d or vlen(p.X-c.X,p.Y-c.Y,p.Z-c.Z)<25 or dot3(d,bf)<0.5 then d=bf end
        local was=forward(node:K2_GetComponentRotation())
        local off=math.deg(math.acos(math.max(-1,math.min(1,dot3(was,d)))))
        -- V215: with the game's own recoil lift on top (V214 wiped it: no recoil)
        local lift=0
        pcall(function() lift=tonumber(pawn.AimRecoilAdditive) or 0 end)
        if lift~=lift then lift=0 end
        lift=math.max(-25,math.min(25,lift))
        node:K2_SetWorldRotation({Pitch=math.max(-89.9,math.min(89.9,math.deg(math.asin(math.max(-1,math.min(1,d.Z))))+lift)),Yaw=math.deg(math.atan(d.Y,d.X)),Roll=0},false,{},false)
        pcall(function()
            local sp=pawn.ProjectileSpawnLocation
            if ok_obj(sp) then sp:K2_SetWorldLocation({X=bl.X,Y=bl.Y,Z=bl.Z},false,{},false) end
        end)
        AIMED.count=AIMED.count+1
        if AIMED.logs<20 then
            AIMED.logs=AIMED.logs+1
            log(string.format("SHOT AIMED | aim was off the barrel point by deg=%.1f (includes recoil) | recoil_lift_deg=%.1f | aim_point_cm=%.0f | aim_point_on=%s | total=%d",
                off,lift,vlen(p.X-bl.X,p.Y-bl.Y,p.Z-bl.Z),tostring(who),AIMED.count))
        end
    end)
    if not ok then
        AIMED.errors=AIMED.errors+1
        if AIMED.errors<=5 then log("shot aim failed: "..tostring(err)) end
    end
end
-- check that the changed shot is the one the gun really fires
local function on_spawn_projectile(self,start,dir)
    if SHOT.checks>=10 or not SHOT.last or os.clock()-SHOT.last.at>0.5 then return end
    pcall(function()
        local d=dir:get();local u=unit3(d.X,d.Y,d.Z)
        if not u then return end
        SHOT.checks=SHOT.checks+1
        local a=math.deg(math.acos(math.max(-1,math.min(1,dot3(u,SHOT.last.dir)))))
        log(string.format("SHOT CHECK | the gun fired along the lined-up shot=%s | deg_from_it=%.1f",tostring(a<3),a))
    end)
end
-- V140: throwing with your real arm. The UEVR mod keeps the right hand's
-- velocity (cm/s) in the "throw" marker's relative location. Anything the local
-- player launches is checked a moment later (after the game has given it its
-- own speed): when the game's throw ran just now, the item gets the hand's
-- velocity instead (a still hand keeps the game's own throw).
-- V145: OFF - the user prefers the game's own throw direction and power
-- (release-to-throw on the UEVR side stays).
-- V345: a switch in the VR mod's menu instead of this constant (off there by default). The
-- VR mod writes YAW into the throw marker's relative yaw while the switch is on; an older
-- VR mod writes nothing there, so with it the game's own throw is always kept.
local TH={enabled=true,YAW=45,last=-100,logs=0,applied=0,kept=0,GAIN=1.5,MIN_HAND=150,MIN=350,MAX=3000}
local function hand_throw_wanted(pawn)
    if not TH.enabled then return false end
    local ok,want=pcall(function()
        local m=find_marker(pawn,"throw")
        if not m or m.bHiddenInGame then return false end
        return math.abs((tonumber(m.RelativeRotation.Yaw) or 0)-TH.YAW)<1
    end)
    return ok and want==true
end
local THROWN={"grenade","throw","molotov","dynamite","bomb","flashbang","frag","rock","spear","javelin"}
local function looks_thrown(name)
    local l=name:lower()
    for _,k in ipairs(THROWN) do if l:find(k,1,true) then return true end end
    return false
end
local function hand_throw(actor)
    if not ok_obj(actor) then return end
    -- V143: the game's throw hooks did not fire for the grenade (V142 log), so
    -- an item that looks thrown also counts
    local nm="?";pcall(function() nm=actor:GetFName():ToString() end)
    if os.clock()-TH.last>0.6 and not looks_thrown(nm) then return end
    local pawn=nil
    pcall(function() pawn=actor:GetInstigator() end)
    if not is_local_player(pawn) then pcall(function() pawn=actor:GetOwner() end) end
    if not is_local_player(pawn) then return end
    if not hand_throw_wanted(pawn) then return end
    local m=find_marker(pawn,"throw")
    if not m or m.bHiddenInGame then return end
    local hv=m.RelativeLocation
    local hs=vlen(hv.X,hv.Y,hv.Z)
    local name="?";pcall(function() name=actor:GetFName():ToString() end)
    local pm=nil
    pcall(function()
        P.class=P.class or StaticFindObject("/Script/Engine.ProjectileMovementComponent")
        if P.class then pm=actor:GetComponentByClass(P.class) end
    end)
    local gv=nil
    if ok_obj(pm) then pcall(function() local v=pm.Velocity;gv={X=v.X,Y=v.Y,Z=v.Z} end) end
    local gs=gv and vlen(gv.X,gv.Y,gv.Z) or -1
    if hs<TH.MIN_HAND then
        TH.kept=TH.kept+1
        if TH.logs<20 then TH.logs=TH.logs+1;log(string.format("THROW kept the game's | %s | hand_speed=%.0f cm/s (still hand) | game_speed=%.0f",name,hs,gs)) end
        return
    end
    local k=TH.GAIN
    local sp=hs*k
    if sp>TH.MAX then k=TH.MAX/hs elseif sp<TH.MIN then k=TH.MIN/hs end
    local v={X=hv.X*k,Y=hv.Y*k,Z=hv.Z*k}
    local how="none"
    if ok_obj(pm) then
        if pcall(function() pm.Velocity=v end) then how="projectile" end
    end
    if how=="none" then
        pcall(function()
            local root=actor.RootComponent
            if root and root.IsSimulatingPhysics and root:IsSimulatingPhysics(FName("None")) then
                root:SetPhysicsLinearVelocity(v,false,FName("None"));how="physics"
            end
        end)
    end
    if how~="none" then TH.applied=TH.applied+1 end
    if TH.logs<20 then
        TH.logs=TH.logs+1
        log(string.format("THROW with your hand | %s | hand_speed=%.0f cm/s | new_speed=%.0f | game_speed=%.0f | set_on=%s | total=%d",name,hs,vlen(v.X,v.Y,v.Z),gs,how,TH.applied))
    end
end
local function schedule_hand_throw(actor)
    -- V144: the actor is looked up again by its path when the moment comes
    -- (never touched through a reference that may have been destroyed meanwhile)
    local path=nil
    pcall(function() path=actor:GetFullName():match("^%S+%s+(.+)$") end)
    if not path then return end
    gt_after(0.035,function()
        local found=nil
        pcall(function() found=StaticFindObject(path) end)
        if not ok_obj(found) then return end
        local ok,err=pcall(hand_throw,found)
        if not ok and TH.logs<20 then TH.logs=TH.logs+1;log("THROW failed: "..tostring(err)) end
    end)
end
local function on_begin_play(ctx)
    gt_pump()
    pcall(function()
        local a=ctx:get()
        local inst=nil;pcall(function() inst=a:GetInstigator() end)
        if not is_local_player(inst) then pcall(function() inst=a:GetOwner() end) end
        -- V144: only something that is plausibly a throw is followed up a
        -- moment later (V143 queued every actor spawned while loading - pests,
        -- AI controllers... - and the game crashed loading in)
        if TH.enabled and is_local_player(inst) and hand_throw_wanted(inst) then
            local n="?";pcall(function() n=a:GetFName():ToString() end)
            local thrown=looks_thrown(n) or os.clock()-TH.last<=0.6
            if thrown then
                local pm=nil
                pcall(function()
                    P.class=P.class or StaticFindObject("/Script/Engine.ProjectileMovementComponent")
                    if P.class then pm=a:GetComponentByClass(P.class) end
                end)
                if ok_obj(pm) then
                    schedule_hand_throw(a)
                    TH.seen=(TH.seen or 0)+1
                    if TH.seen<=20 then log("THROW candidate | "..n) end
                end
            end
        end
    end)
    local ok,err=pcall(function() redirect_projectile(ctx:get()) end)
    if not ok then
        P.errors=P.errors+1
        if P.errors<=5 then log("projectile redirect failed: "..tostring(err)) end
    end
end
local begin_play_hooked=false
local function hook_begin_play()
    if begin_play_hooked then return end
    if type(RegisterBeginPlayPreHook)=="function" then
        begin_play_hooked=pcall(RegisterBeginPlayPreHook,on_begin_play)
        if begin_play_hooked then log("projectile redirect ready (BeginPlay pre-hook)") end
    end
    if not begin_play_hooked and type(RegisterBeginPlayPostHook)=="function" then
        begin_play_hooked=pcall(RegisterBeginPlayPostHook,on_begin_play)
        if begin_play_hooked then log("projectile redirect ready (BeginPlay post-hook)") end
    end
    if not begin_play_hooked then log("projectile redirect unavailable: no BeginPlay hook in this UE4SS"); begin_play_hooked=true end
end

-- V122: muzzle flashes. The game spawns its fire effects attached to its own
-- (hidden) gun; when that is the local player's, they are attached to the VR
-- barrel instead. Native functions, so these hooks run BEFORE the spawn.
local FX={logs=0,moved=0,errors=0,fp_off=0,fp_logs=0}
-- V244: the game's OWN muzzle flash on the VR gun. Read from the game's blueprint
-- (Abiotic_Weapon_Gun_ParentBP.TryCreateMuzzleFlash): for your own gun the game
-- spawns the gun's MuzzleFlashEffect (Niagara) on the first-person gun's "Muzzle"
-- socket, sets the effect's "FirstPerson" variable to 1 (drawn as a view-model:
-- wrong size and place in VR - the flash seen behind the barrel in V137-V140),
-- tints it, then activates it. Other players see the same effect with
-- FirstPerson 0. So: the effect is moved onto the VR barrel and its FirstPerson
-- is set to 0 - the game's own flash animation, drawn like everyone else's.
-- false = V137 behaviour (the game's flash hidden; the UEVR mod's light only).
FX.GAME_FLASH=true
local function owner_pawn(comp)
    local o=nil
    pcall(function() o=comp:GetOwner() end)
    if is_local_player(o) then return o end
    local p=nil
    pcall(function() p=o:GetOwner() end)
    if is_local_player(p) then return p end
    pcall(function() p=o:GetInstigator() end)
    if is_local_player(p) then return p end
    return nil
end
local function fx_pre(kind,attach,socket,loc,rot,loctype,activate,scale,system)
    local ok,err=pcall(function()
        local comp=attach:get()
        if not ok_obj(comp) then return end
        local pawn=owner_pawn(comp)
        if not pawn then return end
        local sname="None"
        pcall(function() sname=socket:get():ToString() end)
        local l=sname:lower()
        local fire=l:find("muzzle",1,true) or l:find("barrel",1,true) or l:find("fire",1,true) or l:find("flash",1,true)
        -- V265: just after a shot of a no-flash gun (quill rifle), nothing put on that gun
        -- (or on a fire socket) is shown: hidden the V137 way
        if noflash_active() then
            local on_gun=false
            pcall(function() local it=pawn.ItemInHand_BP;on_gun=ok_obj(it) and comp:GetOwner():GetAddress()==it:GetAddress() end)
            if on_gun or fire then
                local md=-1
                pcall(function() md=tonumber(loctype:get()) or -1 end)
                if activate then pcall(function() activate:set(false) end) end
                if scale then pcall(function() scale:set({X=0,Y=0,Z=0}) end) end
                if md==1 then
                    pcall(function() local w=comp:K2_GetComponentLocation();loc:set({X=w.X,Y=w.Y,Z=w.Z-1000000}) end)
                else
                    pcall(function() loctype:set(0) end);loc:set({X=0,Y=0,Z=-1000000})
                end
                NOFLASH.hidden=NOFLASH.hidden+1
                if NOFLASH.logs<16 then
                    NOFLASH.logs=NOFLASH.logs+1
                    local sys="?"
                    pcall(function() sys=system:get():GetFName():ToString() end)
                    log(string.format("NO-FLASH GUN %s effect on the gun HIDDEN | %s | %s | socket=%s | hidden_total=%d",kind,tostring(NOFLASH.gun),sys,sname,NOFLASH.hidden))
                end
                return
            end
        end
        local m=fire and find_marker(pawn,"muzzle") or nil
        local moved=m~=nil and not m.bHiddenInGame
        local mode,detail=-1,""
        pcall(function() mode=tonumber(loctype:get()) or -1 end)
        if moved then
            -- V123: the game spawns these in world mode (EAttachLocation 1, KeepWorldPosition):
            -- then Location/Rotation are WORLD values and must be the barrel's own.
            local was=nil
            pcall(function() was=comp:GetSocketLocation(FName(sname)) end)
            local ml=m:K2_GetComponentLocation()
            local mr=m:K2_GetComponentRotation()
            attach:set(m)
            socket:set(FName("None"))
            if mode==1 then
                loc:set({X=ml.X,Y=ml.Y,Z=ml.Z})
                rot:set({Pitch=mr.Pitch,Yaw=mr.Yaw,Roll=mr.Roll})
            else
                loc:set({X=0,Y=0,Z=0})
                rot:set({Pitch=0,Yaw=0,Roll=0})
            end
            if was then
                local dx,dy,dz=was.X-ml.X,was.Y-ml.Y,was.Z-ml.Z
                detail=string.format(" | game_muzzle_to_vr_barrel_cm=%.0f",math.sqrt(dx*dx+dy*dy+dz*dz))
            end
            FX.moved=FX.moved+1
            if FX.GAME_FLASH and kind=="niagara" then
                -- V244: kept and shown at the barrel, at the world size (keep world
                -- position: the marker itself is scaled tiny, an effect snapped to it would be too)
                pcall(function() loctype:set(1) end)
                loc:set({X=ml.X,Y=ml.Y,Z=ml.Z})
                rot:set({Pitch=mr.Pitch,Yaw=mr.Yaw,Roll=mr.Roll})
                FX.marker_key=nil
                pcall(function() FX.marker_key=m:GetAddress() end)
                FX.marker_until=os.clock()+1.0
                detail=detail.." | game_flash_shown_at_vr_barrel=true"
            else
            -- V137: the game's flash is drawn with view-model shaders at the
            -- game's invisible first-person body, wherever it is attached. It is
            -- not shown; the UEVR mod lights the visible gun's muzzle instead.
            if activate then pcall(function() activate:set(false) end) end
            if scale then pcall(function() scale:set({X=0,Y=0,Z=0}) end) end
            -- V140: and it is spawned far below the map, so even if the game
            -- activates it later it is never seen (the user still saw a big
            -- bright flash behind the barrel)
            -- (location mode 2 = snap to the attach point ignores Location, so it is
            -- switched to 0 = keep relative offset first)
            if mode==1 then loc:set({X=ml.X,Y=ml.Y,Z=ml.Z-1000000})
            else pcall(function() loctype:set(0) end);loc:set({X=0,Y=0,Z=-1000000}) end
            detail=detail.." | game_flash_hidden=true"
            end
        end
        if FX.logs<20 then
            FX.logs=FX.logs+1
            local cname="?"
            pcall(function() cname=comp:GetFName():ToString() end)
            log(string.format("%s effect for your weapon | attached_to=%s | socket=%s | location_mode=%d | moved_to_vr_barrel=%s%s",kind,cname,sname,mode,tostring(moved),detail))
        end
    end)
    if not ok then
        FX.errors=FX.errors+1
        if FX.errors<=5 then log("effect redirect failed: "..tostring(err)) end
    end
end
local fx_hooked=false
local function hook_fx()
    if fx_hooked then return end
    fx_hooked=true
    local a=pcall(RegisterHook,"/Script/Niagara.NiagaraFunctionLibrary:SpawnSystemAttached",
        function(_,system,attach,socket,loc,rot,loctype,_destroy,activate) fx_pre("niagara",attach,socket,loc,rot,loctype,activate,nil,system) end)
    local b=pcall(RegisterHook,"/Script/Engine.GameplayStatics:SpawnEmitterAttached",
        function(_,emitter,attach,socket,loc,rot,scale,loctype) fx_pre("particle",attach,socket,loc,rot,loctype,nil,scale,emitter) end)
    -- V265: effects spawned at a place (not attached), only looked at just after a shot of a
    -- no-flash gun (quill rifle); at any other time the callback returns at once
    local d1=pcall(RegisterHook,"/Script/Niagara.NiagaraFunctionLibrary:SpawnSystemAtLocation",
        function(_,_world,system,loc) noflash_at("niagara",system,loc) end)
    local d2=pcall(RegisterHook,"/Script/Engine.GameplayStatics:SpawnEmitterAtLocation",
        function(_,_world,emitter,loc) noflash_at("particle",emitter,loc) end)
    log("no-flash guns (V265) | guns="..table.concat(NOFLASH.tokens,",").." | at_place_niagara_hook="..tostring(d1).." | at_place_particle_hook="..tostring(d2))
    -- V244: the flash on the VR barrel is drawn as a world effect (FirstPerson 0)
    local c=pcall(RegisterHook,"/Script/Niagara.NiagaraComponent:SetVariableFloat",function(self,name,value)
        if not FX.GAME_FLASH or not FX.marker_key or os.clock()>(FX.marker_until or 0) then return end
        pcall(function()
            if name:get():ToString()~="FirstPerson" then return end
            local comp=self:get()
            local parent=comp:GetAttachParent()
            if not ok_obj(parent) or parent:GetAddress()~=FX.marker_key then return end
            local was=value:get()
            value:set(0.0)
            FX.fp_off=FX.fp_off+1
            if FX.fp_logs<6 then
                FX.fp_logs=FX.fp_logs+1
                local sys="?"
                pcall(function() sys=comp:GetAsset():GetFullName() end)
                log(string.format("GAME MUZZLE FLASH on the VR barrel | drawn as a world effect (FirstPerson %s -> 0) | %s | times=%d",tostring(was),sys,FX.fp_off))
            end
        end)
    end)
    log("muzzle flash redirect | niagara_hook="..tostring(a).." | particle_hook="..tostring(b).." | first_person_hook="..tostring(c).." | game_flash="..tostring(FX.GAME_FLASH))
end

-- V137 (groundwork, report only): what the game's own "what am I looking at"
-- check picks, and the throw steps, so pointing and throwing can be driven by
-- the hand next.
local DIAG={interact=0,throw=0,last=nil}
local function name_of(o) local n="none";pcall(function() if o and o:IsValid() then n=o:GetFName():ToString() end end);return n end
local function on_interact_check(context,ignore,hit_actor,hit_comp)
    gt_pump()
    pcall(function()
        local pawn=context:get()
        if not is_local_player(pawn) then return end
        local a,c="none","none"
        pcall(function() a=name_of(hit_actor:get()) end)
        pcall(function() c=name_of(hit_comp:get()) end)
        local k=a.."|"..c
        if k~=DIAG.last and DIAG.interact<40 then
            DIAG.last=k;DIAG.interact=DIAG.interact+1
            log("INTERACT CHECK | hit_actor="..a.." | hit_component="..c)
        end
    end)
end
local function on_throw(what)
    return function(context)
        pcall(function()
            local pawn=context:get()
            if not is_local_player(pawn) then return end
            if what=="throw" or what=="throw throwable" then TH.last=os.clock() end
            if DIAG.throw<40 then
                DIAG.throw=DIAG.throw+1
                local m="?";pcall(function() m=string.format("%.2f",pawn.CurrentThrowWeaponDistanceMultiplier) end)
                log("THROW step | "..what.." | distance_multiplier="..m.." | ready="..tostring(pawn.IsWeaponThrowReady).." | held="..tostring(pawn.IsWeaponThrowHeld))
            end
        end)
    end
end


-- V196 (report only): the game's own melee values during the first swings, to
-- find what the hit arc sweeps around (the hits land 1-1.7 m from the weapon).
local MD={swings=0,SAFE={BoolProperty=true,FloatProperty=true,DoubleProperty=true,IntProperty=true,ByteProperty=true,EnumProperty=true,NameProperty=true}}
local function melee_values(context,why)
    if MD.swings>=4 then return end
    pcall(function()
        local pawn=context:get()
        if not is_local_player(pawn) then return end
        MD.swings=MD.swings+1
        local cam=nil;pcall(function() cam=pawn:GetController().PlayerCameraManager:GetCameraLocation() end)
        local parts={}
        local c=pawn:GetClass();local guard=0
        while ok_obj(c) and guard<6 do
            guard=guard+1
            local cn="?";pcall(function() cn=c:GetFullName() end)
            if cn:find("/Script/",1,true) then break end
            pcall(function()
                c:ForEachProperty(function(prop)
                    local pn,pt="?","?"
                    pcall(function() pn=prop:GetFName():ToString() end)
                    pcall(function() pt=prop:GetClass():GetFName():ToString() end)
                    local l=pn:lower()
                    if not (l:find("melee",1,true) or l:find("swing",1,true)) then return end
                    local val=nil
                    if MD.SAFE[pt] then pcall(function() val=tostring(pawn[pn]) end)
                    elseif pt=="StructProperty" then
                        local sn="?";pcall(function() sn=prop:GetStruct():GetFName():ToString() end)
                        if sn=="Vector" then pcall(function() local v=pawn[pn];val=string.format("(%.0f %.0f %.0f)",v.X,v.Y,v.Z)
                            if cam then val=val..string.format(" cam_cm=%.0f",vlen(v.X-cam.X,v.Y-cam.Y,v.Z-cam.Z)) end end)
                        elseif sn=="Rotator" then pcall(function() local v=pawn[pn];val=string.format("(P%.0f Y%.0f R%.0f)",v.Pitch,v.Yaw,v.Roll) end) end
                    end
                    if val then parts[#parts+1]=pn.."="..val end
                end)
            end)
            c=c:GetSuperStruct()
        end
        log("MELEE VALUES "..MD.swings.." | after="..why.." | "..table.concat(parts," | "))
    end)
end

-- V201: MELEE CONTACT HITS. The game's own hit check sweeps out from your
-- HEAD (and, for swinging weapons, ~30 deg around the aim on its own), so hits
-- landed 0.1-1.7 m away from the blade you see. While the game's swing runs,
-- this follows the VR weapon tip (the "aim" marker the UEVR mod keeps there)
-- from one frame to the next. The first thing the tip passes through gets the
-- game's own melee hit (the melee weapon's Local_OnMeleeHit, with a real
-- trace result at that spot): damage, effects, sounds and durability stay the
-- game's. Then the game's own sweep is ended for that swing, so the same swing
-- cannot also hit something else from your head.
-- Safety: only switched on when Local_OnMeleeHit takes exactly one hit result
-- (checked once from the game's own function list); a failed call switches it
-- off for the session. Off: CONTACT.enabled=false
CONTACT={enabled=true,ready=nil,why="not checked yet",prev=nil,swing_id=0,hit_this_swing=false,
    hits=0,calls_failed=0,ended=0,logs=0,last_tick=0,game_hits_after=0,EXTEND=8}
local function fn_params(path)
    local out={}
    local fn=nil
    pcall(function() fn=StaticFindObject(path) end)
    if not ok_obj(fn) then return nil end
    pcall(function()
        fn:ForEachProperty(function(prop)
            local n,t,st="?","?",nil
            pcall(function() n=prop:GetFName():ToString() end)
            pcall(function() t=prop:GetClass():GetFName():ToString() end)
            if t=="StructProperty" then pcall(function() st=prop:GetStruct():GetFName():ToString() end) end
            local flags=0
            pcall(function() flags=prop:GetPropertyFlags() end)
            out[#out+1]={name=n,type=t,struct=st,flags=flags}
        end)
    end)
    return out
end
local function params_text(list)
    if not list then return "not found" end
    local t={}
    for _,p in ipairs(list) do t[#t+1]=p.name..":"..(p.struct or p.type) end
    return #t>0 and table.concat(t,", ") or "no parameters"
end
-- once: what the game's melee functions take (for the log, and the safety check)
local function contact_check()
    if CONTACT.ready~=nil then return CONTACT.ready end
    local names={
        {PLAYER,"Request_MeleeAttackDamage"},{PLAYER,"Tick_ProcessMeleeSwingArc"},{PLAYER,"DetermineMeleeSwingTarget"},
        {PLAYER,"Local_DoMeleeAttack_Event"},{MELEE,"Local_OnMeleeHit"},{MELEE,"Local_OnMeleeTraceCosmetic"},{MELEE,"GetOverrideSwingTrace"}}
    local hit_params=nil
    for _,n in ipairs(names) do
        local list=fn_params(n[1]..":"..n[2])
        if n[2]=="Local_OnMeleeHit" then hit_params=list end
        log("MELEE FUNCTION | "..n[2].." | "..params_text(list))
    end
    if hit_params and #hit_params==1 and hit_params[1].struct=="HitResult" then
        CONTACT.ready=true;CONTACT.why="ok"
    else
        CONTACT.ready=false;CONTACT.why="Local_OnMeleeHit takes "..params_text(hit_params)
    end
    log("MELEE CONTACT HITS | "..(CONTACT.ready and "ON: the blade you see hits what it touches" or ("off: "..CONTACT.why)))
    return CONTACT.ready
end
-- V336: the trace runs on the channel the game's own melee swing uses ("Bullet", number 3 in
-- its blueprint: CurrentMeleeingData.TraceChannel; read with FModel). Until V335 it ran on
-- "Visibility" (0), which creatures do not block - the weapon went through every NPC without
-- ever meeting one (a whole play session: 82 hits, all walls and furniture, no creature).
-- And what was hit: in this engine version a fresh hit names the COMPONENT that was met, not
-- the actor (the game works the actor out later). The actor is the component's owner.
CONTACT.CHANNEL=3
-- V337: set further down (it needs the "use" code): weapon_press(pawn,actor) -> true when the
-- thing a weapon touched is a button the game would use right now, and it was pressed
local weapon_press=nil
local function hit_actor_of(hit)
    local o=nil
    pcall(function() o=hit.HitObjectHandle.ReferenceObject:Get() end)
    if not ok_obj(o) then pcall(function() o=hit.Component:Get() end) end
    if not ok_obj(o) then return nil end
    S.comp_class=S.comp_class or StaticFindObject("/Script/Engine.ActorComponent")
    local is_comp=false
    pcall(function() is_comp=o:IsA(S.comp_class)==true end)
    if is_comp then
        local owner=nil
        pcall(function() owner=o:GetOwner() end)
        if ok_obj(owner) then return owner end
    end
    return o
end
local function contact_trace(pawn,a,b,ignore)
    local k=kismet()
    if not k then return nil end
    local hit={}
    local col={R=0,G=0,B=0,A=0}
    local ok,was=pcall(function() return k:LineTraceSingle(pawn,a,b,CONTACT.CHANNEL,false,ignore,0,hit,true,col,col,0.0) end)
    if not ok or not was then return nil end
    return hit,hit_actor_of(hit)
end
-- is it a creature or a player? (no clink for a slow touch on those: the "hit" sound and
-- blood of a strike that did nothing)
local function is_pawn(actor)
    if not ok_obj(actor) then return false end
    S.pawn_class=S.pawn_class or StaticFindObject("/Script/Engine.Pawn")
    local r=false
    pcall(function() r=actor:IsA(S.pawn_class)==true end)
    return r
end
-- V336: THE REAL HIT IS SENT BY THE VR MOD. ("real melee swings still do zero damage. I swung
-- at NPC, breakable furniture, zero registered hits.") Every hit was sent from here with the
-- game's own Request_MeleeAttackDamage - and none of them ever did damage, because a hit
-- result cannot be handed to the game from this script whole: UE4SS (3.0.1, its own source:
-- "push_weakobjectproperty ... Operation::Set is not supported") never writes the part that
-- says WHAT was hit. The game got "a hit on nothing", played the sound for the others and
-- damaged no one. The VR mod's scripts can hand a hit result over exactly as the engine made
-- it. So this script still decides WHEN the weapon struck (as before) and then gives the VR
-- mod the short line the strike was found on: the "strike" marker's relative location = the
-- line's start, its relative rotation = (end - start) in cm; the feedback marker's relative
-- rotation = Pitch: a counter, Yaw: 1 unarmed + 2 windup + 4 offhand + 8 a stab (V340), Roll: 336.
-- The VR mod (V336 or later) traces that line again in the same frame and sends the hit.
-- With an older VR mod there is no "strike" marker and the old call is made (sound only).
local STRIKE={n=0,sent=0,old_way=0}
local function strike_send(pawn,a,b,unarmed,windup,offhand,thrust)
    local sm=find_marker(pawn,"strike")
    local fm=sm and find_marker(pawn,"feedback") or nil
    if not sm or not fm or not a or not b then return false end
    local ok=pcall(function()
        sm.RelativeLocation={X=a.X,Y=a.Y,Z=a.Z}
        sm.RelativeRotation={Pitch=b.X-a.X,Yaw=b.Y-a.Y,Roll=b.Z-a.Z}
        STRIKE.n=(STRIKE.n%100000)+1
        fm.RelativeRotation={Pitch=STRIKE.n,Yaw=(unarmed and 1 or 0)+(windup and 2 or 0)+(offhand and 4 or 0)+(thrust and 8 or 0),Roll=336}
    end)
    if ok then
        STRIKE.sent=STRIKE.sent+1
        if STRIKE.sent==1 then log("MELEE REAL HITS | the VR mod sends each hit to the game (it can hand over what was hit; this script cannot)") end
    end
    return ok
end
-- V334 ("when the visual weapon touches the wall my controller vibrates ... but no hits. I want
-- the weapons to maybe like clink"): the hits WERE sent (the log counted them), but nothing was
-- heard or seen. The game plays a hit's sound, sparks and mark for the one who swings inside
-- its own swing code ("Do Melee Impact FX"), and its message to everyone else skips that
-- player. A direct hit never runs the swing code, so YOU got nothing while others did.
-- Now the same function is called for you, with what the game itself passes it (read from
-- its blueprint): where, the surface's direction, what was hit, its material.
-- Three failures in a row switch it off for the session.
local FX={played=0,failed=0,clinks=0,last={},last_n=0}
-- V337 ("hitting enemies sounds like hitting a wall, figure out what you're hitting and apply
-- that sound"): the game picks the sound in EffectsFunctionLibrary.GetSurfaceHitSound(surface,
-- damage type) (read with FModel): the damage type's own table gives the sound for the
-- surface that was hit - and with NO damage type it returns impact_concrete_cue, always. The
-- mod passed none, so a rat, a soldier and a wall all sounded like concrete. A creature's own
-- reaction (DoDamageTypeReactionFX) got no damage type either. The game's swing passes the
-- held weapon's type (GetHitscanDamageType); so does this now. Asked once per held item.
local DT={key=nil,class=nil,at=-10,logs=0}
local function damage_type_of(pawn)
    local item=nil;pcall(function() item=pawn.ItemInHand_BP end)
    local key=ok_obj(item) and item:GetAddress() or 0
    local now=os.clock()
    if DT.key==key and now-DT.at<10 then return DT.class end
    local cls=nil
    pcall(function() local out={};pawn:GetHitscanDamageType(out);cls=out.DamageType end)
    if not ok_obj(cls) then cls=nil end
    DT.key,DT.class,DT.at=key,cls,now
    if DT.logs<12 then
        DT.logs=DT.logs+1
        local n="none (the sound stays the plain one)";pcall(function() if cls then n=cls:GetFName():ToString() end end)
        log("IMPACT FX | the held weapon's damage type: "..n)
    end
    return cls
end
-- V339 (the game froze "when swinging the sword at a wall", one frame after V337 first passed
-- a damage type): with a damage type the game's effect also makes the weapon's MARK on the
-- surface ("Create Impact Decal"), and for that it LOADS the mark's material on the spot
-- (LoadAsset_Blocking). Sharp weapons have such marks, blunt ones have none - the sledgehammer
-- ran fine, the first sword hit on a wall stopped the game. This is the V310 rule again: a hook
-- of ours must never call a game function that can load something (UE4SS holds a lock during a
-- hook that the loading thread needs). So the effect is only COLLECTED here, inside the hook,
-- and played by fx_fire, which UE4SS runs at its engine tick outside that lock - the same way
-- the "use" of V310 is done. At most 4 wait at a time.
local FXQ={list={},queued=false,played_late=0,dropped=0}
local function fx_play(e)
    local pawn=e.pawn
    if not ok_obj(pawn) then return end
    local dtype=nil
    if FX.no_type~=true then pcall(function() dtype=damage_type_of(pawn) end) end
    local actor,comp,pm=e.actor,e.comp,e.pm
    if not ok_obj(actor) then actor=nil end
    if not ok_obj(comp) then comp=nil end
    if not ok_obj(pm) then pm=nil end
    local ok,err=pcall(function()
        local okd=dtype~=nil and pcall(function() pawn["Do Melee Impact FX"](pawn,e.at,e.rot,actor,comp,e.te,pm,true,e.unarmed,dtype,false,e.bone) end)
        if not okd then
            -- without the damage type (as until V336): the plain sound
            if dtype~=nil then FX.type_failed=(FX.type_failed or 0)+1;if FX.type_failed>=3 then FX.no_type=true;log("IMPACT FX | the damage type could not be passed; the plain sound is used") end end
            pawn["Do Melee Impact FX"](pawn,e.at,e.rot,actor,comp,e.te,pm,true,e.unarmed,nil,false,e.bone)
        end
    end)
    if ok then
        FX.played=FX.played+1;FX.failed=0
        if FX.played==1 then log("IMPACT FX | the game's own hit sound and sparks are played for you at each contact hit (after the hook, never inside it)") end
        return
    end
    FX.failed=FX.failed+1
    if FX.failed<=3 then log("IMPACT FX | could not be played: "..tostring(err)) end
    if FX.failed>=3 then FX.off=true;log("IMPACT FX | switched off for this session") end
end
local function fx_fire()
    FXQ.queued=false
    local list=FXQ.list;FXQ.list={}
    for i=1,#list do pcall(fx_play,list[i]) end
end
local function local_impact_fx(pawn,h,actor,unarmed)
    if FX.off then return false end
    local e=nil
    local ok=pcall(function()
        local ip=h.ImpactPoint
        -- the surface's direction and the trace's end: read if they are there (a missing one
        -- must not cost the sound)
        local nx,ny,nz=0,0,0
        pcall(function() local n=h.Normal;nx,ny,nz=tonumber(n.X) or 0,tonumber(n.Y) or 0,tonumber(n.Z) or 0 end)
        if nx==0 and ny==0 and nz==0 then pcall(function() local n=h.ImpactNormal;nx,ny,nz=tonumber(n.X) or 0,tonumber(n.Y) or 0,tonumber(n.Z) or 0 end) end
        if nx==0 and ny==0 and nz==0 then nz=1 end
        local te={X=ip.X,Y=ip.Y,Z=ip.Z}
        pcall(function() local t=h.TraceEnd;if tonumber(t.X) then te={X=t.X,Y=t.Y,Z=t.Z} end end)
        local bone=nil
        pcall(function() bone=h.BoneName end)
        if bone==nil then pcall(function() bone=FName("None") end) end
        local comp,pm=nil,nil
        pcall(function() comp=h.Component:Get() end)
        pcall(function() pm=h.PhysMaterial:Get() end)
        e={pawn=pawn,at={X=ip.X,Y=ip.Y,Z=ip.Z},te=te,bone=bone,unarmed=unarmed==true,actor=actor,comp=comp,pm=pm,
            rot={Pitch=math.deg(math.asin(math.max(-1,math.min(1,nz)))),Yaw=math.deg(math.atan(ny,nx)),Roll=0}}
    end)
    if not ok or not e then return false end
    if #FXQ.list>=4 then FXQ.dropped=FXQ.dropped+1;return false end
    FXQ.list[#FXQ.list+1]=e
    if not FXQ.queued then
        local method=type(EGameThreadMethod)=="table" and EGameThreadMethod.EngineTick or nil
        local sent=false
        if method~=nil then sent=pcall(ExecuteInGameThread,fx_fire,method) end
        if not sent then sent=pcall(ExecuteInGameThread,fx_fire) end
        if not sent then
            -- it cannot be handed on: better silent than played inside the hook
            FXQ.list={}
            FX.failed=FX.failed+1
            if FX.failed>=3 then FX.off=true;log("IMPACT FX | switched off for this session (the effect could not be handed to the game thread)") end
            return false
        end
        FXQ.queued=true
    end
    return true
end
-- a new swing starts
local function contact_reset(context)
    pcall(function()
        local pawn=context:get()
        if not is_local_player(pawn) then return end
        CONTACT.swing_id=CONTACT.swing_id+1;CONTACT.prev=nil;CONTACT.hit_this_swing=false
    end)
end
-- has the game already hit this actor in this swing? (its own list)
local function already_hit(pawn,actor)
    if not ok_obj(actor) then return false end
    local found=false
    pcall(function()
        local key=actor:GetAddress()
        local arr=pawn.ActorsHitThisMeleeSwing
        local function check(e)
            local o=e
            pcall(function() o=e:get() end)
            if ok_obj(o) and o:GetAddress()==key then found=true end
        end
        local walked=false
        if arr and arr.ForEach then walked=pcall(function() arr:ForEach(function(_,e) check(e) end) end) end
        if not walked then for _,e in ipairs(arr or {}) do check(e) end end
    end)
    return found
end
-- V312: "swinging a wrench triggers a hit, but not exactly where the weapon model hit".
-- The game's own swing is a fan of sphere traces from the CAMERA (up to 30 degrees to each
-- side, as long as the weapon's range): it hits whatever that fan meets, not what the blade
-- you see touches. While the VR mod gives the blade, the game's fan is made to reach nothing
-- for this swing (range 0, read from the game's blueprint: MeleeRange / SwingTraceRadius of
-- CurrentMeleeingData, which the game fills in again for every swing), so the only hits are
-- the blade's own (contact_tick below), sent as the game's real hit as before.
-- Without the blade (fists, the VR mod not aiming) the game's swing is left as it is.
CONTACT.only_blade=true
CONTACT.RANGE="MeleeRange_4_2D1CF18C4342ACC3B3954AB87FCBA236"
CONTACT.RADIUS="SwingTraceRadius_20_224ABF0C43CAB8C7B9B761A1BA5201E2"
local function blade_only(context)
    if not CONTACT.only_blade or not CONTACT.enabled or CONTACT.ready~=true or CONTACT.mute_failed then return end
    local ok,err=pcall(function()
        local pawn=context:get()
        if not is_local_player(pawn) then return end
        local bm=find_marker(pawn,"blade")
        if not bm or bm.bHiddenInGame then return end
        if math.abs(tonumber(bm:K2_GetComponentRotation().Roll) or 0)<5 then return end -- no blade length given
        local data=pawn.CurrentMeleeingData
        local range=tonumber(data[CONTACT.RANGE])
        if not range then error("the swing's range could not be read") end
        if range<=0 then return end -- already done for this swing
        data[CONTACT.RANGE]=0.0
        data[CONTACT.RADIUS]=0.01
        local back=tonumber(pawn.CurrentMeleeingData[CONTACT.RANGE])
        if back==nil or back>0 then error("the swing's range did not take the new value (still "..tostring(back)..")") end
        CONTACT.muted=(CONTACT.muted or 0)+1
        if CONTACT.muted<=3 or CONTACT.muted%50==0 then
            log(string.format("MELEE CONTACT HITS | only the blade you see hits in this swing (the game's own reach was %.0f cm from the camera) | swings=%d",range,CONTACT.muted))
        end
    end)
    if not ok then
        CONTACT.mute_failed=true
        log("MELEE CONTACT HITS | the game's own swing could not be limited to the blade; it stays as it was | "..tostring(err))
    end
end
-- V323: DIRECT HITS ("I want the real sword body to interact physically with the world.
-- Touching a wall actually touches the wall, stabbing stabs EXACTLY where it touched").
-- Until now a fast touch made the VR mod press the attack button; the game started its
-- swing and the first thing the blade's line met after that was hit - late, and at the
-- place the line met, not the place that touched. Now the weapon itself decides:
--  * five points along the blade (tip, 80, 60, 40, 20 %) are followed from one frame to
--    the next with the same trace the VR reticle uses (the game's "visibility" line
--    trace - it lands on what you see);
--  * the moment one of them goes INTO something - it was outside, now it is in - at
--    MIN cm/s or faster, the game's real hit is sent for exactly that point;
--  * slower than that it is a touch: nothing is hit;
--  * a blade that is already in something hits nothing there: resting on it, pushing
--    deeper, scraping along and pulling out do nothing. Pull clear and strike again;
--  * the speed is the weapon's own, measured against your body: walking or turning with
--    the stick while the blade is near a wall is not a strike;
--  * the same thing is not hit again within SAME s, nothing at all within ANY s.
-- No attack button and no game swing. A swing the game does make (the trigger, a charged
-- attack) works as before: the first thing the blade meets in it is hit, once.
-- Cost: nothing is traced while the weapon moves slower than half of MIN.
-- Asked for by the VR mod: it gives the blade's length as a NEGATIVE roll (V323 and later).
local DIRECT={MIN=120,SAME=0.40,ANY=0.12,FR={1.0,0.8,0.6,0.4,0.2},NAMES={"tip","blade at 80%","blade at 60%","blade at 40%","blade at 20%"},
    FR2={0.9,0.7,0.5,0.3,0.1},NAMES2={"blade at 90%","blade at 70%","blade at 50%","blade at 30%","blade at 10%"}, -- V337: in fast swings
    last={},last_n=0,last_any=-10,hits=0,slow=0,held_back=0,failed=0,line_t=-10,traced=0,
    HEAD={"head1","head2"},HEAD_NAMES={"head (wide side)","head (other side)"},head_hits=0}
-- V328: a wide weapon head (sledgehammer, axe, pickaxe, mace ...). The VR mod gives the head's
-- edges as one or two lines (markers "head1"/"head2", written like the blade). Returns the
-- places on them to follow this frame: both ends of each line, and one or two places in
-- between on a long one - {{w = place in the world, name = which}, ...}, or nil.
local function direct_heads(pawn)
    local out=nil
    for i=1,2 do
        local m=find_marker(pawn,DIRECT.HEAD[i])
        if m and not m.bHiddenInGame then
            local r=m:K2_GetComponentRotation()
            local len=tonumber(r.Roll) or 0
            if len>=2 and len<=179 then
                local l=m:K2_GetComponentLocation()
                local f=forward(r)
                local n=(len<=16 and 1) or (len<=30 and 2) or 3
                out=out or {}
                for j=0,n do
                    local k=len*j/n
                    out[#out+1]={w={X=l.X+f.X*k,Y=l.Y+f.Y*k,Z=l.Z+f.Z*k},name=DIRECT.HEAD_NAMES[i]}
                end
            end
        end
    end
    return out
end
local function direct_actor_key(actor)
    local k="world"
    pcall(function() if ok_obj(actor) then k=tostring(actor:GetAddress()) end end)
    return k
end
-- did the line start outside and go in? (a line that starts inside something is not a strike)
-- V325 ("melee wasn't working at all"): V323 also believed the hit's bStartPenetrating flag.
-- Read from here that flag is not usable - the first play session logged
-- "start_inside=true | distance_cm=6.2" for a point that had travelled 6 cm before it met
-- the wall. So EVERY point of the blade was taken as "already inside", no strike by a point
-- ever counted, and those false "inside" marks also cancelled most of the blade's-edge hits.
-- Only the distance decides now: a line that starts inside something meets it at 0 cm.
local function direct_entered(hit)
    local dist,time=nil,nil
    pcall(function() dist=tonumber(hit.Distance) end)
    pcall(function() time=tonumber(hit.Time) end)
    if not DIRECT.fields then
        DIRECT.fields=true
        log("MELEE DIRECT HITS | first trace result | distance_cm="..tostring(dist).." | time="..tostring(time))
    end
    if dist~=nil then return dist>0.01 end
    if time~=nil then return time>0.0001 end
    return true
end
local function direct_tick(pawn,bm,r,now)
    local len=math.min(179,-(tonumber(r.Roll) or 0))
    local l=bm:K2_GetComponentLocation()
    local base={X=l.X,Y=l.Y,Z=l.Z};local f=forward(r)
    local tip={X=base.X+f.X*len,Y=base.Y+f.Y*len,Z=base.Z+f.Z*len}
    -- the same two points as your body sees them (its place and the way it faces taken out)
    local px,py,pz,yaw=0,0,0,0
    pcall(function() local q=pawn:K2_GetActorLocation();px,py,pz=q.X,q.Y,q.Z end)
    pcall(function() yaw=math.rad(tonumber(pawn:K2_GetActorRotation().Yaw) or 0) end)
    local cy,sy=math.cos(yaw),math.sin(yaw)
    local function body(p) local x,y=p.X-px,p.Y-py;return {X=x*cy+y*sy,Y=y*cy-x*sy,Z=p.Z-pz} end
    local prev=DIRECT.prev
    local cur={t=now,base=base,tip=tip,lbase=body(base),ltip=body(tip)}
    DIRECT.prev=cur
    if not DIRECT.told then
        DIRECT.told=true
        log(string.format("MELEE DIRECT HITS | on | the weapon you see hits what it goes into at %d cm/s or faster; no attack button, no game swing",DIRECT.MIN))
    end
    if not prev then return end
    local dt=now-prev.t
    if dt<0.001 or dt>0.12 then return end -- a long frame is a jump, not a strike
    local function at(b,t,k) return {X=b.X+(t.X-b.X)*k,Y=b.Y+(t.Y-b.Y)*k,Z=b.Z+(t.Z-b.Z)*k} end
    -- how fast a point of the blade moves, against the body
    local function speed_at(k)
        local a,b=at(prev.lbase,prev.ltip,k),at(cur.lbase,cur.ltip,k)
        return vlen(b.X-a.X,b.Y-a.Y,b.Z-a.Z)/dt
    end
    local swinging=false
    pcall(function() swinging=pawn.PerformingMeleeSwing==true end)
    if swinging and DIRECT.swing_done==CONTACT.swing_id then return end
    local fastest=math.max(speed_at(1.0),speed_at(0.2))
    if fastest>4500 then return end -- not a hand: the player was moved
    if not swinging and fastest<DIRECT.MIN*0.5 then return end -- too slow to be a strike: nothing to look for
    local item=nil;pcall(function() item=pawn.ItemInHand_BP end)
    if not ok_obj(item) then return end
    local ignore={pawn,item}
    DIRECT.traced=DIRECT.traced+1
    -- what the blade's own line was in at the end of the frame before (if that was looked at)
    local was_in=(now-DIRECT.line_t<=0.08) and DIRECT.line_key or nil
    local inside,cands,taken={},{},{}
    -- V328: the head's own edges first (they stand out furthest). They are only read while the
    -- weapon moves, and count from the second such frame on (a place needs a "before").
    do
        local heads=nil
        pcall(function() heads=direct_heads(pawn) end)
        if heads then for _,p in ipairs(heads) do p.l=body(p.w) end end
        cur.head=heads
        local was=prev.head
        if heads and was and #was==#heads then
            for i,p in ipairs(heads) do
                local a,b=was[i].w,p.w
                if vlen(b.X-a.X,b.Y-a.Y,b.Z-a.Z)>=0.1 then
                    local h,who=contact_trace(pawn,a,b,ignore)
                    if h then
                        local key=direct_actor_key(who)
                        if not direct_entered(h) then inside[key]=true
                        elseif not taken[key] then
                            local la,lb=was[i].l,p.l
                            taken[key]=true;cands[#cands+1]={h,who,p.name,0,key,vlen(lb.X-la.X,lb.Y-la.Y,lb.Z-la.Z)/dt,a=a,b=b}
                        end
                    end
                end
            end
        end
    end
    for i,k in ipairs(DIRECT.FR) do
        local a,b=at(prev.base,prev.tip,k),at(base,tip,k)
        if vlen(b.X-a.X,b.Y-a.Y,b.Z-a.Z)>=0.1 then
            local h,who=contact_trace(pawn,a,b,ignore)
            if h then
                local key=direct_actor_key(who)
                if not direct_entered(h) then inside[key]=true
                elseif not taken[key] then taken[key]=true;cands[#cands+1]={h,who,DIRECT.NAMES[i],k,key,a=a,b=b} end
            end
        end
    end
    -- V337 (hit boxes read with FModel: a skink's legs, a symphonist's arms and a skeleton's
    -- bones are 3-5 cm thin; the five points are 14 cm apart on a 70 cm blade): in a fast
    -- swing something that thin can pass between two points AND be behind the blade again by
    -- the end of the frame. While the tip moves 8 cm or more in a frame, the five places in
    -- between are followed too (7 cm apart then).
    if vlen(tip.X-prev.tip.X,tip.Y-prev.tip.Y,tip.Z-prev.tip.Z)>=8 then
        for i,k in ipairs(DIRECT.FR2) do
            local a,b=at(prev.base,prev.tip,k),at(base,tip,k)
            if vlen(b.X-a.X,b.Y-a.Y,b.Z-a.Z)>=0.1 then
                local h,who=contact_trace(pawn,a,b,ignore)
                if h then
                    local key=direct_actor_key(who)
                    if not direct_entered(h) then inside[key]=true
                    elseif not taken[key] then taken[key]=true;cands[#cands+1]={h,who,DIRECT.NAMES2[i],k,key,a=a,b=b} end
                end
            end
        end
    end
    -- something thin can pass between two of the points: the blade's own line
    do
        local la=at(base,tip,0.12)
        local h,who=contact_trace(pawn,la,tip,ignore)
        local key=h and direct_actor_key(who) or nil
        if h and not taken[key] and (swinging or now-DIRECT.line_t<=0.08) then
            local k=0.5
            pcall(function() local q=h.ImpactPoint;k=math.max(0,math.min(1,vlen(q.X-base.X,q.Y-base.Y,q.Z-base.Z)/len)) end)
            taken[key]=true;cands[#cands+1]={h,who,"blade's edge",k,key,a=la,b=tip}
        end
        DIRECT.line_key=key;DIRECT.line_t=now
    end
    local hit,actor,how,speed,key=nil,nil,nil,0,nil
    local sa,sb=nil,nil
    local slow=false
    local tap=nil
    for _,c in ipairs(cands) do
        if swinging or (not inside[c[5]] and c[5]~=was_in) then
            local sp=c[6] or speed_at(c[4])
            if swinging or sp>=DIRECT.MIN then hit,actor,how,speed,key=c[1],c[2],c[3],sp,c[5];sa,sb=c.a,c.b;if c[6] then DIRECT.head_hits=DIRECT.head_hits+1 end;break end
            slow=true
            tap=tap or c
        end
    end
    if not hit then
        if slow then
            DIRECT.slow=DIRECT.slow+1
            -- V334: too slow to be a hit, but the weapon did come onto something: a clink
            -- (the hit's sound and sparks, no damage), once per thing per 0.35 s
            if tap and weapon_press and weapon_press(pawn,tap[2],"weapon") then return end -- V337
            if tap and now-(FX.last[tap[5]] or -10)>=0.35 and not is_pawn(tap[2]) then
                if FX.last[tap[5]]==nil then
                    FX.last_n=FX.last_n+1
                    if FX.last_n>200 then FX.last={};FX.last_n=1 end
                end
                FX.last[tap[5]]=now
                if local_impact_fx(pawn,tap[1],tap[2],false) then FX.clinks=FX.clinks+1 end
            end
        end
        return
    end
    if not swinging and (now-(DIRECT.last[key] or -10)<DIRECT.SAME or now-DIRECT.last_any<DIRECT.ANY) then
        DIRECT.held_back=DIRECT.held_back+1
        return
    end
    -- the game's real hit, as its own swing sends it (read from its blueprint):
    -- Request_MeleeAttackDamage(hit, unarmed, damage multiplier, windup, offhand)
    local unarmed,windup,offhand=false,false,false
    if swinging then
        local data=nil;pcall(function() data=pawn.CurrentMeleeingData end)
        local function flag(name) local v=false;pcall(function() v=data[name]==true end);return v end
        unarmed=flag("Unarmed_1_0206BD564878DA245F975390247E4651")
        windup=flag("IsWindupEnd_7_FCE4F72E4D48FAF1539395909A7E8232")
        offhand=flag("Offhand_45_9C692F9A421F995815BAC5B2ED79F677")
    end
    -- V337: a button the game would use right now is pressed, not struck
    if weapon_press and weapon_press(pawn,actor,"weapon") then
        if swinging then DIRECT.swing_done=CONTACT.swing_id;pcall(function() pawn:EndMeleeSwingArc() end) end
        return
    end
    -- V336: the VR mod sends the hit (see strike_send); the old call only with an older VR mod
    local mult=1.0
    -- V340: a STAB or a CUT? Point first - the tip is what went in, and it was moving along the
    -- weapon's own length (within 45 degrees) - is a stab; everything else is a cut. The VR mod
    -- is told (it makes the two feel different in the hand). The game's damage is the weapon's
    -- own either way: it knows one kind of damage per weapon.
    local thrust=false
    if not unarmed and how=="tip" and sa and sb then
        pcall(function()
            local mx,my,mz=sb.X-sa.X,sb.Y-sa.Y,sb.Z-sa.Z
            local ml=vlen(mx,my,mz)
            if ml>0.01 and len>1 then
                thrust=((tip.X-base.X)*mx+(tip.Y-base.Y)*my+(tip.Z-base.Z)*mz)/(len*ml)>=0.70
            end
        end)
    end
    if thrust then DIRECT.stabs=(DIRECT.stabs or 0)+1 end
    local by_vr=strike_send(pawn,sa,sb,unarmed,windup,offhand,thrust)
    local real,rerr=by_vr,nil
    if by_vr then CONTACT.vr_until=now+0.1
    else
        mult=nil
        if windup then pcall(function() mult=tonumber(pawn.CurrentMeleeDamageMultiplier) end)
        else pcall(function() mult=tonumber(item:GetDamageMultiplier(hit)) end) end
        if not mult or mult~=mult or mult<=0 then mult=1.0 end
        pcall(function() if pawn.BattleChargeActive==true then mult=mult*1.25 end end)
        STRIKE.old_way=STRIKE.old_way+1
        if STRIKE.old_way==1 then log("MELEE REAL HITS | NOT possible: the VR mod is older than V336 (no strike marker). Hits make their sound but do no damage - update the VR mod.") end
        CONTACT.in_call=true
        real,rerr=pcall(function() pawn:Request_MeleeAttackDamage(hit,unarmed,mult,windup,offhand) end)
        if real then pcall(function() item:Local_OnMeleeHit(hit) end) end
        CONTACT.in_call=false
    end
    if real then
        FX.last[key]=now
        local_impact_fx(pawn,hit,actor,unarmed)
    end
    if not real then
        DIRECT.failed=DIRECT.failed+1
        if DIRECT.failed<=3 then log("MELEE DIRECT HITS | the game's hit call failed: "..tostring(rerr)) end
        return
    end
    DIRECT.last_any=now
    if DIRECT.last[key]==nil then
        DIRECT.last_n=DIRECT.last_n+1
        if DIRECT.last_n>200 then DIRECT.last={};DIRECT.last_n=1 end
    end
    DIRECT.last[key]=now
    DIRECT.hits=DIRECT.hits+1
    CONTACT.hits=CONTACT.hits+1
    local ended=nil
    if swinging then
        DIRECT.swing_done=CONTACT.swing_id
        ended=pcall(function() pawn:EndMeleeSwingArc() end)
    end
    pcall(function() pawn:Server_ResetMeleeDurability() end)
    if DIRECT.hits<=80 or DIRECT.hits%25==0 then
        local name="?";pcall(function() name=actor:GetFName():ToString() end)
        local q={X=0,Y=0,Z=0};pcall(function() local p=hit.ImpactPoint;q={X=p.X,Y=p.Y,Z=p.Z} end)
        log(string.format("MELEE DIRECT HIT | %s | "..(thrust and "a stab" or "a cut").." by the %s | %.0f cm/s | at %.0f,%.0f,%.0f (%.0f cm from the tip) | real hit sent by=%s | in the game's own swing=%s%s | touches too slow to hit=%d | held back (too soon)=%d | frames looked at=%d | by the head=%d | clinks=%d | total=%d",
            name,tostring(how),speed,q.X,q.Y,q.Z,vlen(q.X-tip.X,q.Y-tip.Y,q.Z-tip.Z),by_vr and "the VR mod" or string.format("this script (x%.2f, sound only)",mult),tostring(swinging),
            swinging and (" (ended="..tostring(ended)..")") or "",DIRECT.slow,DIRECT.held_back,DIRECT.traced,DIRECT.head_hits,FX.clinks,DIRECT.hits))
    end
end
-- V330: PUNCHES. With nothing in your hands the VR mod gives each fist as a short line (wrist to
-- knuckles; markers "fistr"/"fistl", written like the blade). A fist that goes INTO something
-- at 200 cm/s or faster, moving the way the forearm points (a punch, not a wave or a reach),
-- sends the game's own unarmed hit for that exact point. Same rules as the weapons: it must
-- come from outside, the speed is measured against your body, and the same thing is not hit
-- again within 0.45 s. During the game's own (trigger) punch nothing is added.
local FIST={MIN=200,ALONG=0.5,SAME=0.45,ANY=0.25,KEYS={"fistr","fistl"},NAMES={"right fist","left fist"},st={{},{}},
    last={},last_n=0,hits=0,slow=0,sideways=0,held_back=0,failed=0}
local function fist_tick(pawn,now)
    local swinging=false
    pcall(function() swinging=pawn.PerformingMeleeSwing==true end)
    local px,py,pz,yaw,have_body=0,0,0,0,false
    for i=1,2 do
        local s=FIST.st[i]
        local m=find_marker(pawn,FIST.KEYS[i])
        local cur=nil
        if m and not m.bHiddenInGame then
            local r=m:K2_GetComponentRotation()
            local len=tonumber(r.Roll) or 0
            if len>=3 and len<=40 then
                if not have_body then
                    have_body=true
                    pcall(function() local q=pawn:K2_GetActorLocation();px,py,pz=q.X,q.Y,q.Z end)
                    pcall(function() yaw=math.rad(tonumber(pawn:K2_GetActorRotation().Yaw) or 0) end)
                end
                local l=m:K2_GetComponentLocation()
                local f=forward(r)
                local tip={X=l.X+f.X*len,Y=l.Y+f.Y*len,Z=l.Z+f.Z*len}
                local cy,sy=math.cos(yaw),math.sin(yaw)
                local x,y=tip.X-px,tip.Y-py
                cur={t=now,tip=tip,lx=x*cy+y*sy,ly=y*cy-x*sy,lz=tip.Z-pz,fx=f.X*cy+f.Y*sy,fy=f.Y*cy-f.X*sy,fz=f.Z}
            end
        end
        local prev=s.prev
        -- the VR mod gives a fist on every other frame while nothing is near it: a frame with
        -- the fist exactly where it was (against the body) is waited out, so the next step is
        -- measured over the time it really took
        local same=cur and prev and now-prev.t<0.12 and math.abs(cur.lx-prev.lx)+math.abs(cur.ly-prev.ly)+math.abs(cur.lz-prev.lz)<0.01
        if not same then s.prev=cur end
        if cur and prev and not swinging and not same then
            local dt=now-prev.t
            if dt>=0.001 and dt<=0.12 then
                local dx,dy,dz=cur.lx-prev.lx,cur.ly-prev.ly,cur.lz-prev.lz
                local moved=vlen(dx,dy,dz)
                local speed=moved/dt
                if speed>=FIST.MIN*0.5 and speed<=4500 and now-(s.last_hit or -10)>=FIST.ANY then
                    local item=nil;pcall(function() item=pawn.ItemInHand_BP end)
                    local ignore=ok_obj(item) and {pawn,item} or {pawn}
                    local h,who=contact_trace(pawn,prev.tip,cur.tip,ignore)
                    if h and direct_entered(h) then
                        local along=(dx*cur.fx+dy*cur.fy+dz*cur.fz)/math.max(moved,1e-6)
                        local key=direct_actor_key(who)
                        if speed<FIST.MIN then FIST.slow=FIST.slow+1
                        elseif along<FIST.ALONG then FIST.sideways=FIST.sideways+1
                        elseif now-(FIST.last[key] or -10)<FIST.SAME then FIST.held_back=FIST.held_back+1
                        else
                            local mult=1.0
                            pcall(function() if pawn.BattleChargeActive==true then mult=1.25 end end)
                            -- V336: the VR mod sends the hit (see strike_send)
                            local real,rerr=strike_send(pawn,prev.tip,cur.tip,true,false,false),nil
                            if not real then
                                CONTACT.in_call=true
                                real,rerr=pcall(function() pawn:Request_MeleeAttackDamage(h,true,mult,false,false) end)
                                CONTACT.in_call=false
                            end
                            if not real then
                                FIST.failed=FIST.failed+1
                                if FIST.failed<=3 then log("PUNCH | the game's hit call failed: "..tostring(rerr)) end
                            else
                                -- what other players see and hear of a punch (the game's own call for it)
                                pcall(function() pawn:Request_MeleeAttackFX(1,0,0.0,false) end)
                                local_impact_fx(pawn,h,who,true) -- V334: and what YOU hear and see
                                -- the hand buzz: the same counter the weapon hits raise
                                pcall(function()
                                    local fm=find_marker(pawn,"feedback")
                                    if fm then local q=fm.RelativeLocation;fm.RelativeLocation={X=(q.X or 0)+1,Y=q.Y or 0,Z=q.Z or 0} end
                                end)
                                s.last_hit=now
                                if FIST.last[key]==nil then
                                    FIST.last_n=FIST.last_n+1
                                    if FIST.last_n>200 then FIST.last={};FIST.last_n=1 end
                                end
                                FIST.last[key]=now
                                FIST.hits=FIST.hits+1
                                CONTACT.hits=CONTACT.hits+1
                                if FIST.hits<=60 or FIST.hits%25==0 then
                                    local name="?";pcall(function() name=who:GetFName():ToString() end)
                                    local q={X=0,Y=0,Z=0};pcall(function() local ip=h.ImpactPoint;q={X=ip.X,Y=ip.Y,Z=ip.Z} end)
                                    log(string.format("PUNCH HIT | %s | by the %s | %.0f cm/s | at %.0f,%.0f,%.0f | touches too slow=%d | not along the arm=%d | held back (too soon)=%d | total=%d",
                                        name,FIST.NAMES[i],speed,q.X,q.Y,q.Z,FIST.slow,FIST.sideways,FIST.held_back,FIST.hits))
                                end
                            end
                        end
                    end
                end
            end
        end
    end
end
-- V336 ("I want ranged weapons to also clink like the melee when they touch walls. No
-- physical damage from ranged weapons though, just interactivity."): the VR mod stops a held
-- gun at a wall and knows the point it touched. It writes that point into the "clink" marker
-- (relative location); a new point is a new touch. The surface is found from here (a short
-- line from the gun towards the point) and the game's own impact sound and sparks are played
-- for it - never a hit, never damage; nothing for a creature or a player.
local GUN={seen=nil,clinks=0,missed=0}
local function gun_clink(pawn,now)
    local cm=find_marker(pawn,"clink") -- (missing with an older VR mod: then looked for every 5 s only)
    if not cm then return end
    local mm=find_marker(pawn,"muzzle")
    if not mm or mm.bHiddenInGame then return end
    local q=cm.RelativeLocation
    local x,y,z=tonumber(q.X) or 0,tonumber(q.Y) or 0,tonumber(q.Z) or 0
    local s=GUN.seen
    if not s or s.owner~=cm then GUN.seen={owner=cm,x=x,y=y,z=z};return end -- what was there before counts as seen
    if s.x==x and s.y==y and s.z==z then return end
    s.x,s.y,s.z=x,y,z
    if x==0 and y==0 and z==0 then return end
    local l=mm:K2_GetComponentLocation()
    local f=forward(mm:K2_GetComponentRotation())
    -- from the gun's middle towards the touched point, and a little through it
    local gx,gy,gz=l.X-f.X*14,l.Y-f.Y*14,l.Z-f.Z*14
    local u=unit3(x-gx,y-gy,z-gz) or f
    local a={X=x-u.X*10,Y=y-u.Y*10,Z=z-u.Z*10}
    local b={X=x+u.X*10,Y=y+u.Y*10,Z=z+u.Z*10}
    local item=nil;pcall(function() item=pawn.ItemInHand_BP end)
    local ignore=ok_obj(item) and {pawn,item} or {pawn}
    local h,who=contact_trace(pawn,a,b,ignore)
    if not h then
        -- seen by the VR mod on its own channel only
        local was=CONTACT.CHANNEL
        CONTACT.CHANNEL=0
        local okc,h2,who2=pcall(contact_trace,pawn,a,b,ignore)
        CONTACT.CHANNEL=was
        if okc then h,who=h2,who2 end
    end
    if not h then GUN.missed=GUN.missed+1;return end
    if is_pawn(who) then return end
    if weapon_press and weapon_press(pawn,who,"gun") then return end -- V337: a button is pressed, not clinked
    local key=direct_actor_key(who)
    if now-(FX.last[key] or -10)<0.25 then return end
    if FX.last[key]==nil then
        FX.last_n=FX.last_n+1
        if FX.last_n>200 then FX.last={};FX.last_n=1 end
    end
    FX.last[key]=now
    if local_impact_fx(pawn,h,who,false) then
        GUN.clinks=GUN.clinks+1
        if GUN.clinks<=12 or GUN.clinks%25==0 then
            local name="?";pcall(function() name=who:GetFName():ToString() end)
            log(string.format("GUN CLINK | %s | the gun touched it: the game's impact sound, no hit | not found=%d | total=%d",name,GUN.missed,GUN.clinks))
        end
    end
end
-- every frame of the game's swing
local function contact_tick(context)
    if not CONTACT.enabled then return end
    local ok,err=pcall(function()
        local pawn=context:get()
        if not is_local_player(pawn) then return end
        if not contact_check() then return end
        local now=os.clock()
        do local okf,ferr=pcall(fist_tick,pawn,now);if not okf and not FIST.err then FIST.err=true;log("PUNCH | stopped: "..tostring(ferr)) end end
        do local okg,gerr=pcall(gun_clink,pawn,now);if not okg and not GUN.err then GUN.err=true;log("GUN CLINK | stopped: "..tostring(gerr)) end end
        -- V323: the VR mod asks for direct hits (blade length given as a negative roll)
        do
            local dm=find_marker(pawn,"blade")
            if dm and not dm.bHiddenInGame then
                local dr=dm:K2_GetComponentRotation()
                if (tonumber(dr.Roll) or 0)<=-5 then direct_tick(pawn,dm,dr,now);return end
            end
            DIRECT.prev=nil
        end
        -- a gap of more than half a second is a new swing even without the start hook
        if now-CONTACT.last_tick>0.5 then CONTACT.prev=nil;CONTACT.prev_mid=nil;CONTACT.hit_this_swing=false end
        CONTACT.last_tick=now
        if CONTACT.hit_this_swing then return end
        -- V202: the whole blade when the UEVR mod gives it (base, direction, length),
        -- otherwise the tip alone
        local tip,base,f=nil,nil,nil
        local bm=find_marker(pawn,"blade")
        if bm and not bm.bHiddenInGame then
            local l=bm:K2_GetComponentLocation();local r=bm:K2_GetComponentRotation()
            local len=math.abs(tonumber(r.Roll) or 0)
            if len>=5 then
                base={X=l.X,Y=l.Y,Z=l.Z};f=forward(r)
                tip={X=base.X+f.X*len,Y=base.Y+f.Y*len,Z=base.Z+f.Z*len}
            end
        end
        if not tip then
            local m=marker_for(pawn)
            if not m or m.bHiddenInGame then CONTACT.prev=nil;CONTACT.prev_mid=nil;return end
            local t=m:K2_GetComponentLocation();tip={X=t.X,Y=t.Y,Z=t.Z}
            f=forward(m:K2_GetComponentRotation())
        end
        local E=CONTACT.EXTEND
        local tip_out={X=tip.X+f.X*E,Y=tip.Y+f.Y*E,Z=tip.Z+f.Z*E}
        local segments={}
        if base then
            local mid={X=(base.X+tip.X)/2,Y=(base.Y+tip.Y)/2,Z=(base.Z+tip.Z)/2}
            -- the blade itself, from a little out of the hand to just past the tip
            local from={X=base.X+(tip.X-base.X)*0.15,Y=base.Y+(tip.Y-base.Y)*0.15,Z=base.Z+(tip.Z-base.Z)*0.15}
            segments[#segments+1]={from,tip_out,"blade"}
            if CONTACT.prev then segments[#segments+1]={CONTACT.prev,tip,"tip sweep"} end
            if CONTACT.prev_mid then segments[#segments+1]={CONTACT.prev_mid,mid,"blade sweep"} end
            CONTACT.prev_mid=mid
        else
            local back={X=tip.X-f.X*E,Y=tip.Y-f.Y*E,Z=tip.Z-f.Z*E}
            segments[#segments+1]={CONTACT.prev or back,tip_out,"tip"}
        end
        CONTACT.prev=tip
        local item=nil;pcall(function() item=pawn.ItemInHand_BP end)
        if not ok_obj(item) then return end
        local ignore={pawn,item}
        local hit,actor,how=nil,nil,nil
        local sa,sb=nil,nil
        for _,sg in ipairs(segments) do
            hit,actor=contact_trace(pawn,sg[1],sg[2],ignore)
            if hit then how=sg[3];sa,sb=sg[1],sg[2];break end
        end
        if not hit then return end
        CONTACT.hit_this_swing=true
        -- the game's own sweep already hit this one in this swing: no second hit
        if already_hit(pawn,actor) then
            CONTACT.already=(CONTACT.already or 0)+1
            return
        end
        -- V216: the game's REAL hit. Read from the game's blueprint
        -- (Tick_ProcessMeleeSwingArc): a hit is the player's
        -- Request_MeleeAttackDamage(hit, unarmed, damage multiplier, windup, offhand)
        -- - damage, impact effect, sound, durability - and only then the weapon's
        -- Local_OnMeleeHit, which is EMPTY for ordinary weapons. V201-V215 called
        -- only that empty one and then ended the swing, so a touch started the
        -- game's swing and nothing came of it.
        local data=nil;pcall(function() data=pawn.CurrentMeleeingData end)
        local function flag(name)
            local v=false
            pcall(function() v=data[name]==true end)
            return v
        end
        local unarmed=flag("Unarmed_1_0206BD564878DA245F975390247E4651")
        local windup=flag("IsWindupEnd_7_FCE4F72E4D48FAF1539395909A7E8232")
        local offhand=flag("Offhand_45_9C692F9A421F995815BAC5B2ED79F677")
        local mult=1.0
        local real,rerr=strike_send(pawn,sa,sb,unarmed,windup,offhand),nil -- V336: the VR mod sends the hit
        if real then CONTACT.vr_until=os.clock()+0.1
        else
            mult=nil
            if windup then pcall(function() mult=tonumber(pawn.CurrentMeleeDamageMultiplier) end)
            else pcall(function() mult=tonumber(item:GetDamageMultiplier(hit)) end) end
            if not mult or mult~=mult or mult<=0 then mult=1.0 end
            pcall(function() if pawn.BattleChargeActive==true then mult=mult*1.25 end end)
            CONTACT.in_call=true
            real,rerr=pcall(function() pawn:Request_MeleeAttackDamage(hit,unarmed,mult,windup,offhand) end)
            pcall(function() item:Local_OnMeleeHit(hit) end)
            CONTACT.in_call=false
        end
        if not real then
            CONTACT.real_failed=(CONTACT.real_failed or 0)+1
            if CONTACT.real_failed<=3 then log("MELEE CONTACT HITS | the game's hit call failed (its own sweep is left to run): "..tostring(rerr)) end
            -- nothing was hit by us: the game's own sweep goes on for this swing
            return
        end
        CONTACT.real=(CONTACT.real or 0)+1
        CONTACT.hits=CONTACT.hits+1
        -- the blade stopped at what it hit: the game's swing is ended the game's own way
        local ended=pcall(function() pawn:EndMeleeSwingArc() end)
        pcall(function() pawn:Server_ResetMeleeDurability() end)
        if not ended then ended=pcall(function() pawn.PerformingMeleeSwing=false end) end
        if ended then CONTACT.ended=CONTACT.ended+1 end
        CONTACT.last_mult=mult
        if CONTACT.hits<=60 or CONTACT.hits%25==0 then
            local name="?";pcall(function() name=actor:GetFName():ToString() end)
            local p=hit.ImpactPoint
            log(string.format("MELEE CONTACT HIT | %s | by the %s | %.0f cm from the tip | game's real hit sent=true | damage_multiplier=%.2f | game_already_had_it=%d | swing ended=%s | total=%d",
                name,tostring(how),vlen(p.X-tip.X,p.Y-tip.Y,p.Z-tip.Z),mult,CONTACT.already or 0,tostring(ended),CONTACT.hits))
        end
    end)
    if not ok then
        S.errors=S.errors+1
        if S.errors<=5 then log("contact hit check failed: "..tostring(err)) end
    end
end

-- V201: NEW WIDGETS, told to the UEVR mod. The UEVR mod looked for the game's
-- menus and HUD pieces by listing every widget in the game, every few seconds
-- (each listing was a 40-100 ms hitch). Now the game itself tells this script
-- when a widget is made, and the count goes to the UEVR mod in the feedback
-- marker (relative location Y = widgets made, Z = "this script is running",
-- counting up every second). The UEVR mod then lists widgets only after new
-- ones appeared. X stays the melee hit counter.
-- V206: the respawn screen could not be used on one PC. Once, when it first
-- exists, its functions and the player controller's respawn functions are
-- written to the log, so a direct way to pick a respawn place can be built.
local RESPAWN={done=false,tries=0}
local function respawn_discover()
    if RESPAWN.done or RESPAWN.tries>600 then return end
    RESPAWN.tries=RESPAWN.tries+1
    local w=FindFirstOf("W_RespawnOptions_C")
    if not w or not w:IsValid() then return end
    RESPAWN.done=true
    local function dump(label,class,filter,cap)
        local n=0
        pcall(function()
            class:ForEachFunction(function(fn)
                local name=fn:GetFName():ToString()
                if n<cap and (not filter or name:lower():find(filter,1,true)) then
                    n=n+1
                    local params={}
                    pcall(function() fn:ForEachProperty(function(p) if #params<8 then params[#params+1]=p:GetFName():ToString()..":"..p:GetClass():GetFName():ToString() end end) end)
                    log("RESPAWN SCREEN | "..label.." function | "..name.." | "..table.concat(params,", "))
                end
            end)
        end)
        return n
    end
    local a=dump("W_RespawnOptions",w:GetClass(),nil,40)
    local props=0
    pcall(function()
        w:GetClass():ForEachProperty(function(p)
            if props<40 then props=props+1;log("RESPAWN SCREEN | W_RespawnOptions property | "..p:GetFName():ToString().." : "..p:GetClass():GetFName():ToString()) end
        end)
    end)
    local b,c=0,0
    pcall(function()
        local pc=FindFirstOf("Abiotic_PlayerController_C")
        if pc and pc:IsValid() then b=dump("PlayerController",pc:GetClass(),"spawn",30) end
        local pawn=FindFirstOf("Abiotic_PlayerCharacter_C")
        if pawn and pawn:IsValid() then c=dump("PlayerCharacter",pawn:GetClass(),"spawn",30) end
    end)
    log("RESPAWN SCREEN | listed | screen_functions="..a.." | screen_properties="..props.." | controller_respawn_functions="..b.." | character_respawn_functions="..c)
end
local WIDGETS={made=0,sent=-1,alive=0,hooked=false}
pcall(function()
    NotifyOnNewObject("/Script/UMG.UserWidget",function() WIDGETS.made=WIDGETS.made+1 end)
    WIDGETS.hooked=true
end)
log("widget watch "..(WIDGETS.hooked and "on" or "not available in this UE4SS"))
-- once a second, on the game thread (V309: from gt_pump, no timer thread)
GT.every_second=function()
    pcall(respawn_discover)
    pcall(function()
        local list=FindAllOf("Abiotic_PlayerCharacter_C") or {}
        for _,pawn in ipairs(list) do
            if is_local_player(pawn) then
                local fm=find_marker(pawn,"feedback")
                if fm then
                    WIDGETS.alive=WIDGETS.alive+1
                    local r=fm.RelativeLocation
                    local y=WIDGETS.hooked and WIDGETS.made or -1
                    fm.RelativeLocation={X=r.X or 0,Y=y,Z=WIDGETS.alive}
                    WIDGETS.sent=y
                end
                return
            end
        end
    end)
end
local HOOKS={
    {PLAYER..":InteractTraceCheck",on_interact_check},
    {PLAYER..":Local_ReadyToThrowWeapon",on_throw("ready to throw")},
    {PLAYER..":Local_ThrowWeapon",on_throw("throw")},
    {PLAYER..":Local_PrepareToCookThrowable",on_throw("prepare throwable")},
    {PLAYER..":Local_StartThrowCookableThrowable",on_throw("throw throwable")},
    -- game functions after which the swing direction is re-applied
    {PLAYER..":Local_DoMeleeAttack_Event",function(c) aim(c,"swing start");melee_values(c,"swing start");contact_reset(c) end},
    {PLAYER..":DetermineMeleeSwingTarget",function(c) aim(c,"swing target");melee_values(c,"swing target") end},
    -- V196: shots line up with the VR barrel
    -- V214: aim the game's own shot at the barrel point, before it is worked out
    {PLAYER..":GetWeaponProjectile",on_before_shot},
    {PLAYER..":GetBulletFireAngle",on_fire_angle},
    {PLAYER..":Tick_ProcessMeleeSwingArc",function(c) gt_pump();aim(c,"swing tick");blade_only(c);contact_tick(c) end},
    -- report only
    {MELEE..":Local_OnMeleeHit",on_hit},
}

local function try_register()
    local missing=0
    for _,h in ipairs(HOOKS) do
        local path,fn=h[1],h[2]
        if not S.hooked[path] then
            local ok=pcall(RegisterHook,path,fn)
            if ok then S.hooked[path]=true;log("hooked "..path)
            else missing=missing+1 end
        end
    end
    return missing
end

-- V309: the player character's own Tick runs every frame on the game thread: the clock
-- for everything timed. Optional - without it the other hooks still call gt_pump().
-- V309: use by touch. The UEVR mod raises a counter on its "use" marker when a finger
-- touches what the game is already offering to use; here, inside the game's own frame, the
-- game's own "use" is pressed. (Called from the UEVR mod's side the same function could be
-- cut off half-way by a lock inside UEVR - that is what killed the buttons on 2026-12-07.)
-- Only ever run from the player's own Tick: never from a hook that the UEVR mod's own call
-- may be inside of. Answer: relative location Y = the last count done, Z = 309.
local USE={next=0,last=nil,owner=nil,done=0,logs=0,pawn=nil,request=0,queued=false,others={},others_n=0}
-- V310: the press itself. NOT done inside the Tick hook: while one of UE4SS's hooks runs,
-- UE4SS holds a lock that its own "new object" hook also takes on the game's loading
-- threads. A use that makes the game load something and wait for it (the keypad's screen,
-- 2026-12-07 19:46:31) then waits for ever: the game froze. A step queued for UE4SS's
-- engine tick runs outside that lock, still inside the game's own frame.
local function use_fire()
    USE.queued=false
    local pawn,x=USE.pawn,USE.request
    USE.pawn=nil
    if not is_local_player(pawn) then return end
    local ok,err=pcall(function() pawn:Local_TryInteraction(false,true) end)
    if USE.logs<20 or not ok then
        USE.logs=USE.logs+1
        log("USE by touch | asked by the VR mod | request "..x.." | ok="..tostring(ok)..(ok and "" or " | "..tostring(err)))
    end
end
-- V337 ("I want to be able to push press buttons with my weapons"): a held weapon that touches
-- a button presses it - the same press a fingertip makes (the game's own "use", queued outside
-- the hook as above). Only when the button is what the game's use is aimed at right now (it
-- looks from the hand): its use function finds its target again by itself, so anything else
-- could only press the wrong thing. Once per button per 0.6 s.
local PRESS={last={},n=0,done=0}
weapon_press=function(pawn,actor,with)
    if not ok_obj(actor) or not ok_obj(pawn) then return false end
    local best=nil
    pcall(function() best=pawn.BestInteractable_InteractA end)
    if not ok_obj(best) then return false end
    local same=false
    pcall(function() same=best:GetAddress()==actor:GetAddress() end)
    if not same then return false end
    -- a button: the game's button class, or a class named as one
    local is_button=false
    S.button_class=S.button_class or StaticFindObject("/Game/Blueprints/Environment/Switches/Button_Generic.Button_Generic_C")
    if ok_obj(S.button_class) then pcall(function() is_button=actor:IsA(S.button_class)==true end) end
    local cname="?"
    pcall(function() cname=actor:GetClass():GetFName():ToString() end)
    if not is_button then local l=string.lower(cname);is_button=l:find("button",1,true)~=nil end
    if not is_button then return false end
    local now=os.clock()
    local key=direct_actor_key(actor)
    if now-(PRESS.last[key] or -10)<0.6 then return true end -- still the same push: nothing more, and no clink
    if PRESS.last[key]==nil then PRESS.n=PRESS.n+1;if PRESS.n>100 then PRESS.last={};PRESS.n=1 end end
    PRESS.last[key]=now
    if USE.queued then return true end
    USE.queued=true;USE.pawn=pawn;USE.request=-1
    local method=type(EGameThreadMethod)=="table" and EGameThreadMethod.EngineTick or nil
    local ok=false
    if method~=nil then ok=pcall(ExecuteInGameThread,use_fire,method) end
    if not ok then ok=pcall(ExecuteInGameThread,use_fire) end
    if not ok then USE.queued=false;USE.pawn=nil;return false end
    PRESS.done=PRESS.done+1
    if PRESS.done<=20 then log("BUTTON by weapon | "..cname.." | touched with the "..tostring(with)..": pressed (the game's own use) | total="..PRESS.done) end
    return true
end
local function use_step(ctx)
    local now=os.clock()
    if now<USE.next then return end
    local pawn=ctx:get()
    if not ok_obj(pawn) then return end
    local key=pawn:GetAddress()
    -- V311: every player's character ticks here, not only your own. Until now another player's
    -- tick used up the turn (the 30 ms wait started before the "is it mine" check), so with a
    -- second player in the game your own marker was never read again and use by touch went
    -- dead on both PCs ("the companion did not answer a use", asked=5 done=0).
    if key~=USE.owner then
        local skip=USE.others[key]
        if skip and now<skip then return end
        if not is_local_player(pawn) then
            USE.others_n=USE.others_n+1
            if USE.others_n>64 then USE.others={};USE.others_n=1 end
            USE.others[key]=now+5.0
            return
        end
    end
    USE.next=now+0.03
    local m=find_marker(pawn,"use")
    if not m then USE.next=now+2.0;return end
    local r=m.RelativeLocation
    local x=math.floor((tonumber(r.X) or 0)+0.5)
    if USE.owner~=key or USE.last==nil or x<USE.last then
        -- first sight of the marker (or a new character): nothing asked before now counts
        USE.owner=key;USE.last=x;USE.done=x
    elseif x>USE.last then
        USE.last=x;USE.done=x
        if not USE.queued then
            USE.queued=true;USE.pawn=pawn;USE.request=x
            local method=type(EGameThreadMethod)=="table" and EGameThreadMethod.EngineTick or nil
            local ok=false
            if method~=nil then ok=pcall(ExecuteInGameThread,use_fire,method) end
            if not ok then ok=pcall(ExecuteInGameThread,use_fire) end
            if not ok then USE.queued=false;USE.pawn=nil end
        end
    end
    if tonumber(r.Z)~=309 or tonumber(r.Y)~=USE.done then
        m.RelativeLocation={X=x,Y=USE.done,Z=309}
        -- V313: this file's version for the VR mod's COMPANION CHECK (yaw = version - 300)
        pcall(function() m.RelativeRotation={Pitch=0,Yaw=COMPANION_VERSION-300,Roll=0} end)
        if not USE.told then USE.told=true;log("USE by touch | ready (the VR mod's marker is answered)") end
    end
end
local function hook_tick()
    if GT.tick then return end
    GT.tick=pcall(RegisterHook,PLAYER..":ReceiveTick",function(ctx)
        if not GT.ticked then GT.ticked=true;log("game-thread clock | the player's tick is running") end
        gt_pump()
        pcall(use_step,ctx)
    end)
    log("game-thread clock | player tick hooked="..tostring(GT.tick).." | UE4SS's timer thread is not used after this")
end

log("loaded (V"..COMPANION_VERSION.."); waiting for the game's player and weapon classes")
-- The one thing that still needs UE4SS's timer: the hooks can only be put in once the game
-- has loaded its player and weapon classes, and until then no hook of ours runs. The timer
-- function makes nothing new (no function, no text) - it only hands the same ready-made
-- step to the game thread, one at a time - and it ends for good once the hooks are in.
local tries,done,missing,queued=0,false,nil,false
local function register_step()
    queued=false
    if done then return end
    tries=tries+1
    missing=try_register()
    if missing==0 then done=true;log("all hooks installed");hook_begin_play();hook_fx();hook_tick()
    elseif tries==150 then log("still missing "..tostring(missing).." hook(s) after 5 minutes; will keep trying quietly") end
end
LoopAsync(2000,function()
    if done then return true end
    if not queued then queued=true;ExecuteInGameThread(register_step) end
    return false
end)

-- V196: the gun's own spawn function is hooked once a gun is held (its class
-- path is read from the held item), to check the lined-up shot is used.
-- V309: looked for every 3 s from gt_pump, on the game thread.
local gun_hooked=false
GT.gun_step=function()
    if gun_hooked then return end
    local list=FindAllOf("Abiotic_PlayerCharacter_C") or {}
    for _,pawn in ipairs(list) do
        if is_local_player(pawn) then
            local it=pawn.ItemInHand_BP
            if not ok_obj(it) then return end
            local c=it:GetClass();local guard=0
            while ok_obj(c) and guard<8 do
                guard=guard+1
                if c:GetFName():ToString()=="Abiotic_Weapon_Gun_ParentBP_C" then
                    local path=c:GetFullName():match("^%S+%s+(.+)$")
                    gun_hooked=true
                    GT.gun_step=nil
                    local ok=pcall(RegisterHook,path..":GunSpawnProjectile",on_spawn_projectile)
                    log("shot check hook | "..path.." | "..tostring(ok))
                    return
                end
                c=c:GetSuperStruct()
            end
        end
    end
end

-- for the build's own checks only (nothing in the game sets this)
if rawget(_G,"AFVR_TEST_EXPORT") then AFVR_TEST_EXPORT.direct=DIRECT;AFVR_TEST_EXPORT.fx_fire=fx_fire;AFVR_TEST_EXPORT.fxq=FXQ;AFVR_TEST_EXPORT.fx=FX;AFVR_TEST_EXPORT.fist=FIST;AFVR_TEST_EXPORT.contact=CONTACT;AFVR_TEST_EXPORT.contact_tick=contact_tick;AFVR_TEST_EXPORT.blade_only=blade_only end
