-- V203: physical shield blocking - the numbers only (no engine calls here).
--
-- The shield is a plate: the box of its model, where the shield copy really is
-- on your left arm. You are three points: head, chest, belly. A threat is a
-- point (an enemy's body). The shield "covers" you from a threat when the
-- straight line from the threat to one of your points passes through the plate.
--
--   enemies near    -> the block is held only while the plate is between one of
--                      them and your head / chest / belly
--   nobody near     -> the block is held while the plate is in front of your
--                      head / chest / belly (so a trap or turret can be blocked)
--
-- Nothing is blocked because a shield is merely worn, and a shield at your
-- side does not cover your front.
local M={VERSION='V203'}
M.MARGIN_ON=5       -- cm added round the plate to start covering
M.MARGIN_HOLD=10    -- cm while already covering (no flicker at the rim)
M.RELEASE=0.15      -- s uncovered before the block is let go
M.RANGE=2500        -- cm: enemies further than this are not looked at
M.FRONT=150         -- cm: the "in front of you" line when nobody is near
M.CHEST=-28         -- cm below the head
M.BELLY=-52
M.THREAT_UP=15      -- cm above the enemy's middle (where arms and guns are)

-- turn v by the inverse of the unit quaternion q
local function unrotate(q,v)
 local x,y,z,w=-q.X,-q.Y,-q.Z,q.W
 local cx,cy,cz=y*v.Z-z*v.Y,z*v.X-x*v.Z,x*v.Y-y*v.X
 local dx,dy,dz=y*cz-z*cy,z*cx-x*cz,x*cy-y*cx
 return {X=v.X+2*(w*cx+dx),Y=v.Y+2*(w*cy+dy),Z=v.Z+2*(w*cz+dz)}
end
-- a world point in the plate's own space. tf={T={X,Y,Z},Q={X,Y,Z,W},S={X,Y,Z}}
function M.to_local(tf,p)
 local r=unrotate(tf.Q,{X=p.X-tf.T.X,Y=p.Y-tf.T.Y,Z=p.Z-tf.T.Z})
 local s=tf.S
 return {X=r.X/(s.X~=0 and s.X or 1),Y=r.Y/(s.Y~=0 and s.Y or 1),Z=r.Z/(s.Z~=0 and s.Z or 1)}
end
-- does the segment a->b (plate space) pass through the box origin +- (extent+pad)?
function M.segment_box(a,b,origin,extent,pad)
 local t0,t1=0,1
 for _,k in ipairs({'X','Y','Z'}) do
  local lo,hi=origin[k]-extent[k]-pad[k],origin[k]+extent[k]+pad[k]
  local s,dd=a[k],b[k]-a[k]
  if math.abs(dd)<1e-9 then
   if s<lo or s>hi then return false end
  else
   local u0,u1=(lo-s)/dd,(hi-s)/dd
   if u0>u1 then u0,u1=u1,u0 end
   if u0>t0 then t0=u0 end
   if u1<t1 then t1=u1 end
   if t0>t1 then return false end
  end
 end
 return true
end
function M.covers(tf,box,from,to,margin)
 local s=tf.S
 local pad={X=margin/math.max(math.abs(s.X),0.01),Y=margin/math.max(math.abs(s.Y),0.01),Z=margin/math.max(math.abs(s.Z),0.01)}
 return M.segment_box(M.to_local(tf,from),M.to_local(tf,to),box.origin,box.extent,pad)
end
function M.body_points(head)
 return {{name='head',X=head.X,Y=head.Y,Z=head.Z},
         {name='chest',X=head.X,Y=head.Y,Z=head.Z+M.CHEST},
         {name='belly',X=head.X,Y=head.Y,Z=head.Z+M.BELLY}}
end
-- st: kept between calls. inp={t,tf,box,head,forward={X,Y}(flat, any length),threats={{X,Y,Z},..}}
-- returns up, why ('enemy'|'front'|'held'|nil), part ('head'|'chest'|'belly'|nil), near (threats in range)
function M.decide(st,inp)
 local margin=st.up and M.MARGIN_HOLD or M.MARGIN_ON
 local body=M.body_points(inp.head)
 local why,part,near=nil,nil,0
 for _,th in ipairs(inp.threats or {}) do
  local dx,dy,dz=th.X-inp.head.X,th.Y-inp.head.Y,th.Z-inp.head.Z
  if dx*dx+dy*dy+dz*dz<=M.RANGE*M.RANGE then
   near=near+1
   if not why then
    local from={X=th.X,Y=th.Y,Z=th.Z+M.THREAT_UP}
    for _,b in ipairs(body) do
     if M.covers(inp.tf,inp.box,from,b,margin) then why,part='enemy',b.name;break end
    end
   end
  end
 end
 if near==0 and inp.forward then
  local f=inp.forward;local n=math.sqrt(f.X*f.X+f.Y*f.Y)
  if n>0.05 then
   for _,b in ipairs(body) do
    local from={X=b.X+f.X/n*M.FRONT,Y=b.Y+f.Y/n*M.FRONT,Z=b.Z}
    if M.covers(inp.tf,inp.box,from,b,margin) then why,part='front',b.name;break end
   end
  end
 end
 if why then st.up=true;st.last=inp.t;st.why=why;st.part=part
 elseif st.up and inp.t-(st.last or 0)>M.RELEASE then st.up=false;st.why=nil;st.part=nil
 elseif st.up then why,part='held',st.part end
 return st.up==true,why,part,near
end
return M
