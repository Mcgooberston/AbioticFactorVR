-- V102: place a wrist HUD part by hand instead of with six number sliders.
--
-- Pick a part and "grab" it. From then on it copies the RIGHT hand: move the
-- hand and the part moves the same distance, turn the hand and the part turns
-- the same way (about its own middle, so it does not swing away). Hold both
-- hands still for a moment and it is dropped: its new place on the wrist is
-- written into the part's own position / direction settings (the same ones
-- the Dev pages show), so it is saved and applied by the core as before.
-- Size is not changed here.
--
-- Pure decisions and maths here; the game calls are handed in.
local M={}
M.PARTS={{'hotbar','Hotbar'},{'body','Body damage diagram'},{'temperature','Cold / hot'},{'ammo','Ammo'},{'notifications','Notifications'},
 {'recipe','Recipe'},{'quest','Quest'},{'buffs','Buffs'},{'pinned_recipes','Pinned recipes'},{'chat','Chat'},{'subtitles','Subtitles'}}
M.GRACE=3.0       -- s after the grab before a drop can happen (time to close the menu)
M.STILL=1.5       -- s both hands must be still
M.STILL_CM=0.6    -- how far the part may drift on the wrist in that time
M.STILL_DEG=4
M.TIMEOUT=90      -- s; then it goes back where it was
M.LIMIT=50        -- the settings' own range
function M.labels() local out={};for i,p in ipairs(M.PARTS) do out[i]=p[2] end;return out end
local function dot(a,b) return a.X*b.X+a.Y*b.Y+a.Z*b.Z end
local function to_local(v,f) return {X=dot(v,f.forward),Y=dot(v,f.right),Z=dot(v,f.up)} end
local function to_world(p,f)
 return {X=f.forward.X*p.X+f.right.X*p.Y+f.up.X*p.Z,Y=f.forward.Y*p.X+f.right.Y*p.Y+f.up.Y*p.Z,Z=f.forward.Z*p.X+f.right.Z*p.Y+f.up.Z*p.Z}
end
local function rotator(x,y,z)
 local atan=math.atan2 or math.atan
 local pitch=atan(x.Z,math.sqrt(x.X*x.X+x.Y*x.Y));local yaw=atan(x.Y,x.X)
 local sx,sy=-math.sin(yaw),math.cos(yaw)
 return {Pitch=math.deg(pitch),Yaw=math.deg(yaw),Roll=math.deg(atan(z.X*sx+z.Y*sy,y.X*sx+y.Y*sy))}
end
local function angle(a,b) return math.abs((a-b+180)%360-180) end
function M.new(d)
 local self={active=nil,status='Nothing grabbed',placed=0,cancelled=0}
 local function finish(text) self.active=nil;self.status=text;d.log('WRIST PLACE: '..text) end
 function self:cancel(why)
  local a=self.active
  if not a then return end
  pcall(d.set_relative,a.kind,a.start.location,a.start.rotation)
  self.cancelled=self.cancelled+1
  finish(a.label..' put back where it was ('..tostring(why)..')')
 end
 function self:forget() self.active=nil;self.status='Nothing grabbed' end
 -- index: 1-based entry of M.PARTS
 function self:grab(index)
  if self.active then self:cancel('another grab') end
  local part=M.PARTS[math.floor(tonumber(index) or 0)]
  if not part then self.status='Pick a part first';return false end
  local kind,label=part[1],part[2]
  local pose,hand,start=d.pose(kind),d.hand(),d.relative(kind)
  if not pose or not start then self.status=label..' is not on a wrist right now (switch it on first, and hold what makes it show)';return false end
  if not hand then self.status='RIGHT hand not tracked';return false end
  self.active={kind=kind,label=label,at=d.now(),start=start,hand0=hand.location,origin0=pose.location,
   forward=to_local(pose.forward,hand),right=to_local(pose.right,hand),up=to_local(pose.up,hand),still_since=nil,still_from=nil,moved=false}
  self.status=label..' grabbed: it copies your RIGHT hand. Hold both hands still to drop it.'
  d.log('WRIST PLACE: '..label..' grabbed')
  pcall(d.tick,1)
  return true
 end
 function self:frame(dt)
  local a=self.active
  if not a then return false end
  local now=d.now()
  local hand=d.hand()
  if not hand or not d.pose(a.kind) then self:cancel('the part or the hand went away');return false end
  if now-a.at>M.TIMEOUT then self:cancel('not dropped in time');return false end
  local loc={X=a.origin0.X+hand.location.X-a.hand0.X,Y=a.origin0.Y+hand.location.Y-a.hand0.Y,Z=a.origin0.Z+hand.location.Z-a.hand0.Z}
  d.set_world(a.kind,loc,rotator(to_world(a.forward,hand),to_world(a.right,hand),to_world(a.up,hand)))
  local rel=d.relative(a.kind)
  if not rel then return true end
  -- Dropped when its place on the wrist has stopped changing (both hands still).
  local busy=d.menu_open and d.menu_open()
  local f=a.still_from
  local drift=f and math.max(math.abs(rel.location.X-f.location.X),math.abs(rel.location.Y-f.location.Y),math.abs(rel.location.Z-f.location.Z)) or 1e9
  local turn=f and math.max(angle(rel.rotation.Pitch,f.rotation.Pitch),angle(rel.rotation.Yaw,f.rotation.Yaw),angle(rel.rotation.Roll,f.rotation.Roll)) or 1e9
  if busy or now-a.at<M.GRACE or drift>M.STILL_CM or turn>M.STILL_DEG then
   a.still_from=rel;a.still_since=now;a.ticked=0
   return true
  end
  local held=now-a.still_since
  local ticks=math.floor(held/(M.STILL/3))
  if ticks>(a.ticked or 0) and ticks<3 then a.ticked=ticks;pcall(d.tick,1) end
  if held<M.STILL then return true end
  local function lim(v) return math.max(-M.LIMIT,math.min(M.LIMIT,v)) end
  local l={X=lim(rel.location.X),Y=lim(rel.location.Y),Z=lim(rel.location.Z)}
  local ok,why=pcall(d.commit,a.kind,l,rel.rotation)
  if ok and why~=false then
   self.placed=self.placed+1
   pcall(d.tick,2)
   finish(string.format('%s placed | position=%.1f,%.1f,%.1f | direction=%.0f,%.0f,%.0f',a.label,l.X,l.Y,l.Z,rel.rotation.Pitch,rel.rotation.Yaw,rel.rotation.Roll))
  else
   local label=a.label
   self:cancel('its settings could not be written: '..tostring(why))
   self.status=label..' could not be saved (see the log)'
  end
  return false
 end
 return self
end
return M
