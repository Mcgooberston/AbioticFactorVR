-- Compare live relative properties so game-side drift still gets repaired.
local M={}
function M.apply(component,location,rotation,scale,read,set)
    local wrote=0
    local function close(a,b,angle)
        a,b=tonumber(a),tonumber(b)
        if not a or not b or a~=a or b~=b then return false end
        local diff=a-b
        if angle then diff=(diff+180)%360-180 end
        return math.abs(diff)<=(angle and 0.01 or 0.0001)
    end
    for _,s in ipairs({{'location','RelativeLocation',location,{'X','Y','Z'}},
        {'rotation','RelativeRotation',rotation,{'Pitch','Yaw','Roll'}},
        {'scale','RelativeScale3D',scale,{'X','Y','Z'}}}) do
        if s[3] then
            local live=read(component,s[2]);local match=live~=nil
            if match then for _,axis in ipairs(s[4]) do
                if not close(live[axis],s[3][axis],s[1]=='rotation') then match=false;break end
            end end
            if not match then set[s[1]](component,s[3]);wrote=wrote+1 end
        end
    end
    return wrote
end
return M
