# Next providers

The next TiboHub providers, checked against the addons installed on 2026-12-20, written for whoever builds them.
Sections 7–12 were read from downloads in `tmp/claude-addons/` on 2026-12-21: there, a path starting `Syndicator/`,
`DataStore/`, `Pawn/`, `AtlasLoot/`, `MaxDps/` or `Mapzeroth/` is under that folder (none of them is installed).
Read [architecture.md](architecture.md) and `TiboHub/CLAUDE.md` first: how a surface picks its provider
(`Registry.Surface`, `Live`, `Each`), and the rule of one provider file for each outside addon.

How each fact is marked:

- **(read: `path:line`)**: read in the installed code. The path is relative to the AddOns folder
  ([game.md](game.md)), or starts at the repository root when it begins with `TiboHub/`, `TiboCraftProfit/` or
  `TiboGearRoute/`.
- **(caller: `path:line`)**: read in another installed addon that calls the API. That shows how someone uses it,
  not how it is defined.
- **(not verified)**: not read anywhere installed. This covers every signature the earlier research gave for an
  addon that is not installed.

Nothing here has been tried in the game.

## How a second provider is reached

This decides what a fallback can do. Most surface functions read `Live(name)`: the first loaded provider that has
the function (read: `TiboHub/Registry.lua:150-168`). A lower-priority provider of that function is never asked
while a higher one is loaded, even when the higher one answers nil.

Only `Prices.Price`, `Listed` and `History` go on to the next provider after a nil (`Each`, read:
`TiboHub/Prices.lua:30-59`, `:123-135`), and `Crafting.RecipeSources` after a nil with `"none"`, never past
`"loading"` (read: `TiboHub/Crafting.lua:66-80`; built with section 4). `Dungeons` reads only `Registry.Pick`, the
first loaded provider, whole (read: `TiboHub/Dungeons.lua:41-86`).

So a gap-filling provider of any other function needs that function changed to walk `Each` the way
`Prices.Price` does.

## Ranking (value for effort)

The brief's numbers (B1–B9) are in the first column, so each section can be matched to it.

| Rank | Brief | Candidate | Surface | Effort | Why this place |
|---|---|---|---|---|---|
| 1 | B3 | TradeSkillMaster | `Prices` | built | Installed with 16001, a public API, a provider file that already exists, and app data on this machine for 7473 items on this realm, materials included. A second price for items Auctionator has never seen |
| 2 | B9 | Forever Leveling BiS API 7–8 | `Scores` | small | Installed, documented and versioned. `Weights` already passes v8's `info.expertiseCaps` through. New functions only if a caller wants them |
| 3 | B3 | AHledger | `Prices` (fallback) | built | Installed, public API that never raises, shared prices with no scan. Its terms ask for a credit line where its prices are shown: `Prices.Source` and `Prices.Credit` now say who answered |
| 4 | B8 | WhatsTraining_RecipeSources | `Crafting.RecipeSources` | built | Installed, MIT, every recipe's vendors with map points. Load-on-demand data with no API and no version, loaded by the provider when first asked; `Crafting.RecipeSources` now asks it after SkillUp Forever's `"none"` |
| 5 | B2 | TradeSkillMaster inventory (+ BagBrother) | `Inventory` (built) | medium each | The surface exists now (section 7 built it, with TiboCraftProfit's `ns.Owned` reading it). TradeSkillMaster is the only installed public inventory API, with bags, bank, mail, auctions and guild bank, but it cannot list characters; BagBrother has internals only and no auctions. Later providers behind Syndicator and DataStore |
| 6 | B9 | QuestieDB contract 7 | `Items`, `Quests`, `Vendors` | none | The installed QuestieDB offers contract 6 at most: asking for 7 is refused |
| 7 | B2 | Syndicator / DataStore | `Inventory` | built | Not installed. `TiboHub/Inventory.lua` with `Providers/Syndicator.lua` ahead of `Providers/DataStore.lua`, one character key for both, and TiboCraftProfit's materials held reading it. DataStore gives no bank count until its bank on Forever is seen, and the other characters' faction only with DataStore_Characters |
| 8 | B5 | Mapzeroth | `Travel` (second) | built | Not installed. A public, versioned `MapzerothAPI` (3) with seconds and multi-stop routes, but only from where the player stands, and read only while Shortest Path Forever is not loaded. `Travel.Has` and `Travel.Tour` now let a caller hand it the stops to order |
| 9 | B6 | DataStore_Crafts | `Crafting.Characters`, `Knows` | medium, plus a surface change | Not installed. Knows a recipe only once its profession window was opened; read only while SkillUp Forever is not loaded unless both functions change |
| 10 | B1 | Pawn | `Scores` (second) | built (TiboHub only) | Not installed. Forever build with 29 built-in scales. Its provider answers `SpecLines`, `Score` and `Signature` while Forever Leveling BiS is not loaded; TiboGearRoute does not plan from it: no main spec, no weapon setup, and no gain for gear that is no upgrade |
| 11 | B4 | AtlasLoot | `Dungeons` | large | Not installed. Boss loot only, no quest IDs, internal tables in load-on-demand modules, and `Dungeons` reads one provider whole |
| 12 | B7 | MaxDps | `Rotation` | large | Not installed. The core holds no rotation (class modules are other addons), and it publishes its next spell only by glowing buttons |

Not installed in either `_forever_` or `_classic_era_`: Pawn, Syndicator, Baganator, DataStore (any module),
Altoholic, AtlasLoot, Mapzeroth, MaxDps (read: a listing of both AddOns folders).

Every section below has the same fields, in this order: Installed, Licence, API, When the data is there, Errors,
Answers, Can't answer, Surface change, Effort, Check in game.

## 1. TradeSkillMaster → `Prices` (B3)

**Built** (2026-12-21): `Price` alone, priority -2, in `TiboHub/Providers/TradeSkillMaster.lua`; who answered through `Prices.Source`.
Then (same day): `Prices.Source` says whether the giver dates its prices (`dated`: TradeSkillMaster's are not), and
`Price`, `Age`, `Source` and `Credit` take an optional `skip` set of provider keys, so a caller can leave out an addon
its player switched off (TiboCraftProfit's Settings switch now stops its prices too). TiboCraftProfit's Confidence
lowers an undated price as one two days old; TiboGearRoute counts the auction house only with a provider that has
`Age` (its `serves`), so TradeSkillMaster alone no longer reads as Auctionator.

- **Installed**:
  - TradeSkillMaster v4.15.14, `## Interface: 120107, 50504, 20506, 16001, 11509` (read:
    `TradeSkillMaster/TradeSkillMaster.toc`).
  - TradeSkillMaster_AppHelper v4.15.1, with the same interfaces.
- **Licence**: "All Rights Reserved" (read: `TradeSkillMaster/App/API.lua:4`). Call it; copy nothing.
- **API**: the global `TSM_API` (read: `App/API.lua:30`), documented in its own annotations, so it is public.
  - `TSM_API.GetCustomPriceValue(customPriceStr, itemString)` returns a number, or nil and a message (read:
    `App/API.lua:279-284`).
  - Sources (read: `LibTSMApp/Source/Config/AuctionDBConfig.lua:38-54`):
    - Realm: `DBMarket`, `DBMinBuyout`, `DBRecent`, `DBHistorical`, `DBNumAuctions`.
    - Alt realm: `DBAlt*`, on Forever too (`:43`).
    - Region: `DBRegionMarketAvg`, `DBRegionHistorical`, `DBRegionSaleAvg`, `DBRegionSaleRate`,
      `DBRegionSoldPerDay`.
    - Also `Destroy` (read: `LibTSMApp/Source/Crafting/Crafting.lua:43`) and `AtrValue`, Auctionator's own price
      (read: `LibTSMApp/Source/Price/External.lua:121`).
  - A zero comes back as nil. An item with no entry of its own falls back to its base item's entry, not to the
    cheapest of its variants (read: `LibTSMService/Source/AuctionDB/AuctionDB.lua:213-232`).
- **When the data is there**:
  - It is loaded once, at login, from AppHelper (read: `AuctionDB.lua:41-42`, `:135-158`). Before login every
    source answers nil, and there is no public event for a reload. Without the desktop app every price is nil.
  - The installed AppHelper holds realm data keyed by ruleset and faction (`"PvP-Horde"`): minBuyout, numAuctions,
    marketValueRecent for 7473 items, materials included (e.g. 2589, 2770, 4306). A few entries are keyed with
    extras (`"i:285282::i1"`). It also holds region data (`"Forever-EU"`) (read:
    `TradeSkillMaster_AppHelper/AppData.lua:1-8`). Its commodity data holds no items: on this client, materials are
    in the realm data.
- **Errors**: it raises on a non-string source or on an item string that is not `^[ip]:%d+` (read:
  `App/API.lua:529-544`). Call it under `pcall`, as `Providers/TradeSkillMaster.lua` already does.
- **Answers**:

  | `Prices` function | From TSM | Notes |
  |---|---|---|
  | `Price(caller, itemID)` | `DBMinBuyout` on `"i:"..itemID` | The realm's lowest buyout at the app's last scan. Asked after Auctionator returns nil. For random suffixes, the contract's "cheapest of its suffixes" is not met |
  | `Listed(itemID)` | `DBNumAuctions` | Counts auctions, not units: a different unit from Auctionator's. Leave it out, or document it |

- **Can't answer**:
  - `Age`: the update time exists only internally (`AuctionDB.GetAppDataUpdateTimes`, read: `AuctionDB.lua:60`).
    `Prices.Age` then answers nil for TSM's prices (read: `TiboHub/Prices.lua:41-57`).
  - `OnChanged`: there is no public price callback.
  - `LastScan`: the scan time is internal only.
  - `History`: `DBHistorical` is one number, not days.
  - `ItemIds`, `Variants`, `VariantPrice`, `SuffixLabel`, `SuffixBonuses`: nothing public.
  - `LinkPrice` (through `TSM_API.ToItemString(link)`) and `DisenchantPrice` (`Destroy`, priced by TSM's own
    settings) could be written. They go through `Live`, though, so they would be read only while Auctionator is
    not loaded.
- **Surface change**:
  - A second provider table in the existing `Providers/TradeSkillMaster.lua`, the way `Auctionator.lua` has two.
  - Give it a priority below Auctionator.
  - A caller that wants to say where a price came from needs the same per-answer source as AHledger (section 3).
- **Effort**: small.
- **Check in game**:
  - `DBMinBuyout` against Auctionator for a few items.
  - An item with a random suffix.
  - `Price` before and after `PLAYER_LOGIN`.
  - A character with no AppHelper data.

## 2. Forever Leveling BiS API 7 and 8 → `Scores` (B9)

- **Installed**: v1.20.0, `## Interface: 16001` (read: `ForeverLevelingBiS/ForeverLevelingBiS.toc`). API version 8
  (read: `ForeverLevelingBiS/API.lua:21`, `API.md:8`).
- **Licence**: all rights reserved (read: `ForeverLevelingBiS/LICENSE`). The API terms: free to call; copying data
  or weights needs permission (read: `API.md:458-462`).
- **API**: the global `ForeverLevelingBiS_API`, public, documented in `API.md`.
  - It is versioned, and functions "are never removed or changed in ways that break callers" (read:
    `API.md:475-476`).
  - Where our provider stands: it uses up to v6 (read: `TiboHub/Providers/ForeverLevelingBiS.lua:1-6`).
  - What v7 and v8 add (read: `API.md:464-470`):
    - v8: `GetExpertise()` returns `{ expertise, talents, caps = { { kind, cap } } }`, or nil (read:
      `API.lua:386-395`). `GetWeights`' `info.expertiseCaps` and `expPctOver`, and its `info.hitCaps` now gives the
      caps the player typed. `ScoreItem` and `GetGain` price expertise.
    - v7: `GetBuild(classFile, spec)` returns `{ parent, fromLevel }` (read: `API.lua:92`), and
      `GetBuildCard(classFile, spec, level, setup)` returns talents and points (read: `API.lua:100`). `GetSpecs`
      lists the builds.
  - Older and still unused by the hub (read: `API.lua:221-406`): `GetHit`, `GetDefense`, `GetBagSettings`,
    `GetBagArrow`, `GetEnchantScore`, `GetSources`. `GetSources` lists where an item comes from: quests, drops with
    drop chance, vendors with x, y and price, crafts (read: `API.md:259-283`).
  - Internals our provider reads: its saved variables, written against v1.16.1. The keys are still in v1.20.0:
    `armorOn`, `armorByType`, `armorHide`, `classArmorOnly`, `talentStats`, `blacklist` (read:
    `ForeverLevelingBiS/Settings.lua`, `Scoring.lua`, `Hit.lua:288-308`).
    - `talentStats` holds `hit`, `spellHit` and `defense`, and no expertise key (read: `FilterBar.lua:1223-1231`).
    - The caps typed in the weights panel are kept in `charDB.caps["CLASS:spec"]`, or the weight profile's own
      `caps` (read: `Hit.lua:311-321`). `Signature` does not read them.
- **When the data is there**: every function answers nil before `PLAYER_LOGIN` and returns fresh tables (read:
  `API.md:31-33`).
- **Errors**: none raised, by its documentation (read: `API.md:31`).
- **Answers**:
  - Nothing has to change for v8: `Scores.Weights` passes `info` through whole (read: `TiboHub/Scores.lua:57-61`).
  - Optional new `Scores` functions: `Expertise()`, `Hit()`, `Defense()` (the player's standing against caps),
    `EnchantScore(...)` (crafted enchants, for TiboCraftProfit), and `Build`/`BuildCard`.
- **Can't answer**: `GetSources` overlaps QuestieDB and Dungeon Journal. Behind `Live` it would be read only while
  those are absent, so leave it out unless a caller needs it.
- **Surface change**: one function on `Scores` per new call. Raise a caller's `minVersion` only where its function
  needs it.
- **Effort**: small.
- **Check in game**: whether typed caps change `Gain` without `OnChanged` firing. If they do, `Signature` needs
  `charDB.caps`. Not verified.

## 3. AHledger → `Prices` fallback (B3)

**Built** (2026-12-21): `Price` alone (no `Age`: `updated` dates the table), priority -3, in `TiboHub/Providers/AHledger.lua`; `Prices.Source` and `Prices.Credit` added.
Then (same day): its `Bundled(caller, itemID)` (its `snapshot`) gives `Prices.Source`'s `bundled`, which
TiboCraftProfit says ("from AHledger's bundled data") and treats as undated; the credit line is also a card on
TiboCraftProfit's Settings, General page, and the `skip` set of section 1 applies.

- **Installed**: v0.16.5, `## Interface: 16001, 11509` (read: `AHledger/AHledger.toc`).
- **Licence**: "All Rights Reserved" (read: same toc). The API terms: free to use, and show `AHledgerAPI.CREDIT`
  where its prices appear (read: `AHledger/API.lua:17-19`).
- **API**: the global `AHledgerAPI`, read-only, `API.VERSION = 1` (read: `API.lua:59`, `:196-200`). It changes
  only on a breaking change (read: `:25-26`).
  - `GetPrice(item, market)` takes an ID, a numeric string or a link; links are read by item ID only, with no
    suffix (read: `:63-73`). It returns `{ itemID, median, minBuyout, quantity, median7d, median30d, low30d,
    high30d, soldPerDay, market, updated, snapshot, url }` or nil (read: `:121-146`).
  - `updated` is the table's newest scan, or the player's own scan, not when this item was seen (read:
    `:118-119`, `:128-129`).
  - `GetTableInfo(market)` returns `{ market, updated, count, snapshot }` (read: `:105-112`). `snapshot`: priced
    from the copy shipped with the addon, older than its sync (read: `:101-104`).
- **When the data is there**: after `PLAYER_LOGIN`, once the realm and faction are known (read: `API.lua:23`).
- **Errors**: every function catches its own and answers nil (read: `API.lua:21-23`, `:85-89`). No `pcall` needed.
- **Answers**:

  | `Prices` function | From AHledger | Notes |
  |---|---|---|
  | `Price` | `minBuyout` (the "lowest price seen") | |
  | `Listed` | `quantity` (units) | |
  | `Age` | days since `updated` | The table's age, not the item's: weaker than the contract's "last seen" |

- **Can't answer**:
  - `History`: only the 7- and 30-day medians and the 30-day low and high.
  - `OnChanged`: no callback.
  - `ItemIds`, the suffix functions, `DisenchantPrice`.
  - `LastScan` (`GetTableInfo().updated`) and `LinkPrice` (the plain item) could be written, but they go through
    `Live`, so they would be read only while Auctionator is not loaded.
- **Surface change**:
  - A second provider table in `Providers/AHledger.lua`, priority below Auctionator and TSM.
  - The credit: `Prices` cannot say which provider gave a price (`Prices.Provider("Price")` names the first loaded
    one, not the one that answered). Add `Prices.PriceFrom(caller, itemID)`, returning the price and the
    provider's name (and `snapshot`), or a `Credit()` like `Sales.Credit`. Without one, a caller cannot meet the
    terms.
- **Effort**: small, plus that surface change.
- **Check in game**: prices for the player's market; `snapshot` before AHledger's first sync.

## 4. WhatsTraining_RecipeSources → `Crafting.RecipeSources` (B8)

**Built** (2026-12-21): `RecipeSources` alone, priority -1, in `TiboHub/Providers/WhatsTraining.lua` (its header has
the shape read and the load rules); `Crafting.RecipeSources` asks it when SkillUp answers nil and `"none"`, never
past `"loading"`, with a third answer naming who gave it (TiboCraftProfit's "(where from %s)"). Its `Api()` is an empty table while the data is loadable (WhatsTraining loaded, the data's addon
loadable for the character) and not loaded, so `Live` reaches it; it loads the data when first asked, out of combat,
and not again after a load that gave none. Names come from `WhatsTraining_RecipeSourcesNames` at answer time, never
written into its data. Vendors and drops only from NPC sources; quests per alternative with an ID (alternatives also
carry `sides`, read: `Camelot/Alchemy.lua`). `[Game]` is `Camelot` by WhatsTraining's own toc, which excludes a file
by `[ExcludeLoadGameType camelot]` (read: `WhatsTraining/WhatsTraining.toc:66`); not verified in game. Since `Pick`
then answers for it while SkillUp is absent, TiboGearRoute's SkillUp entry reads `Provider("Recipes")` (`serves`)
and TiboCraftProfit names its crafting integration by `RecipeRequirement`. TiboCraftProfit reads it only through
its crafting integration (SkillUp loaded and on).

- **Installed**: v12.1.1, `## Interface: 20506, 16001, 11509`, `## LoadOnDemand: 1`, `## Dependencies:
  WhatsTraining` (read: `WhatsTraining_RecipeSources/WhatsTraining_RecipeSources.toc`).
- **Licence**: MIT (read: `WhatsTraining_RecipeSources/LICENSE`).
- **API**: none. It is data in one global, `WhatsTraining_RecipeSourcesData = { sources = s, recipes = {} }` (read:
  `Camelot/Data.lua:1352`), filled by each profession's file (read: `Camelot/Alchemy.lua:1`). There is no version
  and no documentation, so treat the shape as internal.
  - Keyed by recipe spell ID: `RS.data.recipes[row.recipe.spell]` (read:
    `WhatsTraining/Crafting/RecipeSources/Model.lua:432`, `Pins.lua:129`). No pattern item ID is in it.
  - Row (read: `Camelot/*.lua`; 2017 recipes): `{ trainers = { source index... }, vendors = { source index... },
    drops = { { category ("world", "zone", "boss", "specific", "object", "container"), levels, area, method
    ("fishing", "pickpocket"), instance, sources } }, quests = { { name, level, alternatives = { { id, areas,
    starts, ends } } } } }`.
  - Source (read: `Camelot/Data.lua:3-103`): `sources[i] = { kind ("npc", "object", "item", "container"), id,
    name, side ("Alliance", "Horde", nil), places = { { area, map, pins = { x, y } } or { area, map, cells,
    areaWaypoints } } }`.
  - Names are English. WhatsTraining localizes them from `WhatsTraining_RecipeSourcesNames` once it has loaded
    the data (read: `WhatsTraining/Crafting/RecipeSources/Loader.lua:27-33`). A provider that loads the data
    itself must do the same.
  - The files load from `[Game]\Sources.xml` (read: the toc). WhatsTraining has a `Camelot` folder for Forever,
    beside `Vanilla` and `TBC` (read: `WhatsTraining/Classes/`). That `[Game]` is `Camelot` on this client: not
    verified.
- **When the data is there**: only after something calls `C_AddOns.LoadAddOn("WhatsTraining_RecipeSources")`.
  WhatsTraining does so when it first needs it (read: `Loader.lua:22-26`). A provider calls it itself, guarded,
  when first asked (a load mid-session: a hitch), or answers only once the global exists.
- **Errors**: `LoadAddOn` returns false and a reason rather than raising (caller: `Loader.lua:24`). Plain table
  reads otherwise; guard every step, since the shape is internal.
- **Answers**: `Crafting.RecipeSources(spellID)` in SkillUp Forever's shape: `{ itemID, vendors = { { npcID, name,
  zone, usable } }, quests = { { questID, title, usable } }, drops = { { npcID, name, zone, usable, chance } },
  world }` (read: `SkillUpForever/Core/API.lua:1078-1116`).
  - `itemID` would be nil, and it has no drop chance.
  - `zone` would come from `area` through `C_Map.GetAreaInfo`.
  - TiboCraftProfit's `ns.RecipeVendors` reads only `npcID`, `name`, `zone`, `usable`, and drops duplicate vendors
    by name (read: `TiboCraftProfit/Core.lua:2286-2320`), so the names must match QuestieDB's language.
- **Can't answer**:
  - Anything keyed by item ID (`Vendors.Sellers` takes an item).
  - The other `Crafting` functions.
  - `Vendors.Position` could use the `pins` (one map ID, x, y in %), but `Vendors` is keyed by NPC and goes
    through `Live` behind QuestieDB.
- **Surface change**:
  - As a lower-priority `Crafting` provider that has only `RecipeSources`, it is read only while SkillUp Forever is
    not loaded.
  - To fill SkillUp's nil or `"none"`, `Crafting.RecipeSources` must walk `Each` and take the first answer that is
    not nil. Keep the reasons (`"loading"`, `"none"`) as SkillUp gives them.
- **Effort**: medium.
- **Check in game**:
  - That `[Game]` resolves to `Camelot`.
  - `LoadAddOn` from TiboHub while WhatsTraining is loaded and while it is not (it is a `## Dependencies`).
  - What loading it costs.

## 5. The `Inventory` surface: TradeSkillMaster, BagBrother (B2)

**Built** with section 7's providers, Syndicator and DataStore: `TiboHub/Inventory.lua`. What stays open here is
TradeSkillMaster and BagBrother as later providers behind them.

**The surface, as built** (its header has the whole contract):

- `Count(itemID, need)`: the total, each character's entry `{ key, name, me, bags, bank, mail, auctions, equipped }`
  (a place the provider doesn't count left nil), and the set of places it counts; `need.realm`, `need.faction`
  keep this character's realm and faction. Else nil and why: `"unavailable"`, `"loading"`, `"invalid"`,
  `"faction"`, `"failed"`. No guild banks.
- `OnChange(owner, func)`, also once when the provider's data becomes ready; `Key(first, surname, realm)`.
- One provider read whole (`Live()` without a name), so a later provider needs both `Count` and `OnChange`.
- The key: `"<first> <surname>"` where `RegionalUniqueNamesEnabled()` is true, else `"<first>-<realm>"`, the realm
  without spaces or hyphens. Each provider maps its own key to it.

**Its first reader.** TiboCraftProfit's `ns.Owned(itemID)` (the total and `{ [name] = count }`, read:
`TiboCraftProfit/Known.lua`) takes the provider's bags and bank, this character's and the other characters' on
its realm and faction, as its three settings say, and its own record whole when the provider loads, fails or can't
give what a setting on asks (`OwnedFromInventory`). Its own record: this character's bags live, the bank only when
visited, other characters as of their last logout, and only recipe materials.

The character key had to be defined because the addons differ on Forever:

- BagBrother uses `"<name> <surname>"` under a ruleset in place of the realm (`"PvP"`, `"PvE"`, `"Harcore"`
  [sic], `"RP-..."`) (read: `BagBrother/core/api/owners.lua:52-65`).
- SkillUp Forever matches Syndicator's `GetCurrentCharacter()` or `name-realmNormalized` (caller:
  `SkillUpForever/UI/Shopping.lua:43-57`).
- TiboCraftProfit uses `GetUnitName("player")` (read: `TiboCraftProfit/Known.lua:398`).

**TradeSkillMaster:**

- **Installed**: yes, as in section 1.
- **Licence**: as in section 1.
- **API**: public.
  - `GetBagQuantity`, `GetBankQuantity`, `GetAuctionQuantity`, `GetMailQuantity(itemString, character,
    factionrealm)` each return a number, defaulting to the current character (read: `App/API.lua:360-425`).
  - `GetGuildQuantity(itemString, guild)` (read: `:431-440`).
  - `GetPlayerTotals(itemString)` returns `numPlayer` (bags + bank + mail), `numAlts`, `numAuctions`,
    `numAltAuctions` (read: `:457-474`).
  - No function lists characters or factionrealms (read: the whole of `App/API.lua`). TSM gives totals, or counts
    for names known from elsewhere, not a list of characters. The `factionrealm` format on Forever: not verified.
- **When the data is there**: after login (not verified for the other characters' data).
- **Errors**: `factionrealm` without `character` asserts, and a bad item string raises (read: `:363-366`,
  `:535-544`). Use `pcall`.

**BagBrother:**

- **Installed**: v12.1.18, all 7 interfaces including 16001 (read: `BagBrother/BagBrother.toc`).
- **Licence**: "All Rights Reserved" (read: same toc).
- **API**: internals only.
  - The global `BagBrother`: WildAddon's `NewAddon` puts the addon into `_G` under its name (read:
    `libs/WildAddon-1.1/WildAddon-1.1.lua:77-89`, `:173-178`; `core/core.lua:9`).
  - `BagBrother.Owners:Iterate()` lists the owner objects (read: `core/api/owners.lua:103-105`).
  - Saved data: `BrotherBags[realm][id][bag].items[slot] = "<id>"` or `"<item string>;<count>"`, plus `mail`,
    `equip`, `vault`, `money`, `level` (read: `core/features/caching.lua:19-28`, `:256-309`).
  - Its tooltip counts per owner from that cache (read: `core/features/itemTooltips.lua:113-212`). That is the
    logic a provider would reimplement over internals.
  - No auctions in it.
- **When the data is there**: at `PLAYER_LOGIN` (read: `WildAddon-1.1.lua:165`).
- **Errors**: plain table reads; guard every step.

**AHledger** has no inventory function in its API (read: `AHledger/API.lua:91-193`).

- **Answers**: the counts above.
- **Can't answer**: TSM, a character list; BagBrother, auctions.
- **Surface change**: none: a provider each behind Syndicator and DataStore, with `Count` and `OnChange`, mapping
  its keys to `Inventory.Key`. TSM's would need a character list from elsewhere (it has none), BagBrother's
  internals guarded step by step.
- **Effort**: medium each.
- **Check in game**:
  - TSM's counts for another character, and its `factionrealm` string.
  - BagBrother's keys for characters with and without a surname.

## 6. QuestieDB contract 7 (B9)

- **Installed**: QuestieDB 1.1.15, `QuestieDB_Forever.toc`, `## Interface: 16001` (read).
- **Licence**: GPL-3.0 for contributions, with per-file notices taking priority (read: `QuestieDB/LICENSE.md`).
- **API**: `GetLibQuestieDB(contract, addonName, onWarning)` (read: `QuestieDB/src/api.lua:152-163`).
  - `config.contractVersion = 6`, `minSupportedContract = 1` (read: `QuestieDB/src/config.lua:18`, `:23`).
  - There is no contract 7 in the installed QuestieDB. Our provider asks for 6 (read:
    `TiboHub/Providers/QuestieDB.lua:35`, `:45`), the newest there is.
- **When the data is there**: unchanged from today's provider.
- **Errors**: asking for 7 here returns nil and warns the player (read: `api.lua:105-119`, `:159-163`).
- **Answers**: what contract 7 would add: not verified.
- **Can't answer**: n/a.
- **Surface change**: none until a QuestieDB that offers 7 is installed. Then read its `deprecations.lua` and
  `Types/*.t.lua` before raising `CONTRACT`.
- **Effort**: none now.
- **Check in game**: n/a.

## 7. Syndicator and DataStore → `Inventory` (B2)

Below, `DataStore/<Module>/` stands for `DataStore/<Module>/<Module>-main/<Module>/`, the layout of the downloads.

Below, a Syndicator path without a folder is under `Syndicator/Syndicator/`.

**Syndicator:**

- **Installed**: no. Downloaded version 296 from Wago (addons.wago.io/addons/syndicator, release "296", listed
  there for Forever 1.60.1). `## Interface: 120107, 120105, 16001, 50504, 38001, 20506, 11509` (read:
  `Syndicator/Syndicator/Syndicator.toc:1`). The GitHub repository its changelog links
  (github.com/TheMouseNest/Syndicator) answers 404. It tells Forever by interface 16000 to 19999 (read:
  `Core/Constants.lua:18`).
- **Licence**: "All Rights Reserved" (read: `LICENSE:1-3`). Call its API only; copy nothing.
- **API**: the global `Syndicator = { Search, Utilities, API }` (read: `Core/Objects.lua:10-14`); the functions
  are in `API/Main.lua`, each with a comment, and there is no version number.
  - `Syndicator.API.GetInventoryInfoByItemID(itemID, sameConnectedRealm, sameFaction)`, and
    `GetInventoryInfo(itemLink, ...)` for a link (read: `API/Main.lua:4-29`). Both return, or nil before tracking
    is set up (read: `Tracking/ItemSummaries.lua:292-405`, the result `:336-363`):
    - `characters = { { character, realmNormalized, className, race, sex, bags, bank, mail, equipped, void,
      auctions } }`, leaving out the characters the player hides.
    - `guilds = { { guild, realmNormalized, bank } }`.
    - `warband`.
  - `GetAllCharacters()` returns every character's key (read: `API/Main.lua:51-53`). `GetByCharacterFullName(key)`
    returns its saved data (read: `:55-60`). `GetCurrentCharacter()` returns this character's key (read:
    `:80-82`).
  - `IsReady()` (read: `:135-138`); `IsBagEventPending()` (read: `:140-142`).
  - Changes: `Syndicator.CallbackRegistry`, a `CallbackRegistryMixin` (read: `Core/Initialize.lua:4-8`), with
    `BagCacheUpdate`, `MailCacheUpdate`, `EquippedCacheUpdate`, `AuctionsCacheUpdate`, `GuildCacheUpdate`,
    `Ready` and others (read: `Core/Constants.lua:101-119`). It is on the global but not in `API/Main.lua`.
  - The key: where `RegionalUniqueNamesEnabled()` is true, `"<name><separator><surname>-<ruleset>"`, the ruleset
    `"PvP"`, `"PvE"`, `"RP"`, `"RPPvP"` or `"HC"` from the game's rules (read: `Core/Utilities.lua:32-55`); else
    `"<name>-<realm>"` (read: `:56-60`). Which applies on Forever: not verified. In the first case the "connected
    realms" a lookup can be held to are the ruleset alone (read: `:221-224`).
  - SkillUp Forever calls `IsReady`, `GetInventoryInfoByItemID(itemID, true, true)` and `GetCurrentCharacter`
    (caller: `SkillUpForever/UI/Shopping.lua:64-88`).
- **When the data is there**: at `PLAYER_LOGIN` it sets up, fires `Ready`, and `IsReady()` turns true (read:
  `Tracking/Initialize.lua:270-282`).
- **Errors**: `GetInventoryInfo` raises on a bad link (read: `API/Main.lua:10-13`); the delete and hide functions
  assert. Call under `pcall`.
- **Answers**: `Count(itemID, where)` by character for bags, bank, mail, worn and auctions, the guild bank by
  guild, and `Characters()`: the most complete of the inventory addons read here.
- **Can't answer**: the characters the player hides in Syndicator.
- **Surface change**: built: `TiboHub/Providers/Syndicator.lua`, ahead of DataStore. Its `Ready` fires before
  `IsReady()` turns true (read: `Tracking/Initialize.lua:280-281`): the provider counts hearing `Ready` as ready.
  `GetInventoryInfoByItemID` is called under `pcall` too: it indexes saved rows.
- **Effort**: done.
- **Check in game**: the key on Forever (whether `RegionalUniqueNamesEnabled()` is true, its surname separator,
  and the ruleset against BagBrother's and TradeSkillMaster's, section 5); its counts against the bags and bank.

**DataStore:**

- **Installed**: no. Downloaded from the author's GitHub repositories (github.com/Thaoky/<module>), the head of
  `main`: they have no releases and no tags. DataStore f1965f7f5588, DataStore_Containers 79dbe2b318c9,
  DataStore_Mails 2dd7570e90b3, DataStore_Auctions c417ff400c5c, DataStore_Inventory 31c1f545e030, and two more for
  what these need: DataStore_Characters 9585575ecc1b and AddonFactory 9ad42425f4ff. Each toc says version
  2026.10.14 and lists 16001 (read: `DataStore/DataStore/DataStore.toc:1`, `:7`; `DataStore_Containers.toc:1`).
  Characters, Inventory and Mails list `120105, 16001` in their main toc, with their own tocs for Vanilla, TBC,
  Cata and Mists (read: those tocs): Forever loads the same files as retail.
  - Every module needs DataStore and AddonFactory, the author's library (`## Dependencies: AddonFactory,
    DataStore`, read: `DataStore_Containers.toc:8`; DataStore's own: `DataStore.toc:8`). A player has to install
    it too.
  - AddonFactory sets `isForever` and `isMainline` for interface 16000 to 19999 (read:
    `DataStore/AddonFactory/Core/Tools.lua:132-150`), so Forever takes the modules' retail ("mainline") paths:
    bag 5 is counted as a reagent bag (read: `DataStore/DataStore_Containers/DataStore_Containers.lua:553`).
- **Licence**: "All Rights Reserved unless otherwise explicitly stated" (read:
  `DataStore/DataStore/License.txt:1`); AddonFactory "All Rights Reserved" (read:
  `DataStore/AddonFactory/License.txt:2`). Call it; copy nothing.
- **API**: the global `DataStore` (read: `DataStore/DataStore/DataStore.lua:17`), made for other addons to read
  (its README), with no version number and no documentation beyond comments.
  - Module methods are not fields. A lookup finds a method registered under that name; for a character method it
    turns the character key into that module's table of the character, and answers nil for an unknown key (read:
    `DataStore/DataStore/API/Core.lua:65-104`). Methods of `characterIdTables` get the character's ID instead
    (read: `:87-90`, `:225`). While a module is not loaded its methods are nil, so check each before calling.
  - The character key is `"Default.<realm>.<name>"`: `GetRealmName()` and `AddonFactory:GetPlayerName()`, which
    is "first last" when `UnitName` gives a surname, as it does on Forever (read: `DataStore.lua:22-26`;
    `DataStore/AddonFactory/Core/Tools.lua:122-128`).
  - `DataStore:IterateCharacters(callback)` calls `callback(key, id)` for every character recorded (read:
    `DataStore.lua:260-268`); `GetCharacters(realm, account)` returns `{ [name] = key }` for one realm (read:
    `:188-211`); `GetCharacter(name, realm, account)` returns the key, or nil (read: `:160-165`).
  - Counts by item ID, for one character key:
    - `GetContainerItemCount(key, itemID)` returns bags, bank bags, reagent bag (read:
      `DataStore_Containers.lua:541-561`, registered `:623`). The bank's main slots are not in it: they are another
      table, read by `GetPlayerBankItemCount(key, itemID)` (read: `DataStore_Containers/API/PlayerBank.lua:193-199`, `:208`).
      On 16001 (below 11.2) DataStore takes its old-bank path: the main slots of container -1 and bank bags 6 on,
      as many as `NUM_BANKBAGSLOTS` (read: `DataStore_Containers.lua:23-24`, `:172`, `:252-257`), while Syndicator
      reads Forever's bank as character bank tabs (read: `Syndicator/Core/Constants.lua:49-66`).
    - `GetMailItemCount(key, itemID)`: the mailbox, plus mail sent to it from the account's other characters until
      its mailbox is read again (read: `DataStore/DataStore_Mails/DataStore_Mails.lua:224-245`, `:121`).
    - `GetAuctionHouseItemCount(key, itemID)`: the character's own auctions (read:
      `DataStore/DataStore_Auctions/API/Common.lua:32-46`, `:179`).
    - `GetInventoryItemCount(key, itemID)`: what it wears (read:
      `DataStore/DataStore_Inventory/DataStore_Inventory.lua:391-403`).
    - Guild bank: in `DataStore_Containers/API/GuildBank.lua`, not read.
- **When the data is there**:
  - The methods are registered when each module loads (read: `DataStore_Containers.lua:608`). Other characters'
    data come from saved variables.
  - This character's bags are scanned 3 seconds after `PLAYER_LOGIN` (read: `:655-663`), the bank when visited
    (read: `:682`), mail at `MAIL_SHOW` (read: `DataStore_Mails.lua:545`), auctions at the auction house (read:
    `DataStore/DataStore_Auctions/DataStore_Auctions.lua:176-181`).
  - Changes: `AddonFactory:ListenToEvent(scope, "DATASTORE_CONTAINER_UPDATED", callback)` (read:
    `DataStore/AddonFactory/Core/Addon.lua:22-43`; fired at `DataStore_Containers.lua:139`), also
    `DATASTORE_MAILBOX_UPDATED` (read: `DataStore_Mails.lua:162`) and `DATASTORE_AUCTIONS_UPDATED` (read:
    `DataStore_Auctions.lua:126`).
- **Errors**:
  - `Broadcast` calls the listeners without `pcall` (read: `Addon.lua:78-86`), so a provider's error would break
    DataStore's own scan: guard the callback.
  - `GetContainerItemCount` walks `character.Containers` without checking it (read: `DataStore_Containers.lua:547`).
    Call the counts under `pcall`.
- **Answers**: `Count(itemID, where)` by character for bags, bank, mail, auctions and worn; `Characters()` across
  realms through `IterateCharacters`. That is more than TSM (no character list) and BagBrother (no auctions).
- **Can't answer**: anything not seen: the bank as of its last visit, mail as of the last mailbox.
- **Surface change**: built: `TiboHub/Providers/DataStore.lua`, below Syndicator (`priority` -1): bags (the first
  and third answers of `GetContainerItemCount`), mail, auctions and worn items, each while its module is loaded;
  only its own account's characters; the faction of other characters from DataStore_Characters'
  `GetCharacterFaction`, without which `need.faction` answers nil, `"faction"`; `need.realm` answers nil, `"realm"` under regional names or with an empty `ThisRealm` (its realm is `GetRealmName()`'s, which may be empty there, and no ruleset). **No bank**: which of the two bank
  paths above is right on Forever is not seen, and a bank count missing the tabs would be wrong, not short, so it is
  left out until checked in game. With TiboCraftProfit's "In the bank" on (the default), its materials held keep
  their own record while DataStore is the provider.
- **Effort**: done, but the bank.
- **Check in game**:
  - The bank: which containers DataStore fills on Forever (main slots, bags 6 on, character bank tabs), then
    `GetPlayerBankItemCount` and the second answer of `GetContainerItemCount` as the bank.
  - What `GetRealmName()` returns on Forever (BagBrother keys by ruleset instead, section 5).
  - The surname in the key.
  - The retail paths of the bank and reagent bag on Forever.
  - The counts against the bags.

## 8. Mapzeroth → `Travel`, a second provider (B5)

Built (`TiboHub/Providers/Mapzeroth.lua`, not tested in game): `Seconds` from the player only, `Go` in order, and a
new `Travel.Tour` in its own order; `Travel.Has("legs")` false and `Has("tour")` true for it, and TiboCraftProfit's
route handed to it unordered when legs can't be priced (`TiboCraftProfit/Core.lua`, `ns.StartVendorRoute`).

- **Installed**: no. Nothing installed names it (read: a search of the AddOns folder).
  - Downloaded "forever-2.0.0" from CurseForge (project 1417658, file 10349074, `Mapzeroth-forever-2.0.0.zip`,
    labelled there for Forever 1.60.1). Its own build for Forever: `Mapzeroth_Forever.toc`, `## Interface: 16001`,
    `## Version: 2.0.0` (read: `Mapzeroth/Mapzeroth/Mapzeroth_Forever.toc:1`, `:5`).
  - With it, three load-on-demand data addons (`Mapzeroth_NavEasternKingdoms`, `_NavKalimdor`,
    `_NavZephrasIsle`: `## LoadOnDemand: 1`, `## Dependencies: Mapzeroth`, read:
    `Mapzeroth/Mapzeroth_NavKalimdor/Mapzeroth_NavKalimdor.toc:6-7`).
  - It takes Forever's rules for any interface below 20000 (read: `Mapzeroth/Mapzeroth/Constants.lua:127-136`).
- **Licence**: none in the package (read: a search of the download). Call it; copy nothing.
- **API**: the global `MapzerothAPI = { version = 3, MAX_POINTS = 50 }`, documented in its file's header as the
  public API other addons call (read: `Mapzeroth/Mapzeroth/API.lua:3-25`). `MapzerothAddon` is its internal table,
  kept for its own development tools (read: `Core.lua:3-6`): not API.
  - `RouteTo(points, name, options)` returns true, or false and why: "no points", "bad point N", "too many points"
    (read: `API.lua:6-15`, `:52-65`).
    - `points`: `{ mapID, x, y (0 to 1), name }`, or a list of them.
    - Several points are visited in the quickest order unless `options.inOrder` (from version 3).
    - `options.start` starts the trip once planned; `options.onArrive` is called at the trip's end.
    - It opens Mapzeroth's window on the route (read: `UI/Panel.lua:1877-1883`).
  - `TimeTo(points)` gives the seconds from where the player stands, by the quickest route the character has (read:
    `API.lua:17-22`, `:67-90`; seconds: `Journey.lua:118-120`).
    - It returns a list in the points' order, a hole for a point it can't reach, or a number for a single point.
    - Else nil and why: "no points", "bad point N", "too many points", "no position" (in an instance).
    - Each call is one route search (read: `API.lua:20-21`).
- **When the data is there**: its travel graph is built at `PLAYER_LOGIN` (read: `Core.lua:100-108`): ask only
  after it (what an earlier call does: not verified). Without a position `TimeTo` answers "no position" (read:
  `API.lua:70-71`). A continent's walking data is loaded on first use, under `pcall`, in one frame (read:
  `NavGround.lua:194-205`).
- **Errors**: the points are checked, and a bad one is answered, not raised (read: `API.lua:29-50`). Nothing past
  that is guarded: call both under `pcall`, as `Providers/ShortestPathForever.lua` is called.
- **Answers**:

  | `Travel` function | From Mapzeroth | Notes |
  |---|---|---|
  | `Seconds(nil, to)` | `TimeTo({ mapID = to.map, x = to.x / 100, y = to.y / 100 })` | nil: "unreachable"; "bad point": "invalid"; "no position": "unavailable" |
  | `Go(owner, stops)` | `RouteTo(points, owner, { start = true, inOrder = true })` | A stop's `title` as the point's `name` |
  | `Tour(owner, stops)` (new) | `RouteTo(points, owner, { start = true, inOrder = false })` | The tour planner's quickest order (read: `MultiRoute.lua:347-351`); started once planned (read: `UI/Panel.lua:1821-1826`, `:1877-1883`) |

- **Can't answer**:
  - `Seconds(from, to)` with a `from`: `TimeTo` always leaves from the player (read: `API.lua:70`). TiboCraftProfit
    asks from the player for its trips (read: `TiboCraftProfit/Core.lua:2587`), and from every stop to every other
    to order a route before `Go` (read: `:2667-2685`). The only reasons the contract has for "can't say" are
    "combat", "loading" and "unavailable"; on any of them TiboCraftProfit gives up the route and tells the player
    they are on a flight or in a dungeon (read: `:2549-2556`, `:2673-2677`). So with Mapzeroth its routes would
    never be planned, and say so wrongly. (Before the build: the caller now asks `Travel.Has("legs")` first and
    hands the stops over with `Travel.Tour`.)
  - A stop's `note` and `npc`.
- **Surface change**:
  - A second provider of `Travel`, priority below Shortest Path Forever: through `Live` it is read only while that
    addon is not loaded. `Has(api)`: `api.version >= 3`, for `inOrder`.
  - For routes: a way to say that a provider answers only from the player (a new reason, or `Supports("from")`),
    and a `Go` that lets the travel addon pick the order (Mapzeroth's `RouteTo` without `inOrder`). Then the caller
    sends the stops unordered when legs can't be priced.
  - Built as `Travel.Has(capability)` (the provider's `Capable`: `"legs"`, `"tour"`; Shortest Path Forever's says
    `"legs"`) and `Travel.Tour(owner, stops)`, both asking the provider that answers `Seconds`. `Seconds` with a
    `from` answers "unavailable"; before `IsLoggedIn()` "loading"; both calls run under `pcall` in the provider, and
    `Go`/`Tour` refuse in combat.
- **Effort**: small for trips, plus that surface change and the caller's for routes.
- **Check in game**:
  - `TimeTo` against a real trip.
  - `RouteTo` in combat, and with the world map closed.
  - The hitch of a continent's first load.

## 9. DataStore_Crafts → `Crafting.Characters`, `Knows` (B6)

- **Installed**: no. Downloaded from github.com/Thaoky/DataStore_Crafts, the head of `main` (a1e47bdb21b3; no
  releases, no tags), with DataStore and AddonFactory (section 7). `## Interface: 120105, 20506, 11509, 16001`,
  version 2026.10.14 (read: `DataStore/DataStore_Crafts/DataStore_Crafts.toc:1`, `:7`). On Forever its main toc
  loads `DataStore_Crafts_Retail.lua` (read: `:26`), which takes its mainline paths there (section 7).
- **Licence**: "All Rights Reserved unless otherwise explicitly stated" (read:
  `DataStore/DataStore_Crafts/License.txt:1`).
- **API**: through the global `DataStore`, as in section 7.
  - `DataStore:GetProfessions(key)` returns the character's profession tables, `GetProfession(key, name)` one
    (read: `DataStore/DataStore_Crafts/API/Common.lua:76-84`).
  - `DataStore:IsCraftKnown(profession, spellID)` returns true when that profession has the recipe learned; on
    the mainline path it walks the profession's recipes (read: `DataStore_Crafts_Retail.lua:949-962`, registered
    `:995`). Each recipe is stored as one number: its ID with its colour, whether learned, and its rank (read:
    `:830-841`).
  - The IDs are the game's recipe IDs, from `C_TradeSkillUI.GetAllRecipeIDs()`, and of a recipe with ranks only the
    highest the character has is kept (read: `:447-466`): a lower rank's ID answers false.
  - The characters: `DataStore:IterateCharacters` (section 7).
- **When the data is there**: a character's recipes are recorded when its profession window opens
  (`TRADE_SKILL_SHOW`, `TRADE_SKILL_LIST_UPDATE`, read: `DataStore_Crafts_Retail.lua:1031-1035`), then
  `DATASTORE_RECIPES_SCANNED` fires (read: `:478`). A character whose window never opened with DataStore installed
  knows nothing.
- **Errors**: walking a nil profession returns at once (read: `:871-872`). The rest: not verified, so `pcall`.
- **Answers**: `Crafting.Characters()`, the keys from `IterateCharacters`, and `Knows(key, recipeID)`, through each
  of the key's professions and `IsCraftKnown`. Today SkillUp Forever answers them (read:
  `SkillUpForever/Core/API.lua:1120-1140`), and TiboGearRoute reads them (read: `TiboGearRoute/Sources.lua:249-257`).
  - Whether `C_TradeSkillUI`'s recipe IDs on Forever are the IDs SkillUp's `Knows` takes: not verified.
- **Can't answer**: the rest of `Crafting`.
- **Surface change**:
  - Both functions go through `Live`, so DataStore would be read only while SkillUp Forever is not loaded. Merging
    their characters needs those two functions changed.
  - Its character keys must match what the caller passes back: `"Default.<realm>.<first last>"` here, so wait for
    the `Inventory` key decision (section 5).
- **Effort**: medium, plus that surface change.
- **Check in game**:
  - That the retail path records recipes on Forever's profession window.
  - Its recipe IDs against SkillUp Forever's.

## 10. Pawn → `Scores`, a second provider (B1)

- **Installed**: no.
  - Downloaded Pawn 2.14.12 from the author's GitHub releases (github.com/VgerMods/Pawn, release `Pawn-2.14.12`,
    asset `Pawn-2.14.12-Forever.zip`; Wago lists the same version for Forever). `## Interface: 16001`, `## Version:
    2.14.12` (read: `Pawn/Pawn/Pawn.toc:1`, `:3`).
  - On Forever (the game type `camelot` in its toc) it loads Classic's gems and the "Classic" scales, and leaves
    out Ask Mr. Robot (read: `Pawn.toc:40-53`). `PawnCore.IsForever` is any interface from 16001 to 19999 (read:
    `Pawn/Pawn/PawnCore.lua:13-16`).
- **Licence**: Creative Commons Attribution-NonCommercial-NoDerivs 3.0 (read: `Pawn/Pawn/Readme.md:168`,
  `Pawn.lua:3`). Call it; copy nothing.
- **API**: globals, many under a "Pawn API" heading (read: `Pawn/Pawn/Pawn.lua:4987-4989`). No API version: only
  `PawnVersion = 2.1412` (read: `Pawn.lua:10`).
  - `PawnIsReady()` (read: `:4991-4994`).
  - `PawnGetAllScalesEx()` returns `{ { Name, LocalizedName, Header, IsVisible, IsProvider } }`, sorted (read:
    `:5258-5297`).
  - `PawnGetItemData(link)` returns Pawn's item table, or nil (read: `:1357-1361`). It is outside the API heading,
    but the next two take its table.
  - `PawnGetSingleValueFromItem(item, scaleName)` returns the value and the unenchanted value (read:
    `:1728-1753`).
  - `PawnIsItemAnUpgrade(item, doNotRescan)` returns nothing when no upgrade, else `{ { ScaleName,
    LocalizedScaleName, PercentUpgrade (0.15 for 15 %), ExistingItemLink } }`, the item level gained, and the
    scales it is already the best or second best for (read: `:3603-3620`).
  - `PawnGetAllStatValues(scaleName)` returns Pawn's own table of stat values, not to be changed (read:
    `:5183-5185`).
  - `PawnShouldItemLinkHaveUpgradeArrow(link, checkLevel)` is throttled: past its time budget it answers nil
    (read: `:6030-6052`, `:6094`). BagBrother calls it after checking `IsAddOnLoaded("Pawn")` (caller:
    `BagBrother/core/classes/item.lua:313-317`).
  - `PawnAddPluginScaleProvider(name, localizedName, init)` lets another addon add scales (read: `:5742-5760`).
    Forever Leveling BiS exports its weights as Pawn scale strings, and reads nothing of Pawn (read:
    `ForeverLevelingBiS/WeightProfiles.lua:751-830`).
  - The scales on Forever: 29 built-in ones from the "Classic" provider, one per class and spec, named
    `"Classic":<CLASS><spec number>` (read: `ClassicHawsJon.lua:324-590`, `:1430`; `Pawn.lua:5763-5764`, `:5867`).
    Pawn turns automatic scale picking off where specs don't exist, which on Forever they don't (read:
    `Pawn.lua:774-784`; `PawnCore.lua:22`, `:41`). Instead, on a character's first login, if it sees no scale,
    every scale of its class is made visible: all its specs at once, not the one it plays (read:
    `ClassicHawsJon.lua:1401-1410`; `Pawn.lua:4598-4603`). Later it is the player's own setting.
- **When the data is there**: `PawnInitialize` runs at `PLAYER_LOGIN` (read: `Pawn.lua:183-184`), then the scale
  providers (read: `:493`, `:507`). There is no callback when scales or gear change (read: a search of `Pawn.lua`).
- **Errors**: its own failures print a chat line and return nil, they don't raise (read: `PawnCore.lua:154-162`).
  The rest: not verified, so `pcall`.
- **Answers**: `SpecLines` as the visible scales (by default every spec of the class), `Score(item)` from
  `PawnGetSingleValueFromItem`, `Gain` from `PawnIsItemAnUpgrade`. Pawn's gain is a fraction of the worn item's
  score, not points.
- **Can't answer**: `Spec`'s weapon setup, `Weights` in Forever Leveling BiS's stat keys, `Signature`,
  `GainAnyArmor`, wish lists, `Totals`, `OnChanged`.
- **Surface change**:
  - `Scores` asks each function of its first loaded provider that has it (read: `TiboHub/Scores.lua:41-70`). Lines
    from one addon and scores from the other mean nothing, so Pawn must fill a consistent set (`Spec`,
    `SpecLines`, `Score`, `Gain`) at a lower priority, or a `need` must pick the provider.
  - `Scores.ApiVersion` calls `p.ApiVersion(p.Api())` without checking that the function exists (read:
    `TiboHub/Scores.lua:33-37`). A provider without `ApiVersion` raised there when it was the one loaded (checked
    since it was built, below).
  - A caller of `Gain` would need to know the unit: a percentage here.
- **Effort**: medium, plus that surface change.
- **Built** (2026-12-21, `TiboHub/Providers/Pawn.lua`, its header the detail), with no surface change:
  - It defines only `SpecLines`, `Score` and `Signature`, which the Forever Leveling BiS provider defines too, so
    `Live` reads that one for each while its addon is loaded: Pawn is read whole, or not at all.
  - `SpecLines`: the visible scales, no `setup`; line 1 (and line nil) is Pawn's first visible scale, not a main
    spec. `Score`: `PawnGetItemData` then `PawnGetSingleValueFromItem`, nil for `offHand`. `Signature`: the
    character and each visible scale's `PawnGetAllStatValues`, since nothing fires `OnChanged`; a scale's
    normalization is internal to Pawn and not in it.
  - Not answered: `Gain` (`PawnIsItemAnUpgrade` answers nothing for gear that is no upgrade, where `Gain`'s nil means
    gear the line can't wear, and has no `later`), `Spec`, `Weights` and the rest.
  - `Scores.ApiVersion` checks for the provider's `ApiVersion` first (read: `TiboHub/Scores.lua:34-38`).
  - **Stopped before TiboGearRoute**: its planner tests `Gain ~= nil` as "can wear" and asks `later` (read:
    `TiboGearRoute/Core.lua:485-491`, `:657`, `:694`), and places weapons by the line's setup (`GroupsOf`,
    `:133-143`). From Pawn a route would be wrong, not poorer. Its Addons entry for scores reads the provider of `Spec`
    (`serves`), so with only Pawn it says Forever Leveling BiS is missing and plans nothing.
- **Check in game**: scores against Forever Leveling BiS's for the same item; that Pawn's item data is there for an
  item the game has loaded (`PawnGetItemData` parses a tooltip); no chat line from Pawn while TiboHub asks.

## 11. AtlasLoot → `Dungeons` (B4)

- **Installed**: no, not in either flavour.
  - Several forks are built for Forever; the original (github.com/Hoizame/AtlasLootClassic) was last released in
    2023. Downloaded sliccer's "AtlasLoot Classic Forever" from CurseForge (project 1422985, file 10484366,
    `AtlasLoot-Classic-Forever-1.7.6-211226-16001.zip`, labelled there for Forever 1.60.1). Its toc says `##
    Version: v1.7.4`, not 1.7.6 (read: `AtlasLoot/AtlasLootClassic/AtlasLootClassic_Forever.toc:1`, `:40`).
  - Another fork, okrahtv's "AtlasLootClassic Continued" (CurseForge project 1270310), was not read. Which one
    players have: not verified.
  - The folder is `AtlasLootClassic`, as SkillUp Forever names it, plus load-on-demand modules:
    `AtlasLootClassic_DungeonsAndRaids`, `_Crafting`, `_Data`, `_Factions`, `_PvP`, `_Collections`, `_BiS`,
    `_Options` (`## LoadOnDemand: 1`, read: their tocs).
  - It treats project 18 as Classic (`WOW_PROJECT_CAMELOT or 18`, read: `AtlasLoot/AtlasLootClassic/Init.lua:93-95`).
- **Licence**: GPL-2.0 (read: `AtlasLoot/AtlasLootClassic/LICENSE:1-2`).
- **API**: the global `AtlasLoot` (read: `Init.lua:28`), with no documented API and no version for other addons.
  - The three calls SkillUp Forever makes are there, as it uses them (caller:
    `SkillUpForever/Integrations/AtlasLoot.lua:16-71`):
    - `AtlasLoot.Data.Recipe.GetRecipeForSpell(spellID)` returns the recipe's item ID (read:
      `AtlasLoot/AtlasLootClassic/Data/Recipe.lua:2489-2494`, `:2529-2531`).
    - `GetRecipeData(itemID)` returns `{ profession, skill, spell }` (read: `:12-13`, `:2503-2505`).
    - `AtlasLoot.Data.Droprate:GetData(npcID, itemID)` returns a percentage, or nil (read:
      `Data/Droprate.lua:22-25`). Its data is in the dungeon module (read:
      `AtlasLoot/AtlasLootClassic_DungeonsAndRaids/droprate.lua:1-3`), so nil until that has loaded.
  - Dungeon loot is in the dungeon module's tables, registered with `AtlasLoot.ItemDB:Add` and read back with
    `ItemDB:Get("AtlasLootClassic_DungeonsAndRaids")` (read: `ItemDB/ItemDB.lua:92-116`). An entry (read:
    `AtlasLoot/AtlasLootClassic_DungeonsAndRaids/data.lua:275-330`):
    - `{ name, MapID, InstanceID, ContentType, LevelRange, items = { { name, npcID, Level, [difficulty] = {
      { slot, itemID }, ... } } } }`.
    - Forever's own items sit in the same lists, after a heading row (`{ 16, "INV_Box_01", nil, AL["Forever"] }`).
    - A boss whose drop starts a quest is marked `specialType = "quest"` (read: `:2358`).
    - Quest rewards are item lists with no quest ID (read: `:1967-1975`).
    - Trash has entries of its own (read: `:489-490`).
    - Faction: the two factions are difficulties, so an entry can hold a loot list per faction (read: `:32-36`,
      `:105-111`). That is whose loot it is, not `Dungeons`' "inside that faction's city".
    - `LevelRange = { entry level, low, high }`: the first is shown only as the "minimum entry level" (read:
      `AtlasLoot/AtlasLootClassic/ItemDB/ItemDB.lua:19-20`, `:514-520`).
    - 45 entries in `data.lua` by content type: 25 dungeons, 9 Forever dungeons, 3 Forever raids, 2 raids of 20
      and 6 of 40 (read: a search for `ContentType =`; Forever's types `:27-28`).
    - `forever.lua` is in the module but no toc lists it (read: the module's tocs).
  - Its loader: `AtlasLoot.Loader:LoadModule(name, onLoad)` calls `C_AddOns.LoadAddOn`, and in combat waits until
    combat ends (read: `AtlasLootClassic/Loader.lua:17-18`, `:151-205`).
- **When the data is there**: the core and the recipe table at load; the loot and drop rates only once the dungeon
  module is loaded, by the player opening AtlasLoot or by a provider.
- **Errors**: plain table reads, an internal shape: guard every step.
- **Answers**: `Dungeons.Journal`'s `loot[id]`: `dungeon`, `boss`, `from` (`LevelRange`'s low), `bossLevel`, `trash`.
  Raids the same way.
- **Can't answer**: `quests`, `questDungeon`, prerequisites, `Chains` and `QuestIndex`: no quest IDs. Nor
  `randomSuffix`.
- **Surface change**: `Dungeons.Journal`, `Raids`, `Chains` and `QuestIndex` read `Registry.Pick("dungeons")`
  only, whole, with no merging (read: `TiboHub/Dungeons.lua:41-86`). A second provider is read only while Dungeon
  Journal is not loaded, and a higher-priority one without `QuestIndex` would blank that function. Taking loot
  from AtlasLoot and quests from Dungeon Journal needs `Journal` to merge per field.
- **Effort**: large.
- **Check in game**:
  - Loading the dungeon module from TiboHub, out of combat.
  - Its item lists against Dungeon Journal's for a few dungeons.

## 12. MaxDps → `Rotation` (B7)

- **Installed**: no. Downloaded v11.4.6 from the author's GitHub releases (github.com/kaminaris/MaxDps, release
  `v11.4.6`, asset `MaxDps-v11.4.6-forever.zip`; Wago lists it for Forever). `## Interface: 16001`, `## Version:
  v11.4.6` (read: `MaxDps/MaxDps/MaxDps.toc:3`, `:5`).
  - It tells Forever by `WOW_PROJECT_ID == WOW_PROJECT_CAMELOT` (read: `MaxDps/MaxDps/Core.lua:31`, `:78-80`).
- **Licence**: "All Rights Reserved" (read: `MaxDps/MaxDps/LICENSE:1-3`).
- **API**: the global `MaxDps`, an AceAddon (read: `Core.lua:1-6`), with no documented API for other addons.
  - The core holds no rotation. It loads the class module, the addon `MaxDps_<Class>` (read: `Core.lua:1018-1054`),
    or the player's custom rotation (read: `:980-1015`). Class modules are other addons, not downloaded: their
    GitHub releases have a Forever build (read: the release lists of github.com/kaminaris/MaxDps-Warrior, v11.2.22,
    and MaxDps-Mage, v11.2.18, each with a `-forever.zip` asset; the other classes' not checked).
  - The spec on Forever comes from LibSpecialization, as a talent tree index (read: `:966-973`).
  - The next spell: a repeating timer calls the module's `NextSpell` (read: `:305-306`, `:761-773`), and the
    answer, `MaxDps.Spell`, is shown by glowing the action buttons that hold it and by its own spell frame (read:
    `:859-864`). Others hear of it only through WeakAuras: `WeakAuras.ScanEvents("MAXDPS_SPELL_UPDATE", spell)`,
    while WeakAuras is loaded (read: `:865-867`).
  - Cooldowns: `MaxDps:GlowCooldown(spellID, condition)`, called by the modules, sets `MaxDps.Flags[spellID]` and
    sends `MAXDPS_COOLDOWN_UPDATE` the same way (read: `Buttons.lua:1015`, `:1114-1127`).
  - Buttons: it scans the game's and known bar addons' buttons itself (read: `Buttons.lua:481-501`).
    `MaxDps:AddButton(spellID, button)` adds one, but each scan starts over (read: `:279-295`, `:488-494`).
- **When the data is there**: it starts on `LOADING_SCREEN_DISABLED`, or on entering combat when its option says
  so (read: `Core.lua:662-684`).
- **Errors**: the module's `NextSpell` runs under `xpcall` (read: `Core.lua:761-762`). `InitRotations` calls
  `C_AssistedCombat.IsAvailable()` unguarded (read: `:954`). Whether Forever has `C_AssistedCombat`: not
  verified. `Rotation`'s tree and diagnostic functions ask the first provider even when its addon is not loaded
  (read: `TiboHub/CLAUDE.md`), so a provider must guard each of its own calls.
- **Answers**: at most `"Primary"`'s spell, by hooking or polling `MaxDps.Spell` (internals), and `Spec`.
- **Can't answer**:
  - `"Defensives"` and `"Interrupts"`: MaxDps has no such displays, only cooldown flags.
  - `SetSpec`.
  - `RegisterButtons`: there is no source of keys a caller can give it.
- **Surface change**: `Rotation` is shaped around Hekili's listener and its displays (read:
  `TiboHub/Rotation.lua:4-112`, `TiboHub/Providers/Hekili.lua:1-12`). A MaxDps provider would fill `Subscribe` for
  one display only, and only from internals, with no event of its own.
- **Effort**: large, and a fragile result.
- **Check in game**: whether a class module exists for Forever and runs.
