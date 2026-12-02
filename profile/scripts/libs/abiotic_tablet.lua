-- V228: every in-game menu on a tablet at the LEFT hand.
--
-- V227 moved the game's inventory screen itself onto a panel in the world.
-- In the headset that showed a small, dead picture: the screen, once taken
-- off the game's flat display, no longer received button presses (the game
-- closes its inventory from the screen's own key handling), so it could not
-- be used or closed.
--
-- V228 leaves the game's menus exactly where the game draws them and moves
-- the PICTURE instead. UEVR shows the whole flat display (inventory, chests,
-- crafting, journal, pause menu, tooltips, right-click menus, the item on the
-- cursor) as one panel; the mod already places that panel in the room for
-- menus and at the hand for the hotbar wheel. Here it is placed at the LEFT
-- hand, tablet sized, and follows the hand while the menu is open. Buttons,
-- the cursor, clicks and drags are the normal ones, so everything works as
-- on the big panel.
--
-- What UEVR's panel cannot do: tilt. It stays upright and keeps facing the
-- way you faced when the menu opened; it follows the hand's position only.
--
-- A dark slab with a rim is drawn behind the picture so it reads as a device.
--
-- Numbers and decisions only (no engine calls). Room space is UEVR's:
-- x right, y up, -z forward, metres.
local M={VERSION='V278'}

M.DEFAULTS={
 on=true,        -- V243: on from the start (the owner's settings are the defaults)
 width_cm=90,    -- picture width (V233: the owner's own settings are the defaults)
 lift_cm=26,     -- gap between the hand and the bottom edge of the picture
 forward_cm=25,  -- beyond the hand, away from you
 side_cm=10,     -- + = to the right of the hand
 frame=true,     -- the dark slab behind the picture
 -- V230
 arrive=true,    -- rises out of the hand with a buzz; drops back on closing
 tilt=true,      -- the inventory screens on a tablet that turns with the wrist (V243: on from the start)
 tilt_width_cm=54, -- its screen width (V243: the owner's)
 tilt_lean_deg=33, -- how far the screen leans up toward your face (0 = flat along the controller)
 tilt_lift_cm=10,  -- gap between the hand and the bottom edge
 tilt_side_cm=23,  -- + = to the right of the hand
 bright=1.0,       -- screen brightness (V232: back to 1; what was wrong in V230 is the gamma, not the brightness)
 flip_x=false,flip_y=false, -- if the picture is mirrored / upside down
 -- V242: the picture is copied with its colours converted (runtime: v103.lin). The looks, glow and
 -- "colour handling" choices of V233-V240 are gone (none of them fixed the colours).
 see_through=true, -- the tilting screen is see-through like the floating menus; false = a solid dark screen
 -- V265: the see-through screen is drawn with the engine's MASKED widget material instead of the
 -- translucent one. A translucent panel near your face gets no depth and no motion of its own, so
 -- the game's temporal anti-aliasing (TAA) smears it every time the head or the hand moves - "very
 -- blurry" in the 2026-11-23 test. Masked is drawn like a solid object (sharp under TAA); fully
 -- clear parts of the menu stay see-through. false = the soft translucent screen of V242-V264.
 sharp=true, -- V273: on by default again (asked: "never want it fuzzy"); V267 had it off for the colours
 -- V266: while the LEFT trigger carries the tablet, squeeze the RIGHT trigger too and pull
 -- the hands apart / push them together: the tablet grows and shrinks with the distance
 -- between the hands (as if held by two corners). The new size is kept.
 stretch=true,
 contrast=2.2,     -- the conversion's curve (2.2 = exactly as on the flat screen; higher = darker and deeper)
 grab=true,        -- V252: hold the LEFT trigger to carry the tilting tablet and leave it in the room
 stay=false,       -- V277: removed - it always opens at your LEFT hand (V260 reopened it where it was left)
 others=false,     -- V262: menus other than the inventory on the upright tablet (off: they are the big floating menu)
 glass_dark=0.55,  -- V253: how dark the see-through glass is behind the menu (0 = clear, 1 = black)
 -- V278: the TRUE-PICTURE tablet. The inventory is shown as UEVR's own flat picture - the very
 -- picture the flat game draws: its exact colours, and as sharp as the headset can show it (it is
 -- handed straight to the headset, it never goes through the game's lighting, bloom, tone curve or
 -- anti-aliasing) - put at the LEFT hand and LEANED like a tablet. It comes along with the LEFT
 -- hand but holds still while the hand is still (see sticky below); the LEFT trigger carries it and
 -- leaves it in the room. What it cannot do: turn left / right or roll with the wrist (it keeps
 -- facing the way you faced when it opened). Off = the tilting tablet drawn in the world (V230-V277).
 true_picture=true,
 lean_flip=false,  -- if it leans the wrong way (tips up over your head)
 ride=true,        -- it comes along with the LEFT hand; false = it stays in the room where it opened
}
M.LIMITS={width_cm={30,140},lift_cm={-30,40},forward_cm={-20,40},side_cm={-40,40},
 contrast={1.4,3.2},tilt_width_cm={20,120},tilt_lean_deg={-30,90},tilt_lift_cm={-20,30},tilt_side_cm={-40,40},bright={0.2,4},glass_dark={0,1}}
M.ARRIVE_S=0.30  -- V230: seconds the tablet takes to rise out of the hand
M.LEAVE_S=0.18   -- and to drop back
M.ARRIVE_FROM=0.25 -- size it starts at
M.TILT_FOLLOW=22 -- per second: how fast the tilting tablet catches up with the wrist
M.NEAR=0.40      -- m: the picture never comes nearer to your eyes than this
M.REACH=1.10     -- m: a LEFT controller further than this from the head is not being held up (put down, or not tracked)
M.FOLLOW=14      -- per second: how fast the tablet catches up with the hand (takes hand shake out)
M.JUMP=0.45      -- m: further behind than this it jumps instead of gliding
M.RIM_CM=1.6     -- slab rim around the picture
M.CHIN_CM=3.2    -- taller rim under the picture
M.THICK_CM=1.4   -- slab thickness
M.BEHIND_CM=1.2  -- slab centre this far behind the picture

local function num(v,d) v=tonumber(v);if v==nil or v~=v then return d end;return v end
local function clamp(v,lo,hi) if v<lo then return lo elseif v>hi then return hi end;return v end

-- a clean copy of the settings (missing or bad values get the defaults; values kept from V227 are dropped)
function M.settings(raw)
 raw=type(raw)=='table' and raw or {}
 -- V243: both tablets on from the start; once for an install made before V243 too
 local old=raw.v243~=true and raw.v228==true
 local out={on=(raw.on==true) or (raw.on==nil) or old,frame=raw.frame~=false,v228=true,
  arrive=raw.arrive~=false,tilt=(raw.tilt==true) or (raw.tilt==nil) or old,flip_x=raw.flip_x==true,flip_y=raw.flip_y==true,v231=true,v232=true,v242=true,v243=true,
  see_through=raw.see_through~=false,grab=raw.grab~=false,stay=false,others=raw.others==true,
  -- V273: on once for everyone (V267 switched it off at EVERY start: its 'once' marker was not
  -- kept here); after that the box is the player's
  sharp=(raw.v273~=true) or raw.sharp~=false,v267=true,v273=true,
  -- V276: native colours = exactly the flat game's picture (brightness 1, curve 2.2); the two
  -- sliders do nothing while it is on. On by default and once for everyone (the test PC had the
  -- brightness at 2.5: "washed out, bright, not native").
  native=(raw.v276~=true) or raw.native~=false,v276=true,
  -- V278: the true-picture tablet, on once for everyone ("I want native colors, native pictures")
  true_picture=(raw.v278~=true) or raw.true_picture~=false,v278=true,
  lean_flip=raw.lean_flip==true,ride=raw.ride~=false,
  stretch=raw.stretch~=false} -- V266
 local fresh=raw.v228~=true -- V227 stored other meanings under the same names
 for key,range in pairs(M.LIMITS) do out[key]=clamp(num((not fresh) and raw[key] or nil,M.DEFAULTS[key]),range[1],range[2]) end
 -- V231: V230's brightness of 1 was far too bright in the headset; an untouched 1 becomes the new default
 -- V232: V231 turned the brightness down to 0.45 by itself; that was the wrong fix. An untouched 0.45 goes back to 1.
 if raw.v232~=true and math.abs(out.bright-0.45)<1e-6 then out.bright=1.0 end
 -- V242: the colours are converted now; a brightness chosen against the washed-out picture starts again at 1
 if raw.v242~=true then out.bright=1.0 end
 -- V243: the conversion did not run in V242 (a read-back fault), so brightness and contrast were set against
 -- the unconverted picture; both start again once
 if raw.v243~=true then out.bright=1.0;out.contrast=M.DEFAULTS.contrast end
 return out
end
M.ESCAPE_DROP=0.85 -- V231 m: LEFT hand this far below the eyes ...
M.ESCAPE_S=1.2     -- ... for this long = "give me the normal menu"
function M.hand_dropped(hand,head) return type(hand)=='table' and type(head)=='table' and num(hand.y,0)<num(head.y,0)-M.ESCAPE_DROP end

-- picture height in metres (UEVR's "UI size") for the chosen width
function M.height_m(s,aspect)
 aspect=num(aspect,16/9);if aspect<0.5 or aspect>4 then aspect=16/9 end
 return s.width_cm/100/aspect
end

-- Is the LEFT controller being held where a tablet makes sense?
function M.hand_ok(hand,head)
 if type(hand)~='table' or type(head)~='table' then return false end
 local x,y,z=num(hand.x),num(hand.y),num(hand.z)
 if not x or not y or not z then return false end
 if x==0 and y==0 and z==0 then return false end -- UEVR gives zeros for a controller it does not track
 local dx,dy,dz=x-head.x,y-head.y,z-head.z
 return dx*dx+dy*dy+dz*dz<=M.REACH*M.REACH
end

-- Centre of the picture in room space. away / right: the panel's own
-- directions (away from you, to your right), unit length.
function M.centre(s,hand,head,away,right,aspect)
 local h=M.height_m(s,aspect)
 local up=s.lift_cm/100+h/2
 local f,side=s.forward_cm/100,s.side_cm/100
 local c={x=hand.x+away.x*f+right.x*side,y=hand.y+up+away.y*f+right.y*side,z=hand.z+away.z*f+right.z*side}
 -- never nearer than NEAR to the eyes (measured along the way the panel faces)
 local d=(c.x-head.x)*away.x+(c.y-head.y)*away.y+(c.z-head.z)*away.z
 if d<M.NEAR then local k=M.NEAR-d;c.x=c.x+away.x*k;c.y=c.y+away.y*k;c.z=c.z+away.z*k end
 return c
end

-- Glide toward the hand (takes shake out); jump when far behind or at the start.
function M.follow(prev,target,dt)
 if type(prev)~='table' then return {x=target.x,y=target.y,z=target.z} end
 local dx,dy,dz=target.x-prev.x,target.y-prev.y,target.z-prev.z
 if dx*dx+dy*dy+dz*dz>M.JUMP*M.JUMP then return {x=target.x,y=target.y,z=target.z} end
 dt=clamp(num(dt,1/72),0.001,0.1)
 local k=1-math.exp(-M.FOLLOW*dt)
 return {x=prev.x+dx*k,y=prev.y+dy*k,z=prev.z+dz*k}
end

-- The slab behind the picture. panel: what abiotic_ui_place.panel gives
-- (centre, right, up, away seen from the head; half sizes in metres).
-- Returns its centre (same frame, metres) and its size in cm (thick, wide, tall).
function M.slab(panel)
 local wide=panel.half_width*200+2*M.RIM_CM
 local tall=panel.half_height*200+M.RIM_CM+M.CHIN_CM
 local down=(M.CHIN_CM-M.RIM_CM)/200 -- the chin makes the slab's middle sit lower than the picture's
 local back=M.BEHIND_CM/100
 local c,u,a=panel.center,panel.up,panel.away
 return {x=c.x-u.x*down+a.x*back,y=c.y-u.y*down+a.y*back,z=c.z-u.z*down+a.z*back},{thick=M.THICK_CM,wide=wide,tall=tall}
end
-- the small light on the chin: centre (same frame, metres)
function M.light(panel)
 local down=panel.half_height+(M.CHIN_CM/2)/100
 local front=0.2/100 -- just in front of the slab face
 local c,u,a=panel.center,panel.up,panel.away
 local back=(M.BEHIND_CM-M.THICK_CM/2)/100-front
 return {x=c.x-u.x*down+a.x*back,y=c.y-u.y*down+a.y*back,z=c.z-u.z*down+a.z*back}
end

-- Unreal rotation (degrees) for a box whose X axis is `forward` and whose Y
-- axis is `right` (world vectors, Unreal axes). Used to turn the slab.
function M.rotator(forward,right)
 local fx,fy,fz=forward.X,forward.Y,forward.Z
 local n=math.sqrt(fx*fx+fy*fy+fz*fz);if n<1e-6 then return {Pitch=0,Yaw=0,Roll=0} end
 fx,fy,fz=fx/n,fy/n,fz/n
 local yaw=math.atan(fy,fx)
 local pitch=math.atan(fz,math.sqrt(fx*fx+fy*fy))
 -- the right and up directions the box would have with no roll
 local r0x,r0y=-math.sin(yaw),math.cos(yaw)
 local u0x,u0y,u0z=-math.sin(pitch)*math.cos(yaw),-math.sin(pitch)*math.sin(yaw),math.cos(pitch)
 local roll=math.atan(-(right.X*u0x+right.Y*u0y+right.Z*u0z),right.X*r0x+right.Y*r0y)
 return {Pitch=math.deg(pitch),Yaw=math.deg(yaw),Roll=math.deg(roll)}
end

-- ---- V230: arrival, and the tablet that turns with the wrist -------------------
-- How far "up" the tablet is, t seconds after the menu opened: 0 = in the
-- hand, 1 = in place; it goes a little past 1 and settles.
function M.arrive(t)
 t=num(t,0)
 if t<=0 then return 0 end
 local k=t/M.ARRIVE_S
 if k>=1 then return 1 end
 local c=1.2;local q=k-1
 return 1+(c+1)*q*q*q+c*q*q
end
-- and t seconds after it closed: 1 -> 0; nil when it is gone
function M.leave(t)
 t=num(t,0)
 local k=t/M.LEAVE_S
 if k>=1 then return nil end
 if k<0 then k=0 end
 return (1-k)*(1-k)
end
-- A frame is the screen in space: c (centre), right, up, away (unit, away =
-- from you into the screen), half_w, half_h. Any one length unit throughout.
-- settle: the same frame part-way out of the hand (e from arrive / leave).
-- drop: how far below the centre the hand is (lift + half height).
function M.settle(f,e,drop)
 local size=M.ARRIVE_FROM+(1-M.ARRIVE_FROM)*e
 if size<0.05 then size=0.05 end
 local d=num(drop,f.half_h)*(1-e)
 return {c={x=f.c.x-f.up.x*d,y=f.c.y-f.up.y*d,z=f.c.z-f.up.z*d},right=f.right,up=f.up,away=f.away,half_w=f.half_w*size,half_h=f.half_h*size}
end
local function unit(v) local n=math.sqrt(v.x*v.x+v.y*v.y+v.z*v.z);if n<1e-9 then return nil end;return {x=v.x/n,y=v.y/n,z=v.z/n} end
local function cross(a,b) return {x=a.y*b.z-a.z*b.y,y=a.z*b.x-a.x*b.z,z=a.x*b.y-a.y*b.x} end
-- The tilting tablet's frame from the LEFT controller. hand: pos, forward,
-- right, up (Unreal world axes as x,y,z; pos in metres of the same space).
-- The screen's "up" is the controller's forward leaned up by tilt_lean_deg;
-- its face looks back along the controller's up / toward you.
function M.tilt_frame(s,hand,aspect)
 aspect=num(aspect,16/9);if aspect<0.5 or aspect>4 then aspect=16/9 end
 local a=math.rad(s.tilt_lean_deg)
 local ca,sa=math.cos(a),math.sin(a)
 local f,u,r=hand.forward,hand.up,hand.right
 local up={x=f.x*ca+u.x*sa,y=f.y*ca+u.y*sa,z=f.z*ca+u.z*sa}
 local away={x=-(u.x*ca-f.x*sa),y=-(u.y*ca-f.y*sa),z=-(u.z*ca-f.z*sa)}
 local half_w=s.tilt_width_cm/200
 local half_h=half_w/aspect
 local rise,side=s.tilt_lift_cm/100+half_h,s.tilt_side_cm/100
 return {c={x=hand.pos.x+up.x*rise+r.x*side,y=hand.pos.y+up.y*rise+r.y*side,z=hand.pos.z+up.z*rise+r.z*side},
  right={x=r.x,y=r.y,z=r.z},up=up,away=away,half_w=half_w,half_h=half_h}
end
-- Glide toward the wrist (takes shake out of place and tilt); jump at the start or when far behind.
M.HOLD_FOLLOW=32 -- V288 per second: the true-picture tablet held in the hand (tighter than the glide)
function M.follow_frame(prev,target,dt,rate)
 if type(prev)~='table' then return target end
 local dx,dy,dz=target.c.x-prev.c.x,target.c.y-prev.c.y,target.c.z-prev.c.z
 if dx*dx+dy*dy+dz*dz>M.JUMP*M.JUMP then return target end
 dt=clamp(num(dt,1/72),0.001,0.1)
 local k=1-math.exp(-(tonumber(rate) or M.TILT_FOLLOW)*dt)
 local function mix(a,b) return {x=a.x+(b.x-a.x)*k,y=a.y+(b.y-a.y)*k,z=a.z+(b.z-a.z)*k} end
 local right=unit(mix(prev.right,target.right))
 local up=mix(prev.up,target.up)
 if not right then return target end
 local along=up.x*right.x+up.y*right.y+up.z*right.z
 up=unit({x=up.x-right.x*along,y=up.y-right.y*along,z=up.z-right.z*along})
 if not up then return target end
 -- away keeps the side the target has (right x up points toward you or away, as the target's does)
 local n=cross(right,up)
 local t=target.away
 if n.x*t.x+n.y*t.y+n.z*t.z<0 then n={x=-n.x,y=-n.y,z=-n.z} end
 return {c=mix(prev.c,target.c),right=right,up=up,away=n,half_w=target.half_w,half_h=target.half_h}
end
-- The parts of the device for a frame (same space and unit as the frame; cm sizes
-- are turned into that unit with per_cm): slab centre and size, light centre.
function M.parts(f,per_cm)
 local wide=f.half_w*2+2*M.RIM_CM*per_cm
 local tall=f.half_h*2+(M.RIM_CM+M.CHIN_CM)*per_cm
 local down=(M.CHIN_CM-M.RIM_CM)/2*per_cm
 local back=M.BEHIND_CM*per_cm
 local c,u,a=f.c,f.up,f.away
 local slab={x=c.x-u.x*down+a.x*back,y=c.y-u.y*down+a.y*back,z=c.z-u.z*down+a.z*back}
 local ld=f.half_h+M.CHIN_CM/2*per_cm
 local lb=(M.BEHIND_CM-M.THICK_CM/2-0.2)*per_cm
 local light={x=c.x-u.x*ld+a.x*lb,y=c.y-u.y*ld+a.y*lb,z=c.z-u.z*ld+a.z*lb}
 return {slab=slab,thick=M.THICK_CM*per_cm,wide=wide,tall=tall,light=light}
end
-- a point on the screen for u,v (0..1 across, 0..1 down), lifted `out` toward you
function M.on_screen(f,u,v,out)
 local x,y=(u-0.5)*2*f.half_w,(0.5-v)*2*f.half_h
 out=out or 0
 return {x=f.c.x+f.right.x*x+f.up.x*y-f.away.x*out,y=f.c.y+f.right.y*x+f.up.y*y-f.away.y*out,z=f.c.z+f.right.z*x+f.up.z*y-f.away.z*out}
end
-- V252: carry the tilting tablet and leave it in the room.
-- to_local: the frame written in the hand's own axes (so it can ride along with
-- the hand while the trigger is held); from_local: back into the room from where
-- the hand is now. The hand's axes are taken as given (UEVR's controller axes).
local function dot(a,b) return a.x*b.x+a.y*b.y+a.z*b.z end
function M.to_local(f,hand)
 local p=hand.pos
 local function pt(v) local d={x=v.x-p.x,y=v.y-p.y,z=v.z-p.z};return {x=dot(d,hand.forward),y=dot(d,hand.right),z=dot(d,hand.up)} end
 local function dir(v) return {x=dot(v,hand.forward),y=dot(v,hand.right),z=dot(v,hand.up)} end
 return {c=pt(f.c),right=dir(f.right),up=dir(f.up),away=dir(f.away),half_w=f.half_w,half_h=f.half_h}
end
function M.from_local(l,hand)
 local p,F,R,U=hand.pos,hand.forward,hand.right,hand.up
 local function dir(v) return {x=F.x*v.x+R.x*v.y+U.x*v.z,y=F.y*v.x+R.y*v.y+U.y*v.z,z=F.z*v.x+R.z*v.y+U.z*v.z} end
 local c=dir(l.c)
 return {c={x=p.x+c.x,y=p.y+c.y,z=p.z+c.z},right=dir(l.right),up=dir(l.up),away=dir(l.away),half_w=l.half_w,half_h=l.half_h}
end
-- V266: stretching. start = {d0=hand distance, w0=width in cm, c/half_w/half_h of the carried
-- frame (hand-local)}; returns the new width (inside the limits) and the carried frame scaled
-- about the LEFT hand (the corner in that hand stays in it).
M.STRETCH_MIN_M=0.08 -- hands nearer than this: no start (the ratio would jump)
function M.stretch(start,dist,rel)
 local lo,hi=M.LIMITS.tilt_width_cm[1],M.LIMITS.tilt_width_cm[2]
 local width=math.max(lo,math.min(hi,start.w0*num(dist,start.d0)/math.max(0.01,start.d0)))
 local k=width/start.w0
 rel.c={x=start.c.x*k,y=start.c.y*k,z=start.c.z*k}
 rel.half_w=start.half_w*k;rel.half_h=start.half_h*k
 return width,rel
end
-- ---- V278: the true-picture tablet ----------------------------------------------
-- Opening: the picture comes up in place, a little small, and grows to full size
-- without overshooting. t seconds after it first shows -> size factor.
M.POP_S=0.14
M.POP_FROM=0.88
function M.pop(t)
 t=num(t,0)
 local k=t/M.POP_S
 if k>=1 then return 1 end
 if k<0 then k=0 end
 local q=1-k
 return 1-(1-M.POP_FROM)*q*q*q
end
-- How far a screen leans back, in degrees, from its "away" direction in UEVR's room
-- space (y up): 0 = upright, + = top edge away from you.
M.LEAN_MIN=-20
M.LEAN_MAX=80
function M.lean_of(away)
 local y=clamp(num(type(away)=='table' and away.y or nil,0),-1,1)
 return clamp(math.deg(math.asin(-y)),M.LEAN_MIN,M.LEAN_MAX)
end
-- Coming along with the hand without shaking with it. A picture that copies every
-- tremor of the hand is hard to read (and UEVR's picture moves in steps at the game's
-- frame rate). So the tablet holds still while the hand stays within STICK_CM /
-- STICK_DEG of where it settled; past that it follows (glides) until the hand has been
-- still for STILL_S, and settles there. st: a table kept by the caller ({} at opening).
-- hand: pos, forward, up. Returns 'start' (begin following), 'follow', 'settle' (the last
-- following frame) or 'rest'.
M.STICK_CM=4
M.STICK_DEG=8
M.STILL_CM_S=8
M.STILL_DEG_S=15
M.STILL_S=0.2
function M.sticky(st,now,hand)
 local function dist(a,b) local dx,dy,dz=a.x-b.x,a.y-b.y,a.z-b.z;return math.sqrt(dx*dx+dy*dy+dz*dz) end
 local function ang(a,b) return math.deg(math.acos(clamp(a.x*b.x+a.y*b.y+a.z*b.z,-1,1))) end
 now=num(now,0)
 local dt=clamp(now-num(st.at,now),0.001,0.1);st.at=now
 local prev=st.prev
 local cur={pos={x=hand.pos.x,y=hand.pos.y,z=hand.pos.z},forward=hand.forward,up=hand.up}
 st.prev=cur
 if not st.rest then st.rest=cur;st.go=true;st.still=0;return 'start' end
 if not st.go then
  if dist(cur.pos,st.rest.pos)>M.STICK_CM/100 or ang(cur.forward,st.rest.forward)>M.STICK_DEG or ang(cur.up,st.rest.up)>M.STICK_DEG then
   st.go=true;st.still=0
   return 'start'
  end
  return 'rest'
 end
 local speed=prev and dist(cur.pos,prev.pos)/dt or 0
 local turn=prev and math.max(ang(cur.forward,prev.forward),ang(cur.up,prev.up))/dt or 0
 if speed<M.STILL_CM_S/100 and turn<M.STILL_DEG_S then st.still=(st.still or 0)+dt else st.still=0 end
 if st.still>=M.STILL_S then st.go=false;st.rest=cur;return 'settle' end
 return 'follow'
end
-- The outline shown while the tablet is carried or resized: four thin bars just
-- outside the picture. f: a frame; per_cm: one cm in the frame's unit; k: 0..1 (it
-- grows in and shrinks away). Returns {top, bottom, left, right} each with c (centre),
-- wide (along the frame's right) and tall (along its up), plus thick (bar depth).
M.OUTLINE_CM=0.3
M.OUTLINE_GAP_CM=0.6
function M.outline(f,per_cm,k)
 k=clamp(num(k,1),0,1)
 local th=M.OUTLINE_CM*per_cm*k
 local gap=M.OUTLINE_GAP_CM*per_cm
 local hw,hh=f.half_w+gap+th/2,f.half_h+gap+th/2
 local c,r,u=f.c,f.right,f.up
 local function at(x,y) return {x=c.x+r.x*x+u.x*y,y=c.y+r.y*x+u.y*y,z=c.z+r.z*x+u.z*y} end
 return {{c=at(0,hh),wide=2*hw+th,tall=th},{c=at(0,-hh),wide=2*hw+th,tall=th},
  {c=at(-hw,0),wide=th,tall=2*hh-th},{c=at(hw,0),wide=th,tall=2*hh-th},thick=th}
end
-- trigger with a little give, so a half-held trigger does not drop the tablet
M.GRAB_ON=0.55   -- pressed past this: carry
M.GRAB_OFF=0.30  -- let go below this: leave it where it is
function M.grab_down(was,value)
 value=num(value,0)
 if was then return value>M.GRAB_OFF end
 return value>=M.GRAB_ON
end

return M
