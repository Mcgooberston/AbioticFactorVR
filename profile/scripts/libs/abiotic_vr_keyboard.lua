-- V102: a keyboard you poke with your fingers, for the in-game PCs (and any
-- other text field).
--
-- A flat panel with a picture of a keyboard floats in front of your chest.
-- Push a fingertip (either hand) through a key to type it. No trigger: the
-- trigger stays the mouse click on the PC screen. Each key is sent to the
-- game as a real key press, so whatever text field is being typed in takes it.
--
-- Clicking a text field on the PC makes the headset take focus for a moment
-- (V95) and the mod then gives keyboard focus back to the game, which leaves
-- the text field unselected. So the text field last seen with the typing
-- cursor is remembered, and it is given the cursor back just before a key is
-- sent (a focus given by script should not bring up the headset's keyboard:
-- the engine only asks for one when a field is focused by a click).
--
-- V337 (back, the way the player asked for it): it opens next to the LEFT hand, like the tablet,
-- and then stays where it is in the room. It is typed on with the RIGHT index fingertip.
-- LEFT trigger with the left hand on it: carry it. RIGHT trigger as well: pull the hands apart
-- to make it bigger, together to make it smaller (the size is kept). It comes up by itself when
-- a text field gets the typing cursor, and by hand: RIGHT index fingertip on the LEFT hand for
-- half a second (the same again puts it away).
--
-- Pure decisions here; the game calls are handed in.
local M={}
M.WIDTH=46.0   -- cm
M.HEIGHT=19.0
M.COLUMNS=12
-- token: what is sent (see libs/keyboard.lua). label: what the picture shows.
local function row(text) local out={};for ch in text:gmatch('%S+') do out[#out+1]={token=ch:upper(),label=ch,w=1} end;return out end
local r2=row('q w e r t y u i o p');r2[#r2+1]={token='BACKSPACE',label='<- del',w=2}
local r3=row("a s d f g h j k l '");r3[#r3+1]={token='ENTER',label='enter',w=2}
local r4=row('z x c v b n m , . /');table.insert(r4,1,{token='SHIFT',label='shift',w=2})
M.ROWS={row('1 2 3 4 5 6 7 8 9 0 - ='),r2,r3,r4,
 {{token='SPACE',label='space',w=7},{token='LEFT',label='<',w=1},{token='RIGHT',label='>',w=1},{token=';',label=';',w=1},{token='[',label='[',w=1},{token=']',label=']',w=1}}}
-- Every key with its place on the panel: x,y of the top-left corner and w,h, all 0..1.
function M.keys()
 local out={}
 for r,keys in ipairs(M.ROWS) do
  local x=0
  for _,k in ipairs(keys) do
   out[#out+1]={token=k.token,label=k.label,x=x/M.COLUMNS,y=(r-1)/#M.ROWS,w=k.w/M.COLUMNS,h=1/#M.ROWS}
   x=x+k.w
  end
 end
 return out
end
local KEYS=M.keys()
function M.key_at(x,y)
 if x<0 or x>=1 or y<0 or y>=1 then return nil end
 for _,k in ipairs(KEYS) do if x>=k.x and x<k.x+k.w and y>=k.y and y<k.y+k.h then return k end end
end
M.PRESS=0.3      -- cm through the panel that counts as a press
M.ARM=1.5        -- cm in front of the panel a finger must have been before it can press (again)
M.TOO_DEEP=7     -- cm behind the panel: a hand passing through from behind is not a press
M.HOVER=9        -- cm in front within which the key under the finger is marked
M.GAP=0.07       -- s between keys sent
M.AFTER_FOCUS=0.12 -- s between giving a text field the cursor and sending the key
M.REPEAT_AFTER=0.55;M.REPEAT=0.11 -- holding the delete key
M.MAX_LOGGED=40
-- A point seen from the panel: x,y 0..1 across and down, depth in cm (positive = through it).
function M.on_panel(p,f)
 local dx,dy,dz=p.X-f.origin.X,p.Y-f.origin.Y,p.Z-f.origin.Z
 local function dot(a) return dx*a.X+dy*a.Y+dz*a.Z end
 return dot(f.right)/M.WIDTH/(f.size or 1)+0.5,0.5-dot(f.up)/M.HEIGHT/(f.size or 1),-dot(f.normal)
end
-- Where the centre of a key (or part of one) is in the world. lift: cm toward you.
function M.to_world(x,y,f,lift)
 local a,b=(x-0.5)*M.WIDTH*(f.size or 1),(0.5-y)*M.HEIGHT*(f.size or 1);lift=lift or 0
 return {X=f.origin.X+f.right.X*a+f.up.X*b+f.normal.X*lift,Y=f.origin.Y+f.right.Y*a+f.up.Y*b+f.normal.Y*lift,Z=f.origin.Z+f.right.Z*a+f.up.Z*b+f.normal.Z*lift}
end
-- The panel for a head at `head` looking along `forward` (any pitch): in front, below the eyes, tilted toward the face.
function M.frame_for(head,forward,s)
 local fx,fy=forward.X,forward.Y;local n=math.sqrt(fx*fx+fy*fy)
 if n<0.05 then return nil end
 fx,fy=fx/n,fy/n
 local t=math.rad(s.tilt)
 local c,sn=math.cos(t),math.sin(t)
 return {origin={X=head.X+fx*s.distance,Y=head.Y+fy*s.distance,Z=head.Z-s.drop},
  right={X=-fy,Y=fx,Z=0},up={X=fx*c,Y=fy*c,Z=sn},normal={X=-fx*sn,Y=-fy*sn,Z=c},size=s.size}
end
local function clamp(v,lo,hi,default) v=tonumber(v) or default;if v<lo then return lo elseif v>hi then return hi end;return v end
-- ---- V337 -------------------------------------------------------------------
M.SIZE_MIN,M.SIZE_MAX=0.6,2.2
M.OPEN_GAP=8      -- cm between the LEFT hand and the panel's left edge when it opens (the hand is beside the keys, not on them)
M.OPEN_UP=5       -- cm above the hand
M.OPEN_AWAY=6     -- cm beyond it
M.CARRY_REACH=20  -- cm from the panel within which the LEFT trigger takes hold of it
M.GRAB_ON=0.55;M.GRAB_OFF=0.30 -- the tablet's trigger values
M.STRETCH_MIN=8   -- cm: hands nearer than this do not start a resize (the ratio would jump)
M.GESTURE_CM=7    -- RIGHT index fingertip this near the LEFT hand ...
M.GESTURE_S=0.5   -- ... for this long: show / put away
M.GESTURE_CLEAR=14 -- cm apart before it can be done again
function M.down(was,value) value=tonumber(value) or 0;if was then return value>M.GRAB_OFF end;return value>=M.GRAB_ON end
-- A panel with its middle at `origin`, facing a head at `head`, tilted. keep: the frame to copy the
-- facing from when the head is straight above / below the middle.
function M.frame_facing(origin,head,tilt,size,keep)
 local fx,fy=origin.X-head.X,origin.Y-head.Y;local n=math.sqrt(fx*fx+fy*fy)
 if n<5 then
  if not keep then return nil end
  return {origin={X=origin.X,Y=origin.Y,Z=origin.Z},right=keep.right,up=keep.up,normal=keep.normal,size=size}
 end
 fx,fy=fx/n,fy/n
 local t=math.rad(tilt);local c,sn=math.cos(t),math.sin(t)
 return {origin={X=origin.X,Y=origin.Y,Z=origin.Z},right={X=-fy,Y=fx,Z=0},up={X=fx*c,Y=fy*c,Z=sn},normal={X=-fx*sn,Y=-fy*sn,Z=c},size=size}
end
-- Where it opens: beside the LEFT hand, toward the middle of the body, facing the head.
function M.frame_at_hand(hand,head,s)
 local fx,fy=hand.X-head.X,hand.Y-head.Y;local n=math.sqrt(fx*fx+fy*fy)
 if n<5 then return nil end
 fx,fy=fx/n,fy/n
 local right=M.WIDTH*(s.size or 1)/2+M.OPEN_GAP
 local origin={X=hand.X-fy*right+fx*M.OPEN_AWAY,Y=hand.Y+fx*right+fy*M.OPEN_AWAY,Z=hand.Z+M.OPEN_UP}
 return M.frame_facing(origin,head,s.tilt,s.size,nil)
end
-- How far a point is from the panel (0 = on it), cm.
function M.reach(p,f)
 local x,y,depth=M.on_panel(p,f)
 local sz=f.size or 1
 local dx=math.max(0,math.abs(x-0.5)-0.5)*M.WIDTH*sz
 local dy=math.max(0,math.abs(y-0.5)-0.5)*M.HEIGHT*sz
 return math.sqrt(dx*dx+dy*dy+depth*depth)
end
local function dist(a,b) return math.sqrt((a.X-b.X)^2+(a.Y-b.Y)^2+(a.Z-b.Z)^2) end
function M.new(d)
 local s=d.settings
 if s.enabled==nil then s.enabled=true end
 s.distance=clamp(s.distance,20,80,40);s.drop=clamp(s.drop,10,80,38);s.tilt=clamp(s.tilt,0,90,35);s.size=clamp(s.size,M.SIZE_MIN,M.SIZE_MAX,1.0)
 s.turn=math.floor(clamp(s.turn,0,3,0));if s.mirror==nil then s.mirror=false end
 local self={shown=false,manual=false,pc=false,auto=false,frame_now=nil,fingers={},queue={},next_send=0,shift=false,typed=0,logged=0,sent=0,refocused=0,no_field=0,
  status='Keyboard hidden',failed=false,carries=0,resizes=0,gestures=0,gesture={}}
 local function want() return (self.manual or (self.auto and s.enabled~=false)) and not self.failed end
 local function hide()
  if self.shown then
   self.shown=false;pcall(d.show,false);self.fingers={};self.hover=nil;self.carry=nil;self.stretch=nil;self.near=false
   d.log(string.format('KEYBOARD put away | keys_poked=%d | sent=%d',self.typed,self.sent))
  end
  self.status=self.failed and 'Keyboard could not be made (see the log)' or 'Keyboard hidden'
 end
 function self:place()
  local f=(d.frame_open and d.frame_open(s)) or d.frame_from_head(s)
  if f then self.frame_now=f;pcall(d.place,f,s);self.fingers={};self.carry=nil;self.stretch=nil end
  return f~=nil
 end
 function self:set_pc(open) self.pc=open==true;if not open then self.queue={} end end
 -- a text field has the typing cursor (true) / the menu it was in has closed (false)
 -- (put away by hand while a text field has the cursor: it stays away until that menu has closed)
 function self:set_auto(on)
  if on~=true then self.auto=false;self.dismissed=nil;if not self.manual then self.queue={} end;return end
  if not self.dismissed then self.auto=true end
 end
 function self:toggle()
  local was=self.manual or (self.shown and self.auto)
  self.manual=not was
  if was then self.dismissed=self.auto or nil;self.auto=false end
  self.failed=false
  return self.manual
 end
 function self:forget() self.shown=false;self.frame_now=nil;self.fingers={};self.queue={};self.hover=nil;self.manual=false;self.pc=false;self.auto=false;self.dismissed=nil;self.carry=nil;self.stretch=nil;self.near=false;self.gesture={} end
 -- RIGHT index fingertip held on the LEFT hand: show / put away. tip, left: places; busy: the
 -- right hand holds something or a trigger is down. Returns true the moment it is done.
 function self:gesture_step(tip,left,busy,now)
  local g=self.gesture
  if not tip or not left then g.since=nil;return false end
  local apart=dist(tip,left)
  if g.wait then if apart>=M.GESTURE_CLEAR then g.wait=nil end;g.since=nil;return false end
  -- a fingertip over the keys is typing (the LEFT hand may well be right beside them)
  local typing=false
  if self.shown and self.frame_now then
   local x,y,depth=M.on_panel(tip,self.frame_now)
   typing=x>=0 and x<=1 and y>=0 and y<=1 and depth>-M.HOVER and depth<M.TOO_DEEP
  end
  if busy or typing or self.carry or apart>M.GESTURE_CM then g.since=nil;return false end
  g.since=g.since or now
  if now-g.since<M.GESTURE_S then return false end
  g.since=nil;g.wait=true;self.gestures=self.gestures+1
  local on=self:toggle()
  d.log(string.format('KEYBOARD by hand | RIGHT fingertip held on the LEFT hand: %s | times=%d',on and 'shown' or 'put away',self.gestures))
  return true
 end
 local function send(k,now)
  local pattern=k.token
  if self.shift and #k.token==1 then pattern='SHIFT+'..k.token end
  if k.token=='SHIFT' then self.shift=not self.shift;pcall(d.mark_shift,self.shift,self.frame_now);return end
  if self.shift then self.shift=false;pcall(d.mark_shift,false,self.frame_now) end
  self.queue[#self.queue+1]=pattern;self.typed=self.typed+1
 end
 -- LEFT trigger with the left hand on it: carried. RIGHT trigger as well: resized by how far apart the hands are.
 local function carry_step(h,now)
  local f=self.frame_now
  local lt_on=M.down(self.lt_on==true,h.lt)
  local fresh=lt_on and not self.lt_on
  self.lt_on=lt_on
  self.near=h.left~=nil and M.reach(h.left,f)<=M.CARRY_REACH
  if not self.carry then
   if not (fresh and self.near) then return end
   self.carry={off={X=f.origin.X-h.left.X,Y=f.origin.Y-h.left.Y,Z=f.origin.Z-h.left.Z}}
   self.carries=self.carries+1;self.fingers={};pcall(d.mark,nil,false,f);self.hover=nil
   pcall(d.tick,2)
   if self.carries<=6 then d.log(string.format('KEYBOARD: LEFT trigger - carried | times=%d',self.carries)) end
  end
  if not lt_on or not h.left then
   local was=self.stretch~=nil
   self.carry=nil;self.stretch=nil;self.rt_on=false
   s.size=f.size or s.size
   if d.save then pcall(d.save) end
   if self.carries<=6 or was then d.log(string.format('KEYBOARD: let go | stays at %.0f,%.0f,%.0f | size=x%.2f',f.origin.X,f.origin.Y,f.origin.Z,f.size or 1)) end
   return
  end
  local rt_on=h.right~=nil and M.down(self.rt_on==true,h.rt)
  self.rt_on=rt_on
  if rt_on then
   local apart=dist(h.left,h.right)
   if not self.stretch and apart>=M.STRETCH_MIN then
    self.stretch={d0=apart,s0=f.size or 1};self.resizes=self.resizes+1
    pcall(d.tick,1);pcall(d.tick,2)
    if self.resizes<=6 then d.log(string.format('KEYBOARD: both triggers - resizing | hands %.0f cm apart | from x%.2f | times=%d',apart,f.size or 1,self.resizes)) end
   end
   if self.stretch then
    f.size=clamp(self.stretch.s0*apart/math.max(1,self.stretch.d0),M.SIZE_MIN,M.SIZE_MAX,1)
    s.size=f.size
    pcall(d.place,f,s);pcall(d.mark_shift,self.shift,f)
   end
   return
  end
  if self.stretch then
   -- the RIGHT trigger let go: it is carried on from where it is now
   self.stretch=nil
   self.carry.off={X=f.origin.X-h.left.X,Y=f.origin.Y-h.left.Y,Z=f.origin.Z-h.left.Z}
   if d.save then pcall(d.save) end
  end
  local o=self.carry.off
  local nf=M.frame_facing({X=h.left.X+o.X,Y=h.left.Y+o.Y,Z=h.left.Z+o.Z},h.head or h.left,s.tilt,f.size,f)
  if nf then self.frame_now=nf;pcall(d.place,nf,s);pcall(d.mark_shift,self.shift,nf) end
 end
 function self:frame(dt)
  if not want() then hide();return false end
  local now=d.now()
  if not self.shown then
   local ok,why=pcall(d.ensure)
   if not ok or why==false then
    self.failed=true;d.log('KEYBOARD could not be made: '..tostring(why));hide();return false
   end
   if not self:place() then return false end
   self.shown=true;pcall(d.show,true);self.shift=false;pcall(d.mark_shift,false,self.frame_now)
   self.lt_on=true -- a trigger already held when it comes up does not take hold of it
   self.status='Keyboard shown: poke the keys with your RIGHT index fingertip'
   d.log(string.format('KEYBOARD shown | by a text field=%s | by hand=%s | tilt_deg=%.0f | size=x%.2f | at %.0f,%.0f,%.0f',tostring(self.auto),tostring(self.manual),s.tilt,s.size,
    self.frame_now.origin.X,self.frame_now.origin.Y,self.frame_now.origin.Z))
  end
  if d.hands then
   local ok,h=pcall(d.hands)
   if ok and h then carry_step(h,now) end
  end
  local f=self.frame_now
  -- Fingers: press when a tip that was in front goes through a key. Not while it is carried.
  local hover,hover_depth=nil,-1e9
  for i,tip in ipairs((not self.carry) and d.fingertips() or {}) do
   local st=self.fingers[i] or {armed=false,down=nil}
   self.fingers[i]=st
   local x,y,depth=M.on_panel(tip,f)
   local k=M.key_at(x,y)
   if depth<-M.ARM then st.armed=true end
   if k and depth>-M.HOVER and depth<M.TOO_DEEP and depth>hover_depth then hover,hover_depth=k,depth end
   if st.down then
    if depth<M.PRESS-0.2 or not k or k.token~=st.down.token then st.down=nil
    elseif st.down.token=='BACKSPACE' and now-st.since>=M.REPEAT_AFTER and now-st.last>=M.REPEAT then st.last=now;send(st.down,now) end
   elseif k and st.armed and depth>=M.PRESS and depth<M.TOO_DEEP and (st.depth or -1)<M.PRESS then
    st.armed=false;st.down=k;st.since=now;st.last=now
    send(k,now);pcall(d.tick,i);self.pressed=k;self.pressed_at=now
   end
   st.depth=depth
  end
  local mark=hover
  local pressed=self.pressed and now-(self.pressed_at or 0)<0.15
  if pressed then mark=self.pressed end
  if (mark and mark.token)~=(self.hover and self.hover.token) or pressed~=self.was_pressed then
   self.hover=mark;self.was_pressed=pressed;pcall(d.mark,mark,pressed,f)
  end
  -- Send what was typed, one key at a time, to the text field that had the cursor.
  if #self.queue>0 and now>=self.next_send then
   if not self.focus_checked then
    local ok,how=pcall(d.focus)
    how=ok and how or 'none'
    self.focus_checked=true
    if how=='refocused' then self.refocused=self.refocused+1;self.next_send=now+M.AFTER_FOCUS
    elseif how=='none' then self.no_field=self.no_field+1 end
    self.last_focus=how
   end
   if now>=self.next_send then
    local pattern=table.remove(self.queue,1)
    local ok,err=pcall(d.send,pattern)
    self.sent=self.sent+1;self.focus_checked=false;self.next_send=now+M.GAP
    if self.logged<M.MAX_LOGGED or not ok then
     self.logged=self.logged+1
     -- (what was typed is not written down: letters and digits are logged as "a character")
     local what=(#pattern==1 or pattern:match('^SHIFT%+.$')) and 'a character' or pattern
     d.log(string.format('KEYBOARD key | key=%s | text_field=%s | ok=%s%s',what,tostring(self.last_focus),tostring(ok),ok and '' or (' | error='..tostring(err))))
    end
   end
  end
  return true
 end
 function self:report_line() return string.format('KEYBOARD | keys_poked=%d | sent=%d | cursor_given_back=%d | sent_with_no_text_field_known=%d | carried=%d | resized=%d | shown_by_hand=%d',self.typed,self.sent,self.refocused,self.no_field,self.carries,self.resizes,self.gestures) end
 return self
end
return M
