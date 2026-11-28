-- V125: manual reload with the left hand.
--   1. LEFT grip at the gun's magazine pulls it out; it stays in the hand.
--      Let go of grip and it drops. Push it back in and nothing is used.
--   2. LEFT grip over the left shoulder takes a new magazine, but only if the
--      inventory has ammo for this gun. (No ammo in the inventory but rounds
--      left in the gun: you get your own magazine back instead.)
--   3. Push the new magazine into the gun: the game's own reload runs and
--      takes the ammo from the inventory.
--   4. LEFT grip on the slide / bolt and pull back to rack. A gun whose
--      magazine was empty when it came out must be racked before it fires.
-- While a magazine is out the gun does not fire, and while the left hand holds
-- a magazine or the slide its grip is not passed to the game (no hotbar).
-- Pure logic; the game calls are handed in (see M.new).
local M={}

M.GRAB_MAG=11    -- cm: hand this close to the magazine to pull it out
M.INSERT=8       -- cm: a magazine this close to the magazine well goes in
M.REARM=14       -- cm: a pulled-out magazine must leave the well this far before it can go back
M.GRAB_SLIDE=9   -- cm: hand this close to the slide / bolt to grab it
M.RACK=4         -- cm pulled back = racked
M.SLIDE_MAX=5.5  -- cm the slide moves back at most
-- V279: crossbows. Nothing is pulled out of a crossbow: once it has fired it is
-- "empty". LEFT trigger over the left shoulder takes a bolt (only if the inventory
-- has one); bring it to the string and it sits on the crossbow; keep hold and pull
-- the string back (or let go, take the string again and pull): that is when the
-- game's own reload runs. It does not fire until the string has been pulled.
-- The game side sets self.bow for a crossbow and calls bow_empty() when it has fired.
M.BOW_INSERT=10  -- cm: a bolt this close to the string goes on
M.BOW_GRAB=12    -- cm: hand this close to the string to take hold of it
M.BOW_RACK=9     -- cm pulled back = cocked
M.BOW_MAX=12     -- cm the string comes back at most

local function sub(a,b) return {X=a.X-b.X,Y=a.Y-b.Y,Z=a.Z-b.Z} end
local function dot(a,b) return a.X*b.X+a.Y*b.Y+a.Z*b.Z end
local function dist(a,b) if not a or not b then return math.huge end local d=sub(a,b);return math.sqrt(dot(d,d)) end
M.dist=dist

-- d: {log(msg), haptic(kind), gun_mag(show) -> bool, hand_mag(kind|nil) -> bool,
--     drop() , slide(pull_cm|nil), inventory() -> true|false|nil, reload() -> method}
function M.new(d)
 local self={state='in',grip=false,slide=nil,needs_rack=false,ejected_rounds=nil,armed=false,bow=false,load_pending=false,bolts=0,cocks=0,
  ejects=0,inserts=0,reinserts=0,racks=0,pulls=0,own_back=0,no_ammo=0,drops=0,resets=0,logged=0}

 local function log(msg)
  if self.logged<80 then self.logged=self.logged+1;d.log('MANUAL RELOAD '..msg) end
 end
 self.log=log

 -- Everything back to normal: magazine in the gun, hand empty, slide forward.
 function self:reset(why)
  local busy=self.state~='in' or self.slide~=nil or self.needs_rack
  if self.slide then pcall(d.slide,nil);self.slide=nil end
  if self.state~='in' then pcall(d.hand_mag,nil);pcall(d.gun_mag,true) end
  self.state='in';self.needs_rack=false;self.armed=false;self.load_pending=false
  if busy then self.resets=self.resets+1;log('reset | '..tostring(why)) end
 end

 -- Which grab a press right now would start (nil = the press is the game's).
 -- V279: the crossbow has fired (the game side saw it empty and not reloading)
 function self:bow_empty()
  if not self.bow or self.state~='in' or self.needs_rack or self.slide then return false end
  self.state='empty';self.ejected_rounds=0;self.armed=false
  log('crossbow empty | take a bolt over your LEFT shoulder (LEFT trigger), put it on the string, pull the string back')
  return true
 end
 function self:zone(f)
  if not f or not f.hand then return nil end
  local dm,ds=dist(f.hand,f.mag),dist(f.hand,f.slide)
  if self.bow then
   if self.state=='in' then
    if self.needs_rack and ds<=M.BOW_GRAB then return 'slide' end
   elseif self.state=='empty' then
    if f.at_shoulder then return 'shoulder' end
   end
   return nil
  end
  if self.state=='in' then
   if dm<=M.GRAB_MAG and dm<=ds then return 'mag' end
   if ds<=M.GRAB_SLIDE then return 'slide' end
  elseif self.state=='empty' then
   if ds<=M.GRAB_SLIDE and not f.at_shoulder then return 'slide' end
   if f.at_shoulder then return 'shoulder' end
  end
  return nil
 end

 -- Is the left grip ours (hidden from the game) this frame?
 function self:holding() return self.state=='old' or self.state=='new' or self.slide~=nil end
 function self:claims(f) return self:holding() or self:zone(f)~=nil end
 function self:block_fire() return self.state~='in' or self.needs_rack end

 local function start_slide(f)
  self.slide={start=f.hand,racked=false}
  pcall(d.haptic,'grab')
 end

 local function insert(f)
  pcall(d.hand_mag,nil);pcall(d.gun_mag,true)
  local was=self.state
  self.state='in';self.armed=false
  pcall(d.haptic,'insert')
  if self.bow then
   -- V279: the bolt is on; the string loads it
   self.bolts=self.bolts+1
   self.needs_rack=true;self.load_pending=true
   log('bolt on the crossbow | pull the string back to load')
   if self.grip then start_slide(f) end
   return
  end
  if was=='new' then
   self.inserts=self.inserts+1
   self.needs_rack=(self.ejected_rounds or 1)<=0
   local ok,method=pcall(d.reload)
   log(string.format('new magazine in | reload=%s | rounds_before=%s | rack_needed=%s',ok and tostring(method) or ('failed: '..tostring(method)),tostring(f.rounds),tostring(self.needs_rack)))
  else
   self.reinserts=self.reinserts+1
   log('the same magazine pushed back in (nothing used)')
  end
 end

 -- f: {grip, hand, mag, slide, at_shoulder, forward, rounds}
 function self:frame(f)
  local grip=f.grip==true
  local pressed=grip and not self.grip
  local released=self.grip and not grip
  self.grip=grip
  local h=f.hand
  if not h then return end

  if self.slide then
   if grip then
    local pull=f.forward and math.max(0,dot(sub(self.slide.start,h),f.forward)) or 0
    pull=math.min(pull,self.bow and M.BOW_MAX or M.SLIDE_MAX)
    pcall(d.slide,pull)
    if pull>=(self.bow and M.BOW_RACK or M.RACK) and not self.slide.racked then
     self.slide.racked=true;self.racks=self.racks+1
     pcall(d.haptic,'rack')
     local was=self.needs_rack
     if self.state=='in' then self.needs_rack=false end
     if self.bow and self.load_pending then
      -- V279: the string is back: the game's own reload takes the bolt from the inventory
      self.load_pending=false;self.cocks=self.cocks+1
      local ok,method=pcall(d.reload)
      log(string.format('string pulled back | reload=%s | rounds_before=%s',ok and tostring(method) or ('failed: '..tostring(method)),tostring(f.rounds)))
     else
      log('racked'..(was and ' | gun ready to fire' or ''))
     end
    end
   else
    pcall(d.slide,nil);self.slide=nil
   end
   return
  end

  if self.state=='in' then
   if pressed then
    local z=self:zone(f)
    if z=='mag' then
     local ok1,r1=pcall(d.gun_mag,false)
     local ok2,r2=pcall(d.hand_mag,'old')
     if ok1 and r1~=false and ok2 and r2~=false then
      self.state='old';self.armed=false;self.ejected_rounds=f.rounds;self.ejects=self.ejects+1
      pcall(d.haptic,'grab')
      log('magazine pulled out | rounds_in_gun='..tostring(f.rounds))
     else
      pcall(d.hand_mag,nil);pcall(d.gun_mag,true)
      log('could not pull the magazine out | gun='..tostring(r1)..' | hand='..tostring(r2))
     end
    elseif z=='slide' then start_slide(f) end
   end

  elseif self.state=='old' or self.state=='new' then
   local dm=dist(h,f.mag)
   if dm>M.REARM then self.armed=true end
   if dm<=(self.bow and M.BOW_INSERT or M.INSERT) and (self.state=='new' or self.armed) then insert(f)
   elseif released then
    pcall(d.drop);self.state='empty';self.drops=self.drops+1
    pcall(d.haptic,'drop')
    log((self.bow and 'bolt' or 'magazine')..' dropped')
   end

  elseif self.state=='empty' then
   if pressed then
    local z=self:zone(f)
    if z=='slide' then start_slide(f)
    elseif z=='shoulder' then
     local ok,has=pcall(d.inventory)
     if not ok then has=nil end
     if has~=false then
      local ok2,r=pcall(d.hand_mag,'new')
      if ok2 and r~=false then
       self.state='new';self.pulls=self.pulls+1
       pcall(d.haptic,'grab')
       log((self.bow and 'bolt' or 'new magazine')..' from the shoulder | inventory_has_ammo='..tostring(has))
      end
     elseif (tonumber(f.rounds) or 0)>0 then
      local ok2,r=pcall(d.hand_mag,'old')
      if ok2 and r~=false then
       self.state='old';self.armed=true;self.own_back=self.own_back+1
       pcall(d.haptic,'grab')
       log('no ammo in the inventory: your own magazine back ('..tostring(f.rounds)..' rounds)')
      end
     else
      self.no_ammo=self.no_ammo+1
      pcall(d.haptic,'empty')
      log('no ammo in the inventory for this gun; nothing taken')
     end
    end
   end
  end
 end

 function self:report_line()
  return string.format('MANUAL RELOAD | state=%s | pulled_out=%d | new_from_shoulder=%d | inserted=%d | pushed_back=%d | own_back=%d | no_ammo=%d | dropped=%d | racks=%d | resets=%d',
   self.state,self.ejects,self.pulls,self.inserts,self.reinserts,self.own_back,self.no_ammo,self.drops,self.racks,self.resets)
 end

 return self
end

return M
