local addonName, ns = ...

-- TiboCraftProfit's options window, opened with /tcp config, the window's Options button and a right-click on the
-- minimap button. It's a window of its own because opening the game's options closes the auction house,
-- profession windows, bags and the TiboCraftProfit window; Options > AddOns > TiboCraftProfit only links to it.
-- Each control reads its setting when shown.

local Kit = TiboKit
local panel
local refreshers = {}

StaticPopupDialogs.TIBOCRAFTPROFIT_FORGET_MARKET = {
  text = "Forget the auctions TiboCraftProfit has seen on this realm? Batches are priced from Auctionator's lowest " ..
    "prices until a full scan, a search or Scan materials sees them again.",
  button1 = YES, button2 = NO,
  OnAccept = function()
    ns.ForgetMarket()
    if panel and panel:IsShown() then for _, refresh in ipairs(refreshers) do refresh() end end
  end,
  timeout = 0, whileDead = true, hideOnEscape = true,
}

-- A page in the game's options that opens the window, where the client has one.
local function RegisterLink()
  local page = CreateFrame("Frame")
  page.name = "TiboCraftProfit"
  local text = page:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  text:SetPoint("TOPLEFT", 16, -16)
  text:SetText("TiboCraftProfit's options open in a window of their own, so your other windows stay open.")
  local button = Kit.FlatButton(page, 160, "Open TiboCraftProfit options", function()
    for _, f in ipairs({ SettingsPanel, InterfaceOptionsFrame }) do
      if f and f:IsShown() then HideUIPanel(f) end
    end
    ns.OpenOptions()
  end)
  button:SetHeight(22)
  button:SetPoint("TOPLEFT", text, "BOTTOMLEFT", 0, -12)
  if Settings and Settings.RegisterCanvasLayoutCategory and Settings.RegisterAddOnCategory then
    Settings.RegisterAddOnCategory(Settings.RegisterCanvasLayoutCategory(page, "TiboCraftProfit"))
  elseif InterfaceOptions_AddCategory then
    InterfaceOptions_AddCategory(page)
  end
end

-- The kit's text colors for the game fonts Options writes with: titles in gold, labels in white, help in grey.
local COLORS = { GameFontNormalLarge = Kit.C_GOLD, GameFontNormal = Kit.C_GOLD, GameFontHighlight = Kit.C_TEXT,
  GameFontDisableSmall = Kit.C_MUTED }

local function Create()
  -- The pages sit under the header, which is DOWN pixels taller than the title band they were laid out under.
  local DOWN = ns.BAND_HEIGHT - 26
  local window = ns.Window("TiboCraftProfitOptionsPanel", 850, 796 + DOWN, "TiboCraftProfit: options", "DIALOG")
  window:SetClampedToScreen(true)
  -- Three pages, switched by the tabs in the header: General (p), Columns & details (layout) and Filters.
  local function Page()
    local page = CreateFrame("Frame", nil, window)
    page:SetPoint("TOPLEFT", 0, -DOWN)
    page:SetPoint("BOTTOMRIGHT")
    return page
  end
  local p = Page()

  local y, col = -32, 0 -- col: the x where the column being laid out starts
  local function Text(parent, font, text, x, dy)
    local s = Kit.Text(parent, font, COLORS[font])
    s:SetPoint("TOPLEFT", x + col, y + (dy or 0))
    s:SetJustifyH("LEFT")
    s:SetText(text)
    return s
  end
  local lastHelp
  local function Help(text) -- a grey line under a setting
    local s = Text(p, "GameFontDisableSmall", text, 44, -22)
    s:SetWidth(col > 0 and 200 or 520)
    lastHelp = s
    return s
  end
  -- Past a setting's row, its control (`least` tall) and the help under it, however many lines that wraps to.
  local function Step(least)
    local help = lastHelp and lastHelp:GetStringHeight() or 0
    lastHelp = nil
    y = y - math.max(least or 44, 22 + help + 12)
  end

  local title = Text(p, "GameFontNormalLarge", "TiboCraftProfit", 16)
  local metadata = C_AddOns and C_AddOns.GetAddOnMetadata or GetAddOnMetadata
  local version = metadata and metadata(addonName, "Version")
  if version and version:find("^@") then version = "dev" end -- a copy from git, not a release
  local versionText = Kit.Text(p, "GameFontDisableSmall", Kit.C_MUTED)
  versionText:SetPoint("BOTTOMLEFT", title, "BOTTOMRIGHT", 8, 1)
  versionText:SetText((version or "") .. "    /tcp config")
  y = y - 34

  local function Section(text, scope)
    local s = Text(p, "GameFontNormal", text, 16)
    local note = Kit.Text(p, "GameFontDisableSmall", Kit.C_MUTED)
    note:SetPoint("BOTTOMLEFT", s, "BOTTOMRIGHT", 8, 0)
    note:SetText(scope)
    y = y - 24
  end
  local function Check(text, help, get, set)
    -- get() is nil when the setting isn't available (greyed out; none is now).
    local function Refresh(c)
      local value = get()
      c:SetOn(value == true, value == nil)
    end
    local c = Kit.Check(p, text, function(self, on)
      set(on)
      Refresh(self)
    end)
    c:SetPoint("TOPLEFT", 26 + col, y + 1)
    c.label:SetFontObject("GameFontHighlight")
    c:SetLabel(text)
    local helpText = help and Help(help)
    table.insert(refreshers, function() Refresh(c) end)
    y = y - (helpText and math.max(40, 28 + helpText:GetStringHeight()) or 28)
    lastHelp = nil
    return c
  end
  -- A box for a number at `x` in the current row: it shows read(), and hands commit(value) a number typed there.
  local function NumberBox(x, width, letters, read, commit)
    local box = Kit.ValueBox(p, width, function() return tostring(read()) end, function(text)
      local value = tonumber(text)
      if value then commit(value) end
    end)
    box:SetPoint("TOPLEFT", x, y + 4)
    box:SetMaxLetters(letters)
    table.insert(refreshers, function() box:SetText(tostring(read())) end)
    return box
  end

  Section("Prices and crafting", "all characters")

  Text(p, "GameFontHighlight", "Seconds to switch recipe", 44)
  Help("Added to a batch's time for each recipe it uses (the crafted item and the materials you make), " ..
    "for Time and Gold/h.")
  NumberBox(300, 46, 3, function() return TiboCraftProfitDB.switchSeconds or 5 end, function(value)
    value = math.max(0, math.min(120, math.floor(value)))
    if value ~= (TiboCraftProfitDB.switchSeconds or 5) then
      TiboCraftProfitDB.switchSeconds = value
      ns.Refresh()
    end
  end)
  Step()

  Text(p, "GameFontHighlight", "Best batch stops at a jump of, %", 44)
  Help("Best batch buys until one more craft would cost this much more than the one before, as a material's " ..
    "cheaper auctions run out.")
  NumberBox(300, 46, 3, ns.JumpPct, function(value)
    value = math.max(1, math.min(500, math.floor(value)))
    if value ~= ns.JumpPct() then
      TiboCraftProfitDB.jumpPct = value ~= ns.DEFAULT_JUMP_PCT and value or nil
      ns.Refresh()
    end
  end)
  Step()

  Text(p, "GameFontHighlight", "Best batch: least margin, %", 44)
  Help("Best batch stops buying once the next craft would make less than this on what it costs.")
  NumberBox(300, 46, 3, ns.MinMarginPct, function(value)
    value = math.max(0, math.min(500, math.floor(value)))
    if value ~= ns.MinMarginPct() then
      TiboCraftProfitDB.minMarginPct = value ~= ns.DEFAULT_MIN_MARGIN and value or nil
      ns.Refresh()
    end
  end)
  Step()

  Text(p, "GameFontHighlight", "Best batch: keep of the first margin, %", 44)
  Help("Best batch also stops once the next craft would make less than this share of the first craft's margin: " ..
    "at 50, a first craft making 22% stops when the next makes under 11%.")
  NumberBox(300, 46, 3, ns.KeepMarginPct, function(value)
    value = math.max(0, math.min(100, math.floor(value)))
    if value ~= ns.KeepMarginPct() then
      TiboCraftProfitDB.keepMarginPct = value ~= ns.DEFAULT_KEEP_MARGIN and value or nil
      ns.Refresh()
    end
  end)
  Step()

  local saved = Text(p, "GameFontHighlight", "", 44)
  Help("Every auction TiboCraftProfit has seen of each material, to price batches cheapest first. Forget them if " ..
    "they look out of date.")
  local forget = Kit.FlatButton(p, 170, "Forget saved auctions", function() StaticPopup_Show("TIBOCRAFTPROFIT_FORGET_MARKET") end)
  forget:SetHeight(22)
  forget:SetPoint("TOPLEFT", 300, y + 4)
  table.insert(refreshers, function()
    local count = ns.MarketCount()
    saved:SetText(string.format("Saved auctions: %d material%s", count, count == 1 and "" or "s"))
    Kit.SetState(forget, count > 0 and "normal" or "disabled")
  end)
  Step(52)

  Section("Selling pace", "all characters, with AHledger")
  Text(p, "GameFontHighlight", "Stock colors, in days", 44)
  Help("The Stock column: days for what's listed of an item, plus your batch, to sell at AHledger's estimated sales: " ..
    "green under the first, white under the second, yellow under the third, grey beyond. Sell: Safe counts the AH " ..
    "only for green.")
  local paceBoxes, paceColors = {}, { { 0.25, 0.75, 0.25 }, { 1, 1, 1 }, { 1, 0.82, 0 } }
  local function PaceText() for i, box in ipairs(paceBoxes) do box:SetText(tostring(ns.PaceDays()[i])) end end
  for i = 1, 3 do
    local box = NumberBox(300 + (i - 1) * 50, 42, 4, function() return ns.PaceDays()[i] end, function(value)
      local days = { unpack(ns.PaceDays()) }
      if value > 0 and value ~= days[i] then
        days[i] = math.min(999, value)
        -- Keep them in order: the limits after this one at least as high, the ones before at most.
        for j = i + 1, 3 do days[j] = math.max(days[j], days[i]) end
        for j = 1, i - 1 do days[j] = math.min(days[j], days[i]) end
        TiboCraftProfitDB.paceDays = days
        ns.Refresh()
      end
      PaceText()
    end)
    box:SetTextColor(unpack(paceColors[i]))
    paceBoxes[i] = box
  end
  Step(60)

  Check("Usual price over 30 days", "AHledger's median over 30 days instead of 7: steadier, but slower to follow " ..
    "a real change in price.", function() return TiboCraftProfitDB.usual30 == true end, function(on)
      TiboCraftProfitDB.usual30 = on or nil
      ns.Refresh()
    end)
  Text(p, "GameFontHighlight", "Inflated price, % above usual", 44)
  Help("An auction price this far above AHledger's usual one gets a red ^, Sell: Safe counts the vendor, and " ..
    "Best batch counts the sale at no more than it.")
  NumberBox(300, 46, 4, function() return TiboCraftProfitDB.highPricePct or ns.DEFAULT_HIGH_PRICE end, function(value)
    value = math.max(1, math.min(1000, math.floor(value)))
    if value ~= (TiboCraftProfitDB.highPricePct or ns.DEFAULT_HIGH_PRICE) then
      TiboCraftProfitDB.highPricePct = value
      ns.Refresh()
    end
  end)
  Step()

  Text(p, "GameFontHighlight", "Sell: Safe counts at most", 44)
  Help("The price Sell: Safe counts for an item that sells fast, when Auctionator's is higher: lower ones are safer " ..
    "against a price that swings.")
  local function SafeLabel() return select(2, ns.SafePriceMode())[2] end
  local safe
  safe = ns.CreateDropdown(p, 190, function() return ns.SafePrices end,
    ns.SafePriceMode, function(value)
      TiboCraftProfitDB.safePrice = value ~= "usual" and value or nil
      safe:Refresh(SafeLabel())
      ns.Refresh()
    end)
  safe:SetPoint("TOPLEFT", 300, y + 4)
  table.insert(refreshers, function() safe:Refresh(SafeLabel()) end)
  Step()

  Text(p, "GameFontHighlight", "Master Chef ranks (Legacy)", 44)
  Help("Cooking crafts get a 10% chance per rank of an extra item, counted in their profit. Set it to see what " ..
    "the perk would earn before taking it, or to the ranks you have.")
  local function ChefLabel() return ns.MasterChefRanks() == 0 and "None" or (ns.MasterChefRanks() .. (ns.MasterChefRanks() == 1 and " rank" or " ranks")) end
  local chef
  chef = ns.CreateDropdown(p, 120, function()
    local choices = { { 0, "None" } }
    for rank = 1, ns.MASTER_CHEF_RANKS do table.insert(choices, { rank, rank .. (rank == 1 and " rank" or " ranks") }) end
    return choices
  end, ns.MasterChefRanks, function(value)
    TiboCraftProfitDB.masterChef = value > 0 and value or nil
    chef:Refresh(ChefLabel())
    ns.Refresh()
  end)
  chef:SetPoint("TOPLEFT", 300, y + 4)
  table.insert(refreshers, function() chef:Refresh(ChefLabel()) end)
  Step()

  Text(p, "GameFontHighlight", "Bartering ranks (Legacy)", 44)
  Help("Vendors charge 5% less per rank: counted in vendor materials and patterns. Set it to see what the perk " ..
    "would save before taking it, or to the ranks you have.")
  local function BarterLabel() return ns.BarteringRanks() == 0 and "None" or (ns.BarteringRanks() .. (ns.BarteringRanks() == 1 and " rank" or " ranks")) end
  local barter
  barter = ns.CreateDropdown(p, 120, function()
    local choices = { { 0, "None" } }
    for rank = 1, ns.BARTERING_RANKS do table.insert(choices, { rank, rank .. (rank == 1 and " rank" or " ranks") }) end
    return choices
  end, ns.BarteringRanks, function(value)
    TiboCraftProfitDB.bartering = value > 0 and value or nil
    barter:Refresh(BarterLabel())
    ns.Refresh()
  end)
  barter:SetPoint("TOPLEFT", 300, y + 4)
  table.insert(refreshers, function() barter:Refresh(BarterLabel()) end)
  Step()

  -- What ns.Owned counts, three checkboxes in a row.
  Section("Shopping list: leave out the materials you hold", "all characters")
  local top = y
  for i, held in ipairs({ { "countBags", "In bags" }, { "countBank", "In the bank" }, { "countAlts", "On other characters" } }) do
    y, col = top, (i - 1) * 190
    Check(held[2], nil, function() return TiboCraftProfitDB[held[1]] ~= false end, function(on)
      if on then TiboCraftProfitDB[held[1]] = nil else TiboCraftProfitDB[held[1]] = false end
      ns.Refresh()
    end)
  end
  col = 0
  y = y - 12

  Section("Tooltips", "all characters")
  Check("Craft cost and disenchant value in item tooltips", "Hold Shift for each disenchant material with its chance and price.",
    function() return TiboCraftProfitDB.tooltip ~= false end, function(on)
      if on ~= (TiboCraftProfitDB.tooltip ~= false) then ns.ToggleTooltip(true) end
    end)
  y = y - 12

  Section("Window", "")
  Check("Minimap button", "On all your characters.", ns.MinimapButtonShown, function(on)
    if on ~= ns.MinimapButtonShown() then ns.ToggleMinimapButton(true) end
  end)
  Text(p, "GameFontHighlight", "Window size, %", 44)
  Help("How big TiboCraftProfit's window is drawn, from 70 to 150. On all your characters.")
  NumberBox(300, 46, 3, function() return TiboCraftProfitDB.scale or 100 end, function(value)
    value = math.max(70, math.min(150, math.floor(value)))
    TiboCraftProfitDB.scale = value ~= 100 and value or nil
    ns.ApplyScale()
  end)
  Step()
  y = y - 8

  -- Other addons, in a column on the right: each can be switched off while installed (ns.Uses).
  local bottom = y
  y, col = -66, 600
  Section("Other addons", "all characters")
  Text(p, "GameFontDisableSmall", "All optional: without one, TiboCraftProfit leaves out what it adds.", 16):SetWidth(220)
  y = y - 30
  for _, integration in ipairs(ns.Integrations) do
    local use = integration.use
    local check = Check(integration.name, integration.features, function()
      if not ns.Installed(use) then return nil end
      return not ns.SwitchedOff(use)
    end, function(on)
      TiboCraftProfitDB.off = TiboCraftProfitDB.off or {}
      TiboCraftProfitDB.off[integration.key] = not on or nil
      ns.IntegrationChanged()
    end)
    table.insert(refreshers, function()
      check:SetLabel(integration.name .. (ns.Installed(use) and "" or " |cff808080(not installed)|r"))
    end)
  end
  y, col = bottom, 0

  local x = 18
  for _, b in ipairs({ { "What's new", "changelog" }, { "Export recordings", "export" }, { "Debug info", "debug" } }) do
    local button = Kit.FlatButton(p, 140, b[1], function() SlashCmdList.TIBOCRAFTPROFIT(b[2]) end)
    button:SetHeight(22)
    button:SetPoint("TOPLEFT", x, y)
    x = x + 146
  end
  window:SetHeight(math.max(window:GetHeight(), 40 + DOWN - y)) -- room for the rows, however tall their help made them

  -- Columns & details: which columns the Crafts tab shows (ns.WindowColumns, TiboCraftProfitDB.hideColumns) and which parts
  -- of a recipe's details (ns.DetailParts, TiboCraftProfitDB.hideDetails), all shown at first. A part of a section that's
  -- off is greyed out: it goes with its section.
  local layout = Page()
  layout:Hide()
  local function Heading(text, note, x, top, page)
    local s = Kit.Text(page or layout, "GameFontNormal", Kit.C_GOLD)
    s:SetPoint("TOPLEFT", x, top)
    s:SetText(text)
    local n = Kit.Text(page or layout, "GameFontDisableSmall", Kit.C_MUTED)
    n:SetPoint("TOPLEFT", s, "BOTTOMLEFT", 0, -4)
    n:SetText(note)
  end
  local function Toggle(x, top, label, shown, set, parentShown, page)
    local c = Kit.Check(page or layout, label, function(_, on)
      set(on)
      for _, refresh in ipairs(refreshers) do refresh() end
      ns.Refresh()
    end)
    c:SetPoint("TOPLEFT", x + 8, top - 3)
    c.label:SetFontObject("GameFontHighlight")
    c:SetLabel(label)
    table.insert(refreshers, function() c:SetOn(shown(), parentShown and not parentShown()) end)
  end
  local function Set(field, key, on)
    TiboCraftProfitDB[field] = TiboCraftProfitDB[field] or {}
    TiboCraftProfitDB[field][key] = not on or nil
  end

  local LEFT, RIGHT, TOP, STEP = 18, 430, -40, 26
  Heading("Columns in Crafts and Disenchant", "The recipe's name always shows; a hidden column's room goes to it.", LEFT, TOP)
  local top = TOP - 40
  for _, c in ipairs(ns.WindowColumns) do
    local key = c[1]
    Toggle(LEFT, top, c[2], function() return ns.ColumnShown(key) end, function(on) Set("hideColumns", key, on) end)
    top = top - STEP
  end
  -- Disenchanting as a whole, under the columns: also Disenchant from AH and the details' Disenchant.
  top = top - 12
  Toggle(LEFT, top, "Disenchanting: the Disenchant tab, Disenchant from AH\nand the details' section", ns.ShowDisenchant,
    function(on) if on then TiboCraftProfitDB.showDisenchant = nil else TiboCraftProfitDB.showDisenchant = false end end)
  Heading("Recipe details", "The name and skill lines always show.", RIGHT, TOP)
  top = TOP - 40
  for _, d in ipairs(ns.DetailParts) do
    local key = d[1]
    Toggle(RIGHT, top, d[2], function() return ns.DetailShown(key) end, function(on) Set("hideDetails", key, on) end)
    top = top - STEP
    for _, part in ipairs(d[3] or {}) do
      local partKey = part[1]
      Toggle(RIGHT + 24, top, part[2], function() return ns.DetailShown(partKey) end,
        function(on) Set("hideDetails", partKey, on) end, function() return ns.DetailShown(key) end)
      top = top - STEP
    end
  end
  local showAll = Kit.FlatButton(layout, 140, "Show everything", function()
    TiboCraftProfitDB.hideColumns, TiboCraftProfitDB.hideDetails = nil, nil
    for _, refresh in ipairs(refreshers) do refresh() end
    ns.Refresh()
  end)
  showAll:SetHeight(22)
  showAll:SetPoint("BOTTOMLEFT", LEFT, 16)

  -- Filters: each of the window's controls (ns.WindowControls) with its choice, set here too, and whether the window
  -- shows it (TiboCraftProfitDB.hideControls). A hidden one keeps its choice; a hidden search empties.
  local filters = Page()
  filters:Hide()
  local ROW = 34
  for i, group in ipairs(ns.WindowControls) do
    local x = i == 1 and LEFT or RIGHT
    Heading(group[1], i == 1 and "Your choices are kept for each character." or "", x, TOP, filters)
    local rowTop = TOP - 40
    for _, c in ipairs(group[2]) do
      local key = c.key
      Toggle(x, rowTop, c.label, function() return ns.ControlShown(key) end, function(on)
        TiboCraftProfitDB.hideControls = TiboCraftProfitDB.hideControls or {}
        TiboCraftProfitDB.hideControls[key] = not on -- false, not nil: some start hidden (ns.ControlShown)
      end, nil, filters)
      local wx = x + 200
      if c.kind == "dropdown" or c.kind == "batch" then
        local d = ns.CreateDropdown(filters, c.kind == "batch" and 130 or 170, c.choices,
          function() return ns.ControlGet(key) end, function(value) ns.ControlSet(key, value) end)
        d:SetPoint("LEFT", filters, "TOPLEFT", wx, rowTop - 12)
        if c.tip then d.tipTitle, d.tipText, d.tipAnchor = c.label, c.tip, "ANCHOR_TOP" end
        table.insert(refreshers, function() d:Refresh(ns.ControlText(key)) end)
        wx = wx + 130 + 14
      elseif c.kind == "check" then
        local box = Kit.Check(filters, "", function(self, on)
          ns.ControlSet(key, on)
          self:SetOn(ns.ControlGet(key))
        end)
        box:SetPoint("LEFT", filters, "TOPLEFT", wx + 6, rowTop - 12)
        table.insert(refreshers, function() box:SetOn(ns.ControlGet(key)) end)
      end
      if c.kind == "box" or c.kind == "batch" then
        local edit = Kit.ValueBox(filters, c.kind == "batch" and 56 or 66, function() return ns.ControlBoxText(key) end,
          function(text) ns.ControlSetBox(key, text) end)
        edit:SetPoint("LEFT", filters, "TOPLEFT", wx, rowTop - 12)
        edit:SetMaxLetters(7)
        table.insert(refreshers, function() if not edit:HasFocus() then edit:SetText(ns.ControlBoxText(key)) end end)
      end
      rowTop = rowTop - ROW
    end
  end
  local showControls = Kit.FlatButton(filters, 140, "Show them all", function()
    TiboCraftProfitDB.hideControls = {}
    for _, group in ipairs(ns.WindowControls) do
      for _, c in ipairs(group[2]) do TiboCraftProfitDB.hideControls[c.key] = false end
    end
    for _, refresh in ipairs(refreshers) do refresh() end
    ns.Refresh()
  end)
  showControls:SetHeight(22)
  showControls:SetPoint("BOTTOMLEFT", LEFT, 16)

  -- The pages' tabs, in the header.
  local pages, tabs = { p, layout, filters }, {}
  for i, name in ipairs({ "General", "Columns & details", "Filters" }) do
    tabs[i] = Kit.Tab(window, name, 0, ns.BAND_HEIGHT, function()
      for k, page in ipairs(pages) do
        page:SetShown(k == i)
        tabs[k].on = k == i
      end
      ns.PlaceTabs(window, tabs)
    end)
  end
  tabs[1].on = true
  ns.PlaceTabs(window, tabs)

  window:HookScript("OnShow", function() for _, refresh in ipairs(refreshers) do refresh() end end)
  panel = window
  RegisterLink()
end

-- The window's controls changed: the Filters page shows their choices.
function ns.RefreshOptions()
  if panel and panel:IsShown() then for _, refresh in ipairs(refreshers) do refresh() end end
end

function ns.OpenOptions()
  if panel then panel:Show() end
end

local frame = CreateFrame("Frame")
frame:RegisterEvent("PLAYER_LOGIN")
frame:SetScript("OnEvent", Create)
