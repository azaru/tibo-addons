-- What the lab tries: { name, note, pick (Sim.Run's) }, in the order shown. Add one here to try it; what it may read is
-- its view, and what a day can take is Sim's business, not its own.
-- License: GPL-3.0-or-later.
local Strategies = {}

local CAST, SWITCH = 3, 5 -- seconds a craft or a disenchant takes and picking a recipe: estimates, the data has no cast times
local GONE = 0.7 -- how far under its usual price an item is a bargain to list again

local function Median(sorted, at) return #sorted >= 5 and sorted[math.ceil(#sorted * (at or 0.5))] or nil end

-- What one of an item is counted on to sell for.
local Counts = {
  today = function(view, item) return view.Low(item) end,
  -- (never over today's: a price that has fallen has fallen)
  median = function(view, item)
    local today, usual = view.Low(item), Median(view.Lows(item, 7))
    return today and usual and math.min(today, usual)
  end,
  careful = function(view, item)
    local today, low = view.Low(item), Median(view.Lows(item, 7), 0.25)
    return today and low and math.min(today, low)
  end,
}

-- The cheapest way to have one of each item today: from a vendor, bought, made with a known recipe (without a cooldown) or
-- turned from another, down any chain of them: Unit(item) -> cost, { [price key] = how many }, vendor copper, seconds.
local function Costs(view, world)
  local ns, memo = world.ns, {}
  if not world.makers then
    world.makers = {}
    for spellID, r in pairs(ns.Recipes) do
      if r.m and not r.cd and not r.x and (world.all or world.known[spellID]) then
        world.makers[r.m[1]] = world.makers[r.m[1]] or {}
        table.insert(world.makers[r.m[1]], { r = r.r, gives = r.m[2] })
      end
    end
    for _, c in ipairs(ns.Conversions) do
      world.makers[c[3]] = world.makers[c[3]] or {}
      table.insert(world.makers[c[3]], { r = { c[1], c[2] }, gives = c[4] })
    end
  end
  local Unit
  local function Sum(reagents, gives)
    local cost, buys, vendor, seconds = 0, {}, 0, CAST / gives
    for i = 1, #reagents, 2 do
      local each, parts, coins, time = Unit(reagents[i])
      if not each then return nil end
      local n = reagents[i + 1] / gives
      cost, vendor, seconds = cost + each * n, vendor + coins * n, seconds + time * n
      for key, count in pairs(parts) do buys[key] = (buys[key] or 0) + count * n end
    end
    return cost, buys, vendor, seconds
  end
  function Unit(item)
    local known = memo[item]
    if known == nil then
      memo[item] = false -- (being worked out: a loop of recipes ends here)
      local data, price = ns.Items[item], view.High(item)
      if data and data.vs and data.b > 0 then known = { data.b, {}, data.b, 0 }
      elseif price then known = { price, { [item] = 1 }, 0, 0 } end
      for _, maker in ipairs(world.makers[item] or {}) do
        local cost, buys, vendor, seconds = Sum(maker.r, maker.gives)
        if cost and (not known or cost < known[1]) then known = { cost, buys, vendor, seconds } end
      end
      memo[item] = known or false
    end
    if not known then return nil end
    return known[1], known[2], known[3], known[4]
  end
  return Unit, Sum
end

-- What disenchanting an item gives on average: { [itemID] = { { material, how many } } }.
local function Disenchants(world)
  if not world.gives then
    world.gives = {}
    for _, bracket in pairs(world.ns.Disenchant) do
      local outs = {}
      for i = 1, #bracket.r, 4 do
        outs[#outs + 1] = { bracket.r[i], bracket.r[i + 1] / 100 * (bracket.r[i + 2] + bracket.r[i + 3]) / 2 }
      end
      for _, item in ipairs(bracket.i) do world.gives[item] = outs end
    end
  end
  return world.gives
end

local function Outs(view, list, times, count)
  local outs = {}
  for _, o in ipairs(list or {}) do
    local each = count(view, o[1])
    if not each then return nil end
    outs[#outs + 1] = { item = o[1], count = o[2] * times, each = each }
  end
  return outs[1] and outs
end

local function Crafts(way, count)
  return function(view, world)
    local _, Sum = Costs(view, world)
    local gives, list = Disenchants(world), {}
    for spellID, r in pairs(world.ns.Recipes) do
      if r.m and not r.x and (world.all or world.known[spellID]) then
        local made = way == "disenchant" and gives[r.m[1]] or way == "sell" and { { r.m[1], 1 } }
        local outs = made and Outs(view, made, r.m[2], count)
        if outs then
          local cost, buys, vendor, seconds = Sum(r.r, 1)
          if cost then
            list[#list + 1] = { name = r.n .. (way == "disenchant" and " (disenchanted)" or "")
              .. (world.known[spellID] and "" or "*"), buys = buys, vendor = vendor,
              outs = outs, seconds = seconds + (way == "disenchant" and CAST * r.m[2] or 0) + SWITCH / 10,
              group = r.cd and (r.cg or spellID), wait = r.cd and math.ceil(r.cd / 86400) }
          end
        end
      end
    end
    return list
  end
end

-- Gear from the auction house to disenchant, each at its lowest price.
local function Gear(count)
  return function(view, world)
    local gives, list = Disenchants(world), {}
    if not world.gear then
      world.gear = {}
      for key in pairs(world.prices) do
        local item = tonumber(key) or tonumber(key:match("^gr:(%d+):"))
        if item and gives[item] then world.gear[#world.gear + 1] = { key, item } end
      end
    end
    for _, gear in ipairs(world.gear) do
      local outs = view.High(gear[1]) and Outs(view, gives[gear[2]], 1, count)
      if outs then
        list[#list + 1] = { name = "gear with " .. (world.ns.Items[outs[1].item] or { n = outs[1].item }).n, buys = { [gear[1]] = 1 }, outs = outs,
          seconds = CAST }
      end
    end
    return list
  end
end

local function Convert(count)
  return function(view, world)
    local list = {}
    for _, c in ipairs(world.ns.Conversions) do
      local outs = Outs(view, { { c[3], c[4] } }, 1, count)
      if outs then list[#list + 1] = { name = world.ns.Items[c[3]].n, buys = { [c[1]] = c[2] }, outs = outs, seconds = CAST } end
    end
    return list
  end
end

-- Auctions under what a vendor pays.
local function Vendor(view, world)
  local list = {}
  for itemID, item in pairs(world.ns.Items) do
    if not world.ns.NoVendor[itemID] and item.v > 0 and view.High(itemID) then
      list[#list + 1] = { name = item.n, buys = { [itemID] = 1 }, outs = { { item = itemID, count = 1, each = item.v } },
        sellTo = "vendor", seconds = 0.1 }
    end
  end
  return list
end

-- What fell far under its usual price, to list again at the usual one.
local function Dip(view, world)
  local list = {}
  for itemID, item in pairs(world.ns.Items) do
    local price, usual = view.High(itemID), Median(view.Lows(itemID, 7))
    if price and usual and price <= usual * GONE then
      list[#list + 1] = { name = item.n, buys = { [itemID] = 1 }, outs = { { item = itemID, count = 1, each = usual } }, seconds = 0.1 }
    end
  end
  return list
end

local function All(...)
  local picks = { ... }
  return function(view, world)
    local list = {}
    for _, pick in ipairs(picks) do for _, c in ipairs(pick(view, world)) do list[#list + 1] = c end end
    return list
  end
end

local careful = Counts.careful
Strategies.list = {
  { "Craft, today's price", "ranked by today's margin alone, as a plain list does", Crafts("sell", Counts.today) },
  { "Craft, 7-day price", "the usual price of the week, today's when it's lower", Crafts("sell", Counts.median) },
  { "Craft, low price", "a low price of the week (3 days in 4 were dearer)", Crafts("sell", careful) },
  { "Craft to disenchant", "at a low price of the week", Crafts("disenchant", careful) },
  { "Gear to disenchant", "bought at the auction house, one of each", Gear(careful) },
  { "Essences", "turned into greater or lesser ones", Convert(careful) },
  { "Under a vendor's price", "bought to sell to a vendor", Vendor },
  { "Fallen prices", "30% under the week's, to list again", Dip },
  { "All but the last", "one queue with all of them, at low prices",
    All(Crafts("sell", careful), Crafts("disenchant", careful), Gear(careful), Convert(careful), Vendor) },
}

return Strategies
