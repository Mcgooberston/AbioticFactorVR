-- V103: menus (inventory, chests, PCs) are put in the room in front of you
-- and stay there, instead of being stuck to the face.
--
-- How UEVR draws the game's menus: a flat picture that either follows the
-- headset ("UI follows view", how this profile has always run) or stands in
-- the room at UEVR's "standing origin", turned by UEVR's view offset. With
-- controller aim that offset follows the RIGHT hand, which is why simply
-- switching "follow view" off made the menu swing with the hand.
--
-- So, while a menu is open:
--  1. for a few frames UEVR aims with the head, which lines its view offset up
--     with the way you are facing (UEVR turns the game's view the same amount
--     itself, so the world does not move);
--  2. aim is then paused (as at a PC since V97), so the offset - and with it
--     the menu - stays where it is;
--  3. the menu is switched to "stand in the room", as a flat panel, and its
--     UEVR distance / offsets are set so that it is centred in front of the
--     head as it is now, at the same apparent size and height as before;
--  4. if a wall, chest or anything else is nearer than the menu would be, the
--     menu is brought in front of it and made smaller by the same factor, so
--     it looks the same size and is never inside something;
--  5. the pointer aims at the real panel (libs/mouse.lua asks this module
--     where it is) instead of at an imaginary one in front of the face.
-- Everything is put back when the menu closes, and at the next start if the
-- game was closed with a menu open.
--
-- Pure decisions and maths here; UEVR calls are handed in.
local M={}
M.ALIGN_FRAMES=5
M.MIN_DISTANCE=0.5   -- m, UEVR's own lower limit
M.MAX_DISTANCE=10
M.MIN_SIZE=0.5
M.CLEARANCE=0.12     -- m kept between the menu and whatever is behind it
M.NEAR=1.5           -- V206: m. A wall behind the menu never brings it closer than this (at a PC it came to 0.8 m: too close to read)
-- V118: a menu standing in the room is centred this far below eye level. The
-- player's own height offset was made for a menu that moves with the head; at
-- nearly 5 m and 3 m tall it sank the panel into the floor.
M.DROP_DEG=6
M.KEYS={'UI_FollowView','UI_OverlayType','UI_Distance','UI_X_Offset','UI_Y_Offset','UI_Size','VR_DecoupledPitchUIAdjust'}
-- Quaternions {x,y,z,w}; vectors {x,y,z}. UEVR's room space: x right, y up, -z forward, metres.
function M.rotate(q,v)
 local x,y,z,w=q.x,q.y,q.z,q.w
 local tx,ty,tz=2*(y*v.z-z*v.y),2*(z*v.x-x*v.z),2*(x*v.y-y*v.x)
 return {x=v.x+w*tx+(y*tz-z*ty),y=v.y+w*ty+(z*tx-x*tz),z=v.z+w*tz+(x*ty-y*tx)}
end
function M.conj(q) return {x=-q.x,y=-q.y,z=-q.z,w=q.w} end
-- V278: a * b = turn by b first, then by a
function M.qmul(a,b)
 return {x=a.w*b.x+a.x*b.w+a.y*b.z-a.z*b.y,y=a.w*b.y-a.x*b.z+a.y*b.w+a.z*b.x,
  z=a.w*b.z+a.x*b.y-a.y*b.x+a.z*b.w,w=a.w*b.w-a.x*b.x-a.y*b.y-a.z*b.z}
end
-- V278: a LEANING panel. UEVR can tilt its flat picture about the sideways axis: with
-- "decoupled pitch" and its "UI adjust" both on, the picture is turned by the game
-- view's own pitch on top of the view offset (UEVR source, OverlayComponent.cpp:
-- rotation = inverse(pitch_only(view) * rotation_offset); placed from the standing
-- origin along its own axes as before). Seen from this module that is simply another
-- view offset: the offset turned by the lean about x. lean: radians, + = the top of
-- the picture leans away from you (the picture swings down and faces up at you).
-- Everything else (at_point, panel) works unchanged with the offset this returns.
function M.lean_offset(offset,lean)
 lean=tonumber(lean)
 if not lean or lean==0 then return offset end
 local h=lean/2
 return M.qmul({x=math.sin(h),y=0,z=0,w=math.cos(h)},offset)
end
local function clamp(v,lo,hi) if v<lo then return lo elseif v>hi then return hi end;return v end
-- UEVR values that put the menu in front of the head.
--  saved: the player's own distance / size / x / y (numbers); head, origin: room positions;
--  offset: UEVR's view offset (the menu is turned by its inverse); room: metres of free space ahead (nil = plenty).
function M.values(saved,head,origin,offset,room)
 local want=clamp(saved.distance,M.MIN_DISTANCE,M.MAX_DISTANCE)
 local distance=want
 local near=math.min(want,clamp(tonumber(saved.near) or M.NEAR,M.MIN_DISTANCE,M.MAX_DISTANCE))
 if room and room-M.CLEARANCE<distance then distance=math.max(near,room-M.CLEARANCE) end
 local k=distance/want
 local size=math.max(M.MIN_SIZE,saved.size*k)
 -- the head, seen from the standing origin in the menu's own directions
 local l=M.rotate(offset,{x=head.x-origin.x,y=head.y-origin.y,z=head.z-origin.z})
 return {distance=clamp(distance-l.z+0.01,M.MIN_DISTANCE,M.MAX_DISTANCE),x=clamp(l.x+saved.x*k,-10,10),y=clamp(l.y-math.tan(math.rad(M.DROP_DEG))*distance,-10,10),size=size,
  scale=size/saved.size,shortened=k<0.999,from_head=distance}
end
-- V228: UEVR values that centre the menu on a point in the room (the tablet
-- at the LEFT hand). size: the picture's height in metres; own_size: the
-- player's usual menu size (for the scale other parts ask about).
function M.at_point(point,origin,offset,size,own_size)
 local l=M.rotate(offset,{x=point.x-origin.x,y=point.y-origin.y,z=point.z-origin.z})
 local distance=-l.z+0.01
 local held=clamp(distance,M.MIN_DISTANCE,M.MAX_DISTANCE)
 return {distance=held,x=clamp(l.x,-10,10),y=clamp(l.y,-10,10),size=size,scale=size/(own_size or size),shortened=false,
  from_head=nil,pushed=held-distance}
end
-- Where the panel is, seen from the head, in the head's own directions
-- (x right, y up, z back; metres). v: the UEVR values now in force.
function M.panel(v,head,head_rotation,origin,offset,aspect)
 local turn=M.conj(offset)
 local c=M.rotate(turn,{x=v.x,y=v.y,z=-(v.distance-0.01)})
 local inv=M.conj(head_rotation)
 local function seen(p) return M.rotate(inv,p) end
 return {center=seen({x=origin.x+c.x-head.x,y=origin.y+c.y-head.y,z=origin.z+c.z-head.z}),
  right=seen(M.rotate(turn,{x=1,y=0,z=0})),up=seen(M.rotate(turn,{x=0,y=1,z=0})),away=seen(M.rotate(turn,{x=0,y=0,z=-1})),
  half_height=v.size/2,half_width=v.size/2*(aspect or 16/9)}
end
-- V342: UEVR's flat picture is handed to the headset on its own and drawn over everything in
-- the world (the finger keyboard included). Is point p - head space, same units as the panel -
-- on the picture as seen from the eyes? margin: share of the picture added all round.
function M.covers(panel,p,margin)
 margin=margin or 0.03
 local a=panel.away
 local den=p.x*a.x+p.y*a.y+p.z*a.z
 if den<=1e-6 then return false end
 local t=(panel.center.x*a.x+panel.center.y*a.y+panel.center.z*a.z)/den
 if t<=0 then return false end
 local dx,dy,dz=p.x*t-panel.center.x,p.y*t-panel.center.y,p.z*t-panel.center.z
 local u=0.5+(dx*panel.right.x+dy*panel.right.y+dz*panel.right.z)/(2*panel.half_width)
 local v=0.5-(dx*panel.up.x+dy*panel.up.y+dz*panel.up.z)/(2*panel.half_height)
 return u>-margin and u<1+margin and v>-margin and v<1+margin
end
-- V230: out of sight (far below, very small) while the tilting tablet shows the screen itself
M.PARK_Y=-10;M.PARK_SIZE=0.02
function M.park(v) v.y=M.PARK_Y;v.size=M.PARK_SIZE;v.parked=true;return v end
M.GROW_S=0.16    -- V143: seconds a menu takes to grow into place
M.GROW_FROM=0.82 -- and the size it starts at
function M.new(d)
 local s=d.settings
 if s.enabled==nil then s.enabled=true end
 local self={phase='idle',placements=0,shortened=0,status='No menu open',values=nil,scale=1}
 local function text(v) if type(v)=='boolean' then return v and 'true' or 'false' end;if type(v)=='number' then return string.format('%.6f',v) end;return tostring(v) end
 -- V109: the player's own layout is no longer read from UEVR each time (a
 -- reading taken while another part of the mod had its own values in force
 -- became "the player's own" and stuck: a menu 1.9 m off to the right). It is
 -- kept in one place by the runtime (d.home) and only ever written back.
 local function put_back(_,why)
  local saved=d.home()
  for _,key in ipairs(M.KEYS) do if saved[key]~=nil then pcall(d.set,key,saved[key]) end end
  s.open=false;s.saved=nil
  pcall(d.save)
  d.log('MENU PLACE: your own menu settings put back | '..tostring(why))
 end
 -- At start: values left changed by a session that ended with a menu open.
 -- V104: also when the "open" mark was lost (UEVR writes its settings file on
 -- its own schedule): a remembered "follows view" with UEVR now saying "stands
 -- in the room, flat, no pitch adjust" is this module's own layout left behind.
 function self:recover()
  if s.open==true or (type(s.saved)=='table' and s.saved.open==true) or d.get('UI_FollowView')=='false' then put_back(nil,'left over from an earlier session') end
 end
 local function end_align()
  if self.aligning then
   self.aligning=false
   pcall(d.set_aim,self.base_method)
   if self.interp~=nil then pcall(d.set,'VR_AimInterp',self.interp) end
  end
 end
 function self:opened()
  if self.phase~='idle' or s.enabled==false then return end
  if d.skip and d.skip() then return end
  local saved=d.home()
  local n={distance=tonumber(saved.UI_Distance),size=tonumber(saved.UI_Size),x=tonumber(saved.UI_X_Offset) or 0,y=tonumber(saved.UI_Y_Offset) or 0}
  if not n.distance or not n.size then d.log('MENU PLACE: UEVR menu settings could not be read; menus stay as they are');return end
  self.saved=saved;self.numbers=n;self.frames=0;self.values=nil;self.scale=1
  if d.release then pcall(d.release) end
  local ok,method=pcall(d.get_aim)
  self.base_method=ok and tonumber(method) or 0
  if self.base_method~=0 then
   self.interp=d.get('VR_AimInterp')
   pcall(d.set,'VR_AimInterp','false')
   pcall(d.set_aim,1)
   self.aligning=true
  end
  self.phase='align'
  -- V278: while UEVR lines up (5 frames) the menu used to be seen in its old place on the
  -- face, then jump to the tablet. Now the picture is put out of sight first and comes up
  -- once, in place. (Left over after a crash: the layout is written back at every start.)
  self.preparked=nil
  if d.prepark then
   local okp,yes=pcall(d.prepark)
   if okp and yes==true then
    d.set('UI_FollowView','false');d.set('UI_OverlayType','0');d.set('UI_Size',text(M.PARK_SIZE));d.set('UI_Y_Offset',text(M.PARK_Y))
    self.preparked=true
   end
  end
 end
 function self:busy() return self.phase=='align' end
 function self:frame()
  -- V228: the tablet follows the LEFT hand while the menu is open
  if self.phase=='placed' and self.tablet then
   local ok,pose=pcall(d.pose)
   local tab=nil
   if ok and pose then pcall(function() tab=d.tablet(pose,true) end) end
   if tab then
    self.lean=tab.lean -- V278
    local v=M.at_point(tab.point,pose.origin,M.lean_offset(pose.offset,tab.lean),tab.size,self.numbers.size)
    if tab.hidden then M.park(v) end -- V230: the tilting tablet shows the screen itself
    self.parked=tab.hidden==true
    local now=self.values
    if tab.hidden and now.parked then v.distance,v.x,v.y=now.distance,now.x,now.y end -- parked: stays where it is
    now.parked=v.parked
    if math.abs(v.distance-now.distance)>0.001 or math.abs(v.x-now.x)>0.001 or math.abs(v.y-now.y)>0.001 then
     d.set('UI_Distance',text(v.distance));d.set('UI_X_Offset',text(v.x));d.set('UI_Y_Offset',text(v.y))
     now.distance,now.x,now.y=v.distance,v.x,v.y
     self.follows=(self.follows or 0)+1
    end
    -- the size slider moved while the tablet is up
    if not self.grow and math.abs(v.size-now.size)>0.0001 then d.set('UI_Size',text(v.size));now.size=v.size;now.scale=v.scale;self.scale=v.scale end
    if self.grow then self.grow.size=v.size end
   end
  end
  -- V143: a menu grows into place over a moment instead of popping in
  if self.phase=='placed' and self.grow then
   local g=self.grow
   local k=math.min(1,(os.clock()-g.start)/(g.s or M.GROW_S))
   local e=1-(1-k)*(1-k)
   local from=g.from or M.GROW_FROM
   pcall(d.set,'UI_Size',text(g.size*(from+(1-from)*e)))
   if k>=1 then self.grow=nil end
   return
  end
  if self.phase~='align' then return end
  self.frames=self.frames+1
  if self.aligning and self.frames<M.ALIGN_FRAMES then return end
  end_align()
  local ok,pose=pcall(d.pose)
  if not ok or not pose then
   d.log('MENU PLACE: head position not available; menus stay as they are | '..tostring(pose))
   -- the aim pause must still happen (a PC's waits for this module)
   self.phase='failed'
   if self.preparked then self.preparked=nil;put_back(self.saved,'no head position') end -- V278
   if d.hold then pcall(d.hold,true) end
   return
  end
  local room=nil
  -- V228: on the tablet at the LEFT hand when that is switched on and the hand is held up
  local tab=nil
  if d.tablet then pcall(function() tab=d.tablet(pose,false) end) end
  local v
  self.lean=nil
  if tab then
   self.lean=tab.lean -- V278: a leaning tablet (nil = upright, as before)
   v=M.at_point(tab.point,pose.origin,M.lean_offset(pose.offset,tab.lean),tab.size,self.numbers.size)
   if tab.hidden then M.park(v) end
   self.parked=tab.hidden==true
   local dx,dy,dz=tab.point.x-pose.head.x,tab.point.y-pose.head.y,tab.point.z-pose.head.z
   v.from_head=math.sqrt(dx*dx+dy*dy+dz*dz)
   self.tablet=true;self.follows=0
  else
   self.tablet=nil
   pcall(function() room=d.room(self.numbers.distance) end)
   self.numbers.near=d.settings and d.settings.near or nil -- V206
   v=M.values(self.numbers,pose.head,pose.origin,pose.offset,room)
  end
  local saved=self.saved
  s.open=true;pcall(d.save)
  self.preparked=nil
  -- V278: a leaning tablet needs UEVR's own pitch adjust; every other placed menu has it off
  d.set('UI_FollowView','false');d.set('UI_OverlayType','0');d.set('VR_DecoupledPitchUIAdjust',(tab and tab.lean~=nil) and 'true' or 'false')
  d.set('UI_Distance',text(v.distance));d.set('UI_X_Offset',text(v.x));d.set('UI_Y_Offset',text(v.y));d.set('UI_Size',text(v.size))
  self.values=v;self.scale=v.scale;self.phase='placed';self.placements=self.placements+1
  -- V230: a tablet may bring its own way of growing (it rises out of the hand); a parked picture does not grow
  if tab and tab.hidden then self.grow=nil
  elseif tab and tab.grow then self.grow={start=os.clock(),size=v.size,from=tab.grow.from,s=tab.grow.s};pcall(d.set,'UI_Size',text(v.size*tab.grow.from))
  elseif s.grow~=false then self.grow={start=os.clock(),size=v.size};pcall(d.set,'UI_Size',text(v.size*M.GROW_FROM)) end
  if v.shortened then self.shortened=self.shortened+1 end
  if self.tablet then
   self.tablets=(self.tablets or 0)+1
   self.status=string.format('Menu on the tablet at your LEFT hand (%.0f cm wide)',tab.width_cm or 0)
   -- what UEVR itself now holds: shows whether it took values this small
   if self.parked and not tab.native then d.log('TABLET: this menu is shown on the TILTING tablet; UEVR\'s own picture is parked out of sight') end
   d.log(string.format('TABLET: menu on the tablet at your LEFT hand | width_cm=%.0f | height_m=%.2f | from_eyes_m=%.2f | uevr_distance=%.2f x=%.2f y=%.2f | pushed_out_by_uevr_limit_m=%.2f | uevr_now_holds size=%s distance=%s | aim_was=%d | times=%d',
    tab.width_cm or 0,v.size,v.from_head,v.distance,v.x,v.y,v.pushed or 0,tostring(d.get('UI_Size')),tostring(d.get('UI_Distance')),self.base_method,self.tablets))
   if d.hold then pcall(d.hold,true) end
   return
  end
  self.status=string.format('Menu placed %.1f m in front of you%s',v.from_head,v.shortened and ' (brought in front of something)' or '')
  d.log(string.format('MENU PLACE: placed | from_head_m=%.2f | free_space_m=%s | size_m=%.2f (yours %.2f) | uevr_distance=%.2f x=%.2f y=%.2f | aim_was=%d | frames_aligning=%d',
   v.from_head,room and string.format('%.2f',room) or 'plenty',v.size,self.numbers.size,v.distance,v.x,v.y,self.base_method,self.frames))
  if d.hold then pcall(d.hold,true) end
 end
 -- The size changed from outside (the PC's stick resize): keep the pointer's idea of it right.
 function self:size_now(size) if self.values and tonumber(size) then self.values.size=tonumber(size) end end
 function self:closed(why)
  if self.phase=='idle' then return end
  end_align()
  if self.phase=='failed' and d.hold then pcall(d.hold,false) end
  if self.phase=='placed' then
   if d.hold then pcall(d.hold,false) end
   put_back(self.saved,why or 'menu closed')
  elseif self.preparked then put_back(self.saved,'closed before it was placed') end -- V278
  self.preparked=nil;self.lean=nil
  if self.tablet and (self.tablets or 0)<=12 then d.log('TABLET: closed | times_it_followed_the_hand='..tostring(self.follows or 0)) end
  self.phase='idle';self.values=nil;self.scale=1;self.status='No menu open';self.grow=nil;self.tablet=nil;self.parked=nil
 end
 -- For the pointer: the panel seen from the head, or nil when no menu is placed.
 function self:panel(aspect)
  if self.phase~='placed' or not self.values then return nil end
  local ok,pose=pcall(d.pose)
  if not ok or not pose then return nil end
  return M.panel(self.values,pose.head,pose.head_rotation,pose.origin,M.lean_offset(pose.offset,self.lean),aspect)
 end
 function self:report_line() return string.format('MENU PLACE | placed=%d | brought_in_front_of_something=%d | on_the_tablet=%d',self.placements,self.shortened,self.tablets or 0) end
 return self
end
return M
