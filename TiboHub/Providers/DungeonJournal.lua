-- TiboHub: Dungeon Journal (its ForeverDungeonJournal_NS global: DB,
-- BOSS_LEVELS, SHARED_BY_BOSS, QUEST_PREREQ_CHAINS, QUEST_GUIDE_CHAINS) as
-- the provider of Dungeons (Dungeons.lua). The journal is read once, on its
-- first call, whether the addon is loaded or not (empty without it), into
-- three answers of one shape: the dungeons (Journal), the raids (Raids,
-- its raidPage pages) and the quest chains it gives a page of their own
-- (Chains, its questChainPage pages). The addon has no
-- documented API: every field below was read in its 3.0.7 code, and every
-- read is guarded. Not tested in game.
-- Dungeons.provider is set here to this table.
-- License: GPL-3.0-or-later.
local Hub = TiboHub

local D = { key = "ForeverDungeonJournal", name = "Dungeon Journal" }

function D.Api()
    local fdj = _G.ForeverDungeonJournal_NS
    return type(fdj) == "table" and fdj or nil
end

local function Table(v) return type(v) == "table" and v or nil end

-- The quests that come before quest `id` in the journal's chain for it, as
-- { { quest, name, oneOf } }, or nil. oneOf: steps next to each other with
-- the same oneOf are alternatives, one of them is enough. Left out: its own
-- entry, steps that are items (itemStep), optional and breadcrumb steps, and
-- chains it keeps as guides, which its own lookup (PrereqChainOf) does not
-- answer either.
local function Prereqs(fdj, id)
    local guides = Table(fdj.QUEST_GUIDE_CHAINS)
    if guides and guides[id] == true then return nil end
    local out
    for _, step in ipairs(Table(Table(fdj.QUEST_PREREQ_CHAINS) and fdj.QUEST_PREREQ_CHAINS[id]) or {}) do
        local quest = type(step) == "table" and not (step.itemStep or step.optional or step.breadcrumb)
            and tonumber(step.id)
        if quest and quest ~= id then
            out = out or {}
            out[#out + 1] = { quest = quest, name = step.name, oneOf = step.choice }
        end
    end
    return out
end

-- The dungeons inside one faction's city, by the journal's name for them: the
-- journal doesn't say it of a dungeon, only of its quests.
local SIDE = { ["The Stockade"] = "A", ["Hall of Thanes"] = "A", ["Ragefire Chasm"] = "H" }

local function Empty() return { loot = {}, quests = {}, questDungeon = {}, list = {} } end

local journal, raids, chains
local function Read()
    journal, raids, chains = Empty(), Empty(), Empty()
    local fdj = Table(_G.ForeverDungeonJournal_NS) or {}
    local levels = Table(fdj.BOSS_LEVELS) or {}
    local sharedBy = Table(fdj.SHARED_BY_BOSS) or {}
    local seen = { [journal] = {}, [raids] = {}, [chains] = {} } -- answer -> "item\0dungeon\0boss or quest" -> true
    for name, d in pairs(Table(fdj.DB) or {}) do
        local from = type(d) == "table" and tonumber(tostring(d.level or ""):match("^(%d+)")) or nil
        local into = from and (d.questChainPage and chains or d.raidPage and raids or journal) or nil
        if into then into.list[#into.list + 1] = { name = name, from = from, level = tostring(d.level),
            faction = SIDE[name] } end
        local once = into and seen[into]
        for _, boss in ipairs(into and Table(d.bosses) or {}) do
            -- (the pseudo-boss that gathers a dungeon's recipes, and each of the
            -- bosses that share one loot table under a parent, repeat loot
            -- listed elsewhere: the journal's own item index skips both)
            if type(boss) == "table" and not boss.recipeTab and not boss.childOf then
                local bossLevel = Table(levels[name]) and tonumber(levels[name][boss.name]) or nil
                -- Trash: the journal's flag, or the name where it has none. Its
                -- loot chests (lootChest: a tribute run's, a freed prisoner's, a
                -- vault's safe) are flagged trash too but are left out: they
                -- come from a set event, not from a dungeon's ordinary enemies.
                local trash = (boss.trash or boss.name == Hub.Dungeons.TRASH) and not boss.lootChest or nil
                -- (items shared by many bosses are taken out of each boss's loot
                -- at load and kept apart, for bosses that are not trash)
                local shared = not boss.trash and Table(sharedBy[name]) and Table(sharedBy[name][boss.name]) or {}
                for _, list in ipairs({ Table(boss.loot) or {}, shared }) do
                    for _, loot in ipairs(list) do
                        local id = type(loot) == "table" and tonumber(loot[1])
                        local key = id and id .. "\0" .. name .. "\0" .. tostring(boss.name)
                        if key and not once[key] then
                            once[key] = true
                            into.loot[id] = into.loot[id] or {}
                            table.insert(into.loot[id], { dungeon = name, boss = boss.name, from = from,
                                bossLevel = bossLevel, trash = trash, faction = SIDE[name],
                                randomSuffix = loot[6] == "RANDOM_ENCHANT" or nil })
                        end
                    end
                end
            end
        end
        for _, q in ipairs(into and Table(d.quests) or {}) do
            local quest = type(q) == "table" and tonumber(q.id)
            local rewards = quest and Table(q.rewardItems) or {}
            -- (the journal heads these "choose one" only with more than one)
            local choice = quest and q.rewardChoice and #rewards > 1 or nil
            local prereqs = quest and Prereqs(fdj, quest) or nil
            -- (additionalRewardItems come with any choice, "You will also
            -- receive"; its noteRewardItems are a later quest's, left out)
            for i, list in ipairs({ rewards, quest and Table(q.additionalRewardItems) or {} }) do
                for _, reward in ipairs(list) do
                    local id = type(reward) == "table" and tonumber(reward[1])
                    local key = id and id .. "\0" .. name .. "\0q" .. quest
                    if key and not once[key] then
                        once[key] = true
                        into.questDungeon[quest] = name
                        into.quests[id] = into.quests[id] or {}
                        table.insert(into.quests[id], {
                            dungeon = name,
                            quest = quest, name = q.name, level = tonumber(q.level) or from,
                            requires = tonumber(q.requires) or 0,
                            faction = q.faction == "Alliance" and "A" or q.faction == "Horde" and "H" or nil,
                            choice = i == 1 and choice or nil,
                            prereqs = prereqs,
                        })
                    end
                end
            end
        end
    end
    for _, answer in ipairs({ journal, raids, chains }) do
        table.sort(answer.list, function(a, b)
            if a.from ~= b.from then return a.from < b.from end
            return a.name < b.name
        end)
    end
end

function D.Journal()
    if not journal then Read() end
    return journal
end

function D.Raids()
    if not raids then Read() end
    return raids
end

function D.Chains()
    if not chains then Read() end
    return chains
end

Hub.Registry.Add("dungeons", D)
Hub.Dungeons.provider = D
