-- V102: a held melee weapon hits a wall and stops.
--
-- V101 drew the weapon back along its own length. In the headset that read as
-- the weapon sliding down through the hand and flickering in and out of the
-- wall (log: 93 contacts in a few minutes, re-touching every 0.1 s): the
-- amount was worked out from the weapon as displayed, which the mod itself
-- had just moved. V102 never measures the displayed weapon while it is
-- stopped. Where the weapon WOULD be is worked out from the hand alone (the
-- weapon's place in the hand is recorded while nothing is in the way).
--
-- What you see:
--  * the hand-to-tip line is checked against the world every frame;
--  * when it is blocked the weapon stays in the hand and is turned back, about
--    the hand, to the last direction that is clear: the tip rests on the
--    surface and slides along it as the hand moves (a swing is stopped by the
--    wall, a drag scrapes along it);
--  * when no turn can clear it (a straight stab, the hand pushed in) the
--    weapon stays exactly where it stopped, in the world, and the hand goes on
--    without it; it is back in the hand when the way is clear, or when the
--    hand is LET_GO cm from where the weapon stopped;
--  * nothing is ever moved along the handle.
-- Hits and damage stay the game's own. Nothing is saved.
--
-- Pure decisions and maths here; the game calls are handed in.
local M={}
M.MIN_LENGTH=18     -- cm from hand to tip; shorter things are left alone
M.NEAR_HAND=10      -- cm; a hit this close to the hand is the hand itself in something
M.MARGIN=3          -- cm the way must be clear beyond the tip before the weapon is let go again
M.CLEAR_HOLD=0.12   -- s the way must stay clear before a stopped weapon is let go
M.CLEAR_THROUGH=0.25 -- the same after it was let go past a wall
M.TURN_FRAMES=4     -- frames a turn must work before a stopped weapon turns with the hand again
M.EDGE=2            -- cm of slack when asking whether the shown direction is still clear
M.LET_GO=45         -- cm between the hand and a weapon stopped in the world before it rejoins the hand
M.STEPS=5           -- halvings when looking for the last clear direction
M.MAX_TURN=150      -- degrees; beyond this no turn is tried
M.RECORD=0.1        -- s between recordings of the weapon's place in the hand
M.BUZZ_GAP=0.12     -- s between scrape buzzes
M.FX=false          -- V106: the game's impact effect call throws; off until it is understood
M.FX_GAP=0.25       -- s between impact effects
M.FX_SPEED=120      -- cm/s of tip speed for an impact effect
M.SCRAPE_SPEED=60   -- cm/s of tip speed that counts as scraping
M.MAX_LOGGED=12
M.RETURN=0.12     -- V121: s a weapon takes to slide back into the hand after a wall (it used to snap)
local function len(x,y,z) return math.sqrt(x*x+y*y+z*z) end
local function sub(a,b) return {X=a.X-b.X,Y=a.Y-b.Y,Z=a.Z-b.Z} end
local function unit(v) local n=len(v.X,v.Y,v.Z);if n<1e-6 then return nil,0 end;return {X=v.X/n,Y=v.Y/n,Z=v.Z/n},n end
local function dot(a,b) return a.X*b.X+a.Y*b.Y+a.Z*b.Z end
local function cross(a,b) return {X=a.Y*b.Z-a.Z*b.Y,Y=a.Z*b.X-a.X*b.Z,Z=a.X*b.Y-a.Y*b.X} end
-- The far end of a box's longest side, seen from the hand (all in the weapon's own space).
function M.tip(origin,extent,scale,grip)
 local long='X'
 for _,a in ipairs({'X','Y','Z'}) do if extent[a]*math.abs(scale[a])>extent[long]*math.abs(scale[long]) then long=a end end
 local best,best_d=nil,-1
 for _,sign in ipairs({1,-1}) do
  local p={X=origin.X,Y=origin.Y,Z=origin.Z};p[long]=p[long]+sign*extent[long]
  local d=len((p.X-grip.X)*scale.X,(p.Y-grip.Y)*scale.Y,(p.Z-grip.Z)*scale.Z)
  if d>best_d then best,best_d=p,d end
 end
 return best,best_d,long
end
-- A world direction written in a frame's own units (axes are unit vectors).
function M.to_local(v,f)
 local function part(a,s) s=(math.abs(s)>1e-4) and s or 1;return dot(v,a)/s end
 return {X=part(f.forward,f.scale.X),Y=part(f.right,f.scale.Y),Z=part(f.up,f.scale.Z)}
end
function M.dir_to_world(p,f)
 return {X=f.forward.X*p.X+f.right.X*p.Y+f.up.X*p.Z,Y=f.forward.Y*p.X+f.right.Y*p.Y+f.up.Y*p.Z,Z=f.forward.Z*p.X+f.right.Z*p.Y+f.up.Z*p.Z}
end
function M.to_world(p,f)
 local w=M.dir_to_world({X=p.X*f.scale.X,Y=p.Y*f.scale.Y,Z=p.Z*f.scale.Z},f)
 return {X=f.location.X+w.X,Y=f.location.Y+w.Y,Z=f.location.Z+w.Z}
end
-- Turn x by the turn that takes unit a onto unit b.
function M.turn(x,a,b)
 local k,s=unit(cross(a,b));local c=dot(a,b)
 if not k then return {X=x.X,Y=x.Y,Z=x.Z} end
 local kx=cross(k,x);local kd=dot(k,x)*(1-c)
 return {X=x.X*c+kx.X*s+k.X*kd,Y=x.Y*c+kx.Y*s+k.Y*kd,Z=x.Z*c+kx.Z*s+k.Z*kd}
end
function M.rotator(x,y,z)
 local atan=math.atan2 or math.atan
 local pitch=atan(x.Z,math.sqrt(x.X*x.X+x.Y*x.Y));local yaw=atan(x.Y,x.X)
 local sx,sy=-math.sin(yaw),math.cos(yaw)
 local roll=atan(z.X*sx+z.Y*sy,y.X*sx+y.Y*sy)
 return {Pitch=math.deg(pitch),Yaw=math.deg(yaw),Roll=math.deg(roll)}
end
-- V108: the turn that points a weapon's long side along the aim. Returns the
-- weapon's new axes, or nil when it already points that way (within 1 degree).
function M.point_along(f,axis,aim)
 local a=unit(axis);local to=unit(aim)
 if not a or not to then return nil end
 local c=dot(a,to)
 if c>0.99985 then return nil end
 local function t(v)
  if c<-0.9999 then
   -- exactly backwards: half a turn about the weapon's own up
   local along=dot(v,f.up)
   return {X=2*f.up.X*along-v.X,Y=2*f.up.Y*along-v.Y,Z=2*f.up.Z*along-v.Z}
  end
  return M.turn(v,a,to)
 end
 return {forward=t(f.forward),right=t(f.right),up=t(f.up)},math.deg(math.acos(math.max(-1,math.min(1,c))))
end
function M.new(d)
 local s=d.settings
 if s.melee_wall==nil then s.melee_wall=true end
 if s.melee_wall_buzz==nil then s.melee_wall_buzz=true end
 if s.melee_wall_fx==nil then s.melee_wall_fx=false end
 local self={key=nil,contacts=0,turned=0,stopped=0,let_go=0,logged=0,status='idle',last_buzz=-10,last_fx=-10,recorded=-10,fx_ok=0,fx_failed=0}
 function self:forget()
  self.ret=nil;self.key=nil;self.fit=nil;self.blocked=false;self.through=false;self.shown=nil;self.base=nil;self.clear=nil;self.last_tip=nil;self.last_grip=nil;self.last_head=nil;self.head_local=nil;self.status='idle'
 end
 -- Put the weapon back in the hand as the calibration has it.
 -- V121: with "now", it slides back over M.RETURN instead of jumping (25-50 cm in one frame in the V120 log).
 local function restore(w,now)
  if self.blocked and self.base and w then
   if now and self.shown then self.ret={from=self.shown,base=self.base,start=now}
   else w.set_relative(self.base.location,self.base.rotation) end
  end
  self.blocked=false;self.shown=nil;self.base=nil
 end
 -- The weapon's place in the hand, recorded while nothing is in the way.
 local function record(w)
  local g,f=w.grip_frame(),w.frame()
  if not g or not f then return false end
  g.scale={X=1,Y=1,Z=1}
  local tip=M.to_world(self.tip_local,f)
  self.fit={origin=M.to_local(sub(f.location,g.location),g),forward=M.to_local(f.forward,g),right=M.to_local(f.right,g),up=M.to_local(f.up,g),
   tip=M.to_local(sub(tip,g.location),g)}
  self.length=len(self.fit.tip.X,self.fit.tip.Y,self.fit.tip.Z)
  -- V328: the weapon's head (libs/abiotic_weapon_shapes.lua), kept in the hand's own space
  if self.head_local then
   local head={}
   for i,l in ipairs(self.head_local) do
    head[i]={a=M.to_local(sub(M.to_world({X=l[1],Y=l[2],Z=l[3]},f),g.location),g),b=M.to_local(sub(M.to_world({X=l[4],Y=l[5],Z=l[6]},f),g.location),g)}
   end
   self.fit.head=head
  end
  return true
 end
 -- Where the weapon would be now with nothing in the way.
 local function real(w)
  local g=w.grip_frame()
  if not g then return nil end
  g.scale={X=1,Y=1,Z=1}
  local fit=self.fit
  local p={grip=g.location,origin=M.to_world(fit.origin,g),forward=M.dir_to_world(fit.forward,g),right=M.dir_to_world(fit.right,g),up=M.dir_to_world(fit.up,g),tip=M.to_world(fit.tip,g)}
  p.dir=unit(sub(p.tip,p.grip))
  -- V328: where the head's edges are now (the same tables every frame)
  if fit.head then
   local out=self.head_out
   if not out then out={};self.head_out=out end
   local l,fw,rt,up=g.location,g.forward,g.right,g.up
   for i=1,#fit.head do
    local h,o=fit.head[i],out[i]
    if not o then o={a={},b={}};out[i]=o end
    local q=h.a
    o.a.X,o.a.Y,o.a.Z=l.X+fw.X*q.X+rt.X*q.Y+up.X*q.Z,l.Y+fw.Y*q.X+rt.Y*q.Y+up.Y*q.Z,l.Z+fw.Z*q.X+rt.Z*q.Y+up.Z*q.Z
    q=h.b
    o.b.X,o.b.Y,o.b.Z=l.X+fw.X*q.X+rt.X*q.Y+up.X*q.Z,l.Y+fw.Y*q.X+rt.Y*q.Y+up.Y*q.Z,l.Z+fw.Z*q.X+rt.Z*q.Y+up.Z*q.Z
   end
   for i=#out,#fit.head+1,-1 do out[i]=nil end
   p.head=out
  end
  return p
 end
 -- The real pose turned about the hand so that it points along dir.
 local function turned(p,dir)
  local function t(v) return M.turn(v,p.dir,dir) end
  local o=t(sub(p.origin,p.grip))
  return {grip=p.grip,origin={X=p.grip.X+o.X,Y=p.grip.Y+o.Y,Z=p.grip.Z+o.Z},forward=t(p.forward),right=t(p.right),up=t(p.up),dir=dir,
   tip={X=p.grip.X+dir.X*self.length,Y=p.grip.Y+dir.Y*self.length,Z=p.grip.Z+dir.Z*self.length}}
 end
 local function blocked_along(w,from,dir,far)
  local hit,detail=w.trace(from,dir,far)
  if hit and hit>=M.NEAR_HAND and hit<far then return hit,detail end
  return nil
 end
 function self:frame(dt)
  local w=d.held()
  if not w or s.melee_wall==false or w.key~=self.key then
   -- Put away, changed, a menu opened or switched off: back in the hand first.
   if self.key then pcall(restore,self.last_w);self:forget();self.last_w=nil end
   if not w or s.melee_wall==false then return false end
  end
  self.last_w=w
  dt=math.max(0.001,math.min(0.1,tonumber(dt) or 0.011))
  local now=d.now()
  if w.key~=self.key then
   self.key=w.key
   local b=w.bounds();local f=w.frame();local g=w.grip_frame()
   if not b or not f or not g then self.status='no size known for this weapon';return false end
   local grip_local=M.to_local(sub(g.location,f.location),f)
   local tip,_,axis=M.tip(b.origin,b.extent,f.scale,grip_local)
   self.tip_local=tip;self.center_local={X=b.origin.X,Y=b.origin.Y,Z=b.origin.Z}
   self.head_local=nil
   if d.head then pcall(function() self.head_local=d.head(w.name) end) end
   if not record(w) then self.tip_local=nil;return false end
   self.recorded=now
   if self.logged<M.MAX_LOGGED then
    self.logged=self.logged+1
    d.log(string.format('MELEE WALL weapon | weapon=%s | hand_to_tip_cm=%.0f | long_side=%s%s',tostring(w.name),self.length,axis,
     self.length<M.MIN_LENGTH and ' | too short, left alone' or '')..(self.head_local and ' | has a wide head: its real edges are used' or ''))
   end
  end
  if not self.fit or self.length<M.MIN_LENGTH then return false end
  local p=real(w)
  if not p or not p.dir then return false end
  if self.ret then
   local k=(now-self.ret.start)/M.RETURN
   if k>=1 then
    w.set_relative(self.ret.base.location,self.ret.base.rotation);self.ret=nil
   else
    local a,e=self.ret.from,k*k*(3-2*k)
    local function mix(u,v) return {X=u.X+(v.X-u.X)*e,Y=u.Y+(v.Y-u.Y)*e,Z=u.Z+(v.Z-u.Z)*e} end
    local fw,rt,up=unit(mix(a.forward,p.forward)),unit(mix(a.right,p.right)),unit(mix(a.up,p.up))
    if fw and rt and up then w.set_world(mix(a.origin,p.origin),M.rotator(fw,rt,up)) end
    self.status='sliding back into the hand'
    self.last_tip=p.tip;self.last_grip=p.grip;self.last_head=p.head
    return false
   end
  end
  local speed=0
  if self.last_tip then speed=len(p.tip.X-self.last_tip.X,p.tip.Y-self.last_tip.Y,p.tip.Z-self.last_tip.Z)/dt end
  self.last_tip=p.tip;self.last_grip=p.grip;self.last_head=p.head -- V202: the blade's base too (UE4SS contact hits)
  -- V106: one steady object. The V102 version let go on a single clear
  -- frame, counted a hit right at the hand as "clear", and could hop between
  -- "turned" and "stopped" every frame at the edge of a surface: the weapon
  -- blinked between two places. Now every change of state has to hold for a
  -- moment before it is acted on.
  local reach=self.length+((self.blocked or self.through) and M.MARGIN or 0)
  local raw,detail=w.trace(p.grip,p.dir,reach)
  if raw and raw>=reach then raw=nil end
  local hit=(raw and raw>=M.NEAR_HAND) and raw or nil
  -- V139: settings.melee_wall_move==false: the weapon NEVER moves in the hand
  -- (no stopping, turning, sliding or phasing at walls). Touches are still felt
  -- (buzz) and reported (touch point / speed for the melee hit).
  if s.melee_wall_move==false then
   if hit then
    local first=not self.blocked
    if first then
     self.blocked=true;self.contacts=self.contacts+1
     self.touch={X=p.grip.X+p.dir.X*hit,Y=p.grip.Y+p.dir.Y*hit,Z=p.grip.Z+p.dir.Z*hit};self.touch_at=now;self.touch_speed=speed
     if self.logged<M.MAX_LOGGED then
      self.logged=self.logged+1
      d.log(string.format('MELEE WALL touch (weapon stays in the hand) | weapon=%s | wall_at_cm=%.0f of %.0f | tip_speed_cm_s=%.0f',tostring(w.name),hit,self.length,speed))
     end
     if s.melee_wall_buzz~=false and d.buzz then self.last_buzz=now;d.buzz(math.max(0.25,math.min(1,speed/400)),0.06) end
    elseif s.melee_wall_buzz~=false and d.buzz and speed>M.SCRAPE_SPEED and now-self.last_buzz>=M.BUZZ_GAP then
     self.last_buzz=now;d.buzz(math.max(0.12,math.min(0.5,speed/800)),0.03)
    end
    self.status='touching (weapon stays in the hand)'
   else
    self.blocked=false;self.status='clear'
    if not raw and now-self.recorded>=M.RECORD and w.animating~=true then self.recorded=now;record(w) end
   end
   return false
  end
  if not self.blocked and not self.through then
   if not hit then
    -- Free. (Something right at the hand does not start a stop.)
    self.clear=p;self.status='clear'
    -- Keep the record of the weapon's place in the hand fresh (calibration
    -- may be edited), but never while the game is animating the weapon.
    if not raw and now-self.recorded>=M.RECORD and w.animating~=true then self.recorded=now;record(w) end
    return false
   end
  elseif raw then
   self.clear_since=nil
  else
   -- Nothing in the way any more: let go only after it has stayed that way.
   self.clear_since=self.clear_since or now
   if now-self.clear_since>=(self.through and M.CLEAR_THROUGH or M.CLEAR_HOLD) then
    if self.blocked then restore(w,now) end
    self.through=false;self.clear_since=nil;self.turn_ok=0;self.clear=p;self.status='clear'
    return false
   end
  end
  if self.through then return false end
  local first=not self.blocked
  if first then
   self.blocked=true;self.contacts=self.contacts+1;self.clear_since=nil;self.turn_ok=0;self.mode=nil
   -- V117: where the tip met the surface (the melee swing is aimed here)
   self.touch={X=p.grip.X+p.dir.X*hit,Y=p.grip.Y+p.dir.Y*hit,Z=p.grip.Z+p.dir.Z*hit};self.touch_at=now;self.touch_speed=speed
   self.base=w.relative()
   if not self.base then self.blocked=false;return false end
   self.shown=self.clear or p
   if self.logged<M.MAX_LOGGED then
    self.logged=self.logged+1
    d.log(string.format('MELEE WALL touch | weapon=%s | wall_at_cm=%.0f of %.0f | tip_speed_cm_s=%.0f',tostring(w.name),hit,self.length,speed))
   end
  end
  local how=self.mode or 'stopped'
  if hit then
   -- 1. Turn back, about the hand, toward the direction it was last shown in.
   local was=self.shown.dir
   local angle=math.deg(math.acos(math.max(-1,math.min(1,dot(was,p.dir)))))
   -- (a weapon already resting on a surface may graze it by EDGE cm; a new stop may not)
   local can=angle<=M.MAX_TURN and not blocked_along(w,p.grip,was,self.length-(self.mode=='turned' and M.EDGE or 0))
   if can then self.turn_ok=(self.turn_ok or 0)+1 else self.turn_ok=0 end
   -- A stopped weapon goes back to turning with the hand only after the
   -- turn has worked several frames running.
   if can and (first or self.mode=='turned' or self.turn_ok>=M.TURN_FRAMES) then
    local good=was;local lo,hi=0,1
    for _=1,M.STEPS do
     local mid=(lo+hi)/2
     local try=unit({X=was.X+(p.dir.X-was.X)*mid,Y=was.Y+(p.dir.Y-was.Y)*mid,Z=was.Z+(p.dir.Z-was.Z)*mid})
     if try and not blocked_along(w,p.grip,try,self.length) then lo=mid;good=try else hi=mid end
    end
    self.shown=turned(p,good);how='turned'
    if first then self.turned=self.turned+1 end
   else
    -- 2. No turn clears it: it stays where it stopped, until the hand is far from it.
    how='stopped'
    if first then self.stopped=self.stopped+1 end
    -- V122: it no longer freezes where it touched ("it cannot drag"). It follows
    -- the hand along the surface and back out; only pushing further INTO the
    -- surface is held off. The tip is kept out of whatever is in front of it.
    do
     local sh=self.shown
     local dv=sub(p.grip,sh.grip)
     local along=dot(dv,sh.dir)
     local mv=along<0 and dv or {X=dv.X-sh.dir.X*along,Y=dv.Y-sh.dir.Y*along,Z=dv.Z-sh.dir.Z*along}
     if len(mv.X,mv.Y,mv.Z)>0.01 then
      local np={grip={X=sh.grip.X+mv.X,Y=sh.grip.Y+mv.Y,Z=sh.grip.Z+mv.Z},origin={X=sh.origin.X+mv.X,Y=sh.origin.Y+mv.Y,Z=sh.origin.Z+mv.Z},
       tip={X=sh.tip.X+mv.X,Y=sh.tip.Y+mv.Y,Z=sh.tip.Z+mv.Z},forward=sh.forward,right=sh.right,up=sh.up,dir=sh.dir}
      local h2=blocked_along(w,np.grip,np.dir,self.length+M.EDGE)
      if h2 and h2<self.length then
       local back=h2-self.length
       for _,k in ipairs({'grip','origin','tip'}) do np[k]={X=np[k].X+np.dir.X*back,Y=np[k].Y+np.dir.Y*back,Z=np[k].Z+np.dir.Z*back} end
      end
      self.shown=np
     end
    end
    local gap=len(p.grip.X-self.shown.grip.X,p.grip.Y-self.shown.grip.Y,p.grip.Z-self.shown.grip.Z)
    if gap>M.LET_GO then
     self.let_go=self.let_go+1
     restore(w,now);self.through=true;self.clear_since=nil;self.status='past the wall, back in the hand'
     return false
    end
   end
   self.mode=how
  end
  -- (no usable hit this frame: the hand is in something, or the way has only just cleared - it stays exactly where it is)
  w.set_world(self.shown.origin,M.rotator(self.shown.forward,self.shown.right,self.shown.up))
  self.status=how=='turned' and 'resting on a surface' or 'stopped at a surface'
  -- Scraping is the weapon you see moving along the surface, not the hand turning behind it.
  local st=self.shown.tip;local scrape=0
  if self.shown_tip and not first then scrape=len(st.X-self.shown_tip.X,st.Y-self.shown_tip.Y,st.Z-self.shown_tip.Z)/dt end
  self.shown_tip=st
  if s.melee_wall_buzz~=false and d.buzz then
   if first then
    self.last_buzz=now;d.buzz(math.max(0.25,math.min(1,speed/400)),0.06)
   elseif scrape>M.SCRAPE_SPEED and now-self.last_buzz>=M.BUZZ_GAP then
    self.last_buzz=now;d.buzz(math.max(0.12,math.min(0.5,scrape/800)),0.03)
   end
  end
  if first and M.FX and s.melee_wall_fx==true and d.fx and speed>=M.FX_SPEED and now-self.last_fx>=M.FX_GAP then
   self.last_fx=now
   local ok,why=pcall(d.fx,detail,{X=p.grip.X+p.dir.X*hit,Y=p.grip.Y+p.dir.Y*hit,Z=p.grip.Z+p.dir.Z*hit},p.dir,p.tip)
   if ok and why~=false then self.fx_ok=self.fx_ok+1 else
    self.fx_failed=self.fx_failed+1
    if self.fx_failed<=3 then d.log('MELEE WALL impact effect not played: '..tostring(why)) end
   end
  end
  return true
 end
 function self:stats()
  return string.format('contacts=%d | turned_at_first_touch=%d | stopped_at_first_touch=%d | let_go_past_wall=%d | impact_effects=%d played / %d failed',
   self.contacts,self.turned,self.stopped,self.let_go,self.fx_ok,self.fx_failed)
 end
 return self
end
return M
