# Architecture

## Who depends on whom

```
TiboCraftProfit ─┐
TiboGearRoute   ─┤
TiboRoleBind    ─┤
TiboHekiliPacks ─┼─> TiboKit    (the look: required by all six, `## Dependencies`)
TiboQoL         ─┤
!TiboTips       ─┘

TiboCraftProfit ─┐
TiboGearRoute   ─┼─> TiboHub    (other addons' data: required by the three that read a surface)
TiboRoleBind    ─┘
TiboQoL         ···> TiboHub    (optional, `## OptionalDeps`: only its quest leftovers, quest types and disenchant button read it)
```

No Tibo addon depends on another one, only on the kit and the hub; what one reads of another goes through a hub
surface the other registers itself on (below). TiboQoL loads and works without TiboHub: its
quest leftovers module (`QuestItems.lua`) looks the global `TiboHub` up only when its window opens, and reads
`Items.QuestUses`, `QuestUsesComplete` and `TeachesSpell`, `Quests.Rewarding`, `Get`, `RaceMask` and `MaskAllows`,
and `Prices.Price` (with `Available`, `Status` and `Ok` to say what is missing); its quest types module
(`QuestTypes.lua`), the same way, reads `Quests.Get`, `Sort` and `Followups`, `Dungeons.QuestIndex` and
`Scores.Gain` (with `Quests.Available` and `Status`, `Dungeons.Available` and `Status`), and `GearPlan.Quest`: a tag
on the row of a quest whose reward a kept gear route uses, and "Abandon all" leaves such quests out; its disenchant
button (`Disenchant.lua`) reads `GearPlan.Item`, to warn in its tooltip of an item a kept gear route uses. TiboKit
and TiboHub name none of them, and neither depends on the other. The two links that are not in any `.toc`:

- `wow-fight-review` reads TiboRoleBind from the game folder: the `first = ...` entries of `ClassData/*.lua`
  (`server.js`) and the rows `Record.lua` saves in `TiboRoleBindCharDB.record` (`lib/hekili.js`). Changing either
  format means changing the viewer.
- The offline tools of every addon load TiboRoleBind's game mock (see [checking.md](checking.md)).

`!TiboTips` stands apart: it depends on the kit alone (`## Dependencies: TiboKit`, for its windows; not the hub),
and no Tibo addon depends on it. The game loads a dependency first, so TiboKit loads before it, and its folder's `!`
makes the game load it before every other addon, so that it can wrap the game's three tooltip callback
registrations (`TooltipDataProcessor.AddTooltipPostCall`, `AddLinePreCall`,
`AddLinePostCall`): it notes which addon folder registers each callback, from the call stack, and skips the
callbacks of an addon the player switches off in its window, whole or for one kind of tooltip; while that window
shows it reads the lines each callback adds to the main tooltips, to show who added which; with labels on, it signs
what each addon's tooltip post-call adds with the addon's folder name; a line the player hides, by its text, it blanks
when the tooltip shows and closes the gap it leaves (`Lines.lua`). It reads no addon's data and names none in its code: the folders it
lists are found while the game runs. TiboKit registers no tooltip callback, so the one addon loaded before it
escapes nothing (seen in game, 2026-12-20) ([../!TiboTips/CLAUDE.md](../!TiboTips/CLAUDE.md)).

## TiboKit

- **Look and widgets** (`Theme.lua`, `Widgets.lua`, `Window.lua`, `Inputs.lua`, `List.lua`, `Hex.lua`,
  `Minimap.lua`): drawn with colour textures, no image files of its own and no game templates (the minimap button uses the
  game's own ring and background textures). Widgets keep no state:
  what they report goes to the callbacks their creator gives.
- **Windows** (`Window.lua`): `Kit.Shell` builds every Tibo window, and the kit alone decides its scale and its
  place: fitted to the screen, kept on it, reopened where the player left it; with `resize`, which every Tibo
  window has, its size too: its base size (or with `auto` one taken from the screen) until the player changes it
  with a grip, on both axes, remembered. See [style-ui.md](style-ui.md).
- **Language** (`Window.lua`): `Kit.Language()`, the language every Tibo addon shows its texts in (the player's
  choice on the Look card, else the client's), which each addon's `Locale.lua` reads as its files load.
- **`/tibo`** (`Commands.lua`): `Kit.AddCommand(name, usage, help, run)` adds `/tibo <name>`. `Window.lua`
  adds `scale` and `theme`, `Check.lua` adds `check` (what the game answers, for the offline checks:
  [checking.md](checking.md)), TiboHekiliPacks adds `hekili`, TiboQoL adds `qol` and `rested`.

TiboKit is the look only: it reads no other addon.

## TiboHub

A standalone addon (not a LibStub library) whose only global is `TiboHub`, published for any addon to use, Tibo or
not. It depends on nothing, TiboKit included, and has no saved variables.

- **Surfaces**: what an addon reads from other addons, each kind behind one interface: `TiboHub.Prices`, `.Scores`,
  `.Crafting`, `.Items`, `.Quests`, `.Vendors`, `.Dungeons`, `.Rotation`, `.Skins`, `.AuctionHouse`, `.Sales`,
  `.Ledger`, `.Glow`, `.AuctionTabs`, `.Travel`, `.CraftCost`, `.GearPlan`, `.Inventory`, `.Lists` (one file each). Each function answers
  nil, or empty, while none of its surface's *providers* is loaded; how several are combined (the first that has it,
  the next when one doesn't know, one alone for everything) is in the rules each surface gives `Registry.Surface`. A
  provider may fill only some of its surface's functions.
- **Features** (`Features.lua`): what the hub can answer now, as flags: `TiboHub.Has("prices.Age")`, with the reason
  when not; `Source` and `Sources` name who gives it or would, `OnFeatures` tells when one comes or goes. An addon
  asks by feature and never by the addon behind it: a text that names that addon takes the name from `Source`.
- **Providers** (`Providers/*.lua`): one file per outside addon, the only one that names its globals (one
  exception, under the table below).
  `Registry.lua` holds the providers and their state in one schema (`TiboHub.Registry`). Swapping an outside addon
  for another is one new provider file, listed in `TiboHub.toc`. Every lookup is lazy: TiboHub loads before or
  after the addons it reads.
- **Providers that register themselves**: `.CraftCost` and `.GearPlan` have no file in `Providers/`. The addon that
  has the data registers itself from its own `Hub.lua` (`TiboHub.Registry.Add`), so the hub names it nowhere, and an
  addon outside this repository could fill the same surface.

## What Tibo addons read from each other, through TiboHub

| Surface | Given by (its `Hub.lua`) | From | Read by |
|---|---|---|---|
| `TiboHub.CraftCost` (`Recipe`: one item of a recipe, in copper) | TiboCraftProfit | `ns.CraftCost` in `Core.lua`: vendor materials with Bartering, the sub-crafts this character knows, the yield | TiboGearRoute's crafts' costs (`CraftCost` in `Sources.lua`), before its own sum |
| `TiboHub.GearPlan` (`Item`, `Quest`: who plans to wear an item, a quest's planned rewards) | TiboGearRoute | the routes kept per character (`Others.lua`) | TiboQoL's quest types (`GearPlan.Quest`) and disenchant button (`GearPlan.Item`) |

Each reader works as before without the addon that gives: the surface answers nil.

## The one file that reads each outside addon

Every outside addon is read through TiboHub, one provider file each.

| Outside addon | Read in | As |
|---|---|---|
| Auctionator | `TiboHub/Providers/Auctionator.lua` | `TiboHub.Prices`, `.AuctionHouse` (`ns.Adapters.Market` in `TiboCraftProfit/Core.lua`, `ns.Market` in `TiboGearRoute/Data.lua`) |
| Forever Leveling BiS | `TiboHub/Providers/ForeverLevelingBiS.lua` | `TiboHub.Scores` |
| Pawn, through its global functions (no API version) | `TiboHub/Providers/Pawn.lua` | `TiboHub.Scores`, after Forever Leveling BiS, so only while it is not loaded: `SpecLines` (its visible scales), `Score` and `Signature` only. TiboGearRoute does not plan from it (no main spec, weapon setup or gain for gear that is no upgrade): it asks for `scores.Spec` (`KINDS` in `TiboGearRoute/Sources.lua`) |
| SkillUp Forever | `TiboHub/Providers/SkillUpForever.lua` | `TiboHub.Crafting` |
| AHledger | `TiboHub/Providers/AHledger.lua` | `TiboHub.Sales` (`ns.Adapters.Pace` in `TiboCraftProfit/Core.lua`); `TiboHub.Prices`, `Price` only (its `minBuyout`), after Auctionator and TradeSkillMaster, with its credit line (`Prices.Credit`) and whether a price is from its bundled table (`Prices.Source`'s `bundled`); `TiboHub.Lists`, the line its `/ahl list import` takes (`ns.Adapters.Lists` in `TiboCraftProfit/Core.lua`) |
| TradeSkillMaster, through `TSM_API` (its market data from its desktop app, through TradeSkillMaster_AppHelper) | `TiboHub/Providers/TradeSkillMaster.lua` | `TiboHub.Sales`, `Evidence` only, two provider tables: the region's sold a day per auction house, sale rate and average sale price, and the player's own sale rate over 180 days (TSM's Accounting, kept in game); `TiboHub.Prices`, `Price` only (`DBMinBuyout`), after Auctionator |
| Journalator, and its optional Journalator_Statistics through Journalator's API | `TiboHub/Providers/Journalator.lua` | `TiboHub.Ledger` (`ns.Adapters.Ledger` in `TiboCraftProfit/Core.lua`) |
| QuestieDB, through `GetLibQuestieDB` (an older one through its globals) | `TiboHub/Providers/QuestieDB.lua` | `TiboHub.Items`, `.Quests`, `.Vendors` (`ns.Catalog`, `ns.QuestSource`, `ns.VendorSource` in `TiboGearRoute/Data.lua`; `.Vendors` also by `ns.RecipeVendors` in `TiboCraftProfit/Core.lua`) |
| Dungeon Journal | `TiboHub/Providers/DungeonJournal.lua` | `TiboHub.Dungeons` (`ns.DungeonSource` in `TiboGearRoute/Data.lua`) |
| Hekili Forever | `TiboHub/Providers/Hekili.lua` | `TiboHub.Rotation` (`ns.Recommender`, `ns.SpecProvider` in `TiboRoleBind/Recommendations.lua`) |
| Masque | `TiboHub/Providers/Masque.lua` | `TiboHub.Skins` (the overlay's icons, `ns.SkinIcon` in `TiboRoleBind/Integrations.lua`) |
| LibCustomGlow-1.0 (a library some addon loads, e.g. Hekili Forever) | `TiboHub/Providers/LibCustomGlow.lua` | `TiboHub.Glow` (the overlay's highlight marks, `ns.Glow` in `TiboRoleBind/Integrations.lua`) |
| LibAHTab-1-0 (a library Auctionator and TradeSkillMaster load) | `TiboHub/Providers/LibAHTab.lua` | `TiboHub.AuctionTabs` (`TiboGearRoute/AuctionTab.lua`) |
| Shortest Path Forever | `TiboHub/Providers/ShortestPathForever.lua` | `TiboHub.Travel` (the Resell view's trips and route, `TiboCraftProfit/Core.lua`) |
| Mapzeroth, through `MapzerothAPI` (version 3 on) | `TiboHub/Providers/Mapzeroth.lua` | `TiboHub.Travel`, after Shortest Path Forever, so only while it is not loaded: `Seconds` only from where the player stands (`Has("legs")` false), `Go`, and `Tour` in its own order (the Resell view's trips, and its route handed over unordered, `TiboCraftProfit/Core.lua`) |
| Syndicator, through `Syndicator.API` (no API version; its licence: call it, copy nothing) | `TiboHub/Providers/Syndicator.lua` | `TiboHub.Inventory`: every character's bags, bank, mail, auctions and worn items, by the surface's one character key (the materials you hold, `ns.Owned` in `TiboCraftProfit/Known.lua`, through the inventory integration) |
| DataStore, its modules DataStore_Containers, _Mails, _Auctions, _Inventory and _Characters, each optional (no API version; its licence: call it, copy nothing) | `TiboHub/Providers/DataStore.lua` | `TiboHub.Inventory`, after Syndicator, so only while it is not loaded: bags, mail, auctions and worn items, no bank (its bank path on Forever is not seen); the faction of other characters only with DataStore_Characters, and their realm not under regional names (its realm is `GetRealmName()`'s, no ruleset) (the same reader) |
| What's Training?'s recipe sources (WhatsTraining_RecipeSources, load-on-demand data of WhatsTraining, read from its global `WhatsTraining_RecipeSourcesData`; loaded by the provider when first asked) | `TiboHub/Providers/WhatsTraining.lua` | `TiboHub.Crafting`, `RecipeSources` only, after SkillUp Forever (`ns.PatternWhere`, `ns.RecipeVendors` in `TiboCraftProfit/Core.lua`, through the crafting integration; patterns to learn in `TiboGearRoute/Sources.lua`) |

One provider names a second addon: `Journalator.lua` listens on Auctionator's `EventBus` for Journalator's own
`LogsUpdated`, which Journalator fires only there, and only while Auctionator is loaded.

Code outside these files asks a surface or seam what it can do, never which addon is behind it. Two exceptions:

- TiboHekiliPacks, which exists to rewrite Hekili's priorities and names Hekili in every file (a required
  dependency).
- LibDataBroker-1.1, read directly by `TiboRoleBind/Integrations.lua` (its broker launcher): the library is itself
  the shared standard for broker bars, not another addon's data, so there is nothing for a surface to hide.

Data copied from another addon is not reading it: `TiboQoL/FlightData.lua` is OpenMap's flight table (MIT, its
notice in `TiboQoL/NOTICE`), copied once into the repository; TiboQoL reads no other addon while the game runs
but TiboHub, from its quest leftovers, quest types and disenchant button.

## Saved variables

| Addon | Account | Character |
|---|---|---|
| TiboKit | `TiboKitDB` (the windows' scale and places, and `sizes`, the size the player gave a resizable window, `Window.lua`; the theme, `theme`; the language of every Tibo addon's texts, `language`; which windows' tours were finished, or the card each was left at, `tours`, `Tour.lua`; the last `/tibo check`; `characters`, `wellRested` and `importedTiboCraftProfit` are rested XP's from before TiboQoL kept it, read once by its `Rested.lua`) | |
| TiboHub | none | |
| TiboCraftProfit | `TiboCraftProfitDB` | `TiboCraftProfitCharDB` |
| TiboGearRoute | `TiboGearRouteDB` | |
| TiboRoleBind | `TiboRoleBindDB` | `TiboRoleBindCharDB` (with `ownSettings`: three groups of the account's settings the character may take as its own copy, `Settings.lua`) |
| TiboHekiliPacks | `TiboHekiliPacksDB`; `TiboHekiliPacksImmune` (the targets seen immune to a bleed, `[spell][name] = true`, spell `garrote` or `rupture`, never a player, `Immune.lua`) | `TiboHekiliPacksCharDB` (the character dump, `Dump.lua`) |
| TiboQoL | `TiboQoLDB` (each module's settings, among them every character's rested XP, `Rested.lua`; the minimap button, the entry its window shows) | `TiboQoLCharDB` (the flight in progress, `FlightBar.lua`; the item to disenchant, `Disenchant.lua`; the XP and gold session, `XPGold.lua`; the quest leftovers kept, `QuestItems.lua`; the quests kept for later, `QuestTypes.lua`) |
| !TiboTips | `TiboTipsDB` (`off`, the addons whose tooltip callbacks are switched off; `offKinds`, those switched off for some kinds of tooltip; `labels`, whether each addon's tooltip lines are signed; `hiddenLines`, each addon's lines hidden, by their text; `colors`, each addon's colour; `minimap`, its minimap button's `shown` and `angle`; `probe`, what the last session saw (`captures`, the tooltips read while the window showed, among it), rewritten at logout, `Core.lua`) | |

What each key holds is in the header of the file that owns it. Players have these files: a key that changes shape
needs the old shape read too.

## Public surfaces other addons may call

- TiboHub's surfaces, `TiboHub.Prices`, `.Scores`, `.Crafting`, `.Items`, `.Quests`, `.Vendors`, `.Dungeons`,
  `.Rotation`, `.Skins`, `.AuctionHouse`, `.Sales`, `.Ledger`, `.Glow`, `.AuctionTabs`, `.Travel`, `.CraftCost`, `.GearPlan`,
  `.Inventory`, `.Lists`, the features (`TiboHub.Has`, `.Source`, `.SourceKey`, `.Sources`, `.Features`, `.OnFeatures`) and `TiboHub.Registry` (`TiboHub/README.md` for authors, each file's header for its
  functions): published for addons outside this repository. A function keeps its arguments and answers; a breaking change goes beside the old one
  under a new name.
- `TiboRoleBind.API.v1` (`TiboRoleBind/API.lua`, documented in `TiboRoleBind/docs/api.md`): functions of `v1` keep
  their meaning; a breaking change goes into a `v2` beside it.
- `ProfitAPI.DisenchantValue` (TiboCraftProfit's `Core.lua`), for the SkillUp patches in `TiboCraftProfit/tools/`.

## Old names

The addons were renamed and moved into this repository; these names are still met in history, comments and files:

| Now | Before |
|---|---|
| TiboCraftProfit (`/tcp`) | Profit, folder `profit/`, repository `ExcEssIv3/profit` |
| TiboRoleBind (`/trb`) | RoleBind, folder `keybindings/` (`TiboRoleBind/dist/RoleBind-0.1.0.zip` is from then) |
| TiboGearRoute (`/tgr`) | Forever Gear Route, ForeverGearRoute |

`ProfitAPI`, `ProfitSkillUpPatched` and the SkillUp patches' slash commands keep the old name on purpose: installs
already patched use them. In TiboRoleBind's tool headers "the project root" means `TiboRoleBind/`.
`tools/migrate-saved-variables.sh` copies a player's saved variables from the old names to the new ones.
