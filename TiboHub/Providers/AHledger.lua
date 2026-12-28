-- TiboHub: AHledger as a provider of Sales (Sales.lua), of Prices
-- (Prices.lua, Price only: R) and of Lists (Lists.lua: L, at the end), the
-- first two from its public
-- API, the global AHledgerAPI: GetPrice(itemID) -> { minBuyout, quantity, soldPerDay,
-- median7d, median30d, low30d, high30d, updated (Unix time its numbers were
-- seen), snapshot (true while priced from the table the addon ships with) }
-- or nil, and CREDIT, its credit line. Rows and Evidence (this auction
-- house's). GetPrice catches its own errors (answers nil): read in AHledger
-- 0.16.5's API.lua. Through the hub: not tested in game.
-- Parts adapted from MIT-licensed code, (c) 2026 seth: see NOTICE.
-- License: GPL-3.0-or-later.
local Hub = TiboHub

local P = { key = "AHledger", name = "AHledger" }

function P.Api()
    return AHledgerAPI and AHledgerAPI.GetPrice and AHledgerAPI or nil
end

function P.Row(itemID)
    local p = AHledgerAPI.GetPrice(itemID)
    if not p then return nil end
    return { listed = p.quantity, perDay = p.soldPerDay, median7d = p.median7d, median30d = p.median30d,
        low30d = p.low30d, high30d = p.high30d, updated = p.updated }
end

function P.Evidence(itemID)
    local p = AHledgerAPI.GetPrice(itemID)
    if not p then return nil end
    return { scope = "house", perDay = p.soldPerDay, listed = p.quantity, updated = p.updated,
        seed = p.snapshot == true or nil }
end

function P.Credit()
    return AHledgerAPI.CREDIT
end

-- Prices: Price alone, from GetPrice's minBuyout (the lowest price seen),
-- with its credit line (Prices.Credit). Last of the price providers
-- (priority, below TradeSkillMaster's), so it is asked when neither
-- Auctionator nor TradeSkillMaster has a price. No Age: its `updated` dates
-- the whole table (its newest scan), not when this item was seen, and a
-- caller reads an age as the item's ("seen today", "none listed since"):
-- every item would read as seen at the table's date. Prices.Age answers nil
-- for its prices. Bundled: its API asks callers to say when a price is from
-- the table the addon ships with (snapshot), for Prices.Source.
local R = { key = P.key, name = P.name, Api = P.Api, Credit = P.Credit, priority = -3 }

function R.Price(_, itemID)
    local p = AHledgerAPI.GetPrice(itemID)
    return p and p.minBuyout or nil
end

function R.Bundled(_, itemID)
    local p = AHledgerAPI.GetPrice(itemID)
    return p and p.snapshot == true or false
end

-- Lists: the line its "/ahl list import" takes since 0.15.0, which no API
-- gives: "AHL-LIST:1:<name>:<id>x<count>,<id>x<count>" (read in AHledger
-- 0.16.6's Lists.lua, which keeps 100 items a list, 10000 of each and 40
-- letters of a name, and counts what is bought as its mail is taken). Not
-- tested in game.
local L = { key = P.key, name = P.name }

-- (its version when it can be read: one before 0.15 has no lists)
function L.Api()
    local major, minor = tostring(Hub.Registry.AddonVersion(P)):match("^(%d+)%.(%d+)")
    if major and tonumber(major) == 0 and tonumber(minor) < 15 then return nil end
    return P.Api()
end

function L.Line(name, items)
    local parts = {}
    for _, item in ipairs(items) do
        table.insert(parts, string.format("%dx%d", item.itemID, item.count))
    end
    return "AHL-LIST:1:" .. name:gsub("[:|]", " "):sub(1, 40) .. ":" .. table.concat(parts, ",")
end

function L.How() return "/ahl list import" end

Hub.Registry.Add("sales", P)
Hub.Registry.Add("prices", R)
Hub.Registry.Add("lists", L)
