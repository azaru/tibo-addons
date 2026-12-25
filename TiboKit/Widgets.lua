-- TiboKit widgets: hover help, buttons, switches, sliders, drop-down lists,
-- settings cards (and the look card that ends every addon's settings), edit
-- boxes, chips, the toggles of a folding filter card and the dot that marks
-- a change, list rows and scroll areas. The kit keeps no state of its own
-- between uses: whatever a widget reports goes to callbacks its creator gives
-- it.
-- License: GPL-3.0-or-later.
local Kit = TiboKit
local L = select(2, ...).L
local Color, Text, Skin, SetSkin, Shadow, Card = Kit.Color, Kit.Text, Kit.Skin, Kit.SetSkin, Kit.Shadow, Kit.Card
local Art, Glow, Light, Each, Slice, SliceArt = Kit.Art, Kit.Glow, Kit.Light, Kit.Each, Kit.Slice, Kit.SliceArt
local C_WINDOW, C_HEADER, C_CONTROL, C_HOVER, C_DISABLED = Kit.C_WINDOW, Kit.C_HEADER, Kit.C_CONTROL, Kit.C_HOVER, Kit.C_DISABLED
local C_EDGE, C_EDGE_STRONG, C_GOLD, C_GOLD_LIGHT, C_GOLD_BG = Kit.C_EDGE, Kit.C_EDGE_STRONG, Kit.C_GOLD, Kit.C_GOLD_LIGHT, Kit.C_GOLD_BG
local C_GOLD_HOVER, C_INK, C_EMPTY, C_DANGER_BG = Kit.C_GOLD_HOVER, Kit.C_INK, Kit.C_EMPTY, Kit.C_DANGER_BG
local C_TEXT, C_MUTED, C_FAINT, C_WHITE, C_DIFF = Kit.C_TEXT, Kit.C_MUTED, Kit.C_FAINT, Kit.C_WHITE, Kit.C_DIFF

-- Help on hover --------------------------------------------------------------

-- A control with `tipTitle` (and `tipText`) explains itself on hover in a
-- tooltip. When it also has `onTip`, that is told: onTip(title, text) as the
-- tip shows and onTip(nil) as it goes, so the window the control sits in can
-- repeat the help in its own panel or status bar.
local function ShowTip(owner)
    if not owner.tipTitle then
        return
    end
    if owner.onTip then
        owner.onTip(owner.tipTitle, owner.tipText)
    end
    GameTooltip:SetOwner(owner, owner.tipAnchor or "ANCHOR_RIGHT")
    GameTooltip:AddLine(owner.tipTitle, C_GOLD[1], C_GOLD[2], C_GOLD[3])
    if owner.tipText then
        GameTooltip:AddLine(owner.tipText, 0.85, 0.85, 0.88, true)
    end
    GameTooltip:Show()
end
Kit.ShowTip = ShowTip

local function HideTip(owner)
    if owner.tipTitle then
        GameTooltip:Hide()
        if owner.onTip then
            owner.onTip(nil)
        end
    end
end
Kit.HideTip = HideTip

-- A help panel: the name and the whole help of the control under the mouse
-- (Kit.SetHelp writes them), and `idle` when there is none.
function Kit.HelpCard(parent, width, height, idle)
    local card = Card(parent, width, height)
    local bar = card:CreateTexture(nil, "ARTWORK")
    Color(bar, C_GOLD)
    local inset = card.look and 5 or 1 -- (inside the classic border)
    bar:SetPoint("TOPLEFT", inset, -inset)
    bar:SetPoint("BOTTOMLEFT", inset, inset)
    bar:SetWidth(3)
    card.name = Text(card, "GameFontNormal", C_MUTED)
    card.name:SetPoint("TOPLEFT", 16, -14)
    card.body = Text(card, "GameFontHighlightSmall", C_TEXT, 11)
    card.body:SetPoint("TOPLEFT", 16, -36)
    card.body:SetWidth(width - 32)
    card.body:SetJustifyH("LEFT")
    card.idle = idle
    card.name:SetText(idle)
    return card
end

-- Shows `title` and `text` on a help panel; no title puts its idle line back.
function Kit.SetHelp(card, title, text)
    local color = title and C_GOLD or C_MUTED
    card.name:SetTextColor(color[1], color[2], color[3])
    card.name:SetText(title or card.idle)
    card.body:SetText(text or "")
end

-- Buttons --------------------------------------------------------------------

-- A button in the classic theme: the game's panel button, pressed while
-- held or "active", lit for "primary", darkened under a red text for
-- "danger"; a drop-down's frame does not change, its arrow greys out. The
-- text is in the dark theme's colours.
local function PaintArt(button, hover)
    local state, kind = button.state, button.kind
    local key, shade, text = "button", 1, (button.dim and not hover) and C_MUTED or C_TEXT
    if state == "disabled" then
        key, text = "buttonOff", C_FAINT
    elseif state == "active" then
        key, text = "buttonDown", C_GOLD
    elseif kind == "primary" then
        text = hover and C_GOLD_LIGHT or C_GOLD
    elseif kind == "danger" and hover then
        shade, text = 0.5, C_EMPTY
    end
    if button.look == "dropdown" then
        Art(button.arrow, state == "disabled" and "arrowOff" or "arrow")
    else
        SliceArt(button.face, button.down and state ~= "disabled" and "buttonDown" or key)
        Each(button.face, "SetVertexColor", shade, shade, shade)
        if kind == "primary" and state ~= "disabled" then
            button.lit:Show()
        else
            button.lit:Hide()
        end
    end
    button.text:SetTextColor(text[1], text[2], text[3])
end

-- Flat text button. `button.state` is "normal", "active" (gold) or
-- "disabled"; `button.kind` is nil, "primary" (the main action of a panel,
-- filled gold) or "danger" (turns red under the mouse). `button.dim` writes
-- a normal button's text in grey.
local function PaintButton(button, hover)
    if button.look then
        return PaintArt(button, hover)
    end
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
Kit.PaintButton = PaintButton

local function SetState(button, state)
    button.state = state
    button:EnableMouse(state ~= "disabled")
    PaintButton(button, false)
end
Kit.SetState = SetState

-- The label sinks one pixel while the button is held down; a classic
-- button shows its pressed art.
local function Press(button, down)
    if button.text and not button.noPress then
        button.text:SetPoint("CENTER", button.textX or 0, down and -1 or 0)
        if button.look then
            button.down = down
            PaintButton(button, button:IsMouseOver())
        end
    end
end

-- The classic theme's parts of a button, as `look` is: "button", the
-- panel button and its light; "dropdown", the drop-down's frame and arrow.
local function Dress(button, look)
    button.look = look
    local light = button:CreateTexture(nil, "HIGHLIGHT")
    if look == "dropdown" then
        button.face = Slice(button, "BACKGROUND", "dropdown", 128, 64, { 17, 112, 16, 43 }, 8, 7)
        button.arrow = button:CreateTexture(nil, "ARTWORK")
        button.arrow:SetSize(22, 22)
        button.arrow:SetPoint("RIGHT", -1, 0)
        Art(light, "arrowLight")
        light:SetAllPoints(button.arrow)
    else
        button.face = Slice(button, "BACKGROUND", "button", 128, 32, { 0, 80, 0, 22 }, 12, 10)
        button.lit = button:CreateTexture(nil, "ARTWORK")
        for _, texture in ipairs({ light, button.lit }) do
            Art(texture, "buttonLight", 0, 0.625, 0, 0.6875)
            texture:SetAllPoints()
        end
        Glow(button.lit)
    end
    Glow(light)
end

-- `look` is the kit's own: Dropdown's "dropdown" in the classic theme.
local function FlatButton(parent, width, text, onClick, kind, look)
    local button = CreateFrame("Button", nil, parent)
    button:SetSize(width, 24)
    if Kit.Theme() == "classic" then
        Dress(button, look or "button")
    else
        Skin(button, C_CONTROL, C_EDGE)
    end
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
Kit.FlatButton = FlatButton

-- Sets the label and widens the button to fit it; returns the new width.
local function SetLabel(button, text, minWidth)
    button.text:SetText(text)
    local width = math.max(minWidth or 0, (button.text:GetStringWidth() or 60) + 20)
    button:SetWidth(width)
    return width
end
Kit.SetLabel = SetLabel

-- An on/off switch: a track with a knob that sits right and turns gold when
-- on; in the classic theme the game's check box, its mark the knob, grey
-- when disabled. SetOn(on, disabled) draws it.
local function Switch(parent, onClick)
    local switch = CreateFrame("Button", nil, parent)
    switch:SetSize(36, 18)
    if Kit.Theme() == "classic" then
        switch.look = "check"
        switch.box, switch.knob = Kit.CheckArt(switch, 24)
    else
        Skin(switch, C_CONTROL, C_EDGE)
        switch.knob = switch:CreateTexture(nil, "ARTWORK")
        switch.knob:SetSize(12, 12)
    end
    function switch:SetOn(on, disabled)
        if self.look then
            if on then
                self.knob:Show()
            else
                self.knob:Hide()
            end
            self.box:SetDesaturated(disabled and true or false)
            self.knob:SetDesaturated(disabled and true or false)
            self:EnableMouse(not disabled)
            return
        end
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
Kit.Switch = Switch

-- A slider in the kit's style: a thin track, gold up to the thumb, and the
-- value written to its right. `onChange(value)` runs when the player moves
-- it; SetShownValue moves it without that.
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
    if Kit.Theme() == "classic" then
        -- The game's options slider: its bar and knob, no gold fill.
        slider.look = "slider"
        local track = slider:CreateTexture(nil, "BACKGROUND")
        Art(track, "sliderFill")
        track:SetPoint("TOPLEFT", 3, -6)
        track:SetPoint("BOTTOMRIGHT", -3, 6)
        Kit.Border(slider, "slider", 8, 0, false, "BORDER")
        local thumb = slider:CreateTexture(nil, "OVERLAY")
        Art(thumb, "sliderThumb")
        thumb:SetSize(32, 32)
        slider:SetThumbTexture(thumb)
    else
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
    end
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
Kit.FlatSlider = FlatSlider

-- A colour swatch. A click opens the game's colour picker; a right-click
-- puts the default back (`set()` with no values). `get` returns r, g, b.
-- `title` and `help` are its tip. The picker call is the one AceGUI-3.0
-- uses in addons that run on Forever (ColorPickerFrame:SetupColorPickerAndShow,
-- with swatchFunc and cancelFunc).
local function Swatch(parent, title, help, get, set)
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
    button.tipTitle = title
    button.tipText = help
    button.tipAnchor = "ANCHOR_TOP"
    button:SetScript("OnEnter", ShowTip)
    button:SetScript("OnLeave", HideTip)
    return button
end

-- Drop-down lists -------------------------------------------------------------
-- One list for every addon using the kit, drawn above everything; a click
-- outside it closes it (an invisible button under the list takes that
-- click). Its owner and pick are only kept while it is open.

local menu, catcher
local MENU_ROW = 22

local function CloseMenu()
    if menu then
        menu:Hide()
        catcher:Hide()
        menu.owner, menu.pick = nil, nil
    end
end
Kit.CloseMenu = CloseMenu

local function MenuRow(index)
    local row = menu.rows[index]
    if not row then
        row = CreateFrame("Button", nil, menu)
        row:SetHeight(MENU_ROW)
        row.hover = row:CreateTexture(nil, "BACKGROUND")
        row.hover:SetAllPoints()
        if menu.look then
            Light(row.hover)
        else
            Color(row.hover, C_HOVER)
        end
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
            if pick then -- (nil once the list has closed)
                pick(value)
            end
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
        menu = CreateFrame("Frame", nil, UIParent)
        menu:SetFrameStrata("FULLSCREEN_DIALOG")
        menu:SetClampedToScreen(true) -- a list opened near the bottom of the screen
        menu:EnableMouse(true)
        if Kit.Theme() == "classic" then
            Kit.Framed(menu, "tooltip", C_HEADER)
        else
            Skin(menu, C_HEADER, C_EDGE_STRONG)
            Shadow(menu, 4)
        end
        menu.rows = {}
    end
    menu.owner, menu.pick = owner, pick
    -- (the list hangs from UIParent: follow a window that has its own scale)
    menu:SetScale(owner:GetEffectiveScale() / UIParent:GetEffectiveScale())
    local width = owner:GetWidth() or 120
    -- (the rows stay inside the classic border)
    local side, top = menu.look and 5 or 1, menu.look and 6 or 4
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
        row:SetPoint("TOPLEFT", side, -(top + (index - 1) * MENU_ROW))
        row:SetPoint("TOPRIGHT", -side, -(top + (index - 1) * MENU_ROW))
        row:Show()
        width = math.max(width, (row.text:GetStringWidth() or 60) + 22 + 2 * side)
    end
    for index = #items + 1, #menu.rows do
        menu.rows[index]:Hide()
    end
    menu:SetSize(width, #items * MENU_ROW + 2 * top)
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
    end, nil, "dropdown")
    button.noPress = true
    button.text:ClearAllPoints()
    button.text:SetPoint("LEFT", 10, 0)
    button.text:SetPoint("RIGHT", -22, 0)
    button.text:SetJustifyH("LEFT")
    button.text:SetWordWrap(false)
    -- A small arrowhead on the right, drawn with three bars (a classic
    -- drop-down has the game's, see Dress).
    if not button.look then
        for step = 0, 2 do
            local bar = button:CreateTexture(nil, "ARTWORK")
            Color(bar, C_MUTED)
            bar:SetSize(7 - step * 2, 1)
            bar:SetPoint("RIGHT", -(9 + step), 1 - step)
        end
    end
    -- A list left open goes away with its button (a tab change, Esc).
    button:SetScript("OnHide", function(self)
        if menu and menu.owner == self then
            CloseMenu()
        end
    end)
    return button
end
Kit.Dropdown = Dropdown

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
Kit.Segments = Segments

-- Settings cards --------------------------------------------------------------

-- A card of settings. A row is { label, help, read, click } for an on/off
-- switch: `read` returns the text of its state, whether it is on and
-- whether it cannot be changed. Other rows:
--   action = true          a button; `read` gives its text (and "armed")
--   toggles = { { read, click }, ... }   buttons side by side
--   choices = { items, pick, read }      a drop-down list (see Dropdown)
--   slider = { low, high, step, format, get, set }
--   boxes = { { read, commit, color }, ... }   typed values side by side
--                          (Kit.ValueBox), each written in `color` if given
-- Any row may add `swatches = { { title, get, set }, ... }`, drawn at its
-- right end. Every text is shown as given; a label ends 8 pixels before its
-- row's controls (a switch's state text), cut with "..." when longer, and
-- the row's tip says it whole. `options`, from the window the card sits in:
--   onTip       gets the help of the row under the mouse (see ShowTip)
--   onChanged   runs after a switch, button, toggle or list is used
--   redraws     a list the card adds one function per control to: each
--               redraws its control, and the window runs them all
--   swatchHelp  the tip text of every swatch
--   fold        { open, toggle }: a card that folds to its title. A click on
--               the title runs toggle(); each redraw shows the rows while
--               open() is true. The addon keeps whether it is open.
-- Returns the height of the card (open), and the card: a folding card's
-- height changes with each redraw (card:GetHeight()). card:SetCardWidth(w)
-- gives the card and its rows a new width, its height kept: the controls
-- stay at the rows' right end and the labels take the room (or lose it).
local FOLDED_H = 36
local ROW_H = 32

function Kit.SettingsCard(page, x, y, width, title, rows, options)
    local height = 42 + #rows * ROW_H + 6
    local card = Card(page, width, height, title)
    card:SetPoint("TOPLEFT", x, -y)
    local redraw, onTip, onChanged = options.redraws, options.onTip, options.onChanged
    local frames = {}
    for index, def in ipairs(rows) do
        local row = CreateFrame("Frame", nil, card)
        frames[index] = row
        row:SetSize(width - 12, ROW_H)
        row:SetPoint("TOPLEFT", 6, -(38 + (index - 1) * ROW_H))
        row:EnableMouse(true)
        row.hover = row:CreateTexture(nil, "BACKGROUND")
        row.hover:SetAllPoints()
        if card.look then
            Light(row.hover)
        else
            Color(row.hover, C_WHITE, 0.035)
        end
        row.hover:Hide()
        row.tipTitle, row.tipText, row.tipAnchor, row.onTip = def[1], def[2], "ANCHOR_TOPLEFT", onTip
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
        label:SetJustifyH("LEFT")
        label:SetWordWrap(false)
        label:SetText(def[1])

        -- Controls go from the right end of the row leftwards; they explain
        -- themselves as their row does. A switch's `state` is its text.
        local right, state = 8, nil
        local function Tip(control)
            control.tipTitle, control.tipText, control.tipAnchor, control.onTip =
                row.tipTitle, row.tipText, "ANCHOR_TOPLEFT", onTip
        end
        local function Place(control, controlWidth)
            control:SetPoint("RIGHT", row, "RIGHT", -right, 0)
            Tip(control)
            right = right + controlWidth + 6
        end
        local swatches = def.swatches or {}
        for number = #swatches, 1, -1 do
            local s = swatches[number]
            local square = Swatch(row, s[1], options.swatchHelp, s[2], s[3])
            square.onTip = onTip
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
                    onChanged()
                end }
            end
            local buttons, total = Segments(row, defs)
            for number, button in ipairs(buttons) do
                button:SetPoint("RIGHT", row, "RIGHT", -(right + total - button.offset - button:GetWidth()), 0)
                Tip(button)
                local read = def.toggles[number][1]
                redraw[#redraw + 1] = function()
                    local _, on = read()
                    SetState(button, on and "active" or "normal")
                end
            end
            right = right + total + 6
        elseif def.choices then
            local list = Dropdown(row, 190, def.choices[1], function(value)
                def.choices[2](value)
                onChanged()
            end)
            Place(list, 190)
            redraw[#redraw + 1] = function() list.text:SetText(def.choices[3]()) end
        elseif def.boxes then
            for number = #def.boxes, 1, -1 do
                local b = def.boxes[number]
                local box = Kit.ValueBox(row, 52, b[1], function(text)
                    b[2](text)
                    onChanged()
                end)
                if b[3] then
                    box:SetTextColor(b[3][1], b[3][2], b[3][3])
                end
                Place(box, 52)
                redraw[#redraw + 1] = function()
                    if not box:HasFocus() then
                        box:SetText(b[1]())
                    end
                end
            end
        elseif def.action then
            local button = FlatButton(row, 190, "", function()
                def[4]()
                onChanged()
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
                onChanged()
            end)
            Place(switch, 36)
            state = Text(row, "GameFontHighlightSmall", C_MUTED)
            state:SetPoint("RIGHT", switch, "LEFT", -8, 0)
            redraw[#redraw + 1] = function()
                local text, on, locked = def[3]()
                switch:SetOn(on, locked)
                state:SetText(text)
                local color = (on and not locked) and C_GOLD or C_MUTED
                state:SetTextColor(color[1], color[2], color[3])
            end
        end
        if state then
            label:SetPoint("RIGHT", state, "LEFT", -8, 0)
        else
            label:SetPoint("RIGHT", row, "RIGHT", -(right + 2), 0) -- (`right` is 6 past the leftmost control)
        end
    end
    local fold = options.fold
    if fold then
        local head = CreateFrame("Button", nil, card)
        head:SetPoint("TOPLEFT")
        head:SetPoint("TOPRIGHT")
        head:SetHeight(FOLDED_H)
        local sign = Text(head, "GameFontNormal", C_MUTED)
        sign:SetPoint("TOPRIGHT", -14, -12)
        head:SetScript("OnClick", function() fold.toggle() end)
        redraw[#redraw + 1] = function()
            local open = fold.open() and true or false
            sign:SetText(open and "-" or "+")
            for _, row in ipairs(frames) do row:SetShown(open) end
            card.rule:SetShown(open)
            card:SetHeight(open and height or FOLDED_H)
        end
    end
    function card:SetCardWidth(newWidth)
        self:SetWidth(newWidth)
        for _, row in ipairs(frames) do row:SetWidth(newWidth - 12) end
    end
    return height, card
end

-- The card that ends every addon's settings: the settings the kit keeps for
-- every Tibo addon, the size of its windows (typed in percent,
-- Kit.SetWindowScale), their theme (two buttons, Kit.ChooseTheme) and the
-- language of its texts (a drop-down, Kit.ChooseLanguage: Automatic, then
-- Kit.LANGUAGES, each named in its own language). `options` as
-- SettingsCard's, which needs `redraws` and `onChanged`. Returns the height
-- of the card, and the card (with SetCardWidth, as SettingsCard's).
function Kit.LookCard(page, x, y, width, options)
    local function Theme(name, text)
        return { function() return text, Kit.Theme() == name end, function() Kit.ChooseTheme(name) end }
    end
    -- Automatic's value is nil, the choice saved for it.
    local function Languages()
        local chosen = select(2, Kit.Language())
        local items = { { nil, L["Automatic"], chosen == nil } }
        for _, language in ipairs(Kit.LANGUAGES) do
            items[#items + 1] = { language.code, language.name, chosen == language.code }
        end
        return items
    end
    local function Chosen()
        for _, item in ipairs(Languages()) do
            if item[3] then
                return item[2]
            end
        end
    end
    local rows = {
        { L["Window size, %"], L["How big every Tibo window is drawn, from 70 to 150; smaller when the screen has "
            .. "no room for it. On all your characters. Also /tibo scale."],
            boxes = { { function() return tostring(math.floor(Kit.WindowScale() * 100 + 0.5)) end,
                Kit.SetWindowScale } } },
        { L["Theme"], L["How every Tibo window is drawn: dark, or classic as the game's own windows. Changing it "
            .. "offers to reload the interface. On all your characters. Also /tibo theme."],
            toggles = { Theme("dark", L["dark"]), Theme("classic", L["classic"]) } },
        { L["Language"], L["The language every Tibo addon shows its texts in. Automatic: the game's. An addon with no "
            .. "texts in that language shows them in English. Changing it offers to reload the interface, after which "
            .. "it shows. On all your characters."],
            choices = { Languages, Kit.ChooseLanguage, Chosen } },
    }
    local toured = Kit.TourOf(page)
    if toured then
        rows[#rows + 1] = { L["Tour"], L["The cards that show what each part of this window is for, as the first time "
            .. "it opened."], function() return L["Show"] end, function() Kit.StartTour(toured) end, action = true }
    end
    return Kit.SettingsCard(page, x, y, width, L["Look"], rows, options)
end

-- Edit boxes -----------------------------------------------------------------

-- Classic: an edit box's border, gold while it has the focus.
local function Lit(box, on)
    local color = on and C_GOLD or box.look == "input" and C_WHITE or C_EDGE_STRONG
    Each(box.border, "SetVertexColor", color[1], color[2], color[3])
end

-- A plain edit box in the kit's skin; its edge turns gold while it has the
-- focus. In the classic theme a box of one line (32 pixels tall at most)
-- has the game's input frame, a taller one the tooltip's border. The caller
-- places it and sets its insets and lines. Escape, and a fight starting or
-- the focus taken in one, call box:Cancel(): here it only clears the focus,
-- the text kept; Kit.ValueBox's puts its value back.
function Kit.EditBox(parent, width, height)
    local box = CreateFrame("EditBox", nil, parent)
    box:SetSize(width, height)
    if Kit.Theme() ~= "classic" then
        Skin(box, C_WINDOW, C_EDGE_STRONG)
    elseif height > 32 then
        Kit.Framed(box, "tooltip", C_WINDOW)
    else
        box.look = "input"
        box.border = Slice(box, "BACKGROUND", "input", 128, 32, { 0, 128, 0, 20 }, 8, 6)
    end
    box:SetFontObject(GameFontHighlightSmall)
    box:SetAutoFocus(false)
    box.Cancel = box.ClearFocus
    local function Cancel(self)
        self:Cancel()
    end
    box:SetScript("OnEscapePressed", Cancel)
    -- A focused edit box swallows every key: never keep it into a fight.
    box:RegisterEvent("PLAYER_REGEN_DISABLED")
    box:SetScript("OnEvent", Cancel)
    box:SetScript("OnEditFocusGained", function(self)
        if InCombatLockdown() then
            self:Cancel()
        elseif self.look then
            Lit(self, true)
        else
            SetSkin(self, C_WINDOW, C_GOLD)
        end
    end)
    box:SetScript("OnEditFocusLost", function(self)
        if self.look then
            Lit(self, false)
        else
            SetSkin(self, C_WINDOW, C_EDGE_STRONG)
        end
    end)
    return box
end

-- Chips ----------------------------------------------------------------------

-- An on/off chip: a flat button with a dot before its label, lit ("active")
-- when on and grey when off. `color` is the dot's when on (gold by default).
-- chip:SetOn(on) draws it; chip:SetLabel(text) changes the label and fits
-- the width to it.
function Kit.Chip(parent, text, color, onClick)
    local chip = FlatButton(parent, 40, "", onClick)
    chip.dot = chip:CreateTexture(nil, "ARTWORK")
    chip.dot:SetSize(6, 6)
    chip.dot:SetPoint("LEFT", 8, 0)
    chip.textX = 4 -- the label sits right of the dot
    chip.text:SetPoint("CENTER", chip.textX, 0)
    function chip:SetLabel(label)
        self.text:SetText(label)
        self:SetWidth(math.min(240, (self.text:GetStringWidth() or 60) + 32))
    end
    function chip:SetOn(on)
        self.dim = not on
        SetState(self, on and "active" or "normal")
        Color(self.dot, on and (color or C_GOLD) or C_FAINT)
    end
    chip:SetLabel(text)
    chip:SetOn(false)
    return chip
end

-- Folding filters ------------------------------------------------------------
-- A card of filters above a list folds away under a button in the header,
-- and its rarely used filters are on a line that a button on the card
-- opens. The addon keeps whether the card is folded and the line open, and
-- passes them in each time it draws these; it places them, gives their tips
-- and shows the card, the line and the card's Reset.

-- A small dot in the palette's blue (C_DIFF) in the top right corner of
-- `owner`, hidden: shown, it says that something behind `owner` is not its
-- default. Flat in both themes, as the kit's dots are. Returns the texture.
local function ChangedDot(owner)
    local dot = owner:CreateTexture(nil, "OVERLAY")
    Color(dot, C_DIFF)
    dot:SetSize(4, 4)
    dot:SetPoint("TOPRIGHT", -3, -3)
    dot:Hide()
    return dot
end
Kit.ChangedDot = ChangedDot

-- The header's button that folds the card away and back: a flat button as
-- wide as its label `text`, that runs onClick. button:SetOpen(open,
-- changed) draws it: gold while the card shows (`open`), with its dot
-- (`button.dot`, ChangedDot) while `changed`, how many of the filters are
-- not their default, is above 0.
function Kit.FiltersButton(parent, text, onClick)
    local button = FlatButton(parent, 40, "", onClick)
    SetLabel(button, text)
    button.dot = ChangedDot(button)
    function button:SetOpen(open, changed)
        SetState(self, open and "active" or "normal")
        self.dot:SetShown(changed > 0)
    end
    return button
end

-- The card's button that opens the line of rarely used filters: a flat
-- button labelled `text` that runs onClick. button:SetOpen(open, changed)
-- draws it: gold while the line is open, its label followed by `changed`,
-- how many of the line's filters are not their default (shown or not), in
-- the palette's blue, and nothing after it at 0; it widens to fit.
function Kit.MoreButton(parent, text, onClick)
    local button = FlatButton(parent, 40, "", onClick)
    function button:SetOpen(open, changed)
        SetLabel(self, text .. (changed > 0 and "  " .. Kit.Hex(C_DIFF) .. changed .. "|r" or ""))
        SetState(self, open and "active" or "normal")
    end
    button:SetOpen(false, 0)
    return button
end

-- List rows ------------------------------------------------------------------

-- A row of a list, `width` wide: lighter under the mouse, where it explains
-- itself as any control does (tipTitle, see ShowTip).
local function Row(kind, parent, width)
    local row = CreateFrame(kind, nil, parent)
    row:SetSize(width, 20)
    row:EnableMouse(true)
    row.hover = row:CreateTexture(nil, "BACKGROUND")
    row.hover:SetAllPoints()
    if Kit.Theme() == "classic" then
        Light(row.hover)
    else
        Color(row.hover, C_WHITE, 0.035)
    end
    row.hover:Hide()
    row:SetScript("OnEnter", function(self)
        self.hover:Show()
        ShowTip(self)
    end)
    row:SetScript("OnLeave", function(self)
        self.hover:Hide()
        HideTip(self)
    end)
    return row
end

-- One line of a pick-one list: a small box, gold with a dot when picked, and
-- a label; in the classic theme the game's radio button, its dot lit when
-- picked. row:SetOn(picked) draws it.
function Kit.Radio(parent, width, text, onClick)
    local row = Row("Button", parent, width)
    row.box = CreateFrame("Frame", nil, row)
    row.box:SetSize(10, 10)
    row.box:SetPoint("LEFT", 6, 0)
    if Kit.Theme() == "classic" then
        -- The file's four parts: the button, its dot, its light, unused.
        row.look = "radio"
        local art, light = row.box:CreateTexture(nil, "ARTWORK"), row:CreateTexture(nil, "HIGHLIGHT")
        row.dot = row.box:CreateTexture(nil, "OVERLAY")
        for index, texture in ipairs({ art, row.dot, light }) do
            Art(texture, "radio", (index - 1) / 4, index / 4, 0, 1)
            texture:SetSize(16, 16)
            texture:SetPoint("CENTER", row.box)
        end
        Glow(row.dot)
        Glow(light)
    else
        Skin(row.box, C_CONTROL, C_EDGE_STRONG)
        row.dot = row.box:CreateTexture(nil, "ARTWORK")
        Color(row.dot, C_GOLD)
        row.dot:SetSize(4, 4)
        row.dot:SetPoint("CENTER")
    end
    row.label = Text(row)
    row.label:SetPoint("LEFT", row.box, "RIGHT", 8, 0)
    row.label:SetPoint("RIGHT", -4, 0)
    row.label:SetJustifyH("LEFT")
    row.label:SetWordWrap(false)
    row.label:SetText(text)
    function row:SetOn(on)
        if self.look then
            if on then
                self.dot:Show()
            else
                self.dot:Hide()
            end
        elseif on then
            SetSkin(self.box, C_GOLD_BG, C_GOLD)
            self.dot:Show()
        else
            SetSkin(self.box, C_CONTROL, C_EDGE_STRONG)
            self.dot:Hide()
        end
        local color = on and C_TEXT or C_MUTED
        self.label:SetTextColor(color[1], color[2], color[3])
    end
    row:SetScript("OnClick", onClick)
    row:SetOn(false)
    return row
end

-- A line of text with - and + buttons at its right end, for a number.
-- `onStep(steps)` runs on a click: -1 or 1, or -5 or 5 with Shift held.
-- row:SetLine(text, canLower, canRaise) writes the line and greys out a
-- button that can go no further.
function Kit.Stepper(parent, width, onStep)
    local row = Row("Frame", parent, width)
    local buttons = {}
    for index, sign in ipairs({ 1, -1 }) do
        local button = FlatButton(row, 20, sign < 0 and "-" or "+", function()
            onStep(sign * (IsShiftKeyDown() and 5 or 1))
        end)
        button:SetHeight(18)
        button:SetPoint("RIGHT", index == 1 and -4 or -26, 0)
        buttons[index] = button
    end
    row.label = Text(row)
    row.label:SetPoint("LEFT", 4, 0)
    row.label:SetPoint("RIGHT", buttons[2], "LEFT", -6, 0)
    row.label:SetJustifyH("LEFT")
    row.label:SetWordWrap(false)
    function row:SetLine(text, canLower, canRaise)
        self.label:SetText(text)
        SetState(buttons[1], canRaise and "normal" or "disabled")
        SetState(buttons[2], canLower and "normal" or "disabled")
    end
    return row
end

-- Scroll areas ----------------------------------------------------------------

-- The thumb of a thin scroll bar `bar`: a bar of the edge's colour, or the
-- game's knob in the classic theme (with `look`).
local function ScrollThumb(bar)
    local thumb = bar:CreateTexture(nil, "OVERLAY")
    if Kit.Theme() == "classic" then
        thumb.look = "knob"
        Art(thumb, "knob", 0.2, 0.8, 0.125, 0.875)
        thumb:SetSize(12, 16)
    else
        Color(thumb, C_EDGE_STRONG)
        thumb:SetSize(6, 24)
    end
    return thumb
end
Kit.ScrollThumb = ScrollThumb

-- A scrolling column with a thin bar at its right, 4 pixels out. Returns the
-- scroll frame, with `content` (the caller gives it its width and fills it)
-- and Fit(height), which sizes the content and the bar to it; the bar only
-- shows when the content is taller than the column. The mouse wheel moves
-- it `step` pixels.
function Kit.Scroll(parent, step)
    local scroll = CreateFrame("ScrollFrame", nil, parent)
    local content = CreateFrame("Frame", nil, scroll)
    content:SetSize(1, 1)
    scroll:SetScrollChild(content)
    scroll.content = content
    local bar = CreateFrame("Slider", nil, parent)
    bar:SetOrientation("VERTICAL")
    bar:SetWidth(6)
    bar:SetPoint("TOPLEFT", scroll, "TOPRIGHT", 4, 0)
    bar:SetPoint("BOTTOMLEFT", scroll, "BOTTOMRIGHT", 4, 0)
    local track = bar:CreateTexture(nil, "BACKGROUND")
    Color(track, C_CONTROL)
    track:SetAllPoints()
    local thumb = ScrollThumb(bar)
    bar:SetThumbTexture(thumb)
    bar:SetMinMaxValues(0, 0)
    bar:SetValueStep(1)
    bar:SetValue(0)
    bar:SetScript("OnValueChanged", function(_, value) scroll:SetVerticalScroll(value) end)
    scroll:EnableMouseWheel(true)
    scroll:SetScript("OnMouseWheel", function(_, delta)
        local low, high = bar:GetMinMaxValues()
        bar:SetValue(math.max(low, math.min(high, bar:GetValue() - delta * (step or 60))))
    end)
    local wanted = 1
    function scroll:Fit(height)
        wanted = height or wanted
        content:SetHeight(math.max(1, wanted))
        local view = self:GetHeight() or 0
        local range = math.max(0, wanted - view)
        bar:SetMinMaxValues(0, range)
        if bar:GetValue() > range then
            bar:SetValue(range)
        end
        if range > 0 then
            bar:Show()
            if view > 0 and not thumb.look then -- (the game's knob keeps its size)
                thumb:SetHeight(math.max(24, view * view / wanted))
            end
        else
            bar:Hide()
        end
    end
    scroll:SetScript("OnSizeChanged", function(self) self:Fit() end)
    return scroll
end
