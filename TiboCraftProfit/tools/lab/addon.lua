-- The lab's What to do: TiboCraftProfit itself, loaded over the golden checks' stand-in of the game (tools/stubs.lua), asked each
-- day of the replay what it would have advised with the prices known by then, as strategies for sim.lua.
--   Addon.Pick(saved, char, opts, keep)  a Sim.Run pick: the plan of ns.Advice(opts), in its order and its sizes, for a player's
--     saved variables (saved: the account's file, char: the character's played), without what tells of days to come: its
--     last scan, jobs and sales. keep(at, rows, info), if given, is told each day's whole answer. It is loaded anew for each
--     replay: what it keeps for a minute or an hour would last for ever once the clock goes back
-- What it can't be asked here: resales, vendors' goods, bids, zones, what you hold and recipes to learn (left out), and what
-- takes an auction's depth, which no day kept: it prices a batch at the lowest price alone, as before a full scan.
-- What sells in a day is today's for every day, as for every strategy. License: GPL-3.0-or-later.
local Read, Sim = require("read"), require("sim")
local Addon = {}

local EPOCH = 1577836800 -- 2020-01-01, Auctionator's day 0
local OFF = { "resell", "goods", "bid", "farm", "have", "learn", "goal" }
local ns, S, now

-- Prices of a day as Auctionator keeps them, none later. `field`: which of the last day's is today's price.
local function Show(world, at, field)
  local today, db = world.days[at], {}
  for key, entry in pairs(world.prices) do
    local e, last = { h = {}, l = {}, a = {} }, nil
    for day, high in pairs(entry.high) do
      if day <= today then
        e.h[tostring(day)], e.l[tostring(day)], e.a[tostring(day)] = high, entry.low[day], entry.listed[day]
        last = math.max(last or day, day)
      end
    end
    if last then e.m, e.last, db[tostring(key)] = entry[field][last], last, e end
  end
  now = EPOCH + today * 86400 + 43200
  Auctionator.Database.db = db
  Auctionator.API.v1.GetAuctionAgeByItemID = function(_, itemID)
    local e = db[tostring(itemID)]
    return e and today - e.last or nil
  end
  -- (the medians AHledger gives are the market's; here, this price history's)
  local memo = {}
  AHledgerAPI.GetPrice = function(itemID)
    if memo[itemID] == nil then
      local pace, entry, week, month = world.pace and world.pace[itemID], world.prices[itemID], {}, {}
      for day, low in pairs(entry and entry.low or {}) do
        if day <= today and day > today - 7 then week[#week + 1] = low end
        if day <= today and day > today - 30 then month[#month + 1] = low end
      end
      table.sort(week)
      table.sort(month)
      memo[itemID] = pace and #month > 0 and { quantity = db[tostring(itemID)].a[tostring(db[tostring(itemID)].last)],
        soldPerDay = pace, median7d = week[math.ceil(#week / 2)], median30d = month[math.ceil(#month / 2)],
        low30d = month[1], updated = now } or false
    end
    return memo[itemID] or nil
  end
  if S.dbUpdate then S.dbUpdate() end
  ns.ClearCraftsCache()
end

local function Load(world, saved, char)
  local say = print
  S = dofile("tools/stubs.lua")
  print = say
  time = function(t) return t and os.time(t) or now end
  date = function(format, t) return os.date("!" .. (format or "%c"):gsub("^!", ""), t or now) end
  now = EPOCH + world.days[1] * 86400
  local account, own = Read.Saved(saved).TiboCraftProfitDB, Read.Saved(char).TiboCraftProfitCharDB
  local realm, me
  for key, list in pairs(account.characters or {}) do -- (whose recipes the character's file has)
    for name, entry in pairs(list) do
      if char:find("/" .. name:match("^%S+") .. "[^/]*/SavedVariables") and entry.level then realm, me = key, name end
      entry.items, entry.forSale, entry.mail, entry.auctions = {}, {}, nil, nil
    end
  end
  assert(me, "the character's entry isn't in " .. saved)
  account.market, account.patternScan, account.jobs, account.flow, account.adviceHidden = nil, nil, nil, nil, nil
  local entry = account.characters[realm][me]
  GetRealmName = function() return (realm:gsub("%-[^-]*$", "")) end
  UnitFactionGroup = function() return realm:match("[^-]*$") end
  UnitName = function() return me end
  GetUnitName, UnitLevel = UnitName, function() return entry.level end
  IsPlayerSpell = function(spellID) return entry.special and entry.special[spellID] or false end
  local skills = {}
  for name, rank in pairs(own.skills) do skills[#skills + 1] = { name, rank } end
  GetNumSkillLines = function() return #skills end
  GetSkillLineInfo = function(i) return skills[i][1], false, true, skills[i][2] end
  C_Item.GetItemCount = function() return 0 end
  -- What was ever listed doesn't bind when picked up; the data doesn't say it of the rest.
  local info = C_Item.GetItemInfo
  C_Item.GetItemInfo = function(item)
    local r = { info(item) }
    r[14] = world.prices[tonumber(item) or tonumber(tostring(item):match("item:(%d+)"))] and 2 or 1
    return unpack(r, 1, 14)
  end
  GetItemInfo = C_Item.GetItemInfo
  C_Spell.GetSpellInfo = function(spellID) return { name = "Spell " .. spellID, castTime = 3000 } end -- (as strategies.lua's CAST)
  SkillUpForever, GetLibQuestieDB, ShortestPathForever, Journalator = nil, nil, nil, nil
  Auctionator.API.v1.GetAuctionPriceByItemID = function(_, itemID)
    local e = Auctionator.Database.db[tostring(itemID)]
    return e and e.m or nil
  end
  Auctionator.Database.GetPriceAge = nil
  AHledgerAPI = { CREDIT = "" }
  AHledgerAPI.GetPrice = function() end
  local SOURCES = { DBRegionSoldPerDay = "perDay", DBRegionSaleRate = "rate", DBRegionSaleAvg = "price" }
  TSM_API = { GetCustomPriceValue = function(source, item)
    local name, thousand = source:match("^(%w+)( ?%*? ?1?0*)$")
    local region = SOURCES[name] and world.region[tonumber(item:match("%d+"))]
    local value = region and region[SOURCES[name]]
    if not value or value == 0 then return nil end
    return math.floor(value * (thousand ~= "" and 1000 or 1) + 0.5)
  end }
  TiboKit = { Language = GetLocale }
  for line in io.lines("../TiboHub/TiboHub.toc") do
    if line:match("%.lua$") then assert(loadfile("../TiboHub/" .. line))("TiboHub", {}) end
  end
  ns = {}
  S.ns = ns
  S.Load("", "TiboCraftProfit.toc", "TiboCraftProfit", ns, { ["Locale.lua"] = true, ["Data/Items.lua"] = true,
    ["Data/Recipes.lua"] = true, ["Data/Disenchant.lua"] = true, ["Work.lua"] = true, ["Core.lua"] = true, ["Path.lua"] = true,
    ["Record.lua"] = true, ["Known.lua"] = true, ["Mail.lua"] = true, ["Hub.lua"] = true, ["Flow.lua"] = true,
    ["Farm.lua"] = true, ["Trades.lua"] = true, ["Advice.lua"] = true, ["Jobs.lua"] = true })
  TiboCraftProfitDB, TiboCraftProfitCharDB = account, own
  Show(world, 1, "high")
  S.Login("TiboCraftProfit")
  assert(ns.MyName() == me, "the character's name")
end

-- Every cooldown of every character ready, as nothing says what each was then.
local function Rest()
  for _, entry in pairs(ns.AllCharacters()) do
    entry.cooldowns = entry.cooldowns or {}
    for _, spells in pairs(entry.known or {}) do
      for spellID in pairs(spells) do
        local _, key = ns.Cooldown(spellID)
        if key then entry.cooldowns[key] = 0 end
      end
    end
  end
end

-- A row of the plan as sim.lua's candidate, for one of its crafts (or one item bought).
local function Candidate(row)
  local units = row.crafts or row.times or row.count or 1
  local c = { name = row.name .. (row.kind == "craft" and "" or " (" .. row.kind .. ")"), buys = {}, outs = {}, fixed = true, most = units,
    seconds = (row.seconds or 0) / units, expect = row.expected / units, row = row, vendor = 0,
    sellTo = row.soldTo == "vendor" and "vendor" or nil }
  local auctions = row.batch and row.batch.auction or { { itemID = row.itemID, count = row.count or 1 } }
  local paid = 0
  for _, m in ipairs(auctions) do
    c.buys[m.itemID] = (c.buys[m.itemID] or 0) + m.count / units
    paid = paid + (ns.AuctionPrice(m.itemID) or 0) * m.count
  end
  if row.batch then c.vendor = math.max(0, row.cost - paid) / units end
  local function Out(item, count, each) c.outs[#c.outs + 1] = { item = item, count = count, each = each or 0 } end
  if row.soldTo == "disenchant" then
    local gear = row.spellID and ns.Recipes[row.spellID].m or { row.itemID, 1 }
    for _, o in ipairs((select(2, ns.DisenchantValue(gear[1])))) do Out(o.itemID, o.chance / 100 * (o.min + o.max) / 2 * gear[2], o.price) end
  elseif row.spellID then
    local item, count = ns.SaleItem({ soldTo = row.soldTo, recipe = ns.Recipes[row.spellID] }, 1)
    Out(item, count)
  else
    Out(row.saleItem or row.itemID, (row.saleCount or row.count or 1) / units)
  end
  c.started = function()
    for _, step in ipairs(row.chain or {}) do
      local seconds, key = ns.Cooldown(step.spellID or 0)
      if key then ns.AllCharacters()[step.who].cooldowns[key] = now + seconds end
    end
  end
  return c
end

function Addon.Pick(saved, char, opts, keep)
  local off = {}
  for _, kind in ipairs(OFF) do off[kind] = true end
  return function(_, world, state)
    if state.at == Sim.WARMUP then
      Load(world, saved, char)
      Rest()
    end
    Show(world, state.at, state.patient and "low" or "high")
    GetMoney = function() return math.max(0, math.floor(state.cash)) end
    ns.YoursToday = function(itemID) return state.stock[itemID] or 0 end
    ns.SetEarning(true)
    local rows, info = ns.Advice(setmetatable({ off = off }, { __index = opts }))
    ns.SetEarning(false)
    if keep then keep(state.at, rows, info, ns) end
    local list = {}
    for _, row in ipairs(rows) do if row.plan then list[#list + 1] = Candidate(row) end end
    return list
  end
end

return Addon
