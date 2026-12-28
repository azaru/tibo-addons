-- Development tool, not part of the addon: draws TiboCraftProfit's windows for the render tool (tools/render.sh at
-- the repository root), with the fixed data of tools/stubs.lua: the window in each view View offers, View's list
-- open, each view with a filter Reset sets back changed (the line at its widest), with a recipe
-- selected (for a set number of crafts, and for gold to spend), Crafts' Alchemy (recipes with a cooldown, a clock
-- before their names), Cooldowns (a shared cooldown's section and the own cooldowns' one), Resell and Disenchant from
-- the AH with one selected, resized with its grip larger and to its least, on Flow with jobs by task and by job, on its results with an item selected, its
-- write-off asked, made (with its undo) and the items not in the flow, with its settings docked beside it on each
-- page and its Filters page on Flow too, the "what's new" window, the copyable text window (/tcp debug) and /tcp
-- path's window. With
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
-- Recipes with a cooldown, for Crafts' clocks and the Cooldowns tab: two transmutes of the shared one (Water to Air,
-- Air to Fire) and Iron to Gold, with its own.
TiboCraftProfitCharDB.known.Alchemy = { [17562] = true, [17559] = true, [11479] = true }
ns.ClearCraftsCache()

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
-- The views of View, the header's drop-down (UI.lua's VIEWS, in order), and their names.
local L = ns.L
local VIEWS = { "advice", "crafts", "cooldowns", "disenchant", "deals", "resell", "flow" }
local NAMES = { advice = L["What to do"], crafts = L["Crafts"], cooldowns = L["Cooldowns"], disenchant = L["Disenchant (crafted)"],
  deals = L["Disenchant from the AH"], resell = L["Resell"], flow = L["Flow"] }
-- View's list, the kit's menu: opened by a click on View, a row per view offered (its value the view's key).
local function ViewMenu(main)
  for _, w in ipairs(S.all) do if w._frame and w.rows and w.owner == main.view and w._shown then return w end end
  Click(main.view)
  for _, w in ipairs(S.all) do if w._frame and w.rows and w.owner == main.view and w._shown then return w end end
  error("View opened no list")
end
local function Offers(main, key)
  local found = false
  for _, row in ipairs(ViewMenu(main).rows) do if row._shown and row.value == key then found = true end end
  TiboKit.CloseMenu()
  return found
end
local function View(main, key)
  for _, row in ipairs(ViewMenu(main).rows) do if row._shown and row.value == key then return Click(row) end end
  error("View doesn't offer " .. key)
end

local MAIN = "Main window (/tcp)"
if SMALL then
  SlashCmdList.TIBOCRAFTPROFIT("config")
  local main = TiboCraftProfitWindow
  local panel = Panel(main)
  Click(panel.pages[1].button)
  Shot("small-screen", "On a 1366 x 768 screen", MAIN .. ", " .. NAMES.crafts .. ", "
    .. Label(panel.pages[1].button), { main, panel }, true)
  Draw.Finish()
  return
end

-- The "what's new" window, shown once after the login (an update since 0.0.1).
Shot("changelog", "What's new (/tcp changelog)", nil, { TiboCraftProfitChangelogWindow })
TiboCraftProfitChangelogWindow:Hide()

-- The main window in each view View offers (its least width: the base size), then with View's list open.
SlashCmdList.TIBOCRAFTPROFIT("")
local main = TiboCraftProfitWindow
-- On Flow, a Spanish client's name for Cured Light Hide, which a sale's mail gives (as tools/golden.lua has it): only a
-- client in another language asks the game for its names.
local function SpanishClient(on)
  S.localNames[4231] = on and "Piel ligera curada" or nil
  GetLocale = function() return on and "esES" or LOCALE end
end
local offered = {}
for _, key in ipairs(VIEWS) do offered[key] = Offers(main, key) end
for _, key in ipairs(VIEWS) do
  if offered[key] then
    SpanishClient(key == "flow")
    View(main, key)
    Shot("main-" .. key, MAIN, NAMES[key], { main })
  end
end
SpanishClient(false)
View(main, "crafts")
local menu = ViewMenu(main)
Shot("main-view-open", MAIN, "View's list open", { main, menu })
TiboKit.CloseMenu()
-- Each view whose line has a filter Reset sets back, with one changed so Reset shows: the line at its widest, at the
-- window's least width.
for _, key in ipairs({ "crafts", "cooldowns", "disenchant", "flow" }) do
  if offered[key] then
    SpanishClient(key == "flow")
    View(main, key)
    if key == "flow" then ns.ControlSet("flowShow", "all") ns.ControlSet("flowDays", 7) else ns.ControlSet("profession", "Tailoring") end
    Shot("main-" .. key .. "-reset", MAIN, NAMES[key] .. ", a filter changed (Reset shown)", { main })
    if key == "flow" then ns.ControlSet("flowDays", false) else ns.ControlSet("profession", false) end
  end
end
SpanishClient(false)
-- The jobs, on Flow: What to do's plan and two batches of recipes, by task and by job, a task and a job selected; and the
-- buttons that add them, on What to do and on a recipe.
if offered.flow then
  local jobs = MAIN .. ", " .. NAMES.flow
  local function Row(test) -- (scrolled to, when it isn't in view)
    for page = 0, 4 do
      main.scroll:SetValue(page * 8)
      for _, w in ipairs(S.all) do
        if w._frame and w._parent == main and w.cells and w.e and not w.e.header and w._shown and test(w.e) then return Click(w) end
      end
    end
    error("no such row")
  end
  View(main, "advice")
  ns.ControlSet("adviceRate", false)
  ns.ControlSet("adviceWho", "all")
  Row(function(e) return e.plan end)
  Shot("main-advice-jobs", MAIN .. ", " .. NAMES.advice, "The plan, to add as jobs", { main })
  Click(main.jobAddPlan)
  ns.ControlSet("adviceWho", "me")
  for _, spellID in ipairs({ S.tailoring[1], S.tailoring[3] }) do assert(ns.AddRecipeJob(spellID, 12, "auction")) end
  ns.JobCrafted(S.tailoring[1])
  View(main, "flow")
  ns.ControlSet("flowShow", "jobs")
  Click(main.jobsTask)
  Row(function(e) return e.act == "craft" end)
  Shot("main-jobs-task", jobs, "Jobs by task, a craft selected", { main })
  Row(function(e) return e.act == "buy" end)
  Shot("main-jobs-buy", jobs, "Jobs by task, something to buy selected", { main })
  -- What the first batch made, held and to list; then its sales, and what it really made.
  local spellID, owned, source = S.tailoring[1], ns.Owned, ns.FlowSources[1]
  local item, read, log = ns.Recipes[spellID].m[1], source.read, TiboCraftProfitDB.flow["Testrealm-Alliance"]
  local entries, sales = #log, {}
  for _ = 1, 11 do S.Fire("UNIT_SPELLCAST_SUCCEEDED", "player", nil, spellID) end
  ns.Owned = function(id) if id == item then return 11, { [ns.MyName()] = 11 } end return owned(id) end
  ns.ControlSet("flowShow", "jobs")
  Row(function(e) return e.act == "sell" and e.itemID == item end)
  Shot("main-jobs-sell", jobs, "Jobs by task, something to list selected", { main })
  source.read = function() return sales end
  sales[1] = { t = time() + 5, kind = "sell", id = item, n = 11, money = 3300, gross = 3474, character = "Tester" }
  for _, job in ipairs(ns.Jobs()) do if job.key == spellID then ns.SetJobCount(job, 11) end end
  ns.FlowChanged()
  ns.ControlSet("flowShow", "jobs")
  Row(function(e) return e.job and e.job.closed end)
  Shot("main-jobs-made", jobs, "A finished job, and what it really made", { main })
  source.read, ns.Owned = read, owned
  for i = #log, entries + 1, -1 do table.remove(log, i) end
  ns.FlowChanged()
  Click(main.jobsJob)
  Row(function(e) return e.job end)
  Shot("main-jobs-job", jobs, "Jobs by job, one selected", { main })
  TiboCraftProfitDB.jobs = nil
  ns.ControlSet("flowShow", "all")
end
-- The Flow view's results: an item selected (one sold with some left, so it can be written off), its write-off asked, and
-- Show: Not in the flow with an item selected.
if offered.flow then
  View(main, "flow")
  local flow = MAIN .. ", " .. NAMES.flow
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
  ns.ControlSet("flowShow", "jobs")
end
SpanishClient(false)
View(main, "crafts")

-- A recipe selected, as a click on its row does: the first of the list; with gold to spend and another character's
-- recipes. Then everything as it was.
local crafts = MAIN .. ", " .. NAMES.crafts
local function Select()
  for _, w in ipairs(S.all) do
    if w._frame and w._parent == main and w.cells and w.e and not w.e.header and w._shown then return Click(w) end
  end
  error("no rows to select")
end
Select()
Shot("main-crafts-selected", crafts, "A recipe selected", { main })
ns.ControlSet("filter", 3) -- Known by my characters
ns.ControlSet("batch", "spend")
Select()
Shot("main-crafts-spend", crafts, "A recipe selected, gold to spend, my characters' recipes", { main })
ns.ControlSet("filter", 2)
ns.ControlSet("batch", "crafts")
ns.ControlSet("profession", "Alchemy")
Shot("main-crafts-cooldowns", crafts, "Alchemy: recipes with a cooldown", { main })
ns.ControlSet("profession", false)
View(main, "cooldowns")
Select()
Shot("main-cooldowns-selected", MAIN .. ", " .. NAMES.cooldowns, "A recipe selected", { main })
View(main, "advice")
ns.ControlSet("adviceRate", false) -- (these prices make silver)
ns.ControlSet("adviceWho", "all")
ns.ControlSet("adviceMax", 5) -- Reset shown: the line at its widest
Shot("main-advice-all", MAIN .. ", " .. NAMES.advice, "All my characters, a most to spend", { main })
TiboCraftProfitDB.adviceHidden = { ["farm:Nowhere"] = true }
ns.ControlSet("adviceWho", "all")
Shot("main-advice-hides", MAIN .. ", " .. NAMES.advice, "The same, with one hidden", { main })
do
  local list = ns.WatchList -- (the made-up prices have no days that were cheaper)
  ns.WatchList = function()
    local rows = {}
    for i, e in ipairs({ { 2840, 420, 510 }, { 2841, 960, 900 }, { 2770, 77, 80 } }) do
      rows[i] = { itemID = e[1], limit = e[2], price = e[3], spellID = 2668 }
    end
    return rows
  end
  Click(main.watchButton)
  S.Drain()
  ns.WatchList = list
end
Shot("main-advice-watch", MAIN .. ", " .. NAMES.advice, "The watch list, made", { main })
ns.ControlSet("adviceHidden", true)
Shot("main-advice-hidden", MAIN .. ", " .. NAMES.advice, "What the player hid", { main })
ns.ControlSet("adviceHidden", false)
TiboCraftProfitDB.adviceHidden = nil
ns.ControlSet("adviceMax", false)
ns.ControlSet("adviceWho", "me")
View(main, "resell")
local resell = MAIN .. ", " .. NAMES.resell
Select()
Shot("main-resell-selected", resell, "One selected", { main })
SpanishClient(true)
Shot("main-resell-es", resell, "In Spanish", { main })
SpanishClient(false)
if offered.deals then
  View(main, "deals")
  Select()
  Shot("main-deals-selected", MAIN .. ", " .. NAMES.deals, "One selected", { main })
end
View(main, "crafts")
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

-- Its settings beside it, on each page: Filters with two of them changed, then in the views with other filters or none.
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
if offered.flow then
  SpanishClient(true)
  View(main, "flow")
  Shot("settings-filters-flow", SETTINGS, Label(panel.pages[1].button) .. ", " .. NAMES.flow, { main, panel })
  View(main, "advice")
  Shot("settings-filters-advice", SETTINGS, Label(panel.pages[1].button) .. ", " .. NAMES.advice, { main, panel })
end
SpanishClient(false)
View(main, "crafts")
SlashCmdList.TIBOCRAFTPROFIT("config")
main:Hide()

main:Show()
Click(main.settings) -- (its panel closed)
Draw.Tour(main, "window", MAIN)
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
