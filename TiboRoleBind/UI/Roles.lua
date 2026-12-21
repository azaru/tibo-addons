-- Roles tab: role list, detail card, spell picker and macro box. The list
-- and the picker keep their size; the detail card takes the rest of the
-- page, its texts and boxes its width.
-- License: GPL-3.0-or-later.
local _, ns = ...
local L = ns.L
local UI = ns.UI
local Kit = TiboKit
local C_CONTROL, C_EDGE, C_EDGE_STRONG, C_GOLD = UI.C_CONTROL, UI.C_EDGE, UI.C_EDGE_STRONG, UI.C_GOLD
local C_GOLD_BG, C_MUTED, C_PANEL, C_TEXT = UI.C_GOLD_BG, UI.C_MUTED, UI.C_PANEL, UI.C_TEXT
local C_WINDOW, C_HOVER, UNKNOWN_ICON, WIDTH = UI.C_WINDOW, UI.C_HOVER, UI.UNKNOWN_ICON, UI.WIDTH
local C_EMPTY, C_WHITE, Color = UI.C_EMPTY, UI.C_WHITE, UI.Color
local detail, gearButtons, gridButtons, roleRows = UI.detail, UI.gearButtons, UI.gridButtons, UI.roleRows
local ActionIcon, ActionName = UI.ActionIcon, UI.ActionName
local FlatButton, RoleName, SetMacro = UI.FlatButton, UI.RoleName, UI.SetMacro
local SetOverride, SetSkin, SetState, Skin = UI.SetOverride, UI.SetSkin, UI.SetState, UI.Skin
local TargetName, Text = UI.TargetName, UI.Text
local Hex = UI.Hex

local LIST_W = 320         -- width of the role list
local ROW = 24             -- row of the role list
local GROUP = 26           -- header of a group of roles
local GRID = 30            -- cell of the spell picker
local GRID_COLUMNS = 18
local specButton           -- talent tree selector, only for classes that use `spec`
local groupHeaders = {}    -- one per group of roles; the open one lists its roles
local listFoot             -- what hangs under the list: legend, gear and tree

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
        local data = TiboRoleBindClassData[class]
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
-- Seen in game (/trb check, 2026-11-26): C_Spell.GetSpellLevelLearned
-- answers for a spell not learned yet (34 for Blind on a rogue).
-- TODO: that it gives the level of the rank whose ID is passed is not
-- documented.
local function NextText(role)
    if ns.opt.hideNext or not (C_Spell and C_Spell.GetSpellLevelLearned) then
        return nil
    end
    local _, class = UnitClass("player")
    local data = TiboRoleBindClassData[class]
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
    local data = TiboRoleBindClassData[class]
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

-- Takes the spell or item the cursor is holding as the role's choice, or a
-- mount from the collection as the role's macro "/cast <name>". Anything
-- else stays on the cursor and its raw values go to the chat.
local function TakeCursor()
    local value = UI.CursorValue()
    if value then
        ClearCursor()
        SetOverride(UI.detailRole, value)
        return
    end
    local mount = UI.CursorMount()
    if mount then
        ClearCursor()
        detail.macro:ClearFocus() -- or its old text would survive the refresh
        SetMacro(UI.detailRole, "/cast " .. mount)
    elseif GetCursorInfo and GetCursorInfo() then
        local a, b, c, d = GetCursorInfo()
        print(L["TiboRoleBind: this cannot go on a role (cursor: %s, %s, %s, %s)."]
            :format(tostring(a), tostring(b), tostring(c), tostring(d)))
    end
end

-- The drop slot's edge, gold under the mouse as an edit box's with the
-- focus; the classic one's untinted at rest, as the kit's.
local function LightDrop(drop, on)
    if drop.look then
        local color = on and C_GOLD or C_WHITE
        Kit.Each(drop.border, "SetVertexColor", color[1], color[2], color[3])
    else
        SetSkin(drop, C_WINDOW, on and C_GOLD or C_EDGE_STRONG)
    end
end

-- The group a role belongs to (UI.GROUPS).
local function GroupOf(role)
    for _, group in ipairs(UI.GROUPS) do
        for _, member in ipairs(group[2]) do
            if member == role then
                return group[1]
            end
        end
    end
end

local function CreateRolesPage(page)
    local _, class = UnitClass("player")
    local data = TiboRoleBindClassData[class]

    -- The list: one header per group of roles, and under the header of the
    -- group in view its roles (UpdateRolesPage places them). A click on a
    -- header opens its group. The zoom roles have nothing to choose here:
    -- they are left out.
    for _, group in ipairs(UI.GROUPS) do
        local roles = {}
        for _, role in ipairs(group[2]) do
            if ns.ROLE_SET[role] and not ns.KEY_COMMANDS[role] then
                roles[#roles + 1] = role
            end
        end
        local color = UI.GROUP_COLORS[group[1]]
        local function Open()
            UI.detailRole = roles[1]
            detail.macro:ClearFocus()
            UI.Refresh()
        end
        local header
        if Kit.Theme() == "classic" then
            -- A button in the dark theme too: the kit's, which is the game's
            -- panel button in this one (`look`).
            header = FlatButton(page, LIST_W, "", Open)
            header:SetHeight(GROUP - 2)
        else
            header = CreateFrame("Button", nil, page)
            header:SetSize(LIST_W, GROUP - 2)
            Skin(header, C_CONTROL, C_EDGE)
            header:SetScript("OnClick", Open)
            header:SetScript("OnEnter", function(self) SetSkin(self, C_HOVER, C_EDGE_STRONG) end)
            header:SetScript("OnLeave", function(self) SetSkin(self, C_CONTROL, self.open and C_EDGE_STRONG or C_EDGE) end)
        end
        local bar = header:CreateTexture(nil, "ARTWORK")
        Color(bar, color)
        bar:SetPoint("TOPLEFT", 1, -1)
        bar:SetPoint("BOTTOMLEFT", 1, 1)
        bar:SetWidth(3)
        header.name = Text(header, "GameFontNormal", C_TEXT)
        header.name:SetPoint("LEFT", 12, 0)
        header.name:SetText(L[group[1]])
        header.count = Text(header, "GameFontHighlightSmall", C_MUTED)
        header.count:SetPoint("RIGHT", -10, 0)
        header.count:SetText(tostring(#roles))
        header.group, header.roles = group[1], roles
        groupHeaders[#groupHeaders + 1] = header

        for _, role in ipairs(roles) do
            local row
            if Kit.Theme() == "classic" then
                -- The kit's list row: the quest log's light, and the role in
                -- view tinted gold with a gold bar (`look`).
                row = Kit.ListRow(page, LIST_W - 8, ROW - 2)
            else
                row = CreateFrame("Button", nil, page)
                row:SetSize(LIST_W - 8, ROW - 2)
                Skin(row, C_PANEL, C_PANEL)
                row.sheen:Hide()
                row:SetScript("OnEnter", function(self)
                    if self.roleId ~= UI.detailRole then
                        SetSkin(self, C_HOVER, C_HOVER)
                    end
                end)
                row:SetScript("OnLeave", function(self)
                    if self.roleId ~= UI.detailRole then
                        SetSkin(self, C_PANEL, C_PANEL)
                    end
                end)
            end
            row.icon = row:CreateTexture(nil, "ARTWORK")
            row.icon:SetSize(ROW - 6, ROW - 6)
            row.icon:SetPoint("LEFT", 6, 0)
            row.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
            row.name = Text(row)
            row.name:SetPoint("LEFT", 30, 0)
            row.name:SetWidth(100)
            row.name:SetJustifyH("LEFT")
            row.name:SetWordWrap(false)
            row.action = Text(row, "GameFontHighlightSmall", C_MUTED)
            row.action:SetPoint("LEFT", 134, 0)
            row.action:SetWidth(LIST_W - 8 - 134 - 70)
            row.action:SetJustifyH("LEFT")
            row.action:SetWordWrap(false)
            row.keys = Text(row, "GameFontHighlightSmall", C_GOLD)
            row.keys:SetPoint("RIGHT", -8, 0)
            row.keys:SetWidth(64)
            row.keys:SetJustifyH("RIGHT")
            row.keys:SetWordWrap(false)
            row:SetScript("OnClick", function()
                UI.detailRole = role
                detail.macro:ClearFocus() -- so the box shows the new role's macro
                UI.Refresh()
            end)
            row.roleId, row.group = role, group[1]
            roleRows[#roleRows + 1] = row
        end
    end

    -- Under the list, wherever it ends.
    listFoot = CreateFrame("Frame", nil, page)
    listFoot:SetSize(LIST_W, 80)
    local legend = Text(listFoot, "GameFontHighlightSmall", C_MUTED)
    legend:SetPoint("TOPLEFT", 2, 0)
    legend:SetText(L["* = your own choice for this character"])

    -- Equipment the class tables depend on: automatic, or forced by hand.
    local controls = 0
    for index, kind in ipairs(data and data.gear or {}) do
        local button = UI.Dropdown(listFoot, LIST_W, function()
            local forced = TiboRoleBindCharDB.gear[kind]
            return {
                { "auto", L["automatic"], forced == nil },
                { "yes", L["yes"], forced == true },
                { "no", L["no"], forced == false },
            }
        end, function(value)
            if value == "auto" then
                TiboRoleBindCharDB.gear[kind] = nil
            else
                TiboRoleBindCharDB.gear[kind] = value == "yes"
            end
            ns.RequestApply()
            UI.Refresh()
        end)
        button:SetPoint("TOPLEFT", 0, -(20 + controls * 28))
        button.gear = kind
        gearButtons[index] = button
        controls = controls + 1
    end

    -- The talent tree: detected, or forced by hand (which also tells the
    -- rotation helper).
    if data and data.specs then
        specButton = UI.Dropdown(listFoot, LIST_W, function()
            local items = { { 0, L["automatic"], TiboRoleBindCharDB.spec == nil } }
            for index in ipairs(data.specs) do
                items[#items + 1] = { index, ns.SpecName(index), TiboRoleBindCharDB.spec == index }
            end
            return items
        end, function(value)
            TiboRoleBindCharDB.spec = value ~= 0 and value or nil
            if TiboRoleBindCharDB.spec then
                ns.TellHelperSpec(TiboRoleBindCharDB.spec) -- "automatic" leaves the helper alone
            end
            ns.RequestApply()
            UI.Refresh()
        end)
        specButton:SetPoint("TOPLEFT", 0, -(20 + controls * 28))
    end

    -- Detail card of the selected role.
    local cardWidth = WIDTH - 40 - LIST_W - 12
    local width = cardWidth - 32
    local card = UI.Card(page, cardWidth, page:GetHeight() or 560)
    card:SetPoint("TOPLEFT", LIST_W + 12, 0)

    local function Line(font, color, y, wrap, size)
        local text = Text(card, font, color, size)
        text:SetPoint("TOPLEFT", 16, -y)
        if wrap then
            text:SetWidth(width)
            text:SetJustifyH("LEFT")
        end
        return text
    end

    detail.card = card
    -- A bar in the colour of the role's group, beside the title.
    detail.bar = card:CreateTexture(nil, "ARTWORK")
    detail.bar:SetSize(3, 18)
    detail.bar:SetPoint("TOPLEFT", 16, -14)
    detail.title = Text(card, "GameFontNormalLarge", C_GOLD, 17)
    detail.title:SetPoint("LEFT", detail.bar, "RIGHT", 8, 0)
    detail.desc = Line("GameFontHighlightSmall", C_MUTED, 40, true)

    Line("GameFontHighlightSmall", C_MUTED, 68):SetText(L["Now casts:"])
    detail.rim = card:CreateTexture(nil, "ARTWORK")
    detail.rim:SetSize(38, 38)
    detail.rim:SetPoint("TOPLEFT", 16, -84)
    detail.icon = card:CreateTexture(nil, "OVERLAY")
    detail.icon:SetPoint("TOPLEFT", detail.rim, "TOPLEFT", 1, -1)
    detail.icon:SetPoint("BOTTOMRIGHT", detail.rim, "BOTTOMRIGHT", -1, 1)
    detail.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    detail.action = Text(card, "GameFontNormal", C_TEXT, 13)
    detail.action:SetPoint("LEFT", detail.rim, "RIGHT", 10, 0)
    detail.action:SetWidth(width - 48)
    detail.action:SetJustifyH("LEFT")
    detail.note = Line("GameFontHighlightSmall", C_GOLD, 130, true)

    Line("GameFontHighlightSmall", C_MUTED, 162)
        :SetText(L["Class default (the first one you know wins; grey = not known):"])
    detail.candidates = Line("GameFontHighlightSmall", C_TEXT, 178, true)

    Line("GameFontHighlightSmall", C_MUTED, 232):SetText(L["Use another spell on this character (click one):"])
    detail.gridX, detail.gridY = 16, 250

    detail.drop = CreateFrame("Button", nil, card)
    detail.drop:SetSize(width - 230, 30) -- placed under the grid by UpdateRolesPage
    if Kit.Theme() == "classic" then
        -- An edit box's well in the dark theme: the kit's one-line edit box
        -- in this one, the game's input frame cut as TiboKit's Widgets.lua
        -- cuts it (`look`).
        detail.drop.look = "input"
        detail.drop.border = Kit.Slice(detail.drop, "BACKGROUND", "input", 128, 32, { 0, 128, 0, 20 }, 8, 6)
    else
        Skin(detail.drop, C_WINDOW, C_EDGE_STRONG)
    end
    local dropText = Text(detail.drop, "GameFontHighlightSmall", C_MUTED)
    dropText:SetPoint("CENTER")
    dropText:SetText(L["Or drop a spell, an item or a mount here."])
    -- A drag ends in OnReceiveDrag; picking up with a click and clicking
    -- again to drop ends in OnClick.
    -- Seen in game (/trb check, 2026-11-26): OnReceiveDrag is accepted.
    detail.drop:SetScript("OnReceiveDrag", TakeCursor)
    detail.drop:SetScript("OnClick", TakeCursor)
    detail.drop:SetScript("OnEnter", function(self) LightDrop(self, true) end)
    detail.drop:SetScript("OnLeave", function(self) LightDrop(self, false) end)

    detail.reset = FlatButton(card, 222, L["Back to class default"], function()
        SetOverride(UI.detailRole, nil)
    end)
    detail.reset:SetSize(222, 30)
    detail.reset:SetPoint("LEFT", detail.drop, "RIGHT", 8, 0)

    -- The macro behind the role: the generated one, or the player's own.
    detail.macroLabel = Text(card, "GameFontHighlightSmall", C_MUTED)
    detail.macroLabel:SetPoint("TOPLEFT", detail.drop, "BOTTOMLEFT", 0, -14)
    detail.macroLabel:SetWidth(width)
    detail.macroLabel:SetJustifyH("LEFT")
    detail.macro = TiboKit.EditBox(card, width, 78)
    detail.macro:SetPoint("TOPLEFT", detail.macroLabel, "BOTTOMLEFT", 0, -6)
    detail.macro:SetMultiLine(true)
    detail.macro:SetMaxLetters(255) -- the game's limit for a macro
    detail.macro:SetTextInsets(8, 8, 8, 8)

    detail.save = FlatButton(card, 160, L["Save macro"], function()
        detail.macro:ClearFocus()
        SetMacro(UI.detailRole, detail.macro:GetText())
    end, "primary")
    detail.save:SetPoint("TOPLEFT", detail.macro, "BOTTOMLEFT", 0, -8)
    local macroHelp = Text(card, "GameFontHighlightSmall", C_MUTED)
    macroHelp:SetPoint("LEFT", detail.save, "RIGHT", 10, 0)
    macroHelp:SetWidth(width - 170)
    macroHelp:SetJustifyH("LEFT")
    macroHelp:SetText(L["Your macro replaces everything TiboRoleBind writes for this role. Up to 255 characters."])

    UI.resizers[#UI.resizers + 1] = function()
        local inner = page:GetWidth() - LIST_W - 12 - 32
        card:SetSize(inner + 32, page:GetHeight())
        for _, region in ipairs({ detail.desc, detail.note, detail.candidates, detail.macroLabel, detail.macro }) do
            region:SetWidth(inner)
        end
        detail.action:SetWidth(inner - 48)
        detail.drop:SetWidth(inner - 230)
        macroHelp:SetWidth(inner - 170)
    end
end
UI.CreateRolesPage = CreateRolesPage

-- Short name of a template entry's key, e.g. "G5", "Up" or "S-Up".
local function ShortKey(entry)
    if entry.mouse then
        for _, def in ipairs(ns.MICE[TiboRoleBindDB.mouse].buttons) do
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

UI.BoundKeys = BoundKeys

local function UpdateRolesPage(page)
    local bound = BoundKeys()
    -- The group of the role in view is the open one: its rows go under its
    -- header and the other headers move down.
    local open = GroupOf(UI.detailRole)
    local y, rowY = 0, {}
    for _, header in ipairs(groupHeaders) do
        header.open = header.group == open
        header:ClearAllPoints()
        header:SetPoint("TOPLEFT", 0, -y)
        if not header.look then
            SetSkin(header, C_CONTROL, header.open and C_EDGE_STRONG or C_EDGE)
        end
        local color = header.open and C_TEXT or C_MUTED
        header.name:SetTextColor(color[1], color[2], color[3])
        y = y + GROUP
        if header.open then
            for _, role in ipairs(header.roles) do
                rowY[role] = y
                y = y + ROW
            end
            y = y + 4
        end
    end
    listFoot:ClearAllPoints()
    listFoot:SetPoint("TOPLEFT", 0, -(y + 4))
    for _, row in ipairs(roleRows) do
        local role = row.roleId
        if not rowY[role] then
            row:Hide()
        else
            row:ClearAllPoints()
            row:SetPoint("TOPLEFT", 8, -rowY[role])
            row:Show()
            local action = ns.ResolveRole(role)
            if row.look then
                row:SetSelected(role == UI.detailRole)
            elseif role == UI.detailRole then
                SetSkin(row, C_GOLD_BG, C_GOLD)
            else
                SetSkin(row, C_PANEL, C_PANEL)
            end
            row.name:SetText(RoleName(role)
                .. ((TiboRoleBindCharDB.overrides[role] or TiboRoleBindCharDB.macros[role]) and (" " .. Hex(C_GOLD) .. "*|r") or ""))
            row.keys:SetText(bound[role] or "")
            if action then
                row.icon:SetTexture(ActionIcon(action))
                row.icon:Show()
                row.action:SetText(ActionName(action))
            else
                row.icon:Hide()
                row.action:SetText(Hex(C_EMPTY) .. L["empty"] .. "|r")
            end
        end
    end

    for _, button in ipairs(gearButtons) do
        local forced = TiboRoleBindCharDB.gear[button.gear]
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
        local forced = TiboRoleBindCharDB.spec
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
    local override = TiboRoleBindCharDB.overrides[role]
    local macro = TiboRoleBindCharDB.macros[role]
    local groupColor = UI.roleColor[role] or C_GOLD
    Color(detail.bar, groupColor)
    detail.title:SetText(RoleName(role) .. "  " .. Hex(UI.C_FAINT) .. "(" .. role .. ")|r")
    detail.desc:SetText(L["desc." .. role])
    if action then
        Color(detail.rim, groupColor)
        detail.icon:SetTexture(ActionIcon(action))
        detail.action:SetText(ActionName(action))
    else
        Color(detail.rim, C_EMPTY)
        detail.icon:SetTexture(UNKNOWN_ICON)
        detail.action:SetText(Hex(C_EMPTY) .. EmptyReason(role) .. "|r")
    end
    -- An own choice replaces the class default, so nothing comes next.
    detail.note:SetText((override or macro) and
        L["Your own choice for this character. It replaces the class default, including its per-stance, per-form and stealth spells."]
        or NextText(role) or "")
    detail.candidates:SetText(CandidateText(role))
    SetState(detail.reset, (override or macro) and "normal" or "disabled")
    detail.macroLabel:SetText(macro and L["Macro for this role, this character only (yours):"] or L["Macro for this role, this character only (written by TiboRoleBind; edit it to make it yours):"])
    -- Never overwrite what the player is typing.
    if not detail.macro:HasFocus() then
        detail.macro:SetText(macro or (action and ns.MacroText(action)) or "")
    end

    local spells = KnownSpells()
    for index, spell in ipairs(spells) do
        local button = gridButtons[index]
        if not button then
            button = CreateFrame("Button", nil, detail.card)
            button:SetSize(GRID - 3, GRID - 3)
            button:SetPoint("TOPLEFT", detail.gridX + ((index - 1) % GRID_COLUMNS) * GRID,
                -(detail.gridY + math.floor((index - 1) / GRID_COLUMNS) * GRID))
            -- A rim around the icon: gold on the spell chosen for the role,
            -- white under the mouse.
            button.rim = button:CreateTexture(nil, "BACKGROUND")
            button.rim:SetAllPoints()
            button.icon = button:CreateTexture(nil, "ARTWORK")
            button.icon:SetPoint("TOPLEFT", 1, -1)
            button.icon:SetPoint("BOTTOMRIGHT", -1, 1)
            button.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
            button:SetScript("OnClick", function(self)
                SetOverride(UI.detailRole, "spell:" .. self.spell.id)
            end)
            button:SetScript("OnEnter", function(self)
                Color(self.rim, C_WHITE)
                GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                GameTooltip:AddLine(self.spell.name)
                GameTooltip:Show()
            end)
            button:SetScript("OnLeave", function(self)
                Color(self.rim, self.chosen and C_GOLD or C_EDGE)
                GameTooltip:Hide()
            end)
            gridButtons[index] = button
        end
        button.spell = spell
        button.chosen = override == "spell:" .. spell.id
        Color(button.rim, button.chosen and C_GOLD or C_EDGE)
        button.icon:SetTexture(C_Spell.GetSpellTexture(spell.id) or UNKNOWN_ICON)
        button:Show()
    end
    for index = #spells + 1, #gridButtons do
        gridButtons[index]:Hide()
    end
    local gridRows = math.max(1, math.ceil(#spells / GRID_COLUMNS))
    detail.drop:ClearAllPoints()
    detail.drop:SetPoint("TOPLEFT", detail.gridX, -(detail.gridY + gridRows * GRID + 8))
end
UI.UpdateRolesPage = UpdateRolesPage
