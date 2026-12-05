-- Shared state, theme, widgets and template edits of the window.
-- License: GPL-3.0-or-later.
local _, ns = ...
local L = ns.L
local UI = {}
ns.UI = UI

local WIDTH, HEIGHT = 960, 680
local HEADER = 52
local FOOTER = 28          -- status bar at the bottom of the window
local UNIT = 46            -- size of a 1u keyboard key
local GAP = 3
local AREA_W = 15 * UNIT   -- width of the keyboard / mouse drawing area
local SIDE_W = WIDTH - 40 - AREA_W - 12 -- inspector width
local UNKNOWN_ICON = 134400 -- question mark

local NOT_BINDABLE = {
    LSHIFT = true, RSHIFT = true, LCTRL = true, RCTRL = true,
    LALT = true, RALT = true, ESCAPE = true,
}

-- Theme ----------------------------------------------------------------------
-- Everything is drawn with colour textures (SetColorTexture with an alpha):
-- no image files. Depth comes from stacked translucent layers.
local C_WINDOW = { 0.043, 0.047, 0.063 }
local C_HEADER = { 0.067, 0.071, 0.094 }
local C_PANEL = { 0.071, 0.075, 0.102 }
local C_CONTROL = { 0.110, 0.118, 0.153 }
local C_HOVER = { 0.165, 0.176, 0.227 }
local C_DISABLED = { 0.059, 0.063, 0.082 }
local C_EDGE = { 0.157, 0.169, 0.216 }
local C_EDGE_STRONG = { 0.282, 0.298, 0.361 }
local C_GOLD = { 0.965, 0.776, 0.341 }
local C_GOLD_LIGHT = { 1, 0.851, 0.478 }
local C_GOLD_BG = { 0.212, 0.173, 0.071 }
local C_GOLD_HOVER = { 0.282, 0.231, 0.094 }
local C_INK = { 0.086, 0.071, 0.027 } -- text on a gold fill
local C_BOUND = { 0.290, 0.741, 0.490 }
local C_EMPTY = { 0.878, 0.345, 0.329 }
local C_DANGER_BG = { 0.216, 0.086, 0.086 }
local C_DIFF = { 0.388, 0.616, 0.894 } -- a key this character has changed
local C_TEXT = { 0.902, 0.906, 0.929 }
local C_MUTED = { 0.561, 0.576, 0.639 }
local C_FAINT = { 0.345, 0.357, 0.412 }
local C_WHITE, C_BLACK = { 1, 1, 1 }, { 0, 0, 0 }

-- One colour per group of roles: the palette, the keys and the role list
-- all wear it. None is red, blue or gold, which mean something else.
local GROUP_COLORS = {
    ["Rotation"] = { 0.961, 0.565, 0.259 },
    ["Reaction"] = { 0.678, 0.498, 0.969 },
    ["Defense and utility"] = { 0.290, 0.741, 0.490 },
    ["Free slots"] = { 0.345, 0.722, 0.816 },
    ["Pet"] = { 0.784, 0.627, 0.431 },
}

UI.WIDTH, UI.HEIGHT, UI.HEADER, UI.FOOTER, UI.UNIT, UI.GAP = WIDTH, HEIGHT, HEADER, FOOTER, UNIT, GAP
UI.AREA_W, UI.SIDE_W, UI.UNKNOWN_ICON, UI.NOT_BINDABLE = AREA_W, SIDE_W, UNKNOWN_ICON, NOT_BINDABLE
UI.C_WINDOW, UI.C_HEADER, UI.C_PANEL, UI.C_CONTROL, UI.C_HOVER, UI.C_DISABLED, UI.C_EDGE =
    C_WINDOW, C_HEADER, C_PANEL, C_CONTROL, C_HOVER, C_DISABLED, C_EDGE
UI.C_EDGE_STRONG, UI.C_GOLD, UI.C_GOLD_BG, UI.C_BOUND, UI.C_EMPTY, UI.C_TEXT, UI.C_MUTED =
    C_EDGE_STRONG, C_GOLD, C_GOLD_BG, C_BOUND, C_EMPTY, C_TEXT, C_MUTED
UI.C_DIFF, UI.C_FAINT, UI.C_WHITE, UI.C_BLACK, UI.GROUP_COLORS = C_DIFF, C_FAINT, C_WHITE, C_BLACK, GROUP_COLORS
UI.roleColor = {} -- role -> the colour of its group (filled by Binding.lua)

-- State of the window. Scalars are read and written as UI.<name> from every
-- file; the tables are created once.
UI.tab = "Keyboard"
UI.layer = ""           -- modifier prefix of the layer being edited
UI.detailRole = ns.ROLES[1] -- role shown in the Roles tab
UI.calibrating = false
UI.templateArmed = false -- the template reset asks for a second click
-- Also on UI, set later: frame, selected (diagram button being edited),
-- capture (calibration keyboard frame), hint (one-off text, cleared by the
-- next refresh), keyButtons, bindBar, palette, inspector, hintText (the
-- status bar), calibrateButton, keyboardButton, mouseButton, setupText,
-- shareBox, combatNotice.
UI.pages, UI.tabButtons = {}, {}
UI.keyButtons, UI.mouseButtons, UI.mouseMarks, UI.mouseLines = {}, {}, {}, {}
UI.keyPool = {} -- every key button ever created; keyButtons holds the ones in use
UI.chips, UI.layerButtons, UI.roleRows, UI.gridButtons, UI.gearButtons = {}, {}, {}, {}, {}
UI.settingRows = {} -- one function per settings control: it redraws the control
UI.layerRoles = {}  -- roles with a key on the layer being edited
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

-- `size` changes the size of the game font, as the overlay does for its key
-- names (GetFont and SetFont, seen in game there); `outline` draws it with
-- a dark outline, for text that sits on an icon.
local function Text(parent, font, color, size, outline)
    local text = parent:CreateFontString(nil, "OVERLAY", font or "GameFontHighlightSmall")
    color = color or C_TEXT
    text:SetTextColor(color[1], color[2], color[3])
    if size then
        local path, _, flags = text:GetFont()
        if path then
            text:SetFont(path, size, outline and "OUTLINE" or flags or "")
        end
    end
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

-- Gives a frame a flat background, a 1px border and a faint light line
-- under its top edge, which reads as a raised surface.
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
    target.sheen = target:CreateTexture(nil, "BORDER")
    Color(target.sheen, C_WHITE, 0.045)
    target.sheen:SetPoint("TOPLEFT", 1, -1)
    target.sheen:SetPoint("TOPRIGHT", -1, -1)
    target.sheen:SetHeight(1)
    SetSkin(target, background, edge)
end
UI.Skin = Skin

-- A soft shadow around a frame: one-pixel rings outside it, fainter the
-- further out. Rings, so nothing is drawn over the frame itself.
local function Shadow(frame, size)
    size = size or 5
    for step = 1, size do
        local alpha = 0.34 * (1 - (step - 1) / size)
        local down = step + 2 -- the shadow falls a little below the frame
        for side = 1, 4 do
            local ring = frame:CreateTexture(nil, "BACKGROUND")
            Color(ring, C_BLACK, alpha)
            if side == 1 then
                ring:SetPoint("BOTTOMLEFT", frame, "TOPLEFT", -step, step - 1)
                ring:SetPoint("BOTTOMRIGHT", frame, "TOPRIGHT", step, step - 1)
                ring:SetHeight(1)
            elseif side == 2 then
                ring:SetPoint("TOPLEFT", frame, "BOTTOMLEFT", -step, -(down - 1))
                ring:SetPoint("TOPRIGHT", frame, "BOTTOMRIGHT", step, -(down - 1))
                ring:SetHeight(1)
            elseif side == 3 then
                ring:SetPoint("TOPRIGHT", frame, "TOPLEFT", -(step - 1), step - 1)
                ring:SetPoint("BOTTOMRIGHT", frame, "BOTTOMLEFT", -(step - 1), -(down - 1))
                ring:SetWidth(1)
            else
                ring:SetPoint("TOPLEFT", frame, "TOPRIGHT", step - 1, step - 1)
                ring:SetPoint("BOTTOMLEFT", frame, "BOTTOMRIGHT", step - 1, -(down - 1))
                ring:SetWidth(1)
            end
        end
    end
end
UI.Shadow = Shadow

-- A vertical fade of one colour, made of strips: from `alphaTop` at `top`
-- pixels under the parent's top edge to `alphaBottom`, `height` pixels below.
local function Fade(parent, layer, top, height, color, alphaTop, alphaBottom, inset)
    local steps = math.max(2, math.floor(height / 3))
    local stripHeight = height / steps
    for step = 0, steps - 1 do
        local strip = parent:CreateTexture(nil, layer)
        Color(strip, color, alphaTop + (alphaBottom - alphaTop) * step / (steps - 1))
        strip:SetPoint("TOPLEFT", inset or 0, -(top + step * stripHeight))
        strip:SetPoint("TOPRIGHT", -(inset or 0), -(top + step * stripHeight))
        strip:SetHeight(stripHeight)
    end
end
UI.Fade = Fade

-- A panel of the window: a card with an optional gold title.
local function Card(parent, width, height, title)
    local card = CreateFrame("Frame", nil, parent)
    card:SetSize(width, height)
    Skin(card, C_PANEL, C_EDGE)
    if title then
        card.title = Text(card, "GameFontNormal", C_GOLD)
        card.title:SetPoint("TOPLEFT", 14, -12)
        card.title:SetText(title)
        local rule = card:CreateTexture(nil, "ARTWORK")
        Color(rule, C_EDGE)
        rule:SetPoint("TOPLEFT", 14, -32)
        rule:SetPoint("TOPRIGHT", -14, -32)
        rule:SetHeight(1)
    end
    return card
end
UI.Card = Card

-- Help on hover --------------------------------------------------------------

-- The status bar shows `text` while the mouse is on a control; nil puts the
-- window's own line back.
local function SetStatus(text)
    if UI.hintText then
        UI.hintText:SetText(text or UI.statusText or "")
    end
end
UI.SetStatus = SetStatus

-- The help panel of a settings tab: the name and the whole help of the
-- setting under the mouse, and how to use it when there is none.
UI.helpCards = {}
local function SetHelp(title, text)
    local card = UI.helpCards[UI.tab]
    if not card then
        return
    end
    local color = title and C_GOLD or C_MUTED
    card.name:SetTextColor(color[1], color[2], color[3])
    card.name:SetText(title or L["Point at a setting to read what it does."])
    card.body:SetText(text or "")
end

-- A control with `tipTitle` (and `tipText`) explains itself on hover, in a
-- tooltip and in the help panel of its tab (the status bar where the tab
-- has none).
local function ShowTip(owner)
    if not owner.tipTitle then
        return
    end
    SetHelp(owner.tipTitle, owner.tipText)
    GameTooltip:SetOwner(owner, owner.tipAnchor or "ANCHOR_RIGHT")
    GameTooltip:AddLine(owner.tipTitle, C_GOLD[1], C_GOLD[2], C_GOLD[3])
    if owner.tipText then
        GameTooltip:AddLine(owner.tipText, 0.85, 0.85, 0.88, true)
        if not UI.helpCards[UI.tab] then
            SetStatus(owner.tipText)
        end
    end
    GameTooltip:Show()
end
UI.ShowTip = ShowTip

local function HideTip(owner)
    if owner.tipTitle then
        GameTooltip:Hide()
        SetStatus(nil)
        SetHelp(nil)
    end
end
UI.HideTip = HideTip

-- The help panel of the tab `tab`, across the page at `y`.
function UI.HelpCard(page, tab, y, height)
    local card = Card(page, WIDTH - 40, height)
    card:SetPoint("TOPLEFT", 0, -y)
    local bar = card:CreateTexture(nil, "ARTWORK")
    Color(bar, C_GOLD)
    bar:SetPoint("TOPLEFT", 1, -1)
    bar:SetPoint("BOTTOMLEFT", 1, 1)
    bar:SetWidth(3)
    card.name = Text(card, "GameFontNormal", C_MUTED)
    card.name:SetPoint("TOPLEFT", 16, -14)
    card.body = Text(card, "GameFontHighlightSmall", C_TEXT, 11)
    card.body:SetPoint("TOPLEFT", 16, -36)
    card.body:SetWidth(WIDTH - 40 - 32)
    card.body:SetJustifyH("LEFT")
    card.name:SetText(L["Point at a setting to read what it does."])
    UI.helpCards[tab] = card
end

-- Buttons --------------------------------------------------------------------

-- Flat text button. `button.state` is "normal", "active" (gold) or
-- "disabled"; `button.kind` is nil, "primary" (the main action of a panel,
-- filled gold) or "danger" (turns red under the mouse). `button.dim` writes
-- a normal button's text in grey.
local function PaintButton(button, hover)
    local state, kind = button.state, button.kind
    local background, edge, text
    if state == "disabled" then
        background, edge, text = C_DISABLED, C_EDGE, C_FAINT
    elseif state == "active" then
        background, edge, text = hover and C_GOLD_HOVER or C_GOLD_BG, C_GOLD, C_GOLD
    elseif kind == "primary" then
        background, edge, text = hover and C_GOLD_LIGHT or C_GOLD, hover and C_GOLD_LIGHT or C_GOLD, C_INK
    elseif kind == "danger" and hover then
        background, edge, text = C_DANGER_BG, C_EMPTY, C_EMPTY
    else
        background, edge = hover and C_HOVER or C_CONTROL, hover and C_EDGE_STRONG or C_EDGE
        text = (button.dim and not hover) and C_MUTED or C_TEXT
    end
    SetSkin(button, background, edge)
    button.text:SetTextColor(text[1], text[2], text[3])
end
UI.PaintButton = PaintButton

local function SetState(button, state)
    button.state = state
    button:EnableMouse(state ~= "disabled")
    PaintButton(button, false)
end
UI.SetState = SetState

-- The label sinks one pixel while the button is held down.
local function Press(button, down)
    if button.text and not button.noPress then
        button.text:SetPoint("CENTER", button.textX or 0, down and -1 or 0)
    end
end

local function FlatButton(parent, width, text, onClick, kind)
    local button = CreateFrame("Button", nil, parent)
    button:SetSize(width, 24)
    Skin(button, C_CONTROL, C_EDGE)
    button.text = Text(button)
    button.text:SetPoint("CENTER")
    button.text:SetText(text)
    button.state, button.kind = "normal", kind
    button:SetScript("OnClick", onClick)
    button:SetScript("OnEnter", function(self)
        PaintButton(self, true)
        ShowTip(self)
    end)
    button:SetScript("OnLeave", function(self)
        PaintButton(self, false)
        HideTip(self)
    end)
    button:SetScript("OnMouseDown", function(self) Press(self, true) end)
    button:SetScript("OnMouseUp", function(self) Press(self, false) end)
    PaintButton(button, false)
    return button
end
UI.FlatButton = FlatButton

-- Sets the label and widens the button to fit it; returns the new width.
local function SetLabel(button, text, minWidth)
    button.text:SetText(text)
    local width = math.max(minWidth or 0, (button.text:GetStringWidth() or 60) + 20)
    button:SetWidth(width)
    return width
end
UI.SetLabel = SetLabel

-- An on/off switch: a track with a knob that sits right and turns gold when
-- on. SetOn(on, disabled) draws it.
local function Switch(parent, onClick)
    local switch = CreateFrame("Button", nil, parent)
    switch:SetSize(36, 18)
    Skin(switch, C_CONTROL, C_EDGE)
    switch.knob = switch:CreateTexture(nil, "ARTWORK")
    switch.knob:SetSize(12, 12)
    function switch:SetOn(on, disabled)
        self.knob:ClearAllPoints()
        self.knob:SetPoint(on and "RIGHT" or "LEFT", on and -3 or 3, 0)
        if disabled then
            SetSkin(self, C_DISABLED, C_EDGE)
            Color(self.knob, C_FAINT)
        elseif on then
            SetSkin(self, C_GOLD_BG, C_GOLD)
            Color(self.knob, C_GOLD)
        else
            SetSkin(self, C_CONTROL, C_EDGE_STRONG)
            Color(self.knob, C_MUTED)
        end
        self:EnableMouse(not disabled)
    end
    switch:SetScript("OnClick", onClick)
    switch:SetScript("OnEnter", ShowTip)
    switch:SetScript("OnLeave", HideTip)
    switch:SetOn(false)
    return switch
end
UI.Switch = Switch

-- A slider in the window's style: a thin track, gold up to the thumb, and
-- the value written to its right. `onChange(value)` runs when the player
-- moves it; SetShownValue moves it without that.
local function FlatSlider(parent, width, low, high, step, format, onChange)
    local slider = CreateFrame("Slider", nil, parent)
    slider:SetSize(width - 52, 18)
    slider:SetOrientation("HORIZONTAL")
    slider:SetMinMaxValues(low, high)
    slider:SetValueStep(step)
    if slider.SetObeyStepOnDrag then
        slider:SetObeyStepOnDrag(true)
    end
    slider:EnableMouse(true)
    local track = slider:CreateTexture(nil, "BACKGROUND")
    Color(track, C_EDGE_STRONG)
    track:SetPoint("LEFT")
    track:SetPoint("RIGHT")
    track:SetHeight(4)
    local thumb = slider:CreateTexture(nil, "OVERLAY")
    Color(thumb, C_GOLD_LIGHT)
    thumb:SetSize(8, 16)
    slider:SetThumbTexture(thumb)
    local fill = slider:CreateTexture(nil, "ARTWORK")
    Color(fill, C_GOLD)
    fill:SetPoint("LEFT")
    fill:SetPoint("RIGHT", thumb, "CENTER")
    fill:SetHeight(4)
    slider.text = Text(slider)
    slider.text:SetPoint("LEFT", slider, "RIGHT", 10, 0)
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
    slider:SetScript("OnEnter", ShowTip)
    slider:SetScript("OnLeave", HideTip)
    return slider
end
UI.FlatSlider = FlatSlider

-- A colour swatch. A click opens the game's colour picker; a right-click
-- puts the default back (`set()` with no values). `get` returns r, g, b.
-- The picker call is the one AceGUI-3.0 uses in addons that run on Forever
-- (ColorPickerFrame:SetupColorPickerAndShow, with swatchFunc and cancelFunc).
local function Swatch(parent, tip, get, set)
    local button = CreateFrame("Button", nil, parent)
    button:SetSize(24, 24)
    Skin(button, C_CONTROL, C_EDGE_STRONG)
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
    button.tipTitle = L[tip]
    button.tipText = L["Click: choose a colour. Right-click: the default colour."]
    button.tipAnchor = "ANCHOR_TOP"
    button:SetScript("OnEnter", ShowTip)
    button:SetScript("OnLeave", HideTip)
    return button
end

-- Drop-down lists -------------------------------------------------------------
-- One list for the whole addon, drawn above everything; a click outside it
-- closes it (an invisible button under the list takes that click).

local menu, catcher
local MENU_ROW = 22

local function CloseMenu()
    if menu then
        menu:Hide()
        catcher:Hide()
        menu.owner = nil
    end
end
UI.CloseMenu = CloseMenu

local function MenuRow(index)
    local row = menu.rows[index]
    if not row then
        row = CreateFrame("Button", nil, menu)
        row:SetHeight(MENU_ROW)
        row.hover = row:CreateTexture(nil, "BACKGROUND")
        row.hover:SetAllPoints()
        Color(row.hover, C_HOVER)
        row.hover:Hide()
        row.mark = row:CreateTexture(nil, "ARTWORK")
        Color(row.mark, C_GOLD)
        row.mark:SetPoint("TOPLEFT", 0, -3)
        row.mark:SetPoint("BOTTOMLEFT", 0, 3)
        row.mark:SetWidth(2)
        row.text = Text(row)
        row.text:SetPoint("LEFT", 10, 0)
        row:SetScript("OnEnter", function(self) self.hover:Show() end)
        row:SetScript("OnLeave", function(self) self.hover:Hide() end)
        row:SetScript("OnClick", function(self)
            local pick, value = menu.pick, self.value
            CloseMenu()
            pick(value)
        end)
        menu.rows[index] = row
    end
    return row
end

-- `items`: { { value, text, current }, ... }.
local function OpenMenu(owner, items, pick)
    if not menu then
        catcher = CreateFrame("Button", nil, UIParent)
        catcher:SetFrameStrata("FULLSCREEN")
        catcher:SetAllPoints(UIParent)
        catcher:RegisterForClicks("LeftButtonUp", "RightButtonUp")
        catcher:SetScript("OnClick", CloseMenu)
        menu = CreateFrame("Frame", "RoleBindMenu", UIParent)
        menu:SetFrameStrata("FULLSCREEN_DIALOG")
        menu:SetClampedToScreen(true) -- a list opened near the bottom of the screen
        menu:EnableMouse(true)
        Skin(menu, C_HEADER, C_EDGE_STRONG)
        Shadow(menu, 4)
        menu.rows = {}
    end
    menu.owner, menu.pick = owner, pick
    local width = owner:GetWidth() or 120
    for index, item in ipairs(items) do
        local row = MenuRow(index)
        row.value = item[1]
        row.text:SetText(item[2])
        local color = item[3] and C_GOLD or C_TEXT
        row.text:SetTextColor(color[1], color[2], color[3])
        if item[3] then
            row.mark:Show()
        else
            row.mark:Hide()
        end
        row.hover:Hide()
        row:ClearAllPoints()
        row:SetPoint("TOPLEFT", 1, -(4 + (index - 1) * MENU_ROW))
        row:SetPoint("TOPRIGHT", -1, -(4 + (index - 1) * MENU_ROW))
        row:Show()
        width = math.max(width, (row.text:GetStringWidth() or 60) + 24)
    end
    for index = #items + 1, #menu.rows do
        menu.rows[index]:Hide()
    end
    menu:SetSize(width, #items * MENU_ROW + 8)
    menu:ClearAllPoints()
    menu:SetPoint("TOPLEFT", owner, "BOTTOMLEFT", 0, -2)
    catcher:Show()
    menu:Show()
end

-- A button that opens a list. `items()` returns the list (see OpenMenu) and
-- `pick(value)` takes the choice. Its label is set by the caller
-- (button.text:SetText), usually on every refresh.
local function Dropdown(parent, width, items, pick)
    local button
    button = FlatButton(parent, width, "", function(self)
        if menu and menu.owner == self then
            CloseMenu()
        else
            OpenMenu(self, items(), pick)
        end
    end)
    button.noPress = true
    button.text:ClearAllPoints()
    button.text:SetPoint("LEFT", 10, 0)
    button.text:SetPoint("RIGHT", -22, 0)
    button.text:SetJustifyH("LEFT")
    button.text:SetWordWrap(false)
    -- A small arrowhead on the right, drawn with three bars.
    for step = 0, 2 do
        local bar = button:CreateTexture(nil, "ARTWORK")
        Color(bar, C_MUTED)
        bar:SetSize(7 - step * 2, 1)
        bar:SetPoint("RIGHT", -(9 + step), 1 - step)
    end
    -- A list left open goes away with its button (a tab change, Esc).
    button:SetScript("OnHide", function(self)
        if menu and menu.owner == self then
            CloseMenu()
        end
    end)
    return button
end
UI.Dropdown = Dropdown

-- Buttons side by side, for a choice among a few. `defs`: { { text, onClick
-- }, ... }; returns the buttons and the width they take. Every button is
-- as wide as its text, and at least `minWidth`.
local function Segments(parent, defs, minWidth)
    local buttons, x = {}, 0
    for index, def in ipairs(defs) do
        local button = FlatButton(parent, 40, "", def[2])
        local width = SetLabel(button, def[1], minWidth or 44)
        button.offset = x
        buttons[index] = button
        x = x + width + 2
    end
    return buttons, x - 2
end
UI.Segments = Segments

-- Settings cards --------------------------------------------------------------

-- A card of settings. A row is { label, help, read, click } for an on/off
-- switch: `read` returns the text of its state, whether it is on and
-- whether it cannot be changed. Other rows:
--   action = true          a button; `read` gives its text (and "armed")
--   toggles = { { read, click }, ... }   buttons side by side
--   choices = { items, pick, read }      a drop-down list (see Dropdown)
--   slider = { low, high, step, format, get, set }
-- Any row may add `swatches = { { tip, get, set }, ... }`, drawn at its right
-- end. The help of a row shows on hover (tooltip and status bar). Controls
-- are redrawn with the window (UI.settingRows).
local ROW_H = 32

local function SettingsCard(page, x, y, width, title, rows)
    local card = Card(page, width, 42 + #rows * ROW_H + 6, L[title])
    card:SetPoint("TOPLEFT", x, -y)
    local redraw = UI.settingRows
    for index, def in ipairs(rows) do
        local row = CreateFrame("Frame", nil, card)
        row:SetSize(width - 12, ROW_H)
        row:SetPoint("TOPLEFT", 6, -(38 + (index - 1) * ROW_H))
        row:EnableMouse(true)
        row.hover = row:CreateTexture(nil, "BACKGROUND")
        row.hover:SetAllPoints()
        Color(row.hover, C_WHITE, 0.035)
        row.hover:Hide()
        row.tipTitle, row.tipText, row.tipAnchor = L[def[1]], L[def[2]], "ANCHOR_TOPLEFT"
        row:SetScript("OnEnter", function(self)
            self.hover:Show()
            ShowTip(self)
        end)
        row:SetScript("OnLeave", function(self)
            self.hover:Hide()
            HideTip(self)
        end)
        local label = Text(row, "GameFontHighlightSmall", C_TEXT, 11)
        label:SetPoint("LEFT", 8, 0)
        label:SetText(L[def[1]])

        -- Controls go from the right end of the row leftwards.
        local right = 8
        local function Place(control, controlWidth)
            control:SetPoint("RIGHT", row, "RIGHT", -right, 0)
            control.tipTitle, control.tipText, control.tipAnchor = row.tipTitle, row.tipText, "ANCHOR_TOPLEFT"
            right = right + controlWidth + 6
        end
        local swatches = def.swatches or {}
        for number = #swatches, 1, -1 do
            local square = Swatch(row, swatches[number][1], swatches[number][2], swatches[number][3])
            square:SetPoint("RIGHT", row, "RIGHT", -right, 0)
            right = right + 24 + 4
            redraw[#redraw + 1] = function() square:Update() end
        end
        if def.slider then
            local s = def.slider
            local slider = FlatSlider(row, 190, s[1], s[2], s[3], s[4], s[6])
            right = right + 52 -- the value is written after the track
            Place(slider, 190 - 52)
            redraw[#redraw + 1] = function() slider:SetShownValue(s[5]()) end
        elseif def.toggles then
            local defs = {}
            for number, toggle in ipairs(def.toggles) do
                defs[number] = { (toggle[1]()), function()
                    toggle[2]()
                    UI.Refresh()
                end }
            end
            local buttons, total = Segments(row, defs)
            for number, button in ipairs(buttons) do
                button:SetPoint("RIGHT", row, "RIGHT", -(right + total - button.offset - button:GetWidth()), 0)
                button.tipTitle, button.tipText, button.tipAnchor = row.tipTitle, row.tipText, "ANCHOR_TOPLEFT"
                local read = def.toggles[number][1]
                redraw[#redraw + 1] = function()
                    local _, on = read()
                    SetState(button, on and "active" or "normal")
                end
            end
        elseif def.choices then
            local list = Dropdown(row, 190, def.choices[1], function(value)
                def.choices[2](value)
                UI.Refresh()
            end)
            Place(list, 190)
            redraw[#redraw + 1] = function() list.text:SetText(def.choices[3]()) end
        elseif def.action then
            local button = FlatButton(row, 190, "", function()
                def[4]()
                UI.Refresh()
            end)
            Place(button, 190)
            redraw[#redraw + 1] = function()
                local text, armed = def[3]()
                button.text:SetText(text)
                SetState(button, armed and "active" or "normal")
            end
        else
            local switch = Switch(row, function()
                def[4]()
                UI.Refresh()
            end)
            Place(switch, 36)
            local state = Text(row, "GameFontHighlightSmall", C_MUTED)
            state:SetPoint("RIGHT", switch, "LEFT", -8, 0)
            redraw[#redraw + 1] = function()
                local text, on, locked = def[3]()
                switch:SetOn(on, locked)
                state:SetText(text)
                local color = (on and not locked) and C_GOLD or C_MUTED
                state:SetTextColor(color[1], color[2], color[3])
            end
        end
    end
    return 42 + #rows * ROW_H + 6 -- the height of the card
end
UI.SettingsCard = SettingsCard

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

-- The spell or item the cursor is holding, as an override value
-- ("spell:<id>" / "item:<id>"), or nil.
local function CursorValue()
    if not GetCursorInfo then
        return nil
    end
    local kind, id, _, spellID = GetCursorInfo()
    if kind == "spell" and spellID then
        return "spell:" .. spellID
    elseif kind == "item" and id then
        return "item:" .. id
    end
end
UI.CursorValue = CursorValue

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
