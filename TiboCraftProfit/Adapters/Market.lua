local addonName, ns = ...

-- What TiboCraftProfit does with the auction addon beyond its prices (which come from TiboKit.Data.Prices): the auction
-- duration it posts for, its scans' auctions, searching an item through its queue, shopping lists and its own search.
-- Auctionator today; swapping it means rewriting this file. None of it is part of Auctionator's API but the shopping
-- lists and searches (Auctionator.API.v1), so each is used only while what it needs is there (Market.Has).
ns.Adapters = ns.Adapters or {}
local Market = {}
ns.Adapters.Market = Market

Market.provider = { key = "Auctionator", name = "Auctionator",
  Api = function() return type(Auctionator) == "table" and Auctionator or nil end }
Market.name = Market.provider.name

-- Each capability, and what it needs (paths from the global table; /tcp debug names the missing ones):
--   duration      the auction duration set in the addon (Market.PostHours)
--   fullScan      every auction of a full scan (Market.OnFullScan)
--   quickScan     the browse results of a quick scan (Market.OnQuickScan)
--   searchItem    searching an item through the addon's queue, and hearing that any search has results
--                 (Market.SearchItem, Market.OnSearchResults)
--   shoppingList  shopping lists (Market.SearchTerm, Market.MakeList)
--   search        searching names in the addon's own window (Market.Search)
local NEEDS = {
  duration = { "Auctionator.Config.Get", "Auctionator.Config.Options.AUCTION_DURATION" },
  fullScan = { "Auctionator.EventBus.Register", "Auctionator.FullScan.Events.ScanComplete" },
  quickScan = { "Auctionator.EventBus.Register", "Auctionator.IncrementalScan.Events.ScanComplete" },
  searchItem = { "Auctionator.AH.SendSearchQueryByItemKey", "Auctionator.Constants.CommodityResultsSorts",
    "Auctionator.AH.Events.CommoditySearchResultsReady" },
  shoppingList = { "Auctionator.API.v1.CreateShoppingList", "Auctionator.API.v1.ConvertToSearchString" },
  search = { "Auctionator.API.v1.MultiSearchExact" },
}

local function Exists(path)
  local value = _G
  for key in path:gmatch("[^.]+") do
    if type(value) ~= "table" then return false end
    value = value[key]
  end
  return value ~= nil
end

-- Whether capability `name` is there; else false and "no <what's missing>".
function Market.Has(name)
  local absent = {}
  for _, path in ipairs(NEEDS[name]) do
    if not Exists(path) then table.insert(absent, path) end
  end
  if #absent == 0 then return true end
  return false, "no " .. table.concat(absent, ", ")
end

-- The hours an auction runs in game at the addon's duration setting, or nil. Auctionator labels its durations 12, 24
-- and 48 hours, but this client's auction house runs them for 2, 8 and 24 (checked in game).
local DURATIONS = { [12] = 2, [24] = 8, [48] = 24 } -- Auctionator's setting -> hours in game
function Market.PostHours()
  local ok, setting = pcall(function() return Auctionator.Config.Get(Auctionator.Config.Options.AUCTION_DURATION) end)
  return ok and DURATIONS[setting] or nil
end

-- Calls func(entries) after each full scan that reads every auction (legacy auction house, or "Use alternate slower
-- scan mode" in Auctionator's Advanced options on the modern one), entries holding each auction's
-- GetAuctionItemInfo (auctionInfo, legacy) or GetReplicateItemInfo (replicateInfo) values, which share indexes.
function Market.OnFullScan(func)
  pcall(function()
    Auctionator.EventBus:Register({ ReceiveEvent = function(_, _, rawFullScan)
      if type(rawFullScan) == "table" then func(rawFullScan) end
    end }, { Auctionator.FullScan.Events.ScanComplete })
  end)
end

-- Calls func(entries) after each quick full scan on the modern auction house: browse results (itemKey), no auctions.
function Market.OnQuickScan(func)
  pcall(function()
    Auctionator.EventBus:Register({ ReceiveEvent = function(_, _, rawScan)
      if type(rawScan) == "table" then func(rawScan) end
    end }, { Auctionator.IncrementalScan.Events.ScanComplete })
  end)
end

-- Calls func() whenever the addon has any search's results (one the player starts too).
function Market.OnSearchResults(func)
  pcall(function()
    Auctionator.EventBus:Register({ ReceiveEvent = function() func() end },
      { Auctionator.AH.Events.CommoditySearchResultsReady, Auctionator.AH.Events.ItemSearchResultsReady })
  end)
end

-- Whether an item can be searched through the addon's queue (which waits out the server's throttle and retries
-- searches the server drops): its results come as the game's commodity search events.
function Market.CanSearchItem()
  return C_AuctionHouse and C_AuctionHouse.MakeItemKey and Auctionator.AH
    and Auctionator.AH.SendSearchQueryByItemKey and Auctionator.Constants
    and Auctionator.Constants.CommodityResultsSorts and true or false
end
function Market.SearchItem(itemID)
  Auctionator.AH.SendSearchQueryByItemKey(C_AuctionHouse.MakeItemKey(itemID),
    Auctionator.Constants.CommodityResultsSorts, false)
end

-- Whether shopping lists can be made.
function Market.CanMakeLists()
  return Auctionator and Auctionator.API and Auctionator.API.v1 and Auctionator.API.v1.CreateShoppingList ~= nil
end
-- A shopping list's term for an item by its exact name, `quantity` of it (nil: no quantity).
function Market.SearchTerm(name, quantity)
  return Auctionator.API.v1.ConvertToSearchString(addonName, { searchString = name, isExact = true, quantity = quantity })
end
-- Replaces shopping list `name` with `terms` (Market.SearchTerm's).
function Market.MakeList(name, terms)
  Auctionator.API.v1.CreateShoppingList(addonName, name, terms)
end

-- Searches `names` in the addon's window (while the auction house is open), each exactly, or with `loose` any item
-- whose name has it (an item with a random suffix is listed as "<name> of the Bear"). Errors are ignored.
function Market.Search(names, loose)
  local search = loose and Auctionator.API.v1.MultiSearch or Auctionator.API.v1.MultiSearchExact
  pcall(search, addonName, names)
end
