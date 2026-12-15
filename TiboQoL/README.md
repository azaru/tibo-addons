# TiboQoL

A World of Warcraft addon (Forever client, interface 16001) of small
quality-of-life modules, each turned on and off in one settings window:

- **Flight bar**: while you fly from a flight master, a bar shows where you are
  flying to and the time left, filling as the flight goes.
- **PvP alert**: when an enemy player comes near, a sound of your choice, a big
  message with their name, class and level, and a small list of the enemies
  seen lately.

Open the settings with `/tibo qol`, its minimap button, or the game's options
(AddOns, TiboQoL).

## Install

Copy the `TiboQoL` folder into
`World of Warcraft/_forever_/Interface/AddOns/`, together with the `TiboKit`
folder (its look and widgets, a required dependency that its zip holds too),
and enable both in the game's addon list.

## Settings

The window lists General and then every module on its left: each module's
row has its name, a line on what it does and its on/off switch, so a module is
turned on or off right there. Click a row to see its page on the right: what
the module does, its switch again and its settings, which stay while the
module is off. The list scrolls with the mouse wheel when there are more
modules than fit, and the window remembers the row you last chose.

Every setting is the same for all the characters of the account.

| Page | Setting | Does |
|---|---|---|
| General | Minimap button | shows or hides the minimap button; drag the button to move it around the minimap |
| Flight bar | on/off switch | turns the flight bar on or off (on at first) |
| Flight bar | Place the bar | Move shows the bar, with a sample flight when you are not flying: drag it where you want it, then click Done (closing the window does too) |
| PvP alert | on/off switch | turns the PvP alert on or off (on at first) |
| PvP alert | Enemy nameplates | not a setting: says whether the game's enemy nameplates are on (see below) |
| PvP alert | Only if attackable | alerts only for enemies you can attack now (off at first: any hostile player) |
| PvP alert | Ignore levels below | ignores enemies more than this many levels below you; 0 ignores none (at first) |
| PvP alert | Same player again after, min | a player already alerted is alerted again only once unseen this long, each player on their own (5 at first) |
| PvP alert | Sound | the sound an alert plays: raid warning (at first), alarm clock, GM message, map ping, invitation, or none; choosing one plays it |
| PvP alert | Big message | a line mid-screen for each alert (on at first) |
| PvP alert | Messages at once | how many big messages show at once, 1 to 5 (3 at first) |
| PvP alert | Place the messages | Move shows sample messages where the big messages appear (even with Big message off): drag them where you want them, then click Done (closing the window does too) |
| PvP alert | Size of the messages, % | how big the big messages are drawn, 50 to 200 (100 at first); they stay where you placed them |
| PvP alert | List of enemies | the small list of the enemies seen lately (on at first); drag it to move it, close it with its X |
| PvP alert | Enemies listed, at most | 1 to 20 (8 at first) |
| PvP alert | Listed for, min | how long an enemy stays on the list once unseen (5 at first) |
| General | Look: Window size, %; Theme | the size of every Tibo window and their dark or classic look, from TiboKit |

## The flight bar

- The time is worked out from the length of each leg the flight master's route
  takes, at the speed of a flight on this client, and is 20% shorter when your
  character has the Legacy perk Frequent Flier. A flight with a leg the addon
  does not know shows the time flown instead, with no fill.
- It starts when the taxi leaves and hides when you land. Past its time it
  shows 0:00 until you land.
- After a `/reload` or a login in the middle of a flight, the bar picks it up
  again where it was.
- The addon knows each flight master of the route by the number the game gives
  it. Where the game does not give one, it looks the flight master up by name,
  which works only on an English client: elsewhere that flight shows the time
  flown.

## The PvP alert

- It sees an enemy player by their nameplate (up to about 40 yards), your
  target, your mouseover or your focus. Turn on the game's enemy nameplates,
  and to see players out of combat, always show nameplates; with them off its
  page says so, and only target, mouseover and focus are seen. It cannot see
  anyone in stealth: this client lets no addon read the combat log.
- Each enemy is alerted once, and again only after going unseen for the
  repeat time; seeing them again starts it over.
- The big message is one line, "<name> — Rogue 58", the name in its
  class's colour. Several alerts show at once, the newest on top, each fading
  after about 4 seconds; with all of them showing, a new one takes the
  oldest's place.
- The list shows the latest seen first, as many as set, and keeps each enemy
  for its own time, apart from the repeat time; it hides when it is empty.
- It is off in dungeons, raids and battlegrounds. Where the game hides a
  player's identity from addons, each new nameplate of them alerts.

## Where the data comes from

The flight masters and the length of each leg are copied from OpenMap (MIT, see
[NOTICE](NOTICE)); OpenMap need not be installed.

## License

GPL-3.0-or-later. See [LICENSE](LICENSE).
