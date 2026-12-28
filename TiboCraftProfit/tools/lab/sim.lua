-- The lab's market: runs a strategy day by day over a price history, as if its picks had been bought and sold.
--   Sim.Run(pick, world, opts) -> { net, days, entries = { [day] = net of what was started then }, lots, won, promised, cost, by = { [name] = net }, held,
--     starts = { { at, name, c (the candidate), n (units started), net } } }
-- world: { prices, days (Read.Prices'), region (Read.Region's), ns (Read.Addon's), known }.
-- pick(view, world, state) -> the day's candidates, each for one unit (a craft, an item disenchanted...):
--   { name, buys = { [price key] = how many }, vendor (copper of vendor materials), outs = { { item, count, each (what
--     the strategy counts on for one) } }, sellTo ("vendor": sold there at once), seconds, most (units at most), group and wait (a cooldown: one each `wait` days) }
--   One with `fixed` was sized by who gives it (addon.lua): it is taken in the order given, whatever it makes, `most` units or
--   what can be bought, paid for and made of them that day; `expect` is then what it counts on for one, `started()` told.
-- state: { at (the day's place in world.days), cash, stock = { [item] = held }, patient }.
-- A strategy sees the market only through its view, which has no day after today:
--   view.Low(key, back), view.High(key, back), view.Listed(key, back): `back` days ago (0: today), nil when not seen
--   view.Lows(key, n): the lowest prices of the last n days seen, today's included, cheapest first
-- What a day can take is the same for every strategy (opts), so what sets them apart is what they choose:
--   it buys at today's highest lowest price, `depth` of what's listed at most; or with opts.patient at its lowest, a fifth
--   as many (what buying at the best moment of the day would have been worth: how many were listed at it isn't known); it holds of an item what sells in HORIZON days at most, at
--   `share` of the region's units a day; it puts `stake` of the gold in one candidate at most, and `seconds` a day in all.
--   It lists from the next day on at that day's lowest price: `fill` of what's listed sells, the rest loses its deposit
--   and is listed again, for WEEK days at most; then a vendor has it. What's left at the end counts at LEFT of the last price.
-- License: GPL-3.0-or-later.
local Sim = {}

local CUT, DEPOSIT = 0.95, 0.2 -- the auction house's cut, and an 8 hour auction's deposit as a share of a vendor's price
local HORIZON, WEEK, LEFT = 2, 7, 0.8
local GAIN, MARGIN = 2000, 0.1 -- the least a candidate is to make, in copper for all its units and as a share of its cost
Sim.CUT, Sim.WARMUP, Sim.TAIL = CUT, 7, 3 -- (days of history before the first purchase; days at the end with sales only)

local function Sell(ns, itemID)
  local item = ns.Items[itemID]
  return item and not (ns.NoVendor or {})[itemID] and item.v or 0
end
Sim.Sell = Sell

function Sim.View(world, at)
  local view = {}
  local function Reader(field)
    return function(key, back)
      back = back or 0
      assert(back >= 0, "a strategy asked for a day that hasn't come")
      local entry, day = world.prices[key], world.days[at - back]
      return entry and day and entry[field][day] or nil
    end
  end
  view.Low, view.High, view.Listed = Reader("low"), Reader("high"), Reader("listed")
  function view.Lows(key, n)
    local lows = {}
    for back = 0, n - 1 do lows[#lows + 1] = view.Low(key, back) end
    table.sort(lows)
    return lows
  end
  return view
end

function Sim.Run(pick, world, opts)
  local ns, view = world.ns, nil
  local result = { net = 0, days = 0, entries = {}, lots = 0, won = 0, promised = 0, cost = 0, by = {}, held = 0, starts = {} }
  local cash, held, stock, ready, starts = opts.gold, {}, {}, {}, result.starts
  local first, last = Sim.WARMUP, #world.days
  local function Room(item) -- (units a day)
    local region = world.region[item]
    return region and region.perDay * opts.share or 0
  end
  local function Earn(start, copper)
    cash, start.net = cash + copper, start.net + copper
  end
  for at = first, last do
    view = Sim.View(world, at)
    -- What's held, the oldest first.
    local sold = {}
    for i = #held, 1, -1 do if held[i].count <= 0 then table.remove(held, i) end end
    for _, lot in ipairs(held) do
      local price = view.Low(lot.item)
      if price then
        local listed = math.min(lot.count, math.max(0, Room(lot.item) - (sold[lot.item] or 0)))
        local went = listed * opts.fill
        sold[lot.item] = (sold[lot.item] or 0) + listed
        Earn(lot.start, went * price * CUT - (listed - went) * Sell(ns, lot.item) * DEPOSIT)
        lot.count, stock[lot.item], lot.last = lot.count - went, stock[lot.item] - went, price
      end
      lot.days = lot.days + 1
      if at == last or lot.days >= WEEK then
        local each = math.max(Sell(ns, lot.item), at == last and (lot.last or 0) * CUT * LEFT or 0)
        if at == last then result.held = result.held + lot.count * each end
        Earn(lot.start, lot.count * each)
        stock[lot.item], lot.count = stock[lot.item] - lot.count, 0
      end
    end
    -- What to start today.
    if at <= last - Sim.TAIL then
      result.days = result.days + 1
      result.entries[at] = 0
      local seconds, used = opts.seconds, {}
      local Price = opts.patient and view.Low or view.High
      local function Units(c)
        local cost, n = c.vendor or 0, c.most or math.huge
        for key, count in pairs(c.buys) do
          local price, listed = Price(key), view.Listed(key)
          if not (price and listed) then return 0 end
          cost = cost + price * count
          -- (of what has few listed, one is bought: the next one's price isn't known)
          local most = math.max(1, listed * opts.depth / (opts.patient and 5 or 1))
          n = math.min(n, (most - (used[key] or 0)) / count)
        end
        if c.fixed then
          n = math.floor(math.min(n, cash / math.max(1, cost), seconds / math.max(0.01, c.seconds)) + 1e-9)
          return n, cost, c.expect
        end
        local back = 0
        for _, out in ipairs(c.outs) do
          back = back + out.count * out.each * (c.sellTo == "vendor" and 1 or CUT)
          if c.sellTo ~= "vendor" then
            n = math.min(n, math.max(0, Room(out.item) * HORIZON - (stock[out.item] or 0)) / out.count)
          end
        end
        if c.group then n = math.min(n, (ready[c.group] or 0) <= at and 1 or 0) end
        n = math.min(n, cash * opts.stake / math.max(1, cost), seconds / math.max(0.01, c.seconds or 0))
        n = math.floor(n + 1e-9)
        if n < 1 or back - cost < cost * MARGIN or (back - cost) * n < GAIN then return 0 end
        return n, cost, back - cost
      end
      local list = {}
      for i, c in ipairs(pick(view, world, { at = at, cash = cash, stock = stock, patient = opts.patient })) do
        local n, _, gain = Units(c)
        if n > 0 then list[#list + 1] = { c = c, gain = c.fixed and -i or gain * n } end
      end
      table.sort(list, function(a, b) if a.gain ~= b.gain then return a.gain > b.gain end return a.c.name < b.c.name end)
      for _, entry in ipairs(list) do
        local c = entry.c
        local n, cost, gain = Units(c)
        if n > 0 then
          local start = { at = at, net = 0, name = c.name, c = c, n = n }
          starts[#starts + 1] = start
          Earn(start, -cost * n)
          result.promised, result.cost = result.promised + gain * n, result.cost + cost * n
          seconds = seconds - (c.seconds or 0) * n
          for key, count in pairs(c.buys) do used[key] = (used[key] or 0) + count * n end
          if c.group then ready[c.group] = at + c.wait end
          if c.started then c.started() end
          for _, out in ipairs(c.outs) do
            if c.sellTo == "vendor" then
              Earn(start, out.count * n * Sell(ns, out.item))
            else
              held[#held + 1] = { item = out.item, count = out.count * n, days = 0, start = start }
              stock[out.item] = (stock[out.item] or 0) + out.count * n
            end
          end
        end
      end
    end
  end
  for _, start in ipairs(starts) do
    result.net, result.lots = result.net + start.net, result.lots + 1
    if start.net > 0 then result.won = result.won + 1 end
    result.entries[start.at] = result.entries[start.at] + start.net
    result.by[start.name] = (result.by[start.name] or 0) + start.net
  end
  return result
end

-- Buying with a maximum price, the middle one of the week's lowest before: each day's price is that one when it came
-- down to it at some time of the day, and as it was when it didn't. What is planned that day is planned at those prices, so
-- this is what being there at the cheap time is worth, not a limit put on what was planned at the dear one.
function Sim.Limit(world)
  for _, entry in pairs(world.prices) do
    local limited = {}
    for i, day in ipairs(world.days) do
      local lows = {}
      for back = math.max(1, i - 7), i - 1 do lows[#lows + 1] = entry.low[world.days[back]] end
      table.sort(lows)
      local limit = #lows >= 4 and lows[math.ceil(#lows / 2)]
      if limit and entry.high[day] and entry.low[day] <= limit then limited[day] = math.min(entry.high[day], limit) end
    end
    for day, price in pairs(limited) do entry.high[day] = price end
  end
end

-- What the net would have been on other days like these: the days drawn again at random, 2000 times; the 10th and the
-- 90th of 100.
function Sim.Range(result)
  local days, nets, seed = {}, {}, 1
  for _, net in pairs(result.entries) do days[#days + 1] = net end
  table.sort(days)
  if #days == 0 then return 0, 0 end
  for i = 1, 2000 do
    local sum = 0
    for _ = 1, #days do
      seed = (seed * 16807) % 2147483647
      sum = sum + days[seed % #days + 1]
    end
    nets[i] = sum
  end
  table.sort(nets)
  return nets[200], nets[1800]
end

return Sim
