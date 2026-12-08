local addonName, ns = ...

-- How fast items sell and what they usually go for, from a sales-tracking addon: AHledger today (its public
-- AHledgerAPI). Swapping it means rewriting this file. Core.lua's ns.Pace, ns.UsualPrice and Sell: Safe read it.
ns.Adapters = ns.Adapters or {}
local Pace = {}
ns.Adapters.Pace = Pace

-- Its addon, as TiboKit.Data.Registry describes one (Registry.Ok, Registry.Status).
Pace.provider = { key = "AHledger", name = "AHledger",
  Api = function() return AHledgerAPI and AHledgerAPI.GetPrice and AHledgerAPI or nil end }

-- An item's sales: { listed (on the auction house now), perDay (sold a day: an estimate from auctions gone between
-- players' scans, so on the high side), median7d, median30d (its median price over 7 and 30 days), low30d, high30d
-- (its lowest and highest in 30 days) }, any of them nil when unknown; nil without a row for it.
function Pace.Row(itemID)
  local p = AHledgerAPI.GetPrice(itemID)
  if not p then return nil end
  return { listed = p.quantity, perDay = p.soldPerDay, median7d = p.median7d, median30d = p.median30d,
    low30d = p.low30d, high30d = p.high30d }
end

-- The line crediting where these numbers come from.
function Pace.Credit()
  return AHledgerAPI.CREDIT or ns.L["Prices from AHledger (ahledger.com)"]
end
