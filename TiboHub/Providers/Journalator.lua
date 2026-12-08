-- TiboHub: Journalator as the provider of Ledger (Ledger.lua). Its API has
-- no prices, so this reads its logs with Journalator.Archiving.GetRange(since,
-- section), sections "Posting", "Invoices", "Failures" and "Vendoring", each
-- entry carrying source = { realm, faction }. Through the hub: not tested
-- in game.
-- Parts adapted from MIT-licensed code, (c) 2026 seth: see NOTICE.
-- License: GPL-3.0-or-later.
local Hub = TiboHub

local J = { key = "Journalator", name = "Journalator" }

function J.Api()
    return Journalator and Journalator.Archiving and Journalator.Archiving.GetRange and Journalator.State
        and Journalator.State.Archive and Journalator or nil
end

-- A section of Journalator's logs on this realm and faction, from the stores
-- that reach back to `since` (so some entries are older).
local function Section(since, section)
    -- The realm as Journalator logs it: its regional ruleset ("PvP") where
    -- the client has regional names, when GetRealmName() is empty.
    local source = Journalator.State.Source
    local realm, faction, list = source and source.realm or GetRealmName(), UnitFactionGroup("player"), {}
    local ok, entries = pcall(Journalator.Archiving.GetRange, since, section)
    for _, e in ipairs(ok and type(entries) == "table" and entries or {}) do
        local s = type(e) == "table" and e.source
        if s and s.realm == realm and (not s.faction or s.faction == faction) then table.insert(list, e) end
    end
    return list
end

local function ItemID(link)
    return link and tonumber(link:match("item:(%d+)"))
end

function J.Log(since)
    local log = {}
    for _, e in ipairs(Section(since, "Posting")) do
        table.insert(log, { kind = "post", t = e.time, name = e.itemName, n = e.count, money = e.buyout })
    end
    for _, e in ipairs(Section(since, "Invoices")) do
        local kind = e.invoiceType == "buyer" and "buy" or e.invoiceType == "seller" and "sell"
        if kind and e.value then
            table.insert(log, { kind = kind, t = e.time, id = ItemID(e.itemLink), name = e.itemName, n = e.count,
                money = e.value, cut = kind == "sell" and (e.consignment or 0) or nil })
        end
    end
    for _, e in ipairs(Section(since, "Failures")) do
        table.insert(log, { kind = "return", t = e.time, name = e.itemName, n = e.count, how = e.failedType })
    end
    for _, e in ipairs(Section(since, "Vendoring")) do -- "sell", "purchase" or "buyback"
        if e.vendorType then
            table.insert(log, { kind = e.vendorType == "sell" and "vendorSell" or "vendorBuy", t = e.time,
                id = ItemID(e.itemLink), name = e.itemName, n = e.count,
                money = e.unitPrice and e.unitPrice * (e.count or 0) })
        end
    end
    return log
end

Hub.Registry.Add("ledger", J)
