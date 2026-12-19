# Architecture

## Who depends on whom

```
TiboCraftProfit ─┐
TiboGearRoute   ─┤
TiboRoleBind    ─┼─> TiboKit    (the look: required by all five, `## Dependencies`)
TiboHekiliPacks ─┤
TiboQoL         ─┘

TiboCraftProfit ─┐
TiboGearRoute   ─┼─> TiboHub    (other addons' data: required by the three that read a surface)
TiboRoleBind    ─┘
```

No Tibo addon depends on another one, only on the kit and the hub. TiboKit and TiboHub name none of them, and
neither depends on the other. The two links that are not in any `.toc`:

- `wow-fight-review` reads TiboRoleBind from the game folder: the `first = ...` entries of `ClassData/*.lua`
  (`server.js`) and the rows `Record.lua` saves in `TiboRoleBindCharDB.record` (`lib/hekili.js`). Changing either
  format means changing the viewer.
- The offline tools of every addon load TiboRoleBind's game mock (see [checking.md](checking.md)).

## TiboKit

- **Look and widgets** (`Theme.lua`, `Widgets.lua`, `Window.lua`, `Inputs.lua`, `List.lua`, `Hex.lua`,
  `Minimap.lua`): drawn with colour textures, no image files of its own and no game templates (the minimap button uses the
  game's own ring and background textures). Widgets keep no state:
  what they report goes to the callbacks their creator gives.
- **Windows** (`Window.lua`): `Kit.Shell` builds every Tibo window, and the kit alone decides its scale and its
  place: fitted to the screen, kept on it, reopened where the player left it; with `resize`, its size too, taken
  from the screen and changed by the player with a grip. See [style-ui.md](style-ui.md).
- **`/tibo`** (`Commands.lua`): `Kit.AddCommand(name, usage, help, run)` adds `/tibo <name>`. `Rested.lua` adds
  `rested`, `Window.lua` adds `scale`, `Check.lua` adds `check` (what the game answers, for the offline checks:
  [checking.md](checking.md)), TiboHekiliPacks adds `hekili`, TiboQoL adds `qol`.

TiboKit is the look only: it reads no other addon.

## TiboHub

A standalone addon (not a LibStub library) whose only global is `TiboHub`, published for any addon to use, Tibo or
not. It depends on nothing, TiboKit included, and has no saved variables.

- **Surfaces**: what an addon reads from other addons, each kind behind one interface: `TiboHub.Prices`, `.Scores`,
  `.Crafting`, `.Items`, `.Quests`, `.Vendors`, `.Dungeons`, `.Rotation`, `.Skins`, `.AuctionHouse`, `.Sales`,
  `.Ledger`, `.Glow`, `.Travel` (one file each). A surface reads
  from the first of its *providers* whose addon is loaded, and answers nil, or empty, while none is.
- **Providers** (`Providers/*.lua`): one file per outside addon, the only one that names its globals (one
  exception, under the table below).
  `Registry.lua` holds the providers and their state in one schema (`TiboHub.Registry`). Swapping an outside addon
  for another is one new provider file, listed in `TiboHub.toc`. Every lookup is lazy: TiboHub loads before or
  after the addons it reads.

## The one file that reads each outside addon

Every outside addon is read through TiboHub, one provider file each.

| Outside addon | Read in | As |
|---|---|---|
| Auctionator | `TiboHub/Providers/Auctionator.lua` | `TiboHub.Prices`, `.AuctionHouse` (`ns.Adapters.Market` in `TiboCraftProfit/Core.lua`, `ns.Market` in `TiboGearRoute/Data.lua`) |
| Forever Leveling BiS | `TiboHub/Providers/ForeverLevelingBiS.lua` | `TiboHub.Scores` |
| SkillUp Forever | `TiboHub/Providers/SkillUpForever.lua` | `TiboHub.Crafting` |
| AHledger | `TiboHub/Providers/AHledger.lua` | `TiboHub.Sales` (`ns.Adapters.Pace` in `TiboCraftProfit/Core.lua`) |
| Journalator, and its optional Journalator_Statistics through Journalator's API | `TiboHub/Providers/Journalator.lua` | `TiboHub.Ledger` (`ns.Adapters.Ledger` in `TiboCraftProfit/Core.lua`) |
| QuestieDB, through `GetLibQuestieDB` (an older one through its globals) | `TiboHub/Providers/QuestieDB.lua` | `TiboHub.Items`, `.Quests`, `.Vendors` (`ns.Catalog`, `ns.QuestSource`, `ns.VendorSource` in `TiboGearRoute/Data.lua`; `.Vendors` also by `ns.RecipeVendors` in `TiboCraftProfit/Core.lua`) |
| Dungeon Journal | `TiboHub/Providers/DungeonJournal.lua` | `TiboHub.Dungeons` (`ns.DungeonSource` in `TiboGearRoute/Data.lua`) |
| Hekili Forever | `TiboHub/Providers/Hekili.lua` | `TiboHub.Rotation` (`ns.Recommender`, `ns.SpecProvider` in `TiboRoleBind/Recommendations.lua`) |
| Masque | `TiboHub/Providers/Masque.lua` | `TiboHub.Skins` (the overlay's icons, `ns.SkinIcon` in `TiboRoleBind/Integrations.lua`) |
| LibCustomGlow-1.0 (a library some addon loads, e.g. Hekili Forever) | `TiboHub/Providers/LibCustomGlow.lua` | `TiboHub.Glow` (the overlay's highlight marks, `ns.Glow` in `TiboRoleBind/Integrations.lua`) |
| Shortest Path Forever | `TiboHub/Providers/ShortestPathForever.lua` | `TiboHub.Travel` (Recipes to resell's trips and route, `TiboCraftProfit/Core.lua`) |

One provider names a second addon: `Journalator.lua` listens on Auctionator's `EventBus` for Journalator's own
`LogsUpdated`, which Journalator fires only there, and only while Auctionator is loaded.

Code outside these files asks a surface or seam what it can do, never which addon is behind it. Two exceptions:

- TiboHekiliPacks, which exists to rewrite Hekili's priorities and names Hekili in every file (a required
  dependency).
- LibDataBroker-1.1, read directly by `TiboRoleBind/Integrations.lua` (its broker launcher): the library is itself
  the shared standard for broker bars, not another addon's data, so there is nothing for a surface to hide.

Data copied from another addon is not reading it: `TiboQoL/FlightData.lua` is OpenMap's flight table (MIT, its
notice in `TiboQoL/NOTICE`), copied once into the repository; TiboQoL reads no addon while the game runs.

## Saved variables

| Addon | Account | Character |
|---|---|---|
| TiboKit | `TiboKitDB` (rested XP; the windows' scale and places, and `sizes`, the size the player gave a resizable window, `Window.lua`; the theme, `theme`; the last `/tibo check`) | |
| TiboHub | none | |
| TiboCraftProfit | `TiboCraftProfitDB` | `TiboCraftProfitCharDB` |
| TiboGearRoute | `TiboGearRouteDB` | |
| TiboRoleBind | `TiboRoleBindDB` | `TiboRoleBindCharDB` (with `ownSettings`: three groups of the account's settings the character may take as its own copy, `Settings.lua`) |
| TiboHekiliPacks | `TiboHekiliPacksDB` | `TiboHekiliPacksCharDB` (the character dump, `Dump.lua`) |
| TiboQoL | `TiboQoLDB` (each module's settings, the minimap button, the entry its window shows) | `TiboQoLCharDB` (the flight in progress, `FlightBar.lua`; the item to disenchant, `Disenchant.lua`; the XP and gold session, `XPGold.lua`) |

What each key holds is in the header of the file that owns it. Players have these files: a key that changes shape
needs the old shape read too.

## Public surfaces other addons may call

- TiboHub's surfaces, `TiboHub.Prices`, `.Scores`, `.Crafting`, `.Items`, `.Quests`, `.Vendors`, `.Dungeons`,
  `.Rotation`, `.Skins`, `.AuctionHouse`, `.Sales`, `.Ledger`, `.Glow`, `.Travel`, and `TiboHub.Registry` (`TiboHub/README.md` for authors, each file's header for its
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
