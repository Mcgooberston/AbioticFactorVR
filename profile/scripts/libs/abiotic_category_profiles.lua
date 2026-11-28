-- Complete category fits: XYZ/PYR/scale from one explicitly saved source.
local catalog=require('libs/abiotic_profile_catalog')
local M={tags=catalog.tags,known=catalog.known}
function M.rotation(v)
 if type(v)~='table' then return nil end
 local r={};for _,k in ipairs({'Pitch','Yaw','Roll'}) do local n=tonumber(v[k]);if not n or n~=n or math.abs(n)>10000 then return nil end;r[k]=n end;return r
end
function M.xyz(v)
    if type(v)~='table' then return nil end
    local out={}
    for _,axis in ipairs({'X','Y','Z'}) do
        local n=tonumber(v[axis]);if not n or n~=n or math.abs(n)>10000 then return nil end
        out[axis]=n
    end
    return out
end
-- Mode of complete saved XYZ triples, quantized to 1 mm. Each exact item votes
-- once; auto-generated profiles and weapons never vote. No per-frame work.
function M.common_xyz(profiles,classify)
 local bins={}
 for key,p in pairs(profiles) do
  local xyz=type(p)=='table' and p.explicit_saved==true and M.xyz(p.location)
  local tag=xyz and classify(p,key)
  if xyz and type(tag)=='string' and tag:sub(1,5)=='item_' then
   local q={};for _,axis in ipairs({'X','Y','Z'}) do q[axis]=math.floor(xyz[axis]*10+0.5)/10 end
   local id=string.format('%.1f,%.1f,%.1f',q.X,q.Y,q.Z)
   local b=bins[id];if not b then b={location=q,count=0,source_asset=key,id=id};bins[id]=b end
   b.count=b.count+1;if key<b.source_asset then b.source_asset=key end
  end
 end
 local best
 for _,b in pairs(bins) do
  if not best or b.count>best.count or (b.count==best.count and b.id<best.id) then best=b end
 end
 return best
end
function M.new(saved,profiles,classify,preferred)
    local self={saved={},looked={}}
    local generic=type(saved)=='table' and saved.__generic_xyz_v77
    if type(generic)=='table' and M.xyz(generic.location) then
        self.saved.__generic_xyz_v77={location=M.xyz(generic.location),source_asset=generic.source_asset,explicit_generic=true}
    end
    -- Upgrade old XYZ seeds using that very same saved exact fit, including rotation.
    for tag,seed in pairs(type(saved)=='table' and saved or {}) do
        if tostring(tag):sub(1,2)~='__' then
        local p=type(seed)=='table' and profiles[seed.source_asset] or nil
        if type(p)=='table' and p.explicit_saved==true and M.xyz(p.location) then
            local canonical=classify(p,seed.source_asset)
            if M.known[canonical] then
                self.saved[canonical]={location=M.xyz(p.location),rotation=M.rotation(p.rotation),scale_multiplier=tonumber(p.scale_multiplier) or 1,source_asset=seed.source_asset}
            end
        elseif M.known[tag] and type(seed)=='table' and M.xyz(seed.location)
            and not (type(p)=='table' and p.v382969_inherited_cleanup==true) then
            self.saved[tag]={location=M.xyz(seed.location),rotation=M.rotation(seed.rotation),scale_multiplier=seed.scale_multiplier,source_asset=seed.source_asset}
        end
        end
    end
    function self:set_generic(key)
        local p=profiles[key]
        local xyz=type(p)=='table' and p.explicit_saved==true and M.xyz(p.location)
        local tag=xyz and classify(p,key)
        if not xyz or type(tag)~='string' or tag:sub(1,5)~='item_' then return false end
        self.saved.__generic_xyz_v77={location=xyz,source_asset=key,explicit_generic=true}
        self.common_dirty=true
        return true
    end
    function self:common()
        if self.saved.__generic_xyz_v77 then return self.saved.__generic_xyz_v77 end
        if self.common_dirty~=false then
            self.common_fit=M.common_xyz(profiles,classify);self.common_dirty=false
            self.saved.__uncategorized_xyz=self.common_fit
        end
        return self.common_fit
    end
    function self:find(tag,exclude)
        local current=self.saved[tag]
        if type(current)=='table' and M.xyz(current.location) and current.source_asset~=exclude then return current end
        local miss_key=tostring(exclude or "")
        if self.looked[tag] and self.looked[tag][miss_key] then return nil end
        local candidates={}
        for key,p in pairs(profiles) do
            if key~=exclude and type(p)=='table' and p.explicit_saved==true and M.xyz(p.location) and classify(p,key)==tag then
                candidates[#candidates+1]={key=key,profile=p}
            end
        end
        table.sort(candidates,function(a,b)
            local source=preferred and preferred(tag)
            if source then
                if a.key==source and b.key~=source then return true end
                if b.key==source and a.key~=source then return false end
            end
            local av,bv=tonumber(a.profile.category_saved_order) or 0,tonumber(b.profile.category_saved_order) or 0
            if av~=bv then return av>bv end
            return a.key<b.key
        end)
        if #candidates>0 then
            local v=candidates[1]
            local seed={location=M.xyz(v.profile.location),rotation=M.rotation(v.profile.rotation),scale_multiplier=tonumber(v.profile.scale_multiplier) or 1,source_asset=v.key}
            self.saved[tag]=seed;return seed
        end
        self.looked[tag]=self.looked[tag] or {};self.looked[tag][miss_key]=true;return nil
    end
    function self:publish(tag,key,location,rotation,scale)
        if not M.known[tag] then return false end
        local xyz=M.xyz(location);if not xyz then return false end
        local rot=M.rotation(rotation)
        local old=self.saved[tag]
        local identical=old and old.source_asset==key and old.location.X==xyz.X and old.location.Y==xyz.Y and old.location.Z==xyz.Z
        if identical and rot then
            identical=old.rotation and old.rotation.Pitch==rot.Pitch and old.rotation.Yaw==rot.Yaw and old.rotation.Roll==rot.Roll and old.scale_multiplier==scale
        end
        if identical then return false end
        self.saved[tag]={source_asset=key,location=xyz,rotation=rot,scale_multiplier=scale};self.looked[tag]=nil;self.common_dirty=true
        if tag=='item_misc' then self:set_generic(key) end
        return true
    end
    return self
end
return M
