# Abiotic Factor VR

A UEVR profile that turns Abiotic Factor into a full PC VR game: tracked hands and a body, guns you aim with your hands, melee you swing, manual reloads, a tablet inventory at your wrist, in-game PCs as a big monitor you point at, a finger keyboard, and VR players who see each other in multiplayer.

**[Download the latest release](https://github.com/Mcgooberston/AbioticFactorVR/releases/latest)** (the `AbioticFactorVR_V*_public.zip` file).

## Features

**Body and hands**
- Both hands tracked by your controllers, with a full body and arms that bend at the elbow.
- Clean wrists: the sleeve cuff keeps its shape around your hand, in long sleeves, suits and arm armour.
- Hands and what they hold stop at walls and furniture instead of going through them.
- Press buttons and use things by touching them with an index finger.
- Eat, drink and heal by gesture: bring it to your mouth (bandages and syringes also to your other hand).

**Shooting and weapons**
- Bullets go where the barrel points; arrows, bolts and rockets leave from the muzzle.
- Everything in your right hand is held where the game itself holds it, and your left hand takes two-handed guns where the game's left hand does.
- Recoil like the flat game, each weapon's own amount, softened when you use both hands.
- Manual reloads: pull the magazine with your left hand, take a new one over your left shoulder, push it in, rack the slide.
- Crossbows load by hand: take a bolt over your left shoulder, set it on the string, pull the string back.
- Working scopes, each gun's own reload sounds, a small dim muzzle flash inside the barrel.

**Melee and shields**
- A weapon hits what it goes into: swing or stab, no attack button. Hits land where the weapon really is and you feel them in your hand; a slow touch only clinks.
- Empty hands punch.
- Optional physical shield blocking.

**Menus and HUD**
- The inventory opens as a tablet at your left hand, showing the game's own picture: true colours, sharp text, almost no performance cost.
- The tablet is held in your left hand; left trigger sets it down in the room or picks it up again, both triggers resize it.
- Menus point and click with the right controller, or use sticks and buttons.
- In-game PCs: the screen becomes a big monitor standing where the real one is. Point with your right hand, trigger clicks.
- A keyboard you type on with both index fingers comes up when a text field needs it.
- The hotbar wheel opens at your left hand: move the hand toward a slot and let go.
- Status panels on your wrist and a wristwatch that lights when you look at it.

**Vehicles**
- Grip the steering wheel and turn your hands to steer; right trigger accelerates, left trigger reverses. Or drive with the thumbstick.

**Picture and performance**
- Four graphics choices from the game's own to "Max FPS", plus crisp-picture sharpening.
- A built-in performance monitor that shows what the mod costs against the game.

**Multiplayer**
- Players who all have the mod see each other's arms, hands, head and held items.
- Choose where to respawn with the stick and A, in the game's own colours.

## What you need

- Abiotic Factor on Steam. (Game Pass: see below.)
- UEVR. Recommended: [UEVR Deluxe](https://uevrdeluxe.org/), an easier launcher around the same UEVR. [UEVR's own nightly builds](https://github.com/praydog/UEVR) work too.
- A PC VR headset. Every headset uses the Quest / Rift Touch button layout; Valve Index controllers are set up automatically.
- **Required:** [UE4SS for Abiotic Factor](https://www.nexusmods.com/abioticfactor/mods/35), for the companion that comes in the zip (see below).

## Install

1. Close the game.
2. Unzip the download into `%APPDATA%\UnrealVRMod\AbioticFactor-Win64-Shipping\` and replace files if asked. (Paste `%APPDATA%\UnrealVRMod` into the File Explorer address bar to get there.) This works with UEVR Deluxe and with UEVR's own injector; with UEVR's own injector you can instead press **Import Config** and choose the zip.
3. Install UE4SS and the companion (see below).
4. Start Abiotic Factor, then start it in VR from UEVR Deluxe (or inject with UEVR, OpenXR) once the main menu is showing.

All settings are in the UEVR menu, starting with the **Start Here** tab. `README_FIRST.txt` inside the zip is the full guide; `WHATS_NEW.txt` lists every version's changes.

## UE4SS companion (required)

Melee hits, punches, use by touch, shots from the barrel, arrows and bolts from the bow and muzzle flashes all depend on the companion. Without it those parts do not work.

1. Install [UE4SS for Abiotic Factor](https://www.nexusmods.com/abioticfactor/mods/35): copy its `dwmapi.dll` and `ue4ss` folder next to `AbioticFactor-Win64-Shipping.exe` (in `...\AbioticFactor\Binaries\Win64\`).
2. Copy the `ue4ss` folder from `REQUIRED_UE4SS_COMPANION` in the mod zip into that same folder and let it merge. You should end up with `...\Win64\ue4ss\Mods\AFVRBridge\Scripts\main.lua`.
3. Start the game and inject UEVR as usual.

After updating the mod, copy the companion again if `WHATS_NEW.txt` says it changed.

## Hands visible but not moving?

- **Virtual Desktop:** run through SteamVR instead of Virtual Desktop's own OpenXR runtime (start SteamVR from Virtual Desktop, then inject). This fixed it for a Game Pass player.
- **Game Pass / Xbox app:** the game runs under a different program name, so UEVR looks for the profile in a different folder. Note the name UEVR shows in its game list (likely something like `AbioticFactor-WinGDK-Shipping`), select it and use **Import Config** again, or unzip the mod into `%APPDATA%\UnrealVRMod\<that exact name>\`.
- Seeing other VR players' bodies in multiplayer uses Steam networking and only works between Steam copies.

## Repository layout

- `profile/` is exactly what goes into the UEVR profile folder: the same files as the release zip.

## Reporting a problem

Tick **Start Here > IF SOMETHING BREAKS > Detailed log** in the UEVR menu, play until it happens again, then open an [issue](https://github.com/Mcgooberston/AbioticFactorVR/issues) with what happened, your headset, and the `log.txt` from your profile folder (`%APPDATA%\UnrealVRMod\AbioticFactor-Win64-Shipping\log.txt`).

## Credits

- [UEVR](https://github.com/praydog/UEVR) by praydog; [UEVR Deluxe](https://uevrdeluxe.org/) by Oliver Duis.
- [UE4SS for Abiotic Factor](https://www.nexusmods.com/abioticfactor/mods/35).
- The hand and arm scripts build on jbusfield's UEVR script library ([HL_UEVR](https://github.com/jbusfield/HL_UEVR)).
- Valve Index controller setup built on mark-mon's [uevr-index-controls](https://github.com/mark-mon/uevr-index-controls).
- Abiotic Factor by Deep Field Games. This is an unofficial fan mod.
