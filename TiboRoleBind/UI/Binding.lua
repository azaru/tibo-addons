-- Controls shared by the Keyboard and Mouse tabs: diagram buttons, role palette, inspector.
-- The drawing area keeps its size; the bar, the palette and the inspector
-- take the rest of the window's width (UI.resizers).
-- License: GPL-3.0-or-later.
local _, ns = ...
local L = ns.L
local UI = ns.UI
local AREA_W, C_CONTROL, C_DISABLED, C_DIFF = UI.AREA_W, UI.C_CONTROL, UI.C_DISABLED, UI.C_DIFF
local C_EDGE, C_EMPTY, C_GOLD, C_BLACK, C_WHITE = UI.C_EDGE, UI.C_EMPTY, UI.C_GOLD, UI.C_BLACK, UI.C_WHITE
local C_GOLD_BG, C_MUTED, C_TEXT, C_FAINT = UI.C_GOLD_BG, UI.C_MUTED, UI.C_TEXT, UI.C_FAINT
local HEADER, SIDE_W, UNIT, UNKNOWN_ICON, WIDTH = UI.HEADER, UI.SIDE_W, UI.UNIT, UI.UNKNOWN_ICON, UI.WIDTH
local chips, layerButtons, mouseButtons = UI.chips, UI.layerButtons, UI.mouseButtons
local ActionIcon, ActionName, Color, SetState = UI.ActionIcon, UI.ActionName, UI.Color, UI.SetState
local EmptyReason, FindEntry, FlatButton = UI.EmptyReason, UI.FindEntry, UI.FlatButton
local PaintButton, RoleName, SetLabel, SetSkin = UI.PaintButton, UI.RoleName, UI.SetLabel, UI.SetSkin
local Skin, SlotOf, TargetName, Text = UI.Skin, UI.SlotOf, UI.TargetName, UI.Text
local Hex = UI.Hex

local LAYERS = { { "No modifier", "" }, { "Shift", "SHIFT-" }, { "Ctrl", "CTRL-" }, { "Alt", "ALT-" }, { "Cmd", "META-" } }
local BASE = HEADER + 48 + 6 * UNIT -- bottom of the drawing area

UI.scope = "account" -- "account": key edits change every character; "char": only this one
local GROUPS = {
    { "Rotation", { "builder", "finisher", "dot", "aoe", "opener", "maintain_buff", "cd_offensive" } },
    { "Reaction", { "interrupt", "stun_main", "cc_quick", "cc_long" } },
    { "Defense and utility", { "defensive_major", "defensive_minor", "panic", "mobility", "utility",
        "self_heal_ooc", "potion", "mount", "zoom_in", "zoom_out" } },
    { "Free slots", { "extra_1", "extra_2", "extra_3", "extra_4", "extra_5", "extra_6", "extra_7", "extra_8",
        "extra_9", "extra_10", "extra_11", "extra_12", "extra_13", "extra_14", "extra_15" } },
}
if ns.ROLES[#ns.ROLES] == "pet_back" then -- the classes with a pet (Roles.lua)
    GROUPS[#GROUPS + 1] = { "Pet", { "pet_attack", "pet_back" } }
end

-- Every role in the order of the groups above: the Roles tab lists them so.
UI.ROLE_ORDER = {}
for _, group in ipairs(GROUPS) do
    for _, role in ipairs(group[2]) do
        if ns.ROLE_SET[role] then
            UI.ROLE_ORDER[#UI.ROLE_ORDER + 1] = role
        end
    end
end
UI.detailRole = UI.ROLE_ORDER[1]
-- The groups, for the Roles tab, and the colour each role wears.
UI.GROUPS = GROUPS
for _, group in ipairs(GROUPS) do
    for _, role in ipairs(group[2]) do
        UI.roleColor[role] = UI.GROUP_COLORS[group[1]]
    end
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
    -- Seen in game (/trb check, 2026-11-26): the names exist.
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
    self.hover:Show()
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
            GameTooltip:AddLine(L["Unassigned"], 0.6, 0.6, 0.6)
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

local function HideTooltip(self)
    if self and self.hover then
        self.hover:Hide()
    end
    GameTooltip:Hide()
end
UI.HideTooltip = HideTooltip

-- A spell from the spellbook or an item from the bags, dropped on a key or
-- on the panel of the selected one: that key casts it on this character
-- (ns.CastOnSlot). The hint line says what was done.
local function DropOnKey(button)
    local value, slot = UI.CursorValue(), button and SlotOf(button)
    if not value then
        return false
    end
    if not slot then
        UI.hint = L["That key cannot be used: pick another one."]
        UI.Refresh()
        return true
    end
    ClearCursor()
    UI.selected = button
    local role = ns.CastOnSlot(slot, value)
    if role then
        UI.hint = L["Done: %s now casts it, on this character only. Change it again in the Roles tab."]:format(RoleName(role))
    else
        UI.hint = L["No free slot is left for this key. Empty one in the Roles tab, or give the key a role first."]
    end
    UI.templateArmed = false
    ns.RequestApply()
    UI.Refresh()
    return true
end
UI.DropOnKey = DropOnKey

local function OnDiagramClick(self, mouseClick)
    if DropOnKey(self) then
        return -- the click delivered what the cursor was holding
    end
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
    -- The front face of the keycap: a strip along the bottom, darker than
    -- the top, or in the colour of the role's group.
    button.lip = button:CreateTexture(nil, "BORDER")
    button.lip:SetPoint("BOTTOMLEFT", 1, 1)
    button.lip:SetPoint("BOTTOMRIGHT", -1, 1)
    button.lip:SetHeight(3)

    button.icon = button:CreateTexture(nil, "ARTWORK")
    button.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    -- Over the icon: a gold wash on the selected key, a light one under the
    -- mouse.
    button.wash = button:CreateTexture(nil, "OVERLAY")
    button.wash:SetPoint("TOPLEFT", 1, -1)
    button.wash:SetPoint("BOTTOMRIGHT", -1, 1)
    Color(button.wash, C_GOLD, 0.2)
    button.wash:Hide()
    button.hover = button:CreateTexture(nil, "OVERLAY")
    button.hover:SetPoint("TOPLEFT", 1, -1)
    button.hover:SetPoint("BOTTOMRIGHT", -1, 1)
    Color(button.hover, C_WHITE, 0.08)
    button.hover:Hide()
    -- Outlined: the name of a key sits on the corner of its icon.
    button.label = Text(button, "GameFontHighlightSmall", C_MUTED, 10, true)
    button.tag = Text(button, "GameFontHighlightSmall", C_GOLD, 9, true)
    button.role = Text(button)
    button.role:SetJustifyH("LEFT")
    -- A thin bar on the left edge: this character's key differs from the account's.
    button.diff = button:CreateTexture(nil, "OVERLAY")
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
    button:SetScript("OnReceiveDrag", DropOnKey)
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
    if entry and (button.keyDef or button:IsShown()) then
        UI.layerRoles[entry.role] = true
    end

    -- The border and the front of the keycap wear the colour of the role's
    -- group; red when the role has no spell on this character.
    local edge, background, text = C_EDGE, C_CONTROL, C_MUTED
    local lip, lipAlpha = C_BLACK, 0.28
    if not slot then
        background, text = C_DISABLED, C_FAINT
    elseif entry then
        edge = action and (UI.roleColor[entry.role] or UI.C_BOUND) or C_EMPTY
        lip, lipAlpha, text = edge, 0.9, C_TEXT
    end
    local state = edge
    if button == UI.selected then
        edge, background, lip, lipAlpha, text = C_GOLD, C_GOLD_BG, C_GOLD, 1, C_GOLD
        button.wash:Show()
    else
        button.wash:Hide()
    end
    SetSkin(button, background, edge)
    Color(button.lip, lip, lipAlpha)
    button.label:SetTextColor(text[1], text[2], text[3])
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
        button.role:SetText(entry and not action and Hex(C_EMPTY) .. "!|r" or "")
    end
    -- "@": its own target; a number: a lower rank of its spell.
    button.tag:SetText(entry and ((entry.target and "@" or "") .. (entry.rank and ("R" .. entry.rank) or "")) or "")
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

-- Role chips in labelled groups, each group in its colour; a row wraps when
-- a locale needs it. Returns the height the groups take.
local function CreatePalette(parent)
    local y = 10
    local first, limit = 140, WIDTH - 40 - 10
    for _, group in ipairs(GROUPS) do
        local color = UI.GROUP_COLORS[group[1]]
        local dot = parent:CreateTexture(nil, "ARTWORK")
        Color(dot, color)
        dot:SetSize(6, 6)
        dot:SetPoint("TOPLEFT", 14, -(y + 9))
        local label = Text(parent, "GameFontHighlightSmall", C_MUTED)
        -- Centred on the row; a long name takes two lines.
        label:SetPoint("LEFT", parent, "TOPLEFT", 26, -(y + 12))
        label:SetWidth(first - 26 - 6)
        label:SetJustifyH("LEFT")
        label:SetText(L[group[1]])
        local x = first
        for _, role in ipairs(group[2]) do
            local chip = FlatButton(parent, 60, "", function() PickRole(role) end)
            local width = SetLabel(chip, RoleName(role)) - 4
            chip.textX = 1
            if role:find("^extra_") then
                -- A free slot's name says nothing: the icon of what it
                -- casts on this character goes with it (UpdateChip).
                width = width + 16
                chip.textX = 9
                chip.icon = chip:CreateTexture(nil, "ARTWORK")
                chip.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
                chip.icon:SetSize(14, 14)
                chip.icon:SetPoint("LEFT", 7, 0)
            end
            chip:SetWidth(width)
            chip.text:ClearAllPoints()
            chip.text:SetPoint("CENTER", chip.textX, 0)
            -- The colour of its group, on its left edge.
            local bar = chip:CreateTexture(nil, "ARTWORK")
            Color(bar, color)
            bar:SetPoint("TOPLEFT", 1, -1)
            bar:SetPoint("BOTTOMLEFT", 1, 1)
            bar:SetWidth(2)
            if x + width > limit then
                x, y = first, y + 28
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
                if self.dim then
                    GameTooltip:AddLine(L["%s is not assigned on this layer. Select a key, then choose it."]
                        :format(RoleName(role)), 0.6, 0.6, 0.6, true)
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
    return y + 6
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
        button.text:SetText(L[LAYERS[index][1]] .. (count > 0 and ("  " .. Hex(C_MUTED) .. count .. "|r") or ""))
    end
    SetState(UI.undoButton, ns.HasBackup() and "normal" or "disabled")
end
UI.UpdateBindBar = UpdateBindBar

-- Inspector: details of the selected key or mouse button ----------------------

local TARGETS = { "default", "player", "focus", "mouseover" }

local function CreateInspector(parent)
    local inspector = UI.Card(parent, SIDE_W, 6 * UNIT + 32) -- down to the scope row
    UI.inspector = inspector
    inspector:SetPoint("TOPLEFT", 20 + AREA_W + 12, -(HEADER + 48))
    local width = SIDE_W - 24

    inspector.title = Text(inspector, "GameFontNormalLarge", C_GOLD, 18)
    inspector.title:SetPoint("TOPLEFT", 12, -12)
    inspector.title:SetWidth(width)
    inspector.title:SetJustifyH("LEFT")
    inspector.title:SetWordWrap(false)
    -- Each block hangs from the one above, so a long label pushes the rest
    -- down instead of running over it.
    inspector.key = Text(inspector, "GameFontHighlightSmall", C_MUTED)
    inspector.key:SetPoint("TOPLEFT", inspector.title, "BOTTOMLEFT", 0, -4)
    inspector.key:SetWidth(width)
    inspector.key:SetJustifyH("LEFT")
    inspector.game = Text(inspector, "GameFontHighlightSmall", C_MUTED)
    inspector.game:SetPoint("TOPLEFT", inspector.key, "BOTTOMLEFT", 0, -2)
    inspector.game:SetWidth(width)
    inspector.game:SetJustifyH("LEFT")

    -- The icon of what the key casts, in a thin frame of its group's colour.
    inspector.rim = inspector:CreateTexture(nil, "ARTWORK")
    inspector.rim:SetSize(38, 38)
    inspector.rim:SetPoint("TOPLEFT", inspector.game, "BOTTOMLEFT", 0, -10)
    inspector.icon = inspector:CreateTexture(nil, "OVERLAY")
    inspector.icon:SetPoint("TOPLEFT", inspector.rim, "TOPLEFT", 1, -1)
    inspector.icon:SetPoint("BOTTOMRIGHT", inspector.rim, "BOTTOMRIGHT", -1, 1)
    inspector.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    inspector.role = Text(inspector, "GameFontNormal", C_TEXT)
    inspector.role:SetPoint("TOPLEFT", inspector.rim, "TOPRIGHT", 10, -4)
    inspector.spell = Text(inspector, "GameFontHighlightSmall", C_MUTED)
    inspector.spell:SetPoint("TOPLEFT", inspector.rim, "TOPRIGHT", 10, -21)
    inspector.spell:SetWidth(width - 48)
    inspector.spell:SetJustifyH("LEFT")
    inspector.spell:SetWordWrap(false)

    inspector.body = Text(inspector, "GameFontHighlightSmall", C_MUTED)
    inspector.body:SetWidth(width)
    inspector.body:SetJustifyH("LEFT")

    -- The panel takes a dropped spell or item for the selected key, and says
    -- so under the mouse.
    inspector:EnableMouse(true)
    inspector:SetScript("OnReceiveDrag", function() DropOnKey(UI.selected) end)
    inspector:SetScript("OnMouseUp", function() DropOnKey(UI.selected) end)
    inspector:SetScript("OnEnter", function(self)
        if UI.selected and SlotOf(UI.selected) then
            UI.SetStatus(L["To make this key cast something else, drag onto it a spell from your spellbook, an item from your bags or one you have equipped (a trinket)."])
        end
    end)
    inspector:SetScript("OnLeave", function() UI.SetStatus(nil) end)

    -- The way to the Roles tab, where the role's spell is chosen from a list.
    inspector.choose = FlatButton(inspector, width, L["Choose what it casts..."], function()
        local _, entry = FindEntry(UI.selected and SlotOf(UI.selected))
        if entry then
            UI.detailRole, UI.tab = entry.role, "Roles"
            UI.Refresh()
        end
    end, "primary")

    -- A lower rank of the key's spell (downranking); the highest by default.
    inspector.rank = UI.Dropdown(inspector, width, function()
        local _, entry = FindEntry(UI.selected and SlotOf(UI.selected))
        local top = inspector.rankTop or 1
        local items = { { false, L["highest (%d)"]:format(top), not (entry and entry.rank and entry.rank < top) } }
        for rank = top - 1, 1, -1 do
            items[#items + 1] = { rank, tostring(rank), entry and entry.rank == rank }
        end
        return items
    end, function(rank)
        local slot = UI.selected and SlotOf(UI.selected)
        if slot then
            Edited(ns.SetRank(slot, UI.scope == "char", rank or nil))
        end
    end)

    inspector.target = UI.Dropdown(inspector, width, function()
        local _, entry = FindEntry(UI.selected and SlotOf(UI.selected))
        local items = {}
        for index, target in ipairs(TARGETS) do
            items[index] = { target, TargetName(target), (entry and entry.target or "default") == target }
        end
        return items
    end, function(target)
        local slot = UI.selected and SlotOf(UI.selected)
        if slot then
            Edited(ns.SetTarget(slot, UI.scope == "char", target ~= "default" and target or nil))
        end
    end)
    inspector.remove = FlatButton(inspector, width, L["Remove"], function()
        if UI.selected then
            Assign(UI.selected, nil)
        end
    end, "danger")
    -- Only for a key this character has changed.
    inspector.account = FlatButton(inspector, width, L["Use the account key"], function()
        local slot = UI.selected and SlotOf(UI.selected)
        if slot then
            ns.UseAccountKey(slot)
            Edited(false)
        end
    end)

    -- As wide as the window leaves right of the drawing area.
    UI.resizers[#UI.resizers + 1] = function(windowWidth)
        local side = windowWidth - 40 - AREA_W - 12
        inspector:SetWidth(side)
        for _, region in ipairs({ inspector.title, inspector.key, inspector.game, inspector.body, inspector.choose,
            inspector.rank, inspector.target, inspector.remove, inspector.account }) do
            region:SetWidth(side - 24)
        end
        inspector.spell:SetWidth(side - 24 - 48)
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
    -- A keyboard key whose name is its title is not written twice.
    local title = inspector.title:GetText()
    inspector.key:SetText(def and (L[def.label] .. (keyName ~= "" and ("  ·  " .. keyName) or "")) or (keyName ~= title and keyName or ""))
    inspector.body:ClearAllPoints()
    if entry then
        local color = action and (UI.roleColor[entry.role] or UI.C_BOUND) or C_EMPTY
        Color(inspector.rim, color)
        inspector.rim:Show()
        inspector.icon:SetTexture(action and ActionIcon(action) or UNKNOWN_ICON)
        inspector.icon:Show()
        inspector.role:SetText(RoleName(entry.role))
        inspector.spell:SetText(action and ActionName(action) or (Hex(C_EMPTY) .. L["empty"] .. "|r"))
        inspector.body:SetPoint("TOPLEFT", inspector.rim, "BOTTOMLEFT", 0, -10)
    else
        inspector.rim:Hide()
        inspector.icon:Hide()
        inspector.role:SetText("")
        inspector.spell:SetText("")
        inspector.body:SetPoint("TOPLEFT", inspector.game, "BOTTOMLEFT", 0, UI.selected and -8 or 0)
    end

    local changed = slot and ns.CharDiff(slot)
    local body
    if not UI.selected then
        body = L["Select a key or a mouse button."]
    elseif not slot then
        body = UI.selected.mouseDef and L["Unused button"] or L["Key name unknown (calibrate it)"]
    elseif changed then
        -- Said here instead of the role's description, which its chip has.
        local base = ns.AccountEntry(slot)
        body = (Hex(C_DIFF) .. L["Changed on this character. Account: %s."] .. "|r")
            :format(base and RoleName(base.role) or L["nothing"])
    elseif not entry then
        body = L["No role assigned."]
    elseif action then
        body = L["desc." .. entry.role]
    else
        body = Hex(C_EMPTY) .. EmptyReason(entry.role) .. "|r"
    end
    if slot and def and def.ghub then
        body = body .. "\n\n" .. L["Needs %s assigned in the mouse software"]:format(def.key)
    end
    inspector.body:SetText(body)

    -- The buttons the key has, stacked from the bottom of the panel up.
    local shown = {}
    if entry then
        shown[#shown + 1] = inspector.remove
        inspector.target.text:SetText(L["Target: %s"]:format(TargetName(entry.target)))
        shown[#shown + 1] = inspector.target
        -- Only for a spell with ranks: the rank shown is the one cast.
        local main = ns.RankedSpell(action)
        local top = main and ns.SpellRank(main.name)
        inspector.rankTop = top and top > 1 and top or nil
        if inspector.rankTop then
            local rank = entry.rank and entry.rank < top and tostring(entry.rank) or L["highest (%d)"]:format(top)
            inspector.rank.text:SetText(L["Rank: %s"]:format(rank))
            shown[#shown + 1] = inspector.rank
        end
        if not ns.KEY_COMMANDS[entry.role] then -- the zoom has nothing to choose
            shown[#shown + 1] = inspector.choose
        end
    end
    if changed then
        shown[#shown + 1] = inspector.account
    end
    for _, button in ipairs({ inspector.remove, inspector.target, inspector.rank, inspector.choose, inspector.account }) do
        button:Hide()
    end
    for index, button in ipairs(shown) do
        button:ClearAllPoints()
        button:SetPoint("BOTTOMLEFT", 12, 12 + (index - 1) * 28)
        button:Show()
    end

    local game = GameCommand(slot)
    inspector.game:SetText(game and L["In the game: %s (covered while TiboRoleBind uses this key)"]:format(game) or "")

    -- Scope switch and discard button, under the drawing.
    local char, count = UI.scope == "char", ns.CharDiffCount()
    SetState(UI.scopeAccount, char and "normal" or "active")
    SetState(UI.scopeChar, char and "active" or "normal")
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
    UI.bindBar:SetSize(WIDTH - 40, 24)
    UI.bindBar:SetPoint("TOPLEFT", 20, -(HEADER + 12))

    local label = Text(UI.bindBar, "GameFontHighlightSmall", C_MUTED)
    label:SetPoint("LEFT", 0, 0)
    label:SetText(L["Modifier:"])

    local x = 88
    for _, def in ipairs(LAYERS) do
        -- The first one, "No modifier", is the long name.
        local width = def[2] == "" and 150 or 84
        local button = FlatButton(UI.bindBar, width, L[def[1]], function()
            UI.layer = def[2]
            UI.templateArmed = false -- a confirmation asked on another layer
            UI.Refresh()
        end)
        button.prefix = def[2]
        button:SetPoint("TOPLEFT", x, 0)
        layerButtons[#layerButtons + 1] = button
        x = x + width + 2
    end

    -- Under the drawing area: who a key edit is for and the undo, then the
    -- palette, then the legend and (Mouse tab only) the setup text. The bar
    -- is the parent, so the row follows its visibility.
    local scope = CreateFrame("Frame", nil, UI.bindBar)
    scope:SetSize(AREA_W, 24)
    scope:SetPoint("TOPLEFT", parent, "TOPLEFT", 20, -(BASE + 8))
    -- A two-state switch: who a key change is for. The lit side is the one
    -- in effect.
    local scopeLabel = Text(scope, "GameFontHighlightSmall", C_MUTED)
    scopeLabel:SetPoint("LEFT", 0, 0)
    scopeLabel:SetText(L["Changes for:"])
    local function ScopeButton(value, text, width, x)
        local button = FlatButton(scope, width, L[text], function()
            UI.scope = value
            UI.templateArmed = false
            UI.Refresh()
        end)
        button:SetPoint("TOPLEFT", x, 0)
        return button
    end
    UI.scopeAccount = ScopeButton("account", "All characters", 140, 96)
    UI.scopeChar = ScopeButton("char", "This character", 120, 238)
    -- Two clicks, like the template reset of the General tab.
    UI.dropButton = FlatButton(scope, 170, "", function()
        if UI.templateArmed then
            ns.DropCharDiffs()
            ns.Say(L["TiboRoleBind: this character's key differences were discarded."] .. " "
                .. L["You can undo this with Undo, in the Keyboard, Mouse and Share tabs."])
            ns.RequestApply()
        end
        UI.templateArmed = not UI.templateArmed
        UI.Refresh()
    end, "danger")
    UI.dropButton:SetPoint("LEFT", UI.scopeChar, "RIGHT", 8, 0)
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

    UI.palette = UI.Card(parent, WIDTH - 40, 100)
    UI.palette:SetPoint("TOPLEFT", 20, -(BASE + 44))
    UI.palette:SetHeight(CreatePalette(UI.palette))

    -- Legend of the marks a key can wear, under the palette (the palette
    -- itself is the legend of the group colours).
    UI.legend = CreateFrame("Frame", nil, UI.palette)
    UI.legend:SetSize(WIDTH - 40, 14)
    UI.legend:SetPoint("TOPLEFT", UI.palette, "BOTTOMLEFT", 0, -8)
    local left = 2
    for _, item in ipairs({
        { C_EMPTY, "Role without a spell" },
        { C_DIFF, "Changed on this character" },
        { C_GOLD, "Role on another layer" },
    }) do
        local swatch = UI.legend:CreateTexture(nil, "ARTWORK")
        swatch:SetSize(8, 8)
        Color(swatch, item[1])
        swatch:SetPoint("LEFT", left, 0)
        local text = Text(UI.legend, "GameFontHighlightSmall", C_MUTED)
        text:SetPoint("LEFT", swatch, "RIGHT", 6, 0)
        text:SetText(L[item[2]])
        left = left + 14 + (text:GetStringWidth() or 100) + 18
    end

    -- Across the window; the chips keep the rows they were given.
    UI.resizers[#UI.resizers + 1] = function(windowWidth)
        for _, region in ipairs({ UI.bindBar, UI.palette, UI.legend }) do
            region:SetWidth(windowWidth - 40)
        end
    end
end
UI.CreateBindBar = CreateBindBar
