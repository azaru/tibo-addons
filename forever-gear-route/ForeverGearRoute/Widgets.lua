local _, ns = ...

-- The look is TiboKit's, the shared look of the Tibo addons: its palette,
-- header, buttons, switches, chips, rows and scroll areas. This file wires
-- them to the addon's settings and keeps what is this addon's own.
--   palette    W.SOURCE (a colour per kind of source); the rest is TiboKit's
--   frames     W.HEADER (the kit header's height), W.ICON, W.Close
--   controls   W.Button, W.Chip, W.Segmented, W.Switch, W.Stepper, W.Radio
--   helpers    W.On (scripts that record their errors), W.Text, W.Fill,
--              W.Highlight, W.Tip, W.Hex, W.Cross
-- Every control has Update(), which redraws it from its value (get()).

local Kit = TiboKit
local W = {}
ns.W = W

local WHITE = "Interface\\Buttons\\WHITE8X8"

W.SOURCE = {
    quest = { 1, 0.82, 0 }, dungeon = { 0.35, 0.65, 1 }, craft = { 0.4, 0.9, 0.45 }, vendor = { 1, 0.6, 0.24 },
    auction = { 0.78, 0.58, 1 }, owned = { 0.88, 0.9, 0.94 },
}

W.HEADER = 52 -- (the kit's header: room for its icon)
W.ICON = "Interface\\Icons\\INV_Misc_Map_01"

-- "|cffrrggbb" for colour `c`.
function W.Hex(c)
    return ("|cff%02x%02x%02x"):format(c[1] * 255, c[2] * 255, c[3] * 255)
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

-- The kit's text, by kind: header (larger), body, small (grey).
local FONT = {
    header = { "GameFontNormal", Kit.C_TEXT },
    body = { "GameFontHighlightSmall", Kit.C_TEXT },
    small = { "GameFontHighlightSmall", Kit.C_MUTED },
}
function W.Text(parent, kind, text)
    local font = FONT[kind or "body"]
    local fs = Kit.Text(parent, font[1], font[2])
    fs:SetJustifyH("LEFT")
    fs:SetWordWrap(false)
    if text then fs:SetText(text) end
    return fs
end

-- A plain coloured texture on `parent` (`alpha`: 1 by default).
function W.Fill(parent, layer, c, alpha)
    local t = parent:CreateTexture(nil, layer or "BACKGROUND")
    Kit.Color(t, c, alpha)
    return t
end

-- A button's row lighter under the mouse, as the kit's rows are.
function W.Highlight(frame)
    local t = W.Fill(frame, "HIGHLIGHT", Kit.C_WHITE, 0.035)
    t:SetAllPoints()
    return t
end

-- The kit's hover help on `frame`: a title, what it does, and a grey hint.
-- (Shown by the kit's controls and rows; set it again when it changes.)
function W.Tip(frame, title, text, hint)
    frame.tipTitle = title
    if hint then
        text = (text and (text .. "\n") or "") .. W.Hex(Kit.C_MUTED) .. hint .. "|r"
    end
    frame.tipText = text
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

---------------------------------------------------------------- frames

-- The close button of a window: the kit's danger button, in its header's
-- corner.
function W.Close(frame, run)
    local b = Kit.FlatButton(frame, 26, "X", W.Safe(run or function() frame:Hide() end), "danger")
    b:SetPoint("TOPRIGHT", -14, -14)
    return b
end

---------------------------------------------------------------- controls

-- The kit's flat button (`width`: its text's by default). :SetActive(on)
-- lights it.
function W.Button(parent, text, width, height, run)
    local b = Kit.FlatButton(parent, width or 40, text, run and W.Safe(run))
    b:SetHeight(height or 22)
    function b:SetLabel(now)
        if width then b.text:SetText(now) else Kit.SetLabel(b, now) end
    end
    b:SetLabel(text)
    function b:SetActive(on)
        Kit.SetState(b, on and "active" or "normal")
    end
    return b
end

-- The kit's on/off chip. `colour`: its dot's when on (gold by default).
-- get() gives its value, set(value) takes a click's.
function W.Chip(parent, text, colour, get, set)
    local b
    b = Kit.Chip(parent, text, colour, W.Safe(function()
        set(not get())
        b:Update()
    end))
    b:SetHeight(20)
    function b:Update()
        b:SetOn(get() and true or false)
    end
    return b
end

-- One choice of a few: the kit's buttons side by side, the chosen one lit.
-- choices: { { value, label }, ... }.
function W.Segmented(parent, choices, get, set)
    local holder = CreateFrame("Frame", nil, parent)
    holder:SetHeight(20)
    local defs = {}
    for i, choice in ipairs(choices) do
        defs[i] = { choice[2], W.Safe(function()
            set(choice[1])
            holder:Update()
        end) }
    end
    local segments, width = Kit.Segments(holder, defs, 56)
    for _, b in ipairs(segments) do
        b:SetHeight(20)
        b:SetPoint("LEFT", b.offset, 0)
    end
    holder:SetWidth(width)
    function holder:Update()
        local value = get()
        for i, b in ipairs(segments) do
            Kit.SetState(b, choices[i][1] == value and "active" or "normal")
        end
    end
    return holder
end

-- A label and the kit's switch, `width` wide: the whole row clicks.
function W.Switch(parent, width, text, get, set)
    local row = CreateFrame("Button", nil, parent)
    row:SetSize(width, 20)
    W.Highlight(row)
    local function Flip()
        set(not get())
        row:Update()
    end
    local switch = Kit.Switch(row, W.Safe(Flip))
    switch:SetPoint("RIGHT", -4, 0)
    -- (the switch explains itself as its row does)
    switch:SetScript("OnEnter", function() Kit.ShowTip(row) end)
    switch:SetScript("OnLeave", function() Kit.HideTip(row) end)
    row.label = W.Text(row, "body", text)
    row.label:SetPoint("LEFT", 4, 0)
    row.label:SetPoint("RIGHT", switch, "LEFT", -6, 0)
    function row:Update()
        local on = get() and true or false
        switch:SetOn(on)
        local c = on and Kit.C_TEXT or Kit.C_MUTED
        row.label:SetTextColor(c[1], c[2], c[3])
    end
    W.On(row, "OnClick", Flip)
    row:SetScript("OnEnter", Kit.ShowTip)
    row:SetScript("OnLeave", Kit.HideTip)
    return row
end

-- The kit's number line with - and +, `width` wide, kept between `low` and
-- `high` by `step`. text(value) gives its line; shift-click moves five steps.
function W.Stepper(parent, width, text, get, set, low, high, step)
    local row
    row = Kit.Stepper(parent, width, W.Safe(function(steps)
        set(math.max(low, math.min(high, get() + steps * step)))
        row:Update()
    end))
    function row:Update()
        local value = get()
        row:SetLine(text(value), value > low, value < high)
    end
    return row
end

-- One line of a pick-one list, `width` wide: the kit's radio row.
function W.Radio(parent, width, text, picked, pick)
    local row
    row = Kit.Radio(parent, width, text, W.Safe(function()
        pick()
        row:Update()
    end))
    function row:Update()
        row:SetOn(picked() and true or false)
    end
    return row
end
