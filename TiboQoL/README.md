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
- **Consumable cooldowns**: the tooltip of a potion, a healthstone, a bomb and
  other consumables says the cooldown they share, which the game leaves out.
- **XP and gold**: a small window with the XP and the gold you have gained
  this session, how much an hour, and the time to your next level.
- **Rested XP**: a window with the rested XP of each of your characters on this
  realm and faction, and how long until it is full.
- **Undercut**: with an item in the auction house's Sell tab, a small panel at
  its right sets your price from the cheapest auction in one click.
- **Quest leftovers**: a window listing what old quests left in your bags, to
  delete what no quest needs any more.
- **Quest types**: a window sorting the quests in your log by kind (dungeon,
  class, profession, chain, open world...), to keep the ones that matter and
  abandon the rest by group.

Open the settings with `/tibo qol`, its minimap button, or the game's options
(AddOns, TiboQoL). `/tibo qol items` opens the quest leftovers window,
`/tibo qol quests` the quest types window, `/tibo rested` (or
`/tibo qol rested`) the rested XP window.

## Install

Copy the `TiboQoL` folder into
`World of Warcraft/_forever_/Interface/AddOns/`, together with the `TiboKit`
folder (its look and widgets, a required dependency that its zip holds too),
and enable both in the game's addon list. The quest leftovers and quest types
windows also need the `TiboHub` folder and a quest database addon it reads
(QuestieDB); the quest types window also reads Dungeon Journal and Forever
Leveling BiS through it when they are there. The quest types window and the
disenchant button also read, through TiboHub, the gear your characters plan to
wear (TiboGearRoute's routes), when it is there. Without TiboHub or QuestieDB a
window says what is missing, and every other module works as before.

## Settings

The window lists General and then every module on its left: each module's
row has its name, a line on what it does and its on/off switch, so a module is
turned on or off right there. Click a row to see its page on the right: what
the module does, its switch again and its settings, which stay while the
module is off. The list scrolls with the mouse wheel when there are more
modules than fit, and the window remembers the row you last chose.

The window takes its height from your screen. Drag the grip in its bottom
right corner to make it taller or shorter (from 400 to 900 pixels at 100%):
the list shows more or fewer modules and the pages follow. Drag it to the
right to make it wider, as far as your screen allows: the pages and their
settings get the room, the list keeps its width. The window opens at that size
next time. A double
click on the grip goes back to the height from the screen and the first
width.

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
| Consumable cooldowns | on/off switch | adds the shared cooldown to tooltips or not (on at first) |
| XP and gold | on/off switch | shows the XP and gold window or hides it (on at first) |
| XP and gold | XP; Gold; Next level in | each line of the window shown or hidden (all on at first); XP and Next level in hide at the top level anyway |
| XP and gold | Size of the window, % | how big the window is drawn, 50 to 200 (100 at first); it stays where you placed it |
| XP and gold | Reset the session | starts the session over, as the window's Reset button does |
| Rested XP | on/off switch | records rested XP and shows its window, or neither (on at first); what was recorded is kept while it is off |
| Rested XP | Rested XP | Open opens the window, as `/tibo rested` does |
| Rested XP | Well Rested (Legacy) | the rank, 0 to 5, assumed for the characters whose own has not been read yet (0 at first) |
| Undercut | on/off switch | turns the undercut panel on or off (on at first); its settings are in the panel itself |
| Quest leftovers | on/off switch | turns the quest leftovers window on or off (on at first) |
| Quest leftovers | Quest leftovers | Open opens the window, as `/tibo qol items` does |
| Quest leftovers | Items kept | how many items you chose to keep; a click forgets them all, so they are listed again (this character only) |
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
- When one of your characters plans to wear the item (a gear plan, read
  through TiboHub), the button's tooltip says first, in red, who and from
  which level. The click still disenchants it.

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

## Rested XP

- Each character's rested XP is recorded while you play it, so a character
  shows once you have logged in on it with the module on. The others' is worked
  out from when they logged out: it fills four times faster in an inn or a city.
- A line shows the character's level, how full its rested XP is, and how many
  days until it is full, with the time it would take in an inn when it is away
  from one.
- The Legacy perk Well Rested adds 4% per rank to how much a character keeps and
  how fast it fills. Each character's own rank is read as you play it;
  for those not read yet, set one with the buttons 0 to 5 above
  the list, on the module's page, or with `/tibo rested 0-5`.
- Drag the grip in the window's bottom right corner to resize it; a double click
  on the grip makes it as tall as its lines again.

## Undercut

- It shows at the right of the auction house while an item is in the game's own
  Sell tab. Auctionator's Selling tab is another window: there, use the undercut
  in Auctionator's own options.
- At its top are the cheapest price and the next one. Each button under them
  shows the price it sets: the same as the cheapest, a percentage less (5 at
  first) or a fixed amount less (1 copper at first). Type the percentage and the
  amount in their boxes, the amount as `1g 20s`, `50s` or `5c`; a number alone is
  copper. A cut bigger than the price sets nothing.
- "Searching..." means the game has not answered yet for the item just put in:
  there is no price to click until it does.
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
  suffix, and only those with a buyout. The panel names that suffix ("Cheapest
  of the Wolf"): the game's own list mixes every suffix without saying which is
  which, so it may show cheaper ones.

## Quest leftovers

- The window lists the items in your bags (not the bank, not what you wear)
  that quests explain, in four groups, each item with the quests behind it.
  A row's tooltip is the game's own for that item, then why it is in its
  group, every quest that uses it (its level, what the item is to it, and
  whether it is done, not done or can be repeated), the quests that give it,
  its vendor and auction prices as read, and how many you carry:
  - **Leftovers**: every quest that uses the item is done, none can be
    repeated, and no quest gives it as a reward; and the item is only a
    quest's: a quest item with no auction price where Auctionator's prices
    can be read. Food, drink and tools never land here, even when vendors
    seem to pay nothing for them. "Delete next" deletes the first
    one, a row's Delete that one, one stack per click, with no question.
  - **Doubtful**: a quest that uses it is not done (abandoned or never taken:
    the game does not say which; the row says whether your class and race can
    still take it), can be repeated, or gives it as a reward. Keys, totems and
    attunement items end up here, never in Leftovers. So does an ordinary item
    a finished quest once asked for (meat, cloth, a potion, a drink): anything
    but a quest item, or a quest item that sells at auction; the row says it
    may be sold or used. A row's Delete asks the
    game's own confirmation first, as when you drag an item out of your bags.
  - **Starts a quest**: it begins a quest you have not done and do not have.
    Shown only, no Delete.
  - **No known use**: no quest uses it or gives it, it is a quest item (or a
    key or odd item that vendors do not buy), it has no use, teaches nothing,
    and has no auction price where Auctionator's prices can be read. This only
    rules out the uses known: the game asks before deleting.
- Anything whose quest is in your log is never listed, nor any item the addon
  cannot tell about for sure, nor a reagent or a tool of a recipe of one of
  your crafting professions (the recipes from SkillUp Forever through
  TiboHub, the tools as the game names them, an engineer's Gyromatic
  Micro-Adjustor; without SkillUp Forever, they are listed as before). A
  tool of your class (a rogue's Thieves' Tools) may still be listed: neither
  the game nor an addon this one reads says which item that is, so use Keep
  on it.
- Keep, on a row, hides that item from now on, on this character; Items kept,
  on its page, brings them all back.
- Nothing is deleted except by your click, and only after checking that your
  cursor holds nothing, that the item is still in that bag slot (or found
  again) and not busy, and that what was picked up is that item.
- The list follows your bags and quest log while the window is open.
- Drag the grip in the window's bottom right corner to make it wider, narrower,
  taller or shorter: the list and its rows follow, and the window opens at
  that size next time. A double click on the grip goes back to the first size.
- It needs TiboHub with its quest data (QuestieDB), one recent enough to list
  every quest; with an older QuestieDB the window says to update it and lists
  nothing, since an unfinished quest's item could look unused.

## Quest types

- The window lists the quests in your quest log, each in one group, the first
  that fits, in this order:
  - **Keep for later**: the ones you checked Keep on (on this character).
    These cannot be abandoned until you uncheck them.
  - **Dungeon and raid**: a dungeon's or a raid's quest, named on its row (from
    Dungeon Journal, or the game's own dungeon and raid tags).
  - **Leads to a dungeon**: a step or a breadcrumb toward a dungeon's or a
    raid's quest, which the row names, and "optional" when it is not needed.
  - **Class**: your class's quests.
  - **Profession**: a profession's or a skill's quests.
  - **Chain**: a quest that leads to another (the row names it) or follows an
    earlier one.
  - **Open world**: everything else.
- Each row may say elite, PvP, event, complete (ready to hand in) and upgrade
  reward (one of its rewards beats what your main spec wears, by Forever
  Leveling BiS's scores; any gain counts, where its own arrow waits for 5%)
  and gear planned for (one of its rewards is in the gear plan of one of your
  characters; the row's tooltip says who, which item and from which level).
- Abandon, on a row, and Abandon all, on a group, always ask first in the
  game's dialog box, which names every quest it will abandon (twelve at most:
  the rest wait for another click). Abandon all leaves out the quests ready to
  hand in, and those whose reward is in a gear plan, and says so; Abandon on
  such a quest's row says in its dialog whose gear it rewards. Nothing is abandoned except by its Abandon button, and
  only quests still in your log, still in that group and not kept, out of
  combat.
- Without Dungeon Journal, dungeon and raid quests come from the game's tags
  alone and the window says that dungeon chains are not known.
- Quests under a collapsed header in the game's quest log may not be listed:
  expand them first.
- The list follows your quest log while the window is open.
- Drag the grip in the window's bottom right corner to make it wider, narrower,
  taller or shorter: the list and its rows follow, and the window opens at
  that size next time. A double click on the grip goes back to the first size.

## Where the data comes from

The flight masters and the length of each leg are copied from OpenMap (MIT, see
[NOTICE](NOTICE)); OpenMap need not be installed. The quests behind each item in
the quest leftovers window, and the kinds of quests in the quest types window,
are read through TiboHub as you open them; so are the gear plans, which the
disenchant button also reads while it shows.

## License

GPL-3.0-or-later. See [LICENSE](LICENSE).
