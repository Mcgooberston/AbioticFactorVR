UE4SS COMPANION (REQUIRED)

Required since V313. Copy it again only when an update's notes say so; the
VR mod says whether this file is missing, too old, or fine: in the first line
of the UEVR menu's "Start Here" tab, and in a "COMPANION CHECK" line in its
log.txt.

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

V340:
- Each direct hit is told apart as a stab (the tip went in, moving along the
  weapon's own length) or a cut, and the VR mod is told (flag 8 beside the
  strike's counter); it makes the two feel different in the hand.

V339:
- A hit's effect ("Do Melee Impact FX") is no longer called inside the Tick
  hook: with a damage type the game loads the weapon's mark material on the
  spot, and a load inside a UE4SS hook freezes the game (first sword hit on a
  wall in V337). It is collected in the hook and played at the engine tick.

V337:
- A hit's effect is played with the held weapon's own damage type, so the
  game picks the right sound for what was hit (it used "concrete" for all).
- A melee weapon or a gun that touches a button presses it (only the button
  the game itself shows as usable; queued, never pressed inside a hook).
- Fast swings follow five more places along the blade, so thin limbs are met.
- The marker of each character is remembered on its own (shots by other
  characters made the player's markers be searched for again and again).

V336:
- Hits do damage. This script can decide WHEN the weapon struck, but UE4SS
  cannot hand the game a hit that says what was hit. The hit is now passed
  to the VR mod (V336 or later), which sends it to the game complete.
- The weapon is followed on the game's own melee channel, so creatures are
  met at all. No clink on a creature.
- Guns: plays the game's impact sound where the VR mod says a held gun
  touched something (never a hit).

V334:
- A contact hit (weapon or fist) now plays the game's own hit sound and
  sparks for the player who made it; a slow touch with a weapon clinks.

V330:
- Punches: with empty hands, a fist that goes into something fast, along
  the forearm, sends the game's own unarmed hit for that point (either
  hand). Needs the VR mod V330 or later.

V328:
- Melee: a weapon with a wide head (sledgehammer, axe, pickaxe, mace ...)
  hits with its head, where the head goes in - not only with the line from
  hand to tip. Needs the VR mod V328 or later; older ones work as before.

V326:
- Keeps answering after a vehicle ride (it kept reading the VR mod's old
  marker from before the ride).

V325:
- Melee: direct hits were almost never counted in V323. Fixed. The VR mod
  (V325 or later) only asks for direct hits from this version on.

V323:
- Melee: direct hits. The weapon you see hits what it goes into, at the
  exact point, when it moves at 120 cm/s or faster. No attack button, no
  game swing. Only with VR mod V323 or later; with an older VR mod it
  behaves as V313 did.

V313:
- Tells the VR mod its version, so the mod can say when this file is too old.

V312:
- Melee: only the blade you see hits (the game's own wide swing fan is given
  no reach while the VR mod supplies the blade).

V311:
- Use by touch works with other players in the game (it went dead on the PC
  that joined: another player's character used up your turn every frame).

V310:
- Use by touch no longer freezes the game on things that load a screen (keypads).

V309 (update this file whenever the VR mod is updated):
- No more crashes inside UE4SS.dll while loading in, when a new area loads or
  when a player joins: nothing here runs on UE4SS's timer thread any more.
- Use by touch: when a finger touches a door or button the game is offering
  to use, the game's own "use" is pressed from here.
