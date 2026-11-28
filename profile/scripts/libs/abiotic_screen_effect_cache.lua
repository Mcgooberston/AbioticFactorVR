-- Screen-effect leaves in the main HUD are stable. Cache both their discovery
-- and negative matches until a root/tree changes, dies, or the menu/world resets.
local M={}
function M.new(d)
 local self={roots={},walks=0,hits=0}
 function self:reset() self.roots={} end
 function self:get(widgets)
  local active,out,seen={},{},{}
  local function add(w)
   local key=d.key(w)
   if key and not seen[key] and d.valid(w) then seen[key]=true;out[#out+1]=w end
  end
  for _,root in ipairs(widgets or {}) do
   if d.valid(root) then
    local key=d.key(root)
    if key then
     active[key]=true
     local entry=self.roots[key]
     local tree=entry and entry.tree
     if entry and entry.main and d.current_tree then tree=d.current_tree(root) end
     local rebuild=not entry or (entry.main and tree~=entry.tree) or (tree and not d.valid(tree))
     if entry and not rebuild then
      for _,w in ipairs(entry.matches) do if not d.valid(w) then rebuild=true;break end end
     end
     if rebuild then
      local main
      tree,main=d.tree(root)
      entry={root=root,tree=tree,main=main or tree~=nil,matches={}}
      if d.matches(root) then entry.matches[#entry.matches+1]=root end
      if tree and d.valid(tree) then
       local ok,children=pcall(d.children,tree)
       if ok then
        self.walks=self.walks+1
        for _,w in pairs(children or {}) do
         if d.valid(w) and d.matches(w) then entry.matches[#entry.matches+1]=w end
        end
       else entry=nil end
      end
      self.roots[key]=entry
     else self.hits=self.hits+1 end
     if entry then for _,w in ipairs(entry.matches) do add(w) end end
    end
   end
  end
  -- Empty lists mean no discovery this pass, not destruction of all roots.
  if next(active) then for k in pairs(self.roots) do if not active[k] then self.roots[k]=nil end end end
  return out
 end
 return self
end
return M
