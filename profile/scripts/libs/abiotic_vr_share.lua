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
  frame.seq=seq -- V289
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
-- V289: "shaky and stuttery still when waving fast". Their data comes 30 times a second,
-- unevenly; each frame the shown hand was moved a fixed share of the way to the newest packet
-- (follow), so its speed jumped at every packet and fell off between them - a stutter that
-- grows with the speed of the hand. Now every packet carries the moment it was taken (its
-- number IS that moment in milliseconds; older mods ignore that and still work), a few are
-- kept, and what is shown is their pose a twentieth of a second ago, read off between the two
-- packets either side of that moment. A fast wave is drawn as the smooth line it was.
M.BUF_DELAY=0.05   -- s behind their newest data (1.5 packets: one late packet is not seen)
M.BUF_AHEAD=0.03   -- s it carries on along the last step when the next packet is late
M.BUF_KEEP=8
-- the packet number for a pose taken now (ms, wraps like the old counter; never the same twice)
function M.stamp(now,last)
 local v=floor(now*1000)%1000000
 if v==last then v=(v+1)%1000000 end
 return v
end
-- a packet arrived. st: kept per player; seq: its number; now: your clock (s);
-- parts: {h={p={X,Y,Z},r=rotator},l=..,r=..}; face: their body's facing (degrees) or nil
function M.buf_add(st,seq,now,parts,face)
 local ds=st.seq and (seq-st.seq)%1000000 or nil
 st.seq=seq
 if ds==nil or ds>3000 or not st.buf then st.buf={};st.off=nil;st.ms=0;st.kind=nil;st.ones=0;ds=nil
 else st.ms=st.ms+ds end
 -- an older mod counts its packets (+1 each); this one sends milliseconds (+33 or so)
 if ds then
  if st.kind==nil then st.kind=(ds>=8) and 'ms' or 'count' end
  if st.kind=='ms' then
   st.ones=(ds<=2) and (st.ones+1) or 0
   if st.ones>=3 then st.kind='count';st.buf={};st.off=nil end
  elseif ds>=8 and ds<=120 then
   st.big=(st.big or 0)+1
   if st.big>=6 then st.kind='ms';st.big=0;st.buf={};st.off=nil end
  else st.big=0 end
 end
 -- when it was taken, on their clock: the number itself (ms), or for an older mod its count
 -- at 30 a second (their packets are evenly spaced on average)
 local ts=st.ms*(st.kind=='count' and 1/M.SEND_HZ or 0.001)
 -- your clock minus theirs: the quickest packet so far (creeps up 1.5 ms a second to follow drift)
 local off=now-ts
 st.off=st.off and math.min(off,st.off+0.00005) or off
 local e={ts=ts,face=face}
 for _,k in ipairs(M.PARTS) do
  local part=parts[k]
  e[k]={p={X=part.p.X,Y=part.p.Y,Z=part.p.Z},q=M.quat(part.r)}
 end
 local buf=st.buf
 if #buf>0 and ts<=buf[#buf].ts then return end
 buf[#buf+1]=e
 if #buf>M.BUF_KEEP then table.remove(buf,1) end
end
local function buf_mix(a,b,k)
 local out={}
 local kr=math.max(0,math.min(1,k))
 for _,key in ipairs(M.PARTS) do
  local pa,pb=a[key].p,b[key].p
  local dx,dy,dz=pb.X-pa.X,pb.Y-pa.Y,pb.Z-pa.Z
  local p,q
  if dx*dx+dy*dy+dz*dz>200*200 then p,q=pb,b[key].q -- jumped: no slide
  else
   p={X=pa.X+dx*k,Y=pa.Y+dy*k,Z=pa.Z+dz*k}
   local qa,qb=a[key].q,b[key].q
   local dot=qa.X*qb.X+qa.Y*qb.Y+qa.Z*qb.Z+qa.W*qb.W
   local sg=1
   if dot<0 then sg=-1;dot=-dot end
   if dot<0.5 then q=qb
   else
    q={X=qa.X+(sg*qb.X-qa.X)*kr,Y=qa.Y+(sg*qb.Y-qa.Y)*kr,Z=qa.Z+(sg*qb.Z-qa.Z)*kr,W=qa.W+(sg*qb.W-qa.W)*kr}
    local n=math.sqrt(q.X*q.X+q.Y*q.Y+q.Z*q.Z+q.W*q.W)
    q={X=q.X/n,Y=q.Y/n,Z=q.Z/n,W=q.W/n}
   end
  end
  out[key]={p=p,q=q,r=M.rotator(q)}
 end
 if a.face and b.face then out.face=wrap(a.face+wrap(b.face-a.face)*kr) else out.face=b.face end
 return out
end
-- the pose to show now, or nil before the first packet
function M.buf_sample(st,now)
 local buf=st.buf
 local n=buf and #buf or 0
 if n==0 then return nil end
 if n==1 then return buf_mix(buf[1],buf[1],0) end
 local T=now-(st.off or 0)-M.BUF_DELAY
 if T<=buf[1].ts then return buf_mix(buf[1],buf[1],0) end
 local last=buf[n]
 if T>=last.ts then
  local a=buf[n-1]
  local span=last.ts-a.ts
  if span<0.001 then return buf_mix(last,last,0) end
  st.late=(st.late or 0)+1
  return buf_mix(a,last,1+math.min(T-last.ts,M.BUF_AHEAD)/span)
 end
 for i=n-1,1,-1 do
  local a=buf[i]
  if a.ts<=T then local b=buf[i+1];return buf_mix(a,b,(T-a.ts)/(b.ts-a.ts)) end
 end
 return buf_mix(buf[1],buf[1],0)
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
