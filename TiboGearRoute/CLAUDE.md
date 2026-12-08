# TiboGearRoute

Plans a character's gear from its level to the cap with as few swaps as possible (`/tgr`, `/tibogearroute`).
`README.md` covers the addons it reads, the install and the commands. The repository's rules and map are in
[../CLAUDE.md](../CLAUDE.md).

- `TiboGearRoute.toc` is the load order; each file's header says what it holds and the shape of its data.
- `Route.lua` (the route) and `View.lua` (what the window lists) are pure logic with no game API, so they run
  outside the game: keep game calls out of them. `Core.lua` gathers what `Route.Build` needs, a few milliseconds
  per frame.
- Sources of items are read at run time from other addons, never copied: QuestieDB and Dungeon Journal through
  `Data/QuestieDB.lua` and `Data/DungeonJournal.lua` (the only files that name their globals), crafted gear and
  prices through `TiboKit.Data.Crafting` and `.Prices`, scores through `TiboKit.Data.Scores`. `Sources.lua` puts
  them together.
- Only TiboKit is a hard dependency. With any other addon missing the addon still loads, and the window and the
  settings' Addons section say what is lost: keep that true for a new source.
- Settings are account-wide in `TiboGearRouteDB` (`ns.db`), defaults in `Core.DEFAULTS`. A setting that changes the
  route works it out again; Display's only redraw the list.
- `Widgets.lua` wires TiboKit's widgets to this addon. A widget another addon could use belongs in the kit.
- `Locale.lua`: the player's texts (`ns.L`) as in TiboHekiliPacks: English as written in the code, the English
  sentence its own key, and Spanish on top for esES and esMX. `/tgr debug` and the saved dump stay English; names
  the data gives are shown as given.
- Player-facing changes go into `CHANGELOG.md`.

Checks, from `TiboGearRoute/` (details in [../docs/checking.md](../docs/checking.md)):

```bash
luajit tools/golden.lua | diff -u tools/golden.expected - && echo identical
luajit tools/adapters.lua
luajit tools/ui_smoke.lua
luajit tools/ui_smoke.lua few
luajit tools/ui_smoke.lua esES
luajit tools/ui_smoke.lua few esES
```

`tools/fakes.lua` is the fixed world they run in. A new source or setting needs its case there, or the golden run
never reaches it. The `esES` runs draw the window in Spanish and fail on a text they read that has no Spanish, and
on any Spanish whose placeholders are not its key's.
