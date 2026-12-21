-- TiboHub: Dungeon Journal (its ForeverDungeonJournal_NS global: DB,
-- BOSS_LEVELS, SHARED_BY_BOSS, QUEST_PREREQ_CHAINS, QUEST_GUIDE_CHAINS,
-- QUEST_BREADCRUMBS) as the provider of Dungeons (Dungeons.lua). The journal
-- is read once, on its first call, whether the addon is loaded or not (empty
-- without it), into three answers of one shape: the dungeons (Journal), the
-- raids (Raids, its raidPage pages) and the quest chains it gives a page of
-- their own (Chains, its questChainPage pages); and into QuestIndex, the
-- quests of the dungeon and raid pages and the quests that lead to them.
-- The addon has no documented API: every field below was read in its 3.0.7
-- code, and every read is guarded. Not tested in game.
-- What QuestIndex reads was read again in 3.0.13: the pages' quests (id,
-- name, hideFromMainList), raidPage (Systems/Raids.lua makes those pages at
-- load, with their quests), the steps of QUEST_PREREQ_CHAINS (id, itemStep,
-- optional, breadcrumb; Data/QuestUpdates.lua writes more of them into the
-- same table at load, and marks steps optional), QUEST_GUIDE_CHAINS, and
-- QUEST_BREADCRUMBS (quest -> { { id, name } }: the breadcrumbs to a page's
-- quest, which the journal shows before its chain, or in the list when it
-- has none). Raid pages have quests (8 in 3.0.13), kept apart in `raid`.
-- Left out: noteQuestLink, a link in a quest's note that names an optional
-- first quest or, as often, the next one.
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

-- Whether page `a` (a quest's { name, from, shown, questName }) is the one to
-- give a quest rather than page `b`: one that shows it, the lowest, by name.
local function Better(a, b)
    if a.shown ~= b.shown then return a.shown end
    if a.from ~= b.from then return a.from < b.from end
    return a.name < b.name
end

-- Dungeons.QuestIndex from the pages that have each quest (`pages`: quest ->
-- { dungeon = page, raid = page }, the better of each kind).
local function Index(fdj, pages)
    local out = { dungeon = {}, raid = {}, hidden = {}, leadsTo = {} }
    local guides = Table(fdj.QUEST_GUIDE_CHAINS) or {}
    local chainOf = Table(fdj.QUEST_PREREQ_CHAINS) or {}
    local crumbs = Table(fdj.QUEST_BREADCRUMBS) or {}
    local leads = {} -- step -> quest it leads to -> optional (true, false)
    local function Lead(step, quest, optional)
        local id = type(step) == "table" and not step.itemStep and tonumber(step.id)
        if not id or id == quest then return end
        leads[id] = leads[id] or {}
        local before = leads[id][quest]
        -- (optional only where every way it leads there is)
        leads[id][quest] = (before == nil or before) and optional
    end
    for quest, at in pairs(pages) do
        local d, r = at.dungeon, at.raid
        if (d and d.shown) or (r and r.shown) then
            if d and d.shown then out.dungeon[quest] = d.name end
            if r and r.shown then out.raid[quest] = r.name end
        else
            out.hidden[quest] = (d or r).name
        end
        -- (guide chains are no quest's prerequisites: the journal's own
        -- lookup, PrereqChainOf, does not answer them)
        for _, step in ipairs(guides[quest] ~= true and Table(chainOf[quest]) or {}) do
            Lead(step, quest, (step.optional or step.breadcrumb) and true or false)
        end
        for _, crumb in ipairs(Table(crumbs[quest]) or {}) do Lead(crumb, quest, true) end
    end
    for id, quests in pairs(leads) do
        local list = {}
        for quest, optional in pairs(quests) do
            local at = pages[quest].dungeon or pages[quest].raid
            list[#list + 1] = { quest = quest, name = at.questName, dungeon = at.name,
                raid = not pages[quest].dungeon or nil, optional = optional or nil }
        end
        table.sort(list, function(a, b) return a.quest < b.quest end)
        out.leadsTo[id] = list
    end
    return out
end

local journal, raids, chains, questIndex
local function Read()
    journal, raids, chains = Empty(), Empty(), Empty()
    local pages = {} -- quest -> { dungeon = page, raid = page } (Index)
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
            local kind = quest and (into == journal and "dungeon" or into == raids and "raid") or nil
            if kind then
                local page = { name = name, from = from, shown = not q.hideFromMainList, questName = q.name }
                pages[quest] = pages[quest] or {}
                if not pages[quest][kind] or Better(page, pages[quest][kind]) then pages[quest][kind] = page end
            end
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
    questIndex = Index(fdj, pages)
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

function D.QuestIndex()
    if not questIndex then Read() end
    return questIndex
end

Hub.Registry.Add("dungeons", D)
Hub.Dungeons.provider = D
