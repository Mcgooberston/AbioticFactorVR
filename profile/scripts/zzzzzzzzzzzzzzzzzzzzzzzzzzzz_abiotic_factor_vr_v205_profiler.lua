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
    local ok=pcall(function() uevr.params.functions.log_info(s) end)
    if not ok then print(s) end
end
local SHARED=_G.AbioticFactorVR_V38
if type(SHARED)~="table" then SHARED={};_G.AbioticFactorVR_V38=SHARED end
local real=uevr.sdk.callbacks
local clock=os.clock
local P={rows={},order={},frames=0,sum=0,worst=0,slow90=0,slow60=0,slow45=0,next=nil,window=60,lines=0}
SHARED.afvr_profile=P
local function short(src)
    src=tostring(src or "?"):gsub("\\","/")
    local name=src:match("([^/]+)%.lua$") or src
    name=name:gsub("^z+_",""):gsub("^abiotic_factor_vr_",""):gsub("^abiotic_","")
    return name
end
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
local NAMES=nil
pcall(function() NAMES=require("libs/abiotic_perf_names") end)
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
        local info=debug and debug.getinfo and debug.getinfo(2,"S") or nil
        local script=short(info and info.source or "?")
        -- V251: UEVR gives scripts no file name (every row was "?"). The callback
        -- is then named by the line its function starts on (libs/abiotic_perf_names.lua,
        -- written by the build from these same files).
        if script:find("?",1,true) or #script>60 then
            local own=nil
            pcall(function() own=debug.getinfo(fn,"S") end)
            local known=NAMES and NAMES[what] and own and NAMES[what][own.linedefined]
            script=known or "?"
        end
        local r=row_for(script,what)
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
        parts[#parts+1]=string.format("%s=%.2f (worst %.0f)",r.key,r.t*1000/P.frames,r.max*1000)
    end
    local avg=P.sum/P.frames
    local line=string.format("PROFILE | fps_avg=%.0f | frame_ms avg=%.1f worst=%.0f | frames slower than 90 fps=%.0f pct, than 60=%.0f pct, than 45=%.0f pct | mod_script_ms_per_frame=%.2f (%.0f pct of the frame) | graphics_preset=%s | costliest, ms per frame: %s",
        avg>0 and 1/avg or 0,avg*1000,P.worst*1000,100*P.slow90/P.frames,100*P.slow60/P.frames,100*P.slow45/P.frames,
        total*1000/P.frames,avg>0 and 100*(total/P.frames)/avg or 0,tostring(SHARED.afvr_graphics_choice or "?"),table.concat(parts," | "))
    for _,r in ipairs(P.order) do r.n=0;r.t=0;r.max=0 end
    P.frames=0;P.sum=0;P.worst=0;P.slow90=0;P.slow60=0;P.slow45=0
    return line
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
    end
end)
log("V205 ready | timing every script's per-frame work; one PROFILE line a minute")
