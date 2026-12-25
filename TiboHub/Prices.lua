-- TiboHub: auction house prices, as an auction addon's scans saw them, and
-- an item's disenchant value at them (Providers/Auctionator.lua; then, for
-- Price alone, TradeSkillMaster.lua and AHledger.lua, in that order).
-- Not live: as fresh as the player's last scan, or the provider's last
-- data. Every function answers nil (or empty) while no provider is loaded.
-- Price, Listed and History ask each provider in turn until one knows the
-- item; Age, Source and Credit ask only the provider whose price Price
-- answers; the others answer from the first that has the function. Price,
-- Age, Source and Credit take an optional `skip`, a set of provider keys
-- (skip[key] true) to leave out, for a caller whose player switched an addon
-- off. Calls that name a caller pass the
-- calling addon's own name on, as the provider's API asks. Errors of the
-- provider's API are not caught (LinkPrice's provider may catch its own to
-- answer another way): a caller that wants them caught wraps the call in
-- pcall.
-- License: GPL-3.0-or-later.
local Hub = TiboHub

local Prices = {}
Hub.Prices = Prices

-- (also Prices.Status(need), Prices.Ok(need), Prices.Version(), Prices.Statuses(need),
-- Prices.Provider(name): Registry.Surface)
-- (Age is not Price's `with`: Has("prices.Age") says whether a loaded addon
-- dates prices, and Age itself asks the one that gave the item's.)
local Live, Each, Ask = Hub.Registry.Surface("prices", Prices, {
    fill = { "Price", "Listed", "History" },
    from = { Source = { "Price" }, Credit = { "Price" }, Usual = { "History" }, FromScans = { "Price" } },
    own = { "ItemString" },
})

-- The provider whose price Prices.Price answers for item `itemID`, for
-- `caller`, and that price; nil when none has one. Providers whose key is in
-- set `skip` (optional) are left out. (Price, Age, Source and Credit share
-- it, so they can't disagree.)
local function Giver(caller, itemID, skip)
    for p in Each("Price") do
        if not (skip and skip[p.key]) then
            local price = p.Price(caller, itemID)
            if price ~= nil then return p, price end
        end
    end
    return nil
end

-- The lowest price item `itemID` was seen at (copper), for addon `caller`;
-- nil when never seen. Under a plain item ID an item with random suffixes
-- has the cheapest of its suffixes' prices. `skip` (optional): a set of
-- provider keys to leave out.
function Prices.Price(caller, itemID, skip)
    local _, price = Giver(caller, itemID, skip)
    return price
end

-- Whether provider `p` dates its prices (has Age).
local function Dates(p)
    if p.Supports then return p.Supports("Age") and true or false end
    return type(p.Age) == "function"
end

-- How many days ago item `itemID` was last seen (0: today), for `caller`;
-- nil when never, or longer ago than the provider keeps. Asked only of the
-- provider whose price Prices.Price answers: nil when that one has no Age,
-- never another's. `skip` as Price's.
-- Not tested in game.
function Prices.Age(caller, itemID, skip)
    local p = Giver(caller, itemID, skip)
    if p and Dates(p) then return p.Age(caller, itemID) end
    return nil
end

-- Who gives the price Prices.Price answers for item `itemID`, for `caller`:
-- a new table { key (its addon's folder name), name (its name for players),
-- dated (true when it dates its prices: Prices.Age may still answer nil for
-- one too old), bundled (true when this price is from data shipped with its
-- addon, older than what it fetches since; a provider says so with an
-- optional Bundled(caller, itemID)) }, nil when no provider has a price.
-- For a caller that shows the price to say whose it is: one addon's own
-- scans and another's shared table differ. `skip` as Price's.
-- Not tested in game.
function Prices.Source(caller, itemID, skip)
    local p = Giver(caller, itemID, skip)
    if not p then return nil end
    local bundled = type(p.Bundled) == "function" and p.Bundled(caller, itemID) == true or nil
    return { key = p.key, name = p.name, dated = Dates(p), bundled = bundled }
end

-- The credit line the provider that gives item `itemID`'s price asks to be
-- shown beside its prices (its terms), for `caller`; nil when no provider
-- has a price, or the one that has asks for none. `skip` as Price's.
-- Not tested in game.
function Prices.Credit(caller, itemID, skip)
    local p = Giver(caller, itemID, skip)
    if not (p and type(p.Credit) == "function") then return nil end
    return p.Credit()
end

-- Calls func() whenever the provider has new prices (after a scan), for
-- `caller`. Several addons may subscribe. True if subscribed (a provider is
-- loaded and can tell): subscribe at PLAYER_LOGIN or later.
function Prices.OnChanged(caller, func)
    local p = Live("OnChanged")
    return p and p.OnChanged(caller, func) or false
end

-- The item IDs with a price (plain items, not suffixes), as a list; nil when
-- the provider's data can't be read that way. tick() (optional) is called for
-- each entry read, and may yield.
function Prices.ItemIds(tick)
    local p = Live("ItemIds")
    if not p then return nil end
    return p.ItemIds(tick or function() end)
end

-- How many of item `itemID` were listed in the last scan that saw it (its
-- highest count that day); nil when unknown.
function Prices.Listed(itemID)
    return Ask("Listed", itemID)
end

-- Item `itemID`'s lowest price on each day it was seen, for as many days as
-- the provider keeps, newest first: { { day, low, high }, ... }. day counts
-- the provider's days (two days running are 1 apart); low and high are the
-- lowest and the highest that day's scans found as the lowest price. Nil when
-- unknown.
-- Not tested in game.
function Prices.History(itemID)
    return Ask("History", itemID)
end

-- What item `itemID` usually goes for by those days (History): the middle one
-- of its lowest prices of each day, and how many days that is; nil without
-- any. Worked out on every call: a caller that asks often keeps it until
-- OnChanged.
-- Not tested in game.
function Prices.Usual(itemID)
    local days = Prices.History(itemID)
    if not (days and days[1]) then return nil end
    local lows = {}
    for i, day in ipairs(days) do lows[i] = day.low end
    table.sort(lows)
    return lows[math.ceil(#lows / 2)], #lows
end

-- Whether a scan at the auction house fills the prices: the first addon that
-- gives them now is the auction addon loaded (TiboHub.AuctionHouse), whose own
-- scans they are; another's come from elsewhere. `skip` as Price's.
function Prices.FromScans(skip)
    local prices, _, priced = Hub.SourceKey("prices.Price", skip)
    local market, _, there = Hub.SourceKey("auctionhouse")
    return priced == "ok" and there == "ok" and prices == market
end

-- The last time (Unix time) the provider scanned the whole auction house;
-- 0 when unknown.
function Prices.LastScan()
    local p = Live("LastScan")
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
    local p = Live("Variants")
    if not p then return {}, { items = 0, variants = 0, unreadable = true } end
    return p.Variants(tick or function() end)
end

-- The price and age of item `itemID` with random suffix `suffix` (a bonus
-- ID); nil when never seen.
function Prices.VariantPrice(itemID, suffix)
    local p = Live("VariantPrice")
    if not p then return nil end
    return p.VariantPrice(itemID, suffix)
end

-- The words random suffix `suffix` (a bonus ID) adds to a name ("of the
-- Bear"), as the provider knows them; nil when it doesn't.
function Prices.SuffixLabel(suffix)
    local p = Live("SuffixLabel")
    if not p then return nil end
    return p.SuffixLabel(suffix)
end

-- Every bonus ID an item priced under random suffix `suffix` may really
-- carry (a provider that keys prices by the suffix's words can't tell two
-- suffixes with the same words apart), `suffix` first. Not to be changed: the
-- provider may keep the list.
function Prices.SuffixBonuses(suffix)
    local p = Live("SuffixBonuses")
    if not p then return { suffix } end
    return p.SuffixBonuses(suffix)
end

-- The price and age (as Price and Age) of the item link or item string
-- `link` names, for `caller`. With a random suffix the provider knows: that
-- suffix's own price and age, else (that suffix never seen) the plain
-- item's price and no age. Nil when never seen. While the game hasn't
-- loaded the item the provider may answer the plain item's price and age.
-- Not tested in game.
function Prices.LinkPrice(caller, link)
    local p = Live("LinkPrice")
    if not p then return nil end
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
    local p = Live("DisenchantPrice")
    if not p then return nil end
    return p.DisenchantPrice(caller, itemID)
end

-- The item string of item `itemID` with random suffix `suffix` (a bonus ID):
-- what the game's item functions take for it.
function Prices.ItemString(itemID, suffix)
    return ("item:%d::::::::::::1:%d"):format(itemID, suffix)
end
