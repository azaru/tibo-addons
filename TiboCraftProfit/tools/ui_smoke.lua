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
-- The window's controls Settings hid before the filter card had them all: no longer read (the filter card, below).
TiboCraftProfitDB.hideControls = { craftMode = false, search = true, profitable = true, confident = true }
assert(Run("login", S.Login, "TiboCraftProfit"))
Run("the old window size handed to TiboKit", function()
  assert(TiboKit.WindowScale() == 1.2 and TiboCraftProfitDB.scale == nil, "TiboKit's scale is " .. TiboKit.WindowScale())
end)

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
  assert(#main._points == 1 and p.point == "TOP" and p.relPoint == "CENTER", "not held by its top at the middle")
end)
for i, tab in ipairs({ "Crafts", "Disenchant", "Upgrades", "Flow" }) do -- main.tabs' order
  main:Show()
  Run("tab " .. tab, function() main.tabs[i]._scripts.OnClick(main.tabs[i], "LeftButton") end)
  Run("timers", S.Drain)
  Exercise("main window, " .. tab, { main })
end
main:Show()
Run("tab Crafts", function() main.tabs[1]._scripts.OnClick(main.tabs[1], "LeftButton") end)
-- The filter card on Crafts: Filters folds it away and back, kept for the character, with its dot while one of the
-- tab's filters isn't as it starts; Advanced opens the line of the rarely changed ones, kept too, and counts those
-- that narrow the list, shown or not; Reset sets every one back, those on the closed advanced line too.
Run("the filter card", function()
  local function Saved(key) return TiboCraftProfitCharDB.window[key] end
  local function Click(button) button._scripts.OnClick(button, "LeftButton") end
  local function ListTop() return main.listTop._points[#main.listTop._points].y end -- the last SetPoint
  Click(main.tabs[1]) -- Crafts (Button(main, "Crafts") finds the Batch dropdown first while it reads Crafts)
  if Saved("filtersFolded") then Click(main.fold) end -- as the clicks above left it
  if Saved("advancedOpen") then Click(main.advanced) end
  if main.reset._shown then Click(main.reset) end
  assert(Saved("tab") == "crafts", "not on Crafts")
  assert(Visible(main.search) and Visible(main.profitable), "a control the old hideControls hid isn't shown")
  assert(not Visible(main.confident) and not main.fold.dot._shown, "not as it starts")
  Click(main.advanced)
  assert(Visible(main.confident) and Visible(main.craftDropdown) and Saved("advancedOpen"), "the advanced line is shut")
  Click(main.confident)
  Click(main.advanced)
  assert(not Visible(main.confident) and Saved("advancedOpen") == false, "the advanced line didn't close")
  assert(Saved("confident") and main.advanced.text._text:find("1", 1, true) and Visible(main.reset)
    and main.fold.dot._shown, "a filter on the closed advanced line isn't counted")
  local top = ListTop()
  Click(main.fold)
  assert(not main.filterBar._shown and Saved("filtersFolded") and main.fold.dot._shown, "the card didn't fold away")
  assert(ListTop() > top, "the list didn't take the card's room")
  Click(main.fold)
  assert(main.filterBar._shown and Saved("filtersFolded") == false and ListTop() == top, "the card didn't come back")
  Click(main.reset)
  assert(Saved("confident") == false and not main.reset._shown and not main.fold.dot._shown
    and not main.advanced.text._text:find("1", 1, true), "Reset left the advanced filter")
end)
for _, mode in ipairs({ "spend", "earn", "best" }) do
  Run("batch " .. mode, ns.ControlSet, "batch", mode)
  Exercise("main window, batch " .. mode, { main })
end
Run("filter Disenchant from AH", ns.ControlSet, "filter", 6)
Exercise("main window, Disenchant from AH", { main })
-- Another size for every Tibo window; a drag leaves the window held by its top left corner, kept by the kit.
Run("scale and place", function()
  assert(TiboKit.SetWindowScale(80) and TiboKit.WindowScale() == 0.8, "the size wasn't set")
  main._scripts.OnDragStop(main)
  local at = TiboKitDB.windows.TiboCraftProfitWindow
  assert(at[1] == "TOPLEFT" and at[2] == "BOTTOMLEFT", "kept by its " .. tostring(at[1]))
end)
Run("timers", S.Drain)

-- The settings panel, docked beside the main window: each page's controls on their own, since a click on another
-- page's button or on the panel's close button hides them; then the window with the panel.
Run("open /tcp config", SlashCmdList.TIBOCRAFTPROFIT, "config")
local panel = Button(main, "Prices")._parent
assert(panel._shown and #panel.pages == 4, "the settings panel didn't open with its four pages")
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
Run("forget saved auctions", function() StaticPopupDialogs.TIBOCRAFTPROFIT_FORGET_MARKET.OnAccept() end)

-- /tcp path, the debug and export text window, the changelog again, and /tcp rested (TiboKit's window).
Run("open /tcp path", SlashCmdList.TIBOCRAFTPROFIT, "path")
Exercise("path", { TiboCraftProfitPathWindow })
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
