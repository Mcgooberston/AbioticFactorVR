ABIOTIC FACTOR VR - a UEVR profile with hands, a body and VR controls
Public build V346

Abiotic Factor in VR with tracked hands, a body you can see, guns and
melee weapons that work where they are in your hands, menus on a tablet,
a finger keyboard and in-game PCs you can point at. It is a UEVR profile
(scripts and settings) plus one small UE4SS mod, the "companion".

What changed in each version: WHATS_NEW.txt.

WHAT YOU NEED
- Abiotic Factor (Steam).
- UEVR. Recommended: UEVR Deluxe, https://uevrdeluxe.org/
  (UEVR's own nightly builds work too).
- A PC VR headset. Tested with Steam Frame and Quest 3. Every headset
  uses the Quest / Rift Touch button layout.
- REQUIRED: UE4SS for Abiotic Factor,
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
3. Install UE4SS and the companion (next section).
4. Start Abiotic Factor, then start it in VR from UEVR Deluxe (or
   inject with UEVR, OpenXR) once the main menu is showing. Not while
   the game is still starting up: that can close the game.
   Always install with the game CLOSED. UEVR saves its own settings
   over the mod's config.txt while it runs.

UE4SS COMPANION (REQUIRED)
- Melee hits, punches, use by touch, shots from the barrel, arrows and
  bolts from the bow and muzzle flashes all depend on it. Without it
  those parts do not work (log.txt says so in a line starting
  "COMPANION CHECK").
- 1. Install UE4SS for Abiotic Factor:
     https://www.nexusmods.com/abioticfactor/mods/35
  2. Copy the companion from the REQUIRED_UE4SS_COMPANION folder in
     this zip, as the README inside that folder says.
- After updating the mod, copy the companion again if WHATS_NEW.txt
  says it changed.

FIRST TIME IN THE HEADSET
- Open the UEVR menu. Tabs: "Abiotic VR - Start Here" (the basics),
  "Performance", "HUD & Menus", "Hands & Weapons", "Body, Arms & Suits"
  and "Multiplayer".
- The first line of Start Here says whether the UE4SS companion was
  found. A line starting with "!!" means it is missing or too old.
- At the top of Start Here: "Face forward", snap turn, "I am playing
  seated" and "Set my standing height" (stand up straight, then press).
- Start Here > COMFORT: degrees per snap-turn step, whether "forward"
  on the stick is where you look or where a hand points, and a comfort
  vignette (dark edges while you move with the stick; off by default).
- If anything feels wrong: the first button on Start Here, "Reset
  everything to the working setup". Press it twice, then restart the
  game. Single areas can be reset under IF SOMETHING BREAKS at the
  bottom of that tab.
- More tabs for fine tuning ("Advanced", "Dev only ...") are hidden.
  Start Here > IF SOMETHING BREAKS > "Show the Advanced and Dev only
  tabs" shows them from the next game start. You do not need them to
  play.

BUTTONS
- Quest / Rift Touch layout for every headset. Nothing to set up.
- Right trigger: shoot, use, click in menus. Right hand: aim and point.
- Left bumper: the hotbar wheel. Left stick: move. Right stick: turn.
- No menu button (Valve Index)? Hold the LEFT stick click for a moment
  without pushing the stick: that is the pause / menu button.
- Valve Index controllers are set up by the mod itself (built on
  mark-mon's "uevr-index-controls"): grips need a real squeeze, the
  LEFT trackpad is a D-pad when touched, press it hard for the pause
  menu. If you installed that pack yourself, remove IndexHapic.dll from
  %APPDATA%\UnrealVRMod\UEVR\Plugins so buttons are not pressed twice.
- Changing keybinds in VR: click a keybind on the game's CONTROLLER
  page with the pointer, let go of the trigger, then press the button
  you want (12 seconds).

HOW IT PLAYS

Hands and guns
- You aim and shoot with your right hand. Bullets go where the barrel
  points. Bring your left hand to the front of a long gun to hold it
  with both hands (it buzzes when it takes hold).
- Guns kick as in the flat game, less with both hands on them. The
  amount is each weapon's own from the game. Start Here > WEAPONS has
  the strength.
- Everything in your right hand is gripped where the game grips it.
  To move or angle one item: Hands & Weapons > ADJUST THE ITEM IN YOUR
  HAND.
- Scopes work when you bring the gun to your eye (on by default; the
  switch is Start Here > WEAPONS > "working scopes").
- Hands and what they hold stop at walls and furniture instead of
  going through them.
- Holsters: hold an item at your right hip or over your right shoulder
  and squeeze grip to put it there; grip there again to draw it.

Reloading
- X reloads the normal way, always.
- By hand, for magazine guns: LEFT trigger at the magazine pulls it
  out, LEFT trigger over your left shoulder takes a new one, push it
  into the gun, then pull the slide back.
- Revolver: roll the gun to the left to swing the cylinder out, take
  rounds over your left shoulder, bring them to the gun, roll it back.
- Break-open guns (scrapshot, pipe guns, antique shotgun): snap the
  muzzle down to open, take a shell over your left shoulder, bring it
  to the gun, snap the muzzle back up.
- Switch it off under Start Here > WEAPONS.

Melee, fists and shields
- A weapon hits what it goes into. Swing or stab; there is no attack
  button. A slow touch only clinks. Hits land where the weapon really
  is, and you feel them in your hand.
- Empty hands punch: a fast fist, moving along the forearm.
- A weapon or a gun's muzzle pushed onto a button presses it.
- Shields: hold the LEFT trigger to block, as in the flat game. A
  shield worn on the arm that blocks where it really is can be
  switched on under Hands & Weapons > SHIELD ON YOUR ARM.
- Grenades: hold the trigger, let go to throw. Start Here > WEAPONS >
  "Throw with your arm" makes them fly the way your hand moved (off by
  default).

Using things
- Point at items, chests and doors with your right hand and use them.
- You can also press buttons and use things by touching them with an
  index finger (Start Here > "Use things by touching them").
- Eat, drink and heal by gesture: bring the food or drink in your
  hand to your mouth and hold it there a moment. Bandages, syringes
  and medkits: to your mouth or to your other hand.

Menus
- The inventory, chests, benches, crafting and the journal open on a
  tablet at your LEFT hand. Point with the right hand, trigger clicks.
  Hold the LEFT trigger to carry the tablet and leave it in the room;
  squeeze the RIGHT trigger too and pull your hands apart to resize it.
- Other menus stand in the room in front of you as a flat picture.
- The hotbar wheel (left bumper) opens at your left hand. Keep the
  bumper held, move the hand toward a slot and let go to pick it.
- The HUD sits ahead of your chest; the wrist panels can be moved: point
  your right index finger at one, squeeze right grip, move it, let go.
- The watch lights when you hold it up and look at it.

Typing
- A keyboard comes up beside your left hand when a text field gets the
  cursor. Type with both index fingertips.
- Show or put it away by hand: hold your RIGHT index fingertip on your
  LEFT hand for half a second.
- LEFT trigger with the left hand on it carries it; the RIGHT trigger as
  well resizes it.

In-game PCs
- The PC's screen becomes a big monitor standing where the real one is.
  You stay where you stand. Point with the right hand (a green dot
  shows where), trigger clicks, RIGHT stick up / down scrolls, RIGHT
  stick left / right makes it bigger or smaller.
- Database terminals have their own height and brightness sliders
  (HUD & Menus, in-game PC settings).
- The same section has "Giant monitor at the PC": off gives a floating
  screen instead.

Vehicles
- Grip the steering wheel with either hand and turn your hands to
  steer. While you hold it, the RIGHT trigger is the accelerator and
  the LEFT trigger is reverse. With no hand on the wheel the sticks
  drive.

Your body
- You have a body, arms and the suit you wear. Hands play the game's
  own animations (reloads, using items, the watch).
- Optional: crouch in real life to crouch in the game (Start Here >
  BODY, HEIGHT AND FEEL; off when seated).

Multiplayer
- The game's own multiplayer works as usual.
- Players who all have this mod see each other's real arms, hands,
  head and body move. Steam copies only, and everyone needs the SAME
  version of the mod. Multiplayer tab > SEE OTHER VR PLAYERS.
- The big PC monitor is seen only by the player using it.

FRAME RATE
- The mod's scripts take about half a millisecond per frame. The frame
  rate is decided by the picture: resolution and graphics settings.
- Performance tab > "Graphics for VR", four choices from slowest to
  fastest: the game's own settings, "Balanced", "Faster" (the default)
  and "Max FPS". "Render size %" draws fewer pixels. They change at
  once, so you can compare in the headset.
- Performance tab > FEATURES YOU CAN SWITCH OFF: each box really stops
  that feature's work.
- Performance tab > PERFORMANCE MONITOR: "Measure now" shows what the
  mod costs and how much of each frame is not the mod.

IF SOMETHING IS WRONG
- First: Start Here > "Reset everything to the working setup" (twice),
  then restart the game.
- Hands stuck in one pose:
  Virtual Desktop: run through SteamVR instead of Virtual Desktop's own
  OpenXR runtime (start SteamVR from Virtual Desktop, then inject).
  Game Pass / Xbox app: the game runs under another name, so UEVR looks
  in another profile folder. Note the name UEVR shows for the game
  (likely AbioticFactor-WinGDK-Shipping) and unzip the mod into
  %APPDATA%\UnrealVRMod\<that name>.
- Controllers freeze for a few seconds, then come back: the headset
  side stopped sending them (seen with every headset now and then). If
  it happens often: switch hand tracking off in the headset, and check
  that no overlay or dashboard is taking the controllers.
- The menu cursor does not follow the right controller: after about a
  second it follows where you LOOK; the trigger still clicks. Start
  Here > CONTROLLERS AND MENUS > "Menu cursor follows" lets you choose.
  Or untick "Menus: point and click with the RIGHT controller" to use
  sticks and buttons in menus.
- An in-game PC opens as a floating screen instead of the big monitor:
  the monitor could not be set up; log.txt says why in a line starting
  "PC MONITOR: given up".
- Keybinds broken (left click opens the inventory, a key is gone):
  close the game, open
  %LOCALAPPDATA%\AbioticFactor\Saved\Config\Windows\Settings.ini
  in Notepad, delete the line starting with PlayerInputOverrides= and
  save.
- Reporting a problem: tick Start Here > IF SOMETHING BREAKS > "Detailed
  log", play until it happens again, close the game and send
  %APPDATA%\UnrealVRMod\AbioticFactor-Win64-Shipping\log.txt
  Without that box the log holds problems and a few key lines only.

Left-handed (experimental)
- Start Here > COMFORT > "I am LEFT-HANDED", then restart the game.
  Weapon, trigger and pointer are in your LEFT hand; tablet, magazines,
  hotbar wheel and watch in your RIGHT. Everything this guide calls
  RIGHT is then your left hand and the other way round, sticks and
  buttons included (walk with the RIGHT stick, turn with the LEFT).
- First step only. Not done yet: the hand models are not mirrored
  (each hand shows the other hand's model), the reload shoulder and the
  holsters are still on their right-handed side, and other VR players
  see your arms swapped.

KNOWN LIMITS
- The flat menu picture and the HUD are drawn by the headset over
  everything else; things in the world (hands, the keyboard) can never
  be in front of them. The keyboard opens beside or below them.
- The HUD is seen at an angle when your gun hand points far to the
  side.
- A scope's picture switches off while a menu is open.
- Keyboard keys cannot be bound from VR; that needs a real keyboard.
- Seeing other VR players' real bodies works between Steam copies only.

CREDITS
- UEVR by praydog. UE4SS by the UE4SS team.
- Hands and the script library this profile grew from: jbusfield.
- Valve Index controls: built on mark-mon's uevr-index-controls.
