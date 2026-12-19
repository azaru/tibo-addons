-- TiboHub: auction house prices, as an auction addon's scans saw them, and
-- an item's disenchant value at them (Providers/Auctionator.lua today).
-- Not live: as fresh as the player's last scan. Every function answers nil
-- (or empty) while no provider is loaded. Calls that name a caller pass the
-- calling addon's own name on, as the provider's API asks. Errors of the
-- provider's API are not caught (LinkPrice's provider may catch its own to
-- answer another way): a caller that wants them caught wraps the call in
-- pcall.
-- License: GPL-3.0-or-later.
local Hub = TiboHub

local Prices = {}
Hub.Prices = Prices

-- (also Prices.Status(need), Prices.Ok(need), Prices.Version(): Registry.Surface)
local Live = Hub.Registry.Surface("prices", Prices)

-- The lowest price item `itemID` was seen at (copper), for addon `caller`;
-- nil when never seen. Under a plain item ID an item with random suffixes
-- has the cheapest of its suffixes' prices.
function Prices.Price(caller, itemID)
    local p = Live()
    if not p then return nil end
    return p.Price(caller, itemID)
end

-- How many days ago item `itemID` was last seen (0: today), for `caller`;
-- nil when never, or longer ago than the provider keeps.
function Prices.Age(caller, itemID)
    local p = Live()
    if not p then return nil end
    return p.Age(caller, itemID)
end

-- Calls func() whenever the provider has new prices (after a scan), for
-- `caller`. Several addons may subscribe. True if subscribed (a provider is
-- loaded and can tell): subscribe at PLAYER_LOGIN or later.
function Prices.OnChanged(caller, func)
    local p = Live()
    return p and p.OnChanged(caller, func) or false
end

-- The item IDs with a price (plain items, not suffixes), as a list; nil when
-- the provider's data can't be read that way. tick() (optional) is called for
-- each entry read, and may yield.
function Prices.ItemIds(tick)
    local p = Live()
    if not p then return nil end
    return p.ItemIds(tick or function() end)
end

-- How many of item `itemID` were listed in the last scan that saw it (its
-- highest count that day); nil when unknown.
function Prices.Listed(itemID)
    local p = Live()
    if not p then return nil end
    return p.Listed(itemID)
end

-- Item `itemID`'s lowest price on each day it was seen, for as many days as
-- the provider keeps, newest first: { { day, low, high }, ... }. day counts
-- the provider's days (two days running are 1 apart); low and high are the
-- lowest and the highest that day's scans found as the lowest price. Nil when
-- unknown.
-- Not tested in game.
function Prices.History(itemID)
    local p = Live()
    if not (p and p.History) then return nil end
    return p.History(itemID)
end

-- The last time (Unix time) the provider scanned the whole auction house;
-- 0 when unknown.
function Prices.LastScan()
    local p = Live()
    if not p then return 0 end
    return p.LastScan()
end

-- Every item seen with a random suffix ("... of the Bear"), each suffix
-- priced apart: variants[itemID] = { { suffix (its bonus ID), price, age } },
-- only those with an age (seen in the last three weeks). Read whole on every
-- call (the caller keeps it); tick() is called after each entry read, and may
-- yield. Second value: { items, variants, unreadable } (unreadable: no
-- provider, or one whose data has no suffixes this way).
function Prices.Variants(tick)
    local p = Live()
    if not p then return {}, { items = 0, variants = 0, unreadable = true } end
    return p.Variants(tick or function() end)
end

-- The price and age of item `itemID` with random suffix `suffix` (a bonus
-- ID); nil when never seen.
function Prices.VariantPrice(itemID, suffix)
    local p = Live()
    if not p then return nil end
    return p.VariantPrice(itemID, suffix)
end

-- The words random suffix `suffix` (a bonus ID) adds to a name ("of the
-- Bear"), as the provider knows them; nil when it doesn't.
function Prices.SuffixLabel(suffix)
    local p = Live()
    if not p then return nil end
    return p.SuffixLabel(suffix)
end

-- Every bonus ID an item priced under random suffix `suffix` may really
-- carry (a provider that keys prices by the suffix's words can't tell two
-- suffixes with the same words apart), `suffix` first. Not to be changed: the
-- provider may keep the list.
function Prices.SuffixBonuses(suffix)
    local p = Live()
    if not (p and p.SuffixBonuses) then return { suffix } end
    return p.SuffixBonuses(suffix)
end

-- The price and age (as Price and Age) of the item link or item string
-- `link` names, for `caller`. With a random suffix the provider knows: that
-- suffix's own price and age, else (that suffix never seen) the plain
-- item's price and no age. Nil when never seen. While the game hasn't
-- loaded the item the provider may answer the plain item's price and age.
-- Not tested in game.
function Prices.LinkPrice(caller, link)
    local p = Live()
    if not (p and p.LinkPrice) then return nil end
    return p.LinkPrice(caller, link)
end

-- What item `itemID` is worth disenchanted (copper): what it disenchants
-- into at its auction prices, weighed by the odds, for `caller`; a material
-- without a price counts as nothing, so 0 when it can be disenchanted but
-- none has one (or the provider knows none for its level). Nil when it
-- can't be, while the game hasn't loaded the item, or when the provider
-- can't tell.
-- Not tested in game.
function Prices.DisenchantPrice(caller, itemID)
    local p = Live()
    if not (p and p.DisenchantPrice) then return nil end
    return p.DisenchantPrice(caller, itemID)
end

-- The item string of item `itemID` with random suffix `suffix` (a bonus ID):
-- what the game's item functions take for it.
function Prices.ItemString(itemID, suffix)
    return ("item:%d::::::::::::1:%d"):format(itemID, suffix)
end
