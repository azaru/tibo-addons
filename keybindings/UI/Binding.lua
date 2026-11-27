-- Controls shared by the Keyboard and Mouse tabs: diagram buttons, role palette, inspector.
-- License: GPL-3.0-or-later.
local _, ns = ...
local L = ns.L
local UI = ns.UI
local AREA_W, C_BOUND, C_CONTROL, C_DISABLED = UI.AREA_W, UI.C_BOUND, UI.C_CONTROL, UI.C_DISABLED
local C_EDGE, C_EDGE_STRONG, C_EMPTY, C_GOLD = UI.C_EDGE, UI.C_EDGE_STRONG, UI.C_EMPTY, UI.C_GOLD
local C_GOLD_BG, C_MUTED, C_PANEL, C_TEXT, GAP = UI.C_GOLD_BG, UI.C_MUTED, UI.C_PANEL, UI.C_TEXT, UI.GAP
local HEADER, SIDE_W, UNIT, UNKNOWN_ICON, WIDTH = UI.HEADER, UI.SIDE_W, UI.UNIT, UI.UNKNOWN_ICON, UI.WIDTH
local chips, layerButtons, mouseButtons = UI.chips, UI.layerButtons, UI.mouseButtons
local ActionIcon, ActionName, Color, SetState = UI.ActionIcon, UI.ActionName, UI.Color, UI.SetState
local EmptyReason, FindEntry, FlatButton = UI.EmptyReason, UI.FindEntry, UI.FlatButton
local PaintButton, RoleName, SetLabel, SetSkin = UI.PaintButton, UI.RoleName, UI.SetLabel, UI.SetSkin
local Skin, SlotOf, TargetName, Text = UI.Skin, UI.SlotOf, UI.TargetName, UI.Text

local LAYERS = { { "None", "" }, { "Shift", "SHIFT-" }, { "Ctrl", "CTRL-" }, { "Alt", "ALT-" }, { "Cmd", "META-" } }
local C_DIFF = { 0.388, 0.616, 0.894 } -- a key this character has changed
local BASE = HEADER + 44 + 6 * UNIT -- bottom of the drawing area

UI.scope = "account" -- "account": key edits change every character; "char": only this one
local GROUPS = {
    { "Rotation", { "builder", "finisher", "dot", "aoe", "opener", "maintain_buff", "cd_offensive" } },
    { "Reaction", { "interrupt", "stun_main", "cc_quick", "cc_long" } },
    { "Defense and utility", { "defensive_major", "defensive_minor", "panic", "mobility", "utility",
        "self_heal_ooc", "potion", "mount" } },
    { "Free slots", { "extra_1", "extra_2", "extra_3", "extra_4", "extra_5", "extra_6", "extra_7", "extra_8",
        "extra_9", "extra_10", "extra_11", "extra_12", "extra_13", "extra_14", "extra_15" } },
}
if ns.ROLES[#ns.ROLES] == "pet_back" then -- the classes with a pet (Roles.lua)
    GROUPS[#GROUPS + 1] = { "Pet", { "pet_attack", "pet_back" } }
end

-- Edits ----------------------------------------------------------------------

-- An account edit on a key where this character has its own does not show
-- here: say so, instead of looking like nothing happened.
local function Edited(coveredByCharKey)
    UI.templateArmed = false
    if coveredByCharKey then
        UI.hint = L["This character keeps its own key here; the change applies to the others."]
    end
    ns.RequestApply()
    UI.Refresh()
end

-- Replaces UI.Assign of Common.lua, which edited the template list in place.
local function Assign(button, role)
    local slot = SlotOf(button)
    if slot then
        Edited(ns.SetSlot(slot, role, UI.scope == "char"))
    else
        UI.Refresh() -- a key that cannot be bound: only the selection moved
    end
end
UI.Assign = Assign

-- What the player's own bindings do on the slot's key, or nil.
local function GameCommand(slot)
    local key = slot and ns.ResolvedKey(slot)
    if not (key and GetBindingAction) then
        return nil
    end
    -- false: ignore override bindings, which hide the player's own binding.
    -- warcraft.wiki.gg, tagged for Forever 1.60.1: without checkOverride only
    -- the player's own bindings are consulted, and "" means none.
    local ok, command = pcall(GetBindingAction, key, false)
    if not ok or type(command) ~= "string" or command == "" then
        return nil
    end
    -- Seen in game (/rolebind check, 2026-11-26): the names exist.
    return _G["BINDING_NAME_" .. command] or command
end
UI.GameCommand = GameCommand

-- Diagram buttons (keys and mouse callouts) ----------------------------------

local function MouseLabel(def, text)
    return L[text]
end
UI.MouseLabel = MouseLabel

local function ButtonTitle(button)
    local def = button.mouseDef
    return def and MouseLabel(def, def.label) or button.keyDef[1]
end

-- The names of the other layers on which the button's key has a role.
local function OtherLayers(button)
    local def, names = button.mouseDef, {}
    local key = button.keyDef and (UI.Calibration()[button.keyDef[1]] or button.keyDef[2])
    if not (def and def.key or key) then
        return names
    end
    for _, layer in ipairs(LAYERS) do
        if layer[2] ~= UI.layer then
            local slot = def and { mouse = def.id, mod = layer[2] ~= "" and layer[2] or nil } or { key = layer[2] .. key }
            if FindEntry(slot) then
                names[#names + 1] = L[layer[1]]
            end
        end
    end
    return names
end

local function ShowTooltip(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:AddLine(ButtonTitle(self))
    local slot = SlotOf(self)
    if not slot then
        GameTooltip:AddLine(self.mouseDef and L["Unused button"] or L["Key name unknown (calibrate it)"], 0.6, 0.6, 0.6)
    else
        local _, entry = FindEntry(slot)
        if entry then
            local action = ns.ResolveRole(entry.role)
            local target = entry.target and (" @" .. TargetName(entry.target)) or ""
            GameTooltip:AddLine(RoleName(entry.role) .. target, C_GOLD[1], C_GOLD[2], C_GOLD[3])
            if action then
                GameTooltip:AddLine(ActionName(action), 1, 1, 1)
            else
                GameTooltip:AddLine(EmptyReason(entry.role), 1, 0.4, 0.4, true)
            end
        else
            GameTooltip:AddLine(L["Free"], 0.6, 0.6, 0.6)
        end
        if ns.CharDiff(slot) then
            GameTooltip:AddLine(L["Changed on this character"], C_DIFF[1], C_DIFF[2], C_DIFF[3])
        end
        local others = OtherLayers(self)
        if #others > 0 then
            GameTooltip:AddLine(L["Also on: %s"]:format(table.concat(others, ", ")), 0.6, 0.6, 0.6)
        end
    end
    GameTooltip:Show()
end

local function HideTooltip()
    GameTooltip:Hide()
end
UI.HideTooltip = HideTooltip

local function OnDiagramClick(self, mouseClick)
    if UI.calibrating and self.keyDef then
        UI.CalibrateKey(self)
        return
    end
    if mouseClick == "RightButton" then
        UI.selected = self
        Assign(self, nil)
    else
        -- A second click on the selected key deselects it.
        UI.selected = (UI.selected ~= self) and self or nil
        UI.Refresh()
    end
end

local function CreateDiagramButton(parent, width, height)
    local button = CreateFrame("Button", nil, parent)
    button:SetSize(width, height)
    button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    Skin(button, C_CONTROL, C_EDGE)

    button.icon = button:CreateTexture(nil, "ARTWORK")
    button.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    button.label = Text(button, "GameFontHighlightSmall", C_MUTED)
    button.tag = Text(button, "GameFontHighlightSmall", C_GOLD)
    button.role = Text(button)
    button.role:SetJustifyH("LEFT")
    -- A thin bar on the left edge: this character's key differs from the account's.
    button.diff = button:CreateTexture(nil, "ARTWORK")
    Color(button.diff, C_DIFF)
    button.diff:SetPoint("TOPLEFT", 1, -1)
    button.diff:SetPoint("BOTTOMLEFT", 1, 1)
    button.diff:SetWidth(2)
    button.diff:Hide()
    -- A gold corner: the key has a role on another layer too.
    button.layerMark = button:CreateTexture(nil, "OVERLAY")
    Color(button.layerMark, C_GOLD)
    button.layerMark:SetSize(5, 5)
    button.layerMark:SetPoint("TOPRIGHT", -2, -2)
    button.layerMark:Hide()

    button:SetScript("OnClick", OnDiagramClick)
    button:SetScript("OnEnter", ShowTooltip)
    button:SetScript("OnLeave", HideTooltip)
    return button
end
UI.CreateDiagramButton = CreateDiagramButton

-- Paints a diagram button and returns its state colour (for its marker).
local function UpdateDiagramButton(button)
    local slot = SlotOf(button)
    local entry, action
    if slot then
        local _
        _, entry = FindEntry(slot)
        action = entry and ns.ResolveRole(entry.role)
    end

    local edge, background = C_EDGE, C_CONTROL
    if not slot then
        background = C_DISABLED
    elseif entry then
        edge = action and C_BOUND or C_EMPTY
    end
    local state = edge
    if button == UI.selected then
        edge, background = C_GOLD, C_GOLD_BG
    end
    SetSkin(button, background, edge)
    if slot and ns.CharDiff(slot) then
        button.diff:Show()
    else
        button.diff:Hide()
    end

    if action then
        button.icon:SetTexture(ActionIcon(action))
        button.icon:Show()
    else
        button.icon:Hide()
    end
    -- A callout has room for the role name; a key shows the icon, or a red
    -- mark when the role has no spell.
    if button.mouseDef then
        button.role:SetText(entry and RoleName(entry.role) or "")
    else
        button.role:SetText(entry and not action and "|cffc0504d!|r" or "")
    end
    button.tag:SetText(entry and entry.target and "@" or "")
    if #OtherLayers(button) > 0 then
        button.layerMark:Show()
    else
        button.layerMark:Hide()
    end
    return state
end
UI.UpdateDiagramButton = UpdateDiagramButton

-- Role palette ---------------------------------------------------------------

local function DropRole(role)
    for _, list in ipairs({ UI.keyButtons, mouseButtons }) do
        for _, button in ipairs(list) do
            if button:IsVisible() and button:IsMouseOver() then
                UI.selected = button
                Assign(button, role)
                return
            end
        end
    end
end

-- The diagram button a role is bound to on the current layer, and its tab.
local function ButtonOf(role)
    for _, list in ipairs({ { UI.keyButtons, "Keyboard" }, { mouseButtons, "Mouse" } }) do
        for _, button in ipairs(list[1]) do
            local slot = (button.keyDef or button:IsShown()) and SlotOf(button)
            local _, entry = FindEntry(slot)
            if entry and entry.role == role then
                return button, list[2]
            end
        end
    end
end

-- With a key selected, a role chip assigns the role to it. With nothing
-- selected it shows where the role is: it selects that key, on its tab.
local function PickRole(role)
    if UI.selected and SlotOf(UI.selected) then
        Assign(UI.selected, role)
        return
    end
    local button, page = ButtonOf(role)
    if button then
        UI.selected, UI.tab = button, page
    else
        UI.hint = L["%s is not assigned on this layer. Select a key, then choose it."]:format(RoleName(role))
    end
    UI.Refresh()
end

-- Role chips in labelled groups; a row wraps when a locale needs it.
local function CreatePalette(parent)
    local y = 0
    for _, group in ipairs(GROUPS) do
        local label = Text(parent, "GameFontHighlightSmall", C_MUTED)
        label:SetPoint("TOPLEFT", 0, -(y + 5))
        label:SetText(L[group[1]])
        local x = 130
        for _, role in ipairs(group[2]) do
            local chip = FlatButton(parent, 60, "", function() PickRole(role) end)
            local width = SetLabel(chip, RoleName(role))
            if role:find("^extra_") then
                -- A free slot's name says nothing: the icon of what it
                -- casts on this character goes with it (UpdateChip).
                width = width + 16
                chip:SetWidth(width)
                chip.text:ClearAllPoints()
                chip.text:SetPoint("CENTER", 8, 0)
                chip.icon = chip:CreateTexture(nil, "ARTWORK")
                chip.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
                chip.icon:SetSize(14, 14)
                chip.icon:SetPoint("LEFT", 4, 0)
            end
            if x + width > WIDTH - 40 then
                x, y = 130, y + 26
            end
            chip:SetPoint("TOPLEFT", x, -y)
            chip:RegisterForDrag("LeftButton")
            chip:SetScript("OnDragStop", function() DropRole(role) end)
            chip:SetScript("OnEnter", function(self)
                PaintButton(self, true)
                GameTooltip:SetOwner(self, "ANCHOR_TOP")
                GameTooltip:AddLine(RoleName(role) .. "  (" .. role .. ")", C_GOLD[1], C_GOLD[2], C_GOLD[3])
                GameTooltip:AddLine(L["desc." .. role], 0.8, 0.8, 0.8, true)
                local action = ns.ResolveRole(role)
                if action then
                    GameTooltip:AddLine(L["Now casts: %s"]:format(ActionName(action)), 1, 1, 1)
                end
                GameTooltip:Show()
            end)
            chip:SetScript("OnLeave", function(self)
                PaintButton(self, false)
                GameTooltip:Hide()
            end)
            chip.roleId = role
            chips[#chips + 1] = chip
            x = x + width + 4
        end
        y = y + 28
    end
end

-- The icon of a free slot's chip, and the number of roles on each layer in
-- its button.
local function UpdateBindBar()
    for _, chip in ipairs(chips) do
        if chip.icon then
            local action = ns.ResolveRole(chip.roleId)
            if action then
                chip.icon:SetTexture(ActionIcon(action))
                chip.icon:Show()
            else
                chip.icon:Hide()
            end
        end
    end
    for index, button in ipairs(layerButtons) do
        local count = 0
        for _, entry in ipairs(ns.Template()) do
            local prefix = ""
            if entry.mouse then
                prefix = entry.mod or ""
            else
                for _, layer in ipairs(LAYERS) do
                    if layer[2] ~= "" and entry.key:sub(1, #layer[2]) == layer[2] then
                        prefix = layer[2]
                    end
                end
            end
            count = count + (prefix == button.prefix and 1 or 0)
        end
        button.text:SetText(L[LAYERS[index][1]] .. (count > 0 and (" (" .. count .. ")") or ""))
    end
    SetState(UI.undoButton, ns.HasBackup() and "normal" or "disabled")
end
UI.UpdateBindBar = UpdateBindBar

-- Inspector: details of the selected key or mouse button ----------------------

local function CreateInspector(parent)
    local inspector = CreateFrame("Frame", nil, parent)
    UI.inspector = inspector
    inspector:SetSize(SIDE_W, 6 * UNIT - GAP + 28) -- room for the buttons of a changed key
    inspector:SetPoint("TOPLEFT", 20 + AREA_W + 12, -(HEADER + 44))
    Skin(inspector, C_PANEL, C_EDGE)
    local width = SIDE_W - 20

    inspector.title = Text(inspector, "GameFontNormalLarge", C_GOLD)
    inspector.title:SetPoint("TOPLEFT", 10, -10)
    inspector.title:SetWidth(width)
    inspector.title:SetJustifyH("LEFT")
    inspector.title:SetWordWrap(false)
    -- Each block hangs from the one above, so a long label pushes the rest
    -- down instead of running over it.
    inspector.key = Text(inspector, "GameFontHighlightSmall", C_MUTED)
    inspector.key:SetPoint("TOPLEFT", 10, -30)
    inspector.key:SetWidth(width)
    inspector.key:SetJustifyH("LEFT")
    inspector.game = Text(inspector, "GameFontHighlightSmall", C_MUTED)
    inspector.game:SetPoint("TOPLEFT", inspector.key, "BOTTOMLEFT", 0, -2)
    inspector.game:SetWidth(width)
    inspector.game:SetJustifyH("LEFT")

    inspector.icon = inspector:CreateTexture(nil, "ARTWORK")
    inspector.icon:SetSize(32, 32)
    inspector.icon:SetPoint("TOPLEFT", inspector.game, "BOTTOMLEFT", 0, -8)
    inspector.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    inspector.role = Text(inspector, "GameFontNormal", C_TEXT)
    inspector.role:SetPoint("TOPLEFT", inspector.icon, "TOPRIGHT", 8, 0)
    inspector.spell = Text(inspector, "GameFontHighlightSmall", C_MUTED)
    inspector.spell:SetPoint("TOPLEFT", inspector.icon, "TOPRIGHT", 8, -16)
    inspector.spell:SetWidth(width - 40)
    inspector.spell:SetJustifyH("LEFT")
    inspector.spell:SetWordWrap(false)

    inspector.body = Text(inspector, "GameFontHighlightSmall", C_MUTED)
    inspector.body:SetPoint("TOPLEFT", inspector.icon, "BOTTOMLEFT", 0, -10)
    inspector.body:SetWidth(width)
    inspector.body:SetJustifyH("LEFT")

    inspector.target = FlatButton(inspector, width, "", function()
        local slot = UI.selected and SlotOf(UI.selected)
        if slot then
            Edited(ns.CycleTarget(slot, UI.scope == "char"))
        end
    end)
    inspector.target:SetPoint("BOTTOMLEFT", 10, 36)
    inspector.remove = FlatButton(inspector, width, L["Remove"], function()
        if UI.selected then
            Assign(UI.selected, nil)
        end
    end)
    inspector.remove:SetPoint("BOTTOMLEFT", 10, 10)
    -- Only for a key this character has changed.
    inspector.account = FlatButton(inspector, width, L["Use the account key"], function()
        local slot = UI.selected and SlotOf(UI.selected)
        if slot then
            ns.UseAccountKey(slot)
            Edited(false)
        end
    end)
    inspector.diffNote = Text(inspector, "GameFontHighlightSmall", C_DIFF)
    inspector.diffNote:SetPoint("BOTTOMLEFT", inspector.account, "TOPLEFT", 0, 4)
    inspector.diffNote:SetWidth(width)
    inspector.diffNote:SetJustifyH("LEFT")

    -- Legend of the border colours, under the panel.
    local items = {
        { C_BOUND, "Assigned" },
        { C_EMPTY, "Role without a spell" },
        { C_EDGE_STRONG, "Free" },
        { C_DIFF, "Changed on this character" },
        { C_GOLD, "Role on another layer" },
    }
    for index, item in ipairs(items) do
        local swatch = inspector:CreateTexture(nil, "ARTWORK")
        swatch:SetSize(8, 8)
        Color(swatch, item[1])
        swatch:SetPoint("TOPLEFT", inspector, "BOTTOMLEFT", 2, -(10 + (index - 1) * 14))
        local text = Text(inspector, "GameFontHighlightSmall", C_MUTED)
        text:SetPoint("LEFT", swatch, "RIGHT", 6, 0)
        text:SetWidth(width - 14)
        text:SetJustifyH("LEFT")
        text:SetWordWrap(false)
        text:SetText(L[item[2]])
    end
end
UI.CreateInspector = CreateInspector

local function UpdateInspector()
    local inspector = UI.inspector
    local slot = UI.selected and SlotOf(UI.selected)
    local _, entry = FindEntry(slot)
    local action = entry and ns.ResolveRole(entry.role)

    local def = UI.selected and UI.selected.mouseDef
    inspector.title:SetText(def and MouseLabel(def, def.short) or UI.selected and UI.selected.keyDef[1] or "")
    local keyName = slot and (slot.key or ((slot.mod or "") .. def.key)) or ""
    inspector.key:SetText(def and (L[def.label] .. (keyName ~= "" and ("  ·  " .. keyName) or "")) or keyName)
    if entry then
        inspector.icon:SetTexture(action and ActionIcon(action) or UNKNOWN_ICON)
        inspector.icon:Show()
        inspector.role:SetText(RoleName(entry.role))
        inspector.spell:SetText(action and ActionName(action) or ("|cffff6666" .. L["empty"] .. "|r"))
    else
        inspector.icon:Hide()
        inspector.role:SetText("")
        inspector.spell:SetText("")
    end

    local body
    if not UI.selected then
        body = L["Select a key or a mouse button."]
    elseif not slot then
        body = UI.selected.mouseDef and L["Unused button"] or L["Key name unknown (calibrate it)"]
    elseif not entry then
        body = L["No role assigned."]
    elseif action then
        body = L["desc." .. entry.role]
    else
        body = "|cffff6666" .. EmptyReason(entry.role) .. "|r"
    end
    if slot and def and def.ghub then
        body = body .. "\n\n" .. L["Needs %s assigned in the mouse software"]:format(def.key)
    end
    inspector.body:SetText(body)

    if entry then
        inspector.target.text:SetText(L["Target: %s"]:format(TargetName(entry.target)))
        inspector.target:Show()
        inspector.remove:Show()
    else
        inspector.target:Hide()
        inspector.remove:Hide()
    end

    local game = GameCommand(slot)
    inspector.game:SetText(game and L["In the game: %s"]:format(game) or "")
    if slot and ns.CharDiff(slot) then
        local base = ns.AccountEntry(slot)
        inspector.diffNote:SetText(L["Changed on this character. Account: %s."]
            :format(base and RoleName(base.role) or L["nothing"]))
        inspector.diffNote:Show()
        -- Above the other buttons, or at the bottom when the key has none.
        inspector.account:ClearAllPoints()
        inspector.account:SetPoint("BOTTOMLEFT", 10, entry and 62 or 10)
        inspector.account:Show()
    else
        inspector.diffNote:Hide()
        inspector.account:Hide()
    end

    -- Scope switch and discard button, under the drawing.
    local char, count = UI.scope == "char", ns.CharDiffCount()
    SetLabel(UI.scopeButton, char and L["Editing: this character"] or L["Editing: all characters"], 200)
    SetState(UI.scopeButton, char and "active" or "normal")
    if count == 0 then
        UI.dropButton:Hide()
    else
        SetLabel(UI.dropButton, UI.templateArmed and L["Click again to confirm"]
            or L["Discard differences (%d)"]:format(count), 170)
        SetState(UI.dropButton, UI.templateArmed and "active" or "normal")
        UI.dropButton:Show()
    end
end
UI.UpdateInspector = UpdateInspector

-- Keyboard and Mouse tabs: shared controls -----------------------------------

local function CreateBindBar(parent)
    UI.bindBar = CreateFrame("Frame", nil, parent)
    UI.bindBar:SetSize(WIDTH - 40, 30)
    UI.bindBar:SetPoint("TOPLEFT", 20, -(HEADER + 10))

    local label = Text(UI.bindBar, "GameFontHighlightSmall", C_MUTED)
    label:SetPoint("TOPLEFT", 0, -5)
    label:SetText(L["Layer:"])

    local x = 56
    for _, def in ipairs(LAYERS) do
        local button = FlatButton(UI.bindBar, 84, L[def[1]], function()
            UI.layer = def[2]
            UI.templateArmed = false -- a confirmation asked on another layer
            UI.Refresh()
        end)
        button.prefix = def[2]
        button:SetPoint("TOPLEFT", x, 0)
        layerButtons[#layerButtons + 1] = button
        x = x + 86
    end

    -- Under the drawing area: who a key edit is for, then the hint, then
    -- (Mouse tab only) the setup text, then the palette. The bar is the
    -- parent, so the row follows its visibility.
    local scope = CreateFrame("Frame", nil, UI.bindBar)
    scope:SetSize(AREA_W, 22)
    scope:SetPoint("TOPLEFT", parent, "TOPLEFT", 20, -(BASE + 4))
    UI.scopeButton = FlatButton(scope, 200, "", function()
        UI.scope = UI.scope == "char" and "account" or "char"
        UI.templateArmed = false
        UI.Refresh()
    end)
    UI.scopeButton:SetPoint("TOPLEFT", 0, 0)
    -- Two clicks, like the template reset of the General tab.
    UI.dropButton = FlatButton(scope, 170, "", function()
        if UI.templateArmed then
            ns.DropCharDiffs()
            print(L["RoleBind: this character's key differences were discarded."] .. " "
                .. L["You can undo this in the Share tab (Restore previous layout)."])
            ns.RequestApply()
        end
        UI.templateArmed = not UI.templateArmed
        UI.Refresh()
    end)
    UI.dropButton:SetPoint("LEFT", UI.scopeButton, "RIGHT", 8, 0)
    -- One level: the last key change, import, reset or layer move. A second
    -- click brings the change back.
    UI.undoButton = FlatButton(scope, 110, L["Undo"], function()
        if ns.RestoreTemplate() then
            UI.templateArmed = false
            ns.RequestApply()
            UI.Refresh()
        end
    end)
    UI.undoButton:SetPoint("TOPRIGHT", 0, 0)

    UI.hintText = Text(parent, "GameFontHighlightSmall", C_MUTED)
    UI.hintText:SetPoint("TOPLEFT", 20, -(BASE + 32))
    UI.hintText:SetWidth(AREA_W)
    UI.hintText:SetJustifyH("LEFT")

    UI.palette = CreateFrame("Frame", nil, parent)
    UI.palette:SetSize(WIDTH - 40, 140)
    UI.palette:SetPoint("TOPLEFT", 20, -(BASE + 90))
    CreatePalette(UI.palette)
end
UI.CreateBindBar = CreateBindBar
