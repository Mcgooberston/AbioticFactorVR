-- Reflect mesh-property presence once per component class. Nil mesh values do
-- not mean a class lacks the field: late assignments/reused components stay live.
local M={}
function M.new(d)
 local self={classes={},assets={},names={},asset_count=0,name_count=0,reflections=0,mesh_reads=0}
 function self:reset() self.classes={};self.assets={};self.names={};self.asset_count=0;self.name_count=0 end
 local function fields(c)
  local ok,cl=pcall(function() return c:get_class() end)
  if not ok or not cl then return {'StaticMesh','SkeletalMesh','SkeletalMeshAsset'} end
  local key=d.key(cl);local cached=self.classes[key];if cached then return cached end
  self.reflections=self.reflections+1
  local success,found=pcall(function()
   local available={};local visited={};local n=0
   for _=1,12 do
    if not cl or visited[d.key(cl)] then break end;visited[d.key(cl)]=true
    local p=cl:get_child_properties()
    while p and n<1024 do
     n=n+1;available[p:get_fname():to_string()]=true;p=p:get_next()
    end
    cl=cl:get_super_struct()
   end
   local result={};for _,f in ipairs({'StaticMesh','SkeletalMesh','SkeletalMeshAsset'}) do if available[f] then result[#result+1]=f end end
   return result
  end)
  cached=success and found or {'StaticMesh','SkeletalMesh','SkeletalMeshAsset'}
  self.classes[key]=cached;return cached
 end
 function self:asset(c)
  if not c then return nil end
  for _,f in ipairs(fields(c)) do
   self.mesh_reads=self.mesh_reads+1;local mesh=d.property(c,f)
   if mesh then return mesh,f=='StaticMesh' and 'static' or 'skeletal' end
  end
 end
 function self:asset_name(c)
  local mesh=self:asset(c);if not mesh then return nil end
  local key=d.key(mesh);local name=self.assets[key]
  if not name then
   name=d.full_name(mesh)
   if self.asset_count>=512 then self.assets={};self.asset_count=0 end
   self.assets[key]=name;self.asset_count=self.asset_count+1
  end
  return name
 end
 function self:name(c)
  local key=d.key(c);if not key then return d.name(c) end
  if not self.names[key] then
   if self.name_count>=512 then self.names={};self.name_count=0 end
   self.names[key]=d.name(c);self.name_count=self.name_count+1
  end;return self.names[key]
 end
 return self
end
return M
