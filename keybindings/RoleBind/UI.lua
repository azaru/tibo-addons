-- Configuration window with four tabs: Keyboard, Mouse, Roles and Share.
-- Everything is drawn with flat textures and 1px borders; no image files.
-- License: GPL-3.0-or-later.
local _, ns = ...
local L = ns.L

local WIDTH, HEIGHT = 940, 620
local HEADER = 40
local UNIT = 46            -- size of a 1u keyboard key
local GAP = 2
local AREA_W = 15 * UNIT   -- width of the keyboard / mouse drawing area
local SIDE_W = WIDTH - 40 - AREA_W - 12 -- inspector width
local ROW_H = 20           -- row of the role list
local GRID = 30            -- cell of the spell picker
local GRID_COLUMNS = 18
local UNKNOWN_ICON = 134400 -- question mark

-- Mouse tab geometry (see Devices/Mouse/G502X.lua).
local SIL_X, SIL_Y, SIL_W, SIL_H = 255, 2, 180, 272
local CALL_W, CALL_H, CALL_STEP = 150, 40, 46

local TABS = { "Keyboard", "Mouse", "Roles", "Share", "General" }
local LAYERS = { { "None", "" }, { "Shift", "SHIFT-" }, { "Ctrl", "CTRL-" }, { "Alt", "ALT-" } }
local NEXT_TARGET = { player = "focus" } -- nil -> player -> focus -> nil
local GROUPS = {
    { "Rotation", { "builder", "finisher", "dot", "aoe", "opener", "maintain_buff", "cd_offensive" } },
    { "Reaction", { "interrupt", "stun_main", "cc_quick", "cc_long" } },
    { "Defense and utility", { "defensive_major", "defensive_minor", "panic", "mobility", "utility",
        "self_heal_ooc", "potion", "mount" } },
    { "Free slots", { "extra_1", "extra_2", "extra_3", "extra_4", "extra_5", "extra_6" } },
}
local NOT_BINDABLE = {
    LSHIFT = true, RSHIFT = true, LCTRL = true, RCTRL = true,
    LALT = true, RALT = true, ESCAPE = true,
}

-- Palette.
local C_WINDOW = { 0.059, 0.063, 0.078 }
local C_HEADER = { 0.090, 0.094, 0.118 }
local C_PANEL = { 0.090, 0.094, 0.118 }
local C_CONTROL = { 0.114, 0.122, 0.149 }
local C_HOVER = { 0.160, 0.170, 0.205 }
local C_DISABLED = { 0.075, 0.078, 0.098 }
local C_EDGE = { 0.188, 0.200, 0.239 }
local C_EDGE_STRONG = { 0.290, 0.302, 0.345 }
local C_GOLD = { 0.941, 0.780, 0.369 }
local C_GOLD_BG = { 0.165, 0.149, 0.090 }
local C_BOUND = { 0.247, 0.651, 0.416 }
local C_EMPTY = { 0.753, 0.314, 0.302 }
local C_TEXT = { 0.847, 0.847, 0.847 }
local C_MUTED = { 0.549, 0.561, 0.600 }

local frame
local tab = "Keyboard"
local layer = ""           -- modifier prefix of the layer being edited
local selected             -- diagram button (key or mouse callout) being edited
local detailRole = ns.ROLES[1] -- role shown in the Roles tab
local calibrating = false
local capture              -- keyboard capture frame used by calibration
local pages, tabButtons = {}, {}
local keyButtons, mouseButtons, mouseMarks, mouseLines = {}, {}, {}, {}
local keyPool = {} -- every key button ever created; keyButtons holds the ones in use
local chips, layerButtons, roleRows, gridButtons, gearButtons = {}, {}, {}, {}, {}
local settingRows = {}
local combatNotice
local templateArmed = false -- the template reset asks for a second click
local bindBar, palette, inspector, hintText, calibrateButton, keyboardButton, mouseButton, setupText, shareBox
local detail = {}
local hint                 -- one-off hint text, cleared by the next refresh

local Refresh

local function RoleName(role)
    return L["role." .. role]
end

local function TargetName(target)
    return L["target." .. (target or "default")]
end

-- Drawing helpers ------------------------------------------------------------

local function Color(region, color, alpha)
    region:SetColorTexture(color[1], color[2], color[3], alpha or 1)
end

local function Text(parent, font, color)
    local text = parent:CreateFontString(nil, "OVERLAY", font or "GameFontHighlightSmall")
    color = color or C_TEXT
    text:SetTextColor(color[1], color[2], color[3])
    return text
end

local function SetSkin(target, background, edge)
    Color(target.bg, background)
    for _, texture in ipairs(target.edges) do
        Color(texture, edge)
    end
end

-- Gives a frame a flat background and a 1px border.
local function Skin(target, background, edge)
    target.bg = target:CreateTexture(nil, "BACKGROUND")
    target.bg:SetAllPoints()
    target.edges = {}
    for index = 1, 4 do
        target.edges[index] = target:CreateTexture(nil, "BORDER")
    end
    local top, bottom, left, right = unpack(target.edges)
    top:SetPoint("TOPLEFT")
    top:SetPoint("TOPRIGHT")
    top:SetHeight(1)
    bottom:SetPoint("BOTTOMLEFT")
    bottom:SetPoint("BOTTOMRIGHT")
    bottom:SetHeight(1)
    left:SetPoint("TOPLEFT")
    left:SetPoint("BOTTOMLEFT")
    left:SetWidth(1)
    right:SetPoint("TOPRIGHT")
    right:SetPoint("BOTTOMRIGHT")
    right:SetWidth(1)
    SetSkin(target, background, edge)
end

-- Flat text button. `button.state` is "normal", "active" (gold) or
-- "disabled"; hovering lightens it.
local function PaintButton(button, hover)
    local state = button.state
    if state == "active" then
        SetSkin(button, C_GOLD_BG, C_GOLD)
        button.text:SetTextColor(C_GOLD[1], C_GOLD[2], C_GOLD[3])
    elseif state == "disabled" then
        SetSkin(button, C_DISABLED, C_EDGE)
        button.text:SetTextColor(C_MUTED[1], C_MUTED[2], C_MUTED[3])
    else
        SetSkin(button, hover and C_HOVER or C_CONTROL, hover and C_EDGE_STRONG or C_EDGE)
        button.text:SetTextColor(C_TEXT[1], C_TEXT[2], C_TEXT[3])
    end
end

local function SetState(button, state)
    button.state = state
    button:EnableMouse(state ~= "disabled")
    PaintButton(button, false)
end

local function FlatButton(parent, width, text, onClick)
    local button = CreateFrame("Button", nil, parent)
    button:SetSize(width, 22)
    Skin(button, C_CONTROL, C_EDGE)
    button.text = Text(button)
    button.text:SetPoint("CENTER")
    button.text:SetText(text)
    button.state = "normal"
    button:SetScript("OnClick", onClick)
    button:SetScript("OnEnter", function(self) PaintButton(self, true) end)
    button:SetScript("OnLeave", function(self) PaintButton(self, false) end)
    PaintButton(button, false)
    return button
end

-- Sets the label and widens the button to fit it; returns the new width.
local function SetLabel(button, text, minWidth)
    button.text:SetText(text)
    local width = math.max(minWidth or 0, (button.text:GetStringWidth() or 60) + 18)
    button:SetWidth(width)
    return width
end

-- Template helpers -----------------------------------------------------------

local function Calibration()
    local id = RoleBindDB.keyboard
    RoleBindDB.calibration[id] = RoleBindDB.calibration[id] or {}
    return RoleBindDB.calibration[id]
end

-- The template slot a diagram button edits on the current layer, or nil.
local function SlotOf(button)
    if button.mouseDef then
        if not button.mouseDef.key then
            return nil
        end
        return { mouse = button.mouseDef.id, mod = layer ~= "" and layer or nil }
    end
    local wowKey = Calibration()[button.keyDef[1]] or button.keyDef[2]
    if not wowKey or NOT_BINDABLE[wowKey] then
        return nil
    end
    return { key = layer .. wowKey }
end

-- Matches on the resolved WoW key, so a mouse button that sends F10 and the
-- keyboard's F10 are the same slot.
local function FindEntry(slot)
    if not slot then
        return nil
    end
    local wanted = ns.ResolvedKey(slot)
    for index, entry in ipairs(RoleBindDB.template) do
        if ns.ResolvedKey(entry) == wanted then
            return index, entry
        end
    end
end

local function Assign(button, role)
    local slot = SlotOf(button)
    if not slot then
        return
    end
    local index, old = FindEntry(slot)
    if index then
        table.remove(RoleBindDB.template, index)
    end
    if role then
        slot.role = role
        slot.target = old and old.target or nil
        table.insert(RoleBindDB.template, slot)
    end
    ns.RequestApply()
    Refresh()
end

-- Per-character choice for a role: "spell:<id>", "item:<id>" or nil. It
-- also drops the role's custom macro: one choice at a time.
local function SetOverride(role, value)
    RoleBindCharDB.overrides[role] = value
    RoleBindCharDB.macros[role] = nil
    ns.RequestApply()
    Refresh()
end

-- Per-character macro for a role, or nil for an empty text.
local function SetMacro(role, text)
    text = text:gsub("^%s+", ""):gsub("%s+$", "")
    RoleBindCharDB.macros[role] = text ~= "" and text or nil
    RoleBindCharDB.overrides[role] = nil
    ns.RequestApply()
    Refresh()
end

-- Actions --------------------------------------------------------------------

local function ActionIcon(action)
    if action.kind == "item" then
        return C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(action.id) or UNKNOWN_ICON
    end
    if action.kind == "macro" then
        local spell = ns.MacroSpell(action.text)
        return spell and C_Spell.GetSpellTexture(spell) or UNKNOWN_ICON
    end
    return C_Spell.GetSpellTexture(action.id) or UNKNOWN_ICON
end

local function ActionName(action)
    if action.kind == "item" then
        -- The name is nil until the client has loaded the item.
        return C_Item and C_Item.GetItemNameByID and C_Item.GetItemNameByID(action.id) or ("item:" .. action.id)
    end
    if action.kind == "macro" then
        local spell = ns.MacroSpell(action.text)
        return L["Your macro"] .. (spell and (": " .. spell) or "")
    end
    return action.name
end

-- Why a role resolves to nothing on this character.
local function EmptyReason(role)
    if RoleBindCharDB.overrides[role] then
        return L["The chosen spell is not known by this character."]
    end
    local _, class = UnitClass("player")
    local data = RoleBindClassData[class]
    if not (data and data.roles[role]) then
        return L["No default for this class: choose a spell or an item in the Roles tab."]
    end
    for _, candidate in ipairs(data.roles[role]) do
        if type(candidate) == "table" and candidate.gear and not ns.HasGear(candidate.gear)
            and ns.IsKnown(data.spells[candidate.spell].id) then
            return L["Needs: %s."]:format(L["gear." .. candidate.gear])
        end
    end
    return L["None of the class spells for this role is learned yet."]
end

-- Calibration ----------------------------------------------------------------

local function StopCalibration()
    calibrating = false
    if capture then
        capture:Hide()
    end
    Refresh()
end

local function CalibrateKey(button)
    if InCombatLockdown() then
        print(L["RoleBind: calibration is not available in combat."])
        return
    end
    if not capture then
        capture = CreateFrame("Frame", nil, frame)
        capture:EnableKeyboard(true)
        -- Never swallow keys once a fight starts.
        capture:RegisterEvent("PLAYER_REGEN_DISABLED")
        capture:SetScript("OnEvent", StopCalibration)
        capture:SetScript("OnKeyDown", function(self, key)
            if NOT_BINDABLE[key] and key ~= "ESCAPE" then
                return -- a modifier on its own is not a key name
            end
            if key ~= "ESCAPE" then
                Calibration()[self.label] = key
            end
            self:Hide() -- stay in calibration mode for the next key
            Refresh()
        end)
    end
    capture.label = button.keyDef[1]
    capture:Show()
    hintText:SetText(L["Press the physical key labelled  %s  (Esc cancels)."]:format(button.keyDef[1]))
end

-- Diagram buttons (keys and mouse callouts) ----------------------------------

local function MouseLabel(def, text)
    return (def.num and ("[" .. def.num .. "] ") or "") .. L[text]
end

local function ButtonTitle(button)
    local def = button.mouseDef
    return def and MouseLabel(def, def.label) or button.keyDef[1]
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
    end
    GameTooltip:Show()
end

local function HideTooltip()
    GameTooltip:Hide()
end

local function OnDiagramClick(self, mouseClick)
    if calibrating and self.keyDef then
        CalibrateKey(self)
        return
    end
    if mouseClick == "RightButton" then
        selected = self
        Assign(self, nil)
    else
        -- A second click on the selected key deselects it.
        selected = (selected ~= self) and self or nil
        Refresh()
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

    button:SetScript("OnClick", OnDiagramClick)
    button:SetScript("OnEnter", ShowTooltip)
    button:SetScript("OnLeave", HideTooltip)
    return button
end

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
    if button == selected then
        edge, background = C_GOLD, C_GOLD_BG
    end
    SetSkin(button, background, edge)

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
    return state
end

-- Lays out the keys of the selected keyboard; called again when it changes.
local function LayoutKeyboard(parent)
    local keyboard = ns.KEYBOARDS[RoleBindDB.keyboard]
    local count = 0
    keyButtons = {}
    for rowIndex, row in ipairs(keyboard.rows) do
        local x = 0
        for _, keyDef in ipairs(row) do
            local width = (keyDef[3] or 1) * UNIT - GAP
            count = count + 1
            local button = keyPool[count]
            if not button then
                button = CreateDiagramButton(parent, width, UNIT - GAP)
                button.label:SetPoint("TOPLEFT", 3, -3)
                button.tag:SetPoint("TOPRIGHT", -3, -3)
                button.icon:SetSize(26, 26)
                button.icon:SetPoint("BOTTOMRIGHT", -3, 3)
                button.role:SetPoint("BOTTOMRIGHT", -8, 4)
                keyPool[count] = button
            end
            button.keyDef = keyDef
            button:SetSize(width, UNIT - GAP)
            button:ClearAllPoints()
            button:SetPoint("TOPLEFT", parent, "TOPLEFT", x, -(rowIndex - 1) * UNIT)
            button.label:SetText(keyDef[1])
            button:Show()
            keyButtons[count] = button
            x = x + (keyDef[3] or 1) * UNIT
        end
    end
    for index = count + 1, #keyPool do
        keyPool[index]:Hide()
    end
end

-- Mouse tab ------------------------------------------------------------------

-- Half width of the mouse silhouette at height fraction t (0 = front).
local function HalfWidth(t)
    return (SIL_W / 2) * (1 - math.abs(2 * t - 1) ^ 2.6) ^ (1 / 2.6) * (0.9 + 0.1 * t)
end

-- The silhouette is built from thin horizontal slices: an outline pass with
-- slightly larger slices behind a fill pass.
local function CreateSilhouette(page)
    local slices = SIL_H / 4
    local middle = SIL_X + SIL_W / 2
    for index = 0, slices - 1 do
        local half = HalfWidth((index + 0.5) / slices)
        local outline = page:CreateTexture(nil, "BACKGROUND")
        Color(outline, C_EDGE_STRONG)
        outline:SetPoint("TOPLEFT", page, "TOPLEFT", middle - half - 1.5, -(SIL_Y + index * 4 - 1.5))
        outline:SetSize(half * 2 + 3, 7)
        local fill = page:CreateTexture(nil, "BORDER")
        Color(fill, C_PANEL)
        -- One pixel taller than the step, so no hairline shows between slices
        -- at fractional UI scales.
        fill:SetPoint("TOPLEFT", page, "TOPLEFT", middle - half, -(SIL_Y + index * 4))
        fill:SetSize(half * 2, 5)
    end
    -- Split between the two main buttons, and where they end.
    local buttonsEnd = SIL_H * 0.4
    local split = page:CreateTexture(nil, "ARTWORK")
    Color(split, C_EDGE_STRONG)
    split:SetPoint("TOPLEFT", page, "TOPLEFT", middle, -(SIL_Y + 4))
    split:SetSize(1, buttonsEnd - 4)
    local across = page:CreateTexture(nil, "ARTWORK")
    Color(across, C_EDGE_STRONG)
    local half = HalfWidth(buttonsEnd / SIL_H) - 4
    across:SetPoint("TOPLEFT", page, "TOPLEFT", middle - half, -(SIL_Y + buttonsEnd))
    across:SetSize(half * 2, 1)
    -- Wheel well, behind the wheel markers.
    local well = page:CreateTexture(nil, "ARTWORK")
    Color(well, C_WINDOW)
    well:SetPoint("TOPLEFT", page, "TOPLEFT", SIL_X + 80, -(SIL_Y + 44))
    well:SetSize(20, 52)
end

-- One axis-aligned 1px segment from the pool.
local function Segment(page, index, x1, y1, x2, y2)
    local line = mouseLines[index]
    if not line then
        line = page:CreateTexture(nil, "ARTWORK")
        Color(line, C_EDGE_STRONG)
        mouseLines[index] = line
    end
    line:ClearAllPoints()
    line:SetPoint("TOPLEFT", page, "TOPLEFT", math.min(x1, x2), -math.min(y1, y2))
    line:SetSize(math.max(1, math.abs(x2 - x1)), math.max(1, math.abs(y2 - y1)))
    line:Show()
end

local function UpdateMouse(page)
    local mouse = ns.MICE[RoleBindDB.mouse]
    local lines = 0
    for index, def in ipairs(mouse.buttons) do
        local mark = mouseMarks[index]
        if not mark then
            mark = page:CreateTexture(nil, "OVERLAY")
            mouseMarks[index] = mark
        end
        local x, y, width, height, lineY = unpack(def.mark)
        mark:ClearAllPoints()
        mark:SetPoint("TOPLEFT", page, "TOPLEFT", SIL_X + x, -(SIL_Y + y))
        mark:SetSize(width, height)
        mark:Show()

        local button = mouseButtons[index]
        if not button then
            button = CreateDiagramButton(page, CALL_W, CALL_H)
            button.label:SetPoint("TOPLEFT", 5, -4)
            button.tag:SetPoint("TOPRIGHT", -5, -4)
            button.icon:SetSize(18, 18)
            button.icon:SetPoint("BOTTOMLEFT", 5, 4)
            button.role:SetPoint("BOTTOMLEFT", 27, 6)
            button.role:SetWidth(CALL_W - 32)
            button.role:SetWordWrap(false)
            mouseButtons[index] = button
        end
        button.mouseDef = def
        if def.side then
            local left = def.side == "L"
            local cx = left and 0 or (AREA_W - CALL_W)
            local cy = SIL_Y + def.slot * CALL_STEP
            button:ClearAllPoints()
            button:SetPoint("TOPLEFT", page, "TOPLEFT", cx, -cy)
            button.label:SetText(MouseLabel(def, def.short))
            button:Show()
            Color(mark, UpdateDiagramButton(button))

            -- Marker -> elbow -> callout, in three axis-aligned segments.
            local startX = SIL_X + x + (left and 0 or width)
            local startY = SIL_Y + (lineY or (y + height / 2))
            local endX = left and CALL_W or (AREA_W - CALL_W)
            local endY = cy + CALL_H / 2
            local elbow = left and (CALL_W + 30 + def.slot * 10) or (AREA_W - CALL_W - 30 - def.slot * 10)
            Segment(page, lines + 1, startX, startY, elbow, startY)
            Segment(page, lines + 2, elbow, startY, elbow, endY)
            Segment(page, lines + 3, elbow, endY, endX, endY)
            lines = lines + 3
        else
            button:Hide() -- a button WoW cannot see: marker only
            Color(mark, C_EDGE)
        end
    end
    for index = #mouse.buttons + 1, #mouseButtons do
        mouseButtons[index]:Hide()
        mouseMarks[index]:Hide()
    end
    for index = lines + 1, #mouseLines do
        mouseLines[index]:Hide()
    end

    local setup = {}
    for _, def in ipairs(mouse.buttons) do
        if def.ghub then
            setup[#setup + 1] = MouseLabel(def, def.short) .. " -> " .. def.key
        end
    end
    if #setup == 0 then
        setupText:SetText(L["External setup: none needed for this mouse."])
    else
        setupText:SetText(L["Assign in %s:"]:format(mouse.software or L["the mouse software"])
            .. "  " .. table.concat(setup, ",  "))
    end
    SetLabel(mouseButton, L["Mouse: %s"]:format(L[mouse.name]), 200)
end

local function NextMouse()
    local ids = {}
    for id in pairs(ns.MICE) do
        ids[#ids + 1] = id
    end
    table.sort(ids)
    for index, id in ipairs(ids) do
        if id == RoleBindDB.mouse then
            RoleBindDB.mouse = ids[index % #ids + 1]
            break
        end
    end
    selected = nil
    ns.RequestApply()
    Refresh()
end

local function CreateMousePage(page)
    CreateSilhouette(page)

    mouseButton = FlatButton(page, 200, "", NextMouse)
    mouseButton:SetPoint("TOPRIGHT", bindBar, "TOPRIGHT", 0, 0)

    setupText = Text(page, "GameFontHighlightSmall", C_MUTED)
    setupText:SetPoint("TOPLEFT", 0, -(6 * UNIT + 26))
    setupText:SetWidth(AREA_W)
    setupText:SetJustifyH("LEFT")
end

-- Role palette ---------------------------------------------------------------

local function DropRole(role)
    for _, list in ipairs({ keyButtons, mouseButtons }) do
        for _, button in ipairs(list) do
            if button:IsVisible() and button:IsMouseOver() then
                selected = button
                Assign(button, role)
                return
            end
        end
    end
end

-- The diagram button a role is bound to on the current layer, and its tab.
local function ButtonOf(role)
    for _, list in ipairs({ { keyButtons, "Keyboard" }, { mouseButtons, "Mouse" } }) do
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
    if selected and SlotOf(selected) then
        Assign(selected, role)
        return
    end
    local button, page = ButtonOf(role)
    if button then
        selected, tab = button, page
    else
        hint = L["%s is not assigned on this layer. Select a key, then choose it."]:format(RoleName(role))
    end
    Refresh()
end

-- Role chips in three labelled groups; a row wraps when a locale needs it.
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

-- Inspector: details of the selected key or mouse button ----------------------

local function CreateInspector(parent)
    inspector = CreateFrame("Frame", nil, parent)
    inspector:SetSize(SIDE_W, 6 * UNIT - GAP)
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

    inspector.icon = inspector:CreateTexture(nil, "ARTWORK")
    inspector.icon:SetSize(32, 32)
    inspector.icon:SetPoint("TOPLEFT", inspector.key, "BOTTOMLEFT", 0, -8)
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
        local _, entry = FindEntry(selected and SlotOf(selected))
        if entry then
            if entry.target == nil then
                entry.target = "player"
            else
                entry.target = NEXT_TARGET[entry.target]
            end
            ns.RequestApply()
            Refresh()
        end
    end)
    inspector.target:SetPoint("BOTTOMLEFT", 10, 36)
    inspector.remove = FlatButton(inspector, width, L["Remove"], function()
        if selected then
            Assign(selected, nil)
        end
    end)
    inspector.remove:SetPoint("BOTTOMLEFT", 10, 10)

    -- Legend of the border colours, under the panel.
    local items = {
        { C_BOUND, "Assigned" },
        { C_EMPTY, "Role without a spell" },
        { C_EDGE_STRONG, "Free" },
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

local function UpdateInspector()
    local slot = selected and SlotOf(selected)
    local _, entry = FindEntry(slot)
    local action = entry and ns.ResolveRole(entry.role)

    local def = selected and selected.mouseDef
    inspector.title:SetText(def and MouseLabel(def, def.short) or selected and selected.keyDef[1] or "")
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
    if not selected then
        body = L["Select a key or a mouse button."]
    elseif not slot then
        body = selected.mouseDef and L["Unused button"] or L["Key name unknown (calibrate it)"]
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
end

-- Keyboard and Mouse tabs: shared controls -----------------------------------

local function CreateBindBar(parent)
    bindBar = CreateFrame("Frame", nil, parent)
    bindBar:SetSize(WIDTH - 40, 30)
    bindBar:SetPoint("TOPLEFT", 20, -(HEADER + 10))

    local label = Text(bindBar, "GameFontHighlightSmall", C_MUTED)
    label:SetPoint("TOPLEFT", 0, -5)
    label:SetText(L["Layer:"])

    local x = 56
    for _, def in ipairs(LAYERS) do
        local button = FlatButton(bindBar, 70, L[def[1]], function()
            layer = def[2]
            Refresh()
        end)
        button.prefix = def[2]
        button:SetPoint("TOPLEFT", x, 0)
        layerButtons[#layerButtons + 1] = button
        x = x + 72
    end

    -- Under the drawing area, above the palette.
    hintText = Text(parent, "GameFontHighlightSmall", C_MUTED)
    hintText:SetPoint("TOPLEFT", 20, -(HEADER + 44 + 6 * UNIT + 8))
    hintText:SetWidth(AREA_W)
    hintText:SetJustifyH("LEFT")

    palette = CreateFrame("Frame", nil, parent)
    palette:SetSize(WIDTH - 40, 140)
    palette:SetPoint("TOPLEFT", 20, -(HEADER + 44 + 6 * UNIT + 50))
    CreatePalette(palette)
end

local function NextKeyboard(page)
    local ids = {}
    for id in pairs(ns.KEYBOARDS) do
        ids[#ids + 1] = id
    end
    table.sort(ids)
    for index, id in ipairs(ids) do
        if id == RoleBindDB.keyboard then
            RoleBindDB.keyboard = ids[index % #ids + 1]
            break
        end
    end
    if calibrating then
        StopCalibration()
    end
    selected = nil
    LayoutKeyboard(page)
    ns.RequestApply() -- calibrated key names belong to each keyboard
    Refresh()
end

local function CreateKeyboardPage(page)
    LayoutKeyboard(page)
    calibrateButton = FlatButton(page, 160, "", function()
        if calibrating then
            StopCalibration()
        else
            calibrating = true
            Refresh()
        end
    end)
    calibrateButton:SetPoint("TOPRIGHT", bindBar, "TOPRIGHT", 0, 0)
    keyboardButton = FlatButton(page, 220, "", function()
        NextKeyboard(page)
    end)
    keyboardButton:SetPoint("RIGHT", calibrateButton, "LEFT", -8, 0)
end

-- Roles tab ------------------------------------------------------------------

-- The class default candidates of a role as one line of text.
local function CandidateText(role)
    local names = {}
    local function Add(id, suffix, gear)
        local name = ns.SpellName(id) or ("spell:" .. id)
        local usable = ns.IsKnown(id) and (not gear or ns.HasGear(gear))
        names[#names + 1] = (usable and "|cffffffff" or "|cff707070") .. name .. (suffix or "") .. "|r"
    end
    do
        local _, class = UnitClass("player")
        local data = RoleBindClassData[class]
        for _, candidate in ipairs(data and data.roles[role] or {}) do
            local key, target, form, stealth, gear = candidate, nil, nil, nil, nil
            if type(candidate) == "table" then
                key, target, form, stealth = candidate.spell, candidate.target, candidate.form, candidate.stealth
                gear = candidate.gear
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
            if target then
                suffix = suffix .. " @" .. TargetName(target)
            end
            Add(data.spells[key].id, suffix, gear)
        end
        -- Only the racial this character has: the others cannot matter.
        for _, id in ipairs(ns.RACIALS[role] or {}) do
            if ns.IsKnown(id) then
                Add(id, " (" .. L["racial"] .. ")")
            end
        end
    end
    if #names == 0 then
        return L["This class has no default for this role."]
    end
    return table.concat(names, ",  ")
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
        SetOverride(detailRole, value)
    end
end

local function CreateRolesPage(page)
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
            detailRole = role
            detail.macro:ClearFocus() -- so the box shows the new role's macro
            Refresh()
        end)
        row.roleId = role
        roleRows[index] = row
    end

    local listBottom = #ns.ROLES * ROW_H
    local legend = Text(page, "GameFontHighlightSmall", C_MUTED)
    legend:SetPoint("TOPLEFT", 0, -(listBottom + 4))
    legend:SetText(L["* = your own choice for this character"])

    -- Equipment the class tables depend on: automatic, or forced by hand.
    local _, class = UnitClass("player")
    local data = RoleBindClassData[class]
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
            Refresh()
        end)
        button:SetPoint("TOPLEFT", 0, -(listBottom + 22 + (index - 1) * 24))
        button.gear = kind
        gearButtons[index] = button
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
    -- TODO: OnReceiveDrag is documented in general, not tagged for Forever.
    detail.drop:SetScript("OnReceiveDrag", TakeCursor)
    detail.drop:SetScript("OnClick", TakeCursor)

    detail.reset = FlatButton(card, 222, L["Back to class default"], function()
        SetOverride(detailRole, nil)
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

    detail.save = FlatButton(card, 160, L["Save macro"], function()
        detail.macro:ClearFocus()
        SetMacro(detailRole, detail.macro:GetText())
    end)
    detail.save:SetPoint("TOPLEFT", detail.macro, "BOTTOMLEFT", 0, -6)
    local macroHelp = Text(card, "GameFontHighlightSmall", C_MUTED)
    macroHelp:SetPoint("LEFT", detail.save, "RIGHT", 10, 0)
    macroHelp:SetWidth(width - 170)
    macroHelp:SetJustifyH("LEFT")
    macroHelp:SetText(L["Your macro replaces everything RoleBind writes for this role. Up to 255 characters."])
end

-- Short names of every key a role is bound to, e.g. "G5" or "Up, S-Up".
local function BoundKeys(role)
    local names = {}
    for _, row in ipairs(ns.Plan()) do
        local entry = row.entry
        if entry.role == role and row.key then
            local name
            if entry.mouse then
                for _, def in ipairs(ns.MICE[RoleBindDB.mouse].buttons) do
                    if def.id == entry.mouse then
                        name = (entry.mod and (entry.mod:sub(1, 1) .. "-") or "") .. def.tag
                    end
                end
            else
                name = entry.key:gsub("SHIFT%-", "S-"):gsub("CTRL%-", "C-"):gsub("ALT%-", "A-")
            end
            names[#names + 1] = name
        end
    end
    return table.concat(names, ", ")
end

local function UpdateRolesPage(page)
    for _, row in ipairs(roleRows) do
        local role = row.roleId
        local action = ns.ResolveRole(role)
        if role == detailRole then
            SetSkin(row, C_GOLD_BG, C_GOLD)
        else
            SetSkin(row, C_CONTROL, C_EDGE)
        end
        row.name:SetText(RoleName(role)
            .. ((RoleBindCharDB.overrides[role] or RoleBindCharDB.macros[role]) and " *" or ""))
        row.keys:SetText(BoundKeys(role))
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

    local role = detailRole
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
    detail.note:SetText((override or macro) and
        L["Your own choice for this character. It replaces the class default, including its per-stance, per-form and stealth spells."] or "")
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
                SetOverride(detailRole, "spell:" .. self.spell.id)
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

-- Share tab ------------------------------------------------------------------

local function CreateSharePage(page)
    local card = CreateFrame("Frame", nil, page)
    card:SetSize(WIDTH - 40, 150)
    card:SetPoint("TOPLEFT")
    Skin(card, C_PANEL, C_EDGE)

    local y = 14
    for _, text in ipairs({
        "Export writes the whole template as one line: copy it with Ctrl+C (Cmd+C on macOS).",
        "To import, paste a line here and press Import. It replaces the whole template.",
        "Only the template travels: calibration and character choices do not.",
    }) do
        local label = Text(card, "GameFontHighlightSmall", C_MUTED)
        label:SetPoint("TOPLEFT", 14, -y)
        label:SetText(L[text])
        y = y + 18
    end

    shareBox = CreateFrame("EditBox", nil, card, "InputBoxTemplate")
    shareBox:SetSize(WIDTH - 40 - 34, 22)
    shareBox:SetPoint("TOPLEFT", 20, -(y + 10))
    shareBox:SetAutoFocus(false)
    shareBox:SetScript("OnEscapePressed", shareBox.ClearFocus)
    -- A focused edit box swallows every key: never keep it into a fight.
    shareBox:RegisterEvent("PLAYER_REGEN_DISABLED")
    shareBox:SetScript("OnEvent", shareBox.ClearFocus)

    local export = FlatButton(card, 120, L["Export"], function()
        shareBox:SetText(ns.ExportTemplate())
        shareBox:SetFocus()
        shareBox:HighlightText()
    end)
    export:SetPoint("TOPLEFT", 14, -(y + 44))

    local import = FlatButton(card, 120, L["Import"], function()
        local count, reason = ns.ImportTemplate(shareBox:GetText())
        shareBox:ClearFocus()
        if count then
            print(L["RoleBind: imported %d entries."]:format(count))
            Refresh()
        else
            print(L["RoleBind: import failed, template unchanged: %s."]:format(reason))
        end
    end)
    import:SetPoint("LEFT", export, "RIGHT", 8, 0)
end

-- General tab ----------------------------------------------------------------

-- Two cards of settings. Each row: label, button showing the current value,
-- and a line of help. `read` returns the button text and whether it is "on".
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
            { "Cursor first", "Interrupts, long control and friendly spells go to the unit under the cursor when there is one, and to your target otherwise.",
                function() return RoleBindDB.mouseover and L["On"] or L["Off"], RoleBindDB.mouseover end,
                function()
                    RoleBindDB.mouseover = not RoleBindDB.mouseover
                    ns.RequestApply()
                end },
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
                    return templateArmed and L["Click again to confirm"] or L["Reset to default"], templateArmed
                end,
                function()
                    if templateArmed then
                        ns.ResetTemplate()
                    end
                    templateArmed = not templateArmed
                end },
        } },
    }

    local y = 0
    for _, section in ipairs(sections) do
        local rows = section[2]
        local card = CreateFrame("Frame", nil, page)
        card:SetSize(WIDTH - 40, 40 + #rows * 44)
        card:SetPoint("TOPLEFT", 0, -y)
        Skin(card, C_PANEL, C_EDGE)
        local title = Text(card, "GameFontNormal", C_GOLD)
        title:SetPoint("TOPLEFT", 14, -12)
        title:SetText(L[section[1]])
        for index, def in ipairs(rows) do
            local top = 38 + (index - 1) * 44
            local label = Text(card, "GameFontHighlightSmall", C_TEXT)
            label:SetPoint("TOPLEFT", 14, -(top + 5))
            label:SetText(L[def[1]])
            local button = FlatButton(card, 200, "", function()
                def[4]()
                Refresh()
            end)
            button:SetPoint("TOPLEFT", 190, -top)
            local help = Text(card, "GameFontHighlightSmall", C_MUTED)
            help:SetPoint("TOPLEFT", 404, -(top - 1))
            help:SetWidth(WIDTH - 40 - 404 - 14)
            help:SetJustifyH("LEFT")
            help:SetText(L[def[2]])
            settingRows[#settingRows + 1] = { button = button, read = def[3] }
        end
        y = y + 40 + #rows * 44 + 12
    end
end

-- Window ---------------------------------------------------------------------

local function SetShown(region, shown)
    if shown then
        region:Show()
    else
        region:Hide()
    end
end

local function SelectTab(name)
    tab = name
    selected = nil
    templateArmed = false
    if calibrating then
        calibrating = false
        if capture then
            capture:Hide()
        end
    end
    shareBox:ClearFocus()
    detail.macro:ClearFocus()
    Refresh()
end

local function RefreshNow()
    local binding = tab == "Keyboard" or tab == "Mouse"
    for name, page in pairs(pages) do
        SetShown(page, name == tab)
    end
    for _, button in ipairs(tabButtons) do
        local on = button.tabId == tab
        local color = on and C_GOLD or C_MUTED
        button.text:SetTextColor(color[1], color[2], color[3])
        SetShown(button.underline, on)
    end
    SetShown(bindBar, binding)
    SetShown(palette, binding)
    SetShown(inspector, binding)
    SetShown(hintText, binding)

    UpdateMouse(pages.Mouse)
    for _, button in ipairs(keyButtons) do
        UpdateDiagramButton(button)
    end
    UpdateInspector()
    UpdateRolesPage(pages.Roles)

    for _, button in ipairs(layerButtons) do
        SetState(button, button.prefix == layer and "active" or "normal")
    end
    -- The chip of the selected key's role is highlighted.
    local _, entry = FindEntry(selected and SlotOf(selected))
    for _, chip in ipairs(chips) do
        SetState(chip, entry and chip.roleId == entry.role and "active" or "normal")
    end
    combatNotice:SetText(InCombatLockdown() and L["In combat: key changes apply when combat ends."] or "")
    for _, row in ipairs(settingRows) do
        local text, on = row.read()
        row.button.text:SetText(text)
        SetState(row.button, on and "active" or "normal")
    end
    SetLabel(keyboardButton, L["Keyboard: %s"]:format(L[ns.KEYBOARDS[RoleBindDB.keyboard].name]), 220)
    calibrateButton.text:SetText(calibrating and L["Calibrating..."] or L["Calibrate keys"])
    SetState(calibrateButton, calibrating and "active" or "normal")
    if calibrating then
        hintText:SetText(L["Click a key on the diagram, then press that key on your keyboard."])
    else
        hintText:SetText(hint or L["Select a key, then choose its role below. With none selected, a role shows where it is."])
    end
    hint = nil
end

-- A failure while redrawing is reported in chat instead of leaving the
-- window silently out of date.
Refresh = function()
    if not frame then
        return
    end
    local ok, message = pcall(RefreshNow)
    if not ok then
        ns.ReportError("window", message)
    end
end

local function CreateUI()
    frame = CreateFrame("Frame", "RoleBindFrame", UIParent)
    frame:SetSize(WIDTH, HEIGHT)
    frame:SetPoint("CENTER")
    -- Not DIALOG: the spellbook and bags must be able to sit on top, to drag
    -- spells and items into the Roles tab.
    -- TODO: SetToplevel was not looked up for Forever.
    frame:SetFrameStrata("MEDIUM")
    frame:SetToplevel(true)
    frame:EnableMouse(true)
    frame:SetMovable(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", frame.StartMoving)
    frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
    frame:SetScript("OnHide", function()
        if calibrating then
            StopCalibration()
        end
    end)
    tinsert(UISpecialFrames, "RoleBindFrame") -- Esc closes it
    Skin(frame, C_WINDOW, C_EDGE_STRONG)

    -- Header bar: title, tabs, overlay switch, close.
    local header = frame:CreateTexture(nil, "BORDER")
    Color(header, C_HEADER)
    header:SetPoint("TOPLEFT", 1, -1)
    header:SetPoint("TOPRIGHT", -1, -1)
    header:SetHeight(HEADER - 1)
    local rule = frame:CreateTexture(nil, "ARTWORK")
    Color(rule, C_EDGE)
    rule:SetPoint("TOPLEFT", 1, -HEADER)
    rule:SetPoint("TOPRIGHT", -1, -HEADER)
    rule:SetHeight(1)

    local title = Text(frame, "GameFontNormalLarge", C_GOLD)
    title:SetPoint("TOPLEFT", 20, -12)
    title:SetText("RoleBind")

    combatNotice = Text(frame, "GameFontHighlightSmall", C_EMPTY)
    combatNotice:SetPoint("TOPRIGHT", -44, -14)

    -- Own button instead of Blizzard's close template: it only hides the
    -- window, with no panel management in between.
    local close = FlatButton(frame, 24, "X", function() frame:Hide() end)
    close:SetPoint("TOPRIGHT", -8, -9)

    local x = 130
    for index, name in ipairs(TABS) do
        local button = CreateFrame("Button", nil, frame)
        button.text = Text(button, "GameFontNormal", C_MUTED)
        button.text:SetPoint("CENTER")
        button.text:SetText(L[name])
        local width = (button.text:GetStringWidth() or 60) + 20
        button:SetSize(width, HEADER - 2)
        button:SetPoint("TOPLEFT", x, -1)
        button.underline = button:CreateTexture(nil, "ARTWORK")
        Color(button.underline, C_GOLD)
        button.underline:SetPoint("BOTTOMLEFT", 6, 0)
        button.underline:SetPoint("BOTTOMRIGHT", -6, 0)
        button.underline:SetHeight(2)
        button:SetScript("OnClick", function() SelectTab(name) end)
        button.tabId = name
        tabButtons[index] = button
        x = x + width + 6

        -- The Keyboard and Mouse pages sit below the layer bar.
        local binding = name == "Keyboard" or name == "Mouse"
        local page = CreateFrame("Frame", nil, frame)
        page:SetSize(binding and AREA_W or (WIDTH - 40), binding and (6 * UNIT + 64) or (HEIGHT - HEADER - 30))
        page:SetPoint("TOPLEFT", 20, -(HEADER + (binding and 44 or 14)))
        pages[name] = page
    end

    CreateBindBar(frame)
    CreateInspector(frame)
    CreateKeyboardPage(pages.Keyboard)
    CreateMousePage(pages.Mouse)
    CreateRolesPage(pages.Roles)
    CreateSharePage(pages.Share)
    CreateGeneralPage(pages.General)
end

-- For settings changed from outside the window (minimap button, slash).
function ns.RefreshUI()
    if frame and frame:IsShown() then
        Refresh()
    end
end

function ns.ToggleUI()
    if not frame then
        CreateUI()
    elseif frame:IsShown() then
        frame:Hide()
        return
    end
    frame:Show()
    Refresh()
end
