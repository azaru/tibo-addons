-- TiboHub: the NPCs that sell an item, who they are and what they do (their
-- flags), from an NPC database addon (Providers/QuestieDB.lua today). Every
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
local Live = Hub.Registry.Surface("vendors", Vendors)

-- Whether a provider is loaded.
function Vendors.Available() return Vendors.Ok() end

local function Call(name, ...)
    local p = Live(name)
    if not p then return nil end
    return p[name](...)
end

-- The NPCs that sell item `id`, if any.
function Vendors.Sellers(id) return Call("Sellers", id) end

-- The sides NPC `npc` is friendly to ("A", "H", "AH"), or nil when not known.
function Vendors.Friendly(npc) return Call("Friendly", npc) end

function Vendors.Name(npc) return Call("Name", npc) end

-- NPC `npc`'s title ("Armor Merchant"), if the data has titles.
function Vendors.Title(npc) return Call("Title", npc) end

-- NPC `npc`'s zone (an area ID), if the data has zones.
function Vendors.Zone(npc) return Call("Zone", npc) end

-- Where NPC `npc` stands: the area ID of its zone, then x and y on that
-- zone's map (0 to 100), nil for both inside a dungeon, which has no map
-- point. Nil when the data has no place for it. Of an NPC that stands in
-- several places, one of them, in the zone it is most in.
-- Not tested in game.
function Vendors.Position(npc) return Call("Position", npc) end

-- Whether NPC `npc` has the game's NPC flag `flag`, by its name: "VENDOR",
-- "REPAIR", "TRAINER", "INNKEEPER", "AUCTIONEER"... (QuestieDB's
-- Enum.npcFlags names them). Nil when the data has no flags for the NPC or
-- doesn't know `flag`.
function Vendors.HasFlag(npc, flag) return Call("HasFlag", npc, flag) end
