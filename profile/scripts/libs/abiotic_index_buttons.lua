-- V199: Valve Index controllers. Built on mark-mon's "uevr-index-controls"
-- (MIT-style community pack, github.com/mark-mon/uevr-index-controls):
--   * _interaction_profiles_valve_index_controller.json (shipped in the
--     profile folder) gives UEVR the Index bindings: grips need a real
--     squeeze (they read as held whenever the controller was held), the LEFT
--     trackpad is a D-pad on touch, the RIGHT trackpad top / bottom touch is
--     Y / B.
--   * this module does what that pack's plugin does for the buttons Index
--     controllers lack: LEFT trackpad pressed hard = Start (pause menu),
--     bottom of the LEFT trackpad touched = Back, a short buzz on each, and a
--     short buzz when a grip is squeezed or let go.
--     The pack's extra key presses (F1-F7 on trackpad shifts) and the LT/RB
--     swap are NOT copied: they would press game keys.
-- Only active when the headset runtime says the controllers ARE Index
-- controllers (the mod's plugin asks OpenXR), so the same action names on
-- other controllers (thumb resting on a button) never press Start.
-- Pure logic; the caller supplies the plugin call, actions and haptics.
local M={}
M.INDEX='/interaction_profiles/valve/index_controller'
M.ASK_EVERY=2      -- s between questions while not known
M.RECHECK=15       -- s between questions once known (controllers can be swapped)
M.START=0x0010;M.BACK=0x0020

function M.parse(text)
 if type(text)~='string' or text=='' then return nil end
 local out={runtime=text:match('^(%S+)') or 'none',text=text}
 out.right=text:match(' R (%S+)');out.left=text:match(' L (%S+)')
 out.index=out.right==M.INDEX or out.left==M.INDEX
 out.known=out.runtime=='openvr' or (out.runtime=='openxr' and ((out.right and out.right~='none' and out.right~='error') or (out.left and out.left~='none' and out.left~='error')))
 return out
end

-- d={ask=fn(), enabled=fn()->bool, active=fn(name,'L'|'R')->bool, buzz=fn('L'|'R'), log=fn(text), status=fn(text)}
function M.new(d)
 local s={next_ask=0,index=false,known=false,last=nil,start=false,back=false,grip={L=false,R=false},
  starts=0,backs=0,replies=0}
 function s:poll(now)
  if now<self.next_ask then return end
  self.next_ask=now+(self.known and M.RECHECK or M.ASK_EVERY)
  pcall(d.ask)
 end
 function s:reply(text)
  local r=M.parse(text)
  if not r then return end
  self.replies=self.replies+1
  local was=self.index
  self.index=r.index==true;self.known=r.known==true
  if text~=self.last then
   self.last=text
   local what=r.runtime=='openvr' and 'SteamVR (OpenVR) - its own Index bindings are used'
    or (r.index and 'Valve Index controllers' or ('right='..tostring(r.right)..' left='..tostring(r.left)))
   if d.log then d.log('INDEX BUTTONS | controllers: '..what..' | trackpad buttons '..(self.index and 'ON' or 'off')..' | '..text) end
   if d.status then pcall(d.status,'Controllers found: '..what..(self.index and ' (trackpad buttons on)' or '')) end
  end
  if was and not self.index then self.start=false;self.back=false end
 end
 -- every xinput poll; gamepad = state.Gamepad
 function s:xinput(gamepad)
  if not self.index or not gamepad then return end
  local ok,on=pcall(d.enabled)
  if not ok or on==false then return end
  local function act(name,hand) local ok2,v=pcall(d.active,name,hand);return ok2 and v==true end
  local start=act('AButtonTouchLeft','L')
  local back=act('BButtonTouchLeft','L')
  if start then gamepad.wButtons=gamepad.wButtons|M.START end
  if back then gamepad.wButtons=gamepad.wButtons|M.BACK end
  if start and not self.start then self.starts=self.starts+1;pcall(d.buzz,'L') end
  if back and not self.back then self.backs=self.backs+1;pcall(d.buzz,'L') end
  self.start,self.back=start,back
  for _,h in ipairs({'L','R'}) do
   local g=act('Grip',h)
   if g~=self.grip[h] then self.grip[h]=g;pcall(d.buzz,h) end
  end
 end
 return s
end
return M
