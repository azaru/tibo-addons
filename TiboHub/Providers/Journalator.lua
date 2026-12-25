-- TiboHub: Journalator as the provider of Ledger (Ledger.lua).
-- Log: its logs, read with Journalator.Archiving.GetRange(since, section),
-- sections "Posting", "Invoices", "Failures" and "Vendoring", each entry
-- carrying source = { realm, character, faction } (character from
-- GetUnitName("player"): the name without realm) and most an itemLink.
-- Postings have deposit and itemLink, their itemName from the link;
-- invoices have deposit (GetInboxInvoiceInfo's), and an itemLink only when
-- the mail carried the item (a purchase): a sale's mail has money, so a sale
-- has only itemName, as the invoice gives it. Failures have failedType
-- ("expired" or "cancelled", from the mail's subject) and itemLink. Seen in
-- Journalator's code (Monitor/AuctionPosting.lua, Monitor/AuctionMail.lua,
-- Initialize.lua), not in game.
-- On the classic auction house a posting comes from Auctionator's
-- AuctionCreated event: buyout is a unit's price, count the items of every
-- stack posted, and deposit GetAuctionDeposit's for the stacks asked for
-- (which may be more than were posted). Seen in Auctionator's code
-- (Source_LegacyAH/Tabs/Selling/Mixins/SaleItem.lua), not in game.
-- Load: its logs are kept in stores of some 1,500 entries, each compressed
-- text until Journalator.State.Archive:Open unpacks it (then it stays open,
-- in the archive's activeStores); GetRange opens at once every one it
-- needs. JOURNALATOR_ARCHIVE_TIMES: when each store begins, oldest first.
-- Seen in its code (Archiving/, Embeds/Archivist), not in game.
-- Totals: its API (Journalator.API.v1). Journalator alone has only stubs
-- there (0 and nil); its companion addon Journalator_Statistics replaces
-- them with counts and prices from a cache it keeps in its saved variables.
-- That addon is told by Journalator.Statistics.GetByNormalizedRealmName,
-- which only it defines and its API reads. A call is a few table lookups
-- (one per connected realm); the cost is that addon's own, once: at its
-- load, when the cache is missing or old, it loads every archive store (one
-- a frame) and walks all invoices and failures. Until that is done the
-- cache may be missing and the API errors: answered nil.
-- OnChange: Journalator announces each batch of new entries
-- (Journalator.Events.LogsUpdated) only on Auctionator's EventBus, and only
-- when Auctionator is loaded (its toc: "OptionalDeps: Auctionator"); this
-- file names that bus for Journalator's own event and nothing else.
-- Through the hub: not tested in game.
-- Parts adapted from MIT-licensed code, (c) 2026 seth: see NOTICE.
-- License: GPL-3.0-or-later.
local Hub = TiboHub

local J = { key = "Journalator", name = "Journalator" }

function J.Api()
    return Journalator and Journalator.Archiving and Journalator.Archiving.GetRange and Journalator.State
        and Journalator.State.Archive and Journalator or nil
end

-- A section of Journalator's logs on this realm and faction, from the stores
-- that reach back to `since` (so some entries are older).
local function Section(since, section)
    -- The realm as Journalator logs it: its regional ruleset ("PvP") where
    -- the client has regional names, when GetRealmName() is empty.
    local source = Journalator.State.Source
    local realm, faction, list = source and source.realm or GetRealmName(), UnitFactionGroup("player"), {}
    local ok, entries = pcall(Journalator.Archiving.GetRange, since, section)
    for _, e in ipairs(ok and type(entries) == "table" and entries or {}) do
        local s = type(e) == "table" and e.source
        if s and s.realm == realm and (not s.faction or s.faction == faction) then table.insert(list, e) end
    end
    return list
end

local function ItemID(link)
    return type(link) == "string" and tonumber(link:match("item:(%d+)")) or nil
end

-- A vendor trade's money. A refund (an item sold back for what it cost) is
-- the only sale Journalator logs with `items` and `currencies`, and its
-- unitPrice is the whole refund (GetContainerItemPurchaseInfo's money), not
-- a unit's. Journalator's own display multiplies it by the count anyway.
-- That the game's figure covers the whole stack: not tested in game.
local function VendorMoney(e)
    if not e.unitPrice then return nil end
    if e.vendorType == "sell" and (e.items or e.currencies) then return e.unitPrice end
    return e.unitPrice * (e.count or 0)
end

-- A sale's item ID, from the same character's postings of an item by that
-- name at or before it: nil without a character or such a posting, or when
-- those postings name two items. `ids`: character -> name -> { [id] = time }.
local function SoldID(ids, character, name, t)
    local found
    for id, posted in pairs(character and name and ids[character] and ids[character][name] or {}) do
        if t and posted <= t then
            if found then return nil end
            found = id
        end
    end
    return found
end

function J.Log(since)
    local log, ids = {}, {}
    for _, e in ipairs(Section(since, "Posting")) do
        local id, character = ItemID(e.itemLink), e.source.character
        table.insert(log, { kind = "post", t = e.time, id = id, name = e.itemName, n = e.count,
            money = e.buyout, deposit = e.deposit, character = character })
        if id and character and e.itemName and e.time then
            ids[character] = ids[character] or {}
            local byName = ids[character][e.itemName] or {}
            ids[character][e.itemName] = byName
            byName[id] = math.min(byName[id] or e.time, e.time)
        end
    end
    for _, e in ipairs(Section(since, "Invoices")) do
        local kind = e.invoiceType == "buyer" and "buy" or e.invoiceType == "seller" and "sell"
        if kind and e.value then
            local character, id = e.source.character, ItemID(e.itemLink)
            if kind == "sell" and not id then id = SoldID(ids, character, e.itemName, e.time) end
            table.insert(log, { kind = kind, t = e.time, id = id, name = e.itemName, n = e.count,
                money = e.value, cut = kind == "sell" and (e.consignment or 0) or nil,
                deposit = kind == "sell" and e.deposit or nil, character = character })
        end
    end
    for _, e in ipairs(Section(since, "Failures")) do
        table.insert(log, { kind = "return", t = e.time, id = ItemID(e.itemLink), name = e.itemName, n = e.count,
            how = e.failedType, character = e.source.character })
    end
    for _, e in ipairs(Section(since, "Vendoring")) do -- "sell", "purchase" or "buyback"
        if e.vendorType then
            table.insert(log, { kind = e.vendorType == "sell" and "vendorSell" or "vendorBuy", t = e.time,
                id = ItemID(e.itemLink), name = e.itemName, n = e.count, money = VendorMoney(e),
                character = e.source.character })
        end
    end
    return log
end

-- Load ------------------------------------------------------------------

local APART = 0.3 -- seconds from one store to the next: each takes a while
local STORE = "SometimesLocked" -- Journalator's type of store
local waiting, failed = {}, {} -- func -> since; store -> true, not tried again

-- The newest store closed among those GetRange(since) reads: from the last
-- one begun by `since` on. Nil with none, or when they can't be told.
local function Closed(since)
    local open, times = Journalator.State.Archive.activeStores, JOURNALATOR_ARCHIVE_TIMES
    local prefix = Journalator.Constants and Journalator.Constants.STORE_PREFIX
    open = type(open) == "table" and open[STORE]
    if not (type(open) == "table" and type(times) == "table" and prefix) then return nil end
    for i = #times, 1, -1 do
        local store = prefix .. times[i]
        if not open[store] and not failed[store] then return store end
        if times[i] <= since then return nil end
    end
end

local function OpenNext()
    local oldest
    for _, since in pairs(waiting) do oldest = math.min(since, oldest or since) end
    local store = Closed(oldest)
    if store then
        local archive = Journalator.State.Archive
        failed[store] = not pcall(archive.Open, archive, STORE, store, true) or nil
        C_Timer.After(APART, OpenNext)
        return
    end
    local ready = waiting
    waiting = {}
    for func in pairs(ready) do
        local ok, err = pcall(func)
        if not ok and geterrorhandler then geterrorhandler()(err) end
    end
end

function J.Load(since, func)
    if not Closed(since) then return true end
    if not next(waiting) then C_Timer.After(APART, OpenNext) end
    waiting[func] = math.min(since, waiting[func] or since)
    return false
end

-- Totals ----------------------------------------------------------------

function J.Totals(caller, itemName)
    local api = Journalator.API and Journalator.API.v1
    if type(caller) ~= "string" or caller == "" or type(itemName) ~= "string" or not api
        or not (Journalator.Statistics and Journalator.Statistics.GetByNormalizedRealmName) then return nil end
    -- The API's realm lookups (GetAutoCompleteRealms and others) are not seen
    -- in this client, and it errors while its cache is being built.
    local okSold, sold = pcall(api.GetRealmSuccessCountByItemName, caller, itemName)
    local okFailed, failed = pcall(api.GetRealmFailureCountByItemName, caller, itemName)
    if not (okSold and okFailed and type(sold) == "number" and type(failed) == "number") then return nil end
    local okLast, last = pcall(api.GetRealmLastSoldByItemName, caller, itemName)
    return { sold = sold, failed = failed, lastSold = okLast and type(last) == "number" and last or nil }
end

-- OnChange --------------------------------------------------------------

local callbacks, listening = {}, false -- callbacks: func -> true

local listener = { ReceiveEvent = function()
    local list = {}
    for func in pairs(callbacks) do table.insert(list, func) end
    -- The bus calls listeners without pcall, inside Journalator's AddToLogs:
    -- an error here would stop the listeners after this one.
    for _, func in ipairs(list) do
        local ok, err = pcall(func)
        if not ok and geterrorhandler then geterrorhandler()(err) end
    end
end }

function J.OnChange(func)
    if type(func) ~= "function" then return false end
    local bus = Auctionator and Auctionator.EventBus
    local event = Journalator.Events and Journalator.Events.LogsUpdated
    if not (event and type(bus) == "table" and bus.Register) then return false end
    if not listening then
        listening = pcall(bus.Register, bus, listener, { event }) or false
        if not listening then return false end
    end
    callbacks[func] = true
    return true
end

Hub.Registry.Add("ledger", J)
