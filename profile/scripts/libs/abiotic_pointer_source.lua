-- V221: the menu cursor can never be left stuck.
--
-- The cursor is where the RIGHT controller's ray meets the menu. Reports from
-- Valve Index players: "no cursor", then "the cursor is stuck and it won't
-- budge unless I alt-F4". Two ways that happens: the ray misses the menu
-- (wrong angle for that controller) or the controller's pose stops arriving
-- (frozen). Either way nothing moved the cursor and the menu could not be used.
--
-- Now, when the controller's ray has been unusable for a moment, the cursor
-- follows where you LOOK (the headset's forward ray onto the menu) and the
-- trigger still clicks. It goes back to the controller as soon as its ray is
-- usable again. It can also be chosen outright (Public Page).
--   mode 1 = automatic (default), 2 = controller only, 3 = always where I look
-- Pure logic: the caller gives the two hits (u,v on the menu, 0..1; nil = no hit).
local M={VERSION='V221'}
M.FROZEN_S=2.0     -- a hand-held controller never keeps exactly the same direction this long
M.BAD_S=1.2        -- unusable this long -> the head takes over
M.GOOD_S=0.6       -- usable this long -> the controller takes over again
M.OFF=0.35         -- how far outside the menu (in menu sizes) still counts as "pointing at it"

function M.new() return {source='controller',switches=0,head_frames=0,frozen=false,why=nil} end
local function key(d) if not d then return 'nil' end;return string.format('%.3f,%.3f,%.3f',d.X or 0,d.Y or 0,d.Z or 0) end
-- returns source ('controller'|'head'), u, v, changed (true on the frame the source changes)
function M.choose(st,now,mode,cu,cv,dir,hu,hv)
 mode=tonumber(mode) or 1
 local k=key(dir)
 if k~=st.dir_key then st.dir_key=k;st.moved_at=now end
 st.moved_at=st.moved_at or now
 st.frozen=(now-st.moved_at)>M.FROZEN_S
 local missing=cu==nil or cv==nil or cu<-M.OFF or cu>1+M.OFF or cv<-M.OFF or cv>1+M.OFF
 local bad=missing or st.frozen
 if bad then st.good_since=nil;st.bad_since=st.bad_since or now
 else st.bad_since=nil;st.good_since=st.good_since or now end
 local before=st.source
 local head_ok=hu~=nil and hv~=nil
 if mode==2 then st.source='controller'
 elseif mode==3 then st.source=head_ok and 'head' or 'controller'
 elseif st.source=='controller' then
  if bad and head_ok and (now-st.bad_since)>=M.BAD_S then st.source='head';st.why=st.frozen and 'the controller stopped moving' or 'the controller ray misses the menu' end
 else
  if not head_ok or ((not bad) and (now-st.good_since)>=M.GOOD_S) then st.source='controller' end
 end
 local changed=before~=st.source
 if changed then st.switches=st.switches+1 end
 if st.source=='head' then st.head_frames=st.head_frames+1;return 'head',hu,hv,changed end
 return 'controller',cu,cv,changed
end
return M
