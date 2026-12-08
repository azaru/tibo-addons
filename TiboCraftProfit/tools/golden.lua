-- Development tool, not part of the addon: prints what TiboCraftProfit's logic makes of fixed, made-up prices and saved data
-- (tools/stubs.lua), so a change that should keep the logic as it is can be checked against tools/golden.expected.
-- From TiboCraftProfit/, with LuaJIT:
--   luajit tools/golden.lua | diff -u tools/golden.expected -
--   luajit tools/golden.lua esES > /dev/null   the same in a client's language (Locale.lua): no comparison, but a
--                                               text whose format fails stops it with an error
-- Only the data and logic files are loaded (no windows): TiboKit's data adapters (TiboKit/Data, which read the
-- stand-ins of the other addons), then TiboCraftProfit's Locale, Data/*.lua, Adapters/*.lua, Core, Path, Record, Known
-- and Flow.
local S = dofile("tools/stubs.lua")
local LOCALE = arg[1] or "enUS"
GetLocale = function() return LOCALE end
TiboKit = {}
for line in io.lines("../TiboKit/TiboKit.toc") do
  if line:match("^Data/.*%.lua$") then assert(loadfile("../TiboKit/" .. line))("TiboKit", {}) end
end
local ns = {}
S.ns = ns
S.Load("", "TiboCraftProfit.toc", "TiboCraftProfit", ns, { ["Locale.lua"] = true, ["Data/Items.lua"] = true,
  ["Data/Recipes.lua"] = true, ["Data/Disenchant.lua"] = true, ["Adapters/Market.lua"] = true,
  ["Adapters/Pace.lua"] = true, ["Adapters/Ledger.lua"] = true, ["Core.lua"] = true, ["Path.lua"] = true,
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

Line("# ns.Upgrades")
ns.ScanUpgrades(1)
S.Drain()
Line("scan progress: " .. V(ns.UpgradeScanProgress()))
local UPGRADE_FIELDS = { "name", "slot", "wearer", "gain", "pct", "lighter", "suffix", "random", "cost", "perGold",
  "source", "spellID", "crafter", "known", "skill", "color", "bop", "price" }
for _, opts in ipairs({ {}, { available = true, anyArmor = true, cheapest = true } }) do
  local rows = ns.Upgrades("", opts)
  Line(string.format("## available=%s anyArmor=%s cheapest=%s: %d rows", V(opts.available), V(opts.anyArmor),
    V(opts.cheapest), #rows))
  for _, e in ipairs(ByKey(rows)) do
    local parts = { e.key }
    for _, field in ipairs(UPGRADE_FIELDS) do
      if e[field] ~= nil then parts[#parts + 1] = field .. "=" .. V(e[field]) end
    end
    Line("  " .. table.concat(parts, " "))
  end
  if not next(opts) then
    for k = 1, math.min(3, #rows) do Lines("lines " .. ByKey(rows)[k].key, ns.UpgradeLines(ByKey(rows)[k])) end
  end
end

Line("# ns.Flow")
local flow = ns.Flow()
Dump(flow, "  ", 0)
for _, row in ipairs(ByKey(flow.rows)) do
  Line("## " .. row.key)
  Dump(row, "  ", 0)
  Lines("lines", ns.FlowLines(row))
end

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
TiboCraftProfitDB.off = { AHledger = true, Journalator = true, SkillUpForever = true, ForeverLevelingBiS = true }
ns.IntegrationChanged()
Rows("known, Sell: AH, 3 crafts", ns.Rank("known", nil, "", "auction", 3))
Lines(S.tailoring[1] .. " default", ns.BreakdownLines(S.tailoring[1]))
Line("flow source: " .. V(ns.Flow().source) .. ", upgrades: " .. V(ns.UpgradesAvailable()))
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

Line("# Printed after loading")
for _, line in ipairs(S.printed) do Line("  " .. line) end

io.write(table.concat(out, "\n"), "\n")
