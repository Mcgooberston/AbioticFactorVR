-- Convert a thumbstick direction to short D-pad holds with a repeat delay.
-- Caller applies the chosen XInput bit only while the death menu is active.
local M={}
function M.new()
    local self={direction=nil,hold_until=0,next_repeat=0,pulses=0}
    function self:reset()
        self.direction=nil;self.hold_until=0;self.next_repeat=0
    end
    function self:read(x,y,now)
        x=tonumber(x) or 0;y=tonumber(y) or 0;now=tonumber(now) or 0
        local direction=nil
        if math.max(math.abs(x),math.abs(y))>=18000 then
            if math.abs(y)>=math.abs(x) then direction=y>0 and "up" or "down"
            else direction=x>0 and "right" or "left" end
        end
        if direction==nil then self:reset();return nil end
        if direction~=self.direction or now>=self.next_repeat then
            self.direction=direction;self.hold_until=now+0.10
            self.next_repeat=now+0.35;self.pulses=self.pulses+1
        end
        return now<self.hold_until and direction or nil
    end
    return self
end
return M
