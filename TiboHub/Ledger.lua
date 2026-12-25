-- TiboHub: the player's auction house and vendor trades, from a ledger
-- addon's logs (Providers/Journalator.lua today), as one log; an item's
-- totals from its statistics (Totals); a call when it logs more (OnChange).
-- A log entry:
--   { kind, t (time), id (item ID, nil when the log has only the name),
--     name, n (count), money, cut, how, deposit (copper),
--     character (whose entry: the name the log stores, without realm) }
-- kind:
--   "post"        an auction posted, money its buyout (nil or 0 without one),
--                 deposit what was paid for the whole posting (all its
--                 stacks, n items), lost if they come back unsold
--   "buy", "sell" an auction bought or sold (in the mail), money paid or the
--                 sale's, cut the house's cut of it; a sale's deposit is the
--                 one given back with it, not in money. A sale's mail names
--                 the item but carries none: its id is the one of the same
--                 character's earlier posting by that name, nil when there
--                 is none or those name two items
--   "return"      an auction back unsold, how ("expired", "cancelled"...);
--                 no deposit: its posting's has it
--   "vendorBuy", "vendorSell"  bought from or sold to a vendor, money for
--                 all of them (nil when unknown)
-- Any field may be nil. While no provider is loaded Log answers empty,
-- Totals nil and OnChange false.
-- Parts adapted from MIT-licensed code, (c) 2026 seth: see NOTICE.
-- License: GPL-3.0-or-later.
local Hub = TiboHub

local Ledger = {}
Hub.Ledger = Ledger

-- (also Ledger.Status(need), Ledger.Ok(need), Ledger.Version(), Ledger.Statuses(need),
-- Ledger.Provider(name): Registry.Surface)
local Live = Hub.Registry.Surface("ledger", Ledger)

-- The log on this character's realm and faction from `since` (Unix time) on,
-- some entries maybe older: auctions first (posted, bought and sold,
-- returned), then vendor trades, each in the log's order. Anything else
-- isn't listed.
function Ledger.Log(since)
    local p = Live("Log")
    if not p then return {} end
    return p.Log(since)
end

-- Readies the log from `since` on. A ledger addon may keep it packed, and Log
-- unpacks what it reads in that one call, which can stop the game for a
-- second or more. True when nothing is left to unpack (or no provider is
-- loaded); else false: it is unpacked a piece at a time, some frames apart,
-- and `func()` called once when all is there. A func waiting is kept once,
-- however often it is given; an error in it goes to the game's error handler.
-- Not tested in game.
function Ledger.Load(since, func)
    local p = Live("Load")
    return not p or p.Load(since, func)
end

-- An item's auction totals for addon `caller` (its name: the ledger addon's
-- API asks it) from that addon's own statistics, nil while it has none
-- (Journalator without Journalator_Statistics, or while that builds its
-- cache): { sold, failed, lastSold }. sold and failed count items,
-- not auctions, over all time, on the connected realms, both factions and
-- every character (so not what Log gives); lastSold is the latest sale's
-- price for one, before the house's cut, or nil. `itemName` as the log has it.
function Ledger.Totals(caller, itemName)
    local p = Live("Totals")
    return p and p.Totals(caller, itemName) or nil
end

-- Calls `func()` after the ledger addon logs new entries, so a caller can
-- read the log again then. Answers whether it will: false while no provider
-- is loaded or it has no such signal (Journalator without Auctionator). A
-- func is kept once however often it is given; an error in it goes to the
-- game's error handler.
function Ledger.OnChange(func)
    local p = Live("OnChange")
    return p and p.OnChange(func) or false
end
