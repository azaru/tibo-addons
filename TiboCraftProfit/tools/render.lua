-- Development tool, not part of the addon: draws TiboCraftProfit's windows for the render tool (tools/render.sh at
-- the repository root), with the fixed data of tools/stubs.lua: the window on each tab and in its filter card's
-- states (a filter changed, the advanced line open, folded away), with its settings docked beside it on each page,
-- the "what's new" window, the copyable text window (/tcp debug) and /tcp path's window. With
-- `small`, only the window with its settings on a 1366 by 768 screen, at the scale the kit fits them to. Loads the
-- stubs (TiboRoleBind's game mock under them) and the render engine (TiboRoleBind/tools/draw.lua).
-- Usage (from TiboCraftProfit/, with LuaJIT):
--   luajit tools/render.lua <outDir> [locale] [theme] [small]
-- Writes <outDir>/TiboCraftProfit/*.svg and index.part.html (index.small.part.html with `small`).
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
local KEYS = { "crafts", "disenchant", "upgrades", "flow" } -- (UI.lua's TABS, in order)
for index, tab in ipairs(main.tabs) do
  if tab._shown then
    Click(tab)
    Shot("main-" .. KEYS[index], MAIN, Label(tab), { main })
  end
end
Click(main.tabs[1])

-- The filter card's states on the Crafts tab: Sell: Vendor and gold to spend with a filter changed (Reset shows, and
-- the Filters button's dot); the advanced line open with one of its filters on (its count), there and on Upgrades;
-- the card folded away. Then everything as it was, so the pictures after these are the same as before.
local crafts = MAIN .. ", " .. Label(main.tabs[1])
ns.ControlSet("sell", "vendor")
ns.ControlSet("batch", "spend")
ns.ControlSet("skillUps", true)
Shot("main-crafts-changed", crafts, "Sell: Vendor, gold to spend, a filter changed", { main })
Click(main.advanced)
ns.ControlSet("confident", true)
Shot("main-crafts-advanced", crafts, "The advanced line open", { main })
Click(main.fold)
Shot("main-crafts-folded", crafts, "The filters folded away", { main })
Click(main.fold)
if main.tabs[3]._shown then
  Click(main.tabs[3])
  ns.ControlSet("upBest", "gain")
  Shot("main-upgrades-advanced", MAIN .. ", " .. Label(main.tabs[3]), "The advanced line open", { main })
  ns.ControlSet("upBest", false)
  Click(main.tabs[1])
end
Click(main.advanced)
for key, value in pairs({ sell = "auction", batch = "crafts", skillUps = false, confident = false }) do
  ns.ControlSet(key, value)
end

-- Its settings beside it, on each page.
SlashCmdList.TIBOCRAFTPROFIT("config")
local panel = Panel(main)
for _, page in ipairs(panel.pages) do
  Click(page.button)
  Shot("settings-" .. page.key, MAIN .. " with its settings", Label(page.button), { main, panel })
end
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
