-- TiboHub: what an addon reads from other addons, each kind of
-- data behind one interface (a "surface"): Prices (Prices.lua), Scores
-- (Scores.lua), Crafting (Crafting.lua), Items (Items.lua),
-- Quests (Quests.lua), Vendors (Vendors.lua), Dungeons
-- (Dungeons.lua), Rotation (Rotation.lua), Skins (Skins.lua), AuctionHouse
-- (AuctionHouse.lua), Sales (Sales.lua), Ledger (Ledger.lua), Glow
-- (Glow.lua), AuctionTabs (AuctionTabs.lua), Travel (Travel.lua), CraftCost
-- (CraftCost.lua), GearPlan (GearPlan.lua), Inventory (Inventory.lua) and
-- Lists (Lists.lua). How a surface combines its providers is in its rules (Registry.Surface); what
-- can be asked now, and of whom, is in Features.lua. A provider is one
-- file (Providers/*.lua) that fills the surface's functions, all or some,
-- from its addon's API. Swapping an addon for another means writing that one file and listing
-- it in TiboHub.toc. An addon may also register itself as a provider, from
-- its own files, with Registry.Add: the surfaces whose header says so are
-- filled that way, and no file here names such an addon.
-- This file: the registry of providers, and their state in one schema.
-- Nothing here runs at load time, and every provider is looked up when asked:
-- TiboHub may load before or after the addons it reads. The registry only
-- says what is there; whether an addon uses a provider is its own setting.
-- License: GPL-3.0-or-later.
TiboHub = {}
local Hub = TiboHub

local Registry = {}
Hub.Registry = Registry

-- A provider is a table:
--   key              its addon's folder name: the game's addon list knows it by that
--   name             its name for players
--   Api()            its API now, or nil while its addon isn't loaded
--   Has(api, need)   optional: whether that API serves `need` (nil: it does)
--   Old(api, need)   optional: whether, if not, it is there but too old (state "old")
--   ApiVersion(api)  optional: its API's version number
--   priority         optional: a number, higher tried first (default 0)
--   Supports(name)   optional: whether it has the surface's function `name`
--                    now (nil: it has those it defines)
--   Loading()        optional: true while its addon is loaded and its data is
--                    not in yet
-- `need` is the caller's: { minVersion = n } (a provider may read more).
-- A surface's provider also has the surface's functions (see its file), or
-- some of them: a surface skips it for those it lacks.

-- surface -> { provider, ... }, higher priority first, equal ones in the order
-- added (TiboHub.toc's)
local lists = {}
Registry.lists = lists -- (for Features.lua, which only reads it: Providers makes a copy)

-- Adds provider `provider` to surface `surface` ("prices", "scores", "crafting",
-- "items", "quests", "vendors", "dungeons", "rotation", "skins",
-- "auctionhouse", "sales", "ledger", "glow", "auctiontabs", "travel",
-- "craftcost", "gearplan", "inventory", "lists").
function Registry.Add(surface, provider)
    local list = lists[surface] or {}
    lists[surface] = list
    local priority, at = provider.priority or 0, #list + 1
    for i, p in ipairs(list) do
        if (p.priority or 0) < priority then at = i break end
    end
    table.insert(list, at, provider)
    provider.surface = surface
    if Registry.Changed then Registry.Changed() end -- (Features.lua's)
end

-- The providers of `surface`, in the order they are tried.
function Registry.Providers(surface)
    local out = {}
    for i, p in ipairs(lists[surface] or {}) do out[i] = p end
    return out
end

local NO_NEED = {} -- (Has reads it, never writes it)

-- Whether provider `p`'s addon is loaded, and whether it serves (it may be
-- loaded and too old).
local function Loaded(p)
    local api = p.Api()
    if not api then return false, false end
    return true, (not p.Has or p.Has(api, NO_NEED)) and true or false
end

-- The provider `surface` reads from now: the first whose addon is loaded and
-- serves, so that one too old doesn't hide the next; else the first loaded.
-- Else its first provider and false (to name it in messages), or nil for none.
function Registry.Pick(surface)
    local list = lists[surface]
    if not list then return nil end
    local old
    for _, p in ipairs(list) do
        local loaded, serves = Loaded(p)
        if serves then return p, true end
        if loaded and not old then old = p end
    end
    if old then return old, true end
    return list[1], false
end

local function State(p, need)
    need = need or {}
    local api = p.Api()
    if api and (not p.Has or p.Has(api, need)) then return "ok", api end
    if api and p.Old and p.Old(api, need) then return "old", api end
    local Exists = C_AddOns and C_AddOns.DoesAddOnExist
    return (Exists and Exists(p.key)) and "disabled" or "absent", api
end

-- Whether provider `p` (a registered one, or any table with key and Api)
-- serves `need` now. (Cheap: callers ask it per item.)
function Registry.Ok(p, need)
    local api = p.Api()
    return api ~= nil and (not p.Has or p.Has(api, need or {})) and true or false
end

-- Provider `p`'s addon's version as its TOC gives it (also for an addon
-- installed and not loaded), or nil.
function Registry.AddonVersion(p)
    local Meta = (C_AddOns and C_AddOns.GetAddOnMetadata) or GetAddOnMetadata
    return Meta and Meta(p.key, "Version") or nil
end

-- Provider `p`'s state for `need`:
--   { key, name, surface, state, version, apiVersion, minVersion }
-- state: "ok", "old" (there, too old for `need`), "disabled" (installed, not
-- loaded) or "absent"; version: its TOC's (nil when absent); apiVersion: its
-- API's, while loaded.
function Registry.Status(p, need)
    local state, api = State(p, need)
    return { key = p.key, name = p.name, surface = p.surface, state = state,
        version = state ~= "absent" and Registry.AddonVersion(p) or nil,
        apiVersion = api and p.ApiVersion and p.ApiVersion(api) or nil,
        minVersion = need and need.minVersion or nil }
end

-- Whether provider `p` has its surface's function `name` now.
function Registry.Gives(p, name)
    if p.Supports then return p.Supports(name) and true or false end
    return type(p[name]) == "function"
end
local Gives = Registry.Gives

-- What Registry.Surface was given, for Features.lua: surface ->
-- { key, api (the surface's table), rules }
Registry.surfaces = {}

-- The functions every surface has, over its provider list:
--   Surface.Status(need)    Registry.Status of the provider it reads (nil: none registered)
--   Surface.Ok(need)        whether that provider serves `need`
--   Surface.Version()       that provider's addon version (Registry.AddonVersion), or nil
--   Surface.Statuses(need)  Registry.Status of every provider, in the order
--                           they are tried (a new list; empty with none)
--   Surface.Provider(name)  the provider that answers function `name` now
--                           (Live(name)), or nil; no `name`: Pick's first
--                           value (to name it in messages), or nil
-- (Status, Ok and Version describe Pick's provider, which need not be the one
-- a function reads from: Hub.Has and Hub.Source, in Features.lua, answer by
-- function.)
-- `rules` (optional) says how each function's answer is made of the
-- providers'. A function it doesn't name is answered by the first provider
-- that has it, nil included: one addon's nil is a real answer there.
--   whole = true   every function by the surface's first loaded provider
--                  alone, nil for one it lacks: answers of two addons don't
--                  mix (their scores, or their counts, don't compare)
--   fill = { name, ... }  the next provider is asked when one answers nil
--                  (what one never saw another may know), never past nil with
--                  "loading" (it may answer soon). Only for what is asked by
--                  the game's own IDs, the same in every addon
--   with = { name = other }  by the provider that answers function `other`,
--                  nil when it lacks this one: what only fits its answers
--   from = { name = { other, ... } }  the surface's own work over the
--                  providers' functions `other`: there while any is
--   own = { name, ... }  needs no provider: always there
--   can = { capability = { name, ... } }  what a provider may do or not
--                  though its addon is loaded, as the surface's
--                  Has(capability) says, and the functions that need it
-- Returns three functions for the surface's own file:
--   Live(name)      the first loaded provider that has function `name` (no
--                   `name`: the first loaded one), or nil; one that serves
--                   goes before one loaded and too old
--   Each(name)      an iterator over the loaded providers that have function
--                   `name`, in order: `for p in Each("Price") do`
--   Ask(name, ...)  function `name`'s answer by the rules, every value of it
--                   (at most four arguments with `fill`); nil with no provider
-- (Two loaded providers of one surface: not tested in game.)
function Registry.Surface(surface, S, rules)
    rules = rules or {}
    Registry.surfaces[surface] = { key = surface, api = S, rules = rules }
    local with, fill = rules.with or {}, {}
    for _, name in ipairs(rules.fill or {}) do fill[name] = true end
    function S.Status(need)
        local p = Registry.Pick(surface)
        return p and Registry.Status(p, need) or nil
    end
    function S.Ok(need)
        local p = Registry.Pick(surface)
        return p and Registry.Ok(p, need) or false
    end
    function S.Version()
        local p = Registry.Pick(surface)
        return p and Registry.AddonVersion(p) or nil
    end
    -- The next loaded provider after place `i` that has `name`, and its place.
    local function Next(name, i)
        local list = lists[surface] or {}
        for at = i + 1, #list do
            local p = list[at]
            if p.Api() and Gives(p, name) then return p, at end
        end
        return nil
    end
    local function Each(name)
        local i = 0
        return function()
            local p
            p, i = Next(name, i)
            return p
        end
    end
    local Live
    function Live(name)
        if name == nil or rules.whole then
            local p, live = Registry.Pick(surface)
            if live and (name == nil or Gives(p, name)) then return p end
            return nil
        end
        if with[name] then
            local p = Live(with[name])
            return p and Gives(p, name) and p or nil
        end
        local old
        for _, p in ipairs(lists[surface] or {}) do
            local loaded, serves = Loaded(p)
            if loaded and Gives(p, name) then
                if serves then return p end
                old = old or p
            end
        end
        return old
    end
    -- (`why`: the first provider's reason for no answer. Two functions that
    -- call each other, so that an answer's values pass on uncounted.)
    local Fill
    local function Settle(name, i, why, a, b, c, d, ...)
        local answer, reason = ...
        if answer ~= nil or reason == "loading" then return ... end
        if why == nil then why = reason end
        return Fill(name, i, why, a, b, c, d)
    end
    function Fill(name, i, why, a, b, c, d)
        local p, at = Next(name, i)
        if not p then
            if why == nil then return nil end
            return nil, why
        end
        return Settle(name, at, why, a, b, c, d, p[name](a, b, c, d))
    end
    local function Ask(name, ...)
        if fill[name] then
            local a, b, c, d = ...
            return Fill(name, 0, nil, a, b, c, d)
        end
        local p = Live(name)
        if not p then return nil end
        return p[name](...)
    end
    function S.Statuses(need)
        local out = {}
        for i, p in ipairs(lists[surface] or {}) do out[i] = Registry.Status(p, need) end
        return out
    end
    function S.Provider(name)
        if name == nil then return (Registry.Pick(surface)) end
        return Live(name)
    end
    return Live, Each, Ask
end
