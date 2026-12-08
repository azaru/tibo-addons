local addonName, ns = ...

-- Global names (frames, slash commands) are prefixed "TiboCraftProfit" (ProfitAPI keeps its old name, see Core.lua).
-- Avoid "Professions...": Blizzard's own profession window is the global ProfessionsFrame.

-- The TiboCraftProfit window (/tcp), drawn with TiboKit's window, header, cards and controls:
--   header       the tabs (Crafts, Disenchant, Upgrades, Flow), the search, Filters (folds the filter card away,
--                a dot on it while a filter isn't as it starts), Settings (Options.lua's panel)
--   filter card  the tab's filters (CONTROLS), every one always reachable: the daily ones on its first lines
--                (BAR_LINES), the rarely used ones on an advanced line (ADVANCED) opened by its button, and Reset;
--                a tab without filters has no card
--   list         sortable columns, LIST_WIDTH wide: the fitted columns take what they need, the name the rest
--   details      the selected row's card, right of the list, with its buttons
--   status bar   what the list holds, and what a new player still has to do
-- and the copyable text window (/tcp export, /tcp debug), the kit's.
local Kit, L = TiboKit, ns.L
local Market = ns.Adapters.Market -- the auction addon's shopping lists and search
local MUTED = string.format("|cff%02x%02x%02x", math.floor(Kit.C_MUTED[1] * 255 + 0.5),
  math.floor(Kit.C_MUTED[2] * 255 + 0.5), math.floor(Kit.C_MUTED[3] * 255 + 0.5)) -- the kit's grey, in text

local ROWS, ROW_HEIGHT = 18, 22
local ICON = ROW_HEIGHT - 4 -- a row's icon, left of its name
local PAD = 12 -- the window's margin
local LINE = 28 -- a line of the filter card
local STATUS = Kit.FOOTER_TALL -- the status bar: two lines of text
local LIST_WIDTH, DETAIL_WIDTH = 860, 270
local WIDTH = PAD + LIST_WIDTH + 12 + 12 + DETAIL_WIDTH + PAD -- the list, its scroll bar's room, the details
local BAR_WIDTH = WIDTH - 2 * PAD -- the filter card
local MIN_NAME = 120 -- the least the name column keeps, however wide the fitted columns get
-- How tall the filter card is with `lines` lines (0: no card), how far under the window's top the list then starts,
-- and how tall the window is.
local function CardHeight(lines) return lines > 0 and lines * LINE + 6 or 0 end
local function ListTop(lines) return ns.BAND_HEIGHT + 9 + (lines > 0 and CardHeight(lines) + 8 or 0) end
local function WindowHeight(lines) return ListTop(lines) + 18 + ROWS * ROW_HEIGHT + 10 + STATUS end
-- "disenchant" lists auction house gear to buy and disenchant instead of recipes; only offered
-- to enchanters.
local FILTERS = {
  { "favorites", L["Favorites"] }, { "known", L["Known only"] }, { "characters", L["Known by my characters"] },
  { "available", L["Known + available"] }, { "all", L["All recipes"] }, { "disenchant", L["Disenchant from AH"] },
}
local DEFAULT_FILTER = 2 -- Known only (saved by key, so the order can change)
-- Where crafted items are sold, for revenue and profit (see ns.Evaluate).
-- Safe needs the sales addon's sales and usual prices (ns.Evaluate), so it's listed only while TiboCraftProfit uses one
-- (ns.Uses("pace")).
-- The Disenchant tab sells by disenchanting instead (SellFor).
local SELL_TO = { { "auction", L["Sell: AH"] }, { "vendor", L["Sell: Vendor"] }, { "highest", L["Sell: Highest"] },
  { "safe", L["Sell: Safe"] } }
local function SellChoices()
  if ns.Uses("pace") then return SELL_TO end
  return { SELL_TO[1], SELL_TO[2], SELL_TO[3] }
end
-- The Disenchant tab's: the materials at their lowest auction, or as Sell: Safe counts them (needs the sales addon).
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
local TimeText -- defined below
local SkillText -- defined below
-- key, title, width, justify, title in "Disenchant from AH" ("" hides the column). fit: as wide as the widest
-- value in the list (width is the most it takes; 0: as wide as it needs); the "name" column takes what the others
-- leave of LIST_WIDTH;
-- text(e) is the cell's text. batch: money for the row's whole batch (Total), or per craft (right-click
-- the title, see Each); the title says which, and sorting follows what's shown (e["t_" .. key]).
-- tip: what the column is, in its title's tooltip on the Crafts and Disenchant tabs (text, or a function giving it).
local COLUMNS = {
  { "favorite", "", 20, "CENTER", "" }, -- the favorite star (row.star), not text
  -- how far to trust the batch's profit, 0 to 10 (ns.Confidence), in its color
  { "confidence", L["Conf"], 40, "CENTER", "", fit = true, text = function(e)
    return e.confidence and string.format("|cff%s%d|r", ns.ConfidenceColors[e.confidence + 1], e.confidence) or "" end,
    tip = L["Confidence, 0 to 10: how far to trust this profit. It weighs the chance the item sells against what " ..
      "you lose if it doesn't. Green (7 or more) is a safe bet, red a gamble. Select the recipe for why."] },
  -- days for what's listed of the item plus the batch to sell, from the sales addon (ns.Pace); "" without it
  { "stock", L["Stock"], 50, "RIGHT", "", fit = true, text = function(e) return StockText(e) end,
    tip = L["Days for what's listed of the item, plus your batch, to sell, from AHledger's sales. Green: fast. " ..
      "White: steady. Yellow: slow. Grey: barely sells. Red: its price is far above the usual, so that pace may not hold."] },
  -- each row's crafts, when spending or earning gold (the title is "" otherwise, and the column takes no room); its
  -- numbers are short, but its title is longer in Spanish
  { "crafts", L["Crafts"], 100, "RIGHT", "", fit = true, text = function(e) return CraftsText(e) end,
    tip = L["How many crafts this recipe's batch is, for what Batch is set to. A red - means no batch fits: select " ..
      "the recipe for why."] },
  { "profit", L["Profit"], 110, "RIGHT", L["Profit"], fit = true, batch = true,
    text = function(e) return Money(Total(e, e.profit, "profit"), true) end,
    tip = L["What you keep: what the crafted items sell for, less the auction house's cut and the materials."] },
  -- profit as a share of the cost (ns.Evaluate's margin): what each gold spent brings back
  { "margin", "%", 60, "RIGHT", "", fit = true, text = function(e) return MarginText(e) end,
    tip = L["Profit as a share of what the materials cost. 50%: each gold spent comes back as 1g 50s."] },
  -- gold per hour for a batch of state.crafts (ns.PerHour); "!" when the last scan listed too few materials
  { "perHour", L["Gold/h"], 110, "RIGHT", "", fit = true, text = function(e) return PerHourText(e) end,
    tip = L["Profit per hour of crafting: the batch's profit over the time it takes to craft. A red ! means your " ..
      "last scan listed fewer materials than the batch needs."] },
  -- how long the batch takes (ns.Batch's seconds)
  { "seconds", L["Time"], 60, "RIGHT", "", fit = true, text = function(e) return TimeText(e) end,
    tip = L["How long the batch takes to craft."] },
  { "name", L["Recipe"], 220, "LEFT", L["Item"],
    tip = L["The recipe, in the color of your chance of a skill point from it: orange (always), yellow, green " ..
      "(rarely) or grey (never). Click one for its details."] },
  -- what an item disenchants into (Disenchant from AH only), green what SkillUp Forever's Enchanting route still needs
  { "gives", "", 0, "LEFT", L["Gives"], fit = true, text = function(e) return e.gives or "" end },
  -- the Disenchant tab's: BoP or BoE, green when one of your characters can (ns.WhoDisenchants), after the Enchanting
  -- it needs when that's more than having it (never in Forever)
  { "enchanting", "", 0, "LEFT", "", fit = true, text = function(e)
    if not e.enchanting then return "" end
    return string.format("%s%s%s|r", Kit.Hex(e.deCan and Kit.C_BOUND or Kit.C_EMPTY),
      e.enchanting > 1 and e.enchanting .. " " or "", e.deBop and "BoP" or e.deBop == false and "BoE" or "?")
  end, tip = L["The Enchanting skill it takes to disenchant, when that's more than having it, then whether the " ..
    "item binds on pickup (BoP) or on equip (BoE): green when one of your characters can disenchant it. Select the " ..
    "recipe for who. On this tab Stock and Conf are for the main material it disenchants into."] },
  -- where to learn a recipe (SkillText), or an item's skill in Disenchant from AH; as wide as that takes, so the name
  -- keeps the rest in Spanish too
  { "yellow", L["Skill"], 110, "LEFT", L["Skill"], fit = true,
    text = function(e) return e.itemID and (e.skill or "?") or SkillText(e) end,
    tip = L["\"known\", or where to learn it and the skill that takes: trainer 40, pattern 15. A book: your skill is " ..
      "enough to learn it from its trainer (dim: not yet). A coin: its pattern was on the auction house in " ..
      "Auctionator's last full scan (dim: only seen before). With Known by my characters, who knows it."] },
  { "cost", L["Cost"], 110, "RIGHT", L["Buy for"], fit = true, batch = true,
    text = function(e) return Money(Total(e, e.cost, "cost")) end,
    tip = L["What the materials cost: auction materials from the cheapest auctions seen, vendor materials at the " ..
      "vendor's price."] },
  { "revenue", L["Sells for"], 130, "RIGHT", L["Disenchant"], fit = true, batch = true,
    text = function(e) return RevenueText(e) end,
    tip = function()
      return string.format(L["What the crafted items sell for, after the auction house's cut. Red v: a vendor pays " ..
        "more. Red ^: over %s%% above what it usually sells for (with AHledger). (vendor): counted as sold to a " ..
        "vendor. (DE): disenchanted, and its materials sold."], TiboCraftProfitDB.highPricePct or ns.DEFAULT_HIGH_PRICE)
    end },
}
-- The Crafts tab's columns the player can hide in Options (TiboCraftProfitDB.hideColumns), all but the recipe's name:
-- { key, label }.
local COLUMN_LABELS = { favorite = L["Favorite star"], confidence = L["Conf (how sure the profit is)"],
  margin = L["% (margin)"], seconds = L["Time"], gives = L["Gives (Disenchant from AH)"],
  enchanting = L["Enchanting (Disenchant tab)"], yellow = L["Skill"], cost = L["Cost"] }
ns.WindowColumns = {}
for _, c in ipairs(COLUMNS) do
  if c[1] ~= "name" then table.insert(ns.WindowColumns, { c[1], COLUMN_LABELS[c[1]] or c[2] }) end
end
function ns.ColumnShown(key) return not (TiboCraftProfitDB and TiboCraftProfitDB.hideColumns and TiboCraftProfitDB.hideColumns[key]) end
-- Tabs below the window; Upgrades only while Forever Leveling BiS is installed (ns.UpgradesAvailable).
-- Disenchant is Crafts with each craft disenchanted and its materials sold (Sell: Disenchant in ns.Evaluate), while
-- disenchanting is shown (Options).
-- Flow lists what you sold and what it really cost (ns.Flow).
local TABS = { { "crafts", L["Crafts"] }, { "disenchant", L["Disenchant"] }, { "upgrades", L["Upgrades"] },
  { "flow", L["Flow"] } }
-- The Upgrades tab's columns (ns.Upgrades): COLUMNS key -> { title, text(e) }, or the row's own field; the other
-- columns are empty there.
local UPGRADE_COLUMNS = {
  profit = { L["Gain"], function(e) return string.format("%s+%.1f|r", Kit.Hex(Kit.C_BOUND), e.profit) end },
  -- the gain as a share of what it replaces ("-" for an empty slot)
  margin = { "%", function(e) return e.margin and string.format("+%d%%", math.floor(e.margin + 0.5)) or "|cff808080-|r" end },
  perHour = { L["Per gold"], function(e) return e.perHour and string.format("%.2f", e.perHour) or "|cff808080-|r" end },
  seconds = { L["Slot"] },
  -- "(random)": its gain leaves out the random suffix
  name = { L["Item"], function(e)
    return e.random and string.format(L["%s |cffa0a0a0(random)|r"], e.name) or e.name end },
  gives = { L["For"] }, -- the character it's an upgrade for
  -- "AH", or who crafts it in their skill color, "(learn)" when they have to learn the recipe first
  yellow = { L["From"], function(e)
    if e.source == "auction" then return L["AH"] end
    local code = e.color and ns.ColorCodes[e.color]
    local name = e.crafter:match("^(%S+)") or e.crafter
    local text = e.known and name or string.format(L["%s (learn)"], name)
    return code and ("|c" .. code .. text .. "|r") or text
  end },
  cost = { L["Price"], function(e) return Money(e.cost) end }, -- the auction price, or what crafting it costs
}
-- The Flow tab's columns (ns.Flow's rows), the same way. "~": part of the cost is an estimate; "?": no cost known.
local FLOW_COLUMNS = {
  stock = { L["Left"], function(e) return e.stock > 0 and tostring(e.stock) or "" end }, -- not sold yet
  crafts = { L["Sold"], function(e) return e.sold > 0 and tostring(e.sold) or "" end },
  profit = { L["Profit"], function(e)
    if e.sold == 0 then return "" end
    return e.cost and (Money(e.profit, true) .. (e.est and " |cffa0a0a0~|r" or "")) or "|cff808080?|r"
  end },
  margin = { "%", function(e) return e.margin and string.format("%d%%", math.floor(e.margin * 100 + 0.5)) or "" end },
  name = { L["Item"] },
  gives = { L["From"] }, -- bought, crafted, or disenchanting what
  yellow = { L["Last sale"], function(e) return e.last and date(ns.DAY_FORMAT, e.last) or "" end },
  cost = { L["Cost"], function(e) return e.sold > 0 and e.cost and Money(e.cost) or "" end },
  revenue = { L["Sold for"], function(e) return e.sold > 0 and Money(e.got) or "" end },
}

local state = { filter = DEFAULT_FILTER, profession = nil, sellTo = "auction", deSellTo = "disenchant", search = "", sortKey = "profit", ascending = false,
  offset = 0, crafts = 1, batchMode = "crafts", amount = 5, perCraft = {}, -- amount: gold
  tab = "crafts", sorts = {}, -- sorts: each tab's { sortKey, ascending } while another tab is shown
  upChar = false, upSlot = false, upMaxGold = nil, -- Upgrades' filters: whose (false: all), a slot's name (false:
  -- all), the most to pay in gold,
  upBest = false, -- and the best in each slot: false (all), "gain" (the biggest) or "value" (the most per gold),
  upAvailable = false, -- recipes your characters can learn now too
  upCheapest = true, -- only the cheaper way for items you can buy or craft (ns.Upgrades' cheapest)
  upAnyArmor = false, -- and lighter armor than the wearer's class too
  profitable = false, -- Crafts: only recipes that make a profit with a batch
  skillUps = false, -- and only recipes that can still give a skill point to whoever crafts them
  confident = false, -- and only recipes whose Confidence is CONFIDENT or more
  deSure = false, -- Disenchant: only crafts that disenchant into one material (ns.DisenchantSure)
  filtersFolded = false, -- the filter card folded away (the header's Filters button)
  advancedOpen = false } -- its advanced line open (its Advanced button)
-- Kept per character in TiboCraftProfitCharDB.window, so the window opens as it was left; the filter by its key.
local SAVED = { "profession", "sellTo", "deSellTo", "sortKey", "ascending", "crafts", "batchMode", "amount", "perCraft",
  "tab", "sorts", "upChar", "upSlot", "upMaxGold", "upBest", "upAvailable", "upCheapest", "upAnyArmor", "profitable",
  "skillUps", "confident", "deSure", "filtersFolded", "advancedOpen" }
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
  if state.tab == "crafted" then state.tab = "upgrades" end -- Crafted upgrades joined Upgrades
  if state.upBest == true then state.upBest = "gain" end -- it was a checkbox
end
local rows, window, Update = {}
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

local function UpgradesTab() return state.tab == "upgrades" end
-- The tabs that list recipes: Crafts, and Disenchant, which sells them by disenchanting.
local function RecipeTab() return state.tab == "crafts" or state.tab == "disenchant" end
local function SellFor() return state.tab == "disenchant" and state.deSellTo or state.sellTo end
-- Whether a column is hidden in the list shown: only the Crafts tab's, in Options.
local function Hidden(col)
  return RecipeTab() and not ns.ColumnShown(col[1])
end
-- The column titles and texts of the tab shown, when it isn't Crafts (UPGRADE_COLUMNS, FLOW_COLUMNS).
local function FlowTab() return state.tab == "flow" end
local function TabColumns() return UpgradesTab() and UPGRADE_COLUMNS or FlowTab() and FLOW_COLUMNS or nil end
-- Upgrades' Best per slot choices (state.upBest; "all" for false).
local BEST_LABELS = { all = L["All upgrades"], gain = L["Best per slot: gain"], value = L["Best per slot: per gold"] }
-- What Upgrades lists (ns.Upgrades' opts).
local function UpgradeOptions()
  return { available = state.upAvailable, anyArmor = state.upAnyArmor, cheapest = state.upCheapest }
end
-- Skill colors that can still give a skill point (ns.Color).
local SKILL_UP = { orange = true, yellow = true, green = true }
local function DisenchantMode() return RecipeTab() and FILTERS[state.filter][1] == "disenchant" end
-- Whether the list is auction house items (one each) instead of recipes.
local function ItemList() return not RecipeTab() or DisenchantMode() end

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
-- craft (Each); items in Disenchant from AH are one each.
function Total(e, copper, key)
  if not copper or ItemList() or Each(key) then return copper end
  return e.crafts and copper * e.crafts
end

-- A column's title: "Profit x20" for 20 crafts, "Profit total" when each row has its own crafts,
-- "Profit each" per craft.
local function HeaderText(col)
  if Hidden(col) then return "" end
  local tab = TabColumns()
  if tab then return tab[col[1]] and tab[col[1]][1] or "" end
  if DisenchantMode() then return col[5] end
  if col[1] == "crafts" then return state.batchMode == "crafts" and "" or col[2] end
  if col[1] == "enchanting" then return state.tab == "disenchant" and L["Enchanting"] or "" end
  if col[1] == "stock" and not ns.Uses("pace") then return "" end
  if not col.batch then return col[2] end
  if state.batchMode == "crafts" and state.crafts == 1 then return col[2] end
  if Each(col[1]) then return string.format(L["%s each"], col[2]) end
  if state.batchMode == "crafts" then return string.format(L["%s x%d"], col[2], state.crafts) end
  return string.format(L["%s total"], col[2])
end

-- A column title's tip (the kit's, on hover): what the column is and how to sort by it; none where the list names
-- its columns its own way.
local function HeaderTip(header)
  local col, title = header.col, header.text:GetText() or ""
  local tip = type(col.tip) == "function" and col.tip() or col.tip
  if ItemList() or title == "" or not (tip or col.batch) then
    header.tipTitle, header.tipText = nil, nil
    return
  end
  header.tipTitle = title
  local sort = not col.batch and L["Click to sort."] or Each(col[1])
    and L["Click to sort. Right-click to show it for the whole batch."] or L["Click to sort. Right-click to show it per craft."]
  header.tipText = (tip and (tip .. "\n") or "") .. MUTED .. sort .. "|r"
end

-- The red marks of a recipe without a batch, which the status bar explains.
local function NoBatchMark(more) return Kit.Hex(Kit.C_EMPTY) .. (more and ">" .. ns.MAX_CRAFTS or "-") .. "|r" end

function CraftsText(e)
  if ItemList() or state.batchMode == "crafts" then return "" end
  if e.crafts then return tostring(e.crafts) end
  return NoBatchMark(e.noBatch == "max")
end

-- Why a recipe has no batch for the gold to spend or earn (ns.CraftsFor), for its details.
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

-- The selected recipe's crafts: its row's, or worked out when the list doesn't show it. nil when none fits.
local function SelectedCrafts()
  if state.batchMode == "crafts" then return state.crafts end
  for _, e in ipairs(state.list or {}) do
    if e.key == state.selected then return e.crafts end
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

-- "0.3d", colored by ns.PaceTier: green, white, yellow, grey. Red when the auction price is far above the
-- usual one (e.overUsual): the pace was at the usual price, so it says nothing about selling at this one
-- (Sell: Safe counts the usual price, so not there).
local PACE_COLORS = ns.PaceColors
function StockText(e)
  local days = e.stock
  if not days then return "" end
  return (e.overUsual and e.soldTo == "auction" and SellFor() ~= "safe" and "|cffff4040" or PACE_COLORS[ns.PaceTier(days)]) .. (days >= 100 and ">99d" or days < 10 and string.format("%.1fd", days)
    or string.format("%dd", math.floor(days))) .. "|r"
end

function MarginText(e)
  if not e.margin then return "|cff808080-|r" end
  return string.format("%s%d%%|r", e.margin < 0 and "|cffff4040" or "|cff40c040", math.floor(e.margin + 0.5))
end

function PerHourText(e)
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

-- The profession the list is for. On the Disenchant tab one that makes nothing to disenchant counts as all of them;
-- state.profession stays, for the Crafts tab.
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

-- The window's filters, each always in the filter card, though on its advanced line only while that is open:
-- { key, field (the window's frame of it), label (a dropdown's tip title), choices() as CreateDropdown's (a
-- dropdown), get(), set(value) (state only: Apply redraws), text() for a dropdown's label, tip (text, or a function
-- giving it, read again by Update), advanced: on the advanced line (ADVANCED),
-- reset: it narrows the list, so the window's Reset sets it back to what it starts as (default), shown or not }.
-- Their places in the filter card are BAR_LINES and ADVANCED, below.
local function FilterChoices()
  local choices = {}
  for i, filter in ipairs(FILTERS) do
    if filter[1] ~= "disenchant" or ns.ShowDisenchant() and ns.SkillLevel("Enchanting") or i == state.filter then
      table.insert(choices, { i, filter[2] })
    end
  end
  return choices
end
local function CharChoices()
  local names = {}
  for name, entry in pairs(ns.AllCharacters()) do
    if entry.gearGains or entry.craftedGains then table.insert(names, name) end
  end
  table.sort(names)
  local choices = { { false, L["All characters"] } }
  for _, name in ipairs(names) do table.insert(choices, { name, name:match("^(%S+)") or name }) end
  return choices
end
local function SlotChoices()
  local slots, seen = {}, {}
  for _, e in ipairs(ns.Upgrades("", UpgradeOptions())) do
    if not seen[e.slot] then seen[e.slot] = true table.insert(slots, e.slot) end
  end
  table.sort(slots)
  local choices = { { false, L["All slots"] } }
  for _, slot in ipairs(slots) do table.insert(choices, { slot, slot }) end
  return choices
end
local SOURCE_CHOICES = { { false, L["Known by my characters"] }, { true, L["Known + available"] } }
local BEST_CHOICES = { { false, BEST_LABELS.all }, { "gain", BEST_LABELS.gain }, { "value", BEST_LABELS.value } }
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
-- Max gold: empty (or 0) for no limit.
local function MaxGoldText() return state.upMaxGold and string.format("%g", state.upMaxGold) or "" end
local function SetMaxGoldText(text)
  local value = tonumber(((text or ""):gsub(",", ".")))
  value = value and value > 0 and value or nil
  local changed = value ~= state.upMaxGold
  state.upMaxGold = value
  return changed
end
local function Field(key) -- get and set for a state field, the list back at its top
  return function() return state[key] end, function(value) state[key], state.offset = value, 0 end
end
local CONTROLS = {
  { key = "filter", field = "filterDropdown", label = L["Filter"], choices = FilterChoices, reset = true,
    get = function() return state.filter end, text = function() return FILTERS[state.filter][2] end,
    tip = L["Which recipes to list. Known only: the ones this character knows. Known by my characters: your other " ..
      "characters' too (each one is added when you log in on it). Known + available: also the ones you can learn " ..
      "now, from a trainer or a pattern on sale. All recipes: every recipe in the game. Favorites: the ones you " ..
      "starred. Disenchant from AH (enchanters): gear on the auction house worth more disenchanted than it costs."],
    set = function(value)
      -- Recipes and items are different rows: keep the selection only within one kind.
      if (FILTERS[value][1] == "disenchant") ~= DisenchantMode() then state.selected = nil end
      state.filter, state.offset = value, 0
    end },
  { key = "profession", field = "professionDropdown", label = L["Profession"], choices = ProfessionChoices,
    reset = true, get = Profession, text = ProfessionLabel,
    set = function(value) state.profession, state.offset = value, 0 end },
  { key = "sell", field = "sellDropdown", label = L["Sell (Crafts tab)"], choices = SellChoices,
    get = function() return state.sellTo end, text = SellLabel, set = function(value) state.sellTo = value end,
    tip = L["Where the crafted items are sold, for Sells for and Profit. AH: at the lowest auction, after the cut. " ..
      "Vendor: to a vendor. Highest: whichever pays more. Safe (with AHledger): the auction house only for items " ..
      "that sell fast, at no more than their usual price; else the vendor."] },
  { key = "deSell", field = "deSellDropdown", label = L["Sell (Disenchant tab)"], choices = DeSellChoices,
    get = function() return state.deSellTo end, text = function() return Label(DE_SELL_TO, state.deSellTo) end,
    set = function(value) state.deSellTo = value end,
    tip = L["What the materials each craft disenchants into count for. AH: their lowest auction, after the cut. " ..
      "Safe (with AHledger): the auction house only when they sell fast, at no more than their usual price; else " ..
      "the vendor."] },
  -- How the materials you can make are handled: TiboCraftProfit's Craft setting, the same on every character. Not
  -- a filter, so Reset leaves it, as Sell and Batch.
  { key = "craftMode", field = "craftDropdown", advanced = true, label = L["Craft materials"],
    choices = function() return ns.CraftModes end,
    get = ns.CraftSetting,
    text = function() return string.format(L["Materials: %s"], Label(ns.CraftModes, ns.CraftSetting())) end,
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
        "what sells in the Stock's steady days (with AHledger). A recipe's details say which, and where its " ..
        "materials get dearer."], ns.JumpPct(), ns.KeepMarginPct(), ns.MinMarginPct())
    end },
  { key = "profitable", field = "profitable", reset = true },
  { key = "skillUps", field = "skillUps", reset = true },
  { key = "confident", field = "confident", advanced = true, reset = true },
  { key = "deSure", field = "deSure", advanced = true, reset = true },
  { key = "upChar", field = "charDropdown", label = L["Character"], choices = CharChoices, reset = true,
    text = function() return state.upChar and (state.upChar:match("^(%S+)") or state.upChar) or L["All characters"] end },
  { key = "upSlot", field = "slotDropdown", label = L["Slot"], choices = SlotChoices, reset = true,
    text = function() return state.upSlot or L["All slots"] end },
  { key = "upMaxGold", field = "maxGold", advanced = true, reset = true },
  { key = "upAvailable", field = "sourceDropdown", label = L["Recipes"], choices = function() return SOURCE_CHOICES end,
    reset = true,
    text = function() return Label(SOURCE_CHOICES, state.upAvailable) end },
  { key = "upBest", field = "bestDropdown", advanced = true, label = L["Best per slot"],
    choices = function() return BEST_CHOICES end, reset = true,
    text = function() return BEST_LABELS[state.upBest or "all"] end },
  { key = "upCheapest", field = "cheapest", reset = true },
  { key = "upAnyArmor", field = "anyArmor", advanced = true, reset = true },
}
local CONTROL = {}
for _, c in ipairs(CONTROLS) do
  if not c.get then c.get, c.set = Field(c.key) end
  if c.reset then c.default = c.get() end -- state is still as it starts
  CONTROL[c.key] = c
end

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

-- What a new player still has to do, each nil once done: a first price scan (no material has a price), and
-- opening the profession windows TiboCraftProfit hasn't read. The status line says the one the list is empty or unpriced
-- for; the details say both until a recipe is selected.
local function ScanHint()
  return not ns.HasPrices()
    and L["Open the auction house and run an Auctionator scan: TiboCraftProfit takes every price from it."] or nil
end
local function ProfessionHint()
  if not next(TiboCraftProfitCharDB.skills) then
    return ns.EnglishClient and L["Open one of your profession windows, so TiboCraftProfit knows your recipes, or " ..
      "choose All recipes in Filter."]
      or L["TiboCraftProfit reads professions only on an English client for now. All recipes (in Filter) still lists " ..
        "every recipe."]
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
  table.insert(lines, L["Each row is a recipe: what its materials cost, what it sells for and the profit left, at " ..
    "your last Auctionator scan's prices."])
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
local function ItemIcon(itemID)
  local ok, icon = pcall(GetItemIcon, itemID)
  return ok and icon or "Interface\\Icons\\INV_Misc_QuestionMark"
end

-- key is a recipe's spell ID, or "item:<id>" for an item in Disenchant from AH.
local function ShowDetail(key)
  state.selected = key
  local itemID = type(key) == "string" and tonumber(key:match("^item:(%d+)"))
  window.favorite:SetShown(key ~= nil and not itemID)
  local canList = key ~= nil and not itemID and Market.CanMakeLists()
  window.shopping:SetShown(canList)
  local crafts = key and not itemID and SelectedCrafts()
  if key and not itemID then
    window.favorite.text:SetText(ns.IsFavorite(key) and L["Unfavorite"] or L["Favorite"])
    window.shopping.text:SetText(crafts and crafts > 1 and string.format(L["Shopping list x%d"], crafts)
      or L["Shopping list"])
    Kit.SetState(window.shopping, crafts ~= nil and "normal" or "disabled")
  end
  local row
  for _, e in ipairs(not RecipeTab() and state.list or {}) do if e.key == key then row = e end end
  local lines = row and (FlowTab() and ns.FlowLines(row) or ns.UpgradeLines(row))
    or itemID and RecipeTab() and ns.DisenchantLines(itemID) or
    key and not itemID and ns.BreakdownLines(key, SellFor(), crafts or 1)
  -- Without a batch, say why; the details are then for 1 craft (for a set number of crafts, for them).
  if lines and not itemID then
    for _, e in ipairs(state.list or {}) do
      if e.key == key and e.noBatch then
        local why = crafts and NoBatchText(e) or string.format(L["%s Below: 1 craft."], NoBatchText(e))
        table.insert(lines, 2, "|cffff4040" .. why .. "|r")
      end
    end
  end
  -- The card's head: the item's icon beside the first line, its name, as tall as that wraps; the rest scrolls under
  -- it. With nothing selected there's no head.
  local title = lines and table.remove(lines, 1) or nil
  window.detailIcon:SetShown(title ~= nil)
  window.detailTitle:SetShown(title ~= nil)
  local head = 0
  if title then
    local recipe = not row and not itemID and ns.Recipes[key]
    window.detailIcon:SetTexture(ItemIcon(row and row.itemID or itemID or recipe and recipe.m and recipe.m[1]))
    window.detailTitle:SetText(title)
    head = math.max(32, window.detailTitle:GetStringHeight())
    window.detailIcon:SetPoint("TOPLEFT", window.card, "TOPLEFT", 8, -8 - (head - 32) / 2)
    head = head + 8
  end
  window.detailScroll:SetPoint("TOPLEFT", window.card, "TOPLEFT", 8, -8 - head)
  window.detail:SetText(lines and table.concat(lines, "\n") or UpgradesTab() and
    L["Every way to upgrade your characters' gear: buying it on the auction house today, or crafting it (who crafts " ..
    "it, and with Known + available, recipes they can learn now). The gains are Forever Leveling BiS's, for each " ..
    "character's main spec over what it wore at its last login: log in on one to add or update it. Best per slot " ..
    "shows the path: the biggest gain in each slot (the hands are one), or the most gain per gold. Cheapest way: " ..
    "for an item you can buy or craft, only the cheaper (crafting stays when it gives skill). Point at an item for " ..
    "its tooltip; click one to search for it on the auction house, or to open a recipe you know."] or FlowTab() and
    L["What each sale really made, first in, first out. What you buy goes into your stock at its price; a craft " ..
    "passes its materials' cost on to what it makes, a disenchant to what it gives, and a sale takes the oldest " ..
    "first. Your characters share one stock, so mailing between them changes nothing.\n\n" ..
    "TiboCraftProfit records your crafts and disenchants (on every character it's loaded on); purchases and sales " ..
    "come from Journalator, when you open the mail. Nothing from before recording began is counted.\n\n" ..
    "~: part of the cost is an estimate, for materials TiboCraftProfit didn't see bought: they count at their price " ..
    "when you crafted. ?: sold without having been bought or made since. Left: not sold yet.\n\n" ..
    "Not counted: deposits of auctions that didn't sell, and what leaves without a sale (traded, mailed away, " ..
    "used or destroyed), which stays in Left."] or DisenchantMode() and
    L["Gear on the auction house worth more disenchanted than its price, from your last Auctionator " ..
    "scan. Select an item for what it disenchants into; with the auction house open, clicking it " ..
    "also searches for it."] or StartText())
  -- A new selection starts at the top; redraws of the same one keep the scroll position.
  if key ~= window.detailKey then window.detailScroll:Fit(0) end
  window.detailScroll:Fit(window.detail:GetStringHeight())
  window.detailKey = key
end

-- Column widths for this list: fitted columns as wide as their widest text, "name" takes the rest.
local function ColumnWidths(list)
  local widths = {}
  for _, col in ipairs(COLUMNS) do
    widths[col[1]] = col[3]
    if Hidden(col) then -- its room goes to the name
      widths[col[1]] = 0
    elseif col.fit then
      local measure = window.measure
      measure:SetText(HeaderText(col))
      local widest = measure:GetStringWidth()
      local tab = TabColumns()
      local upgrade = tab and tab[col[1]]
      for _, e in ipairs(list) do
        measure:SetText(tab and (upgrade and (upgrade[2] and upgrade[2](e) or e[col[1]]) or "") or col.text(e))
        widest = math.max(widest, measure:GetStringWidth())
      end
      widths[col[1]] = widest > 0 and math.min(col[3] > 0 and col[3] or math.huge, math.ceil(widest) + 12) or 0
    end
  end
  local others = 0
  for key, width in pairs(widths) do if key ~= "name" then others = others + width end end
  widths.name = math.max(MIN_NAME, LIST_WIDTH - others)
  return widths
end

local function Layout(widths)
  local x = 0
  for i, col in ipairs(COLUMNS) do
    local width = widths[col[1]]
    window.headers[i]:SetWidth(width)
    window.headers[i]:SetPoint("TOPLEFT", window.listTop, "TOPLEFT", PAD + x, 0)
    local indent = col[1] == "name" and ICON + 4 or 0 -- past the row's icon
    for _, row in ipairs(rows) do
      row.cells[col[1]]:SetWidth(math.max(0, width - 6 - indent))
      row.cells[col[1]]:SetPoint("LEFT", x + indent, 0)
    end
    x = x + width
  end
end

-- The favorite star: always shown on favorites, and faintly on the recipe under the mouse.
local function UpdateStar(row)
  local e = row.e
  local recipe = e and not e.itemID
  local favorite = recipe and ns.IsFavorite(e.spellID)
  row.star:SetShown(recipe and (favorite or row:IsMouseOver()) and ns.ColumnShown("favorite") or false)
  row.star:SetAlpha(favorite and 1 or 0.4)
end


local function SetRow(row, e)
  UpdateStar(row)
  row.icon:SetTexture(ItemIcon(e.itemID or ns.Recipes[e.spellID].m[1])) -- every listed recipe makes an item
  if TabColumns() then
    for _, col in ipairs(COLUMNS) do
      local upgrade = TabColumns()[col[1]]
      row.cells[col[1]]:SetText(upgrade and (upgrade[2] and upgrade[2](e) or e[col[1]]) or "")
    end
  elseif DisenchantMode() then
    row.cells.name:SetText(e.name)
    row.cells.gives:SetText(e.gives)
    row.cells.enchanting:SetText("")
    row.cells.yellow:SetText(e.skill or "?")
    row.cells.cost:SetText(Money(e.cost))
    row.cells.revenue:SetText(Money(e.deValue))
    row.cells.stock:SetText("")
    row.cells.perHour:SetText("")
    row.cells.margin:SetText("")
    row.cells.seconds:SetText("")
    row.cells.crafts:SetText("")
    row.cells.profit:SetText(Money(e.profit, true))
  else
    local code = e.color and ns.ColorCodes[e.color]
    row.cells.name:SetText(code and ("|c" .. code .. e.name .. "|r") or e.name)
    for _, col in ipairs(COLUMNS) do
      if col.text then row.cells[col[1]]:SetText(col.text(e)) end
    end
  end
  -- A hidden column's cell is 0 wide, which a font string takes as no limit: empty it.
  for _, col in ipairs(COLUMNS) do
    if Hidden(col) then row.cells[col[1]]:SetText("") end
  end
end

-- The visible rows of state.list from state.offset; scrolling only needs this.
local function DrawRows()
  for i, row in ipairs(rows) do
    local e = state.list and state.list[state.offset + i]
    row.e = e
    if e then
      SetRow(row, e)
      row:SetSelected(e.key == state.selected)
      row:Show()
    else
      row:Hide()
    end
  end
end

-- Show tab `key`: each tab keeps its own sort.
local function SelectTab(key)
  if key == state.tab then return end
  state.sorts[state.tab] = { state.sortKey, state.ascending }
  local sort = state.sorts[key] or { "profit", false }
  state.tab, state.sortKey, state.ascending = key, sort[1], sort[2]
  state.selected, state.offset = nil, 0
  if key == "upgrades" then ns.ScanUpgrades(1) end -- today's auctions and this character's gear
  ShowDetail(nil)
  Update()
end

-- The filter card's daily lines, each the window's fields of its controls, left to right: what the list holds, then
-- how it's priced. A line holds the controls the tab shows, closed up, and goes on under itself when it's longer than
-- the card (a long language). The first line ends with the advanced line's button and Reset, at the card's right
-- end. ADVANCED is the line the rarely used ones are on, under the others while it's open.
local BAR_LINES = {
  { "filterDropdown", "professionDropdown", "profitable", "skillUps", "charDropdown", "slotDropdown", "sourceDropdown",
    "cheapest" },
  { "sellDropdown", "deSellDropdown", "batchDropdown", "crafts", "scanButton" },
}
local ADVANCED = { "craftDropdown", "confident", "deSure", "maxGold", "bestDropdown", "anyArmor" }
local EDGE, GAP = 10, 6 -- the card's room left and right of its controls, and the room between them

-- Which of the card's controls (by the window's field) the tab and its list have, whether they show or not.
local function Applies()
  local items, upgrades = ItemList(), UpgradesTab()
  return { filterDropdown = RecipeTab(), professionDropdown = not items, profitable = not items, skillUps = not items,
    sellDropdown = not items and state.tab == "crafts", -- Disenchant has its own
    deSellDropdown = not items and state.tab == "disenchant", batchDropdown = not items,
    crafts = not items and state.batchMode ~= "best", -- the batch only applies to recipes
    scanButton = not items, craftDropdown = not items, confident = not items,
    deSure = not items and state.tab == "disenchant",
    charDropdown = upgrades, slotDropdown = upgrades, sourceDropdown = upgrades, cheapest = upgrades,
    maxGold = upgrades, bestDropdown = upgrades, anyArmor = upgrades and ns.UpgradeArmorSwitch() or false }
end

-- The tab's filters that aren't as they start (CONTROLS' reset), folded away or on the closed advanced line too:
-- what Reset sets back. `advanced`: only those on the advanced line.
local function ChangedFilters(advanced)
  local changed, applies = {}, Applies()
  for _, c in ipairs(CONTROLS) do
    if c.reset and applies[c.field] and (c.advanced or not advanced) and c.get() ~= c.default then
      table.insert(changed, c)
    end
  end
  return changed
end

-- Lays the card's shown controls out on their lines and returns how many lines show. The kit's controls draw inside
-- their frames, so a frame's edge is where the control ends.
local function LayBar()
  local bar, lines, x = window.filterBar, 0, nil
  -- The first line's right end: Reset, its room kept while it's hidden, and the advanced line's button left of it.
  window.reset:ClearAllPoints()
  window.reset:SetPoint("RIGHT", bar, "TOPRIGHT", -EDGE, -(3 + LINE / 2))
  window.advanced:ClearAllPoints()
  window.advanced:SetPoint("RIGHT", window.reset, "LEFT", -GAP, 0)
  local limit = BAR_WIDTH - EDGE - window.reset:GetWidth() - GAP
    - (window.advanced:IsShown() and window.advanced:GetWidth() + GAP or 0)
  local function Place(fields)
    x = nil
    for _, field in ipairs(fields) do
      local c = window[field]
      if c:IsShown() then
        local width = c:GetWidth()
        if not x or x + width > limit then -- a line of its own, or the rest of one too long
          lines, x = lines + 1, EDGE
          if lines > 1 then limit = BAR_WIDTH - EDGE end
        end
        c:ClearAllPoints()
        c:SetPoint("LEFT", bar, "TOPLEFT", x, -(3 + (lines - 1) * LINE + LINE / 2))
        x = x + width + GAP
      end
    end
  end
  for _, line in ipairs(BAR_LINES) do Place(line) end
  Place(ADVANCED)
  return lines
end

function Update()
  if not window then return end
  -- Materials made when cheaper (ns.CraftMode): with gold to earn, or the most profit, "goldh" would leap.
  ns.SetEarning(state.batchMode == "earn" or state.batchMode == "best")
  -- Tabs: Disenchant while disenchanting is shown, Upgrades with Forever Leveling BiS.
  local shownTab = { crafts = true, disenchant = ns.ShowDisenchant(), upgrades = ns.UpgradesAvailable(),
    flow = ns.Flow ~= nil } -- nil when an update added Flow.lua while the game was running: it takes a restart
  if not shownTab[state.tab] then
    if state.tab ~= "crafts" then SelectTab("crafts") return end
  end
  local count = 0
  for i in ipairs(window.tabs) do if shownTab[TABS[i][1]] then count = count + 1 end end
  for i, tab in ipairs(window.tabs) do
    tab:SetShown(count > 1 and shownTab[TABS[i][1]])
    tab.on = TABS[i][1] == state.tab
  end
  Kit.PlaceTabs(window, window.tabs)
  if not ns.ShowDisenchant() then -- turned off in Options
    if DisenchantMode() then state.filter, state.selected = DEFAULT_FILTER, nil end
  end
  if state.sellTo == "safe" and not ns.Uses("pace") then state.sellTo = "auction" end -- the sales addon is off
  if state.deSellTo == "desafe" and not ns.Uses("pace") then state.deSellTo = "disenchant" end
  -- Sorted by a column hidden in Options: by Profit instead, or by name when that's hidden too.
  if RecipeTab() and state.sortKey ~= "name" and (not ns.ColumnShown(state.sortKey)
    or state.sortKey == "deProfit") then -- the Disenchant column, removed: saved sorts by it
    local profit = ns.ColumnShown("profit")
    state.sortKey, state.ascending = profit and "profit" or "name", not profit
  end
  SaveState()
  local filter = FILTERS[state.filter]
  local deMode, items = DisenchantMode(), ItemList()
  window.filterDropdown:Refresh(filter[2])
  window.charDropdown:Refresh(state.upChar and (state.upChar:match("^(%S+)") or state.upChar) or L["All characters"])
  window.sourceDropdown:Refresh(state.upAvailable and L["Known + available"] or L["Known by my characters"])
  window.bestDropdown:Refresh(BEST_LABELS[state.upBest or "all"])
  window.cheapest:SetOn(state.upCheapest)
  window.anyArmor:SetOn(state.upAnyArmor)
  window.slotDropdown:Refresh(state.upSlot or L["All slots"])
  window.professionDropdown:Refresh(ProfessionLabel())
  window.sellDropdown:Refresh(SellLabel())
  window.deSellDropdown:Refresh(CONTROL.deSell.text())
  window.craftDropdown:Refresh(CONTROL.craftMode.text())
  for _, mode in ipairs(BATCH_MODES) do
    if mode[1] == state.batchMode then window.batchDropdown:Refresh(mode[2]) end
  end
  local searched, total = ns.MaterialScanProgress()
  window.profitable:SetOn(state.profitable)
  window.skillUps:SetOn(state.skillUps)
  window.confident:SetOn(state.confident)
  window.deSure:SetOn(state.deSure)
  Kit.SetState(window.scanButton, (searched ~= nil or ns.CanScanMaterials()) and "normal" or "disabled")
  window.scanButton.text:SetText(searched and string.format(L["Stop (%d/%d)"], searched, total) or L["Scan materials"])
  for _, c in ipairs(CONTROLS) do -- tips that read the settings
    if type(c.tip) == "function" then window[c.field].tipText = c.tip() end
  end
  -- The tab's controls show while the card isn't folded away, the advanced line's while that's open too.
  local applies, folded = Applies(), state.filtersFolded
  local any, advanced = false, false -- whether the tab has filters, and advanced ones
  for _, line in ipairs(BAR_LINES) do
    for _, field in ipairs(line) do
      window[field]:SetShown(applies[field] and not folded)
      any = any or applies[field]
    end
  end
  for _, field in ipairs(ADVANCED) do
    window[field]:SetShown(applies[field] and not folded and state.advancedOpen)
    advanced = advanced or applies[field]
  end
  -- The advanced line's button, with how many of its filters narrow the list, open or not; Reset while one of the
  -- tab's does, wherever it is; the header's Filters button, which folds the card, with its dot then.
  local changed, changedAdvanced = #ChangedFilters(), #ChangedFilters(true)
  window.advanced:SetShown(advanced and not folded)
  Kit.SetLabel(window.advanced, L["Advanced"] .. (changedAdvanced > 0
    and "  " .. Kit.Hex(Kit.C_DIFF) .. changedAdvanced .. "|r" or ""))
  Kit.SetState(window.advanced, state.advancedOpen and "active" or "normal")
  window.reset:SetShown(changed > 0 and not folded)
  Kit.SetState(window.fold, (any or advanced) and (folded and "normal" or "active") or "disabled")
  Kit.Color(window.fold.dot, Kit.C_DIFF)
  window.fold.dot:SetShown((any or advanced) and changed > 0)
  -- The card is as tall as the tab's lines, and gone on a tab with no filter or folded away; the list starts under
  -- it, the window as tall as that takes.
  local lines = LayBar()
  window.filterBar:SetShown(lines > 0)
  window.filterBar:SetHeight(math.max(1, CardHeight(lines)))
  window.listTop:SetPoint("TOPLEFT", 0, -ListTop(lines))
  window:SetHeight(WindowHeight(lines))
  for _, header in ipairs(window.headers) do
    header.text:SetText(HeaderText(header.col))
    HeaderTip(header)
  end

  local list, tooHigh, hidden, ledger
  if FlowTab() then
    list, ledger = {}, ns.Flow()
    local search = state.search:lower()
    for _, e in ipairs(ledger and ledger.rows or {}) do
      if search == "" or e.name:lower():find(search, 1, true) or e.via:lower():find(search, 1, true) then
        e.crafts, e.revenue, e.gives, e.yellow = e.sold, e.got, e.via, e.last -- under the columns' keys, to sort
        table.insert(list, e)
      end
    end
  elseif UpgradesTab() then
    ns.ScanUpgrades(2) -- what's new on the auction house; only what isn't scored yet
    list, hidden = {}, 0
    local maxCopper = state.upMaxGold and state.upMaxGold * 10000
    local shown = {}
    for _, e in ipairs(ns.Upgrades(state.search, UpgradeOptions())) do
      if (state.upChar and e.wearer ~= state.upChar) or (state.upSlot and e.slot ~= state.upSlot)
        or (maxCopper and e.cost and e.cost > maxCopper) then
        hidden = hidden + 1
      else
        table.insert(shown, e)
      end
    end
    -- Best per slot: of what the other filters leave, the biggest gain (or the most per gold) in each character's
    -- slots, two different items for rings and trinkets, which take two slots. The hands are one slot: a two-hander,
    -- a one-hander and an off hand are each scored against what the hands hold, so they're alternatives.
    local best
    if state.upBest then
      best = {}
      local hands = {}
      for _, loc in ipairs({ "INVTYPE_2HWEAPON", "INVTYPE_WEAPON", "INVTYPE_WEAPONMAINHAND", "INVTYPE_WEAPONOFFHAND",
        "INVTYPE_HOLDABLE", "INVTYPE_SHIELD" }) do
        if _G[loc] then hands[_G[loc]] = true end
      end
      local ranked, taken, items = {}, {}, {}
      for _, e in ipairs(shown) do table.insert(ranked, e) end
      local by = state.upBest == "value" and "perGold" or "gain"
      -- Equal ones by key, the same every scan and session (table.sort leaves ties in no set order).
      table.sort(ranked, function(a, b)
        local x, y = a[by] or -1, b[by] or -1
        if x ~= y then return x > y end
        return a.key < b.key
      end)
      for _, e in ipairs(ranked) do
        local slot = e.wearer .. "|" .. (hands[e.slot] and "hands" or e.slot)
        local room = (e.slot == INVTYPE_FINGER or e.slot == INVTYPE_TRINKET) and 2 or 1
        local item = slot .. "|" .. e.itemID
        if (taken[slot] or 0) < room and not items[item] and e[by] then
          taken[slot], items[item], best[e] = (taken[slot] or 0) + 1, true, true
        end
      end
    end
    for _, e in ipairs(shown) do
      if best and not best[e] then
        hidden = hidden + 1
      else
        e.profit, e.margin, e.perHour, e.seconds, e.gives = e.gain, e.pct, e.perGold, e.slot,
          e.wearer:match("^(%S+)") or e.wearer
        e.yellow = e.source == "auction" and "AH" or e.crafter
        table.insert(list, e)
      end
    end
  elseif deMode then
    list, tooHigh = ns.DisenchantDeals(state.search)
    for _, e in ipairs(list) do e.yellow, e.revenue = e.skill, e.deValue end
  else
    local profession = Profession() or nil
    if profession == "main" then profession = ns.MainProfessions(filter[1] == "characters") end
    list = ns.Rank(filter[1], profession, state.search, SellFor(), BatchSpec())
    for _, e in ipairs(list) do e.yellow = e.recipe.y end
    -- Profitable only: recipes with a batch (one the listed materials can make) that makes a profit. Skill-ups
    -- only: orange, yellow or green for whoever crafts it (you, or the character named in Skill). Confident only:
    -- a Confidence of CONFIDENT or more. One result only (Disenchant tab): no luck in what it disenchants into.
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
  -- Batch columns sort by what they show.
  local sortKey = state.sortKey
  for _, col in ipairs(COLUMNS) do
    if col.batch then
      for _, e in ipairs(list) do e["t_" .. col[1]] = Total(e, e[col[1]], col[1]) end
      if col[1] == sortKey then sortKey = "t_" .. sortKey end
    end
  end
  ns.SortRows(list, sortKey, state.ascending)
  state.list = list
  Layout(ColumnWidths(list))

  local maxOffset = math.max(0, #list - ROWS)
  state.offset = math.min(state.offset, maxOffset)
  window.scroll:SetMinMaxValues(0, maxOffset)
  window.scroll:SetValue(state.offset)
  if maxOffset > 0 then window.scroll:Show() else window.scroll:Hide() end
  DrawRows()

  local priced = 0
  for _, e in ipairs(list) do if e.profit then priced = priced + 1 end end
  local craftLabel = ""
  if ns.CraftMode() ~= ns.CraftSetting() then -- Best gold/h, counted as Cheapest with Gold to earn
    craftLabel = string.format(L[" Craft materials: cheapest, for %s (best gold/h in its filter)."],
      state.batchMode == "best" and L["Best batch"] or L["Gold to earn"])
  end
  -- The step a new player is missing, when the list has nothing to show for lack of it.
  local todo = #list == 0 and filter[1] ~= "all" and filter[1] ~= "favorites" and state.search == "" and ProfessionHint()
    or priced == 0 and ScanHint()
  -- Upgrades and Disenchant from AH (SeenToday in Core.lua)
  local fromScan = string.format(L["seen by %s today"], Market.name)
  if FlowTab() then
    window.status:SetText(ledger and string.format(L["Since %s: %d crafts and %d disenchants recorded. Sold for " ..
      "%s, which cost %s: %s. In stock, materials too: %s at cost.%s%s"], date(ns.DAY_FORMAT, ledger.since),
      ledger.crafts, ledger.disenchants, Money(ledger.got), Money(ledger.cost), Money(ledger.profit, true),
      Money(ledger.held),
      ledger.used > 0 and string.format(L[" Spent on crafts that make no item: %s."], Money(ledger.used)) or "",
      ledger.source and "" or " " .. Kit.Hex(Kit.C_GOLD) .. string.format(L["Purchases and sales come from %s, " ..
        "which isn't loaded."], ns.Adapters.Ledger.provider.name) .. "|r")
      or L["Recording starts at your next login."])
  elseif UpgradesTab() then
    local names = {}
    for name, entry in pairs(ns.AllCharacters()) do
      if entry.gearScanned or entry.craftedScanned then table.insert(names, name:match("^(%S+)") or name) end
    end
    table.sort(names)
    local left, total = ns.UpgradeScanProgress()
    window.status:SetText(string.format(L["%s%d ways to upgrade%s. Gains for %s, as of each one's last login; " ..
      "prices %s."], left and string.format(L["Scoring your gear (%d/%d)... "], total - left, total) or "", #list,
      hidden > 0 and string.format(L[" (%d more hidden by the filters)"], hidden) or "",
      #names > 0 and table.concat(names, ", ") or L["no character yet (scored a few seconds after login)"], fromScan))
  elseif deMode then
    window.status:SetText(string.format(L["%d items worth more disenchanted than their auction price, %s%s.%s"],
      #list, fromScan,
      tooHigh > 0 and string.format(L[" (%d more need more Enchanting skill)"], tooHigh) or "",
      ns.Uses("crafting") and L[" Gives: green, your SkillUp Forever Enchanting route still needs it."] or ""))
  elseif #list == 0 and filter[1] == "favorites" then
    window.status:SetText(L["No favorites yet: point at a recipe and click the star on its left."])
  elseif todo then
    window.status:SetText(Kit.Hex(Kit.C_GOLD) .. todo .. "|r")
  elseif state.batchMode == "best" then
    local without = 0
    for _, e in ipairs(list) do if not e.crafts then without = without + 1 end end
    window.status:SetText(string.format(L["%d recipes, %d with a profitable batch: each at the size that makes the " ..
      "most, from the auctions seen of its materials%s. %s: none (select it for why).%s"], #list,
      #list - without, hidden and string.format(L[" (%d more hidden by the checks)"], hidden) or "", NoBatchMark(),
      craftLabel))
  elseif state.batchMode ~= "crafts" then
    local without = 0
    for _, e in ipairs(list) do if not e.crafts then without = without + 1 end end
    window.status:SetText(string.format(state.batchMode == "spend" and L["%d recipes, %d with a batch for %s%s. " ..
      "%s: it takes more crafts; %s: it can't (select it for why).%s"]
      or L["%d recipes, %d with a batch making %s%s. %s: it takes more crafts; %s: it can't (select it for why).%s"],
      #list, #list - without, ns.FormatMoney(math.floor(state.amount * 10000 + 0.5)),
      hidden and string.format(L[" (%d more hidden by the checks)"], hidden) or "", NoBatchMark(true), NoBatchMark(),
      craftLabel))
  else
    local without = 0
    for _, e in ipairs(list) do if not e.crafts then without = without + 1 end end
    window.status:SetText(string.format(L["%d recipes, %d fully priced%s%s. Colors show your skill-up chance%s. " ..
      "Data build %s.%s"], #list, priced, without > 0 and string.format(L[", %d without the materials listed for " ..
      "%d crafts"], without, state.crafts) or "",
      hidden and string.format(L[" (%d more hidden by the checks)"], hidden) or "",
      SellFor() == "auction" and L["; \"v\" = sells for less than vendor value"]
      or SellFor() == "safe" and L["; Safe counts the AH only for items that sell fast, at no more than the usual price"]
      or SellFor() == "desafe" and L["; each craft disenchanted, its materials sold on the AH only when they sell " ..
        "fast, at no more than the usual price, else to vendors"]
      or SellFor() == "disenchant" and L["; each craft disenchanted, its materials sold on the AH"]
      or "", ns.DataBuild or "?", craftLabel))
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

-- After a control's choice changed (CONTROLS): redraw the window, or just save it.
local function Apply()
  if not window then SaveState() return end
  window.crafts:SetText(BatchText())
  window.maxGold:SetText(MaxGoldText())
  ShowDetail(state.selected)
  Update()
end
-- Sets a control's choice from outside the window (tools/ui_smoke.lua).
function ns.ControlSet(key, value) EnsureState() CONTROL[key].set(value) Apply() end

local function CreateWindow()
  EnsureState()
  -- Held by its top, which stays where it is when a tab has fewer filter lines: in the middle of the screen at
  -- first, a little left of it for the settings panel's room (no further than keeps it whole on a screen 1366 wide
  -- at full size; the kit moves it over for the panel when that needs more), and after a drag by its top left corner
  -- again (the game picks the nearest one), kept so by the kit for next time.
  local f = ns.Window("TiboCraftProfitWindow", WIDTH, WindowHeight(2), "TiboCraftProfit", "HIGH",
    { "TOP", "CENTER", -60, WindowHeight(2) / 2 }, "tall")
  f:HookScript("OnDragStop", function()
    local left, top = f:GetLeft(), f:GetTop()
    f:ClearAllPoints()
    f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left, top)
    f:SavePlace()
  end)

  -- A control's tip, the kit's: its name and what it does.
  local function Tip(frame, title, text)
    frame.tipTitle, frame.tipText, frame.tipAnchor = title, text, "ANCHOR_TOP"
  end
  -- A dim word in an empty box, in place of a label over it. After the box's own scripts are set.
  local function Hint(box, text)
    local hint = Kit.Text(box, "GameFontHighlightSmall", Kit.C_FAINT)
    hint:SetPoint("LEFT", 8, 0)
    hint:SetText(text)
    local function Show() hint:SetShown(box:GetText() == "" and not box:HasFocus()) end
    box:HookScript("OnTextChanged", Show)
    box:HookScript("OnEditFocusGained", function() hint:Hide() end)
    box:HookScript("OnEditFocusLost", function() hint:SetShown(box:GetText() == "") end)
    Show()
  end

  -- In the header, from the right: the close button, Settings (the panel docked beside the window, Options.lua),
  -- Filters and the search; the title ends before the search.
  f.settings = Kit.FlatButton(f, 40, "", function() ns.ToggleOptions() end)
  Kit.SetLabel(f.settings, L["Settings"])
  f.settings:SetPoint("RIGHT", f.close, "LEFT", -6, 0)
  Tip(f.settings, L["Settings"], L["Batches and prices, the selling pace, which columns and details the window " ..
    "shows, the other addons, the minimap button, the look of every Tibo window. Also /tcp config."])
  -- Folds the filter card away and back (state.filtersFolded), gold while it shows; its dot, in the palette's blue
  -- for what isn't as it starts, while one of the tab's filters isn't (Update), folded or not.
  f.fold = Kit.FlatButton(f, 40, "", function()
    state.filtersFolded = not state.filtersFolded
    Update()
  end)
  f.fold:SetWidth(Kit.SetLabel(f.fold, L["Filters"]) + 8) -- room for the dot, the label kept left of it (textX)
  f.fold.textX = -3
  f.fold.text:SetPoint("CENTER", f.fold.textX, 0)
  f.fold:SetPoint("RIGHT", f.settings, "LEFT", -6, 0)
  f.fold.dot = f.fold:CreateTexture(nil, "OVERLAY")
  f.fold.dot:SetSize(5, 5)
  f.fold.dot:SetPoint("TOPRIGHT", -4, -4)
  f.fold.dot:Hide()
  Tip(f.fold, L["Filters"], L["Hides the filters above the list, or shows them again; the window is shorter " ..
    "without them. A blue dot on it: some of the tab's filters aren't as they start, and they still apply while hidden."])
  local search = Kit.EditBox(f, 160, 24)
  search:SetTextInsets(6, 6, 0, 0)
  search:SetPoint("RIGHT", f.fold, "LEFT", -6, 0)
  search:SetScript("OnTextChanged", function(self)
    state.search, state.offset = self:GetText(), 0
    Update()
  end)
  Hint(search, L["Search"])
  f.search = search
  Kit.TitleBefore(f.title, search)

  -- The filter card, under the header: the controls that set what the list shows and counts, by tab (CONTROLS).
  -- Update shows the tab's and lays them out on their lines (LayBar), so they're given no place here.
  local bar = Kit.Card(f, 1, 1)
  bar:ClearAllPoints()
  bar:SetPoint("TOPLEFT", PAD, -(ns.BAND_HEIGHT + 9))
  bar:SetPoint("TOPRIGHT", -PAD, -(ns.BAND_HEIGHT + 9))
  f.filterBar = bar
  f.listTop = CreateFrame("Frame", nil, f) -- the list's top left corner, which Update puts under the card
  f.listTop:SetSize(1, 1)
  f.listTop:SetPoint("TOPLEFT", 0, -ListTop(2))
  local function ControlDropdown(key, width)
    local c = CONTROL[key]
    local d = ns.CreateDropdown(bar, width, c.choices, c.get, function(value) c.set(value) Apply() end)
    if c.tip then Tip(d, c.label, type(c.tip) == "string" and c.tip or nil) end -- a function's: Update
    return d
  end
  f.filterDropdown = ControlDropdown("filter", 140)

  -- Upgrades' filters: whose upgrades, a slot (those in the list), the most to pay, which recipes, the best per
  -- slot, the cheapest way and the armor type.
  f.charDropdown = ControlDropdown("upChar", 120)
  f.slotDropdown = ControlDropdown("upSlot", 120)
  -- Empty (or 0) for no limit; "2.5" or "2,5" for 2g 50s.
  local maxGold = Kit.ValueBox(bar, 60, MaxGoldText, function(text)
    if SetMaxGoldText(text) then state.offset = 0 Apply() end
  end)
  maxGold:SetMaxLetters(7)
  Hint(maxGold, L["Max gold"])
  f.maxGold = maxGold
  f.sourceDropdown = ControlDropdown("upAvailable", 170)
  f.bestDropdown = ControlDropdown("upBest", 170)
  local function Check(label, tip, key)
    local check = Kit.Chip(bar, label, nil, function()
      state[key], state.offset = not state[key], 0
      Update()
    end)
    Tip(check, label, tip)
    return check
  end
  f.cheapest = Check(L["Cheapest way"], L["For an item you can both buy and craft, only the cheaper " ..
    "way. Crafting stays when it gives the crafter skill."], "upCheapest")
  f.anyArmor = Check(L["Any armor type"], L["Also armor lighter than the wearer's class wears (cloth " ..
    "or leather for a paladin), whatever Forever Leveling BiS's Armor type is set to. Characters scored before " ..
    "this existed count only what BiS's setting let through: log in on them once."], "upAnyArmor")

  f.professionDropdown = ControlDropdown("profession", 140)
  f.sellDropdown = ControlDropdown("sell", 130) -- "Venta: vendedor"
  f.deSellDropdown = ControlDropdown("deSell", 120)
  f.craftDropdown = ControlDropdown("craftMode", 170) -- "Materiales: Mejor oro/h"

  -- Column titles; click to sort, click again to reverse. Titles are left-aligned (a right-aligned first title would
  -- run into the next one); Update() writes them and their tips.
  local x = PAD
  f.headers = {}
  for _, col in ipairs(COLUMNS) do
    local header
    header = Kit.ColumnTitle(f, col[3], 18, function(_, button)
      if (header.text:GetText() or "") == "" then return end
      -- Right-click a money column's title to switch it between the whole batch and per craft.
      if button == "RightButton" then
        if not col.batch or ItemList() then return end
        state.perCraft[state.batchMode] = state.perCraft[state.batchMode] or {}
        state.perCraft[state.batchMode][col[1]] = not Each(col[1])
        Update()
        header:GetScript("OnEnter")(header) -- refresh the tooltip
        return
      end
      if state.sortKey == col[1] then
        state.ascending = not state.ascending
      else
        state.sortKey, state.ascending = col[1], col[1] == "name" or col[1] == "yellow" or col[1] == "cost"
          or col[1] == "seconds" or col[1] == "stock"
      end
      Update()
    end)
    header.col, header.tipAnchor = col, "ANCHOR_TOP"
    header:SetPoint("TOPLEFT", f.listTop, "TOPLEFT", x, 0)
    header.text:SetText(col[2])
    table.insert(f.headers, header)
    x = x + col[3]
  end

  -- Rows.
  for i = 1, ROWS do
    local row = Kit.ListRow(f, LIST_WIDTH, ROW_HEIGHT)
    row:SetPoint("TOPLEFT", f.listTop, "TOPLEFT", PAD, -18 - (i - 1) * ROW_HEIGHT)
    row.cells = {}
    local cx = 0
    for _, col in ipairs(COLUMNS) do
      local cell = Kit.Text(row)
      cell:SetSize(math.max(0, col[3] - 6), ROW_HEIGHT) -- Layout sets its width and place
      cell:SetPoint("LEFT", cx, 0)
      cell:SetJustifyH(col[4])
      cell:SetWordWrap(false)
      row.cells[col[1]] = cell
      cx = cx + col[3]
    end
    row.icon = row:CreateTexture(nil, "ARTWORK")
    row.icon:SetSize(ICON, ICON)
    row.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92) -- without the icon's own border
    row.icon:SetPoint("RIGHT", row.cells.name, "LEFT", -4, 0)
    -- Click the star to add or remove a favorite.
    local star = CreateFrame("Button", nil, row)
    star:SetSize(14, 14)
    star:SetPoint("CENTER", row.cells.favorite)
    local icon = star:CreateTexture(nil, "ARTWORK")
    icon:SetAllPoints()
    icon:SetTexture("Interface\\TargetingFrame\\UI-RaidTargetingIcon_1")
    star:SetScript("OnClick", function(self)
      if not row.e then return end
      ns.ToggleFavorite(row.e.spellID)
      Update()
      self:GetScript("OnEnter")(self) -- refresh the tooltip
    end)
    -- After a click the row may show another recipe, or none (unfavorited under Favorites).
    star:SetScript("OnEnter", function(self)
      UpdateStar(row)
      if not (self:IsVisible() and row.e and not row.e.itemID) then GameTooltip:Hide() return end
      GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
      GameTooltip:SetText(ns.IsFavorite(row.e.spellID) and L["Remove from favorites"] or L["Add to favorites"])
      GameTooltip:Show()
    end)
    star:SetScript("OnLeave", function()
      GameTooltip:Hide()
      UpdateStar(row)
    end)
    star:Hide()
    row.star = star
    -- In Upgrades, the item's tooltip, where Forever Leveling BiS compares it with what you wear.
    row:SetScript("OnEnter", function(self)
      UpdateStar(self)
      if not (not RecipeTab() and self.e) then return end
      GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
      GameTooltip:SetHyperlink("item:" .. self.e.itemID)
      GameTooltip:Show()
    end)
    row:SetScript("OnLeave", function(self)
      UpdateStar(self)
      if not RecipeTab() then GameTooltip:Hide() end
    end)
    -- Click shows the breakdown, and opens the game's profession window at recipes you know, or
    -- searches the auction house (through the auction addon, when it's open) for an item to disenchant.
    -- Right-click adds or removes a favorite.
    row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    row:SetScript("OnClick", function(self, button)
      if not self.e then return end
      if button == "RightButton" then
        if not self.e.itemID then
          ns.ToggleFavorite(self.e.spellID)
          Update()
        end
        return
      end
      ShowDetail(self.e.key)
      Update()
      if self.e.source == "craft" then
        if self.e.known and self.e.crafter == ns.MyName() then ns.OpenRecipe(self.e.spellID) end
      elseif self.e.itemID and not FlowTab() then
        -- An item with random suffixes is listed as "<name> of the Bear", which an exact search for its own name misses.
        Market.Search({ self.e.name }, self.e.random)
      elseif self.e.known then
        ns.OpenRecipe(self.e.spellID)
      end
    end)
    rows[i] = row
  end

  -- Scrolling: mouse wheel over the list, or drag the bar.
  local scroll = Kit.ListScrollBar(f, ROWS * ROW_HEIGHT, function(value)
    if value ~= state.offset then state.offset = value DrawRows() end
  end)
  scroll:SetPoint("TOPLEFT", f.listTop, "TOPLEFT", PAD + LIST_WIDTH + 4, -18)
  f.scroll = scroll
  f:EnableMouseWheel(true)
  f:SetScript("OnMouseWheel", function(_, delta)
    local low, high = scroll:GetMinMaxValues()
    scroll:SetValue(math.max(low, math.min(high, state.offset - delta * 3)))
  end)

  -- The details' card, right of the list: the selected row's icon and name (ShowDetail), its details, and its
  -- buttons at the bottom. The details scroll when they're longer than their pane; the scroll bar sits in the 18px
  -- to the right of the text, and hides when everything fits.
  local card = Kit.Card(f, 1, 1)
  card:ClearAllPoints()
  card:SetPoint("TOPLEFT", f.listTop, "TOPLEFT", PAD + LIST_WIDTH + 24, 0)
  card:SetPoint("BOTTOMRIGHT", -PAD, STATUS + 10)
  f.card = card
  f.detailIcon = card:CreateTexture(nil, "ARTWORK")
  f.detailIcon:SetSize(32, 32)
  f.detailIcon:SetTexCoord(0.08, 0.92, 0.08, 0.92) -- without the icon's own border
  f.detailTitle = Kit.Text(card, "GameFontHighlight")
  f.detailTitle:SetPoint("LEFT", f.detailIcon, "RIGHT", 8, 0)
  f.detailTitle:SetJustifyH("LEFT")
  local detailScroll = Kit.Scroll(card, 60)
  detailScroll:SetPoint("TOPLEFT", card, "TOPLEFT", 8, -8)
  detailScroll:SetPoint("BOTTOMRIGHT", card, "BOTTOMRIGHT", -18, 34)
  local detailChild = detailScroll.content
  detailChild:SetWidth(DETAIL_WIDTH - 8 - 18) -- the card, less its margin and its scroll bar's room
  f.detailTitle:SetWidth(detailChild:GetWidth() - 40) -- the text's width, less the icon
  local detail = Kit.Text(detailChild)
  detail:SetPoint("TOPLEFT")
  detail:SetWidth(detailChild:GetWidth())
  detail:SetJustifyH("LEFT")
  detail:SetJustifyV("TOP")
  detail:SetSpacing(2)
  f.detail, f.detailScroll = detail, detailScroll

  local favorite = Kit.FlatButton(card, 90, L["Favorite"], function()
    ns.ToggleFavorite(state.selected)
    Update()
  end)
  favorite:SetHeight(22)
  favorite:SetPoint("BOTTOMLEFT", card, "BOTTOMLEFT", 8, 6)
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
    local ok, err = pcall(ns.CreateShoppingList, state.selected, count, state.tab == "disenchant")
    if not ok then
      print(string.format(L["|cffffd100TiboCraftProfit:|r couldn't create the shopping list: %s"], tostring(err)))
    end
  end)
  shopping:SetHeight(22)
  shopping:SetPoint("LEFT", favorite, "RIGHT", 4, 0)
  -- The batch, in the filter card since it sets the whole list (batch columns, Gold/h, Time): a number of
  -- crafts, or gold to spend or earn (BATCH_MODES). A new number changes every row, so it redraws the list
  -- (SetBatchText).
  f.batchDropdown = ControlDropdown("batch", 130)
  crafts = Kit.ValueBox(bar, 50, BatchText, function(text)
    if SetBatchText(text) then Update() end
  end)
  crafts:SetMaxLetters(6)
  Tip(shopping, L["Shopping list"], L["Create an Auctionator shopping list with the materials for the crafts in the " ..
    "box at the top. Materials you can make are replaced by what they're made from when making that many " ..
    "costs less than buying them. It also searches the crafted item and, on the Disenchant tab, what it " ..
    "disenchants into, to refresh their prices."])
  Tip(crafts, L["Batch"], L["Crafts: the same number of crafts for every recipe. Gold to spend: as many crafts of " ..
    "each recipe as its materials fit in this much gold. Gold to earn: the fewest crafts of each recipe that make " ..
    "this much profit. Materials cost what buying that many would. Profit, Cost, Sells for and Disenchant " ..
    "are for the whole batch or per craft, as their titles say (right-click a title to switch), Time is how " ..
    "long the batch takes and Gold/h its profit per hour; the shopping list buys for it."])
  f.shopping, f.crafts = shopping, crafts

  -- Searches the listed recipes' auction materials for all their auctions (ns.ScanMaterials).
  local scanButton = Kit.FlatButton(bar, 130, L["Scan materials"], function()
    if ns.MaterialScanProgress() then return ns.StopMaterialScan() end
    local spellIDs = {}
    for _, e in ipairs(state.list or {}) do table.insert(spellIDs, e.key) end
    ns.ScanMaterials(spellIDs)
  end)
  Tip(scanButton, L["Scan materials"], L["With the auction house open, search every auction material of the " ..
    "recipes in the list (and of the materials you can make) for all its auctions, so batches are priced from " ..
    "them. Faster than a full scan; searching in Auctionator meanwhile skips a material."])
  f.scanButton = scanButton

  f.profitable = Check(L["Profitable only"], L["Only recipes that make a profit, with a batch the auctions in your " ..
    "last scan have the materials for."], "profitable")
  f.skillUps = Check(L["Skill-ups only"], L["Only recipes that can still give a skill point (orange, yellow or " ..
    "green) to whoever crafts them: you, or with Known by my characters, the character in Skill. With Profitable " ..
    "only, the ones that pay to level."], "skillUps")
  f.confident = Check(L["Confident only"], string.format(L["Only recipes with a Confidence (Conf) of %d or more: " ..
    "likely enough to sell that the profit is worth the risk of it not selling."], CONFIDENT), "confident")
  f.deSure = Check(L["One result only"], L["Only crafts that disenchant into the same material every time, or all " ..
    "but 1 in 100: mostly blue and epic gear. Green gear gives dust, an essence or a shard by chance, so its value " ..
    "is an average."], "deSure")

  -- Opens and closes the advanced line (state.advancedOpen), gold while it's open; Update writes how many of its
  -- filters narrow the list after its name, open or not.
  f.advanced = Kit.FlatButton(bar, 40, "", function()
    state.advancedOpen = not state.advancedOpen
    Update()
  end)
  Kit.SetLabel(f.advanced, L["Advanced"])
  Tip(f.advanced, L["Advanced"], L["The filters you rarely change, on a line of their own: Craft materials, " ..
    "Confident only and One result only, or Max gold, Best per slot and Any armor type on the Upgrades tab. The " ..
    "number after its name: how many of them narrow the list now, shown or not."])

  -- Sets the tab's filters back to what they start as (ChangedFilters), those folded away or on the closed advanced
  -- line too; Update shows it when one isn't.
  local reset = Kit.FlatButton(bar, 60, "", function()
    for _ = 1, 2 do -- twice: the Filter set back shows the filters Disenchant from AH hides
      for _, c in ipairs(ChangedFilters()) do c.set(c.default) end
      Apply()
    end
  end)
  Kit.SetLabel(reset, L["Reset"], 60)
  Tip(reset, L["Reset"], L["Set the tab's filters back to how they start, the advanced ones too. Sell, Batch, Craft " ..
    "materials and the search stay."])
  f.reset = reset

  f.measure = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall") -- for ColumnWidths
  f.measure:SetAlpha(0) -- invisible but laid out, so its width can be measured

  -- Tabs (TABS) in the header; Update shows those that apply and lays them out (Kit.PlaceTabs).
  f.tabs = {}
  for i, t in ipairs(TABS) do
    f.tabs[i] = Kit.Tab(f, t[2], 0, ns.BAND_HEIGHT, function() SelectTab(t[1]) end)
    f.tabs[i]:Hide()
  end
  if ns.Installed("scores") then
    Kit.Data.Scores.OnChanged(function() -- gear, level, spec or weights changed: rescored (ns.ScanUpgrades)
      if UpgradesTab() then ns.Refresh() end
    end)
  end

  -- The shell's status bar, two lines tall: what the list holds is a sentence or two.
  f.status = f.statusLine

  f:HookScript("OnShow", Update) -- after the kit's fade in starts
  window = f
  ShowDetail(nil)
end

-- Shows the window, made on first use with its settings panel if that was left open, and returns it.
function ns.ShowWindow()
  local first = not window
  if first then CreateWindow() end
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
    Update()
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
    "an issue at github.com/ExcEssIv3/profit/issues. It contains only trainer skill levels, merchant items and " ..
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
