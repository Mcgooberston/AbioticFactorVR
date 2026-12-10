-- V164: reload by flicking the gun open, like the real thing. Pure logic.
--   revolver (magnum / revolver): snap the gun ~90 degrees inward (rolled to the
--     left) to swing the cylinder out; grab rounds over your left shoulder, bring
--     them to the gun, snap the gun back upright to close it -> the game reloads.
--   breach (scrapshot, scrapshot FL, pipe pistol, pipe guns, lode pistol): snap
--     the gun forward (muzzle down) to break it open; grab a shell over your left
--     shoulder, bring it to the gun, snap the muzzle back up -> the game reloads.
-- Vectors are room space (metres, y up); fwd/up are the right controller's.
local M={}

M.KINDS={
 {kind='revolver',tokens={'revolver','magnum'}},
 {kind='breach',tokens={'scrapshot','shotgun_makeshift','makeshift','scrap','pipe','lodepistol','lode_pistol','pistol_lode','lodestone_pistol','lode','antique','doublebarrel','double_barrel','boomstick'}},
}
M.NEVER={'crossbow','bow','launcher','rifle'}
function M.kind(asset)
 local l=string.lower(tostring(asset or ''))
 for _,n in ipairs(M.NEVER) do if l:find(n,1,true) and not l:find('pipe',1,true) then return nil end end
 for _,k in ipairs(M.KINDS) do
  for _,t in ipairs(k.tokens) do if l:find(t,1,true) then return k.kind end end
 end
 return nil
end

M.WINDOW=0.30      -- seconds a flick may take
M.OPEN_DEG=50      -- how far it must turn
M.LOAD_CM=22       -- left palm this close to the gun puts the rounds in (V167: was 16)
M.BREACH_DEG=40    -- V167: break-open guns (was 32: "a little too easy")
M.THRUST_M=0.15    -- V167: ...or a quick push of the gun forward (was 11 cm)
M.ROLL_DEG=44      -- the revolver's inward snap. V164: 50 ("way too hard"); V167: 35; V337: 44 ("too easy to tilt and open")
M.ROLL_WINDOW=0.32 -- V337: 0.40 -> 0.32 s: it has to be a snap, not a slow tilt while aiming
M.ROLL_SIDE=0.55   -- V337: and it has to END well over on its side (was 0.42 = 25 degrees; now 33)

local function dot(a,b) return a.x*b.x+a.y*b.y+a.z*b.z end
local function cross(a,b) return {x=a.y*b.z-a.z*b.y,y=a.z*b.x-a.x*b.z,z=a.x*b.y-a.y*b.x} end
local function angle(a,b) local d=math.max(-1,math.min(1,dot(a,b)));return math.deg(math.acos(d)) end
M.dot,M.cross,M.angle=dot,cross,angle

-- d: {now(), reload() -> method, can_reload() -> bool|nil, haptic(kind), log(msg),
--     opened(kind), closed(kind)}
function M.new(d)
 local self={state='closed',kind=nil,hist={},opens=0,loads=0,closes=0}
 function self:reset(why)
  if self.state~='closed' then pcall(d.closed,self.kind) end
  self.state='closed';self.hist={};self.holding=false
  if why then d.log('FLICK RELOAD reset | '..tostring(why)) end
 end
 function self:set_kind(kind)
  if kind~=self.kind then self:reset(self.kind and 'gun changed' or nil);self.kind=kind end
 end
 -- did the gun make the flick for `want` within the window? (compared with its pose then)
 function self:flick(want,t)
  for i=#self.hist,1,-1 do
   local h=self.hist[i]
   local win=(want=='roll_in' or want=='roll_out') and M.ROLL_WINDOW or M.WINDOW
   if t-h.t>win then break end
   local c=self.cur
   if want=='roll_in' or want=='roll_out' then
    -- the gun's up turned towards its own left (in) or back towards its right (out),
    -- spinning around the barrel
    local right=cross(h.fwd,h.up)
    local side=dot(c.up,right)
    if angle(h.up,c.up)>=M.ROLL_DEG and angle(h.fwd,c.fwd)<60 then
     if want=='roll_in' and side<-M.ROLL_SIDE then return true end
     if want=='roll_out' and side>0.42 then return true end
    end
   else
    -- the muzzle dropped (forward) or came back up
    local drop=dot(c.fwd,h.up)
    local turned=angle(h.fwd,c.fwd)
    if turned>=(self.breach_deg or M.BREACH_DEG) then
     if want=='down' and drop<-0.45 then return true end
     if want=='up' and drop>0.45 then return true end
    end
    -- V165: or the whole gun pushed forward / pulled back along its barrel
    if c.pos and h.pos then
     local mv={x=c.pos.x-h.pos.x,y=c.pos.y-h.pos.y,z=c.pos.z-h.pos.z}
     local along=dot(mv,h.fwd)
     local th=self.thrust or M.THRUST_M
     if want=='down' and along>=th then return true end
     if want=='up' and along<=-th then return true end
    end
   end
  end
  return false
 end
 -- one frame. pose={fwd,up} of the right controller; f={grip, at_shoulder, palm_cm}
 function self:frame(pose,f)
  if not self.kind or not pose then return end
  local t=d.now()
  self.cur=pose
  local h=self.hist
  h[#h+1]={t=t,fwd=pose.fwd,up=pose.up,pos=pose.pos}
  -- V165: the biggest turn / push seen recently (logged, for tuning)
  if #h>1 then
   local a=h[1]
   local deg=angle(a.fwd,pose.fwd)
   local push=(a.pos and pose.pos) and dot({x=pose.pos.x-a.pos.x,y=pose.pos.y-a.pos.y,z=pose.pos.z-a.pos.z},a.fwd) or 0
   self.peak_deg=math.max(self.peak_deg or 0,deg)
   self.peak_roll=math.max(self.peak_roll or 0,angle(a.up,pose.up))
   self.peak_push=math.max(self.peak_push or 0,math.abs(push))
  end
  while #h>0 and t-h[1].t>math.max(M.WINDOW,M.ROLL_WINDOW)+0.05 do table.remove(h,1) end
  local open_move=self.kind=='revolver' and 'roll_in' or 'down'
  local close_move=self.kind=='revolver' and 'roll_out' or 'up'
  local pressed=f.grip and not self.grip
  self.grip=f.grip
  if self.state=='closed' then
   if self:flick(open_move,t) then
    local can=d.can_reload()
    if can==false then pcall(d.haptic,'empty');d.log('FLICK RELOAD: full or no ammo');self.hist={};return end
    self.state='open';self.opens=self.opens+1;self.hist={};self.loaded=false;self.holding=false
    pcall(d.haptic,'open');pcall(d.opened,self.kind)
    d.log('FLICK RELOAD open | '..self.kind)
   end
   return
  end
  -- open: take rounds from over the left shoulder, put them in, snap it shut
  if f.trigger then
   -- pulling the trigger shuts it again without reloading (an accidental flick)
   self.state='closed';self.hist={};self.holding=false;self.loaded=false
   pcall(d.closed,self.kind);d.log('FLICK RELOAD: trigger pulled, closed without reloading')
   return
  end
  if not self.holding and not self.loaded and pressed and f.at_shoulder then
   self.holding=true;self.nearest=nil;pcall(d.haptic,'grab');pcall(d.took,self.kind);d.log('FLICK RELOAD: rounds in your left hand')
  end
  -- V167: the rounds stay in your hand once taken (a quick left-trigger click is
  -- enough) until they go in or the gun closes
  if self.holding and f.palm_cm then self.nearest=math.min(self.nearest or 999,f.palm_cm) end
  if self.holding and f.palm_cm and f.palm_cm<=M.LOAD_CM then
   self.holding=false;self.loaded=true;self.loads=self.loads+1
   pcall(d.haptic,'insert');pcall(d.put_in,self.kind);d.log('FLICK RELOAD: rounds in')
  end
  if t-(self.open_at or 0)>=0 and self:flick(close_move,t) then
   self.state='closed';self.closes=self.closes+1;self.hist={}
   if self.holding then d.log(string.format('FLICK RELOAD: closed with the rounds still in your hand (nearest the hand came: %.0f cm, needs %d)',self.nearest or -1,M.LOAD_CM)) end
   self.holding=false
   pcall(d.haptic,'close');pcall(d.closed,self.kind)
   if self.loaded then
    local m=d.reload();d.log('FLICK RELOAD closed -> reload ('..tostring(m)..')')
   else d.log('FLICK RELOAD closed (no rounds put in)') end
   self.loaded=false
  end
 end
 return self
end

return M
