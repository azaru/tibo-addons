# TiboQoL

A World of Warcraft addon (Forever client, interface 16001) of small
quality-of-life modules, each turned on and off in one settings window:

- **Flight bar**: while you fly from a flight master, a bar shows where you are
  flying to and the time left, filling as the flight goes.
- **PvP alert**: when an enemy player comes near, a sound of your choice, a big
  message with their name, class and level, and a small list of the enemies
  seen lately.
- **Disenchant button**: give it an item once, and each click disenchants
  another copy of it from your bags.
- **Fast loot**: with the game's auto loot on, everything in the loot window
  is taken at once.
- **XP and gold**: a small window with the XP and the gold you have gained
  this session, how much an hour, and the time to your next level.
- **Undercut**: with an item in the auction house's Sell tab, a small panel at
  its right sets your price from the cheapest auction in one click.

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

The window takes its height from your screen. Drag the grip in its bottom
right corner to make it taller or shorter (from 400 to 900 pixels at 100%):
the list shows more or fewer modules and the pages follow, and the window opens
at that height next time. A double click on the grip goes back to the height
from the screen.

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
| Disenchant button | on/off switch | turns the disenchant button on or off (on at first); it shows only to a character who knows Disenchant |
| Disenchant button | Key | click it, then press a key (with Shift, Ctrl or Alt if you like; Esc cancels): that key disenchants the next one, as a left click on the button does (none at first) |
| Disenchant button | Remove the key | the key goes back to what the game binds it to |
| Fast loot | on/off switch | turns fast loot on or off (on at first) |
| XP and gold | on/off switch | shows the XP and gold window or hides it (on at first) |
| XP and gold | XP; Gold; Next level in | each line of the window shown or hidden (all on at first); XP and Next level in hide at the top level anyway |
| XP and gold | Size of the window, % | how big the window is drawn, 50 to 200 (100 at first); it stays where you placed it |
| XP and gold | Reset the session | starts the session over, as the window's Reset button does |
| Undercut | on/off switch | turns the undercut panel on or off (on at first); its settings are in the panel itself |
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

## The disenchant button

- Drop an item on the button (drag it from your bags, or pick it up and click
  the button): it becomes the item to disenchant, its icon on the button and
  the copies left in your bags in its corner. Each left click then disenchants
  the next copy in your bags, one click per item; the game's loot window opens
  as usual.
- Right-click it to forget the item; drop another to change it. Each character
  remembers its own.
- Shift-drag it to move it; it stays there.
- A key set on its page does what a left click does. It works only while the
  button shows, and meanwhile takes the place of whatever the game binds to
  that key; removing it gives the key back. Keyboard keys only, not mouse
  buttons.
- It does nothing in combat, and is not changed there: it catches up when
  combat ends. Worn copies of the item are never taken, only those in your
  bags.

## Fast loot

- It works with the game's auto loot (Interface options): with it on, the
  whole loot is taken as soon as the game has it, instead of item by item as
  the window draws. Holding the auto loot key (Shift at first) loots by hand,
  as it does with auto loot; with auto loot off, holding it takes everything
  at once.
- Turn off any other fast loot addon (such as Faster Loot): one is enough.

## XP and gold

- A session starts each time you log in; a `/reload` or a loading screen keeps
  it, and Reset (on the window or on its page) starts it over. Each character
  has its own.
- The pace an hour is the session's average: what you gained divided by the
  session's time. It shows after the first minute. The time to the next level
  is the XP left at that pace.
- Gold counts only money you loot, from corpses and chests, and your share of
  a group's loot: not mail, the auction house, trades, quest rewards or sales
  to a vendor. Money spent does not lower it.
- Drag the window to move it; it stays there for every character.

## Undercut

- It shows at the right of the auction house while an item is in the game's own
  Sell tab. Auctionator's Selling tab is another window: there, use the undercut
  in Auctionator's own options.
- At its top are the cheapest price and the next one. Each button under them
  shows the price it sets: the same as the cheapest, a percentage less (5 at
  first) or a fixed amount less (1 copper at first). Type the percentage and the
  amount in their boxes, the amount as `1g 20s`, `50s` or `5c`; a number alone is
  copper. A cut bigger than the price sets nothing.
- The button whose price is the one in the game's box is lit in gold.
- A click writes the price, and you post the item with the game's button. With
  "Post it with the same click" checked (off at first), the click posts it too,
  with the quantity and the duration in the game's window, unless a vendor pays
  more: then it only writes the price.
- When the cheapest auction is yours you can only match it.
- When the cheapest is at 70% of the next price or less, "Skip it" makes the
  buttons go by the next one, for that item only.
- At its bottom are what the price in the box leaves you after the auction
  house's 5% cut and what a vendor pays, in red when the vendor pays more.
- Gear is compared only with auctions of the same item level and the same random
  suffix (the suffix not tested in game yet), and only those with a buyout.

## Where the data comes from

The flight masters and the length of each leg are copied from OpenMap (MIT, see
[NOTICE](NOTICE)); OpenMap need not be installed.

## License

GPL-3.0-or-later. See [LICENSE](LICENSE).
