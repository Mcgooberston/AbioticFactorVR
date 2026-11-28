-- V194: the menu pointer aims along the controller's AIM ray on every
-- controller (Quest, Pico, Index, Steam Frame, ...).
-- UEVR moves the pointer's anchor with one of the controller's two poses. The
-- GRIP pose points along the handle; the AIM pose is the way the controller
-- points. Their difference depends on the controller and is large on a Valve
-- Index, so a grip-based pointer missed the menu there (players saw no cursor).
-- The mod's plugin (abiotic_vr_share.dll, event AFVR194_AIM) reports, per hand:
--   the aim ray seen from the grip (OpenXR axes: x right, y up, -z forward),
--   the dot of the grip's forward and of the aim's forward with the headset's.
-- Comparing those dots with the anchor's own forward . headset forward tells
-- which pose the anchor follows. Only when it is the grip is the ray turned.
-- Pure logic; the caller supplies the plugin call and the vectors.
local M={}
M.EVERY=0.5      -- s between plugin samples
M.VOTES=12       -- informative samples before deciding
M.SPREAD=0.12    -- grip and aim dots must differ this much to tell them apart
M.SHARE=0.75     -- share of votes needed

local function num(v) return tonumber(v) end
-- "R 1 dx dy dz gd ad L 0 0 0 0 0 0" -> {R={ok,dir={x,y,z},gd,ad},L=...}
function M.parse(text)
 if type(text)~='string' or text=='none' then return nil end
 local out={}
 for side,ok,dx,dy,dz,gd,ad in text:gmatch('([RL]) (%-?%d+) (%-?%d+) (%-?%d+) (%-?%d+) (%-?%d+) (%-?%d+)') do
  local e={ok=num(ok)==1,dir={x=num(dx)/1e6,y=num(dy)/1e6,z=num(dz)/1e6},gd=num(gd)/1e6,ad=num(ad)/1e6}
  local n=e.dir.x^2+e.dir.y^2+e.dir.z^2
  if e.ok and (n<0.9 or n>1.1) then e.ok=false end
  out[side]=e
 end
 if not out.R and not out.L then return nil end
 return out
end

-- The aim ray in the anchor's world frame (anchor forward = grip -z, right = +x,
-- up = +y): fwd/right/up are the anchor's world unit vectors.
function M.turn(dir,fwd,right,up)
 local a,b,c=-dir.z,dir.x,dir.y
 return {X=fwd.X*a+right.X*b+up.X*c,Y=fwd.Y*a+right.Y*b+up.Y*c,Z=fwd.Z*a+right.Z*b+up.Z*c}
end

-- d={ask=fn()->text|nil, log=fn(text)}
function M.new(d)
 local s={mode=nil,grip=0,aim=0,samples=0,next=0,dirs={},last_text=nil,uninformative=0}
 -- side 'R'/'L'; anchor_dot = anchor forward . headset forward (world)
 function s:sample(now,side,anchor_dot)
  if now<self.next then return end
  self.next=now+M.EVERY
  local ok,text=pcall(d.ask)
  if not ok then return end
  local r=M.parse(text)
  if not r then
   self.none=(self.none or 0)+1
   if self.none==10 and d.log then d.log('POINTER AIM: the plugin gives no aim pose ('..tostring(text)..'); the pointer keeps the grip') end
   return
  end
  for k,e in pairs(r) do if e.ok then self.dirs[k]=e.dir end end
  local e=r[side]
  if self.mode or not e or not e.ok or type(anchor_dot)~='number' then return end
  if math.abs(e.gd-e.ad)<M.SPREAD then self.uninformative=self.uninformative+1;return end
  self.samples=self.samples+1
  if math.abs(anchor_dot-e.gd)<math.abs(anchor_dot-e.ad) then self.grip=self.grip+1 else self.aim=self.aim+1 end
  if self.samples>=M.VOTES then
   if self.grip>=M.SHARE*self.samples then self.mode='grip'
   elseif self.aim>=M.SHARE*self.samples then self.mode='aim'
   else self.samples,self.grip,self.aim=0,0,0 end
   if self.mode and d.log then
    local dir=self.dirs[side]
    d.log(string.format('POINTER AIM: the pointer follows the controller %s pose (votes grip=%d aim=%d) | %s | aim seen from the grip: x=%.2f y=%.2f z=%.2f (%.0f deg)',
     self.mode,self.grip,self.aim,self.mode=='grip' and 'turned to the aim ray' or 'left as it is',
     dir and dir.x or 0,dir and dir.y or 0,dir and dir.z or 0,dir and math.deg(math.acos(math.max(-1,math.min(1,-dir.z)))) or 0))
   end
  end
 end
 -- the direction to use (nil: keep the anchor's forward)
 function s:direction(side,fwd,right,up)
  if self.mode~='grip' then return nil end
  local dir=self.dirs[side]
  if not dir then return nil end
  return M.turn(dir,fwd,right,up)
 end
 return s
end
return M
