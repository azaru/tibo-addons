local addonName, ns = ...

-- Your auction house and vendor trades, from a ledger addon's logs: Journalator today. Its API has no prices, so
-- this reads its logs with Journalator.Archiving.GetRange. Swapping it means rewriting this file. Core.lua's
-- ns.YourAuctions and Flow.lua's ledger read the one log it gives (Ledger.Log).
ns.Adapters = ns.Adapters or {}
local Ledger = {}
ns.Adapters.Ledger = Ledger

-- Its addon, as TiboKit.Data.Registry describes one (Registry.Ok, Registry.Status).
Ledger.provider = { key = "Journalator", name = "Journalator",
  Api = function()
    return Journalator and Journalator.Archiving and Journalator.Archiving.GetRange and Journalator.State
      and Journalator.State.Archive and Journalator or nil
  end }

-- A section of Journalator's logs on this realm and faction, from the stores that reach back to `since` (so some
-- entries are older).
local function Section(since, section)
  -- The realm as Journalator logs it: its regional ruleset ("PvP") where the client has regional names, when
  -- GetRealmName() is empty.
  local source = Journalator.State.Source
  local realm, faction, list = source and source.realm or GetRealmName(), UnitFactionGroup("player"), {}
  local ok, entries = pcall(Journalator.Archiving.GetRange, since, section)
  for _, e in ipairs(ok and type(entries) == "table" and entries or {}) do
    local s = type(e) == "table" and e.source
    if s and s.realm == realm and (not s.faction or s.faction == faction) then table.insert(list, e) end
  end
  return list
end

-- The log on this realm and faction from `since` on (some entries may be older), each entry
-- { kind, t (time), id (item ID, nil when the log has only the name), name, n (count), money, cut, how }:
--   "post"        an auction posted, money its buyout (nil or 0 without one)
--   "buy", "sell" an auction bought or sold (in the mail), money paid or the sale's, cut the house's cut of it
--   "return"      an auction back unsold, how ("expired", "cancelled"...)
--   "vendorBuy", "vendorSell"  bought from or sold to a vendor, money for all of them (nil when unknown)
-- Auctions first (posted, bought and sold, returned), then vendor trades, each in the log's order. Anything else
-- isn't listed; any field may be nil.
function Ledger.Log(since)
  local log = {}
  for _, e in ipairs(Section(since, "Posting")) do
    table.insert(log, { kind = "post", t = e.time, name = e.itemName, n = e.count, money = e.buyout })
  end
  for _, e in ipairs(Section(since, "Invoices")) do
    local kind = e.invoiceType == "buyer" and "buy" or e.invoiceType == "seller" and "sell"
    if kind and e.value then
      table.insert(log, { kind = kind, t = e.time, id = e.itemLink and tonumber(e.itemLink:match("item:(%d+)")),
        name = e.itemName, n = e.count, money = e.value, cut = kind == "sell" and (e.consignment or 0) or nil })
    end
  end
  for _, e in ipairs(Section(since, "Failures")) do
    table.insert(log, { kind = "return", t = e.time, name = e.itemName, n = e.count, how = e.failedType })
  end
  for _, e in ipairs(Section(since, "Vendoring")) do -- "sell", "purchase" or "buyback"
    if e.vendorType then
      table.insert(log, { kind = e.vendorType == "sell" and "vendorSell" or "vendorBuy", t = e.time,
        id = e.itemLink and tonumber(e.itemLink:match("item:(%d+)")), name = e.itemName, n = e.count,
        money = e.unitPrice and e.unitPrice * (e.count or 0) })
    end
  end
  return log
end
