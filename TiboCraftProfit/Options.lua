local addonName, ns = ...

-- TiboCraftProfit's settings: a panel docked beside the /tcp window (the kit's SidePanel), opened by the window's
-- Settings button, /tcp config and a right-click on the minimap button; Options > AddOns > TiboCraftProfit only links
-- to it, since opening the game's options closes the auction house and every other window. Its pages, picked by the
-- buttons under its header, are the kit's settings cards (Kit.SettingsCard), each row with its help on hover:
--   Filters   the filters of the window's tab that aren't on its control line (ns.FilterPage, UI.lua), drawn again as
--             the tab or a filter changes; the window's Filters button opens it
--   Prices    how materials are got, batches and saved auctions, Legacy perk ranks to try instead of those read (in
--             every calculation, Recipes to resell included), what a shopping list leaves out, deleting the lists
--   Selling   the selling pace, with the sales addon
--   Layout    the columns and the parts of a recipe's details the window shows
--   General   the window, Recipes to resell (what it lists, its alert and marks, its Listed column), the other addons
--             it reads, the credit lines of the price addons in use, what's new, export and debug, and the kit's Look
--             card (the size and theme of every Tibo window)
-- Settings live in TiboCraftProfitDB, but for the window's size and theme, TiboKit's: `panelOpen` (the panel shows
-- when the window does) and `settingsPage` (the page it opens on: the last one shown) are the panel's own. The
-- filters are the window's, kept for each character (UI.lua's state): this panel only sets them (ns.ControlSet). So
-- are the Legacy perk ranks to try (TiboCraftProfitCharDB.legacyTry, Core.lua's: ns.TryPerks, ns.SetPerkTry).
-- TiboCraftProfitDB.hideControls, from when it hid them from the window, is no longer read.
-- License: GPL-3.0-or-later.

local Kit, L = TiboKit, ns.L
local WIDTH, PAD = 380, 12
local INNER = WIDTH - 2 * PAD - 10 -- the cards' width, clear of the scroll bar
local PAGES = { { "filters", L["Filters"] }, { "prices", L["Prices"] }, { "selling", L["Selling"] },
  { "layout", L["Layout"] }, { "general", L["General"] } }

local panel
local redraws = {} -- one function per control, each draws its control from its setting

local function Redraw()
  if not (panel and panel:IsShown()) then return end
  for _, redraw in ipairs(redraws) do redraw() end
  ns.DrawFilterPage()
end

StaticPopupDialogs.TIBOCRAFTPROFIT_FORGET_MARKET = {
  text = L["Forget the auctions TiboCraftProfit has seen on this realm? Batches are priced from %s's " ..
    "lowest prices until a full scan, a search or Scan materials sees them again."],
  button1 = YES, button2 = NO,
  OnAccept = function()
    ns.ForgetMarket()
    Redraw()
  end,
  timeout = 0, whileDead = true, hideOnEscape = true,
}

StaticPopupDialogs.TIBOCRAFTPROFIT_DELETE_LISTS = {
  text = L["Delete every shopping list TiboCraftProfit made (%d)? Those named \"TiboCraftProfit\" and the old ones of each " ..
    "recipe, \"Profit: <recipe>\" too. Your own lists and other addons' stay. This can't be undone."],
  button1 = YES, button2 = NO,
  OnAccept = function()
    ns.DeleteOwnLists()
    Redraw()
  end,
  timeout = 0, whileDead = true, hideOnEscape = true,
}

-- Asks whether to delete this addon's shopping lists (ns.OwnLists); says so when there are none.
function ns.AskDeleteLists()
  local count = #ns.OwnLists()
  if count > 0 then
    StaticPopup_Show("TIBOCRAFTPROFIT_DELETE_LISTS", count)
  else
    print(L["|cffffd100TiboCraftProfit:|r there are no shopping lists of its own to delete."])
  end
end

-- A page in the game's options that opens the panel (the kit's, which closes the game's options first).
local function RegisterLink()
  Kit.OptionsPage("TiboCraftProfit", L["TiboCraftProfit's settings open beside its own window, so your other " ..
    "windows stay open."], L["Open TiboCraftProfit settings"], function() ns.OpenOptions() end)
end

-- Rows (Kit.SettingsCard's) ----------------------------------------------------------------------------------------

-- An on/off row: get() is whether it's on, set(on) takes the click's. locked(): it shows but can't be changed.
local function Switch(label, help, get, set, locked)
  return { label, help, function() return "", get() == true, locked ~= nil and locked() end,
    function() set(not get()) end }
end

-- A row of typed numbers, each { read(), write(number), color }: write clamps or refuses what was typed.
local function Number(label, help, ...)
  local boxes = {}
  for i, b in ipairs({ ... }) do
    boxes[i] = { function() return tostring(b[1]()) end, function(text)
      local value = tonumber(text)
      if value then b[2](value) end
    end, b[3] }
  end
  return { label, help, boxes = boxes }
end

-- A whole number setting kept between `low` and `high`: get() reads it, store(value) keeps it.
local function Whole(low, high, get, store)
  return { get, function(value)
    value = math.max(low, math.min(high, math.floor(value)))
    if value ~= get() then
      store(value)
      ns.Refresh()
    end
  end }
end

-- A pick-one row: choices() as ns.CreateDropdown's ({ value, label }), get() the value picked, set(value).
local function Choice(label, help, choices, get, set)
  return { label, help, choices = { function()
    local items = {}
    for _, c in ipairs(choices()) do items[#items + 1] = { c[1], c[2], get() == c[1] } end
    return items
  end, set, function()
    for _, c in ipairs(choices()) do if c[1] == get() then return c[2] end end
    return ""
  end } }
end

-- A button row: `text` on the button, which runs `run`.
local function Action(label, help, text, run)
  return { label, help, function() return type(text) == "function" and text() or text end, run, action = true }
end

-- The row of one of the window's controls (ns.Controls): a list or a switch.
local function ControlRow(c)
  local function Set(value) if value ~= c.get() then ns.ControlSet(c.key, value) end end
  if c.choices then return Choice(c.label, c.tip, c.choices, c.get, Set) end
  return Switch(c.label, c.tip, c.get, Set)
end

-- Keeps whether a column or a part of the details is hidden, TiboCraftProfitDB[field][key]: false, a choice too, for
-- one shown, since some columns start hidden (ns.ColumnShown).
local function Hide(field, key, on)
  TiboCraftProfitDB[field] = TiboCraftProfitDB[field] or {}
  TiboCraftProfitDB[field][key] = not on
  ns.Refresh()
end

-- The pages ------------------------------------------------------------------------------------------------------

-- Each page but Filters (DrawFilterPage): a list of cards, { title, rows }, { title, lines = { text, ... } } for lines
-- to read, or { look = true } for the kit's Look card.
local function PricesPage()
  local held = {}
  for _, h in ipairs({ { "countBags", L["In bags"] }, { "countBank", L["In the bank"] },
    { "countAlts", L["On other characters"] } }) do
    held[#held + 1] = Switch(h[2], L["Materials held there are left out of a shopping list. On all your characters."],
      function() return TiboCraftProfitDB[h[1]] ~= false end, function(on)
        if on then TiboCraftProfitDB[h[1]] = nil else TiboCraftProfitDB[h[1]] = false end
        ns.Refresh()
      end)
  end
  -- The ranks a perk can be tried at, the one read from the character marked.
  local function Ranks(key, most)
    return function()
      local ranks, read = {}, ns.PerkRank(key, true)
      for rank = 0, most do
        ranks[#ranks + 1] = { rank, rank == read and string.format(L["%d, read"], rank) or tostring(rank) }
      end
      return ranks
    end
  end
  return {
    { L["Prices and crafting"], {
      ControlRow(ns.Controls.craftMode),
      Number(L["Seconds to switch recipe"], L["Added to a batch's time for each recipe it uses (the crafted item " ..
        "and the materials you make), for Time and Gold/h. 0 to 120."],
        Whole(0, 120, function() return TiboCraftProfitDB.switchSeconds or 5 end,
          function(value) TiboCraftProfitDB.switchSeconds = value end)),
      Number(L["Best batch: price jump, %"], L["Best batch buys until one more craft would cost this much more than " ..
        "the one before, as a material's cheaper auctions run out."],
        Whole(1, 500, ns.JumpPct, function(value)
          TiboCraftProfitDB.jumpPct = value ~= ns.DEFAULT_JUMP_PCT and value or nil
        end)),
      Number(L["Best batch: least margin, %"], L["Best batch stops buying once the next craft would make less than " ..
        "this on what it costs."],
        Whole(0, 500, ns.MinMarginPct, function(value)
          TiboCraftProfitDB.minMarginPct = value ~= ns.DEFAULT_MIN_MARGIN and value or nil
        end)),
      Number(L["Best batch: share of first margin, %"], L["Best batch also stops once the next craft would make " ..
        "less than this share of the first craft's margin: at 50, a first craft making 22% stops when the next " ..
        "makes under 11%."],
        Whole(0, 100, ns.KeepMarginPct, function(value)
          TiboCraftProfitDB.keepMarginPct = value ~= ns.DEFAULT_KEEP_MARGIN and value or nil
        end)),
      Action(L["Saved auctions"], L["Every auction TiboCraftProfit has seen of each material, to price batches " ..
        "cheapest first. Forget them if they look out of date."], function()
          local count = ns.MarketCount()
          return count > 0 and string.format(count == 1 and L["Forget %d material"] or L["Forget %d materials"], count)
            or L["None saved"]
        end, function()
          if ns.MarketCount() > 0 then StaticPopup_Show("TIBOCRAFTPROFIT_FORGET_MARKET", ns.PriceNames()) end
        end),
    } },
    { L["Legacy perks"], { -- the ranks to try (Core.lua's ns.TryPerks); a list can't be locked, so they always show
      Switch(L["Try other ranks"], L["Every calculation uses the ranks below instead of those read from this " ..
        "character (Recipes to resell, shopping lists and tooltips too), to see whether spending the points pays. " ..
        "Off: the ranks read again."], ns.TryingPerks, ns.TryPerks),
      Choice(L["Master Chef"], L["The Master Chef rank to try: a 10% chance per rank that a Cooking craft makes one " ..
        "more. Counts while Try other ranks is on."], Ranks("masterChef", ns.MASTER_CHEF_RANKS),
        function() return ns.PerkRank("masterChef") end, function(rank) ns.SetPerkTry("masterChef", rank) end),
      Choice(L["Bartering"], L["The Bartering rank to try: vendors' gold prices 5% lower per rank. Counts while " ..
        "Try other ranks is on."], Ranks("bartering", ns.BARTERING_RANKS),
        function() return ns.PerkRank("bartering") end, function(rank) ns.SetPerkTry("bartering", rank) end),
    } },
    { L["Shopping list: skip what you hold"], held },
    { L["Shopping lists made"], {
      Action(L["TiboCraftProfit's lists"], L["Deletes every shopping list TiboCraftProfit made, the old ones " ..
        "of each recipe too, after asking. Your own lists and other addons' stay. Also /tcp lists."], function()
          local count = #ns.OwnLists()
          return count > 0 and string.format(count == 1 and L["Delete %d list"] or L["Delete %d lists"], count)
            or L["None saved"]
        end, function()
          if #ns.OwnLists() > 0 then ns.AskDeleteLists() end
        end),
    } },
  }
end

local function SellingPage()
  -- The Stock colors' three limits, kept in order: the ones after a changed one at least as high, the ones before
  -- at most.
  local colors = { Kit.C_BOUND, Kit.C_TEXT, Kit.C_GOLD }
  local days = {}
  for i = 1, 3 do
    days[i] = { function() return ns.PaceDays()[i] end, function(value)
      local now = { unpack(ns.PaceDays()) }
      if value > 0 and value ~= now[i] then
        now[i] = math.min(999, value)
        for j = i + 1, 3 do now[j] = math.max(now[j], now[i]) end
        for j = 1, i - 1 do now[j] = math.min(now[j], now[i]) end
        TiboCraftProfitDB.paceDays = now
        ns.Refresh()
      end
    end, colors[i] }
  end
  local sales, prices = ns.ProviderName("sales"), ns.PriceNames() -- read when the panel is built (Create)
  return {
    { string.format(L["Selling pace (with %s)"], sales), {
      Number(L["Stock colors, in days"], string.format(L["The Stock column: days for what's listed of an item, plus " ..
        "your batch, to sell at %s's estimated sales: green under the first, white under the second, yellow under " ..
        "the third, grey beyond. Sell: Safe counts the AH only for green."], sales), days[1], days[2], days[3]),
      Switch(L["Usual price over 30 days"], string.format(L["%s's median over 30 days instead of 7: steadier, but " ..
        "slower to follow a real change in price."], sales),
        function() return TiboCraftProfitDB.usual30 == true end, function(on)
          TiboCraftProfitDB.usual30 = on or nil
          ns.Refresh()
        end),
      Number(L["Inflated price, % above usual"], string.format(L["An auction price this far above %s's usual one " ..
        "gets a red ^, Sell: Safe counts the vendor, and Best batch counts the sale at no more than it."], sales),
        Whole(1, 1000, function() return TiboCraftProfitDB.highPricePct or ns.DEFAULT_HIGH_PRICE end,
          function(value) TiboCraftProfitDB.highPricePct = value end)),
      Choice(L["Safe price"], string.format(L["The most Sell: Safe counts for an item that sells fast, when %s's " ..
        "price is higher: lower ones are safer against a price that swings."], prices),
        function() return ns.SafePrices end, function() return (ns.SafePriceMode()) end, function(value)
          TiboCraftProfitDB.safePrice = value ~= "usual" and value or nil
          ns.Refresh()
        end),
    } },
  }
end

local function LayoutPage()
  local columns = {}
  for _, c in ipairs(ns.WindowColumns) do
    local key = c[1]
    columns[#columns + 1] = Switch(c[2], L["Whether the Crafts and Disenchant tabs show this column. A hidden " ..
      "column's room goes to the recipe's name, which always shows. Cost, Sells for and Time start hidden: a recipe's " ..
      "details give them."],
      function() return ns.ColumnShown(key) end, function(on) Hide("hideColumns", key, on) end)
  end
  columns[#columns + 1] = Switch(L["Disenchanting"], L["The Disenchant tab, the Disenchant from AH filter and the " ..
    "Disenchant part of a recipe's details."], ns.ShowDisenchant, function(on)
      if on then TiboCraftProfitDB.showDisenchant = nil else TiboCraftProfitDB.showDisenchant = false end
      ns.Refresh()
    end)
  columns[#columns + 1] = Action(L["Columns and details"], L["Shows every column and every part of a recipe's " ..
    "details."], L["Show everything"], function()
      TiboCraftProfitDB.hideColumns, TiboCraftProfitDB.hideDetails = {}, nil
      for _, c in ipairs(ns.WindowColumns) do TiboCraftProfitDB.hideColumns[c[1]] = false end
      ns.Refresh()
    end)

  -- A part of a section that's off can't be changed: it goes with its section, and the Disenchant part with the
  -- Disenchanting switch above. A long label is cut at its colon; the help says it whole.
  local details = {}
  local function Detail(part, indent, parent)
    local key = part[1]
    local locked = parent and function() return not ns.DetailShown(parent) end
      or key == "disenchant" and function() return not ns.ShowDisenchant() end or nil
    details[#details + 1] = Switch(indent .. part[2]:match("^[^:]+"), string.format(L["%s. Whether a recipe's " ..
      "details show it; the name and skill lines always show."], part[2]),
      function() return ns.DetailShown(key) end, function(on) Hide("hideDetails", key, on) end, locked)
  end
  for _, d in ipairs(ns.DetailParts) do
    Detail(d, "")
    for _, part in ipairs(d[3] or {}) do Detail(part, "    ", d[1]) end
  end

  return { { L["Columns in Crafts and Disenchant"], columns }, { L["Recipe details"], details } }
end

-- What a switch's help adds when the addon (`key`, its folder name) also gives prices (TiboHub's price providers with
-- Price): switched off, it gives none either (ns.PriceSkip). "" when it gives none.
local function PricesToo(key)
  for _, provider in ipairs(TiboHub.Registry.Providers("prices")) do
    if provider.key == key and type(provider.Price) == "function" then
      return " " .. L["Switching it off also stops its auction prices."]
    end
  end
  return ""
end

local function GeneralPage()
  local addons = {}
  for _, integration in ipairs(ns.Integrations) do
    local use = integration.use
    addons[#addons + 1] = { integration.name, string.format(L["%s. Optional: without it, or switched off here, " ..
      "TiboCraftProfit leaves that out."], integration.features) .. PricesToo(integration.key), function()
        local installed = ns.Installed(use)
        return installed and "" or L["not installed"], installed and not ns.SwitchedOff(use), not installed
      end, function()
        TiboCraftProfitDB.off = TiboCraftProfitDB.off or {}
        TiboCraftProfitDB.off[integration.key] = not ns.SwitchedOff(use) or nil
        ns.IntegrationChanged()
      end }
  end
  -- The other sales addons (ns.SalesSources), as TiboHub lists them when this page is first built.
  for _, source in ipairs(ns.SalesSources()) do
    addons[#addons + 1] = { source.name, string.format(L["%s. Optional: without it, or switched off here, " ..
      "TiboCraftProfit leaves that out."], L["Another say on whether an item sells, beside Stock: in Confidence, a " ..
      "recipe's details and Sell: Safe"]) .. PricesToo(source.key), function()
        local installed = source.installed()
        return installed and "" or L["not installed"], installed and not source.off(), not installed
      end, function()
        TiboCraftProfitDB.off = TiboCraftProfitDB.off or {}
        TiboCraftProfitDB.off[source.key] = not source.off() or nil
        ns.IntegrationChanged()
      end }
  end
  local metadata = C_AddOns and C_AddOns.GetAddOnMetadata or GetAddOnMetadata
  local version = metadata and metadata(addonName, "Version")
  if version and version:find("^@") then version = "dev" end -- a copy from git, not a release
  local function Command(command) return function() SlashCmdList.TIBOCRAFTPROFIT(command) end end
  -- The credit lines the price addons in use ask for where their prices show (their terms), as they are when this page
  -- is first built: a card of whole lines after the other addons, since a row's label may be cut.
  local credits = {}
  for _, provider in ipairs(ns.PriceSources()) do
    local ok, credit = pcall(function() return type(provider.Credit) == "function" and provider.Credit() end)
    if ok and type(credit) == "string" and credit ~= "" then table.insert(credits, credit) end
  end
  local cards = {
    { L["Window"], {
      Switch(L["Minimap button"], L["The button on the minimap's edge: a click opens the window, a right-click " ..
        "these settings. On all your characters."], ns.MinimapButtonShown, function(on)
          if on ~= ns.MinimapButtonShown() then ns.ToggleMinimapButton(true) end
        end),
      Switch(L["Craft, disenchant and recipes in tooltips"], L["Craft cost and disenchant value in item tooltips, " ..
        "and where a recipe is had and at what price; hold Shift for each disenchant material with its chance and " ..
        "price, and every vendor of a recipe. On all your characters."],
        function() return TiboCraftProfitDB.tooltip ~= false end, function(on)
          if on ~= (TiboCraftProfitDB.tooltip ~= false) then ns.ToggleTooltip(true) end
        end),
    } },
    { L["Recipes to resell"], {
      Number(L["Least profit, in gold"], L["The recipes to list, alert of and mark: the ones that make at least " ..
        "this much each, after the auction house's cut."], Whole(1, 1000, function() return ns.MinResale() / 10000 end,
          function(value) TiboCraftProfitDB.minResale = value end)),
      Number(L["Oldest auction price, in days"], L["The recipes to list, alert of and mark: the ones whose lowest " ..
        "auction was seen at most this many days ago. An older price says little of today's."],
        Whole(0, 30, ns.MaxResaleAge, function(value) TiboCraftProfitDB.maxResaleAge = value end)),
      Switch(L["Listed column"], string.format(L["How many are listed of each, and with %s about how many days " ..
        "those and one of yours take to sell. Off at first: the vendor's name and place get less room."],
        ns.ProviderName("sales")),
        function() return TiboCraftProfitDB.resellListed == true end, function(on)
          TiboCraftProfitDB.resellListed = on or nil
          ns.Refresh()
        end),
      Switch(L["Alert at a vendor that has one"], L["When you open a vendor's window and it sells one of those " ..
        "recipes: across the screen, with its price, its profit and how many are left."],
        function() return TiboCraftProfitDB.vendorAlert ~= false end,
        function(on) TiboCraftProfitDB.vendorAlert = not on and false or nil end),
      Switch(L["Sound with the alert"], L["The raid warning's sound."],
        function() return TiboCraftProfitDB.vendorAlertSound ~= false end,
        function(on) TiboCraftProfitDB.vendorAlertSound = not on and false or nil end,
        function() return TiboCraftProfitDB.vendorAlert == false end),
      Switch(L["Mark recipes in the vendor's window"],
        L["A green border on each of those recipes, with the gold it makes, and a yellow one on the others it has " ..
        "few of, with a ? when there's no auction price for it yet. Not on recipes that bind on pickup."],
        function() return TiboCraftProfitDB.vendorMark ~= false end, function(on)
          TiboCraftProfitDB.vendorMark = not on and false or nil
          if MerchantFrame and MerchantFrame:IsShown() and MerchantFrame_Update then MerchantFrame_Update() end
        end),
    } },
    { L["Other addons"], addons },
    { L["Credits"], lines = credits },
    { "TiboCraftProfit " .. (version or ""), {
      Action(L["What's new"], L["The release notes, newest first. Also /tcp changelog."], L["Read"],
        Command("changelog")),
      Action(L["Your recordings"], L["The trainer levels, merchant items and disenchant results you've seen, as " ..
        "text to share. Also /tcp export."], L["Export"], Command("export")),
      Action(L["Debug info"], L["What TiboCraftProfit found of the game and the other addons, for a bug report. " ..
        "Also /tcp debug."], L["Show"], Command("debug")),
    } },
    { look = true }, -- the kit's Look card: the size and theme of every Tibo window
  }
  for i, card in ipairs(cards) do
    if card.lines and #card.lines == 0 then table.remove(cards, i) break end -- (no credit to show)
  end
  return cards
end

-- The panel ------------------------------------------------------------------------------------------------------

-- The page shown, or nil with the panel closed.
function ns.SettingsPage()
  if not (panel and panel:IsShown()) then return nil end
  for _, page in ipairs(panel.pages) do if page:IsShown() then return page.key end end
end

-- The Filters page, for the list the window shows. A card's rows are made once, so each set of filters gets its own
-- card, made the first time it's needed and shown again after that. Update (UI.lua) runs it.
local filterCards = {} -- [the list's name and its filters' keys] = { frame, height, redraws }
function ns.DrawFilterPage()
  if ns.SettingsPage() ~= "filters" then return end
  local page, name, controls = panel.pages[1], ns.FilterPage()
  local id, rows = name, {}
  for i, c in ipairs(controls) do id, rows[i] = id .. " " .. c.key, ControlRow(c) end
  local shown = filterCards[id]
  if not shown then
    shown = { redraws = {} }
    local title = string.format(L["Filters: %s"], name)
    if #rows > 0 then
      shown.height, shown.frame = Kit.SettingsCard(page, 0, 0, INNER, title, rows,
        { redraws = shown.redraws, onChanged = Redraw })
    else
      shown.height, shown.frame = 74, Kit.Card(page, INNER, 74, title)
      shown.frame:SetPoint("TOPLEFT")
      local text = Kit.Text(shown.frame, "GameFontHighlightSmall", Kit.C_MUTED)
      text:SetPoint("TOPLEFT", 14, -46)
      text:SetText(L["This list has no more filters."])
    end
    filterCards[id] = shown
  end
  for _, card in pairs(filterCards) do card.frame:SetShown(card == shown) end
  for _, redraw in ipairs(shown.redraws) do redraw() end
  page.height = shown.height + 10
  page:SetHeight(page.height)
  panel.scroll:Fit(page.height)
end

local function ShowPage(key)
  local shown
  for _, page in ipairs(panel.pages) do
    page:SetShown(page.key == key)
    Kit.SetState(page.button, page.key == key and "active" or "normal")
    shown = shown or page.key == key and page
  end
  if not shown then return ShowPage(PAGES[1][1]) end
  TiboCraftProfitDB.settingsPage = key
  panel.scroll:Fit(shown.height)
  ns.DrawFilterPage()
  ns.PaintPanelButtons()
end

-- A card of lines to read at `y` on `page`, one line each, muted (as the Filters page's note); returns its height.
local function LinesCard(page, y, card)
  local height = 60 + 14 * #card.lines
  local frame = Kit.Card(page, INNER, height, card[1])
  frame:SetPoint("TOPLEFT", 0, -y)
  local text = Kit.Text(frame, "GameFontHighlightSmall", Kit.C_MUTED)
  text:SetPoint("TOPLEFT", 14, -46)
  text:SetText(table.concat(card.lines, "\n"))
  return height
end

local function Create(window)
  panel = Kit.SidePanel(window, WIDTH, L["Settings"], "Interface\\Icons\\INV_Misc_Coin_01", ns.BAND_HEIGHT,
    function() ns.ToggleOptions() end)
  panel.scroll = Kit.Scroll(panel, 64)
  panel.scroll:SetPoint("TOPLEFT", PAD, -(ns.BAND_HEIGHT + 42))
  panel.scroll:SetPoint("BOTTOMRIGHT", -(PAD + 10), PAD)
  panel.scroll.content:SetWidth(INNER)
  local options = { redraws = redraws, onChanged = Redraw }
  local build = { prices = PricesPage, selling = SellingPage, layout = LayoutPage, general = GeneralPage }
  local defs = {}
  for i, p in ipairs(PAGES) do defs[i] = { p[2], function() ShowPage(p[1]) end } end
  local buttons = Kit.Segments(panel, defs, 60)
  panel.pages = {}
  for i, p in ipairs(PAGES) do
    local page = CreateFrame("Frame", nil, panel.scroll.content)
    page:SetPoint("TOPLEFT")
    page:SetWidth(INNER)
    local y = 0
    for _, card in ipairs(build[p[1]] and build[p[1]]() or {}) do
      y = y + (card.look and Kit.LookCard(page, 0, y, INNER, options) or card.lines and LinesCard(page, y, card)
        or Kit.SettingsCard(page, 0, y, INNER, card[1], card[2], options)) + 10
    end
    page:SetHeight(y)
    page.key, page.height, page.button = p[1], y, buttons[i]
    buttons[i]:SetPoint("TOPLEFT", PAD + buttons[i].offset, -(ns.BAND_HEIGHT + 9))
    panel.pages[i] = page
  end
  -- Shown again with the window: where there is room now, with the settings as they are.
  panel:HookScript("OnShow", function(self)
    self:Dock()
    Redraw()
  end)
end

-- Shows the panel beside the window, opening that too, on `page` or the last one shown.
function ns.OpenOptions(page)
  local window = ns.ShowWindow()
  if not panel then Create(window) end
  TiboCraftProfitDB.panelOpen = true -- open again next time
  panel:Show()
  ShowPage(page or TiboCraftProfitDB.settingsPage)
end

-- The window's Settings button, and the panel's close button.
function ns.ToggleOptions()
  if not (panel and panel:IsShown()) then return ns.OpenOptions() end
  panel:Hide()
  TiboCraftProfitDB.panelOpen = nil
  ns.PaintPanelButtons()
end

-- The window's Filters button: the panel on its Filters page, or closed when it's there.
function ns.ToggleFilters()
  if ns.SettingsPage() == "filters" then ns.ToggleOptions() else ns.OpenOptions("filters") end
end

local frame = CreateFrame("Frame")
frame:RegisterEvent("PLAYER_LOGIN")
frame:SetScript("OnEvent", RegisterLink)
