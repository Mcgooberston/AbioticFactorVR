-- Windowed script CPU timings. They do not measure GPU time or engine work.
local M={}
function M.new()
    local self={windows={}}
    function self:add(stage,seconds)
        local ms=math.max(0,tonumber(seconds) or 0)*1000
        local w=self.windows[stage] or {count=0,total=0,max=0,over2=0,over5=0}
        self.windows[stage]=w
        w.count=w.count+1;w.total=w.total+ms;w.max=math.max(w.max,ms)
        if ms>2 then w.over2=w.over2+1 end
        if ms>5 then w.over5=w.over5+1 end
        -- V251: the performance monitor (off by default) gets the same reading
        local tap=self.tap
        if tap and tap.on then
            tap:add(stage,seconds)
            -- V254: the core's post tick is not seen by the profiler script: counted in the mod's total here
            if stage=="post" then tap:add("script:core (hands, weapons, HUD), post_engine_tick",seconds) end
        end
    end
    function self:frame(seconds)
        local ms=math.max(0,tonumber(seconds) or 0)*1000
        local w=self.frames or {count=0,total=0,max=0,over25=0}
        self.frames=w;w.count=w.count+1;w.total=w.total+ms;w.max=math.max(w.max,ms)
        if ms>25 then w.over25=w.over25+1 end
    end
    function self:report_and_reset()
        local parts={}
        -- V184: pawn_fast (the short pawn pass), hud_scan (a HUD pass that walked widgets), all_pre / all_post (every script together)
        for _,stage in ipairs({'pre','post','all_pre','all_post','pawn','pawn_fast','pawn_skim','pawn_walk','pawn_slice','pointer','hud','hud_scan','hud_slice','origin','grip','support','point_assist'}) do
            local w=self.windows[stage]
            if w then parts[#parts+1]=string.format('%s_count=%d avg_cpu_ms=%.3f max_cpu_ms=%.3f over2=%d over5=%d',stage,w.count,w.total/w.count,w.max,w.over2,w.over5) end
        end
        if self.frames then
            local w=self.frames
            parts[#parts+1]=string.format('game_count=%d avg_delta_ms=%.3f max_delta_ms=%.3f over25=%d',w.count,w.total/w.count,w.max,w.over25)
        end
        self.windows={};self.frames=nil
        return table.concat(parts,' | ')..' | GPU_time=not_measured'
    end
    return self
end
return M
