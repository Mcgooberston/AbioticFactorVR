ABIOTIC FACTOR VR - a UEVR profile with hands, a body and VR controls
Public build V291

NEW IN V291
- All five keypad hackers are held the same way (item fit and hand).

NEW IN V290
- New default fits: keypad hackers, the controller and the grinder disk
  sit properly in the hand; magazine positions for the Magnum, security
  pistol, Gatekeeper rifle and sniper rifle updated.
- Per-weapon editor: "Paste" and "Snap" also move the item only.

NEW IN V289
- Multiplayer: other VR players move smoothly, also when they wave fast.
  * Their body no longer shakes with their aiming hand: its turn is now
    held in the world instead of being corrected a frame late.
    (Multiplayer > "Hold their body steady", on.)
  * Their head and hands are drawn from their data at the moment each
    piece was taken, a twentieth of a second behind, instead of chasing
    the newest packet. Best when both players have V289 or newer; with
    an older version on the other side it still works, a little less even.

NEW IN V288
- The inventory tablet is HELD in your LEFT hand when it opens: it goes
  exactly where your hand goes (before, it stood still until your hand
  had moved away and then drifted after it).
  * LEFT trigger: sets it down - it floats where it is, hand free.
  * Set down, squeeze the LEFT trigger: you carry it for as long as you
    squeeze; let go and it stays there.
  * BOTH triggers: resize - pull your hands apart to make it bigger,
    together to make it smaller.
- Steam Frame: the LEFT trigger (and resizing) on the tablet now works.
  The headset's second controller slot was wiping the trigger out.
- Wrists in suits and arm armour (hazmat suit, fire suit, ...): the flat
  disc round the wrist is gone; the glove part is drawn back inside the
  sleeve. (Body > "Clean wrists", on.)
- Per-weapon editor: changing an item's position or direction moves the
  ITEM in your hand again. (Since V222 it turned your hand, wrist and
  forearm instead.) "Reset complete selected weapon profile" gives the
  item back to the game's own hold.
- Choosing where to respawn: the game's own colours are kept (no yellow
  paint); your choice is the row drawn larger. It now also works after
  being downed first, answers the stick and A at once, and no longer
  runs through the list by itself on a Steam Frame.
- UEVR's D-pad shifting is on by default.
- Multiplayer: a "SHARE COST" line in log.txt now shows what drawing
  another VR player costs (it is the mod's largest cost; being worked on).

NEW IN V287
- Recommended UEVR: UEVR Deluxe, https://uevrdeluxe.org/ (an easier
  launcher around the same UEVR). Install steps updated for it.

NEW IN V286
- UE4SS is now recommended for everyone (melee hits at the weapon tip,
  arrows and bolts from the crossbow): get it from
  https://www.nexusmods.com/abioticfactor/mods/35 and see "UE4SS
  COMPANION" below.
- Hands visible but not moving? See "HANDS DON'T MOVE" below.

NEW IN V285
- The view is centred on your head by default (the author's own
  4 cm sideways camera offset is no longer shipped).

NEW IN V284
- Clean wrists (long-sleeved clothes): the sleeve's cuff keeps its own
  round shape around your hand. The flat disc at the wrist is gone and
  the cuff is no longer pulled in. Rolled / short sleeves, armour and
  suits still use the older wrist for now. Body, Arms & Suits >
  "Clean wrists" (on).

NEW IN V283
- Multiplayer: other VR players' bodies no longer shake when they wave
  their arms. Their body now turns with the body the game draws (it used
  to chase the game's network updates), and their hands and head glide
  between updates instead of snapping. Each player sees the others
  smoothly once THEY have V283; mixed versions still play together.

NEW IN V282
- Release build: starting settings refreshed from the author's latest,
  and a full check (all scripts load, tests, settings files, log).
  No changes to how anything works since V281.

NEW IN V281
- Vehicles: your view now sits 8 cm lower instead of 30 cm (30 was too
  low). The slider in Start Here still changes it.

NEW IN V280
- Crisper picture: new "Crisp picture" choice in Start Here (frame rate
  section), on "Crisp" by default: stronger sharpening and sharper
  textures at no real cost. "Extra crisp" also sharpens the
  anti-aliasing for a small cost. It covers the world and the wrist
  panels. The floating menus and the tablet are as sharp as the game
  window is large (see the Windows scaling note in V272).
- Moving wrist panels by pointing at them is now off unless you switch
  it on (Start Here: "Move wrist panels by hand").
- While a magazine or bolt is in your LEFT hand, or you hold the slide
  or string, or a bolt waits for its string, the LEFT grip no longer
  grabs the gun two-handed. Any other time it works as before.
- Starting settings updated from the author's latest (wrist layout,
  hand defaults, tablet, crossbow).

NEW IN V279
- Muzzle flash: the light now sits inside the barrel instead of out in
  front of the gun, reaches about a third as far and is about a fifth as
  bright. Start Here: "Muzzle flash brightness" slider (0 = no flash).
- Crossbows load by hand: after a shot, hold the LEFT trigger over your
  LEFT shoulder to take a bolt (only if you carry bolts), bring it to
  the string, keep holding and pull the string back. It will not fire
  until the string is back. The reload button still works as before.
  Start Here: "Crossbows: load by hand" box (on).

NEW IN V278
- The inventory tablet now shows the game's own menu picture instead of
  a copy drawn inside the world: exact colours (no wash-out, no glow),
  the sharpest text the headset can show, steady even when the frame
  rate dips, and it costs nothing to draw. It leans like a tablet at
  your LEFT hand, same size, lean and place as before.
- It comes along with your LEFT hand but holds still while the hand is
  still, so words stay readable. Hold the LEFT trigger to carry it and
  leave it in the room; both triggers resize it.
- A thin outline shows around the tablet while it moves.
- Opens in place with a small grow (no more flash of the menu on your
  face first) and is gone the moment the inventory closes.
- Limits: it faces the way you were facing when you opened it (close
  and open to re-face) and does not roll with the wrist.
- Start Here > Menus on a tablet: "True picture" box (on). If it leans
  the wrong way (tips up over your head), tick the box under it. Untick
  "True picture" to get the old in-world tablet back.

NEW IN V277
- The tablet always opens at your LEFT hand. The option to have it open
  again where you left it is gone. (You can still carry it with the LEFT
  trigger and resize it with both triggers while it is open.)

NEW IN V276
- Tablet colours: new "Native colours" box (on): the tablet shows the
  menu exactly as the flat game does - the brightness and contrast
  sliders are ignored while it is on.
- Tablet no longer gives up for the rest of the session if the game
  window loses the keyboard (for example after taking the headset off);
  only that one opening falls back to the floating menu.
- Starting settings updated again from the author's latest (item
  placements, dialogue wrist placement, game grips).

NEW IN V275
- This download now carries the author's own current settings as the
  starting settings: hand and weapon calibrations, weapon profiles, HUD
  and wrist layout, tablet (sharp, size, place), graphics choice
  ("Faster"), scope, body, pointer and the UEVR profile (config.txt).
  If you already have your own settings, copy your "data" folder and
  config.txt somewhere safe BEFORE installing over them - installing
  replaces them with these.

NEW IN V274
- Vehicles: your view sits 30 cm lower while you are in a vehicle, so
  your head no longer goes through the roof. Back to normal when you get
  out. Start Here: "In a vehicle: view lower by" slider (-80 to +20 cm).

NEW IN V273
- Sharp tablet screen is on by default (no fuzz when you move). Before,
  the mod quietly switched it off again at every start. You can still
  untick it in Start Here and that choice is kept.

NEW IN V272
- Tablet resize: hold BOTH triggers with your hands on two sides of the
  tablet and pull apart to make it bigger, push together to make it
  smaller. Either trigger can go first. It stays where it is while you
  resize; let go and the size is kept. LEFT trigger alone still carries it.
- Tablet sharpness: the tablet's picture is as big as the game's window.
  With Windows display scaling at 150 percent the game window is only
  1707x960 on a 2560x1440 screen. For a sharp tablet (and sharper menus):
  right-click AbioticFactor-Win64-Shipping.exe > Properties >
  Compatibility > Change high DPI settings > tick "Override high DPI
  scaling behavior", choose "Application". One time; undo the same way.

NEW IN V271
- Vehicles move: UEVR's "roomscale movement" kept putting the vehicle
  back under your head every frame. It is now switched off while you sit
  in a vehicle and back on when you get out.
- The steering wheel is gone. Drive with the left thumbstick as in the
  game (grips work as normal in vehicles again).
- Bullets come from the barrel again: while a gun is held, pointing at
  pickups with your hand no longer borrows the game camera (a shot in
  the same moment started from your hand).

NEW IN V270
- Steering wheel: when the game's own wheel is far below your head (for
  example when you play standing), it is now lifted up to your hands.
- Driving: while you sit in a vehicle the log now writes what the
  vehicle itself does (does it really move, does your view move with
  it, throttle, brake, handbrake, gear, speed), to find why it will not
  drive.

NEW IN V269
- Watch: the face should show again when you look at it. The mod used to
  hide the game's own watch in a way that made the game switch the watch
  face off too. Now it is only kept out of the picture.
- Gatekeeper rifle: plays its own reload sounds (the same ones its game
  animation uses).
- Shield: a blocked hit is felt in the hand more reliably (the mod now
  also watches for the game's own "shield hit" animation).
- Graphics "Faster": three more lighting savings, taken from the game's
  own Medium lighting setting.

NEW IN V268
- The steering wheel now starts exactly on each vehicle's own steering
  wheel (forklift, security cart, SUV, ATV, sleigh), tilted the same way.
  The game's own wheel never turns, so it is hidden while yours is shown
  (Start Here > "Hide the game's own steering wheel").

NEW IN V267
- Steering wheel you can see: a wheel is drawn where you steer, and it
  turns with your hands (red mark at the top). It runs back to the middle
  when you let go.
- Put the wheel where you want it: in a vehicle, squeeze BOTH grips with
  your hands away from the wheel and hold 1.2 s (small ticks count it
  down). The wheel goes between your hands, as big as their distance,
  facing you. Kept for that kind of vehicle. Start Here has "show the
  wheel", "turns the wrong way" and "forget the places".
- A grip at the wheel never goes to the game (no radial menu while you
  steer).
- Inventory tablet colours are right again: the V265 "sharp" screen showed
  them wrong and is now off (the box is still in HUD & Menus).

NEW IN V266
- Vehicles: your hands, wrist HUD and watch now stay while you drive, and
  nothing is rebuilt when you get out (that rebuild was the lag on getting
  out). Start Here > "In a vehicle: keep your hands ...".
- Steering wheel: in a vehicle, squeeze a GRIP with a hand at the steering
  wheel and turn it; let go and it runs back to the middle. The stick still
  steers when no hand is on the wheel; forward and back stay on the stick.
  If the vehicle has no part named for steering, the wheel is a place about
  40 cm in front of and 32 cm below your head.
- Inventory tablet: while you carry it with the LEFT trigger, squeeze the
  RIGHT trigger too and pull your hands apart or together to resize it. The
  size is kept (20 to 120 cm).
- Scope: it no longer comes on while the gun is still low. It comes on when
  the scope is at most 13 cm below your eye (Weapons > scope > "comes on
  when the scope is at most this far BELOW your eye").
- UEVR's own menu (Insert) is put back to a normal size once if it had
  become huge.
- Watch: if the game says you are looking at the watch and its face stayed
  dark, the face is switched on for as long as you look.

NEW IN V265
- Livelier colours: more colour and a little more contrast, on top of the
  game's own look (not brighter, not a gamma change). Performance tab >
  PICTURE COLOURS: "Livelier colours", "Colour strength" (default 1.2),
  "Contrast" (default 1.08). 1 = exactly the game's own.
- The inventory tablet is sharp: its see-through screen no longer smears
  when you move your head or hand. HUD & Menus > "Sharp see-through
  screen" (off = the softer screen of V264).
- Quill rifle: no muzzle flash (it fires quills, there is no powder).
  Needs the UE4SS companion. The log says exactly what was hidden (lines
  starting "NO-FLASH GUN").
- Inject UEVR once the main menu is showing, not while the game is still
  starting up: injecting during startup can close the game.

WHAT YOU NEED
- Abiotic Factor (Steam).
- UEVR. Recommended: UEVR Deluxe, https://uevrdeluxe.org/
  (UEVR's own nightly builds work too).
- A PC VR headset. Tested with Steam Frame. Every headset uses the
  Quest / Rift Touch button layout.
- Recommended: UE4SS for Abiotic Factor,
  https://www.nexusmods.com/abioticfactor/mods/35
  (see "UE4SS COMPANION" below).

INSTALL
1. Close the game.
2. Unzip everything into
   %APPDATA%\UnrealVRMod\AbioticFactor-Win64-Shipping
   and replace files if asked. (Paste %APPDATA%\UnrealVRMod into the
   File Explorer address bar to get there.) This works with UEVR Deluxe
   and with UEVR's own injector. With UEVR's own injector you can
   instead press "Import Config" and choose this zip.
3. Start Abiotic Factor, then start it in VR from UEVR Deluxe (or
   inject with UEVR, OpenXR) once the main menu is showing.
   Install with the game CLOSED. UEVR saves its own settings over the
   mod's config.txt while it runs.
4. Recommended: install UE4SS and the companion (see "UE4SS COMPANION").

HANDS DON'T MOVE (you see hands stuck in one pose)
- Virtual Desktop: run through SteamVR instead of Virtual Desktop's own
  OpenXR runtime (start SteamVR from Virtual Desktop, then inject). This
  fixed it for a Game Pass player.
- Game Pass / Xbox app: the game runs under a different name, so UEVR
  looks in a different profile folder. Note the name UEVR shows for the
  game (likely AbioticFactor-WinGDK-Shipping), select it and press
  Import Config again, or unzip the mod into
  %APPDATA%\UnrealVRMod\<that name>. Seeing other VR players' bodies
  in multiplayer works between Steam copies only.

SHOOTING
- Bullets hit where the barrel points. (The game fires from your head along
  where the camera looks; the mod now turns that aim onto the barrel's target.)
  Start Here > WEAPONS: "Bullets hit where the barrel points". Off = as before.
- Arrows, bolts and rockets start at the muzzle (same section).
- Recoil: each shot lifts your aim as in the flat game. "Recoil: how much each
  shot lifts your aim" (same section): 0 = none, 1 = the game's own, 2 = double.
- Effects the game puts on its own part of a gun (the vacuum's air stream,
  charge glows) sit on that part of the gun you see and point the same way.

HOW THINGS SIT IN YOUR HAND
- Everything in your RIGHT hand is gripped where the game itself grips it:
  guns, melee weapons, tools and other items. No fitting per item.
- Guns stay straight along your controller. Melee weapons, tools and items
  keep the direction of your own fit (so swings feel the same). Your hand
  turns at the wrist to hold each one exactly as in the flat game.
- The first time you hold something the mod has not seen, it uses your fit
  for 1.5 to 4 seconds (hold it still), then moves once and is remembered.
  Start Here > WEAPONS:
  "Everything in your RIGHT hand is held the way the game holds it"
  "Melee weapons, tools and other items too"
  "Turn my hand at the wrist to hold things exactly as the game does"
  "Gun direction"  Straight along my controller / Exactly as the game turns it.
  "Use my own fit for the thing I am holding now"  for one that looks wrong
  (tick it before using the fit editor to move that item).
  "All guns: move gun and hand together" and "All guns: direction".
- Parts of an item that have no picture of their own (glowing cells, screens,
  plasma) take the colour the game gives them, or mid grey. They used to be
  plain white.

FRAME RATE
- "Faster" graphics are the default, with "Crisp picture" sharpening.
  "Max FPS" gives the most frames (interiors a little darker and flatter).
- Performance tab: "Graphics for VR", four choices from slowest to fastest:
  the game's own settings; "Balanced" (the lighting kept, a little cheaper,
  no fog or lens effects); "Faster" (bounce lighting kept but at its
  cheapest, softer lamp shadows, no fog or reflections); "Max FPS" (no
  bounce lighting, no reflections). "Render size %" draws fewer pixels
  (softer picture). They change at once, so you can compare in the headset.
- Performance tab > "Background checks": Light (the default) re-checks your
  hands and held item far less often; a change is still seen at once. If
  something you hold ever looks wrong for a moment, choose Thorough.
  On Light and Lightest the routine once-a-second look at your whole
  character and the twice-a-second HUD upkeep are spread over several
  frames instead of being done in one.
- Performance tab: "Scope picture a little softer and cheaper to draw"
  (768 instead of 1024). Off by default.
- Performance tab > FEATURES YOU CAN SWITCH OFF: each box really stops that
  feature's work (melee wall stop, shield blocking, manual
  reload, body and arms, scopes, wrist health bar, other players' arms...).
- Performance tab > PERFORMANCE MONITOR: tick "Measure now" to see what the
  mod's scripts cost, part by part, and how much of each frame is NOT the mod
  (the game, the graphics card, UEVR). It starts off every session.
- "Test: make the picture blurry for 4 seconds" shows whether graphics
  commands reach the game at all. No blur = they do not; report it.
- Once a minute the log gets a line starting PROFILE with your frame rate
  and what each part of the mod costs.

MENU CURSOR
- If the RIGHT controller cannot move the menu cursor (seen on Valve Index),
  the cursor follows where you LOOK after about a second; the trigger still
  clicks. Start Here > CONTROLLERS AND MENUS > "Menu cursor follows" lets
  you choose: automatic, controller only, or always where you look.
- Still stuck? Same section: untick "Menus: point and click with the RIGHT
  controller" to use the sticks and buttons in menus.
- Hand shake is smoothed out of the cursor; real moves are not slowed.
  "Pointer smoothing (0 = off, 1 = strongest)", default 0.5.
- The mod draws its own pointer dot at the cursor in every menu (title
  screen, inventory, with a gun in hand). Same section: "Menu pointer: show
  the mod's own dot in every menu". If you ever see two dots, untick it.
- No pointer at all? Send log.txt: the line "MENU POINTER STATE" says why.
- The inventory on a tablet: HUD & Menus > MENUS ON A TABLET AT YOUR LEFT
  HAND. Only the inventory goes on a tablet; every other menu is the big
  floating menu. ("Other menus on the upright tablet too" brings the old
  way back.)
- Inventory tablet: hold the LEFT trigger to pick it up and move it; let go
  and it stays in the room. It opens there again the next time if that
  place is still within reach of your left hand; otherwise it rises out of
  your hand. HUD & Menus > "The tablet opens again where you left it"
  (untick = always on your hand).
  With the tilting tablet switched off, hold your left hand up and open
  the inventory: it opens tablet sized just above that hand and follows it.
  Point and click with the right hand as usual. Hand down when you open =
  the big menu. Every other menu, PCs and the main menu are the big menu.
  It rises out of your hand with a buzz and drops back when the menu closes
  (same section; untick for none).
- Same section, TILTING TABLET: "Tablet turns with your wrist". The
  inventory, chests, benches, crafting and journal are shown on a tablet
  that follows your left wrist's tilt. On by default. The pause menu stays
  upright. The screen is see-through like the floating menus (untick for a
  solid dark screen) and its colours are converted to match the flat game;
  "Screen brightness" and "Screen contrast" adjust it, and the line under
  them says whether the conversion works on your PC. If the screen stops
  answering, the mod notices within about two seconds and switches to the
  upright tablet by itself; you can also drop your left hand to your side
  for a second to get the upright tablet at once. If anything looks wrong,
  untick it and send log.txt (lines starting "TILT TABLET" and
  "TABLET COLOURS").
  Item tooltips, the right-click menu and small popups (split stack,
  rename, yes/no) show on the tilting tablet too.
- In menus, what your right hand holds goes out of sight so the hand is free
  to point (same section; untick to keep it in view).

FIRST TIME IN THE HEADSET
- Open the UEVR menu. Tabs: "Abiotic VR - Start Here" (the basics),
  "Performance", "HUD & Menus", "Hands & Weapons", "Body, Arms & Suits",
  "Multiplayer" and "Advanced" (fine tuning; not needed to play).
- At the top of that page: "Face forward",
  snap turn, "I am playing seated", and "Set my standing height"
  (stand up straight, then press).
- Everything else is in the sections below it and on the other tabs.
  Tabs marked "Dev only" are for tuning; leave them alone.
- If anything feels wrong: the first button on the Start Here tab,
  "Reset everything to the working setup". Press it twice, then
  restart the game. (Single areas can still be reset under
  "IF SOMETHING BREAKS" at the bottom.)

HOW IT PLAYS
- Your hands are tracked; you aim and shoot with your right hand.
  Bring your left hand to the front of a long gun to hold it with
  both hands (your left hand buzzes when it takes hold).
- Guns kick back and up when they fire, less with both hands on them.
  Beam weapons (laser pistol, heavy laser...), crossbows, the magbow and
  the quill rifle do not kick and make no muzzle flash, as in the flat game.
- Weapons added by other mods (for example the Jotun machine gun): the mod
  asks the game what they are. A modded gun is handled like the game's own
  guns: your right hand holds it where the game does, your left hand takes
  it where the game's own left hand holds it (learned a few seconds after
  you first hold it), and the gun's fire and reload animations play on the
  gun you see. A modded melee weapon is handled as a melee weapon.
- Quill rifle: its quills sit in the gun you see and come and go with the
  rounds left, as in the flat game.
- The start menu view sits closer to the scene (Body, Arms & Suits page,
  "Start menu: move the view forward"; 0 turns it off).
- Smoother: fewer background checks and no regular hitch from the HUD scan.
  If the item in your hand ever acts oddly, choose "Thorough" for
  "Background checks" on the Performance tab.
- Wrists are flush with the arm (no pinch where the sleeve meets the hand).
  "Wrist width" under ARMS & ELBOWS adjusts it.
- Multiplayer (test): players who all have this mod see each other's real
  arms, hands, head and body follow their VR headset and controllers. Steam
  copies of the game only. Everyone needs the SAME version of this mod.
  Multiplayer tab > "SEE OTHER VR PLAYERS". If the arms cannot be
  shown, floating markers appear instead (ball = head, blocks = hands).
  The Employee Locator's see-through-walls outline is drawn on a VR
  player's VR body (arms where their controllers are), not on the game's.
- Changing keybinds in VR: click a keybind on the game's CONTROLLER page
  with the laser pointer, let go of the trigger, then press the button
  you want (12 seconds). The game records the real button you pressed.
  The pointer's click is never saved as "Left
  Mouse Button" any more. Keyboard keys still need a keyboard.
- Point at items and chests with your right hand.
- Inventory, chests and PCs open as a panel standing in the room in
  front of you. Point and pull the trigger to click. Near a wall or a
  chest the panel comes closer so it is never inside anything.
- The HUD sits ahead of your chest instead of on your face.
- Melee weapons never move in your hand: touching a wall buzzes and
  a fast touch can hit. A hit that lands buzzes hard in your hand
  (UE4SS companion). Hits land where the tip of the
  weapon actually is.
- Shields sit on your left forearm and block where they really are: hold
  the shield between you and the attacker (covering your head, chest or
  belly) and the block is on - no button. A shield hanging at your side
  or pointing the wrong way blocks nothing. With nobody near, holding it
  up in front of you blocks. Your shield arm buzzes when a hit is blocked.
  (The game still decides how much damage a block stops.)
  The shield on your arm is OFF by default (Hands & Weapons > SHIELD ON
  YOUR ARM > "Show the shield on your left arm"). While it is off you block
  as in the flat game: hold the LEFT trigger. Your left hand buzzes when
  a hit is blocked.
- Small ticks in your hands (Start Here > BODY, HEIGHT AND FEEL > "Small
  ticks in your hands"): your left hand takes the foregrip, the scope
  switches on, an item's tooltip comes up on the tablet.
- Grenades: hold the trigger, let go to throw (the game's own throw arc).
- The hotbar wheel (left bumper) opens at your left hand. Keep the
  bumper held and move your left hand toward a slot: it lights up and
  buzzes; let go to pick it. The thumbstick still works too.
- Holsters: hold an item at your right hip or over your right shoulder and
  squeeze grip to holster it there; grip there again to draw it. Holding
  another item there swaps them.
- Wrist HUD: point your right index finger at a wrist panel (it grows a
  little to show which one), squeeze
  right grip, move it where you like and let go - it stays there.
- Angle or move any weapon in your hand from the Hands & Weapons tab
  ("ADJUST THE ITEM IN YOUR HAND").
- Optional: crouch in real life to crouch in the game (switch it on
  under "BODY, HEIGHT AND FEEL"; it is off when seated).
- You feel hits, low health and reloads in your hands.
- You have a body, arms and suit you can see.
- Your hands play the game's own hand animations (reloads, using
  items, punching, the wristwatch) while staying on your controllers.
- Manual reload for magazine guns: pull the LEFT trigger at the
  magazine to pull it out (let go to drop it), pull the LEFT trigger over
  your left shoulder for a new one (only if you carry ammo for the
  gun), push it into the gun, then grab the slide and pull it back.
  An empty gun must be racked before it fires. X still reloads the
  normal way. Switch it off under "WEAPONS".
- Revolver: snap the gun about 90 degrees inward (roll it left) to swing
  the cylinder out, pull the LEFT trigger over your left shoulder for rounds,
  bring them to the gun, then snap the gun back upright to close it.
- Scrapshot, pipe pistol, pipe guns, lode pistol and antique shotgun:
  snap the gun forward (tip the muzzle down, or push the gun forward) to
  break it open, take a shell over your left shoulder (LEFT trigger),
  bring it to the
  gun, then snap the muzzle back up (or pull the gun back). Pulling the trigger
  while it is open just closes it again.
- Shield or magazine not sitting right in your left hand? Adjust them
  on the Hands & Weapons tab under "SHIELD ON YOUR ARM" and "MAGAZINE IN YOUR
  HAND" (tick the box there to see a magazine while you adjust).

BUTTONS
- Quest / Rift Touch layout for every headset, Steam Frame included.
  Nothing to set up.
- Headsets and controllers: Quest, Pico, Steam Frame, Valve Index and
  anything else SteamVR or OpenXR presents as a two-stick controller.
- No menu button (Valve Index)? Hold the LEFT stick click for a moment
  without pushing the stick: that is the pause/menu button. (Start Here,
  IF SOMETHING BREAKS, to turn it off.) Left A/B are X/Y.
- Valve Index controllers are set up by the mod itself (built on
  mark-mon's "uevr-index-controls", github.com/mark-mon/uevr-index-controls):
  grips need a real squeeze, the LEFT trackpad is a D-pad when touched,
  press the LEFT trackpad hard for the pause menu, touch its bottom for
  Back. If you installed that pack yourself, remove IndexHapic.dll from
  %APPDATA%\UnrealVRMod\UEVR\Plugins so buttons are not pressed twice.
- Menus without the laser pointer: Start Here, CONTROLLERS AND MENUS,
  untick "Menus: point and click with the RIGHT controller". Menus are
  then used with the sticks and buttons, as with a gamepad in flat screen.

UE4SS COMPANION (recommended for a good VR experience)
- Makes melee hits land at the weapon tip and makes arrows and bolts
  leave from the crossbow instead of your head. Shots go where the
  barrel points, also up close.
- 1. Install UE4SS for Abiotic Factor:
     https://www.nexusmods.com/abioticfactor/mods/35
  2. Copy the companion from the OPTIONAL_UE4SS_COMPANION folder in
     this zip, as its README inside that folder says.

KEYBINDS BROKEN? (left click opens the inventory, a key is gone)
- Close the game. Open
  %LOCALAPPDATA%\AbioticFactor\Saved\Config\Windows\Settings.ini
  in Notepad, delete the line starting with PlayerInputOverrides= ,
  save. Every keybind is back to the game's default. (The game's own
  Reset button does not clear it.)

KNOWN LIMITS
- The HUD is seen at an angle when your gun hand points far to the side.
- Scopes: the game's own scope view shows. On the Start Here tab, WEAPONS:
  "working scopes". Bring the gun to your eye: the magnified picture
  shows inside the gun's own scope (sniper, rail rifle, Gatekeeper rifle,
  magbow, upgraded crossbow), looking down the scope tube. Other scoped
  guns get a floating lens. It comes on when your head is behind the scope,
  looking down it (no need to press your face to it), and the middle of the
  picture is where the bullet lands. Sliders in the SCOPES section. Off by
  default.
  Optional (off): the gun's own reticle and lens tint from the game
  (Gatekeeper green, rail rifle purple, ...); it makes the picture smaller.
- Two-handed guns: bring your LEFT hand to the gun and it takes the gun
  where the game's own first-person left hand holds it (foregrip, pump,
  barrel), fingers wrapped the game's way. Each gun is learned a few seconds
  after you first hold it. Switch: "LEFT hand holds the gun where the game's
  own left hand does" (two-hand grip section).
- Reload sounds: each gun plays its own magazine, slide, bolt, shell and
  cylinder sounds from the game, from the first reload. They are fetched
  in one moment about 3 seconds after a world starts.
- Muzzle flashes are the game's own flash animations, on the VR gun's barrel
  (needs the optional UE4SS companion; without it you get a light flash only).
- Beam weapons (laser pistol, heavy laser, deatomizer): no muzzle flash, and
  the LEFT trigger is the gun's own second function (not blocked as on
  other guns).
  The beam is the game's own, on the barrel of the gun you see, and it stays
  there while you fire (it used to jump to another place ten times a
  second). If it cannot be kept there the mod draws a plain beam from the
  barrel instead.
- A scope's picture switches off while the inventory or another menu is open.
