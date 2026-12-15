-- The settings window (/tibo qol, the minimap button, the game's options), a
-- list and a page: on the left a list of General and then every module of
-- ns.modules (Core.lua), a module's row with its title, its summary and its
-- on/off switch; on the right the page of the entry selected in the list:
-- its title, its description, a module's switch again, then its settings
-- (a module's `Rows`; General's minimap button and the kit's Look card).
-- The window keeps its size whatever the number of modules: General stays
-- at the top of the list and the modules' rows scroll under it (only the
-- rows in view exist), and each page is a scrolling column of its own.
-- Built from the list: a new module needs nothing here. The entry selected
-- is saved in TiboQoLDB.selected (Core.lua).
-- License: GPL-3.0-or-later.
local _, ns = ...
local Kit, L = TiboKit, ns.L
local WIDTH, HEIGHT, PAD, GAP = 720, 540, 14, 10
local TOP = Kit.HEADER + PAD
local LIST_W, LIST_H = 240, HEIGHT - TOP - PAD -- the list's card; each page as tall
local INSET, ROW_H = 5, 38 -- the rows' margin inside the card, and a row's height
local BAR = 10 -- room for a scroll bar: 4 apart, 6 wide
local ROW_W = LIST_W - 2 * INSET - BAR
local RULE = INSET + ROW_H + 5 -- the rule under General
local FIRST = RULE + 5 -- where the modules' rows start
local SHOWN = math.floor((LIST_H - INSET - FIRST) / ROW_H) -- modules' rows in view
local PAGE_X = PAD + LIST_W + PAD
local COLUMN = WIDTH - PAD - PAGE_X - BAR -- a page's width, clear of its scroll bar
local TEXT_X = 14 -- a page's title and description, in line with its cards' titles
local GENERAL = "general" -- the entry that is no module
local GENERAL_HELP = L["What is not a module: the minimap button, and the size and look of every Tibo window."]

local frame
local offset = 0 -- the modules hidden above the list's first row
local redraws, rows, pages = {}, {}, {}

local function Redraw()
    for _, redraw in ipairs(redraws) do
        redraw()
    end
end

-- The entry shown: the saved one, GENERAL when that module is gone.
local function Selected()
    local key = ns.Store().selected
    for _, module in ipairs(ns.modules) do
        if module.key == key then
            return key
        end
    end
    return GENERAL
end

local function Enabled(module)
    return ns.Settings(module.key).enabled and true or false
end

-- A module's on/off switch on `parent`; `module()` says whose.
local function ModuleSwitch(parent, module)
    local switch = Kit.Switch(parent, function()
        ns.SetEnabled(module(), not Enabled(module()))
        Redraw()
    end)
    switch.tipText = L["Turns it on or off; its settings are kept while it is off."]
    return switch
end

-- List ---------------------------------------------------------------------------

-- Shows the page of the selected entry, and draws the list again.
local function ShowPage()
    local selected = Selected()
    for key, page in pairs(pages) do
        page:SetShown(key == selected)
    end
    Redraw()
end

local function Select(key)
    ns.Store().selected = key
    ShowPage()
end

-- A row of the list in `card`, `y` down: its title and its summary, one line
-- each and cut with "..." when longer, and with `switch` a module's switch.
-- The row's entry is row.key (and row.module), set as it is drawn.
local function Row(card, y, switch)
    local row = Kit.ListRow(card, ROW_W, ROW_H)
    row:SetPoint("TOPLEFT", INSET, -y)
    local right = 8 -- where the texts end, from the row's right edge
    if switch then
        row.switch = ModuleSwitch(row, function() return row.module end)
        row.switch:SetPoint("RIGHT", -8, 0)
        right = 8 + 36 + 8
    end
    row.title = Kit.Text(row, "GameFontHighlight", Kit.C_TEXT)
    row.summary = Kit.Text(row, "GameFontHighlightSmall", Kit.C_MUTED)
    for index, text in ipairs({ row.title, row.summary }) do
        local top = index == 1 and -6 or -22
        text:SetPoint("TOPLEFT", 10, top)
        text:SetPoint("TOPRIGHT", -right, top)
        text:SetJustifyH("LEFT")
        text:SetWordWrap(false)
    end
    row:SetScript("OnClick", function(self) Select(self.key) end)
    row:SetScript("OnEnter", Kit.ShowTip)
    row:SetScript("OnLeave", Kit.HideTip)
    return row
end

-- Draws `row` as entry `key`, gold while selected; its tip says `help` whole.
local function Fill(row, key, title, summary, help)
    local selected = key == Selected()
    row.key, row.tipTitle, row.tipText = key, title, help
    row.title:SetText(title)
    row.summary:SetText(summary)
    local color = selected and Kit.C_GOLD or Kit.C_TEXT
    row.title:SetTextColor(color[1], color[2], color[3])
    row:SetSelected(selected)
end

local function BuildList()
    local card = Kit.Card(frame, LIST_W, LIST_H)
    card:SetPoint("TOPLEFT", PAD, -TOP)
    local general = Row(card, INSET)
    local rule = card:CreateTexture(nil, "ARTWORK")
    if card.look then
        Kit.Divider(rule, "TOP", 10, -RULE)
    else
        Kit.Color(rule, Kit.C_EDGE)
        rule:SetPoint("TOPLEFT", 10, -RULE)
        rule:SetPoint("TOPRIGHT", -10, -RULE)
        rule:SetHeight(1)
    end
    for index = 1, math.min(SHOWN, #ns.modules) do
        rows[index] = Row(card, FIRST + (index - 1) * ROW_H, true)
    end

    local function Draw()
        Fill(general, GENERAL, L["General"], L["Minimap button and look"], GENERAL_HELP)
        for index, row in ipairs(rows) do
            local module = ns.modules[offset + index]
            row.module = module
            row:SetShown(module ~= nil)
            if module then
                Fill(row, module.key, module.title, module.summary or module.description, module.description)
                row.switch.tipTitle = module.title
                row.switch:SetOn(Enabled(module))
            end
        end
    end
    redraws[#redraws + 1] = Draw

    -- Scrolling: the mouse wheel over the list, or the bar, shown only when
    -- the modules are more than the rows.
    local range = math.max(0, #ns.modules - SHOWN)
    local bar = Kit.ListScrollBar(card, SHOWN * ROW_H, function(value)
        if value ~= offset then
            offset = value
            Draw()
        end
    end)
    bar:SetPoint("TOPRIGHT", -INSET, -FIRST)
    bar:SetMinMaxValues(0, range)
    bar:SetShown(range > 0)
    card:EnableMouseWheel(true)
    card:SetScript("OnMouseWheel", function(_, delta)
        local value = math.max(0, math.min(range, offset - delta * 2))
        if value ~= offset then
            offset = value
            bar:SetValue(value)
            Draw()
        end
    end)
    -- The selected module in view as the window opens.
    for index, module in ipairs(ns.modules) do
        if module.key == Selected() and index > SHOWN then
            offset = math.min(range, index - SHOWN)
        end
    end
    bar:SetValue(offset)
    frame.list, frame.listBar, frame.generalRow, frame.rows = card, bar, general, rows
end

-- Pages ------------------------------------------------------------------------

-- The page of entry `key`: a scrolling column right of the list, hidden while
-- another entry is selected, with `title`, `description` and with `module`
-- its switch; `fill(content, y)` adds the rest from `y` down and returns how
-- tall that is.
local function Page(key, title, description, module, fill)
    local page = CreateFrame("Frame", nil, frame)
    page:SetPoint("TOPLEFT", PAGE_X, -TOP)
    page:SetSize(COLUMN + BAR, LIST_H)
    local scroll = Kit.Scroll(page, 48)
    scroll:SetPoint("TOPLEFT")
    scroll:SetSize(COLUMN, LIST_H)
    local content = scroll.content
    content:SetWidth(COLUMN)
    local right = -TEXT_X
    if module then
        local switch = ModuleSwitch(content, function() return module end)
        switch.tipTitle = title
        switch:SetPoint("TOPRIGHT", right, -4)
        right = right - 36 - 8
        redraws[#redraws + 1] = function() switch:SetOn(Enabled(module)) end
    end
    local heading = Kit.Text(content, "GameFontNormal", Kit.C_GOLD, 15)
    heading:SetPoint("TOPLEFT", TEXT_X, -4)
    heading:SetPoint("TOPRIGHT", right, -4)
    heading:SetJustifyH("LEFT")
    heading:SetWordWrap(false)
    heading:SetText(title)
    local help = Kit.Text(content, "GameFontHighlightSmall", Kit.C_MUTED)
    help:SetPoint("TOPLEFT", TEXT_X, -28)
    help:SetWidth(COLUMN - 2 * TEXT_X)
    help:SetJustifyH("LEFT")
    help:SetText(description)
    local y = 28 + math.max(12, help:GetStringHeight() or 12) + 14
    scroll:Fit(y + fill(content, y))
    page:Hide()
    pages[key] = page
end

local function Build()
    frame = Kit.Shell("TiboQoLFrame", { width = WIDTH, height = HEIGHT, title = L["Quality of life"], icon = ns.ICON })
    frame.pages = pages
    local options = { redraws = redraws, onChanged = Redraw }
    BuildList()
    Page(GENERAL, L["General"], GENERAL_HELP, nil, function(content, y)
        local height = Kit.SettingsCard(content, 0, y, COLUMN, L["Settings"], {
            { L["Minimap button"], L["A button on the minimap's edge that opens this window. Drag it to move it."],
                function() return "", ns.MinimapState().shown and true or false end,
                function()
                    local state = ns.MinimapState()
                    state.shown = not state.shown
                    ns.UpdateMinimapButton()
                end },
        }, options) + GAP
        return height + Kit.LookCard(content, 0, y + height, COLUMN, options)
    end)
    for _, module in ipairs(ns.modules) do
        Page(module.key, module.title, module.description, module, function(content, y)
            local list = module.Rows and module.Rows(ns.Settings(module.key))
            if not (list and #list > 0) then
                return 0
            end
            return (Kit.SettingsCard(content, 0, y, COLUMN, L["Settings"], list, options))
        end)
    end
    frame:SetScript("OnHide", function()
        for _, module in ipairs(ns.modules) do
            if module.WindowHidden then
                xpcall(module.WindowHidden, geterrorhandler())
            end
        end
    end)
end

local function Open()
    if not ns.loaded then
        return
    end
    if not frame then
        Build()
    end
    ShowPage()
    frame:Show()
end

-- Opens the window, or closes it when open (the minimap button).
function ns.ToggleWindow()
    if frame and frame:IsShown() then
        frame:Hide()
    else
        Open()
    end
end

Kit.AddCommand("qol", "", L["Opens TiboQoL's settings"], Open)

-- A page in the game's options that opens the window (the kit's, which
-- closes the game's options first), listed at login as the other Tibo
-- addons do.
local starter = CreateFrame("Frame")
starter:RegisterEvent("PLAYER_LOGIN")
starter:SetScript("OnEvent", function(self)
    self:UnregisterEvent("PLAYER_LOGIN")
    Kit.OptionsPage("TiboQoL", L["TiboQoL has its own window. Type /tibo qol or use the button below."],
        L["Open settings"], Open)
end)
