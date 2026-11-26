-- General tab: per-character and account settings.
-- License: GPL-3.0-or-later.
local _, ns = ...
local L = ns.L
local UI = ns.UI
local C_EDGE, C_GOLD, C_MUTED, C_PANEL, C_TEXT = UI.C_EDGE, UI.C_GOLD, UI.C_MUTED, UI.C_PANEL, UI.C_TEXT
local WIDTH = UI.WIDTH
local settingRows = UI.settingRows
local FlatButton, Skin, Text = UI.FlatButton, UI.Skin, UI.Text

-- General tab ----------------------------------------------------------------

-- Two cards of settings. Each row: label, button showing the current value,
-- and a line of help. `read` returns the button text and whether it is "on".
local ROW = 32 -- height of a setting row; fourteen rows and two cards fit the page
local function CreateGeneralPage(page)
    local sections = {
        { "This character", {
            { "Keybinds", "RoleBind's keys work on this character. Off gives every key back to your own bindings.",
                function() return RoleBindCharDB.enabled and L["On"] or L["Off"], RoleBindCharDB.enabled end,
                function()
                    RoleBindCharDB.enabled = not RoleBindCharDB.enabled
                    ns.RequestApply()
                end },
            { "On-screen overlay", "The icons that show what each key casts while you play.",
                function() return RoleBindCharDB.hud.shown and L["Shown"] or L["Hidden"], RoleBindCharDB.hud.shown end,
                function() ns.ToggleHUD() end },
            { "Overlay position", "Puts the overlay back under the middle of the screen. You move it by dragging its \"RoleBind\" label.",
                function() return L["Reset position"], false end,
                function() ns.ResetHUDPosition() end },
        } },
        { "Whole account", {
            { "Overlay order", "Which group is drawn on the left. Mouse first suits a left-handed mouse.",
                function()
                    return RoleBindDB.hudMouseFirst and L["Mouse, keyboard"] or L["Keyboard, mouse"], false
                end,
                function() ns.SwapHUD() end },
            { "Movement keys", "Draws your movement keys on the overlay as dim empty cells, so you can see where your hand rests.",
                function() return RoleBindDB.hudMovement and L["Shown"] or L["Hidden"], RoleBindDB.hudMovement end,
                function() ns.ToggleHUDMovement() end },
            { "Overlay size", "How big the overlay is drawn on screen.",
                function() return ("%.0f %%"):format((RoleBindDB.hudScale or 1) * 100), false end,
                function() ns.CycleHUDScale() end },
            { "Overlay opacity", "How see-through the overlay is. Lower values keep it out of the way.",
                function() return ("%.0f %%"):format((RoleBindDB.hudAlpha or 1) * 100), false end,
                function() ns.CycleHUDAlpha() end },
            { "Only in combat", "Hides the overlay until a fight starts, and again when it ends.",
                function() return RoleBindDB.hudCombatOnly and L["On"] or L["Off"], RoleBindDB.hudCombatOnly end,
                function() ns.ToggleHUDCombatOnly() end },
            { "Hekili Forever", "The overlay rings the key Hekili Forever recommends: blue rotation, red interrupt, green defensive. Needs that addon.",
                function()
                    local state = ns.HekiliState()
                    return state == "missing" and L["Not installed"] or state == "on" and L["On"] or L["Off"], state == "on"
                end,
                function() ns.ToggleHekili() end },
            { "Cursor first", "Interrupts, long control and friendly spells go to the unit under the cursor when there is one, and to your target otherwise.",
                function() return RoleBindDB.mouseover and L["On"] or L["Off"], RoleBindDB.mouseover end,
                function()
                    RoleBindDB.mouseover = not RoleBindDB.mouseover
                    ns.RequestApply()
                end },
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

    local y = 0
    for _, section in ipairs(sections) do
        local rows = section[2]
        local card = CreateFrame("Frame", nil, page)
        card:SetSize(WIDTH - 40, 40 + #rows * ROW)
        card:SetPoint("TOPLEFT", 0, -y)
        Skin(card, C_PANEL, C_EDGE)
        local title = Text(card, "GameFontNormal", C_GOLD)
        title:SetPoint("TOPLEFT", 14, -12)
        title:SetText(L[section[1]])
        for index, def in ipairs(rows) do
            local top = 38 + (index - 1) * ROW
            local label = Text(card, "GameFontHighlightSmall", C_TEXT)
            label:SetPoint("TOPLEFT", 14, -(top + 5))
            label:SetText(L[def[1]])
            local button = FlatButton(card, 200, "", function()
                def[4]()
                UI.Refresh()
            end)
            button:SetPoint("TOPLEFT", 190, -top)
            local help = Text(card, "GameFontHighlightSmall", C_MUTED)
            help:SetPoint("TOPLEFT", 404, -(top - 1))
            help:SetWidth(WIDTH - 40 - 404 - 14)
            help:SetJustifyH("LEFT")
            help:SetText(L[def[2]])
            settingRows[#settingRows + 1] = { button = button, read = def[3] }
        end
        y = y + 40 + #rows * ROW + 12
    end
end
UI.CreateGeneralPage = CreateGeneralPage
