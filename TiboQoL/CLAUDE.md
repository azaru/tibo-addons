# TiboQoL

Small quality-of-life modules under one settings window (`/tibo qol`, the minimap button, the game's options): the
flight bar, the PvP alert, the disenchant button, fast loot, the consumable cooldowns, XP and gold, rested XP, the undercut panel, the quest leftovers and the
quest types. The repository's rules and map are in
[../CLAUDE.md](../CLAUDE.md); the look in [../docs/style-ui.md](../docs/style-ui.md). Depends on TiboKit only
(`## Dependencies`); TiboHub is optional (`## OptionalDeps`) and read by three modules: the quest leftovers
(`QuestItems.lua`) and the quest types (`QuestTypes.lua`), each of which looks the global `TiboHub` up only while its
window shows and, without it or its quest data, says so in its window and does nothing else; and the disenchant button
(`Disenchant.lua`), which reads only `GearPlan.Item` on each refresh while it shows and, without it or an answer, says
nothing. Each keeps its own `Call` (or `Ask`) and its messages; what the hub can't give of the features a window needs is
`ns.HubLacks` (`Core.lua`), and who would give it `ns.HubName`. No
other module reads another addon.

- `TiboQoL.toc` is the load order; each file's header says what it holds and the saved keys it owns.
- `Locale.lua`: English as written in the code, Spanish on top (as TiboHekiliPacks').
- `Core.lua`: the module list (`ns.modules`, `ns.AddModule`), the module interface (its header), the saved settings
  (`TiboQoLDB`: `modules[key]`, `minimap` and the window's `selected`; `TiboQoLCharDB` per character), turning a
  module on and off (`ns.SetEnabled`), and the minimap button.
- `FlightData.lua`: data only, copied from OpenMap's flight table (MIT, `NOTICE`); regenerate it from OpenMap's
  rather than editing it by hand, and keep its header's counts true.
- `FlightBar.lua`: the flight bar module. The `TakeTaxiNode` hook arms a flight; a hidden watcher frame, shown only
  while armed or flying, polls `UnitOnTaxi` in its OnUpdate (a hidden frame gets no OnUpdate, and the offline mock
  runs `C_Timer.After` at once, so no timer loop). The bar's place is in its settings, not the kit's: the kit keeps
  places only for its windows.
- `PvPAlert.lua`: the PvP alert module. Enemy players are seen only by nameplates, target, mouseover and focus:
  this client gives addons no combat log. A unit's answers may be secret values (`issecretvalue`): never compare one
  or key on it; a secret filter answer means no alert; a secret name is only passed to `SetText`, never joined
  or measured, so a big message's line is three texts side by side, the name between. Off inside instances. The
  enemies seen are kept for the session, not saved: remembered for the repeat time and listed for the list's
  time, apart (`Expire`, `Listed`); the list's place, and the big messages' place and size, are in its settings
  (the messages' place in the screen's units, so it holds at any size).
- `Disenchant.lua`: the disenchant button module. A `SecureActionButtonTemplate` button running a macro (`/cast`
  the spell by its localized name, `/use` the bag and slot of the first copy): only a secure click may cast, and a
  bag and slot never take a worn copy, as `/use item:<id>` could. Its attributes, place and shown state change out
  of combat only (what comes up in combat waits for `PLAYER_REGEN_ENABLED`), and the macro carries `[nocombat]`
  since its slot may be stale then. PreClick runs before the macro: a click holding an item only chooses it (the
  macro cleared for that click), a slot no longer holding the item is looked for again, and a click when the
  `/cast` would be refused runs nothing, since the `/use` alone would equip or use the copy: `Busy` lists the
  causes known (a cast under way, a spell awaiting its target, mounted, on a taxi, dead, the spell not usable or
  cooling down, the copy locked), not every one the game has. The item chosen is per
  character (`TiboQoLCharDB.disenchant`). Shown only while the character knows Disenchant (13262). Its key, set on
  its page (a full-screen frame takes the next key while waiting, `UI.lua`'s `ns.Redraw` redrawing the row), is an
  override binding clicking the button, owned by the module's event frame: made in `Refresh` while the button shows,
  cleared otherwise, so out of combat as the rest. When `TiboHub.GearPlan.Item` has a character wear the item chosen,
  the tooltip's first lines say who and from which level, in `C_EMPTY`, built in `Refresh` (so out of combat); the
  click is not blocked (`Busy` is for what the game would refuse).
- `FastLoot.lua`: the fast loot module. On `LOOT_READY`, once per loot window (again after `LOOT_CLOSED`: the
  event may come twice), with the game's auto loot on (its CVar, switched by the `AUTOLOOTTOGGLE` modified click),
  `LootSlot` on every slot from the last. Anything the game asks then is left to it. No settings but its switch.
- `Cooldowns.lua`: the consumable cooldowns module, a line in an item's tooltip (`TooltipDataProcessor`) with the
  cooldown its use puts on its whole group; never the item's own, which is left to the game. The items and lengths
  are `CooldownData.lua`'s, generated: after a client build, `python3 tools/build_cooldowns.py --build <build>` (it
  reads the DB2 tables through TiboCraftProfit's `tools/db2.py`; a group is a `SpellCategory`), never by hand.
- `XPGold.lua`: the XP and gold module, a small window always up while it is on (its place and size in its
  settings, the place in the screen's units as the PvP alert's messages). The session is per character
  (`TiboQoLCharDB.xpGold`): restored at load, started over on `PLAYER_ENTERING_WORLD`'s `isInitialLogin`, by
  Reset, and when the module is turned on (off clears it). XP is counted from the last reading, a level gained
  seen by the XP falling or the level rising, whichever comes first (`UnitLevel` may lag). Gold is an allow-list,
  not a block-list: a money rise counts only while a loot window is open, `GRACE` seconds after it closes or
  after a `CHAT_MSG_MONEY` (whose text is never read: it may be secret), a rise before that line kept as
  `pending`; every reading moves the baseline, so what was not counted never is later. The pace an hour is the
  session's average, shown after `STEADY` seconds.
- `Rested.lua`: the rested XP module, a `Kit.Shell` window of its own (`/tibo qol rested`, `/tibo rested [0-5]`, the Open
  row on its page) with a line per character of this realm and faction. Its readings are account-wide and kept with
  the module off (`TiboQoLDB.modules.rested.characters`, by realm and faction): the only copy of what each alt had,
  so never cleared. They were TiboKit's (`TiboKitDB.characters`, `wellRested`) and are taken from there the first
  time it runs (`Adopt`). `/tibo rested` is the short way in, from when it was the kit's. The rank
  assumed for characters not read is set by the window's buttons, the page's slider and the command, all through
  `SetRank`.
- `Undercut.lua`: the undercut module, a panel at the right of the game's auction house while an item is in its Sell
  tab (not Auctionator's Selling tab, which has its own undercut in Auctionator's options). `Blizzard_AuctionHouseUI`
  loads on demand, so `Attach` waits for its `ADDON_LOADED`, then builds the panel and hooks the two sell frames
  once (inert with the module off, but for `KnownDeposit`, which makes a deposit the game does not give 0: its own
  window fails on the nil). A click on a price writes it in the game's window
  (`PriceInput:SetAmount`) and, with `post` on (off at first), runs that window's own `PostItem`, unless a vendor
  pays more: posting needs a click of the player's behind it, so never post from an event or a timer. What is read of those frames is from Blizzard's
  source for this client (its header says where). An item is compared by item level and random suffix, as
  Auctionator does, not as the game's own frame does (which lumps a green's suffixes together);
  the item key carries the suffix (seen in game), and the panel names it, since the game's list does not. Results are
  read only once the search for the item just put in is answered (`fresh`, set by its event), never on `SetItem`: what
  the game holds then is an older search's. An item not loaded yet (`Loaded`) may have its search ignored and fails to
  post, so it is put in the frame again once it is. Its two cuts are
  typed in the panel, so its page has no `Rows`.
  What no vendor buys though the game prices it is `NoVendorData.lua`'s, generated after a client build with
  `python3 tools/build_no_vendor.py --build <build>`, as `CooldownData.lua`.
- `QuestItems.lua`: the quest leftovers module, a `Kit.Shell` window of its own (`/tibo qol items`, the module's
  `command`, or the Open row on its page) listing the items of bags 0 to 4 in four groups (its header has each
  rule): leftovers, doubtful, starts a quest, no known use. Leftovers, the one group deleted with no dialog, also
  asks the item itself: game class Quest, and no auction price where prices can be read (never a vendor price:
  an item vendors seem to pay nothing for may still be food, drink or a tool); an item whose quests are done but that fails this goes to
  doubtful, saying so. A reagent or a tool of a recipe of the character's crafting professions is not listed:
  `Crafting.Professions`, `Recipes` and `Recipe` for the reagents (SkillUp keeps its tool table private), the game's
  `C_TradeSkillUI.GetRecipeRequirements` for the tools, by name, as SkillUp reads them; without that data items are
  listed as before. A class spell's tool (Thieves' Tools) is in no surface or known game call: Keep is its answer. A row's tooltip is the game's
  own for its bag slot (`SetBagItem`, else `SetHyperlink`, else the name), then lines built in the refresh: why,
  every quest that uses it (level, role, state), the quests that give it, the prices as read, the count. Read from
  `TiboHub.Items.QuestUses`, `Quests.Rewarding`, `Get`, `RaceMask`, `MaskAllows`, `Items.TeachesSpell`,
  `Prices.Price` and `Crafting.Professions`, `Recipes` and `Recipe`, and the game's quest flags and recipe
  requirements; any answer that cannot be read keeps the item out, never in (but the crafts': out only when known,
  and checked again before a delete). It reads and refreshes (on bag and quest events) only while
  its window shows: `QuestUses` walks every quest on its first call of a session. Deleting is in the click's own
  handler only, never an event or a timer, each step checked before `DeleteCursorItem` (the header lists them);
  groups 2 and 4 go through the game's delete dialog, picked as Blizzard's `DELETE_ITEM_CONFIRM` handler picks it,
  else a dialog of its own. The keep list is per character (`TiboQoLCharDB.questItemsKeep`). It runs only on a quest
  index that knows every quest (`Items.QuestUsesComplete` true), else says so. Its size is the kit's (`resize`:
  560 by 560 until the player drags the grip, from 420 by 320 up to the screen): `Layout` sets the list's,
  cards', notes' and rows' widths and the list's height from it, then draws the last refresh again (`Draw`, never
  `Refresh`: no reading on a resize).
- `QuestTypes.lua`: the quest types module, a `Kit.Shell` window of its own (`/tibo qol quests`, or the Open row on its
  page) listing the quests of the log, each in one of seven groups, the first whose rule it meets (its header has
  each): keep for later, dungeon and raid, leads to a dungeon, class, profession, chain, open world; with tags
  (elite, PvP, event, complete, upgrade reward, gear planned for) that never move a quest. Read from
  `TiboHub.Quests.Get`, `Sort` and `Followups`, `Dungeons.QuestIndex` (without dungeon data, the game's quest tag
  alone and a quiet line), `Scores.Gain` on the rewards the game gives for a log quest, `GearPlan.Quest` (who wears
  which reward, from which level: the tag and the row's tooltip; nil or missing, no tag), and the game's quest log
  and tags; only while its window shows (`Followups` walks every quest on its first call). Abandoning is in the game's
  dialog's accept only, never an event or a timer: the dialog names every quest it abandons (at most `NAMED`; "Abandon
  all" leaves complete quests and quests in a gear plan out and names them; a row's Abandon on a quest in a gear plan
  says for whom), and the accept checks each again (in the log, in that group, not kept, for "Abandon all" not
  complete nor in a gear plan, not in combat,
  `CanAbandonQuest`, the selection read back) before `SetAbandonQuest`, then reads the target back
  (`C_QuestLog.GetAbandonQuest`'s ID, else `GetAbandonQuestName`'s title; a quest whose target is another is skipped,
  and with neither on the client it goes on the selection alone) before `AbandonQuest`. Select, set and abandon come
  from one API family (`Family`: `C_QuestLog`'s when it selects, else the globals), never one of each. Kept quests
  have no Abandon. The keep marks are per character (`TiboQoLCharDB.questTypesKeep`). Its size is the kit's as
  the quest leftovers' (600 by 580 until dragged, from 440 by 320 up to the screen), laid out the same way.
- `UI.lua`: the settings window, list and page, built from `ns.modules`, whose size does not follow the number of
  modules: as tall as the kit makes it (`resize`: 65% of the screen's height, never under 540 unless the screen is
  short; the player drags its grip between 400 and 900) and 720 wide until the player drags it wider, as far as
  the screen allows (`maxWidth` 4000; both kept in `TiboKitDB.sizes`). `Layout` lays the list and pages out from
  that size, on the kit's `onResize`: the list's card and each page as tall as the window allows (a page 10 less,
  its scroll bar clear of the grip), as many module rows as fit, made the first time they are needed, the selected
  one kept in view; the list 240 wide whatever the width, every page (hidden ones too, so one first shown after a
  resize is laid out) 428 plus what is past 720 (`FitPage`: its description wrapped at that width, its cards
  `card:SetCardWidth` to it and stacked again under the description, its scrolling range fitted). Never narrower
  than 720, where a label beside a 190-wide control has some 200 pixels (narrower not tried). On the left a `Kit.ListRow` list: General fixed at the top, then the
  modules, each row its title, its `summary` (else its description, cut) and its switch; their rows scroll with a
  `Kit.ListScrollBar` and the mouse wheel, only the rows in view made. On the right the selected entry's page, its
  own `Kit.Scroll`: title, description, a module's switch again, then its `Rows` in a settings card (General: the
  minimap button and the kit's Look card). Every page is built with the window, the selected one shown; the
  selection is saved in `TiboQoLDB.selected`. `/tibo qol <word>` runs the module whose `command` is that word, or,
  with that module off, says so in chat and opens its page.

## Adding a module

A new file that builds a module table as `Core.lua`'s header describes and calls `ns.AddModule(module)`, listed in
`TiboQoL.toc` after `Core.lua` and before `UI.lua`; its texts in `Locale.lua` (its `title`, `summary`, a short
line for the list, and `description`). Nothing else changes: the window builds its row and its page from the
list. Off means off: `Disable` unregisters its events, hides its frames and leaves any hook it cannot remove inert
behind a flag. Its saved keys go in its header. A case in `tools/test.lua`, and a
picture in `tools/render.lua` if it draws something.

## Checks

From `TiboQoL/` (details in [../docs/checking.md](../docs/checking.md)):

```bash
luajit tools/test.lua
luajit tools/test.lua esES
luajit tools/rested_test.lua
luajit ../TiboKit/tools/themed.lua classic tools/test.lua
```

`test.lua` runs the flight bar against its own stand-ins for the taxi API, `C_Traits` and the clock, the PvP alert
against stand-ins for the units by token (a value can be made secret), `IsInInstance`, `PlaySound` and `C_CVar`, then
the settings window (its list, selecting a row, a module turned off and on from its row and its page, the selection kept
across a reload, and with made-up modules up to 17 in all the list scrolling, a page too tall for it scrolling, and the
window's height: 65% of a tall screen and the base on a short one, a drag of its grip to 800 and to 400 with the rows in
view, the selected one and the pages following, the size saved, and a double click back to automatic; its width: at
the base, a drag to 900, past the screen and under 720 with the list kept at 240 and every page, its description and
its cards and their rows following, a page hidden during the drag shown after it at the new width, made again after a
reload at the size saved and laid out at it, and a double click back to 720) and the minimap
button; the disenchant button against stand-ins for the bags, the cursor, combat and the spellbook (hidden until
Disenchant is known, a drop choosing the item, the macro each click runs, the next copy, a stale slot looked for again,
no macro while busy, nothing changed in combat, a click holding an item, a right click, Shift-drag, its key taken from
the next key pressed and bound while it shows, a gear plan's warning in its tooltip (no TiboHub, one without
`GearPlan`, no provider, the item planned for two characters with the click still running, an item nobody plans, not
read in combat), turned off in combat); fast loot against stand-ins for the loot window,
the auto loot CVar and its key (every slot, once per window, the key, off); the consumable cooldowns against a stand-in
`TooltipDataProcessor` (each group's line, an item with none, off and on, registered once); the undercut panel against stand-ins for the
game's two sell frames and its search results; the quest leftovers against stand-ins for the bags, the cursor,
`C_QuestLog`'s flags, the items' class, price and Use effect, the game's delete dialogs, tooltip and recipe
requirements, and a small
fake `TiboHub` with crafting data (not the real one: a change to the surfaces it reads is checked against this fake by hand; its `Has` and `Source` are `tools/fake_hub.lua`'s, shared with `render.lua`) (TiboHub missing, too
old, without quest data, the game's flags missing; each group's rule with the reward exclusion, a repeatable quest,
a quest not in the data and the class mask; leftovers only of a quest's items: a trade good vendors buy, one whose
price is not known, one with an auction price and a drink vendors pay nothing for doubtful (its delete through the
dialog), a quest item vendors buy still a leftover, and without prices a zero vendor price not enough; a row's
tooltip against a stand-in `GameTooltip` (the game's for its slot, then why, five quests each listed with level,
role and state, a quest in the log giving it, prices unknown and an auction price in coins, a stale slot, no
`SetBagItem`, neither it nor `SetHyperlink`, hidden on leave); a reagent and a tool (`C_TradeSkillUI`'s requirements)
of the character's profession not listed, another profession's listed, the tools listed without the game's
requirements, crafting data loading, failing or missing listed as before, a reagent known only at the click not
deleted; a quest in the log not listed; refreshed only while shown; Delete next
and a row's delete with a stale slot, a locked slot, the cursor busy, a spell targeting, another item picked up and
a quest taken again before any event; groups 2 and 4 through the game's dialog, its No, a rare's dialog, and its own
dialog where the game's is missing; the keep list and its row; nothing deleted by events or time; off); the quest
types against stand-ins for `C_QuestLog`'s log, tags, selection and abandoning (and the older `GetQuestLogTitle`
calls), the rewards of a log quest, the game's dialog and a small fake `TiboHub` of its own (TiboHub missing, too old,
without quest data, the game's log missing; each group's rule and their order, a quest that fits two, the tags,
without dungeon data; keep marked and unmarked; refreshed only while shown; abandon one, abandon a group with a
complete quest left out and one kept before the accept untouched, completion not known, a quest that left the log or changed group before
the accept, combat, a selection that does not take, `CanAbandonQuest` false, a target read back as another quest,
the window hidden, a group longer than the dialog names, each API family paired (`C_QuestLog`'s with the globals
there but not called, the globals when `C_QuestLog`'s pair is incomplete or it cannot select, `GetAbandonQuestName`
naming another quest), no read-back on the client, the count still in the log after the next event; a gear plan:
none on the hub, no provider, one quest planned, its tag and tooltip, its row's dialog saying for whom, left out of
Abandon all and named, one planned before the accept untouched; nothing abandoned by events or time; off); the two quest
windows' sizes (the base with none saved, the grip dragged wider and taller, narrower than the base and under the least
size, the list and its rows following and the size saved, made again after a reload at that size, a double click back
to the base); XP and gold, last, against stand-ins for
the XP, the level and the money (a login, a level gained while `UnitLevel` lags, money looted and not, the pace and
the time to the level, its settings, a reload keeping the session, Reset, off). `tools/render.lua` draws the window
with General, the flight bar, the PvP alert, the disenchant button, XP and gold, rested XP, the quest leftovers and the quest types
selected at its base height, and
the PvP alert at 400 and 900 high and 1100 wide, the bar, the PvP alert's message and list, the disenchant button, the XP and
gold window, the rested XP window (at its own size and dragged), the undercut panel, the quest leftovers window with its four groups and without TiboHub, the quest
types window with every group (a quest in a gear plan among them) and without dungeon data (not its confirmation: the game's dialog box), for the
repository's
`tools/render.sh`. `rested_test.lua` runs the rested XP module
alone: its readings taken from TiboKit's, two characters logging in, the lines, the rank by hand and read from the
Legacy tree, the window's buttons and the page's slider, its grip, off and on, and Spanish. Player-facing changes go into
`CHANGELOG.md`.
