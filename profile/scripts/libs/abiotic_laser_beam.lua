-- V97: a laser weapon's beam is drawn by the mod, from the barrel you see to
-- the point the game says the beam ends.
--
-- Why: the game's own first-person beam (Niagara_LaserBeam_Gun_FP) is placed
-- correctly - the V95 / V96 probes measure its source 0 cm from the visible
-- muzzle - and still appears "near or above the hand". The game's
-- first-person materials move what they draw for the flat screen's weapon
-- view (the reason the held weapon needs its own "aligned" surfaces). The
-- beam's material most likely does the same (not proven: a script cannot
-- read or change a particle effect's material). Whatever the cause, the
-- game's beam cannot be placed from here, so it is hidden for you and a
-- plain glowing line is drawn instead, which a script can place exactly.
-- Hits, damage and the impact effect at the far end are the game's own.
--
-- V98, after the first headset run ("good, but a bit thin, sometimes
-- disappears when running or moving, and can it match the weapon's colour"):
--  * thicker by default (1.8 cm; the first default of 0.6 is moved up once);
--  * the line is given wide culling bounds by the runtime - a long thin box
--    is exactly what the engine's hidden-object test drops while you move;
--  * the colour comes with the name of where it was read, for the log;
--  * optional: instead of the line, the game's own beam is switched to the
--    version of the same effect that is not made for the flat first-person
--    view (the V97 log found it loaded: Niagara_LaserBeam_Gun). Untested, so
--    it is a menu switch that falls back to the line if it cannot be done.
--
-- Pure decisions and maths here; the game calls are handed in.
local M={}
M.DEFAULT_THICKNESS=1.8
M.FIRST_DEFAULT=0.6 -- V97
M.MAX_LENGTH=30000 -- cm; a beam that hits nothing ends 1 km away
M.MIN_LENGTH=3
M.MAX_LOGGED=8
-- V195: the game's own beam must start at the barrel you see; if it starts
-- further away than this on most checks while firing, the line is drawn instead
M.GAME_OFF_CM=12
M.GAME_CHECKS=6
-- A thin box from a to b. The engine's cube is 100 cm a side and centred, with
-- +X as its length here. Returns nil when the points are too close.
function M.segment(a,b,thickness,max_length)
 local x,y,z=b.X-a.X,b.Y-a.Y,b.Z-a.Z
 local length=math.sqrt(x*x+y*y+z*z)
 if length~=length or length<M.MIN_LENGTH then return nil end
 local ux,uy,uz=x/length,y/length,z/length
 local shown=math.min(length,tonumber(max_length) or M.MAX_LENGTH)
 local t=math.max(0.05,tonumber(thickness) or 0.5)/100
 return {location={X=a.X+ux*shown/2,Y=a.Y+uy*shown/2,Z=a.Z+uz*shown/2},
  rotation={Pitch=math.deg(math.asin(math.max(-1,math.min(1,uz)))),Yaw=math.deg((math.atan2 or math.atan)(uy,ux)),Roll=0},
  scale={X=shown/100,Y=t,Z=t},length=length,shown=shown,direction={X=ux,Y=uy,Z=uz}}
end
-- Degrees between the beam and the way the barrel points (nil if unknown).
function M.off_axis(direction,forward)
 if not direction or not forward then return nil end
 local n=math.sqrt(forward.X^2+forward.Y^2+forward.Z^2)
 if n<1e-6 then return nil end
 local dot=(direction.X*forward.X+direction.Y*forward.Y+direction.Z*forward.Z)/n
 return math.deg(math.acos(math.max(-1,math.min(1,dot))))
end
function M.new(d)
 local s=d.settings
 if s.laser_beam==nil then s.laser_beam=true end
 -- The V97 default proved too thin; a value the player chose is kept.
 if s.laser_line_version~=98 then
  if math.abs((tonumber(s.laser_thickness) or M.FIRST_DEFAULT)-M.FIRST_DEFAULT)<0.001 then s.laser_thickness=M.DEFAULT_THICKNESS end
  s.laser_line_version=98
 end
 s.laser_thickness=math.max(0.2,math.min(8,tonumber(s.laser_thickness) or M.DEFAULT_THICKNESS))
 -- V99: the player tried the game's own effect and wants it kept: on unless switched off.
 s.laser_game_effect=s.laser_game_effect~=false
 local self={weapon=nil,key=nil,component=nil,identity=nil,showing=false,game_hidden=false,
  shots=0,frames=0,logged=0,failures=0,status='No laser weapon held'}
 local function fail(where,err)
  self.failures=self.failures+1
  if self.failures<=4 then d.log('LASER BEAM error in '..where..': '..tostring(err)) end
 end
 local function hide()
  if self.showing and d.valid(self.component) then pcall(d.show,self.component,false) end
  self.showing=false
 end
 -- The game's own beam: hidden while ours is in charge, given back otherwise.
 local function game_beam(hidden)
  if self.game_hidden==hidden or not self.weapon then return end
  local ok,err=pcall(d.hide_game,self.weapon,hidden)
  if ok then self.game_hidden=hidden else fail('game beam',err) end
 end
 -- The game's own effect, world-view version (true) or as the game set it (false).
 local function game_effect(on)
  if not self.weapon or not d.swap then return false end
  local ok,done,why=pcall(d.swap,self.weapon,on)
  if not ok or done~=true then
   if on and not self.swap_failed then
    self.swap_failed=true
    d.log('LASER BEAM: the game\'s own effect could not be used ('..tostring(ok and why or done)..'); drawing the line instead')
   end
   -- V261: it is no longer in use. (It stayed marked "in use" when a later check failed,
   -- so neither the game's beam nor the line was drawn.)
   if on and self.swapped then
    self.swapped=false
    if d.unfix then pcall(d.unfix,self.weapon) end
   end
   return false
  end
  if on and not self.swapped then d.log('LASER BEAM: the game\'s own beam effect is in use, world-view version, at the barrel | '..tostring(why)) end
  self.swapped=on
  return true
 end
 local function leave()
  hide()
  if self.weapon then
   if d.unfix then pcall(d.unfix,self.weapon) end
   if self.swapped then game_effect(false) end
   if self.game_hidden then pcall(d.hide_game,self.weapon,false) end
  end
  self.swapped=false;self.swap_failed=false;self.swap_checked=nil
  self.game_checked=nil;self.game_n=0;self.game_far=0;self.game_dist=0
  self.weapon=nil;self.key=nil;self.game_hidden=false
  self.status='No laser weapon held'
 end
 local function ensure()
  if d.valid(self.component) and d.identity(self.component)==self.identity then return self.component end
  self.component=nil;self.identity=nil;self.showing=false
  local ok,c=pcall(d.create)
  if not ok or not d.valid(c) then fail('create',ok and 'no component' or c);return nil end
  self.component=c;self.identity=d.identity(c)
  return c
 end
 -- Every frame, after the game has ticked.
 function self:frame()
  if s.laser_beam==false then
   if self.weapon then leave();self.status='Off (the game draws its own beam)' end
   return
  end
  local ok,w=pcall(d.weapon)
  if not ok then fail('weapon',w);w=nil end
  if not w then
   if self.weapon then leave() end
   return
  end
  if w.key~=self.key then
   leave()
   self.weapon=w;self.key=w.key
   self.status='Laser weapon held: beam drawn from the barrel'
   if self.logged<M.MAX_LOGGED then
    self.logged=self.logged+1
    local ok2,text=pcall(d.describe,w)
    d.log('LASER BEAM ready | '..(ok2 and tostring(text) or 'weapon details unreadable')..' | game_beam=hidden for the player | drawn_by=mod, from the visible barrel')
   end
  end
  if s.laser_game_effect and self.game_off~=self.key then
   -- Checked again now and then: the game may put its own version back.
   self.swap_checked=(self.swap_checked or 0)+1
   if not self.swap_failed and (not self.swapped or self.swap_checked%30==0) then game_effect(true) end
   -- V198: the game's beam part is kept on the visible gun's barrel
   if self.swapped and d.fix then
    local okF,errF=pcall(d.fix,w)
    if not okF then fail('fix',errF) end
   end
   if self.swapped then
    -- V195: is the game's beam really at the barrel? (it can follow the
    -- game's hidden first-person gun instead)
    if d.emitter_location and not self.game_checked then
     local okA,firing=pcall(d.active,w)
     if okA and firing then
      local okS,from=pcall(d.start)
      local okE,at=pcall(d.emitter_location,w)
      if okS and okE and from and at then
       local dist=math.sqrt((at.X-from.X)^2+(at.Y-from.Y)^2+(at.Z-from.Z)^2)
       self.game_n=(self.game_n or 0)+1
       if dist>M.GAME_OFF_CM then self.game_far=(self.game_far or 0)+1 end
       self.game_dist=math.max(self.game_dist or 0,dist)
       if self.game_n>=M.GAME_CHECKS then
        self.game_checked=true
        if self.game_far>=math.ceil(M.GAME_CHECKS/2) then
         self.game_off=self.key
         d.log(string.format('LASER BEAM: the game\'s own beam starts up to %.0f cm from the barrel you see (%d of %d checks); drawing the line from the barrel instead',self.game_dist,self.game_far,self.game_n))
         if d.unfix then pcall(d.unfix,w) end
         game_effect(false)
        else
         d.log(string.format('LASER BEAM: the game\'s own beam starts at the barrel (furthest %.0f cm)',self.game_dist))
        end
       end
      end
     end
    end
    if self.swapped then
     hide();game_beam(false)
     self.status='Laser weapon held: the game\'s own beam, at the barrel'
     return
    end
   end
  elseif self.swapped then
   game_effect(false);self.swap_failed=false
  end
  self.status='Laser weapon held: beam drawn from the barrel'
  game_beam(true)
  local ok3,active=pcall(d.active,w)
  if not ok3 then fail('active',active);active=false end
  if not active then
   if self.showing then hide() end
   return
  end
  local ok4,from,forward=pcall(d.start)
  local ok5,to=pcall(d.finish,w)
  if not ok4 or not ok5 or not from or not to then hide();return end
  local seg=M.segment(from,to,s.laser_thickness,M.MAX_LENGTH)
  if not seg then hide();return end
  local c=ensure()
  if not c then return end
  local placed,err=pcall(d.place,c,seg.location,seg.rotation,seg.scale)
  if not placed then fail('place',err);hide();return end
  self.frames=self.frames+1
  if not self.showing then
   self.showing=true;self.shots=self.shots+1
   -- The game may show its own beam again when it fires: hide it once more.
   pcall(d.hide_game,w,true)
   local colour,source=nil,nil
   pcall(function() colour,source=d.colour(w) end)
   pcall(d.set_colour,c,colour)
   pcall(d.show,c,true)
   if self.shots<=M.MAX_LOGGED then
    local off=M.off_axis(seg.direction,forward)
    d.log(string.format('LASER BEAM on | shot=%d | length_cm=%.0f | beam_off_barrel_line_deg=%s | thickness_cm=%.1f | colour=%s | colour_from=%s',
     self.shots,seg.length,off and string.format('%.1f',off) or 'n/a',s.laser_thickness,
     colour and string.format('%.2f,%.2f,%.2f',colour.R,colour.G,colour.B) or 'default',tostring(source or 'nothing readable')))
   end
  end
 end
 -- V261: the gun you see is about to be removed (weapon switch): the game's beam part is
 -- taken off it first, or it would be destroyed with it and that gun would have no beam.
 function self:held_release()
  if self.weapon and d.unfix then pcall(d.unfix,self.weapon) end
  hide()
 end
 function self:report_line()
  return string.format('LASER BEAM | on=%s | shots_drawn=%d | frames_drawn=%d | failures=%d | status=%s',
   tostring(s.laser_beam~=false),self.shots,self.frames,self.failures,self.status)
 end
 -- The level is about to change: everything cached belongs to the old world.
 function self:forget()
  self.weapon=nil;self.key=nil;self.component=nil;self.identity=nil;self.showing=false;self.game_hidden=false
  self.swapped=false;self.swap_failed=false;self.swap_checked=nil
  self.status='No laser weapon held'
 end
 -- Script reset: give the game's beam back and remove our own line.
 function self:shutdown()
  leave()
  if d.valid(self.component) and d.identity(self.component)==self.identity then pcall(d.destroy,self.component) end
  self.component=nil;self.identity=nil
 end
 return self
end
return M
