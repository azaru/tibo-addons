-- TiboHub: Auctionator as the provider of Prices (Prices.lua) and of
-- AuctionHouse (AuctionHouse.lua): two provider tables, one per surface.
-- Prices and ages, by item ID and by link, and disenchant values come from
-- its public API (Auctionator.API.v1). Random suffixes, item lists, listed
-- counts and the prices of each day come from its own tables, which aren't
-- part of that API (so does a link's price while its API has no by-link
-- functions): read only while they have the shape expected (Auctionator.Database.db, keys
-- "<item ID>" and "gr:<item ID>:<index>"; Auctionator.Utilities.SuffixBonusIDs,
-- bonus ID -> index, and SuffixLabels, index -> the name's ending), else
-- answered as unknown.
-- AuctionHouse: only making shopping lists and searches are its public API
-- (Auctionator.API.v1); the rest reads its own tables (Config, EventBus, AH,
-- Constants, State, Shopping.ListManager), each capability only while the paths it needs are there.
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

-- The keys of its price table as a list of its own: the callers' loops may
-- yield, and a scan adds keys to the table meanwhile.
local function Keys(db)
    local keys = {}
    for key in pairs(db) do keys[#keys + 1] = key end
    return keys
end

function A.ItemIds(tick)
    local ok, db = pcall(function() return Auctionator.Database.db end)
    if not (ok and type(db) == "table") then return nil end
    local ids = {}
    for _, key in ipairs(Keys(db)) do
        tick()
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
        if num and (not day or num > day) then
            day, count = num, n
        elseif num and num == day and n > count then
            -- (one day under a number key, from older saved data, and a
            -- string key, from its writes since: the higher, as it keeps a day's)
            count = n
        end
    end
    return count
end

-- (its entry's `h` is the day's highest, `l` its lowest, only when they
-- differ; a day may be a number key, from older saved data)
function A.History(itemID)
    local ok, entry = pcall(function() return Auctionator.Database.db[tostring(itemID)] end)
    if not (ok and type(entry) == "table" and type(entry.h) == "table") then return nil end
    local lows, days = type(entry.l) == "table" and entry.l or {}, {}
    for d, high in pairs(entry.h) do
        local num = tonumber(d)
        local day = num and (days[num] or { day = num, low = high, high = high })
        if day then
            day.low = math.min(day.low, high, lows[d] or high)
            day.high = math.max(day.high, high)
            days[num] = day
        end
    end
    local list = {}
    for _, day in pairs(days) do list[#list + 1] = day end
    if #list == 0 then return nil end
    table.sort(list, function(a, b) return a.day > b.day end)
    return list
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
    for _, key in ipairs(Keys(base.db)) do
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
-- may really carry, `suffix` first. Kept by suffix (asked for every auction
-- price, and its tables don't change): the caller's to read, not to change.
local sameWords, sameWordsOf = {}, nil -- suffix -> list, and the table they were read from
function A.SuffixBonuses(suffix)
    local label = A.SuffixLabel(suffix)
    if not label then return { suffix } end
    local all = Auctionator.Utilities.SuffixBonusIDs
    if sameWordsOf ~= all then sameWords, sameWordsOf = {}, all end
    local list = sameWords[suffix]
    if not list then
        list = { suffix }
        for bonus in pairs(all) do
            if bonus ~= suffix and A.SuffixLabel(bonus) == label then table.insert(list, bonus) end
        end
        sameWords[suffix] = list
    end
    return list
end

-- (link or item string `link` as its item ID and its bonus IDs, or nil)
local function ParseLink(link)
    local itemString = link:match("|H(item:[^|]+)|h") or link:match("^(item:[^|]+)")
    if not itemString then return nil end
    local fields, start = {}, 1
    while true do
        local stop = itemString:find(":", start, true)
        table.insert(fields, itemString:sub(start, stop and stop - 1))
        if not stop then break end
        start = stop + 1
    end
    local id = tonumber(fields[2])
    if not id then return nil end
    -- (field 14: how many bonus IDs follow)
    local bonuses = {}
    for i = 1, tonumber(fields[14]) or 0 do
        local bonus = tonumber(fields[14 + i])
        if bonus then table.insert(bonuses, bonus) end
    end
    return id, bonuses
end

-- What its by-link API answers (Source/API/v1, DBKeyFromLink on Forever),
-- from its tables: a known suffix's own price and age, else the plain price
-- and no age. Its API finds the suffix by the name's words, one index for
-- words two bonus IDs share, hence every bonus ID of the same words here.
local function LinkPriceFromTables(caller, link)
    local id, bonuses = ParseLink(link)
    if not id then return nil end
    for _, bonus in ipairs(bonuses) do
        if Index(bonus) then
            for _, same in ipairs(A.SuffixBonuses(bonus)) do
                local price, age = A.VariantPrice(id, same)
                if price then return price, age end
            end
            return A.Price(caller, id), nil
        end
    end
    return A.Price(caller, id), A.Age(caller, id)
end

-- (pcall: on a legacy auction house client its API reads suffix tables that
-- only other clients' data defines; not tested in game)
function A.LinkPrice(caller, link)
    if type(link) ~= "string" then return nil end
    local api = A.Api()
    if api and api.GetAuctionPriceByItemLink and api.GetAuctionAgeByItemLink then
        local ok, price, age = pcall(function()
            return api.GetAuctionPriceByItemLink(caller, link), api.GetAuctionAgeByItemLink(caller, link)
        end)
        if ok then return price, age end
    end
    return LinkPriceFromTables(caller, link)
end

-- (its API calls Auctionator.Enchant's function, which only the Enchant
-- module of the client's game type defines: Source_Classic/Enchant on
-- Forever. Not tested in game)
function A.DisenchantPrice(caller, itemID)
    local api = A.Api()
    if not (api and api.GetDisenchantPriceByItemID) then return nil end
    local enchant = Auctionator.Enchant
    if not (type(enchant) == "table" and enchant.GetDisenchantAuctionPrice) then return nil end
    return api.GetDisenchantPriceByItemID(caller, itemID)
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
    startScan = { "Auctionator.Config.Get", "Auctionator.Config.Options.REPLICATE_SCAN",
        "Auctionator.State.FullScanFrameRef.InitiateScan", "Auctionator.State.IncrementalScanFrameRef.InitiateScan" },
    startQuickScan = { "Auctionator.State.IncrementalScanFrameRef.InitiateScan" },
    searchItem = { "Auctionator.AH.SendSearchQueryByItemKey", "Auctionator.Constants.CommodityResultsSorts",
        "Auctionator.AH.Events.CommoditySearchResultsReady" },
    shoppingList = { "Auctionator.API.v1.CreateShoppingList", "Auctionator.API.v1.ConvertToSearchString" },
    deleteLists = { "Auctionator.Shopping.ListManager.GetCount", "Auctionator.Shopping.ListManager.GetByIndex",
        "Auctionator.Shopping.ListManager.GetIndexForName", "Auctionator.Shopping.ListManager.Delete" },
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

-- Whether capability `name` (AuctionHouse.lua) is there; else false and the
-- paths missing. (Not Has nor Supports: the registry's mean something else.)
function H.Capable(name)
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

-- (what the Scan button of its own tab does, Source_ModernAH/Tabs/Auctionator/
-- Mixins/ScanButton.lua: its two scan frames exist once the auction house has
-- opened; asked first, as InitiateScan only says in chat that it can't)
function H.StartScan()
    if not H.Capable("startScan") then return false end
    local ok, started = pcall(function()
        local state = Auctionator.State
        if Auctionator.Config.Get(Auctionator.Config.Options.REPLICATE_SCAN) then
            if not state.FullScanFrameRef:CanInitiate() then return false end
            state.FullScanFrameRef:InitiateScan()
        else
            if state.IncrementalScanFrameRef.doingFullScan then return false end
            state.IncrementalScanFrameRef:InitiateScan()
        end
        return true
    end)
    return ok and started
end

-- (whatever scan its option picks; the game sets no limit between two of these)
function H.StartQuickScan()
    if not H.Capable("startQuickScan") then return false end
    local ok, started = pcall(function()
        local frame = Auctionator.State.IncrementalScanFrameRef
        if frame.doingFullScan then return false end
        frame:InitiateScan()
        return true
    end)
    return ok and started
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

-- (its maximum price: read in its code, not tested in game)
function H.SearchTerm(caller, name, quantity, most)
    return Auctionator.API.v1.ConvertToSearchString(caller, { searchString = name, isExact = true, quantity = quantity,
        maxPrice = most })
end

function H.MakeList(caller, name, terms)
    Auctionator.API.v1.CreateShoppingList(caller, name, terms)
end

-- (its API makes lists but neither names nor deletes them: its own list
-- manager, as its Shopping tab does)
function H.ListNames()
    if not H.Capable("deleteLists") then return nil end
    local manager, names = Auctionator.Shopping.ListManager, {}
    for i = 1, manager:GetCount() do names[i] = manager:GetByIndex(i):GetName() end
    return names
end

function H.DeleteList(name)
    if not H.Capable("deleteLists") then return end
    local manager = Auctionator.Shopping.ListManager
    if manager:GetIndexForName(name) then manager:Delete(name) end
end

function H.Search(caller, names, loose)
    local search = loose and Auctionator.API.v1.MultiSearch or Auctionator.API.v1.MultiSearchExact
    pcall(search, caller, names)
end

Hub.Registry.Add("auctionhouse", H)
