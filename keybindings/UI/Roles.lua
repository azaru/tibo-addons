-- Roles tab: role list, detail card, spell picker and macro box.
-- License: GPL-3.0-or-later.
local _, ns = ...
local L = ns.L
local UI = ns.UI
local C_CONTROL, C_EDGE, C_EDGE_STRONG, C_GOLD = UI.C_CONTROL, UI.C_EDGE, UI.C_EDGE_STRONG, UI.C_GOLD
local C_GOLD_BG, C_MUTED, C_PANEL, C_TEXT = UI.C_GOLD_BG, UI.C_MUTED, UI.C_PANEL, UI.C_TEXT
local C_WINDOW, HEADER, HEIGHT, UNKNOWN_ICON = UI.C_WINDOW, UI.HEADER, UI.HEIGHT, UI.UNKNOWN_ICON
local WIDTH = UI.WIDTH
local detail, gearButtons, gridButtons, roleRows = UI.detail, UI.gearButtons, UI.gridButtons, UI.roleRows
local ActionIcon, ActionName = UI.ActionIcon, UI.ActionName
local FlatButton, HideTooltip, RoleName, SetMacro = UI.FlatButton, UI.HideTooltip, UI.RoleName, UI.SetMacro
local SetOverride, SetSkin, SetState, Skin = UI.SetOverride, UI.SetSkin, UI.SetState, UI.Skin
local TargetName, Text = UI.TargetName, UI.Text

local ROW_MAX = 20         -- row of the role list, when everything fits
local GRID = 30            -- cell of the spell picker
local GRID_COLUMNS = 18
local specButton           -- talent tree selector, only for classes that use `spec`

local EmptyReason = UI.EmptyReason

-- Roles tab ------------------------------------------------------------------

-- The class default candidates of a role as one line of text.
local function CandidateText(role)
    local names = {}
    local function Add(id, suffix, gear, spec)
        local name = ns.SpellName(id) or ("spell:" .. id)
        local usable = ns.IsKnown(id) and (not gear or ns.HasGear(gear)) and (not spec or ns.Spec() == spec)
        names[#names + 1] = (usable and "|cffffffff" or "|cff707070") .. name .. (suffix or "") .. "|r"
    end
    do
        local _, class = UnitClass("player")
        local data = RoleBindClassData[class]
        for _, candidate in ipairs(data and data.roles[role] or {}) do
            local key, target, form, stealth, gear, spec = candidate, nil, nil, nil, nil, nil
            if type(candidate) == "table" then
                key, target, form, stealth = candidate.spell, candidate.target, candidate.form, candidate.stealth
                gear, spec = candidate.gear, candidate.spec
            end
            local suffix = ""
            if form then
                local formKey = type(form) == "table" and form[#form] or form
                suffix = " (" .. (ns.SpellName(data.spells[formKey].id) or formKey) .. ")"
            end
            if stealth then
                suffix = suffix .. " (" .. L["in stealth"] .. ")"
            end
            if gear then
                suffix = suffix .. " (" .. L["gear." .. gear] .. ")"
            end
            if spec then
                suffix = suffix .. " (" .. ns.SpecName(spec) .. ")"
            end
            if target then
                suffix = suffix .. " @" .. TargetName(target)
            end
            Add(data.spells[key].id, suffix, gear, spec)
        end
        -- Only the racial this character has: the others cannot matter.
        for _, id in ipairs(ns.RACIALS[role] or {}) do
            if ns.IsKnown(id) then
                Add(id, " (" .. L["racial"] .. ")")
            end
        end
    end
    if #names == 0 then
        local command = ns.PET_COMMANDS[role]
        if command and ns.ResolveRole(role) then
            return command.text -- a pet command, not a spell
        end
        return L["This class has no default for this role."]
    end
    return table.concat(names, ",  ")
end

-- "Level 44: Hammer of Wrath": the class default that takes this role over
-- next, or nil. Candidates listed before the one cast now win once learned;
-- talents have no level and are skipped.
-- Seen in game (/rolebind check, 2026-11-26): C_Spell.GetSpellLevelLearned
-- answers for a spell not learned yet (34 for Blind on a rogue).
-- TODO: that it gives the level of the rank whose ID is passed is not
-- documented.
local function NextText(role)
    if RoleBindDB.hideNext or not (C_Spell and C_Spell.GetSpellLevelLearned) then
        return nil
    end
    local _, class = UnitClass("player")
    local data = RoleBindClassData[class]
    local mine = UnitLevel("player")
    local best, bestName
    for _, candidate in ipairs(data and data.roles[role] or {}) do
        local options = type(candidate) == "table" and candidate or { spell = candidate }
        local spell = data.spells[options.spell]
        local fits = (not options.gear or ns.HasGear(options.gear)) and (not options.spec or ns.Spec() == options.spec)
        if ns.IsKnown(spell.id) then
            if fits and not (options.form or options.stealth or options.cond) then
                break -- cast now whatever comes after it
            end
        elseif fits and not spell.talent and not options.pet then
            local ok, level = pcall(C_Spell.GetSpellLevelLearned, spell.id)
            local name = ns.SpellName(spell.id)
            if ok and name and type(level) == "number" and level > mine and (not best or level < best) then
                best, bestName = level, name
            end
        end
    end
    return best and L["Level %d: %s"]:format(best, bestName)
end

-- Spells from the class table that this character knows, sorted by name.
local function KnownSpells()
    local _, class = UnitClass("player")
    local data = RoleBindClassData[class]
    local list = {}
    for _, spell in pairs(data and data.spells or {}) do
        local name = ns.SpellName(spell.id)
        if name and ns.IsKnown(spell.id) then
            list[#list + 1] = { id = spell.id, name = name }
        end
    end
    -- And the character's racial, so it can be put on any role by hand.
    for _, ids in pairs(ns.RACIALS) do
        for _, id in ipairs(ids) do
            local name = ns.SpellName(id)
            if name and ns.IsKnown(id) then
                list[#list + 1] = { id = id, name = name }
            end
        end
    end
    table.sort(list, function(a, b) return a.name < b.name end)
    return list
end

-- Takes whatever spell or item the cursor is holding as the role's choice.
local function TakeCursor()
    if not GetCursorInfo then
        return
    end
    local kind, id, _, spellID = GetCursorInfo()
    local value
    if kind == "spell" and spellID then
        value = "spell:" .. spellID
    elseif kind == "item" and id then
        value = "item:" .. id
    end
    if value then
        ClearCursor()
        SetOverride(UI.detailRole, value)
    end
end

local function CreateRolesPage(page)
    local _, class = UnitClass("player")
    local data = RoleBindClassData[class]
    -- Rows shrink when the list and the buttons under it would not fit.
    local buttons = #(data and data.gear or {}) + (data and data.specs and 1 or 0)
    local ROW_H = math.min(ROW_MAX, math.floor((HEIGHT - HEADER - 34 - 22 - buttons * 24) / #ns.ROLES))
    local listWidth = 320
    for index, role in ipairs(ns.ROLES) do
        local row = CreateFrame("Button", nil, page)
        row:SetSize(listWidth, ROW_H - 2)
        row:SetPoint("TOPLEFT", 0, -(index - 1) * ROW_H)
        Skin(row, C_CONTROL, C_EDGE)
        row.name = Text(row)
        row.name:SetPoint("LEFT", 8, 0)
        row.icon = row:CreateTexture(nil, "ARTWORK")
        row.icon:SetSize(ROW_H - 6, ROW_H - 6)
        row.icon:SetPoint("LEFT", 128, 0)
        row.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        row.action = Text(row, "GameFontHighlightSmall", C_MUTED)
        row.action:SetPoint("LEFT", 150, 0)
        row.action:SetWidth(listWidth - 156 - 80)
        row.action:SetJustifyH("LEFT")
        row.action:SetWordWrap(false)
        row.keys = Text(row, "GameFontHighlightSmall", C_GOLD)
        row.keys:SetPoint("RIGHT", -6, 0)
        row.keys:SetWidth(76)
        row.keys:SetJustifyH("RIGHT")
        row.keys:SetWordWrap(false)
        row:SetScript("OnClick", function()
            UI.detailRole = role
            detail.macro:ClearFocus() -- so the box shows the new role's macro
            UI.Refresh()
        end)
        row.roleId = role
        roleRows[index] = row
    end

    local listBottom = #ns.ROLES * ROW_H
    local legend = Text(page, "GameFontHighlightSmall", C_MUTED)
    legend:SetPoint("TOPLEFT", 0, -(listBottom + 4))
    legend:SetText(L["* = your own choice for this character"])

    -- Equipment the class tables depend on: automatic, or forced by hand.
    for index, kind in ipairs(data and data.gear or {}) do
        local button = FlatButton(page, listWidth, "", function()
            local forced = RoleBindCharDB.gear[kind]
            if forced == nil then
                forced = true
            elseif forced then
                forced = false
            else
                forced = nil
            end
            RoleBindCharDB.gear[kind] = forced
            ns.RequestApply()
            UI.Refresh()
        end)
        button:SetPoint("TOPLEFT", 0, -(listBottom + 22 + (index - 1) * 24))
        button.gear = kind
        gearButtons[index] = button
    end

    -- The talent tree: detected, or forced by hand (which also tells Hekili).
    if data and data.specs then
        specButton = FlatButton(page, listWidth, "", function()
            local forced = RoleBindCharDB.spec
            RoleBindCharDB.spec = (forced or 0) < #data.specs and (forced or 0) + 1 or nil
            if RoleBindCharDB.spec then
                ns.TellHekiliSpec(RoleBindCharDB.spec) -- "automatic" leaves Hekili alone
            end
            ns.RequestApply()
            UI.Refresh()
        end)
        specButton:SetPoint("TOPLEFT", 0, -(listBottom + 22 + #(data.gear or {}) * 24))
    end

    -- Detail card of the selected role.
    local x, width = listWidth + 26, WIDTH - 40 - listWidth - 40
    local card = CreateFrame("Frame", nil, page)
    -- Tall enough for four rows of spells (the druid table has 53).
    card:SetSize(WIDTH - 40 - listWidth - 12, HEIGHT - HEADER - 34)
    card:SetPoint("TOPLEFT", listWidth + 12, 0)
    Skin(card, C_PANEL, C_EDGE)

    -- Children of the card, so they draw above its background.
    local function Line(font, color, y, wrap)
        local text = Text(card, font, color)
        text:SetPoint("TOPLEFT", page, "TOPLEFT", x, -y)
        if wrap then
            text:SetWidth(width)
            text:SetJustifyH("LEFT")
        end
        return text
    end

    detail.card = card
    detail.title = Line("GameFontNormalLarge", C_GOLD, 12)
    detail.desc = Line("GameFontHighlightSmall", C_MUTED, 34, true)

    Line("GameFontHighlightSmall", C_MUTED, 62):SetText(L["Now casts:"])
    detail.icon = card:CreateTexture(nil, "ARTWORK")
    detail.icon:SetSize(32, 32)
    detail.icon:SetPoint("TOPLEFT", page, "TOPLEFT", x, -78)
    detail.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    detail.action = Text(card, "GameFontNormal", C_TEXT)
    detail.action:SetPoint("LEFT", detail.icon, "RIGHT", 8, 0)
    detail.action:SetWidth(width - 40)
    detail.action:SetJustifyH("LEFT")
    detail.note = Line("GameFontHighlightSmall", C_GOLD, 116, true)

    Line("GameFontHighlightSmall", C_MUTED, 150)
        :SetText(L["Class default (the first one you know wins; grey = not known):"])
    detail.candidates = Line("GameFontHighlightSmall", C_TEXT, 166, true)

    Line("GameFontHighlightSmall", C_MUTED, 222):SetText(L["Use another spell (click one):"])
    detail.gridX, detail.gridY = x, 240

    detail.drop = CreateFrame("Button", nil, card)
    detail.drop:SetSize(width - 230, 30) -- placed under the grid by UpdateRolesPage
    Skin(detail.drop, C_CONTROL, C_EDGE_STRONG)
    local dropText = Text(detail.drop, "GameFontHighlightSmall", C_MUTED)
    dropText:SetPoint("CENTER")
    dropText:SetText(L["Or drop a spell or an item here."])
    -- A drag ends in OnReceiveDrag; picking up with a click and clicking
    -- again to drop ends in OnClick.
    -- Seen in game (/rolebind check, 2026-11-26): OnReceiveDrag is accepted.
    detail.drop:SetScript("OnReceiveDrag", TakeCursor)
    detail.drop:SetScript("OnClick", TakeCursor)

    detail.reset = FlatButton(card, 222, L["Back to class default"], function()
        SetOverride(UI.detailRole, nil)
    end)
    detail.reset:SetSize(222, 30)
    detail.reset:SetPoint("LEFT", detail.drop, "RIGHT", 8, 0)

    -- The macro behind the role: the generated one, or the player's own.
    detail.macroLabel = Text(card, "GameFontHighlightSmall", C_MUTED)
    detail.macroLabel:SetPoint("TOPLEFT", detail.drop, "BOTTOMLEFT", 0, -12)
    detail.macro = CreateFrame("EditBox", nil, card)
    detail.macro:SetSize(width, 78)
    detail.macro:SetPoint("TOPLEFT", detail.macroLabel, "BOTTOMLEFT", 0, -4)
    Skin(detail.macro, C_WINDOW, C_EDGE_STRONG)
    detail.macro:SetMultiLine(true)
    detail.macro:SetAutoFocus(false)
    detail.macro:SetMaxLetters(255) -- the game's limit for a macro
    detail.macro:SetFontObject(GameFontHighlightSmall)
    detail.macro:SetTextInsets(6, 6, 6, 6)
    detail.macro:SetScript("OnEscapePressed", detail.macro.ClearFocus)
    -- A focused edit box swallows every key: never keep it into a fight.
    detail.macro:RegisterEvent("PLAYER_REGEN_DISABLED")
    detail.macro:SetScript("OnEvent", detail.macro.ClearFocus)
    detail.macro:SetScript("OnEditFocusGained", function(self)
        if InCombatLockdown() then
            self:ClearFocus()
        end
    end)

    detail.save = FlatButton(card, 160, L["Save macro"], function()
        detail.macro:ClearFocus()
        SetMacro(UI.detailRole, detail.macro:GetText())
    end)
    detail.save:SetPoint("TOPLEFT", detail.macro, "BOTTOMLEFT", 0, -6)
    local macroHelp = Text(card, "GameFontHighlightSmall", C_MUTED)
    macroHelp:SetPoint("LEFT", detail.save, "RIGHT", 10, 0)
    macroHelp:SetWidth(width - 170)
    macroHelp:SetJustifyH("LEFT")
    macroHelp:SetText(L["Your macro replaces everything RoleBind writes for this role. Up to 255 characters."])
end
UI.CreateRolesPage = CreateRolesPage

-- Short name of a template entry's key, e.g. "G5", "Up" or "S-Up".
local function ShortKey(entry)
    if entry.mouse then
        for _, def in ipairs(ns.MICE[RoleBindDB.mouse].buttons) do
            if def.id == entry.mouse then
                return (entry.mod and (entry.mod:sub(1, 1) .. "-") or "") .. def.tag
            end
        end
        return nil
    end
    return (entry.key:gsub("SHIFT%-", "S-"):gsub("CTRL%-", "C-"):gsub("ALT%-", "A-"):gsub("META%-", "Cmd-"))
end
UI.ShortKey = ShortKey

-- role -> short names of every key it is bound to, e.g. "G5" or "Up, S-Up".
local function BoundKeys()
    local names = {}
    for _, row in ipairs(ns.Plan()) do
        if row.key then
            local role = row.entry.role
            names[role] = (names[role] and (names[role] .. ", ") or "") .. ShortKey(row.entry)
        end
    end
    return names
end

local function UpdateRolesPage(page)
    local bound = BoundKeys()
    for _, row in ipairs(roleRows) do
        local role = row.roleId
        local action = ns.ResolveRole(role)
        if role == UI.detailRole then
            SetSkin(row, C_GOLD_BG, C_GOLD)
        else
            SetSkin(row, C_CONTROL, C_EDGE)
        end
        row.name:SetText(RoleName(role)
            .. ((RoleBindCharDB.overrides[role] or RoleBindCharDB.macros[role]) and " *" or ""))
        row.keys:SetText(bound[role] or "")
        if action then
            row.icon:SetTexture(ActionIcon(action))
            row.icon:Show()
            row.action:SetText(ActionName(action))
        else
            row.icon:Hide()
            row.action:SetText("|cffff6666" .. L["empty"] .. "|r")
        end
    end

    for _, button in ipairs(gearButtons) do
        local forced = RoleBindCharDB.gear[button.gear]
        local state
        if forced == nil then
            local detected = ns.DetectGear(button.gear)
            state = L["automatic"] .. " (" ..
                (detected == nil and L["not detected"] or detected and L["yes"] or L["no"]) .. ")"
        else
            state = forced and L["yes"] or L["no"]
        end
        button.text:SetText(L["gear." .. button.gear] .. ": " .. state)
        SetState(button, forced == nil and "normal" or "active")
    end

    if specButton then
        local forced = RoleBindCharDB.spec
        local state
        if forced == nil then
            local detected = ns.DetectSpec()
            state = L["automatic"] .. " (" .. (detected and ns.SpecName(detected) or L["not detected"]) .. ")"
        else
            state = ns.SpecName(forced)
        end
        specButton.text:SetText(L["Talent tree"] .. ": " .. state)
        SetState(specButton, forced == nil and "normal" or "active")
    end

    local role = UI.detailRole
    local action = ns.ResolveRole(role)
    local override = RoleBindCharDB.overrides[role]
    local macro = RoleBindCharDB.macros[role]
    detail.title:SetText(RoleName(role) .. "  |cff707070(" .. role .. ")|r")
    detail.desc:SetText(L["desc." .. role])
    if action then
        detail.icon:SetTexture(ActionIcon(action))
        detail.action:SetText(ActionName(action))
    else
        detail.icon:SetTexture(UNKNOWN_ICON)
        detail.action:SetText("|cffff6666" .. EmptyReason(role) .. "|r")
    end
    -- An own choice replaces the class default, so nothing comes next.
    detail.note:SetText((override or macro) and
        L["Your own choice for this character. It replaces the class default, including its per-stance, per-form and stealth spells."]
        or NextText(role) or "")
    detail.candidates:SetText(CandidateText(role))
    SetState(detail.reset, (override or macro) and "normal" or "disabled")
    detail.macroLabel:SetText(macro and L["Macro for this key (yours):"] or L["Macro for this key (written by RoleBind; edit it to make it yours):"])
    -- Never overwrite what the player is typing.
    if not detail.macro:HasFocus() then
        detail.macro:SetText(macro or (action and ns.MacroText(action)) or "")
    end

    local spells = KnownSpells()
    for index, spell in ipairs(spells) do
        local button = gridButtons[index]
        if not button then
            button = CreateFrame("Button", nil, detail.card)
            button:SetSize(GRID - 4, GRID - 4)
            button:SetPoint("TOPLEFT", page, "TOPLEFT", detail.gridX + ((index - 1) % GRID_COLUMNS) * GRID,
                -(detail.gridY + math.floor((index - 1) / GRID_COLUMNS) * GRID))
            button.icon = button:CreateTexture(nil, "ARTWORK")
            button.icon:SetAllPoints()
            button.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
            button:SetScript("OnClick", function(self)
                SetOverride(UI.detailRole, "spell:" .. self.spell.id)
            end)
            button:SetScript("OnEnter", function(self)
                GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                GameTooltip:AddLine(self.spell.name)
                GameTooltip:Show()
            end)
            button:SetScript("OnLeave", HideTooltip)
            gridButtons[index] = button
        end
        button.spell = spell
        button.icon:SetTexture(C_Spell.GetSpellTexture(spell.id) or UNKNOWN_ICON)
        button:Show()
    end
    for index = #spells + 1, #gridButtons do
        gridButtons[index]:Hide()
    end
    local gridRows = math.max(1, math.ceil(#spells / GRID_COLUMNS))
    detail.drop:ClearAllPoints()
    detail.drop:SetPoint("TOPLEFT", page, "TOPLEFT", detail.gridX, -(detail.gridY + gridRows * GRID + 8))
end
UI.UpdateRolesPage = UpdateRolesPage
