-- The rotation helper's recommendations (ns.Recommender, Adapters/): listened
-- to from login, or from the moment the helper loads, whether the overlay is
-- shown or not, so the recording (Record.lua) misses nothing. Each one goes
-- to the recording and to the overlay (ns.ShowRecommendation, HUD.lua), and
-- the tree the helper settled on is followed.
-- License: GPL-3.0-or-later.
local _, ns = ...
local L = ns.L
local Recommender, SpecProvider = ns.Recommender, ns.SpecProvider

local listening = false
local loggedIn = false
local lastTree -- the tree the helper reported at the last look

-- "on", "off" or "missing" (the helper is not loaded).
function ns.HelperState()
    if not Recommender.IsAvailable() then
        return "missing"
    end
    return TiboRoleBindDB[Recommender.OFF_SETTING] and "off" or "on"
end

local function OnRecommendation(display, spellID)
    -- The helper settles its tree a moment after login and when talents
    -- change: the keys that depend on the tree follow it.
    local tree = ns.DetectSpec()
    if tree ~= lastTree then
        lastTree = tree
        if not TiboRoleBindCharDB.spec then
            ns.RequestApply()
        end
    end
    -- By name: the helper's ID may be another rank than the one bound here.
    local name = spellID and ns.SpellName(spellID) or nil
    ns.RecordHint(display, name)
    ns.ShowRecommendation(display, name)
end

-- Starts or stops listening to match the setting. Safe to call at any time.
local function Sync()
    local want = ns.HelperState() == "on"
    if want and not listening then
        listening = Recommender.Subscribe(OnRecommendation)
    elseif listening and not want then
        Recommender.Unsubscribe(OnRecommendation)
        listening = false
        for _, display in ipairs(Recommender.DISPLAYS) do
            ns.ShowRecommendation(display, nil)
        end
    end
end

function ns.ToggleHelper()
    TiboRoleBindDB[Recommender.OFF_SETTING] = not TiboRoleBindDB[Recommender.OFF_SETTING] or nil
    Sync()
end

-- Passes a tree picked by hand to the helper.
function ns.TellHelperSpec(index)
    local _, class = UnitClass("player")
    local data = TiboRoleBindClassData[class]
    if not (data and data.specs and data.specs[index]) or ns.HelperState() ~= "on" then
        return
    end
    local taken = SpecProvider.SetSpec(ns.SpecKey(index))
    if taken == nil then
        return -- the helper offers no way to set one
    end
    ns.Say((taken and L["TiboRoleBind: Hekili Forever now uses %s too."]
        or L["TiboRoleBind: Hekili Forever has nothing for %s and was left as it was."]):format(ns.SpecName(index)))
end

-- At login every addon that loads at start is there; one that loads later
-- (on demand) is picked up when it does.
local watcher = CreateFrame("Frame")
watcher:RegisterEvent("PLAYER_LOGIN")
watcher:RegisterEvent("ADDON_LOADED")
watcher:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_LOGIN" then
        loggedIn = true
    end
    if loggedIn then
        Sync()
    end
end)
