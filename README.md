# Tibo addons

World of Warcraft addons for the WoW Forever client (`## Interface: 16001`). They share one look and set of widgets
(TiboKit) and read other addons' data through one hub (TiboHub). Each addon's own README says what it does and how
to use it; this page is only the index.

## Addons

| Addon | What it does | Slash command | Needs |
|---|---|---|---|
| [TiboKit](TiboKit/) | The shared look and widgets of the Tibo addons | `/tibo` (lists the Tibo commands) | nothing |
| [TiboHub](TiboHub/README.md) | One place for addons to read other addons' data; no window, commands or settings | none | nothing |
| [TiboCraftProfit](TiboCraftProfit/README.md) | Ranks profession crafts by profit, using Auctionator's prices | `/tcp` | TiboKit, TiboHub |
| [TiboGearRoute](TiboGearRoute/README.md) | Plans a character's gear to the level cap with as few swaps as possible | `/tgr` | TiboKit, TiboHub |
| [TiboRoleBind](TiboRoleBind/README.md) | Role-based keybinds for every class, and an on-screen overlay of what each key casts | `/trb` | TiboKit, TiboHub |
| [TiboHekiliPacks](TiboHekiliPacks/) | Keeps personal Hekili Forever priorities rebuilt on top of the ones Hekili ships, with your own edits put back | `/tibo hekili` | TiboKit, Hekili |
| [TiboQoL](TiboQoL/README.md) | Small quality-of-life modules under one settings window (flight bar, PvP alert, disenchant button, fast loot, XP and gold, rested XP, undercut, quest windows) | `/tibo qol` | TiboKit; TiboHub for the quest windows |
| [!TiboTips](!TiboTips/README.md) | Manages what addons add to tooltips: which addon added each line, and each one shown, hidden or behind a key, per kind of tooltip | `/tibotips` | TiboKit |

TiboKit and TiboHekiliPacks have no README of their own yet, so their links go to their folders.

[wow-fight-review](wow-fight-review/README.md) is not an addon: it is a local web viewer, run with Node, of the PvP
fights in the game's combat logs.

## Other addons

Every other addon the Tibo addons read (Auctionator, QuestieDB, Masque, ...) is read through TiboHub and is
optional: the addon loads without it, with fewer features. [TiboHub/README.md](TiboHub/README.md) lists which
addons it reads. Two exceptions:

- TiboHekiliPacks requires Hekili and rewrites its priorities directly.
- TiboGearRoute loads without them, but plans no route without Forever Leveling BiS and at least one of QuestieDB,
  Dungeon Journal and SkillUp Forever ([its README](TiboGearRoute/README.md)).

## Install

Copy each addon's folder into `World of Warcraft/_forever_/Interface/AddOns/`, keeping its name as it is (the `!`
of `!TiboTips` included), together with the folders it needs from the table above, and enable them in the game's
addon list. TiboKit is needed by every addon but TiboHub.

The zips can be built from the repository root (needs bash, and zip to build):

```sh
tools/package.sh [addon...]                         # dist/<Addon>-<version>.zip, with the folders it needs
tools/package.sh install <AddOns folder> [addon...] # copies the addons and what they need into that folder
```

With no addon named, it does all eight.

## License

Each addon folder has its own `LICENSE` (GNU General Public License, version 3).

## For contributors

How the repository is laid out, its rules and its offline checks are in [CLAUDE.md](CLAUDE.md) and [docs/](docs/).
