if not pcall(require,"libs/abiotic_build") or type(rawget(_G,"AFVR_LOG_INFO"))~="function" then rawset(_G,"AFVR_LOG_INFO",function(s) uevr.params.functions.log_info(s) end) end -- V344: one log for every script (libs/abiotic_build.lua)
-- Abiotic Factor VR V156: recoil kick, a feel for the two-hand grip, and
-- pressing screens and buttons with your right index finger.
--   * recoil: our visible gun kicks back and up on every shot and springs back
--     (smaller with the left hand on the foregrip). Rules: libs/abiotic_recoil.lua
--   * two-hand grip (existing, libs/abiotic_support_grip.lua): a buzz in the
--     LEFT hand when it takes hold of the gun and when it lets go
--   * touch: computer screens (the cursor follows your fingertip near the
--     screen; touching it clicks) and wall buttons / keypads (push them with
--     your fingertip: the game's own "use"). Rules: libs/abiotic_touch.lua
-- Nothing is attached to the game's invisible body; only our own gun and hands
-- are moved or read.
local TAG="[AbioticFactorVR-V156-RecoilTouch] "
local function log(m)
    local s=TAG..tostring(m)
    local ok=pcall(function() AFVR_LOG_INFO(s) end)
    if not ok then print(s) end
end
local ok_u,u=pcall(require,"libs/uevr_utils")
local ok_r,RL=pcall(require,"libs/abiotic_recoil")
local ok_t,TL=pcall(require,"libs/abiotic_touch")
if not ok_u or not ok_r or not ok_t then log("unavailable: "..tostring(not ok_r and RL or (not ok_t and TL or u)));return end
local api=uevr.api
local callbacks=uevr.sdk.callbacks
local SHARED=_G.AbioticFactorVR_V38
if type(SHARED)~="table" then SHARED={};_G.AbioticFactorVR_V38=SHARED end
local LEFT=(Handed and Handed.Left) or 0
local RIGHT=(Handed and Handed.Right) or 1

local function valid(o)
    if o==nil then return false end
    local ok,v=pcall(function() return u.getValid(o) end)
    return ok and v~=nil
end
local function addr(o) if o==nil then return nil end local ok,a=pcall(function() return o:get_address() end);return ok and a or nil end
local function fname(s) return u.fname_from_string(s) end
local function now() return os.clock() end
local function buzz(hand,dur,freq,amp) pcall(function() u.triggerHapticVibration(hand,0,dur,freq,amp) end) end
local function xyz(v) if v==nil then return nil end return {X=tonumber(v.X) or 0,Y=tonumber(v.Y) or 0,Z=tonumber(v.Z) or 0} end
local function pyr(r) if r==nil then return nil end return {Pitch=tonumber(r.Pitch) or 0,Yaw=tonumber(r.Yaw) or 0,Roll=tonumber(r.Roll) or 0} end

-- settings (another script or the UEVR page may change them)
if SHARED.afvr_recoil_strength==nil then SHARED.afvr_recoil_strength=1 end
if SHARED.afvr_touch==nil then SHARED.afvr_touch=true end

local K={proxy=nil,key=nil,barrel=nil,base_loc=nil,base_rot=nil,w_loc=nil,w_rot=nil,frame=0,applied=-1,last=now(),
    shots=0,kicks=0,rebases=0,support=false,touch=TL.new(),screen_presses=0,button_presses=0,touch_refused=0,touch_fuse=false,trace_skips=0,
    btn={state=nil,lost=0,actor=nil},btn_next=0,btn_log={},report=0}
local REC=RL.new({})

-- ---- recoil ----------------------------------------------------------------
SHARED.afvrOnShot=function(asset,proxy,n)
    if not valid(proxy) then return end
    REC.settings.strength=tonumber(SHARED.afvr_recoil_strength) or 1
    local key=tostring(addr(proxy))
    if K.key~=key then
        K.key=key;K.proxy=proxy;K.base_loc=nil;K.w_loc=nil;K.barrel=nil;REC:clear()
        pcall(function()
            local tr=proxy:GetSocketTransform(fname("Muzzle"),2)
            local b=xyz(tr.Translation)
            if math.sqrt(b.X*b.X+b.Y*b.Y+b.Z*b.Z)>2 then K.barrel=b end
        end)
        local pr=RL.profile(asset)
        log(string.format("RECOIL | %s | barrel=%s | %s | kick: %.1f cm back, %.1f deg up, up to %.1f deg sideways",tostring(asset):match("[^/%.]+$") or tostring(asset),
            K.barrel and string.format("%.0f,%.0f,%.0f",K.barrel.X,K.barrel.Y,K.barrel.Z) or "no muzzle socket (no kick)",
            pr.game and string.format("the game's RecoilAmount for it is %g",pr.game) or "not in the game's weapon table (the mod's own guess by name)",
            pr.back,pr.rise,pr.side))
    end
    if not K.barrel then return end
    if REC:shot(asset,SHARED.afvr_support_active==true) then K.shots=K.shots+1 end
end

local function close(a,b,e)
    if a==nil or b==nil then return false end
    for k,v in pairs(b) do if math.abs((tonumber(a[k]) or 0)-v)>(e or 0.002) then return false end end
    return true
end
local function put(proxy,loc,rot)
    pcall(function() u.set_component_relative_location(proxy,loc) end)
    pcall(function() u.set_component_relative_rotation(proxy,rot) end)
end
local function recoil_apply()
    local proxy=K.proxy
    if not valid(proxy) or not K.barrel then return end
    if not REC:active() and K.w_loc==nil then return end
    local live_loc,live_rot=nil,nil
    pcall(function() live_loc=xyz(proxy.RelativeLocation);live_rot=pyr(proxy.RelativeRotation) end)
    if not live_loc or not live_rot then return end
    -- where the hand holds the gun: whatever is there unless it is what we wrote
    if K.w_loc==nil or not close(live_loc,K.w_loc) or not close(live_rot,K.w_rot,0.02) then
        K.base_loc,K.base_rot=live_loc,live_rot
        if K.w_loc~=nil then K.rebases=K.rebases+1 end
    end
    if not REC:active() then
        put(proxy,K.base_loc,K.base_rot);K.w_loc,K.w_rot=nil,nil
        return
    end
    local loc,rot=RL.kicked(K.base_loc,K.base_rot,K.barrel,REC.back,REC.rise,REC.side)
    put(proxy,loc,rot)
    -- read back what the engine stored (rotators come back normalised)
    pcall(function() K.w_loc=xyz(proxy.RelativeLocation);K.w_rot=pyr(proxy.RelativeRotation) end)
    K.kicks=K.kicks+1
end

-- ---- touch -----------------------------------------------------------------
local vrMouse=nil
local function mouse()
    if vrMouse==nil then vrMouse=package.loaded["libs/mouse"] end
    return vrMouse
end
local function fingertip()
    if SHARED.afvr_touch==false or type(SHARED.afvrRightFingertip)~="function" then return nil end
    local ok,p=pcall(SHARED.afvrRightFingertip)
    return ok and p or nil
end
local touch_wired=false
local function screen_frame(t)
    -- V158: off ("computer screens don't need to be touched"); the laser works as before
    if SHARED.afvr_touch_screens~=true then
        if touch_wired then touch_wired=false;pcall(function() local m=mouse();if m and m.setTouchProvider then m.setTouchProvider(nil) end end) end
        return
    end
    local m=mouse()
    if not m or type(m.setTouchProvider)~="function" then return end
    if not touch_wired then
        touch_wired=true
        m.setTouchProvider(function() local p=fingertip();return p and xyz(p) or nil end)
        log("TOUCH: computer screens follow your right index finger; touch the screen to click")
    end
    local on,depth=m.getTouch()
    local ev=K.touch:update(on and depth or nil,t)
    if ev=="press" then
        local ok=false;pcall(function() ok=m.pointerPress()==true end)
        buzz(RIGHT,0.03,220,0.55)
        K.screen_presses=K.screen_presses+1
        log(string.format("TOUCH screen press | depth=%.1f cm | clicked=%s",tonumber(depth) or -1,tostring(ok)))
    end
end

-- wall buttons, light switches, keypads, elevator buttons...
local BUTTON_CLASS="BlueprintGeneratedClass /Game/Blueprints/Environment/Switches/Button_Generic.Button_Generic_C"
local button_class=nil
local hit=nil
local ksys=nil
local function is_button(actor)
    if not valid(actor) then return false end
    if button_class==nil then button_class=u.get_class(BUTTON_CLASS) or false end
    if not button_class then return false end
    local ok,r=pcall(function() return actor:is_a(button_class) end)
    return ok and r==true
end
-- V305: the engine keeps what was touched in a kind of field UEVR's Lua cannot read. The core
-- script reads it another way (afvr_hit_component). V307: the three older ways that were
-- still tried after it can never give anything in UEVR's Lua and are gone.
local function hit_actor(h)
    local read=SHARED.afvr_hit_component
    if type(read)~="function" then return nil end
    local c=read(h)
    if not valid(c) then return nil end
    local a=nil
    pcall(function() a=c:GetOwner() end)
    return valid(a) and a or nil
end
-- V307. What the game's own "use" does (read from the game's files): it looks for its
-- target again by itself and then uses THAT - whatever this script wrote into the target
-- fields first was thrown away. So a touch now only counts when the game's own target IS
-- the thing the finger is on, nothing is written into the game any more, and the game's own
-- "may the player use things right now" switches are respected.
local LOCKS={"IsDead","IsDBNO","IsSleeping","IsUsingTerminal","UsingZipline","ClimbingLadder","PerformingInteraction"}
local function game_says_no(pawn)
    for i=1,#LOCKS do
        local name=LOCKS[i]
        local ok,v=pcall(function() return pawn[name] end)
        if ok and v==true then return name end
    end
    return nil
end
-- V309. The use itself is no longer called from here. Read in UEVR's own source: while any
-- script function of ours runs, UEVR holds a lock that cannot be taken twice; the game's
-- "use" looks for its target again, and when that goes through the game's targeting manager
-- (which this mod also listens to, for pointing with the hand) UEVR needs the same lock a
-- second time and throws - right through the middle of the game's own function ("resource
-- deadlock would occur", 2026-12-07 14:50:40, and the buttons were dead afterwards). It can
-- happen on any touch where the game found its target by aim help and not by a direct line.
-- The UE4SS companion runs inside the game's own frame, outside that lock, so the touch now
-- only raises a counter on a marker and the companion presses "use" (AFVRBridge V309+).
-- With no companion, or an older one, use by touch stays off.
local USE=nil
do
    local BL=require("libs/abiotic_ue4ss_bridge")
    USE=BL.new({mark=BL.USE_MARK,name="use by touch",
        valid=function(o) return valid(o) end,key=function(o) return addr(o) end,
        log=function(m) log(m) end,
        pawn=function() return api:get_local_pawn(0) end,
        create=function(pawn) return u.create_component_of_class("Class /Script/Engine.SceneComponent",true,nil,false,pawn) end,
        scale=function(c,s) c:SetRelativeScale3D(u.vector(s)) end,
        place=function() end})
end
K.use={n=0,ready=false,check=0,owner=nil,asked=0,done=0,missed=0,waiting=nil}
-- is a companion there that knows the mark? looked at once a second until it is
local NEEDS_COMPANION=339 -- the lowest companion version this build works with (raise only when it must change)
-- V345: what the check found is also shown at the top of Start Here (it was a log line only)
local COMPANION_LIB=require("libs/abiotic_companion_status")
local function companion_told(state,version)
    local text=COMPANION_LIB.text(state,version,NEEDS_COMPANION)
    SHARED.afvr_companion_text=text
    pcall(function() require("libs/configui").setLabel("afvr_v345_companion",text) end)
end
local function use_ready(t)
    local s=K.use
    local c=USE:ensure()
    if not valid(c) then s.ready=false;return false end
    local key=addr(c)
    if s.owner~=key then s.owner=key;s.ready=false;s.n=0;s.done=0;s.waiting=nil;s.check=0;s.first=nil end
    if s.ready then return true end
    s.first=s.first or t
    if t<s.check then return false end
    s.check=t+1.0
    local ok,z=pcall(function() return tonumber(c.RelativeLocation.Z) end)
    if ok and z==309 then
        s.ready=true
        log("TOUCH: use by touch is on (the UE4SS companion presses the game's own \"use\")")
        -- V313: which companion is it? (it writes version - 300 into the marker's yaw; older ones write nothing)
        local okv,yaw=pcall(function() return tonumber(c.RelativeRotation.Yaw) end)
        local v=(okv and yaw and yaw>=1) and 300+math.floor(yaw+0.5) or nil
        s.version=v
        SHARED.afvr_companion_version=v -- V323: the melee script asks a V323+ companion for direct hits
        if v and v>=NEEDS_COMPANION then
            log("COMPANION CHECK | fine | UE4SS companion V"..v.." (this version needs V"..NEEDS_COMPANION.." or later)")
            companion_told("fine",v)
        else
            companion_told("old",v)
            log("COMPANION CHECK | TOO OLD | the UE4SS companion in the game folder is "..(v and ("V"..v) or "older than V313").." | this version needs V"..NEEDS_COMPANION.." | copy the ue4ss folder from REQUIRED_UE4SS_COMPANION into the game's Win64 folder and restart the game")
        end
    elseif not s.told and t>=(s.first or t)+20 then
        s.told=true
        companion_told("missing",nil)
        log("COMPANION CHECK | MISSING | no UE4SS companion answered in 20 s | it is required: install UE4SS, copy the ue4ss folder from REQUIRED_UE4SS_COMPANION into the game's Win64 folder and restart the game")
        log("TOUCH: use by touch waits for the UE4SS companion (AFVRBridge V309 or later). Without it things are used with the button, as always.")
    end
    return s.ready
end
local function press_button(pawn,t)
    local s=K.use
    if not use_ready(t) then return false,"no UE4SS companion that can press use" end
    local c=USE:ensure()
    s.n=s.n+1
    local ok,e=pcall(function() c:K2_SetRelativeLocation(u.vector({X=s.n,Y=s.done,Z=309}),false,hit,true) end)
    if not ok then return false,tostring(e) end
    s.asked=s.asked+1;s.waiting={n=s.n,till=t+1.0}
    return true,"asked the game (UE4SS companion)"
end
-- did the companion do it? (looked at while one is open; three unanswered = look for it again)
local function use_answer(t)
    local s=K.use
    local w=s.waiting
    if not w then return end
    local c=USE.component
    if not valid(c) then s.waiting=nil;return end
    local ok,y=pcall(function() return tonumber(c.RelativeLocation.Y) end)
    if ok and y and y>=w.n then
        s.done=y;s.waiting=nil;s.missed=0
        return
    end
    if t>=w.till then
        s.waiting=nil;s.missed=s.missed+1
        if s.missed<=3 then log("TOUCH: the UE4SS companion did not answer a use ("..s.missed..")") end
        if s.missed>=3 then s.ready=false;s.missed=0;s.check=t+5 end
    end
end
local function hand_busy()
    if type(SHARED.getHeldTrackingContext)~="function" then return false end
    local ok,_,_,_,_,category=pcall(SHARED.getHeldTrackingContext)
    return ok and (category=="ranged" or category=="melee")
end
-- V295: hand-operated interactions. Anything the game lets you "use" (buttons, levers, doors,
-- switches, containers, things to pick up) is used by TOUCHING it with an index finger -
-- either hand (V307: when it is what the game itself would use at that moment). The RIGHT hand not while it holds a weapon; the LEFT hand not while it holds
-- a gun's foregrip or a two-handed weapon. One use per touch: take the finger away to use it
-- again. Cost: one short trace per free hand 30 x a second while the game has something to
-- use in front of the hand (V307; before that, all the time), nothing while a menu is open.
local pawn_class=nil
local LH={}
local function left_tip_palm()
    local h=nil
    pcall(function() h=package.loaded["libs/hands"].getHandComponent(LEFT,"Arms") end)
    if not valid(h) then return nil end
    local k=tostring(addr(h))
    if LH.key~=k then
        LH.key=k;LH.bone=nil
        pcall(function()
            local n=tonumber(h:GetNumBones()) or 0
            local best=nil
            for i=0,n-1 do
                local b=h:GetBoneName(i);local name=nil
                pcall(function() name=b:to_string() end)
                name=tostring(name or b);local l=string.lower(name)
                local left=l:find("left",1,true) or l:match("_l$") or l:match("^l_") or l:match("_l_")
                if l:find("index",1,true) and left then best=name end -- the last one is the tip
            end
            if best then LH.bone=fname(best);log("TOUCH: the left index finger bone is "..best) end
        end)
    end
    if not LH.bone then return nil end
    local tip,palm=nil,nil
    pcall(function() tip=h:GetSocketLocation(LH.bone);palm=h:GetSocketLocation(fname("l_hand")) end)
    return tip,palm
end
local function tip_and_dir(side)
    local tip,palm=nil,nil
    if side==RIGHT then
        tip=fingertip()
        pcall(function() local tr=SHARED.afvrRightPalm and SHARED.afvrRightPalm();palm=tr and tr.Translation end)
    else tip,palm=left_tip_palm() end
    if not tip or not palm then return nil end
    tip,palm=xyz(tip),xyz(palm)
    local d={X=tip.X-palm.X,Y=tip.Y-palm.Y,Z=tip.Z-palm.Z}
    local n=math.sqrt(d.X*d.X+d.Y*d.Y+d.Z*d.Z)
    if n<=2 then return nil end
    return tip,{X=d.X/n,Y=d.Y/n,Z=d.Z/n}
end
-- may this be used by a touch? returns true and why.
-- V307: only what the game itself is aiming its "use" at right now (it looks every frame, from
-- the hand). The game's use function finds its target again by itself, so anything else could
-- only ever have used the wrong thing or nothing.
local function usable(actor,pawn)
    if not valid(actor) then return false end
    if addr(actor)==addr(pawn) then return false end
    local best=nil
    pcall(function() best=pawn.BestInteractable_InteractA end)
    if not (valid(best) and addr(best)==addr(actor)) then return false end
    if is_button(actor) then return true,"button" end
    if SHARED.afvr_touch_all==false then return false end
    -- never people or creatures (talking and trading stay on the button)
    if pawn_class==nil then pawn_class=u.get_class("Class /Script/Engine.Pawn") or false end
    if pawn_class then
        local okp,isp=pcall(function() return actor:is_a(pawn_class) end)
        if okp and isp==true then return false end
    end
    return true,"the game's own target"
end
K.hands={[RIGHT]={lost=0},[LEFT]={lost=0}}
local function touch_hand(side,t,pawn)
    local st=K.hands[side]
    local tip,dir=tip_and_dir(side)
    if not tip then st.state=nil;return end
    local a=u.vector(tip.X-dir.X*4,tip.Y-dir.Y*4,tip.Z-dir.Z*4)
    local b=u.vector(tip.X+dir.X*0.5,tip.Y+dir.Y*0.5,tip.Z+dir.Z*0.5)
    local color={R=0,G=0,B=0,A=0}
    local found,actor=false,nil
    pcall(function()
        found=ksys:SphereTraceSingle(pawn,a,b,1.2,0,false,{},0,hit,true,color,color,0.0)==true
        if found then actor=hit_actor(hit) end
    end)
    local can,why=false,nil
    if found and actor then can,why=usable(actor,pawn) end
    if can then
        local k=tostring(addr(actor))
        if st.state~=k then
            -- the same thing is not used twice within a moment (by the other hand either)
            if K.last_used==k and t-(K.last_used_at or -10)<0.6 then st.state=k;st.lost=0;return end
            st.state=k;st.lost=0
            local no=game_says_no(pawn)
            if no then
                K.touch_refused=K.touch_refused+1
                if K.touch_refused<=10 then log("TOUCH: not used, the game has the controls locked | "..no) end
                return
            end
            K.last_used=k;K.last_used_at=t
            local ok,how=press_button(pawn,t)
            if ok then
                -- V310: no buzz of our own here; what is felt is what the game itself plays for the use
                K.button_presses=K.button_presses+1
                if K.button_presses<=40 then
                    local n="?";pcall(function() n=actor:get_class():get_fname():to_string() end)
                    log("TOUCH use | "..(side==RIGHT and "right" or "left").." hand | "..n.." | "..tostring(why).." | "..tostring(how))
                end
            else
                K.touch_refused=K.touch_refused+1
            end
        else st.lost=0 end
    elseif st.state then
        -- one use per touch: the finger has to leave it for a moment
        st.lost=st.lost+0.033
        if st.lost>=0.25 then st.state=nil end
    end
    if found and not can and actor and (K.btn_log.n or 0)<12 then
        local n="?";pcall(function() n=actor:get_class():get_fname():to_string() end)
        if K.btn_log[n]==nil then
            K.btn_log[n]=true;K.btn_log.n=(K.btn_log.n or 0)+1
            log("TOUCH finger touched (nothing to use) | "..n)
        end
    end
end
local function read_best(pawn) return pawn.BestInteractable_InteractA end
local function button_frame(t)
    if K.touch_fuse then return end
    -- V345: the companion is looked for once a second until it answers, whether or not use by
    -- touch is switched on (melee, shots and throws need it too, and the menu shows the answer)
    if not K.use.ready and t>=(K.use.probe or 0) then K.use.probe=t+1.0;pcall(use_ready,t) end
    if SHARED.afvr_touch_buttons~=true then K.hands[RIGHT].state=nil;K.hands[LEFT].state=nil;return end
    if SHARED.afvr_touch==false or SHARED.afvr_menu_open==true then K.hands[RIGHT].state=nil;K.hands[LEFT].state=nil;return end
    if t<K.btn_next then return end
    K.btn_next=t+0.033
    ksys=ksys or u.find_default_instance("Class /Script/Engine.KismetSystemLibrary")
    hit=hit or u.get_reuseable_struct_object("ScriptStruct /Script/Engine.HitResult")
    local pawn=api:get_local_pawn(0)
    if not ksys or not hit or not valid(pawn) then return end
    -- V307: the finger traces are only needed while the game has something it would use, or
    -- while a touch is still open (so "take the finger away to use it again" still holds).
    -- The rest of the time this costs one read of the game's target, not two traces.
    pcall(use_answer,t)
    if not use_ready(t) then K.hands[RIGHT].state=nil;K.hands[LEFT].state=nil;return end
    local okb,best=pcall(read_best,pawn)
    if not (okb and valid(best)) and K.hands[RIGHT].state==nil and K.hands[LEFT].state==nil then
        K.trace_skips=K.trace_skips+1
        return
    end
    if not hand_busy() then touch_hand(RIGHT,t,pawn) else K.hands[RIGHT].state=nil end
    if SHARED.afvr_touch_left~=false and SHARED.afvr_support_active~=true and SHARED.afvr_two_hand_melee~=true then touch_hand(LEFT,t,pawn)
    else K.hands[LEFT].state=nil end
end

-- ---- two-hand grip feel ----------------------------------------------------
local function support_frame()
    local on=SHARED.afvr_support_active==true
    if on~=K.support then
        K.support=on
        if on then buzz(LEFT,0.05,180,0.6) else buzz(LEFT,0.03,240,0.3) end
    end
end

callbacks.on_pre_engine_tick(function()
    local t=now();local dt=math.min(0.1,t-K.last);K.last=t
    K.frame=K.frame+1
    REC:step(dt)
    pcall(support_frame)
    pcall(screen_frame,t)
    pcall(button_frame,t)
    if t>=K.report then
        K.report=t+30
        log(string.format("V156 | shots=%d | kick_frames=%d | rebased=%d | screen_presses=%d | button_presses=%d | touch_refused=%d | use_by_touch_ready=%s | asked=%d | done=%d | recoil_strength=%s | touch=%s",
            K.shots,K.kicks,K.rebases,K.screen_presses,K.button_presses,K.touch_refused,tostring(K.use.ready==true),K.use.asked,K.use.done,tostring(SHARED.afvr_recoil_strength),tostring(SHARED.afvr_touch)))
    end
    -- V159: applied here, once per frame (this script runs after the others).
    -- The per-eye render callback it used is gone (lag check).
    pcall(recoil_apply)
end)
callbacks.on_script_reset(function()
    pcall(function() if valid(K.proxy) and K.w_loc and K.base_loc then put(K.proxy,K.base_loc,K.base_rot) end end)
    pcall(function() local m=mouse();if m and m.setTouchProvider then m.setTouchProvider(nil) end end)
    SHARED.afvrOnShot=nil
end)
log("V156 ready | recoil kick on our gun | LEFT-hand buzz on the two-hand grip | finger touch off (screens and wall buttons)")
