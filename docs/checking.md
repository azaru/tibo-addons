# Checking a change offline

There is no game client here. These checks run the addons' Lua under LuaJIT (`luajit`, installed; `luac` and `lua`
are not) against stand-ins for the game. They catch logic changes and errors in handlers. They do not show how
anything looks, nor that a game call behaves as the code expects: say what needs checking in game.

Each command runs **from the folder named**; most fail from anywhere else, since they read `../TiboKit`, `../TiboHub`
and `../TiboRoleBind/tools/preview.lua` by relative path.

`$ADDONS` is the game's AddOns folder ([game.md](game.md)); the checks that take it read the Hekili installed
there, so their result changes when Hekili updates.

## One command

```bash
tools/check.sh
```

Runs every check below from the folder it needs and prints one line each: `ok`, `FAIL` (with the command and the
end of its output) or `skip` with the reason, for what this machine lacks (Hekili in the AddOns folder, `node`, the
combat logs, a `/tibo check` dump) or a check that does not apply (the Spanish of an addon without `Locale.lua`). A
skip is not a pass: the summary counts them apart. It exits non-zero when anything failed. `tools/check.sh TiboKit
TiboGearRoute` runs only those folders. `WOW_ADDONS` names another AddOns folder. A full run takes about 25 seconds:
run it whole after any change to TiboKit, TiboHub or `TiboRoleBind/tools/preview.lua`, which every folder's tools
load.

It also checks the syntax of every `.lua` (`luajit -bl File.lua > /dev/null` for one file).

## Per folder

What `tools/check.sh` runs, for running one by hand.

| From | Command | Checks |
|---|---|---|
| `TiboKit/` | `luajit tools/rested_test.lua` | rested XP and `/tibo`, in English and in Spanish |
| repository root | `tools/package.sh --check [addon...]` | every file a `.toc` lists is there, and every `.lua` and `.xml` of the addon is listed (except under `tools/`, `tmp/`, `dist/`, `docs/`, and `Bindings.xml`) |
| repository root | `luajit tools/locale_check.lua <addon>` | every text the code reads as `L["..."]` (outside `tools/`) has Spanish in `Locale.lua`, every Spanish entry is read, each with its key's placeholders in the same order, and esES and esMX get the same; an `L[...]` whose key is not a literal is counted, not checked. Exits 77, a skip, for an addon without `Locale.lua` or with `Locales/` (TiboRoleBind: its `test.lua`) |
| `TiboKit/` | `luajit tools/shell_test.lua` | windows: fitting the screen, the player's scale, remembered and default places, the side panel kept on the screen; a typed value taken only on Enter or a click elsewhere |
| `TiboKit/` | `luajit tools/check_test.lua` | `/tibo check`: what it records, that it saves no window; `methods_check.lua` on files it writes |
| `TiboKit/` | `luajit tools/methods_check.lua <file>` | the mock's widget methods against a `/tibo check` dump (an account's `SavedVariables/TiboKit.lua`, [game.md](game.md)); exits 77, a skip, without one |
| `TiboKit/` | `luajit tools/theme_test.lua` | the themes: dark put back exactly, an unknown name refused, the choice kept in `TiboKitDB` and put back on at load, `/tibo theme`, the dialog a change shows to reload, against stand-ins for the game's; every widget of the kit built and drawn in classic; the kit's French and German: the Spanish keys, each with its key's placeholders, and a window on each client |
| each addon's folder | `luajit ../TiboKit/tools/themed.lua classic <tool> [arguments]` | that tool with every window in TiboKit's classic theme; fails too when no window was made, or one was made in another theme. `tools/check.sh` runs TiboCraftProfit's `tools/ui_smoke.lua` and `tools/ui_smoke.lua bare`, TiboGearRoute's `tools/ui_smoke.lua`, TiboHekiliPacks' `tools/ui_smoke.lua "$ADDONS"` and TiboRoleBind's `tools/test.lua ROGUE enUS` this way. A new process the tool starts stays in dark, so each is run apart: the `bare` run that TiboCraftProfit's run without arguments starts, TiboRoleBind's other classes and languages |
| `TiboCraftProfit/` | `luajit tools/golden.lua \| diff -u tools/golden.expected -` | the logic's output for fixed data; empty when unchanged |
| `TiboCraftProfit/` | `luajit tools/ui_smoke.lua` | every window, tab and widget handler; fails on a widget made from a game template. Also TiboHub's `Crafting.Subscribe` and `Ledger.OnChange` firing: what was kept is read again, and an open `/tcp path` drawn again. And the professions read under the data's names, from the skill list in the client's language and from `C_SkillInfo` by skill line ID, and a trainer's recipes recorded from its skill so named |
| `TiboCraftProfit/` | `luajit tools/ui_smoke.lua esES` | the same in Spanish, without the `bare` run; fails too when the Crafts tab is still in English |
| `TiboGearRoute/` | `luajit tools/golden.lua \| diff -u tools/golden.expected -` | the routes and what the sources answer, QuestieDB through `GetLibQuestieDB` and refusing it, and TiboHub's `Dungeons.Raids` and `Chains`; empty when unchanged |
| `TiboGearRoute/` | `luajit tools/adapters.lua` | TiboHub's `Registry`, and its `Prices`, `Scores` and `Crafting` with their providers, loaded without TiboKit, with each of their addons present and missing; `Scores.Signature`, the wish lists and `Totals`, `Crafting.Subscribe` and `Crafting.RequiredMaterials` |
| `TiboGearRoute/` | `luajit tools/ui_smoke.lua` and `luajit tools/ui_smoke.lua few` | the window, settings and slash commands; `few` with only Forever Leveling BiS and QuestieDB |
| `TiboGearRoute/` | `luajit tools/ui_smoke.lua esES` and `luajit tools/ui_smoke.lua few esES` | the same in Spanish; fails too on a text the run reads that has no Spanish, and on any Spanish whose placeholders are not its key's or that does not format |
| `TiboRoleBind/` | `luajit tools/test.lua` | `tools/test_cases.lua` for every class in every language (`luajit tools/test.lua MAGE esES` for one) |
| `TiboRoleBind/` | `luajit tools/hekili_keys.lua "$ADDONS" [CLASS]` | a report, not a pass or fail: the spells Hekili's priorities ask for that no key casts |
| `TiboRoleBind/` | `luajit tools/preview.lua <outDir>` | writes one SVG per tab: layout only (overlaps, alignment), not the real look |
| `TiboHekiliPacks/` | `luajit tools/test.lua "$ADDONS"` | rebuilding the priorities and putting edits back; the character dump (`Dump.lua`) against stand-ins for the game's calls |
| `TiboHekiliPacks/` | `luajit tools/ui_smoke.lua "$ADDONS" [esES]` | the window and its buttons |
| `TiboHekiliPacks/` | `luajit tools/pvp_sim.lua <level> [stealth] ...` | prints a dry run of the rogue's PvP lists, to read |
| `wow-fight-review/` | `node check.js` | the parser against four known fights; needs the combat logs of 2026-12-03 and 2026-12-04 in the game's `Logs/` |
| repository root | `tools/render.sh <outDir> [enUS\|esES] [dark\|classic]` | not run by `tools/check.sh`: it writes files and reports, it does not pass or fail. Every window drawn as SVG, with an `index.html` and a list of likely layout problems; not the game's look, fonts or textures |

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
| `TiboKit/Theme.lua`, or any widget | TiboKit's `theme_test.lua`, and the classic runs through `themed.lua` (TiboCraftProfit's `ui_smoke.lua` and `ui_smoke.lua bare`, TiboGearRoute's and TiboHekiliPacks' `ui_smoke.lua`, TiboRoleBind's `test.lua ROGUE enUS`): a widget made in classic is drawn by its own branch, which no dark run reaches |
| `TiboHub/` | TiboHub's syntax and `tools/package.sh --check TiboHub`; TiboGearRoute's `adapters.lua`, `golden.lua`, `ui_smoke.lua` and `ui_smoke.lua few`, TiboCraftProfit's `golden.lua` and `ui_smoke.lua` (`bare` without Auctionator, AHledger and Journalator), TiboRoleBind's `test.lua` (with stand-ins for Hekili, Masque and LibCustomGlow). They run its surfaces through the real files; which run reaches which surface, and what none reaches, is in [TiboHub/CLAUDE.md](../TiboHub/CLAUDE.md). A surface's function is a public API that addons outside this repository may call: grep every folder before changing one, and put a breaking change beside it under a new name |
| `TiboKit/Rested.lua`, `Commands.lua` | TiboKit's `rested_test.lua`, `shell_test.lua` and `check_test.lua` (it reads the events the kit registers under `pcall`), TiboHekiliPacks' `ui_smoke.lua` (it adds `/tibo hekili` as it loads) |
| `TiboRoleBind/tools/preview.lua` | everything in the table above: it is the game mock of every folder's tools |
| `TiboRoleBind/ClassData/` (`first = ...`), `Record.lua`'s row format | `wow-fight-review`'s `node check.js`, and its parser |
| A `.toc`, or a file added, moved or removed in an addon | `tools/package.sh --check` for that addon: a file the `.toc` misses is not loaded by the game, nor packaged |
| A player text added or changed (an `L["..."]` key, or its Spanish) | `luajit tools/locale_check.lua <addon>`: the new text has its Spanish, and no entry is left for the old one; in TiboRoleBind, its `test.lua`; in TiboKit, its `theme_test.lua` too (French and German) |
| TiboGearRoute's, TiboCraftProfit's or TiboHekiliPacks' `Locale.lua` | that addon's runs in Spanish: TiboGearRoute's `ui_smoke.lua esES` and `ui_smoke.lua few esES`, TiboCraftProfit's `ui_smoke.lua esES`, TiboHekiliPacks' `ui_smoke.lua "$ADDONS" esES` (`locale_check.lua` reads the texts; these draw them) |

`preview.lua` is cut by the tools that load it, at lines to keep as they are (`TiboCraftProfit/tools/stubs.lua`
and `TiboKit/tools/methods_check.lua` cut at a third, `-- Stand-in for the game API`, the second to return the
`local METHODS` above it): the other folders' tools take what is above `-- TiboKit first` (the mock alone), and
TiboRoleBind's `test.lua` takes what is above `local L = ns.L` (the mock, then TiboKit, TiboHub and the whole
addon loaded in `.toc` order, its `UI/` included). TiboKit's and TiboHekiliPacks' tools load the kit without
TiboHub, as neither addon reads a surface; TiboCraftProfit's, TiboGearRoute's and TiboRoleBind's (`render.lua`
too) load both.

## The mock's list of widget methods

The mock answers only the widget methods on its list (`METHODS` in `TiboRoleBind/tools/preview.lua`); any other
name reads as nil, as in the game, so an existence guard takes its fallback and an unguarded call fails with
Lua's own error. Each name carries its evidence that this client has it: `a`, used unguarded by an installed addon
built for Forever (file and line); `b`, seen in game or documented, as this repository's notes say; `c`,
unverified. A new method call needs its line on the list, with evidence found, not remembered. `tools/check.sh`
prints the unverified ones in use after its summary: those are to confirm in game.

`/tibo check` in game (`TiboKit/Check.lua`) records the names of the functions in the metatable of a widget of
each type the addons make, a CheckButton, a fresh tooltip, the Minimap and the game's own `GameTooltip`, and apart
the functions stored on each widget itself, where a template's mixin would put them; `/reload` writes them to
`TiboKitDB.check`. `tools/check.sh` then compares the list with the newest account's dump
(`TiboKit/tools/methods_check.lua`), by union of both: a name on the list that no recorded widget has fails, with
its evidence; the `b` and `c` names a metatable shows are printed, to cite it, and the names found only on a widget
itself, with the widget. Without a dump, or when no metatable could be listed (it prints why), it is a skip. Names
another addon has put into a shared metatable would be listed as the game's own, and so would a function it has
stored on the game's Minimap or tooltip: methods_check says so beside such a name.

The list is by name only: not which kind of widget has the method, nor script names, nor events. It is inferred
from other addons' code, so it filters mistakes and proves nothing until a dump confirms it; a method a tool sets
on a frame itself is not checked against it.

## Stand-ins, by folder

- `TiboRoleBind/tools/preview.lua`: the widget and game mock.
- `TiboCraftProfit/tools/stubs.lua`: the game and the addons TiboCraftProfit reads, with fixed data.
- `TiboGearRoute/tools/fakes.lua`: a small fixed world (items, quests, vendors, dungeons, recipes, prices, scores).
- TiboHekiliPacks' tools build their Hekili stand-in from the installed Hekili's own files.

## In game

What the offline checks cannot show, as one script to follow from top to bottom. On 2026-12-08 none of it had
been seen in game. Each step says what to do, what a pass looks like and what to report.

- Report each step by its number: "ok", or what you saw instead.
- A Lua error, at any step: the step's number, the error's first line (file and line) and what you had just done.
  Then go on, unless the error names `TiboKit`: every Tibo window is the kit's, so stop there.
- For a step about how something looks, `/run Screenshot()` saves the screen to `_forever_/Screenshots/`
  ([game.md](game.md)). Say which step it is for.
- A step for a class or a profession you are not playing waits until you play one: say it was skipped.
- What a step writes to the saved variables is read from the files after a `/reload`: say only that it is done.
- Texts are quoted in English; TiboKit, TiboCraftProfit, TiboGearRoute, TiboRoleBind and TiboHekiliPacks show
  them in Spanish on a Spanish client.
- A step that passes settles the code comments it names: they then say "Seen in game" with the date.
- TiboHub must be in the AddOns folder and enabled ([game.md](game.md)): without it TiboCraftProfit,
  TiboGearRoute and TiboRoleBind do not load, and the game's addon list says TiboHub is missing.

### Setup

1. Log in on any character but your warrior: step 26 needs its first login with this build.
   `/console scriptErrors 1`: from now on a Lua error opens a window.
2. `/tibo check` ([the mock's list of widget methods](#the-mocks-list-of-widget-methods) says what it records).
   Pass: the chat says `TiboKit: /tibo check recorded <n> widget methods from 12 of 12 widgets; failed: none`, and
   a movement key still moves the character (the check makes a hidden edit box, which must not take the
   keyboard). Report: the chat line, when it says anything else.
3. `/reload`. It writes the check to the account's `SavedVariables/TiboKit.lua`. This is the first load with
   errors shown: an error now is an error while loading.
4. From the repository: `tools/check.sh TiboKit`. Pass: the `methods_check` line says `ok` where it said `skip`,
   and the summary `0 FAIL`. Report: a `FAIL` line and the output under it (the mock's methods that no widget of
   the game has). An `ok` shows no output: from `TiboKit/`, `luajit tools/methods_check.lua <the dump>` prints the
   names seen only stored on a widget itself, which may be another addon's; report those lines. The script judges
   the methods only; the rest of the dump, `TiboKitDB.check`, is read from the
   file (its keys are in `TiboKit/Check.lua`'s header). It passes when the seven real events have
   `registered = true` and `TIBOKIT_NO_SUCH_EVENT` has not (if it has, registering proves nothing), and its
   `window` has `numPoints = 1`, `relativeTo` `"UIParent"` or `"nil"`, `ownStop = true` and `dragStop = true`.
   Whether the two window events also fire is for steps 11 and 12. Settles: `TiboKit/Check.lua`, and the note in
   `TiboKit/Window.lua` on the window's own `StopMovingOrSizing`.

### Every window: the kit's shell

Every Tibo window is built by `TiboKit/Window.lua`: what fails here fails in every addon. Every method it calls is
used by other Forever addons; what is not known is how they behave here.

5. `/tibo`. Pass: the list has `check`, `hekili`, `rested` and `scale`. Report: what is missing.
6. `/tibo rested`. Pass: the window fades in, in the middle of the screen, and looks as before. Its X closes it;
   opened again, Esc closes it. Report: which way of closing failed; a screenshot if it looks wrong.
7. `/tibo rested`, drag it near a corner, then paste this into the chat:

   ```
   /run local f=TiboKitRestedFrame local p,r,q,x,y=f:GetPoint() print(f:GetNumPoints(),p,r==UIParent and "UIParent" or r and (r:GetName() or "?") or "nil",q,x,y)
   ```

   Pass: `1`, a point, `UIParent` or `nil`, a point and two numbers. Report: the line it printed. Settles: the
   notes in `Window.lua` on what `GetPoint` answers after a drag (`MovePoint`, the window's
   `StopMovingOrSizing`).
8. `/reload`, then `/tibo rested`. Pass: it opens where you left it. Report: where it opened instead.
9. Drag it a little again, then `/tibo scale 70`, `/tibo scale 150` and `/tibo scale` alone. Pass: the window
   changes size at once without leaving the place you dragged it to, and the chat says `TiboKit: Tibo windows are
   drawn at 70%`, then `150%`, and `150%` again. Report: where the window went, if it moved.
10. Still at 150%: `/trb`. Pass: the window grows only as far as the screen allows, with a margin all round, and
    cannot be dragged off the screen at any edge. Open `/tibo rested` over it and click `/trb`'s window: it comes
    to the front. On its Keyboard tab, open the keyboard drop-down list: the list is drawn at the window's size,
    under its button. `/tibo scale 70` and open the list again: the same. Report: a screenshot of what is wrong.
11. `/tibo scale 100`. With `/trb` open, note the game's UI scale (in its options), then raise it all the way.
    Pass: the window fits again at once, whole on the screen. Put the UI scale back. Report: whether it fitted at
    once, only when opened again, or not at all. Settles: the note in `Window.lua` on `UI_SCALE_CHANGED`.
12. Playing in a window, not full screen: with `/trb` open, make the game's window much narrower and shorter.
    Pass: `/trb` fits again at once. Report: as in step 11. Settles: the note in `Window.lua` on
    `DISPLAY_SIZE_CHANGED`.
13. Only on an install that still has `TiboGearRouteDB.window` or `TiboCraftProfitDB.scale` in its saved
    variables, from before the kit kept places and the scale (on 2026-12-08 this machine had neither): `/tgr`
    opens where the old window was, and `/tibo scale` reports TiboCraftProfit's old size.

### TiboCraftProfit

14. `/tcp`. Pass: it opens where you left it last time, whole on the screen; its X and Esc close it. Switch
    through the tabs it shows: the window's height, the line of controls and the list's top stay the same. The line
    fits its card, nothing over anything else, with "Known by my characters" and Gold to spend picked. Click Filters
    at its right end: the settings open on their Filters page and Filters turns gold. Turn on "Profitable only" and
    "Confident only" there: the list follows, Filters shows 2 in blue and Reset shows beside it. Click Filters: the
    settings close, the 2 stays, and pointing at Filters names both. Reset clears them and hides. With the page open,
    switch tabs: it shows each tab's filters; on Flow it says there are none and Filters is greyed. Select a recipe:
    its figures are in two columns, none over another, and scroll with the text; the list's names are not cut. Show
    every column (Layout page, "Show everything"): no row runs under the scroll bar.
    Then, on a UI of 1366 by 768 (`/run print(UIParent:GetSize())` prints yours; skip a size you cannot set):
    `/run TiboKitDB.windows.TiboCraftProfitWindow=nil`, `/reload`, `/tcp`. Pass: from its default place, its left
    edge is on the screen. Report: a tab that moves the list or pushes the window off the screen; a filter Reset
    did not set back; what Filters did instead; a text cut or over another; where the left edge was. Settles: the note in
    `TiboKit/Window.lua` on `SetClampedToScreen`.
15. The window's Settings button. Pass: the settings open beside the window, as tall as it, on its right; both
    fit on the screen, the window smaller if it must be. The settings' X closes them and the window grows back.
    Then the settings kept on the screen; each pass is both wholly on the screen:
    - 1366 by 768 UI, `/tibo scale 100`: drag `/tcp` to the middle, click Settings. The window slides left, the
      settings sit at its right, and the window's top does not move. Close the settings, `/reload`, `/tcp`: it
      opens where you dropped it, not where it slid.
    - 1920 by 1080 UI, `/tibo scale 120`: the first `/tcp config` after a `/reload`.
    - With the settings open: after `/tibo scale 150`, after 130 typed in "Window size, %" (General page) and
      Enter, and after a change of the game's UI scale.
    - With the settings open, drag the window to the right edge and release: the settings go to its left. Drag it
      to the middle and release: the window slides. `/reload`, `/tcp`: it opens where it ended after the release.

    Then `/tibo scale 100`, and your UI scale back. Report: the item that failed, your UI size, and a screenshot.
    Settles: the notes in `TiboKit/Window.lua` on `GetLeft` and `GetRight` right after a `SetScale` or
    `SetPoint` (`PlacePanel`) and on a dragged window held by one point (`MovePoint`).
16. In the settings, the five pages (Filters, Prices, Selling, Layout, General) switch. Layout has only "Columns in Crafts
    and Disenchant" and "Recipe details". On General, the last card is Look: the current theme's button is lit.
    Type 80 in "Window size, %" and press Enter: the box keeps 80 and `/tibo scale` says 80%. Type 200 and Enter:
    the box shows 150. Clear it, type 1 and press Escape: the old value comes back and no window shrinks. The same
    with the window's Batch box and, on the Upgrades tab, Max gold (Filters page). Type 1 in a box and, while it
    still has the focus, start a fight: the old value comes back and nothing changes. In the fight, click a box:
    its edge does not turn gold and your keys still work. Then type 100 in "Window size, %". Report: what Layout
    or the Look card shows instead; a box that kept or applied what Escape or the fight should have dropped.
    Settles: the note in `TiboKit/Inputs.lua` on `ClearFocus` running `OnEditFocusLost`.
17. With the settings open, `/reload`, then `/tcp`: the window opens where step 15 left it, with its settings.
    Close the settings with their X, `/reload`, `/tcp`: the window opens alone. `/tcp config`, and a right click
    on the minimap button, open the settings too. With the game started after this build (a `.toc`'s new fields
    are read when the game starts, not on `/reload`), the minimap's addon menu lists TiboCraftProfit with the coin
    icon; clicking it opens or closes the window. Report: what did not; no entry in the addon menu. Settles: the
    note in `TiboCraftProfit/Minimap.lua` on `TiboCraftProfit_OnAddonCompartmentClick`.
18. The game's options, AddOns, TiboCraftProfit: one line of text and a button. The button closes the options and
    opens the window with its settings. Report: what the page shows instead.
19. `/tcp changelog`, `/tcp debug` and, on a character with Enchanting and a profession that makes gear,
    `/tcp path` (elsewhere it says so in the chat): each window fades in above the main one, can be dragged,
    closes with its X and with Esc, and after `/reload` opens where it was left. `/tcp path` lists the steps of
    both professions; its title is "Profession path", and the text under the title starts with the route. Report:
    which window, and what failed.
20. What the tabs draw, which the golden run computes but nobody has seen. The Disenchant tab lists crafts with
    what their materials sell for, its Enchanting column green where one of your characters can disenchant the
    item; point at that column's title: the tip explains the skill, BoP or BoE, and the green. With Journalator,
    the Flow tab lists your sales. Point at a column's title, and at a drop-down list: a tip says what it means. On
    a character whose professions were never opened, the window says which step is missing. Report: a screenshot
    of a tab that looks wrong; a title with no tip.

### TiboGearRoute

21. `/tgr`. Pass: it opens where you left it last time, whole on the screen; its X and Esc close it. Its Settings
    button docks the route settings beside it as in step 15, and their sections open one at a time. The arrow on
    the Quests chip opens its options: "Open world quests" off takes out the quests done outside dungeons, and the
    arrow and Filters show a blue dot. Reset on the bar puts it back and leaves the settings alone. Filters folds
    the bar away, and again brings it back. More opens a line with Slots, the best quality and "Heaviest armor
    type only"; with "Up to rare" picked, More shows 1 in blue, as Filters does in step 14. A click outside a
    pop-up closes it, as does closing the window. With a source off, its arrow is grey. The settings show Addons,
    Swapping, Display and the Look card; "Reset to defaults" leaves the filters alone. With an addon missing, the
    status bar says `<n> addons missing` in red beside Undo veto. `/tgr shot` opens both and takes a screenshot.
    Then the items of step 15 that keep the settings on the screen, with `/tgr` and its settings: the same passes.
    Report: that the shot is taken, the item that failed, and what you saw wrong.
22. On a character with a crafting profession: `/dump TiboHub.Crafting.Supports("RecipeSources")`. Then on
    the bar, Crafted on, then its arrow: "Made by" on "Recipes my characters know". Pass: the dump says
    `true`. Every Craft step names a character. A step whose item binds when picked up (its tooltip says so) names
    this character, never another of yours, and a piece this character can make shows with this character's
    name. With "only patterns you can get now" on, the steps "once the recipe is learned" are recipes a trainer
    teaches or patterns from a vendor of your faction or the auction house; off, patterns that drop or come from
    quests may show too. Report: what the dump said; a wrong step's item and the name it shows; whether the switch
    changed the route. Settles: the notes in `TiboGearRoute/Sources.lua` on telling this character by its name and
    on `RecipeSources`.

### TiboRoleBind

TiboRoleBind keeps its own list of what to try in game, in Spanish:
[TiboRoleBind/docs/test-checklist.es.md](../TiboRoleBind/docs/test-checklist.es.md). Its "Ventana" part covers the
window's new look. Here only what the kit's windows changed and what that list lacks.

23. `/trb`: its X and Esc close it. Open it again, then `/trb welcome` and `/trb check`. Pass: each opens above
    it, fades in, can be dragged, closes with its X and with Esc, and after `/reload` opens where it was left. The
    text of `/trb check` is all selected (Ctrl+C, then paste it elsewhere: it is whole), scrolls with the wheel
    and with its bar to the last line, and typing into it changes nothing. Then, each with its pass:
    - `/trb help`: a heading and 15 lines `/trb <command> - <what it does>`, in Spanish on a Spanish client; the
      `set` line shows `spell:<id> | item:<id> | none`.
    - The game's options, AddOns, TiboRoleBind: a line of text and an "Open settings" button that closes the
      options and opens TiboRoleBind's window, or leaves it open.
    - General tab, the Look card, from dark: point at "Theme": both lines of its help are inside the help panel.
      Click "classic": the game's dialog says `Tibo windows show the new theme after the interface reloads.`,
      with "Reload now" and "Later"; Esc closes it and the window stays as it is. Click "dark", the theme the
      windows are in: nothing asks. `/tibo theme classic`: the chat says the theme, without `/reload`, and the
      dialog asks; "Later" closes it as Esc did, and `/tibo theme classic` again asks nothing. `/reload`: `/trb`
      is in classic; point at "Theme" again. Last, "dark" on the Look card, then "Reload now": the interface
      reloads, and `/trb` is in dark. On a priest or a druid, Roles tab: "Save macro" is inside its card.

    Report: which one, and what failed; a garbled or cut line of `/trb help`; for the theme, the dialog missing or
    asking when it should not, and "Reload now" doing nothing or the game saying an addon was blocked. Settles:
    the "Not tested in game" in `TiboKit/OptionsPage.lua`, and, in `TiboKit/Window.lua` (`AskReload`), the dialog
    and its reload.
24. With Hekili on: `/trb record` (the chat ends `... and your casts on`). Fight a few enemies, with `/combatlog`
    on if the fight is to be reviewed. `/reload`, then `/run print(#TiboRoleBindCharDB.record)`. Pass: a number
    above 0. `/trb record` again turns it off and erases it: leave it on until the rows are read. Report: the
    number, and whether you were stunned or feared (those rows start with `L`). Settles: `TiboRoleBind/Record.lua`.
25. On a priest, druid, shaman or paladin, with General, "Cursor first" on (the default), next to another player
    (in your group, or a friendly one). Press a heal's key (Flash Heal, Renew, Regrowth, Healing Wave, Holy
    Light...). Pass: with the cursor on the friend, or on their frame, it heals them; with nobody under the cursor
    and the friend targeted, the target; with an enemy targeted, you. Paladin: Holy Shock goes to whoever is under
    the cursor, friend or enemy, else to your target, else to you. Report: each case that went to the wrong unit.
    Settles: the line on healers' heals in `TiboRoleBind/CHANGELOG.md`.

### TiboHekiliPacks

On a rogue, a paladin or a warrior, the classes its priorities are for; the window of another class says "No
priority of this character is managed here." These steps settle what `TiboHekiliPacks/tools/test.lua` only
imitates: the hook on Hekili's `RestoreDefaults`, Hekili reloading the priorities, the window opening by itself.

26. Your warrior's first login with this build: its Hekili profile holds a `Warrior Protection (contextual)` that
    TiboHekiliPacks did not build. Before logging in on it, log out (the game writes its files then) and copy the
    account's `SavedVariables/Hekili.lua` to a folder of your own. Pass: the window opens by itself, and the
    `Warrior Protection (contextual)` card says `The earlier Warrior Protection (contextual) is kept as Warrior
    Protection (contextual) (before TiboHekiliPacks): delete it in Hekili's options once you have compared them.`
    In `/hekili` the copy is listed, opens without a Lua error and shows the old lists. Then paste:

    ```
    /run local p=Hekili.DB.profile.packs local a,b=rawget(p,"Warrior Protection (contextual)"),rawget(p,"Warrior Protection (contextual) (before TiboHekiliPacks)") print(a and a.id,b and tostring(b.id) or "no copy")
    ```

    It prints the two ids: the second is `nil` or a `custom-...` id, never the first. (`rawget`, not a plain read
    or `/dump` of a name: a plain read of a missing name makes a priority there.) Close the window and `/reload`:
    no `... 2` copy is listed in `/hekili`, and the window does not open again. Report: the card's lines, the two
    ids, any Lua error. Settles: the note on keeping the copy in `TiboHekiliPacks/Core.lua` (`Keep`).
27. `/tibo hekili`. Pass: the window fades in with one card per priority (a rogue has four, a paladin or a warrior
    one), each saying `Your edits in this priority: <n>`, and the status bar says `<n> managed priorities`; its X
    and Esc close it. In Hekili's options (`/hekili`), its priorities include them by the same names. Report: the
    cards' titles, and any red line.
28. In Hekili's options, turn off one line of one of those priorities. `/tibo hekili`: that card counts one edit
    more and has a "Discard my edits" button. Report: the count.
29. Make it rebuild. This rebuilds this class's priorities in your Hekili profile for real, as a Hekili update
    does, and your edits are to come back: that is what is checked.
    `/run for _,m in pairs(TiboHekiliPacksDB[Hekili.DB:GetCurrentProfile()]) do m.revision=0 end`, then `/reload`.
    Pass: once loaded, the window opens by itself; each card says `Rebuilt on <Hekili's priority>, version <n>.`,
    and the edited one `Your edits put back: <n>` with the count of step 28; in Hekili's options the line is
    still off. Close the window and `/reload`: it does not open again. Report: whether it opened, and each card's
    lines.
30. "Discard my edits" on that card. Pass: its count goes to 0 and, in Hekili's options (opened again), the line is
    back on. Report: whether the line came back.
31. On any character, `/reload`. Pass: in that character's `SavedVariables/TiboHekiliPacks.lua` ([game.md](game.md)),
    `TiboHekiliPacksCharDB.sim` holds `talents` (one entry per tab, with tiers and columns as the talent window
    shows them), `gear` and `spells`. Then log out for real and look again: the same gear, its `partsAt.gear` older
    than `at`. Report: which of the three is missing, and a talent whose tier or column is wrong. Seen on a rogue
    (2026-12-10); worth running on another class, whose tabs `TiboHekiliPacks/Dump.lua` has not seen.
