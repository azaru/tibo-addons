-- Development tool, not part of the addon: prints what TiboCraftProfit's logic makes of fixed, made-up prices and saved data
-- (tools/stubs.lua), so a change that should keep the logic as it is can be checked against tools/golden.expected.
-- From TiboCraftProfit/, with LuaJIT:
--   luajit tools/golden.lua | diff -u tools/golden.expected -
--   luajit tools/golden.lua esES > /dev/null   the same in a client's language (Locale.lua): no comparison, but a
--                                               text whose format fails stops it with an error
-- Only the data and logic files are loaded (no windows): TiboHub's surfaces and providers (which read the
-- stand-ins of the other addons), then TiboCraftProfit's Locale, Data/*.lua, Core, Path, Record, Known, Hub,
-- Flow and Advice.
-- License: GPL-3.0-or-later.
local S = dofile("tools/stubs.lua")
local LOCALE = arg[1] or "enUS"
GetLocale = function() return LOCALE end
-- The kit is not loaded here: its language as with nothing chosen, the client's (Locale.lua reads it).
TiboKit = { Language = GetLocale }
for line in io.lines("../TiboHub/TiboHub.toc") do
  if line:match("%.lua$") then assert(loadfile("../TiboHub/" .. line))("TiboHub", {}) end
end
local ns = {}
S.ns = ns
S.Load("", "TiboCraftProfit.toc", "TiboCraftProfit", ns, { ["Locale.lua"] = true, ["Data/Items.lua"] = true,
  ["Data/Recipes.lua"] = true, ["Data/Disenchant.lua"] = true, ["Work.lua"] = true, ["Core.lua"] = true, ["Path.lua"] = true,
  ["Record.lua"] = true, ["Known.lua"] = true, ["Hub.lua"] = true, ["Flow.lua"] = true,
  ["Farm.lua"] = true, ["Trades.lua"] = true, ["Advice.lua"] = true })
S.Setup(ns)
S.Login("TiboCraftProfit")
-- An Auctionator full scan with several auctions of the known recipes' first materials, for batches priced from
-- the market's depth.
do
  local entries = {}
  for k, spellID in ipairs(S.tailoring) do
    local r = ns.Recipes[spellID].r
    if k <= 6 and r[1] and S.Price(r[1]) then
      local low = S.Price(r[1])
      for step = 0, 4 do
        local info = {}
        info[17], info[3], info[10] = r[1], 5 + step, (low + step * math.ceil(low / 4)) * (5 + step)
        table.insert(entries, { replicateInfo = info })
      end
    end
  end
  S.Bus("FullScanComplete", entries)
  S.Drain()
end

local out = {}
local function Line(...) out[#out + 1] = table.concat({ ... }, " ") end

-- string.format("%.<n>f", v), but an exact tie (-4228.65625 to 4 places) rounded away from zero: two LuaJIT builds
-- (Homebrew's, Ubuntu's) break it differently. v is a tie when v * 2^(n+1) is an odd integer; nothing else changes.
local function Fixed(v, n)
  local m = v * 2 ^ (n + 1)
  if m == math.floor(m) and m % 2 == 1 then v = v + (v < 0 and -0.25 or 0.25) * 10 ^ -n end
  return string.format("%." .. n .. "f", v)
end

-- A value as text: integers as they are, other numbers to 4 places (Fixed), strings quoted.
local function V(v)
  if v == nil then return "-" end
  if type(v) == "number" then
    if v == math.huge then return "inf" end
    if v == math.floor(v) and math.abs(v) < 1e15 then return string.format("%d", v) end
    return Fixed(v, 4)
  end
  if type(v) == "string" then return string.format("%q", v) end
  return tostring(v)
end

-- A table's scalar fields and, `depth` levels down, its tables, keys sorted. `skip`: keys left out.
local function Dump(t, indent, depth, skip, seen)
  seen = seen or {}
  if seen[t] then Line(indent .. "<seen>") return end
  seen[t] = true
  for _, k in ipairs(S.Keys(t)) do
    local v = t[k]
    if not (skip and skip[k]) and type(v) ~= "function" then
      if type(v) == "table" then
        if depth > 0 then
          Line(indent .. tostring(k) .. ":")
          Dump(v, indent .. "  ", depth - 1, skip, seen)
        else
          Line(indent .. tostring(k) .. ": <table>")
        end
      else
        Line(indent .. tostring(k) .. " = " .. V(v))
      end
    end
  end
end

local function ByKey(rows)
  local sorted = {}
  for i, e in ipairs(rows) do sorted[i] = e end
  table.sort(sorted, function(a, b) return tostring(a.key) < tostring(b.key) end)
  return sorted
end

local ROW_FIELDS = { "name", "crafts", "cooldownCut", "noBatch", "mostCrafts", "cost", "revenue", "soldTo", "profit", "margin",
  "perHour", "seconds", "short", "stock", "confidence", "color", "known", "canLearn", "crafter", "belowVendor",
  "overUsual", "ahRevenue", "vendorValue", "deValue", "deProfit", "deCan", "enchanting", "deBop" }
local function Rows(title, rows)
  Line("## " .. title .. ": " .. #rows .. " rows")
  for _, e in ipairs(ByKey(rows)) do
    local parts = { V(e.key) }
    for _, field in ipairs(ROW_FIELDS) do
      if e[field] ~= nil then parts[#parts + 1] = field .. "=" .. V(e[field]) end
    end
    if e.missing and #e.missing > 0 then parts[#parts + 1] = "missing=" .. table.concat(e.missing, ",") end
    Line("  " .. table.concat(parts, " "))
  end
  -- The order the window shows them in, by profit.
  local order = {}
  for i, e in ipairs(rows) do order[i] = e end
  ns.SortRows(order, "profit", false)
  local keys = {}
  for i, e in ipairs(order) do keys[i] = tostring(e.key) end
  Line("  by profit: " .. table.concat(keys, " "))
end

local function Lines(title, lines)
  Line("## " .. title)
  for _, line in ipairs(lines or {}) do Line("  " .. line) end
end

Line("# Printed while loading")
for _, line in ipairs(S.printed) do Line("  " .. line) end

Line("# ns.Rank")
local main = ns.MainProfessions(true)
local mainNames = S.Keys(main)
Line("main professions (any character): " .. table.concat(mainNames, ", "))
Rows("known, all professions, Sell: AH, 1 craft", ns.Rank("known", nil, "", "auction", 1))
Rows("known, Sell: Safe, gold to spend 5g", ns.Rank("known", nil, "", "safe", { mode = "spend", amount = 50000 }))
Rows("characters, main professions, Sell: Highest, 5 crafts", ns.Rank("characters", main, "", "highest", 5))
Rows("available, Tailoring, Sell: Vendor, gold to earn 2g", ns.Rank("available", "Tailoring", "", "vendor",
  { mode = "earn", amount = 20000 }))
Rows("favorites, Sell: AH, best batch", ns.Rank("favorites", nil, "", "auction", { mode = "best", amount = 0 }))
Rows("all, Tailoring, search \"linen\", Sell: Disenchant, 1 craft", ns.Rank("all", "Tailoring", "linen", "disenchant", 1))
Rows("known, Sell: Safe disenchant, 2 crafts", ns.Rank("known", nil, "", "desafe", 2))

Line("# ns.Evaluate")
local evaluated = { S.tailoring[1], S.tailoring[3], S.tailoring[7], S.enchanting[2], S.smithing[1] }
for _, spellID in ipairs(evaluated) do
  for _, sellTo in ipairs({ "auction", "vendor", "highest", "safe", "disenchant" }) do
    for _, crafts in ipairs({ 1, 10 }) do
      Line(string.format("## %d %s, %s, %d crafts", spellID, ns.Recipes[spellID].n, sellTo, crafts))
      Dump(ns.Evaluate(spellID, sellTo, crafts), "  ", 3, { recipe = true })
    end
  end
end

Line("# ns.BreakdownLines")
for _, spellID in ipairs(evaluated) do
  Lines(spellID .. " default", ns.BreakdownLines(spellID))
  Lines(spellID .. " safe, 5 crafts", ns.BreakdownLines(spellID, "safe", 5))
  Lines(spellID .. " disenchant, 3 crafts", ns.BreakdownLines(spellID, "disenchant", 3))
end

Line("# ns.DisenchantDeals")
for _, search in ipairs({ "", "linen" }) do
  local rows, tooHigh = ns.DisenchantDeals(search)
  Line("## search \"" .. search .. "\": " .. #rows .. " rows, " .. tooHigh .. " need more skill")
  for _, e in ipairs(ByKey(rows)) do
    Line(string.format("  %s %s cost=%s deValue=%s profit=%s skill=%s gives=%s", e.key, V(e.name), V(e.cost),
      V(e.deValue), V(e.profit), V(e.skill), V(e.gives)))
  end
  if search == "" then
    for k = 1, math.min(2, #rows) do
      Lines("lines " .. ByKey(rows)[k].key, ns.DetailLines(ns.DisenchantDetails(ByKey(rows)[k].itemID)))
    end
  end
end

-- The What to do view: each goal's order, for this character and all, then with a most to spend; the steps of the
-- first of each kind and crafter.
-- What to do's steps in one list, under each character's title (left out with `bare`).
local function AdviceRows(e, bare)
  local rows = {}
  for _, section in ipairs(ns.AdviceSteps(e)) do
    if not bare then rows[#rows + 1] = { section.title } end
    for _, step in ipairs(section.rows) do rows[#rows + 1] = step end
  end
  return rows
end
-- (the ways that take no profession, and recipes to learn, have tests of their own at the end: "Every way")
local function Advised(opts)
  opts.off = opts.off or {}
  for _, kind in ipairs({ "learn", "flip", "convert", "goods", "have", "farm", "bid", "goal" }) do opts.off[kind] = true end
  return ns.Advice(opts)
end
Line("# ns.Advice")
ns.SetEarning(true) -- as the view does, for the best batches
do
  local shown = {}
  for _, who in ipairs({ "me", "all" }) do
    for _, goal in ipairs(ns.AdviceGoals) do
      for _, max in ipairs({ false, 5000 }) do
        local list, info = Advised({ who = who, goal = goal[1], max = max or nil })
        Line("## " .. who .. ", " .. goal[1] .. (max and ", at most " .. max or "") .. ": " .. #list .. " rows, waiting "
          .. info.waiting)
        for i, e in ipairs(list) do
          if i <= 6 then
            Line("  " .. e.kind, V(e.key), V(e.name), "crafts=" .. V(e.crafts), "cost=" .. V(e.cost), "profit="
              .. V(e.profit), "chance=" .. V(e.chance), "loss=" .. V(e.loss), "expected=" .. V(e.expected),
              "confidence=" .. V(e.confidence), "guess=" .. V(e.guess), "usual=" .. V(e.usual), "doubt=" .. V(e.doubt), "crafter="
              .. V(e.crafter), "who=" .. V(e.who))
          end
          local kind = e.kind .. " " .. (e.crafter or "")
          if not shown[kind] then
            shown[kind] = true
            local verdict = ns.AdviceVerdict(e)
            Line("  steps of " .. V(e.name) .. " (" .. kind .. "): " .. verdict.tone, V(verdict.text), V(verdict.reason))
            for _, step in ipairs(AdviceRows(e)) do Line("    ", V(step[1]), V(step[2]), V(step[3])) end
          end
        end
      end
    end
  end
end

-- With sales data that says everything sells and prices at which these pay: crafts from materials made on the
-- way, one with a cooldown; it and two transmutes share that cooldown, so one of the three is listed, and none while
-- it isn't over; a price over the usual. Then an item that binds on pickup, which nobody can both make and disenchant.
do
  local evidence, usualPrice, api, char = ns.SellEvidence, ns.UsualPrice, Auctionator.API.v1, TiboCraftProfitCharDB
  local price, disenchants, known, skills = api.GetAuctionPriceByItemID, ns.WhoDisenchants, char.known, char.skills
  local ARCANITE, WATER_TO_AIR, CONVERTER, LEGGINGS = 17187, 17562, 19815, 2668
  local prices = { [12360] = 400000, [12359] = 5000, [12363] = 200000, [7080] = 50000, [7082] = 150000,
    [14227] = 10000, [16006] = 900000, [2770] = 50, [3576] = 50, [2840] = 400, [2841] = 900, [2865] = 9000 }
  ns.SellEvidence = function() return { { kind = "house", source = "Test", chance = 0.9, text = "sells fast" } } end
  ns.UsualPrice = function(id)
    if id == 16006 then return 900000, {}, 7 end
    if id ~= 7082 then return usualPrice(id) end
  end
  api.GetAuctionPriceByItemID = function(who, id) return prices[id] or price(who, id) end
  local age = api.GetAuctionAgeByItemID
  api.GetAuctionAgeByItemID = function(who, id) return id == 16006 and 0 or age(who, id) end -- (the converter)
  char.known = { Alchemy = { [ARCANITE] = true, [WATER_TO_AIR] = true }, Engineering = { [CONVERTER] = true },
    Blacksmithing = { [LEGGINGS] = true }, Mining = { [2657] = true, [2659] = true } }
  char.skills = { Alchemy = 300, Engineering = 300, Blacksmithing = 150, Mining = 150 }
  local _, key = ns.Cooldown(ARCANITE)
  for _, case in ipairs({ { "safe", 0 }, { "balanced", 0 }, { "balanced", 7200 } }) do
    local goal, left = case[1], case[2]
    char.cooldowns = { [key] = left > 0 and time() + left or 0 }
    ns.ClearCraftsCache()
    local list, info = Advised({ who = "me", goal = goal })
    Line("## " .. goal .. ", everything sells, cooldown " .. left .. " s: waiting " .. info.waiting)
    for _, e in ipairs(list) do
      if e.kind ~= "resell" then
        Line("  " .. e.kind, V(e.name), "crafts=" .. V(e.crafts), "cost=" .. V(e.cost), "profit=" .. V(e.profit),
          "confidence=" .. V(e.confidence), "usual=" .. V(e.usual))
        if left == 0 then
          for _, step in ipairs(AdviceRows(e)) do Line("    ", V(step[1]), V(step[2]), V(step[3])) end
        end
      end
    end
  end
  -- On how many of the days before the last scanned the converter would have paid: its price over what it buys costs on
  -- `paying` of them, under it on the others; too few days say nothing.
  char.cooldowns = { [key] = 0 }
  local lows = ns.DailyLows
  for _, case in ipairs({ { 10, 10 }, { 7, 10 }, { 5, 10 }, { 1, 10 }, { 0, 4 } }) do
    local paying, days = case[1], case[2]
    ns.DailyLows = function(id)
      local list = {}
      for day = 1, days + 1 do -- (the last one is today's: not counted)
        list[day] = id ~= 16006 and (prices[id] or price("", id)) or (day <= paying or day > days) and 900000 or 1000
      end
      return list, days + 1
    end
    for _, goal in ipairs({ "safe", "balanced" }) do
      ns.ClearCraftsCache()
      local found = "not listed"
      for _, e in ipairs(ns.Advice({ who = "me", goal = goal, search = ns.Recipes[CONVERTER].n })) do
        if e.key == CONVERTER then
          found = V(e.paid) .. " of " .. V(e.days) .. " doubt=" .. V(e.doubt)
          if goal == "balanced" and paying == 7 then found = found .. " " .. ns.AdviceVerdict(e).reason end
        end
      end
      Line("## paid " .. paying .. " of the " .. days .. " days before, " .. goal .. ": " .. found)
    end
  end
  ns.DailyLows = lows
  -- What the converter sells for over the region, in parts of its price here: one far under it makes it doubtful.
  local regionPrice = ns.RegionPrice
  for _, part in ipairs({ 1, 2.9, 3.1 }) do
    ns.RegionPrice = function(id) if id == 16006 then return 900000 / part, "Region" end end
    ns.ClearCraftsCache()
    for _, e in ipairs(ns.Advice({ who = "me", goal = "balanced", search = ns.Recipes[CONVERTER].n })) do
      if e.key == CONVERTER then
        local steps = ns.AdviceSteps(e)
        steps = steps[#steps].rows
        Line("## the region pays " .. part .. " times less: doubt=" .. V(e.doubt) .. " " .. V(steps[#steps][3]))
      end
    end
  end
  ns.RegionPrice = regionPrice
  -- All your characters in one chain: the ore smelted by one, the bronze by another and the leggings by a third; the
  -- bar for the converter transmuted by the one whose cooldown is over;
  -- nothing that binds on pickup changes hands.
  local characters = TiboCraftProfitDB.characters["Testrealm-Alliance"]
  char.known = { Alchemy = { [ARCANITE] = true }, Engineering = { [CONVERTER] = true }, Mining = { [2657] = true } }
  char.cooldowns = { [key] = time() + 7200 }
  local binds = ns.BindsOnPickup
  for _, case in ipairs({ { 0 }, { 3600 }, { 0, true } }) do
    local left, bound = case[1], case[2]
    ns.BindsOnPickup = function(itemID) return bound and itemID == 2841 end
    characters.Thirdalt = { skills = { Mining = 150, Alchemy = 300 }, cooldowns = { [key] = time() + left },
      known = { Mining = { [2659] = true }, Alchemy = { [ARCANITE] = true } } }
    ns.ClearCraftsCache()
    local list, info = Advised({ who = "all", goal = "balanced" })
    Line("## three characters, the other's cooldown " .. left .. " s" .. (bound and ", bronze binds" or "") .. ": waiting "
      .. info.waiting)
    for _, e in ipairs(list) do
      if e.key == LEGGINGS or e.key == CONVERTER or e.key == ARCANITE then
        Line("  " .. V(e.name), "cost=" .. V(e.cost), "profit=" .. V(e.profit), table.concat(e.path, " > "))
        for _, step in ipairs(AdviceRows(e)) do Line("    ", V(step[1]), V(step[2]), V(step[3])) end
        for _, alert in ipairs(ns.PlanAll(ns.RecipeDetails, e.key, e.sellTo, e.crafts).alerts) do Line("    alert", alert) end
        for _, id in ipairs(e.cooldowns or {}) do
          Line("    cast by", V(e.casters[id]), V((ns.CooldownState(id, e.casters[id]))))
        end
      end
    end
  end
  Line("  after it: planAll " .. V(ns.planAll) .. ", Smelt Bronze " .. V(ns.CanMake(2659)))
  characters.Thirdalt, ns.BindsOnPickup = nil, binds
  char.known, char.skills, char.cooldowns = known, skills, {}
  -- Dust got by disenchanting, for another character's helm: from auctions; from a craft when there are none; bought
  -- when disenchanting is switched off. And for an oil, bought: the auction it would take makes more by itself.
  local HELM, OIL, DUST, deals = 1252250, 25124, 10940, ns.DisenchantDeals
  local smithing = characters.Altone.known.Blacksmithing
  local BRACERS = 2671 -- what there is to make and disenchant for dust
  local knew, knewBracers = smithing[HELM], smithing[BRACERS]
  smithing[HELM], smithing[BRACERS], prices[DUST], prices[2841], prices[250501] = true, true, 1500, 200, 60000
  prices[20744], prices[17034], prices[3371] = 4000, 20, 20
  local knownBefore, skillsBefore = char.known, char.skills
  ns.BindsOnPickup = function() return false end
  for _, case in ipairs({ "auctions", "no auctions", "a third enchants", "safest", "switched off" }) do
    local third = case == "a third enchants"
    characters.Thirdalt = third and { skills = { Enchanting = 200 }, known = { Enchanting = { [OIL] = true } } } or nil
    char.known = { Tailoring = {}, Enchanting = not third and { [OIL] = true } or nil }
    char.skills = third and {} or skillsBefore
    ns.DisenchantDeals = case == "no auctions" and function() return {} end or deals
    TiboCraftProfitDB.showDisenchant = case ~= "switched off"
    ns.ClearCraftsCache()
    local bought = {}
    Line("## dust for a helm and an oil, " .. case)
    for _, e in ipairs(Advised({ who = "all", goal = case == "safest" and "safe" or "profit" })) do
      if e.kind == "deal" then bought[#bought + 1] = e.name end
      if e.key == HELM or e.key == OIL then
        Line("  " .. V(e.name), "extracted=" .. V(e.extracted), "crafts=" .. V(e.crafts), "cost=" .. V(e.cost),
          "profit=" .. V(e.profit), "seconds=" .. V(e.seconds), table.concat(e.path, " > "))
        for _, step in ipairs(AdviceRows(e)) do Line("    ", V(step[1]), V(step[2]), V(step[3])) end
        local details = ns.AsAdvised(e, ns.RecipeDetails, e.key, e.sellTo, e.crafts)
        for _, section in ipairs(details.sections) do
          if section.title:find("Materials", 1, true) then
            Line("    " .. section.title)
            for _, row in ipairs(section.rows) do Line("     ", V(row[1]), V(row[2])) end
          end
        end
      end
    end
    Line("  auctions to disenchant and sell: " .. table.concat(bought, ", "), "after it " .. V(ns.planDisenchant))
  end
  -- How many of something that sells 50 a day, with 21 listed, and with no sales data.
  local pace, sells = ns.Pace, nil
  ns.Pace = function(id, yours)
    if id ~= 20744 then return pace(id, yours) end
    return sells and { listed = 21, perDay = sells, yours = yours or 1, days = (21 + (yours or 1)) / sells } or nil
  end
  for _, goal in ipairs({ "safe", "balanced", "profit" }) do
    for _, known in ipairs({ true, false }) do
      sells = known and 50 or nil
      ns.ClearCraftsCache()
      for _, e in ipairs(Advised({ who = "me", goal = goal, search = ns.Recipes[OIL].n })) do
        if e.key == OIL then
          Line("## an oil selling " .. V(sells) .. " a day, " .. goal .. ": crafts=" .. e.crafts)
        end
      end
    end
  end
  local region = ns.RegionPerDay
  sells, ns.RegionPerDay = 50, function() return 8, "Region" end
  ns.ClearCraftsCache()
  for _, e in ipairs(Advised({ who = "me", goal = "balanced", search = ns.Recipes[OIL].n })) do
    if e.key == OIL then
      local steps = AdviceRows(e, true)
      Line("## an oil selling 50 a day, 8 over the region: crafts=" .. e.crafts, V(steps[#steps][3]))
    end
  end
  sells, ns.RegionPerDay = nil, function() return 40, "Region" end
  ns.ClearCraftsCache()
  for _, e in ipairs(Advised({ who = "me", goal = "balanced", search = ns.Recipes[OIL].n })) do
    if e.key == OIL then Line("## an oil selling - a day, 40 over the region: crafts=" .. e.crafts) end
  end
  -- Safest leaves out a craft whose cooldown isn't known.
  local cooldown, state = ns.Cooldown, ns.CooldownState
  sells, ns.RegionPerDay = 50, region
  ns.Cooldown = function(id) if id == OIL then return 86400, "oil" end return cooldown(id) end
  for _, known in ipairs({ true, false }) do
    ns.CooldownState = function(id, who) if id == OIL then return known and "ready" or nil end return state(id, who) end
    for _, goal in ipairs({ "safe", "balanced" }) do
      ns.ClearCraftsCache()
      local found = "left out"
      for _, e in ipairs(Advised({ who = "me", goal = goal, search = ns.Recipes[OIL].n })) do
        if e.key == OIL then found = "listed" end
      end
      Line("## an oil with its cooldown " .. (known and "ready" or "not known") .. ", " .. goal .. ": " .. found)
    end
  end
  ns.Cooldown, ns.CooldownState = cooldown, state
  ns.Pace, ns.RegionPerDay = pace, region
  -- The limits: an hour's worth, the longest time (batches cut to it), the least on average, Confidence and kinds off.
  ns.ClearCraftsCache()
  for _, case in ipairs({ { "none" }, { "20s an hour", rate = 2000 }, { "1g an hour", rate = 10000 }, { "3 s, no recipes to resell", seconds = 3, off = { resell = true } },
      { "15s on average", least = 1500 }, { "Confidence 5", sure = 5 },
      { "no recipes to resell", off = { resell = true } } }) do
    local rows, info = Advised({ who = "all", goal = "balanced", rate = case.rate, seconds = case.seconds,
      least = case.least, sure = case.sure, off = case.off })
    Line(string.format("## limits, %s: %d rows, %d left out", case[1], #rows, info.limited))
    for i = 1, math.min(3, #rows) do
      local e = rows[i]
      Line(string.format("  %s %s x%s", e.kind, V(e.name), V(e.crafts)), "expected=" .. V(e.expected),
        "worth=" .. V(e.worth), "hourly=" .. V(e.hourly), "seconds=" .. V(e.seconds))
    end
  end
  -- A recipe its vendor has few of, by what your visits saw.
  local visits, resale = TiboCraftProfitDB.vendorVisits, nil
  for _, e in ipairs((ns.VendorRecipes())) do
    if e.vendor and e.vendor.npc and (not resale or e.itemID < resale.itemID) then resale = e end
  end
  local id, npc, DAY = resale.itemID, resale.vendor.npc, 86400
  local vendors = ns.RecipeVendors
  ns.RecipeVendors = function(itemID) -- (that vendor alone)
    local list = {}
    for _, v in ipairs(vendors(itemID)) do if v.npc == npc then list[#list + 1] = v end end
    return list
  end
  for _, case in ipairs({ { "never visited" }, { "there an hour ago", 3600, 1, 1, 1 }, { "there 3 of 4 visits", DAY, 1, 3, 4 },
      { "sold out an hour ago", 3600, nil, 3, 4 }, { "sold out a day ago, 3 of 4 visits", DAY, nil, 3, 4 } }) do
    TiboCraftProfitDB.vendorVisits = case[2] and { [npc] = { seen = time() - case[2], has = case[3] and { [id] = 1 },
      counted = time() - case[2], visits = case[5], had = { [id] = case[4] } } } or {}
    local found = "left out"
    for _, e in ipairs(Advised({ who = "me", goal = "profit", search = resale.name })) do
      if e.itemID == id and e.kind == "resell" then
        found = "stocked=" .. V(e.stocked) .. " of the rest=" .. V(e.expected / (e.chance * e.profit - (1 - e.chance) * e.loss))
          .. " " .. AdviceRows(e, true)[1][3]
      end
    end
    Line("## " .. V(resale.name) .. ", " .. case[1] .. ": " .. found)
  end
  ns.RecipeVendors = vendors
  TiboCraftProfitDB.vendorVisits = { [npc] = { seen = 1, has = { [id] = 1 } } } -- (from before visits were counted)
  S.Visit(npc, { id, resale.cost, 1 })
  S.Visit(npc, { id, resale.cost, 1 }) -- (within the hour: the same visit)
  TiboCraftProfitDB.vendorVisits[npc].counted = time() - 7200
  S.Visit(npc, { 159, 5, -1 })
  Line("## visits counted: " .. table.concat({ ns.VendorOdds(npc, id) }, " of "))
  GetMerchantFilter, LE_LOOT_FILTER_ALL = function() return 2 end, 1 -- (a filtered list: what's missing says nothing)
  TiboCraftProfitDB.vendorVisits[npc].counted = time() - 7200
  S.Visit(npc, { 159, 5, -1 }, { id, resale.cost, 1 })
  Line("## filtered: " .. table.concat({ ns.VendorOdds(npc, id) }, " of "), V(ns.VendorStock(npc, id)), V(ns.VendorStock(npc, 1)),
    ns.lastVendor)
  -- One the addon can change: the recipe hidden by the filter is read, and the filter put back. Each change fires
  -- MERCHANT_UPDATE, at once and once more later, which must not go on for ever.
  local filter, later, items = 2, 0, GetMerchantNumItems
  GetMerchantFilter = function() return filter end
  SetMerchantFilter = function(to) filter, later = to, later + 1 S.Fire("MERCHANT_UPDATE") end
  GetMerchantNumItems = function() return filter == 1 and items() or math.min(items(), 1) end
  local function Open(name, ...)
    later = 0
    TiboCraftProfitDB.vendorVisits[npc] = nil
    local fire = S.Fire
    S.Fire = function(event) -- (the vendor's window is still open for the later updates)
      fire(event)
      if event ~= "MERCHANT_SHOW" then return end
      local rounds = 0
      while later > 0 and rounds < 50 do later, rounds = later - 1, rounds + 1 fire("MERCHANT_UPDATE") end
      Line("## " .. name .. ": filter " .. V(filter) .. ", " .. (rounds < 50 and "it ends" or "it never ends"),
        table.concat({ ns.VendorOdds(npc, id) }, " of "), ns.lastVendor)
    end
    local ok = pcall(S.Visit, npc, ...)
    S.Fire = fire
    if not ok then Line("## " .. name .. ": an error, filter " .. V(filter)) end
  end
  Open("filter, the recipe hidden by it", { 159, 5, -1 }, { id, resale.cost, 1 })
  Open("filter, sold out", { 159, 5, -1 }, { 160, 5, -1 })
  Open("filter, an item never loaded", { 159, 5, -1 }, { 160, nil, -1 })
  local alert = ns.AlertRecipes
  ns.AlertRecipes = function() error("made up") end
  Open("filter, the scan fails", { 159, 5, -1 })
  ns.AlertRecipes = alert
  GetMerchantNumItems, SetMerchantFilter = items, nil
  GetMerchantFilter, LE_LOOT_FILTER_ALL = nil, nil
  TiboCraftProfitDB.vendorVisits = visits
  smithing[HELM], smithing[BRACERS], ns.DisenchantDeals, ns.BindsOnPickup, TiboCraftProfitDB.showDisenchant = knew, knewBracers, deals, binds, nil
  characters.Thirdalt, char.known, char.skills = nil, knownBefore, skillsBefore

  ns.WhoDisenchants = function() return false, 1, nil, true end
  ns.ClearCraftsCache()
  local others = 0
  for _, e in ipairs(Advised({ who = "all", goal = "profit" })) do
    if e.kind == "disenchant" and not e.known then others = others + 1 end
  end
  Line("## another character's crafts that bind on pickup, to disenchant: " .. others)
  ns.SellEvidence, ns.UsualPrice, ns.WhoDisenchants = evidence, usualPrice, disenchants
  api.GetAuctionPriceByItemID, api.GetAuctionAgeByItemID = price, age
  ns.ClearCraftsCache()
end
ns.SetEarning(false)

Line("# ns.Flow")
-- The client's own name for Cured Light Hide, as a Spanish client gives it: a sale's mail names it so
-- (tools/stubs.lua). Only a client in another language asks the game for its names.
local locale = LOCALE
LOCALE = "esES"
S.localNames[4231] = "Piel ligera curada"
-- Cured Light Hide crafted three days ago, cast three times 40 s apart: the first two make one entry, the third
-- comes 80 s after that entry's first cast. Then one written off, a day ago.
local clock, flowLog = time, TiboCraftProfitDB.flow["Testrealm-Alliance"]
for k = 0, 2 do
  time = function(t) return t and clock(t) or S.NOW - 3 * 86400 + 40 * k end
  S.Fire("UNIT_SPELLCAST_SUCCEEDED", "player", nil, 3816)
end
time = function(t) return t and clock(t) or S.NOW - 86400 + 100 end
Line("write-off recorded: " .. V(ns.FlowWriteOff(4231, 1)) .. ", of none: " .. V(ns.FlowWriteOff(4231, 0)))
time = clock
for i = #flowLog - 2, #flowLog do
  local e = flowLog[i]
  Line(string.format("  logged t=%s f=%s s=%s w=%s n=%s", V(e.t), V(e.f), V(e.s), V(e.w), V(e.n)))
end
-- A row as one line, for the runs after the first.
local function FlowRow(row)
  local parts = { row.key }
  for _, field in ipairs({ "sold", "got", "vendorSold", "unknown", "cost", "profit", "deposits", "writtenOff", "lost",
    "stock", "stockCost", "avgCost", "stockValue", "minPrice" }) do
    if row[field] ~= nil and row[field] ~= 0 then parts[#parts + 1] = field .. "=" .. V(row[field]) end
  end
  Line("  " .. table.concat(parts, " "))
end
-- The totals, then each row (whole, or one line each with `short`); fails unless the rows add up to the totals, an
-- item's kinds to its row, and its row's average cost and lowest price to its stock.
local function FlowDump(flow, short)
  Dump(flow, "  ", 0)
  local sums = { got = 0, unknown = 0, cost = 0, profit = 0, deposits = 0, lost = 0, held = 0, heldValue = 0 }
  for _, row in ipairs(ByKey(flow.rows)) do
    if short then
      FlowRow(row)
    else
      Line("## " .. row.key)
      Dump(row, "  ", 0, { sales = true, kinds = true, lastSold = true, lastReturned = true })
      for _, last in ipairs({ "lastSold", "lastReturned" }) do
        local e = row[last]
        if e then Line(string.format("  %s t=%s price=%s n=%s how=%s", last, V(e.t), V(e.price), V(e.n), V(e.how))) end
      end
      for _, k in ipairs(row.kinds) do
        Line(string.format("  kind %s stock=%s stockCost=%s sold=%s got=%s cost=%s profit=%s", k.kind, V(k.stock),
          V(k.stockCost), V(k.sold), V(k.got), V(k.cost), V(k.profit)))
        for _, s in ipairs(k.sources) do Line(string.format("    source %d x%d", s.itemID, s.n)) end
      end
      for _, s in ipairs(row.sales) do
        Line(string.format("  sale t=%s n=%s money=%s cost=%s vendor=%s", V(s.t), V(s.n), V(s.money), V(s.cost),
          V(s.vendor)))
      end
      Lines("lines", ns.DetailLines(ns.FlowDetails(row, flow.days)))
    end
    local stock, stockCost, sold, got = 0, 0, 0, 0
    for _, k in ipairs(row.kinds) do
      stock, stockCost, sold, got = stock + k.stock, stockCost + k.stockCost, sold + k.sold, got + k.got
    end
    assert(stock == row.stock and math.abs(stockCost - row.stockCost) < 1e-6 and sold == row.sold
      and math.abs(got - row.got) < 1e-6, "flow kinds don't add up to " .. row.key)
    if row.avgCost then
      assert(math.abs(row.avgCost * row.stock - row.stockCost) < 1e-6, "flow avgCost of " .. row.key)
      assert(not row.minPrice or row.minPrice * 0.95 >= row.avgCost - 1e-6
        and (row.minPrice - 1) * 0.95 < row.avgCost, "flow minPrice of " .. row.key)
    end
    sums.got, sums.deposits, sums.lost = sums.got + row.got, sums.deposits + row.deposits, sums.lost + row.lost
    sums.held, sums.heldValue = sums.held + row.stockCost, sums.heldValue + (row.stockValue or 0)
    if row.profit then sums.cost, sums.profit = sums.cost + row.cost, sums.profit + row.profit end
    sums.unknown = sums.unknown + row.unknown
  end
  for key, sum in pairs(sums) do
    assert(math.abs(sum - flow[key]) < 1e-6, "flow rows don't add up to " .. key .. ": " .. sum .. " " .. flow[key])
  end
  assert(math.abs(flow.net - (flow.profit - flow.deposits - flow.used - flow.lost)) < 1e-6, "flow net")
end
local function Untracked(title, opts)
  Line("## ns.FlowUntracked, " .. title)
  for _, item in ipairs(ns.FlowUntracked(opts)) do
    Line(string.format("  id=%s %s bought=%d spent=%s sold=%d got=%s out=%s", V(item.id), V(item.name), item.bought,
      V(item.spent), item.sold, V(item.got), V(item.out)))
  end
end
local flow = ns.Flow()
FlowDump(flow)
Line("kept: " .. V(ns.Flow() == flow))
Line("## the last 2 days")
FlowDump(ns.Flow({ days = 2 }), true)
Untracked("since recording began")
Untracked("the last 2 days", { days = 2 })
-- Light Hide out of the flow (its purchase, sale and return ignored; the crafts take it at its price then), the
-- pattern in (its purchase and sale counted).
ns.FlowMark(783, false)
ns.FlowMark(252851, true)
Line("## marked: Light Hide " .. V(ns.FlowMarked(783)) .. ", the pattern " .. V(ns.FlowMarked(252851)) ..
  ", Salt " .. V(ns.FlowMarked(4289)))
local marked = ns.Flow()
Line("dropped on marking: " .. V(marked ~= flow))
FlowDump(marked, true)
Untracked("marked")
ns.FlowMark(783, nil)
ns.FlowMark(252851, nil)
Line("marks cleared: " .. V(TiboCraftProfitDB.flowMarks))
-- An hour ago, Light Hide posted with no buyout and cancelled: its last return stays the one with a price. And one
-- more Earthroot bought, so its 6 cost 190c each, whose lowest price not to lose is exactly 200c. Taken out after.
local added = {}
local function Add(section, e)
  e.source = { realm = "Testrealm", faction = "Alliance", character = "Tester" }
  table.insert(S.journal[section], e)
  added[#added + 1] = { section, e }
end
Add("Posting", { time = S.NOW - 3600, itemName = "Piel ligera", itemLink = "item:783", count = 1, deposit = 10 })
Add("Failures", { time = S.NOW - 3500, itemName = "Piel ligera", itemLink = "item:783", count = 1,
  failedType = "cancelled" })
Add("Invoices", { time = S.NOW - 3600, invoiceType = "buyer", itemName = ns.Items[2449].n, itemLink = "item:2449",
  count = 1, value = 440 })
ns.FlowChanged()
Line("## no buyout, an exact lowest price")
for _, row in ipairs(ByKey(ns.Flow().rows)) do
  if row.itemID == 783 or row.itemID == 2449 then
    FlowRow(row)
    local back = row.lastReturned
    Line(string.format("    lastReturned t=%s price=%s how=%s", V(back and back.t), V(back and back.price),
      V(back and back.how)))
  end
end
for _, a in ipairs(added) do
  for i, e in ipairs(S.journal[a[1]]) do if e == a[2] then table.remove(S.journal[a[1]], i) break end end
end
ns.FlowChanged()
ns.Flow() -- kept, until the integration switch below drops it
S.localNames[4231] = nil
LOCALE = locale

Line("# ns.Path")
local path, why = ns.Path()
if path then
  Line("title: " .. path.title)
  for _, step in ipairs(path.steps) do
    Line(string.format("  %s %d-%d %s%s", step.profession, step.from, step.to, step.what, step.train and " (train)" or ""))
    for _, detail in ipairs(step.details) do Line("    " .. detail) end
  end
  Lines("notes", path.notes)
else
  Line("none: " .. tostring(why))
end

Line("# Without the optional addons (switched off in Options)")
TiboCraftProfitDB.off = { AHledger = true, Journalator = true, SkillUpForever = true }
ns.IntegrationChanged()
Rows("known, Sell: AH, 3 crafts", ns.Rank("known", nil, "", "auction", 3))
Lines(S.tailoring[1] .. " default", ns.BreakdownLines(S.tailoring[1]))
Line("flow source: " .. V(ns.Flow().source))
TiboCraftProfitDB.off = nil
ns.IntegrationChanged()

Line("# Shopping lists")
for _, list in ipairs({ { S.tailoring[1], 3 }, { S.tailoring[2], 2, true }, { S.enchanting[2], 4 } }) do
  local said = ns.CreateShoppingList(list[1], list[2], list[3])
  Lines(string.format("%s, %d crafts%s", ns.Recipes[list[1]].n, list[2], list[3] and ", disenchant" or ""),
    S.lists.TiboCraftProfit)
  for _, line in ipairs(said) do Line("  said: " .. line) end
end

for _, name in ipairs({ "Profit: Old", "TiboCraftProfit: Old", "My herbs", "SkillUp: Tester: Tailoring" }) do
  S.lists[name] = {}
end
Lines("its own, to delete", ns.OwnLists())
ns.DeleteOwnLists()
Lines("left", Auctionator.Shopping.ListManager.Names())

Line("# Item searches (material scan)")
Line("can scan, auction house closed: " .. V(ns.CanScanMaterials()))
S.Fire("AUCTION_HOUSE_SHOW")
Line("can scan, auction house open: " .. V(ns.CanScanMaterials()))
local scanned = { S.tailoring[1], S.tailoring[2], S.tailoring[4] }
ns.ScanMaterials(scanned)
local done, total = ns.MaterialScanProgress()
Line("progress after the first search: " .. V(done) .. " " .. V(total))
S.Drain()
Line("searched: " .. table.concat(S.searches, ", ") .. "; progress: " .. V(ns.MaterialScanProgress()) ..
  "; materials kept: " .. ns.MarketCount())
for _, itemID in ipairs(S.searches) do
  Line(string.format("  %d listed=%s", itemID, V(ns.Listed(itemID))))
end
Rows("known, Sell: AH, 12 crafts, after the searches", ns.Rank("known", nil, "", "auction", 12))
Lines(scanned[1] .. " default, 12 crafts", ns.BreakdownLines(scanned[1], "auction", 12))
S.Fire("AUCTION_HOUSE_CLOSED")
Line("can scan, auction house closed again: " .. V(ns.CanScanMaterials()))

-- The Legacy perks, read from a stand-in for the character's Legacy professions tree (1187): a reading changes the
-- yield of a Cooking craft and a vendor's price; no answer keeps the last reading; a node of another size is not read.
Line("# Legacy perks")
local cooking, vendorItem
for spellID, recipe in pairs(ns.Recipes) do
  if recipe.p == "Cooking" and recipe.m and not recipe.x and (not cooking or spellID < cooking) then cooking = spellID end
end
for itemID, item in pairs(ns.Items) do
  if item.vs and item.b >= 100 and (not vendorItem or itemID < vendorItem) then vendorItem = itemID end
end
local nodes = {}
local function Perks(label)
  local changed = ns.ReadLegacy()
  Line(string.format("%s: changed %s, Master Chef %d, Bartering %d; %d makes %s; %d costs %s", label, V(changed),
    ns.MasterChefRanks(), ns.BarteringRanks(), cooking, V(ns.Yield(ns.Recipes[cooking])), vendorItem,
    V(ns.BuyPrice(vendorItem))))
end
Perks("no C_Traits")
C_Traits = {
  GetConfigIDByTreeID = function(tree) return tree == 1187 and 9 or nil end,
  GetNodeInfo = function(config, node) return config == 9 and nodes[node] or nil end,
}
nodes[110289], nodes[110286] = { activeRank = 3, maxRanks = 5 }, { activeRank = 2, maxRanks = 2 }
Perks("Master Chef 3, Bartering 2")
nodes[110289], nodes[110286] = nil, nil
Perks("no answer")
nodes[110289], nodes[110286] = { activeRank = 1, maxRanks = 3 }, { activeRank = 0, maxRanks = 2 }
Perks("Master Chef a 3-rank node, Bartering 0")
nodes[110289] = { activeRank = 0, maxRanks = 5 }
S.Fire("TRAIT_CONFIG_UPDATED")
Perks("Master Chef 0, read on the event")
-- Other ranks tried (Options): they win while on, a reading meanwhile is kept apart, off goes back to the ones read.
-- /tcp debug keeps saying the ranks read, and those tried beside them.
local function Tried(label)
  local changed = ns.ReadLegacy()
  local try, read = TiboCraftProfitCharDB.legacyTry or {}, TiboCraftProfitCharDB.legacy or {}
  Line(string.format("%s: changed %s; trying %s (Master Chef %s, Bartering %s), read Master Chef %s, Bartering %s; " ..
    "used Master Chef %d, Bartering %d; %d makes %s; %d costs %s", label, V(changed), V(ns.TryingPerks()),
    V(try.masterChef), V(try.bartering), V(read.masterChef), V(read.bartering), ns.MasterChefRanks(),
    ns.BarteringRanks(), cooking, V(ns.Yield(ns.Recipes[cooking])), vendorItem, V(ns.BuyPrice(vendorItem))))
end
local function DebugPerks()
  local show, text = ns.ShowText, nil
  ns.ShowText = function(_, _, shown) text = shown end
  SlashCmdList.TIBOCRAFTPROFIT("debug")
  ns.ShowText = show
  for line in text:gmatch("[^\n]+") do if line:find("^Legacy perks") then Line("  debug: " .. line) end end
end
-- The Cooking recipe's details say Master Chef's rank, and whether it's tried.
local function ChefLine()
  for _, line in ipairs(ns.BreakdownLines(cooking, "auction", 1)) do
    if line:find("Master Chef") then Line("  details: " .. line) end
  end
end
nodes[110289], nodes[110286] = { activeRank = 2, maxRanks = 5 }, { activeRank = 1, maxRanks = 2 }
Tried("read Master Chef 2, Bartering 1, nothing tried")
ns.TryPerks(true)
Tried("trying, no rank picked")
ns.SetPerkTry("masterChef", 5)
ns.SetPerkTry("bartering", 0)
Tried("trying Master Chef 5, Bartering 0")
DebugPerks()
ChefLine()
ns.SetPerkTry("masterChef", 9)
ns.SetPerkTry("bartering", -1)
ns.SetPerkTry("unknown", 1)
Tried("ranks out of bounds")
nodes[110289], nodes[110286] = { activeRank = 3, maxRanks = 5 }, { activeRank = 2, maxRanks = 2 }
Tried("read Master Chef 3, Bartering 2 while trying")
ns.TryPerks(false)
Tried("off")
DebugPerks()
ChefLine()
ns.TryPerks(true)
Tried("on again")
ns.TryPerks(false)
TiboCraftProfitCharDB.legacyTry = nil
nodes[110289], nodes[110286] = { activeRank = 0, maxRanks = 5 }, { activeRank = 0, maxRanks = 2 }
Tried("off, read 0")
C_Traits = nil

Line("# ns.VendorRecipes")
-- The rows (the first 12), each with the vendor it names when that isn't the first (row=) and where its usual price
-- is from when that's the sales addon (from=).
local function Resell(title, search)
  local rows, otherFaction, lacking = ns.VendorRecipes(search)
  Line("## " .. title .. ": " .. #rows .. " rows, " .. otherFaction .. " only the other faction's, " .. lacking
    .. " lacking the reputation")
  for k = 1, math.min(12, #rows) do
    local e, sellers = ByKey(rows)[k], {}
    for i, v in ipairs(e.vendors) do
      sellers[i] = string.format("%s (%s, usable %s, stock %s)", v.name, ns.VendorPlace(v) or "-", V(v.usable),
        V(v.stock))
    end
    Line(string.format("  %s %s cost=%s today=%s age=%s usual=%s days=%s profit=%s%s%s: %s", e.key, V(e.name),
      V(e.cost), V(e.today), V(e.age), V(e.usual), V(e.days), V(e.profit),
      e.vendor ~= e.vendors[1] and " row=" .. e.vendor.name or "", e.usualFrom == "sales" and " from=sales" or "",
      table.concat(sellers, "; ")))
  end
  return ByKey(rows)
end
-- Whether recipe item `itemID` is listed.
local function Listed(rows, itemID)
  for _, e in ipairs(rows) do if e.itemID == itemID then return "listed" end end
  return "not listed"
end
-- SkillUp's stand-in names one vendor for every recipe; the sales addon's usual price is shown further down.
TiboCraftProfitDB.off = { SkillUpForever = true, AHledger = true }
ns.IntegrationChanged()
local resell = Resell("never visited")
for _, e in ipairs(resell) do -- the details of the first vendors have few of, by a vendor not visited yet
  if e.vendor.npc and e.vendor.stock == nil and ns.VendorSupply(e.itemID) == "limited" then
    Lines("lines " .. e.key .. ", few and not visited", ns.DetailLines(ns.VendorRecipeDetails(e.itemID)))
    break
  end
end
Resell("search by zone", "felwood")
Resell("search by a vendor that isn't the first", "old dun")
Resell("search by a vendor of the other faction only", "horg bee")
TiboCraftProfitDB.maxResaleAge = 1
Resell("auction prices seen at most a day ago", nil)
TiboCraftProfitDB.maxResaleAge = nil
-- Reputation: Thorium Brotherhood (Honored) for one formula; the character's standing read by the older calls, then by
-- C_Reputation's, then not known (not in the list).
local THORIUM = 20733
GetNumFactions = function() return 2 end
GetFactionInfo = function(i) return ({ "Argent Dawn", "Thorium Brotherhood" })[i], "", ({ 8, 5 })[i] end
local rows, _, lacking = ns.VendorRecipes()
Line(string.format("reputation Friendly: %s, %d lacking", Listed(rows, THORIUM), lacking))
Lines("lines item:" .. THORIUM, ns.DetailLines(ns.VendorRecipeDetails(THORIUM)))
GetNumFactions, GetFactionInfo = nil, nil
C_Reputation = { GetNumFactions = function() return 1 end,
  GetFactionDataByIndex = function() return { name = "Thorium Brotherhood", reaction = 6 } end }
rows, _, lacking = ns.VendorRecipes()
Line(string.format("reputation Honored: %s, %d lacking", Listed(rows, THORIUM), lacking))
Lines("lines item:" .. THORIUM, ns.DetailLines(ns.VendorRecipeDetails(THORIUM)))
C_Reputation.GetFactionDataByIndex = function() return { name = "Argent Dawn", reaction = 4 } end
rows, _, lacking = ns.VendorRecipes()
Line(string.format("reputation not known: %s, %d lacking", Listed(rows, THORIUM), lacking))
C_Reputation = nil
-- A visit to the vendor of each kind: one of the items with no limit, one limited, the rest not listed; then the same
-- with an item the game hasn't loaded, which says nothing of what's missing.
local at = {}
for _, e in ipairs(resell) do
  local npc = e.vendors[1].npc
  if npc then at[npc] = at[npc] or {} table.insert(at[npc], e) end
end
for _, npc in ipairs(S.Keys(at)) do
  local e = at[npc]
  S.Visit(npc, { e[1].itemID, e[1].cost, npc == 101 and 2 or -1 }, { 159, 5, -1 })
end
S.Visit(105, { nil, nil, nil })
resell = Resell("after a visit to each")
local shown = {}
for _, e in ipairs(resell) do -- the details of the first with each kind of stock, limited, none, no limit, unknown
  local stock = V(e.vendors[1].stock)
  if not shown[stock] then Lines("lines " .. e.key, ns.DetailLines(ns.VendorRecipeDetails(e.itemID))) end
  shown[stock] = true
end
-- Marked on the map: a place on one, a zone that takes no mark, and in combat.
local marks = {}
for _, e in ipairs(resell) do
  local v = ns.VendorStop(e.vendors)
  local map = v and v.map
  local kind = v and v.name or "no place to mark"
  if not marks[kind] then
    marks[kind] = true
    S.pins = {}
    local pinned = ns.PinVendor(e.itemID)
    Line(string.format("pin %s: %s, map %s: %s | %s", e.key, kind, V(map), table.concat(S.pins, ", "), V(pinned)))
    local fighting = InCombatLockdown
    InCombatLockdown = function() return true end
    S.pins = {}
    pinned = ns.PinVendor(e.itemID)
    InCombatLockdown = fighting
    Line("  in combat: " .. #S.pins .. " | " .. V(pinned))
  end
end
-- Trips and the route through every vendor with a place: the quickest order (below, of a line of stops out of order).
local said
local stops = {}
for _, e in ipairs(resell) do table.insert(stops, e.stop) end
for _, why in ipairs({ "combat", false, "loading" }) do -- the last: what was asked stays
  S.travel.why = why or nil
  ns.ReadTrips(stops, function() end)
  S.Drain()
  local trips = {}
  for i, npc in ipairs({ 101, 102, 103 }) do trips[i] = V(ns.Trip({ npc = npc })) end
  Line("trips (" .. V(why) .. "): " .. table.concat(trips, ", "))
end
for _, travel in ipairs({ { why = "combat" }, { why = "unavailable" }, { off = true }, { why = "unreachable" }, { why = "invalid" },
  {} }) do
  S.travel, said, S.routes = travel, {}, {}
  local done = 0
  ns.StartVendorRoute(resell, function(lines) done, said = done + 1, lines end)
  S.Drain()
  assert(done == 1 and not ns.PlanningRoute(), "the route didn't end")
  Lines("route", said)
  for _, route in ipairs(S.routes) do Line("  " .. route) end
end
do -- eleven vendors, in a line but out of order: the tenth last, the eleventh left out
  local far, order = {}, { 5, 1, 9, 3, 7, 2, 10, 4, 8, 6, 11 }
  for i, at10 in ipairs(order) do
    far[i] = { name = "r" .. at10, cost = 1, profit = 1,
      stop = { npc = 1000 + at10, name = "n" .. at10, map = 1413, x = 50 + at10, y = 50,
        vendor = { zone = "The Barrens" } } }
  end
  ns.StartVendorRoute(far, function(lines) said = lines end)
  S.Drain()
  Lines("ten stops", said)
end
-- The alert at a vendor: one line a recipe and visit, nothing of what's sold out, worth little or of no recipe.
RaidWarningFrame, ChatTypeInfo = {}, {}
RaidNotice_AddMessage = function(_, text) said[#said + 1] = text end
local function Alert(title, has)
  said = {}
  ns.NewVendorVisit()
  ns.AlertRecipes(has)
  ns.AlertRecipes(has)
  Line("alert, " .. title .. ": " .. table.concat(said, " / "))
end
local one, two = resell[1].itemID, resell[2].itemID
Alert("limited and no limit", { [one] = 2, [two] = true })
Alert("sold out", { [one] = 0 })
TiboCraftProfitDB.minResale = 1000
Alert("under the least profit", { [one] = 2 })
TiboCraftProfitDB.minResale, TiboCraftProfitDB.vendorAlert = nil, false
Alert("off", { [one] = 2 })
TiboCraftProfitDB.vendorAlert = nil
RaidWarningFrame, ChatTypeInfo, RaidNotice_AddMessage = nil, nil, nil
-- The usual price is kept until the price addon says its prices changed.
local history = Auctionator.Database.db[tostring(one)].h
Auctionator.Database.db[tostring(one)].h = { ["300"] = 1 }
for _, line in ipairs(ns.DetailLines(ns.VendorRecipeDetails(one))) do
  if line:find("^Usual") then Line("  before: " .. line) end
end
S.dbUpdate()
for _, line in ipairs(ns.DetailLines(ns.VendorRecipeDetails(one))) do
  if line:find("^Usual") then Line("  after it says so: " .. line) end
end
Auctionator.Database.db[tostring(one)].h = history
S.dbUpdate()
-- A recipe item the data has no vendor's price for, at the price a vendor's window showed (Record.lua).
local SCARLET = 238316
local function Priced(lines)
  for _, line in ipairs(lines) do if line:find("^Vendor price") then return "priced" end end
  return "not priced"
end
Line("no vendor's price in the data, none recorded: " .. Priced(ns.DetailLines(ns.VendorRecipeDetails(SCARLET))))
S.Visit(999, { SCARLET, 500, -1 })
Lines("lines item:" .. SCARLET .. ", after a vendor showed it for 5s", ns.DetailLines(ns.VendorRecipeDetails(SCARLET)))
-- With the sales addon: its median as the usual price, and how fast it sells.
TiboCraftProfitDB.off = { SkillUpForever = true }
ns.IntegrationChanged()
resell = Resell("with the sales addon")
Lines("lines " .. resell[1].key, ns.DetailLines(ns.VendorRecipeDetails(resell[1].itemID)))
-- One it has no sales of (none listed has none, making less): Auctionator's usual price.
Lines("lines item:728, no sales", ns.DetailLines(ns.VendorRecipeDetails(728)))
TiboCraftProfitDB.off = { SkillUpForever = true, QuestieDB = true, AHledger = true }
ns.IntegrationChanged()
resell = Resell("without the NPC database")
Lines("lines " .. resell[1].key, ns.DetailLines(ns.VendorRecipeDetails(resell[1].itemID)))
TiboCraftProfitDB.off = nil
ns.IntegrationChanged()

-- Recipes with a cooldown (Data/Recipes.lua's cd and cg): the transmutes share one (group 310), Iron to Gold and
-- Mithril to Truesilver have one each. Known for this part only, with recipes that take what they make: Massive Iron
-- Axe (4 Gold Bars), Inlaid Mithril Cylinder (a Gold Bar and a Truesilver Bar), Robe of the Archmage (8 Essence of
-- Fire, Air, Earth and Water) and Enchant Weapon - Spell Power (4 Essence of Fire, Water and Air; no item made).
Line("# Cooldowns")
local known = TiboCraftProfitCharDB.known
local WATER_TO_AIR, AIR_TO_FIRE, AXE, CYLINDER, ROBE, ENCHANT = 17562, 17559, 3498, 11454, 18457, 22749
known.Alchemy = { [17561] = true, [WATER_TO_AIR] = true, [AIR_TO_FIRE] = true, [11479] = true, [11480] = true }
known.Blacksmithing = { [AXE] = true, [CYLINDER] = true }
known.Tailoring[ROBE], known.Enchanting[ENCHANT] = true, true
ns.ClearCraftsCache()
for _, spellID in ipairs({ WATER_TO_AIR, 11479, 25146, 18560, 1317279, AXE }) do
  local seconds, key = ns.Cooldown(spellID)
  Line(spellID, ns.Recipes[spellID].n, V(seconds), V(key), seconds and ns.CooldownText(seconds) or "-")
end
-- One craft at most, whatever Batch is set to; no gold per hour.
Rows("known Alchemy, 5 crafts", ns.Rank("known", "Alchemy", "", "auction", 5))
Rows("known Alchemy, 1 craft", ns.Rank("known", "Alchemy", "", "auction", 1))
Rows("known Alchemy, gold to spend 5g", ns.Rank("known", "Alchemy", "", "auction", { mode = "spend", amount = 50000 }))
Rows("known Alchemy, gold to earn 2g", ns.Rank("known", "Alchemy", "", "auction", { mode = "earn", amount = 20000 }))
Rows("known Alchemy, gold to earn 5s", ns.Rank("known", "Alchemy", "", "auction", { mode = "earn", amount = 500 }))
Rows("known Alchemy, best batch", ns.Rank("known", "Alchemy", "", "auction", { mode = "best", amount = 0 }))
Lines(WATER_TO_AIR .. " default", ns.BreakdownLines(WATER_TO_AIR))
-- The cooldown alert: its own (Iron to Gold); a shared one, the best use of it of those known that make a profit
-- (Water to Air), beaten (Air to Fire), losing (Earth to Water), and the only one known (nothing compared).
local function Best(title)
  for _, spellID in ipairs({ WATER_TO_AIR, AIR_TO_FIRE, 17561, 11479 }) do
    local best, perDay = ns.CooldownBest(spellID, "auction")
    local each = {}
    for id, copper in pairs(perDay) do each[#each + 1] = id .. "=" .. Fixed(copper, 1) end
    table.sort(each)
    Line(title, "CooldownBest", spellID, V(best), table.concat(each, " "))
  end
end
local function Alerts(spellID)
  Line("## alerts", spellID, ns.Recipes[spellID].n)
  for _, alert in ipairs(ns.RecipeDetails(spellID, "auction", 1).alerts) do Line(" ", alert) end
end
Best("known Alchemy")
-- Profit a day of cooldown (the Cooldowns tab's A day, and CooldownBest's): 1g a craft; none without a cooldown or a
-- profit.
for _, spellID in ipairs({ WATER_TO_AIR, 11479, 25146, 18560, AXE }) do
  local perDay = ns.CooldownPerDay(spellID, 10000)
  Line("CooldownPerDay", spellID, perDay and Fixed(perDay, 1) or "nil",
    V(ns.CooldownPerDay(spellID, nil)))
end
-- The set to make together (the Cooldowns tab's marks): Water to Air, the best of the shared one (Air to Fire beaten,
-- Earth to Water losing), and those of their own that make a profit (Iron to Gold, Mithril to Truesilver).
local function Set(title)
  local set, total = ns.CooldownSet("auction")
  local each = {}
  for id, copper in pairs(set) do each[#each + 1] = id .. "=" .. Fixed(copper, 1) end
  table.sort(each)
  Line(title, "CooldownSet", table.concat(each, " "), "total=" .. Fixed(total, 1))
end
Set("known Alchemy")
for _, spellID in ipairs({ 11479, WATER_TO_AIR, AIR_TO_FIRE, 17561 }) do
  Line("profit at one craft", spellID, V(ns.Evaluate(spellID, "auction", 1).profit))
end
for _, spellID in ipairs({ 11479, WATER_TO_AIR, AIR_TO_FIRE, 17561 }) do Alerts(spellID) end
known.Alchemy = { [WATER_TO_AIR] = true }
Best("only Water to Air")
Alerts(WATER_TO_AIR)
known.Alchemy = { [17561] = true, [WATER_TO_AIR] = true, [AIR_TO_FIRE] = true, [11479] = true, [11480] = true }
-- As a material: one cast in the craft or the batch, the rest bought, and no other material of the same group cast.
local function Tree(node, indent)
  Line(string.format("%s%d x%s cost=%s%s%s%s", indent, node.itemID, V(node.count), V(node.cost),
    node.spellID and string.format(" made by %d x%d", node.spellID, node.times) or "",
    node.rest and " rest=" .. V(node.rest) or "", node.bought and " (the rest, bought)" or ""))
  for _, child in ipairs(node.children or {}) do Tree(child, indent .. "  ") end
end
-- Stormshroud Pants: Essence of Water first, whose transmute (from Earth) is dearer than buying it, so that option is
-- dropped and the group stays free for its Essence of Air. Goblin Rocket Helmet: a Goblin Construction Helmet made,
-- whose 4 Elemental Fire are one transmute (3) and one bought, a level down.
local PANTS, HELMET = 19067, 12758
known.Leatherworking, known.Engineering = { [PANTS] = true }, { [12718] = true, [HELMET] = true }
known.Alchemy[25146], known.Alchemy[11456] = true, true -- Transmute: Elemental Fire, Goblin Rocket Fuel
for _, spellID in ipairs({ AXE, CYLINDER, ROBE, PANTS, HELMET }) do
  for _, crafts in ipairs({ 1, 3 }) do
    local batch = ns.Batch(spellID, crafts)
    local buys = {}
    for _, m in ipairs(batch.auction) do buys[#buys + 1] = m.itemID .. "x" .. m.count end
    Line(string.format("## %d %s, %d crafts: cost=%s seconds=%s auction %s", spellID, ns.Recipes[spellID].n, crafts,
      V(batch.cost), V(batch.seconds), table.concat(buys, " ")))
    for _, node in ipairs(batch.nodes) do Tree(node, "  ") end
  end
end
Rows("known Blacksmithing, 3 crafts", ns.Rank("known", "Blacksmithing", "", "auction", 3))
Lines(AXE .. " default, 3 crafts", ns.BreakdownLines(AXE, "auction", 3))
Lines(HELMET .. " default", ns.BreakdownLines(HELMET))
for _, spellID in ipairs({ AXE, PANTS, ENCHANT }) do
  Line(string.format("## %d %s, one craft", spellID, ns.Recipes[spellID].n))
  Dump(ns.Evaluate(spellID, "auction", 1).reagents, "  ", 1)
end
Lines(ENCHANT .. " default", ns.BreakdownLines(ENCHANT))
-- Per item: Air to Fire's Essence of Air bought (not transmuted from Water: the same group); a Gold Bar in the tooltip.
Line("craft cost: Air to Fire " .. V(TiboHub.CraftCost.Recipe(AIR_TO_FIRE)) .. ", Massive Iron Axe "
  .. V(TiboHub.CraftCost.Recipe(AXE)) .. ", Inlaid Mithril Cylinder " .. V(TiboHub.CraftCost.Recipe(CYLINDER)))
local info = ns.CraftInfo(ns.Recipes[AXE].m[1])
local parts = {}
for _, r in ipairs(info.reagents) do parts[#parts + 1] = r.itemID .. "x" .. r.count .. "@" .. V(r.price) end
Line("craft info: Massive Iron Axe cost " .. V(info.cost) .. ": " .. table.concat(parts, " "))
-- Whether a cooldown is ready: Delicate Arcanite Converter, its Arcanite Bar transmuted. Not known; read from the
-- profession window (a stand-in) as waiting, secret (what was kept stays) and ready; cast, which a window still
-- saying ready doesn't undo at once; over. The transmutes share it.
do
  local CONVERTER, ARCANITE = 19815, 17187
  known.Alchemy[ARCANITE], known.Engineering[CONVERTER] = true, true
  local api, auctionPrice = Auctionator.API.v1, Auctionator.API.v1.GetAuctionPriceByItemID
  api.GetAuctionPriceByItemID = function(who, id) -- the bar dearer than transmuting it
    return ({ [12360] = 400000, [12359] = 5000, [12363] = 200000, [14227] = 20000, [16006] = 500000 })[id]
      or auctionPrice(who, id)
  end
  ns.ClearCraftsCache()
  local function State(title)
    Line("cooldown state", title, V((ns.CooldownState(ARCANITE))), V(select(2, ns.CooldownState(ARCANITE))),
      "Water to Air", V((ns.CooldownState(WATER_TO_AIR))))
  end
  Line("uses", table.concat(ns.Evaluate(CONVERTER, "auction", 1).cooldowns or {}, " "))
  State("not known")
  local left, secret, before = 7200, false, { C_TradeSkillUI, issecretvalue, time }
  issecretvalue = function(value) return secret and value == left end
  C_TradeSkillUI = {
    GetAllRecipeIDs = function() return { ARCANITE, WATER_TO_AIR } end,
    GetRecipeInfo = function() return { learned = true } end,
    GetBaseProfessionInfo = function() return { professionName = "Alchemy", professionID = 171, skillLevel = 300 } end,
    GetRecipeCooldown = function(spellID) if spellID == ARCANITE then return left, false, 0, 0 end end,
  }
  Alerts(CONVERTER)
  S.Fire("TRADE_SKILL_SHOW")
  State("read, 2 h left")
  local e = ns.Evaluate(CONVERTER, "auction", 1) -- the bar bought; the hub's cost still the transmute's
  Line("waiting for", table.concat(e.waitingFor or {}, " "), "uses", V(e.cooldowns), "cost", V(e.cost), "hub",
    V(TiboHub.CraftCost.Recipe(CONVERTER)))
  for _, line in ipairs(ns.CooldownDebug()) do Line("debug", line) end
  Alerts(CONVERTER)
  left, secret = 60, true
  S.Fire("TRADE_SKILL_SHOW")
  State("secret")
  left, secret = nil, false
  S.Fire("TRADE_SKILL_SHOW")
  State("read, ready")
  Alerts(CONVERTER)
  S.Fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast", ARCANITE)
  State("cast")
  S.Fire("TRADE_SKILL_SHOW")
  State("cast, window still ready")
  local now = time() + 169201
  time = function(t) return t and before[3](t) or now end
  State("over")
  C_TradeSkillUI, issecretvalue, time = before[1], before[2], before[3]
  api.GetAuctionPriceByItemID = auctionPrice
  TiboCraftProfitCharDB.cooldowns, TiboCraftProfitCharDB.skills.Alchemy = {}, nil
end
known.Alchemy, known.Blacksmithing, known.Tailoring[ROBE], known.Enchanting[ENCHANT] = nil, nil, nil, nil
known.Leatherworking, known.Engineering = nil, nil
ns.ClearCraftsCache()

-- What to do's plan, when what the first recipes make sells: what little gold pays for together, each goal's.
do
  local chance, money, lows = ns.SellChance, GetMoney, ns.DailyLows
  ns.SellChance = function(_, _, why) table.insert(why, "sells") return 0.9 end
  ns.DailyLows = function(id)
    local days, price = {}, ns.AuctionPrice(id)
    for day = 1, price and 14 or 0 do days[day] = price * (0.8 + day % 5 / 10) end
    return days, 14
  end
  Line("# What to do's plan")
  for _, gold in ipairs({ 5000, 40000 }) do
    GetMoney = function() return gold end
    for _, goal in ipairs(ns.AdviceGoals) do
      ns.ClearCraftsCache()
      local list, info = Advised({ who = "all", goal = goal[1] })
      local plan, sold, over = info.plan, {}, ""
      Line("## " .. goal[1] .. ", with " .. gold .. ": " .. plan.count .. " of " .. #list .. ", cost=" .. V(plan.cost)
        .. " expected=" .. V(plan.expected) .. " seconds=" .. V(plan.seconds))
      for _, e in ipairs(list) do
        if e.plan then
          local item, count = e.saleItem, e.saleCount
          if not item then item, count = ns.SaleItem({ soldTo = e.soldTo, recipe = ns.Recipes[e.spellID] }, e.crafts) end
          sold[item] = (sold[item] or 0) + count
          Line("  " .. e.kind, V(e.name), "crafts=" .. V(e.crafts), "cost=" .. V(e.cost), "expected=" .. V(e.expected),
            "sells " .. V(count) .. " " .. ns.ItemName(item), e.bought and "after what the others buy" or "")
          if e.soldTo ~= "vendor" and sold[item] > ns.SalesRoom(item, e.size or { share = 1, blind = 5 }) + 1 then over = over .. " " .. item end
        end
      end
      Line("  the gold is enough: " .. V(plan.cost <= gold) .. ", sold over what sells:" .. (over == "" and " none" or over))
    end
  end
  -- Two crafts that disenchant into the same dust are one batch: no bigger a share of the region's day than the first was
  -- counted to sell.
  local region, api, DUST = ns.RegionPerDay, Auctionator.API.v1, 10940
  local price = api.GetAuctionPriceByItemID
  ns.RegionPerDay = function(id) return id == DUST and 16 or nil end
  api.GetAuctionPriceByItemID = function(who, id) return id == DUST and 1500 or price(who, id) end
  ns.ClearCraftsCache()
  local share = { rows = 0, dust = 0, sells = 1 }
  for _, e in ipairs((Advised({ who = "all", goal = "profit" }))) do
    local item, count = e.saleItem, e.saleCount
    if e.plan and not item then item, count = ns.SaleItem({ soldTo = e.soldTo, recipe = ns.Recipes[e.spellID] }, e.crafts) end
    if e.plan and item == DUST then
      share.rows, share.dust, share.sells = share.rows + 1, share.dust + count, math.min(share.sells, e.sells)
    end
  end
  Line("## the same dust from " .. share.rows .. " rows: " .. V(share.dust) .. " of 16 a day over the region, counted to sell " .. V(share.sells))
  -- What your characters have listed or sold today of it takes its room: the more of it, the fewer more to make.
  local yours, listed = ns.YourAuctions, ns.YoursToday
  ns.YourAuctions = function() return { posted = { { left = 3, t = time() - 60 }, { left = 0, t = time() - 60 }, { left = 9, t = time() - 90000 } },
    sales = { { n = 4, t = time() - 3600 }, { n = 50, t = time() - 90000 } } } end
  Line("## listed now or sold today: " .. V(ns.YoursToday(DUST)))
  ns.YourAuctions = yours
  ns.RegionPerDay = function(id) return id == DUST and 40 or nil end
  for _, n in ipairs({ 0, 2, 9, 20, 24 }) do
    ns.YoursToday = function(id) return id == DUST and n or 0 end
    ns.ClearCraftsCache()
    local most = 0
    for _, e in ipairs((Advised({ who = "all", goal = "profit" }))) do
      if e.spellID and e.soldTo == "disenchant" then
        most = math.max(most, (select(2, ns.SaleItem({ soldTo = e.soldTo, recipe = ns.Recipes[e.spellID] }, e.crafts))))
      end
    end
    Line("## with " .. n .. " dust listed, of 40 a day over the region: at most " .. V(most) .. " more from one craft")
  end
  ns.YoursToday = listed
  ns.RegionPerDay, api.GetAuctionPriceByItemID = region, price
  ns.ClearCraftsCache()
  Line("## in a search: " .. V(select(2, Advised({ who = "all", goal = "profit", search = "linen" })).plan.count) .. " planned")
  ns.SellChance, GetMoney, ns.DailyLows = chance, money, lows
  ns.ClearCraftsCache()
end

-- What Hub.lua answers TiboHub.CraftCost with: the per-item cost of the crafts' own pricing, in whole copper; nil
-- for an enchant (no item made) and a recipe not in the data.
Line("# TiboHub.CraftCost")
for k = 1, 4 do
  local spellID = S.tailoring[k]
  local info = ns.CraftInfo(ns.Recipes[spellID].m[1])
  Line(spellID, V(TiboHub.CraftCost.Recipe(spellID)), "craft info", V(info and info.spellID == spellID and info.cost))
end
Line("enchant", S.enchanting[1], V(TiboHub.CraftCost.Recipe(S.enchanting[1])), "unknown", V(TiboHub.CraftCost.Recipe(1)))

-- What to do with an item listed at a third over its usual price: the list and the details count the usual one.
do
  local usualPrice, sellChance, sold = ns.UsualPrice, ns.SellChance, nil
  ns.SellChance = function(_, _, why) table.insert(why, "sells") return 0.9 end
  local function Rows() ns.ClearCraftsCache() return Advised({ who = "me", goal = "profit", off = { resell = true } }) end
  for _, e in ipairs(Rows()) do
    if not sold and e.kind == "craft" and e.soldTo == "auction" then sold = e end
  end
  local item = ns.Recipes[sold.key].m[1]
  local today = ns.AuctionPrice(item) * ns.Yield(ns.Recipes[sold.key]) * sold.crafts * (1 - ns.AH_CUT)
  local high = TiboCraftProfitDB.highPricePct
  TiboCraftProfitDB.highPricePct = 20
  ns.UsualPrice = function(id)
    if id == item then return Auctionator.API.v1.GetAuctionPriceByItemID("", id) * 3 / 4, {}, 7 end
    return usualPrice(id)
  end
  Line("# What to do at an inflated price")
  for _, e in ipairs(Rows()) do
    if e.key == sold.key then
      Line(V(e.name), "revenue=" .. V(e.revenue / e.crafts), "at today's=" .. V(today / sold.crafts), "usual=" .. V(e.usual))
      local d = ns.AsAdvised(e, ns.RecipeDetails, e.key, e.sellTo, e.crafts)
      for _, alert in ipairs(d.alerts) do Line("  " .. alert) end
      for _, section in ipairs(d.sections) do
        for _, row in ipairs(section.rows) do
          if row[1] == ns.L["Batch sells for"] then Line("  " .. row[1] .. ": " .. row[2]) end
        end
      end
    end
  end
  ns.UsualPrice, TiboCraftProfitDB.highPricePct = usualPrice, high
  -- The same recipe not known, from a vendor who takes no gold for it: listed apart, with where it's from.
  Line("# What to do with a recipe not sold for gold")
  local known, can, cost, recipe = ns.IsKnown, ns.CanMake, ns.LearnCost, ns.Recipes[sold.key]
  local places, held, api = recipe.w, ns.UsualHeld, Auctionator.API.v1
  local price = api.GetAuctionPriceByItemID
  api.GetAuctionPriceByItemID = function(caller, id) return id == item and 100000 or price(caller, id) end
  ns.UsualHeld = function(id) if id == item then return 100000 end return held(id) end
  ns.IsKnown = function(id) return id ~= sold.key and known(id) end
  ns.CanMake = function(id) return id ~= sold.key and can(id) end
  ns.LearnCost = function(id) if id ~= sold.key then return cost(id) end end
  for _, w in ipairs({ "Vendor (45 Merchant's Favor)", "Drop: Somewhere" }) do
    recipe.w = { w }
    ns.ClearCraftsCache()
    local off = {}
    for _, kind in ipairs({ "craft", "disenchant", "deal", "resell", "learn", "flip", "convert", "goods", "have", "farm", "bid" }) do
      off[kind] = true
    end
    local _, info = ns.Advice({ who = "me", goal = "profit", off = off })
    local found = "not listed"
    for _, e in ipairs(info.goals) do
      if e.key == sold.key then found = e.kind .. ", " .. V(e.from) .. ", " .. V(AdviceRows(e, true)[1][3]) end
    end
    Line(w .. ": " .. found)
  end
  ns.UsualHeld, api.GetAuctionPriceByItemID = held, price
  recipe.w, ns.IsKnown, ns.CanMake, ns.LearnCost, ns.SellChance = places, known, can, cost, sellChance
  -- Options' least margin is Best batch's alone.
  TiboCraftProfitDB.minMarginPct = 20
  Line("least margin: " .. ns.MinMarginPct() .. ", while planning " .. ns.AsAdvised({ size = {} }, ns.MinMarginPct))
  TiboCraftProfitDB.minMarginPct = nil
  ns.ClearCraftsCache()
end

-- A rogue's poisons and a gatherer's camp items: known as spells, their window never opened.
do
  Line("# Professions read as spells")
  local count, line, spell, info = GetNumSkillLines, GetSkillLineInfo, IsPlayerSpell, C_SkillInfo
  local n = count()
  C_SkillInfo = nil
  GetNumSkillLines = function() return n + 2 end
  GetSkillLineInfo = function(i)
    if i > n then return i == n + 1 and "Poisons" or "Herbalism", false, false, 170 end
    return line(i)
  end
  IsPlayerSpell = function(id) return id == 6510 end
  S.Fire("SKILL_LINES_CHANGED")
  Line("skill " .. V(ns.SkillLevel("Poisons")), "Blinding Powder " .. V(ns.IsKnown(6510)), "Greenhouse " .. V(ns.IsKnown(1262980)))
  local unread = table.concat(ns.UnreadProfessions(), ", ")
  Line("asked to open Poisons or Herbalism: " .. V(unread:find("Poisons") ~= nil or unread:find("Herbalism") ~= nil))
  GetNumSkillLines, GetSkillLineInfo, IsPlayerSpell, C_SkillInfo = count, line, spell, info
  S.Fire("SKILL_LINES_CHANGED")
  Line("skill once gone " .. V(ns.SkillLevel("Poisons")))
end

-- An item no vendor buys, though the game gives it a sell price (Blinding Powder): its deposit counts that price.
do
  Line("# No vendor buys it")
  local cached, info, global = C_Item.IsItemDataCachedByID, C_Item.GetItemInfo, GetItemInfo
  C_Item.IsItemDataCachedByID = function() return true end
  C_Item.GetItemInfo = function() return "Blinding Powder", nil, 1, 34, 0, "", "", 20, "", 0, 126 end
  GetItemInfo = C_Item.GetItemInfo
  Line("sell price " .. V(ns.SellPrice(5530)), "a vendor pays " .. V(ns.SellValue(5530)),
    "auctions under it kept: " .. V(ns.Bargain(5530, { 10, 5, 200, 1, t = time() }) ~= nil))
  C_Item.IsItemDataCachedByID, C_Item.GetItemInfo, GetItemInfo = cached, info, global
  TiboCraftProfitDB.liveSell[5530] = nil
end

-- Every way of making gold that takes no profession, and recipes to learn: auctions to sell again or to a vendor, with a
-- full scan and without, essences to convert, a vendor's goods, the bags, a zone to farm; then hiding one, the gold held.
do
  Line("# Every way")
  local api, evidence, usual, money, now, clock = Auctionator.API.v1, ns.SellEvidence, ns.UsualPrice, GetMoney, time, GetTime
  local price, age, pace, sell = api.GetAuctionPriceByItemID, api.GetAuctionAgeByItemID, ns.Pace, ns.SellValue
  local region, merchant = ns.RegionPerDay, TiboCraftProfitDB.merchant
  -- Not materials: a flip, one whose next auction is as cheap, one under a vendor's price, one with random suffixes.
  local FLIP, FLAT, CHEAP, SUFFIX, GOODS, BAG = 900001, 900002, 900003, 900004, 900005, 900006
  local LESSER, GREATER = 10938, 10939
  local BID, OUTBID, MINE = 900007, 900008, 900009
  local prices = { [FLIP] = 1000, [FLAT] = 1000, [CHEAP] = 100, [SUFFIX] = 1000, [GOODS] = 5000, [BAG] = 3000,
    [LESSER] = 1000, [GREATER] = 6000,
    [BID] = 20000, [MINE] = 20000, [OUTBID] = 19000 }
  local usuals = { [FLIP] = 9000, [FLAT] = 9000, [SUFFIX] = 9000, [GOODS] = 90000, [BAG] = 3000, [LESSER] = 1000, [GREATER] = 4000,
    [BID] = 15000, [MINE] = 15000 }
  local FEW, FALLEN = 900010, 900011
  prices[FEW], usuals[FEW], prices[FALLEN], usuals[FALLEN] = 9000, 9000, 1000, 9000
  api.GetAuctionPriceByItemID = function(who, id) return prices[id] or price(who, id) end
  api.GetAuctionAgeByItemID = function(who, id) return prices[id] and 0 or age(who, id) end
  ns.SellEvidence = function() return { { kind = "house", source = "Test", chance = 0.9, text = "sells fast" } } end
  ns.UsualPrice = function(id) return usuals[id] or usual(id) end
  ns.Pace = function(id) if prices[id] then return { listed = 5, perDay = 40, yours = 1, days = 0.2 } end return pace(id) end
  ns.RegionPerDay = function() end
  ns.SellValue = function(id) return id == CHEAP and 900 or id == OUTBID and 20000 or prices[id] and 10 or sell(id) end
  TiboCraftProfitDB.merchant = { [GOODS] = { price = 400, qty = 1, seen = time() } }
  local entries = {}
  local function List(itemID, each, count, link)
    local info = {}
    info[17], info[3], info[10] = itemID, count, each * count
    table.insert(entries, { replicateInfo = info, itemLink = link })
  end
  List(FLIP, 1000, 2) List(FLIP, 1200, 1) List(FLIP, 8000, 1) List(FLIP, 9500, 17)
  List(FALLEN, 1000, 50) List(FALLEN, 8000, 50) -- (half of what's listed is cheap: no slip, never a flip)
  List(FLAT, 1000, 1) List(FLAT, 1010, 1) List(FLAT, 1020, 30)
  List(CHEAP, 100, 1) List(CHEAP, 240, 2) List(CHEAP, 260, 5)
  List(SUFFIX, 1000, 1, "|cff1eff00|Hitem:900004::::::1200:0:20:::::::|h[Boots of the Bear]|h|r") List(SUFFIX, 8000, 1)
  List(LESSER, 1000, 6) List(LESSER, 1300, 3) List(LESSER, 5000, 9) List(GREATER, 6000, 2)
  local function Auction(itemID, count, first, step, bid, mine) -- (no buyout)
    table.insert(entries, { replicateInfo = { [3] = count, [8] = first, [9] = step, [10] = 0, [11] = bid, [12] = mine, [17] = itemID } })
  end
  Auction(BID, 2, 4000, 0, 0) -- (never bid on: its least bid)
  Auction(OUTBID, 1, 100, 500, 6000) -- (a bid on it: that one and the step)
  Auction(MINE, 1, 100, 500, 6000, true) -- (yours: nothing to do)
  C_Container = { GetContainerNumSlots = function(bag) return bag == 0 and 3 or 0 end,
    GetContainerItemInfo = function(_, slot)
      return { itemID = BAG, stackCount = 5, isBound = slot == 2, hyperlink = "item:900006" }
    end }
  local function Show(title, opts)
    ns.ClearCraftsCache()
    opts.who, opts.goal = opts.who or "me", opts.goal or "balanced"
    opts.off = { craft = true, disenchant = true, deal = true, resell = opts.resell == nil, learn = true, goal = true }
    local list, info = ns.Advice(opts)
    Line("## " .. title .. ": hidden " .. info.hidden)
    for _, e in ipairs(list) do
      if e.kind == "farm" or e.itemID and (prices[e.itemID] or e.itemID == OUTBID) then
        Line("  " .. e.kind, V(e.key), "count=" .. V(e.count), "cost=" .. V(e.cost), "profit=" .. V(e.profit), "each=" .. V(e.each),
          "chance=" .. V(e.chance), "loss=" .. V(e.loss), "expected=" .. V(e.expected), "seconds=" .. V(e.seconds))
        for _, step in ipairs(opts.steps and AdviceRows(e, true) or {}) do
          Line("    ", V(step[1]), V(step[2]), V(step[3]))
        end
        local details = opts.steps and ns.TradeDetails(e)
        for _, row in ipairs(details and details.sections[1].rows or {}) do Line("     .", V(row[1]), V(row[2]), V(row[3])) end
      end
    end
    return list
  end
  Show("no full scan", {})
  S.Bus("FullScanComplete", entries)
  S.Drain()
  local list = Show("a full scan", { steps = true })
  local kept = prices[BAG]
  usuals[FLIP], prices[BAG] = 1000, nil -- (the small ones, without those far over them)
  Show("the smaller ones", { resell = true, search = "90000", steps = true })
  usuals[FLIP], prices[BAG] = 9000, kept
  -- In the bags, listed at a price nobody pays: with nothing usual to compare it with, and with one but no sales.
  local before = usuals[BAG]
  prices[BAG], usuals[BAG] = 9999999999, nil
  local usualLow = ns.UsualLow
  ns.UsualLow = function(id) if id ~= BAG then return usualLow(id) end end
  local found = ns.UsualPrice
  ns.UsualPrice = function(id) if id ~= BAG then return found(id) end end
  Show("an absurd price in the bags", { search = "900006" })
  ns.UsualPrice, usuals[BAG] = found, 9999999999
  local sells = ns.SellEvidence
  ns.SellEvidence = function(id, count)
    return (id == BAG or id == FLIP) and { { kind = "house", source = "Test", chance = 0.1, text = "barely sells" } } or sells(id, count)
  end
  Show("an absurd price that never sells, and a flip of what doesn't", { search = "90000" })
  ns.SellEvidence, ns.UsualLow, prices[BAG], usuals[BAG] = sells, usualLow, 3000, before
  -- A cheap auction under one at 1,000,000 gold that has been there for weeks, of an item nobody is seen selling.
  ns.UsualPrice = function(id) if id ~= FLIP then return found(id) end end
  ns.UsualLow = function(id) return id == FLIP and 1e10 or usualLow(id) end
  Show("a flip whose only usual price is an absurd auction's", { search = "900001" })
  ns.planSize = { quantile = 0.5, over = 1, held = {} }
  Line("  believed: " .. V(ns.UsualHeld(FLIP)))
  ns.planSize, ns.UsualPrice, ns.UsualLow = nil, found, usualLow
  -- The usual price a craft's sale is held against: while planning, each goal's share of the last days' lowest, and with
  -- too few days the lower of the usual prices. And what a dip can be listed at again.
  do
    local low, found, lows = ns.UsualLow, ns.UsualPrice, ns.DailyLows
    ns.UsualLow, ns.UsualPrice = function() return 500 end, function() return 900 end
    for _, case in ipairs({ { "a week", { 100, 400, 300, 200, 700, 600, 500, 50 } }, { "3 days", { 100, 200, 300 } },
      { "falling", { 900, 900, 900, 900, 900, 300, 200, 250, 50 } } }) do
      ns.DailyLows = function() return case[2], #case[2] end
      local said = "  held against, " .. case[1] .. ": not planning " .. V(ns.UsualHeld(1))
      for _, size in ipairs({ { 0.25, 1 }, { 0.5, 1 }, { 0.5, 1.25 } }) do
        ns.planSize = { quantile = size[1], over = size[2], held = {} }
        said = said .. ", " .. size[1] .. " x" .. size[2] .. " " .. V(ns.UsualHeld(1))
      end
      ns.planSize = nil
      Line(said .. "; after the dip " .. V(ns.BeforeDip(1)))
    end
    ns.UsualLow, ns.UsualPrice, ns.DailyLows = low, found, lows
  end
  -- A vendor's goods it keeps few of: before any other visit, by how many had it, and sold out.
  local at = 0
  time = function(t) return t and now(t) or now() + at end
  for _, case in ipairs({ { "first seen", 3 }, { "there again", 2 }, { "the same visit", 2 }, { "sold out", 0 }, { "a day later" } }) do
    at = at + (case[1] == "the same visit" and 60 or case[2] and 4000 or 86400)
    if case[2] then S.Visit(777, { FEW, 1000, case[2] }) end
    Line("  few of it, " .. case[1] .. ": " .. table.concat({ V(ns.GoodsOdds(FEW)), V(select(2, ns.GoodsOdds(FEW))) }, " of "))
  end
  Show("goods it keeps few of", { resell = true, search = "900010" })
  Show("the same, safest", { resell = true, search = "900010", goal = "safe" })
  time = now
  Show("safest", { goal = "safe" })
  Show("with 25 silver", { max = 2500 })
  GetMoney = function() return 2500 end
  Show("holding 25 silver", {})
  Line("  half and a quarter of it: " .. V(ns.AdviceMax("half")), V(ns.AdviceMax("quarter")), "50 gold: " .. V(ns.AdviceMax(50)),
    "any: " .. V(ns.AdviceMax(false)))
  GetMoney = money
  for _, e in ipairs(list) do if e.kind == "bid" then Line("  " .. V(ns.AdviceVerdict(e).reason)) end end
  ns.HideAdvice(list[1])
  Show("the best hidden", {})
  Show("only the hidden", { hidden = true })
  ns.HideAdvice(list[1])
  time = function(t) return t and now(t) or now() + 7 * 3600 end
  Show("the scan 7 hours old", {})
  time = now
  -- 40 corpses, one a minute, each with a FLIP and, one of them, a GREATER; 2 silver each; then a disenchanted item.
  local at, held, corpse = 0, money(), 0
  time = function(t) return t and now(t) or now() + at end
  GetTime, GetMoney = function() return 1000 + at end, function() return held end
  GetRealZoneText = function() return "Tanaris" end
  GetNumLootItems = function() return corpse == 7 and 2 or 1 end
  GetLootSlotLink = function(slot) return "item:" .. (slot == 1 and FLIP or GREATER) end
  GetLootSlotInfo = function() return 1, "x", 1, nil, 1, false end
  GetLootSourceInfo = function() return corpse > 40 and "Item-1-2" or "Creature-0-0-0-0-1-" .. corpse, 1 end
  S.Fire("PLAYER_MONEY")
  for i = 1, 41 do
    corpse, at = i, at + 60
    S.Fire("LOOT_READY") S.Fire("LOOT_READY")
    held = held + 200
    S.Fire("PLAYER_MONEY")
  end
  at = at + 60
  held = held + 90000 -- (a mail, not loot)
  S.Fire("PLAYER_MONEY")
  Show("a zone farmed", { steps = true, search = "Tanaris" })
  Show("a zone farmed, half an hour of it", { seconds = 1800, search = "Tanaris" })
  local farm = ns.AllCharacters()[ns.MyName()].farm
  Line("  kept: seconds=" .. V(farm.Tanaris.s), "coins=" .. V(farm.Tanaris.c), "flips=" .. V(farm.Tanaris.i[FLIP]))
  ns.AllCharacters()[ns.MyName()].farm = nil
  -- What another character carried when you logged out of it.
  ns.OtherCharacters().Altone.forSale = { [BAG] = 2 }
  Show("all", { who = "all", search = "900006", steps = true })
  ns.OtherCharacters().Altone.forSale = nil
  S.Fire("PLAYER_LOGOUT")
  Line("  noted at logout: " .. V(ns.AllCharacters()[ns.MyName()].forSale[BAG]))
  ns.AllCharacters()[ns.MyName()].forSale, C_Container = nil, nil
  time, GetTime, GetMoney, GetRealZoneText, GetNumLootItems, GetLootSlotLink = now, clock, money, nil, nil, nil
  GetLootSlotInfo, GetLootSourceInfo = nil, nil
  -- Recipes to learn: what it costs is in the cost, and whoever learns it makes it.
  api.GetAuctionPriceByItemID, api.GetAuctionAgeByItemID, ns.SellValue, TiboCraftProfitDB.merchant = price, age, sell, merchant
  ns.Pace, ns.RegionPerDay, ns.UsualPrice, ns.SellEvidence = pace, region, usual, evidence
  for _, who in ipairs({ "me", "all" }) do
    ns.ClearCraftsCache()
    local kinds = { craft = true, disenchant = true, deal = true, resell = true, flip = true, convert = true, have = true, farm = true, bid = true }
    for i, e in ipairs(ns.Advice({ who = who, goal = "balanced", off = kinds })) do
      if i <= 4 then
        Line("## learn, " .. who .. ": " .. V(e.name), "crafter=" .. V(e.crafter), "learn=" .. V(e.learn), "cost=" .. V(e.cost),
          "batch=" .. V(e.batch.cost), "profit=" .. V(e.profit), "stocked=" .. V(e.stocked), "expected=" .. V(e.expected))
        Line("    ", V(AdviceRows(e, true)[1][1]), V(AdviceRows(e, true)[1][3]))
      end
    end
  end
  -- Who can learn: only someone with the specialization, known by its spell or by a recipe that asks for it; raising a
  -- profession, only as far as the character's level goes; and nothing new with a cooldown it shares not ready.
  do
    local SAPPER, DEATH_RAY, SWORD = 12760, 12759, 3496
    local alt, skills, known = ns.OtherCharacters().Altone, ns.OtherCharacters().Altone.skills, ns.OtherCharacters().Altone.known
    alt.skills, alt.known, alt.level = { Engineering = 300, Blacksmithing = 100 }, { Engineering = {} }, nil
    local learnAt = ns.LearnSkill
    ns.LearnSkill = function(id) return id == SAPPER and 205 or learnAt(id) end
    Line("## who learns: goblin, nothing known " .. V((ns.Learner(SAPPER, true))))
    alt.known.Engineering[DEATH_RAY] = true
    Line("  a gnome: goblin " .. V((ns.Learner(SAPPER, true))), "gnomish " .. V(ns.HasSpecialty(12897, "Altone")))
    alt.special = { [20222] = true }
    Line("  goblin's spell known: " .. V((ns.Learner(SAPPER, true))))
    ns.LearnSkill = learnAt
    for _, level in ipairs({ false, 13, 20 }) do
      alt.level = level or nil
      Line("  raise 100 to " .. V(ns.LearnSkill(SWORD)) .. " at level " .. V(level) .. ": " .. V((ns.Learner(SWORD, true, true))))
    end
    Line("  past its rank already: " .. V(ns.CanRaise("Altone", 160, 200)), "to artisan: " .. V(ns.CanRaise("Altone", 200, 250)))
    alt.skills, alt.known, alt.level, alt.special = skills, known, nil, nil
    local state = ns.CooldownState
    ns.CooldownState = function() return "waiting" end
    local learn = 0
    for _, e in ipairs(ns.Advice({ who = "all", goal = "profit" })) do if e.kind == "learn" then learn = learn + 1 end end
    Line("  to learn while every cooldown waits: " .. learn)
    ns.CooldownState = state
  end
  -- Recipes to raise a profession for, the best a day first, with their first steps; and none when it's switched off.
  for _, off in ipairs({ false, true }) do
    ns.ClearCraftsCache()
    local _, info = ns.Advice({ who = "me", goal = "profit", off = { craft = true, disenchant = true, deal = true, resell = true,
      learn = true, flip = true, convert = true, have = true, farm = true, bid = true, goal = off } })
    Line("## goals: " .. #info.goals)
    for _, e in ipairs(info.goals) do
      Line("  " .. V(e.name), e.skill .. " -> " .. e.needs, "crafter=" .. V(e.crafter), "learn=" .. V(e.learn),
        "cost=" .. V(e.cost), "expected=" .. V(e.expected), "perDay=" .. V(e.perDay))
    end
    local first = info.goals[1] and AdviceRows(info.goals[1], true) or {}
    for i = 1, math.min(3, #first) do Line("    ", V(first[i][1]), V(first[i][2]), V(first[i][3])) end
  end
  ns.ClearCraftsCache()
end

Line("# Printed after loading")
for _, line in ipairs(S.printed) do Line("  " .. line) end

io.write(table.concat(out, "\n"), "\n")
