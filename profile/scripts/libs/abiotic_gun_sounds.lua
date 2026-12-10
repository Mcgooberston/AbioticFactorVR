-- V173: the game's own gun sounds for our VR reload actions (pull the magazine,
-- push one in, rack the slide, break a shotgun open, put a shell in, close it,
-- swing a revolver's cylinder). The sounds are found among the game's loaded
-- sound assets by name (the reload animations load them), matched to the gun.
-- Pure choosing logic is M.score / M.pick; M.new(d) does the game calls.
local M={}

M.ACTIONS={
 mag_out={'magout','mag_out','magazineout','magazine_out','magremove','mag_remove','clipout','clip_out','unload','magrelease','mag_release'},
 mag_in={'magin','mag_in','magazinein','magazine_in','maginsert','mag_insert','clipin','clip_in','magload','mag_load'},
 rack={'rack','cock','slide','boltback','bolt_back','boltpull','charge','chamber','pullback','pull_back','bolt'},
 open={'openshotgun','shotgunopen','breakopen','break_open','open','breech','hinge'},
 shell_in={'shellin','shell_in','shellinsert','shell_insert','insertshell','shellload','shell','insert'},
 close={'closeshotgun','shotgunclose','closebarrel','barrelclose','close','shut','snap'},
 cyl_open={'cylinderopen','cylinder_open','cylinderout','swingout','open','cylinder'},
 cyl_close={'cylinderclose','cylinder_close','cylinderin','swingin','close','cylinder'},
 drop={'magdrop','mag_drop','magazinedrop','magfall'},
 rounds_in={'bulletinsert','bullet_insert','insertbullet','roundinsert','bulletload'},
}
M.BAD={'music','foot','step','voice','vo_','ui_','_ui','amb','door','npc','impact','explos','_fire','fire_','gunshot','shoot','gunfire','whiz','tail','dry','empty'} -- not 'shot': shotgun

local function has(l,t) return l:find(t,1,true)~=nil end

-- How well a sound's name fits an action on a gun (gun: lower-case tokens of the gun)
-- V174: only gun sounds (the open / close / drop words also matched "break wood",
-- "bag close" and a lava loop)
M.GUNNY_PATH={'weapon','gun','firearm','ranged','pistol','shotgun','rifle','smg','magnum','revolver','sniper','crossbow'}
M.GUNNY_NAME={'mag','shell','bullet','cylinder','slide','reload','shotgun','pistol','rifle','smg','magnum','revolver'}
function M.gunny(name)
 local full=string.lower(tostring(name or ''))
 local short=full:gsub('^.*/','')
 for _,w in ipairs(M.GUNNY_NAME) do if short:find(w,1,true) then return true end end
 local path=full:match('/game/(.*)/') or ''
 for _,w in ipairs(M.GUNNY_PATH) do if path:find(w,1,true) then return true end end
 return false
end
function M.score(name,action,gun)
 if not M.gunny(name) then return -1 end
 local cue=tostring(name or ''):find('^SoundCue')~=nil
 local l=string.lower(tostring(name or '')):gsub('^.*/','')
 local words=M.ACTIONS[action];if not words then return -1 end
 local s,hit=0,nil
 for i,w in ipairs(words) do if has(l,w) then s=s+(i<=4 and 12 or 8);hit=i;break end end
 if s==0 then return -1 end
 if has(l,'reload') then s=s+3 end
 if cue then s=s+2 end -- cues carry the game's own variation and volume
 local gun_hit=false
 local full=string.lower(tostring(name or ''))
 for _,t in ipairs(gun or {}) do if #t>=3 and (has(l,t) or has(full,'/'..t)) then s=s+6;gun_hit=true end end
 -- a plain word ("open", "close", "slide") only counts on this gun's own sounds
 if hit>4 and not gun_hit then return -1 end
 -- V177: the game keeps each gun's sounds in its own folder (Audio/Guns/<gun>/);
 -- another gun's folder is a poor match (the antique shotgun got the magnum's
 -- cylinder close)
 local folder=full:match('/audio/guns/([^/]+)/')
 if folder then
  local mine=false
  for _,t in ipairs(gun or {}) do if #t>=3 and (folder:find(t,1,true) or t:find(folder,1,true)) then mine=true end end
  if mine then s=s+8 else s=s-10 end
 end
 for _,b in ipairs(M.BAD) do if has(l,b) then s=s-20 end end
 return s
end
function M.pick(list,action,gun)
 local best,bs=nil,0
 for _,n in ipairs(list) do
  local s=M.score(n,action,gun)
  if s>bs then best,bs=n,s end
 end
 return best,bs
end
-- the gun's tokens from its asset path: folder and model name pieces
function M.gun_tokens(asset)
 local a=string.lower(tostring(asset or ''))
 local t={}
 local folder=a:match('/ranged/([^/]+)/')
 if folder then t[#t+1]=folder end
 local model=a:match('([^/%.]+)$') or ''
 for w in model:gmatch('[a-z0-9]+') do if w~='sk' and w~='weapon' and w~='sm' and #w>=3 then t[#t+1]=w end end
 if has(a,'magnum') or has(a,'revolver') then t[#t+1]='revolver';t[#t+1]='magnum' end
 if has(a,'shotgun') or has(a,'makeshift') or has(a,'doublebarrel') then t[#t+1]='shotgun' end
 if has(a,'doublebarrel') then t[#t+1]='doublebarrel';t[#t+1]='double' end
 if has(a,'makeshift') then t[#t+1]='makeshift' end
 if has(a,'pistol') then t[#t+1]='pistol' end
 return t
end

-- V247: each gun's own reload sounds, by exact name (FModel: Content/Audio/Guns/<gun>/).
-- They are loaded when the gun is first held, so they play from the very first
-- reload (V173-V246 found them only among sounds the game had already loaded,
-- i.e. after the game's own reload animation had played once, and sometimes
-- took another gun's). Gun = words in its model name; first match wins.
M.KNOWN={
 -- V312: crossbows (FModel: Weapon_Gun_Crossbow -> Audio/Guns/Crossbow). rack = the string
 -- being pulled (the stretch), mag_in = the bolt laid on. Nothing else: no magazine, no slide.
 {find={'crossbow_u1'},dir='Crossbow',s={rack='SC_Crossbow_U1_Pull',mag_in='SC_Crossbow_U1_BoltLoad'}},
 {find={'crossbow'},dir='Crossbow',s={rack='MakeShiftCrossbow_String_01_Cue',mag_in='MakeShiftCrossbow_Bolt_Load_Cue'}},
 -- V269: the Gatekeeper rifle has no sound folder of its own; its reload animation
 -- (Animations/Weapons/Anim_GKRifle_Reload_Good_Montage, FModel) plays the Groupe rifle's
 -- magazine and bolt sounds and the security pistol's magazine knock.
 {find={'gatekeeperassaultrifle','gkrifle','gk_rifle'},dir='GroupeRifle',s={mag_out='S_GroupRifle_MagOut',mag_in='S_GroupRifle_MagIn',rack='S_GroupeRifle_BoltBack',drop='Pistol_Security/Pistol_Security_Mag_Hit1'}},
 {find={'pistol_security'},dir='Pistol_Security',s={mag_out='Pistol_Security_MagOut',mag_in='Pistol_Security_MagIn',rack='Pistol_Security_SlideBack',drop='Pistol_Security_Mag_Hit1'}},
 {find={'gkpistol','gk_pistol','gatekeeperpistol','gatekeeper_pistol'},dir='GK_Pistol',s={mag_out='S_GKPistol_MagOut',mag_in='S_GKPistol_MagIn',rack='S_GKPistol_SlideBack',drop='Pistol_Security/Pistol_Security_Mag_Hit1'}},
 {find={'groupe'},dir='GroupeRifle',s={mag_out='S_GroupRifle_MagOut',mag_in='S_GroupRifle_MagIn',rack='S_GroupeRifle_BoltBack',drop='Pistol_Security/Pistol_Security_Mag_Hit1'}},
 {find={'smg'},dir='SMG_Military',s={mag_out='S_SMG_Military_MagOut',mag_in='S_SMG_Military_MagIn',rack='S_SMG_Military_BoltBack',drop='S_SMG_Military_Metal_Impact'}},
 {find={'sniper'},dir='SniperRifle_Military',s={mag_out='S_Sniper_MagOut',mag_in='S_Sniper_MagIn',rack='S_Sniper_BoltBack_Cue',drop='Pistol_Security/Pistol_Security_Mag_Hit1'}},
 {find={'magnum','revolver'},dir='Magnum_Military',s={cyl_open='CylinderOpen',rounds_in='Bullet_Insert_Cue',cyl_close='CylinderClose'}},
 {find={'makeshift','scrap'},dir='Shotgun_Makeshift',s={open='ShotgunLatch',shell_in='InsertShotgunShell',close='CloseShotgun'}},
 {find={'shotgun_military'},dir='Shotgun_Military',s={open='Shotgun_Pump_Back_Cue',shell_in='S_Shotgun_Shell_Insert_Cue',close='Shotgun_Pump_Forward_Cue',rack='Shotgun_Pump_Back_Cue'}},
 {find={'doublebarrel','double','antique'},dir='Shotgun_Double',s={open='Shotgun_Double_Release',shell_in='Shotgun_Double_Shell_In',close='Shotgun_Double_Close'}},
 {find={'pipe'},dir='PipePistol',s={open='PipePistol_EjectCasing',shell_in='PipePistol_InsertBullet',rounds_in='PipePistol_InsertBullet',close='PipePistol_LatchClose'}},
}
-- the engine's full name for a sound ("SoundWave /Game/Audio/Guns/X/Y.Y"); a name with a folder is in that folder
M.PREP_DELAY=2.5 -- V250: s after the gun is first held
M.PREP_STEP=0.4  -- V250: s between two sounds
M.PRELOAD_DELAY=3.0 -- V259: s after the world starts (V261: 3, was 6)
M.PRELOAD_STEP=0.25 -- V259 (not used since V261)
-- V261. Measured in the 2026-11-22 log: loading ahead took 8.3 s (32 sounds, about 260 ms
-- each, one every 0.25 s = stutter for the first 14 s in a world), and it was for nothing:
-- nothing held on to the sounds, the game dropped them again, and every first draw of a gun
-- loaded its sounds once more (about 3.2 s of stalls in one 30 s stretch with two new guns).
-- Now:
--  * nothing is loaded at a weapon switch;
--  * V262: the slow part was never the loading but looking a name up with find_uobject when the
--    sound is not loaded (about 290 ms each time; see M.game). With that gone a load takes no
--    measurable time, so loading ahead should now run through in one frame, and a sound that
--    is missing at a reload is loaded right then;
--  * loading ahead is one short burst at the world start: the first load pays for whatever
--    the game is loading at that moment; if the ones straight after it are quick the rest
--    follow in the same frame, if they are slow too it stops (AHEAD_* below);
--  * every sound found or loaded is held on to (d.pin), so the game keeps it in memory.
M.AHEAD_SLOW_MS=40    -- a load after the first that takes longer is "slow"
M.AHEAD_FRAME_MS=150  -- quick loads done in one frame, after the first
M.AHEAD_TOTAL_MS=1200 -- never more loading than this in total
M.AHEAD_CHECK_S=90    -- s later: how many are still in memory (logged once)
function M.full(dir,name)
 local d2,n=name:match('^([^/]+)/(.+)$')
 if d2 then dir,name=d2,n end
 local class=(name:match('_Cue$') or name:match('^SC_')) and 'SoundCue' or 'SoundWave'
 return class..' /Game/Audio/Guns/'..dir..'/'..name..'.'..name
end
function M.known(asset)
 local a=string.lower(tostring(asset or ''))
 for _,e in ipairs(M.KNOWN) do
  for _,w in ipairs(e.find) do if a:find(w,1,true) then return e end end
 end
 return nil
end
function M.known_for(asset,action)
 local e=M.known(asset)
 if not e or not e.s[action] then return nil end
 return M.full(e.dir,e.s[action])
end

-- d: {log, sound_names() -> {name...}, find(name) -> obj, play(obj, location), load(name) -> obj|nil}
function M.new(d)
 local self={names=nil,scanned_at=-1e9,chosen={},played=0,logged={}}
 -- V178: the full list is read only when needed (it was re-read on any reload
 -- more than 30 s after the last one: a hitch each time)
 function self:scan(now)
  if self.names then return end
  self.scanned_at=now
  local ok,list=pcall(d.sound_names)
  self.names=ok and list or {}
  self.chosen={}
  local shown={}
  for _,n in ipairs(self.names) do
   local l=n:lower()
   if M.gunny(n) and not has(l,'fire') and not has(l,'damage') and #shown<160 then
    shown[#shown+1]=(n:match('/Game/(.-)/[^/]*$') or '?')..'/'..(n:match('[^/%.]+$') or n)
   end
  end
  d.log('GUN SOUNDS: '..#self.names..' sounds loaded; gun-like: '..(#shown>0 and table.concat(shown,',') or 'none'))
 end
 -- V261: hold on to a sound so the game keeps it in memory (d.pin makes something that refers to it)
 self.pins={};self.pinned=0;self.pin_fails=0
 function self:keep(name,obj)
  if not d.pin or obj==nil then return end
  local p=self.pins[name]
  if p~=nil and (not d.alive or d.alive(p)) then return end
  if self.pin_fails>=3 then return end
  local ok,c=pcall(d.pin,obj)
  if ok and c~=nil then self.pins[name]=c;self.pinned=self.pinned+1
  else
   self.pin_fails=self.pin_fails+1
   d.log('GUN SOUNDS: a sound could not be held in memory ('..self.pin_fails..' of 3 tries) | '..tostring(ok and 'nothing made' or c))
  end
 end
 -- V261: the sound if it is in memory now. Never loads.
 function self:have(name)
  local ok,v=pcall(d.find,name)
  if ok and v then self:keep(name,v);return v end
  return nil
 end
 -- V247: load the held gun's own sounds now (once per gun model)
 self.loaded={};self.prepared={}
 function self:load(name)
  local o=self.loaded[name]
  if o~=nil then
   if o==false then return nil end
   local ok,v=pcall(d.find,name);if ok and v then return v end
  end
  local got=nil
  if d.load then local ok,v=pcall(d.load,name);if ok then got=v end end
  self.loaded[name]=got or false
  return got
 end
 -- V250: the loading is spread out: it starts PREP_DELAY s after the gun is first
 -- held and loads one sound every PREP_STEP s (V247 loaded all of them at the
 -- moment of the weapon switch: a load waits for everything the game is still
 -- loading, which made each switch hitch for 0.6-0.9 s). A reload before then
 -- loads the one sound it needs.
 self.queue={}
 function self:prepare(asset,now)
  local key=tostring(asset)
  if self.prepared[key] then return end
  self.prepared[key]=true
  local e=M.known(asset)
  if not e then d.log('GUN SOUNDS: no list of its own for '..(key:match('[^/%.]+$') or key)..'; sounds are looked for among the loaded ones');return end
  -- V261: nothing is loaded when a gun is first held (each load stalled the game for
  -- 0.3-0.6 s). What is in memory is found when it is played, and held on to.
 end
 -- V259: every known gun's sounds are loaded once, shortly after the world starts (one
 -- sound every PRELOAD_STEP s), so that drawing a gun for the first time loads nothing.
 -- Each load is timed; the log line at the end says what it cost.
 function self:prepare_all(now)
  if self.all_started then return end
  self.all_started=true
  local job={gun='every known gun',dir='*',items={},got={},miss={},names={},due=(now or 0)+M.PRELOAD_DELAY,all=true,ms=0,worst=0,n=0,first=0,after=0,slow=0}
  local seen={}
  for _,e in ipairs(M.KNOWN) do
   local actions={}
   for action in pairs(e.s) do actions[#actions+1]=action end
   table.sort(actions)
   for _,action in ipairs(actions) do
    local full=M.full(e.dir,e.s[action])
    if not seen[full] then seen[full]=true;job.items[#job.items+1]={action=action,name=e.s[action],full=full} end
   end
  end
  table.insert(self.queue,1,job)
 end
 function self:tick(now)
  now=now or 0
  -- V261: once, AHEAD_CHECK_S after loading ahead: are the sounds still in memory?
  if self.check_at and now>=self.check_at then
   self.check_at=nil
   local still=0
   for _,name in ipairs(self.check_names or {}) do local ok,v=pcall(d.find,name);if ok and v then still=still+1 end end
   d.log(string.format('GUN SOUNDS: %d of %d still in memory %d s after loading (held by the mod: %d)',still,#(self.check_names or {}),M.AHEAD_CHECK_S,self.pinned))
  end
  local job=self.queue[1]
  if not job or now<job.due then return end
  local clock=d.clock or os.clock
  local frame_ms=0
  while #job.items>0 do
   local it=table.remove(job.items,1)
   local obj=self:have(it.full)
   local ms=0
   if not obj then
    local t0=clock()
    obj=self:load(it.full)
    ms=(clock()-t0)*1000
    job.n=job.n+1;job.ms=job.ms+ms
    if ms>job.worst then job.worst=ms end
    if job.n==1 then job.first=ms
    else
     frame_ms=frame_ms+ms
     if ms>job.after then job.after=ms end
     if ms>M.AHEAD_SLOW_MS then job.slow=job.slow+1 end
    end
    if obj then self:keep(it.full,obj) end
   end
   if obj then job.got[#job.got+1]=it.action;job.names[#job.names+1]=it.full else job.miss[#job.miss+1]=it.action..'='..it.name end
   -- the load straight after the first one is slow as well: loading ahead cannot be cheap here
   if job.slow>=1 or job.ms>M.AHEAD_TOTAL_MS then job.stopped=true;break end
   if frame_ms>M.AHEAD_FRAME_MS then break end -- the rest next frame
  end
  job.due=now
  if #job.items==0 or job.stopped then
   table.remove(self.queue,1)
   if job.stopped then
    d.log(string.format('GUN SOUNDS: loading ahead stopped after %d loads (first %.0f ms, then %.0f ms each: slow here) | in memory=%d | left to the game=%d | a gun\'s own reload sounds then play once the game has loaded them (after its first reload)',
     job.n,job.first,job.after,#job.got,#job.items+#job.miss))
   else
    d.log(string.format('GUN SOUNDS: all known guns loaded ahead | sounds=%d | not found=%d | loads=%d | total_ms=%.0f | first_ms=%.0f | slowest_after_first_ms=%.0f | held in memory=%d',
     #job.got,#job.miss,job.n,job.ms,job.first,job.after,self.pinned))
   end
   self.check_names=job.names;self.check_at=now+M.AHEAD_CHECK_S
  end
 end
 function self:play(action,asset,location,now)
  -- V247: the gun's own sound by name first
  local own=M.known_for(asset,action)
  -- V312: a bow or crossbow never borrows another gun's sound (it got a pistol's magazine
  -- and a sniper's bolt: "manually reloading the crossbow sounds like a gun")
  if not own and string.lower(tostring(asset or '')):find('bow',1,true) then return false end
  if own then
   -- V261: only what is in memory (never a load here: it stalled the reload for 0.3-0.6 s).
   -- Not there yet = no sound this time; nothing is borrowed from another gun.
   local obj=self:have(own)
   -- V262: not in memory: loaded now. A load itself takes no measurable time (V261 log); if one
   -- ever takes longer than AHEAD_SLOW_MS, loading at a reload is off for the rest of the session.
   if not obj and not self.no_lazy and self.loaded[own]~=false then
    local clock=d.clock or os.clock
    local t0=clock()
    obj=self:load(own)
    local ms=(clock()-t0)*1000
    if obj then self:keep(own,obj) end
    self.lazy=(self.lazy or 0)+1
    if ms>M.AHEAD_SLOW_MS then
     self.no_lazy=true
     d.log(string.format('GUN SOUNDS: loading %s at the reload took %.0f ms; no more loading at a reload this session',own:match('[^/%.]+$') or own,ms))
    elseif self.lazy<=4 then
     d.log(string.format('GUN SOUNDS: %s loaded when it was needed (%.0f ms) | found=%s',own:match('[^/%.]+$') or own,ms,tostring(obj~=nil)))
    end
   end
   if obj then
    local ok=pcall(d.play,obj,location)
    if ok then self.played=self.played+1 end
    if ok then return true end
   end
   self.not_yet=(self.not_yet or 0)+1
   if self.not_yet<=6 then d.log('GUN SOUNDS: '..action..' on '..(tostring(asset):match('[^/%.]+$') or '?')..' is not in memory; no sound this time') end
   return false
  end
  self:scan(now or 0)
  local key=action..'|'..tostring(asset)
  local c=self.chosen[key]
  if c==nil then
   local name,sc=M.pick(self.names or {},action,M.gun_tokens(asset))
   c=name or false
   self.chosen[key]=c
   self.scores=self.scores or {};self.scores[key]=sc or 0
   if not self.logged[key] then
    self.logged[key]=true
    d.log('GUN SOUNDS: '..action..' on '..(tostring(asset):match('[^/%.]+$') or '?')..' -> '..tostring(name and ((name:match('/Game/(.-)/[^/]*$') or '?')..'/'..(name:match('[^/%.]+$') or name)) or 'nothing found')..(name and (' (score '..sc..')') or ''))
   end
  end
  if not c then
   -- nothing yet: the game may load it with its own reload; look again later
   if (now or 0)-self.scanned_at>=60 then self.names=nil end -- V261: 60 s (was 10; listing every sound is a stall)
   return false
  end
  -- a borrowed sound (not this gun's own): look once a minute whether its own got loaded
  if (self.scores and (self.scores[key] or 0)<30) and (now or 0)-self.scanned_at>=60 then self.names=nil end
  local obj=d.find(c)
  if not obj then self.chosen[key]=nil;return false end
  local ok=pcall(d.play,obj,location)
  if ok then self.played=self.played+1 end
  return ok
 end
 return self
end

-- The game calls (UEVR): loaded SoundCue / SoundWave / MetaSound assets, played at a place.
function M.game(u,api,log)
 local objs={}
 local gs=nil
 local function sound_names()
  local list={};objs={}
  for _,cn in ipairs({'Class /Script/Engine.SoundCue','Class /Script/Engine.SoundWave','Class /Script/MetasoundEngine.MetaSoundSource'}) do
   pcall(function()
    local cls=api:find_uobject(cn)
    if not cls then return end
    for _,o in ipairs(cls:get_objects_matching(false) or {}) do
     local n=nil;pcall(function() n=o:get_full_name() end)
     if n and not n:find('Default__',1,true) and n:find('/Game/',1,true) then list[#list+1]=n;objs[n]=o end
    end
   end)
  end
  return list
 end
 -- V262: is it in memory? Asked of the asset registry. The V261 timing lines showed where the
 -- 0.3 s per sound went: not into loading (every step 0 ms) but into find_uobject(name) for a
 -- sound that is NOT loaded - UEVR then goes through every object of the game (about 290 ms).
 -- So a name is never looked up that way any more: what we were handed before is remembered,
 -- anything else is asked of the registry (0 ms).
 local reg,ksl=nil,nil
 local function helpers()
  if reg==nil then reg=u.find_default_instance('Class /Script/AssetRegistry.AssetRegistryHelpers') or false end
  if ksl==nil then ksl=u.find_default_instance('Class /Script/Engine.KismetSystemLibrary') or false end
  return reg and ksl and true or false
 end
 local function good(o)
  if o==nil then return false end
  local ok,v=pcall(function() return u.getValid(o) end)
  return ok and v~=nil
 end
 local function find(n)
  local o=objs[n]
  if o~=nil then
   if good(o) then return o end
   objs[n]=nil
  end
  local got=nil
  pcall(function()
   if not helpers() then return end
   local data=u.getAssetDataFromPath(n)
   if reg:IsAssetLoaded(data)==true then got=reg:GetAsset(data) end
  end)
  if good(got) then objs[n]=got;return got end
  return nil
 end
 local function play(obj,loc)
  gs=gs or u.find_default_instance('Class /Script/Engine.GameplayStatics')
  local pawn=api:get_local_pawn(0)
  local ok=false
  if loc then ok=pcall(function() gs:PlaySoundAtLocation(pawn,obj,u.vector(loc.X,loc.Y,loc.Z),u.rotator(0,0,0),1.0,1.0,0.0,nil,nil,nil,nil) end) end
  if not ok then gs:PlaySound2D(pawn,obj,1.0,1.0,0.0,nil,nil,false) end
 end
 -- V247: load a sound asset by its full name (the asset registry; blocks for a moment the first time)
 -- V261: the same steps as the library's getLoadedAsset, with the two helper objects looked
 -- up once, and the first three loads timed step by step in the log.
 local timed,old_way=0,false
 local function load(n)
  local f=find(n)
  if f then return f end
  local o=nil
  if not old_way then
   local ok,err=pcall(function()
    if not helpers() then error('the engine helpers were not found') end
    local t0=os.clock()
    local data=u.getAssetDataFromPath(n)
    local t1=os.clock()
    local was=reg:IsAssetLoaded(data)
    local t2=os.clock()
    if not was then ksl:LoadAsset_Blocking(reg:ToSoftObjectPath(data)) end
    local t3=os.clock()
    o=reg:GetAsset(data)
    local t4=os.clock()
    timed=timed+1
    if timed<=3 then
     log(string.format('GUN SOUNDS load timing %d | %s | asset_data_ms=%.0f | is_loaded_ms=%.0f (%s) | load_ms=%.0f | get_ms=%.0f',
      timed,n:match('[^/%.]+$') or n,(t1-t0)*1000,(t2-t1)*1000,tostring(was),(t3-t2)*1000,(t4-t3)*1000))
    end
   end)
   if not ok then
    old_way=true;o=nil
    log('GUN SOUNDS: the quick way to load failed ('..tostring(err)..'); the library\'s own way is used')
   end
  end
  if old_way then o=u.getLoadedAsset(n) end
  if good(o) then objs[n]=o;return o end
  return nil
 end
 -- V261: something of the game's that refers to the sound, so the game keeps the sound in
 -- memory: a sound player that is made and never started (it lives as long as the world).
 local function pin(obj)
  gs=gs or u.find_default_instance('Class /Script/Engine.GameplayStatics')
  local pawn=api:get_local_pawn(0)
  if pawn==nil then return nil end
  local c=gs:CreateSound2D(pawn,obj,1.0,1.0,0.0,nil,false,false)
  local ok,v=pcall(function() return u.getValid(c) end)
  if ok and v~=nil then return c end
  return nil
 end
 local function alive(c)
  local ok,v=pcall(function() return u.getValid(c) end)
  return ok and v~=nil
 end
 return M.new({log=log,sound_names=sound_names,find=find,play=play,load=load,pin=pin,alive=alive})
end

return M
