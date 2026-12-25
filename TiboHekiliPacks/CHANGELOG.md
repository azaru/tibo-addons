# Changelog

## 0.2.0 (unreleased)

- A tour: the first time the window opens, a few cards show what each part of it is for, with Next, Back and Skip. Its Tour button shows it again. Not tested in game.
- The window's texts follow the language chosen on TiboKit's Look card for every Tibo addon: Automatic (the game's, the default), English or Español, after the reload it offers. Not tested in game.
- Keeps personal Hekili Forever priorities (rogue PvP lists, solo gates for tanks) rebuilt on top of the priorities Hekili ships, whenever Hekili's change. Needs Hekili Forever and TiboKit.
- The two Subtlety priorities, against anything but an enemy player: no Slice and Dice; Eviscerate at three combo points or more on a target with 6 seconds or less to live, ahead of everything else but never from Stealth (Death Mark pays only when its 6 seconds end); Rupture before Death Mark on a target with more than 14 seconds to live. From WoWSims simulations of a level 42 Subtlety rogue and its combat logs. Not tested in game.
- The rogue priorities, against anything but an enemy player: Preparation only on a boss; with "Start in Stealth" on, Premeditation before the pull waits for Stealth. Not tested in game.
- Paladin Protection: Templar's Bulwark only at 40% health or less, not as an opening cooldown. Not tested in game.
- Learns which targets are immune to Garrote or to Rupture, each on its own: the first time one is immune its name is remembered and that bleed is no longer recommended on it, against anything but an enemy player. A name is forgotten when the bleed lands on it, or from the window, which lists them. Not tested in game.
- Your own edits to those priorities are put back after a rebuild; one that cannot go back by itself waits for your answer in the window.
- A Hekili priority that already has the name of one of these, and that TiboHekiliPacks did not build, is kept as `<name> (before TiboHekiliPacks)` rather than replaced, and the window says so: delete it in Hekili's options once you have compared. Not tested in game.
- `/tibo hekili` opens the window, which also opens by itself, out of combat, when a rebuild has something to say.
- The window fits the screen, follows `/tibo scale` and opens again where you left it. Not tested in game.
- The window is resizable in width and height from its bottom right corner, and opens again at the size you gave it (a double click on the corner goes back to the default size). Not tested in game.
- English and Spanish.
- Saves your character's class, race, level, talents, gear and spells on login and logout, for an offline simulation of it in WoWSims. Seen working on a rogue.
