-- TiboHub: QuestieDB (its ItemDB, QuestDB, NpcDB and LibQuestieDB
-- globals) as the provider of three surfaces, one provider table each
-- (they share key, name and Api):
--   Items   (Items.lua)    the game's items: their IDs, names and required levels
--   Quests  (Quests.lua)   the quests that give an item, and what each asks for
--   Vendors (Vendors.lua)  the NPCs that sell an item, and who they are
-- Each surface's `provider` is set here to its table. Every function
-- answers nil (or false) without the addon.
-- License: GPL-3.0-or-later.
local Hub = TiboHub
local Registry = Hub.Registry

local band = bit.band

local KEY, NAME = "QuestieDB", "QuestieDB"
local function Api()
    return ItemDB ~= nil and QuestDB ~= nil and NpcDB ~= nil and ItemDB or nil
end

local I = { key = KEY, name = NAME, Api = Api }
local Q = { key = KEY, name = NAME, Api = Api }
local V = { key = KEY, name = NAME, Api = Api }

local function Available() return Registry.Ok(I) end

-- Items ----------------------------------------------------------------------

function I.Ids()
    return Available() and ItemDB.GetAllIds()
end

function I.Name(id)
    return ItemDB and ItemDB.Exists(id) and ItemDB.name(id)
end

function I.RequiredLevel(id)
    return Available() and ItemDB.Exists(id) and ItemDB.requiredLevel(id)
end

-- Quests ---------------------------------------------------------------------

function Q.Rewarding(id)
    return Available() and ItemDB.Exists(id) and ItemDB.questRewards(id)
end

function Q.Get(quest)
    if not QuestDB.Exists(quest) then return nil end
    local skill = QuestDB.requiredSkill(quest)
    local rep = QuestDB.requiredMinRep and QuestDB.requiredMinRep(quest)
    return {
        name = QuestDB.name(quest),
        races = QuestDB.requiredRaces(quest),
        classes = QuestDB.requiredClasses(quest),
        requires = QuestDB.requiredLevel(quest) or 0,
        questLevel = QuestDB.questLevel(quest) or 0,
        skill = type(skill) == "table" and (skill[1] or 0) > 0 and skill or nil,
        rep = type(rep) == "table" and (rep[1] or 0) > 0 and rep or nil,
        repeatable = band(QuestDB.specialFlags and QuestDB.specialFlags(quest) or 0, 1) ~= 0,
        raid = band(QuestDB.questFlags and QuestDB.questFlags(quest) or 0, 64) ~= 0,
    }
end

function Q.OpenTo(quest, faction)
    local starts = QuestDB.startedBy(quest)
    local npcs = type(starts) == "table" and starts[1]
    if type(npcs) ~= "table" or not npcs[1] then return true end
    for _, npc in ipairs(npcs) do
        local friendly = NpcDB.friendlyToFaction(npc)
        if not friendly or friendly:find(faction, 1, true) then return true end
    end
    return false
end

function Q.RaceMask(raceId)
    local masks = LibQuestieDB and LibQuestieDB.Enum and LibQuestieDB.Enum.raceMaskById
    return masks and masks[raceId]
end

-- Vendors --------------------------------------------------------------------

function V.Sellers(id)
    return Available() and ItemDB.Exists(id) and ItemDB.vendors(id)
end

function V.Friendly(npc)
    return NpcDB.friendlyToFaction(npc)
end

function V.Name(npc)
    return NpcDB.name(npc)
end

function V.Title(npc)
    return NpcDB.subName and NpcDB.subName(npc)
end

function V.Zone(npc)
    return NpcDB.zoneID and NpcDB.zoneID(npc)
end

Registry.Add("items", I)
Registry.Add("quests", Q)
Registry.Add("vendors", V)
Hub.Items.provider, Hub.Quests.provider, Hub.Vendors.provider = I, Q, V
