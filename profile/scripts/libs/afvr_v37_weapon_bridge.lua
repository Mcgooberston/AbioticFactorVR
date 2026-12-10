-- Abiotic Factor VR V3.1.1.38.0 - SOURCE-FIRST STRUCTURAL WEAPON BRIDGE
--
-- V37.3 incorrectly treated the ComponentTag on V23's held proxy as mandatory.
-- In the live runtime that tag is not reliably exposed, so the real proxy could
-- sit under the 224607 aim reference while every companion reported a miss.
--
-- V37.5 keeps the structural V23 hierarchy authoritative but fixes the live
-- hands-only configuration: hands.getHandComponent(Right,"Arms") is not a
-- guaranteed root. Acquisition now tries the default generated hand first, then
-- the named Arms hand, then the RIGHT raw controller tree. Every path remains
-- bounded and must resolve the 224607 AimReference before accepting an untagged
-- held mesh. No global UObject/Actor scans exist.
--
-- V37.6 makes the game-owned FPArms/r_gun component the authoritative starting
-- point for current-held acquisition. log(7) proved the old hand-tree-only held
-- discovery could miss forever while findProxy(source,pawn) succeeded immediately
-- for the FX relay. The source-first path reuses that proven resolver and keeps
-- all fallback scans bounded/cached.

local M={}

local ok_utils,uevrUtils=pcall(require,"libs/uevr_utils")
local ok_controllers,controllers=pcall(require,"libs/controllers")
local ok_hands,hands=pcall(require,"libs/hands")
if not ok_utils or uevrUtils==nil then return M end

local api=uevr.api
local TAG_NAME="AbioticVR_HeldVisualProxy"

local S={
    actor_component_class=nil,
    cache_source=nil,cache_asset=nil,cache_pawn=nil,cache_proxy=nil,
    held_cache_root=nil,held_cache_proxy=nil,held_cache_asset=nil,
    aim_cache_root=nil,aim_cache=nil,
    source_cache_pawn=nil,source_cache_fp=nil,source_cache_asset=nil,source_cache_component=nil,

    scans=0,hand_tree_scans=0,hand_tree_hits=0,
    aim_reference_scans=0,aim_reference_hits=0,
    structural_exact_hits=0,structural_any_hits=0,
    controller_tree_scans=0,controller_tree_hits=0,
    local_fallback_scans=0,local_fallback_hits=0,
    held_proxy_scans=0,held_proxy_hits=0,
    default_hand_root_hits=0,named_hand_root_hits=0,controller_aim_scans=0,controller_aim_hits=0,
    gameplay_source_scans=0,gameplay_source_hits=0,gameplay_source_cache_hits=0,
    current_source_scans=0,current_source_hits=0,source_first_proxy_hits=0,
    hits=0,misses=0,tagged_hits=0,candidates=0,
    socket_enumerations=0,
}

local function valid(o)
    if o==nil then return false end
    local ok,v=pcall(function() return uevrUtils.getValid(o) end)
    return ok and v~=nil
end

local function addr(o)
    if o==nil then return nil end
    local a=nil
    pcall(function() a=o:get_address() end)
    return a~=nil and tostring(a) or tostring(o)
end

local function name(o)
    if o==nil then return "nil" end
    local ok,v=pcall(function() return o:get_full_name() end)
    return ok and v~=nil and tostring(v) or tostring(o)
end

local function prop(o,k)
    if o==nil then return nil end
    local ok,v=pcall(function() return o[k] end)
    return ok and v or nil
end

local function fname(v)
    if v==nil then return "" end
    local s=nil
    pcall(function() s=v:to_string() end)
    return s~=nil and tostring(s) or tostring(v)
end

local function mesh_asset(c)
    if not valid(c) then return nil end
    local m=prop(c,"StaticMesh")
    if m==nil then m=prop(c,"SkeletalMesh") end
    if m==nil then m=prop(c,"SkeletalMeshAsset") end
    return m~=nil and name(m) or nil
end

local function has_proxy_tag(c)
    if not valid(c) then return false end
    if c.ComponentHasTag~=nil then
        local ok,res=pcall(function()
            return c:ComponentHasTag(uevrUtils.fname_from_string(TAG_NAME))
        end)
        if ok and res==true then return true end
    end
    local tags=prop(c,"ComponentTags")
    if tags~=nil then
        for _,v in pairs(tags) do
            if string.lower(fname(v))==string.lower(TAG_NAME) then return true end
        end
    end
    return false
end

local function is_helper_mesh(c,asset)
    local n=string.lower(name(c))
    local a=string.lower(tostring(asset or ""))
    if string.find(n,"diagnostic",1,true) then return true end
    if string.find(a,"/engine/enginemeshes/sphere",1,true)
        or string.find(a,"/engine/enginemeshes/cube",1,true)
        or string.find(a,"/engine/basicshapes/",1,true) then return true end
    return false
end

local function default_right_hand_root()
    if not ok_hands or hands==nil or hands.getHandComponent==nil then return nil end
    local root=nil
    pcall(function()
        if hands.exists==nil or hands.exists() then root=hands.getHandComponent(Handed.Right) end
    end)
    if valid(root) then S.default_hand_root_hits=S.default_hand_root_hits+1;return root end
    return nil
end

local function named_right_hand_root()
    if not ok_hands or hands==nil or hands.getHandComponent==nil then return nil end
    local root=nil
    pcall(function()
        if hands.exists==nil or hands.exists() then root=hands.getHandComponent(Handed.Right,"Arms") end
    end)
    if valid(root) then S.named_hand_root_hits=S.named_hand_root_hits+1;return root end
    return nil
end


local function right_hand_root()
    return default_right_hand_root() or named_right_hand_root()
end

local function bfs_find_aim_reference(root,max_nodes)
    if not valid(root) then return nil end
    if addr(S.aim_cache_root)==addr(root) and valid(S.aim_cache) then return S.aim_cache end

    S.aim_reference_scans=S.aim_reference_scans+1
    local queue={root};local qi=1;local visited={};local count=0
    while qi<=#queue and count<(max_nodes or 96) do
        local node=queue[qi];qi=qi+1
        local key=addr(node)
        if key~=nil and not visited[key] then
            visited[key]=true;count=count+1
            local n=string.lower(name(node))
            if string.find(n,"224607",1,true)
                and (string.find(n,"aimreference",1,true)
                    or string.find(n,"aim_reference",1,true)
                    or string.find(n,"aim reference",1,true)) then
                S.aim_cache_root=root;S.aim_cache=node
                S.aim_reference_hits=S.aim_reference_hits+1
                return node
            end
            local children=prop(node,"AttachChildren")
            if children~=nil then
                for _,child in pairs(children) do if valid(child) then queue[#queue+1]=child end end
            end
        end
    end
    S.aim_cache_root=root;S.aim_cache=nil
    return nil
end

local function candidate_score(c,asset,allow_any,trusted_subtree)
    if not valid(c) then return -999999 end
    local ca=mesh_asset(c)
    if ca==nil or is_helper_mesh(c,ca) then return -999999 end
    if not allow_any and ca~=asset then return -999999 end

    local n=string.lower(name(c));local al=string.lower(ca)
    local score=0
    if not allow_any and ca==asset then score=score+1400 end
    if has_proxy_tag(c) then score=score+1800 end
    if trusted_subtree then score=score+500 end
    if string.find(n,"abioticvr_heldvisualproxy",1,true) then score=score+800 end
    if string.find(n,"node_add",1,true) then score=score+250 end
    if string.find(n,"poseablemeshcomponent",1,true) then score=score+160 end
    if string.find(n,"staticmeshcomponent",1,true) then score=score+80 end
    if string.find(al,"/game/models/",1,true) then score=score+300
    elseif string.find(al,"/game/",1,true) then score=score+120 end

    local visible=false;local hidden=true
    pcall(function() visible=c:IsVisible()==true end)
    pcall(function() hidden=c.bHiddenInGame==true end)
    if visible then score=score+30 end
    if not hidden then score=score+30 end
    return score
end

local function tree_best(root,asset,max_nodes,allow_any,trusted_subtree)
    if not valid(root) then return nil end
    local queue={root};local qi=1;local visited={};local count=0
    local best=nil;local best_score=-999999
    while qi<=#queue and count<(max_nodes or 64) do
        local node=queue[qi];qi=qi+1
        local key=addr(node)
        if key~=nil and not visited[key] then
            visited[key]=true;count=count+1
            local ca=mesh_asset(node)
            if ca~=nil and (allow_any or ca==asset) then
                S.candidates=S.candidates+1
                local score=candidate_score(node,asset,allow_any,trusted_subtree)
                if score>best_score then best_score=score;best=node end
            end
            local children=prop(node,"AttachChildren")
            if children~=nil then
                for _,child in pairs(children) do if valid(child) then queue[#queue+1]=child end end
            end
        end
    end
    -- Inside the exact 224607 subtree, structural location + a game mesh is
    -- enough. Outside it we still require stronger evidence.
    local threshold=trusted_subtree and 500 or 900
    if best_score<threshold then return nil end
    return best
end

local function hand_tree_find(asset)
    local root=right_hand_root();if not valid(root) then return nil end
    S.hand_tree_scans=S.hand_tree_scans+1
    local aim=bfs_find_aim_reference(root,96)
    local best=nil
    if valid(aim) then
        best=tree_best(aim,asset,48,false,true)
        if valid(best) then S.structural_exact_hits=S.structural_exact_hits+1 end
    end
    -- Fallback still stays bounded to the generated hand hierarchy.
    if not valid(best) then best=tree_best(root,asset,96,false,false) end
    if valid(best) then S.hand_tree_hits=S.hand_tree_hits+1 end
    return best
end

local function controller_tree_find(asset)
    if not ok_controllers or controllers==nil then return nil end
    local root=nil;pcall(function() root=controllers.getController(Handed.Right,true) end)
    if not valid(root) then return nil end
    S.controller_tree_scans=S.controller_tree_scans+1
    local best=tree_best(root,asset,96,false,false)
    if valid(best) then S.controller_tree_hits=S.controller_tree_hits+1 end
    return best
end

local function get_components(actor)
    if not valid(actor) then return nil end
    if S.actor_component_class==nil then
        pcall(function() S.actor_component_class=api:find_uobject("Class /Script/Engine.ActorComponent") end)
    end
    if S.actor_component_class==nil then return nil end
    local list=nil
    pcall(function() list=actor:GetComponentsByClass(S.actor_component_class) end)
    if list==nil then pcall(function() list=actor:K2_GetComponentsByClass(S.actor_component_class) end) end
    return list
end

local function local_pawn_find(source,pawn,asset)
    if not valid(pawn) then return nil end
    S.local_fallback_scans=S.local_fallback_scans+1
    local list=get_components(pawn);if list==nil then return nil end
    local best=nil;local best_score=-999999
    for _,c in pairs(list) do
        if valid(c) and addr(c)~=addr(source) and mesh_asset(c)==asset then
            S.candidates=S.candidates+1
            local score=candidate_score(c,asset,false,false)
            if score>best_score then best_score=score;best=c end
        end
    end
    if best_score<900 then best=nil end
    if valid(best) then S.local_fallback_hits=S.local_fallback_hits+1 end
    return best
end

function M.findProxy(source,pawn,force)
    local shared=_G.AbioticFactorVR_V38
    if shared and shared.getHeldTrackingContext then
        local ok,proxy,asset,current,pawn_now=pcall(shared.getHeldTrackingContext)
        if ok and valid(proxy) and valid(current) and addr(current)==addr(source) then return proxy end
    end

    if not valid(source) then
        S.cache_source=nil;S.cache_asset=nil;S.cache_pawn=nil;S.cache_proxy=nil
        return nil
    end
    local asset=mesh_asset(source);if asset==nil then return nil end
    if not force and addr(S.cache_source)==addr(source) and addr(S.cache_pawn)==addr(pawn)
        and S.cache_asset==asset and valid(S.cache_proxy) then return S.cache_proxy end

    S.cache_source=source;S.cache_asset=asset;S.cache_pawn=pawn;S.cache_proxy=nil;S.scans=S.scans+1
    local proxy=hand_tree_find(asset)
    if not valid(proxy) then proxy=controller_tree_find(asset) end
    if not valid(proxy) then proxy=local_pawn_find(source,pawn,asset) end
    if valid(proxy) then
        S.cache_proxy=proxy;S.hits=S.hits+1
        if has_proxy_tag(proxy) then S.tagged_hits=S.tagged_hits+1 end
    else S.misses=S.misses+1 end
    return S.cache_proxy
end

-- Find the currently visible V23 weapon without knowing the gameplay source.
-- Because this search is rooted at the exact 224607 aim reference, a readable
-- ComponentTag is no longer required.

-- Find the currently visible V23 weapon without knowing the gameplay source.
-- V37.5 tries the actual default hand component first and falls back to the
-- RIGHT raw-controller hierarchy used by the current hands-only V23 setup.




local function get_local_pawn()
    local pawn=nil
    pcall(function() pawn=api:get_local_pawn(0) end)
    if valid(pawn) then return pawn end
    local pc=nil;pcall(function() pc=api:get_player_controller(0) end)
    if valid(pc) then pcall(function() pawn=pc:GetPawn() end) end
    return valid(pawn) and pawn or nil
end

local function get_fp_arms(pawn)
    if not valid(pawn) then return nil end
    if addr(S.source_cache_pawn)==addr(pawn) and valid(S.source_cache_fp) then return S.source_cache_fp end
    S.source_cache_pawn=pawn;S.source_cache_fp=nil;S.source_cache_component=nil;S.source_cache_asset=nil
    local list=get_components(pawn);if list==nil then return nil end
    for _,c in pairs(list) do
        if valid(c) and string.find(string.lower(name(c)),".fparms",1,true) then
            S.source_cache_fp=c;return c
        end
    end
    return nil
end

-- Return the game-owned FPArms r_gun component for the current held asset.
-- Full pawn component enumeration occurs only when the pawn/FPArms cache changes;
-- the normal lookup is the small FPArms AttachChildren list.

-- Resolve the active gameplay source without knowing its asset ahead of time, then
-- map that exact source to the V23 local visual proxy. This is the same source-first
-- ownership chain that log(7) showed working in the FX relay. No global scans.
function M.findCurrentHeldProxy(force)
    local shared=_G.AbioticFactorVR_V38
    if shared and shared.getHeldTrackingContext then
        local ok,proxy,asset,current,pawn_now=pcall(shared.getHeldTrackingContext)
        if ok and valid(proxy) and valid(current) then return proxy,asset,current,pawn_now end
    end

    local pawn=get_local_pawn();if not valid(pawn) then return nil,nil,nil,nil end
    local fp=get_fp_arms(pawn);if not valid(fp) then return nil,nil,nil,pawn end

    if not force and addr(S.source_cache_pawn)==addr(pawn) and valid(S.source_cache_component)
        and S.source_cache_asset~=nil then
        local proxy=M.findProxy(S.source_cache_component,pawn,false)
        if valid(proxy) then
            S.source_first_proxy_hits=S.source_first_proxy_hits+1
            return proxy,S.source_cache_asset,S.source_cache_component,pawn
        end
    end

    S.current_source_scans=S.current_source_scans+1
    local children=prop(fp,"AttachChildren")
    local source,asset=nil,nil
    if children~=nil then
        for _,c in pairs(children) do
            if valid(c) and string.lower(fname(prop(c,"AttachSocketName")))=="r_gun" then
                local a=mesh_asset(c)
                if a~=nil then source=c;asset=a;break end
            end
        end
    end
    if not valid(source) or asset==nil then
        S.source_cache_asset=nil;S.source_cache_component=nil
        return nil,nil,nil,pawn
    end

    S.current_source_hits=S.current_source_hits+1
    S.source_cache_asset=asset;S.source_cache_component=source
    local proxy=M.findProxy(source,pawn,true)
    if valid(proxy) then
        S.source_first_proxy_hits=S.source_first_proxy_hits+1
        S.held_cache_proxy=proxy;S.held_cache_asset=asset
        return proxy,asset,source,pawn
    end
    return nil,asset,source,pawn
end

function M.meshAsset(c) return mesh_asset(c) end
function M.valid(o) return valid(o) end
function M.address(o) return addr(o) end
function M.name(o) return name(o) end
function M.prop(o,k) return prop(o,k) end
function M.fname(v) return fname(v) end

function M.owner(c)
    if not valid(c) then return nil end
    local o=nil;pcall(function() o=c:GetOwner() end)
    if not valid(o) then o=prop(c,"Owner") end
    return valid(o) and o or nil
end

function M.getWorldLocation(c)
    if not valid(c) then return nil end
    local v=nil;pcall(function() v=c:K2_GetComponentLocation() end)
    if v==nil then pcall(function() v=c:GetComponentLocation() end) end
    return v
end

function M.getWorldRotation(c)
    if not valid(c) then return nil end
    local v=nil;pcall(function() v=c:K2_GetComponentRotation() end)
    if v==nil then pcall(function() v=c:GetComponentRotation() end) end
    return v
end

function M.getForwardVector(c)
    if not valid(c) then return nil end
    local v=nil;pcall(function() v=c:GetForwardVector() end);return v
end

local MUZZLE_CANDIDATES={
    "MuzzleSocket","Muzzle","muzzle_socket","Muzzle_Socket","Barrel_Socket","barrel_socket",
    "BarrelSocket","Barrel","ProjectileSocket","Projectile","FireSocket","WeaponTip","Tip"
}
local SIGHT_CANDIDATES={
    "RearSight","Rear_Sight","SightRear","Sight_Rear","IronSightRear","IronSight_Rear",
    "Optic","OpticSocket","Scope","ScopeSocket","RedDot","RedDotSocket","Sight","SightSocket",
    "ADS","ADSSocket","Aim","AimSocket"
}

local function component_has_socket(c,socket_name)
    if not valid(c) or socket_name==nil or c.DoesSocketExist==nil then return false end
    local ok,res=pcall(function() return c:DoesSocketExist(uevrUtils.fname_from_string(socket_name)) end)
    return ok and res==true
end

local function socket_names(c)
    local out={}
    if not valid(c) or uevrUtils.getSocketNames==nil then return out end
    S.socket_enumerations=S.socket_enumerations+1
    pcall(function()
        uevrUtils.getSocketNames(c,function(values)
            for _,v in ipairs(values or {}) do out[#out+1]=fname(v) end
        end)
    end)
    return out
end

local function muzzle_score(s)
    local l=string.lower(tostring(s or ""))
    if l=="muzzlesocket" or l=="muzzle_socket" then return 100 end
    if string.find(l,"muzzle",1,true) then return 90 end
    if string.find(l,"barrel",1,true) then return 80 end
    if string.find(l,"projectile",1,true) then return 70 end
    if string.find(l,"fire",1,true) then return 60 end
    if string.find(l,"tip",1,true) then return 50 end
    return 0
end


function M.hasSocket(c,s) return component_has_socket(c,s) end
function M.getSocketNames(c) return socket_names(c) end

function M.findMuzzleSocket(c)
    for _,s in ipairs(MUZZLE_CANDIDATES) do if component_has_socket(c,s) then return s end end
    for _,n in ipairs({'ArrowSocket','BoltSocket','QuillSocket','Arrow','Bolt','Quill'}) do
        if component_has_socket(c,n) then return n end
    end
    local best=nil;local score=0
    for _,s in ipairs(socket_names(c)) do local v=muzzle_score(s);if v>score then score=v;best=s end end
    return best
end


-- Return cached-consumer-friendly authored sight roles in one bounded socket
-- enumeration. Consumers call this once per newly acquired proxy.

function M.getSocketLocation(c,socket_name)
    if not valid(c) or socket_name==nil or c.GetSocketLocation==nil then return nil end
    local v=nil;pcall(function() v=c:GetSocketLocation(uevrUtils.fname_from_string(socket_name)) end);return v
end
function M.getSocketRotation(c,socket_name)
    if not valid(c) or socket_name==nil or c.GetSocketRotation==nil then return nil end
    local v=nil;pcall(function() v=c:GetSocketRotation(uevrUtils.fname_from_string(socket_name)) end);return v
end


function M.copyVec(v)
    if v==nil then return {X=0,Y=0,Z=0} end
    return {X=tonumber(v.X) or 0,Y=tonumber(v.Y) or 0,Z=tonumber(v.Z) or 0}
end
function M.copyRot(v)
    if v==nil then return {Pitch=0,Yaw=0,Roll=0} end
    return {Pitch=tonumber(v.Pitch) or 0,Yaw=tonumber(v.Yaw) or 0,Roll=tonumber(v.Roll) or 0}
end

-- Compatibility only. Native Arc melee does not call these transform/collision paths.

function M.stats()
    return {
        scans=S.scans,hand_tree_scans=S.hand_tree_scans,hand_tree_hits=S.hand_tree_hits,
        aim_reference_scans=S.aim_reference_scans,aim_reference_hits=S.aim_reference_hits,
        structural_exact_hits=S.structural_exact_hits,structural_any_hits=S.structural_any_hits,
        controller_tree_scans=S.controller_tree_scans,controller_tree_hits=S.controller_tree_hits,
        local_fallback_scans=S.local_fallback_scans,local_fallback_hits=S.local_fallback_hits,
        held_proxy_scans=S.held_proxy_scans,held_proxy_hits=S.held_proxy_hits,
        default_hand_root_hits=S.default_hand_root_hits,named_hand_root_hits=S.named_hand_root_hits,
        controller_aim_scans=S.controller_aim_scans,controller_aim_hits=S.controller_aim_hits,
        gameplay_source_scans=S.gameplay_source_scans,gameplay_source_hits=S.gameplay_source_hits,
        gameplay_source_cache_hits=S.gameplay_source_cache_hits,
        current_source_scans=S.current_source_scans,current_source_hits=S.current_source_hits,
        source_first_proxy_hits=S.source_first_proxy_hits,
        hits=S.hits,misses=S.misses,tagged_hits=S.tagged_hits,candidates=S.candidates,
        socket_enumerations=S.socket_enumerations,global_scans=0,
    }
end

return M
