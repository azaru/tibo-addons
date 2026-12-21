-- /trb check: asks the game the things TiboRoleBind relies on and shows the
-- answers in a window to copy from. Read-only; meant for bug reports and for
-- settling what the code could not verify outside the game.
-- License: GPL-3.0-or-later.
local _, ns = ...
local L = ns.L
local Kit = TiboKit
local UI = ns.UI

-- Asked while the addon files load: Roles.lua needs the class that early.
local _, classAtLoad = UnitClass("player")

local frame

-- "C_Spell.IsSpellUsable" -> the value at that path, or nil.
local function Lookup(path)
    local value = _G
    for part in path:gmatch("[^.]+") do
        value = type(value) == "table" and value[part] or nil
    end
    return value
end

-- Every result as text; a failing call becomes its error message.
local function Results(...)
    local texts = {}
    for index = 2, select("#", ...) do -- counts trailing and inner nils too
        texts[#texts + 1] = tostring((select(index, ...)))
    end
    if not ... then
        return "error: " .. tostring(texts[1])
    end
    return #texts > 0 and table.concat(texts, ", ") or "nothing"
end

local function Try(call, ...)
    return Results(pcall(call, ...))
end

local APIS = {
    "C_Spell.GetSpellLevelLearned", "C_Spell.IsSpellInRange", "C_Spell.IsSpellUsable",
    "C_Spell.GetSpellCooldownDuration", "C_Item.GetItemCooldown", "C_Item.IsUsableItem", "C_Spell.GetSpellSubtext", "C_SpellBook.IsSpellKnown", "C_SpellBook.FindSpellBookSlotForSpell",
    "GetNumSpecializations", "C_SpecializationInfo.GetSpecializationInfo", "GetTalentTabInfo",
    "GetBindingAction", "GetBindingKey", "IsShiftKeyDown", "IsMetaKeyDown", "IsMacClient", "SecureCmdOptionParse", "issecretvalue",
    "Settings.RegisterCanvasLayoutCategory", "AddonCompartmentFrame", "EventRegistry", "C_KeyBindings",
    "PET_ATTACK_TEXTURE", "PET_FOLLOW_TEXTURE", "LibStub",
    "C_LossOfControl.GetActiveLossOfControlDataCount", "C_LossOfControl.GetActiveLossOfControlData",
    "C_MountJournal.GetMountInfoByID", "GetCompanionInfo",
    "UnitExists", "UnitCanAttack", "UnitIsDead", "UnitIsPlayer", "UnitPlayerControlled",
}
local BINDINGS = { "MOVEFORWARD", "MOVEBACKWARD", "STRAFELEFT", "STRAFERIGHT", "TURNLEFT", "TURNRIGHT",
    "ACTIONBUTTON1", "CAMERAZOOMIN", "CAMERAZOOMOUT" }

local function Report()
    local lines = {}
    local function Add(name, value)
        lines[#lines + 1] = name .. ": " .. tostring(value)
    end
    local _, class = UnitClass("player")
    local data = TiboRoleBindClassData[class] or {}

    Add("TiboRoleBind", (C_AddOns and C_AddOns.GetAddOnMetadata and Try(C_AddOns.GetAddOnMetadata, "TiboRoleBind", "Version")) or "?")
    local language, chosen = TiboKit.Language() -- the texts', not the client's
    Add("client", Try(GetBuildInfo) .. " | locale " .. Try(GetLocale) .. " | texts " .. tostring(language)
        .. " (chosen: " .. tostring(chosen or "automatic") .. ") | project " .. tostring(WOW_PROJECT_ID))
    Add("class", tostring(class) .. " (at load: " .. tostring(classAtLoad) .. ") level " .. Try(UnitLevel, "player"))
    Add("combat", Try(InCombatLockdown))
    Add("keyboard", tostring(TiboRoleBindDB.keyboard) .. " | mouse " .. tostring(TiboRoleBindDB.mouse))

    local present, missing = {}, {}
    for _, path in ipairs(APIS) do
        local list = Lookup(path) ~= nil and present or missing
        list[#list + 1] = path
    end
    Add("present", table.concat(present, " "))
    Add("missing", #missing > 0 and table.concat(missing, " ") or "none")
    -- What the cursor holds as the command runs: typed holding a mount from
    -- the collection, it shows the form UI.CursorMount must read. Not tested
    -- in game.
    Add("cursor", Try(GetCursorInfo))

    -- The cooldown sweep of the overlay icons.
    local ok, cooldown = pcall(CreateFrame, "Cooldown", nil, UIParent, "CooldownFrameTemplate")
    Add("CooldownFrameTemplate", ok and cooldown and "yes" or ("no: " .. tostring(cooldown)))
    if ok and cooldown then
        Add("SetCooldownFromDurationObject", cooldown.SetCooldownFromDurationObject and "yes" or "no")
        cooldown:Hide()
    end
    local probe = CreateFrame("Button")
    Add("OnReceiveDrag", pcall(probe.SetScript, probe, "OnReceiveDrag", function() end) and "accepted" or "refused")

    -- Talent trees and equipment, as the detection reads them.
    if GetNumSpecializations and C_SpecializationInfo and C_SpecializationInfo.GetSpecializationInfo then
        for index = 1, 3 do
            Add("tree " .. index, Try(function()
                local _, name, _, _, _, _, points = C_SpecializationInfo.GetSpecializationInfo(index)
                return name, points
            end))
        end
    end
    -- Where the talents really live: how many trait trees, and the points in each.
    if C_ClassTalents and C_ClassTalents.GetActiveConfigID and C_Traits and C_Traits.GetConfigInfo then
        Add("trait trees", Try(function()
            local config = C_ClassTalents.GetActiveConfigID()
            local parts = {}
            for _, tree in ipairs(C_Traits.GetConfigInfo(config).treeIDs) do
                local nodes, points = C_Traits.GetTreeNodes(tree), 0
                for _, node in ipairs(nodes) do
                    local info = C_Traits.GetNodeInfo(config, node)
                    points = points + (info.activeRank or info.currentRank or 0)
                end
                parts[#parts + 1] = tree .. ": " .. #nodes .. " nodes, " .. points .. " points"
            end
            return table.concat(parts, "; ")
        end))
    end
    Add(ns.Recommender.NAME .. " tree", ns.SpecProvider.Describe())
    -- The game's points per tab (Apply.lua), the tabs in the order they are
    -- matched to ClassData `specs`. Not tested in game.
    Add("talent tabs", ns.TabPointsText() .. " | specs " .. table.concat(data.specs or {}, ", "))
    Add("tree detected", tostring(ns.DetectSpec()) .. " | forced " .. tostring(TiboRoleBindCharDB.spec))
    Add("talent set", Try(function() return C_SpecializationInfo.GetActiveSpecGroup() end)
        .. " of " .. Try(GetNumSpecGroups) .. " | saved " .. tostring(TiboRoleBindCharDB.talentSet))
    for _, kind in ipairs(data.gear or {}) do
        Add("gear " .. kind, tostring(ns.DetectGear(kind)) .. " | forced " .. tostring(TiboRoleBindCharDB.gear[kind]))
    end
    if GetNumShapeshiftForms then
        Add("forms", Try(GetNumShapeshiftForms))
    end
    -- What the `npcFirst` keys read of the target (Apply.lua), and their
    -- answer. Not seen in game.
    Add("target exists, attackable, dead, player, controlled", Try(function()
        return UnitExists("target"), UnitCanAttack("player", "target"), UnitIsDead("target"),
            UnitIsPlayer("target"), UnitPlayerControlled("target")
    end) .. " | npcFirst " .. tostring(ns.NpcFirstState()))

    -- The player's own bindings and their display names.
    for _, command in ipairs(BINDINGS) do
        Add(command, Try(GetBindingKey, command) .. " | name " .. tostring(_G["BINDING_NAME_" .. command]))
    end
    local calibrated = {}
    for label, key in pairs(TiboRoleBindDB.calibration[TiboRoleBindDB.keyboard] or {}) do
        calibrated[#calibrated + 1] = label .. "=" .. tostring(key)
    end
    table.sort(calibrated)
    Add("calibrated keys", #calibrated > 0 and table.concat(calibrated, " ") or "none")

    -- What the spell calls answer for a spell the character has, and the
    -- level the game gives for one it does not have yet.
    local rows, bound, empty, covered = ns.Plan(), 0, 0, 0
    local sample
    for _, row in ipairs(rows) do
        if row.key and row.action then
            bound = bound + 1
            sample = sample or (row.action.kind == "spell" and row.action.clauses and row.action.clauses[1].name)
            covered = covered + (UI.GameCommand(row.entry) and 1 or 0)
        elseif row.key then
            empty = empty + 1
        end
    end
    Add("plan", bound .. " keys with a spell, " .. empty .. " without, " .. covered .. " over a game keybind")
    -- What the keys without a spell do right now, overrides included: a key
    -- TiboRoleBind bound to nothing answers "CLICK TiboRoleBindIdle<n>:LeftButton".
    Add("empty keys", ns.idleStatus or "not applied yet")
    local shown = 0
    for _, row in ipairs(rows) do
        if row.key and not row.action and shown < 4 then
            shown = shown + 1
            Add("now on " .. row.key, Try(GetBindingAction, row.key, true))
        end
    end
    if sample then
        Add("IsSpellUsable(" .. sample .. ")", Try(C_Spell.IsSpellUsable, sample))
        if C_Spell.IsSpellInRange then
            Add("IsSpellInRange", Try(C_Spell.IsSpellInRange, sample, "target"))
        end
        if C_Spell.GetSpellCooldownDuration then
            Add("GetSpellCooldownDuration", Try(function()
                return type(C_Spell.GetSpellCooldownDuration(sample))
            end))
        end
    end
    -- What the recording may read of a loss of control: only whether each
    -- field is secret, never the value. The check runs out of combat, so
    -- this mostly shows count 0; startTime was seen secret in combat.
    local loss = C_LossOfControl
    if loss and loss.GetActiveLossOfControlDataCount and loss.GetActiveLossOfControlData then
        local function Kind(value)
            if issecretvalue and issecretvalue(value) then
                return "secret"
            end
            return "plain " .. type(value)
        end
        Add("loss of control", Try(function()
            local count = loss.GetActiveLossOfControlDataCount()
            if Kind(count) ~= "plain number" then
                return "count " .. Kind(count)
            end
            local text = "count " .. count
            if count > 0 then
                local data = loss.GetActiveLossOfControlData(1)
                if Kind(data) ~= "plain table" then
                    return text .. " | first " .. Kind(data)
                end
                local fields = {}
                for _, field in ipairs({ "startTime", "duration", "locType", "spellID" }) do
                    fields[#fields + 1] = field .. " " .. Kind(data[field])
                end
                text = text .. " | first: " .. table.concat(fields, ", ")
            end
            return text
        end))
    end
    -- Spells taken as known that the game says come at a higher level.
    local early, mine = {}, UnitLevel("player")
    for key, spell in pairs(data.spells or {}) do
        local level = C_Spell.GetSpellLevelLearned and C_Spell.GetSpellLevelLearned(spell.id)
        if type(level) == "number" and mine and level > mine then
            if ns.IsKnown(spell.id) then
                early[#early + 1] = key .. " (" .. level .. ")"
            end
            -- Which check takes a spell of a higher level as known.
            local sources = ns.KnownSources(spell.id)
            if sources:find("true", 1, true) or sources:find("book %d") or sources:find("name %d") then
                Add("above level " .. key, sources)
            end
        end
    end
    table.sort(early)
    Add("known above your level", #early > 0 and table.concat(early, ", ") or "none")
    local shown = 0
    for key, spell in pairs(data.spells or {}) do
        if shown < 4 and not spell.talent and not ns.IsKnown(spell.id) and C_Spell.GetSpellLevelLearned then
            shown = shown + 1
            Add("level of " .. key .. " (" .. spell.id .. ")", Try(C_Spell.GetSpellLevelLearned, spell.id))
        end
    end

    -- Other addons TiboRoleBind talks to.
    Add(ns.Recommender.NAME, ns.HelperState() .. " | " .. ns.Recommender.Describe())
    local skins = TiboHub.Skins.Status()
    Add(skins and skins.key or "skins", tostring(TiboHub.Skins.Ok())
        .. " | LibDataBroker " .. tostring(LibStub and LibStub("LibDataBroker-1.1", true) ~= nil))
    Add("overlay", ns.HUDStatus())
    return table.concat(lines, "\n")
end

-- Out of combat only: in a fight some answers are hidden from addons. The
-- kit's window of text to copy (dragged, closed by Esc or its X, kept on
-- the screen and where it was left, scrolling), above the main window.
function ns.ShowCheck()
    if InCombatLockdown() then
        print(L["TiboRoleBind: run the check out of combat."])
        return
    end
    if not frame then
        frame = Kit.TextWindow("TiboRoleBindCheckFrame", { width = 640, height = 520,
            title = L["TiboRoleBind check"], icon = UI.ICON })
    end
    local ok, report = pcall(Report)
    frame:ShowText(ok and report or ("check failed: " .. tostring(report)), nil,
        L["All of the text is selected: press Ctrl+C (Cmd+C on macOS) to copy it."])
end
