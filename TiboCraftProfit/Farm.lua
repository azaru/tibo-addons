local _, ns = ...

-- What each zone gives you: every corpse, node and fishing cast you loot is counted, so What to do can say what an
-- hour there is worth at today's prices. Kept with the character (Known.lua's record of each), in its `farm`:
-- { [zone's name] = { t (its last loot), s (seconds spent), c (copper looted), i = { [itemID] = how many } } }.
-- Not tested in game.
-- ns.FarmRows(opts, size) -> ns.Trades' rows (Trades.lua), kind "farm": key "farm:<zone>", name the zone, no itemID,
-- cost 0, seconds the time to stay (an hour with no limit), measured (the seconds it's known from), items = { { itemID, count, sold (how
-- many at the auction house, the rest to a vendor), value } } the ones that leave most first, coins (copper), and its chance and confidence already.
-- License: GPL-3.0-or-later.

local L = ns.L
local PAUSE = 300 -- seconds without looting that still count as farming
local ENOUGH = 1800 -- seconds known before a zone is recommended
local RECENT = 4 * 3600 -- past this many, what a zone gave counts half, so that how you do now weighs more
local RARE = 3 -- an item had fewer times than this counts as sold to a vendor: luck isn't an hourly wage

local function Zone(now)
  local me, name = ns.AllCharacters()[ns.MyName()], GetRealZoneText and GetRealZoneText()
  if not me or not name or name == "" then return nil end
  me.farm = me.farm or {}
  local zone = me.farm[name] or { t = 0, s = 0, c = 0, i = {} }
  me.farm[name] = zone
  if now then
    zone.s = zone.s + (now - zone.t <= PAUSE and now - zone.t or 30) -- (the first of a stay: its own time isn't known)
    zone.t = now
    if zone.s > RECENT then
      zone.s, zone.c = zone.s / 2, zone.c / 2
      for itemID, count in pairs(zone.i) do zone.i[itemID] = count / 2 end
    end
  end
  return zone
end

local looted, money, lootAt = {}, nil, 0 -- the sources counted (by GUID), the copper held, when the last was looted

-- What the loot window gives, from corpses and nodes only: not what you open or disenchant.
local function OnLoot()
  if not (GetLootSourceInfo and GetNumLootItems) then return end
  local fresh, items = {}, {}
  for slot = 1, GetNumLootItems() do
    local sources = { GetLootSourceInfo(slot) }
    local itemID = tonumber((GetLootSlotLink(slot) or ""):match("item:(%d+)"))
    local locked = select(6, GetLootSlotInfo(slot))
    for i = 1, #sources, 2 do
      local guid, count = sources[i], sources[i + 1]
      if not (issecretvalue and issecretvalue(guid)) and type(guid) == "string" and not looted[guid]
        and not guid:find("^Item") then
        fresh[guid] = true
        if itemID and not locked then items[itemID] = (items[itemID] or 0) + (tonumber(count) or 1) end
      end
    end
  end
  if not next(fresh) then return end
  for guid in pairs(fresh) do looted[guid] = true end
  local zone = Zone(time())
  if not zone then return end
  lootAt = GetTime()
  for itemID, count in pairs(items) do zone.i[itemID] = (zone.i[itemID] or 0) + count end
end

local function OnMoney()
  local now = ns.Money()
  if now and money and now > money and GetTime() - lootAt < 3 then
    local zone = Zone()
    if zone then zone.c = zone.c + now - money end
  end
  money = now or money
end

local function Row(who, name, zone, opts, size)
  local seconds = opts.seconds and opts.seconds < math.huge and opts.seconds or 3600
  local share = seconds / zone.s
  local coins = zone.c * share
  local revenue, expected, items = coins, coins, {}
  for itemID, had in pairs(zone.i) do
    ns.Breathe()
    local count, vendor = had * share, ns.SellValue(itemID)
    local each = had >= RARE and not ns.BindsOnPickup(itemID) and ns.AuctionWorth(itemID)
    local chance = each and count >= 1 and ns.SellChance(itemID, math.floor(count), {}) or 0
    if each and each * chance > vendor then
      local sold = math.min(count, math.max(1, ns.SalesRoom(itemID, size))) -- (the rest, to a vendor)
      local rest = (count - sold) * vendor
      revenue, expected = revenue + each * sold + rest, expected + each * chance * sold + rest
      table.insert(items, { itemID = itemID, count = count, sold = sold, value = each * sold + rest })
    elseif vendor > 0 then
      revenue, expected = revenue + vendor * count, expected + vendor * count
      table.insert(items, { itemID = itemID, count = count, sold = 0, value = vendor * count })
    end
  end
  if revenue <= 0 then return nil end
  table.sort(items, function(a, b)
    if a.value ~= b.value then return a.value > b.value end
    return a.itemID < b.itemID
  end)
  local chance = expected / revenue
  return { kind = "farm", key = "farm:" .. name .. (who ~= ns.MyName() and " " .. who or ""), name = name, who = who,
    cost = 0, revenue = revenue, profit = revenue, soldTo = "auction", seconds = seconds, measured = zone.s,
    items = items, coins = coins, chance = chance, loss = 0, expected = expected,
    confidence = ns.ConfidenceScore(chance, 0),
    why = { string.format(L["from %s of looting there"], ns.TripText(zone.s)) } }
end

function ns.FarmRows(opts, size)
  local rows, search = {}, (opts.search or ""):lower()
  for who, entry in pairs(ns.AllCharacters()) do
    for name, zone in pairs((opts.who == "all" or who == ns.MyName()) and entry.farm or {}) do
      local row = zone.s >= ENOUGH and name:lower():find(search, 1, true) and Row(who, name, zone, opts, size)
      if row then table.insert(rows, row) end
    end
  end
  return rows
end

local frame = CreateFrame("Frame")
frame:RegisterEvent("PLAYER_LOGIN")
frame:RegisterEvent("PLAYER_MONEY")
frame:RegisterEvent("LOOT_READY")
frame:SetScript("OnEvent", function(_, event)
  if event == "LOOT_READY" then pcall(OnLoot) else OnMoney() end
end)
