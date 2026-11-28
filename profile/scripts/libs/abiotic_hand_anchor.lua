-- Position each visual root from its own raw controller grip. The shared
-- forward displacement is a fixed world-space basis, not a wrist pivot.
local M={}
local function n(v,k) return tonumber(v and (v[k] or v[string.lower(k)])) end
local function finite(v) return v and v==v and math.abs(v)<10000000 end
function M.new()
    local self={applies=0,rejects=0,failures=0,aligned_samples=0,last_reason="waiting",gap={0,0},
        targets={{X=0,Y=0,Z=0},{X=0,Y=0,Z=0}}}
    function self:target(hand,root,grip,forward,distance_cm)
        local rx,ry,rz=n(root,"X"),n(root,"Y"),n(root,"Z")
        local gx,gy,gz=n(grip,"X"),n(grip,"Y"),n(grip,"Z")
        if not (finite(rx) and finite(ry) and finite(rz)
            and finite(gx) and finite(gy) and finite(gz)) then
            self.rejects=self.rejects+1;self.last_reason="missing_or_invalid_pose";return nil
        end
        local dx,dy,dz=gx-rx,gy-ry,gz-rz
        local distance=math.sqrt(dx*dx+dy*dy+dz*dz)
        if distance>80 then
            self.rejects=self.rejects+1;self.last_reason="root_grip_gap_over_80cm";return nil
        end
        self.gap[hand+1]=distance
        local shift=tonumber(distance_cm) or 0
        local fx,fy=n(forward,"X"),n(forward,"Y")
        if shift~=0 and not (finite(fx) and finite(fy)) then
            self.rejects=self.rejects+1;self.last_reason="player_forward_missing";return nil
        end
        local horizontal=shift~=0 and math.sqrt(fx*fx+fy*fy) or 1
        if horizontal<0.8 or horizontal>1.2 or not finite(shift) or math.abs(shift)>80 then
            self.rejects=self.rejects+1;self.last_reason="player_forward_invalid";return nil
        end
        local tx,ty,tz=gx+shift*(fx or 0)/horizontal,gy+shift*(fy or 0)/horizontal,gz
        if math.abs(tx-rx)<0.05 and math.abs(ty-ry)<0.05 and math.abs(tz-rz)<0.05 then
            self.aligned_samples=self.aligned_samples+1
            self.last_reason="root_already_on_target"
            return nil
        end
        local t=self.targets[hand+1]
        t.X=tx;t.Y=ty;t.Z=tz
        self.last_reason="raw_grip_world_target"
        return t
    end
    return self
end
return M
