# TiboKit

The shared look of the Tibo addons (theme, widgets, windows, `/tibo`, `/tibo check`); a required
dependency of all of them. What they read from other addons goes through TiboHub
([../TiboHub/CLAUDE.md](../TiboHub/CLAUDE.md)), not the kit. The repository's rules and map are in
[../CLAUDE.md](../CLAUDE.md), the look in [../docs/style-ui.md](../docs/style-ui.md): a change to the palette or a
widget is a change to that page too.

- `TiboKit.toc` is the load order; each file's header says what it holds. `Theme.lua` loads first and creates
  `TiboKit`, the kit's only global; the other files start `local Kit = TiboKit`. `Locale.lua`, second, puts the
  kit's own texts on the addon's private table (`ns.L`, English, Spanish, and French and German for
  TiboRoleBind); a file that shows one reads `local L = select(2, ...).L`, so a tool that loads the kit gives
  every file the same table, as the game does. A new text gets all three (`theme_test.lua` fails when French or
  German lacks a Spanish key). `Locale.lua` runs before the game reads `TiboKitDB`, so it fills `L` for the
  client's language, and `Window.lua` fills the same table again (`ns.FillTexts`) for `Kit.Language()` once
  `TiboKitDB` is read: the kit reads a text from `L` when it shows it, never into a local or a table as a file
  loads (a `Kit.AddCommand` help of the kit's is a function for that).
- `Kit.Language()` is the language every Tibo addon shows its texts in: the player's choice (`TiboKitDB.language`,
  "enUS" or "esES", set on the look card through `Kit.ChooseLanguage`), else the client's `GetLocale()`; fixed for
  the session once `TiboKitDB` is read (a new choice asks to reload), the choice as saved its second value. The
  other addons' `Locale.lua` read it as their files load.
- The kit never names an addon that uses it, and keeps no state between uses of a widget: whatever a widget
  reports goes to the callbacks its creator gives. Its own saved data (`TiboKitDB`) is how
  every window is drawn: the theme (`Theme.lua`), the player's scale, where each window was left and the size
  the player gave a resizable one (`Window.lua`), the language of every Tibo addon's texts (`language`,
  `Window.lua`), and the last `/tibo check` (`Check.lua`); each file's header lists its keys.
- A window's scale and place are the kit's (`Window.lua`), and so is the size of one made with `resize`: its addon
  lays it out again in `onResize` (a settings card with `card:SetCardWidth`) and never sizes it itself
  ([../docs/style-ui.md](../docs/style-ui.md)). Every Tibo window is resizable on both axes, its size remembered: it opens at its base size (`width`, `height`, or
  `frame:SetBaseSize` for one sized to its content) until the player drags the grip; `auto` takes an axis from the
  screen instead (TiboQoL's settings window, its height). The kit's own: `Kit.TextWindow`
  and `/tibo check`'s probe. What the game answers about resizing is tried on TiboQoL's window, steps 45 to 52 of
  [../docs/checking.md](../docs/checking.md).
- `Tour.lua`: `Kit.Tour(frame, steps)`, a window's tour, whose cards its addon writes in its own `Tour.lua`; a card
  with `task` and `state` comes to the next by itself once the player has done what it asks, which must change no
  setting and nothing of theirs. `TiboKitDB.tours` keeps, by window name, `true` once finished or skipped, else the
  card it was left at. An addon calls it before it builds its settings:
  `Kit.LookCard` adds its Tour row when `Kit.TourOf(page)` finds one. `Draw.Tour`
  (`../TiboRoleBind/tools/draw.lua`) draws every card for `tools/render.sh`.
- Two themes (`Theme.lua`): dark draws with colour textures (`SetColorTexture`), classic with the game's own
  textures by path, each path with the installed addon that shows it on this client. No image files of its own,
  no game templates, in either. A widget made in classic carries `look` and is painted by it, not by the theme:
  a change to a widget keeps its dark branch as it was and gets checked in both themes. Icons and the minimap
  button's ring are the game's textures.
- A change here reaches six addons. A widget's arguments are read by all of them: grep the other folders before
  changing one.
- Files carry `-- License: GPL-3.0-or-later.` in their header.
- What a player would notice goes into `CHANGELOG.md`.

Checks, from `TiboKit/`: `luajit tools/commands_test.lua` (`/tibo`), `luajit tools/shell_test.lua` (a window fitting the
screen, `/tibo scale`, saved places, the side panel kept on the screen, a resizable window's base, automatic and
saved size and its grip on both axes, a value box's Enter and Escape, a title cut before the header's controls, the
text window resized, a tour's start, cards, places, practice cards, and its going on after a fight or a reload) and
`luajit tools/check_test.lua` (`/tibo check`, and the comparison `tools/methods_check.lua` makes of its dump with the
mock's widget methods) and `luajit tools/theme_test.lua` (the themes, `/tibo theme`, and every widget built and
drawn in classic, and in both themes the status bar, settings labels, a settings card given a new width, tabs, a resizable window's grip, a folding filter card's toggles and their dot and count, minimap tip, options page and look card, the kit's French and German, and the language chosen on the look card shown whatever the client's). These load the kit alone, without TiboHub. `tools/themed.lua` runs another addon's tool with
every window in a theme, from that addon's folder: `luajit ../TiboKit/tools/themed.lua classic tools/ui_smoke.lua`. The other widgets have no test of their own
here: they are checked through the other addons, as listed in [../docs/checking.md](../docs/checking.md).
