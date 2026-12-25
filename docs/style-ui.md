# Visual style

Every Tibo window is drawn with TiboKit (`TiboKit/Theme.lua`, `Widgets.lua`, `Window.lua`, `Inputs.lua`,
`List.lua`). This says what the look means and which piece to reach for; each widget's arguments are in the
comment above it in those files.

None of it can be seen from here. After a change to anything drawn, say what to look at in game.
`TiboRoleBind/tools/preview.lua` draws TiboRoleBind's window as SVG, good for overlaps and alignment only.

## How it is drawn

Two themes, for every Tibo window at once: **dark**, the default, and **classic**, the look of the game's own
windows. The player picks one with `/tibo theme dark|classic`; an addon reads it with `Kit.Theme()` and should not
set it (`Kit.SetTheme`). Classic is not tested in game.

- Dark: flat colour textures (`Kit.Color`, which is `SetColorTexture`) and the game's own fonts and icons. No image
  files of the addons' own, and no widget made from a game template (TiboCraftProfit's smoke test fails on one).
- Classic: the game's own textures, by path (`Kit.Art`; the list, and which installed addon shows each one on this
  client, is in `Theme.lua`), still no image of our own and no template. Where the game has nothing fitting, the
  same flat colours as dark, in classic's values.
- A widget is built of its theme's parts when it is made, and keeps them: it carries `look` when it was made in
  classic, and its paint functions follow that, not the theme. So a new theme shows on the windows opened after
  it, and on all of them after a `/reload`; a window made before only repaints its colours. The player's change
  (`Kit.ChooseTheme`, from `/tibo theme` and the Look card) offers that reload in the game's dialog.
- An addon's own surface is drawn as the kit draws the same kind: picked with `Kit.Theme()` when it is made and
  stamped `look`, its repaints and hover scripts following that. In classic a row's light is `Kit.Light`, a row that
  can be selected `Kit.ListRow`, a surface drawn as a button in dark `Kit.FlatButton`, a one-line well the input
  frame (`Kit.Slice`, cut as `Kit.EditBox` cuts it), a rule `Kit.Divider`, a card `Kit.Card` or `Kit.Framed`. The
  tooltip border's corners are 16 pixels: nothing under 32 tall takes it, nor TiboGearRoute's list rows, whose
  icon ring sits 3 pixels from their edges (they keep their flat fill). Drawings (TiboRoleBind's keys and mouse),
  swatches, dots, coloured bars and rims around icons stay flat, in the theme's colours, with their meaning.
- TiboRoleBind's on-screen overlay is not a window and keeps its look in both themes: it sits on the game world
  beside the action bars, and a skinning addon may draw its icons (Masque, through `TiboHub.Skins`). Only the
  palette colours it uses (gold, `C_WINDOW` in an empty cell) take classic's values.
- A surface is `Kit.Skin(frame, background, edge)`: a flat fill, a 1px border and a faint light line under its
  top edge. `Kit.SetSkin` repaints it. Depth comes from stacked translucent layers: `Kit.Shadow` around a window,
  `Kit.Fade` for a vertical fade.
- Text is `Kit.Text(parent, font, color, size, outline)`: a game font (`GameFontHighlightSmall` by default),
  never a font file. `outline` is for text that sits on an icon.
- A colour inside a string is `Kit.Hex(color) .. text .. "|r"`.

## Palette

Colours are `{ r, g, b }` tables on the kit, `Kit.C_*`. Use them by name; a new literal colour in an addon is
only for that addon's own categories (below). The kit writes a theme's values into these same tables, so keep the
table, not its numbers: read `color[1]` when painting, and a colour turned into text (`Kit.Hex`) is the theme's
of that moment. Classic changes the surfaces and edges (warm darks under the game's art) and the golds (the gold
of the game's fonts); the text colours, green, red, blue and `C_INK` are the same in both, and every colour means
the same thing in both.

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

Colours that mean something. Keep each to its meaning (in classic the kit's own controls show some of these
with the game's art instead, see below):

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

In classic the kit's controls are the game's: what the dark theme says with a colour, classic says with the art.
The kit itself then paints no `C_GOLD_BG`, `C_GOLD_HOVER`, `C_INK` or `C_DANGER_BG`: a control that is on is the
pressed or checked art, a primary button is lit with gold text, a danger one darkened with red text. They keep
their meaning, in classic's values, on an addon's own surfaces.

| Piece | Classic |
|---|---|
| Window, side panel | the dialog border, 6 pixels outside the frame and about as far in, over a dark fill; no shadow |
| Header, status bar, card title | the header's and status bar's flat `C_HEADER` bar, ruled off with the tooltip divider, as a card's title is |
| Card, drop-down list, tall edit box | the tooltip border tinted `C_EDGE_STRONG`, over `C_PANEL` (`C_HEADER`, `C_WINDOW`) |
| Button | the red panel button: pressed while held and when "active" (gold text); "primary" lit, gold text; "danger" darkened under the mouse, red text |
| Close button | the game's X |
| Resize grip | the game's chat grabber, pressed while held (dark: six `C_MUTED` dots, `C_GOLD` under the mouse and while held) |
| Tab | the options window's tabs on the header's rule; the open one is the open tab, gold text |
| Switch, `Kit.Check`, `Kit.Radio` | the game's check box and radio button; grey when disabled |
| Drop-down | the character creation label frame and the chat's down arrow |
| Slider | the options slider's bar and knob, no gold fill |
| One-line edit box | the input frame, its border gold with the focus |
| Row under the mouse, selected list row | the quest log's light; the selected one tinted gold, its gold bar kept |
| Scroll bars | the game's knob on a flat `C_CONTROL` track |
| Swatch, `Kit.Skin`, chip dot | flat colours, as in dark |

An addon's own categories may have their own colours, kept in that addon (`GROUP_COLORS` in
`TiboRoleBind/UI/Common.lua`, `W.SOURCE` in `TiboGearRoute/Widgets.lua`). Pick ones that cannot be taken for the
gold, red, green and blue above; TiboRoleBind's avoid red, blue and gold on purpose.

## Which piece

| For | Use |
|---|---|
| A window | `Kit.Shell(name, options)`: the window with its header, close button and status bar. `Kit.Tab` for header tabs, put in a row after the title by `Kit.PlaceTabs(frame, tabs)` (again after the title or a tab's label changes). `Kit.Window`, `Kit.Header`, `Kit.CloseButton` and `Kit.StatusBar` are its parts, for a frame that needs only some |
| A window the player resizes (every Tibo window) | `options.resize = { minWidth, minHeight, maxWidth, maxHeight, auto, onResize }` on `Kit.Shell` (`Kit.Window`'s fifth argument). Every Tibo window is resizable on both axes with the grip, its size remembered: give both axes their bounds, the minimum the smallest size at which the content still works (the header's tabs and controls, a list's columns), the maximum past any screen (4000) unless the content has a limit: the kit keeps the window within the room on the screen. `width` and `height` stay its base size: the size it opens at until the player drags the grip, and goes back to on a double click. Each bound defaults to it (an axis with none is fixed). `auto` (true, "width" or "height") gives those axes 65% of the room on the screen instead, never under the base (TiboQoL's settings window, in height). A window sized to its content changes its base with `frame:SetBaseSize(width, height)` (the rested XP window: as tall as its lines until the player resizes it). The kit adds the grip (`frame.grip`) and owns the size from then on: never `SetSize` it. The window already has its base or saved size when `Kit.Shell` returns: build the content from `frame:GetWidth()` and `GetHeight()`, not from `options.width` and `height`. `onResize(frame, width, height)`, in the window's own units, lays the content out again (anchor what can follow the edges, resize lists, re-place what is placed by width); it is called once as the window first shows (a bare `Kit.Window` is made shown: when it next shows), at most once a frame while the grip is held, as it is let go, and whenever the kit gives the window another size. The kit keeps the header, the title's cut, the close button, the status bar (its line's width, set again only when the window's width changes: a width the addon gives the line stands until then) and the side panel (docked, as tall) following the size itself, and `Kit.TextWindow` is resizable as it is made. Keep the window's bottom right 22 by 22 clear of the grip (TiboQoL ends its pages' scroll bars above it) |
| Text to read or copy | `Kit.TextWindow(name, options)`, then `window:ShowText(text, title, help)`: a scrolling, selected box that puts the text back when typed into |
| A page in the game's options | `Kit.OptionsPage(name, text, buttonText, open)`: a line of text and a button that closes the options and calls `open` |
| Settings beside a window | `Kit.SidePanel`: a panel docked at the window's right (its left with no room; with room on neither side the window moves over for it), filled with settings cards |
| A group of things in a window | `Kit.Card(parent, width, height, title)` |
| A card of settings | `Kit.SettingsCard`: rows of switches, buttons, lists, sliders, typed values and colour swatches; with `fold`, its title folds it, the addon keeping whether it is open. In a resizable window, `card:SetCardWidth(width)` (on `Kit.LookCard`'s too, its second value) gives it a new width: the controls stay at the rows' right end, the labels take the room; nothing in a card wraps, so its height stays (TiboQoL's pages). A `Kit.Card` follows its own `SetWidth`: what the addon put in it is the addon's to lay out |
| The settings of an addon | End them with `Kit.LookCard(page, x, y, width, options)`: the size of every Tibo window, the theme and the language of every Tibo addon's texts (a drop-down: Automatic, then `Kit.LANGUAGES` in `Window.lua`, English and Español; a change offers a reload), `options` as `Kit.SettingsCard`'s |
| Teaching a window | `Kit.Tour(frame, steps)`, right after the window is made: cards shown one at a time beside the part each is about, by itself the first time the window opens out of combat. Every main window has one, its cards in the addon's `Tour.lua`: as many as the addon has things to show (TiboCraftProfit's opens each of its views in turn), two or three short sentences each, saying what the player gets from the part and what to do with it, never a list of what it holds: a first one on what the addon is for, then one per part, the last on the settings. Two or three ask the player to try the part (`task`, `state`: "Try it: click a line."), always something that changes no setting and nothing of theirs, and the next comes once they have. A card whose part does not show is left out; the tour hides in combat, and one left half way goes on from the same card. The Look card shows it again (its Tour row, there when the window has a tour); a window without one gives a Tour button (`Kit.StartTour`) |
| An action | `Kit.FlatButton`; `kind` "primary" for the one main action of a panel, "danger" for what destroys |
| On or off | `Kit.Switch` in a settings row, `Kit.Check` with a label beside other text, `Kit.Chip` for a filter |
| Filters above a list, folding away (TiboGearRoute) | Every filter on a `Kit.Card` under the header, on lines without labels, none in the settings panel; the addon lays the lines out. `Kit.FiltersButton` in the header, "Filters": gold while the card shows, it folds the card away, with a small `C_DIFF` dot (`Kit.ChangedDot`) while a filter is not its default. The rarely used filters on a line that `Kit.MoreButton` on the card opens ("More"): gold while the line is open, its label followed by a `C_DIFF` count of those not at their default. Both are drawn with `SetOpen(open, changed)` from what the addon keeps. A `Kit.FlatButton` Reset on More's line, shown only while a filter differs. TiboCraftProfit, with more filters than one line holds, does otherwise: one line that never folds, the same on every view, with the search and what is changed daily, and the view's other filters on the first page of its settings panel; a `Kit.MoreButton` "Filters" at the line's right end opens that page, gold while it shows, with the count of its filters not at their default and their names in its tooltip, and Reset left of it |
| One of a few, all in view | `Kit.Segments`, or `Kit.Radio` lines |
| One of many | `Kit.Dropdown` |
| A number in a range | `Kit.FlatSlider`; `Kit.Stepper` for - and + |
| One typed value | `Kit.ValueBox`; `Kit.EditBox` for free text |
| A long list | `Kit.ListRow`, `Kit.ColumnTitle` and `Kit.ListScrollBar`: only the rows in view exist |
| A scrolling column | `Kit.Scroll` |
| Help for the control under the mouse | `tipTitle` and `tipText` on the control; `Kit.HelpCard` to repeat it in a panel |
| A minimap button | `Kit.MinimapButton`; its tip a list, `{ "TiboX", "Click: ...", "Right-click: ..." }`, drawn as every Tibo button's: gold name, white lines, then the kit's muted "Drag: move" |

A widget two addons need goes into the kit, in the file it fits or a new one listed in `TiboKit.toc`. One only an
addon needs stays in that addon's own wiring file (`TiboGearRoute/Widgets.lua`, `TiboRoleBind/UI/Common.lua`,
`TiboCraftProfit/Theme.lua`). TiboGearRoute's source chips carry an arrow (`W.Chevron`) that opens a pop-up of that
source's options (`W.Popup`, built from kit pieces); the kit's blue dot (`Kit.ChangedDot`, `C_DIFF`) on an arrow, as
on Filters, means something behind it is not its default.

## How the pieces behave

- **A widget keeps no state.** A widget draws what it is told (`SetOn`, `SetSelected`, `SetLine`, `Kit.SetState`)
  and reports clicks to the callback its creator gave. The addon keeps the setting, then draws the widget again.
- **Button states**: `button.state` is "normal", "active" (gold) or "disabled"; set it with `Kit.SetState`.
  `Kit.SetLabel` changes the text and widens the button to fit.
- **Every control explains itself**: give it `tipTitle` (and `tipText`) and it shows a tooltip, gold title and
  wrapped text. A setting without help is unfinished.
- **Text is shown as given.** The kit translates nothing: the addon passes text already in the language the player
  chose on the Look card (`TiboKit.Language()`, [style-code.md](style-code.md)), which need not be the client's.
- **Every setting has its control in a window.** A slash command may set it too, never as the only way: a setting
  new to an addon comes with its row in that addon's settings (a kit setting, in the Look card).
- **Windows**: a global name so Esc closes them, dragged with the left button, strata `MEDIUM` unless the addon
  asks for another, so the spellbook and bags can sit on top to drag from. They fade in on opening.
- **Windows fit the screen, in one place.** The kit draws every window at the player's scale (`/tibo scale`, 70 to
  150%, one for all Tibo windows), smaller when it would not fit the screen with `Kit.MARGIN` free on every side, a
  docked side panel counted while it shows. It keeps the window on the screen, and its side panel too: it docks the
  panel again whenever it fits the window and after a drag. It reopens the window where the player left it. An addon
  lays its window out at the size it gives it, for scale 1: it never sizes or places a window from the screen's
  size, and never calls `SetScale` on one. Only the kit sizes a window, through `resize` ("Which piece"),
  which every Tibo window has: until the player resizes it with its grip, it takes its base size, or on the axes
  of `auto` 65% of the room on the screen at the player's scale (less a docked side panel), never under its base
  size, within the addon's minimum and maximum. When that size, or the one the player saved, does not fit the
  screen with the margin, the size shrinks first, down to the minimum, and only then the scale. It sizes the window
  again as it shows and when the screen, the scale or the side panel changes, never while the grip is held; the
  scale holds while the player resizes. What the kit remembers for this is in `TiboKitDB`.
- **The kit owns four scripts of a window**: `OnShow`, `OnSizeChanged`, `OnDragStart` and `OnDragStop`. Add to
  them with `HookScript`; `SetScript` on one of them takes the fitting or the remembered place away. `OnHide` is
  the addon's.
- **Text stays in its place, cut with "..." when longer.** The title of a `Kit.Shell` or `Kit.SidePanel` is one
  line ending 8 before the close X; a window with its own header controls left of the X names the leftmost with
  `Kit.TitleBefore(frame.title, control)`, and so does a frame built from `Kit.Header` and `Kit.CloseButton`. A settings row's label ends 8 before the row's controls, and its tooltip
  says it whole. A wrapping status line (`status = "tall"`) shows two lines at most, its dot by the first.
- **Nothing that the game protects changes in combat**: a window may open, a keybind may not change.

## Measures in use

A button is 24 high; a switch 36 by 18; a settings row 32. A card's title sits 14 in and 12 down, with a rule
under it at 32. The header is `Kit.HEADER` (52) tall and its title 17 points; the status bar is `Kit.FOOTER` (28), or
`Kit.FOOTER_TALL` (40) with two lines of text (`status = "tall"`);
the close button sits 14 in from the top right corner. Borders and rules are 1 pixel in dark; in classic a
window's border covers about 6 pixels inside its edge and a rule is a 13-pixel divider centred on the same line, so
keep content 8 or more in from a window's edge. A window sets only its own
width and height (TiboRoleBind: 960 by 680). Match what is beside the thing being added before inventing a
measure.

## Not there yet

- In a window made before a theme change, what an addon paints once or writes as a `|cff` code keeps the colour it
  had then.
- In classic, TiboGearRoute's closed settings sections are cards 28 tall, under the 32 the tooltip border needs:
  its corners overlap. Not seen in game.

## Words on screen

- Sentences a player understands without knowing the code: what it does, not what it is called inside.
- Name a state by what it means to the player ("Complete", "2 missing"), with the meaning's colour.
- A missing addon is said where its feature would be, with what is lost without it. In a settings row its state is
  written in `C_EMPTY` (`Kit.Hex` in the text) until `Kit.SettingsCard` can paint it.
