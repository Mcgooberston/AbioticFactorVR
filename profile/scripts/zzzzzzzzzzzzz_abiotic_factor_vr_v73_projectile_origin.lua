if not pcall(require,"libs/abiotic_build") or type(rawget(_G,"AFVR_LOG_INFO"))~="function" then rawset(_G,"AFVR_LOG_INFO",function(s) uevr.params.functions.log_info(s) end) end -- V344: one log for every script (libs/abiotic_build.lua)
-- V38.29.74 intentionally replaces the V73 loader at the SAME filename.
-- Do not hook GameplayStatics spawn functions: controllers.spawn_actor calls
-- them from inside Lua callbacks, reentering LuaVR's lock and blocking loading.
-- Full game/UEVR restart is required to clear hooks installed by an earlier run.
local shared=_G.AbioticFactorVR_V38
if type(shared)=='table' then shared.projectile_origin=nil end
AFVR_LOG_INFO('[AbioticVR-V38.29.74] Projectile spawn hooks DISABLED: loading reentrancy regression removed; source muzzle and visual barrel fixes retained.')
