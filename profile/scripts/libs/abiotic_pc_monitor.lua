-- V342: an in-game PC as a giant monitor standing where the real one is.
--
-- Asked: "Giant monitor at the PC: the screen appears as a large panel right where the real
-- monitor is, fixed in the room. You stay standing where you are, point and click with your
-- right hand, and the finger keyboard comes up for typing." and "the in game pc blocks the
-- keyboard ... can you make the keyboard the priority texture above all when using it?"
--
-- What the game does (FModel, Abiotic_PlayerCharacter Client_ToggleTerminal and its click
-- handlers): the PC's screen is a widget drawn on the monitor in the world
-- (ComputerTerminal_*: OperatingSystemWidget, 860 x 600 on about 45 x 30 cm). On opening, the
-- game moves your view to a camera 37 cm in front of it and switches on its own screen
-- pointer (the character's WidgetInteraction part, aimed by the mouse); a click is
-- PressPointerKey + UpdateWidgetInteractionKeyboardFocus on that pointer.
--
-- Until V341 the mod took the screen off the monitor and put it on UEVR's flat picture. That
-- picture is handed to the headset separately and is always drawn over the whole world, so
-- nothing in the world - the finger keyboard, your hands - can ever be in front of it.
--
-- Here the screen stays on the real monitor, in the world:
--  * the monitor's screen is made big where it stands (turned toward you a little, lifted to
--    eye height, a hand's width in front of the real one) and put back when the PC closes;
--  * your view is kept where you stand (the game's move to its camera is undone);
--  * the game's own screen pointer is aimed at the spot your right hand points at, so
--    hovering, clicking, dragging, typing and scrolling are the game's own;
--  * the keyboard and your hands are in front of it like in front of any other object.
--
-- Numbers and decisions only (no engine calls). World space: X, Y, Z in cm, Z up.
local M={VERSION='V343'}
local function clamp(v,lo,hi) if v<lo then return lo elseif v>hi then return hi end;return v end
M.WIDTH_CM=80        -- its width at screen size x1 (the PC size setting multiplies it)
M.MIN_CM,M.MAX_CM=40,220
M.VIEW_HALF_DEG=30   -- at size x1 it is never wider than this to each side of your view (so standing close does not put a wall of screen in your face)
M.TURN_MAX_DEG=30    -- it turns toward you by at most this much
M.PULL_CM=12         -- this far in front of the real screen
M.PULL_MIN_CM=2
M.NEAR_CM=45         -- not nearer to your eyes than this (it goes back toward the real screen)
M.EYE_BELOW=0.35     -- its centre is at most this share of its height below your eyes
M.EYE_ABOVE=0.10     -- and at most this share above them
M.BEHIND_CM=5        -- you are this far behind the screen's face: it cannot be used from there
M.NO_HOVER_S=2.5     -- pointed at for this long without the game's pointer ever reaching it: given up
M.HOLD_FRAMES=5      -- a click is held at least this many frames (the game's own press for the same click arrives a frame or two later)
M.EDGE=0.02          -- the outer 2 percent of the screen counts as "not on it" for the check above
-- V343 ("database terminals ... are taller, I want to lower the pc screen for this specifically,
-- also the gamma on it is way too high"): per kind of terminal, by the class name of its actor.
--  drop_cm: the big screen stands this much lower than the usual eye-height rule would put it
--           (2026-12-10 log: the database screen is small and low, 30 x 20 cm and more than 36 cm
--           under the eyes; it was lifted to 19 cm under them like a desk PC's)
--  bright:  the screen's own picture is drawn this much darker (1 = as the game draws it)
-- Both can be set by the player for database terminals (in-game PC settings).
M.KINDS={{match='Database',name='database',drop_cm=20,bright=0.5}}
M.DROP_MAX_CM=60
M.BRIGHT_MIN=0.2
function M.kind(class_name,settings)
 class_name=tostring(class_name or '')
 for _,k in ipairs(M.KINDS) do
  if class_name:find(k.match,1,true) then
   local drop,bright=k.drop_cm,k.bright
   if type(settings)=='table' then
    drop=tonumber(settings['monitor_'..k.name..'_drop_cm']) or drop
    bright=tonumber(settings['monitor_'..k.name..'_bright']) or bright
   end
   return {name=k.name,drop_cm=clamp(drop,0,M.DROP_MAX_CM),bright=clamp(bright,M.BRIGHT_MIN,1)}
  end
 end
 return {name='standard',drop_cm=0,bright=1}
end

local function rot_z(v,a) local c,s=math.cos(a),math.sin(a);return {X=v.X*c-v.Y*s,Y=v.X*s+v.Y*c,Z=v.Z} end
local function atan2(y,x) return (math.atan2 or math.atan)(y,x) end

-- screen: {c=centre, n=unit normal out of its face, up=unit up along it, w=, h= (cm, as it stands)}
-- head: your eyes (may be nil: then it is not turned and not lifted to eye height)
-- zoom: the PC size setting (1 = M.WIDTH_CM wide)
-- Returns the big screen: c, n, up, right (your right as you face it), away (= -n), half_w,
-- half_h, k (how many times bigger), turn_deg, pull, or nil and why. drop_cm: see M.KINDS.
function M.frame(screen,head,zoom,drop_cm)
 drop_cm=tonumber(drop_cm) or 0
 local w,h=tonumber(screen.w),tonumber(screen.h)
 if not w or not h or w<5 or h<5 or w>400 or h>400 then return nil,'its size could not be read' end
 local c,n,up=screen.c,screen.n,screen.up
 zoom=tonumber(zoom) or 1
 local W=clamp(M.WIDTH_CM*zoom,M.MIN_CM,M.MAX_CM)
 local turn=0
 if head then
  local dx,dy,dz=head.X-c.X,head.Y-c.Y,head.Z-c.Z
  if dx*n.X+dy*n.Y+dz*n.Z<-M.BEHIND_CM then return nil,'you are behind the screen' end
  local nl=math.sqrt(n.X*n.X+n.Y*n.Y)
  local dl=math.sqrt(dx*dx+dy*dy)
  if nl>0.2 and dl>1 then
   local nx,ny=n.X/nl,n.Y/nl
   turn=clamp(atan2(nx*dy-ny*dx,nx*dx+ny*dy),-math.rad(M.TURN_MAX_DEG),math.rad(M.TURN_MAX_DEG))
  end
 end
 local n2,up2=rot_z(n,turn),rot_z(up,turn)
 -- turned about its middle, one side would go into the wall behind: it comes forward by that much
 local pull
 if head then
  -- standing close, it is as wide as fills your view, not more (never smaller than the real screen)
  local dist=(head.X-c.X)*n2.X+(head.Y-c.Y)*n2.Y+(head.Z-c.Z)*n2.Z
  local per_cm=2*math.tan(math.rad(M.VIEW_HALF_DEG))*zoom
  local first=math.min(W,math.max(dist-M.PULL_CM,M.NEAR_CM)*per_cm)
  pull=first/2*math.sin(math.abs(turn))+M.PULL_CM
  if dist-pull<M.NEAR_CM then pull=math.max(M.PULL_MIN_CM,dist-M.NEAR_CM) end
  W=clamp(math.min(W,math.max(dist-pull,1)*per_cm),math.max(w,M.MIN_CM),M.MAX_CM)
 else
  pull=W/2*math.sin(math.abs(turn))+M.PULL_CM
 end
 local k=W/w
 local H=h*k
 -- it grows upward from the real screen's bottom edge, then is brought to eye height
 local centre={X=c.X+n2.X*pull,Y=c.Y+n2.Y*pull,Z=c.Z+n2.Z*pull+(H-h)/2}
 local own_z=centre.Z -- where it would stand by itself (bottom edge on the real screen's)
 if head then centre.Z=clamp(centre.Z,head.Z-M.EYE_BELOW*H-drop_cm,head.Z+M.EYE_ABOVE*H-drop_cm) end
 local away={X=-n2.X,Y=-n2.Y,Z=-n2.Z}
 -- your right as you face it (the engine's hand: right = up x forward)
 local right={X=up2.Y*away.Z-up2.Z*away.Y,Y=up2.Z*away.X-up2.X*away.Z,Z=up2.X*away.Y-up2.Y*away.X}
 return {c=centre,n=n2,up=up2,right=right,away=away,half_w=W/2,half_h=H/2,k=k,turn_deg=math.deg(turn),pull=pull,width=W,height=H,own_z=own_z}
end

-- the place on the big screen for the pointer's u,v (0..1 across it, v down)
function M.point(f,u,v)
 local a,b=(u-0.5)*2*f.half_w,(v-0.5)*2*f.half_h
 return {X=f.c.X+f.right.X*a-f.up.X*b,Y=f.c.Y+f.right.Y*a-f.up.Y*b,Z=f.c.Z+f.right.Z*a-f.up.Z*b}
end
-- what the menu pointer is given, so that its cursor runs over this screen
function M.panel(f)
 return {world=true,center=f.c,away=f.away,right=f.right,up=f.up,half_width=f.half_w,half_height=f.half_h}
end
-- where the game's screen pointer is put to hit point p: gap cm in front of it, facing straight in
function M.aim(f,p,gap)
 gap=gap or 2
 return {X=p.X+f.n.X*gap,Y=p.Y+f.n.Y*gap,Z=p.Z+f.n.Z*gap},
  {Pitch=math.deg(math.asin(clamp(-f.n.Z,-1,1))),Yaw=math.deg(atan2(-f.n.Y,-f.n.X)),Roll=0}
end
-- the monitor part's new rotation: its own, turned about the upright axis
function M.rotation(r,turn_deg) return {Pitch=r.Pitch,Yaw=r.Yaw+turn_deg,Roll=r.Roll} end
function M.on_screen(u,v) return u~=nil and v~=nil and u>M.EDGE and u<1-M.EDGE and v>M.EDGE and v<1-M.EDGE end

-- Does the game's pointer ever reach the screen? hover: true / false / nil (could not be read).
-- 'fail' = pointed at it for M.NO_HOVER_S without one hit: the floating screen is used instead.
function M.watch_new() return {pointing=0,hits=0,unknown=0} end
function M.watch_step(w,dt,pointing,hover)
 if hover==true then w.hits=w.hits+1;return nil end
 if hover==nil then w.unknown=w.unknown+1;return nil end
 if pointing then w.pointing=w.pointing+dt end
 if w.hits==0 and w.pointing>=M.NO_HOVER_S then return 'fail' end
 return nil
end

-- The click. The game presses its pointer itself when the mod's click reaches it, and the mod
-- presses it directly as well (the engine ignores a press of a key that is already down, so
-- the two never add up). A release is held back a few frames so that a short tap can never be
-- answered twice. Returns 'press', 'release' or nil; call once a frame.
function M.click_new() return {frame=0,down=false,was=false} end
function M.click_step(c,select_down)
 c.frame=c.frame+1
 if select_down then
  if not c.was then
   c.was=true
   if not c.down then c.down=true;c.at=c.frame;return 'press' end
  end
  return nil
 end
 c.was=false
 if c.down and c.frame>=c.at+M.HOLD_FRAMES then c.down=false;return 'release' end
 return nil
end
return M
