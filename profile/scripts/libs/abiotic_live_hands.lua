-- V119: the VR hands play the game's own hand animations.
-- The game animates its (hidden) first-person arms for reloads, using items,
-- punching / swinging, firing and the wristwatch. While it does, each finger
-- joint of those arms is copied onto the VR hand, joint by joint, relative to
-- its parent bone. Only fingers: the hand itself stays on the controller.
-- It blends in and out, and when the game stops animating the fingers go back
-- to exactly how they were (the normal grip for the held item).
--   RIGHT hand: whenever the game plays an arm animation (montage), plus the
--               reload / use / punch flags.
--   LEFT hand:  reload, using an item and the wristwatch only, and never while
--               it holds a gun's foregrip (two-handed).
-- Pure logic; UE access is handed in (see M.new).
local M={}

M.BLEND_IN=0.12   -- s
M.BLEND_OUT=0.20  -- s
M.HOLD=0.15       -- s an animation must have stopped before blending out
M.RATE=1/45       -- s between pose copies (cost control)

local function wrap(a) return (a+180)%360-180 end
function M.blend_angle(a,b,t) a=tonumber(a) or 0;b=tonumber(b) or 0;return a+wrap(b-a)*t end
function M.blend(a,b,t)
 return {Pitch=M.blend_angle(a.Pitch,b.Pitch,t),Yaw=M.blend_angle(a.Yaw,b.Yaw,t),Roll=M.blend_angle(a.Roll,b.Roll,t)}
end

-- Which hands should follow the game right now.
-- st: {montage, reloading, used, punched, watch, support_left, menu, held, key}
function M.wanted(st)
 if not st or st.menu then return false,false end
 local right=st.held and (st.montage or st.reloading or st.used or st.punched) or false
 local left=(st.reloading or st.used or st.watch) and not st.support_left or false
 return right==true,left==true
end

-- d: {now(), log(msg), state() -> st, enabled() -> bool, busy_right() -> bool (core is posing the grip),
--     hand(side) -> component|nil, bones(hand, side) -> {{bone=,name=,parent=},...}|nil,
--     game_local(bone, parent) -> rot|nil   (game arms, joint-local),
--     vr_local(hand, bone, parent) -> rot|nil,
--     write(hand, bone, parent, rot) -> bool,
--     before_capture(side)  optional: called just before "how the fingers were" is read (V324:
--                           the trigger finger lets go first, so a pulled finger is not kept)}
-- self.wrote_right is set whenever the RIGHT hand's fingers were written here (V324: the
-- trigger finger then pulls again on top of what was written).
function M.new(d)
 local self={sides={},copies=0,writes=0,failures=0,starts=0,logged=0,last=-1}

 local function side_state(side)
  local s=self.sides[side]
  if not s then s={side=side,weight=0,active=false,rest=nil,hand=nil,bones=nil,off_since=nil};self.sides[side]=s end
  return s
 end

 local function capture_rest(s)
  local rest={}
  for _,e in ipairs(s.bones) do
   local r=d.vr_local(s.hand,e.bone,e.parent)
   if r then rest[e.name]={Pitch=r.Pitch,Yaw=r.Yaw,Roll=r.Roll} end
  end
  return rest
 end

 local function apply(s,w)
  local n=0
  for _,e in ipairs(s.bones) do
   local base=s.rest[e.name]
   local game=d.game_local(e.bone,e.parent)
   if base and game then
    -- V322: how far the game's animation turns this joint from the grip (reported when it ends)
    local turn=math.abs(wrap(game.Pitch-base.Pitch))+math.abs(wrap(game.Yaw-base.Yaw))+math.abs(wrap(game.Roll-base.Roll))
    if turn>(s.moved or 0) then s.moved=turn end
    if d.write(s.hand,e.bone,e.parent,w>=0.999 and game or M.blend(base,game,w)) then n=n+1 end
   end
  end
  self.writes=self.writes+n
  return n
 end

 local function put_back(s)
  if s.rest and s.hand then
   for _,e in ipairs(s.bones or {}) do
    local base=s.rest[e.name]
    if base then pcall(d.write,s.hand,e.bone,e.parent,base) end
   end
   if s.side=='right' then self.wrote_right=true end
  end
  s.active,s.weight,s.rest,s.off_since=false,0,nil,nil
 end

 local function step(side,want,dt,now,key)
  local s=side_state(side)
  -- The held item changed while copying: the saved grip belongs to the old
  -- item, so it is dropped (the core poses the new item's grip itself).
  if s.active and s.key~=key then s.active,s.weight,s.rest,s.off_since=false,0,nil,nil end
  if want and not s.active then
   local hand=d.hand(side)
   if not hand then return end
   local bones=d.bones(hand,side)
   if not bones or #bones<5 then
    self.failures=self.failures+1
    if self.failures<=3 then d.log('LIVE HANDS: no finger bones on the '..side..' hand') end
    return
   end
   s.hand,s.bones=hand,bones
   if d.before_capture then pcall(d.before_capture,side) end
   s.rest=capture_rest(s)
   s.active,s.weight,s.off_since,s.key=true,0,nil,key
   s.moved,s.t0=0,now
   self.starts=self.starts+1
   if self.logged<12 then self.logged=self.logged+1;d.log('LIVE HANDS: '..side..' hand follows the game animation | fingers='..#bones) end
  end
  if not s.active then return end
  if want then s.off_since=nil
  else s.off_since=s.off_since or now end
  local leaving=s.off_since and now-s.off_since>=M.HOLD
  if leaving then s.weight=s.weight-dt/M.BLEND_OUT else s.weight=math.min(1,s.weight+dt/M.BLEND_IN) end
  if s.weight<=0 then
   self.ends=(self.ends or 0)+1
   if self.ends<=80 then
    d.log(string.format('LIVE HANDS end | %s hand | %s | lasted %.2f s | most a finger joint turned from the grip: %.0f deg',
     side,tostring(s.key or 'none'):match('([^/.]+)$') or 'none',now-(s.t0 or now),s.moved or 0))
   end
   put_back(s);return
  end
  local ok,n=pcall(apply,s,s.weight)
  if ok and n>0 and side=='right' then self.wrote_right=true end
  if not ok or n==0 then
   self.failures=self.failures+1
   if self.failures<=3 then d.log('LIVE HANDS: copy failed on the '..side..' hand: '..tostring(n)) end
   put_back(s)
  end
 end

 function self:frame()
  local now=d.now()
  if now-self.last<M.RATE then return end
  local dt=self.last<0 and M.RATE or math.min(0.1,now-self.last)
  self.last=now
  local on=d.enabled()
  local st=on and d.state() or nil
  local r,l=M.wanted(st)
  if r and d.busy_right and d.busy_right() then r=false end
  local key=st and st.key
  step('right',r,dt,now,key)
  step('left',l,dt,now,key)
  if (self.sides.right and self.sides.right.active) or (self.sides.left and self.sides.left.active) then self.copies=self.copies+1 end
 end

 function self:stop()
  for _,s in pairs(self.sides) do put_back(s) end
 end

 function self:report_line()
  return string.format('LIVE HANDS | starts=%d | copies=%d | bone_writes=%d | failures=%d',self.starts,self.copies,self.writes,self.failures)
 end

 return self
end

return M
