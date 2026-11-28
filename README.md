# Abiotic Factor VR

A UEVR profile that turns Abiotic Factor into a full PC VR game: tracked hands and a body, guns you aim with your hands, melee you swing, manual reloads, a tablet inventory at your wrist, and VR players who see each other in multiplayer.

**[Download the latest release](https://github.com/Mcgooberston/AbioticFactorVR/releases/latest)** (the `AbioticFactorVR_V*_public.zip` file).

## Features

**Body and hands**
- Both hands tracked by your controllers, with a full body and arms that bend at the elbow.
- Clean wrists on long-sleeved clothes: the sleeve cuff keeps its shape around your hand.

**Shooting and weapons**
- Bullets go where the barrel points; arrows, bolts and rockets leave from the muzzle.
- Everything in your right hand is held where the game itself holds it, and your left hand takes two-handed guns where the game's left hand does.
- Recoil like the flat game, softened when you use both hands.
- Manual reloads: pull the magazine with your left hand, take a new one over your left shoulder, push it in, rack the slide.
- Crossbows load by hand: take a bolt over your left shoulder, set it on the string, pull the string back.
- Working scopes, each gun's own reload sounds, a small dim muzzle flash inside the barrel.

**Melee and shields**
- Melee hits land along the whole blade when you swing.
- Optional physical shield blocking.

**Menus and HUD**
- The inventory opens as a tablet at your left hand, showing the game's own picture: true colours, sharp text, almost no performance cost.
- Carry the tablet with the left trigger; resize it with both triggers.
- Menus point and click with the right controller, or use sticks and buttons.
- Status panels on your wrist and a working wristwatch.

**Vehicles**
- Drive with the thumbstick, with hands and HUD staying put.

**Picture and performance**
- Four graphics choices from the game's own to "Max FPS", plus crisp-picture sharpening.
- A built-in performance monitor that shows what the mod costs against the game.

**Multiplayer**
- Players who all have the mod see each other's arms, hands, head and held items.
- Choose where to respawn.

## What you need

- Abiotic Factor on Steam. (Game Pass: see below.)
- [UEVR](https://github.com/praydog/UEVR), a recent nightly build.
- A PC VR headset. Every headset uses the Quest / Rift Touch button layout; Valve Index controllers are set up automatically.

## Install

1. Close the game.
2. Start UEVR and choose OpenXR.
3. Press **Import Config** and choose the downloaded zip.
   Or unzip it into `%APPDATA%\UnrealVRMod\AbioticFactor-Win64-Shipping\` and replace files if asked.
4. Start Abiotic Factor and inject once the main menu is showing.

All settings are in the UEVR menu, starting with the **Start Here** tab. `README_FIRST.txt` inside the zip has the full guide and every version's changes.

### Game Pass / Xbox app version

The Game Pass build runs under a different program name, so UEVR looks for the profile in a different folder. If your hands show but don't move, the mod isn't loading:

1. With the game running, note the name UEVR shows in its game list (likely something like `AbioticFactor-WinGDK-Shipping`).
2. Select it and use **Import Config** again, or unzip the mod into `%APPDATA%\UnrealVRMod\<that exact name>\`.

Seeing other VR players' bodies in multiplayer uses Steam networking and only works between Steam copies.

## Optional: UE4SS companion

The `OPTIONAL_UE4SS_COMPANION` folder in the zip makes melee hits land at the weapon tip and makes some projectiles leave from the weapon itself. It is not needed for anything else; see `README_FIRST.txt` for how to install it.

## Repository layout

- `profile/` is exactly what goes into the UEVR profile folder: the same files as the release zip.

## Reporting a problem

Open an [issue](https://github.com/Mcgooberston/AbioticFactorVR/issues) with what happened, your headset, and the `log.txt` from your profile folder (`%APPDATA%\UnrealVRMod\AbioticFactor-Win64-Shipping\log.txt`).

## Credits

- [UEVR](https://github.com/praydog/UEVR) by praydog.
- The hand and arm scripts build on jbusfield's UEVR script library ([HL_UEVR](https://github.com/jbusfield/HL_UEVR)), used with his permission.
- Valve Index controller setup built on mark-mon's [uevr-index-controls](https://github.com/mark-mon/uevr-index-controls).
- Abiotic Factor by Deep Field Games. This is an unofficial fan mod.
