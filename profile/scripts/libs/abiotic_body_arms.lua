-- V89 (EXPERIMENTAL, off by default): the body's own arms reach the VR hands,
-- with elbows.
--
-- The game's body animation has no hand targets to drive (checked in the SDK
-- dump: ABF_Scientist_AnimBP_C has aim yaw/pitch and look-at only), and a
-- normal skeletal part cannot be posed from a script. So each worn upper-body
-- part (shirt, suit, torso/arm armour) gets a poseable TWIN: same mesh and
-- materials, attached to the body's root part. Every frame the twin copies the
-- body's animated pose and then only its two upper-arm and two forearm bones
-- are placed by a two-bone solve from the animated collar bone to the VR
-- hand's wrist. The original part stays hidden; legs are not twinned.
--
-- The VR hands themselves are untouched: they remain the hands, with their
-- saved fit. The twin's own hand bones are shrunk away at the wrist.
--
-- V90, after the first headset run and with ideas from jbusfield's IK library
-- (used with his permission; see reference/REFERENCE_HL_UEVR.md):
--  * the controller's roll steers the elbow (his "wrist affects elbow") and
--    rolls the forearm so the sleeve follows the wrist;
--  * arms have an adjustable length and stretch a little when out of reach
--    (the character's arm measured 46 cm; a third of all solves fell short);
--  * hidden bones do NOT carry over through the pose copy (the V89 log showed
--    the twin's hand at scale 1), so the twin hides its own hand bones.
-- V91: a suit twin never shows its hood; the hood is worn on the head instead
-- (abiotic_body_helmet). The twin's neck is not simply shrunk where it is -
-- that pulls the hood's cloth into a tent just under the chin (V87: "parts in
-- my face") - it is shrunk onto the upper-chest joint, so the neck opening
-- closes low on the chest and chin level stays clear to look down through.
-- V97: the elbow follows the HAND, not the controller's assumed axes. The V96
--  log showed the old steer pinned at its limit all session (24 of 24 degrees
--  in every sample, both arms) and the controller's "top" pointing anywhere
--  (average up-ness 0.2 right, -0.7 left): the elbow could not answer the
--  wrist. Two cues from the VR hand's own bones replace it:
--   * the forearm tries to stay in line with the hand (wrist -> knuckles), so
--     bending the wrist sideways or up swings the elbow the other way;
--   * the elbow sits on the little-finger side of the forearm, so turning the
--     palm down lifts the elbow outward and turning it up tucks it in.
--  Both only add to the resting "down, a little out and back", so the elbow
--  can never flip. The sleeve's roll uses the back of the same hand.
-- V183: flush wrists. The twin's hand used to be shrunk to a point (0.001 in
--  every direction) at the wrist. The sleeve's last ring of cloth is shared
--  between the forearm and the hand bone, so it was pulled in towards that
--  point: a pinched wrist. Now the hand is only flattened ALONG its length
--  (it becomes a thin disc inside the VR hand's wrist) and keeps its full
--  width, and it keeps its own resting turn relative to the forearm, so the
--  cuff stays as round and as wide as the rest of the arm. The fingers are
--  shrunk away at their roots instead. "Wrist width" 0 gives the old look.
local M={}
M.HAND_ALIGN=2.0  -- weight of "forearm in line with the hand" at setting 1
M.HAND_ULNAR=1.6  -- weight of "elbow on the little-finger side" at setting 1
M.PARTS={'TorsoMesh','Armor_Suit','Armor_Torso','Armor_Arms'}
M.HOODED={Armor_Suit=true} -- cut at the neck; the hood goes on the head instead
M.ELBOW_TWIST_MAX=75   -- degrees of controller roll the elbow listens to
M.SLEEVE_TWIST_MAX=100 -- degrees the forearm may roll
M.STRETCH=0.12         -- extra arm length allowed when the hand is out of reach
M.OTHER_POLE={1.0,0.25,-0.6} -- V193: out, back, down for another player's elbows
M.SMOOTH=0.35          -- per-frame blend for elbow steer and sleeve roll
M.LEARN_FRAMES=900     -- V142: frames used to learn each sleeve's resting turn
M.LEARN_MIN=60
M.TINY={X=0.001,Y=0.001,Z=0.001}
M.FLAT=0.001 -- V183: the hand's length, flattened at the wrist
M.FINGERS={'thumb','index','middle','ring','pinky','little'}
M.MAX_FAULTS=3
M.SHRUG_CM=8 -- how far the shoulder may follow a hand that is out of reach
-- V204 "flowing wrists": the sleeve is turned by what the VR hand really does,
-- measured, not learned. The twin's own (flattened) hand takes the VR hand's
-- real rotation, so the cuff's last ring - which is shared between the forearm
-- and the hand bone - blends from the sleeve into the hand: it bends with the
-- wrist and turns with it. The forearm takes most of the turn about its own
-- length (FLOW_MAX at most); what is left is spread over the cuff.
--  Before: the sleeve's turn came from a "resting turn" learned in the first
--  15 s of each session. It came out different every session (V138: -92/79,
--  V203: 149/-94) and the sleeve sat up to a quarter turn off the hand all
--  session: an oval cuff across an oval wrist = the pinched wrist.
M.FLOW_MAX=115
-- V212 turned the hand a quarter round here, on the evidence of the FIRST-
-- PERSON skeleton (back of the hand on bone Z). V213: the BODY skeleton
-- (SK_Human_Skeleton, read with FModel the same evening) is built differently:
-- T-pose, palms down, and in r_hand / r_arm2 space up = +X, forward = +Z, gun
-- sockets put the barrel along -Y with the gun's top on +Z (the thumb side).
-- So on the body the back of the hand IS the "top" (X), as V204 assumed, and
-- the -101 / +64 degrees measured at a normal hold are real: a controller is
-- held thumb-up, a quarter turn from the palms-down pose the sleeve was
-- modelled in. The quarter turn is therefore 0 again; the setting stays.
M.FLOW_TURN=0
-- V284 "clean wrists" (from the game's model files, FModel). The pinch and the flat
-- disc both came from getting rid of the body's own hand by SCALING its bone: the
-- cuff's last ring of cloth is skinned partly to that bone, so shrinking it pulled
-- the cuff in (V89-V182) and flattening it (V183) left the hand as a flat plate
-- round the wrist and still bent the cuff. The torso models carry the hands as their
-- own "skin" section, apart from the cloth. On the long-sleeved ones that section is
-- the two hands and nothing else (181 vertices in every one of them; rolled and short
-- sleeves have 222-408: forearms and neckline too). So there the hand is switched
-- off as a SECTION (and the body's own wristwatch with it - the VR watch is the
-- watch), and the hand bone is left at full size, turned as the VR hand really is:
-- the cuff keeps the shape the game's artists gave it and follows the wrist the way
-- it does on the third-person character. Nothing is scaled at the wrist any more.
-- Models not in this list (rolled / short sleeves, armour, suits) keep the V183 way.
M.HANDS_ONLY={}
for _,n in ipairs({'SK_Torso_Botanist_F','SK_Torso_DressShirt_F_New','SK_Torso_Engineer_F_New','SK_Torso_Signal_F',
 'SK_Torso_Torii_Closed_F','SK_Torso_Torii_Open_F','SK_Torso_Botanist_M','SK_Torso_DressShirt_M','SK_Torso_Engineer_M',
 'SK_Torso_Jacket_M','SK_Torso_LabCoat_M_NoID_Test','SK_Torso_Labcoat_M','SK_Torso_M_Hudson','SK_Torso_Signal_M',
 'SK_Torso_Torii_Closed_M','SK_Torso_Torii_Open_M'}) do M.HANDS_ONLY[n:lower()]=true end
M.HAND_SECTIONS={'skin','watch','wristwatch'}
function M.hands_only(asset)
 local name=tostring(asset or ''):match('([%w_]+)%s*$')
 return name~=nil and M.HANDS_ONLY[name:lower()]==true
end
M.FLOW_TURN_SIGN=1 -- which way round is settled by tests/test_v212_flow_turn.lua
-- ---- plain quaternion / vector maths (Unreal FQuat conventions) --------------
local function rotate(q,x,y,z)
 local tx,ty,tz=2*(q.Y*z-q.Z*y),2*(q.Z*x-q.X*z),2*(q.X*y-q.Y*x)
 return x+q.W*tx+q.Y*tz-q.Z*ty,y+q.W*ty+q.Z*tx-q.X*tz,z+q.W*tz+q.X*ty-q.Y*tx
end
local function multiply(a,b) -- rotation b, then a
 return {X=a.W*b.X+a.X*b.W+a.Y*b.Z-a.Z*b.Y,Y=a.W*b.Y-a.X*b.Z+a.Y*b.W+a.Z*b.X,
  Z=a.W*b.Z+a.X*b.Y-a.Y*b.X+a.Z*b.W,W=a.W*b.W-a.X*b.X-a.Y*b.Y-a.Z*b.Z}
end
local function inverse(q) return {X=-q.X,Y=-q.Y,Z=-q.Z,W=q.W} end
local function unit(x,y,z)
 local n=math.sqrt(x*x+y*y+z*z)
 if n<1e-6 then return nil end
 return x/n,y/n,z/n,n
end
-- Shortest rotation taking unit a onto unit b.
local function arc(ax,ay,az,bx,by,bz)
 local dot=ax*bx+ay*by+az*bz
 if dot<-0.99999 then
  -- Opposite: turn half a circle about any axis perpendicular to a.
  local px,py,pz=unit(ay*0-az*1,az*0-ax*0,ax*1-ay*0)
  if not px then px,py,pz=unit(0,-az,ay) end
  return {X=px,Y=py,Z=pz,W=0}
 end
 local cx,cy,cz,w=ay*bz-az*by,az*bx-ax*bz,ax*by-ay*bx,1+dot
 local n=math.sqrt(cx*cx+cy*cy+cz*cz+w*w)
 return {X=cx/n,Y=cy/n,Z=cz/n,W=w/n}
end
local function finite(...)
 for i=1,select('#',...) do
  local v=select(i,...)
  if type(v)~='number' or v~=v or v==math.huge or v==-math.huge then return false end
 end
 return true
end
M.rotate,M.multiply,M.inverse,M.arc=rotate,multiply,inverse,arc
-- Elbow position for a shoulder S, wrist target T and bone lengths.
-- Returns elbow, the wrist actually reached, and how far out of reach T was.
function M.solve(S,T,L1,L2,pole)
 local nx,ny,nz,dist=unit(T.X-S.X,T.Y-S.Y,T.Z-S.Z)
 if not nx then nx,ny,nz,dist=1,0,0,0 end
 local reach=math.max(math.abs(L1-L2)+0.5,math.min(L1+L2-0.05,dist))
 local a=(L1*L1-L2*L2+reach*reach)/(2*reach)
 local h=math.sqrt(math.max(0,L1*L1-a*a))
 -- The elbow goes to the pole's side of the shoulder-wrist line.
 local along=pole.X*nx+pole.Y*ny+pole.Z*nz
 local px,py,pz=unit(pole.X-along*nx,pole.Y-along*ny,pole.Z-along*nz)
 if not px then px,py,pz=unit(ny,-nx,0) end
 if not px then px,py,pz=0,1,0 end
 local elbow={X=S.X+nx*a+px*h,Y=S.Y+ny*a+py*h,Z=S.Z+nz*a+pz*h}
 local wrist={X=S.X+nx*reach,Y=S.Y+ny*reach,Z=S.Z+nz*reach}
 return elbow,wrist,dist-reach
end
local function axis_angle(x,y,z,degrees)
 local half=math.rad(degrees)/2
 local sine=math.sin(half)
 return {X=x*sine,Y=y*sine,Z=z*sine,W=math.cos(half)}
end
-- Signed angle in degrees from a to b, turning about the unit axis.
local function signed_angle(ax,ay,az,bx,by,bz,nx,ny,nz)
 local cx,cy,cz=ay*bz-az*by,az*bx-ax*bz,ax*by-ay*bx
 return math.deg((math.atan2 or math.atan)(cx*nx+cy*ny+cz*nz,ax*bx+ay*by+az*bz))
end
-- Component of v perpendicular to the unit vector n, normalised (nil if tiny).
local function across(vx,vy,vz,nx,ny,nz,minimum)
 local along=vx*nx+vy*ny+vz*nz
 local x,y,z,length=unit(vx-along*nx,vy-along*ny,vz-along*nz)
 if not x or length<(minimum or 1e-4) then return nil end
 return x,y,z
end
local function clamp(v,low,high) return math.max(low,math.min(high,v)) end
M.axis_angle,M.signed_angle=axis_angle,signed_angle
-- Unreal's FRotator -> FQuat (degrees in).
function M.quat_from_rotator(pitch,yaw,roll)
 local p,y,r=math.rad(pitch or 0)/2,math.rad(yaw or 0)/2,math.rad(roll or 0)/2
 local sp,sy,sr,cp,cy,cr=math.sin(p),math.sin(y),math.sin(r),math.cos(p),math.cos(y),math.cos(r)
 return {X=cr*sp*sy-sr*cp*cy,Y=-cr*sp*cy-sr*cp*sy,Z=cr*cp*sy-sr*sp*cy,W=cr*cp*cy+sr*sp*sy}
end
-- A bone whose child lies along one of its own axes can be lengthened along
-- that axis alone; otherwise it has to be scaled evenly.
local function length_axis(v)
 for _,k in ipairs({'X','Y','Z'}) do if math.abs(v[k])>0.97 then return k end end
 return nil
end
-- V183: the axis a vector mostly lies along (the hand's child need not lie
-- exactly on an axis)
local function main_axis(v)
 local best,size=nil,0
 for _,k in ipairs({'X','Y','Z'}) do if math.abs(v[k])>size then best,size=k,math.abs(v[k]) end end
 return size>0.5 and best or nil
end
M.main_axis=main_axis
-- V183: where the twin's own hand goes. fore_q: the forearm's world rotation
-- (with its sleeve roll), wrist: the wrist point, width: 1 = as wide as the
-- arm (flush), less narrows the wrist, 0 = the old shrink to a point.
-- V288: armour and suits (hazmat, fire suit, arm armour) have the glove in the same piece as
-- the sleeve, so it cannot be switched off as a section. Flattened at full width it stood out
-- round the wrist as a flat disc ("visually ugly and serves no purpose"). from = where the
-- forearm starts: the flattened hand is made narrower than the cuff (TUCK_WIDTH) and drawn
-- back into the sleeve (TUCK_FRAC of the forearm), so nothing of it shows.
-- Armour and suit parts only (a shirt with rolled or short sleeves has bare skin at the wrist).
M.TUCK_WIDTH=0.5
M.TUCK_FRAC=0.12
function M.hand_pose(cal,fore_q,wrist,width,real_q,from)
 width=tonumber(width) or 1
 if width<=0.01 or not cal then return {p=wrist,q=fore_q,scale=M.TINY} end
 if type(from)=='table' and type(wrist)=='table' then
  local fx,fy,fz=from.X or from.x,from.Y or from.y,from.Z or from.z
  local wx,wy,wz=wrist.X or wrist.x,wrist.Y or wrist.y,wrist.Z or wrist.z
  if fx and wx and finite(fx,fy,fz,wx) then
   local k=1-M.TUCK_FRAC
   local x,y,z=fx+(wx-fx)*k,fy+(wy-fy)*k,fz+(wz-fz)*k
   if wrist.X~=nil then wrist={X=x,Y=y,Z=z} else wrist={x=x,y=y,z=z} end
   width=width*M.TUCK_WIDTH
  end
 end
 -- V204: real_q = the VR hand's own rotation (flowing wrists)
 local q=real_q or (cal.hand_in_arm2 and multiply(fore_q,cal.hand_in_arm2)) or fore_q
 local axis=cal.hand_axis or cal.axis2 or 'Y'
 return {p=wrist,q=q,scale={X=axis=='X' and M.FLAT or width,Y=axis=='Y' and M.FLAT or width,Z=axis=='Z' and M.FLAT or width}}
end
-- V185: another player's hand turned to their controller. controller: world
-- rotation (+X aim, +Y right, +Z up). The hand points along the controller's
-- aim and its index-to-little-finger line runs down the grip (the way a
-- controller is held, either hand). tilt: degrees the hand is pitched up
-- from the aim line. nil when the hand's directions were not measured.
function M.hand_from_controller(cal,controller,tilt,roll)
 if not cal or not cal.hand_len or not cal.hand_side or not controller then return nil end
 local q=controller
 if tilt and tilt~=0 then q=multiply(q,axis_angle(0,1,0,-tilt)) end
 if roll and roll~=0 then q=multiply(q,axis_angle(1,0,0,roll)) end -- V186: about the hand's own length
 local ax,ay,az=rotate(q,1,0,0)
 local bx,by,bz=rotate(q,0,0,-1)
 local q1=arc(cal.hand_len.X,cal.hand_len.Y,cal.hand_len.Z,ax,ay,az)
 local sx,sy,sz=rotate(q1,cal.hand_side.X,cal.hand_side.Y,cal.hand_side.Z)
 local q2=axis_angle(ax,ay,az,signed_angle(sx,sy,sz,bx,by,bz,ax,ay,az))
 local out=multiply(q2,q1)
 if not finite(out.X,out.Y,out.Z,out.W) then return nil end
 return out
end
-- V204: the twin hand bone's world rotation that matches a VR hand whose
-- fingers point along f and whose little-finger side is l (world, unit-ish).
function M.hand_from_frame(cal,f,l)
 if not cal or not cal.hand_len or not cal.hand_side or not f or not l then return nil end
 local ax,ay,az=unit(f.X,f.Y,f.Z)
 if not ax then return nil end
 local bx,by,bz=across(l.X,l.Y,l.Z,ax,ay,az,0.2)
 if not bx then return nil end
 local q1=arc(cal.hand_len.X,cal.hand_len.Y,cal.hand_len.Z,ax,ay,az)
 local sx,sy,sz=rotate(q1,cal.hand_side.X,cal.hand_side.Y,cal.hand_side.Z)
 sx,sy,sz=across(sx,sy,sz,ax,ay,az,0.2)
 if not sx then return nil end
 local out=multiply(axis_angle(ax,ay,az,signed_angle(sx,sy,sz,bx,by,bz,ax,ay,az)),q1)
 if not finite(out.X,out.Y,out.Z,out.W) then return nil end
 return out
end
-- V204: how far rotation `to` is turned from rotation `from` about the unit
-- axis (degrees, -180..180): the twist part of the swing-twist split.
function M.twist_about(from,to,x,y,z)
 local r=multiply(to,inverse(from))
 local w=r.W;local v=r.X*x+r.Y*y+r.Z*z
 if w<0 then w,v=-w,-v end
 return math.deg(2*(math.atan2 or math.atan)(v,w))
end
-- V183: the first bone of each finger of one hand (names in skeleton order).
function M.finger_roots(names,hand)
 local h=tostring(hand or ''):lower()
 local prefix=h:sub(1,2)=='r_' and 'r_' or (h:sub(1,2)=='l_' and 'l_' or nil)
 local suffix=h:sub(-2)=='_r' and '_r' or (h:sub(-2)=='_l' and '_l' or nil)
 local list,seen={},{}
 for _,n in ipairs(names or {}) do
  local t=tostring(n):lower()
  local core=nil
  if prefix and t:sub(1,2)==prefix then core=t:sub(3) elseif suffix and t:sub(-2)==suffix then core=t:sub(1,-3) end
  if core then
   for _,f in ipairs(M.FINGERS) do
    if not seen[f] and (core==f..'1' or core==f..'01' or core==f..'_01' or core==f..'_1') then seen[f]=true;list[#list+1]=n end
   end
  end
 end
 return list
end
function M.length_scale(axis,factor)
 if not axis then return {X=factor,Y=factor,Z=factor} end
 return {X=axis=='X' and factor or 1,Y=axis=='Y' and factor or 1,Z=axis=='Z' and factor or 1}
end
-- cs: component-space reference transforms {clav={p,q},arm1={p,q},arm2={p,q},hand={p,q}},
-- and (V183, optional) finger={p}: the root of the middle finger.
function M.calibrate(cs)
 local c,a1,a2,h=cs.clav,cs.arm1,cs.arm2,cs.hand
 local x1,y1,z1,L1=unit(a2.p.X-a1.p.X,a2.p.Y-a1.p.Y,a2.p.Z-a1.p.Z)
 local x2,y2,z2,L2=unit(h.p.X-a2.p.X,h.p.Y-a2.p.Y,h.p.Z-a2.p.Z)
 if not x1 or not x2 then return nil,'bones on top of each other' end
 if L1<10 or L1>60 or L2<10 or L2>60 then return nil,string.format('implausible arm lengths %.1f / %.1f cm',L1,L2) end
 local inv_c,inv_1,inv_2=inverse(c.q),inverse(a1.q),inverse(a2.q)
 local sx,sy,sz=rotate(inv_c,a1.p.X-c.p.X,a1.p.Y-c.p.Y,a1.p.Z-c.p.Z)
 local v1x,v1y,v1z=rotate(inv_1,x1,y1,z1)
 local v2x,v2y,v2z=rotate(inv_2,x2,y2,z2)
 -- The back-of-the-hand side of the forearm. In a reference pose with the
 -- arms out and palms down that is "up"; if the forearm hangs straight down
 -- it is taken as pointing away from the collar bone instead.
 local tx,ty,tz=across(0,0,1,x2,y2,z2,0.3)
 if not tx then tx,ty,tz=across(a1.p.X-c.p.X,a1.p.Y-c.p.Y,a1.p.Z-c.p.Z,x2,y2,z2,0.05) end
 if not tx then tx,ty,tz=across(1,0,0,x2,y2,z2,0.05) end
 local dx,dy,dz=rotate(inv_2,tx or 0,ty or 0,tz or 1)
 if not finite(sx,sy,sz,v1x,v1y,v1z,v2x,v2y,v2z,dx,dy,dz) then return nil,'reference pose is not usable' end
 local v1,v2={X=v1x,Y=v1y,Z=v1z},{X=v2x,Y=v2y,Z=v2z}
 -- V183: the hand's resting turn against the forearm, and its length axis
 local hand_in_arm2,hand_axis=nil,nil
 if h.q and finite(h.q.X,h.q.Y,h.q.Z,h.q.W) then
  hand_in_arm2=multiply(inv_2,h.q)
  if cs.finger and cs.finger.p then
   local fx,fy,fz=rotate(inverse(h.q),cs.finger.p.X-h.p.X,cs.finger.p.Y-h.p.Y,cs.finger.p.Z-h.p.Z)
   local ux,uy,uz=unit(fx,fy,fz)
   if ux then hand_axis=main_axis({X=ux,Y=uy,Z=uz}) end
  end
  if not hand_axis then
   -- no finger: the forearm's direction seen from the hand
   local ux,uy,uz=rotate(inverse(h.q),x2,y2,z2)
   hand_axis=main_axis({X=ux,Y=uy,Z=uz})
  end
 end
 -- V185 (another player's hand): which way the hand points (wrist to the
 -- middle finger) and its index-to-little-finger direction, in the hand
 -- bone's own space. With these the hand can be turned to a controller
 -- without knowing how the bone's axes lie.
 local hand_len,hand_side=nil,nil
 if h.q and cs.finger and cs.finger.p and cs.index and cs.index.p and cs.pinky and cs.pinky.p then
  local inv_h=inverse(h.q)
  local lx,ly,lz=unit(rotate(inv_h,cs.finger.p.X-h.p.X,cs.finger.p.Y-h.p.Y,cs.finger.p.Z-h.p.Z))
  local wx,wy,wz=rotate(inv_h,cs.pinky.p.X-cs.index.p.X,cs.pinky.p.Y-cs.index.p.Y,cs.pinky.p.Z-cs.index.p.Z)
  if lx then
   local ax,ay,az=across(wx,wy,wz,lx,ly,lz,0.5)
   if ax and finite(lx,ly,lz,ax,ay,az) then hand_len={X=lx,Y=ly,Z=lz};hand_side={X=ax,Y=ay,Z=az} end
  end
 end
 -- V186: this game's third-person skeleton has no finger bones. Then the
 -- hand's directions come from the forearm: it points on along the forearm,
 -- and its back is the forearm's "top" (the same side the sleeve roll uses).
 if not hand_len and hand_in_arm2 and cs.side then
  local inv=inverse(hand_in_arm2)
  local lx,ly,lz=unit(rotate(inv,v2x,v2y,v2z))
  local bx,by,bz=rotate(inv,dx,dy,dz)
  if lx then
   bx,by,bz=across(bx,by,bz,lx,ly,lz,0.5)
   if bx then
    -- index to little finger = back x length on a right hand, the reverse on a left
    local cx,cy,cz=by*lz-bz*ly,bz*lx-bx*lz,bx*ly-by*lx
    if cs.side<0 then cx,cy,cz=-cx,-cy,-cz end
    if finite(lx,ly,lz,cx,cy,cz) then hand_len={X=lx,Y=ly,Z=lz};hand_side={X=cx,Y=cy,Z=cz} end
   end
  end
 end
 return {hand_len=hand_len,hand_side=hand_side,hand_in_arm2=hand_in_arm2,hand_axis=hand_axis,L1=L1,L2=L2,shoulder={X=sx,Y=sy,Z=sz},arm1_in_clav=multiply(inv_c,a1.q),arm2_in_arm1=multiply(inv_1,a2.q),
  v1=v1,v2=v2,axis1=length_axis(v1),axis2=length_axis(v2),top={X=dx,Y=dy,Z=dz}}
end
-- World transforms for the upper arm and forearm.
-- options (all optional): length (arm length factor), stretch (extra factor
-- allowed when out of reach), side (1 right, -1 left), controller (world
-- rotation of the tracked controller: +X aim, +Y right, +Z up), elbow (0..1,
-- how much the controller's roll steers the elbow), twist (0..1, how much the
-- forearm rolls with the wrist), twist_offset (degrees), state (table kept by
-- the caller for smoothing).
function M.pose(cal,clav_p,clav_q,target,pole,options)
 options=options or {}
 local sx,sy,sz=rotate(clav_q,cal.shoulder.X,cal.shoulder.Y,cal.shoulder.Z)
 local S={X=clav_p.X+sx,Y=clav_p.Y+sy,Z=clav_p.Z+sz}
 local nx,ny,nz,distance=unit(target.X-S.X,target.Y-S.Y,target.Z-S.Z)
 if not nx then return nil end
 local factor=clamp(tonumber(options.length) or 1,0.8,1.8)
 local natural=(cal.L1+cal.L2)*factor
 if distance>natural then
  -- Out of reach: lengthen a little first, then let the shoulder follow.
  factor=factor*clamp(distance/natural,1,1+math.max(0,tonumber(options.stretch) or 0))
 end
 local L1,L2=cal.L1*factor,cal.L2*factor
 if distance>L1+L2 then
  local slide=math.min(distance-(L1+L2),M.SHRUG_CM)
  S={X=S.X+nx*slide,Y=S.Y+ny*slide,Z=S.Z+nz*slide}
 end
 local state=options.state or {}
 local controller,side=options.controller,options.side or 1
 local hand=options.hand
 local px,py,pz=across(pole.X,pole.Y,pole.Z,nx,ny,nz)
 local steer=0
 local amount=tonumber(options.elbow) or 0
 local led=false
 if px and hand and hand.f and amount>0 then
  -- V97: the hand leads the elbow (see the header).
  local qx,qy,qz=px,py,pz
  -- Where the elbow would be with the forearm exactly in line with the hand.
  local hx,hy,hz=target.X-hand.f.X*L2-S.X,target.Y-hand.f.Y*L2-S.Y,target.Z-hand.f.Z*L2-S.Z
  local along=hx*nx+hy*ny+hz*nz
  local ax,ay,az,sideways=unit(hx-along*nx,hy-along*ny,hz-along*nz)
  if ax then
   local w=clamp(sideways/L2,0,1)*M.HAND_ALIGN*amount
   qx,qy,qz=qx+ax*w,qy+ay*w,qz+az*w
  end
  if hand.l then
   local ux,uy,uz=across(hand.l.X,hand.l.Y,hand.l.Z,nx,ny,nz,0.2)
   if ux then
    local w=M.HAND_ULNAR*amount
    qx,qy,qz=qx+ux*w,qy+uy*w,qz+uz*w
   end
  end
  local wx,wy,wz=unit(qx,qy,qz)
  if wx then
   -- Smoothed as a direction, so the elbow glides instead of snapping.
   local last=state.pole
   if last then
    local mx,my,mz=unit(last[1]+(wx-last[1])*M.SMOOTH,last[2]+(wy-last[2])*M.SMOOTH,last[3]+(wz-last[3])*M.SMOOTH)
    if mx then
     mx,my,mz=across(mx,my,mz,nx,ny,nz)
     if mx then wx,wy,wz=mx,my,mz end
    end
   end
   state.pole={wx,wy,wz}
   state.steer=signed_angle(px,py,pz,wx,wy,wz,nx,ny,nz) -- for the log
   pole={X=wx,Y=wy,Z=wz}
   led=true
  end
 end
 -- Without a hand to read (or before V97): the controller's roll steers the
 -- elbow, drawn toward the side opposite the controller's top.
 if not led and px and controller and amount>0 then
  local ux,uy,uz=rotate(controller,0,0,1)
  local bx,by,bz=across(-ux,-uy,-uz,nx,ny,nz,0.25)
  if bx then
   state.under={bx,by,bz}
  elseif state.under then bx,by,bz=state.under[1],state.under[2],state.under[3] end
  if bx then steer=clamp(signed_angle(px,py,pz,bx,by,bz,nx,ny,nz),-M.ELBOW_TWIST_MAX,M.ELBOW_TWIST_MAX)*options.elbow end
 end
 if not led then
  state.pole=nil
  state.steer=(state.steer or steer)+(steer-(state.steer or steer))*M.SMOOTH
  if px and math.abs(state.steer)>0.01 then
   local rx,ry,rz=rotate(axis_angle(nx,ny,nz,state.steer),px,py,pz)
   pole={X=rx,Y=ry,Z=rz}
  end
 end
 local elbow,wrist,short=M.solve(S,target,L1,L2,pole)
 local base1=multiply(clav_q,cal.arm1_in_clav)
 local cx,cy,cz=rotate(base1,cal.v1.X,cal.v1.Y,cal.v1.Z)
 local dx,dy,dz=unit(elbow.X-S.X,elbow.Y-S.Y,elbow.Z-S.Z)
 if not dx then return nil end
 local q1=multiply(arc(cx,cy,cz,dx,dy,dz),base1)
 local base2=multiply(q1,cal.arm2_in_arm1)
 cx,cy,cz=rotate(base2,cal.v2.X,cal.v2.Y,cal.v2.Z)
 dx,dy,dz=unit(wrist.X-elbow.X,wrist.Y-elbow.Y,wrist.Z-elbow.Z)
 if not dx then return nil end
 local q2=multiply(arc(cx,cy,cz,dx,dy,dz),base2)
 -- The forearm rolls with the wrist so the sleeve end follows the hand. The
 -- skeleton has no twist bones, so the whole forearm takes a share of it.
 local roll=0
 local back=nil
 -- V204: flowing wrists (see the header). The sleeve's turn is the measured
 -- turn of the VR hand against the hand this forearm would carry at rest.
 local real_hand=nil
 -- V205: for another player the real hand is given (their hand turned to their
 -- controller): their sleeve turns with it the same way, so the wrist of the
 -- hand you see on them is not wrung either.
 if options.flow and cal.hand_in_arm2 then
  real_hand=options.real_hand
  if not real_hand and hand and hand.f and hand.l then
   real_hand=M.hand_from_frame(cal,hand.f,hand.l)
   local turn=(tonumber(options.flow_turn) or M.FLOW_TURN)*(options.side or 1)*M.FLOW_TURN_SIGN
   if real_hand and turn~=0 and cal.hand_len then
    real_hand=multiply(real_hand,axis_angle(cal.hand_len.X,cal.hand_len.Y,cal.hand_len.Z,turn))
   end
  end
 end
 if real_hand then
  local raw=M.twist_about(multiply(q2,cal.hand_in_arm2),real_hand,dx,dy,dz)
  -- followed without jumping when the hand passes half a turn
  local u=state.flow_u or raw
  u=u+((raw-u+180)%360-180)
  if u>250 then u=u-360 elseif u<-250 then u=u+360 end
  state.flow_u=u
  roll=clamp(u,-M.FLOW_MAX,M.FLOW_MAX)*clamp(tonumber(options.twist) or 1,0,1)
  state.roll_seen=raw
  local r=math.rad(raw)
  state.want_sin=(state.want_sin or 0)+math.sin(r);state.want_cos=(state.want_cos or 0)+math.cos(r);state.want_n=(state.want_n or 0)+1
 elseif hand and hand.f and hand.l then
  -- V97: the back of the VR hand itself (fingers x little-finger side,
  -- mirrored for the left hand).
  local f,l=hand.f,hand.l
  local bx,by,bz=f.Y*l.Z-f.Z*l.Y,f.Z*l.X-f.X*l.Z,f.X*l.Y-f.Y*l.X
  back={bx*side,by*side,bz*side}
 elseif controller then
  -- Back of the hand: the controller's right for a right hand, left for a left.
  back={rotate(controller,0,side,0)}
 end
 if not real_hand and back and cal.top and (tonumber(options.twist) or 0)>0 then
  local tx,ty,tz=rotate(q2,cal.top.X,cal.top.Y,cal.top.Z)
  local ax,ay,az=across(tx,ty,tz,dx,dy,dz)
  local hx,hy,hz=back[1],back[2],back[3]
  local bx,by,bz=across(hx,hy,hz,dx,dy,dz,0.25)
  if ax and bx then
   local raw=signed_angle(ax,ay,az,bx,by,bz,dx,dy,dz)
   -- V142: the resting turn is learned (the V138 log: the wanted roll sat at
   -- -92 right / +79 left all session, so the sleeve could only follow the
   -- wrist turned a quarter round, and the slider had been turned down to
   -- 0.07: the cuff stayed still while the hand turned = a "broken" wrist).
   -- The usual hand roll over the first ~15 s of solving is the rest; after
   -- that it is fixed for the session.
   local offset=tonumber(options.twist_offset) or 0
   if options.auto then
    local n=state.learn_n or 0
    if n<M.LEARN_FRAMES then
     local r=math.rad(raw)
     state.learn_s=(state.learn_s or 0)+math.sin(r);state.learn_c=(state.learn_c or 0)+math.cos(r);state.learn_n=n+1
     state.auto_off=-math.deg((math.atan2 or math.atan)(state.learn_s,state.learn_c))
    end
    if (state.learn_n or 0)>=M.LEARN_MIN then offset=offset+(state.auto_off or 0) else offset=nil end
   end
   local wanted=offset and raw+offset or 0
   wanted=(wanted+180)%360-180
   roll=clamp(wanted,-M.SLEEVE_TWIST_MAX,M.SLEEVE_TWIST_MAX)*options.twist
   state.roll_seen=raw
   -- For the log: where the wanted roll usually sits (a steady bias means the
   -- resting turn is off for that arm).
   local r=math.rad(wanted)
   state.want_sin=(state.want_sin or 0)+math.sin(r);state.want_cos=(state.want_cos or 0)+math.cos(r);state.want_n=(state.want_n or 0)+1
  else roll=state.roll or 0 end
 end
 state.roll=(state.roll or roll)+(roll-(state.roll or roll))*M.SMOOTH
 if math.abs(state.roll)>0.01 then q2=multiply(axis_angle(dx,dy,dz,state.roll),q2) end
 if not finite(S.X,S.Y,S.Z,elbow.X,elbow.Y,elbow.Z,q1.X,q1.Y,q1.Z,q1.W,q2.X,q2.Y,q2.Z,q2.W,factor) then return nil end
 return {p=S,q=q1,scale=M.length_scale(cal.axis1,factor)},{p=elbow,q=q2,scale=M.length_scale(cal.axis2,factor)},short,
  {p=wrist,q=q2,real=real_hand},factor
end
-- names: lower-case bone names in skeleton order; arm1: index of an upper arm.
-- The game's chain is r_clav,r_arm1,r_arm2,r_hand (and l_...), in that order.
function M.chain(names,arm1)
 local clav,arm2,hand=names[arm1-1],names[arm1+1],names[arm1+2]
 if not clav or not arm2 or not hand then return nil end
 local n=names[arm1]
 local side=(n:sub(1,2)=='r_' or n:sub(-2)=='_r') and 1 or ((n:sub(1,2)=='l_' or n:sub(-2)=='_l') and -1 or nil)
 if not side then return nil end
 return {clav=clav,arm1=n,arm2=arm2,hand=hand,side=side}
end
function M.new(d)
 local log,valid,s=d.log,d.valid,d.settings
 -- V185: another player's arms use the same solve on their own parts (d.parts,
 -- with the bare body 'Mesh' for the hands) and keep the hand (d.other_player)
 local PARTS=d.parts or M.PARTS
 local ONE={X=1,Y=1,Z=1}
 s.arms=s.arms==true
 local function number(key,default,low,high) s[key]=math.max(low,math.min(high,tonumber(s[key]) or default)) end
 number('arm_length',1.2,0.9,1.6)          -- the character's arms are short for a VR player
 number('elbow_wrist',0.35,0,1)            -- controller roll -> elbow
 number('sleeve_twist',0.7,0,1)            -- controller roll -> forearm roll
 number('sleeve_twist_offset',0,-180,180)  -- if the sleeve sits turned at rest
 -- V142: the sleeve learns its resting turn and then follows the wrist (fixes the bent / broken wrist look)
 if s.sleeve_auto==nil then s.sleeve_auto=true end
 number('sleeve_auto_amount',0.85,0,1)
 -- V183: how wide the wrist stays where the sleeve meets the VR hand (1 = flush)
 number('wrist_width',1,0,1.3)
 local self={twins={},ready={},cal=nil,chains=nil,neck=nil,faults=0,faulted=false,frames=0,solves=0,stretched=0,
  created=0,destroyed=0,status='Off',report=0,calibration_tries=0,state={[1]={},[-1]={}},material_refreshes=0}
 local function fault(where,err)
  self.faults=self.faults+1
  log('BODY ARMS error in '..where..' ('..self.faults..'/'..M.MAX_FAULTS..'): '..tostring(err))
  if self.faults>=M.MAX_FAULTS then
   self.faulted=true;self.status='Paused after errors - see log'
   log('BODY ARMS paused for this session after repeated errors; the body is shown without arms')
  end
 end
 local function drop(prop,why)
  local t=self.twins[prop]
  if not t then return end
  self.twins[prop]=nil;self.ready[prop]=nil
  -- Only destroy what is provably the object we made: after a level change a
  -- freed address can belong to something else that still looks valid (V92).
  if valid(t.component) and t.identity~=nil and d.identity(t.component)==t.identity then pcall(d.destroy,t.component) end
  self.destroyed=self.destroyed+1
  log('BODY ARMS twin removed | part='..prop..' | reason='..tostring(why))
 end
 local function drop_all(why)
  for _,prop in ipairs(PARTS) do drop(prop,why) end
  self.ready={}
 end
 -- Bone lengths and rest directions, read once from a twin still in its
 -- reference pose (before any animated pose is copied into it).
 local function calibrate(twin,names)
  local arms=d.arm_bones(names)
  local chains,cal={},{}
  for _,index in ipairs(arms) do
   local chain=M.chain(names,index)
   if chain then
    local cs={side=chain.side}
    for _,k in ipairs({'clav','arm1','arm2','hand'}) do cs[k]=d.bone_component(twin,chain[k]) end
    -- V183: the fingers (shrunk away instead of the whole hand) and the middle one's root
    chain.fingers=M.finger_roots(names,chain.hand)
    for _,f in ipairs(chain.fingers) do
     local fl=tostring(f):lower()
     if fl:find('middle',1,true) then pcall(function() cs.finger=d.bone_component(twin,f) end) end
     if fl:find('index',1,true) then pcall(function() cs.index=d.bone_component(twin,f) end) end
     if fl:find('pinky',1,true) or fl:find('little',1,true) then pcall(function() cs.pinky=d.bone_component(twin,f) end) end
    end
    local c,why=M.calibrate(cs)
    if not c then return nil,chain.arm1..': '..tostring(why) end
    chains[#chains+1]=chain;cal[chain.arm1]=c
   end
  end
  if #chains~=2 or chains[1].side==chains[2].side then return nil,'need exactly one right and one left arm chain' end
  return chains,cal
 end
 -- About twice a second. parts: {{prop=,component=,asset=},...} that are worn.
 -- Returns the set of parts whose twin is showing (their originals stay hidden).
 function self:sync(root,parts)
  if not s.arms or self.faulted or not valid(root) then
   if next(self.twins)~=nil then drop_all(self.faulted and 'paused' or 'switched off') end
   if not self.faulted then self.status='Off' end
   return self.ready
  end
  local wanted={}
  for _,part in ipairs(parts) do wanted[part.prop]=part end
  for _,prop in ipairs(PARTS) do
   local part,t=wanted[prop],self.twins[prop]
   if t and (not part or t.asset~=part.asset or t.root~=d.key(root) or not valid(t.component)) then
    drop(prop,not part and 'no longer worn' or 'mesh or body changed');t=nil
   end
   if part and not t then
    -- Created hidden and in its reference pose; shown once calibrated.
    local ok,twin=pcall(d.create_twin,part.component,root)
    if not ok or not valid(twin) then
     fault('twin for '..prop,ok and 'not created' or twin)
    else
     self.created=self.created+1
     t={component=twin,asset=part.asset,root=d.key(root),shown=false,identity=d.identity(twin)}
     if d.other_player then
      -- V186: which bones this part has (hair has no arms), its first bone
      -- (the whole body turns on it) and its head bone
      pcall(function()
       local names=d.bone_names(twin) or {}
       t.bones={};for _,n in ipairs(names) do t.bones[n]=true end
       t.root_bone=names[1]
       t.head_bone=d.head_bone and d.head_bone(names) or nil
      end)
     end
     self.twins[prop]=t
    end
   end
   if t and not self.cal then
    local names=nil
    local done,chains,cal=pcall(function()
     names=d.bone_names(t.component) or {}
     return calibrate(t.component,names)
    end)
    if done and chains then
     self.chains,self.cal=chains,cal
     self.neck=d.neck_bone(names)
     self.chest=d.chest_bone and d.chest_bone(names) or nil
     if self.chest==self.neck then self.chest=nil end
     for _,chain in ipairs(chains) do
      local c=cal[chain.arm1]
      log(string.format('BODY ARMS calibrated | %s -> %s -> %s | upper=%.1f cm | forearm=%.1f cm | shoulder_from_%s=(%.1f,%.1f,%.1f) | length_axes=%s/%s | forearm_top=(%.2f,%.2f,%.2f) | neck=%s',
       chain.arm1,chain.arm2,chain.hand,c.L1,c.L2,chain.clav,c.shoulder.X,c.shoulder.Y,c.shoulder.Z,tostring(c.axis1),tostring(c.axis2),c.top.X,c.top.Y,c.top.Z,tostring(self.neck)..' (closes onto '..tostring(self.chest)..')')
       ..' | hand_follows_controller='..tostring(c.hand_len~=nil)..' | hand_axis='..tostring(c.hand_axis)..' | hand_turn_kept='..tostring(c.hand_in_arm2~=nil)..' | fingers='..table.concat(chain.fingers or {},','))
     end
    else
     -- The twin may not have its skeleton ready on the first pass; try again.
     self.calibration_tries=self.calibration_tries+1
     if self.calibration_tries==1 or self.calibration_tries==6 then
      log('BODY ARMS calibration attempt '..self.calibration_tries..' failed on '..prop..': '..tostring(done and cal or chains))
     end
     if self.calibration_tries>=6 then
      self.faulted=true;self.status='No usable arm bones - see log'
      log('BODY ARMS paused for this session: the arm bones could not be measured; the body is shown without arms')
      drop_all('calibration failed');return self.ready
     end
    end
   end
   if t and self.cal and not t.shown then
    local ok,err=pcall(function() d.copy_pose(t.component,root);d.show(t.component) end)
    if ok then
     t.shown=true
     log('BODY ARMS twin ready | part='..prop..' | asset='..tostring(part.asset))
     t.hands_only=not d.other_player and d.hand_sections~=nil and M.hands_only(part.asset)
    else fault('showing the twin for '..prop,err);drop(prop,'could not be shown') end
   end
   t=self.twins[prop]
   -- V284: clean wrists - the body's own hand is switched off as a section (see the header)
   if t and t.shown and t.hands_only then
    local want=s.clean_wrist~=false
    if (t.hands_hidden==true)~=want and not t.hands_failed then
     local ok,done=pcall(d.hand_sections,t.component,not want,M.HAND_SECTIONS)
     if ok and done then
      t.hands_hidden=want
      log('BODY ARMS clean wrist '..(want and 'on' or 'off')..' | part='..prop..' | sections '..(want and 'hidden' or 'shown')..': '..tostring(done))
     else
      t.hands_failed=true;t.hands_hidden=false
      log('BODY ARMS clean wrist not possible on '..prop..' (the older wrist is used) | '..tostring(done))
     end
    end
   end
   -- The game can swap a part's materials after the copy was taken (skin and
   -- clothing instances are applied late); keep the twin's the same.
   if t and t.shown and part and d.materials_key then
    local ok,now=pcall(d.materials_key,part.component)
    if ok and now~=nil and now~=t.materials then
     if t.materials~=nil then
      self.material_refreshes=self.material_refreshes+1
      if self.material_refreshes<=10 then log('BODY ARMS materials refreshed from the game | part='..prop) end
      pcall(d.copy_materials,part.component,t.component)
     end
     t.materials=now
    end
   end
   self.ready[prop]=(t~=nil and t.shown==true) or nil
  end
  local count=0
  for _ in pairs(self.ready) do count=count+1 end
  self.status=count>0 and ('Arms on '..count..' part(s)') or 'Waiting for a worn upper-body part'
  return self.ready
 end
 function self:active() return next(self.ready)~=nil end
 -- Every frame, before the game ticks. leader: the body's animated root part.
 function self:frame(leader,body_yaw)
  if self.faulted or not self.cal or next(self.ready)==nil or not valid(leader) then return end
  local ok,err=pcall(function()
   local yaw=math.rad(tonumber(body_yaw) or 0)
   local fx,fy,rx,ry=math.cos(yaw),math.sin(yaw),-math.sin(yaw),math.cos(yaw)
   local twist=s.sleeve_auto~=false and s.sleeve_auto_amount or s.sleeve_twist
   local use_controller=s.elbow_wrist>0 or twist>0 or d.other_player==true
   local targets,controllers,hands={},{},{}
   -- V346: left-handed play swaps which controller each VR hand is on; the body's own arm
   -- on each side still reaches for the hand that is really there (not for other players'
   -- bodies: their side is theirs).
   local swap=d.other_player~=true and require('libs/abiotic_handedness').left==true
   for _,chain in ipairs(self.chains) do
    local from=swap and -chain.side or chain.side
    targets[chain.side]=d.wrist(from)
    if use_controller and d.hand_frame then
     local ok_hand,frame=pcall(d.hand_frame,from)
     if ok_hand and frame then hands[chain.side]=frame;self.hand_led=(self.hand_led or 0)+1
     else self.hand_missing=(self.hand_missing or 0)+1 end
    end
    if use_controller then
     local q=d.controller_rotation(from)
     controllers[chain.side]=q
     if q then
      -- For the log: is the controller's +Z really its top, +Y its right?
      local state=self.state[chain.side]
      local _,_,top_z=rotate(q,0,0,1)
      local sx,sy=rotate(q,0,1,0)
      state.axis_n=(state.axis_n or 0)+1
      state.top_up=(state.top_up or 0)+top_z
      state.right_right=(state.right_right or 0)+(sx*rx+sy*ry)
     end
    end
   end
   local solved=nil
   -- V293 (trial, another player): one part with arms and a head is posed; every part whose
   -- bones it also has follows it (leader pose) and costs nothing more than its place.
   if d.other_player and d.follow then
    local want=d.follow_on and d.follow_on()==true
    local sig=tostring(want)
    for _,prop in ipairs(PARTS) do
     local t=self.ready[prop] and self.twins[prop]
     if t and valid(t.component) then sig=sig..'|'..prop..':'..tostring(t.identity) end
    end
    if sig~=self.follow_sig then
     self.follow_sig=sig
     for _,prop in ipairs(PARTS) do
      local t=self.twins[prop]
      if t and t.led and valid(t.component) then pcall(d.follow,t.component,nil) end
      if t then t.led=nil end
     end
     local lead=nil
     if want then
      for _,prop in ipairs(PARTS) do
       local t=self.ready[prop] and self.twins[prop]
       if t and valid(t.component) and t.bones and t.head_bone and t.bones[self.chains[1].arm1]==true then lead=t;break end
      end
     end
     local n=0
     if lead then
      for _,prop in ipairs(PARTS) do
       local t=self.ready[prop] and self.twins[prop]
       if t and t~=lead and valid(t.component) and t.bones then
        local inside=true
        for name in pairs(t.bones) do if not lead.bones[name] then inside=false;break end end
        if inside and d.follow(t.component,lead.component)==true then t.led=true;n=n+1 end
       end
      end
     end
     log(string.format('BODY ARMS parts following one posed part: %d (trial %s)',n,want and 'on' or 'off'))
    end
   end
   for _,prop in ipairs(PARTS) do
    local t=self.ready[prop] and self.twins[prop]
    if t and valid(t.component) and t.led then
     -- follows the posed part's bones: only its place and turn are set
     if d.hold_yaw then d.hold_yaw(t.component) end
    elseif t and valid(t.component) then
     local twin=t.component
     d.copy_pose(twin,leader)
     -- V186 (another player): their whole body is turned to face the way
     -- they really face (the game turns it to where the right hand aims),
     -- before the arms are solved from the turned collar bones.
     -- V289: when the copy's own turn is held in the world (hold_yaw), the body is not turned
     -- bone by bone any more: that turn was worked out from where the game had their character
     -- BEFORE this frame's network update, so it was a frame late whenever the character turned.
     local held,placed=false,false
     if d.other_player and d.hold_yaw~=nil then held,placed=d.hold_yaw(twin);held=held==true;placed=placed==true end
     local turn=(not held) and d.other_player and d.body_turn and d.body_turn() or nil
     -- V193: and it is slid sideways so it stands under their headset (the
     -- hands are placed in the world; a body left behind put the elbows in it)
     -- V293: not bone by bone when the part's place was set in the world (placed)
     local shift=(not placed) and d.other_player and d.body_shift and d.body_shift() or nil
     if (turn or shift) and t.root_bone then
      local b=d.bone_world(twin,t.root_bone)
      if b then
       local p=b.p
       if shift then p={X=p.X+shift.X,Y=p.Y+shift.Y,Z=p.Z} end
       d.set_bone_world(twin,t.root_bone,p,turn and multiply(turn,b.q) or b.q,d.bone_scale3 and d.bone_scale3(twin,t.root_bone) or ONE)
      end
     end
     local has_arms=not t.bones or t.bones[self.chains[1].arm1]==true
     if not solved and has_arms then
      -- Same skeleton and same attachment for every twin: solve once.
      solved={}
      for _,chain in ipairs(self.chains) do
       local target=targets[chain.side]
       local clav=d.bone_world(twin,chain.clav)
       if target and clav then
        -- Elbows hang down, a little outwards and behind.
        -- V193 (another player): their arms are short third-person ones on a
        -- narrow body, so the elbows are held well out to the side instead.
        local po,pb,pd=0.35,0.5,-1
        if d.other_player then po,pb,pd=M.OTHER_POLE[1],M.OTHER_POLE[2],M.OTHER_POLE[3] end
        local pole={X=rx*po*chain.side-fx*pb,Y=ry*po*chain.side-fy*pb,Z=pd}
        local state=self.state[chain.side]
        local upper,fore,short,hand,factor=M.pose(self.cal[chain.arm1],clav.p,clav.q,target,pole,
         {length=s.arm_length,stretch=M.STRETCH,side=chain.side,controller=controllers[chain.side],hand=hands[chain.side],
          elbow=s.elbow_wrist,twist=twist,twist_offset=s.sleeve_twist_offset,auto=s.sleeve_auto~=false,state=state,
          flow=s.flow_wrist~=false,flow_turn=s.flow_turn,
          real_hand=d.other_player and s.hand_turns~=false and s.flow_wrist~=false
           and M.hand_from_controller(self.cal[chain.arm1],controllers[chain.side],s.hand_tilt,(s.hand_roll or 0)*chain.side) or nil})
        if upper then
         solved[#solved+1]={chain=chain,upper=upper,fore=fore,hand=hand}
         self.solves=self.solves+1
         if short and short>0.5 then self.stretched=self.stretched+1 end
         -- A few samples per session, so a run can be checked from the log.
         if self.frames==120 or self.frames==1200 or self.frames==6000 then
          log(string.format('BODY ARMS sample | %s | shoulder_to_wrist_cm=%.0f | arm_cm=%.0f (x%.2f) | short_by_cm=%.1f | elbow_steer_deg=%.0f | sleeve_roll_deg=%.0f (wanted %.0f) | controller=%s | elbow_below_shoulder_cm=%.0f',
           chain.arm1,math.sqrt((target.X-upper.p.X)^2+(target.Y-upper.p.Y)^2+(target.Z-upper.p.Z)^2),
           (self.cal[chain.arm1].L1+self.cal[chain.arm1].L2)*factor,factor,math.max(0,short or 0),state.steer or 0,state.roll or 0,state.roll_seen or 0,
           tostring(controllers[chain.side]~=nil),upper.p.Z-fore.p.Z))
         end
        end
       end
      end
     end
     for _,a in ipairs(has_arms and solved or {}) do
      d.set_bone_world(twin,a.chain.arm1,a.upper.p,a.upper.q,a.upper.scale)
      d.set_bone_world(twin,a.chain.arm2,a.fore.p,a.fore.q,a.fore.scale)
      -- The VR hand is the hand. V183: the twin's own is flattened into the
      -- wrist (not shrunk to a point, which pinched the cuff) and its fingers
      -- are shrunk away at their roots.
      if d.other_player then
       -- V185: another player's own hand stays, turned to their controller
       -- (or, if its directions could not be measured, in line with the forearm)
       local c=self.cal[a.chain.arm1]
       local q=(s.hand_turns~=false and M.hand_from_controller(c,controllers[a.chain.side],s.hand_tilt,(s.hand_roll or 0)*a.chain.side))
        or (c.hand_in_arm2 and multiply(a.hand.q,c.hand_in_arm2)) or a.hand.q
       -- V308: unless a hand with fingers is shown on their wrist (hand poses); then theirs is shrunk away
       d.set_bone_world(twin,a.chain.hand,a.hand.p,q,(d.hand_hidden and d.hand_hidden(a.chain.side)==true) and M.TINY or ONE)
       -- V310: where their wrist really ended up (the hand with fingers is put exactly there)
       if d.hand_at then d.hand_at(a.chain.side,a.hand.p) end
      elseif t.hands_hidden then
       -- V284: full size, turned as the VR hand is (or resting on the forearm): the cuff is not pulled
       local c=self.cal[a.chain.arm1]
       d.set_bone_world(twin,a.chain.hand,a.hand.p,a.hand.real or (c.hand_in_arm2 and multiply(a.hand.q,c.hand_in_arm2)) or a.hand.q,ONE)
       self.clean=(self.clean or 0)+1
      else
      local hp=M.hand_pose(self.cal[a.chain.arm1],a.hand.q,a.hand.p,s.wrist_width,a.hand.real,(s.clean_wrist~=false and prop~='TorsoMesh') and a.fore.p or nil)
      if a.hand.real then self.flowing=(self.flowing or 0)+1 end
      d.set_bone_world(twin,a.chain.hand,hp.p,hp.q,hp.scale)
      if hp.scale~=M.TINY and a.chain.fingers then
       for _,f in ipairs(a.chain.fingers) do d.set_bone_scale(twin,f,0.001) end
      end
      end
     end
     -- V186 (another player): their head follows their headset
     local look=d.other_player and d.head_turn and t.head_bone and d.head_turn() or nil
     if look then
      local b=d.bone_world(twin,t.head_bone)
      if b then
       -- V293: the head bone's size is read once (it was read every frame, one more walk of the skeleton)
       if not t.head_scale then t.head_scale=d.bone_scale3 and d.bone_scale3(twin,t.head_bone) or ONE end
       d.set_bone_world(twin,t.head_bone,b.p,multiply(look,b.q),t.head_scale)
      end
     end
     if M.HOODED[prop] and self.neck and not d.other_player then
      local chest=self.chest and d.bone_world(twin,self.chest) or nil
      if chest then d.set_bone_world(twin,self.neck,chest.p,chest.q,M.TINY)
      else d.set_bone_scale(twin,self.neck,0.001) end
     end
    end
   end
   self.frames=self.frames+1
  end)
  if not ok then fault('frame',err) end
 end
 function self:report_line()
  local function usual(state)
   if not state.want_n or state.want_n==0 then return '-' end
   local mean=math.deg((math.atan2 or math.atan)(state.want_sin,state.want_cos))
   state.want_sin,state.want_cos,state.want_n=0,0,0
   return string.format('%.0f',mean)
  end
  local function axes(state)
   if not state.axis_n or state.axis_n==0 then return '-' end
   local text=string.format('%.2f/%.2f',state.top_up/state.axis_n,state.right_right/state.axis_n)
   state.axis_n,state.top_up,state.right_right=0,0,0
   return text
  end
  return string.format('BODY ARMS | on=%s | twins=%d created / %d removed | frames=%d | arm_solves=%d | out_of_reach=%d | arm_length=%.2f | elbow_wrist=%.2f | sleeve_twist=%.2f (offset %.0f) | sleeve_auto=%s learned_rest right=%s left=%s | usual_wanted_roll_right=%s left=%s | controller_top_up/right_right right=%s left=%s | material_refreshes=%d | faults=%d | status=%s | flowing_wrists=%s (%d hand frames)',
   tostring(s.arms and not self.faulted),self.created,self.destroyed,self.frames,self.solves,self.stretched,s.arm_length,s.elbow_wrist,s.sleeve_twist,s.sleeve_twist_offset,tostring(s.sleeve_auto~=false),self.state[1].auto_off and string.format('%.0f',self.state[1].auto_off) or '-',self.state[-1].auto_off and string.format('%.0f',self.state[-1].auto_off) or '-',usual(self.state[1]),usual(self.state[-1]),axes(self.state[1]),axes(self.state[-1]),self.material_refreshes,self.faults,self.status,tostring(s.flow_wrist~=false),self.flowing or 0)
 end
 function self:shutdown() drop_all('shutdown') end
 -- The level is about to change: forget every twin without touching it.
 function self:forget()
  self.twins={};self.ready={}
  if not self.faulted then self.status='Off' end
 end
 return self
end
return M
