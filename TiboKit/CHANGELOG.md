# Changelog

## 0.1.0 (unreleased)

First version: the look and the widgets the Tibo addons share, taken out of TiboRoleBind.

- A tour of a window, one card at a time beside the part it is about: every Tibo addon with a window has one, shown the first time it opens out of combat and again from its Look card. Some cards ask you to try the part and go on once you have. Left half way, it goes on from the same card; a fight hides it until it ends. Not tested in game.
- A settings card can fold to its title, a click on the title opening it: TiboGearRoute's Look card does.
- `/tibo` lists the commands the Tibo addons add to it.
- `/tibo check` records what this game client's widgets and windows answer, for the addons' own tests; `/reload` afterwards saves it.
- `/tibo check` lists every kind of widget, not only 5 of 11. Seen in game: Button, CheckButton, EditBox, ScrollFrame, Slider and Cooldown failed with "CreateFrame(): Couldn't find inherited node 'no Frame'".
- `/tibo check` also lists the game's own tooltip, and the functions stored on each widget itself.
- One minimap button for every Tibo addon, in the game's own round look.
- A drop-down list opens at the size of the window it belongs to.
- Every Tibo window shrinks to fit a small screen and stays on it; `/tibo scale 70-150` sets how big they are all drawn, and a window you drag opens there again next time.
- The settings panel beside a Tibo window stays on the screen, also after a drag or a new size: when neither side has room, the window moves over for it. Escape in a number box puts its value back instead of taking what was typed.
- `/tibo theme classic` draws every Tibo window in the look of the game's own windows, with the game's frames, buttons, tabs and check boxes; `/tibo theme dark` puts back the dark look. A window already opened changes after `/reload`.
- On a Spanish client, `/tibo` and its messages are in Spanish.
- On a French or German client, the kit's own texts are in French or German too, as the rest of TiboRoleBind's windows are: the Look card, the minimap button's "Drag: move", the theme dialog, `/tibo` and its messages.
- Texts stay in their place in every Tibo window: a long window title or setting name is cut with "..." before the buttons beside it (the setting's tooltip says it whole), and a status line shows two lines at most.
- The settings of TiboCraftProfit, TiboGearRoute and TiboRoleBind end with a Look card: the size of every Tibo window, and the dark or classic theme.
- TiboCraftProfit and TiboGearRoute fold their filters away with the same Filters button, with the same small blue dot while a filter is not its default, and open their line of rarely used filters (Advanced, More) with the same button, followed by how many of them are not their default.
- Changing the theme out of combat, in a Look card or with `/tibo theme`, asks whether to reload the interface now, which shows it on every Tibo window, or later.
- The Look card chooses the language of every Tibo addon's texts from a drop-down list: Automatic (the game's), English or Español, on all your characters. A change offers to reload the interface, after which it shows.
- A Tibo window can be resized with a grip in its bottom right corner, in width and height, the size remembered; a double click on the grip goes back to its default size. It opens at its usual size until you resize it; TiboQoL's settings window takes its height from your screen. The windows of text to copy can be resized too.
- A settings card follows a window made wider or narrower: its settings stay at the right end, their names taking the room. TiboQoL's settings window does.
