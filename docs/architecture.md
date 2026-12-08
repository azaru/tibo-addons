# Architecture

## Who depends on whom

```
TiboCraftProfit ─┐
TiboGearRoute   ─┤
TiboRoleBind    ─┼─> TiboKit        (required by all four, `## Dependencies`)
TiboHekiliPacks ─┘
```

No Tibo addon depends on another one, only on the kit. TiboKit names none of them. The two links that are not in
any `.toc`:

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
  place: fitted to the screen, kept on it, reopened where the player left it. See [style-ui.md](style-ui.md).
- **`/tibo`** (`Commands.lua`): `Kit.AddCommand(name, usage, help, run)` adds `/tibo <name>`. `Rested.lua` adds
  `rested`, `Window.lua` adds `scale`, `Check.lua` adds `check` (what the game answers, for the offline checks:
  [checking.md](checking.md)), TiboHekiliPacks adds `hekili`.
- **Data adapters** (`Data/`): what the Tibo addons read from other addons, each kind behind one interface, a
  *surface*: `TiboKit.Data.Prices`, `.Scores`, `.Crafting`. A surface reads from the first of its *providers*
  (`Data/Providers/*.lua`) whose addon is loaded. `Data/Registry.lua` holds the providers and their state in one
  schema. Swapping an outside addon for another is one new provider file, listed in `TiboKit.toc`.

## The one file that reads each outside addon

| Outside addon | Read in | As |
|---|---|---|
| Auctionator | `TiboKit/Data/Providers/Auctionator.lua` | `TiboKit.Data.Prices` |
| | `TiboCraftProfit/Adapters/Market.lua` | `ns.Adapters.Market` (what CraftProfit does beyond prices) |
| Forever Leveling BiS | `TiboKit/Data/Providers/ForeverLevelingBiS.lua` | `TiboKit.Data.Scores` |
| SkillUp Forever | `TiboKit/Data/Providers/SkillUpForever.lua` | `TiboKit.Data.Crafting` |
| AHledger | `TiboCraftProfit/Adapters/Pace.lua` | `ns.Adapters.Pace` |
| Journalator | `TiboCraftProfit/Adapters/Ledger.lua` | `ns.Adapters.Ledger` |
| QuestieDB | `TiboGearRoute/Data/QuestieDB.lua` | `ns.Catalog`, `ns.QuestSource`, `ns.VendorSource` |
| Dungeon Journal | `TiboGearRoute/Data/DungeonJournal.lua` | `ns.DungeonSource` |
| Hekili Forever | `TiboRoleBind/Adapters/Hekili.lua` | `ns.Recommender` and the helper's state |
| Masque | `TiboRoleBind/Integrations.lua` | skins the overlay's icons |

Code outside these files asks a seam what it can do, never which addon is behind it. The exception is
TiboHekiliPacks, which exists to rewrite Hekili's priorities and names Hekili in every file (a required
dependency).

## Saved variables

| Addon | Account | Character |
|---|---|---|
| TiboKit | `TiboKitDB` (rested XP; the windows' scale and places; the theme, `theme`; the last `/tibo check`) | |
| TiboCraftProfit | `TiboCraftProfitDB` | `TiboCraftProfitCharDB` |
| TiboGearRoute | `TiboGearRouteDB` | |
| TiboRoleBind | `TiboRoleBindDB` | `TiboRoleBindCharDB` |
| TiboHekiliPacks | `TiboHekiliPacksDB` | |

What each key holds is in the header of the file that owns it. Players have these files: a key that changes shape
needs the old shape read too.

## Public surfaces other addons may call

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
