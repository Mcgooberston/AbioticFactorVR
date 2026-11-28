-- Read-only, low-rate hand-fit math. Never changes tracking or mesh transforms.
local M={}
local function number(v,k)
    local n=tonumber(v and (v[k] or v[string.lower(k)]))
    if n and n==n and math.abs(n)<10000000 then return n end
end
local function point(v)
    local x,y,z=number(v,"X"),number(v,"Y"),number(v,"Z")
    if x and y and z then return {x=x,y=y,z=z} end
end
local function relative(a,b)
    return {x=a.x-b.x,y=a.y-b.y,z=a.z-b.z}
end
local function length(v)
    return math.sqrt(v.x*v.x+v.y*v.y+v.z*v.z)
end
-- Compare scalar distances: runtime and Unreal axes differ, but their lengths
-- must agree after unit/scale conversion. Render camera is one eye, so a small
-- IPD/sampling difference is expected; this is evidence, not an auto-correction.
function M.measure_origin(native_head,native_grip,camera,world_grip,units_per_meter)
    local head,raw,eye,grip=point(native_head),point(native_grip),point(camera),point(world_grip)
    local units=tonumber(units_per_meter)
    if not head or not raw or not eye or not grip or not units
        or units~=units or units<=0 or units>100000 then return nil end
    local runtime_cm=length(relative(raw,head))*100
    local rendered_cm=length(relative(grip,eye))*100/units
    return {runtime_cm=runtime_cm,rendered_cm=rendered_cm,
        difference_cm=rendered_cm-runtime_cm,units_per_meter=units}
end
function M.describe_origin(sample)
    if not sample then return "\n  Origin comparison: unavailable (pose or scale read failed)" end
    return string.format("\n  Native head to grip: %.1f cm\n  Rendered eye to grip: %.1f cm\n  Distance difference: %+.1f cm (eye/sampling tolerance applies)\n  Unreal units per meter: %.2f",
        sample.runtime_cm,sample.rendered_cm,sample.difference_cm,sample.units_per_meter)
end
function M.measure(grip_pose,root_pose,wrist_pose,forward,forward_cm,automatic)
    local grip,root,wrist=point(grip_pose),point(root_pose),point(wrist_pose)
    if not grip or not root then return nil end
    local sample={grip=grip,root=root,wrist=wrist,root_from_grip=relative(root,grip)}
    if wrist then
        sample.wrist_from_root=relative(wrist,root)
        sample.wrist_from_grip=relative(wrist,grip)
    end
    if automatic then
        local fx,fy=number(forward,"X"),number(forward,"Y")
        local shift=tonumber(forward_cm)
        if fx and fy and shift and shift==shift and math.abs(shift)<=80 then
            local magnitude=math.sqrt(fx*fx+fy*fy)
            if magnitude>=0.8 and magnitude<=1.2 then
                local expected={x=grip.x+shift*fx/magnitude,
                    y=grip.y+shift*fy/magnitude,z=grip.z}
                sample.target_error=length(relative(root,expected))
            end
        end
    end
    return sample
end
local function xyz(v)
    return v and string.format("%.1f, %.1f, %.1f",v.x,v.y,v.z) or "unavailable"
end
function M.describe(name,sample,mode)
    if not sample then return name..": waiting for tracked hand and grip" end
    return name.." (cm)"
        .."\n  Controller grip: "..xyz(sample.grip)
        .."\n  Visual root: "..xyz(sample.root)
        .."\n  Visible wrist bone: "..xyz(sample.wrist)
        .."\n  Root minus grip: "..xyz(sample.root_from_grip)
        .."\n  Wrist minus root: "..xyz(sample.wrist_from_root)
        .."\n  Wrist minus grip: "..xyz(sample.wrist_from_grip)
        .."\n  Root target error: "..(mode=="automatic" and
            (sample.target_error and string.format("%.2f cm",sample.target_error) or "basis unavailable")
            or (mode=="controller" and "controller-local fit; see root minus grip"
                or (mode=="rebase" and "world rebase mode" or "custom fit mode")))
end
return M
