-- Reuse a cooked world-character shader, not a UI shader, on local meshes.
-- No material flags, global assets or transforms are mutated by this helper.
local M={}
-- V223: colour the game sets as a plain colour value, not a picture. A part
-- with no colour picture used to come out plain white ("missing texture").
local SKIP={'offset','fov','project','panini','position','scale','speed','direction','wind','rotation'}
function M.vector_kind(name)
    local n=tostring(name or ''):lower()
    for _,bad in ipairs(SKIP) do if n:find(bad,1,true) then return nil end end
    for _,glow in ipairs({'emissive','emission','glow'}) do if n:find(glow,1,true) then return 'glow' end end
    for _,word in ipairs({'color','colour','tint','albedo'}) do if n:find(word,1,true) then return 'colour' end end
    return nil
end
local function channel(v) v=tonumber(v);if v==nil or v~=v or v<0 then return 0 end;if v>1e6 then return 1e6 end;return v end
local function shade(v)
    local r,g,b=channel(v.r),channel(v.g),channel(v.b)
    local top=math.max(r,g,b)
    if top>1 then r,g,b=r/top,g/top,b/top end -- glow strengths go far above 1
    return r,g,b,top
end
-- vectors: {{name=,r=,g=,b=},...} nearest material first. Returns r,g,b,source or nil.
function M.pick_colour(vectors)
    local colour,glow=nil,nil
    for _,v in ipairs(vectors or {}) do
        local kind=M.vector_kind(v.name)
        if kind=='colour' and not colour then colour=v
        elseif kind=='glow' and not glow then local _,_,_,top=shade(v);if top>0.05 then glow=v end end
    end
    if colour then
        local r,g,b,top=shade(colour)
        local white=r>0.9 and g>0.9 and b>0.9
        if not (glow and (white or top<0.05)) then return r,g,b,'colour value '..tostring(colour.name) end
    end
    if glow then local r,g,b=shade(glow);return r,g,b,'glow value '..tostring(glow.name) end
    return nil
end
-- A picture that carries no colour of its own: plain white, or effect noise.
function M.plain_texture(texture_name)
    local n=tostring(texture_name or ''):lower()
    local leaf=n:match('([^/%.]+)$') or n
    if leaf:find('whitegeneric',1,true) or leaf=='t_white' or leaf=='white' or leaf:find('whitesquare',1,true) then return 'white' end
    if leaf:find('noise',1,true) or n:find('/particles/',1,true) then return 'noise' end
    return nil
end
function M.new(d)
    local self={seen={},parents={},candidates={},generation=0}
    function self:reset() self.seen={};self.parents={};self.candidates={};self.generation=self.generation+1;self.glass_probed=false;self.glass_assets=nil;self.glass_rejection_logged=false end
    local function root(material)
        local visited={}
        for _=1,8 do
            if not d.valid(material) then return nil end
            local key=d.key(material)
            if visited[key] then return nil end
            visited[key]=true
            local parent=d.property(material,'Parent')
            if not d.valid(parent) then return material end
            material=parent
        end
    end
    local function procedural_kind(material)
        local name=d.name(material):lower()
        if name:find('m_liquid',1,true) then return 'liquid' end
        if name:find('m_glass',1,true) then return 'glass' end
    end
    local function primary(material)
        local names,textures=d.names:get(material)
        local best,parameter,texture=0,nil,nil
        for _,name in ipairs(names) do
            local t=textures and textures[name]
            if d.valid(t) then
                local score=d.score(name,d.name(t))
                if score>best then best=score;parameter=name;texture=t end
            end
        end
        -- Glass dirt is a real colour texture, not a normal/mask. Use it only
        -- when glass has no ordinary albedo; never on skin or weapon shaders.
        if not parameter and procedural_kind(material)=='glass' then
            for _,name in ipairs(names) do
                if name:lower()=='dirttexture' and d.valid(textures and textures[name]) then
                    parameter=name;texture=textures[name];break
                end
            end
        end
        return parameter,texture,names,textures
    end
    local function vectors_of(material)
        if not d.vectors then return {} end
        local ok,list=pcall(d.vectors,material)
        return ok and type(list)=='table' and list or {}
    end
    -- Same shader on both sides, so the same colour names exist. Only colour
    -- and glow values go across: never the first-person view controls.
    -- Counts the values the new surface reads back, so a name the shader does
    -- not have is not counted as done.
    local function copy_colours(mid,list)
        local n=0
        for _,v in ipairs(list) do
            if M.vector_kind(v.name) then
                local r,g,b=channel(v.r),channel(v.g),channel(v.b)
                local set=pcall(function() mid:SetVectorParameterValue(d.fname(v.name),d.color(r,g,b,tonumber(v.a) or 1)) end)
                if set then
                    local read,back=pcall(function() return mid:K2_GetVectorParameterValue(d.fname(v.name)) end)
                    local same=false
                    if read and back~=nil then pcall(function()
                        same=math.abs((tonumber(back.R) or -9)-r)<0.01 and math.abs((tonumber(back.G) or -9)-g)<0.01 and math.abs((tonumber(back.B) or -9)-b)<0.01
                    end) end
                    -- black reads back the same whether or not the name exists
                    if same and (r+g+b)>0.02 then n=n+1 end
                end
            end
        end
        return n
    end
    local function describe(list)
        local out={}
        for i=1,math.min(#list,8) do local v=list[i]
            out[#out+1]=string.format('%s(%.2f,%.2f,%.2f)',tostring(v.name),channel(v.r),channel(v.g),channel(v.b)) end
        if #out==0 and list.unreadable then return 'not readable ('..tostring(list.unreadable):sub(1,80)..')' end
        return #out>0 and table.concat(out,';') or 'none'
    end
    function self:capture(component)
        if not d.valid(component) then return end
        local key=d.key(component)
        if self.seen[key] then return end
        local ok,materials=pcall(function() return component:GetMaterials() end)
        if not ok or not materials or #materials==0 then return end
        self.seen[key]=true
        for index=1,math.min(#materials,16) do
            local parent=materials[index]
            -- Borrow assets, never a MID owned by a pawn that may be destroyed.
            for _=1,8 do
                if not d.valid(parent) or not d.name(parent):find('MaterialInstanceDynamic ',1,true) then break end
                parent=d.property(parent,'Parent')
            end
            if d.valid(parent) and not self.parents[d.key(parent)] then
                self.parents[d.key(parent)]=true
                local base=root(parent)
                local skeletal=d.valid(base) and d.property(base,'bUsedWithSkeletalMesh')
                local domain=d.valid(base) and d.property(base,'MaterialDomain')
                local name=d.name(parent):lower()
                local parameter,_,names=primary(parent)
                local eligible=skeletal==true and domain==0 and parameter~=nil
                    and not name:find('fparms',1,true) and not name:find('fp_hands',1,true)
                d.log('WORLD SURFACE CANDIDATE: '..d.name(parent)..' | root='..d.name(base)
                    ..' | skeletal='..tostring(skeletal)..' | domain='..tostring(domain)
                    ..' | colour_parameter='..tostring(parameter)..' | accepted='..tostring(eligible))
                if eligible then
                    self.generation=self.generation+1
                    self.candidates[#self.candidates+1]={parent=parent,root=base,parameter=parameter,names=names}
                end
            end
        end
    end
    function self:tint(mesh,slot,original)
        local kind=procedural_kind(original)
        if not kind or not d.basic or not d.color then return nil end
        local ok,mid=pcall(function()
            local base=d.basic();if not d.valid(base) then error('safe tint parent unavailable') end
            local tint,source=nil,'neutral approximation'
            local material=original
            for _=1,8 do
                if not d.valid(material) then break end
                for _,name in ipairs({'LiquidColor','LiquidColour','GlassColor','TintColor','Color','BaseColor','TintColorAndOpacity'}) do
                    local got,value=pcall(function() return material:GetVectorParameterValue(d.fname(name)) end)
                    local good,r,g,b=pcall(function() return tonumber(value.R),tonumber(value.G),tonumber(value.B) end)
                    if got and good and r and g and b and r==r and g==g and b==b and r>=0 and g>=0 and b>=0 and r+g+b>0 and r<=1 and g<=1 and b<=1 then
                        tint=d.color(r,g,b,1);source='source vector '..name;break
                    end
                end
                if tint then break end
                material=d.property(material,'Parent')
            end
            if not tint then
                if kind=='glass' then tint=d.color(0.38,0.48,0.54,1)
                elseif d.name(original):lower():find('healing',1,true) then tint=d.color(0.12,0.55,0.22,1)
                else tint=d.color(0.30,0.46,0.62,1) end
            end
            local m=mesh:CreateDynamicMaterialInstance(slot,base,d.fname('None'))
            if not d.valid(m) then error('safe tint MID failed') end
            m:SetVectorParameterValue(d.fname('Color'),tint)
            d.log('ALIGNED PROCEDURAL SURFACE: slot='..slot..' | kind='..kind..' | tint='..source..' | opaque_safe_world_material | source_shader_reused=false')
            return m
        end)
        return ok and mid or nil
    end
    -- The game's shared cooked glass assets have their default world controls.
    -- Source MIDs carry runtime first-person projection overrides: never reuse
    -- those MIDs or copy their scalar/vector settings onto the corrected mesh.
    function self:glass(mesh,slot,original)
        if procedural_kind(original)~='glass' then return nil,'not_glass' end
        local parent=original
        for _=1,8 do
            if not d.valid(parent) then break end
            if not d.name(parent):find('MaterialInstanceDynamic ',1,true) then break end
            parent=d.property(parent,'Parent')
        end
        local candidates={}
        if d.valid(parent) then candidates[#candidates+1]=parent end
        if not self.glass_probed and d.lookup then
            self.glass_probed=true;self.glass_assets={}
            for _,path in ipairs({
                'MaterialInstanceConstant /Game/Textures/Glass/M_Glasses.M_Glasses',
                'MaterialInstanceConstant /Game/Textures/Glass/M_Glass_Dirty.M_Glass_Dirty'}) do
                local ok,v=pcall(d.lookup,path);if ok and d.valid(v) then self.glass_assets[#self.glass_assets+1]=v end
            end
        end
        for _,v in ipairs(self.glass_assets or {}) do candidates[#candidates+1]=v end
        for _,candidate in ipairs(candidates) do
            local base=root(candidate);local asset=d.name(candidate):lower();local root_asset=d.name(base):lower()
            local domain=d.valid(base) and tonumber(d.property(base,'MaterialDomain'))
            local blend=d.valid(base) and tonumber(d.property(base,'BlendMode'))
            local skeletal=d.valid(base) and d.property(base,'bUsedWithSkeletalMesh')==true
            local is_static=false;pcall(function() is_static=d.name(mesh:get_class()):lower():find('staticmeshcomponent',1,true)~=nil end)
            local shared_glass=(asset:find('/game/textures/glass/',1,true) or root_asset:find('/game/textures/glass/',1,true))
                and not asset:find('firstperson',1,true) and not asset:find('fparms',1,true)
                and not d.name(candidate):find('MaterialInstanceDynamic ',1,true)
            if shared_glass and domain==0 and (blend==2 or blend==5) and (skeletal or is_static) then
                local ok,mid=pcall(function()
                    local _,textures=d.names:get(original)
                    local names=d.names:get(candidate)
                    local m=mesh:CreateDynamicMaterialInstance(slot,candidate,d.fname('None'))
                    if not d.valid(m) then error('glass MID unavailable') end
                    local copied={}
                    for _,name in ipairs(names) do
                        if textures and d.valid(textures[name]) then
                            m:SetTextureParameterValue(d.fname(name),textures[name]);copied[name]=textures[name]
                        end
                    end
                    if next(copied) then
                        local _,bound=d.names:get(m,true)
                        for name,tex in pairs(copied) do
                            if not bound or not d.valid(bound[name]) or d.key(bound[name])~=d.key(tex) then error('glass texture readback failed: '..name) end
                        end
                    end
                    local tinted=0
                    local source_root=root(original)
                    if self.item_mode and d.valid(source_root) and d.valid(base) and d.key(source_root)==d.key(base) then tinted=copy_colours(m,vectors_of(original)) end
                    d.log('COOKED WORLD GLASS: slot='..slot..' | parent='..d.name(candidate)..' | blend='..blend..' | colours_copied='..tinted
                        ..' | skeletal='..tostring(skeletal)..' | original_MID_reused=false | source_projection_controls_copied=false | texture_binding_verified=true | visual_alignment=untested')
                    return m
                end)
                if ok then return mid,'cooked_world_glass' end
            end
        end
        if not self.glass_rejection_logged then
            self.glass_rejection_logged=true;d.log('COOKED WORLD GLASS unavailable: no loaded shared translucent shader compatible with this proxy; opaque fallback remains')
        end
        return nil,'no_compatible_cooked_glass'
    end
    -- V223: a part with no colour picture of its own. It gets the colour the
    -- game sets as a value, painted as a small one-colour picture on the same
    -- world shader as the rest of the item (so skinned guns work too); mid grey
    -- when the game gives no colour. Before, such parts were left plain white.
    function self:plain(mesh,slot,original,why,chosen)
        if not self.item_mode or not d.color then return nil end
        local list=vectors_of(original)
        local r,g,b,source=M.pick_colour(list)
        if not r then r,g,b,source=0.42,0.44,0.46,'none given, mid grey' end
        local ok,mid=pcall(function()
            local m,how=nil,nil
            if chosen and d.solid then
                local picture=nil;pcall(function() picture=d.solid(r,g,b) end)
                if d.valid(picture) then
                    m=mesh:CreateDynamicMaterialInstance(slot,chosen.parent,d.fname('None'))
                    if not d.valid(m) then error('MID creation failed') end
                    m:SetTextureParameterValue(d.fname(chosen.parameter),picture)
                    how='one-colour picture on the world shader'
                end
            end
            if not m then
                local is_static=false;pcall(function() is_static=d.name(mesh:get_class()):lower():find('staticmeshcomponent',1,true)~=nil end)
                local base=d.basic and d.basic()
                if not d.valid(base) or not (is_static or d.property(base,'bUsedWithSkeletalMesh')==true) then error('no plain surface fits this mesh') end
                m=mesh:CreateDynamicMaterialInstance(slot,base,d.fname('None'))
                if not d.valid(m) then error('plain MID failed') end
                m:SetVectorParameterValue(d.fname('Color'),d.color(r,g,b,1))
                how='plain engine surface'
            end
            d.log('ALIGNED COLOUR SURFACE: slot='..slot..' | why='..tostring(why)..' | '..how
                ..' | colour='..tostring(source)..string.format(' %.2f,%.2f,%.2f',r,g,b)
                ..' | game_material='..d.name(original)..' | shader='..d.name(root(original))
                ..' | colour_values='..describe(list))
            return m
        end)
        if not ok and self.plain_error~=tostring(mid) then self.plain_error=tostring(mid);d.log('ALIGNED COLOUR SURFACE unavailable: '..tostring(mid)) end
        return ok and mid or nil
    end
    function self:apply(mesh,slot,original)
        local glass,glass_reason=self:glass(mesh,slot,original)
        if glass then return glass,glass_reason end
        local parameter,texture,_,textures=primary(original)
        local chosen,same_shader=nil,false
        local source_root=root(original)
        for _,candidate in ipairs(self.candidates) do
            if d.valid(candidate.parent) then
                chosen=chosen or candidate
                if d.key(candidate.root)==d.key(source_root) then chosen=candidate;same_shader=true;break end
            end
        end
        local plain_kind=self.item_mode and parameter and M.plain_texture(d.name(texture)) or nil
        if not parameter or plain_kind=='noise' then
            local tinted=self:tint(mesh,slot,original)
            if tinted then return tinted,'safe_procedural_tint' end
            local plain=self:plain(mesh,slot,original,parameter and 'effect noise is not a colour picture' or 'no colour picture',chosen)
            if plain then return plain,'source_colour_plain' end
            if not parameter then return nil,'no_source_colour_texture_safe_world_fallback' end
        end
        if not chosen then
            local tinted=self:tint(mesh,slot,original)
            return tinted,tinted and 'safe_procedural_tint' or 'no_compatible_world_material'
        end
        local ok,result=pcall(function()
            local mid=mesh:CreateDynamicMaterialInstance(slot,chosen.parent,d.fname('None'))
            if not d.valid(mid) then error('MID creation failed') end
            -- Transfer only actual texture parameters shared by the two shaders.
            -- Never copy first-person scalar/vector controls to the world shader.
            for _,name in ipairs(chosen.names) do
                if name~=chosen.parameter and textures and d.valid(textures[name]) then
                    mid:SetTextureParameterValue(d.fname(name),textures[name])
                end
            end
            -- V223: a white picture is coloured by a colour value in the game.
            -- Bring the game's colour and glow values across (same shader only).
            local copied,list=0,{}
            if self.item_mode then
                list=vectors_of(original)
                if same_shader then copied=copy_colours(mid,list) end
                -- A white picture whose colour value did not go across: paint
                -- the game's colour as the picture instead.
                if plain_kind=='white' and copied==0 and d.solid then
                    local r,g,b=M.pick_colour(list)
                    if r then
                        local picture=nil;pcall(function() picture=d.solid(r,g,b) end)
                        if d.valid(picture) then texture=picture end
                    end
                end
            end
            mid:SetTextureParameterValue(d.fname(chosen.parameter),texture)
            self.last_copied=copied;self.last_values=(plain_kind or copied>0) and describe(list) or nil
            -- This is a fresh native readback of this slot's MID, not discovery
            -- of the source texture. Do not retain destroyed proxy MIDs in cache.
            local _,bound=d.names:get(mid,true)
            if not bound or not d.valid(bound[chosen.parameter])
                or d.key(bound[chosen.parameter])~=d.key(texture) then
                error('texture binding readback failed')
            end
            d.log('ALIGNED SURFACE: slot='..slot..' | parent='..d.name(chosen.parent)
                ..' | parameter='..chosen.parameter..' | texture='..d.name(texture)
                ..' | binding_verified=true | skeletal_usage=true | visual_alignment=untested'
                ..' | colours_copied='..tostring(self.last_copied or 0)
                ..(self.last_values and (' | colour_values='..self.last_values) or ''))
            return mid
        end)
        if not ok then return nil,tostring(result) end
        return result
    end
    return self
end
return M
