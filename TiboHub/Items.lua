-- TiboHub: the game's items, their IDs, names and required levels, who
-- drops them, and the quest or spell an item gives, from an item database
-- addon (Providers/QuestieDB.lua today). Every
-- function but Name answers nil while no provider is loaded; Name asks the
-- registered provider even then (it may have the names alone). Errors of
-- the provider's API are not caught: a caller that wants them caught wraps
-- the call in pcall.
-- What a call costs, with QuestieDB (its fields are decoded once, then
-- cached): StartQuest and TeachesSpell read one number; NpcDrops and
-- ObjectDrops one list, copied on every call (hundreds of NPCs for a world
-- drop): ask them per item, and Npc or Object only for the few sources shown,
-- each a few field reads and a new table.
-- Items.provider is the provider registered for it (set by that provider's
-- file), for TiboHub.Registry's Status, Ok and AddonVersion.
-- License: GPL-3.0-or-later.
local Hub = TiboHub

local Items = {}
Hub.Items = Items

-- (also Items.Status(need), Items.Ok(need), Items.Version(): Registry.Surface)
local Live = Hub.Registry.Surface("items", Items)

-- Whether a provider is loaded.
function Items.Available() return Items.Ok() end

-- Every item ID the data knows (a new list each call).
function Items.Ids()
    local p = Live()
    if not p then return nil end
    return p.Ids()
end

-- Item `id`'s name, if the data has it.
function Items.Name(id)
    local p = Hub.Registry.Pick("items")
    if not p then return nil end
    return p.Name(id)
end

-- The level item `id` asks for, if the data has it.
function Items.RequiredLevel(id)
    local p = Live()
    if not p then return nil end
    return p.RequiredLevel(id)
end

local function Call(name, ...)
    local p = Live()
    if not p then return nil end
    return p[name](...)
end

-- The NPCs that drop item `id` (NPC IDs, a new list each call), if any.
function Items.NpcDrops(id) return Call("NpcDrops", id) end

-- The objects (chests, ore veins...) that hold item `id` (object IDs, a new
-- list each call), if any.
function Items.ObjectDrops(id) return Call("ObjectDrops", id) end

-- The quest item `id` begins when used (a quest ID), if any.
function Items.StartQuest(id) return Call("StartQuest", id) end

-- The spell item `id` teaches when used (a spell ID: a recipe's, a
-- pattern's...), if any.
function Items.TeachesSpell(id) return Call("TeachesSpell", id) end

-- NPC `npc`, as a source of drops: { name, minLevel, maxLevel, zone (an area
-- ID), rank (0 normal, 1 elite, 2 rare elite, 3 boss, 4 rare) }, each nil
-- when not known; nil when the NPC is unknown.
function Items.Npc(npc) return Call("Npc", npc) end

-- Object `object`, as a source of drops: { name, zone (an area ID) }, each
-- nil when not known; nil when the object is unknown or the data has none.
function Items.Object(object) return Call("Object", object) end
