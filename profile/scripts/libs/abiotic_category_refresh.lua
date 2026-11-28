-- One-time metadata/seed repair. Exact saved transforms are never copied over.
local M={}
function M.apply(exact,types,classify,special)
 local repaired=0;local removed=0
 for key,p in pairs(exact) do
  if type(p)=='table' then
   local tag=special(key)
   if tag then p.placement_category=tag;repaired=repaired+1 end
  end
 end
 for tag,p in pairs(types) do
  if type(p)=='table' and p.source_asset and exact[p.source_asset] and special(p.source_asset) then
   local actual=classify(exact[p.source_asset],p.source_asset)
   if actual~=tag then types[tag]=nil;removed=removed+1 end
  end
 end
 return repaired,removed
end
return M
