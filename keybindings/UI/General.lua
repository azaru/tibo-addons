-- General tab: per-character and account settings, except the overlay looks.
-- License: GPL-3.0-or-later.
local _, ns = ...
local L = ns.L
local UI = ns.UI

-- General tab ----------------------------------------------------------------

-- Three cards of settings in two columns (UI.SettingsCard), and under them
-- the game keybinds RoleBind covers. What the overlay looks like is in the
-- Visuals tab.
-- One button per modifier: the one the second layer is on is lit.
local function LayerToggles()
    local toggles = {}
    for index, def in ipairs(ns.HUD_MODIFIERS) do
        toggles[index] = { function() return def[2], ns.LayerModifier() == def[1] end,
            function()
                if def[1] ~= ns.LayerModifier() then
                    ns.SetLayerModifier(def[1])
                    ns.Say(L["RoleBind: the second layer is now on %s."]:format(def[2]) .. " "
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
        { "Keybinds", "RoleBind's keys work on this character. Off gives every key back to your own bindings.",
            function() return RoleBindCharDB.enabled and L["On"] or L["Off"], RoleBindCharDB.enabled end,
            function()
                RoleBindCharDB.enabled = not RoleBindCharDB.enabled
                ns.RequestApply()
            end },
    })
    left = left + 12 + UI.SettingsCard(page, 0, left + 12, half, "Keys (whole account)", {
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
        { "Second layer", "The modifier of the second set of keys (free slots 9 to 15 and the mount). Changing it moves those keys to the new one.",
            toggles = LayerToggles() },
        { "Empty keys", "Where the overlay shows a used key empty, it does nothing. Left to the game, your own keybind or the key's plain spell runs there.",
            toggles = {
                { function() return L["Do nothing"], not RoleBindDB.keepEmptyKeys end,
                    function()
                        RoleBindDB.keepEmptyKeys = nil
                        ns.RequestApply()
                    end },
                { function() return L["Left to the game"], RoleBindDB.keepEmptyKeys end,
                    function()
                        RoleBindDB.keepEmptyKeys = true
                        ns.RequestApply()
                    end },
            } },
        { "Keys with the overlay", "On, hiding the overlay also turns RoleBind's keys off on that character, and showing it turns them on again.",
            function() return RoleBindDB.keysFollowHUD and L["On"] or L["Off"], RoleBindDB.keysFollowHUD end,
            function()
                RoleBindDB.keysFollowHUD = not RoleBindDB.keysFollowHUD or nil
                ns.RequestApply()
            end },
        { "Mouse wheel", "Inverted swaps wheel up and wheel down, for systems that scroll the other way round (macOS natural scrolling).",
            toggles = {
                { function() return L["Normal"], not RoleBindDB.invertWheel end,
                    function()
                        if (RoleBindDB.invertWheel or false) ~= false then
                            RoleBindDB.invertWheel = false
                            ns.ApplyWheelSetting()
                            ns.RequestApply()
                        end
                    end },
                { function() return L["Inverted"], RoleBindDB.invertWheel end,
                    function()
                        if (RoleBindDB.invertWheel or false) ~= true then
                            RoleBindDB.invertWheel = true
                            ns.ApplyWheelSetting()
                            ns.RequestApply()
                        end
                    end },
            } },
    })
    local right = UI.SettingsCard(page, half + 12, 0, half, "Addon (whole account)", {
        { "Hekili Forever", "The overlay rings the key Hekili Forever recommends: blue rotation, red interrupt, green defensive. Needs that addon.",
            function()
                local state = ns.HelperState()
                return state == "missing" and L["Not installed"] or state == "on" and L["On"] or L["Off"], state == "on",
                    state == "missing"
            end,
            function() ns.ToggleHelper() end },
        { "Upcoming spells", "The Roles tab says which spell takes a role over next and at what level.",
            function() return RoleBindDB.hideNext and L["Hidden"] or L["Shown"], not RoleBindDB.hideNext end,
            function() RoleBindDB.hideNext = not RoleBindDB.hideNext or nil end },
        { "Chat messages", "RoleBind's own notices in the chat: a key that casts another spell, roles without a key, confirmations. Errors always show.",
            function() return RoleBindDB.chat and L["Shown"] or L["Hidden"], RoleBindDB.chat end,
            function() RoleBindDB.chat = not RoleBindDB.chat or nil end },
        { "Minimap button", "Left-click opens this window; right-click shows or hides the overlay.",
            function() return RoleBindDB.minimap.shown and L["Shown"] or L["Hidden"], RoleBindDB.minimap.shown end,
            function() ns.ToggleMinimapButton() end },
        { "Key calibration", "For keys RoleBind cannot name by itself (Ñ, punctuation, the AZERTY number row): they are drawn dark. Opens the keyboard to teach them.",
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
    local y = math.max(left, right) + 12

    -- The player's own keybinds that sit on a key RoleBind is using: they do
    -- nothing of their own while RoleBind is on. Five columns of four; the rest
    -- is counted.
    local covered = UI.Card(page, UI.WIDTH - 40, 132, L["Game keybinds covered by RoleBind"])
    covered:SetPoint("TOPLEFT", 0, -y)
    UI.HelpCard(page, "General", y + 132 + 12, (page:GetHeight() or 572) - (y + 132 + 12))
    local summary = UI.Text(covered, "GameFontHighlightSmall", UI.C_MUTED)
    summary:SetPoint("TOPLEFT", 14, -42)
    local cells = {}
    for index = 1, 20 do
        local cell = UI.Text(covered, "GameFontHighlightSmall")
        cell:SetPoint("TOPLEFT", 14 + math.floor((index - 1) / 4) * 180, -(62 + (index - 1) % 4 * 16))
        cell:SetWidth(174)
        cell:SetJustifyH("LEFT")
        cell:SetWordWrap(false)
        cells[index] = cell
    end
    local function UpdateCovered()
        -- Every key RoleBind takes, with a spell or bound to nothing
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
        for _, list in ipairs({ keys, RoleBindDB.keepEmptyKeys and {} or idleKeys }) do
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
            summary:SetText(L["None of the keys RoleBind uses has a game keybind of yours."])
        else
            summary:SetText(L["These do nothing on these keys while RoleBind is on, and come back when it is off."]
                .. (#lines > shown and (" " .. L["%d more not shown."]:format(#lines - shown)) or ""))
        end
    end
    -- Rebuilt on every visit to the tab: the layout may have changed.
    page:SetScript("OnShow", UpdateCovered)
    UpdateCovered()
end
UI.CreateGeneralPage = CreateGeneralPage
