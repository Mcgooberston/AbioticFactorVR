-- V336: THE REAL MELEE HIT, sent from the VR mod's side.
-- ("real melee swings still do zero damage. I swung at NPC, breakable furniture, zero
-- registered hits. Even some missed with trigger press.")
--
-- Why here: the UE4SS companion finds the moment the weapon (or a fist) strikes, and until
-- V335 it also made the game's hit call (Request_MeleeAttackDamage) itself. That call needs
-- the engine's hit result, and UE4SS cannot hand one back to the game whole: the part that
-- says WHAT was hit is never written (UE4SS 3.0.1, "push_weakobjectproperty ...
-- Operation::Set is not supported"). So every hit the mod ever sent was "a hit on nothing":
-- the sound for others, no damage, no shove. The trigger's own swing was no help either: with
-- the blade given, the companion empties the game's own fan of traces on purpose.
-- UEVR passes a hit result to the game byte for byte (its Lua copies the whole struct), so
-- the hit is sent from here:
--   * the companion (V336+) writes the short line it found the strike on into the "strike"
--     marker (relative location = start, relative rotation = end - start, in cm) and raises
--     a counter in the feedback marker's relative rotation (Pitch = counter, Yaw = 1 unarmed
--     + 2 windup + 4 offhand, Roll = 336);
--   * this file sees the new counter in the same frame (after the game's tick), traces that
--     line again on the game's own melee channel into a real hit result, and makes the same
--     calls the game's swing makes (read from its blueprint, Tick_ProcessMeleeSwingArc):
--     the weapon's GetDamageMultiplier(hit), Request_MeleeAttackDamage(hit, unarmed,
--     multiplier, windup, offhand), and the weapon's Local_OnMeleeHit(hit).
-- Cost: one small read per frame; a trace and the calls only when a strike was found.
local M={}
M.BACK_CM=2    -- the line is traced again a little longer at both ends
M.ON_CM=10
M.TAG=336

-- d: {valid(o), log(msg), pawn() -> pawn|nil, feedback() -> component|nil,
--     marker() -> strike component|nil, item(pawn) -> held item|nil,
--     trace(pawn,ax,ay,az,bx,by,bz,item) -> hit result|nil,
--     describe(hit) -> text (what was hit; only asked for the log)}
function M.new(d)
 local self={n=nil,owner=nil,done=0,missed=0,failed=0,bad=0,logs=0}

 local function bit(kind,b) return (math.floor(kind/b)%2)==1 end
 local function read_rot(c) local r=c.RelativeRotation;return tonumber(r.Pitch),tonumber(r.Yaw),tonumber(r.Roll) end

 function self:strike(kind)
  local pawn=d.pawn()
  if not d.valid(pawn) then return false end
  local m=d.marker()
  if not d.valid(m) then return false end
  local ax,ay,az,dx,dy,dz=nil,nil,nil,nil,nil,nil
  pcall(function()
   local l,r=m.RelativeLocation,m.RelativeRotation
   ax,ay,az=tonumber(l.X),tonumber(l.Y),tonumber(l.Z)
   dx,dy,dz=tonumber(r.Pitch),tonumber(r.Yaw),tonumber(r.Roll)
  end)
  if not (ax and ay and az and dx and dy and dz) then self.bad=self.bad+1;return false end
  local len=math.sqrt(dx*dx+dy*dy+dz*dz)
  if len~=len or len<0.05 or len>400 then self.bad=self.bad+1;return false end
  local ux,uy,uz=dx/len,dy/len,dz/len
  local item=d.item(pawn)
  if not d.valid(item) then item=nil end
  local hit=d.trace(pawn,ax-ux*M.BACK_CM,ay-uy*M.BACK_CM,az-uz*M.BACK_CM,
   ax+dx+ux*M.ON_CM,ay+dy+uy*M.ON_CM,az+dz+uz*M.ON_CM,item)
  if not hit then
   self.missed=self.missed+1
   if self.missed<=10 then d.log(string.format('MELEE REAL HIT | nothing on the line any more (%.0f cm long) - it moved away within the frame | missed=%d',len,self.missed)) end
   return false
  end
  local unarmed,windup,offhand=bit(kind,1),bit(kind,2),bit(kind,4)
  local thrust=bit(kind,8) -- V340: the weapon went in point first
  local mult=nil
  if windup then pcall(function() mult=tonumber(pawn.CurrentMeleeDamageMultiplier) end)
  elseif item and not unarmed then pcall(function() mult=tonumber(item:GetDamageMultiplier(hit)) end) end
  if not mult or mult~=mult or mult<=0 then mult=1.0 end
  pcall(function() if pawn.BattleChargeActive==true then mult=mult*1.25 end end)
  local ok,err=pcall(function() pawn:Request_MeleeAttackDamage(hit,unarmed,mult,windup,offhand) end)
  if not ok then
   self.failed=self.failed+1
   if self.failed<=5 then d.log('MELEE REAL HIT | the game\'s hit call failed: '..tostring(err)) end
   return false
  end
  if item and not unarmed then pcall(function() item:Local_OnMeleeHit(hit) end) end
  self.done=self.done+1
  -- V340: a stab and a cut feel different in the hand
  self.last_kind=unarmed and 'punch' or (thrust and 'stab' or 'cut')
  if d.feel then pcall(d.feel,self.last_kind,windup) end
  if self.done<=40 or self.done%25==0 then
   local what='?'
   pcall(function() what=tostring(d.describe(hit)) end)
   d.log(string.format('MELEE REAL HIT | %s | %s | damage x%.2f | sent to the game with what was hit | missed=%d | total=%d',
    what,unarmed and 'unarmed' or ((windup and 'weapon, wound up' or 'weapon')..(thrust and ', a stab' or ', a cut')),mult,self.missed,self.done))
  end
  return true
 end

 -- once a frame, after the game's tick
 function self:frame()
  local c=d.feedback()
  if not d.valid(c) then return end
  local ok_r,n,kind,tag=pcall(read_rot,c)
  if not ok_r or not n or not tag or math.abs(tag-M.TAG)>0.5 then return end -- nothing was ever asked
  n=math.floor(n+0.5)
  -- a new marker (a new pawn), or the companion started again: what stands there is old
  if self.owner~=c or self.n==nil then self.owner=c;self.n=n;return end
  if n==self.n then return end
  self.n=n
  local ok,err=pcall(self.strike,self,math.floor((kind or 0)+0.5))
  if not ok then
   self.failed=self.failed+1
   if self.failed<=5 then d.log('MELEE REAL HIT | stopped a strike: '..tostring(err)) end
  end
 end

 return self
end

return M
