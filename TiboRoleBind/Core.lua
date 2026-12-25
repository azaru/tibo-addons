-- Events, out-of-combat queue and the /trb command.
-- License: GPL-3.0-or-later.
local addonName, ns = ...

local L = ns.L
local PREFIX = "|cff66ccffTiboRoleBind|r: "
local function Print(msg)
    print(PREFIX .. msg)
end

-- What nobody asked for (a notice, the confirmation of a click) only goes to
-- the chat with the "Chat messages" setting on. Replies to a /trb
-- command, refusals and internal errors always do.
function ns.Say(text)
    if ns.opt.chat then
        print(text)
    end
end

local core = CreateFrame("Frame")
local pending = false      -- an apply is waiting for combat to end
local scheduled = false    -- an apply is waiting for the debounce timer
local lastWarning = nil
local applied = 0          -- binds set by the last apply
local everApplied = false  -- an apply has succeeded this session
local errors = {}          -- distinct internal errors seen this session

-- "A key changed" notice. Why the next apply was asked for: a spell or
-- talent event (spellTrigger, talentTrigger), or anything else (otherTrigger:
-- the window, a command, gear, a pet, entering the world). The notice only
-- goes out when it was a spell or talent event alone.
local spellTrigger, talentTrigger, otherTrigger = false, false, false
local lastRoles = nil      -- role -> resolved spell name (false: none) at the last apply
local quietUntil = 0       -- no notice while the world is still settling
local SPELL_EVENTS = {
    SPELLS_CHANGED = true, LEARNED_SPELL_IN_SKILL_LINE = true, UPDATE_SHAPESHIFT_FORMS = true,
    PLAYER_TALENT_UPDATE = true, ACTIVE_TALENT_GROUP_CHANGED = true, CHARACTER_POINTS_CHANGED = true,
    TRAIT_CONFIG_UPDATED = true,
}
-- Forever fires TRAIT_CONFIG_UPDATED for a spent talent point, not the other
-- two (Hekili's Forever build, Engine/Sim/Events.lua, "probe session W").
local TALENT_EVENTS = {
    PLAYER_TALENT_UPDATE = true, ACTIVE_TALENT_GROUP_CHANGED = true, CHARACTER_POINTS_CHANGED = true,
    TRAIT_CONFIG_UPDATED = true,
}

-- Internal errors go to the chat, once each: without this they are silent
-- unless the player has Lua errors switched on.
function ns.ReportError(where, message)
    message = where .. ": " .. tostring(message)
    for _, seen in ipairs(errors) do
        if seen == message then
            return
        end
    end
    errors[#errors + 1] = message
    print("|cffff5555TiboRoleBind error|r " .. message)
end

local function RowText(row)
    local entry = row.entry
    local role = entry.role .. (entry.target and (" @" .. entry.target) or "")
    local what
    if not row.key then
        what = "|cffff5555no key on this mouse|r"
    elseif not row.action then
        what = "|cffff5555empty|r"
    else
        what = row.action.name
    end
    return ("%s  |cffffd100%s|r  %s"):format(row.keyLabel, role, what)
end

-- Compares the roles that have a key with the last apply and prints one
-- line for each whose spell changed. SPELLS_CHANGED fires often and for
-- nothing, so only the comparison counts. A role that reads empty is only
-- announced after a talent event (a respec can really do that); otherwise
-- the old reading is kept, so a half-loaded spellbook does not announce
-- the spell "coming back" next time.
local function NoticeChanges(rows, announce, talent)
    local now, lines = {}, {}
    for _, row in ipairs(rows) do
        local role = row.entry.role
        if row.key and now[role] == nil then
            now[role] = row.action and row.action.name or false
            local old = lastRoles and lastRoles[role]
            if announce and old ~= nil and old ~= now[role] then
                local name = ns.UI and ns.UI.RoleName and ns.UI.RoleName(role) or role
                if row.action then
                    lines[#lines + 1] = L["%s (%s) now casts %s."]:format(row.keyLabel, name, row.action.name)
                elseif talent then
                    lines[#lines + 1] = L["%s (%s) now has no spell."]:format(row.keyLabel, name)
                else
                    now[role] = old
                end
            end
        end
    end
    lastRoles = now
    for _, line in ipairs(lines) do
        ns.Say(PREFIX .. line)
    end
end

local COMBAT_NOTICE = "in combat: binds will be applied when combat ends."

local function WarnEmpty(rows)
    local empty = {}
    for _, row in ipairs(rows) do
        if (not row.action or not row.key) and not row.entry.role:find("^extra_") then
            empty[#empty + 1] = row.entry.role .. (row.entry.target and ("@" .. row.entry.target) or "")
        end
    end
    local text = table.concat(empty, ", ")
    if text ~= lastWarning then
        lastWarning = text
        if text ~= "" then
            ns.Say(PREFIX .. "roles without a bind: " .. text .. ". Type /trb list for details.")
        end
    end
end

-- Binds cannot change in combat. Until the first apply of the session the
-- overlay still shows the plan, marked as waiting, so the player sees why
-- nothing works yet (for example after a /reload in the middle of a fight).
local function WaitForCombat()
    if not pending then
        ns.Say(PREFIX .. COMBAT_NOTICE)
    end
    pending = true
    if not everApplied then
        local ok, message = pcall(function() ns.UpdateHUD(ns.Plan(), true) end)
        if not ok then
            ns.ReportError("overlay", message)
        end
    end
    if ns.RefreshUI then
        ns.RefreshUI()
    end
end

local function ApplyNow()
    scheduled = false
    if InCombatLockdown() then
        WaitForCombat()
        return
    end
    pending = false
    local ok, rows = pcall(ns.ApplyBindings)
    if not ok then
        ns.ReportError("apply", rows)
        return
    end
    everApplied = true
    applied = 0
    for _, row in ipairs(rows) do
        if TiboRoleBindCharDB.enabled and row.key and row.action then
            applied = applied + 1
        end
    end
    NoticeChanges(rows, spellTrigger and not otherTrigger and TiboRoleBindCharDB.enabled and GetTime() >= quietUntil,
        talentTrigger)
    spellTrigger, talentTrigger, otherTrigger = false, false, false
    WarnEmpty(rows)
end

-- Never applies in combat; bursts of events collapse into one apply.
local function QueueApply()
    if InCombatLockdown() then
        WaitForCombat()
        return
    end
    if not scheduled then
        scheduled = true
        C_Timer.After(0.5, ApplyNow)
    end
end

-- Every request not made by a spell or talent event (see QueueApply).
local function RequestApply()
    otherTrigger = true
    QueueApply()
end
ns.RequestApply = function() RequestApply() end

-- A key with an `npcFirst` spell (Apply.lua) casts it only while the target
-- admits it: when the target's answer is no longer the one the keys were
-- built from, they are built again, at once (target changes come one at a
-- time, and a stale key could try the spell on a player). Never in combat:
-- the game forbids it, and the end of combat asks again. So after a Vanish
-- in a fight the key stays as the last target out of combat left it.
local function FollowTarget()
    if everApplied and not InCombatLockdown() and ns.NpcFirstChanged() then
        ApplyNow()
    end
end

local function CopyTable(source)
    local copy = {}
    for key, value in pairs(source) do
        copy[key] = type(value) == "table" and CopyTable(value) or value
    end
    return copy
end

-- Some systems report the wheel the other way round (macOS with natural
-- scrolling): with TiboRoleBindDB.invertWheel the two wheel buttons of every
-- mouse profile swap the key they listen to.
function ns.ApplyWheelSetting()
    local up, down = "MOUSEWHEELUP", "MOUSEWHEELDOWN"
    if TiboRoleBindDB.invertWheel then
        up, down = down, up
    end
    for _, mouse in pairs(ns.MICE) do
        for _, button in ipairs(mouse.buttons) do
            if button.id == "WHEEL_UP" then
                button.key = up
            elseif button.id == "WHEEL_DOWN" then
                button.key = down
            end
        end
    end
end

-- Replaces the saved template with the default one.
function ns.ResetTemplate()
    ns.SetAccountTemplate(ns.DefaultTemplate()) -- keeps a backup for undo
    ns.Say(ns.L["TiboRoleBind: key template reset to the default."] .. " "
        .. ns.L["You can undo this with Undo, in the Keyboard, Mouse and Share tabs."])
    RequestApply()
end

local function InitDB()
    TiboRoleBindDB = TiboRoleBindDB or {}
    local fresh = TiboRoleBindDB.template == nil
    TiboRoleBindDB.template = TiboRoleBindDB.template or CopyTable(ns.DEFAULT_TEMPLATE)
    -- Entries of a role that no longer exists (e.g. the old "racial") go.
    for index = #TiboRoleBindDB.template, 1, -1 do
        if not ns.ROLE_SET[TiboRoleBindDB.template[index].role] then
            table.remove(TiboRoleBindDB.template, index)
        end
    end
    if not ns.MICE[TiboRoleBindDB.mouse or ""] then
        TiboRoleBindDB.mouse = "G502X" -- none yet, or one this version no longer has
    end
    if not ns.KEYBOARDS[TiboRoleBindDB.keyboard or ""] then
        local locale = GetLocale()
        TiboRoleBindDB.keyboard = (locale == "esES" or locale == "esMX") and "ES_ISO"
            or locale == "frFR" and "FR_AZERTY" or locale == "deDE" and "DE_QWERTZ" or "US_ANSI"
    end
    if fresh then
        TiboRoleBindDB.template = ns.DefaultTemplate() -- the default for that keyboard
    end
    TiboRoleBindDB.calibration = TiboRoleBindDB.calibration or {}
    -- The account's own defaults, not ns.opt's: a character's copy of a
    -- group starts from these (Settings.lua).
    TiboRoleBindDB.minimap =TiboRoleBindDB.minimap or { shown = true, angle = 200 }
    if TiboRoleBindDB.mouseover == nil then
        TiboRoleBindDB.mouseover = true
    end
    if TiboRoleBindDB.hudMovement == nil then
        TiboRoleBindDB.hudMovement = true
    end
    ns.ApplyWheelSetting()
    -- Once: the old default "interrupt on focus" entry leaves Shift + wheel
    -- up, which zooms now, for Ctrl + wheel up when that one is free.
    if not TiboRoleBindDB.zoomFreed then
        TiboRoleBindDB.zoomFreed = true
        local old, taken
        for _, entry in ipairs(TiboRoleBindDB.template) do
            if entry.mouse == "WHEEL_UP" and entry.mod == "SHIFT-" and entry.role == "interrupt" and entry.target == "focus" then
                old = entry
            elseif entry.mouse == "WHEEL_UP" and entry.mod == "CTRL-" then
                taken = true
            end
        end
        if old and not taken then
            old.mod = "CTRL-"
        end
    end
    -- Once: the zoom became two roles on Shift + wheel. They are added where
    -- the wheel is in use and those two keys are free, the other way round
    -- when the player's own game keybinds there zoom that way.
    if not TiboRoleBindDB.zoomRoles then
        TiboRoleBindDB.zoomRoles = true
        local wheel, taken = false, false
        for _, entry in ipairs(TiboRoleBindDB.template) do
            local onWheel = entry.mouse == "WHEEL_UP" or entry.mouse == "WHEEL_DOWN"
            wheel = wheel or onWheel
            taken = taken or (onWheel and entry.mod == "SHIFT-") or entry.role == "zoom_in" or entry.role == "zoom_out"
        end
        if wheel and not taken then
            local ok, own = pcall(GetBindingAction, "SHIFT-MOUSEWHEELUP")
            local swapped = ok and own == "CAMERAZOOMOUT"
            table.insert(TiboRoleBindDB.template, { role = swapped and "zoom_out" or "zoom_in", mouse = "WHEEL_UP", mod = "SHIFT-" })
            table.insert(TiboRoleBindDB.template, { role = swapped and "zoom_in" or "zoom_out", mouse = "WHEEL_DOWN", mod = "SHIFT-" })
        end
    end
    -- Once: a template saved before the free slots existed gets them on
    -- their default keys, when those keys are still free. Only once, so a
    -- slot the player removes later stays removed.
    -- Again when free slots 7 to 15 (the Shift layer) were added.
    if not TiboRoleBindDB.extrasAdded or not TiboRoleBindDB.shiftSlotsAdded then
        TiboRoleBindDB.extrasAdded, TiboRoleBindDB.shiftSlotsAdded = true, true
        local hasRole, usedKey = {}, {}
        for _, entry in ipairs(TiboRoleBindDB.template) do
            hasRole[entry.role] = true
            usedKey[ns.ResolvedKey(entry) or ""] = true
        end
        for _, entry in ipairs(ns.DefaultTemplate()) do
            local key = ns.ResolvedKey(entry)
            if not hasRole[entry.role] and entry.role:find("^extra_") and key and not usedKey[key] then
                table.insert(TiboRoleBindDB.template, CopyTable(entry))
            end
        end
    end

    -- Once: a saved template that still has the old default places follows
    -- the two swaps of the default (builder / finisher on the thumb buttons,
    -- free slot 1 / utility on F and 4). A layout the player changed by hand
    -- does not match and is left alone.
    if not TiboRoleBindDB.layout2 then
        TiboRoleBindDB.layout2 = true
        local at = {}
        for _, entry in ipairs(TiboRoleBindDB.template) do
            at[entry.role .. ":" .. (entry.mod or "") .. (entry.mouse or entry.key)] = entry
        end
        local builder, finisher = at["builder:THUMB_FRONT"], at["finisher:THUMB_BACK"]
        if builder and finisher then
            builder.mouse, finisher.mouse = "THUMB_BACK", "THUMB_FRONT"
        end
        local slot, utility = at["extra_1:4"], at["utility:F"]
        if slot and utility then
            slot.key, utility.key = "F", "4"
        end
    end

    -- Once: the default layout gave the two buttons by the left click to the
    -- emergency defensive and free slot 2, and renumbered the free slots
    -- after them; a saved layout follows where it still had the old places.
    if not TiboRoleBindDB.layout3 then
        TiboRoleBindDB.layout3 = true
        ns.FollowDefaultMoves()
    end

    TiboRoleBindCharDB = TiboRoleBindCharDB or {}
    TiboRoleBindCharDB.overrides = TiboRoleBindCharDB.overrides or {}
    TiboRoleBindCharDB.macros = TiboRoleBindCharDB.macros or {}
    TiboRoleBindCharDB.gear = TiboRoleBindCharDB.gear or {}
    TiboRoleBindCharDB.hud = TiboRoleBindCharDB.hud or { shown = true }
    if TiboRoleBindCharDB.enabled == nil then
        TiboRoleBindCharDB.enabled = true
    end
    ns.InitSettingsScope()
end

-- Dual talent (level 40): the tree chosen by hand and what each role casts
-- are kept apart for each talent set; the keys, the free keys ("extra_")
-- and the overlay are shared. Forever has Retail's
-- C_SpecializationInfo.GetActiveSpecGroup (read in ForeverLevelingBiS and in
-- LibDualSpec's Forever branch; not yet seen in game with two sets).
function ns.TalentSet()
    local ok, set = pcall(function()
        return C_SpecializationInfo.GetActiveSpecGroup()
    end)
    return ok and type(set) == "number" and set or nil
end

local PER_SET = { "overrides", "macros" }

-- Takes the active set's part out of the character's settings.
local function TakeSetPart(db)
    local part = { spec = db.spec }
    for _, field in ipairs(PER_SET) do
        part[field] = {}
        for role, value in pairs(db[field]) do
            if not role:find("^extra_") then
                part[field][role] = value
                db[field][role] = nil
            end
        end
    end
    db.spec = nil
    return part
end

-- On a change of talent set, stores the old set's part and puts the new
-- one's in place (a set seen for the first time starts with none). True
-- when the set changed.
function ns.SyncTalentSet()
    local db, set = TiboRoleBindCharDB, ns.TalentSet()
    if not set or set == db.talentSet then
        return false
    end
    if db.talentSet then
        db.talentSets = db.talentSets or {}
        db.talentSets[db.talentSet] = TakeSetPart(db)
        local part = db.talentSets[set] or {}
        db.talentSets[set] = nil
        db.spec = part.spec
        for _, field in ipairs(PER_SET) do
            for role, value in pairs(part[field] or {}) do
                db[field][role] = value
            end
        end
        if db.spec then
            ns.TellHelperSpec(db.spec)
        end
    end
    db.talentSet = set
    return true
end

core:SetScript("OnEvent", function(_, event, arg1)
    if event ~= "ADDON_LOADED" and TiboRoleBindCharDB then
        local ok, message = pcall(ns.SyncTalentSet)
        if not ok then
            ns.ReportError("talent set", message)
        end
    end
    if event == "ADDON_LOADED" then
        if arg1 == addonName then
            InitDB()
        end
    elseif event == "PLAYER_LOGIN" then
        -- At once, not after the usual delay: on a /reload during a fight the
        -- game may still allow binds at this point.
        ns.UpdateMinimapButton() -- first: it must not depend on the apply
        ApplyNow()
    elseif event == "PLAYER_REGEN_ENABLED" then
        if pending then
            ApplyNow()
        end
        FollowTarget() -- the target may have changed in the fight
        if ns.RefreshUI then
            ns.RefreshUI() -- the window's combat notice
        end
    elseif event == "PLAYER_REGEN_DISABLED" then
        if ns.RefreshUI then
            ns.RefreshUI()
        end
    elseif event == "PLAYER_TARGET_CHANGED" then
        FollowTarget()
    elseif event == "UNIT_PET" then
        if arg1 == "player" then
            RequestApply() -- other players' pets do not matter
        end
    elseif event == "CVAR_UPDATE" then
        if arg1 == "ActionButtonUseKeyDown" or arg1 == "ACTION_BUTTON_USE_KEY_DOWN" then
            RequestApply()
        end
    elseif SPELL_EVENTS[event] then
        ns.ForgetTalentTabs()
        spellTrigger = true
        talentTrigger = talentTrigger or TALENT_EVENTS[event] or false
        QueueApply()
    else
        if event == "PLAYER_ENTERING_WORLD" then
            ns.ForgetTalentTabs() -- the talents may not have been there at login
            quietUntil = GetTime() + 5 -- the spellbook may still be filling in
        end
        RequestApply()
    end
end)

core:RegisterEvent("ADDON_LOADED")
core:RegisterEvent("PLAYER_LOGIN")
core:RegisterEvent("PLAYER_ENTERING_WORLD")
core:RegisterEvent("PLAYER_REGEN_ENABLED")
core:RegisterEvent("PLAYER_REGEN_DISABLED")
-- Not all of these are confirmed to exist in Forever; registering an unknown
-- event is an error, hence pcall.
for _, event in ipairs({
    "ACTIVE_TALENT_GROUP_CHANGED",
    "CHARACTER_POINTS_CHANGED",
    "PLAYER_TALENT_UPDATE",
    "TRAIT_CONFIG_UPDATED",
    "SPELLS_CHANGED",
    "LEARNED_SPELL_IN_SKILL_LINE",
    "UPDATE_SHAPESHIFT_FORMS",
    "UNIT_PET", -- pet abilities (Spell Lock) come and go with the pet
    "PLAYER_EQUIPMENT_CHANGED",
    "CVAR_UPDATE",
    "PLAYER_TARGET_CHANGED", -- the keys' `npcFirst` spells follow the target
}) do
    pcall(core.RegisterEvent, core, event)
end

-- Slash command ------------------------------------------------------------

local function List()
    local _, class = UnitClass("player")
    local mouse = ns.MICE[TiboRoleBindDB.mouse]
    Print(("%s, mouse: %s%s"):format(class, mouse and mouse.name or "?",
        TiboRoleBindCharDB.enabled and "" or "  |cffff5555(disabled)|r"))
    if not TiboRoleBindClassData[class] then
        Print("no spell data for this class yet.")
    end
    for _, row in ipairs(ns.Plan()) do
        print("  " .. RowText(row))
    end
end

local function ExternalSetup()
    local mouse = ns.MICE[TiboRoleBindDB.mouse]
    local any = false
    for _, button in ipairs(mouse.buttons) do
        if button.ghub then
            any = true
            print(("  %s -> %s"):format(button.label, button.key))
        end
    end
    if any then
        Print("assign the keys above in " .. (mouse.software or "the mouse software") .. ".")
    else
        Print("this mouse needs no external setup.")
    end
end

local function SetOverride(role, value)
    if not ns.ROLE_SET[role or ""] then
        Print("unknown role. Roles: " .. table.concat(ns.ROLES, ", "))
        return
    end
    if value == "none" then
        TiboRoleBindCharDB.overrides[role] = nil
        TiboRoleBindCharDB.macros[role] = nil
    elseif value and (value:match("^spell:%d+$") or value:match("^item:%d+$")) then
        TiboRoleBindCharDB.overrides[role] = value
    else
        Print("usage: /trb set <role> spell:<id> | item:<id> | none")
        return
    end
    Print(role .. " = " .. (TiboRoleBindCharDB.overrides[role] or "class default"))
    RequestApply()
end

local function SetMouse(id)
    id = id and id:upper()
    if not ns.MICE[id or ""] then
        local ids = {}
        for key in pairs(ns.MICE) do
            ids[#ids + 1] = key
        end
        table.sort(ids)
        Print("mouse profiles: " .. table.concat(ids, ", "))
        return
    end
    TiboRoleBindDB.mouse = id
    Print("mouse: " .. ns.MICE[id].name)
    RequestApply()
end

-- What /trb lists, in that order, as /tibo lists its own: { command, what
-- is typed after it, help (a locale key) }. Keep it with the commands below.
local COMMANDS = {
    { "", "", "opens or closes the window (/tiborolebind works too)" },
    { "list", "", "lists your keys and what each one casts" },
    { "welcome", "", "shows the welcome panel again" },
    { "apply", "", "applies the keys again" },
    { "on", "", "turns TiboRoleBind's keys on for this character" },
    { "off", "", "gives this character's keys back to your own keybinds" },
    { "set", "<role> spell:<id> | item:<id> | none",
        "puts a spell or an item on a role for this character; none goes back to the class default" },
    { "mouse", "<profile>", "picks your mouse; without one, lists the mice" },
    { "setup", "", "says which mouse buttons to assign in the mouse's own software" },
    { "hud", "", "shows or hides the overlay" },
    { "hud swap", "", "swaps the keyboard and mouse halves of the overlay" },
    { "minimap", "", "shows or hides the minimap button" },
    { "check", "", "shows what the game answers TiboRoleBind, to copy into a bug report" },
    { "debug", "", "prints the state of the keys and this session's internal errors" },
    { "record", "", "records the rotation helper's recommendations and your casts on this character, or stops and erases them" },
}

local function Help()
    print(L["|cff66ccffTiboRoleBind|r commands:"])
    for _, command in ipairs(COMMANDS) do
        local typed = command[1] .. (command[2] ~= "" and (" " .. command[2]) or "")
        print("  /trb" .. (typed ~= "" and (" " .. typed) or "") .. " - " .. L[command[3]])
    end
end

SLASH_TIBOROLEBIND1 = "/trb"
SLASH_TIBOROLEBIND2 = "/tiborolebind"
SlashCmdList.TIBOROLEBIND = function(msg)
    local cmd, a, b = msg:lower():match("^(%S*)%s*(%S*)%s*(%S*)")
    if cmd == "" then
        ns.ToggleUI()
    elseif cmd == "list" then
        List()
    elseif cmd == "welcome" then
        if ns.ShowWelcome then
            ns.ShowWelcome()
        end
    elseif cmd == "apply" then
        -- The reply to the command; WaitForCombat says it itself when it may.
        local said = ns.opt.chat and not pending
        RequestApply()
        if not InCombatLockdown() then
            Print("applying binds.")
        elseif not said then
            Print(COMBAT_NOTICE)
        end
    elseif cmd == "on" or cmd == "off" then
        TiboRoleBindCharDB.enabled = (cmd == "on")
        Print("binds " .. (TiboRoleBindCharDB.enabled and "enabled" or "disabled") .. " for this character.")
        RequestApply()
    elseif cmd == "set" then
        SetOverride(a, b)
    elseif cmd == "mouse" then
        SetMouse(a)
    elseif cmd == "check" then
        ns.ShowCheck()
    elseif cmd == "debug" then
        Print(("enabled=%s combat=%s pending=%s scheduled=%s binds=%d template=%d"):format(
            tostring(TiboRoleBindCharDB.enabled), tostring(InCombatLockdown()), tostring(pending), tostring(scheduled),
            applied, #ns.Template()))
        Print(("overlay: setting=%s %s"):format(tostring(TiboRoleBindCharDB.hud.shown), ns.HUDStatus()))
        Print(#errors == 0 and "no internal errors this session." or (#errors .. " internal error(s):"))
        for _, message in ipairs(errors) do
            print("  " .. message)
        end
    elseif cmd == "minimap" then
        Print("minimap button " .. (ns.ToggleMinimapButton() and "shown" or "hidden") .. ".")
    elseif cmd == "hud" and a == "swap" then
        Print("overlay order: " .. (ns.SwapHUD() and "mouse, keyboard" or "keyboard, mouse") .. ".")
    elseif cmd == "hud" then
        Print("overlay " .. (ns.ToggleHUD() and "shown" or "hidden") .. ".")
    elseif cmd == "record" then
        Print("recording of the rotation helper's recommendations and your casts " .. (ns.ToggleRecord() and "on" or "off (erased)")
            .. " for this character.")
    elseif cmd == "ghub" or cmd == "setup" then
        ExternalSetup()
    else
        Help()
    end
end
