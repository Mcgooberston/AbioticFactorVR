-- "Solid world" (V299-V302): the VR hands and the weapon in the right hand stop at walls,
-- furniture and other solid things, while the real hands keep going.
--
-- Everything solid is a small ball: one in the middle of each hand, and two on a held
-- weapon (its end and its middle). Every frame a ball is swept from where it was allowed
-- to be LAST frame to where the controller wants it NOW.
--
-- V302 (second headset test: "it feels fake like the hands are being stretched ... they
-- should stop at walls"; asked what it should do at a wall: "stay where it touched"):
--   * A ball that meets something STAYS at the point it touched. It no longer follows
--     along the surface. It leaves that point only when the way from there to the real
--     hand is clear again - then it goes straight back to the real hand, quickly.
--   * It is let go sooner (MAX 60 -> 40 cm) and returns faster (EASE 100 -> 450 cm/s),
--     so the arm is not left reaching for a hand far from the real one.
-- V305 (first test with touched things recognised: "feels better and working", but a
-- weapon "swings around its tip" too much): a weapon's end was pinned to the POINT it
-- touched, so every small turn of the real hand, at the end of a 70 cm lever, swung hand
-- and weapon around that point. A weapon ball is now held on the SURFACE it touched: it
-- is moved straight out of the surface and nothing else, so the hand stays as close to the
-- real hand as it can, the end runs along the surface as the wrist turns, and a straight
-- poke only pushes the weapon straight back. (The hand's own ball still stays at its point.)
-- The balls' corrections are added up into one offset for the hand; the weapon is a child
-- of the hand, so it moves with it. Nothing is rotated.
--
-- V309 ("pushing held items into walls seems to push them away ... a reverse magnet"): a
-- weapon ball found INSIDE something is no longer walked out of it a centimetre a frame
-- (up to 12 cm, away from the wall, while the real hand kept pushing in). A weapon is only
-- ever held back to where it touched; found inside, it passes through until it is clear.
-- Each weapon ball also notes what it last did (pt.ev) for the log.
--
-- V327 ("hands still feel like they push back ... I can't exactly touch walls, more like I'm
-- 1 inch from touching them"):
--   * The hand was ONE ball of 3.5 cm in its middle. A flat palm therefore stopped an inch
--     (3.5 + 0.4 - about 1.2 cm of real palm) before the wall, and a pointing finger went
--     4-5 cm into it. The hand is now its real places: the palm (1.6 cm), the knuckle of the
--     middle finger (1.3 cm) and the tips of thumb, index, middle and little finger (0.9 cm),
--     read from the hand's own bones every frame while something is near. Whichever touches
--     first stops the hand, and stays on the spot it touched.
--   * A hand ball found a little inside something was walked OUT of it, a centimetre a frame
--     for up to 12 frames - the push back (taken out for weapons in V309, left in for hands).
--     Gone: resting on a surface it stays; found inside, it passes through until it is clear.
--   * (in the core) the sweeps now meet the triangles you see, not the simplified shapes the
--     game uses for walking into things (a whiteboard on legs is one solid block there).
--
-- V328 ("scan the FModel files and see what else you can refine"): a weapon was two balls on
-- its centre line, whatever its shape. A sledgehammer's face, an axe's blade or a pickaxe's
-- points stand 10-28 cm to the side of that line, so the head went that far into a wall
-- before the weapon stopped. A weapon with a wide head now also carries its head as balls
-- (tip.head, from the game's own model files - libs/abiotic_weapon_shapes.lua); they are
-- held on the surface they touch exactly like the two balls before them. The "anything near
-- the weapon?" sweep is as wide as the head (tip.near).
--
-- V337 ("fingers are like magnets to the wall, my hand and fingers should touch the wall and
-- just touch it, not stick to it"): since V302 a hand ball STAYED at the point it touched
-- until the way from that point to the real hand was clear. Moving the hand along the wall,
-- or lifting it off at a slant while still within a finger's width of it, left the shown
-- hand stuck at that point - up to 40 cm behind the real one - until it let go. A hand ball
-- is now held on the SURFACE, exactly like a weapon ball since V305: it is moved straight
-- out of the surface and nothing else. Along the wall it follows the real hand; the moment
-- the real hand is on the open side it is on the controller again. A straight push still
-- leaves it where it touched. (M.step, the "stay at the point" rule, is kept for reference
-- and for anything that asks for it with M.STICK=true.)
--
-- What never blocks: people and creatures (melee and punching stay as they are) and
-- things the player carries. Pushed further than MAX the hand lets go, passes through,
-- and comes back only when it is clear again.
--
-- Cost: in open air one cheap "is anything near" sweep per hand on alternate frames,
-- plus one along a held weapon. The exact sweeps only run while something is close.
--
-- This file is plain Lua (no engine calls); the engine is reached through `sweep`.
local M={}
M.HAND_R=1.6        -- cm, ball in the middle of the palm (V327: was 3.5 for the whole hand)
M.TIP_R=0.9         -- cm, a fingertip (V327)
M.KNUCKLE_R=1.3     -- cm, a knuckle (V327)
M.GATE_HAND=18      -- cm, "anything near?" ball for a hand (V327: 15 -> 18, the fingertips are checked too)
M.SKIN=0.4          -- cm kept between the ball and the surface
M.MAX=40            -- cm: pushed further than this, the hand lets go and passes through
M.FAST=2500         -- cm/s (relative to the player): only a tracking jump is this fast (V300: swings are solid)
M.WEAPON_R=2.0      -- cm, the balls on a held weapon
M.WEAPON_NEAR=9     -- cm, "anything near the weapon?" (one sweep along its length)
M.TOUCHING=1.5      -- cm: a ball this little inside a surface is resting on it, not stuck in it
M.EASE=450          -- cm/s: how fast a released hand returns to the controller
M.FREE_AFTER=20     -- frames without a touch before a ball goes back to the cheap check
M.JUMP=80           -- cm in one step: a teleport / tracking jump, start again
M.TIP_MIN=14        -- cm: shorter items have no tip ball
M.REHOLD_NEAR=6     -- cm (V340): a ball goes back onto the surface it last truly touched only this near to where it was on it
M.REHOLD_DEEP=6     -- cm (V340): ... and only this little behind it
M.BACK=3            -- cm (V340): how far back a sweep that began touching is begun again

local function len(x,y,z) return math.sqrt(x*x+y*y+z*z) end
M.len=len

function M.point(radius,gate) return {mode='free',r=radius,gate=gate,quiet=0,pen=0} end -- gate nil: woken from outside
function M.reset(pt) pt.mode='free';pt.quiet=0;pt.pen=0;pt.px=nil;pt.lx=nil;pt.held=false;pt.rnx=nil end

-- One ball, one frame.
--  tx,ty,tz : where the controller wants the ball (world, cm)
--  fast     : true while it moves too fast to be blocked
--  sweep(ax,ay,az,bx,by,bz,radius) -> nil, or a hit table:
--     {x,y,z = ball centre at the touch, nx,ny,nz = surface normal, start = true when the
--      sweep began inside something, depth = how deep (may be nil)}
-- returns px,py,pz (where the ball is allowed to be) and whether that differs from wanted
function M.step(pt,tx,ty,tz,fast,sweep)
 local lx,ly,lz=pt.lx,pt.ly,pt.lz
 local moved=lx and len(tx-lx,ty-ly,tz-lz) or nil
 if not moved or moved>M.JUMP then
  pt.lx,pt.ly,pt.lz=tx,ty,tz
  pt.mode='free';pt.quiet=0;pt.pen=0;pt.px=nil;pt.held=false
  return tx,ty,tz,false
 end
 -- a hand at rest in open air costs nothing (the last checked place is kept)
 if pt.mode=='free' and not fast and moved<0.2 then return tx,ty,tz,false end
 pt.lx,pt.ly,pt.lz=tx,ty,tz
 if fast then pt.mode='ghost';pt.px=nil;pt.held=false;return tx,ty,tz,false end
 if pt.mode=='ghost' then
  -- unblocked until the wanted place is clear again
  if sweep(tx,ty,tz,tx,ty,tz+0.1,pt.r) then return tx,ty,tz,false end
  pt.mode='near';pt.quiet=0;pt.pen=0;pt.held=false;pt.px,pt.py,pt.pz=tx,ty,tz
  return tx,ty,tz,false
 end
 if pt.mode=='free' then
  if not pt.gate or not sweep(lx,ly,lz,tx,ty,tz,pt.gate) then return tx,ty,tz,false end
  pt.mode='near';pt.quiet=0;pt.pen=0;pt.held=false;pt.px,pt.py,pt.pz=lx,ly,lz
 end
 -- near: the exact sweep from the allowed place to the wanted place
 local px,py,pz=pt.px or lx,pt.py or ly,pt.pz or lz
 local h=sweep(px,py,pz,tx,ty,tz,pt.r)
 if h and pt.held and h.start and (tonumber(h.depth) or 0)<=M.TOUCHING and h.nx
  and (tx-px)*h.nx+(ty-py)*h.ny+(tz-pz)*h.nz>0.5 then
  -- resting on the surface and the real hand is on the open side again: the way is clear
  h=nil
 end
 if not h then
  pt.pen=0;pt.held=false
  pt.quiet=pt.quiet+1
  if pt.quiet>=M.FREE_AFTER then pt.mode='free';pt.px=nil else pt.px,pt.py,pt.pz=tx,ty,tz end
  return tx,ty,tz,false
 end
 pt.quiet=0
 if h.start then
  local depth=tonumber(h.depth) or 0
  if depth<=M.TOUCHING then
   -- resting on the surface (the engine calls a ball this close "inside"): it stays put
   pt.pen=0
  else
   -- V327: found inside something. It is never moved out of it (until V326 it was walked out
   -- a centimetre a frame for up to 12 cm - the hand was pushed back from the wall): it
   -- passes through until it is clear.
   pt.mode='ghost';pt.px=nil;pt.held=false;pt.pen=0
   return tx,ty,tz,false
  end
 elseif not pt.held then
  -- the touch: it stays here (V302: it no longer follows along the surface)
  pt.pen=0
  px,py,pz=h.x+(h.nx or 0)*M.SKIN,h.y+(h.ny or 0)*M.SKIN,h.z+(h.nz or 0)*M.SKIN
 end
 pt.held=true
 pt.px,pt.py,pt.pz=px,py,pz
 return px,py,pz,true
end

-- A released offset goes back to nothing quickly, but not in one frame. returns the new offset.
function M.ease(dx,dy,dz,dt)
 local l=len(dx,dy,dz)
 if l<=0.01 then return 0,0,0 end
 local k=math.max(0,l-M.EASE*math.max(0,dt or 0))/l
 return dx*k,dy*k,dz*k
end

-- A weapon ball, one frame: held on the surface it touched (V305), not at the point.
-- Same arguments and answers as M.step. While held, pt.ox.. / pt.nx.. are a point on the
-- surface (ball centre) and the surface's direction, and pt.fresh is true on the frame
-- the touch began.
function M.slide(pt,tx,ty,tz,fast,sweep)
 local lx,ly,lz=pt.lx,pt.ly,pt.lz
 local moved=lx and len(tx-lx,ty-ly,tz-lz) or nil
 pt.fresh=false
 pt.lx,pt.ly,pt.lz=tx,ty,tz
 if not moved or moved>M.JUMP then
  pt.mode='free';pt.quiet=0;pt.pen=0;pt.px=nil;pt.held=false;pt.rnx=nil;pt.ev='jump'
  return tx,ty,tz,false
 end
 if fast then pt.mode='ghost';pt.px=nil;pt.held=false;pt.rnx=nil;pt.ev='fast';return tx,ty,tz,false end
 if pt.mode=='ghost' then
  if sweep(tx,ty,tz,tx,ty,tz+0.1,pt.r) then return tx,ty,tz,false end
  pt.mode='near';pt.quiet=0;pt.pen=0;pt.held=false;pt.px,pt.py,pt.pz=tx,ty,tz;pt.ev='clear again'
  return tx,ty,tz,false
 end
 if pt.mode=='free' then pt.ev='free';return tx,ty,tz,false end -- woken from outside (wake)
 local px,py,pz=pt.px or lx,pt.py or ly,pt.pz or lz
 if pt.held then
  local nx,ny,nz=pt.nx,pt.ny,pt.nz
  local depth=(pt.ox-tx)*nx+(pt.oy-ty)*ny+(pt.oz-tz)*nz -- how far behind the surface the controller wants it
  if depth>0 then
   -- the place on the surface nearest to where the controller wants it
   local qx,qy,qz=tx+nx*depth,ty+ny*depth,tz+nz*depth
   -- there, along the surface, from where it is now (a second wall stops it)
   local h=sweep(px,py,pz,qx,qy,qz,pt.r)
   local ev='on the surface'
   if h and not h.start then qx,qy,qz=h.x+(h.nx or 0)*M.SKIN,h.y+(h.ny or 0)*M.SKIN,h.z+(h.nz or 0)*M.SKIN;ev='second surface' end
   -- is the surface still under it (it may have run off an edge)?
   local g=sweep(qx,qy,qz,tx,ty,tz,pt.r)
   if g then
    if not g.start and g.nx then
     local ex,ey,ez=g.x+g.nx*M.SKIN,g.y+g.ny*M.SKIN,g.z+g.nz*M.SKIN
     if len(ex-qx,ey-qy,ez-qz)>1.0 then
      -- the surface is not where it was remembered (curved, stepped): take it as it is
      pt.ox,pt.oy,pt.oz=ex,ey,ez;pt.nx,pt.ny,pt.nz=g.nx,g.ny,g.nz
      qx,qy,qz=ex,ey,ez
      ev='surface moved'
     end
    end
    pt.quiet=0;pt.pen=0
    pt.px,pt.py,pt.pz=qx,qy,qz
    pt.rx,pt.ry,pt.rz=qx,qy,qz;pt.rnx,pt.rny,pt.rnz=pt.nx,pt.ny,pt.nz
    pt.ev=ev;pt.depth=depth
    return qx,qy,qz,true
   end
   -- nothing under it any more
  end
  pt.held=false
 end
 local h=sweep(px,py,pz,tx,ty,tz,pt.r)
 if h and h.start and (tonumber(h.depth) or 0)<=M.TOUCHING then
  -- V340 ("hands are sticking again to walls"): this sweep BEGAN touching something. The
  -- engine says that of any ball that rests on a surface (the place it is held at is close
  -- enough to count), gives no depth, and gives "straight back along the sweep" as the
  -- surface's direction - which is not the surface's direction at all. Until V339 a hold was
  -- made from it: pulling the hand off the wall swept outward, the made-up direction pointed
  -- INTO the wall, the real hand counted as "behind the surface" by exactly how far it had
  -- been pulled away, and the ball was kept on the wall - further away, held harder, until
  -- 40 cm let it go. A magnet. Now such a sweep never makes a hold. The only thing it can
  -- do is put the ball back on the REAL surface it last touched (pt.rx.. / pt.rnx.., kept
  -- from the last true touch), and only if the controller wants it behind that surface,
  -- close to where it last was on it, and there is still something under it.
  pt.quiet=0;pt.pen=0;pt.sd=tonumber(h.depth) or 0
  local rnx=pt.rnx
  if rnx then
   local rny,rnz=pt.rny,pt.rnz
   local depth=(pt.rx-tx)*rnx+(pt.ry-ty)*rny+(pt.rz-tz)*rnz
   if depth>0 and depth<=M.REHOLD_DEEP then
    local qx,qy,qz=tx+rnx*depth,ty+rny*depth,tz+rnz*depth
    if len(qx-pt.rx,qy-pt.ry,qz-pt.rz)<=M.REHOLD_NEAR and sweep(qx,qy,qz,tx,ty,tz,pt.r) then
     pt.held=true;pt.depth=depth
     pt.ox,pt.oy,pt.oz=qx,qy,qz;pt.nx,pt.ny,pt.nz=rnx,rny,rnz
     pt.px,pt.py,pt.pz=qx,qy,qz
     pt.ev='back on the surface'
     return qx,qy,qz,true
    end
   end
  end
  -- Is it being moved INTO something from here? The same way again, begun 3 cm further
  -- back: from clear air that sweep runs into the surface and gives its true direction
  -- (a true touch, dealt with below). Pulled off a wall, "3 cm further back" is inside the
  -- wall, the sweep begins touching again (or meets nothing), and the ball is let go.
  local mx,my,mz=tx-px,ty-py,tz-pz
  local ml=len(mx,my,mz)
  local again=nil
  if ml>0.05 then
   local k=M.BACK/ml
   again=sweep(px-mx*k,py-my*k,pz-mz*k,tx,ty,tz,pt.r)
   if again and (again.start or ((again.nx or 0)*mx+(again.ny or 0)*my+(again.nz or 0)*mz)>=0) then again=nil end
  end
  if not again then
   pt.held=false;pt.ev='let go'
   pt.px,pt.py,pt.pz=tx,ty,tz
   return tx,ty,tz,false
  end
  h=again
 end
 if not h then
  pt.pen=0;pt.ev='clear'
  pt.quiet=pt.quiet+1
  if pt.quiet>=M.FREE_AFTER then pt.mode='free';pt.px=nil;pt.rnx=nil else pt.px,pt.py,pt.pz=tx,ty,tz end
  return tx,ty,tz,false
 end
 pt.quiet=0
 local nx,ny,nz=h.nx or 0,h.ny or 0,h.nz or 0
 if h.start then
  local depth=tonumber(h.depth) or 0
  pt.sd=depth
  -- V309: found inside something. It is never moved out of it (that pushed a weapon away
  -- from a wall it was being pushed into): it passes through until it is clear.
  -- (a sweep that began only touching is dealt with above, V340)
  pt.mode='ghost';pt.px=nil;pt.held=false;pt.pen=0;pt.ev='inside'
  return tx,ty,tz,false
 else
  pt.pen=0;pt.ev='touch';pt.sd=nil
  px,py,pz=h.x+nx*M.SKIN,h.y+ny*M.SKIN,h.z+nz*M.SKIN
 end
 if nx==0 and ny==0 and nz==0 then pt.px,pt.py,pt.pz=px,py,pz;return px,py,pz,true end
 pt.held=true;pt.fresh=true;pt.depth=0
 pt.ox,pt.oy,pt.oz=px,py,pz;pt.nx,pt.ny,pt.nz=nx,ny,nz
 pt.px,pt.py,pt.pz=px,py,pz
 -- V340: a true touch (the sweep ran INTO it): this surface is remembered as the real one
 pt.rx,pt.ry,pt.rz=px,py,pz;pt.rnx,pt.rny,pt.rnz=nx,ny,nz
 return px,py,pz,true
end

-- V337: a hand ball, one frame. Woken by its own "anything near" sweep (as in M.step), then
-- held on the surface it touched (M.slide). Same arguments and answers as M.step.
M.STICK=false
function M.touch(pt,tx,ty,tz,fast,sweep)
 if M.STICK then return M.step(pt,tx,ty,tz,fast,sweep) end
 if pt.mode=='free' then
  local lx,ly,lz=pt.lx,pt.ly,pt.lz
  local moved=lx and len(tx-lx,ty-ly,tz-lz) or nil
  if moved and moved<=M.JUMP and not fast then
   -- a hand at rest in open air costs nothing (the last checked place is kept)
   if moved<0.2 then return tx,ty,tz,false end
   if not pt.gate or not sweep(lx,ly,lz,tx,ty,tz,pt.gate) then pt.lx,pt.ly,pt.lz=tx,ty,tz;return tx,ty,tz,false end
   pt.mode='near';pt.quiet=0;pt.pen=0;pt.held=false;pt.px,pt.py,pt.pz=lx,ly,lz
  end
 end
 return M.slide(pt,tx,ty,tz,fast,sweep)
end

-- Wake a weapon ball (it has no "anything near" sweep of its own).
local function wake(pt)
 if pt.mode=='free' and pt.lx then pt.mode='near';pt.quiet=0;pt.pen=0;pt.held=false;pt.px,pt.py,pt.pz=pt.lx,pt.ly,pt.lz end
end

-- One hand, one frame.
--  st   : the hand's own table (M.hand())
--  wx.. : where the wrist would be with no blocking (world)
--  cx.. : wrist -> middle of the hand (world vector; 0,0,0 when unknown)
--  tip  : nil, or {x,y,z} wrist -> end of the held weapon (world vector); V328: it may carry
--         head = {{x,y,z = wrist -> a ball of the weapon's head, r = its radius}, ...} and
--         near = the radius of the "anything near the weapon?" sweep for such a weapon
--  rx.. : the player's own place (speeds are measured relative to it)
--  dt   : seconds since this hand's last frame
-- returns dx,dy,dz: the offset to show the hand (and its weapon) at.
-- Also left in st: tap = how hard a new touch was (0..1, one frame); wtouch = nil, or on the
-- frame a weapon ball first touches: {x,y,z = the point on the surface, speed = how fast the
-- weapon's end was moving, cm/s relative to the player}.
function M.hand()
 return {palm=M.point(M.HAND_R,M.GATE_HAND),tip=M.point(M.WEAPON_R,nil),mid=M.point(M.WEAPON_R,nil),dx=0,dy=0,dz=0,wnear=0}
end
-- V327: pts = nil, or the hand's other places as {{x,y,z = wrist -> place (world vector), r = radius}, ...}
-- (fingertips, a knuckle). Given only while something is near the hand.
function M.reset_hand(st)
 M.reset(st.palm);M.reset(st.tip);M.reset(st.mid)
 if st.head then for i=1,#st.head do M.reset(st.head[i]) end end
 if st.extra then for i=1,#st.extra do M.reset(st.extra[i]);st.extra[i].lx=nil end end
 st.wnear=0;st.dx,st.dy,st.dz=0,0,0
end
function M.frame(st,wx,wy,wz,cx,cy,cz,tip,rx,ry,rz,dt,sweep,pts)
 dt=math.max(1/200,tonumber(dt) or 0.011)
 -- speed of the wrist relative to the player
 local ux,uy,uz=wx-rx,wy-ry,wz-rz
 local speed=0
 if st.ux then speed=len(ux-st.ux,uy-st.uy,uz-st.uz)/dt end
 st.ux,st.uy,st.uz=ux,uy,uz
 st.speed=speed
 local fast=speed>M.FAST
 st.wtouch=nil
 -- the hand's own ball
 local hx,hy,hz=wx+cx,wy+cy,wz+cz
 local px,py,pz,blocked=M.touch(st.palm,hx,hy,hz,fast,sweep)
 local dx,dy,dz=px-hx,py-hy,pz-hz
 -- V327: the hand's other places, each from where everything before it was allowed
 if pts then
  local extra=st.extra
  if not extra then extra={};st.extra=extra end
  for i=1,#pts do
   local p=pts[i]
   local pt=extra[i]
   if not pt then pt=M.point(p.r,nil);extra[i]=pt end
   pt.r=p.r
   if st.palm.mode~='free' then wake(pt) end
   local ax,ay,az=wx+dx+p.x,wy+dy+p.y,wz+dz+p.z
   local qx,qy,qz,b=(M.STICK and M.step or M.slide)(pt,ax,ay,az,fast,sweep)
   if b then
    dx,dy,dz=dx+qx-ax,dy+qy-ay,dz+qz-az;blocked=true;st.by=i
    -- a finger is holding the hand: the palm's own ball must not go back to sleep (the
    -- fingers are only asked for while the palm says something is near)
    if st.palm.mode=='free' then st.palm.mode='near';st.palm.px,st.palm.py,st.palm.pz=hx,hy,hz end
    st.palm.quiet=0
   end
  end
 elseif st.extra then
  for i=1,#st.extra do local pt=st.extra[i];if pt.lx then M.reset(pt);pt.lx=nil end end
 end
 -- the weapon: its end, then its middle, each from where everything before it was allowed
 local L=tip and len(tip.x,tip.y,tip.z) or 0
 if L>=M.TIP_MIN then
  -- one sweep along the weapon says whether anything is near it at all
  local hb,hs=tip.head,st.head
  if hb and not hs then hs={};st.head=hs end
  if hs and not hb then for i=1,#hs do M.reset(hs[i]) end;st.head=nil;hs=nil end
  if hs then
   for i=#hs,#hb+1,-1 do hs[i]=nil end
   for i=1,#hb do
    local pt=hs[i]
    if not pt then pt=M.point(hb[i].r,nil);hs[i]=pt end
    pt.r=hb[i].r
    if pt.mode~='free' then st.wnear=math.max(st.wnear,2) end
   end
  end
  if st.tip.mode~='free' or st.mid.mode~='free' then st.wnear=math.max(st.wnear,2) end
  if sweep(wx+dx,wy+dy,wz+dz,wx+dx+tip.x,wy+dy+tip.y,wz+dz+tip.z,tip.near or M.WEAPON_NEAR) then st.wnear=M.FREE_AFTER
  elseif st.wnear>0 then st.wnear=st.wnear-1 end
  if st.wnear>0 then
   wake(st.tip);wake(st.mid)
   if hs then for i=1,#hs do wake(hs[i]) end end
  end
  -- how fast the weapon's end is moving (relative to the player)
  local ex,ey,ez=ux+tip.x,uy+tip.y,uz+tip.z
  local tip_speed=st.tex and len(ex-st.tex,ey-st.tey,ez-st.tez)/dt or 0
  st.tex,st.tey,st.tez=ex,ey,ez
  st.tip_speed=tip_speed
  local ax,ay,az=wx+dx+tip.x,wy+dy+tip.y,wz+dz+tip.z
  local qx,qy,qz,b=M.slide(st.tip,ax,ay,az,fast,sweep)
  if b then dx,dy,dz=dx+qx-ax,dy+qy-ay,dz+qz-az;blocked=true end
  local first=st.tip.fresh and st.tip or nil
  ax,ay,az=wx+dx+tip.x*0.5,wy+dy+tip.y*0.5,wz+dz+tip.z*0.5
  qx,qy,qz,b=M.slide(st.mid,ax,ay,az,fast,sweep)
  if b then dx,dy,dz=dx+qx-ax,dy+qy-ay,dz+qz-az;blocked=true end
  first=first or (st.mid.fresh and st.mid) or nil
  -- V328: the weapon's head, ball by ball, each from where everything before it was allowed
  if hs then
   for i=1,#hs do
    local p,pt=hb[i],hs[i]
    ax,ay,az=wx+dx+p.x,wy+dy+p.y,wz+dz+p.z
    qx,qy,qz,b=M.slide(pt,ax,ay,az,fast,sweep)
    if b then dx,dy,dz=dx+qx-ax,dy+qy-ay,dz+qz-az;blocked=true end
    first=first or (pt.fresh and pt) or nil
   end
  end
  if first then
   local k=first.r+M.SKIN
   st.wtouch={x=first.ox-first.nx*k,y=first.oy-first.ny*k,z=first.oz-first.nz*k,speed=math.max(tip_speed,speed)}
  end
 else
  if st.tip.lx then M.reset(st.tip) end
  if st.mid.lx then M.reset(st.mid) end
  if st.head then for i=1,#st.head do M.reset(st.head[i]) end;st.head=nil end
  st.wnear=0;st.tex=nil;st.tip_speed=0
 end
 if len(dx,dy,dz)>M.MAX then
  -- pushed too far: let go (everything passes through until it is clear again)
  st.palm.mode='ghost';st.palm.px=nil;st.palm.held=false
  if st.extra then for i=1,#st.extra do local pt=st.extra[i];if pt.lx then pt.mode='ghost';pt.px=nil;pt.held=false end end end
  if st.tip.lx then st.tip.mode='ghost';st.tip.px=nil;st.tip.held=false end
  if st.mid.lx then st.mid.mode='ghost';st.mid.px=nil;st.mid.held=false end
  if st.head then for i=1,#st.head do local pt=st.head[i];if pt.lx then pt.mode='ghost';pt.px=nil;pt.held=false end end end
  blocked=false
 end
 if blocked then st.dx,st.dy,st.dz=dx,dy,dz
 else st.dx,st.dy,st.dz=M.ease(st.dx,st.dy,st.dz,dt) end
 -- what the controller should feel
 st.tap=nil
 if (blocked and not st.contact) or st.wtouch then st.tap=math.max(0.2,math.min(1,0.2+math.max(speed,st.wtouch and st.wtouch.speed or 0)/350)) end
 st.contact=blocked
 st.scrape=false
 st.blocked=blocked
 return st.dx,st.dy,st.dz
end
-- true while this hand needs every frame (not only its alternate ones)
function M.busy(st)
 if st.extra then for i=1,#st.extra do if st.extra[i].lx and st.extra[i].mode~='free' then return true end end end
 return st.palm.mode~='free' or st.tip.mode~='free' or st.mid.mode~='free' or st.wnear>0 or st.dx~=0 or st.dy~=0 or st.dz~=0
end
return M
