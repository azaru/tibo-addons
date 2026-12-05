local _, ns = ...

-- QuestieDB (its ItemDB, QuestDB, NpcDB and LibQuestieDB globals) as three
-- of the addon's sources, the only file that reads it:
--   ns.Catalog      the game's items: their IDs, names and required levels
--   ns.QuestSource  the quests that give an item, and what each asks for
--   ns.VendorSource the NPCs that sell an item, and who they are
-- Another quest database would fill the same three tables in a file of its
-- own. `provider` describes the addon for TiboKit.Data.Registry (its state,
-- its version). Every function answers nil (or false) without the addon.

local band = bit.band
local Registry = TiboKit.Data.Registry

local provider = { key = "QuestieDB", name = "QuestieDB" }
function provider.Api()
    return ItemDB ~= nil and QuestDB ~= nil and NpcDB ~= nil and ItemDB or nil
end

local function Available() return Registry.Ok(provider) end
local function Version() return Registry.AddonVersion(provider) end

---------------------------------------------------------------- the item catalog

local Catalog = { provider = provider, Available = Available, Version = Version }
ns.Catalog = Catalog

-- Every item ID the data knows (a new list each call), or false without it.
function Catalog.Ids()
    return Available() and ItemDB.GetAllIds()
end

-- Item `id`'s name, if the data has it.
function Catalog.Name(id)
    return ItemDB and ItemDB.Exists(id) and ItemDB.name(id)
end

-- The level item `id` asks for, if the data has it.
function Catalog.RequiredLevel(id)
    return Available() and ItemDB.Exists(id) and ItemDB.requiredLevel(id)
end

---------------------------------------------------------------- quests

local QuestSource = { provider = provider, Available = Available, Version = Version }
ns.QuestSource = QuestSource

-- The quests that give item `id` (quest IDs), if any.
function QuestSource.Rewarding(id)
    return Available() and ItemDB.Exists(id) and ItemDB.questRewards(id)
end

-- Quest `quest`: { name, races, classes (masks: 0 or nil for any), requires
-- (its required level), questLevel, skill ({ skill line, value }, or nil),
-- rep ({ faction, value }, or nil), repeatable, raid }; nil when unknown.
function QuestSource.Get(quest)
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

-- Whether a quest giver of `quest` is friendly to faction `faction` ("A" or
-- "H"); true too when its givers aren't NPCs or their side isn't known.
function QuestSource.OpenTo(quest, faction)
    local starts = QuestDB.startedBy(quest)
    local npcs = type(starts) == "table" and starts[1]
    if type(npcs) ~= "table" or not npcs[1] then return true end
    for _, npc in ipairs(npcs) do
        local friendly = NpcDB.friendlyToFaction(npc)
        if not friendly or friendly:find(faction, 1, true) then return true end
    end
    return false
end

-- The race mask quests ask for that race `raceId` (the game's race ID) has, if known.
function QuestSource.RaceMask(raceId)
    local masks = LibQuestieDB and LibQuestieDB.Enum and LibQuestieDB.Enum.raceMaskById
    return masks and masks[raceId]
end

---------------------------------------------------------------- vendors

local VendorSource = { provider = provider, Available = Available, Version = Version }
ns.VendorSource = VendorSource

-- The NPCs that sell item `id`, if any.
function VendorSource.Sellers(id)
    return Available() and ItemDB.Exists(id) and ItemDB.vendors(id)
end

-- The sides NPC `npc` is friendly to ("A", "H", "AH"), or nil when not known.
function VendorSource.Friendly(npc)
    return NpcDB.friendlyToFaction(npc)
end

function VendorSource.Name(npc)
    return NpcDB.name(npc)
end

-- NPC `npc`'s title ("Armor Merchant"), if the data has titles.
function VendorSource.Title(npc)
    return NpcDB.subName and NpcDB.subName(npc)
end

-- NPC `npc`'s zone (an area ID), if the data has zones.
function VendorSource.Zone(npc)
    return NpcDB.zoneID and NpcDB.zoneID(npc)
end
