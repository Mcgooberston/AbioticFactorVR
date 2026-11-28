-- K2 setters require a real output FHitResult even when sweep is disabled.
local M={}
function M.new(u)
 local self={hit=nil}
 function self:hit_result()
  self.hit=self.hit or u.get_struct_object('ScriptStruct /Script/Engine.HitResult')
  assert(self.hit~=nil,'FHitResult unavailable')
  return self.hit
 end
 function self:world(c,l,r)
  c:K2_SetWorldLocationAndRotation(u.vector(l.X,l.Y,l.Z),u.rotator(r.Pitch,r.Yaw,r.Roll),false,self:hit_result(),false)
 end
 function self:scale(c,v) c:SetRelativeScale3D(u.vector(v.X,v.Y,v.Z)) end
 function self:relative(c,l,r,v)
  c:K2_SetRelativeLocationAndRotation(u.vector(l.X,l.Y,l.Z),u.rotator(r.Pitch,r.Yaw,r.Roll),false,self:hit_result(),false)
  self:scale(c,v)
 end
 return self
end
return M
