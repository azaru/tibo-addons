# Conventions

What the repository does today in four things no other page settles: branches and commits, names, the files of a
new addon, and versions. Each section states as the rule only what the owner has decided or what every addon (or
every one it applies to) does, read from the files cited; where addons differ, its "Not settled" list says who does
which, for the owner to decide.
How the Lua and its texts are written is in [style-code.md](style-code.md), the windows in
[style-ui.md](style-ui.md), the links between addons in [architecture.md](architecture.md).

## Branches and commits

- Work stays on `main`, which is what is pushed to `origin`: no task branches and no pull requests (one owner,
  several sessions in one checkout). The kit's work once sat on a branch that was never merged, and `main` fell
  behind it until it was fast-forwarded.
- The commit subject is one line in the imperative, the addon first when the change is in one: `TiboKit: open a
  drop-down list at its window's scale` ([the root CLAUDE.md](../CLAUDE.md#commits),
  [style-code.md](style-code.md#commits)). Many subjects before 2026-12-21 are noun phrases instead.
- The merge commits in the history are from bringing the older repositories in (their histories are in
  `.git-old/`, ignored).
- Several sessions work in this checkout at once. What the docs say of it: two subagents never write the same files
  at once ([the root CLAUDE.md](../CLAUDE.md#who-does-the-work)).
- One workflow at the root, `.github/workflows/check.yml`, runs `tools/check.sh` on GitHub at each push to `main`
  (or by hand). No game is there: the checks that need Hekili, a `/tibo check` dump or the combat logs skip.

## Names

An addon's folder is `Tibo` and what it does, in one CamelCase word: TiboKit, TiboHub, TiboCraftProfit,
TiboGearRoute, TiboRoleBind, TiboHekiliPacks, TiboQoL, `!TiboTips`. Its `.toc` is `<folder>.toc`, as the game
requires.

A folder starts with `!` only when the addon must load before every other addon but its dependencies. The game
loads addon folders in alphabetical order, after their dependencies, and `!` sorts first: `!TiboTips` wraps the
game's tooltip callback registrations, so it has to be loaded before any other addon registers one
([architecture.md](architecture.md), [!TiboTips/CLAUDE.md](../!TiboTips/CLAUDE.md)). The `!` stays in the
folder, the `.toc`'s file name and the saved variables file the game names after the folder
(`SavedVariables/!TiboTips.lua`); every name the code chooses drops it (`TiboTips`). In a shell the folder is
quoted: `'!TiboTips'`.

What each addon uses (the `.toc`s; global writes read with `luajit -bl`, frame names from the code):

| Folder | `## Title` | Saved variables (account; character) | Slash | `/tibo` | Globals |
|---|---|---|---|---|---|
| `TiboKit` | TiboKit | `TiboKitDB` | `/tibo` | `scale`, `theme`, `check` | `TiboKit`; frame `TiboKitCheckWindow` |
| `TiboHub` | TiboHub | none | none | | `TiboHub` |
| `TiboCraftProfit` | TiboCraftProfit | `TiboCraftProfitDB`; `TiboCraftProfitCharDB` | `/tibocraftprofit`, `/tcp` | | `ProfitAPI`, `TiboCraftProfit_OnAddonCompartmentClick`; frames `TiboCraftProfitWindow`, `...PathWindow`, `...ChangelogWindow`, `...TextWindow`, `...MinimapButton` |
| `TiboGearRoute` | TiboGearRoute | `TiboGearRouteDB` | `/tgr`, `/tibogearroute` | | `TiboGearRoute_OnAddonCompartmentClick`; frames `TiboGearRouteFrame`, `...MinimapButton` |
| `TiboRoleBind` | TiboRoleBind | `TiboRoleBindDB`; `TiboRoleBindCharDB` | `/trb`, `/tiborolebind` | | `TiboRoleBind` (`.API.v1`), `TiboRoleBindClassData`, `TiboRoleBind_OnAddonCompartmentClick`, `TiboRoleBind_ToggleWindow`, `BINDING_HEADER_TIBOROLEBIND`; frames `TiboRoleBindFrame`, `...WelcomeFrame`, `...CheckFrame`, `...HUD`, `...MinimapButton` and others |
| `TiboHekiliPacks` | TiboHekiliPacks | `TiboHekiliPacksDB`, `TiboHekiliPacksImmune`; `TiboHekiliPacksCharDB` | none | `hekili` | frame `TiboHekiliPacksFrame` |
| `TiboQoL` | TiboQoL | `TiboQoLDB`; `TiboQoLCharDB` | none | `qol`, `rested` | frames `TiboQoLFrame`, `...RestedFrame`, `...QuestItemsFrame`, `...QuestTypesFrame`, `...DisenchantButton`, `...MinimapButton` |
| `!TiboTips` | TiboTips | `TiboTipsDB` | `/tibotips` | | frames `TiboTipsFrame`, `...ReportFrame`, `...Menu`, `...MinimapButton` |

The rule, where all agree:

- The `.toc`'s title is the folder's name without `!`.
- Saved variables: `<Name>DB` for the account, `<Name>CharDB` for a character, `<Name>` the title.
- Every global, named frames included, starts with the addon's name (but the two old ones below), or
  `SLASH_<NAME>` and `BINDING_..._<NAME>` in capitals as the game reads them
  ([style-code.md](style-code.md#names)). A window has a global name so Esc closes it ([style-ui.md](style-ui.md)).
  The addon compartment function is `<Name>_OnAddonCompartmentClick`.
- A `/tibo <x>` subcommand is added through `Kit.AddCommand` (`TiboKit/Commands.lua`), never by hand.
- An addon with a main window the player opens often has its own slash command (TiboCraftProfit, TiboGearRoute,
  TiboRoleBind, `!TiboTips`); a small one only `/tibo <x>` (TiboHekiliPacks' `hekili`, TiboQoL's `qol` and
  `rested`). TiboKit owns `/tibo`; TiboHub has no window and no command.

Not settled:

- A short command beside the long one, as the owner means each own command to have: TiboCraftProfit (`/tcp`),
  TiboGearRoute (`/tgr`) and TiboRoleBind (`/trb`) have both, TiboCraftProfit numbering the long one first, the
  other two the short one; `!TiboTips` has only `/tibotips`.
- A third saved variable: TiboHekiliPacks' `TiboHekiliPacksImmune`, outside the `DB`/`CharDB` pair (and not in
  [architecture.md](architecture.md#saved-variables)'s table).
- A main window named `...Window` (TiboCraftProfit, TiboKit's check window) or `...Frame` (the others).
- `ProfitAPI` and `ProfitSkillUpPatched` keep TiboCraftProfit's old name on purpose
  ([architecture.md](architecture.md#old-names)).

## A new addon

Every addon has its `.toc` (`## Interface: 16001`, `## Title`, `## Notes`, `## Version`,
`## X-License: GPL-3.0-or-later`), a `CLAUDE.md` for whoever changes it, and a `LICENSE` (GPL version 3). A
`NOTICE` keeps the notice of MIT-licensed code or data it copied (TiboHub, TiboCraftProfit, TiboQoL;
[TiboHub/CLAUDE.md](../TiboHub/CLAUDE.md)). A `Hub.lua` is there only in an addon that gives a TiboHub surface
([architecture.md](architecture.md)). The rest, per addon:

| Addon | `README.md` | Changelog | Languages | `tools/` | Also |
|---|---|---|---|---|---|
| TiboKit | yes | `CHANGELOG.md` | `Locale.lua` (es, fr, de) | `commands_test`, `shell_test`, `check_test`, `theme_test`, `methods_check`, `themed` | |
| TiboHub | yes | `CHANGELOG.md` | none | none: other folders' tools run it | `NOTICE` |
| TiboCraftProfit | yes | `Changelog.lua` | `Locale.lua` | `golden`, `ui_smoke`, `render`, `stubs`, data builders | `Hub.lua`, `NOTICE`, `.pkgmeta`, `.gitignore` |
| TiboGearRoute | yes | `CHANGELOG.md` | `Locale.lua` | `golden`, `adapters`, `ui_smoke`, `render`, `fakes` | `Hub.lua` |
| TiboRoleBind | yes | `CHANGELOG.md` | `Locale.lua` and `Locales/` (en, es, fr, de) | `test`, `test_cases`, `preview`, `draw`, `render`, `hekili_keys`, `combat_log_fights` | `.pkgmeta`, `.gitignore`, `Bindings.xml`, `docs/` |
| TiboHekiliPacks | yes | `CHANGELOG.md` | `Locale.lua` | `test`, `ui_smoke`, `render`, `pvp_sim` | |
| TiboQoL | yes | `CHANGELOG.md` | `Locale.lua` | `test`, `rested_test`, `render` | `NOTICE` |
| `!TiboTips` | yes | `CHANGELOG.md` | `Locale.lua` | `test`, `render` | |

Checklist for a new addon, from what adding `!TiboTips` touched (commits `2bbf077` and `d153c9a`) and where
`TiboQoL` and `!TiboTips` are listed today:

- [ ] Its folder: the `.toc` with the fields above and `## Dependencies: TiboKit` (TiboHub too when it reads a
      surface, or in `## OptionalDeps` as TiboQoL), `CLAUDE.md` linking the root one, `README.md`,
      `CHANGELOG.md`, `Locale.lua`, `Tour.lua` when it has a main window ([style-ui.md](style-ui.md)), `LICENSE`, and in `tools/` a test run of its windows and a `render.lua`.
- [ ] `tools/check.sh`: the folder in `FOLDERS` and `ADDON_FOLDERS`, and its own `if wanted` block (syntax, its
      tests, a classic run through `themed.lua`). Its package and locale checks follow from `ADDON_FOLDERS`.
- [ ] `tools/package.sh`: the folder in `ADDONS`, and the count ("all eight") in its header.
- [ ] `tools/render.sh`: the folder in `ADDON_FOLDERS` and a `draw` line, when it has a window.
- [ ] The root [CLAUDE.md](../CLAUDE.md): a row in the map.
- [ ] The root [README.md](../README.md): a row in the table, and the count ("all eight").
- [ ] [architecture.md](architecture.md): the dependency diagram, the saved variables table, the `/tibo` list when
      it adds a subcommand, the surfaces table when it gives or reads one.
- [ ] [checking.md](checking.md): its rows in the per-folder table, in "What a change owes to other folders" (for
      `/tibo`, the `TiboKit/Commands.lua` row), its stand-ins, and its steps under "In game".
- [ ] [game.md](game.md): nothing to write, but its link in the game's AddOns folder is made once.

Not settled:

- Languages: TiboRoleBind keeps them in `Locales/`, which its `Locale.lua` reads, and checks them with its own
  `tools/test.lua` (`tools/locale_check.lua` skips it); the others have `Locale.lua` alone; TiboHub has no player
  texts and no file. style-code.md records TiboRoleBind as the exception.
- `## Notes-esES` and `## Notes-esMX`: in six `.toc`s, not in TiboRoleBind's and TiboHekiliPacks'.
- `## IconTexture` and `## AddonCompartmentFunc`: only TiboCraftProfit, TiboGearRoute and TiboRoleBind.
- An addon's main offline run: `golden.lua` and `ui_smoke.lua` (TiboCraftProfit, TiboGearRoute), `test.lua`
  (TiboRoleBind, TiboQoL, `!TiboTips`), or `test.lua` and `ui_smoke.lua` (TiboHekiliPacks).

## Versions and changelogs

- The version is the `.toc`'s `## Version:`, three numbers (`0.3.0`). `tools/package.sh` reads it and names the
  zip `dist/<Addon>-<version>.zip`, packaging the `.toc`, the files it lists, `Bindings.xml`, `LICENSE`, `NOTICE`,
  `README.md` and `CHANGELOG.md` when present.
- The version goes up at a release, not per batch of work: until an addon is released, its `CHANGELOG.md` has one
  `## <version> (unreleased)` heading, the `.toc`'s version, and every change goes under it.
- Release notes are for players ([style-code.md](style-code.md#text-the-player-reads)): `# Changelog`, then a
  heading per version, newest first, with a bullet per change. The top heading is the `.toc`'s version.
- A change not seen in game ends its bullet with "Not tested in game."; one that was says "Seen in game", as the
  code's comments do.
- Nothing has been released from this repository: every `CHANGELOG.md` heading is "(unreleased)", and no tag is
  on `main`.
- The exception: TiboCraftProfit's notes are in `Changelog.lua`, which the game shows as "what's new" with a
  Spanish version, entries not marked unreleased; its `.toc` says `@project-version@`, which `tools/package.sh`
  replaces with the first entry of `ns.Changelog`. style-code.md records it.

Today: TiboKit, TiboHub, TiboRoleBind and TiboQoL 0.1.0, TiboHekiliPacks 0.2.0, TiboGearRoute 0.3.0, `!TiboTips`
0.5.0, TiboCraftProfit 0.3.5 (from `Changelog.lua`).

Not settled:

- Tags: the ten local tags, `v0.1.0-beta` to `v0.3.4`, are TiboCraftProfit's releases from its own repository
  before the merge: none is on `main` or on `origin`. Whether releases are tagged, and how a tag names one of
  eight addons, is not decided.
- Where a release goes: `tools/package.sh` only builds zips and installs them. TiboCraftProfit and TiboRoleBind
  keep a `.pkgmeta` each for the BigWigs packager, from their own repositories; the workflows that ran it on a tag
  (TiboCraftProfit's to CurseForge and GitHub Releases, TiboRoleBind's to CurseForge and Wago) never ran here and
  were removed on 2026-12-21.
