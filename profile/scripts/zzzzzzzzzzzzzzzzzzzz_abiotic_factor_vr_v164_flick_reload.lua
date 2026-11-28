-- Abiotic Factor VR V164: flick-open reloads (rules: libs/abiotic_flick_reload.lua)
--   revolver: snap the gun ~90 degrees inward (rolled left) -> the cylinder
--     swings out; LEFT grip over your left shoulder takes rounds; bring them to
--     the gun; snap the gun back upright -> it closes and the game reloads.
--   scrapshot / scrapshot FL / pipe pistol / pipe guns / lode pistol: snap the
--     gun forward (muzzle down) -> it breaks open; take a shell over your left
--     shoulder, bring it to the gun, snap the muzzle back up -> the game reloads.
-- Pulling the trigger while open shuts it again (no reload). X still reloads.
-- Only our visible gun is moved; nothing touches the game's invisible body.
local TAG="[AbioticFactorVR-V164-FlickReload] "
local function log(m)
    local s=TAG..tostring(m)
    local ok=pcall(function() uevr.params.functions.log_info(s) end)
    if not ok then print(s) end
end
local ok_u,u=pcall(require,"libs/uevr_utils")
local ok_f,FL=pcall(require,"libs/abiotic_flick_reload")
local ok_r,RL=pcall(require,"libs/abiotic_recoil")
if not ok_u or not ok_f or not ok_r then log("unavailable");return end
local api=uevr.api
local callbacks=uevr.sdk.callbacks
-- V166: this script runs before the others, so UEVR's vr table is taken here
-- (it was nil: every frame failed and nothing could open)
local vr=uevr.params.vr
local SHARED=_G.AbioticFactorVR_V38
if type(SHARED)~="table" then SHARED={};_G.AbioticFactorVR_V38=SHARED end
-- V178: "Reset everything to the working setup" (Public Page) asks for the weapon fits
-- to go back too. This script runs before the others at start, so the saved working
-- weapon fits are put in place here, before they are read.
pcall(function()
    local mark="abiotic_vr_v178_reset_everything_pending.json"
    local f=io.open(mark,"rb")
    if not f then return end
    local body=f:read("*a") or "";f:close()
    if not body:find('"pending"%s*:%s*true') then return end
    local pairs_={
        {"abiotic_vr_v38_29_77_exact_weapon_reset_defaults.json","abiotic_vr_v21_exact_weapon_profiles.json"},
        {"abiotic_vr_v38_29_77_type_weapon_reset_defaults.json","abiotic_vr_v23_4_weapon_type_profiles.json"},
        {"abiotic_vr_v38_29_77_category_reset_defaults.json","abiotic_vr_v38_29_66_category_profiles.json"},
    }
    local done={}
    for _,pr in ipairs(pairs_) do
        local src=io.open(pr[1],"rb")
        if src then
            local txt=src:read("*a");src:close()
            if txt and #txt>10 then
                local live=io.open(pr[2],"rb")
                if live then
                    local old=live:read("*a");live:close()
                    local b=io.open(pr[2]:gsub("%.json$","")..".before_reset_everything.json","wb");if b then b:write(old);b:close() end
                end
                local o=io.open(pr[2],"wb");if o then o:write(txt);o:close();done[#done+1]=pr[2] end
            end
        end
    end
    local m=io.open(mark,"wb");if m then m:write('{"pending": false}');m:close() end
    log("RESET EVERYTHING: weapon fits back to the working setup | "..table.concat(done,", "))
end)
local LEFT=(Handed and Handed.Left) or 0
local RIGHT=(Handed and Handed.Right) or 1
local X_BUTTON=0x4000

local function valid(o) local ok,v=pcall(function() return u.getValid(o) end);return ok and v~=nil end
local function peek(o,k) local ok,v=pcall(function() return o[k] end);if ok then return v end;return nil end
local function fname(s) return u.fname_from_string(s) end
local function xyz(v) if v==nil then return nil end return {X=tonumber(v.X) or 0,Y=tonumber(v.Y) or 0,Z=tonumber(v.Z) or 0} end
local function buzz(hand,dur,freq,amp,delay) pcall(function() u.triggerHapticVibration(hand,delay or 0,dur,freq,amp) end) end
local function bone_name(b) local n=nil;pcall(function() n=b:to_string() end);return tostring(n or b) end

local G={learned={},proxy=nil,asset=nil,pawn=nil,kind=nil,press_x=0,rt=false,lt=false,bones={},open_pose=nil,
    vec=nil,quat=nil,hvec=nil,hquat=nil,grip_handle=nil}

local function rotate(q,v)
    local ux,uy,uz,w=q.x,q.y,q.z,q.w
    local tx=2*(uy*v.z-uz*v.y);local ty=2*(uz*v.x-ux*v.z);local tz=2*(ux*v.y-uy*v.x)
    return {x=v.x+w*tx+(uy*tz-uz*ty),y=v.y+w*ty+(uz*tx-ux*tz),z=v.z+w*tz+(ux*ty-uy*tx)}
end
local function weapon() return valid(G.pawn) and peek(G.pawn,"ItemInHand_BP") or nil end

-- V173: the game's own gun sounds for the reload actions (shared with the magazine reload)
if SHARED.afvrGunSound==nil then
    local okS,SL=pcall(require,"libs/abiotic_gun_sounds")
    if okS and type(SL)=="table" then
        local runner=SL.game(u,api,log)
        SHARED.afvrGunSound=function(action,asset,location)
            if SHARED.afvr_gun_sounds==false then return false end
            local ok,r=pcall(runner.play,runner,action,asset,location,os.clock())
            return ok and r
        end
        -- V247: the held gun's own sounds loaded when it is first held
        SHARED.afvrGunSoundPrepare=function(asset)
            if SHARED.afvr_gun_sounds==false then return end
            pcall(runner.prepare,runner,asset,os.clock())
        end
        SHARED.afvrGunSoundTick=function()
            -- V259: all known guns' sounds are loaded ahead, once (off: afvr_gun_sounds_ahead=false)
            -- started once the player's character is there, and again in a new world (what is
            -- still loaded is found at once; only what the new world dropped is loaded again)
            if SHARED.afvr_gun_sounds~=false and SHARED.afvr_gun_sounds_ahead~=false then
                local now=os.clock()
                if now>=(G.ahead_next or 0) then
                    G.ahead_next=now+2.0
                    pcall(function()
                        local pawn=api:get_local_pawn(0)
                        if pawn==nil then return end
                        local name=pawn:get_class():get_fname():to_string()
                        if not name:find("PlayerCharacter",1,true) then return end
                        local key=tostring(pawn:get_address())
                        if G.ahead_pawn~=key then G.ahead_pawn=key;runner.all_started=false end
                        runner:prepare_all(now)
                    end)
                end
            end
            pcall(runner.tick,runner,os.clock())
        end
    end
end
local function gun_sound(action)
    if type(SHARED.afvrGunSound)~="function" then return end
    local loc=nil
    pcall(function() local l=G.proxy:K2_GetComponentLocation();loc={X=l.X,Y=l.Y,Z=l.Z} end)
    pcall(SHARED.afvrGunSound,action,G.asset,loc)
end
local function haptic(kind)
    -- the sound for the same moment
    if kind=="open" then gun_sound(G.kind=="revolver" and "cyl_open" or "open")
    elseif kind=="close" then gun_sound(G.kind=="revolver" and "cyl_close" or "close")
    elseif kind=="insert" then gun_sound(G.kind=="revolver" and "rounds_in" or "shell_in") end
    if kind=="open" then buzz(RIGHT,0.05,90,0.8);buzz(RIGHT,0.03,160,0.4,0.06)
    elseif kind=="close" then buzz(RIGHT,0.06,110,0.9)
    elseif kind=="grab" then buzz(LEFT,0.04,200,0.45)
    elseif kind=="insert" then buzz(LEFT,0.06,130,0.8);buzz(RIGHT,0.04,130,0.5)
    elseif kind=="empty" then buzz(RIGHT,0.03,300,0.3);buzz(RIGHT,0.03,300,0.3,0.09)
    elseif kind=="drop" then buzz(LEFT,0.02,200,0.25) end
end

local function can_reload()
    local w=weapon()
    if not valid(w) then return nil end
    local r=tonumber(peek(w,"CurrentRoundsInMagazine"));local m=tonumber(peek(w,"MaxMagazineSize"))
    if r and m and r>=m then return false end
    local has={}
    local ok=pcall(function() w:InventoryHasAmmoForCurrentWeapon(false,has,{},{}) end)
    if ok and has.result==false then return false end
    return true
end
local function reload()
    local auth=false
    if not pcall(function() auth=G.pawn:HasAuthority()==true end) then auth=tonumber(peek(G.pawn,"Role"))==3 end
    if auth and valid(G.pawn) then
        local ok=pcall(function() G.pawn:TryReloadGunMagazine(false,false,{}) end)
        if ok then return "direct" end
    end
    G.press_x=4
    return "button"
end

-- ---- the gun opening (best effort: a cylinder bone swings to the left, a barrel
-- bone tips down; guns without such a bone just buzz) ----------------------------
local function find_bones(proxy,kind)
    local key=tostring(G.asset)
    if G.bones[key]~=nil then return G.bones[key] end
    local names={}
    local pick,pivot,barrel_bone=nil,nil,nil
    pcall(function()
        local n=tonumber(proxy:GetNumBones()) or 0
        for i=1,n-1 do
            local s=bone_name(proxy:GetBoneName(i));names[#names+1]=s
            local l=s:lower()
            -- V165: the revolver's cylinder swings out on its "Pivot"; a break-open gun's
            -- "Barrel" tips down (the pipe pistol also has a "BreachRelease" catch)
            if kind=="revolver" then
                if l=="pivot" or l:find("crane",1,true) then pivot=s end
                if not pick and (l:find("cylinder",1,true) or l:find("chamber",1,true) or l:find("drum",1,true)) then pick=s end
            elseif kind=="breach" then
                if l=="barrel" or l=="barrels" or l:find("^barrel") then barrel_bone=barrel_bone or s end
                if not pick and (l:find("break",1,true) or l:find("hinge",1,true) or l:find("breech",1,true) or l:find("breach",1,true)) then pick=s end
            end
        end
    end)
    local barrel=nil
    pcall(function()
        local tr=proxy:GetSocketTransform(fname("Muzzle"),2)
        local b=xyz(tr.Translation)
        if math.sqrt(b.X*b.X+b.Y*b.Y+b.Z*b.Z)>2 then barrel=b end
    end)
    local info={bone=pivot or barrel_bone or pick,barrel=barrel,swing=pivot~=nil,names=names}
    pick=info.bone
    G.bones[key]=info
    log(string.format("FLICK RELOAD gun | %s | kind=%s | opening_bone=%s | barrel=%s | bones=%s",tostring(G.asset):match("[^/%.]+$") or tostring(G.asset),
        kind,tostring(pick),barrel and string.format("%.0f,%.0f,%.0f",barrel.X,barrel.Y,barrel.Z) or "none",table.concat(names,",",1,math.min(#names,40))))
    -- V247: this gun's own reload sounds, loaded now so the first reload has them
    if type(SHARED.afvrGunSoundPrepare)=="function" then pcall(SHARED.afvrGunSoundPrepare,G.asset) end
    return info
end
local function unit(v) local n=math.sqrt(v.X*v.X+v.Y*v.Y+v.Z*v.Z);if n<1e-6 then return nil end return {X=v.X/n,Y=v.Y/n,Z=v.Z/n} end
local function open_target(info,kind)
    local tr=nil
    pcall(function() tr=G.proxy:GetBoneTransformByName(fname(info.bone),1) end)
    if not tr then return nil end
    local base={loc=xyz(tr.Translation),rot=nil,tr=tr}
    pcall(function()
        local q=tr.Rotation
        base.q={X=q.X,Y=q.Y,Z=q.Z,W=q.W}
    end)
    local d=unit(info.barrel or {X=1,Y=0,Z=0}) or {X=1,Y=0,Z=0}
    local up={X=0,Y=0,Z=1}
    local left=unit({X=d.Y*up.Z-d.Z*up.Y,Y=d.Z*up.X-d.X*up.Z,Z=d.X*up.Y-d.Y*up.X}) or {X=0,Y=-1,Z=0}
    local o={base=base}
    -- V168: the opening the game's own reload animation showed (learned), if seen
    local L=nil
    if L and L.q then
        o.q={X=L.q.X,Y=L.q.Y,Z=L.q.Z,W=L.q.W}
        if L.loc then o.loc={X=L.loc.X,Y=L.loc.Y,Z=L.loc.Z} end
        return o
    end
    if kind=="revolver" and info.swing and base.q then
        -- the crane turns 75 degrees around the barrel line: the cylinder comes out to the left
        o.q=RL.quat_mul(RL.quat_axis(d,75),base.q)
    elseif kind=="revolver" then
        o.loc={X=base.loc.X+left.X*3.5,Y=base.loc.Y+left.Y*3.5,Z=base.loc.Z+left.Z*3.5}
    elseif base.q then
        -- muzzle down 60 degrees around the gun's left-right axis (V170)
        local k=RL.quat_axis(left,-60)
        o.q=RL.quat_mul(k,base.q)
    end
    return o
end
-- V168: watch the game's own (hidden) gun: when its reload animation opens the
-- barrel / swings the cylinder, the widest pose it reaches is kept for our gun
local function learn_frame(source)
    if not valid(source) or not G.open_bone_name then return end
    local fn=G.open_fn or fname(G.open_bone_name);G.open_fn=fn
    local tr=nil
    pcall(function() tr=source:GetSocketTransform(fn,2) end)
    if not tr then return end
    local q=tr.Rotation;local l=tr.Translation
    local cur={X=q.X,Y=q.Y,Z=q.Z,W=q.W}
    if not G.rest_q then G.rest_q=cur;G.rest_loc=xyz(l);return end
    local d=math.abs(cur.X*G.rest_q.X+cur.Y*G.rest_q.Y+cur.Z*G.rest_q.Z+cur.W*G.rest_q.W)
    local ang=math.deg(2*math.acos(math.min(1,d)))
    local key=tostring(G.asset)
    local L=G.learned[key]
    if ang>=10 and (not L or ang>L.deg+0.5) then
        G.learned[key]={q=cur,loc=xyz(l),deg=ang}
        if not L or ang>=(L.deg or 0)+8 then log(string.format("FLICK RELOAD learned the opening from the game's reload | %s | %s turns %.0f deg",tostring(G.asset):match("[^/%.]+$") or key,G.open_bone_name,ang)) end
        if FR and FR.state=="open" then local o=G.open_pose;if o then o.q=cur;o.loc=xyz(l) end end
    end
end
local function apply_open()
    local o=G.open_pose
    if not o or not valid(G.proxy) then return end
    local fn=fname(G.open_bone)
    pcall(function()
        if o.loc then G.proxy:SetBoneLocationByName(fn,u.vector(o.loc.X,o.loc.Y,o.loc.Z),1) end
        if o.q then G.proxy:SetBoneRotationByName(fn,RL.rotator_from_quat(o.q),1) end
    end)
end
local function restore_open()
    local o=G.open_pose
    G.open_pose=nil
    if not o or not valid(G.proxy) then return end
    pcall(function() G.proxy:SetBoneTransformByName(fname(G.open_bone),o.base.tr,1) end)
end

-- V167: what you took is seen in your left hand: a red shell, or brass rounds for the revolver
local function round_drop()
    if valid(G.round) then pcall(function() G.round:SetVisibility(false,false) end) end
    G.round_on=false
    if G.round_grip then G.round_grip=false;pcall(function() if type(SHARED.afvrLeftGrip)=="function" then SHARED.afvrLeftGrip(false) end end) end
end
-- V168: the game's own ammo models (whatever of /Game/Models/Items/Ammo/ is loaded)
local function ammo_mesh(kind)
    if G.ammo_list==nil then
        G.ammo_list={}
        pcall(function()
            local cls=api:find_uobject("Class /Script/Engine.StaticMesh")
            local objs=cls:get_objects_matching(false)
            for _,o in ipairs(objs or {}) do
                local n=nil;pcall(function() n=o:get_full_name() end)
                if n and n:find("/Items/Ammo/",1,true) and not n:find("Default__",1,true) then G.ammo_list[#G.ammo_list+1]={name=n,obj=o} end
            end
        end)
        local names={};for i,a in ipairs(G.ammo_list) do if i<=30 then names[#names+1]=a.name:match("[^/%.]+$") or a.name end end
        log("FLICK RELOAD ammo models loaded: "..(#names>0 and table.concat(names,",") or "none"))
    end
    local info=G.bones[tostring(G.asset)]
    local bone_txt=info and table.concat(info.names or {},","):lower() or ""
    local want_shell=kind=="breach" and bone_txt:find("shell",1,true)~=nil
    local best,score=nil,-1
    for _,a in ipairs(G.ammo_list) do
        local l=a.name:lower();local sc=0
        if want_shell then
            if l:find("shell",1,true) or l:find("shotgun",1,true) then sc=sc+10 end
        else
            if l:find("bullet",1,true) or l:find("round",1,true) or l:find("cartridge",1,true) then sc=sc+6 end
            if kind=="revolver" and (l:find("magnum",1,true) or l:find("357",1,true) or l:find("revolver",1,true)) then sc=sc+6 end
            if kind=="breach" and (l:find("pistol",1,true) or l:find("9mm",1,true)) then sc=sc+4 end
        end
        if l:find("box",1,true) or l:find("pile",1,true) or l:find("stack",1,true) or l:find("crate",1,true) then sc=sc-5 end
        if sc>score and valid(a.obj) then best,score=a,sc end
    end
    if best and score>0 then return best.obj,best.name end
    return nil,nil
end
-- V170: the gun's own shells / rounds (its ShellFull / Bullet / Casing parts): a copy of
-- the gun with everything else shrunk away, like the magazine in the hand
local function shell_bones(info)
    local keep={}
    for _,n in ipairs(info and info.names or {}) do
        local l=n:lower()
        if (l:find("shell",1,true) and l:find("full",1,true)) or l:match("^bullet%d*$") or l:match("^casing%d*$") then keep[#keep+1]=n end
    end
    return keep
end
-- V171: the scrapshot's and pipe guns' own shell parts are grey (they share the gun's
-- metal); every shotgun shows the antique shotgun's red shell instead - one shell
-- (the antique shotgun keeps its two)
local ANTIQUE="/Game/Models/Weapons/Ranged/DoubleBarrelShotgun/SK_DoubleBarrelShotgun.SK_DoubleBarrelShotgun"
local function antique_mesh()
    -- V178: a new world can unload it; look again then
    if G.antique_mesh and not valid(G.antique_mesh) then G.antique_mesh=nil end
    if G.antique_mesh~=nil then return G.antique_mesh or nil end
    local m=nil
    pcall(function() m=api:find_uobject("SkeletalMesh "..ANTIQUE) end)
    if not valid(m) then pcall(function() m=u.getLoadedAsset(ANTIQUE) end) end
    G.antique_mesh=valid(m) and m or false
    log("FLICK RELOAD red shell model (antique shotgun) | loaded="..tostring(valid(m)))
    return G.antique_mesh or nil
end
local function shell_copy()
    local info=G.bones[tostring(G.asset)]
    local keep=shell_bones(info)
    local la=tostring(G.asset):lower()
    local from_antique=G.kind=="breach" and not la:find("doublebarrel",1,true)
    local amesh=from_antique and antique_mesh() or nil
    if from_antique and amesh then keep={"ShellR_Full"} end
    if #keep==0 or not valid(G.source) then return nil end
    local c=nil
    local ok,e=pcall(function()
        if amesh then
            c=u.create_component_of_class("Class /Script/Engine.PoseableMeshComponent",true,u.get_transform(),false,nil,"AbioticVR_V171_Shell")
            if not valid(c) then error("copy not made") end
            local set=false
            pcall(function() c:SetSkinnedAssetAndUpdate(amesh,true);set=true end)
            if not set then pcall(function() c:SetSkeletalMesh(amesh,true);set=true end) end
            if not set then c.SkeletalMesh=amesh end
            pcall(function() c:RefreshBoneTransforms(nil) end)
            pcall(function() c:ResetBoneTransformByName(fname("ShellR_Full")) end)
        else
            c=u.createPoseableMeshFromSkeletalMesh(G.source,{useDefaultPose=false,showDebug=false,tag="AbioticVR_V170_Shell"})
        end
        if not valid(c) then error("copy not made") end
        pcall(function() c:SetCollisionEnabled(0,false);c:SetCastShadow(false) end)
        pcall(function() c:SetVisibility(false,false) end)
        -- plain surfaces (the game gun's view-model shaders draw toward its invisible body)
        pcall(function() if type(SHARED.afvrAlignMaterials)=="function" then SHARED.afvrAlignMaterials(c) end end)
        -- V172: the rest of the gun is shrunk away once its bones are really there
        -- (a brand-new copy of the antique model had none yet: both shells floated
        -- behind the scrapshot)
        G.shell_pending={keep=keep,tries=0};G.shell_bone=nil
    end)
    if not ok then log("FLICK RELOAD shell copy failed: "..tostring(e));pcall(function() u.detachAndDestroyComponent(c,true,true) end);return nil end
    log("FLICK RELOAD round in hand | "..(amesh and "the antique shotgun's red " or "the gun's own ")..table.concat(keep,"+"))
    return c
end
local function shell_setup(c)
    local pnd=G.shell_pending
    if not pnd then return true end
    pnd.tries=pnd.tries+1
    local keep=pnd.keep
    local ok,ready=pcall(function()
        local first=c:GetBoneTransformByName(fname(keep[1]),1)
        local t=first.Translation
        if math.sqrt(t.X*t.X+t.Y*t.Y+t.Z*t.Z)<0.5 and pnd.tries<90 then return false end
        local saved={}
        for i,n in ipairs(keep) do saved[i]=c:GetBoneTransformByName(fname(n),1) end
        c:SetBoneScaleByName(c:GetBoneName(0),u.vector(0.001,0.001,0.001),1)
        for i,n in ipairs(keep) do c:SetBoneTransformByName(fname(n),saved[i],1) end
        -- the copy is placed so that the first shell sits in the palm
        G.km=G.km or u.find_default_instance("Class /Script/Engine.KismetMathLibrary")
        local sv=c:K2_GetComponentScale()
        local sc=(math.abs(sv.X)+math.abs(sv.Y)+math.abs(sv.Z))/3
        local bt=c:GetSocketTransform(fname(keep[1]),2)
        local bl=bt.Translation
        G.shell_bone=G.km:MakeTransform(u.vector(bl.X*sc,bl.Y*sc,bl.Z*sc),u.rotatorFromQuat(bt.Rotation.X,bt.Rotation.Y,bt.Rotation.Z,bt.Rotation.W),u.vector(1,1,1))
        G.shell_sc=sc
        return true
    end)
    if ok and ready then G.shell_pending=nil;return true end
    if not ok then log("FLICK RELOAD shell setup failed: "..tostring(ready));G.shell_pending=nil end
    return false
end
local function round_make(kind)
    -- V170: first the gun's own shells / rounds
    local key="gun:"..tostring(G.asset)
    if valid(G.round) and G.round_mesh~=key and G.round_is_copy then pcall(function() u.detachAndDestroyComponent(G.round,true,true) end);G.round=nil end
    if not valid(G.round) or G.round_mesh~=key then
        local c=shell_copy()
        if c then
            if valid(G.round) then pcall(function() u.detachAndDestroyComponent(G.round,true,true) end) end
            G.round=c;G.round_mesh=key;G.round_is_copy=true;G.round_real=true;G.round_scale=nil
            G.round_on=true
            return
        end
    elseif G.round_is_copy then G.round_on=true;return end
    G.round_is_copy=false
    local mesh,mname=ammo_mesh(kind)
    if valid(G.round) and G.round_mesh~=mname then pcall(function() u.detachAndDestroyComponent(G.round,true,true) end);G.round=nil end
    if not valid(G.round) then
        local c=nil
        if mesh then pcall(function() c=u.createStaticMeshComponent(mesh,{visible=false,collisionEnabled=false,tag="AbioticVR_V168_Round"}) end) end
        G.round_real=valid(c)
        if not valid(c) then pcall(function() c=u.createStaticMeshComponent("StaticMesh /Engine/BasicShapes/Cube.Cube",{visible=false,collisionEnabled=false,tag="AbioticVR_V167_Round"}) end) end
        if not valid(c) then log("FLICK RELOAD: no model could be made for the rounds in your hand");return end
        G.round_mesh=mname
        log("FLICK RELOAD round in hand | model="..tostring(mname and (mname:match("[^/%.]+$") or mname) or "plain block (no game ammo model loaded)"))
        pcall(function() c:SetCollisionEnabled(0,false);c:SetCastShadow(false) end)
        if not G.round_real then pcall(function()
            local base=u.find_required_object("Material /Engine/EngineMaterials/EmissiveMeshMaterial.EmissiveMeshMaterial")
            G.round_mat=c:CreateDynamicMaterialInstance(0,base,"AbioticVR_V167_RoundMaterial")
        end) end
        G.round=c
    end
    local r,g,b=0.55,0.04,0.03
    if kind=="revolver" then r,g,b=0.55,0.4,0.08 end
    if not G.round_real then pcall(function()
        local v=u.color_from_rgba(r,g,b,1.0)
        for _,n in ipairs({"Color","BaseColor","EmissiveColor","TintColorAndOpacity"}) do pcall(function() G.round_mat:SetVectorParameterValue(n,v) end) end
    end) end
    G.round_scale=G.round_real and {1,1,1} or (kind=="revolver" and {0.035,0.035,0.03} or {0.02,0.02,0.065})
    G.round_on=true
end
local function round_frame()
    if not G.round_on or not valid(G.round) then return end
    local h=nil
    pcall(function() h=package.loaded["libs/hands"].getHandComponent(LEFT,"Arms") end)
    if not valid(h) then return end
    pcall(function()
        local fn=fname("l_hand")
        local s=G.round_scale
        -- V169: in the palm, where magazines sit (the magazine palm point plus your
        -- "MAGAZINE IN YOUR HAND" fit), and the hand closes around it
        local at=nil
        pcall(function() if type(SHARED.afvrLeftPalm)=="function" then at=SHARED.afvrLeftPalm() end end)
        at=at and xyz(at) or xyz(h:GetSocketLocation(fn))
        local rot=h:GetSocketRotation(fn)
        local fit=nil
        pcall(function() if type(SHARED.afvrMagFit)=="function" then fit=SHARED.afvrMagFit() end end)
        fit=fit or SHARED.afvr_mag_fit
        if type(fit)=="table" then
            G.km=G.km or u.find_default_instance("Class /Script/Engine.KismetMathLibrary")
            local l=type(fit.loc)=="table" and fit.loc or {}
            local r=type(fit.rot)=="table" and fit.rot or {}
            local lx,ly,lz=tonumber(l.X) or 0,tonumber(l.Y) or 0,tonumber(l.Z) or 0
            local f,ri,up=G.km:GetForwardVector(rot),G.km:GetRightVector(rot),G.km:GetUpVector(rot)
            at={X=at.X+f.X*lx+ri.X*ly+up.X*lz,Y=at.Y+f.Y*lx+ri.Y*ly+up.Y*lz,Z=at.Z+f.Z*lx+ri.Z*ly+up.Z*lz}
            pcall(function() rot=G.km:ComposeRotators(u.rotator(tonumber(r.Pitch) or 0,tonumber(r.Yaw) or 0,tonumber(r.Roll) or 0),rot) end)
        end
        if G.round_is_copy and not shell_setup(G.round) then return end
        if G.round_is_copy and not G.shell_bone then return end
        if G.round_is_copy and G.shell_bone then
            G.km=G.km or u.find_default_instance("Class /Script/Engine.KismetMathLibrary")
            local km=G.km
            local want=km:MakeTransform(u.vector(at.X,at.Y,at.Z),rot,u.vector(1,1,1))
            local w=km:ComposeTransforms(km:InvertTransform(G.shell_bone),want)
            local wr=u.rotatorFromQuat(w.Rotation.X,w.Rotation.Y,w.Rotation.Z,w.Rotation.W)
            local sc=G.shell_sc or 1
            G.round:K2_SetWorldTransform(km:MakeTransform(w.Translation,wr,u.vector(sc,sc,sc)),false,{},true)
        else
            G.round:K2_SetWorldLocationAndRotation(u.vector(at.X,at.Y,at.Z),rot,false,{},true)
            G.round:SetWorldScale3D(u.vector(s[1],s[2],s[3]))
        end
        G.round:SetVisibility(true,false)
        if not G.round_grip then G.round_grip=true;pcall(function() if type(SHARED.afvrLeftGrip)=="function" then SHARED.afvrLeftGrip(true) end end) end
    end)
end

local FR=FL.new({now=os.clock,reload=reload,can_reload=can_reload,haptic=haptic,log=log,
    took=function(kind) round_make(kind) end,
    put_in=function() round_drop() end,
    opened=function(kind)
        local info=valid(G.proxy) and find_bones(G.proxy,kind) or nil
        if info and info.bone then
            G.open_bone=info.bone
            local ok,o=pcall(open_target,info,kind)
            G.open_pose=ok and o or nil
        end
    end,
    closed=function() restore_open();round_drop() end})
SHARED.afvrFlickReload=FR

-- ---- per frame -----------------------------------------------------------------------
local function at_shoulder()
    vr.get_pose(vr.get_hmd_index(),G.hvec,G.hquat)
    vr.get_pose(vr.get_left_controller_index(),G.vec,G.quat)
    local f=rotate(G.hquat,{x=0,y=0,z=-1})
    local n=math.sqrt(f.x*f.x+f.z*f.z);if n<0.05 then return false end
    local fx,fz=f.x/n,f.z/n
    local rx,ry,rz=G.vec.x-G.hvec.x,G.vec.y-G.hvec.y,G.vec.z-G.hvec.z
    local ahead=rx*fx+rz*fz
    local side=rx*(-fz)+rz*fx
    local below=-ry
    return side<=-0.06 and side>=-0.50 and below>=-0.15 and below<=0.45 and ahead<=0.15 and ahead>=-0.40
end
local function palm_to_gun_cm()
    local h=nil
    pcall(function() h=package.loaded["libs/hands"].getHandComponent(LEFT,"Arms") end)
    if not valid(h) or not valid(G.proxy) then return nil end
    local p,g=nil,nil
    pcall(function() p=xyz(h:GetSocketLocation(fname("l_hand"))) end)
    -- V167: anywhere along the back half of the gun (grip to the middle of the barrel)
    pcall(function()
        local o=xyz(G.proxy:K2_GetComponentLocation())
        local m=xyz(G.proxy:GetSocketLocation(fname("Muzzle")))
        local ax,ay,az=(m.X-o.X)*0.55,(m.Y-o.Y)*0.55,(m.Z-o.Z)*0.55
        local L2=ax*ax+ay*ay+az*az
        local k=0
        if L2>1e-3 then k=math.max(0,math.min(1,((p.X-o.X)*ax+(p.Y-o.Y)*ay+(p.Z-o.Z)*az)/L2)) end
        g={X=o.X+ax*k,Y=o.Y+ay*k,Z=o.Z+az*k}
    end)
    if not p or not g then return nil end
    return math.sqrt((p.X-g.X)^2+(p.Y-g.Y)^2+(p.Z-g.Z)^2)
end

local tick
callbacks.on_pre_engine_tick(function()
    local ok,e=pcall(tick)
    if not ok and (G.tick_errs or 0)<5 then G.tick_errs=(G.tick_errs or 0)+1;log("error: "..tostring(e)) end
end)
tick=function()
    if type(SHARED.afvrGunSoundTick)=="function" then SHARED.afvrGunSoundTick() end -- V250: spread-out sound loading
    if SHARED.afvr_flick_reload==false then if FR.state~="closed" then FR:reset("switched off") end;G.kind=nil;return end
    -- cheap check first: only revolvers and break-open guns do anything here
    local ok,proxy,asset,source,pawn,category=false,nil,nil,nil,nil,nil
    if type(SHARED.getHeldTrackingContext)=="function" then ok,proxy,asset,source,pawn,category=pcall(SHARED.getHeldTrackingContext) end
    local kind=nil
    if ok and category=="ranged" and SHARED.afvr_menu_open~=true then
        local key=tostring(asset)
        if key~=G.kind_key then G.kind_key=key;G.kind_of=FL.kind(asset) end
        kind=G.kind_of
        if kind and not valid(proxy) then kind=nil end
    end
    if kind==nil then
        if G.kind then FR:set_kind(nil);G.kind=nil;G.proxy=nil end
        return
    end
    if proxy~=G.proxy or kind~=G.kind then
        G.proxy,G.asset,G.pawn,G.kind=proxy,asset,pawn,kind
        FR:set_kind(kind)
        -- V172: the scrapshot needs a firmer snap ("opens too easy")
        local la=tostring(asset):lower()
        if la:find("makeshift",1,true) or la:find("scrap",1,true) then FR.breach_deg,FR.thrust=55,0.22 else FR.breach_deg,FR.thrust=nil,nil end
        local okb,info=pcall(find_bones,proxy,kind)
        G.open_bone_name=okb and info and info.bone or nil;G.open_fn=nil;G.rest_q=nil
        -- the game's gun is never drawn; it must keep animating to be learned from
        G.source=source
    end
    G.vec=G.vec or UEVR_Vector3f.new();G.quat=G.quat or UEVR_Quaternionf.new()
    G.hvec=G.hvec or UEVR_Vector3f.new();G.hquat=G.hquat or UEVR_Quaternionf.new()
    vr.get_pose(vr.get_right_controller_index(),G.vec,G.quat)
    local q={x=G.quat.x,y=G.quat.y,z=G.quat.z,w=G.quat.w}
    local pose={fwd=rotate(q,{x=0,y=0,z=-1}),up=rotate(q,{x=0,y=1,z=0}),pos={x=G.vec.x,y=G.vec.y,z=G.vec.z}}
    local f={trigger=G.rt}
    if FR.state=="open" then
        -- V175: the LEFT TRIGGER takes rounds (not the grip / bumper)
        f.grip=G.lt
        if not f.grip and type(SHARED.afvrLeftTrigger)=="function" then local ok,v=pcall(SHARED.afvrLeftTrigger);f.grip=ok and v==true end
        f.at_shoulder=at_shoulder()
        f.palm_cm=palm_to_gun_cm()
    end
    local okf,e=pcall(FR.frame,FR,pose,f)
    if not okf and (G.errs or 0)<5 then G.errs=(G.errs or 0)+1;log("error: "..tostring(e)) end
    if FR.state=="open" then apply_open() end
    -- V170: no learning from the game's gun (it read 180 degrees and opened guns sideways)
    if valid(source) then G.source=source end
    if G.round_on then if FR.state~="open" then round_drop() else round_frame() end end
    -- a different gun: the shell copy belongs to the old one
    if G.round_is_copy and valid(G.round) and G.round_mesh~="gun:"..tostring(G.asset) then round_drop() end
    -- V165: how big the moves were (for tuning), now and then
    local t=os.clock()
    if t>=(G.peak_at or 0) then
        G.peak_at=t+3
        if ((FR.peak_deg or 0)>=15 or (FR.peak_push or 0)>=0.05 or (FR.peak_roll or 0)>=15) and (G.peak_logs or 0)<25 then
            G.peak_logs=(G.peak_logs or 0)+1
            if G.kind=="revolver" then
                log(string.format("FLICK RELOAD moves | revolver | biggest roll %.0f deg (needs %d) | state=%s",FR.peak_roll or 0,FL.ROLL_DEG,FR.state))
            else
                log(string.format("FLICK RELOAD moves | %s | biggest turn %.0f deg (needs %d) | biggest push %.0f cm (needs %.0f) | state=%s",
                    tostring(G.kind),FR.peak_deg or 0,FL.BREACH_DEG,(FR.peak_push or 0)*100,FL.THRUST_M*100,FR.state))
            end
        end
        FR.peak_deg,FR.peak_push,FR.peak_roll=0,0,0
    end
end

-- pose copies (shots, the game's reload) put the gun's bones back: open again
local prev_after=SHARED.afterWeaponPoseCopy
SHARED.afterWeaponPoseCopy=function(...)
    if type(prev_after)=="function" then pcall(prev_after,...) end
    if FR.state=="open" then pcall(apply_open) end
end

callbacks.on_xinput_get_state(function(_,pad,state)
    if not state or not state.Gamepad then return end
    local gp=state.Gamepad
    if _G.AbioticFactorVR_V38 and _G.AbioticFactorVR_V38.afvr_in_vehicle==true then G.rt=false;G.lt=false;return end -- V256: vehicle
    G.rt=(tonumber(gp.bRightTrigger) or 0)>=100
    G.lt=(tonumber(gp.bLeftTrigger) or 0)>=128
    -- while open the gun does not fire (the trigger shuts it instead)
    if FR.state=="open" then gp.bRightTrigger=0 end
    if G.press_x>0 then G.press_x=G.press_x-1;gp.wButtons=gp.wButtons|X_BUTTON end
end)

callbacks.on_script_reset(function()
    pcall(restore_open)
    if valid(G.round) then pcall(function() u.detachAndDestroyComponent(G.round,true,true) end) end
    SHARED.afterWeaponPoseCopy=prev_after
end)
log("V164 ready | revolver: snap it inward to open, rounds over your left shoulder, snap back | scrapshot / pipe / lode pistol: snap it forward to open, shell over your left shoulder, snap back up")
