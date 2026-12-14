local _, ns = ...

-- The sources of items this addon reads through TiboHub, under the
-- names the other files use:
--   ns.Catalog       TiboHub.Items: the game's items, their IDs, names and required levels
--   ns.QuestSource   TiboHub.Quests: the quests that give an item, and what each asks for
--   ns.VendorSource  TiboHub.Vendors: the NPCs that sell an item, and who they are
--   ns.DungeonSource TiboHub.Dungeons: dungeon loot, dungeon quests and the list of dungeons
--   ns.Market        TiboHub.AuctionHouse: the auction addon's shopping lists
-- License: GPL-3.0-or-later.

local Data = TiboHub

ns.Catalog = Data.Items
ns.QuestSource = Data.Quests
ns.VendorSource = Data.Vendors
ns.DungeonSource = Data.Dungeons
ns.Market = Data.AuctionHouse
