-- TiboHub: how fast items sell and what they usually go for, from a
-- sales-tracking addon (Providers/AHledger.lua today). A row:
--   { listed (on the auction house now), perDay (sold a day: an estimate
--     from auctions gone between players' scans, so on the high side),
--     median7d, median30d (its median price over 7 and 30 days), low30d,
--     high30d (its lowest and highest in 30 days) }
-- any field nil when unknown. Every function answers nil while no provider
-- is loaded. Errors of the provider's API are not caught: a caller that
-- wants them caught wraps the call in pcall.
-- Parts adapted from MIT-licensed code, (c) 2026 seth: see NOTICE.
-- License: GPL-3.0-or-later.
local Hub = TiboHub

local Sales = {}
Hub.Sales = Sales

-- (also Sales.Status(need), Sales.Ok(need), Sales.Version(): Registry.Surface)
local Live = Hub.Registry.Surface("sales", Sales)

-- Item `itemID`'s sales row, or nil without one.
function Sales.Row(itemID)
    local p = Live()
    if not p then return nil end
    return p.Row(itemID)
end

-- The line the provider's addon asks to credit its numbers with, or nil
-- when it has none (the caller then writes its own).
function Sales.Credit()
    local p = Live()
    if not p then return nil end
    return p.Credit()
end
