# Tibo addons

World of Warcraft addons for the **WoW Forever** client (`## Interface: 16001`: its own flavour, `WOW_PROJECT_ID`
18, Classic-style content on the modern client's API; that an addon or a function exists on Classic Era says
nothing here), all in one repository, plus a local viewer of combat logs. Lua 5.1 as the game runs it; there is no
game client to run here.

## Map

| Folder | What it is | Slash | Its own notes |
|---|---|---|---|
| `TiboKit/` | The shared look: theme, widgets, windows. Every other addon but TiboHub depends on it | `/tibo` | [TiboKit/CLAUDE.md](TiboKit/CLAUDE.md) |
| `TiboHub/` | One place for any addon to read other addons' data (prices, scores, crafting, items, quests, vendors, dungeons, rotation helper, button skins, auction house, sales, ledger, highlight marks, tabs in the auction house, travel, inventory, and from Tibo addons that register themselves: craft costs, gear plans); the bridge through which Tibo addons read each other; published for addons outside this repository too | | [TiboHub/CLAUDE.md](TiboHub/CLAUDE.md) |
| `TiboCraftProfit/` | Ranks profession crafts by profit from Auctionator prices | `/tcp` | [TiboCraftProfit/CLAUDE.md](TiboCraftProfit/CLAUDE.md) |
| `TiboGearRoute/` | Plans a character's gear with as few swaps as possible, or a twink's final set with its enchants | `/tgr` | [TiboGearRoute/CLAUDE.md](TiboGearRoute/CLAUDE.md) |
| `TiboRoleBind/` | Role-based keybinds for every class, and an on-screen overlay | `/trb` | [TiboRoleBind/CLAUDE.md](TiboRoleBind/CLAUDE.md) |
| `TiboHekiliPacks/` | Keeps personal Hekili priorities rebuilt on Hekili's built-in ones | `/tibo hekili` | [TiboHekiliPacks/CLAUDE.md](TiboHekiliPacks/CLAUDE.md) |
| `TiboQoL/` | Small quality-of-life modules under one settings window: the flight bar (time left on a flight-master flight), the PvP alert (an enemy player nearby), the disenchant button (one click per copy of an item), fast loot, the consumable cooldowns (the one potions, healthstones, bombs and others share, in their tooltips), XP and gold (gained this session and per hour), rested XP (every character's, and when it is full; also `/tibo rested`), the undercut panel (beside the auction house's Sell tab) the quest leftovers (old quest items in the bags, to delete) and the quest types (the quest log by kind, to abandon by group); those two and the disenchant button read TiboHub, optional (the button and the quest types warn of what a kept gear route uses: `GearPlan.Item`, `GearPlan.Quest`) | `/tibo qol` | [TiboQoL/CLAUDE.md](TiboQoL/CLAUDE.md) |
| `!TiboTips/` | Manages what addons add to tooltips: loads first (the `!`), wraps the game's three `TooltipDataProcessor` registrations and notes which addon folder registers each callback; its window has a tab per kind of tooltip with those addons, each in its colour with a switch for that kind, beside the last tooltip hovered split by which addon added each line, each of an addon's lines with its own check box (known by its text); an addon for a kind and a line each shown, never, or only while a modifier key is held (a right-click menu), and the addons' blocks and each block's lines put in order (dragged, or Move up and down); an Options panel to label each addon's lines in tooltips, hide repeated lines, merge blank lines, hint at lines behind a key and show the minimap button; its report in a window of text to copy; depends on TiboKit alone (loaded before it), and no Tibo addon depends on it | `/tibotips` | [!TiboTips/CLAUDE.md](!TiboTips/CLAUDE.md) |
| `wow-fight-review/` | Node web viewer of PvP fights from the game's combat logs (not an addon) | | its `README.md` |
| `tools/` | `check.sh`: every offline check in one command. `package.sh`: the addons' zips in `dist/`, `--check` of the files their `.toc`s list, `install` into another machine's AddOns folder. `migrate-saved-variables.sh`: saved variables from the addons' old names to the new ones. `render.sh`: every window drawn offline as SVG, with an index page and the likely layout problems. `locale_check.lua`: each addon's Spanish against the texts its code reads | | each script's header |
| `.git-old/` | The histories of the two repositories merged into this one (ignored) | | |

What spans more than one folder is in `docs/`:

- [docs/architecture.md](docs/architecture.md): who depends on whom, the one file that reads each outside addon, saved
  variables, public surfaces, old names.
- [docs/checking.md](docs/checking.md): every offline check, where to run it from, and which checks a change in one
  folder owes to the others.
- [docs/game.md](docs/game.md): where the game is on this machine and how the addons get into it.
- [docs/next-providers.md](docs/next-providers.md): the TiboHub providers to build next, ranked, each checked
  against the installed addon's code.
- [docs/style-ui.md](docs/style-ui.md): what the kit's colours mean and which widget to use, before touching a
  window.
- [docs/style-code.md](docs/style-code.md): how the Lua, its comments and the player's texts are written.
- [docs/conventions.md](docs/conventions.md): branches and commits, names, the files and listings of a new addon,
  versions and changelogs; what is not settled yet.
- [docs/publishing.md](docs/publishing.md): how a release goes out, and what is left before the first one.

## Who does the work

The session on Fable orchestrates: it reads, decides the approach, splits the work and checks the result. It does
not write the change itself: it launches subagents on Opus (`model: "opus"`) to execute, each with a brief that
names the files, the rule or doc that applies and the checks to run, and it runs those checks again on what comes
back before saying it is done. Two subagents never write the same files at once.

Research goes to Opus subagents too whenever it can: reading across several files, finding how something is done
in each addon, checking another addon's installed code or an outside source. The brief says what to find and what
is already known; the session keeps the conclusion and checks the facts it will build on.

## Finding things

- An addon's `.toc` is its load order and its list of files. Every Lua file starts with a comment that says what it
  holds and the shape of its data: read the header before the code, and keep it true when the file changes.
- Player-facing documentation is each addon's `README.md`. `CLAUDE.md` files and `docs/` are for whoever changes
  the code; don't repeat one in the other.

## Rules for every addon

- TiboKit is the look only, and TiboHub the reading of other addons; neither names an addon that uses it (nor, the
  hub, one that registers itself on it). A widget two addons need goes into the kit; what only one needs stays in
  that addon.
- Every outside addon is read only through TiboHub: one provider file per outside addon (`TiboHub/Providers/`),
  behind a surface the addons call ([docs/architecture.md](docs/architecture.md) lists them). An addon asks what is
  there by feature (`TiboHub.Has("prices.Age")`), never by which addon gives it, and takes that addon's name, for a
  text, from `TiboHub.Source`. Two exceptions:
  TiboHekiliPacks exists to rewrite Hekili and names it directly; LibDataBroker-1.1 is read directly
  (`TiboRoleBind/Integrations.lua`), being itself the shared standard for broker bars, not another addon's data.
  Every outside addon but the `## Dependencies` of the `.toc` is
  optional: the addon must load and work without it, with fewer features.
- A Tibo addon reads another Tibo addon only through a TiboHub surface the other registers itself on, from its own
  `Hub.lua` (`TiboHub.Registry.Add`; [docs/architecture.md](docs/architecture.md) lists who gives what). No Tibo
  addon names another, and the hub names neither; the one that gives stays optional for the one that reads, which
  works without it, with fewer features.
- Each file of an addon other than the kit and the hub starts `local <name>, ns = ...` and shares through `ns`.
  Globals are only what the game needs by name (saved variables, slash commands, named frames, a public API) and
  carry the addon's name.
- Check that a game function exists before calling it, or `pcall` it. What was only read in documentation and not
  seen in the game is marked so in a comment (`TODO`, "Not tested in game"); what was seen says so ("Seen in game").
- Comments are short and say why, or the data's shape. No comment that repeats the code.
- Every setting has its control in a window; a slash command may set it too, never as the only way
  ([docs/style-ui.md](docs/style-ui.md)).
- Nothing goes to the chat: there it is noise, hard to read, and cannot be copied and pasted. What an addon has
  to tell the player, a debug report included, goes in a window whose text can be selected and copied.

## Checking a change

Nothing here shows how a window looks or proves a game call works: say what needs an in-game check. What can run
offline runs with `tools/check.sh` (every check, about 25 seconds; `tools/check.sh <folder>` for one folder's):
run it whole after a change to TiboKit, TiboHub or the shared mock, and read its skips as not checked. What each
check is, and what it cannot show, is in [docs/checking.md](docs/checking.md).

## Commits

One subject line, prefixed with the addon when the change is in one (`TiboKit: open a drop-down list at its
window's scale`), no prefix when it spans several.
