-- TiboHub: dungeon loot, dungeon quests and the list of dungeons, and the
-- same for raids and for quest chains, from a dungeon database addon
-- (Providers/DungeonJournal.lua today).
-- Journal, Raids and Chains ask the registered provider whether its addon is loaded
-- or not: they answer the empty shape without it. Errors of the provider's
-- API are not caught: a caller that wants them caught wraps the call in pcall.
-- Dungeons.provider is the provider registered for it (set by that
-- provider's file), for TiboHub.Registry's Status, Ok and AddonVersion.
-- License: GPL-3.0-or-later.
local Hub = TiboHub

local Dungeons = {}
Hub.Dungeons = Dungeons

-- (also Dungeons.Status(need), Dungeons.Ok(need), Dungeons.Version(): Registry.Surface)
Hub.Registry.Surface("dungeons", Dungeons)

-- Whether a provider is loaded.
function Dungeons.Available() return Dungeons.Ok() end

-- The boss name the data gives a dungeon's ordinary enemies. (A loot
-- source's `trash` says it too, also where the data names them otherwise.)
Dungeons.TRASH = "Trash Drops"

local function Empty() return { loot = {}, quests = {}, questDungeon = {}, list = {} } end

-- Boss loot and dungeon quest rewards by item ID, read once a session by
-- the provider. Empty without its addon.
--   loot[id] = { { dungeon, boss, from (the dungeon's lowest level), bossLevel,
--     faction ("A", "H": the dungeon is inside that faction's city; nil: either's),
--     trash (true: its ordinary enemies' drop, not a boss's), randomSuffix
--     (true: the item comes with a random suffix, "of the Bear") } }
--   quests[id] = { { quest, name, level, requires, faction ("A", "H" or nil), dungeon,
--     choice (true: the quest gives one of its rewards, the player's pick),
--     prereqs ({ { quest, name, oneOf } }: the quests before it, in order, those next
--       to each other with the same oneOf alternatives, one is enough; nil: none known) } }
--   questDungeon[quest ID] = its dungeon; list = { { name, from, level ("24-32"), faction } }, lowest first
-- Raids and quest chains are not in it (see Raids and Chains).
function Dungeons.Journal()
    local p = Hub.Registry.Pick("dungeons")
    if not p then return Empty() end
    return p.Journal()
end

-- The same as Journal, for raids: `dungeon` and `list` name the raid.
-- Empty without the provider's addon, or a provider that has no raids.
function Dungeons.Raids()
    local p = Hub.Registry.Pick("dungeons")
    if not (p and p.Raids) then return Empty() end
    return p.Raids()
end

-- The same as Journal, for quest chains that are no dungeon's (a set's
-- upgrades, a battleground's quests, an attunement): `dungeon` and `list`
-- name the chain. Empty without the provider's addon, or a provider that has
-- none.
function Dungeons.Chains()
    local p = Hub.Registry.Pick("dungeons")
    if not (p and p.Chains) then return Empty() end
    return p.Chains()
end
