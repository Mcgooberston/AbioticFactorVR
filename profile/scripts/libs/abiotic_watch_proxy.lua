-- Local body and live face; the game's source components keep gameplay ownership.
local M={}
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
