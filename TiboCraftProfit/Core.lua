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
--   cd cooldown in seconds (a minute or more), cg the group sharing it (the client's spell category, e.g. 310 for
--     the transmutes); from the client tables, not seen in game (ns.Cooldown). ns.CooldownGroups: cg -> the
--     category's English name in the client ("Transmute - Alchemy"), shown through ns.L
-- Data/Items.lua, keyed by item ID: n name, q quality, b vendor buy price, v vendor sell price (copper),
--   vs sold by vendors in unlimited supply, vl sold by vendors in limited supply
--   ns.NoVendor {[itemID] = 1, ...} items no vendor buys, whatever sell price they have (v and the game's)
-- Data/Disenchant.lua, keyed by disenchant bracket: c item class, q quality, lo..hi item level,
--   s Enchanting skill needed (the client's: 1 in Forever, where any Enchanting disenchants anything),
--   id the lowest item ID it's for (a split of tools/disenchant.py, keyed by minus its client bracket),
--   r {itemID, chance %, min, max, ...} results (from tools/disenchant.py; each chance is its material's own, so
--   they may sum over 100), i {itemID, ...} items in the client data that disenchant this way;
--   ns.NoDisenchant {itemID, ...} gear that can't be
-- TiboCraftProfitDB (see Record.lua) adds trainer skills and merchant items seen since the data was built.
-- License: GPL-3.0-or-later.

local L = ns.L
local AH_CUT = 0.05 -- faction auction house; neutral auction houses aren't supported
ns.AH_CUT = AH_CUT

-- What TiboCraftProfit reads from other addons, all through TiboHub's surfaces: prices, profession routes and who
-- sells an item, and, under the names the rest of TiboCraftProfit knows them by (ns.Adapters), the auction addon's
-- other services (Market: TiboHub.AuctionHouse, with this addon's name passed on), sales (Pace: TiboHub.Sales) and
-- your trades (Ledger: TiboHub.Ledger), and shopping lists to paste (Lists: TiboHub.Lists). Which addon is behind each is the hub's to know: what is there is asked of it
-- by feature (TiboHub.Has), and each one's `key` and `name`, to show, are the addon's at the time they're asked.
local Data = TiboHub
local Prices, Crafting, Vendors, Travel = Data.Prices, Data.Crafting, Data.Vendors, Data.Travel
-- The feature each kind of data TiboCraftProfit reads comes down to, by surface.
local FEATURES = { prices = "prices.Price", sales = "sales.Row", ledger = "ledger.Log",
  crafting = "crafting.RecipeRequirement", vendors = "vendors.Sellers", travel = "travel.Seconds",
  inventory = "inventory.Count", auctionhouse = "auctionhouse", lists = "lists.Line" }
-- The addon that gives surface `key`'s data now, else the one that would: its folder name, its name and its state
-- ("ok", or why not). For prices, not one switched off (TiboCraftProfitDB.off) while another is loaded.
local function SourceOf(key)
  return Data.SourceKey(FEATURES[key], key == "prices" and TiboCraftProfitDB and TiboCraftProfitDB.off or nil)
end
-- Its name, for the texts that name the addon the data comes from; "?" with none known.
function ns.ProviderName(key)
  local _, name = SourceOf(key)
  return name or "?"
end
local function Seam(surface, key, own)
  return setmetatable(own, { __index = function(_, field)
    if field == "key" then return (SourceOf(key)) end
    if field == "name" then return ns.ProviderName(key) end
    return surface[field]
  end })
end
local AuctionHouse = Data.AuctionHouse
ns.Adapters = {
  Market = Seam(AuctionHouse, "auctionhouse", {
    SearchTerm = function(name, quantity, most) return AuctionHouse.SearchTerm(addonName, name, quantity, most) end,
    MakeList = function(name, terms) AuctionHouse.MakeList(addonName, name, terms) end,
    Search = function(names, loose) AuctionHouse.Search(addonName, names, loose) end }),
  Pace = Seam(Data.Sales, "sales", {
    -- the rows' provider's credit line, else ours naming it
    Credit = function()
      return Data.Sales.Credit() or string.format(L["Prices from %s"], ns.ProviderName("sales"))
    end }),
  Ledger = Seam(Data.Ledger, "ledger", {}),
  Lists = Seam(Data.Lists, "lists", {}),
}
local Market, PaceSource, Ledger = ns.Adapters.Market, ns.Adapters.Pace, ns.Adapters.Ledger

-- The sell price of one of an item: the game's own once it has the item's data (server hotfixes change it
-- before TiboCraftProfit's data), else the last one it gave (TiboCraftProfitDB.liveSell, kept while it differs from the data), else
-- the data's. Read only for cached items, so pricing a list asks the server for nothing.
local sellRead = {}
function ns.SellPrice(itemID)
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

-- What a vendor pays for one of an item; 0: vendors don't buy it, though the game may still give it a price
-- (Blinding Powder, seen in game).
function ns.SellValue(itemID) return ns.NoVendor[itemID] and 0 or ns.SellPrice(itemID) end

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
  -- A split (de.id) wins over the client bracket its items are also in the range of.
  local found
  for bracket, de in pairs(ns.Disenchant) do
    if de.c == class and de.q == quality and level >= de.lo and level <= de.hi and itemID >= (de.id or 0) then
      found = bracket
      if de.id then break end
    end
  end
  DisenchantBracket[itemID] = found or false
  return found
end

-- Enchanting skill needed to disenchant the item, or nil if unknown or not disenchantable.
function ns.DisenchantSkill(itemID)
  local bracket = FindBracket(itemID)
  return bracket and ns.Disenchant[bracket].s
end

-- Whether disenchanting the item gives the same material every time, or all but 1 in 100: no luck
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
-- (and those that are no crafter's: a rogue's poisons, and the gathering ones, which make three camp items each)
ns.SecondaryProfessions = { Cooking = true, ["First Aid"] = true, Fishing = true, Poisons = true, Herbalism = true, Skinning = true }
-- The data's profession names by skill line ID (tools/build_recipes.py's PROFESSIONS), for what names a profession
-- by its skill line: SkillUp Forever's names are the client's, in its language (read in SkillUp 1.22.3's code,
-- with its entries' skillLineID; not tested in game).
ns.ProfessionLines = { [164] = "Blacksmithing", [165] = "Leatherworking", [171] = "Alchemy", [185] = "Cooking",
  [186] = "Mining", [197] = "Tailoring", [202] = "Engineering", [333] = "Enchanting", [129] = "First Aid",
  [40] = "Poisons", [182] = "Herbalism", [356] = "Fishing", [393] = "Skinning" }
-- The game's Spanish profession names, as Questie's Localization/Translations/Professions.lua has them (the classic
-- esES client says Marroquinería, Costura and Botánica where esMX says Peletería, Sastrería and Herboristería; Venenos isn't
-- in it). Not seen in game.
local SPANISH = { Alquimia = "Alchemy", ["Herrería"] = "Blacksmithing", Cocina = "Cooking",
  Encantamiento = "Enchanting", ["Ingeniería"] = "Engineering", ["Primeros auxilios"] = "First Aid",
  ["Marroquinería"] = "Leatherworking", ["Peletería"] = "Leatherworking", ["Minería"] = "Mining",
  Costura = "Tailoring", ["Sastrería"] = "Tailoring", Venenos = "Poisons", Pesca = "Fishing", Desuello = "Skinning",
  ["Botánica"] = "Herbalism", ["Herboristería"] = "Herbalism" }
-- The data's name of the profession the game gives as `name` (English or Spanish) or skill line ID `skillLine`; nil
-- for any other skill.
function ns.Profession(name, skillLine)
  local key = ns.ProfessionLines[skillLine] or name and (ns.ProfessionNames[name] and name or SPANISH[name])
  return key and ns.ProfessionNames[key] and key or nil
end
-- A profession's name in the player's language (Locale.lua), from its English name in the data.
local PROFESSION_TEXT = { Alchemy = L["Alchemy"], Blacksmithing = L["Blacksmithing"], Cooking = L["Cooking"],
  Enchanting = L["Enchanting"], Engineering = L["Engineering"], ["First Aid"] = L["First Aid"],
  Fishing = L["Fishing"], Herbalism = L["Herbalism"], Leatherworking = L["Leatherworking"], Mining = L["Mining"],
  Poisons = L["Poisons"], Skinning = L["Skinning"], Tailoring = L["Tailoring"] }
function ns.ProfessionText(name) return PROFESSION_TEXT[name] or name end

-- Whether the profession makes anything that disenchants: the Disenchant view offers only those.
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

-- The addons switched off in Options (TiboCraftProfitDB.off, by folder name), for TiboHub.Prices to leave out: a
-- switched-off addon gives TiboCraftProfit nothing, its prices included.
local function Skip() return TiboCraftProfitDB and TiboCraftProfitDB.off end
ns.PriceSkip = Skip
-- One draw of the window asks for an item's price many times (each recipe it's a material of, the batch search, the
-- details), and for an item the first price addon lacks each ask walks the next ones. Within a draw (ns.PricePass)
-- the first answer, none included, is kept: [itemID] = price or false; and so are its age, how many are listed
-- (ns.Listed) and the price addon's last scan. Not outside a draw, nor past its frame
-- (`at`, should the draw end in an error): prices change without the price addon telling, and some never tell. A draw
-- spread over frames (Work.lua) takes its own from one to the next.
local AuctionPrice
do -- (a block: Core.lua's main chunk is at Lua's 200 locals)
  local pass -- { at (GetTime() then), price, age, listed (by item), scan = { [1] } }; nil: no draw under way
  -- What fn(key) answers, once a draw; `kind` is the pass's table for it.
  function ns.OncePass(kind, key, fn)
    local kept = pass and pass.at == GetTime() and pass[kind]
    if not kept then return fn(key) end
    if kept[key] == nil then kept[key] = fn(key) or false end
    return kept[key] or nil
  end
  local function Ask(itemID)
    local ok, price = pcall(Prices.Price, addonName, itemID, Skip())
    return ok and price or nil
  end
  function AuctionPrice(itemID) return ns.OncePass("price", itemID, Ask) end
  ns.AuctionPrice = AuctionPrice
  -- Starts a draw's kept answers (`on` true), ends them (none) or goes on with those of `on`; returns those there were.
  function ns.PricePass(on)
    local before = pass
    pass = on == true and { price = {}, age = {}, listed = {}, scan = {} } or on or nil
    if pass then pass.at = GetTime() end
    return before
  end
end
-- Whose an item's auction price is, for the texts that show it: the name of the addon that gave it when that isn't
-- the price addon the texts name (ns.ProviderName("prices"), the first loaded not switched off: TiboHub asks the
-- next when it has none), else nil; and the credit line the giver asks to be shown beside its prices, whoever it is, else nil.
function ns.PriceFrom(itemID)
  local ok, source = pcall(Prices.Source, addonName, itemID, Skip())
  if not (ok and source) then return nil end
  local okCredit, credit = pcall(Prices.Credit, addonName, itemID, Skip())
  return source.key ~= SourceOf("prices") and source.name or nil, okCredit and credit or nil
end
-- Who gave an item's auction price, as the texts say it: its addon's name, or "<addon>'s bundled data" for a price
-- from the data shipped with that addon; then true when the price has no date (its addon gives none, or it is that
-- bundled data), and true when bundled. nil without a price.
local function Giver(itemID)
  local ok, source = pcall(Prices.Source, addonName, itemID, Skip())
  if not (ok and source) then return nil end
  local name = source.bundled and string.format(L["%s's bundled data"], source.name) or source.name
  return name, source.bundled or not source.dated, source.bundled
end
-- The price addons TiboCraftProfit takes prices from now (loaded, not switched off), in the order they're asked, as
-- TiboHub.Sources lists them. Their names as one text ("Auctionator and TradeSkillMaster"; with none, the one the
-- texts name, to install): ns.PriceNames.
function ns.PriceSources()
  local list, skip = {}, Skip() or {}
  for _, source in ipairs(Data.Sources("prices.Price")) do
    if source.state == "ok" and not skip[source.key] then table.insert(list, source) end
  end
  return list
end
function ns.PriceNames()
  local names = {}
  for i, source in ipairs(ns.PriceSources()) do names[i] = source.name end
  if #names < 2 then return names[1] or ns.ProviderName("prices") end
  return string.format(L["%s and %s"], table.concat(names, ", ", 1, #names - 1), names[#names])
end
-- The price addon whose own scans list what is on the auction house, for the texts about its scans.
function ns.ScanName()
  local _, name = Data.SourceKey("prices.ItemIds")
  return name or ns.ProviderName("prices")
end
-- "from <addon>" for an item's auction price: its giver when ns.PriceFrom names it, or when the price is from the data
-- shipped with its addon (which its terms ask to say); else nil.
local function FromNote(itemID)
  local from = ns.PriceFrom(itemID)
  local giver, _, bundled = Giver(itemID)
  from = bundled and giver or from
  return from and string.format(L["from %s"], from) or nil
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

-- Days since the price addon last saw the item on the auction house (0: today); nil if never, or when the price is
-- from a price addon that gives no dates (TiboHub's next ones after the first). Disenchant from the AH (seen today)
-- and Resell (most days ago) take nil as not known to be recent and leave such an item out, as they leave out a
-- price too old to have an age. The alerts take it as no sign of being old; Confidence lowers an undated price's chance
-- as an old one's (Giver), but not a dated addon's price too old to have an age.
local AuctionAge
do
  local function Ask(itemID)
    local ok, age = pcall(Prices.Age, addonName, itemID, Skip())
    return ok and age or nil
  end
  function AuctionAge(itemID) return ns.OncePass("age", itemID, Ask) end
  ns.AuctionAge = AuctionAge
end

-- Other addons TiboCraftProfit reads, by what they give (`use`): "pace" (sales and usual prices), "ledger" (your
-- trades), "crafting" (trainers, pattern sources, profession routes), "vendors" (where a vendor stands),
-- "travel" (how long it takes to get there, and the way) and "inventory" (what every character holds, for ns.Owned in
-- Known.lua). Each is optional: without it, or switched off in Options (TiboCraftProfitDB.off[key], key: its addon's folder name),
-- TiboCraftProfit leaves out what it adds. The price addon isn't one: without it nothing has a price, and the window
-- says one is needed (UI.lua's ScanHint). Each one's `key` and `name` are those of the addon its surface (`surface`)
-- reads from at the time they're read (SourceOf), so the switch checked is that addon's.
ns.Integrations = {
  { use = "pace", surface = "sales",
    features = L["Stock, usual price, Sell: Safe, how fast the suggested price sells, and the usual price in the " ..
      "Resell view"] },
  { use = "ledger", surface = "ledger",
    features = L["Your last sale and return, what you paid for materials, the suggested price's cap, and the Flow " ..
      "view's purchases and sales"] },
  { use = "crafting", surface = "crafting",
    features = L["Trainer levels and fees TiboCraftProfit hasn't recorded, where classic patterns come from, and /tcp " ..
      "path"] },
  { use = "vendors", surface = "vendors",
    features = L["Which vendors sell a recipe, where they stand and which faction they serve, in the Resell view"] },
  { use = "travel", surface = "travel",
    features = L["How long each vendor takes to reach and a route through the ones you pick, in the Resell view"] },
  { use = "inventory", surface = "inventory",
    features = L["Its count of the materials you and your other characters hold, in place of TiboCraftProfit's own"] },
}
local PROVIDED = { __index = function(integration, field)
  if field ~= "key" and field ~= "name" then return nil end
  local key, name = SourceOf(integration.surface)
  if field == "key" then return key end
  return name
end }
local integrations = {}
for _, integration in ipairs(ns.Integrations) do
  integrations[integration.use] = setmetatable(integration, PROVIDED)
end
function ns.Installed(use) return (Data.Has(FEATURES[integrations[use].surface])) end
function ns.SwitchedOff(use) return TiboCraftProfitDB and TiboCraftProfitDB.off and TiboCraftProfitDB.off[integrations[use].key] == true end
function ns.Uses(use) return ns.Installed(use) and not ns.SwitchedOff(use) end

-- The other sales addons TiboHub lists, beside the one the "pace" integration reads, each a voice on whether an item
-- sells (ns.SellEvidence), switched off in Options like an integration (TiboCraftProfitDB.off[key]): a new list of
-- { key, name, state() (as TiboHub's), installed() (loaded now), off() }, in TiboHub's order.
function ns.SalesSources()
  local pace, list = SourceOf("sales"), {}
  for _, source in ipairs(Data.Sources("sales.Evidence")) do
    local key = source.key
    if key ~= pace then
      local function State()
        for _, now in ipairs(Data.Sources("sales.Evidence")) do if now.key == key then return now.state end end
      end
      table.insert(list, { key = key, name = source.name, state = State,
        installed = function() return State() == "ok" end,
        off = function() return TiboCraftProfitDB and TiboCraftProfitDB.off and TiboCraftProfitDB.off[key] == true end })
    end
  end
  return list
end

-- An item's sales row (TiboHub.Sales, optional), kept a minute: the list asks for it several times per recipe on
-- every redraw. nil without the sales addon or a row.
local paceRows, paceTime = {}, 0
local function PaceRow(itemID)
  if not ns.Uses("pace") then return nil end
  if time() - paceTime > 60 then paceRows, paceTime = {}, time() end
  if paceRows[itemID] == nil then paceRows[itemID] = PaceSource.Row(itemID) or false end
  return paceRows[itemID] or nil
end

-- An item's entries of TiboHub.Sales.Evidence (every loaded sales addon's at once, switched off or not: ns.SellEvidence
-- leaves those out), kept a minute like its sales row. Empty with none.
local evidenceRows, evidenceTime = {}, 0
local function EvidenceRows(itemID)
  if time() - evidenceTime > 60 then evidenceRows, evidenceTime = {}, time() end
  if not evidenceRows[itemID] then
    local ok, list = false, nil
    if Data.Sales.Evidence then ok, list = pcall(Data.Sales.Evidence, itemID) end
    evidenceRows[itemID] = ok and type(list) == "table" and list or {}
  end
  return evidenceRows[itemID]
end

do
  -- How far apart the two sources may be before one is taken as wrong; and how many items say how much this auction
  -- house sells for each one the region's does, at least and at most (each asks two addons).
  local APART, FEWEST, MOST = 4, 30, 200

  -- The region's entry with a share of auctions that sell, from an addon not switched off; nil without one.
  local function Region(itemID)
    local off = TiboCraftProfitDB.off or {}
    for _, entry in ipairs(EvidenceRows(itemID)) do
      if entry.scope == "region" and entry.rate and not off[entry.key] then return entry end
    end
  end

  -- How many sell on this auction house for each one that sells on the region's average one: the middle one of the
  -- crafted items' (2.1 for Forever-EU's PvP Horde, 2026-12-28). nil with too few to say. Kept an hour, a miss a minute.
  local made
  local function HouseShare()
    local kept = ns.houseShare
    if kept and time() - kept.t < (kept.share and 3600 or 60) then return kept.share end
    if not made then
      local seen = {}
      made = {}
      for _, r in pairs(ns.Recipes) do
        if r.m and not seen[r.m[1]] then
          seen[r.m[1]] = true
          table.insert(made, r.m[1])
        end
      end
      table.sort(made)
    end
    local shares, STEP = {}, 7 -- (spread over every kind of item)
    for first = 1, STEP do
      for i = first, #made, STEP do
        local row, region = PaceRow(made[i]), Region(made[i])
        if #shares < MOST and row and (row.perDay or 0) > 0 and region and region.rate > 0 and (region.perDay or 0) > 0 then
          table.insert(shares, row.perDay * math.min(1, region.rate) / region.perDay)
        end
      end
    end
    table.sort(shares)
    ns.houseShare = { t = time(), share = #shares >= FEWEST and shares[math.ceil(#shares / 2)] or nil }
    return ns.houseShare.share
  end

  -- How fast an item sells, or nil without the sales addon or its estimate: { listed, seen (when you saw that many
  -- listed, ns.ScanListed; nil: the sales addon's count), searched (true: in the auction house's lists, not a full scan), yours (default 1; a batch's items), perDay, days (for what's
  -- listed plus `yours` to sell; math.huge when none sell), and what perDay is made of: gone, rate, region, expected,
  -- doubt }. gone: the sales addon's a day, listings gone between players' scans, cancelled and expired ones too, so far
  -- too many. rate: the share of auctions that sell over the region (region: its entry), nil without one. perDay is
  -- gone x rate. expected: what the region's sold a day would be here (HouseShare). doubt, when perDay isn't to be
  -- trusted: "alone" (no rate: perDay is gone), or "apart" (over APART times from expected: the lower is taken).
  function ns.Pace(itemID, yours)
    local p = PaceRow(itemID)
    if not p or not p.perDay then return nil end
    local listed, seen, searched = ns.ScanListed(itemID, p.updated)
    local pace = { listed = listed or p.listed or 0, seen = seen, searched = searched, yours = yours or 1, gone = p.perDay,
      perDay = p.perDay, doubt = p.perDay > 0 and "alone" or nil }
    local region = Region(itemID)
    if region then
      pace.region, pace.rate = region, math.max(0, math.min(1, region.rate))
      pace.perDay, pace.doubt = p.perDay * pace.rate, nil
      -- (a rate without units a day: about none sell there, as ns.SellEvidence reads it)
      local share = region.perDay and HouseShare()
      pace.expected = not region.perDay and 0 or share and region.perDay * share or nil
      local low, high = pace.expected, pace.perDay
      if low and low > high then low, high = high, low end
      if low and high > low * APART then pace.perDay, pace.doubt = low, "apart" end
    end
    pace.days = pace.perDay > 0 and (pace.listed + pace.yours) / pace.perDay or math.huge
    return pace
  end

  local function N(n) return string.format((n >= 10 or n == 0) and "%.0f" or n >= 0.1 and "%.1f" or "%.2f", n) end
  -- How an item's days to sell come out, as lines, for a row's tooltip and the details.
  function ns.PaceLines(pace)
    local sales, lines = ns.ProviderName("sales"), {}
    local function Add(fmt, ...) table.insert(lines, string.format(fmt, ...)) end
    if pace.days == math.huge then Add(L["%d listed + %d yours, and none sell"], pace.listed, pace.yours)
    else Add(L["(%d listed + %d yours) / %s sold a day = %.1f days"], pace.listed, pace.yours, N(pace.perDay), pace.days) end
    if pace.seen then
      Add(pace.searched and L["Listed: the total the auction house gave, %s ago."]
        or L["Listed: from your last full scan, %s ago; it may lack some. Search for the item to count them all."],
        ns.Ago(time() - pace.seen))
    else
      Add(L["Listed: from %s."], sales)
    end
    if pace.rate then
      Add(L["Sold: %s a day gone from this auction house (%s) x %.1f%% of auctions that sell over the region (%s) = %s."],
        N(pace.gone), sales, pace.rate * 100, pace.region.name, N(pace.gone * pace.rate))
    end
    if pace.doubt == "apart" then
      Add(L["? They don't agree: by the region's sales, about %s a day would sell here. The lower counts."], N(pace.expected))
    elseif pace.doubt then
      Add(L["? Only %s says: %s a day gone, cancelled and expired ones too, so fewer sell."], sales, N(pace.gone))
    elseif pace.expected then
      Add(L["By the region's sales alone, about %s a day would sell here."], N(pace.expected))
    end
    return lines
  end
end

-- How many sell a day per auction house over the region, a floor: units and the addon's name; nil when none says.
function ns.RegionPerDay(itemID)
  local off = TiboCraftProfitDB.off or {}
  for _, entry in ipairs(EvidenceRows(itemID)) do
    if entry.scope == "region" and entry.perDay and not off[entry.key] then return entry.perDay, entry.name end
  end
end

-- What one of an item sells for on average over the region, in copper, and the addon's name; nil when none says. Real
-- sales: every other usual price here is of what's listed.
function ns.RegionPrice(itemID)
  local off = TiboCraftProfitDB.off or {}
  for _, entry in ipairs(EvidenceRows(itemID)) do
    if entry.scope == "region" and entry.price and not off[entry.key] then return entry.price, entry.name end
  end
end

-- The most of an item that What to do handles at once, in units: STACKS full stacks of it, about what bags hold.
local STACKS = 40
function ns.BagRoom(itemID)
  local ok, stack = pcall(function() return select(8, GetItemInfo(itemID)) end)
  return STACKS * (ok and type(stack) == "number" and stack > 0 and stack or 20)
end

-- How many of an item to sell at most when What to do plans with `size` (Advice.lua's SIZES): its share of what sells in
-- a day, however many others list, no more than its `region` share of the region's figure nor than bags hold; its `blind`
-- with no sales data. Less what you have listed or sold today (ns.YoursToday) and what your open jobs are to sell
-- (size.jobs, ns.JobsHold's): the same buyers.
function ns.SalesRoom(itemID, size)
  local pace, region = ns.Pace(itemID), ns.RegionPerDay(itemID)
  local perDay = pace and pace.perDay or region
  local units = perDay and perDay * size.share or size.blind
  units = math.min(units, region and math.max(1, region * size.region) or units)
  local jobs = size.jobs and size.jobs.sells[itemID] or 0
  return math.min(math.max(0, units - ns.YoursToday(itemID) - jobs), ns.BagRoom(itemID))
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
-- (What to do has its own rule in ns.UsualHeld: any price over it is counted at it.)
local function HighPrice() return ns.planSize and 1 or 1 + (TiboCraftProfitDB.highPricePct or ns.DEFAULT_HIGH_PRICE) / 100 end

-- The most an item is believed to go for when no sales data has a price for it: 1000 times what a vendor pays, no limit
-- when none buys it. Anyone can list anything at 1,000,000 gold for weeks, so what the scans saw proves nothing.
function ns.Believed(itemID)
  local vendor = ns.SellValue(itemID)
  return vendor > 0 and vendor * 1000 or math.huge
end

-- The usual price a sale is held against: ns.UsualPrice; and while What to do plans, the most its goal counts on: the
-- `quantile` of the lowest prices of the last HELD_DAYS days scanned, `over` times it (Advice.lua's SIZES says how
-- often each held). With fewer than HELD_LEAST days known, the lower of the usual prices, ns.Believed at most.
local HELD_DAYS, HELD_LEAST = 14, 5
local function Held(itemID)
  local size = ns.planSize
  local held = size.held[itemID] -- (kept while this ns.Advice's rows are)
  if held then return held end
  local lows, newest = ns.DailyLows(itemID)
  local last = {}
  for day, low in pairs(lows) do if day > newest - HELD_DAYS then table.insert(last, low) end end
  if #last >= HELD_LEAST then
    table.sort(last)
    local function At(quantile) return last[math.max(1, math.ceil(#last * quantile))] end
    held = { most = At(size.quantile) * size.over, low = At(0.25), median = At(0.5) }
  else
    local usual = math.min(ns.UsualPrice(itemID) or ns.Believed(itemID), ns.UsualLow(itemID) or math.huge)
    held = { most = usual, low = 0, median = usual }
  end
  size.held[itemID] = held
  return held
end
function ns.UsualHeld(itemID)
  if not ns.planSize then return ns.UsualPrice(itemID) end
  local most = Held(itemID).most
  return most < math.huge and most or nil
end
-- How often the price What to do counts an item at (today's, ns.UsualHeld at most) held for 3 days: 93% of the times
-- one under the lowest quarter of its last days did, 89% one under their median and 68% to 82% one over it, over 12,000
-- cases in 26 days of one player's scans. A little less here. Second value: how much of it selling just under the lowest
-- over the next 7 days brought, in the worse quarter of 8,000 such cases: what looks good to craft today is often dear today.
function ns.PriceHolds(itemID)
  local held = Held(itemID)
  local price = math.min(ns.AuctionPrice(itemID) or math.huge, held.most)
  local pays = math.max(math.min(price, held.low), math.min(price, held.median) * 0.95, price * 0.88) / price
  return price <= held.low and 0.9 or price <= held.median and 0.85 or 0.75, pays
end

-- The days of stock where the Stock column's colors end: { fast, steady, slow }, set in Options.
ns.DEFAULT_PACE_DAYS = { 1, 3, 14 }
function ns.PaceDays() return TiboCraftProfitDB.paceDays or ns.DEFAULT_PACE_DAYS end
-- 1 fast, 2 steady, 3 slow, 4 barely sells.
ns.PaceNames = { L["sells fast"], L["sells steadily"], L["sells slowly"], L["barely sells"] }
ns.PaceColors = { "|cff40c040", "|cffffffff", "|cffffd100", "|cff808080" }
function ns.PaceTier(days)
  -- (What to do: not the player's, which are for the column's colors, not for how likely a sale is)
  for i, limit in ipairs(ns.planSize and ns.DEFAULT_PACE_DAYS or ns.PaceDays()) do if days < limit then return i end end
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
-- the sales addon's price (SafeCap), never by your own returns. { price, under (the auction price it undercuts; nil
-- when capped), capBy ("usual" when capped), floor (what selling to vendors matches, before the cut), vendor = true
-- when the price is under it }; nil without an auction price. It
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
  return { price = price, under = under, capBy = capBy, floor = floor, vendor = price < floor or nil }
end

-- What Sell: Safe counts an item at, each, before the cut: the suggested price, but only for an item that sells fast
-- (Stock, with the `yours` of it a batch makes, under the first limit) and that no other kind of evidence says doesn't
-- sell (ns.SellVeto); nil otherwise. The suggested price is capped at the usual one, so an inflated auction price is
-- counted at that instead.
local function SafePrice(itemID, price, yours)
  local usual, pace = ns.UsualPrice(itemID), ns.Pace(itemID, yours)
  if price and usual and pace and ns.PaceTier(pace.days) == 1 and not ns.SellVeto(itemID, yours) then
    local suggest = ns.SuggestedPrice(itemID)
    return suggest and suggest.price
  end
end

-- The deposit for an auction of `count` of an item, lost if it doesn't sell, and the hours it's for (the auction
-- addon's duration, Market.PostHours, else the middle one). This client's auction house charges 2.5% of the vendor
-- price an hour (checked in game); of an item no vendor buys, its sell price's all the same (not tested in game).
local function Deposit(itemID, count, hours)
  if not hours then hours = Market.PostHours() or 8 end
  return ns.Items[itemID] and math.floor(ns.SellPrice(itemID) * count * 0.025 * hours), hours
end
ns.Deposit = Deposit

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
-- the latest one's price), posted = { { price, left, t, who } } (each posting, whose, and how many of it neither sold nor came
-- back), sales = { { n, t } } }, kept a minute, or until the ledger addon logs more (ns.FollowLedger); nil without the
-- ledger addon. Only shown: whether an item sells and at what price is told by the market's data alone.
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

-- Whether the ledger addon's log from `since` on is ready to read; it's readied when not (Ledger.Load), then all this
-- is told as if it had logged more.
function ns.LedgerReady(since) return Ledger.Load(since, LedgerChanged) end

local function YourAuctions()
  if not ns.Uses("ledger") then return nil end
  ns.FollowLedger()
  if yours and time() - yoursTime < 60 then return yours end
  local since, events = time() - 90 * 86400, {}
  if not ns.LedgerReady(since) then return nil end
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
    local item = yours[e.name] or { posted = {}, sales = {} }
    yours[e.name] = item
    if e.kind == "post" then
      table.insert(item.posted, { price = e.money and e.money > 0 and e.money or nil, left = e.n, t = e.t, who = e.character })
    elseif e.kind == "buy" then
      local b = item.bought or { count = 0, spent = 0 }
      b.count, b.spent, b.price, b.time = b.count + e.n, b.spent + e.money, e.money / e.n, e.t
      item.bought = b
    elseif e.kind == "sell" then
      local price = e.money / e.n
      if not Take(item.posted, e.n, price) then Take(item.posted, e.n) end
      item.sold = { price = price, time = e.t }
      table.insert(item.sales, { n = e.n, t = e.t })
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
-- How many hours your auctions of an item last: as you last posted it (Mail.lua), else as the auction addon posts
-- (Market.PostHours), else the longest.
function ns.AuctionHours(itemID)
  return TiboCraftProfitDB.postHours and TiboCraftProfitDB.postHours[itemID] or Market.PostHours() or 24
end
-- How many of an item your characters have on the auction house now or sold in the last 24 hours, by the ledger addon's
-- log: both take from what sells in a day. On it now: what they posted and neither sold nor came back, while the auction
-- lasts (ns.AuctionHours). 0 without the ledger addon.
function ns.YoursToday(itemID)
  local mine, count = ns.YourAuctions(itemID), 0
  local from = time() - ns.AuctionHours(itemID) * 3600
  for _, lot in ipairs(mine and mine.posted or {}) do if lot.t > from then count = count + lot.left end end
  for _, sale in ipairs(mine and mine.sales or {}) do if sale.t > time() - 86400 then count = count + sale.n end end
  return count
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
ns.Ago = Ago

local function Recorded(section, key)
  return TiboCraftProfitDB and TiboCraftProfitDB[section] and TiboCraftProfitDB[section][key]
end

-- What a vendor you visited asks for an item when that's over the data's price: the Black Market's reagents (a 50 gold
-- Arcane Crystal, 80 silver in the data). Such a vendor caps what the auction house can ask, it isn't where the item is
-- had. nil for any other: of the 194 one player saw at vendors, none was over the data's price, and 67 were under it by
-- the discounts their windows had taken off already.
function ns.DearPrice(itemID)
  local item, seen = ns.Items[itemID], Recorded("merchant", itemID)
  if item and item.b > 0 and not item.vs and seen and seen.price > item.b * 1.01 then return seen.price end -- (0.01: rounding)
end
-- The same when that vendor never runs out: the most one can cost.
function ns.PriceCap(itemID)
  local dear = ns.DearPrice(itemID)
  return dear and not Recorded("merchant", itemID).limited and dear or nil
end

-- "unlimited", "limited" or nil: nil too for one always there but dear (ns.PriceCap), which is bought at the auction house.
function ns.VendorSupply(itemID)
  local item, seen = ns.Items[itemID], Recorded("merchant", itemID)
  local cap = ns.PriceCap(itemID)
  if (item and item.vs) or (seen and not seen.limited and not cap) then return "unlimited" end
  if (item and item.vl) or (seen and not cap) then return "limited" end
end

-- Legacy perks, spent per character in its Legacy professions tree: Bartering (vendors' gold prices 5% lower per
-- rank, 2 at most) and Master Chef (see ns.Yield). The played character's ranks are read from the game and kept in
-- TiboCraftProfitCharDB.legacy = { bartering = n, masterChef = n }: the last reading stays when the game doesn't
-- answer (the traits may not be loaded yet at login). Other ranks to try, to see whether spending the points pays (set
-- in Options), are kept apart in TiboCraftProfitCharDB.legacyTry = { on = true|nil, bartering = n, masterChef = n }:
-- nil until first used, its ranks then the ones read; while `on`, they replace the read ones in every calculation
-- (the Resell view, its alert and marks, shopping lists and tooltips too). TiboCraftProfitDB.masterChef and
-- .bartering, set by hand before they were read, are no longer read. Tree 1187
-- (Constants.LegacyConsts.LEGACY_TREE_PROFESSIONS_ID, as SkillUp Forever reads its Working Overtime node there,
-- Core/Core.lua:378-414), nodes and their ranks from the client's TraitNode tables for build 1.60.1.71346
-- (wago.tools). Not tested in game; to confirm:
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
-- A perk's rank as last read from the character, 0 when never read.
local function ReadRanks(key)
  local saved = TiboCraftProfitCharDB and TiboCraftProfitCharDB.legacy
  return saved and saved[key] or 0
end
local function Trying()
  local try = TiboCraftProfitCharDB and TiboCraftProfitCharDB.legacyTry
  return try and try.on and try or nil
end
-- The rank every calculation uses: the one tried while that's on, else the one read.
local function PerkRanks(key)
  local try = Trying()
  if try then return try[key] or 0 end
  return ReadRanks(key)
end
-- The ranks to try, made from the ones read the first time.
local function TryRanks()
  local try = TiboCraftProfitCharDB.legacyTry
  if not try then
    try = {}
    for key in pairs(LEGACY_PERKS) do try[key] = ReadRanks(key) end
    TiboCraftProfitCharDB.legacyTry = try
  end
  return try
end
-- For Options: whether other ranks are tried; the ranks to try, or read (`read` true), of perk `key`.
function ns.TryingPerks() return Trying() ~= nil end
function ns.PerkRank(key, read)
  if read or not TiboCraftProfitCharDB then return ReadRanks(key) end
  local try = TiboCraftProfitCharDB.legacyTry
  return try and try[key] or ReadRanks(key)
end
-- Prices again everything priced: the Flow view keeps its results a minute, its disenchants' shares priced too.
local function Repriced()
  if ns.FlowChanged then ns.FlowChanged() end -- Flow.lua loads after this file
  ns.Refresh()
end
-- Tries other ranks or stops (`on`); sets perk `key`'s rank to try, kept within its ranks.
function ns.TryPerks(on)
  if not TiboCraftProfitCharDB then return end
  TryRanks().on = on or nil
  Repriced()
end
function ns.SetPerkTry(key, rank)
  local perk = LEGACY_PERKS[key]
  if not (perk and TiboCraftProfitCharDB and tonumber(rank)) then return end
  TryRanks()[key] = math.max(0, math.min(perk.ranks, math.floor(rank)))
  Repriced()
end
function ns.BarteringRanks() return PerkRanks("bartering") end
-- What a vendor charges for something listed at `copper`, with Bartering.
local function VendorCost(copper)
  return copper and math.floor(copper * (1 - 0.05 * ns.BarteringRanks()) + 0.5)
end

-- What a vendor charges you for an item: the data's price, else the one seen at a vendor, Bartering taken off; a dear
-- one's as its window showed it. nil when neither is known.
function ns.VendorPrice(itemID)
  local item, seen = ns.Items[itemID], Recorded("merchant", itemID)
  return ns.DearPrice(itemID) or VendorCost(item and item.b > 0 and item.b or seen and seen.price)
end

-- Vendor materials cost their list price everywhere (reputation discounts aside; Bartering counted); everything
-- else is priced from the auction house, up to what a dear vendor asks (ns.PriceCap). Returns price, "vendor" | "auction".
local function BuyPrice(itemID)
  if ns.VendorSupply(itemID) == "unlimited" then return ns.VendorPrice(itemID), "vendor" end
  local price, cap = AuctionPrice(itemID), ns.PriceCap(itemID)
  if cap and not (price and price <= cap) then return cap, "vendor" end
  return price, "auction"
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
  -- (What to do plans the materials' crafts whatever the setting: it's what its steps are for)
  return (mode == "goldh" and earning or mode == "buy" and ns.planSize) and "cheapest" or mode
end

-- Whether materials the character can make may be made at all (any mode but "buy").
function ns.CraftMaterials() return ns.CraftMode() ~= "buy" end
-- The modes in menu order, with their labels (Options and the window's status line).
ns.CraftModes = { { "cheapest", L["Cheapest"] }, { "goldh", L["Best gold/h"] }, { "buy", L["Fastest"] } }

-- Whether the window shows disenchanting: both Disenchant views, and the details'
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
-- Returns price, "vendor" | "auction" | "crafted", and for "crafted" the recipe's spell ID. Made by a recipe with a
-- cooldown, it's one cast's price: how many a craft can make that way is Units'.
-- `visiting` holds the items being priced further up, so recipe loops (essence conversions) end.
-- Master Chef, a Legacy perk: a cooking craft has a 10% chance per rank (5 at most) to make an extra result, counted
-- as one more item. Read from the character (ns.ReadLegacy), or the rank tried (ns.TryPerks).
function ns.MasterChefRanks() return PerkRanks("masterChef") end

-- The items a craft of a recipe makes on average.
function ns.Yield(recipe)
  return recipe.m[2] + (recipe.p == "Cooking" and ns.MasterChefRanks() * 0.1 or 0)
end

-- A recipe's cooldown (Data/Recipes.lua's cd and cg, from the client tables; not seen in game): its seconds, and the
-- key of what shares it, the recipe's group ("g310": every transmute) or else the recipe itself ("s11479"); nil
-- without one. Whether it's ready is ns.CooldownState (Known.lua): a material isn't made with one that isn't
-- (Cooldowns.Start); the recipe's own is taken as ready, as is every one by ns.CraftCost. A craft or a batch
-- casts a cooldown's recipes once at most (Plan, Units), and a recipe with one is never batched past one craft (ns.CraftsFor,
-- BestBatch, ns.Rank).
function ns.Cooldown(spellID)
  local r = ns.Recipes[spellID]
  if not (r and r.cd) then return nil end
  return r.cd, r.cg and "g" .. r.cg or "s" .. spellID
end

-- A cooldown's length as the details say it: "10 min", "23 h", "1 day 23 h"; `short`, in hours alone for a list's
-- column ("95 h"), minutes under one.
function ns.CooldownText(seconds, short)
  if short then
    return seconds >= 3600 and string.format(L["%d h"], math.floor(seconds / 3600 + 0.5))
      or string.format(L["%d min"], math.floor(seconds / 60 + 0.5))
  end
  local days, hours, minutes = math.floor(seconds / 86400), math.floor(seconds % 86400 / 3600),
    math.floor(seconds % 3600 / 60)
  local parts = {}
  if days > 0 then table.insert(parts, string.format(days == 1 and L["%d day"] or L["%d days"], days)) end
  if hours > 0 then table.insert(parts, string.format(L["%d h"], hours)) end
  if minutes > 0 and days == 0 then table.insert(parts, string.format(L["%d min"], minutes)) end
  return table.concat(parts, " ")
end

-- Whether a recipe's cooldown is over, as a colored sentence; nil for a recipe this character doesn't know,
-- or not known on a client whose window doesn't say.
function ns.CooldownStateText(spellID, who)
  local other = who and who ~= ns.MyName()
  if not other and not ns.IsKnown(spellID) then return nil end
  local state, left = ns.CooldownState(spellID, who)
  if state == "ready" then return "|cff40c040" .. L["Ready."] .. "|r" end
  if state == "waiting" then
    return "|cffff4040" .. string.format(L["Not ready: %s left."], ns.CooldownText(math.max(left, 60))) .. "|r"
  end
  if other or not (C_TradeSkillUI and C_TradeSkillUI.GetRecipeCooldown) then return nil end
  return "|cffa0a0a0" .. string.format(L["Open your %s window once to see if it's ready."],
    ns.ProfessionText(ns.Recipes[spellID].p)) .. "|r"
end

-- What a craft uses the cooldown of recipe `spellID` for, one of ns.Evaluate's `cooldowns`, and whether it's ready.
function ns.CooldownUse(spellID, who)
  local r, ready = ns.Recipes[spellID], ns.CooldownStateText(spellID, who)
  return string.format(L["%s is made with %s, once every %s."], ns.ItemName(r.m[1]), r.n, ns.CooldownText(r.cd))
    .. (ready and " " .. ready or "")
end

-- One craft's `profit` for each day of the recipe's own cooldown, as if made every time it allows and all sold: the
-- recipe cast is what a shared cooldown's group waits for. nil without a profit or a cooldown.
function ns.CooldownPerDay(spellID, profit)
  local r = ns.Recipes[spellID]
  return profit and r and r.cd and profit * 86400 / r.cd or nil
end

-- The best use of a shared cooldown: among the recipes of `spellID`'s group (cg) this character knows that make a
-- profit at one craft for `sellTo`, the one with the most profit a day of cooldown (ns.CooldownPerDay). Returns its
-- spell ID (nil when none, or no shared cooldown) and { [spellID] = profit a day } of each counted.
function ns.CooldownBest(spellID, sellTo)
  local group = ns.Recipes[spellID] and ns.Recipes[spellID].cg
  if not group then return nil, {} end
  local best, perDay = nil, {}
  for id, r in pairs(ns.Recipes) do
    if r.cg == group and r.m and ns.IsKnown(id) then
      local profit = ns.Evaluate(id, sellTo, 1).profit
      if profit and profit > 0 then
        perDay[id] = ns.CooldownPerDay(id, profit)
        if not best or perDay[id] > perDay[best] or perDay[id] == perDay[best] and id < best then best = id end
      end
    end
  end
  return best, perDay
end

-- The recipes with a cooldown to make together, of those this character knows: the best of each shared group
-- (ns.CooldownBest) and each with a cooldown of its own that makes a profit at one craft for `sellTo`. Returns
-- { [spellID] = profit a day } of them, and their total a day.
function ns.CooldownSet(sellTo)
  local set, done, total = {}, {}, 0
  for id, r in pairs(ns.Recipes) do
    ns.Breathe()
    if r.cd and r.m and ns.IsKnown(id) then
      if r.cg and not done[r.cg] then
        done[r.cg] = true
        local best, perDay = ns.CooldownBest(id, sellTo)
        if best then set[best] = perDay[best] end
      elseif not r.cg then
        local profit = ns.Evaluate(id, sellTo, 1).profit
        if profit and profit > 0 then set[id] = ns.CooldownPerDay(id, profit) end
      end
    end
  end
  for _, perDay in pairs(set) do total = total + perDay end
  return set, total
end

-- The cooldowns a craft casts, as sets of ns.Cooldown's keys, key -> the recipe cast (one local: Core.lua's main
-- chunk is at Lua's 200):
--   below[itemID]  true when a recipe that makes the item, or one down the chain of its materials, has a cooldown:
--                  only those are priced by Units' counts; the rest keep ReagentPrice's price per item times the count
--   Own(spellID)   the set a craft of the recipe starts with: its own cooldown
--   Start(spellID)  the same and those known not to be ready (true, for no recipe cast), which its materials can't use;
--                  in ns.PlanAll not them: another character's may be, which ns.CanMake looks at
--   Copy(set)      a copy of a set
--   Materials(set, spellID)  the recipes in a set but the craft's own, `spellID`: its materials', sorted; nil when none
local Cooldowns = { below = {} }
function Cooldowns.Own(spellID)
  local _, key = ns.Cooldown(spellID)
  local set = Cooldowns.Copy(ns.planBought or {}) -- (What to do: what its plan already buys, by item ID)
  if key then set[key] = spellID end
  return set
end
function Cooldowns.Start(spellID)
  local set = Cooldowns.Own(spellID)
  for key, over in pairs(not ns.planAll and TiboCraftProfitCharDB and TiboCraftProfitCharDB.cooldowns or {}) do
    if over > time() and not set[key] then set[key] = true end
  end
  return set
end
function Cooldowns.Copy(set)
  local copy = {}
  for k, id in pairs(set) do copy[k] = id end
  return copy
end
function Cooldowns.Materials(set, spellID)
  local list = {}
  for k, id in pairs(set) do
    -- (Plan's `used` has item IDs too)
    if type(k) == "string" and id ~= true and id ~= spellID then table.insert(list, id) end
  end
  table.sort(list)
  return list[1] and list
end
do
  local below, changed = Cooldowns.below, true
  while changed do
    changed = false
    for itemID, makers in pairs(MadeBy) do
      local found = below[itemID]
      for _, spellID in ipairs(makers) do
        local r = ns.Recipes[spellID]
        found = found or r.cd ~= nil
        for i = 1, #r.r, 2 do found = found or below[r.r[i]] == true end
      end
      if found and not below[itemID] then below[itemID], changed = true, true end
    end
  end
end

local ReagentPrice, Units
-- What one craft's materials cost (`crafts`: that many, shares too; 1 by default), as Units prices them: each
-- cooldown cast once at most in the craft. `groups`: the cooldowns already used, the recipe's own by default.
local function MaterialsCost(spellID, visiting, groups, crafts)
  local recipe, cost = ns.Recipes[spellID], 0
  visiting, groups = visiting or {}, groups or Cooldowns.Own(spellID)
  for i = 1, #recipe.r, 2 do
    local price = Units(recipe.r[i], recipe.r[i + 1] * (crafts or 1), visiting, groups)
    if not price then return nil end
    cost = cost + price
  end
  return cost
end
local function CraftCost(spellID, visiting) -- per item made
  local cost = MaterialsCost(spellID, visiting)
  return cost and cost / ns.Yield(ns.Recipes[spellID])
end
ns.CraftCost = CraftCost -- (what Hub.lua answers TiboHub.CraftCost with)
-- What `count` of an item cost for one craft at ReagentPrice's prices: cost, source and craftedBy as ReagentPrice's,
-- the price per item, and how many are made (the rest bought). A recipe with a cooldown is cast once at most in the
-- craft: once per key of ns.Cooldown, kept in `groups`, to which the way chosen adds its own; what that cast makes is
-- made, the rest bought. Shares of a craft count as their share, as in ReagentPrice. An item with no cooldown down
-- its chain (Cooldowns.below) is ReagentPrice's price times the count.
function Units(itemID, count, visiting, groups)
  if not Cooldowns.below[itemID] then
    local price, source, craftedBy = ReagentPrice(itemID, visiting)
    return price and price * count, source, craftedBy, price, craftedBy and count or 0
  end
  local price, source = BuyPrice(itemID)
  local best, craftedBy, made, chosen = price and price * count, nil, 0, groups
  if ns.CraftMaterials() and not visiting[itemID] then
    visiting[itemID] = true
    for _, spellID in ipairs(MadeBy[itemID]) do
      local _, key = ns.Cooldown(spellID)
      if ns.CanMake(spellID) and not (key and groups[key]) then
        local yield, mine = ns.Yield(ns.Recipes[spellID]), Cooldowns.Copy(groups) -- mine: the cooldowns used this way
        if key then mine[key] = spellID end
        local n = key and math.min(count, yield) or count
        local cost = MaterialsCost(spellID, visiting, mine, n / yield)
        if cost and n < count then cost = price and cost + price * (count - n) end
        if cost and (not best or cost < best) then best, craftedBy, made, chosen = cost, spellID, n, mine end
      end
    end
    visiting[itemID] = nil
  end
  for k, id in pairs(chosen) do groups[k] = id end
  return best, craftedBy and "crafted" or source, craftedBy, best and best / count, made
end
function ReagentPrice(itemID, visiting)
  local price, source = BuyPrice(itemID)
  local makers, craftedBy = MadeBy[itemID]
  if makers and ns.CraftMaterials() and not (visiting and visiting[itemID]) then
    visiting = visiting or {}
    visiting[itemID] = true
    for _, spellID in ipairs(makers) do
      if ns.CanMake(spellID) then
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
  local groups = Cooldowns.Own(best.spellID) -- (priced as the cost is: a cooldown once in the craft)
  for i = 1, #recipe.r, 2 do
    local _, _, _, each = Units(recipe.r[i], recipe.r[i + 1], {}, groups)
    table.insert(best.reagents, { itemID = recipe.r[i], count = recipe.r[i + 1], price = each })
  end
  return best
end

-- What CraftingTrainer and CraftingSources keep is dropped when the crafting addon says its answers changed (its
-- Subscribe), and an open /tcp path window drawn again (ns.PathChanged); without Subscribe they are kept for the
-- session. Asked on each read until followed: that addon may be ready only at its own PLAYER_LOGIN, or later.
-- Not tested in game.
local craftingTrainers, craftingSources, craftingFollowed = {}, {}, false
function ns.FollowCrafting()
  if craftingFollowed or not (ns.Uses("crafting") and Data.Has("crafting.Subscribe")) then return end
  local ok, unsubscribe = pcall(Crafting.Subscribe, function()
    craftingTrainers, craftingSources = {}, {}
    if ns.PathChanged then ns.PathChanged() end -- Path.lua loads after this file
  end)
  craftingFollowed = ok and type(unsubscribe) == "function"
end

-- A trainer's required skill and base fee for a recipe from the crafting addon (optional): { skill,
-- cost } like a recorded trainer, or nil without one or a trainer for it. Kept until its answers change
-- (ns.FollowCrafting), except while it is still loading. It fills what TiboCraftProfit's data and trainer
-- visits don't have.
local function CraftingTrainer(spellID)
  if not ns.Uses("crafting") then return nil end
  ns.FollowCrafting()
  if craftingTrainers[spellID] == nil then
    local ok, req, reason = pcall(Crafting.RecipeRequirement, spellID)
    if not ok or reason == "loading" then return nil end
    craftingTrainers[spellID] = type(req) == "table" and req.source == "trainer" and req.skill
      and { skill = req.skill, cost = req.trainerFee } or false
  end
  return craftingTrainers[spellID] or nil
end

-- Where a recipe's pattern comes from, as lines like Zockify's ("Vendor: ...", "Drop: ...", "Quest: ...",
-- "World drop"): the recipe's own (r.w, from Zockify), else SkillUp Forever's RecipeSources (API minor 15, from
-- classic data, so it knows some classic patterns Zockify doesn't; for a recipe it doesn't know, TiboHub asks the
-- next, What's Training?'s recipe sources). Second value: the name of the addon the lines came from, when not from
-- the recipe's own. Cached like CraftingTrainer.
local function CraftingSources(spellID)
  if not (ns.Uses("crafting") and Data.Has("crafting.RecipeSources")) then return nil end
  ns.FollowCrafting()
  if craftingSources[spellID] == nil then
    local ok, src, reason, from = pcall(Crafting.RecipeSources, spellID)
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
    craftingSources[spellID] = #lines > 0 and { lines = lines, from = type(from) == "table" and from.name or nil }
      or false
  end
  local kept = craftingSources[spellID]
  if kept then return kept.lines, kept.from or integrations.crafting.name end
  return nil
end
function ns.PatternWhere(spellID)
  local recipe = ns.Recipes[spellID]
  if recipe.w then return recipe.w end
  if not recipe.ri then return nil end
  return CraftingSources(spellID)
end

-- An addon switched on or off in Options: forget what was read from it, and redraw.
function ns.IntegrationChanged()
  paceRows, paceTime, yours, craftingTrainers, craftingSources = {}, 0, nil, {}, {}
  hasPrices = nil -- (a price addon switched off may have been the one that had prices)
  evidenceRows, evidenceTime, ns.houseShare = {}, 0, nil
  ns.ForgetSellers()
  if ns.FlowChanged then ns.FlowChanged() end -- Flow.lua loads after this file
  ns.Refresh()
end

-- Lowest skill the recipe can be learned at, or nil if no trainer visit has recorded it.
function ns.LearnSkill(spellID)
  local recipe = ns.Recipes[spellID]
  local seen = Recorded("trainer", spellID) or not recipe.t and CraftingTrainer(spellID)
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
  if not hasTrainer and (Recorded("trainer", spellID) or CraftingTrainer(spellID)) then
    if sources[1] == "trainer_inferred" or sources[1] == "unknown" then sources = {} end
    table.insert(sources, "trainer")
  end
  return sources
end

local function TrainerSkill(spellID)
  local seen, recipe = Recorded("trainer", spellID), ns.Recipes[spellID]
  local taught = not (seen or recipe.t) and CraftingTrainer(spellID)
  return seen and seen.skill or recipe.t or taught and taught.skill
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
-- has `safe`, the price counted (0 when no vendor buys it either), and `to`, "auction" or "vendor".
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
-- "vendor", or "nothing" with Safe when neither counts); ahRevenue is always the auction house's. `cooldowns` lists the
-- recipes with a cooldown that its materials are made with (spell IDs, not its own; nil when none), `waitingFor`
-- those they'd be made with if ready.
function ns.Evaluate(spellID, sellTo, crafts)
  local recipe = ns.Recipes[spellID]
  if not recipe then return nil end
  local result = { spellID = spellID, recipe = recipe, missing = {}, reagents = {} }

  -- One craft at per-item prices (Units: a cooldown cast once in the craft); with an item made, the batch's below.
  -- A reagent's `made`: how many are made when the rest is bought (a cooldown's one cast makes fewer).
  local cost, visiting, groups = 0, {}, Cooldowns.Start(spellID)
  for i = 1, #recipe.r, 2 do
    local itemID, count = recipe.r[i], recipe.r[i + 1]
    local total, priceSource, craftedBy, price, made = Units(itemID, count, visiting, groups)
    table.insert(result.reagents, { itemID = itemID, count = count, price = price, priceSource = priceSource,
      craftedBy = craftedBy, made = craftedBy and made < count and made or nil })
    if not price then
      table.insert(result.missing, itemID)
    elseif cost then
      cost = cost + total
    end
  end
  if #result.missing > 0 then cost = nil end
  result.cost, result.cooldowns = cost, Cooldowns.Materials(groups, spellID)
  result.waitingFor = Cooldowns.WaitingFor(spellID, crafts or 1)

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
      local usual = ns.UsualHeld(itemID)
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
        result.cost, result.cooldowns = batch.cost / (crafts or 1), batch.cooldowns
        for i, node in ipairs(batch.nodes) do
          local g = result.reagents[i]
          g.price, g.craftedBy, g.node = node.cost and node.cost / node.count, node.spellID, node
          g.priceSource = node.spellID and "crafted" or node.pieces and (node.convert and "converted" or "disenchanted")
            or select(2, BuyPrice(node.itemID))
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
-- that many would. TiboCraftProfitDB.market["realm-faction"] = { time, items = { [itemID] = rungs }, bargains
-- (the same, of other items: ns.Bargain), bids (Rungs'), listed (Rungs', of the last full scan), seen (ns.NoteSearch's) }, where rungs is { unit price, count, unit price, count, ..., t = when seen } by price, cheapest first. Without full
-- scans prices are the lowest ones.
local materials, market = {}, nil
for _, recipe in pairs(ns.Recipes) do
  for i = 1, #recipe.r, 2 do materials[recipe.r[i]] = true end
end

local function MarketKey()
  return (GetRealmName() or "") .. "-" .. (UnitFactionGroup("player") or "")
end

-- Full scan entries -> { [itemID] = rungs } of the materials, and of the bargains among the other items: only their
-- cheapest rungs (Trades.lua's ns.Bargain says which). Each entry holds the auction's
-- GetAuctionItemInfo (legacy auction house) or GetReplicateItemInfo values, which share indexes. Gear with a random
-- suffix is left out of the bargains: one item ID, a price for each suffix. Third, the lowest bid of each item that
-- takes one worth making (Trades.lua's ns.GoodBid): { [itemID] = { each, count, cost, t } }. Fourth, how many of every
-- item are listed with a buyout: { [itemID] = units, t = when seen }, but those a vendor always has.
local function Rungs(entries)
  local counts, suffixed, lowest = {}, {}, {} -- (counts[itemID] false: one a vendor always has)
  for _, entry in ipairs(entries) do
    ns.Breathe()
    local info = type(entry) == "table" and (entry.replicateInfo or entry.auctionInfo)
    info = type(info) == "table" and info
    local itemID, count, buyout = info and info[17], info and info[3], info and info[10]
    if itemID and counts[itemID] == nil then
      counts[itemID] = ns.VendorSupply(itemID) ~= "unlimited" and {}
    end
    if itemID and counts[itemID] and type(count) == "number" and count > 0 and type(buyout) == "number" and buyout > 0 then
      local price = math.ceil(buyout / count)
      counts[itemID][price] = (counts[itemID][price] or 0) + count
      suffixed[itemID] = suffixed[itemID] or not materials[itemID] and ns.HasSuffix(entry.itemLink) or nil
    end
    -- (8 the least bid, 9 the step over the present one, 11 the present one, 12 whether it's yours)
    local first, step, bid = info and info[8], info and info[9], info and info[11]
    if itemID and type(count) == "number" and count > 0 and type(first) == "number" and not info[12] then
      local cost = type(bid) == "number" and bid > 0 and bid + (tonumber(step) or 0) or first
      if cost > 0 and (not lowest[itemID] or cost / count < lowest[itemID].each) then
        lowest[itemID] = { each = cost / count, count = count, cost = cost }
      end
      suffixed[itemID] = suffixed[itemID] or not materials[itemID] and ns.HasSuffix(entry.itemLink) or nil
    end
  end
  local byItem, bargains, bids, now = {}, {}, {}, time()
  local listed = { t = now }
  for itemID, bid in pairs(lowest) do
    ns.Breathe()
    bid.t = now
    if not suffixed[itemID] and ns.GoodBid(itemID, bid) then bids[itemID] = bid end
  end
  for itemID, byPrice in pairs(counts) do
    ns.Breathe()
    byPrice = byPrice or {}
    local prices, rungs = {}, { t = now }
    for price in pairs(byPrice) do table.insert(prices, price) end
    table.sort(prices)
    for _, price in ipairs(prices) do
      table.insert(rungs, price)
      table.insert(rungs, byPrice[price])
      listed[itemID] = (listed[itemID] or 0) + byPrice[price]
    end
    if materials[itemID] then
      byItem[itemID] = rungs[1] and rungs or nil
    elseif rungs[1] and not suffixed[itemID] then
      bargains[itemID] = ns.Bargain(itemID, rungs)
    end
  end
  return byItem, bargains, bids, listed
end

-- How many of an item the auction house's own lists say are up: a search's results, with each item's total, an item's
-- auctions, and the quick scan TiboCraftProfit starts after a full one (ns.CountAll). Surer than the full scan's auctions,
-- which lack some. Seen in game (2026-12-28): 37 Tanning Racks in it, near 800 in the search minutes later; why isn't
-- known. market.seen[itemID] = { n, t (when) }, of the items recipes use: counted before any full scan for SEEN_HOLDS
-- seconds (ns.ScanListed). A search's count reaching Stock: seen in game (2026-12-28); bags and the quick scan, not tested.
-- market.heard: the last answers the auction house gave, oldest first, as text for /tcp debug.
do
  local SEEN_HOLDS, HEARD = 3600, 12
  local function Hear(fmt, ...)
    if not market then ns.NewMarket() end
    market.heard = market.heard or {}
    table.insert(market.heard, date("%H:%M:%S ") .. string.format(fmt, ...))
    if #market.heard > HEARD then table.remove(market.heard, 1) end
  end
  function ns.SeenHolds(seen) return time() - seen.t < SEEN_HOLDS end
  -- Those that still hold, for the market a full scan makes anew.
  function ns.SeenListed(old)
    local kept
    for itemID, seen in pairs(old and old.seen or {}) do
      if ns.SeenHolds(seen) then
        kept = kept or {}
        kept[itemID] = seen
      end
    end
    return kept
  end
  -- `all`: these are all there are; else (some to load yet, or an item with random suffixes) at least these, which count
  -- only over what is known.
  local function Note(itemID, n, all)
    if n <= 0 or not ns.Items[itemID] then return false end
    if not market then ns.NewMarket() end
    market.seen = market.seen or {}
    local seen = market.seen[itemID]
    local known = seen and ns.SeenHolds(seen) and seen.n or market.listed and market.listed[itemID] or 0
    if not all and n <= known then return false end
    market.seen[itemID] = { n = n, t = time() }
    return true
  end
  -- An item's own auctions: a commodity's (its ID), or those of an item key, gear and bags.
  function ns.NoteSearch(item)
    local noted
    if type(item) == "number" then
      local n = 0
      for i = 1, C_AuctionHouse.GetNumCommoditySearchResults(item) do
        local info = C_AuctionHouse.GetCommoditySearchResultInfo(item, i)
        n = n + (info and info.quantity or 0)
      end
      local all = C_AuctionHouse.HasFullCommoditySearchResults(item)
      noted = Note(item, n, all)
      Hear("search of %d: %d%s", item, n, all and "" or ", not all loaded")
    elseif C_AuctionHouse.GetItemSearchResultsQuantity and C_AuctionHouse.HasFullItemSearchResults then
      local n, all = C_AuctionHouse.GetItemSearchResultsQuantity(item) or 0, C_AuctionHouse.HasFullItemSearchResults(item)
      noted = Note(item.itemID, n, all and (item.itemSuffix or 0) == 0)
      Hear("search of %d, level %s, suffix %s: %d%s", item.itemID, tostring(item.itemLevel), tostring(item.itemSuffix), n,
        all and "" or ", not all loaded")
    end
    if noted then ns.Refresh() end
  end
  -- A list of items, each with its total: one with random suffixes has a row for each.
  function ns.NoteBrowse(results)
    local totals, suffixed, noted = {}, {}, false
    for _, result in ipairs(type(results) == "table" and results or {}) do
      local key, n = result.itemKey, result.totalQuantity
      if key and key.itemID and n then
        totals[key.itemID] = (totals[key.itemID] or 0) + n
        suffixed[key.itemID] = suffixed[key.itemID] or (key.itemSuffix or 0) ~= 0
      end
    end
    for itemID, n in pairs(totals) do noted = Note(itemID, n, not suffixed[itemID]) or noted end
    local first = not ns.counting and type(results) == "table" and results[1]
    if first and first.itemKey then
      Hear("list of %d, first %d, level %s: %s", #results, first.itemKey.itemID, tostring(first.itemKey.itemLevel),
        tostring(first.totalQuantity))
    end
    if noted and not ns.counting then ns.Refresh() end -- (the quick scan's many pages: once, at its end)
  end
  -- Starts the quick scan, after a full one while the auction house is open. ns.counting: true while it runs.
  function ns.CountAll()
    if ns.CanScanMaterials() and Market.StartQuickScan() then ns.counting = true end
    Hear("counting after a full scan: %s", ns.counting and "started" or "not started")
  end
end

local function SaveMarket(items, bargains, bids, listed)
  market = { time = time(), items = items, bargains = bargains, bids = bids, listed = listed, seen = ns.SeenListed(market),
    heard = market and market.heard }
  TiboCraftProfitDB.market = TiboCraftProfitDB.market or {}
  TiboCraftProfitDB.market[MarketKey()] = market
end

function ns.NewMarket() SaveMarket({}) end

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
    ns.Breathe()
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
  ns.Later(function() -- (a hundred thousand auctions)
    SaveMarket(Rungs(rawFullScan))
    SavePatternScan(rawFullScan)
    ns.Refresh()
    ns.CountAll()
  end)
end

-- The auction addon's quick full scan (browse results, no single auctions) on the modern auction house.
local function OnQuickScan(rawScan)
  ns.counting = nil
  ns.NoteBrowse(rawScan)
  SavePatternScan(rawScan)
  ns.Refresh()
end

-- A commodity search (selecting an item in the auction addon's search results, or the selling tab) lists the
-- item's auctions by unit price, cheapest first. When not all have loaded, its rungs replace the kept ones
-- up to its dearest price (where loading may stop partway) and the kept ones above that stay.
local function OnCommoditySearch(itemID)
  ns.NoteSearch(itemID)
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
    local onSearch, onItem, events = Safely(OnCommoditySearch), Safely(ns.NoteSearch), CreateFrame("Frame")
    for _, event in ipairs({ "COMMODITY_SEARCH_RESULTS_UPDATED", "COMMODITY_SEARCH_RESULTS_ADDED",
      "ITEM_SEARCH_RESULTS_UPDATED" }) do
      pcall(events.RegisterEvent, events, event)
    end
    -- The material scan moves on as soon as the server answers its search, even with no auctions: the auction addon
    -- may search an empty answer again and never say it's done, which left the scan waiting SEARCH_TIMEOUT.
    events:SetScript("OnEvent", function(_, event, arg)
      if type(arg) == "number" then onSearch(arg) end
      if event == "COMMODITY_SEARCH_RESULTS_UPDATED" then Searched(arg) end
      if event == "ITEM_SEARCH_RESULTS_UPDATED" and type(arg) == "table" then
        onItem(arg)
        Searched(arg.itemID)
      end
    end)
    local browse, onBrowse = CreateFrame("Frame"), Safely(ns.NoteBrowse)
    for _, event in ipairs({ "AUCTION_HOUSE_BROWSE_RESULTS_UPDATED", "AUCTION_HOUSE_BROWSE_RESULTS_ADDED" }) do
      pcall(browse.RegisterEvent, browse, event)
    end
    browse:SetScript("OnEvent", function(_, event, added)
      if event == "AUCTION_HOUSE_BROWSE_RESULTS_ADDED" then return onBrowse(added) end
      onBrowse(C_AuctionHouse.GetBrowseResults and C_AuctionHouse.GetBrowseResults())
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
    if not auctionHouseOpen then scan, ns.counting = nil, nil end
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
  local fresh = (rungs.t or 0) >= ns.OncePass("scan", 1, Prices.LastScan)
  for i = 1, #rungs, 2 do
    if fresh or rungs[i] >= low then return rungs, i end
  end
end

ns.Ladder = Ladder
-- The bargains of the last full scan (Rungs): { [itemID] = rungs }.
function ns.Bargains() return market and market.bargains or {} end
-- Its bids worth making, as Rungs gives them.
function ns.Bids() return market and market.bids or {} end
-- The materials' kept auctions, the same way.
function ns.MarketItems() return market and market.items or {} end

-- What buying `count` of an auction item costs once `from` have been bought for the same batch: its
-- auctions cheapest first (part of the last stack, pro rata), anything past them at the dearest
-- price seen, none over what a vendor that always has it asks (ns.PriceCap). Without kept auctions, the lowest price for
-- all of them.
local function AuctionCost(itemID, from, count)
  local rungs, first = Ladder(itemID)
  local cap = ns.PriceCap(itemID) or math.huge
  if not rungs then
    local price = AuctionPrice(itemID)
    return price and math.min(price, cap) * count
  end
  local cost, finish, seen = 0, from + count, 0
  for i = first, #rungs, 2 do
    local price, n = math.min(rungs[i], cap), rungs[i + 1]
    local lo, hi = math.max(from, seen), math.min(finish, seen + n)
    if hi > lo then cost = cost + (hi - lo) * price end
    seen = seen + n
    if seen >= finish then return cost end
  end
  return cost + (finish - math.max(from, seen)) * math.min(rungs[#rungs - 1], cap)
end

ns.AuctionCost = AuctionCost

-- How many of an item are listed: the kept auctions' total, else the last price scan's count
-- (its highest that day, Prices.Listed), or nil if unknown.
do
  local function Listed(itemID)
    local rungs, first = Ladder(itemID)
    if rungs then
      local count = 0
      for i = first, #rungs, 2 do count = count + rungs[i + 1] end
      return count
    end
    return Prices.Listed(itemID)
  end
  function ns.Listed(itemID) return ns.OncePass("listed", itemID, Listed) end
end

-- How many of an item you last saw listed, and when: in the auction house's lists (third value true; ns.NoteSearch), else in your last
-- full scan (0: none). nil without either, for an item a vendor always has, or when `updated`, the time of the count it
-- would replace, is newer or not known (but for one of those lists that still holds). Not Prices.Listed: that is a day's
-- highest. SAME_SCAN: that count may come from this very scan, stamped a little later; two are 15 minutes apart.
do
  local SAME_SCAN = 600
  function ns.ScanListed(itemID, updated)
    if not market or ns.VendorSupply(itemID) == "unlimited" then return nil end
    local listed, seen = market.listed, market.seen and market.seen[itemID]
    if seen and (ns.SeenHolds(seen) or updated and seen.t + SAME_SCAN >= updated and not (listed and listed.t > seen.t)) then
      return seen.n, seen.t, true
    end
    if not (listed and updated) or listed.t + SAME_SCAN < updated then return nil end
    return listed[itemID] or 0, listed.t
  end
end

-- Cheapest way to get `count` of an item: buy it, or make it with a known recipe (ns.CanMake). Unlike
-- ReagentPrice's per-item price, this counts whole crafts: 3 Bronze Bars take 2 smelts (4 bars),
-- which can cost more than buying 3. Returns { cost, buys = { { itemID, count, vendor }, ... },
-- casts = { [spellID] = crafts }, seconds, node }; node is the choice as a tree, { itemID, count,
-- cost, and when made spellID, times (crafts) and children (the materials' nodes) }; cost is nil when a price is missing, and then crafting
-- is only chosen over an unpriced purchase. seconds is the casting it takes (nil if a cast time is
-- unknown), plus SwitchSeconds() per recipe; with `lambda` > 0 (copper per second) the time counts
-- as cost when choosing, as in ReagentPrice. Auction buys cost AuctionCost after `used` (item ID ->
-- count already bought for the batch), which the chosen plan's buys are added to.
-- A recipe with a cooldown is cast once at most in the batch: `used` also holds the keys of ns.Cooldown already cast
-- (key -> the recipe), the chosen plan's added (`cooldowns`, its own and its materials'), so no other material of the
-- batch casts one with the same key. That cast makes its yield, and the rest of `count` is bought: the node's `rest` is then
-- its count, and its last child that purchase, a node of its own item with `bought = true`.
-- One got by disenchanting (ns.planDisenchant, only while What to do plans) has `pieces`, how many items are
-- disenchanted for it, no spellID, and what they are as children.
-- Picking a recipe and starting its queue; queued casts follow each other. TiboCraftProfitDB.switchSeconds (Options).
local function SwitchSeconds() return TiboCraftProfitDB and TiboCraftProfitDB.switchSeconds or 5 end
local function Plan(itemID, count, visiting, lambda, used)
  if ns.planSize then lambda = ns.planSize.lambda end -- (making 40 of them to save 2 silver isn't worth the time)
  local each, source = BuyPrice(itemID)
  local price = each
  if source == "auction" and price then price = AuctionCost(itemID, used[itemID] or 0, count) / count end
  local best = { cost = price and price * count, casts = {}, seconds = 0, cooldowns = {},
    buys = { { itemID = itemID, count = count, vendor = source == "vendor" } } }
  best.node = { itemID = itemID, count = count, cost = best.cost }
  local bestScore = best.cost
  local makers = MadeBy[itemID]
  if makers and ns.CraftMaterials() and not visiting[itemID] then
    visiting[itemID] = true
    for _, spellID in ipairs(makers) do
      local _, key = ns.Cooldown(spellID)
      if ns.CanMake(spellID) and not (key and used[key]) then
        local recipe, buys, before, cooldowns = ns.Recipes[spellID], {}, {}, {}
        for id, n in pairs(used) do before[id] = n end
        local yield = ns.Yield(recipe)
        local times, cost = key and 1 or math.ceil(count / yield), 0
        local rest = key and count > yield and count - yield or 0
        if key then used[key], cooldowns[key] = spellID, spellID end
        local casts, cast, children = { [spellID] = times }, CastSeconds(spellID), {}
        local seconds = cast and cast * times + SwitchSeconds()
        for i = 1, #recipe.r, 2 do
          local sub = Plan(recipe.r[i], recipe.r[i + 1] * times, visiting, lambda, used)
          cost = cost and sub.cost and cost + sub.cost
          seconds = seconds and sub.seconds and seconds + sub.seconds
          for _, b in ipairs(sub.buys) do table.insert(buys, b) end
          for id, n in pairs(sub.casts) do casts[id] = (casts[id] or 0) + n end
          for k, id in pairs(sub.cooldowns) do cooldowns[k] = id end
          table.insert(children, sub.node)
        end
        if rest > 0 then -- what one cast doesn't make, bought
          local restCost = each
            and (source == "auction" and AuctionCost(itemID, used[itemID] or 0, rest) or each * rest)
          cost = cost and restCost and cost + restCost
          table.insert(buys, { itemID = itemID, count = rest, vendor = source == "vendor" })
          table.insert(children, { itemID = itemID, count = rest, cost = restCost, bought = true })
        end
        local score = cost and cost + ((lambda or 0) > 0 and seconds and lambda * seconds or 0)
        if cost and (not bestScore or score < bestScore) then
          best, bestScore = { cost = cost, buys = buys, casts = casts, seconds = seconds, cooldowns = cooldowns,
            node = { itemID = itemID, count = count, cost = cost, spellID = spellID, times = times, children = children,
              rest = rest > 0 and rest or nil } }, score
        end
        for id in pairs(used) do used[id] = before[id] end -- undo this option's buys and cooldowns
      end
    end
    visiting[itemID] = nil
  end
  -- What to do (Advice.lua): what it's disenchanted from, when that's worth it. The node's `pieces` is then how many
  -- are disenchanted, and its children what they are.
  if ns.planDisenchant and not visiting[itemID] then
    visiting[itemID] = true
    local before = Cooldowns.Copy(used)
    local way = ns.planDisenchant(itemID, count, best.cost, used, function(id, n)
      return Plan(id, n, visiting, lambda, used)
    end)
    if way then
      local cast = CastSeconds(DISENCHANT_SPELL) or 3
      way.casts[DISENCHANT_SPELL] = (way.casts[DISENCHANT_SPELL] or 0) + way.node.pieces
      way.seconds = way.seconds and way.seconds + cast * way.node.pieces + SwitchSeconds()
      best = way
    end
    for id in pairs(used) do used[id] = before[id] end
    visiting[itemID] = nil
  end
  for _, b in ipairs(best.buys) do used[b.itemID] = (used[b.itemID] or 0) + b.count end
  for k, id in pairs(best.cooldowns) do used[k] = id end
  return best
end

-- `crafts` crafts of a recipe made as one batch, making materials where that's cheaper for the
-- amount needed (see Plan), or in "goldh" mode where that gives more gold per hour for the batch,
-- at the least one craft sells for (PlanRevenue): { cost, seconds, auction, vendor, short, nodes }. auction and vendor list
-- { itemID, count } to buy, in the order first needed; short lists auction materials needing more
-- than were listed, as { itemID, count, listed }; nodes has Plan's tree for each material, in order. seconds counts every cast (the recipe's and the
-- materials') plus SwitchSeconds() for each recipe used. cost or seconds is nil when a price or a
-- cast time is missing. A recipe with a cooldown takes its key for itself: none of its materials is cast with it.
-- cooldowns lists the recipes with one that its materials are made with (nil when none). `without`: recipes whose
-- cooldowns it can't use. `ready`: every cooldown taken as ready.
local function BuildBatch(spellID, crafts, lambda, without, ready)
  local recipe, cost, casts = ns.Recipes[spellID], 0, { [spellID] = crafts }
  local byItem, auction, vendor, short, nodes, used = {}, {}, {}, {}, {}, Cooldowns[ready and "Own" or "Start"](spellID)
  for _, id in ipairs(without or {}) do used[select(2, ns.Cooldown(id))] = id end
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
    if listed and ns.planBought then listed = math.max(0, listed - (ns.planBought[m.itemID] or 0)) end
    if listed and m.count > listed then table.insert(short, { itemID = m.itemID, count = m.count, listed = listed }) end
  end
  local seconds = 0
  for id, n in pairs(casts) do
    local cast = CastSeconds(id) or id == DISENCHANT_SPELL and 3
    seconds = seconds and cast and seconds + cast * n + SwitchSeconds()
  end
  return { cost = cost, seconds = seconds, auction = auction, vendor = vendor, short = short, nodes = nodes,
    cooldowns = Cooldowns.Materials(used, spellID) }
end
-- The recipes its materials would be made with if their cooldowns were ready, and what the batch would cost then; nil
-- when none.
function Cooldowns.WaitingFor(spellID, crafts)
  local below, waiting = false, false
  for i = 1, #ns.Recipes[spellID].r, 2 do below = below or Cooldowns.below[ns.Recipes[spellID].r[i]] end
  for _, id in pairs(below and Cooldowns.Start(spellID) or {}) do waiting = waiting or id == true end
  if not waiting then return nil end
  local batch, list = BuildBatch(spellID, crafts, 0, nil, true), {}
  for _, id in ipairs(batch.cooldowns or {}) do
    if ns.CooldownState(id) == "waiting" then table.insert(list, id) end
  end
  if list[1] then return list, batch.cost end
end
-- What one craft of a batch of `crafts` sells for at the least, for "goldh" to plan with: the suggested price after
-- the cut (the lowest any Sell counts on the auction house) or a vendor's, and nothing when Sell: Safe would count
-- neither (it doesn't sell fast, or another source says it doesn't sell, and vendors don't buy it). The same whichever
-- Sell is chosen, so Sell changes only what a batch is sold for, never how its materials are made. At the least,
-- because a faster, dearer plan that pays more per hour at one price pays more at any higher one: so whatever Sell is
-- chosen, "goldh" never gives less gold per hour than "cheapest".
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
-- for. nil when the revenue, a price or a cast time is missing, and for a recipe with a cooldown (ns.Cooldown: its
-- casting isn't what limits it). `batch` reuses one already built.
function ns.PerHour(spellID, crafts, revenue, batch, extra) -- extra: seconds selling takes (ns.SellSeconds)
  batch = batch or ns.Batch(spellID, crafts)
  if ns.Cooldown(spellID) then return nil, batch end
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
-- saves what its searches find. With `disenchant` (the Disenchant view), so does what it disenchants into.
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
  -- What you already hold or have in the mail (ns.Holding, as Options has it) comes off: the costs stay at market prices.
  local have = {}
  local function ToBuy(list)
    local left = {}
    for _, m in ipairs(list) do
      local owned, where = ns.Holding(m.itemID)
      if owned > 0 then
        table.insert(have, string.format("%dx %s (%s)", math.min(owned, m.count), ns.ItemName(m.itemID), where))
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

-- The auction addon's shopping lists this addon made: CreateShoppingList's, the jobs' and the watch list, and those of when
-- each recipe had its own, "TiboCraftProfit: <recipe>" and, under its old name, "Profit: <recipe>".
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

-- Who could learn a recipe now, for What to do: this character, else, with `all`, the other one with the highest skill
-- for it; nil when nobody could, no trainer or pattern on sale teaches it, the skill it asks for or the specialization
-- (ns.HasSpecialty) isn't known for sure (gold goes into it), or its vendors want a reputation. With `below`, the one
-- nearest to the skill it asks for among those whose level lets them reach it (ns.CanRaise); also that one's skill and
-- the one asked for. `sold`: a vendor is known to have its pattern.
function ns.Learner(spellID, all, below, sold)
  local r, learn = ns.Recipes[spellID], ns.LearnSkill(spellID)
  if not learn or not (sold or Taught(spellID) or PatternSold(spellID)) then return nil end
  for _, line in ipairs(r.w or {}) do if line:match(" %(%a+ed%)$") or line:match(" %(Friendly%)$") then return nil end end
  local me, best, skill = ns.MyName(), nil, nil
  local function Try(name, level)
    if not level or level < 1 or (level < learn) ~= (below or false) or not ns.HasSpecialty(spellID, name)
      or below and not ns.CanRaise(name, level, learn) then return end
    if not skill or level > skill or level == skill and best ~= me and name < best then best, skill = name, level end
  end
  Try(me, ns.SkillLevel(r.p))
  if best and not below then return best end
  for name, entry in pairs(all and ns.OtherCharacters() or {}) do Try(name, entry.skills and entry.skills[r.p]) end
  return best, skill, learn
end

-- Recipes to rank, each with its evaluation. Filters:
--   "mine"  (default, for /tcp top) this character's professions: known recipes plus ones learnable now,
--           including ones whose learn level hasn't been recorded (learnable = nil)
--   "known" known recipes only
--   a function: the recipes it answers true for, by spell ID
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
-- Safe, a batch big enough doesn't sell fast and loses at the vendor's price), "listed"
-- (the last scan listed too few of a material; the third value is the most crafts it has them for) or "cooldown" (a
-- recipe with one, ns.Cooldown, is one craft at most: one craft makes a profit, short of the gold to earn; the third
-- value 1). A
-- batch never needs more of a material than was listed (ns.Batch's short).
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
    one.cost or "", ns.planAll and "all" or "", ns.planDisenchant and "disenchant" or "" }, ":")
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
  if ns.Cooldown(spellID) then -- one craft at a time
    if Fits(1) then return 1 end
    if mode == "spend" then return nil, "budget" end
    if Revenue(1) <= one then return nil, "loss" end
    return nil, "cooldown", 1
  end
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
-- scan's materials), "pace", "cooldown" (a recipe with one, ns.Cooldown: 1) or "max". An auction price well over
-- the usual one (HighPrice, sales addon) may not hold for a batch, so the sale counts no more than that: `counted`
-- is then { sale, today }, one craft's, and `revenue(n)` is what one craft of n counts for.
local MAX_ROWS = 8
-- How much dearer one more craft can get at once before Best batch stops buying, in percent (set in Options).
ns.DEFAULT_JUMP_PCT = 10
function ns.JumpPct() return TiboCraftProfitDB.jumpPct or ns.DEFAULT_JUMP_PCT end
-- The least margin, in percent of its cost, the next craft must still make (Options); it must also keep a share of
-- the first craft's (KeepMarginPct), so buying stops well before the last craft barely pays.
ns.DEFAULT_MIN_MARGIN = 10
-- (What to do has its own limits: the default here, whatever the player set for Best batch.)
function ns.MinMarginPct() return not ns.planSize and TiboCraftProfitDB.minMarginPct or ns.DEFAULT_MIN_MARGIN end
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

-- An auction price, at most HighPrice over the item's usual one (ns.UsualHeld).
local function UsualCap(itemID, price)
  local usual = ns.UsualHeld(itemID)
  return usual and math.min(price, usual * HighPrice()) or price
end

local function BestBatch(spellID, sellTo, one, rev1, soldTo)
  local r = ns.Recipes[spellID]
  local result = { steps = {} }
  if not (one.cost and rev1) then result.why = "price" return result end
  if #one.short > 0 then result.why = "listed" return result end
  local limit, by = MAX_CRAFTS, "max"
  if ns.Cooldown(spellID) then limit, by = 1, "cooldown" end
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
  if ns.planSize then -- What to do (Advice.lua)
    local n = math.huge
    if perCraft and perCraft > 0 and (soldTo == "auction" or soldTo == "disenchant") then
      n = math.max(1, math.floor(ns.SalesRoom(saleItem, ns.planSize) / perCraft))
    end
    if n < limit then limit, by = n, "pace" end
    local ten = ns.Batch(spellID, 10) -- (what one more craft takes, its materials' crafts too)
    local cast = (ten.seconds and one.seconds and (ten.seconds - one.seconds) / 9 or 3)
      + (soldTo == "disenchant" and (CastSeconds(DISENCHANT_SPELL) or 3) * ns.Yield(r) or 0)
    n = math.max(1, math.floor(ns.planSize.seconds / cast))
    if n < limit then limit, by = n, "time" end
  elseif pace and (soldTo == "auction" or soldTo == "disenchant") and sellTo ~= "safe" and sellTo ~= "desafe" then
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
  result.firstMargin, result.need = firstMargin, ns.planSize and least or math.max(least, firstMargin * ns.KeepMarginPct() / 100)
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
  if not deep and by ~= "pace" and by ~= "cooldown" then result.best, result.why, result.stop = nil, "flat", nil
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
  local disenchant = ns.planDisenchant -- (the sizes are for materials bought or made: gear to disenchant runs out)
  ns.planDisenchant = nil
  local one, rev1, soldTo = ns.Batch(spellID, 1), Sale(spellID, sellTo, 1)
  local key = table.concat({ spellID, sellTo or "", ns.CraftMode(), ns.JumpPct(), ns.MinMarginPct(), ns.KeepMarginPct(),
    math.floor((ns.Money() or 0) / 10000), rev1 or "", one.cost or "", ns.planAll and "all" or "",
    ns.planSize and table.concat({ ns.planSize.share, ns.planSize.seconds, ns.planSize.lambda }, "/") or "" }, ":")
  local result = not ns.planBought and stepsCache[key] -- (what the plan's other rows buy isn't in the key)
  if not result then
    result = BestBatch(spellID, sellTo, one, rev1, soldTo)
    if not ns.planBought then stepsCache[key] = result end
  end
  if rows and result.sizes and not result.rows then result.rows, result.steps = true, BatchRows(spellID, result) end
  ns.planDisenchant = disenchant
  return result
end

-- With `crafts`, each row also gets perHour, short and seconds for a batch of that many (see ns.PerHour).
-- `crafts` may instead be { mode = "spend" | "earn", amount = copper }: each row's batch is then
-- ns.CraftsFor's, in e.crafts (nil when none fits, with why in e.noBatch; the row is priced for 1 craft,
-- without a batch). A set number of crafts the listed materials can't supply has no batch either
-- (e.noBatch "listed"); e.mostCrafts is then how many they can. A set number above one of a recipe with a cooldown
-- is cut to a batch of one craft (e.crafts 1, e.cooldownCut true; no perHour, as ns.PerHour gives none).
function ns.Rank(filter, profession, search, sellTo, crafts)
  filter = filter or "mine"
  search = search and search ~= "" and search:lower() or nil
  local rows = {}
  for spellID, recipe in pairs(ns.Recipes) do
    ns.Breathe()
    local include = recipe.m and not recipe.x
      and (not profession or recipe.p == profession or (type(profession) == "table" and profession[recipe.p]))
      and (not search or recipe.n:lower():find(search, 1, true))
      -- the Disenchant view lists only what disenchants
      and (sellTo ~= "disenchant" and sellTo ~= "desafe" or ns.DisenchantSkill(recipe.m[1]) ~= nil)
    if include and filter ~= "all" then
      local known = ns.IsKnown(spellID)
      if type(filter) == "function" then
        include = filter(spellID)
      elseif filter == "known" then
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
      local why, most, cut
      if type(crafts) == "table" then n, why, most = ns.CraftsFor(spellID, sellTo, crafts.mode, crafts.amount)
      elseif crafts and crafts > 1 and ns.Cooldown(spellID) then n, cut = 1, true end
      local e = ns.Evaluate(spellID, sellTo, n or 1)
      e.known, e.canLearn, e.color = ns.IsKnown(spellID), ns.CanLearn(spellID), ns.Color(spellID)
      if filter == "characters" and not e.known then -- another character's: who, at their skill
        local skill
        e.crafter, skill = ns.KnownByOther(spellID)
        e.color = ns.Color(spellID, skill)
      end
      e.key, e.name, e.crafts, e.noBatch, e.mostCrafts, e.cooldownCut = spellID, recipe.n, n, why, most, cut
      if sellTo == "disenchant" or sellTo == "desafe" then -- the Disenchant view's Enchanting column
        e.deCan, e.enchanting, e.deWho, e.deBop = ns.WhoDisenchants(recipe.m[1], spellID)
      end
      e.confidence = recipe.m and ns.Confidence(spellID, e, n or 1, sellTo)
      local saleItem, saleCount = recipe.m and ns.SaleItem(e, n or 1)
      local pace = saleItem and ns.Pace(saleItem, saleCount)
      e.stock = pace and pace.days
      e.pace = pace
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

-- Disenchant from the AH lists only gear the price addon saw today: it keeps an item's price after its auctions are gone.
local function SeenToday(itemID) return AuctionAge(itemID) == 0 end

-- Item IDs the price addon has prices for (Prices.ItemIds), else, when its data can't be read that way, every item
-- in our data. Second value: true if from the price addon.
local function PricedItemIDs()
  local ids = Prices.ItemIds(ns.Breathe)
  if ids then return ids, true end
  local ids = {}
  for _, de in pairs(ns.Disenchant) do
    for _, itemID in ipairs(de.i) do table.insert(ids, itemID) end
  end
  return ids, false
end
ns.PricedItemIDs = PricedItemIDs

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

-- Materials the crafting addon's Enchanting route still needs (more than you hold), as a set: its API's reagents for the
-- route to the targets on its route page. Empty without that addon or an Enchanting route.
local function RouteNeeds()
  local needs = {}
  if not (ns.Uses("crafting") and Data.Has("crafting.Professions")) then return needs end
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
-- name, in green what the crafting addon's Enchanting route still needs (RouteNeeds). Leaves out items needing
-- more Enchanting skill than the character has (or than `enchanting`, another's); their count is the second value.
function ns.DisenchantDeals(search, enchanting)
  search = search and search ~= "" and search:lower() or nil
  enchanting = enchanting or ns.SkillLevel("Enchanting") or 0
  local rows, tooHigh, needs = {}, 0, RouteNeeds()
  for _, itemID in ipairs((PricedItemIDs())) do
    ns.Breathe()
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

-- The Resell view: recipe items vendors sell for gold and the auction house asks more for ---------------------------

-- Who sells recipe item `itemID` for gold, the one to go to first: in stock when last visited, then not visited, then
-- without it. { { npc, name, zone, x, y (on the zone's map, 0 to 100), usable (false: only the other faction's; nil:
-- not known), stock, seen (ns.VendorStock's) } }, any field but the name nil when unknown. The NPC database's, then
-- who the crafting addon and the recipe's own data (r.w) name besides (TiboHub.Vendors.List).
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
  local function Add(v)
    if v.name and not named[v.name] then
      named[v.name] = true
      v.order = #list
      if v.npc and spellID then v.stock, v.seen = ns.VendorStock(v.npc, itemID) end -- (only recipes' is recorded)
      table.insert(list, v)
    end
  end
  local uses = ns.Uses("vendors")
  for _, v in ipairs(Vendors.List(uses and itemID or nil, ns.Uses("crafting") and spellID or nil)) do Add(v) end
  for _, name in ipairs(spellID and NamedVendors(spellID) or {}) do
    local npc = uses and not named[name] and SellerByName(name)
    local ok, v = false, nil
    if npc then ok, v = pcall(Vendors.Describe, npc) end
    Add(ok and v or { name = name })
  end
  table.sort(list, function(a, b)
    local x, y = StockRank(a), StockRank(b)
    if x ~= y then return x < y end
    if (a.x ~= nil) ~= (b.x ~= nil) then return a.x ~= nil end
    return a.order < b.order
  end)
  return list
end

-- What an item usually goes for by the price addon's own scans (TiboHub.Prices.Usual), and how many days that is over;
-- nil without any. Kept per item ({ usual, days }) until the price addon's prices change (its OnChanged, at login
-- below): the list asks for every recipe on each redraw. None is not kept: the price addon may not be ready yet.
local usualLows = {}
local function UsualLow(itemID)
  local kept = usualLows[itemID]
  if not kept then
    local ok, usual, days = pcall(Prices.Usual, itemID)
    if not (ok and usual) then return nil end
    kept = { usual, days }
    usualLows[itemID] = kept
  end
  return kept[1], kept[2]
end
ns.UsualLow = UsualLow
-- An item's lowest price on each day the price addon's scans saw it, { [day] = copper } (days in a row are 1 apart), and
-- the newest of them; empty without any.
function ns.DailyLows(itemID)
  local lows, newest = {}, nil
  local ok, days = pcall(Prices.History, itemID)
  for _, d in ipairs(ok and days or {}) do lows[d.day], newest = d.low, math.max(newest or d.day, d.day) end
  return lows, newest
end

-- Whether today is a good time to buy or to sell an item, by its lowest price against the middle one of the 14 days scanned
-- before, on a scale of five steps: { step (1: buy, 2: about as usual, 3 to 5: a fair, a good and the best time to sell),
-- pct (how far under or over, in percent), usual (that middle price), right (how many times in 100 that step was right: the
-- price rose, or fell, in the 7 days after; nil on step 2), wait (nil unless it's very cheap: ns.WaitText) }; false when too little is known to say (not seen today, few days scanned, few sold a
-- day or no sales data, or worth next to nothing); nil without an auction price. One step only to buy: in the scans, a
-- price 40% under rose after no more often than one 8% under, while the dearer it was, the more often it fell.
-- The percentages are what tools/lab/timing.lua says of three weeks of one player's scans: its limits are the same.
do -- (a block: Core.lua's main chunk is at Lua's 200 locals)
  local BEFORE, LEAST, CHEAP, SOLD, MANY = 14, 5, 100, 20, 200
  local ENDS = { 0.95, 1.05, 1.2, 1.6, math.huge } -- the share of the usual price each step ends at
  local TIMING_RIGHT = { material = { 59, nil, 63, 63, 76 }, many = { 61, nil, 64, 74, 86 }, some = { 71, nil, 67, 77, 91 } }
  -- Listing what is at WAIT_UNDER of its usual price or less for WAIT_RISE times today's, by tools/lab/timing.lua: in how many
  -- times in 100 the lowest price came to it within WAIT_DAYS, and in how many it hadn't and was under the day's. Dearer
  -- than that, waiting gained next to nothing or lost.
  local WAIT_UNDER, WAIT_RISE, WAIT_DAYS, WAIT_REACHED, WAIT_LOWER = 0.8, 1.2, 3, 62, 28
  -- The middle one of a list of prices, which it sorts; nil with too few days.
  local function Middle(list)
    table.sort(list)
    return #list >= LEAST and list[math.ceil(#list / 2)] or nil
  end
  local materials -- [itemID] = true: what any recipe takes
  local function IsMaterial(itemID)
    if not materials then
      materials = {}
      for _, recipe in pairs(ns.Recipes) do
        for i = 1, #(recipe.r or {}), 2 do materials[recipe.r[i]] = true end
      end
    end
    return materials[itemID]
  end
  function ns.Timing(itemID)
    local price = AuctionPrice(itemID)
    if not price then return nil end
    local row = PaceRow(itemID)
    local sold = row and row.perDay or 0
    if sold < SOLD or AuctionAge(itemID) ~= 0 then return false end
    local lows, newest = ns.DailyLows(itemID)
    local before = {}
    for day, low in pairs(lows) do
      if day ~= newest and day >= newest - BEFORE then table.insert(before, low) end
    end
    local usual = Middle(before)
    if not usual or usual < CHEAP then return false end
    local share, step = price / usual, 1
    while share > ENDS[step] do step = step + 1 end
    local right = TIMING_RIGHT[IsMaterial(itemID) and "material" or sold >= MANY and "many" or "some"]
    return { step = step, pct = math.floor(math.abs(share - 1) * 100 + 0.5), usual = usual, right = right[step],
      wait = share <= WAIT_UNDER and math.floor(price * WAIT_RISE) or nil }
  end
  -- What the price to list a very cheap item at rests on (ns.Timing's `wait`, always under its usual price), as a text.
  function ns.WaitText()
    return string.format(L["%d%% over today's: its price came to that within %d days %d%% of the times, and %d%% it was lower " ..
      "than today's by then. List only a part of it."], WAIT_RISE * 100 - 100 + 0.5, WAIT_DAYS, WAIT_REACHED, WAIT_LOWER)
  end
  -- Whether today is a day to make a recipe or to wait a few, for `e` (ns.Evaluate's) of `crafts` crafts: { good, pct (how far
  -- its materials' cost is from its middle one of the 14 days before, in percent), made (its item's ns.Timing), days, right
  -- (how many times in 100 that was right, tools/lab/timing.lua's: making it that day left more than the days after, or
  -- less) }: good with its materials cheap and its item dear, not with its materials dear. nil when neither, or too little is
  -- known; when it doesn't leave MARGIN at the lower of today's price and the usual one, since a good day for a recipe that
  -- loses is no reason to make it; and with a cooldown, which waiting would waste.
  local MARGIN, GOOD_RIGHT, WAIT_RIGHT = 0.1, 68, 60
  function ns.CraftTiming(spellID, e, crafts)
    local batch = e.batch
    if e.soldTo ~= "auction" or ns.Cooldown(spellID) or e.cooldowns or not (batch and batch.cost and batch.auction[1]) then
      return nil
    end
    local itemID = e.recipe.m[1]
    local made = ns.Timing(itemID)
    if not made then return nil end
    local sale = math.min(AuctionPrice(itemID), made.usual) * (1 - AH_CUT) * ns.Yield(e.recipe) * crafts
    if sale <= batch.cost * (1 + MARGIN) then return nil end
    local today, before = 0, {} -- (at the lowest prices, as the days before are known: not what a big batch adds)
    for _, m in ipairs(batch.vendor) do today = today + (BuyPrice(m.itemID) or 0) * m.count end
    for back = 1, BEFORE do before[back] = today end
    for _, m in ipairs(batch.auction) do
      local price, lows, newest = AuctionPrice(m.itemID), ns.DailyLows(m.itemID)
      if not (price and newest) or AuctionAge(m.itemID) ~= 0 then return nil end
      today = today + price * m.count
      for back = 1, BEFORE do
        local low = lows[newest - back]
        before[back] = before[back] and low and before[back] + low * m.count
      end
    end
    local costs = {}
    for back = 1, BEFORE do if before[back] then table.insert(costs, before[back]) end end
    local usual = Middle(costs)
    local share = usual and usual > 0 and today / usual or 1
    local good, wait = share <= ENDS[1] and made.step > 2, share > ENDS[2]
    if not (good or wait) then return nil end
    return { good = good, pct = math.floor(math.abs(share - 1) * 100 + 0.5), made = made, days = BEFORE,
      right = good and GOOD_RIGHT or WAIT_RIGHT }
  end
  -- What a step rests on, as texts: how far the price is from its usual, and how often that was right. nil on step 2.
  function ns.TimingText(timing)
    if timing.step == 2 then return nil end
    local buy = timing.step == 1
    return string.format(buy and L["%d%% under its price of the last %d days"] or L["%d%% over its price of the last %d days"],
      timing.pct, BEFORE), string.format(buy and L["it rose in the days after %d%% of the times"]
      or L["it fell in the days after %d%% of the times"], timing.right)
  end
  -- The scale as five squares between "Buy" and "Sell", one axis from cheap to dear, so what is good for one side is bad for
  -- the other; the price's own lit: green to buy, grey as usual, then gold, orange and red. Not tested in game.
  local SQUARE = "|TInterface\\Buttons\\WHITE8X8:8:8:0:0:8:8:0:8:0:8:%s|t"
  local LIT = { "64:192:64", "200:200:200", "255:209:0", "255:128:0", "255:64:64" }
  function ns.TimingScale(timing)
    local squares = {}
    for step, lit in ipairs(LIT) do squares[step] = SQUARE:format(step == timing.step and lit or "70:70:70") end
    return "|cffa0a0a0" .. L["Buy"] .. "|r " .. table.concat(squares, " ") .. " |cffa0a0a0" .. L["Sell"] .. "|r"
  end
  ns.TimingNeeds = { days = LEAST, sold = SOLD, price = CHEAP }
end

-- What an item can be listed at again after a sudden dip: the lowest of its 3 days before the last scanned; false when it was
-- falling already, nil when too few days are known. In 26 days of one player's scans, what was under 0.6 times its
-- median came back to this within 3 days 65% of the times (ns.DIP_HOLDS), but to its median 16% when it was falling.
ns.DIP_HOLDS = 0.65
function ns.BeforeDip(itemID)
  local lows, newest = ns.DailyLows(itemID)
  local before, last = {}, {}
  for day, low in pairs(lows) do
    if day ~= newest and day > newest - HELD_DAYS then table.insert(before, low) end
    if day ~= newest and day >= newest - 3 then table.insert(last, low) end
  end
  if #before < HELD_LEAST or #last < 2 then return nil end
  table.sort(before)
  table.sort(last)
  return last[math.ceil(#last / 2)] >= 0.75 * before[math.ceil(#before / 2)] and last[1]
end

-- What a vendor charges in gold for recipe item `itemID`, Bartering taken off; nil when no vendor sells it for gold.
-- The vendor's price as BuyPrice takes it (ns.VendorPrice; only gold prices are recorded).
local function RecipeVendorPrice(itemID)
  local spellID, price = ns.PatternItems()[itemID], ns.VendorPrice(itemID)
  if not (spellID and price) then return nil end
  -- (the data marks no enchanting formula as a vendor's, only names who sells it)
  if not (ns.VendorSupply(itemID) or NamedVendors(spellID)[1]) then return nil end
  return price
end

-- What reselling recipe item `itemID` makes: { itemID, spellID, cost (the vendor's price), today (its auction price),
-- age (days since it was seen at it), usual, days and usualFrom (the sales addon's median and the days it's over,
-- "sales", while it's used and has one; else UsualLow's, "auction"), profit (at the lower of today's and the usual
-- price, after the cut) }; nil when no vendor sells it for gold, or it has no auction price.
local function Resale(itemID)
  local today = AuctionPrice(itemID)
  local cost = today and RecipeVendorPrice(itemID)
  if not cost then return nil end
  local usual, _, days = ns.UsualPrice(itemID)
  local from = usual and "sales"
  if not usual then
    usual, days = UsualLow(itemID)
    from = usual and "auction"
  end
  return { itemID = itemID, spellID = ns.PatternItems()[itemID], cost = cost, today = today, age = AuctionAge(itemID),
    usual = usual, days = days, usualFrom = from or nil,
    profit = math.floor(math.min(today, usual or today, ns.planSize and from ~= "sales" and ns.Believed(itemID) or today)
      * (1 - AH_CUT)) - cost }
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
ns.BindsOnPickup = BindsOnPickup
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
-- The reputation recipe `spellID`'s vendors want, as a line to read, the played character's standing coloured when
-- known; the data's line it says; true when the character is known to lack it; and that standing alone, coloured
-- (nil when not known). nil for none.
local function ReputationLine(spellID)
  local faction, need, wants = NeededReputation(spellID)
  if not faction then return nil end
  local have = Standings()[faction]
  if not have then return string.format(L["Needs reputation: %s"], wants), wants, false end
  local yours = (have < need and "|cffff4040" or "|cff40c040") .. (STANDING_NAMES[have] or tostring(have)) .. "|r"
  return string.format(L["Needs reputation: %s. Yours: %s"], wants, yours), wants, have < need, yours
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
    ns.Breathe()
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
-- Has the travel addon guide you through the vendors of `rows` (ns.VendorRecipes'), each once, in the quickest order:
-- ours from every leg's seconds, or its own when it measures only from where you are.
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
  local function Totals(lines) -- what the route's recipes cost and make, under its stops
    table.insert(lines, " ")
    table.insert(lines, string.format(L["To buy them all: %s"], FormatMoney(cost)))
    table.insert(lines, string.format(L["Profit if they sell: %s"], FormatMoney(profit)))
    if left > 0 then
      table.insert(lines, string.format(L["Recipes left out: %d. A route takes %d vendors."], left, ns.MAX_STOPS))
    end
    Finish(unpack(lines))
  end
  -- A travel addon that measures only from where you are can't price the legs between vendors: it orders them itself.
  -- One vendor needs no order: the trip from where you are prices it, down the way below. Not tested in game.
  local fromHereOnly = not Travel.Has("legs") and Travel.Has("tour")
  -- (such an addon may not say combat, and refuses a route in it: said here, not as a route it didn't take)
  if fromHereOnly and InCombatLockdown() then return Finish(L["A route can't be planned in combat."]) end
  if fromHereOnly and n > 1 then
    local name = integrations.travel.name
    local ok, started = pcall(Travel.Tour, "TiboCraftProfit", stops)
    if not (ok and started) then return Finish(string.format(L["%s didn't take the route."], name)) end
    local lines = { "|cffffd100" .. string.format(L["Route: %s puts these vendors in its quickest order and starts " ..
      "once it has planned it; its window shows the order."], name) .. "|r" }
    for _, stop in ipairs(stops) do
      table.insert(lines, string.format("|cffffd100-|r %s, %s", stop.title, stop.place))
      for _, line in ipairs(stop.buy) do table.insert(lines, line) end
    end
    return Totals(lines)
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
      Finish(string.format(L["%s didn't take the route: look whether its journeys are on."],
        integrations.travel.name))
      return false
    end
    local lines = { "|cffffd100" .. (seconds < NO_WAY and string.format(L["Route: %s"], ns.TripText(seconds))
      or L["Route"]) .. "|r" }
    for i, stop in ipairs(route) do
      table.insert(lines, string.format("|cffffd100%d.|r %s, %s", i, stop.title, stop.place))
      for _, line in ipairs(stop.buy) do table.insert(lines, line) end
    end
    Totals(lines)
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

-- Colors in details' values, as text: muted, a loss or what's wrong, a gain. The window's kit has its own, but these
-- details are read without it too (/tcp <recipe>, golden.lua).
local function Grey(text) return "|cffa0a0a0" .. text .. "|r" end
local function Red(text) return "|cffff4040" .. text .. "|r" end
local function Green(text) return "|cff40c040" .. text .. "|r" end
ns.DetailColors = { grey = Grey, red = Red, green = Green }
-- Money, green as a gain and red as a loss ("no price" for nil, uncolored).
function ns.SignedMoney(copper)
  return copper and (copper < 0 and Red or Green)(FormatMoney(copper)) or FormatMoney(copper)
end

-- Buying one item to disenchant, in the shape ns.RecipeDetails gives: what it makes as figures, then each thing it
-- disenchants into.
function ns.DisenchantDetails(itemID)
  local price, skill = AuctionPrice(itemID), ns.DisenchantSkill(itemID)
  local value, outcomes = ns.DisenchantValue(itemID)
  local rows = {}
  for _, o in ipairs(outcomes or {}) do
    table.insert(rows, { string.format("%s%% %sx %s", o.chance, o.min == o.max and o.min or (o.min .. "-" .. o.max),
      ItemName(o.itemID)), o.price and string.format(L["%s each"], FormatMoney(o.price)) or Red(L["no price"]) })
  end
  return { title = "|cffffd100" .. ns.ItemDisplayName(itemID) .. "|r", alerts = {},
    figures = { { L["Profit"], ns.SignedMoney(value and price and value - price) }, { L["Buy for"], FormatMoney(price) },
      { L["Value after the cut"], FormatMoney(value) },
      { L["Skill to disenchant"], skill and tostring(skill) or Grey(L["unknown"]) } },
    sections = #rows > 0 and { { title = L["Disenchants into"], rows = rows } } or {},
    lines = { L["Click the item with the auction house open to search for it."] }, more = L["More detail"] }
end

-- How long what is listed plus yours (`pace.yours`: the batch's items, 1 for a recipe to resell) takes to sell at
-- `pace` (ns.Pace), in its tier's color: "4.4 days, counting yours".
local function SellsIn(pace, tier)
  return ns.PaceColors[tier] .. (pace.days == math.huge and L["never"] or string.format(L["%.1f days"], pace.days))
    .. "|r" .. Grey(pace.yours == 1 and L[", counting yours"] or string.format(L[", counting your %d"], pace.yours))
end

-- A recipe to resell (ns.VendorRecipes), in the shape ns.RecipeDetails gives: what reselling one makes as figures, who
-- sells it (a row a vendor: what it had on your last visit, where it stands under it), how it sells, and under More
-- detail where the prices come from.
function ns.VendorRecipeDetails(itemID)
  local e, spellID = Resale(itemID), ns.PatternItems()[itemID]
  local d = { title = string.format("|cffffd100%s|r (%s)", ns.ItemDisplayName(itemID),
    ns.ProfessionText(ns.Recipes[spellID].p)), alerts = {}, figures = {}, sections = {}, lines = {},
    more = L["More detail"] }
  local function Note(fmt, ...) table.insert(d.lines, string.format(fmt, ...)) end
  local function Section(title, rows) if #rows > 0 then table.insert(d.sections, { title = title, rows = rows }) end end
  if e then
    d.figures = { { L["Profit each"], ns.SignedMoney(e.profit) }, { L["Vendor price"], FormatMoney(e.cost) },
      { L["Lowest auction"], FormatMoney(e.today) }, { L["Usual price"], e.usual and FormatMoney(e.usual) or Grey("-") } }
  end
  local vendors, placed, soldOut = {}, false, false
  local limited = ns.VendorSupply(itemID) == "limited"
  for _, v in ipairs(ns.RecipeVendors(itemID)) do
    placed = placed or v.zone ~= nil
    local stock, about = "", { ns.VendorPlace(v) or L["place unknown"] }
    if v.seen then
      stock = v.stock == 0 and Red(L["sold out"]) or v.stock == true and L["no limit"]
        or string.format(L["%d left"], v.stock)
      table.insert(about, string.format(L["visited %s"], date(ns.DAY_FORMAT, v.seen)))
      soldOut = soldOut or v.stock == 0
    elseif v.npc and v.usable ~= false then
      stock = Grey(L["not visited"])
      if limited then table.insert(about, L["vendors have few of it"]) end
    end
    local note = table.concat(about, " · ")
    if v.npc and v.usable == nil then
      note = note .. "\n" .. L["Friendly to neither faction at first: it may want reputation."]
    end
    table.insert(vendors, { v.usable == false and Red(v.name .. L[" (other faction)"]) or v.name, stock, note })
  end
  if not placed and not ns.Uses("vendors") then
    table.insert(d.alerts, Grey(string.format(L["Install %s for where each vendor stands."], integrations.vendors.name)))
  end
  Section(L["Who sells it"], vendors)
  local sell = {}
  local function Row(label, value) table.insert(sell, { label, value }) end
  local pace, deposit, hours = e and ns.Pace(itemID), nil, nil
  if e then
    local listed = ns.Listed(itemID)
    local from = FromNote(itemID)
    Row(L["Auction price"], (e.age == 0 and L["seen today"] or e.age == 1 and L["seen yesterday"]
      or e.age and string.format(L["seen %d days ago"], e.age) or L["date unknown"])
      .. (from and " · " .. from or ""))
    if listed then Row(L["Listed when last seen"], tostring(listed)) end
    if pace then -- as a recipe's details say it
      local tier = ns.PaceTier(pace.days)
      Row(L["Sales pace"], ns.PaceColors[tier] .. string.format(L["~%s a day"], pace.perDay >= 10
        and string.format("%d", pace.perDay) or string.format("%.1f", pace.perDay)) .. "|r · "
        .. string.format(L["%d listed"], pace.listed))
      Row(L["Would sell in"], SellsIn(pace, tier))
    end
    -- (not taken off the profit: it comes back when the auction sells)
    deposit, hours = Deposit(itemID, 1)
    if deposit and deposit > 0 then Row(L["Deposit"], string.format(L["%d h · %s"], hours, FormatMoney(deposit))) end
  end
  local reputation, wants, _, yours = ReputationLine(spellID)
  if reputation then
    Row(L["Reputation"], wants)
    if yours then Row(L["Your standing"], yours) end
  end
  Section(L["Sell"], sell)
  if e then
    Note("%s", L["Profit each is after the cut, at the lower of the lowest auction and the usual price."])
    if e.usualFrom == "sales" then
      Note(L["Usual price: the median of its sales over %d days, by %s."], e.days, ns.ProviderName("sales"))
    elseif e.usual then
      Note(L["Usual price: the middle of its lowest price on each of %d days."], e.days)
    end
    if pace then
      Note(L["At that pace it %s%s."], ns.PaceNames[ns.PaceTier(pace.days)], "")
      for _, line in ipairs(ns.PaceLines(pace)) do Note("%s", line) end
    end
    if deposit and deposit > 0 then Note("%s", L["The deposit is lost if it doesn't sell."]) end
  end
  if soldOut then Note("%s", L["Sold out: most likely; it comes back after a while."]) end
  if e then
    Note("%s", e.usualFrom == "sales" and L["The lowest auction is an asking price, the usual one is from sales: few " ..
      "buyers look for a recipe, so list one at a time."]
      or L["These are asking prices, not sales: few buyers look for one, so list one at a time."])
  end
  Note("%s", L["Click the item with the auction house open to search for it."])
  if pace then Note("%s", Grey(PaceSource.Credit())) end
  -- (the price's giver's credit, once: it may be the sales addon's too)
  local priceCredit = e and select(2, ns.PriceFrom(itemID))
  if priceCredit and not (pace and PaceSource.Credit() == priceCredit) then Note("%s", Grey(priceCredit)) end
  return d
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

-- Where recipe item `itemID` is had, for its tooltip: { price (what a vendor charges in gold, Bartering off; nil when
-- none sells it for gold), limited (vendors have few), vendors (ns.RecipeVendors', with a price only), auction (its
-- auction price, with a price only, and only when the character can buy from a vendor: nil when only the other
-- faction's sell it, or it is known to lack the reputation, as ns.VendorRecipes leaves those out), reputation (the
-- line saying the one it wants), where (ns.PatternWhere's lines in the player's words, less the reputation's and, with
-- vendors, those naming a vendor: they are among the vendors) }; nil for an item that teaches no recipe.
function ns.RecipeSource(itemID)
  local spellID = ns.PatternItems()[itemID]
  if not (spellID and ns.Recipes[spellID]) then return nil end
  local s, wants, lacking = { price = RecipeVendorPrice(itemID), where = {} }, nil, nil
  s.reputation, wants, lacking = ReputationLine(spellID)
  if s.price then
    s.limited = ns.VendorSupply(itemID) == "limited"
    s.vendors = ns.RecipeVendors(itemID)
    local first = s.vendors[1] -- the other faction's only when all are
    if not (lacking or first and first.usable == false) then s.auction = AuctionPrice(itemID) end
  end
  for _, line in ipairs(ns.PatternWhere(spellID) or {}) do
    -- ("Vendor (45 Merchant's Favor)" names a currency, no vendor)
    local namesVendor = line:match("^Vendor") and not line:match("^Vendor %(%d")
    if line ~= wants and not (s.vendors and namesVendor) then table.insert(s.where, WhereText(line)) end
  end
  return s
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
-- vendor or the auction house; then the pattern's item ID (nil: a trainer's). nil when known, or nothing is priced.
local function LearnCost(spellID)
  if ns.IsKnown(spellID) then return nil end
  local r, best, pattern = ns.Recipes[spellID], nil, nil
  local function Consider(cost, itemID)
    if cost and cost > 0 and (not best or cost < best) then best, pattern = cost, itemID end
  end
  for _, source in ipairs(ns.Sources(spellID)) do
    if source == "trainer" then
      local seen = Recorded("trainer", spellID)
      local taught = not (seen and seen.cost) and CraftingTrainer(spellID)
      Consider(seen and seen.cost or taught and taught.cost)
    elseif source == "item" then
      for i = 1, #r.ri, 2 do
        local itemID = r.ri[i]
        Consider(ns.VendorSupply(itemID) and VendorCost(ns.Items[itemID].b) or AuctionPrice(itemID), itemID)
      end
    end
  end
  return best, pattern
end
ns.LearnCost = LearnCost

local SELL_CHANCE = { 0.9, 0.7, 0.4, 0.1 } -- by Stock: fast, steady, slow, barely
-- The region's sale rate from which it is tier 1 (fast), 2 (steady), 3 (slow); under the last, 4 (barely). The rate is
-- the share of postings that sold, averaged over the region's auction houses (the rest expired or were cancelled to
-- repost), so it runs far under a chance. The cuts are an estimate: set on TradeSkillMaster's Forever-EU table of
-- 2026-12-20 against this house's pace of the same items, a figure that counts cancelled listings as sold and so barely
-- tells items apart (about 80% fast or steady at any rate). Not tested in game.
local REGION_RATES = { 0.5, 0.3, 0.1 }

-- Whether an item sells, one voice per kind of evidence, however many addons give it (agreement only counts between
-- kinds), from the market's data alone, never how your own auctions went: "house" (this auction house's pace, ns.Pace with `count` as its `yours`, by Stock: SELL_CHANCE), "region"
-- (the first region-wide sale rate in TiboHub.Sales.Evidence, by tiers: REGION_RATES, then SELL_CHANCE; barely
-- selling when it has no units sold a day; no better than slow when `count` (default 1) takes the barely limit's days,
-- ns.PaceDays()[3], or more at its units a day per auction house, a floor, so never barely from that; those say nothing
-- of this house, nor its count listed, in auctions where the pace's is in units). A list, in that order, of { kind,
-- source (the addon's name), chance (0 to 1 that an auction of it sells), text (the reason, for the player), weak
-- (true: from an addon's bundled data, not to decide alone) }; empty with none. A sales addon switched off in Options (TiboCraftProfitDB.off, by its folder
-- name) gives none.
function ns.SellEvidence(itemID, count)
  local off, entries, voices = TiboCraftProfitDB and TiboCraftProfitDB.off or {}, {}, {}
  for _, entry in ipairs(EvidenceRows(itemID)) do
    if not off[entry.key] then table.insert(entries, entry) end
  end
  local function Seeded(text, entry)
    return entry.seed and string.format(L["%s, from %s's bundled data"], text, entry.name) or text
  end
  local pace = ns.Pace(itemID, count)
  if pace then
    local tier, key = ns.PaceTier(pace.days), PaceSource.key
    local voice = { kind = "house", source = ns.ProviderName("sales"), chance = SELL_CHANCE[tier],
      text = ns.PaceNames[tier] }
    for _, entry in ipairs(entries) do
      if entry.scope == "house" and entry.key == key then
        voice.weak, voice.text = entry.seed or nil, Seeded(voice.text, entry)
        break
      end
    end
    table.insert(voices, voice)
  end
  for _, entry in ipairs(entries) do
    if entry.scope == "region" and entry.rate then
      -- A rate without units sold a day: about none sell there (a provider gives its zeros as nil), so it barely sells.
      local rate = math.max(0, math.min(1, entry.rate))
      local pct, few = math.floor(rate * 100 + 0.5), not entry.perDay
      local tier, slow = 4, false
      if not few then
        for i, least in ipairs(REGION_RATES) do
          if rate >= least then tier = i break end
        end
        -- Your batch at one house's pace: the units a day are a floor, so this only caps the tier at slow.
        local days = entry.perDay > 0 and (count or 1) / entry.perDay or math.huge
        slow = tier < 3 and days >= ns.PaceDays()[3]
        if slow then tier = 3 end
      end
      local perDay = slow and (entry.perDay < 10 and string.format("%.1f", entry.perDay)
        or tostring(math.floor(entry.perDay + 0.5)))
      local text = few and string.format(L["%s: %d%% of auctions sell, but hardly any a day (region)"], entry.name, pct)
        or slow and string.format(L["%s: %s, about %s a day sell per auction house (region)"], entry.name,
          ns.PaceNames[tier], perDay)
        or string.format(L["%s: %s, %d%% of auctions sell (region)"], entry.name, ns.PaceNames[tier], pct)
      table.insert(voices, { kind = "region", source = entry.name, weak = entry.seed or nil,
        chance = SELL_CHANCE[tier], text = Seeded(text, entry) })
      break
    end
  end
  return voices
end

-- The band a chance is in, to tell whether voices agree: 1 sells (60% and over), 2 slow (30% to 60%), 3 doesn't.
local function Band(chance) return chance >= 0.6 and 1 or chance >= 0.3 and 2 or 3 end

-- The voice of another kind than this house's pace (ns.SellEvidence, not weak) that says an item doesn't sell (band
-- 3), which keeps Sell: Safe from counting its auction sale; nil with none. `count` as ns.SellEvidence's.
function ns.SellVeto(itemID, count)
  for _, voice in ipairs(ns.SellEvidence(itemID, count)) do
    if voice.kind ~= "house" and not voice.weak and Band(voice.chance) == 3 then return voice end
  end
end

-- The chance an auction sells from `voices` (ns.SellEvidence), their texts added to `why`: one voice's chance; weak
-- ones alone, the mean of theirs and 60%, said as a guess; two or more that aren't weak, their mean when all are in
-- one band (Band), else the lowest, as money decisions take the cautious reading. Weak ones beside one that isn't are
-- shown, not counted. nil with no voice. Also returns true when the chance is that guess (weak ones alone).
local function StartChance(voices, why)
  local strong, weak = {}, {}
  for _, voice in ipairs(voices) do table.insert(voice.weak and weak or strong, voice) end
  local function Texts(list) for _, voice in ipairs(list) do table.insert(why, voice.text) end end
  if #strong == 0 then
    if #weak == 0 then return nil end
    local sum, texts = 0, {}
    for _, voice in ipairs(weak) do sum, texts[#texts + 1] = sum + voice.chance, voice.text end
    table.insert(why, string.format(L["a guess: %s"], table.concat(texts, "; ")))
    return (sum / #weak + 0.6) / 2, true
  end
  local chance, lowest, agree = 0, 1, true
  for _, voice in ipairs(strong) do
    chance, lowest = chance + voice.chance, math.min(lowest, voice.chance)
    agree = agree and Band(voice.chance) == Band(strong[1].chance)
  end
  if #strong > 1 then
    table.insert(why, agree and string.format(L["%d sources agree"], #strong)
      or L["the sources disagree, so the lowest counts"])
  end
  Texts(strong)
  Texts(weak)
  return agree and chance / #strong or lowest
end

-- The chance `count` of an item sell on the auction house, 0 to 1, for ns.Confidence and the What to do view
-- (Advice.lua): from the evidence that it sells (ns.SellEvidence through StartChance; none: a guess of 60%), lowered
-- for an old or undated price, one `overUsual` times the usual (nil: not counted) and a falling one. Its reasons are added to `why`. Second value: true when it's only a guess.
function ns.SellChance(itemID, count, why, overUsual)
  local chance, guess = StartChance(ns.SellEvidence(itemID, count), why)
  if not chance then
    chance, guess = 0.6, true
    table.insert(why, ns.Uses("pace") and L["no sales data"]
      or string.format(L["a guess, sales data needs %s"], ns.ProviderName("sales")))
  end
  local age = AuctionAge(itemID)
  if age and age > 0 then
    chance = chance * (age == 1 and 0.7 or 0.5)
    table.insert(why, string.format(L["price from %s"], age == 1 and L["yesterday"] or string.format(L["%s days ago"], age)))
  elseif not age then
    -- (a price with no date may be any age: lowered as one two days old or more)
    local giver, undated = Giver(itemID)
    if undated then
      chance = chance * 0.5
      table.insert(why, string.format(L["price from %s, with no date"], giver))
    end
  end
  if overUsual then
    chance = chance * 0.5
    table.insert(why, string.format(L["price %d%% over the usual"], math.floor((overUsual - 1) * 100 + 0.5)))
  end
  local _, ah = ns.UsualPrice(itemID)
  if ah and ah.median7d and ah.median30d and ah.median7d < ah.median30d * 0.85 then
    chance = chance * 0.85
    table.insert(why, string.format(L["price falling (7 days %d%% under 30)"],
      math.floor((1 - ah.median7d / ah.median30d) * 100 + 0.5)))
  end
  return chance, guess
end

-- The Confidence, 0 to 10, of a sale with this `chance` that needs `needed` to break even: how far it is above it.
function ns.ConfidenceScore(chance, needed)
  return chance <= needed and 0 or math.min(10, math.floor(10 * (chance - needed) / (1 - needed) + 0.5))
end

-- How far to trust a batch's profit, 0 to 10, and why. It weighs the chance it sells against the chance it needs to
-- sell to break even. The chance starts from the evidence that it sells (ns.SellEvidence through StartChance, each
-- voice's text a reason; none: a guess of 60%), lowered for a price from a previous day, an inflated price (not with
-- Sell: Safe, which counts the usual price instead) and a falling price. Break-even is the loss if it doesn't sell
-- (vendor price less the deposit and the materials) over that loss plus the profit: 0% when vendoring it pays back the materials. Confidence is how far the
-- chance is above break-even, from 0 (at or under it) to 10 (certain). A vendor sale is 10; no profit is 0. Learning
-- the recipe isn't counted (it pays over many batches) but is given as a reason. Also returns the chance and break-even,
-- and true when the chance is only a guess, there being no sales evidence but weak voices or none (its reason first).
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
  local chance, guess = ns.SellChance(itemID, count, why,
    sellTo ~= "safe" and e.soldTo == "auction" and e.overUsual or nil)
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
  return ns.ConfidenceScore(chance, needed), why, chance, needed, guess
end

-- A pattern on the auction house: its price and when the price addon last saw it, which says whether to look.
local function AuctionWhere(itemID)
  local price, scan = AuctionPrice(itemID), PatternScan()
  if not price then return string.format(L["never seen on the auction house by %s"], ns.ProviderName("prices")) end
  local age = AuctionAge(itemID)
  local seen = age == 0 and L["seen today"] or age == 1 and L["seen yesterday"]
    or age and string.format(L["seen %d days ago"], age)
  local listed = scan and string.format(scan.items[itemID] and L["in the last full scan, %s ago"]
    or L["not in the last full scan, %s ago"], Ago(time() - scan.time))
  local notes, from = {}, FromNote(itemID)
  if from then table.insert(notes, from) end
  if listed then table.insert(notes, listed) end
  if seen and not (scan and scan.items[itemID]) then table.insert(notes, seen) end
  return string.format(L["auction %s"], FormatMoney(price)) .. (#notes > 0 and " (" .. table.concat(notes, "; ") .. ")"
    or "")
end

-- The parts of a recipe's details the player can hide in Options (TiboCraftProfitDB.hideDetails): { key, label, parts }, a
-- section's parts going with it. The name and skill always show.
ns.DetailParts = {
  { "confidence", L["Confidence"] },
  { "cost", L["Cost per craft, now and at your purchase prices"] },
  { "profit", L["Profit"], { { "goldh", L["Gold per hour"] }, { "sells", L["What it sells for"] },
    { "unsold", L["If it doesn't sell"] } } },
  { "sell", L["Sell: the price to list at, how fast it sells, how long to post"], {
    { "suggested", L["Suggested price"] }, { "pace", L["Sales pace: how fast it sells, how long it would take"] },
    { "post", L["How long to post for"] }, { "usual", L["Usual price"] }, { "yours", L["Your last sale and return"] } } },
  { "timing", L["Timing: whether today is a good time to buy, make or sell"] },
  { "materials", L["Materials"], { { "madeFrom", L["What made materials take"] },
    { "paid", L["Your purchase prices against today's"] }, { "notes", L["Notes: auctions seen, what you hold"] } } },
  { "batchSizes", L["Batch sizes: where materials get dearer, the best size"] },
  { "disenchant", L["Disenchant"] },
  { "learn", L["Learn"] },
}
function ns.DetailShown(key) return not (TiboCraftProfitDB and TiboCraftProfitDB.hideDetails and TiboCraftProfitDB.hideDetails[key]) end

-- A verdict's tone (ns.RecipeDetails), as a color code for text; the window paints it with the kit's colors.
ns.VerdictColors = { good = "40c040", care = "ff8000", bad = "ff4040" }

-- One recipe's details, for the window's card (UI.lua's ShowDetail draws this shape) and /tcp <recipe>:
--   title     the name and profession
--   verdict   nil, or { text, score (0-10; nil when what it says is why there's none), reason, tone ("good", "care"
--             or "bad"), when (nil, or whether to make it today or wait, from ns.CraftTiming, only when "good") }: whether to craft it, from ns.Confidence, with its first reasons; "Unknown if it sells" (care,
--             the score kept) for a profit whose chance of selling is only a guess, rather than "Don't craft it"
--   alerts    lines that change the decision, kept under the verdict
--   figures   up to four { label, value }: the batch's profit, what not selling costs, its materials, gold per hour;
--             then the best batch size as one with `wide = true`, which the card lays on a line of its own
--   sections  { { title, rows = { { label, value, note }, ... } }, ... }, one line a row, each section with a row at
--             least; `note` (optional) is muted text under the row, wrapped, for what a value has no room for
--   lines     what explains the rest, under `more` (its title): no figure the rows or figures give
-- The other rows' details have this shape too: ns.FlowDetails (Flow.lua), ns.VendorRecipeDetails and
-- ns.DisenchantDetails (above), an item out of the flow's (UI.lua).
-- `sellTo` as in ns.Evaluate, `crafts` (default 1) the batch size; `warning`: the window's own, why the recipe has no
-- batch. Materials are for the batch.
function ns.RecipeDetails(spellID, sellTo, crafts, warning)
  crafts = crafts or 1
  local e = ns.Evaluate(spellID, sellTo, crafts)
  if ns.planSize then e = ns.AtUsual(e) end -- (What to do: the same money its list counts)
  local r = e.recipe
  local d = { title = string.format("|cffffd100%s|r (%s)", r.n, ns.ProfessionText(r.p)), alerts = {}, figures = {},
    sections = {}, lines = {}, more = L["More detail"] }
  local Shown = ns.DetailShown
  local function On(key, parent) return Shown(key) and (not parent or Shown(parent)) end
  local function Alert(fmt, ...) table.insert(d.alerts, string.format(fmt, ...)) end
  local function Note(fmt, ...) table.insert(d.lines, string.format(fmt, ...)) end
  local function Figure(label, value, wide) table.insert(d.figures, { label, value, wide = wide }) end
  local rows -- the section being filled
  local function Section(title) rows = {} table.insert(d.sections, { title = title, rows = rows }) end
  local function Row(label, value, note) table.insert(rows, { label, value, note }) end
  local function Each(copper) return string.format(L["%s each"], FormatMoney(copper)) end
  local function CraftsText(n) return string.format(n == 1 and L["%d craft"] or L["%d crafts"], n) end
  -- The auction prices shown that another price addon gave (ns.PriceFrom): its name -> item names, in the order met;
  -- and the credit lines their givers ask for. Said under More detail, at the end.
  local others, otherNames, credits, creditSeen = {}, {}, {}, {}
  local function Priced(itemID)
    local from, credit = ns.PriceFrom(itemID)
    local giver, _, bundled = Giver(itemID)
    if from and bundled then from = giver end -- (said as its bundled data)
    if from then
      if not others[from] then others[from] = {} table.insert(otherNames, from) end
      table.insert(others[from], ItemName(itemID))
    end
    if credit and not creditSeen[credit] then creditSeen[credit] = true table.insert(credits, credit) end
  end
  -- How a price now compares with what you paid, e.g. "25% dearer today": the percentage green when cheaper, red when
  -- dearer; nil within MARK_PCT. `resume`: the color after the percentage.
  local MARK_PCT = 5
  local function Pct(now, ref) return now and ref and ref > 0 and math.floor((now - ref) / ref * 100 + 0.5) or nil end
  local function Colored(pct, text, resume)
    if not pct or math.abs(pct) < MARK_PCT then return text end
    return string.format("|cff%s%s|r%s", pct < 0 and "40c040" or "ff4040", text, resume)
  end
  local function MarkText(now, paid, resume)
    local pct = Pct(now, paid)
    if not pct or math.abs(pct) < MARK_PCT then return nil end
    return string.format(pct < 0 and L["%s cheaper today"] or L["%s dearer today"],
      Colored(pct, string.format("%d%%", math.abs(pct)), resume))
  end
  local boughtNow, boughtPaid = 0, 0 -- the materials you've bought, now and at what you paid: Materials you bought
  local Signed = ns.SignedMoney
  local NO_PRICE = Red(L["no price"])

  local color, skill = ns.Color(spellID), ns.SkillLevel(r.p)
  local sources = ns.IsKnown(spellID) and {} or ns.Sources(spellID)
  if warning then Alert("|cffff4040%s|r", warning) end
  if r.x then Alert(L["|cffff4040Data issue: %s|r"], table.concat(r.x, ", ")) end
  if not r.m then Alert("%s", Grey(L["Makes no item (e.g. an enchant); not priced."])) end

  local perHour, batch, costTile
  local paid, bought = 0, {} -- a craft's materials at what you paid (the ledger addon), and those you bought
  if r.m then
    perHour, batch = ns.PerHour(spellID, crafts, e.revenue, e.batch, ns.SellSeconds(e, crafts))
    -- What the batch makes: the same numbers as the recipe's row.
    local revenue, count = e.revenue and e.revenue * crafts, ns.Yield(r) * crafts
    local profit = revenue and batch.cost and revenue - batch.cost
    local seconds = batch.seconds and batch.seconds + ns.SellSeconds(e, crafts)
    local sells = On("sells", "profit")
    -- If it doesn't sell on the auction house: vendor it, and the deposit is lost. For the duration Post for
    -- recommends, so both name one deposit.
    local postPace = ns.Pace(r.m[1], count)
    local postHours = postPace and ns.PostHours(RealmHour(), ns.PaceTier(postPace.days))
    local unsold = On("unsold", "profit") and e.soldTo == "auction" and batch.cost
    local deposit, hours
    if unsold then deposit, hours = Deposit(r.m[1], count, postHours) end

    -- The verdict: the confidence, else what keeps it from being known.
    local confidence, why, chance, needed, guess = ns.Confidence(spellID, e, crafts, sellTo)
    if confidence and Shown("confidence") then
      local reason, said = why[1] or "", 1
      if why[2] and #reason + #why[2] <= 40 then reason, said = reason .. "; " .. why[2], 2 end
      d.verdict = { text = confidence >= 7 and L["Craft it"] or confidence >= 4 and L["With care"] or L["Don't craft it"],
        score = confidence, reason = reason, tone = confidence >= 7 and "good" or confidence >= 4 and "care" or "bad" }
      -- A profit nobody knows sells (a guess, `guess` only past ns.Confidence's profit check) isn't a no.
      if guess and confidence < 4 then d.verdict.text, d.verdict.tone = L["Unknown if it sells"], "care" end
      local timing = d.verdict.tone == "good" and Shown("timing") and ns.CraftTiming(spellID, e, crafts)
      if timing and timing.good then
        d.verdict.when = Green(L["Good day: materials are cheap and it sells dear"])
        Note(L["Good day to make it: its materials cost %d%% less than in the last %d days and it sells for %d%% more. On days " ..
          "like this, making it left more than waiting a few days %d%% of the times."], timing.pct, timing.days, timing.made.pct,
          timing.right)
      elseif timing then
        d.verdict.when = "|cffff8000" .. L["Better wait: its materials are dear"] .. "|r"
        Note(L["Better wait to make it: its materials cost %d%% more than in the last %d days. On days like this, waiting a few " ..
          "days left more %d%% of the times."], timing.pct, timing.days, timing.right)
      end
      if chance or #why > said then
        Note(L["Confidence: %s%s"], chance and string.format(L["about %d%% chance it sells, %s: "],
          math.floor(chance * 100 + 0.5), needed < 0.005 and L["and no loss if it doesn't"]
          or string.format(L["worth the risk above %d%%"], math.floor(needed * 100 + 0.5))) or "", table.concat(why, "; "))
      end
    end
    if not profit and Shown("profit") then
      local because = revenue and L["a material has no price"]
        or (sellTo == "disenchant" or sellTo == "desafe") and L["a material it disenchants into has no price"]
        or sellTo == "vendor" and L["vendors don't buy it"]
        or string.format(L["the crafted item has no price, %s has seen none on sale"], ns.ProviderName("prices"))
      if d.verdict then Alert(L["|cffff4040Profit unknown|r: %s"], because)
      else d.verdict = { text = L["Profit unknown"], reason = because, tone = "bad" } end
    end

    -- The figures: profit, what not selling costs, the materials, gold per hour.
    if Shown("profit") then
      Figure(string.format(crafts == 1 and L["Profit, %d craft"] or L["Profit, %d crafts"], crafts), profit
        and Signed(profit) .. (batch.cost > 0 and string.format("  %d%%", math.floor(profit / batch.cost * 100 + 0.5))
        or "") or NO_PRICE)
    end
    if unsold then Figure(L["If it doesn't sell"], Signed((e.vendorValue or 0) * crafts - (deposit or 0) - batch.cost)) end
    if Shown("profit") then
      costTile = true
      Figure(L["Cost"], batch.cost and FormatMoney(batch.cost) or NO_PRICE)
    end
    if On("goldh", "profit") then
      Figure(L["Gold per hour"], perHour and FormatMoney(perHour) or Grey("-"))
      local cooldown = ns.Cooldown(spellID)
      if cooldown then -- how often is the cooldown alert's
        Note("%s", Grey(L["No gold per hour: its cooldown, not the time to craft it, is what limits it"]))
      elseif seconds then
        Note(L["Gold per hour over %s: crafting the batch and the materials you make for it, %d s to start each " ..
          "recipe%s."], string.format("%dm %02ds", math.floor(seconds / 60), math.floor(seconds % 60)), SwitchSeconds(),
          e.soldTo == "disenchant" and L[", and disenchanting what it makes"] or "")
      else
        Note("%s", Grey(L["Gold per hour unknown: the game gave no cast time"]))
      end
    end

    if sells and e.soldTo == "nothing" then Alert(L["|cffff4040Sells for nothing|r: vendors don't buy it"]) end
    -- The price addon keeps an item's last price after the listings are gone, so an old one may no longer be there.
    local age = sells and e.soldTo == "auction" and AuctionAge(r.m[1])
    if age and age > 0 then
      Alert(L["|cffff4040Price from %s|r: none listed in %s's scans since, so search for it before crafting"],
        age == 1 and L["yesterday"] or string.format(L["%s days ago"], age), ns.ProviderName("prices"))
    end
    if sells and e.belowVendor and e.soldTo == "auction" then
      Alert(L["|cffff4040Vendors pay more than the auction house: vendor it instead|r"])
    end
    -- A cooldown: how often (said here only), and for a shared one whether this recipe is the best use of it among
    -- the ones you know (ns.CooldownBest), in profit a day of cooldown.
    local cooldown = ns.Cooldown(spellID)
    -- (in ns.PlanAll, of the character who casts it)
    local maker = ns.planAll and ns.MakerOf(spellID) or nil
    local ready = cooldown and ns.CooldownStateText(spellID, maker)
    ready = ready and ". " .. ready or ""
    if cooldown and not r.cg then
      Alert(L["|cffff8000Cooldown|r: it can be made once every %s"] .. "%s", ns.CooldownText(cooldown), ready)
    elseif cooldown then
      Alert(L["|cffff8000Cooldown|r: it can be made once every %s, shared with the other recipes of its group"] .. "%s",
        ns.CooldownText(cooldown), ready)
      local best, perDay = ns.CooldownBest(spellID, sellTo)
      local counted = 0
      for _ in pairs(perDay) do counted = counted + 1 end
      local function Day(copper) return Signed(math.floor(copper + 0.5)) end
      if best and best ~= spellID then
        local own = perDay[spellID] or ns.CooldownPerDay(spellID, e.profit)
        Alert(L["%s pays more for the same cooldown: %s a day, against %s"], ns.Recipes[best].n, Day(perDay[best]),
          own and Day(own) or NO_PRICE)
      elseif best and counted > 1 then
        Alert(L["Of the %d recipes you know that share it, this one pays the most: %s a day"], counted,
          Day(perDay[best]))
      end
    end
    -- The cooldowns its materials take, and what's left while they aren't ready.
    for _, id in ipairs(e.cooldowns or {}) do
      Alert(L["|cffff8000Needs a cooldown|r: %s"], ns.CooldownUse(id, ns.planAll and ns.MakerOf(id, maker) or nil))
    end
    local without = e.cooldowns and profit and BuildBatch(spellID, crafts, 0, e.cooldowns).cost
    if without then
      Alert(L["Without that cooldown, the profit is %s"], Signed(profit + batch.cost - without))
    end
    for _, id in ipairs(e.waitingFor or {}) do Alert(L["|cffff8000Needs a cooldown|r: %s"], ns.CooldownUse(id)) end
    local _, ready = Cooldowns.WaitingFor(spellID, crafts)
    if ready and profit then
      Alert(L["Counted without that cooldown until it's ready; then, the profit is %s"],
        Signed(profit + batch.cost - ready))
    end

    -- Selling it: the price to list at, what the batch sells for, how fast it sells and for how long to post (the sales
    -- addon), the usual price, what vendors pay, your own last sale and return (the ledger addon). For every Sell, so
    -- the details read the same; when Sell counts the vendor, the auction house's are for listing it anyway.
    Section(L["Sell"])
    local pace, mine = postPace, ns.YourAuctions(r.m[1])
    local usual, ah, days = ns.UsualPrice(r.m[1])
    local suggest = ns.SuggestedPrice(r.m[1])
    if not On("suggested", "sell") then
    elseif suggest and suggest.vendor then
      Row(L["List at"], Red(L["vendor it"]))
      Note(L["Suggested: vendor it. Listed at %s each, you'd get less than vendors pay."], FormatMoney(suggest.price))
    elseif suggest then
      Row(L["List at"], Green(Each(suggest.price)))
      Row(L["You get"], Each(suggest.price * (1 - AH_CUT)))
      -- Sell counted no auction sale (said under Sells for): the price is for listing it anyway.
      if e.soldTo ~= "auction" then Note(L["Sell counts no auction sale: the price to list at is to list it anyway."]) end
      Note(L["The price to list at: %s%s"], suggest.under
        and string.format(L["1c under the cheapest auction, %s"], FormatMoney(suggest.under))
        or string.format(L["capped at %s"], select(2, ns.SafePriceMode())[3]),
        sellTo == "safe" and e.soldTo == "auction" and L["; Sell: Safe counts it"] or "")
    end
    if sells then
      Row(L["Batch sells for"], e.soldTo == "nothing" and Red(L["none"]) or not revenue and NO_PRICE
        or FormatMoney(revenue) .. " " .. Grey(e.soldTo == "vendor" and L["(vendor)"] or e.soldTo == "disenchant"
        and L["(DE)"] or L["(AH, after the cut)"]))
      if revenue and count ~= 1 then Note(L["Sells for %s each."], FormatMoney(revenue / count)) end
      if e.soldTo == "disenchant" then
        Note(L["Disenchanted, its materials %s"], sellTo == "desafe" and L["as Sell: Safe counts them, under Disenchant"]
          or L["sold on the auction house after the cut"])
      end
    end
    if sells and r.p == "Cooking" and ns.MasterChefRanks() > 0 then
      Note(ns.TryingPerks() and L["Master Chef %d, tried, not read: %.1f made per craft on average"]
        or L["Master Chef %d: %.1f made per craft on average"], ns.MasterChefRanks(), ns.Yield(r))
    end
    local postSaid -- the deposit the Post for row gives, which If it doesn't sell's note then leaves out
    if pace and On("pace", "sell") then
      local tier = ns.PaceTier(pace.days)
      Row(L["Sales pace"], ns.PaceColors[tier] .. string.format(L["~%s a day"], pace.perDay >= 10
        and string.format("%d", pace.perDay) or string.format("%.1f", pace.perDay)) .. "|r · "
        .. string.format(L["%d listed"], pace.listed))
      Row(L["Would sell in"], SellsIn(pace, tier))
      Note(L["At that pace it %s%s."], ns.PaceNames[tier], e.overUsual and L[" at its usual price"] or "")
      for _, line in ipairs(ns.PaceLines(pace)) do Note("%s", line) end
    end
    -- How long to post for, so the deposit pays for hours with buyers. Not when vendors pay more.
    local dayDeposit = pace and On("post", "sell") and Deposit(r.m[1], count, 24)
    if dayDeposit and not (suggest and suggest.vendor) then
      local now = RealmHour()
      if dayDeposit == 0 then
        Row(L["Post for"], L["24 h · no deposit"])
        Note(L["No deposit to lose when posting it: vendors don't buy it."])
      elseif postHours then
        Row(L["Post for"], string.format(L["%d h · deposit %s"], postHours,
          FormatMoney((Deposit(r.m[1], count, postHours)))))
        postSaid = postHours == hours
        local ends = (now + postHours) % 24
        Note(now + postHours >= 24 and L["Posted now, it runs until tomorrow %02d:%02d, through the evening " ..
          "(%02d:00-%02d:00 realm time)."] or L["Posted now, it runs until %02d:%02d, through the evening " ..
          "(%02d:00-%02d:00 realm time)."], math.floor(ends), math.floor(ends % 1 * 60), EVENING,
          (EVENING + EVENING_HOURS) % 24)
        if ns.PaceTier(pace.days) == 1 and postHours == 24 then
          Note(L["Or wait until %02d:00 and post for 2 h: deposit %s."], EVENING, FormatMoney((Deposit(r.m[1], count, 2))))
        end
      else
        Row(L["Post for"], "|cffff8000" .. L["post fewer"] .. "|r")
        Note(L["No duration is likely to sell all of it: post fewer, or vendor it (24 h deposit: %s)."],
          FormatMoney(dayDeposit))
      end
    end
    if usual and On("usual", "sell") then
      Row(L["Usual price"], FormatMoney(usual) .. " " .. Grey(string.format(L["(median, %d days)"], days)))
      if ah.low30d and ah.high30d then
        Row(L["Price, last 30 days"], string.format(L["%s to %s"], FormatMoney(ah.low30d), FormatMoney(ah.high30d)))
      end
      if e.overUsual then
        Alert(L["|cffff4040%s's price %s is %d%% above the usual: it may not sell at that.|r"],
          ns.PriceFrom(r.m[1]) or ns.ProviderName("prices"), FormatMoney(AuctionPrice(r.m[1])),
          math.floor((e.overUsual - 1) * 100 + 0.5))
      elseif e.atUsual and e.soldTo == "auction" then
        Alert(L["Today's price, %s, is %d%% above the usual, so it isn't counted: the profit here is at the usual one, %s."],
          FormatMoney(AuctionPrice(r.m[1])), math.floor((e.atUsual - 1) * 100 + 0.5), FormatMoney(usual))
      end
    end
    -- (not when vendors pay more; nil without an auction price, false with too little to say)
    local timing
    if On("timing", "sell") and not (suggest and suggest.vendor) then timing = ns.Timing(r.m[1]) end
    if timing then
      local far, often = ns.TimingText(timing)
      local said = ({ "|cffff8000" .. L["low now: wait if you can"] .. "|r", L["price as usual"], L["fair time to sell"],
        Green(L["good time to sell"]), Green(L["best time to sell"]) })[timing.step]
      Row(L["Timing"], ns.TimingScale(timing), said .. (far and ": " .. far .. "; " .. often or ""))
      if timing.wait then Row(L["If you can wait, list at"], Each(timing.wait), ns.WaitText()) end
    elseif timing == false then
      Row(L["Timing"], Grey(L["not enough data"]))
      local needs = ns.TimingNeeds
      Note(L["Timing needs the item's price seen today and on %d days before, %d sold a day and a price of %s or more."],
        needs.days, needs.sold, FormatMoney(needs.price))
    end
    -- (disenchanted, what counts is its main material's price; Sell: Safe has its own limit, and What to do too)
    local material = e.soldTo == "disenchant" and sellTo ~= "desafe" and not ns.planSize and ns.SaleItem(e, crafts)
    local normal, price = material and ns.UsualPrice(material), material and AuctionPrice(material)
    if normal and price and price > normal * HighPrice() and On("usual", "sell") then
      Alert(L["|cffff4040%s, which it disenchants into, is at %s, %d%% above the usual, %s: it may not sell at that. A job counts " ..
        "it at the usual one.|r"], ns.ItemName(material), FormatMoney(price), math.floor((price / normal - 1) * 100 + 0.5),
        FormatMoney(normal))
    end
    if sells and e.soldTo ~= "vendor" and e.soldTo ~= "nothing" then
      Row(L["Vendors pay"], e.vendorValue and Each(e.vendorValue / ns.Yield(r)) or L["nothing"])
    elseif sells and e.ahRevenue then
      local more = e.ahRevenue > (e.vendorValue or 0)
      Row(L["Auction, after the cut"], (more and Green or tostring)(Each(e.ahRevenue / ns.Yield(r))))
      if more then Note(L["The auction house pays more than vendors."]) end
    end
    -- Why Sell: Safe didn't count the auction house.
    if sells and sellTo == "safe" and e.soldTo ~= "auction" then
      Note(L["|cffa0a0a0Sell: Safe counts no auction sale: %s|r"], not AuctionPrice(r.m[1]) and L["it has no auction price"]
        or not (postPace and ns.UsualPrice(r.m[1])) and string.format(L["%s has no sales for it"],
          ns.ProviderName("sales"))
        or ns.PaceTier(postPace.days) > 1 and L["it doesn't sell fast"]
        or ns.SellVeto(r.m[1], count) and string.format(L["another source says it doesn't sell, %s"],
          ns.SellVeto(r.m[1], count).text)
        or L["the vendor pays more"])
    end
    if unsold then
      Note(L["If it doesn't sell: %s%s"], e.vendorValue and string.format(L["vendor it for %s"],
        FormatMoney(e.vendorValue * crafts)) or L["it can't be vendored"], postSaid and L[", and lose the deposit"]
        or not deposit and string.format(L[", less the deposit (%d h)"], hours) or deposit > 0
        and string.format(L[", lose the %s deposit (%d h)"], FormatMoney(deposit), hours) or "")
    end
    if On("yours", "sell") and mine and mine.sold then
      Row(L["Your last sale"], string.format(L["%s · %s ago"], Each(mine.sold.price), Ago(time() - mine.sold.time)))
    end
    if On("yours", "sell") and mine and mine.returned then
      local how = mine.returned.how
      Row(L["Your last return"], string.format(L["%s · %s %s ago"], mine.returned.price
        and FormatMoney(mine.returned.price) or L["price unknown"], RETURN_TEXT[how] or how or L["returned"],
        Ago(time() - mine.returned.time)))
    end
    if pace and (On("pace", "sell") or On("post", "sell")) or usual and On("usual", "sell") then
      Note("%s", Grey(PaceSource.Credit()))
    end

    -- What a craft's materials cost at what you paid for them on the auction house (the ledger addon,
    -- ns.YourAuctions): each auction material at your average price, those you never bought at today's.
    local function Leaf(itemID, count, each, source)
      local mine = source == "auction" and ns.YourAuctions(itemID)
      local yours = mine and mine.bought and mine.bought.spent / mine.bought.count
      if yours then table.insert(bought, ItemName(itemID)) end
      if yours and each then boughtNow, boughtPaid = boughtNow + each * count, boughtPaid + yours * count end
      paid = paid and (yours or each) and paid + (yours or each) * count
    end
    local function Walk(node, per)
      for _, child in ipairs(node.children) do
        if child.children then Walk(child, per) else
          Leaf(child.itemID, child.count / per, child.cost and child.cost / child.count,
            select(2, BuyPrice(child.itemID)))
        end
      end
    end
    for _, reagent in ipairs(e.reagents) do
      if reagent.node and reagent.node.children then Walk(reagent.node, crafts)
      else Leaf(reagent.itemID, reagent.count, reagent.price, reagent.craftedBy and "crafted" or reagent.priceSource) end
    end
  end

  -- What it's made from, for the batch, down the chain of materials you make, and what you hold of them.
  local have, held = {}, {} -- [item ID] = how many of the batch's to buy you hold; "Coarse Thread (Tester 3)"
  for _, list in ipairs({ batch and batch.auction or {}, batch and batch.vendor or {} }) do
    for _, m in ipairs(list) do
      local owned, where = ns.Holding(m.itemID)
      if owned > 0 then
        have[m.itemID] = math.min(owned, m.count)
        table.insert(held, string.format("%s (%s)", ItemName(m.itemID), where))
      end
    end
  end
  local notes = On("notes", "materials")
  local SOURCE = { auction = L["auction"], vendor = L["vendor"], crafted = L["crafted"],
    disenchanted = L["disenchanted"], converted = L["converted"] }
  -- An auction material's note: what you paid for it on average (the ledger addon) and, from MARK_PCT, how today's
  -- price compares, "you paid 1s 60c on average: 25% dearer today"; and whether today is a good time to buy it
  -- (ns.Timing). nil when you never bought it and its price is as usual. It compares with `each`, the price the cost
  -- counts, which buys past the lowest auction when that one is short.
  local function Marks(itemID, each)
    local said = {}
    local mine = On("paid", "materials") and ns.YourAuctions(itemID)
    local spent = mine and mine.bought
    if spent then
      local mark = MarkText(each, spent.spent / spent.count, "")
      table.insert(said, string.format(L["you paid %s on average"], FormatMoney(spent.spent / spent.count))
        .. (mark and ": " .. mark or ""))
    end
    local timing = Shown("timing") and ns.Timing(itemID)
    if timing and timing.step ~= 2 then
      local far, often = ns.TimingText(timing)
      local what = timing.step == 1 and Green(L["good time to buy"]) or timing.step == 3 and L["somewhat dear now"]
        or timing.step == 4 and "|cffff8000" .. L["dear now: wait if you can"] .. "|r"
        or Red(L["very dear now: wait if you can"])
      table.insert(said, ns.TimingScale(timing) .. "  " .. what .. ": " .. far .. "; " .. often)
    end
    return said[1] and table.concat(said, "\n") or nil
  end
  local function Paid(itemID)
    if not On("paid", "materials") then return end
    local mine = ns.YourAuctions(itemID)
    local spent = mine and mine.bought
    if spent then
      Note(L["%s: you bought %d in 90 days, the latest at %s each, %s ago"], ItemName(itemID), spent.count,
        FormatMoney(spent.price), Ago(time() - spent.time))
    end
  end
  -- A material's row: "4 Bolt of Woolen Cloth" and "have 3  20s auction", indented under what it makes, `note` (Marks)
  -- under it. What you hold goes with the value, which is never cut (a long name is).
  local function Material(itemID, count, cost, source, depth, note)
    Row(string.format("%s%g %s", string.rep("    ", depth), count, ItemName(itemID)),
      (notes and have[itemID] and Green(string.format(L["have %d"], have[itemID])) .. "  " or "")
      .. (cost and FormatMoney(cost) or NO_PRICE) .. (SOURCE[source] and " " .. Grey(SOURCE[source]) or ""), note)
  end
  -- What a cooldown's one cast didn't make of a material, bought: its row under what that cast takes.
  local REST = L["The rest, bought: its recipe's cooldown lets it be made once."]
  -- What a material priced at its crafting cost is made from (`made` of it made with `spellID`, the `rest` bought),
  -- down the chain, with the same choices and prices as the cost (Units). `groups`: the cooldowns cast when the cost
  -- chose this material's way, which the same choices take again. `visiting` as in ReagentPrice: the materials being
  -- made further up.
  local function MadeFrom(itemID, made, rest, spellID, depth, visiting, groups)
    if not On("madeFrom", "materials") then return end
    local sub, _, key = ns.Recipes[spellID], ns.Cooldown(spellID)
    if key then groups[key] = spellID end
    visiting[itemID] = true
    for i = 1, #sub.r, 2 do
      local subID, subCount = sub.r[i], sub.r[i + 1] * made / ns.Yield(sub)
      local before = Cooldowns.Copy(groups)
      local total, source, craftedBy, price, subMade = Units(subID, subCount, visiting, groups)
      Material(subID, subCount, total, source, depth,
        source == "auction" and not craftedBy and Marks(subID, price) or nil)
      if craftedBy then MadeFrom(subID, subMade, subCount - subMade, craftedBy, depth + 1, visiting, before)
      elseif source == "auction" then Paid(subID) end
    end
    visiting[itemID] = nil
    if rest > 0 then
      local each, source = BuyPrice(itemID)
      Material(itemID, rest, each and each * rest, source, depth, REST)
    end
  end
  -- The same from the batch's tree (Plan's nodes). MadeFrom stays for materials not priced from a batch (recipes
  -- that make no item, or a batch missing a price).
  local function Node(node, depth)
    if not On("madeFrom", "materials") then return end
    for _, child in ipairs(node.children) do
      local each = child.cost and child.cost / child.count
      local source = child.spellID and "crafted" or child.pieces and (child.convert and "converted" or "disenchanted")
        or select(2, BuyPrice(child.itemID))
      Material(child.itemID, child.count, child.cost, source, depth, child.bought and REST
        or source == "auction" and Marks(child.itemID, each) or nil)
      if child.children then Node(child, depth + 1) elseif source == "auction" then Paid(child.itemID) end
    end
  end
  if Shown("materials") then
    local total = batch and batch.cost or e.cost and e.cost * crafts
    Section(string.format(crafts == 1 and L["Materials, %d craft"] or L["Materials, %d crafts"], crafts)
      .. (not costTile and total and ": " .. FormatMoney(total) or ""))
    local groups = Cooldowns.Start(spellID) -- (the cooldowns as Evaluate's Units cast them, reagent by reagent)
    for _, reagent in ipairs(e.reagents) do
      local node = reagent.node
      local count = node and node.count or reagent.count * crafts
      local cost = node and node.cost or reagent.price and reagent.price * count
      local source = reagent.craftedBy and "crafted" or reagent.priceSource
      local auction = source == "auction" and not (node and node.spellID)
      Material(reagent.itemID, count, cost, source, 0, auction and Marks(reagent.itemID, reagent.price) or nil)
      if node and node.children then
        Node(node, 1)
      elseif reagent.craftedBy then
        local before, made = Cooldowns.Copy(groups), (reagent.made or reagent.count) * crafts
        Units(reagent.itemID, reagent.count, {}, groups)
        MadeFrom(reagent.itemID, made, count - made, reagent.craftedBy, 1, {}, before)
      elseif auction then
        Paid(reagent.itemID)
      end
    end
    -- The materials you bought, the batch's of them: today's price against what you paid on average, from MARK_PCT.
    local mark = Shown("paid") and MarkText(boughtNow, boughtPaid, "")
    if mark then
      Row(L["Materials you bought"], mark, string.format(L["at what you paid on average: %s"],
        FormatMoney(boughtPaid * crafts)))
    end
    for _, line in ipairs(ns.ShortLines(batch and batch.short or {})) do Alert("%s", line) end
    -- Which auction materials are priced from all their auctions (Ladder) and which only from the lowest.
    local seen, unseen = {}, {}
    for _, m in ipairs(batch and batch.auction or {}) do
      local rungs = Ladder(m.itemID)
      if rungs then table.insert(seen, rungs.t or 0) else table.insert(unseen, ItemName(m.itemID)) end
    end
    if notes and #seen > 0 then
      Note(L["|cffa0a0a0Auction materials are priced from every auction seen of them, cheapest first (the oldest %s " ..
        "ago).|r"], Ago(time() - math.min(unpack(seen))))
    end
    if notes and #held > 0 then Note(L["The shopping list leaves out what you have: %s."], table.concat(held, ", ")) end
    if notes and #unseen > 0 then
      Note(L["|cffa0a0a0Only the lowest price known for %s: select it in %s's search results, or do a full scan " ..
        "with \"alternate slower scan mode\" on, to price every auction.|r"], table.concat(unseen, ", "),
        ns.ProviderName("auctionhouse"))
    end
  end
  -- A craft's cost, and at your purchase prices for its materials (the ledger addon), at the materials' end.
  if r.m and e.cost and Shown("cost") then
    if not rows or not Shown("materials") then Section(L["Cost"]) end
    -- (with one craft the Cost figure, or the Materials title without it, is a craft's)
    if crafts > 1 or not (costTile or Shown("materials")) then Row(L["Per craft"], FormatMoney(e.cost)) end
    if paid and #bought > 0 then
      local pct = math.floor((paid - e.cost) / e.cost * 100 + 0.5)
      Row(L["At your purchase prices"], FormatMoney(paid * crafts) .. (pct == 0 and "" or "  " .. Colored(-pct,
        string.format(pct < 0 and L["%d%% less"] or L["%d%% more"], math.abs(pct)), "")))
      Note(L["At your purchase prices: %s at your average auction house price over 90 days, the other materials at " ..
        "today's prices."], table.concat(bought, ", "))
    end
  end

  -- Batch sizes (ns.BatchSteps): the best size as a wide figure under the others, then what more crafts cost each as
  -- the cheaper auctions run out (the section goes when that's none). Not in What to do, which picks its own size.
  local steps = r.m and not ns.planSize and ns.BatchSteps(spellID, sellTo, true)
  local why = steps and steps.why
  if Shown("batchSizes") and steps
    and (#steps.steps > 0 or why == "pace" or why == "thin" or why == "gold" or why == "high") then
    Section(L["Batch"])
    -- With no sales data (steps.blind) no size is the best: only how far the materials are worth buying.
    local best = steps.best
    Figure(L["Best size"], not best and (why == "loss" and Red(L["none makes a profit"]) or L["|cffa0a0a0none|r"])
      or steps.blind and string.format(best == 1 and L["worth buying up to %d craft"]
        or L["worth buying up to %d crafts"], best)
      or Green(CraftsText(best)), true)
    if #steps.steps > 0 then
      Note("%s", Grey(L["Batch: what each craft costs as the cheaper auctions run out, and the batch's profit up to " ..
        "there."]))
    end
    if best and steps.blind then
      Note(L["How many will sell isn't known (%s): the best size is only how far the materials are worth buying."],
        string.format(ns.Uses("pace") and L["%s has no sales of it"] or L["sales data needs %s"],
          ns.ProviderName("sales")))
    end
    for i, s in ipairs(steps.steps) do
      if i > 8 then Note(L["And %d more batch sizes."], #steps.steps - 8) break end
      local range = s.from == s.to and tostring(s.to) or (s.from .. "-" .. s.to)
      if s.jump then
        Note(L["From %s: %s goes from %s to %s."], range, ItemName(s.jump.itemID), FormatMoney(s.jump.from),
          FormatMoney(s.jump.to))
      end
      if s.each > s.revenue then -- these crafts lose; past the best, so do all after them: the table stops
        Row(Red(range), Red(string.format(L["%s each, more than it sells for"], FormatMoney(s.each))))
        if not best or s.from > best then break end
      else
        local isBest = best and s.from <= best and best <= s.to
        local past = best and s.from > best -- left out: why is under the table
        local paint = isBest and Green or past and Grey or tostring
        Row(paint(range), paint(string.format(L["%s each · profit %s"], FormatMoney(s.each), FormatMoney(s.profit))))
      end
    end
    local jump, stop = steps.jump, steps.stop
    local function Why(text, ...) Note("|cffa0a0a0" .. text .. "|r", ...) end
    local paceItem = steps.paceItem and " (" .. ItemName(steps.paceItem) .. ")" or ""
    if stop == "jump" then
      Why(L["Stops at %d: the next craft costs %d%% more (%s %s to %s)."], jump.crafts, jump.pct,
        ItemName(jump.itemID), FormatMoney(jump.from), FormatMoney(jump.to))
    elseif stop == "margin" then
      Why(L["Stops at %d: the next craft makes %s, under the %d%% it needs (%d%% of the first craft's %d%%, at least " ..
        "%d%%)."], best, steps.nextMargin and math.floor(steps.nextMargin * 100 + 0.5) .. "%" or L["less"],
        math.floor(steps.need * 100 + 0.5), ns.KeepMarginPct(), math.floor(steps.firstMargin * 100 + 0.5),
        ns.MinMarginPct())
    elseif stop == "gold" then
      Why(L["Stops at %d: what your gold buys (%s)."], best, FormatMoney(ns.Money() or 0))
    elseif stop == "listed" then
      Why(L["Stops at %d: the materials your last scan listed."], best)
    elseif stop == "pace" then
      Why(L["Stops at %d: what sells in %s days%s, at %s's pace."], best, ns.PaceDays()[2], paceItem,
        ns.ProviderName("sales"))
    elseif stop == "cooldown" then
      Why(L["Stops at 1: it has a cooldown."]) -- how long is the cooldown alert's
    elseif stop == "max" then
      Why(L["Stops at %d, the most crafts TiboCraftProfit works out."], best)
    elseif why == "thin" or why == "high" then
      Why(L["No best size: one craft makes %d%%, under the least %d%% set in Settings, Prices."],
        math.floor(steps.firstMargin * 100 + 0.5), ns.MinMarginPct())
    elseif why == "gold" then
      Why(L["Your gold (%s) doesn't pay for one craft."], FormatMoney(ns.Money() or 0))
    elseif why == "pace" and steps.paceItem then
      Why(L["Not one craft's worth of %s sells in %s days (%s's pace)."], ItemName(steps.paceItem),
        ns.PaceDays()[2], ns.ProviderName("sales"))
    elseif why == "pace" then
      Why(L["Not one craft's worth sells in %s days (%s's pace)."], ns.PaceDays()[2], ns.ProviderName("sales"))
    elseif why == "flat" then
      Why(L["Its materials cost the same at any size: only their lowest auction is known (Scan materials " ..
        "prices every auction), or vendors sell them."])
    end
    local counted = steps.counted
    if counted then -- what the table and the notes above count the sale at
      Why(L["One craft's sale counts for %s, not today's %s: a price more than %d%% over the usual may not hold " ..
        "for a batch."], FormatMoney(counted.sale), FormatMoney(counted.today), math.floor((HighPrice() - 1) * 100 + 0.5))
    end
    if why == "pace" or stop == "pace" or counted then Why("%s", PaceSource.Credit()) end
  end

  if e.disenchant and ns.ShowDisenchant() and Shown("disenchant") then
    Section(r.m[2] > 1 and string.format(L["Disenchant, each of %d"], r.m[2]) or L["Disenchant"])
    for _, o in ipairs(e.disenchant) do
      local name = ItemName(o.itemID)
      -- What Sell: Safe counts the material at, in the row's note: the value has no room beside the name.
      local safe
      if o.to == "vendor" and o.safe == 0 then
        safe = ns.SellVeto(o.itemID)
          and L["Sell: Safe counts it at nothing: another source says it doesn't sell, and no vendor buys it."]
          or L["Sell: Safe counts it at nothing: it doesn't sell fast, and no vendor buys it."]
      elseif o.to == "vendor" then
        safe = string.format(ns.SellVeto(o.itemID)
          and L["Sell: Safe counts it at %s, the vendor's price: another source says it doesn't sell."]
          or L["Sell: Safe counts it at %s, the vendor's price: it doesn't sell fast."], FormatMoney(o.safe))
      elseif o.safe and o.price and o.safe < o.price then
        safe = string.format(L["Sell: Safe counts it at %s"], FormatMoney(o.safe))
      end
      Row(string.format("%s%% %sx %s", o.chance, o.min == o.max and o.min or (o.min .. "-" .. o.max), name),
        o.price and Each(o.price) or NO_PRICE, safe)
    end
    Row(L["Value, after the cut"], FormatMoney(e.deValue))
    Row(L["Disenchant profit"], FormatMoney(e.deProfit) .. (e.deProfit and e.profit and e.deProfit > e.profit
      and "  " .. Green(L["better than selling"]) or ""))
    -- Who can: one of your characters with the Enchanting it needs; only the crafter for an item bound on pickup.
    local can, need, who, bop = ns.WhoDisenchants(r.m[1], spellID)
    if need then
      local name = who and who:match("^(%S+)")
      local theirs = who and (ns.AllCharacters()[who].skills or {}).Enchanting or 0
      Row(string.format(L["Needs Enchanting %d"], need), can and Green(string.format(L["%s can"], name))
        or Red(L["nobody yet"]))
      Note(L["Who disenchants it: %s%s"], bop and L["binds on pickup, so whoever crafts it disenchants it"]
        or bop == false and L["binds on equip, so any of your characters can"] or L["binding not known yet"],
        can and "" or ": " .. Red(bop and (name and string.format(L["%s crafts it, with Enchanting %d"], name, theirs)
          or L["none of your characters knows the recipe"])
        or name and string.format(L["your best, %s, has Enchanting %d"], name, theirs)
        or L["none of your characters has Enchanting"]))
    end
  end

  -- The skill colors, at the skill of whoever knows it: always shown.
  Section(L["Skill"])
  local crafter, theirs
  if #sources > 0 then crafter, theirs = ns.KnownByOther(spellID) end
  if crafter then Row(L["Known by"], crafter:match("^(%S+)") or crafter)
  elseif #sources == 0 then Row(L["Known by"], L["this character"]) end
  Row(L["Skill points"], string.format(L["yellow from %s, grey from %s"], r.y or "?", r.g or "?"))
  if crafter then
    local other = ns.Color(spellID, theirs)
    if other and theirs then
      Row(string.format(L["At their skill, %d"], theirs), string.format("|c%s%s|r", ns.ColorCodes[other], ColorText(other)))
    end
  elseif color then
    Row(string.format(L["At your skill, %d"], skill), string.format("|c%s%s|r", ns.ColorCodes[color], ColorText(color)))
  end

  -- Where to learn it only matters if this character doesn't know it yet.
  if #sources > 0 and Shown("learn") then
    Section(L["Learn"])
    for _, source in ipairs(sources) do
      if source == "trainer" then
        local trainer = TrainerSkill(spellID)
        Row(L["Trainer"], not trainer and Grey(L["level unknown"]) or string.format(L["skill %d"], trainer)
          .. (skill and skill < trainer and " " .. Grey(string.format(L["(%d more)"], trainer - skill)) or ""))
        if not trainer then Note(L["Trainer: visit one to record the skill it teaches it at."]) end
        -- What the trainer charges (recorded at a trainer, else the crafting addon's base fee), and how many crafts at
        -- this batch's profit pay it back.
        local seen = Recorded("trainer", spellID)
        local taught = not (seen and seen.cost) and CraftingTrainer(spellID)
        local cost = seen and seen.cost or taught and taught.cost
        if cost and cost > 0 then
          local payback = e.profit and e.profit > 0 and math.ceil(cost / e.profit)
          Row(L["Training"], FormatMoney(cost))
          Row(L["Paid back after"], payback and CraftsText(payback) or L["not at these prices"])
          if taught then Note(L["Training: %s's fee, before discounts."], integrations.crafting.name) end
        end
      elseif source == "trainer_inferred" then
        Note(L["Probably a trainer: learn level unknown (visit a trainer to record it)"])
      elseif source == "unknown" then
        Note(L["Source unknown; the game data looks incomplete, so it may not be obtainable"])
      elseif source == "item" then
        for i = 1, #r.ri, 2 do
          local itemID, supply = r.ri[i], ns.VendorSupply(r.ri[i])
          if supply ~= "unlimited" and supply ~= "limited" then Priced(itemID) end
          Row(ItemName(itemID), string.format(L["skill %d"], r.ri[i + 1]))
          Note("%s: %s", ItemName(itemID), supply == "unlimited"
            and string.format(L["vendor %s"], FormatMoney(VendorCost(ns.Items[itemID].b)))
            or supply == "limited" and string.format(L["vendor (limited) %s"], FormatMoney(VendorCost(ns.Items[itemID].b)))
            or AuctionWhere(itemID))
        end
      end
    end
    local where, from = ns.PatternWhere(spellID)
    if where then
      for _, line in ipairs(where) do Note("%s", WhereText(line)) end
      if from then Note(L["|cffa0a0a0(where from %s)|r"], from) end
    end
  end

  -- Whose auction prices these are, when not all the price addon's the texts name, and the givers' credit lines.
  if r.m and e.soldTo == "auction" then Priced(r.m[1]) end
  for _, reagent in ipairs(e.reagents or {}) do
    if reagent.priceSource == "auction" and not reagent.craftedBy then Priced(reagent.itemID) end
  end
  for _, from in ipairs(otherNames) do
    Note(L["|cffa0a0a0Auction prices from %s, which %s has none for: %s.|r"], from, ns.ProviderName("prices"),
      table.concat(others[from], ", "))
  end
  local said = {} -- (a credit line once: the sales addon's may be the same)
  for _, line in ipairs(d.lines) do said[line] = true end
  for _, credit in ipairs(credits) do
    if not said[Grey(credit)] then Note("%s", Grey(credit)) end
  end

  for i = #d.sections, 1, -1 do
    if #d.sections[i].rows == 0 then table.remove(d.sections, i) end
  end
  return d
end

-- Details in the shape ns.RecipeDetails gives, as lines of text, in the card's order: the title, the verdict, the
-- alerts, the figures and each section's rows as "label: value" (a row's note indented under it), then the lines under
-- their title.
function ns.DetailLines(d)
  local lines = { d.title }
  local v = d.verdict
  if v then
    table.insert(lines, string.format("|cff%s%s%s|r%s", ns.VerdictColors[v.tone], v.text,
      v.score and string.format("  %d/10", v.score) or "", (v.reason or "") ~= "" and ": " .. v.reason or ""))
    if v.when then table.insert(lines, v.when) end
  end
  for _, line in ipairs(d.alerts or {}) do table.insert(lines, line) end
  for _, figure in ipairs(d.figures or {}) do table.insert(lines, figure[1] .. ": " .. figure[2]) end
  for _, section in ipairs(d.sections or {}) do
    table.insert(lines, " ")
    table.insert(lines, "|cffffd100" .. section.title .. "|r")
    for _, row in ipairs(section.rows) do
      table.insert(lines, row[2] == "" and row[1] or row[1] .. ": " .. row[2])
      if row[3] then table.insert(lines, "    " .. row[3]:gsub("\n", "\n    ")) end
    end
  end
  if #(d.lines or {}) > 0 then
    if d.more then
      table.insert(lines, " ")
      table.insert(lines, "|cffffd100" .. d.more .. "|r")
    end
    for _, line in ipairs(d.lines) do table.insert(lines, line) end
  end
  return lines
end

-- A recipe's details as lines of text, for chat (/tcp <recipe>).
function ns.BreakdownLines(spellID, sellTo, crafts) return ns.DetailLines(ns.RecipeDetails(spellID, sellTo, crafts)) end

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

-- Alternatives read through another addon (TiboHub's features): { name, check, game
-- function, ... }, check() -> true, or false and what's missing; name may be a function, read when /tcp debug runs.
local STATES = { old = "too old a version", disabled = "installed, not loaded", absent = "not installed" }
local function Via(name, check, ...) return { name, check = check, ... } end
local function Serves(feature) -- TiboHub has `feature` when asked
  return function()
    local has, why = Data.Has(feature)
    return has, STATES[why] or why
  end
end
local function MarketHas(capability) return function() return Market.Has(capability) end end
-- The name of the addon `surface` reads from when asked (ns.ProviderName), then `suffix`.
local function Named(surface, suffix)
  return function() return ns.ProviderName(surface) .. (suffix or "") end
end
local function PriceDatabase() return Prices.ItemIds() ~= nil, "its price database can't be read" end

-- /tcp debug: which game API each feature uses on this client. Each feature lists alternatives
-- in the order the code tries them, as { name, function, ... } (or Via's); the first whose functions all
-- exist is in use. Keep in step with the code when adding or changing an API call.
local API_FEATURES = {
  { "Prices", Via(Named("prices"), Serves("prices")), optional = true },
  { "Price updates", Via(Named("prices"), Serves("prices")), optional = true },
  { "Skill levels", { "C_SkillInfo", "C_SkillInfo.GetNumSkillLines", "C_SkillInfo.GetSkillLineInfo" },
    { "skill list", "GetNumSkillLines", "GetSkillLineInfo" },
    { "professions", "GetProfessions", "GetProfessionInfo" } },
  { "Known recipes", { "C_TradeSkillUI", "C_TradeSkillUI.GetAllRecipeIDs", "C_TradeSkillUI.GetRecipeInfo" },
    { "Classic trade skills", "GetTradeSkillLine", "GetNumTradeSkills", "GetTradeSkillInfo" } },
  { "Character level", { "level", "UnitLevel" } },
  { "Specializations", { "player spells", "IsPlayerSpell" }, optional = true },
  { "Known recipes (craft window)", { "Classic crafts", "GetCraftDisplaySkillLine", "GetNumCrafts", "GetCraftInfo" },
    optional = true },
  { "Open recipe", { "C_TradeSkillUI", "C_TradeSkillUI.OpenRecipe" },
    { "select in open Classic window", "GetTradeSkillLine", "GetNumTradeSkills", "GetTradeSkillInfo" } },
  { "Trainer recording", { "trainer services", "GetNumTrainerServices", "GetTrainerServiceInfo",
    "GetTrainerServiceSkillReq" } },
  { "Trainer filters", { "trainer filters", "GetTrainerServiceTypeFilter", "SetTrainerServiceTypeFilter" },
    optional = true },
  { "Materials you hold", { "C_Item", "C_Item.GetItemCount" }, { "global", "GetItemCount" }, optional = true },
  { "Materials you hold, every character", Via(Named("inventory"), Serves("inventory.Count")), optional = true,
    integration = "inventory" },
  { "Client language", { "GetLocale", "GetLocale" }, optional = true },
  { "Merchant recording", { "C_MerchantFrame", "C_MerchantFrame.GetItemInfo", "GetMerchantNumItems", "GetMerchantItemID" },
    { "Classic merchant", "GetMerchantItemInfo", "GetMerchantNumItems", "GetMerchantItemID" } },
  { "Merchant filter", { "merchant filter", "GetMerchantFilter", "SetMerchantFilter" }, optional = true },
  { "Disenchant (items not in data)", { "C_Item", "C_Item.GetItemInfo" }, { "GetItemInfo", "GetItemInfo" } },
  { "Legacy perks (Master Chef, Bartering)", { "C_Traits", "C_Traits.GetConfigIDByTreeID", "C_Traits.GetNodeInfo" },
    optional = true },
  { "Disenchant recording", { "loot source", "GetLootSourceInfo", "C_Item.GetItemIDByGUID", "GetNumLootItems",
    "GetLootSlotLink", "GetLootSlotInfo" },
    { "bag click", "C_Container.UseContainerItem", "C_Container.GetContainerItemID", "SpellIsTargeting",
      "GetNumLootItems", "GetLootSlotLink", "GetLootSlotInfo" },
    { "bag click (old API)", "UseContainerItem", "GetContainerItemID", "SpellIsTargeting", "GetNumLootItems",
      "GetLootSlotLink", "GetLootSlotInfo" } },
  { "What is in your bags (What to do)", { "C_Container", "C_Container.GetContainerNumSlots",
    "C_Container.GetContainerItemInfo" }, optional = true },
  { "What each zone gives (What to do)", { "loot sources", "GetLootSourceInfo", "GetRealZoneText", "GetNumLootItems",
    "GetLootSlotLink", "GetLootSlotInfo" }, optional = true },
  { "Craft and disenchant casts", { "the player's only", check = function()
      return UIParent and UIParent.RegisterUnitEvent ~= nil, "no frame:RegisterUnitEvent" end },
    { "every unit's" } },
  { "Disenchant deals (item list)", Via(Named("prices", " price database"), PriceDatabase),
    Via("TiboCraftProfit's item data", Serves("prices")) },
  { "Disenchant deals (load items)", { "C_Item", "C_Item.RequestLoadItemDataByID" }, optional = true },
  { "Disenchant (skip non-gear)", { "C_Item", "C_Item.GetItemInfoInstant" }, { "GetItemInfoInstant", "GetItemInfoInstant" },
    optional = true },
  { "Disenchant deals (AH search)", Via(Named("auctionhouse"), MarketHas("search")), optional = true },
  { "Pattern last seen", Via(Named("prices"), Serves("prices")), optional = true },
  { "Stock column", Via(Named("sales"), Serves("sales.Row")), optional = true, integration = "pace" },
  { "Posting duration (realm time)", { "GetGameTime", "GetGameTime" }, optional = true },
  { "Best batch: your gold", { "GetMoney", "GetMoney" }, optional = true },
  { "What waits in the mail", { "mailbox", "GetInboxNumItems", "GetInboxHeaderInfo", "GetInboxItem" }, optional = true },
  { "What you buy, before its mail", { "purchases", "C_AuctionHouse.ConfirmCommoditiesPurchase", "C_AuctionHouse.PlaceBid",
    "C_AuctionHouse.GetAuctionInfoByID" }, optional = true },
  { "How long your auctions last", { "C_AuctionHouse.PostItem", "C_AuctionHouse.PostCommodity", "C_Item.GetItemID" }, optional = true },
  { "Your auctions, sold or not", { "Auctions tab", "C_AuctionHouse.GetNumOwnedAuctions",
    "C_AuctionHouse.GetOwnedAuctionInfo" }, optional = true },
  { "Your last sale and return", Via(Named("ledger", " logs"), Serves("ledger.Log")), optional = true,
    integration = "ledger" },
  { "Flow view: purchases and sales", Via(Named("ledger", " logs"), Serves("ledger.Log")), optional = true,
    integration = "ledger" },
  { "Flow view: sales by the client's item names", { "C_Item", "C_Item.GetItemInfo" }, { "GetItemInfo", "GetItemInfo" },
    optional = true },
  { "Trainer levels and fees", Via(Named("crafting"), Serves("crafting.RecipeRequirement")),
    optional = true, integration = "crafting" },
  { "Where patterns come from", Via(Named("crafting"), Serves("crafting.RecipeSources")),
    optional = true, integration = "crafting" },
  { "Resell view: their vendors", Via(Named("vendors"), Serves("vendors.Sellers")), optional = true,
    integration = "vendors" },
  { "Resell view: zone names", { "C_Map", "C_Map.GetAreaInfo" }, optional = true },
  { "Resell view: mark on the map", { "C_Map", "C_Map.SetUserWaypoint", "C_Map.CanSetUserWaypointOnMap",
    "C_Map.GetMapChildrenInfo", "UiMapPoint.CreateFromCoordinates" }, optional = true },
  { "Resell view: trips and routes", Via(Named("travel"), Serves("travel.Seconds")), optional = true,
    integration = "travel" },
  { "Resell view: marks in the vendor's window", { "MerchantFrame", "MerchantFrame_UpdateMerchantInfo",
    "MerchantFrame_UpdateBuybackInfo", "MerchantItem1ItemButton", "GetMerchantItemID" }, optional = true },
  { "Resell view: alert", { "RaidNotice_AddMessage", "RaidNotice_AddMessage", "PlaySound" }, optional = true },
  { "Resell view: vendors' stock by visit", { "UnitGUID", "UnitGUID" }, optional = true },
  { "Resell view: usual price", Via(Named("prices", " price database"), PriceDatabase), optional = true },
  { "Resell view: your reputation", { "C_Reputation", "C_Reputation.GetNumFactions",
    "C_Reputation.GetFactionDataByIndex" }, { "reputation list", "GetNumFactions", "GetFactionInfo" }, optional = true },
  { "Leveling path (/tcp path)", Via(Named("crafting"), Serves("crafting.Professions")),
    optional = true, integration = "crafting" },
  { "Patterns in quick scans", Via(Named("auctionhouse", " scan event"), MarketHas("quickScan")), optional = true },
  { "Vendor prices from the game", { "C_Item", "C_Item.IsItemDataCachedByID", "C_Item.GetItemInfo" },
    { "GetItemInfo", "C_Item.IsItemDataCachedByID", "GetItemInfo" }, optional = true },
  { "Whether a cooldown is ready", { "C_TradeSkillUI", "C_TradeSkillUI.GetRecipeCooldown" }, optional = true },
  { "Recipe materials from the game", { "C_TradeSkillUI", "C_TradeSkillUI.GetRecipeSchematic" }, optional = true },
  { "List icons", { "C_Item", "C_Item.GetItemIconByID" }, { "GetItemIcon", "GetItemIcon" }, optional = true },
  { "Counting what's listed after a full scan", Via(Named("auctionhouse"), MarketHas("startQuickScan")), optional = true },
  { "Shopping lists", Via(Named("auctionhouse"), MarketHas("shoppingList")), optional = true },
  { "Shopping lists as text", Via(Named("lists"), Serves("lists.Line")), optional = true },
  { "Deleting shopping lists", Via(Named("auctionhouse"), MarketHas("deleteLists")), optional = true },
  { "Create All time", { "Professions window", "C_TradeSkillUI.GetCraftableCount", "EventRegistry.RegisterCallback" },
    optional = true },
  { "Link in the game's options", { "Settings", "Settings.RegisterCanvasLayoutCategory", "Settings.RegisterAddOnCategory" },
    { "Interface options", "InterfaceOptions_AddCategory" }, optional = true },
  { "Cast times (gold per hour)", { "C_Spell", "C_Spell.GetSpellInfo" }, { "GetSpellInfo", "GetSpellInfo" },
    optional = true },
  { "Listed quantities", Via(Named("prices", " price database"), PriceDatabase), optional = true },
  { "Market depth (full scans)", Via(Named("auctionhouse", " scan event"), MarketHas("fullScan")), optional = true },
  { "Market depth (item searches)", { "C_AuctionHouse", "C_AuctionHouse.GetNumCommoditySearchResults",
    "C_AuctionHouse.GetCommoditySearchResultInfo", "C_AuctionHouse.HasFullCommoditySearchResults" }, optional = true },
  { "Material scan", Via(Named("auctionhouse", " search queue"), MarketHas("searchItem"), "C_AuctionHouse.MakeItemKey"),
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
  add("Legacy perks read: Master Chef %d of %d, Bartering %d of %d", ReadRanks("masterChef"), ns.MASTER_CHEF_RANKS,
    ReadRanks("bartering"), ns.BARTERING_RANKS)
  if ns.TryingPerks() then
    add("Legacy perks tried instead: Master Chef %d, Bartering %d", ns.MasterChefRanks(), ns.BarteringRanks())
  end
  for _, feature in ipairs(API_FEATURES) do
    local using, missing = nil, {}
    for a = 2, #feature do
      local alternative = feature[a]
      local name = type(alternative[1]) == "function" and alternative[1]() or alternative[1]
      local absent = {}
      for i = 2, #alternative do
        if not Exists(alternative[i]) then table.insert(absent, alternative[i]) end
      end
      local why = #absent > 0 and { "no " .. table.concat(absent, ", ") } or {}
      if alternative.check then
        local ok, lacking = alternative.check()
        if not ok then table.insert(why, lacking or "not there") end
      end
      if #why == 0 then using = name break end
      table.insert(missing, name .. " (" .. table.concat(why, "; ") .. ")")
    end
    if using then
      add("  %s: %s%s", feature[1], using, feature.integration and ns.SwitchedOff(feature.integration)
        and " (switched off in Settings)" or "")
    else
      add("  %s: %s%s", feature[1], feature.optional and "not available, " or "MISSING, ", table.concat(missing, "; "))
    end
  end
  for _, source in ipairs(ns.SalesSources()) do -- the other sales addons' say on whether an item sells
    add("  Whether it sells: %s%s", source.installed() and source.name or string.format("not available, %s (%s)",
      source.name, STATES[source.state()] or "?"),
      source.off() and " (switched off in Settings)" or "")
  end
  for _, line in ipairs(market and market.heard or {}) do add("  Auction house, %s", line) end
  for _, line in ipairs(ns.CooldownDebug()) do add("  Cooldown: %s", line) end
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
  if ns.lastVendor then add("  Last vendor opened: %s", ns.lastVendor) end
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
    print(string.format(L["/tcp path - level Enchanting and your other profession together, from %s's routes"],
      ns.ProviderName("crafting")))
    print(L["/tcp tooltip - show or hide craft costs, disenchant values and where recipes are had in item tooltips"])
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
