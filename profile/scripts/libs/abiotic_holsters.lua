-- V146: body holsters for the right hand.
--   * right hip       (pistol, by default the first thing you put there)
--   * over the right shoulder (long gun)
-- Put an item away: hold it, reach to an EMPTY holster and squeeze grip. That
-- holster now remembers the item's hotbar slot and the item is put away (the game's
-- own holster). Draw it: reach to the holster with an empty hand (or holding
-- something else: that one goes INTO the holster - a swap) and squeeze grip:
-- the game selects that hotbar slot. Holding the holster's own item there puts it back.
-- The game's own hotbar, inventory and weapon wheel are unchanged.
-- Pure logic here; the game calls are handed in.
local M={}

-- Holster places relative to the head, in the direction the body faces
-- (metres: right, up, forward).
M.ZONES={
 -- V147: the hip is taller (from belt to mid-thigh) and a bit wider: "couldn't find it"
 hip={right=0.22,up=-0.75,forward=0.03,radius=0.24,tall=0.38,label='right hip'},
 shoulder={right=0.14,up=-0.12,forward=-0.14,radius=0.22,label='right shoulder'},
}

-- rel: hand - head (room metres, x right / y up / -z forward); f: flat forward {x,z}
function M.local_pos(rel,f)
 local rx,rz=-f.z,f.x
 return {right=rel.x*rx+rel.z*rz,up=rel.y,forward=rel.x*f.x+rel.z*f.z}
end

function M.zone_at(p)
 local best,bd=nil,math.huge
 for name,z in pairs(M.ZONES) do
  local dr,du,df=p.right-z.right,p.up-z.up,p.forward-z.forward
  -- an upright egg: `tall` is the half height (default: as wide as it is tall)
  du=du*z.radius/(z.tall or z.radius)
  local dist=math.sqrt(dr*dr+du*du+df*df)
  if dist<=z.radius and dist<bd then best,bd=name,dist end
 end
 return best
end

-- d: {log(msg), haptic(kind), current_slot() -> index|nil, holding() -> bool,
--     equip(index) -> bool, put_away() -> bool}
function M.new(d)
 local self={slots={},grip=false,latched=false,draws=0,stores=0,puts=0,inside=nil}
 -- one frame: p = hand position in the body's frame (nil = no tracking), grip = right grip held
 function self:frame(p,grip)
  local zone=p and M.zone_at(p) or nil
  if zone~=self.inside then
   self.inside=zone
   if zone then pcall(d.haptic,'zone') end
  end
  local pressed=grip and not self.grip
  self.grip=grip
  if not grip then self.latched=false end
  if not pressed or not zone then return end
  self.latched=true
  local held=d.holding()
  local cur=d.current_slot()
  local mine=self.slots[zone]
  if held and cur~=nil and mine==nil then
   -- put the item in this holster (it remembers the slot)
   for k,v in pairs(self.slots) do if v==cur and k~=zone then self.slots[k]=nil end end
   self.slots[zone]=cur;self.stores=self.stores+1
   pcall(d.put_away);pcall(d.haptic,'store')
   d.log(string.format('HOLSTER %s now holds hotbar slot %s (put away)',M.ZONES[zone].label,tostring(cur)))
  elseif held and mine~=nil and mine==cur then
   self.puts=self.puts+1
   pcall(d.put_away);pcall(d.haptic,'store')
   d.log('HOLSTER put back in the '..M.ZONES[zone].label)
  elseif held and cur~=nil and mine~=nil then
   -- V147: swap - the item in your hand goes into this holster and the one
   -- that was there comes out ("it should rotate them out")
   for k,v in pairs(self.slots) do if v==cur and k~=zone then self.slots[k]=nil end end
   self.slots[zone]=cur;self.swaps=(self.swaps or 0)+1
   local ok,r=pcall(d.equip,mine)
   pcall(d.haptic,'draw')
   d.log(string.format('HOLSTER swap at the %s | in: hotbar slot %s | out: hotbar slot %s | ok=%s',M.ZONES[zone].label,tostring(cur),tostring(mine),tostring(ok and r~=false)))
  elseif mine~=nil then
   self.draws=self.draws+1
   local ok,r=pcall(d.equip,mine)
   pcall(d.haptic,'draw')
   d.log(string.format('HOLSTER drawn from the %s | hotbar slot %s | ok=%s',M.ZONES[zone].label,tostring(mine),tostring(ok and r~=false)))
  else
   pcall(d.haptic,'empty')
   d.log('HOLSTER '..M.ZONES[zone].label..' is empty: hold an item there and squeeze grip to put it in')
  end
 end
 -- true while a grip that started at a holster is still held (the game must not see it)
 function self:claims() return self.latched end
 function self:report_line()
  local function s(k) return self.slots[k]~=nil and tostring(self.slots[k]) or '-' end
  return string.format('HOLSTERS | hip=%s | shoulder=%s | drawn=%d | stored=%d | put_back=%d | swaps=%d',s('hip'),s('shoulder'),self.draws,self.stores,self.puts,self.swaps or 0)
 end
 return self
end

return M
