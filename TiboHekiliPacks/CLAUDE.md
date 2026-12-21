# TiboHekiliPacks

Keeps personal Hekili Forever priorities (rogue PvP lists, solo gates for tanks) rebuilt on top of the priorities
Hekili ships, with the player's own edits to them put back. Opens with `/tibo hekili`, and by itself when a
rebuild has something to say. The repository's rules and map are in [../CLAUDE.md](../CLAUDE.md).

- `TiboHekiliPacks.toc` is the load order; each file's header says what it holds.
- `Recipes.lua`: each personal priority as a recipe, a built-in priority of Hekili (`source`) and what to change in
  a copy of it (`build`). **Raise `ns.REVISION` after editing anything in it**: a priority is rebuilt only when its
  built-in's version or the revision changes.
- `Edits.lua`: the player's edits as the difference from what was generated, and putting them back. No game calls:
  keep it so, it is what the offline test runs hardest.
- `Core.lua`: when to rebuild, and what `TiboHekiliPacksDB` remembers per Hekili profile and priority (its header
  lists every key).
- `Dump.lua`: the logged-in character (class, race, level, talents, gear, spells) in `TiboHekiliPacksCharDB.sim`,
  per character, for hekili-sim's `sim.py` (outside this repository) to simulate it in WoWSims. Its keys are a
  contract with that script: raise its `version` on a change of shape. No Hekili, no window.
- `Immune.lua`: the targets seen immune to a bleed, per spell, in `TiboHekiliPacksImmune`, and the conditions
  `tibo_immune_<spell>` it registers in Hekili for the recipes' PvE bleed lines. The pairing of casts with the
  target's feedback is its first half, with no game calls (the offline test runs it); the events are not tested in game.
- `UI.lua`: the window, on TiboKit's widgets, resizable on both axes with the kit's grip (`resize`, no `auto`): 640
  by 480 until the player drags it, never under 400 by 300, the size kept by the kit; the cards are drawn again at
  each new width and scroll in the height. `Locale.lua`: English as written in the code, Spanish on top.
- Hekili and TiboKit are required. This addon writes into Hekili's profile, so it follows Hekili's own tables:
  when Hekili updates, read its installed code ([../docs/game.md](../docs/game.md)) before trusting a field name.
- Player-facing changes go into `CHANGELOG.md`.
- An edit of the player's is never dropped silently: one that cannot go back by itself waits in `pending` for the
  player's answer.

Checks, from `TiboHekiliPacks/`, with the game's AddOns folder as argument, since they run against the priorities
the installed Hekili ships (details in [../docs/checking.md](../docs/checking.md)):

```bash
luajit tools/test.lua "/Applications/World of Warcraft/_forever_/Interface/AddOns"
luajit tools/ui_smoke.lua "/Applications/World of Warcraft/_forever_/Interface/AddOns"
luajit tools/pvp_sim.lua 60 stealth
```

`pvp_sim.lua` prints a dry run of the rogue's PvP lists to read, not a pass or fail.
