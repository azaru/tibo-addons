# TiboHub

One place for any addon to read other addons' data, each kind behind one interface. A standalone addon (not a
LibStub library), published for any addon to use, Tibo or not. The repository's rules and map are in
[../CLAUDE.md](../CLAUDE.md); the outside addons it reads are listed in
[../docs/architecture.md](../docs/architecture.md).

- `TiboHub.toc` is the load order; each file's header says what it holds. `Registry.lua` loads first and creates
  `TiboHub`, its only global; the other files start `local Hub = TiboHub`. No saved variables, no
  dependency (neither TiboKit nor any addon it reads), and one hidden frame, made when someone first asks for
  `OnFeatures`.
- A *surface* (`Prices.lua`, `Scores.lua`, `Crafting.lua`, `Items.lua`, `Quests.lua`, `Vendors.lua`,
  `Dungeons.lua`, `Rotation.lua`, `Skins.lua`, `AuctionHouse.lua`, `Sales.lua`, `Ledger.lua`, `Glow.lua`,
  `AuctionTabs.lua`, `Travel.lua`, `CraftCost.lua`, `GearPlan.lua`, `Inventory.lua`, `Lists.lua`) is
  `TiboHub.<Name>`: one kind of data, whichever addon has it. How each function's answer is made of the providers' is
  the rules its file passes to `Registry.Surface` (whose comment defines them: first by default, `whole`, `fill`,
  `with`, `from`, `own`, `can`), read both by the calls (`Live`, `Each`, `Ask`) and by the flags of `Features.lua`
  (`Hub.Has`, `Source`, `Sources`, `Features`, `OnFeatures`): a new function goes into its surface's rules, or its flag
  would say something else than the call does. Providers are tried by `priority`, then `.toc` order; one loaded and too
  old (`Has` false) gives way to the next that serves. A function answers nil, or empty, while no provider is loaded,
  and does not catch the provider's errors. `fill` is only for what is asked by the game's own IDs; nil is a real answer
  elsewhere, and a function whose keys came from another call stays with one provider. A provider answers nil, not
  false, for what it doesn't know: `fill` stops at false. `Crafting.RecipeSources` keeps its own loop, for its third
  answer naming who gave it. (`Rotation`'s tree and diagnostic functions and `UnregisterButtons` ask its first provider
  even while none is loaded: each guards its own calls. So does `AuctionHouse.Has`, to name what is missing: it asks
  the provider's `Capable(capability)`. `Travel.Has` and `Travel.Tour` ask the provider that answers `Seconds`, the
  first by its `Capable`.) `Glow`'s styles are tables, so its provider has a `Supports`. A provider with `Loading()`
  makes `Has` add `"loading"`. `Registry.Surface` also gives every surface `Status`, `Ok`, `Version` (`Pick`'s),
  `Statuses(need)` and `Provider(name)`: a caller asks `Hub.Has` instead. `Prices.Age` asks only the
  provider whose price `Prices.Price` answers, never another: another addon's age would date a price it did not give;
  `Prices.Source` (with whether it has `Age`, `dated`, and its optional `Bundled`) and `Prices.Credit` name that
  provider and give its credit line the same way. `Price`, `Age`, `Source` and `Credit` take an optional `skip` set
  of provider keys, for a caller whose player switched an addon off (not in `caller`: providers pass that to their
  addon's API). TradeSkillMaster
  and AHledger give `Price` alone, below Auctionator (`priority` -2 and -3: the `.toc` lists AHledger first), and
  no `Age`: TradeSkillMaster's update time is internal, AHledger's `updated` dates its whole table; AHledger's
  `Bundled` is its `snapshot`. Mapzeroth gives `Travel` below Shortest Path Forever (`priority` -1), so it is read
  only while that addon is not loaded: it measures only from where the player stands (`Capable("legs")` false) and
  orders a tour itself (`Tour`), and catches its addon's errors itself (its header). Pawn gives `Scores` below
  Forever Leveling BiS (`priority` -1): only `SpecLines`, `Score` and `Signature`, and is
  read only while that one is not loaded, since the surface is `whole` (its header, with what Pawn can't answer and
  why). What's Training?'s recipe sources give `Crafting.RecipeSources` alone, below SkillUp
  (`priority` -1), from load-on-demand data with no API: its `Api()` answers an empty table while the data is
  loadable and not loaded, so `Live` reaches it and it loads the data when first asked (its header). That makes it
  `Pick`'s provider of "crafting" while SkillUp is absent: a caller asks `Has("crafting.Recipes")`, not `Ok`/`Status`.
  `Inventory` reads its first loaded provider whole (`Live()` without a name): Syndicator, then DataStore
  (`priority` -1), each with `Count` and `OnChange`, so one item's counts never come from both. It defines one
  character key that each provider maps its own to (`Inventory.Key`, the header says how), sums and sorts the
  entries itself, and answers nil with why (`"loading"`, `"faction"`...) where its provider can't answer. Both
  providers call their addon under `pcall`, and guard the callbacks the addon calls (their headers: Syndicator's
  `Ready` fires before its `IsReady()` turns true; DataStore has no bank count until its bank on Forever is seen).
  `Sales.Evidence` asks every loaded sales provider, each under `pcall` (it and `Vendors.List` catch: one
  addon's error must not hide the others' evidence); a provider that only has evidence of another scope than this
  auction house (TradeSkillMaster's region and the player's own record) gives `Evidence` and no `Row`, so
  `Sales.Row` stays this house's. `Evidence` takes one entry per provider table, so `TradeSkillMaster.lua` registers
  two on "sales" (same key and name): `Sales.Statuses` lists it twice.
- A *provider* (`Providers/<Addon>.lua`) is the only file that names its outside addon's globals: one file per
  outside addon, listed in the `.toc` after the surfaces, registered with `Hub.Registry.Add` (an addon behind two
  surfaces has a provider table for each in its one file: `QuestieDB.lua`, `Auctionator.lua`, `AHledger.lua`,
  `TradeSkillMaster.lua`). Every lookup is lazy,
  so TiboHub loads before or after the addons it reads; nothing runs at load time. One exception: `Journalator.lua`
  also names Auctionator's `EventBus`, the only place Journalator fires its own `LogsUpdated` (its header).
- A surface may instead be filled by the addon that has the data, registering itself from its own files with
  `Hub.Registry.Add` (`CraftCost`, `GearPlan`: their headers say so). That is how Tibo addons read each other: no
  `Providers/` file for them, and no other way.
- TiboHub never names an addon that uses it, or one that registers itself on it, in code or comments: what a caller
  needs is asked through the surface's functions and `need` tables.
- The surfaces are a public API that addons outside this repository may call: a function keeps its arguments and
  answers. A breaking change goes beside the old function under a new name, never in its place; grep the other
  folders before changing one.
- Files carry `-- License: GPL-3.0-or-later.` in their header. Code adapted from MIT-licensed code keeps its notice
  in `NOTICE`, which names those files; each also says so in its header. What a player or an addon author would notice goes
  into `CHANGELOG.md`; `README.md` is for them.

Checks: `tools/check.sh` runs its syntax, `tools/package.sh --check TiboHub` and the locale skip. Its surfaces and
providers have no test of their own here; other folders' runs load the real files
([../docs/checking.md](../docs/checking.md)):

- `Features` (every answer of `Has`, `Source` with `skip`, `Sources`, `Features`, `OnFeatures` with a listener that
  errors; every feature the Tibo addons name in quotes is a known one), the rules of `Registry.Surface` on a made-up
  surface (`fill`, `with`, `from`, `own`, `can`, one provider too old), `Vendors.List`, `Prices.Usual` and
  `FromScans`: TiboGearRoute's `tools/adapters.lua`.
- `Registry`, `Prices`, `Scores`, `Crafting`: TiboGearRoute's `tools/adapters.lua`, their addons present and missing;
  several providers of one surface (priority, one absent, one lacking a function, one with `Supports`, `Prices.Price`
  asking the next, `Prices.Age` only from the provider that gives the price (a nil age kept, ahead of the others or
  behind), the price chain of Auctionator, TradeSkillMaster and AHledger through stand-ins with `Prices.Source` and
  `Prices.Credit`, `Sales.Credit` only from the provider that gives rows, `Sales.Evidence` from every provider (AHledger
  and TradeSkillMaster through stand-ins, present, missing and raising, TradeSkillMaster's API rounding to whole
  numbers as the real one, its fractions and the player's own record; made-up ones raising and with only
  `Row`), an auction house provider with one function
  and no `Capable`, `Statuses` and `Provider`), made up there;
  with `Scores.Signature`, the wish lists (`WishList`, `WishLists`, `OnWishListChanged`), `Totals`, `EnchantScore`, `DropChances`, `PvPWeights`, `PvPEnchantScore`, Forever
  Leveling BiS's API 6 and per-character armor filter, Pawn's provider through stand-ins (behind Forever Leveling
  BiS, alone, a scale hidden, bad input, before it is ready, raising, its signature), `Crafting.Subscribe` and `Crafting.RequiredMaterials`;
  What's Training?'s recipe sources behind SkillUp's through stand-ins of its data and the game's addon calls
  (loaded when asked, not in combat, each kind of source, names, alone, missing, a failed load); `Prices`' `skip`,
  `dated` and `bundled`.
  `Crafting.Subscribe` firing also TiboCraftProfit's `tools/ui_smoke.lua`; `Crafting.Professions` by skill line,
  its `tools/golden.lua`; `Crafting.RequiredMaterials` also TiboGearRoute's `tools/golden.lua` and `ui_smoke.lua`
  (crafts priced by their materials).
- `Items`, `Quests`, `Vendors`, `Dungeons`: TiboGearRoute's `tools/golden.lua` (QuestieDB and Dungeon Journal
  present and missing; QuestieDB through `GetLibQuestieDB`, and refusing it; `Dungeons.Raids` and `Chains`, the
  journal's shared loot and prerequisite chains; `Items.QuestUses`, `QuestUsesComplete`, `Quests.Sort` and
  `Followups`, also with an older QuestieDB that has no `Quest.GetAllIds`, and `Dungeons.QuestIndex`) and `tools/ui_smoke.lua` (`few`: without Dungeon Journal).
  `Vendors.Position`, `Prices.History` and `Travel`: TiboCraftProfit's `tools/golden.lua` (Recipes to resell);
  `Travel`'s Mapzeroth provider also TiboGearRoute's `tools/adapters.lua` (a stand-in of its API: present, missing,
  older, raising, before login, in combat, Shortest Path Forever's stand-in ahead of it) and TiboCraftProfit's
  `tools/ui_smoke.lua` (the route handed to it unordered, `Tour`).
- `AuctionHouse`, `Sales`, `Ledger`: TiboCraftProfit's `tools/golden.lua` and `tools/ui_smoke.lua` with their
  addons, `ui_smoke.lua bare` without (which also reads `Prices.Source` and `Prices.Credit` from made-up price
  providers); `Ledger`'s sale IDs, deposits and characters also `ui_smoke.lua`'s own
  check, on the stubs' "Ledger Test" entries, `Ledger.OnChange` firing, and `Ledger.Load` on a stand-in of Journalator's archive. `AuctionHouse.ListNames` and `DeleteList`, TiboCraftProfit's `tools/golden.lua`. `AuctionHouse`'s shopping lists also TiboGearRoute's `tools/ui_smoke.lua`
  (`few`: without Auctionator), and so do `StartScan` (its full scan; the quick one isn't reached) and `AuctionTabs`,
  with a stand-in of LibAHTab, present and missing.
- `Rotation`, `Skins`, `Glow`: TiboRoleBind's `tools/test.lua`, with stand-ins for Hekili, Masque and
  LibCustomGlow, present and missing; for `Rotation` also an older Hekili, the listening per display and the
  button sources.
- `Inventory`: TiboGearRoute's `tools/adapters.lua`, through stand-ins of Syndicator's and DataStore's APIs (each
  alone, both, neither, a DataStore module missing, before ready then ready with `OnChange` firing, a bad item,
  raising, a faction or realm that can't be told, the same character keyed the same by both); read by TiboCraftProfit's
  materials held, with a made-up provider, its `tools/ui_smoke.lua`.
- `CraftCost`, `GearPlan`: with no provider and `CraftCost` with a made-up one, TiboGearRoute's `tools/adapters.lua`;
  `CraftCost` read by TiboGearRoute's crafts (a made-up provider's answer, its nil and its error falling back),
  its `tools/golden.lua`, and answered by TiboCraftProfit's `Hub.lua`, its `tools/golden.lua`; `GearPlan` answered
  by TiboGearRoute's `Hub.lua` from a kept route and a made-up one, its `tools/ui_smoke.lua`. TiboQoL's
  `tools/test.lua` reads only a fake of `GearPlan`.

None reaches `Available()` of `Items`, `Quests`, `Vendors` and `Dungeons`, the event handler the Auctionator
provider's `OnQuickScan` registers, or the LibCustomGlow provider's stop for the `"glow"` style. Nor, having no
caller: `Prices.LinkPrice` and `DisenchantPrice`; `Ledger.Totals`; `Crafting.RecipeSkill` and `ShoppingList`;
`Items.ObjectDrops`, `StartQuest` and `Object`, `Vendors.HasFlag`. `Items.TeachesSpell` and
`Quests.MaskAllows` have a caller, whose own run reaches only a fake of them; TiboGearRoute's `golden.lua` asks the
real files directly. Nor
these paths, which the stand-ins lack: `Listed`'s day held under two keys and a Journalator refund.
