# TiboHub

A World of Warcraft addon (Forever client, interface 16001) for addon authors: one place to read other addons'
data. Each kind of data is a *surface*, the same functions whichever addon has the data, so an addon that reads
prices through TiboHub works with any price addon TiboHub knows, and a new one is added here once for all of them.

It has no window, no commands and no settings. Players only install it when an addon needs it.

## Surfaces

| Surface | Gives | Read today from |
|---|---|---|
| `TiboHub.Prices` | auction house prices and when they were seen, by item or by link, item variants with random suffixes, its prices day by day, and what an item is worth disenchanted; who gave an item's price (and whether it dates its prices, or it is from the addon's bundled table), and the credit line it asks for | Auctionator; for an item's price alone, then TradeSkillMaster (with its desktop app's data) and AHledger |
| `TiboHub.Scores` | the player's specs, stat weights, item scores and upgrades, enchants' scores, how often an item drops, wish lists, and how close their gear is to best in slot | Forever Leveling BiS; while it is not loaded, Pawn (its visible scales as spec lines and an item's score on each, no main spec, weapon setup, weights or gains) |
| `TiboHub.Crafting` | professions, recipes, their skill-up colours, what they need and where their patterns come from, and shopping lists | SkillUp Forever; where patterns come from also What's Training?'s recipe sources, for a recipe SkillUp has no answer for |
| `TiboHub.Items` | the game's items: their IDs, names and required levels, who drops them, the quest or spell an item gives, and the quests that use it (and whether that knows every quest) | QuestieDB |
| `TiboHub.Quests` | the quests that give an item, what each asks for, the quests it needs first and those that need it, and its kind (class, profession, holiday) | QuestieDB |
| `TiboHub.Vendors` | the NPCs that sell an item, who they are, where they stand and what they do (vendor, trainer...); `List`: everyone known to sell an item or a recipe's pattern | QuestieDB; `List` also the crafting addons' recipe sources |
| `TiboHub.Dungeons` | dungeon loot, dungeon quests and the list of dungeons, the same for raids and quest chains, and which quests are a dungeon's or lead to one | Dungeon Journal |
| `TiboHub.Rotation` | the spell a rotation helper recommends now, in three displays (`"Primary"`, `"Defensives"`, `"Interrupts"`), the talent tree it settled on, and the buttons your addon gives it, whose keys it shows | Hekili Forever |
| `TiboHub.Skins` | skins for your buttons and icons, in a group of yours the player sets up in the skinning addon | Masque |
| `TiboHub.AuctionHouse` | what an auction addon does beyond prices: its auction duration, its scans' auctions, searching an item through its queue, starting a scan, shopping lists and its own search, each asked with `Has(capability)` | Auctionator |
| `TiboHub.Sales` | how fast an item sells on this auction house and what it usually goes for (medians over 7 and 30 days), and the addon's credit line; and `Evidence`: every sales addon's numbers for an item at once (sold a day, sale rate, what one sells for on average, listed, each labelled with its addon and whether it is this auction house's, the region's (per auction house, averaged over the region's) or the player's own auctions') | AHledger; `Evidence` also TradeSkillMaster (the region's, with its desktop app's data, and the player's own share sold over 180 days) |
| `TiboHub.Ledger` | the player's auction house and vendor trades on this realm, as one log (`Load` readies it a piece at a time, as it may be long to unpack), a call when it grows, and an item's all-time totals | Journalator (the totals with Journalator_Statistics) |
| `TiboHub.Glow` | highlight marks around a frame (`"pixel"` dashes, the `"glow"` of spell alerts, a `"proc"` burst), under your addon's name | LibCustomGlow-1.0, when an addon has loaded it |
| `TiboHub.AuctionTabs` | a tab of your addon's own in the auction house's window | LibAHTab-1-0, when an addon has loaded it (Auctionator, TradeSkillMaster) |
| `TiboHub.Travel` | how long it takes to get somewhere, and guidance through a list of places, in their order or, with `Has("tour")`, in the quickest; `Has("legs")` says whether it measures from any place or only from where the player stands | Shortest Path Forever; while it is not loaded, Mapzeroth (only from where the player stands, and orders a tour itself) |
| `TiboHub.Inventory` | how many of an item each of the account's characters holds, in its bags, bank, mailbox, auctions and worn (whichever the addon counts), on this realm and faction or the whole account, by one character key whichever addon answers, and a call when the counts change | Syndicator; while it is not loaded, DataStore (bags, mail, auctions and worn items, each with its module; no bank) |
| `TiboHub.Lists` | a shopping list as the line of text an addon takes pasted, and the command that opens where to paste it | AHledger (0.15 on) |
| `TiboHub.CraftCost` | what one item made by a recipe costs in materials | an addon that prices crafts and registers itself |
| `TiboHub.GearPlan` | who plans to wear an item, and at what level; the planned items a quest rewards | an addon that plans gear and registers itself |

Each function is described in its file's comments (`Prices.lua`, ...). While none of a surface's addons is
installed, its functions answer nil, or empty.

## What is there, and what is missing

Ask by *feature*, never by addon: `"prices.Age"` is the function `Prices.Age`, `"travel.legs"` a capability of a
surface that has them (`AuctionHouse`, `Travel`), `"prices"` the surface itself.

- `TiboHub.Has(feature)`: true when an addon answers it (then `"loading"` while that addon's data is still coming, for
  those that tell); or false and why: `"absent"`, `"disabled"` (installed, not loaded), `"old"`, `"unsupported"`
  (loaded, and can't do it) or `"unknown"` (no such feature: misspelt, or an older TiboHub).
- `TiboHub.Source(feature, skip)`: who gives it, else the first addon that would, to tell the player what to install:
  `{ key, name, surface, state, version, apiVersion, credit }`. `SourceKey` gives its key, name and state as values,
  without making a table. `skip`: a set of addons to leave out, for a caller whose player switched one off.
- `TiboHub.Sources(feature)`: every addon that gives it, or would, in the order they are asked.
- `TiboHub.Features()`: every feature, `{ [feature] = true or false }`.
- `TiboHub.OnFeatures(owner, func)`: calls `func(changed)` when one comes or goes (an addon loaded on demand).

```lua
if TiboHub.Has("prices.Age") then
    -- Prices.Age can answer
else
    local source = TiboHub.Source("prices.Age")
    label:SetText("Install " .. source.name .. " to see how old a price is.")
end
```

A feature says that an addon answers, not that it knows an item: that is still the function's nil.

Every surface also has `Status(need)`, `Ok(need)`, `Version()`, `Statuses(need)` and `Provider(name)`
(`Registry.Surface`), about the addon it reads first, which need not be the one a function is answered by.

## Using it from an addon

Declare it in your `.toc`, so the game loads it first:

```
## Dependencies: TiboHub
```

(or `## OptionalDeps: TiboHub`, and check that `TiboHub` exists before using it). Then read a surface:

```lua
if TiboHub.Has("prices.Price") then
    local copper = TiboHub.Prices.Price("MyAddon", 2589) -- the lowest price seen for Linen Cloth, or nil
end
```

Calls that name a caller, like `Prices.Price`, `AuctionHouse.MakeList` or `Glow.Start`, take your addon's own name. `Rotation.Subscribe` keeps one
subscriber at a time: a second one takes the place of the first. Errors of the addon behind a surface are
not caught: wrap a call in `pcall` if you want them caught. `Sales.Evidence` and `Vendors.List` are the exceptions:
they skip an addon that errors, so that the others' answers still come.

## Adding a provider

A provider is one file, `Providers/<Addon>.lua`, the only one that names that addon's globals. It is a table with
`key` (the addon's folder name), `name` (its name for players), `Api()` (its API, or nil while it is not loaded)
and, optionally, `Has`, `Old` and `ApiVersion` (see `Registry.lua`), plus the surface's functions over that API.
It ends with `TiboHub.Registry.Add("<surface>", provider)` and is listed in `TiboHub.toc` after the surfaces. A
provider may fill only some of the surface's functions, and say which with `Supports(name)`; with `priority` (a
number, default 0) it is tried before the providers with a lower one; with `Loading()` it says its data is not in
yet.

How the providers' answers become the surface's is in the rules its file gives `Registry.Surface`, which the features
read too. By default a function is answered by the first provider, by priority and then in `.toc` order, whose addon
is loaded and that has that function; one too old for its provider never hides the next.

- `fill`: the next provider is asked when one answers nil, never past `"loading"`: what is asked by the game's own
  IDs (an item's price, listed count and history; a recipe; an item, a quest, a vendor).
- `whole`: the first loaded provider answers everything, since two addons' answers don't compare or add up: `Scores`,
  `Inventory`, `Dungeons`, `Travel`, `Rotation`, `Glow`.
- `with`: by the provider that answers another function: `Sales.Credit` goes with `Sales.Row`, `Crafting.Knows` with
  `Characters`.
- Work of the surface's own over several: `Prices.Age`, `Source` and `Credit` ask only the provider whose price
  `Prices.Price` answers (`Source` also gives its `Bundled(caller, itemID)`, if it has one: true for a price from data
  shipped with its addon); `Sales.Evidence` asks every loaded one (its `Evidence(itemID)`, or else its row; a provider
  whose numbers are not this auction house's gives only `Evidence`); `Vendors.List` joins the vendor data's sellers
  and the recipe sources' in one list; `Prices.Usual` is the middle of an item's daily lowest prices.

An auction house provider answers `AuctionHouse.Has` with `Capable(capability)`: true, or false and
what is missing; without it every capability is missing.

An addon that has a surface's data can also register itself, from its own files: the same table and the same
`TiboHub.Registry.Add`, with its own folder name as `key`, and no file here. `CraftCost` and `GearPlan` are filled
only that way. Add your table once your addon loads (TiboHub is then loaded, if you depend on it), and answer nil
from `Api()` until your data is ready.

## License

GPL-3.0-or-later (`LICENSE`). Parts are adapted from MIT-licensed code; its notice is in `NOTICE`.
