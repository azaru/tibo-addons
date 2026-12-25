# TiboRoleBind

Role-based keybinds for every class, applied as override bindings, with an on-screen overlay (`/trb`,
`/tiborolebind`). `README.md` is the player's guide (hardware, commands, limits). The repository's rules and map
are in [../CLAUDE.md](../CLAUDE.md).

## Where things are

`TiboRoleBind.toc` is the load order; each file's header says what it holds. The parts:

- `Roles.lua`: the fixed list of roles. `ClassData/<Class>.lua`: the spells each class fills each role with.
  `Template.lua`: the default role -> key layout and how saved layouts differ from it.
- `Devices/Keyboard/*`, `Devices/Mouse/*`: one file per keyboard layout and mouse.
- `Apply.lua`: resolves roles to actions and owns every override binding; `ns.DetectSpec` tells the talent tree
  (the rotation helper's, else the tab with the most points in the game's C_Traits tree). `Core.lua`: events, the
  out-of-combat queue and `/trb`.
- `Settings.lua`: the account's settings a character can take as its own copy. A setting of those groups is read
  and written through `ns.opt`, never `TiboRoleBindDB`; the list of keys is there.
- `HUD.lua`: the overlay. `Recommendations.lua`: what the rotation helper asks for (`TiboHub.Rotation`, kept as
  `ns.Recommender` and `ns.SpecProvider` for the rest of the addon).
- `UI/`: the window, one file per tab, on TiboKit's widgets (`UI/Common.lua` wires them). The window and the
  welcome panel are resizable with the kit's grip (`resize`), from their base size up, the size the kit's to keep:
  each part that follows the size adds a function to `UI.resizers`, which `UI/Window.lua`'s `Layout` calls; the
  welcome panel's base height, with or without the wheel block, is set through `frame:SetBaseSize`.
- `Locales/<code>.lua`, `Locale.lua`: an English sentence is its own key, so `enUS.lua` only holds the keys that
  are not sentences (`role.<id>`, `desc.<id>`); the other languages translate every key.
- `API.lua`: `TiboRoleBind.API.v1`, for other addons. `Check.lua`: `/trb check`. `Record.lua`: `/trb record`.
- `docs/`: `api.md` (the public API), `manual.es.md`, `test-checklist.es.md` (what to try in game),
  `research-phase*.md` (the sources behind the class tables and the game calls, with how sure each is),
  `preview/` (the README's images, made by `tools/preview.lua`).

## Rules of this addon

- Nothing changes in combat: the game forbids it. Changes are queued and applied when combat ends.
- Override bindings only, owned by one frame, so turning the addon off gives the player's own binds back
  untouched. Never write the player's real keybinds.
- Outside addons are read through TiboHub (`## Dependencies`), asked by feature (`TiboHub.Has`) and named in texts
  by `TiboHub.SourceKey` (`ns.Recommender.Name()`): Hekili Forever as `TiboHub.Rotation`
  (`Recommendations.lua`), Masque as `TiboHub.Skins` and LibCustomGlow as `TiboHub.Glow` (`Integrations.lua`); all
  are optional. LibDataBroker-1.1 is read directly (`Integrations.lua`): a shared standard, not another addon's data. The display ids
  `"Primary"`, `"Defensives"`, `"Interrupts"` are the surface's; the `noHekili` setting and `ns.SpecKey` are this
  addon's.
- A new text goes into `esES.lua`, `frFR.lua` and `deDE.lua` with the same `%s`/`%d` placeholders (the tests fail
  when French or German lacks a Spanish key); a new spell into `ClassData/` with its numeric ID.
- `API.v1` functions keep their meaning; a breaking change goes into a `v2`. Update `docs/api.md` with it.
- What a game call answers is settled with `/trb check`, not from memory: add the call there, and mark in a
  comment whether it was seen in game.
- `wow-fight-review` (in this repository) reads `ClassData`'s `first = ...` and `Record.lua`'s rows: change it
  with them.
- Player-facing changes go into `CHANGELOG.md`.

## Checks

From `TiboRoleBind/` (the tools' headers call it "the project root"; details in
[../docs/checking.md](../docs/checking.md)):

```bash
luajit tools/test.lua
```

Runs `tools/test_cases.lua` for every class in every language; add a case there for a behaviour change. It loads
TiboHub's real files, so a change there owes this run too.
`tools/preview.lua` is also the game mock of every other addon's tools: after changing it, run their checks too.
`tools/draw.lua` is the engine of the repository's render tool (`tools/render.sh`), loaded by every addon's
`tools/render.lua`; it reaches the mock's own locals (every widget made, how text is measured) through
`PREVIEW_MOCK`, a global `preview.lua` sets above every cut the tools make of it.
The release zip is built from the repository root: `tools/package.sh TiboRoleBind` writes it to the root's `dist/`
(ignored): a `TiboRoleBind/` folder with the `.toc` and the files it lists, `Bindings.xml`, `LICENSE`, `README.md`
and `CHANGELOG.md`, and beside it the `TiboKit/` and `TiboHub/` folders, its dependencies, packaged the same way.
