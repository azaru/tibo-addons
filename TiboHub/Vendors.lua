-- TiboHub: the NPCs that sell an item, and who they are, from an NPC
-- database addon (Providers/QuestieDB.lua today). Every function
-- answers nil while no provider is loaded. Errors of the provider's API are
-- not caught: a caller that wants them caught wraps the call in pcall.
-- Vendors.provider is the provider registered for it (set by that
-- provider's file), for TiboHub.Registry's Status, Ok and AddonVersion.
-- License: GPL-3.0-or-later.
local Hub = TiboHub

local Vendors = {}
Hub.Vendors = Vendors

-- (also Vendors.Status(need), Vendors.Ok(need), Vendors.Version(): Registry.Surface)
local Live = Hub.Registry.Surface("vendors", Vendors)

-- Whether a provider is loaded.
function Vendors.Available() return Vendors.Ok() end

local function Call(name, ...)
    local p = Live()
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
