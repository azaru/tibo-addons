-- TiboHub: what an addon reads from other addons, each kind of
-- data behind one interface (a "surface"): Prices (Prices.lua), Scores
-- (Scores.lua), Crafting (Crafting.lua), Items (Items.lua),
-- Quests (Quests.lua), Vendors (Vendors.lua), Dungeons
-- (Dungeons.lua), Rotation (Rotation.lua), Skins (Skins.lua), AuctionHouse
-- (AuctionHouse.lua), Sales (Sales.lua), Ledger (Ledger.lua), Glow
-- (Glow.lua) and Travel (Travel.lua). Each
-- surface reads from the first of its providers whose addon is loaded; a
-- provider is one file (Providers/*.lua) that fills the surface's functions
-- from its addon's API. Swapping an addon for another means writing that one file and listing
-- it in TiboHub.toc.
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
-- `need` is the caller's: { minVersion = n } (a provider may read more).
-- A surface's provider also has the surface's functions (see its file).

local lists = {} -- surface -> { provider, ... }, in the order added (TiboHub.toc's)

-- Adds provider `provider` to surface `surface` ("prices", "scores", "crafting",
-- "items", "quests", "vendors", "dungeons", "rotation", "skins",
-- "auctionhouse", "sales", "ledger", "glow", "travel").
function Registry.Add(surface, provider)
    lists[surface] = lists[surface] or {}
    table.insert(lists[surface], provider)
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

-- The functions every surface has, over its provider list:
--   Surface.Status(need)  Registry.Status of the provider it reads (nil: none registered)
--   Surface.Ok(need)      whether that provider serves `need`
--   Surface.Version()     that provider's addon version (Registry.AddonVersion), or nil
-- Returns the surface's function that gives its live provider (nil: none loaded).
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
    return function()
        local p, live = Registry.Pick(surface)
        if live then return p end
    end
end
