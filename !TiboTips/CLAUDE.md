# !TiboTips

One place to manage what every addon adds to every kind of tooltip: a window with a tab per kind of tooltip, the
addons that add to it, each with a switch for that kind, and beside them the last tooltip of that kind hovered,
split by who added which line, each of an addon's lines with its own check box to hide that line from every tooltip.
Each of those (an addon for a kind, a line) has three states: shown, never, or only while a modifier key is held;
the lines inside an addon's block and the addons' blocks can be put in order; options sign each addon's lines in the
real tooltip and tidy it (repeated lines, blank lines, a hint for lines behind a key). It acts upstream: `Core.lua`
replaces the game's three registration functions, `TooltipDataProcessor.AddTooltipPostCall`, `AddLinePreCall` and
`AddLinePostCall`, so that each callback another addon registers passes through a gate that can skip it. It reads
tooltip lines only while its window shows, or once any rule needs them (an order, a line rule, a key rule, repeated
or blank lines); with labels on it adds one; a line hidden, waiting for a key or moved it blanks and hangs again
when the tooltip shows (`Lines.lua`), the one place that touches lines already there. A unit
tooltip's text can be a secret value on this client, and other addons place textures by line index. The
repository's rules and map are in [../CLAUDE.md](../CLAUDE.md).

- The folder is `!TiboTips` (its `.toc` `!TiboTips.toc`, the title `TiboTips`): the `!` sorts it, and so loads it,
  before every other addon but its dependency, since several register at file load. The game passes the folder
  name as `addonName`, and names the saved variables file after it (`SavedVariables/!TiboTips.lua`). Quote it in a
  shell (`'!TiboTips'`).
- `## Dependencies: TiboKit`, for the windows; no TiboHub. The game loads TiboKit first, which registers no tooltip
  callback (grep `TiboKit/` for the three names before changing that); without TiboKit the game does not load this
  addon at all. No outside addon is named in the code: owners are folder names found on the call stack while the
  game runs.
- `.toc` order `Core.lua`, `Lines.lua`, `Locale.lua`, `UI.lua`, `Minimap.lua`. `Core.lua` holds the wrapping, the gate,
  the switches, the captures, the owners' colours, the labels, the lines' labels and the marking of hidden lines, and
  `TiboTipsDB`, and no player text or window, so nothing in it can fail before the three wrappers are in; its header has
  the rule for who registered, a callback's kind, a line's label, what a capture holds and the shape of `TiboTipsDB`
  (`off`, `offKinds`, `labels`, `hiddenLines`, `colors`, `minimap`, `ownerOrder`, `lineOrder`, `tidy`, `probe`). Only
  a named addon's callback is wrapped; the game's (a `Blizzard_` folder) and "?"'s (no folder, or a stack that cannot
  be read) reach the game as given. With every addon on, labels off, no hidden line and the window closed, tooltips
  must be as without this addon: same callbacks, same order, same arguments and return values, errors unchanged (no
  `pcall` around a callback), and the tooltip not even counted. While nothing needs the blocks (no order, no line
  rule, no key rule, neither repeated nor blank lines; the hint alone does not count) a gated call costs one upvalue
  read (`active`); once anything does, every gated post-call on every tooltip is counted and handed to `Lines.lua`.
- Line rules: `hiddenLines[folder][label]`, `true` (hidden) or a key name (shown only while it is held), the label a
  line's shown left text without colour and texture codes, trimmed (its right text when the left is empty); secret or
  non-string text has none and cannot be chosen. After each gated post-call returns, while any rule needs blocks,
  Core hands its block to `Lines.lua` (`ns.Lines.Add(tip, { owner, from, to, labelAt, key, labels })`, behind an
  existence check and a `pcall`), and the capture marks its lines `dropped`, `keyed` or `duplicate`. `Lines.lua`
  hooks a tooltip once, the first time a block is handed for it (`Show` through `hooksecurefunc`,
  `OnTooltipCleared` and `OnHide` through `HookScript` where `HasScript` says so), and on each `Show` plans which
  lines show and in which order (line rules read live, repeated and blank lines, the orders, the hint), blanks the
  others, hangs the lines in that order and shows the tooltip again to resize it; `MODIFIER_STATE_CHANGED` plans a
  shown tooltip with a keyed line again; `OnTooltipCleared` and `OnHide` put everything back. Its header has the
  details.
- Colours: `colors[folder]`, an index into the 12 of `PALETTE`, given once: the hashed one when no kept owner has
  it, else the next free one, wrapping only when all are taken. An addon removed keeps its slot.
- Switches: `off[folder]` (all of an owner, the older shape, still read) and `offKinds[folder][kind]` (a tooltip
  kind's number, or `"lines"` for its line calls), each `true` or a key name (`"lines"` only `true`), read by the
  gate when the callback runs. A post-call registered
  for every kind (any first argument that is not a plain number) takes its kind from the data's `type`, read only
  while the owner has a kind off or the window captures. Switching one kind on for an owner wholly off turns the
  whole switch into its other kinds, off one by one; `/tibotips on` and All on clear both. All on (`ns.AllOn`)
  clears every addon's and kind's rule, keys included, and every line rule `true`, and keeps line rules with a key
  and both orders.
- Captures: only while the window shows (`ns.SetCapturing`), only for tooltip post-calls on `GameTooltip` and
  `ItemRefTooltip` (by identity). The gate counts the lines before each callback and reads what it added after it
  returns (`<name>TextLeft<i>` and `TextRight<i>`, each step `pcall`ed, `issecretvalue` checked before any string
  operation, a secret or non-string text kept as a placeholder flag, never the value); the lines between two
  callbacks are an "other means" block; with labels on the label is added after the owner's lines are read and
  counted into the end. Eight a kind in memory, saved into `probe.captures` at logout.
- `UI.lua`: `/tibotips`, the windows and the rule menu, each built when first shown, after any switch is made, so a
  window that fails cannot undo it. The main window (`TiboTipsFrame`, a `Kit.Shell` with `resize` and `auto`: its size
  the kit's, 65% of the screen on both axes (never under its base, 860 by 560) until the player drags the grip, never
  under 860 by 520; `Layout` lays it out again on `onResize`, the list's column 45%, the panel at most the column's
  height; no status bar of the kit's): its header's summary, Options and Report; a `Kit.FlatButton` per tab with
  owners, gold the one shown; on the left a `Kit.Scroll` of rows built from `Kit.Skin`, `Kit.Switch` and the owner's
  colour; on the right the capture in a `Kit.Card` painted as a tooltip, in the order `ns.Arrange` gives (each line a
  row object, `row.line` the capture's line, `row.block` the arranged copy), its own `Kit.Scroll`, < and > to walk the
  captures kept; an owner's line with a label has a `Kit.Check` without a label at its left (14 high so two lines'
  boxes do not overlap, quieter while ticked); under the panel three notes; a footer from `Kit.StatusBar` holding the
  hint or what a command changed, and All on. A child frame's `OnUpdate` follows a drag each frame and otherwise
  redraws when a capture changed, at most every quarter second, only while it shows (the kit owns the window's
  `OnUpdate` and `OnShow`). Nothing goes to the chat.
  - Rules are drawn from `ns.Rule`, `ns.LineRule` and `RowRule` (Core.lua's precedence: never wins, a kind's own rule
    beats the addon's, a line's own rule beats its block's key, the game's own lines only on or off), not from the
    capture's `keyed`/`dropped`, so a change shows at once. Three looks: on, off, and behind a key, which is `C_DIFF`
    with a badge naming the key (`ns.KeyName`, which Lines.lua's hint reads too): a switch's knob in the middle, a
    check box's mark blue, the line at 60% alpha; a key of the whole block is on its heading only. A repeated line
    (`duplicate`) is drawn as a hidden one with a "repeated" badge. A left click on a keyed switch or line counts it
    as on and turns it off, the key dropped.
  - The rule menu is built here as the kit's drop-down list is drawn (`OpenMenu` is local to the kit), a frame
    named `TiboTipsMenu` over a click catcher. The kit's check box passes no mouse button: `row.check`'s `OnClick` is
    set again here, and `RegisterForClicks` lets the switch, the row and the check box take right clicks. Each pick
    holds the owner, kind or label it changes, never the pooled row.
  - Order: `ns.Reorder(order, shown, moved, before)` is the one place that works out a new order, pure: the keys on
    this tooltip in their new order replace, as one run, where the first of them stood in the kept list; keys of the
    kept list not on this tooltip keep their places around it. `ns.Arrange` orders as Lines.lua does: blocks before
    the first one handed stay on top; from line 1 no block is ranked. Dragging and Move up/down both go through it;
    `ns.DropIndex(slots, offset)` picks the slot from the offsets `DrawBreakdown` stores (`row.top`, `row.height`,
    `frame.top`, `frame.bottom`), not from `GetTop` on each row. The drag reads `GetCursorPosition` and
    `IsMouseButtonDown` behind existence checks.
  - Not built, on purpose: hiding an addon's heading line along with the lines under it once those are all hidden
    (an orphan heading). Nothing tells a heading from any other line without reading its text.
  - Options: `Kit.SidePanel` (`window.side`) with a card of `Kit.Check` rows, each with its line of help under it,
    the labels' one `window.labels`, built with the window so the check works before the panel first shows; the
    kit's Look card ends it. The minimap's check calls `ns.MinimapShown`/`ns.SetMinimapShown` when clicked (they are
    Minimap.lua's, loaded after).
  - The report (`TiboTipsReportFrame`, `/tibotips report` and the button) is the kit's `Kit.TextWindow`, the text
    selected for Ctrl+C, ending with the key rules (`ns.KeyRules`, behind an existence check), both orders and the
    tidy options; a wrong command shows it under the usage.
- `Minimap.lua`: the kit's `Kit.MinimapButton`, its state `TiboTipsDB.minimap` itself, built at `PLAYER_LOGIN`
  behind an existence check and a `pcall`; click `ns.Toggle`, right-click `ns.ShowReport`; the Options panel's
  check box and `/tibotips minimap` show or hide it. Its place on the minimap: Not tested in game.
- `Locale.lua`: English and Spanish (`tools/locale_check.lua` checks it). Folder names, the registration functions'
  names, the other tooltip kinds' names (`Enum.TooltipDataType`'s) and the values saved in `TiboTipsDB.probe` stay
  English; the four main kinds and the report's fixed wrap states are translated. The label line is the folder
  name, needing no text.
- Player-facing changes go into `CHANGELOG.md`.

## What only the game can tell

Seen in game (2026-12-20): only TiboKit loads before it; fifteen addons named by their folders, none unnamed, none
registered by the game; switching an addon off took its lines off the next tooltip and on brought them back; the
report copied whole; the registrations used kinds 0, 1, 2, 4, 5, 21, 23 and 24, and nobody registered for every
kind. Still open, after a `/reload` where it helps (it writes `TiboTipsDB.probe`, its `captures` included, to the
account's `SavedVariables/!TiboTips.lua`, [../docs/game.md](../docs/game.md)):

1. Taint: no "action blocked" message in a short session (tooltips over items and units, the auction house open),
   but the client kept no taint log, so nothing is written. To settle: `/console taintLog 1`, `/reload`, a longer
   session (tooltips in combat, the comparison tooltips, the world map), then `Logs/taint.log` naming TiboTips or
   not.
2. The window: `/tibotips`; the tabs show with their counts; hover a bag item, then a creature: each tab's right
   side shows that tooltip split by addon, each block in the addon's colour, and the rows say how many lines each
   added; < and > go back to the items crossed on the way to the window; the lists scroll with the wheel.
3. The capture's reading: the lines and colours match the real tooltip (a right side such as a price, an item's
   quality colour), an addon that hides another's lines does not make them vanish from its block, a unit tooltip
   with secret text shows the placeholder, and the comparison tooltips (Shift) leave the capture alone.
4. One kind off: switch an addon off on Items only; its lines leave item tooltips and stay on unit ones. On the
   addon with `off = true` saved from before, switching Items on brings its item lines back and keeps the rest off.
5. Labels: with the check box on, each addon's block in an item and a unit tooltip ends with a line naming it in
   its colour, the tooltip grown to hold it; none for an addon that adds nothing; and how an addon that places
   textures by line index, or rewrites the tooltip after the others, looks with labels on.
6. The report window: comes to the front when refreshed while open behind another window.
7. Hidden lines, with any other addon that rewrites tooltips after the fact disabled (and labels off): `/tibotips`,
   hover a bag item one addon adds two lines to, untick one of them in the panel. Hover the item again: that line
   is gone, no gap is left where it was, the tooltip is one line shorter, the lines below it (the other addons',
   a sell price with its coins) are whole and in place. Then a different item with the same line; then a unit
   whose addon line you hide the same way. Hide the last line an addon adds to a tooltip: nothing hangs below the
   tooltip's end. Tick it again: the line is back from the next tooltip. Report a screenshot of each, any Lua error,
   and whether a line flickered as the tooltip showed.
8. Keys: right-click an addon's switch on Items, Only while Shift is held: its row shows the Shift badge, its knob
   in the middle. Hover a bag item: its lines are gone, and the first line says `Shift +N` at its right; hold
   Shift: they come back while held. Then a single line of another addon, Only while Ctrl is held, the same way, and
   Left Alt (only the left key). Left-click the keyed switch: off. Report whether the tooltip resized cleanly when
   the key was pressed and let go, and any line left in the wrong place.
9. The menu: it opens under the switch or the line, at the window's scale, on top of everything; a click outside
   closes it; Esc closes the window and the menu with it.
10. Order: drag a line of an addon with two or more lines below its other one (a gold line shows where), and an
   addon's name above another's block; hover again: the real tooltip follows, the game's lines still on top. Move up
   and Move down in the menu do the same. Report whether the drag starts and ends where expected, and whether
   letting go outside the window drops it or not.
11. Options: the button opens the panel beside the window, gold while open; Hide repeated lines with two addons
   writing the same line; Merge blank lines; the hint off; the minimap button hidden and shown again.

A step that passes settles its comment: step 1 the one above the wrapping loop in `Core.lua`, 3 the one above `Line`
in `Core.lua`, 4 the one above `Wrapper` (every kind) and 5 the one above `Gate`; step 2 those above `Show`, `Title`
and `Icon` in `UI.lua`, 6 the one above `ShowReport`; step 7 the "Not tested in game" in `Lines.lua`'s header; steps
8 to 11 the "Not tested in game" above `Show` and the dragging section's in `UI.lua`, and the keys' in `Lines.lua`.

## Check

From `!TiboTips/` (details in [../docs/checking.md](../docs/checking.md)):

```bash
luajit tools/test.lua
```

`tools/render.lua` draws the main window (sixteen made-up addons, eleven on item tooltips, one off for items, one
repeating another's line; five item tooltips and a unit tooltip hovered through the addon's own gate): the Items tab,
the same at the window's least size (860 by 520) and at 1300 by 800, the Items tab with one line hidden by its check
box, with a line behind Ctrl, an addon behind Shift and the repeated line hidden (at 1300 by 800 and at the least
size), a line's right-click menu open, the options panel open, Units, Spells with nothing hovered yet, Game's own
lines, the Items tab after `/tibotips off` with labels on, and the report, for the repository's `tools/render.sh`.
Dragging cannot be drawn (the mock has no cursor): its arithmetic is `ns.Reorder` and `ns.DropIndex`, for
`tools/test.lua`.
