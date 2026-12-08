-- TiboHub: Auctionator as the provider of Prices (Prices.lua) and of
-- AuctionHouse (AuctionHouse.lua): two provider tables, one per surface.
-- Prices and ages come from its public API (Auctionator.API.v1). Random
-- suffixes, item lists and listed counts come from its own tables, which
-- aren't part of that API: read only while they have the shape expected
-- (Auctionator.Database.db, keys "<item ID>" and "gr:<item ID>:<index>";
-- Auctionator.Utilities.SuffixBonusIDs, bonus ID -> index, and SuffixLabels,
-- index -> the name's ending), else answered as unknown.
-- AuctionHouse: only its shopping lists and searches are its public API
-- (Auctionator.API.v1); the rest reads its own tables (Config, EventBus, AH,
-- Constants), each capability only while the paths it needs are there.
-- Through the hub: not tested in game.
-- Parts adapted from MIT-licensed code, (c) 2026 seth: see NOTICE.
-- License: GPL-3.0-or-later.
local Hub = TiboHub

local A = { key = "Auctionator", name = "Auctionator" }

function A.Api()
    local api = type(Auctionator) == "table" and Auctionator.API and Auctionator.API.v1
    return api or nil
end

function A.Has(api)
    return api.GetAuctionPriceByItemID ~= nil and api.GetAuctionAgeByItemID ~= nil
end

function A.Price(caller, itemID)
    local api = A.Api()
    if not (api and api.GetAuctionPriceByItemID) then return nil end
    return api.GetAuctionPriceByItemID(caller, itemID)
end

function A.Age(caller, itemID)
    local api = A.Api()
    if not (api and api.GetAuctionAgeByItemID) then return nil end
    return api.GetAuctionAgeByItemID(caller, itemID)
end

-- (its API keeps every callback registered: several callers may subscribe)
function A.OnChanged(caller, func)
    local api = A.Api()
    if not (api and api.RegisterForDBUpdate) then return false end
    api.RegisterForDBUpdate(caller, func)
    return true
end

function A.ItemIds()
    local ok, db = pcall(function() return Auctionator.Database.db end)
    if not (ok and type(db) == "table") then return nil end
    local ids = {}
    for key in pairs(db) do
        local id = type(key) == "string" and tonumber(key:match("^(%d+)$"))
        if id then table.insert(ids, id) end
    end
    return ids
end

function A.Listed(itemID)
    local ok, entry = pcall(function() return Auctionator.Database.db[tostring(itemID)] end)
    if not (ok and type(entry) == "table" and type(entry.a) == "table") then return nil end
    local day, count
    for d, n in pairs(entry.a) do
        local num = tonumber(d)
        if num and (not day or num > day) then day, count = num, n end
    end
    return count
end

function A.LastScan()
    local state = type(Auctionator.SavedState) == "table" and Auctionator.SavedState or {}
    return math.max(state.TimeOfLastBrowseScan or 0, state.TimeOfLastReplicateScan or 0,
        state.TimeOfLastGetAllScan or 0)
end

-- (no pcall around the loop: tick() may yield, which the game's Lua refuses
-- across a pcall; the type checks guard it instead)
function A.Variants(tick)
    local variants = {}
    local counts = { items = 0, variants = 0 }
    local base = type(Auctionator) == "table" and Auctionator.Database
    local labels = type(Auctionator) == "table" and type(Auctionator.Utilities) == "table" and Auctionator.Utilities.SuffixBonusIDs
    if not (type(base) == "table" and type(base.db) == "table" and type(base.GetPrice) == "function"
        and type(base.GetPriceAge) == "function" and type(labels) == "table") then
        counts.unreadable = true
        return variants, counts
    end
    local suffixOf = {}
    for bonus, label in pairs(labels) do suffixOf[tostring(label)] = bonus end
    for key in pairs(base.db) do
        tick()
        local id, label = tostring(key):match("^gr:(%d+):(%d+)$")
        local suffix = label and suffixOf[label]
        local price = suffix and base:GetPrice(key)
        local age = price and base:GetPriceAge(key)
        if age then
            id = tonumber(id)
            if not variants[id] then
                variants[id] = {}
                counts.items = counts.items + 1
            end
            table.insert(variants[id], { suffix = suffix, price = price, age = age })
            counts.variants = counts.variants + 1
        end
    end
    return variants, counts
end

-- (the index of bonus ID `suffix` in Auctionator's suffix tables, or nil)
local function Index(suffix)
    local ok, index = pcall(function() return Auctionator.Utilities.SuffixBonusIDs[suffix] end)
    return ok and index or nil
end

function A.VariantPrice(itemID, suffix)
    local index = Index(suffix)
    if not index then return nil end
    local key = "gr:" .. itemID .. ":" .. index
    local ok, price, age = pcall(function()
        return Auctionator.Database:GetPrice(key), Auctionator.Database:GetPriceAge(key)
    end)
    if not ok then return nil end
    return price, age
end

function A.SuffixLabel(suffix)
    local index = Index(suffix)
    if not index then return nil end
    local ok, label = pcall(function() return Auctionator.Utilities.SuffixLabels[index] end)
    return ok and type(label) == "string" and label or nil
end

-- Auctionator keys a suffix's price by its words, and some words are two
-- bonus IDs ("of Intellect"): every bonus ID an item priced under `suffix`
-- may really carry, `suffix` first.
function A.SuffixBonuses(suffix)
    local list = { suffix }
    local label = A.SuffixLabel(suffix)
    if not label then return list end
    for bonus in pairs(Auctionator.Utilities.SuffixBonusIDs) do
        if bonus ~= suffix and A.SuffixLabel(bonus) == label then table.insert(list, bonus) end
    end
    return list
end

Hub.Registry.Add("prices", A)

-- AuctionHouse -------------------------------------------------------------

local H = { key = "Auctionator", name = "Auctionator" }

function H.Api()
    return type(Auctionator) == "table" and Auctionator or nil
end

-- Each capability (AuctionHouse.lua) and the paths it needs, from the global
-- table.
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

-- (not Has: the registry's Has(api, need) means something else)
function H.Supports(name)
    local absent = {}
    for _, path in ipairs(NEEDS[name]) do
        if not Exists(path) then table.insert(absent, path) end
    end
    if #absent == 0 then return true end
    return false, "no " .. table.concat(absent, ", ")
end

-- Auctionator labels its durations 12, 24 and 48 hours, but the Forever
-- client's auction house runs them for 2, 8 and 24 (checked in game).
local DURATIONS = { [12] = 2, [24] = 8, [48] = 24 } -- Auctionator's setting -> hours in game
function H.PostHours()
    local ok, setting = pcall(function() return Auctionator.Config.Get(Auctionator.Config.Options.AUCTION_DURATION) end)
    return ok and DURATIONS[setting] or nil
end

-- A full scan reads every auction on the legacy auction house, or with "Use
-- alternate slower scan mode" in Auctionator's Advanced options on the
-- modern one.
function H.OnFullScan(func)
    pcall(function()
        Auctionator.EventBus:Register({ ReceiveEvent = function(_, _, rawFullScan)
            if type(rawFullScan) == "table" then func(rawFullScan) end
        end }, { Auctionator.FullScan.Events.ScanComplete })
    end)
end

function H.OnQuickScan(func)
    pcall(function()
        Auctionator.EventBus:Register({ ReceiveEvent = function(_, _, rawScan)
            if type(rawScan) == "table" then func(rawScan) end
        end }, { Auctionator.IncrementalScan.Events.ScanComplete })
    end)
end

function H.OnSearchResults(func)
    pcall(function()
        Auctionator.EventBus:Register({ ReceiveEvent = function() func() end },
            { Auctionator.AH.Events.CommoditySearchResultsReady, Auctionator.AH.Events.ItemSearchResultsReady })
    end)
end

function H.CanSearchItem()
    return C_AuctionHouse and C_AuctionHouse.MakeItemKey and Auctionator.AH
        and Auctionator.AH.SendSearchQueryByItemKey and Auctionator.Constants
        and Auctionator.Constants.CommodityResultsSorts and true or false
end

function H.SearchItem(itemID)
    Auctionator.AH.SendSearchQueryByItemKey(C_AuctionHouse.MakeItemKey(itemID),
        Auctionator.Constants.CommodityResultsSorts, false)
end

function H.CanMakeLists()
    return Auctionator.API and Auctionator.API.v1 and Auctionator.API.v1.CreateShoppingList ~= nil or false
end

function H.SearchTerm(caller, name, quantity)
    return Auctionator.API.v1.ConvertToSearchString(caller, { searchString = name, isExact = true, quantity = quantity })
end

function H.MakeList(caller, name, terms)
    Auctionator.API.v1.CreateShoppingList(caller, name, terms)
end

function H.Search(caller, names, loose)
    local search = loose and Auctionator.API.v1.MultiSearch or Auctionator.API.v1.MultiSearchExact
    pcall(search, caller, names)
end

Hub.Registry.Add("auctionhouse", H)
