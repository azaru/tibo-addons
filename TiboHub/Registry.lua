-- TiboHub: what an addon reads from other addons, each kind of
-- data behind one interface (a "surface"): Prices (Prices.lua), Scores
-- (Scores.lua), Crafting (Crafting.lua), Items (Items.lua),
-- Quests (Quests.lua), Vendors (Vendors.lua), Dungeons
-- (Dungeons.lua), Rotation (Rotation.lua), Skins (Skins.lua), AuctionHouse
-- (AuctionHouse.lua), Sales (Sales.lua), Ledger (Ledger.lua), Glow
-- (Glow.lua), Travel (Travel.lua), CraftCost (CraftCost.lua), GearPlan
-- (GearPlan.lua) and Inventory (Inventory.lua). Each
-- surface reads from the first of its providers, by priority, whose addon is
-- loaded and that has the function asked; a few per-item lookups ask the
-- next one when the first has no answer (Prices.lua, and
-- Crafting.RecipeSources). A provider is one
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
-- `need` is the caller's: { minVersion = n } (a provider may read more).
-- A surface's provider also has the surface's functions (see its file), or
-- some of them: a surface skips it for those it lacks.

-- surface -> { provider, ... }, higher priority first, equal ones in the order
-- added (TiboHub.toc's)
local lists = {}

-- Adds provider `provider` to surface `surface` ("prices", "scores", "crafting",
-- "items", "quests", "vendors", "dungeons", "rotation", "skins",
-- "auctionhouse", "sales", "ledger", "glow", "travel", "craftcost",
-- "gearplan", "inventory").
function Registry.Add(surface, provider)
    local list = lists[surface] or {}
    lists[surface] = list
    local priority, at = provider.priority or 0, #list + 1
    for i, p in ipairs(list) do
        if (p.priority or 0) < priority then at = i break end
    end
    table.insert(list, at, provider)
    provider.surface = surface
end

-- The providers of `surface`, in the order they are tried.
function Registry.Providers(surface)
    local out = {}
    for i, p in ipairs(lists[surface] or {}) do out[i] = p end
    return out
end

-- The provider `surface` reads from now: the first whose API is there. Else
-- its first provider and false (to name it in messages), or nil for none.
function Registry.Pick(surface)
    local list = lists[surface]
    if not list then return nil end
    for _, p in ipairs(list) do
        if p.Api() then return p, true end
    end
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

local function HasFunction(p, name)
    if p.Supports then return p.Supports(name) end
    return type(p[name]) == "function"
end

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
-- a function reads from: Provider(name) names that one.)
-- Returns two functions for the surface's own file:
--   Live(name)  the first loaded provider that has function `name` (no
--               `name`: the first loaded one), or nil
--   Each(name)  an iterator over the loaded providers that have function
--               `name`, in order: `for p in Each("Price") do`
-- (Two loaded providers of one surface: not tested in game.)
function Registry.Surface(surface, S)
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
    local function Each(name)
        local list, i = lists[surface] or {}, 0
        return function()
            while true do
                i = i + 1
                local p = list[i]
                if not p then return nil end
                if p.Api() and HasFunction(p, name) then return p end
            end
        end
    end
    local function Live(name)
        if name == nil then
            local p, live = Registry.Pick(surface)
            if live then return p end
            return nil
        end
        return Each(name)()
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
    return Live, Each
end
