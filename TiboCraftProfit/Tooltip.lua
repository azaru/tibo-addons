local addonName, ns = ...

-- Item tooltips: the expected disenchant value of gear that can be disenchanted, the cost of crafting items a recipe
-- makes, whether today is a good time to buy or sell the item (ns.Timing: nothing when too little is known to say), and
-- where a recipe item is had (ns.RecipeSource), each line naming itself ("Buy recipe", "Recipe from") as
-- other addons' lines sit beside ours: a vendor that sells it for gold and its price, the reputation it wants, a red
-- line when the auction house asks more than a vendor the character can buy from (not when only the other faction's
-- sell it, or its reputation is known to be too low), else up to three of the data's sources (drop, quest, a vendor
-- that takes a currency). With Shift held, what it disenchants into, the craft's
-- reagents and its profit, and every vendor of the recipe with its place and stock and every source. Turned off with
-- /tcp tooltip (TiboCraftProfitDB.tooltip = false).
-- License: GPL-3.0-or-later.

local L = ns.L
local GOLD, WHITE, GREY = TiboKit.C_GOLD, TiboKit.C_TEXT, TiboKit.C_MUTED
local RED = { 1, 0.25, 0.25 } -- as a loss below
local OTHER_FACTION = "|cffff4040" .. L[" (other faction)"] .. "|r"
local SHORT_SOURCES = 3 -- the data's sources shown without Shift

local function Line(tooltip, left, right, l, r)
  tooltip:AddDoubleLine(left, right, l[1], l[2], l[3], r[1], r[2], r[3])
end

local function AddDisenchant(tooltip, itemID, shift)
  local value, outcomes = ns.DisenchantValue(itemID)
  if not outcomes then return end
  Line(tooltip, L["Disenchant value"], ns.FormatMoney(value), GOLD, WHITE)
  if not shift then return end
  for _, o in ipairs(outcomes) do
    local count = o.min == o.max and o.min or (o.min .. "-" .. o.max)
    Line(tooltip, string.format("  %s%% %sx %s", o.chance, count, ns.ItemName(o.itemID)),
      string.format(L["%s each"], ns.FormatMoney(o.price)), GREY, GREY)
  end
end

local function AddCraft(tooltip, itemID, shift)
  local craft = ns.CraftInfo(itemID)
  if not craft then return end
  local recipe = ns.Recipes[craft.spellID]
  Line(tooltip, craft.known and L["Craft cost (known)"] or L["Craft cost |cff808080(not known)|r"],
    craft.cost and ns.FormatMoney(craft.cost) or "?", GOLD, WHITE)
  if not shift then return end
  Line(tooltip, "  " .. ns.ProfessionText(recipe.p) .. ": " .. recipe.n,
    recipe.m[2] > 1 and string.format(L["makes %d"], recipe.m[2]) or " ", GREY, GREY)
  for _, r in ipairs(craft.reagents) do
    Line(tooltip, string.format("  %dx %s", r.count, ns.ItemName(r.itemID)),
      r.price and ns.FormatMoney(r.price * r.count) or L["no price"], GREY, GREY)
  end
  if craft.profit then
    Line(tooltip, L["  Profit (auction house)"], ns.FormatMoney(craft.profit),
      GREY, craft.profit < 0 and { 1, 0.25, 0.25 } or { 0.25, 0.75, 0.25 })
  end
end

-- Not tested in game.
local function AddTiming(tooltip, itemID)
  local timing = ns.Timing(itemID)
  if not timing then return end
  Line(tooltip, ({ L["Good time to buy"], L["Auction price as usual"], L["Fair time to sell"], L["Good time to sell"],
    L["Best time to sell"] })[timing.step], ns.TimingScale(timing), GOLD, WHITE)
  local far, often = ns.TimingText(timing)
  if not far then return end
  Line(tooltip, "  " .. far, " ", WHITE, WHITE)
  Line(tooltip, "  " .. often, " ", GREY, GREY)
end

-- How a vendor stood when last visited (ns.RecipeVendors' stock and seen), as the Resell view's details say it.
local function StockText(v)
  local day = date(ns.DAY_FORMAT, v.seen)
  if v.stock == 0 then
    return string.format(L["  Not on sale on your visit of %s: sold out, most likely. It comes back after a while."], day)
  end
  if v.stock == true then return string.format(L["  No limit on your visit of %s."], day) end
  return string.format(L["  Limited: %d left on your visit of %s."], v.stock, day)
end

-- The data's sources of a recipe (ns.RecipeSource's where), at most `most` (nil: all), the label on the first only so
-- the right column lines them up; `indent` before the label.
local function AddSources(tooltip, where, most, indent, l, r)
  for i, line in ipairs(where) do
    if most and i > most then break end
    Line(tooltip, indent .. (i == 1 and L["Recipe from"] or " "), line, l, r)
  end
end

-- Where a recipe item is had (ns.RecipeSource). Its lines showing on a recipe item's tooltip through the hook: seen in
-- game (2026-12-20); the rest, not tested in game.
local function AddRecipeSource(tooltip, itemID, shift)
  local source = ns.RecipeSource(itemID)
  if not source then return end
  if source.price then
    local first, who = source.vendors[1], nil -- the first is the other faction's only when all are
    if first then
      who = first.name .. (first.usable == false and OTHER_FACTION or "") .. (first.zone and ", " .. first.zone or "")
    end
    local label = who and string.format(source.limited and L["Buy recipe (limited): %s"] or L["Buy recipe: %s"], who)
      or source.limited and L["Buy recipe (limited)"] or L["Buy recipe"]
    Line(tooltip, label, ns.FormatMoney(source.price), GOLD, WHITE)
  end
  if source.reputation then Line(tooltip, source.reputation, " ", WHITE, WHITE) end
  if source.auction and source.price and source.auction > source.price then
    Line(tooltip, L["Auction house: dearer than the vendor"], ns.FormatMoney(source.auction), RED, RED)
  end
  if not source.price then AddSources(tooltip, source.where, not shift and SHORT_SOURCES or nil, "", GOLD, WHITE) end
  if not (shift and source.price) then return end
  for _, v in ipairs(source.vendors) do
    Line(tooltip, "  " .. v.name .. (v.usable == false and OTHER_FACTION or ""),
      ns.VendorPlace(v) or L["place unknown"], GREY, GREY)
    if v.seen then Line(tooltip, "  " .. StockText(v), " ", GREY, GREY) end
  end
  AddSources(tooltip, source.where, nil, "  ", GREY, GREY)
end

local function AddLines(tooltip, itemID)
  if not itemID or (TiboCraftProfitDB and TiboCraftProfitDB.tooltip == false) then return end
  local shift = IsShiftKeyDown()
  AddDisenchant(tooltip, itemID, shift)
  AddCraft(tooltip, itemID, shift)
  AddTiming(tooltip, itemID)
  AddRecipeSource(tooltip, itemID, shift)
end

-- Modern clients pass tooltip data to post-calls; older ones fire OnTooltipSetItem.
if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum and Enum.TooltipDataType then
  TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, function(tooltip, data)
    AddLines(tooltip, data and data.id)
  end)
else
  local function OnSetItem(tooltip)
    local _, link = tooltip:GetItem()
    AddLines(tooltip, link and tonumber(link:match("item:(%d+)")))
  end
  for _, name in ipairs({ "GameTooltip", "ItemRefTooltip", "ShoppingTooltip1", "ShoppingTooltip2" }) do
    local tooltip = _G[name]
    if tooltip and tooltip.HookScript then pcall(tooltip.HookScript, tooltip, "OnTooltipSetItem", OnSetItem) end
  end
end

-- quiet: from the Options checkbox, which shows the setting itself.
function ns.ToggleTooltip(quiet)
  TiboCraftProfitDB.tooltip = TiboCraftProfitDB.tooltip == false
  if quiet then return end
  print(TiboCraftProfitDB.tooltip
    and L["TiboCraftProfit: disenchant values, craft costs and recipe sources in item tooltips on"]
    or L["TiboCraftProfit: disenchant values, craft costs and recipe sources in item tooltips off; /tcp tooltip to " ..
      "turn it back on"])
end
