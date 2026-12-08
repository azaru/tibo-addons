-- TiboHub: the player's auction house and vendor trades, from a ledger
-- addon's logs (Providers/Journalator.lua today), as one log. An entry:
--   { kind, t (time), id (item ID, nil when the log has only the name),
--     name, n (count), money, cut, how }
-- kind:
--   "post"        an auction posted, money its buyout (nil or 0 without one)
--   "buy", "sell" an auction bought or sold (in the mail), money paid or the
--                 sale's, cut the house's cut of it
--   "return"      an auction back unsold, how ("expired", "cancelled"...)
--   "vendorBuy", "vendorSell"  bought from or sold to a vendor, money for
--                 all of them (nil when unknown)
-- Any field may be nil. Every function answers empty while no provider is
-- loaded.
-- Parts adapted from MIT-licensed code, (c) 2026 seth: see NOTICE.
-- License: GPL-3.0-or-later.
local Hub = TiboHub

local Ledger = {}
Hub.Ledger = Ledger

-- (also Ledger.Status(need), Ledger.Ok(need), Ledger.Version(): Registry.Surface)
local Live = Hub.Registry.Surface("ledger", Ledger)

-- The log on this character's realm and faction from `since` (Unix time) on,
-- some entries maybe older: auctions first (posted, bought and sold,
-- returned), then vendor trades, each in the log's order. Anything else
-- isn't listed.
function Ledger.Log(since)
    local p = Live()
    if not p then return {} end
    return p.Log(since)
end
