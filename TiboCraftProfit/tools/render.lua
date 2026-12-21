-- Development tool, not part of the addon: draws TiboCraftProfit's windows for the render tool (tools/render.sh at
-- the repository root), with the fixed data of tools/stubs.lua: the window on each tab, with a recipe
-- selected (for a set number of crafts, and for gold to spend), Recipes to resell and Disenchant from AH with one
-- selected, resized with its grip larger and to its least, on Flow with an item selected, its write-off asked,
-- made (with its undo) and the items not in the flow, with its settings docked beside it on
-- each page and its Filters page on Flow too, the "what's new" window, the copyable text window (/tcp debug) and /tcp path's window. With
-- `small`, only the window with its settings on a 1366 by 768 screen, at the scale the kit fits them to. Loads the
-- stubs (TiboRoleBind's game mock under them) and the render engine (TiboRoleBind/tools/draw.lua).
-- Usage (from TiboCraftProfit/, with LuaJIT):
--   luajit tools/render.lua <outDir> [locale] [theme] [small]
-- Writes <outDir>/TiboCraftProfit/*.svg and index.part.html (index.small.part.html with `small`).
-- License: GPL-3.0-or-later.
local OUT = assert(arg[1], "usage: luajit tools/render.lua <outDir> [locale] [theme] [small]")
local LOCALE, THEME, SMALL = arg[2] or "enUS", arg[3] or "dark", arg[4] == "small"

local S = dofile("tools/stubs.lua")
local Draw = dofile("../TiboRoleBind/tools/draw.lua").Setup({ out = OUT .. "/TiboCraftProfit", addon = "TiboCraftProfit",
  locale = LOCALE, width = SMALL and 1366 or 1920, height = SMALL and 768 or 1080, part = SMALL and "small" or nil })

-- The minimap, for the minimap button (as tools/ui_smoke.lua has it).
Minimap = CreateFrame("Frame", "Minimap")
Minimap._w = 140
Minimap.GetCenter = function() return 1200, 650 end
GetCursorPosition = function() return 1150, 600 end

-- Load, as the game does: the kit, then TiboCraftProfit and its saved data, then the login.
local kit, ns = {}, {}
S.ns = ns
S.Load("../TiboKit/", "TiboKit.toc", "TiboKit", kit)
S.Load("../TiboHub/", "TiboHub.toc", "TiboHub", {})
Draw.Theme(THEME)
S.Load("", "TiboCraftProfit.toc", "TiboCraftProfit", ns)
S.Setup(ns)
S.Login("TiboCraftProfit")

local function Shot(file, window, tab, roots, screen)
  S.Drain()
  Draw.Pump()
  Draw.Settle()
  Draw.Render(file, { window = window, tab = tab, roots = roots, scale = not screen and 1 or nil, screen = screen })
end
local function Click(button)
  button._scripts.OnClick(button, "LeftButton")
end
-- The settings panel: the main window's child that holds the pages.
local function Panel(main)
  for _, w in ipairs(S.all) do
    if w._frame and w._parent == main and w.pages then return w end
  end
  error("no settings panel")
end
local function Label(button)
  return button.text and button.text._text or "?"
end

local MAIN = "Main window (/tcp)"
if SMALL then
  SlashCmdList.TIBOCRAFTPROFIT("config")
  local main = TiboCraftProfitWindow
  local panel = Panel(main)
  Click(panel.pages[1].button)
  Shot("small-screen", "On a 1366 x 768 screen", MAIN .. ", " .. Label(main.tabs[1]) .. ", "
    .. Label(panel.pages[1].button), { main, panel }, true)
  Draw.Finish()
  return
end

-- The "what's new" window, shown once after the login (an update since 0.0.1).
Shot("changelog", "What's new (/tcp changelog)", nil, { TiboCraftProfitChangelogWindow })
TiboCraftProfitChangelogWindow:Hide()

-- The main window on each tab it shows.
SlashCmdList.TIBOCRAFTPROFIT("")
local main = TiboCraftProfitWindow
local KEYS = { "crafts", "disenchant", "flow" } -- (UI.lua's TABS, in order)
-- On Flow, a Spanish client's name for Cured Light Hide, which a sale's mail gives (as tools/golden.lua has it): only a
-- client in another language asks the game for its names.
local function SpanishClient(on)
  S.localNames[4231] = on and "Piel ligera curada" or nil
  GetLocale = function() return on and "esES" or LOCALE end
end
for index, tab in ipairs(main.tabs) do
  if tab._shown then
    SpanishClient(KEYS[index] == "flow")
    Click(tab)
    Shot("main-" .. KEYS[index], MAIN, Label(tab), { main })
  end
end
-- The Flow tab: an item selected (one sold with some left, so it can be written off), its write-off asked, and
-- Show: Not in the flow with an item selected.
if main.tabs[3]._shown then
  Click(main.tabs[3])
  local flow = MAIN .. ", " .. Label(main.tabs[3])
  local function SelectRow(test)
    for _, w in ipairs(S.all) do
      if w._frame and w._parent == main and w.cells and w.e and w._shown and test(w.e) then return Click(w) end
    end
    error("no such row on Flow")
  end
  SelectRow(function(e) return e.stock > 0 and e.sold > 0 end)
  Shot("main-flow-selected", flow, "An item selected", { main })
  Click(main.flowWriteOff)
  Shot("main-flow-writeoff", flow, "Writing it off", { main })
  main.flowCount:SetText("1")
  Click(main.flowConfirm)
  Shot("main-flow-undo", flow, "One written off, which can be undone", { main })
  Click(main.flowUndo)
  ns.ControlSet("flowShow", "out")
  SelectRow(function(e) return e.itemID ~= nil end)
  Shot("main-flow-out", flow, "Not in the flow, an item selected", { main })
  ns.ControlSet("flowShow", "all")
end
SpanishClient(false)
Click(main.tabs[1])

-- A recipe selected, as a click on its row does: the first of the list; with gold to spend and another character's
-- recipes. Then everything as it was.
local crafts = MAIN .. ", " .. Label(main.tabs[1])
local function Select()
  for _, w in ipairs(S.all) do
    if w._frame and w._parent == main and w.cells and w.e and w._shown then return Click(w) end
  end
  error("no rows to select")
end
Select()
Shot("main-crafts-selected", crafts, "A recipe selected", { main })
ns.ControlSet("filter", 3) -- Known by my characters
ns.ControlSet("batch", "spend")
Select()
Shot("main-crafts-spend", crafts, "A recipe selected, gold to spend, my characters' recipes", { main })
ns.ControlSet("filter", 7)
Select()
Shot("main-resell", crafts, "Recipes to resell, one selected", { main })
SpanishClient(true)
Shot("main-resell-es", crafts, "Recipes to resell, in Spanish", { main })
SpanishClient(false)
ns.ControlSet("filter", 6)
Select()
Shot("main-deals", crafts, "Disenchant from AH, one selected", { main })
ns.ControlSet("filter", 2)
ns.ControlSet("batch", "crafts")
-- Resized with its grip: larger, then at its least; then back to its base size (a double click on the grip).
local function Drag(width, height) -- as tools/ui_smoke.lua drags it
  local grip = main.grip
  grip._scripts.OnMouseDown(grip, "LeftButton")
  main:SetSize(width, height)
  main._scripts.OnSizeChanged(main, width, height)
  grip._scripts.OnUpdate(grip, 0.016)
  grip._scripts.OnMouseUp(grip, "LeftButton")
end
Drag(1500, 900)
Select()
Shot("main-larger", crafts, "Resized larger, 1500 x 900", { main })
Drag(1, 1)
Shot("main-least", crafts, "Resized to its least", { main })
main.grip._scripts.OnDoubleClick(main.grip, "LeftButton")

-- Its settings beside it, on each page: Filters with two of them changed, then on the tabs with other filters or none.
SlashCmdList.TIBOCRAFTPROFIT("config")
local panel = Panel(main)
local SETTINGS = MAIN .. " with its settings"
for _, page in ipairs(panel.pages) do
  Click(page.button)
  local filters = page.key == "filters"
  if filters then ns.ControlSet("profitable", true) ns.ControlSet("skillUps", true) end
  Shot("settings-" .. page.key, SETTINGS, Label(page.button), { main, panel })
  if filters then ns.ControlSet("profitable", false) ns.ControlSet("skillUps", false) end
end
Click(panel.pages[1].button)
if main.tabs[3]._shown then
  SpanishClient(true)
  Click(main.tabs[3])
  Shot("settings-filters-flow", SETTINGS, Label(panel.pages[1].button) .. ", " .. Label(main.tabs[3]), { main, panel })
end
SpanishClient(false)
Click(main.tabs[1])
SlashCmdList.TIBOCRAFTPROFIT("config")
main:Hide()

-- The copyable text window, and /tcp path's.
SlashCmdList.TIBOCRAFTPROFIT("debug")
Shot("text", "Copyable text (/tcp debug)", nil, { TiboCraftProfitTextWindow })
TiboCraftProfitTextWindow:Hide()
SlashCmdList.TIBOCRAFTPROFIT("path")
if TiboCraftProfitPathWindow then
  Shot("path", "Profession path (/tcp path)", nil, { TiboCraftProfitPathWindow })
else
  Draw.Note("/tcp path made no window with this data.")
end

Draw.Finish()
