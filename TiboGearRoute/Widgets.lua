local _, ns = ...

-- The look is TiboKit's, the shared look of the Tibo addons: its palette,
-- header, buttons, switches, chips, rows and scroll areas. This file wires
-- them to the addon's settings and keeps what is this addon's own.
--   palette    W.SOURCE (a colour per kind of source); the rest is TiboKit's
--   frames     W.ICON (the windows' header icon)
--   controls   W.Button, W.Chip, W.Segmented, W.Switch, W.Tick, W.Stepper,
--              W.Radio; W.Chevron on a chip or a button
--   pop-ups    W.Popup (a list of options under a control), W.ClosePopup
--   forms      W.Form: rows of settings, for the settings panel and the
--              pop-ups alike
--   helpers    W.On (scripts that record their errors), W.Text, W.Fill,
--              W.Highlight, W.Tip, W.Hex, W.Cross, W.Money
-- Every control has Update(), which redraws it from its value (get()).
-- License: GPL-3.0-or-later.

local Kit = TiboKit
local L = ns.L
local W = {}
ns.W = W

local WHITE = "Interface\\Buttons\\WHITE8X8"

W.SOURCE = {
    quest = { 1, 0.82, 0 }, dungeon = { 0.35, 0.65, 1 }, drop = { 1, 0.5, 0.5 }, craft = { 0.4, 0.9, 0.45 }, vendor = { 1, 0.6, 0.24 },
    auction = { 0.78, 0.58, 1 }, owned = { 0.88, 0.9, 0.94 },
}

W.ICON = "Interface\\Icons\\INV_Misc_Map_01"

-- "|cffrrggbb" for colour `c`.
function W.Hex(c)
    return ("|cff%02x%02x%02x"):format(c[1] * 255, c[2] * 255, c[3] * 255)
end

-- Error `e` with the stack where it was raised. (One function for every
-- call: W.Safe wraps OnUpdate and event handlers.)
local function WithStack(e)
    return tostring(e) .. "\n" .. (debugstack and debugstack(2) or "")
end

-- A script handler that keeps its error (with the stack) in the saved dump
-- before passing it on: errors can't be copied out of the game.
function W.Safe(run)
    return function(...)
        local ok, err = xpcall(run, WithStack, ...)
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

-- A button's row lighter under the mouse, as the kit's rows are: in the
-- classic theme with the game's quest log light (Kit.Light).
function W.Highlight(frame)
    local t
    if Kit.Theme() == "classic" then
        t = frame:CreateTexture(nil, "HIGHLIGHT")
        Kit.Light(t)
    else
        t = W.Fill(frame, "HIGHLIGHT", Kit.C_WHITE, 0.035)
    end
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

-- 12g 40s: a price in copper, in words.
function W.Money(copper)
    local gold, silver = math.floor(copper / 10000), math.floor(copper % 10000 / 100)
    if gold > 0 then return silver > 0 and L["%dg %ds"]:format(gold, silver) or L["%dg"]:format(gold) end
    return silver > 0 and L["%ds"]:format(silver) or L["%dc"]:format(copper)
end

-- Gold from what a player typed: a number of gold ("1.5", or "1,5" as in
-- Spanish), or coins ("1g 50s", "75s", as in Spanish "1o 50p"); empty is 0.
-- nil when it is neither.
local COIN = { g = 1, o = 1, s = 0.01, p = 0.01, c = 0.0001 }
local function ParseGold(text)
    text = text:lower():gsub(",", "."):gsub("%s", "")
    if text == "" then return 0 end
    local gold = tonumber(text)
    if gold then return gold end
    if text:gsub("[%d%.]+[gospc]", "") ~= "" then return nil end
    gold = 0
    for number, coin in text:gmatch("([%d%.]+)([gospc])") do
        number = tonumber(number)
        if not number then return nil end
        gold = gold + number * COIN[coin]
    end
    return gold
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
-- choices: { { value, label }, ... }. holder:Tip(title, text) gives every
-- button that tooltip.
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
    function holder:Tip(title, text)
        for _, b in ipairs(segments) do W.Tip(b, title, text) end
    end
    return holder
end

-- A label and the kit's switch, `width` wide: the whole row clicks. 20
-- tall, 24 in the classic theme, whose check box is 24.
function W.Switch(parent, width, text, get, set)
    local row = CreateFrame("Button", nil, parent)
    row:SetSize(width, 20)
    W.Highlight(row)
    local function Flip()
        set(not get())
        row:Update()
    end
    local switch = Kit.Switch(row, W.Safe(Flip))
    if switch.look then row:SetHeight(24) end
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

-- A tick (the kit's check box) and its label, `width` wide: the whole row
-- clicks, and a longer label is cut with "...". The label is grey while
-- the tick is off, as a switch row's is.
function W.Tick(parent, width, text, get, set)
    local row = CreateFrame("Button", nil, parent)
    row:SetSize(width, 20)
    W.Highlight(row)
    local function Flip()
        set(not get())
        row:Update()
    end
    local check = Kit.Check(row, text, W.Safe(Flip))
    check:SetPoint("LEFT", 4, 0)
    check.label:SetPoint("RIGHT", row, "RIGHT", -4, 0)
    check.label:SetJustifyH("LEFT")
    check.label:SetWordWrap(false)
    -- (the tick explains itself as its row does)
    check:SetScript("OnEnter", function() Kit.ShowTip(row) end)
    check:SetScript("OnLeave", function() Kit.HideTip(row) end)
    row.label = check.label
    function row:Update()
        local on = get() and true or false
        check:SetOn(on)
        local c = on and Kit.C_TEXT or Kit.C_MUTED
        check.label:SetTextColor(c[1], c[2], c[3])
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

---------------------------------------------------------------- chevrons

-- A chevron over the right end of `owner` (a chip or a button: see
-- W.WithChevron) that runs open(), for a list of `owner`'s own options. A
-- small arrowhead drawn with three bars, as the kit's drop-down has; in the
-- classic theme the game's chat arrow, as the kit's drop-down has there.
-- chevron:Paint(marked, disabled): the kit's blue dot (Kit.ChangedDot) while
-- one of those options isn't its default; grey and deaf to clicks while
-- `disabled` (none of them applies now). It explains itself as any control
-- does (tipTitle).
function W.Chevron(owner, open)
    local chevron = CreateFrame("Button", nil, owner)
    chevron:SetPoint("TOPRIGHT")
    chevron:SetPoint("BOTTOMRIGHT")
    chevron:SetWidth(18)
    local arrow, bars, hover = nil, {}, false
    if owner.look then
        chevron.look = "arrow"
        arrow = chevron:CreateTexture(nil, "ARTWORK")
        arrow:SetSize(18, 18)
        arrow:SetPoint("RIGHT", -1, 0)
        local light = chevron:CreateTexture(nil, "HIGHLIGHT")
        Kit.Art(light, "arrowLight")
        light:SetAllPoints(arrow)
        Kit.Glow(light)
    else
        for step = 0, 2 do
            local bar = chevron:CreateTexture(nil, "ARTWORK")
            bar:SetSize(7 - step * 2, 1)
            bar:SetPoint("RIGHT", -(7 + step), 1 - step)
            bars[#bars + 1] = bar
        end
    end
    local mark = Kit.ChangedDot(chevron)
    function chevron:Paint(marked, disabled)
        self.marked, self.disabled = marked, disabled
        mark:SetShown(marked and true or false)
        self:EnableMouse(not disabled)
        if arrow then
            Kit.Art(arrow, disabled and "arrowOff" or "arrow")
        else
            local c = disabled and Kit.C_FAINT or hover and Kit.C_TEXT or Kit.C_MUTED
            for _, bar in ipairs(bars) do Kit.Color(bar, c) end
        end
    end
    chevron:SetScript("OnEnter", function(self)
        hover = true
        self:Paint(self.marked, self.disabled)
        Kit.ShowTip(self)
    end)
    chevron:SetScript("OnLeave", function(self)
        hover = false
        self:Paint(self.marked, self.disabled)
        Kit.HideTip(self)
    end)
    W.On(chevron, "OnClick", open)
    chevron:Paint(false, false)
    return chevron
end

-- Gives `button` (W.Chip's or W.Button's) a chevron at its right end that
-- runs open(): `button` grows `extra` pixels for it, now and on each
-- SetLabel, and its label moves left to stay centred in what is left
-- (`textX`, the kit's offset of a button's label). Returns the chevron.
function W.WithChevron(button, extra, open)
    button.textX = (button.textX or 0) - extra / 2
    button.text:SetPoint("CENTER", button.textX, 0)
    local SetLabel = button.SetLabel
    function button:SetLabel(text)
        SetLabel(self, text)
        self:SetWidth(self:GetWidth() + extra)
    end
    button:SetWidth(button:GetWidth() + extra)
    button.chevron = W.Chevron(button, open)
    return button.chevron
end

---------------------------------------------------------------- pop-ups

-- One pop-up open at a time, and an invisible button over the whole screen
-- under it: a click outside the pop-up closes it, as the kit's drop-down
-- lists do.
local POPUP_MAX = 420 -- (taller content scrolls)
local opened, catcher

local function Forget(popup)
    if opened == popup then
        opened = nil
        if catcher then catcher:Hide() end
    end
end

-- Closes the pop-up that is open, if any.
function W.ClosePopup()
    if opened then
        local popup = opened
        Forget(popup)
        popup:Hide()
    end
end

-- A list of options that opens under a control of `parent` (a window),
-- `width` wide: the kit's drop-down list's look, above everything, and it
-- stays open while its options are used. Returns it hidden, with
-- `content` (`width` less 18 wide: the caller fills it);
-- popup:Fit(height) sizes it to `height` of content, scrolling past 420;
-- popup:Open(...) shows it, anchored with SetPoint(...), and closes any
-- other; popup:Close() closes it, as a click outside it does. Not a child
-- of `parent`: the caller closes it when its window hides (W.ClosePopup).
function W.Popup(parent, width)
    -- (it hangs from UIParent, as the kit's drop-down list: a child of the
    -- window stayed under the catcher in game, which took every click on it)
    local popup = CreateFrame("Frame", nil, UIParent)
    popup:SetFrameStrata("FULLSCREEN_DIALOG")
    popup:SetClampedToScreen(true)
    popup:EnableMouse(true)
    popup:SetSize(width, 40)
    popup:Hide()
    if Kit.Theme() == "classic" then
        Kit.Framed(popup, "tooltip", Kit.C_HEADER)
    else
        Kit.Skin(popup, Kit.C_HEADER, Kit.C_EDGE_STRONG)
        Kit.Shadow(popup, 4)
    end
    popup.scroll = Kit.Scroll(popup, 44)
    popup.scroll:SetPoint("TOPLEFT", 4, -6)
    popup.scroll:SetPoint("BOTTOMRIGHT", -14, 6)
    popup.content = popup.scroll.content
    popup.content:SetWidth(width - 18)
    function popup:Fit(height)
        self:SetHeight(math.min(POPUP_MAX, height) + 12)
        self.scroll:Fit(height)
    end
    function popup:Open(...)
        if opened and opened ~= self then W.ClosePopup() end
        if not catcher then
            catcher = CreateFrame("Button", nil, UIParent)
            catcher:SetFrameStrata("FULLSCREEN")
            catcher:SetAllPoints(UIParent)
            catcher:RegisterForClicks("LeftButtonUp", "RightButtonUp")
            W.On(catcher, "OnClick", W.ClosePopup)
        end
        -- (at its window's scale)
        self:SetScale(parent:GetEffectiveScale() / UIParent:GetEffectiveScale())
        self:ClearAllPoints()
        self:SetPoint(...)
        opened = self
        catcher:Show()
        self:Show()
    end
    function popup:Close()
        if opened == self then W.ClosePopup() else self:Hide() end
    end
    popup:SetScript("OnHide", Forget)
    return popup
end

---------------------------------------------------------------- forms

-- Rows of settings on `parent`, `width` wide, top to bottom: the settings
-- panel's sections and the bar's pop-ups are made of these. A row shows
-- ns.db[key] (Core.DEFAULTS) and sets it, unless its opts give `get` and
-- `set`; `changed(displayOnly)` runs after a row is used (`displayOnly`:
-- the setting only changes how the list looks). Each row's opts: indent
-- (levels of 12 pixels), needs (a function: the row shows only while it is
-- true), height (a number, or a function for one that changes), display,
-- and what each kind below adds. A row is 20 tall, 24 in the classic theme
-- (its check box), 2 apart.
--   form:Layout(top)  shows the rows whose `needs` holds, from `top` down,
--                     and returns where they end
--   form:Any()        whether any row would show
--   form.controls     { { frame, key, indent, needs, height }, ... }
function W.Form(parent, width, changed)
    local form = { controls = {} }
    -- (the look the rows are made in, kept: a theme picked later shows
    -- after a /reload)
    local ROW = Kit.Theme() == "classic" and 24 or 20

    local function Add(frame, opts, key)
        opts = opts or {}
        form.controls[#form.controls + 1] = { frame = frame, key = key, indent = (opts.indent or 0) * 12,
            needs = opts.needs, height = opts.height or ROW }
        return frame
    end

    local function Width(opts)
        return width - 12 - ((opts and opts.indent or 0) * 12)
    end

    local function Accessors(key, opts)
        return opts.get or function() return ns.db[key] end, opts.set or function(on) ns.db[key] = on end
    end

    -- A switch row. opts: get/set, label (a function, for a label that
    -- changes).
    function form:Switch(key, label, tip, opts)
        opts = opts or {}
        local get, set = Accessors(key, opts)
        local row = W.Switch(parent, Width(opts), label, get, function(on)
            set(on)
            changed(opts.display)
        end)
        W.Tip(row, label, tip)
        if opts.label then
            local Update = row.Update
            function row:Update()
                row.label:SetText(opts.label() or "")
                W.Tip(row, opts.label(), tip)
                Update(row)
            end
        end
        return Add(row, opts, key)
    end

    -- A tick row (W.Tick). opts: get/set.
    function form:Tick(key, label, tip, opts)
        opts = opts or {}
        local get, set = Accessors(key, opts)
        local row = W.Tick(parent, Width(opts), label, get, function(on)
            set(on)
            changed(opts.display)
        end)
        row:SetHeight(ROW)
        W.Tip(row, label, tip)
        return Add(row, opts, key)
    end

    -- Ticks in `columns` columns, read down each column first: `items`, {
    -- { label, get, set }, ... }, each with tooltip `tip`. Saved under
    -- `key` (for form.controls).
    function form:Ticks(key, items, columns, tip, opts)
        opts = opts or {}
        local holder = CreateFrame("Frame", nil, parent)
        local cell = math.floor((Width(opts) - (columns - 1) * 4) / columns)
        local perColumn = math.ceil(#items / columns)
        holder:SetSize(Width(opts), math.max(1, perColumn * (ROW + 2) - 2))
        local ticks = {}
        for i, item in ipairs(items) do
            local tick = W.Tick(holder, cell, item[1], item[2], function(on)
                item[3](on)
                changed()
            end)
            tick:SetHeight(ROW)
            W.Tip(tick, item[1], tip)
            tick:SetPoint("TOPLEFT", math.floor((i - 1) / perColumn) * (cell + 4), -((i - 1) % perColumn) * (ROW + 2))
            ticks[i] = tick
        end
        function holder:Update()
            for _, tick in ipairs(ticks) do tick:Update() end
        end
        return Add(holder, { indent = opts.indent, needs = opts.needs, height = holder:GetHeight() }, key)
    end

    -- A number setting `key` on the kit's stepper. `format`: its line with
    -- the value (`zero`: the line at 0, if another).
    function form:Stepper(key, format, zero, tip, low, high, step, opts)
        opts = opts or {}
        local row = W.Stepper(parent, Width(opts), function(value)
            return ((value == 0 and zero) or format):format(value)
        end, function() return ns.db[key] end, function(value)
            ns.db[key] = value
            changed(opts.display)
        end, low, high, step)
        local Update = row.Update
        function row:Update()
            Update(row)
            W.Tip(row, row.label:GetText(), tip, L["Shift-click - or +: five steps at a time."])
        end
        return Add(row, opts, key)
    end

    -- A price setting `key`, in gold, 0 for no cap: its line (`name`, or
    -- `zero` while 0), a box to type the price in (see ParseGold; rounded
    -- to the silver, never below 0) and - and + that move to the next of
    -- `values` (ascending, from 0) below or above it. Not tested in game.
    function form:Price(key, name, zero, values, tip, opts)
        opts = opts or {}
        local row, box
        local function Set(gold)
            gold = math.floor(math.max(gold, 0) * 100 + 0.5) / 100
            if gold ~= ns.db[key] then
                ns.db[key] = gold
                changed(opts.display)
            end
            row:Update()
        end
        row = Kit.Stepper(parent, Width(opts), W.Safe(function(steps)
            local gold = ns.db[key]
            for _ = 1, math.abs(steps) do
                local next
                if steps > 0 then
                    for i = 1, #values do
                        if values[i] > gold then next = values[i] break end
                    end
                else
                    for i = #values, 1, -1 do
                        if values[i] < gold then next = values[i] break end
                    end
                end
                if not next then break end
                gold = next
            end
            Set(gold)
        end))
        local function Read()
            local gold = ns.db[key]
            return gold > 0 and W.Money(math.floor(gold * 10000 + 0.5)) or "0"
        end
        box = Kit.ValueBox(row, 64, Read, W.Safe(function(text)
            local gold = ParseGold(text)
            if gold then Set(gold) end
        end))
        box:SetHeight(18)
        box:SetJustifyH("RIGHT")
        -- Left of the stepper's - button (20 wide, 26 from the row's right).
        box:SetPoint("RIGHT", row, "RIGHT", -52, 0)
        row.label:SetPoint("RIGHT", box, "LEFT", -6, 0)
        function row:Update()
            local gold = ns.db[key]
            row:SetLine(gold > 0 and name or zero, gold > 0, gold < values[#values])
            if not box:HasFocus() then box:SetText(Read()) end
            W.Tip(row, row.label:GetText(), tip, L["Type a price in the box, as 1.5 or 1g 50s, or 0 for no cap. Shift-click - or +: five steps at a time."])
            W.Tip(box, row.tipTitle, row.tipText)
        end
        return Add(row, opts, key)
    end

    -- A line of grey text (wrapped). `text` may be a function.
    function form:Note(text, opts)
        opts = opts or {}
        local holder = CreateFrame("Frame", nil, parent)
        holder:SetSize(Width(opts), 14)
        local fs = W.Text(holder, "small")
        fs:SetPoint("TOPLEFT", 4, 0)
        fs:SetWidth(Width(opts) - 8)
        fs:SetWordWrap(true)
        function holder:Update()
            fs:SetText(type(text) == "function" and text() or text)
        end
        return Add(holder, { indent = opts.indent, needs = opts.needs,
            height = function() return math.max(12, fs:GetStringHeight() or 12) + 4 end })
    end

    -- A pick-one setting `key`: its question, then a line per choice.
    -- choices: { { value, label, tip }, ... } (`tip` for every choice
    -- without its own).
    function form:Choice(key, question, tip, choices, opts)
        opts = opts or {}
        form:Note(question, { indent = opts.indent, needs = opts.needs })
        for _, choice in ipairs(choices) do
            local row = W.Radio(parent, Width(opts), choice[2],
                function() return ns.db[key] == choice[1] end,
                function()
                    ns.db[key] = choice[1]
                    changed(opts.display)
                end)
            W.Tip(row, choice[2], choice[3] or tip)
            Add(row, { indent = opts.indent, needs = opts.needs }, key)
        end
    end

    -- A line of small buttons: { { label, tip, run }, ... }.
    function form:Buttons(list, opts)
        local holder = CreateFrame("Frame", nil, parent)
        holder:SetSize(Width(opts), 20)
        local x = 4
        for _, item in ipairs(list) do
            local b = W.Button(holder, item[1], nil, 18, function()
                item[3]()
                changed()
            end)
            b:SetPoint("LEFT", x, 0)
            x = x + b:GetWidth() + 4
            W.Tip(b, item[1], item[2])
        end
        function holder:Update() end
        return Add(holder, opts)
    end

    function form:Layout(top)
        local at = top
        for _, c in ipairs(self.controls) do
            local shown = not c.needs or c.needs()
            c.frame:SetShown(shown and true or false)
            if shown then
                c.frame:Update()
                c.frame:ClearAllPoints()
                c.frame:SetPoint("TOPLEFT", 6 + c.indent, -at)
                at = at + (type(c.height) == "function" and c.height() or c.height) + 2
            end
        end
        return at
    end

    function form:Any()
        for _, c in ipairs(self.controls) do
            if not c.needs or c.needs() then return true end
        end
        return false
    end

    return form
end
