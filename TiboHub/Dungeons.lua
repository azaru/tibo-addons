-- TiboHub: dungeon loot, dungeon quests and the list of dungeons, from
-- a dungeon database addon (Providers/DungeonJournal.lua today).
-- Journal asks the registered provider whether its addon is loaded or not:
-- it answers the empty shape without it. Errors of the provider's API are
-- not caught: a caller that wants them caught wraps the call in pcall.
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

-- The boss name the data gives a dungeon's ordinary enemies.
Dungeons.TRASH = "Trash Drops"

-- Boss loot and dungeon quest rewards by item ID, read once a session by
-- the provider. Empty without its addon.
--   loot[id] = { { dungeon, boss, from (the dungeon's lowest level), bossLevel } }
--   quests[id] = { { quest, name, level, requires, faction ("A", "H" or nil), dungeon } }
--   questDungeon[quest ID] = its dungeon; list = { { name, from, level ("24-32") } }, lowest first
function Dungeons.Journal()
    local p = Hub.Registry.Pick("dungeons")
    if not p then return { loot = {}, quests = {}, questDungeon = {}, list = {} } end
    return p.Journal()
end
