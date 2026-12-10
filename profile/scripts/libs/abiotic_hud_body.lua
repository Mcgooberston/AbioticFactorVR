-- V107: the always-on HUD sits in front of your chest instead of on your face.
--
-- UEVR draws the game's HUD as one picture: fixed to the headset ("follow
-- view", how this profile always ran), or standing in the room turned by
-- UEVR's view offset - which follows the RIGHT hand while you aim with it.
-- The picture's turn cannot be set from a script. Its place can: UEVR's
-- distance and sideways / up offsets are measured along the picture's own
-- directions. So every frame, right after UEVR has worked out its view, the
-- three numbers are set so that the middle of the picture is where it should
-- be: a fixed distance ahead of you, in the direction your body was facing.
-- That direction stays put while you look around and swings round to follow
-- once you have turned well away from it.
--
-- Known limit: the picture still turns flat-on to the right hand, so with the
-- hand pointing far off to one side the HUD is seen at an angle (and beyond
-- about 80 degrees it cannot be placed at all and waits at its nearest spot).
--
-- Pure decisions and maths here; UEVR calls are handed in.
local place=require('libs/abiotic_ui_place')
local M={}
M.FOLLOW_AT=45      -- degrees between where you look and the HUD before it starts to follow
M.SETTLE_AT=8       -- degrees at which it stops following
M.FOLLOW_SPEED=140  -- degrees per second while following
M.FOCUS_TAU=0.10     -- V343: seconds; how soft a picture held at a point (the hotbar wheel) follows the head
M.FOCUS_JUMP=0.25    -- m (seen from the head): further off than this it is put there at once
M.KEYS=place.KEYS
local function clamp(v,lo,hi) if v<lo then return lo elseif v>hi then return hi end;return v end
local function flat(q)
 local f=place.rotate(q,{x=0,y=0,z=-1})
 local n=math.sqrt(f.x*f.x+f.z*f.z)
 if n<0.05 then return nil end
 return {x=f.x/n,z=f.z/n}
end
local function angle(a,b) return math.deg(math.atan(a.x*b.z-a.z*b.x,a.x*b.x+a.z*b.z)) end
local function turn(a,deg) local r=math.rad(deg);local c,s=math.cos(r),math.sin(r);return {x=a.x*c-a.z*s,z=a.x*s+a.z*c} end
-- The HUD direction for this frame: stays, or swings toward where the head faces.
function M.follow(dir,head,following,dt)
 if not dir then return {x=head.x,z=head.z},false end
 local off=angle(dir,head)
 if not following and math.abs(off)>M.FOLLOW_AT then following=true end
 if following then
  local step=math.min(math.abs(off),M.FOLLOW_SPEED*dt)
  dir=turn(dir,off>0 and step or -step)
  if math.abs(angle(dir,head))<=M.SETTLE_AT then following=false end
 end
 return dir,following
end
-- UEVR values that put the middle of the picture `distance` ahead of the head along dir.
-- V112: placed in the HEAD's frame ("follow view"), not the room's. In the
-- room the panel is turned by UEVR's view offset, which follows the right hand
-- (V107-V111: "the HUD in space is connected to the right hand"). Fixed to the
-- head, the panel always faces you, and its offsets are measured in the head's
-- own directions, so they can be set every frame to keep its middle at one
-- place in front of the body while the head turns.
-- Returns UEVR's distance / sideways / up values (head space: x right, y up, -z ahead).
function M.values(saved,head,head_rotation,dir)
 local d=saved.distance
 local right={x=-dir.z,z=dir.x}
 -- V131: at eye level like the menus (V118: a few degrees below the eyes). The
 -- saved menu height (often well below the eyes) put the HUD at chest/floor level.
 local w={x=dir.x*d+right.x*saved.x,y=-math.tan(math.rad(place.DROP_DEG or 6))*d,z=dir.z*d+right.z*saved.x}
 local l=place.rotate(place.conj(head_rotation),w)
 local ahead=-l.z
 return {distance=clamp(ahead,place.MIN_DISTANCE,place.MAX_DISTANCE),x=clamp(l.x,-10,10),y=clamp(l.y,-10,10),size=saved.size,reachable=ahead>=place.MIN_DISTANCE}
end
function M.new(d)
 local s=d.settings
 if s.enabled==nil then s.enabled=true end
 local self={active=false,dir=nil,following=false,frames=0,unreachable=0,status='HUD on the face',values=nil}
 local function text(v) return string.format('%.6f',v) end
 -- V109: the player's own layout comes from the runtime (d.home), never from a reading of UEVR.
 local function put_back(_,why)
  local saved=d.home()
  for _,key in ipairs(M.KEYS) do if saved[key]~=nil then pcall(d.set,key,saved[key]) end end
  s.open=false;s.saved=nil
  pcall(d.save)
  if why then d.log('HUD BODY: your own HUD settings put back | '..tostring(why)) end
 end
 function self:recover()
  if s.open==true or (type(s.saved)=='table' and s.saved.open==true) or d.get('UI_FollowView')=='false' then put_back(nil,'left over from an earlier session') end
 end
 function self:start()
  if self.active or s.enabled==false then return false end
  local saved=d.home()
  local n={distance=tonumber(saved.UI_Distance),size=tonumber(saved.UI_Size),x=tonumber(saved.UI_X_Offset) or 0,y=tonumber(saved.UI_Y_Offset) or 0}
  if not n.distance or not n.size then return false end
  self.saved=saved;self.numbers=n
  s.open=true;pcall(d.save)
  d.set('UI_Size',string.format('%.6f',n.size))
  d.set('UI_FollowView','true');d.set('UI_OverlayType','0')
  self.active=true;self.dir=nil;self.following=false;self.last=nil;self.focus=nil
  self.status='HUD ahead of your chest'
  if not self.logged then self.logged=true;d.log(string.format('HUD BODY on | distance_m=%.2f | size_m=%.2f | height_offset_m=%.2f',n.distance,n.size,n.y)) end
  return true
 end
 function self:stop(why)
  if not self.active then return end
  self.active=false;self.values=nil
  put_back(self.saved,nil)
  self.status='HUD on the face'
  if why=='switched off' then d.log('HUD BODY off | frames='..self.frames..' | frames_out_of_reach='..self.unreachable) end
 end
 -- V146: the game's hotbar wheel is drawn at your hand. While it is open the
 -- picture's middle is held at one point in the room (where the right hand
 -- was when it opened) at a small size; everything goes back when it closes.
 function self:focus_on(point,size)
  self.focus={point=point,size=size};self.last=nil
 end
 function self:focus_off()
  if not self.focus then return end
  self.focus=nil;self.last=nil
  if self.numbers then pcall(d.set,'UI_Size',text(self.numbers.size)) end
 end
 -- Every frame, as late as possible (after UEVR has worked out its view).
 function self:frame(dt)
  if not self.active then return end
  local ok,pose=pcall(d.pose)
  if not ok or not pose then return end
  if self.focus then
   local f=self.focus
   local w={x=f.point.x-pose.head.x,y=f.point.y-pose.head.y,z=f.point.z-pose.head.z}
   local l=place.rotate(place.conj(pose.head_rotation),w)
   -- V343 ("the radial wheel is a bit jittery"): the picture can only be placed from the head, one
   -- frame late, so held rigidly at a point in the room it shook with every small movement of the
   -- head. Its place as seen from the head is now smoothed: small quick head movements carry it
   -- along (steady in view), and it settles back on its point in the room within a few tenths of a
   -- second. A big move (opening, a fast turn) is followed at once.
   do
    local now=(d.now or os.clock)()
    local s=f.smooth
    if not s or math.abs(l.x-s.x)+math.abs(l.y-s.y)+math.abs(l.z-s.z)>M.FOCUS_JUMP then
     s={x=l.x,y=l.y,z=l.z};f.smooth=s
    else
     local k=1-math.exp(-clamp(now-(f.at or now),0.001,0.05)/M.FOCUS_TAU)
     s.x=s.x+(l.x-s.x)*k;s.y=s.y+(l.y-s.y)*k;s.z=s.z+(l.z-s.z)*k
    end
    f.at=now
    l=s
   end
   -- UEVR cannot draw nearer than its minimum distance: then the picture is
   -- pushed straight back and made bigger by the same factor (looks the same)
   local z=-l.z
   local k=1
   if z<place.MIN_DISTANCE+0.02 then k=(place.MIN_DISTANCE+0.02)/math.max(z,0.05) end
   local v={distance=clamp(z*k,place.MIN_DISTANCE,place.MAX_DISTANCE),x=clamp(l.x*k,-10,10),y=clamp(l.y*k,-10,10),size=f.size*k,reachable=z>0.05}
   -- V343: in steps of half a millimetre (2 mm steps were visible as small jumps at arm's length);
   -- what was last SENT is kept, so slow drift is never lost between steps
   local last=self.last or {}
   if not last.distance or math.abs(last.distance-v.distance)>0.0005 then d.set('UI_Distance',text(v.distance));last.distance=v.distance end
   if not last.x or math.abs(last.x-v.x)>0.0005 then d.set('UI_X_Offset',text(v.x));last.x=v.x end
   if not last.y or math.abs(last.y-v.y)>0.0005 then d.set('UI_Y_Offset',text(v.y));last.y=v.y end
   if not last.size or math.abs(last.size-v.size)>0.002 then d.set('UI_Size',text(v.size));last.size=v.size end
   self.last=last;self.values=v
   return
  end
  local head=flat(pose.head_rotation)
  if not head then return end
  self.dir,self.following=M.follow(self.dir,head,self.following,math.max(0.001,math.min(0.1,tonumber(dt) or 0.011)))
  local v=M.values(self.numbers,pose.head,pose.head_rotation,self.dir)
  self.frames=self.frames+1
  if not v.reachable then self.unreachable=self.unreachable+1 end
  local last=self.last
  if not last or math.abs(last.distance-v.distance)>0.002 then d.set('UI_Distance',text(v.distance)) end
  if not last or math.abs(last.x-v.x)>0.002 then d.set('UI_X_Offset',text(v.x)) end
  if not last or math.abs(last.y-v.y)>0.002 then d.set('UI_Y_Offset',text(v.y)) end
  self.last=v;self.values=v
 end
 -- For the crosshair / pointer: the panel seen from the head.
 function self:panel(aspect)
  if not self.active or not self.values then return nil end
  local ok,pose=pcall(d.pose)
  if not ok or not pose then return nil end
  -- fixed to the head: the panel is exactly where UEVR's values say, in the head's own directions
  local v=self.values
  return {center={x=v.x,y=v.y,z=-v.distance},right={x=1,y=0,z=0},up={x=0,y=1,z=0},away={x=0,y=0,z=-1},half_height=v.size/2,half_width=v.size/2*(aspect or 16/9)}
 end
 function self:report_line() return string.format('HUD BODY | frames=%d | frames_out_of_reach=%d',self.frames,self.unreachable) end
 return self
end
return M
