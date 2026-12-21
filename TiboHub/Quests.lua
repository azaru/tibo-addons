-- TiboHub: the quests that give an item, what each asks for, its kind
-- (Sort) and the quests that need it first (Followups), from
-- a quest database addon (Providers/QuestieDB.lua today). Every
-- function but RaceMask and MaskAllows answers nil while no provider is
-- loaded; RaceMask asks the registered provider even then, and MaskAllows
-- needs none. Errors of the provider's API are
-- not caught: a caller that wants them caught wraps the call in pcall.
-- Quests.provider is the provider registered for it (set by that provider's
-- file), for TiboHub.Registry's Status, Ok and AddonVersion.
-- License: GPL-3.0-or-later.
local Hub = TiboHub

local floor = math.floor

local Quests = {}
Hub.Quests = Quests

-- (also Quests.Status(need), Quests.Ok(need), Quests.Version(), Quests.Statuses(need),
-- Quests.Provider(name): Registry.Surface)
local Live = Hub.Registry.Surface("quests", Quests)

-- Whether a provider is loaded.
function Quests.Available() return Quests.Ok() end

-- The quests that give item `id` (quest IDs), if any.
function Quests.Rewarding(id)
    local p = Live("Rewarding")
    if not p then return nil end
    return p.Rewarding(id)
end

-- Quest `quest`: { name, races, classes (masks: 0 or nil for any), requires
-- (its required level), questLevel, skill ({ skill line, value }, or nil),
-- rep ({ faction, value }, or nil), repeatable, raid, and, each nil when the
-- quest has none or the data doesn't know them:
--   exclusiveTo       quest IDs: doing one of them closes this quest
--   preQuestGroup     quest IDs that must all be done first; a negative ID
--                     must be done itself, a positive one or one of the
--                     quests exclusive to it
--   preQuestSingle    quest IDs: one of them must be done first
--   breadcrumbs       quest IDs of the optional quests that lead to this one
--   requiredMaxLevel  the highest level that can take it
--   requiredMaxRep    { faction, value }: the reputation it closes at
--   requiredRanks     { { skill line, value }, ... }: one of them is needed
-- }; nil when unknown.
function Quests.Get(quest)
    local p = Live("Get")
    if not p then return nil end
    return p.Get(quest)
end

-- Quest `quest`'s place in the quest log: its zone (an area ID, positive) or
-- its kind (negative), as the data gives it; nil when unknown. For a kind
-- the data names, also what it is: "class" (a class's quests), "profession"
-- (a profession's or a skill's: riding, first aid, cooking, fishing...),
-- "event" (a holiday's or the Darkmoon Faire's), or nil for any other kind
-- (reputation, battlegrounds, legendary...); and third, the data's own name
-- for the kind ("WARRIOR", "HERBALISM", "HALLOWS_END"...).
function Quests.Sort(quest)
    local p = Live("Sort")
    if not p then return nil end
    return p.Sort(quest)
end

-- The quests that need `quest` done first (in their preQuestGroup or
-- preQuestSingle), by quest ID; nil when none or the data can't list every
-- quest (Items.QuestUsesComplete says which). Not its child quests (childQuests), which are open only while
-- `quest` is in the log, not after it. The first call of a session walks
-- every quest (see Items.lua's header).
function Quests.Followups(quest)
    local p = Live("Followups")
    if not p then return nil end
    return p.Followups(quest)
end

-- Whether a quest giver of `quest` is friendly to faction `faction` ("A" or
-- "H"); true too when its givers aren't NPCs or their side isn't known.
function Quests.OpenTo(quest, faction)
    local p = Live("OpenTo")
    if not p then return nil end
    return p.OpenTo(quest, faction)
end

-- The race mask quests ask for that race `raceId` (the game's race ID) has, if known.
function Quests.RaceMask(raceId)
    local p = Hub.Registry.Pick("quests")
    if not p then return nil end
    return p.RaceMask(raceId)
end

-- Whether quest mask `mask` (Get's races or classes; nil or 0: anyone)
-- shares a bit with `value`, a mask of the same kind (RaceMask's, or a
-- class's bit). Arithmetic, not bit.band: races reach 2^32 and 2^33, which a
-- 32-bit band drops (Questie tests them by arithmetic too); exact to 2^53.
-- Not tested in game against a quest of the Skyborne races.
function Quests.MaskAllows(mask, value)
    if not mask or mask == 0 then return true end
    if not value then return false end
    while mask > 0 and value > 0 do
        if mask % 2 == 1 and value % 2 == 1 then return true end
        mask, value = floor(mask / 2), floor(value / 2)
    end
    return false
end
