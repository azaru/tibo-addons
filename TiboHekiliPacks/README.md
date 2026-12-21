# TiboHekiliPacks

A World of Warcraft addon (Forever client, interface 16001) that keeps a few personal Hekili priorities up to date.
Each one is a copy of a priority Hekili ships, with changes on top. When Hekili's own priority changes version,
TiboHekiliPacks builds its copy again from the new one and puts back the edits you made to the copy in Hekili's
options.

It needs Hekili (Hekili Forever, the build for this client; its folder is `Hekili`) and TiboKit.

## The priorities

Each is built only for a character of its class, and only when your Hekili profile has the priority it is copied
from.

| Priority | Copied from | What changes |
|---|---|---|
| Combat + PvP stunlock | Combat (wowsims.com) | Hekili's list against anything but an enemy player; a stunlock list against an enemy player |
| Assassination + PvP stunlock | Assassination (wowsims.com) | the same |
| Subtlety + PvP stunlock | Subtlety (wowsims.com) | the same, and against anything but an enemy player: no Slice and Dice, Eviscerate at three combo points or more on a target with 6 seconds or less to live, Rupture before Death Mark on a target with more than 14 seconds to live |
| Subtlety + PvP Death Mark | Subtlety (wowsims.com) | as Subtlety + PvP stunlock, with a Death Mark burst against an enemy player instead of the stunlock |
| Paladin Protection (contextual) | Protection (wowsims.com) | Righteous Fury as in a group; Templar's Bulwark only at 40% health or less |
| Warrior Protection (contextual) | Protection (wowsims.com) | no Sunder Armor on a target about to die when you are not in a group; identical in a group |

The rogue priorities, against anything but an enemy player, use Preparation only on a boss and never Vanish; with
"Start in Stealth" on, Premeditation before the pull waits for Stealth. Before a fight against an enemy player
they recommend Stealth first.

They also learn which targets are immune to Garrote or to Rupture, each on its own: the first time a target is
immune its name is remembered, for all your characters, and that bleed is no longer recommended on it. A name is
forgotten when the bleed lands on it, or from the window. Players are never remembered. In a group, another
player's spell can be taken for yours.

Not tested in game: the Subtlety changes against anything but an enemy player, Preparation and Premeditation,
Templar's Bulwark, and the immune targets.

## The window

`/tibo hekili` opens it. It also opens by itself, out of combat (or once the fight ends), when a rebuild has
something to tell you. It shows a card for each priority of your character's class:

- When it was last rebuilt, on which of Hekili's priorities and versions, the actions Hekili added or dropped, and
  how many of your edits went back by themselves. These lines go once you close the window.
- If a rebuild failed, why; the priority built before stays as it was.
- How many edits you have made to the priority.
- Each edit that could not go back by itself, with what you had and what Hekili has now, and its answers:
  - **Keep mine**: your line replaces Hekili's changed line, or your list replaces Hekili's list of the same
    name.
  - **Use Hekili's**: Hekili's stays, and your edit is dropped.
  - **Add mine at the end**: your line goes at the end of its list.
  - **Drop it**: your line is dropped.
  - **Got it**: for a line you had deleted that can no longer be found; nothing was deleted.
- **Discard my edits**: the priority goes back to what TiboHekiliPacks generated, and your edits to it are lost.

A card **Immune targets** lists the names remembered for each bleed, each with **Forget**. The status bar says how
many priorities are managed and how many edits wait for you.

The window can be resized from the grip in its bottom right corner, opens again where you left it and at the size
you gave it; a double click on the grip goes back to its default size. Its texts are in English and Spanish,
following the language chosen on TiboKit's Look card (in another Tibo addon's settings). Not tested in game.

## What it changes in Hekili

- It writes its priorities into your current Hekili profile. Hekili's own priorities are copied, never edited.
- If your profile already has a priority with one of these names that TiboHekiliPacks did not build, it is kept
  as `<name> (before TiboHekiliPacks)` instead of being replaced, and the window says so: delete it in Hekili's
  options once you have compared them. Not tested in game.
- It has no button to remove its priorities. One you delete in Hekili's options is built again the next time
  you enter the world while TiboHekiliPacks is enabled.

It also saves your character's class, race, level, talents, gear and spells on login and logout, for an offline
simulation of it in WoWSims. Seen working on a rogue.

## Install

Copy the `TiboHekiliPacks` folder into `World of Warcraft/_forever_/Interface/AddOns/`, together with the
`TiboKit` folder (its look and widgets, a required dependency), and enable both, with Hekili, in the game's addon
list. Without Hekili or TiboKit the game does not load it.

## License

GPL-3.0-or-later (`LICENSE`).
