-- Event-only mesh fit. Keep the visible wrist at a controller-local point,
-- even when the mesh's skeleton root is elsewhere in component space.
-- UEVR owns the historical orientation on the grip state. The mesh child
-- stays identity; no OpenXR-to-Unreal Euler conversion is needed here.
local M={basis={Pitch=0,Yaw=0,Roll=0}}
local function xyz(v)
    if not v then return end
    local x,y,z=tonumber(v.X),tonumber(v.Y),tonumber(v.Z)
    if not x or not y or not z or x~=x or y~=y or z~=z
        or math.abs(x)>100000 or math.abs(y)>100000 or math.abs(z)>100000 then return end
    return x,y,z
end
function M.location(wrist,scale,fit,rotation)
    local x,y,z=xyz(wrist)
    local scale_x,scale_y,scale_z=xyz(scale)
    local fx,fy,fz=xyz(fit)
    if not x or not scale_x or not fx then return nil end
    local r=rotation or M.basis
    local p,yaw,roll=math.rad(r.Pitch),math.rad(r.Yaw),math.rad(r.Roll)
    local cp,sp,cy,sy,cr,sr=math.cos(p),math.sin(p),math.cos(yaw),math.sin(yaw),math.cos(roll),math.sin(roll)
    x,y,z=x*scale_x,y*scale_y,z*scale_z
    -- Unreal's rotator basis, applied to the scaled component-space wrist.
    local rx=cp*cy*x+(sr*sp*cy-cr*sy)*y-(cr*sp*cy+sr*sy)*z
    local ry=cp*sy*x+(sr*sp*sy+cr*cy)*y+(cy*sr-cr*sp*sy)*z
    local rz=sp*x-sr*cp*y+cr*cp*z
    return {X=fx-rx,Y=fy-ry,Z=fz-rz}
end
function M.is_small_mount(wrist,scale)
    local p=M.location(wrist,scale,{X=0,Y=0,Z=0})
    return p~=nil and p.X*p.X+p.Y*p.Y+p.Z*p.Z<=225
end
return M
