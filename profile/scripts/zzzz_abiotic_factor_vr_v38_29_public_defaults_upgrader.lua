-- Abiotic Factor VR V38.29.16 DIRECT BUILD - legacy upgrader neutralizer
-- The runtime files are already patched directly. This filename intentionally
-- remains so copying the new scripts folder over an older install disables the
-- failed self-modifying V38.29.x updater instead of leaving it behind.
local function log(m)
    local s="[AbioticFactorVR-V38.29.16-DirectBuild] "..tostring(m)
    local ok=pcall(function() uevr.params.functions.log_info(s) end)
    if not ok then print(s) end
end
log("Legacy upgrader disabled; direct runtime scripts are installed. No source patching is attempted.")
