-- TiboHub: TradeSkillMaster as a provider of Prices (Prices.lua, Price
-- only: R, at the end) and of Sales (Sales.lua), Evidence
-- only, two provider tables on that one surface (same key, name and Api),
-- since Sales.Evidence takes one entry per provider: P, the region's
-- numbers (scope "region"), and Y, the player's own record (scope
-- "yours"). Neither gives a Row, so Sales.Row stays this auction house's;
-- Sales.Statuses lists TradeSkillMaster twice. Read from its public API,
-- the global TSM_API: GetCustomPriceValue(source, "i:<itemID>") -> a
-- number, or nil and a message. It raises on a bad argument (and may on
-- data it cannot read), so it is called under pcall. The sources:
--   DBRegionSoldPerDay  units sold a day per auction house, averaged over
--                       the region's houses (its AuctionDB; likely from
--                       its users' own sales, so a floor)
--   DBRegionSaleRate    share of postings that sold, 0 to 1, averaged over
--                       the region's houses (its AuctionDB)
--   DBRegionSaleAvg     what one goes for when it sells, copper, averaged
--                       over the region's houses (its AuctionDB)
--   DBNumAuctions       auctions (not units) on this auction house at the
--                       app's last scan of this realm (its AuctionDB)
--   SaleRate            the player's own units sold out of sold, cancelled
--                       and expired over 180 days, 0 to 1 to the hundredth;
--                       nil with no sale (its Accounting)
-- TSM answers nil for a zero, so an item it saw never sell reads as one it
-- has no numbers for; one with a rate and no sold a day (both come from one
-- row of its data) sells next to nothing, it is not unknown. Its API gives
-- no date for its data: updated stays nil.
-- Its AuctionDB data exists only while its desktop app has downloaded it
-- (the TradeSkillMaster_AppHelper addon): without it the DBRegion and
-- DBNumAuctions sources answer nil; SaleRate is kept by TSM in game.
-- Read in TradeSkillMaster v4.15.14's code, not tested in game.
-- License: GPL-3.0-or-later.
local Hub = TiboHub

local P = { key = "TradeSkillMaster", name = "TradeSkillMaster" }

function P.Api()
    return TSM_API and TSM_API.GetCustomPriceValue and TSM_API or nil
end

-- Source `source`'s number for TSM item string `item`, or nil.
local function Value(source, item)
    local ok, value = pcall(TSM_API.GetCustomPriceValue, source, item)
    return ok and type(value) == "number" and value or nil
end

-- Source `source`'s number to the thousandth, or nil: the API rounds every
-- answer to a whole number, so TSM's own tooltip asks for it times 1000.
-- Read in TSM's code, not tested in game.
local function Fraction(source, item)
    local value = Value(source .. " * 1000", item)
    return value and value / 1000
end

function P.Evidence(itemID)
    itemID = tonumber(itemID)
    if not itemID then return nil end
    local item = "i:" .. itemID
    local perDay, rate = Fraction("DBRegionSoldPerDay", item), Fraction("DBRegionSaleRate", item)
    if not (perDay or rate) then return nil end
    return { scope = "region", perDay = perDay, rate = rate, price = Value("DBRegionSaleAvg", item),
        listed = Value("DBNumAuctions", item) }
end

local Y = { key = P.key, name = P.name, Api = P.Api }

function Y.Evidence(itemID)
    itemID = tonumber(itemID)
    if not itemID then return nil end
    local rate = Fraction("SaleRate", "i:" .. itemID)
    return rate and { scope = "yours", rate = rate, days = 180 } or nil
end

-- Prices: Price alone, from DBMinBuyout (the realm's lowest buyout at the
-- app's last scan, copper: whole numbers, as the API rounds). Below
-- Auctionator and above AHledger (priority; the .toc lists AHledger first),
-- so it is asked when Auctionator has no price. No Age, LastScan or
-- OnChanged: its update time and reload are internal, so Prices.Age answers
-- nil for its prices. No Listed: DBNumAuctions counts auctions, not units.
-- An item with random suffixes has its base item's entry, not the cheapest
-- of its suffixes as Prices.Price says.
local R = { key = P.key, name = P.name, Api = P.Api, priority = -2 }

function R.Price(_, itemID)
    itemID = tonumber(itemID)
    if not itemID then return nil end
    return Value("DBMinBuyout", "i:" .. itemID)
end

Hub.Registry.Add("sales", P)
Hub.Registry.Add("sales", Y)
Hub.Registry.Add("prices", R)
