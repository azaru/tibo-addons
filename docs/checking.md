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
| `TiboKit/` | `luajit tools/commands_test.lua` | `/tibo`: its list, an addon's command, one unknown, and in Spanish |
| `TiboQoL/` | `luajit tools/rested_test.lua` | the rested XP module: TiboKit's readings, rank and window place taken once, each character's lines, the rank set by the window's buttons, the page's slider and the command, and read from a faked Legacy tree, the window dragged by its grip, the module off (nothing recorded, the readings kept) and on, in English and in Spanish |
| repository root | `tools/package.sh --check [addon...]` | every file a `.toc` lists is there, and every `.lua` and `.xml` of the addon is listed (except under `tools/`, `tmp/`, `dist/`, `docs/`, and `Bindings.xml`) |
| repository root | `luajit tools/locale_check.lua <addon>` | every text the code reads as `L["..."]` (outside `tools/`) has Spanish in `Locale.lua` (loaded alone, with a stand-in `TiboKit.Language()` and `GetLocale` both answering esES, then esMX), every Spanish entry is read, each with its key's placeholders in the same order, and esES and esMX get the same; an `L[...]` whose key is not a literal is counted, not checked. Exits 77, a skip, for an addon without `Locale.lua` or with `Locales/` (TiboRoleBind: its `test.lua`) |
| `TiboKit/` | `luajit tools/shell_test.lua` | windows: fitting the screen, the player's scale, remembered and default places, the side panel kept on the screen; a resizable window (`resize`): its automatic size on 1365 by 768, 2838 by 1200 and 1920 by 1080 and at 70 and 150%, its size shrinking before its scale, the side panel taken off its room, a saved size restored, clamped and not overwritten, and its grip: a click that saves nothing, a drag laid out once a frame with the scale held and its size and place saved, the bounds kept, a double click forgetting the size, and a window without `resize` as before; without `auto`, its base size on any screen, a drag on both axes saved and reopened at (made again too), its title cut and status line following (a line its addon narrowed kept until the width changes), its minimum kept, a double click back to the base, `auto` on one axis, a base changed by its content (`SetBaseSize`), a drag with the side panel shown (docked, as tall, docked again where it fits); the text window following a drag (the text's width, the scroll's height, its bar above the grip, its minimum); a typed value taken only on Enter or a click elsewhere; a tour (`Kit.Tour`): not started in combat, then once by itself, each card under or over its part or in the middle, following a resize, Back, Done, Skip, started again |
| `TiboKit/` | `luajit tools/check_test.lua` | `/tibo check`: what it records, that it saves no window; `methods_check.lua` on files it writes |
| `TiboKit/` | `luajit tools/methods_check.lua <file>` | the mock's widget methods against a `/tibo check` dump (an account's `SavedVariables/TiboKit.lua`, [game.md](game.md)); exits 77, a skip, without one |
| `TiboKit/` | `luajit tools/theme_test.lua` | the themes: dark put back exactly, an unknown name refused, the choice kept in `TiboKitDB` and put back on at load, `/tibo theme`, the dialog a change shows to reload, against stand-ins for the game's; every widget of the kit built and drawn in classic, a resizable window's grip in both (the game's grabber, pressed while held; dots of colour, gold under the mouse); the kit's French and German: the Spanish keys, each with its key's placeholders, and a window and a grip's tip on each client; the language chosen (`Kit.Language`): the kit's texts (look card, `/tibo`'s list, `/tibo theme`, a grip's tip) in the saved English or Spanish on an enUS, esES, esMX or deDE client, the client's with none saved or an unknown one (frFR too), the language fixed once `TiboKitDB` is read, and the look card's language drop-down showing the choice, its list (Automatic, English, Español) marking it, a pick saving it (nil for Automatic) and asking to reload only away from the session's language |
| each addon's folder | `luajit ../TiboKit/tools/themed.lua classic <tool> [arguments]` | that tool with every window in TiboKit's classic theme; fails too when no window was made, or one was made in another theme. `tools/check.sh` runs TiboCraftProfit's `tools/ui_smoke.lua` and `tools/ui_smoke.lua bare`, TiboGearRoute's `tools/ui_smoke.lua`, TiboHekiliPacks' `tools/ui_smoke.lua "$ADDONS"`, TiboQoL's `tools/test.lua` and TiboRoleBind's `tools/test.lua ROGUE enUS` this way. A new process the tool starts stays in dark, so each is run apart: the `bare` run that TiboCraftProfit's run without arguments starts, TiboRoleBind's other classes and languages |
| `TiboCraftProfit/` | `luajit tools/golden.lua \| diff -u tools/golden.expected -` | the logic's output for fixed data, and what `Hub.lua` answers `TiboHub.CraftCost` with; empty when unchanged |
| `TiboCraftProfit/` | `luajit tools/ui_smoke.lua` | every window, view and widget handler; fails on a widget made from a game template. Also TiboHub's `Crafting.Subscribe` and `Ledger.OnChange` firing: what was kept is read again, and an open `/tcp path` drawn again. And the professions read under the data's names, from the skill list in the client's language and from `C_SkillInfo` by skill line ID, and a trainer's recipes recorded from its skill so named. And whether an item sells from several sources (AHledger's stand-in set for one item, a made-up region provider with `Evidence` and a sale rate in each tier, a big batch at few units a day capped at slow, a second table of it with your record, heard only without enough of your auctions, which come from Journalator's stand-in): Confidence's chance and reasons, Sell: Safe's veto, the switch and `/tcp debug` (an addon with two provider tables named once). And every window resized by its grip ("Resizing"): the main window, `/tcp path` and the changelog at their base size, a drag on both axes laid out (the list's rows and width, the name column, the path's and the changelog's text) and saved, past their bounds kept within them, every view at the least and a larger size, a double click on the main window's grip back to the base. And the Resell view's route with a travel addon that measures only from where the player stands (a stand-in of Mapzeroth's API, Shortest Path Forever's stand-in set aside): the stops handed to it to order, and the details saying so, with no numbered order and nothing of flights or dungeons; one vendor alone sent in order, priced from where the player stands, its time in the details. And the price addons' credit lines on General, the help of a switch whose addon also gives prices (AHledger's, TradeSkillMaster's) saying it stops them too and another's (Journalator's) not, and What's Training?'s recipe sources (a stand-in of its data) adding a vendor SkillUp has none for, and not taken for the crafting addon without SkillUp. And the materials you hold from a made-up inventory provider (`TiboHub.Inventory`): its bags and bank under each of the three settings, other characters asked on this realm and faction, never its mail, auctions or worn items; TiboCraftProfit's own record whole while it loads, can't tell the faction, lacks the bank a setting asks, or is switched off; its `OnChange` redrawing, the integration's row on General and `/tcp debug` naming it. Its `bare` run also registers made-up sales and ledger providers after AHledger and Journalator, and checks that the integrations' names, keys and off switches, `/tcp debug` and the Flow view's "isn't loaded" texts name the provider the surface reads from, and with none loaded the first registered; and two made-up price providers, loaded only there: the first with no price says so (not to scan), the second's prices fill the list (one draw asking it about once per item, at most half as many again, and nothing kept past the draw: a price changed or gone with no `OnChanged` read anew) and a recipe's details, and a recipe to resell's, name it and show its credit line; undated, Confidence says so and halves the chance, from its bundled data the notes say so, switched off it gives no price; it starts with window sizes saved before, each window made at its own |
| `TiboCraftProfit/` | `luajit tools/ui_smoke.lua esES` | the same in Spanish, without the `bare` run; fails too when View is still in English |
| `TiboCraftProfit/` | `luajit tools/lab/test.lua` | the lab (`tools/lab/lab.lua`) on a made-up market worked out by hand: its rules, and that no strategy sees a day to come. Not its `--advice`, which needs this machine's saved prices |
| `TiboGearRoute/` | `luajit tools/golden.lua \| diff -u tools/golden.expected -` | the routes and what the sources answer, QuestieDB through `GetLibQuestieDB` and refusing it, and TiboHub's `Dungeons.Raids`, `Chains` and `QuestIndex`, `Items.QuestUses` and `QuestUsesComplete`, `Quests.Sort` and `Quests.Followups`, also with an older QuestieDB that has no `Quest.GetAllIds`; crafts priced by a made-up `TiboHub.CraftCost` provider (its answer, its nil and its error falling back to the materials); empty when unchanged |
| `TiboGearRoute/` | `luajit tools/adapters.lua` | TiboHub's `Features` (each answer of `Has` and its reason, `Source`, `Sources`, `OnFeatures`; every feature a Tibo addon names in quotes is a known one), the rules of `Registry.Surface` on a made-up surface, `Vendors.List` and `Prices.Usual`; its `Registry`, and its `Prices`, `Scores`, `Crafting` and `Inventory` with their providers, loaded without TiboKit, with each of their addons present and missing; `Scores.Signature`, the wish lists and `Totals`, `Crafting.Subscribe` and `Crafting.RequiredMaterials`; made-up providers for several on one surface: their order by priority, one whose addon is absent, one lacking a function, one asked through `Supports`, `Prices.Price` asking the next for an item the first lacks while `VariantPrice` and `LastScan` stay with the first, `Prices.Age` only from the provider that gives the price (its nil age kept, whether it is ahead of one with an age or behind it), the price chain of Auctionator, TradeSkillMaster and AHledger through stand-ins (each answering when the ones ahead have no price or are missing, TradeSkillMaster's rounded and raising, `Prices.Source` and `Prices.Credit` naming the one that answers, `Source`'s `dated` and AHledger's `bundled`, a caller's `skip` set leaving providers out, no age from the last two even when Auctionator's `Age` would answer, nothing loaded nil), What's Training?'s recipe sources after SkillUp's through stand-ins of its data and the game's addon calls (loaded when first asked and not in combat, never past SkillUp's `"loading"`, each kind of source, names in the client's language, alone, missing, a load that fails not tried again), `Sales.Credit` only from the provider that gives `Sales.Row` (nil when it has none), `Sales.Evidence` from every provider at once (AHledger and TradeSkillMaster through stand-ins of their APIs, present, missing and raising, in order, `Sales.Row` still AHledger's alone; TradeSkillMaster's stand-in rounding to whole numbers and answering nil for 0 as its API does, so a fractional sale rate and under half a unit a day must come through, and the player's own record as a `"yours"` entry, present and absent; made-up providers raising, skipped, and one with only `Row`, its row read as this auction house's; an entry with neither sold a day nor sale rate left out; new tables each call, the providers' not written into), an auction house provider with one function and no `Capable` (the others answer as with no provider, `Has` false with a reason), and `Statuses` and `Provider`; `Travel`'s Mapzeroth provider through a stand-in of `MapzerothAPI` (seconds only from where the player stands, each of its answers mapped to `Travel`'s reasons, `Has("legs")` and `Has("tour")`, `Go` in order and `Tour` in its own, present, missing, an older API, raising, before login and in combat, not asked) and Shortest Path Forever's stand-in ahead of it; `Scores`' Pawn provider through stand-ins of its global functions (Forever Leveling BiS ahead and Pawn never asked, Pawn alone: its visible scales as spec lines, a hidden one left out, scores per line, an item still loading, not gear, no off-hand score, nothing for `Spec`, `Gain`, `Weights`, `OnChanged`, `Totals`, `WishList` and `ApiVersion` without an error; bad items and lines never reaching it, nothing before it is ready, raising, its signature following a scale's values and a scale shown); `Inventory`'s Syndicator and DataStore providers through stand-ins of their APIs (neither, Syndicator alone before and after its `Ready`, `OnChange` firing once per owner, the whole account, this realm and faction, void and guild banks left out, a bad item never reaching it, raising; both, Syndicator answering and DataStore not asked; DataStore alone: the reagent bag with the bags, no bank, an imported account left out, a module missing, its realm unknown under regional names or when empty, its faction unknown or raising, its counts raising, before it loads, its four events firing and a raising func sent to the error handler; the same keys from both with regional names and without); `CraftCost` and `GearPlan` with no provider, and `CraftCost` with a made-up one |
| `TiboGearRoute/` | `luajit tools/ui_smoke.lua` and `luajit tools/ui_smoke.lua few` | the window, settings and slash commands, the auction house's tab on stand-ins of its window and of LibAHTab (through `TiboHub.AuctionTabs`; its views, ticks, Search, Make list, `AuctionHouse.StartScan`'s full scan, another character's route), and `TiboHub.GearPlan` answered by `Hub.lua` from a kept route and a made-up one; the window's size: its default without one saved, a drag of the kit's grip to the smallest (544 by 460) and a larger size with the list's rows, the bar's lines and the status bar following, every view, list and chip pop-up at both with the settings docked, each pop-up within the bar, the size saved and taken by a window made again, a double click back to the default; `few` with only Forever Leveling BiS and QuestieDB, where stand-ins of price addons with no ages (TradeSkillMaster's, AHledger's) leave Auctionator said missing and a stand-in of What's Training?'s recipe sources leaves SkillUp said missing, and a stand-in of Pawn without Forever Leveling BiS leaves the scoring addon said missing, by that name |
| `TiboGearRoute/` | `luajit tools/ui_smoke.lua esES` and `luajit tools/ui_smoke.lua few esES` | the same in Spanish; fails too on a text the run reads that has no Spanish, and on any Spanish whose placeholders are not its key's or that does not format |
| `TiboRoleBind/` | `luajit tools/test.lua` | `tools/test_cases.lua` for every class in every language (`luajit tools/test.lua MAGE esES` for one), among them the window and the welcome panel resized by the grip: their base size, a drag on both axes laid out (the inspector, the palette, the Roles and Share cards, the Visuals and General tabs' settings cards in two columns sharing the page's width and their help panels and keybinds card across it) and saved, under the base kept at it, every tab at both sizes, made again at the saved size, a double click back to the base, the welcome panel's base following its wheel block; the language chosen in `TiboKitDB` over the client's (the kit loaded again with it saved, then `Locales/` and `Locale.lua`): Español on an enUS client, English on an esES and a frFR one, French with none chosen on frFR; `/trb check`'s client line naming both |
| `TiboRoleBind/` | `luajit tools/hekili_keys.lua "$ADDONS" [CLASS]` | a report, not a pass or fail: the spells Hekili's priorities ask for that no key casts |
| `TiboRoleBind/` | `luajit tools/preview.lua <outDir>` | writes one SVG per tab: layout only (overlaps, alignment), not the real look |
| `TiboHekiliPacks/` | `luajit tools/test.lua "$ADDONS"` | rebuilding the priorities and putting edits back; the character dump (`Dump.lua`) against stand-ins for the game's calls |
| `TiboHekiliPacks/` | `luajit tools/ui_smoke.lua "$ADDONS" [esES]` | the window and its buttons, its title in the run's language; its size: the base on any screen, the cards, their lines and buttons following a drag on both axes, the least size with every row of buttons inside its card, the size saved and taken by the window made again |
| `TiboHekiliPacks/` | `luajit tools/pvp_sim.lua <level> [stealth] ...` | prints a dry run of the rogue's PvP lists, to read |
| `TiboQoL/` | `luajit tools/test.lua [esES]` | the flight bar against stand-ins for the taxi API, `C_Traits` and a clock: routes of one and two legs, Frequent Flier, a leg not in the table, a click that never flies, landing, a moment off the taxi at a stop (kept under 3 s), a reload mid-flight (and one off the taxi), the name fallback with its faction filter, the module turned off; the PvP alert: an enemy alerted (sound, a message of one line centred, list), friends and NPCs not, the repeat time, a secret GUID and name (one alert per nameplate appearance, the name still shown on its line), a secret filter answer, its two filters, inside an instance, the sound chosen (only the client's, None, played as chosen, the old switch read), three messages stacked and a fourth taking the oldest's place, each fading on its own, placing them (samples, a drop saved, Done, the window closed and the module off ending it, a malformed place, the place after a reload) and their size (applied at once, the place kept at any size, its limits), the list's most and its time apart from the repeat, the module turned off; the disenchant button: hidden until Disenchant is known, a drop choosing the item, the macro each click runs, the next copy, no macro while a cast is under way, a spell awaits its target or the copy is locked, a stale slot looked for again, nothing changed in combat, a click holding an item, a right click, Shift-drag, its key (taken from the next key pressed, a modifier alone not, Esc cancelling, not in combat, bound while the button shows and not in combat, removed, the module off), a gear plan's warning in its tooltip (no TiboHub, a TiboHub without `GearPlan`, a provider answering nil, an item planned and one not, not read in combat), turned off in combat; fast loot: every slot taken, the last first, once per loot window, the auto loot key switching it, turned off; the consumable cooldowns: the line of each group with its length in seconds, minutes and hours, none on an item that shares none, turned off and on with one registration; the undercut panel: made once the game's auction house loads, hidden with the Sell tab empty or another tab open, the three prices, a click writing the price and lighting its button, both cuts typed and saved (what cannot be read ignored, a cut bigger than the price setting none), whole silver where copper is not taken, the player's own auction only matched, a bait price skipped for one item, the vendor's warning, posting with the same click (off at first, not when a vendor pays more, not from a greyed out button), an item's other suffixes and bid-only auctions left out, turned off; the quest leftovers, against a small fake `TiboHub` (not the real one): one line and nothing else without TiboHub, with an older one, without quest data and without the game's quest flags, nothing read at load or while hidden, the four groups (a quest item no quest needs any more, a reward and a repeatable quest doubtful, a done quest's trade good vendors buy, one whose vendor price is not known and one with an auction price doubtful with a line saying so and asked through the game's dialog, a quest item vendors buy still a leftover, a drink vendors pay nothing for doubtful and asked through the dialog, and without prices a zero vendor price not enough, a row's tooltip against a stand-in `GameTooltip` (the game's for its slot, then why, every quest with level, role and state, a quest in the log giving it, the prices as read, the count; a stale slot, no `SetBagItem`, neither it nor `SetHyperlink`), a reagent and a tool of the character's profession left out (crafting data missing, loading or failing, or no `C_TradeSkillUI.GetRecipeRequirements` for the tools: as before; one known only at the click not deleted), quests not done for the class or not, a quest not in the data, an item that starts a quest with no delete, quest and odd items of no known use, and left out: a quest in the log, a vendor price, a Use effect, an auction price, a reward only, a weapon, data that fails), Delete next and a row's delete (one stack, a stale slot looked for again, nothing done with a locked slot, a busy cursor, a spell awaiting its target, another item picked up, or a quest taken again before any event), groups 2 and 4 through the game's dialog (the quest variant, its Yes and No, a rare's, this module's own where the game's is missing and its Yes refusing another item, the dialog not shown), the keep list and its row on the page, nothing deleted by events or time, turned off with `/tibo qol items` then opening its page, and one line where the quest data cannot list every quest or the hub cannot say; the quest types, against a fake `TiboHub` of its own: one line and nothing else without TiboHub, with an older one, without quest data and without the game's quest log, nothing read at load or while hidden, the seven groups in their order (a kept quest, a dungeon's and a raid's named, a tagged dungeon quest, leads to a dungeon and optional ones, class by kind and by mask, profession by kind and by skill, a chain with its next quest, one after an earlier quest, open world) and a quest that fits two in the first, the tags (elite, complete, event, PvP, upgrade reward), without dungeon data the game's tag alone and a quiet line, keep marked and unmarked (no Abandon on kept quests nor their group) and its row on the page, abandon one (asked first, naming it; only its accept abandons; the selection put back; the next log event's count), Abandon all (a complete quest left out and named, one kept before the accept untouched; with completion not known, nothing asked), nothing abandoned for a quest that left the log or changed group before the accept (the reason kept after the next log event), in combat, with a selection that does not take, `CanAbandonQuest` false, an abandon target read back as another quest (counted as not abandoned), or the window hidden (its dialog hidden too), select, set and abandon from one API family (`C_QuestLog`'s with the globals there but not called, the globals when `C_QuestLog`'s pair is incomplete), no read-back on the client (abandoned as before), a group longer than the dialog names (only the twelve named abandoned, one the game keeps counted as still in the log), the older `GetQuestLogTitle` and `SelectQuestLogEntry` calls with the global pair (`C_QuestLog`'s there but not called; `GetAbandonQuestName` naming another quest, nothing abandoned), a gear plan (a TiboHub without `GearPlan`, a provider answering nil, a reward planned for one quest: the row's tag and tip, Abandon's dialog naming whose, Abandon all leaving it out and naming it, one planned before the accept untouched), turned off with `/tibo qol quests` then opening its page; then the settings window: its list (General and the modules, their summaries and switches), selecting a row and its page, a module turned off and on from its row and from its page, the enemy nameplates line, the bar's Move button, the minimap button, the options page, the selection kept across a reload, and with made-up modules up to 17 in all the list scrolling, and a page too tall for it scrolling; the window's height (`resize`): 65% of a 1200-high screen and the base on 768, a grip drag to 800 (every module in view, taller pages, the size saved, the PvP alert's page scrolling less) and to 400 (6 rows, the selected one in view), a double click back to automatic; its width: every page and its settings cards and their rows 428 wide at the base, a grip drag to 900 (the list kept at 240, every page, hidden ones too, and its cards 608 wide, a page hidden during the drag shown after at that width), past the screen (kept within it) and under 720 (kept at 720), made again after a reload at the size saved and laid out at it, a double click back to 720; XP and gold: only the gold line at the top level, a login starting a session, no pace in the first minute, XP gained and a level gained counted once while `UnitLevel` lags, money counted only while looting, just after, or with a loot line before or after it (not from mail or a vendor, not long before the line, not money spent, not long after a `LOOT_READY` with no window closed after it), the pace an hour and the time to the level after an hour, a line switched off, the size, a reload keeping the session and counting from the money held then, a loading screen keeping it, Reset, a login starting over, turned off and on again from zero; in `esES`, the window in Spanish too; last, a reload (the kit and the addon loaded again, the kit's `ADDON_LOADED` first) with Español saved in `TiboKitDB` on an English client, English on a Spanish one: the window in the language chosen |
| `!TiboTips/` | `luajit tools/test.lua` | loads TiboKit, then its files in `.toc` order, against its own `TooltipDataProcessor` (three registration functions keeping what reaches them, and a dispatch the test calls) and a `debugstack` each case sets: the registrant named from a forward-slash and a backslash stack, its own folder skipped, a `Blizzard_` folder's callback reaching the game untouched (the same function), arguments and return values through both ways, an addon switched off (only its callbacks, returning nothing) and on again with nothing registered again, a switch saved from before read when a callback runs, a secret, non-string, failing or folderless stack named `?` and left untouched, an erroring callback still raising, a callback that is not a function left alone, no `TooltipDataProcessor`, a function missing, a field that refuses or does not take, the addons loaded before (none, sorted, `C_AddOns` missing or failing, TiboKit alone as the game loads it), malformed saved variables, the `probe` written at logout; the main window: its footer (the hint, what `off` and `on` changed, an unknown folder), the tabs with their counts, each tab's rows (titles without colour codes, icons or a square of the owner's colour, the line under the title), an all-types owner under every kind, Other's rows per kind, Game's own lines, with and without `Enum.TooltipDataType`; one kind switched off (by its row, read from the data's `type` for an all-types owner, line calls), an owner wholly off from before with one kind switched on, All on and `on` clearing both, malformed `offKinds`; stable colours; labels: off unless saved `true`, the check box, a label in the owner's colour only under what an addon added, never for line calls or an addon off, none and no error for a first argument that is not a tooltip or a failing, secret or refusing tooltip, return values and errors unchanged, the tooltip not counted with labels off; captures: none until the window shows and after it hides, the game's lines and each owner's block with colours, an off block, lines from no callback, secret and non-string text as placeholders, comparison tooltips left out, the link tooltip, the kind from the data, eight kept, the breakdown drawn, `<` and `>` walking them with the redraw throttled, saved at logout as plain data; `/tibotips report` and the usage after a wrong command in the kit's text window, Spanish, and a window that fails to build leaving the wrappers and the switch in place; hidden lines: labels, marks only on the owner's own lines (none read for an owner with none), the capture's flag, the window's check box per line, its counts and All on, and the engine (`Lines.lua`) on plain-table tooltips with named font strings and anchors: a line hidden in the middle, last and in a run, regions hanging from it faded, the busy flag, one more pass on the next frame, what `OnTooltipCleared` and `OnHide` put back, a line written to since, an unreadable anchor parking, failing calls; rules with a key, orders and tidying: rules read, set and kept from older saved data, the key rules listed, All on keeping keyed lines and the order, `ns.Arrange`, the tooltip counted only while a rule needs it, a keyed addon or kind still running its callback, the capture's `keyed`, `dropped` and `duplicate`, and the engine with keys (`MODIFIER_STATE_CHANGED`), the hint, the order (none when the first block starts at line 1), repeated and blank lines; the window's order: `ns.Reorder` and `ns.DropIndex`, a line and a block dragged and the next tooltip hung by the engine as `ns.Arrange` and the window order it, and the known mismatch after a first gated callback that added nothing or was skipped, as today's behaviour; a row behind a key (its badge, detail and the summary, a left click turning it off), a line's right-click menu (a key picked, Move up and Move down), Game's own lines' menu (always and never only), the options' check boxes, the report's key rules, orders and tidy options; colours unique for twelve owners and kept across a reload; the minimap button from the saved state, its click and right-click, `shown = false`, `/tibotips minimap`, and no `Minimap` or a failing `Kit.MinimapButton` leaving the wrappers and the window working; the window's size: laid out at the least size and a large one, a drag of the grip on both axes with every tab following, the least size kept and the size saved, made again at the size saved, and without one at 65% of the room on the screen; it fails if anything reaches the chat (`print`, `DEFAULT_CHAT_FRAME`). On the command line the folder is quoted (`tools/check.sh '!TiboTips'`): an interactive shell reads an unquoted `!` as history |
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
| `TiboKit/` look, widgets, window | every addon's `ui_smoke.lua`, and TiboRoleBind's, TiboQoL's and `!TiboTips`' `test.lua`; for `Window.lua`, TiboKit's `shell_test.lua` and `check_test.lua` too |
| `TiboKit/Theme.lua`, or any widget | TiboKit's `theme_test.lua`, and the classic runs through `themed.lua` (TiboCraftProfit's `ui_smoke.lua` and `ui_smoke.lua bare`, TiboGearRoute's and TiboHekiliPacks' `ui_smoke.lua`, TiboRoleBind's `test.lua ROGUE enUS`, TiboQoL's `test.lua`): a widget made in classic is drawn by its own branch, which no dark run reaches |
| `TiboHub/` | TiboHub's syntax and `tools/package.sh --check TiboHub`; TiboGearRoute's `adapters.lua`, `golden.lua`, `ui_smoke.lua` and `ui_smoke.lua few`, TiboCraftProfit's `golden.lua` and `ui_smoke.lua` (`bare` without Auctionator, AHledger and Journalator), TiboRoleBind's `test.lua` (with stand-ins for Hekili, Masque and LibCustomGlow). They run its surfaces through the real files; TiboQoL's `test.lua` runs fakes of the ones its quest leftovers read (`Items.QuestUses`, `QuestUsesComplete`, `TeachesSpell`, `Available`; `Quests.Rewarding`, `Get`, `RaceMask`, `MaskAllows`, `Available`, `Status`; `Prices.Ok`, `Price`), its quest types read (`Quests.Get`, `Sort`, `Followups`, `Available`, `Status`; `Dungeons.QuestIndex`, `Available`, `Status`; `Scores.Gain`; `GearPlan.Quest`) and its disenchant button reads (`GearPlan.Item`), so a change to those is checked against `TiboQoL/QuestItems.lua`, `TiboQoL/QuestTypes.lua`, `TiboQoL/Disenchant.lua` and those fakes by hand; which run reaches which surface, and what none reaches, is in [TiboHub/CLAUDE.md](../TiboHub/CLAUDE.md). A surface's function is a public API that addons outside this repository may call: grep every folder before changing one, and put a breaking change beside it under a new name |
| A Tibo addon's `Hub.lua` (TiboCraftProfit's for `TiboHub.CraftCost`, TiboGearRoute's for `.GearPlan`), or the data it answers from (`ns.CraftCost` in TiboCraftProfit's `Core.lua`, the kept routes of TiboGearRoute's `Others.lua`) | that addon's runs (TiboCraftProfit's `golden.lua`, TiboGearRoute's `ui_smoke.lua`); the readers' runs reach only a made-up provider or a fake (TiboGearRoute's `golden.lua`, TiboQoL's `test.lua`), so check its answers against `CraftCost` in `TiboGearRoute/Sources.lua`, `TiboQoL/QuestTypes.lua` and `TiboQoL/Disenchant.lua` by hand |
| `TiboKit/Commands.lua` | TiboKit's `commands_test.lua`, `shell_test.lua` and `check_test.lua` (it reads the events the kit registers under `pcall`), TiboHekiliPacks' `ui_smoke.lua` (it adds `/tibo hekili` as it loads), TiboQoL's `test.lua` (`/tibo qol`) and `rested_test.lua` (`/tibo rested`) |
| `TiboRoleBind/tools/preview.lua` | everything in the table above: it is the game mock of every folder's tools |
| `TiboRoleBind/ClassData/` (`first = ...`), `Record.lua`'s row format | `wow-fight-review`'s `node check.js`, and its parser |
| A `.toc`, or a file added, moved or removed in an addon | `tools/package.sh --check` for that addon: a file the `.toc` misses is not loaded by the game, nor packaged |
| A player text added or changed (an `L["..."]` key, or its Spanish) | `luajit tools/locale_check.lua <addon>`: the new text has its Spanish, and no entry is left for the old one; in TiboRoleBind, its `test.lua`; in TiboKit, its `theme_test.lua` too (French and German) |
| TiboGearRoute's, TiboCraftProfit's, TiboHekiliPacks' or TiboQoL's `Locale.lua` | that addon's runs in Spanish: TiboGearRoute's `ui_smoke.lua esES` and `ui_smoke.lua few esES`, TiboCraftProfit's `ui_smoke.lua esES`, TiboHekiliPacks' `ui_smoke.lua "$ADDONS" esES`, TiboQoL's `test.lua esES` (`locale_check.lua` reads the texts; these draw them) |

`preview.lua` is cut by the tools that load it, at lines to keep as they are (`TiboCraftProfit/tools/stubs.lua`
and `TiboKit/tools/methods_check.lua` cut at a third, `-- Stand-in for the game API`, the second to return the
`local METHODS` above it): the other folders' tools take what is above `-- TiboKit first` (the mock alone), and
TiboRoleBind's `test.lua` takes what is above `local L = ns.L` (the mock, then TiboKit, TiboHub and the whole
addon loaded in `.toc` order, its `UI/` included). TiboKit's, TiboHekiliPacks', TiboQoL's and `!TiboTips`' tools load the kit
without TiboHub, as none of them reads a real surface (TiboQoL's `test.lua` and `render.lua` put a small fake
`TiboHub` in for the quest leftovers and another for the quest types, and `test.lua` one for the disenchant button); TiboCraftProfit's, TiboGearRoute's and TiboRoleBind's (`render.lua`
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
- `!TiboTips/tools/test.lua`: its own `TooltipDataProcessor`, `debugstack`, `issecretvalue`, `C_AddOns` (with
  `GetAddOnMetadata`), `Enum.TooltipDataType` and tooltips as plain tables (`NumLines`, `AddLine`, `AddDoubleLine`;
  not the mock's widgets, whose list lacks the first and last), over the mock and TiboKit (no TiboHub);
  `tools/render.lua` the same, with made-up addons' registrations, titles and the lines they add, and named tooltips
  whose lines it reads through font strings in the globals, as the game's. Its dispatch does not model the game's order between all-types and per-type callbacks. For hidden lines
  `test.lua` adds stand-ins for `hooksecurefunc` and a queued `C_Timer.After`, and tooltips whose font strings keep
  their points, alpha and text as plain data: how the game lays out a tooltip is not modelled. For dragging it adds
  `GetCursorPosition`, `IsMouseButtonDown` and the breakdown's `GetTop` and `GetEffectiveScale` (the mock places
  nothing).
- `TiboQoL/tools/test.lua`: its own taxi API, `C_TaxiMap`, `C_Map`, `C_Traits`, `UnitOnTaxi` and a clock it moves,
  for the PvP alert units by token, `issecretvalue` (a value made secret), `IsInInstance`, `PlaySound` and
  `C_CVar`, and for the disenchant button `C_Container`'s bags, the cursor, `InCombatLockdown`, `IsShiftKeyDown`
  and whether Disenchant is known, for fast loot the loot window's slots, `LootSlot`, `IsModifiedClick` and
  the auto loot CVar, for the consumable cooldowns `TooltipDataProcessor`, for the undercut panel `AuctionHouseFrame`'s two sell frames and `C_AuctionHouse`'s search
  results, for XP and gold `UnitXP`, `UnitXPMax`, `UnitLevel` and `GetMoney`, and for the quest leftovers its own bags
  (counts, locked, quality), `PickupContainerItem`, `DeleteCursorItem`, `C_QuestLog`'s flags, the items' class,
  vendor price and Use effect, `UnitClass` and `UnitRace`, `StaticPopupDialogs` and `StaticPopup_Show`, `GameTooltip`'s
  lines, `C_TradeSkillUI.GetRecipeRequirements` with `Enum.RecipeRequirementType`, and a small fake `TiboHub` with crafting data, and for the quest types `C_QuestLog`'s log, tags, completion, selection and abandoning (and the older
  `GetNumQuestLogEntries`, `GetQuestLogTitle`, `SelectQuestLogEntry`, `GetQuestLogSelection`, `SetAbandonQuest` and
  `AbandonQuest`), `C_QuestLog.GetAbandonQuest` and `GetAbandonQuestName`, `GetNumQuestLogChoices` and
  `GetQuestLogChoiceInfo`, `StaticPopup_Hide` and another fake `TiboHub`, over the mock.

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
  show them in Spanish on a Spanish client, or with Español chosen on a Look card (Language).
- A step that passes settles the code comments it names: they then say "Seen in game" with the date.
- Nothing an addon says should be in the chat (the root `CLAUDE.md`). A step below that passes on a chat line of
  an addon's describes code written before that rule: when the code moves the line to a window, the step changes
  with it. A `/run ... print(...)` the player pastes is the player's own, and stays.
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

5. `/tibo`. Pass: the list has `check`, `hekili`, `qol`, `rested`, `scale` and `theme`. Report: what is missing.
6. `/tibo rested` (TiboQoL's, a window like any other of the kit's). Pass: the window fades in, in the middle of the screen, and looks as before, with a row of
   buttons 0 to 5 above the list, the Well Rested rank set by hand lit (0 when none), their label beside them and a
   tooltip on each. A click on another lights it and redraws the lines (a character not read yet changes its
   cap). Its X closes it; opened again, Esc closes it. Report: which way of closing failed, what a click did not
   change; a screenshot if it looks wrong.
7. `/tibo rested`, drag it near a corner, then paste this into the chat:

   ```
   /run local f=TiboQoLRestedFrame local p,r,q,x,y=f:GetPoint() print(f:GetNumPoints(),p,r==UIParent and "UIParent" or r and (r:GetName() or "?") or "nil",q,x,y)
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

    13b. The rested XP window resized by its grip (the grip itself is settled on TiboQoL's window, steps 45 to 52): `/tibo rested`, drag the grip in its
    bottom right corner wider and taller, let go. Pass: the lines take the width, as many show as the height
    holds, and the rest scroll. `/reload`, `/tibo rested`: it opens at the size you left. Double-click the grip: it
    goes back to its default width and as tall as its lines, and stays so after `/reload`. Report: what did not
    follow, the size after the reload.

    13c. The tours, on each window with one (`/tcp`, `/tgr`, `/trb`, `/tibo qol`, `/tibo hekili`, `/tibotips`): opened
    for the first time with this build, out of combat, a card shows in it shortly after. Pass: Next goes through every
    card, each beside the part it is about with a gold outline around that part, inside the window and over
    everything in it, no text cut; the window still works meanwhile; a card with "Try it" pulses its outline, says
    "Well done!" once you have, and goes on by itself, a drop-down list it asks for opening over the card; a
    `/reload` half way, and opening the window again: it goes on from the same card; a fight hides it, and it comes
    back after; Skip and Done end it for good; the Look card's Tour row (in `/tibo hekili`, the Tour button) shows it again. Report: a
    screenshot of a card out of place. Settles: the note in `TiboKit/Tour.lua` on `Place`.

### TiboCraftProfit

14. `/tcp`. Pass: it opens where you left it last time, whole on the screen; its X and Esc close it. Switch
    through the views View lists: the window's height, the line of controls and the list's top stay the same. The line
    fits its card, nothing over anything else, with "Known by my characters" and Gold to spend picked. Click Filters
    at its right end: the settings open on their Filters page and Filters turns gold. Turn on "Profitable only" and
    "Confident only" there: the list follows, Filters shows 2 in blue and Reset shows beside it. Click Filters: the
    settings close, the 2 stays, and pointing at Filters names both. Reset clears them and hides. With the page open,
    switch views: it shows each view's filters; on Flow it says there are none and Filters is greyed. Select a recipe:
    its figures are in two columns, none over another, and scroll with the text; the list's names are not cut. Show
    every column (Layout page, "Show everything"): no row runs under the scroll bar.
    Then, on a UI of 1366 by 768 (`/run print(UIParent:GetSize())` prints yours; skip a size you cannot set):
    `/run TiboKitDB.windows.TiboCraftProfitWindow=nil`, `/reload`, `/tcp`. Pass: from its default place, its left
    edge is on the screen. Report: a view that moves the list or pushes the window off the screen; a filter Reset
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
20. What the views draw, which the golden run computes but nobody has seen. The Disenchant (crafted) view lists crafts
    with what their materials sell for, its Enchanting column green where one of your characters can disenchant the
    item; point at that column's title: the tip explains the skill, BoP or BoE, and the green. With Journalator,
    the Flow view lists your sales. Point at a column's title, and at a drop-down list: a tip says what it means. On
    a character whose professions were never opened, the window says which step is missing. Report: a screenshot
    of a view that looks wrong; a title with no tip. On Flow, right-click Profit's title: it reads "Profit each" and
    a row that sold 4 shows a quarter of what it showed (with no sale of unknown cost), its tip saying a right-click
    shows it for all sold; again, back to "Profit"; `/reload`, `/tcp`: as it was left. Then the Legacy perks, on a
    character with Master Chef or Bartering and on one without: `/dump
    C_Traits.GetNodeInfo(C_Traits.GetConfigIDByTreeID(1187), 110289).activeRank` (Master Chef; 110286 Bartering),
    and `/tcp debug`'s line "Legacy perks read". Pass: both give the ranks the character has (0 without), and a
    Cooking recipe's details say "Master Chef <n>" with more than one made per craft. Report: the numbers. Settles:
    the note in `TiboCraftProfit/Core.lua` on the Legacy perks.
    Then the cooldowns, on a character with a transmute or Mooncloth: open that profession's window, then `/tcp`.
    The recipe's clock, and that of one made with its item (Delicate Arcanite Converter), is green when ready and
    red while not, and the tooltip's time left is the profession window's. Craft it: red at once, and still after
    opening the window again and after `/reload`. Report: `/tcp debug`'s "Cooldown:" lines, before and after.
    Settles: the note in `TiboCraftProfit/Known.lua` on `GetRecipeCooldown`.

    20b. Shopping list on two recipes: Auctionator has one list, "TiboCraftProfit", with the second one's materials. The
    top of the recipe's details says what it has, what to buy from vendors and what you hold; nothing in chat.
    Then `/tcp lists`. Pass: it asks first, says how many, and only the lists TiboCraftProfit made go ("Profit: ..."
    ones too), after a `/reload` as well. It can't be undone. Settles: deleting through Auctionator's own list
    manager, which is not its public API (`TiboHub/Providers/Auctionator.lua`).
    What to do's **Watch list**: Auctionator has "TiboCraftProfit: watch", each material with a maximum price, the one the
    details say. Search it. Pass: only those at or under it come out, and one that doesn't has its new price in `/tcp`
    all the same. Settles: the maximum price, in that same file, and the prices a search saves (`ns.MakeWatchList`).

    20c. Every TiboCraftProfit window resized by its grip (the grip itself is settled on TiboQoL's window, steps 45 to 52): the main window (`/tcp`), `/tcp path`,
    `/tcp changelog` and `/tcp debug`'s text. Drag each grip wider and taller, let go. Pass: the main window's list
    takes the width (the details beside it as wide as before, the name column wider) and shows more rows, on every
    view; it never goes narrower than its default width; the path's steps and the changelog's notes wrap at the new
    width; the debug text wraps and scrolls. `/reload` and open each again: the size you left. Double-click each
    grip: its default size, and after `/reload` too. Report: the window and the part that did not follow, a size
    not kept.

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
    22e. Through TiboHub, with TiboCraftProfit installed too and a route with a Craft step priced ("materials" on its
    row). Hover the item in the bags or a link: TiboCraftProfit's tooltip shows its craft cost. Pass: the step's
    materials price is that cost, to the copper; `/dump TiboHub.CraftCost.Provider("Recipe").key` says
    `TiboCraftProfit`. Then `/dump TiboHub.GearPlan.Item(<that item's ID>)`. Pass: a row with this character's name
    and the step's level. Report: both prices, and what the dump said. Settles: "Not tested in game" in
    `TiboCraftProfit/Hub.lua` and `TiboGearRoute/Hub.lua`.
    22f. `/tgr` resized by its grip (the grip itself is settled on TiboQoL's window, steps 45 to 52). Drag it wider and taller, with its settings docked:
    the list grows taller, its rows, the bar's lines and the status line wider, and the settings stay docked beside
    it, as tall. Then drag it as small as it goes and paste `/run print(TiboGearRouteFrame:GetSize())`. Pass: 544
    and 460; there, each chip's pop-up (the Dungeons one the widest) opens whole inside the window, and the status
    line ends before Buy and Undo veto. `/reload`, `/tgr`: the size you left. Double-click the grip: 580 by 642,
    and after `/reload` too. Report: the line printed, a pop-up or a text past the window's edge, what did not follow.
    22g. The auction house's tab (with Auctionator). Open the auction house. Pass: a "Route" tab at the end of its
    row; picked, its panel fills the window under the title, clear of the portrait and of the gold at the bottom, and
    another tab hides it. My route lists what `/tgr`'s Buy does, with the materials less what you hold. Best for gold
    says it is looking, then lists a slot a line; a click on one shows its offers at the right, and a click on an
    offer puts it in its place. With a budget typed, only what it buys is listed, all ticked, for no more than it, and the foot says what is left. Search opens Auctionator's Shopping tab with the results of what is ticked, an item
    "of the Bear" too. Scan starts Auctionator's scan, and the lists change a few seconds after it ends. Then, with
    the tab picked and the auction house still open, right-click a potion in the bags. Pass: it is used; "action
    blocked" is the library's taint: try the same from Auctionator's own tabs to tell. Report: a screenshot of each
    view, what overlaps, any error. Settles: "Not tested in game" in `TiboGearRoute/AuctionTab.lua`,
    `TiboHub/Providers/LibAHTab.lua` and `AuctionHouse.StartScan`.
    22h. A twink, on a character under 19. On the bar, the list that says "Level up": pick "Twink at 19". Pass: the list has
    one piece a slot (two rings, two trinkets, one of them your faction's Greater Insignia, "for PvP", with its rank and
    honor: compare them with what its vendor asks), none that asks for more than 19, what you wear already in the last group, "gives
    experience" on the quests' ones, and under most pieces an enchantment with its name, its icon and its materials' price; its
    tooltip is the spell's, or the kit's. On head and legs, an arcanum with its quest and the
    level it asks for (another character's to do, and to put on in a trade: does the game allow it?). Put one of them on the piece it is for: its line says "already on it". Buy lists gear,
    crafts, kits and enchantments, and Make list fills Auctionator's list with their materials. On a hunter (Marksmanship) at 19:
    Gloves, Leggings and Footpads of the Fang together, their tooltip saying 3 pieces of its item set, Crescent Staff and Screecher Belt, and without
    Fishing or Leatherworking the Lucky Fishing Hat and Trapper's Leather Armor, each saying what it needs; no `*` on the scores; and that three of those pieces worn do give 10 Intellect and 10 attack power. "Level up" brings the route back.
    At 19 the second trinket is the Minor Recombobulator, "needs Engineering (140)".
    Beside the goal, "Damage", "Balanced", "Stamina": on that hunter, Balanced puts Sentry Cloak and run speed on the boots where Damage has Glowing
    Lizardscale Cloak and +7 Agility; Stamina also puts the Arcanum of Constitution where the other two have the one of Agility. Its bow has the
    Sniper Scope, "put on by a level 40 character": have one put it on an item of level 19 or less in a trade, and see that a 19 can use it.
    The second ring is Signet of the Zhevra, "Open-world drop Swiftmane (rare elite), The Barrens"; the Dungeons chip's options have "Open-world drops", and
    without it that ring gives way to Legionnaire's Band. On an Alliance twink, Malignant Root, with Rethiel the Greenwarden and the Rotheap Innards'
    price: whether Rethiel (Wetlands) still gives it for them. On a druid or shaman, a relic. Settles: `EXCHANGED` in `TiboGearRoute/Sources.lua`.
    Click a line with a "+": its two alternatives open under it, their names, sources and numbers not cut or overlapping, a dungeon's drop
    with its percent (compare one with the game's or a site's). Use on one: the line says "your pick", the set is worked out again, and Use on "the set's first pick"
    brings the first one back; it is kept after a `/reload`. The same on an enchantment's line.
    Report: a screenshot, a line with no name or icon, and an enchantment the game doesn't let you put on that piece. Settles:
    "Not tested in game" in `TiboGearRoute/Enchants.lua`, `TiboGearRoute/Twink.lua` and `Scores.EnchantScore` in `TiboHub/Scores.lua`. And at a dungeon's
    door, under the level Dungeon Journal gives (Shadowfang Keep from 11, Blackfathom Deeps from 15): whether it lets you in, and
    the level its message asks for if not; for the new ones (Ruins of Lordaeron, Hall of Thanes) too. Settles: `ENTRY` in
    `TiboGearRoute/Sources.lua`.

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
    - The same Look card, Language: its drop-down shows "Automatic". Click it: a list of Automatic, English and
      Español opens under it, whole, at the window's size and over the window (not cut by the page or the side
      panel), Automatic marked in gold. Pick the language the game is not in ("Español" on an English client,
      "English" on a Spanish one): the drop-down shows it, and the game's dialog says `Tibo addons show the new
      language after the interface reloads.`; "Later" closes it and every text stays as it was. Pick
      "Automatic": nothing asks. Pick the other language again, then "Reload now": after the reload, the kit's
      texts (the Look card's title and rows, `/tibo`'s list) are in that language, the drop-down showing it.
      "Automatic" and `/reload`: the game's language again. Then, with the other language chosen and reloaded again, open `/tcp`, `/tgr`, `/tibo qol`,
      `/tibo hekili` and `/tibotips`: each is in that language too (names the game gives, of items, professions or
      skills, stay in the game's), and `/trb check`'s `client` line says `texts <code> (chosen: <code>)`.

    Report: which one, and what failed; a garbled or cut line of `/trb help`; for the theme and the language, the
    dialog missing or asking when it should not, and "Reload now" doing nothing or the game saying an addon was
    blocked; for the language, its list cut or out of place, a text of the kit or of another Tibo addon left in the game's language after the
    reload. Settles: the "Not tested in game" in `TiboKit/OptionsPage.lua`, and, in `TiboKit/Window.lua`, the
    dialog and its reload (`AskReload`) and, above `Kit.Language`, that the game has read `TiboKitDB` when a
    dependent's `Locale.lua` runs.

    23b. `/trb`, the welcome panel (`/trb welcome`) and `/trb check` resized by their grips (the grip itself is settled on TiboQoL's window, steps 45 to 52).
    Drag `/trb` wider and taller. Pass: the inspector beside the drawing, the palette, the Roles tab's card and the
    Share tab's cards widen; on Visuals and General the settings cards share the width in two columns, the right
    one moved over, and the help panel (and General's keybinds card) reach the window's right side, lined up with
    the cards above; taller, those help panels reach the bottom. It never goes under its default size. The welcome
    panel's texts wrap at its width; `/trb check`'s text wraps and scrolls, and that window can be made smaller
    too. `/reload` and open each again: the size you left. Double-click each grip: its default size, and after
    `/reload` too. Then, with `/trb` open, enter combat (attack something): the status bar's line stops before the
    red "In combat: key changes apply when combat ends."; close the window and open it again still in combat, then
    click the grip once: the line still stops before it. Report: a part that kept its old width, a right edge out
    of line, the status line under the notice.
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

    27b. `/tibo hekili` resized by its grip (the grip itself is settled on TiboQoL's window, steps 45 to 52). Drag it wider and taller. Pass: the cards, their
    lines and their buttons take the width, the list the height. As small as it goes (400 by 300): every row of
    answer buttons stays inside its card. `/reload`, `/tibo hekili`: the size you left. Double-click the grip: 640
    by 480, and after `/reload` too. Report: a card or button that did not follow, a size not kept.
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
    bar, PvP alert, Disenchant button, Fast loot, Consumable cooldowns, XP and gold, Undercut, Quest leftovers and Quest types, each with a line under its name and an on/off switch; General is selected (a gold bar on its
    left) and its page on the right shows the "Minimap button" switch and the Look card. Click PvP alert: its row
    turns gold and its page shows its description, a switch at the top and its settings. Close and open the window,
    then `/reload` and open it: PvP alert is still the one shown. The mouse wheel over the list does nothing with
    eight modules (no scroll bar). Its X and Esc close it. A gear button is on the minimap's edge; pointing at it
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
    screen and a grip in its bottom right corner, its width is 720 until that grip makes it wider. At
    `/tibo scale 100`, double-click the grip if it was resized, then `/tibo qol` and
    `/run print(UIParent:GetHeight(), TiboQoLFrame:GetSize())`. Pass: the window's width is 720 and its height 65%
    of the first number, but never under 540 nor over 900 (on this machine's 1200: 780); the list and the page reach
    down to the window's bottom. In its bottom right corner, a triangle of dots (classic: the game's grabber);
    pointing at it shows "Drag: resize" and "Double-click: default size". Report: the line printed.
46. The anchor while it is resized. Paste

    ```
    /run TiboQoLFrame:HookScript("OnSizeChanged", function(f) local p,r,q,x,y=f:GetPoint() print(f:GetNumPoints(),p,r==UIParent,q,x,y,f:GetSize()) end)
    ```

    then drag the grip straight down a little and let go, then right a little and let go. Pass: each line printed
    reads `1 TOPLEFT true BOTTOMLEFT`, two numbers that stay the same on every line, then the width and height: 720
    and a height that changes on the first drag, a width that changes on the second; the window's top left corner
    does not move, as it grows taller the list and the PvP alert's page grow with it (its scroll bar goes when all
    of it fits), and as it grows wider the list keeps its width while the page and its settings card widen, each
    setting's control staying at the card's right end and its name not cut, and the page's description taking
    fewer lines with its card moved up under it (no gap, no overlap). Then select another module: its page is as
    wide. Report: the first and the last line, and any page or card that kept its old width. `/reload`
    afterwards takes the hook away. Settles: the notes in `TiboKit/Window.lua` on the anchor `StartSizing` leaves
    (`StartResize`, `StopResize`), and in `TiboQoL/UI.lua` on a description measured at its new width (`FitPage`).
47. The size kept. Drag the grip to make the window shorter and wider, `/reload`, `/tibo qol`. Pass: it opens at
    the size you left, its pages as wide as before the reload, and
    `/run print(TiboKitDB.sizes.TiboQoLFrame[1], TiboKitDB.sizes.TiboQoLFrame[2])` prints it. A single click on the
    grip changes nothing. With 2 modules the list never scrolls; at its shortest the page scrolls further. Report:
    the size printed, and any change a click made.
48. The bounds at another scale. `/tibo scale 70`, then drag the grip as far down and right as it goes, let go, and
    paste

    ```
    /run print(TiboQoLFrame:GetWidth(), TiboQoLFrame:GetHeight(), TiboQoLFrame:GetScale(), TiboQoLFrame:GetResizeBounds())
    ```

    then as far up and left as it goes, and paste it again. Then the same at `/tibo scale 150`, down and right. Pass: the height
    stops at 900, or earlier where the screen ends (at 150%: (the UI's height - 40) / 1.5), and at 400; the width
    stops where the screen ends (at 150%: (the UI's width - 40) / 1.5), and at 720; the scale printed is 0.7, then
    1.5, both times; the window does not change scale while the grip is held. Report: the four lines.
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
51. Double-click the grip. Pass: the window goes back to the size of step 45 (720 wide), and stays there after `/reload`;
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
    58b. Consumable cooldowns: point at a potion in the bags. Pass: a grey line "Shared cooldown: 2 min (potions)", once,
    and no other line of the tooltip saying the same. The same on a healthstone or a mana gem (2 min) and a bomb
    (1 min), and on an item link in the chat; none on food or an elixir. Turned off on its page: the line is gone.
    Report: what the game's own lines say of a cooldown, on Thistle Tea too (its own 5 minutes). Settles: the notes
    in `TiboQoL/Cooldowns.lua` on what the game's tooltip shows.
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
    59b. Rested XP, the first time after it moved from TiboKit: `/reload`, `/tibo rested`. Pass: every character that
    was listed before is there, with its rank, and the window opens where it was. On its page (`/tibo qol`): the
    slider and the window's buttons move together; the switch off closes the window and `/tibo rested` opens the page
    instead; on again, every character is still there. Report: any character missing.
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
63. Quest leftovers, with TiboHub and QuestieDB enabled and a few old quest items in the bags: `/tibo qol items`.
    Pass: a window "Quest leftovers" opens with its groups, each item with the quests behind it (point at a row for
    all of them); an item of a quest in your log is not listed. The first opening of a session may pause while the
    quests are indexed. Report: how long that pause was, a screenshot, and any item in a group it does not belong
    to (its name and quest). Settles: the cost note in `TiboHub/Items.lua`'s header, and the quest calls in
    `TiboQoL/QuestItems.lua` (`C_QuestLog.IsQuestFlaggedCompleted`, `IsOnQuest`, `C_Item.GetItemInfoInstant`,
    `GetItemSpell`).
64. Quest leftovers, a row's tooltip: point at an item in each group. Pass: the game's own tooltip for that item
    (as in the bags), then a blank line, one gold sentence on why it is in its group, "Quests that use it:" with
    one line per quest (its level when known, what the item is to it, and done, not done or can be repeated), every
    one of them however many, "Quests that give it:" when a quest rewards it, then the vendor price, the auction
    price ("not known" without one) and how many you carry. Report: a screenshot of one, and any item whose vendor
    price reads 0 when a vendor would pay for it (Sweet Nectar, Briny Seafood Stew, Flint and Tinder). Settles: the
    tooltip note in `TiboQoL/QuestItems.lua`'s header and `SetBagItem` on the mock's list.
65. Quest leftovers on a character with a crafting profession and SkillUp Forever enabled, the profession window
    closed: carry a reagent of one of its recipes that an old quest also asked for, and a tool of it (an engineer's
    Gyromatic Micro-Adjustor). Pass: neither is listed. Then the same with the profession window open. On a rogue,
    Thieves' Tools: report whether it is listed and in which group (expected: Doubtful, Keep hides it). Report:
    whether the tool was listed with the window closed but not open. Settles: `C_TradeSkillUI.GetRecipeRequirements`
    in `TiboQoL/QuestItems.lua` (`RecipeTools`).
66. With TiboHub turned off in the addon list, `/reload`, `/tibo qol items`. Pass: one red line says TiboHub is
    missing, nothing else in the window, and the other modules work as before. Turn TiboHub back on.
67. Leftovers: "Delete next" on an item you do not need. Pass: one stack is destroyed at once, with no dialog and no
    "action blocked" message, and the list follows. Every item listed in Leftovers is a quest item with no auction
    price; an ordinary item a done quest once asked for (meat, cloth, bars, a potion, food or drink, a tool) is in
    Doubtful instead, its row saying it may be sold or used. Report any ordinary item in Leftovers. Pick up any item, then click "Delete next" again: nothing
    happens and the bottom line says to put it down first. Report: what was destroyed, and any error. Settles: the
    delete notes in `TiboQoL/QuestItems.lua`'s header (`PickupContainerItem`, `GetCursorInfo`, `DeleteCursorItem`).
68. Doubtful or No known use: a row's Delete. Pass: the item goes onto the cursor and the game's own dialog asks to
    destroy it, naming it (for a rare or better, the one where DELETE is typed); No puts it back in the bags, Yes
    destroys it. Report: the dialog's text, and whether it was the game's or a "Delete ...? This cannot be undone."
    one (this module's own, when the game lacks the dialog it picked). Settles: the dialog choice in the header.
69. Keep on a row: the item leaves the list. Its page's "Items kept" button says "Forget 1"; click it and open the
    window again: the item is back.
70. Quest leftovers with an older QuestieDB (one before 1.1.15), if one is at hand: `/tibo qol items`. Pass: one red
    line says the quest data cannot list every quest, nothing else. Settles: `Items.QuestUsesComplete` in
    `TiboHub/Providers/QuestieDB.lua`.
71. Quest types, with TiboHub, QuestieDB and Dungeon Journal enabled and a log of several kinds of quests:
    `/tibo qol quests`. Pass: a window "Quest types" lists every quest of the log once, in its groups; a dungeon's
    quest names its dungeon, a step toward one names the dungeon's quest; elite and complete quests say so on their
    row. Collapse a header in the game's quest log, then progress a quest so the window draws again: note whether the
    collapsed header's quests stay listed. Report: a screenshot, any quest in a group it does not belong to (its name and
    why), whether collapsed quests are listed, and any stutter while the window is open and quests progress (each log
    update sorts the log again and scores every reward). Settles: the log and tag calls in `TiboQoL/QuestTypes.lua`'s header
    (`C_QuestLog.GetNumQuestLogEntries`, `GetInfo`, `GetQuestTagInfo`, `IsComplete`) and its note on collapsed headers.
72. A quest whose reward you would wear (Forever Leveling BiS shows its green arrow in the quest log): its row says
    "upgrade reward". Report: any row with the tag whose rewards show no arrow, or the other way. Settles:
    `GetNumQuestLogChoices` and `GetQuestLogChoiceInfo` by quest ID in the header.
73. Keep on a row: the quest moves to Keep for later, with no Abandon; its group has no "Abandon all". The page's
    "Quests kept" says "Forget 1". Uncheck it: the quest goes back to its group.
74. With a quest you do not need, its row's Abandon. Pass: the game's dialog box names it ("[level] name") and
    nothing happens until Abandon is clicked there; then the quest leaves the log with no "action blocked" message,
    the status line says "Abandoned 1." and, after the log updates, "Abandoned 1: 0 still in your log". Open the game's
    quest log after: the quest selected before is still selected. Report: any error, and what the log selection was.
    Report too: whether `/dump C_QuestLog.GetAbandonQuest, GetAbandonQuestName, C_QuestLog.SetAbandonQuest,
    SetAbandonQuest` shows each as a function or nil; and if the status says "Abandoned 0 of 1", select the quest in
    the game's log, then `/run SetAbandonQuest() print(GetAbandonQuestName())` (or `C_QuestLog.SetAbandonQuest()`
    and `C_QuestLog.GetAbandonQuest()`; neither abandons anything), and report what it printed beside the quest's
    title in the log. Settles: the abandon path in the header (`SetSelectedQuest`, `GetSelectedQuest`,
    `CanAbandonQuest`, `SetAbandonQuest`, the target read back, `AbandonQuest`, the family).
75. With two or three quests you do not need in one group (a complete one among them if possible), "Abandon all".
    Pass: the dialog names each, and the complete one as left out; after Abandon all the named go, the complete one
    stays, and the count after the log updates is 0 still in your log. Report: how many went and how many the status
    says are still in the log. Settles: several abandons in one click, in the header.
76. Open a confirmation, then enter combat (attack something) and click Abandon in the dialog. Pass: nothing is
    abandoned and the status line says so.

    76b. The quest leftovers (`/tibo qol items`) and quest types (`/tibo qol quests`) windows resized by their grips
    (as steps 45 to 52). Drag each wider and taller. Pass: the list, its cards, notes and rows take the width, the
    list the height, with nothing read again (no delay, the same rows). As small as each goes: 420 by 320 and 440
    by 320, the rows' buttons inside them. `/reload` and open each: the size you left. Double-click each grip: 560
    by 560 and 600 by 580, and after `/reload` too. Report: what did not follow, a size not kept.

### !TiboTips

77. `/tibotips` and `/tibotips report` resized by their grips (the grip itself is settled on TiboQoL's window, steps 45 to 52). With nothing
    saved (double-click the grip first), `/tibotips` opens at 65% of the screen on both axes, never under 860 by
    560. Drag it wider and taller: every tab's rows and the last tooltip's breakdown take the size; as small as it
    goes, 860 by 520. `/reload`, `/tibotips`: the size you left. Double-click the grip: 65% of the screen again,
    and after `/reload` too. `/tibotips report`: its text wraps at the width and scrolls in the height; `/reload`
    keeps its size, a double click gives its default back. Report: what did not follow, a size not kept.
