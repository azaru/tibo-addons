-- Development tool, not part of the addon: prints what TiboCraftProfit's logic makes of fixed, made-up prices and saved data
-- (tools/stubs.lua), so a change that should keep the logic as it is can be checked against tools/golden.expected.
-- From TiboCraftProfit/, with LuaJIT:
--   luajit tools/golden.lua | diff -u tools/golden.expected -
--   luajit tools/golden.lua esES > /dev/null   the same in a client's language (Locale.lua): no comparison, but a
--                                               text whose format fails stops it with an error
-- Only the data and logic files are loaded (no windows): TiboHub's surfaces and providers (which read the
-- stand-ins of the other addons), then TiboCraftProfit's Locale, Data/*.lua, Core, Path, Record, Known
-- and Flow.
-- License: GPL-3.0-or-later.
local S = dofile("tools/stubs.lua")
local LOCALE = arg[1] or "enUS"
GetLocale = function() return LOCALE end
for line in io.lines("../TiboHub/TiboHub.toc") do
  if line:match("%.lua$") then assert(loadfile("../TiboHub/" .. line))("TiboHub", {}) end
end
local ns = {}
S.ns = ns
S.Load("", "TiboCraftProfit.toc", "TiboCraftProfit", ns, { ["Locale.lua"] = true, ["Data/Items.lua"] = true,
  ["Data/Recipes.lua"] = true, ["Data/Disenchant.lua"] = true, ["Core.lua"] = true, ["Path.lua"] = true,
  ["Record.lua"] = true, ["Known.lua"] = true, ["Flow.lua"] = true })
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

-- A value as text: integers as they are, other numbers to 4 places, strings quoted.
local function V(v)
  if v == nil then return "-" end
  if type(v) == "number" then
    if v == math.huge then return "inf" end
    if v == math.floor(v) and math.abs(v) < 1e15 then return string.format("%d", v) end
    return string.format("%.4f", v)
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

local ROW_FIELDS = { "name", "crafts", "noBatch", "mostCrafts", "cost", "revenue", "soldTo", "profit", "margin",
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
    for k = 1, math.min(2, #rows) do Lines("lines " .. ByKey(rows)[k].key, ns.DisenchantLines(ByKey(rows)[k].itemID)) end
  end
end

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
      Lines("lines", ns.FlowLines(row))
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
  local from = #S.printed + 1
  ns.CreateShoppingList(list[1], list[2], list[3])
  local name = "TiboCraftProfit: " .. ns.Recipes[list[1]].n
  Lines(string.format("%s, %d crafts%s", name, list[2], list[3] and ", disenchant" or ""), S.lists[name])
  for i = from, #S.printed do Line("  printed: " .. S.printed[i]) end
end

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
C_Traits = nil

Line("# Printed after loading")
for _, line in ipairs(S.printed) do Line("  " .. line) end

io.write(table.concat(out, "\n"), "\n")
