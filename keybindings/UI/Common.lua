-- Shared state, palette, drawing helpers and template edits of the window.
-- License: GPL-3.0-or-later.
local _, ns = ...
local L = ns.L
local UI = {}
ns.UI = UI

local WIDTH, HEIGHT = 940, 620
local HEADER = 40
local UNIT = 46            -- size of a 1u keyboard key
local GAP = 2
local AREA_W = 15 * UNIT   -- width of the keyboard / mouse drawing area
local SIDE_W = WIDTH - 40 - AREA_W - 12 -- inspector width
local UNKNOWN_ICON = 134400 -- question mark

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

UI.WIDTH, UI.HEIGHT, UI.HEADER, UI.UNIT, UI.GAP = WIDTH, HEIGHT, HEADER, UNIT, GAP
UI.AREA_W, UI.SIDE_W, UI.UNKNOWN_ICON, UI.NOT_BINDABLE = AREA_W, SIDE_W, UNKNOWN_ICON, NOT_BINDABLE
UI.C_WINDOW, UI.C_HEADER, UI.C_PANEL, UI.C_CONTROL, UI.C_HOVER, UI.C_DISABLED, UI.C_EDGE =
    C_WINDOW, C_HEADER, C_PANEL, C_CONTROL, C_HOVER, C_DISABLED, C_EDGE
UI.C_EDGE_STRONG, UI.C_GOLD, UI.C_GOLD_BG, UI.C_BOUND, UI.C_EMPTY, UI.C_TEXT, UI.C_MUTED =
    C_EDGE_STRONG, C_GOLD, C_GOLD_BG, C_BOUND, C_EMPTY, C_TEXT, C_MUTED

-- State of the window. Scalars are read and written as UI.<name> from every
-- file; the tables are created once.
UI.tab = "Keyboard"
UI.layer = ""           -- modifier prefix of the layer being edited
UI.detailRole = ns.ROLES[1] -- role shown in the Roles tab
UI.calibrating = false
UI.templateArmed = false -- the template reset asks for a second click
-- Also on UI, set later: frame, selected (diagram button being edited),
-- capture (calibration keyboard frame), hint (one-off text, cleared by the
-- next refresh), keyButtons, bindBar, palette, inspector, hintText,
-- calibrateButton, keyboardButton, mouseButton, setupText, shareBox,
-- combatNotice.
UI.pages, UI.tabButtons = {}, {}
UI.keyButtons, UI.mouseButtons, UI.mouseMarks, UI.mouseLines = {}, {}, {}, {}
UI.keyPool = {} -- every key button ever created; keyButtons holds the ones in use
UI.chips, UI.layerButtons, UI.roleRows, UI.gridButtons, UI.gearButtons = {}, {}, {}, {}, {}
UI.settingRows = {}
UI.detail = {}

local function RoleName(role)
    return L["role." .. role]
end
UI.RoleName = RoleName

local function TargetName(target)
    return L["target." .. (target or "default")]
end
UI.TargetName = TargetName

-- Drawing helpers ------------------------------------------------------------

local function Color(region, color, alpha)
    region:SetColorTexture(color[1], color[2], color[3], alpha or 1)
end
UI.Color = Color

local function Text(parent, font, color)
    local text = parent:CreateFontString(nil, "OVERLAY", font or "GameFontHighlightSmall")
    color = color or C_TEXT
    text:SetTextColor(color[1], color[2], color[3])
    return text
end
UI.Text = Text

local function SetSkin(target, background, edge)
    Color(target.bg, background)
    for _, texture in ipairs(target.edges) do
        Color(texture, edge)
    end
end
UI.SetSkin = SetSkin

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
UI.Skin = Skin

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
UI.PaintButton = PaintButton

local function SetState(button, state)
    button.state = state
    button:EnableMouse(state ~= "disabled")
    PaintButton(button, false)
end
UI.SetState = SetState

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
UI.FlatButton = FlatButton

-- A slider in the window's flat style: a thin track, a gold thumb and the
-- value written to its right. `onChange(value)` runs when the player moves
-- it; SetShownValue moves it without that.
local function FlatSlider(parent, width, low, high, step, format, onChange)
    local slider = CreateFrame("Slider", nil, parent)
    slider:SetSize(width - 48, 22)
    slider:SetOrientation("HORIZONTAL")
    slider:SetMinMaxValues(low, high)
    slider:SetValueStep(step)
    if slider.SetObeyStepOnDrag then
        slider:SetObeyStepOnDrag(true)
    end
    slider:EnableMouse(true)
    local track = slider:CreateTexture(nil, "BACKGROUND")
    Color(track, C_EDGE)
    track:SetPoint("LEFT")
    track:SetPoint("RIGHT")
    track:SetHeight(4)
    local thumb = slider:CreateTexture(nil, "ARTWORK")
    Color(thumb, C_GOLD)
    thumb:SetSize(10, 18)
    slider:SetThumbTexture(thumb)
    slider.text = Text(slider)
    slider.text:SetPoint("LEFT", slider, "RIGHT", 8, 0)
    function slider:SetShownValue(value)
        self.quiet = true
        self:SetValue(value)
        self.quiet = nil
        self.text:SetText(format:format(value))
    end
    slider:SetScript("OnValueChanged", function(self, value)
        if self.quiet then
            return
        end
        value = math.floor(value / step + 0.5) * step -- a drag can land between steps
        self.text:SetText(format:format(value))
        onChange(value)
    end)
    return slider
end
UI.FlatSlider = FlatSlider

-- A colour swatch. A click opens the game's colour picker; a right-click
-- puts the default back (`set()` with no values). `get` returns r, g, b.
-- The picker call is the one AceGUI-3.0 uses in addons that run on Forever
-- (ColorPickerFrame:SetupColorPickerAndShow, with swatchFunc and cancelFunc).
local function Swatch(parent, tip, get, set)
    local button = CreateFrame("Button", nil, parent)
    button:SetSize(22, 22)
    Skin(button, C_CONTROL, C_EDGE)
    button.fill = button:CreateTexture(nil, "ARTWORK")
    button.fill:SetPoint("TOPLEFT", 3, -3)
    button.fill:SetPoint("BOTTOMRIGHT", -3, 3)
    button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    function button:Update()
        self.fill:SetColorTexture(get())
    end
    button:SetScript("OnClick", function(self, mouseClick)
        if mouseClick == "RightButton" then
            set()
            self:Update()
            return
        end
        if not (ColorPickerFrame and ColorPickerFrame.SetupColorPickerAndShow) then
            return
        end
        local r, g, b = get()
        ColorPickerFrame:SetupColorPickerAndShow({
            r = r, g = g, b = b, hasOpacity = false,
            swatchFunc = function()
                set(ColorPickerFrame:GetColorRGB())
                self:Update()
            end,
            cancelFunc = function()
                set(r, g, b)
                self:Update()
            end,
        })
    end)
    button:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:AddLine(L[tip], C_GOLD[1], C_GOLD[2], C_GOLD[3])
        GameTooltip:AddLine(L["Click: choose a colour. Right-click: the default colour."], 1, 1, 1)
        GameTooltip:Show()
    end)
    button:SetScript("OnLeave", function() GameTooltip:Hide() end)
    return button
end

-- Cards of settings for a page. `sections`: { title, rows }; a row is
-- { label, help, read, click } for a button (`read` returns its text and
-- whether it is "on") or { label, help, slider = { low, high, step, format,
-- get, set } }. A button row may add `swatches = { { tip, get, set }, ... }`,
-- drawn to the right of a narrower button. Rows are refreshed with the
-- window (UI.settingRows).
local function SettingsCards(page, sections, rowHeight)
    local y = 0
    for _, section in ipairs(sections) do
        local rows = section[2]
        local card = CreateFrame("Frame", nil, page)
        card:SetSize(WIDTH - 40, 40 + #rows * rowHeight)
        card:SetPoint("TOPLEFT", 0, -y)
        Skin(card, C_PANEL, C_EDGE)
        local title = Text(card, "GameFontNormal", C_GOLD)
        title:SetPoint("TOPLEFT", 14, -12)
        title:SetText(L[section[1]])
        for index, def in ipairs(rows) do
            local top = 38 + (index - 1) * rowHeight
            local label = Text(card, "GameFontHighlightSmall", C_TEXT)
            label:SetPoint("TOPLEFT", 14, -(top + 5))
            label:SetText(L[def[1]])
            local help = Text(card, "GameFontHighlightSmall", C_MUTED)
            help:SetPoint("TOPLEFT", 404, -(top - 1))
            help:SetWidth(WIDTH - 40 - 404 - 14)
            help:SetJustifyH("LEFT")
            help:SetText(L[def[2]])
            if def.slider then
                local s = def.slider
                local slider = FlatSlider(card, 200, s[1], s[2], s[3], s[4], s[6])
                slider:SetPoint("TOPLEFT", 190, -top)
                UI.settingRows[#UI.settingRows + 1] = { slider = slider, get = s[5] }
            elseif def.toggles then
                -- Several on/off buttons side by side in the place of one.
                local width = (200 - (#def.toggles - 1) * 4) / #def.toggles
                for number, toggle in ipairs(def.toggles) do
                    local button = FlatButton(card, width, "", function()
                        toggle[2]()
                        UI.Refresh()
                    end)
                    button:SetPoint("TOPLEFT", 190 + (number - 1) * (width + 4), -top)
                    UI.settingRows[#UI.settingRows + 1] = { button = button, read = toggle[1] }
                end
            else
                local swatches = def.swatches or {}
                local width = 200 - #swatches * 26
                local button = FlatButton(card, width, "", function()
                    def[4]()
                    UI.Refresh()
                end)
                button:SetPoint("TOPLEFT", 190, -top)
                UI.settingRows[#UI.settingRows + 1] = { button = button, read = def[3] }
                for number, swatch in ipairs(swatches) do
                    local square = Swatch(card, swatch[1], swatch[2], swatch[3])
                    square:SetPoint("TOPLEFT", 190 + width + 4 + (number - 1) * 26, -top)
                    UI.settingRows[#UI.settingRows + 1] = { swatch = square }
                end
            end
        end
        y = y + 40 + #rows * rowHeight + 12
    end
end
UI.SettingsCards = SettingsCards

-- Sets the label and widens the button to fit it; returns the new width.
local function SetLabel(button, text, minWidth)
    button.text:SetText(text)
    local width = math.max(minWidth or 0, (button.text:GetStringWidth() or 60) + 18)
    button:SetWidth(width)
    return width
end
UI.SetLabel = SetLabel

-- Template helpers -----------------------------------------------------------

local function Calibration()
    local id = RoleBindDB.keyboard
    RoleBindDB.calibration[id] = RoleBindDB.calibration[id] or {}
    return RoleBindDB.calibration[id]
end
UI.Calibration = Calibration

-- The template slot a diagram button edits on the current layer, or nil.
local function SlotOf(button)
    if button.mouseDef then
        if not button.mouseDef.key then
            return nil
        end
        return { mouse = button.mouseDef.id, mod = UI.layer ~= "" and UI.layer or nil }
    end
    local wowKey = Calibration()[button.keyDef[1]] or button.keyDef[2]
    if not wowKey or NOT_BINDABLE[wowKey] then
        return nil
    end
    return { key = UI.layer .. wowKey }
end
UI.SlotOf = SlotOf

-- Matches on the resolved WoW key, so a mouse button that sends F10 and the
-- keyboard's F10 are the same slot.
local function FindEntry(slot)
    if not slot then
        return nil
    end
    local wanted = ns.ResolvedKey(slot)
    for index, entry in ipairs(ns.Template()) do
        if ns.ResolvedKey(entry) == wanted then
            return index, entry
        end
    end
end
UI.FindEntry = FindEntry

-- Per-character choice for a role: "spell:<id>", "item:<id>" or nil. It
-- also drops the role's custom macro: one choice at a time.
local function SetOverride(role, value)
    if UI.detail.macro then
        UI.detail.macro:ClearFocus() -- or its old text would survive the refresh
    end
    RoleBindCharDB.overrides[role] = value
    RoleBindCharDB.macros[role] = nil
    ns.RequestApply()
    UI.Refresh()
end
UI.SetOverride = SetOverride

-- Per-character macro for a role, or nil for an empty text.
local function SetMacro(role, text)
    text = text:gsub("^%s+", ""):gsub("%s+$", "")
    RoleBindCharDB.macros[role] = text ~= "" and text or nil
    RoleBindCharDB.overrides[role] = nil
    ns.RequestApply()
    UI.Refresh()
end
UI.SetMacro = SetMacro

-- Actions --------------------------------------------------------------------

local function ActionIcon(action)
    if action.kind == "item" then
        return C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(action.id) or UNKNOWN_ICON
    end
    if action.kind == "macro" then
        local spell = ns.MacroSpell(action.text)
        return spell and C_Spell.GetSpellTexture(spell) or action.icon or UNKNOWN_ICON
    end
    return C_Spell.GetSpellTexture(action.id) or UNKNOWN_ICON
end
UI.ActionIcon = ActionIcon

local function ActionName(action)
    if action.kind == "item" then
        -- The name is nil until the client has loaded the item.
        return C_Item and C_Item.GetItemNameByID and C_Item.GetItemNameByID(action.id) or ("item:" .. action.id)
    end
    if action.label then
        return L[action.label] -- a pet command
    end
    if action.kind == "macro" then
        local spell = ns.MacroSpell(action.text)
        return L["Your macro"] .. (spell and (": " .. spell) or "")
    end
    return action.name
end
UI.ActionName = ActionName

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
    local spec = ns.NeedsSpec(role)
    if spec then
        return L["Needs: %s."]:format(L["Talent tree"] .. ": " .. ns.SpecName(spec))
    end
    for _, candidate in ipairs(data.roles[role]) do
        if type(candidate) == "table" and candidate.gear and not ns.HasGear(candidate.gear)
            and ns.IsKnown(data.spells[candidate.spell].id) then
            return L["Needs: %s."]:format(L["gear." .. candidate.gear])
        end
    end
    return L["None of the class spells for this role is learned yet."]
end
UI.EmptyReason = EmptyReason
