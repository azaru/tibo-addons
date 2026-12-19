# TiboQoL

Small quality-of-life modules under one settings window (`/tibo qol`, the minimap button, the game's options): the
flight bar, the PvP alert, the disenchant button, fast loot, XP and gold and the undercut panel. The repository's rules and map are in
[../CLAUDE.md](../CLAUDE.md); the look in [../docs/style-ui.md](../docs/style-ui.md). Depends on TiboKit only: it
reads no other addon, so no TiboHub.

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
  cleared otherwise, so out of combat as the rest.
- `FastLoot.lua`: the fast loot module. On `LOOT_READY`, once per loot window (again after `LOOT_CLOSED`: the
  event may come twice), with the game's auto loot on (its CVar, switched by the `AUTOLOOTTOGGLE` modified click),
  `LootSlot` on every slot from the last. Anything the game asks then is left to it. No settings but its switch.
- `XPGold.lua`: the XP and gold module, a small window always up while it is on (its place and size in its
  settings, the place in the screen's units as the PvP alert's messages). The session is per character
  (`TiboQoLCharDB.xpGold`): restored at load, started over on `PLAYER_ENTERING_WORLD`'s `isInitialLogin`, by
  Reset, and when the module is turned on (off clears it). XP is counted from the last reading, a level gained
  seen by the XP falling or the level rising, whichever comes first (`UnitLevel` may lag). Gold is an allow-list,
  not a block-list: a money rise counts only while a loot window is open, `GRACE` seconds after it closes or
  after a `CHAT_MSG_MONEY` (whose text is never read: it may be secret), a rise before that line kept as
  `pending`; every reading moves the baseline, so what was not counted never is later. The pace an hour is the
  session's average, shown after `STEADY` seconds.
- `Undercut.lua`: the undercut module, a panel at the right of the game's auction house while an item is in its Sell
  tab (not Auctionator's Selling tab, which has its own undercut in Auctionator's options). `Blizzard_AuctionHouseUI`
  loads on demand, so `Attach` waits for its `ADDON_LOADED`, then builds the panel and hooks the two sell frames
  once (inert with the module off). A click on a price writes it in the game's window
  (`PriceInput:SetAmount`) and, with `post` on (off at first), runs that window's own `PostItem`, unless a vendor
  pays more: posting needs a click of the player's behind it, so never post from an event or a timer. What is read of those frames is from Blizzard's
  source for this client (its header says where). An item is compared by item level and random suffix, as
  Auctionator does, not as the game's own frame does (which lumps a green's suffixes together);
  that the item key carries the suffix on this client is not tested in game. Its two cuts are
  typed in the panel, so its page has no `Rows`.
- `UI.lua`: the settings window, list and page, built from `ns.modules`, whose size does not follow the number of
  modules: 720 wide, and as tall as the kit makes it (`resize`: 65% of the screen's height, never under 540 unless
  the screen is short; the player drags its grip between 400 and 900, kept in `TiboKitDB.sizes`). `Layout` lays the
  list and pages out from that height, on the kit's `onResize`: the list's card and each page as tall as the window
  allows (a page 10 less, its scroll bar clear of the grip), as many module rows as fit, made the first time they
  are needed, the selected one kept in view. On the left a `Kit.ListRow` list: General fixed at the top, then the
  modules, each row its title, its `summary` (else its description, cut) and its switch; their rows scroll with a
  `Kit.ListScrollBar` and the mouse wheel, only the rows in view made. On the right the selected entry's page, its
  own `Kit.Scroll`: title, description, a module's switch again, then its `Rows` in a settings card (General: the
  minimap button and the kit's Look card). Every page is built with the window, the selected one shown; the
  selection is saved in `TiboQoLDB.selected`.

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
luajit ../TiboKit/tools/themed.lua classic tools/test.lua
```

`test.lua` runs the flight bar against its own stand-ins for the taxi API, `C_Traits` and the clock, the PvP alert
against stand-ins for the units by token (a value can be made secret), `IsInInstance`, `PlaySound` and `C_CVar`, then
the settings window (its list, selecting a row, a module turned off and on from its row and its page, the selection kept
across a reload, and with made-up modules up to 17 in all the list scrolling, a page too tall for it scrolling, and the
window's height: 65% of a tall screen and the base on a short one, a drag of its grip to 800 and to 400 with the rows in
view, the selected one and the pages following, the size saved, and a double click back to automatic) and the minimap
button; the disenchant button against stand-ins for the bags, the cursor, combat and the spellbook (hidden until
Disenchant is known, a drop choosing the item, the macro each click runs, the next copy, a stale slot looked for again,
no macro while busy, nothing changed in combat, a click holding an item, a right click, Shift-drag, its key taken from
the next key pressed and bound while it shows, turned off in combat); fast loot against stand-ins for the loot window,
the auto loot CVar and its key (every slot, once per window, the key, off); the undercut panel against stand-ins for the
game's two sell frames and its search results; XP and gold, last, against stand-ins for
the XP, the level and the money (a login, a level gained while `UnitLevel` lags, money looted and not, the pace and
the time to the level, its settings, a reload keeping the session, Reset, off). `tools/render.lua` draws the window
with General, the flight bar, the PvP alert, the disenchant button and XP and gold selected at its base height, and
the PvP alert at 400 and 900 high, the bar, the PvP alert's message and list, the disenchant button, the XP and
gold window and the undercut panel for the repository's
`tools/render.sh`. Player-facing changes go into `CHANGELOG.md`.
