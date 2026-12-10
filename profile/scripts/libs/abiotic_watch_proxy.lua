-- Local body and live face; the game's source components keep gameplay ownership.
local M={}
-- V343 ("watch didnt turn on when I looked at it"): is the watch being looked at?
-- V335 asked for it within 21 degrees of the MIDDLE of the headset's view. A watch is read with
-- the eyes turned down: held up at 30 cm it is usually 25 to 40 degrees below the middle, so a
-- normal glance never counted. The 2026-12-10 log shows it: on only three times, each with the
-- arm stretched out 52 to 66 cm ahead - twice while the hand held the forklift's wheel.
-- Now: up to 28 degrees to either side, from 18 degrees above to 52 below the middle, and its
-- face turned to you within about 53 degrees. Once lit the limits are wider (no flicker at the edge).
-- dx,dy,dz: head -> watch (any unit); f, r, u: the head's forward / right / up; n: the face's normal.
-- Returns seen, how far, degrees to the side, degrees up (minus = below), how square (0..1).
M.LOOK={far_cm=75,side=28,up=18,down=52,square=0.6,keep={side=40,up=28,down=62,square=0.35}}
function M.looked_at(dx,dy,dz,f,r,u,n,on)
    local far=math.sqrt(dx*dx+dy*dy+dz*dz)
    if far<1e-6 then return false,0 end
    local L=on and M.LOOK.keep or M.LOOK
    local a=(dx*f.X+dy*f.Y+dz*f.Z)/far
    local b=(dx*r.X+dy*r.Y+dz*r.Z)/far
    local c=(dx*u.X+dy*u.Y+dz*u.Z)/far
    local atan=math.atan2 or math.atan
    local side=math.deg(atan(math.abs(b),a))
    local up=math.deg(atan(c,math.sqrt(a*a+b*b)))
    local square=math.abs(dx*n.X+dy*n.Y+dz*n.Z)/far
    local seen=a>0 and side<=L.side and up<=L.up and up>=-L.down and square>=L.square
    return seen,far,side,up,square
end
function M.new(d)
    local self={mode="native"}
    local function visibility(c,hidden)
        c:SetVisibility(not hidden,false);c:SetHiddenInGame(hidden,false)
        c:SetRenderInMainPass(not hidden)
    end
    -- V269: the game's own watch body is kept from the picture by its render passes only. Its
    -- visible / hidden-in-game flags stay the game's: the game's UpdateWristWatchWidgetVisibility
    -- collapses the watch-face widget whenever FPWristwatch.IsVisible() is false (FModel,
    -- Abiotic_PlayerCharacter), and that widget is the one our face shows.
    local function passes_off(c)
        c:SetRenderInMainPass(false)
        pcall(function() c:SetRenderInDepthPass(false) end)
        pcall(function() c:SetCastShadow(false) end)
    end
    M.passes_off=passes_off
    function self:destroy()
        local p=self.current;if not p then return end
        self.current=nil
        if d.valid(p.face) then pcall(function() p.face:SetWidget(nil) end) end
        for _,c in pairs({face=p.face,body=p.body}) do if d.valid(c) then pcall(d.destroy,c) end end
        for _,v in ipairs(p.sources) do if d.valid(v.component) then
            pcall(function()
                if v.component~=p.source_face and v.flags_touched then
                    v.component:SetVisibility(v.visible,false)
                    v.component:SetHiddenInGame(v.hidden,false)
                end
                v.component:SetRenderInMainPass(v.main)
                if v.depth~=nil then pcall(function() v.component:SetRenderInDepthPass(v.depth) end) end
                if v.shadow~=nil then pcall(function() v.component:SetCastShadow(v.shadow) end) end
                if v.tick~=nil then v.component:SetComponentTickEnabled(v.tick) end
            end)
        end end
    end
    function self:ensure(source,face)
        local p=self.current
        if p and d.address(p.source)==d.address(source) and d.address(p.source_face)==d.address(face)
            and d.valid(p.body) and d.valid(p.face) then return p end
        self:destroy()
        if self.failed_at and os.clock()-self.failed_at<2 then return nil end
        if not d.valid(source) or not d.valid(face) then return nil end
        p={source=source,source_face=face,sources={}}
        local ok,err=pcall(function()
            local widget=face:GetUserWidgetObject()
            if not d.valid(widget) then error('live watch widget unavailable') end
            p.body=d.create_body(source)
            if not d.valid(p.body) then error('watch body creation failed') end
            p.face=d.create_face(widget,face)
            if not d.valid(p.face) then error('watch face creation failed') end
            if p.face:K2_AttachTo(p.body,d.none,0,false)==false then error('watch face attachment failed') end
            for _,c in ipairs({source,face}) do
                p.sources[#p.sources+1]={component=c,visible=c:IsVisible(),hidden=c.bHiddenInGame==true,main=c.bRenderInMainPass~=false}
            end
            pcall(function() p.sources[1].depth=source.bRenderInDepthPass~=false;p.sources[1].shadow=source.CastShadow~=false end)
            local face_state=p.sources[2]
            pcall(function() face_state.tick=face:IsComponentTickEnabled() end)
            passes_off(source)
            -- Preserve the game's visibility/hidden flags as the native toggle
            -- signal. Only suppress this original component's render pass.
            face:SetRenderInMainPass(false)
            if face_state.tick~=nil then face:SetComponentTickEnabled(false) end
        end)
        self.current=p
        if not ok then self.failed_at=os.clock();self:destroy();d.log('WATCH SNAP: '..tostring(err));return nil end
        self.failed_at=nil
        self:sync_face_visibility()
        d.log('WATCH SNAP: local body and live face created; native transforms isolated')
        return p
    end
    function self:set_face_mode(mode)
        self.mode=(mode=='on' or mode=='off') and mode or 'native'
        self:sync_face_visibility()
    end
    function self:sync_face_visibility()
        local p=self.current;if not p or not d.valid(p.face) then return end
        local open=self.mode=='on'
        if self.mode=='native' and d.valid(p.source_face) then
            local ok,value=pcall(function()
                local source=p.source_face
                if not source:IsVisible() or source.bHiddenInGame==true then return false end
                local widget=source:GetUserWidgetObject()
                if d.valid(widget) and widget.GetVisibility then
                    local state=widget:GetVisibility()
                    if state==1 or state==2 then return false end -- Collapsed/Hidden
                end
                return true
            end)
            open=ok and value==true
        elseif open and d.valid(p.source_face) then
            -- V269: face asked on ("on" mode, or the V266 force while the game says "viewing"):
            -- a collapsed game widget would draw nothing on our face, so it is made visible.
            pcall(function()
                local widget=p.source_face:GetUserWidgetObject()
                if d.valid(widget) and widget.GetVisibility then
                    local state=widget:GetVisibility()
                    if state==1 or state==2 then widget:SetVisibility(0);if d.log then d.log('WATCH FACE: the game\'s face widget was collapsed; made visible for the face you see') end end
                end
            end)
        end
        -- Rendering, ticking and offscreen redraw all stop while closed.
        if p.face_open~=open then
            visibility(p.face,not open)
            pcall(function() p.face:SetComponentTickEnabled(open) end)
            pcall(function() p.face:SetTickWhenOffscreen(false) end)
            if open then pcall(function() p.face:RequestRedraw() end) end
            p.face_open=open
        end
        return open
    end
    function self:hide_sources()
        local p=self.current;if not p then return end
        for _,v in ipairs(p.sources) do if d.valid(v.component) then
            local c=v.component
            if c==p.source_face then
                if c.bRenderInMainPass~=false then pcall(function() c:SetRenderInMainPass(false) end) end
            elseif c.bRenderInMainPass~=false then pcall(passes_off,c) end
        end end
    end
    return self
end
return M
