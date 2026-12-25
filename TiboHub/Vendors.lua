-- TiboHub: the NPCs that sell an item, who they are and what they do (their
-- flags), from an NPC database addon (Providers/QuestieDB.lua today); List
-- puts the vendors a crafting addon's recipe sources name beside them. Every
-- function answers nil while no provider is loaded. Errors of the provider's API are
-- not caught: a caller that wants them caught wraps the call in pcall.
-- Vendors.provider is the provider registered for it (set by that
-- provider's file), for TiboHub.Registry's Status, Ok and AddonVersion.
-- License: GPL-3.0-or-later.
local Hub = TiboHub

local Vendors = {}
Hub.Vendors = Vendors

-- (also Vendors.Status(need), Vendors.Ok(need), Vendors.Version(), Vendors.Statuses(need),
-- Vendors.Provider(name): Registry.Surface)
local _, _, Ask = Hub.Registry.Surface("vendors", Vendors, {
    fill = { "Sellers", "Friendly", "Name", "Title", "Zone", "Position", "HasFlag" },
    from = { Describe = { "Name" } },
    own = { "List" }, -- (it reads Crafting's recipe sources too, and either will do)
})

-- Whether a provider is loaded.
function Vendors.Available() return Vendors.Ok() end

-- The NPCs that sell item `id`, if any.
function Vendors.Sellers(id) return Ask("Sellers", id) end

-- The sides NPC `npc` is friendly to ("A", "H", "AH"), or nil when not known.
function Vendors.Friendly(npc) return Ask("Friendly", npc) end

function Vendors.Name(npc) return Ask("Name", npc) end

-- NPC `npc`'s title ("Armor Merchant"), if the data has titles.
function Vendors.Title(npc) return Ask("Title", npc) end

-- NPC `npc`'s zone (an area ID), if the data has zones.
function Vendors.Zone(npc) return Ask("Zone", npc) end

-- Where NPC `npc` stands: the area ID of its zone, then x and y on that
-- zone's map (0 to 100), nil for both inside a dungeon, which has no map
-- point. Nil when the data has no place for it. Of an NPC that stands in
-- several places, one of them, in the zone it is most in.
-- Not tested in game.
function Vendors.Position(npc) return Ask("Position", npc) end

-- Whether NPC `npc` has the game's NPC flag `flag`, by its name: "VENDOR",
-- "REPAIR", "TRAINER", "INNKEEPER", "AUCTIONEER"... (QuestieDB's
-- Enum.npcFlags names them). Nil when the data has no flags for the NPC or
-- doesn't know `flag`.
function Vendors.HasFlag(npc, flag) return Ask("HasFlag", npc, flag) end

-- Whether the player's faction can use vendor `npc`; nil when not known.
local function Usable(npc)
    local friendly, side = Vendors.Friendly(npc), UnitFactionGroup("player")
    if not (friendly and side) then return nil end
    return friendly:find(side:sub(1, 1), 1, true) ~= nil
end

-- Vendor `npc` in one table: { npc, name, zone (its name in the client's
-- language), x, y (where it stands there, 0 to 100), usable (false: only the
-- other faction's; nil: not known) }, any field but npc nil when unknown.
function Vendors.Describe(npc)
    local area, x, y = Vendors.Position(npc)
    area = area or Vendors.Zone(npc)
    return { npc = npc, name = Vendors.Name(npc), x = x, y = y, usable = Usable(npc),
        zone = area and C_Map and C_Map.GetAreaInfo and C_Map.GetAreaInfo(area) or nil }
end

-- Everyone known to sell item `itemID` or, when it teaches recipe `recipe` (a
-- spell ID), to sell it by the recipe's sources (Crafting.RecipeSources):
-- both kinds of addon in one list, each vendor once by its name, those of the
-- vendor data first. A new list of Describe's tables, empty when none is
-- known; then "loading" when the recipe's sources are still coming. Either
-- argument may be nil: with no itemID the vendor data isn't asked at all.
-- Each vendor is read under pcall and one that errors is left out, so one
-- addon's error doesn't hide the other's vendors.
-- Not tested in game.
function Vendors.List(itemID, recipe)
    local out, named = {}, {}
    local function Add(ok, v)
        if ok and v.name and not named[v.name] then
            named[v.name] = true
            out[#out + 1] = v
        end
    end
    if itemID then
        local ok, npcs = pcall(Vendors.Sellers, itemID)
        for _, npc in ipairs(ok and type(npcs) == "table" and npcs or {}) do Add(pcall(Vendors.Describe, npc)) end
    end
    if not recipe then return out end
    local ok, sources, why = pcall(Hub.Crafting.RecipeSources, recipe)
    for _, v in ipairs(ok and type(sources) == "table" and sources.vendors or {}) do
        local known, there = false, nil
        if itemID and v.npcID and not named[v.name] then known, there = pcall(Vendors.Describe, v.npcID) end
        there = known and there or {}
        local usable = v.usable
        if usable == nil then usable = there.usable end
        Add(true, { npc = v.npcID, name = v.name, zone = there.zone or v.zone, x = there.x, y = there.y,
            usable = usable })
    end
    return out, ok and why == "loading" and why or nil
end
