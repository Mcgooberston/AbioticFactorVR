-- V181: seeing other VR players' heads and hands (step 1: markers). Pure logic.
-- What goes over the wire: your head and both controllers, in YOUR character's
-- own frame (cm from the character's middle, turned by the character's facing,
-- rotations in degrees with the character's facing taken off). The receiver puts
-- them back on YOUR character as they see it, so it lines up even though both
-- games show the character in slightly different places.
-- Text, one line: "AFVR1 <seq> hx hy hz hp hy hr  lx ly lz lp ly lr  rx ry rz rp ry rr"
-- positions in mm, angles in tenths of a degree (integers).
local M={}
M.VERSION='AFVR1'
M.SEND_HZ=30
M.STALE=1.5        -- s without news: their markers go away
M.PARTS={'h','l','r'}

local floor=math.floor
local function round(v) return floor(v+0.5) end
local function wrap(a) a=a%360;if a>180 then a=a-360 end;return a end

-- world <-> character frame. base={X,Y,Z}, yaw in degrees (UE: X forward, Y right, Z up)
function M.to_local(p,base,yaw)
 local dx,dy,dz=p.X-base.X,p.Y-base.Y,p.Z-base.Z
 local c,s=math.cos(math.rad(-yaw)),math.sin(math.rad(-yaw))
 return {X=dx*c-dy*s,Y=dx*s+dy*c,Z=dz}
end
function M.to_world(p,base,yaw)
 local c,s=math.cos(math.rad(yaw)),math.sin(math.rad(yaw))
 return {X=base.X+p.X*c-p.Y*s,Y=base.Y+p.X*s+p.Y*c,Z=base.Z+p.Z}
end
-- a rotation turned with the character: only the yaw changes (exact for UE rotators)
function M.rot_to_local(r,yaw) return {Pitch=r.Pitch,Yaw=wrap(r.Yaw-yaw),Roll=r.Roll} end
function M.rot_to_world(r,yaw) return {Pitch=r.Pitch,Yaw=wrap(r.Yaw+yaw),Roll=r.Roll} end

-- frame={h={p={X,Y,Z},r={Pitch,Yaw,Roll}}, l=..., r=...}
-- V186: with body_yaw the line is "AFVR2": the offsets are along the WORLD's
-- axes from the character's middle and the rotations are the world's (the two
-- games did not always agree on which way the character faces), followed by
-- the way the player's body really faces (world yaw, tenths of a degree).
-- Without it the older "AFVR1" (character frame) is written.
M.VERSION2='AFVR2'
function M.encode(seq,frame,body_yaw)
 local out={body_yaw and M.VERSION2 or M.VERSION,tostring(floor(seq)%1000000)}
 for _,k in ipairs(M.PARTS) do
  local part=frame[k]
  if not part then return nil end
  out[#out+1]=round(part.p.X*10);out[#out+1]=round(part.p.Y*10);out[#out+1]=round(part.p.Z*10)
  out[#out+1]=round(wrap(part.r.Pitch)*10);out[#out+1]=round(wrap(part.r.Yaw)*10);out[#out+1]=round(wrap(part.r.Roll)*10)
 end
 if body_yaw then out[#out+1]=round(wrap(body_yaw)*10) end
 return table.concat(out,' ')
end
local LIMIT_MM=400000 -- 4 m from the character's middle is not a hand
function M.decode(text)
 if type(text)~='string' or #text>400 then return nil end
 local f={}
 for w in text:gmatch('%S+') do f[#f+1]=w end
 local v2=f[1]==M.VERSION2
 if not ((f[1]==M.VERSION and #f==2+6*#M.PARTS) or (v2 and #f==3+6*#M.PARTS)) then return nil end
 local seq=tonumber(f[2])
 if not seq or seq~=floor(seq) or seq<0 then return nil end
 local frame={}
 local i=3
 for _,k in ipairs(M.PARTS) do
  local n={}
  for j=0,5 do
   local v=tonumber(f[i+j])
   if not v or v~=floor(v) then return nil end
   n[j+1]=v
  end
  for j=1,3 do if math.abs(n[j])>LIMIT_MM then return nil end end
  for j=4,6 do if math.abs(n[j])>1800 then return nil end end
  frame[k]={p={X=n[1]/10,Y=n[2]/10,Z=n[3]/10},r={Pitch=n[4]/10,Yaw=n[5]/10,Roll=n[6]/10}}
  i=i+6
 end
 if v2 then
  local by=tonumber(f[i])
  if not by or by~=floor(by) or math.abs(by)>1800 then return nil end
  frame.world=true;frame.body_yaw=by/10
 end
 return seq,frame
end

-- a SteamID64 as the game gives it (text); nil when it is not one
-- V182: the game's FString arrives with its end marker (a zero byte) still on it,
-- so only the text before the first zero byte counts
function M.steam_id(v)
 local s=tostring(v or ''):match('^([^\0]*)'):match('^%s*(%d+)%s*$')
 if not s or #s<15 or #s>20 then return nil end
 return s
end
-- the peer list the plugin gets: everyone but you, each once, in a fixed order
function M.peer_text(ids,self_id)
 local seen,list={},{}
 for _,v in ipairs(ids or {}) do
  local id=M.steam_id(v)
  if id and id~=self_id and not seen[id] then seen[id]=true;list[#list+1]=id end
 end
 table.sort(list)
 return table.concat(list,' '),#list
end

-- newer than: sequence numbers wrap at 1,000,000
local function newer(a,b)
 if b==nil then return true end
 local d=(a-b)%1000000
 return d>0 and d<500000
end

-- What has arrived from whom. receive() takes the plugin's "<id> <payload>".
function M.tracker()
 local self={peers={},received=0,rejected=0,old=0}
 function self:receive(line,now)
  local id,payload=tostring(line or ''):match('^(%d+) (.*)$')
  local seq,frame=nil,nil
  if id then seq,frame=M.decode(payload) end
  if not seq then self.rejected=self.rejected+1;return false end
  local p=self.peers[id]
  if not p then p={id=id,first=now,count=0};self.peers[id]=p end
  if not newer(seq,p.seq) then self.old=self.old+1;return false end
  -- a long silence means a new session: take any number
  p.seq=seq;p.frame=frame;p.at=now;p.count=p.count+1
  self.received=self.received+1
  return true,id
 end
 function self:fresh(id,now)
  local p=self.peers[id]
  if p and p.at and now-p.at<=M.STALE then return p.frame end
  return nil
 end
 -- ids that have gone quiet (removed)
 function self:prune(now)
  local gone={}
  for id,p in pairs(self.peers) do
   if not p.at or now-p.at>M.STALE*4 then gone[#gone+1]=id end
  end
  for _,id in ipairs(gone) do self.peers[id]=nil end
  return gone
 end
 -- a long gap restarts the sequence check (the other player restarted the game)
 function self:forget_seq(now)
  for _,p in pairs(self.peers) do if p.at and now-p.at>M.STALE then p.seq=nil end end
 end
 return self
end

-- Smooth a shown point toward where it should be (dt in s)
function M.follow(shown,target,dt,speed)
 if not shown then return {X=target.X,Y=target.Y,Z=target.Z} end
 local k=math.min(1,(dt or 0.011)*(speed or 18))
 local dx,dy,dz=target.X-shown.X,target.Y-shown.Y,target.Z-shown.Z
 if dx*dx+dy*dy+dz*dz>200*200 then return {X=target.X,Y=target.Y,Z=target.Z} end -- jumped: no slide
 return {X=shown.X+dx*k,Y=shown.Y+dy*k,Z=shown.Z+dz*k}
end

-- V283: rotations are smoothed too. They arrive 30 times a second, unevenly
-- (network), and were used as they came: their wrists and head snapped at every
-- packet. Rotators <-> quaternions with Unreal's own formulas; a short blend each
-- frame (nlerp, exact enough for the small steps between two packets).
local D2=math.pi/360
function M.quat(r)
 local sp,cp=math.sin(r.Pitch*D2),math.cos(r.Pitch*D2)
 local sy,cy=math.sin(r.Yaw*D2),math.cos(r.Yaw*D2)
 local sr,cr=math.sin(r.Roll*D2),math.cos(r.Roll*D2)
 return {X=cr*sp*sy-sr*cp*cy,Y=-cr*sp*cy-sr*cp*sy,Z=cr*cp*sy-sr*sp*cy,W=cr*cp*cy+sr*sp*sy}
end
function M.rotator(q)
 local d=math.deg
 local st=q.Z*q.X-q.W*q.Y
 local yy,yx=2*(q.W*q.Z+q.X*q.Y),1-2*(q.Y*q.Y+q.Z*q.Z)
 local yaw=d(math.atan2 and math.atan2(yy,yx) or math.atan(yy,yx))
 local function atan2(a,b) return math.atan2 and math.atan2(a,b) or math.atan(a,b) end
 if st< -0.4999995 then return {Pitch=-90,Yaw=yaw,Roll=wrap(-yaw-2*d(atan2(q.X,q.W)))} end
 if st>0.4999995 then return {Pitch=90,Yaw=yaw,Roll=wrap(yaw-2*d(atan2(q.X,q.W)))} end
 return {Pitch=d(math.asin(2*st)),Yaw=yaw,Roll=d(atan2(-2*(q.W*q.X+q.Y*q.Z),1-2*(q.X*q.X+q.Y*q.Y)))}
end
M.ROT_SPEED=18
-- shown: the last shown quaternion (nil at first); target: a rotator. Returns quaternion, rotator.
function M.follow_rot(shown,target,dt,speed)
 local b=M.quat(target)
 if not shown then return b,{Pitch=target.Pitch,Yaw=target.Yaw,Roll=target.Roll} end
 local k=math.min(1,(dt or 0.011)*(speed or M.ROT_SPEED))
 local dot=shown.X*b.X+shown.Y*b.Y+shown.Z*b.Z+shown.W*b.W
 if dot<0 then b={X=-b.X,Y=-b.Y,Z=-b.Z,W=-b.W};dot=-dot end
 if dot<0.5 then return b,{Pitch=target.Pitch,Yaw=target.Yaw,Roll=target.Roll} end -- turned more than 120 degrees at once: no slow swing
 local q={X=shown.X+(b.X-shown.X)*k,Y=shown.Y+(b.Y-shown.Y)*k,Z=shown.Z+(b.Z-shown.Z)*k,W=shown.W+(b.W-shown.W)*k}
 local n=math.sqrt(q.X*q.X+q.Y*q.Y+q.Z*q.Z+q.W*q.W)
 q={X=q.X/n,Y=q.Y/n,Z=q.Z/n,W=q.W/n}
 return q,M.rotator(q)
end
-- an angle (degrees) followed the same way (their body's facing)
function M.follow_angle(shown,target,dt,speed)
 if shown==nil then return wrap(target) end
 local k=math.min(1,(dt or 0.011)*(speed or M.ROT_SPEED))
 local diff=wrap(target-shown)
 if math.abs(diff)>120 then return wrap(target) end
 return wrap(shown+diff*k)
end

-- V186: the way a body faces when only the head is known: it stays put while
-- the head looks around, and turns after it once the head is more than
-- START degrees off, until it is within STOP. state: a table kept by the caller.
M.FACE_START,M.FACE_STOP,M.FACE_SPEED=40,6,300
function M.face(state,head_yaw,dt)
 if state.yaw==nil then state.yaw=wrap(head_yaw);return state.yaw end
 local diff=wrap(head_yaw-state.yaw)
 if math.abs(diff)>M.FACE_START then state.turning=true end
 if state.turning then
  local step=math.min(math.abs(diff),M.FACE_SPEED*(dt or 0.011))
  state.yaw=wrap(state.yaw+(diff<0 and -step or step))
  if math.abs(wrap(head_yaw-state.yaw))<=M.FACE_STOP then state.turning=false end
 end
 return state.yaw
end

-- Rate limit: true when it is time to send again
function M.sender(hz)
 local self={next=0,seq=0,gap=1/(hz or M.SEND_HZ)}
 function self:due(now)
  if now<self.next then return false end
  self.next=(now-self.next>self.gap*3) and now+self.gap or self.next+self.gap
  self.seq=(self.seq+1)%1000000
  return true
 end
 return self
end

return M
