-- Development tool, not part of the addon: loads TiboKit, TiboHub and TiboCraftProfit as the game does (.toc order)
-- against the widget mock and the stand-ins of tools/stubs.lua, opens every window and view, and runs every hover,
-- click, drag, scroll and text handler of every widget shown, and the chat commands; resizes every window with its
-- grip. Exits non-zero on any error. From TiboCraftProfit/, with LuaJIT:
--   luajit tools/ui_smoke.lua [locale]       the client's language, enUS by default; esES runs every window in Spanish
--   luajit tools/ui_smoke.lua bare [locale]  without Auctionator, AHledger and Journalator (no prices, no auction
--                                            house services, no sales, no ledger), and with window sizes saved
--                                            before; a run without arguments runs this one too, as a second process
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
-- read; a column the player hid, and the page the settings were left on, still kept. And the Upgrades view left open,
-- with its sort and a filter, which open as Crafts with Crafts' sort.
TiboCraftProfitDB.hideControls = { craftMode = false, search = true, profitable = true, confident = true }
TiboCraftProfitCharDB.window = { filter = "known", filtersFolded = true, advancedOpen = true, sortKey = "gain",
  tab = "upgrades", sorts = { crafts = { "cost", false }, upgrades = { "gain", false } }, upChar = "Altone" }
TiboCraftProfitDB.hideColumns, TiboCraftProfitDB.settingsPage = { margin = true }, "layout"
-- The bare run starts with sizes the player gave the windows before, as a reload reads them: each window is made at
-- its own (checked under "Resizing"). They fit the screen at the scale above: the main window's width is its least.
if BARE then
  TiboKitDB = { sizes = { TiboCraftProfitWindow = { 1178, 500 }, TiboCraftProfitPathWindow = { 700, 400 },
    TiboCraftProfitChangelogWindow = { 360, 250 } } }
end
assert(Run("login", S.Login, "TiboCraftProfit"))
Run("the old window size handed to TiboKit", function()
  assert(TiboKit.WindowScale() == 1.2 and TiboCraftProfitDB.scale == nil, "TiboKit's scale is " .. TiboKit.WindowScale())
end)
Run("the Upgrades view's gear gains an older save kept, dropped", function() -- tools/stubs.lua's Altone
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
-- An unlearned profession's recipes (Mining, here Smelt Iron), dropped by a read that finds other professions; kept by
-- one that finds none, which may be a skill list not loaded yet.
Run("an unlearned profession's recipes dropped", function()
  local SMELT_IRON, known = 3307, TiboCraftProfitCharDB.known
  assert(ns.Recipes[SMELT_IRON].p == "Mining", "Smelt Iron isn't Mining in the data")
  known.Mining = { [SMELT_IRON] = true }
  C_SkillInfo = { GetNumSkillLines = function() return 1 end, GetSkillLineInfo = function()
    return { name = "Berufe", isHeader = true, isCollapsed = false }
  end }
  S.Fire("SKILL_LINES_CHANGED")
  assert(known.Mining, "a read that found no profession dropped Mining's recipes")
  C_SkillInfo = S.SkillInfo()
  S.Fire("SKILL_LINES_CHANGED")
  C_SkillInfo = nil
  assert(known.Mining == nil and ns.IsKnown(SMELT_IRON) ~= true, "Mining's recipes kept after unlearning it")
  assert(known.Tailoring and known.Enchanting and TiboCraftProfitCharDB.skills.Tailoring == 125,
    "the professions still had were dropped")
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

-- The main window and each view.
Run("open /tcp", SlashCmdList.TIBOCRAFTPROFIT, "")
local main = TiboCraftProfitWindow
if BARE then
  Run("the window says a price addon is needed", function()
    local want = string.format(ns.L["No auction price addon is loaded: install %s, which TiboCraftProfit takes every " ..
      "price from."], "Auctionator") -- the first price provider registered, named while none is loaded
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
-- The same place for the control line and the list in every view, and the window as tall: kept from the first
-- view shown.
local top, height
local function SameTop(what)
  local row = main.headers.name._points[#main.headers.name._points].y -- the last SetPoint
  top, height = top or row, height or main._h
  assert(row == top and main._h == height and Visible(main.bar) and Visible(main.search),
    what .. ": the list's top, the window's height or the control line changed")
end
local function Click(button) button._scripts.OnClick(button, "LeftButton") end
-- View, the header's drop-down (UI.lua's VIEWS): its list is the kit's menu, opened by a click, a row per view
-- offered, its value the view's key. Every view is reached through it, as a player does.
local VIEWS = { "advice", "crafts", "cooldowns", "disenchant", "deals", "resell", "flow" }
local function ViewMenu()
  local function Open()
    for _, w in ipairs(S.all) do if w._frame and w.rows and w.owner == main.view and w._shown then return w end end
  end
  if not Open() then Click(main.view) end
  return Open() or error("View didn't open its list")
end
local function Offered() -- the views View lists, in order, its list closed again
  local keys = {}
  for _, row in ipairs(ViewMenu().rows) do if row._shown then keys[#keys + 1] = row.value end end
  TiboKit.CloseMenu()
  return table.concat(keys, " ")
end
local function Offers(key) return (" " .. Offered() .. " "):find(" " .. key .. " ", 1, true) ~= nil end
local function View(key) -- picks the view in View's list
  for _, row in ipairs(ViewMenu().rows) do if row._shown and row.value == key then Click(row) return end end
  TiboKit.CloseMenu()
  error("View doesn't offer " .. key .. ": " .. Offered())
end
local function ViewText() return main.view.text._text end -- what the closed drop-down says
for _, key in ipairs(VIEWS) do
  main:Show()
  if Offers(key) then
    Run("view " .. key, View, key)
    Run("timers", S.Drain)
    Run("the list's top on " .. key, SameTop, key)
    Exercise("main window, " .. key, { main })
    TiboKit.CloseMenu() -- Exercise clicks View too
  end
end
main:Show()
Run("view crafts", View, "crafts")
-- What to do: the best one under its own title and selected, its steps in the details; another picked stays while the
-- list redraws, and the best is on top whatever the sort; a new goal goes back to the best.
if not BARE then Run("What to do", function()
  local L = ns.L
  TiboCraftProfitDB.adviceHidden = nil -- (Exercise right-clicked rows)
  View("advice")
  ns.ControlSet("adviceWho", "all")
  ns.ControlSet("adviceRate", false) -- (these prices make silver)
  local function Listed()
    local list = {}
    for _, w in ipairs(S.all) do
      if w._frame and w._parent == main and w.cells and w.e and w._shown then list[#list + 1] = w end
    end
    return list
  end
  local list = Listed()
  -- (the plan's rows on top, their total cost in its title and what they leave in its value)
  local title, planned, cost, leaves = list[1].e, 0, 0, 0
  for i = 2, #list do
    if list[i].e.header then break end
    planned, cost, leaves = planned + 1, cost + list[i].e.cost, leaves + list[i].e.expected
    assert(list[i].e.plan, "a row under the plan's title that isn't in it")
  end
  assert(title.header and planned > 1 and title.title:find(L["Your plan: do all of these, %s with the deposits"]:match("^[^%%]+"), 1, true)
    and math.abs(title.value - leaves) < 1 and cost <= ns.Money(), "no plan, or not its title, on top of the list")
  local best = list[2].e
  local function Steps()
    for _, title in ipairs(main.detailPools.titles) do
      if title.text._shown and (title.text._text or ""):find(L["What to do"], 1, true) == 1 then return true end
    end
  end
  assert(list[2]._selected ~= false and Steps(), "the best one's steps aren't in the details")
  assert(main.detailTitle._text:find(best.name, 1, true), "the details aren't the best one's")
  for _, row in ipairs(list) do -- every kind's details
    if not row.e.header then
      local name = row.e.name
      Click(row)
      assert(Steps() and main.detailTitle._text:find(name, 1, true), "no steps for " .. name)
    end
  end
  -- The day to make a craft goes over its reason here too, when it's a sure one.
  local day, confidence = ns.CraftTiming, ns.Confidence
  ns.CraftTiming = function() return { good = false, pct = 20, days = 14, right = 60 } end
  ns.Confidence = function() return 8, { "why" }, 0.9, 0.1 end
  local sure = {}
  for _, row in ipairs(Listed()) do
    if row.e.spellID and not row.e.header then
      Click(row)
      local tone = ns.AdviceVerdict(row.e).tone
      sure[tone] = true
      assert(((main.verdict.reason._text or ""):find(L["Better wait: its materials are dear"], 1, true) ~= nil)
        == (tone == "good"), "the day of " .. row.e.name .. ", " .. tone)
    end
  end
  assert(next(sure), "no craft in What to do to say its day")
  ns.CraftTiming, ns.Confidence = day, confidence
  -- What's doubtful is never the best, and comes after all that isn't, under a title that says why.
  local why
  assert(not best.doubt, "a doubtful one on top")
  for _, row in ipairs(Listed()) do
    if row.e.header then why = row.e.title
    elseif row.e.doubt then assert(why == L["Doubtful: %s"]:format(row.e.doubt), "a doubtful one with no title")
    else assert(not why:find(L["Doubtful: %s"]:match("^[^%%]+"), 1, true), "a good one among the doubtful") end
  end
  -- The total profit in the list and the details, and the kinds and limits of the Filters page.
  local total
  for _, tile in ipairs(main.detailPools.tiles or {}) do
    for _, piece in pairs(tile) do if type(piece) == "table" and piece._text == L["Total profit"] then total = true end end
  end
  assert(total and main.headers.profit, "no total profit in the details")
  -- (its % beside it, and the gold an hour in a column of its own)
  assert(main.headers.margin.text:GetText() == "%" and main.headers.crafts.text:GetText() == L["Gold/h"], "no % or no gold an hour")
  for _, row in ipairs(Listed()) do
    local e = row.e
    if not e.header and e.cost > 0 then
      local shown = row.cells.margin:GetText():match("|cff%x%x%x%x%x%x(%-?%d+)%%")
      assert(tonumber(shown) == math.floor(e.profit / e.cost * 100 + 0.5), "another % than its total profit's: " .. e.name)
    end
  end
  for key, kind in pairs({ adviceCraft = "craft", adviceDisenchant = "disenchant", adviceDeal = "deal",
      adviceResell = "resell", adviceLearn = "learn" }) do
    ns.ControlSet(key, false)
    for _, row in ipairs(Listed()) do assert(row.e.kind ~= kind, kind .. " still listed when off") end
    ns.ControlSet(key, true)
  end
  -- (the recipes to raise a profession for keep no limit: counted apart; the limits say what they leave out)
  local function Count(kind)
    local n = 0
    for _, row in ipairs(Listed()) do if not row.e.header and (row.e.kind == "goal") == (kind == "goal") then n = n + 1 end end
    return n
  end
  local function Said(text)
    for _, row in ipairs(Listed()) do if row.e.header and row.e.title:find(text, 1, true) then return true end end
  end
  ns.ControlSet("adviceRaise", true)
  assert(Count("goal") > 0 and Said(L["Worth raising a profession or getting the recipe for"]), "no recipe to raise a profession for, or no title")
  for _, row in ipairs(Listed()) do
    if row.e.kind == "goal" then Click(row) assert(main.detailTitle._text:find(row.e.name, 1, true), "a goal's details") break end
  end
  ns.ControlSet("adviceRaise", false)
  assert(Count("goal") == 0, "goals still listed when off")
  -- (the watch list's button, by these choices, says what it did in the details)
  Click(main.watchButton)
  S.Drain()
  assert(Visible(main.watchButton) and ((main.detail._text or ""):find("TiboCraftProfit: " .. L["watch"], 1, true)
    or main.detail._text:find(L["Nothing to watch: no recipe would pay at the lowest prices of the last days, with these choices."], 1, true)),
    "the watch list says nothing: " .. (main.detail._text or ""))
  assert(not Visible(main.jobsGo) and not Visible(main.jobAdd), "the jobs' buttons on the watch list")
  -- (a row's cross hides it, a right-click does nothing; the line's button lists the hidden, one the list hasn't now too)
  do
    local function Has(key) for _, row in ipairs(Listed()) do if row.e.key == key then return row end end end
    local first
    for _, row in ipairs(Listed()) do first = first or not row.e.header and row end
    local key = first.e.key
    first._scripts.OnClick(first, "RightButton")
    assert(Has(key) and not ns.IsFavorite(key), "a right-click hid it, or made it a favorite")
    assert(first.star._shown and not main.hiddenButton._shown, "no cross, or a button with nothing hidden")
    Click(first.star)
    assert(not Has(key) and main.hiddenButton._shown, "not hidden, or nowhere to see it")
    TiboCraftProfitDB.adviceHidden["farm:Nowhere"] = true
    Click(main.hiddenButton)
    assert(main.hiddenButton.text:GetText():find("2") and Has(key) and #Listed() == 3, "not the two hidden")
    Click(assert(Has("farm:Nowhere"), "one that doesn't pay isn't listed"))
    assert(main.detailTitle._text == "Nowhere", "no details")
    Click(Has("farm:Nowhere").star)
    Click(Has(key).star)
    assert(Has(key) and not main.hiddenButton._shown and #Listed() > 3, "not back in the list with nothing hidden")
  end
  local all = Count()
  ns.ControlSet("adviceRate", 5)
  assert(Said(L["%d more under your limits in Filters; the best leaves %s"]:match("%%d(.-)%%s")), "what the limits leave out isn't said")
  for _, row in ipairs(Listed()) do assert(row.e.header or row.e.hourly >= 50000, "under the least gold an hour") end
  ns.ControlSet("adviceRate", false)
  ns.ControlSet("adviceLeast", 0.1)
  for _, row in ipairs(Listed()) do assert(row.e.header or row.e.expected >= 1000, "under the least on average") end
  ns.ControlSet("adviceLeast", false)
  ns.ControlSet("adviceMargin", 1000)
  assert(Count() < all, "the least profit in % leaves nothing out")
  for _, row in ipairs(Listed()) do assert(row.e.header or row.e.profit >= 10 * row.e.cost, "under the least profit in %") end
  ns.ControlSet("adviceMargin", false)
  ns.ControlSet("adviceSure", 5)
  for _, row in ipairs(Listed()) do assert(row.e.header or row.e.confidence >= 5, "under the least Confidence") end
  ns.ControlSet("adviceSure", false)
  Click(Listed()[4])
  local picked = Listed()[4].e.name
  Click(main.headers.cost)
  assert(Listed()[2].e.key == best.key, "the best one left the top with another sort")
  assert(main.detailTitle._text:find(picked, 1, true), "the one picked was lost")
  for _, row in ipairs(Listed()) do -- a craft's shopping list, planned as shown
    if not row.e.header and not row.e.itemID then Click(row) Click(main.shopping) break end
  end
  assert(ns.planAll == nil, "still planning with every character after a draw")
  -- The ways that take no profession, each with its details, its switch and its Spanish or English title.
  local api, bags, me = Auctionator.API.v1, C_Container, ns.AllCharacters()[ns.MyName()]
  local bids, BID = ns.Bids, 900007
  ns.Bids = function() return { [BID] = { each = 1000, count = 1, cost = 1000, t = time() } } end
  local priceOf, ageOf, bargains, sell = api.GetAuctionPriceByItemID, api.GetAuctionAgeByItemID, ns.Bargains, ns.SellValue
  local FLIP, CHEAP, GOODS, BAG = 900001, 900003, 900005, 900006
  local each = { [FLIP] = 100000, [CHEAP] = 100000, [GOODS] = 900000, [BAG] = 3000000, [10938] = 30000, [10939] = 9000000 }
  api.GetAuctionPriceByItemID = function(who, id) return each[id] or priceOf(who, id) end
  api.GetAuctionAgeByItemID = function(who, id) return each[id] and 0 or ageOf(who, id) end
  ns.SellValue = function(id) return (id == CHEAP or id == BID) and 900000 or sell(id) end
  ns.Bargains = function()
    return { [FLIP] = { 100000, 1, 5000000, 1, t = time() }, [CHEAP] = { 100000, 1, 950000, 1, t = time() } }
  end
  local usual = ns.UsualPrice
  ns.UsualPrice = function(id) if id == FLIP then return 4000000 end return each[id] or usual(id) end
  TiboCraftProfitDB.merchant[GOODS] = { price = 100000, qty = 1, seen = time() }
  C_Container = { GetContainerNumSlots = function(bag) return bag == 0 and 1 or 0 end,
    GetContainerItemInfo = function() return { itemID = BAG, stackCount = 1, isBound = false, hyperlink = "item:900006" } end }
  me.farm = { Tanaris = { t = 1, s = 3600, c = 5000000, i = { [2589] = 40 } } }
  ns.ControlSet("adviceMax", "half")
  for key, kinds in pairs({ adviceFlip = "flip vendor", adviceConvert = "convert", adviceHave = "have", adviceFarm = "farm",
      adviceBid = "bid",
      adviceResell = "goods" }) do
    for kind in kinds:gmatch("%a+") do
      local function Find() -- scrolling to it
        local _, last = main.scroll:GetMinMaxValues()
        for offset = 0, last do
          main.scroll:SetValue(offset)
          for _, row in ipairs(Listed()) do if row.e.kind == kind then return row end end
        end
      end
      local row = assert(Find(), "no " .. kind)
      local e = row.e
      assert(e.gives and e.gives ~= "", kind .. " has no title")
      Click(row)
      assert(Steps() and main.detailTitle._text:find(e.name, 1, true), "no steps for " .. kind)
      ns.ControlSet(key, false)
      assert(not Find(), kind .. " still listed when off")
      ns.ControlSet(key, true)
      -- Hidden with its cross, listed alone by the line's button, and had back with its tick.
      Click(Find().star)
      assert(not Find(), kind .. " still listed when hidden")
      ns.ControlSet("adviceHidden", true)
      local shown = 0
      for _, row in ipairs(Listed()) do if not row.e.header then shown = shown + 1 end end
      assert(shown == 1, "not the hidden one alone")
      Click(Find().star)
      assert(Find(), kind .. " isn't back")
    end
  end
  View("flow") -- (from a list whose first row is a title)
  View("advice")
  ns.ControlSet("adviceMax", false)
  api.GetAuctionPriceByItemID, api.GetAuctionAgeByItemID, ns.Bargains, ns.SellValue = priceOf, ageOf, bargains, sell
  ns.Bids = bids
  ns.UsualPrice, TiboCraftProfitDB.merchant[GOODS], C_Container, me.farm = usual, nil, bags, nil
  ns.ClearCraftsCache()
  View("crafts")
  View("advice")
  ns.ControlSet("adviceMax", 1)
  for _, row in ipairs(Listed()) do assert(row.e.header or row.e.cost <= 10000, "over the most to spend") end
  ns.ControlSet("adviceMax", false)
  ns.ControlSet("adviceGoal", "profit")
  local top = Listed()
  for i = 5, #top do
    local a, b = top[i - 1].e, top[i].e
    assert(a.header or b.header or a.kind == "goal" or b.worth <= a.worth, "not by profit")
  end
  assert(main.detailTitle._text:find(top[2].e.name, 1, true), "a new goal didn't select its best")
  -- An oil whose dust is dear to buy, and cheap from gear: its details and shopping list as planned.
  local OIL, DUST = 25124, 10940
  local api, known = Auctionator.API.v1, TiboCraftProfitCharDB.known.Enchanting
  local auctionPrice, dear = api.GetAuctionPriceByItemID, { [DUST] = 90000, [ns.Recipes[OIL].m[1]] = 200000 }
  local chance, held = ns.SellChance, ns.UsualHeld -- (dear every day, and sold)
  ns.UsualHeld = function(id) return dear[id] or held(id) end
  ns.SellChance = function(_, _, why) table.insert(why, "sells") return 0.9 end
  api.GetAuctionPriceByItemID = function(who, id) return dear[id] or auctionPrice(who, id) end
  known[OIL] = true
  ns.ClearCraftsCache()
  main.search:SetText(ns.Recipes[OIL].n)
  ns.ControlSet("adviceWho", "all")
  local oil
  for _, row in ipairs(Listed()) do oil = oil or not row.e.header and row end
  assert(oil and oil.e.key == OIL and oil.e.extracted, "the oil's dust isn't got by disenchanting")
  Click(oil)
  local from
  for _, row in ipairs(main.detailPools.rows) do
    if row._shown ~= false and row.value and (row.value._text or ""):find(L["disenchanted"], 1, true) then from = true end
  end
  assert(Steps() and from, "the details don't say the dust is disenchanted")
  Click(main.shopping)
  local bought = table.concat(S.lists.TiboCraftProfit or {}, "\n")
  assert(bought ~= "" and not bought:find(ns.ItemName(DUST), 1, true), "the shopping list buys the dust: " .. bought)
  assert(ns.planDisenchant == nil, "still disenchanting for materials after a draw")
  api.GetAuctionPriceByItemID, known[OIL], ns.SellChance, ns.UsualHeld = auctionPrice, nil, chance, held
  ns.ClearCraftsCache()
  main.search:SetText("")
  ns.ControlSet("adviceGoal", "balanced")
  ns.ControlSet("adviceWho", "me")
  ns.ControlSet("adviceRate", 5)
  View("crafts")
end) end
-- The settings panel: the main window's child that holds the pages.
local function Panel()
  for _, w in ipairs(S.all) do if w._frame and w._parent == main and w.pages then return w end end
end
local function Saved(key) return TiboCraftProfitCharDB.window[key] end
-- The Shopping list button says what it did at the top of the recipe's alerts, under its verdict, until another row is
-- picked; nothing in chat.
if not BARE then Run("shopping list", function()
  local list = {}
  for _, w in ipairs(S.all) do
    if w._frame and w._parent == main and w.cells and w.e and w._shown then list[#list + 1] = w end
  end
  Click(list[1])
  Click(main.shopping)
  local said = ns.CreateShoppingList(list[1].e.spellID, 1)[1]:match("^%S+")
  assert(main.detailAlerts._text:find("^|cff%x+" .. said), "the details don't say the list is made: "
    .. main.detailAlerts._text)
  Click(list[2])
  assert(not main.detailAlerts._text:find("^|cff%x+" .. said), "another recipe's details still say the list is made")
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
  -- The page follows the view: Disenchant's has one more, Flow none (its filters are on its line),
  -- its button then disabled.
  Click(main.filters)
  local function Keys()
    local _, controls = ns.FilterPage()
    local keys = {}
    for i, c in ipairs(controls) do keys[i] = c.key end
    return table.concat(keys, " ")
  end
  assert(Keys() == "profitable skillUps confident", "Crafts has " .. Keys())
  if Offers("disenchant") then
    View("disenchant")
    assert(Keys() == "profitable skillUps confident deSure" and Row("One result only"), "Disenchant has " .. Keys())
    assert(select(1, ns.FilterPage()) == ns.L["Disenchant (crafted)"], "the page names " .. ns.FilterPage())
  end
  if Offers("deals") then
    View("deals")
    assert(Keys() == "" and select(1, ns.FilterPage()) == ns.L["Disenchant from the AH"],
      "Disenchant from the AH has " .. Keys() .. " on " .. ns.FilterPage())
  end
  if Offers("flow") then
    View("flow")
    assert(Keys() == "" and main.filters.state == "disabled", "Flow has filters on the Filters page")
    ns.ControlSet("flowShow", "all")
    assert(Visible(main.flowDaysDropdown) and Visible(main.flowShowDropdown) and not Visible(main.batchDropdown)
      and not Visible(main.jobsTask), "Flow's line doesn't have its own controls")
    ns.ControlSet("flowShow", "jobs")
    assert(not Visible(main.flowDaysDropdown) and Visible(main.jobsTask) and Visible(main.jobsJob)
      and Visible(main.jobsList) == not BARE, "the jobs' line doesn't have its own controls")
  end
  View("crafts")
  Click(main.filters)
end)
-- The jobs: a recipe's batch and What to do's plan added from their details, a craft that counts itself, the two ways to
-- group them, the shopping list, a task marked by hand and taken back, and a job changed, finished, opened and deleted.
if Offers("flow") and not BARE then Run("the jobs", function()
  local L = ns.L
  local log = TiboCraftProfitDB.flow["Testrealm-Alliance"]
  local entries, sorts = #log, TiboCraftProfitCharDB.window.sorts
  TiboCraftProfitDB.jobs = nil
  local function Rows()
    local list = {}
    for _, w in ipairs(S.all) do
      if w._frame and w._parent == main and w.cells and w.e and Visible(w) then list[#list + 1] = w end
    end
    return list
  end
  local function Find(test) for _, w in ipairs(Rows()) do if not w.e.header and test(w.e) then return w end end end
  local function Task(act) return function(e) return e.act == act end end
  local function Open(e) return e.job and not e.job.closed end
  local function Detail() return main.detail._text or "" end
  View("flow")
  ns.ControlSet("flowShow", "jobs")
  Click(main.jobsTask)
  assert(#Rows() == 0 and Detail():find(L["Add to jobs"], 1, true), "with no jobs, the details don't say how to add one")
  assert(not Visible(main.flowMark) and not Visible(main.jobDone) and not Visible(main.jobCount), "buttons with no job")
  assert(main.jobsList.state == "disabled" or BARE, "a shopping list of nothing")
  Click(assert(Visible(main.jobsGo) and main.jobsGo, "no way to What to do from no jobs"))
  assert(Visible(main.adviceWhoDropdown), "it doesn't open What to do")
  View("flow")
  -- A batch of 4 from Crafts.
  View("crafts")
  ns.ControlSet("batch", "crafts")
  main.crafts:SetText("4")
  main.crafts:Commit()
  Click(assert(Find(function(e) return e.known and e.crafts == 4 and e.recipe.p == "Tailoring" end), "no recipe to add"))
  local made = ns.Recipes[TiboCraftProfitCharDB.window and main.detailKey]
  assert(made and Visible(main.jobAdd) and not Visible(main.jobAddPlan) and Visible(main.shopping), "no Add to jobs on a recipe")
  local clock, now = GetTime, GetTime() + 60 -- (past the clicks of the tests before)
  GetTime = function() return now end
  Click(main.jobAdd)
  Click(main.jobAdd)
  GetTime = clock
  assert(#ns.Jobs() == 1, "a double click adds " .. #ns.Jobs())
  local job = ns.Jobs()[1]
  assert(job and job.n == 4 and job.name == made.n and main.jobAdd.text._text == L["Add again"], "the batch isn't a job")
  -- The plan from What to do, once.
  View("advice")
  ns.ControlSet("adviceWho", "all")
  ns.ControlSet("adviceRate", false)
  local planned = 0
  for _, w in ipairs(Rows()) do if w.e.plan then planned = planned + 1 end end
  Click(assert(Find(function(e) return e.plan end), "no plan"))
  assert(planned > 1 and Visible(main.jobAdd) and Visible(main.jobAddPlan), "no Add the plan on a row of it")
  Click(main.jobAddPlan)
  local count = #ns.Jobs()
  assert(not Visible(main.jobAdd) and Visible(main.jobsGo), "after the plan, one more click adds another row")
  assert(count > 1 and count <= planned + 1, "the plan isn't in the jobs: " .. count)
  assert(ns.AddPlan({ { plan = true, key = ns.Jobs()[count].key } }) == 0, "the plan was added twice")
  -- Then What to do hasn't got it, says so, and still says what the click did.
  for _, w in ipairs(Rows()) do
    assert(w.e.header or w.e.kind == "have" or w.e.kind == "goal" or not ns.HasJob(w.e.key), "advised again: " .. tostring(w.e.name))
  end
  assert(main.status._text:find(L["%d left out: your open jobs have them."]:gsub("^%%d ", ""), 1, true),
    "the status bar doesn't say what the jobs have: " .. main.status._text)
  -- By task: a section for each, what to buy first; none sorted by a click on a title.
  View("flow")
  local rows = Rows()
  assert(rows[1].e.header and rows[1].e.title == L["Buy at the auction house"] and rows[2].e.act == "buy", "nothing to buy first")
  Click(main.headers.stock)
  assert(Rows()[2].e.key == rows[2].e.key, "a click on a title sorted the jobs")
  assert(main.status._text:find(string.format("%d", count), 1, true), "the status bar doesn't count the jobs")
  for _, w in ipairs(rows) do
    if not w.e.header then
      Click(w)
      assert(main.detailTitle._text == w.e.name and Visible(main.jobDone) == (w.e.act ~= "buy"), "the wrong buttons on " .. w.e.name)
    end
  end
  S.lists.TiboCraftProfit = nil
  Click(main.jobsList)
  local own = S.lists[ns.JobsListName()]
  assert(own and #own > 0 and not S.lists.TiboCraftProfit and Detail():find(ns.JobsListName(), 1, true),
    "no shopping list of the jobs' own, or the details don't say so")
  -- A search that finds nothing says so.
  main.search:SetText("zzzz")
  assert(#Rows() == 0 and Detail():find("zzzz", 1, true), "a search with no match says nothing")
  main.search:SetText("")
  -- A craft of two jobs, marked by hand: said on the button, and undone from the card once the row is gone.
  do
    local other = assert(ns.AddRecipeJob(job.key, 2, "auction"))
    main.search:SetText(made.n) -- (the rows in view)
    local function Both(e) return e.act == "craft" and e.spellID == job.key end
    Click(assert(Find(Both), "no craft of both"))
    assert(main.jobDone.text._text == string.format(L["Mark as done in %d jobs"], 2) and main.jobDone.kind == nil,
      "it doesn't say it marks two jobs, or asks for it in gold")
    local before = job.steps[#job.steps - 1].done
    Click(main.jobDone)
    assert(not Find(Both) and Visible(main.jobDone) and main.jobDone.text._text == L["Undo"], "no way to undo the mark")
    Click(main.jobDone)
    assert(Find(Both) and other.steps[#other.steps - 1].done == 0 and job.steps[#job.steps - 1].done == before, "not undone")
    ns.DeleteJob(other)
    main.search:SetText("")
  end
  -- The same as a line to paste; without the addon that takes it, no button.
  do
    local show, line, help = ns.ShowText, nil, nil
    ns.ShowText = function(_, how, text) help, line = how, text end
    Click(main.jobsCopy)
    ns.ShowText = show
    assert(line and line:find("^AHL%-LIST:1:") and help:find("/ahl list import", 1, true), "no line to paste")
    TiboCraftProfitDB.off = { AHledger = true }
    ns.ControlSet("flowShow", "jobs")
    assert(not Visible(main.jobsCopy), "Copy list with its addon switched off")
    TiboCraftProfitDB.off = nil
    ns.ControlSet("flowShow", "jobs")
  end
  -- What is bought is in the mail, not to buy again; what the mailbox says then takes its place.
  do
    local buy = Find(Task("buy")).e.buy
    local id, missing = buy.itemID, buy.need - buy.have
    C_AuctionHouse.ConfirmCommoditiesPurchase(id, missing)
    S.Fire("COMMODITY_PURCHASE_FAILED")
    assert(ns.InMail(id) == 0, "a failed purchase counts")
    C_AuctionHouse.ConfirmCommoditiesPurchase(id, missing)
    S.Fire("COMMODITY_PURCHASE_SUCCEEDED")
    S.Drain()
    assert(ns.InMail(id) == missing and not Find(function(e) return e.act == "buy" and e.itemID == id end), "bought, and still to buy")
    local getID = C_Item.GetItemID -- how long an auction lasts, by how it was posted
    C_Item.GetItemID = function(location) return location.id end
    C_AuctionHouse.PostItem({ id = id }, 3, 1, nil, 100)
    assert(ns.AuctionHours(id) == 24, "posted for the longest")
    C_AuctionHouse.PostCommodity({ id = id }, 1, 5, 100)
    assert(ns.AuctionHours(id) == 2, "posted again for the shortest")
    C_AuctionHouse.PostItem({}, 3, 1, nil, 100)
    C_Item.GetItemID, TiboCraftProfitDB.postHours = getID, nil
    C_AuctionHouse.PlaceBid(id, 100)
    S.Fire("AUCTION_HOUSE_PURCHASE_COMPLETED", id)
    assert(ns.InMail(id) == missing + 1, "a buyout isn't in the mail")
    GetInboxNumItems = function() return 2, 2 end
    GetInboxHeaderInfo = function(i) return nil, nil, "x", "x", 0, i == 2 and 50 or 0, 3, 1 end -- (the second, to pay for)
    GetInboxItem = function(_, at) if at == 1 then return "x", id, nil, 2 end end
    S.Fire("MAIL_INBOX_UPDATE")
    assert(ns.InMail(id) == missing + 1, "an inbox read away from the mailbox")
    S.Fire("MAIL_SHOW")
    S.Fire("MAIL_INBOX_UPDATE")
    assert(ns.InMail(id) == 2, "the mailbox isn't what is in the mail: " .. ns.InMail(id))
    GetInboxNumItems = function() return 0, 0 end
    S.Fire("MAIL_INBOX_UPDATE")
    S.Fire("MAIL_CLOSED")
    S.Drain()
    assert(ns.InMail(id) == 0 and Find(function(e) return e.act == "buy" and e.itemID == id end), "taken, and still in the mail")
    GetInboxNumItems, GetInboxHeaderInfo, GetInboxItem = nil, nil, nil
  end
  -- Your auctions as the game has them, up and sold; a list with more to load isn't taken.
  do
    local house, me, full = C_AuctionHouse, ns.MyName(), true
    local list = { { itemKey = { itemID = 2589 }, quantity = 5, status = 0, timeLeftSeconds = 7200 },
      { itemKey = { itemID = 2589 }, quantity = 3, status = 1, timeLeftSeconds = 1800 }, { status = 0 } }
    house.GetNumOwnedAuctions = function() return #list end
    house.GetOwnedAuctionInfo = function(i) return list[i] end
    house.HasFullOwnedAuctionResults = function() return full end
    S.Fire("OWNED_AUCTIONS_UPDATED")
    local seen = ns.AuctionsSeen(2589, me)
    assert(seen.on == 5 and seen.sold == 3 and math.abs(seen.arrives - time() - 1800) < 5, "the owned auctions aren't read")
    list[2].timeLeftSeconds = 80000
    S.Fire("OWNED_AUCTIONS_UPDATED")
    seen = ns.AuctionsSeen(2589, me)
    assert(seen.sold == 3 and not seen.arrives, "a time that isn't the mail's taken for it")
    list, full = {}, false
    S.Fire("OWNED_AUCTIONS_UPDATED")
    assert(ns.AuctionsSeen(2589, me).on == 5, "a list with more to load taken as whole")
    full = true
    S.Fire("OWNED_AUCTIONS_UPDATED")
    assert(ns.AuctionsSeen(2589, me).on == 0, "auctions gone and still there")
    house.GetNumOwnedAuctions, house.GetOwnedAuctionInfo, house.HasFullOwnedAuctionResults = nil, nil, nil
    ns.AllCharacters()[me].auctions = nil
    S.Drain()
  end
  -- A craft counts itself.
  local spellID = job.key
  S.Fire("UNIT_SPELLCAST_SUCCEEDED", "player", nil, spellID)
  S.Drain()
  local step
  for _, s in ipairs(job.steps) do if s.spellID == spellID then step = s end end
  assert(step.done == 1, "the craft didn't count")
  -- What is made is to list, at a price; its sale counts itself and its job says what it really made.
  do
    local source, owned, price = ns.FlowSources[1], ns.Owned, ns.AuctionPrice(made.m[1])
    local read, sales = source.read, {}
    source.read = function() return sales end
    ns.Owned = function(itemID)
      if itemID == made.m[1] then return 1, { [ns.MyName()] = 1 } end
      return owned(itemID)
    end
    ns.FlowChanged()
    main.search:SetText(made.n)
    local function Selling() return Find(function(e) return e.act == "sell" and e.itemID == made.m[1] end) end
    local row = assert(Selling(), "what was made isn't to sell")
    assert(price and row.e.ready == 1 and row.e.gives:find(ns.FormatMoney(row.e.at.price), 1, true), "no price to list it at")
    Click(row)
    local tiles = {}
    for _, tile in ipairs(main.detailPools.tiles) do if tile.label._shown then tiles[tile.label._text] = tile.value._text end end
    assert(tiles[L["To list"]] == "1" and tiles[L["Not to lose, from"]] and Visible(main.jobDone), "no figures to list it")
    sales[1] = { t = time() + 5, kind = "sell", id = made.m[1], n = 1, money = 5000, gross = 5263, character = "Tester" }
    ns.FlowChanged()
    Click(main.jobsJob)
    row = assert(Find(function(e) return e.job == job end), "no row for the job")
    assert(row.cells.revenue._text ~= "" and row.cells.profit._text ~= "", "the list doesn't say what it made, or should")
    Click(row)
    local real
    for _, tile in ipairs(main.detailPools.tiles) do real = real or tile.label._shown and tile.label._text == L["Profit so far"] end
    assert(real and Selling().e.done == 1, "the sale didn't count, or the job doesn't say what it made")
    source.read, ns.Owned = read, owned
    for i = #log, entries + 1, -1 do table.remove(log, i) end
    ns.FlowChanged()
    main.search:SetText("")
    Click(main.jobsTask)
  end
  -- By job, each with its steps; one marked by hand and taken back.
  assert(main.headers.yellow.text._text == L["For"], "By task doesn't say what for")
  Click(main.jobsJob)
  assert(main.jobsJob.state == "active" and main.jobsTask.state == "normal", "By job isn't lit")
  assert(main.headers.yellow.text._text == L["Who"], "By job doesn't say who")
  Click(assert(Find(function(e) return e.steps and e.steps[1].step == step and e.act == "craft" end), "no craft under its job"))
  assert(main.jobDone.text._text == L["Mark as done"], "not to mark")
  Click(main.jobDone)
  assert(step.done == 4 and main.jobDone.text._text == L["Not done"], "not marked as done")
  Click(main.jobDone)
  assert(step.done == 1, "the mark isn't taken back")
  -- The job itself.
  Click(assert(Find(function(e) return e.job == job end), "the job has no row"))
  assert(Visible(main.jobCount) and main.jobCount._text == "4" and not Visible(main.jobDone), "not a job's buttons")
  main.jobCount:SetText("6")
  main.jobCount:Commit()
  assert(job.n == 6 and Find(function(e) return e.job == job end).e.name:find("6 ", 1, true), "its number didn't change")
  Click(main.jobFinish)
  assert(job.closed and Rows()[#Rows()], "not finished")
  for _ = 1, 20 do
    if Find(function(e) return e.job == job end) then break end
    main.scroll:SetValue(select(2, main.scroll:GetMinMaxValues()))
  end
  Click(assert(Find(function(e) return e.job == job end), "a finished job isn't listed"))
  assert(main.jobFinish.text._text == L["Open again"], "not to open again")
  Click(main.jobFinish)
  assert(not job.closed, "not open again")
  main.scroll:SetValue(0)
  Click(assert(Find(function(e) return e.job == job end)))
  Click(main.jobDelete)
  assert(#ns.Jobs() == count and main.jobDelete.text._text == L["Delete it?"], "deleted without asking")
  Click(assert(Find(function(e) return Open(e) and e.job ~= job end)))
  assert(main.jobDelete.text._text == L["Delete"], "it still asks on another job")
  Click(assert(Find(function(e) return e.job == job end)))
  Click(main.jobDelete)
  Click(main.jobFinish)
  Click(main.jobFinish)
  Click(main.jobDelete)
  assert(#ns.Jobs() == count, "deleted without asking again, after something else")
  Click(main.jobDelete)
  assert(#ns.Jobs() == count - 1 and not Find(function(e) return e.job == job end), "not deleted")
  -- Every handler, both ways; then the Results keep their own sort.
  Exercise("main window, jobs by job", { main })
  View("flow")
  ns.ControlSet("flowShow", "jobs")
  Click(main.jobsTask)
  if Rows()[2] then Click(Rows()[2]) end
  Exercise("main window, jobs by task", { main })
  View("flow")
  ns.ControlSet("flowShow", "all")
  TiboCraftProfitDB.jobs, TiboCraftProfitCharDB.window.sorts = nil, sorts
  View("crafts")
end) end

-- The Flow view: its Period, which the summary under the list follows and Reset sets back, and each Show; an item taken
-- out of the flow and put back from Not in the flow (one bought and sold, one never traded; then by right-clicks), one
-- no recipe uses put in and taken out again; a write-off asked, cancelled, made (its count kept to the stock) and
-- undone. Then its empty states: nothing sold in the period, before recording began, and (bare) without the ledger
-- addon.
if Offers("flow") then Run("the Flow view", function()
  local L, money = ns.L, ns.FormatMoney
  local log = TiboCraftProfitDB.flow["Testrealm-Alliance"]
  local function Clean() -- no marks and no write-offs, whatever the clicks above did
    TiboCraftProfitDB.flowMarks = nil
    for i = #log, 1, -1 do if log[i].w then table.remove(log, i) end end
    ns.FlowChanged()
  end
  Clean()
  View("flow")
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
    local missing = string.format(L["%s isn't loaded"], ns.Adapters.Ledger.name)
    assert(Detail():find(missing, 1, true), "the details don't say the ledger addon is missing")
    assert(main.status._text:find(string.format(L["Purchases and sales come from %s, which isn't loaded."],
      ns.Adapters.Ledger.name), 1, true), "the status bar doesn't say the ledger addon is missing")
    View("crafts")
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
  -- Its details: the stock and the cost each as figures.
  Click(hide)
  local tiles = main.detailPools.tiles
  assert(Visible(tiles[1].value) and tiles[1].value._text == "4" and tiles[2].value._text == money(400),
    "Cured Light Hide's details don't start with 4 at 4s")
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
  View("flow")
  ns.ControlSet("flowShow", "all")
  Click(Find(earthroot))
  Click(main.flowWriteOff)
  Exercise("main window, Flow, a write-off asked", { main })
  Clean()
  main.search:SetText("")
  View("flow")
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
    and Detail():find(L["Not recording yet"], 1, true), "before recording, the view doesn't say so")
  TiboCraftProfitDB.flow["Testrealm-Alliance"] = log
  ns.FlowChanged()
  ns.ControlSet("flowShow", "all")
  View("crafts")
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
  View("deals")
  assert(Shown("cost") and Shown("revenue"), "Disenchant from the AH has no prices")
  View("crafts")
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
-- Every part of a recipe's details hidden on its own (ns.DetailParts): its own verdict, figure, row or line goes.
Run("the parts of the details", function()
  local L, id = ns.L, S.tailoring[3]
  local function Text() return table.concat(ns.DetailLines(ns.RecipeDetails(id, "auction", 5)), "\n") end
  local all = Text()
  local SAYS = { confidence = "/10|r", cost = L["Per craft"] .. ": ", profit = string.format(L["Profit, %d crafts"], 5),
    goldh = L["Gold per hour"] .. ": ", sells = L["Batch sells for"] .. ": ", unsold = L["If it doesn't sell"],
    sell = L["Would sell in"] .. ": ",
    suggested = L["List at"] .. ": ", pace = L["Sales pace"] .. ": ", post = L["Post for"] .. ": ",
    usual = L["Usual price"] .. ": ", timing = L["Timing"] .. ": ", materials = string.format(L["Materials, %d crafts"], 5),
    paid = L["%s: you bought %d in 90 days, the latest at %s each, %s ago"]:match("^%%s([^%%]+)"),
    notes = L["The shopping list leaves out what you have: %s."]:match("^[^%%]+"), batchSizes = L["Best size"] .. ": " }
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
-- Whether to make a recipe today or wait (ns.CraftTiming), in the verdict's band over its reason: only of one worth making,
-- and gone with Timing hidden. And pointing at a recipe without a cooldown shows no tooltip. Needs prices: not bare.
if not BARE then Run("the day to make a recipe", function()
  local L, confidence, timing = ns.L, ns.Confidence, ns.CraftTiming
  local score, day = 8, nil
  ns.Confidence = function() return score, { "why" }, 0.9, 0.1 end
  ns.CraftTiming = function() return day end
  local GOOD, WAIT = L["Good day: materials are cheap and it sells dear"], L["Better wait: its materials are dear"]
  View("crafts")
  local row
  for _, w in ipairs(S.all) do
    if not row and w._frame and w._parent == main and w.cells and w.e and w.e.recipe and w.e.pace and Visible(w)
      and not (ns.Cooldown(w.e.key) or w.e.cooldowns or w.e.waitingFor) then row = w end
  end
  assert(row, "no recipe with sales listed")
  local function Says(what, good, wait)
    row._scripts.OnClick(row, "LeftButton")
    local said = main.verdict.reason._text or ""
    assert((said:find(GOOD, 1, true) ~= nil) == good and (said:find(WAIT, 1, true) ~= nil) == wait
      and said:find("why", 1, true), what .. ": the band says " .. said)
  end
  day = { good = true, pct = 20, made = { pct = 30 }, days = 14, right = 68 }
  Says("a good day", true, false)
  day.good = false
  Says("a day to wait", false, true)
  score = 5
  Says("a recipe to make with care", false, false)
  score, TiboCraftProfitDB.hideDetails = 8, { timing = true }
  Says("Timing hidden", false, false)
  TiboCraftProfitDB.hideDetails, day = nil, nil
  Says("neither", false, false)
  ns.Confidence, ns.CraftTiming = confidence, timing
  local setOwner, shown = GameTooltip.SetOwner, nil
  GameTooltip.SetOwner = function() shown = true end
  row._scripts.OnEnter(row)
  row._scripts.OnLeave(row)
  GameTooltip.SetOwner = setOwner
  assert(not shown, "pointing at a recipe opens a tooltip")
end) end
-- A recipe with a cooldown under a set number of crafts: a batch of one (ns.Rank's cooldownCut), kept by Profitable
-- only, counted in the status bar, and its details and shopping list for one craft. Needs prices: not bare.
if not BARE then Run("a recipe with a cooldown, 5 crafts", function()
  local L, known, GOLD = ns.L, TiboCraftProfitCharDB.known, 11479 -- Transmute: Iron to Gold
  known.Alchemy = { [GOLD] = true }
  ns.ControlSet("batch", "crafts")
  local before = main.crafts._text
  main.crafts:SetText("5")
  main.crafts:Commit()
  ns.ControlSet("profitable", true)
  ns.ControlSet("profession", "Alchemy")
  local row
  for _, w in ipairs(S.all) do
    if w._frame and w._parent == main and w.cells and w.e and w.e.key == GOLD and Visible(w) then row = w end
  end
  assert(row and row.e.crafts == 1 and row.e.cooldownCut and not row.e.noBatch, "no one-craft row for the transmute")
  assert(main.status._text:find(string.format(L[", %d with a cooldown (one craft at a time)"], 1), 1, true),
    "the status bar doesn't count it: " .. main.status._text)
  row._scripts.OnClick(row, "LeftButton")
  assert(main.shopping.text._text == L["Shopping list"], "the shopping list isn't for one craft")
  local cant = L["Can't make %d crafts: %s."]:match("^[^%%]+")
  local alert, said = string.format(L["|cffff8000Cooldown|r: it can be made once every %s"], ns.CooldownText(3600))
  for _, w in ipairs(S.all) do
    assert(not (w._text and Visible(w) and w._text:find(cant, 1, true)), "the details say " .. tostring(w._text))
    said = said or w._text and Visible(w) and w._text:find(alert, 1, true)
  end
  assert(said, "the details have no cooldown alert")
  -- The clock before its name, how often in Gold/h, its tooltip, and the column's tip saying what that is.
  assert(row.cells.name._text:find("INV_Misc_PocketWatch_01", 1, true), "no clock: " .. row.cells.name._text)
  local often = string.format(L["1 / %s"], ns.CooldownText(3600, true))
  assert(row.cells.perHour._text:find(often, 1, true), "Gold/h is " .. row.cells.perHour._text)
  local setText, tip = GameTooltip.SetText, nil
  GameTooltip.SetText = function(_, text) tip = text end
  row._scripts.OnEnter(row)
  GameTooltip.SetText = setText
  row._scripts.OnLeave(row)
  assert(tip == string.format(L["Cooldown: %s"], ns.CooldownText(3600)), "its tooltip says " .. tostring(tip))
  main.headers.perHour._scripts.OnEnter(main.headers.perHour)
  assert((main.headers.perHour.tipText or ""):find(L["A recipe with a cooldown shows how often it can be made " ..
    "instead: 1 / 23 h, once every 23 hours."], 1, true), "Gold/h's tip doesn't say what 1 / 1 h is")
  -- Sorted by Gold/h, either way, it comes after a recipe with a figure (Mana Potion), as a row without one does.
  known.Alchemy[3452] = true
  ns.ControlSet("profitable", false)
  main.crafts:SetText("1")
  main.crafts:Commit()
  for _ = 1, 2 do
    Click(main.headers.perHour)
    local order = {}
    for _, w in ipairs(S.all) do
      if w._frame and w._parent == main and w.cells and w.e and Visible(w) then order[#order + 1] = w.e.key end
    end
    assert(#order == 2 and order[1] == 3452 and order[2] == GOLD, "sorted by Gold/h: " .. table.concat(order, " "))
  end
  ns.ControlSet("profession", false)
  ns.ControlSet("profitable", false)
  main.crafts:SetText(before)
  main.crafts:Commit()
  known.Alchemy = nil
end) end
-- A recipe whose material takes a cooldown (Delicate Arcanite Converter, its Arcanite Bar transmuted): the clock, plain
-- while not known, red with time left and green when ready, and its tooltip.
if not BARE then Run("a material with a cooldown", function()
  local L, CharDB, CONVERTER, ARCANITE = ns.L, TiboCraftProfitCharDB, 19815, 17187
  local alchemy, engineering = CharDB.known.Alchemy, CharDB.known.Engineering
  CharDB.known.Alchemy, CharDB.known.Engineering = { [ARCANITE] = true }, { [CONVERTER] = true }
  local api, auctionPrice = Auctionator.API.v1, Auctionator.API.v1.GetAuctionPriceByItemID
  api.GetAuctionPriceByItemID = function(who, id)
    return ({ [12360] = 400000, [12359] = 5000, [12363] = 200000 })[id] or auctionPrice(who, id)
  end
  local function Check(over, tint, says)
    CharDB.cooldowns.g310 = over
    ns.ClearCraftsCache()
    ns.ControlSet("profession", "Engineering")
    ns.Refresh()
    S.Drain()
    local row
    for _, w in ipairs(S.all) do
      if w._frame and w._parent == main and w.cells and w.e and w.e.key == CONVERTER and Visible(w) then row = w end
    end
    assert(row, "no row for the converter")
    assert(row.cells.name._text:find("PocketWatch_01:0:0:0:0:64:64:5:59:5:59" .. tint .. "|t", 1, true),
      "its clock: " .. row.cells.name._text)
    local setText, addLine, tip = GameTooltip.SetText, GameTooltip.AddLine, {}
    GameTooltip.SetText = function(_, text) tip[#tip + 1] = text end
    GameTooltip.AddLine = GameTooltip.SetText
    row._scripts.OnEnter(row)
    GameTooltip.SetText, GameTooltip.AddLine = setText, addLine
    row._scripts.OnLeave(row)
    assert(tip[1] == L["Needs a cooldown"] and tip[2] and tip[2]:find(says, 1, true),
      "its tooltip: " .. table.concat(tip, " / "))
  end
  Check(nil, "", ns.Recipes[ARCANITE].n)
  Check(time() + 7200, ":255:80:80", string.format(L["Not ready: %s left."], ns.CooldownText(7200)))
  Check(0, ":80:255:80", L["Ready."])
  CharDB.cooldowns.g310, api.GetAuctionPriceByItemID = nil, auctionPrice
  CharDB.known.Alchemy, CharDB.known.Engineering = alchemy, engineering
  ns.ClearCraftsCache()
  ns.ControlSet("profession", false)
end) end
-- The Cooldowns view: only recipes with a cooldown, one craft each, no batch and no Filters page; three transmutes of
-- the shared cooldown and Iron to Gold, with its own, in two sections: the transmutes' header first, then Its own
-- cooldown's. A header row is not selectable, has no details, no tooltip and no star. Marked (A day in gold), the set
-- to make together: the best transmute and Iron to Gold; the other two muted, one beaten and one losing, each saying
-- so in its tooltip; the status bar with the set's total a day. Sorted by A day both ways and by Cooldown, inside each
-- section (rows without a figure last); a search that empties a section takes its header away; scrolled so a header
-- is past the top (every cooldown recipe, the window at its least); a row's details. Bare: no prices, so no figure
-- and the status bar says a price addon is needed.
Run("the Cooldowns view", function()
  local L, known, Kit = ns.L, TiboCraftProfitCharDB.known, TiboKit
  local WATER_TO_AIR, AIR_TO_FIRE, EARTH_TO_WATER, GOLD = 17562, 17559, 17561, 11479
  known.Alchemy = { [WATER_TO_AIR] = true, [AIR_TO_FIRE] = true, [EARTH_TO_WATER] = true, [GOLD] = true }
  ns.ClearCraftsCache()
  View("cooldowns")
  ns.ControlSet("filter", 2) -- Known only
  ns.ControlSet("profession", "Alchemy")
  main.search:SetText("")
  S.Drain()
  assert(Visible(main.filterDropdown) and Visible(main.professionDropdown) and Visible(main.sellDropdown)
    and not Visible(main.batchDropdown) and not Visible(main.crafts),
    "the Cooldowns line has a batch, or lacks the Filter")
  local _, controls = ns.FilterPage()
  assert(#controls == 0 and main.filters.state == "disabled", "the Cooldowns view has filters on the Filters page")
  local function Lines() -- the list's rows in view, headers too, top first
    local list = {}
    for _, w in ipairs(S.all) do
      if w._frame and w._parent == main and w.cells and w.e and Visible(w) then list[#list + 1] = w end
    end
    table.sort(list, function(a, b) return a._points[#a._points].y > b._points[#b._points].y end)
    return list
  end
  local function Rows() -- the recipes alone
    local list = {}
    for _, w in ipairs(Lines()) do if not w.e.header then list[#list + 1] = w end end
    return list
  end
  local function Headers()
    local titles = {}
    for _, w in ipairs(Lines()) do if w.e.header then titles[#titles + 1] = w.title._text end end
    return titles
  end
  local shared = string.format(L["%s: make one, they share the cooldown"], L["Transmute - Alchemy"])
  local own = L["Its own cooldown: make every one that pays"]
  local function Says(text, want) return (text or ""):find(want, 1, true) ~= nil end
  local lines = Lines()
  assert(#lines == 6 and lines[1].e.header and Says(lines[1].title._text, shared) and lines[5].e.header
    and Says(lines[5].title._text, own) and lines[6].e.key == GOLD,
    "not the transmutes' section then Its own cooldown's: " .. table.concat(Headers(), " | "))
  for i = 2, 4 do assert(lines[i].e.recipe.cg, lines[i].e.name .. " in the transmutes' section") end
  for _, w in ipairs(Rows()) do
    assert(ns.Cooldown(w.e.key) and w.cells.name._text:find("INV_Misc_PocketWatch_01", 1, true),
      w.e.name .. " has no cooldown or no clock")
  end
  -- A header: no click, no details, no tooltip, no star, never selected.
  local header = lines[1]
  local setText, said = GameTooltip.SetText, nil
  GameTooltip.SetText = function(_, text) said = text end
  header._scripts.OnEnter(header)
  GameTooltip.SetText = setText
  header._scripts.OnClick(header, "LeftButton")
  header._scripts.OnClick(header, "RightButton")
  assert(not said and not main.detailTitle._shown and not header.star._shown and not header.icon._shown
    and not header.tint._shown, "a header row acts as a recipe")
  if BARE then
    local want = string.format(L["No auction price addon is loaded: install %s, which TiboCraftProfit takes every " ..
      "price from."], "Auctionator")
    assert(main.status._text:find(want, 1, true), "bare, the status bar says " .. main.status._text)
    for _, w in ipairs(Rows()) do assert(not w.e.perDay, "bare, a profit a day") end
  else
    local set, total = ns.CooldownSet("auction")
    local best = ns.CooldownBest(WATER_TO_AIR, "auction")
    assert(best and set[best] and set[GOLD], "the set to make lacks the best transmute or Iron to Gold")
    assert(Says(header.cells.perHour._text, ns.FormatMoney(math.floor(set[best] + 0.5))),
      "the transmutes' header doesn't carry the pick's profit a day: " .. tostring(header.cells.perHour._text))
    local function Tip(w) -- the row's tooltip, its lines joined
      local lines2, oldSet, addLine = {}, GameTooltip.SetText, GameTooltip.AddLine
      GameTooltip.SetText = function(_, text) lines2[#lines2 + 1] = text end
      GameTooltip.AddLine = function(_, text) lines2[#lines2 + 1] = text end
      w._scripts.OnEnter(w)
      GameTooltip.SetText, GameTooltip.AddLine = oldSet, addLine
      w._scripts.OnLeave(w)
      return table.concat(lines2, "\n")
    end
    for _, w in ipairs(Rows()) do
      local e = w.e
      if set[e.key] then
        assert(e.make and not e.muted and w.cells.perHour._text:find(Kit.Hex(Kit.C_GOLD), 1, true),
          e.name .. ", to make, has no gold A day: " .. w.cells.perHour._text)
        assert(Tip(w):find(L["In gold: make it each time its cooldown allows, alongside the others in gold."], 1,
          true), e.name .. "'s tooltip doesn't say to make it")
      else
        assert(e.muted and not e.make and w.cells.name._text:find(Kit.Hex(Kit.C_MUTED) .. e.name, 1, true),
          e.name .. " isn't muted: " .. w.cells.name._text)
        local why = e.key == EARTH_TO_WATER and L["Grey: not worth its cooldown, it makes no profit at today's " ..
          "prices."] or string.format(L["Grey: %s pays more for the same cooldown."], ns.Recipes[best].n)
        assert(Tip(w):find(why, 1, true), e.name .. "'s tooltip doesn't say why it's grey: " .. Tip(w))
      end
    end
    local count = 0
    for _ in pairs(set) do count = count + 1 end
    assert(main.status._text:find(string.format(L["%d recipes with a cooldown, one craft each, by profit a day of " ..
      "cooldown."], 4), 1, true) and main.status._text:find(string.format(L["Making the %d in gold, each time its " ..
      "cooldown allows: %s a day."], count, ns.FormatMoney(math.floor(total + 0.5))), 1, true),
      "the status bar says " .. main.status._text)
    -- Searched down to Iron to Gold: the transmutes' header gone, the total the listed one's alone.
    main.search:SetText("Iron to Gold")
    S.Drain()
    local titles = Headers()
    assert(#Rows() == 1 and #titles == 1 and Says(titles[1], own), "searched, the headers: " .. table.concat(titles, " | "))
    assert(main.status._text:find(string.format(L["Making the %d in gold, each time its cooldown " ..
      "allows: %s a day."], 1, ns.FormatMoney(math.floor(set[GOLD] + 0.5))), 1, true),
      "searched, the status bar says " .. main.status._text)
    main.search:SetText("")
    S.Drain()
  end
  -- A day, descending then ascending, then by Cooldown: inside each section (a header starts the next), the rows
  -- without a figure last; the sections in the same order.
  local function Sorted(field, ascending)
    local seen, last, titles = false, nil, {}
    for _, w in ipairs(Lines()) do
      if w.e.header then
        seen, last, titles[#titles + 1] = false, nil, w.title._text
      else
        local v = w.e[field]
        assert(not (seen and v), "sorted by " .. field .. ": a figure after a row without one")
        if v == nil then seen = true
        elseif last then assert(ascending and v >= last or not ascending and v <= last, "not sorted by " .. field) end
        last = v or last
      end
    end
    assert(#titles == 2 and Says(titles[1], shared) and Says(titles[2], own), "the sections moved: "
      .. table.concat(titles, " | "))
  end
  Click(main.headers.perHour)
  if Saved("ascending") then Click(main.headers.perHour) end
  assert(Saved("sortKey") == "perHour", "sorted by " .. tostring(Saved("sortKey")))
  Sorted("perDay", false)
  Click(main.headers.perHour)
  Sorted("perDay", true)
  Click(main.headers.seconds)
  Sorted("cooldown", Saved("ascending"))
  Click(main.headers.seconds)
  Sorted("cooldown", Saved("ascending"))
  main.headers.perHour._scripts.OnEnter(main.headers.perHour)
  assert((main.headers.perHour.tipText or ""):find(L["One craft's profit for each day of its cooldown: what it makes " ..
    "a day if you make it every time the cooldown allows and sell all of it. Gold: the ones to make together, the " ..
    "best of each shared cooldown and each of its own that pays; grey: the others you know."], 1, true),
    "A day's tip doesn't say what it is")
  -- A row's details: the recipe's, for one craft.
  Click(Rows()[1])
  assert(main.detailTitle._shown and Saved("tab") == "cooldowns", "no details for a recipe with a cooldown")
  -- Every recipe with a cooldown, the window at its least (10 rows): scrolled by one, the transmutes' header is past
  -- the top and the first line a recipe; to the end, Its own cooldown's header in view, never selected.
  ns.ControlSet("filter", 5) -- All recipes
  local w, h = main._w, main._h
  local sizes = TiboKitDB.sizes or {}
  local kept = sizes.TiboCraftProfitWindow and { unpack(sizes.TiboCraftProfitWindow) } -- (later runs check it)
  local grip = main.grip
  grip._scripts.OnMouseDown(grip, "LeftButton")
  main:SetSize(1, 1)
  main._scripts.OnSizeChanged(main, 1, 1)
  grip._scripts.OnUpdate(grip, 0.016)
  grip._scripts.OnMouseUp(grip, "LeftButton")
  S.Drain()
  local low, high = main.scroll:GetMinMaxValues()
  assert(high > 1, "every cooldown recipe fits at the least size: nothing to scroll")
  main.scroll:SetValue(1)
  lines = Lines()
  assert(not lines[1].e.header and lines[1].e.key, "scrolled by one, the first line isn't a recipe")
  main.scroll:SetValue(high)
  local found
  for _, line in ipairs(Lines()) do
    if line.e.header then found = Says(line.title._text, own) and not line.tint._shown end
  end
  assert(found, "scrolled to the end, Its own cooldown's header isn't in view")
  main._scripts.OnMouseWheel(main, 1)
  assert(main.scroll:GetValue() == math.max(low, high - 3), "the wheel doesn't scroll past the headers")
  grip._scripts.OnMouseDown(grip, "LeftButton")
  main:SetSize(w, h)
  main._scripts.OnSizeChanged(main, w, h)
  grip._scripts.OnUpdate(grip, 0.016)
  grip._scripts.OnMouseUp(grip, "LeftButton")
  if TiboKitDB.sizes then TiboKitDB.sizes.TiboCraftProfitWindow = kept end
  ns.ControlSet("filter", 2)
  ns.ControlSet("profession", false)
  known.Alchemy = nil
  ns.ClearCraftsCache()
  View("crafts")
end)
for _, mode in ipairs({ "spend", "earn", "best" }) do
  Run("batch " .. mode, ns.ControlSet, "batch", mode)
  Exercise("main window, batch " .. mode, { main })
end
-- The two Disenchant views: the crafted one's line has the Filter and the batch, the AH one's neither; View names
-- each, and each keeps its own sort.
Run("Disenchant from the AH", function()
  local L = ns.L
  View("disenchant")
  assert(Visible(main.filterDropdown) and Visible(main.batchDropdown), "Disenchant (crafted)'s line has no Filter")
  assert(ViewText():find(L["Disenchant (crafted)"], 1, true) and Saved("tab") == "disenchant"
    and Saved("deSource") == "crafted", "View doesn't say Disenchant (crafted): " .. ViewText())
  local function SortBy(key) repeat Click(main.headers[key]) until Saved("sortKey") == key end
  SortBy("name") -- by name here, by Profit from the AH
  View("deals")
  assert(not Visible(main.filterDropdown) and not Visible(main.batchDropdown),
    "Disenchant from the AH's line has the Filter or the batch")
  assert(ViewText():find(L["Disenchant from the AH"], 1, true) and Saved("deSource") == "ah",
    "View doesn't say Disenchant from the AH: " .. ViewText())
  SortBy("profit")
  View("disenchant")
  assert(Saved("sortKey") == "name" and Saved("sorts").deals[1] == "profit", "the crafted view lost its sort")
  View("deals")
  assert(Saved("sortKey") == "profit" and Saved("sorts").disenchant[1] == "name", "the AH view lost its sort")
end)
Run("the list's top on Disenchant from the AH", SameTop, "Disenchant from the AH")
Exercise("main window, Disenchant from the AH", { main })
TiboKit.CloseMenu()
Run("Disenchant from the AH, then Crafts", function()
  View("crafts")
  assert(not Visible(main.deSellDropdown) and ViewText():find(ns.L["Crafts"], 1, true), "Crafts has Disenchant's Sell")
end)
-- The Resell view: no row is wider than the list, its details are the selected one's, and turning to another view
-- lets go of it; with the NPC database and without.
for _, off in ipairs({ false, true }) do
  local what = "Resell" .. (off and ", no NPC database" or "")
  Run("view " .. what, function()
    TiboCraftProfitDB.off = off and { QuestieDB = true } or nil
    ns.IntegrationChanged()
    View("crafts") -- the last round picked every view
    main.search:SetText("")
    View("resell")
    assert(not Visible(main.filterDropdown), "Resell's line has a Filter")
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
      local stop
      for _, e in ipairs((ns.VendorRecipes())) do
        for _, w in ipairs(S.all) do
          if w._frame and w._parent == main and w.cells and w._shown and w.e and w.e.key == e.key then Click(w) break end
        end
        stop = ns.VendorStop(e.vendors)
        if stop and main.pin.state ~= "disabled" then break end
      end
      -- Its details: the profit each first, then who sells it, the vendor on the map with its place under it.
      local pools, L = main.detailPools, ns.L
      assert(Visible(pools.tiles[1].label) and pools.tiles[1].label._text == L["Profit each"]
        and pools.titles[1].text._text == L["Who sells it"], "the details of a recipe to resell aren't figures and rows")
      local placed
      for _, row in ipairs(pools.rows) do
        placed = placed or Visible(row.note) and row.label._text == stop.name
          and row.note._text:find(ns.VendorPlace(stop.vendor), 1, true)
      end
      assert(placed, "the vendor's place isn't under its name")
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
      assert(#S.printed == printed and main.detailAlerts._text:find(ns.L["Marked %s on the map: %s."]:match("^[^%%]+"), 1,
        true), "the details don't say the vendor is marked")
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
      -- A travel addon that measures only from where you are: the stops go to it to order, and the details say so.
      local spf, toured = ShortestPathForever, {}
      ShortestPathForever, MapzerothAPI = nil, { version = 3, TimeTo = function() return 90 end,
        RouteTo = function(points, name, options)
          table.insert(toured, { stops = #points, name = name, start = options.start, inOrder = options.inOrder })
          return true
        end }
      ns.IntegrationChanged()
      Click(main.route)
      S.Drain()
      assert(#toured == 1 and toured[1].stops >= 1 and toured[1].start == true and toured[1].inOrder == false,
        "no tour in its own order: " .. #toured)
      local said = main.detail:GetText()
      assert(said:find("Mapzeroth", 1, true) and not said:find("1.", 1, true) and not said:find("dungeon")
        and not said:find("mazmorra"), "the tour's details: " .. said)
      assert(toured[1].stops == 2, "the tour isn't of two vendors: " .. toured[1].stops)
      -- One vendor alone needs no order: the trip from where you are prices it, and it goes in order, with its time.
      Click(listed[#listed].star)
      Click(main.route)
      S.Drain()
      said = main.detail:GetText()
      assert(#toured == 2 and toured[2].stops == 1 and toured[2].inOrder == true, "one vendor handed over to order")
      assert(said:find(string.format(ns.L["Route: %s"], ns.TripText(90)), 1, true) and said:find("1.", 1, true),
        "one vendor's route doesn't show its time: " .. said)
      Click(listed[#listed].star)
      ShortestPathForever, MapzerothAPI = spf, nil
      ns.IntegrationChanged()
      TiboCraftProfitDB.off = { ShortestPathForever = true }
      ns.IntegrationChanged()
      ns.Refresh()
      S.Drain()
      assert(not main.route._shown and not main.headers.seconds._shown and main.headers.cost._shown,
        "a trip without the travel addon")
      TiboCraftProfitDB.off = nil
      ns.IntegrationChanged()
      View("crafts")
      assert(not main.route._shown and not main.tickAll._shown, "the route buttons are on another list")
      assert(not main.pin._shown, "the map button is on another list")
      View("resell")
    end
  end)
  Run("the list's top on " .. what, SameTop, what)
  Exercise("main window, " .. what, { main })
end
Run("another view after Resell", function()
  TiboCraftProfitDB.off = nil
  ns.IntegrationChanged()
  View("deals")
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
-- The credit lines of the price addons in use, whole, on General: AHledger's stand-in's, a price addon loaded; none
-- in `bare`.
Run("the price addons' credit lines", function()
  local general
  for _, page in ipairs(panel.pages) do if page.key == "general" then general = page end end
  local found = false
  for _, w in ipairs(S.all) do
    if w._kind == "FontString" and w._text and w._text:find(AHledgerAPI and AHledgerAPI.CREDIT or "\1", 1, true)
      and Inside(w, { general }) then found = true end
  end
  assert(found == not BARE, BARE and "a credit line with no price addon" or "no credit line on General")
  -- An addon that also gives prices says its switch stops them too (AHledger's row, an integration, and
  -- TradeSkillMaster's, another sales addon); one that doesn't (Journalator's), not.
  local said = {}
  for _, w in ipairs(S.all) do
    if w.tipTitle and w.tipText and Inside(w, { general }) then
      said[w.tipTitle] = w.tipText:find(ns.L["Switching it off also stops its auction prices."], 1, true) and true
        or false
    end
  end
  assert(said.AHledger == true and said.TradeSkillMaster == true and said.Journalator == false,
    "the switches' help about prices: " .. tostring(said.AHledger) .. ", " .. tostring(said.TradeSkillMaster) .. ", " ..
    tostring(said.Journalator))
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

-- /tcp path, the debug and export text window, and the changelog again.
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
-- The materials you hold from an inventory addon (TiboHub.Inventory): a made-up provider, registered after the real
-- ones (none loaded) and loaded. ns.Owned takes its bags and bank, this character's and, with "On other characters",
-- the others' on this realm and faction (asked for), under each of the three settings, never its mail, auctions or
-- worn items; the own record whole while it loads, can't tell the faction, lacks the bank a setting asks, or is
-- switched off. Its OnChange, asked by the first count, redraws when it fires. The integration's row on General
-- (named, as the page was built, after the first registered), its switch and /tcp debug naming it. The made-up
-- provider stays registered, not loaded, after.
if not BARE then Run("the materials you hold, from an inventory addon", function()
  local L = ns.L
  local loaded, answer, lastNeed, changed, places = true, "ok", nil, nil, nil
  local ALL = { bags = true, bank = true, mail = true, auctions = true, equipped = true }
  local fake = { key = "TiboFakeInventory", name = "Fake Inventory", Api = function() return loaded and {} or nil end }
  function fake.Count(itemID, need)
    lastNeed = need
    if answer ~= "ok" then return nil, answer end
    if itemID ~= 2589 then return {}, places end
    return { { key = "Tester Stone", name = "Tester Stone", me = true, bags = 4, bank = 6, mail = 100, auctions = 100,
        equipped = 1 },
      { key = "Altone Hill", name = "Altone Hill", bags = 7, bank = 9, mail = 50 } }, places
  end
  function fake.OnChange(owner, func)
    changed = owner == "TiboCraftProfit" and func or nil
    return true
  end
  TiboHub.Registry.Add("inventory", fake)
  local db, off = TiboCraftProfitDB, TiboCraftProfitDB.off
  local function Owned(want, wantBy, what)
    local total, by = ns.Owned(2589)
    local names = {}
    for name, count in pairs(by) do names[#names + 1] = name .. "=" .. count end
    table.sort(names)
    local got = total .. " " .. table.concat(names, ",")
    assert(got == want .. " " .. wantBy, what .. ": " .. got)
  end
  local function Debug()
    local show, text = ns.ShowText, nil
    ns.ShowText = function(_, _, debug) text = debug end
    SlashCmdList.TIBOCRAFTPROFIT("debug")
    ns.ShowText = show
    return text
  end
  local ok, err = pcall(function()
    places = ALL
    assert(ns.Uses("inventory"), "the inventory integration isn't in use")
    Owned(26, "Altone Hill=16,Tester Stone=10", "every setting on")
    assert(lastNeed and lastNeed.realm and lastNeed.faction, "the other characters aren't asked on this realm and faction")
    assert(changed, "the inventory's OnChange wasn't asked for by the first count")
    db.countBags = false
    Owned(15, "Altone Hill=9,Tester Stone=6", "bags off")
    db.countBags, db.countBank = nil, false
    Owned(11, "Altone Hill=7,Tester Stone=4", "bank off")
    db.countBank, db.countAlts = nil, false
    Owned(10, "Tester Stone=10", "other characters off")
    assert(not (lastNeed and lastNeed.faction), "the faction asked for this character alone")
    db.countAlts = nil
    places = { bags = true, mail = true }
    Owned(60, "Altone=60", "a provider without the bank, the bank on: the own record")
    db.countBank = false
    Owned(11, "Altone Hill=7,Tester Stone=4", "...the bank off: the provider's bags")
    db.countBank, places = nil, ALL
    answer = "faction"
    Owned(60, "Altone=60", "the faction unknown: the own record")
    answer = "loading"
    Owned(60, "Altone=60", "loading: the own record")
    answer = "ok"
    local refreshed, refresh = false, ns.Refresh
    ns.Refresh = function() refreshed = true end
    changed()
    ns.Refresh = refresh
    assert(refreshed, "the inventory's OnChange doesn't redraw")
    Owned(26, "Altone Hill=16,Tester Stone=10", "ready")
    local text = Debug()
    assert(text:find("\n  Materials you hold, every character: Fake Inventory\n", 1, true),
      "/tcp debug doesn't name the inventory provider")
    local general, row
    for _, page in ipairs(panel.pages) do if page.key == "general" then general = page end end
    for _, w in ipairs(S.all) do
      if w.tipTitle == "Syndicator" and w.tipText and Inside(w, { general })
        and w.tipText:find(L["Its count of the materials you and your other characters hold, in place of " ..
          "TiboCraftProfit's own"], 1, true) then row = w end
    end
    assert(row, "no inventory row on General")
    TiboCraftProfitDB.off = { TiboFakeInventory = true }
    assert(ns.SwitchedOff("inventory") and not ns.Uses("inventory"), "the inventory switch isn't its own")
    Owned(60, "Altone=60", "switched off: the own record")
    assert(Debug():find("\n  Materials you hold, every character: Fake Inventory (switched off in Settings)\n", 1, true),
      "/tcp debug doesn't say the inventory provider is switched off")
  end)
  loaded, TiboCraftProfitDB.off = false, off
  db.countBags, db.countBank, db.countAlts = nil, nil, nil
  assert(ok, err)
  Owned(60, "Altone=60", "the provider unloaded: the own record")
end) end
-- Whether an item sells, from every kind of evidence at once (ns.SellEvidence): this house's pace (AHledger's stand-in,
-- set for one crafted item), a made-up region-wide sales addon with a sale rate in each tier (and a big batch at few
-- units a day, capped at slow); your auctions in Journalator's stand-in and the made-up addon's second provider table's
-- record of yours change nothing. Confidence's starting chance and reasons (a made-up batch that costs
-- 1c, so it has a profit), Sell: Safe's veto, the switch and /tcp debug (the addon named once for its two tables). The
-- made-up addon stays registered, not loaded, after.
if not BARE then Run("whether it sells, from every source", function()
  local L, Registry = ns.L, TiboHub.Registry
  local spellID
  for _, id in ipairs(S.tailoring) do
    local r = ns.Recipes[id]
    if not spellID and r.m and S.Price(r.m[1]) and ns.Evaluate(id, "auction", 1).soldTo == "auction" then spellID = id end
  end
  assert(spellID, "no crafted item sold on the auction house")
  local itemID = ns.Recipes[spellID].m[1]
  local name, price = GetItemInfo(itemID) or ns.ItemName(itemID), S.Price(itemID)
  local house, region, loaded = {}, {}, true
  local fake = { key = "TiboFakeRegion", name = "Fake Region", Api = function() return loaded and {} or nil end,
    Evidence = function(id) -- `few`: none sold a day, given as nil
      if id == itemID and region.rate then
        return { scope = "region", rate = region.rate, perDay = not region.few and (region.perDay or 500) or nil }
      end
      local row = region.all and AHledgerAPI.GetPrice(id)
      if row then return { scope = "region", rate = 0.5, perDay = row.soldPerDay * 0.5 / 3 } end
    end }
  Registry.Add("sales", fake)
  -- Its second provider table, as an addon with two kinds of evidence registers: your record, rate `region.yours`.
  Registry.Add("sales", { key = fake.key, name = fake.name, Api = fake.Api, Evidence = function(id)
    if id == itemID and region.yours then return { scope = "yours", rate = region.yours, days = 180 } end
  end })
  local api, getPrice, off, journal = AHledgerAPI, AHledgerAPI.GetPrice, TiboCraftProfitDB.off, S.journal
  AHledgerAPI.GetPrice = function(id) -- no falling price, so the pace alone moves the chance
    if id ~= itemID then return getPrice(id) end
    return house.perDay and { quantity = 0, soldPerDay = house.perDay, median7d = price, median30d = price,
      low30d = price, snapshot = house.seed, updated = house.updated }
  end
  local added = {}
  local function Add(section, entry)
    entry.itemName, entry.source = name, { realm = "Testrealm", faction = "Alliance", character = "Tester" }
    table.insert(journal[section], entry)
    table.insert(added, { section, entry })
  end
  local function Clear()
    for _, a in ipairs(added) do
      for i, entry in ipairs(journal[a[1]]) do if entry == a[2] then table.remove(journal[a[1]], i) break end end
    end
    added = {}
  end
  -- The pace (fast at 200 a day even with a poor rate, none without), the region's rate and a seeded house row; read afresh.
  local function Set(perDay, rate, seed)
    house.perDay, house.seed, region.rate = perDay, seed, rate
    ns.IntegrationChanged()
  end
  local e = ns.Evaluate(spellID, "auction", 1)
  local made = setmetatable({ batch = setmetatable({ cost = 1 }, { __index = e.batch }) }, { __index = e })
  local function Confidence() -- also whether the chance is only a guess
    local _, why, chance, _, guess = ns.Confidence(spellID, made, 1, "auction")
    return chance, table.concat(why, "; "), guess
  end
  local function Kinds()
    local kinds = {}
    for _, voice in ipairs(ns.SellEvidence(itemID, 1)) do
      kinds[#kinds + 1] = voice.kind .. (voice.weak and "?" or "")
    end
    return table.concat(kinds, ",")
  end
  local function Near(a, b) return math.abs(a - b) < 1e-9 end
  local function Has(text, part) return text:find(part, 1, true) ~= nil end
  local function Debug()
    local show, text = ns.ShowText, nil
    ns.ShowText = function(_, _, debug) text = debug end
    SlashCmdList.TIBOCRAFTPROFIT("debug")
    ns.ShowText = show
    return text
  end
  local function SafeSays(part)
    local details = ns.RecipeDetails(spellID, "safe", 1)
    for _, line in ipairs(details.lines) do if Has(line, part) then return true end end
    return false
  end
  local ok, err = pcall(function()
    Set(200, nil)
    local fast, why, guess = Confidence()
    assert(Kinds() == "house" and Has(why, ns.PaceNames[1]) and not guess, "the house alone: " .. Kinds() .. ", " .. why)
    local after = fast / 0.9 -- what the later reasons multiply it by, the same in every case
    assert(ns.Evaluate(spellID, "safe", 1).soldTo == "auction", "Sell: Safe doesn't count a fast seller's sale")
    -- The region alone: its rate's tier (from 0.3, steady).
    Set(nil, 0.35)
    local chance, text = Confidence()
    local said = string.format(L["%s: %s, %d%% of auctions sell (region)"], "Fake Region", ns.PaceNames[2], 35)
    assert(Kinds() == "region" and Near(chance, 0.7 * after) and Has(text, said), "the region alone: " .. text)
    -- Both say it sells fast (the region from 0.5): their mean.
    Set(200, 0.8)
    chance, text = Confidence()
    said = string.format(L["%s: %s, %d%% of auctions sell (region)"], "Fake Region", ns.PaceNames[1], 80)
    assert(Near(chance, 0.9 * after) and Has(text, string.format(L["%d sources agree"], 2)) and Has(text,
      ns.PaceNames[1]) and Has(text, said), "agreeing sources: " .. chance .. ", " .. text)
    -- The region slow (from 0.1): the lowest, but no veto, so Sell: Safe still counts the auction sale.
    Set(200, 0.12)
    chance, text = Confidence()
    said = string.format(L["%s: %s, %d%% of auctions sell (region)"], "Fake Region", ns.PaceNames[3], 12)
    assert(Near(chance, 0.4 * after) and Has(text, L["the sources disagree, so the lowest counts"])
      and Has(text, said), "a slow region: " .. chance .. ", " .. text)
    assert(not ns.SellVeto(itemID, 1) and ns.Evaluate(spellID, "safe", 1).soldTo == "auction",
      "a slow region vetoes Sell: Safe")
    -- The house says fast, the region that it barely sells (under 0.1): the lowest, both shown, and Sell: Safe counts
    -- no auction sale.
    Set(200, 0.08)
    chance, text = Confidence()
    said = string.format(L["%s: %s, %d%% of auctions sell (region)"], "Fake Region", ns.PaceNames[4], 8)
    assert(Near(chance, 0.1 * after) and Has(text, L["the sources disagree, so the lowest counts"])
      and Has(text, ns.PaceNames[1]) and Has(text, said), "disagreeing sources: " .. chance .. ", " .. text)
    assert(ns.SellVeto(itemID, 1).source == "Fake Region", "the region's no doesn't veto Sell: Safe")
    assert(ns.Evaluate(spellID, "safe", 1).soldTo ~= "auction", "Sell: Safe counts a sale the region says won't be")
    assert(SafeSays(string.format(L["another source says it doesn't sell, %s"], said)),
      "the details don't say which source kept Sell: Safe off the auction house")
    -- A good rate, but none sold a day across the region: it barely sells, and vetoes too.
    region.few = true
    Set(200, 0.8)
    chance, text = Confidence()
    said = string.format(L["%s: %d%% of auctions sell, but hardly any a day (region)"], "Fake Region", 80)
    assert(Near(chance, 0.1 * after) and Has(text, said) and ns.SellVeto(itemID, 1), "none a day: " .. text)
    region.few = nil
    -- A good rate at 2 a day per house: one sells fast; a batch of 40 takes the barely limit's days or more, so slow,
    -- said by its units a day, and no veto (a floor); 25 a day said rounded.
    region.perDay = 2
    Set(nil, 0.8)
    local one, batch = ns.SellEvidence(itemID, 1)[1], ns.SellEvidence(itemID, 40)[1]
    said = string.format(L["%s: %s, %d%% of auctions sell (region)"], "Fake Region", ns.PaceNames[1], 80)
    assert(one.kind == "region" and Near(one.chance, 0.9) and one.text == said, "one at 2 a day: " .. one.text)
    said = string.format(L["%s: %s, about %s a day sell per auction house (region)"], "Fake Region", ns.PaceNames[3],
      "2.0")
    assert(batch.kind == "region" and Near(batch.chance, 0.4) and batch.text == said and not ns.SellVeto(itemID, 40),
      "a batch of 40 at 2 a day: " .. batch.text)
    region.perDay = 25
    Set(nil, 0.8)
    batch = ns.SellEvidence(itemID, 400)[1]
    assert(batch.text == string.format(L["%s: %s, about %s a day sell per auction house (region)"], "Fake Region",
      ns.PaceNames[3], "25"), "a batch of 400 at 25 a day: " .. batch.text)
    assert(Near(ns.SellEvidence(itemID, 40)[1].chance, 0.9), "a batch of 40 at 25 a day isn't fast")
    region.perDay = nil
    -- AHledger missing, the region addon loaded: the pace names AHledger, the first that gives rows, not installed,
    -- and the region addon stays another source, heard.
    AHledgerAPI = nil
    Set(nil, 0.35)
    local debug = Debug()
    assert(ns.ProviderName("sales") == "AHledger" and not ns.Installed("pace")
      and ns.Adapters.Pace.Credit() == string.format(L["Prices from %s"], "AHledger"), "the pace names "
      .. ns.ProviderName("sales"))
    assert(Kinds() == "region" and Has(debug, "\n  Whether it sells: Fake Region\n")
      and Has(debug, "\n  Stock column: not available, AHledger"), "without AHledger: " .. Kinds() .. "\n" .. debug)
    local _, named = debug:gsub("Whether it sells: Fake Region", "")
    local _, tsm = debug:gsub("Whether it sells: [^\n]*TradeSkillMaster", "")
    assert(named == 1 and tsm <= 1, "an addon with two provider tables named twice:\n" .. debug)
    AHledgerAPI = api
    -- Switched off: the region's no isn't heard, and /tcp debug says so.
    TiboCraftProfitDB.off = { TiboFakeRegion = true }
    Set(200, 0.08)
    assert(Kinds() == "house" and Near((Confidence()), fast) and ns.Evaluate(spellID, "safe", 1).soldTo == "auction",
      "a source switched off is heard")
    debug = Debug()
    assert(Has(debug, "\n  Whether it sells: Fake Region (switched off in Settings)"), "/tcp debug: " .. debug)
    TiboCraftProfitDB.off = off
    -- A seeded house row alone: weak, halfway to 60%, as a guess.
    Set(200, nil, true)
    chance, text, guess = Confidence()
    assert(Kinds() == "house?" and guess and Near(chance, 0.75 * after) and Has(text, string.format(L["a guess: %s"],
      string.format(L["%s, from %s's bundled data"], ns.PaceNames[1], "AHledger"))), "a seeded house: " .. text)
    -- Your own auctions, all back unsold, the latest an hour ago, and an addon's record of yours: only the market's
    -- data counts, so the chance, its reasons, the veto and the suggested price stay the same.
    Set(200, 0.35)
    chance, text = Confidence()
    local suggested = ns.SuggestedPrice(itemID).price
    for k = 1, 4 do
      Add("Posting", { time = S.NOW - k * 3600 - 86400, count = 1, buyout = 5 })
      Add("Failures", { time = S.NOW - k * 3600, count = 1, failedType = "expired" })
    end
    region.yours = 0.05
    Set(200, 0.35)
    local again, same = Confidence()
    assert(ns.YourAuctions(itemID).returned.price == 5, "your returns weren't read")
    assert(Kinds() == "house,region" and Near(again, chance) and same == text and not ns.SellVeto(itemID, 1)
      and ns.SuggestedPrice(itemID).price == suggested, "your own returns count: " .. Kinds() .. ", " .. same)
    region.yours = nil
    -- What sells a day: those gone times the region's share that sell; without a share, or far from the region's sold
    -- a day at this house's size (the lower then), in doubt.
    for _, case in ipairs({ { 200, nil, 200, "alone" }, { 200, 0.35, 70 }, { 200, 0.35, 70, share = 2, region = 40 },
      { 200, 0.35, 4, "apart", share = 2, region = 2 }, { 10, 0.5, 5, "apart", share = 2, region = 500 },
      { 200, 0.8, 0, "apart", few = true }, { 0, nil, 0 } }) do
      region.perDay, region.few = case.region, case.few
      Set(case[1], case[2])
      ns.houseShare = case.share and { t = time(), share = case.share }
      local pace = ns.Pace(itemID, 1)
      assert(Near(pace.perDay, case[3]) and pace.doubt == case[4] and (pace.perDay > 0 and Near(pace.days, 1 / case[3])
        or pace.days == math.huge), "sold a day at " .. case[1] .. " gone, region " .. tostring(case[2]) .. ": "
        .. pace.perDay .. " " .. tostring(pace.doubt))
      local lines = table.concat(ns.PaceLines(pace), "\n")
      assert(#ns.PaceLines(pace) >= 2 and Has(lines, "?") == (case[4] ~= nil), "how it comes out: " .. lines)
    end
    region.perDay, region.few = nil, nil
    -- This house's size: every item at a share of 0.5 selling a third of that in the region.
    region.all = true
    Set(200, 0.35)
    ns.Pace(itemID, 1)
    assert(ns.houseShare and ns.houseShare.share and Near(ns.houseShare.share, 3), "the house's size: "
      .. tostring(ns.houseShare and ns.houseShare.share))
    region.all = nil
    -- What's listed: the last full scan's count, every price, unless the sales addon's is newer or has no date.
    local key = next(TiboCraftProfitDB.market or {})
    local kept = key and TiboCraftProfitDB.market[key]
    local function Entry(count, buyout) return { replicateInfo = { [3] = count, [10] = buyout, [17] = itemID } } end
    S.Bus("FullScanComplete", { Entry(5, 500), Entry(2, 800), Entry(1, 0) })
    S.Drain()
    local function ListedAt(updated)
      house.updated = updated
      Set(10, nil)
      return ns.Pace(itemID, 1).listed
    end
    assert(ListedAt(time()) == 7 and ListedAt(time() + 500) == 7, "not the scan's count: " .. ListedAt(time()))
    assert(ListedAt(time() + 3600) == 0 and ListedAt(nil) == 0, "an older scan's count used, or beside an undated one")
    assert(ns.ScanListed(-1, time()) == 0, "one the scan didn't see is listed")
    -- A search's count goes before a scan's, also a later one, for an hour. Bags have an item level;
    -- of an item with random suffixes, the rows add up.
    local clock, later = time, 0
    time = function(...) return clock(...) + (... and 0 or later) end
    S.Fire("AUCTION_HOUSE_BROWSE_RESULTS_ADDED", { { itemKey = { itemID = itemID, itemLevel = 20 }, totalQuantity = 800 },
      { itemKey = { itemID = 4241, itemLevel = 15, itemSuffix = 1 }, totalQuantity = 9 },
      { itemKey = { itemID = 4241, itemLevel = 15, itemSuffix = 2 }, totalQuantity = 5 },
      { itemKey = { itemID = -2, itemLevel = 20 }, totalQuantity = 9 } })
    house.updated = time()
    Set(10, nil)
    local pace = ns.Pace(itemID, 1)
    assert(Has(table.concat(ns.PaceLines(pace), "\n"), L["Listed: the total the auction house gave, %s ago."]:match("^[^%%]+")),
      "the lines don't say it's the search's")
    assert(pace.listed == 800 and pace.searched and ns.ScanListed(-2, time()) == 0
      and ns.ScanListed(4241, time()) == 14, "not the search's: " .. pace.listed)
    S.Bus("FullScanComplete", { Entry(5, 500) })
    S.Drain()
    assert(ns.Pace(itemID, 1).listed == 800, "a scan undoes the search's count")
    later = 3700
    S.Bus("FullScanComplete", { Entry(5, 500) })
    S.Drain()
    Set(10, nil)
    pace = ns.Pace(itemID, 1)
    assert(pace.listed == 5 and not pace.searched, "a search from over an hour ago before a new scan: " .. pace.listed)
    local results, info = C_AuctionHouse.GetNumCommoditySearchResults, C_AuctionHouse.GetCommoditySearchResultInfo
    local full = C_AuctionHouse.HasFullCommoditySearchResults
    C_AuctionHouse.GetNumCommoditySearchResults = function() return 2 end
    C_AuctionHouse.GetCommoditySearchResultInfo = function(_, i) return { unitPrice = i, quantity = 30 * i } end
    for _, all in ipairs({ false, true }) do
      C_AuctionHouse.HasFullCommoditySearchResults = function() return all end
      S.Fire("COMMODITY_SEARCH_RESULTS_UPDATED", itemID)
      assert(ns.Pace(itemID, 1).listed == 90, "an item's own search, all loaded " .. tostring(all))
    end
    -- With some still to load, only more than is known counts; an item key's search, as a bag's.
    C_AuctionHouse.HasFullCommoditySearchResults = function() return false end
    C_AuctionHouse.GetNumCommoditySearchResults = function() return 1 end
    S.Fire("COMMODITY_SEARCH_RESULTS_UPDATED", itemID)
    assert(ns.Pace(itemID, 1).listed == 90, "a search half loaded lowers the count")
    C_AuctionHouse.GetItemSearchResultsQuantity = function() return 20 end
    C_AuctionHouse.HasFullItemSearchResults = function() return true end
    S.Fire("ITEM_SEARCH_RESULTS_UPDATED", { itemID = itemID, itemLevel = 30, itemSuffix = 0 })
    C_AuctionHouse.GetItemSearchResultsQuantity, C_AuctionHouse.HasFullItemSearchResults = nil, nil
    assert(ns.Pace(itemID, 1).listed == 20 and Has(Debug(), "level 30, suffix 0: 20"), "an item key's search")
    -- After a full scan with the auction house open, the quick one, whose totals count.
    local quick = {}
    function quick:InitiateScan() self.doingFullScan = true end
    local state = Auctionator.State
    Auctionator.State = { IncrementalScanFrameRef = quick }
    S.Bus("FullScanComplete", { Entry(5, 500) })
    S.Drain()
    assert(not quick.doingFullScan, "the quick scan started with the auction house closed")
    S.Fire("AUCTION_HOUSE_SHOW")
    S.Bus("FullScanComplete", { Entry(5, 500) })
    S.Drain()
    assert(quick.doingFullScan and ns.counting, "no quick scan after a full one")
    S.Bus("IncrementalScanComplete", { { itemKey = { itemID = itemID, itemLevel = 0 }, totalQuantity = 700 } })
    assert(ns.Pace(itemID, 1).listed == 700 and not ns.counting, "the quick scan's totals don't count")
    S.Fire("AUCTION_HOUSE_CLOSED")
    Auctionator.State = state
    C_AuctionHouse.GetNumCommoditySearchResults, C_AuctionHouse.GetCommoditySearchResultInfo = results, info
    C_AuctionHouse.HasFullCommoditySearchResults, time = full, clock
    house.updated = nil
    if kept then TiboCraftProfitDB.market[key] = kept end
    ns.WatchMarket()
  end)
  Clear()
  AHledgerAPI = api
  AHledgerAPI.GetPrice, TiboCraftProfitDB.off, loaded = getPrice, off, false
  ns.IntegrationChanged()
  assert(ok, err)
end) end
for _, command in ipairs({ "debug", "export", "changelog" }) do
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

-- Resizing with the kit's grip -----------------------------------------------------------------------------------
-- Every window opens at its base size without a saved one, and at the saved one in the bare run (seeded before the
-- login); a drag on both axes is laid out and saved, kept within the window's bounds; a double click on the main
-- window's grip goes back to the base. The screen has room for the sizes below at the scale "scale and place" set.
local function Drag(frame, width, height) -- as TiboQoL's tools/test.lua drags its grip
  local grip = frame.grip
  grip._scripts.OnMouseDown(grip, "LeftButton")
  frame:SetSize(width, height) -- (the game sizing it, and its OnSizeChanged)
  frame._scripts.OnSizeChanged(frame, width, height)
  grip._scripts.OnUpdate(grip, 0.016)
  grip._scripts.OnMouseUp(grip, "LeftButton")
end
local function SavedSize(name)
  local size = TiboKitDB.sizes and TiboKitDB.sizes[name]
  return size and size[1] .. "x" .. size[2] or "none"
end
local function Size(frame) return frame._w .. "x" .. frame._h end
-- The main window: 1178 by 567 at its base (UI.lua's WIDTH and HEIGHT, 18 rows of a list 810 wide), 391 high at its
-- least (10 rows); the list takes the width beyond the base and the rows the height, the details staying 320 wide.
local function ListRows()
  local made, shown = {}, 0
  for _, w in ipairs(S.all) do
    if w._frame and w._parent == main and w.cells then
      made[#made + 1] = w
      if w._shown then shown = shown + 1 end
    end
  end
  return made, shown
end
local function ListIs(width, height, rowsInView, what)
  local made, shown = ListRows()
  local listWidth = width - 368
  local _, maxOffset = main.scroll:GetMinMaxValues()
  assert(Size(main) == width .. "x" .. height, what .. ": the window is " .. Size(main))
  assert(#made >= rowsInView and main.scroll._h == rowsInView * 22 and (shown == rowsInView or maxOffset == 0
    and shown <= rowsInView), string.format("%s: %d rows made, %d shown, the scroll bar %s high, for %d in view", what,
    #made, shown, tostring(main.scroll._h), rowsInView))
  for _, row in ipairs(made) do
    assert(row._w == listWidth, what .. ": a row is " .. tostring(row._w) .. " wide, not " .. listWidth)
  end
  local at = main.scroll._points[1]
  assert(at and at.x == 12 + listWidth + 4, what .. ": the scroll bar isn't beside the list")
end
local function EveryView(what)
  for _, key in ipairs(VIEWS) do
    if Offers(key) then
      Run(what .. ", view " .. key, View, key)
      Run("timers", S.Drain)
      Exercise("main window " .. what .. ", " .. key, { main })
      TiboKit.CloseMenu()
    end
  end
  Run(what .. ", view crafts", View, "crafts")
end
if TiboCraftProfitDB.panelOpen then ns.ToggleOptions() end -- (the screen's room for the window alone)
main:Show()
Run("the main window's first size", function()
  local made = ListRows()
  if BARE then
    ListIs(1178, 500, 14, "made at the saved size")
    assert(#made == 14, "made with " .. #made .. " rows, not the saved size's 14")
  else
    ListIs(1178, 567, 18, "made at the base size")
    assert(#made == 18 and SavedSize("TiboCraftProfitWindow") == "none", "made with " .. #made .. " rows, or a size saved")
  end
end)
-- The name takes what a wider window adds, on Crafts: Disenchant from the AH, where the clicks above left it, cuts its
-- Gives first in Spanish, which a wider window gives back before the name (the views at each size follow).
Run("the sizes measured on Crafts", View, "crafts")
local nameWidth = main.headers.name._w
Run("the main window dragged wider and taller", function()
  Drag(main, 1400, 800)
  ListIs(1400, 800, 28, "dragged to 1400 by 800")
  assert(SavedSize("TiboCraftProfitWindow") == "1400x800", "saved " .. SavedSize("TiboCraftProfitWindow"))
  assert(main.headers.name._w == nameWidth + 222, "the name column is " .. main.headers.name._w .. " wide, was " ..
    nameWidth)
end)
EveryView("at 1400 by 800")
Run("the main window dragged under its least", function()
  Drag(main, 900, 200)
  ListIs(1178, 391, 10, "dragged to 900 by 200")
  assert(SavedSize("TiboCraftProfitWindow") == "1178x391", "saved " .. SavedSize("TiboCraftProfitWindow"))
end)
EveryView("at its least")
Run("the main window's grip double-clicked", function()
  main.grip._scripts.OnDoubleClick(main.grip, "LeftButton")
  ListIs(1178, 567, 18, "back to its base")
  assert(SavedSize("TiboCraftProfitWindow") == "none", "its size is still saved")
end)
-- /tcp path: 620 by 502 at its base, which is its least width, 300 high at its least; the steps' text 160 in from
-- the scroll's left, which is 60 narrower than the window.
local path = TiboCraftProfitPathWindow
local function PathIs(width, height, what)
  assert(Size(path) == width .. "x" .. height, what .. ": the window is " .. Size(path))
  local step = path.rows[1] and path.rows[1].text
  assert(path.content._w == width - 60 and step and step._w == width - 220, string.format("%s: the content %s, a " ..
    "step's text %s wide", what, tostring(path.content._w), tostring(step and step._w)))
end
Run("/tcp path resized", function()
  SlashCmdList.TIBOCRAFTPROFIT("path")
  if BARE then PathIs(700, 400, "made at the saved size") else PathIs(620, 502, "made at the base size") end
  Drag(path, 800, 600)
  PathIs(800, 600, "dragged to 800 by 600")
  assert(SavedSize("TiboCraftProfitPathWindow") == "800x600", "saved " .. SavedSize("TiboCraftProfitPathWindow"))
  Drag(path, 400, 200)
  PathIs(620, 300, "dragged under its least")
end)
-- The changelog: 420 by 326 at its base, 320 by 200 at its least; its text 50 narrower than the window.
local changelog = TiboCraftProfitChangelogWindow
local function ChangelogIs(width, height, what)
  assert(Size(changelog) == width .. "x" .. height and changelog.text._w == width - 50, string.format("%s: the " ..
    "window is %s, its text %s wide", what, Size(changelog), tostring(changelog.text._w)))
end
Run("the changelog resized", function()
  ns.ShowChangelog()
  if BARE then ChangelogIs(360, 250, "made at the saved size") else ChangelogIs(420, 326, "made at the base size") end
  Drag(changelog, 600, 500)
  ChangelogIs(600, 500, "dragged to 600 by 500")
  assert(SavedSize("TiboCraftProfitChangelogWindow") == "600x500", "saved " ..
    SavedSize("TiboCraftProfitChangelogWindow"))
  Drag(changelog, 200, 100)
  ChangelogIs(320, 200, "dragged under its least")
end)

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
-- A recipe item's tooltip: where it is had, the vendor's price, a red line when the auction house asks more; every
-- vendor and source with Shift; nothing on another item, nothing with the setting off. Items from the real data, their
-- case checked first; the auction price set for each (none in the bare run).
Run("recipe tooltips", function()
  local tip, L, lines = GameTooltip, ns.L, nil
  tip.AddDoubleLine = function(_, left, right, r, g, b) table.insert(lines, { left, right, { r, g, b } }) end
  local api = Auctionator and Auctionator.API.v1
  local auctionPrice = api and api.GetAuctionPriceByItemID
  local function Tip(itemID, shift, auction)
    if api then api.GetAuctionPriceByItemID = function(_, id) if id == itemID then return auction end end end
    IsShiftKeyDown = function() return shift end
    lines = {}
    tip.GetItem = function() return "", "item:" .. itemID .. ":0" end
    tip._scripts.OnTooltipSetItem(tip)
    return lines
  end
  local function Find(left, right) -- the index of the line that starts with `left` (and is `right`), or nil
    for i, l in ipairs(lines) do
      if l[1]:sub(1, #left) == left and (right == nil or l[2] == right) then return i end
    end
  end
  local money, dearer = ns.FormatMoney, L["Auction house: dearer than the vendor"]
  -- Sold for gold, by any vendor: the first one's line and the price; the red line only when the auction asks more.
  local gold, limited, currency, drop, many = 6349, 7088, 252765, 11615, 252801
  assert(ns.VendorSupply(gold) == "unlimited" and ns.VendorSupply(limited) == "limited", "the vendors' cases moved")
  local price = math.floor(ns.Items[gold].b * (1 - 0.05 * ns.BarteringRanks()) + 0.5)
  local vendor = L["Buy recipe: %s"]:format("")
  Tip(gold, false, 99999)
  assert(lines[1] and lines[1][1]:sub(1, #vendor) == vendor and lines[1][2] == money(price),
    "no vendor line: " .. tostring(lines[1] and lines[1][1]))
  local warning = Find(dearer, money(99999))
  assert((warning ~= nil) == (api ~= nil), "the auction house's dearer line")
  assert(not warning or lines[warning][3][1] == 1 and lines[warning][3][2] < 0.5, "the dearer line isn't red")
  Tip(gold, false, 1)
  assert(#lines == 1 and not Find(dearer), "a cheaper auction warned")
  -- With Shift: every vendor with its place, the stock of one visited.
  S.Visit(102, { gold, ns.Items[gold].b, -1 })
  local vendors = ns.RecipeVendors(gold)
  Tip(gold, true, 99999)
  assert(#vendors > 1, "one vendor only")
  local seen, other
  for _, v in ipairs(vendors) do
    local mark = v.usable == false and "|cffff4040" .. L[" (other faction)"] .. "|r" or ""
    assert(Find("  " .. v.name .. mark, ns.VendorPlace(v) or L["place unknown"]), "Shift left out " .. v.name)
    seen, other = seen or v.seen, other or mark ~= ""
  end
  assert(other, "no other faction's vendor")
  assert(seen and Find("  " .. L["  No limit on your visit of %s."]:format(date(ns.DAY_FORMAT, seen))), "no stock line")
  -- Few at its vendors.
  Tip(limited, false, 1)
  assert(lines[1][1]:sub(1, #L["Buy recipe (limited): %s"]:format("")) == L["Buy recipe (limited): %s"]:format(""),
    "not limited: " .. lines[1][1])
  -- A vendor's recipe that drops too: its sources under the vendors with Shift, "Recipe from" on the first.
  local drops = 5772
  assert(ns.VendorSupply(drops) and ns.RecipeSource(drops).price, "the vendor and drop case moved")
  Tip(drops, true, 1)
  local first = Find("  " .. L["Recipe from"], L["Drop:"] .. " Westfall (Defias Renegade Mage)")
  assert(first and lines[first + 1][1] == "   " and lines[first + 1][2]:find("Hillsbrad", 1, true),
    "the sources under the vendors")
  -- Not sold for gold: the data's sources on the right, "Recipe from" on the first only, no price, at most three
  -- without Shift.
  local from = L["Recipe from"]
  local function Only(left, right) return #lines == 1 and lines[1][1] == left and lines[1][2] == right end
  Tip(currency, false, 99999)
  assert(Only(from, L["Vendor"] .. " (30 Merchant's Favor)"), "currency: " .. tostring(lines[1] and lines[1][2]))
  Tip(drop, false, 99999)
  assert(Only(from, L["Drop:"] .. " Blackrock Depths (Plans, Trash)"), "drop: " .. tostring(lines[1] and lines[1][2]))
  Tip(13493, false, 99999) -- Recipe: Greater Arcane Elixir, as seen in game
  assert(Only(from, L["World drop"] .. " (level 51–61)"), "world drop: " .. tostring(lines[1] and lines[1][2]))
  local manyWhere = ns.Recipes[ns.PatternItems()[many]].w
  assert(#Tip(many, false, 1) == 3 and #Tip(many, true, 1) == #manyWhere, "the cut")
  assert(lines[1][1] == from and lines[1][2] == L["Drop:"] .. manyWhere[1]:sub(#"Drop:" + 1), "the first source")
  for i = 2, #lines do assert(lines[i][1] == " ", "a label on source " .. i .. ": " .. lines[i][1]) end
  -- A reputation: its line, not again among the sources.
  local wants = L["Needs reputation: %s"]:format("Argent Dawn (Honored)")
  Tip(19216, false, 1)
  assert(Find(wants), "no reputation line")
  Tip(276975, false, 1)
  assert(#lines == 1 and Find(L["Needs reputation: %s"]:format("Nightclaw Druids (Friendly)")), "reputation twice")
  -- No red line when no vendor would sell to the character: all the other faction's (SkillUp's vendor made so, the
  -- NPC database's two Horde ones), or a reputation known to be too low; one not known still warns.
  local sources = SkillUpForever.API.RecipeSources
  SkillUpForever.API.RecipeSources = function() return { vendors = { { name = "Vendor Vel", usable = false } } } end
  local horde = 22307
  assert(ns.RecipeVendors(horde)[1].usable == false and ns.RecipeSource(horde).price, "the other faction's case moved")
  Tip(horde, false, 99999)
  assert(lines[1][1]:sub(1, #vendor) == vendor and not Find(dearer), "warned of the other faction's vendor")
  SkillUpForever.API.RecipeSources = sources
  local english, reputation = ns.EnglishClient, C_Reputation
  ns.EnglishClient = true -- (the reputation list is read on an English client only)
  for _, c in ipairs({ { 5, false }, { 6, true }, { nil, true } }) do -- Argent Dawn: Friendly, Honored, not listed
    C_Reputation = { GetNumFactions = function() return c[1] and 1 or 0 end,
      GetFactionDataByIndex = function() return { name = "Argent Dawn", reaction = c[1] } end }
    Tip(19216, false, 99999)
    assert(Find(wants) and (Find(dearer) ~= nil) == (c[2] and api ~= nil),
      "standing " .. tostring(c[1]) .. ": the dearer line " .. (Find(dearer) and "shown" or "not shown"))
  end
  ns.EnglishClient, C_Reputation = english, reputation
  -- A good time to buy or sell it: each step of the scale, and how often it was right; nothing when it can't tell.
  local timing, signed = ns.Timing, nil
  ns.Timing = function() return signed end
  for step, title in ipairs({ L["Good time to buy"], L["Auction price as usual"], L["Fair time to sell"],
    L["Good time to sell"], L["Best time to sell"] }) do
    signed = { step = step, pct = 18, right = step ~= 2 and 59 or nil }
    Tip(2589, false, 1)
    local far, often = ns.TimingText(signed)
    assert(Find(title, ns.TimingScale(signed)) == 1 and #lines == (far and 3 or 1), "step " .. step .. "'s title")
    assert(not far or Find("  " .. far) == 2 and Find("  " .. often) == 3, "step " .. step .. "'s reasons")
  end
  signed = false
  assert(#Tip(2589, false, 1) == 0, "a step with too little known")
  ns.Timing = timing
  -- Not a recipe item; the setting off.
  assert(not ns.RecipeSource(2589) and #Tip(2589, true, 99999) == 0, "lines on linen cloth")
  TiboCraftProfitDB.tooltip = false
  assert(#Tip(gold, true, 99999) == 0, "lines with the setting off")
  TiboCraftProfitDB.tooltip = nil
  if api then api.GetAuctionPriceByItemID = auctionPrice end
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
-- What's Training's recipe sources, a stand-in of its data, loaded: a vendor of a pattern SkillUp has none for is
-- among who sells it, and a pattern's lines from it name it; without SkillUp the crafting integration still names
-- SkillUp, not installed (recipe sources alone give no trainer levels or routes). Both put back at the end.
Run("recipe sources after SkillUp's", function()
  local horde, plain = 22307, nil -- plain: a recipe with a pattern and no lines of its own
  for id, recipe in pairs(ns.Recipes) do
    if recipe.ri and not recipe.w and (not plain or id < plain) then plain = id end
  end
  local api, skillUp, sources = SkillUpForever.API, SkillUpForever, SkillUpForever.API.RecipeSources
  api.RecipeSources = function() return nil, "none" end
  WhatsTraining_RecipeSourcesData = { sources = { { kind = "npc", id = 99901, name = "Vendor Wit",
    places = { { area = 12 } } } }, recipes = { [ns.PatternItems()[horde]] = { vendors = { 1 } }, [plain] = { vendors = { 1 } } } }
  ns.IntegrationChanged()
  local ok, err = pcall(function()
    local lines, from = ns.PatternWhere(plain)
    assert(lines and lines[1]:find("Vendor Wit", 1, true) and from == "What's Training? - Recipe Sources",
      "a pattern's lines from What's Training? don't name it: " .. tostring(from))
    local found
    for _, v in ipairs(ns.RecipeVendors(horde)) do if v.name == "Vendor Wit" then found = v end end
    assert(found and found.npc == 99901 and found.usable == true, "What's Training's vendor isn't among who sells it")
    SkillUpForever = nil
    for _, integration in ipairs(ns.Integrations) do
      if integration.use == "crafting" then
        assert(integration.name == "SkillUp Forever" and not ns.Installed("crafting"),
          "recipe sources alone taken for the crafting addon: " .. tostring(integration.name))
      end
    end
  end)
  SkillUpForever, api.RecipeSources, WhatsTraining_RecipeSourcesData = skillUp, sources, nil
  ns.IntegrationChanged()
  assert(ok, err)
end)
-- A price addon other than the first (bare: no price addon is loaded): two made-up price providers, after the ones
-- TiboHub has, loaded only here. The first alone, with no price for any material: the window says it has none yet,
-- not to scan (no auction addon is loaded). With the second too, which prices every item and asks for a credit line:
-- the list has prices, and a recipe's details name the second and show its credit; its prices undated, then from its
-- bundled data, then switched off (Confidence, the notes, the names). Both unloaded at the end; the
-- price addon check keeps its "has prices" once true, so this runs after every case that wants none.
if BARE then Run("a price from another price addon", function()
  local L, Registry = ns.L, TiboHub.Registry
  local on = {}
  local first = { key = "TiboFakePrices", name = "Fake Prices", priority = -10,
    Api = function() return on.first and {} or nil end, Price = function() return nil end }
  local second = { key = "TiboFakeShared", name = "Fake Shared", priority = -11,
    Api = function() return on.second and {} or nil end,
    Price = function(_, itemID) return 1000 + itemID % 997 end, Credit = function() return "Fake Shared credit" end }
  Registry.Add("prices", first)
  Registry.Add("prices", second)
  local function Shows(text)
    for _, w in ipairs(S.all) do
      if w._kind == "FontString" and w._text and w._text:find(text, 1, true) and Visible(w) then return true end
    end
    return false
  end
  local ok, err = pcall(function()
    on.first = true
    assert(not ns.HasPrices(), "a price before any price addon has one")
    if not main._shown then SlashCmdList.TIBOCRAFTPROFIT("") end
    main.search:SetText("")
    View("crafts")
    ns.ControlSet("filter", 5) -- All recipes
    assert(Shows(string.format(L["%s has no price for any material yet: TiboCraftProfit takes every price from it."],
      "Fake Prices")), "the window doesn't say the price addon has no price yet")
    assert(not Shows(string.format(L["Open the auction house and run a scan with %s: TiboCraftProfit takes every " ..
      "price from it."], "Fake Prices")), "the window asks for a scan with no auction addon loaded")
    on.second = true
    -- One draw of the whole list asks the second for each item's price about once: the draw keeps each answer, a
    -- walk past the first included; Prices.Source and Age walk again apart.
    S.Drain() -- (a draw already due, apart)
    local asked, items, price = 0, {}, second.Price
    second.Price = function(caller, itemID)
      asked, items[itemID] = asked + 1, true
      return price(caller, itemID)
    end
    ns.Refresh() -- as on the price addon's OnChanged
    S.Drain()
    second.Price = price
    local distinct = 0
    for _ in pairs(items) do distinct = distinct + 1 end
    assert(distinct > 100 and asked <= distinct * 1.5, "a draw asks a price addon " .. asked .. " times for " ..
      distinct .. " items")
    -- ...and keeps none past the draw: a price that changes with no OnChanged (TradeSkillMaster and AHledger never
    -- fire it) is read anew after it, a price none had before too.
    local before = ns.AuctionNet(2589) -- Linen Cloth
    second.Price = function(caller, itemID) if itemID == 2589 then return 777777 end return price(caller, itemID) end
    local changed = ns.AuctionNet(2589)
    second.Price = function(caller, itemID) if itemID ~= 2589 then return price(caller, itemID) end end
    local gone = ns.AuctionNet(2589)
    second.Price = price
    assert(before and changed and changed ~= before and not gone, "a price kept past a draw")
    assert(ns.HasPrices(), "no prices from the second price addon")
    local row
    for _, w in ipairs(S.all) do
      if w._frame and w._parent == main and w.cells and w.e and Visible(w) and w.e.profit then row = w break end
    end
    assert(row, "no recipe in the list has a price")
    Click(row)
    local text = main.detail._text or ""
    local named = string.format(L["|cffa0a0a0Auction prices from %s, which %s has none for: %s.|r"], "Fake Shared",
      "Fake Prices", "\1"):match("^[^\1]*")
    assert(text:find(named, 1, true), "the details don't name the second price addon: " .. text)
    assert(text:find("Fake Shared credit", 1, true), "the details don't show its credit line")
    -- A recipe to resell (one a vendor sells for gold): its auction price has no date, from the second, with its
    -- credit; not listed in the Resell view, which wants a date (most days ago).
    local lines = table.concat(ns.DetailLines(ns.VendorRecipeDetails(6349)), "\n")
    assert(lines:find(L["Auction price"] .. ": " .. L["date unknown"] .. " · " .. string.format(L["from %s"],
      "Fake Shared"), 1, true), "a recipe to resell's auction price doesn't say whose it is: " .. lines)
    assert(lines:find("Fake Shared credit", 1, true), "...nor its credit line")
    -- Its prices have no date: Confidence says so and lowers the chance as for a price two days old or more (half
    -- what it is once the second dates its prices as seen today). From its bundled data: said so, there and in the
    -- "from" note. Switched off in Options: no price from it. Both price addons named in the texts that name them.
    assert(ns.PriceNames() == string.format(L["%s and %s"], "Fake Prices", "Fake Shared"), "the price addons' names")
    local spell, made
    for id, recipe in pairs(ns.Recipes) do
      local e = recipe.m and ns.Evaluate(id, "auction", 1)
      if e and e.soldTo == "auction" and e.revenue and e.batch and e.batch.cost and e.revenue > e.batch.cost
        and (not spell or id < spell) then spell, made = id, e end
    end
    assert(spell, "no recipe sells at a profit at the second's prices")
    local _, why, undated = ns.Confidence(spell, made, 1)
    local reason = string.format(L["price from %s, with no date"], "Fake Shared")
    assert(table.concat(why, "\n"):find(reason, 1, true), "Confidence doesn't say the price has no date")
    second.Age = function() return 0 end
    local _, whyDated, dated = ns.Confidence(spell, made, 1)
    second.Age = nil
    assert(not table.concat(whyDated, "\n"):find(reason, 1, true), "a dated price said to have no date")
    assert(math.abs(undated - dated * 0.5) < 1e-9, "an undated price's chance isn't half: " .. undated .. ", " .. dated)
    second.Bundled = function() return true end
    local bundled = string.format(L["%s's bundled data"], "Fake Shared")
    _, why = ns.Confidence(spell, made, 1)
    assert(table.concat(why, "\n"):find(string.format(L["price from %s, with no date"], bundled), 1, true),
      "Confidence doesn't say the price is from the bundled data")
    lines = table.concat(ns.DetailLines(ns.VendorRecipeDetails(6349)), "\n")
    assert(lines:find(string.format(L["from %s"], bundled), 1, true), "the from note doesn't say bundled: " .. lines)
    second.Bundled = nil
    local off = TiboCraftProfitDB.off
    TiboCraftProfitDB.off = { TiboFakeShared = true }
    ns.IntegrationChanged()
    assert(not ns.HasPrices() and not ns.AuctionNet(made.recipe.m[1]), "a switched-off price addon still prices")
    assert(ns.PriceNames() == "Fake Prices", "a switched-off price addon still named")
    TiboCraftProfitDB.off = { TiboFakePrices = true } -- the first loaded off: the second the one the texts name
    ns.IntegrationChanged()
    assert(ns.ProviderName("prices") == "Fake Shared" and not ns.PriceFrom(made.recipe.m[1]),
      "the texts still name a switched-off first price addon")
    TiboCraftProfitDB.off = off
    ns.IntegrationChanged()
    assert(ns.HasPrices(), "switched on again: no prices")
    -- Undated prices in the other lists: Disenchant from the AH and Resell want a date, so list none; every
    -- view draws, its first row's details too.
    for _, list in ipairs({ "deals", "resell" }) do
      View(list)
      for _, w in ipairs(S.all) do
        assert(not (w._frame and w._parent == main and w.cells and w.e and Visible(w)),
          list .. " lists an item with an undated price")
      end
    end
    View("crafts")
    ns.ControlSet("filter", 5)
    for _, key in ipairs({ "cooldowns", "disenchant", "flow" }) do
      View(key)
      for _, w in ipairs(S.all) do
        if w._frame and w._parent == main and w.cells and w.e and Visible(w) then Click(w) break end
      end
    end
    View("crafts")
  end)
  on.first, on.second = false, false
  ns.ClearCraftsCache()
  assert(ok, err)
end) end
-- Another addon behind a surface (bare: AHledger and Journalator aren't loaded): a made-up sales provider and a
-- made-up ledger provider, registered after them and loaded. The integrations' names, keys and off switches, /tcp
-- debug and the Flow view's "isn't loaded" name the one the surface reads from; with neither loaded, the first
-- registered that has the function the data comes from. The sales one has no credit line: the credit names it. Ahead
-- of both, a partial provider of each, loaded too, without the function the data comes from (Row, Log): never the one
-- named. All stay registered, not loaded, so
-- the runs above never see them; the partial ones stay first, so this case runs last, and none after reads a name.
if BARE then Run("the provider each surface reads from", function()
  local L, Registry = ns.L, TiboHub.Registry
  local loaded = true
  local sales = { key = "TiboFakeSales", name = "Fake Sales", Api = function() return loaded and {} or nil end,
    Row = function() return nil end }
  local ledger = { key = "TiboFakeLedger", name = "Fake Ledger", Api = function() return loaded and {} or nil end,
    Log = function() return {} end }
  local partialSales = { key = "TiboFakeFirstSales", name = "Fake First Sales", priority = 1,
    Api = function() return loaded and {} or nil end, Credit = function() return "Fake First credit" end }
  local partialLedger = { key = "TiboFakeFirstLedger", name = "Fake First Ledger", priority = 1,
    Api = function() return loaded and {} or nil end, Totals = function() return nil end }
  Registry.Add("sales", sales)
  Registry.Add("ledger", ledger)
  Registry.Add("sales", partialSales)
  Registry.Add("ledger", partialLedger)
  local off = TiboCraftProfitDB.off
  local function Integration(use)
    for _, integration in ipairs(ns.Integrations) do if integration.use == use then return integration end end
  end
  local function Debug()
    local show, text = ns.ShowText, nil
    ns.ShowText = function(_, _, debug) text = debug end
    SlashCmdList.TIBOCRAFTPROFIT("debug")
    ns.ShowText = show
    return text
  end
  local function Has(text, line) return text:find("\n  " .. line .. "\n", 1, true) ~= nil end
  local function FlowSays(name) -- the Flow view's details and status bar say `name` isn't loaded
    if not main._shown then SlashCmdList.TIBOCRAFTPROFIT("") end
    View("crafts")
    View("flow")
    return (main.detail._text or ""):find(string.format(L["%s isn't loaded"], name), 1, true)
      and main.status._text:find(string.format(L["Purchases and sales come from %s, which isn't loaded."], name), 1,
        true)
  end
  local ok, err = pcall(function()
    TiboCraftProfitDB.off = { AHledger = true, Journalator = true } -- the first ones' switches: not these
    ns.IntegrationChanged()
    local pace, log = Integration("pace"), Integration("ledger")
    assert(pace.key == "TiboFakeSales" and pace.name == "Fake Sales" and ns.Installed("pace") and ns.Uses("pace"),
      "the sales integration isn't the loaded provider's: " .. tostring(pace.name))
    assert(log.key == "TiboFakeLedger" and log.name == "Fake Ledger" and ns.Uses("ledger"),
      "the ledger integration isn't the loaded provider's: " .. tostring(log.name))
    assert(ns.Adapters.Pace.key == sales.key and ns.Adapters.Ledger.key == ledger.key, "a seam's provider is another")
    assert(ns.Flow().source == "TiboFakeLedger", "the flow's source is " .. tostring(ns.Flow().source))
    assert(Registry.Pick("sales") == partialSales and Registry.Pick("ledger") == partialLedger,
      "the partial providers aren't the first loaded")
    assert(ns.ProviderName("sales") == "Fake Sales" and ns.ProviderName("ledger") == "Fake Ledger",
      "a partial provider is named: " .. ns.ProviderName("sales") .. ", " .. ns.ProviderName("ledger"))
    assert(ns.Adapters.Pace.Credit() == string.format(L["Prices from %s"], "Fake Sales"),
      "the credit is " .. tostring(ns.Adapters.Pace.Credit()))
    if not main._shown then SlashCmdList.TIBOCRAFTPROFIT("") end
    View("crafts")
    ns.ControlSet("filter", 5) -- All recipes: a list of items has no Stock title
    for _, tip in ipairs({ { "Stock", main.headers.stock.tipText }, { "Sell", main.sellDropdown.tipText } }) do
      assert(tip[2] and tip[2]:find("Fake Sales", 1, true) and not tip[2]:find("Fake First", 1, true),
        tip[1] .. "'s tip doesn't name the sales provider: " .. tostring(tip[2]))
    end
    local text = Debug()
    assert(Has(text, "Stock column: Fake Sales") and Has(text, "Your last sale and return: Fake Ledger logs"),
      "/tcp debug doesn't name the loaded providers")
    TiboCraftProfitDB.off = { TiboFakeSales = true, TiboFakeLedger = true }
    ns.IntegrationChanged()
    assert(ns.SwitchedOff("pace") and not ns.Uses("pace") and ns.Installed("pace"), "the sales switch isn't its own")
    assert(Has(Debug(), "Your last sale and return: Fake Ledger logs (switched off in Settings)"),
      "/tcp debug doesn't say the ledger provider is switched off")
    assert(FlowSays("Fake Ledger"), "the Flow view doesn't name the ledger provider switched off")
    loaded = false
    TiboCraftProfitDB.off = off
    ns.IntegrationChanged()
    assert(Registry.Providers("sales")[1] == partialSales and Registry.Providers("ledger")[1] == partialLedger,
      "the first registered isn't the partial one")
    -- The first registered that gives the data (Row, Log), not the partial ones ahead of it.
    local function Giving(surface, fn)
      for _, provider in ipairs(Registry.Providers(surface)) do
        if type(provider[fn]) == "function" then return provider end
      end
    end
    local first, firstLog = Giving("sales", "Row"), Giving("ledger", "Log")
    assert(pace.key == first.key and pace.name == first.name and not ns.Installed("pace") and log.name == firstLog.name
      and not ns.Installed("ledger"), "with none loaded, the integrations don't name the first registered that gives")
    text = Debug()
    assert(Has(text, "Stock column: not available, " .. first.name .. " (not installed)") and Has(text,
      "Your last sale and return: not available, " .. firstLog.name .. " logs (not installed)"),
      "/tcp debug doesn't name the first registered")
    assert(FlowSays(firstLog.name), "the Flow view doesn't name the first ledger registered")
  end)
  loaded, TiboCraftProfitDB.off = false, off
  ns.IntegrationChanged()
  assert(ok, err)
end) end
if LOCALE == "esES" then
  Run("Spanish shown", function()
    assert(ViewText():find("^Vista: ") and not ViewText():find("Crafts", 1, true), "View is in English: " .. ViewText())
  end)
end

-- The views View offers: every one for an enchanter; without Enchanting, not the one from the AH, and while
-- disenchanting is hidden (Options), neither Disenchant one. A view no longer offered falls back: the one from the AH
-- to the crafted one (deSource kept for when it's offered again), a hidden Disenchant to Crafts.
Run("the views offered", function()
  local L, skills = ns.L, TiboCraftProfitCharDB.skills
  local enchanting = skills.Enchanting
  main:Show()
  skills.Enchanting = enchanting or 300
  ns.Refresh()
  S.Drain()
  assert(Offered() == "advice crafts cooldowns disenchant deals resell flow", "an enchanter is offered " .. Offered())
  View("deals")
  skills.Enchanting = nil
  ns.Refresh()
  S.Drain()
  assert(Offered() == "advice crafts cooldowns disenchant resell flow", "without Enchanting: " .. Offered())
  assert(ViewText():find(L["Disenchant (crafted)"], 1, true) and Saved("tab") == "disenchant"
    and Saved("deSource") == "ah", "the AH view without Enchanting doesn't show the crafted one: " .. ViewText())
  skills.Enchanting = enchanting or 300
  ns.Refresh()
  S.Drain()
  assert(ViewText():find(L["Disenchant from the AH"], 1, true), "Enchanting again doesn't bring back the AH view")
  TiboCraftProfitDB.showDisenchant = false
  ns.Refresh()
  S.Drain()
  assert(Offered() == "advice crafts cooldowns resell flow", "with disenchanting hidden: " .. Offered())
  assert(Saved("tab") == "crafts" and ViewText():find(L["Crafts"], 1, true), "a hidden Disenchant didn't open Crafts")
  TiboCraftProfitDB.showDisenchant = nil
  skills.Enchanting = enchanting
  ns.Refresh()
  S.Drain()
end)

-- Work.lua: every view worked out a frame at each ns.Breathe lists the same as in one go, and what the game's Lua refuses
-- (stopping inside a pcall or a table.sort) is never done. Between frames the plans of What to do are put away, a new
-- choice lists nothing and says so, a price change keeps the rows until the new ones are there, and closing drops it.
Run("the lists over frames", function()
  local L, depth, frames = ns.L, 0, 0
  local real = { pcall = pcall, sort = table.sort, yield = coroutine.yield, after = C_Timer.After }
  local function Inside(fn)
    local function Out(...) depth = depth - 1 return ... end
    return function(...) depth = depth + 1 return Out(fn(...)) end
  end
  local function Slice(on)
    pcall, table.sort = on and Inside(real.pcall) or real.pcall, on and Inside(real.sort) or real.sort
    coroutine.yield = on and function(...)
      if depth > 0 then error("stopped inside a pcall or a sort", 2) end
      frames = frames + 1
      return real.yield(...)
    end or real.yield
    local ms = 0
    debugprofilestop = on and function() ms = ms + 100 return ms end or nil
  end
  local function Shown()
    local out = { main.status._text }
    for _, w in ipairs(S.all) do
      if w.cells and w.e and Visible(w) then
        for _, key in ipairs({ "name", "cost", "profit", "perHour", "confidence" }) do
          out[#out + 1] = tostring(w.cells[key]._text) .. " " .. tostring(w.cells[key]._w)
        end
      end
    end
    return table.concat(out, "\n"), #out
  end
  main:Show()
  local ok, err = xpcall(function()
    for _, key in ipairs(VIEWS) do
      for _, who in ipairs(Offers(key) and (key == "advice" and { "me", "all" } or { "" }) or {}) do
        View(key == "crafts" and "resell" or "crafts") -- (picked anew below)
        View(key)
        if who ~= "" then ns.ControlSet("adviceWho", who) end
        S.Drain()
        local want, lines = Shown()
        Slice(true)
        frames = 0
        main:Hide()
        main:Show()
        assert(frames <= 1, key .. ": more than one frame's work at once")
        if frames > 0 then
          assert(ns.Working() and Shown() == want, key .. ": opened again, the rows didn't stay until the new ones")
          assert(ns.planAll == nil and ns.planSize == nil and ns.planDisenchant == nil, key .. ": plans left on")
          ns.Refresh() -- (waits for the one under way)
        end
        S.Drain()
        assert(not ns.Working() and Shown() == want, key .. " " .. who .. " over frames:\n" .. Shown() .. "\nin one go:\n" .. want)
        if key ~= "flow" then
          assert(frames > 1, key .. " never stopped")
          View(key == "crafts" and "resell" or "crafts")
          View(key)
          local text, count = Shown()
          assert(text == L["Calculating..."] and count == 1, key .. " picked shows " .. text)
          main:Hide()
          assert(not ns.Working(), key .. ": closed, it goes on")
          main:Show()
          S.Drain()
          local again, count = Shown()
          assert(count == lines, key .. " opened again after it was dropped: " .. again)
        end
        Slice(false)
      end
    end
    -- What a full scan found, worked out beside the list: neither drops the other, and all of it is kept.
    if not BARE then
      local entries, sell = {}, ns.SellValue
      for i = 1, 30 do
        entries[i] = { replicateInfo = { [3] = 1, [10] = i % 10 == 0 and 5000 or 100, [17] = 910000 + i % 10 } }
      end
      ns.SellValue = function(id) return id >= 910000 and 400 or sell(id) end
      Slice(true)
      frames = 0
      S.Bus("FullScanComplete", entries)
      View("advice")
      assert(not ns.Bargains()[910001], "a scan worked out in one go")
      S.Drain()
      Slice(false)
      ns.SellValue = sell
      for i = 1, 9 do assert((ns.Bargains()[910000 + i] or {})[2] == 3, "a bargain lost over frames") end
      assert(not ns.Bargains()[910000], "one over the vendor's price kept")
      assert(not ns.Working() and main.status._text ~= L["Calculating..."], "the list was dropped by a scan")
    end
  end, debug.traceback)
  Slice(false)
  assert(ok, err)
end)

-- The ledger addon's log readied a store at a time (Ledger.Load), on Journalator's archive with three stores closed,
-- the last older than what is read: one opened a time, none twice, one that can't be isn't waited for, and the caller
-- told once. Nothing to ready: true at once.
if not BARE then Run("the ledger's log a piece at a time", function()
  local state, opened, told = Journalator.State.Archive, {}, 0
  local function Told() told = told + 1 end
  assert(TiboHub.Ledger.Load(0, Told) == true, "a log with no stores isn't ready")
  Journalator.Constants = { STORE_PREFIX = "store" }
  JOURNALATOR_ARCHIVE_TIMES = { 100, 200, 300, S.NOW }
  state.activeStores = { SometimesLocked = { ["store" .. S.NOW] = {} } }
  function state:Open(kind, id)
    table.insert(opened, id)
    if id == "store300" then error("damaged") end
    self.activeStores[kind][id] = {}
  end
  assert(TiboHub.Ledger.Load(250, Told) == false and TiboHub.Ledger.Load(250, Told) == false and #opened == 0,
    "closed stores are read at once")
  pcall(S.Drain, 1) -- (it raises when some are left)
  assert(#opened == 1, #opened .. " stores in the first piece")
  S.Drain()
  assert(table.concat(opened, " ") == "store300 store200" and told == 1,
    "opened " .. table.concat(opened, " ") .. ", told " .. told .. " times")
  assert(TiboHub.Ledger.Load(250, Told) == true, "read, it isn't ready")
  -- The flow says it's reading until then, and lists after.
  main:Show()
  View("flow")
  local listed = main.status._text
  JOURNALATOR_ARCHIVE_TIMES[3] = 350 -- (another store, closed)
  View("crafts")
  ns.FlowChanged()
  View("flow")
  assert(main.status._text == string.format(ns.L["Reading what %s logged..."], "Journalator"),
    "while reading, the flow says " .. main.status._text)
  S.Drain()
  assert(main.status._text == listed, "read, the flow says " .. main.status._text)
  Journalator.Constants, JOURNALATOR_ARCHIVE_TIMES, state.activeStores, state.Open = nil, nil, nil, nil
end) end

-- Saves the window loads, made again as after a reload (UI.lua run again): today's (tab and deSource), and from when
-- Disenchant from AH and Recipes to resell were Filter entries, which open on their view, the Filter as it starts;
-- with and without Enchanting, and a view no longer offered (disenchanting hidden). Last: UI.lua's functions are new
-- ones after it.
local LOADS = {
  { "an older save's filter disenchant", { filter = "disenchant", tab = "crafts" }, "disenchant", "ah", "deals" },
  { "an older save's filter resell", { filter = "resell", tab = "crafts" }, "resell", "crafted", "resell" },
  { "today's save, Disenchant from the AH", { tab = "disenchant", deSource = "ah" }, "disenchant", "ah", "deals" },
  { "today's save, Disenchant from the AH without Enchanting", { tab = "disenchant", deSource = "ah" }, "disenchant",
    "ah", "disenchant", "no enchanting" },
  { "today's save, Disenchant (crafted) while disenchanting is hidden", { tab = "disenchant", deSource = "crafted" },
    "crafts", "crafted", "crafts", "hidden" },
}
for _, load in ipairs(LOADS) do
  Run(load[1], function()
    local L, skills = ns.L, TiboCraftProfitCharDB.skills
    local enchanting = skills.Enchanting
    if TiboCraftProfitDB.panelOpen then ns.ToggleOptions() end -- docked to the window before
    main:Hide()
    TiboCraftProfitDB.showDisenchant = nil
    if load[6] == "hidden" then TiboCraftProfitDB.showDisenchant = false end
    skills.Enchanting = load[6] ~= "no enchanting" and (enchanting or 300) or nil
    local window = { sorts = {} }
    for k, v in pairs(load[2]) do window[k] = v end
    TiboCraftProfitCharDB.window = window
    assert(loadfile("UI.lua"))("TiboCraftProfit", ns)
    SlashCmdList.TIBOCRAFTPROFIT("") -- (no timers run: the UI.lua before has some, which save its own state)
    local saved = TiboCraftProfitCharDB.window
    main = TiboCraftProfitWindow
    local names = { deals = L["Disenchant from the AH"], disenchant = L["Disenchant (crafted)"], resell = L["Resell"],
      crafts = L["Crafts"] }
    assert(saved.tab == load[3] and saved.deSource == load[4] and saved.filter == "known"
      and ViewText():find(names[load[5]], 1, true), string.format("opened on %s, deSource %s, Filter %s, View says %s",
        tostring(saved.tab), tostring(saved.deSource), tostring(saved.filter), ViewText()))
    if load[5] == "deals" then
      assert(not Visible(main.filterDropdown), "Disenchant from the AH's line has the Filter")
    end
    skills.Enchanting, TiboCraftProfitDB.showDisenchant = enchanting, nil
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
