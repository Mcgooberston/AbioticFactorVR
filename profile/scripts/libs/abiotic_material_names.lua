-- Read actual reflected names once per material; never guess shader controls.
local M={}
function M.new(callbacks,dispatch,log,options)
    options=options or {}
    local self={cache={},textures={},replies={},serial=0,order={},cache_count=0,cache_limit=math.max(1,math.floor(tonumber(options.cache_limit) or 512)),requests=0,hits=0}
    if callbacks.on_lua_event then callbacks.on_lua_event(function(name,data)
        if name~='AFVR60_MATERIAL_NAMES' or type(data)~='string' then return end
        local token,body=data:match('^(%d+)\n(.*)$');if not token then return end
        self.replies[token]=body
    end) end
    function self:get(material,uncached)
        local name=material:get_full_name()
        if not uncached and self.cache[name] then self.hits=self.hits+1;return self.cache[name],self.textures[name] end
        self.requests=self.requests+1;self.serial=self.serial+1;local token=tostring(self.serial)
        local address=nil;pcall(function() address=material:get_address() end)
        dispatch('AFVR60_MATERIAL_REQUEST',token..'\n'..(address and ('@'..string.format('%.0f',address)) or name))
        local body=self.replies[token];self.replies[token]=nil
        local names,seen,objects={},{},{}
        if body then
            for line in body:gmatch('[^\n]+') do
                local kind,param,address=line:match('^([TS])\t([^\t]+)\t(%d+)$')
                if not kind then kind,param=line:match('^([TS])\t([^\t]+)$') end
                if kind=='T' and (not seen[param] or not objects[param]) and #names<64 then
                    if not seen[param] then names[#names+1]=param;seen[param]=true end
                    local object=nil
                    if tonumber(address or '0')>0 then pcall(function() object=uevr.api:to_uobject(tonumber(address)) end) end
                    if object then objects[param]=object end
                    if options.verbose then
                        local asset='unavailable';if object then pcall(function() asset=object:get_full_name() end) end
                        log('MATERIAL DIRECT TEXTURE: '..param..' | available='..tostring(object~=nil)..' | asset='..asset) end
                end
            end
        end
        if not uncached then
            if not self.cache[name] then
                if self.cache_count>=self.cache_limit then
                    local oldest=table.remove(self.order,1);self.cache[oldest]=nil;self.textures[oldest]=nil;self.cache_count=self.cache_count-1
                end
                self.order[#self.order+1]=name;self.cache_count=self.cache_count+1
            end
            self.cache[name]=names;self.textures[name]=objects
        end
        if options.verbose then log('MATERIAL TEXTURE NAMES: '..name..' | count='..#names..' | bridge_reply='..tostring(body~=nil)) end
        return names,objects
    end
    return self
end
function M.colour_score(parameter,texture_name)
    local param=parameter:lower()
    local name=(parameter..' '..texture_name):lower()
    for _,bad in ipairs({'normal','rough','mask','metallic','occlusion','opacity','emissive','specular','cubemap','reflection','height','displace'}) do
        if param:find(bad,1,true) then return 0 end
    end
    local leaf=texture_name:lower():match('([^/]+)$') or texture_name:lower()
    for _,channel in ipairs({'_normal','_roughness','_metallic','_occlusion','_opacity','_emissive'}) do if leaf:find(channel,1,true) then return 0 end end
    if texture_name:lower():match('_n[%.%s_]') or texture_name:lower():match('_orm[%.%s_]') or texture_name:lower():match('_rma[%.%s_]') then return 0 end
    for _,good in ipairs({'basecolor','base color','basecolour','base colour','albedo','diffuse'}) do
        if name:find(good,1,true) then return 100 end
    end
    if name:find('color',1,true) or name:find('colour',1,true) then return 80 end
    if texture_name:lower():match('_d[%.%s_]') or texture_name:lower():match('_bc[%.%s_]') then return 60 end
    -- Abiotic's actual colour slots in V61's log are named simply Texture.
    if parameter:lower()=='texture' and texture_name:find('Texture2D ',1,true)==1 then return 50 end
    return 0
end
return M
