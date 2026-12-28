-- Checks the lab on a made-up market whose outcome is worked out by hand: a CBOR value read, no strategy seeing a day to come,
-- what a pick costs and brings, the gold and the cooldowns that limit it. From TiboCraftProfit/:
--   luajit tools/lab/test.lua
-- License: GPL-3.0-or-later.
package.path = (arg[0]:match("^(.*)/[^/]*$") or ".") .. "/?.lua;" .. package.path
local Read, Sim, Strategies = require("read"), require("sim"), require("strategies")

local function Near(got, want, what)
  assert(math.abs(got - want) < 0.01, string.format("%s: %s, not %s", what, tostring(got), tostring(want)))
end

-- { "a": { "2541": 300, "l": -2 }, "b": [ true, 1.5 ] }, the inner map without a length given.
local value = Read.Cbor("\162\97a\191\68" .. "2541\25\1\44\97l\33\255\97b\130\245\249\62\0", 1)
assert(value.a["2541"] == 300 and value.a.l == -2 and value.b[1] == true and value.b[2] == 1.5, "CBOR")

-- 14 days: ore at 100 (80 at its best), a bar at 1000 that falls to 500 on the last four, a cloth made once every 4 days.
local ORE, BAR, CLOTH = 1, 2, 3
local world = { days = {}, prices = {}, known = { [11] = true, [12] = true }, region = { [BAR] = { perDay = 40 }, [CLOTH] = { perDay = 40 } },
  ns = { NoVendor = {}, Disenchant = {}, Conversions = {},
    Items = { [ORE] = { n = "Ore", b = 0, v = 0 }, [BAR] = { n = "Bar", b = 0, v = 100 }, [CLOTH] = { n = "Cloth", b = 0, v = 0 } },
    Recipes = { [11] = { n = "Smelt", p = "Mining", m = { BAR, 1 }, r = { ORE, 2 } },
      [12] = { n = "Weave", p = "Tailoring", m = { CLOTH, 1 }, r = { ORE, 1 }, cd = 345600 },
      [13] = { n = "Unknown", p = "Mining", m = { BAR, 1 }, r = { ORE, 1 } } } } }
for _, item in ipairs({ ORE, BAR, CLOTH }) do world.prices[item] = { low = {}, high = {}, listed = {} } end
for i = 1, 14 do
  local day = 100 + i
  world.days[i] = day
  local function Set(item, low, high)
    local e = world.prices[item]
    e.low[day], e.high[day], e.listed[day] = low, high, 1000
  end
  Set(ORE, 80, 100)
  Set(BAR, i > 10 and 500 or 1000, 1000)
  Set(CLOTH, 5000, 5000)
end

local view = Sim.View(world, 5)
assert(view.Low(ORE) == 80 and view.High(ORE, 4) == 100 and view.Low(ORE, 5) == nil, "the view's days")
assert(not pcall(view.Low, ORE, -1), "a strategy saw tomorrow")

local opts = { gold = 100000, share = 0.25, depth = 0.05, stake = 0.25, seconds = 1e9, fill = 1 }
-- One bar bought for on the first day: 200 of ore, sold the next day at 1000 less the cut.
local function Once(units)
  return function(v)
    return v.Low(ORE, 6) and not v.Low(ORE, 7) and { { name = "Bar", buys = { [ORE] = 2 }, most = units,
      outs = { { item = BAR, count = 1, each = 1000 } } } } or {}
  end
end
local r = Sim.Run(Once(4), world, opts)
Near(r.net, 4 * (950 - 200), "four bars")
Near(r.promised, 4 * (950 - 200), "what they promised")
assert(r.lots == 1 and r.won == 1 and r.days == 5, "its lots and days")
opts.patient = true
Near(Sim.Run(Once(4), world, opts).net, 4 * (950 - 160), "at the day's best price")
opts.patient = nil
-- One sized by who gives it is taken as it comes, whatever it makes, and told so.
local told = 0
local function Fixed(units)
  return function(_, _, state)
    return state.at == Sim.WARMUP and { { name = "Bar", buys = { [ORE] = 20 }, most = units, fixed = true, seconds = 1, expect = -1000,
      outs = { { item = BAR, count = 1, each = 0 } }, started = function() told = told + 1 end } } or {}
  end
end
Near(Sim.Run(Fixed(2), world, opts).net, 2 * (950 - 2000), "a plan that loses")
assert(told == 1, "a plan started")
-- 20 at most (what 10 a day sell in 2 days), 10 sold each day; half of what's listed coming back costs its deposit.
Near(Sim.Run(Once(), world, opts).net, 20 * 750, "what the market takes")
opts.gold = 4000 -- (a quarter of it in one: 5 bars)
Near(Sim.Run(Once(), world, opts).net, 5 * 750, "what the gold pays for")
opts.gold, opts.fill = 100000, 0.5
-- (each: 950 halved each day, 475 from the fifth on; 20 of deposits; the last hundredth left at 380)
Near(Sim.Run(Once(4), world, opts).net, 4 * (831.25 + 55.664 - 19.844 + 2.969 - 200), "auctions that come back")
opts.fill = 1

local by = {}
for _, s in ipairs(Strategies.list) do by[s[1]] = Sim.Run(s[3], world, opts) end
local crafts = by["Craft, low price"]
assert(crafts.by.Smelt and crafts.by.Smelt > 0 and not crafts.by["Unknown*"], "the recipes known")
Near(crafts.by.Weave, 2 * (4750 - 100), "one cloth each four days") -- (days 7 and 11 of the 7 to 11 it buys on)
-- It counts on 1000 on day 10, and sells them at 500: what's promised is over what's made.
assert(crafts.promised > crafts.net, "a price that fell")
world.all = true
world.makers = nil
assert(Sim.Run(Strategies.list[1][3], world, opts).by["Unknown*"], "every recipe")

local low, high = Sim.Range(crafts)
assert(low <= crafts.net and crafts.net <= high, "the likely range")

world.prices[ORE].low[114] = 90
Sim.Limit(world)
local limited = world.prices[ORE].high
assert(limited[101] == 100 and limited[108] == 80 and limited[114] == 100, "a price down to the usual, and one that never came to it")
print("lab: ok")
