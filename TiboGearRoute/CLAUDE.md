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
- Sources of items are read at run time from other addons, never copied (but `EXCHANGED` in `Sources.lua`, which none lists), all through TiboHub: items, quests,
  vendors and dungeons through `TiboHub.Items`, `.Quests`, `.Vendors` and `.Dungeons` (aliased as `ns.Catalog`,
  `ns.QuestSource`, `ns.VendorSource`, `ns.DungeonSource` in `Data.lua`), crafted gear and prices through
  `TiboHub.Crafting` and `.Prices`, crafts' costs first through `TiboHub.CraftCost` (another Tibo addon's, when it
  registers there), scores through `TiboHub.Scores`, the auction addon's shopping lists through
  `TiboHub.AuctionHouse` (`ns.Market`). No file here names another addon's globals.
  `Sources.lua` puts them together.
- Only TiboKit and TiboHub are hard dependencies. With any other addon missing the addon still loads, and the window
  and the settings' Addons section say what is lost: keep that true for a new source. Each
  kind of data (`KINDS` in `Sources.lua`) is asked of TiboHub by its features (`TiboHub.Has("prices.Age")`), so one
  another addon gives without what this one needs (prices with no ages, recipe sources alone, Pawn's scores with no
  `Spec`) reads as missing. A text that names an addon takes its name from `Sources.Name(feature)` when shown.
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
- The window's size is the kit's (`resize` in `UI.lua`: 580 by 642 until the player drags the grip, from 544 by
  460 up to the screen, kept in `TiboKitDB.sizes`); the settings panel has no grip, docked and as tall as the
  window. `UI.Update` draws the window again at each size: the list follows the height by its anchors, and what is
  placed by width (rows, headers, the bar's lines and pop-ups, the message) reads `ListWidth()` and `BarWidth()`,
  never a constant. The status line's right end is anchored, not its width, which the kit resets when the window's width changes.
- `Others.lua`: each character's last complete route, kept in `chars[name].route` (`Others.Save`, from `Core.lua`'s
  `Work`), so another one can look at it (`UI.View`; `Shown()` in `UI.lua` is the route that shows, whoever's) and is
  told what it crafts for it, in the window's Crafts list. `tools/golden.lua` leaves it out.
- A twink's goal (`Core.Twink`, kept in `chars[name].twink`, no setting: neither reset touches it) makes the run's steps a final
  set: `Route.Set` in place of `Route.Build` (`RouteOf`), then `Enchants.Attach` puts each piece's best enchant on it
  (`step.enchant`). `Core.result.twink` and `step.final` tell. The PvP trinket (`INSIGNIA` in `Core.lua`) is
  always in it, unscored (a group's `fixed`, `step.fixed`), unless vetoed. Its scores are BiS's at the character's level
  plus `Twink.Shift` (`AtTwink` in `Core.lua`: the weights' difference on the stats the game gives; those of its level are `Twink.Weights`, with Stamina
  leaned to as the player picked: `Core.Lean`, kept in `chars[name].lean`; what only a PvP build prices, run speed: `Twink.Unpriced`), never kept with them
  in the cache; `Route.Set` counts item sets' bonuses (`groups.sets`, `step.set`). What it could get by then counts (`Gather`: `db.skillCap`,
  `db.anySighting`, and `WithSkill` for gear BiS says it can't wear for want of a profession, `SkillData.lua`), marked by its source's
  `needs`. A twink of 19's other trinket is fixed too (`RECOMBOBULATOR`). `Route.Set` and `Enchants.Attach` leave the
  alternatives (`step.alternatives`, `step.enchant.more`: `Route.Two`, `Route.Easier`, `Route.Effort`), which the window opens under
  each line (`View.Lines`' `open`), and take the player's picks (`Core.Swaps`, kept in `chars[name].swaps`, no setting: neither reset
  touches them): `step.instead`, `step.enchant.instead`. `EnchantData.lua`, `SetData.lua` and `SkillData.lua` are
  generated from the client's tables by `tools/enchants.py`, `tools/sets.py` and `tools/skills.py` (all need TiboCraftProfit's
  `tools/db2.py`): run them again for a new client build.
- `Shopping.lua`: what a route has to buy and how (the names searched, the materials, the auction addon's list), for
  the window's Buy (`UI.lua`) and the auction house's tab (`AuctionTab.lua`, through `TiboHub.AuctionTabs`).
  `UI.IsShown()` is true for either: ask `UI.Frame()` for the window alone. The tab's offers (`Core.result.offers`, `Route.Offers`)
  are worked out by the same run, only while `Core.WantsOffers()`, and must leave the route as it is
  (`tools/golden.lua` compares, and checks the budget, `Route.Spend`, against every combination of small worlds).
- `Hub.lua`: this addon registers itself on `TiboHub.GearPlan`, answered from those kept routes, for other addons
  to read; `tools/ui_smoke.lua` checks it. Its answers are public API: they keep their shape.
- `Widgets.lua` wires TiboKit's widgets to this addon, and builds its own from them: the chips' chevron, their
  pop-up and `W.Form`. A widget another addon could use belongs in the kit.
- `Locale.lua`: the player's texts (`ns.L`) as in TiboHekiliPacks: English as written in the code, the English
  sentence its own key, and Spanish on top when the language of the Tibo addons (`TiboKit.Language()`: the
  kit's Look card, else the client's) is esES or esMX. `/tgr debug` and the saved dump stay English; names the
  data gives are shown as given.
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
