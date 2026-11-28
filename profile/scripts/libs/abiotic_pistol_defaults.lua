-- Explicit user-requested XYZ promotion only; never copy PYR, scale or grip data.
local M={}
local tags={pistol=true,revolver=true,laser_pistol=true}
function M.apply(exact,types,categories,classify,source)
 local p=exact[source];if type(p)~='table' or type(p.location)~='table' then return nil,'missing current saved pistol source' end
 local xyz={};for _,k in ipairs({'X','Y','Z'}) do local n=tonumber(p.location[k]);if not n or n~=n or math.abs(n)>10000 then return nil,'invalid current pistol XYZ' end;xyz[k]=n end
 local function location() return {X=xyz.X,Y=xyz.Y,Z=xyz.Z} end
 local count=0
 for key,v in pairs(exact) do
  if type(v)=='table' and tags[classify(v,key)] then
   v.location=location();v.v382975_pistol_xyz=true;count=count+1
  end
 end
 for tag in pairs(tags) do
  local t=types[tag]
  if type(t)~='table' then t={rotation={Pitch=p.rotation.Pitch,Yaw=p.rotation.Yaw,Roll=p.rotation.Roll},scale_multiplier=p.scale_multiplier or 1,source_asset=source};types[tag]=t end
  t.location=location();t.source_asset=t.source_asset or source
  local c=categories[tag]
  if type(c)~='table' then c={rotation={Pitch=t.rotation.Pitch,Yaw=t.rotation.Yaw,Roll=t.rotation.Roll},scale_multiplier=t.scale_multiplier or 1};categories[tag]=c end
  c.location=location();c.source_asset=c.source_asset or t.source_asset or source
 end
 return {count=count,xyz=xyz,source=source}
end
return M
