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
| `TiboKit/` | `luajit tools/shell_test.lua` | windows: fitting the screen, the player's scale, remembered and default places, the side panel kept on the screen; a resizable window (`resize`): its automatic size on 1365 by 768, 2838 by 1200 and 1920 by 1080 and at 70 and 150%, its size shrinking before its scale, the side panel taken off its room, a saved size restored, clamped and not overwritten, and its grip: a click that saves nothing, a drag laid out once a frame with the scale held and its size and place saved, the bounds kept, a double click forgetting the size, and a window without `resize` as before; a typed value taken only on Enter or a click elsewhere |
| `TiboKit/` | `luajit tools/check_test.lua` | `/tibo check`: what it records, that it saves no window; `methods_check.lua` on files it writes |
| `TiboKit/` | `luajit tools/methods_check.lua <file>` | the mock's widget methods against a `/tibo check` dump (an account's `SavedVariables/TiboKit.lua`, [game.md](game.md)); exits 77, a skip, without one |
| `TiboKit/` | `luajit tools/theme_test.lua` | the themes: dark put back exactly, an unknown name refused, the choice kept in `TiboKitDB` and put back on at load, `/tibo theme`, the dialog a change shows to reload, against stand-ins for the game's; every widget of the kit built and drawn in classic, a resizable window's grip in both (the game's grabber, pressed while held; dots of colour, gold under the mouse); the kit's French and German: the Spanish keys, each with its key's placeholders, and a window and a grip's tip on each client |
| each addon's folder | `luajit ../TiboKit/tools/themed.lua classic <tool> [arguments]` | that tool with every window in TiboKit's classic theme; fails too when no window was made, or one was made in another theme. `tools/check.sh` runs TiboCraftProfit's `tools/ui_smoke.lua` and `tools/ui_smoke.lua bare`, TiboGearRoute's `tools/ui_smoke.lua`, TiboHekiliPacks' `tools/ui_smoke.lua "$ADDONS"`, TiboQoL's `tools/test.lua` and TiboRoleBind's `tools/test.lua ROGUE enUS` this way. A new process the tool starts stays in dark, so each is run apart: the `bare` run that TiboCraftProfit's run without arguments starts, TiboRoleBind's other classes and languages |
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
| `TiboQoL/` | `luajit tools/test.lua [esES]` | the flight bar against stand-ins for the taxi API, `C_Traits` and a clock: routes of one and two legs, Frequent Flier, a leg not in the table, a click that never flies, landing, a moment off the taxi at a stop (kept under 3 s), a reload mid-flight (and one off the taxi), the name fallback with its faction filter, the module turned off; the PvP alert: an enemy alerted (sound, a message of one line centred, list), friends and NPCs not, the repeat time, a secret GUID and name (one alert per nameplate appearance, the name still shown on its line), a secret filter answer, its two filters, inside an instance, the sound chosen (only the client's, None, played as chosen, the old switch read), three messages stacked and a fourth taking the oldest's place, each fading on its own, placing them (samples, a drop saved, Done, the window closed and the module off ending it, a malformed place, the place after a reload) and their size (applied at once, the place kept at any size, its limits), the list's most and its time apart from the repeat, the module turned off; the disenchant button: hidden until Disenchant is known, a drop choosing the item, the macro each click runs, the next copy, no macro while a cast is under way, a spell awaits its target or the copy is locked, a stale slot looked for again, nothing changed in combat, a click holding an item, a right click, Shift-drag, its key (taken from the next key pressed, a modifier alone not, Esc cancelling, not in combat, bound while the button shows and not in combat, removed, the module off), turned off in combat; fast loot: every slot taken, the last first, once per loot window, the auto loot key switching it, turned off; the undercut panel: made once the game's auction house loads, hidden with the Sell tab empty or another tab open, the three prices, a click writing the price and lighting its button, both cuts typed and saved (what cannot be read ignored, a cut bigger than the price setting none), whole silver where copper is not taken, the player's own auction only matched, a bait price skipped for one item, the vendor's warning, posting with the same click (off at first, not when a vendor pays more, not from a greyed out button), an item's other suffixes and bid-only auctions left out, turned off; then the settings window: its list (General and the modules, their summaries and switches), selecting a row and its page, a module turned off and on from its row and from its page, the enemy nameplates line, the bar's Move button, the minimap button, the options page, the selection kept across a reload, and with made-up modules up to 17 in all the list scrolling, and a page too tall for it scrolling; the window's height (`resize`): 65% of a 1200-high screen and the base on 768, a grip drag to 800 (every module in view, taller pages, the size saved, the PvP alert's page scrolling less) and to 400 (6 rows, the selected one in view), a double click back to automatic; XP and gold: only the gold line at the top level, a login starting a session, no pace in the first minute, XP gained and a level gained counted once while `UnitLevel` lags, money counted only while looting, just after, or with a loot line before or after it (not from mail or a vendor, not long before the line, not money spent, not long after a `LOOT_READY` with no window closed after it), the pace an hour and the time to the level after an hour, a line switched off, the size, a reload keeping the session and counting from the money held then, a loading screen keeping it, Reset, a login starting over, turned off and on again from zero; in `esES`, the window in Spanish too |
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
| `TiboKit/` look, widgets, window | every addon's `ui_smoke.lua`, and TiboRoleBind's and TiboQoL's `test.lua`; for `Window.lua`, TiboKit's `shell_test.lua` and `check_test.lua` too |
| `TiboKit/Theme.lua`, or any widget | TiboKit's `theme_test.lua`, and the classic runs through `themed.lua` (TiboCraftProfit's `ui_smoke.lua` and `ui_smoke.lua bare`, TiboGearRoute's and TiboHekiliPacks' `ui_smoke.lua`, TiboRoleBind's `test.lua ROGUE enUS`, TiboQoL's `test.lua`): a widget made in classic is drawn by its own branch, which no dark run reaches |
| `TiboHub/` | TiboHub's syntax and `tools/package.sh --check TiboHub`; TiboGearRoute's `adapters.lua`, `golden.lua`, `ui_smoke.lua` and `ui_smoke.lua few`, TiboCraftProfit's `golden.lua` and `ui_smoke.lua` (`bare` without Auctionator, AHledger and Journalator), TiboRoleBind's `test.lua` (with stand-ins for Hekili, Masque and LibCustomGlow). They run its surfaces through the real files; which run reaches which surface, and what none reaches, is in [TiboHub/CLAUDE.md](../TiboHub/CLAUDE.md). A surface's function is a public API that addons outside this repository may call: grep every folder before changing one, and put a breaking change beside it under a new name |
| `TiboKit/Rested.lua`, `Commands.lua` | TiboKit's `rested_test.lua`, `shell_test.lua` and `check_test.lua` (it reads the events the kit registers under `pcall`), TiboHekiliPacks' `ui_smoke.lua` (it adds `/tibo hekili` as it loads), TiboQoL's `test.lua` (`/tibo qol`) |
| `TiboRoleBind/tools/preview.lua` | everything in the table above: it is the game mock of every folder's tools |
| `TiboRoleBind/ClassData/` (`first = ...`), `Record.lua`'s row format | `wow-fight-review`'s `node check.js`, and its parser |
| A `.toc`, or a file added, moved or removed in an addon | `tools/package.sh --check` for that addon: a file the `.toc` misses is not loaded by the game, nor packaged |
| A player text added or changed (an `L["..."]` key, or its Spanish) | `luajit tools/locale_check.lua <addon>`: the new text has its Spanish, and no entry is left for the old one; in TiboRoleBind, its `test.lua`; in TiboKit, its `theme_test.lua` too (French and German) |
| TiboGearRoute's, TiboCraftProfit's, TiboHekiliPacks' or TiboQoL's `Locale.lua` | that addon's runs in Spanish: TiboGearRoute's `ui_smoke.lua esES` and `ui_smoke.lua few esES`, TiboCraftProfit's `ui_smoke.lua esES`, TiboHekiliPacks' `ui_smoke.lua "$ADDONS" esES`, TiboQoL's `test.lua esES` (`locale_check.lua` reads the texts; these draw them) |

`preview.lua` is cut by the tools that load it, at lines to keep as they are (`TiboCraftProfit/tools/stubs.lua`
and `TiboKit/tools/methods_check.lua` cut at a third, `-- Stand-in for the game API`, the second to return the
`local METHODS` above it): the other folders' tools take what is above `-- TiboKit first` (the mock alone), and
TiboRoleBind's `test.lua` takes what is above `local L = ns.L` (the mock, then TiboKit, TiboHub and the whole
addon loaded in `.toc` order, its `UI/` included). TiboKit's, TiboHekiliPacks' and TiboQoL's tools load the kit
without TiboHub, as none of them reads a surface; TiboCraftProfit's, TiboGearRoute's and TiboRoleBind's (`render.lua`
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
- `TiboQoL/tools/test.lua`: its own taxi API, `C_TaxiMap`, `C_Map`, `C_Traits`, `UnitOnTaxi` and a clock it moves,
  for the PvP alert units by token, `issecretvalue` (a value made secret), `IsInInstance`, `PlaySound` and
  `C_CVar`, and for the disenchant button `C_Container`'s bags, the cursor, `InCombatLockdown`, `IsShiftKeyDown`
  and whether Disenchant is known, for fast loot the loot window's slots, `LootSlot`, `IsModifiedClick` and
  the auto loot CVar, for the undercut panel `AuctionHouseFrame`'s two sell frames and `C_AuctionHouse`'s search
  results, and for XP and gold `UnitXP`, `UnitXPMax`, `UnitLevel` and `GetMoney`, over the mock.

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
- Texts are quoted in English; TiboKit, TiboCraftProfit, TiboGearRoute, TiboRoleBind, TiboHekiliPacks and TiboQoL
  show them in Spanish on a Spanish client.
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

5. `/tibo`. Pass: the list has `check`, `hekili`, `qol`, `rested` and `scale`. Report: what is missing.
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
    with the window's Batch box. Type 1 in a box and, while it still has the focus, start a fight: the old value
    comes back and nothing changes. In the fight, click a box: its edge does not turn gold and your keys still work.
    Then type 100 in "Window size, %". Report: what Layout or the Look card shows instead; a box that kept or
    applied what Escape or the fight should have dropped.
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
    of a tab that looks wrong; a title with no tip. On Flow, right-click Profit's title: it reads "Profit each" and
    a row that sold 4 shows a quarter of what it showed (with no sale of unknown cost), its tip saying a right-click
    shows it for all sold; again, back to "Profit"; `/reload`, `/tcp`: as it was left. Then the Legacy perks, on a
    character with Master Chef or Bartering and on one without: `/dump
    C_Traits.GetNodeInfo(C_Traits.GetConfigIDByTreeID(1187), 110289).activeRank` (Master Chef; 110286 Bartering),
    and `/tcp debug`'s line "Legacy perks read". Pass: both give the ranks the character has (0 without), and a
    Cooking recipe's details say "Master Chef <n>" with more than one made per craft. Report: the numbers. Settles:
    the note in `TiboCraftProfit/Core.lua` on the Legacy perks.

    20b. Shopping list on two recipes: Auctionator has one list, "TiboCraftProfit", with the second one's materials. The
    top of the recipe's details says what it has, what to buy from vendors and what you hold; nothing in chat.
    Then `/tcp lists`. Pass: it asks first, says how many, and only the lists TiboCraftProfit made go ("Profit: ..."
    ones too), after a `/reload` as well. It can't be undone. Settles: deleting through Auctionator's own list
    manager, which is not its public API (`TiboHub/Providers/Auctionator.lua`).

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

    22b. Your other characters. Open `/tgr` on one whose route has something another of yours crafts, then log in with
    the crafter. Pass: nothing in chat; `/tgr` with Route changed to Crafts lists it under "For your other
    characters", with how many of its materials are there, the bank's too; the list of characters opens the other one's
    route, and Buy, Make list there fills "TiboGearRoute: <character>" in Auctionator with the materials added up, the
    pop-up saying so and naming what vendors sell. Craft it. Pass: the row says "made: send it". Log in with the one it is for once it has it, then with the crafter: the row is gone.
    Settles: that the spell ID of `UNIT_SPELLCAST_SUCCEEDED` is SkillUp's recipe ID (`TiboGearRoute/Others.lua`).
    22c. No hitches. With `/tgr` open and its route complete, run `/tgr refresh`, then change a filter several times in
    a row while it works. Pass: the game doesn't stutter, the status bar says it is working the route out again, and
    the route that stays is the last setting's. `/reload`. Pass: in the saved `TiboGearRouteDB.debug.timing`, `frame`
    and `draw` (ms) stay under about 10. Then a full scan at the auction house with the window open: no stutter when
    it ends, and the prices change a few seconds later. Settles: `BUDGET_MS` in `TiboGearRoute/Core.lua`.
    22d. Buy and the filters by list. With Crafts showing, Buy lists the same crafts; untick all but one and Make list:
    Auctionator's "TiboGearRoute: <character>" has that one's materials, less what the bags and the bank hold. With
    Vetoed: no Buy, no filters, Filters greyed. Back to Route: every filter is back.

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

### TiboQoL

TiboQoL needs its link in the AddOns folder once, as TiboHub did ([game.md](game.md)): from the repository root,
`ln -s "$PWD/TiboQoL" "/Applications/World of Warcraft/_forever_/Interface/AddOns/TiboQoL"`, then restart the game.

32. `/tibo qol`. Pass: the window fades in with a list on its left: General ("Minimap button and look"), then Flight
    bar, PvP alert, Disenchant button, Fast loot, XP and gold and Undercut, each with a line under its name and an on/off switch; General is selected (a gold bar on its
    left) and its page on the right shows the "Minimap button" switch and the Look card. Click PvP alert: its row
    turns gold and its page shows its description, a switch at the top and its settings. Close and open the window,
    then `/reload` and open it: PvP alert is still the one shown. The mouse wheel over the list does nothing with
    six modules (no scroll bar). Its X and Esc close it. A gear button is on the minimap's edge; pointing at it
    shows `TiboQoL`, `Click: settings` and `Drag: move`; a click opens the window, another closes it; it can be
    dragged around the edge, and stays there after `/reload`. "Minimap button" off hides it, on brings it back. The
    game's options, AddOns, TiboQoL: a line of text and an "Open settings" button that closes the options and opens
    the window. Report: what is missing or does not open.
33. Flight bar's page, "Place the bar", Move. Pass: the button says Done and a bar shows near the top of the screen,
    "Drag the bar" and 2:30, partly filled. Drag it elsewhere and click Done: it hides. Close the window while
    placing: it hides too. `/reload`, Move again: the bar is where you dropped it. Report: whether it could be
    dragged, and where it came back. Settles: the notes in `TiboQoL/FlightBar.lua` on placing the bar.
34. At a flight master, a flight with no stop on the way. Pass: nothing shows at the click; the bar shows as the
    taxi leaves, with the destination's name and the time left counting down, the bar filling; it hides about 3
    seconds after landing.
    Note the time it showed as you took off, and time the flight on a clock: they agree within about 10 seconds.
    Then click a destination you cannot fly to now (too little money, or close the map right away): no bar. Report:
    the time shown and the time flown; a bar that showed at the click or stayed after landing. Settles: the notes in
    `FlightBar.lua` on the `TakeTaxiNode` hook, `GetNumRoutes`, `TaxiGetNodeSlot`, `TaxiNodeName` and `UnitOnTaxi`.
35. A flight with stops on the way (the map draws its route through other flight masters). Pass: the bar shows the
    time left, not "flown"; it stays through every stop on the way, counting down without a break, and agrees with
    the flight within about 10 seconds. With the flight master's map open,
    paste:

    ```
    /run for _,n in pairs(C_TaxiMap.GetAllTaxiNodes(C_Map.GetBestMapForUnit("player"))) do print(n.slotIndex,n.nodeID,n.name) end
    ```

    It prints one line per flight master: a slot, a number and a name. Report: the times; the bar saying "flown"
    instead of a time left; two or three of the printed lines. Settles: the notes in `FlightBar.lua` on
    `C_TaxiMap.GetAllTaxiNodes` and on reading the route, and the one on `LANDING` (a moment off the taxi at a
    stop). Then, on a Horde character, fly Undercity to Kargath and Tarren Mill to The Sepulcher, the two routes the
    bar's speed does not fit (`SPEED` in `FlightBar.lua`): note the time the bar shows at takeoff and the time each
    flight takes. Report: both pairs of times, and the stops the map drew on each route.
36. Frequent Flier (Legacy perk): `/dump C_Traits.GetNodeInfo(C_Traits.GetConfigIDByTreeID(1188), 110300).activeRank`.
    Pass: 1 on a character that has the perk, 0 on one that does not. On a character with it, a flight's time as
    the bar shows it at takeoff agrees with the flight (the perk makes it a fifth shorter). Report: the number, and
    both times. Settles: the note in `FlightBar.lua` on Frequent Flier.
37. In the middle of a flight, `/reload`. Pass: once loaded, the bar is back with the same destination, its time
    going on from where it was, give or take a second or two, and it hides on landing. Report: whether it came back,
    and the time it showed. Then on a long flight, log out in the middle of it, wait a minute and log back in.
    Pass: if the flight goes on, the bar does too, its time going on from where it was when you logged out (the
    minute away not counted). Report: whether the flight went on or you were at its end, and the time the bar
    showed. Settles: the notes in `FlightBar.lua` on resuming after a loading screen and on a logout.
38. Both themes: with `/tibo theme classic` and `/reload`, steps 32 and 33 again, and a look at the bar in flight.
    Pass: the window and the bar have the game's borders, the bar's fill gold; the switches are the game's check
    boxes, the selected row lit as the quest log's, its gold bar kept, and no row's name or line runs under its
    check box. `/tibo theme dark` to go back. Report: a screenshot of each in classic.
39. The Flight bar row's switch off (without selecting its row: the page shown stays the same), then a flight. Pass:
    no bar at all. Turn it on in the middle of that flight: still none until the next flight, which shows it.
    Turning it off in the middle of a flight hides the bar at once. Report: a bar that showed while off.
40. PvP alert, its page: `/tibo qol`, click PvP alert. Pass: its switch at the top, then a Settings card with Enemy
    nameplates, Only if attackable, Ignore levels below, Same player again after (min), Sound, Big message, Messages
    at once, List of enemies, Enemies listed (at most) and Listed for (min); the page scrolls with the mouse wheel
    to its last rows. Sound opens a list: Raid warning, Alarm clock, GM message, Map ping, Invitation (those the
    game has) and None; each one chosen plays at once, None plays nothing. With the game's enemy nameplates off (its
    Interface options, or `/run C_CVar.SetCVar("nameplateShowEnemies", 0)`), opened again, the Enemy nameplates line
    says in red that they are off in the game's settings; on again, it says on. Report: what the line said each
    time; the sounds listed, and any that played nothing. Settles: the note in `PvPAlert.lua` on the sounds.
41. PvP alert, what the game answers: target a hostile player of the other faction, out of combat, and paste these
    two lines, one at a time:

    ```
    /run local s,t=issecretvalue or function()end,"target" for _,f in ipairs({"UnitIsPlayer","UnitIsPVP","UnitGUID","UnitName"}) do local o,v=pcall(_G[f],t) print(f,o,s(v) and "SECRET" or tostring(v)) end
    /run local s,t=issecretvalue or function()end,"target" for _,f in ipairs({"UnitIsEnemy","UnitCanAttack"}) do local o,v=pcall(_G[f],"player",t) print(f,o,s(v) and "SECRET" or tostring(v)) end
    ```

    They print one line per call: its name, whether it ran, and its answer or SECRET. Then again in combat with that
    player (or with one fighting near you). Report: both sets of lines. Settles: the notes in
    `TiboQoL/PvPAlert.lua` on which answers are plain for an enemy player.
42. PvP alert, in the open world near a hostile player, with enemy nameplates on. Pass: as their plate shows, the
    chosen sound plays and the middle of the screen shows one line, their name in their class's colour, then
    "— <class> <level>", the line centred as a whole, fading after about 4 seconds; and a small "Enemies seen" list
    shows them with "0 s", counting up. Near a group, up to three lines at once, the newest on top, each fading on
    its own. Seeing the same player again within 5 minutes alerts nothing; the list can be dragged (it comes back
    there after `/reload`) and closed with its X. Then on its page, "Place the messages", Move: three sample lines
    show where the messages appear, on a faint fill, not fading; drag them elsewhere and click Done: they hide. Set
    "Size of the messages" to 150%: the samples (Move again) grow and stay where they were dropped; `/reload`, Move:
    they are still there, at 150%. Close the window while placing: they hide too. Then with the game's "always show
    nameplates" off: whether a hostile player's plate shows (and alerts) out of combat at all. Report: what showed;
    whether the messages could be dragged, and where and at what size they came back after `/reload`; and a
    screenshot of the lines (a dash shown as a box or missing, a line off centre); whether the sound played; whether
    plates showed out of combat with always-shown plates off. Settles: the notes in `PvPAlert.lua` on
    `NAME_PLATE_UNIT_ADDED`, `PlaySound`, the big messages, their place and size, and the list's place.
43. PvP alert inside a dungeon (with a hostile player there if one can be found, else just a target and mouseover
    of anything): nothing sounds or shows. Report: any alert inside. Settles: the note in `PvPAlert.lua` on
    `IsInInstance`.
44. PvP alert, the switch at the top of its page off (its row's switch turns off with it): near a hostile player,
    nothing sounds or shows, and the list is gone. Report: any alert while off.
45. TiboQoL's window is the first whose size is the kit's (`resize`, `TiboKit/Window.lua`): its height follows the
    screen and a grip in its bottom right corner, its width stays 720. At `/tibo scale 100`, `/tibo qol`, then
    `/run print(UIParent:GetHeight(), TiboQoLFrame:GetSize())`. Pass: the window's width is 720 and its height 65%
    of the first number, but never under 540 nor over 900 (on this machine's 1200: 780); the list and the page reach
    down to the window's bottom. In its bottom right corner, a triangle of dots (classic: the game's grabber);
    pointing at it shows "Drag: resize" and "Double-click: automatic size". Report: the line printed.
46. The anchor while it is resized. Paste

    ```
    /run TiboQoLFrame:HookScript("OnSizeChanged", function(f) local p,r,q,x,y=f:GetPoint() print(f:GetNumPoints(),p,r==UIParent,q,x,y,f:GetSize()) end)
    ```

    then drag the grip down a little and let go. Pass: each line printed reads `1 TOPLEFT true BOTTOMLEFT`, two
    numbers that stay the same on every line, 720, and a height that changes; the window's top left corner does
    not move, its width does not change, and as it grows the list and the PvP alert's page grow with it (its scroll
    bar goes when all of it fits). Report: the first and the last line. `/reload` afterwards takes the hook away.
    Settles: the notes in `TiboKit/Window.lua` on the anchor `StartSizing` leaves (`StartResize`, `StopResize`).
47. The size kept. Drag the grip to make the window shorter, `/reload`, `/tibo qol`. Pass: it opens at the height
    you left, and `/run print(TiboKitDB.sizes.TiboQoLFrame[2])` prints it. A single click on the grip changes
    nothing. With 2 modules the list never scrolls; at its shortest the page scrolls further. Report: the height
    printed, and any change a click made.
48. The bounds at another scale. `/tibo scale 70`, then drag the grip as far down as it goes, let go, and paste
    `/run print(TiboQoLFrame:GetHeight(), TiboQoLFrame:GetScale(), TiboQoLFrame:GetResizeBounds())`; then as far
    up as it goes, and paste it again. Then the same at `/tibo scale 150`. Pass: the height stops at 900, or
    earlier where the screen ends (at 150%: (the UI's height - 40) / 1.5), and at 400; the scale printed is 0.7,
    then 1.5, both times; the window does not change scale while the grip is held. Report: the four lines.
    Settles: the note in `Window.lua` on whether `SetResizeBounds` counts in the window's units or the screen's.
49. A hidden window's `OnSizeChanged`, on a UI taller than 830 (the first number of step 45). `/tibo scale 100`,
    double-click the grip, then paste
    `/run TiboQoLFrame:HookScript("OnSizeChanged", function(f) print("sized", f:IsShown(), math.floor(f:GetHeight()+0.5)) end)`,
    close the window, `/tibo scale 150`, `/tibo scale 100`, and open it. Pass: it opens at the height of step 45,
    the list and page filling it. Report: the lines printed while it was closed (`sized false ...`), or none.
    The kit lays the window out itself either way; the answer says whether an addon's own hook may rely on it.
50. Against the screen's edge: drag the window until its bottom is near the screen's bottom, then drag the grip
    past the edge. Pass: the window stops at the edge, and after letting go and `/reload` it opens at the height it
    showed. Then hold the grip and press Esc, let go, `/tibo qol`: no Lua error, and it can be resized again.
    Report: where it stopped; an error. Settles: the notes in `Window.lua` on sizing against `SetClampedToScreen`
    and on a resizing left held as the window hides (`Kit.Window`'s `OnShow`).
51. Double-click the grip. Pass: the window goes back to the height of step 45, and stays there after `/reload`;
    `/run print(TiboKitDB.sizes.TiboQoLFrame)` prints `nil`. Report: the height it went to. Settles: the note in
    `Window.lua` on `OnDoubleClick` (`ResetSize`).
52. In both themes (`/tibo theme`, then `/reload`): point at the grip, then hold it. Pass: in dark its dots turn
    gold; in classic the game's grabber lights, and looks pressed while held. Report: a screenshot of each.
53. Disenchant button, on an enchanter, out of combat, with two or more copies of one green item in the bags. Pass: a
    square button below the middle of the screen with the Disenchant icon; pointing at it shows "Disenchant button",
    "No item chosen." and the help. Drag a copy from the bags onto it: its icon takes the item's and its corner the
    number of copies. Left-click: Disenchant is cast on a copy in the bags (the bar fills, the loot window opens);
    when it ends the number goes down by one and the next click takes the next copy. On the last, the icon greys and
    the number is 0. Click twice quickly, the second while a copy is still being disenchanted: the second does
    nothing (above all, no copy is put on). Then pick an item up and click the button with it: it becomes the item,
    nothing is cast. Report: whether each click cast exactly once (not twice, not on the button's press), whether
    the right copy was taken, whether a quick second click equipped anything, and any error. Settles: the notes in
    `TiboQoL/Disenchant.lua` on the macro, `Busy`, `useOnKeyDown` and `RegisterForClicks`.
54. On a character without Enchanting, the module on: no button. Learn Enchanting on an enchanter (or log one in):
    the button shows without a `/reload`. Report: whether it showed, hid, or never came. Settles: the note in
    `Disenchant.lua` on `FindSpellBookSlotForSpell` and `IsPlayerSpell` for a profession's spell.
55. Shift-drag the button elsewhere, then `/reload`: it comes back there. A drag without Shift moves nothing and
    casts nothing. Right-click: the item is forgotten (the Disenchant icon, no number). Report: where it came back,
    and whether a plain drag cast. Settles: the notes in `Disenchant.lua` on `GetPoint` and on a drag sending no
    click.
56. In combat, with an item chosen and copies in the bags: a click casts nothing, and no error shows. Turn the
    module off from its page in combat: the button stays until combat ends, then hides, with no "action blocked"
    message. Report: any error or blocked-action message. Settles: the combat notes in `Disenchant.lua`.
57. Disenchant button's key, on an enchanter with an item chosen and copies in the bags: on its page click "Key"
    (it reads "Press a key..."), press Shift-F. Pass: it reads the key, and Shift-F disenchants the next copy, once
    per press (not on press and release both). Esc while it waits keeps the key. "Remove the key": Shift-F does what
    it did before. With a key set, `/reload`: the key still works. Report: whether the key was taken, whether each
    press cast exactly once, whether removing it gave the key back. Settles: the notes in `TiboQoL/Disenchant.lua` on
    taking a key and on `SetOverrideBindingClick` with a button registered for `LeftButtonUp`.
58. Fast loot, with Faster Loot turned off in the addon list and the game's auto loot on: kill something with
    several items (or open a container). Pass: everything goes to the bags at once, the loot window barely shows.
    Hold Shift as you loot: the window stays open, item by item, as without auto loot. With auto loot off, holding
    Shift takes everything at once. A bind-on-pickup item still asks first. Report: whether looting was instant,
    and anything left in the window. Settles: the notes in `TiboQoL/FastLoot.lua` on `LOOT_READY` and the auto
    loot key.
59. XP and gold, on a character below the top level: log in. Pass: a small window at the left of the screen,
    "Session" and its time counting, Reset, and the lines XP, Gold and "Next level in", each "-" for its pace in the
    first minute. Kill a few monsters and loot their coins: XP and Gold grow by what the chat says you got. Open the
    mailbox and take money, sell an item to a vendor, turn in a quest that pays: Gold does not move (XP does for the
    quest). In a group, a share of a coin looted by another player counts. Level up: XP keeps adding, without a
    jump. `/reload`: the same totals and time; log out and in: from zero. Reset: from zero. Drag it, set its size to
    150% on its page: it stays where it was put. Report: a coin not counted or money counted that was not looted,
    and a wrong total after a level. Settles: the notes in `TiboQoL/XPGold.lua` on the order of `PLAYER_MONEY`,
    `CHAT_MSG_MONEY` and `LOOT_CLOSED`, on `isInitialLogin`, and whether a quest's money comes with a
    `CHAT_MSG_MONEY` (it would then count).
60. Undercut: at the auction house, open the game's own Sell tab (not Auctionator's) and put in a stack of a trade
    good others sell. Pass: a panel shows at the window's right, its Cheapest the first price of the game's list, and
    a click on each button writes that price in the game's box and lights the button in gold. Type another percentage and another amount: the
    buttons follow, and both are there after a `/reload`. Post one (a cheap one): it posts as usual, with no
    "action blocked" message, and the panel hides. Report: where the panel showed, any error, whether it posted.
    Settles: the notes in `TiboQoL/Undercut.lua` on the game's sell frames.
61. Undercut, the rest: put in the same item again. Pass: the panel says the cheapest is yours and only "Same price" works
    (if yours is the cheapest). Put in a green with a random suffix: Cheapest is that of the same suffix, or "No
    auctions to go by". Type by hand a price lower than a vendor's: "A vendor pays more" shows in red, and goes with
    a higher price. Another tab (Buy, Auctionator's): the panel hides. Report: a wrong cheapest price, with the item's name.
62. Undercut, posting with the click: put in a cheap trade good, set its quantity to 1, check "Post it with the same
    click" and click a price. Pass: it posts at once at that price, quantity and duration, once, with no "action
    blocked" message. Then a piece of gear, and a stack of several. With the price under a vendor's, the click only
    sets it. Report: what was posted (price and quantity) and any error. Settles: the note in `TiboQoL/Undercut.lua`
    on `PostItem`.
