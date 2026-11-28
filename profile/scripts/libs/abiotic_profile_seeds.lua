-- Calibrated fallbacks for unknown weapon variants. Exact fits always win.
local M={}
local groups={ranged={'rifle','pistol','smg','shotgun','crossbow','bow','heavy_energy'},
    melee={'sword','spear','hammer','knife','hatchet_axe','baton_club','crowbar'},
    shield={'shield'}}
local function copy(v) if type(v)~='table' then return v end;local t={};for k,x in pairs(v) do t[k]=copy(x) end;return t end
local function valid(p)
    if type(p)~='table' then return false end
    for _,field in ipairs({'location','rotation'}) do
        for _,axis in ipairs(field=='location' and {'X','Y','Z'} or {'Pitch','Yaw','Roll'}) do
            local n=tonumber(p[field] and p[field][axis]);if not n or n~=n or math.abs(n)>10000 then return false end
        end
    end
    return p.source_asset~=nil
end
function M.find(tag,asset,category,types)
    if valid(types[tag]) then return copy(types[tag]) end
    local text=tostring(asset):lower():gsub('[^%w]','')
    local wanted={}
    -- Retain the user's specialized Magbow/Vacuum fits without renaming tags.
    for _,pair in ipairs({{'magbow','asset_magbow'},{'vacuum','asset_weapon_vacuum'},
        {'rocket','asset_rocketlauncher'},{'grenade','asset_grenadelauncher'}}) do
        if text:find(pair[1],1,true) then wanted[#wanted+1]=pair[2] end
    end
    local base=groups[tostring(category)]
    if not base then return nil end -- do not rotate food/items using a gun seed
    for _,name in ipairs(base) do
        if text:find(name:gsub('_',''),1,true) then wanted[#wanted+1]=name end
    end
    for _,name in ipairs(base) do wanted[#wanted+1]=name end
    for _,name in ipairs(wanted) do
        if name~=tag and valid(types[name]) then
            local p=copy(types[name]);p.tag=tag;p.inherited_seed_tag=name
            return p
        end
    end
end
return M
