# TiboQoL

Small quality-of-life modules under one settings window (`/tibo qol`, the minimap button, the game's options): the
flight bar and the PvP alert. The repository's rules and map are in [../CLAUDE.md](../CLAUDE.md); the look in
[../docs/style-ui.md](../docs/style-ui.md). Depends on TiboKit only: it reads no other addon, so no TiboHub.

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
- `UI.lua`: the settings window, list and page, built from `ns.modules`, of a fixed size (720 by 540) whatever
  the number of modules. On the left a `Kit.ListRow` list: General fixed at the top, then the modules, each row
  its title, its `summary` (else its description, cut) and its switch; their rows scroll with a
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
against stand-ins for the units by token (a value can be made secret), `IsInInstance`, `PlaySound` and `C_CVar`,
then the settings window (its list, selecting a row, a module turned off and on from its row and its page, the
selection kept across a reload, and with 15 made-up modules the list scrolling in a window of the same size, and a
page too tall for it scrolling) and the minimap button. `tools/render.lua` draws the window with General, the flight bar and the PvP alert selected,
the bar, and the PvP alert's message and list for the repository's `tools/render.sh`. Player-facing changes go into `CHANGELOG.md`.
