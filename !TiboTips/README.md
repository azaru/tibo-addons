# TiboTips

A World of Warcraft addon (Forever client, interface 16001): one place to manage
what your addons add to tooltips, of every kind (items, units, spells,
objects...).

It loads before your other addons and notes which addon asks the game to run
something on each kind of tooltip. You can then see which addon added each
line; show an addon's tooltip additions, for one kind of tooltip, or single
lines of an addon, always, never, or only while you hold a key; put the lines
and the addons in the order you like; and have each addon's lines signed with
its name, all without reloading. Nothing is written to the chat.

- `/tibotips`: opens the window. Drag its bottom right corner to make it
  bigger or smaller; it remembers the size (a double click on the corner gives
  back the size it takes from your screen).
  - A tab per kind of tooltip (Items, Units, Spells, World objects, Other, and
    Game's own lines for addons that change the lines the game writes), each
    with how many addons add to it.
  - On the left, those addons, each in its own colour, with its title, a line
    about the tooltip on the right (how many lines it added, how many are
    hidden, repeated or wait for a key, nothing, off) and a switch for this
    kind only. A change applies from the next tooltip and is kept across
    sessions.
  - On the right, the last tooltip of that kind you hovered while the window
    was open, in the order it shows: the game's own lines, then a block per
    addon in its colour with the lines it added, an addon switched off, and
    lines added by other means. `<` and `>` walk back through the last 8 of
    each kind. The window reads tooltips only while it is open.
  - Each line an addon added has a small check box at its left: untick it to
    take that line off every tooltip, from the next one (the tooltip closes
    the gap). The line stays listed, faint and struck through, to tick it
    back.
- **Three states.** A left click on a switch or a check box turns it on or
  off, as always; on one waiting for a key it turns it off, the key dropped.
  A right click on an addon's row, its switch or a line opens
  a small menu: **Always show**, **Only while Ctrl / Alt / Shift is held**
  (or only the left or the right one of those keys), **Never show**, and for
  a line **Move up** and **Move down**. What waits for a key shows a small
  blue badge with the key's name: the switch's knob sits in the middle, the
  check box's mark turns blue, and the line is drawn dimmer. Hold the key
  over a tooltip and its lines come back. On Game's own lines there is no
  key: an addon there is on or off. A kind's own choice wins over a key set
  for the whole addon, and a line's own choice over its addon's.
- **Order.** In the tooltip on the right, drag a line up or down inside its
  addon's block, or an addon's name among the other addons' blocks; a gold
  line shows where it will land. The game's own lines stay on top, and lines
  added by other means do not move. The order applies to every tooltip, from
  the next one. Lines with no text (or a hidden one, such as some unit names)
  cannot be moved. A tooltip whose first line comes from an addon is never
  reordered.
- **Options** (the button at the top): a panel beside the window.
  - **Sign each addon's lines** (off at first): a line with the addon's
    folder name, in its colour, goes under the lines each addon adds. An
    addon that adds nothing gets no line.
  - **Hide repeated lines**: a line that says the same as one above it is
    hidden; the window shows it struck through, marked "repeated".
  - **Merge blank lines**: empty lines in a row show as one.
  - **Show a hint for lines behind a key** (on at first): while lines wait
    for a key, the tooltip's first line says so, for example `Ctrl +2`.
  - **Minimap button**: a click on it opens or closes the window, a
    right-click opens the report; drag it around the minimap.
  - The look of every Tibo window: its size, the theme and the language.
- **All on**: switches every addon back on, for every kind, an addon or a
  kind waiting for a key too, and shows every hidden line. Lines that wait for
  a key, and the order you set, stay.
- **Report** (the button, or `/tibotips report`): what this session saw, as
  text selected for you to copy (Ctrl+C, Cmd+C on macOS), with the keys, the
  orders and the options.
- `/tibotips off <folder>` and `/tibotips on <folder>`: an addon off or on for
  every kind, typed, with the folder's name in `Interface/AddOns`; the window
  opens with what changed at its bottom. `/tibotips minimap` hides or shows
  the minimap button, as its check box does.

Limits: only what an addon adds through the game's tooltip callbacks can be
switched or labelled. Lines an addon adds by other means (hooking a tooltip
directly, its own tooltip frames) stay as they are; the window shows those
between two addons' blocks as "added by other means", and misses those added
after the last one. A label goes under an addon's block, not above it, and with
labels on an addon that places icons by line number, or one that rewrites the
tooltip afterwards, may look different. A hidden line is known by its exact
text: one whose text changes (a character's name, a quest's title) can only be
hidden for that text, and the same text from the same addon is hidden (or
waits for its key, or keeps its place) on every kind of tooltip. Hiding lines,
keys, the order and the window are not tested in game yet; an
addon that places icons by line number, or rewrites the tooltip afterwards, may
not take a hidden line well. If tooltips misbehave or the game blames TiboTips for an action it
blocked, disable it in the addon list and say so.

## Install

Copy the `!TiboTips` folder into `World of Warcraft/_forever_/Interface/AddOns/`
and enable it in the game's addon list, with TiboKit, which it needs: without
TiboKit the game does not load it. The `!` is part of the name: it is what
makes the game load it first, right after TiboKit.

## License

GPL-3.0-or-later (`LICENSE`).
