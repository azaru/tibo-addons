-- The lab: which ways of making gold would have made it, on your own auction house. It replays the days Auctionator scanned, each
-- strategy (strategies.lua) deciding every day with what was known by then, and says what each would have left (sim.lua
-- has the rules, the same for all). It only reads the game's folder. Development tool, not part of the addon.
-- From TiboCraftProfit/, with LuaJIT:
--   luajit tools/lab/lab.lua [--gold 200] [--minutes 30] [--share 0.25] [--market "PvP Horde"] [--all] [--advice] [--limit]
--     --gold     what each strategy starts with
--     --minutes  of crafting and disenchanting a day
--     --share    of what sells in a day, the part that would be yours
--     --market   one of Auctionator's, when it has several (the one with most prices)
--     --all      every recipe there is, not only those your characters know
--     --advice   also what What to do itself would have planned each day, for each goal, with all your characters (addon.lua)
--     --character  the one played for it (the last one saved)
--     --limit    planned and bought when prices are down to the middle one of the week's lowest, on the days they came to that
-- The game: $WOW_ADDONS, its AddOns folder, else the Mac's usual one. License: GPL-3.0-or-later.
local HERE = arg[0]:match("^(.*)/[^/]*$") or "."
package.path = HERE .. "/?.lua;" .. package.path
local Read, Sim, Strategies = require("read"), require("sim"), require("strategies")

local opts = { gold = 200, minutes = 30, share = 0.25, depth = 0.05, stake = 0.25 }
do
  local i = 1
  while arg[i] do
    local name = arg[i]:match("^%-%-(%a+)$")
    if name == "all" or name == "advice" or name == "limit" then opts[name] = true
    elseif name == "market" or name == "character" then opts[name], i = arg[i + 1], i + 1
    elseif name and opts[name] and tonumber(arg[i + 1]) then opts[name], i = tonumber(arg[i + 1]), i + 1
    else io.stderr:write("lab: unknown option ", arg[i], "; they are at the top of lab.lua\n") os.exit(2) end
    i = i + 1
  end
end
opts.gold, opts.seconds = opts.gold * 10000, opts.minutes * 60

local ADDONS = (os.getenv("WOW_ADDONS") or "/Applications/World of Warcraft/_forever_/Interface/AddOns"):gsub("/$", "")
local function Newest(name) -- (of the accounts' saved variables)
  local list = io.popen('ls -t "' .. ADDONS .. '"/../../WTF/Account/*/SavedVariables/' .. name .. ".lua 2>/dev/null")
  local path = list:read("*l")
  list:close()
  return path
end

local prices = Newest("Auctionator")
if not prices then io.stderr:write("lab: no Auctionator prices beside ", ADDONS, "\n") os.exit(1) end
local world = { ns = Read.Addon(HERE .. "/../.."), all = opts.all }
world.prices, world.days, world.market = Read.Prices(prices, opts.market)
if opts.limit then Sim.Limit(world) end
local region
world.region, region = Read.Region(ADDONS .. "/TradeSkillMaster_AppHelper/AppData.lua")
if not world.region then io.stderr:write("lab: TradeSkillMaster's desktop app has to be there: it says what sells in a day\n") os.exit(1) end
local saved = Newest("TiboCraftProfit")
world.known = saved and Read.Known(saved) or {}
if opts.advice then
  -- ("PvP Horde" in "Forever-EU" is AHledger's "forever/pvp/horde/eu")
  world.pace = Read.Pace(ADDONS .. "/AHledger/AHledger_Data.lua",
    (region:gsub("%-.*", "") .. "/" .. world.market:gsub(" ", "/") .. "/" .. region:gsub(".*%-", "")):lower())
  local list = io.popen('ls -t "' .. ADDONS .. '"/../../WTF/Account/*/*/"' .. (opts.character or "") .. '"*/SavedVariables/TiboCraftProfit.lua 2>/dev/null')
  local char = list:read("*l")
  list:close()
  if not (saved and char) then io.stderr:write("lab: no saved variables of TiboCraftProfit for that character\n") os.exit(1) end
  local Addon = require("addon")
  for i, goal in ipairs({ "safe", "balanced", "profit" }) do
    table.insert(Strategies.list, i, { "What to do: " .. goal, "the addon's own plan, with that goal and all your characters",
      Addon.Pick(saved, char, { who = "all", goal = goal, rate = 50000, seconds = 1800 }) })
  end
end

local function Gold(copper) return string.format("%.1f", copper / 10000) end
local function Date(day) return os.date("!%Y-%m-%d", 1577836800 + day * 86400) end
local function Say(...) print(string.format(...)) end

Say("Auction house: %s, %d days scanned, %s to %s", world.market, #world.days, Date(world.days[1]), Date(world.days[#world.days]))

-- Your own auctions say how much of what's listed sells.
opts.fill = 0.8
local ledger = Newest("Journalator") and Read.Ledger(Newest("Journalator"), ADDONS .. "/Journalator")
if ledger and #ledger.sold > 0 then
  local sold, back, total, by, names = 0, 0, 0, {}, {}
  for _, e in ipairs(ledger.sold) do
    sold, total = sold + 1, total + e.money
    if not by[e.name] then by[e.name] = 0 names[#names + 1] = e.name end
    by[e.name] = by[e.name] + e.money
  end
  for _ in ipairs(ledger.back) do back = back + 1 end
  opts.fill = sold / (sold + back)
  table.sort(names, function(a, b) if by[a] ~= by[b] then return by[a] > by[b] end return a < b end)
  local top = {}
  for i = 1, math.min(3, #names) do top[i] = string.format("%s %d%%", names[i], by[names[i]] / total * 100 + 0.5) end
  Say("Your auctions: %d sold for %sg, %d came back (%d%% sell). Most of it: %s", sold, Gold(total), back, opts.fill * 100 + 0.5,
    table.concat(top, ", "))
  -- (the day's lowest price is what the lab sells at)
  local ids, got, lowest = {}, 0, 0
  for itemID, item in pairs(world.ns.Items) do ids[item.n] = itemID end
  for _, e in ipairs(ledger.sold) do
    local entry, day = world.prices[ids[e.name]], math.floor((e.t - 1577836800) / 86400)
    local low = entry and (entry.low[day] or entry.low[day - 1])
    if low then got, lowest = got + e.money, lowest + low * e.count end
  end
  if lowest > 0 then Say("They went for %d%% of the day's lowest price; the lab counts on 100%%.", got / lowest * 100 + 0.5) end
end
Say("Each strategy: %sg, %d minutes a day, %d%% of what sells in a day%s", Gold(opts.gold), opts.minutes, opts.share * 100,
  opts.all and ", every recipe" or ", the recipes your characters know")

if #world.days < Sim.WARMUP + Sim.TAIL + 5 then
  Say("Too few days scanned to try anything: %d needed.", Sim.WARMUP + Sim.TAIL + 5)
  os.exit(0)
end

Say("")
Say("%-24s %9s %17s %8s %9s %6s %6s %9s", "Strategy", "Net", "Likely range", "A day", "Promised", "Lots", "Won", "Best hour")
local results = {}
for i, s in ipairs(Strategies.list) do
  local r = Sim.Run(s[3], world, opts)
  opts.patient = true
  local patient = Sim.Run(s[3], world, opts)
  opts.patient = nil
  local low, high = Sim.Range(r)
  results[i] = { s = s, r = r, low = low }
  Say("%-24s %8sg %7sg to %5sg %7sg %8sg %6d %5s%% %8sg", s[1], Gold(r.net), Gold(low), Gold(high),
    Gold(r.net / math.max(1, r.days)), Gold(r.promised), r.lots, r.lots > 0 and math.floor(r.won / r.lots * 100 + 0.5) or "-", Gold(patient.net))
end

Say("")
for _, e in ipairs(results) do
  local names = {}
  for name in pairs(e.r.by) do names[#names + 1] = name end
  table.sort(names, function(a, b) if e.r.by[a] ~= e.r.by[b] then return e.r.by[a] > e.r.by[b] end return a < b end)
  local top = {}
  for i = 1, math.min(4, #names) do top[i] = names[i] .. " " .. Gold(e.r.by[names[i]]) .. "g" end
  local worst = names[#names]
  Say("%s: %s.", e.s[1], e.s[2])
  if top[1] then
    Say("    best: %s%s", table.concat(top, ", "), e.r.by[worst] < 0 and "; worst: " .. worst .. " " .. Gold(e.r.by[worst]) .. "g" or "")
  end
  if e.r.held >= 10000 then Say("    %sg of it not sold yet at the end", Gold(e.r.held)) end
end

Say("")
if opts.all then Say("*: none of your characters knows it. What learning it takes isn't counted.") end
Say("Net: after the cut, deposits and what the materials cost. Likely range: the same days drawn again at random, 8 times in 10.")
Say("Promised: what it counted on making. Best hour: at most, buying at each day's lowest price.")
Say("%d strategies tried on the same %d days: the best of them owes part of its lead to luck. What sells in a day is", #Strategies.list,
  results[1].r.days)
Say("today's figure for every day, and only each item's lowest price is known, not how many were listed at it.")
