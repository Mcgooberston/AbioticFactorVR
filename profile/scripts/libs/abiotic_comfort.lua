-- V345: comfort choices for moving and turning (Start Here > COMFORT).
--
--  1. Snap turn angle. UEVR turns by "VR_SnapturnTurnAngle" degrees per step. The mod's
--     config.txt carried 1 there, so a player who chose "Turn in STEPS" in the first-time
--     setup turned one degree per flick. An angle below MIN_SANE is put to DEFAULT_ANGLE
--     once; the slider sets it from then on.
--  2. Which way "forward" on the LEFT stick is: where you look, or where a hand points
--     (UEVR's own "VR_MovementOrientation").
--  3. A comfort vignette: the edges of the picture go dark while you move or turn with
--     the sticks and clear again when you stop. Off by default. It is the engine's own
--     vignette on one unbound post-process part (the same kind of part the colour
--     settings use, libs/abiotic_colour.lua), so it costs nothing while it is clear and
--     one small write per step while it fades.
--
-- Everything up to M.frame is pure (no engine calls) and is tested with stand-ins.
local M={VERSION='V345'}

M.MIN_SANE=5        -- a snap angle below this is a mistake, not a choice
M.DEFAULT_ANGLE=45  -- UEVR's own default
M.ANGLE_RANGE={15,90}
M.MOVE_LABELS={'Where I look (head)','Where my LEFT hand points','Where my RIGHT hand points'}
M.MOVE_VALUES={1,2,3} -- UEVR: 0 = the game's own, 1 = HMD, 2 = left controller, 3 = right controller
M.DEFAULTS={vignette=false,strength=0.6,turning=true}
M.STRENGTH_RANGE={0.2,1.0}
M.DEADZONE=0.25     -- of the stick's travel
M.FADE_IN_S=0.15
M.FADE_OUT_S=0.40
M.STEP=0.04         -- the part is written again when the level moved this far (of 1)
M.INTENSITY={0.8,2.4} -- engine VignetteIntensity at strength 0.2 and 1.0
M.PRIORITY=1001
M.CHECK_S=1.0

local function num(v,d) v=tonumber(v);if v==nil or v~=v then return d end;return v end
local function clamp(v,lo,hi) if v<lo then return lo elseif v>hi then return hi end;return v end

-- a clean copy of the saved settings
function M.settings(raw)
 raw=type(raw)=='table' and raw or {}
 return {vignette=raw.vignette==true,turning=raw.turning~=false,
  strength=clamp(num(raw.strength,M.DEFAULTS.strength),M.STRENGTH_RANGE[1],M.STRENGTH_RANGE[2]),
  snap_angle=raw.snap_angle and M.angle(raw.snap_angle) or nil,
  move=raw.move and M.move_choice(raw.move) or nil,
  v345=raw.v345==true}
end

-- the snap angle a slider value stands for (whole degrees, inside the range)
function M.angle(v)
 return math.floor(clamp(num(v,M.DEFAULT_ANGLE),M.ANGLE_RANGE[1],M.ANGLE_RANGE[2])+0.5)
end
-- UEVR's current angle (text or number) -> the angle to set instead, or nil when it is fine
function M.angle_fix(current)
 local v=tonumber(current)
 if v==nil then return nil end
 if v<M.MIN_SANE then return M.DEFAULT_ANGLE end
 return nil
end
-- menu choice 1..3 for a UEVR movement orientation value (the game's own counts as the head)
function M.move_choice(v)
 v=math.floor(num(v,1))
 for i,value in ipairs(M.MOVE_VALUES) do if value==v then return i end end
 return 1
end
function M.move_value(choice) return M.MOVE_VALUES[math.floor(clamp(num(choice,1),1,#M.MOVE_VALUES))] end

-- stick values as XInput gives them (-32768..32767) -> 0..1 past the deadzone
function M.stick(x,y)
 x,y=num(x,0)/32767,num(y,0)/32767
 local m=math.sqrt(x*x+y*y)
 if m<=M.DEADZONE then return 0 end
 return clamp((m-M.DEADZONE)/(1-M.DEADZONE),0,1)
end
-- how dark the edges should become (0..1) for this input
-- input: {lx,ly,rx = raw stick values, snap = turning is in steps, paused = a menu is open}
function M.target(s,input)
 if s.vignette~=true or type(input)~='table' or input.paused==true then return 0 end
 local move=M.stick(input.lx,input.ly)
 local turn=0
 if s.turning~=false and input.snap~=true then turn=M.stick(input.rx,0) end
 return math.max(move,turn)>0 and 1 or 0
end
-- one step of the fade: level now -> level after dt seconds
function M.fade(level,target,dt)
 level,target,dt=clamp(num(level,0),0,1),clamp(num(target,0),0,1),math.max(0,math.min(0.1,num(dt,0)))
 if target>level then return math.min(target,level+dt/M.FADE_IN_S) end
 if target<level then return math.max(target,level-dt/M.FADE_OUT_S) end
 return level
end
-- the engine's vignette intensity for a fade level (0 = the part is switched off)
function M.intensity(s,level)
 level=clamp(num(level,0),0,1)
 if level<=0 then return 0 end
 local k=(s.strength-M.STRENGTH_RANGE[1])/(M.STRENGTH_RANGE[2]-M.STRENGTH_RANGE[1])
 return level*(M.INTENSITY[1]+(M.INTENSITY[2]-M.INTENSITY[1])*k)
end

function M.new() return {comp=nil,level=0,written=nil,next=0,fails=0,made=0,writes=0,write_fails=0,input={}} end

-- writes the intensity into the part (engine calls; raises an error on failure)
function M.write(c,intensity)
 local on=intensity>0
 if on then
  local pp=c.Settings
  pp.bOverride_VignetteIntensity=true
  pp.VignetteIntensity=intensity
  c.Settings=pp
  c.bUnbound=true
  c.Priority=M.PRIORITY
  c.BlendWeight=1.0
 end
 c.bEnabled=on
end

-- Called every frame; a cheap comparison unless the vignette is fading.
-- st: from M.new(); s: clean settings; deps: {u=uevr utils, valid=function, log=function}
function M.frame(st,s,deps,now,dt)
 if st.stopped then return end
 local target=M.target(s,st.input)
 if target==0 and st.level==0 and st.written==nil then return end
 st.level=M.fade(st.level,target,dt)
 -- written only when it moved a step, or reached an end
 local last=st.written or 0
 if st.level==last then if st.level==0 then st.written=nil end;return end
 if math.abs(st.level-last)<M.STEP and st.level~=0 and st.level~=1 then return end
 if not deps.valid(st.comp) then
  st.comp=nil
  if now<(st.next or 0) then return end
  st.next=now+M.CHECK_S
  local c=nil
  local ok,err=pcall(function()
   c=deps.u.create_component_of_class('Class /Script/Engine.PostProcessComponent',true,deps.u.get_transform(),false,nil,'AbioticVR_V345_Comfort')
   if not deps.valid(c) then error('the engine made no post-process part') end
  end)
  if not ok then
   st.fails=st.fails+1
   deps.log('COMFORT VIGNETTE: could not be set up ('..st.fails..' of 3 tries) | '..tostring(err))
   if st.fails>=3 then st.stopped=true end
   return
  end
  st.comp=c;st.made=st.made+1
  if st.made<=3 then deps.log('COMFORT VIGNETTE: post-process part made (made again after each level load) | times='..st.made) end
 end
 local ok,err=pcall(M.write,st.comp,M.intensity(s,st.level))
 if ok then
  st.written=st.level>0 and st.level or nil;st.writes=st.writes+1
 else
  st.write_fails=st.write_fails+1
  if st.write_fails<=3 then deps.log('COMFORT VIGNETTE: could not be written | '..tostring(err)) end
  if st.write_fails>=3 then st.stopped=true;deps.log('COMFORT VIGNETTE: stopped for this session') end
 end
end

return M
