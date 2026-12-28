local _, ns = ...

-- The ways of making gold that take no profession, for the What to do view (Advice.lua, which weighs and ranks them):
-- ns.Trades(opts, size, off) -> a list of rows without their chance, `off` the kinds not wanted, `size` SIZES' of the
-- goal (Advice.lua). A row: { kind, key ("item:<id>"), itemID (what to buy, or what you hold), name, count (how many of
-- it), who, cost, revenue, profit, saleItem and saleCount (what is sold), soldTo ("auction", "vendor", or "disenchant"
-- for what you hold), usual (true: counted at its usual price, today's being over it; not a flip's), seconds }, and by kind:
--   "flip"     auctions far under the next one, bought to list again just under that one, and never over the usual
--              price nor what it was at just before (ns.BeforeDip; none when it was falling already). Every auction under
--              it is bought: one left would be cheaper than yours. each (what to list each at), seen (when the scan saw
--              them), holds (how often one comes back to that)
--   "vendor"   auctions under what a vendor pays for the item: nothing to lose
--   "bid"      an auction whose next bid is far under what the item brings: seen, soldTo either
--   "convert"  essences, and the few other items that turn into another without a profession: times
--   "goods"    what vendors sell (recipes apart: ns.VendorRecipes) and goes for more at the auction house: vendor, stop
--              (as ns.VendorRecipes'), stocked (the chance that it's there, 1 when it always has
--              it) and visits (how many it's known from: ns.GoodsOdds), each (what to list each at, when that's
--              less than today's price: DEAREST)
--   "have"     what your bags hold: no cost
--   "farm"     a zone to loot, by what it gave you before (Farm.lua's rows, with their chance; key "farm:<zone>")
-- Left out on purpose: buying what fell far under its usual price to wait for it to come back. In 44 days of one
-- player's scans, that lost gold 3 to 5 times in 10 a week later.
-- Money is after the auction house's cut. Only prices the last days' scans saw (TODAY).
-- License: GPL-3.0-or-later.

local GetItemInfo = C_Item and C_Item.GetItemInfo or GetItemInfo
local CUT = 1 - ns.AH_CUT

-- What turns into what: { from, how many, into, how many }, from the client's own tables (the items whose use makes
-- another and that bind to nobody). Not tested in game.
ns.Conversions = { { 10938, 3, 10939, 1 }, { 10939, 1, 10938, 3 }, { 10998, 3, 11082, 1 }, { 11082, 1, 10998, 3 },
  { 11134, 3, 11135, 1 }, { 11135, 1, 11134, 3 }, { 11174, 3, 11175, 1 }, { 11175, 1, 11174, 3 },
  { 16202, 3, 16203, 1 }, { 16203, 1, 16202, 3 }, { 206469, 3, 206466, 1 }, { 208609, 3, 208760, 1 } }
local CONVERT = 3 -- the seconds one takes: an estimate, not tested in game
local FRESH = 6 * 3600 -- the oldest a bargain may be, in seconds: they don't last
local DEAREST = 10 -- what vendors sell, or has no usual price, is counted at this many times a vendor's price at most
local BIDS = 2 * 3600 -- and a bid: others bid, and auctions end
local SLIPS = 0.2 -- a flip buys this share of what's listed at most: more isn't a bargain, it's the price having fallen
local SURE = 0.95 -- auctions to sell to a vendor cost this share of what it pays at most: under that, the clicks aren't worth it
local GAIN, MARGIN = 2000, 0.2 -- the least a flip makes, in copper and as a share of its cost: under it, the risk isn't worth it

-- What an item usually goes for, the lower of what the sales addon and the price addon's own scans say; nil with none.
-- The scans alone don't say that it sells (one auction at 1,000,000 gold for weeks is their usual price): DEAREST times
-- what a vendor pays at most, nil when none buys it.
local function Usual(itemID)
  local sales, lows = ns.UsualPrice(itemID), ns.UsualLow(itemID)
  if sales then return lows and math.min(sales, lows) or sales end
  local vendor = ns.SellValue(itemID)
  return lows and vendor > 0 and math.min(lows, vendor * DEAREST) or nil
end

-- Whether the sales data says that `count` of an item hardly sell (under 3 times in 10).
local function Dead(itemID, count) return ns.SellChance(itemID, count, {}) < 0.3 end

-- What one of an item is counted at, after the cut: today's price, or the usual one when that's lower (true then). nil
-- when the sales data says it hardly sells: anyone can list anything at any price. With no usual price to compare
-- with, DEAREST times what a vendor pays at most.
local function Worth(itemID)
  local today, usual = ns.AuctionPrice(itemID), Usual(itemID)
  if not today or Dead(itemID, 1) then return nil end
  if not usual then
    local vendor = ns.SellValue(itemID)
    return vendor > 0 and math.min(today, vendor * DEAREST) * CUT or nil
  end
  return math.min(today, usual) * CUT, usual < today or nil
end

ns.AuctionWorth = Worth

local function Room(itemID, size) return math.max(1, math.floor(ns.SalesRoom(itemID, size))) end

-- Whether an item link is of gear with a random suffix or another bonus: one item ID, many prices.
function ns.HasSuffix(link)
  local fields, i = type(link) == "string" and link:match("item:([%-%d:]+)"), 0
  for value in (fields and fields .. ":" or ""):gmatch("([%-%d]*):") do
    i = i + 1
    if (i == 7 or i == 13) and (tonumber(value) or 0) ~= 0 then return true end -- (the suffix, how many bonuses)
  end
  return false
end

-- Where to stop buying an item's auctions, `rungs` (Core.lua's) from `first`, to list them again under the next:
-- { count, cost, each (what to list each at), profit }, nil when nothing pays. `most`: how many at most;
-- `max`: the copper to spend at most.
local function Flip(rungs, first, usual, most, max)
  local best, count, cost, listed = nil, 0, 0, rungs.n or 0
  if not rungs.n then for i = 2, #rungs, 2 do listed = listed + rungs[i] end end
  most = math.min(most, math.max(1, listed * SLIPS))
  for i = first, #rungs - 2, 2 do
    count, cost = count + rungs[i + 1], cost + rungs[i] * rungs[i + 1]
    if count > most or cost > max then break end
    local each = math.floor(math.min(rungs[i + 2] - 1, usual))
    local profit = each * count * CUT - cost
    if profit >= GAIN and profit >= cost * MARGIN and (not best or profit > best.profit) then
      best = { count = count, cost = cost, each = each, profit = profit }
    end
  end
  return best
end

-- What a full scan keeps of an item that is no material (Core.lua's Rungs): the auctions a vendor pays more than,
-- or those to flip, and the next one; nil when there are none. `v` in it: what a vendor pays, known while the scan
-- has the item loaded; `n`: how many were listed in all.
function ns.Bargain(itemID, rungs)
  local ok, sell = pcall(function() return select(11, GetItemInfo(itemID)) end)
  sell = not ns.NoVendor[itemID] and ok and type(sell) == "number" and sell or ns.SellValue(itemID)
  local last = 0
  while rungs[last + 1] and rungs[last + 1] < sell * SURE do last = last + 2 end
  local usual = Usual(itemID)
  local flip = usual and Flip(rungs, 1, usual, math.huge, math.huge)
  if last == 0 and not flip then return nil end
  local kept, count = { t = rungs.t, v = sell > 0 and sell or nil, n = 0 }, 0
  for i = 2, #rungs, 2 do kept.n = kept.n + rungs[i] end
  for i = 1, #rungs, 2 do
    kept[i], kept[i + 1], count = rungs[i], rungs[i + 1], count + rungs[i + 1]
    if i > last and (not flip or count > flip.count) then break end
  end
  return kept
end

-- What bidding `bid` (Core.lua's Rungs') for an item leaves if won, and where it's sold: to a vendor, or listed when that
-- leaves a good deal more; nil when it doesn't pay, or buying it at once costs about the same.
local function Bid(itemID, bid)
  local vendor, soldTo = ns.SellValue(itemID), "vendor"
  local today, usual = ns.AuctionPrice(itemID), Usual(itemID)
  local each, over = vendor, nil
  if today and usual and not ns.BindsOnPickup(itemID) and not Dead(itemID, bid.count) and math.min(today, usual) * CUT > vendor * 1.25 then
    each, soldTo, over = math.min(today, usual) * CUT, "auction", usual < today or nil
  end
  local revenue = each * bid.count
  if today and bid.each * (1 + MARGIN) > today or revenue - bid.cost < math.max(GAIN, bid.cost * MARGIN) then return nil end
  return revenue, soldTo, over
end
function ns.GoodBid(itemID, bid) return Bid(itemID, bid) ~= nil end

-- The rung of an item's kept auctions to start at: those under its price now are gone. nil when they're too old, or
-- when the price now is under them all: cheaper ones came.
local function Start(itemID, rungs)
  local now = ns.AuctionPrice(itemID)
  if not now or time() - (rungs.t or 0) > FRESH then return nil end
  for i = 1, #rungs, 2 do
    if rungs[i] >= now - 1 then return rungs[i] <= now + 1 and i or nil end
  end
end

local function Row(kind, itemID, fields)
  fields.who = fields.who or ns.MyName()
  fields.kind, fields.itemID, fields.name = kind, itemID, ns.ItemDisplayName(itemID)
  fields.key = "item:" .. itemID .. (fields.who ~= ns.MyName() and " " .. fields.who or "") -- (two may hold the same)
  fields.saleItem, fields.saleCount = fields.saleItem or itemID, fields.saleCount or fields.count
  fields.soldTo = fields.soldTo or "auction"
  fields.profit = fields.revenue - fields.cost
  return fields
end

-- The bids worth making (Bid).
local function Bids(Add, size)
  for itemID, bid in pairs(ns.Bids()) do
    ns.Breathe()
    local revenue, soldTo, over = Bid(itemID, bid)
    if revenue and time() - bid.t <= BIDS and (soldTo == "vendor" or bid.count <= Room(itemID, size)) then
      Add(Row("bid", itemID, { count = bid.count, cost = bid.cost, revenue = revenue, soldTo = soldTo, usual = over,
        seen = bid.t }))
    end
  end
end

-- The auctions worth buying to sell again, to a vendor or at the auction house, one row an item.
local function Auctions(Add, size, max)
  local done = {}
  for _, list in ipairs({ ns.Bargains(), ns.MarketItems() }) do
    for itemID, rungs in pairs(list) do
      ns.Breathe()
      local first = Start(itemID, rungs)
      if first and not ns.BindsOnPickup(itemID) then
        done[itemID] = true
        local sell = math.max(rungs.v or 0, ns.SellValue(itemID))
        local count, cost = 0, 0
        for i = first, #rungs, 2 do
          if rungs[i] >= sell * SURE or cost + rungs[i] * rungs[i + 1] > max then break end
          count, cost = count + rungs[i + 1], cost + rungs[i] * rungs[i + 1]
        end
        local usual, before = Usual(itemID), ns.BeforeDip(itemID)
        if before == false then usual = nil elseif before and usual then usual = math.min(usual, before) end
        local flip = usual and not Dead(itemID, 1) and Flip(rungs, first, usual, Room(itemID, size), max)
        if flip and flip.profit > count * sell - cost then
          Add(Row("flip", itemID, { count = flip.count, cost = flip.cost, revenue = flip.cost + flip.profit,
            each = flip.each, seen = rungs.t, holds = ns.DIP_HOLDS }))
        elseif count > 0 then
          Add(Row("vendor", itemID, { count = count, cost = cost, revenue = count * sell, soldTo = "vendor",
            seen = rungs.t }))
        end
      end
    end
  end
  -- Without a full scan's auctions only the lowest price is known: one of it.
  for _, itemID in ipairs((ns.PricedItemIDs())) do
    ns.Breathe()
    local sell = not done[itemID] and ns.SellValue(itemID) or 0
    local price = sell > 0 and ns.AuctionPrice(itemID)
    if price and price < sell * SURE and ns.AuctionAge(itemID) == 0 then
      Add(Row("vendor", itemID, { count = 1, cost = price, revenue = sell, soldTo = "vendor" }))
    end
  end
end

-- The conversions that pay, each up to where the next one no longer makes the least margin (Options' for a batch).
local function Conversions(Add, size, max)
  for _, c in ipairs(ns.Conversions) do
    ns.Breathe()
    local from, need, into, gives = c[1], c[2], c[3], c[4]
    local each, usual = Worth(into)
    if each and ns.AuctionAge(from) == 0 and ns.AuctionPrice(from) then
      local listed = ns.Listed(from)
      local most = math.min(Room(into, size) / gives, size.seconds / CONVERT, (listed or need) / need)
      if not ns.Ladder(from) then most = math.min(most, 1) end -- (nothing says what a second one costs)
      local function Cost(n) return ns.AuctionCost(from, 0, n * need) end
      local least = each * gives / (1 + ns.MinMarginPct() / 100)
      local lo, hi = 0, math.floor(most) -- (each one costs as much as the one before, or more)
      while lo < hi do
        local n = math.ceil((lo + hi) / 2)
        if Cost(n) - Cost(n - 1) <= least and Cost(n) <= max then lo = n else hi = n - 1 end
      end
      if lo > 0 then
        Add(Row("convert", from, { count = lo * need, times = lo, cost = Cost(lo), revenue = each * gives * lo,
          saleItem = into, saleCount = lo * gives, usual = usual, seconds = lo * CONVERT }))
      end
    end
  end
end

-- What vendors sell for gold and the auction house asks more for: the data's items, and those you saw at a vendor.
local function Goods(Add, size, max)
  local seen, patterns = TiboCraftProfitDB.merchant or {}, ns.PatternItems()
  local function Try(itemID)
    ns.Breathe()
    local supply = not patterns[itemID] and (ns.VendorSupply(itemID) or ns.PriceCap(itemID) and "unlimited")
    local cost = supply and ns.VendorPrice(itemID)
    if not (cost and cost > 0 and ns.AuctionAge(itemID) == 0) then return end
    local each, usual = Worth(itemID)
    local list = each and each > cost * DEAREST and cost * DEAREST or nil -- (what to list it at, when that's less)
    if list then each, usual = list * CUT, nil end
    if not (each and each > cost * (1 + MARGIN)) or ns.BindsOnPickup(itemID) then return end
    local count = supply == "limited" and 1 or math.min(Room(itemID, size), math.floor(max / cost))
    if count < 1 or (each - cost) * count < GAIN / 10 then return end -- (before asking who sells it)
    local odds, visits = 1, nil
    if supply == "limited" then odds, visits = ns.GoodsOdds(itemID) end
    if odds == 0 then return end
    local vendors = ns.RecipeVendors(itemID)
    if vendors[1] and vendors[1].usable == false then return end
    local stop = ns.VendorStop(vendors)
    Add(Row("goods", itemID, { count = count, cost = cost * count, revenue = each * count, usual = usual, each = list,
      vendor = stop and stop.vendor or vendors[1], stop = stop, stocked = odds, visits = visits }))
  end
  for itemID, item in pairs(ns.Items) do if item.vs or item.vl then Try(itemID) end end
  for itemID in pairs(seen) do
    if not (ns.Items[itemID] and (ns.Items[itemID].vs or ns.Items[itemID].vl)) then Try(itemID) end
  end
end

-- What the played character's bags hold that isn't bound: { [itemID] = count }; gear with a random suffix left out.
local function Bags()
  local held, C = {}, C_Container
  if not (C and C.GetContainerNumSlots and C.GetContainerItemInfo) then return held end
  for bag = 0, NUM_BAG_SLOTS or 4 do
    for slot = 1, C.GetContainerNumSlots(bag) or 0 do
      local ok, info = pcall(C.GetContainerItemInfo, bag, slot)
      if ok and type(info) == "table" and info.itemID and info.isBound == false and not ns.HasSuffix(info.hyperlink) then
        held[info.itemID] = (held[info.itemID] or 0) + (info.stackCount or 1)
      end
    end
  end
  return held
end

-- What you hold, sold the way that brings most: at the auction house, a day's share of it, or disenchanted. Left out
-- when a vendor gives as much. With `all`, the other characters' bags too, as they were when you logged out of them.
local function Held(Add, size, all, enchanter, skill)
  local function Bag(who, held)
    for itemID, count in pairs(held) do
      ns.Breathe()
      if size.jobs then count = size.jobs.free(itemID, who, count) end -- (what a job counts on isn't to sell)
      local each, usual = Worth(itemID)
      local vendor = ns.SellValue(itemID)
      local n = math.min(count, Room(itemID, size))
      local need = enchanter == who and ns.DisenchantSkill(itemID)
      local value = need and need <= skill and ns.DisenchantValue(itemID)
      if count <= 0 then -- (all of it a job's)
      elseif value and value > math.max(each or 0, vendor) then
        local main, gives = ns.DisenchantMain(itemID)
        Add(Row("have", itemID, { count = count, who = who, cost = 0, revenue = value * count, soldTo = "disenchant",
          saleItem = main, saleCount = gives * count, seconds = 3 * count }))
      elseif each and each > vendor then
        Add(Row("have", itemID, { count = n, who = who, cost = 0, revenue = each * n, usual = usual }))
      end
    end
  end
  Bag(ns.MyName(), Bags())
  for name, entry in pairs(all and ns.OtherCharacters() or {}) do Bag(name, entry.forSale or {}) end
end

function ns.Trades(opts, size, off, enchanter, skill)
  local rows, max = {}, opts.max or math.huge
  local search = opts.search and opts.search ~= "" and opts.search:lower()
  local function Add(row)
    if row.profit > 0 and (not search or row.name:lower():find(search, 1, true)) then table.insert(rows, row) end
  end
  if not off.flip then Auctions(Add, size, max) end
  if not off.bid then Bids(Add, size) end
  if not off.convert then Conversions(Add, size, max) end
  if not (off.resell or off.goods) then Goods(Add, size, max) end
  if not off.have then Held(Add, size, opts.who == "all", enchanter, skill) end
  for _, row in ipairs(off.farm and {} or ns.FarmRows(opts, size)) do table.insert(rows, row) end
  return rows
end

-- What this character's bags hold, for your others to see, as it logs out.
local frame = CreateFrame("Frame")
frame:RegisterEvent("PLAYER_LOGOUT")
frame:SetScript("OnEvent", function()
  local me = ns.AllCharacters()[ns.MyName()]
  if me then me.forSale = Bags() end
end)
