local addonName, ns = ...

-- Global names (frames, slash commands) are prefixed "TiboCraftProfit" (ProfitAPI keeps its old name, see Core.lua).
-- Avoid "Professions...": Blizzard's own profession window is the global ProfessionsFrame.

-- The TiboCraftProfit window (/tcp), drawn with TiboKit's window, header, cards and controls:
--   header       View, the drop-down that picks what the window lists (VIEWS: What to do, Crafts, Cooldowns, Disenchant (crafted),
--                Disenchant from the AH, Resell, Flow), and Settings (Options.lua's panel)
--   control line one line in every view (LINE): the search, what the view lists and how it's priced, Scan materials;
--                at its right end Reset and Filters, which opens the settings panel on its Filters page, where the
--                view's other filters are (CONTROLS' page), and says how many of those aren't as they start
--   list         sortable columns, as wide as the window leaves beside the details and as many rows as its height
--                holds (FitList): the name first, with what the fitted columns leave
--   details      the selected row's card, right of the list (ShowDetail, drawn by DrawDetails): the shape
--                ns.RecipeDetails gives, for every row (ns.FlowDetails, ns.VendorRecipeDetails, ns.DisenchantDetails,
--                OutDetails too): a verdict band, alerts, figure tiles (a wide one, the best batch size, on a line of
--                its own), sections of rows and More detail; and its buttons
--                (on Flow: taking an item out of the flow or putting it in, writing off; on its jobs, marking a task as
--                done and changing, finishing or deleting a job; on a recipe or a What to do row, adding it as one)
--   status bar   what the list holds (on Flow, the stock and the period's totals), and what a new player still has to
--                do
-- and the copyable text window (/tcp export, /tcp debug), the kit's.
-- License: GPL-3.0-or-later.
local Kit, L = TiboKit, ns.L
local Market = ns.Adapters.Market -- the auction addon's shopping lists and search
local MUTED = string.format("|cff%02x%02x%02x", math.floor(Kit.C_MUTED[1] * 255 + 0.5),
  math.floor(Kit.C_MUTED[2] * 255 + 0.5), math.floor(Kit.C_MUTED[3] * 255 + 0.5)) -- the kit's grey, in text

local ROWS, ROW_HEIGHT = 18, 22 -- the list's rows at the window's base size
local MIN_ROWS = 10 -- the fewest, at its least height: the details' card still holds its head and Flow's buttons
local ICON = ROW_HEIGHT - 4 -- a row's icon, left of its name
local PAD = 12 -- the window's margin
local BAR_HEIGHT = 34 -- the control line's card
local STATUS = Kit.FOOTER_TALL -- the status bar: two lines of text
local LIST_WIDTH, DETAIL_WIDTH = 810, 320 -- the list's at the base size, and the details' at any
local WIDTH = PAD + LIST_WIDTH + 12 + 12 + DETAIL_WIDTH + PAD -- the list, its scroll bar's room, the details
local LIST_TOP = ns.BAND_HEIGHT + 9 + BAR_HEIGHT + 8 -- how far under the window's top the list starts, in every view
local HEIGHT = LIST_TOP + 18 + ROWS * ROW_HEIGHT + 10 + STATUS
-- The window's base size, WIDTH by HEIGHT, is the least width: the control line fits it at its widest. Taller, the
-- list shows more rows; wider, the list widens and its name column takes the room.
local MIN_HEIGHT = HEIGHT - (ROWS - MIN_ROWS) * ROW_HEIGHT
local DETAIL_ROW = 16 -- a row of a section, in a row's details
local NOTE_INDENT = 10 -- a row's note, under it
local TILE_HEIGHT, TILE_GAP = 34, 6 -- a figure's tile, in a row's details, and the room between two
-- A verdict's tone (ns.VerdictColors) in the kit's colors, read when painted. "care" is the Confidence column's orange:
-- the kit has no amber, and its gold means selected.
local TONES = { good = Kit.C_BOUND, care = { 1, 0.5, 0 }, bad = Kit.C_EMPTY }
local MIN_NAME = 170 -- the least the name column keeps, however wide the fitted columns get: they're cut instead
local MIN_TEXT = 60 -- the least a fitted column of words is cut to before the figures are
local FLOW_BUTTONS = 62 -- the details' room for the Flow view's two lines of buttons
-- Which recipes the views that list recipes show (Crafts, Cooldowns, Disenchant from crafts).
local FILTERS = {
  { "favorites", L["Favorites"] }, { "known", L["Known only"] }, { "characters", L["Known by my characters"] },
  { "available", L["Known + available"] }, { "all", L["All recipes"] },
}
local DEFAULT_FILTER = 2 -- Known only (saved by key, so the order can change)
-- Where crafted items are sold, for revenue and profit (see ns.Evaluate).
-- Safe needs the sales addon's sales and usual prices (ns.Evaluate), so it's listed only while TiboCraftProfit uses one
-- (ns.Uses("pace")).
-- The Disenchant view sells by disenchanting instead (SellFor).
local SELL_TO = { { "auction", L["Sell: AH"] }, { "vendor", L["Sell: Vendor"] }, { "highest", L["Sell: Highest"] },
  { "safe", L["Sell: Safe"] } }
local function SellChoices()
  if ns.Uses("pace") then return SELL_TO end
  return { SELL_TO[1], SELL_TO[2], SELL_TO[3] }
end
-- The Disenchant view's: the materials at their lowest auction, or as Sell: Safe counts them (needs the sales addon).
local DE_SELL_TO = { { "disenchant", L["Sell: AH"] }, { "desafe", L["Sell: Safe"] } }
local function DeSellChoices() return ns.Uses("pace") and DE_SELL_TO or { DE_SELL_TO[1] } end
-- What the box next to it sets: a number of crafts for every recipe, or gold to spend or to earn,
-- which gives each recipe its own number of crafts (ns.CraftsFor).
local BATCH_MODES = { { "crafts", L["Crafts"] }, { "spend", L["Gold to spend"] }, { "earn", L["Gold to earn"] },
  { "best", L["Best batch"] } } -- best: up to each recipe's first big price jump (ns.BatchSteps); no number
local Money, Total -- defined below; need state
local CraftsText -- defined below; needs state
local RevenueText -- defined below; needs state
local StockText
local PerHourText -- defined below; needs Money
local MarginText -- defined below; needs Money
local FlowProfit -- defined below; needs state
local TimeText -- defined below
local SkillText -- defined below
-- key, title, width, justify, title in Disenchant from the AH ("" hides the column). fit: as wide as the widest
-- value in the list (width is the most it takes; 0: as wide as it needs); the "name" column takes what the others
-- leave of the list's width. In the order they show, but for the views in ORDER.
-- text(e) is the cell's text. batch: money for the row's whole batch (Total), or per craft (right-click
-- the title, see Each); the title says which, and sorting follows what's shown (e["t_" .. key]).
-- tip: what the column is, in its title's tooltip on the Crafts and Disenchant views (text, or a function giving it).
local COLUMNS = {
  { "favorite", "", 20, "CENTER", "" }, -- the favorite star (row.star), not text
  { "name", L["Recipe"], 220, "LEFT", L["Item"],
    tip = L["The recipe, in the color of your chance of a skill point from it: orange (always), yellow, green " ..
      "(rarely) or grey (never). Click one for its details."] },
  { "profit", L["Profit"], 110, "RIGHT", L["Profit"], fit = true, batch = true,
    text = function(e) return Money(Total(e, e.profit, "profit"), true) end,
    tip = L["What you keep: what the crafted items sell for, less the auction house's cut and the materials."] },
  -- profit as a share of the cost (ns.Evaluate's margin): what each gold spent brings back
  { "margin", "%", 60, "RIGHT", "", fit = true, text = function(e) return MarginText(e) end,
    tip = L["Profit as a share of what the materials cost. 50%: each gold spent comes back as 1g 50s."] },
  -- gold per hour for a batch of state.crafts (ns.PerHour); "!" when the last scan listed too few materials; how
  -- often for a recipe with a cooldown
  { "perHour", L["Gold/h"], 110, "RIGHT", "", fit = true, text = function(e) return PerHourText(e) end,
    tip = function()
      return L["Profit per hour of crafting: the batch's profit over the time it takes to craft. A red ! means your " ..
        "last scan listed fewer materials than the batch needs."] .. " "
        .. L["A recipe with a cooldown shows how often it can be made instead: 1 / 23 h, once every 23 hours."]
    end },
  -- each row's crafts, when spending or earning gold (the title is "" otherwise, and the column takes no room); its
  -- numbers are short, but its title is longer in Spanish
  { "crafts", L["Crafts"], 100, "RIGHT", "", fit = true, text = function(e) return CraftsText(e) end,
    tip = L["How many crafts this recipe's batch is, for what Batch is set to. A red - means no batch fits: select " ..
      "the recipe for why."] },
  -- how far to trust the batch's profit, 0 to 10 (ns.Confidence), in its color
  { "confidence", L["Conf"], 40, "CENTER", "", fit = true, text = function(e)
    return e.confidence and string.format("|cff%s%d|r", ns.ConfidenceColors[e.confidence + 1], e.confidence) or "" end,
    tip = L["Confidence, 0 to 10: how far to trust this profit. It weighs the chance the item sells against what " ..
      "you lose if it doesn't. Green (7 or more) is a safe bet, red a gamble. Select the recipe for why."] },
  -- days for what's listed of the item plus the batch to sell, from the sales addon (ns.Pace); "" without it
  { "stock", L["Stock"], 50, "RIGHT", "", fit = true, text = function(e) return StockText(e) end,
    tip = function()
      return string.format(L["Days for what's listed of the item, plus your batch, to sell, from %s's sales. Green: " ..
        "fast. White: steady. Yellow: slow. Grey: barely sells. Red: its price is far above the usual, so that pace " ..
        "may not hold. With TradeSkillMaster, only the share of auctions that sell over the region counts as sold. A ?: " ..
        "only one of them says, or they don't agree. Point at a row for how it comes out."], ns.ProviderName("sales"))
    end },
  -- what an item disenchants into (Disenchant from the AH only), green what SkillUp Forever's Enchanting route still
  -- needs
  { "gives", "", 0, "LEFT", L["Gives"], fit = true, text = function(e) return e.gives or "" end },
  -- the Disenchant view's: BoP or BoE, green when one of your characters can (ns.WhoDisenchants), after the Enchanting
  -- it needs when that's more than having it (never in Forever)
  { "enchanting", "", 0, "LEFT", "", fit = true, text = function(e)
    if not e.enchanting then return "" end
    return string.format("%s%s%s|r", Kit.Hex(e.deCan and Kit.C_BOUND or Kit.C_EMPTY),
      e.enchanting > 1 and e.enchanting .. " " or "", e.deBop and "BoP" or e.deBop == false and "BoE" or "?")
  end, tip = L["The Enchanting skill it takes to disenchant, when that's more than having it, then whether the " ..
    "item binds on pickup (BoP) or on equip (BoE): green when one of your characters can disenchant it. Select the " ..
    "recipe for who. In this view Stock and Conf are for the main material it disenchants into."] },
  -- where to learn a recipe (SkillText), or an item's skill in Disenchant from the AH; as wide as that takes, so the
  -- name keeps the rest in Spanish too
  { "yellow", L["Skill"], 110, "LEFT", L["Skill"], fit = true,
    text = function(e) return e.itemID and (e.skill or "?") or SkillText(e) end,
    tip = function()
      return string.format(L["\"known\", or where to learn it and the skill that takes: trainer 40, pattern 15. A " ..
        "book: your skill is enough to learn it from its trainer (dim: not yet). A coin: its pattern was on the " ..
        "auction house in %s's last full scan (dim: only seen before). With Known by my characters, who knows it."],
        ns.ProviderName("auctionhouse"))
    end },
  { "cost", L["Cost"], 110, "RIGHT", L["Buy for"], fit = true, batch = true,
    text = function(e) return Money(Total(e, e.cost, "cost")) end,
    tip = L["What the materials cost: auction materials from the cheapest auctions seen, vendor materials at the " ..
      "vendor's price."] },
  { "revenue", L["Sells for"], 130, "RIGHT", L["Disenchant"], fit = true, batch = true,
    text = function(e) return RevenueText(e) end,
    tip = function()
      return string.format(L["What the crafted items sell for, after the auction house's cut. Red v: a vendor pays " ..
        "more. Red ^: over %s%% above what it usually sells for (with %s). (vendor): counted as sold to a " ..
        "vendor. (DE): disenchanted, and its materials sold."], TiboCraftProfitDB.highPricePct or ns.DEFAULT_HIGH_PRICE,
        ns.ProviderName("sales"))
    end },
  -- how long the batch takes (ns.Batch's seconds)
  { "seconds", L["Time"], 60, "RIGHT", "", fit = true, text = function(e) return TimeText(e) end,
    tip = L["How long the batch takes to craft."] },
}
-- The columns of the Crafts and Disenchant views the player can hide or show in Options, all but the recipe's name:
-- { key, label }. TiboCraftProfitDB.hideColumns[key] is the choice made: true hidden, false shown; nil: as it starts,
-- hidden for the ones a recipe's details give (DETAIL_COLUMNS).
local COLUMN_LABELS = { favorite = L["Favorite star"], confidence = L["Conf (how sure the profit is)"],
  margin = L["% (margin)"], seconds = L["Time"], gives = L["Gives (Disenchant from the AH)"],
  enchanting = L["Enchanting (Disenchant)"], yellow = L["Skill"], cost = L["Cost"] }
ns.WindowColumns = {}
for _, c in ipairs(COLUMNS) do
  if c[1] ~= "name" then table.insert(ns.WindowColumns, { c[1], COLUMN_LABELS[c[1]] or c[2] }) end
end
local DETAIL_COLUMNS = { cost = true, revenue = true, seconds = true }
local function ColumnChoice(key)
  local hide = TiboCraftProfitDB and TiboCraftProfitDB.hideColumns
  return hide and hide[key]
end
function ns.ColumnShown(key)
  local hide = ColumnChoice(key)
  if hide == nil then hide = DETAIL_COLUMNS[key] end
  return not hide
end
-- The views, one activity each, that View in the header picks: { key, label, tab, deSource }, kept as state.tab and
-- state.deSource. Cooldowns lists the recipes with a cooldown (ns.Cooldown), one craft each, ranked by profit a day
-- of cooldown. Disenchant (crafted) is Crafts with each craft disenchanted and its materials sold (Sell: Disenchant
-- in ns.Evaluate), and Disenchant from the AH gear on the auction house (ns.DisenchantDeals): both while
-- disenchanting is shown (Options), the second for enchanters (DeFromAHOffered). Resell lists recipes vendors sell
-- for gold that the auction house asks more for (ns.VendorRecipes). Flow lists what you sold and what it really cost
-- (ns.Flow), or first, with Show: jobs, what's left of what you set out to make (ns.JobRows, Jobs.lua). What to do ranks what the others price together (ns.Advice, Advice.lua), the best one on top.
local VIEWS = { { "advice", L["What to do"], "advice" }, { "crafts", L["Crafts"], "crafts" }, { "cooldowns", L["Cooldowns"], "cooldowns" },
  { "disenchant", L["Disenchant (crafted)"], "disenchant", "crafted" },
  { "deals", L["Disenchant from the AH"], "disenchant", "ah" }, { "resell", L["Resell"], "resell" },
  { "flow", L["Flow"], "flow" } }
-- Money in the kit's colors for a gain (green) and a loss (red); "-" for none.
local function Signed(copper)
  if not copper then return MUTED .. "-|r" end
  return Kit.Hex(copper < 0 and Kit.C_EMPTY or Kit.C_BOUND) .. ns.FormatMoney(copper) .. "|r"
end
-- The ledger addon's name: the one TiboHub.Ledger reads from when asked, named even while it isn't loaded.
local function LedgerName() return ns.Adapters.Ledger.name end
-- Money in the Flow view's list: to the silver from a gold on, to the gold from a thousand, so its six columns of money
-- fit the list in Spanish too (the details give it to the copper); `up` rounds up, for a price not to go under; `gold`,
-- the copper from which it's to the gold instead.
local SMALL_PARTS = { " 0|TInterface\\MoneyFrame\\UI%-CopperIcon[^|]*|t$", -- ns.FormatMoney's "0c", then "0s"
  " 0|TInterface\\MoneyFrame\\UI%-SilverIcon[^|]*|t$" }
local function ListMoney(copper, up, gold)
  local unit = math.abs(copper) >= (gold or 10000000) and 10000 or math.abs(copper) >= 10000 and 100 or 1
  copper = (up and math.ceil(copper / unit) or math.floor(copper / unit + 0.5)) * unit
  local text = ns.FormatMoney(copper)
  for _, part in ipairs(SMALL_PARTS) do text = text:gsub(part, "") end
  return text
end
local ESTIMATED = " " .. MUTED .. "~|r" -- part of the cost is an estimate
-- The Flow view's columns (ns.Flow's rows, one per item, its money per unit but Profit): COLUMNS key -> { title,
-- text(e) }, or the row's own field; the other columns are empty there. tip: what the column is, in its title's
-- tooltip; sort(e): what it sorts by, when that isn't the row's field of its key (ns.Flow's rows are kept a minute
-- and read by ns.FlowDetails: Update puts it under s_sort); justify and width: its side and its widest, when not
-- COLUMNS'. each: a right-click on its title switches it between all sold and each (state.flowEach).
local FLOW_COLUMNS = {
  name = { L["Item"], tip = L["What you sold or still have. Click one for its details and what you can do with it; " ..
    "with the auction house open, it's searched there too."] },
  stock = { L["Have"], function(e) return e.stock > 0 and tostring(e.stock) or "" end,
    sort = function(e) return e.stock > 0 and e.stockCost or nil end,
    tip = L["How many you have: not sold yet, nor written off. Sorts by what they cost in all, so what holds the " ..
      "most gold comes first."] },
  cost = { L["Cost each"], function(e) return e.avgCost and ListMoney(e.avgCost) .. (e.stockEst and ESTIMATED or "")
    or "" end, sort = function(e) return e.avgCost end,
    tip = L["What one of them cost, on average: what you paid, or what its materials cost when you crafted it. ~: " ..
      "part of it is an estimate (materials not seen bought count at their price when you crafted)."] },
  revenue = { L["Today each"], function(e) return e.today and ListMoney(e.today) or "" end,
    sort = function(e) return e.today end,
    tip = L["What one sells for at today's lowest auction, before the auction house's cut."] },
  margin = { L["Margin"], function(e)
    if not e.margin then return "" end
    return Kit.Hex(e.margin < 0 and Kit.C_EMPTY or Kit.C_BOUND) .. string.format("%d%%", math.floor(e.margin * 100
      + 0.5)) .. "|r"
  end, tip = L["What one makes sold today, after the cut, as a share of what it cost on average. Green: a gain. " ..
    "Red: a loss."] },
  perHour = { L["Min. price"], function(e) return e.minPrice and ListMoney(e.minPrice, true) or "" end,
    sort = function(e) return e.minPrice end,
    tip = L["The lowest price to list one at that gets back, after the auction house's cut, what it cost on average."] },
  yellow = { L["Last sold"], function(e) return e.lastSold and ListMoney(e.lastSold.price) or "" end,
    sort = function(e) return e.lastSold and e.lastSold.price end, justify = "RIGHT", width = 110,
    tip = L["What one went for, before the cut, when one last sold on the auction house since recording began. " ..
      "When: in its details."] },
  gives = { L["Last returned"], function(e) return e.lastReturned and ListMoney(e.lastReturned.price) or "" end,
    sort = function(e) return e.lastReturned and e.lastReturned.price end, justify = "RIGHT", width = 110,
    tip = L["What one was listed at when an auction of it last came back unsold (expired or cancelled) since " ..
      "recording began. When: in its details."] },
  crafts = { L["Sold"], function(e) return e.sold > 0 and tostring(e.sold) or "" end,
    sort = function(e) return e.sold > 0 and e.sold or nil end,
    tip = L["How many sold in the period, on the auction house or to vendors."] },
  profit = { L["Profit"], function(e)
    if e.sold == 0 then return "" end
    if not e.cost then return MUTED .. "?|r" end
    local profit = FlowProfit(e)
    return Kit.Hex(profit < 0 and Kit.C_EMPTY or Kit.C_BOUND) .. ListMoney(profit) .. "|r"
  end, sort = function(e) return FlowProfit(e) end, each = true,
    tip = L["What the ones sold in the period made, in all or each: what they sold for after the cut, less what " ..
    "they cost, oldest first. ?: no cost known: sold without being bought or made since recording began. Deposits " ..
    "lost and what was written off, and whether part of the cost is an estimate: in its details."] },
}
-- Results: not in the flow lists what the ledger addon logged bought or sold that the flow leaves out (ns.FlowUntracked),
-- and every item taken out: its own columns, the same way.
local FLOW_OUT_COLUMNS = {
  name = { L["Item"], tip = function()
    return string.format(L["Bought or sold (as %s logged it) but not in the flow: no recipe or disenchant uses it, " ..
      "or you took it out. Right-click one to put it in."], LedgerName())
  end },
  gives = { L["Why"], tip = L["Not used: no recipe or disenchant uses it. Taken out: you took it out of the flow."] },
  crafts = { L["Bought"], function(e) return e.bought > 0 and tostring(e.bought) or "" end,
    tip = L["How many you bought in the period."] },
  cost = { L["Spent"], function(e) return e.spent > 0 and Money(e.spent) or "" end,
    tip = L["What you paid for them."] },
  perHour = { L["Sold"], function(e) return e.sold > 0 and tostring(e.sold) or "" end,
    tip = L["How many sold in the period."] },
  revenue = { L["Sold for"], function(e) return e.got > 0 and Money(e.got) or "" end,
    tip = L["What they sold for, after the auction house's cut."] },
}

-- Show: jobs lists what is left of the jobs (ns.JobRows), in sections, never sorted.
local JOB_COLUMNS = ns.JobColumns and ns.JobColumns(ListMoney, function(copper) -- (a file added by an update: it takes a restart)
  return Kit.Hex(copper < 0 and Kit.C_EMPTY or Kit.C_BOUND) .. ListMoney(copper) .. "|r"
end)

-- The Resell view (ns.VendorRecipes' rows, put under these keys by Update): who sells each and where (the row's
-- vendor, e.vendor), what it costs there and what it goes for.
local WELL_UNDER = 0.75 -- today's price under this much of the usual one is marked
-- Not visited yet, and vendors have few of it (ns.VendorSupply).
local function FewUnknown(e) return not (e.vendor and e.vendor.stock) and ns.VendorSupply(e.itemID) == "limited" end
local RESELL_COLUMNS = {
  name = { L["Recipe"], function(e) return (e.name:gsub("^[^:]+: ", "", 1)) end, -- "Pattern: ", as every row starts
    tip = L["A recipe a vendor sells for gold and the auction house asks more for. Click one for " ..
    "every vendor that sells it; with the auction house open, it's searched there too."] },
  gives = { L["Vendor"], tip = L["Who sells it: one your faction can buy from, in stock on your last visit if any " ..
    "was, the first with a place on the map: the one Show on the map, Trip and the route go to. +1: one more sells " ..
    "it, in its details."] },
  enchanting = { L["Where"], tip = L["The vendor's zone, and its coordinates on that zone's map, rounded: its " ..
    "details have them whole."] },
  stock = { L["Stock"], function(e)
    local v = e.vendor
    if FewUnknown(e) then return MUTED .. L["few"] .. "|r" end -- (as narrow as the title: "limited" takes the name's room)
    if not (v and v.stock) then return MUTED .. "?|r" end
    if v.stock == 0 then return Kit.Hex(Kit.C_EMPTY) .. L["sold out"] .. "|r" end
    return Kit.Hex(Kit.C_BOUND) .. (v.stock == true and L["no limit"] or tostring(v.stock)) .. "|r"
  end, sort = function(e) -- (limited but not counted: over sold out, under one left)
    if FewUnknown(e) then return 0.5 end
    local stock = e.vendor and e.vendor.stock
    return stock == true and math.huge or stock
  end, width = 70, tip = L["What the vendor had on your last visit. Few: no visit recorded yet, and vendors have " ..
    "few of it. ?: no visit recorded yet. Sold out: it didn't list it; it comes back after a while."] },
  -- (its price there, only when there's no trip to show: there's no room for both)
  cost = { L["Cost"], function(e) return ListMoney(e.cost) end, tip = L["The vendor's price."],
    when = function() return not ns.Uses("travel") end },
  seconds = { L["Trip"], function(e)
    return e.seconds and ns.TripText(e.seconds) or ns.Trip(e.stop) == false and "-" or MUTED .. "?|r"
  end, when = function() return ns.Uses("travel") end, tip = function()
    return string.format(L["About how long it takes to get there from where you are, by %s: on foot, by the " ..
      "flights you know, boats and zeppelins, or with your hearthstone when it's ready. It walks everywhere until " ..
      "you open a flight master's map, once on each continent: that's how it learns your flights. ?: it can't say " ..
      "now (in combat, on a flight). -: it knows no way."], ns.ProviderName("travel"))
  end },
  revenue = { L["Today"], function(e)
    local low = e.usual and e.today < e.usual * WELL_UNDER
    return ListMoney(e.today) .. (e.age > 0 and " " .. MUTED .. string.format(L["%dd"], e.age) .. "|r" or "")
      .. (low and " " .. Kit.Hex(Kit.C_EMPTY) .. "v|r" or "")
  end, tip = function()
    return string.format(L["Its lowest auction when %s last saw it; 2d: two days ago. Red v: well under the usual " ..
      "price."], ns.ProviderName("prices"))
  end },
  perHour = { L["Usual"], function(e) return e.usual and ListMoney(e.usual) or "" end,
    tip = function()
      return string.format(L["With %s, the middle one of its sales; else of its lowest prices of each day %s saw " ..
        "it: one dear or cheap day doesn't move it. Its details say which."], ns.ProviderName("sales"),
        ns.ProviderName("prices"))
    end },
  -- how many are listed (ns.Listed), and with AHledger the days for those and one of yours to sell (ns.Pace); only
  -- when Options shows it (TiboCraftProfitDB.resellListed): there's no room for it beside the others
  crafts = { L["Listed"], when = function() return TiboCraftProfitDB.resellListed == true end, function(e)
    if not e.listed then return "" end
    local days = e.pace and e.pace.days
    return tostring(e.listed) .. (days and " " .. MUTED .. (days >= 100 and ">99d"
      or string.format(days < 10 and "~%.1fd" or "~%dd", days < 10 and days or math.floor(days))) .. "|r" or "")
  end, sort = function(e) return e.listed end, width = 90, justify = "RIGHT",
    tip = function()
      return string.format(L["How many were listed when %s last saw it. ~3d: with %s, about how many days those and " ..
        "one of yours take to sell."], ns.ProviderName("prices"), ns.ProviderName("sales"))
    end },
  profit = { L["Profit"], function(e) return Kit.Hex(Kit.C_BOUND) .. ListMoney(e.profit) .. "|r" end,
    tip = L["What one makes at the lower of today's price and the usual one, after the auction house's cut. Today's " ..
      "is an asking price: it may take days to sell."] },
}

-- A recipe's name in its skill color, a clock before it when it or a material it makes has a cooldown (ns.Cooldown,
-- ns.Evaluate's cooldowns and waitingFor), where cutting the name doesn't hide it: the pocket watch icon, which ForeverFishing and
-- OpenMap show on this client (not tested in game here), tinted red while one isn't ready, green when all are, and
-- plain when that isn't known. `muted`: the whole name in the kit's grey.
local function NameText(e, muted)
  local code = not muted and e.color and ns.ColorCodes[e.color]
  local clock = ""
  if not e.itemID and e.key and (ns.Cooldown(e.key) or e.cooldowns or e.waitingFor) then
    local states = {}
    local by = e.casters or {} -- (What to do's: another character may cast it)
    if ns.Cooldown(e.key) then states[ns.CooldownState(e.key, by[e.key]) or "unknown"] = true end
    for _, id in ipairs(e.cooldowns or {}) do states[ns.CooldownState(id, by[id]) or "unknown"] = true end
    if e.waitingFor then states.waiting = true end
    clock = "|TInterface\\Icons\\INV_Misc_PocketWatch_01:0:0:0:0:64:64:5:59:5:59"
      .. (states.waiting and ":255:80:80" or states.unknown and "" or ":80:255:80") .. "|t "
  end
  return clock .. (muted and MUTED .. e.name .. "|r" or code and ("|c" .. code .. e.name .. "|r") or e.name)
end

-- The Cooldowns view (ns.Rank's rows for one craft of the recipes with a cooldown; Update adds cooldown, the seconds,
-- and perDay, ns.CooldownPerDay's profit a day; in sections, CooldownSections). Of the recipes this
-- character knows, the set worth making together (ns.CooldownSet: the best of each shared cooldown and each of its
-- own that pays) is marked, its A day in gold (e.make); the others it knows are muted (e.muted), as using a cooldown
-- the set uses (beaten, the set's recipe of that group) or as making no profit (e.loss: "loss", or "price" without
-- one). Recipes not known: neither.
-- A shared cooldown's name (Data/Recipes.lua's ns.CooldownGroups, the client's English) in the player's language;
-- one the list lacks shows as the client names it.
local GROUP_TEXT = { ["Transmute - Alchemy"] = L["Transmute - Alchemy"], ["Camping Feature"] = L["Camping Feature"] }
local COOLDOWN_COLUMNS = {
  name = { L["Recipe"], function(e) return NameText(e, e.muted) end,
    tip = L["A recipe with a cooldown: it can be made once each time the cooldown is over. The ones in gold can all " ..
      "be made, each time their cooldown allows, for the most a day; the grey ones would use a cooldown one in gold " ..
      "uses, or make no profit. Point at one for why, click it for its details."] },
  seconds = { L["Cooldown"], function(e) return ns.CooldownText(e.cooldown, true) end,
    sort = function(e) return e.cooldown end, justify = "RIGHT", width = 90,
    tip = L["How long until it can be made again, from the game's data."] },
  cost = { L["Cost"], function(e) return Money(e.cost) end,
    tip = L["What the materials of one craft cost."] },
  revenue = { L["Sells for"], function(e) return RevenueText(e) end,
    tip = L["What one craft sells for, after the auction house's cut."] },
  profit = { L["Profit"], function(e) return Money(e.profit, true) end,
    tip = L["What one craft makes: what it sells for less its materials."] },
  perHour = { L["A day"], function(e)
    if not e.perDay then return MUTED .. "-|r" end
    local text = ns.FormatMoney(math.floor(e.perDay + 0.5))
    if e.muted then return MUTED .. text .. "|r" end
    return Kit.Hex(e.make and Kit.C_GOLD or e.perDay < 0 and Kit.C_EMPTY or Kit.C_BOUND) .. text .. "|r"
  end, sort = function(e) return e.perDay end,
    tip = L["One craft's profit for each day of its cooldown: what it makes a day if you make it every time the " ..
      "cooldown allows and sell all of it. Gold: the ones to make together, the best of each shared cooldown and " ..
      "each of its own that pays; grey: the others you know."] },
  confidence = { L["Conf"], function(e)
    return e.confidence and string.format("|cff%s%d|r", ns.ConfidenceColors[e.confidence + 1], e.confidence) or ""
  end, justify = "CENTER", width = 40,
    tip = L["Confidence, 0 to 10: how far to trust this profit. It weighs the chance the item sells against what " ..
      "you lose if it doesn't. Green (7 or more) is a safe bet, red a gamble. Select the recipe for why."] },
}

-- The What to do view (ns.Advice's rows, all kinds in one ranking; Update puts them under these keys): the money of a
-- row is its whole batch's, to the gold from ten on: with silver, its four columns of money read as one.
local function AdviceMoney(copper) return ListMoney(copper, false, 100000) end
local ADVICE_KINDS = { craft = L["Craft"], disenchant = L["Craft, disenchant"], deal = L["Buy, disenchant"],
  resell = L["Buy, resell"], learn = L["Learn, craft"], flip = L["Buy, relist"], vendor = L["Buy, sell to a vendor"],
  convert = L["Buy, convert"], goods = L["Buy, resell"], have = L["Sell yours"], bid = L["Bid, resell"], farm = L["Farm"],
  goal = L["Raise, craft"] }
local ADVICE_COLUMNS = {
  name = { L["Item"], function(e) return e.itemID and e.name or NameText(e) end,
    tip = L["What to make or buy. The best one is on top, whatever the list is sorted by. Click one for its steps."] },
  gives = { L["How"], tip = L["Craft: make it and sell it. Craft, disenchant: make it, disenchant it and sell the " ..
    "materials. Buy, disenchant: the same with gear from the auction house. Buy, resell: a recipe or goods from a " ..
    "vendor, sold at the auction house. Learn, craft: a recipe to learn, whose first batch pays for it. Buy, relist: " ..
    "auctions far under the next one and the usual price. Buy, sell to a vendor: auctions under what a vendor pays. " ..
    "Bid, resell: an auction whose next bid is far under what the item brings. Buy, convert: essences turned into others. Sell yours: what your bags hold. Farm: a zone to loot, by what it " ..
    "gave you before."] },
  enchanting = { L["Who"], when = function() return ns.AdviceAll() end,
    tip = L["Which of your characters take part, in order: each one buys what its crafts take, makes its part and " ..
      "mails it to the next. Point at a row for what each one does."] },
  cost = { L["Cost"], function(e) return AdviceMoney(e.cost) end, tip = L["What you spend to do it once: the whole " ..
    "batch's materials, or the item you buy."] },
  profit = { L["Total profit"], function(e) return Kit.Hex(Kit.C_BOUND) .. AdviceMoney(e.profit) .. "|r" end,
    tip = L["The profit of the whole batch if all of it sells, after the auction house's cut and the materials. A " ..
      "price well over the usual counts as the usual one."] },
  perHour = { L["On average"], function(e) return Kit.Hex(e.expected < 0 and Kit.C_EMPTY or Kit.C_BOUND)
    .. AdviceMoney(e.expected) .. "|r" end, sort = function(e) return e.byAverage end,
    tip = L["What it leaves on average: the profit if it sells and the loss if it doesn't, each by its chance. " ..
      "Sorted with your time counted, at the least gold an hour in Filters."] },
  margin = { "%", function(e) return MarginText(e) end, tip = L["Total profit as a share of the cost, what Least profit, % in Filters asks for. It can be less " ..
    "than in Crafts or Disenchant: here it's the whole batch's, whose last crafts pay dearer materials, and a price " ..
    "over the usual counts as the usual one."] },
  crafts = { L["Gold/h"], function(e) return Kit.Hex(e.hourly < 0 and Kit.C_EMPTY or Kit.C_BOUND)
    .. AdviceMoney(e.hourly) .. "|r" end, sort = function(e) return e.hourly end,
    tip = L["What it leaves on average for each hour it takes: the crafts " ..
      "or the trip, and 2 minutes for each character in it to buy, mail and list."] },
  confidence = { L["Conf"], function(e)
    return string.format("|cff%s%d|r", ns.ConfidenceColors[e.confidence + 1], e.confidence)
      .. (e.guess and MUTED .. "?|r" or "")
  end, justify = "CENTER", width = 46,
    tip = L["Confidence, 0 to 10: how far to trust this profit. ?: a guess, nothing says how it sells."] },
  seconds = { L["Time"], function(e)
    return e.seconds and (e.kind == "resell" and ns.TripText(e.seconds) or TimeText(e)) or MUTED .. "-|r"
  end, tip = L["How long the crafts take, or the trip to the vendor. The auction house and the mail aren't counted."] },
}

-- The Cooldowns list in sections, each a header row then its recipes in the sort's order, so the sort works inside
-- each: one per shared cooldown (cg) with rows, by the profit a day of its recipe in `makeSet` (ns.CooldownSet),
-- highest first, then by name; last, those with a cooldown of their own. A header row: { header = true, title,
-- value } (value: that profit a day, or the own section's marked total; no key, so never selected and no details).
local function CooldownSections(list, makeSet)
  local sections, byGroup = {}, {}
  for _, e in ipairs(list) do
    local group = e.recipe.cg or false
    local section = byGroup[group]
    if not section then
      local name = group and (ns.CooldownGroups[group] or "?")
      section = { group = group, name = name and (GROUP_TEXT[name] or name) or "", rows = {} }
      for id, perDay in pairs(group and makeSet or {}) do
        if ns.Recipes[id].cg == group then section.value = perDay end
      end
      byGroup[group], sections[#sections + 1] = section, section
    end
    table.insert(section.rows, e)
    if not group and makeSet[e.key] then section.value = (section.value or 0) + makeSet[e.key] end
  end
  table.sort(sections, function(a, b)
    if (a.group == false) ~= (b.group == false) then return b.group == false end
    local av, bv = a.value or -math.huge, b.value or -math.huge
    if av ~= bv then return av > bv end
    return a.name < b.name
  end)
  local out = {}
  for _, section in ipairs(sections) do
    table.insert(out, { header = true, value = section.value, title = section.group
      and string.format(L["%s: make one, they share the cooldown"], section.name)
      or L["Its own cooldown: make every one that pays"] })
    for _, e in ipairs(section.rows) do table.insert(out, e) end
  end
  return out
end

-- The order of the columns on the views that name them their own way; the others' are empty there.
local ORDER = {
  advice = { "name", "gives", "enchanting", "seconds", "cost", "profit", "margin", "perHour", "crafts", "confidence", "favorite" }, -- (its cross, last)
  cooldowns = { "favorite", "name", "seconds", "cost", "revenue", "profit", "perHour", "confidence" },
  flow = { "favorite", "name", "stock", "cost", "revenue", "margin", "perHour", "yellow", "gives", "crafts", "profit" },
  flowJobs = { "favorite", "name", "stock", "gives", "yellow", "profit", "revenue", "perHour" },
  flowOut = { "favorite", "name", "gives", "crafts", "cost", "perHour", "revenue" },
  resell = { "favorite", "name", "gives", "enchanting", "seconds", "stock", "cost", "revenue", "perHour", "crafts",
    "profit" },
  recipes = {},
}
for i, col in ipairs(COLUMNS) do ORDER.recipes[i] = col[1] end

local state = { filter = DEFAULT_FILTER, profession = nil, sellTo = "auction", deSellTo = "disenchant", search = "", sortKey = "profit", ascending = false,
  offset = 0, crafts = 1, batchMode = "crafts", amount = 5, perCraft = {}, -- amount: gold
  tab = "crafts", sorts = {}, -- tab: the view, with deSource (VIEWS); sorts: each view's { sortKey, ascending },
  -- by VIEWS' key, while another is shown
  profitable = false, -- Crafts: only recipes that make a profit with a batch
  skillUps = false, -- and only recipes that can still give a skill point to whoever crafts them
  confident = false, -- and only recipes whose Confidence is CONFIDENT or more
  deSure = false, -- Disenchant: only crafts that disenchant into one material (ns.DisenchantSure)
  deSource = "crafted", -- Disenchant: what it lists, "crafted" or "ah" (Disenchant from the AH)
  flowDays = false, -- Flow: the period, its last 7 or 30 days (false: since recording began),
  flowShow = "jobs", -- and its rows: "jobs", or the results: "sold" (in the period), "stock" (some left), "all", or
  -- "out" (not in the flow)
  flowGroup = "task", -- Show: jobs: "task" (every job's tasks together) or "job" (each job with its own)
  flowEach = false, -- and its Profit for each one sold instead of all of them
  adviceWho = "me", adviceGoal = "balanced", adviceMax = false, -- What to do: ns.Advice's opts (money in gold),
  adviceRate = 5, adviceSeconds = 1800, adviceLeast = false, adviceMargin = false,
  adviceSure = false, -- false: no limit
  adviceCraft = true, adviceDisenchant = true, adviceDeal = true, adviceResell = true, -- and its kinds listed
  adviceLearn = true, adviceFlip = true, adviceConvert = true, adviceHave = true, adviceFarm = true, adviceBid = true,
  adviceRaise = true,
  adviceHidden = false } -- true: only what the player hid
-- Kept per character in TiboCraftProfitCharDB.window, so the window opens as it was left; the filter by its key.
local SAVED = { "profession", "sellTo", "deSellTo", "sortKey", "ascending", "crafts", "batchMode", "amount", "perCraft",
  "tab", "sorts", "profitable", "skillUps", "confident", "deSure", "deSource", "flowDays", "flowShow", "flowGroup", "flowEach",
  "adviceWho", "adviceGoal", "adviceMax", "adviceRate", "adviceSeconds", "adviceLeast", "adviceMargin", "adviceSure",
  "adviceCraft",  "adviceDisenchant", "adviceDeal", "adviceResell", "adviceLearn", "adviceFlip", "adviceConvert",
  "adviceHave", "adviceFarm", "adviceBid", "adviceRaise" }
local CONFIDENT = 7 -- the lowest Confidence "Confident only" keeps: the greens
local function SaveState()
  local saved = { filter = FILTERS[state.filter][1] }
  for _, key in ipairs(SAVED) do saved[key] = state[key] end
  TiboCraftProfitCharDB.window = saved
end
local function LoadState()
  local saved = TiboCraftProfitCharDB.window
  if not saved then return end
  for _, key in ipairs(SAVED) do if saved[key] ~= nil then state[key] = saved[key] end end
  -- "trainable" and "mine" (Known + learnable) were merged into "available".
  local key = (saved.filter == "trainable" or saved.filter == "mine") and "available" or saved.filter
  for i, filter in ipairs(FILTERS) do if filter[1] == key then state.filter = i end end
  -- Disenchant from AH and Recipes to resell were Filter entries; now the views Disenchant from the AH and Resell,
  -- their list's sort kept. The Filter is then as it starts.
  if key == "disenchant" then state.tab, state.deSource = "disenchant", "ah" end
  if key == "resell" then state.tab = "resell" end
  -- A view older versions had, Upgrades (Crafted upgrades before it), opens as Crafts, with Crafts' sort. Its filters
  -- (up*) aren't in SAVED, so SaveState leaves them out.
  if state.tab == "upgrades" or state.tab == "crafted" then
    local sort = state.sorts.crafts or { "profit", false }
    state.tab, state.sortKey, state.ascending = "crafts", sort[1], sort[2]
  end
  state.sorts.upgrades, state.sorts.crafted = nil, nil
  local shows = { jobs = true, sold = true, stock = true, all = true, out = true }
  -- (a save from before the jobs opens Flow on them)
  if not shows[state.flowShow] or not saved.flowGroup then state.flowShow = "jobs" end
  if state.flowGroup ~= "job" then state.flowGroup = "task" end
  if state.flowDays ~= 7 and state.flowDays ~= 30 then state.flowDays = false end
  if state.deSource ~= "ah" then state.deSource = "crafted" end
end
local rows, window, Update = {}
-- What the list shows (one local: UI.lua's main chunk is near Lua's 200): Draw.Rows works it out, over as many frames as
-- it takes, and Draw.List draws it. Draw.worked: { list (its rows, in no order), and what the status bar says of them:
-- tooHigh, hidden, ledger, otherFaction, lacking, makeSet, makeTotal, makeCount, advised, jobs }; nil while the first is
-- under way, or one for other choices.
local Draw = {}
local listWidth, listRows = LIST_WIDTH, ROWS -- the list's width and its rows in view, at the window's size (FitList)
local stateLoaded = false -- LoadState once, by the window or Options, whichever comes first
local function EnsureState()
  if not stateLoaded then LoadState() stateLoaded = true end
end

function Money(copper, colorSign)
  if not copper then return "|cff808080-|r" end
  local text = ns.FormatMoney(copper)
  if colorSign then return (copper < 0 and "|cffff4040" or "|cff40c040") .. text .. "|r" end
  return text
end

-- A Flow row's Profit as shown: all its sales', or with flowEach one's, over those with a known cost (ns.Flow's
-- profit leaves the others out); nil when none has one.
function FlowProfit(e)
  if not state.flowEach then return e.profit end
  local known = e.sold - e.unknownSold
  return e.profit and known > 0 and math.floor(e.profit / known + 0.5) or nil
end

-- Every view but Flow: recipes, or what you buy to disenchant or resell (ItemList).
local function RecipeTab() return state.tab ~= "flow" end
local function SellFor() return state.tab == "disenchant" and state.deSellTo or state.sellTo end
-- The column titles and texts of the list shown, when it names them its own way (FLOW_COLUMNS, FLOW_OUT_COLUMNS,
-- RESELL_COLUMNS), and their order (ORDER's key).
local function FlowTab() return state.tab == "flow" end
local function FlowOut() return FlowTab() and state.flowShow == "out" end
local function FlowJobs() return FlowTab() and state.flowShow == "jobs" and ns.JobRows ~= nil end
ns.JobsShown = FlowJobs -- (CreateWindow is at Lua's 60 upvalues)
function ns.JobsByJob() return state.flowGroup == "job" end
-- Disenchant from the AH, for enchanters while disenchanting is shown; else a saved one lists crafts (Disenchant
-- (crafted)), its deSource kept for when it's offered again.
local function DeFromAHOffered() return ns.ShowDisenchant() and ns.SkillLevel("Enchanting") ~= nil end
local function DisenchantMode()
  return state.tab == "disenchant" and state.deSource == "ah" and DeFromAHOffered()
end
-- The view shown, VIEWS' key: what View says, and what each view's sort is kept by.
local function ViewKey() return DisenchantMode() and "deals" or state.tab end
-- Whether View offers a view: the Disenchant ones while disenchanting is shown, Flow and What to do unless an update
-- added their file while the game was running (it takes a restart).
local function ViewOffered(key)
  if key == "disenchant" then return ns.ShowDisenchant() end
  if key == "deals" then return DeFromAHOffered() end
  if key == "flow" then return ns.Flow ~= nil end
  if key == "advice" then return ns.Advice ~= nil end -- (a file added by an update, as Flow's)
  return key == "crafts" or key == "cooldowns" or key == "resell"
end
local function ResellMode() return state.tab == "resell" end
local function CooldownsTab() return state.tab == "cooldowns" end
local function AdviceTab() return state.tab == "advice" end
function ns.AdviceAll() return state.adviceWho == "all" end
-- fn(...) with the materials got as the row shown counts them (`row`: What to do's, nil in the other views).
function ns.AsShown(row, fn, ...)
  if row then return ns.AsAdvised(row, fn, ...) end
  return fn(...)
end
local function TabColumns()
  return FlowOut() and FLOW_OUT_COLUMNS or FlowJobs() and JOB_COLUMNS or FlowTab() and FLOW_COLUMNS or ResellMode() and RESELL_COLUMNS
    or CooldownsTab() and COOLDOWN_COLUMNS or AdviceTab() and ADVICE_COLUMNS or nil
end
local function OrderKey() return FlowOut() and "flowOut" or FlowJobs() and "flowJobs" or state.tab end
-- A column's side and its widest in the list shown: the view's own (justify, width), else COLUMNS'.
local function Justify(col)
  local own = TabColumns() and TabColumns()[col[1]]
  return own and own.justify or col[4]
end
local function MaxWidth(col)
  local own = TabColumns() and TabColumns()[col[1]]
  return own and own.width or col[3]
end
-- What Flow counts (ns.Flow's opts).
local function FlowOptions() return { days = state.flowDays or nil } end
-- Skill colors that can still give a skill point (ns.Color).
local SKILL_UP = { orange = true, yellow = true, green = true }
-- Whether the list is items (one each), or What to do's mix, instead of recipes to craft.
local function ItemList() return not RecipeTab() or DisenchantMode() or ResellMode() or AdviceTab() end
-- Whether a column is hidden in the list shown: the recipes', as Options has it; Disenchant from the AH's, only by the
-- player's choice, since its Buy for and Disenchant are Cost and Sells for; the star's in every view.
local function Hidden(key)
  if key == "favorite" and (AdviceTab() or ResellMode() and ns.Uses("travel")) then return false end -- the crosses, the route's ticks
  if (CooldownsTab() or AdviceTab()) and key ~= "favorite" then return false end -- their own few columns, all shown
  if key == "favorite" or not ItemList() then return not ns.ColumnShown(key) end
  return DisenchantMode() and ColumnChoice(key) or false
end

-- Whether a batch column shows money per craft instead of for the whole batch, in this batch mode:
-- state.perCraft[mode][key] when the player right-clicked its title, else the default. With gold to
-- spend every batch costs about that much, and with gold to earn every batch makes about that much,
-- so those columns default to per craft.
local PER_CRAFT = { spend = { cost = true }, earn = { profit = true } }
local function Each(key)
  local chosen = state.perCraft[state.batchMode]
  if chosen and chosen[key] ~= nil then return chosen[key] end
  return PER_CRAFT[state.batchMode] and PER_CRAFT[state.batchMode][key] or false
end

-- A recipe row's money in column `key` for its batch (e.crafts crafts; nil when none fits), or per
-- craft (Each); items in Disenchant from the AH are one each.
function Total(e, copper, key)
  if not copper or ItemList() or Each(key) then return copper end
  return e.crafts and copper * e.crafts
end

-- A column's title: "Profit x20" for 20 crafts, "Profit total" when each row has its own crafts,
-- "Profit each" per craft. "" for a column the list doesn't show.
local function HeaderText(col)
  if Hidden(col[1]) then return "" end
  local tab = TabColumns()
  if tab then
    local own = tab[col[1]]
    if own and own.when and not own.when() then return "" end
    if own and own.each and state.flowEach then return string.format(L["%s each"], own[1]) end
    return own and (type(own[1]) == "function" and own[1]() or own[1]) or ""
  end
  if DisenchantMode() then return col[5] end
  if col[1] == "crafts" then return state.batchMode == "crafts" and "" or col[2] end
  if col[1] == "enchanting" then return state.tab == "disenchant" and L["Enchanting"] or "" end
  if col[1] == "yellow" and FILTERS[state.filter][1] == "known" then return "" end -- "known" in every row
  if col[1] == "stock" and not ns.Uses("pace") then return "" end
  if not col.batch then return col[2] end
  if state.batchMode == "crafts" and state.crafts == 1 then return col[2] end
  if Each(col[1]) then return string.format(L["%s each"], col[2]) end
  if state.batchMode == "crafts" then return string.format(L["%s x%d"], col[2], state.crafts) end
  return string.format(L["%s total"], col[2])
end

-- A column title's tip (the kit's, on hover): what the column is and how to sort by it; where the list names its
-- columns its own way, only the ones with a tip of their own (Flow's).
local function HeaderTip(header)
  local col, title = header.col, header.text:GetText() or ""
  local own = TabColumns() and TabColumns()[col[1]]
  local tip = own and own.tip
  if not own then tip = col.tip end
  if type(tip) == "function" then tip = tip() end
  if title == "" or (own and not tip) or (not own and (ItemList() or not (tip or col.batch))) then
    header.tipTitle, header.tipText = nil, nil
    return
  end
  header.tipTitle = title
  local sort = own and own.each and (state.flowEach and L["Click to sort. Right-click to show it for all sold."]
    or L["Click to sort. Right-click to show it for each one."])
    or (own or not col.batch) and L["Click to sort."] or Each(col[1])
    and L["Click to sort. Right-click to show it for the whole batch."] or L["Click to sort. Right-click to show it per craft."]
  header.tipText = FlowJobs() and tip or (tip and (tip .. "\n") or "") .. MUTED .. sort .. "|r"
end

-- The red marks of a recipe without a batch, which the status bar explains.
local function NoBatchMark(more) return Kit.Hex(Kit.C_EMPTY) .. (more and ">" .. ns.MAX_CRAFTS or "-") .. "|r" end

function CraftsText(e)
  if ItemList() or state.batchMode == "crafts" then return "" end
  if e.crafts then return tostring(e.crafts) end
  return NoBatchMark(e.noBatch == "max")
end

-- Why a recipe has no batch for the gold to spend or earn (ns.CraftsFor), for its details. "cooldown" is only gold
-- to earn that one craft doesn't make: a set number of crafts is cut to one instead (ns.Rank).
local NO_BATCH = {
  price = L["a material or the crafted item has no price"],
  budget = L["one craft costs more than that"],
  max = string.format(L["it takes more than %s crafts"], ns.MAX_CRAFTS),
  market = L["the auctions seen get too dear before it gets there"],
  loss = L["it loses money"],
  slow = L["a batch that big doesn't sell fast, so Sell: Safe counts it at the vendor's price"],
  flat = L["its materials cost the same at any size (only their lowest auction is known, or vendors sell them)"],
  gold = L["your gold doesn't pay for one craft"],
}
local function NoBatchText(e)
  local why = NO_BATCH[e.noBatch] or L["no price"]
  if e.noBatch == "listed" then
    why = (e.mostCrafts or 0) > 0 and string.format(e.mostCrafts == 1 and L["your last scan listed the materials " ..
      "for %d craft"] or L["your last scan listed the materials for %d crafts"], e.mostCrafts)
      or L["your last scan didn't list the materials for one craft"]
  elseif e.noBatch == "cooldown" then
    why = string.format(L["it can be made once every %s"], ns.CooldownText((ns.Cooldown(e.key))))
  end
  if state.batchMode == "crafts" then return string.format(L["Can't make %d crafts: %s."], state.crafts, why) end
  if state.batchMode == "best" then
    if e.noBatch == "pace" then why = string.format(L["not one craft's worth sells in %s days"], ns.PaceDays()[2]) end
    if e.noBatch == "thin" then why = string.format(L["one craft makes under %s%% on its cost"], ns.MinMarginPct()) end
    if e.noBatch == "high" then
      why = string.format(L["its price is well over the usual, and near the usual one a craft makes under %s%%"],
        ns.MinMarginPct())
    end
    return string.format(L["No best batch: %s."], why)
  end
  local gold = ns.FormatMoney(math.floor(state.amount * 10000 + 0.5))
  return string.format(state.batchMode == "spend" and L["No batch for %s: %s."] or L["Doesn't make %s: %s."], gold, why)
end

-- What Rank prices each recipe's batch for (see ns.Rank).
local function BatchSpec()
  if state.batchMode == "crafts" then return state.crafts end
  return { mode = state.batchMode, amount = state.batchMode == "best" and 0 or math.floor(state.amount * 10000 + 0.5) }
end

-- What to do's row `key`, nil when the list hasn't it.
local function AdviceRow(key)
  for _, e in ipairs(AdviceTab() and key and state.list or {}) do if e.key == key then return e end end
end

-- The selected recipe's crafts: its row's, or worked out when the list doesn't show it. nil when none fits. A set
-- number of crafts is 1 for a recipe with a cooldown (ns.Cooldown).
local function SelectedCrafts()
  if AdviceTab() then
    local row = AdviceRow(state.selected)
    return row and row.crafts
  end
  if state.batchMode == "crafts" then return ns.Cooldown(state.selected) and 1 or state.crafts end
  for _, e in ipairs(state.list or {}) do
    if not e.header and e.key == state.selected then return e.crafts end
  end
  local spec = BatchSpec()
  return state.selected and ns.CraftsFor(state.selected, SellFor(), spec.mode, spec.amount)
end

-- "Sells for": "v" marks an auction price below vendor value; with Sell: Highest, "(vendor)" marks
-- rows where the vendor pays more (and with Sell: Safe, "none" where neither counts); "^" marks an auction price
-- far above the usual one (ns.UsualPrice), except with Safe, which counts the usual one.
function RevenueText(e)
  if e.soldTo == "nothing" then return "|cffa0a0a0" .. L["none"] .. "|r" end
  if e.soldTo == "disenchant" then return Money(Total(e, e.revenue, "revenue")) .. " |cffa0a0a0" .. L["(DE)"] .. "|r" end
  if (SellFor() == "highest" or SellFor() == "safe") and e.soldTo == "vendor" then
    return Money(Total(e, e.revenue, "revenue")) .. " |cffa0a0a0" .. L["(vendor)"] .. "|r"
  end
  return Money(Total(e, e.revenue, "revenue")) .. (SellFor() == "auction" and e.belowVendor and " |cffff4040v|r" or "")
    .. (e.soldTo == "auction" and e.overUsual and SellFor() ~= "safe" and " |cffff4040^|r" or "")
end

-- "0.3d", with a ? when its sales a day aren't to be trusted (ns.Pace's doubt), colored by ns.PaceTier: green, white, yellow, grey. Red when the auction price is far above the
-- usual one (e.overUsual): the pace was at the usual price, so it says nothing about selling at this one
-- (Sell: Safe counts the usual price, so not there).
local PACE_COLORS = ns.PaceColors
function StockText(e)
  local days = e.stock
  if not days then return "" end
  return (e.overUsual and e.soldTo == "auction" and SellFor() ~= "safe" and "|cffff4040" or PACE_COLORS[ns.PaceTier(days)]) .. (days >= 100 and ">99d" or days < 10 and string.format("%.1fd", days)
    or string.format("%dd", math.floor(days))) .. "|r" .. (e.pace and e.pace.doubt and Kit.Hex(Kit.C_MUTED) .. "?|r" or "")
end

-- How a row's days to sell come out (ns.PaceLines), in the tooltip; `titled`: as its title too.
function ns.StockTip(e, titled)
  if titled then GameTooltip:SetText(L["Stock"] .. ": " .. StockText(e)) end
  local c = Kit.C_MUTED
  for _, line in ipairs(ns.PaceLines(e.pace)) do GameTooltip:AddLine(line, c[1], c[2], c[3], true) end
end

function MarginText(e)
  if not e.margin then return "|cff808080-|r" end
  return string.format("%s%d%%|r", e.margin < 0 and "|cffff4040" or "|cff40c040", math.floor(e.margin + 0.5))
end

-- A recipe with a cooldown has no gold per hour (ns.PerHour): how often it can be made instead, muted ("1 / 23 h").
function PerHourText(e)
  local cooldown = not e.perHour and not e.itemID and e.key and ns.Cooldown(e.key)
  if cooldown then return Kit.Hex(Kit.C_MUTED) .. string.format(L["1 / %s"], ns.CooldownText(cooldown, true)) .. "|r" end
  return Money(e.perHour, true) .. (e.short and " |cffff4040!|r" or "")
end

-- "45s", "2m 05s", "1h 05m"; "-" when a cast time is unknown.
function TimeText(e)
  local s = e.seconds and math.floor(e.seconds + 0.5)
  if not s then return "|cff808080-|r" end
  if s < 60 then return s .. "s" end
  if s < 3600 then return string.format("%dm %02ds", math.floor(s / 60), s % 60) end
  return string.format("%dh %02dm", math.floor(s / 3600), math.floor(s % 3600 / 60))
end

-- The profession the list is for. On the Disenchant view one that makes nothing to disenchant counts as all of them;
-- state.profession stays, for the Crafts view.
local function Profession()
  local p = state.profession or false
  if p and p ~= "main" and state.tab == "disenchant" and not ns.MakesDisenchantable(p) then return false end
  return p
end

-- Profession dropdown choices: the character's own professions (with "Known by my characters", your other
-- characters' too), or every profession for "All recipes" (and when no professions have been detected yet). state.profession is false for
-- all professions, "main" for the character's primary professions, or a profession's name.
local function ProfessionChoices()
  local list = {}
  local filter = FILTERS[state.filter][1]
  for name in pairs(ns.ProfessionNames) do
    if filter == "all" or ns.HasProfession(name, filter == "characters") then table.insert(list, name) end
  end
  if #list == 0 then for name in pairs(ns.ProfessionNames) do table.insert(list, name) end end
  table.sort(list, function(a, b) return ns.ProfessionText(a) < ns.ProfessionText(b) end) -- as shown
  local choices = { { false, L["All professions"] } }
  if next(ns.MainProfessions(filter == "characters")) then table.insert(choices, { "main", L["Main professions"] }) end
  local de = state.tab == "disenchant" -- there, only the professions with something to disenchant
  for _, name in ipairs(list) do
    if not de or ns.MakesDisenchantable(name) then table.insert(choices, { name, ns.ProfessionText(name) }) end
  end
  return choices
end

local function SellLabel()
  for _, c in ipairs(SELL_TO) do if c[1] == state.sellTo then return c[2] end end
end

local function ProfessionLabel()
  local p = Profession()
  return p == "main" and L["Main professions"] or p and ns.ProfessionText(p) or L["All professions"]
end

-- The window's controls, each in one place: on the control line (field: the window's frame of it, a dropdown), on the
-- settings panel's Filters page (page), or for craftMode on its Prices page.
-- { key, label, tip (text, or a function giving it, read again by Update), choices() as CreateDropdown's (a pick-one),
-- get(), set(value) (state only: Apply redraws), text() for a dropdown's text,
-- reset: it narrows the list, so the window's Reset sets it back to what it starts as (default) }.
local function FilterChoices()
  local choices = {}
  for i, filter in ipairs(FILTERS) do table.insert(choices, { i, filter[2] }) end
  return choices
end
local FLOW_PERIODS = { { false, L["All time"] }, { 7, L["Last 7 days"] }, { 30, L["Last 30 days"] } }
local FLOW_SHOWS = { { "jobs", L["Show: jobs"] }, { "sold", L["Results: sold"] }, { "stock", L["Results: in stock"] },
  { "all", L["Results: everything"] }, { "out", L["Results: not in the flow"] } }
local function Label(choices, value)
  for _, c in ipairs(choices) do if c[1] == value then return c[2] end end
end
-- The batch box: crafts (whole, 1 to 999) or gold (decimals, "2.5" or "2,5"). Returns whether it changed.
local function BatchText()
  if state.batchMode == "best" then return "" end
  return state.batchMode == "crafts" and tostring(state.crafts) or string.format("%g", state.amount)
end
local function SetBatchText(text)
  if state.batchMode == "best" then return false end
  local value = tonumber(((text or ""):gsub(",", ".")))
  if state.batchMode == "crafts" then
    value = math.max(1, math.min(999, math.floor(value or state.crafts)))
    local changed = value ~= state.crafts
    state.crafts = value
    return changed
  end
  if not value or value <= 0 then value = state.amount end
  local changed = value ~= state.amount
  state.amount = value
  return changed
end
-- What to do's: whose recipes, and the most gold to spend on one.
local ADVICE_WHO = { { "me", L["This character"] }, { "all", L["All my characters"] } }
local ADVICE_MAX = { { false, L["Any cost"] } }
for _, gold in ipairs({ 1, 5, 20, 50, 100, 500 }) do
  table.insert(ADVICE_MAX, { gold, string.format(L["Up to %d gold"], gold) })
end
table.insert(ADVICE_MAX, 2, { "half", L["Half of my gold"] })
table.insert(ADVICE_MAX, 3, { "quarter", L["A quarter of my gold"] })
local ADVICE_RATE = { { false, L["Any"] } }
for _, gold in ipairs({ 1, 2, 5, 10, 20, 50, 100 }) do
  table.insert(ADVICE_RATE, { gold, string.format(L["%d gold"], gold) })
end
local ADVICE_LEAST = { { false, L["Any"] }, { 0.1, string.format(L["%d silver"], 10) }, { 0.5, string.format(L["%d silver"], 50) } }
for _, gold in ipairs({ 1, 2, 5, 10, 20 }) do table.insert(ADVICE_LEAST, { gold, string.format(L["%d gold"], gold) }) end
local ADVICE_MARGIN = { { false, L["Any"] } }
for _, percent in ipairs({ 10, 20, 30, 50, 100 }) do table.insert(ADVICE_MARGIN, { percent, percent .. "%" }) end
local ADVICE_SECONDS = { { false, L["Any"] } }
for _, minutes in ipairs({ 5, 10, 20, 30, 60 }) do
  table.insert(ADVICE_SECONDS, { minutes * 60, string.format(L["%d minutes"], minutes) })
end
local ADVICE_SURE = { { false, L["Any"] }, { 3, "3" }, { 5, "5" }, { 7, "7" }, { 9, "9" } }
local function Field(key) -- get and set for a state field, the list back at its top
  return function() return state[key] end, function(value) state[key], state.offset = value, 0 end
end
local CONTROLS = {
  { key = "filter", field = "filterDropdown", label = L["Filter"], choices = FilterChoices, reset = true,
    get = function() return state.filter end, text = function() return FILTERS[state.filter][2] end,
    tip = L["Which recipes to list. Known only: the ones this character knows. Known by my characters: your other " ..
      "characters' too (each one is added when you log in on it). Known + available: also the ones you can learn " ..
      "now, from a trainer or a pattern on sale. All recipes: every recipe in the game. Favorites: the ones you " ..
      "starred."],
    set = function(value) state.filter, state.offset = value, 0 end },
  { key = "profession", field = "professionDropdown", label = L["Profession"], choices = ProfessionChoices,
    reset = true, get = Profession, text = ProfessionLabel,
    set = function(value) state.profession, state.offset = value, 0 end },
  { key = "sell", field = "sellDropdown", label = L["Sell (Crafts)"], choices = SellChoices,
    get = function() return state.sellTo end, text = SellLabel, set = function(value) state.sellTo = value end,
    tip = function()
      return string.format(L["Where the crafted items are sold, for Sells for and Profit. AH: at the lowest " ..
        "auction, after the cut. Vendor: to a vendor. Highest: whichever pays more. Safe (with %s): the auction " ..
        "house only for items that sell fast, at no more than their usual price; else the vendor."],
        ns.ProviderName("sales"))
    end },
  { key = "deSell", field = "deSellDropdown", label = L["Sell (Disenchant)"], choices = DeSellChoices,
    get = function() return state.deSellTo end, text = function() return Label(DE_SELL_TO, state.deSellTo) end,
    set = function(value) state.deSellTo = value end,
    tip = function()
      return string.format(L["What the materials each craft disenchants into count for. AH: their lowest auction, " ..
        "after the cut. Safe (with %s): the auction house only when they sell fast, at no more than their usual " ..
        "price; else the vendor."], ns.ProviderName("sales"))
    end },
  -- How the materials you can make are handled: a setting, the same on every character, not a filter.
  { key = "craftMode", label = L["Craft materials"], choices = function() return ns.CraftModes end,
    get = ns.CraftSetting,
    set = function(value)
      TiboCraftProfitDB.craftMode, TiboCraftProfitDB.craftMaterials = value, nil
      ns.ClearCraftsCache()
    end,
    tip = L["Materials you can make. Cheapest: made when that costs less than buying, for the most profit. Best " ..
      "gold/h: made when that gives more gold per hour even at the lowest price it sells for, to craft faster; " ..
      "with Gold to earn or Best batch, as Cheapest, which reaches the gold in step. Fastest: always bought, the " ..
      "quickest. The same on all your characters."] },
  { key = "batch", field = "batchDropdown", label = L["Batch"], choices = function() return BATCH_MODES end,
    get = function() return state.batchMode end, text = function() return Label(BATCH_MODES, state.batchMode) end,
    set = function(value) state.batchMode, state.offset = value, 0 end,
    tip = function()
      return string.format(L["How big each recipe's batch is: a number of crafts, as many as some gold buys, the " ..
        "fewest that earn some gold, or Best batch: where to stop buying, the first of: one more craft costing " ..
        "%d%% more than the one before (a price jump), the next craft making under %d%% of the first craft's " ..
        "margin or %d%% (all set in Settings, Prices), your gold, the listed materials, and on the auction house " ..
        "what sells in the Stock's steady days (with %s). A recipe's details say which, and where its " ..
        "materials get dearer."], ns.JumpPct(), ns.KeepMarginPct(), ns.MinMarginPct(), ns.ProviderName("sales"))
    end },
  { key = "flowDays", field = "flowDaysDropdown", label = L["Period"], choices = function() return FLOW_PERIODS end,
    reset = true, text = function() return string.format(L["Period: %s"], Label(FLOW_PERIODS, state.flowDays)) end,
    tip = L["What Sold and Profit count, and the totals in the status bar: everything since recording began, or " ..
      "only the last 7 or 30 days. What you have, what it cost, today's prices and the last sale and return are " ..
      "always as they are now."] },
  { key = "flowShow", field = "flowShowDropdown", label = L["Show"], choices = function() return FLOW_SHOWS end,
    text = function() return Label(FLOW_SHOWS, state.flowShow) end,
    set = function(value)
      -- The jobs and Not in the flow have their own columns: each list keeps its sort, as each view does (state.sorts).
      local before = OrderKey()
      state.sorts[before] = { state.sortKey, state.ascending }
      state.flowShow, state.offset, state.selected = value, 0, nil
      local after = OrderKey()
      local sort = state.sorts[after] or { after == "flowOut" and "cost" or "stock", false }
      if before ~= after then state.sortKey, state.ascending = sort[1], sort[2] end
    end,
    tip = L["Jobs: what is left of what you set out to make, to buy, craft, mail and sell. Results: what each sale " ..
      "really made. Of them, Sold: those sold in the period. In stock: those you still have some of. " ..
      "Everything: both, and what lost a deposit or was written off. Not in the flow: what you bought or sold that " ..
      "the flow leaves out, and what you took out, to put it in."] },
  { key = "adviceWho", field = "adviceWhoDropdown", label = L["Characters"], choices = function() return ADVICE_WHO end,
    text = function() return Label(ADVICE_WHO, state.adviceWho) end,
    tip = L["This character: what it can do alone. All my characters: also what the others on this realm and " ..
      "faction know (each one is added when you log in on it), one making the materials of another's craft and " ..
      "mailing them. All of it is priced with this character's Legacy perks and gold, so it's approximate."] },
  { key = "adviceGoal", field = "adviceGoalDropdown", label = L["Goal"], choices = function() return ns.AdviceGoals end,
    text = function() return Label(ns.AdviceGoals, state.adviceGoal) end,
    get = function() return state.adviceGoal end,
    set = function(value)
      state.adviceGoal, state.offset, state.selected = value, 0, nil
      state.sortKey, state.ascending = "perHour", false
    end,
    tip = L["How much risk to take. Safest: only what sales data says sells, counted at a price it has held on 3 days in " ..
      "4, a tenth of a day's sales at most and a quarter of your gold in each item. Balanced: counted at its usual " ..
      "price, a quarter of a day's sales and half of your gold. Most profit: at today's price up to a quarter over " ..
      "the usual one, half of a day's sales and all of your gold, what sells slowly too. No goal lists what doesn't " ..
      "pay on average as advice."] },
  { key = "adviceMax", field = "adviceMaxDropdown", label = L["Most to spend"], reset = true,
    choices = function() return ADVICE_MAX end, text = function() return Label(ADVICE_MAX, state.adviceMax) end,
    tip = L["The most gold to put in one of them, never more than this character has. A batch that costs more is cut " ..
      "to what this buys. With a quarter of your gold, one that goes wrong costs you little."] },
  { key = "adviceCraft", page = true, label = L["Crafts to sell"], reset = true,
    tip = L["Recommend making things to sell them as they are."] },
  { key = "adviceDisenchant", page = true, label = L["Crafts to disenchant"], reset = true,
    tip = L["Recommend making gear to disenchant it and sell the materials."] },
  { key = "adviceDeal", page = true, label = L["Gear to buy and disenchant"], reset = true,
    tip = L["Recommend auctions to buy, disenchant and sell the materials."] },
  { key = "adviceResell", page = true, label = L["Vendor goods to resell"], reset = true,
    tip = L["Recommend recipes and other goods to buy from vendors and sell at the auction house."] },
  { key = "adviceLearn", page = true, label = L["Recipes to learn"], reset = true,
    tip = L["Recommend recipes you could learn now, from a trainer or a pattern on sale, when the first batch also " ..
      "pays for learning them. With all your characters, the others' too."] },
  { key = "adviceRaise", page = true, label = L["Professions to raise"], reset = true,
    tip = L["List, under the best one, up to 5 recipes that would leave the most each day if you raised the profession, or " ..
      "got the recipe from a vendor that doesn't take gold for it or whose price isn't known: at least 1 gold a day, sold as " ..
      "it sells now. What that costs isn't counted."] },
  { key = "adviceFlip", page = true, label = L["Auctions to resell"], reset = true,
    tip = L["Recommend auctions far under the next one and the usual price, to list again, and those under what a " ..
      "vendor pays. The first ones need a full scan of the last 6 hours: only it sees every auction."] },
  { key = "adviceBid", page = true, label = L["Auctions to bid on"], reset = true,
    tip = L["Recommend bids far under what a vendor pays or the item usually sells for. They come from a full scan of " ..
      "the last 2 hours; if somebody bids more, the mail brings your gold back."] },
  { key = "adviceConvert", page = true, label = L["Essences to convert"], reset = true,
    tip = L["Recommend turning lesser essences into greater ones, or the other way round, when that sells for more. " ..
      "It takes no profession."] },
  { key = "adviceHave", page = true, label = L["What is in your bags"], reset = true,
    tip = L["Recommend selling what your bags hold that isn't bound, when the auction house pays more than a vendor. " ..
      "With all your characters, also what the others carried when you logged out of them."] },
  { key = "adviceFarm", page = true, label = L["Zones to farm"], reset = true,
    tip = L["Recommend looting where it paid you best, per hour and at today's prices. TiboCraftProfit counts what you " ..
      "loot; a zone is listed from half an hour of it on."] },
  { key = "adviceHidden", label = L["What you hid"], reset = true, -- (its button's: Draw.HiddenButton)
    tip = L["The cross at a row's end hides it, on every character. This lists all you hid, whatever your filters; the " ..
      "green tick there has one back. Click again for the list."] },
  { key = "adviceRate", page = true, label = L["Least gold an hour"], reset = true,
    choices = function() return ADVICE_RATE end,
    tip = L["What an hour of yours is worth. Anything that makes less an hour is left out, and the rest is ranked by " ..
      "what it leaves once your time is paid at this. The time is the crafts' or the trip's (15 minutes while it " ..
      "isn't known), and 2 minutes for each character in it to buy, mail and list."] },
  { key = "adviceSeconds", page = true, label = L["Longest time"], reset = true,
    choices = function() return ADVICE_SECONDS end,
    tip = L["A batch is cut to about this much crafting, and a vendor whose trip takes longer is left out."] },
  { key = "adviceLeast", page = true, label = L["Least average profit"], reset = true,
    choices = function() return ADVICE_LEAST end,
    tip = L["Leaves out what makes less than this in the On average column: what you'd expect to make, counting the " ..
      "chance that it doesn't sell. 10g if it sells, at 50%, and 2g lost if not: 4g on average."] },
  { key = "adviceMargin", page = true, label = L["Least profit, %"], reset = true,
    choices = function() return ADVICE_MARGIN end,
    tip = L["Leaves out what makes less than this on what it costs, if all of it sells: at 20%, each gold spent has to " ..
      "bring back 1g 20s. A batch is cut to as many crafts as still make it."] },
  { key = "adviceSure", page = true, label = L["Least Confidence"], reset = true,
    choices = function() return ADVICE_SURE end,
    tip = L["Leaves out what has a lower Confidence (Conf), 0 to 10. Goal: safest always asks for 7."] },
  { key = "profitable", page = true, label = L["Profitable only"], reset = true,
    tip = L["Only recipes that make a profit, with a batch the auctions in your last scan have the materials for."] },
  { key = "skillUps", page = true, label = L["Skill-ups only"], reset = true,
    tip = L["Only recipes that can still give a skill point (orange, yellow or green) to whoever crafts them: you, " ..
      "or with Known by my characters, the character in Skill. With Profitable only, the ones that pay to level."] },
  { key = "confident", page = true, label = L["Confident only"], reset = true,
    tip = string.format(L["Only recipes with a Confidence (Conf) of %d or more: likely enough to sell that the " ..
      "profit is worth the risk of it not selling."], CONFIDENT) },
  { key = "deSure", page = true, label = L["One result only"], reset = true,
    tip = L["Only crafts that disenchant into the same material every time, or all but 1 in 100: mostly blue and " ..
      "epic gear. Green gear gives dust, an essence or a shard by chance, so its value is an average."] },
}
local CONTROL = {}
for _, c in ipairs(CONTROLS) do
  if not c.get then c.get, c.set = Field(c.key) end
  if c.reset then c.default = c.get() end -- state is still as it starts
  CONTROL[c.key] = c
end
ns.Controls = CONTROL -- by key, for Options.lua's rows

-- Where an unknown recipe is learned: "trainer 40", "pattern 15", "trainer/pattern 15". A pattern says where it
-- comes from when Zockify or SkillUp Forever does (ns.PatternWhere): "vendor 15", "drop/world 15".
local SOURCE_LABELS = { trainer = L["trainer"], item = L["pattern"], trainer_inferred = L["trainer?"],
  drop = L["drop"], vendor = L["vendor"], quest = L["quest"] }
-- By the first word of ns.PatternWhere's English lines.
local WHERE_LABELS = { Vendor = L["vendor"], Drop = L["drop"], World = L["world"], Quest = L["quest"] }
local function PatternLabels(spellID, labels)
  local seen = {}
  for _, where in ipairs(ns.PatternWhere(spellID) or {}) do
    local label = WHERE_LABELS[where:match("^%a+")]
    if label and not seen[label] then seen[label] = true; table.insert(labels, label) end
  end
  if not next(seen) then table.insert(labels, SOURCE_LABELS.item) end
end
-- After an unknown recipe's source, a book for its trainer (ns.TrainerState): bright when the character's
-- skill is enough to learn it now, dim when not yet.
local BOOK = " |TInterface\\Icons\\INV_Misc_Book_09:0:0:2:0:64:64:5:59:5:59%s|t"
local TRAINER_ICONS = { now = BOOK:format(""), later = BOOK:format(":90:90:90") }
-- Then a coin for its patterns on the auction house (ns.PatternState): bright
-- when one was in the auction addon's latest full scan, dim when one was only seen before.
local AH_ICONS = {
  listed = " |TInterface\\MoneyFrame\\UI-GoldIcon:0:0:2:0|t",
  seen = " |TInterface\\MoneyFrame\\UI-GoldIcon:0:0:2:0:16:16:0:16:0:16:90:90:90|t",
}
function SkillText(e)
  local text
  if e.known then
    text = L["known"]
  elseif e.crafter then -- known by another character (Known by my characters)
    text = e.crafter:match("^(%S+)") or e.crafter
  else
    local labels = {}
    for _, source in ipairs(ns.Sources(e.spellID)) do
      if source == "item" then PatternLabels(e.spellID, labels)
      elseif SOURCE_LABELS[source] then table.insert(labels, SOURCE_LABELS[source]) end
    end
    text = (#labels > 0 and table.concat(labels, "/") or L["learn"]) .. " " .. (ns.LearnSkill(e.spellID) or "?")
  end
  local code = e.color and ns.ColorCodes[e.color]
  local trainer = not e.known and ns.TrainerState(e.spellID)
  local pattern = not e.known and ns.PatternState(e.spellID)
  return (code and ("|c" .. code .. text .. "|r") or text) .. (trainer and TRAINER_ICONS[trainer] or "")
    .. (pattern and AH_ICONS[pattern] or "")
end

-- What a new player still has to do, each nil once done: an auction price addon, a first price scan (no material has
-- a price), and opening the profession windows TiboCraftProfit hasn't read. The status line says the one the list is
-- empty or unpriced for; the details say both until a recipe is selected.
local function ScanHint()
  if not TiboHub.Has("prices.Price") then
    return string.format(L["No auction price addon is loaded: install %s, which TiboCraftProfit takes every price " ..
      "from."], ns.ProviderName("prices"))
  end
  if ns.HasPrices() then return nil end
  -- (a scan fills only a price addon that is also the auction addon loaded; another, whose prices come from
  -- elsewhere, just has none yet)
  if TiboHub.Prices.FromScans(ns.PriceSkip()) then
    return string.format(L["Open the auction house and run a scan with %s: TiboCraftProfit takes every price " ..
      "from it."], ns.ProviderName("prices"))
  end
  return string.format(L["%s has no price for any material yet: TiboCraftProfit takes every price from it."],
    ns.ProviderName("prices"))
end
local function ProfessionHint()
  if not next(TiboCraftProfitCharDB.skills) then
    return ns.EnglishClient and L["Open one of your profession windows, so TiboCraftProfit knows your recipes, or " ..
      "choose All recipes beside the search."]
      or L["TiboCraftProfit reads professions only on an English client for now. All recipes (beside the search) " ..
        "still lists every recipe."]
  end
  local unread = {}
  for i, name in ipairs(ns.UnreadProfessions()) do
    unread[i] = name == "Mining" and L["Mining (Smelting)"] or ns.ProfessionText(name) -- Mining: its spell's name
  end
  return #unread > 0 and string.format(L["Open your %s window once, so TiboCraftProfit knows your recipes."],
    table.concat(unread, ", ")) or nil
end
local function StartText()
  local lines = {}
  local scan, profession = ScanHint(), ProfessionHint()
  if scan or profession then
    table.insert(lines, Kit.Hex(Kit.C_GOLD) .. L["To get started"] .. "|r")
    if scan then table.insert(lines, "- " .. scan) end
    if profession then table.insert(lines, "- " .. profession) end
    table.insert(lines, "")
  end
  local old = ns.OldData()
  if old then
    table.insert(lines, Kit.Hex(Kit.C_MUTED) .. old .. "|r")
    table.insert(lines, "")
  end
  table.insert(lines, string.format(L["Each row is a recipe: what its materials cost, what it sells for and the " ..
    "profit left, at %s's prices."], ns.PriceNames()))
  table.insert(lines, "")
  table.insert(lines, L["- Click a recipe for its materials, where to learn it and whether it's likely to sell. One " ..
    "you know also opens in your profession window."])
  table.insert(lines, L["- Point at a column's title, or at a dropdown, for what it means."])
  table.insert(lines, L["- Click a column's title to sort by it."])
  table.insert(lines, L["- The star on a recipe's left adds it to your favorites."])
  return table.concat(lines, "\n")
end

-- An item's icon, or a question mark when the game has none.
local GetItemIcon = C_Item and C_Item.GetItemIconByID or GetItemIcon
local function ItemIcon(itemID, kind)
  if kind == "farm" then return "Interface\\Icons\\INV_Misc_Map_01" end
  local ok, icon = pcall(GetItemIcon, itemID)
  return ok and icon or "Interface\\Icons\\INV_Misc_QuestionMark"
end

-- A button over `icon`, a texture of `parent`'s: hovering it shows the tooltip of the item in its itemID, if any.
local function IconButton(parent, icon)
  local button = CreateFrame("Button", nil, parent)
  button:SetAllPoints(icon)
  button:SetScript("OnEnter", function(self)
    if not self.itemID then return end
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetHyperlink("item:" .. self.itemID)
    GameTooltip:Show()
  end)
  button:SetScript("OnLeave", function() GameTooltip:Hide() end)
  return button
end

-- The Flow view -----------------------------------------------------------------------------------------------------
local routeNote -- the last route in the Resell view, or why there's none: the details' text until a row is picked
local note -- what the last action did (in color), at the top of the details until another row is picked
local writeOff -- the write-off being asked for: { itemID, name, count, most (the item's stock) }; nil when none

local function ItemName(itemID)
  local item = ns.Items[itemID]
  return item and item.n or GetItemInfo and (GetItemInfo(itemID)) or ("item:" .. itemID)
end

-- An item's stock in the flow, its row's: a write-off takes its oldest lots, whatever their kind.
local function ItemStock(itemID)
  local n = 0
  for _, e in ipairs(state.ledger and state.ledger.rows or {}) do
    if e.itemID == itemID then n = n + e.stock end
  end
  return n
end

-- An item left out of the flow's details, in the shape ns.RecipeDetails gives (Core.lua): what was bought and sold of it
-- in the period, and why it's out; why it can't be put in, as an alert, when its button can't.
local function OutDetails(e)
  local C = ns.DetailColors
  local function Traded(n, copper) return n > 0 and n .. " · " .. Money(copper) or C.grey("-") end
  local d = { title = e.name .. MUTED .. ", " .. (e.out and L["taken out of the flow"] or L["not in the flow"]) .. "|r",
    alerts = {}, figures = { { L["Bought"], Traded(e.bought, e.spent) }, { L["Sold, after the cut"], Traded(e.sold, e.got) } },
    sections = {}, lines = {} }
  if not e.itemID then
    table.insert(d.alerts, string.format(L["%s logged it by its name only, so it can't be put in the flow from here."],
      LedgerName()))
  elseif e.out then
    table.insert(d.lines, L["You took it out of the flow: its purchases and sales aren't counted, and it has no row. " ..
      "Put it in to count them again."])
  else
    table.insert(d.lines, L["No recipe or disenchant uses it, so the flow leaves it out. Put it in to count what it " ..
      "makes: what you buy of it goes into your stock at its price, and its sales take from that."])
  end
  return d
end

-- The details with no row selected: what the last action did, what's missing, then what the view is.
local function FlowIdleText()
  if Draw.saidIn ~= state.flowShow then note = nil end -- (said in another of Flow's lists)
  if state.search ~= "" and state.list and #state.list == 0 then
    return (note and note .. "\n\n" or "") .. string.format(L["Nothing here has \"%s\" in its name. Clear the search to see it all."], state.search)
  end
  if FlowJobs() then return (note and note .. "\n\n" or "") .. ns.JobsIdle() end
  local ledger, lines = state.ledger, {}
  if note then table.insert(lines, note .. "\n") end
  local function Head(color, title, text) table.insert(lines, Kit.Hex(color) .. title .. "|r\n" .. text .. "\n") end
  if state.ledgerReading then
    table.insert(lines, string.format(L["Reading what %s logged..."], LedgerName()) .. "\n")
  elseif not ledger then
    Head(Kit.C_GOLD, L["Not recording yet"], L["Recording starts at your next login."])
  elseif not ledger.source then
    Head(Kit.C_EMPTY, string.format(L["%s isn't loaded"], LedgerName()), string.format(L["Without it the flow sees " ..
      "no purchases, sales or deposits: only your crafts and disenchants are recorded, and nothing counts as " ..
      "sold. Install %s, or turn it back on in Settings, General."], LedgerName()))
  elseif ledger.got == 0 then
    Head(Kit.C_GOLD, state.flowDays and string.format(L["Nothing sold in the last %d days"], state.flowDays)
      or L["Nothing sold yet"], L["Sales show here once you open their mail."])
  end
  table.insert(lines, string.format(L["What each sale really made, first in, first out. What you buy goes into " ..
    "your stock at its price; a craft passes its materials' cost on to what it makes, a disenchant to what it " ..
    "gives, and a sale takes the oldest first. Your characters on a realm share one stock, so mailing between " ..
    "them changes nothing.\n\nTiboCraftProfit records your crafts and disenchants (on every character it's loaded " ..
    "on); purchases, sales, deposits and returns come from %s, when you open the mail. Nothing from before " ..
    "recording began is counted.\n\nRight-click an item to take it out of the flow (gear you wear, what you don't " ..
    "sell). Click it for its details, where you can also write off what left without a sale (traded, used, " ..
    "destroyed): it stops counting as stock, and its cost as lost. Results: not in the flow lists what you bought or " ..
    "sold that the flow leaves out, and what you took out: right-click one there to put it in.\n\nEach row is an " ..
    "item, its money for one of it but Profit (right-click its title for each one): what one cost you on " ..
    "average, what one sells for today, the lowest price not to lose, the last sale and return. The status bar " ..
    "sums up your stock and the period. Point at a column's title for what it means. Not counted: Cooking's extra " ..
    "items."], LedgerName()))
  return table.concat(lines, "\n")
end

-- The Flow view's buttons on the details of `row` (nil: none): taking it out of the flow or putting it in, writing
-- off its stock (asking how many first), undoing the last write-off. Returns the room they take at the card's bottom.
local function DrawFlowButtons(row)
  local f = window
  local asking = row and writeOff and not row.untracked and writeOff.itemID == row.itemID
  local last = row and not row.untracked and not asking and ns.FlowLastWriteOff(row.itemID)
  f.flowMark:SetShown(row ~= nil and not asking)
  f.flowWriteOff:SetShown(row ~= nil and not row.untracked and not asking)
  f.flowUndo:SetShown(last and true or false)
  for _, w in ipairs({ f.flowCount, f.flowConfirm, f.flowCancel, f.flowPrompt }) do w:SetShown(asking or false) end
  if not row then return 34 end
  if asking then
    f.flowPrompt:SetText(string.format(L["Write off how many, oldest first? You have %d."], writeOff.most))
    return FLOW_BUTTONS + 14 -- the question may wrap

  end
  f.flowMark:ClearAllPoints()
  f.flowMark:SetPoint("BOTTOMRIGHT", f.card, "BOTTOMRIGHT", -8, 6)
  if row.untracked then
    f.flowMark:SetPoint("BOTTOMLEFT", f.card, "BOTTOMLEFT", 8, 6)
    f.flowMark.text:SetText(L["Put in the flow"])
    Kit.SetState(f.flowMark, row.itemID and "normal" or "disabled")
    f.flowMark.tipTitle, f.flowMark.tipText = L["Put in the flow"], row.itemID and L["Count this item's purchases " ..
      "and sales in the flow from now on, those since recording began included."] or
      string.format(L["%s logged it by its name only, so it can't be put in the flow from here."], LedgerName())
  else
    f.flowMark:SetPoint("LEFT", f.card, "CENTER", 3, 0)
    f.flowMark.text:SetText(L["Take out of the flow"])
    Kit.SetState(f.flowMark, "normal")
    f.flowMark.tipTitle, f.flowMark.tipText = L["Take out of the flow"], L["For what isn't for selling: gear you " ..
      "wear, what you use. Its purchases and sales stop counting and its row goes; crafts still use it. Results: not " ..
      "in the flow lists it, to put it back in."]
    local stock = ItemStock(row.itemID) > 0 -- of every kind: a write-off takes the item's oldest
    Kit.SetState(f.flowWriteOff, stock and "normal" or "disabled")
    f.flowWriteOff.tipText = stock and L["For stock that left without a sale: traded, mailed away, used, " ..
      "destroyed. It stops counting as stock, and its cost counts as lost. Asks how many first."]
      or L["Nothing of it is left to write off."]
  end
  if last then f.flowUndo.text:SetText(string.format(L["Undo the last write-off (%d)"], last.n or 0)) end
  return last and FLOW_BUTTONS or 34
end

-- The recipes picked for a route (the Resell view): [item ID] = true, until the game's interface loads again.
local onRoute = {}
local function CanRoute(e) return e.stop and ns.Uses("travel") end
local function ToggleRoute(e)
  if CanRoute(e) then onRoute[e.itemID] = not onRoute[e.itemID] or nil end
end
-- The rows a route would go through: the picked ones among those listed, else the selected one; and how many picked.
local function RouteRows()
  local picked, selected = {}, {}
  for _, e in ipairs(state.list or {}) do
    if CanRoute(e) then
      if onRoute[e.itemID] then table.insert(picked, e) end
      if e.key == state.selected then selected[1] = e end
    end
  end
  return #picked > 0 and picked or selected, #picked
end
-- Whether every listed recipe with a place to go to is ticked, and how many those are.
local function AllTicked()
  local count, all = 0, true
  for _, e in ipairs(state.list or {}) do
    if CanRoute(e) then count, all = count + 1, all and onRoute[e.itemID] or false end
  end
  return count > 0 and all, count
end
-- Ticks every listed recipe, or none any more, those a search leaves out too, when all were.
local function TickAll()
  if AllTicked() then
    wipe(onRoute)
  else
    for _, e in ipairs(state.list or {}) do if CanRoute(e) then onRoute[e.itemID] = true end end
  end
  Update("drawn")
end
-- The Resell view's route button, beside Show on the map, and the tick over the others.
local function DrawRoute()
  local rows, picked = RouteRows()
  local all, count = AllTicked()
  window.tickAll:SetShown(ResellMode() and count > 0)
  window.tickAll:SetAlpha(all and 1 or 0.4)
  window.route:SetShown(ResellMode() and ns.Uses("travel") or false)
  window.route.text:SetText(ns.PlanningRoute() and L["Planning..."] or picked > 0 and string.format(L["Route (%d)"],
    picked) or L["Take me there"])
  Kit.SetState(window.route, #rows > 0 and not ns.PlanningRoute() and "normal" or "disabled")
end

-- Says what an action on Flow did, at the top of the details, and redraws the list.
local function FlowDone(text)
  note, writeOff = Kit.Hex(Kit.C_DIFF) .. text .. "|r", nil -- the kit's blue: changed since last time
  Draw.saidIn = state.flowShow
  Update()
end
-- Takes a Flow row's item out of the flow, or puts one listed by Results: not in the flow in (its details' button, or a
-- right-click on its row). A mark only where the default differs: true on what no recipe or disenchant uses, false
-- on what they do.
local function ToggleFlowMark(e)
  if not (e and e.itemID) then return end
  local mark = ns.FlowMarked(e.itemID)
  if e.untracked then
    if mark == false then ns.FlowMark(e.itemID, nil) else ns.FlowMark(e.itemID, true) end
    FlowDone(string.format(L["%s is in the flow now."], e.name))
  else
    if mark == true then ns.FlowMark(e.itemID, nil) else ns.FlowMark(e.itemID, false) end
    FlowDone(string.format(L["%s is out of the flow. Results: not in the flow lists it, to put it back in."], e.name))
  end
end

-- Draws a row's details on the card, under its head (ShowDetail), and returns their height. `d` is the shape
-- ns.RecipeDetails gives (Core.lua), as every row's details are: its verdict in a band tinted its tone, its alerts, its
-- figures as tiles two abreast (a `wide` one alone on its line, as wide as the card), each section a title over a rule
-- and one line a row (the label cut with "..." left of the value, or the value on a second line when it leaves the
-- label too little; its note muted and wrapped under it), then its lines under `more`; or { lines } alone, for text only (a route, nothing selected). Rows, tiles and titles
-- come from pools, as many shown as `d` needs.
local function DrawDetails(d)
  local f, parent, pools = window, window.detailChild, window.detailPools
  local width, y = parent:GetWidth(), 0
  local function Place(region, x, top)
    region:ClearAllPoints()
    region:SetPoint("TOPLEFT", x, -top)
  end
  local v, band = d.verdict, f.verdict
  for _, piece in pairs(band) do piece:SetShown(v ~= nil) end
  if v then
    local color = TONES[v.tone] or Kit.C_MUTED
    Kit.Color(band.band, color, 0.14)
    Kit.Color(band.bar, color)
    for _, text in ipairs({ band.text, band.score }) do text:SetTextColor(color[1], color[2], color[3]) end
    band.text:SetText(v.text)
    band.score:SetText(v.score and string.format("%d/10", v.score) or "")
    band.reason:SetText(v.reason or "")
    Place(band.text, 10, y + 7)
    band.score:ClearAllPoints()
    band.score:SetPoint("TOPRIGHT", -8, -(y + 7))
    Place(band.reason, 10, y + 24)
    local height = 28 + ((v.reason or "") ~= "" and band.reason:GetStringHeight() + 2 or 0)
    for _, texture in ipairs({ band.band, band.bar }) do
      Place(texture, 0, y)
      texture:SetSize(texture == band.bar and 3 or width, height)
    end
    y = y + height + 8
  end
  local alerts = table.concat(d.alerts or {}, "\n")
  f.detailAlerts:SetText(alerts)
  f.detailAlerts:SetShown(alerts ~= "")
  if alerts ~= "" then
    Place(f.detailAlerts, 0, y)
    y = y + f.detailAlerts:GetStringHeight() + 8
  end
  local figures, half = d.figures or {}, (width - TILE_GAP) / 2
  local column, line = 0, 0 -- where the next tile goes: 0 or 1 across, the line of tiles down
  for i, figure in ipairs(figures) do
    pools.tiles[i] = pools.tiles[i] or { bg = parent:CreateTexture(nil, "BACKGROUND"),
      label = Kit.Text(parent, "GameFontHighlightSmall", Kit.C_MUTED), value = Kit.Text(parent, "GameFontHighlight") }
    local tile = pools.tiles[i]
    if figure.wide and column > 0 then column, line = 0, line + 1 end -- a wide one starts a line of its own
    local tileWidth = figure.wide and width or half
    local x, top = column * (half + TILE_GAP), y + line * (TILE_HEIGHT + TILE_GAP)
    if figure.wide or column == 1 then column, line = 0, line + 1 else column = 1 end
    Kit.Color(tile.bg, Kit.C_CONTROL, 0.7)
    Place(tile.bg, x, top)
    tile.bg:SetSize(tileWidth, TILE_HEIGHT)
    for _, text in ipairs({ tile.label, tile.value }) do
      text:SetWidth(tileWidth - 12)
      text:SetJustifyH("LEFT")
      text:SetWordWrap(false)
    end
    Place(tile.label, x + 6, top + 5)
    Place(tile.value, x + 6, top + 18)
    tile.label:SetText(figure[1])
    tile.value:SetText(figure[2])
  end
  for i, tile in ipairs(pools.tiles) do
    for _, piece in pairs(tile) do piece:SetShown(i <= #figures) end
  end
  y = y + (line + column) * (TILE_HEIGHT + TILE_GAP) -- a half line left open counts as one
  local titles, rows = 0, 0
  local function Title(text)
    titles = titles + 1
    pools.titles[titles] = pools.titles[titles] or { rule = parent:CreateTexture(nil, "ARTWORK"),
      text = Kit.Text(parent, "GameFontNormalSmall", Kit.C_GOLD) }
    local title = pools.titles[titles]
    y = y + 6
    title.rule:ClearAllPoints()
    if f.card.look then
      Kit.Divider(title.rule, "TOP", 0, -y)
    else
      Kit.Color(title.rule, Kit.C_EDGE)
      title.rule:SetPoint("TOPLEFT", 0, -y)
      title.rule:SetPoint("TOPRIGHT", 0, -y)
      title.rule:SetHeight(1)
    end
    Place(title.text, 0, y + 6)
    title.text:SetText(text)
    y = y + 22
  end
  for _, section in ipairs(d.sections or {}) do
    Title(section.title)
    for _, line in ipairs(section.rows) do
      rows = rows + 1
      if not pools.rows[rows] then
        local label, value = Kit.Text(parent, "GameFontHighlightSmall", Kit.C_MUTED), Kit.Text(parent)
        local note = Kit.Text(parent, "GameFontHighlightSmall", Kit.C_MUTED)
        label:SetJustifyH("LEFT")
        label:SetWordWrap(false)
        value:SetJustifyH("RIGHT")
        value:SetWordWrap(false)
        note:SetJustifyH("LEFT")
        note:SetWidth(width - NOTE_INDENT)
        pools.rows[rows] = { label = label, value = value, note = note }
      end
      local row = pools.rows[rows]
      row.label:SetText(line[1])
      row.value:SetText(line[2])
      -- The label keeps a third of the row at least: a value that leaves it less, when the label needs more, goes on a
      -- line of its own under it.
      f.measure:SetText(line[1])
      local room = width - (row.value:GetStringWidth() or 0) - 8
      local apart = room < width / 3 and (f.measure:GetStringWidth() or 0) > room
      row.value:ClearAllPoints()
      row.value:SetPoint("TOPRIGHT", 0, -(apart and y + DETAIL_ROW or y))
      Place(row.label, 0, y)
      if apart then row.label:SetPoint("TOPRIGHT", 0, -y) else row.label:SetPoint("RIGHT", row.value, "LEFT", -8, 0) end
      y = y + (apart and 2 or 1) * DETAIL_ROW
      row.note:SetText(line[3] or "")
      if line[3] then
        Place(row.note, NOTE_INDENT, y - 2)
        y = y + row.note:GetStringHeight() + 2
      end
    end
  end
  local text = table.concat(d.lines or {}, "\n")
  f.detail:SetText(text)
  f.detail:SetShown(text ~= "")
  if text ~= "" then
    if d.more then Title(d.more) end
    local color = d.more and Kit.C_MUTED or Kit.C_TEXT
    f.detail:SetTextColor(color[1], color[2], color[3])
    Place(f.detail, 0, y)
    y = y + f.detail:GetStringHeight()
  end
  for i, title in ipairs(pools.titles) do
    for _, piece in pairs(title) do piece:SetShown(i <= titles) end
  end
  for i, row in ipairs(pools.rows) do
    for key, piece in pairs(row) do piece:SetShown(i <= rows and (key ~= "note" or (piece:GetText() or "") ~= "")) end
  end
  return y
end

-- key is a recipe's spell ID, or "item:<id>" for an item in Disenchant from the AH, on Resell and on Flow
-- (Flow's "name:<name>" for what the ledger addon logged by its name only).
local function ShowDetail(key)
  state.selected = key
  local itemID = type(key) == "string" and tonumber(key:match("^item:(%d+)"))
  local recipeKey = type(key) == "number" and not FlowTab()
  window.favorite:SetShown(recipeKey)
  local canList = recipeKey and Market.CanMakeLists()
  window.shopping:SetShown(canList)
  local crafts = recipeKey and SelectedCrafts() or nil
  if recipeKey then
    window.favorite.text:SetText(ns.IsFavorite(key) and L["Unfavorite"] or L["Favorite"])
    window.shopping.text:SetText(crafts and crafts > 1 and string.format(L["Shopping list x%d"], crafts)
      or L["Shopping list"])
    Kit.SetState(window.shopping, crafts ~= nil and "normal" or "disabled")
  end
  local row
  for _, e in ipairs(key and not RecipeTab() and state.list or {}) do if e.key == key then row = e end end -- (a header has none)
  if writeOff and not (row and row.itemID == writeOff.itemID) then writeOff = nil end
  local advice = AdviceTab() and AdviceRow(key)
  local gone = advice and advice.gone and advice -- (hidden, and it has no figures nor steps now)
  if gone then advice = nil end
  local route = ResellMode() and routeNote -- in place of the selected recipe's, without a title
  local details = route and { lines = { route } }
    or row and (row.task and ns.JobDetails(row) or row.untracked and OutDetails(row) or ns.FlowDetails(row, state.flowDays))
    or itemID and (ResellMode() or advice and advice.kind == "resell") and ns.VendorRecipeDetails(itemID)
    or advice and ns.TradeDetails(advice)
    or itemID and RecipeTab() and ns.DisenchantDetails(itemID)
    or gone and not recipeKey and { title = gone.name, lines = { L["You hid it. It wouldn't be in the list now anyway: it doesn't pay or can't be done now, or your filters leave it out."] } } or nil
  local title = details and details.title
  if recipeKey and not row then
    -- Without a batch, say why; the details are then for 1 craft (for a set number of crafts, for them).
    local why
    for _, e in ipairs(state.list or {}) do
      if e.key == key and e.noBatch then
        why = crafts and NoBatchText(e) or string.format(L["%s These details are for 1 craft."], NoBatchText(e))
      end
    end
    details = ns.AsShown(advice, ns.RecipeDetails, key, advice and advice.sellTo or SellFor(), crafts or 1, why)
    title = details.title
  end
  -- What to do: its verdict and figures, by what the list counts, and its steps, over the details every view gives.
  if advice and details then
    details.verdict, details.figures = ns.AdviceVerdict(advice), ns.AdviceFigures(advice)
    for i, section in ipairs(ns.AdviceSteps(advice)) do table.insert(details.sections, i, section) end
  end
  -- What the last action did goes first, with the alerts, under the verdict.
  if note and details and details.alerts and not route then table.insert(details.alerts, 1, note) end
  -- The card's head: the item's icon beside the first line, its name, as tall as that wraps; the rest scrolls under
  -- it. With nothing selected there's no head.
  window.detailIcon:SetShown(title ~= nil)
  window.detailIconButton:SetShown(title ~= nil)
  window.detailTitle:SetShown(title ~= nil)
  local head = 0
  if title then
    local recipe = not row and not itemID and ns.Recipes[key]
    window.detailIconButton.itemID = row and row.itemID or itemID or recipe and recipe.m and recipe.m[1]
    window.detailIcon:SetTexture(ItemIcon(window.detailIconButton.itemID, advice and advice.kind))
    window.detailTitle:SetText(title)
    head = math.max(32, window.detailTitle:GetStringHeight())
    window.detailIcon:SetPoint("TOPLEFT", window.card, "TOPLEFT", 8, -8 - (head - 32) / 2)
    head = head + 8
  end
  window.detailScroll:SetPoint("TOPLEFT", window.card, "TOPLEFT", 8, -8 - head)
  local height = DrawDetails(details or { lines = { FlowTab() and FlowIdleText() or AdviceTab() and Draw.added and note
    and note .. "\n\n" .. L["Click another row to see what else pays."] or DisenchantMode() and
    string.format(L["Gear on the auction house worth more disenchanted than its price, from your last %s " ..
    "scan. Select an item for what it disenchants into; with the auction house open, clicking it " ..
    "also searches for it."], ns.ScanName()) or ResellMode() and
    L["Recipes a vendor sells for gold that go for much more on the auction house: the vendor is far, or keeps few. " ..
    "Nobody needs the profession to buy or sell one. Select one for every vendor that sells it, with its zone and " ..
    "coordinates; TiboCraftProfit records what each one has when you open its window."] or AdviceTab()
    and not (ScanHint() or ProfessionHint()) and L["What pays best now, in one ranking: crafts, recipes to learn, " ..
    "gear to disenchant, vendor goods and auctions to resell, essences to convert, what your bags hold and zones " ..
    "to farm. Nothing here pays under this Goal and Most to spend."]
    or StartText() } })
  -- The buttons at the card's bottom: one line of them, two for Flow's and over a recipe's, to add it as a job.
  local buttons = DrawFlowButtons(row and not row.task and row or nil)
  local resell = (ResellMode() or advice and (advice.kind == "resell" or advice.kind == "goods")) and itemID
  DrawRoute()
  window.pin:SetShown(resell and true or false)
  if resell then
    local v = ns.VendorStop(ns.RecipeVendors(itemID))
    Kit.SetState(window.pin, v and "normal" or "disabled")
    window.pin.tipText = v and string.format(L["Marks %s with the game's waypoint (%s), in place of the one you have, " ..
      "and opens the map there. With several vendors, the first on the list above that your faction can buy from."],
      v.name, ns.VendorPlace(v.vendor)) or L["No vendor your faction can buy from has a known point on the map."]
  end
  buttons = Draw.PlaceJobButtons(row, advice, recipeKey and not gone, resell or recipeKey, buttons)
  window.detailScroll:SetPoint("BOTTOMRIGHT", window.card, "BOTTOMRIGHT", -18, buttons)
  -- A new selection starts at the top; redraws of the same one keep the scroll position.
  if key ~= window.detailKey then window.detailScroll:Fit(0) end
  window.detailScroll:Fit(height)
  window.detailKey = key
end

-- Says what an action on the selected row did, at the top of its details: `lines`, the first in color.
local function Say(lines)
  note = Kit.Hex(Kit.C_DIFF) .. lines[1] .. "|r" .. (lines[2] and "\n" .. table.concat(lines, "\n", 2) or "")
  window.detailKey = nil -- (scrolled to its top)
  Draw.saidIn = state.flowShow
  ShowDetail(state.selected)
end

-- Which columns the list shows, by key: those with a title (Update).
local visible = {}
-- A column's text in a row; "" in a column that isn't shown: its cell is 0 wide, which a font string takes as no limit.
local function CellText(col, e)
  if not visible[col[1]] or e.gone and col[1] ~= "name" and col[1] ~= "gives" then return "" end
  local tab = TabColumns()
  if tab then
    local own = tab[col[1]]
    return own[2] and own[2](e) or e[col[1]] or ""
  end
  if col[1] ~= "name" then return col.text(e) end
  return NameText(e)
end

-- Takes up to `over` pixels from the fitted columns, always from the widest; with `words`, only from the columns of
-- words, down to MIN_TEXT. Returns what's left to take.
local function Shrink(widths, over, words)
  while over > 0 do
    local widest
    for _, col in ipairs(COLUMNS) do
      local width = col.fit and widths[col[1]] or 0
      if (not words or Justify(col) == "LEFT" and width > MIN_TEXT) and width > (widths[widest] or 0) then
        widest = col[1]
      end
    end
    if not widest then break end
    widths[widest], over = widths[widest] - 1, over - 1
  end
  return over
end

-- Column widths for the list measured last (Measure): fitted columns as wide as their widest text, "name" takes the
-- rest. When that's under MIN_NAME the fitted ones give way, so no row runs past the list's width. A resize or another
-- order measures no text: that is most of a long list's drawing.
local Measure, ColumnWidths
do
  local measured = {} -- the columns' widths for that list, before they give way: [key] = width
  function Measure(list)
    local fitted = {}
    for _, col in ipairs(COLUMNS) do
      local width = 0
      if col[1] == "favorite" then
        width = Hidden("favorite") and 0 or col[3]
      elseif col.fit and visible[col[1]] then
        local measure, done = window.measure, {}
        local most = MaxWidth(col) > 0 and MaxWidth(col) or math.huge
        measure:SetText(HeaderText(col))
        local widest = measure:GetStringWidth()
        for _, e in ipairs(list) do
          if widest + 12 >= most then break end
          ns.Breathe()
          local text = CellText(col, e)
          if not done[text] then
            done[text] = true
            measure:SetText(text)
            widest = math.max(widest, measure:GetStringWidth())
          end
        end
        width = math.min(most, math.ceil(widest) + 12)
      end
      fitted[col[1]] = width
    end
    measured = fitted
  end
  function ColumnWidths()
    local widths, others, count = {}, 0, 0
    for key, width in pairs(measured) do
      widths[key], others, count = width, others + width, count + (width > 0 and 1 or 0)
    end
    local over = others + MIN_NAME - listWidth
    -- (What to do's are nearly all figures: up to 8 more between two, of what's to spare)
    local more = AdviceTab() and over < 0 and math.min(8, math.floor(-over / count)) or 0
    for key, width in pairs(widths) do if width > 0 then widths[key], others = width + more, others + more end end
    Shrink(widths, Shrink(widths, over, true))
    widths.name = math.max(MIN_NAME, listWidth - others)
    return widths
  end
end

local function Layout(widths)
  for key, header in pairs(window.headers) do header:SetShown(visible[key]) end
  local x = 0
  for _, key in ipairs(ORDER[OrderKey()] or ORDER.recipes) do
    local width, header = widths[key], window.headers[key]
    local justify = Justify(header.col)
    header:SetWidth(width)
    header:SetPoint("TOPLEFT", PAD + x, -LIST_TOP)
    header.text:SetJustifyH(justify)
    -- (past the row's icon, and in What to do, whose rows start with it, past the selected row's bar)
    local indent = key == "name" and ICON + 4 + (AdviceTab() and 6 or 0) or 0
    for _, row in ipairs(rows) do
      -- A section header's title runs from the row's start up to A day, where its value is.
      if key == "perHour" then row.title:SetWidth(math.max(0, x - 6)) end
      row.cells[key]:SetWidth(math.max(0, width - 6 - indent))
      row.cells[key]:SetPoint("LEFT", x + indent, 0)
      row.cells[key]:SetJustifyH(justify)
    end
    if key == "name" then Draw.nameLeft, Draw.nameWidth = x + indent, width - 6 - indent end -- (SetRow's)
    x = x + width
  end
end

-- The favorite star, or in the Resell view the tick of the ones on the route: always shown on those, and faintly on
-- the recipe under the mouse. What to do's, the last
-- column, is a cross to hide the row, on them all, or among the hidden a tick to have it back.
local function UpdateStar(row)
  local e = row.e
  if AdviceTab() then
    row.star.icon:SetTexture("Interface\\RaidFrame\\ReadyCheck-" .. (state.adviceHidden and "Ready" or "NotReady"))
    row.star:SetShown(e and not e.header or false)
    row.star:SetAlpha(row.star:IsMouseOver() and 1 or 0.4)
    return
  end
  local resell = ResellMode()
  local recipe = e and not e.header and (resell and CanRoute(e) or not e.itemID and RecipeTab())
  local on = recipe and (resell and onRoute[e.itemID] or not resell and ns.IsFavorite(e.spellID))
  row.star.icon:SetTexture(resell and "Interface\\RaidFrame\\ReadyCheck-Ready"
    or "Interface\\TargetingFrame\\UI-RaidTargetingIcon_1")
  row.star:SetShown(recipe and (on or row:IsMouseOver()) and not Hidden("favorite") or false)
  row.star:SetAlpha(on and 1 or 0.4)
end

local function SetRow(row, e)
  UpdateStar(row)
  -- A section header (Cooldowns): its title over a band, its value under A day; no icon, no clicks.
  row.title:SetShown(e.header or false)
  row.band:SetShown(e.header or false)
  row.icon:SetShown(not e.header)
  row.iconButton:SetShown(not e.header)
  row:EnableMouse(not e.header)
  if e.header then
    row.title:SetText(MUTED .. e.title .. "|r")
    for _, col in ipairs(COLUMNS) do row.cells[col[1]]:SetText("") end
    local value = e.value and (AdviceTab() and AdviceMoney(e.value) or ns.FormatMoney(math.floor(e.value + 0.5)))
    row.cells.perHour:SetText(value and MUTED .. value .. "|r" or "")
    return
  end
  -- Every listed recipe makes an item; on Flow, what the ledger addon logged by name only has no item: a question mark.
  row.iconButton.itemID = e.itemID or e.spellID and ns.Recipes[e.spellID].m[1]
  row.icon:SetTexture(ItemIcon(row.iconButton.itemID, e.kind))
  for _, col in ipairs(COLUMNS) do row.cells[col[1]]:SetText(CellText(col, e)) end
  -- By job: a job over a band, its steps further in, their icons with them.
  if Draw.nameLeft then
    local further = e.indent and ICON or 0
    row.cells.name:SetPoint("LEFT", Draw.nameLeft + further, 0)
    row.cells.name:SetWidth(math.max(0, Draw.nameWidth - further))
  end
  row.band:SetShown(e.job ~= nil and e.key ~= state.selected)
end

-- The visible rows of state.list from state.offset; scrolling only needs this.
local function DrawRows()
  for i, row in ipairs(rows) do
    local e = i <= listRows and state.list and state.list[state.offset + i] or nil
    row.e = e
    if e then
      SetRow(row, e)
      row:SetSelected(not e.header and e.key == state.selected)
      row:Show()
    else
      row:Hide()
    end
  end
end

-- The scroll bar for state.list in listRows rows, the offset kept within it, and the rows drawn.
local function FitScroll()
  local maxOffset = math.max(0, #state.list - listRows)
  state.offset = math.min(state.offset, maxOffset)
  window.scroll:SetHeight(listRows * ROW_HEIGHT)
  window.scroll:SetMinMaxValues(0, maxOffset)
  window.scroll:SetValue(state.offset)
  if maxOffset > 0 then window.scroll:Show() else window.scroll:Hide() end
  DrawRows()
end

-- The list at window `f`'s `width` and `height`: as wide as the details leave, as many rows as fit (made as first
-- needed, f.MakeRow), its scroll bar beside it. Update and Resized lay its columns out and draw its rows.
local function FitList(f, width, height)
  listWidth = width - (WIDTH - LIST_WIDTH)
  listRows = math.max(MIN_ROWS, math.floor((height - (HEIGHT - ROWS * ROW_HEIGHT)) / ROW_HEIGHT))
  for i = #rows + 1, listRows do f.MakeRow(i) end
  for _, row in ipairs(rows) do row:SetWidth(listWidth) end
  f.scroll:ClearAllPoints()
  f.scroll:SetPoint("TOPLEFT", PAD + listWidth + 4, -LIST_TOP - 18)
end

-- The window's onResize (the kit's): the list follows its new size.
local function Resized(f, width, height)
  FitList(f, width, height)
  if state.list then
    Layout(ColumnWidths())
    FitScroll()
  end
end

-- Show view `key` (VIEWS'): each view keeps its own sort; the selection goes with the list.
local function SelectView(key)
  if key == ViewKey() then return end
  local function Sorted(view) return view == "flow" and OrderKey() or view end -- (each of Flow's lists has its own)
  state.sorts[Sorted(ViewKey())] = { state.sortKey, state.ascending }
  for _, view in ipairs(VIEWS) do
    if view[1] == key then state.tab, state.deSource = view[3], view[4] or state.deSource end
  end
  -- Flow: what holds most gold first; Cooldowns: what pays most a day; What to do: on average
  local sort = state.sorts[Sorted(key)] or { key == "flow" and (FlowOut() and "cost" or "stock")
    or (key == "cooldowns" or key == "advice") and "perHour" or "profit", false }
  state.sortKey, state.ascending = sort[1], sort[2]
  state.selected, state.offset, note, routeNote, Draw.added = nil, 0, nil, nil, nil
  ShowDetail(nil)
  Update()
end

-- For the tour (Tour.lua): whether View offers a view, and showing it, its first row selected too with `select` when
-- none is.
ns.OffersView = ViewOffered
function ns.ShowView(key, select)
  SelectView(key)
  for _, e in ipairs(select and not state.selected and state.list or {}) do
    if e.key then
      state.selected = e.key
      Update("drawn")
      return
    end
  end
end

-- The control line, left to right, by the window's fields: those the view has (Applies), closed up. They fit the line
-- at its widest, in every language: their widths are fixed, Reset's and Filters' aside.
local LINE = { "search", "adviceWhoDropdown", "adviceGoalDropdown", "adviceMaxDropdown", "hiddenButton", "watchButton", "filterDropdown", "professionDropdown", "flowShowDropdown",
  "flowDaysDropdown", "jobsTask", "jobsJob", "jobsList", "jobsCopy", "batchDropdown", "crafts", "sellDropdown", "deSellDropdown", "scanButton" }
local EDGE, GAP = 10, 6 -- the line's room left and right of its controls, and the room between them

-- Which controls the view and its list have: the line's by the window's field, the Filters page's by their key.
-- Cooldowns lists recipes but always for one craft: no batch, and none of the Filters page's.
local function Applies()
  local listed = not ItemList() -- recipes: Crafts, Cooldowns, Disenchant's crafts
  local recipes = listed and not CooldownsTab()
  local disenchant = recipes and state.tab == "disenchant"
  return { search = true, filterDropdown = listed, professionDropdown = listed,
    flowDaysDropdown = FlowTab() and not FlowJobs(), flowShowDropdown = FlowTab(),
    jobsTask = FlowJobs(), jobsJob = FlowJobs(), jobsList = FlowJobs() and Market.CanMakeLists(),
    jobsCopy = FlowJobs() and ns.CanCopyJobs(),
    batchDropdown = recipes,
    crafts = recipes and state.batchMode ~= "best", -- the batch only applies to recipes
    adviceWhoDropdown = AdviceTab(), adviceGoalDropdown = AdviceTab(), adviceMaxDropdown = AdviceTab(),
    sellDropdown = listed and not disenchant, deSellDropdown = disenchant, scanButton = listed or AdviceTab(),
    adviceCraft = AdviceTab(), adviceDisenchant = AdviceTab() and ns.ShowDisenchant(),
    adviceDeal = AdviceTab() and ns.ShowDisenchant(), adviceResell = AdviceTab(), adviceRate = AdviceTab(),
    adviceLearn = AdviceTab(), adviceFlip = AdviceTab(), adviceConvert = AdviceTab(), adviceHave = AdviceTab(),
    adviceFarm = AdviceTab(), adviceBid = AdviceTab(), adviceRaise = AdviceTab(),
    hiddenButton = AdviceTab() and (state.adviceHidden or ns.HiddenCount() > 0),
    watchButton = AdviceTab() and Market.CanMakeLists(),
    adviceHidden = AdviceTab(), adviceSeconds = AdviceTab(), adviceLeast = AdviceTab(), adviceMargin = AdviceTab(), adviceSure = AdviceTab(),
    profitable = recipes, skillUps = recipes, confident = recipes, deSure = disenchant }
end

-- The view's filters that aren't as they start (CONTROLS' reset), what Reset sets back. `page`: only those on the
-- Filters page.
local function ChangedFilters(page)
  local changed, applies = {}, Applies()
  for _, c in ipairs(CONTROLS) do
    if c.reset and applies[c.field or c.key] and (c.page or not page) and c.get() ~= c.default then
      table.insert(changed, c)
    end
  end
  return changed
end

-- What the settings panel's Filters page shows now: the list's name, and its controls there (CONTROLS), maybe none.
function ns.FilterPage()
  local controls, applies = {}, Applies()
  for _, c in ipairs(CONTROLS) do
    if c.page and applies[c.key] then table.insert(controls, c) end
  end
  return Label(VIEWS, ViewKey()), controls
end

-- Settings, gold while its panel is open, and Filters, gold while that shows the Filters page, with how many of the
-- page's filters aren't as they start, which its tip names. Update and the panel (Options.lua) run it.
function ns.PaintPanelButtons()
  local page, names = ns.SettingsPage(), {}
  Kit.SetState(window.settings, page and "active" or "normal")
  for i, c in ipairs(ChangedFilters(true)) do names[i] = c.label end
  window.filters:SetOpen(page == "filters", #names)
  if #select(2, ns.FilterPage()) == 0 then Kit.SetState(window.filters, "disabled") end
  window.filters.tipText = L["The view's other filters, in a panel beside the window."] .. (#names > 0 and "\n"
    .. Kit.Hex(Kit.C_DIFF) .. string.format(L["Changed, so they decide what's listed: %s."], table.concat(names, ", "))
    .. "|r" or "")
end

-- Shows the view's controls on the line and puts them side by side. The kit's controls draw inside their frames, so a
-- frame's edge is where the control ends.
local function LayLine()
  local applies, x = Applies(), EDGE
  for _, field in ipairs(LINE) do
    local c = window[field]
    c:SetShown(applies[field])
    if applies[field] then
      c:ClearAllPoints()
      c:SetPoint("LEFT", x, 0)
      x = x + c:GetWidth() + GAP
    end
  end
end

-- What to do's list: the plan (Advice.lua) under a title of its own with what it costs and leaves, then the others, each
-- in the sort's order but the best one, on top. The best is selected until the player picks another, or when the one
-- picked is gone.
local suggested -- the key selected so
local function AdviceSections(list, advised)
  advised.count, advised.guesses, advised.doubtful = #list, 0, 0
  if state.adviceHidden then
    local out, found = { { header = true, title = L["What you hid: the green tick has one back"] } }, false
    for _, e in ipairs(list) do
      table.insert(out, e)
      found = found or e.key == state.selected
    end
    if not found then state.selected = list[1] and list[1].key end
    return out
  end
  local best, out, found = advised.best, {}, false
  local plan = advised.plan.count > 1 and advised.plan
  if best then
    out = { plan and { header = true, title = string.format(L["Your plan: do all of these, %s with the deposits"], ListMoney(plan.cost)),
      value = plan.expected } or { header = true, title = L["The best now"] }, best }
    for _, e in ipairs(plan and list or {}) do if e.plan and e ~= best then table.insert(out, e) end end
  elseif #list > 0 then out = { { header = true, title = L["Nothing solid to do now"] } } end
  -- (under the best one, where they're seen: they pay every day, but not today)
  if #advised.goals > 0 then table.insert(out, { header = true, title = L["Worth raising a profession or getting the recipe for"] }) end
  for _, e in ipairs(advised.goals) do
    table.insert(out, e)
    found = found or e.key == state.selected
  end
  -- (what the player's own limits leave out, said here: easy to forget they're set)
  local left = advised.limited > 0 and string.format(L["%d more under your limits in Filters; the best leaves %s"],
    advised.limited, ListMoney(advised.limitedBest))
  local solid, doubts, titles = {}, {}, {}
  for _, e in ipairs(list) do
    if e.doubt then
      if not doubts[e.doubt] then doubts[e.doubt] = {} table.insert(titles, e.doubt) end
      table.insert(doubts[e.doubt], e)
    elseif e ~= best and not (plan and e.plan) then table.insert(solid, e) end
    if e.guess then advised.guesses = advised.guesses + 1 end
    found = found or e.key == state.selected
  end
  if #solid > 0 or left then
    local title = plan and L["Also pays, outside the plan"] or L["Then"]
    table.insert(out, { header = true, title = #solid > 0 and left and title .. ". " .. left or left or title })
  end
  for _, e in ipairs(solid) do table.insert(out, e) end
  -- (last, by what's doubtful of them: not to be taken for advice)
  table.sort(titles)
  for _, title in ipairs(titles) do
    table.insert(out, { header = true, title = string.format(L["Doubtful: %s"], title) })
    for _, e in ipairs(doubts[title]) do table.insert(out, e) end
    advised.doubtful = advised.doubtful + #doubts[title]
  end
  if Draw.added and not found then -- (one more click on Add to jobs would add the next one)
    suggested, state.selected = nil, nil
  elseif not found or state.selected == suggested then
    suggested = best and best.key
    state.selected = suggested
  end
  return out
end

-- What a click on a row's star, tick or cross does (UpdateStar), and what its tooltip says it will (nil: nothing).
function Draw.ClickStar(e)
  if ResellMode() then
    ToggleRoute(e)
    Update("drawn")
  elseif AdviceTab() then
    ns.HideAdvice(e)
    if state.adviceHidden and ns.HiddenCount() == 0 then -- (nothing left there: back to the list)
      state.adviceHidden = false
      return Update()
    end
    Update("again")
  else
    ns.StarRecipe(e.spellID)
  end
end
function Draw.StarTip(e)
  if AdviceTab() then return state.adviceHidden and L["Have it back in What to do"] or L["Hide it from What to do"] end
  if ResellMode() then return onRoute[e.itemID] and L["Take off the route"] or L["Add to the route"] end
  if e.itemID then return nil end
  return ns.IsFavorite(e.spellID) and L["Remove from favorites"] or L["Add to favorites"]
end

-- What to do's button on the control line: how many the player hid, gold while the list is those (PaintHidden, before the
-- line is laid out).
function Draw.HiddenButton(f)
  local c = CONTROL.adviceHidden
  f.hiddenButton = Kit.FlatButton(f.bar, 40, "", function()
    c.set(not c.get())
    state.offset, note, Draw.added = 0, nil, nil
    Update()
  end)
  f.hiddenButton.tipTitle, f.hiddenButton.tipText, f.hiddenButton.tipAnchor = c.label, c.tip, "ANCHOR_TOP"
end
function Draw.PaintHidden()
  Kit.SetLabel(window.hiddenButton, string.format(L["Hidden: %d"], ns.HiddenCount()))
  Kit.SetState(window.hiddenButton, state.adviceHidden and "active" or "normal")
end

-- What to do's choices, as ns.Advice takes them.
function Draw.AdviceOpts()
  return { who = state.adviceWho, goal = state.adviceGoal, search = state.search,
    max = ns.AdviceMax(state.adviceMax), hidden = state.adviceHidden, rate = state.adviceRate and state.adviceRate * 10000 or nil,
    least = state.adviceLeast and state.adviceLeast * 10000 or nil, margin = state.adviceMargin or nil, sure = state.adviceSure or nil,
    seconds = state.adviceSeconds or math.huge, off = { craft = not state.adviceCraft,
      disenchant = not state.adviceDisenchant, deal = not state.adviceDeal, resell = not state.adviceResell,
      learn = not state.adviceLearn, flip = not state.adviceFlip, convert = not state.adviceConvert,
      have = not state.adviceHave, farm = not state.adviceFarm, bid = not state.adviceBid,
      goal = not state.adviceRaise } }
end

-- What to do's button for the watch list (ns.MakeWatchList), worked out over several frames.
function Draw.WatchButton(f)
  f.watchButton = Kit.FlatButton(f.bar, 40, "", function()
    local opts = Draw.AdviceOpts()
    ns.Later(function()
      ns.PricePass(true)
      local said = ns.MakeWatchList(opts)
      ns.PricePass()
      if not AdviceTab() then return end
      Draw.added, state.selected = "watch", nil -- (alone in the details, until another row is picked)
      Say(said)
      Update("drawn")
    end)
  end)
  Kit.SetLabel(f.watchButton, L["Watch list"])
  f.watchButton.tipTitle, f.watchButton.tipAnchor = L["Watch list"], "ANCHOR_TOP"
  f.watchButton.tipText = string.format(L["A list in %s of the materials for what your characters craft, each with the " ..
    "most to pay for it so that a recipe pays, by the Characters, Goal and filters chosen here. Search it whenever " ..
    "you are at the auction house: only what is cheap enough comes out. Make it again every day or so, as the limits follow " ..
    "what the crafts sell for."], ns.ProviderName("auctionhouse"))
end

-- A click on a job's task: something to buy or sell is searched at the auction house, and a craft you know opens in its window.
function Draw.OpenTask(e)
  if e.act == "buy" or e.act == "sell" then
    Market.Search({ ItemName(e.itemID) })
  elseif e.act == "craft" and ns.IsKnown(e.spellID) then
    local _, why = ns.OpenRecipe(e.spellID)
    if why then Say({ why }) end
  end
end

-- The jobs' buttons: on the control line, how the list is grouped and the shopping list of them all; on the details, what
-- can be done with the row (PlaceJobButtons).
function Draw.JobButtons(f)
  local function Button(parent, label, title, text, click, look)
    local button = Kit.FlatButton(parent, 40, "", click, look)
    Kit.SetLabel(button, label)
    button.tipTitle, button.tipText, button.tipAnchor = title, text, "ANCHOR_TOP"
    return button
  end
  local function Group(group)
    return function()
      state.flowGroup, state.offset, state.selected, note = group, 0, nil, nil
      Update()
    end
  end
  f.jobsTask = Button(f.bar, L["By task"], L["By task"], L["What every job needs, together: all there is to buy, then " ..
    "each character's crafts, the mail, and what to sell."], Group("task"))
  f.jobsJob = Button(f.bar, L["By job"], L["By job"], L["Each job with its own steps. Click a job to change how many it " ..
    "makes, finish it or delete it."], Group("job"))
  f.jobsList = Button(f.bar, L["Shopping list"], L["Shopping list"], string.format(L["One list in %s with what every open " ..
    "job still needs from the auction house, less what you hold or have in the mail. It takes the place of the " ..
    "last one made here, never of a recipe's."], ns.ProviderName("auctionhouse")), function()
      state.selected = nil
      Say(ns.JobsShopping())
      Update("drawn")
    end, "primary")
  f.jobsCopy = Button(f.bar, L["Copy list"], L["Copy list"], string.format(L["The same list as a line of text to paste " ..
    "into %s, which then counts what you buy."], ns.ProviderName("lists")), function()
      local line, addon = ns.JobsLine(), ns.ProviderName("lists")
      if line then
        return ns.ShowText(string.format(L["Shopping list for %s"], addon), string.format(L["Press Ctrl+C (Cmd+C on Mac) " ..
          "to copy it, then type %s and paste it there. It has only what is bought at the auction house. Each copy is a " ..
          "new list in %s: delete the old one."], ns.Adapters.Lists.How(), addon), line)
      end
      state.selected = nil
      Say({ L["The open jobs need nothing from the auction house."] })
      Update("drawn")
    end)

  local function Selected()
    for _, e in ipairs(state.list or {}) do if e.key and e.key == state.selected then return e end end
  end
  local function Wide(button, y) -- (across the card, `y` over its bottom)
    button:SetHeight(22)
    button:SetPoint("BOTTOMLEFT", f.card, "BOTTOMLEFT", 8, y)
    button:SetPoint("BOTTOMRIGHT", f.card, "BOTTOMRIGHT", -8, y)
  end
  f.jobAdd = Button(f.card, L["Add to jobs"], L["Add to jobs"], nil, function(self)
    if GetTime() < (self.again or 0) then return end -- (a double click adds one)
    self.again = GetTime() + 1
    f.crafts:ClearFocus()
    f.crafts:Commit()
    local key, advice, job, why = state.selected, AdviceRow(state.selected), nil, nil
    if advice then
      job = ns.AddJob(advice)
    else
      local row, count = Selected(), SelectedCrafts()
      if not count then return end
      job, why = ns.AddRecipeJob(key, count, SellFor(), row and not row.known and row.crafter or nil)
    end
    Say(job and { string.format(L["%s is in your jobs."], job.name), L["View: Flow lists them, with what is left to do."], why }
      or { why or L["It can't be a job."] })
    if job and advice then -- (What to do leaves out what the jobs have)
      Draw.added = true
      Update("again")
    end
  end)
  f.jobAddPlan = Button(f.card, L["Add the plan"], L["Add the plan"], L["Adds every row of your plan to your jobs, but " ..
    "those an open job already has. They stay as they are now, whatever you spend."], function()
      local added, had = ns.AddPlan(state.list or {})
      Say({ string.format(added == 1 and L["%d job added."] or L["%d jobs added."], added)
        .. (had > 0 and " " .. string.format(L["%d were there already."], had) or ""),
        L["View: Flow lists them, with what is left to do."] })
      if added > 0 then
        Draw.added = true
        Update("again")
      end
    end)
  f.jobDone = Button(f.card, "", L["Mark as done"], L["For what can't be seen from here: the mail, or something " ..
    "you did another way. By job, the same button takes it back."], function()
      local row, undo = Selected(), Draw.marked
      if undo and undo.note == note and not row then
        ns.MarkJob(undo.row, true)
        return FlowDone(string.format(L["%s: not done."], undo.row.name))
      end
      if not (row and row.steps) then return end
      local done = ns.MarkJob(row)
      FlowDone(string.format(done and L["%s: marked as done."] or L["%s: not done."], row.name))
      Draw.marked = done and { row = row, note = note } or nil -- (By task lists it no more: undone from the card)
      ShowDetail(state.selected)
    end)
  Wide(f.jobDone, 6)
  -- With no jobs, the way to where they come from; after adding some in What to do, the way to them.
  f.jobsGo = Button(f.card, "", "", nil, function()
    if FlowTab() then return SelectView("advice") end
    SelectView("flow")
    ns.ControlSet("flowShow", "jobs")
  end, "primary")
  Wide(f.jobsGo, 6)
  f.jobCount = Kit.ValueBox(f.card, 50, function() return f.jobCount and f.jobCount.job and tostring(f.jobCount.job.n) or "" end,
    function(text)
      local job, n = f.jobCount.job, tonumber(text)
      if not (job and n) or math.floor(n) == job.n then return end
      ns.SetJobCount(job, n)
      Update("again")
    end)
  f.jobCount:SetMaxLetters(3)
  f.jobCount:SetPoint("BOTTOMLEFT", f.card, "BOTTOMLEFT", 8, 5)
  f.jobCount.tipTitle, f.jobCount.tipText = L["How many"], L["How many the job makes. What is left, its cost and its " ..
    "profit follow in proportion."]
  f.jobDelete = Button(f.card, L["Delete"], L["Delete"], L["Takes the job out of the list. What you made or bought for it " ..
    "stays yours. Asks once more."], function(self)
      local job = f.jobCount.job
      if not job then return end
      if self.sure ~= job then
        self.sure = job
        Kit.SetLabel(self, L["Delete it?"])
        return
      end
      self.sure = nil
      ns.DeleteJob(job)
      FlowDone(string.format(L["%s: deleted."], job.name))
    end, "danger")
  f.jobDelete:SetHeight(22)
  f.jobDelete:SetPoint("BOTTOMRIGHT", f.card, "BOTTOMRIGHT", -8, 6)
  f.jobFinish = Button(f.card, "", L["Finish"], L["Counts the job as finished as it is, its steps left undone too, or " ..
    "opens it again."], function()
      local job = f.jobCount.job
      if not job then return end
      ns.CloseJob(job)
      FlowDone(string.format(job.closed and L["%s: finished."] or L["%s: open again."], job.name))
    end)
  f.jobFinish:SetHeight(22)
  f.jobFinish:SetPoint("LEFT", f.jobCount, "RIGHT", 6, 0)
  f.jobFinish:SetPoint("RIGHT", f.jobDelete, "LEFT", -6, 0)
end

-- Shows the jobs' buttons the selected row has: `row` Flow's, `advice` What to do's, `recipe` whether it's a recipe;
-- `under`: its other buttons are on the card's bottom line, so to add it goes over them. `room`: what the others take
-- at the card's bottom; returns it with these.
function Draw.PlaceJobButtons(row, advice, recipe, under, room)
  local f, task = window, row and row.task and row or nil
  local job = task and task.job
  local made = ns.JobRows and recipe and ns.Recipes[state.selected].m
  local add = advice and ns.CanJob and ns.CanJob(advice) or not advice and made or false
  for _, w in ipairs({ f.jobCount, f.jobFinish, f.jobDelete }) do w:SetShown(job ~= nil) end
  local byHand = task and not job and task.act ~= "buy" and (task.left > 0 or task.marked)
  local undo = not row and FlowJobs() and note and Draw.marked and Draw.marked.note == note
  f.jobDone:SetShown(byHand or undo or false)
  local go = not row and not advice and not recipe and not undo and (FlowJobs() and state.search == "" and Draw.worked
    and Draw.worked.jobs and Draw.worked.jobs.open == 0 and L["Open What to do"]
    or AdviceTab() and Draw.added == true and L["See your jobs"]) or nil
  f.jobsGo:SetShown(go ~= nil)
  if go then
    f.jobsGo.text:SetText(go)
    f.jobsGo.tipTitle = go
    f.jobsGo.tipText = FlowTab() and L["What pays now with your gold: add its plan, or any of its rows, to your jobs."]
      or L["In View: Flow, with what is left to do."]
  end
  f.jobAdd:SetShown(add and true or false)
  local planned = 0
  for _, e in ipairs(add and advice and advice.plan and state.list or {}) do if e.plan then planned = planned + 1 end end
  f.jobAddPlan:SetShown(planned > 1)
  if job then
    if f.jobCount.job ~= job then
      f.jobCount.job = job
      f.jobCount:SetText(tostring(job.n))
    end
    f.jobFinish.text:SetText(job.closed and L["Open again"] or L["Finish"])
  end
  if f.jobDelete.sure then -- (asked, and then something else done: it asks again)
    f.jobDelete.sure = nil
    Kit.SetLabel(f.jobDelete, L["Delete"])
  end
  if undo then
    f.jobDone.text:SetText(L["Undo"])
  elseif byHand then
    local jobs, count = {}, 0
    for _, s in ipairs(task.steps) do if not jobs[s.job] then jobs[s.job], count = true, count + 1 end end
    f.jobDone.text:SetText(task.left == 0 and L["Not done"] or count > 1
      and string.format(L["Mark as done in %d jobs"], count) or L["Mark as done"])
  end
  f.jobDone.kind = task and task.byHand and "primary" or nil -- (what counts by itself isn't to be marked)
  Kit.SetState(f.jobDone, "normal")
  if not add then return room end
  local y, has = under and 34 or 6, ns.HasJob(state.selected)
  f.jobAdd.text:SetText(has and L["Add again"] or L["Add to jobs"])
  f.jobAdd.tipText = L["Adds it to your jobs, in View: Flow: what is left to buy, craft, mail and sell, all your jobs " ..
    "together. It stays as it is now, whatever the prices do."] .. (has and "\n" .. L["An open job has it already."] or "")
  Kit.SetState(f.jobAdd, (advice or SelectedCrafts()) and "normal" or "disabled")
  for _, button in ipairs({ f.jobAdd, f.jobAddPlan }) do
    button:SetHeight(22)
    button:ClearAllPoints()
  end
  f.jobAdd:SetPoint("BOTTOMLEFT", f.card, "BOTTOMLEFT", 8, y)
  f.jobAddPlan:SetPoint("BOTTOMRIGHT", f.card, "BOTTOMRIGHT", -8, y)
  f.jobAddPlan:SetPoint("LEFT", f.card, "CENTER", 3, 0)
  if planned > 1 then f.jobAdd:SetPoint("RIGHT", f.card, "CENTER", -3, 0)
  else f.jobAdd:SetPoint("BOTTOMRIGHT", f.card, "BOTTOMRIGHT", -8, y) end
  return math.max(room, y + 28)
end

-- The jobs changed, or what you hold did (Jobs.lua): the list again, once for a burst of them.
do
  local waiting = false
  function ns.RefreshJobs()
    if waiting or not (window and window:IsShown() and FlowJobs()) then return end
    waiting = true
    C_Timer.After(0.2, function()
      waiting = false
      if window:IsShown() and FlowJobs() then Update("again") end
    end)
  end
end

-- Nothing listed until the rows for the new choices are there (Work.lua): the old ones aren't what the window says.
function Draw.Wait()
  Draw.worked, state.list = nil, {}
  FitScroll()
  window.status:SetText(L["Calculating..."])
end

-- Draws the window. `how`: nil when a choice changed what it lists; "again" for the same choices worked out again (the
-- prices changed, or it opens): the rows stay until then; "drawn" when only how the rows are shown changed (their
-- order, the one selected, a star), "figures" when their columns' figures did too: nothing is worked out.
function Update(how)
  if not window then return end
  ns.PricePass(true) -- each item's price asked once in this draw (Core.lua's AuctionPrice), until its end below
  -- Materials made when cheaper (ns.CraftMode): with gold to earn, or the most profit, "goldh" would leap.
  ns.SetEarning(AdviceTab() -- (its batches are the best ones)
    or not CooldownsTab() and (state.batchMode == "earn" or state.batchMode == "best")) -- Cooldowns: no batch
  -- A view no longer offered (ViewOffered) opens Crafts; View names the one shown, in gold (chosen).
  if not ViewOffered(ViewKey()) and state.tab ~= "crafts" then ns.PricePass() SelectView("crafts") return end
  window.view:Refresh(string.format(L["View: %s"], Kit.Hex(Kit.C_GOLD) .. Label(VIEWS, ViewKey()) .. "|r"))
  if state.sellTo == "safe" and not ns.Uses("pace") then state.sellTo = "auction" end -- the sales addon is off
  if state.deSellTo == "desafe" and not ns.Uses("pace") then state.deSellTo = "disenchant" end
  -- Sorted by a column the list doesn't show: by Profit instead, or by name when that's hidden too.
  for _, col in ipairs(COLUMNS) do visible[col[1]] = HeaderText(col) ~= "" end
  if not visible[state.sortKey] then
    state.sortKey, state.ascending = visible.profit and "profit" or "name", not visible.profit
  end
  SaveState()
  local searched, total = ns.MaterialScanProgress()
  Kit.SetState(window.scanButton, (searched ~= nil or ns.CanScanMaterials()) and "normal" or "disabled")
  window.scanButton.text:SetText(searched and string.format(L["Stop (%d/%d)"], searched, total) or L["Scan materials"])
  for _, c in ipairs(CONTROLS) do
    if c.field then
      window[c.field]:Refresh(c.text())
      if type(c.tip) == "function" then window[c.field].tipText = c.tip() end -- it reads the settings
    end
  end
  Draw.PaintHidden()
  Kit.SetState(window.jobsTask, state.flowGroup == "task" and "active" or "normal")
  Kit.SetState(window.jobsJob, state.flowGroup == "job" and "active" or "normal")
  LayLine()
  window.reset:SetShown(#ChangedFilters() > 0)
  ns.PaintPanelButtons()
  ns.DrawFilterPage()
  for _, header in pairs(window.headers) do
    header.text:SetText(HeaderText(header.col))
    HeaderTip(header)
  end
  if (how == "drawn" or how == "figures") and (Draw.worked or ns.Working()) then -- (not worked out yet: drawn so when it is)
    if Draw.worked and how == "figures" then Measure(Draw.worked.list) end
    if Draw.worked then Draw.List() end
  else
    ns.Work(Draw.Rows, function()
      Draw.List()
      ns.PricePass()
    end, not (how == "again" and Draw.worked) and Draw.Wait or nil)
  end
  ns.PricePass()
end

function Draw.Rows()
  local filter, deMode = FILTERS[state.filter], DisenchantMode()
  local list, tooHigh, hidden, ledger, otherFaction, lacking, makeSet, makeTotal, makeCount, advised, jobs
  if FlowJobs() then
    list, jobs = ns.JobRows(state.flowGroup, state.search)
  elseif FlowTab() then
    list = {}
    ledger, state.ledgerReading = ns.Flow(FlowOptions())
    state.ledger = ledger
    local search = state.search:lower()
    local function Found(...)
      if search == "" then return true end
      for i = 1, select("#", ...) do
        local text = select(i, ...)
        if text and text:lower():find(search, 1, true) then return true end
      end
    end
    if FlowOut() then
      -- What the ledger addon logged that the flow leaves out, then whatever else was taken out, so that what was
      -- never bought or sold in the period can be put back in too.
      local out, listed = ledger and ns.FlowUntracked(FlowOptions()) or {}, {}
      for _, e in ipairs(out) do
        e.itemID, e.key = e.id, e.id and "item:" .. e.id or "name:" .. e.name
        listed[e.key] = true
      end
      for itemID, mark in pairs(ledger and TiboCraftProfitDB.flowMarks or {}) do
        if mark == false and not listed["item:" .. itemID] then
          table.insert(out, { id = itemID, itemID = itemID, key = "item:" .. itemID, name = ItemName(itemID), bought = 0,
            spent = 0, sold = 0, got = 0, out = true })
        end
      end
      for _, e in ipairs(out) do
        e.untracked, e.gives = true, e.out and L["Taken out"] or L["Not used"]
        e.crafts, e.cost, e.perHour, e.revenue = e.bought, e.spent, e.sold, e.got -- under the columns' keys, to sort
        if Found(e.name) then table.insert(list, e) end
      end
    else
      local show = state.flowShow
      for _, e in ipairs(ledger and ledger.rows or {}) do
        if (show ~= "sold" or e.sold > 0) and (show ~= "stock" or e.stock > 0) and Found(e.name) then
          table.insert(list, e)
        end
      end
    end
  elseif AdviceTab() then
    list, advised = ns.Advice(Draw.AdviceOpts())
    advised.best = list[1] and not list[1].doubt and list[1] or nil
    if state.adviceHidden then -- (all of it in one list, what these choices leave out too)
      for _, e in ipairs(advised.goals) do table.insert(list, e) end
      advised.goals = {}
      for _, e in ipairs(ns.HiddenGone(list, state.search)) do table.insert(list, e) end
    end
    local both = {}
    for _, rows in ipairs({ list, advised.goals }) do for _, e in ipairs(rows) do table.insert(both, e) end end
    for _, e in ipairs(both) do -- under the columns' keys
      e.byAverage = e.worth -- (sorts as ranked)
      e.margin = (e.cost or 0) > 0 and e.profit / e.cost * 100 or nil
      local n = e.crafts or e.count or 1
      e.gives = e.gone and L["Not in the list now"] or e.from and L["Get the recipe"]
        or e.kind == "goal" and string.format("%s %d > %d", ns.ProfessionText(ns.Recipes[e.spellID].p), e.skill, e.needs)
        or (n > 1 and n .. "x " or "") .. ADVICE_KINDS[e.kind] -- (first: seen if cut)
      local names = {}
      for i, name in ipairs(e.path) do names[i] = ns.FirstName(name) end
      e.enchanting = table.concat(names, " > ")
    end
  elseif deMode then
    list, tooHigh = ns.DisenchantDeals(state.search)
    for _, e in ipairs(list) do e.yellow, e.revenue = e.skill, e.deValue end
  elseif ResellMode() then
    list, otherFaction, lacking = ns.VendorRecipes(state.search)
    for _, e in ipairs(list) do -- under the columns' keys, to show and sort
      local v, more = e.vendor, 0
      for _, other in ipairs(e.vendors) do if other ~= v and other.usable ~= false then more = more + 1 end end
      e.gives = (v and v.name or "?") .. (more > 0 and " " .. MUTED .. "+" .. more .. "|r" or "")
      e.enchanting = v and ns.VendorPlace(v, true) or "?"
      e.revenue, e.perHour, e.seconds = e.today, e.usual, ns.Trip(e.stop) or nil
      e.listed, e.pace = ns.Listed(e.itemID), ns.Pace(e.itemID)
    end
  elseif CooldownsTab() then
    -- One craft of each recipe with a cooldown that makes an item, the set to make together marked (ns.CooldownSet),
    -- the others known muted: beaten by the set's recipe of their group, or making no profit. The status bar counts
    -- and adds up the marked rows listed (the Filter, Profession or search may leave some of the set out).
    local profession = Profession() or nil
    if profession == "main" then profession = ns.MainProfessions(filter[1] == "characters") end
    local beaten = {} -- group -> the set's recipe of it
    list, makeCount, makeTotal = {}, 0, 0
    makeSet = ns.CooldownSet(SellFor())
    for id in pairs(makeSet) do
      if ns.Recipes[id].cg then beaten[ns.Recipes[id].cg] = id end
    end
    for _, e in ipairs(ns.Rank(filter[1], profession, state.search, SellFor(), 1)) do
      e.cooldown = ns.Cooldown(e.key)
      if e.cooldown and e.recipe.m then -- (Basic Campfire makes nothing to sell)
        local group = e.recipe.cg
        e.perDay = ns.CooldownPerDay(e.key, e.profit)
        e.make = makeSet[e.key] and true or nil
        if e.make then makeCount, makeTotal = makeCount + 1, makeTotal + makeSet[e.key] end
        e.muted = not e.make and ns.IsKnown(e.key) or nil
        e.loss = e.muted and (e.profit == nil and "price" or e.profit <= 0 and "loss") or nil
        e.beatenBy = e.muted and not e.loss and group and beaten[group] or nil
        table.insert(list, e)
      end
    end
  else
    local profession = Profession() or nil
    if profession == "main" then profession = ns.MainProfessions(filter[1] == "characters") end
    list = ns.Rank(filter[1], profession, state.search, SellFor(), BatchSpec())
    for _, e in ipairs(list) do e.yellow = e.recipe.y end
    -- Profitable only: recipes with a batch (one the listed materials can make) that makes a profit. Skill-ups
    -- only: orange, yellow or green for whoever crafts it (you, or the character named in Skill). Confident only:
    -- a Confidence of CONFIDENT or more. One result only (Disenchant view): no luck in what it disenchants into.
    local sure = state.deSure and state.tab == "disenchant"
    if state.profitable or state.skillUps or state.confident or sure then
      local shown = {}
      hidden = 0
      for _, e in ipairs(list) do
        if (not state.profitable or e.crafts and e.profit and e.profit > 0)
          and (not state.skillUps or SKILL_UP[e.color])
          and (not state.confident or (e.confidence or 0) >= CONFIDENT)
          and (not sure or e.recipe.m and ns.DisenchantSure(e.recipe.m[1])) then
          table.insert(shown, e)
        else
          hidden = hidden + 1
        end
      end
      list = shown
    end
  end
  Measure(list)
  Draw.worked = { list = list, tooHigh = tooHigh, hidden = hidden, ledger = ledger, otherFaction = otherFaction,
    lacking = lacking, makeSet = makeSet, makeTotal = makeTotal, makeCount = makeCount, advised = advised, jobs = jobs }
end

function Draw.List()
  local filter, deMode, items = FILTERS[state.filter], DisenchantMode(), ItemList()
  local w = Draw.worked
  local list, tooHigh, hidden, ledger, otherFaction, lacking, makeSet, makeTotal, makeCount, advised = w.list, w.tooHigh,
    w.hidden, w.ledger, w.otherFaction, w.lacking, w.makeSet, w.makeTotal, w.makeCount, w.advised
  -- Batch columns sort by what they show.
  local sortKey = state.sortKey
  for _, col in ipairs(COLUMNS) do
    if col.batch then
      for _, e in ipairs(list) do e["t_" .. col[1]] = Total(e, e[col[1]], col[1]) end
      if col[1] == sortKey then sortKey = "t_" .. sortKey end
    end
  end
  -- A column of the view's own that sorts by something else than its key's field (FLOW_COLUMNS' sort).
  local own = TabColumns() and TabColumns()[state.sortKey]
  if own and own.sort then
    for _, e in ipairs(list) do e.s_sort = own.sort(e) end
    sortKey = "s_sort"
  end
  if not FlowJobs() then ns.SortRows(list, sortKey, state.ascending) end
  if CooldownsTab() then list = CooldownSections(list, makeSet) end
  if AdviceTab() then list = AdviceSections(list, advised) end
  state.list = list
  if ResellMode() or AdviceTab() then
    local stops = {}
    for _, e in ipairs(list) do table.insert(stops, e.stop) end
    ns.ReadTrips(advised and advised.stops or stops, function() if window:IsShown() then Update("again") end end)
  end
  Layout(ColumnWidths())
  if FlowTab() and state.selected then -- taken out, written off to nothing, or not in this period or Show
    local found = false
    for _, e in ipairs(list) do found = found or e.key == state.selected end
    if not found then state.selected = nil end
  end

  FitScroll()

  local priced = 0
  for _, e in ipairs(list) do if e.profit then priced = priced + 1 end end
  local craftLabel = ""
  if ns.CraftMode() ~= ns.CraftSetting() then -- Best gold/h, counted as Cheapest with Gold to earn
    craftLabel = string.format(L[" Craft materials: cheapest, for %s (best gold/h in Settings, Prices)."],
      state.batchMode == "best" and L["Best batch"] or L["Gold to earn"])
  end
  -- The step a new player is missing, when the list has nothing to show for lack of it, not for its filters.
  local todo = #list == 0 and (hidden or 0) == 0 and filter[1] ~= "all" and filter[1] ~= "favorites"
    and state.search == "" and ProfessionHint() or priced == 0 and ScanHint()
  -- Disenchant from the AH (SeenToday in Core.lua)
  local fromScan = string.format(L["seen by %s today"], Market.name)
  if FlowJobs() then
    for _, button in ipairs({ window.jobsList, window.jobsCopy }) do
      Kit.SetState(button, w.jobs.buys > 0 and "normal" or "disabled")
    end
    window.status:SetText(ns.JobsStatus(w.jobs))
  elseif FlowTab() then
    -- The stock today, the period's totals (net: profit less deposits lost, write-offs and crafts that make no
    -- item), since when.
    local text = state.ledgerReading and string.format(L["Reading what %s logged..."], LedgerName())
      or L["Recording starts at your next login."]
    if ledger and FlowOut() then
      text = string.format(L["%d items you bought or sold that the flow leaves out, or that you took out. " ..
        "Right-click one to put it in."], #list)
    elseif ledger then
      local gone = ledger.profit - ledger.net
      text = string.format(L["In stock: %s at cost, worth %s today after the cut."], Money(ledger.held),
        Money(ledger.heldValue)) .. " " .. string.format(L["%s: sold for %s, profit %s, net %s."],
        Label(FLOW_PERIODS, state.flowDays), Money(ledger.got), Signed(ledger.profit), Signed(ledger.net)) .. " "
        .. (gone > 0 and string.format(L["%s went on deposits lost, write-offs and crafts that make no item."],
          Money(gone)) .. " " or "")
        .. string.format(L["Recording since %s."], date(ns.DAY_FORMAT, ledger.since))
    end
    if ledger and not ledger.source then
      text = text .. " " .. Kit.Hex(Kit.C_EMPTY) .. string.format(L["Purchases and sales come from %s, which isn't " ..
        "loaded."], LedgerName()) .. "|r"
    end
    window.status:SetText(text)
  elseif deMode then
    window.status:SetText(string.format(L["%d items worth more disenchanted than their auction price, %s%s.%s"],
      #list, fromScan,
      tooHigh > 0 and string.format(L[" (%d more need more Enchanting skill)"], tooHigh) or "",
      ns.Uses("crafting") and string.format(L[" Gives: green, your %s Enchanting route still needs it."],
        ns.ProviderName("crafting")) or ""))
  elseif ResellMode() then
    window.status:SetText(priced == 0 and ScanHint() and Kit.Hex(Kit.C_GOLD) .. ScanHint() .. "|r"
      or string.format(L["%d recipes that make %s or more each, bought from a vendor and sold at the auction house.%s"],
        #list, ListMoney(ns.MinResale()), (otherFaction > 0
        and string.format(L[" (%d more only from the other faction's vendors)"], otherFaction) or "")
        .. (lacking > 0 and string.format(L[" (%d more want a reputation this character lacks)"], lacking) or "")))
  elseif AdviceTab() then
    window.status:SetText(state.adviceHidden and L["Everything you hid, whatever your filters."]
      or todo and Kit.Hex(Kit.C_GOLD) .. todo .. "|r" or (advised.count == 0
      and (state.adviceGoal == "safe" and L["Nothing is safe enough now: sales data has to say it sells. Try Goal: " ..
        "balanced."] or L["Nothing pays now with these choices."])
      or advised.count == advised.doubtful and L["Nothing solid to do now"] .. "."
      or advised.plan.count > 1 and string.format(L["The plan: %d things your gold pays for together, about %s on " ..
        "average in %s of crafting."], advised.plan.count, ns.FormatMoney(math.floor(advised.plan.expected + 0.5)),
        ns.TripText(advised.plan.seconds))
      or string.format(L["%d ways to make gold now, the best on top."], advised.count - advised.doubtful))
      .. (advised.jobs > 0 and " " .. string.format(L["%d left out: your open jobs have them."], advised.jobs) or "")
      .. (advised.kept > 0 and " " .. string.format(L["%s set aside for what those have to buy."],
        ListMoney(advised.kept)) or "")
      .. (advised.doubtful > 0 and " " .. string.format(L["%d doubtful, at the end."], advised.doubtful) or "")
      .. (advised.guesses > 0 and " " .. string.format(L["%d are guesses (?): no sales data for them."],
        advised.guesses) or "")
      .. (advised.waiting > 0 and " " .. string.format(L["%d left out: their cooldown isn't ready."], advised.waiting)
        or "") .. (advised.limited > 0 and " " .. string.format(L["%d left out by the limits in Filters."],
        advised.limited) or "") .. (advised.hidden > 0 and " " .. string.format(L["%d hidden by you."],
        advised.hidden) or ""))
  elseif CooldownsTab() then
    local sections = 0 -- (header rows, CooldownSections)
    for _, e in ipairs(list) do if e.header then sections = sections + 1 end end
    window.status:SetText(#list == 0 and (todo and Kit.Hex(Kit.C_GOLD) .. todo .. "|r" or L["No recipe with a " ..
      "cooldown under this Filter and Profession: transmutes, Mooncloth and a few others have one. Known + available " ..
      "or All recipes also list the ones you could learn."])
      or priced == 0 and ScanHint() and Kit.Hex(Kit.C_GOLD) .. ScanHint() .. "|r"
      or string.format(L["%d recipes with a cooldown, one craft each, by profit a day of cooldown."], #list - sections)
      .. (makeCount > 0 and " " .. string.format(L["Making the %d in gold, each time its cooldown allows: %s a " ..
        "day."], makeCount, ns.FormatMoney(math.floor(makeTotal + 0.5))) or ""))
  elseif #list == 0 and filter[1] == "favorites" then
    window.status:SetText(L["No favorites yet: point at a recipe and click the star on its left."])
  elseif todo then
    window.status:SetText(Kit.Hex(Kit.C_GOLD) .. todo .. "|r")
  elseif state.batchMode == "best" then
    local without = 0
    for _, e in ipairs(list) do if not e.crafts then without = without + 1 end end
    window.status:SetText(string.format(L["%d recipes, %d with a profitable batch: each at the size that makes the " ..
      "most, from the auctions seen of its materials%s. %s: none (select it for why).%s"], #list,
      #list - without, hidden and string.format(L[" (%d more hidden by the filters)"], hidden) or "", NoBatchMark(),
      craftLabel))
  elseif state.batchMode ~= "crafts" then
    local without = 0
    for _, e in ipairs(list) do if not e.crafts then without = without + 1 end end
    window.status:SetText(string.format(state.batchMode == "spend" and L["%d recipes, %d with a batch for %s%s. " ..
      "%s: it takes more crafts; %s: it can't (select it for why).%s"]
      or L["%d recipes, %d with a batch making %s%s. %s: it takes more crafts; %s: it can't (select it for why).%s"],
      #list, #list - without, ns.FormatMoney(math.floor(state.amount * 10000 + 0.5)),
      hidden and string.format(L[" (%d more hidden by the filters)"], hidden) or "", NoBatchMark(true), NoBatchMark(),
      craftLabel))
  else
    local without, once = 0, 0
    for _, e in ipairs(list) do
      if e.cooldownCut then once = once + 1 elseif not e.crafts then without = without + 1 end
    end
    window.status:SetText(string.format(L["%d recipes, %d fully priced%s%s.%s"], #list, priced, (without > 0
      and string.format(L[", %d without the materials listed for %d crafts"], without, state.crafts) or "")
      .. (once > 0 and string.format(L[", %d with a cooldown (one craft at a time)"], once) or ""),
      hidden and string.format(L[" (%d more hidden by the filters)"], hidden) or "", craftLabel))
  end
  -- Other characters are saved when they log in (their own saved variables can't be read from here), so say
  -- which ones TiboCraftProfit has.
  if filter[1] == "characters" and not items then
    local names = {}
    for name in pairs(ns.OtherCharacters()) do table.insert(names, name:match("^(%S+)") or name) end
    table.sort(names)
    window.status:SetText(#names > 0 and string.format(L["Other characters: %s (log in on one to add it). %s"],
      table.concat(names, ", "), window.status:GetText())
      or string.format(L["No other characters yet (log in on one to add it). %s"], window.status:GetText()))
  end
  ShowDetail(state.selected) -- with none selected too: its first steps go as they're done
end

-- Adds a recipe to the favorites or takes it out: only their own filter lists others then.
function ns.StarRecipe(spellID) -- (CreateWindow is at Lua's 60 upvalues)
  ns.ToggleFavorite(spellID)
  Update(FILTERS[state.filter][1] ~= "favorites" and "drawn" or nil)
end

-- After a control's choice changed (CONTROLS): redraw the window, or just save it.
local function Apply()
  if not window then SaveState() return end
  window.crafts:SetText(BatchText())
  Update()
end
-- Sets a control's choice from outside the window: the settings panel's rows (Options.lua), tools/ui_smoke.lua.
function ns.ControlSet(key, value) EnsureState() CONTROL[key].set(value) Apply() end

-- View, in the header left of Settings: what the window lists (VIEWS, those offered), the one shown in gold (Update).
-- "Vista: Desencantar de la subasta" needs 198 of its text's room (tools/render.sh), the width less 32: a few to spare.
-- Out of CreateWindow, which is at Lua's 60 upvalues.
local function ViewDropdown(f)
  return ns.CreateDropdown(f, 240, function()
    local offered = {}
    for _, view in ipairs(VIEWS) do if ViewOffered(view[1]) then offered[#offered + 1] = view end end
    return offered
  end, ViewKey, SelectView)
end

local function CreateWindow()
  EnsureState()
  -- Opens a little left of the middle, for the settings panel's room (no further than keeps it whole on a screen 1366
  -- wide at full size; the kit moves it over for the panel when that needs more). Resizable with the kit's grip: the
  -- list follows its size (Resized).
  local f = ns.Window("TiboCraftProfitWindow", WIDTH, HEIGHT, "TiboCraftProfit", "HIGH", { "CENTER", "CENTER", -60, 0 },
    "tall", { minWidth = WIDTH, minHeight = MIN_HEIGHT, maxWidth = 4000, maxHeight = 4000, onResize = Resized })

  -- A control's tip, the kit's: its name and what it does.
  local function Tip(frame, title, text)
    frame.tipTitle, frame.tipText, frame.tipAnchor = title, text, "ANCHOR_TOP"
  end

  -- In the header, from the right: the close button and Settings (the panel docked beside the window, Options.lua).
  f.settings = Kit.FlatButton(f, 40, "", function() ns.ToggleOptions() end)
  Kit.SetLabel(f.settings, L["Settings"])
  f.settings:SetPoint("RIGHT", f.close, "LEFT", -6, 0)
  Tip(f.settings, L["Settings"], L["The view's filters, batches and prices, the selling pace, which columns and " ..
    "details the window shows, the other addons, the minimap button, the look of every Tibo window. Also /tcp config."])
  f.view = ViewDropdown(f)
  f.view:SetPoint("RIGHT", f.settings, "LEFT", -6, 0)
  Tip(f.view, L["View"], L["What the window lists. What to do: the best way to make gold now, of all the others " ..
    "price. Crafts: recipes by profit. Cooldowns: the recipes with a " ..
    "cooldown, by profit a day. Disenchant (crafted): the crafts, each disenchanted and its materials sold. " ..
    "Disenchant from the AH: gear on the auction house worth more disenchanted than it costs (for enchanters). " ..
    "Resell: recipes vendors sell that the auction house pays more for. Flow: your jobs, what is left to buy, " ..
    "make and sell of what you set out to, and what you sold and what it really cost."])
  Kit.TitleBefore(f.title, f.view)

  -- The control line, under the header, in every view. Update shows the view's controls and lays them out (LayLine), so
  -- they're given no place here.
  local bar = Kit.Card(f, 1, 1)
  bar:ClearAllPoints()
  bar:SetPoint("TOPLEFT", PAD, -(ns.BAND_HEIGHT + 9))
  bar:SetPoint("TOPRIGHT", -PAD, -(ns.BAND_HEIGHT + 9))
  bar:SetHeight(BAR_HEIGHT)
  f.bar = bar
  local search = Kit.EditBox(bar, 150, 24)
  search:SetTextInsets(6, 6, 0, 0)
  -- A typed key redraws once typing pauses: Update re-ranks every recipe. Text set by code redraws at once. The
  -- `typed` flag is the game's userInput; not tested in game (without it, every change redraws at once, as before).
  local typing = 0
  search:SetScript("OnTextChanged", function(self, typed)
    state.search, state.offset = self:GetText(), 0
    typing = typing + 1
    if not typed then Update() return end
    local mine = typing
    C_Timer.After(0.25, function() if mine == typing and f:IsShown() then Update("again") end end)
  end)
  -- A dim word in the empty box, in place of a label over it. After the box's own scripts are set.
  local hint = Kit.Text(search, "GameFontHighlightSmall", Kit.C_FAINT)
  hint:SetPoint("LEFT", 8, 0)
  hint:SetText(L["Search"])
  search:HookScript("OnTextChanged", function(self) hint:SetShown(self:GetText() == "" and not self:HasFocus()) end)
  search:HookScript("OnEditFocusGained", function() hint:Hide() end)
  search:HookScript("OnEditFocusLost", function(self) hint:SetShown(self:GetText() == "") end)
  f.search = search
  local function ControlDropdown(key, width)
    local c = CONTROL[key]
    local d = ns.CreateDropdown(bar, width, c.choices, c.get, function(value) c.set(value) Apply() end)
    if c.tip then Tip(d, c.label, type(c.tip) == "string" and c.tip or nil) end -- a function's: Update
    return d
  end
  f.filterDropdown = ControlDropdown("filter", 170) -- "Known by my characters"
  f.professionDropdown = ControlDropdown("profession", 140)
  f.sellDropdown = ControlDropdown("sell", 130) -- "Venta: vendedor"
  f.deSellDropdown = ControlDropdown("deSell", 130)
  f.adviceWhoDropdown = ControlDropdown("adviceWho", 165) -- "Todos mis personajes"
  f.adviceGoalDropdown = ControlDropdown("adviceGoal", 175) -- "Objetivo: más beneficio"
  f.adviceMaxDropdown = ControlDropdown("adviceMax", 130)
  Draw.HiddenButton(f)
  Draw.WatchButton(f)
  f.flowDaysDropdown = ControlDropdown("flowDays", 190) -- "Periodo: Últimos 30 días"
  f.flowShowDropdown = ControlDropdown("flowShow", 200) -- "Resultados: fuera del flujo"

  -- Column titles, each over its values' side; click to sort, click again to reverse. Update() writes them and their
  -- tips, Layout places them.
  f.headers = {}
  for _, col in ipairs(COLUMNS) do
    local header
    header = Kit.ColumnTitle(f, col[3], 18, function(_, button)
      if (header.text:GetText() or "") == "" or ns.JobsShown() then return end
      -- Right-click a money column's title to switch it between the whole batch and per craft, or Flow's Profit
      -- between all sold and each.
      if button == "RightButton" then
        local own = TabColumns() and TabColumns()[col[1]]
        if own and own.each then
          state.flowEach = not state.flowEach
        elseif not col.batch or ItemList() then
          return
        else
          state.perCraft[state.batchMode] = state.perCraft[state.batchMode] or {}
          state.perCraft[state.batchMode][col[1]] = not Each(col[1])
        end
        Update("figures")
        header:GetScript("OnEnter")(header) -- refresh the tooltip
        return
      end
      if state.sortKey == col[1] then
        state.ascending = not state.ascending
      else
        local figures = FlowTab() and not FlowOut() -- Flow's columns: the most first
        state.sortKey, state.ascending = col[1], col[1] == "name" or not figures and (col[1] == "yellow"
          or col[1] == "cost" or col[1] == "seconds" or col[1] == "stock")
      end
      Update("drawn")
    end)
    header.col, header.tipAnchor = col, "ANCHOR_TOP"
    header.text:ClearAllPoints()
    header.text:SetPoint("TOPLEFT")
    header.text:SetPoint("BOTTOMRIGHT", -6, 0) -- as its cells
    header.text:SetJustifyH(col[4])
    header.text:SetWordWrap(false)
    f.headers[col[1]] = header
  end

  -- Rows.
  -- In the titles' line, over the rows' ticks: all of them at once (DrawRoute draws it).
  f.tickAll = CreateFrame("Button", nil, f)
  f.tickAll:SetSize(14, 14)
  f.tickAll:SetPoint("TOPLEFT", PAD, -LIST_TOP - 2)
  local tick = f.tickAll:CreateTexture(nil, "ARTWORK")
  tick:SetAllPoints()
  tick:SetTexture("Interface\\RaidFrame\\ReadyCheck-Ready")
  f.tickAll:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText(AllTicked() and L["Untick all"] or L["Tick all"])
    GameTooltip:AddLine(L["Every recipe listed, for the route. Right-click one to change only that one."], 1, 1, 1,
      true)
    GameTooltip:Show()
  end)
  f.tickAll:SetScript("OnLeave", function() GameTooltip:Hide() end)
  f.tickAll:SetScript("OnClick", function(self)
    TickAll()
    self:GetScript("OnEnter")(self) -- refresh the tooltip
  end)
  -- Row `i` of the list, made as the window's height first needs it (FitList).
  function f.MakeRow(i)
    local row = Kit.ListRow(f, LIST_WIDTH, ROW_HEIGHT) -- (FitList gives it the list's width)
    row:SetPoint("TOPLEFT", PAD, -LIST_TOP - 18 - (i - 1) * ROW_HEIGHT)
    row.cells = {}
    for _, col in ipairs(COLUMNS) do
      local cell = Kit.Text(row)
      cell:SetHeight(ROW_HEIGHT) -- Layout sets its width and place
      cell:SetPoint("LEFT")
      cell:SetJustifyH(col[4])
      cell:SetWordWrap(false)
      row.cells[col[1]] = cell
    end
    row.icon = row:CreateTexture(nil, "ARTWORK")
    row.icon:SetSize(ICON, ICON)
    row.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92) -- without the icon's own border
    row.icon:SetPoint("RIGHT", row.cells.name, "LEFT", -4, 0)
    -- A section header's (SetRow): the header bar's colour behind it, its title from the row's start (Layout).
    row.band = row:CreateTexture(nil, "BACKGROUND")
    row.band:SetAllPoints()
    row.band:SetColorTexture(Kit.C_HEADER[1], Kit.C_HEADER[2], Kit.C_HEADER[3], 1)
    row.band:Hide()
    row.title = Kit.Text(row)
    row.title:SetHeight(ROW_HEIGHT)
    row.title:SetPoint("LEFT", 6, 0)
    row.title:SetJustifyH("LEFT")
    row.title:SetWordWrap(false)
    row.title:Hide()
    -- Click the star to add or remove a favorite.
    local star = CreateFrame("Button", nil, row)
    star:SetSize(14, 14)
    star:SetPoint("CENTER", row.cells.favorite)
    local icon = star:CreateTexture(nil, "ARTWORK")
    icon:SetAllPoints()
    star.icon = icon
    star:SetScript("OnClick", function(self)
      if not row.e then return end
      Draw.ClickStar(row.e)
      self:GetScript("OnEnter")(self) -- refresh the tooltip
    end)
    -- After a click the row may show another recipe, or none (unfavorited under Favorites).
    star:SetScript("OnEnter", function(self)
      UpdateStar(row)
      local text = self:IsVisible() and row.e and Draw.StarTip(row.e)
      if not text then GameTooltip:Hide() return end
      GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
      GameTooltip:SetText(text)
      GameTooltip:Show()
    end)
    star:SetScript("OnLeave", function()
      GameTooltip:Hide()
      UpdateStar(row)
    end)
    star:Hide()
    row.star = star
    -- On a recipe, how its Stock comes out. In Flow, the item's tooltip, and what a right-click does to it. A recipe
    -- with a cooldown: how long, whether
    -- other recipes share it (Data/Recipes.lua's cg) and whether it's ready; then those its materials take.
    row:SetScript("OnEnter", function(self)
      UpdateStar(self)
      local e = self.e
      if e and e.header then return end
      if e and e.path and #e.path > 1 then -- (What to do's: who does what)
        ns.AdviceTip(self, e)
        self.cooldownTip = true
        return
      end
      local recipe = RecipeTab() and e and not e.itemID
      local cooldown = recipe and ns.Cooldown(e.key)
      if cooldown or recipe and (e.cooldowns or e.waitingFor) then
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(cooldown and string.format(L["Cooldown: %s"], ns.CooldownText(cooldown))
          or L["Needs a cooldown"])
        local by = e.casters or {}
        local ready = cooldown and ns.CooldownStateText(e.key, by[e.key])
        if ready then GameTooltip:AddLine(ready, 1, 1, 1, true) end
        for _, id in ipairs(e.cooldowns or {}) do GameTooltip:AddLine(ns.CooldownUse(id, by[id]), 1, 1, 1, true) end
        for _, id in ipairs(e.waitingFor or {}) do GameTooltip:AddLine(ns.CooldownUse(id), 1, 1, 1, true) end
        if e.waitingFor then GameTooltip:AddLine(L["Its figures don't count on it until it's ready."], 1, 1, 1, true) end
        local group, others = ns.Recipes[e.key].cg, -1
        for _, r in pairs(group and ns.Recipes or {}) do if r.cg == group then others = others + 1 end end
        if others > 0 then
          local c = Kit.C_MUTED
          GameTooltip:AddLine(string.format(L["Shared with %d other recipes: making any of them starts it for all."],
            others), c[1], c[2], c[3], true)
        end
        -- On Cooldowns, why it's marked or muted (Update's e.make, e.loss, e.beatenBy).
        local why, c = nil, Kit.C_MUTED
        if CooldownsTab() and e.make then
          why, c = L["In gold: make it each time its cooldown allows, alongside the others in gold."], Kit.C_GOLD
        elseif CooldownsTab() and e.loss == "loss" then
          why = L["Grey: not worth its cooldown, it makes no profit at today's prices."]
        elseif CooldownsTab() and e.loss then
          why = L["Grey: no price yet for it or its materials, so nothing says it pays."]
        elseif CooldownsTab() and e.beatenBy then
          why = string.format(L["Grey: %s pays more for the same cooldown."], ns.Recipes[e.beatenBy].n)
        end
        if why then GameTooltip:AddLine(why, c[1], c[2], c[3], true) end
        if e.pace then ns.StockTip(e) end
        GameTooltip:Show()
        self.cooldownTip = true
        return
      end
      if recipe and e.pace then
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        ns.StockTip(e, true)
        GameTooltip:Show()
        self.cooldownTip = true
        return
      end
      if not (not RecipeTab() and self.e and self.e.itemID) then return end
      GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
      GameTooltip:SetHyperlink("item:" .. self.e.itemID)
      if FlowTab() and not self.e.task then
        local c = Kit.C_MUTED -- a note
        GameTooltip:AddLine(self.e.untracked and L["Right-click: put in the flow"]
          or L["Right-click: take out of the flow"], c[1], c[2], c[3])
      end
      if self.e.pace then ns.StockTip(self.e) end
      GameTooltip:Show()
    end)
    row:SetScript("OnLeave", function(self)
      UpdateStar(self)
      if not RecipeTab() or self.cooldownTip then GameTooltip:Hide() end
      self.cooldownTip = nil
    end)
    -- Click shows the breakdown, and opens the game's profession window at recipes you know, or
    -- searches the auction house (through the auction addon, when it's open) for an item: to disenchant, to resell, or
    -- one in the flow. Right-click adds or removes a favorite, or on Flow takes the item out of the flow or puts it
    -- in, at once: one after another without opening each.
    row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    row:SetScript("OnClick", function(self, button)
      if not self.e or self.e.header then return end
      if button == "RightButton" then
        if self.e.task then
          return
        elseif FlowTab() then
          ToggleFlowMark(self.e)
          GameTooltip:Hide()
          self:GetScript("OnEnter")(self) -- the row may show another item now
        elseif ResellMode() then
          ToggleRoute(self.e)
          Update("drawn")
        elseif not self.e.itemID and RecipeTab() and not AdviceTab() then
          ns.StarRecipe(self.e.spellID)
        end
        return
      end
      note, routeNote, Draw.added = nil, nil, nil
      state.selected = self.e.key
      Update("drawn")
      if not self.e then return end -- (gone from the list)
      if self.e.task then
        Draw.OpenTask(self.e)
      elseif self.e.itemID then
        Market.Search({ self.e.name })
      elseif self.e.known then
        local _, why = ns.OpenRecipe(self.e.spellID)
        if why then Say({ why }) end
      end
    end)
    -- The icon's own tooltip in every view; a click on it is the row's.
    row.iconButton = IconButton(row, row.icon)
    row.iconButton:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    row.iconButton:SetScript("OnClick", function(_, button) row:GetScript("OnClick")(row, button) end)
    rows[i] = row
  end

  -- Scrolling: mouse wheel over the list, or drag the bar.
  local scroll = Kit.ListScrollBar(f, ROWS * ROW_HEIGHT, function(value)
    if value ~= state.offset then state.offset = value DrawRows() end
  end)
  f.scroll = scroll
  FitList(f, f:GetWidth(), f:GetHeight()) -- the size the kit gave it: the base, or the player's
  f:EnableMouseWheel(true)
  f:SetScript("OnMouseWheel", function(_, delta)
    local low, high = scroll:GetMinMaxValues()
    scroll:SetValue(math.max(low, math.min(high, state.offset - delta * 3)))
  end)

  -- The details' card, right of the list: the selected row's icon and name (ShowDetail), its details (DrawDetails), and
  -- its buttons at the bottom. The details scroll when they're longer than their pane; the scroll bar sits in the 18px
  -- to the right of them, and hides when everything fits.
  local card = Kit.Card(f, 1, 1)
  card:ClearAllPoints()
  card:SetPoint("TOPLEFT", f, "TOPRIGHT", -(PAD + DETAIL_WIDTH), -LIST_TOP) -- DETAIL_WIDTH wide at any size
  card:SetPoint("BOTTOMRIGHT", -PAD, STATUS + 10)
  f.card = card
  f.detailIcon = card:CreateTexture(nil, "ARTWORK")
  f.detailIcon:SetSize(32, 32)
  f.detailIcon:SetTexCoord(0.08, 0.92, 0.08, 0.92) -- without the icon's own border
  f.detailIconButton = IconButton(card, f.detailIcon)
  f.detailTitle = Kit.Text(card, "GameFontHighlight")
  f.detailTitle:SetPoint("LEFT", f.detailIcon, "RIGHT", 8, 0)
  f.detailTitle:SetJustifyH("LEFT")
  local detailScroll = Kit.Scroll(card, 60)
  detailScroll:SetPoint("TOPLEFT", card, "TOPLEFT", 8, -8)
  detailScroll:SetPoint("BOTTOMRIGHT", card, "BOTTOMRIGHT", -18, 34)
  local detailChild = detailScroll.content
  detailChild:SetWidth(DETAIL_WIDTH - 8 - 18) -- the card, less its margin and its scroll bar's room
  f.detailTitle:SetWidth(detailChild:GetWidth() - 40) -- the text's width, less the icon
  f.detailChild = detailChild
  local function Prose(width, inset) -- wrapped text, `width` wide
    local text = Kit.Text(detailChild)
    text:SetPoint("TOPLEFT", inset or 0, 0)
    text:SetWidth(width)
    text:SetJustifyH("LEFT")
    text:SetJustifyV("TOP")
    text:SetSpacing(2)
    return text
  end
  -- The verdict's band (DrawDetails paints it in its tone): a flat tint, a bar at its left, its words and score on
  -- one line, its reason under them.
  f.verdict = { band = detailChild:CreateTexture(nil, "BACKGROUND"), bar = detailChild:CreateTexture(nil, "BORDER"),
    text = Kit.Text(detailChild, "GameFontNormal"), score = Kit.Text(detailChild, "GameFontNormal"),
    reason = Prose(detailChild:GetWidth() - 20, 10) }
  f.verdict.score:SetJustifyH("RIGHT")
  f.detailAlerts = Prose(detailChild:GetWidth()) -- what changes the decision, under the verdict
  f.detailPools = { tiles = {}, titles = {}, rows = {} } -- made as a row's details need more (DrawDetails)
  local detail = Prose(detailChild:GetWidth()) -- the details' text: their More detail, or a route's lines
  f.detail, f.detailScroll = detail, detailScroll

  local favorite = Kit.FlatButton(card, 90, L["Favorite"], function()
    ns.StarRecipe(state.selected)
  end)
  favorite:SetHeight(22)
  favorite:SetPoint("BOTTOMRIGHT", card, "BOTTOMRIGHT", -8, 6)
  f.favorite = favorite

  -- Shopping list for this many crafts, with crafted materials broken down (ns.CreateShoppingList).
  local crafts
  local shopping = Kit.FlatButton(card, 130, L["Shopping list"], function()
    crafts:ClearFocus()
    crafts:Commit()
    local count = SelectedCrafts()
    if not count then return end
    -- Prices may have changed since the details were drawn (TiboCraftProfit hears of some changes late, or not at
    -- all, like the sales addon's), and buying or making a material can be a close call: redraw them from the
    -- same prices as the list, so they show what it buys.
    ShowDetail(state.selected)
    local advice = AdviceRow(state.selected)
    local ok, said = pcall(ns.AsShown, advice, ns.CreateShoppingList, state.selected, count,
      state.tab == "disenchant" or advice and advice.kind == "disenchant" or false)
    Say(ok and said or { string.format(L["Couldn't create the shopping list: %s"], tostring(said)) })
  end, "primary")
  shopping:SetHeight(22)
  shopping:SetPoint("BOTTOMLEFT", card, "BOTTOMLEFT", 8, 6)
  shopping:SetPoint("RIGHT", favorite, "LEFT", -6, 0)
  -- The batch, on the control line since it sets the whole list (batch columns, Gold/h, Time): a number of
  -- crafts, or gold to spend or earn (BATCH_MODES). A new number changes every row, so it redraws the list
  -- (SetBatchText).
  f.batchDropdown = ControlDropdown("batch", 130)
  crafts = Kit.ValueBox(bar, 50, BatchText, function(text)
    if SetBatchText(text) then Update() end
  end)
  crafts:SetMaxLetters(6)
  Tip(shopping, L["Shopping list"], string.format(L["Create a shopping list in %s with the materials for this " ..
    "recipe's batch. Materials you can make are replaced by what they're made from when making that many costs " ..
    "less than buying them. It also searches the crafted item and, in Disenchant (crafted), what it disenchants " ..
    "into, to refresh their prices."], ns.ProviderName("auctionhouse")))
  Tip(crafts, L["Batch"], L["Crafts: the same number of crafts for every recipe. Gold to spend: as many crafts of " ..
    "each recipe as its materials fit in this much gold. Gold to earn: the fewest crafts of each recipe that make " ..
    "this much profit. Materials cost what buying that many would. Profit, Cost, Sells for and Disenchant " ..
    "are for the whole batch or per craft, as their titles say (right-click a title to switch), Time is how " ..
    "long the batch takes and Gold/h its profit per hour; the shopping list buys for it."])
  f.shopping, f.crafts = shopping, crafts

  -- The Flow view's buttons on the details (DrawFlowButtons places and labels them): its bottom line takes the item out
  -- of the flow or puts it in, and starts a write-off, which then asks how many on two lines; the line above offers
  -- to undo the last one. Each action says what it did in the details (FlowDone) and redraws the list.
  local function SelectedRow()
    for _, e in ipairs(state.list or {}) do if e.key == state.selected then return e end end
  end
  f.pin = Kit.FlatButton(card, 140, L["Show on the map"], function() -- the Resell view's
    local said = ns.PinVendor(tonumber(state.selected:match("^item:(%d+)"))) -- (a search may have taken its row away)
    if said then
      routeNote = nil
      Say({ said })
    end
  end)
  f.pin:SetHeight(22)
  f.pin:SetPoint("BOTTOMLEFT", card, "BOTTOMLEFT", 8, 6)
  f.pin:SetPoint("RIGHT", card, "CENTER", -3, 0)
  f.pin.tipTitle = L["Show on the map"]
  f.route = Kit.FlatButton(card, 140, "", function()
    ns.StartVendorRoute(RouteRows(), function(lines)
      routeNote, window.detailKey = table.concat(lines, "\n"), nil -- scrolled to its top
      Update("drawn")
    end)
    DrawRoute()
  end)
  f.route:SetHeight(22)
  f.route:SetPoint("BOTTOMRIGHT", card, "BOTTOMRIGHT", -8, 6)
  f.route:SetPoint("LEFT", card, "CENTER", 3, 0)
  Tip(f.route, L["Route"], string.format(L["Guides you with %s, in place of any journey under " ..
    "way, through the vendors of the recipes with a tick, in the quickest order; with none, to the selected one's. " ..
    "Right-click a recipe to tick it or not. Up to %d vendors. If it walks where you have a flight, open a flight " ..
    "master's map once on that continent."], ns.ProviderName("travel"), ns.MAX_STOPS))
  f.flowMark = Kit.FlatButton(card, 140, "", function() ToggleFlowMark(SelectedRow()) end)
  f.flowMark:SetHeight(22)
  f.flowWriteOff = Kit.FlatButton(card, 140, L["Write off..."], function()
    local e = SelectedRow()
    local most = e and not e.untracked and ItemStock(e.itemID) or 0
    if most < 1 then return end
    writeOff = { itemID = e.itemID, name = e.name, count = most, most = most }
    ShowDetail(state.selected)
    f.flowCount:SetText(tostring(most)) -- once: redraws while asking keep what's typed
  end)
  f.flowWriteOff:SetHeight(22)
  f.flowWriteOff:SetPoint("BOTTOMLEFT", card, "BOTTOMLEFT", 8, 6)
  f.flowWriteOff:SetPoint("RIGHT", card, "CENTER", -3, 0)
  f.flowWriteOff.tipTitle = L["Write off"]
  f.flowUndo = Kit.FlatButton(card, 140, "", function()
    local e = SelectedRow()
    if e and ns.FlowUndoWriteOff(e.itemID) then
      FlowDone(string.format(L["The last write-off of %s is undone: it counts as stock again."], e.name))
    end
  end)
  f.flowUndo:SetHeight(22)
  f.flowUndo:SetPoint("BOTTOMLEFT", card, "BOTTOMLEFT", 8, 34)
  f.flowUndo:SetPoint("BOTTOMRIGHT", card, "BOTTOMRIGHT", -8, 34)
  Tip(f.flowUndo, L["Undo the last write-off"], L["Takes back the last write-off of this item, as if it had never " ..
    "been: what it took counts as stock again."])
  f.flowPrompt = Kit.Text(card, "GameFontHighlightSmall", Kit.C_TEXT)
  f.flowPrompt:SetPoint("BOTTOMLEFT", card, "BOTTOMLEFT", 8, 40)
  f.flowPrompt:SetWidth(DETAIL_WIDTH - 16)
  f.flowPrompt:SetJustifyH("LEFT")
  f.flowCount = Kit.ValueBox(card, 56, function() return writeOff and tostring(writeOff.count) or "" end,
    function(text)
      local n = tonumber(text)
      if writeOff and n then writeOff.count = math.max(1, math.min(writeOff.most, math.floor(n))) end
    end)
  f.flowCount:SetMaxLetters(6)
  f.flowCount:SetPoint("BOTTOMLEFT", card, "BOTTOMLEFT", 8, 5)
  Tip(f.flowCount, L["How many"], L["How many to write off, oldest first: at most what you have."])
  f.flowCancel = Kit.FlatButton(card, 80, "", function()
    writeOff = nil
    ShowDetail(state.selected)
  end)
  Kit.SetLabel(f.flowCancel, L["Cancel"], 80)
  f.flowCancel:SetHeight(22)
  f.flowCancel:SetPoint("BOTTOMRIGHT", card, "BOTTOMRIGHT", -8, 6)
  f.flowConfirm = Kit.FlatButton(card, 140, L["Write off"], function()
    f.flowCount:ClearFocus()
    f.flowCount:Commit()
    local ask = writeOff
    if ask and ns.FlowWriteOff(ask.itemID, ask.count) then
      FlowDone(string.format(L["Wrote off %d %s: their cost counts as lost. Its details, under Results: everything, " ..
        "can undo it."], ask.count, ask.name))
    end
  end, "danger")
  f.flowConfirm:SetHeight(22)
  f.flowConfirm:SetPoint("LEFT", f.flowCount, "RIGHT", 6, 0)
  f.flowConfirm:SetPoint("RIGHT", f.flowCancel, "LEFT", -6, 0)
  Tip(f.flowConfirm, L["Write off"], L["They stop counting as stock, and what they cost counts as lost, taken from " ..
    "the period's net in the status bar. Undo the last write-off takes it back."])

  Draw.JobButtons(f)

  -- Searches the listed recipes' auction materials for all their auctions (ns.ScanMaterials).
  local scanButton = Kit.FlatButton(bar, 130, L["Scan materials"], function()
    if ns.MaterialScanProgress() then return ns.StopMaterialScan() end
    local spellIDs = {}
    for _, e in ipairs(state.list or {}) do
      if e.spellID and not e.itemID then table.insert(spellIDs, e.spellID) end
    end
    ns.ScanMaterials(spellIDs)
  end)
  Tip(scanButton, L["Scan materials"], string.format(L["With the auction house open, search every auction " ..
    "material of the recipes in the list (and of the materials you can make) for all its auctions, so batches are " ..
    "priced from them. Faster than a full scan; searching in %s meanwhile skips a material."],
    ns.ProviderName("auctionhouse")))
  f.scanButton = scanButton

  -- Opens the settings panel on its Filters page, or closes it there (ns.PaintPanelButtons draws it).
  f.filters = Kit.MoreButton(bar, L["Filters"], function() ns.ToggleFilters() end)
  f.filters:SetPoint("RIGHT", -EDGE, 0)
  Tip(f.filters, L["Filters"])

  -- Sets the view's filters back to what they start as (ChangedFilters), the Filters page's too; Update shows it when
  -- one isn't.
  local reset = Kit.FlatButton(bar, 60, "", function()
    for _, c in ipairs(ChangedFilters()) do c.set(c.default) end
    Apply()
  end)
  Kit.SetLabel(reset, L["Reset"], 60)
  reset:SetPoint("RIGHT", f.filters, "LEFT", -GAP, 0)
  Tip(reset, L["Reset"], L["Set the view's filters back to how they start, the ones in Filters too. Sell, Batch and " ..
    "the search stay."])
  f.reset = reset

  f.measure = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall") -- for ColumnWidths
  f.measure:SetAlpha(0) -- invisible but laid out, so its width can be measured

  -- The shell's status bar, two lines tall: what the list holds is a sentence or two.
  f.status = f.statusLine

  f:HookScript("OnShow", function() Update("again") end) -- after the kit's fade in starts
  f:HookScript("OnHide", ns.StopWork)
  window = f
  ShowDetail(nil)
end

-- Shows the window, made on first use with its settings panel if that was left open, and returns it.
function ns.ShowWindow()
  local first = not window
  if first then
    CreateWindow()
    Kit.Tour(window, function() return ns.TourSteps(window) end) -- (CreateWindow is at Lua's 60 upvalues)
  end
  window:Show()
  if first and TiboCraftProfitDB.panelOpen then ns.OpenOptions() end
  return window
end

function ns.ToggleWindow()
  if window and window:IsShown() then window:Hide() else ns.ShowWindow() end
end

-- Prices, recordings and known recipes can change many times in a row (e.g. during a scan);
-- redraw at most once per half second.
local pending = false
function ns.Refresh()
  ns.ClearCraftsCache() -- prices or recordings changed
  if not (window and window:IsShown()) or pending then return end
  pending = true
  C_Timer.After(0.5, function()
    pending = false
    if ns.Working() then return ns.Refresh() end -- (it ends first: starting over each time, it never would)
    Update("again")
  end)
end

-- A window of selected text for the player to copy with Ctrl+C: the export string, /tcp debug. The kit's
-- (Kit.TextWindow), with the coin.
local textWindow
function ns.ShowText(titleText, helpText, text)
  textWindow = textWindow or Kit.TextWindow("TiboCraftProfitTextWindow", { icon = ns.ICON })
  textWindow:ShowText(text, titleText, helpText)
end

function ns.ShowExport()
  ns.ShowText(L["TiboCraftProfit: share your recordings"], L["Press Ctrl+C (Cmd+C on Mac) to copy, then post it as " ..
    "a comment on TiboCraftProfit's CurseForge page. It contains only trainer skill levels, merchant items and " ..
    "disenchant results you've seen."], ns.ExportString())
end

-- How long the game's Create All takes, at the bottom of the recipe's details in the Professions window: the crafts
-- the bags hold materials for times the recipe's cast time. It counts down while crafting, as the materials are used.
local createAllText
local function UpdateCreateAll()
  local page = ProfessionsFrame and ProfessionsFrame:IsShown() and ProfessionsFrame.CraftingPage
  local form = page and page.SchematicForm
  if not (form and form.GetRecipeInfo) then return end
  if not createAllText then
    createAllText = form:CreateFontString(nil, "OVERLAY", "GameFontNormal") -- the game's yellow
    createAllText:SetPoint("BOTTOMLEFT", form, "BOTTOMLEFT", 20, 40)
  end
  local info = form:GetRecipeInfo()
  local ok, count = pcall(C_TradeSkillUI.GetCraftableCount, info and info.recipeID)
  local cast = info and ns.CastSeconds(info.recipeID)
  if not (ok and type(count) == "number") or (issecretvalue and issecretvalue(count)) or count < 1 or not cast then
    createAllText:SetText("")
  else
    -- As the game's own labels: the name in its yellow (the font), the numbers in white.
    createAllText:SetText(string.format(count == 1 and L["Create All:  |cffffffff%d|r craft  ·  |cffffffff~%s|r"]
      or L["Create All:  |cffffffff%d|r crafts  ·  |cffffffff~%s|r"], count, TimeText({ seconds = cast * count })))
  end
end
local function UpdateCreateAllSoon() -- after the window has drawn the change; never breaking the window
  C_Timer.After(0, function() pcall(UpdateCreateAll) end)
end
if EventRegistry and C_TradeSkillUI and C_TradeSkillUI.GetCraftableCount then
  local owner = {}
  for _, event in ipairs({ "ProfessionsRecipeListMixin.Event.OnRecipeSelected", "Professions.CraftingDisplayRefresh" }) do
    pcall(EventRegistry.RegisterCallback, EventRegistry, event, UpdateCreateAllSoon, owner)
  end
  local events = CreateFrame("Frame")
  for _, event in ipairs({ "BAG_UPDATE_DELAYED", "TRADE_SKILL_LIST_UPDATE" }) do pcall(events.RegisterEvent, events, event) end
  events:SetScript("OnEvent", UpdateCreateAllSoon)
end
