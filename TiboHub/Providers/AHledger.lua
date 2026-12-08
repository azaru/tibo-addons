-- TiboHub: AHledger as the provider of Sales (Sales.lua), from its public
-- API, the global AHledgerAPI: GetPrice(itemID) -> { quantity, soldPerDay,
-- median7d, median30d, low30d, high30d } or nil, and CREDIT, its credit
-- line. Through the hub: not tested in game.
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
        low30d = p.low30d, high30d = p.high30d }
end

function P.Credit()
    return AHledgerAPI.CREDIT
end

Hub.Registry.Add("sales", P)
