-- V344: one place for three things every script of the mod shares.
--  1. The build number (M.BUILD). README_FIRST.txt line 2 must say the same (checked before a release).
--  2. The log. Every script writes through AFVR_LOG_INFO:
--       - one tag for all of them: [AbioticFactorVR V344 <part>] (the scripts' own old tags were
--         "V3.1.1.3", "V3.1.1.33-FINAL", "PhysicalActions-V3.1.1.25.25-TrueMelee24-V38.29.15" ...);
--       - a SHORT log by default: problems, and a few key lines (companion check, tracking lost,
--         frame rate, PC monitor ...). 2026-12-10: 2190 lines from the mod in 8 minutes.
--         Everything is written again with "Detailed log" ticked (Start Here > IF SOMETHING
--         BREAKS) or with a file data\afvr_detailed_log.txt;
--       - no percent sign ever reaches UEVR's log (UEVR reads the text as a format).
--  3. The menu: the "Advanced" and "Dev only" tabs are shown only when asked for.
-- The two switches are kept in data\abiotic_vr_menu.json. An install that has no such file is
-- from before V344: it keeps everything as it was (all tabs, the full log).
local M={BUILD='V346',FILE='abiotic_vr_menu.json',dropped=0,written=0}

-- text of the switch file (or nil when there is none) -> the two switches
function M.read_switches(text)
 if type(text)~='string' then return {advanced=true,detailed=true,file=false,left=false} end
 local function flag(key)
  local v=text:match('"'..key..'"%s*:%s*(%a+)')
  return v=='true'
 end
 -- V346: left_handed = the switch; left_applied = how UEVR was last set up for it (absent = never)
 local applied=text:match('"left_applied"%s*:%s*(%a+)')
 return {advanced=flag('advanced'),detailed=flag('detailed_log'),file=true,left=flag('left_handed'),left_applied=applied=='true' and true or (applied=='false' and false or nil)}
end
function M.switch_text(s)
 return string.format('{"advanced": %s, "detailed_log": %s, "left_handed": %s%s}\n',tostring(s.advanced==true),tostring(s.detailed==true),tostring(s.left==true),
  s.left_applied~=nil and string.format(', "left_applied": %s',tostring(s.left_applied==true)) or '')
end

-- the part of the mod an old tag stands for
M.PARTS={physicalactions='actions',barrelfxauthority='barrel',behaviorprofiles='weapons',reticlesingletonsafe='reticle',
 recoiltouch='touch',rangeddirectionx='setup',rollback='setup',final='defaults',devtools='dev'}
M.CORE={['AbioticFactorVR-V3.1.1.3']=true}
function M.short(tag)
 if M.CORE[tag] then return 'core' end
 local rest=tostring(tag):gsub('^AbioticFactorVR',''):gsub('^AbioticVR','')
 local version=nil
 for token in rest:gmatch('[^%-%s]+') do
  if token:match('^[Vv]?%d[%d%.]*$') then version=version or token:lower()
  else
   local word=token:lower():gsub('[^%a]','')
   if #word>=3 then return M.PARTS[word] or word end
  end
 end
 return version or 'core'
end

-- Lines that are always written. Matched at the start of the text (after the tag).
M.KEEP={'COMPANION CHECK','TRACKING LOST','TRACKING BACK','PROFILE |','FRAME PACING','PC MONITOR','VEHICLE RIDE',
 'WATCH LOOK','LOG |','UEVR PAGES','GRAPHICS','DEV MARK','DEV SHAPES','MELEE REAL HIT','ready','Loaded','loaded'}
-- ... and anything that reads like a problem
M.PROBLEM={'fail','error','could not','cannot','can not','missing','too old','given up','refused','no answer',
 'not found','unavailable','stopped','crash','wrong','broken','lost'}
M.NOTHING={['0']=true,['0.0']=true,['0.00']=true,['false']=true,['none']=true,['nil']=true,['no']=true}
function M.keep(text)
 for _,p in ipairs(M.KEEP) do if text:sub(1,#p)==p then return true end end
 -- counters such as "errors=0" or "failed=false" are not problems (a counter that is not zero stays)
 local low=text:lower():gsub('[%w_]+=%s*([%w%.]+)',function(v) if M.NOTHING[v] then return '' end end)
 for _,p in ipairs(M.PROBLEM) do if low:find(p,1,true) then return true end end
 return false
end
-- what would be written for line s (nil = not written); pure
function M.line(s,detailed)
 s=tostring(s)
 local tag,text=s:match('^%[(Abiotic[^%]]*)%]%s?(.*)$')
 text=text or s
 if not detailed and not M.keep(text) then return nil end
 if tag then s='[AbioticFactorVR '..M.BUILD..' '..M.short(tag)..'] '..text end
 if s:find('%',1,true) then s=s:gsub('%%','pct') end
 return s
end

-- ---- the running game ----------------------------------------------------------------------
local function file_text(name) local f=io.open(name,'r');if not f then return nil end;local s=f:read('a');f:close();return s end
local ok,switches=pcall(function() return M.read_switches(file_text(M.FILE)) end)
M.switches=ok and switches or M.read_switches(nil)
-- the developer's own switch files also give the full log
M.detailed=M.switches.detailed or file_text('afvr_detailed_log.txt')~=nil or file_text('afvr_dev_tools.txt')~=nil
function M.info(s)
 local line=M.line(s,M.detailed)
 if not line then M.dropped=M.dropped+1;return end
 M.written=M.written+1
 uevr.params.functions.log_info(line)
end
function M.save_switches()
 local f=io.open(M.FILE,'w')
 if not f then return false end
 f:write(M.switch_text(M.switches));f:close()
 return true
end
function M.set_detailed(on)
 M.switches.detailed=on==true
 M.detailed=M.switches.detailed or file_text('afvr_detailed_log.txt')~=nil or file_text('afvr_dev_tools.txt')~=nil
 return M.save_switches()
end
function M.set_advanced(on) M.switches.advanced=on==true;return M.save_switches() end
-- V346: left-handed play (libs/abiotic_handedness.lua). The switch is used from the next game start.
function M.set_left(on) M.switches.left=on==true;return M.save_switches() end
M.hands=require('libs/abiotic_handedness')
M.hands.left=M.switches.left==true
if not rawget(_G,'AFVR_BUILD_LOADED') then
 rawset(_G,'AFVR_BUILD_LOADED',true)
 rawset(_G,'AFVR_LOG_INFO',M.info)
 rawset(_G,'AFVR_MENU_ADVANCED',M.switches.advanced==true)
 -- V346: UEVR's own input swap and aim method follow the switch (once per game start)
 if M.hands.left or M.switches.left_applied==true then
  pcall(function()
   local vr=uevr.params.vr
   local done=M.hands.apply(function(k) return vr:get_mod_value(k) end,function(k,v) vr.set_mod_value(k,v) end,M.switches.left_applied)
   M.switches.left_applied=M.hands.left;M.save_switches()
   uevr.params.functions.log_info('[AbioticFactorVR '..M.BUILD..'] LEFT-HANDED | on='..tostring(M.hands.left)..' | '..(#done>0 and table.concat(done,', ') or 'UEVR was already set up for it'))
  end)
 end
 pcall(function()
  uevr.params.functions.log_info('[AbioticFactorVR '..M.BUILD..'] LOG | '..(M.detailed
   and 'detailed log (every line is written)'
   or 'short log: problems and a few key lines only. For a bug report: UEVR menu > Abiotic VR - Start Here > IF SOMETHING BREAKS > "Detailed log", play again, send log.txt')
   ..' | advanced tabs shown='..tostring(M.switches.advanced==true)..' | settings file found='..tostring(M.switches.file))
 end)
end
return M
