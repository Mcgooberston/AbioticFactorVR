if not pcall(require,"libs/abiotic_build") or type(rawget(_G,"AFVR_LOG_INFO"))~="function" then rawset(_G,"AFVR_LOG_INFO",function(s) uevr.params.functions.log_info(s) end) end -- V344: one log for every script (libs/abiotic_build.lua)
-- Abiotic Factor VR V203: take hold of items lying around with your RIGHT hand.
-- (Taken out in V209, brought back in V331 at the player's request: "Take what you can build
-- our own". Off: _G.AbioticFactorVR_V38.afvr_hand_grab=false.)
--
--   Reach your right hand to an item (a small tick when it can be taken), squeeze
--   and HOLD the RIGHT grip: it is in your hand, exactly where you took hold of
--   it, and turns with your wrist. Let go: it drops; let go while your hand is
--   moving: it is thrown. Let go with your hand over a shoulder: it goes into
--   your backpack (the game's own pick-up).
--
-- What is real and what is not:
--   * In your own game (single player, or you are the host) the REAL item is put
--     where your hand let go of it, with your hand's speed, and the game's own
--     physics takes it from there. Nothing is created or deleted: it is the same
--     item the whole time, so nothing can be duplicated.
--   * While it is in your hand you see OUR copy of its model on our VR hand; the
--     real item waits where it lay, hidden for you only. (The game's own physics
--     and other players do not see it move until you let go.)
--   * In somebody else's game (you joined as a guest) the host owns every item
--     and only the host can move one. There you can pick an item up, look at it
--     and put it in your backpack, but letting go puts it back where it lay.
--   * Items from your inventory / hotbar are NOT touched by this: the game holds
--     those, as before. The LEFT grip (hotbar wheel) is not used here.
-- Numbers: libs/abiotic_hand_grab.lua
local TAG="[AbioticFactorVR-V203-HandGrab] "
local function log(m)
    local s=TAG..tostring(m)
    local ok=pcall(function() AFVR_LOG_INFO(s) end)
    if not ok then print(s) end
end
local ok_u,u=pcall(require,"libs/uevr_utils")
local ok_h,HL=pcall(require,"libs/abiotic_hand_grab")
if not ok_u or not ok_h then log("unavailable");return end
local api=uevr.api
local callbacks=uevr.sdk.callbacks
local vr=uevr.params.vr
local SHARED=_G.AbioticFactorVR_V38
if type(SHARED)~="table" then SHARED={};_G.AbioticFactorVR_V38=SHARED end
if SHARED.afvr_hand_grab==nil then SHARED.afvr_hand_grab=true end
local RIGHT=(Handed and Handed.Right) or 1
local RB=0x0200
local X_BUTTON=0x4000
local ITEM_CLASS="BlueprintGeneratedClass /Game/Blueprints/Items/Abiotic_Item_ParentBP.Abiotic_Item_ParentBP_C"

local function valid(o) local ok,v=pcall(function() return u.getValid(o) end);return ok and v~=nil end
local function peek(o,k) local ok,v=pcall(function() return o[k] end);if ok then return v end;return nil end
local function addr(o) if o==nil then return nil end local ok,a=pcall(function() return o:get_address() end);return ok and a or nil end
local function xyz(v) if v==nil then return nil end return {X=tonumber(v.X) or 0,Y=tonumber(v.Y) or 0,Z=tonumber(v.Z) or 0} end
local function buzz(dur,freq,amp,delay) pcall(function() u.triggerHapticVibration(RIGHT,delay or 0,dur,freq,amp) end) end
local fnames={}
local function fname(s) local n=fnames[s];if not n then n=u.fname_from_string(s);fnames[s]=n end;return n end
local function class_name(o) local n="?";pcall(function() n=o:get_class():get_fname():to_string() end);return n end

local G={rb=false,rb_was=false,cand=nil,hold=nil,check=nil,press_x=0,next_probe=0,item_class=nil,is_item={},is_item_n=0,
    report=0,grabs=0,drops=0,throws=0,stowed=0,guest_back=0,lost=0,errs=0,touch_logs={},touch_n=0,grab_logs=0,
    vec=nil,quat=nil,hvec=nil,hquat=nil,ksys=nil,hit=nil}

local function is_item(a)
    local k=addr(a);if not k then return false end
    local known=G.is_item[k]
    if known==nil then
        if G.item_class==nil then G.item_class=u.get_class(ITEM_CLASS) or false end
        known=false
        if G.item_class then pcall(function() known=a:is_a(G.item_class)==true end) end
        G.is_item[k]=known;G.is_item_n=G.is_item_n+1
        if G.is_item_n>400 then G.is_item={};G.is_item_n=0 end
    end
    return known
end
local function item_mesh(item)
    local best=nil
    pcall(function()
        local cls=u.get_class("Class /Script/Engine.StaticMeshComponent")
        for _,c in ipairs(item:K2_GetComponentsByClass(cls) or {}) do
            if valid(c) and c.StaticMesh and c:IsVisible() then best=c;break end
        end
    end)
    return best
end
local function mesh_radius(mesh)
    local r=0
    pcall(function()
        local b=mesh.StaticMesh:GetBounds();local s=mesh:K2_GetComponentScale()
        r=(tonumber(b.SphereRadius) or 0)*math.max(math.abs(s.X),math.abs(s.Y),math.abs(s.Z))
    end)
    return r
end
-- our VR right hand (palm): where it is and how it is turned
local function palm_pose()
    local tr=nil
    pcall(function() tr=SHARED.afvrRightPalm and SHARED.afvrRightPalm() end)
    if tr==nil then return nil end
    local p=nil
    pcall(function() p={T=xyz(tr.Translation),Q={X=tr.Rotation.X,Y=tr.Rotation.Y,Z=tr.Rotation.Z,W=tr.Rotation.W}} end)
    if not p or not p.T then return nil end
    return p
end
local function hit_actor(h)
    local a=nil
    pcall(function() if h.HitObjectHandle~=nil and h.HitObjectHandle.ReferenceObject~=nil then a=h.HitObjectHandle.ReferenceObject end end)
    if not valid(a) then pcall(function() a=h.Actor;if a and a.Get then a=a:Get() end end) end
    if not valid(a) then pcall(function() local c=h.Component;if c and c.Get then c=c:Get() end;a=c and c:GetOwner() end) end
    return valid(a) and a or nil
end
local function usable(item,pawn)
    if not valid(item) or not is_item(item) then return false end
    if addr(item)==addr(peek(pawn,"ItemInHand_BP")) then return false end   -- inventory items stay with the game
    if peek(item,"bHidden")==true then return false end
    return true
end
local function candidate(item,palm,how,impact)
    local mesh=item_mesh(item)
    if not mesh then return nil end
    local centre=nil;pcall(function() centre=xyz(mesh:K2_GetComponentLocation()) end)
    if not centre then return nil end
    local radius=mesh_radius(mesh)
    if radius>120 then return nil end
    if how=="pointed" and not HL.in_reach(palm.T,centre,radius) then return nil end
    return {item=item,mesh=mesh,centre=centre,radius=radius,how=how,impact=impact,key=addr(item)}
end
-- what can the hand take right now? (1) the item the game already has under your
-- hand, if the palm is at it; (2) whatever the palm itself is touching.
local function probe(pawn,palm)
    local a=peek(pawn,"BestInteractable_InteractA")
    if usable(a,pawn) then
        local c=candidate(a,palm,"pointed")
        if c then return c end
    end
    G.ksys=G.ksys or u.find_default_instance("Class /Script/Engine.KismetSystemLibrary")
    G.hit=G.hit or u.get_reuseable_struct_object("ScriptStruct /Script/Engine.HitResult")
    if not G.ksys or not G.hit then return nil end
    local from=u.vector(palm.T.X,palm.T.Y,palm.T.Z+1)
    local to=u.vector(palm.T.X,palm.T.Y,palm.T.Z-1)
    local color={R=0,G=0,B=0,A=0}
    local ignore={}
    for _=1,3 do
        local found,actor,impact=false,nil,nil
        pcall(function()
            found=G.ksys:SphereTraceSingle(pawn,from,to,8.0,0,false,ignore,0,G.hit,true,color,color,0.0)==true
            if found then actor=hit_actor(G.hit);impact=xyz(G.hit.ImpactPoint) end
        end)
        if not found or not actor then return nil end
        if usable(actor,pawn) then return candidate(actor,palm,"touched",impact) end
        local cn=class_name(actor)
        if not G.touch_logs[cn] and G.touch_n<12 then G.touch_logs[cn]=true;G.touch_n=G.touch_n+1;log("hand touches (not an item to take) | "..cn) end
        ignore[#ignore+1]=actor
    end
    return nil
end

local function show_again(list) for _,m in ipairs(list or {}) do if valid(m) then pcall(function() m:SetVisibility(true,false) end) end end end
local function drop_copy(h)
    if h and valid(h.copy) then pcall(function() h.copy:SetVisibility(false,false) end);pcall(function() u.detachAndDestroyComponent(h.copy,true,true) end) end
    if h then h.copy=nil end
end
local function end_hold(why,keep_hidden)
    local h=G.hold;G.hold=nil;SHARED.afvr_hand_grab_holding=false
    if not h then return nil end
    drop_copy(h)
    if not keep_hidden then show_again(h.hidden) end
    return h
end
local function take(c,pawn,palm,t)
    local item_pose=nil
    pcall(function()
        local w=c.mesh:K2_GetComponentToWorld()
        item_pose={T=xyz(w.Translation),Q={X=w.Rotation.X,Y=w.Rotation.Y,Z=w.Rotation.Z,W=w.Rotation.W}}
    end)
    if not item_pose or not item_pose.T then return false end
    local h={item=c.item,mesh=c.mesh,pawn=pawn,t0=t,hidden={},hist={},origin=item_pose.T,radius=c.radius}
    pcall(function()
        local copy=u.createStaticMeshComponent(c.mesh.StaticMesh,{visible=false,collisionEnabled=false,tag="AbioticVR_V203_InHand"})
        if valid(copy) then
            pcall(function() u.copyMaterials(c.mesh,copy,false) end)
            pcall(function() copy:SetCollisionEnabled(0,false);copy:SetCastShadow(false) end)
            copy:K2_SetWorldLocationAndRotation(c.mesh:K2_GetComponentLocation(),c.mesh:K2_GetComponentRotation(),false,{},true)
            copy:SetWorldScale3D(c.mesh:K2_GetComponentScale())
            copy:SetVisibility(true,false)
            h.copy=copy
        end
    end)
    if not valid(h.copy) then log("could not show "..class_name(c.item).." in the hand: left where it is");return false end
    h.rel0=HL.relative(palm,item_pose)
    -- the point of the item you took hold of, as the hand sees it: it comes to the palm
    local at=c.impact
    if not at then
        local dx,dy,dz=c.centre.X-palm.T.X,c.centre.Y-palm.T.Y,c.centre.Z-palm.T.Z
        local dist=math.sqrt(dx*dx+dy*dy+dz*dz)
        if dist>c.radius and dist>0.5 then local k=(dist-c.radius)/dist;at={X=palm.T.X+dx*k,Y=palm.T.Y+dy*k,Z=palm.T.Z+dz*k} end
    end
    if at then
        local v={X=at.X-palm.T.X,Y=at.Y-palm.T.Y,Z=at.Z-palm.T.Z}
        local n=math.sqrt(v.X*v.X+v.Y*v.Y+v.Z*v.Z)
        if n>0.5 and n<=HL.REACH+12 then h.touch=HL.qrot(HL.qconj(palm.Q),v) end
    end
    pcall(function()
        local cls=u.get_class("Class /Script/Engine.MeshComponent")
        for _,m in ipairs(c.item:K2_GetComponentsByClass(cls) or {}) do
            if valid(m) and m:IsVisible() then m:SetVisibility(false,false);h.hidden[#h.hidden+1]=m end
        end
    end)
    h.authority=false
    pcall(function() h.authority=pawn:HasAuthority()==true end)
    G.hold=h;G.cand=nil;SHARED.afvr_hand_grab_holding=true
    G.grabs=G.grabs+1
    buzz(0.05,160,0.6)
    if G.grab_logs<25 then G.grab_logs=G.grab_logs+1
        log(string.format("took hold | %s | found_by=%s | size_cm=%.0f | your_game=%s",class_name(c.item),c.how,c.radius*2,tostring(h.authority))) end
    return true
end
-- your own game: the real item goes where the hand let go, with the hand's speed
local function place_real(h,w,vel)
    local how="moved"
    local rot=nil
    pcall(function() local r=u.rotatorFromQuat(w.Q.X,w.Q.Y,w.Q.Z,w.Q.W);rot=u.rotator(r.Pitch,r.Yaw,r.Roll) end)
    local root=nil;pcall(function() root=h.item.RootComponent end)
    local ok=pcall(function()
        if valid(root) and addr(root)~=addr(h.mesh) then
            local ml=xyz(h.mesh:K2_GetComponentLocation());local al=xyz(h.item:K2_GetActorLocation())
            h.item:K2_SetActorLocation(u.vector(al.X+w.T.X-ml.X,al.Y+w.T.Y-ml.Y,al.Z+w.T.Z-ml.Z),false,{},true)
            how="moved (model is not the item's root: its turn is kept)"
        elseif rot then
            h.item:K2_SetActorLocationAndRotation(u.vector(w.T.X,w.T.Y,w.T.Z),rot,false,{},true)
        else
            h.item:K2_SetActorLocation(u.vector(w.T.X,w.T.Y,w.T.Z),false,{},true)
        end
    end)
    if not ok then return false,"the game refused the move" end
    local physics="none"
    for _,prim in ipairs({root,h.mesh}) do
        if valid(prim) and prim.SetPhysicsLinearVelocity~=nil then
            local sim=false
            pcall(function() sim=prim:IsSimulatingPhysics(fname("None"))==true end)
            if sim then physics="on" else
                pcall(function() prim:SetSimulatePhysics(true) end)
                pcall(function() sim=prim:IsSimulatingPhysics(fname("None"))==true end)
                if sim then physics="switched on" end
            end
            if sim then
                pcall(function() prim:SetPhysicsLinearVelocity(u.vector(vel.X,vel.Y,vel.Z),false,fname("None")) end)
                pcall(function() prim:WakeAllRigidBodies() end)
                break
            end
        end
    end
    return true,how.." | physics="..physics
end
local function pick_up(h)
    local comp=h.mesh;if not valid(comp) then pcall(function() comp=h.item.RootComponent end) end
    pcall(function()
        h.pawn.BestInteractable_InteractA=h.item
        h.pawn.BestInteractableComponent=comp
        h.pawn:Local_TryInteraction(false,true)
    end)
    G.check={item=h.item,pawn=h.pawn,comp=comp,hidden=h.hidden,t=os.clock(),stage=1}
end
local function picked(item,pawn)
    if not valid(item) then return true end
    if addr(item)==addr(peek(pawn,"ItemInHand_BP")) then return true end
    if peek(item,"bHidden")==true then return true end
    local own=nil;pcall(function() own=item:GetOwner() end)
    return own~=nil and addr(own)==addr(pawn)
end
local function check_frame(t)
    local c=G.check
    if not c then return end
    if picked(c.item,c.pawn) then G.check=nil;G.stowed=G.stowed+1;buzz(0.05,120,0.8);return end
    if c.stage==1 and t-c.t>=0.15 then c.stage=2;c.t=t;G.press_x=4;return end
    if c.stage==2 then
        pcall(function() c.pawn.BestInteractable_InteractA=c.item;c.pawn.BestInteractableComponent=c.comp end)
        if t-c.t>=0.9 then
            G.check=nil
            show_again(c.hidden)
            buzz(0.03,300,0.3);buzz(0.03,300,0.3,0.09)
            log("backpack: the game did not take it (it is where it was put)")
        end
    end
end
local function over_shoulder()
    local yes=false
    pcall(function()
        G.vec=G.vec or UEVR_Vector3f.new();G.quat=G.quat or UEVR_Quaternionf.new()
        G.hvec=G.hvec or UEVR_Vector3f.new();G.hquat=G.hquat or UEVR_Quaternionf.new()
        vr.get_pose(vr.get_right_controller_index(),G.vec,G.quat)
        vr.get_pose(vr.get_hmd_index(),G.hvec,G.hquat)
        local q=G.hquat
        -- the headset's forward (-z) turned by its rotation
        local fx=-2*(q.x*q.z+q.w*q.y);local fz=-(1-2*(q.x*q.x+q.y*q.y))
        yes=HL.over_shoulder({x=G.vec.x,y=G.vec.y,z=G.vec.z},{x=G.hvec.x,y=G.hvec.y,z=G.hvec.z},{x=fx,y=0,z=fz})
    end)
    return yes
end
local function let_go(t)
    local h=G.hold
    if not h then return end
    local w=h.world
    local vel,speed=HL.throw_velocity(h.hist,t)
    local stow=over_shoulder()
    if not valid(h.item) then end_hold("gone");return end
    if stow then
        local moved="-"
        if h.authority and w then local ok,how=place_real(h,w,{X=0,Y=0,Z=0});moved=tostring(ok).." "..tostring(how) end
        end_hold("backpack",true)
        pick_up(h)
        log("let go over the shoulder -> backpack | "..class_name(h.item).." | brought_to_hand="..moved)
        return
    end
    if h.authority and w then
        local ok,how=place_real(h,w,vel)
        end_hold("released")
        if speed>0 then G.throws=G.throws+1;buzz(0.03,140,0.5) else G.drops=G.drops+1 end
        if G.drops+G.throws<=25 then log(string.format("%s | %s | speed_cm_s=%.0f | %s",speed>0 and "thrown" or "dropped",class_name(h.item),speed,tostring(how))) end
        if not ok then buzz(0.03,300,0.3);buzz(0.03,300,0.3,0.09) end
        return
    end
    -- V331: a guest in somebody else's game. Only the host can move an item - so the host is
    -- ASKED to (through the mod's own player-to-player messages; the host needs V331 too):
    -- "the item lying at <here> goes to <there>, turned <so>, with <this speed>". The real item
    -- stays hidden here for a moment so it is not seen back at its old place first.
    if w and SHARED.afvr_vr_share~=false and SHARED.afvr_hand_grab_relay~=false then
        local from=nil
        pcall(function() from=xyz(h.mesh:K2_GetComponentLocation()) end)
        if from then
            local msg=string.format("AFVRM %d %d %d %d %d %d %d %d %d %d %d %d %d",
                math.floor(from.X+0.5),math.floor(from.Y+0.5),math.floor(from.Z+0.5),math.floor(w.T.X+0.5),math.floor(w.T.Y+0.5),math.floor(w.T.Z+0.5),
                math.floor(w.Q.X*1000),math.floor(w.Q.Y*1000),math.floor(w.Q.Z*1000),math.floor(w.Q.W*1000),
                math.floor(vel.X),math.floor(vel.Y),math.floor(vel.Z))
            local sent=pcall(function() api:dispatch_custom_event("AFVR181_SEND",msg) end)
            if sent then
                end_hold("guest, host asked",true)
                G.relay_show={list=h.hidden,at=t+0.7}
                G.relayed=(G.relayed or 0)+1
                if speed>0 then buzz(0.03,140,0.5) end
                if G.relayed<=10 then log(string.format("let go as a guest: the host is asked to %s it | %s | speed_cm_s=%.0f",speed>0 and "throw" or "put",class_name(h.item),speed)) end
                return
            end
        end
    end
    end_hold("guest")
    G.guest_back=G.guest_back+1
    buzz(0.03,300,0.3);buzz(0.03,300,0.3,0.09)
    if G.guest_back<=6 then log("let go as a guest: only the host can move an item, so it is back where it lay | "..class_name(h.item)) end
end
local function hold_frame(t,pawn,palm)
    local h=G.hold
    if not valid(h.item) or not valid(h.copy) or addr(h.pawn)~=addr(pawn) or addr(h.item)==addr(peek(pawn,"ItemInHand_BP")) or peek(h.item,"bHidden")==true then
        G.lost=G.lost+1;end_hold("gone");buzz(0.03,300,0.3);return
    end
    if not palm then return end
    local w=HL.compose(palm,HL.settled(h.rel0,h.touch,t-h.t0))
    h.world=w
    pcall(function()
        local r=u.rotatorFromQuat(w.Q.X,w.Q.Y,w.Q.Z,w.Q.W)
        h.copy:K2_SetWorldLocationAndRotation(u.vector(w.T.X,w.T.Y,w.T.Z),u.rotator(r.Pitch,r.Yaw,r.Roll),false,{},true)
    end)
    HL.keep_history(h.hist,{t=t,X=palm.T.X,Y=palm.T.Y,Z=palm.T.Z})
    if not h.authority then
        local dx,dy,dz=palm.T.X-h.origin.X,palm.T.Y-h.origin.Y,palm.T.Z-h.origin.Z
        if dx*dx+dy*dy+dz*dz>HL.LEASH*HL.LEASH then let_go(t);return end
    end
    if not G.rb then let_go(t) end
end
local function hand_busy(category) return category=="ranged" or category=="melee" end
-- V331: the HOST's side of a guest letting go of an item (see let_go). The message names a
-- place, not an object: the nearest loose item within 60 cm of it is the one. It is checked
-- like anything from outside: whole numbers only, a move of at most 4 m, a speed of at most
-- 16 m/s, at most 5 a second, and only items nobody is holding.
local RELAY={n=0,window=0,done=0,refused=0}
local function relay_receive(text)
    local id,rest=text:match("^(%d+) AFVRM (.+)$")
    if not id then return end
    local v={}
    for n in rest:gmatch("%-?%d+") do v[#v+1]=tonumber(n) end
    if #v~=13 then return end
    local t=os.clock()
    if t-RELAY.window>1 then RELAY.window=t;RELAY.n=0 end
    RELAY.n=RELAY.n+1
    local function refuse(why)
        RELAY.refused=RELAY.refused+1
        if RELAY.refused<=8 then log("a guest asked for an item to be moved: not done | "..why) end
    end
    if RELAY.n>5 then return refuse("too many at once") end
    local pawn=api:get_local_pawn(0)
    if not valid(pawn) then return end
    local auth=false;pcall(function() auth=pawn:HasAuthority()==true end)
    if not auth then return end -- only the host acts
    if SHARED.afvr_hand_grab==false or SHARED.afvr_hand_grab_relay==false then return end
    local move=math.sqrt((v[4]-v[1])^2+(v[5]-v[2])^2+(v[6]-v[3])^2)
    local speed=math.sqrt(v[11]^2+v[12]^2+v[13]^2)
    local qn=math.sqrt(v[7]^2+v[8]^2+v[9]^2+v[10]^2)/1000
    if move>400 or speed>1600 or qn<0.9 or qn>1.1 then return refuse("numbers out of range") end
    if G.item_class==nil then G.item_class=u.get_class(ITEM_CLASS) or false end
    if not G.item_class then return refuse("the item class is not known here") end
    local best,best_d,best_mesh=nil,60,nil
    local list=nil
    pcall(function() list=UEVR_UObjectHook.get_objects_by_class(G.item_class,false) end)
    for _,a in ipairs(list or {}) do
        if valid(a) then
            local l=nil;pcall(function() l=a:K2_GetActorLocation() end)
            -- a quick look by the actor's own place first, then exactly by its model
            if l and math.abs(l.X-v[1])<200 and math.abs(l.Y-v[2])<200 and math.abs(l.Z-v[3])<200 and usable(a,pawn) then
                local mesh=item_mesh(a)
                local ml=nil;pcall(function() ml=mesh and mesh:K2_GetComponentLocation() end)
                if ml then
                    local d=math.sqrt((ml.X-v[1])^2+(ml.Y-v[2])^2+(ml.Z-v[3])^2)
                    if d<best_d then best,best_d,best_mesh=a,d,mesh end
                end
            end
        end
    end
    if not best then return refuse("no loose item is at that place here") end
    local ok,how=place_real({item=best,mesh=best_mesh},{T={X=v[4],Y=v[5],Z=v[6]},Q={X=v[7]/1000/qn,Y=v[8]/1000/qn,Z=v[9]/1000/qn,W=v[10]/1000/qn}},{X=v[11],Y=v[12],Z=v[13]})
    RELAY.done=RELAY.done+1
    if RELAY.done<=15 then log(string.format("a guest let go of an item: moved for them | %s | %.0f cm from where they said | speed_cm_s=%.0f | %s %s",class_name(best),best_d,speed,tostring(ok),tostring(how))) end
end
pcall(function()
    if callbacks.on_lua_event then
        callbacks.on_lua_event(function(name,data)
            if name~="AFVR181_RECV" then return end
            local text=tostring(data or "")
            if not text:find(" AFVRM ",1,true) then return end
            local ok,e=pcall(relay_receive,text)
            if not ok and G.errs<5 then G.errs=G.errs+1;log("relay error: "..tostring(e)) end
        end)
    end
end)

callbacks.on_pre_engine_tick(function()
    local ok,e=pcall(function()
        local t=os.clock()
        check_frame(t)
        if G.relay_show and t>=G.relay_show.at then show_again(G.relay_show.list);G.relay_show=nil end
        local pressed=G.rb and not G.rb_was
        G.rb_was=G.rb
        local pawn=api:get_local_pawn(0)
        if not valid(pawn) then if G.hold then end_hold("no player") end;G.cand=nil;return end
        if G.hold then hold_frame(t,pawn,palm_pose());return end
        if SHARED.afvr_hand_grab==false or SHARED.afvr_menu_open==true or SHARED.afvr_gravity_busy==true or G.check then G.cand=nil;return end
        if not pressed and t<G.next_probe then return end
        G.next_probe=t+0.2
        local category=nil
        if type(SHARED.getHeldTrackingContext)=="function" then local okc,_,_,_,_,cat=pcall(SHARED.getHeldTrackingContext);if okc then category=cat end end
        if hand_busy(category) then G.cand=nil;return end
        local palm=palm_pose()
        if not palm then G.cand=nil;return end
        local c=probe(pawn,palm)
        if c and (not G.cand or G.cand.key~=c.key) then buzz(0.012,250,0.2) end
        G.cand=c
        if pressed and c then take(c,pawn,palm,t) end
        if t>=G.report then
            G.report=t+120
            if G.grabs>0 then log(string.format("HAND GRAB | taken=%d | dropped=%d | thrown=%d | to_backpack=%d | guest_put_back=%d | lost=%d",G.grabs,G.drops,G.throws,G.stowed,G.guest_back,G.lost)) end
        end
    end)
    if not ok and G.errs<5 then G.errs=G.errs+1;log("error: "..tostring(e)) end
end)

callbacks.on_xinput_get_state(function(_,pad,state)
    if not state or not state.Gamepad then return end
    local gp=state.Gamepad
    -- V331: one answer per controller slot. A Steam Frame makes the game read a second slot
    -- (Steam's own gamepad) with no buttons; taken alone it "let go" of the grip on every read.
    do
        local now=os.clock()
        local slots=G.slots
        if not slots then slots={};G.slots=slots end
        local e=slots[tonumber(pad) or 0]
        if not e then e={};slots[tonumber(pad) or 0]=e end
        e.on=((tonumber(gp.wButtons) or 0)&RB)~=0;e.at=now
        local any=false
        for _,v in pairs(slots) do if v.on and now-v.at<0.3 then any=true end end
        G.rb=any
    end
    -- the grip at an item (or holding one) is ours: the game does not get it
    if G.hold or G.cand then gp.wButtons=gp.wButtons&(~RB) end
    if G.hold then gp.bRightTrigger=0 end
    if G.press_x>0 then G.press_x=G.press_x-1;gp.wButtons=gp.wButtons|X_BUTTON end
end)

callbacks.on_script_reset(function()
    pcall(function() end_hold("reset") end)
    if G.check then show_again(G.check.hidden) end
end)
log("V203 ready | reach your RIGHT hand to an item, squeeze and hold the RIGHT grip: it is in your hand. Let go to drop / throw; over a shoulder = backpack")
