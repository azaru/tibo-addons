-- Development tool, not part of the addon: prints what TiboCraftProfit's logic makes of fixed, made-up prices and saved data
-- (tools/stubs.lua), so a change that should keep the logic as it is can be checked against tools/golden.expected.
-- From TiboCraftProfit/, with LuaJIT:
--   luajit tools/golden.lua | diff -u tools/golden.expected -
--   luajit tools/golden.lua esES > /dev/null   the same in a client's language (Locale.lua): no comparison, but a
--                                               text whose format fails stops it with an error
-- Only the data and logic files are loaded (no windows): TiboHub's surfaces and providers (which read the
-- stand-ins of the other addons), then TiboCraftProfit's Locale, Data/*.lua, Core, Path, Record, Known, Hub
-- and Flow.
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
  ["Data/Recipes.lua"] = true, ["Data/Disenchant.lua"] = true, ["Core.lua"] = true, ["Path.lua"] = true,
  ["Record.lua"] = true, ["Known.lua"] = true, ["Hub.lua"] = true, ["Flow.lua"] = true })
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
known.Alchemy, known.Blacksmithing, known.Tailoring[ROBE], known.Enchanting[ENCHANT] = nil, nil, nil, nil
known.Leatherworking, known.Engineering = nil, nil
ns.ClearCraftsCache()

-- What Hub.lua answers TiboHub.CraftCost with: the per-item cost of the crafts' own pricing, in whole copper; nil
-- for an enchant (no item made) and a recipe not in the data.
Line("# TiboHub.CraftCost")
for k = 1, 4 do
  local spellID = S.tailoring[k]
  local info = ns.CraftInfo(ns.Recipes[spellID].m[1])
  Line(spellID, V(TiboHub.CraftCost.Recipe(spellID)), "craft info", V(info and info.spellID == spellID and info.cost))
end
Line("enchant", S.enchanting[1], V(TiboHub.CraftCost.Recipe(S.enchanting[1])), "unknown", V(TiboHub.CraftCost.Recipe(1)))

Line("# Printed after loading")
for _, line in ipairs(S.printed) do Line("  " .. line) end

io.write(table.concat(out, "\n"), "\n")
