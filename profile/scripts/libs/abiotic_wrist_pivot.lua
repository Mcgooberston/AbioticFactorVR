-- V38.29.29: split fitting translation from live controller rotation.
-- UEVR UObjectHook.cpp uses grip position and AIM rotation, then computes:
-- p = p_grip + C * (V * R * q_aim * inverse(B) * location_offset).
-- B is this mod's fixed -90-degree Z rotation_offset. Set location_offset to
-- B * inverse(q_aim) * q_neutral * inverse(B) * saved_fit, giving a translation
-- independent of q_aim. Native orientation, grip position, world origin and
-- locomotion remain UEVR-owned. Never write a component's world transform.
local M = {}
local function rotate(x,y,z,w,vx,vy,vz)
    local tx,ty,tz=2*(y*vz-z*vy),2*(z*vx-x*vz),2*(x*vy-y*vx)
    return vx+w*tx+y*tz-z*ty,vy+w*ty+z*tx-x*tz,vz+w*tz+x*ty-y*tx
end
local function finite(v) return type(v)=="number" and v==v and math.abs(v)<1e20 end
function M.new(vr, callbacks, logger, dispatch)
    local self={enabled=false,supported=false,updates=0,failures=0,captures=0,smoothing_repairs=0,
        close_fit_updates=0,close_fit_active=0,reach_pose_reads=0,hands={},reach_head=UEVR_Vector3f.new(),
        reach_quat=UEVR_Quaternionf.new(),reach_valid=false}
    for hand=0,1 do
        self.hands[hand]={fit={X=0,Y=0,Z=0},pos=UEVR_Vector3f.new(),
            quat=UEVR_Quaternionf.new(),out=UEVR_Vector3f.new(),
            grip=UEVR_Vector3f.new(),grip_quat=UEVR_Quaternionf.new(),reach_scale=1,
            rx=0,ry=0,rz=0}
    end
    -- Some builds expose get_aim_pose in the C API but omit its Lua binding.
    -- The helper returns the exact current native pose synchronously. Never
    -- substitute get_pose: that API returns GRIP orientation in build 74b76bc.
    self.pose_source=vr.get_aim_pose~=nil and "lua_aim_pose" or "unavailable"
    self.native_ready=false
    if self.pose_source=="unavailable" and callbacks.on_lua_event~=nil and dispatch~=nil then
        callbacks.on_lua_event(function(name,data)
            if name=="AFVR29_AIM_READY" and data=="1" then self.native_ready=true end
            if name~="AFVR29_AIM_POSE" then return end
            local hand,x,y,z,w=tostring(data):match("^(%d) ([^ ]+) ([^ ]+) ([^ ]+) ([^ ]+)$")
            hand=tonumber(hand)
            local h=hand and self.hands[hand]
            if not h or not h.awaiting_pose then return end
            x=tonumber(x);y=tonumber(y);z=tonumber(z);w=tonumber(w)
            if not (finite(x) and finite(y) and finite(z) and finite(w)) then return end
            h.quat.x=x;h.quat.y=y;h.quat.z=z;h.quat.w=w
            h.pose_ready=true
        end)
        local ok=pcall(dispatch,"AFVR29_AIM_PING","")
        if ok and self.native_ready then self.pose_source="native_aim_bridge" end
    end
    function self:target(h)
        if not h.ref then return end
        -- inverse(B) rotates +90 degrees about Z.
        local x,y,z=rotate(h.ref.x,h.ref.y,h.ref.z,h.ref.w,-h.fit.Y,h.fit.X,h.fit.Z)
        -- Only compress outward reach. Keep the calibrated lateral and vertical
        -- placement; scaling the whole vector shifted both hands sideways.
        local outward=math.max(0,x*h.rx+y*h.ry+z*h.rz)
        local remove=outward*(1-h.reach_scale)
        h.tx=x-remove*h.rx;h.ty=y-remove*h.ry;h.tz=z-remove*h.rz
    end
    function self:sample_reach(hand,h)
        if not self.reach_valid then return end
        local index=hand==0 and require('libs/abiotic_handedness').left_index(vr) or require('libs/abiotic_handedness').right_index(vr)
        local ok=pcall(vr.get_pose,index,h.grip,h.grip_quat)
        if not ok then return end
        local dx=(h.grip.x or h.grip.X)-(self.reach_head.x or self.reach_head.X)
        local dy=(h.grip.y or h.grip.Y)-(self.reach_head.y or self.reach_head.Y)
        local dz=(h.grip.z or h.grip.Z)-(self.reach_head.z or self.reach_head.Z)
        if not (finite(dx) and finite(dy) and finite(dz)) then return end
        local distance=math.sqrt(dx*dx+dy*dy+dz*dz)
        if distance<0.08 or distance>2 then return end
        -- At normal reach the user's fit is exact. Near the chest, taper
        -- the large fit so the palm converges on the real controller position.
        local u=math.max(0,math.min(1,(distance-0.32)/0.33))
        local scale=u*u*(3-2*u)
        h.rx=dx/distance;h.ry=dy/distance;h.rz=dz/distance
        if scale<0.99 then self.close_fit_active=self.close_fit_active+1 end
        h.reach_scale=scale;self:target(h);self.close_fit_updates=self.close_fit_updates+1
    end
    function self:write(h,x,y,z)
        if not h.state then return false end
        if h.lx and math.abs(h.lx-x)<1e-6 and math.abs(h.ly-y)<1e-6 and math.abs(h.lz-z)<1e-6 then return true end
        h.out.x=x;h.out.y=y;h.out.z=z
        h.state:set_location_offset(h.out)
        h.lx=x;h.ly=y;h.lz=z
        self.updates=self.updates+1
        return true
    end
    function self:sample(hand,h)
        local index=hand==0 and require('libs/abiotic_handedness').left_index(vr) or require('libs/abiotic_handedness').right_index(vr)
        h.quat.x=0;h.quat.y=0;h.quat.z=0;h.quat.w=0
        if self.pose_source=="native_aim_bridge" then
            h.pose_ready=false;h.awaiting_pose=true
            local ok,err=pcall(dispatch,"AFVR29_AIM_REQUEST",hand==0 and "0" or "1")
            h.awaiting_pose=false
            if not ok then error(err) end
            if not h.pose_ready then return nil end
        else vr.get_aim_pose(index,h.pos,h.quat) end
        local x,y,z,w=h.quat.x,h.quat.y,h.quat.z,h.quat.w
        if not (finite(x) and finite(y) and finite(z) and finite(w)) then return nil end
        local n=x*x+y*y+z*z+w*w
        if n<0.5 or n>1.5 then return nil end
        n=1/math.sqrt(n)
        return x*n,y*n,z*n,w*n
    end
    function self:update(hand)
        local h=self.hands[hand]
        if not h.state then return end
        if not self.enabled then self:write(h,h.fit.X,h.fit.Y,h.fit.Z);return end
        if h.fit.X==0 and h.fit.Y==0 and h.fit.Z==0 then
            self:write(h,0,0,0)
            return
        end
        self:sample_reach(hand,h)
        local x,y,z,w=self:sample(hand,h)
        if not x then self.failures=self.failures+1;return end
        if not h.ref then
            h.ref={x=x,y=y,z=z,w=w};self:target(h);self.captures=self.captures+1
        end
        local vx,vy,vz=rotate(-x,-y,-z,w,h.tx,h.ty,h.tz)
        -- B rotates -90 degrees about Z.
        self:write(h,vy,-vx,vz)
    end
    function self:bind(hand,state,fit)
        local h=self.hands[hand]
        if h.state~=state then h.state=state;h.lx=nil end
        if h.fit.X~=fit.X or h.fit.Y~=fit.Y or h.fit.Z~=fit.Z then
            h.fit.X=fit.X;h.fit.Y=fit.Y;h.fit.Z=fit.Z;self:target(h)
        end
        -- The early stereo callback owns dynamic offsets; UI/game ticks cannot
        -- replace them with a constant offset between render passes.
        if not self.enabled then self:write(h,fit.X,fit.Y,fit.Z)
        else self:ensure_smoothing() end
        return true
    end
    function self:unbind()
        for hand=0,1 do self.hands[hand].state=nil;self.hands[hand].lx=nil end
        -- Neutral reference survives death, possession and level travel.
    end
    function self:restore_neutral(hand,value)
        local h=self.hands[hand]
        if not h or (type(value)~="table" and type(value)~="userdata") then return false end
        local x,y,z,w
        if type(value)=="table" and #value>=4 then
            x,y,z,w=tonumber(value[1]),tonumber(value[2]),tonumber(value[3]),tonumber(value[4])
        else
            x,y,z,w=tonumber(value.x or value.X),tonumber(value.y or value.Y),
                tonumber(value.z or value.Z),tonumber(value.w or value.W)
        end
        if not (finite(x) and finite(y) and finite(z) and finite(w)) then return false end
        local n=x*x+y*y+z*z+w*w
        if n<0.5 or n>1.5 then return false end
        n=1/math.sqrt(n);h.ref={x=x*n,y=y*n,z=z*n,w=w*n}
        self:target(h)
        return true
    end
    function self:ensure_smoothing()
        if not self.enabled then return end
        local now=os.clock()
        if now-(self.smoothing_last_check or -100)<0.75 then return end
        self.smoothing_last_check=now
        local ok,value=pcall(function() return vr:get_mod_value("UObjectHook_AttachLerpEnabled") end)
        if ok and value~="false" and value~="0" then
            local fixed=pcall(vr.set_mod_value,"UObjectHook_AttachLerpEnabled","false")
            if fixed then
                self.smoothing_repairs=self.smoothing_repairs+1
                logger("HAND PIVOT: native attachment smoothing re-enabled externally; restored direct tracking")
            end
        end
    end
    function self:set_neutral(hand)
        local h=self.hands[hand]
        if not self.enabled or not h.state then return false end
        local x,y,z,w=self:sample(hand,h)
        if not x then return false end
        h.ref={x=x,y=y,z=z,w=w};self:target(h);self.captures=self.captures+1
        self:update(hand)
        logger("HAND PIVOT: "..(hand==0 and "LEFT" or "RIGHT").." neutral pose captured | other_hand_untouched=true")
        return true
    end
    function self:set_enabled(enabled)
        enabled=enabled==true and self.supported
        if enabled==self.enabled then return self.enabled end
        if enabled then
            -- Native attachment lerp would use a different q from get_aim_pose.
            local ok=pcall(function()
                self.old_lerp=vr:get_mod_value("UObjectHook_AttachLerpEnabled")
                vr.set_mod_value("UObjectHook_AttachLerpEnabled","false")
                local value=vr:get_mod_value("UObjectHook_AttachLerpEnabled")
                assert(value=="false" or value=="0", "cannot disable native attachment lerp")
            end)
            if not ok then
                if self.old_lerp~=nil then pcall(vr.set_mod_value,"UObjectHook_AttachLerpEnabled",self.old_lerp) end
                self.old_lerp=nil
                self.failures=self.failures+1
                logger("HAND PIVOT: unavailable; attachment smoothing could not be disabled")
                return false
            end
        elseif self.old_lerp~=nil then
            pcall(vr.set_mod_value,"UObjectHook_AttachLerpEnabled",self.old_lerp)
            self.old_lerp=nil
        end
        self.enabled=enabled
        for hand=0,1 do
            local h=self.hands[hand];h.lx=nil
            if not enabled and h.state then self:write(h,h.fit.X,h.fit.Y,h.fit.Z) end
        end
        return self.enabled
    end
    self.supported=callbacks.on_early_calculate_stereo_view_offset~=nil
        and self.pose_source~="unavailable"
    logger("HAND PIVOT COMPAT: early_stereo="..tostring(callbacks.on_early_calculate_stereo_view_offset~=nil)
        .." | pose_source="..self.pose_source.." | native_bridge_ready="..tostring(self.native_ready))
    if self.supported then
        callbacks.on_early_calculate_stereo_view_offset(function(_device,view_index)
            -- Match UObjectHook's native attachment pass. Early callbacks run
            -- before UObjectHook's pre callback, using the same current pose.
            if not self.enabled or (view_index+1)%2~=0 then return end
            if self.hands[0].fit.X~=0 or self.hands[0].fit.Y~=0 or self.hands[0].fit.Z~=0
                or self.hands[1].fit.X~=0 or self.hands[1].fit.Y~=0 or self.hands[1].fit.Z~=0 then
                self.reach_valid=pcall(vr.get_pose,vr.get_hmd_index(),self.reach_head,self.reach_quat)
                self.reach_pose_reads=self.reach_pose_reads+1
            else self.reach_valid=false end
            for hand=0,1 do
                local ok,err=pcall(self.update,self,hand)
                if not ok then
                    self.failures=self.failures+1
                    if not self.error_logged then logger("HAND PIVOT: update failed: "..tostring(err));self.error_logged=true end
                end
            end
        end)
    else logger("HAND PIVOT: tracking compatibility unavailable; ensure plugins/abiotic_aim_bridge.dll is installed; legacy offsets retained") end
    return self
end
return M
