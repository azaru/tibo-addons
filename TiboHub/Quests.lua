-- TiboHub: the quests that give an item, and what each asks for, from
-- a quest database addon (Providers/QuestieDB.lua today). Every
-- function but RaceMask answers nil while no provider is loaded; RaceMask
-- asks the registered provider even then. Errors of the provider's API are
-- not caught: a caller that wants them caught wraps the call in pcall.
-- Quests.provider is the provider registered for it (set by that provider's
-- file), for TiboHub.Registry's Status, Ok and AddonVersion.
-- License: GPL-3.0-or-later.
local Hub = TiboHub

local Quests = {}
Hub.Quests = Quests

-- (also Quests.Status(need), Quests.Ok(need), Quests.Version(): Registry.Surface)
local Live = Hub.Registry.Surface("quests", Quests)

-- Whether a provider is loaded.
function Quests.Available() return Quests.Ok() end

-- The quests that give item `id` (quest IDs), if any.
function Quests.Rewarding(id)
    local p = Live()
    if not p then return nil end
    return p.Rewarding(id)
end

-- Quest `quest`: { name, races, classes (masks: 0 or nil for any), requires
-- (its required level), questLevel, skill ({ skill line, value }, or nil),
-- rep ({ faction, value }, or nil), repeatable, raid }; nil when unknown.
function Quests.Get(quest)
    local p = Live()
    if not p then return nil end
    return p.Get(quest)
end

-- Whether a quest giver of `quest` is friendly to faction `faction` ("A" or
-- "H"); true too when its givers aren't NPCs or their side isn't known.
function Quests.OpenTo(quest, faction)
    local p = Live()
    if not p then return nil end
    return p.OpenTo(quest, faction)
end

-- The race mask quests ask for that race `raceId` (the game's race ID) has, if known.
function Quests.RaceMask(raceId)
    local p = Hub.Registry.Pick("quests")
    if not p then return nil end
    return p.RaceMask(raceId)
end
