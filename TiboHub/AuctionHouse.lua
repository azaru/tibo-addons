-- TiboHub: what an auction addon does beyond its prices (those are
-- Prices.lua's): the auction duration set in it, its scans' auctions,
-- starting one, searching an item through its queue, shopping lists and its
-- own search
-- (Providers/Auctionator.lua today). Most of it is no public API of the
-- addon's, so each capability is used only while what it needs is there:
-- ask Has(capability), which asks the provider's Capable(capability) (true,
-- or false and "no <what>"). Capabilities:
--   "duration"      the auction duration set in the addon (PostHours)
--   "fullScan"      every auction of a full scan (OnFullScan)
--   "quickScan"     the browse results of a quick scan (OnQuickScan)
--   "startScan"     starting a scan of the whole auction house (StartScan)
--   "startQuickScan"  starting the quick scan (StartQuickScan)
--   "searchItem"    searching an item through the addon's queue, and hearing
--                   that any search has results (SearchItem, OnSearchResults)
--   "shoppingList"  shopping lists (SearchTerm, MakeList)
--   "deleteLists"   finding and deleting shopping lists (ListNames, DeleteList)
--   "search"        searching names in the addon's own window (Search)
-- While no provider is loaded every function answers nil or false, or does
-- nothing. Calls that name a caller pass the calling addon's own name on,
-- as the provider's API asks.
-- Parts adapted from MIT-licensed code, (c) 2026 seth: see NOTICE.
-- License: GPL-3.0-or-later.
local Hub = TiboHub

local AuctionHouse = {}
Hub.AuctionHouse = AuctionHouse

-- (also AuctionHouse.Status(need), .Ok(need), .Version(), .Statuses(need),
-- .Provider(name): Registry.Surface)
local CAN = {
    duration = { "PostHours" },
    fullScan = { "OnFullScan" },
    quickScan = { "OnQuickScan" },
    startScan = { "StartScan" },
    startQuickScan = { "StartQuickScan" },
    searchItem = { "SearchItem", "CanSearchItem", "OnSearchResults" },
    shoppingList = { "MakeList", "SearchTerm", "CanMakeLists" },
    deleteLists = { "DeleteList", "ListNames" },
    search = { "Search" },
}
local Live = Hub.Registry.Surface("auctionhouse", AuctionHouse, { can = CAN })

-- Whether capability `name` is there; else false and what is missing
-- ("no <what>"), for diagnostics. Asks the provider that answers the
-- capability's functions, else the first one even while its addon is not
-- loaded, so the answer names what it lacks.
function AuctionHouse.Has(name)
    local p = CAN[name] and Live(CAN[name][1]) or Hub.Registry.Pick("auctionhouse")
    if not p then return false, "no addon for it" end
    if not p.Capable then return false, "no " .. name end
    return p.Capable(name)
end

-- The hours an auction runs in game at the addon's duration setting, or nil.
function AuctionHouse.PostHours()
    local p = Live("PostHours")
    if not p then return nil end
    return p.PostHours()
end

-- Calls func(entries) after each full scan that reads every auction, entries
-- holding each auction's GetAuctionItemInfo (auctionInfo, legacy auction
-- house) or GetReplicateItemInfo (replicateInfo) values, which share indexes,
-- and its link (itemLink).
function AuctionHouse.OnFullScan(func)
    local p = Live("OnFullScan")
    if p then p.OnFullScan(func) end
end

-- Calls func(entries) after each quick full scan on the modern auction house:
-- browse results (itemKey, totalQuantity, minPrice), no auctions.
function AuctionHouse.OnQuickScan(func)
    local p = Live("OnQuickScan")
    if p then p.OnQuickScan(func) end
end

-- Starts the addon's own scan of the whole auction house, as its scan button
-- does (while the auction house is open). True when it started; false when
-- the addon can't scan now: one is under way, or the game's limit between
-- two full scans hasn't passed.
-- Not tested in game.
function AuctionHouse.StartScan()
    local p = Live("StartScan")
    return p and p.StartScan() or false
end

-- Starts the addon's quick scan (OnQuickScan's), whichever its scan button
-- does, while the auction house is open. True when it started; false when
-- one is under way or it can't.
-- Not tested in game.
function AuctionHouse.StartQuickScan()
    local p = Live("StartQuickScan")
    return p and p.StartQuickScan() or false
end

-- Calls func() whenever the addon has any search's results (one the player
-- starts too).
function AuctionHouse.OnSearchResults(func)
    local p = Live("OnSearchResults")
    if p then p.OnSearchResults(func) end
end

-- Whether an item can be searched through the addon's queue (which waits out
-- the server's throttle and retries searches the server drops): its results
-- come as the game's commodity search events.
function AuctionHouse.CanSearchItem()
    local p = Live("CanSearchItem")
    return p and p.CanSearchItem() or false
end

-- Searches item `itemID` through that queue (only once CanSearchItem()).
function AuctionHouse.SearchItem(itemID)
    local p = Live("SearchItem")
    if p then p.SearchItem(itemID) end
end

-- Whether shopping lists can be made.
function AuctionHouse.CanMakeLists()
    local p = Live("CanMakeLists")
    return p and p.CanMakeLists() or false
end

-- A shopping list's term for an item by its exact name, `quantity` of it
-- (nil: no quantity), for addon `caller`. With `most`, a price in copper for
-- one, searching the list leaves the item out while its lowest auction asks
-- more.
function AuctionHouse.SearchTerm(caller, name, quantity, most)
    local p = Live("SearchTerm")
    if not p then return nil end
    return p.SearchTerm(caller, name, quantity, most)
end

-- Replaces shopping list `name` with `terms` (SearchTerm's), for `caller`.
function AuctionHouse.MakeList(caller, name, terms)
    local p = Live("MakeList")
    if p then p.MakeList(caller, name, terms) end
end

-- The names of the shopping lists there are, the player's own and other
-- addons' too; nil when they can't be read.
-- Not tested in game.
function AuctionHouse.ListNames()
    local p = Live("ListNames")
    if not p then return nil end
    return p.ListNames()
end

-- Deletes shopping list `name`, for good; nothing when there is none.
-- Not tested in game.
function AuctionHouse.DeleteList(name)
    local p = Live("DeleteList")
    if p then p.DeleteList(name) end
end

-- Searches `names` in the addon's window (while the auction house is open),
-- each exactly, or with `loose` any item whose name has it (an item with a
-- random suffix is listed as "<name> of the Bear"), for `caller`. Errors
-- are ignored.
function AuctionHouse.Search(caller, names, loose)
    local p = Live("Search")
    if p then p.Search(caller, names, loose) end
end
