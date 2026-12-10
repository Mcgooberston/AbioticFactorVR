if not pcall(require,"libs/abiotic_build") or type(rawget(_G,"AFVR_LOG_INFO"))~="function" then rawset(_G,"AFVR_LOG_INFO",function(s) uevr.params.functions.log_info(s) end) end -- V344: one log for every script (libs/abiotic_build.lua)
-- V344 note: kept on purpose (it replaces an older script of the same name in an existing install).
-- Abiotic Factor VR V38.29.16 DIRECT BUILD - legacy upgrader neutralizer
-- The runtime files are already patched directly. This filename intentionally
-- remains so copying the new scripts folder over an older install disables the
-- failed self-modifying V38.29.x updater instead of leaving it behind.
local function log(m)
    local s="[AbioticFactorVR-V38.29.16-DirectBuild] "..tostring(m)
    local ok=pcall(function() AFVR_LOG_INFO(s) end)
    if not ok then print(s) end
end
log("Legacy upgrader disabled; direct runtime scripts are installed. No source patching is attempted.")
