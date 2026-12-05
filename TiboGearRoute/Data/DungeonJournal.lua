local _, ns = ...

-- Dungeon Journal (its ForeverDungeonJournal_NS global) as the source of
-- dungeon loot, dungeon quests and the list of dungeons, the only file that
-- reads it: ns.DungeonSource. Another dungeon database would fill the same
-- table in a file of its own. `provider` describes the addon for
-- TiboKit.Data.Registry (its state, its version).

local Registry = TiboKit.Data.Registry

local provider = { key = "ForeverDungeonJournal", name = "Dungeon Journal" }
function provider.Api()
    local fdj = _G.ForeverDungeonJournal_NS
    return type(fdj) == "table" and fdj or nil
end

local DungeonSource = { provider = provider }
ns.DungeonSource = DungeonSource

function DungeonSource.Available() return Registry.Ok(provider) end
function DungeonSource.Version() return Registry.AddonVersion(provider) end

-- The boss name the data gives a dungeon's ordinary enemies.
DungeonSource.TRASH = "Trash Drops"

-- Boss loot and dungeon quest rewards by item ID, read once. Empty without the addon.
--   loot[id] = { { dungeon, boss, from (the dungeon's lowest level), bossLevel } }
--   quests[id] = { { quest, name, level, requires, faction ("A", "H" or nil), dungeon } }
--   questDungeon[quest ID] = its dungeon; list = { { name, from, level ("24-32") } }, lowest first
local journal
function DungeonSource.Journal()
    if journal then return journal end
    journal = { loot = {}, quests = {}, questDungeon = {}, list = {} }
    local fdj = _G.ForeverDungeonJournal_NS
    local levels = type(fdj) == "table" and type(fdj.BOSS_LEVELS) == "table" and fdj.BOSS_LEVELS or {}
    for name, d in pairs(type(fdj) == "table" and type(fdj.DB) == "table" and fdj.DB or {}) do
        local from = type(d) == "table" and tonumber(tostring(d.level or ""):match("^(%d+)")) or nil
        if from then journal.list[#journal.list + 1] = { name = name, from = from, level = tostring(d.level) } end
        for _, boss in ipairs(from and type(d.bosses) == "table" and d.bosses or {}) do
            local bossLevel = type(levels[name]) == "table" and tonumber(levels[name][boss.name]) or nil
            for _, loot in ipairs(type(boss.loot) == "table" and boss.loot or {}) do
                local id = type(loot) == "table" and tonumber(loot[1])
                if id then
                    journal.loot[id] = journal.loot[id] or {}
                    table.insert(journal.loot[id], { dungeon = name, boss = boss.name, from = from, bossLevel = bossLevel })
                end
            end
        end
        for _, q in ipairs(from and type(d.quests) == "table" and d.quests or {}) do
            for _, reward in ipairs(type(q.rewardItems) == "table" and q.rewardItems or {}) do
                local id = type(reward) == "table" and tonumber(reward[1])
                if id and tonumber(q.id) then
                    journal.questDungeon[tonumber(q.id)] = name
                    journal.quests[id] = journal.quests[id] or {}
                    table.insert(journal.quests[id], {
                        dungeon = name,
                        quest = tonumber(q.id), name = q.name, level = tonumber(q.level) or from,
                        requires = tonumber(q.requires) or 0,
                        faction = q.faction == "Alliance" and "A" or q.faction == "Horde" and "H" or nil,
                    })
                end
            end
        end
    end
    table.sort(journal.list, function(a, b)
        if a.from ~= b.from then return a.from < b.from end
        return a.name < b.name
    end)
    return journal
end
