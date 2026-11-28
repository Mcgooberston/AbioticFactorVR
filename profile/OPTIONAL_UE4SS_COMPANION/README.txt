UE4SS COMPANION (recommended for a good VR experience)

Without this, the VR mod already aims melee hits at the weapon tip.
With it, the aim is applied straight after the game's own swing code,
so hits land where the tip is more reliably.
Guns: shots go exactly where the VR barrel points, also up close
(the game aims from your head, a hand's width beside the gun).

1. Install UE4SS for Abiotic Factor:
   https://www.nexusmods.com/abioticfactor/mods/35
   Copy its dwmapi.dll and ue4ss folder into:
   ...\steamapps\common\AbioticFactor\AbioticFactor\Binaries\Win64\
   (next to AbioticFactor-Win64-Shipping.exe)
2. Copy the "ue4ss" folder from here into the same Win64 folder and
   let it merge. You should end up with:
   ...\Win64\ue4ss\Mods\AFVRBridge\Scripts\main.lua
3. Start the game and inject UEVR as usual.

To remove: delete ...\Win64\ue4ss\Mods\AFVRBridge (or all of UE4SS:
dwmapi.dll and the ue4ss folder).

V201:
- Melee: the blade you see hits what it touches. While the game's swing runs,
  the first thing the VR weapon tip passes through gets the game's own hit
  (damage, effects, durability), and the game's head-based sweep ends for that
  swing.
- Smoother: the game tells the mod when it makes a menu or HUD piece, so the
  mod no longer searches every widget every few seconds.

V202:
- Melee: the whole blade counts (a sword's edge hitting a wall or an enemy),
  not only the tip, and nothing is hit twice in one swing.
