-- V265: livelier colours in the headset ("colours pop more, less dim - not just
-- brightness or gamma", 2026-11-23).
--
-- Brightness and gamma only lift the picture. This raises colour SATURATION and
-- CONTRAST instead, with the engine's own colour grading (the same post-process
-- settings the game's levels use), so it costs nothing measurable: the game
-- already grades every frame.
--
-- How: one unbound post-process part (a PostProcessComponent that covers the
-- whole world) on a small helper actor. It sets only the per-zone values
-- (saturation and contrast of the shadows, midtones and highlights). The engine
-- MULTIPLIES those with the global values a level sets for its own look, so the
-- game's art direction is kept and boosted, not replaced. Exposure, gamma and
-- everything else are not touched.
--
-- Local only (nothing is sent to other players). A level load removes the helper
-- actor; it is made again within a second. "Off" switches the part off.
local M={VERSION='V265'}

M.DEFAULTS={
 on=true,
 saturation=1.20, -- 1 = the game's own; 1.2 = 20 % more colour
 contrast=1.08,   -- 1 = the game's own; higher = deeper darks and brighter brights
}
M.LIMITS={saturation={0.5,2.0},contrast={0.7,1.5}}
M.ZONES={'Shadows','Midtones','Highlights'}
M.PRIORITY=1000 -- above the level's own post-process volumes
M.CHECK_S=1.0   -- how often the part is looked after (made again after a level load)

local function num(v,d) v=tonumber(v);if v==nil or v~=v then return d end;return v end
local function clamp(v,lo,hi) if v<lo then return lo elseif v>hi then return hi end;return v end

-- a clean copy of the settings (missing or bad values get the defaults)
function M.settings(raw)
 raw=type(raw)=='table' and raw or {}
 local out={on=raw.on~=false,v265=true}
 for key,range in pairs(M.LIMITS) do out[key]=clamp(num(raw[key],M.DEFAULTS[key]),range[1],range[2]) end
 return out
end

-- what should be on screen now, as one value (written again only when it changes)
function M.key(s)
 if s.on~=true then return 'off' end
 return string.format('%.3f|%.3f',s.saturation,s.contrast)
end

function M.new() return {comp=nil,next=0,applied=nil,fails=0,made=0,writes=0,write_fails=0} end

-- writes the values into the part (engine calls; raises an error on failure)
function M.write(c,s)
 local on=s.on==true
 local pp=c.Settings
 local function four(name,v)
  local x=pp[name]
  x.X=v;x.Y=v;x.Z=v;x.W=1.0
  pp[name]=x
 end
 for _,zone in ipairs(M.ZONES) do
  pp['bOverride_ColorSaturation'..zone]=on
  four('ColorSaturation'..zone,on and s.saturation or 1.0)
  pp['bOverride_ColorContrast'..zone]=on
  four('ColorContrast'..zone,on and s.contrast or 1.0)
 end
 c.Settings=pp
 c.bUnbound=true
 c.Priority=M.PRIORITY
 c.BlendWeight=1.0
 c.bEnabled=on
end

-- Called often; does its work at most once a second.
-- st: from M.new(); s: clean settings; deps: {u=uevr utils, valid=function, log=function}
function M.frame(st,s,deps,now)
 if now<(st.next or 0) then return end
 st.next=now+M.CHECK_S
 local want=M.key(s)
 if not deps.valid(st.comp) then
  st.comp=nil;st.applied=nil
  if want=='off' or st.fails>=3 then return end
  local c=nil
  local ok,err=pcall(function()
   c=deps.u.create_component_of_class('Class /Script/Engine.PostProcessComponent',true,deps.u.get_transform(),false,nil,'AbioticVR_V265_Colour')
   if not deps.valid(c) then error('the engine made no post-process part') end
  end)
  if not ok then
   st.fails=st.fails+1
   deps.log('COLOURS: could not be set up ('..st.fails..' of 3 tries) | '..tostring(err))
   return
  end
  st.comp=c;st.made=st.made+1
  if st.made<=3 then deps.log('COLOURS: post-process part made (made again after each level load) | times='..st.made) end
 end
 if st.applied==want then return end
 local ok,err=pcall(M.write,st.comp,s)
 if ok then
  st.applied=want;st.writes=st.writes+1
  if st.writes<=6 then deps.log(string.format('COLOURS: %s | saturation=%.2f | contrast=%.2f (1 = the game\'s own; multiplied with the level\'s own look)',s.on and 'on' or 'off',s.saturation,s.contrast)) end
 else
  st.write_fails=st.write_fails+1
  if st.write_fails<=3 then deps.log('COLOURS: could not be written | '..tostring(err)) end
  if st.write_fails>=3 then st.applied=want end -- stop trying until the values change
 end
end

return M
