# Checking a change offline

There is no game client here. These checks run the addons' Lua under LuaJIT (`luajit`, installed; `luac` and `lua`
are not) against stand-ins for the game. They catch logic changes and errors in handlers. They do not show how
anything looks, nor that a game call behaves as the code expects: say what needs checking in game.

Each command runs **from the folder named**; most fail from anywhere else, since they read `../TiboKit` and
`../TiboRoleBind/tools/preview.lua` by relative path.

`$ADDONS` is the game's AddOns folder ([game.md](game.md)); the checks that take it read the Hekili installed
there, so their result changes when Hekili updates.

## One command

```bash
tools/check.sh
```

Runs every check below from the folder it needs and prints one line each: `ok`, `FAIL` (with the command and the
end of its output) or `skip` with the reason, for what this machine lacks (Hekili in the AddOns folder, `node`, the
combat logs, a `/tibo check` dump). A skip is not a pass: the summary counts them apart. It exits non-zero when
anything failed. `tools/check.sh TiboKit TiboGearRoute` runs only those folders. `WOW_ADDONS` names another AddOns
folder. A full run takes about 25 seconds: run it whole after any change to TiboKit or to
`TiboRoleBind/tools/preview.lua`, which every folder's tools load.

It also checks the syntax of every `.lua` (`luajit -bl File.lua > /dev/null` for one file).

## Per folder

What `tools/check.sh` runs, for running one by hand.

| From | Command | Checks |
|---|---|---|
| `TiboKit/` | `luajit tools/rested_test.lua` | rested XP and `/tibo` |
| `TiboKit/` | `luajit tools/shell_test.lua` | windows: fitting the screen, the player's scale, remembered and default places |
| `TiboKit/` | `luajit tools/check_test.lua` | `/tibo check`: what it records, that it saves no window; `methods_check.lua` on files it writes |
| `TiboKit/` | `luajit tools/methods_check.lua <file>` | the mock's widget methods against a `/tibo check` dump (an account's `SavedVariables/TiboKit.lua`, [game.md](game.md)); exits 77, a skip, without one |
| `TiboCraftProfit/` | `luajit tools/golden.lua \| diff -u tools/golden.expected -` | the logic's output for fixed data; empty when unchanged |
| `TiboCraftProfit/` | `luajit tools/ui_smoke.lua` | every window, tab and widget handler; fails on a widget made from a game template |
| `TiboGearRoute/` | `luajit tools/golden.lua \| diff -u tools/golden.expected -` | the routes and what the sources answer; empty when unchanged |
| `TiboGearRoute/` | `luajit tools/adapters.lua` | TiboKit's data adapters, with each outside addon present and missing |
| `TiboGearRoute/` | `luajit tools/ui_smoke.lua` and `luajit tools/ui_smoke.lua few` | the window, settings and slash commands; `few` with only Forever Leveling BiS and QuestieDB |
| `TiboRoleBind/` | `luajit tools/test.lua` | `tools/test_cases.lua` for every class in every language (`luajit tools/test.lua MAGE esES` for one) |
| `TiboRoleBind/` | `luajit tools/hekili_keys.lua "$ADDONS" [CLASS]` | a report, not a pass or fail: the spells Hekili's priorities ask for that no key casts |
| `TiboRoleBind/` | `luajit tools/preview.lua <outDir>` | writes one SVG per tab: layout only (overlaps, alignment), not the real look |
| `TiboHekiliPacks/` | `luajit tools/test.lua "$ADDONS"` | rebuilding the priorities and putting edits back |
| `TiboHekiliPacks/` | `luajit tools/ui_smoke.lua "$ADDONS" [esES]` | the window and its buttons |
| `TiboHekiliPacks/` | `luajit tools/pvp_sim.lua <level> [stealth] ...` | prints a dry run of the rogue's PvP lists, to read |
| `wow-fight-review/` | `node check.js` | the parser against four known fights; needs the combat logs of 2026-12-03 and 2026-12-04 in the game's `Logs/` |

When a golden output changes on purpose, read the diff, then write the new output to the golden file. By hand,
the pipe hides a crash of the golden run (after the whole output it reads as identical): `tools/check.sh` looks
at its exit status first.

`hekili_keys.lua` without a class always exits 0, whatever a class does: a crash only shows with the class named,
which is how `tools/check.sh` runs it, once per class. The Hekili tools read Hekili's libraries and class folders
in `$ADDONS`; `pvp_sim.lua` reads only `Recipes.lua`. `node check.js [logs folder]` takes the game's `Logs/` by
default.

## What a change owes to other folders

`tools/check.sh` whole covers all of it. Why each is owed:

| Changed | Also run |
|---|---|
| `TiboKit/` look, widgets, window | every addon's `ui_smoke.lua`, and TiboRoleBind's `test.lua`; for `Window.lua`, TiboKit's `shell_test.lua` and `check_test.lua` too |
| `TiboKit/Data/` | TiboGearRoute's `adapters.lua` and `golden.lua`, TiboCraftProfit's `golden.lua` |
| `TiboKit/Rested.lua`, `Commands.lua` | TiboKit's `rested_test.lua`, `shell_test.lua` and `check_test.lua` (it reads the events the kit registers under `pcall`), TiboHekiliPacks' `ui_smoke.lua` (it adds `/tibo hekili` as it loads) |
| `TiboRoleBind/tools/preview.lua` | everything in the table above: it is the game mock of every folder's tools |
| `TiboRoleBind/ClassData/` (`first = ...`), `Record.lua`'s row format | `wow-fight-review`'s `node check.js`, and its parser |

`preview.lua` is cut by the tools that load it, at lines to keep as they are (`TiboCraftProfit/tools/stubs.lua`
and `TiboKit/tools/methods_check.lua` cut at a third, `-- Stand-in for the game API`, the second to return the
`local METHODS` above it): the other folders' tools take what is above `-- TiboKit first` (the mock alone), and
TiboRoleBind's `test.lua` takes what is above `local L = ns.L` (the mock, then TiboKit and the whole addon loaded
in `.toc` order, its `UI/` included).

## The mock's list of widget methods

The mock answers only the widget methods on its list (`METHODS` in `TiboRoleBind/tools/preview.lua`); any other
name reads as nil, as in the game, so an existence guard takes its fallback and an unguarded call fails with
Lua's own error. Each name carries its evidence that this client has it: `a`, used unguarded by an installed addon
built for Forever (file and line); `b`, seen in game or documented, as this repository's notes say; `c`,
unverified. A new method call needs its line on the list, with evidence found, not remembered. `tools/check.sh`
prints the unverified ones in use after its summary: those are to confirm in game.

`/tibo check` in game (`TiboKit/Check.lua`) records the names of the functions in the metatable of a widget of
each type the addons make, a CheckButton, a tooltip and the Minimap; `/reload` writes them to `TiboKitDB.check`.
`tools/check.sh` then compares the list with the newest account's dump (`TiboKit/tools/methods_check.lua`), by
union: a name on the list that no recorded widget has fails, with its evidence, and the `b` and `c` names the dump
shows are printed, to cite it. Without a dump, or when the game's widgets could not be listed (it prints why), it
is a skip. Names another addon has put into a shared metatable would be listed as the game's own.

The list is by name only: not which kind of widget has the method, nor script names, nor events. It is inferred
from other addons' code, so it filters mistakes and proves nothing until a dump confirms it; a method a tool sets
on a frame itself is not checked against it.

## Stand-ins, by folder

- `TiboRoleBind/tools/preview.lua`: the widget and game mock.
- `TiboCraftProfit/tools/stubs.lua`: the game and the addons TiboCraftProfit reads, with fixed data.
- `TiboGearRoute/tools/fakes.lua`: a small fixed world (items, quests, vendors, dungeons, recipes, prices, scores).
- TiboHekiliPacks' tools build their Hekili stand-in from the installed Hekili's own files.

## In game: windows

What the offline checks cannot show about the kit's windows (`TiboKit/Window.lua`), to try after a change there.
None of it has been seen in game yet.

- Each window (`/tcp`, `/tgr`, `/trb`, `/trb welcome`, `/trb check`, `/tibo hekili`, `/tibo rested`) opens, fades
  in, closes with its X and with Esc, and looks as before.
- `/tibo scale 70`, `/tibo scale 150`, `/tibo scale`: open windows change size at once and stay where they are.
- With the game's UI scale raised, or a narrow resolution: every window shrinks to fit with a margin, and cannot
  be dragged off the screen. Changing the UI scale with a window open refits it.
- A settings panel docked beside a window (`/tcp`, `/tgr`): both fit the screen together, and the window grows
  back when the panel closes.
- Drag a window, `/reload`, open it: it is where it was left. TiboCraftProfit's stays held by its top when a tab
  has fewer filter lines.
- An install from before: TiboGearRoute's window opens where it was, and TiboCraftProfit's old window size is
  what `/tibo scale` reports.

Turn Lua errors on first (`/console scriptErrors 1`): an error in `Window.lua` takes every Tibo window with it.
Every method it calls is used by other Forever addons; what is not known is how they behave here.

`/tibo check` settles part of it, read from its dump after `/reload` (`TiboKitDB.check`, described in
`TiboKit/Check.lua`; `tools/check.sh` compares only its methods): whether the events the kit registers under
`pcall` (`UI_SCALE_CHANGED`, `DISPLAY_SIZE_CHANGED`, `Rested.lua`'s) register, beside a made-up control event that
tells whether registering proves anything, and `C_EventUtils.IsEventValid` where it exists; `GetNumPoints` and
`GetPoint`'s `relativeTo` for a kit window as the kit places it; its effective scale and `UIParent`'s; and that
the kit's own `StopMovingOrSizing` and its `OnDragStop` are in place on the frame. The rest needs the player:
everything in the list above (fitting the screen, a `/tibo scale` change keeping a window in place, reopening
where it was left after a drag and `/reload`, Esc, the fade, the look), what `GetPoint` answers right after a real
drag, and `OnSizeChanged` firing on a window.
