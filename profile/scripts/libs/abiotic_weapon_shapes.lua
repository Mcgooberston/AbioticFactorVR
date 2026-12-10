-- V328: the real shape of a melee weapon's head.
--
-- Until now every weapon was its centre line: hand -> the far end of its longest side. That
-- is right for a sword, a spear or a pipe. It is wrong for a sledgehammer, an axe or a
-- pickaxe: the part you strike with stands 10-28 cm to the side of that line, so the head
-- sank that far into a wall before anything was touched, and a hit landed where the line
-- met, not where the head did.
--
-- This table is read from the game's own model files (each model's simplified collision
-- shape, exported with FModel): for every melee weapon whose far end is clearly wider than
-- its handle end, the two ends of the head across its wide side (a, b), for thick heads
-- also across the other side (c, d), and r = half the head's thickness. All in the model's
-- own space, in cm. Weapons that are not listed are as slim as their centre line (swords,
-- knives, spears, pipes, batons); shields and flails are left as they were.
--
-- Plain Lua, no engine calls.
local M={}
M.HEADS={
 SM_AcidMace={r=10,a={-0.4,-10.9,37.3},b={-1.7,10.1,35.6},c={-10,-5,38.6},d={10.2,-5.7,35.9}}, -- 64.8 cm long; head 21.3 x 20.2 cm
 SM_Crowbar_Advanced={r=2.4,a={0.1,-19.9,60.4},b={-0.1,0.8,60.9}}, -- 93.4 cm long; head 21 x 4.8 cm
 SM_ExplosiveSledge={r=7.5,a={-0,-11.1,55.6},b={-0,9.7,55.6},c={-7.5,-0.7,55.6},d={7.5,-0.7,55.6}}, -- 100.9 cm long; head 20.8 x 15.1 cm
 SM_Hammer_01={r=2.4,a={0,-7.2,29.3},b={0,7.2,25}}, -- 40.6 cm long; head 14.8 x 4.8 cm
 SM_Hammer_Endothermic={r=3.8,a={-0,-13.6,33},b={-0,12.4,33}}, -- 44.6 cm long; head 26 x 7.6 cm
 SM_Hammer_Lode={r=6.5,a={-0,-7.1,54.3},b={0,13,52.5},c={-6.6,6.6,60.1},d={6,6.5,55.2}}, -- 78.9 cm long; head 20.4 x 12.9 cm
 SM_HardlightSledge={r=7.9,a={-0,-13.4,58.8},b={-0,13.6,58.3},c={-7.7,0.1,58.8},d={7.7,0.1,58.4}}, -- 96.4 cm long; head 27.6 x 15.8 cm
 SM_ImpactHammer={r=6.1,a={-0.1,-14.3,55.3},b={-0.5,11.2,57},c={-5.8,-4.5,57.3},d={5.6,-3.2,55.7}}, -- 104.4 cm long; head 26 x 12.2 cm
 SM_IndustrialClub={r=3.6,a={0.6,-6.4,52},b={0.1,7.4,53.6}}, -- 75 cm long; head 14.5 x 7.1 cm
 SM_Pickaxe_01={r=3.1,a={-0.2,-28.4,54.9},b={0,27.9,56.4}}, -- 98.4 cm long; head 56.2 x 6.2 cm
 SM_PipeWrench={r=2.1,a={-0,-3.4,40.1},b={-0,10.2,40.1}}, -- 58 cm long; head 13.7 x 4.2 cm
 SM_PitchFork={r=4.6,a={-14.1,3.5,99.7},b={14,3.5,99.7},c={0.6,-1.8,83.3},d={-0,7.5,99.7}}, -- 136.5 cm long; head 28.1 x 9.2 cm
 SM_QuantumPick={r=2.5,a={0.1,-16.6,31},b={-0.1,8.2,41.1}}, -- 53 cm long; head 25.2 x 4.9 cm
 SM_Sledgehammer_01={r=3.4,a={0,-9.6,54.4},b={0,9.6,54.4}}, -- 98.2 cm long; head 19.2 x 6.9 cm
 SM_TechSceptre={r=7,a={-7.1,-4.3,57.4},b={6.2,1.4,45.8},c={4.5,-7.3,57.4},d={-1.4,6.1,51.6}}, -- 79 cm long; head 14 x 13.9 cm
 SM_TeethClub_01={r=7.2,a={2.6,-19.2,85.7},b={1.2,4.7,66.9},c={-8.7,-10.9,66},d={5.5,-1.1,63.4}}, -- 121.4 cm long; head 24.3 x 14.5 cm
 SM_Weapon_CarbonPickaxe={r=2.4,a={0.1,-28.6,54.9},b={-0.2,12.8,57}}, -- 82.6 cm long; head 41.5 x 4.9 cm
 SM_Weapon_Melee_Crowbar={r=2.4,a={0.1,-16.5,64.3},b={0,0.9,64.2}}, -- 93.1 cm long; head 17.6 x 4.7 cm
 SM_Weapon_Melee_Oar={r=1.5,a={-7,0.1,100.3},b={7,-0.3,95.3}}, -- 150.6 cm long; head 14.1 x 2.5 cm
 SM_WoodAxe={r=3.2,a={0,-23.5,55.5},b={0,3.9,55.5}}, -- 89.1 cm long; head 27.3 x 6.3 cm
 SM_votv_Plunger={r=9.9,a={0.6,-9.8,47.4},b={-0.7,9.8,47.2},c={-9.6,0.6,46.9},d={9.7,0.3,47.4}}, -- 63.3 cm long; head 20 x 19.8 cm
}
-- the animated versions of two of them are the same models in the same space (same size and middle in the files)
M.HEADS.SK_HardlightSledge=M.HEADS.SM_HardlightSledge
M.HEADS.SK_TechSceptre=M.HEADS.SM_TechSceptre
-- "StaticMesh /Game/Models/.../SM_WoodAxe.SM_WoodAxe" or "SM_WoodAxe" -> its head, or nil
function M.find(asset)
 local name=tostring(asset or ''):match('([^%./%s]+)$')
 return name and M.HEADS[name] or nil
end
local function len(x,y,z) return math.sqrt(x*x+y*y+z*z) end
-- The head's edges as lines (model space): {{ax,ay,az,bx,by,bz}, ...} - one across the wide
-- side, a second across the other side when the head is thick.
function M.lines(h)
 if h.lines then return h.lines end
 local out={{h.a[1],h.a[2],h.a[3],h.b[1],h.b[2],h.b[3]}}
 if h.c then out[2]={h.c[1],h.c[2],h.c[3],h.d[1],h.d[2],h.d[3]} end
 h.lines=out
 return out
end
-- The head as balls (model space): {{x,y,z,r}, ...}. The outer balls touch the head's two
-- ends from the inside; a wide head gets one or two more in between (never more than 4).
function M.balls(h)
 if h.balls then return h.balls end
 local r=h.r
 local dx,dy,dz=h.b[1]-h.a[1],h.b[2]-h.a[2],h.b[3]-h.a[3]
 local w=len(dx,dy,dz)
 local out={}
 if w<=2*r+2 then
  out[1]={(h.a[1]+h.b[1])/2,(h.a[2]+h.b[2])/2,(h.a[3]+h.b[3])/2,math.max(r,w/2)}
 else
  local ux,uy,uz=dx/w,dy/w,dz/w
  local span=w-2*r
  local n=(span<=16 and 2) or (span<=30 and 3) or 4
  for i=0,n-1 do
   local k=r+span*i/(n-1)
   out[#out+1]={h.a[1]+ux*k,h.a[2]+uy*k,h.a[3]+uz*k,r}
  end
 end
 h.balls=out
 return out
end
-- how far the head's outside is from a line (model space; p = a point on it, u = its unit direction)
function M.reach(h,px,py,pz,ux,uy,uz)
 local far=0
 for _,b in ipairs(M.balls(h)) do
  local x,y,z=b[1]-px,b[2]-py,b[3]-pz
  local along=x*ux+y*uy+z*uz
  local d=len(x-ux*along,y-uy*along,z-uz*along)+b[4]
  if d>far then far=d end
 end
 return far
end
return M
