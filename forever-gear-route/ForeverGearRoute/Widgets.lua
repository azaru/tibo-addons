local _, ns = ...

-- The look, and the controls everything is built from: flat dark frames in
-- the style of Forever Leveling BiS's Modern theme, drawn with the game's own
-- white texture only (no art of this addon's, none of that addon's).
--   palette    W.C, W.SOURCE (a colour per kind of source)
--   frames     W.Panel, W.TitleBand, W.Close, W.Scroll
--   controls   W.Button, W.Chip, W.Segmented, W.Switch, W.Stepper, W.Radio
--   helpers    W.On (scripts that record their errors), W.Text, W.Fill, W.Tooltip
-- Every control has Update(), which redraws it from its value.

local W = {}
ns.W = W

local WHITE = "Interface\\Buttons\\WHITE8X8"

W.C = {
    accent = { 1, 0.82, 0 },
    title = { 0.91, 0.77, 0.35 },
    window = { 0.059, 0.067, 0.082 },
    box = { 0.082, 0.094, 0.118 },
    surface = { 0.125, 0.141, 0.173 },
    track = { 0.035, 0.039, 0.05 },
    raised = { 0.165, 0.184, 0.224 },
    gain = { 0.2, 1, 0.6 },
    border = { 0.2, 0.22, 0.26 },
    thumb = { 0.23, 0.25, 0.3 },
    dim = { 0.6, 0.63, 0.68 },
    off = { 0.35, 0.38, 0.43 },
    bad = { 1, 0.42, 0.37 },
}

W.SOURCE = {
    quest = { 1, 0.82, 0 }, dungeon = { 0.35, 0.65, 1 }, craft = { 0.4, 0.9, 0.45 }, vendor = { 1, 0.6, 0.24 },
    auction = { 0.78, 0.58, 1 }, owned = { 0.88, 0.9, 0.94 },
}

W.TITLE_HEIGHT = 30

-- "|cffrrggbb" for colour `c`.
function W.Hex(c)
    return ("|cff%02x%02x%02x"):format(c[1] * 255, c[2] * 255, c[3] * 255)
end

-- Forever Leveling BiS's font objects where it has made them (they follow
-- its text size and font settings), else the game's.
local FONT = { title = "NormalLarge", header = "Normal", body = "HighlightSmall", small = "DisableSmall" }
function W.Font(kind)
    local name = FONT[kind]
    return _G["ForeverLevelingBiSFont" .. name] and ("ForeverLevelingBiSFont" .. name) or ("GameFont" .. name)
end

-- A script handler that keeps its error (with the stack) in the saved dump
-- before passing it on: errors can't be copied out of the game.
function W.Safe(run)
    return function(...)
        local ok, err = xpcall(run, function(e) return tostring(e) .. "\n" .. (debugstack and debugstack(2) or "") end, ...)
        if not ok then
            if ns.db then ns.db.uiError = err end
            geterrorhandler()(err)
        end
    end
end

function W.On(frame, script, run)
    frame:SetScript(script, run and W.Safe(run) or nil)
end

function W.Text(parent, kind, text)
    local fs = parent:CreateFontString(nil, "OVERLAY", W.Font(kind or "body"))
    fs:SetJustifyH("LEFT")
    fs:SetWordWrap(false)
    if text then fs:SetText(text) end
    return fs
end

-- A plain coloured texture on `parent` (`alpha`: over the colour's own).
function W.Fill(parent, layer, c, alpha)
    local t = parent:CreateTexture(nil, layer or "BACKGROUND")
    t:SetColorTexture(c[1], c[2], c[3], alpha or c[4] or 1)
    return t
end

local WHITE_C = { 1, 1, 1 }

function W.Highlight(frame)
    local t = W.Fill(frame, "HIGHLIGHT", WHITE_C, 0.08)
    t:SetAllPoints()
    return t
end

-- The game tooltip beside `frame`: a title, what it does, and a grey hint.
-- `text` and `hint` may be functions, for ones that change.
function W.Tooltip(frame, title, text, hint)
    W.On(frame, "OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(type(title) == "function" and title() or title, 1, 1, 1)
        local body = type(text) == "function" and text() or text
        if body then GameTooltip:AddLine(body, 1, 0.82, 0, true) end
        local last = type(hint) == "function" and hint() or hint
        if last then GameTooltip:AddLine(last, 0.53, 0.53, 0.53, true) end
        GameTooltip:Show()
    end)
    W.On(frame, "OnLeave", function() GameTooltip:Hide() end)
end

---------------------------------------------------------------- frames

-- A flat frame: `fill` with a one-pixel `edge` (the fill's own by default).
function W.Panel(kind, name, parent, fill, edge)
    local f = CreateFrame(kind or "Frame", name, parent, "BackdropTemplate")
    f:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 1 })
    f:SetBackdropColor(fill[1], fill[2], fill[3], fill[4] or 1)
    edge = edge or fill
    f:SetBackdropBorderColor(edge[1], edge[2], edge[3], edge[4] or 1)
    return f
end

-- The dark band along the top of a window, with its title. Returns the
-- title's font string.
function W.TitleBand(frame, text, kind)
    local band = W.Fill(frame, "BORDER", { 0, 0, 0 }, 0.35)
    band:SetPoint("TOPLEFT", 1, -1)
    band:SetPoint("TOPRIGHT", -1, -1)
    band:SetHeight(W.TITLE_HEIGHT)
    local rule = W.Fill(frame, "BORDER", WHITE_C, 0.08)
    rule:SetPoint("TOPLEFT", band, "BOTTOMLEFT")
    rule:SetPoint("TOPRIGHT", band, "BOTTOMRIGHT")
    rule:SetHeight(1)
    local title = W.Text(frame, kind or "title", text)
    title:SetPoint("LEFT", band, "LEFT", 12, 0)
    title:SetTextColor(W.C.title[1], W.C.title[2], W.C.title[3])
    return title
end

-- A cross drawn from two bars, `size` across, centred on `parent`. Returns
-- a function that colours it.
function W.Cross(parent, size)
    local bars = {}
    for i, turn in ipairs({ 45, -45 }) do
        local bar = parent:CreateTexture(nil, "ARTWORK")
        bar:SetTexture(WHITE)
        bar:SetSize(size, 2)
        bar:SetPoint("CENTER")
        bar:SetRotation(math.rad(turn))
        bars[i] = bar
    end
    return function(c, alpha)
        for _, bar in ipairs(bars) do bar:SetVertexColor(c[1], c[2], c[3], alpha or 1) end
    end
end

-- The close button of a window, in its title band's corner.
function W.Close(frame, run)
    local b = W.Panel("Button", nil, frame, W.C.surface)
    b:SetSize(20, 20)
    b:SetPoint("TOPRIGHT", -6, -6)
    local Colour = W.Cross(b, 11)
    Colour({ 0.75, 0.75, 0.75 })
    W.On(b, "OnEnter", function() Colour(W.C.accent) end)
    W.On(b, "OnLeave", function() Colour({ 0.75, 0.75, 0.75 }) end)
    W.On(b, "OnClick", run or function() frame:Hide() end)
    return b
end

-- A scrolling column: returns the scroll frame, with .content (give it its
-- width) and :Fit(height), which sizes the content and the thin bar beside it.
function W.Scroll(parent, step)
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
    local track = W.Fill(bar, "BACKGROUND", WHITE_C, 0.03)
    track:SetAllPoints()
    bar:SetThumbTexture(WHITE)
    local thumb = bar:GetThumbTexture()
    thumb:SetVertexColor(W.C.thumb[1], W.C.thumb[2], W.C.thumb[3])
    thumb:SetSize(6, 24)
    bar:SetMinMaxValues(0, 0)
    bar:SetValueStep(1)
    bar:SetValue(0)
    W.On(bar, "OnValueChanged", function(_, value) scroll:SetVerticalScroll(value) end)
    scroll:EnableMouseWheel(true)
    W.On(scroll, "OnMouseWheel", function(_, delta)
        local low, high = bar:GetMinMaxValues()
        bar:SetValue(math.max(low, math.min(high, bar:GetValue() - delta * (step or 60))))
    end)
    local wanted = 1
    function scroll:Fit(height)
        wanted = height or wanted
        content:SetHeight(math.max(1, wanted))
        local view = scroll:GetHeight() or 0
        local range = math.max(0, wanted - view)
        bar:SetMinMaxValues(0, range)
        if bar:GetValue() > range then bar:SetValue(range) end
        bar:SetShown(range > 0)
        if range > 0 and view > 0 then thumb:SetHeight(math.max(24, view * view / wanted)) end
    end
    W.On(scroll, "OnSizeChanged", function() scroll:Fit() end)
    return scroll
end

---------------------------------------------------------------- controls

-- A flat button. :SetActive(on) lights its text in the accent.
function W.Button(parent, text, width, height, run)
    local b = W.Panel("Button", nil, parent, W.C.surface)
    b.label = W.Text(b, "body", text)
    b.label:SetPoint("CENTER")
    b:SetSize(width or (b.label:GetStringWidth() + 18), height or 22)
    W.Highlight(b)
    if run then W.On(b, "OnClick", run) end
    function b:SetLabel(now)
        b.label:SetText(now)
        if not width then b:SetWidth(b.label:GetStringWidth() + 18) end
    end
    function b:SetActive(on)
        local c = on and W.C.accent or WHITE_C
        b.label:SetTextColor(c[1], c[2], c[3])
    end
    return b
end

-- An on/off chip: a dot and a label. `colour`: the dot's when on (the accent
-- by default). get() gives its value, set(value) takes a click's.
function W.Chip(parent, text, colour, get, set)
    local b = W.Panel("Button", nil, parent, W.C.track)
    b:SetHeight(20)
    local dot = W.Fill(b, "ARTWORK", W.C.raised)
    dot:SetSize(6, 6)
    dot:SetPoint("LEFT", 7, 0)
    b.label = W.Text(b, "body", text)
    b.label:SetPoint("LEFT", dot, "RIGHT", 6, 0)
    W.Highlight(b)
    function b:SetLabel(now)
        b.label:SetText(now)
        b:SetWidth(math.min(240, b.label:GetStringWidth() + 27))
    end
    b:SetLabel(text)
    function b:Update()
        local on = get() and true or false
        local fill = on and W.C.raised or W.C.track
        local c = on and (colour or W.C.accent) or W.C.raised
        b:SetBackdropColor(fill[1], fill[2], fill[3], 1)
        b:SetBackdropBorderColor(fill[1], fill[2], fill[3], 1)
        dot:SetColorTexture(c[1], c[2], c[3], 1)
        b.label:SetAlpha(on and 1 or 0.55)
    end
    W.On(b, "OnClick", function()
        set(not get())
        b:Update()
    end)
    return b
end

-- One choice of a few, side by side on a sunken track.
-- choices: { { value, label }, ... }.
function W.Segmented(parent, choices, get, set)
    local track = W.Panel("Frame", nil, parent, W.C.track)
    track:SetHeight(20)
    local segments, x = {}, 2
    for i, choice in ipairs(choices) do
        local b = W.Panel("Button", nil, track, W.C.raised)
        b.label = W.Text(b, "body", choice[2])
        b.label:SetPoint("CENTER")
        b:SetSize(math.max(56, b.label:GetStringWidth() + 18), 16)
        b:SetPoint("LEFT", x, 0)
        x = x + b:GetWidth() + 2
        W.On(b, "OnClick", function()
            set(choice[1])
            track:Update()
        end)
        segments[i] = b
    end
    track:SetWidth(x)
    function track:Update()
        local value = get()
        for i, b in ipairs(segments) do
            local on = choices[i][1] == value
            local c = on and W.C.accent or W.C.dim
            b:SetBackdropColor(W.C.raised[1], W.C.raised[2], W.C.raised[3], on and 1 or 0)
            b:SetBackdropBorderColor(W.C.raised[1], W.C.raised[2], W.C.raised[3], on and 1 or 0)
            b.label:SetTextColor(c[1], c[2], c[3])
        end
    end
    return track
end

-- A switch with its label, `width` wide: the whole row clicks.
function W.Switch(parent, width, text, get, set)
    local row = CreateFrame("Button", nil, parent)
    row:SetSize(width, 20)
    W.Highlight(row)
    local track = W.Panel("Frame", nil, row, W.C.track, W.C.raised)
    track:SetSize(28, 14)
    track:SetPoint("RIGHT", -4, 0)
    local knob = W.Fill(track, "ARTWORK", W.C.off)
    knob:SetSize(8, 8)
    row.label = W.Text(row, "body", text)
    row.label:SetPoint("LEFT", 4, 0)
    row.label:SetPoint("RIGHT", track, "LEFT", -6, 0)
    function row:Update()
        local on = get() and true or false
        local c = on and W.C.accent or W.C.off
        knob:ClearAllPoints()
        knob:SetPoint(on and "RIGHT" or "LEFT", on and -3 or 3, 0)
        knob:SetColorTexture(c[1], c[2], c[3], 1)
        row.label:SetAlpha(on and 1 or 0.55)
    end
    W.On(row, "OnClick", function()
        set(not get())
        row:Update()
    end)
    return row
end

-- A number with - and + buttons, `width` wide. text(value) gives its line;
-- shift-click moves five steps.
function W.Stepper(parent, width, text, get, set, low, high, step)
    local row = CreateFrame("Frame", nil, parent)
    row:SetSize(width, 20)
    row:EnableMouse(true)
    local buttons = {}
    for i, by in ipairs({ step, -step }) do
        local b = W.Button(row, by < 0 and "-" or "+", 20, 18, function()
            set(math.max(low, math.min(high, get() + by * (IsShiftKeyDown() and 5 or 1))))
            row:Update()
        end)
        b:SetPoint("RIGHT", i == 1 and -4 or -26, 0)
        buttons[i] = b
    end
    row.label = W.Text(row, "body")
    row.label:SetPoint("LEFT", 4, 0)
    row.label:SetPoint("RIGHT", buttons[2], "LEFT", -6, 0)
    function row:Update()
        local value = get()
        row.label:SetText(text(value))
        buttons[1]:SetEnabled(value < high)
        buttons[1]:SetAlpha(value < high and 1 or 0.4)
        buttons[2]:SetEnabled(value > low)
        buttons[2]:SetAlpha(value > low and 1 or 0.4)
    end
    return row
end

-- One line of a pick-one list, `width` wide: a dot (lit when picked) and a label.
function W.Radio(parent, width, text, picked, pick)
    local row = CreateFrame("Button", nil, parent)
    row:SetSize(width, 20)
    W.Highlight(row)
    local dot = W.Fill(row, "ARTWORK", W.C.off)
    dot:SetSize(6, 6)
    dot:SetPoint("LEFT", 8, 0)
    row.label = W.Text(row, "body", text)
    row.label:SetPoint("LEFT", dot, "RIGHT", 8, 0)
    row.label:SetPoint("RIGHT", -4, 0)
    function row:Update()
        local on = picked()
        local c = on and W.C.accent or W.C.off
        dot:SetColorTexture(c[1], c[2], c[3], 1)
        row.label:SetAlpha(on and 1 or 0.55)
    end
    W.On(row, "OnClick", function()
        pick()
        row:Update()
    end)
    return row
end
