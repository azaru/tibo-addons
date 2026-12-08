local addonName, ns = ...

-- The flow ledger: what each sale really made, first in, first out. Purchases and sales come from a ledger addon's
-- logs (ns.FlowSources), crafts and disenchants from Record.lua's events (TiboCraftProfitDB.flow), all since recording began.
-- Each item has a queue of lots { n left, c unit cost, est (part of the cost is an estimate), from }: a purchase
-- adds one, a craft takes its materials' oldest lots and adds one of what it made at their cost, a disenchant does
-- the same with what it gave, and a sale takes the oldest and leaves the rest of its money as profit. Lots are the
-- account's on this realm and faction, so mailing between your characters changes nothing.
-- Not counted: deposits lost on auctions that didn't sell, Cooking's extra items, and what leaves without a sale
-- (traded, mailed away, used or destroyed), which stays in stock. A sale counts when its mail is opened.

-- Ledger addons TiboCraftProfit can read, the first one in use (ns.Uses(use)) wins: two would count everything twice. key:
-- the addon's. read(since) -> { { t time, buy (else a sale), id itemID or nil, name, n count, money copper paid or
-- received after the auction house's cut } }.
local Ledger = ns.Adapters.Ledger
local L = ns.L
ns.FlowSources = {
  { key = Ledger.provider.key, use = "ledger", read = function(since)
    local list = {}
    local function Add(e, buy, money)
      if e.t and e.t >= since and (e.n or 0) > 0 and money then
        table.insert(list, { t = e.t, buy = buy, id = e.id, name = e.name, n = e.n, money = money })
      end
    end
    for _, e in ipairs(Ledger.Log(since)) do
      if e.kind == "buy" then
        Add(e, true, e.money)
      elseif e.kind == "sell" then
        Add(e, false, e.money - e.cut)
      elseif e.kind == "vendorBuy" or e.kind == "vendorSell" then
        Add(e, e.kind == "vendorBuy", e.money)
      end
    end
    return list
  end },
}
local function Source()
  for _, source in ipairs(ns.FlowSources) do
    if ns.Uses(source.use) then return source end
  end
end

local function Name(itemID)
  local item = ns.Items[itemID]
  return item and item.n or GetItemInfo and (GetItemInfo(itemID)) or ("item:" .. itemID)
end

-- A row's `via` for what disenchanting gave, by how the item disenchanted came: held, crafted or bought.
local DISENCHANTED = { held = L["disenchanting %s"], crafted = L["disenchanting %s, crafted"],
  bought = L["disenchanting %s, bought"] }

-- The items the ledger follows, { [itemID] = true } and { [name] = itemID } (a sale's mail has no item, only its
-- name): what recipes use and make, what disenchanting gives, and what was disenchanted. Anything else bought or
-- sold (gear to wear, vendored junk) is left out.
local function Tracked(log)
  local ids, names = {}, {}
  local function Add(itemID)
    if not ids[itemID] then ids[itemID], names[Name(itemID)] = true, itemID end
  end
  for _, recipe in pairs(ns.Recipes) do
    if recipe.m then Add(recipe.m[1]) end
    for i = 1, #(recipe.r or {}), 2 do Add(recipe.r[i]) end
  end
  for _, bracket in pairs(ns.Disenchant) do
    for i = 1, #bracket.r, 4 do Add(bracket.r[i]) end
  end
  for _, e in ipairs(log) do
    if e.d then
      Add(e.d)
      for i = 1, #e.r, 2 do Add(e.r[i]) end
    end
  end
  return ids, names
end

-- The ledger: { since, source (the ledger addon's key, nil without one), crafts, disenchants (events recorded),
-- rows, got, cost, profit (of the rows with a cost), used (materials spent on crafts that make no item),
-- held (what's left of everything, at cost) }. rows: one per item and where it came from,
-- { key, itemID, name, via, sold, got, cost, profit, margin (profit / cost), est, stock, stockCost, stockEst, last
-- (sale) }; est and stockEst: part of that cost is an estimate;
-- cost, profit and margin are nil for what was sold without having been bought or made here. Kept a minute, or
-- until something is recorded; nil before recording began.
local flow, flowTime, flowStamp
function ns.Flow()
  local key = (GetRealmName() or "") .. "-" .. (UnitFactionGroup("player") or "")
  local log = TiboCraftProfitDB.flow and TiboCraftProfitDB.flow[key]
  if not log then return nil end
  local last = log[#log]
  local stamp = #log .. ":" .. (last and last.t or 0)
  if flow and stamp == flowStamp and time() - flowTime < 60 then return flow end

  local ids, names = Tracked(log)
  local source, events = Source(), {}
  for _, e in ipairs(log) do table.insert(events, e) end
  for _, e in ipairs(source and source.read(log.since) or {}) do
    e.id = e.id or names[e.name]
    if e.id and ids[e.id] then table.insert(events, e) end
  end
  -- At the same second: what was bought, then crafted or disenchanted, then sold.
  local function Rank(e) return e.buy and 1 or (e.s or e.d) and 2 or 3 end
  local order = {} -- kept apart: the recorded events are saved as they are
  for i, e in ipairs(events) do order[e] = i end
  table.sort(events, function(a, b)
    if a.t ~= b.t then return a.t < b.t end
    if Rank(a) ~= Rank(b) then return Rank(a) < Rank(b) end
    return order[a] < order[b]
  end)

  local lots = {} -- [itemID] = { head = index of the oldest lot with some left, lot, ... }
  local function Push(itemID, lot)
    lots[itemID] = lots[itemID] or { head = 1 }
    table.insert(lots[itemID], lot)
  end
  -- Takes `count` of an item, oldest lots first: { { n, cost, est, from }, ... }, the last one `loose` (no cost)
  -- for what no lot covered.
  local function Take(itemID, count)
    local queue, pieces = lots[itemID], {}
    while queue and count > 0 and queue[queue.head] do
      local lot = queue[queue.head]
      local n = math.min(count, lot.n)
      table.insert(pieces, { n = n, cost = n * lot.c, est = lot.est, from = lot.from })
      count, lot.n = count - n, lot.n - n
      if lot.n == 0 then queue.head = queue.head + 1 end
    end
    if count > 0 then table.insert(pieces, { n = count, loose = true }) end
    return pieces
  end
  -- Their cost in all, pricing what no lot covered at `price` each (what it went for then; an estimate).
  local function Cost(pieces, price)
    local cost, est = 0, false
    for _, piece in ipairs(pieces) do
      cost, est = cost + (piece.loose and piece.n * price or piece.cost), est or piece.loose or piece.est
    end
    return cost, est or nil
  end

  local rows, byKey = {}, {}
  local result = { since = log.since, source = source and source.key, crafts = 0, disenchants = 0, rows = rows,
    got = 0, cost = 0, profit = 0, used = 0, held = 0 }
  -- `from`: nil for what was bought, { s = spellID } crafted, { d = itemID, how } disenchanted from an item that
  -- was "crafted", "bought" or "held" (neither, since recording began).
  local function Row(itemID, from, loose)
    -- The window's keys for items start with "item:<id>".
    local key = "item:" .. itemID .. ":" ..
      (loose and "?" or from and ((from.d or "") .. ":" .. (from.how or from.s)) or "")
    local row = byKey[key]
    if not row then
      local via = loose and L["not bought or made since"] or not from and L["bought"]
        or from.d and string.format(DISENCHANTED[from.how], Name(from.d))
        or L["crafted"]
      row = { key = key, itemID = itemID, name = Name(itemID), via = via, sold = 0, got = 0, stock = 0, stockCost = 0 }
      if not loose then row.cost = 0 end
      byKey[key] = row
      table.insert(rows, row)
    end
    return row
  end

  for _, e in ipairs(events) do
    if e.s then -- a craft
      result.crafts = result.crafts + e.n
      local cost, est = 0, nil
      for i = 1, #e.r, 3 do
        local c, estimated = Cost(Take(e.r[i], e.r[i + 1] * e.n), e.r[i + 2])
        cost, est = cost + c, est or estimated
      end
      if e.i then
        Push(e.i, { n = e.n * e.y, c = cost / (e.n * e.y), est = est, from = { s = e.s } })
      else
        result.used = result.used + cost
      end
    elseif e.d then -- a disenchant
      result.disenchants = result.disenchants + 1
      local pieces = Take(e.d, 1)
      local cost, est = Cost(pieces, e.p)
      local units = 0
      for i = 2, #e.r, 2 do units = units + e.r[i] end
      local how = pieces[1].loose and "held" or pieces[1].from and "crafted" or "bought"
      for i = 1, #e.r, 2 do
        Push(e.r[i], { n = e.r[i + 1], c = cost / units, est = est, from = { d = e.d, how = how } })
      end
    elseif e.buy then
      Push(e.id, { n = e.n, c = e.money / e.n })
    else -- a sale: each lot's share of the money
      for _, piece in ipairs(Take(e.id, e.n)) do
        local row = Row(e.id, piece.from, piece.loose)
        row.sold, row.got, row.last = row.sold + piece.n, row.got + e.money * piece.n / e.n, e.t
        if not piece.loose then row.cost, row.est = row.cost + piece.cost, row.est or piece.est end
      end
    end
  end

  -- What's left: every lot counts as held; only what was crafted or disenchanted gets a row of its own.
  for itemID, queue in pairs(lots) do
    for i = queue.head, #queue do
      local lot = queue[i]
      if lot.n > 0 then
        result.held = result.held + lot.n * lot.c
        if lot.from or byKey["item:" .. itemID .. ":"] then
          local row = Row(itemID, lot.from)
          row.stock, row.stockCost = row.stock + lot.n, row.stockCost + lot.n * lot.c
          row.stockEst = row.stockEst or lot.est
        end
      end
    end
  end
  for _, row in ipairs(rows) do
    if row.cost and row.sold > 0 then
      row.profit = row.got - row.cost
      row.margin = row.cost > 0 and row.profit / row.cost or nil
      result.got, result.cost, result.profit = result.got + row.got, result.cost + row.cost, result.profit + row.profit
    end
  end
  flow, flowTime, flowStamp = result, time(), stamp
  return result
end

-- A row's details, for the window.
function ns.FlowLines(row)
  local money = ns.FormatMoney
  local lines = { row.name .. "|cffa0a0a0, " .. row.via .. "|r" }
  if row.sold > 0 then
    table.insert(lines, string.format(L["Sold %d for %s, after the auction house's cut (%s each)."], row.sold,
      money(row.got), money(row.got / row.sold)))
    if row.cost then
      table.insert(lines, string.format(L["They cost %s (%s each), oldest first%s."], money(row.cost),
        money(row.cost / row.sold), row.est and L[", part of it estimated"] or ""))
      table.insert(lines, string.format("%s: %s%s", row.profit < 0 and L["Loss"] or L["Profit"], money(row.profit),
        row.margin and string.format(L[", %d%% of what they cost"], math.floor(row.margin * 100 + 0.5)) or ""))
    else
      table.insert(lines, L["No cost known: TiboCraftProfit didn't see these bought or made since it began recording."])
    end
  end
  if row.stock > 0 then
    table.insert(lines, string.format(L["Not sold yet: %d, which cost %s (%s each)%s."], row.stock,
      money(row.stockCost), money(row.stockCost / row.stock), row.stockEst and L[", part of it estimated"] or ""))
  end
  if row.est or row.stockEst then
    table.insert(lines, L["|cffa0a0a0Estimated: some materials weren't seen bought, so they count at their price " ..
      "when you crafted.|r"])
  end
  return lines
end
