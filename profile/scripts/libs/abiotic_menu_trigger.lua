-- One pointer-held press across repeated XInput polls in the same frame.
-- UEVR can deliver a freshly sampled trigger and a previously consumed zero
-- within one frame; two frames with no high sample are needed to release.
local M={}
function M.new()
    local self={held=false,last_high_frame=-1000,guarded_zero_polls=0}
    function self:read(value,frame)
        value=tonumber(value) or 0
        frame=tonumber(frame) or 0
        if value>=128 then
            self.last_high_frame=frame;self.held=true
        elseif self.held and value<=96 then
            if frame-self.last_high_frame>=2 then self.held=false
            else self.guarded_zero_polls=self.guarded_zero_polls+1 end
        end
        return self.held
    end
    function self:reset() self.held=false;self.last_high_frame=-1000 end
    return self
end
return M
