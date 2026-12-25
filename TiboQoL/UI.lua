-- The settings window (/tibo qol, the minimap button, the game's options), a
-- list and a page: on the left a list of General and then every module of
-- ns.modules (Core.lua), a module's row with its title, its summary and its
-- on/off switch; on the right the page of the entry selected in the list:
-- its title, its description, a module's switch again, then its settings
-- (a module's `Rows`; General's minimap button and the kit's Look card).
-- The window's size does not follow the number of modules: General stays
-- at the top of the list and the modules' rows scroll under it (only the
-- rows in view exist), and each page is a scrolling column of its own. Its
-- size is the kit's (Kit.Shell's `resize`): its height from the screen or
-- as the player drags its grip, the list, its rows and the pages following
-- it; its width as the player drags it, never under the base, the list
-- keeping its width and the pages taking what is past the base, their
-- descriptions and settings cards following (Layout, FitPage). Built from
-- the list: a new module needs nothing here. The entry selected is saved in
-- TiboQoLDB.selected (Core.lua).
-- License: GPL-3.0-or-later.
local _, ns = ...
local Kit, L = TiboKit, ns.L
local WIDTH, HEIGHT, PAD, GAP = 720, 540, 14, 10 -- its base size, and its least width
local MIN_HEIGHT, MAX_HEIGHT = 400, 900 -- as the player may drag it
local TOP = Kit.HEADER + PAD
local MAX_WIDTH = 4000 -- past any screen: the kit keeps the window within it
local LIST_W = 240 -- the list's card; it and each page are as tall as the window allows (Layout)
local INSET, ROW_H = 5, 38 -- the rows' margin inside the card, and a row's height
local BAR = 10 -- room for a scroll bar: 4 apart, 6 wide
local GRIP = 10 -- a page ends this much above the list, its scroll bar clear of the kit's resize grip
local ROW_W = LIST_W - 2 * INSET - BAR
local RULE = INSET + ROW_H + 5 -- the rule under General
local FIRST = RULE + 5 -- where the modules' rows start
local PAGE_X = PAD + LIST_W + PAD
local TEXT_X = 14 -- a page's title and description, in line with its cards' titles
local GENERAL = "general" -- the entry that is no module
local GENERAL_HELP = L["What is not a module: the minimap button, and the size and look of every Tibo window."]

local frame
local offset = 0 -- the modules hidden above the list's first row
local shown = 0 -- the modules' rows in view (Layout)
local laidWidth, laidHeight -- the window's size the list and pages were laid out for
local redraws, rows, pages = {}, {}, {}
local made = {} -- every module row made; `rows` is those in view, in order
local DrawList -- (BuildList's)

-- How tall the list's card is in a window `height` tall (each page GRIP
-- less).
local function ListHeight(height)
    return height - TOP - PAD
end

-- A page's width in a window `width` wide, clear of its scroll bar: 428
-- at the base width, and all that is past it.
local function Column(width)
    return width - PAD - PAGE_X - BAR
end

local function Redraw()
    for _, redraw in ipairs(redraws) do
        redraw()
    end
end
ns.Redraw = Redraw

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
ns.ShowEntry = Select -- (Tour.lua)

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
    local card = Kit.Card(frame, LIST_W, ListHeight(frame:GetHeight()))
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
    DrawList = Draw

    -- Scrolling: the mouse wheel over the list, or the bar, shown only when
    -- the modules are more than the rows (its height and range: Layout).
    local bar = Kit.ListScrollBar(card, ROW_H, function(value)
        if value ~= offset then
            offset = value
            Draw()
        end
    end)
    bar:SetPoint("TOPRIGHT", -INSET, -FIRST)
    card:EnableMouseWheel(true)
    card:SetScript("OnMouseWheel", function(_, delta)
        local value = math.max(0, math.min(math.max(0, #ns.modules - shown), offset - delta * 2))
        if value ~= offset then
            offset = value
            bar:SetValue(value)
            Draw()
        end
    end)
    frame.list, frame.listBar, frame.generalRow, frame.rows = card, bar, general, rows
end

-- Pages ------------------------------------------------------------------------

-- The page of entry `key`: a scrolling column right of the list, hidden
-- while another entry is selected, with `title`, `description` and with
-- `module` its switch; `fill(content, width)` adds its settings cards,
-- `width` wide, and returns them, a list (FitPage stacks them under the
-- description). Its size is FitPage's.
local function Page(key, title, description, module, fill)
    local page = CreateFrame("Frame", nil, frame)
    page:SetPoint("TOPLEFT", PAGE_X, -TOP)
    local scroll = Kit.Scroll(page, 48)
    scroll:SetPoint("TOPLEFT")
    page.scroll = scroll
    local content = scroll.content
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
    page.help = Kit.Text(content, "GameFontHighlightSmall", Kit.C_MUTED)
    page.help:SetPoint("TOPLEFT", TEXT_X, -28)
    page.help:SetJustifyH("LEFT")
    page.help:SetText(description)
    page.cards = fill(content, Column(frame:GetWidth()))
    page:Hide()
    pages[key] = page
end

-- Lays `page` out `column` wide (and its scroll bar) and `height` tall: its
-- description wrapped at that width, its cards that wide under it, GAP
-- apart, and its scrolling range fitted to them. That GetStringHeight
-- answers for the new width at once, in the same frame, is not tested in
-- game (step 46 of docs/checking.md).
local function FitPage(page, column, height)
    page:SetSize(column + BAR, height)
    page.scroll:SetSize(column, height)
    page.scroll.content:SetWidth(column)
    page.help:SetWidth(column - 2 * TEXT_X)
    local y = 28 + math.max(12, page.help:GetStringHeight() or 12) + 14
    for index, card in ipairs(page.cards) do
        card:SetCardWidth(column)
        card:ClearAllPoints()
        card:SetPoint("TOPLEFT", 0, -y)
        y = y + card:GetHeight() + (index < #page.cards and GAP or 0)
    end
    page.scroll:Fit(y)
end

-- Lays the list and the pages out for a window `width` by `height`: the
-- list's card and every page as tall as it allows, every page (hidden ones
-- too, so a page first shown later is laid out) as wide as Column, as many
-- module rows as fit (a row is made the first time it is needed, the others
-- hidden), the list's bar sized to them with its range, and the selected
-- module kept in view. Cheap enough for every frame of a drag: nothing is
-- built again but a row not made yet, and only the list is drawn again.
local function Layout(width, height)
    if width == laidWidth and height == laidHeight then
        return
    end
    laidWidth, laidHeight = width, height
    local listHeight = ListHeight(height)
    frame.list:SetHeight(listHeight)
    shown = math.max(0, math.floor((listHeight - INSET - FIRST) / ROW_H))
    local count = math.min(shown, #ns.modules)
    for index = 1, math.max(count, #made) do
        if index <= count then
            made[index] = made[index] or Row(frame.list, FIRST + (index - 1) * ROW_H, true)
            rows[index] = made[index]
        else
            rows[index] = nil
            made[index]:Hide()
        end
    end
    local range, at = math.max(0, #ns.modules - shown), offset
    for index, module in ipairs(ns.modules) do
        if module.key == Selected() then
            at = math.max(index - shown, math.min(at, index - 1))
        end
    end
    local wanted = math.max(0, math.min(range, at))
    local bar = frame.listBar
    bar:SetHeight(math.max(1, shown * ROW_H))
    bar:SetMinMaxValues(0, range) -- (may move the bar, and its callback the offset: set again below)
    bar:SetShown(range > 0)
    offset = wanted
    bar:SetValue(wanted)
    for _, page in pairs(pages) do
        FitPage(page, Column(width), listHeight - GRIP)
    end
    DrawList()
end

local function Build()
    -- Its height between MIN_HEIGHT and MAX_HEIGHT, from the screen or the
    -- player's drag, its width from WIDTH up from the drag (the kit's,
    -- which keeps it within the screen): at WIDTH a label beside a 190-wide
    -- control has some 200 pixels, and narrower is not tried.
    frame = Kit.Shell("TiboQoLFrame", { width = WIDTH, height = HEIGHT, title = L["Quality of life"], icon = ns.ICON,
        resize = { minWidth = WIDTH, maxWidth = MAX_WIDTH, minHeight = MIN_HEIGHT, maxHeight = MAX_HEIGHT,
            auto = "height", onResize = function(_, width, height) Layout(width, height) end } })
    Kit.Tour(frame, function() return ns.TourSteps(frame) end)
    frame.pages = pages
    local options = { redraws = redraws, onChanged = Redraw }
    BuildList()
    Page(GENERAL, L["General"], GENERAL_HELP, nil, function(content, width)
        local _, settings = Kit.SettingsCard(content, 0, 0, width, L["Settings"], {
            { L["Minimap button"], L["A button on the minimap's edge that opens this window. Drag it to move it."],
                function() return "", ns.MinimapState().shown and true or false end,
                function()
                    local state = ns.MinimapState()
                    state.shown = not state.shown
                    ns.UpdateMinimapButton()
                end },
        }, options)
        return { settings, select(2, Kit.LookCard(content, 0, 0, width, options)) }
    end)
    for _, module in ipairs(ns.modules) do
        Page(module.key, module.title, module.description, module, function(content, width)
            local list = module.Rows and module.Rows(ns.Settings(module.key))
            if not (list and #list > 0) then
                return {}
            end
            return { select(2, Kit.SettingsCard(content, 0, 0, width, L["Settings"], list, options)) }
        end)
    end
    Layout(frame:GetWidth(), frame:GetHeight())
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

-- /tibo qol opens the window; /tibo qol <word> runs the module whose
-- `command` is that word (Core.lua), or says it is off and shows its page.
local words = {}
for _, module in ipairs(ns.modules) do
    if module.command then
        words[#words + 1] = module.command
    end
end
Kit.AddCommand("qol", #words > 0 and "[" .. table.concat(words, "|") .. "]" or "", L["Opens TiboQoL's settings"],
    function(rest)
        local word = (rest or ""):lower()
        for _, module in ipairs(ns.modules) do
            if word ~= "" and module.command == word and module.Command then
                if ns.loaded and Enabled(module) then
                    module.Command()
                    return
                end
                print(L["TiboQoL: %s is off; turn it on on its page."]:format(module.title))
                if ns.loaded then
                    ns.Store().selected = module.key
                end
                break
            end
        end
        Open()
    end)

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
