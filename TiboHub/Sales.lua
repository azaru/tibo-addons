-- TiboHub: how fast items sell and what they usually go for, from
-- sales-tracking addons (Providers/AHledger.lua: rows and evidence;
-- Providers/TradeSkillMaster.lua: evidence only). A row, this auction
-- house's, from the first loaded provider that has Row:
--   { listed (on the auction house now), perDay (sold a day: an estimate
--     from auctions gone between players' scans, cancelled ones too, so on
--     the high side), median7d, median30d (its median price over 7 and 30
--     days), low30d, high30d (its lowest and highest in 30 days), updated
--     (Unix time `listed` is from) }
-- any field nil when unknown. Evidence, from every loaded provider at once,
-- an entry per provider that knows the item:
--   { key, name (the provider's), scope ("house": this auction house;
--     "region": the region's auction houses, each figure averaged over
--     them; "yours": the player's own auctions), perDay (units sold a day,
--     in scope: for "region", per auction house), rate (share of auctions
--     that end in a sale, 0 to 1, in scope; for "yours", units sold out of
--     sold, cancelled and expired), price (what one sells for on average, in
--     scope, copper: sales, not listings), days (for "yours": the days the rate is
--     over), listed (on this auction house now, whatever scope: a provider
--     may count units or auctions), updated (Unix time its data is from),
--     seed (true: the addon's bundled table, not data it has synced) }
-- any field but key and name nil when unknown. A provider has Evidence(itemID)
-- -> that table without key and name, or nil; or only Row, read as
-- { scope = "house", perDay, listed } from its row. Every function answers
-- nil, or empty, while no provider is loaded. Errors of the provider's API
-- are not caught (Evidence's aside): a caller that wants them caught wraps
-- the call in pcall.
-- Parts adapted from MIT-licensed code, (c) 2026 seth: see NOTICE.
-- License: GPL-3.0-or-later.
local Hub = TiboHub

local Sales = {}
Hub.Sales = Sales

-- (also Sales.Status(need), Sales.Ok(need), Sales.Version(), Sales.Statuses(need),
-- Sales.Provider(name): Registry.Surface)
local Live, Each = Hub.Registry.Surface("sales", Sales, {
    with = { Credit = "Row" },
    from = { Evidence = { "Evidence", "Row" } },
})

-- Item `itemID`'s sales row, or nil without one.
function Sales.Row(itemID)
    local p = Live("Row")
    if not p then return nil end
    return p.Row(itemID)
end

-- The line the addon that gives Row asks to credit its numbers with, or nil
-- when it has none (the caller then writes its own). Never another
-- provider's: the credit goes with the rows.
function Sales.Credit()
    local p = Live("Credit")
    return p and p.Credit() or nil
end

-- Provider `p`'s evidence from its row, for one that has Row and no Evidence.
local function FromRow(p, itemID)
    local row = p.Row(itemID)
    return row and { scope = "house", perDay = row.perDay, listed = row.listed } or nil
end

-- Every loaded provider's evidence that item `itemID` sells, in the order
-- they are tried: a new list of the entries above (empty with none), each a
-- table of its own. An entry with neither perDay nor rate is left out: it is
-- no evidence of selling. Unlike the other functions, each provider is asked
-- under pcall and one that errors is skipped, so one addon's error does not
-- hide the others' evidence.
function Sales.Evidence(itemID)
    local out, evidence, rows = {}, {}, {}
    for p in Each("Evidence") do evidence[p] = true end
    for p in Each("Row") do rows[p] = true end
    for _, p in ipairs(Hub.Registry.Providers("sales")) do
        local ok, e = false, nil
        if evidence[p] then
            ok, e = pcall(p.Evidence, itemID)
        elseif rows[p] then
            ok, e = pcall(FromRow, p, itemID)
        end
        if ok and type(e) == "table" and (e.perDay or e.rate) then
            out[#out + 1] = { key = p.key, name = p.name, scope = e.scope, perDay = e.perDay, rate = e.rate,
                price = e.price, days = e.days, listed = e.listed, updated = e.updated, seed = e.seed }
        end
    end
    return out
end
