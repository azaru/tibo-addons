-- Development tool, not part of the addon: a stand-in for the game and for the addons TiboCraftProfit reads, with small
-- made-up data that is the same on every run, for tools/golden.lua and tools/ui_smoke.lua (run those from TiboCraftProfit/).
-- The widget mock is TiboRoleBind's (TiboRoleBind/tools/preview.lua, the part before its game API).
-- License: GPL-3.0-or-later.
local S = {}
local NOW = 1764000000 -- the fixed "now": time(), date() and the data's ages are from it
S.NOW = NOW

local function Read(path)
  local file = assert(io.open(path))
  local text = file:read("*a")
  file:close()
  return text
end

-- The widget mock: Widget(kind, parent, layer) and the list of every widget made.
local preview = Read("../TiboRoleBind/tools/preview.lua")
local cut = assert(preview:find("\n-- Stand-in for the game API", 1, true), "mock marker not found")
local Base, all = assert(loadstring(preview:sub(1, cut) .. "\nreturn Widget, all", "=mock"))()
S.all = all
-- S.extras: methods that take the mock's place (ui_smoke.lua adds its own), on every widget, textures and font
-- strings included; only for a name the mock answers, so a method the game lacks stays nil.
local Widget
S.extras = {
  CreateTexture = function(s, _, layer) return Widget("Texture", s, layer) end,
  CreateFontString = function(s, _, layer, font)
    local f = Widget("FontString", s, layer)
    f._font = font
    return f
  end,
}
function Widget(kind, parent, layer)
  local w = Base(kind, parent, layer)
  local mock = getmetatable(w).__index
  return setmetatable(w, { __index = function(t, k)
    local answer = mock(t, k)
    if answer ~= nil and S.extras[k] then return S.extras[k] end
    return answer
  end })
end
S.Widget = Widget

-- Frames remember the events they register, so an event goes only to them.
UIParent = Widget("Frame")
UIParent._w, UIParent._h = 1366, 768
local function Events(w)
  w._events = {}
  w.RegisterEvent = function(self, event) self._events[event] = true end
  w.UnregisterEvent = function(self, event) self._events[event] = nil end
  return w
end
function CreateFrame(kind, name, parent, template)
  local w = Events(Widget(kind, parent or UIParent))
  w._name, w._frame, w._template = name, true, template
  if name then _G[name] = w end
  if S.OnCreate then S.OnCreate(w) end
  return w
end
S.Events = Events

-- Events reach the frames that registered them, oldest frame first, as in the game.
function S.Fire(event, ...)
  local frames = {}
  for _, w in ipairs(all) do
    if w._events and w._events[event] and w._scripts.OnEvent then frames[#frames + 1] = w end
  end
  for _, w in ipairs(frames) do w._scripts.OnEvent(w, event, ...) end
end

-- Timers wait in a queue, run in order of when they're due (then of when they were set) by S.Drain.
local timers, clock, serial = {}, 0, 0
C_Timer = { After = function(delay, fn)
  serial = serial + 1
  table.insert(timers, { at = clock + (delay or 0), n = serial, fn = fn })
end }
function S.Drain(limit)
  for _ = 1, limit or 100000 do
    if #timers == 0 then return end
    table.sort(timers, function(a, b) if a.at ~= b.at then return a.at < b.at end return a.n < b.n end)
    local t = table.remove(timers, 1)
    clock = t.at
    t.fn()
  end
  error("timers never stopped")
end

-- What the addon prints, kept for the output.
S.printed = {}
print = function(...)
  local parts = {}
  for i = 1, select("#", ...) do parts[i] = tostring((select(i, ...))) end
  table.insert(S.printed, table.concat(parts, " "))
end

-- The game: Lua extras --------------------------------------------------------------------------------------------
time = function(t) return t and os.time(t) or NOW end
date = function(format, t)
  format = format or "%c"
  if format:sub(1, 1) ~= "!" then format = "!" .. format end -- UTC, whatever the machine's zone
  return os.date(format, t or NOW)
end
strtrim = function(s) return (s:gsub("^%s+", ""):gsub("%s+$", "")) end
wipe = function(t) for k in pairs(t) do t[k] = nil end return t end
tinsert = table.insert
hooksecurefunc = function() end
GetTime = function() return 1000 end
GetGameTime = function() return 18, 30 end
GetLocale = function() return "enUS" end
GetBuildInfo = function() return "1.60.1", "70959", "Jan 1 2026", 16001 end
GetAddOnMetadata = function() return "@project-version@" end
C_AddOns = { GetAddOnMetadata = GetAddOnMetadata }
GetRealmName = function() return "Testrealm" end
UnitFactionGroup = function() return "Alliance" end
UnitName = function() return "Tester" end
GetUnitName = UnitName
UnitClass = function() return "Mage", "MAGE" end
UnitLevel = function() return 40 end
GetMoney = function() return 50000000 end
GetInventoryItemLink = function() return nil end
InCombatLockdown = function() return false end
IsShiftKeyDown = function() return false end
SlashCmdList = {}
StaticPopupDialogs = {}
S.popups = {}
StaticPopup_Show = function(name, ...) table.insert(S.popups, name) end
UISpecialFrames = {}
GameTooltip = Widget("GameTooltip", UIParent)
YES, NO = "Yes", "No"
RAID_CLASS_COLORS = {}
for loc, name in pairs({ INVTYPE_HEAD = "Head", INVTYPE_CHEST = "Chest", INVTYPE_HAND = "Hands", INVTYPE_FEET = "Feet",
  INVTYPE_FINGER = "Finger", INVTYPE_TRINKET = "Trinket", INVTYPE_2HWEAPON = "Two-Hand", INVTYPE_WEAPON = "One-Hand",
  INVTYPE_SHIELD = "Off Hand", INVTYPE_LEGS = "Legs", INVTYPE_WEAPONMAINHAND = "Main Hand",
  INVTYPE_WEAPONOFFHAND = "Off Hand", INVTYPE_HOLDABLE = "Held In Off-hand" }) do
  _G[loc] = name
end

-- Professions: two primary ones and Cooking, { English name, isHeader, rank, Spanish name, skill line ID, German
-- name }; named in the client's language (GetLocale, read at each call: ui_smoke.lua sets it after loading this file).
-- S.SkillInfo(): a C_SkillInfo listing them in German, which TiboCraftProfit has no names for: only their skill line
-- IDs tell them.
local SKILLS = { { "Professions", true, nil, "Profesiones", nil, "Berufe" },
  { "Tailoring", false, 125, "Costura", 197, "Schneiderei" }, { "Enchanting", false, 110, "Encantamiento", 333,
  "Verzauberkunst" }, { "Secondary Skills", true, nil, "Habilidades secundarias", nil, "Sekundäre Fertigkeiten" },
  { "Cooking", false, 80, "Cocina", 185, "Kochkunst" } }
GetNumSkillLines = function() return #SKILLS end
GetSkillLineInfo = function(i)
  local s = SKILLS[i]
  return GetLocale():match("^es") and s[4] or s[1], s[2], true, s[3]
end
function S.SkillInfo()
  return { GetNumSkillLines = function() return #SKILLS end, GetSkillLineInfo = function(i)
    local s = SKILLS[i]
    return { name = s[6], isHeader = s[2], isCollapsed = false, rank = s[3], skillID = s[5] }
  end }
end

-- S.Trainer(): a Tailoring trainer's functions by global name, named in the client's language (a Spanish service name
-- is none of the data's, so only its item tells the recipe): a header, then two of the data's Tailoring recipes that
-- make different items, the first at skill 50 and the second with no skill (its profession told by the first's).
-- Returns them and the two recipes' spell IDs.
function S.Trainer()
  local ids = {}
  for spellID, recipe in pairs(S.ns.Recipes) do
    if recipe.p == "Tailoring" and recipe.m then ids[#ids + 1] = spellID end
  end
  table.sort(ids)
  local first, second = ids[1]
  for _, id in ipairs(ids) do
    if S.ns.Recipes[id].m[1] ~= S.ns.Recipes[first].m[1] then second = id break end
  end
  local function Es() return GetLocale():match("^es") end
  local services = { { header = true }, { id = first, skill = 50 }, { id = second } }
  return {
    GetNumTrainerServices = function() return #services end,
    GetTrainerServiceInfo = function(i)
      local s = services[i]
      if s.header then return Es() and "Costura" or "Tailoring", nil, "header" end
      return Es() and "Receta " .. i or S.ns.Recipes[s.id].n, nil, "available"
    end,
    GetTrainerServiceSkillReq = function(i)
      local s = services[i]
      if s.skill then return Es() and "Costura" or "Tailoring", s.skill, true end
    end,
    GetTrainerServiceItemLink = function(i)
      local s = services[i]
      return s.id and "|cffffffff|Hitem:" .. S.ns.Recipes[s.id].m[1] .. "::::::::|h[x]|h|r" or nil
    end,
  }, first, second
end

-- Items: what the data says, with made-up item levels, binding and slots. Gear is what the data disenchants.
local function Data() return S.ns end
local gear
local function Gear()
  if not gear then
    gear = {}
    for _, de in pairs(Data().Disenchant) do
      for _, itemID in ipairs(de.i) do gear[itemID] = true end
    end
  end
  return gear
end
local SLOTS = { "INVTYPE_HEAD", "INVTYPE_CHEST", "INVTYPE_HAND", "INVTYPE_FEET", "INVTYPE_FINGER", "INVTYPE_TRINKET",
  "INVTYPE_2HWEAPON", "INVTYPE_WEAPON", "INVTYPE_SHIELD", "INVTYPE_LEGS" }
local function ItemID(item)
  return type(item) == "number" and item or tonumber(tostring(item):match("item:(%d+)"))
end
local function Instant(item)
  local itemID = ItemID(item)
  if not itemID then return nil end
  local isGear = Gear()[itemID]
  return itemID, isGear and "Armor" or "Trade Goods", "", isGear and SLOTS[itemID % #SLOTS + 1] or "",
    "Interface\\Icons\\INV_Misc_QuestionMark", isGear and (itemID % 3 == 0 and 2 or 4) or 7, 0
end
local function Info(item)
  local itemID = ItemID(item)
  local data = itemID and Data().Items[itemID]
  if not data then return nil end
  local _, _, _, equipLoc, icon, class = Instant(itemID)
  -- The link keeps an item string's bonus IDs (a random suffix), as the game's does.
  local itemString = type(item) == "string" and item:match("item:[%d:]+") or string.format("item:%d::::::::::::", itemID)
  local link = string.format("|cffffffff|H%s|h[%s]|h|r", itemString, data.n)
  return S.localNames[itemID] or data.n, link, data.q, 20 + itemID % 30, 1, "", "", 20, equipLoc, icon, data.v, class,
    0, itemID % 4 == 0 and 1 or 2
end
-- S.localNames[itemID]: the name GetItemInfo gives instead of the data's, as a client in another language would.
S.localNames = {}
GetItemInfo, GetItemInfoInstant = Info, Instant
C_Item = {
  GetItemInfo = Info, GetItemInfoInstant = Instant,
  IsItemDataCachedByID = function() return false end, -- vendor prices from the data
  GetItemIconByID = function(itemID) return 1000 + itemID % 100 end,
  RequestLoadItemDataByID = function() end,
  GetItemCount = function(itemID, bank) return itemID % 5 == 0 and (bank and 5 or 3) or 0 end,
}
C_Spell = { GetSpellInfo = function(spellID)
  return { name = "Spell " .. spellID, castTime = 1000 + spellID % 4 * 500 }
end }

-- Auctionator ---------------------------------------------------------------------------------------------------
-- A price for most items, from the vendor's: none for one in 17; half the gear goes cheap, so some is worth
-- disenchanting, and half dear.
local function Price(itemID)
  if itemID % 17 == 0 then return nil end
  local item = Data().Items[itemID]
  local base = item and item.b and item.b > 0 and item.b or (1000 + itemID % 997)
  local factor = (itemID % 5 + 3) / 4
  if Gear()[itemID] then factor = itemID % 2 == 0 and (itemID % 4 + 1) / 10 or (itemID % 5 + 6) / 2 end
  return math.max(1, math.floor(base * factor))
end
local function Age(itemID) return itemID % 3 == 1 and 2 or 0 end -- days since seen
S.Price = Price
S.bus = {}
S.lists = {}
local db = {} -- Auctionator's price database, filled by S.Setup
Auctionator = {
  API = { v1 = {
    GetAuctionPriceByItemID = function(_, itemID) return Price(itemID) end,
    GetAuctionAgeByItemID = function(_, itemID) return Price(itemID) and Age(itemID) or nil end,
    RegisterForDBUpdate = function(_, fn) S.dbUpdate = fn end,
    CreateShoppingList = function(_, name, terms) S.lists[name] = terms end,
    ConvertToSearchString = function(_, term) return term.searchString .. ";" .. tostring(term.quantity or "") end,
    MultiSearch = function() end,
    MultiSearchExact = function() end,
  } },
  Config = { Options = { AUCTION_DURATION = "duration" }, Get = function() return 24 end },
  SavedState = { TimeOfLastGetAllScan = NOW - 86400 },
  -- As Auctionator's (Source/Database/Mixin.lua): an entry's lowest price is `m`, its age the days since the last
  -- day in `h` (today is day 300).
  Database = {
    db = db,
    GetPrice = function(self, key) return self.db[key] and self.db[key].m end,
    GetPriceAge = function(self, key)
      local last
      for day in pairs(self.db[key] and self.db[key].h or {}) do
        if not last or tonumber(day) > last then last = tonumber(day) end
      end
      return last and 300 - last
    end,
  },
  EventBus = { Register = function(_, listener, events)
    for _, event in ipairs(events) do table.insert(S.bus, { event = event, listener = listener }) end
  end },
  FullScan = { Events = { ScanComplete = "FullScanComplete" } },
  IncrementalScan = { Events = { ScanComplete = "IncrementalScanComplete" } },
  AH = { Events = { CommoditySearchResultsReady = "CommodityReady", ItemSearchResultsReady = "ItemReady" },
    -- Its search queue: the server answers a second later (S.Answer), as the game's event and Auctionator's.
    SendSearchQueryByItemKey = function(itemKey)
      table.insert(S.searches, itemKey.itemID)
      C_Timer.After(1, function() S.Answer(itemKey.itemID) end)
    end },
  Constants = { CommodityResultsSorts = { { sortOrder = 0, reverseSort = false } } },
  -- Its Forever suffix tables (Data_Forever/Suffixes.lua): bonus ID -> index, one to one, and index -> the name's
  -- ending, where two indexes can share one ("of Intellect" twice there, "of Stamina" here).
  Utilities = { SuffixBonusIDs = { [1101] = 1, [1102] = 2, [1103] = 3 },
    SuffixLabels = { "of the Bear", "of Stamina", "of Stamina" } },
}
-- Sends an Auctionator event to TiboCraftProfit's listeners.
function S.Bus(event, ...)
  for _, entry in ipairs(S.bus) do
    if entry.event == event then entry.listener:ReceiveEvent(event, ...) end
  end
end

-- The modern auction house's commodity search results: S.results[itemID] = { { unitPrice, quantity }, ... }, set
-- by S.Answer from the price; every third item gets none. All of an item's results have loaded for even item IDs.
S.searches, S.results = {}, {}
C_AuctionHouse = {
  MakeItemKey = function(itemID) return { itemID = itemID } end,
  GetNumCommoditySearchResults = function(itemID) return #(S.results[itemID] or {}) end,
  GetCommoditySearchResultInfo = function(itemID, i) return S.results[itemID] and S.results[itemID][i] end,
  HasFullCommoditySearchResults = function(itemID) return itemID % 2 == 0 end,
}
function S.Answer(itemID)
  local list, low = {}, Price(itemID)
  if low and itemID % 3 ~= 0 then
    for k = 0, 3 do
      table.insert(list, { unitPrice = low + k * math.ceil(low / 3), quantity = 4 + k * 3 })
    end
  end
  S.results[itemID] = list
  S.Fire("COMMODITY_SEARCH_RESULTS_UPDATED", itemID)
  S.Bus("CommodityReady")
end

-- AHledger: a pace and medians for three items in four.
AHledgerAPI = {
  CREDIT = "Prices from AHledger (test data)",
  GetPrice = function(itemID)
    local p = Price(itemID)
    if itemID % 4 == 0 or not p then return nil end
    return { quantity = itemID % 40, soldPerDay = (itemID % 9) / 2, median7d = math.floor(p * 0.9),
      median30d = math.floor(p * 1.1), low30d = math.floor(p * 0.7) }
  end,
}

-- Journalator: a few postings, sales, purchases, a return and vendor trades on this realm, filled by S.Setup
-- (S.journal); S.Bus("LogsUpdated") says it logged more, as it does on Auctionator's event bus.
local journal = { Posting = {}, Invoices = {}, Failures = {}, Vendoring = {} }
S.journal = journal
Journalator = {
  Events = { LogsUpdated = "LogsUpdated" },
  State = { Archive = {}, Source = { realm = "Testrealm" } },
  Archiving = { GetRange = function(since, section)
    local list = {}
    for _, e in ipairs(journal[section] or {}) do if e.time >= since then table.insert(list, e) end end
    return list
  end },
}

-- SkillUp Forever: trainers for a recipe in three, pattern sources, and an Enchanting and a Tailoring route.
-- S.craftingChanged: what its Subscribe was given, called to say its answers changed.
local routes
SkillUpForever = { API = {
  Subscribe = function(fn)
    S.craftingChanged = fn
    return function() S.craftingChanged = nil end
  end,
  RecipeRequirement = function(spellID)
    if spellID % 3 ~= 0 then return nil end
    return { source = "trainer", skill = 50 + spellID % 100, trainerFee = 100 * (spellID % 50) }
  end,
  RecipeSources = function(spellID)
    return { vendors = { { name = "Vendor Vel", zone = "Elwynn Forest" } },
      drops = spellID % 2 == 0 and { { zone = "Westfall", name = "Defias Looter", chance = 1.5 } } or nil }
  end,
  Professions = function() return routes end,
  SubComponents = function(spellID, count)
    if spellID % 2 == 0 then return {} end
    return { { recipeID = spellID + 1, crafts = count } }
  end,
} }

-- Forever Leveling BiS (API version 2): a gain for about half the gear, more with a suffix.
ForeverLevelingBiSDB = { classArmorOnly = true }
ForeverLevelingBiS_API = {
  version = 2,
  GetGain = function(item)
    local itemID = ItemID(item)
    if not (itemID and Gear()[itemID]) then return nil end
    local gain = (itemID % 23) / 4 - 2
    local bonus = type(item) == "string" and tonumber(item:match("::1:(%d+)")) -- an item string's or a link's
    if bonus then gain = gain + bonus % 5 / 10 end
    if ForeverLevelingBiSDB.classArmorOnly and itemID % 7 == 0 then return nil end -- lighter armor
    return gain > 0 and gain or nil, false
  end,
  ScoreItem = function(item) return 10 + (ItemID(item) or 0) % 13 end,
  GetSpec = function() return "Arcane", "twohand" end,
  OnChanged = function(fn) S.bisChanged = fn end,
}

-- Loading -------------------------------------------------------------------------------------------------------

-- Runs the .lua files of a .toc (`only`: just these), as the game does: each gets the addon's name and table.
function S.Load(folder, toc, name, ns, only)
  for line in io.lines(folder .. toc) do
    line = line:gsub("\r$", ""):gsub("\\", "/")
    if line:match("%.lua$") and not line:match("^Libs/") and (not only or only[line]) then
      assert(loadfile(folder .. line))(name, ns)
    end
  end
end

-- Sorted keys of `t` that `keep` accepts (all by default).
function S.Keys(t, keep)
  local keys = {}
  for k, v in pairs(t) do if not keep or keep(k, v) then keys[#keys + 1] = k end end
  table.sort(keys, function(a, b)
    if type(a) ~= type(b) then return type(a) < type(b) end
    return a < b
  end)
  return keys
end

-- The saved variables and the other addons' data, from the loaded data (S.ns); call between loading the files and
-- S.Login. Known recipes: this character's first Tailoring and Enchanting ones, an alt's Blacksmithing ones.
function S.Setup(ns)
  S.ns = ns
  local function First(profession, count, most)
    local list = {}
    for _, spellID in ipairs(S.Keys(ns.Recipes, function(_, r) return r.p == profession and not r.x and (r.l or 1) <= most end)) do
      if #list < count then list[#list + 1] = spellID end
    end
    return list
  end
  local function Set(list)
    local set = {}
    for _, spellID in ipairs(list) do set[spellID] = true end
    return set
  end
  local tailoring = First("Tailoring", 14, 125)
  local enchanting = First("Enchanting", 10, 110)
  local smithing = First("Blacksmithing", 12, 150)
  S.tailoring, S.enchanting, S.smithing = tailoring, enchanting, smithing
  TiboCraftProfitCharDB = { known = { Tailoring = Set(tailoring), Enchanting = Set(enchanting) }, skills = {},
    favorites = { [tailoring[2]] = true, [tailoring[5]] = true, [smithing[1]] = true } }
  local altGains = {}
  local gearIDs = S.Keys(Gear(), function(itemID) return ns.Items[itemID] ~= nil end)
  for i = 1, 30 do
    local itemID = gearIDs[i * 7]
    altGains[itemID] = { (itemID % 11) / 2 + 0.5, itemID % 3 == 0 and false or (itemID % 40), itemID % 5 == 0 or nil }
  end
  TiboCraftProfitDB = {
    changelogSeen = "0.0.1",
    characters = { ["Testrealm-Alliance"] = { ["Altone"] = {
      skills = { Blacksmithing = 150, Tailoring = 60 }, known = { Blacksmithing = Set(smithing) },
      items = { [2589] = { 20, 40 }, [2840] = { 10, 0 } }, gearGains = altGains, gearScanned = NOW - 3 * 86400,
    } } },
    flow = { ["Testrealm-Alliance"] = { since = NOW - 10 * 86400 } },
  }
  -- Auctionator's database: some gear seen today and before, the materials of the known recipes, two suffixes.
  for i = 1, 60 do
    local itemID = gearIDs[i * 5]
    db[tostring(itemID)] = { a = { ["300"] = itemID % 6 + 1 } }
  end
  for _, list in ipairs({ tailoring, enchanting, smithing }) do
    for _, spellID in ipairs(list) do
      local r = ns.Recipes[spellID].r
      for i = 1, #r, 2 do db[tostring(r[i])] = { a = { ["299"] = 5, ["300"] = 10 + r[i] % 50 } } end
    end
  end
  -- Suffixes, keyed as Auctionator keeps them on Forever: "gr:<item ID>:<index>" (index: SuffixBonusIDs'), with the
  -- "suffixes" flag its database gets then. { item, index, last day seen }: one seen yesterday, the rest today.
  db.suffixes = true
  for _, s in ipairs({ { gearIDs[40], 1, 300 }, { gearIDs[40], 2, 299 }, { gearIDs[80], 2, 300 }, { gearIDs[80], 3, 300 },
    { gearIDs[31], 3, 300 } }) do
    local price = math.floor((Price(s[1]) or 1000) * (s[2] + 2) / 2)
    db["gr:" .. s[1] .. ":" .. s[2]] = { m = price, h = { [tostring(s[3])] = price }, a = { [tostring(s[3])] = 1 } }
  end
  -- A gain an older TiboCraftProfit saved under a suffix's label, which it keys by bonus ID now.
  altGains[gearIDs[40] .. ":of the Bear"] = { 3, false }
  -- The flow ledger: crafts of the first known Tailoring recipes, bought materials, sales and a disenchant.
  local log = TiboCraftProfitDB.flow["Testrealm-Alliance"]
  local t = NOW - 9 * 86400
  for k = 1, 4 do
    local spellID = tailoring[k]
    local recipe = ns.Recipes[spellID]
    local used = {}
    for i = 1, #recipe.r, 2 do
      local itemID = recipe.r[i]
      table.insert(used, itemID)
      table.insert(used, recipe.r[i + 1])
      table.insert(used, Price(itemID) or 0)
      table.insert(journal.Invoices, { time = t, invoiceType = "buyer", itemName = ns.Items[itemID] and ns.Items[itemID].n,
        itemLink = "item:" .. itemID, count = recipe.r[i + 1] * 2, value = (Price(itemID) or 10) * recipe.r[i + 1] * 2,
        source = { realm = "Testrealm", faction = "Alliance" } })
    end
    if recipe.m then
      table.insert(log, { t = t + 60, s = spellID, n = 3, i = recipe.m[1], y = recipe.m[2], r = used })
      local name = ns.Items[recipe.m[1]] and ns.Items[recipe.m[1]].n
      local price = (Price(recipe.m[1]) or 500) * 2
      table.insert(journal.Posting, { time = t + 120, itemName = name, count = 2, buyout = price,
        source = { realm = "Testrealm", faction = "Alliance" } })
      table.insert(journal.Invoices, { time = t + 3600, invoiceType = "seller", itemName = name, count = k % 2 + 1,
        value = price * (k % 2 + 1), consignment = math.floor(price * 0.05),
        source = { realm = "Testrealm", faction = "Alliance" } })
      if k == 2 then
        table.insert(journal.Failures, { time = t + 7200, itemName = name, count = 1, failedType = "expired",
          source = { realm = "Testrealm", faction = "Alliance" } })
      end
    end
    t = t + 86400
  end
  table.insert(journal.Vendoring, { time = t, vendorType = "sell", itemName = ns.Items[2589] and ns.Items[2589].n,
    itemLink = "item:2589", count = 5, unitPrice = 10, source = { realm = "Testrealm", faction = "Alliance" } })
  local deItem = gearIDs[25]
  table.insert(log, { t = t + 30, d = deItem, p = Price(deItem) or 0, r = { 10940, 2, 10938, 1 } })
  table.insert(journal.Invoices, { time = t + 600, invoiceType = "seller", itemName = ns.Items[10940] and ns.Items[10940].n,
    count = 1, value = 300, consignment = 15, source = { realm = "Testrealm", faction = "Alliance" } })
  -- The ledger's sale IDs and deposits (tools/ui_smoke.lua checks them), on items nothing here uses: a sale after
  -- its posting, one before it, a name posted as two items, a name another character posted; and a cancelled return.
  local function Source(character) return { realm = "Testrealm", faction = "Alliance", character = character } end
  local function Post(dt, name, id, character)
    table.insert(journal.Posting, { time = t + dt, itemName = name, itemLink = "item:" .. id, count = 2, buyout = 900,
      deposit = 120, source = Source(character or "Testone") })
  end
  local function Sell(dt, name)
    table.insert(journal.Invoices, { time = t + dt, invoiceType = "seller", itemName = name, count = 1, value = 900,
      deposit = 60, consignment = 45, source = Source("Testone") })
  end
  Post(700, "Ledger Test Ring", 900001)
  Sell(800, "Ledger Test Ring")
  Sell(700, "Ledger Test Cloak")
  Post(800, "Ledger Test Cloak", 900002)
  Post(700, "Ledger Test Band", 900003)
  Post(710, "Ledger Test Band", 900004)
  Sell(800, "Ledger Test Band")
  Post(700, "Ledger Test Boots", 900005, "Testtwo")
  Sell(800, "Ledger Test Boots")
  table.insert(journal.Failures, { time = t + 900, itemName = "Ledger Test Ring", itemLink = "item:900001", count = 1,
    failedType = "cancelled", source = Source("Testone") })
  -- More of the flow ledger, in round numbers on Leatherworking's items, which the other sections' recipes don't
  -- read (ns.YourAuctions reads the log by name): four days ago, purchases (a vendor's too), a posting of Light Hide
  -- under a name only its posting's link resolves, its sale and an expired return of two; a crafted pair of pants
  -- disenchanted (with the outputs' prices then), a bought vest disenchanted (an event of the older shape), a bought
  -- cloak disenchanted for nothing, an enchant (a craft that makes no item). A day ago, a sale under the client's
  -- name for Cured Light Hide (tools/golden.lua sets it), Salt sold to a vendor, and a pattern bought and sold
  -- (no recipe uses it: out of the flow until marked in).
  local u, w = NOW - 4 * 86400, NOW - 86400
  local function Buy(dt, id, count, value)
    table.insert(journal.Invoices, { time = u + dt, invoiceType = "buyer", itemName = ns.Items[id].n,
      itemLink = "item:" .. id, count = count, value = value, source = Source("Tester") })
  end
  Buy(0, 4231, 4, 1600)
  Buy(0, 783, 10, 3000)
  Buy(0, 2300, 1, 1000)
  Buy(0, 2310, 1, 500)
  Buy(0, 252851, 1, 5000)
  Buy(0, 2449, 5, 700) -- never sold nor used: stock with a row of its own
  table.insert(journal.Vendoring, { time = u, vendorType = "purchase", itemName = "Salt", itemLink = "item:4289",
    count = 10, unitPrice = 50, source = Source("Tester") })
  table.insert(journal.Posting, { time = u + 100, itemName = "Piel ligera", itemLink = "item:783", count = 5,
    buyout = 500, deposit = 50, source = Source("Tester") })
  table.insert(journal.Invoices, { time = u + 3600, invoiceType = "seller", itemName = "Piel ligera", count = 3,
    value = 1500, consignment = 75, deposit = 30, source = Source("Tester") })
  table.insert(journal.Failures, { time = u + 7200, itemName = "Piel ligera", itemLink = "item:783", count = 2,
    failedType = "expired", source = Source("Tester") })
  table.insert(log, { t = u + 600, f = u + 600, s = 2153, n = 1, i = 2303, y = 1, r = { 2318, 4, 25, 2320, 1, 20 } })
  table.insert(log, { t = u + 700, d = 2303, p = 400, r = { 10940, 2, 10938, 1 }, v = { 300, 900 } })
  table.insert(log, { t = u + 800, d = 2300, p = 0, r = { 10940, 3, 10938, 1 } })
  table.insert(log, { t = u + 900, d = 2310, p = 0, r = {}, v = {} })
  table.insert(log, { t = u + 1000, f = u + 1000, s = 7418, n = 2, r = { 247786, 1, 40 } })
  table.insert(journal.Invoices, { time = w, invoiceType = "seller", itemName = "Piel ligera curada", count = 2,
    value = 1000, consignment = 50, source = { realm = "Testrealm", faction = "Alliance" } })
  table.insert(journal.Vendoring, { time = w + 200, vendorType = "sell", itemName = "Salt", itemLink = "item:4289",
    count = 2, unitPrice = 12, source = Source("Tester") })
  table.insert(journal.Invoices, { time = w + 300, invoiceType = "seller", itemName = ns.Items[252851].n, count = 1,
    value = 8000, consignment = 400, source = Source("Tester") })
  -- SkillUp's routes: Enchanting's and Tailoring's first known recipes, in skill order, named as on a Spanish
  -- client (SkillUp's names are the client's).
  local function Route(name, skillLineID, rank, list)
    local recipes, from, reagents = {}, rank, {}
    for k, spellID in ipairs(list) do
      local recipe = ns.Recipes[spellID]
      if k <= 5 then
        table.insert(recipes, { spellID = spellID, fromRank = from, toRank = from + 5, count = 5,
          itemID = recipe.m and recipe.m[1], name = recipe.n, learned = k % 3 ~= 0 })
        from = from + 5
        for i = 1, #recipe.r, 2 do
          table.insert(reagents, { itemID = recipe.r[i], need = recipe.r[i + 1] * 5, have = recipe.r[i] % 3 })
        end
      end
    end
    return { name = name, skillLineID = skillLineID, rank = rank, recipes = recipes, reagents = reagents }
  end
  routes = { Route("Encantamiento", 333, 110, enchanting), Route("Sastrería", 197, 125, tailoring) }
end

-- The login, as the game runs it: ADDON_LOADED, PLAYER_LOGIN, then what was put off.
function S.Login(name)
  S.Fire("ADDON_LOADED", name)
  S.Fire("PLAYER_LOGIN")
  S.Drain()
end

return S
