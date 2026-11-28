-- Legacy migration could mark inherited automatic fits as explicit. Retire only
-- entries that still carry automatic provenance and lack evidence of editor use.
local M={}
function M.legacy_inherited(p)
 if type(p)~='table' or p.v382969_inherited_cleanup==true then return false end
 if p.manual_saved_v382969==true or (tonumber(p.category_saved_order) or 0)>0
  or p.exact_only_saved==true or p.held_item_manual_override==true then return false end
 local source=tostring(p.inherited_from or '')
 if source:find('copied_from:',1,true)==1 then return false end
 return source:find('type:',1,true)==1 or source:find('category_xyz:',1,true)==1
  or source:find('category_fit:',1,true)==1
end
local function label(p,key)
 local custom=tostring(p.display_name or ''):match('^%s*(.-)%s*$') or ''
 if custom~='' then return custom:lower():gsub('[^%w]','') end
 local asset=tostring(p.asset or key or '')
 local leaf=asset:match('([^/]+)$') or asset
 leaf=leaf:match('%.([^%.]+)$') or leaf
 leaf=leaf:gsub('^[Ss][Kk]_',''):gsub('^[Ss][Mm]_',''):gsub('^[Bb][Pp]_','')
 local normalized=leaf:lower():gsub('[^%w]','')
 if normalized=='riflegroupe' then return 'grouperifle' end
 return normalized
end
function M.find(profiles)
 -- A deliberate copy approves its source fit as well as its target fit.
 local sources={}
 for _,p in pairs(profiles or {}) do
  if type(p)=='table' then
   local source=tostring(p.inherited_from or ''):match('^copied_from:(.+)$')
   if source then sources[source:lower():gsub('[^%w]','')]=true end
  end
 end
 local keys={};for key,p in pairs(profiles or {}) do
  if type(p)=='table' and p.explicit_saved~=false and M.legacy_inherited(p)
   and not sources[label(p,key)] then keys[#keys+1]=key end
 end;table.sort(keys);return keys
end
function M.retire(profiles,keys)
 for _,key in ipairs(keys) do
  local p=profiles[key];p.explicit_saved=false;p.v382969_inherited_cleanup=true
 end
 return #keys
end
return M
