# TiboGearRoute

Plans a character's gear from its level to the cap with as few swaps as possible (`/tgr`, `/tibogearroute`).
`README.md` covers the addons it reads, the install and the commands. The repository's rules and map are in
[../CLAUDE.md](../CLAUDE.md).

- `TiboGearRoute.toc` is the load order; each file's header says what it holds and the shape of its data.
- `Route.lua` (the route) and `View.lua` (what the window lists) are pure logic with no game API, so they run
  outside the game: keep game calls out of them. `Core.lua` gathers what `Route.Build` needs, a few milliseconds
  per frame (`BUDGET_MS`): any loop over many items calls `Breathe` (`ns.Route.Breathe` and `ns.Sources.Breathe` are
  Core's). `Core.Refresh` drops the run under way and starts another, so whatever a run keeps for later must be whole
  before it is stored, or taken one by one.
- `Sources.lua` keeps what it reads of other addons ("what is kept"): for one run, or until `Sources.ForgetPrices`.
  The dump's `timing` has the longest share of a frame (`frame`) and the last drawing of the window (`draw`), in ms,
  and the session's measures (`Measure.lua`, its header the shape): the longest stretches without yielding with a
  stack, the timed calls (`Measure.Timed`, `Measure.Proxy`), and why each run started (`Core.Refresh`'s `why`).
- Sources of items are read at run time from other addons, never copied, all through TiboHub: items, quests,
  vendors and dungeons through `TiboHub.Items`, `.Quests`, `.Vendors` and `.Dungeons` (aliased as `ns.Catalog`,
  `ns.QuestSource`, `ns.VendorSource`, `ns.DungeonSource` in `Data.lua`), crafted gear and prices through
  `TiboHub.Crafting` and `.Prices`, scores through `TiboHub.Scores`, the auction addon's shopping lists through
  `TiboHub.AuctionHouse` (`ns.Market`). No file here names another addon's globals.
  `Sources.lua` puts them together.
- Only TiboKit and TiboHub are hard dependencies. With any other addon missing the addon still loads, and the window
  and the settings' Addons section say what is lost: keep that true for a new source.
- Settings are account-wide in `TiboGearRouteDB`, defaults in `Core.DEFAULTS`, unless a character turns on its own
  (the panel's first switch): then the keys of `Core.OWN` (`UI.FILTERS` and `Settings.KEYS` but `minimap`) are read
  and written in its copy, `chars[name].settings`. `ns.db` is a proxy that routes each key (`Core.lua`, "whose
  settings"): always go through it, and never `pairs` it (it is empty; the tools copy `TiboGearRouteDB`). A setting
  that changes the route works it out again; Display's, and Swapping's "Show skipped upgrades", only redraw the list.
- Each setting has one place. Filters are on the window's bar (`UI.lua`): a kind of source's own options in its
  chip's pop-up (`OPTIONS`, built on `W.Form`, a row shown while its `needs` holds), the rest on More's line. The
  settings panel (`Settings.lua`) holds Addons, Swapping, Display and the kit's Look card. The bar's Reset puts back
  `UI.FILTERS`, the panel's `Settings.KEYS`; a new key goes into one of them or into `tools/ui_smoke.lua`'s `LEFT`
  (where things were left), or that run fails.
- `Others.lua`: each character's last complete route, kept in `chars[name].route` (`Others.Save`, from `Core.lua`'s
  `Work`), so another one can look at it (`UI.View`; `Shown()` in `UI.lua` is the route that shows, whoever's) and is
  told what it crafts for it, in the window's Crafts list. `tools/golden.lua` leaves it out.
- `Widgets.lua` wires TiboKit's widgets to this addon, and builds its own from them: the chips' chevron, their
  pop-up and `W.Form`. A widget another addon could use belongs in the kit.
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
