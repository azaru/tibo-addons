-- Development tool, not part of the addon: loads TiboKit, TiboHub and TiboCraftProfit as the game does (.toc order)
-- against the widget mock and the stand-ins of tools/stubs.lua, opens every window and tab, and runs every hover,
-- click, drag, scroll and text handler of every widget shown, and the chat commands. Exits non-zero on any error. From
-- TiboCraftProfit/, with LuaJIT:
--   luajit tools/ui_smoke.lua [locale]       the client's language, enUS by default; esES runs every window in Spanish
--   luajit tools/ui_smoke.lua bare [locale]  without Auctionator, AHledger and Journalator (no prices, no auction
--                                            house services, no sales, no ledger); a run
--                                            without arguments runs this one too, as a second process
-- The mock answers only the widget methods on its list. On top of that this is stricter than the game, where a
-- leftover from the game's templates would go unnoticed: text and enabling go through the kit on its buttons, checks
-- only on check buttons, and no widget may be made from a template.
-- License: GPL-3.0-or-later.
local S = dofile("tools/stubs.lua")
local BARE = arg[1] == "bare"
local LOCALE = arg[BARE and 2 or 1] or "enUS"
GetLocale = function() return LOCALE end
if BARE then Auctionator, AHledgerAPI, Journalator = nil, nil, nil end
local errors, fired, widgets = {}, 0, {}

local function Fail(what, err)
  table.insert(errors, what .. ": " .. tostring(err))
end
local function Run(what, fn, ...)
  local ok, err = xpcall(fn, debug.traceback, ...)
  if not ok then Fail(what, err) end
  return ok
end

-- Widgets: what the mock leaves out, and what must not be called. ------------------------------------------------
local function Visible(w)
  while w and w ~= UIParent do
    if not w._shown then return false end
    w = w._parent
  end
  return true
end
local function Script(w, name, ...)
  local fn = w._scripts[name]
  if fn then return fn(w, ...) end
end
local function Strict(s, method, allowed)
  if not allowed then error(string.format("%s on a %s%s", method, s._kind, s._template and (" (" .. s._template .. ")")
    or (s.state and " (a kit button: use its text and Kit.SetState)" or "")), 3) end
end
local X = S.extras
X.GetStringHeight = function(s)
  local lines = 1
  for _ in tostring(s._text or ""):gmatch("\n") do lines = lines + 1 end
  return s._text == "" and 0 or 12 * lines
end
X.GetLineHeight = function() return 12 end
X.GetObjectType = function(s) return s._kind end
X.GetParent = function(s) return s._parent end
X.IsVisible = function(s) return Visible(s) end
X.Show = function(s)
  if s._shown then return end
  s._shown = true
  if Visible(s) then Script(s, "OnShow") end
end
X.Hide = function(s)
  if not s._shown then return end
  local was = Visible(s)
  s._shown = false
  if was then Script(s, "OnHide") end
end
X.SetShown = function(s, shown) if shown then s:Show() else s:Hide() end end
X.GetScript = function(s, name) return s._scripts[name] end
X.HookScript = function(s, name, fn)
  local old = s._scripts[name]
  s._scripts[name] = old and function(...) old(...) fn(...) end or fn
end
X.SetText = function(s, text)
  Strict(s, "SetText", s._kind == "FontString" or s._kind == "EditBox" or s._kind == "GameTooltip" or s._template
    or s._fontString)
  if s._fontString then return s._fontString:SetText(text) end
  local changed = s._text ~= tostring(text)
  s._text = tostring(text)
  if s._kind == "EditBox" and changed then Script(s, "OnTextChanged", false) end
end
X.GetText = function(s)
  Strict(s, "GetText", s._kind == "FontString" or s._kind == "EditBox" or s._template or s._fontString)
  if s._fontString then return s._fontString._text end
  return s._text
end
X.SetFontString = function(s, fs) s._fontString = fs end
local function Texture(field)
  return function(s)
    if type(s[field]) ~= "table" then s[field] = s:CreateTexture() end
    return s[field]
  end
end
X.GetHighlightTexture, X.GetNormalTexture, X.GetThumbTexture = Texture("_highlight"), Texture("_normal"), Texture("_thumb")
X.GetFontString = function(s) return s._fontString end
X.SetEnabled = function(s, on)
  Strict(s, "SetEnabled", s._template or not s.state)
  s._disabled = not on
end
X.Enable = function(s) s:SetEnabled(true) end
X.Disable = function(s) s:SetEnabled(false) end
X.IsEnabled = function(s) return not s._disabled end
X.SetChecked = function(s, on) Strict(s, "SetChecked", s._kind == "CheckButton") s._checked = on and true or false end
X.GetChecked = function(s) Strict(s, "GetChecked", s._kind == "CheckButton") return s._checked end
X.SetScale = function(s, scale) s._scale = scale end
X.GetScale = function(s) return s._scale or 1 end
X.GetEffectiveScale = function(s) return s._scale or 1 end
X.GetNumPoints = function(s) return #s._points end
X.GetPoint = function(s, i)
  local p = s._points[i or 1]
  if p then return p.point, p.rel, p.relPoint, p.x, p.y end
end
X.GetLeft = function() return 200 end
X.GetTop = function() return 700 end
X.GetRight = function() return 1100 end
X.GetBottom = function() return 100 end
X.SetValue = function(s, value)
  value = math.max(s._low or 0, math.min(s._high or 0, value))
  if value == s._value then return end
  s._value = value
  Script(s, "OnValueChanged", value, false)
end
X.SetVerticalScroll = function(s, value) s._scroll = value end
X.GetVerticalScroll = function(s) return s._scroll or 0 end
X.GetVerticalScrollRange = function() return 0 end
X.HasFocus = function(s) return s._focus or false end
X.SetFocus = function(s)
  if s._focus then return end
  s._focus = true
  Script(s, "OnEditFocusGained")
end
X.ClearFocus = function(s)
  if not s._focus then return end
  s._focus = false
  Script(s, "OnEditFocusLost")
end
X.GetNumLetters = function(s) return #(s._text or "") end

-- The minimap, for the minimap button (TiboKit's); the cursor, for dragging it, is below and left of its center.
Minimap = CreateFrame("Frame", "Minimap")
Minimap._w = 140
Minimap.GetCenter = function() return 1200, 650 end
GetCursorPosition = function() return 1150, 600 end

-- Load, as the game does: the kit, the hub, then TiboCraftProfit and its saved data, then the login. -----------------
local kit, ns = {}, {}
S.ns = ns
assert(Run("loading TiboKit", S.Load, "../TiboKit/", "TiboKit.toc", "TiboKit", kit))
assert(Run("loading TiboHub", S.Load, "../TiboHub/", "TiboHub.toc", "TiboHub", {}))
assert(Run("loading TiboCraftProfit", S.Load, "", "TiboCraftProfit.toc", "TiboCraftProfit", ns))
S.Setup(ns)
TiboCraftProfitDB.scale = 120 -- the window's size as TiboCraftProfit kept it before TiboKit: the kit's from the login
-- Saves from before the control line: the controls Settings hid and the filter card's fold and advanced line, no longer
-- read; a column the player hid, and the page the settings were left on, still kept. And the Upgrades tab left open,
-- with its sort and a filter, which open as Crafts with Crafts' sort.
TiboCraftProfitDB.hideControls = { craftMode = false, search = true, profitable = true, confident = true }
TiboCraftProfitCharDB.window = { filter = "known", filtersFolded = true, advancedOpen = true, sortKey = "gain",
  tab = "upgrades", sorts = { crafts = { "cost", false }, upgrades = { "gain", false } }, upChar = "Altone" }
TiboCraftProfitDB.hideColumns, TiboCraftProfitDB.settingsPage = { margin = true }, "layout"
assert(Run("login", S.Login, "TiboCraftProfit"))
Run("the old window size handed to TiboKit", function()
  assert(TiboKit.WindowScale() == 1.2 and TiboCraftProfitDB.scale == nil, "TiboKit's scale is " .. TiboKit.WindowScale())
end)
Run("the Upgrades tab's gear gains an older save kept, dropped", function() -- tools/stubs.lua's Altone
  local alt = TiboCraftProfitDB.characters["Testrealm-Alliance"].Altone
  assert(alt.gearGains == nil and alt.gearScanned == nil and alt.skills, "Altone's gear gains were kept")
end)
-- The professions, under the data's names: from the skill list in the client's language at login, then from a
-- C_SkillInfo naming them in German, by skill line ID alone.
Run("professions read", function()
  local skills = TiboCraftProfitCharDB.skills
  local function Check(how)
    local got = {}
    for name, rank in pairs(skills) do got[#got + 1] = name .. " " .. rank end
    table.sort(got)
    assert(skills.Tailoring == 125 and skills.Enchanting == 110 and skills.Cooking == 80 and #got == 3,
      how .. " read: " .. table.concat(got, ", "))
  end
  Check("the skill list")
  wipe(skills)
  C_SkillInfo = S.SkillInfo()
  S.Fire("SKILL_LINES_CHANGED")
  C_SkillInfo = nil
  Check("C_SkillInfo")
end)
-- A trainer's recipes recorded under the data's profession name, from its skill named in the client's language.
Run("trainer recorded", function()
  local trainer, first, second = S.Trainer()
  for name, fn in pairs(trainer) do _G[name] = fn end
  S.Fire("TRAINER_SHOW")
  for name in pairs(trainer) do _G[name] = nil end
  local function Has(spellID, skill)
    local t = TiboCraftProfitDB.trainer[spellID]
    assert(t and t.skill == skill and t.prof == "Tailoring", spellID .. " recorded as " .. (t and t.skill .. " " ..
      tostring(t.prof) or "nothing"))
  end
  Has(first, 50)
  Has(second, 1)
end)
-- TiboHub.Ledger's sale IDs, deposits and characters, on the stubs' "Ledger Test" entries.
if not BARE then Run("the ledger's sale IDs and deposits", function()
  local found = {}
  for _, e in ipairs(TiboHub.Ledger.Log(0)) do
    if e.name and e.name:find("^Ledger Test") then found[e.kind .. " " .. e.name .. " " .. (e.character or "?")] = e end
  end
  local function Has(key, id, deposit, how)
    local e = found[key]
    assert(e, key .. " isn't in the log")
    assert(e.id == id and e.deposit == deposit and e.how == how, string.format("%s: id %s, deposit %s, how %s", key,
      tostring(e.id), tostring(e.deposit), tostring(e.how)))
  end
  Has("post Ledger Test Ring Testone", 900001, 120)
  Has("sell Ledger Test Ring Testone", 900001, 60)
  Has("sell Ledger Test Cloak Testone", nil, 60) -- sold before it was posted
  Has("sell Ledger Test Band Testone", nil, 60) -- posted as two items
  Has("sell Ledger Test Boots Testone", nil, 60) -- posted by another character
  Has("post Ledger Test Boots Testtwo", 900005, 120)
  Has("return Ledger Test Ring Testone", 900001, nil, "cancelled")
end) end

-- Runs every handler of every widget shown under `roots` (all of them when nil), clicks last; a window a click
-- closes is shown again, so the clicks after it still find their widgets.
local SCRIPTS = { { "OnEnter" }, { "OnLeave" }, { "OnMouseDown", "LeftButton" }, { "OnMouseUp", "LeftButton" },
  { "OnValueChanged", 1, true }, { "OnMouseWheel", -1 }, { "OnMouseWheel", 1 }, { "OnTextChanged", true },
  { "OnEditFocusGained" }, { "OnEditFocusLost" }, { "OnEnterPressed" }, { "OnEscapePressed" }, { "OnDragStart" },
  { "OnDragStop" }, { "OnSizeChanged" } }
local CLICKS = { { "OnClick", "LeftButton" }, { "OnClick", "RightButton" } }
local function Inside(w, roots)
  if not roots then return true end
  for _, root in ipairs(roots) do
    local v = w
    while v do
      if v == root then return true end
      v = v._parent
    end
  end
end
local function Shown(w, roots) return w._frame and Visible(w) and Inside(w, roots) end
local function Pass(phase, roots, scripts)
  local list = {}
  for _, w in ipairs(S.all) do if Shown(w, roots) then list[#list + 1] = w end end
  for _, w in ipairs(list) do
    for _, s in ipairs(scripts) do
      if w._scripts[s[1]] and Shown(w, roots) then
        fired, widgets[w] = fired + 1, true
        local value = s[2]
        if s[1] == "OnValueChanged" then value = ((w._low or 0) + (w._high or 0)) / 2 end
        Run(string.format("%s: %s on %s %s", phase, s[1], w._kind, w._name or (w.text and w.text._text) or ""),
          w._scripts[s[1]], w, value, s[3])
        for _, root in ipairs(roots or {}) do
          if not root._shown then Run(phase .. ": showing " .. (root._name or "a window") .. " again", root.Show, root) end
        end
      end
    end
  end
end
local function Exercise(phase, roots)
  Pass(phase, roots, SCRIPTS)
  Pass(phase, roots, CLICKS)
  Pass(phase .. " (open lists)", nil, { { "OnEnter" }, { "OnLeave" } }) -- what the clicks opened, lists included
end

-- A button by its English label (its own text, or a font string on it, in the client's language), under `root`.
local function Button(root, label)
  label = ns.L[label]
  local texts = {}
  for _, w in ipairs(S.all) do
    if w._kind == "FontString" and w._text then
      texts[w._parent] = texts[w._parent] or {}
      table.insert(texts[w._parent], w._text)
    end
  end
  for _, w in ipairs(S.all) do
    if w._frame and w._scripts.OnClick and Inside(w, { root }) then
      for _, text in ipairs(texts[w] or { w._text }) do
        if text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "") == label then return w end
      end
    end
  end
  error("no button labelled " .. label)
end

-- The windows -------------------------------------------------------------------------------------------------
-- The changelog, shown after the login (an update since 0.0.1).
Exercise("changelog", { TiboCraftProfitChangelogWindow })

-- The main window, each tab, and the Disenchant from AH list.
Run("open /tcp", SlashCmdList.TIBOCRAFTPROFIT, "")
local main = TiboCraftProfitWindow
if BARE then
  Run("the window says a price addon is needed", function()
    local want = ns.L["No auction price addon is loaded: install Auctionator, which TiboCraftProfit takes every price from."]
    for _, w in ipairs(S.all) do
      if w._kind == "FontString" and w._text and w._text:find(want, 1, true) and Visible(w) then return end
    end
    error("no text says so")
  end)
end
Run("the window's first place", function()
  local p = main._points[1]
  assert(#main._points == 1 and p.point == "CENTER" and p.relPoint == "CENTER", "not at the middle")
end)
-- The columns: Cost, Sells for and Time start hidden, the column an older save hid still is, and the old sort by one
-- that's hidden is by Profit. (After the clicks below, the choices made in Settings.)
Run("the columns an older save shows", function()
  for key, want in pairs({ name = true, profit = true, perHour = true, margin = false, cost = false, revenue = false,
    seconds = false, yellow = false }) do -- yellow: Skill, "known" in every row of Known only
    assert(main.headers[key]._shown == want, key .. (want and " isn't shown" or " is shown"))
  end
  assert(TiboCraftProfitCharDB.window.sortKey == "profit", "sorted by " .. TiboCraftProfitCharDB.window.sortKey)
end)
-- The same place for the control line and the list on every tab, and the window as tall: kept from the first tab shown.
local top, height
local function SameTop(what)
  local row = main.headers.name._points[#main.headers.name._points].y -- the last SetPoint
  top, height = top or row, height or main._h
  assert(row == top and main._h == height and Visible(main.bar) and Visible(main.search),
    what .. ": the list's top, the window's height or the control line changed")
end
for i, tab in ipairs({ "Crafts", "Disenchant", "Flow" }) do -- main.tabs' order
  main:Show()
  Run("tab " .. tab, function() main.tabs[i]._scripts.OnClick(main.tabs[i], "LeftButton") end)
  Run("timers", S.Drain)
  Run("the list's top on " .. tab, SameTop, tab)
  Exercise("main window, " .. tab, { main })
end
main:Show()
Run("tab Crafts", function() main.tabs[1]._scripts.OnClick(main.tabs[1], "LeftButton") end)
-- The settings panel: the main window's child that holds the pages.
local function Panel()
  for _, w in ipairs(S.all) do if w._frame and w._parent == main and w.pages then return w end end
end
local function Click(button) button._scripts.OnClick(button, "LeftButton") end
local function Saved(key) return TiboCraftProfitCharDB.window[key] end
-- The Shopping list button says what it did at the top of the recipe's details, until another row is picked; nothing in
-- chat.
if not BARE then Run("shopping list", function()
  local list = {}
  for _, w in ipairs(S.all) do
    if w._frame and w._parent == main and w.cells and w.e and w._shown then list[#list + 1] = w end
  end
  Click(list[1])
  Click(main.shopping)
  local said = ns.CreateShoppingList(list[1].e.spellID, 1)[1]:match("^%S+")
  assert(main.detail._text:find("^|cff%x+" .. said), "the details don't say the list is made: " .. main.detail._text)
  Click(list[2])
  assert(not main.detail._text:find("^|cff%x+" .. said), "another recipe's details still say the list is made")
  assert(#S.printed == 0, "written in chat: " .. tostring(S.printed[1]))
end) end
-- The control line's right end. Filters opens the settings on their Filters page, gold while that shows, and closes them
-- there; it counts and names the page's filters that aren't as they start, the panel open or not; Reset, shown while a
-- filter isn't, sets back the page's too.
Run("Filters and Reset", function()
  local L = ns.L
  local function Open() return Panel() and Panel()._shown or false end
  local function Page(key) for _, page in ipairs(Panel().pages) do if page.key == key then return page end end end
  local function States(filters, settings, what)
    assert(main.filters.state == filters and main.settings.state == settings, string.format("%s: Filters is %s, " ..
      "Settings %s", what, main.filters.state, main.settings.state))
  end
  local function Count() return tonumber(main.filters.text._text:match("|cff%x+(%d+)|r")) end
  local function Row(label) -- the switch of the Filters page's row
    for _, w in ipairs(S.all) do
      if w._frame and w.tipTitle == L[label] and w.knob and Visible(w) and Inside(w, { Page("filters") }) then return w end
    end
    error("no " .. label .. " on the Filters page")
  end
  if Open() then Click(main.settings) end -- as the clicks above left it
  if main.reset._shown then Click(main.reset) end
  assert(Saved("tab") == "crafts" and Saved("filtersFolded") == nil and Saved("upChar") == nil
    and Saved("sorts").upgrades == nil, "not on Crafts, or an old field kept")
  assert(not main.reset._shown and not Count(), "not as it starts")
  States("normal", "normal", "closed")
  Click(main.filters)
  assert(Open() and Page("filters")._shown and TiboCraftProfitDB.panelOpen, "the Filters page didn't open")
  States("active", "active", "on Filters")
  Click(Row("Profitable only"))
  Click(Row("Confident only"))
  assert(Saved("profitable") and Saved("confident") and Count() == 2 and main.reset._shown, "two filters aren't counted")
  Click(main.filters)
  assert(not Open() and not TiboCraftProfitDB.panelOpen and Count() == 2, "Filters didn't close it, or lost the count")
  assert(main.filters.tipText:find(L["Confident only"], 1, true), "its tip doesn't name the filters")
  States("normal", "normal", "closed by Filters")
  Click(main.settings)
  assert(Page("filters")._shown, "Settings didn't open the last page")
  Click(Page("layout").button)
  States("normal", "active", "on Layout")
  Click(main.filters)
  assert(Open() and Page("filters")._shown, "Filters didn't turn to its page")
  Click(Panel().close)
  States("normal", "normal", "closed by its X")
  ns.ControlSet("filter", 5) -- on the line: Reset, but no count
  assert(Count() == 2 and main.reset._shown, "the line's filter is counted on Filters")
  Click(main.reset)
  assert(not Saved("profitable") and not Saved("confident") and Saved("filter") == "known" and not Count()
    and not main.reset._shown, "Reset left a filter")
  -- The page follows the tab: Disenchant's has one more, Flow none (its filters are on its line),
  -- its button then disabled.
  Click(main.filters)
  local function Keys()
    local _, controls = ns.FilterPage()
    local keys = {}
    for i, c in ipairs(controls) do keys[i] = c.key end
    return table.concat(keys, " ")
  end
  assert(Keys() == "profitable skillUps confident", "Crafts has " .. Keys())
  if main.tabs[2]._shown then
    Click(main.tabs[2])
    assert(Keys() == "profitable skillUps confident deSure" and Row("One result only"), "Disenchant has " .. Keys())
  end
  if main.tabs[3]._shown then
    Click(main.tabs[3])
    assert(Keys() == "" and main.filters.state == "disabled", "Flow has filters on the Filters page")
    assert(Visible(main.flowDaysDropdown) and Visible(main.flowShowDropdown) and not Visible(main.batchDropdown),
      "Flow's line doesn't have its own controls")
  end
  Click(main.tabs[1])
  Click(main.filters)
end)
-- The Flow tab: its Period, which the summary under the list follows and Reset sets back, and each Show; an item taken
-- out of the flow and put back from Not in the flow (one bought and sold, one never traded; then by right-clicks), one
-- no recipe uses put in and taken out again; a write-off asked, cancelled, made (its count kept to the stock) and
-- undone. Then its empty states: nothing sold in the period, before recording began, and (bare) without the ledger
-- addon.
if main.tabs[3]._shown then Run("the Flow tab", function()
  local L, money = ns.L, ns.FormatMoney
  local log = TiboCraftProfitDB.flow["Testrealm-Alliance"]
  local function Clean() -- no marks and no write-offs, whatever the clicks above did
    TiboCraftProfitDB.flowMarks = nil
    for i = #log, 1, -1 do if log[i].w then table.remove(log, i) end end
    ns.FlowChanged()
  end
  Clean()
  Click(main.tabs[3])
  ns.ControlSet("flowShow", "all")
  ns.ControlSet("flowDays", false)
  local function Rows() -- the list's rows in view
    local list = {}
    for _, w in ipairs(S.all) do
      if w._frame and w._parent == main and w.cells and w.e and Visible(w) then list[#list + 1] = w end
    end
    return list
  end
  local function Row(name)
    for _, w in ipairs(Rows()) do if w.e.name == name then return w end end
  end
  local function Find(name) main.search:SetText(name) return Row(name) end
  local function Detail() return main.detail._text or "" end
  if BARE then
    local missing = string.format(L["%s isn't loaded"], ns.Adapters.Ledger.provider.name)
    assert(Detail():find(missing, 1, true), "the details don't say the ledger addon is missing")
    assert(main.status._text:find(string.format(L["Purchases and sales come from %s, which isn't loaded."],
      ns.Adapters.Ledger.provider.name), 1, true), "the status bar doesn't say the ledger addon is missing")
    Click(main.tabs[1])
    return
  end
  assert(#Rows() > 0 and main.status._text:find(money(ns.Flow().held), 1, true), "no rows, or no stock in the status bar")
  assert(not main.reset._shown, "Flow's controls aren't as they start")
  -- Its columns, in order, every figure on the right; one row per item, what holds the most gold first.
  local order, x = { "name", "stock", "cost", "revenue", "margin", "perHour", "yellow", "gives", "crafts", "profit" }, -1
  for _, key in ipairs(order) do
    local header = main.headers[key]
    assert(Visible(header) and header.text._text ~= "" and header.tipText, "Flow has no column " .. key)
    local left = header._points[#header._points].x -- (Layout places it again on every redraw)
    assert(left > x, "Flow's column " .. key .. " is out of order")
    x = left
    assert(key == "name" or header.text._justify == "RIGHT" and Rows()[1].cells[key]._justify == "RIGHT",
      "Flow's column " .. key .. " isn't on the right")
  end
  -- (the handlers run above may have sorted it otherwise: a click on Have sorts by it, the most first)
  if Saved("sortKey") ~= "stock" then Click(main.headers.stock) end
  if Saved("ascending") then Click(main.headers.stock) end
  assert(Saved("sortKey") == "stock" and not Saved("ascending"), "Flow doesn't sort by stock")
  -- Profit, all sold or each: a right-click on its title switches it, kept; sorting follows what's shown.
  local function RightClickTitle(header) header._scripts.OnClick(header, "RightButton") end
  if Saved("flowEach") then RightClickTitle(main.headers.profit) end -- (the handlers run above may have switched it)
  assert(not Saved("flowEach") and main.headers.profit.text._text == L["Profit"], "Flow's Profit isn't for all sold")
  local sample
  for _, w in ipairs(Rows()) do
    if w.e.sold > 1 and w.e.cost and w.e.profit ~= 0 and w.e.unknownSold == 0 then sample = w break end
  end
  assert(sample, "no row sold more than one with a known cost")
  local item, total = sample.e.itemID, sample.cells.profit._text
  RightClickTitle(main.headers.profit)
  assert(Saved("flowEach") and main.headers.profit.text._text == string.format(L["%s each"], L["Profit"]),
    "a right-click on Profit didn't switch it to each")
  assert(main.headers.profit.tipText:find(L["Click to sort. Right-click to show it for all sold."], 1, true),
    "Profit's tip doesn't say how to switch it back")
  local function EachRow() for _, w in ipairs(Rows()) do if w.e.itemID == item then return w end end end
  assert(EachRow().cells.profit._text ~= total, "Profit each is the total: " .. total)
  Click(main.headers.profit)
  local last = math.huge
  for _, w in ipairs(Rows()) do
    local known = w.e.sold - w.e.unknownSold
    local each = w.e.profit and known > 0 and w.e.profit / known
    if each then
      assert(each <= last + 0.5, "Profit each isn't sorted, the most first, at " .. w.e.name)
      last = each
    end
  end
  RightClickTitle(main.headers.profit)
  assert(not Saved("flowEach") and main.headers.profit.text._text == L["Profit"], "Profit didn't switch back")
  assert(EachRow().cells.profit._text == total, "Profit isn't the total again")
  Click(main.headers.stock)
  if Saved("ascending") then Click(main.headers.stock) end
  local seen, before = {}, math.huge
  for _, w in ipairs(Rows()) do
    assert(w.e.key == "item:" .. w.e.itemID and not seen[w.e.itemID], "Flow has two rows for " .. w.e.name)
    seen[w.e.itemID] = true
    local value = w.e.stock > 0 and w.e.stockCost or -1
    assert(value <= before, "Flow isn't sorted by what the stock cost: " .. w.e.name)
    before = value
  end
  -- Cured Light Hide, in this run: 4 at 400c each, listed at 422c or more not to lose (421c leaves 399.95c after
  -- the cut).
  local hide = Row(ns.Items[4231].n)
  assert(hide and hide.cells.stock._text == "4" and hide.cells.cost._text == money(400):gsub(" 0|T[^|]*|t$", "")
    and hide.cells.perHour._text == money(422), "Cured Light Hide's row isn't 4 at 4s, at least 4s 22c")
  -- Gold-sized figures (123g 45s 67c each) in every column, on the kept rows: no cell cut, no row past the list.
  for _, e in ipairs(ns.Flow().rows) do
    local big = 1234567
    e.stock, e.stockCost, e.avgCost, e.today, e.minPrice, e.margin = 9999, 9999 * big, big, big, big, -0.9876
    e.lastSold, e.lastReturned, e.sold, e.cost, e.profit, e.est = { price = big }, { price = big }, 999, big, -99 * big,
      true
  end
  ns.ControlSet("flowShow", "all")
  local width = 0
  for _, key in ipairs(order) do width = width + main.headers[key]._w end
  assert(width + main.headers.favorite._w <= 810, "Flow's columns run past the list: " .. width)
  assert(Rows()[1].cells.cost._text:find("^123"), "the gold-sized rows aren't the ones shown")
  for _, w in ipairs(Rows()) do
    for _, key in ipairs(order) do
      local cell = w.cells[key]
      assert(key == "name" or cell:GetStringWidth() <= cell._w, "Flow's " .. key .. " is cut: " .. cell._text)
    end
  end
  ns.FlowChanged()
  ns.ControlSet("flowShow", "all")
  -- Period: the totals follow it, Reset sets it back.
  ns.ControlSet("flowDays", 7)
  local week = ns.Flow({ days = 7 })
  assert(Saved("flowDays") == 7 and main.reset._shown, "the period isn't kept, or Reset doesn't show")
  assert(main.status._text:find(money(week.net), 1, true), "Net isn't the week's: " .. main.status._text)
  Click(main.reset)
  assert(Saved("flowDays") == false and not main.reset._shown, "Reset left the period")
  assert(main.status._text:find(money(ns.Flow().got), 1, true), "Sold for isn't everything's")
  -- Show.
  for show, test in pairs({ sold = function(e) return e.sold > 0 end, stock = function(e) return e.stock > 0 end }) do
    ns.ControlSet("flowShow", show)
    assert(#Rows() > 0, "Show " .. show .. " lists nothing")
    for _, w in ipairs(Rows()) do assert(test(w.e), "Show " .. show .. " lists " .. w.e.name) end
  end
  ns.ControlSet("flowShow", "all")
  -- Out of the flow and back in: Salt (bought and sold), then Lesser Magic Essence (only ever disenchanted).
  for _, item in ipairs({ { 4289, "Salt" }, { 10938, ns.Items[10938].n } }) do
    local itemID, name = item[1], item[2]
    local row = Find(name)
    assert(row, name .. " isn't listed")
    Click(row)
    assert(Visible(main.flowMark) and main.flowMark.text._text == L["Take out of the flow"], "no Take out on " .. name)
    Click(main.flowMark)
    assert(ns.FlowMarked(itemID) == false and not Find(name) and Detail():find(name, 1, true), name .. " isn't out")
    ns.ControlSet("flowShow", "out")
    row = Find(name)
    assert(row and row.e.out, name .. " isn't under Not in the flow")
    Click(row)
    assert(main.flowMark.text._text == L["Put in the flow"] and main.flowMark.state == "normal", "no Put in on " .. name)
    Click(main.flowMark)
    assert(ns.FlowMarked(itemID) == nil and not Find(name), name .. " isn't back in")
    ns.ControlSet("flowShow", "all")
    assert(Find(name), name .. " isn't listed again")
  end
  -- A right-click on the row does the same without selecting it: Salt out, then back in from Not in the flow.
  local function RightClick(row) row._scripts.OnClick(row, "RightButton") end
  RightClick(assert(Find("Salt"), "Salt isn't listed"))
  assert(ns.FlowMarked(4289) == false and not Find("Salt"), "a right-click didn't take Salt out")
  ns.ControlSet("flowShow", "out")
  RightClick(assert(Find("Salt"), "Salt isn't under Not in the flow"))
  assert(ns.FlowMarked(4289) == nil and not Find("Salt"), "a right-click didn't put Salt back in")
  ns.ControlSet("flowShow", "all")
  -- A pattern no recipe uses: put in, then taken out again, which leaves no mark.
  local pattern = ns.Items[252851].n
  ns.ControlSet("flowShow", "out")
  Click(assert(Find(pattern), "the pattern isn't under Not in the flow"))
  Click(main.flowMark)
  assert(ns.FlowMarked(252851) == true, "the pattern isn't put in")
  ns.ControlSet("flowShow", "all")
  Click(assert(Find(pattern), "the pattern isn't in the flow"))
  Click(main.flowMark)
  assert(ns.FlowMarked(252851) == nil and TiboCraftProfitDB.flowMarks == nil, "the pattern left a mark")
  -- A write-off of Earthroot (5 bought, none sold): asked, cancelled, asked again for more than there is, made, undone.
  local earthroot, entries = ns.Items[2449].n, #log
  local function Stock() return Find(earthroot).e.stock end
  Click(Find(earthroot))
  assert(main.flowWriteOff.state == "normal" and not Visible(main.flowUndo), "Earthroot can't be written off")
  Click(main.flowWriteOff)
  assert(Visible(main.flowCount) and main.flowCount._text == "5" and not Visible(main.flowMark), "not asked how many")
  Click(main.flowCancel)
  assert(not Visible(main.flowCount) and #log == entries, "Cancel didn't put the buttons back, or wrote off")
  Click(main.flowWriteOff)
  main.flowCount:SetText("9")
  main.flowCount:Commit()
  assert(main.flowCount._text == "5", "the count isn't kept to the stock: " .. main.flowCount._text)
  main.flowCount:SetText("2")
  Click(main.flowConfirm)
  assert(#log == entries + 1 and log[#log].w == 2449 and log[#log].n == 2 and Stock() == 3, "the write-off isn't made")
  assert(main.status._text:find(money(ns.Flow().net), 1, true), "the write-off isn't in the status bar's net")
  Click(Find(earthroot))
  assert(Visible(main.flowUndo) and main.flowUndo.text._text:find("(2)", 1, true), "no Undo")
  Click(main.flowUndo)
  assert(#log == entries and Stock() == 5 and not Visible(main.flowUndo), "the write-off isn't undone")
  main.search:SetText("")
  -- Typed, the list waits for the pause; text set by code (Find) is drawn at once.
  local before = #Rows()
  main.search._text = earthroot
  Script(main.search, "OnTextChanged", true)
  assert(#Rows() == before, "the search redrew before typing paused")
  S.Drain()
  assert(Row(earthroot) and #Rows() < before, "the search didn't redraw once typing paused")
  main.search:SetText("")
  -- Not in the flow and a write-off asked, every handler.
  Click(Find(earthroot) or Rows()[1])
  ns.ControlSet("flowShow", "out")
  Exercise("main window, Flow, Not in the flow", { main })
  Click(main.tabs[3])
  ns.ControlSet("flowShow", "all")
  Click(Find(earthroot))
  Click(main.flowWriteOff)
  Exercise("main window, Flow, a write-off asked", { main })
  Clean()
  main.search:SetText("")
  Click(main.tabs[3])
  -- Nothing sold in the last 7 days, 40 days on.
  local clock = time
  time = function() return clock() + 40 * 86400 end
  ns.FlowChanged()
  ns.ControlSet("flowShow", "sold")
  ns.ControlSet("flowDays", 7)
  assert(#Rows() == 0 and Detail():find(string.format(L["Nothing sold in the last %d days"], 7), 1, true),
    "the details don't say nothing sold in the period")
  time = clock
  -- Before recording began.
  TiboCraftProfitDB.flow["Testrealm-Alliance"] = nil
  ns.FlowChanged()
  ns.ControlSet("flowDays", false)
  assert(#Rows() == 0 and main.status._text == L["Recording starts at your next login."]
    and Detail():find(L["Not recording yet"], 1, true), "before recording, the tab doesn't say so")
  TiboCraftProfitDB.flow["Testrealm-Alliance"] = log
  ns.FlowChanged()
  ns.ControlSet("flowShow", "all")
  Click(main.tabs[1])
end) end
-- The columns a player chose: shown or hidden, kept both ways; those that start hidden still show in Disenchant from
-- AH; with every one on, no row is wider than the list.
Run("the columns chosen in Settings", function()
  local hide = TiboCraftProfitDB.hideColumns
  local function Shown(key) return main.headers[key]._shown end
  local function Width()
    local width = 0
    for key, header in pairs(main.headers) do
      if header._shown then width = width + header._w end
      assert(not header.col.batch or header._w >= 50, key .. " is cut to " .. tostring(header._w))
    end
    return width
  end
  TiboCraftProfitDB.hideColumns = { cost = false, stock = true }
  ns.ControlSet("batch", "spend")
  assert(Shown("cost") and not Shown("stock") and not Shown("revenue"), "the choice isn't kept")
  TiboCraftProfitDB.hideColumns = nil
  ns.ControlSet("filter", 6)
  assert(Shown("cost") and Shown("revenue"), "Disenchant from AH has no prices")
  SlashCmdList.TIBOCRAFTPROFIT("config")
  local layout = Panel().pages[4]
  Click(layout.button)
  Click(Button(layout, "Show everything"))
  Click(main.settings)
  for _, filter in ipairs({ 3, 5 }) do -- Known by my characters, All recipes
    ns.ControlSet("filter", filter)
    for _, key in ipairs({ "cost", "revenue", "seconds", "yellow", "crafts" }) do assert(Shown(key), key .. " isn't shown") end
    assert(Width() + 20 == 810, "the row is " .. Width() + 20 .. " wide") -- 20: the star's, which has no title
    assert(main.headers.name._w >= 170, "the name is cut to " .. main.headers.name._w)
  end
  ns.ControlSet("filter", 2)
  ns.ControlSet("batch", "crafts")
  TiboCraftProfitDB.hideColumns = hide
end)
-- Every part of a recipe's details hidden on its own (ns.DetailParts): its own line or figure goes.
Run("the parts of the details", function()
  local L, id = ns.L, S.tailoring[3]
  local function Text()
    local d = ns.RecipeDetails(id, "auction", 5)
    local text = {}
    for _, row in ipairs(d.summary) do text[#text + 1] = row[1] end
    return table.concat(text, "\n") .. "\n" .. table.concat(d.lines, "\n")
  end
  local all = Text()
  local SAYS = { confidence = L["Confidence"], cost = L["Cost per craft: %s"]:match("^[^%%]+"),
    profit = L["Sells for"] .. "\n", goldh = L["Gold per hour"], sells = L["Sells for"] .. "\n",
    unsold = L["If it doesn't sell"], sell = L["Will it sell?"], materials = L["Materials, per craft%s%s"]:match("^[^%%]+") }
  local function Check(key)
    TiboCraftProfitDB.hideDetails = { [key] = true }
    local text = Text()
    if SAYS[key] and not BARE then
      assert(all:find(SAYS[key], 1, true), "the details don't say " .. SAYS[key])
      assert(not text:find(SAYS[key], 1, true), key .. " is hidden and still there")
    end
  end
  for _, part in ipairs(ns.DetailParts) do
    Check(part[1])
    for _, sub in ipairs(part[3] or {}) do Check(sub[1]) end
  end
  TiboCraftProfitDB.hideDetails = nil
end)
for _, mode in ipairs({ "spend", "earn", "best" }) do
  Run("batch " .. mode, ns.ControlSet, "batch", mode)
  Exercise("main window, batch " .. mode, { main })
end
Run("filter Disenchant from AH", ns.ControlSet, "filter", 6)
Run("the list's top on Disenchant from AH", SameTop, "Disenchant from AH")
Exercise("main window, Disenchant from AH", { main })
-- Recipes to resell: no row is wider than the list, its details are the selected one's, and turning to another filter
-- lets go of it; with the NPC database and without.
for _, off in ipairs({ false, true }) do
  local what = "Recipes to resell" .. (off and ", no NPC database" or "")
  Run("filter " .. what, function()
    TiboCraftProfitDB.off = off and { QuestieDB = true } or nil
    ns.IntegrationChanged()
    Click(main.tabs[1]) -- the last round clicked every tab
    main.search:SetText("")
    ns.ControlSet("filter", 7)
    local width, rows = 0, 0
    for _, header in pairs(main.headers) do if header._shown then width = width + header._w end end
    assert(width + 20 <= 810, "the row is " .. width + 20 .. " wide")
    assert(main.headers.name._w >= 170, "the name is cut to " .. main.headers.name._w)
    for _, w in ipairs(S.all) do
      if w._frame and w._parent == main and w.cells and w.e and w._shown then
        rows = rows + 1
        if rows == 1 then Click(w) end
      end
    end
    assert((rows == 0) == BARE, rows .. " recipes to resell")
    -- Sorted by a stock each kind of: limited, none, no limit, unknown.
    local first = not off and ns.VendorRecipes()[1]
    if first then
      S.Visit(101, { first.itemID, 5, 2 }, { 159, 5, -1 })
      S.Visit(105, { 159, 5, -1 })
      for _ = 1, 2 do Click(main.headers.stock) end
      -- The Listed column, shown from Options, sorted both ways; still within the list.
      TiboCraftProfitDB.resellListed = true
      ns.Refresh()
      S.Drain()
      for _ = 1, 2 do Click(main.headers.crafts) end
      width = 0
      for _, header in pairs(main.headers) do if header._shown then width = width + header._w end end
      assert(main.headers.crafts._shown and main.headers.crafts.text._text == ns.L["Listed"], "no Listed column")
      assert(width + 20 <= 810 and main.headers.name._w >= 170, "the row doesn't fit with Listed")
      TiboCraftProfitDB.resellListed = nil
      ns.Refresh()
      S.Drain()
      -- Show on the map: for a recipe with a vendor on one, off for the rest, gone on other lists.
      for _, e in ipairs((ns.VendorRecipes())) do
        for _, w in ipairs(S.all) do
          if w._frame and w._parent == main and w.cells and w._shown and w.e and w.e.key == e.key then Click(w) break end
        end
        if ns.VendorStop(e.vendors) and main.pin.state ~= "disabled" then break end
      end
      -- The icons' tooltips: a row's, whose click is the row's, and the details'.
      local shown
      local hyperlink = GameTooltip.SetHyperlink
      GameTooltip.SetHyperlink = function(_, link) shown = link end
      for _, w in ipairs(S.all) do
        if w.iconButton and w._shown and w.e then
          w.iconButton._scripts.OnEnter(w.iconButton)
          assert(shown == "item:" .. w.e.itemID, "a row's icon shows " .. tostring(shown))
          break
        end
      end
      shown = nil
      main.detailIconButton._scripts.OnEnter(main.detailIconButton)
      assert(shown, "the details' icon shows nothing")
      GameTooltip.SetHyperlink = hyperlink
      S.pins = {}
      local printed = #S.printed
      Click(main.pin)
      assert(main.pin._shown and #S.pins == 2, "the vendor isn't marked on the map")
      assert(#S.printed == printed and main.detail._text:find(ns.L["Marked %s on the map: %s."]:match("^[^%%]+"), 1, true),
        "the details don't say the vendor is marked")
      -- The vendor's window: the mark on the one that pays, on the second page's first slot; none on the buyback tab.
      do
        local slot = CreateFrame("Button", "MerchantItem1ItemButton", UIParent)
        _G.MerchantItem1ItemButton = slot
        MerchantFrame = { page = 2 }
        local ids = GetMerchantItemID
        GetMerchantItemID = function(i) return i == 11 and first.itemID or nil end
        local function Mark()
          local shown
          for _, w in ipairs(S.all) do
            if w._parent == slot and w._kind == "FontString" then shown = w:GetText() end
          end
          return shown or ""
        end
        ns.MarkVendorRecipes()
        assert(Mark():find("^%+%d"), "no mark on a recipe that pays: " .. Mark())
        ns.MarkVendorRecipes(true)
        assert(Mark() == "", "a mark on the buyback tab")
        ns.MarkVendorRecipes()
        MerchantFrame.page = 1
        ns.MarkVendorRecipes()
        assert(Mark() == "", "a mark left on another page's item")
        -- One that doesn't pay: marked when the vendor has few, with a "?" without an auction price.
        local info, plain, left = GetMerchantItemInfo, nil, 2
        for itemID in pairs(ns.PatternItems()) do if not S.Price(itemID) then plain = itemID break end end
        GetMerchantItemID = function() return plain end
        GetMerchantItemInfo = function() return "", nil, 5, 1, left end
        ns.MarkVendorRecipes()
        assert(Mark() == "?", "no mark on one of a few: " .. Mark())
        left = -1
        ns.MarkVendorRecipes()
        assert(Mark() == "", "a mark on one with no limit that doesn't pay")
        GetMerchantItemInfo = info
        GetMerchantItemID, MerchantFrame, MerchantItem1ItemButton = ids, nil, nil
      end
      -- The trips, sorted by; a route to the selected one, then through two ticked by a right-click and by the tick.
      S.Drain()
      Click(main.headers.seconds)
      local listed = {}
      for _, w in ipairs(S.all) do
        if w._frame and w._parent == main and w.cells and w._shown and w.e and w.e.stop then table.insert(listed, w) end
      end
      assert(listed[1].e.seconds, "no trip")
      S.routes = {}
      Click(main.route)
      S.Drain()
      listed[1]._scripts.OnClick(listed[1], "RightButton")
      Click(listed[#listed].star)
      Click(main.tickAll) -- the rest, then none, then the same two
      assert(main.route.text:GetText():find("%d%d") and main.tickAll._alpha == 1,
        "not all ticked")
      Click(main.tickAll)
      assert(main.route.text:GetText() == ns.L["Take me there"], "some still ticked")
      for _, i in ipairs({ 1, #listed }) do Click(listed[i].star) end
      Click(main.route)
      S.Drain()
      assert(#S.routes == 2, "no route: " .. #S.routes)
      assert(main.detail:GetText():find("1.", 1, true) and not main.detailTitle._shown, "the details don't have the route")
      Click(listed[1])
      assert(main.detailTitle._shown, "the route stays over the recipe picked")
      assert(main.route.text:GetText():find("2"), "the button says " .. main.route.text:GetText())
      TiboCraftProfitDB.off = { ShortestPathForever = true }
      ns.IntegrationChanged()
      ns.ControlSet("filter", 7)
      assert(not main.route._shown and not main.headers.seconds._shown and main.headers.cost._shown,
        "a trip without the travel addon")
      TiboCraftProfitDB.off = nil
      ns.IntegrationChanged()
      ns.ControlSet("filter", 2)
      assert(not main.route._shown and not main.tickAll._shown, "the route buttons are on another list")
      assert(not main.pin._shown, "the map button is on another list")
      ns.ControlSet("filter", 7)
    end
    if main.tabs[2]._shown then -- the Crafts tab's only
      Click(main.tabs[2])
      assert(Saved("filter") ~= "resell", "the Disenchant tab lists recipes to resell")
      Click(main.tabs[1])
      ns.ControlSet("filter", 7)
    end
  end)
  Run("the list's top on " .. what, SameTop, what)
  Exercise("main window, " .. what, { main })
end
Run("another filter after Recipes to resell", function()
  TiboCraftProfitDB.off = nil
  ns.IntegrationChanged()
  ns.ControlSet("filter", 6)
end)
-- Another size for every Tibo window; a drag's place is kept by the kit.
Run("scale and place", function()
  assert(TiboKit.SetWindowScale(80) and TiboKit.WindowScale() == 0.8, "the size wasn't set")
  main._scripts.OnDragStop(main)
  local at = TiboKitDB.windows.TiboCraftProfitWindow
  assert(at and at[1], "its place wasn't kept")
end)
Run("timers", S.Drain)

-- The settings panel, docked beside the main window: each page's controls on their own, since a click on another
-- page's button or on the panel's close button hides them; then the window with the panel.
Run("open /tcp config", SlashCmdList.TIBOCRAFTPROFIT, "config")
local panel = Button(main, "Prices")._parent
assert(panel._shown and #panel.pages == 5, "the settings panel didn't open with its five pages")
-- The kit's Look card, on General, shows the theme in use (the panel draws its cards when it opens).
Run("the Look card's theme", function()
  local general
  for _, page in ipairs(panel.pages) do if page.key == "general" then general = page end end
  general.button._scripts.OnClick(general.button, "LeftButton")
  local want = kit.L[TiboKit.Theme()]
  for _, w in ipairs(S.all) do
    if w._frame and w.state and w.text and w.text._text == want and Inside(w, { general }) then
      assert(w.state == "active", "the " .. want .. " button isn't lit")
      return
    end
  end
  error("no " .. tostring(want) .. " button")
end)
for _, page in ipairs(panel.pages) do
  Run("page " .. page.key, page.button._scripts.OnClick, page.button, "LeftButton")
  assert(page._shown, "page " .. page.key .. " didn't show")
  Exercise("settings, " .. page.key, { page })
end
Exercise("main window with its settings", { main, panel })
Run("delete its shopping lists", function()
  if BARE then
    ns.AskDeleteLists() -- (no auction addon: says there are none)
    return
  end
  S.lists["Profit: Old Recipe"] = {}
  ns.AskDeleteLists()
  assert(S.popups[#S.popups] == "TIBOCRAFTPROFIT_DELETE_LISTS", "deleting the lists doesn't ask first")
  StaticPopupDialogs.TIBOCRAFTPROFIT_DELETE_LISTS.OnAccept()
  assert(#ns.OwnLists() == 0, "its shopping lists aren't deleted")
  ns.AskDeleteLists()
end)
Run("forget saved auctions", function() StaticPopupDialogs.TIBOCRAFTPROFIT_FORGET_MARKET.OnAccept() end)

-- /tcp path, the debug and export text window, the changelog again, and /tcp rested (TiboKit's window).
Run("open /tcp path", SlashCmdList.TIBOCRAFTPROFIT, "path")
Exercise("path", { TiboCraftProfitPathWindow })
-- SkillUp saying its answers changed (its Subscribe): pattern sources read again, and the open path drawn again.
Run("SkillUp's answers changed", function()
  local api, spellID = SkillUpForever.API, nil
  for _, id in ipairs(S.Keys(ns.Recipes, function(_, r) return r.ri and not r.w end)) do spellID = spellID or id end
  local sources, professions = api.RecipeSources, api.Professions
  assert(S.craftingChanged, "TiboCraftProfit didn't subscribe to SkillUp")
  local before = table.concat(ns.PatternWhere(spellID), "; ")
  api.RecipeSources = function() return { vendors = { { name = "Vendor Two" } } } end
  assert(table.concat(ns.PatternWhere(spellID), "; ") == before, "pattern sources aren't kept")
  SlashCmdList.TIBOCRAFTPROFIT("path")
  local help = TiboCraftProfitPathWindow.help._text
  api.Professions = function(...) -- the crafting profession five points on
    local list = {}
    for k, entry in ipairs(professions(...)) do
      local copy = {}
      for key, v in pairs(entry) do copy[key] = v end
      if k == 2 then copy.rank = copy.rank + 5 end
      list[k] = copy
    end
    return list
  end
  S.craftingChanged({ professions = true })
  assert(ns.PatternWhere(spellID)[1] == "Vendor: Vendor Two", "pattern sources weren't read again")
  assert(TiboCraftProfitPathWindow.help._text ~= help, "the open path wasn't drawn again")
  api.RecipeSources, api.Professions = sources, professions
  S.craftingChanged({ professions = true })
end)
-- The ledger addon logging more (Ledger.OnChange): your last sale read again within its minute.
if not BARE then Run("the ledger logging more", function()
  local itemID = 2589
  local before = ns.YourAuctions(itemID)
  local sale = { time = S.NOW, invoiceType = "seller", itemName = (GetItemInfo(itemID)), count = 1, value = 777,
    consignment = 39, source = { realm = "Testrealm", faction = "Alliance", character = "Tester" } }
  table.insert(S.journal.Invoices, sale)
  assert(ns.YourAuctions(itemID) == before, "your auctions aren't kept")
  S.Bus("LogsUpdated")
  local mine = ns.YourAuctions(itemID)
  assert(mine and mine.sold and mine.sold.price == 777 and mine.sold.time == S.NOW, "the new sale wasn't read")
  table.remove(S.journal.Invoices)
  S.Bus("LogsUpdated")
end) end
for _, command in ipairs({ "debug", "export", "changelog", "rested 2" }) do
  Run("open /tcp " .. command, SlashCmdList.TIBOCRAFTPROFIT, command)
end
Exercise("text window", { TiboCraftProfitTextWindow })
-- The minimap button: its handlers; a drag saves its place as LibDBIcon did (degrees, 225 down and left), not while
-- locked; /tcp minimap hides it and shows it again.
Exercise("minimap button", { TiboCraftProfitMinimapButton })
Run("minimap button drag", function()
  local button, settings = TiboCraftProfitMinimapButton, TiboCraftProfitDB.minimap
  local function Drag()
    button._scripts.OnDragStart(button)
    button._scripts.OnUpdate(button, 0.1)
    button._scripts.OnDragStop(button)
  end
  settings.minimapPos = 10
  Drag()
  assert(math.abs(settings.minimapPos - 225) < 1e-9, "dragged to " .. tostring(settings.minimapPos))
  settings.lock, settings.minimapPos = true, 10
  Drag()
  assert(settings.minimapPos == 10, "dragged while locked")
  settings.lock = nil
  SlashCmdList.TIBOCRAFTPROFIT("minimap")
  assert(settings.hide and not button._shown, "/tcp minimap didn't hide it")
  SlashCmdList.TIBOCRAFTPROFIT("minimap")
  assert(not settings.hide and button._shown, "/tcp minimap didn't show it again")
end)
Exercise("changelog again", { TiboCraftProfitChangelogWindow })
-- Whatever else is shown.
Exercise("everything shown", nil)
Run("timers", S.Drain)

-- Texts outside the windows, each through its format: the chat commands' answers, item tooltips (Shift held and
-- not), and the popup after a disenchant the data didn't predict (/tcp testdisenchant makes any one so).
for _, command in ipairs({ "help", "top", "top 5 tailoring", "top 3 nothing", "linen", "no such recipe", "tooltip",
  "tooltip", "testdisenchant" }) do
  Run("/tcp " .. command, SlashCmdList.TIBOCRAFTPROFIT, command)
end
Run("item tooltips", function()
  local tip = GameTooltip
  tip.AddDoubleLine = function() end -- the game's, which the mock lacks
  for _, shift in ipairs({ false, true }) do
    IsShiftKeyDown = function() return shift end
    for itemID in pairs(ns.Items) do
      tip.GetItem = function() return "", "item:" .. itemID .. ":0" end
      tip._scripts.OnTooltipSetItem(tip)
    end
  end
  IsShiftKeyDown = function() return false end
end)
Run("disenchant popup", function()
  local itemID, shown = ns.Recipes[S.tailoring[1]].m[1], nil
  StaticPopup_Show = function(name, text) shown = string.format(StaticPopupDialogs[name].text, text) end
  GetLootSourceInfo = function() return "Item-0-0-0" end
  C_Item.GetItemIDByGUID = function() return itemID end
  GetNumLootItems = function() return 1 end
  GetLootSlotLink = function() return "item:10940" end
  GetLootSlotInfo = function() return nil, nil, 3 end
  S.Fire("UNIT_SPELLCAST_SUCCEEDED", "player", nil, 13262)
  S.Fire("LOOT_READY")
  assert(shown, "no popup after the test disenchant")
end)
-- The "what's new" notes: the Spanish of each version as many as the English.
Run("changelog's Spanish", function()
  for _, entry in ipairs(ns.Changelog) do
    local spanish = ns.ChangelogSpanish[entry[1]]
    assert(spanish and #spanish == #entry[2], "version " .. entry[1] .. " has " .. (spanish and #spanish or 0) ..
      " notes in Spanish, " .. #entry[2] .. " in English")
  end
end)
if LOCALE == "esES" then
  Run("Spanish shown", function()
    assert(main.tabs[1].text._text ~= "Crafts", "the Crafts tab is in English")
  end)
end

-- No widget from a game template: they are what the kit replaces.
for _, w in ipairs(S.all) do
  if w._template then Fail("template", (w._name or w._kind) .. " is made from " .. w._template) end
end

local count = 0
for _ in pairs(widgets) do count = count + 1 end
for _, err in ipairs(errors) do io.write(err, "\n\n") end
io.write(string.format("ui smoke (%s%s): %d handlers run on %d widgets, %d errors\n", BARE and "bare, " or "",
  LOCALE, fired, count, #errors))
local bareOk = true
if not arg[1] then
  local status = os.execute("luajit tools/ui_smoke.lua bare")
  bareOk = status == 0 or status == true
end
os.exit(#errors == 0 and bareOk and 0 or 1)
