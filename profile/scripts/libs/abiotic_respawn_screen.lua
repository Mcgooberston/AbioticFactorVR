-- Only a viewport root's class may claim the death-menu input mode. Button
-- instance names are reused elsewhere and must never disable the VR cursor.
local M={}
function M.matches(class_name)
    local name=string.lower(tostring(class_name or "")):gsub("[^%w]","")
    if name=="" or name:find("button",1,true) or name:find("slot",1,true)
        or name:find("entry",1,true) or name:find("tooltip",1,true) then return false end
    return name:find("respawnscreen",1,true)~=nil
        or name:find("respawnmenu",1,true)~=nil
        or name:find("respawnpanel",1,true)~=nil
        or name:find("deathscreen",1,true)~=nil
        or name:find("deathmenu",1,true)~=nil
        or name:find("deathpanel",1,true)~=nil
        or name:find("spawnselection",1,true)~=nil
        or name:find("revivescreen",1,true)~=nil
        or name:match("^w[bp]*respawnc$")~=nil
        or name:match("^w[bp]*deathc$")~=nil
end
return M
