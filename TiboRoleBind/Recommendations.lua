-- The rotation helper's recommendations (TiboHub.Rotation): listened to from
-- login, or from the moment the helper loads, whether the overlay is shown or
-- not, so the recording (Record.lua) misses nothing. Each one goes to the
-- recording and to the overlay (ns.ShowRecommendation, HUD.lua), and the tree
-- the helper settled on is followed. While listening, the keys of the last
-- apply (ns.BoundRows, Apply.lua) are given to the helper, so it can show them
-- beside its icons: they are override bindings, which it cannot find on the
-- action bars. Not tested in game.
--
-- The helper as the rest of TiboRoleBind asks it, over TiboHub.Rotation:
-- ns.Recommender, the recommendation source:
--   Key(), Name()         the helper's folder name, for /trb check, and its
--                         name for players: the one listened to, else the one
--                         to install
--   DISPLAYS              the display ids it reports: "Primary", "Defensives"
--                         and "Interrupts" (Record.lua writes them, the
--                         overlay colours are keyed by them)
--   OFF_SETTING           the key of the player's "off" switch, read through
--                         ns.opt (Settings.lua)
--   IsAvailable()         true when a helper is loaded and can be listened to
--   Subscribe(fn)         calls fn(displayId, spellID or nil) on every update of
--                         a display; true when it took. One subscriber.
--   Unsubscribe(fn)
--   RegisterButtons(name, scan), UnregisterButtons(name), ButtonsChanged():
--                         TiboHub.Rotation's button sources
--   Describe()            its own details, for /trb check
-- ns.SpecProvider, the talent tree the helper settled on:
--   CurrentSpecKey()      the tree as TiboRoleBind's key (ns.SpecKey), or nil
--   SetSpec(key)          true when the helper took the tree, false when it has
--                         nothing for it, nil when it offers no way to set one
--   Describe()            its own answer, unchanged, for /trb check
-- License: GPL-3.0-or-later.
local addonName, ns = ...
local L = ns.L
local Rotation = TiboHub.Rotation

local FEATURE = "rotation.Subscribe" -- what a helper must give (TiboHub.Has)
local Recommender = {
    Key = function() return (TiboHub.SourceKey(FEATURE)) or "rotation helper" end,
    Name = function() return select(2, TiboHub.SourceKey(FEATURE)) or L["a rotation helper"] end,
    DISPLAYS = Rotation.DISPLAYS,
    OFF_SETTING = "noHekili",
    IsAvailable = function() return (TiboHub.Has(FEATURE)) end,
    Subscribe = Rotation.Subscribe,
    Unsubscribe = Rotation.Unsubscribe,
    RegisterButtons = Rotation.RegisterButtons,
    UnregisterButtons = Rotation.UnregisterButtons,
    ButtonsChanged = Rotation.ButtonsChanged,
    Describe = function() return tostring(Rotation.Describe()) end,
}
local SpecProvider = {
    CurrentSpecKey = Rotation.Spec,
    SetSpec = Rotation.SetSpec,
    Describe = function() return tostring(Rotation.DescribeSpec()) end,
}
ns.Recommender, ns.SpecProvider = Recommender, SpecProvider

local listening = false
local giving = false -- the helper took our keys
local lastTree -- the tree ns.DetectSpec gave at the last look

-- "on", "off" or "missing" (the helper is not loaded).
function ns.HelperState()
    if not Recommender.IsAvailable() then
        return "missing"
    end
    return ns.opt[Recommender.OFF_SETTING] and "off" or "on"
end

local function OnRecommendation(display, spellID)
    -- The helper settles its tree a moment after login and when talents
    -- change: the keys that depend on the tree follow it. (A tree from the
    -- game changes with talent events, which apply anyway: Core.lua.)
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

-- The keys TiboRoleBind binds, for the helper: each spell a key casts (every
-- clause of it) and each item. Not the player's own macros, nor the game's
-- commands. Called by the helper whenever it reads buttons, in combat too.
local function ScanKeys(add)
    for _, row in ipairs(ns.BoundRows()) do
        local action = row.action
        if action.kind == "item" then
            add("item", action.id, row.key)
        elseif action.kind == "spell" then
            for _, clause in ipairs(action.clauses or { action }) do
                add("spell", clause.id, row.key)
            end
        end
    end
end

-- Called by every apply (Apply.lua): the helper reads the keys again.
function ns.HelperKeysChanged()
    if giving then
        Recommender.ButtonsChanged()
    end
end

-- Starts or stops listening to match the setting. Safe to call at any time.
local function Sync()
    local want = ns.HelperState() == "on"
    if want and not listening then
        listening = Recommender.Subscribe(OnRecommendation)
        giving = listening and Recommender.RegisterButtons(addonName, ScanKeys) == true
    elseif listening and not want then
        Recommender.Unsubscribe(OnRecommendation)
        if giving then
            Recommender.UnregisterButtons(addonName)
            giving = false
        end
        listening = false
        for _, display in ipairs(Recommender.DISPLAYS) do
            ns.ShowRecommendation(display, nil)
        end
    end
end

ns.SyncHelper = Sync

function ns.ToggleHelper()
    ns.opt[Recommender.OFF_SETTING] = not ns.opt[Recommender.OFF_SETTING] or nil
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
    ns.Say((taken and L["TiboRoleBind: %s now uses %s too."]
        or L["TiboRoleBind: %s has nothing for %s and was left as it was."]):format(Recommender.Name(),
        ns.SpecName(index)))
end

-- At login every addon that loads at start is there; one that loads later
-- (on demand) is picked up when it does.
local watcher = CreateFrame("Frame")
watcher:RegisterEvent("PLAYER_LOGIN")
watcher:SetScript("OnEvent", function()
    Sync()
    TiboHub.OnFeatures(addonName, function(changed)
        if changed[FEATURE] ~= nil then
            Sync()
        end
    end)
end)
