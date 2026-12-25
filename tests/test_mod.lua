-- Tests, run against stand-ins (no game, no UEVR):  sh tests/run.sh
package.path='profile/scripts/?.lua;'..package.path
local n=0
local function check(what,cond) n=n+1;if not cond then error('FAILED: '..what,2) end end
local function near(a,b) return math.abs(a-b)<1e-6 end

-- ---- comfort: pure parts -------------------------------------------------------------------
local C=require('libs/abiotic_comfort')
check('angle 1 is put right',C.angle_fix('1')==45)
check('angle 0 is put right',C.angle_fix(0)==45)
check('angle 30 is kept',C.angle_fix('30')==nil)
check('unknown angle is left alone',C.angle_fix(nil)==nil and C.angle_fix('')==nil)
check('slider angle is clamped',C.angle(5)==15 and C.angle(200)==90 and C.angle(44.6)==45)
check('move: head',C.move_choice('1')==1 and C.move_value(1)==1)
check('move: game counts as head',C.move_choice(0)==1)
check('move: hands',C.move_choice(2)==2 and C.move_choice('3')==3 and C.move_value(3)==3)
check('move: bad choice',C.move_value(9)==3 and C.move_value(nil)==1)
local s=C.settings(nil)
check('vignette is off by default',s.vignette==false and s.turning==true and near(s.strength,0.6))
check('nothing chosen yet',s.snap_angle==nil and s.move==nil)
check('strength clamped',near(C.settings({strength=9}).strength,1.0) and near(C.settings({strength=-1}).strength,0.2))
check('stick inside deadzone',C.stick(4000,4000)==0)
check('stick full',near(C.stick(32767,0),1))
check('off: no target',C.target(s,{lx=32767,ly=0,rx=0})==0)
s.vignette=true
check('moving',C.target(s,{lx=0,ly=32767,rx=0})==1)
check('still',C.target(s,{lx=0,ly=0,rx=0})==0)
check('smooth turn',C.target(s,{lx=0,ly=0,rx=-32767})==1)
check('snap turn does not darken',C.target(s,{lx=0,ly=0,rx=-32767,snap=true})==0)
check('menu open',C.target(s,{lx=0,ly=32767,rx=0,paused=true})==0)
s.turning=false
check('turning switched off',C.target(s,{lx=0,ly=0,rx=32767})==0)
s.turning=true
check('fade in takes FADE_IN_S',near(C.fade(0,1,C.FADE_IN_S/2),0.5))
check('fade out is slower',C.fade(1,0,0.1)>C.fade(0,1,0.1)*0+0.7)
check('fade stops at the target',C.fade(0.99,1,0.1)==1 and C.fade(0.01,0,0.1)==0)
check('a long frame is capped',C.fade(0,1,5)<=1)
check('intensity 0 when clear',C.intensity(s,0)==0)
check('intensity grows with strength',C.intensity(C.settings({strength=1}),1)>C.intensity(C.settings({strength=0.2}),1))
check('intensity range',near(C.intensity(C.settings({strength=0.2}),1),C.INTENSITY[1]) and near(C.intensity(C.settings({strength=1}),1),C.INTENSITY[2]))

-- ---- comfort: the frame, with a stand-in post-process part ---------------------------------
local made,logs=0,{}
local part=nil
local deps={valid=function(o) return o~=nil and o.dead~=true end,log=function(m) logs[#logs+1]=m end,
 u={get_transform=function() return {} end,create_component_of_class=function() made=made+1;part={Settings={}};return part end}}
local st=C.new()
local off=C.settings(nil)
for i=1,10 do C.frame(st,off,deps,i*0.011,0.011) end
check('off: nothing is made',made==0 and st.writes==0)
st.input={lx=0,ly=32767,rx=0}
for i=1,10 do C.frame(st,off,deps,i*0.011,0.011) end
check('off and moving: nothing is made',made==0)
local on=C.settings({vignette=true})
local now=1
for i=1,40 do now=now+0.011;C.frame(st,on,deps,now,0.011) end
check('moving: the part is made once',made==1)
check('moving: fully dark',st.level==1 and part.bEnabled==true and near(part.Settings.VignetteIntensity,C.intensity(on,1)))
check('moving: override set',part.Settings.bOverride_VignetteIntensity==true and part.bUnbound==true)
local w=st.writes
check('fade in is a few writes, not one per frame',w>=3 and w<=1/C.STEP+2)
for i=1,40 do now=now+0.011;C.frame(st,on,deps,now,0.011) end
check('steady: no more writes',st.writes==w)
st.input={lx=0,ly=0,rx=0}
for i=1,80 do now=now+0.011;C.frame(st,on,deps,now,0.011) end
check('stopped: clear and switched off',st.level==0 and part.bEnabled==false and st.written==nil)
w=st.writes
for i=1,80 do now=now+0.011;C.frame(st,on,deps,now,0.011) end
check('clear: no more writes',st.writes==w)
-- a level load takes the part away
part.dead=true
st.input={lx=32767,ly=0,rx=0}
for i=1,200 do now=now+0.011;C.frame(st,on,deps,now,0.011) end
check('after a level load the part is made again',made==2 and part.bEnabled==true)
-- the engine refuses
local st2=C.new();st2.input={lx=32767,ly=0,rx=0}
local bad={valid=deps.valid,log=deps.log,u={get_transform=deps.u.get_transform,create_component_of_class=function() error('no') end}}
for i=1,600 do now=now+0.011;C.frame(st2,on,bad,now,0.011) end
check('three failed tries, then it stops',st2.fails==3 and st2.stopped==true)

-- ---- companion status line -----------------------------------------------------------------
local S=require('libs/abiotic_companion_status')
check('fine',S.text('fine',345,339)=='UE4SS companion: found (V345).')
check('old names both versions',S.text('old',320,339):find('V320',1,true) and S.text('old',320,339):find('V339',1,true))
check('old without a version',S.text('old',nil,339):find('older than V313',1,true)~=nil)
check('missing is loud',S.text('missing',nil,339):sub(1,2)=='!!' and S.text('missing',nil,339):find('NOT FOUND',1,true)~=nil)
check('unknown',S.text(nil):find('not checked yet',1,true)~=nil)
for _,state in ipairs({'fine','old','missing','?'}) do check('no percent sign',not S.text(state,345,339):find('%',1,true)) end

-- ---- the throw switch: both sides use the same yaw ------------------------------------------
local function read(p) local f=assert(io.open(p,'rb'));local t=f:read('a');f:close();return t end
local vr=read('profile/scripts/abiotic_factor_vr_physical_actions_v3_1_1_25.lua')
local comp=read('profile/REQUIRED_UE4SS_COMPANION/ue4ss/Mods/AFVRBridge/Scripts/main.lua')
local a=tonumber(vr:match('local HAND_THROW_YAW=(%d+)'))
local b=tonumber(comp:match('local TH={enabled=true,YAW=(%d+)'))
check('throw yaw is the same on both sides',a~=nil and a==b)
check('companion version raised',tonumber(comp:match('local COMPANION_VERSION=(%d+)'))==345)

-- ---- versions and shipped defaults ---------------------------------------------------------
check('build number',read('profile/scripts/libs/abiotic_build.lua'):find("BUILD='V346'",1,true)~=nil)
check('README line 2',read('profile/README_FIRST.txt'):match('^[^\n]*\n([^\n]*)'):gsub('\r','')=='Public build V346')
check('WHATS_NEW has the block',read('profile/WHATS_NEW.txt'):find('NEW IN V346',1,true)~=nil)
check('snap angle in config.txt',read('profile/config.txt'):find('VR_SnapturnTurnAngle=45\r\n',1,true)~=nil)
check('camera offset stays 0',read('profile/config.txt'):find('VR_CameraRightOffset=0.000000',1,true)~=nil)
check('scopes on by default',read('profile/data/abiotic_vr_v80_support_and_pointing.json'):match('"scope": {.-"enabled": (%a+)')=='true')
check('the guide says so',read('profile/README_FIRST.txt'):find('on by default; the',1,true)~=nil)

-- ---- V346: left-handed play ----------------------------------------------------------------
package.loaded['libs/abiotic_handedness']=nil
local H=require('libs/abiotic_handedness')
local fake={get_left_controller_index=function() return 11 end,get_right_controller_index=function() return 22 end,
 get_left_joystick_source=function() return 'L' end,get_right_joystick_source=function() return 'R' end}
check('off by default',H.left==false and rawget(_G,'AFVR_HANDS')==H)
check('right-handed: indexes as UEVR gives them',H.right_index(fake)==22 and H.left_index(fake)==11)
check('right-handed: sources as UEVR gives them',H.right_source(fake)=='R' and H.left_source(fake)=='L')
check('right-handed: hands unchanged',H.physical(0)==0 and H.physical(1)==1 and H.physical(2)==2 and H.side(1)==1 and H.side(-1)==-1)
do local a,b,c=H.aim_methods();check('right-handed: aim methods',a==2 and b==4 and c==5) end
check('right-handed: stored aim kept',H.aim_for_session(2)==2 and H.aim_for_session(4)==4 and H.aim_for_session(0)==0 and H.aim_for_session(nil)==nil)
H.left=true
check('left-handed: indexes swapped',H.right_index(fake)==11 and H.left_index(fake)==22)
check('left-handed: sources swapped',H.right_source(fake)=='L' and H.left_source(fake)=='R')
check('left-handed: hands swapped, head not',H.physical(0)==1 and H.physical(1)==0 and H.physical(2)==2 and H.side(1)==-1 and H.side(-1)==1 and H.side(0)==0)
do local a,b,c=H.aim_methods();check('left-handed: aim methods',a==3 and b==5 and c==4) end
check('left-handed: a stored right-hand aim becomes left',H.aim_for_session(2)==3 and H.aim_for_session(4)==5 and H.aim_for_session(3)==3 and H.aim_for_session(0)==0)
-- UEVR set up once at start
local function uevr_values(t) return function(k) return t[k] end,function(k,v) t[k]=v end end
local t={VR_SwapControllerInputs='false',VR_AimMethod='2'}
local get,set=uevr_values(t)
local done=H.apply(get,set,nil)
check('left-handed start: inputs swapped and aim on the left hand',t.VR_SwapControllerInputs=='true' and t.VR_AimMethod=='3' and #done==2)
check('left-handed start again: nothing to do',#H.apply(get,set,true)==0)
H.left=false
done=H.apply(get,set,true)
check('switched back: inputs and aim put back',t.VR_SwapControllerInputs=='false' and t.VR_AimMethod=='2' and #done==2)
t={VR_SwapControllerInputs='true',VR_AimMethod='3'}
get,set=uevr_values(t)
check('a right-hander who never used the switch is left alone',#H.apply(get,set,nil)==0 and t.VR_SwapControllerInputs=='true' and t.VR_AimMethod=='3')
check('... also when the switch was off before',#H.apply(get,set,false)==0 and t.VR_SwapControllerInputs=='true')
-- the switch file
local Bsrc=read('profile/scripts/libs/abiotic_build.lua')
local chunk=assert(load(Bsrc:match('^(.-)%-%- %-%-%-%- the running game')..' return M'))
local B=chunk()
local sw=B.read_switches(nil)
check('no switch file: right-handed, everything else as before',sw.left==false and sw.advanced==true and sw.detailed==true and sw.file==false)
sw=B.read_switches('{"advanced": false, "detailed_log": false}\n')
check('a V344 switch file: right-handed',sw.left==false and sw.left_applied==nil and sw.advanced==false)
check('a V344 switch file is written back with the new key',B.switch_text(sw)=='{"advanced": false, "detailed_log": false, "left_handed": false}\n')
sw.left=true;sw.left_applied=true
local again=B.read_switches(B.switch_text(sw))
check('the switch survives a save',again.left==true and again.left_applied==true and again.advanced==false and again.detailed==false)
-- no script asks UEVR directly which controller is which any more
local direct=0
local list=io.popen('find profile/scripts -name "*.lua"')
for path in list:lines() do
 if not path:find('abiotic_handedness',1,true) then
  for line in read(path):gmatch('[^\n]+') do
   if not line:match('^%s*%-%-') and line:find('get_%a+_controller_index%(%)') and not line:find('get_hmd_index',1,true) then direct=direct+1 end
   if not line:match('^%s*%-%-') and line:find('get_%a+_joystick_source%(%)') then direct=direct+1 end
  end
 end
end
list:close()
check('every controller lookup goes through the handedness library',direct==0)

print('tests passed: '..n..' checks')
