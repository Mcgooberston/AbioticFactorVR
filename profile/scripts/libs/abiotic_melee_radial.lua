-- Radial motion relative to the HMD separates an inward preparation pull
-- from an outward strike. Both raw poses share one OpenXR tracking space.
local M={}
function M.new(vr)
    local self={head=UEVR_Vector3f.new(),right=UEVR_Vector3f.new(),
        hq=UEVR_Quaternionf.new(),rq=UEVR_Quaternionf.new(),
        previous=nil,speed=nil,errors=0,backstroke_rejects=0,
        travel_rejects=0,travel_cm=0,travel_speed_cm_s=0,
        elapsed=0,travel_samples={},travel_next=1,travel_count=0}
    for i=1,24 do self.travel_samples[i]={x=0,y=0,z=0,t=0} end
    function self:reset()
        self.previous=nil;self.speed=nil;self.travel_cm=0
        self.travel_speed_cm_s=0;self.elapsed=0;self.travel_next=1;self.travel_count=0
    end
    function self:sample(delta)
        if not delta or delta<=0 or delta>0.080 then self:reset();return nil end
        local ok=pcall(function()
            vr.get_pose(vr.get_hmd_index(),self.head,self.hq)
            vr.get_pose(require('libs/abiotic_handedness').right_index(vr),self.right,self.rq)
        end)
        if not ok then self.errors=self.errors+1;self:reset();return nil end
        local x=(self.right.x or self.right.X)-(self.head.x or self.head.X)
        local y=(self.right.y or self.right.Y)-(self.head.y or self.head.Y)
        local z=(self.right.z or self.right.Z)-(self.head.z or self.head.Z)
        if type(x)~="number" or type(y)~="number" or type(z)~="number"
            or x~=x or y~=y or z~=z then self.errors=self.errors+1;self:reset();return nil end
        local distance=math.sqrt(x*x+y*y+z*z)
        if distance>10 or distance<0.01 then self:reset();return nil end
        local previous=self.previous
        self.previous=distance
        self.speed=previous and (distance-previous)*100/delta or nil
        self.elapsed=self.elapsed+delta
        local candidate=0
        -- Translation is measured from the raw grip relative to the HMD.
        -- Rotation of a stationary controller does not change this position.
        for i=1,self.travel_count do
            local h=self.travel_samples[i]
            local age=self.elapsed-h.t
            if age>=0.075 and age<=0.165 then
                local dx=x-h.x;local dy=y-h.y;local dz=z-h.z
                local travel=math.sqrt(dx*dx+dy*dy+dz*dz)*100
                if travel>candidate then candidate=travel end
            end
        end
        self.travel_cm=candidate
        self.travel_speed_cm_s=candidate/0.13
        local h=self.travel_samples[self.travel_next]
        h.x=x;h.y=y;h.z=z;h.t=self.elapsed
        self.travel_next=self.travel_next%24+1
        self.travel_count=math.min(24,self.travel_count+1)
        return self.speed
    end
    function self:allows_strike(speed,min_travel)
        if speed~=nil and speed< -30.0 then
            self.backstroke_rejects=self.backstroke_rejects+1
            return false
        end
        if self.travel_cm<(min_travel or 12) then
            self.travel_rejects=self.travel_rejects+1
            return false
        end
        return true
    end
    return self
end
return M
