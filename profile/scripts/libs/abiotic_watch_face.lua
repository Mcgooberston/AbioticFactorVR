-- Fit the widget centre to a local watch socket or its actual mesh surface.
-- Authored face rotation/scale stay intact; remote source translations are dropped.
local M={}
function M.fit(authored,bounds,normal,socket)
    if not authored or not bounds or not bounds.Origin or not bounds.BoxExtent then return nil end
    local location,origin
    if socket then location={X=socket.X,Y=socket.Y,Z=socket.Z};origin='watch_face_socket'
    else
        local n=normal;local length=math.sqrt(n.X*n.X+n.Y*n.Y+n.Z*n.Z)
        if length<0.00001 or length~=length then return nil end
        n={X=n.X/length,Y=n.Y/length,Z=n.Z/length}
        local c,e=bounds.Origin,bounds.BoxExtent
        local distance=math.abs(n.X)*e.X+math.abs(n.Y)*e.Y+math.abs(n.Z)*e.Z+0.02
        location={X=c.X+n.X*distance,Y=c.Y+n.Y*distance,Z=c.Z+n.Z*distance};origin='watch_mesh_surface'
    end
    for _,v in pairs(location) do if v~=v or math.abs(v)>10000 then return nil end end
    return {location=location,rotation=authored.rotation,scale=authored.scale},origin
end
return M
