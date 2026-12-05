-- TiboKit data: Auctionator as the provider of Prices (Data/Prices.lua).
-- Prices and ages come from its public API (Auctionator.API.v1). Random
-- suffixes, item lists and listed counts come from its own tables, which
-- aren't part of that API: read only while they have the shape expected
-- (Auctionator.Database.db, keys "<item ID>" and "gr:<item ID>:<index>";
-- Auctionator.Utilities.SuffixBonusIDs, bonus ID -> index, and SuffixLabels,
-- index -> the name's ending), else answered as unknown.
-- License: GPL-3.0-or-later.
local Data = TiboKit.Data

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

Data.Registry.Add("prices", A)
