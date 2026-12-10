if not pcall(require,"libs/abiotic_build") or type(rawget(_G,"AFVR_LOG_INFO"))~="function" then rawset(_G,"AFVR_LOG_INFO",function(s) uevr.params.functions.log_info(s) end) end -- V344: one log for every script (libs/abiotic_build.lua)
-- Abiotic Factor VR V205: what the whole mod costs, and your frame rate.
-- This script loads first. Every other script registers its per-frame work
-- through uevr.sdk.callbacks; here that table is stood in for by one that times
-- each registered function (two clock reads per call). Once a minute the log
-- gets:
--   PROFILE | fps ... | the mod's script time per frame | the costliest parts
-- The clock has 1 ms steps, so single calls are coarse; the per-frame averages
-- over a minute are good. Script time only: the game's own work and the
-- graphics card are not in it (the frame-rate numbers show the total).
-- Off: _G.AbioticFactorVR_V38.afvr_profiler=false (timing stops, nothing logged).
local TAG="[AbioticFactorVR-V205-Profiler] "
local function log(m)
    local s=TAG..tostring(m)
    local ok=pcall(function() AFVR_LOG_INFO(s) end)
    if not ok then print(s) end
end
local SHARED=_G.AbioticFactorVR_V38
if type(SHARED)~="table" then SHARED={};_G.AbioticFactorVR_V38=SHARED end
local real=uevr.sdk.callbacks
local real_api=uevr.api -- V329: for the frame pacing plugin
local clock=os.clock
local P={rows={},order={},frames=0,sum=0,worst=0,slow90=0,slow60=0,slow45=0,next=nil,window=60,lines=0}
SHARED.afvr_profile=P
local function row_for(script,what)
    local key=script..":"..what
    local r=P.rows[key]
    if not r then
        r={key=key,n=0,t=0,max=0,perf="script:"..(script=="?" and "all scripts, " or script..", ")..what}
        P.rows[key]=r;P.order[#P.order+1]=r
    end
    return r
end
-- V251: the performance monitor (Performance page, off by default) is given every reading too
local PERF=nil
pcall(function() PERF=require("libs/abiotic_perf").shared() end)
local function done(r,t0,...)
    local dt=clock()-t0
    r.n=r.n+1;r.t=r.t+dt
    if dt>r.max then r.max=dt end
    if PERF and PERF.on then PERF:add(r.perf,dt) end
    return ...
end
local proxy=setmetatable({},{__index=function(t,k)
    local reg=real[k]
    if type(reg)~="function" then return reg end
    local what=tostring(k):gsub("^on_","")
    local f=function(fn)
        if type(fn)~="function" then return reg(fn) end
        -- V307: UEVR's Lua has no "debug" library, so a callback cannot be traced back to
        -- its script (confirmed in the running game; every row has always been "?"). The two
        -- attempts to name them (file name, V205; line number, V251) are gone. The parts of
        -- the mod that matter are timed by name through libs/abiotic_perf.lua instead.
        local r=row_for("?",what)
        return reg(function(...)
            if SHARED.afvr_profiler==false and not (PERF and PERF.on) then return fn(...) end
            return done(r,clock(),fn(...))
        end)
    end
    rawset(t,k,f)
    return f
end})
local how="callbacks table"
local swapped=pcall(function() uevr.sdk.callbacks=proxy end) and rawequal(uevr.sdk.callbacks,proxy)
if not swapped then
    -- V206: UEVR's own tables refuse the swap (seen on both PCs). Then the name
    -- "uevr" itself is given a stand-in that passes everything through except
    -- sdk.callbacks. Every script after this one reads uevr through the name.
    how="uevr name"
    pcall(function()
        local real_uevr=uevr
        local real_sdk=real_uevr.sdk
        local sdk=setmetatable({callbacks=proxy},{__index=function(_,k) return real_sdk[k] end})
        local stand_in=setmetatable({sdk=sdk},{__index=function(_,k) return real_uevr[k] end,__newindex=function(_,k,v) real_uevr[k]=v end})
        _G.uevr=stand_in
        SHARED.afvr_real_uevr=real_uevr
    end)
    swapped=pcall(function() return uevr.sdk.callbacks end) and rawequal(uevr.sdk.callbacks,proxy)
        and pcall(function() return uevr.params.functions.log_info end) and uevr.params~=nil and uevr.api~=nil
    if not swapped and SHARED.afvr_real_uevr then pcall(function() _G.uevr=SHARED.afvr_real_uevr end) end
end
if not swapped then log("not available here (UEVR does not let its callback table be stood in for); nothing is timed");return end
log("timing through the "..how)

function P.report()
    if P.frames<1 then return nil end
    local total=0
    for _,r in ipairs(P.order) do total=total+r.t end
    local list={}
    for _,r in ipairs(P.order) do if r.n>0 then list[#list+1]=r end end
    table.sort(list,function(a,b) return a.t>b.t end)
    local parts={}
    for i=1,math.min(12,#list) do
        local r=list[i]
        -- V344: UEVR does not say which script a callback belongs to; the row is for all of them
        parts[#parts+1]=string.format("%s=%.2f (worst %.0f)",(tostring(r.key):gsub("^%?:","all scripts, ")),r.t*1000/P.frames,r.max*1000)
    end
    local avg=P.sum/P.frames
    local line=string.format("PROFILE | fps_avg=%.0f | frame_ms avg=%.1f worst=%.0f | frames slower than 90 fps=%.0f pct, than 60=%.0f pct, than 45=%.0f pct | mod_script_ms_per_frame=%.2f (%.0f pct of the frame) | graphics_preset=%s | costliest, ms per frame: %s",
        avg>0 and 1/avg or 0,avg*1000,P.worst*1000,100*P.slow90/P.frames,100*P.slow60/P.frames,100*P.slow45/P.frames,
        total*1000/P.frames,avg>0 and 100*(total/P.frames)/avg or 0,tostring(SHARED.afvr_graphics_choice or "?"),table.concat(parts," | "))
    for _,r in ipairs(P.order) do r.n=0;r.t=0;r.max=0 end
    P.frames=0;P.sum=0;P.worst=0;P.slow90=0;P.slow60=0;P.slow45=0
    return line
end
-- V329: FRAME PACING. plugins/abiotic_frames.dll reads the high-resolution counter every game
-- tick and every presented picture (the script clock above has 1 ms steps and only sees the
-- mod's own scripts). Once a minute its numbers are asked for and written to the log.
local FP={asked=0,answered=0,lines=0,told=false}
-- V333: no percent sign may ever reach the log: UEVR's log call reads the text as a format
-- (the first line said "1603w" where "1% low" was meant).
local function frame_pacing_line(data)
    local v={}
    for n in tostring(data or ""):gmatch("%d+") do v[#v+1]=tonumber(n) end
    if #v<16 or v[2]<1 then return nil end
    local function ms(us) return us/1000 end
    return string.format("FRAME PACING | fps_avg=%.1f | frame_ms usual=%.2f | 1 frame in 100 is slower than %.2f ms (1 pct low = %.0f fps) | longest=%.1f ms (%.0f s ago) | hitches: over 25 ms=%d, over 50 ms=%d, over 100 ms=%d | the game's own tick ms avg=%.2f longest=%.1f | pictures presented=%d, gap ms avg=%.2f longest=%.1f, gaps over 25 ms=%d | frames=%d over %.0f s",
        v[3]>0 and 1e6/v[3] or 0,ms(v[4]),ms(v[5]),v[5]>0 and 1e6/v[5] or 0,ms(v[6]),v[10]/1000,v[7],v[8],v[9],
        ms(v[11]),ms(v[12]),v[13],ms(v[14]),ms(v[15]),v[16],v[2],v[1]/1000)
end
P.frame_pacing_line=frame_pacing_line
pcall(function()
    if real.on_lua_event then
        real.on_lua_event(function(name,data)
            if name~="AFVR329_FRAMES" then return end
            FP.answered=FP.answered+1
            local line=frame_pacing_line(data)
            if line and FP.lines<240 then FP.lines=FP.lines+1;log(line) end
        end)
    end
end)
local function ask_frame_pacing()
    if FP.asked>=2 and FP.answered==0 then
        if not FP.told then FP.told=true;log("FRAME PACING | no answer from plugins/abiotic_frames.dll (not installed?); the PROFILE line's 1 ms numbers are all there is") end
        return
    end
    FP.asked=FP.asked+1
    pcall(function() real_api:dispatch_custom_event("AFVR329_FRAMES","") end)
end
-- registered on the real table: the profiler's own work is not counted
real.on_pre_engine_tick(function(_,delta)
    if SHARED.afvr_profiler==false then return end
    local dt=tonumber(delta) or 0
    if dt<=0 or dt>1 then return end   -- loading screens and pauses are not frames
    P.frames=P.frames+1;P.sum=P.sum+dt
    if dt>P.worst then P.worst=dt end
    if dt>1/86 then P.slow90=P.slow90+1 end
    if dt>1/57 then P.slow60=P.slow60+1 end
    if dt>1/43 then P.slow45=P.slow45+1 end
    local now=clock()
    P.next=P.next or now+P.window
    if now>=P.next then
        P.next=now+P.window
        local line=P.report()
        if line and P.lines<240 then P.lines=P.lines+1;log(line) end
        ask_frame_pacing()
    end
end)
log("V205 ready | timing every script's per-frame work; one PROFILE line a minute")
