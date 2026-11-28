-- One-time, guarded recovery of the user's confirmed current HUD fits.
-- This module writes no weapon/hand profiles and registers no tick callback.
local M={}
local destination="abiotic_jbusfield_hud_v22_arm_wrist_profiles.json"
local backup="abiotic_v38_29_59_hud_before_recovery.json"
local marker="abiotic_v38_29_59_hud_recovery_complete.json"
local repairs={
    ["afjb_v3_hotbar_location"]={old={-2.799999952316284,7.400000095367432,-14.800000190734863},recovered={0.800000011920929,-11.699999809265137,4.400000095367432}},
    ["afjb_v3_hotbar_rotation"]={old={17.0,89.0,-92.0},recovered={-81.0,90.0,-92.0}},
    ["afjb_v3_hotbar_scale"]={old=0.049,recovered=0.049},
    ["afjb_v5_temperature_location"]={old={7.300000190734863,-0.4000000059604645,6.5},recovered={6.5,5.0,7.400000095367432}},
    ["afjb_v5_temperature_rotation"]={old={15.0,93.0,-91.0},recovered={-81.0,90.0,-92.0}},
    ["afjb_v5_temperature_scale"]={old=0.057,recovered=0.05700000002980232},
}
local function same(a,b)
    if type(a)~=type(b) then return false end
    if type(a)~="table" then return a==b end
    for k,v in pairs(a) do if not same(v,b[k]) then return false end end
    for k in pairs(b) do if a[k]==nil then return false end end
    return true
end
function M.run(json,log)
    if not json then return false end
    local function read(name)
        local ok,v=pcall(json.load_file,name)
        return ok and type(v)=="table" and v or nil
    end
    local function write(name,v)
        local ok,result=pcall(json.dump_file,name,v,4)
        if not ok or result==false then log("HUD RECOVERY SAVE FAILED: "..name);return false end
        return true
    end
    if read(marker) then return true end
    local current=read(destination)
    if not current then return false end
    -- Write backup first, and never replace an existing backup on a retry.
    if not read(backup) and not write(backup,current) then return false end
    local changed=0
    for key,repair in pairs(repairs) do
        -- A newer manual edit wins. Only the known stale V58 values qualify.
        if same(current[key],repair.old) then current[key]=repair.recovered;changed=changed+1 end
    end
    if changed>0 and not write(destination,current) then return false end
    if not write(marker,{version=59,repaired_fields=changed}) then return false end
    log("HUD RECOVERY: fields="..changed.."; newer edits preserved; stale panel keys ignored")
    return true
end
return M
