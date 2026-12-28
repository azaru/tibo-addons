# TiboGearRoute

A World of Warcraft addon (Forever client, interface 16001) that plans the gear
of a character from its level to the level cap with as few swaps as possible:
items that last, from quests, dungeons, crafting and vendors.

Open it with its minimap button, the game's addon menu, or `/tgr`
(`/tibogearroute`).

## Addons it reads

None is a hard dependency: the addon always loads, the window counts the
missing ones, and the settings' Addons section says which and what is lost
without each.

| Addon | Folder in `Interface/AddOns` | Gives | Without it |
|---|---|---|---|
| Forever Leveling BiS (API version 4 or later) | `ForeverLevelingBiS` | item scores, specs and stat weights | there is no route at all |
| QuestieDB | `QuestieDB` | quest rewards and vendor gear | no open-world quests and no vendors are planned |
| Dungeon Journal | `ForeverDungeonJournal` | dungeon loot, dungeon quests, the list of dungeons | no dungeon loot is planned |
| SkillUp Forever | `SkillUpForever` | crafted gear and profession quests | no crafted gear is planned |
| Auctionator (optional) | `Auctionator` | the prices its scans saw at the auction house (crafted gear's materials too), and a shopping list of what to buy there | nothing is planned from the auction house, crafts have no cost unless TiboCraftProfit prices them, and no prices show |

It needs Forever Leveling BiS and at least one of QuestieDB, Dungeon Journal and SkillUp Forever. Pawn's scores don't stand in for Forever Leveling BiS's: it has no main spec, weapon setup or gain for gear that is no upgrade, which the route needs.

With TiboCraftProfit installed too, a craft costs what TiboCraftProfit says one
item of it costs: materials vendors sell at their price, and those the character
you are on can make at what making them costs, where that is cheaper. It knows
only that character's recipes, also for a craft another character makes. Without
it, or for a craft it can't price, a craft costs its materials at the prices
Auctionator's scans saw.

Other addons can read the gear the routes kept for your characters plan
(through TiboHub): TiboQoL warns before you abandon a quest whose reward a route
plans, or disenchant an item a route plans.

## Install

Copy the `TiboGearRoute` folder into
`World of Warcraft/_forever_/Interface/AddOns/`, together with the `TiboKit`
folder (its look and widgets) and the `TiboHub` folder (how it reads the addons
above), both required dependencies that its zip holds too, and the addons above,
and enable them in the game's addon list.

## A twink

The list on the filters' bar that says **Level up** is this character's goal. Pick **Twink at 19** (or 29, 39, 49, 59:
the last level of each battleground bracket) and `/tgr` shows its final set at that level instead of a route:

- For each slot, the best item the filters allow, however little better it is. The Swapping settings don't apply, nor
  do "From N levels under" a quest's or a boss's level: a quest counts from the level it asks for, and a boss's loot from the
  level the game lets you into its dungeon at (Shadowfang Keep from 11), as someone may take you through. For the new
  dungeons, whose entry level the game's data doesn't say, from the first level Dungeon Journal gives. Grouped by level, it says from which level you can have each piece.
- What you wear already and nothing beats is in a group of its own, and the status bar says how many of the pieces you have.
- One of the two trinkets is always the PvP one, your faction's Greater Insignia (rank 2 and 5250 honor), marked
  **for PvP**: it has no stats, so no score would pick it. It is there with the PvP vendors off too, and takes the
  slot of the trinket that scores less. Veto it to have two scored ones.
- **Gives experience** marks a quest's reward: handing the quest in may take you past the level.
- Under each piece, its best enchantment (or armor kit, scope, shield spike...) at that level, by Forever Leveling
  BiS's scores: who of your characters can make it, or the skill it takes, and what it costs. Hover it for the materials
  and the next best ones, often much cheaper. It says when the piece has it on already. By the game's data an
  enchanter's enchantment asks for no level; a kit does, of you and of the piece.
- **Buy** has all of it, for later levels too: gear, crafts, kits and the enchantments' materials, less what you hold.

- **Item sets** count: a piece that scores less goes in when what its set gives for wearing several makes up for it, and
  its tooltip says how many pieces are in and what they add together. Only bonuses that are stats, not procs.

Things to know: the set is scored with Forever Leveling BiS's stat weights for the level you stay at, whatever your
level now (a weapon's speed and what procs are worth, still by your level now); below 60 those weights are for
leveling, not for PvP, so set your own there if you want more stamina. Reputation, battleground and PvP vendors are off until you
turn them on in the Vendors chip's options. Of the enchantments only quests or reputation give, just the arcanums count, for head and legs: the
line names the quest and the level it asks for (50 or more), so for most twinks another of your characters does it. The set counts
what this character could get by then, not only what it can get now: gear worn with a profession it lacks (goggles, the Lucky Fishing Hat), a craft that binds
to its maker and a quest that asks for a skill, each marked **needs Engineering (150)** or whichever it is, up to the
skill trainers teach at that level (150 from 10, 225 from 20, 300 from 35); and what your scans saw at the auction house in the last three weeks,
however recent the Auction chip asks for. It doesn't count how many professions the pieces ask for together, and the other filters
still apply. A craft that asks for a specialization isn't told apart, and what no addon lists a source for and your scans never saw isn't in it.

## Buying and crafting

**Buy**, on the status bar, lists what the route buys at the auction house or crafts at your level. Untick what you
don't want, then **Make list**: it fills Auctionator's one list for this character, "TiboGearRoute: \<character\>",
with the items to buy and the materials of every craft, added up. What vendors sell is named under the button instead. What you already
hold isn't taken off.

### At the auction house

With Auctionator, the auction house's window has a **Route** tab, with two views:

- **My route**: what the route buys there at your level, and the materials of what it crafts, less what the character
  you are on holds. The list at the top shows another character's. It is empty of gear while the Auction chip of
  `/tgr` is off, as the route then buys nothing.
- **Best for gold**: for each slot, the best thing for sale over what you wear and own, whether the route takes it or
  not. Click a slot to see everything for sale for it, and one of those to buy it instead (again to take it out). "Gain
  for gold" sorts by points for the price, a price that is small for your level hardly counting; "Cheapest" by the gold
  each point costs; "Most gain" by points alone. Its price cap and smallest gain (5% of what you wear in the slot, to
  begin with) don't change the route; how old a price may be, the slots left out, the best quality and the points
  under which a gain is ignored are the route's. Type a **budget** and it lists only what gives the most points together for
  that gold, one item a slot, around what you put in or untick yourself (what you untick stays,
  to tick it again). A two-hander counts against both hands, and no pair of weapons to buy is proposed. With several specs
  it goes by the first.

**Search** looks up everything ticked in Auctionator's window, where you buy it; **Make list** keeps it in the
character's list instead. **Scan** starts Auctionator's scan. The settings' Display section has a switch for the tab:
turned off, it goes after a `/reload`.

### Your other characters

Each character's route is kept as it was last worked out, once you have opened `/tgr` on it. From any other one, pick
the character in the list at the top to see what it needs, what it buys and who crafts what; **Buy** then makes
its list.

The list that says **Route**, at the top of `/tgr`, has **Crafts**: what your route has crafted, whoever makes it, and under "For your other characters"
what this one makes for them, with its materials and how many are there. Once crafted it says to send it, and it leaves
the list when the character it is for has it, or with **Done**. The same list has **Vetoed**, the items you vetoed.

With Crafts showing, **Buy** is for that list: pick what you want to make, for this character or the others, and
**Make list** fills the same Auctionator list with the materials, less what you hold. Crafts for a later level start
unticked. Vetoed has no Buy. The bar keeps only the filters that change what shows: none over Vetoed; Professions, the
specs and the levels over Crafts; and over another character's route, how it is grouped and the levels.

## Commands

| Command | Does |
|---|---|
| `/tgr` | opens or closes the window |
| `/tgr refresh` | scores every item again |
| `/tgr reset` | forgets every saved cache and starts over |
| `/tgr debug` | prints a summary; the full dump is saved with the settings |
| `/tgr shot` | opens the window with its settings and takes a screenshot |

The settings are the same for every character of the account. To give one
character its own, turn on "This character uses its own settings" at the top of
its route settings: its filters and its Swapping and Display settings then
change for it alone.

The window opens where you left it, at the size you left it: drag the grip in
its bottom right corner to make it wider or taller (a taller list, wider rows),
and double-click the grip for its default size. `/tibo scale 70-150`, from
TiboKit, sets how big every Tibo window is drawn; a window shrinks further when
the screen has no room for it. The Look card, at the end of the route settings, sets the same size
and the theme.

Nothing is copied from the other addons: their data is read while the game
runs.

## License

GPL-3.0-or-later. See [LICENSE](LICENSE).
