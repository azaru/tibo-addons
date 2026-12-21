-- TiboHub: the game's items, their IDs, names and required levels, who
-- drops them, the quest or spell an item gives and the quests that use it
-- (QuestUses), from an item database
-- addon (Providers/QuestieDB.lua today). Every
-- function but Name answers nil while no provider is loaded; Name asks the
-- registered provider even then (it may have the names alone). Errors of
-- the provider's API are not caught: a caller that wants them caught wraps
-- the call in pcall.
-- What a call costs, with QuestieDB (its fields are decoded once, then
-- cached): StartQuest and TeachesSpell read one number; NpcDrops and
-- ObjectDrops one list, copied on every call (hundreds of NPCs for a world
-- drop): ask them per item, and Npc or Object only for the few sources shown,
-- each a few field reads and a new table. The first QuestUses (or
-- Quests.Followups) call of a session walks every quest once, reading four
-- of its fields (each a copied table) and leaving them in QuestieDB's cache;
-- later calls read the index it built and two fields of the item. Not
-- measured in game.
-- Items.provider is the provider registered for it (set by that provider's
-- file), for TiboHub.Registry's Status, Ok and AddonVersion.
-- License: GPL-3.0-or-later.
local Hub = TiboHub

local Items = {}
Hub.Items = Items

-- (also Items.Status(need), Items.Ok(need), Items.Version(), Items.Statuses(need),
-- Items.Provider(name): Registry.Surface)
local Live = Hub.Registry.Surface("items", Items)

-- Whether a provider is loaded.
function Items.Available() return Items.Ok() end

-- Every item ID the data knows (a new list each call).
function Items.Ids()
    local p = Live("Ids")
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
    local p = Live("RequiredLevel")
    if not p then return nil end
    return p.RequiredLevel(id)
end

local function Call(name, ...)
    local p = Live(name)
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

-- The quests that use item `id` other than as a reward: { { quest = <quest
-- ID>, role = <role> }, ... }, by quest ID, then roles in this order:
--   "objective"  the quest asks for the item
--   "provided"   the quest gives it when it starts
--   "needed"     the quest needs it, not as an objective
--   "starts"     the item begins the quest
--   "related"    the data relates them, and none of the above for that quest
-- One entry per quest and role (an item both provided and asked for is
-- listed twice). A new list each call; nil when no quest uses the item.
-- Without a list of every quest (an older QuestieDB), only "starts" and
-- "related", the item's own fields.
function Items.QuestUses(id) return Call("QuestUses", id) end

-- Whether QuestUses (and Quests.Followups) know every quest: true when the
-- data lists every quest, false when it cannot (an older QuestieDB: then
-- QuestUses has only "starts" and "related", and Followups answers nil);
-- nil while no provider is loaded. Answered without the walk.
function Items.QuestUsesComplete()
    local p = Live("QuestUsesComplete")
    if p then return p.QuestUsesComplete() and true or false end
    if Live() then return false end
    return nil
end

-- NPC `npc`, as a source of drops: { name, minLevel, maxLevel, zone (an area
-- ID), rank (0 normal, 1 elite, 2 rare elite, 3 boss, 4 rare) }, each nil
-- when not known; nil when the NPC is unknown.
function Items.Npc(npc) return Call("Npc", npc) end

-- Object `object`, as a source of drops: { name, zone (an area ID) }, each
-- nil when not known; nil when the object is unknown or the data has none.
function Items.Object(object) return Call("Object", object) end
