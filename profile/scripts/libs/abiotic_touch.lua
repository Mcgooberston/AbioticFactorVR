-- V156: press things with your right index finger. Pure logic.
-- depth: cm the fingertip is in front of the surface (0 = on it, negative =
-- pushed through). One press per push: pull the finger back to press again.
local M={}
M.PRESS_CM=0.8     -- touching (or through) the surface
M.RELEASE_CM=2.5   -- pulled back far enough for the next press
M.HOVER_CM=6.0     -- close enough that the finger aims the cursor
M.DEEPEST_CM=-6.0  -- further through than this is not a touch (hand inside the panel)
M.REPEAT=0.18      -- seconds between presses at least

function M.new()
 local self={down=false,last=-1,presses=0,hover=false}
 -- returns 'press' once when the finger reaches the surface
 function self:update(depth,t)
  t=tonumber(t) or 0
  if depth==nil or depth<M.DEEPEST_CM or depth>M.HOVER_CM then
   self.hover=false
   if depth==nil or depth>M.RELEASE_CM or depth<M.DEEPEST_CM then self.down=false end
   return nil
  end
  self.hover=true
  if self.down then
   if depth>M.RELEASE_CM then self.down=false end
   return nil
  end
  if depth<=M.PRESS_CM and t-self.last>=M.REPEAT then
   self.down=true;self.last=t;self.presses=self.presses+1
   return 'press'
  end
  return nil
 end
 return self
end

-- Signed depth of point p in front of a flat panel (centre c, normal n), on
-- the side the viewer v is on; and whether p is over the panel.
-- right/up: the panel's axes; w/h: its size (cm).

return M
