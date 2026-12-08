# TiboKit

The shared look, widgets and data adapters of the Tibo addons; a required dependency of all of them. The
repository's rules and map are in [../CLAUDE.md](../CLAUDE.md); the adapters are explained in
[../docs/architecture.md](../docs/architecture.md), the look in [../docs/style-ui.md](../docs/style-ui.md): a
change to the palette or a widget is a change to that page too.

- `TiboKit.toc` is the load order; each file's header says what it holds. `Theme.lua` loads first and creates
  `TiboKit`, the kit's only global; the other files start `local Kit = TiboKit`.
- The kit never names an addon that uses it, and keeps no state between uses of a widget: whatever a widget
  reports goes to the callbacks its creator gives. Its own saved data (`TiboKitDB`) is rested XP (`Rested.lua`),
  how every window is drawn: the player's scale and where each window was left (`Window.lua`), and the last
  `/tibo check` (`Check.lua`); each file's header lists its keys.
- Everything is drawn with colour textures (`SetColorTexture`): no image files of its own, no game templates.
  Icons and the minimap button's ring are the game's textures.
- `Data/`: a surface (`Prices.lua`, `Scores.lua`, `Crafting.lua`) answers nil, or empty, while no provider is
  loaded, and does not catch the provider's errors. A provider (`Data/Providers/*.lua`) is the only file that names
  its addon's globals, and must be listed in the `.toc`.
- A change here reaches four addons. A widget's arguments and a surface's answers are read by all of them: grep
  the other folders before changing one.
- Files carry `-- License: GPL-3.0-or-later.` in their header.
- What a player would notice goes into `CHANGELOG.md`.

Checks, from `TiboKit/`: `luajit tools/rested_test.lua`, `luajit tools/shell_test.lua` (a window fitting the
screen, `/tibo scale`, saved places, the side panel kept on the screen, a value box's Enter and Escape) and
`luajit tools/check_test.lua` (`/tibo check`, and the comparison `tools/methods_check.lua` makes of its dump with the
mock's widget methods). The other widgets and adapters have no test of their own here: they are checked through the
other addons, as listed in [../docs/checking.md](../docs/checking.md).
