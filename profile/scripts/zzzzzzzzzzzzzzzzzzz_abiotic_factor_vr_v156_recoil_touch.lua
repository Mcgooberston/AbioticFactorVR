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
    local ok=pcall(function() uevr.params.functions.log_info(s) end)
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
    shots=0,kicks=0,rebases=0,support=false,touch=TL.new(),screen_presses=0,button_presses=0,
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
        log(string.format("RECOIL | %s | barrel=%s",tostring(asset):match("[^/%.]+$") or tostring(asset),
            K.barrel and string.format("%.0f,%.0f,%.0f",K.barrel.X,K.barrel.Y,K.barrel.Z) or "no muzzle socket (no kick)"))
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
local function hit_actor(h)
    local a=nil
    pcall(function() if h.HitObjectHandle~=nil and h.HitObjectHandle.ReferenceObject~=nil then a=h.HitObjectHandle.ReferenceObject end end)
    if not valid(a) then pcall(function() a=h.Actor;if a and a.Get then a=a:Get() end end) end
    if not valid(a) then pcall(function() local c=h.Component;if c and c.Get then c=c:Get() end;a=c and c:GetOwner() end) end
    return valid(a) and a or nil
end
local function hit_component(h)
    local c=nil
    pcall(function() c=h.Component;if c and c.Get then c=c:Get() end end)
    return valid(c) and c or nil
end
local function press_button(actor,comp)
    local pawn=api:get_local_pawn(0)
    if not valid(pawn) then return false,"no pawn" end
    if not valid(comp) then pcall(function() comp=actor.RootComponent end) end
    local ok,e=pcall(function()
        pawn.BestInteractable_InteractA=actor
        pawn.BestInteractableComponent=comp
        pawn:Local_TryInteraction(false,true)
    end)
    return ok,ok and "game use" or tostring(e)
end
local function hand_busy()
    if type(SHARED.getHeldTrackingContext)~="function" then return false end
    local ok,_,_,_,_,category=pcall(SHARED.getHeldTrackingContext)
    return ok and (category=="ranged" or category=="melee")
end
local function button_frame(t)
    -- V157: off ("not necessary": few things in the game to push); kept for later
    if SHARED.afvr_touch_buttons~=true then K.btn.state=nil;return end
    if SHARED.afvr_touch==false or SHARED.afvr_menu_open==true or hand_busy() then K.btn.state=nil;return end
    if t<K.btn_next then return end
    K.btn_next=t+0.033
    local tip=fingertip();if not tip then return end
    tip=xyz(tip)
    -- the finger's direction: from the palm to the tip
    local dir=nil
    pcall(function()
        local tr=SHARED.afvrRightPalm and SHARED.afvrRightPalm()
        local p=tr and xyz(tr.Translation)
        if p then
            local d={X=tip.X-p.X,Y=tip.Y-p.Y,Z=tip.Z-p.Z}
            local n=math.sqrt(d.X*d.X+d.Y*d.Y+d.Z*d.Z)
            if n>2 then dir={X=d.X/n,Y=d.Y/n,Z=d.Z/n} end
        end
    end)
    if not dir then return end
    ksys=ksys or u.find_default_instance("Class /Script/Engine.KismetSystemLibrary")
    hit=hit or u.get_reuseable_struct_object("ScriptStruct /Script/Engine.HitResult")
    local pawn=api:get_local_pawn(0)
    if not ksys or not hit or not valid(pawn) then return end
    local a=u.vector(tip.X-dir.X*4,tip.Y-dir.Y*4,tip.Z-dir.Z*4)
    local b=u.vector(tip.X+dir.X*0.5,tip.Y+dir.Y*0.5,tip.Z+dir.Z*0.5)
    local color={R=0,G=0,B=0,A=0}
    local found,actor,comp=false,nil,nil
    pcall(function()
        found=ksys:SphereTraceSingle(pawn,a,b,1.2,0,false,{},0,hit,true,color,color,0.0)==true
        if found then actor=hit_actor(hit);comp=hit_component(hit) end
    end)
    local button=found and is_button(actor)
    if button then
        local k=tostring(addr(actor))
        if K.btn.state~=k then
            K.btn.state=k;K.btn.lost=0
            local ok,why=press_button(actor,comp)
            buzz(RIGHT,0.04,180,0.7)
            K.button_presses=K.button_presses+1
            local n="?";pcall(function() n=actor:get_fname():to_string() end)
            log("TOUCH button press | "..n.." | ok="..tostring(ok).." | "..tostring(why))
        else K.btn.lost=0 end
    elseif K.btn.state then
        -- one press per push: the finger has to leave the button for a moment
        K.btn.lost=K.btn.lost+0.033
        if K.btn.lost>=0.25 then K.btn.state=nil end
    end
    if found and not button and actor and (K.btn_log.n or 0)<12 then
        local n="?";pcall(function() n=actor:get_class():get_fname():to_string() end)
        if K.btn_log[n]==nil then
            K.btn_log[n]=true;K.btn_log.n=(K.btn_log.n or 0)+1
            log("TOUCH finger touched (not a button) | "..n)
        end
    end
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
        log(string.format("V156 | shots=%d | kick_frames=%d | rebased=%d | screen_presses=%d | button_presses=%d | recoil_strength=%s | touch=%s",
            K.shots,K.kicks,K.rebases,K.screen_presses,K.button_presses,tostring(SHARED.afvr_recoil_strength),tostring(SHARED.afvr_touch)))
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
