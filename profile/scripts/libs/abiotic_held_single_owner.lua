-- Duplicate native meshes for the active held asset have no presentation ownership.
-- Reuses the already fetched local-pawn list; no world scan or transform writes.
local M={}
function M.new(d)
 local self={entries={},hidden=0}
 local function under(c,root)
  local p=d.property(c,'AttachParent')
  for _=1,8 do if not d.valid(p) then return false end;if d.key(p)==d.key(root) then return true end;p=d.property(p,'AttachParent') end
  return false
 end
 function self:reset()
  for _,e in pairs(self.entries) do if d.valid(e.component) then pcall(d.restore,e.component,e.state) end end
  self.entries={}
 end
 function self:update(list,fp,source,asset,proxy)
  for key,e in pairs(self.entries) do
   if not d.valid(e.component) then self.entries[key]=nil
   elseif not under(e.component,fp) then pcall(d.restore,e.component,e.state);self.entries[key]=nil
   else d.suppress(e.component) end
  end
  if not d.valid(fp) or not d.valid(source) or not d.valid(proxy) or not asset then return end
  -- V184: the three fixed addresses are read once and each component's once
  -- (it was up to seven address reads for every component, ten times a second)
  local source_key,proxy_key,fp_key=d.key(source),d.key(proxy),d.key(fp)
  for _,c in ipairs(list or {}) do
   local key=d.key(c)
   if key~=nil and key~=source_key and key~=proxy_key and key~=fp_key
       and d.valid(c) and d.asset(c)==asset and under(c,fp) then
    if not self.entries[key] then self.entries[key]={component=c,state=d.capture(c)};self.hidden=self.hidden+1;d.log('HELD SINGLE OWNER: native duplicate hidden | asset='..asset) end
    d.suppress(c)
   end
  end
 end
 return self
end
return M
