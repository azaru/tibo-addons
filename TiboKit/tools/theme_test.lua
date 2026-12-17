-- Offline test of TiboKit's themes (Theme.lua), not part of the addon:
-- Kit.SetTheme writes into the palette's own tables and puts dark back
-- exactly, refuses a name it does not know, keeps the choice in TiboKitDB
-- once the game has read it, and the saved one is put on at the first
-- ADDON_LOADED; every widget of the kit is built and drawn in the classic
-- theme, of the game's art by path alone, and keeps what it was built of
-- when the theme changes; /tibo theme; the player's choice of a theme
-- (Kit.ChooseTheme) asking to reload in the game's dialog, against
-- stand-ins for it and ReloadUI, the chat saying so without them or in
-- combat, where no reload is offered. The
-- pieces every window shares, in both themes: the header's title and tabs
-- (Kit.PlaceTabs), the status bar's two lines and dot, a settings label
-- kept clear of its controls,
-- the text window (Kit.TextWindow), the grip of a resizable window (the
-- game's grabber in classic, dots of colour in dark), a folding filter
-- card's two toggles
-- (Kit.FiltersButton's dot and Kit.MoreButton's count, shown and hidden),
-- the minimap button's tip, the page in
-- the game's options (Kit.OptionsPage) and the look card (Kit.LookCard)
-- setting the window size and the theme. Last, the kit's French and German
-- (Locale.lua): the Spanish keys, each with its key's placeholders, and the
-- look card, minimap tip and a resizable window's grip on a frFR and a
-- deDE client. Loads the kit
-- against TiboRoleBind's game mock (the top of TiboRoleBind/tools/preview.lua,
-- up to where it loads the addons). Shows nothing of the look: that needs the
-- game.
-- Usage (from the TiboKit folder, needs LuaJIT or Lua 5.1):
--   luajit tools/theme_test.lua
-- License: GPL-3.0-or-later.

local function Read(path)
    local file = io.open(path)
    if not file then
        return nil
    end
    local text = file:read("*a")
    file:close()
    return text
end

local preview = assert(Read("../TiboRoleBind/tools/preview.lua"), "run from the TiboKit folder")
local cut = assert(preview:find("\n-- TiboKit first", 1, true), "mock marker not found in preview.lua")
arg = { [0] = "preview" } -- (the mock reads its options from `arg`; defaults)
assert(loadstring(preview:sub(1, cut), "=mock"))()

local failures, checks = 0, 0
local function Check(ok, what)
    checks = checks + 1
    if not ok then
        failures = failures + 1
        io.write("FAIL: ", what, "\n")
    end
end

-- Frames made, to send events to and run every script of; what is printed.
local made = {}
local MockCreateFrame = CreateFrame
function CreateFrame(kind, ...)
    local frame = MockCreateFrame(kind, ...)
    made[#made + 1] = frame
    return frame
end
local function Fire(event, ...)
    for _, frame in ipairs(made) do
        if frame._scripts.OnEvent then
            frame._scripts.OnEvent(frame, event, ...)
        end
    end
end
local printed = {}
print = function(text) printed[#printed + 1] = tostring(text) end
IsShiftKeyDown = function() return false end

-- Loads the kit afresh, as the game does, with `saved` as TiboKitDB; with
-- `event`, the game then reads TiboKitDB (ADDON_LOADED).
local function LoadKit(saved, event)
    TiboKitDB = nil
    local ns = {} -- (the kit's private table, one for all its files as in the game)
    for line in io.lines("TiboKit.toc") do
        if line:match("%.lua$") then
            assert(loadfile(line))("TiboKit", ns)
        end
    end
    TiboKitDB = saved
    if event then
        Fire("ADDON_LOADED", "TiboKit")
    end
    return TiboKit
end

-- The palette's values by name, copied.
local function Values(Kit)
    local values = {}
    for name, color in pairs(Kit) do
        if type(name) == "string" and name:find("^C_") then
            values[name] = { color[1], color[2], color[3] }
        end
    end
    return values
end
local function Same(a, b)
    return a[1] == b[1] and a[2] == b[2] and a[3] == b[3]
end

-- Setting a theme -------------------------------------------------------------

local Kit = LoadKit(nil)
local dark, tables = Values(Kit), {}
for name in pairs(dark) do
    tables[name] = Kit[name]
end
Check(Kit.Theme() == "dark", "dark by default")
Check(Kit.SetTheme("classic") == true and Kit.Theme() == "classic", "classic is set")
local moved, kept = 0, true
for name, values in pairs(dark) do
    kept = kept and Kit[name] == tables[name]
    moved = moved + (Same(Kit[name], values) and 0 or 1)
end
Check(kept, "the palette's tables are the same tables, written in place")
Check(moved == 12 and Same(Kit.C_GOLD, { 1, 0.820, 0 }), "classic changes the twelve surface, edge and gold colours")
for _, name in ipairs({ "C_TEXT", "C_MUTED", "C_FAINT", "C_INK", "C_BOUND", "C_EMPTY", "C_DANGER_BG", "C_DIFF",
    "C_WHITE", "C_BLACK" }) do
    Check(Same(Kit[name], dark[name]), name .. " is the same in classic")
end
Check(TiboKitDB == nil, "before the game reads TiboKitDB, no TiboKitDB is made")
Check(Kit.SetTheme("dark") == true and Kit.Theme() == "dark", "dark is set back")
local exact = true
for name, values in pairs(dark) do
    exact = exact and Same(Kit[name], values) and Kit[name] == tables[name]
end
Check(exact, "dark is put back exactly, in the same tables")
for _, name in ipairs({ "blue", "Classic", "", false, 1, {} }) do
    Check(Kit.SetTheme(name) == false and Kit.Theme() == "dark" and Same(Kit.C_GOLD, dark.C_GOLD),
        "refused, nothing changed: " .. tostring(name))
end
Check(Kit.SetTheme() == false, "refused: no name")

-- The saved theme -------------------------------------------------------------

Kit = LoadKit({ theme = "classic" }, true)
Check(Kit.Theme() == "classic" and Same(Kit.C_GOLD, { 1, 0.820, 0 }), "saved classic: on at ADDON_LOADED")
TiboKitDB.theme = "dark"
Fire("ADDON_LOADED", "TiboKitLater")
Check(Kit.Theme() == "classic", "only the first ADDON_LOADED puts the saved theme on")
Check(Kit.SetTheme("dark") and TiboKitDB.theme == nil, "dark is saved as none")
Check(Kit.SetTheme("classic") and TiboKitDB.theme == "classic", "classic is saved")
Kit = LoadKit({ theme = "purple" }, true)
Check(Kit.Theme() == "dark" and Same(Kit.C_GOLD, dark.C_GOLD), "a saved name the kit doesn't know reads as dark")
Kit = LoadKit(nil, true)
Check(Kit.Theme() == "dark" and TiboKitDB == nil, "none saved: dark, and no TiboKitDB made")
Check(Kit.SetTheme("classic") and type(TiboKitDB) == "table" and TiboKitDB.theme == "classic",
    "after ADDON_LOADED, TiboKitDB is made to keep the theme")
Kit.SetTheme("dark")

-- /tibo theme -----------------------------------------------------------------

local count = #printed
SlashCmdList.TIBO("theme")
Check(printed[count + 1] == "TiboKit: Tibo windows are drawn in the dark theme", "/tibo theme says the theme")
SlashCmdList.TIBO("theme CLASSIC")
Check(Kit.Theme() == "classic" and TiboKitDB.theme == "classic" and printed[count + 2]
    == "TiboKit: Tibo windows are drawn in the classic theme; a window opened before changes after /reload",
    "/tibo theme classic sets it and says when it shows")
SlashCmdList.TIBO("theme blue")
Check(Kit.Theme() == "classic" and printed[count + 3]:find("/tibo theme dark or /tibo theme classic", 1, true),
    "/tibo theme blue is refused")
SlashCmdList.TIBO("theme dark")
Check(Kit.Theme() == "dark" and TiboKitDB.theme == nil, "/tibo theme dark")

-- The dialog after a theme change --------------------------------------------

-- Stand-ins for the game's dialogs and ReloadUI: the dialog showing (nil
-- when none), how often each was shown, and the reloads.
local showing, shows, reloads = nil, 0, 0
local function Stand()
    StaticPopupDialogs = {}
    StaticPopup_Show = function(which)
        showing, shows = which, shows + 1
        return {}
    end
    StaticPopup_Hide = function(which)
        if showing == which then
            showing = nil
        end
    end
    ReloadUI = function() reloads = reloads + 1 end
end
-- Its buttons, as the game runs them: "Reload now" (OnAccept), "Later"
-- (OnCancel) and Esc, each closing it.
local function Press(button)
    local dialog = StaticPopupDialogs[showing]
    showing = nil
    if button == "accept" and dialog.OnAccept then
        dialog.OnAccept()
    elseif button == "later" and dialog.OnCancel then
        dialog.OnCancel()
    end
end

Stand()
Kit = LoadKit(nil, true)
count = #printed
Check(Kit.BuiltTheme() == "dark" and Kit.ChooseTheme("classic") == true and showing == "TIBOKIT_THEME_RELOAD"
    and shows == 1 and #printed == count, "a change of theme asks to reload, and says nothing in chat")
local dialog = StaticPopupDialogs.TIBOKIT_THEME_RELOAD
Check(dialog and dialog.text == "Tibo windows show the new theme after the interface reloads."
    and dialog.button1 == "Reload now" and dialog.button2 == "Later" and dialog.timeout == 0
    and dialog.whileDead == true and dialog.hideOnEscape == true and dialog.preferredIndex == 3,
    "the dialog: its text, buttons, no timeout, Esc, the third popup")
Kit.ChooseTheme("classic")
Check(shows == 1 and showing, "the same theme again asks nothing, and the dialog stays")
Press("later")
Check(Kit.Theme() == "classic" and TiboKitDB.theme == "classic" and reloads == 0 and not showing,
    "Later closes it: the theme stays saved, nothing reloads")
Kit.ChooseTheme("dark")
Check(Kit.Theme() == "dark" and shows == 1, "back to the theme the windows are built in: nothing asked")
Kit.ChooseTheme("classic")
Check(shows == 2 and showing, "away from it again: asked again")
Kit.ChooseTheme("dark")
Check(not showing and shows == 2, "back to the built theme while it shows: the dialog goes")
Kit.ChooseTheme("classic")
Press("accept")
Check(reloads == 1 and Kit.Theme() == "classic" and TiboKitDB.theme == "classic", "Reload now reloads, once")
Kit.ChooseTheme("dark")
SlashCmdList.TIBO("theme classic")
Check(shows == 4 and showing and printed[#printed] == "TiboKit: Tibo windows are drawn in the classic theme",
    "/tibo theme classic asks, and the chat says the theme without /reload")
count = #printed
SlashCmdList.TIBO("theme")
Check(shows == 4 and #printed == count + 1 and printed[#printed] == "TiboKit: Tibo windows are drawn in the classic theme",
    "/tibo theme alone asks nothing")
SlashCmdList.TIBO("theme classic")
Check(shows == 4 and #printed == count + 2, "/tibo theme with the theme in use asks nothing")
Press("later")

-- A look card's button asks as /tibo theme does; the lit one asks nothing.
Kit.ChooseTheme("dark")
local card = {}
Kit.LookCard(UIParent, 0, 0, 300, { redraws = {}, onTip = function() end, onChanged = function() end })
for _, widget in ipairs(PREVIEW_MOCK.all) do
    if widget._kind == "FontString" and (widget._text == "dark" or widget._text == "classic") then
        card[widget._text] = widget._parent
    end
end
card.dark._scripts.OnClick(card.dark)
Check(shows == 4 and Kit.Theme() == "dark", "the look card's lit button asks nothing")
card.classic._scripts.OnClick(card.classic)
Check(shows == 5 and showing and Kit.Theme() == "classic", "the look card's other button asks")
Press("later")

-- Without the game's dialog, without ReloadUI, or in combat (no reload
-- offered there): the chat says it.
local outOfCombat = InCombatLockdown
for _, case in ipairs({ "without StaticPopup_Show", "without ReloadUI", "in combat" }) do
    Kit.ChooseTheme("dark")
    if case == "in combat" then
        InCombatLockdown = function() return true end
    else
        _G[case:match("%S+$")] = nil
    end
    count = #printed
    Check(Kit.ChooseTheme("classic") and shows == 5 and not showing and #printed == count + 1 and printed[count + 1]
        == "TiboKit: Tibo windows are drawn in the classic theme; a window opened before changes after /reload",
        case .. ": no dialog, the chat says a window changes after /reload")
    SlashCmdList.TIBO("theme dark")
    SlashCmdList.TIBO("theme classic")
    Check(#printed == count + 3 and printed[count + 3] == printed[count + 1], case .. ": /tibo theme says it once")
    InCombatLockdown = outOfCombat
    Stand()
end
StaticPopupDialogs, StaticPopup_Show, StaticPopup_Hide, ReloadUI = nil, nil, nil, nil
Kit.SetTheme("dark")

-- Before the game reads TiboKitDB the choice is not kept: no reload offered.
Stand()
Kit = LoadKit(nil)
Check(Kit.ChooseTheme("classic") and shows == 5 and Kit.BuiltTheme() == "classic",
    "before TiboKitDB is read, nothing asks")
StaticPopupDialogs, StaticPopup_Show, StaticPopup_Hide, ReloadUI = nil, nil, nil, nil
Kit = LoadKit(nil, true)

-- The pieces every window shares, built and drawn in a theme ------------------

local ICON = "Interface\\Icons\\INV_Misc_QuestionMark"
-- The font strings made since `from` (an index in the mock's list) whose text
-- is `text`.
local function TextsSince(from, text)
    local found = {}
    for index = from, #PREVIEW_MOCK.all do
        local widget = PREVIEW_MOCK.all[index]
        if widget._kind == "FontString" and widget._text == text then
            found[#found + 1] = widget
        end
    end
    return found
end
local function Point(region, index)
    return region._points[index or 1] or {}
end

local function Shared(theme)
    local is = " (" .. theme .. ")"

    local window = Kit.Shell("TiboKitShared" .. theme, { width = 700, height = 400, title = "Shared", icon = ICON,
        status = "tall" })

    -- The status bar: a wrapping line at most two lines long, the dot by its
    -- first; a one-line bar as it was.
    local line, dot = window.statusLine, window.statusDot
    Check(line._maxLines == 2 and line._nowrap == false, "a wrapping status line stops at two lines" .. is)
    Check(#dot._points == 1 and Point(dot).point == "TOPLEFT" and Point(dot).rel == line
        and Point(dot).relPoint == "TOPLEFT" and Point(dot).x == -12 and Point(dot).y == -5,
        "its dot sits by the line's first line" .. is)
    local plain = Kit.Shell("TiboKitSharedPlain" .. theme, { width = 400, height = 300, title = "Plain", icon = ICON,
        status = true })
    Check(Point(plain.statusDot).point == "BOTTOMLEFT" and Point(plain.statusDot).x == 20
        and Point(plain.statusDot).y == 12 and plain.statusLine._maxLines == nil, "a one-line status bar as it was" .. is)

    -- A settings card: each label ends 8 before the leftmost control of its
    -- row, cut with "...", and its row still shows it whole on hover.
    local from = #PREVIEW_MOCK.all + 1
    local long = " with a label long enough to run under its control"
    Kit.SettingsCard(window, 0, 0, 400, "Card", {
        { "Switch" .. long, "help", function() return "On", true, false end, function() end },
        { "Action" .. long, "help", function() return "Do", true end, function() end, action = true },
        { "Toggles" .. long, "help", toggles = { { function() return "A", true end, function() end } } },
        { "List" .. long, "help", choices = { function() return { { 1, "One" } } end, function() end,
            function() return "One" end } },
        { "Slider" .. long, "help", slider = { 0, 10, 1, "%d", function() return 3 end, function() end } },
        { "Boxes" .. long, "help", boxes = { { function() return "1" end, function() end } },
            swatches = { { "Colour", function() return 1, 1, 1 end, function() end } } },
    }, { redraws = {}, onTip = function() end, onChanged = function() end, swatchHelp = "help" })
    -- { label, distance from the row's right edge to the leftmost control }
    local EDGES = { { "Action", 198 }, { "Toggles", 52 }, { "List", 198 }, { "Slider", 198 }, { "Boxes", 88 } }
    for _, case in ipairs(EDGES) do
        local label = TextsSince(from, case[1] .. long)[1]
        local right = label and Point(label, 2)
        Check(label and label._justify == "LEFT" and label._nowrap == true and right.point == "RIGHT"
            and right.rel == label._parent and right.relPoint == "RIGHT" and right.x == -(case[2] + 8)
            and label._parent.tipTitle == case[1] .. long,
            "a settings label ends 8 before its row's leftmost control: " .. case[1] .. is)
    end
    local label = TextsSince(from, "Switch" .. long)[1]
    local right = label and Point(label, 2)
    Check(label and label._nowrap == true and right.point == "RIGHT" and right.rel and right.rel._kind == "FontString"
        and right.relPoint == "LEFT" and right.x == -8, "a switch's label ends 8 before the switch's state" .. is)

    -- The grip of a resizable window: the game's grabber in classic, pressed
    -- while held; six dots in dark, gold under the mouse.
    local sized = Kit.Shell("TiboKitSharedSized" .. theme, { width = 400, height = 300, title = "Sized", icon = ICON,
        status = true, resize = { maxWidth = 800, maxHeight = 600 } })
    local grip = sized.grip
    Check(grip and grip.tipTitle == "Drag: resize" and grip.tipText == "Double-click: automatic size"
        and Point(grip).point == "BOTTOMRIGHT" and grip._level and grip._level > 1,
        "a resizable window has its grip in the corner, over the content, with its tip" .. is)
    local art = {}
    for _, widget in ipairs(PREVIEW_MOCK.all) do
        if widget._kind == "Texture" and widget._parent == grip then
            art[#art + 1] = widget
        end
    end
    local GRABBER = "Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-"
    if theme == "classic" then
        local light = false
        for _, texture in ipairs(art) do
            light = light or texture._tex == GRABBER .. "Highlight" and texture._highlight == true
        end
        Check(grip.look == "grip" and grip.art._tex == GRABBER .. "Up" and light and #art == 2,
            "the grip is the game's grabber, lit under the mouse" .. is)
        sized.GetLeft, sized.GetTop = function() return 100 end, function() return 500 end
        grip._scripts.OnMouseDown(grip, "LeftButton")
        Check(grip.art._tex == GRABBER .. "Down", "held, the grabber is pressed" .. is)
        grip._scripts.OnMouseUp(grip, "LeftButton")
        Check(grip.art._tex == GRABBER .. "Up", "let go, it is up again" .. is)
    else
        local function Painted(color)
            local all = #art == 6 and #grip.dots == 6
            for _, dot in ipairs(art) do
                all = all and dot._tex == nil and dot._c and dot._c[1] == color[1] and dot._c[2] == color[2]
                    and dot._c[3] == color[3]
            end
            return all
        end
        Check(grip.look == nil and Painted(Kit.C_MUTED), "the grip is six grey dots of colour" .. is)
        grip._scripts.OnEnter(grip)
        Check(Painted(Kit.C_GOLD), "gold under the mouse" .. is)
        grip._scripts.OnLeave(grip)
        Check(Painted(Kit.C_MUTED), "grey again when the mouse leaves" .. is)
    end

    -- The header: its title one line, from the left; tabs laid out after it.
    Check(window.title._justify == "LEFT" and window.title._nowrap == true, "the title: one line, from the left" .. is)
    local tabs = {}
    for index, text in ipairs({ "One", "Two", "Three" }) do
        tabs[index] = Kit.Tab(window, text, 0, Kit.HEADER, function() end)
    end
    tabs[2]:Hide()
    tabs[3].on = true
    Kit.PlaceTabs(window, tabs)
    -- (TiboRoleBind's and TiboCraftProfit's own formula)
    local x = 46 + 10 + window.title:GetStringWidth() + 28
    Check(#tabs[1]._points == 1 and Point(tabs[1]).point == "TOPLEFT" and Point(tabs[1]).x == x
        and Point(tabs[1]).y == -2 and Point(tabs[3]).x == x + tabs[1]._w + 2,
        "Kit.PlaceTabs: the shown tabs after the title, 2 apart" .. is)
    Check(tabs[3].text._tc[1] == Kit.C_GOLD[1] and tabs[1].text._tc[1] == Kit.C_MUTED[1],
        "Kit.PlaceTabs paints the tabs, the open one gold" .. is)

    -- A window of text to copy.
    local text = Kit.TextWindow("TiboKitSharedText" .. theme, { title = "Text", icon = ICON })
    Check(not text:IsShown() and text.edit._multiLine == true and (theme ~= "classic" or text.look == "dialog"),
        "Kit.TextWindow: a kit window with a multi-line edit box" .. is)
    text:ShowText("one\ntwo", "Copy this", "Press Ctrl+C")
    Check(text:IsShown() and text.title._text == "Copy this" and text.help._text == "Press Ctrl+C"
        and text.edit:GetText() == "one\ntwo", "ShowText shows the title, the help and the text" .. is)
    text.edit:SetText("typed over")
    text.edit._scripts.OnTextChanged(text.edit, true)
    Check(text.edit:GetText() == "one\ntwo", "what is typed into it gives way to the text" .. is)
    text:ShowText("three")
    Check(text.title._text == "Copy this" and text.edit:GetText() == "three", "ShowText refreshes the text alone" .. is)
    text.edit._scripts.OnEscapePressed(text.edit)
    Check(not text:IsShown(), "Escape in its text closes it" .. is)

    -- The minimap button's tip: the creator's title and lines, and the kit's
    -- line for dragging; a function as before still fills it.
    Minimap = Minimap or CreateFrame("Frame", "Minimap", UIParent)
    local tip = {}
    GameTooltip.AddLine = function(_, line, r, g, b) tip[#tip + 1] = { line, r, g, b } end
    local button = Kit.MinimapButton("TiboKitSharedMinimap" .. theme, ICON, { shown = true }, function() end,
        { "Title", "Click: open", "Right-click: settings" })
    button._scripts.OnEnter(button)
    local function Is(entry, line, color)
        return entry and entry[1] == line and entry[2] == color[1] and entry[3] == color[2] and entry[4] == color[3]
    end
    Check(#tip == 4 and Is(tip[1], "Title", Kit.C_GOLD) and Is(tip[2], "Click: open", Kit.C_WHITE)
        and Is(tip[3], "Right-click: settings", Kit.C_WHITE) and Is(tip[4], "Drag: move", Kit.C_MUTED),
        "the minimap tip: a gold title, white lines, a grey line for dragging" .. is)
    local filled
    local old = Kit.MinimapButton("TiboKitSharedMinimapOld" .. theme, ICON, { shown = true }, nil,
        function(tooltip) filled = tooltip end)
    old._scripts.OnEnter(old)
    Check(filled == GameTooltip, "a minimap tip given as a function fills the tooltip as before" .. is)
    GameTooltip.AddLine = nil

    -- A folding filter card's two toggles: Filters gold while the card
    -- shows, its blue dot while a filter is not its default; the button of
    -- the line of rarely used filters gold while the line is open, its label
    -- followed by how many of them are not their default.
    local clicks = 0
    local function Click() clicks = clicks + 1 end
    local filters = Kit.FiltersButton(window, "Filters", Click)
    local more = Kit.MoreButton(window, "More", Click)
    local dot = filters.dot
    Check(filters.text._text == "Filters" and filters._w == filters.text:GetStringWidth() + 20
        and more.text._text == "More" and more._w == more.text:GetStringWidth() + 20
        and filters.state == "normal" and more.state == "normal" and not dot._shown,
        "Kit.FiltersButton and Kit.MoreButton: flat buttons as wide as their labels, no dot" .. is)
    Check(dot._kind == "Texture" and dot._w == 4 and dot._h == 4 and Point(dot).point == "TOPRIGHT"
        and Point(dot).x == -3 and Point(dot).y == -3 and dot._c and dot._c[3] == Kit.C_DIFF[3],
        "the dot: 4 pixels of the palette's blue, 3 in from the top right corner" .. is)
    Check(theme ~= "classic" or (filters.look == "button" and more.look == "button"),
        "both are the panel button in classic" .. is)
    filters:SetOpen(true, 2)
    more:SetOpen(true, 3)
    local count = "More  " .. Kit.Hex(Kit.C_DIFF) .. "3|r"
    Check(filters.state == "active" and dot._shown and more.state == "active" and more.text._text == count
        and more._w == more.text:GetStringWidth() + 20,
        "open and changed: both gold, the dot shows, the count follows More's label" .. is)
    filters:SetOpen(false, 1)
    more:SetOpen(false, 1)
    Check(filters.state == "normal" and dot._shown and more.state == "normal"
        and more.text._text == "More  " .. Kit.Hex(Kit.C_DIFF) .. "1|r",
        "folded or shut: neither gold, the dot and the count still there" .. is)
    filters:SetOpen(true, 0)
    more:SetOpen(true, 0)
    Check(filters.state == "active" and not dot._shown and more.text._text == "More"
        and more._w == more.text:GetStringWidth() + 20, "nothing changed: no dot, no count" .. is)
    filters._scripts.OnClick(filters)
    more._scripts.OnClick(more)
    Check(clicks == 2, "a click on either runs its creator's function" .. is)
    local chevron = CreateFrame("Button", nil, window)
    local mark = Kit.ChangedDot(chevron)
    Check(not mark._shown and mark._w == 4 and Point(mark).point == "TOPRIGHT" and mark._parent == chevron,
        "Kit.ChangedDot: the same dot, hidden, on any frame" .. is)

    -- A page in the game's options that opens the addon's own settings.
    local registered, added, closed, opened = nil, nil, nil, 0
    Settings = { RegisterCanvasLayoutCategory = function(frame, name) return { frame = frame, name = name } end,
        RegisterAddOnCategory = function(category) registered = category end }
    SettingsPanel = CreateFrame("Frame", nil, UIParent)
    HideUIPanel = function(frame)
        closed = frame
        frame:Hide()
    end
    local page = Kit.OptionsPage("TiboKitTest", "Its settings open beside its own window.", "Open the settings",
        function() opened = opened + 1 end)
    Check(page.name == "TiboKitTest" and registered and registered.frame == page and registered.name == "TiboKitTest",
        "an options page: in the game's options, with the Settings API" .. is)
    Check(page.button.text._text == "Open the settings" and page.button._w >= page.button.text:GetStringWidth() + 20
        and (theme ~= "classic" or page.button.look == "button"), "its button fits its label" .. is)
    page.button._scripts.OnClick(page.button)
    Check(closed == SettingsPanel and not SettingsPanel._shown and opened == 1,
        "its button closes the game's options, then opens the addon's settings" .. is)
    Settings, SettingsPanel, HideUIPanel = nil, nil, nil
    InterfaceOptions_AddCategory = function(frame) added = frame end
    local older = Kit.OptionsPage("TiboKitTest", "Text", "Open", function() end)
    Check(added == older and older.name == "TiboKitTest", "without the Settings API: InterfaceOptions_AddCategory" .. is)
    InterfaceOptions_AddCategory = nil
    local ok = pcall(Kit.OptionsPage, "TiboKitTest", "Text", "Open", function() end)
    Check(ok, "with neither, an options page is made and not listed, without an error" .. is)

    -- The look card: every window's size, typed in percent, and the theme,
    -- two buttons; the window redraws its cards after each change, as here.
    local redraws, changed = {}, 0
    from = #PREVIEW_MOCK.all + 1
    local height = Kit.LookCard(window, 0, 0, 300, { redraws = redraws, onTip = function() end,
        onChanged = function()
            changed = changed + 1
            for _, redraw in ipairs(redraws) do
                redraw()
            end
        end })
    for _, redraw in ipairs(redraws) do
        redraw()
    end
    local size
    for index = from, #PREVIEW_MOCK.all do
        size = PREVIEW_MOCK.all[index]._kind == "EditBox" and PREVIEW_MOCK.all[index] or size
    end
    local buttons = { dark = TextsSince(from, "dark")[1], classic = TextsSince(from, "classic")[1] }
    buttons.dark, buttons.classic = buttons.dark and buttons.dark._parent, buttons.classic and buttons.classic._parent
    Check(height == 42 + 2 * 32 + 6 and #TextsSince(from, "Look") == 1 and #TextsSince(from, "Window size, %") == 1
        and #TextsSince(from, "Theme") == 1 and size and size:GetText() == "100" and buttons.dark and buttons.classic,
        "Kit.LookCard: a card of the window size and the theme" .. is)
    if size and buttons.dark and buttons.classic then
        size:SetText("120")
        size:Commit()
        Check(Kit.WindowScale() == 1.2 and size:GetText() == "120" and changed == 1,
            "the size typed in it is every Tibo window's" .. is)
        local other = theme == "dark" and "classic" or "dark"
        Check(buttons[theme].state == "active" and buttons[other].state == "normal",
            "the theme in use is the gold one of its two buttons" .. is)
        buttons[other]._scripts.OnClick(buttons[other])
        Check(Kit.Theme() == other and buttons[other].state == "active" and buttons[theme].state == "normal"
            and changed == 2, "a click on the other button sets the theme" .. is)
        Check(buttons.dark.tipText:find("reload the interface", 1, true), "the theme's tip says a reload is offered" .. is)
    end
    Kit.SetTheme(theme)
    Kit.SetWindowScale(100)

    -- A folding card: its title folds it to the title, the addon keeping
    -- whether it is open.
    local open, foldRedraws = false, {}
    local full, card = Kit.LookCard(window, 0, 0, 300, { redraws = foldRedraws, onTip = function() end,
        onChanged = function() end, fold = { open = function() return open end, toggle = function() open = not open end } })
    local function Redraw() for _, redraw in ipairs(foldRedraws) do redraw() end end
    Redraw()
    local folded = card:GetHeight()
    local head
    for _, child in ipairs(PREVIEW_MOCK.all) do
        if child._parent == card and child._kind == "Button" then head = child end
    end
    if head then head._scripts.OnClick(head) end
    Redraw()
    Check(folded < full and open and card:GetHeight() == full,
        "a folding settings card shows only its title folded, and opens on a click on it" .. is)
end

local built, err = pcall(Shared, "dark")
Check(built, "the shared pieces are built in dark: " .. tostring(err))

-- A widget keeps what it was built of -----------------------------------------

local darkButton = Kit.FlatButton(UIParent, 80, "Dark")
local darkTab = Kit.Tab(UIParent, "Dark", 0, 52, function() end)
Kit.SetTheme("classic")
Kit.PaintButton(darkButton, true)
darkTab.on = true
Kit.PaintTab(darkTab, false)
Check(darkButton.look == nil and darkButton.bg._c ~= nil and darkTab.underline._shown,
    "a widget made in dark is still painted as dark in classic")

-- Every widget in classic -----------------------------------------------------

local first = #made + 1
local function Textures(frame)
    local list = {}
    for _, widget in ipairs(PREVIEW_MOCK.all) do
        if widget._kind == "Texture" and widget._parent == frame then
            list[#list + 1] = widget
        end
    end
    return list
end
local function Paths(frame)
    local paths = {}
    for _, texture in ipairs(Textures(frame)) do
        if texture._tex then
            paths[#paths + 1] = texture._tex
        end
    end
    return table.concat(paths, " ")
end

local shell = Kit.Shell("TiboKitThemeTest", { width = 800, height = 500, title = "Test",
    icon = "Interface\\Icons\\INV_Misc_QuestionMark", status = true })
Check(shell.look == "dialog" and #shell.border == 8 and shell.bg._c ~= nil, "a window: the dialog frame over a fill")
Check(Paths(shell):find("UI-DialogBox-Border", 1, true) and Paths(shell):find("UI-TooltipDivider", 1, true),
    "a window: the dialog border, and dividers for the header's and status bar's rules")
Check(shell.close.look == "close" and Paths(shell.close):find("UI-Panel-MinimizeButton-Up", 1, true),
    "the close button is the game's")
shell:Show()
shell.close._scripts.OnClick(shell.close, "LeftButton")
Check(not shell:IsShown(), "the classic close button hides the window")
local panel = Kit.SidePanel(shell, 300, "Panel", "Interface\\Icons\\INV_Misc_QuestionMark", 52)
Check(panel.look == "dialog", "a side panel: the dialog frame")
panel:Dock()

local tab = Kit.Tab(shell, "Tab", 200, Kit.HEADER, function() end)
tab.on = true
Kit.PaintTab(tab, false)
Check(tab.look == "tab" and not tab.face[1]._shown and tab.faceOn[2]._shown and tab.underline == nil,
    "the open tab shows the game's open tab")
tab.on = false
Kit.PaintTab(tab, true)
Check(tab.face[3]._shown and not tab.faceOn[1]._shown, "a closed tab shows the closed one")

local button = Kit.FlatButton(shell, 100, "Go")
Check(button.look == "button" and button.face[2]._tex:find("UI-Panel-Button-Up", 1, true), "a button: the panel button")
button._scripts.OnMouseDown(button)
Check(button.face[1]._tex:find("UI-Panel-Button-Down", 1, true), "held down: the pressed button")
button._scripts.OnMouseUp(button)
Check(button.face[1]._tex:find("UI-Panel-Button-Up", 1, true), "let go: the button again")
Kit.SetState(button, "disabled")
Check(button.face[3]._tex:find("UI-Panel-Button-Disabled", 1, true), "disabled: the greyed button")
Kit.SetState(button, "active")
Check(button.face[1]._tex:find("UI-Panel-Button-Down", 1, true) and button.text._tc[1] == Kit.C_GOLD[1],
    "active: pressed, gold text")
button.state, button.kind = "normal", "primary"
Kit.PaintButton(button, false)
Check(button.lit._shown and button.text._tc[3] == Kit.C_GOLD[3], "primary: lit, gold text")
button.kind = "danger"
Kit.PaintButton(button, true)
Check(not button.lit._shown and button.face[1]._vc[1] == 0.5 and button.text._tc[1] == Kit.C_EMPTY[1],
    "danger under the mouse: darkened, red text")

local picked
local list = Kit.Dropdown(shell, 150, function() return { { 1, "One", true }, { 2, "Two" } } end,
    function(value) picked = value end)
Check(list.look == "dropdown" and list.arrow._tex:find("ScrollDown", 1, true), "a drop-down: the game's frame and arrow")
Kit.SetState(list, "disabled")
Check(list.arrow._tex:find("Disabled", 1, true), "a disabled drop-down greys its arrow")
Kit.SetState(list, "normal")
list._scripts.OnClick(list)
local menu
for _, frame in ipairs(made) do
    menu = frame._strata == "FULLSCREEN_DIALOG" and frame or menu
end
Check(menu and menu.look == "tooltip" and menu.rows[1].hover._tex:find("UI-QuestTitleHighlight", 1, true),
    "the open list: the tooltip's border, rows lit as the quest log's")
menu.rows[2]._scripts.OnClick(menu.rows[2])
Check(picked == 2 and not menu._shown, "a row of the list picks and closes it")
picked = nil
Check(pcall(menu.rows[1]._scripts.OnClick, menu.rows[1]) and picked == nil,
    "a row clicked with the list closed picks nothing")

local switch = Kit.Switch(shell, function() end)
switch:SetOn(true)
Check(switch.look == "check" and switch.knob._shown and switch.knob._tex:find("UI-CheckBox-Check", 1, true),
    "a switch is the game's check box, marked when on")
switch:SetOn(false, true)
Check(not switch.knob._shown and switch.box._grey == true, "off and disabled: no mark, grey")

local slider = Kit.FlatSlider(shell, 200, 0, 10, 1, "%d", function() end)
slider:SetShownValue(5)
Check(slider.look == "slider" and Paths(slider):find("UI-SliderBar-Button-Horizontal", 1, true),
    "a slider: the game's bar and knob")

local box = Kit.EditBox(shell, 100, 24)
local tall = Kit.EditBox(shell, 300, 120)
Check(box.look == "input" and tall.look == "tooltip", "edit boxes: the input frame, or the tooltip's for a tall one")
box._scripts.OnEditFocusGained(box)
tall._scripts.OnEditFocusGained(tall)
Check(box.border[1]._vc[3] == Kit.C_GOLD[3] and tall.border[1]._vc[3] == Kit.C_GOLD[3], "focused: a gold border")
box._scripts.OnEditFocusLost(box)
tall._scripts.OnEditFocusLost(tall)
Check(box.border[2]._vc[1] == 1 and tall.border[5]._vc[1] == Kit.C_EDGE_STRONG[1], "the focus gone: as it was")

local check = Kit.Check(shell, "Check", function() end)
check:SetOn(true, true)
Check(check.look == "check" and check.mark._shown and check.art._grey == true, "a check box: the game's, grey disabled")
local radio = Kit.Radio(shell, 200, "Radio", function() end)
radio:SetOn(true)
Check(radio.look == "radio" and radio.dot._shown and radio.dot._tex:find("UI-RadioButton", 1, true),
    "a radio button: the game's")
local row = Kit.ListRow(shell, 200, 20)
row:SetSelected(true)
Check(row.look == "row" and row.tint._tex:find("UI-QuestTitleHighlight", 1, true), "a list row: the quest log's light")
local bar = Kit.ListScrollBar(shell, 200, function() end)
Check(bar._thumb.look == "knob", "a list's scroll bar: the game's knob")
local scroll = Kit.Scroll(shell)
scroll:SetSize(200, 100)
scroll:Fit(500)
local redraws = {}
Kit.SettingsCard(shell, 0, 0, 400, "Card", {
    { "Switch", "help", function() return "On", true, false end, function() end },
    { "Action", "help", function() return "Do", true end, function() end, action = true },
    { "Toggles", "help", toggles = { { function() return "A", true end, function() end } } },
    { "List", "help", choices = { function() return { { 1, "One" } } end, function() end, function() return "One" end } },
    { "Slider", "help", slider = { 0, 10, 1, "%d", function() return 3 end, function() end } },
    { "Boxes", "help", boxes = { { function() return "1" end, function() end } },
        swatches = { { "Colour", function() return 1, 1, 1 end, function() end } } },
}, { redraws = redraws, onTip = function() end, onChanged = function() end, swatchHelp = "help" })
for _, redraw in ipairs(redraws) do
    redraw()
end
local help = Kit.HelpCard(shell, 300, 200, "Idle")
Kit.SetHelp(help, "Title", "Text")
Check(help.look == "tooltip" and Paths(help):find("UI-Tooltip-Border", 1, true), "a card: the tooltip's border")
local chip = Kit.Chip(shell, "Chip", nil, function() end)
chip:SetOn(true)
local stepper = Kit.Stepper(shell, 200, function() end)
stepper:SetLine("Line", true, false)
Kit.ColumnTitle(shell, 100, 20, function() end)
Kit.ValueBox(shell, 52, function() return "1" end, function() end)
built, err = pcall(Shared, "classic")
Check(built, "the shared pieces are built in classic: " .. tostring(err))

-- Every script that draws, of every frame made in classic (clicks are the
-- callers'; the ones that draw are run above).
local DRAWS = { OnEnter = true, OnLeave = true, OnMouseDown = true, OnMouseUp = true, OnShow = true, OnHide = true,
    OnSizeChanged = true, OnEditFocusGained = true, OnEditFocusLost = true, OnValueChanged = true }
local errors = {}
for index = first, #made do
    local frame = made[index]
    for name, script in pairs(frame._scripts) do
        if DRAWS[name] then
            local ok, err = pcall(script, frame, name == "OnValueChanged" and 1 or nil)
            if not ok then
                errors[#errors + 1] = name .. ": " .. tostring(err)
            end
        end
    end
end
Check(#errors == 0, "every drawing script of every classic widget runs: " .. table.concat(errors, "; "))

-- Of the game's art by path alone: every texture set by a path is one of the
-- game's (Interface\...), none the kit's own.
local own = {}
for _, widget in ipairs(PREVIEW_MOCK.all) do
    if widget._kind == "Texture" and type(widget._tex) == "string" and not widget._tex:find("^Interface\\") then
        own[#own + 1] = widget._tex
    end
end
Check(#own == 0, "only the game's textures: " .. table.concat(own, ", "))

-- The kit's texts in French and German ----------------------------------------

-- What Locale.lua puts in ns.L itself on a client of `locale`: { [key] = text }.
local MockGetLocale = GetLocale
local function Texts(locale)
    GetLocale = function() return locale end
    local ns = {}
    assert(loadfile("Locale.lua"))("TiboKit", ns)
    GetLocale = MockGetLocale
    local texts = {}
    for key, text in pairs(ns.L) do
        texts[key] = text
    end
    return texts
end
-- The format specifiers of `text` in order, "%%" included.
local function Placeholders(text)
    local found = {}
    for spec in text:gmatch("%%[-+#0]*%d*%.?%d*[%%acdeEfgGioqsuxX]") do
        found[#found + 1] = spec
    end
    return table.concat(found, " ")
end
local spanish = Texts("esES")
for _, locale in ipairs({ "frFR", "deDE" }) do
    local texts, missing, extra, wrong = Texts(locale), {}, {}, {}
    for key in pairs(spanish) do
        if texts[key] == nil then
            missing[#missing + 1] = key
        end
    end
    for key, text in pairs(texts) do
        if spanish[key] == nil then
            extra[#extra + 1] = key
        elseif Placeholders(text) ~= Placeholders(key) then
            wrong[#wrong + 1] = key
        end
    end
    table.sort(missing)
    table.sort(extra)
    table.sort(wrong)
    Check(next(spanish) and #missing == 0 and #extra == 0, locale .. " has the Spanish keys; missing: "
        .. table.concat(missing, " | ") .. "; not in Spanish: " .. table.concat(extra, " | "))
    Check(#wrong == 0, locale .. " keeps each key's placeholders: " .. table.concat(wrong, " | "))
end

-- A kit window on a French and a German client: the look card's title, the
-- minimap tip's line for dragging and a resizable window's grip's tip.
local SHOWN = { frFR = { "Apparence", "Glisser : déplacer", "Glisser : redimensionner",
    "Double-clic : taille automatique" }, deDE = { "Aussehen", "Ziehen: bewegen", "Ziehen: Größe ändern",
    "Doppelklick: automatische Größe" } }
for _, locale in ipairs({ "frFR", "deDE" }) do
    GetLocale = function() return locale end
    Kit = LoadKit(nil, true)
    local window = Kit.Shell("TiboKitLocale" .. locale, { width = 700, height = 400, title = "Locale", icon = ICON })
    local from = #PREVIEW_MOCK.all + 1
    Kit.LookCard(window, 0, 0, 300, { redraws = {}, onTip = function() end, onChanged = function() end })
    local tip = {}
    GameTooltip.AddLine = function(_, line) tip[#tip + 1] = line end
    local button = Kit.MinimapButton("TiboKitLocaleMinimap" .. locale, ICON, { shown = true }, function() end,
        { "Title" })
    button._scripts.OnEnter(button)
    GameTooltip.AddLine = nil
    Check(#TextsSince(from, SHOWN[locale][1]) == 1 and tip[#tip] == SHOWN[locale][2],
        locale .. ": the look card and the minimap tip in its language")
    local sized = Kit.Shell("TiboKitLocaleSized" .. locale, { width = 400, height = 300, title = "Sized", icon = ICON,
        resize = { maxWidth = 800 } })
    Check(sized.grip.tipTitle == SHOWN[locale][3] and sized.grip.tipText == SHOWN[locale][4],
        locale .. ": the grip's tip in its language")
end
GetLocale = MockGetLocale

if failures > 0 then
    io.write(failures, " of ", checks, " theme checks failed\n")
    os.exit(1)
end
io.write("all ", checks, " theme checks passed\n")
