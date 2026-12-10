-- V340: eat, drink and heal by gesture.
--
-- The game uses the item in your hand when its "use" button is pressed (the RIGHT trigger;
-- one press = one use - read from the game's LocalUseItem_Internal). In the headset you had
-- to hold a sandwich in front of you and pull the trigger. Now:
--   * food and drink: bring the hand that holds it to your MOUTH;
--   * bandages, syringes, medkits, splints: bring them to your mouth OR to your other hand /
--     forearm.
-- Held there for a moment, the mod presses "use" for you, once. Take the hand away before it
-- can happen again. Nothing of the game is called: it is the same trigger press you would
-- make, so the game's own rules stay (cooldowns, "this is dangerous to eat" asked first and
-- used on the second time, items that cannot be used).
--
-- Pure decisions; places are in the headset's own room space (metres, Y up, -Z forward).
local M={}
M.MOUTH_DOWN=0.09   -- m below the headset's middle
M.MOUTH_FWD=0.06    -- m in front of it
M.MOUTH_R=0.15      -- m: the hand (the item sticks out of it) this near the mouth
M.ARM_R=0.13        -- m: this near the other hand, for healing items
M.DWELL=0.22        -- s it must stay there
M.PRESS=0.25        -- s the use button is held
M.AGAIN=1.2         -- s at least between two uses
M.CLEAR=0.10        -- m further away than the zone before it can happen again
local EAT={'/food/','/drinks/','/drink/','soda','canned','can_','_can','bottle','flask','fishoil','mug','teacup','coffee','_cup','maki','sushi','salad','soup','stew',
 'chips','chipbag','snack','ration','meat','vegetable','fruit','corn','drumstick','pizza','burger','sandwich','pie','cake','candy','egg','tomato','potato','pumpkin','wheat','cheese',
 'juice','water','milk','beer','wine','whiskey','energy','/farming/','/fish/','_fish','cooked','raw_'}
local HEAL={'/healing/','bandage','syringe','inject','medkit','firstaid','first_aid','splint','medical','pill','antidote','iodine','gauze'}
local NOT={'/weapons/','grenade','/ammo/','backpack','/armor/','/tools/','screwdriver','hammer','wrench','/electronics/','seed'}
-- 'eat' | 'heal' | nil, from the held model's name
function M.kind(asset)
 local a=string.lower(tostring(asset or ''))
 if a=='' then return nil end
 for i=1,#NOT do if a:find(NOT[i],1,true) then return nil end end
 for i=1,#HEAL do if a:find(HEAL[i],1,true) then return 'heal' end end
 for i=1,#EAT do if a:find(EAT[i],1,true) then return 'eat' end end
 return nil
end
-- the mouth, from the headset's place and turn (q = {w,x,y,z})
function M.mouth(head,q)
 local vx,vy,vz=0,-M.MOUTH_DOWN,-M.MOUTH_FWD
 -- v' = v + 2 w (u x v) + 2 u x (u x v)
 local ux,uy,uz,w=q.x,q.y,q.z,q.w
 local cx,cy,cz=uy*vz-uz*vy,uz*vx-ux*vz,ux*vy-uy*vx
 local dx,dy,dz=uy*cz-uz*cy,uz*cx-ux*cz,ux*cy-uy*cx
 return {x=head.x+vx+2*(w*cx+dx),y=head.y+vy+2*(w*cy+dy),z=head.z+vz+2*(w*cz+dz)}
end
local function dist(a,b) return math.sqrt((a.x-b.x)^2+(a.y-b.y)^2+(a.z-b.z)^2) end
-- d: {now() -> seconds, log(text), buzz()}
function M.new(d)
 local self={armed=true,since=nil,last=-10,press_until=-1,uses=0,logs=0}
 function self:idle() self.armed=true;self.since=nil end
 -- kind: 'eat' | 'heal'. hand: the hand that holds the item. mouth: M.mouth(...). other: the other hand (may be nil).
 function self:frame(kind,hand,mouth,other)
  if not kind or not hand or not mouth then self:idle();return false end
  local now=d.now()
  local dm=dist(hand,mouth)
  local da=(kind=='heal' and other) and dist(hand,other) or math.huge
  local zone=(dm<=M.MOUTH_R and 'mouth') or (da<=M.ARM_R and 'arm') or nil
  if not zone then
   self.since=nil
   if not self.armed and dm>M.MOUTH_R+M.CLEAR and da>M.ARM_R+M.CLEAR then self.armed=true end
   return false
  end
  if not self.armed then return false end
  self.since=self.since or now
  if now-self.since<M.DWELL or now-self.last<M.AGAIN then return false end
  self.armed=false;self.since=nil;self.last=now;self.press_until=now+M.PRESS
  self.uses=self.uses+1
  pcall(d.buzz)
  if self.uses<=12 then
   self.logs=self.logs+1
   d.log(string.format('USE BY GESTURE | %s brought to your %s: the game\'s use button is pressed for you | times=%d',
    kind=='heal' and 'a healing item' or 'food or drink',zone=='mouth' and 'mouth' or 'other hand',self.uses))
  end
  return true
 end
 function self:pressing(now) return now<self.press_until end
 return self
end
return M
