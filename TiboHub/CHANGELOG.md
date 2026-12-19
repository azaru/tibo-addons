# Changelog

## 0.1.0 (unreleased)

First version: one place for addons to read other addons' data, each kind behind one interface.

- Auction prices from Auctionator, item scores from Forever Leveling BiS, professions and recipes from SkillUp Forever, items, quests and vendors from QuestieDB, and dungeon loot from Dungeon Journal.
- Rotation recommendations and the talent tree from Hekili Forever, skins for buttons and icons from Masque, and highlight marks around a frame from LibCustomGlow, when an addon has loaded it.
- What an auction addon does beyond prices (its auction duration, its scans, item searches, shopping lists, made, named and deleted, and its search) from Auctionator, how fast items sell from AHledger, and the player's trades from Journalator's logs.
- From Auctionator, also an item's price by its link (a random suffix's own price) and what it is worth disenchanted; how many were listed is a day's highest count. And an item's lowest price on each day it was seen.
- `Prices.ItemIds` takes an optional function called for each entry read, so that a caller can spread it over frames; the list `Prices.SuffixBonuses` gives is kept, and is not to be changed.
- From QuestieDB, also where an NPC stands: its zone and its place on that zone's map.
- From Forever Leveling BiS, also the player's wish lists and how close their gear is to its best in slot (its API 6), and scores with any armor type for a character with an armor filter of its own.
- From SkillUp Forever, also a recipe's skill-up colours, what a number of crafts take to buy or gather, the routes' shopping lists, and a call when they change.
- From QuestieDB, also who drops an item and the quest or spell it gives, the quests a quest needs first and what closes it, and what an NPC does (vendor, trainer, repair...). Read through the access QuestieDB gives addons, or an older QuestieDB's own tables.
- From Dungeon Journal, also raids and quest chains, each apart from the dungeons; loot shared between bosses, a quest's extra rewards and the quests before it; which loot drops from ordinary enemies and which comes with a random suffix; and which dungeons are inside one faction's city.
- From Journalator, also each trade's deposit and character, the item of a posting or a returned auction, a sale's item from the same character's posting, a refund counted once, an item's all-time totals with Journalator_Statistics, and a call when it logs more trades (with Auctionator loaded).
- Other addons can give Hekili Forever their buttons, so it shows their keys and highlights them. While an addon listens, its three displays are worked out even when the player hides them. A talent tree picked through TiboHub becomes the player's own choice in Hekili, until they pick another priority there.
- From Shortest Path Forever, how long it takes to get somewhere and guidance through a list of places, in their order.
- Nothing to set up and no saved data: it answers whatever addon asks, from whichever of those addons is installed.
