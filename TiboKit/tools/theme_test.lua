-- Offline test of TiboKit's themes (Theme.lua), not part of the addon:
-- Kit.SetTheme writes into the palette's own tables and puts dark back
-- exactly, refuses a name it does not know, keeps the choice in TiboKitDB
-- once the game has read it, and the saved one is put on at the first
-- ADDON_LOADED; every widget of the kit is built and drawn in the classic
-- theme, of the game's art by path alone, and keeps what it was built of
-- when the theme changes; /tibo theme. Loads the kit against TiboRoleBind's
-- game mock (the top of TiboRoleBind/tools/preview.lua, up to where it loads
-- the addons). Shows nothing of the look: that needs the game.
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
    if kind == "Slider" then -- (a slider's value, which Kit.Scroll reads)
        local SetValue = frame.SetValue
        function frame:SetValue(value)
            self._value = value
            SetValue(self, value)
        end
        function frame:GetValue() return self._value or 0 end
    end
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

if failures > 0 then
    io.write(failures, " of ", checks, " theme checks failed\n")
    os.exit(1)
end
io.write("all ", checks, " theme checks passed\n")
