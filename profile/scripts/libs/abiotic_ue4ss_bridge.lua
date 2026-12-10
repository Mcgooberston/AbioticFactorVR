-- V117: UEVR side of the bridge to the UE4SS companion mod (AFVRBridge).
-- UEVR knows the VR hands; UE4SS can hook the game's Blueprint functions.
-- They share one small, invisible SceneComponent on the local player:
--   * identified by its relative scale (MARK), which nothing else uses
--   * world location = the melee target (touch point or weapon tip)
--   * world rotation = the swing direction the game should use
--   * bHiddenInGame = false while a swing should be aimed, true otherwise
-- The UE4SS mod copies the rotation into the game's LastMeleeSwingRotation
-- straight after the game's own swing functions run. With no UE4SS
-- installed this costs one component and nothing else changes.
local M={}

M.MARK={X=0.0123,Y=0.0456,Z=0.0789} -- melee aim; keep in step with ue4ss/Mods/AFVRBridge/Scripts/main.lua
M.MUZZLE_MARK={X=0.0234,Y=0.0567,Z=0.0891} -- V121: VR gun barrel (projectile start)
M.FEEDBACK_MARK={X=0.0456,Y=0.0789,Z=0.0123} -- V141: UE4SS -> UEVR: relative location X = confirmed melee hits (counter)
M.THROW_MARK={X=0.0345,Y=0.0678,Z=0.0912} -- V140: right-hand throw velocity (cm/s, world) in the marker's RELATIVE location
M.USE_MARK={X=0.0678,Y=0.0912,Z=0.0345} -- V309: "press use now": relative location X = a counter the UEVR side raises; the companion answers in Y (the count it has done) and Z (309 = it knows this mark)
M.BLADE_MARK={X=0.0567,Y=0.0891,Z=0.0234} -- V202: the weapon blade: location = base (hand), rotation = towards the tip, Roll = blade length (cm)
M.HEAD_MARKS={{X=0.0789,Y=0.0123,Z=0.0456},{X=0.0891,Y=0.0234,Z=0.0567}} -- V328: the edges of a wide weapon head (sledgehammer, axe ...): location = one end, rotation = towards the other, Roll = its length (cm)
M.FIST_MARKS={R={X=0.0912,Y=0.0345,Z=0.0678},L={X=0.0123,Y=0.0789,Z=0.0456}} -- V330: an empty hand as a fist: location = wrist, rotation = towards the knuckles, Roll = its length (cm)
M.STRIKE_MARK={X=0.0234,Y=0.0891,Z=0.0567} -- V336: UE4SS -> UEVR: the line a strike was found on (relative location = start, relative rotation = end - start, cm). The counter that says "new" is in the feedback marker's relative rotation (see libs/abiotic_strike.lua)
M.CLINK_MARK={X=0.0345,Y=0.0912,Z=0.0789} -- V336: UEVR -> UE4SS: relative location = the point a held gun last touched (a new point = play the impact sound there)
M.CLASS='Class /Script/Engine.SceneComponent'

-- d: {valid(o), pawn() -> pawn|nil, create(pawn) -> component|nil,
--     place(component, location, rotation), scale(component, xyz), log(msg), key(o) optional}
function M.new(d)
 local self={component=nil,owner=nil,creates=0,failures=0,writes=0,active=false}
 local mark=d.mark or M.MARK

 local function same(a,b)
  if d.key then return d.key(a)==d.key(b) end
  local ok,r=pcall(function() return a==b end)
  return ok and r
 end

 function self:ensure()
  local pawn=d.pawn()
  if not d.valid(pawn) then return nil end
  if d.valid(self.component) and same(self.owner,pawn) then return self.component end
  if self.failures>=5 then return nil end
  -- V325: the marker of the pawn before is taken away first. Getting into a vehicle makes the
  -- vehicle your pawn; a new marker was made there and the one on your character stayed
  -- behind, alive but never written again. Back out of the vehicle a third one was made on
  -- the character - and the UE4SS companion kept reading the first one it had found there.
  -- After any ride the companion was deaf for the rest of the session (log: COMPANION CHECK
  -- MISSING 20 s after the forklift; no use by touch, no melee hits, a stale gun barrel).
  if self.component~=nil then
   local old=self.component
   self.component,self.owner,self.active=nil,nil,false
   if d.valid(old) then
    pcall(d.scale,old,{X=1,Y=1,Z=1}) -- no longer our marker, whatever becomes of it
    pcall(function() old:SetHiddenInGame(true,false) end)
    pcall(function() old:K2_DestroyComponent(old) end)
    self.retired=(self.retired or 0)+1
   end
  end
  local c=nil
  local ok,err=pcall(function() c=d.create(pawn) end)
  if not ok or not d.valid(c) then
   self.failures=self.failures+1
   d.log('UE4SS BRIDGE could not create the marker component: '..tostring(err or 'nil'))
   return nil
  end
  -- V117b: set through the caller (UEVR needs its own vector type) and read back
  local set_ok,set_err=pcall(d.scale,c,mark)
  local back=nil
  pcall(function() local s=c.RelativeScale3D;back=string.format('%.4f,%.4f,%.4f',s.X,s.Y,s.Z) end)
  d.log('UE4SS BRIDGE marker scale | set='..tostring(set_ok)..(set_ok and '' or ' ('..tostring(set_err)..')')..' | reads_back='..tostring(back))
  pcall(function() c:SetHiddenInGame(true,false) end)
  self.component,self.owner=c,pawn
  self.creates=self.creates+1;self.active=false
  d.log('UE4SS BRIDGE marker ready on the player | creates='..self.creates..(d.name and ' | for='..d.name or ''))
  return c
 end

 -- rot/target nil = nothing to aim.
 function self:publish(rot,target)
  local c=self:ensure()
  if not c then return false end
  if rot and target then
   pcall(d.place,c,target,rot)
   if not self.active then pcall(function() c:SetHiddenInGame(false,false) end);self.active=true end
   self.writes=self.writes+1
  elseif self.active then
   pcall(function() c:SetHiddenInGame(true,false) end);self.active=false
  end
  return true
 end

 function self:shutdown()
  if d.valid(self.component) then pcall(function() self.component:K2_DestroyComponent(self.component) end) end
  self.component,self.owner,self.active=nil,nil,false
 end

 function self:report_line()
  return string.format('UE4SS BRIDGE | marker=%s | creates=%d | writes=%d | failures=%d',tostring(d.valid(self.component)),self.creates,self.writes,self.failures)
 end

 return self
end

return M
