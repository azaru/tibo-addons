# Changelog

## 0.5.0 (unreleased)

- A tour: the first time the window opens, its cards go from reading a tooltip addon by addon to hiding, ordering and tidying its lines, and some ask you to try it. It goes on where you left it until you finish or skip it. Options, Look, shows it again. Not tested in game.
- Three states: an addon, for one kind of tooltip, or a single line can be shown always, never, or only while you hold Ctrl, Alt or Shift (or only the left or the right one). Right-click an addon's switch or a line in the window to choose; a left click turns it on or off. What waits for a key shows a small blue badge with the key's name.
- Reorder: drag a line up or down inside its addon's block, or an addon's name among the other addons, in the tooltip shown in the window. Right-click gives Move up and Move down too. The game's own lines stay on top.
- Options, a button at the top: sign each addon's lines in tooltips (off at first: a line with the addon's folder name, in its colour, under what it added), hide repeated lines, merge blank lines, a hint on the tooltip's first line when lines wait for a key (Ctrl +2), the minimap button, and the look of every Tibo window.
- In the window a line behind a key is drawn dimmer, a repeated one struck through with a "repeated" mark. The counts tell them apart ("1 line on this tooltip · 1 hidden · 1 with Ctrl"), the top of the window says how many lines are hidden, and the report lists the keys, the orders and the options.
- All on turns every addon on again, and shows every hidden line, but keeps the lines that wait for a key and the order you set.
- Hide single lines: in the window, each line an addon adds to the tooltip shown has its own check box. Untick it and that line is taken off every tooltip from the next one, the gap closed, while the addon's other lines stay. The line stays listed, faint and struck through, so you can tick it back.
- A line is known by its exact text: a line whose text changes from tooltip to tooltip (a character's name, a quest's title) is hidden only with that text.
- Each addon keeps its own colour, and no two share one while any of the twelve is free.
- A minimap button: a click opens or closes the window, a right-click opens the report, drag it to move it. `/tibotips minimap` hides it or shows it again.
- The window's size is taken from your screen, and it is resizable from its bottom right corner (the size is remembered; a double click on the corner forgets it). The list shows as many addons as fit and the tooltip panel grows to the window's height.
- The texts follow the language chosen on TiboKit's Look card for every Tibo addon: Automatic (the game's, the default), English or Español, after the reload it offers.
- `/tibotips` opens the main window: a tab per kind of tooltip (items, units, spells, world objects, other, the game's own lines) with how many addons add to it; on the left those addons, each in its own colour with a switch for that kind only, which turns its additions on or off from the next tooltip (the list scrolls); on the right the last tooltip of that kind you hovered, split into the game's lines and a block per addon, so you can tell who added which line.
- `<` and `>` walk back through the last 8 tooltips of each kind hovered while the window was open. The window reads tooltips only while it shows.
- An addon can be switched off for one kind of tooltip and kept on the others. An addon switched off whole before stays off.
- The text report: `/tibotips report`, or a button in the window. `/tibotips off <folder>` and `/tibotips on <folder>` switch one addon's tooltip additions, and show the window.
- It notes which addon adds what to tooltips. Everything shows in a window, in English or Spanish, with the text selected to copy; nothing goes to the chat. Needs TiboKit.
- Seen in game: it loads first, names each addon correctly, switching an addon off removes its lines, and the report copies whole.
