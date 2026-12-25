-- V198: where the head and the RIGHT hand are in the ROOM (the headset's own
-- tracking space, cm), for judging melee swings.
-- The swing check used the controllers' places in the GAME WORLD, right hand
-- measured against the LEFT hand. That made it:
--   * miss a two-handed thrust (both hands go forward together: no change),
--   * fire when only the left hand moved,
--   * see walking, lifts, vehicles and being pushed as hand movement,
--   * fire on a tracking jump (one logged "swing" was 130 km/s).
-- In the room none of those exist: the hand's speed is your arm's speed, and
-- measured against your head it is free of you stepping or leaning as well.
-- Pure reads; nothing is written anywhere.
local M={}
M.MAX_REACH_CM=300 -- a hand further than this from the head is not a tracked hand
function M.new(vr)
 local self={head=UEVR_Vector3f.new(),right=UEVR_Vector3f.new(),hq=UEVR_Quaternionf.new(),rq=UEVR_Quaternionf.new(),
  samples=0,errors=0,untracked=0}
 local function cm(p)
  local x,y,z=p.x or p.X,p.y or p.Y,p.z or p.Z
  if type(x)~='number' or type(y)~='number' or type(z)~='number' or x~=x or y~=y or z~=z then return nil end
  return {X=x*100,Y=y*100,Z=z*100}
 end
 -- head, right hand (cm, room) or nil,nil when the poses cannot be trusted
 function self:sample()
  local ok=pcall(function()
   vr.get_pose(vr.get_hmd_index(),self.head,self.hq)
   vr.get_pose(require('libs/abiotic_handedness').right_index(vr),self.right,self.rq)
  end)
  if not ok then self.errors=self.errors+1;return nil,nil end
  local h,r=cm(self.head),cm(self.right)
  if not h or not r then self.errors=self.errors+1;return nil,nil end
  local d=math.sqrt((h.X-r.X)^2+(h.Y-r.Y)^2+(h.Z-r.Z)^2)
  if d<1 or d>M.MAX_REACH_CM then self.untracked=self.untracked+1;return nil,nil end
  self.samples=self.samples+1
  return h,r
 end
 return self
end
return M
