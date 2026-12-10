if not pcall(require,"libs/abiotic_build") or type(rawget(_G,"AFVR_LOG_INFO"))~="function" then rawset(_G,"AFVR_LOG_INFO",function(s) uevr.params.functions.log_info(s) end) end -- V344: one log for every script (libs/abiotic_build.lua)
-- Abiotic Factor VR V181: see other VR players' heads and hands (step 1).
-- Players who have this mod send their head and both controllers to each other
-- through Steam's own player-to-player messages (plugins/abiotic_vr_share.dll),
-- about 30 times a second, a few KB/s. On your screen each of them gets three
-- floating markers on their character: a ball for the head, a block per hand.
-- Players without the mod see nothing different. Nothing is attached to any
-- character: the markers are our own objects, placed in the world every frame.
-- Rules / packing: libs/abiotic_vr_share.lua. Transport: native/abiotic_vr_share.c
local TAG="[AbioticFactorVR-V181-VRShare] "
local function log(m)
    local s=TAG..tostring(m)
    local ok=pcall(function() AFVR_LOG_INFO(s) end)
    if not ok then print(s) end
end
local ok_u,u=pcall(require,"libs/uevr_utils")
local ok_v,VS=pcall(require,"libs/abiotic_vr_share")
if not ok_u or not ok_v then log("unavailable");return end
local ok_hp,HP=pcall(require,"libs/abiotic_hand_pose") -- V308: hand poses are sent too
if not ok_hp then HP=nil end
local api=uevr.api
local callbacks=uevr.sdk.callbacks
local SHARED=_G.AbioticFactorVR_V38
if type(SHARED)~="table" then SHARED={};_G.AbioticFactorVR_V38=SHARED end
-- V189: this script loads first, so its input callback runs before any other
-- part of the mod changes the controller state. It keeps a copy of the real
-- buttons; the hands script puts that copy back while the game is waiting for
-- a new keybind, so the button you press is the button the game records.
pcall(function()
    -- V190: one copy per controller slot. A Steam Frame makes the game read a
    -- second slot (Steam's own gamepad), which used to overwrite the VR one.
    local slots={}
    SHARED.afvr_raw_pad=slots
    callbacks.on_xinput_get_state(function(_retval,user_index,state)
        if state==nil or state.Gamepad==nil then return end
        local key=tonumber(user_index) or 0
        local raw=slots[key]
        if not raw then raw={};slots[key]=raw end
        local p=state.Gamepad
        raw.wButtons=p.wButtons;raw.bLeftTrigger=p.bLeftTrigger;raw.bRightTrigger=p.bRightTrigger
        raw.sThumbLX=p.sThumbLX;raw.sThumbLY=p.sThumbLY;raw.sThumbRX=p.sThumbRX;raw.sThumbRY=p.sThumbRY
        raw.at=os.clock()
    end)
end)
if SHARED.afvr_vr_share==nil then SHARED.afvr_vr_share=true end
SHARED.afvr_vr_share_status="Starting..."
local LEFT,RIGHT=(Handed and Handed.Left) or 0,(Handed and Handed.Right) or 1

local function valid(o) local ok,v=pcall(function() return u.getValid(o) end);return ok and v~=nil end
local function peek(o,k) local ok,v=pcall(function() return o[k] end);if ok then return v end;return nil end
local function xyz(v) if v==nil then return nil end return {X=tonumber(v.X) or 0,Y=tonumber(v.Y) or 0,Z=tonumber(v.Z) or 0} end
local function pyr(r) if r==nil then return nil end return {Pitch=tonumber(r.Pitch) or 0,Yaw=tonumber(r.Yaw) or 0,Roll=tonumber(r.Roll) or 0} end
local function send(name,data) return pcall(function() api:dispatch_custom_event(name,data or "") end) end

local G={plugin=false,steam=false,why="plugin not answering yet",pinged=0,pings=0,
    self_id=nil,peer_text=nil,npeers=0,pawns={},ids_logged=false,roster_at=0,
    markers={},shown={},arms_on={},my_face={},faces={},errs=0,report=0,stats_line=nil,last_t=nil,hmd_made=false,
    sent=0,lib=nil,mesh=nil}
local TR=VS.tracker()
local SENDER=VS.sender(VS.SEND_HZ)

-- ---- plugin replies ---------------------------------------------------------------
if callbacks.on_lua_event then
    callbacks.on_lua_event(function(name,data)
        if name=="AFVR181_RECV" then
            if SHARED.afvr_vr_share~=false then
                -- V308: a hand-pose line ("<their id> AFVRG <number> <left> <right>")
                local text=tostring(data or "")
                if HP and text:find(" AFVRG ",1,true) then
                    local id,payload=text:match("^(%d+) (AFVRG .*)$")
                    local seq,l,r=nil,nil,nil
                    -- V317: "AFVRG S <L|R> qx qy qz qw px py pz" = how their hand sits on their controller
                    local sd,a,b,c,d2,x,y,z=nil
                    -- V325: "AFVRG B ..." the same for their hand BONE (older versions do not read it)
                    local kind=nil
                    if id then kind,sd,a,b,c,d2,x,y,z=payload:match("^AFVRG ([SB]) ([LR]) (%-?[%d%.]+) (%-?[%d%.]+) (%-?[%d%.]+) (%-?[%d%.]+) (%-?[%d%.]+) (%-?[%d%.]+) (%-?[%d%.]+)$") end
                    if sd then
                        a,b,c,d2,x,y,z=tonumber(a),tonumber(b),tonumber(c),tonumber(d2),tonumber(x),tonumber(y),tonumber(z)
                        local n=a and b and c and d2 and math.sqrt(a*a+b*b+c*c+d2*d2) or 0
                        if x and y and z and n>0.9 and n<1.1 and math.abs(x)+math.abs(y)+math.abs(z)<60 then
                            local pp=SHARED.afvr_peer_poses
                            if not pp then pp={};SHARED.afvr_peer_poses=pp end
                            local e=pp[id]
                            if not e then e={};pp[id]=e end
                            local slot=kind=="B" and "bone" or "seat"
                            e[slot]=e[slot] or {}
                            e[slot][sd=="L" and "left" or "right"]={q={X=a/n,Y=b/n,Z=c/n,W=d2/n},p={X=x,Y=y,Z=z}}
                            G.seat_recv=(G.seat_recv or 0)+1
                            if G.seat_recv<=8 then log(string.format("SHARE | player %s sent how their %s hand%s sits on their controller | turn=%.3f,%.3f,%.3f,%.3f | place_cm=%.1f,%.1f,%.1f",id,sd=="L" and "left" or "right",kind=="B" and " bone" or "",a,b,c,d2,x,y,z)) end
                        end
                    elseif id then seq,l,r=HP.decode(payload) end
                    if seq then
                        local pp=SHARED.afvr_peer_poses
                        if not pp then pp={};SHARED.afvr_peer_poses=pp end
                        local e=pp[id]
                        if not e then e={};pp[id]=e end
                        e.l,e.r,e.at=l,r,os.clock()
                        G.pose_recv=(G.pose_recv or 0)+1
                    end
                else TR:receive(data,os.clock()) end
            end
        elseif name=="AFVR181_READY" then
            local was=G.steam
            G.plugin=true
            G.steam=tostring(data):sub(1,1)=="1"
            G.why=tostring(data):sub(3)
            if G.steam~=was or G.pings<=1 then log("plugin: steam="..tostring(G.steam).." | "..G.why) end
        elseif name=="AFVR181_STATS" then
            G.stats_line=tostring(data)
        end
    end)
else
    G.why="this UEVR has no plugin events"
end

-- ---- who is in the game -------------------------------------------------------------
local function steam_id_of(ps)
    local id=nil
    pcall(function()
        G.lib=G.lib or u.find_default_instance("Class /Script/AbioticFactor.AbioticFunctionLibrary")
        if G.lib then id=VS.steam_id(G.lib:GetSteamIDFromPlayerState(ps)) end
    end)
    if not id then pcall(function() id=VS.steam_id(ps.UniquePlayerID) end) end
    if not id then pcall(function() id=VS.steam_id(ps:GetSteamID__String_({}).ID) end) end
    return id
end
local function pawn_of(ps)
    local p=peek(ps,"PawnPrivate")
    if not valid(p) then pcall(function() p=ps:GetPawn() end) end
    if not valid(p) then p=peek(ps,"OwningPlayer") end
    return valid(p) and p or nil
end
local function roster()
    local list,pawns,seen={},{},0
    local me=api:get_local_pawn(0)
    local my_ps=valid(me) and peek(me,"PlayerState") or nil
    if valid(my_ps) then G.self_id=steam_id_of(my_ps) or G.self_id end
    pcall(function()
        local arr=u.get_world().GameState.PlayerArray
        for _,ps in ipairs(arr or {}) do
            if valid(ps) then
                seen=seen+1
                local id=steam_id_of(ps)
                if id then list[#list+1]=id;pawns[id]=pawn_of(ps) end
                if not G.ids_logged then
                    local raw=nil;pcall(function() raw=G.lib and G.lib:GetSteamIDFromPlayerState(ps) end)
                    log("player | id="..tostring(id).." | game_gave="..(tostring(raw):gsub("\0","")).." ("..type(raw)..") | pawn="..tostring(pawns[id or ""]~=nil))
                end
            end
        end
    end)
    if seen>0 then G.ids_logged=true end
    G.pawns=pawns
    local text,n=VS.peer_text(list,G.self_id)
    if text~=G.peer_text then
        G.peer_text=text;G.npeers=n
        send("AFVR181_PEERS",text)
        log("players in this game: "..seen.." | other players to share with: "..n.." | you="..tostring(G.self_id))
    end
end

-- ---- markers (our own objects, only on your screen) -------------------------------------
local SHAPES={h={size={14,14,14},rgb={0.1,0.9,1.0}},l={size={12,5,3},rgb={0.2,0.4,1.0}},r={size={12,5,3},rgb={1.0,0.5,0.1}}}
local function make_marker(part)
    local c,used=nil,nil
    local order=part=="h" and {"StaticMesh /Engine/EngineMeshes/Sphere.Sphere","StaticMesh /Engine/BasicShapes/Sphere.Sphere","StaticMesh /Engine/BasicShapes/Cube.Cube"}
        or {"StaticMesh /Engine/BasicShapes/Cube.Cube","StaticMesh /Engine/EngineMeshes/Sphere.Sphere"}
    for _,mesh in ipairs(order) do
        local ok,made=pcall(u.createStaticMeshComponent,mesh,{visible=false,collisionEnabled=false,tag="AbioticVR_V181_Marker"})
        if ok and valid(made) then c,used=made,mesh;break end
    end
    if not c then return nil end
    pcall(function() c:SetCollisionEnabled(0,false);c:SetCastShadow(false);c:SetGenerateOverlapEvents(false) end)
    local ext={X=50,Y=50,Z=50}
    pcall(function() local e=c.StaticMesh:GetBounds().BoxExtent;if e.X>0.5 and e.Y>0.5 and e.Z>0.5 then ext=xyz(e) end end)
    local sz=SHAPES[part].size
    pcall(function() c:SetWorldScale3D(u.vector(sz[1]/(ext.X*2),sz[2]/(ext.Y*2),sz[3]/(ext.Z*2))) end)
    pcall(function()
        local base=u.find_required_object("Material /Engine/EngineMaterials/EmissiveMeshMaterial.EmissiveMeshMaterial")
        local mat=c:CreateDynamicMaterialInstance(0,base,"AbioticVR_V181_MarkerMaterial")
        local rgb=SHAPES[part].rgb
        local v=u.color_from_rgba(rgb[1],rgb[2],rgb[3],1.0)
        for _,n in ipairs({"Color","BaseColor","EmissiveColor","TintColorAndOpacity"}) do pcall(function() mat:SetVectorParameterValue(n,v) end) end
    end)
    return {c=c,shape=used}
end
local function markers_for(id)
    local m=G.markers[id]
    if m and valid(m.h and m.h.c) and valid(m.l and m.l.c) and valid(m.r and m.r.c) then return m end
    if m then for _,k in ipairs(VS.PARTS) do if m[k] and valid(m[k].c) then pcall(function() u.detachAndDestroyComponent(m[k].c,true,true) end) end end end
    m={h=make_marker("h"),l=make_marker("l"),r=make_marker("r"),on=false}
    if not (m.h and m.l and m.r) then return nil end
    G.markers[id]=m
    log("markers made for "..id.." | head="..tostring(m.h.shape).." | hands="..tostring(m.l.shape))
    return m
end
local function hide(id)
    -- V185: their own body and animation come back when their data stops
    if G.arms_on[id] or (SHARED.afvrOtherArms and SHARED.afvrOtherArms.peers and SHARED.afvrOtherArms.peers[id]) then
        G.arms_on[id]=nil
        pcall(function() SHARED.afvrOtherArms.drop(id,"no data from them") end)
    end
    G.shown[id]=nil;G.faces[id]=nil
    local m=G.markers[id]
    if not m or not m.on then return end
    for _,k in ipairs(VS.PARTS) do if m[k] and valid(m[k].c) then pcall(function() m[k].c:SetVisibility(false,false) end) end end
    m.on=false
end
local function drop_all()
    for id,m in pairs(G.markers) do
        for _,k in ipairs(VS.PARTS) do if m[k] and valid(m[k].c) then pcall(function() u.detachAndDestroyComponent(m[k].c,true,true) end) end end
        G.markers[id]=nil
    end
    G.shown={}
end
local function hide_markers(id)
    local m=G.markers[id]
    if not m or not m.on then return end
    for _,k in ipairs(VS.PARTS) do if m[k] and valid(m[k].c) then pcall(function() m[k].c:SetVisibility(false,false) end) end end
    m.on=false
end
-- V185: other is that player's character; with it, their real arms and hands
-- follow the data (the runtime's shared.afvrOtherArms) and the markers are
-- only the fallback (or shown as well, with the test switch).
local ZERO={X=0,Y=0,Z=0}
local function place(id,frame,base,yaw,dt,other)
    local shown=G.shown[id] or {}
    G.shown[id]=shown
    -- V289: what is shown is read off between their packets at the moment each was taken
    -- (libs/abiotic_vr_share.lua buf_*); V283's per-frame "follow" stuttered on fast moves
    local now=G.last_t or os.clock()
    local st=shown.g
    if not st then st={};shown.g=st end
    if shown.frame~=frame then
        shown.frame=frame
        local parts={}
        for _,key in ipairs(VS.PARTS) do
            local part=frame[key]
            -- V186 data is along the world's axes; older data turns with the character
            parts[key]={p=frame.world and part.p or VS.to_world(part.p,ZERO,yaw),r=frame.world and part.r or VS.rot_to_world(part.r,yaw)}
        end
        VS.buf_add(st,tonumber(frame.seq) or 0,now,parts,frame.body_yaw)
    end
    local got=VS.buf_sample(st,now)
    if not got then return end
    local pose={}
    for _,key in ipairs(VS.PARTS) do
        local sp=got[key].p
        shown[key]={X=base.X+sp.X,Y=base.Y+sp.Y,Z=base.Z+sp.Z}
        pose[key]={p=shown[key],r=got[key].r}
    end
    -- the way their body faces: sent by them, or worked out from their head
    local face=got.face
    if not face then
        G.faces[id]=G.faces[id] or {}
        face=VS.face(G.faces[id],pose.h.r.Yaw,dt)
        shown.face=VS.follow_angle(shown.face,face,dt)
        face=shown.face
    end
    local arms=false
    local OA=SHARED.afvrOtherArms
    if other and OA then
        local ok,showing=pcall(OA.frame,id,other,pose,yaw,face)
        arms=ok and showing==true
        if not ok and G.errs<5 then G.errs=G.errs+1;log("other player's arms: "..tostring(showing)) end
    end
    G.arms_on[id]=arms or nil
    if arms and SHARED.afvr_vr_share_markers~=true then hide_markers(id);return end
    local m=markers_for(id)
    if not m then return end
    for _,k in ipairs(VS.PARTS) do
        local r=pose[k].r
        pcall(function() m[k].c:K2_SetWorldLocationAndRotation(u.vector(shown[k].X,shown[k].Y,shown[k].Z),u.rotator(r.Pitch,r.Yaw,r.Roll),false,{},true) end)
    end
    if not m.on then for _,k in ipairs(VS.PARTS) do pcall(function() m[k].c:SetVisibility(true,false) end) end;m.on=true end
end

-- ---- what you send ---------------------------------------------------------------
local function controllers()
    local c=package.loaded["libs/controllers"]
    if not c then local ok,l=pcall(require,"libs/controllers");if ok then c=l end end
    return c
end
local function comp_pose(c)
    if not valid(c) then return nil end
    local p,r=nil,nil
    pcall(function() p=xyz(c:K2_GetComponentLocation());r=pyr(c:K2_GetComponentRotation()) end)
    if p and r then return {p=p,r=r} end
    return nil
end
local function my_frame(pawn)
    local CT=controllers()
    if not CT then return nil end
    local head,left,right=nil,nil,nil
    pcall(function() head=comp_pose(CT.getController(2,true)) end)
    if not head and not G.hmd_made then G.hmd_made=true;pcall(function() CT.createController(2) end);log("head tracker made (for sharing your head)") end
    pcall(function() left=comp_pose(CT.getController(LEFT,true)) end)
    pcall(function() right=comp_pose(CT.getController(RIGHT,true)) end)
    if not (head and left and right) then return nil end
    local base,yaw=nil,nil
    pcall(function() base=xyz(pawn:K2_GetActorLocation());yaw=tonumber(pawn:K2_GetActorRotation().Yaw) end)
    if not base or not yaw then return nil end
    local f={}
    -- V186: along the world's axes from the character's middle, with the
    -- world's rotations (the two games did not always agree on which way the
    -- character faces), plus the way your body really faces
    for k,v in pairs({h=head,l=left,r=right}) do f[k]={p={X=v.p.X-base.X,Y=v.p.Y-base.Y,Z=v.p.Z-base.Z},r=v.r} end
    local face=nil
    pcall(function() face=SHARED.afvrBodyFacing and SHARED.afvrBodyFacing() or nil end)
    if not face then face=VS.face(G.my_face,head.r.Yaw,0.033) end
    return f,base,yaw,face
end

-- ---- status shown on the menu ---------------------------------------------------------
local function status()
    if SHARED.afvr_vr_share==false then return "Off." end
    if not G.plugin then return "Not working: the sharing plugin did not answer ("..G.why..")." end
    if not G.steam then return "Not working: "..G.why end
    local live=0;for _ in pairs(G.shown) do live=live+1 end
    if G.npeers==0 then return "Ready. Nobody else in this game yet (or playing solo)." end
    local with_arms=0;for _ in pairs(G.arms_on) do with_arms=with_arms+1 end
    return string.format("Ready. Sharing with %d player(s); seeing %d of them (%d with real arms).",G.npeers,live-(G.shown.self and 1 or 0),with_arms)
end

callbacks.on_pre_engine_tick(function()
    local ok,e=pcall(function()
        local t=os.clock()
        local dt=G.last_t and math.min(0.1,t-G.last_t) or 0.011
        G.last_t=t
        -- plugin hello until Steam is ready (every 5 s)
        if not G.steam and t>=G.pinged then G.pinged=t+5;G.pings=G.pings+1;send("AFVR181_PING","") end
        if SHARED.afvr_vr_share==false then
            if G.peer_text~=nil and G.peer_text~="" then send("AFVR181_PEERS","");G.peer_text=nil;G.npeers=0 end
            local ids={};for id in pairs(G.shown) do ids[#ids+1]=id end
            for _,id in ipairs(ids) do hide(id) end
            SHARED.afvr_vr_share_status=status()
            return
        end
        local pawn=api:get_local_pawn(0)
        if not valid(pawn) then SHARED.afvr_vr_share_status=status();return end
        if t>=G.roster_at then G.roster_at=t+2;roster() end
        local selftest=SHARED.afvr_vr_share_selftest==true
        -- send yours
        if (G.steam and G.npeers>0) or selftest then
            if SENDER:due(t) then
                local f,base,yaw,face=my_frame(pawn)
                G.stamp=VS.stamp(t,G.stamp) -- V289: the packet's number is the moment it was taken (ms)
                local text=f and VS.encode(G.stamp,f,face) or nil
                if text then
                    if G.steam and G.npeers>0 then local c0=os.clock();send("AFVR181_SEND",text);G.sent=G.sent+1;G.c_send=(G.c_send or 0)+(os.clock()-c0) end
                    -- self test: your own data, back through the same unpacking, shown 1.5 m in front of you facing you
                    if selftest then TR:receive("1 "..text,t);G.self_base={X=base.X+150*math.cos(math.rad(yaw)),Y=base.Y+150*math.sin(math.rad(yaw)),Z=base.Z};G.self_yaw=yaw end
                end
            end
        end
        -- V308: your hand poses, when they change and once a second (older builds drop the line)
        if HP and G.steam and G.npeers>0 then
            local mp=SHARED.afvr_my_poses
            if type(mp)=="table" then
                local l,r=tonumber(mp.l) or 0,tonumber(mp.r) or 0
                if l~=G.pose_l or r~=G.pose_r or t>=(G.pose_at or 0) then
                    G.pose_l,G.pose_r,G.pose_at=l,r,t+1.0
                    G.pose_seq=((G.pose_seq or 0)+1)%1000000
                    send("AFVR181_SEND",HP.encode(G.pose_seq,l,r))
                    G.pose_sent=(G.pose_sent or 0)+1
                end
                -- V317: how your hands sit on your controllers, one hand every 2 s
                local seat=SHARED.afvr_my_seat
                if type(seat)=="table" and t>=(G.seat_at or 0) then
                    G.seat_at=t+2.0
                    G.seat_side=(G.seat_side=="left") and "right" or "left"
                    local st=seat[G.seat_side]
                    if st and st.q and st.p then
                        send("AFVR181_SEND",string.format("AFVRG S %s %.4f %.4f %.4f %.4f %.2f %.2f %.2f",G.seat_side=="left" and "L" or "R",st.q.X,st.q.Y,st.q.Z,st.q.W,st.p.X,st.p.Y,st.p.Z))
                        G.seat_sent=(G.seat_sent or 0)+1
                        if G.seat_sent<=2 then log(string.format("SHARE | your %s hand on its controller is sent | turn=%.3f,%.3f,%.3f,%.3f | place_cm=%.1f,%.1f,%.1f",G.seat_side,st.q.X,st.q.Y,st.q.Z,st.q.W,st.p.X,st.p.Y,st.p.Z)) end
                        -- V325: and the hand's own bone
                        local bn=st.bone
                        if bn and bn.q and bn.p then
                            send("AFVR181_SEND",string.format("AFVRG B %s %.4f %.4f %.4f %.4f %.2f %.2f %.2f",G.seat_side=="left" and "L" or "R",bn.q.X,bn.q.Y,bn.q.Z,bn.q.W,bn.p.X,bn.p.Y,bn.p.Z))
                            G.bone_sent=(G.bone_sent or 0)+1
                            if G.bone_sent<=2 then log(string.format("SHARE | your %s hand bone on its controller is sent | turn=%.3f,%.3f,%.3f,%.3f | place_cm=%.1f,%.1f,%.1f",G.seat_side,bn.q.X,bn.q.Y,bn.q.Z,bn.q.W,bn.p.X,bn.p.Y,bn.p.Z)) end
                        end
                    end
                end
            end
        end
        -- what arrived
        -- V288: where the time goes with another VR player in the game (the mod's cost rose from
        -- about 0.4 to 2 ms a frame in the 12-01 log; the SHARE line every 30 s now says which part)
        G.c_frames=(G.c_frames or 0)+1
        if G.steam then local c0=os.clock();send("AFVR181_POLL","");G.c_poll=(G.c_poll or 0)+(os.clock()-c0) end
        local c_show=os.clock()
        -- show
        for id,p in pairs(TR.peers) do
            local frame=TR:fresh(id,t)
            if id=="1" then
                if frame and selftest and G.self_base then place("self",frame,G.self_base,G.self_yaw,dt) else hide("self") end
            else
                local other=G.pawns[id]
                if frame and valid(other) then
                    local base,yaw=nil,nil
                    pcall(function() base=xyz(other:K2_GetActorLocation());yaw=tonumber(other:K2_GetActorRotation().Yaw) end)
                    -- V283: their hands are placed from where the game DRAWS their body. Another
                    -- player's character is moved by network updates and the game glides its body
                    -- after them; hands placed from the updates themselves slid against the body.
                    pcall(function()
                        local mesh=peek(other,"Mesh")
                        if not valid(mesh) then return end
                        local m=xyz(mesh:K2_GetComponentLocation())
                        local off=G.base_off and G.base_off[id]
                        if off==nil then
                            off=false
                            pcall(function() local v=other:GetBaseTranslationOffset();off={X=tonumber(v.X) or 0,Y=tonumber(v.Y) or 0,Z=tonumber(v.Z) or 0} end)
                            G.base_off=G.base_off or {};G.base_off[id]=off
                        end
                        if m and off and base then
                            -- the body's offset is straight down in every character the game has; only Z is taken
                            local nb={X=m.X,Y=m.Y,Z=m.Z-off.Z}
                            local dx,dy,dz=nb.X-base.X,nb.Y-base.Y,nb.Z-base.Z
                            if dx*dx+dy*dy+dz*dz<150*150 then base=nb end
                        end
                    end)
                    if base and yaw then place(id,frame,base,yaw,dt,other) else hide(id) end
                else hide(id) end
            end
        end
        if not selftest then hide("self") end
        G.c_show=(G.c_show or 0)+(os.clock()-c_show)
        if t>=G.report then
            do
                local n=math.max(1,G.c_frames or 1)
                local oc=SHARED.afvr_other_cost or {}
                log(string.format("SHARE COST, ms per frame | sending yours=%.3f | asking the plugin=%.3f | showing others=%.3f (of that: reading their body=%.3f, their arms=%.3f, what they hold=%.3f) | frames=%d",
                    1000*(G.c_send or 0)/n,1000*(G.c_poll or 0)/n,1000*(G.c_show or 0)/n,1000*(oc.pre or 0)/n,1000*(oc.arms or 0)/n,1000*(oc.aim or 0)/n,n))
                -- V289: how their data is being shown (timed = their packets say when each was taken)
                for sid,sh in pairs(G.shown) do
                    local g=sh.g
                    if g and g.buf then
                        log(string.format("SHARE SMOOTH | player=%s | packets=%s | kept=%d | frames shown past their newest packet=%d of %d",
                            tostring(sid),g.kind=="ms" and "timed" or "untimed (older mod on their side)",#g.buf,g.late or 0,n))
                        g.late=0
                    end
                end
                G.c_send,G.c_poll,G.c_show,G.c_frames=0,0,0,0
                oc.pre,oc.arms,oc.aim=0,0,0
            end
            G.report=t+30
            TR:forget_seq(t)
            for _,id in ipairs(TR:prune(t)) do hide(id) end
            if G.steam then send("AFVR181_STATS","") end
            log(string.format("SHARE | steam=%s | players_to_share_with=%d | sent=%d | received=%d | refused=%d | old=%d | hand_poses sent=%d received=%d | plugin: %s",
                tostring(G.steam),G.npeers,G.sent,TR.received,TR.rejected,TR.old,G.pose_sent or 0,G.pose_recv or 0,tostring(G.stats_line)))
        end
        SHARED.afvr_vr_share_status=status()
    end)
    if not ok and G.errs<5 then G.errs=G.errs+1;log("error: "..tostring(e)) end
end)

if u.registerPreLevelChangeCallback then
    pcall(function() u.registerPreLevelChangeCallback(function() for id in pairs(G.markers) do pcall(hide_markers,id) end;G.markers={};G.shown={};G.arms_on={};G.pawns={};G.roster_at=0 end) end)
end
callbacks.on_script_reset(function()
    pcall(drop_all)
    pcall(send,"AFVR181_PEERS","")
end)
log("V181 ready | sharing VR head and hands with other players who have the mod (Steam player-to-player)")
