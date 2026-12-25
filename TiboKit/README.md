# TiboKit

A World of Warcraft addon (Forever client, interface 16001): the look and the widgets every Tibo addon shares, and
the settings that apply to all of them at once. Every Tibo addon but TiboHub needs it. It has no settings window:
its settings are on the Look card of the other addons' settings, and in `/tibo`.

- **Look card.** The settings of TiboCraftProfit, TiboGearRoute, TiboRoleBind, TiboQoL and TiboTips end with a card
  called Look. What it sets is the same in each, for every Tibo addon and on all your characters:
  - **Window size, %**: how big every Tibo window is drawn, from 70 to 150. A window shrinks further when the
    screen has no room for it.
  - **Theme**: dark, or classic, drawn with the game's own frames, buttons, tabs and check boxes. A change, out of
    combat, asks whether to reload the interface now or later; a window already opened shows the new theme after
    the reload.
  - **Language**: the language every Tibo addon shows its texts in: Automatic (the game's, at first), English or
    Español. A change offers to reload the interface, after which it shows. An addon with no texts in that
    language shows them in English.
  - **Tour**: shows again the cards that say what each part of that window is for, as the first time it opened.
- **Windows.** Every Tibo window fits the screen, opens again where you left it, and can be resized from the grip
  in its bottom right corner, in width and height; it opens at the size you gave it. A double click on the grip
  goes back to its default size. The windows of text to copy can be resized too.
- **Minimap buttons.** Each Tibo addon that has a minimap button gets it from TiboKit: the same round look, the
  same tip, and dragged around the minimap's edge. Each addon shows or hides its own.
- `/tibo`: lists the commands the Tibo addons add under it, in the chat.
  - `/tibo scale 70-150`: the same as Window size, %; `/tibo scale` alone says the size now.
  - `/tibo theme dark` and `/tibo theme classic`: the same as Theme; `/tibo theme` alone says the theme now.
  - `/tibo check`: records what this game client's widgets and windows answer, for the addons' offline tests;
    `/reload` afterwards saves it.

TiboKit's own texts (the Look card, `/tibo` and its answers, the minimap buttons' "Drag: move") are in English and
Spanish, and in French and German on a French or German game.

Not tested in game: the window size, the theme and its reload dialog, the language, resizing a window, the Look
card, windows staying on a small screen, and the French and German texts. `/tibo check` has run in game; the fix
that makes it list every kind of widget has not.

## Install

Copy the `TiboKit` folder into `World of Warcraft/_forever_/Interface/AddOns/` and enable it in the game's addon
list, with the Tibo addons that need it. It needs no other addon.

## License

GPL-3.0-or-later (`LICENSE`).
