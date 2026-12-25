-- TiboHub: QuestieDB as the provider of three surfaces, one provider table
-- each (they share key, name and Api):
--   Items   (Items.lua)    the game's items: their IDs, names, required levels, drops,
--                          the quests that use them
--   Quests  (Quests.lua)   the quests that give an item, what each asks for, its kind,
--                          the quests after it
--   Vendors (Vendors.lua)  the NPCs that sell an item, and who they are
-- Each surface's `provider` is set here to its table. Every function
-- answers nil (or false) without the addon.
-- QuestieDB is read through GetLibQuestieDB(6, "TiboHub"), asked once, the
-- first time any function needs it: its Item, Quest, Npc, Object and Enum.
-- An older QuestieDB without GetLibQuestieDB is read through its globals
-- (ItemDB, QuestDB, NpcDB, ObjectDB, LibQuestieDB.Enum), looked up on every
-- call. One that refuses contract 6 counts as not loaded.
-- Read in QuestieDB 1.1.13's code (contract 6), not tested in game:
-- GetLibQuestieDB and its refusal, the drop, quest-start and spell fields of
-- items, the levels, ranks and spawns of NPCs, objects, the quests' prerequisite and
-- maximum fields, and npcFlags with Enum.npcFlags.
-- Read in QuestieDB 1.1.15's code, not tested in game: Quest.GetAllIds (the
-- view's own list, shared), the item group of objectives (the third of six,
-- { { item ID, text, count }, ... }), sourceItemId, requiredSourceItems,
-- items' relatedQuests, zoneOrSort with Enum.sortKeys (one flat table of
-- names; the groups below are only comments there), and childQuests, which
-- its one correction pairs with parentQuest ("must be active for this quest
-- to be available"), so Followups leaves it out. The index QuestUses and
-- Followups share is built once a session (the quest index, below).
-- License: GPL-3.0-or-later.
local Hub = TiboHub
local Registry = Hub.Registry

local band = bit.band
local abs = math.abs

local KEY, NAME = "QuestieDB", "QuestieDB"
local CONTRACT = 6
local GLOBALS = { Item = "ItemDB", Quest = "QuestDB", Npc = "NpcDB", Object = "ObjectDB" }

-- QuestieDB's view for CONTRACT once GetLibQuestieDB gave it, false once it
-- refused (asking again would queue the player another warning), nil while
-- not asked: an absent GetLibQuestieDB isn't kept, TiboHub may load first.
local view

local function View()
    if view == nil and type(GetLibQuestieDB) == "function" then
        local ok, lib = pcall(GetLibQuestieDB, CONTRACT, "TiboHub")
        view = ok and type(lib) == "table" and lib or false
    end
    return view
end

-- QuestieDB's entity `name` ("Item", "Quest", "Npc", "Object"), or nil.
local function Entity(name)
    local lib = View()
    if lib then return lib[name] end
    if lib == nil then return _G[GLOBALS[name]] end
end

-- QuestieDB's Enum (raceMaskById, npcFlags...), or nil.
local function Enum()
    local lib = View()
    if lib then return lib.Enum end
    if lib == nil then return LibQuestieDB and LibQuestieDB.Enum end
end

local function Api()
    local item = Entity("Item")
    return item ~= nil and Entity("Quest") ~= nil and Entity("Npc") ~= nil and item or nil
end

local I = { key = KEY, name = NAME, Api = Api }
local Q = { key = KEY, name = NAME, Api = Api }
local V = { key = KEY, name = NAME, Api = Api }

local function Available() return Registry.Ok(I) end

-- A number field's value, nil for QuestieDB's 0 ("none").
local function NonZero(value)
    if value ~= 0 then return value end
end

-- Items ----------------------------------------------------------------------

function I.Ids()
    return Available() and Entity("Item").GetAllIds()
end

function I.Name(id)
    local Item = Entity("Item")
    return Item and Item.Exists(id) and Item.name(id) or nil
end

function I.RequiredLevel(id)
    local Item = Entity("Item")
    return Available() and Item.Exists(id) and Item.requiredLevel(id) or nil
end

-- One field of item `id`, nil when the data has no such field.
local function ItemField(field, id)
    local Get = Entity("Item")[field]
    if Get then return Get(id) end
end

function I.NpcDrops(id) return ItemField("npcDrops", id) end

function I.ObjectDrops(id) return ItemField("objectDrops", id) end

function I.StartQuest(id) return NonZero(ItemField("startQuest", id)) end

function I.TeachesSpell(id) return NonZero(ItemField("teachesSpell", id)) end

function I.Npc(npc)
    local Npc = Entity("Npc")
    -- (an NPC with no name is unknown where Exists is missing)
    local name = Npc.name(npc)
    if Npc.Exists and not Npc.Exists(npc) or not name then return nil end
    return {
        name = name,
        minLevel = Npc.minLevel and NonZero(Npc.minLevel(npc)),
        maxLevel = Npc.maxLevel and NonZero(Npc.maxLevel(npc)),
        zone = Npc.zoneID and NonZero(Npc.zoneID(npc)),
        rank = Npc.rank and Npc.rank(npc),
    }
end

function I.Object(object)
    local Object = Entity("Object")
    if not Object or not Object.Exists(object) then return nil end
    return {
        name = Object.name(object),
        zone = Object.zoneID and NonZero(Object.zoneID(object)),
    }
end

-- Quests ---------------------------------------------------------------------

function Q.Rewarding(id)
    local Item = Entity("Item")
    return Available() and Item.Exists(id) and Item.questRewards(id) or nil
end

-- A table field of quest `quest`, nil when the data has no such field.
local function List(Quest, field, quest)
    local Get = Quest[field]
    local value = Get and Get(quest)
    return type(value) == "table" and value or nil
end

-- Zephras Isle, the Skyborne's starting zone: QuestieDB leaves most of its
-- quests open to any race (1.1.15), but only the two Skyborne races start there.
local ZEPHRAS, SKYBORNE = 16593, 2 ^ 32 + 2 ^ 33

local function Races(Quest, quest)
    local races = Quest.requiredRaces(quest)
    if (races or 0) == 0 and Quest.zoneOrSort and Quest.zoneOrSort(quest) == ZEPHRAS then return SKYBORNE end
    return races
end

function Q.Get(quest)
    local QuestDB = Entity("Quest")
    if not QuestDB.Exists(quest) then return nil end
    local skill = QuestDB.requiredSkill(quest)
    local rep = QuestDB.requiredMinRep and QuestDB.requiredMinRep(quest)
    local maxRep = List(QuestDB, "requiredMaxRep", quest)
    return {
        name = QuestDB.name(quest),
        races = Races(QuestDB, quest),
        classes = QuestDB.requiredClasses(quest),
        requires = QuestDB.requiredLevel(quest) or 0,
        questLevel = QuestDB.questLevel(quest) or 0,
        skill = type(skill) == "table" and (skill[1] or 0) > 0 and skill or nil,
        rep = type(rep) == "table" and (rep[1] or 0) > 0 and rep or nil,
        repeatable = band(QuestDB.specialFlags and QuestDB.specialFlags(quest) or 0, 1) ~= 0,
        raid = band(QuestDB.questFlags and QuestDB.questFlags(quest) or 0, 64) ~= 0,
        exclusiveTo = List(QuestDB, "exclusiveTo", quest),
        preQuestGroup = List(QuestDB, "preQuestGroup", quest),
        preQuestSingle = List(QuestDB, "preQuestSingle", quest),
        breadcrumbs = List(QuestDB, "breadcrumbs", quest),
        requiredMaxLevel = QuestDB.requiredMaxLevel and NonZero(QuestDB.requiredMaxLevel(quest)),
        requiredMaxRep = maxRep and (maxRep[1] or 0) > 0 and maxRep or nil,
        requiredRanks = List(QuestDB, "requiredRanks", quest),
    }
end

function Q.OpenTo(quest, faction)
    local NpcDB = Entity("Npc")
    local starts = Entity("Quest").startedBy(quest)
    local npcs = type(starts) == "table" and starts[1]
    if type(npcs) ~= "table" or not npcs[1] then return true end
    for _, npc in ipairs(npcs) do
        local friendly = NpcDB.friendlyToFaction(npc)
        if not friendly or friendly:find(faction, 1, true) then return true end
    end
    return false
end

function Q.RaceMask(raceId)
    local enum = Enum()
    local masks = enum and enum.raceMaskById
    return masks and masks[raceId]
end

-- Enum.sortKeys names by group, as its source's comments group them; their
-- numbers are read from the Enum.
local SORT_GROUPS = {
    class = { "WARRIOR", "PALADIN", "HUNTER", "ROGUE", "PRIEST", "SHAMAN", "MAGE", "WARLOCK", "DRUID",
        "DEATHKNIGHT", "MONK" },
    profession = { "ALCHEMY", "BLACKSMITHING", "ENGINEERING", "LEATHERWORKING", "TAILORING", "HERBALISM",
        "FISHING", "COOKING", "FIRST_AID", "JEWELCRAFTING", "INSCRIPTION", "ARCHAEOLOGY", "RIDING" },
    event = { "WINTER_VEIL", "HARVEST_FESTIVAL", "CHILDRENS_WEEK", "LOVE_IS_IN_THE_AIR", "PILGRIMS_BOUNTY",
        "NOBLEGARDEN", "BREWFEST", "MIDSUMMER", "LUNAR_FESTIVAL", "DARKMOON_FAIRE", "DAY_OF_THE_DEAD",
        "SEASONAL", "HALLOWS_END" },
}
local groupOf = {}
for group, names in pairs(SORT_GROUPS) do
    for _, name in ipairs(names) do groupOf[name] = group end
end

-- sort number -> Enum.sortKeys name, made on the first negative sort asked.
local sortNames

function Q.Sort(quest)
    local QuestDB = Entity("Quest")
    if not (QuestDB.zoneOrSort and QuestDB.Exists(quest)) then return nil end
    local sort = QuestDB.zoneOrSort(quest)
    if type(sort) ~= "number" or sort >= 0 then return sort end
    if not sortNames then
        local enum = Enum()
        local keys = enum and enum.sortKeys
        sortNames = {}
        for name, value in pairs(type(keys) == "table" and keys or {}) do sortNames[value] = name end
    end
    local name = sortNames[sort]
    return sort, name and groupOf[name], name
end

-- The quest index ------------------------------------------------------------

-- Built on the first QuestUses or Followups call, by one walk of every quest:
--   uses[item] = { [quest] = { objective = true, provided = true, needed = true } }
--   follow[quest] = { [quest that needs it first] = true }
-- false when the data has no list of every quest (Quest.GetAllIds).
local index

local function Walk()
    if index ~= nil then return index end
    local Quest = Entity("Quest")
    local ids = Quest.GetAllIds and Quest.GetAllIds()
    if type(ids) ~= "table" then
        index = false
        return index
    end
    local uses, follow = {}, {}
    local function Use(item, quest, role)
        if type(item) ~= "number" or item <= 0 then return end
        uses[item] = uses[item] or {}
        uses[item][quest] = uses[item][quest] or {}
        uses[item][quest][role] = true
    end
    for _, quest in ipairs(ids) do
        local objectives = List(Quest, "objectives", quest)
        for _, o in ipairs(objectives and type(objectives[3]) == "table" and objectives[3] or {}) do
            Use(type(o) == "table" and o[1], quest, "objective")
        end
        Use(Quest.sourceItemId and Quest.sourceItemId(quest), quest, "provided")
        for _, item in ipairs(List(Quest, "requiredSourceItems", quest) or {}) do Use(item, quest, "needed") end
        for _, field in ipairs({ "preQuestGroup", "preQuestSingle" }) do
            for _, before in ipairs(List(Quest, field, quest) or {}) do
                -- (a negative ID in preQuestGroup is still the quest before)
                before = type(before) == "number" and abs(before) or 0
                if before > 0 then
                    follow[before] = follow[before] or {}
                    follow[before][quest] = true
                end
            end
        end
    end
    index = { uses = uses, follow = follow }
    return index
end

local ROLES = { "objective", "provided", "needed", "starts", "related" }

function I.QuestUses(id)
    local roles = {} -- quest -> role -> true
    local found = Walk()
    for quest, r in pairs(found and found.uses[id] or {}) do
        roles[quest] = {}
        for role in pairs(r) do roles[quest][role] = true end
    end
    local starts = I.StartQuest(id)
    if starts then
        roles[starts] = roles[starts] or {}
        roles[starts].starts = true
    end
    local related = ItemField("relatedQuests", id)
    for _, quest in ipairs(type(related) == "table" and related or {}) do
        roles[quest] = roles[quest] or { related = true }
    end
    local quests = {}
    for quest in pairs(roles) do quests[#quests + 1] = quest end
    if not quests[1] then return nil end
    table.sort(quests)
    local out = {}
    for _, quest in ipairs(quests) do
        for _, role in ipairs(ROLES) do
            if roles[quest][role] then out[#out + 1] = { quest = quest, role = role } end
        end
    end
    return out
end

-- (from Quest.GetAllIds being there, without walking: false too once a
-- walk found it gave no list)
function I.QuestUsesComplete()
    local Quest = Entity("Quest")
    return index ~= false and Quest ~= nil and type(Quest.GetAllIds) == "function"
end

function Q.Followups(quest)
    local found = Walk()
    local later = found and found.follow[quest]
    if not later then return nil end
    local out = {}
    for q in pairs(later) do out[#out + 1] = q end
    table.sort(out)
    return out
end

-- Vendors --------------------------------------------------------------------

function V.Sellers(id)
    local Item = Entity("Item")
    return Available() and Item.Exists(id) and Item.vendors(id) or nil
end

function V.Friendly(npc)
    return Entity("Npc").friendlyToFaction(npc)
end

function V.Name(npc)
    return Entity("Npc").name(npc)
end

function V.Title(npc)
    local NpcDB = Entity("Npc")
    return NpcDB.subName and NpcDB.subName(npc)
end

function V.Zone(npc)
    local NpcDB = Entity("Npc")
    return NpcDB.zoneID and NpcDB.zoneID(npc)
end

-- QuestieDB's spawns: { [area] = { { x, y }, ... } }, -1, -1 in a dungeon.
function V.Position(npc)
    local NpcDB = Entity("Npc")
    local spawns = NpcDB.spawns and NpcDB.spawns(npc)
    if type(spawns) ~= "table" then return nil end
    local area = V.Zone(npc)
    if not spawns[area or 0] then
        area = nil
        -- (the lowest area, for the same answer every time)
        for id in pairs(spawns) do
            if not area or id < area then area = id end
        end
    end
    local at = area and spawns[area][1]
    local x, y = at and at[1], at and at[2]
    if not (x and y and x >= 0 and y >= 0) then return area end
    return area, x, y
end

-- The flag bits differ by game flavor (VENDOR is 4 here, 128 from TBC on):
-- they are read by name from QuestieDB's Enum.npcFlags. Every bit there is
-- below 2^31, which bit.band keeps.
function V.HasFlag(npc, flag)
    local NpcDB = Entity("Npc")
    local enum = Enum()
    local bitValue = enum and enum.npcFlags and enum.npcFlags[flag]
    local flags = NpcDB.npcFlags and NpcDB.npcFlags(npc)
    if not bitValue or not flags then return nil end
    if bitValue == 0 then return flags == 0 end
    return band(flags, bitValue) ~= 0
end

Registry.Add("items", I)
Registry.Add("quests", Q)
Registry.Add("vendors", V)
Hub.Items.provider, Hub.Quests.provider, Hub.Vendors.provider = I, Q, V
