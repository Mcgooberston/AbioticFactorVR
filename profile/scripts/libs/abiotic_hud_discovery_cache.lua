-- Hide-only maintenance can revisit the already discovered local UMG roots.
-- Missing HUDs/reticles, menu transitions and world resets re-arm full discovery.
local M={}
function M.new(valid)
 local self={widgets=nil,hits=0,rearms=0}
 function self:reset() self.widgets=nil;self.rearms=self.rearms+1 end
 function self:remember(widgets) self.widgets={};for _,w in ipairs(widgets or {}) do self.widgets[#self.widgets+1]=w end end
 function self:get(urgent)
  if urgent or not self.widgets then return nil end
  local live={};for _,w in ipairs(self.widgets) do if valid(w) then live[#live+1]=w end end
  if #live==0 then self.widgets=nil;return nil end
  self.widgets=live;self.hits=self.hits+1;return live
 end
 return self
end
return M
