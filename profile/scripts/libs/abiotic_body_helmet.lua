-- V91: a full suit's hood that is worn ON THE HEAD - it turns and tilts with
-- the headset instead of standing on the body.
--
-- V93: separate helmets (Armor_Helmet) are no longer shown at all. A hood has
-- an open face or a clear visor; a helmet shell sat in the view ("when you put
-- on a helmet you can see it"). Every full suit - hazmat, beekeeper and any
-- other - is in the one Armor_Suit slot and keeps this view.
--
-- Why: in V90 the hood stayed on the body's neck. Looking down moves the eyes
-- forward and down, through the hood's chin and collar, so cloth cut across
-- the view ("textures phase through my vision"). A real hood moves with the
-- head. Making it bigger did not help because the eyes still left it.
--
-- How: for each worn part listed in M.PARTS (the suit) a second poseable copy of its mesh is attached to the component UEVR keeps on
-- the headset. In that copy everything is scaled away except the head bone,
-- so only the part of the mesh skinned to the head remains: the hood or
-- helmet shell and its visor. It is posed once; UEVR moves it with the head
-- late in every frame, the same way the VR hands follow the controllers, so
-- it costs nothing per frame and does not lag.
--
-- The neck-level cloth is deliberately NOT carried over: the body copy of a
-- suit is cut at the neck (see abiotic_body_arms / the cut setting), which
-- leaves an open gap at chin level to look down through.
local M={}
M.PARTS={'Armor_Suit'}
-- Where the eyes are from the head joint (base of the skull), at size 1.
M.EYE_FORWARD_CM=9
M.EYE_UP_CM=9
M.TINY=0.001
-- Which way the character faces in its own mesh space, from the two shoulders
-- (Unreal: forward = right x up). Degrees of yaw.
function M.facing_yaw(right_shoulder,left_shoulder)
 local rx,ry=right_shoulder.X-left_shoulder.X,right_shoulder.Y-left_shoulder.Y
 local length=math.sqrt(rx*rx+ry*ry)
 if length<1 then return nil end
 return math.deg((math.atan2 or math.atan)(-rx/length,ry/length))
end
-- Position and yaw of the copy relative to the headset component (+X the way
-- you look, +Z up). The head joint sits behind and below the eyes.
function M.placement(size,forward,up,facing_yaw)
 return {X=-(M.EYE_FORWARD_CM*size)+forward,Y=0,Z=-(M.EYE_UP_CM*size)+up,Yaw=-(facing_yaw or 0)}
end
function M.new(d)
 local log,valid,s=d.log,d.valid,d.settings
 local function number(key,default,low,high) s[key]=math.max(low,math.min(high,tonumber(s[key]) or default)) end
 number('helmet',1.15,0,2)          -- size on the head; 0 = not shown
 number('helmet_forward',0,-25,25)  -- cm, + is away from the face
 number('helmet_up',0,-25,25)       -- cm
 local self={twins={},facing=nil,created=0,destroyed=0,failed={},errors=0,status='Off',shown=0}
 local function drop(prop,why)
  local t=self.twins[prop]
  if not t then return end
  self.twins[prop]=nil
  -- Only destroy what is provably ours (see abiotic_body_arms, V92).
  if valid(t.component) and t.identity~=nil and d.identity(t.component)==t.identity then pcall(d.destroy,t.component) end
  self.destroyed=self.destroyed+1
  log('BODY HELMET removed | part='..prop..' | reason='..tostring(why))
 end
 local function drop_all(why) for _,prop in ipairs(M.PARTS) do drop(prop,why) end;self.shown=0 end
 local function place(t)
  local p=M.placement(s.helmet,s.helmet_forward,s.helmet_up,self.facing)
  d.set_bone_scale(t.component,t.head,s.helmet)
  d.place(t.component,p.X,p.Y,p.Z,p.Yaw)
  t.applied=string.format('%.3f|%.2f|%.2f',s.helmet,s.helmet_forward,s.helmet_up)
  return p
 end
 local function build(prop,part,anchor)
  local twin=d.create(part.component,anchor)
  if not valid(twin) then error('copy not created') end
  local t={component=twin,asset=part.asset,anchor=d.key(anchor),identity=d.identity(twin)}
  self.twins[prop]=t;self.created=self.created+1
  local names=d.bone_names(twin) or {}
  local head=d.head_bone(names)
  if not head or not names[1] then error('no head bone in '..tostring(part.asset)) end
  t.head=head
  -- Facing, measured once from a mesh that has shoulders (a suit does; a bare
  -- helmet may not, and then uses what an earlier mesh gave, or straight ahead).
  if self.facing==nil then
   local right,left=d.shoulders(names)
   if right and left then
    local a,b=d.bone_component(twin,right),d.bone_component(twin,left)
    self.facing=a and b and M.facing_yaw(a.p,b.p) or nil
   end
  end
  -- Everything collapses onto the root; then the head alone is given its size
  -- back, so only what is skinned to the head is left, around the copy's origin.
  d.set_bone_scale(twin,names[1],M.TINY)
  local p=place(t)
  d.show(twin)
  log(string.format('BODY HELMET on the head | part=%s | asset=%s | head_bone=%s | root_bone=%s | mesh_facing_yaw=%s | size=%.2f | offset_from_eyes=(%.1f,%.1f,%.1f) yaw %.0f',
   prop,tostring(part.asset),head,names[1],self.facing and string.format('%.0f',self.facing) or 'unknown (0 used)',s.helmet,p.X,p.Y,p.Z,p.Yaw))
 end
 -- About twice a second. parts: worn {prop=,component=,asset=} from M.PARTS.
 function self:sync(parts)
  local anchor=s.helmet>0.01 and d.anchor() or nil
  if not valid(anchor) then
   if next(self.twins)~=nil then drop_all(s.helmet>0.01 and 'no head tracking' or 'size 0') end
   self.status=s.helmet>0.01 and 'Waiting for head tracking' or 'Off';self.shown=0
   return 0
  end
  local wanted={}
  for _,part in ipairs(parts or {}) do wanted[part.prop]=part end
  local shown=0
  for _,prop in ipairs(M.PARTS) do
   local part,t=wanted[prop],self.twins[prop]
   if t and (not part or t.asset~=part.asset or t.anchor~=d.key(anchor) or not valid(t.component)) then
    drop(prop,not part and 'no longer worn' or 'mesh or head anchor changed');t=nil
   end
   if part and not t and not self.failed[tostring(part.asset)] then
    local ok,err=pcall(build,prop,part,anchor)
    if not ok then
     -- Do not keep rebuilding a mesh that cannot be used.
     self.failed[tostring(part.asset)]=true;self.errors=self.errors+1
     log('BODY HELMET could not be made for '..prop..': '..tostring(err))
     drop(prop,'failed')
    end
    t=self.twins[prop]
   end
   if t then
    local now=string.format('%.3f|%.2f|%.2f',s.helmet,s.helmet_forward,s.helmet_up)
    if t.applied~=now then
     local ok,err=pcall(place,t)
     if not ok then self.errors=self.errors+1;log('BODY HELMET placement failed: '..tostring(err));drop(prop,'failed') end
    end
    t=self.twins[prop]
    if t and d.materials_key then
     local ok,key=pcall(d.materials_key,part.component)
     if ok and key~=nil and key~=t.materials then
      if t.materials~=nil then pcall(d.copy_materials,part.component,t.component) end
      t.materials=key
     end
    end
    if t then shown=shown+1 end
   end
  end
  self.shown=shown
  self.status=shown>0 and string.format('Suit hood on the head, size %.2f',s.helmet) or 'No suit worn'
  return shown
 end
 function self:report_line()
  return string.format('BODY HELMET | shown=%d | made=%d | removed=%d | size=%.2f | forward=%.1f | up=%.1f | errors=%d',
   self.shown,self.created,self.destroyed,s.helmet,s.helmet_forward,s.helmet_up,self.errors)
 end
 function self:shutdown() drop_all('shutdown') end
 -- The level is about to change: forget every copy without touching it.
 function self:forget() self.twins={};self.shown=0;self.status='Off' end
 return self
end
return M
