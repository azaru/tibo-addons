# Visual style

Every Tibo window is drawn with TiboKit (`TiboKit/Theme.lua`, `Widgets.lua`, `Window.lua`, `Inputs.lua`,
`List.lua`). This says what the look means and which piece to reach for; each widget's arguments are in the
comment above it in those files.

None of it can be seen from here. After a change to anything drawn, say what to look at in game.
`TiboRoleBind/tools/preview.lua` draws TiboRoleBind's window as SVG, good for overlaps and alignment only.

## How it is drawn

- Flat colour textures (`Kit.Color`, which is `SetColorTexture`) and the game's own fonts and icons. No image
  files of the addons' own, and no widget made from a game template (TiboCraftProfit's smoke test fails on one).
- A surface is `Kit.Skin(frame, background, edge)`: a flat fill, a 1px border and a faint light line under its
  top edge. `Kit.SetSkin` repaints it. Depth comes from stacked translucent layers: `Kit.Shadow` around a window,
  `Kit.Fade` for a vertical fade.
- Text is `Kit.Text(parent, font, color, size, outline)`: a game font (`GameFontHighlightSmall` by default),
  never a font file. `outline` is for text that sits on an icon.
- A colour inside a string is `Kit.Hex(color) .. text .. "|r"`.

## Palette

Colours are `{ r, g, b }` tables on the kit, `Kit.C_*`. Use them by name; a new literal colour in an addon is
only for that addon's own categories (below).

Surfaces, darkest to lightest:

| Colour | For |
|---|---|
| `C_WINDOW` | the window's background |
| `C_HEADER` | the header bar |
| `C_PANEL` | a card |
| `C_CONTROL` | a control at rest |
| `C_HOVER` | a control under the mouse |
| `C_DISABLED` | a control that takes no clicks |
| `C_EDGE`, `C_EDGE_STRONG` | a border; the strong one under the mouse |

Text: `C_TEXT` (what is read), `C_MUTED` (labels, notes, what is not chosen), `C_FAINT` (disabled, hints).

Colours that mean something. Keep each to its meaning:

| Colour | Means |
|---|---|
| `C_GOLD` | chosen, on, or the one in focus: the active tab, a switch that is on, a selected row, an edit box with the focus. Also titles |
| `C_GOLD_BG`, `C_GOLD_HOVER` | the fill of a control that is on, at rest and under the mouse |
| `C_GOLD_LIGHT` | a primary button under the mouse |
| `C_INK` | text on a gold fill |
| `C_BOUND` (green) | in order: it has what it needs, done, a gain |
| `C_EMPTY` (red) | missing or wrong: an addon that is not there, the status bar's notice, a danger button under the mouse |
| `C_DANGER_BG` | the fill of a danger button under the mouse |
| `C_DIFF` (blue) | changed from its default, or changed since last time |

An addon's own categories may have their own colours, kept in that addon (`GROUP_COLORS` in
`TiboRoleBind/UI/Common.lua`, `W.SOURCE` in `TiboGearRoute/Widgets.lua`). Pick ones that cannot be taken for the
gold, red, green and blue above; TiboRoleBind's avoid red, blue and gold on purpose.

## Which piece

| For | Use |
|---|---|
| A window | `Kit.Shell(name, options)`: the window with its header, close button and status bar. `Kit.Tab` for header tabs. `Kit.Window`, `Kit.Header`, `Kit.CloseButton` and `Kit.StatusBar` are its parts, for a frame that needs only some |
| Settings beside a window | `Kit.SidePanel`: a panel docked at the window's right (its left with no room; with room on neither side the window moves over for it), filled with settings cards |
| A group of things in a window | `Kit.Card(parent, width, height, title)` |
| A card of settings | `Kit.SettingsCard`: rows of switches, buttons, lists, sliders, typed values and colour swatches |
| An action | `Kit.FlatButton`; `kind` "primary" for the one main action of a panel, "danger" for what destroys |
| On or off | `Kit.Switch` in a settings row, `Kit.Check` with a label beside other text, `Kit.Chip` for a filter |
| One of a few, all in view | `Kit.Segments`, or `Kit.Radio` lines |
| One of many | `Kit.Dropdown` |
| A number in a range | `Kit.FlatSlider`; `Kit.Stepper` for - and + |
| One typed value | `Kit.ValueBox`; `Kit.EditBox` for free text |
| A long list | `Kit.ListRow`, `Kit.ColumnTitle` and `Kit.ListScrollBar`: only the rows in view exist |
| A scrolling column | `Kit.Scroll` |
| Help for the control under the mouse | `tipTitle` and `tipText` on the control; `Kit.HelpCard` to repeat it in a panel |
| A minimap button | `Kit.MinimapButton` |

A widget two addons need goes into the kit, in the file it fits or a new one listed in `TiboKit.toc`. One only an
addon needs stays in that addon's own wiring file (`TiboGearRoute/Widgets.lua`, `TiboRoleBind/UI/Common.lua`,
`TiboCraftProfit/Theme.lua`).

## How the pieces behave

- **A widget keeps no state.** A widget draws what it is told (`SetOn`, `SetSelected`, `SetLine`, `Kit.SetState`)
  and reports clicks to the callback its creator gave. The addon keeps the setting, then draws the widget again.
- **Button states**: `button.state` is "normal", "active" (gold) or "disabled"; set it with `Kit.SetState`.
  `Kit.SetLabel` changes the text and widens the button to fit.
- **Every control explains itself**: give it `tipTitle` (and `tipText`) and it shows a tooltip, gold title and
  wrapped text. A setting without help is unfinished.
- **Text is shown as given.** The kit translates nothing: the addon passes text already in the player's language.
- **Windows**: a global name so Esc closes them, dragged with the left button, strata `MEDIUM` unless the addon
  asks for another, so the spellbook and bags can sit on top to drag from. They fade in on opening.
- **Windows fit the screen, in one place.** The kit draws every window at the player's scale (`/tibo scale`, 70 to
  150%, one for all Tibo windows), smaller when it would not fit the screen with `Kit.MARGIN` free on every side, a
  docked side panel counted while it shows. It keeps the window on the screen, and its side panel too: it docks the
  panel again whenever it fits the window and after a drag. It reopens the window where the player left it. A window
  is laid out once, at the size its addon gives it, for scale 1: never size or place a window from
  the screen's size, and never call `SetScale` on one. What the kit remembers for this is in `TiboKitDB`.
- **The kit owns four scripts of a window**: `OnShow`, `OnSizeChanged`, `OnDragStart` and `OnDragStop`. Add to
  them with `HookScript`; `SetScript` on one of them takes the fitting or the remembered place away. `OnHide` is
  the addon's.
- **Nothing that the game protects changes in combat**: a window may open, a keybind may not change.

## Measures in use

A button is 24 high; a switch 36 by 18; a settings row 32. A card's title sits 14 in and 12 down, with a rule
under it at 32. The header is `Kit.HEADER` (52) tall and its title 17 points; the status bar is `Kit.FOOTER` (28), or
`Kit.FOOTER_TALL` (40) with two lines of text (`status = "tall"`);
the close button sits 14 in from the top right corner. Borders and rules are 1 pixel. A window sets only its own
width and height (TiboRoleBind: 960 by 680). Match what is beside the thing being added before inventing a
measure.

## Not there yet

- TiboRoleBind's welcome panel and check box are `Kit.Window` with the kit's header and a "Close" button at the
  bottom, without the shell's X.

## Words on screen

- Sentences a player understands without knowing the code: what it does, not what it is called inside.
- Name a state by what it means to the player ("Complete", "2 missing"), with the meaning's colour.
- A missing addon is said where its feature would be, with what is lost without it.
