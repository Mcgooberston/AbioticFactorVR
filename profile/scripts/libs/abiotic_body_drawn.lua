-- V96 (read only): is the body really on screen when it should be?
--
-- "Sometimes the clothes body disappears then reappears" - the V95 log shows
-- nothing: no part was hidden again, no arm twin was rebuilt, no error. So the
-- parts stay switched on and something else stops them being drawn. This asks
-- the engine itself, a few times a second, whether each shown part was drawn,
-- but only at moments when it must be in view:
--  * a sleeve (arm twin): a wrist is near the middle of the view, at arm's length;
--  * the rest of the body: the head is looking steeply down.
-- A part that is switched on, should be in view and was not drawn is counted
-- and the first few times written to the log with its flags.
local M={}
M.LOOK_DOWN=-65                   -- head pitch (deg) below which the body under the head is in view
M.SLEEVE_CONE=25                  -- a wrist this near (deg) the middle of the view ...
M.SLEEVE_NEAR,M.SLEEVE_FAR=20,75  -- ... and this far (cm) from the head has its sleeve in view
M.MAX_EVENTS=10
-- head, point: {X,Y,Z}; forward: unit vector. True when the point is inside the cone.
function M.in_view(head,forward,point)
 if not head or not forward or not point then return false end
 local x,y,z=point.X-head.X,point.Y-head.Y,point.Z-head.Z
 local distance=math.sqrt(x*x+y*y+z*z)
 if distance<M.SLEEVE_NEAR or distance>M.SLEEVE_FAR then return false end
 local dot=(x*forward.X+y*forward.Y+z*forward.Z)/distance
 return dot>=math.cos(math.rad(M.SLEEVE_CONE))
end
function M.new(d)
 local self={counts={},order={},events=0,samples=0,failed=0}
 local function count(name)
  local c=self.counts[name]
  if not c then c={checks=0,missing=0,streak=0};self.counts[name]=c;self.order[#self.order+1]=name end
  return c
 end
 -- view: {pitch=deg, sleeves=bool}. items: {{name=,component=,kind='sleeve'|'body'},...}
 function self:sample(view,items)
  self.samples=self.samples+1
  for _,item in ipairs(items) do
   local expected=(item.kind=='sleeve' and view.sleeves==true) or (item.kind=='body' and (tonumber(view.pitch) or 0)<=M.LOOK_DOWN)
   local c=count(item.name)
   if not expected then
    c.streak=0
   else
    local ok,drawn=pcall(d.drawn,item.component)
    if not ok or drawn==nil then
     -- The engine could not be asked: say so, or "no check yet" would hide it.
     self.failed=self.failed+1
     if not self.failure then self.failure=tostring(drawn);d.log('BODY DRAWN CHECK: a part could not be asked whether it was drawn | part='..item.name..' | '..self.failure) end
    else
     c.checks=c.checks+1
     if drawn==false then
      c.missing=c.missing+1;c.streak=c.streak+1
      -- Two in a row: not a part that only just came into view.
      if c.streak==2 and self.events<M.MAX_EVENTS then
       self.events=self.events+1
       local ok2,text=pcall(d.describe,item.component)
       d.log(string.format('BODY NOT DRAWN | part=%s | when=%s | head_pitch=%.0f | %s',item.name,
        item.kind=='sleeve' and 'a wrist is in view' or 'looking down',tonumber(view.pitch) or 0,ok2 and tostring(text) or 'flags unreadable'))
      end
     else
      if c.streak>=2 and self.events<=M.MAX_EVENTS then d.log(string.format('BODY DRAWN AGAIN | part=%s | missing_for_checks=%d',item.name,c.streak)) end
      c.streak=0
     end
    end
   end
  end
 end
 function self:report_line()
  local parts={}
  for _,name in ipairs(self.order) do
   local c=self.counts[name]
   if c.checks>0 then parts[#parts+1]=string.format('%s=%d/%d',name,c.missing,c.checks) end
  end
  return 'BODY DRAWN CHECK | not_drawn/checked_when_in_view: '..(#parts>0 and table.concat(parts,' ') or 'no check yet (look down, or at a hand)')..(self.failed>0 and (' | could_not_ask='..self.failed) or '')
 end
 function self:reset() self.counts={};self.order={} end
 return self
end
return M
