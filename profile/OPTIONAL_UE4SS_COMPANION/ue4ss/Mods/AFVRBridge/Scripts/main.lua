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

-- The UEVR mod's markers on this pawn (cached until the pawn changes).
-- which: "aim" (melee swing direction) or "muzzle" (VR gun barrel).
local MARKS={aim=MARK,muzzle={X=0.0234,Y=0.0567,Z=0.0891},throw={X=0.0345,Y=0.0678,Z=0.0912},feedback={X=0.0456,Y=0.0789,Z=0.0123},blade={X=0.0567,Y=0.0891,Z=0.0234}} -- V140: throw = right-hand velocity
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
    local e=cache[which]
    if not e or e.owner~=key then e={owner=key,next_wide=0};cache[which]=e end
    if ok_obj(e.found) then return e.found end
    e.found=nil
    -- V141: the markers live on the player: look there first (cheap), at most
    -- twice a second, before the slow world-wide search
    if os.clock()>=(e.next_local or 0) then
        e.next_local=os.clock()+0.5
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
        if type(ExecuteWithDelay)=="function" then
            ExecuteWithDelay(60,function() ExecuteInGameThread(function() if ok_obj(pawn) then noflash_lights(pawn,"60 ms after the shot") end end) end)
        end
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
        if CONTACT and not CONTACT.in_call and CONTACT.hit_this_swing then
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
-- (release-to-throw on the UEVR side stays). Set enabled=true to use the hand.
local TH={enabled=false,last=-100,logs=0,applied=0,kept=0,GAIN=1.5,MIN_HAND=150,MIN=350,MAX=3000}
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
    if type(ExecuteWithDelay)~="function" then return end
    -- V144: the actor is looked up again by its path when the moment comes
    -- (never touched through a reference that may have been destroyed meanwhile)
    local path=nil
    pcall(function() path=actor:GetFullName():match("^%S+%s+(.+)$") end)
    if not path then return end
    ExecuteWithDelay(35,function()
        ExecuteInGameThread(function()
            local found=nil
            pcall(function() found=StaticFindObject(path) end)
            if not ok_obj(found) then return end
            local ok,err=pcall(hand_throw,found)
            if not ok and TH.logs<20 then TH.logs=TH.logs+1;log("THROW failed: "..tostring(err)) end
        end)
    end)
end
local function on_begin_play(ctx)
    pcall(function()
        local a=ctx:get()
        local inst=nil;pcall(function() inst=a:GetInstigator() end)
        if not is_local_player(inst) then pcall(function() inst=a:GetOwner() end) end
        -- V144: only something that is plausibly a throw is followed up a
        -- moment later (V143 queued every actor spawned while loading - pests,
        -- AI controllers... - and the game crashed loading in)
        if TH.enabled and is_local_player(inst) then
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
local function contact_trace(pawn,a,b,ignore)
    local k=kismet()
    if not k then return nil end
    local hit={}
    local col={R=0,G=0,B=0,A=0}
    local ok,was=pcall(function() return k:LineTraceSingle(pawn,a,b,0,false,ignore,0,hit,true,col,col,0.0) end)
    if not ok or not was then return nil end
    local actor=nil
    pcall(function() actor=hit.HitObjectHandle.ReferenceObject:Get() end)
    return hit,actor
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
-- every frame of the game's swing
local function contact_tick(context)
    if not CONTACT.enabled then return end
    local ok,err=pcall(function()
        local pawn=context:get()
        if not is_local_player(pawn) then return end
        if not contact_check() then return end
        local now=os.clock()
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
        for _,sg in ipairs(segments) do
            hit,actor=contact_trace(pawn,sg[1],sg[2],ignore)
            if hit then how=sg[3];break end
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
        local mult=nil
        if windup then pcall(function() mult=tonumber(pawn.CurrentMeleeDamageMultiplier) end)
        else pcall(function() mult=tonumber(item:GetDamageMultiplier(hit)) end) end
        if not mult or mult~=mult or mult<=0 then mult=1.0 end
        pcall(function() if pawn.BattleChargeActive==true then mult=mult*1.25 end end)
        CONTACT.in_call=true
        local real,rerr=pcall(function() pawn:Request_MeleeAttackDamage(hit,unarmed,mult,windup,offhand) end)
        local called,cerr=pcall(function() item:Local_OnMeleeHit(hit) end)
        CONTACT.in_call=false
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
LoopAsync(1000,function()
    ExecuteInGameThread(function()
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
    end)
    return false
end)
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
    {PLAYER..":Tick_ProcessMeleeSwingArc",function(c) aim(c,"swing tick");contact_tick(c) end},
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

log("loaded (V265); waiting for the game's player and weapon classes")
local tries,done,missing=0,false,nil
LoopAsync(2000,function()
    if done then return true end
    tries=tries+1
    ExecuteInGameThread(function()
        if done then return end
        missing=try_register()
        if missing==0 then done=true;log("all hooks installed");hook_begin_play();hook_fx() end
    end)
    if tries==150 and not done then log("still missing "..tostring(missing).." hook(s) after 5 minutes; will keep trying quietly") end
    return false
end)

-- V196: the gun's own spawn function is hooked once a gun is held (its class
-- path is read from the held item), to check the lined-up shot is used.
local gun_hooked=false
LoopAsync(3000,function()
    if gun_hooked then return true end
    ExecuteInGameThread(function()
        if gun_hooked then return end
        pcall(function()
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
                            local ok=pcall(RegisterHook,path..":GunSpawnProjectile",on_spawn_projectile)
                            log("shot check hook | "..path.." | "..tostring(ok))
                            return
                        end
                        c=c:GetSuperStruct()
                    end
                end
            end
        end)
    end)
    return false
end)
