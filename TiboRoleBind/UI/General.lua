-- General tab: this character's settings, and the settings of the account
-- that a character can take as its own (Settings.lua), except the overlay
-- looks, which are in the Visuals tab.
-- License: GPL-3.0-or-later.
local _, ns = ...
local L = ns.L
local UI = ns.UI

-- General tab ----------------------------------------------------------------

-- Three cards of settings in two columns (UI.SettingsCard), the kit's look
-- card last (UI.LookCard), and under them the game keybinds TiboRoleBind
-- covers. What the overlay looks like is in the Visuals tab. In the Keys card
-- the rows above Second layer (four, five for a class with an `npcFirst`
-- spell), in the Addon card the first four, are the group this character can
-- take as its own; the rows after them are always the whole account's.
-- At any size of the window the two columns share the page's width, the
-- keybinds card and the help panel take all of it (its columns of keybinds
-- their size), and the help panel the rest of its height.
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

-- One button per group of settings (ns.SETTINGS_GROUPS): lit while this
-- character uses its own copy of the group.
local GROUP_LABELS = { behaviour = "Keys", overlay = "Overlay", addon = "Addon" }
local function ScopeToggles()
    local toggles = {}
    for index, group in ipairs(ns.SETTINGS_GROUPS) do
        toggles[index] = { function() return L[GROUP_LABELS[group]], ns.SettingsScope(group) end,
            function() ns.SetSettingsScope(group, not ns.SettingsScope(group)) end }
    end
    return toggles
end

local function CreateGeneralPage(page)
    local half = (UI.WIDTH - 40 - 12) / 2
    local left, character = UI.SettingsCard(page, 0, 0, half, "This character", {
        { "Keybinds", "TiboRoleBind's keys work on this character. Off gives every key back to your own bindings.",
            function() return TiboRoleBindCharDB.enabled and L["On"] or L["Off"], TiboRoleBindCharDB.enabled end,
            function()
                TiboRoleBindCharDB.enabled = not TiboRoleBindCharDB.enabled
                ns.RequestApply()
            end },
        { "Own settings", "Lit: this character's own copy of the group, started from the account's. Keys: the rows of Keys above Second layer. Overlay: the looks in the Visuals tab. Addon: the first four rows of Addon. Unlit: the account's.",
            toggles = ScopeToggles() },
    })
    -- The spell some keys cast first on an enemy NPC (Pick Pocket for a
    -- rogue): its switch only for a class whose table has one.
    local npcSpell = ns.NpcFirstSpell()
    local npcRow = npcSpell and {
        L["%s first"]:format(npcSpell),
        L["In stealth, your opener and strike keys cast %s first, in the same press, while your target is an enemy that is neither a player nor a player's pet. The keys follow your target out of combat only."]:format(npcSpell),
        function() return ns.opt.npcFirst and L["On"] or L["Off"], ns.opt.npcFirst end,
        function()
            ns.opt.npcFirst = not ns.opt.npcFirst or nil
            ns.RequestApply()
        end,
    }
    local keyRows = {
        { "Cursor first", "Interrupts, long control and friendly spells go to the unit under the cursor when there is one, and to your target otherwise.",
            function() return ns.opt.mouseover and L["On"] or L["Off"], ns.opt.mouseover end,
            function()
                ns.opt.mouseover = not ns.opt.mouseover
                ns.RequestApply()
            end },
        { "Chained spells", "One key can cast a spell that skips the global cooldown before its own (Judgement before Holy Strike). Off, each of those spells has its own key.",
            function() return ns.opt.noChain and L["Off"] or L["On"], not ns.opt.noChain end,
            function()
                ns.opt.noChain = not ns.opt.noChain or nil
                ns.RequestApply()
            end },
        { "Empty keys", "Where the overlay shows a used key empty, it does nothing. Left to the game, your own keybind or the key's plain spell runs there.",
            toggles = {
                { function() return L["Do nothing"], not ns.opt.keepEmptyKeys end,
                    function()
                        ns.opt.keepEmptyKeys = nil
                        ns.RequestApply()
                    end },
                { function() return L["Left to the game"], ns.opt.keepEmptyKeys end,
                    function()
                        ns.opt.keepEmptyKeys = true
                        ns.RequestApply()
                    end },
            } },
        { "Keys with the overlay", "On, hiding the overlay also turns TiboRoleBind's keys off on that character, and showing it turns them on again.",
            function() return ns.opt.keysFollowHUD and L["On"] or L["Off"], ns.opt.keysFollowHUD end,
            function()
                ns.opt.keysFollowHUD = not ns.opt.keysFollowHUD or nil
                ns.RequestApply()
            end },
        { "Second layer", "The modifier of the second set of keys (free slots 9 to 15 and the mount). Changing it moves those keys to the new one. On all your characters.",
            toggles = LayerToggles() },
        { "Mouse wheel", "Inverted swaps wheel up and wheel down, for systems that scroll the other way round (macOS natural scrolling). On all your characters.",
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
    }
    if npcRow then
        table.insert(keyRows, 5, npcRow) -- last of the group's rows
    end
    local keysHeight, keys = UI.SettingsCard(page, 0, left + 12, half, "Keys", keyRows)
    left = left + 12 + keysHeight
    local helper = ns.Recommender.Name()
    local right, addon = UI.SettingsCard(page, half + 12, 0, half, "Addon", {
        { helper, L["The overlay rings the key %s recommends: blue rotation, red interrupt, green defensive. Needs that addon."]:format(helper),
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
            function() return ns.opt.hideNext and L["Hidden"] or L["Shown"], not ns.opt.hideNext end,
            function() ns.opt.hideNext = not ns.opt.hideNext or nil end },
        { "Chat messages", "TiboRoleBind's own notices in the chat: a key that casts another spell, roles without a key, confirmations. Errors always show.",
            function() return ns.opt.chat and L["Shown"] or L["Hidden"], ns.opt.chat end,
            function() ns.opt.chat = not ns.opt.chat or nil end },
        { "Minimap button", "Left-click opens this window; right-click shows or hides the overlay.",
            function() return ns.opt.minimap.shown and L["Shown"] or L["Hidden"], ns.opt.minimap.shown end,
            function() ns.ToggleMinimapButton() end },
        { "Key calibration", "For keys TiboRoleBind cannot name by itself (Ñ, punctuation, the AZERTY number row): they are drawn dark. Opens the keyboard to teach them. On all your characters.",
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
    local lookY = right + 12
    local lookHeight, look = UI.LookCard(page, half + 12, lookY, half)
    right = lookY + lookHeight
    local y = math.max(left, right) + 12

    -- The player's own keybinds that sit on a key TiboRoleBind is using: they do
    -- nothing of their own while TiboRoleBind is on. Five columns of three, or
    -- of one when the Keys card has its extra row (the help panel under it
    -- needs room for two lines); the rest is counted.
    local perColumn = npcRow and 1 or 3
    local coveredHeight = 68 + perColumn * 16
    local covered = UI.Card(page, UI.WIDTH - 40, coveredHeight, L["Game keybinds covered by TiboRoleBind"])
    covered:SetPoint("TOPLEFT", 0, -y)
    UI.resizers[#UI.resizers + 1] = function()
        local column = (page:GetWidth() - 12) / 2
        character:SetCardWidth(column)
        keys:SetCardWidth(column)
        addon:SetCardWidth(column)
        addon:ClearAllPoints()
        addon:SetPoint("TOPLEFT", column + 12, 0)
        look:SetCardWidth(column)
        look:ClearAllPoints()
        look:SetPoint("TOPLEFT", column + 12, -lookY)
        covered:SetWidth(page:GetWidth())
    end
    UI.HelpCard(page, "General", y + coveredHeight + 12, (page:GetHeight() or 572) - (y + coveredHeight + 12))
    local summary = UI.Text(covered, "GameFontHighlightSmall", UI.C_MUTED)
    summary:SetPoint("TOPLEFT", 14, -42)
    local cells = {}
    for index = 1, 5 * perColumn do
        local cell = UI.Text(covered, "GameFontHighlightSmall")
        cell:SetPoint("TOPLEFT", 14 + math.floor((index - 1) / perColumn) * 180, -(62 + (index - 1) % perColumn * 16))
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
        for _, list in ipairs({ keys, ns.opt.keepEmptyKeys and {} or idleKeys }) do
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
