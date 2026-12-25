# TiboHub

One place for addons to read other addons' data: auction prices, item scores, recipes, quests, vendors, dungeon loot, rotation recommendations and more, whichever addon has them. **It does nothing by itself:** install it when another addon asks for it (CurseForge does so for you). It has no window, commands or settings.

## For addon authors

*   Ask for what you need, not for an addon: `TiboHub.Has("prices.Age")` says whether something installed answers it, or why not, and `TiboHub.Source("prices.Age")` which addon to tell the player to install.
*   Your addon keeps working when the player has another price, quest or crafting addon that TiboHub knows.
*   Every function is described in the comments of its file, and the README in the folder lists them all and how to add a provider.

## What it reads today

Auctionator, TradeSkillMaster, AHledger, Journalator, Forever Leveling BiS, Pawn, SkillUp Forever, What's Training?, QuestieDB, Dungeon Journal, Hekili Forever, Masque, Shortest Path Forever, Mapzeroth, Syndicator and DataStore. All optional.

## Notes

*   Built for WoW Forever.
*   GPL-3.0-or-later. Parts adapted from Profit, by seth (MIT License).
