-- General tab: per-character and account settings, except the overlay looks.
-- License: GPL-3.0-or-later.
local _, ns = ...
local L = ns.L
local UI = ns.UI

-- General tab ----------------------------------------------------------------

-- Two cards of settings (UI.SettingsCards). What the overlay looks like is
-- in the Visuals tab.
local ROW = 32 -- height of a setting row
-- One button per modifier: the one the second layer is on is lit.
local function LayerToggles()
    local toggles = {}
    for index, def in ipairs(ns.HUD_MODIFIERS) do
        toggles[index] = { function() return def[2], ns.LayerModifier() == def[1] end,
            function()
                if def[1] ~= ns.LayerModifier() then
                    ns.SetLayerModifier(def[1])
                    print(L["RoleBind: the second layer is now on %s."]:format(def[2]) .. " "
                        .. L["You can undo this in the Share tab (Restore previous layout)."])
                    ns.RequestApply()
                end
            end }
    end
    return toggles
end

local function CreateGeneralPage(page)
    local sections = {
        { "This character", {
            { "Keybinds", "RoleBind's keys work on this character. Off gives every key back to your own bindings.",
                function() return RoleBindCharDB.enabled and L["On"] or L["Off"], RoleBindCharDB.enabled end,
                function()
                    RoleBindCharDB.enabled = not RoleBindCharDB.enabled
                    ns.RequestApply()
                end },
        } },
        { "Whole account", {
            { "Hekili Forever", "The overlay rings the key Hekili Forever recommends: blue rotation, red interrupt, green defensive. Needs that addon.",
                function()
                    local state = ns.HekiliState()
                    return state == "missing" and L["Not installed"] or state == "on" and L["On"] or L["Off"], state == "on"
                end,
                function() ns.ToggleHekili() end },
            { "Key calibration", "For keys RoleBind cannot name by itself (Ñ, punctuation, the AZERTY number row): they are drawn dark. Opens the keyboard to teach them.",
                function() return L["Calibrate keys"], false end,
                function() UI.StartCalibration() end },
            { "Cursor first", "Interrupts, long control and friendly spells go to the unit under the cursor when there is one, and to your target otherwise.",
                function() return RoleBindDB.mouseover and L["On"] or L["Off"], RoleBindDB.mouseover end,
                function()
                    RoleBindDB.mouseover = not RoleBindDB.mouseover
                    ns.RequestApply()
                end },
            { "Chained spells", "One key can cast a spell that skips the global cooldown before its own (Judgement before Holy Strike). Off, each of those spells has its own key.",
                function() return RoleBindDB.noChain and L["Off"] or L["On"], not RoleBindDB.noChain end,
                function()
                    RoleBindDB.noChain = not RoleBindDB.noChain or nil
                    ns.RequestApply()
                end },
            { "Second layer", "The modifier of the second set of keys (free slots 7 to 15 and the mount). Changing it moves those keys to the new one.",
                toggles = LayerToggles() },
            { "Upcoming spells", "The Roles tab says which spell takes a role over next and at what level.",
                function() return RoleBindDB.hideNext and L["Hidden"] or L["Shown"], not RoleBindDB.hideNext end,
                function() RoleBindDB.hideNext = not RoleBindDB.hideNext or nil end },
            { "Mouse wheel", "Inverted swaps wheel up and wheel down, for systems that scroll the other way round (macOS natural scrolling).",
                function() return RoleBindDB.invertWheel and L["Inverted"] or L["Normal"], RoleBindDB.invertWheel end,
                function()
                    RoleBindDB.invertWheel = not RoleBindDB.invertWheel
                    ns.ApplyWheelSetting()
                    ns.RequestApply()
                end },
            { "Minimap button", "Left-click opens this window; right-click shows or hides the overlay.",
                function() return RoleBindDB.minimap.shown and L["Shown"] or L["Hidden"], RoleBindDB.minimap.shown end,
                function() ns.ToggleMinimapButton() end },
            { "Key template", "Puts every role back on its default key, for all characters. Your own layout is lost.",
                function()
                    return UI.templateArmed and L["Click again to confirm"] or L["Reset to default"], UI.templateArmed
                end,
                function()
                    if UI.templateArmed then
                        ns.ResetTemplate()
                    end
                    UI.templateArmed = not UI.templateArmed
                end },
        } },
    }

    UI.SettingsCards(page, sections, ROW)
end
UI.CreateGeneralPage = CreateGeneralPage
