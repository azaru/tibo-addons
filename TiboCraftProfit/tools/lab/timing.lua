-- How often each step of the buy or sell scale (ns.Timing, Core.lua) was right on this machine's own price history:
-- every item on every day scanned, its lowest price against the middle one of the 14 days before, and what the middle one of the 7 days after
-- did. Its percentages are Core.lua's TIMING_RIGHT: run it again with more days scanned and copy them there. It only reads
-- the game's folder. Then the same for the days to make a recipe or to wait (ns.CraftTiming; GOOD_RIGHT and WAIT_RIGHT),
-- and for listing what is very cheap for more, and waiting.
-- Development tool, not part of the addon. From TiboCraftProfit/, with LuaJIT:
--   luajit tools/lab/timing.lua
-- The game: $WOW_ADDONS, its AddOns folder, else the Mac's usual one. License: GPL-3.0-or-later.
local HERE = arg[0]:match("^(.*)/[^/]*$") or "."
package.path = HERE .. "/?.lua;" .. package.path
local Read = require("read")

-- As ns.Timing's: the days before and the fewest of them, the least usual price (copper), and the share of it each step
-- ends at.
local BEFORE, LEAST, CHEAP = 14, 5, 100
local ENDS = { 0.95, 1.05, 1.2, 1.6, math.huge }
local NAMES = { "buy", "none", "fair", "good", "best" } -- (the last three, to sell)
local AFTER, AFTER_LEAST = 7, 3 -- the days after, and the fewest of them
local SOLD, MANY = 20, 200 -- sold a day: the fewest for a step, and from where its other percentages count

local ADDONS = (os.getenv("WOW_ADDONS") or "/Applications/World of Warcraft/_forever_/Interface/AddOns"):gsub("/$", "")
local list = io.popen('ls -t "' .. ADDONS .. '"/../../WTF/Account/*/SavedVariables/Auctionator.lua 2>/dev/null')
local path = list:read("*l")
list:close()
if not path then io.stderr:write("timing: no Auctionator prices beside ", ADDONS, "\n") os.exit(1) end
local prices, days, market = Read.Prices(path)
local _, region = Read.Region(ADDONS .. "/TradeSkillMaster_AppHelper/AppData.lua")
-- ("PvP Horde" in "Forever-EU" is AHledger's "forever/pvp/horde/eu")
local pace = region and Read.Pace(ADDONS .. "/AHledger/AHledger_Data.lua",
  (region:gsub("%-.*", "") .. "/" .. market:gsub(" ", "/") .. "/" .. region:gsub(".*%-", "")):lower())
if not pace then io.stderr:write("timing: TradeSkillMaster's desktop app and AHledger have to be there\n") os.exit(1) end

local ns = Read.Addon(HERE .. "/../..")
local scanned, materials = {}, {}
for _, day in ipairs(days) do scanned[day] = true end
for _, recipe in pairs(ns.Recipes) do
  for i = 1, #(recipe.r or {}), 2 do materials[recipe.r[i]] = true end
end
local function Middle(lows, from, to, least)
  local found = {}
  for day = from, to do if scanned[day] and lows[day] then found[#found + 1] = lows[day] end end
  table.sort(found)
  return #found >= least and found[math.ceil(#found / 2)] or nil
end

local cases = {} -- { sold (a day), share (of the usual price), after (the days after's, of that day's), day, material }
for key, entry in pairs(prices) do
  local sold = type(key) == "number" and pace[key]
  for _, day in ipairs(sold and sold >= SOLD and days or {}) do
    local now = entry.low[day]
    local usual = now and Middle(entry.low, day - BEFORE, day - 1, LEAST)
    local after = usual and usual >= CHEAP and Middle(entry.low, day + 1, day + AFTER, AFTER_LEAST)
    if after then
      cases[#cases + 1] = { sold = sold, share = now / usual, after = after / now, day = day, material = materials[key] }
    end
  end
end

local function Report(title, fits)
  print(title)
  for step, name in ipairs(NAMES) do
    local n, right, moved, byDay = 0, 0, {}, {}
    local way = step <= 2 and 1 or -1
    for _, c in ipairs(cases) do
      if (step == 1 or c.share > ENDS[step - 1]) and c.share <= ENDS[step] and fits(c) then
        local hit = (c.after - 1) * way > 0 and 1 or 0
        n, right, moved[n + 1] = n + 1, right + hit, c.after
        local day = byDay[c.day] or { 0, 0 }
        day[1], day[2], byDay[c.day] = day[1] + 1, day[2] + hit, day
      end
    end
    table.sort(moved)
    local worst, best, count = 1, 0, 0
    for _, day in pairs(byDay) do
      worst, best, count = math.min(worst, day[2] / day[1]), math.max(best, day[2] / day[1]), count + 1
    end
    if n > 0 then
      print(string.format("  %-5s %6d cases, %2d days: %s after %3.0f%% of the times (%.0f%% to %.0f%% by day), %+.0f%% in the middle",
        name, n, count, way > 0 and "dearer" or "cheaper", right / n * 100, worst * 100, best * 100,
        (moved[math.ceil(n / 2)] - 1) * 100))
    end
  end
end
print(string.format("%s, %d days scanned", market, #days))
Report("material: a recipe's material", function(c) return c.material end)
Report("many: anything else that sells " .. MANY .. " a day or more", function(c) return not c.material and c.sold >= MANY end)
Report("some: anything else that sells " .. SOLD .. " to " .. MANY .. " a day", function(c) return not c.material and c.sold < MANY end)

-- What is WAIT of its usual price or less, listed RISE over the day's for PATIENCE days: how often the lowest price came to it on
-- one of them, and how often it hadn't and was lower than the day's on the last (Core.lua's WAIT_REACHED and WAIT_LOWER).
-- That it came to it doesn't say yours sold.
local WAIT, RISE, PATIENCE = 0.8, 1.2, 3
do
  local n, reached, lower = 0, 0, 0
  for key, entry in pairs(prices) do
    local lows, sold = entry.low, type(key) == "number" and pace[key]
    for _, day in ipairs(sold and sold >= SOLD and days or {}) do
      local now, usual, known, most = lows[day], Middle(lows, day - BEFORE, day - 1, LEAST), true, 0
      for after = day + 1, day + PATIENCE do
        known = known and scanned[after] and lows[after] ~= nil
        most = math.max(most, lows[after] or 0)
      end
      if now and usual and usual >= CHEAP and now <= usual * WAIT and known then
        local came = most >= now * RISE
        n, reached = n + 1, reached + (came and 1 or 0)
        lower = lower + (not came and lows[day + PATIENCE] < now and 1 or 0)
      end
    end
  end
  print(string.format("to wait: %d%% under its usual price or less\n  %5d cases: it came to %d%% more within %d days %.0f%% of the times; it hadn't and was lower %.0f%%",
    (1 - WAIT) * 100 + 0.5, n, (RISE - 1) * 100 + 0.5, PATIENCE, reached / n * 100, lower / n * 100))
end

-- The recipes that leave MARGIN at the lower of the day's price and the usual one, their materials bought (none made): what
-- making one that day left, sold at the middle price of the SOON days after, against the middle of what one of the AFTER
-- days after left at its own prices; both as a share of the cost.
local MARGIN, CUT, SOON, SOON_LEAST = 0.1, 0.05, 3, 2
local crafts = {} -- { cost (the day's, of the usual one), share (its item's price, of the usual one), now, wait (what each left) }
for _, recipe in pairs(ns.Recipes) do
  local itemID, bought = recipe.m and recipe.m[1], false
  local lows, sold, fixed = prices[itemID] and prices[itemID].low, pace[itemID] or 0, 0
  local takes = {}
  for i = 1, #(recipe.r or {}), 2 do
    local item, each = ns.Items[recipe.r[i]], recipe.r[i + 1] / (recipe.m and recipe.m[2] or 1)
    if item and item.vs and item.b > 0 then fixed = fixed + item.b * each
    else takes[#takes + 1], bought = { low = (prices[recipe.r[i]] or { low = {} }).low, count = each }, true end
  end
  if lows and bought and sold >= SOLD and not recipe.x and not recipe.cd then
    local costs, left = {}, {}
    for _, day in ipairs(days) do
      local cost = fixed
      for _, m in ipairs(takes) do cost = cost and m.low[day] and cost + m.low[day] * m.count end
      costs[day] = cost
      left[day] = cost and lows[day] and lows[day] * (1 - CUT) / cost - 1
    end
    for _, day in ipairs(days) do
      local now, cost = lows[day], costs[day]
      local usual, usualCost = Middle(lows, day - BEFORE, day - 1, LEAST), Middle(costs, day - BEFORE, day - 1, LEAST)
      local soon, wait = Middle(lows, day + 1, day + SOON, SOON_LEAST), Middle(left, day + 1, day + AFTER, AFTER_LEAST)
      if now and cost and usual and usual >= CHEAP and usualCost and soon and wait
        and math.min(now, usual) * (1 - CUT) > cost * (1 + MARGIN) then
        crafts[#crafts + 1] = { cost = cost / usualCost, share = now / usual, now = soon * (1 - CUT) / cost - 1, wait = wait }
      end
    end
  end
end
print("to make: a recipe that leaves " .. MARGIN * 100 .. "% or more")
for _, case in ipairs({
  { "good (materials cheap, item dear)", function(c) return c.cost <= ENDS[1] and c.share > ENDS[2] end },
  { "wait (materials dear)", function(c) return c.cost > ENDS[2] end },
  { "any other day", function(c) return c.cost <= ENDS[2] and not (c.cost <= ENDS[1] and c.share > ENDS[2]) end },
}) do
  local n, now, wait, paid = 0, 0, 0, 0
  for _, c in ipairs(crafts) do
    if case[2](c) then
      n, now, wait = n + 1, now + (c.now > c.wait and 1 or 0), wait + (c.now < c.wait and 1 or 0)
      paid = paid + (c.now > 0 and 1 or 0)
    end
  end
  if n > 0 then
    print(string.format("  %-34s %5d cases: that day left more %.0f%% of the times, waiting %.0f%%; it paid %.0f%%", case[1], n,
      now / n * 100, wait / n * 100, paid / n * 100))
  end
end
