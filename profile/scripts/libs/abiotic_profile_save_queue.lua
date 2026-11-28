-- Coalesce editor drags; visuals update immediately, JSON writes settle later.
local M={}
function M.new(write,log)
    local self={pending={},time=0,writes=0,coalesced=0}
    function self:put(path,value)
        local p=self.pending[path]
        if p then self.coalesced=self.coalesced+1 else p={first=self.time};self.pending[path]=p end
        p.value=value;p.changed=self.time
        return true
    end
    function self:flush(force)
        for path,p in pairs(self.pending) do
            if force or self.time-p.changed>=0.35 or self.time-p.first>=1 then
                local ok,result=pcall(write,path,p.value)
                if ok and result~=false then self.pending[path]=nil;self.writes=self.writes+1
                else
                    p.first=self.time;p.changed=self.time
                    log('PROFILE SAVE FAILED: '..path..' | '..tostring(result))
                end
            end
        end
    end
    function self:tick(delta)
        if next(self.pending)==nil then return end
        self.time=self.time+math.max(0,tonumber(delta) or 0);self:flush(false)
    end
    return self
end
return M
