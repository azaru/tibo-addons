-- General tab: per-character and account settings, except the overlay looks.
-- License: GPL-3.0-or-later.
local _, ns = ...
local L = ns.L
local UI = ns.UI

-- General tab ----------------------------------------------------------------

-- Three cards of settings in two columns (UI.SettingsCard), the kit's look
-- card last (UI.LookCard), and under them the game keybinds TiboRoleBind
-- covers. What the overlay looks like is in the Visuals tab.
-- One button per modifier: the one the second layer is on is lit.
local function LayerToggles()
    local toggles = {}
    for index, def in ipairs(ns.HUD_MODIFIERS) do
        toggles[index] = { function() return def[2], ns.LayerModifier() == def[1] end,
            function()
                if def[1] ~= ns.LayerModifier() then
                    ns.SetLayerModifier(def[1])
                    ns.Say(L["TiboRoleBind: the second layer is now on %s."]:format(def[2]) .. " "
                        .. L["You can undo this with Undo, in the Keyboard, Mouse and Share tabs."])
                    ns.RequestApply()
                end
            end }
    end
    return toggles
end

local function CreateGeneralPage(page)
    local half = (UI.WIDTH - 40 - 12) / 2
    local left = UI.SettingsCard(page, 0, 0, half, "This character", {
        { "Keybinds", "TiboRoleBind's keys work on this character. Off gives every key back to your own bindings.",
            function() return TiboRoleBindCharDB.enabled and L["On"] or L["Off"], TiboRoleBindCharDB.enabled end,
            function()
                TiboRoleBindCharDB.enabled = not TiboRoleBindCharDB.enabled
                ns.RequestApply()
            end },
    })
    left = left + 12 + UI.SettingsCard(page, 0, left + 12, half, "Keys (whole account)", {
        { "Cursor first", "Interrupts, long control and friendly spells go to the unit under the cursor when there is one, and to your target otherwise.",
            function() return TiboRoleBindDB.mouseover and L["On"] or L["Off"], TiboRoleBindDB.mouseover end,
            function()
                TiboRoleBindDB.mouseover = not TiboRoleBindDB.mouseover
                ns.RequestApply()
            end },
        { "Chained spells", "One key can cast a spell that skips the global cooldown before its own (Judgement before Holy Strike). Off, each of those spells has its own key.",
            function() return TiboRoleBindDB.noChain and L["Off"] or L["On"], not TiboRoleBindDB.noChain end,
            function()
                TiboRoleBindDB.noChain = not TiboRoleBindDB.noChain or nil
                ns.RequestApply()
            end },
        { "Second layer", "The modifier of the second set of keys (free slots 9 to 15 and the mount). Changing it moves those keys to the new one.",
            toggles = LayerToggles() },
        { "Empty keys", "Where the overlay shows a used key empty, it does nothing. Left to the game, your own keybind or the key's plain spell runs there.",
            toggles = {
                { function() return L["Do nothing"], not TiboRoleBindDB.keepEmptyKeys end,
                    function()
                        TiboRoleBindDB.keepEmptyKeys = nil
                        ns.RequestApply()
                    end },
                { function() return L["Left to the game"], TiboRoleBindDB.keepEmptyKeys end,
                    function()
                        TiboRoleBindDB.keepEmptyKeys = true
                        ns.RequestApply()
                    end },
            } },
        { "Keys with the overlay", "On, hiding the overlay also turns TiboRoleBind's keys off on that character, and showing it turns them on again.",
            function() return TiboRoleBindDB.keysFollowHUD and L["On"] or L["Off"], TiboRoleBindDB.keysFollowHUD end,
            function()
                TiboRoleBindDB.keysFollowHUD = not TiboRoleBindDB.keysFollowHUD or nil
                ns.RequestApply()
            end },
        { "Mouse wheel", "Inverted swaps wheel up and wheel down, for systems that scroll the other way round (macOS natural scrolling).",
            toggles = {
                { function() return L["Normal"], not TiboRoleBindDB.invertWheel end,
                    function()
                        if (TiboRoleBindDB.invertWheel or false) ~= false then
                            TiboRoleBindDB.invertWheel = false
                            ns.ApplyWheelSetting()
                            ns.RequestApply()
                        end
                    end },
                { function() return L["Inverted"], TiboRoleBindDB.invertWheel end,
                    function()
                        if (TiboRoleBindDB.invertWheel or false) ~= true then
                            TiboRoleBindDB.invertWheel = true
                            ns.ApplyWheelSetting()
                            ns.RequestApply()
                        end
                    end },
            } },
    })
    local right = UI.SettingsCard(page, half + 12, 0, half, "Addon (whole account)", {
        { "Hekili Forever", "The overlay rings the key Hekili Forever recommends: blue rotation, red interrupt, green defensive. Needs that addon.",
            function()
                -- (a missing addon in the colour of what is missing; the
                -- card paints the other states)
                local state = ns.HelperState()
                local text = state == "missing" and (UI.Hex(UI.C_EMPTY) .. L["Not installed"] .. "|r")
                    or state == "on" and L["On"] or L["Off"]
                return text, state == "on", state == "missing"
            end,
            function() ns.ToggleHelper() end },
        { "Upcoming spells", "The Roles tab says which spell takes a role over next and at what level.",
            function() return TiboRoleBindDB.hideNext and L["Hidden"] or L["Shown"], not TiboRoleBindDB.hideNext end,
            function() TiboRoleBindDB.hideNext = not TiboRoleBindDB.hideNext or nil end },
        { "Chat messages", "TiboRoleBind's own notices in the chat: a key that casts another spell, roles without a key, confirmations. Errors always show.",
            function() return TiboRoleBindDB.chat and L["Shown"] or L["Hidden"], TiboRoleBindDB.chat end,
            function() TiboRoleBindDB.chat = not TiboRoleBindDB.chat or nil end },
        { "Minimap button", "Left-click opens this window; right-click shows or hides the overlay.",
            function() return TiboRoleBindDB.minimap.shown and L["Shown"] or L["Hidden"], TiboRoleBindDB.minimap.shown end,
            function() ns.ToggleMinimapButton() end },
        { "Key calibration", "For keys TiboRoleBind cannot name by itself (Ñ, punctuation, the AZERTY number row): they are drawn dark. Opens the keyboard to teach them.",
            function() return L["Calibrate keys"], false end,
            function() UI.StartCalibration() end, action = true },
        { "Key template", "Puts every role back on its default key, for all characters. Undo brings your layout back.",
            function()
                return UI.templateArmed and L["Click again to confirm"] or L["Reset to default"], UI.templateArmed
            end,
            function()
                if UI.templateArmed then
                    ns.ResetTemplate()
                end
                UI.templateArmed = not UI.templateArmed
            end, action = true },
    })
    right = right + 12 + UI.LookCard(page, half + 12, right + 12, half)
    local y = math.max(left, right) + 12

    -- The player's own keybinds that sit on a key TiboRoleBind is using: they do
    -- nothing of their own while TiboRoleBind is on. Five columns of three (the
    -- help panel under it needs room for two lines); the rest is counted.
    local coveredHeight = 116
    local covered = UI.Card(page, UI.WIDTH - 40, coveredHeight, L["Game keybinds covered by TiboRoleBind"])
    covered:SetPoint("TOPLEFT", 0, -y)
    UI.HelpCard(page, "General", y + coveredHeight + 12, (page:GetHeight() or 572) - (y + coveredHeight + 12))
    local summary = UI.Text(covered, "GameFontHighlightSmall", UI.C_MUTED)
    summary:SetPoint("TOPLEFT", 14, -42)
    local cells = {}
    for index = 1, 15 do
        local cell = UI.Text(covered, "GameFontHighlightSmall")
        cell:SetPoint("TOPLEFT", 14 + math.floor((index - 1) / 3) * 180, -(62 + (index - 1) % 3 * 16))
        cell:SetWidth(174)
        cell:SetJustifyH("LEFT")
        cell:SetWordWrap(false)
        cells[index] = cell
    end
    local function UpdateCovered()
        -- Every key TiboRoleBind takes, with a spell or bound to nothing
        -- (ns.IdleKeys), that has a game keybind of the player's own.
        local lines, tags = {}, {}
        local rows = ns.Plan()
        local idleKeys, bound = ns.IdleKeys(rows)
        -- The short name of each key, as the rest of the window writes it.
        for _, row in ipairs(rows) do
            if row.key then
                local entry = row.entry
                tags[ns.BaseKey(row.key)] = entry.mouse and UI.ShortKey({ mouse = entry.mouse }) or nil
            end
        end
        local keys = {}
        for key in pairs(bound) do
            keys[#keys + 1] = key
        end
        table.sort(keys)
        for _, list in ipairs({ keys, TiboRoleBindDB.keepEmptyKeys and {} or idleKeys }) do
            for _, key in ipairs(list) do
                local command = UI.GameCommand({ key = key })
                if command then
                    local base, mods = ns.BaseKey(key)
                    lines[#lines + 1] = UI.Hex(UI.C_GOLD) .. UI.ShortKey({ key = mods .. (tags[base] or base) }) .. "|r  " .. command
                end
            end
        end
        local shown = math.min(#lines, #cells)
        for index, cell in ipairs(cells) do
            cell:SetText(lines[index] or "")
        end
        if #lines == 0 then
            summary:SetText(L["None of the keys TiboRoleBind uses has a game keybind of yours."])
        else
            summary:SetText(L["These do nothing on these keys while TiboRoleBind is on, and come back when it is off."]
                .. (#lines > shown and (" " .. L["%d more not shown."]:format(#lines - shown)) or ""))
        end
    end
    -- Rebuilt on every visit to the tab: the layout may have changed.
    page:SetScript("OnShow", UpdateCovered)
    UpdateCovered()
end
UI.CreateGeneralPage = CreateGeneralPage
