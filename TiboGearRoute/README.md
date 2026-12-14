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
| Auctionator (optional) | `Auctionator` | the prices its scans saw at the auction house (crafted gear's materials too), and a shopping list of what to buy there | nothing is planned from the auction house, crafts have no cost, and no prices show |

It needs Forever Leveling BiS and at least one of QuestieDB, Dungeon Journal and SkillUp Forever.

## Install

Copy the `TiboGearRoute` folder into
`World of Warcraft/_forever_/Interface/AddOns/`, together with the `TiboKit`
folder (its look and widgets) and the `TiboHub` folder (how it reads the addons
above), both required dependencies that its zip holds too, and the addons above,
and enable them in the game's addon list.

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

The window opens where you left it. `/tibo scale 70-150`, from TiboKit, sets how
big every Tibo window is drawn; a window shrinks further when the screen has no
room for it. The Look card, at the end of the route settings, sets the same size
and the theme.

Nothing is copied from the other addons: their data is read while the game
runs.

## License

GPL-3.0-or-later. See [LICENSE](LICENSE).
