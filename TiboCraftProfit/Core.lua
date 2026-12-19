local addonName, ns = ...

-- Data/Recipes.lua, keyed by recipe spell ID:
--   n name, p profession, s {source, ...}: every way to learn it, from "trainer" (including recipes
--     learned automatically, at skill 1; seen in game or listed by Zockify) and "item", or on their own
--     "drop", "vendor", "quest" (Zockify), "trainer_inferred" (no recipe item, so probably a
--     trainer) or "unknown"
--   m {itemID, count} made (nil for enchants), r {itemID, count, itemID, count, ...} reagents
--   l learn skill, t trainer's learn skill, y yellow, g grey (any may be nil)
--   ri {itemID, learnSkill, ...} recipe items, w {text, ...} where it's learned (Zockify), e.g. "Drop: Scholomance"
--   x {issue, ...} data problems; such recipes are likely not obtainable
-- Data/Items.lua, keyed by item ID: n name, q quality, b vendor buy price, v vendor sell price (copper),
--   vs sold by vendors in unlimited supply, vl sold by vendors in limited supply
-- Data/Disenchant.lua, keyed by disenchant bracket: c item class, q quality, lo..hi item level,
--   s Enchanting skill needed (the client's: 1 in Forever, where any Enchanting disenchants anything),
--   r {itemID, chance %, min, max, ...} results (from tools/disenchant.py), i {itemID, ...} items in
--   the client data that disenchant this way; ns.NoDisenchant {itemID, ...} gear that can't be
-- TiboCraftProfitDB (see Record.lua) adds trainer skills and merchant items seen since the data was built.
-- License: GPL-3.0-or-later.

local L = ns.L
local AH_CUT = 0.05 -- faction auction house; neutral auction houses aren't supported

-- What TiboCraftProfit reads from other addons, all through TiboHub's surfaces: prices, profession routes and who
-- sells an item, and, under the names the rest of TiboCraftProfit knows them by (ns.Adapters), the auction addon's
-- other services (Market: TiboHub.AuctionHouse, with this addon's name passed on), sales (Pace: TiboHub.Sales) and
-- your trades (Ledger: TiboHub.Ledger). Each one's `provider` is the addon behind it, named even while it isn't loaded.
local Data = TiboHub
local Prices, Crafting, Vendors, Travel = Data.Prices, Data.Crafting, Data.Vendors, Data.Travel
local function Seam(surface, key, own)
  own.provider = Data.Registry.Pick(key)
  return setmetatable(own, { __index = surface })
end
local AuctionHouse = Data.AuctionHouse
ns.Adapters = {
  Market = Seam(AuctionHouse, "auctionhouse", {
    SearchTerm = function(name, quantity) return AuctionHouse.SearchTerm(addonName, name, quantity) end,
    MakeList = function(name, terms) AuctionHouse.MakeList(addonName, name, terms) end,
    Search = function(names, loose) AuctionHouse.Search(addonName, names, loose) end }),
  Pace = Seam(Data.Sales, "sales", {
    Credit = function() return Data.Sales.Credit() or L["Prices from AHledger (ahledger.com)"] end }),
  Ledger = Seam(Data.Ledger, "ledger", {}),
}
ns.Adapters.Market.name = ns.Adapters.Market.provider.name
local Market, PaceSource, Ledger = ns.Adapters.Market, ns.Adapters.Pace, ns.Adapters.Ledger

-- What a vendor pays for one of an item: the game's own price once it has the item's data (server hotfixes change it
-- before TiboCraftProfit's data), else the last one it gave (TiboCraftProfitDB.liveSell, kept while it differs from the data), else
-- the data's. 0: vendors don't buy it. Read only for cached items, so pricing a list asks the server for nothing.
local sellRead = {}
function ns.SellValue(itemID)
  local item = ns.Items[itemID]
  local cached = C_Item and C_Item.IsItemDataCachedByID
  if not sellRead[itemID] and cached and cached(itemID) and TiboCraftProfitDB then
    local getInfo = C_Item.GetItemInfo or GetItemInfo
    local ok, price = pcall(function() return select(11, getInfo(itemID)) end)
    if ok and type(price) == "number" then
      sellRead[itemID] = true
      TiboCraftProfitDB.liveSell = TiboCraftProfitDB.liveSell or {}
      TiboCraftProfitDB.liveSell[itemID] = (not item or price ~= item.v) and price or nil
    end
  end
  local live = TiboCraftProfitDB and TiboCraftProfitDB.liveSell and TiboCraftProfitDB.liveSell[itemID]
  return live or item and item.v or 0
end

local DisenchantBracket = {} -- itemID -> bracket, or false if it can't be disenchanted
for bracket, de in pairs(ns.Disenchant) do
  for _, itemID in ipairs(de.i) do DisenchantBracket[itemID] = bracket end
end
for _, itemID in ipairs(ns.NoDisenchant) do DisenchantBracket[itemID] = false end

local GetItemInfo = C_Item and C_Item.GetItemInfo or GetItemInfo
local GetItemInfoInstant = C_Item and C_Item.GetItemInfoInstant or GetItemInfoInstant
local ITEM_CLASS_WEAPON, ITEM_CLASS_ARMOR = 2, 4
-- The client data lacks many items (the server sends them), so match those by what the game
-- reports about them, and remember the answer. nil until the item is cached; the second value is
-- true in that case.
local function FindBracket(itemID)
  local known = DisenchantBracket[itemID]
  if known ~= nil then return known or nil end
  -- Only gear disenchants. The item class is in the client, so this needs no server request.
  local okInstant, _, _, _, _, _, instantClass = pcall(GetItemInfoInstant, itemID)
  if okInstant and instantClass and instantClass ~= ITEM_CLASS_WEAPON and instantClass ~= ITEM_CLASS_ARMOR then
    DisenchantBracket[itemID] = false
    return nil
  end
  local ok, _, _, quality, level, _, _, _, _, _, _, _, class = pcall(GetItemInfo, itemID)
  if not (ok and quality and level and class) then return nil, true end
  DisenchantBracket[itemID] = false
  for bracket, de in pairs(ns.Disenchant) do
    if de.c == class and de.q == quality and level >= de.lo and level <= de.hi then
      DisenchantBracket[itemID] = bracket
      return bracket
    end
  end
end

-- Enchanting skill needed to disenchant the item, or nil if unknown or not disenchantable.
function ns.DisenchantSkill(itemID)
  local bracket = FindBracket(itemID)
  return bracket and ns.Disenchant[bracket].s
end

-- Whether disenchanting the item gives the same material every time, or all but 1 in 100 (a rare crystal): no luck
-- in what it gives, only in how many. nil if unknown or not disenchantable.
function ns.DisenchantSure(itemID)
  local bracket = FindBracket(itemID)
  if not bracket then return nil end
  local results = ns.Disenchant[bracket].r
  for i = 2, #results, 4 do
    if results[i] >= 99 then return true end
  end
  return false
end

ns.ProfessionNames = {}
for _, recipe in pairs(ns.Recipes) do ns.ProfessionNames[recipe.p] = true end
ns.SecondaryProfessions = { Cooking = true, ["First Aid"] = true, Fishing = true }
-- The data's profession names by skill line ID (tools/build_recipes.py's PROFESSIONS), for what names a profession
-- by its skill line: SkillUp Forever's names are the client's, in its language (read in SkillUp 1.22.3's code,
-- with its entries' skillLineID; not tested in game).
ns.ProfessionLines = { [164] = "Blacksmithing", [165] = "Leatherworking", [171] = "Alchemy", [185] = "Cooking",
  [186] = "Mining", [197] = "Tailoring", [202] = "Engineering", [333] = "Enchanting", [129] = "First Aid" }
-- The game's Spanish profession names, as Questie's Localization/Translations/Professions.lua has them (the classic
-- esES client says Marroquinería and Costura where esMX says Peletería and Sastrería). Not seen in game.
local SPANISH = { Alquimia = "Alchemy", ["Herrería"] = "Blacksmithing", Cocina = "Cooking",
  Encantamiento = "Enchanting", ["Ingeniería"] = "Engineering", ["Primeros auxilios"] = "First Aid",
  ["Marroquinería"] = "Leatherworking", ["Peletería"] = "Leatherworking", ["Minería"] = "Mining",
  Costura = "Tailoring", ["Sastrería"] = "Tailoring" }
-- The data's name of the profession the game gives as `name` (English or Spanish) or skill line ID `skillLine`; nil
-- for any other skill.
function ns.Profession(name, skillLine)
  local key = ns.ProfessionLines[skillLine] or name and (ns.ProfessionNames[name] and name or SPANISH[name])
  return key and ns.ProfessionNames[key] and key or nil
end
-- A profession's name as the player's client writes it, from its English name in the data (Locale.lua).
local PROFESSION_TEXT = { Alchemy = L["Alchemy"], Blacksmithing = L["Blacksmithing"], Cooking = L["Cooking"],
  Enchanting = L["Enchanting"], Engineering = L["Engineering"], ["First Aid"] = L["First Aid"],
  Fishing = L["Fishing"], Leatherworking = L["Leatherworking"], Mining = L["Mining"], Tailoring = L["Tailoring"] }
function ns.ProfessionText(name) return PROFESSION_TEXT[name] or name end

-- Whether the profession makes anything that disenchants: the Disenchant tab offers only those.
function ns.MakesDisenchantable(profession)
  for _, recipe in pairs(ns.Recipes) do
    if recipe.p == profession and recipe.m and not recipe.x and ns.DisenchantSkill(recipe.m[1]) ~= nil then return true end
  end
  return false
end

-- This character's primary professions, as a set, e.g. { Tailoring = true, Enchanting = true }.
function ns.MainProfessions(any) -- with `any`, your other characters' too
  local set = {}
  for name in pairs(ns.ProfessionNames) do
    if ns.HasProfession(name, any) and not ns.SecondaryProfessions[name] then set[name] = true end
  end
  return set
end

local function AuctionPrice(itemID)
  local ok, price = pcall(Prices.Price, addonName, itemID)
  return ok and price or nil
end
-- What one of an item sells for on the auction house after the cut, as Sell: AH counts it (ns.Evaluate); nil
-- without an auction price.
function ns.AuctionNet(itemID)
  local price = AuctionPrice(itemID)
  return price and price * (1 - AH_CUT)
end

-- Whether the price addon has a price for any material: not before its first scan. Once true it stays.
local hasPrices
function ns.HasPrices()
  if hasPrices then return true end
  for _, recipe in pairs(ns.Recipes) do
    for i = 1, #(recipe.r or {}), 2 do
      if AuctionPrice(recipe.r[i]) then hasPrices = true return true end
    end
  end
  return false
end

-- Professions are matched by their English names, so only an English client's are read.
ns.EnglishClient = not GetLocale or GetLocale():sub(1, 2) == "en"

-- Days since the price addon last saw the item on the auction house (0: today); nil if never.
local function AuctionAge(itemID)
  local ok, age = pcall(Prices.Age, addonName, itemID)
  return ok and age or nil
end

-- Other addons TiboCraftProfit reads, by what they give (`use`): "pace" (sales and usual prices), "ledger" (your
-- trades), "crafting" (trainers, pattern sources, profession routes), "vendors" (where a vendor stands) and
-- "travel" (how long it takes to get there, and the way). Each is optional: without it, or switched off in Options (TiboCraftProfitDB.off[key], key: its addon's folder name),
-- TiboCraftProfit leaves out what it adds. The price addon isn't one: without it nothing has a price, and the window
-- says one is needed (UI.lua's ScanHint).
local function Addon(provider) return provider and provider.key, provider and provider.name end
local craftingKey, craftingName = Addon(Data.Registry.Pick("crafting"))
local vendorsKey, vendorsName = Addon(Data.Registry.Pick("vendors"))
local travelKey, travelName = Addon(Data.Registry.Pick("travel"))
ns.Integrations = {
  { use = "pace", key = PaceSource.provider.key, name = PaceSource.provider.name,
    features = L["Stock, usual price, Sell: Safe, how fast the suggested price sells, and the usual price in Recipes " ..
      "to resell"],
    installed = function() return Data.Registry.Ok(PaceSource.provider) end },
  { use = "ledger", key = Ledger.provider.key, name = Ledger.provider.name,
    features = L["Your last sale and return, what you paid for materials, the suggested price's cap, and the Flow " ..
      "tab's purchases and sales"],
    installed = function() return Data.Registry.Ok(Ledger.provider) end },
  { use = "crafting", key = craftingKey, name = craftingName,
    features = L["Trainer levels and fees TiboCraftProfit hasn't recorded, where classic patterns come from, and /tcp " ..
      "path"],
    installed = function() return Crafting.Ok() and Crafting.Supports("RecipeRequirement") end },
  { use = "vendors", key = vendorsKey, name = vendorsName,
    features = L["Which vendors sell a recipe, where they stand and which faction they serve, in Recipes to resell"],
    installed = function() return Vendors.Ok() end },
  { use = "travel", key = travelKey, name = travelName,
    features = L["How long each vendor takes to reach and a route through the ones you pick, in Recipes to resell"],
    installed = function() return Travel.Ok() end },
}
local integrations = {}
for _, integration in ipairs(ns.Integrations) do integrations[integration.use] = integration end
function ns.Installed(use) return integrations[use].installed() and true or false end
function ns.SwitchedOff(use) return TiboCraftProfitDB and TiboCraftProfitDB.off and TiboCraftProfitDB.off[integrations[use].key] == true end
function ns.Uses(use) return ns.Installed(use) and not ns.SwitchedOff(use) end

-- An item's sales row (TiboHub.Sales, optional), kept a minute: the list asks for it several times per recipe on
-- every redraw. nil without the sales addon or a row.
local paceRows, paceTime = {}, 0
local function PaceRow(itemID)
  if not ns.Uses("pace") then return nil end
  if time() - paceTime > 60 then paceRows, paceTime = {}, time() end
  if paceRows[itemID] == nil then paceRows[itemID] = PaceSource.Row(itemID) or false end
  return paceRows[itemID] or nil
end

-- How fast an item sells, from the sales addon: { listed, perDay, days, yours }, or nil without it or an estimate.
-- days: for what's listed plus `yours` (default 1; a batch's items) to sell (math.huge when none sell).
-- perDay is the sales addon's estimate from auctions gone between players' scans, so it's on the high side.
function ns.Pace(itemID, yours)
  local p = PaceRow(itemID)
  if not p or not p.perDay then return nil end
  local listed, perDay = p.listed or 0, p.perDay
  yours = yours or 1
  return { listed = listed, perDay = perDay, yours = yours, days = perDay > 0 and (listed + yours) / perDay or math.huge }
end

-- What an item usually goes for, from the sales addon: its median over 7 days, or 30 with TiboCraftProfitDB.usual30 (set in
-- Options), else the other. Also its price row and the days the median is over; nil without one.
function ns.UsualPrice(itemID)
  local p = PaceRow(itemID)
  if not p then return nil end
  local order = TiboCraftProfitDB.usual30 and { 30, 7 } or { 7, 30 }
  for _, days in ipairs(order) do
    local usual = p["median" .. days .. "d"]
    if usual and usual > 0 then return usual, p, days end
  end
end
-- How far over the usual price, in percent, an auction price counts as inflated ("^" in the list, red in recipe
-- details, Sell: Safe counts the vendor, and Best batch counts no more than it: UsualCap), set in Options.
ns.DEFAULT_HIGH_PRICE = 50
local function HighPrice() return 1 + (TiboCraftProfitDB.highPricePct or ns.DEFAULT_HIGH_PRICE) / 100 end

-- The days of stock where the Stock column's colors end: { fast, steady, slow }, set in Options.
ns.DEFAULT_PACE_DAYS = { 1, 3, 14 }
function ns.PaceDays() return TiboCraftProfitDB.paceDays or ns.DEFAULT_PACE_DAYS end
-- 1 fast, 2 steady, 3 slow, 4 barely sells.
ns.PaceNames = { L["sells fast"], L["sells steadily"], L["sells slowly"], L["barely sells"] }
ns.PaceColors = { "|cff40c040", "|cffffffff", "|cffffd100", "|cff808080" }
function ns.PaceTier(days)
  for i, limit in ipairs(ns.PaceDays()) do if days < limit then return i end end
  return 4
end

-- The sales addon's price Sell: Safe counts at most (TiboCraftProfitDB.safePrice, set in Options): "usual" (ns.UsualPrice, the
-- default), "lower" (the lower of the 7 and 30 day medians) or "low" (the lowest in 30 days). The third field is
-- how recipe details name it.
ns.SafePrices = { { "usual", L["Usual price"], L["its usual price"] },
  { "lower", L["Lower of 7 and 30 days"], L["the lower of its 7 and 30 day medians"] },
  { "low", L["Lowest in 30 days"], L["its lowest price in 30 days"] } }
function ns.SafePriceMode()
  local mode = TiboCraftProfitDB and TiboCraftProfitDB.safePrice
  for _, m in ipairs(ns.SafePrices) do if m[1] == mode then return mode, m end end
  return "usual", ns.SafePrices[1]
end

-- The sales addon's price an auction is listed at most at (ns.SafePrices); nil without one.
local function SafeCap(itemID)
  local usual, p = ns.UsualPrice(itemID)
  if not usual then return nil end
  local mode, cap = ns.SafePriceMode(), usual
  if mode == "lower" then
    for _, median in ipairs({ p.median7d or 0, p.median30d or 0 }) do
      if median > 0 then cap = math.min(cap, median) end
    end
  elseif mode == "low" and p.low30d and p.low30d > 0 then
    cap = math.min(cap, p.low30d)
  end
  return cap
end

-- The price to list a crafted item at, each, which Sell: Safe also counts: 1c under the lowest auction, capped at
-- the sales addon's price (SafeCap) and at 1c under your last return (the ledger addon) when that's under 7 days
-- old, unless you sold at that price or more since, or in the same mailbox visit (part of a lot sold). { price,
-- under (the auction price it undercuts; nil when capped), capBy ("usual" or "return"), floor (what selling to
-- vendors matches, before the cut), vendor = true when the price is under it }; nil without an auction price. It
-- doesn't price above the cheapest auction: the sales addon's sales a day count auctions relisted, too high to tell
-- how many cheaper ones go first.
function ns.SuggestedPrice(itemID)
  local low = AuctionPrice(itemID)
  if not low then return nil end
  local sell = ns.SellValue(itemID)
  local floor = sell > 0 and math.ceil(sell / (1 - AH_CUT)) or 1
  local price, under, capBy = math.max(1, low - 1), low, nil
  local cap = SafeCap(itemID)
  if cap and cap < price then price, under, capBy = math.floor(cap), nil, "usual" end
  local mine = ns.YourAuctions(itemID)
  local back = mine and mine.returned
  if back and back.price and time() - back.time < 7 * 86400 and back.price - 1 < price
    and not (mine.sold and mine.sold.time >= back.time - 600 and mine.sold.price >= back.price) then
    price, under, capBy = math.max(1, back.price - 1), nil, "return"
  end
  return { price = price, under = under, capBy = capBy, floor = floor, vendor = price < floor or nil }
end

-- What Sell: Safe counts an item at, each, before the cut: the suggested price, but only for an item that sells fast
-- (Stock, with the `yours` of it a batch makes, under the first limit); nil otherwise. The suggested price is capped at
-- the usual one, so an inflated auction price is counted at that instead.
local function SafePrice(itemID, price, yours)
  local usual, pace = ns.UsualPrice(itemID), ns.Pace(itemID, yours)
  if price and usual and pace and ns.PaceTier(pace.days) == 1 then
    local suggest = ns.SuggestedPrice(itemID)
    return suggest and suggest.price
  end
end

-- The deposit for an auction of `count` of an item, lost if it doesn't sell, and the hours it's for (the auction
-- addon's duration, Market.PostHours, else the middle one). This client's auction house charges 2.5% of the vendor
-- price an hour (checked in game).
local function Deposit(itemID, count, hours)
  if not hours then hours = Market.PostHours() or 8 end
  return ns.Items[itemID] and math.floor(ns.SellValue(itemID) * count * 0.025 * hours), hours
end

-- The evening in realm time, when most players are on: an auction that runs through it meets the most buyers. The
-- deposit is the same for every hour, so the best duration is the shortest that covers enough of an evening.
local EVENING, EVENING_HOURS = 19, 6
local function EveningOverlap(hour, hours)
  local n = 0
  for k = -1, 1 do
    local from = EVENING + 24 * k
    n = n + math.max(0, math.min(hour + hours, from + EVENING_HOURS) - math.max(hour, from))
  end
  return n
end
-- Hours to post for at `hour` (realm time, with fractions) for an item at Stock tier `tier`: the shortest duration
-- that runs through 2 hours of an evening for fast sellers, 4 for steady ones. nil for slow ones: none is safe.
function ns.PostHours(hour, tier)
  local need = tier == 1 and 2 or tier == 2 and 4
  if not need then return nil end
  for _, hours in ipairs({ 2, 8, 24 }) do
    if EveningOverlap(hour, hours) >= need then return hours end
  end
end
local function RealmHour()
  local h, m
  if GetGameTime then h, m = GetGameTime() end
  if not h then local t = date("*t"); h, m = t.hour, t.min end
  return h + m / 60
end

-- Your latest sale and return of each item over 90 days on this realm and faction, from the ledger addon's log
-- (TiboHub.Ledger), by item name: { sold = { price, time }, returned = { price, time, how }, bought = { count,
-- spent, price, time } (what you bought on the auction house, any of your characters: how many, for how much, and
-- the latest one's price) }, kept a minute, or until the ledger addon logs more (ns.FollowLedger); nil without the
-- ledger addon.
-- A return's log has no price: it's the posting it came back from, the oldest one of that item with some left after
-- the sales (matched by price) and earlier returns took theirs.
local AUCTION_EVENTS = { post = true, buy = true, sell = true, ["return"] = true }
local yours, yoursTime, ledgerFollowed = nil, 0, false

-- Where the ledger addon tells when it logs more (Ledger.OnChange), that drops what YourAuctions and the flow ledger
-- (ns.FlowChanged) keep and redraws the window. Asked on each read of the log until it answers true.
-- Not tested in game.
local function LedgerChanged()
  yours = nil
  if ns.FlowChanged then ns.FlowChanged() end -- Flow.lua loads after this file
  ns.Refresh()
end
function ns.FollowLedger()
  if ledgerFollowed then return end
  local ok, will = pcall(Ledger.OnChange, LedgerChanged)
  ledgerFollowed = ok and will or false
end

local function YourAuctions()
  if not ns.Uses("ledger") then return nil end
  ns.FollowLedger()
  if yours and time() - yoursTime < 60 then return yours end
  local since, events = time() - 90 * 86400, {}
  for _, e in ipairs(Ledger.Log(since)) do
    if AUCTION_EVENTS[e.kind] and e.name and e.t and (e.n or 0) > 0 then table.insert(events, e) end
  end
  table.sort(events, function(a, b) return a.t < b.t end)
  -- Takes `count` from the item's postings left, oldest first (only those at `price` when given); the first one.
  local function Take(posted, count, price)
    local first
    for _, lot in ipairs(posted) do
      if lot.left > 0 and (not price or lot.price and math.abs(lot.price - price) < 1) then
        first = first or lot
        local n = math.min(count, lot.left)
        lot.left, count = lot.left - n, count - n
        if count == 0 then break end
      end
    end
    return first
  end
  yours, yoursTime = {}, time()
  for _, e in ipairs(events) do
    local item = yours[e.name] or { posted = {} }
    yours[e.name] = item
    if e.kind == "post" then
      table.insert(item.posted, { price = e.money and e.money > 0 and e.money or nil, left = e.n })
    elseif e.kind == "buy" then
      local b = item.bought or { count = 0, spent = 0 }
      b.count, b.spent, b.price, b.time = b.count + e.n, b.spent + e.money, e.money / e.n, e.t
      item.bought = b
    elseif e.kind == "sell" then
      local price = e.money / e.n
      if not Take(item.posted, e.n, price) then Take(item.posted, e.n) end
      item.sold = { price = price, time = e.t }
    else
      local lot = Take(item.posted, e.n)
      item.returned = { price = lot and lot.price, time = e.t, how = e.how }
    end
  end
  return yours
end
function ns.YourAuctions(itemID)
  local all = YourAuctions()
  local name = GetItemInfo and GetItemInfo(itemID) or ns.ItemName(itemID)
  return all and all[name]
end

-- The latest full scan's patterns (SavePatternScan), for this realm and faction; nil before one.
local function PatternScan()
  return TiboCraftProfitDB and TiboCraftProfitDB.patternScan and TiboCraftProfitDB.patternScan[(GetRealmName() or "") .. "-" ..
    (UnitFactionGroup("player") or "")]
end

-- Whether one of a recipe's patterns is on the auction house: "listed" when it was in the auction addon's
-- latest full scan, "seen" when the price addon saw it before but not then, nil when never.
function ns.PatternState(spellID)
  local r, scan = ns.Recipes[spellID], PatternScan()
  local state
  for i = 1, r and r.ri and #r.ri or 0, 2 do
    if scan and scan.items[r.ri[i]] then return "listed" end
    if AuctionPrice(r.ri[i]) then state = "seen" end
  end
  return state
end

-- "45 min", "3 h", "2 days".
local function Ago(seconds)
  if seconds < 3600 then return string.format(L["%d min"], math.max(1, math.floor(seconds / 60))) end
  if seconds < 86400 then return string.format(L["%d h"], math.floor(seconds / 3600)) end
  local days = math.floor(seconds / 86400)
  return string.format(days == 1 and L["%d day"] or L["%d days"], days)
end

local function Recorded(section, key)
  return TiboCraftProfitDB and TiboCraftProfitDB[section] and TiboCraftProfitDB[section][key]
end

-- "unlimited", "limited" or nil.
function ns.VendorSupply(itemID)
  local item, seen = ns.Items[itemID], Recorded("merchant", itemID)
  if (item and item.vs) or (seen and not seen.limited) then return "unlimited" end
  if (item and item.vl) or seen then return "limited" end
end

-- Legacy perks, spent per character in its Legacy professions tree: Bartering (vendors' gold prices 5% lower per
-- rank, 2 at most) and Master Chef (see ns.Yield). The played character's ranks are read from the game and kept in
-- TiboCraftProfitCharDB.legacy = { bartering = n, masterChef = n }: the last reading stays when the game doesn't
-- answer (the traits may not be loaded yet at login). TiboCraftProfitDB.masterChef and .bartering, set by hand before
-- they were read, are no longer read. Tree 1187 (Constants.LegacyConsts.LEGACY_TREE_PROFESSIONS_ID,
-- as SkillUp Forever reads its Working Overtime node there, Core/Core.lua:378-414), nodes and their ranks from the
-- client's TraitNode tables for build 1.60.1.71346 (wago.tools). Not tested in game; to confirm:
-- /dump C_Traits.GetNodeInfo(C_Traits.GetConfigIDByTreeID(1187), 110286).activeRank (Bartering; 110289 Master Chef)
local LEGACY_TREE_PROFESSIONS = 1187
local LEGACY_PERKS = { bartering = { node = 110286, ranks = 2 }, masterChef = { node = 110289, ranks = 5 } }
ns.BARTERING_RANKS, ns.MASTER_CHEF_RANKS = LEGACY_PERKS.bartering.ranks, LEGACY_PERKS.masterChef.ranks
-- A perk's rank on the played character, 0 to its most; nil when the game doesn't answer.
local function ReadPerk(perk)
  local traits = C_Traits
  if not (type(traits) == "table" and traits.GetConfigIDByTreeID and traits.GetNodeInfo) then return nil end
  local ok, rank = pcall(function()
    local consts = type(Constants) == "table" and Constants.LegacyConsts
    local tree = type(consts) == "table" and consts.LEGACY_TREE_PROFESSIONS_ID or LEGACY_TREE_PROFESSIONS
    local configID = traits.GetConfigIDByTreeID(tree)
    local info = configID and traits.GetNodeInfo(configID, perk.node)
    if type(info) ~= "table" then return nil end
    local value, ranks = info.activeRank, info.maxRanks
    if type(issecretvalue) == "function" and (issecretvalue(value) or issecretvalue(ranks)) then return nil end
    if ranks == perk.ranks and type(value) == "number" and value >= 0 and value <= ranks and value % 1 == 0 then
      return value
    end
  end)
  return ok and rank or nil
end
-- Reads the played character's perks again; true when a rank changed.
function ns.ReadLegacy()
  if not TiboCraftProfitCharDB then return false end
  local saved, changed = TiboCraftProfitCharDB.legacy or {}, false
  for key, perk in pairs(LEGACY_PERKS) do
    local rank = ReadPerk(perk)
    if rank and rank ~= (saved[key] or 0) then saved[key], changed = rank > 0 and rank or nil, true end
  end
  TiboCraftProfitCharDB.legacy = next(saved) and saved or nil
  return changed
end
local function PerkRanks(key)
  local saved = TiboCraftProfitCharDB and TiboCraftProfitCharDB.legacy
  return saved and saved[key] or 0
end
function ns.BarteringRanks() return PerkRanks("bartering") end
-- What a vendor charges for something listed at `copper`, with Bartering.
local function VendorCost(copper)
  return copper and math.floor(copper * (1 - 0.05 * ns.BarteringRanks()) + 0.5)
end

-- Vendor materials cost their list price everywhere (reputation discounts aside; Bartering counted); everything
-- else is priced from the auction house. Returns price, "vendor" | "auction".
local function BuyPrice(itemID)
  if ns.VendorSupply(itemID) == "unlimited" then
    local item, seen = ns.Items[itemID], Recorded("merchant", itemID)
    return VendorCost((item and item.b > 0 and item.b) or (seen and seen.price)), "vendor"
  end
  return AuctionPrice(itemID), "auction"
end
ns.BuyPrice = BuyPrice

-- How materials the character can make are handled (Craft materials, on the window's advanced filter line), saved as
-- TiboCraftProfitDB.craftMode: "buy" (always bought, "Fastest"), "cheapest" (made when that costs less, the default) or
-- "goldh" (made when that gives more gold per hour of crafting, see ns.Evaluate and ns.Batch).
-- TiboCraftProfitDB.craftMaterials = false, from an earlier checkbox, counts as "buy".
-- With Gold to earn (ns.SetEarning), "goldh" counts as "cheapest": its batches buy what's quicker while that pays
-- more per hour, so the profit leaps when a bigger batch turns to making a material, and the fewest crafts that
-- reach the gold to earn could make twice that. Making what's cheaper reaches it in step.
local CRAFT_MODES = { buy = true, cheapest = true, goldh = true }
local earning = false
function ns.SetEarning(on) earning = on and true or false end
function ns.CraftSetting() -- the Craft materials setting itself, as the window shows it
  local mode = TiboCraftProfitDB and TiboCraftProfitDB.craftMode
  if CRAFT_MODES[mode] then return mode end
  if TiboCraftProfitDB and TiboCraftProfitDB.craftMaterials == false then return "buy" end
  return "cheapest"
end
function ns.CraftMode()
  local mode = ns.CraftSetting()
  return mode == "goldh" and earning and "cheapest" or mode
end

-- Whether materials the character can make may be made at all (any mode but "buy").
function ns.CraftMaterials() return ns.CraftMode() ~= "buy" end
-- The modes in menu order, with their labels (Options and the window's status line).
ns.CraftModes = { { "cheapest", L["Cheapest"] }, { "goldh", L["Best gold/h"] }, { "buy", L["Fastest"] } }

-- Whether the window shows disenchanting: the Disenchant tab, Disenchant from AH and the details'
-- disenchant lines. TiboCraftProfitDB.showDisenchant = false (Options) hides them; tooltips have their own setting.
function ns.ShowDisenchant() return not (TiboCraftProfitDB and TiboCraftProfitDB.showDisenchant == false) end

-- Item ID -> spell IDs of the recipes that make it.
local MadeBy = {}
for spellID, recipe in pairs(ns.Recipes) do
  if recipe.m and not recipe.x then
    MadeBy[recipe.m[1]] = MadeBy[recipe.m[1]] or {}
    table.insert(MadeBy[recipe.m[1]], spellID)
  end
end

-- A recipe's cast time in seconds, from the game's spell data; nil if the game doesn't say.
local castSeconds = {}
local function CastSeconds(spellID)
  if castSeconds[spellID] == nil then
    local ms
    if C_Spell and C_Spell.GetSpellInfo then
      local ok, info = pcall(C_Spell.GetSpellInfo, spellID)
      ms = ok and info and info.castTime
    elseif GetSpellInfo then
      local ok, _, _, _, castTime = pcall(GetSpellInfo, spellID)
      ms = ok and castTime
    end
    if not ms then return nil end
    castSeconds[spellID] = ms / 1000
  end
  return castSeconds[spellID]
end
ns.CastSeconds = CastSeconds

-- A material costs its buy price, or its crafting cost when the character knows a recipe for it
-- and that's cheaper (e.g. Bolt of Woolen Cloth from Wool Cloth), down any chain of crafts.
-- Returns price, "vendor" | "auction" | "crafted", and for "crafted" the recipe's spell ID.
-- `visiting` holds the items being priced further up, so recipe loops (essence conversions) end.
-- Master Chef, a Legacy perk: a cooking craft has a 10% chance per rank (5 at most) to make an extra result, counted
-- as one more item. Read from the character (ns.ReadLegacy).
function ns.MasterChefRanks() return PerkRanks("masterChef") end

-- The items a craft of a recipe makes on average.
function ns.Yield(recipe)
  return recipe.m[2] + (recipe.p == "Cooking" and ns.MasterChefRanks() * 0.1 or 0)
end

local ReagentPrice
local function MaterialsCost(spellID, visiting) -- per craft
  local recipe, cost = ns.Recipes[spellID], 0
  for i = 1, #recipe.r, 2 do
    local price = ReagentPrice(recipe.r[i], visiting)
    if not price then return nil end
    cost = cost + price * recipe.r[i + 1]
  end
  return cost
end
local function CraftCost(spellID, visiting) -- per item made
  local cost = MaterialsCost(spellID, visiting)
  return cost and cost / ns.Yield(ns.Recipes[spellID])
end
function ReagentPrice(itemID, visiting)
  local price, source = BuyPrice(itemID)
  local makers, craftedBy = MadeBy[itemID]
  if makers and ns.CraftMaterials() and not (visiting and visiting[itemID]) then
    visiting = visiting or {}
    visiting[itemID] = true
    for _, spellID in ipairs(makers) do
      if ns.IsKnown(spellID) then
        local cost = CraftCost(spellID, visiting)
        if cost and (not price or cost < price) then price, source, craftedBy = cost, "crafted", spellID end
      end
    end
    visiting[itemID] = nil
  end
  return price, source, craftedBy
end

-- How to craft an item, for tooltips: the cheapest recipe this character knows, else the cheapest
-- of any. nil if no recipe makes it. { spellID, known, cost (per item, nil if a reagent has no
-- price), profit (per item after the AH cut, nil without prices), reagents {itemID, count, price} per craft }
function ns.CraftInfo(itemID)
  local best
  for _, spellID in ipairs(MadeBy[itemID] or {}) do
    local known, cost = ns.IsKnown(spellID) == true, CraftCost(spellID, { [itemID] = true })
    -- Known beats unknown, priced beats unpriced, then cheaper wins.
    if not best or (known and not best.known)
      or (known == best.known and cost and (not best.cost or cost < best.cost)) then
      best = { spellID = spellID, known = known, cost = cost }
    end
  end
  if not best then return nil end
  local recipe, price = ns.Recipes[best.spellID], AuctionPrice(itemID)
  if price and best.cost then best.profit = price * (1 - AH_CUT) - best.cost end
  best.reagents = {}
  for i = 1, #recipe.r, 2 do
    table.insert(best.reagents, { itemID = recipe.r[i], count = recipe.r[i + 1], price = ReagentPrice(recipe.r[i]) })
  end
  return best
end

-- What SkillUpTrainer and SkillUpSources keep is dropped when SkillUp Forever says its answers changed (its
-- Subscribe), and an open /tcp path window drawn again (ns.PathChanged); without Subscribe they are kept for the
-- session. Asked on each read until followed: SkillUp makes its API at its own PLAYER_LOGIN, or later.
-- Not tested in game.
local skillUpTrainers, skillUpSources, craftingFollowed = {}, {}, false
function ns.FollowCrafting()
  if craftingFollowed or not (ns.Uses("crafting") and Crafting.Supports("Subscribe")) then return end
  local ok, unsubscribe = pcall(Crafting.Subscribe, function()
    skillUpTrainers, skillUpSources = {}, {}
    if ns.PathChanged then ns.PathChanged() end -- Path.lua loads after this file
  end)
  craftingFollowed = ok and type(unsubscribe) == "function"
end

-- A trainer's required skill and base fee for a recipe from SkillUp Forever (its public API, optional): { skill,
-- cost } like a recorded trainer, or nil without SkillUp or a trainer for it. Kept until SkillUp's answers change
-- (ns.FollowCrafting), except while SkillUp is still loading. It fills what TiboCraftProfit's data and trainer
-- visits don't have.
local function SkillUpTrainer(spellID)
  if not ns.Uses("crafting") then return nil end
  ns.FollowCrafting()
  if skillUpTrainers[spellID] == nil then
    local ok, req, reason = pcall(Crafting.RecipeRequirement, spellID)
    if not ok or reason == "loading" then return nil end
    skillUpTrainers[spellID] = type(req) == "table" and req.source == "trainer" and req.skill
      and { skill = req.skill, cost = req.trainerFee } or false
  end
  return skillUpTrainers[spellID] or nil
end

-- Where a recipe's pattern comes from, as lines like Zockify's ("Vendor: ...", "Drop: ...", "Quest: ...",
-- "World drop"): the recipe's own (r.w, from Zockify), else SkillUp Forever's RecipeSources (API minor 15, from
-- classic data, so it knows some classic patterns Zockify doesn't). Second value: true when from SkillUp. Cached
-- like SkillUpTrainer.
local function SkillUpSources(spellID)
  if not (ns.Uses("crafting") and Crafting.Supports("RecipeSources")) then return nil end
  ns.FollowCrafting()
  if skillUpSources[spellID] == nil then
    local ok, src, reason = pcall(Crafting.RecipeSources, spellID)
    if not ok or reason == "loading" then return nil end
    local lines = {}
    local function other(row) return row.usable == false and " (other faction)" or "" end
    for _, v in ipairs(type(src) == "table" and src.vendors or {}) do
      table.insert(lines, string.format("Vendor: %s%s%s", v.name, v.zone and (" (" .. v.zone .. ")") or "", other(v)))
    end
    for _, q in ipairs(type(src) == "table" and src.quests or {}) do
      table.insert(lines, string.format("Quest: %s%s", q.title, other(q)))
    end
    for _, d in ipairs(type(src) == "table" and src.drops or {}) do
      table.insert(lines, string.format("Drop: %s (%s%s)%s", d.zone or "?", d.name,
        d.chance and string.format(", %s%%", d.chance) or "", other(d)))
    end
    if type(src) == "table" and src.world then table.insert(lines, "World drop") end
    skillUpSources[spellID] = #lines > 0 and lines or false
  end
  return skillUpSources[spellID] or nil
end
function ns.PatternWhere(spellID)
  local recipe = ns.Recipes[spellID]
  if recipe.w then return recipe.w end
  local lines = recipe.ri and SkillUpSources(spellID)
  return lines, lines and true
end

-- An addon switched on or off in Options: forget what was read from it, and redraw.
function ns.IntegrationChanged()
  paceRows, paceTime, yours, skillUpTrainers, skillUpSources = {}, 0, nil, {}, {}
  ns.ForgetSellers()
  if ns.FlowChanged then ns.FlowChanged() end -- Flow.lua loads after this file
  ns.Refresh()
end

-- Lowest skill the recipe can be learned at, or nil if no trainer visit has recorded it.
function ns.LearnSkill(spellID)
  local recipe = ns.Recipes[spellID]
  local seen = Recorded("trainer", spellID) or not recipe.t and SkillUpTrainer(spellID)
  if seen and (not recipe.l or seen.skill < recipe.l) then return seen.skill end
  return recipe.l
end

-- Every way to learn the recipe, adding "trainer" once a trainer has been seen teaching it.
function ns.Sources(spellID)
  local recipe = ns.Recipes[spellID]
  local sources, hasTrainer = {}, false
  for _, source in ipairs(recipe.s) do
    if source == "trainer" then hasTrainer = true end
    table.insert(sources, source)
  end
  if not hasTrainer and (Recorded("trainer", spellID) or SkillUpTrainer(spellID)) then
    if sources[1] == "trainer_inferred" or sources[1] == "unknown" then sources = {} end
    table.insert(sources, "trainer")
  end
  return sources
end

local function TrainerSkill(spellID)
  local seen, recipe = Recorded("trainer", spellID), ns.Recipes[spellID]
  local skillUp = not (seen or recipe.t) and SkillUpTrainer(spellID)
  return seen and seen.skill or recipe.t or skillUp and skillUp.skill
end

-- Whether a trainer can teach this character the recipe: "now" when its skill reaches the trainer's
-- level, "later" when not yet; nil when no trainer teaches it, the level isn't known, or the character
-- doesn't have the profession. Second value: the trainer's level.
function ns.TrainerState(spellID)
  local hasTrainer = false
  for _, source in ipairs(ns.Sources(spellID)) do
    if source == "trainer" then hasTrainer = true end
  end
  local trainer, skill = hasTrainer and TrainerSkill(spellID), ns.SkillLevel(ns.Recipes[spellID].p)
  if not (trainer and skill) then return nil end
  return skill >= trainer and "now" or "later", trainer
end

function ns.ItemName(itemID)
  local item = ns.Items[itemID]
  return item and item.n or ("item:" .. itemID)
end
local ItemName = ns.ItemName

local GOLD = "|TInterface\\MoneyFrame\\UI-GoldIcon:0:0:2:0|t"
local SILVER = "|TInterface\\MoneyFrame\\UI-SilverIcon:0:0:2:0|t"
local COPPER = "|TInterface\\MoneyFrame\\UI-CopperIcon:0:0:2:0|t"
function ns.FormatMoney(copper)
  if not copper then return L["no price"] end
  local sign = copper < 0 and "-" or ""
  copper = math.floor(math.abs(copper) + 0.5)
  local g, s, c = math.floor(copper / 10000), math.floor(copper / 100) % 100, copper % 100
  if g > 0 then return string.format("%s%d%s %d%s %d%s", sign, g, GOLD, s, SILVER, c, COPPER) end
  if s > 0 then return string.format("%s%d%s %d%s", sign, s, SILVER, c, COPPER) end
  return string.format("%s%d%s", sign, c, COPPER)
end
local FormatMoney = ns.FormatMoney

-- Expected auction value (after the cut) of disenchanting one item. Returns value or nil if any
-- result has no price, the results as { itemID, chance, min, max, price }, and the unpriced item IDs.
-- Returns nil if the item can't be disenchanted.
-- With `safe`, each material as Sell: Safe counts it, for `count` items disenchanted: the auction house only while
-- what they give sells fast, at no more than its usual price (SafePrice), the vendor otherwise. Each outcome then
-- has `safe`, the price counted, and `to`, "auction" or "vendor".
function ns.DisenchantValue(itemID, safe, count)
  local bracket = FindBracket(itemID)
  if not bracket then return nil end
  local results = ns.Disenchant[bracket].r
  local value, outcomes, missing = 0, {}, {}
  for i = 1, #results, 4 do
    local matID, chance, low, high = results[i], results[i + 1], results[i + 2], results[i + 3]
    local price, each = AuctionPrice(matID), chance / 100 * (low + high) / 2
    local o = { itemID = matID, chance = chance, min = low, max = high, price = price }
    table.insert(outcomes, o)
    if safe then
      local ah = price and SafePrice(matID, price, each * (count or 1))
      o.safe, o.to = ah or ns.SellValue(matID), ah and "auction" or "vendor"
      value = value + each * (ah and ah * (1 - AH_CUT) or o.safe)
    elseif price then
      value = value + each * price * (1 - AH_CUT)
    else
      table.insert(missing, matID)
    end
  end
  return #missing == 0 and value or nil, outcomes, missing
end

-- Whether one of your characters can disenchant an item: the Enchanting it needs, and who has it (the best skill among
-- your characters; when it binds on pickup and so can't be passed on, among those who know `spellID`, the recipe that
-- makes it, Enchanting or not). Returns can, need, who (name, or nil), bop. Binding is read once the game has the item.
local DISENCHANT_SPELL = 13262
function ns.WhoDisenchants(itemID, spellID)
  local need = ns.DisenchantSkill(itemID)
  if not need then return false end
  local bop
  local cached = C_Item and C_Item.IsItemDataCachedByID
  if not cached or cached(itemID) then
    local ok, bind = pcall(function() return select(14, GetItemInfo(itemID)) end)
    bop = ok and bind == 1
  end
  local recipe = spellID and ns.Recipes[spellID]
  local who, best
  for name, entry in pairs(ns.AllCharacters()) do
    local skill = entry.skills and entry.skills.Enchanting
    if bop then -- only a crafter
      local known = recipe and entry.known and entry.known[recipe.p]
      skill = known and known[spellID] and (skill or 0) or nil
    end
    if skill and (not best or skill > best) then who, best = name, skill end
  end
  if not ns.MyName() then best = ns.SkillLevel("Enchanting") end -- before login: this character's
  return best ~= nil and best >= need, need, who, bop
end

-- The material disenchanting an item is worth most for, and how many of it a disenchant gives on average.
function ns.DisenchantMain(itemID)
  local _, outcomes = ns.DisenchantValue(itemID)
  local main, best, count
  for _, o in ipairs(outcomes or {}) do
    local each = o.chance / 100 * (o.min + o.max) / 2
    local worth = each * (o.price or 0)
    if not best or worth > best then main, best, count = o.itemID, worth, each end
  end
  return main, count
end

-- The seconds disenchanting a batch's items adds with Sell: Disenchant, from the game's cast time (3 s without it).
function ns.SellSeconds(e, crafts)
  if e.soldTo ~= "disenchant" then return 0 end
  return (CastSeconds(DISENCHANT_SPELL) or 3) * ns.Yield(e.recipe) * crafts
end

-- What a batch's sale depends on selling: the crafted item, or with Sell: Disenchant its main material. itemID, count.
function ns.SaleItem(e, crafts)
  local r = e.recipe
  if e.soldTo == "disenchant" then
    local main, each = ns.DisenchantMain(r.m[1])
    return main, each and each * ns.Yield(r) * crafts
  end
  return r.m[1], ns.Yield(r) * crafts
end

-- What one craft of a batch of `crafts` sells for with `sellTo` (see ns.Evaluate), and to whom: "auction", "vendor", or
-- "nothing" (0) when Sell: Safe counts neither; nil when it has no price. With Safe it depends on the batch: the
-- auction house counts only while the batch sells fast.
local function Sale(spellID, sellTo, crafts)
  local r = ns.Recipes[spellID]
  if not r.m then return nil end
  local itemID, count = r.m[1], ns.Yield(r)
  if sellTo == "disenchant" or sellTo == "desafe" then -- its materials sold, after the cut, whoever can disenchant it
    local value = ns.DisenchantValue(itemID, sellTo == "desafe", count * crafts)
    return value and value * count, value and "disenchant"
  end
  local price = AuctionPrice(itemID)
  local sell = ns.SellValue(itemID)
  local vendor = sell > 0 and sell * count or nil -- items with no sell price can't be vendored
  local ah = price and price * count * (1 - AH_CUT)
  if sellTo == "safe" then
    local safe = price and SafePrice(itemID, price, count * crafts)
    ah = safe and safe * count * (1 - AH_CUT)
  end
  if sellTo == "vendor" then return vendor, vendor and "vendor" end
  if (sellTo == "highest" or sellTo == "safe") and vendor and (not ah or vendor > ah) then return vendor, "vendor" end
  if ah then return ah, "auction" end
  if sellTo == "safe" then return 0, "nothing" end -- not safe on the auction house, and vendors don't buy it
end

-- Price out one recipe. Any field that depends on a missing price is nil, and the
-- item IDs without prices are listed in `missing`. `crafts` is the batch size for "goldh" mode. sellTo: "auction" (default), "vendor",
-- "highest" (whichever pays more) or "safe" (the auction house only for items that sell fast at a normal price,
-- and at no more than their usual price; else the vendor). revenue and profit are for that choice, soldTo says which it was ("auction",
-- "vendor", or "nothing" with Safe when neither counts); ahRevenue is always the auction house's.
function ns.Evaluate(spellID, sellTo, crafts)
  local recipe = ns.Recipes[spellID]
  if not recipe then return nil end
  local result = { spellID = spellID, recipe = recipe, missing = {}, reagents = {} }

  local cost = 0
  for i = 1, #recipe.r, 2 do
    local itemID, count = recipe.r[i], recipe.r[i + 1]
    local price, priceSource, craftedBy = ReagentPrice(itemID)
    table.insert(result.reagents,
      { itemID = itemID, count = count, price = price, priceSource = priceSource, craftedBy = craftedBy })
    if not price then
      table.insert(result.missing, itemID)
    elseif cost then
      cost = cost + price * count
    end
  end
  if #result.missing > 0 then cost = nil end
  result.cost = cost

  if recipe.m then
    local itemID, count = recipe.m[1], ns.Yield(recipe)
    local price = AuctionPrice(itemID)
    -- Items with no sell price can't be sold to vendors.
    local sell = ns.SellValue(itemID)
    result.vendorValue = sell > 0 and sell * count or nil
    if price then
      result.ahRevenue = price * count * (1 - AH_CUT)
      -- Selling to a vendor pays more than the auction house would.
      result.belowVendor = result.vendorValue ~= nil and result.ahRevenue < result.vendorValue
      -- How many times the usual price it's listed at, when that's HighPrice() or more: it may not sell.
      local usual = ns.UsualPrice(itemID)
      result.overUsual = usual and price > usual * HighPrice() and price / usual or nil
    end
    result.revenue, result.soldTo = Sale(spellID, sellTo, crafts or 1)
    if not result.revenue and sellTo ~= "vendor" then table.insert(result.missing, itemID) end
    -- Cost and Profit are per craft of the batch (ns.Batch), so they agree with Gold/h: its buy-or-make
    -- choices, whole crafts of the materials and the auctions it buys from (AuctionCost) included.
    do
      local batch = ns.Batch(spellID, crafts or 1)
      result.batch = batch
      if batch.cost then
        result.cost = batch.cost / (crafts or 1)
        for i, node in ipairs(batch.nodes) do
          local g = result.reagents[i]
          g.price, g.craftedBy, g.node = node.cost and node.cost / node.count, node.spellID, node
          g.priceSource = node.spellID and "crafted" or select(2, BuyPrice(node.itemID))
        end
      end
    end
    if result.revenue and result.cost then
      result.profit = result.revenue - result.cost
      -- Profit per copper spent on materials, in percent: the best use of a small budget.
      if result.cost > 0 then result.margin = result.profit / result.cost * 100 end
    end
    -- Crafting to disenchant: each made item is disenchanted separately.
    local deValue, outcomes = ns.DisenchantValue(itemID, sellTo == "desafe", count * (crafts or 1))
    result.disenchant = outcomes
    if deValue then
      result.deValue = deValue * count
      if result.cost then result.deProfit = result.deValue - result.cost end
    end
  end
  return result
end

-- Market depth: every auction of each material, kept from the auction addon's full scans (Market.OnFullScan) and
-- from item searches (the addon itself saves only the lowest price), so a batch's materials cost what buying
-- that many would. TiboCraftProfitDB.market["realm-faction"] = { time, items = { [itemID] = rungs } }, where
-- rungs is { unit price, count, unit price, count, ..., t = when seen } by price, cheapest first. Without full
-- scans prices are the lowest ones.
local materials, market = {}, nil
for _, recipe in pairs(ns.Recipes) do
  for i = 1, #recipe.r, 2 do materials[recipe.r[i]] = true end
end

local function MarketKey()
  return (GetRealmName() or "") .. "-" .. (UnitFactionGroup("player") or "")
end

-- Full scan entries -> { [itemID] = rungs }, materials only. Each entry holds the auction's
-- GetAuctionItemInfo (legacy auction house) or GetReplicateItemInfo values, which share indexes.
local function Rungs(entries)
  local counts = {}
  for _, entry in ipairs(entries) do
    local info = type(entry) == "table" and (entry.replicateInfo or entry.auctionInfo)
    info = type(info) == "table" and info
    local itemID, count, buyout = info and info[17], info and info[3], info and info[10]
    if materials[itemID] and type(count) == "number" and count > 0 and type(buyout) == "number" and buyout > 0
      and ns.VendorSupply(itemID) ~= "unlimited" then
      local price = math.ceil(buyout / count)
      counts[itemID] = counts[itemID] or {}
      counts[itemID][price] = (counts[itemID][price] or 0) + count
    end
  end
  local byItem, now = {}, time()
  for itemID, byPrice in pairs(counts) do
    local prices, rungs = {}, { t = now }
    for price in pairs(byPrice) do table.insert(prices, price) end
    table.sort(prices)
    for _, price in ipairs(prices) do
      table.insert(rungs, price)
      table.insert(rungs, byPrice[price])
    end
    byItem[itemID] = rungs
  end
  return byItem
end

local function SaveMarket(items)
  market = { time = time(), items = items }
  TiboCraftProfitDB.market = TiboCraftProfitDB.market or {}
  TiboCraftProfitDB.market[MarketKey()] = market
end

-- Options: how many materials have auctions kept for this realm and faction, and forgetting them.
function ns.MarketCount()
  local n = 0
  for _ in pairs(market and market.items or {}) do n = n + 1 end
  return n
end
function ns.ForgetMarket()
  market = nil
  if TiboCraftProfitDB.market then TiboCraftProfitDB.market[MarketKey()] = nil end
  ns.Refresh()
end

-- A full scan sees every auction, so it replaces what was kept. Only the full scan that reads every
-- auction fires this (Market.OnFullScan); the fast one sees only each item's lowest price and total.
-- Which patterns (recipe items) were on the auction house in the auction addon's latest full scan, of either
-- kind, per realm and faction: TiboCraftProfitDB.patternScan[MarketKey()] = { time, items = { [itemID] = true } }.
-- Entries are auctions (auctionInfo/replicateInfo, item ID at 17) or browse results (itemKey).
local patternItems
-- Every recipe item, as a set: item ID -> the recipe it teaches (its lowest spell ID).
function ns.PatternItems()
  if not patternItems then
    patternItems = {}
    for spellID, r in pairs(ns.Recipes) do
      for i = 1, r.ri and #r.ri or 0, 2 do
        patternItems[r.ri[i]] = math.min(spellID, patternItems[r.ri[i]] or spellID)
      end
    end
  end
  return patternItems
end
local function SavePatternScan(entries)
  local patternItems = ns.PatternItems()
  local present = {}
  for _, entry in ipairs(entries) do
    if type(entry) == "table" then
      local info = entry.replicateInfo or entry.auctionInfo
      local itemID = type(info) == "table" and info[17] or type(entry.itemKey) == "table" and entry.itemKey.itemID
      if patternItems[itemID] then present[itemID] = true end
    end
  end
  TiboCraftProfitDB.patternScan = TiboCraftProfitDB.patternScan or {}
  TiboCraftProfitDB.patternScan[MarketKey()] = { time = time(), items = present }
end

local function OnFullScan(rawFullScan)
  SaveMarket(Rungs(rawFullScan))
  SavePatternScan(rawFullScan)
  ns.Refresh()
end

-- The auction addon's quick full scan (browse results, no single auctions) on the modern auction house.
local function OnQuickScan(rawScan)
  SavePatternScan(rawScan)
  ns.Refresh()
end

-- A commodity search (selecting an item in the auction addon's search results, or the selling tab) lists the
-- item's auctions by unit price, cheapest first. When not all have loaded, its rungs replace the kept ones
-- up to its dearest price (where loading may stop partway) and the kept ones above that stay.
local function OnCommoditySearch(itemID)
  if not (materials[itemID] and ns.VendorSupply(itemID) ~= "unlimited") then return end
  local rungs = { t = time() }
  for i = 1, C_AuctionHouse.GetNumCommoditySearchResults(itemID) do
    local info = C_AuctionHouse.GetCommoditySearchResultInfo(itemID, i)
    if info and info.unitPrice and info.unitPrice > 0 and info.quantity and info.quantity > 0 then
      if rungs[#rungs - 1] == info.unitPrice then
        rungs[#rungs] = rungs[#rungs] + info.quantity
      else
        table.insert(rungs, info.unitPrice)
        table.insert(rungs, info.quantity)
      end
    end
  end
  if #rungs == 0 then return end
  if not market then SaveMarket({}) end
  local old = market.items[itemID]
  if old and not C_AuctionHouse.HasFullCommoditySearchResults(itemID) then
    local top = rungs[#rungs - 1]
    for i = 1, #old, 2 do
      if old[i] == top then
        rungs[#rungs] = math.max(rungs[#rungs], old[i + 1])
      elseif old[i] > top then
        table.insert(rungs, old[i])
        table.insert(rungs, old[i + 1])
      end
    end
  end
  market.items[itemID], market.time = rungs, time()
  ns.Refresh()
end

-- Material scan: searches materials one at a time through the auction addon's search queue (Market.SearchItem),
-- so each one's auctions reach OnCommoditySearch, as if selected there. scan = { items, index, token } while
-- running; a material whose results don't arrive within SEARCH_TIMEOUT seconds is skipped.
local SEARCH_TIMEOUT = 10
local scan, auctionHouseOpen = nil, false

function ns.CanScanMaterials()
  return auctionHouseOpen and Market.CanSearchItem()
end

-- Materials searched so far and how many in all, or nil when not scanning.
function ns.MaterialScanProgress()
  if scan then return scan.index, #scan.items end
end

function ns.StopMaterialScan()
  scan = nil
  ns.Refresh()
end

local function NextSearch()
  if not scan then return end
  scan.index = scan.index + 1
  local itemID = scan.items[scan.index]
  if not (itemID and ns.CanScanMaterials()) then return ns.StopMaterialScan() end
  local token = {}
  scan.token = token
  Market.SearchItem(itemID)
  C_Timer.After(SEARCH_TIMEOUT, function()
    if scan and scan.token == token then NextSearch() end
  end)
  ns.Refresh()
end

-- The material scan's current search got an answer: search the next material. Deferred, so the auction addon
-- handles the same event first; once per search, whichever answer comes first.
local function Searched(itemID)
  if not (scan and scan.items[scan.index] == itemID) then return end
  local token = scan.token
  C_Timer.After(0, function()
    if scan and scan.token == token then NextSearch() end
  end)
end

-- Searches the auction materials of these recipes, and of the recipes making their materials when
-- materials may be made, skipping unlimited vendor items and items with no auction price
-- (TiboCraftProfit only uses auctions next to that price, see Ladder).
function ns.ScanMaterials(spellIDs)
  local items, seen = {}, {}
  local function Add(spellID)
    local recipe = ns.Recipes[spellID]
    for i = 1, #recipe.r, 2 do
      local itemID = recipe.r[i]
      if not seen[itemID] then
        seen[itemID] = true
        if ns.VendorSupply(itemID) ~= "unlimited" and AuctionPrice(itemID) then table.insert(items, itemID) end
        if ns.CraftMaterials() then
          for _, maker in ipairs(MadeBy[itemID] or {}) do Add(maker) end
        end
      end
    end
  end
  for _, spellID in ipairs(spellIDs) do Add(spellID) end
  scan = { items = items, index = 0 }
  NextSearch()
end

function ns.WatchMarket()
  market = TiboCraftProfitDB.market and TiboCraftProfitDB.market[MarketKey()]
  -- Errors here must not break the auction addon's own handling of the scan.
  local function Safely(handler)
    return function(data)
      local ok, err = pcall(handler, data)
      if not ok then geterrorhandler()(err) end
    end
  end
  Market.OnFullScan(Safely(OnFullScan))
  Market.OnQuickScan(Safely(OnQuickScan))
  if C_AuctionHouse and C_AuctionHouse.GetCommoditySearchResultInfo then
    local onSearch, events = Safely(OnCommoditySearch), CreateFrame("Frame")
    for _, event in ipairs({ "COMMODITY_SEARCH_RESULTS_UPDATED", "COMMODITY_SEARCH_RESULTS_ADDED",
      "ITEM_SEARCH_RESULTS_UPDATED" }) do
      pcall(events.RegisterEvent, events, event)
    end
    -- The material scan moves on as soon as the server answers its search, even with no auctions: the auction addon
    -- may search an empty answer again and never say it's done, which left the scan waiting SEARCH_TIMEOUT.
    events:SetScript("OnEvent", function(_, event, arg)
      if type(arg) == "number" then onSearch(arg) end
      if event == "COMMODITY_SEARCH_RESULTS_UPDATED" then Searched(arg) end
      if event == "ITEM_SEARCH_RESULTS_UPDATED" and type(arg) == "table" then Searched(arg.itemID) end
    end)
  end
  -- Material scan: also the next search once the auction addon has any search's results (one the player starts
  -- replaces ours).
  Market.OnSearchResults(function()
    if scan then Searched(scan.items[scan.index]) end
  end)
  local house = CreateFrame("Frame")
  for _, event in ipairs({ "AUCTION_HOUSE_SHOW", "AUCTION_HOUSE_CLOSED" }) do pcall(house.RegisterEvent, house, event) end
  house:SetScript("OnEvent", function(_, event)
    auctionHouseOpen = event == "AUCTION_HOUSE_SHOW"
    if not auctionHouseOpen then scan = nil end
    ns.Refresh()
  end)
end

-- An item's kept rungs and the index of the first one to use. When the price addon has done a full scan
-- since they were seen, its lowest price is newer, so rungs below it are gone (sold or expired).
-- nil when nothing's kept.
local function Ladder(itemID)
  local rungs = market and market.items[itemID]
  local low = rungs and AuctionPrice(itemID)
  if not low then return nil end
  local fresh = (rungs.t or 0) >= Prices.LastScan()
  for i = 1, #rungs, 2 do
    if fresh or rungs[i] >= low then return rungs, i end
  end
end

-- What buying `count` of an auction item costs once `from` have been bought for the same batch: its
-- auctions cheapest first (part of the last stack, pro rata), anything past them at the dearest
-- price seen. Without kept auctions, the lowest price for all of them.
local function AuctionCost(itemID, from, count)
  local rungs, first = Ladder(itemID)
  if not rungs then
    local price = AuctionPrice(itemID)
    return price and price * count
  end
  local cost, finish, seen = 0, from + count, 0
  for i = first, #rungs, 2 do
    local price, n = rungs[i], rungs[i + 1]
    local lo, hi = math.max(from, seen), math.min(finish, seen + n)
    if hi > lo then cost = cost + (hi - lo) * price end
    seen = seen + n
    if seen >= finish then return cost end
  end
  return cost + (finish - math.max(from, seen)) * rungs[#rungs - 1]
end

-- How many of an item are listed: the kept auctions' total, else the last price scan's count
-- (its highest that day, Prices.Listed), or nil if unknown.
function ns.Listed(itemID)
  local rungs, first = Ladder(itemID)
  if rungs then
    local count = 0
    for i = first, #rungs, 2 do count = count + rungs[i + 1] end
    return count
  end
  return Prices.Listed(itemID)
end

-- Cheapest way to get `count` of an item: buy it, or make it with a known recipe. Unlike
-- ReagentPrice's per-item price, this counts whole crafts: 3 Bronze Bars take 2 smelts (4 bars),
-- which can cost more than buying 3. Returns { cost, buys = { { itemID, count, vendor }, ... },
-- casts = { [spellID] = crafts }, seconds, node }; node is the choice as a tree, { itemID, count,
-- cost, and when made spellID, times (crafts) and children (the materials' nodes) }; cost is nil when a price is missing, and then crafting
-- is only chosen over an unpriced purchase. seconds is the casting it takes (nil if a cast time is
-- unknown), plus SwitchSeconds() per recipe; with `lambda` > 0 (copper per second) the time counts
-- as cost when choosing, as in ReagentPrice. Auction buys cost AuctionCost after `used` (item ID ->
-- count already bought for the batch), which the chosen plan's buys are added to.
-- Picking a recipe and starting its queue; queued casts follow each other. TiboCraftProfitDB.switchSeconds (Options).
local function SwitchSeconds() return TiboCraftProfitDB and TiboCraftProfitDB.switchSeconds or 5 end
local function Plan(itemID, count, visiting, lambda, used)
  local price, source = BuyPrice(itemID)
  if source == "auction" and price then price = AuctionCost(itemID, used[itemID] or 0, count) / count end
  local best = { cost = price and price * count, casts = {}, seconds = 0,
    buys = { { itemID = itemID, count = count, vendor = source == "vendor" } } }
  best.node = { itemID = itemID, count = count, cost = best.cost }
  local bestScore = best.cost
  local makers = MadeBy[itemID]
  if makers and ns.CraftMaterials() and not visiting[itemID] then
    visiting[itemID] = true
    for _, spellID in ipairs(makers) do
      if ns.IsKnown(spellID) then
        local recipe, buys, before = ns.Recipes[spellID], {}, {}
        for id, n in pairs(used) do before[id] = n end
        local times, cost = math.ceil(count / ns.Yield(recipe)), 0
        local casts, cast, children = { [spellID] = times }, CastSeconds(spellID), {}
        local seconds = cast and cast * times + SwitchSeconds()
        for i = 1, #recipe.r, 2 do
          local sub = Plan(recipe.r[i], recipe.r[i + 1] * times, visiting, lambda, used)
          cost = cost and sub.cost and cost + sub.cost
          seconds = seconds and sub.seconds and seconds + sub.seconds
          for _, b in ipairs(sub.buys) do table.insert(buys, b) end
          for id, n in pairs(sub.casts) do casts[id] = (casts[id] or 0) + n end
          table.insert(children, sub.node)
        end
        local score = cost and cost + ((lambda or 0) > 0 and seconds and lambda * seconds or 0)
        if cost and (not bestScore or score < bestScore) then
          best, bestScore = { cost = cost, buys = buys, casts = casts, seconds = seconds,
            node = { itemID = itemID, count = count, cost = cost, spellID = spellID, times = times, children = children } }, score
        end
        for id in pairs(used) do used[id] = before[id] end -- undo this option's buys
      end
    end
    visiting[itemID] = nil
  end
  for _, b in ipairs(best.buys) do used[b.itemID] = (used[b.itemID] or 0) + b.count end
  return best
end

-- `crafts` crafts of a recipe made as one batch, making materials where that's cheaper for the
-- amount needed (see Plan), or in "goldh" mode where that gives more gold per hour for the batch,
-- at the least one craft sells for (PlanRevenue): { cost, seconds, auction, vendor, short, nodes }. auction and vendor list
-- { itemID, count } to buy, in the order first needed; short lists auction materials needing more
-- than were listed, as { itemID, count, listed }; nodes has Plan's tree for each material, in order. seconds counts every cast (the recipe's and the
-- materials') plus SwitchSeconds() for each recipe used. cost or seconds is nil when a price or a
-- cast time is missing.
local function BuildBatch(spellID, crafts, lambda)
  local recipe, cost, casts = ns.Recipes[spellID], 0, { [spellID] = crafts }
  local byItem, auction, vendor, short, nodes, used = {}, {}, {}, {}, {}, {}
  for i = 1, #recipe.r, 2 do
    local plan = Plan(recipe.r[i], recipe.r[i + 1] * crafts, {}, lambda, used)
    table.insert(nodes, plan.node)
    cost = cost and plan.cost and cost + plan.cost
    for id, n in pairs(plan.casts) do casts[id] = (casts[id] or 0) + n end
    for _, b in ipairs(plan.buys) do
      local entry = byItem[b.itemID]
      if not entry then
        entry = { itemID = b.itemID, count = 0 }
        byItem[b.itemID] = entry
        table.insert(b.vendor and vendor or auction, entry)
      end
      entry.count = entry.count + b.count
    end
  end
  for _, m in ipairs(auction) do
    local listed = ns.Listed(m.itemID)
    if listed and m.count > listed then table.insert(short, { itemID = m.itemID, count = m.count, listed = listed }) end
  end
  local seconds = 0
  for id, n in pairs(casts) do
    local cast = CastSeconds(id)
    seconds = seconds and cast and seconds + cast * n + SwitchSeconds()
  end
  return { cost = cost, seconds = seconds, auction = auction, vendor = vendor, short = short, nodes = nodes }
end
-- What one craft of a batch of `crafts` sells for at the least, for "goldh" to plan with: the suggested price after
-- the cut (the lowest any Sell counts on the auction house) or a vendor's, and nothing when Sell: Safe would count
-- neither (it doesn't sell fast and vendors don't buy it). The same whichever Sell is chosen, so Sell changes only what
-- a batch is sold for, never how its materials are made. At the least, because a faster, dearer plan that pays more per
-- hour at one price pays more at any higher one: so whatever Sell is chosen, "goldh" never gives less gold per hour
-- than "cheapest".
local function PlanRevenue(spellID, crafts)
  local r = ns.Recipes[spellID]
  if not r.m then return nil end
  local itemID, count = r.m[1], ns.Yield(r)
  local suggest = ns.SuggestedPrice(itemID)
  local ah = suggest and suggest.price * count * (1 - AH_CUT)
  local sell = ns.SellValue(itemID)
  local vendor = sell > 0 and sell * count
  if not vendor and not SafePrice(itemID, AuctionPrice(itemID), count * crafts) then return 0 end
  return (ah or vendor) and math.min(ah or vendor, vendor or ah)
end
function ns.Batch(spellID, crafts)
  local batch = BuildBatch(spellID, crafts, 0)
  -- "goldh": charge time at the batch's rate and re-plan while the rate improves.
  local revenue = ns.CraftMode() == "goldh" and PlanRevenue(spellID, crafts)
  if revenue and batch.cost and batch.seconds and batch.seconds > 0 then
    local rate = (revenue * crafts - batch.cost) / batch.seconds
    for _ = 1, 5 do
      if rate <= 0 then break end
      local nextBatch = BuildBatch(spellID, crafts, rate)
      if not (nextBatch.cost and nextBatch.seconds and nextBatch.seconds > 0) then break end
      local nextRate = (revenue * crafts - nextBatch.cost) / nextBatch.seconds
      if nextRate <= rate + 1e-9 then break end
      batch, rate = nextBatch, nextRate
    end
  end
  return batch
end

-- Profit per hour of crafting for a batch of `crafts` (see ns.Batch), given what one craft sells
-- for. nil when the revenue, a price or a cast time is missing. `batch` reuses one already built.
function ns.PerHour(spellID, crafts, revenue, batch, extra) -- extra: seconds selling takes (ns.SellSeconds)
  batch = batch or ns.Batch(spellID, crafts)
  if not (revenue and batch.cost and batch.seconds and batch.seconds > 0) then return nil, batch end
  return (revenue * crafts - batch.cost) * 3600 / (batch.seconds + (extra or 0)), batch
end

-- What to buy for `crafts` crafts of a recipe: the auction house and vendor lists of ns.Batch.
function ns.Materials(spellID, crafts)
  local batch = ns.Batch(spellID, crafts)
  return batch.auction, batch.vendor
end

-- Lines warning about auction materials a batch needs more of than were listed (ns.Batch's short).
function ns.ShortLines(short)
  local lines = {}
  for _, s in ipairs(short) do
    table.insert(lines, string.format(L["|cffff4040Only %d %s listed in your last scan; this needs %d.|r"],
      s.listed, ns.ItemName(s.itemID), s.count))
  end
  return lines
end

-- Replaces the auction addon's shopping list "TiboCraftProfit" (Market.MakeList), one for every recipe so that they
-- don't pile up, with the auction house materials
-- for `crafts` crafts (see ns.Batch; `revenue` as there). Returns the lines that say what it did and what to buy from vendors. The crafted item
-- goes last with no quantity: searching the list then refreshes its price too, since the addon
-- saves what its searches find. With `disenchant` (the Disenchant tab), so does what it disenchants into.
-- "Indur 20, Khamul 4" from ns.Owned's counts by character, with first names.
local function OwnedBy(by)
  local parts = {}
  for name, count in pairs(by) do table.insert(parts, (name:match("^(%S+)") or name) .. " " .. count) end
  table.sort(parts)
  return table.concat(parts, ", ")
end
ns.OwnedBy = OwnedBy

function ns.CreateShoppingList(spellID, crafts, disenchant)
  local batch = ns.Batch(spellID, crafts)
  local auction, vendor = batch.auction, batch.vendor
  local recipe = ns.Recipes[spellID]
  local name = "TiboCraftProfit"
  local function Names(list)
    local parts = {}
    for _, m in ipairs(list) do table.insert(parts, m.count .. "x " .. ns.ItemName(m.itemID)) end
    return table.concat(parts, ", ")
  end
  -- What you already hold (ns.Owned, as Options has it) comes off: the costs stay at market prices.
  local have = {}
  local function ToBuy(list)
    local left = {}
    for _, m in ipairs(list) do
      local owned, by = ns.Owned(m.itemID)
      if owned > 0 then
        table.insert(have, string.format("%dx %s (%s)", math.min(owned, m.count), ns.ItemName(m.itemID), OwnedBy(by)))
      end
      if m.count > owned then table.insert(left, { itemID = m.itemID, count = m.count - owned }) end
    end
    return left
  end
  auction, vendor = ToBuy(auction), ToBuy(vendor)
  local terms, listed = {}, {}
  for _, m in ipairs(auction) do
    listed[m.itemID] = true
    table.insert(terms, Market.SearchTerm(ns.ItemName(m.itemID), m.count))
  end
  local gives = {} -- names of what it disenchants into, less the ones the list buys anyway
  if recipe.m then
    table.insert(terms, Market.SearchTerm(ns.ItemName(recipe.m[1])))
    for _, o in ipairs(disenchant and select(2, ns.DisenchantValue(recipe.m[1])) or {}) do
      if not listed[o.itemID] then
        table.insert(gives, ns.ItemName(o.itemID))
        table.insert(terms, Market.SearchTerm(ns.ItemName(o.itemID)))
      end
    end
  end
  if #terms > 0 then Market.MakeList(name, terms) end
  local said = {}
  local function Say(text, ...) table.insert(said, string.format(text, ...)) end
  if #auction > 0 then
    Say(crafts == 1 and L["%s list \"%s\" for %d craft of %s: %s"] or L["%s list \"%s\" for %d crafts of %s: %s"],
      Market.name, name, crafts, recipe.n, Names(auction))
  else
    Say(L["%s needs nothing from the auction house."], recipe.n)
  end
  if recipe.m and #gives > 0 then
    Say(L["The list also searches %s and what it disenchants into (%s), to refresh their prices."],
      ns.ItemName(recipe.m[1]), table.concat(gives, ", "))
  elseif recipe.m then
    Say(L["The list also searches %s, to refresh its price."], ns.ItemName(recipe.m[1]))
  end
  if #vendor > 0 then Say(L["From vendors: %s"], Names(vendor)) end
  if #have > 0 then Say(L["You already have: %s"], table.concat(have, ", ")) end
  for _, line in ipairs(ns.ShortLines(batch.short)) do table.insert(said, line) end
  return said
end

-- The auction addon's shopping lists this addon made: CreateShoppingList's, and those of when each recipe had its own,
-- "TiboCraftProfit: <recipe>" and, under its old name, "Profit: <recipe>".
function ns.OwnLists()
  local own = {}
  for _, name in ipairs(Market.Has("deleteLists") and Market.ListNames() or {}) do
    if name == "TiboCraftProfit" or name:find("^TiboCraftProfit: ") or name:find("^Profit: ") then table.insert(own, name) end
  end
  return own
end

function ns.DeleteOwnLists()
  for _, name in ipairs(ns.OwnLists()) do Market.DeleteList(name) end
end

-- Skill color of a recipe at this character's current skill: "red" (can't learn yet), "orange",
-- "yellow", "green", "grey", or nil when the skill or the recipe's ranges aren't known.
ns.ColorCodes = { red = "ffff4040", orange = "ffff8040", yellow = "ffffff00", green = "ff40c040", grey = "ff808080" }
-- With `skill`, at another character's skill, for a recipe they know.
function ns.Color(spellID, skill)
  local recipe, other = ns.Recipes[spellID], skill ~= nil
  skill = skill or ns.SkillLevel(recipe.p)
  if not skill then return nil end
  local learn = ns.LearnSkill(spellID)
  if learn and skill < learn and not other and not ns.IsKnown(spellID) then return "red" end
  local yellow, grey = recipe.y, recipe.g
  if not (yellow and grey) then return nil end
  if skill < yellow then return "orange" end
  if skill < (yellow + grey) / 2 then return "yellow" end
  if skill < grey then return "green" end
  return "grey"
end

-- Can this character learn it now? true, false, or nil when the learn level isn't recorded.
function ns.CanLearn(spellID)
  local skill, learn = ns.SkillLevel(ns.Recipes[spellID].p), ns.LearnSkill(spellID)
  if not (skill and learn) then return nil end
  return skill >= learn
end

-- A trainer teaches it (or probably does: "trainer_inferred").
local function Taught(spellID)
  for _, source in ipairs(ns.Sources(spellID)) do
    if source == "trainer" or source == "trainer_inferred" then return true end
  end
  return false
end

-- A pattern of the recipe is on sale: a vendor's, or in the auction addon's latest full scan.
local function PatternSold(spellID)
  local r, scan = ns.Recipes[spellID], PatternScan()
  for i = 1, r.ri and #r.ri or 0, 2 do
    local itemID = r.ri[i]
    if ns.VendorSupply(itemID) or scan and scan.items[itemID] then return true end
  end
  return false
end

-- The same, to a character with the profession.
local function Trainable(spellID) return ns.SkillLevel(ns.Recipes[spellID].p) ~= nil and Taught(spellID) end
local function PatternOnSale(spellID) return ns.SkillLevel(ns.Recipes[spellID].p) ~= nil and PatternSold(spellID) end

-- Whether the character's skill is enough to learn it. With no learn level recorded, only once its skill reaches
-- the recipe's yellow level, which is never below the learn level.
local function LearnableNow(spellID)
  local can = ns.CanLearn(spellID)
  if can ~= nil then return can end
  local recipe = ns.Recipes[spellID]
  local skill = ns.SkillLevel(recipe.p)
  return skill ~= nil and recipe.y ~= nil and skill >= recipe.y
end

-- Recipes to rank, each with its evaluation. Filters:
--   "mine"  (default, for /tcp top) this character's professions: known recipes plus ones learnable now,
--           including ones whose learn level hasn't been recorded (learnable = nil)
--   "known" known recipes only
--   "available" known recipes plus ones you can learn now, in the character's professions: taught by
--           a trainer (or probably, "trainer_inferred"), or with a pattern on sale: sold by a vendor, or in
--           the auction addon's latest full scan (PatternScan), that the character's skill can learn (LearnableNow).
--   "favorites" this character's favorite recipes
--   "all"   every recipe
-- `profession` is one profession's name, a set of names (see ns.MainProfessions), or nil for all.
-- Recipes that make no item (enchants) or look unobtainable (data issues) are left out.
-- Grey recipes are kept: they can still be profitable.
-- `sellTo` is passed to ns.Evaluate.
-- How many crafts make a batch for a budget or a profit goal (`amount` copper), at the batch's own
-- prices (ns.Batch: auctions bought cheapest first, whole crafts of the materials): "spend", the most
-- whose materials cost at most `amount`; "earn", the fewest whose profit reaches it. When none does,
-- nil and why: "price" (a price is missing), "budget" (one craft costs more), "max" (it takes more than
-- MAX_CRAFTS), "market" (dearer auctions eat the profit first), "loss" (no batch makes a profit), "slow" (with Sell:
-- Safe, a batch big enough doesn't sell fast and loses at the vendor's price) or "listed"
-- (the last scan listed too few of a material; the third value is the most crafts it has them for). A batch
-- never needs more of a material than was listed (ns.Batch's short).
-- Searches from the per-craft estimate. Answers are kept while one craft's sale and cost stay the same
-- (the price addon doesn't announce every price it saves) and until ns.ClearCraftsCache (auctions seen).
local MAX_CRAFTS = 999
ns.MAX_CRAFTS = MAX_CRAFTS
local craftsCache, stepsCache = {}, {}
function ns.ClearCraftsCache() craftsCache, stepsCache = {}, {} end
local CraftsFor
function ns.CraftsFor(spellID, sellTo, mode, amount)
  if mode == "best" then -- the size with the most profit (ns.BatchSteps)
    local steps = ns.BatchSteps(spellID, sellTo)
    if not steps then return nil, "price" end
    return steps.best, steps.why, steps.why == "listed" and 0 or nil
  end
  local one = ns.Evaluate(spellID, sellTo, 1)
  local key = table.concat({ spellID, sellTo or "", mode, amount, ns.CraftMode(), one.revenue or "",
    one.cost or "" }, ":")
  -- What one craft of n sells for: with Safe it can drop to the vendor's as the batch grows too big to sell fast.
  local function Revenue(n) return (Sale(spellID, sellTo, n)) end
  if craftsCache[key] == nil then craftsCache[key] = { CraftsFor(spellID, mode, amount, Revenue) } end
  return craftsCache[key][1], craftsCache[key][2], craftsCache[key][3]
end
function CraftsFor(spellID, mode, amount, Revenue)
  if mode == "earn" and not Revenue(1) then return nil, "price" end
  local batches = {}
  local function Batch(n)
    if not batches[n] then batches[n] = ns.Batch(spellID, n) end
    return batches[n]
  end
  local function Cost(n) return Batch(n).cost end
  local function Listed(n) return #Batch(n).short == 0 end -- enough of every material listed for n crafts
  local function Fits(n)
    local cost = Cost(n)
    if not cost or not Listed(n) then return false end
    if mode == "spend" then return cost <= amount end
    return (Revenue(n) or 0) * n - cost >= amount
  end
  -- The most crafts the listed materials allow, between lo (enough) and hi (too few).
  local function MostListed(lo, hi)
    while hi - lo > 1 do
      local mid = math.floor((lo + hi) / 2)
      if Listed(mid) then lo = mid else hi = mid end
    end
    return lo
  end
  -- Binary search between lo and hi, where Fits(lo) ~= Fits(hi): the last n that fits when spending,
  -- the first when earning.
  local function Between(lo, hi)
    while hi - lo > 1 do
      local mid = math.floor((lo + hi) / 2)
      if Fits(mid) == (mode == "spend") then lo = mid else hi = mid end
    end
    return mode == "spend" and lo or hi
  end
  local one = Cost(1)
  if not one then return nil, "price" end
  if not Listed(1) then return nil, "listed", 0 end
  if mode == "spend" then
    if not Fits(1) then return nil, "budget" end
    local n = math.max(1, math.min(MAX_CRAFTS, math.floor(amount / math.max(one, 1))))
    if not Fits(n) then return Between(1, n) end
    while n < MAX_CRAFTS do -- whole crafts can make more fit than the estimate
      local bigger = math.min(MAX_CRAFTS, n * 2)
      if not Fits(bigger) then return Between(n, bigger) end
      n = bigger
    end
    return n
  end
  if Fits(1) then return 1 end
  -- With Safe, a craft's price drops to the vendor's once the batch is too big to sell fast, so the profit can fall as
  -- the batch grows. Drop(lo, hi): the biggest size from lo below hi still sold at lo's price, when hi's is lower.
  local function Drop(lo, hi)
    local first = Revenue(lo) or 0
    if (Revenue(hi) or 0) >= first then return nil end
    while hi - lo > 1 do
      local mid = math.floor((lo + hi) / 2)
      if (Revenue(mid) or 0) >= first then lo = mid else hi = mid end
    end
    return lo
  end
  local each = Revenue(1) - one
  local lo, n = 1, each > 0 and math.max(2, math.min(MAX_CRAFTS, math.ceil(amount / each))) or 2
  local gained = each > 0 -- some batch tried makes a profit
  while not Fits(n) do -- dearer auctions can make it take more than the estimate, or never get there
    local cost = Cost(n)
    if not cost then return nil, "price" end
    if not Listed(n) then -- the listed materials run out first: the most they allow, if that gets there
      local most = MostListed(lo, n)
      if Fits(most) then return Between(lo, most) end
      return nil, "listed", most
    end
    local profit = (Revenue(n) or 0) * n - cost
    gained = gained or profit > 0
    -- Past a few crafts, whole crafts of the materials no longer lower the cost per craft, and
    -- dearer auctions only raise it: losing money now means never getting there.
    if n >= 8 and profit <= 0 then
      local drop = Drop(lo, n) -- a smaller batch that still sells fast may get there
      if drop and Fits(drop) then return Between(lo, drop) end
      return nil, drop and "slow" or gained and "market" or "loss"
    end
    if n >= MAX_CRAFTS then return nil, "max" end
    lo, n = n, math.min(MAX_CRAFTS, n * 2)
  end
  local drop = Drop(lo, n) -- the fewest is below the drop if any size there gets there: Between needs it monotonic
  if drop and Fits(drop) then return Between(lo, drop) end
  return Between(drop or lo, n)
end

-- Batch sizes from the market depth: where buying more gets dearer, and the size that makes the most profit (the
-- "Best batch" mode). The cost per craft changes only where an auction material's cheaper auctions run out (Ladder's
-- rungs), and only rises with the batch, so within sizes selling at one price the best is the last rung end whose
-- crafts still cost less than they sell for: a binary search over every rung end, not a few sizes. One craft's sale
-- only falls with the batch (Sell: Safe drops to the vendor's past what sells fast), so the sizes split where it
-- falls and each part is searched. Sales on the auction house (the crafted item, or with Sell: Disenchant its main
-- material) are capped at what sells in the Stock's "steady" days (ns.PaceDays()[2], with the sales addon). Returns
-- { best, why, cap = { crafts, by }, paceItem, steps }, or nil for a recipe that makes no item. steps (only with
-- `rows`, for the details): up to MAX_ROWS of { from, to, each (what those crafts cost each), revenue (one craft's
-- sale), profit (the batch's, at `to`), jump = { itemID, from, to } (a material's price rising there) }, through the
-- best and one more. why, when there's no best: "price", "listed", "loss", "thin", "gold", "pace" (not one craft
-- sells in those days), "high" (it only pays at today's price, well over the usual one) or "flat" (no material gets
-- dearer with the batch: only their lowest auction is known, or vendors sell them). cap.by: "listed" (the last
-- scan's materials), "pace" or "max". An auction price well over the usual one (HighPrice, sales addon) may not
-- hold for a batch, so the sale counts no more than that: `counted` is then { sale, today }, one craft's, and
-- `revenue(n)` is what one craft of n counts for.
local MAX_ROWS = 8
-- How much dearer one more craft can get at once before Best batch stops buying, in percent (set in Options).
ns.DEFAULT_JUMP_PCT = 10
function ns.JumpPct() return TiboCraftProfitDB.jumpPct or ns.DEFAULT_JUMP_PCT end
-- The least margin, in percent of its cost, the next craft must still make (Options); it must also keep a share of
-- the first craft's (KeepMarginPct), so buying stops well before the last craft barely pays.
ns.DEFAULT_MIN_MARGIN = 10
function ns.MinMarginPct() return TiboCraftProfitDB.minMarginPct or ns.DEFAULT_MIN_MARGIN end
-- The share of the first craft's margin, in percent, the next craft must keep (Options).
ns.DEFAULT_KEEP_MARGIN = 50
function ns.KeepMarginPct() return TiboCraftProfitDB.keepMarginPct or ns.DEFAULT_KEEP_MARGIN end
-- The character's gold, in copper; nil where the game can't say.
function ns.Money()
  local ok, money = pcall(GetMoney)
  return ok and type(money) == "number" and money or nil
end
-- Where one more craft first costs JumpPct more than the one before: { crafts (the last before it), itemID, from, to
-- (the material that rose most, its price before and after), pct }, or nil. A craft's cost is one craft's, with each
-- auction material at the price of the auction its last unit comes from. `list`: the sizes, ascending, which include
-- every size just past a rung, so the cost only changes at them.
local function FirstJump(one, list)
  local mats, fixed = {}, one.cost
  for _, m in ipairs(one.auction) do
    local rungs, first = Ladder(m.itemID)
    if rungs then
      table.insert(mats, { itemID = m.itemID, count = m.count, rungs = rungs, at = first, seen = rungs[first + 1] })
      fixed = fixed - m.count * rungs[first]
    end
  end
  if #mats == 0 then return nil end
  local limit, prevLevel, prevN = 1 + ns.JumpPct() / 100
  for _, n in ipairs(list) do
    local level = fixed
    for _, m in ipairs(mats) do
      m.before = m.rungs[m.at]
      while m.seen < n * m.count and m.at + 2 < #m.rungs do
        m.at = m.at + 2
        m.seen = m.seen + m.rungs[m.at + 1]
      end
      level = level + m.count * m.rungs[m.at]
    end
    if prevLevel and level > prevLevel * limit then
      local jump = { crafts = prevN, pct = math.floor((level / prevLevel - 1) * 100 + 0.5) }
      local most = 0
      for _, m in ipairs(mats) do
        local rise = m.count * (m.rungs[m.at] - m.before)
        if rise > most then most, jump.itemID, jump.from, jump.to = rise, m.itemID, m.before, m.rungs[m.at] end
      end
      return jump
    end
    prevLevel, prevN = level, n
  end
end

-- An auction price, at most HighPrice over the item's usual one (the sales addon).
local function UsualCap(itemID, price)
  local usual = ns.UsualPrice(itemID)
  return usual and math.min(price, usual * HighPrice()) or price
end

local function BestBatch(spellID, sellTo, one, rev1, soldTo)
  local r = ns.Recipes[spellID]
  local result = { steps = {} }
  if not (one.cost and rev1) then result.why = "price" return result end
  if #one.short > 0 then result.why = "listed" return result end
  local limit, by = MAX_CRAFTS, "max"
  local sizes, jumps, deep = { [1] = true }, {}, false
  for _, m in ipairs(one.auction) do
    local listed = ns.Listed(m.itemID)
    if listed and math.floor(listed / m.count) < limit then limit, by = math.floor(listed / m.count), "listed" end
    local rungs, first = Ladder(m.itemID)
    if rungs then
      deep = true
      local seen = 0
      for i = first, #rungs - 2, 2 do
        seen = seen + rungs[i + 1]
        local at = math.floor(seen / m.count) -- the crafts this rung and the cheaper ones last
        if at >= MAX_CRAFTS then break end
        if at >= 1 then
          sizes[at] = true
          if rungs[i + 2] > rungs[i] and not jumps[at] then
            jumps[at] = { itemID = m.itemID, from = rungs[i], to = rungs[i + 2] }
          end
        end
        sizes[at + 1] = true
      end
    end
  end
  -- Sold on the auction house without Safe (with Safe the sale falls to the vendor's by itself): no more than sells in
  -- the steady days, after what's listed (as ns.PaceTier counts).
  local saleItem, perCraft = r.m[1], ns.Yield(r)
  if soldTo == "disenchant" then
    local main, each = ns.DisenchantMain(r.m[1])
    saleItem, perCraft = main, each and each * perCraft
  end
  local pace = saleItem and perCraft and perCraft > 0 and ns.Pace(saleItem)
  -- Sold on the auction house with no sales data: nothing says how many sell (the details say so).
  result.blind = not pace and (soldTo == "auction" or soldTo == "disenchant")
  if pace and (soldTo == "auction" or soldTo == "disenchant") and sellTo ~= "safe" and sellTo ~= "desafe" then
    local n = pace.perDay > 0 and math.ceil((pace.perDay * ns.PaceDays()[2] - pace.listed) / perCraft) - 1 or 0
    result.paceItem = soldTo == "disenchant" and saleItem or nil
    if n < 1 then result.why = "pace" return result end
    if n < limit then limit, by = n, "pace" end
  end
  result.cap = { crafts = limit, by = by }
  -- The share of an auction sale counted (Safe caps its own), and the vendor's where Highest would take it instead.
  local keep, floor = 1, 0
  if sellTo == "disenchant" then
    local value, outcomes = ns.DisenchantValue(r.m[1])
    local capped = 0
    for _, o in ipairs(outcomes) do
      capped = capped + o.chance / 100 * (o.min + o.max) / 2 * UsualCap(o.itemID, o.price) * (1 - AH_CUT)
    end
    if value > 0 then keep = capped / value end
  elseif soldTo == "auction" and sellTo ~= "safe" then
    local price = AuctionPrice(r.m[1])
    keep = UsualCap(r.m[1], price) / price
    if sellTo == "highest" then floor = ns.SellValue(r.m[1]) * ns.Yield(r) end
  end
  local function Revenue(n) return math.max((Sale(spellID, sellTo, n) or 0) * keep, floor) end
  result.revenue = Revenue
  local today = rev1
  rev1 = Revenue(1)
  if rev1 < today then result.counted = { sale = rev1, today = today } end
  -- Where one craft's sale falls: the last size of each price, found by bisection.
  local n, ends = 1, {}
  while n <= limit do
    local rev, lo, hi = Revenue(n), n, limit
    if Revenue(hi) < rev then
      while hi - lo > 1 do
        local mid = math.floor((lo + hi) / 2)
        if Revenue(mid) >= rev then lo = mid else hi = mid end
      end
    else
      lo = hi
    end
    sizes[n], sizes[lo], ends[lo] = true, true, true
    n = lo + 1
  end
  local list = {}
  for s in pairs(sizes) do if s <= limit then table.insert(list, s) end end
  table.sort(list)
  result.sizes, result.jumps = list, jumps
  -- Stop buying before the first big jump in what a craft costs.
  local jump = FirstJump(one, list)
  local search = list
  if jump then
    result.jump, search = jump, {}
    for _, s in ipairs(list) do if s <= jump.crafts then table.insert(search, s) end end
  end
  local batches = {}
  local function Cost(s)
    batches[s] = batches[s] or ns.Batch(spellID, s)
    return #batches[s].short == 0 and batches[s].cost or nil
  end
  -- The margin each further craft needs: the share of the first's kept, at least the least set.
  local least = ns.MinMarginPct() / 100
  local firstMargin = one.cost > 0 and (rev1 - one.cost) / one.cost or math.huge
  result.firstMargin, result.need = firstMargin, math.max(least, firstMargin * ns.KeepMarginPct() / 100)
  if firstMargin < least then
    -- "high": it would pay at today's price; else as today's price has it
    result.why = today >= one.cost * (1 + least) and "high" or today > one.cost and "thin" or "loss"
    return result
  end
  local most = 1 / (1 + result.need) -- the dearest a craft may cost, as a share of what it sells for
  local bestProfit
  local list = search
  local i = 1
  while i <= #list do
    local rev = Revenue(list[i])
    if rev <= 0 then break end
    local j = i -- this price's last size
    while j < #list and not ends[list[j]] do j = j + 1 end
    -- The last size whose crafts since the size before still make the margin needed.
    local function Pays(k)
      local hi, lo = Cost(list[k]), k > 1 and Cost(list[k - 1]) or 0
      -- a hair over, so crafts costing the same as the first still pay when all of its margin must be kept
      return hi and lo and (hi - lo) / (list[k] - (k > 1 and list[k - 1] or 0)) <= rev * most * (1 + 1e-9)
    end
    if i > 1 and not Pays(i) then break end -- a lower sale from here on: no further crafts pay
    local a, b = i, j
    while a < b do
      local mid = math.ceil((a + b) / 2)
      if Pays(mid) then a = mid else b = mid - 1 end
    end
    local cost = Cost(list[a])
    local profit = cost and rev * list[a] - cost
    if profit and profit > 0 and (not bestProfit or profit > bestProfit) then result.best, bestProfit = list[a], profit end
    i = j + 1
  end
  -- No more than the character's gold buys.
  local money = ns.Money()
  if result.best and money and Cost(result.best) > money then
    if Cost(1) > money then result.best, result.why = nil, "gold" return result end
    local lo, hi = 1, result.best
    while hi - lo > 1 do
      local mid = math.floor((lo + hi) / 2)
      if Cost(mid) <= money then lo = mid else hi = mid end
    end
    result.best, result.stop = lo, "gold"
    local sizes = {} -- the details' table lists it too (its own copy: `list` may be this table)
    for _, s in ipairs(result.sizes) do if s ~= lo then table.insert(sizes, s) end end
    table.insert(sizes, lo)
    table.sort(sizes)
    result.sizes = sizes
  end
  if not deep and by ~= "pace" then result.best, result.why, result.stop = nil, "flat", nil
  elseif not result.best then result.why = "loss"
  elseif not result.stop then
    result.stop = jump and result.best == jump.crafts and "jump" or result.best == limit and by or "margin"
  end
  if result.stop == "margin" then -- the next size's margin, for the details
    for k, s in ipairs(list) do
      if s == result.best and list[k + 1] then
        local hi, lo = Cost(list[k + 1]), Cost(s)
        local each = hi and lo and (hi - lo) / (list[k + 1] - s)
        local rev = Revenue(list[k + 1])
        result.nextMargin = each and each > 0 and (rev - each) / each
      end
    end
  end
  return result
end

-- The details' rows: sizes through the best and the one after it (or the first few without a best), spread over them.
local function BatchRows(spellID, result)
  local list, rows = result.sizes, {}
  local top = math.min(#list, MAX_ROWS - 1) -- the best's index, else the first few
  for k, s in ipairs(list) do if s == result.best then top = k end end
  local picks, seen = {}, {}
  local function Pick(k) if not seen[k] then seen[k] = true table.insert(picks, k) end end
  for k = 1, MAX_ROWS - 1 do Pick(math.max(1, math.floor(top * k / (MAX_ROWS - 1)))) end
  Pick(math.min(#list, top + 1))
  local prevN, prevCost = 0, 0
  for _, k in ipairs(picks) do
    local n = list[k]
    local batch = ns.Batch(spellID, n)
    if not batch.cost or #batch.short > 0 then break end
    local revenue = result.revenue(n)
    local profit = revenue * n - batch.cost
    local step = { from = prevN + 1, to = n, each = (batch.cost - prevCost) / (n - prevN), revenue = revenue,
      profit = profit, jump = result.jumps[prevN] }
    local prev = rows[#rows]
    -- Rows alike are one, but not past the best: its row ends at it.
    if prev and not step.jump and math.abs(prev.each - step.each) < 1 and prev.revenue == revenue
      and prev.to ~= result.best then
      prev.to, prev.profit = n, profit
    else
      table.insert(rows, step)
    end
    prevN, prevCost = n, batch.cost
  end
  return rows
end

function ns.BatchSteps(spellID, sellTo, rows)
  local r = ns.Recipes[spellID]
  if not (r and r.m) then return nil end
  local one, rev1, soldTo = ns.Batch(spellID, 1), Sale(spellID, sellTo, 1)
  local key = table.concat({ spellID, sellTo or "", ns.CraftMode(), ns.JumpPct(), ns.MinMarginPct(), ns.KeepMarginPct(),
    math.floor((ns.Money() or 0) / 10000), rev1 or "", one.cost or "" }, ":")
  local result = stepsCache[key]
  if not result then
    result = BestBatch(spellID, sellTo, one, rev1, soldTo)
    stepsCache[key] = result
  end
  if rows and result.sizes and not result.rows then result.rows, result.steps = true, BatchRows(spellID, result) end
  return result
end

-- With `crafts`, each row also gets perHour, short and seconds for a batch of that many (see ns.PerHour).
-- `crafts` may instead be { mode = "spend" | "earn", amount = copper }: each row's batch is then
-- ns.CraftsFor's, in e.crafts (nil when none fits, with why in e.noBatch; the row is priced for 1 craft,
-- without a batch). A set number of crafts the listed materials can't supply has no batch either
-- (e.noBatch "listed"); e.mostCrafts is then how many they can.
function ns.Rank(filter, profession, search, sellTo, crafts)
  filter = filter or "mine"
  search = search and search ~= "" and search:lower() or nil
  local rows = {}
  for spellID, recipe in pairs(ns.Recipes) do
    local include = recipe.m and not recipe.x
      and (not profession or recipe.p == profession or (type(profession) == "table" and profession[recipe.p]))
      and (not search or recipe.n:lower():find(search, 1, true))
      -- the Disenchant tab lists only what disenchants
      and (sellTo ~= "disenchant" and sellTo ~= "desafe" or ns.DisenchantSkill(recipe.m[1]) ~= nil)
    if include and filter ~= "all" then
      local known = ns.IsKnown(spellID)
      if filter == "known" then
        include = known
      elseif filter == "characters" then
        include = known or ns.KnownByOther(spellID) ~= nil
      elseif filter == "favorites" then
        include = ns.IsFavorite(spellID)
      elseif filter == "available" then
        include = known or (Trainable(spellID) or PatternOnSale(spellID)) and LearnableNow(spellID)
      else
        include = ns.SkillLevel(recipe.p) ~= nil and (known or ns.CanLearn(spellID) ~= false)
      end
    end
    if include then
      local n = crafts
      local why, most
      if type(crafts) == "table" then n, why, most = ns.CraftsFor(spellID, sellTo, crafts.mode, crafts.amount) end
      local e = ns.Evaluate(spellID, sellTo, n or 1)
      e.known, e.canLearn, e.color = ns.IsKnown(spellID), ns.CanLearn(spellID), ns.Color(spellID)
      if filter == "characters" and not e.known then -- another character's: who, at their skill
        local skill
        e.crafter, skill = ns.KnownByOther(spellID)
        e.color = ns.Color(spellID, skill)
      end
      e.key, e.name, e.crafts, e.noBatch, e.mostCrafts = spellID, recipe.n, n, why, most
      if sellTo == "disenchant" or sellTo == "desafe" then -- the Disenchant tab's Enchanting column
        e.deCan, e.enchanting, e.deWho, e.deBop = ns.WhoDisenchants(recipe.m[1], spellID)
      end
      e.confidence = recipe.m and ns.Confidence(spellID, e, n or 1, sellTo)
      local saleItem, saleCount = recipe.m and ns.SaleItem(e, n or 1)
      local pace = saleItem and ns.Pace(saleItem, saleCount)
      e.stock = pace and pace.days
      if n then
        local batch
        e.perHour, batch = ns.PerHour(spellID, n, e.revenue, e.batch, ns.SellSeconds(e, n))
        e.short, e.seconds = #batch.short > 0, batch.seconds and batch.seconds + ns.SellSeconds(e, n)
        if e.short then -- a set number of crafts (ns.CraftsFor's batches never run short)
          e.crafts, e.noBatch, e.perHour, e.mostCrafts = nil, "listed", nil, n
          for _, s in ipairs(batch.short) do e.mostCrafts = math.min(e.mostCrafts, math.floor(s.listed * n / s.count)) end
        end
      end
      table.insert(rows, e)
    end
  end
  return rows
end

-- Disenchant from AH lists only gear the price addon saw today: it keeps an item's price after its auctions are gone.
local function SeenToday(itemID) return AuctionAge(itemID) == 0 end

-- Item IDs the price addon has prices for (Prices.ItemIds), else, when its data can't be read that way, every item
-- in our data. Second value: true if from the price addon.
local function PricedItemIDs()
  local ids = Prices.ItemIds()
  if ids then return ids, true end
  local ids = {}
  for _, de in pairs(ns.Disenchant) do
    for _, itemID in ipairs(de.i) do table.insert(ids, itemID) end
  end
  return ids, false
end

-- Items not loaded yet are requested once; GET_ITEM_INFO_RECEIVED refreshes the window.
local requested = {}
local function RequestItem(itemID)
  if requested[itemID] or not (C_Item and C_Item.RequestLoadItemDataByID) then return end
  requested[itemID] = true
  pcall(C_Item.RequestLoadItemDataByID, itemID)
end

-- Names are kept once the game has given them: it drops data of items it hasn't used lately, and a name
-- would turn back into "item:<id>" on the next redraw.
local itemNames = {}
function ns.ItemDisplayName(itemID)
  if itemNames[itemID] then return itemNames[itemID] end
  local ok, name = pcall(GetItemInfo, itemID)
  if ok and name then itemNames[itemID] = name return name end
  return ns.ItemName(itemID)
end

-- Materials SkillUp Forever's Enchanting route still needs (more than you hold), as a set: its API's reagents for the
-- route to the targets on its route page. Empty without SkillUp or an Enchanting route.
local function RouteNeeds()
  local needs = {}
  if not (ns.Uses("crafting") and Crafting.Supports("Professions")) then return needs end
  local ok, list = pcall(Crafting.Professions, { steps = 1, recipes = 1 })
  for _, entry in ipairs(ok and type(list) == "table" and list or {}) do
    if ns.ProfessionLines[entry.skillLineID] == "Enchanting" then
      for _, reagent in ipairs(entry.reagents or {}) do
        if (reagent.need or 0) > (reagent.have or 0) then needs[reagent.itemID] = true end
      end
    end
  end
  return needs
end

-- Gear on the auction house worth more disenchanted than it costs, for an enchanter. Each row:
-- { key, itemID, name, cost (auction price), deValue, profit, skill, gives }. gives: what it disenchants into, by
-- name, in green what SkillUp Forever's Enchanting route still needs (RouteNeeds). Leaves out items needing
-- more Enchanting skill than the character has; their count is the second value.
function ns.DisenchantDeals(search)
  search = search and search ~= "" and search:lower() or nil
  local enchanting = ns.SkillLevel("Enchanting") or 0
  local rows, tooHigh, needs = {}, 0, RouteNeeds()
  for _, itemID in ipairs((PricedItemIDs())) do
    local bracket, loading
    if SeenToday(itemID) then bracket, loading = FindBracket(itemID) end
    if loading then RequestItem(itemID) end
    local price = bracket and AuctionPrice(itemID)
    local deValue, outcomes
    if price then deValue, outcomes = ns.DisenchantValue(itemID) end
    if deValue and deValue > price then
      local skill = ns.Disenchant[bracket].s
      local name = ns.ItemDisplayName(itemID)
      if skill and skill > enchanting then
        tooHigh = tooHigh + 1
      elseif not search or name:lower():find(search, 1, true) then
        local gives = {}
        for _, o in ipairs(outcomes) do
          local mat = ItemName(o.itemID)
          table.insert(gives, needs[o.itemID] and ("|cff40c040" .. mat .. "|r") or mat)
        end
        table.insert(rows, { key = "item:" .. itemID, itemID = itemID, name = name, cost = price, deValue = deValue,
          profit = deValue - price, skill = skill, gives = table.concat(gives, ", ") })
      end
    end
  end
  return rows, tooHigh
end

-- Recipes to resell: recipe items vendors sell for gold and the auction house asks more for -------------------------

-- Who sells recipe item `itemID` for gold, the one to go to first: in stock when last visited, then not visited, then
-- without it. { { npc, name, zone, x, y (on the zone's map, 0 to 100), usable (false: only the other faction's; nil:
-- not known), stock, seen (ns.VendorStock's) } }, any field but the name nil when unknown. The NPC database's, then
-- who SkillUp Forever and the recipe's own data (r.w) name besides.
-- The vendors the recipe's own data names ("Vendor (Qia)"): their names; none for one sold for a currency ("Vendor
-- (45 Merchant's Favor)").
local function NamedVendors(spellID)
  local names = {}
  for _, line in ipairs(ns.Recipes[spellID].w or {}) do
    for name in (line:match("^Vendor %((%D.*)%)$") or ""):gmatch("[^,]+") do table.insert(names, strtrim(name)) end
  end
  return names
end
-- The NPC database links some of those to other recipes only, so their NPC IDs are found by name among everyone it
-- has selling a recipe: name -> NPC ID, read once (dropped by ns.IntegrationChanged). A client in another language
-- may name them otherwise: those keep only their name.
local recipeSellers
local function SellerByName(name)
  if not recipeSellers then
    recipeSellers = {}
    for itemID in pairs(ns.PatternItems()) do
      local ok, npcs = pcall(Vendors.Sellers, itemID)
      for _, npc in ipairs(ok and type(npcs) == "table" and npcs or {}) do
        local named, npcName = pcall(Vendors.Name, npc)
        if named and npcName then recipeSellers[npcName] = npc end
      end
    end
  end
  return recipeSellers[name]
end
function ns.ForgetSellers() recipeSellers = nil end
local function StockRank(v)
  if v.usable == false then return 4 end
  if v.stock == nil then return 2 end
  return v.stock == 0 and 3 or 1
end
function ns.RecipeVendors(itemID)
  local spellID, list, named = ns.PatternItems()[itemID], {}, {}
  local side = (UnitFactionGroup("player") or ""):sub(1, 1) -- "A" or "H"
  local function Add(v)
    if v.name and not named[v.name] then
      named[v.name] = true
      v.order = #list
      table.insert(list, v)
    end
  end
  local function AddNpc(npc)
    pcall(function()
      local area, x, y = Vendors.Position(npc)
      area = area or Vendors.Zone(npc)
      local friendly = Vendors.Friendly(npc)
      local v = { npc = npc, name = Vendors.Name(npc), x = x, y = y,
        zone = area and C_Map and C_Map.GetAreaInfo and C_Map.GetAreaInfo(area) or nil }
      if friendly then v.usable = friendly:find(side, 1, true) ~= nil end
      v.stock, v.seen = ns.VendorStock(npc, itemID)
      Add(v)
    end)
  end
  if ns.Uses("vendors") then
    local ok, npcs = pcall(Vendors.Sellers, itemID)
    for _, npc in ipairs(ok and type(npcs) == "table" and npcs or {}) do AddNpc(npc) end
    for _, name in ipairs(NamedVendors(spellID)) do
      local npc = not named[name] and SellerByName(name)
      if npc then AddNpc(npc) end
    end
  end
  if ns.Uses("crafting") and Crafting.Supports("RecipeSources") then
    local ok, src = pcall(Crafting.RecipeSources, spellID)
    for _, v in ipairs(ok and type(src) == "table" and src.vendors or {}) do
      Add({ npc = v.npcID, name = v.name, zone = v.zone, usable = v.usable })
    end
  end
  for _, name in ipairs(NamedVendors(spellID)) do Add({ name = name }) end
  table.sort(list, function(a, b)
    local x, y = StockRank(a), StockRank(b)
    if x ~= y then return x < y end
    if (a.x ~= nil) ~= (b.x ~= nil) then return a.x ~= nil end
    return a.order < b.order
  end)
  return list
end

-- What an item usually goes for by the price addon's own scans: the middle one of its lowest prices of each day, and
-- how many days that is; nil without any. Kept per item ({ usual, days }) until the price addon's prices change (its
-- OnChanged, at login below): the list asks for every recipe on each redraw. None is not kept: the price addon may not
-- be ready yet.
local usualLows = {}
local function UsualLow(itemID)
  local kept = usualLows[itemID]
  if kept then return kept[1], kept[2] end
  local ok, days = pcall(Prices.History, itemID)
  if not (ok and days and #days > 0) then return nil end
  local lows = {}
  for i, day in ipairs(days) do lows[i] = day.low end
  table.sort(lows)
  usualLows[itemID] = { lows[math.ceil(#lows / 2)], #lows }
  return usualLows[itemID][1], #lows
end

-- What reselling recipe item `itemID` makes: { itemID, spellID, cost (the vendor's price), today (its auction price),
-- age (days since it was seen at it), usual, days and usualFrom (the sales addon's median and the days it's over,
-- "sales", while it's used and has one; else UsualLow's, "auction"), profit (at the lower of today's and the usual
-- price, after the cut) }; nil when no vendor sells it for gold, or it has no auction price.
-- The vendor's price as BuyPrice takes it: the data's, else the one recorded at a vendor (only gold prices are). Whether
-- the vendor's window shows a price with Bartering already off, which VendorCost would take off again, is not tested in
-- game.
local function Resale(itemID)
  local item, seen, today = ns.Items[itemID], Recorded("merchant", itemID), AuctionPrice(itemID)
  local listed = item and item.b > 0 and item.b or seen and seen.price
  if not (today and listed) then return nil end
  -- (the data marks no enchanting formula as a vendor's, only names who sells it)
  if not (ns.VendorSupply(itemID) or NamedVendors(ns.PatternItems()[itemID])[1]) then return nil end
  local cost, usual, _, days = VendorCost(listed), ns.UsualPrice(itemID)
  local from = usual and "sales"
  if not usual then
    usual, days = UsualLow(itemID)
    from = usual and "auction"
  end
  return { itemID = itemID, spellID = ns.PatternItems()[itemID], cost = cost, today = today, age = AuctionAge(itemID),
    usual = usual, days = days, usualFrom = from or nil,
    profit = math.floor(math.min(today, usual or today) * (1 - AH_CUT)) - cost }
end

-- The least a recipe has to make to be listed or to alert of, in copper: the trip isn't worth less. Set in Options.
function ns.MinResale() return (TiboCraftProfitDB.minResale or 1) * 10000 end
-- The most days ago its auction price may have been seen: an older one says little of today's. Set in Options.
function ns.MaxResaleAge() return TiboCraftProfitDB.maxResaleAge or 7 end
-- Whether an item binds on pickup, by the game and not the data: the client's tables and the auction house disagree on
-- some recipes. Kept once known, as names are; false until the game has loaded the item, which redraws the window.
local bindTypes = {}
local function BindsOnPickup(itemID)
  if not bindTypes[itemID] then
    local ok, bind = pcall(function() return select(14, GetItemInfo(itemID)) end)
    bindTypes[itemID] = ok and bind or nil
    if not bindTypes[itemID] then RequestItem(itemID) end
  end
  return bindTypes[itemID] == 1
end
-- (one that binds on pickup may still have a price, from before a patch made it bind)
local function Resells(e)
  return e and e.age and e.age <= ns.MaxResaleAge() and e.profit >= ns.MinResale() and not BindsOnPickup(e.itemID)
end
-- The standings a recipe's data names its reputation by ("Argent Dawn (Honored)", as Zockify writes them), as the
-- game numbers them: 1 Hated to 8 Exalted.
local STANDINGS = { Friendly = 5, Honored = 6, Revered = 7, Exalted = 8 }
local STANDING_NAMES = { "Hated", "Hostile", "Unfriendly", "Neutral", "Friendly", "Honored", "Revered", "Exalted" }
-- The reputation recipe `spellID`'s vendors want: the faction's name, the standing, and the data's line; nil for none.
local function NeededReputation(spellID)
  for _, line in ipairs(ns.Recipes[spellID].w or {}) do
    local faction, standing = line:match("^(.-) %((%a+)%)$")
    if STANDINGS[standing] then return faction, STANDINGS[standing], line end
  end
end
-- The played character's standing with each faction in its reputation list: name -> 1 to 8. Empty on a client in
-- another language, whose names aren't the data's English ones; a faction under a header the player collapsed, or
-- never met, isn't listed: its standing is unknown. Not tested in game.
local function Standings()
  local standings = {}
  if not ns.EnglishClient then return standings end
  pcall(function()
    local rep = C_Reputation
    if type(rep) == "table" and rep.GetNumFactions and rep.GetFactionDataByIndex then
      for i = 1, rep.GetNumFactions() or 0 do
        local d = rep.GetFactionDataByIndex(i)
        if type(d) == "table" and d.name and type(d.reaction) == "number" then standings[d.name] = d.reaction end
      end
    elseif GetNumFactions and GetFactionInfo then
      for i = 1, GetNumFactions() or 0 do
        local name, _, standing = GetFactionInfo(i)
        if name and type(standing) == "number" then standings[name] = standing end
      end
    end
  end)
  return standings
end

-- Whether `search` (lower case) is in a recipe's name or in the name or zone of a vendor of it your faction can use.
local function Found(e, search)
  if e.name:lower():find(search, 1, true) then return true end
  for _, v in ipairs(e.vendors) do
    if v.usable ~= false and (v.name:lower():find(search, 1, true) or v.zone and v.zone:lower():find(search, 1, true))
    then return true end
  end
end
-- The recipes to resell, for any character: Resale's rows with { key, name, vendors (ns.RecipeVendors'), stop (the one
-- to go to, ns.VendorStop's), vendor (the one the row names: the stop's, else the first) }.
-- Second value: how many more pay but are sold only by the other faction's vendors; third: how many more want a
-- reputation the played character is known not to have (one not known is listed).
function ns.VendorRecipes(search)
  search = search and search ~= "" and search:lower() or nil
  local rows, otherFaction, lacking, standings = {}, 0, 0, Standings()
  for itemID in pairs(ns.PatternItems()) do
    local e = Resale(itemID)
    if Resells(e) then
      e.key, e.name = "item:" .. itemID, ns.ItemDisplayName(itemID)
      e.vendors = ns.RecipeVendors(itemID)
      e.stop = ns.VendorStop(e.vendors)
      e.vendor = e.stop and e.stop.vendor or e.vendors[1]
      local first, faction, need = e.vendors[1], NeededReputation(e.spellID)
      local have = faction and standings[faction]
      if first and first.usable == false then -- the last in their order: no other sells it
        otherFaction = otherFaction + 1
      elseif have and have < need then
        lacking = lacking + 1
      elseif not search or Found(e, search) then
        table.insert(rows, e)
      end
    end
  end
  return rows, otherFaction, lacking
end

-- "Un'Goro Crater 43.3, 7.7", or rounded "Un'Goro Crater 43, 8": where a vendor of ns.RecipeVendors stands; nil when
-- unknown.
function ns.VendorPlace(v, rounded)
  return v.zone and v.zone .. (v.x and string.format(rounded and " %.0f, %.0f" or " %.1f, %.1f", v.x, v.y) or "")
end

-- Map pins: the game's own waypoint. Not tested in game.
-- The map of a zone by its name, both in the game's language: the NPC database has area IDs, which aren't map IDs.
local AZEROTH = 947 -- the world's map, which holds every zone's
local zoneMaps
local function ZoneMap(zone)
  if not zoneMaps then
    zoneMaps = {}
    for _, map in ipairs(C_Map.GetMapChildrenInfo(AZEROTH, Enum.UIMapType.Zone, true) or {}) do
      if C_Map.CanSetUserWaypointOnMap(map.mapID) then zoneMaps[map.name] = zoneMaps[map.name] or map.mapID end
    end
    if not next(zoneMaps) then zoneMaps = nil return nil end -- asked again
  end
  return zoneMaps[zone]
end
-- The vendor to go to, the first of `vendors` (ns.RecipeVendors') with a point on a map, as a place for TiboHub.Travel:
-- { npc, name, map, x, y, vendor (ns.RecipeVendors' row) }; nil without one, or when the game has no waypoints.
function ns.VendorStop(vendors)
  for _, v in ipairs(vendors) do
    if v.x and v.zone and v.usable ~= false then
      local ok, map = pcall(ZoneMap, v.zone)
      if ok and map then return { npc = v.npc, name = v.name, map = map, x = v.x, y = v.y, vendor = v } end
    end
  end
end
-- Marks that vendor with the game's waypoint, in place of the one set, follows it and opens its map. Not in combat,
-- when the game blocks an addon's changes to it; with a gamepad on the map stays closed, as the game then blames the
-- addon that opened it for what it blocks. Returns what it did, as text; nil without a vendor to mark.
function ns.PinVendor(itemID)
  local v = ns.VendorStop(ns.RecipeVendors(itemID))
  if not v then return end
  if InCombatLockdown() then return L["The map can't be marked in combat."] end
  local ok = pcall(function()
    C_Map.SetUserWaypoint(UiMapPoint.CreateFromCoordinates(v.map, v.x / 100, v.y / 100))
  end)
  local said = string.format(ok and L["Marked %s on the map: %s."] or L["The game didn't take the mark for %s: %s."],
    v.name, ns.VendorPlace(v.vendor))
  if not ok then return said end
  if C_SuperTrack and C_SuperTrack.SetSuperTrackedUserWaypoint then
    pcall(C_SuperTrack.SetSuperTrackedUserWaypoint, true)
  end
  local open = C_Map.OpenWorldMap or OpenWorldMap
  if open and not (C_GamePad and C_GamePad.IsEnabled and C_GamePad.IsEnabled()) then pcall(open, v.map) end
  return said
end

-- Trips (TiboHub.Travel), asked for a few at a time, a frame apart: each is a plan over the whole network.
-- The seconds from place `from` (nil: where you are) to `to`, false when there's no way; else nil and why it can't say
-- now, for any place.
local NOT_NOW = { combat = true, loading = true, unavailable = true }
local function TripSeconds(from, to)
  local ok, seconds, why = pcall(Travel.Seconds, from, to)
  if not ok or NOT_NOW[why] then return nil, why end
  return seconds or false
end
local TRIP_AGE = 60 -- seconds a trip is kept: you move
local trips = {} -- NPC ID -> { seconds (false: no way known), at }
-- The seconds to `stop` (ns.VendorStop's) when last asked: false when no way is known, nil when not asked yet.
function ns.Trip(stop)
  local trip = stop and trips[stop.npc]
  if trip then return trip.seconds end
end
-- Runs step(1), step(2)... a frame apart until one answers false.
local function Steps(step)
  local i = 0
  local function Next()
    i = i + 1
    if step(i) ~= false then C_Timer.After(0, Next) end
  end
  Next()
end
local readId = 0
-- Asks again for the trips to `stops` older than that, then calls done() if any changed. It stops where the travel
-- addon can't say now (in combat, on a flight): those keep what they had.
function ns.ReadTrips(stops, done)
  readId = readId + 1
  if not ns.Uses("travel") then return end
  local id, old = readId, {}
  for _, stop in ipairs(stops) do
    local trip = trips[stop.npc]
    if not trip or GetTime() - trip.at > TRIP_AGE then table.insert(old, stop) end
  end
  if #old == 0 then return end
  Steps(function(i)
    if id ~= readId then return false end
    local seconds
    if old[i] then seconds = TripSeconds(nil, old[i]) end
    if seconds ~= nil then
      trips[old[i].npc] = { seconds = seconds, at = GetTime() }
    else
      if i > 1 then done() end
      return false
    end
  end)
end

-- A route through vendors ---------------------------------------------------------------------------------------------
ns.MAX_STOPS = 10 -- the vendors a route takes: every pair is asked for, and each more doubles the orders to compare
local NO_WAY = 36000 -- what a trip with no way known counts, so it goes last

-- The quickest order through n stops, from leg[0] (where you are): leg[i][j], the seconds from i to j. Returns it, a
-- list of stops, and its seconds. Over every set of stops, a number with a bit for each, the least to have been
-- through them ending at each one.
local function BestOrder(leg, n)
  local least, before = {}, {} -- [set][last] -> seconds; -> the stop before it
  for i = 1, n do least[2 ^ (i - 1)] = { [i] = leg[0][i] } end
  local all = 2 ^ n - 1
  for set = 1, all do
    for last = 1, n do
      local so = least[set] and least[set][last]
      for nxt = 1, so and n or 0 do
        local bitValue = 2 ^ (nxt - 1)
        if math.floor(set / bitValue) % 2 == 0 then
          local with, seconds = set + bitValue, so + leg[last][nxt]
          least[with], before[with] = least[with] or {}, before[with] or {}
          if not least[with][nxt] or seconds < least[with][nxt] then
            least[with][nxt], before[with][nxt] = seconds, last
          end
        end
      end
    end
  end
  local last = 1
  for i = 2, n do if least[all][i] < least[all][last] then last = i end end
  local order, set, seconds = {}, all, least[all][last]
  while last do
    table.insert(order, 1, last)
    local previous = before[set] and before[set][last]
    set, last = set - 2 ^ (last - 1), previous
  end
  return order, seconds
end

local planning
function ns.PlanningRoute() return planning or false end
-- Has the travel addon guide you through the vendors of `rows` (ns.VendorRecipes'), each once, in the quickest order.
-- Calls done(lines) with what came of it, for the details: the stops in order with what to buy at each, or why there's
-- no route.
function ns.StartVendorRoute(rows, done)
  if planning then return end
  local stops, at, cost, profit, left = {}, {}, 0, 0, 0
  for _, e in ipairs(rows) do
    if e.stop then
      local stop = at[e.stop.npc]
      if not stop and #stops < ns.MAX_STOPS then
        stop = { npc = e.stop.npc, map = e.stop.map, x = e.stop.x, y = e.stop.y, title = e.stop.name,
          place = ns.VendorPlace(e.stop.vendor, true), buy = {} }
        at[stop.npc] = stop
        table.insert(stops, stop)
      end
      if stop then
        stop.note = (stop.note and stop.note .. "\n" or "") .. e.name
        table.insert(stop.buy, string.format("    %s  %s", e.name, FormatMoney(e.cost)))
        cost, profit = cost + e.cost, profit + e.profit
      else
        left = left + 1
      end
    end
  end
  local n = #stops
  if n == 0 then return end
  local function Finish(...)
    planning = nil
    done({ ... })
  end
  planning = true
  local leg = {}
  for i = 0, n do leg[i] = {} end
  Steps(function(k)
    local from, to = math.floor((k - 1) / n), (k - 1) % n + 1 -- every pair, a row of the table at a time
    if from <= n then
      if from == to then return end
      local seconds, why = TripSeconds(stops[from], stops[to])
      if seconds ~= nil then leg[from][to] = seconds or NO_WAY return end
      Finish(why == "combat" and L["A route can't be planned in combat."]
        or L["A route can't be planned now: you're on a flight or in a dungeon, or the maps are still loading."])
      return false
    end
    local order, seconds = BestOrder(leg, n)
    local route = {}
    for i, stop in ipairs(order) do route[i] = stops[stop] end
    local ok, started = pcall(Travel.Go, "TiboCraftProfit", route)
    if not (ok and started) then
      Finish(string.format(L["%s didn't take the route: look whether its journeys are on."], travelName))
      return false
    end
    local lines = { "|cffffd100" .. (seconds < NO_WAY and string.format(L["Route: %s"], ns.TripText(seconds))
      or L["Route"]) .. "|r" }
    for i, stop in ipairs(route) do
      table.insert(lines, string.format("|cffffd100%d.|r %s, %s", i, stop.title, stop.place))
      for _, line in ipairs(stop.buy) do table.insert(lines, line) end
    end
    table.insert(lines, " ")
    table.insert(lines, string.format(L["To buy them all: %s"], FormatMoney(cost)))
    table.insert(lines, string.format(L["Profit if they sell: %s"], FormatMoney(profit)))
    if left > 0 then
      table.insert(lines, string.format(L["Recipes left out: %d. A route takes %d vendors."], left, ns.MAX_STOPS))
    end
    Finish(unpack(lines))
    return false
  end)
end

-- A trip as "~12m" or "~1h 05m".
function ns.TripText(seconds)
  local minutes = math.ceil(seconds / 60)
  if minutes < 60 then return string.format(L["~%dm"], minutes) end
  return string.format(L["~%dh %02dm"], math.floor(minutes / 60), minutes % 60)
end

-- The alert of a recipe to resell at the vendor whose window is open --------------------------------------------------
local alerted = {} -- what this visit has said: the window's events come more than once
function ns.NewVendorVisit() alerted = {} end
-- `has`: { [recipe item ID] = how many are left, or true for no limit }, what it sells for gold. Across the
-- screen and with a sound, as Options has it. Not tested in game.
function ns.AlertRecipes(has)
  if TiboCraftProfitDB.vendorAlert == false then return end
  local found = {}
  for itemID, left in pairs(has) do
    local e = left ~= 0 and not alerted[itemID] and Resale(itemID)
    if Resells(e) then
      alerted[itemID], e.left, e.name = true, left, ns.ItemDisplayName(itemID)
      table.insert(found, e)
    end
  end
  if #found == 0 then return end
  ns.SortRows(found, "profit", false)
  for _, e in ipairs(found) do
    local text = string.format(L["%s is on sale here for %s: about %s of profit."], e.name, FormatMoney(e.cost),
      FormatMoney(e.profit)) .. (e.left ~= true and string.format(L[" %d left."], e.left) or "")
    if RaidNotice_AddMessage and RaidWarningFrame and ChatTypeInfo then
      pcall(RaidNotice_AddMessage, RaidWarningFrame, text, ChatTypeInfo.RAID_WARNING)
    end
  end
  if TiboCraftProfitDB.vendorAlertSound ~= false and PlaySound and SOUNDKIT and SOUNDKIT.RAID_WARNING then
    pcall(PlaySound, SOUNDKIT.RAID_WARNING, "Master")
  end
end

-- In the vendor's window, recipes marked on the item's icon: the same ones with a green border and what each makes, and
-- the others it has few of with a yellow one, and a "?" without an auction price; not those that bind on pickup, which
-- can't be resold. Every slot is gone through on each draw, since the window reuses them, on its buyback tab too
-- (`buyback`). Not tested in game.
local GOLD_ICON = "|TInterface\\MoneyFrame\\UI-GoldIcon:0:0:2:0|t"
local marks = {} -- slot -> { border, text }
function ns.MarkVendorRecipes(buyback)
  local perPage = MERCHANT_ITEMS_PER_PAGE or 10
  for i = 1, perPage do
    local button, mark = _G["MerchantItem" .. i .. "ItemButton"], marks[i]
    local index = button and not buyback and TiboCraftProfitDB.vendorMark ~= false
      and ((MerchantFrame.page or 1) - 1) * perPage + i
    local itemID = index and GetMerchantItemID(index)
    local recipe = itemID and ns.PatternItems()[itemID]
    local e = recipe and Resale(itemID)
    local pays = Resells(e)
    local limited = recipe and not pays and ns.VendorLimited(index) and not BindsOnPickup(itemID)
    if (pays or limited) and not mark then
      mark = { border = button:CreateTexture(nil, "OVERLAY"), text = button:CreateFontString(nil, "OVERLAY",
        "NumberFontNormalSmall") }
      mark.border:SetTexture("Interface\\Buttons\\UI-ActionButton-Border")
      mark.border:SetBlendMode("ADD")
      mark.border:SetSize(66, 66) -- its ring is about half the file, around a 37 wide icon
      mark.border:SetPoint("CENTER")
      mark.text:SetPoint("TOPLEFT", 0, -1) -- clear of how many are left, at the bottom
      marks[i] = mark
    end
    if mark then
      mark.border:SetShown(pays or limited or false)
      mark.border:SetVertexColor(pays and 0.2 or 1, pays and 1 or 0.8, pays and 0.2 or 0)
      mark.text:SetTextColor(pays and 0.4 or 1, pays and 1 or 0.8, pays and 0.4 or 0)
      mark.text:SetText(pays and string.format("+%d%s", math.floor(e.profit / 10000), GOLD_ICON)
        or limited and not AuctionPrice(itemID) and "?" or "")
    end
  end
end
if MerchantFrame_UpdateMerchantInfo then
  hooksecurefunc("MerchantFrame_UpdateMerchantInfo", function() ns.MarkVendorRecipes() end)
end
if MerchantFrame_UpdateBuybackInfo then
  hooksecurefunc("MerchantFrame_UpdateBuybackInfo", function() ns.MarkVendorRecipes(true) end)
end

-- For a local patch to SkillUp Forever (tools/skillup_patch.lua), which counts a craft's disenchant value in its
-- routes: what disenchanting one item gives, only if this character's Enchanting skill can disenchant it, every
-- material has a price and disenchanting isn't hidden in Options. The patch sets ProfitSkillUpPatched.
-- ProfitAPI and ProfitSkillUpPatched keep their names from before TiboCraftProfit: patched SkillUp installs use them.
ProfitAPI = {
  DisenchantValue = function(itemID)
    local bracket, loading = FindBracket(itemID)
    if loading then RequestItem(itemID) end
    local need, skill = bracket and ns.Disenchant[bracket].s, ns.SkillLevel("Enchanting")
    if not (need and skill and skill >= need and ns.ShowDisenchant()) then return nil end
    return (ns.DisenchantValue(itemID))
  end,
}

-- Breakdown of buying one item to disenchant, as display lines.
function ns.DisenchantLines(itemID)
  local lines = {}
  local function add(fmt, ...) table.insert(lines, string.format(fmt, ...)) end
  local price, skill = AuctionPrice(itemID), ns.DisenchantSkill(itemID)
  local value, outcomes = ns.DisenchantValue(itemID)
  add("|cffffd100%s|r", ns.ItemDisplayName(itemID))
  add(L["Enchanting skill to disenchant: %s"], skill or L["unknown"])
  add(L["Auction price: %s"], FormatMoney(price))
  add(" ")
  add(L["Disenchants into:"])
  for _, o in ipairs(outcomes or {}) do
    add(L["  %s%% %sx %s: %s each"], o.chance, o.min == o.max and o.min or (o.min .. "-" .. o.max),
      ItemName(o.itemID), FormatMoney(o.price))
  end
  add(L["Disenchant value (after cut): %s"], FormatMoney(value))
  add(L["Profit: %s"], FormatMoney(value and price and value - price))
  add(" ")
  add(L["Click the item with the auction house open to search for it."])
  return lines
end

-- A recipe to resell (ns.VendorRecipes), as display lines: who sells it and where, then what it makes.
function ns.VendorRecipeLines(itemID)
  local lines, e = {}, Resale(itemID)
  local function add(fmt, ...) table.insert(lines, string.format(fmt, ...)) end
  local recipe = ns.Recipes[ns.PatternItems()[itemID]]
  add("|cffffd100%s|r (%s)", ns.ItemDisplayName(itemID), ns.ProfessionText(recipe.p))
  add("|cffffd100%s|r", L["Who sells it"])
  local placed, limited = false, ns.VendorSupply(itemID) == "limited"
  for _, v in ipairs(ns.RecipeVendors(itemID)) do
    placed = placed or v.zone ~= nil
    add("%s%s", v.name, v.usable == false and "|cffff4040" .. L[" (other faction)"] .. "|r" or "")
    add("  %s", ns.VendorPlace(v) or L["place unknown"])
    if v.seen then
      local day = date(ns.DAY_FORMAT, v.seen)
      if v.stock == 0 then
        add(L["  Not on sale on your visit of %s: sold out, most likely. It comes back after a while."], day)
      elseif v.stock == true then
        add(L["  No limit on your visit of %s."], day)
      else
        add(L["  Limited: %d left on your visit of %s."], v.stock, day)
      end
    elseif v.npc and v.usable ~= false then
      add(limited and L["  No visit recorded yet: vendors have few of it, how many is unknown."]
        or L["  No visit recorded yet: its stock is unknown."])
    end
    if v.npc and v.usable == nil then add(L["  Friendly to neither faction at first: it may want reputation."]) end
  end
  if not placed and not ns.Uses("vendors") then
    add(L["Install %s for where each vendor stands."], vendorsName)
  end
  local faction, need, wants = NeededReputation(ns.PatternItems()[itemID])
  local have = faction and Standings()[faction]
  if have then
    add(L["Needs reputation: %s. Yours: %s"], wants, (have < need and "|cffff4040" or "|cff40c040")
      .. (STANDING_NAMES[have] or tostring(have)) .. "|r")
  elseif faction then
    add(L["Needs reputation: %s"], wants)
  end
  if e then
    add(" ")
    add(L["Vendor's price: %s"], FormatMoney(e.cost))
    add(L["Lowest auction: %s (%s)"], FormatMoney(e.today), e.age == 0 and L["seen today"]
      or e.age == 1 and L["seen yesterday"] or string.format(L["seen %d days ago"], e.age or 0))
    if e.usualFrom == "sales" then
      add(L["Usual price: %s (the median of its sales over %d days, by %s)"], FormatMoney(e.usual), e.days,
        PaceSource.provider.name)
    elseif e.usual then
      add(L["Usual price: %s (the middle of %d days)"], FormatMoney(e.usual), e.days)
    end
    local listed, pace = ns.Listed(itemID), ns.Pace(itemID)
    if listed then add(L["Listed when last seen: %d"], listed) end
    if pace then -- as recipe details say it
      local tier = ns.PaceTier(pace.days)
      add(L["Stock: %s%s|r with your %d, %s%s (%d listed, ~%s sold a day)"], ns.PaceColors[tier],
        pace.days == math.huge and L["never sells"] or string.format(L["%.1f days"], pace.days), pace.yours,
        ns.PaceNames[tier], "", pace.listed, pace.perDay >= 10 and string.format("%d", pace.perDay)
        or string.format("%.1f", pace.perDay))
    end
    add(L["Profit each: %s, after the cut, at the lower of the two prices"], FormatMoney(e.profit))
    -- (not taken off the profit: it comes back when the auction sells)
    local deposit, hours = Deposit(itemID, 1)
    if deposit and deposit > 0 then
      add(L["Deposit, lost if it doesn't sell: %s (%d h)"], FormatMoney(deposit), hours)
    end
    add(" ")
    add(e.usualFrom == "sales" and L["The lowest auction is an asking price, the usual one is from sales: few " ..
      "buyers look for a recipe, so list one at a time."]
      or L["These are asking prices, not sales: few buyers look for one, so list one at a time."])
  end
  add(L["Click the item with the auction house open to search for it."])
  return lines
end

-- A skill color's name (ns.Color's), as the details show it.
local COLOR_TEXT = { red = L["red"], orange = L["orange"], yellow = L["yellow"], green = L["green"], grey = L["grey"] }
local function ColorText(color) return COLOR_TEXT[color] or color end
-- How an auction came back (TiboHub.Ledger's `how`), as the details show it.
local RETURN_TEXT = { expired = L["expired"], cancelled = L["cancelled"] }
-- A line of ns.PatternWhere, whose first words stay English in the data (UI.lua reads them), in the player's language.
local WHERE_TEXT = { { "^Vendor", L["Vendor"] }, { "^Drop:", L["Drop:"] }, { "^World drop", L["World drop"] },
  { "^Random drop", L["Random drop"] }, { "^Quest:", L["Quest:"] }, { " %(other faction%)$", L[" (other faction)"] } }
local function WhereText(line)
  for _, w in ipairs(WHERE_TEXT) do line = line:gsub(w[1], w[2]) end
  return line
end

-- Sort helper: rows missing the sort value go last.
function ns.SortRows(rows, key, ascending)
  table.sort(rows, function(a, b)
    local x, y = a[key], b[key]
    if x == nil or y == nil then
      if x == y then return a.name < b.name end
      return y == nil
    end
    if x == y then return a.name < b.name end
    if ascending then return x < y end
    return x > y
  end)
end

-- What learning a recipe this character doesn't know costs at the cheapest: a trainer's fee, or a pattern from a
-- vendor or the auction house. nil when known, or nothing is priced.
local function LearnCost(spellID)
  if ns.IsKnown(spellID) then return nil end
  local r, best = ns.Recipes[spellID], nil
  local function Consider(cost) if cost and cost > 0 and (not best or cost < best) then best = cost end end
  for _, source in ipairs(ns.Sources(spellID)) do
    if source == "trainer" then
      local seen = Recorded("trainer", spellID)
      local skillUp = not (seen and seen.cost) and SkillUpTrainer(spellID)
      Consider(seen and seen.cost or skillUp and skillUp.cost)
    elseif source == "item" then
      for i = 1, #r.ri, 2 do
        local itemID = r.ri[i]
        Consider(ns.VendorSupply(itemID) and VendorCost(ns.Items[itemID].b) or AuctionPrice(itemID))
      end
    end
  end
  return best
end

-- How far to trust a batch's profit, 0 to 10, and why. It weighs the chance it sells against the chance it needs to
-- sell to break even. The chance is a guess by Stock (SELL_CHANCE; no sales data: 60%), lowered for a price
-- from a previous day, an inflated price (not with Sell: Safe, which counts the usual price instead), a falling price
-- and your last one coming back in the last 7 days. Break-even is the loss if it doesn't sell (vendor price less the deposit and the
-- materials) over that loss plus the profit: 0% when vendoring it pays back the materials. Confidence is how far the
-- chance is above break-even, from 0 (at or under it) to 10 (certain). A vendor sale is 10; no profit is 0. Learning
-- the recipe isn't counted (it pays over many batches) but is given as a reason. Also returns the chance and break-even.
local SELL_CHANCE = { 0.9, 0.7, 0.4, 0.1 } -- by Stock: fast, steady, slow, barely
ns.ConfidenceColors = { "ff4040", "ff4040", "ff4040", "ff8000", "ff8000", "ffd100", "ffd100", "a0e040", "a0e040", "40c040", "40c040" }
function ns.Confidence(spellID, e, crafts, sellTo)
  local r = e.recipe
  local profit = e.revenue and e.batch and e.batch.cost and e.revenue * crafts - e.batch.cost
  if e.soldTo == "nothing" then return 0, { L["nothing buys it"] } end
  if not profit then return nil, { L["no price"] } end
  if profit <= 0 then return 0, { L["no profit at these prices"] } end
  if e.soldTo == "vendor" then return 10, { L["a vendor buys it"] } end
  local itemID, count = ns.SaleItem(e, crafts) -- with Sell: Disenchant, its main material
  local why = {}
  local pace = ns.Pace(itemID, count)
  local tier = pace and ns.PaceTier(pace.days)
  local chance = tier and SELL_CHANCE[tier] or 0.6
  table.insert(why, tier and ns.PaceNames[tier] or ns.Uses("pace") and L["no sales data"]
    or L["a guess, sales data needs AHledger"])
  local age = AuctionAge(itemID)
  if age and age > 0 then
    chance = chance * (age == 1 and 0.7 or 0.5)
    table.insert(why, string.format(L["price from %s"], age == 1 and L["yesterday"] or string.format(L["%s days ago"], age)))
  end
  if e.overUsual and sellTo ~= "safe" and e.soldTo == "auction" then
    chance = chance * 0.5
    table.insert(why, string.format(L["price %d%% over the usual"], math.floor((e.overUsual - 1) * 100 + 0.5)))
  end
  local _, ah = ns.UsualPrice(itemID)
  if ah and ah.median7d and ah.median30d and ah.median7d < ah.median30d * 0.85 then
    chance = chance * 0.85
    table.insert(why, string.format(L["price falling (7 days %d%% under 30)"],
      math.floor((1 - ah.median7d / ah.median30d) * 100 + 0.5)))
  end
  local mine = ns.YourAuctions(itemID)
  local back = mine and mine.returned -- recent, and none sold since or in that mailbox visit (as ns.SuggestedPrice)
  if back and time() - back.time < 7 * 86400 and not (mine.sold and mine.sold.time >= back.time - 600) then
    chance = chance * 0.75
    table.insert(why, L["your last one came back"])
  end
  local hours = pace and ns.PostHours(RealmHour(), tier)
  -- Unsold, the item goes to a vendor; disenchanted, there's no item left to.
  local back = e.soldTo == "disenchant" and 0 or (e.vendorValue or 0) * crafts
  local loss = e.batch.cost + (Deposit(itemID, count, hours) or 0) - back
  local needed = loss > 0 and loss / (loss + profit) or 0
  local learn = LearnCost(spellID)
  if learn and learn > profit then
    table.insert(why, string.format(L["learning it costs %s (%d crafts to pay back)"], FormatMoney(learn),
      math.ceil(learn / (profit / crafts))))
  end
  local score = chance <= needed and 0 or math.floor(10 * (chance - needed) / (1 - needed) + 0.5)
  return math.min(score, 10), why, chance, needed
end

-- A pattern on the auction house: its price and when the price addon last saw it, which says whether to look.
local function AuctionWhere(itemID)
  local price, scan = AuctionPrice(itemID), PatternScan()
  if not price then return L["never seen on the auction house by Auctionator"] end
  local age = AuctionAge(itemID)
  local seen = age == 0 and L["seen today"] or age == 1 and L["seen yesterday"]
    or age and string.format(L["seen %d days ago"], age)
  local listed = scan and string.format(scan.items[itemID] and L["in the last full scan, %s ago"]
    or L["not in the last full scan, %s ago"], Ago(time() - scan.time))
  local notes = {}
  if listed then table.insert(notes, listed) end
  if seen and not (scan and scan.items[itemID]) then table.insert(notes, seen) end
  return string.format(L["auction %s"], FormatMoney(price)) .. (#notes > 0 and " (" .. table.concat(notes, "; ") .. ")"
    or "")
end

-- The parts of a recipe's details the player can hide in Options (TiboCraftProfitDB.hideDetails): { key, label, parts }, a
-- section's parts going with it. The name and skill lines always show.
ns.DetailParts = {
  { "confidence", L["Confidence"] },
  { "cost", L["Cost per craft, now and at what you paid"] },
  { "profit", L["Profit"], { { "goldh", L["Gold per hour"] }, { "sells", L["What it sells for"] },
    { "unsold", L["If it doesn't sell"] } } },
  { "sell", L["Will it sell?"], { { "suggested", L["Suggested price"] }, { "pace", L["Stock: how fast it sells"] },
    { "post", L["How long to post for"] }, { "usual", L["Usual price"] }, { "yours", L["Your last sale and return"] } } },
  { "materials", L["Materials"], { { "madeFrom", L["What made materials take"] },
    { "paid", L["What you paid"] }, { "notes", L["Notes: auctions seen, what you hold"] } } },
  { "batchSizes", L["Batch sizes: where materials get dearer, the best size"] },
  { "disenchant", L["Disenchant"] },
  { "learn", L["Learn"] },
}
function ns.DetailShown(key) return not (TiboCraftProfitDB and TiboCraftProfitDB.hideDetails and TiboCraftProfitDB.hideDetails[key]) end

-- One recipe's details, for the window's card: { title, summary = { { label, value }, ... }, lines }. The summary is
-- the batch's figures (none for a recipe that makes no item); the lines don't give them again: the confidence and the
-- warnings first, then the sections, each after a line of " ". `sellTo` as in ns.Evaluate, `crafts` (default 1) the
-- batch size; `warning`: the window's own, why the recipe has no batch.
function ns.RecipeDetails(spellID, sellTo, crafts, warning)
  crafts = crafts or 1
  local e = ns.Evaluate(spellID, sellTo, crafts)
  local r = e.recipe
  local summary = {}
  -- The sections in the order they show, which isn't the order they're worked out in; add writes to `lines`.
  local advice, materials, sell, sale, rest = {}, {}, {}, {}, {}
  local lines = advice
  local skip = false -- in a section hidden in Options (ns.DetailShown)
  local function add(fmt, ...) if not skip then table.insert(lines, string.format(fmt, ...)) end end
  local function header(key, fmt, ...)
    skip = not ns.DetailShown(key)
    add(" ")
    add("|cffffd100" .. fmt .. "|r", ...)
  end
  local function on(key) return not skip and ns.DetailShown(key) end -- a part of the section shown
  -- How a price now compares with what you paid, e.g. "  +25% paid": green below, red above, none within
  -- MARK_PCT. `resume`: the line's color, back after the mark.
  local MARK_PCT = 5
  local function Pct(now, ref) return now and ref and ref > 0 and math.floor((now - ref) / ref * 100 + 0.5) or nil end
  local function Colored(pct, text, resume)
    if not pct or math.abs(pct) < MARK_PCT then return text end
    return string.format("|cff%s%s|r%s", pct < 0 and "40c040" or "ff4040", text, resume)
  end
  local function MarkText(now, paid, resume)
    local pct = Pct(now, paid)
    if not pct or math.abs(pct) < MARK_PCT then return "" end
    return "  " .. string.format(L["%s paid"], Colored(pct, string.format("%+d%%", pct), resume))
  end
  local boughtNow, boughtPaid = 0, 0 -- the materials you've bought, now and at what you paid, for the total's mark
  local function signed(copper)
    return copper and ((copper < 0 and "|cffff4040" or "|cff40c040") .. FormatMoney(copper) .. "|r") or FormatMoney(copper)
  end

  local color, skill = ns.Color(spellID), ns.SkillLevel(r.p)
  local sources = ns.IsKnown(spellID) and {} or ns.Sources(spellID)
  local warnAt = 1 -- where the warnings start in `advice`: after the confidence
  local costSaid = false -- a craft's cost is above the Materials section already

  local perHour, batch
  if r.m then
    perHour, batch = ns.PerHour(spellID, crafts, e.revenue, e.batch, ns.SellSeconds(e, crafts))
    -- What the batch makes: the same numbers as the recipe's row.
    local revenue, count = e.revenue and e.revenue * crafts, ns.Yield(r) * crafts
    local profit = revenue and batch.cost and revenue - batch.cost
    local seconds = batch.seconds and batch.seconds + ns.SellSeconds(e, crafts)
    skip = not ns.DetailShown("profit")
    local sells, goldh = on("sells"), on("goldh")
    -- If it doesn't sell on the auction house: vendor it, and the deposit is lost. For the duration "Post for"
    -- recommends, so both lines name one deposit.
    local postPace = ns.Pace(r.m[1], count)
    local postHours = postPace and ns.PostHours(RealmHour(), ns.PaceTier(postPace.days))
    local unsold = on("unsold") and e.soldTo == "auction" and batch.cost
    local deposit, hours
    if unsold then deposit, hours = Deposit(r.m[1], count, postHours) end
    local function Row(label, value) table.insert(summary, { label, value }) end
    local NO_PRICE = "|cffff4040" .. L["no price"] .. "|r"
    if not skip then
      Row(string.format(crafts == 1 and L["Profit, %d craft"] or L["Profit, %d crafts"], crafts), profit
        and signed(profit) .. (batch.cost > 0 and string.format("  %d%%", math.floor(profit / batch.cost * 100 + 0.5))
        or "") or NO_PRICE)
      Row(L["Materials"], batch.cost and FormatMoney(batch.cost) or NO_PRICE)
    end
    if sells then
      Row(L["Sells for"], e.soldTo == "nothing" and "|cffff4040" .. L["none"] .. "|r" or not revenue and NO_PRICE
        or FormatMoney(revenue) .. (e.soldTo == "vendor" and " |cffa0a0a0" .. L["(vendor)"] .. "|r"
        or e.soldTo == "disenchant" and " |cffa0a0a0" .. L["(DE)"] .. "|r" or ""))
    end
    if goldh then
      Row(L["Gold per hour"], (perHour and FormatMoney(perHour) or "|cffa0a0a0-|r") .. (seconds
        and string.format("  |cffa0a0a0%dm %02ds|r", math.floor(seconds / 60), math.floor(seconds % 60)) or ""))
    end
    if unsold then
      Row(L["If it doesn't sell"], signed((e.vendorValue or 0) * crafts - (deposit or 0) - batch.cost))
    end

    local confidence, why, chance, needed = ns.Confidence(spellID, e, crafts, sellTo)
    if confidence and ns.DetailShown("confidence") then
      table.insert(advice, string.format(L["|cff%sConfidence: %d/10|r  |cffa0a0a0%s%s|r"],
        ns.ConfidenceColors[confidence + 1], confidence, chance and string.format(L["about %d%% chance it sells, %s: "],
        math.floor(chance * 100 + 0.5), needed < 0.005 and L["and no loss if it doesn't"]
        or string.format(L["worth the risk above %d%%"], math.floor(needed * 100 + 0.5))) or "", table.concat(why, "; ")))
    end
    warnAt = #advice + 1
    if not profit then
      add(L["|cffff4040Profit unknown|r: %s"], revenue and L["a material has no price"]
        or (sellTo == "disenchant" or sellTo == "desafe") and L["a material it disenchants into has no price"]
        or sellTo == "vendor" and L["vendors don't buy it"]
        or L["the crafted item has no price, Auctionator has seen none on sale"])
    end
    if goldh and not seconds then add(L["|cffa0a0a0Gold per hour unknown: the game gave no cast time|r"]) end
    if sells and e.soldTo == "nothing" then add(L["|cffff4040Sells for nothing|r: vendors don't buy it"]) end
    -- The price addon keeps an item's last price after the listings are gone, so an old one may no longer be there.
    local age = sells and e.soldTo == "auction" and AuctionAge(r.m[1])
    if age and age > 0 then
      add(L["|cffff4040Price from %s|r: none listed in Auctionator's scans since, so search for it before crafting"],
        age == 1 and L["yesterday"] or string.format(L["%s days ago"], age))
    end
    if sells and e.belowVendor and e.soldTo == "auction" then
      add(L["|cffff4040Vendors pay more than the auction house: vendor it instead|r"])
    end

    -- What it sells for: what the summary's figures count, and the other way to sell it, whichever Sell counts.
    lines = sale
    local each = revenue and count ~= 1 and string.format(L[": %s each"], FormatMoney(revenue / count)) or ""
    if not sells then
    elseif e.soldTo == "disenchant" then
      add(L["Disenchanted, its materials %s%s"], sellTo == "desafe" and L["as Sell: Safe counts them, under Disenchant"]
        or L["sold on the auction house after the cut"], each)
    elseif e.soldTo == "auction" then
      add(L["On the auction house, after the cut%s"], each)
    elseif e.soldTo == "vendor" and each ~= "" then
      add(L["To vendors%s"], each)
    end
    if goldh and e.soldTo == "disenchant" then add(L["Gold per hour counts the time to disenchant them too"]) end
    if sells and r.p == "Cooking" and ns.MasterChefRanks() > 0 then
      add(L["Master Chef %d: %.1f made per craft on average"], ns.MasterChefRanks(),
        ns.Yield(r))
    end
    if sells and e.soldTo ~= "vendor" and e.soldTo ~= "nothing" then
      if e.vendorValue then add(L["Vendors pay %s each"], FormatMoney(e.vendorValue / ns.Yield(r)))
      else add(L["Vendors pay nothing"]) end
    elseif sells and e.ahRevenue then
      add(L["On the auction house: %s each after the cut%s"], FormatMoney(e.ahRevenue / ns.Yield(r)),
        e.ahRevenue > (e.vendorValue or 0) and L["  |cff40c040(more than vendors pay)|r"] or "")
    end
    -- Why Sell: Safe didn't count the auction house.
    if sells and sellTo == "safe" and e.soldTo ~= "auction" then
      add(L["|cffa0a0a0Sell: Safe counts no auction sale: %s|r"], not AuctionPrice(r.m[1]) and L["it has no auction price"]
        or not (postPace and ns.UsualPrice(r.m[1])) and L["AHledger has no sales for it"]
        or ns.PaceTier(postPace.days) > 1 and L["it doesn't sell fast"] or L["the vendor pays more"])
    end
    if unsold then
      add(L["If it doesn't sell: %s%s"], e.vendorValue and string.format(L["vendor it for %s"],
        FormatMoney(e.vendorValue * crafts)) or L["it can't be vendored"], not deposit
        and string.format(L[", less the deposit (%d h)"], hours) or deposit > 0
        and string.format(L[", lose the %s deposit (%d h)"], FormatMoney(deposit), hours) or "")
    end
    if #sale > 0 then
      table.insert(sale, 1, "|cffffd100" .. L["What it sells for"] .. "|r")
      table.insert(sale, 1, " ")
    end

    -- Under the warnings, what a craft's materials cost now and at what you paid for them on the auction house (the
    -- ledger addon, ns.YourAuctions): each auction material at your average price, those you never bought at today's.
    local paid, bought = 0, {}
    local function Leaf(itemID, count, each, source)
      local mine = source == "auction" and ns.YourAuctions(itemID)
      local yours = mine and mine.bought and mine.bought.spent / mine.bought.count
      if yours then table.insert(bought, ItemName(itemID)) end
      if yours and each then boughtNow, boughtPaid = boughtNow + each * count, boughtPaid + yours * count end
      paid = paid and (yours or each) and paid + (yours or each) * count
    end
    local function Walk(node, per)
      for _, child in ipairs(node.children) do
        if child.spellID then Walk(child, per) else
          Leaf(child.itemID, child.count / per, child.cost and child.cost / child.count,
            select(2, BuyPrice(child.itemID)))
        end
      end
    end
    for _, reagent in ipairs(e.reagents) do
      if reagent.node and reagent.node.spellID then Walk(reagent.node, crafts)
      else Leaf(reagent.itemID, reagent.count, reagent.price, reagent.craftedBy and "crafted" or reagent.priceSource) end
    end
    local inSummary = crafts == 1 and batch.cost and ns.DetailShown("profit")
    costSaid = inSummary
    if e.cost and ns.DetailShown("cost") then
      costSaid = true
      if paid and #bought > 0 then
        local pct = math.floor((paid - e.cost) / e.cost * 100 + 0.5)
        local more = pct == 0 and "" or ", " .. Colored(-pct, string.format(pct < 0 and L["%d%% less"]
          or L["%d%% more"], math.abs(pct)), "")
        table.insert(advice, inSummary and string.format(L["Materials at what you paid: %s%s  |cffa0a0a0(%s)|r"],
          FormatMoney(paid), more, table.concat(bought, ", "))
          or string.format(L["Cost per craft: %s now; %s at what you paid%s  |cffa0a0a0(%s)|r"], FormatMoney(e.cost),
          FormatMoney(paid), more, table.concat(bought, ", ")))
      elseif not inSummary then
        table.insert(advice, string.format(L["Cost per craft: %s"], FormatMoney(e.cost)))
      end
    end

    -- Whether it sells on the auction house: the sales addon's pace and usual price, and your own sales (the ledger
    -- addon), for every Sell, so the details read the same; when Sell counts the vendor, it's for listing it anyway.
    lines = sell
    local pace, mine = postPace, ns.YourAuctions(r.m[1])
    local usual, ah, days = ns.UsualPrice(r.m[1])
    local suggest = ns.SuggestedPrice(r.m[1])
    if pace or usual or suggest or (mine and (mine.sold or mine.returned)) then header("sell", L["Will it sell?"])
    else skip = true end -- nothing to say
    if not on("suggested") then
    elseif suggest and suggest.vendor then
      add(L["|cffff4040Suggested: vendor it.|r Listed at %s each, you'd get less than vendors pay"],
        FormatMoney(suggest.price))
    elseif suggest then
      -- Sell counted no auction sale (said under Sells): what follows is for listing it anyway.
      if e.soldTo ~= "auction" then add(L["|cffa0a0a0Sell counts no auction sale. To list it anyway:|r"]) end
      add(L["Suggested price: list at |cff40c040%s|r each, you get %s after the cut"], FormatMoney(suggest.price),
        FormatMoney(suggest.price * (1 - AH_CUT)))
      add("  |cffa0a0a0%s%s|r", suggest.under
        and string.format(L["1c under the cheapest auction, %s"], FormatMoney(suggest.under))
        or suggest.capBy == "return" and L["1c under your last return"]
        or string.format(L["capped at %s"], select(2, ns.SafePriceMode())[3]),
        sellTo == "safe" and e.soldTo == "auction" and L["; Sell: Safe counts it"] or "")
    end
    if pace and (on("pace") or on("post")) then
      local tier = ns.PaceTier(pace.days)
      if on("pace") then add(L["Stock: %s%s|r with your %d, %s%s (%d listed, ~%s sold a day)"], ns.PaceColors[tier],
        pace.days == math.huge and L["never sells"] or string.format(L["%.1f days"], pace.days), pace.yours,
        ns.PaceNames[tier], e.overUsual and L[" at its usual price"] or "", pace.listed, pace.perDay >= 10
        and string.format("%d", pace.perDay) or string.format("%.1f", pace.perDay)) end
      -- How long to post for, so the deposit pays for hours with buyers. Not when vendors pay more.
      local now = RealmHour()
      local dayDeposit = Deposit(r.m[1], count, 24)
      if on("post") and dayDeposit and not (suggest and suggest.vendor) then
        if dayDeposit == 0 then
          add(L["Post for 24 h: no deposit to lose, vendors don't buy it"])
        elseif postHours then
          local ends = (now + postHours) % 24
          add(now + postHours >= 24 and L["Post for %d h now, until tomorrow %02d:%02d, to run through the evening " ..
            "(%02d:00-%02d:00 realm time): deposit %s"] or L["Post for %d h now, until %02d:%02d, to run through the " ..
            "evening (%02d:00-%02d:00 realm time): deposit %s"],
            postHours, math.floor(ends), math.floor(ends % 1 * 60), EVENING,
            (EVENING + EVENING_HOURS) % 24,
            FormatMoney((Deposit(r.m[1], count, postHours))))
          if tier == 1 and postHours == 24 then
            add(L["  |cffa0a0a0or wait until %02d:00 and post for 2 h: deposit %s|r"], EVENING,
              FormatMoney((Deposit(r.m[1], count, 2))))
          end
        else
          add(L["|cffffd100No duration is likely to sell all of it:|r post fewer, or vendor it (24 h deposit: %s)"],
            FormatMoney(dayDeposit))
        end
      end
    end
    if usual and on("usual") then
      add(L["Usual price: %s (median over %d days)%s"], FormatMoney(usual), days,
        ah.low30d and ah.high30d and string.format(L[", 30 days %s to %s"], FormatMoney(ah.low30d),
        FormatMoney(ah.high30d)) or "")
      if e.overUsual then
        add(L["|cffff4040Auctionator's price %s is %d%% above it: it may not sell at that.|r"],
          FormatMoney(AuctionPrice(r.m[1])), math.floor((e.overUsual - 1) * 100 + 0.5))
      end
    end
    if on("yours") and mine and mine.sold then
      add(L["Your last sale: %s each, %s ago"], FormatMoney(mine.sold.price), Ago(time() - mine.sold.time))
    end
    if on("yours") and mine and mine.returned then
      local how = mine.returned.how
      add(L["Your last return: %s, %s %s ago"], mine.returned.price
        and string.format(L["%s each"], FormatMoney(mine.returned.price)) or L["price unknown"],
        RETURN_TEXT[how] or how or L["returned"], Ago(time() - mine.returned.time))
    end
    if pace and (on("pace") or on("post")) or usual and on("usual") then
      add("|cffa0a0a0%s|r", PaceSource.Credit())
    end
  end

  -- What it's made from, per craft, down the chain of materials you make.
  lines = materials
  header("materials", L["Materials, per craft%s%s"], costSaid and "" or ": " .. FormatMoney(e.cost),
    ns.DetailShown("paid") and MarkText(boughtNow, boughtPaid, "|cffffd100") or "")
  -- Under a material bought on the auction house: what you paid for it (the ledger addon), e.g. "you paid 1s 20c on
  -- average (40, the latest 1s 30c 3 days ago)". The mark after its price compares it with `each`, the price the
  -- cost counts, which buys past the lowest auction when that one is short.
  local function Marks(itemID, each, resume) -- after an auction material's price
    if not on("paid") then return "" end
    local mine = ns.YourAuctions(itemID)
    local bought = mine and mine.bought
    return MarkText(each, bought and bought.spent / bought.count, resume)
  end
  local function AddPaid(itemID, depth, each)
    if not on("paid") then return end
    local mine = ns.YourAuctions(itemID)
    local bought = mine and mine.bought
    if bought then
      add(L["|cffa0a0a0%syou paid %s on average (%d, the latest %s %s ago)|r"], string.rep("    ", depth),
        FormatMoney(bought.spent / bought.count), bought.count, FormatMoney(bought.price), Ago(time() - bought.time))
    end
  end
  -- What a material priced at its crafting cost is made from, down the chain, with the same choices
  -- and prices as the cost, e.g. "    from 9x Wool Cloth: 1s 80c (20c each)". `visiting` as in
  -- ReagentPrice: the materials being made further up.
  local function AddMadeFrom(itemID, count, spellID, depth, visiting)
    if not on("madeFrom") then return end
    local sub = ns.Recipes[spellID]
    visiting[itemID] = true
    for i = 1, #sub.r, 2 do
      local subID, subCount = sub.r[i], sub.r[i + 1] * count / ns.Yield(sub)
      local price, source, craftedBy = ReagentPrice(subID, visiting)
      add(L["|cffa0a0a0%sfrom %gx %s: %s%s%s%s|r"], string.rep("    ", depth), subCount, ItemName(subID),
        price and FormatMoney(price * subCount) or L["no price"],
        price and string.format(L[" (%s each)"], FormatMoney(price)) or "",
        source == "vendor" and " " .. L["(vendor)"] or source == "crafted" and " " .. L["(crafted)"] or "",
        source == "auction" and not craftedBy and Marks(subID, price, "|cffa0a0a0") or "")
      if craftedBy then AddMadeFrom(subID, subCount, craftedBy, depth + 1, visiting)
      elseif source == "auction" then AddPaid(subID, depth + 1, price) end
    end
    visiting[itemID] = nil
  end
  -- The same from the batch's tree (Plan's nodes), per craft of the batch. AddMadeFrom stays for
  -- materials not priced from a batch (recipes that make no item, or a batch missing a price).
  local function AddNode(node, depth)
    if not on("madeFrom") then return end
    for _, child in ipairs(node.children) do
      local each = child.cost and child.cost / child.count
      local source = child.spellID and "crafted" or select(2, BuyPrice(child.itemID))
      add(L["|cffa0a0a0%sfrom %gx %s: %s%s%s%s|r"], string.rep("    ", depth), child.count / crafts,
        ItemName(child.itemID), child.cost and FormatMoney(child.cost / crafts) or L["no price"],
        each and string.format(L[" (%s each)"], FormatMoney(each)) or "",
        source == "vendor" and " " .. L["(vendor)"] or source == "crafted" and " " .. L["(crafted)"] or "",
        source == "auction" and Marks(child.itemID, each, "|cffa0a0a0") or "")
      if child.spellID then AddNode(child, depth + 1) elseif source == "auction" then AddPaid(child.itemID, depth + 1, each) end
    end
  end
  for _, reagent in ipairs(e.reagents) do
    local note = reagent.priceSource == "vendor" and " " .. L["(vendor)"] or reagent.craftedBy and " " .. L["(crafted)"]
      or ""
    local auction = reagent.priceSource == "auction" and not (reagent.node and reagent.node.spellID or reagent.craftedBy)
    add("%dx %s: %s%s%s", reagent.count, ItemName(reagent.itemID),
      reagent.price and FormatMoney(reagent.price * reagent.count) or L["no price"], note,
      auction and Marks(reagent.itemID, reagent.price, "") or "")
    if reagent.node and reagent.node.spellID then
      AddNode(reagent.node, 1)
    elseif reagent.craftedBy then
      AddMadeFrom(reagent.itemID, reagent.count, reagent.craftedBy, 1, {})
    elseif reagent.priceSource == "auction" then
      AddPaid(reagent.itemID, 1, reagent.price)
    end
  end
  if not r.m then add(L["Makes no item (e.g. an enchant); not priced."]) end
  for _, line in ipairs(ns.ShortLines(batch and batch.short or {})) do add("%s", line) end
  -- Which auction materials are priced from all their auctions (Ladder) and which only from the lowest.
  local seen, unseen = {}, {}
  for _, m in ipairs(batch and batch.auction or {}) do
    local rungs = Ladder(m.itemID)
    if rungs then table.insert(seen, rungs.t or 0) else table.insert(unseen, ItemName(m.itemID)) end
  end
  local notes = on("notes")
  if notes and #seen > 0 then
    add(L["|cffa0a0a0Auction materials are priced from every auction seen of them, cheapest first (the oldest %s " ..
      "ago).|r"],
      Ago(time() - math.min(unpack(seen))))
  end
  -- What you already hold of the batch's materials to buy (costs stay at market prices).
  local have = {}
  for _, list in ipairs({ batch and batch.auction or {}, batch and batch.vendor or {} }) do
    for _, m in ipairs(list) do
      local owned, by = ns.Owned(m.itemID)
      if owned > 0 then
        table.insert(have, string.format(L["%d of %d %s (%s)"], math.min(owned, m.count), m.count, ItemName(m.itemID),
          OwnedBy(by)))
      end
    end
  end
  if notes and #have > 0 then add(L["You have: %s. The shopping list leaves them out."], table.concat(have, ", ")) end
  if notes and #unseen > 0 then
    add(L["|cffa0a0a0Only the lowest price known for %s: select it in Auctionator's search results, or do a " ..
      "full scan with \"alternate slower scan mode\" on, to price every auction.|r"], table.concat(unseen, ", "))
  end

  lines = rest
  -- Batch sizes (ns.BatchSteps): what more crafts cost each as the cheaper auctions run out, and the best size.
  local steps = r.m and ns.BatchSteps(spellID, sellTo, true)
  local why = steps and steps.why
  if steps and (#steps.steps > 0 or why == "pace" or why == "thin" or why == "gold" or why == "high") then
    local was = skip
    -- With no sales data (steps.blind) no size is the best: only how far the materials are worth buying.
    local best = steps.best
    header("batchSizes", not best and (why == "loss" and L["Batch sizes: none makes a profit"] or L["Batch sizes"])
      or steps.blind and (best == 1 and L["Batch sizes: worth buying up to %d craft"]
        or L["Batch sizes: worth buying up to %d crafts"])
      or best == 1 and L["Batch sizes: best %d craft"] or L["Batch sizes: best %d crafts"], best)
    if #steps.steps > 0 then
      add(L["|cffa0a0a0What each craft costs as the cheaper auctions run out, and the batch's profit up to there.|r"])
    end
    if steps.best and steps.blind then
      add(L["|cffffd100How many will sell isn't known (%s): this is only how far the materials are worth buying.|r"],
        ns.Uses("pace") and L["AHledger has no sales of it"] or L["sales data needs AHledger"])
    end
    for i, s in ipairs(steps.steps) do
      if i > 8 then add(L["|cffa0a0a0  and %d more|r"], #steps.steps - 8) break end
      local range = s.from == s.to and tostring(s.to) or (s.from .. "-" .. s.to)
      local jump = s.jump and string.format(L[" (%s %s to %s)"], ItemName(s.jump.itemID), FormatMoney(s.jump.from),
        FormatMoney(s.jump.to)) or ""
      if s.each > s.revenue then -- these crafts lose; past the best, so do all after them: the table stops
        add(L["  |cffff4040%s: %s each%s, more than the %s one sells for|r"], range, FormatMoney(s.each), jump,
          FormatMoney(s.revenue))
        if not steps.best or s.from > steps.best then break end
      else
        local isBest = steps.best and s.from <= steps.best and steps.best <= s.to
        local past = steps.best and s.from > steps.best -- left out: why is under the table
        add(L["  %s%s: %s each%s, profit %s%s"], isBest and "|cff40c040" or past and "|cffa0a0a0" or "", range,
          FormatMoney(s.each), jump, FormatMoney(s.profit), isBest
          and (steps.blind and L[" (up to here)|r"] or L[" (best)|r"]) or past and "|r" or "")
      end
    end
    local jump, stop = steps.jump, steps.stop
    local function Note(text, ...) add("|cffa0a0a0" .. text .. "|r", ...) end
    local paceItem = steps.paceItem and " (" .. ItemName(steps.paceItem) .. ")" or ""
    if stop == "jump" then
      Note(L["Stops at %d: the next craft costs %d%% more (%s %s to %s)."], jump.crafts, jump.pct,
        ItemName(jump.itemID), FormatMoney(jump.from), FormatMoney(jump.to))
    elseif stop == "margin" then
      Note(L["Stops at %d: the next craft makes %s, under the %d%% it needs (%d%% of the first craft's %d%%, at least " ..
        "%d%%)."], steps.best, steps.nextMargin and math.floor(steps.nextMargin * 100 + 0.5) .. "%" or L["less"],
        math.floor(steps.need * 100 + 0.5), ns.KeepMarginPct(), math.floor(steps.firstMargin * 100 + 0.5),
        ns.MinMarginPct())
    elseif stop == "gold" then
      Note(L["Stops at %d: what your gold buys (%s)."], steps.best, FormatMoney(ns.Money() or 0))
    elseif stop == "listed" then
      Note(L["Stops at %d: the materials your last scan listed."], steps.best)
    elseif stop == "pace" then
      Note(L["Stops at %d: what sells in %s days%s, at AHledger's pace."], steps.best, ns.PaceDays()[2], paceItem)
    elseif stop == "max" then
      Note(L["Stops at %d, the most crafts TiboCraftProfit works out."], steps.best)
    elseif why == "thin" or why == "high" then
      Note(L["No best size: one craft makes %d%%, under the least %d%% set in Settings, Prices."],
        math.floor(steps.firstMargin * 100 + 0.5), ns.MinMarginPct())
    elseif why == "gold" then
      Note(L["Your gold (%s) doesn't pay for one craft."], FormatMoney(ns.Money() or 0))
    elseif why == "pace" and steps.paceItem then
      Note(L["Not one craft's worth of %s sells in %s days (AHledger's pace)."], ItemName(steps.paceItem),
        ns.PaceDays()[2])
    elseif why == "pace" then
      Note(L["Not one craft's worth sells in %s days (AHledger's pace)."], ns.PaceDays()[2])
    elseif why == "flat" then
      Note(L["Its materials cost the same at any size: only their lowest auction is known (Scan materials " ..
        "prices every auction), or vendors sell them."])
    end
    local counted = steps.counted
    if counted then -- what the table and the notes above count the sale at
      Note(L["One craft's sale counts for %s, not today's %s: a price more than %d%% over the usual may not hold " ..
        "for a batch."], FormatMoney(counted.sale), FormatMoney(counted.today), math.floor((HighPrice() - 1) * 100 + 0.5))
    end
    if why == "pace" or stop == "pace" or counted then
      Note("%s", PaceSource.Credit())
    end
    skip = was
  end

  if e.disenchant and ns.ShowDisenchant() then
    header("disenchant", r.m[2] > 1 and L["Disenchant, each of %d"] or L["Disenchant"], r.m[2])
    for _, o in ipairs(e.disenchant) do
      add(L["  %s%% %s%s: %s each%s"], o.chance, o.min == o.max and o.min or (o.min .. "-" .. o.max),
        "x " .. ItemName(o.itemID), FormatMoney(o.price), o.to == "vendor"
        and string.format(L["  |cffa0a0a0(Safe: the vendor's %s, it doesn't sell fast)|r"], FormatMoney(o.safe))
        or o.safe and o.price and o.safe < o.price and string.format(L["  |cffa0a0a0(Safe: %s)|r"], FormatMoney(o.safe))
        or "")
    end
    add(L["Disenchant value (after cut): %s"], FormatMoney(e.deValue))
    -- Who can: one of your characters with the Enchanting it needs; only the crafter for an item bound on pickup.
    local can, need, who, bop = ns.WhoDisenchants(r.m[1], spellID)
    if need then
      local name = who and who:match("^(%S+)")
      local skill = who and (ns.AllCharacters()[who].skills or {}).Enchanting or 0
      add(L["Needs Enchanting %d, %s: %s"], need, bop and L["binds on pickup, so whoever crafts it disenchants it"]
        or bop == false and L["binds on equip, so any of your characters can"] or L["binding not known yet"],
        can and string.format(L["|cff40c040%s can|r"], name) or string.format("|cffff4040%s|r",
        bop and (name and string.format(L["%s crafts it, with Enchanting %d"], name, skill)
          or L["none of your characters knows the recipe"])
        or name and string.format(L["your best, %s, has Enchanting %d"], name, skill)
        or L["none of your characters has Enchanting"]))
    end
    add(L["Disenchant profit: %s%s"], FormatMoney(e.deProfit),
      e.deProfit and e.profit and e.deProfit > e.profit and L["  |cff40c040(better than selling)|r"] or "")
  end

  -- The skill colors, at the skill of whoever knows it: always shown.
  skip = false
  add(" ")
  add("|cffffd100%s|r", L["Skill"])
  local crafter, theirs
  if #sources > 0 then crafter, theirs = ns.KnownByOther(spellID) end
  if crafter then
    local other = ns.Color(spellID, theirs)
    add(L["Known by %s. Skill points: yellow from %s, grey from %s%s"], crafter:match("^(%S+)") or crafter, r.y or "?",
      r.g or "?", other and theirs
      and string.format(L[" (|c%s%s|r at their %d)"], ns.ColorCodes[other], ColorText(other), theirs) or "")
  else
    add(#sources == 0 and L["Known. Skill points: yellow from %s, grey from %s%s"]
      or L["Skill points: yellow from %s, grey from %s%s"], r.y or "?", r.g or "?",
      color and string.format(L[" (|c%s%s|r at your %d)"], ns.ColorCodes[color], ColorText(color), skill) or "")
  end

  -- Where to learn it only matters if this character doesn't know it yet.
  if #sources > 0 then header("learn", L["Learn"]) end
  for _, source in ipairs(sources) do
    if source == "trainer" then
      local trainer = TrainerSkill(spellID)
      add(not trainer and L["Trainer: learn level unknown (visit a trainer to record it)"]
        or skill and skill < trainer and L["Trainer: learn at skill %s (needs %d more skill)"]
        or L["Trainer: learn at skill %s"], trainer, trainer and skill and trainer - skill)
      -- What the trainer charges (recorded at a trainer, else SkillUp Forever's base fee), and how many crafts at
      -- this batch's profit pay it back.
      local seen = Recorded("trainer", spellID)
      local skillUp = not (seen and seen.cost) and SkillUpTrainer(spellID)
      local cost = seen and seen.cost or skillUp and skillUp.cost
      if cost and cost > 0 then
        local payback = e.profit and e.profit > 0 and math.ceil(cost / e.profit)
        add(L["  Training: %s%s, %s"], FormatMoney(cost), skillUp and L[" (SkillUp Forever, before discounts)"] or "",
          payback and string.format(payback == 1 and L["paid back after %d craft"] or L["paid back after %d crafts"],
          payback) or L["not paid back at these prices"])
      end
    elseif source == "trainer_inferred" then
      add(L["Probably a trainer: learn level unknown (visit a trainer to record it)"])
    elseif source == "unknown" then
      add(L["Source unknown; the game data looks incomplete, so it may not be obtainable"])
    elseif source == "item" then
      for i = 1, #r.ri, 2 do
        local itemID, supply = r.ri[i], ns.VendorSupply(r.ri[i])
        local where = supply == "unlimited" and string.format(L["vendor %s"], FormatMoney(VendorCost(ns.Items[itemID].b)))
          or supply == "limited" and string.format(L["vendor (limited) %s"], FormatMoney(VendorCost(ns.Items[itemID].b)))
          or AuctionWhere(itemID)
        add(L["%s: learn at skill %d, %s"], ItemName(itemID), r.ri[i + 1], where)
      end
    end
  end
  local where, fromSkillUp = ns.PatternWhere(spellID)
  if #sources > 0 and where then
    for _, line in ipairs(where) do add("  %s", WhereText(line)) end
    if fromSkillUp then add(L["  |cffa0a0a0(where from SkillUp Forever)|r"]) end
  end

  if r.x then table.insert(advice, warnAt, string.format(L["|cffff4040Data issue: %s|r"], table.concat(r.x, ", "))) end
  if warning then table.insert(advice, warnAt, "|cffff4040" .. warning .. "|r") end
  local all = {}
  for _, section in ipairs({ advice, materials, sell, sale, rest }) do
    for _, line in ipairs(section) do
      if #all > 0 or line ~= " " then table.insert(all, line) end
    end
  end
  return { title = string.format("|cffffd100%s|r (%s)", r.n, ns.ProfessionText(r.p)), summary = summary, lines = all }
end

-- The same as lines of text, for chat: the name, the summary's rows as "label: value", then the rest.
function ns.BreakdownLines(spellID, sellTo, crafts)
  local details = ns.RecipeDetails(spellID, sellTo, crafts)
  local lines = { details.title }
  for _, row in ipairs(details.summary) do table.insert(lines, row[1] .. ": " .. row[2]) end
  if #details.summary > 0 and #details.lines > 0 then table.insert(lines, " ") end
  for _, line in ipairs(details.lines) do table.insert(lines, line) end
  return lines
end

local function FindRecipe(query)
  query = query:lower()
  local partial
  for spellID, recipe in pairs(ns.Recipes) do
    local name = recipe.n:lower()
    if name == query then return spellID end
    if not partial and name:find(query, 1, true) then partial = spellID end
  end
  return partial
end

local function PrintTop(limit, profession)
  local filter = "mine"
  local hasSkills = false
  for name in pairs(ns.ProfessionNames) do if ns.SkillLevel(name) then hasSkills = true end end
  if not hasSkills then filter = "all" end
  local rows = {}
  for _, e in ipairs(ns.Rank(filter, profession)) do
    if e.profit then table.insert(rows, e) end
  end
  ns.SortRows(rows, "profit")
  local note = filter == "all" and L["; no professions detected, showing all recipes"] or L[", known or learnable"]
  if profession then
    print(string.format(L["|cffffd100Top %d crafts for %s|r (%d fully priced%s)"], limit,
      ns.ProfessionText(profession), #rows, note))
  else
    print(string.format(L["|cffffd100Top %d crafts|r (%d fully priced%s)"], limit, #rows, note))
  end
  for i = 1, math.min(limit, #rows) do
    local e = rows[i]
    local color = e.color and ("|c" .. ns.ColorCodes[e.color]) or ""
    print(string.format("%2d. %s%s|r (%s): %s%s%s", i, color, e.recipe.n, ns.ProfessionText(e.recipe.p),
      FormatMoney(e.profit), e.known and "" or L["  (not learned)"],
      e.belowVendor and "  |cffff4040" .. L["(vendor)"] .. "|r" or ""))
  end
end

-- Case-insensitive profession name match, in English or as the window shows it, e.g. "leatherworking" ->
-- "Leatherworking".
local function ProfessionName(text)
  if text == "" then return nil end
  for name in pairs(ns.ProfessionNames) do
    if name:lower() == text:lower() or ns.ProfessionText(name):lower() == text:lower() then return name end
  end
  return false
end

-- Alternatives read through another addon (TiboHub's surfaces): { name, check, game
-- function, ... }, check() -> true, or false and what's missing.
local STATES = { old = "too old a version", disabled = "installed, not loaded", absent = "not installed" }
local function Via(name, check, ...) return { name, check = check, ... } end
local function Serves(surface, need, has) -- the surface's provider serves `need`, and has() says yes
  return function()
    local s = surface.Status(need)
    if not s then return false, "no addon for it" end
    if s.state ~= "ok" then return false, STATES[s.state] end
    if has then return has() end
    return true
  end
end
local function CraftingHas(name) return function() return Crafting.Supports(name), "no " .. name end end
local function MarketHas(capability) return function() return Market.Has(capability) end end
local function Loaded(provider) -- the addon behind one of ns.Adapters
  return function()
    if Data.Registry.Ok(provider) then return true end
    return false, STATES[Data.Registry.Status(provider).state]
  end
end
local pricesName = select(2, Addon(Data.Registry.Pick("prices"))) or "?"
local function PriceDatabase() return Prices.ItemIds() ~= nil, "its price database can't be read" end

-- /tcp debug: which game API each feature uses on this client. Each feature lists alternatives
-- in the order the code tries them, as { name, function, ... } (or Via's); the first whose functions all
-- exist is in use. Keep in step with the code when adding or changing an API call.
local API_FEATURES = {
  { "Prices", Via(pricesName, Serves(Prices)), optional = true },
  { "Price updates", Via(pricesName, Serves(Prices)), optional = true },
  { "Skill levels", { "C_SkillInfo", "C_SkillInfo.GetNumSkillLines", "C_SkillInfo.GetSkillLineInfo" },
    { "skill list", "GetNumSkillLines", "GetSkillLineInfo" },
    { "professions", "GetProfessions", "GetProfessionInfo" } },
  { "Known recipes", { "C_TradeSkillUI", "C_TradeSkillUI.GetAllRecipeIDs", "C_TradeSkillUI.GetRecipeInfo" },
    { "Classic trade skills", "GetTradeSkillLine", "GetNumTradeSkills", "GetTradeSkillInfo" } },
  { "Known recipes (craft window)", { "Classic crafts", "GetCraftDisplaySkillLine", "GetNumCrafts", "GetCraftInfo" },
    optional = true },
  { "Open recipe", { "C_TradeSkillUI", "C_TradeSkillUI.OpenRecipe" },
    { "select in open Classic window", "GetTradeSkillLine", "GetNumTradeSkills", "GetTradeSkillInfo" } },
  { "Trainer recording", { "trainer services", "GetNumTrainerServices", "GetTrainerServiceInfo",
    "GetTrainerServiceSkillReq" } },
  { "Trainer filters", { "trainer filters", "GetTrainerServiceTypeFilter", "SetTrainerServiceTypeFilter" },
    optional = true },
  { "Materials you hold", { "C_Item", "C_Item.GetItemCount" }, { "global", "GetItemCount" }, optional = true },
  { "Client language", { "GetLocale", "GetLocale" }, optional = true },
  { "Merchant recording", { "C_MerchantFrame", "C_MerchantFrame.GetItemInfo", "GetMerchantNumItems", "GetMerchantItemID" },
    { "Classic merchant", "GetMerchantItemInfo", "GetMerchantNumItems", "GetMerchantItemID" } },
  { "Disenchant (items not in data)", { "C_Item", "C_Item.GetItemInfo" }, { "GetItemInfo", "GetItemInfo" } },
  { "Legacy perks (Master Chef, Bartering)", { "C_Traits", "C_Traits.GetConfigIDByTreeID", "C_Traits.GetNodeInfo" },
    optional = true },
  { "Disenchant recording", { "loot source", "GetLootSourceInfo", "C_Item.GetItemIDByGUID", "GetNumLootItems",
    "GetLootSlotLink", "GetLootSlotInfo" },
    { "bag click", "C_Container.UseContainerItem", "C_Container.GetContainerItemID", "SpellIsTargeting",
      "GetNumLootItems", "GetLootSlotLink", "GetLootSlotInfo" },
    { "bag click (old API)", "UseContainerItem", "GetContainerItemID", "SpellIsTargeting", "GetNumLootItems",
      "GetLootSlotLink", "GetLootSlotInfo" } },
  { "Craft and disenchant casts", { "the player's only", check = function()
      return UIParent and UIParent.RegisterUnitEvent ~= nil, "no frame:RegisterUnitEvent" end },
    { "every unit's" } },
  { "Disenchant deals (item list)", Via(pricesName .. " price database", PriceDatabase),
    Via("TiboCraftProfit's item data", Serves(Prices)) },
  { "Disenchant deals (load items)", { "C_Item", "C_Item.RequestLoadItemDataByID" }, optional = true },
  { "Disenchant (skip non-gear)", { "C_Item", "C_Item.GetItemInfoInstant" }, { "GetItemInfoInstant", "GetItemInfoInstant" },
    optional = true },
  { "Disenchant deals (AH search)", Via(Market.name, MarketHas("search")), optional = true },
  { "Pattern last seen", Via(pricesName, Serves(Prices)), optional = true },
  { "Stock column", Via(PaceSource.provider.name, Loaded(PaceSource.provider)), optional = true, integration = "pace" },
  { "Posting duration (realm time)", { "GetGameTime", "GetGameTime" }, optional = true },
  { "Best batch: your gold", { "GetMoney", "GetMoney" }, optional = true },
  { "Your last sale and return", Via(Ledger.provider.name .. " logs", Loaded(Ledger.provider)), optional = true,
    integration = "ledger" },
  { "Flow tab: purchases and sales", Via(Ledger.provider.name .. " logs", Loaded(Ledger.provider)), optional = true,
    integration = "ledger" },
  { "Flow tab: sales by the client's item names", { "C_Item", "C_Item.GetItemInfo" }, { "GetItemInfo", "GetItemInfo" },
    optional = true },
  { "Trainer levels and fees", Via(craftingName, Serves(Crafting, nil, CraftingHas("RecipeRequirement"))),
    optional = true, integration = "crafting" },
  { "Where patterns come from", Via(craftingName, Serves(Crafting, nil, CraftingHas("RecipeSources"))),
    optional = true, integration = "crafting" },
  { "Recipes to resell: their vendors", Via(vendorsName, Serves(Vendors)), optional = true, integration = "vendors" },
  { "Recipes to resell: zone names", { "C_Map", "C_Map.GetAreaInfo" }, optional = true },
  { "Recipes to resell: mark on the map", { "C_Map", "C_Map.SetUserWaypoint", "C_Map.CanSetUserWaypointOnMap",
    "C_Map.GetMapChildrenInfo", "UiMapPoint.CreateFromCoordinates" }, optional = true },
  { "Recipes to resell: trips and routes", Via(travelName, Serves(Travel)), optional = true, integration = "travel" },
  { "Recipes to resell: marks in the vendor's window", { "MerchantFrame", "MerchantFrame_UpdateMerchantInfo",
    "MerchantFrame_UpdateBuybackInfo", "MerchantItem1ItemButton", "GetMerchantItemID" }, optional = true },
  { "Recipes to resell: alert", { "RaidNotice_AddMessage", "RaidNotice_AddMessage", "PlaySound" }, optional = true },
  { "Recipes to resell: vendors' stock by visit", { "UnitGUID", "UnitGUID" }, optional = true },
  { "Recipes to resell: usual price", Via(pricesName .. " price database", PriceDatabase), optional = true },
  { "Recipes to resell: your reputation", { "C_Reputation", "C_Reputation.GetNumFactions",
    "C_Reputation.GetFactionDataByIndex" }, { "reputation list", "GetNumFactions", "GetFactionInfo" }, optional = true },
  { "Leveling path (/tcp path)", Via(craftingName, Serves(Crafting, nil, CraftingHas("Professions"))),
    optional = true, integration = "crafting" },
  { "Patterns in quick scans", Via(Market.name .. " scan event", MarketHas("quickScan")), optional = true },
  { "Vendor prices from the game", { "C_Item", "C_Item.IsItemDataCachedByID", "C_Item.GetItemInfo" },
    { "GetItemInfo", "C_Item.IsItemDataCachedByID", "GetItemInfo" }, optional = true },
  { "Recipe materials from the game", { "C_TradeSkillUI", "C_TradeSkillUI.GetRecipeSchematic" }, optional = true },
  { "List icons", { "C_Item", "C_Item.GetItemIconByID" }, { "GetItemIcon", "GetItemIcon" }, optional = true },
  { "Shopping lists", Via(Market.name, MarketHas("shoppingList")), optional = true },
  { "Deleting shopping lists", Via(Market.name, MarketHas("deleteLists")), optional = true },
  { "Create All time", { "Professions window", "C_TradeSkillUI.GetCraftableCount", "EventRegistry.RegisterCallback" },
    optional = true },
  { "Link in the game's options", { "Settings", "Settings.RegisterCanvasLayoutCategory", "Settings.RegisterAddOnCategory" },
    { "Interface options", "InterfaceOptions_AddCategory" }, optional = true },
  { "Cast times (gold per hour)", { "C_Spell", "C_Spell.GetSpellInfo" }, { "GetSpellInfo", "GetSpellInfo" },
    optional = true },
  { "Listed quantities", Via(pricesName .. " price database", PriceDatabase), optional = true },
  { "Market depth (full scans)", Via(Market.name .. " scan event", MarketHas("fullScan")), optional = true },
  { "Market depth (item searches)", { "C_AuctionHouse", "C_AuctionHouse.GetNumCommoditySearchResults",
    "C_AuctionHouse.GetCommoditySearchResultInfo", "C_AuctionHouse.HasFullCommoditySearchResults" }, optional = true },
  { "Material scan", Via(Market.name .. " search queue", MarketHas("searchItem"), "C_AuctionHouse.MakeItemKey"),
    optional = true },
  { "Item tooltip", { "tooltip data", "TooltipDataProcessor.AddTooltipPostCall", "Enum.TooltipDataType" },
    { "OnTooltipSetItem", "GameTooltip.HookScript", "GameTooltip.GetItem" } },
  { "Addon version", { "C_AddOns", "C_AddOns.GetAddOnMetadata" }, { "GetAddOnMetadata", "GetAddOnMetadata" },
    optional = true },
  { "Minimap button", { "TiboKit's", "TiboKit.MinimapButton", "Minimap" }, optional = true },
}

local function Exists(path)
  local value = _G
  for key in path:gmatch("[^.]+") do
    if type(value) ~= "table" then return false end
    value = value[key]
  end
  return value ~= nil
end

-- Plain text (no color codes) so it pastes cleanly into a bug report.
local function DebugText()
  local lines = {}
  local function add(fmt, ...) table.insert(lines, string.format(fmt, ...)) end
  local version, build, _, interface = GetBuildInfo()
  local metadata = C_AddOns and C_AddOns.GetAddOnMetadata or GetAddOnMetadata
  local addonVersion = metadata and metadata(addonName, "Version")
  -- The packager fills in the version from the release tag; a copy from git still has the placeholder.
  if addonVersion and addonVersion:find("^@") then addonVersion = "dev" end
  add("TiboCraftProfit %s: client %s.%s, interface %s, data build %s", addonVersion or "?", version, build,
    tostring(interface), ns.DataBuild or "?")
  local function Count(t) local n = 0 for _ in pairs(t or {}) do n = n + 1 end return n end
  add("From the game instead of the data: %d vendor prices, %d recipes' materials", Count(TiboCraftProfitDB.liveSell),
    Count(TiboCraftProfitDB.liveRecipes))
  add("Legacy perks read: Master Chef %d of %d, Bartering %d of %d", ns.MasterChefRanks(), ns.MASTER_CHEF_RANKS,
    ns.BarteringRanks(), ns.BARTERING_RANKS)
  for _, feature in ipairs(API_FEATURES) do
    local using, missing = nil, {}
    for a = 2, #feature do
      local alternative = feature[a]
      local absent = {}
      for i = 2, #alternative do
        if not Exists(alternative[i]) then table.insert(absent, alternative[i]) end
      end
      local why = #absent > 0 and { "no " .. table.concat(absent, ", ") } or {}
      if alternative.check then
        local ok, lacking = alternative.check()
        if not ok then table.insert(why, lacking or "not there") end
      end
      if #why == 0 then using = alternative[1] break end
      table.insert(missing, alternative[1] .. " (" .. table.concat(why, "; ") .. ")")
    end
    if using then
      add("  %s: %s%s", feature[1], using, feature.integration and ns.SwitchedOff(feature.integration)
        and " (switched off in Settings)" or "")
    else
      add("  %s: %s%s", feature[1], feature.optional and "not available, " or "MISSING, ", table.concat(missing, "; "))
    end
  end
  local professions, known = {}, 0
  for name, skill in pairs(TiboCraftProfitCharDB.skills) do table.insert(professions, name .. " " .. skill) end
  for _, recipes in pairs(TiboCraftProfitCharDB.known) do for _ in pairs(recipes) do known = known + 1 end end
  local trainer, merchant, disenchants = 0, 0, 0
  for _ in pairs(TiboCraftProfitDB.trainer) do trainer = trainer + 1 end
  for _ in pairs(TiboCraftProfitDB.merchant) do merchant = merchant + 1 end
  for _, d in pairs(TiboCraftProfitDB.disenchant) do disenchants = disenchants + d.n end
  table.sort(professions)
  add("  Character: %s; %d known recipes", #professions > 0 and table.concat(professions, ", ")
    or "no professions detected", known)
  add("  Recorded: %d trainer recipes, %d merchant items, %d disenchant%s", trainer, merchant, disenchants,
    disenchants == 1 and "" or "s")
  return table.concat(lines, "\n")
end

SLASH_TIBOCRAFTPROFIT1 = "/tibocraftprofit"
SLASH_TIBOCRAFTPROFIT2 = "/tcp"
SlashCmdList.TIBOCRAFTPROFIT = function(msg)
  msg = strtrim(msg or "")
  local cmd, rest = msg:match("^(%S*)%s*(.-)$")
  if cmd == "" then
    if ns.ToggleWindow then ns.ToggleWindow() end
  elseif cmd == "help" then
    print(L["/tcp - open the TiboCraftProfit window"])
    print(L["/tcp config - TiboCraftProfit's settings"])
    print(L["/tcp top [count] [profession] - most profitable known or learnable crafts"])
    print(L["/tcp <recipe name> - cost and profit breakdown for one recipe"])
    print(L["/tcp path - level Enchanting and your other profession together, from SkillUp Forever's routes"])
    print(L["/tcp tooltip - show or hide craft costs and disenchant values in item tooltips"])
    print(L["/tcp lists - delete the shopping lists TiboCraftProfit made"])
    print(L["/tcp minimap - show or hide the minimap button"])
    print(L["/tcp changelog - what's new in each update"])
    print(L["For bug reports and sharing data:"])
    print(L["/tcp export - copy what you've recorded (trainers, merchants and disenchants) to share"])
    print(L["/tcp debug - details to include in a bug report"])
    print(L["/tcp testdisenchant - show the \"didn't expect\" popup after your next disenchant"])
  elseif cmd == "top" then
    local count, profession = rest:match("^(%d*)%s*(.-)$")
    local name = ProfessionName(profession)
    if name == false then print(string.format(L["Unknown profession \"%s\""], profession)) return end
    PrintTop(tonumber(count) or 10, name)
  elseif cmd == "path" then
    ns.ShowPath()
  elseif cmd == "export" then
    if ns.ShowExport then ns.ShowExport() end
  elseif cmd == "changelog" then
    if ns.ShowChangelog then ns.ShowChangelog() end
  elseif cmd == "testdisenchant" then
    if ns.TestNextDisenchant then ns.TestNextDisenchant() end
  elseif cmd == "debug" then
    if ns.ShowText then
      ns.ShowText(L["TiboCraftProfit: debug info"], L["Press Ctrl+C (Cmd+C on Mac) to copy, then paste it into your " ..
        "bug report, a comment on TiboCraftProfit's CurseForge page."], DebugText())
    else
      print(DebugText())
    end
  elseif cmd == "config" or cmd == "options" then
    if ns.OpenOptions then ns.OpenOptions() end
  elseif cmd == "lists" then
    if ns.AskDeleteLists then ns.AskDeleteLists() end
  elseif cmd == "minimap" then
    if ns.ToggleMinimapButton then ns.ToggleMinimapButton() end
  elseif cmd == "tooltip" then
    if ns.ToggleTooltip then ns.ToggleTooltip() end
  elseif cmd == "rested" then -- rested XP is TiboKit's: runs /tibo rested
    TiboKit.RunCommand("rested " .. rest)
  else
    local spellID = FindRecipe(msg)
    if not spellID then print(string.format(L["No recipe matching \"%s\""], msg)) return end
    for i, line in ipairs(ns.BreakdownLines(spellID)) do
      if line ~= " " then print((i == 1 and "" or "  ") .. line) end
    end
  end
end

-- What to say while the game is newer than the data, or nil. Vendor prices and your recipes' materials come from the
-- game (ns.SellValue, Known.lua); the rest may be out of date until TiboCraftProfit's data is regenerated.
function ns.OldData()
  local _, build = GetBuildInfo()
  local dataBuild = tonumber(ns.DataBuild and ns.DataBuild:match("(%d+)$"))
  if not (tonumber(build) and dataBuild and tonumber(build) > dataBuild) then return nil end
  return string.format(L["TiboCraftProfit's data is from client build %d, and your game is %s. It takes vendor prices " ..
    "and your recipes' materials from the game; skill levels and other recipes may be out of date until " ..
    "TiboCraftProfit is updated."], dataBuild, build)
end

-- Called when prices, recordings or known recipes change; the window replaces it.
function ns.Refresh() end

local frame = CreateFrame("Frame")
frame:RegisterEvent("PLAYER_LOGIN")
frame:RegisterEvent("GET_ITEM_INFO_RECEIVED")
-- The Legacy perks again when the traits load or change (ns.ReadLegacy).
local TRAIT_EVENTS = { PLAYER_ENTERING_WORLD = true, TRAIT_CONFIG_LIST_UPDATED = true, TRAIT_CONFIG_UPDATED = true,
  TRAIT_NODE_CHANGED = true }
for event in pairs(TRAIT_EVENTS) do pcall(frame.RegisterEvent, frame, event) end -- not every client has every event
frame:SetScript("OnEvent", function(_, event, itemID)
  if TRAIT_EVENTS[event] then
    if ns.ReadLegacy() then ns.Refresh() end
    return
  end
  if event == "GET_ITEM_INFO_RECEIVED" then
    -- Only the first time: the game drops and reloads items, and each reload would redraw the window.
    if requested[itemID] == true then
      requested[itemID] = "loaded"
      ns.Refresh()
    end
    return
  end
  Prices.OnChanged(addonName, function()
    usualLows = {} -- UsualLow's
    ns.Refresh()
  end)
  ns.WatchMarket()
  ns.ReadLegacy()
end)
