-- V86 (EXPERIMENTAL, off by default): see your own body, without a head.
--
-- Why the body is invisible today: the core hides every body part of the local
-- player on each pawn pass (suppress_body_component) so that only the tracked
-- VR hands are drawn. That stays exactly as it is while this switch is off.
--
-- With the switch on:
--  * the third-person body parts listed in M.BODY are exempted from that
--    hiding (the core checks S.v86_body_keep) and made visible to the owner;
--  * the body is cut off at a chosen bone (head, neck or upper chest; one
--    choice for normal clothes and one for a full suit) and at the upper arms,
--    so the VR hands are the only arms;
--  * the game's own "visible" flag is never changed: the game uses it to mark
--    what is worn (V86 forced it on and showed a backpack and pouch that were
--    not worn), so a part the game has switched off stays off;
--  * head-only parts (helmet, hair, beard, head accessory) and the game's
--    first-person legs stay hidden by the core as before;
--  * the body can be set a few cm behind the view so you do not look down
--    into your own collar.
--  * V89: the body faces where the HEAD looks instead of turning with the
--    right hand (the game turns the character with the aim, and UEVR takes the
--    aim from the right controller). Done by counter-turning the root part.
--  * V89: optional arms with elbows; see abiotic_body_arms.lua.
-- Everything is put back when the switch goes off. Nothing here is saved
-- into, or read from, the hand / weapon / HUD calibration files.
--
-- It also writes a BODY PROBE to the log (read-only) whenever the worn parts
-- change, so the next version can be based on what the game really does.
local M={}
M.BODY={'Mesh','TorsoMesh','PantsMesh','Armor_Suit','Armor_Torso','Armor_Arms','Armor_Legs','BackpackMesh','FannyPackMesh'}
M.OTHERS={'Armor_Helmet','HairMesh','BeardMesh','HeadAccessoryMesh','FPArms','FPLegs','FPLeg_Suit','FPLeg_Armor','FPSuitWindow','BodyShieldMesh','IDCardMesh'}
M.HEADGEAR={'Armor_Suit'} -- suit hoods, worn on the head by abiotic_body_helmet (V91). V93: helmets are not shown.
M.MAX_PROBES=16
M.MAX_BACK_CM=40
-- Where the body is cut off. The game's skeleton (V86 probe): root,hips,
-- spine1-3,neck,head,jaw,r_clav,r_arm1,r_arm2,r_hand,backpack,l_clav,l_arm1,...
-- Every part copies the pose of the root part, so one cut applies to all.
--  1 head : keeps the neck, which fills the collar (V86 look).
--  2 neck : V87; left the collar open and, in a suit, hood folds in the face.
--  3 chest: removes hood, collar and shoulders; the body ends at the chest.
M.CUTS={'Head (keeps the neck)','Neck','Upper chest'}
local function find_bone(names,part)
 for i,n in ipairs(names) do if n==part then return i end end
 -- First match in skeleton order is the one nearest the body (neck_01 before neck_02).
 for i,n in ipairs(names) do
  if n:find(part,1,true) and not n:find('end',1,true) and not n:find('twist',1,true) then return i end
 end
 return nil
end
-- names: lower-case bone names in skeleton order. Returns the indexes to hide.
function M.pick_bones(names,cut)
 local top,arms=nil,{}
 cut=math.max(1,math.min(3,math.floor(tonumber(cut) or 1)))
 if cut==3 then
  for i,n in ipairs(names) do if n=='spine3' then top=i end end
  if not top then
   -- Highest spine bone: the last one in skeleton order.
   for i,n in ipairs(names) do if n:find('spine',1,true) and not n:find('twist',1,true) then top=i end end
  end
 end
 if not top then
  for _,part in ipairs(cut==1 and {'head','neck'} or {'neck','head'}) do
   top=find_bone(names,part)
   if top then break end
  end
 end
 for _,pattern in ipairs({'upperarm','uparm','arm1','shoulder','clavicle'}) do
  for i,n in ipairs(names) do
   if n:find(pattern,1,true) and not n:find('twist',1,true) and not n:find('roll',1,true) then arms[#arms+1]=i end
  end
  if #arms>0 then break end
 end
 return top,arms
end
-- The game's hand bones, hidden on the root part while arm twins are shown
-- (the twins copy that pose, and the VR hands remain the hands).
function M.pick_hands(names)
 local hands={}
 for i,n in ipairs(names) do
  if n=='r_hand' or n=='l_hand' or n=='hand_r' or n=='hand_l' then hands[#hands+1]=i end
 end
 return hands
end
-- Which way the body faces. It follows the head loosely, like a real torso:
-- free to look around within TWIST_LIMIT, pulled along beyond it, and settling
-- slowly toward the head otherwise.
M.TWIST_LIMIT=35
M.SETTLE_RATE=1.5
local function wrap(a) return (a+180)%360-180 end
M.wrap=wrap
function M.follow(body,head,dt)
 local diff=wrap(head-body)
 if diff>M.TWIST_LIMIT then body=body+diff-M.TWIST_LIMIT;diff=M.TWIST_LIMIT
 elseif diff<-M.TWIST_LIMIT then body=body+diff+M.TWIST_LIMIT;diff=-M.TWIST_LIMIT end
 return wrap(body+diff*(1-math.exp(-math.max(0,tonumber(dt) or 0)*M.SETTLE_RATE)))
end
-- V299: one name for what is drawn over the arms (model names, sorted), e.g.
-- "sk_armor_arms_security+sk_torso_labcoat_m". nil when nothing is.
function M.outfit_key(parts,twinned)
 local names={}
 for _,part in ipairs(parts or {}) do
  if twinned and twinned[part.prop] and part.asset~=nil then
   local name=tostring(part.asset):match('([%w_]+)%s*$')
   if name then names[#names+1]=name:lower() end
  end
 end
 if #names==0 then return nil end
 table.sort(names)
 return table.concat(names,'+')
end
function M.new(d)
 local log,valid,s=d.log,d.valid,d.settings
 s.enabled=s.enabled==true
 s.back=math.max(0,math.min(M.MAX_BACK_CM,tonumber(s.back) or 12))
 local function cut_value(v,default) return math.max(1,math.min(3,math.floor(tonumber(v) or default))) end
 s.cut=cut_value(s.cut,1)           -- normal clothes: keep the neck
 s.cut_suit=cut_value(s.cut_suit,3) -- full suit: take the hood and collar off
 if s.follow_head==nil then s.follow_head=true end
 s.watch_lift=math.max(0,math.min(10,tonumber(s.watch_lift) or 2.5)) -- cm over a drawn sleeve
 local arms=d.arms -- optional (abiotic_body_arms)
 local helmet=d.helmet -- optional (abiotic_body_helmet)
 local self={on=false,pawn_key=nil,saved={},probes=0,signature=nil,ticks=0,report=0,
  shown=0,bones_hidden=0,reasserts=0,errors=0,status='Off',mesh_bones_logged=false,cut=nil,suit=false,
  root=nil,pawn=nil,body_yaw=nil,facing=nil,following=false,follow_frames=0,follow_writes=0,aim_sin=0,aim_cos=0,aim_abs=0,aim_n=0}
 local function fail(where,err)
  self.errors=self.errors+1
  if self.errors<=5 then log('BODY VIEW error in '..where..': '..tostring(err)) end
 end
 local function flag(c,name)
  local v=d.property(c,name)
  if v==nil then return '?' end
  return v==true and '1' or '0'
 end
 local function vec(v)
  if not v then return '?' end
  local ok,text=pcall(function() return string.format('%.0f,%.0f,%.0f',v.X,v.Y,v.Z) end)
  return ok and text or '?'
 end
 local function bone_names(c)
  local list=d.bones(c)
  if not list then return nil,nil end
  local names={}
  for i,b in ipairs(list) do names[i]=b.text end
  return list,names
 end
 -- ---- read-only probe -------------------------------------------------------
 local function signature(pawn)
  local parts={s.enabled and 'on' or 'off'}
  for _,group in ipairs({M.BODY,M.OTHERS}) do
   for _,prop in ipairs(group) do
    local c=d.property(pawn,prop)
    parts[#parts+1]=valid(c) and tostring(d.asset(c) or '-') or 'x'
   end
  end
  return table.concat(parts,'|')
 end
 local function probe(pawn)
  self.probes=self.probes+1
  local n=self.probes
  log(string.format('BODY PROBE %d | body_view=%s | back_cm=%.0f | cut=%d | cut_in_suit=%d | suit_worn=%s | actor_yaw=%s',n,tostring(s.enabled),s.back,s.cut,s.cut_suit,tostring(self.suit),string.format('%.0f',tonumber(d.actor_yaw(pawn)) or 0)))
  for _,group in ipairs({M.BODY,M.OTHERS}) do
   for _,prop in ipairs(group) do
    local c=d.property(pawn,prop)
    if valid(c) then
     local list,names=bone_names(c)
     local bones=''
     if names then
      local head,arms=M.pick_bones(names,1)
      local neck,chest=M.pick_bones(names,2),M.pick_bones(names,3)
      local arm_names={}
      for _,i in ipairs(arms) do arm_names[#arm_names+1]=names[i] end
      bones=string.format(' | bones=%d | cut_bones=%s/%s/%s | arm_bones=%s',#names,tostring(head and names[head]),
       tostring(neck and names[neck]),tostring(chest and names[chest]),table.concat(arm_names,','))
      if prop=='Mesh' and #names>0 and not self.mesh_bones_logged then
       self.mesh_bones_logged=true
       for from=1,math.min(#names,240),24 do
        log('BODY PROBE bones | Mesh '..from..'.. | '..table.concat(names,',',from,math.min(#names,from+23)))
       end
      end
     end
     local rotation=d.property(c,'RelativeRotation')
     -- Material slots show whether a hood or visor could be switched off on its own.
     local ok,materials=pcall(d.materials,c)
     if ok and materials and materials~='' then bones=bones..' | materials='..materials end
     log(string.format('BODY PROBE %d | prop=%s | name=%s | class=%s | parent=%s | asset=%s | visible=%s hidden_in_game=%s main_pass=%s owner_no_see=%s only_owner_see=%s shadow=%s | rel=%s | rel_yaw=%s%s',
      n,prop,tostring(d.name(c)),tostring(d.class(c)),tostring(d.parent(c)),tostring(d.asset(c)),
      flag(c,'bVisible'),flag(c,'bHiddenInGame'),flag(c,'bRenderInMainPass'),flag(c,'bOwnerNoSee'),flag(c,'bOnlyOwnerSee'),flag(c,'CastShadow'),
      vec(d.property(c,'RelativeLocation')),tostring(rotation and rotation.Yaw),bones))
    else
     log(string.format('BODY PROBE %d | prop=%s | not present',n,prop))
    end
   end
  end
 end
 -- ---- switch on: show, hide head and arms, set back --------------------------
 -- Which of the mod's / game's "do not draw for the owner" settings is active.
 -- bVisible is deliberately not in this list (see the header).
 local function hidden_by(c)
  if d.property(c,'bHiddenInGame')==true then return 'hidden_in_game' end
  if d.property(c,'bRenderInMainPass')==false then return 'main_pass' end
  if d.property(c,'bOwnerNoSee')==true then return 'owner_no_see' end
  return nil
 end
 local function hide_bones(c,e,asset,cut,hands)
  local mode=cut..(hands and '+hands' or '')
  if e.asset~=asset or e.mode~=mode then
   -- A new mesh starts with nothing hidden; a new cut must first undo the old one.
   if e.asset==asset then
    for _,name in pairs(e.hidden) do d.call(c,'UnHideBoneByName',name) end
   end
   e.asset=asset;e.mode=mode;e.pick={};e.hidden={};e.tries={}
   local list,names=bone_names(c)
   if list and #list>0 then
    local head,arm_bones=M.pick_bones(names,cut)
    if head then e.pick[#e.pick+1]=list[head] end
    for _,i in ipairs(arm_bones) do e.pick[#e.pick+1]=list[i] end
    if hands then for _,i in ipairs(M.pick_hands(names)) do e.pick[#e.pick+1]=list[i] end end
    if not head or #arm_bones==0 then
     log('BODY VIEW: '..e.prop..' has no '..(not head and 'cut' or 'upper-arm')..' bone match | asset='..tostring(asset))
    end
   end
  end
  -- Parts that copy another part's pose take their hidden bones from it and
  -- may never report the bone as hidden themselves; three tries is enough.
  for _,b in ipairs(e.pick) do
   local tries=e.tries[b.text] or 0
   if tries<3 and d.call(c,'IsBoneHiddenByName',b.name)~=true then
    e.tries[b.text]=tries+1
    d.call(c,'HideBoneByName',b.name,0)
    if not e.hidden[b.text] then e.hidden[b.text]=b.name;self.bones_hidden=self.bones_hidden+1 end
   end
  end
 end
 -- Root part placement: `turn` degrees away from the character's own facing,
 -- and the chosen distance behind the view along the body's facing.
 local function place_root(c,e,turn)
  local l=d.property(c,'RelativeLocation')
  if not l then return false end
  local rad=math.rad(turn)
  local x,y,z=e.base.X-s.back*math.cos(rad),e.base.Y-s.back*math.sin(rad),tonumber(l.Z) or 0
  local yaw=e.base_rotation.Yaw+turn
  local last=e.placed
  if last and math.abs(last.x-x)<0.05 and math.abs(last.y-y)<0.05 and math.abs(last.z-z)<0.05
   and math.abs(wrap(last.yaw-yaw))<0.03 and math.abs((tonumber(l.X) or 0)-x)<0.3 then return false end
  d.set_relative(c,x,y,z,e.base_rotation.Pitch,yaw,e.base_rotation.Roll)
  e.placed={x=x,y=y,z=z,yaw=yaw}
  return true
 end
 local function apply(pawn)
  local keep,shown={},0
  local parts,root={},nil
  for _,prop in ipairs(M.BODY) do
   local c=d.property(pawn,prop)
   if valid(c) then
    local asset=d.asset(c)
    local part={prop=prop,c=c,component=c,asset=asset,worn=asset~=nil and d.property(c,'bVisible')~=false}
    parts[#parts+1]=part
    if prop=='Mesh' then root=part end
   end
  end
  -- Arm twins stand in for worn upper-body parts; those originals stay hidden.
  local twinned={}
  if arms then
   local worn={}
   for _,part in ipairs(parts) do if part.worn then worn[#worn+1]=part end end
   twinned=arms:sync(root and root.c or nil,worn) or {}
  end
  local with_arms=next(twinned)~=nil
  -- A suit's hood is worn on the head, not on the body (V91). Armor_Helmet is
  -- in M.OTHERS: the core keeps it hidden, body view or not (V93).
  if helmet then
   local headgear={}
   for _,prop in ipairs(M.HEADGEAR) do
    local c=d.property(pawn,prop)
    if valid(c) then
     local asset=d.asset(c)
     -- V98: a hood you cannot see through (inquisitor, fire, rat, sapper suits)
     -- is not put on the head at all: no head, like a helmet.
     self.suit_asset=asset
     if asset~=nil and d.property(c,'bVisible')~=false and not (d.no_hood and d.no_hood(asset)) then headgear[#headgear+1]={prop=prop,c=c,component=c,asset=asset} end
    end
   end
   local ok,err=pcall(helmet.sync,helmet,headgear)
   if not ok then fail('helmet',err) end
  end
  for _,part in ipairs(parts) do
   if not twinned[part.prop] then keep[tostring(d.name(part.c)):lower()]=true end
  end
  -- Tell the core first, so its next pass leaves these parts alone.
  d.set_keep(keep)
  -- A full suit has a hood, so it gets its own cut.
  local suit=false
  for _,part in ipairs(parts) do
   if part.prop=='Armor_Suit' and part.worn then suit=true end
  end
  local cut=suit and s.cut_suit or s.cut
  -- Arms need shoulders: the chest cut would take them away.
  if with_arms and cut==3 then cut=2 end
  if self.on and (cut~=self.cut or suit~=self.suit) then
   log(string.format('BODY VIEW cut | %s | suit_worn=%s',M.CUTS[cut],tostring(suit)))
  end
  self.cut=cut;self.suit=suit
  for _,part in ipairs(parts) do
   local c,key=part.c,d.key(part.c)
   local e=self.saved[key]
   if not e then
    e={component=c,prop=part.prop,owner_no_see=d.property(c,'bOwnerNoSee')==true,pick={},hidden={},tries={}}
    if part.prop=='Mesh' then
     local l,r=d.property(c,'RelativeLocation'),d.property(c,'RelativeRotation')
     if l and r then
      e.base={X=tonumber(l.X) or 0,Y=tonumber(l.Y) or 0}
      e.base_rotation={Pitch=tonumber(r.Pitch) or 0,Yaw=tonumber(r.Yaw) or 0,Roll=tonumber(r.Roll) or 0}
     end
    end
    self.saved[key]=e
   end
   if twinned[part.prop] then
    -- Its twin is showing; the core hides the original again by itself.
    e.shown=false
    shown=shown+1
   elseif part.worn then
    -- Worn = has a mesh and the game has not switched it off.
    local why=hidden_by(c)
    if why then
     d.call(c,'SetHiddenInGame',false,false);d.call(c,'SetRenderInMainPass',true);d.call(c,'SetOwnerNoSee',false)
     if e.shown then
      self.reasserts=self.reasserts+1
      if self.reasserts<=12 then log('BODY VIEW: '..e.prop..' was hidden again ('..why..'); shown again') end
     end
     e.shown=true
    end
    shown=shown+1
   end
   -- Bones are hidden on every part that has a mesh, shown or not: the others
   -- copy the root part's pose, hidden bones included.
   if part.asset~=nil then hide_bones(c,e,part.asset,cut,with_arms) end
   if e.base then
    self.root={c=c,e=e}
    -- When the per-frame head follow is not running, the body simply sits
    -- behind the view along the character's own facing (as in V88).
    if not self.following then place_root(c,e,0) end
   end
  end
  -- With a sleeve drawn over the left wrist the watch is lifted to sit on it.
  -- V299: the height is kept for each outfit (the parts drawn over the arms), so the
  -- watch rests on whatever is worn instead of floating at one height over everything.
  if d.set_watch_lift then
   local outfit=with_arms and M.outfit_key(parts,twinned) or nil
   local own=outfit and type(s.watch_lifts)=='table' and tonumber(s.watch_lifts[outfit]) or nil
   local lift=with_arms and math.max(0,math.min(10,own or tonumber(s.watch_lift) or 0)) or 0
   local ok,err=pcall(d.set_watch_lift,lift>0.01 and lift or nil)
   if not ok then fail('watch lift',err) end
   if outfit~=self.outfit then
    self.outfit=outfit
    if outfit then
     log(string.format('WATCH HEIGHT | outfit=%s | %.1f cm (%s)',outfit,lift,own and 'its own' or 'the general height'))
     if d.outfit_changed then pcall(d.outfit_changed,outfit,lift) end
    end
   end
  end
  self.pawn=pawn
  self.shown=shown
  if not self.on then
   self.on=true
   log(string.format('BODY VIEW on | parts_shown=%d | back_cm=%.0f | cut=%s | suit_worn=%s | bones_hidden=%d | faces_head=%s | arms=%s | game_visible_flag_untouched=true',
    shown,s.back,M.CUTS[cut],tostring(suit),self.bones_hidden,tostring(s.follow_head~=false),tostring(with_arms)))
  end
  self.status=string.format('Body shown: %d parts, cut at %s%s%s',shown,M.CUTS[cut],suit and ' (suit on)' or '',with_arms and ', with arms' or '')
 end
 local function restore(reason)
  d.set_keep(nil) -- the core hides the body again on its next pass
  if d.set_watch_lift then pcall(d.set_watch_lift,nil) end
  if arms then pcall(arms.shutdown,arms) end
  if helmet then pcall(helmet.shutdown,helmet) end
  for _,e in pairs(self.saved) do
   local c=e.component
   if valid(c) then
    for _,name in pairs(e.hidden) do pcall(d.call,c,'UnHideBoneByName',name) end
    pcall(d.call,c,'SetOwnerNoSee',e.owner_no_see)
    if e.base then
     pcall(function()
      local l=d.property(c,'RelativeLocation')
      if l then d.set_relative(c,e.base.X,e.base.Y,tonumber(l.Z) or 0,e.base_rotation.Pitch,e.base_rotation.Yaw,e.base_rotation.Roll) end
     end)
    end
   end
  end
  self.saved={}
  if self.on then log('BODY VIEW off | reason='..tostring(reason)..' | bones unhidden, body position and facing restored, core hides the body again') end
  self.on=false;self.shown=0;self.status='Off';self.root=nil;self.following=false;self.body_yaw=nil;self.facing=nil
 end
 -- Every frame, after the game has ticked: keep the body facing the head.
 -- A handful of reads and at most one write; nothing while the switch is off.
 function self:frame(dt)
  local root=self.root
  if not self.on or not root or not s.enabled then return end
  local c,pawn=root.c,self.pawn
  if not valid(c) or not valid(pawn) then self.root=nil;self.following=false;return end
  local actor=tonumber(d.actor_yaw(pawn))
  if not actor then return end
  local head,pitch=nil,nil
  if s.follow_head~=false then head,pitch=d.head_rotation() end
  if not head then
   -- No head tracking (or switched off): the body faces with the character.
   if self.following then self.following=false;self.body_yaw=nil;root.e.placed=nil end
   self.facing=actor
   return
  end
  if self.body_yaw==nil then self.body_yaw=head end
  -- Looking almost straight down or up, a yaw reading is meaningless: hold.
  if math.abs(tonumber(pitch) or 0)<80 then self.body_yaw=M.follow(self.body_yaw,head,dt) end
  self.facing=self.body_yaw
  self.following=true;self.follow_frames=self.follow_frames+1
  if place_root(c,root.e,wrap(self.body_yaw-actor)) then self.follow_writes=self.follow_writes+1 end
  -- For the log: how far the head and the aim usually differ.
  local diff=math.rad(wrap(head-actor))
  self.aim_sin=self.aim_sin+math.sin(diff);self.aim_cos=self.aim_cos+math.cos(diff)
  self.aim_abs=self.aim_abs+math.abs(wrap(head-actor));self.aim_n=self.aim_n+1
 end
 -- About twice a second.
 function self:tick(dt)
  local pawn=d.pawn()
  if not valid(pawn) or not d.ready() then return end
  local pawn_key=d.key(pawn)
  if pawn_key~=self.pawn_key then
   -- New character (respawn, level change): the old parts are gone; never touch them.
   self.pawn_key=pawn_key;self.saved={};self.on=false;self.signature=nil
   self.root=nil;self.following=false;self.body_yaw=nil;self.facing=nil
   if arms then pcall(arms.shutdown,arms) end
   if helmet then pcall(helmet.shutdown,helmet) end
   d.set_keep(nil)
  end
  if s.enabled then
   local ok,err=pcall(apply,pawn)
   if not ok then fail('apply',err) end
  elseif self.on or next(self.saved)~=nil then
   local ok,err=pcall(restore,'switched off')
   if not ok then fail('restore',err) end
  end
  self.ticks=self.ticks+1
  if self.ticks%4==1 and self.probes<M.MAX_PROBES then
   local ok,err=pcall(function()
    local now=signature(pawn)
    if now~=self.signature then self.signature=now;probe(pawn) end
   end)
   if not ok then fail('probe',err) end
  end
  self.report=self.report+(dt or .5)
  if self.report>=30 then
   self.report=0
   if s.enabled or self.errors>0 then
    log(string.format('BODY VIEW | on=%s | parts_shown=%d | cut=%s | suit_worn=%s | reasserts=%d | back_cm=%.0f | errors=%d',
     tostring(self.on),self.shown,tostring(self.cut and M.CUTS[self.cut]),tostring(self.suit),self.reasserts,s.back,self.errors))
    if self.aim_n>0 then
     log(string.format('BODY FACING | follows_head=%s | frames=%d | writes=%d | head_minus_aim_mean_deg=%.0f | head_minus_aim_avg_abs_deg=%.0f',
      tostring(self.following),self.follow_frames,self.follow_writes,math.deg((math.atan2 or math.atan)(self.aim_sin,self.aim_cos)),self.aim_abs/self.aim_n))
     self.aim_sin,self.aim_cos,self.aim_abs,self.aim_n=0,0,0,0
    end
    if arms and (s.arms==true or arms.faults>0) then log(arms:report_line()) end
    if helmet and (helmet.created>0 or helmet.errors>0) then log(helmet:report_line()) end
   end
  end
 end
 -- V92: the level is about to change. Every cached part belongs to the old
 -- world: drop the references and touch nothing.
 function self:forget()
  if arms then pcall(arms.forget,arms) end
  if helmet then pcall(helmet.forget,helmet) end
  d.set_keep(nil)
  if d.set_watch_lift then pcall(d.set_watch_lift,nil) end
  self.saved={};self.root=nil;self.pawn=nil;self.pawn_key=nil;self.on=false;self.shown=0
  self.following=false;self.body_yaw=nil;self.facing=nil;self.signature=nil;self.status='Off'
 end
 function self:shutdown()
  local ok,err=pcall(restore,'shutdown')
  if not ok then fail('shutdown',err) end
 end
 return self
end
return M
