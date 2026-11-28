-- V221: graphics for VR, sent as console COMMANDS.
--
-- V205 set the game's quality groups (sg.*) through UEVR's console-variable
-- objects. Player: "saw zero change in performance". The log showed why: every
-- value read back as 0 ("sg.EffectsQuality 0->0 (REFUSED, wanted 1)") - on this
-- engine (UE 5.4) UEVR's console-variable reads return garbage, and the sg.*
-- groups are the lowest-priority way to set anything (the game's own settings
-- override them). So nothing was ever applied.
--
-- Now: the individual renderer switches (r.*) are sent as console commands
-- (uevr.api:execute_command), which the engine takes at console priority - the
-- highest. Nothing is read back. To see that commands arrive, the Public Page
-- has a test that makes the picture blurry for a few seconds.
--
-- For this session only; the game's saved video settings are not written.
-- "The game's own" sends the engine's usual values back for what was changed;
-- restarting the game restores everything exactly.
local M={VERSION='V280'}
-- V264: a fourth choice between "Balanced" and "Max FPS" (asked for: Balanced runs
-- almost like the game's own settings, Max FPS is very good, something in between).
-- "Faster" keeps bounce lighting (what Max FPS switches off, and what makes rooms
-- look lit) but at its cheapest: fewer probes, the coarse scene only, no fine
-- contact shading; everything else is close to Max FPS. The Lumen values are the
-- engine's own "High" quality group (BaseScalability.ini, UE 5.4) or one step
-- below it; nothing is invented.
M.LABELS={"The game's own settings","Balanced: lighter lighting, no fog, no lens effects",
 "Faster: bounce lighting kept, at its cheapest","Max FPS: no bounce lighting, no reflections"}
M.CHOICES=4
-- name, engine default, Balanced, Faster, Max FPS
M.SWITCHES={
 {'r.DynamicGlobalIlluminationMethod',1,1,1,0},                        -- bounce lighting (Lumen): the biggest cost
 {'r.Lumen.DiffuseIndirect.Allow',1,1,1,0},
 {'r.Lumen.ScreenProbeGather.DownsampleFactor',16,32,64,32},           -- cheaper bounce lighting while it is on (64 is the engine's limit)
 {'r.Lumen.ScreenProbeGather.RadianceCache.ProbeResolution',32,16,8,16},
 {'r.Lumen.ScreenProbeGather.RadianceCache.NumProbesToTraceBudget',300,300,100,300},
 {'r.Lumen.TraceMeshSDFs.Allow',1,1,0,1},                              -- trace the coarse scene only
 {'r.Lumen.ScreenProbeGather.ShortRangeAO',1,1,0,1},                   -- fine contact shading, a full-size pass per eye
 {'r.LumenScene.Radiosity.ProbeSpacing',4,4,8,4},
 {'r.LumenScene.Radiosity.HemisphereProbeResolution',4,4,3,4},
 {'r.Lumen.TranslucencyVolume.GridPixelSize',32,32,64,32},
 {'r.Lumen.TranslucencyVolume.TraceFromVolume',1,1,0,1},
 -- V269: three more from the GAME's own DefaultScalability.ini (FModel export): its Low, Medium
 -- and High bounce-lighting levels all set these; "Faster" now does too. The other columns
 -- carry the game's High value (surface cache) or the engine's default.
 {'r.LumenScene.SurfaceCache.CardCaptureRefreshFraction',0,0,0,0},       -- the game's own for Low..High (engine 0.125)
 {'r.Lumen.ScreenProbeGather.IrradianceFormat',0,0,1,0},                 -- 1 = the game's Medium/Low (cheaper)
 {'r.Lumen.ScreenProbeGather.ScreenTraces.HZBTraversal.FullResDepth',1,1,0,1}, -- 0 = the game's Medium/Low
 {'r.Lumen.Reflections.Allow',1,0,0,0},                                 -- ray-traced style reflections
 {'r.ReflectionMethod',1,1,1,0},
 {'r.SSR.Quality',3,0,0,0},                                             -- screen reflections (differ per eye in VR)
 {'r.VolumetricFog',1,0,0,0},
 {'r.VolumetricCloud',1,0,0,0},
 {'r.AmbientOcclusionLevels',-1,-1,-1,0},
 {'r.MotionBlurQuality',4,0,0,0},
 {'r.DepthOfFieldQuality',2,0,0,0},
 {'r.SceneColorFringeQuality',1,0,0,0},
 {'r.LensFlareQuality',2,0,0,0},
 {'r.BloomQuality',5,5,4,1},
 {'r.Shadow.Virtual.ResolutionLodBiasLocal',0,0,1,1},                   -- softer shadows from lamps (shadows stay on)
 {'r.ViewDistanceScale',1,1,0.9,0.8},
 {'r.SkeletalMeshLODBias',0,0,0,1},
}
M.PERCENT_MIN,M.PERCENT_MAX=50,100
-- V280: "sharpen up the game a bit more ... crisp visuals, without costing performance or if it
-- does just a little". A choice of its own, beside the graphics choice:
--  Crisp (default): the engine's own sharpening pass a step stronger (it already runs: free),
--   textures filtered at 16x at glancing angles and picked half a step sharper (next to free on
--   a modern card).
--  Extra crisp: the same, a little stronger, plus the anti-aliasing (TSR) keeping its history
--   at twice the size - the biggest gain for fine detail and for the wrist panels, and the
--   only part with a real cost (a slightly heavier anti-aliasing pass each frame).
-- Off sends the profile's usual values back once (sharpening 2.062 as in cvars_data.txt).
-- These reach everything drawn in the world. UEVR's own flat picture (floating menus, the
-- tablet) is not touched by them: it is as sharp as the game window is large.
M.SHARP_LABELS={'Off (as before)','Crisp: stronger sharpening, sharper textures (no real cost)','Extra crisp: also sharper anti-aliasing (small cost)'}
-- name, off, crisp, extra
M.SHARP={
 {'r.Tonemapper.Sharpen',2.062,2.9,3.3},
 {'r.MaxAnisotropy',8,16,16},
 {'r.MipMapLODBias',0,-0.5,-0.75},
 {'r.TSR.History.ScreenPercentage',100,100,200},
}
M.SHARP_DEFAULT=2
function M.sharp_level(v) v=tonumber(v);if not v then return M.SHARP_DEFAULT end;return math.max(1,math.min(#M.SHARP_LABELS,math.floor(v))) end
function M.sharp_commands(st,level)
 level=M.sharp_level(level)
 local out={}
 if level~=1 or st.sharp_touched then
  for _,sw in ipairs(M.SHARP) do out[#out+1]=sw[1]..' '..tostring(sw[level+1]) end
  st.sharp_touched=true
 end
 return out
end
local function fmt(v) if v==math.floor(v) then return string.format('%d',v) end;return tostring(v) end
function M.new() return {touched=false,percent_touched=false,sent=0} end
-- the commands for a choice (1..4) and a render size in percent (nil / 100 = leave it)
function M.commands(st,choice,percent)
 choice=math.max(1,math.min(M.CHOICES,math.floor(tonumber(choice) or 1)))
 local out={}
 if choice~=1 or st.touched then
  for _,sw in ipairs(M.SWITCHES) do out[#out+1]=sw[1]..' '..fmt(sw[choice+1]) end
  st.touched=choice~=1 or st.touched
 end
 percent=tonumber(percent)
 if percent then
  percent=math.max(M.PERCENT_MIN,math.min(M.PERCENT_MAX,math.floor(percent+0.5)))
  if percent<100 or st.percent_touched then out[#out+1]='r.ScreenPercentage '..fmt(percent);st.percent_touched=true end
 end
 return out
end
-- send(command) -> true when the call went through. Returns sent, failed.
function M.apply(st,choice,percent,send)
 local good,bad=0,0
 for _,cmd in ipairs(M.commands(st,choice,percent)) do
  local ok,res=pcall(send,cmd)
  if ok and res~=false then good=good+1 else bad=bad+1 end
 end
 st.sent=st.sent+good
 st.applied=choice
 return good,bad
end
return M
