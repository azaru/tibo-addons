local addonName, ns = ...

-- The flow ledger: what each sale really made, first in, first out. Purchases, sales, postings and returns come from
-- a ledger addon's logs (ns.FlowSources), crafts, disenchants and write-offs from Record.lua's events
-- (TiboCraftProfitDB.flow), all since recording began. Each item has a queue of lots { n left, c unit cost, est (part
-- of the cost is an estimate), kind (where it came from: "bought", "crafted", or disenchanted from what was
-- crafted, bought or held: "decrafted", "debought", "deheld") }: a purchase adds one, a craft takes its materials'
-- oldest lots and adds one of what it made at their cost, a disenchant does the same with what it gave, its cost split by what each output was worth,
-- a write-off takes the oldest and loses their cost, and a sale takes the oldest and leaves the rest of its money as
-- profit. Lots are the account's on this realm and faction, so mailing between your characters changes nothing.
-- A posting's deposit covers its items; each that comes back unsold loses its share.
-- Not counted: Cooking's extra items, and what leaves without a sale (traded, mailed away, used or destroyed) until
-- it is written off: it stays in stock. A sale counts when its mail is opened.
-- TiboCraftProfitDB.flowMarks[itemID]: true puts an item in the flow though no recipe or disenchant has it, false
-- takes it out. An item out of the flow has its purchases and sales ignored and no row; crafts and disenchants still
-- take and make it, as if it had never been bought (so a craft prices it at its price then, an estimate).
-- ns.JobFlow replays the same for the jobs (Jobs.lua): what each one's own cost and sold for.
-- License: GPL-3.0-or-later.

-- Ledger addons TiboCraftProfit can read, the first one in use (ns.Uses(use)) wins: two would count everything twice. key:
-- the addon's, the one its surface reads from when asked. read(since) -> { { t time, kind ("buy", "sell", "post" or
-- "return"), vendor (a vendor trade, else the auction house's), id itemID or nil, name, n count, money (buy, sell:
-- copper paid or received, a sale's after the auction house's cut), gross (an auction sale: its money before the
-- cut), deposit (post: copper paid for its n items), price (post: one unit's buyout, nil without one), how (return:
-- "expired", "cancelled"...), character (whose entry, nil when unknown) } }.
-- Deposits, and a posting's buyout as one unit's price, as TiboHub.Ledger's and its Journalator provider's headers
-- describe them: not tested in game.
local Ledger = ns.Adapters.Ledger
local L = ns.L
local AUCTION_KINDS = { buy = "buy", sell = "sell", post = "post", ["return"] = "return", vendorBuy = "buy",
  vendorSell = "sell" }
ns.FlowSources = {
  setmetatable({ use = "ledger", read = function(since)
    local list = {}
    for _, e in ipairs(Ledger.Log(since)) do
      local kind = AUCTION_KINDS[e.kind]
      local trade = kind == "buy" or kind == "sell"
      local money = e.kind == "sell" and e.money and e.money - (e.cut or 0) or e.money
      if kind and e.t and e.t >= since and (e.n or 0) > 0 and (money or not trade) then
        table.insert(list, { t = e.t, kind = kind, vendor = kind ~= e.kind or nil, id = e.id, name = e.name, n = e.n,
          money = trade and money or nil, gross = e.kind == "sell" and e.money or nil,
          deposit = kind == "post" and e.deposit or nil,
          price = kind == "post" and e.money and e.money > 0 and e.money or nil,
          how = kind == "return" and e.how or nil, character = e.character })
      end
    end
    return list
  end }, { __index = function(_, field) if field == "key" then return Ledger.key end end }),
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

-- The game's name for an item, in the client's language. The game answers nil for an item it hasn't cached and asks
-- the server, so an item is asked at most twice a session: once, then again a minute after a miss (the server's
-- answer cached by then), and never after that. localNames[itemID]: the name, the time of the first miss, or false.
-- Not tested in game.
local localNames, RETRY = {}, 60
local function LocalName(itemID)
  local known = localNames[itemID]
  if known == nil or type(known) == "number" and time() - known >= RETRY then
    local getInfo = C_Item and C_Item.GetItemInfo or GetItemInfo
    local ok, name = pcall(function() return getInfo and (getInfo(itemID)) end)
    if ok and type(name) == "string" and name ~= "" then localNames[itemID] = name
    else localNames[itemID] = known == nil and time() or false end
  end
  return type(localNames[itemID]) == "string" and localNames[itemID] or nil
end

-- An English client's item names are the data's (no GetLocale: taken as English, as Core.lua does).
local function EnglishClient()
  local locale = GetLocale and GetLocale()
  return not locale or locale == "enUS" or locale == "enGB"
end

-- A kind of lots' `via`, and their order in a row's kinds; "unknown": sold without a lot (not bought or made since
-- recording began).
local VIA = { bought = L["bought"], crafted = L["crafted"], decrafted = L["disenchanting what you crafted"],
  debought = L["disenchanting what you bought"], deheld = L["disenchanting what you had"],
  unknown = L["not bought or made since"] }
local KINDS = { "bought", "crafted", "decrafted", "debought", "deheld", "unknown" }

-- One item's auction price today, before the cut, as the price addon gives it (what ns.AuctionNet takes the cut
-- from), leaving out the addons switched off (ns.PriceSkip); nil without one.
local function AuctionGross(itemID)
  local ok, price = pcall(TiboHub.Prices.Price, addonName, itemID, ns.PriceSkip())
  return ok and price or nil
end
-- The share of a listing price the seller keeps after the auction house's cut, measured from ns.AuctionNet on an
-- item that has a price (Core.lua's cut, which it doesn't export, is the same for every item): kept once found.
local keep
local function Keep(itemID)
  if not keep then
    local gross = AuctionGross(itemID)
    local net = gross and gross > 0 and ns.AuctionNet(itemID)
    if net then keep = net / gross end
  end
  return keep
end
-- The lowest listing price, a whole copper, that leaves at least `cost` after the cut; nil while no cut is known.
local function MinPrice(cost)
  if not keep then return nil end
  local price = math.max(1, math.ceil(cost / keep))
  -- keep is a ratio of floats: step to the exact copper either way.
  while price > 1 and (price - 1) * keep >= cost - 1e-6 do price = price - 1 end
  while price * keep < cost - 1e-6 do price = price + 1 end
  return price
end

-- The items the ledger follows, { [itemID] = true }: what recipes use and make, what disenchanting gives, what was
-- disenchanted, and what flowMarks puts in, less what it takes out. Anything else bought or sold (gear to wear,
-- vendored junk) is left out. And Lookup(name) -> the itemID of one of them by name (a sale's mail may have no item,
-- only its name): the data's English one, else, on a client in another language, the game's (LocalName), asked for
-- only once a name isn't the data's. An English client asks the game nothing. With `jobs` (ns.JobFlow's), what they
-- sell too, and nothing is taken out: what a job's materials cost counts whatever the marks say.
local function Tracked(log, jobs)
  local ids, names = {}, {}
  local function Add(itemID)
    if itemID and not ids[itemID] then ids[itemID], names[Name(itemID)] = true, itemID end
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
      for i = 1, #(e.r or {}), 2 do Add(e.r[i]) end
    end
  end
  for itemID, mark in pairs(TiboCraftProfitDB.flowMarks or {}) do
    if mark then Add(itemID) elseif not jobs then ids[itemID] = nil end
  end
  for _, job in ipairs(jobs or {}) do
    for _, wants in ipairs({ job.buys, job.loose }) do for itemID in pairs(wants) do Add(itemID) end end
  end
  local localized = false
  local function Lookup(name)
    if name and not names[name] and not localized and not EnglishClient() then
      localized = true
      for itemID in pairs(ids) do
        local localName = LocalName(itemID)
        if localName then names[localName] = names[localName] or itemID end
      end
    end
    return name and names[name]
  end
  return ids, Lookup
end

-- Each output's share of a disenchant's cost: { weight, ... } for r's pairs, and their sum. By value: the count
-- times its price then (v; older events have none), else today's (ns.BuyPrice); by count when any output has
-- neither, so an unpriced one isn't counted as free.
local function Shares(e)
  local weights, total, units, priced = {}, 0, 0, true
  for i = 1, #e.r, 2 do
    local k, count = (i + 1) / 2, e.r[i + 1] or 0
    local price = e.v and e.v[k] or 0
    if price <= 0 then price = (ns.BuyPrice(e.r[i])) or 0 end
    if price <= 0 then priced = false end
    weights[k], total, units = count * price, total + count * price, units + count
  end
  if priced and total > 0 then return weights, total end
  for i = 1, #e.r, 2 do weights[(i + 1) / 2] = e.r[i + 1] or 0 end
  return weights, units
end

-- The start of a period of `opts.days` days (nil: all of it).
local function PeriodStart(opts)
  local days = opts and tonumber(opts.days)
  return days and time() - days * 86400, days
end

local function Log()
  local key = (GetRealmName() or "") .. "-" .. (UnitFactionGroup("player") or "")
  return TiboCraftProfitDB.flow and TiboCraftProfitDB.flow[key]
end

-- Results kept a minute, by period: [days or "all"] = { result, time, stamp (the log's length and last entry) }.
-- Dropped by ns.FlowChanged: an integration switched (Core.lua), the ledger addon logging more (ns.FollowLedger),
-- marks, write-offs.
local cache = {}
function ns.FlowChanged() cache = {} end

-- The ledger, for the last `opts.days` days (opts or opts.days nil: since recording began). Everything is replayed
-- (first in, first out needs every lot), but only what happened in the period is counted; stock is today's. nil and
-- true while the ledger addon's log isn't ready to read (ns.LedgerReady, which drops what's kept once it is).
-- { since, days, from (the period's start, nil: all), source (the ledger addon's key, nil without one), crafts,
-- disenchants (events recorded), rows, got (every sale), unknown (of it, what sold without a known cost), cost,
-- profit (of the sales with a cost), deposits (lost on auctions that came back), used (materials spent on crafts
-- that make no item), lost (what write-offs and disenchants that gave nothing cost), net (profit less deposits, used
-- and lost), held (what's left in the flow, at cost), heldValue (of it, what has an auction price, at today's after
-- the cut) }.
-- rows: one per item, { key ("item:<id>"), itemID, name, and money per unit unless said:
--   stock (count), stockCost (all of it), stockEst (part of that cost is an estimate), avgCost (stockCost / stock;
--   nil without stock), stockValue (all of it at today's price after the cut; nil without stock or a price),
--   today, todayNet (one's auction price today, before and after the cut; nil without one), margin ((todayNet -
--   avgCost) / avgCost), minPrice (the lowest listing price whose money after the cut covers avgCost),
--   lastSold ({ t, price before the cut, n }: the latest auction sale, since recording began), lastReturned ({ t,
--   price (its posting's buyout), how }: the latest auction back unsold whose posting had a buyout),
--   in the period: sold (count), got (all, after the cut), vendorSold, vendorGot (of them, to vendors), avgSold
--   (got / sold), unknownSold, unknown (of them, sold without a lot: no known cost, count and money), cost (what the
--   others cost; nil when every one sold was unknown), est, profit (got - unknown - cost), profitMargin (profit /
--   cost), deposits, writtenOff (count), lost, lostEst, sales ({ t, n, money, cost (nil when unknown), vendor }, the
--   last 10, newest first), first, last (sale times),
--   kinds: by the kind of lot (VIA, in KINDS' order), { kind, via, stock, stockCost, sold, got, cost (nil for
--   "unknown"), profit, sources ({ { itemID, n }, ... }: for disenchanted kinds, how many came from disenchanting
--   each item, since recording began, most first) } }.
-- A row is listed when it has stock or something in the period. nil before recording began.
-- For ns.JobFlow, opts.jobs (its `jobs`) and opts.stamp: the result then has `jobs`, and no rows.
function ns.Flow(opts)
  local jobs = opts and opts.jobs
  local log = Log()
  if not log then return nil end
  ns.FollowLedger()
  local from, days = PeriodStart(opts)
  local last = log[#log]
  local stamp = #log .. ":" .. (last and last.t or 0) .. ":" .. (last and last.n or 0) .. (jobs and opts.stamp or "")
  local slot = jobs and "jobs" or days and tostring(days) or "all"
  local kept = cache[slot]
  if kept and kept.stamp == stamp and time() - kept.time < 60 then return kept.result end
  local function In(t) return not from or (t or 0) >= from end

  local source, events = Source(), {}
  if source and not ns.LedgerReady(log.since) then return nil, true end
  local ids, Lookup = Tracked(log, jobs)
  for _, e in ipairs(log) do table.insert(events, e) end
  for _, e in ipairs(source and source.read(log.since) or {}) do
    e.id = e.id or Lookup(e.name)
    if e.id and ids[e.id] then table.insert(events, e) end
  end
  -- At the same second: what was bought, then crafted, disenchanted or written off, then posted or returned, then
  -- sold.
  local RANK = { buy = 1, post = 3, ["return"] = 3, sell = 4 }
  local function Rank(e) return e.kind and RANK[e.kind] or 2 end
  local order = {} -- kept apart: the recorded events are saved as they are
  for i, e in ipairs(events) do order[e] = i end
  table.sort(events, function(a, b)
    if a.t ~= b.t then return (a.t or 0) < (b.t or 0) end
    if Rank(a) ~= Rank(b) then return Rank(a) < Rank(b) end
    return order[a] < order[b]
  end)

  local lots = {} -- [itemID] = { head = index of the oldest lot with some left, lot, ... }
  local function Push(itemID, lot)
    lots[itemID] = lots[itemID] or { head = 1 }
    table.insert(lots[itemID], lot)
  end
  -- Takes `count` of an item, oldest lots first: { { n, cost, est, kind }, ... }, the last one `loose` (no cost)
  -- for what no lot covered. `mine`(lot): those lots before the others, a job's own (`job`, its id).
  local function Take(itemID, count, mine)
    local queue, pieces = lots[itemID], {}
    local function From(wanted)
      for i = queue.head, #queue do
        if count <= 0 then break end
        local lot = queue[i]
        if lot.n > 0 and (not wanted or wanted(lot)) then
          local n = math.min(count, lot.n)
          table.insert(pieces, { n = n, cost = n * lot.c, est = lot.est, kind = lot.kind, job = lot.job })
          count, lot.n = count - n, lot.n - n
        end
      end
      while queue[queue.head] and queue[queue.head].n == 0 do queue.head = queue.head + 1 end
    end
    if queue and mine then From(mine) end
    if queue then From() end
    if count > 0 then table.insert(pieces, { n = count, loose = true, kind = "unknown" }) end
    return pieces
  end
  -- Their cost in all, pricing what no lot covered at `price` each (what it went for then; an estimate).
  local function Cost(pieces, price)
    local cost, est = 0, false
    for _, piece in ipairs(pieces) do
      cost, est = cost + (piece.loose and piece.n * (price or 0) or piece.cost), est or piece.loose or piece.est
    end
    return cost, est or nil
  end

  local rows, byKey = {}, {}
  local produced = {} -- [itemID] = { [kind] = { [item disenchanted] = count } }
  local lastSold, lastReturned = {}, {} -- [itemID] = the row's lastSold, lastReturned, whatever the period
  local result = { since = log.since, days = days, from = from, source = source and source.key, crafts = 0,
    disenchants = 0, rows = rows, got = 0, unknown = 0, cost = 0, profit = 0, deposits = 0, used = 0, lost = 0,
    held = 0, heldValue = 0 }
  -- An item's row; nil for an item out of the flow.
  local function Row(itemID)
    if not ids[itemID] then return nil end
    local key = "item:" .. itemID -- the window's keys for items start with "item:<id>"
    local row = byKey[key]
    if not row then
      row = { key = key, itemID = itemID, name = Name(itemID), sold = 0, got = 0, vendorSold = 0, vendorGot = 0,
        unknownSold = 0, unknown = 0, deposits = 0, writtenOff = 0, lost = 0, stock = 0, stockCost = 0, sales = {},
        kinds = {} }
      byKey[key] = row
      table.insert(rows, row)
    end
    return row
  end
  -- A row's part for lots of `kind` (kinds is by kind until the end).
  local function Kind(row, kind)
    local part = row.kinds[kind]
    if not part then
      part = { kind = kind, via = VIA[kind], stock = 0, stockCost = 0, sold = 0, got = 0 }
      if kind ~= "unknown" then part.cost = 0 end
      row.kinds[kind] = part
    end
    return part
  end
  -- What `itemID`'s lots lost: `cost`, in the row and the total.
  local function Lose(itemID, cost, est)
    local row = Row(itemID)
    if row and cost > 0 then
      row.lost, row.lostEst, result.lost = row.lost + cost, row.lostEst or est, result.lost + cost
    end
    return row
  end
  -- The jobs' part (ns.JobFlow): what each made or bought to sell, and what of it sold.
  local made = {} -- [job's id] = its result
  for _, job in ipairs(jobs or {}) do
    made[job.id] = { items = {}, sold = 0, got = 0, cost = 0, deposits = 0 }
  end
  local function Item(job, itemID)
    local items = made[job.id].items
    items[itemID] = items[itemID] or { made = 0, madeCost = 0, sold = 0, got = 0, cost = 0 }
    return items[itemID]
  end
  -- Shares `n` of something among the jobs that still want it (`wants`, their field, by `id`), the oldest first, those
  -- begun by `t`: fn(job, how many), with no job for the rest.
  local function Share(wants, id, n, t, fn)
    for _, job in ipairs(jobs or {}) do
      local most = n > 0 and (t or 0) >= job.t and job[wants][id] or 0
      if most > 0 then
        local part = math.min(most, n)
        job[wants][id], n = most - part, n - part
        fn(job, part)
      end
    end
    if n > 0 then fn(nil, n) end
  end
  local function PushFor(job, itemID, lot)
    if job then
      lot.job = job.id
      local item = Item(job, itemID)
      item.made, item.madeCost, item.est = item.made + lot.n, item.madeCost + lot.n * lot.c, item.est or lot.est
    end
    Push(itemID, lot)
  end
  local function OfJob(lot) return lot.job ~= nil end
  local function SoldFor(id, itemID, n, money, cost, est, t)
    local result, item = made[id], Item({ id = id }, itemID)
    item.sold, item.got, item.cost = item.sold + n, item.got + money, item.cost + cost
    result.sold, result.got, result.cost = result.sold + n, result.got + money, result.cost + cost
    result.est, result.last = result.est or est, t
  end
  local postings = {} -- ["character:itemID"] = { { n, deposit, price, left }, ... }, oldest first

  for _, e in ipairs(events) do
    if e.s then -- a craft
      local crafts, r = e.n or 0, e.r or {}
      if In(e.t) then result.crafts = result.crafts + crafts end
      local cost, est = 0, nil
      for i = 1, #r, 3 do
        local c, estimated = Cost(Take(r[i], (r[i + 1] or 0) * crafts), r[i + 2])
        cost, est = cost + c, est or estimated
      end
      local count = e.i and crafts * (e.y or 0) or 0
      if count > 0 then
        Share("crafts", e.s, crafts, e.t, function(job, n)
          PushFor(job, e.i, { n = n * e.y, c = cost / count, est = est, kind = "crafted" })
        end)
      elseif In(e.t) then
        result.used = result.used + cost
      end
    elseif e.d then -- a disenchant
      if In(e.t) then result.disenchants = result.disenchants + 1 end
      local owner
      Share("disenchants", e.d, 1, e.t, function(job) owner = job end)
      local pieces = Take(e.d, 1, owner and function(lot) return lot.job == owner.id end)
      local cost, est = Cost(pieces, e.p)
      local took = pieces[1].kind
      local kind = "de" .. (took == "crafted" and "crafted" or took == "bought" and "bought" or "held")
      local weights, total = Shares({ r = e.r or {}, v = e.v })
      if total > 0 then
        for i = 1, #e.r, 2 do
          local matID, count = e.r[i], e.r[i + 1] or 0
          if count > 0 then
            PushFor(owner, matID, { n = count, c = cost * weights[(i + 1) / 2] / total / count, est = est, kind = kind })
            produced[matID] = produced[matID] or {}
            local from = produced[matID][kind] or {}
            produced[matID][kind], from[e.d] = from, (from[e.d] or 0) + count
          end
        end
      elseif In(e.t) then -- it gave nothing
        Lose(e.d, cost, est)
      end
    elseif e.w then -- a write-off
      for _, piece in ipairs(Take(e.w, e.n or 0)) do
        local row = In(e.t) and Lose(e.w, piece.cost or 0, piece.est)
        if row then row.writtenOff = row.writtenOff + piece.n end
      end
    elseif e.kind == "buy" then
      Share("buys", e.id, e.n, e.t, function(job, n)
        PushFor(job, e.id, { n = n, c = e.money / e.n, kind = "bought" })
      end)
    elseif e.kind == "post" then
      local key = (e.character or "") .. ":" .. e.id
      postings[key] = postings[key] or {}
      table.insert(postings[key], { n = e.n, deposit = e.deposit or 0, price = e.price, left = e.n })
    elseif e.kind == "return" then
      -- Its share of the same character's latest posting of the item with some left.
      local list, post = postings[(e.character or "") .. ":" .. e.id] or {}, nil
      for i = #list, 1, -1 do
        if list[i].left > 0 then post = list[i] break end
      end
      if post then
        local n = math.min(e.n, post.left)
        post.left = post.left - n
        if post.price then lastReturned[e.id] = { t = e.t, price = post.price, how = e.how } end
        for _, job in ipairs(post.deposit > 0 and jobs or {}) do -- (the oldest job with some of it to sell)
          local item = made[job.id].items[e.id]
          if item and item.made > item.sold and e.t >= job.t then
            made[job.id].deposits = made[job.id].deposits + post.deposit * n / post.n
            break
          end
        end
        local row = In(e.t) and post.deposit > 0 and Row(e.id)
        if row then
          local lost = post.deposit * n / post.n
          row.deposits, result.deposits = row.deposits + lost, result.deposits + lost
        end
      end
    elseif e.kind == "sell" then -- each lot's share of the money
      if not e.vendor and e.gross then lastSold[e.id] = { t = e.t, price = e.gross / e.n, n = e.n } end
      local pieces, row = Take(e.id, e.n, jobs and OfJob), In(e.t) and Row(e.id)
      for _, piece in ipairs(jobs and pieces or {}) do
        local each = e.money / e.n
        if piece.job then SoldFor(piece.job, e.id, piece.n, each * piece.n, piece.cost, piece.est, e.t)
        else -- (made in a way the log hasn't, or yours from before: at what the job was to cost)
          Share("loose", e.id, piece.n, e.t, function(job, n)
            if job then SoldFor(job.id, e.id, n, each * n, job.unit * n, true, e.t) end
          end)
        end
      end
      for _, piece in ipairs(row and pieces or {}) do
        local money, part = e.money * piece.n / e.n, Kind(row, piece.kind)
        row.sold, row.got = row.sold + piece.n, row.got + money
        part.sold, part.got = part.sold + piece.n, part.got + money
        if e.vendor then row.vendorSold, row.vendorGot = row.vendorSold + piece.n, row.vendorGot + money end
        if piece.loose then
          row.unknownSold, row.unknown = row.unknownSold + piece.n, row.unknown + money
        else
          row.cost, row.est, part.cost = (row.cost or 0) + piece.cost, row.est or piece.est, part.cost + piece.cost
        end
        row.first, row.last = row.first or e.t, e.t
        local newest = row.sales[#row.sales]
        if newest and newest.of == e then -- two lots: one sale
          newest.n, newest.money = newest.n + piece.n, newest.money + money
          newest.cost = newest.cost and piece.cost and newest.cost + piece.cost
        else
          table.insert(row.sales, { of = e, t = e.t, n = piece.n, money = money, cost = piece.cost,
            vendor = e.vendor })
        end
      end
    end
  end

  if jobs then
    result = { jobs = made, source = result.source }
    cache[slot] = { result = result, time = time(), stamp = stamp }
    return result
  end

  -- What's left: every lot of an item in the flow has a row.
  for itemID, queue in pairs(lots) do
    for i = queue.head, #queue do
      local lot = queue[i]
      local row = lot.n > 0 and Row(itemID)
      if row then
        local part = Kind(row, lot.kind)
        result.held = result.held + lot.n * lot.c
        row.stock, row.stockCost = row.stock + lot.n, row.stockCost + lot.n * lot.c
        part.stock, part.stockCost = part.stock + lot.n, part.stockCost + lot.n * lot.c
        row.stockEst = row.stockEst or lot.est
      end
    end
  end
  for _, row in ipairs(rows) do
    if not Keep(row.itemID) then break end -- the cut, for minPrice
  end
  for _, row in ipairs(rows) do
    if row.cost then
      row.profit = row.got - row.unknown - row.cost
      row.profitMargin = row.cost > 0 and row.profit / row.cost or nil
      result.cost, result.profit = result.cost + row.cost, result.profit + row.profit
    end
    result.got, result.unknown = result.got + row.got, result.unknown + row.unknown
    row.avgSold = row.sold > 0 and row.got / row.sold or nil
    row.avgCost = row.stock > 0 and row.stockCost / row.stock or nil
    row.today, row.todayNet = AuctionGross(row.itemID), ns.AuctionNet(row.itemID)
    if row.todayNet and row.stock > 0 then
      row.stockValue = row.stock * row.todayNet
      result.heldValue = result.heldValue + row.stockValue
    end
    if row.avgCost then
      row.margin = row.todayNet and row.avgCost > 0 and (row.todayNet - row.avgCost) / row.avgCost or nil
      row.minPrice = MinPrice(row.avgCost)
    end
    row.lastSold, row.lastReturned = lastSold[row.itemID], lastReturned[row.itemID]
    local kinds = {}
    for _, kind in ipairs(KINDS) do
      local part = row.kinds[kind]
      if part then
        part.profit = part.cost and part.sold > 0 and part.got - part.cost or nil
        local sources = {}
        for itemID, n in pairs(produced[row.itemID] and produced[row.itemID][kind] or {}) do
          table.insert(sources, { itemID = itemID, n = n })
        end
        table.sort(sources, function(a, b) if a.n ~= b.n then return a.n > b.n end return a.itemID < b.itemID end)
        part.sources = sources
        table.insert(kinds, part)
      end
    end
    row.kinds = kinds
    local sales = {}
    for i = #row.sales, math.max(1, #row.sales - 9), -1 do
      local s = row.sales[i]
      table.insert(sales, { t = s.t, n = s.n, money = s.money, cost = s.cost, vendor = s.vendor })
    end
    row.sales = sales
  end
  result.net = result.profit - result.deposits - result.used - result.lost
  cache[slot] = { result = result, time = time(), stamp = stamp }
  return result
end

-- Puts `itemID` in the flow (`value` true), out of it (false), or back to what recipes and disenchants say (nil).
function ns.FlowMark(itemID, value)
  if type(itemID) ~= "number" then return end
  local marks = TiboCraftProfitDB.flowMarks or {}
  if value == nil then marks[itemID] = nil else marks[itemID] = value and true or false end
  TiboCraftProfitDB.flowMarks = next(marks) and marks or nil
  ns.FlowChanged()
end

-- An item's mark: true (put in the flow), false (taken out) or nil (none).
function ns.FlowMarked(itemID)
  return TiboCraftProfitDB.flowMarks and TiboCraftProfitDB.flowMarks[itemID]
end

-- Records that `count` of `itemID` left without a sale (traded, used, destroyed): its oldest lots go, their cost
-- lost. Returns whether it was recorded.
function ns.FlowWriteOff(itemID, count)
  count = tonumber(count) and math.floor(tonumber(count))
  if type(itemID) ~= "number" or not count or count < 1 then return false end
  table.insert(ns.FlowLog(), { t = time(), w = itemID, n = count })
  ns.FlowChanged()
  return true
end

-- The latest write-off of `itemID` in the log, which ns.FlowUndoWriteOff takes back: its event ({ t, w, n }) and
-- index, or nil.
function ns.FlowLastWriteOff(itemID)
  local log = Log() or {}
  for i = #log, 1, -1 do
    if log[i].w == itemID then return log[i], i end
  end
end

-- Takes the latest write-off of `itemID` out of the log, as if it had never been. Returns whether there was one.
function ns.FlowUndoWriteOff(itemID)
  local _, index = ns.FlowLastWriteOff(itemID)
  if not index then return false end
  table.remove(Log(), index)
  ns.FlowChanged()
  return true
end

-- What the jobs really cost and sold for, from the same replay, but that a sale takes what a job made before anything
-- else of the item. `jobs`, oldest first: { id, t (its start), and what it can count as its own, by what it is, each
-- used up as it's found: crafts ({ [spellID] = crafts }), disenchants and buys ({ [itemID] = count }: gear disenchanted,
-- and what is bought to sell as it is), loose ({ [itemID] = count }: what it has to sell that no event tells), unit
-- (what one of those was to cost) }. `stamp`: changes whenever they do. Returns { source (the ledger addon's key, nil
-- without one: nothing is then seen sold), jobs = { [id] = { items = { [itemID] = { made, madeCost, est, sold, got, cost
-- (of the sold) } }, sold, got (after the cut), cost, est (part of the cost is an estimate), deposits (lost on returns),
-- last (the last sale) } } }; nil before recording began, and nil and true while the ledger's log isn't ready.
function ns.JobFlow(jobs, stamp) return ns.Flow({ jobs = jobs, stamp = stamp }) end

-- What the ledger addon logs bought or sold that the flow leaves out, so a window can offer to put it in, for the
-- last `opts.days` days (as ns.Flow): { { id (nil when the log only names it), name, bought, spent, sold, got (counts,
-- and copper: a sale's after the cut), out (marked out of the flow) }, ... }, most money first. Auction trades and
-- vendor purchases; vendor sales only of items those list, or vendored junk would fill it. An entry with no id takes
-- one from another entry of that name that has one. nil before recording began.
function ns.FlowUntracked(opts)
  local log = Log()
  if not log then return nil end
  local from = PeriodStart(opts)
  local ids, Lookup = Tracked(log)
  local source = Source()
  local entries = source and source.read(log.since) or {}
  local named = {} -- name -> itemID, from the entries that carry both; false when they name two items
  for _, e in ipairs(entries) do
    if e.id and e.name then named[e.name] = (named[e.name] == nil or named[e.name] == e.id) and e.id end
  end
  local list, byKey = {}, {}
  for pass = 1, 2 do
    for _, e in ipairs(entries) do
      local id = e.id or Lookup(e.name) or named[e.name] or nil
      local vendorSale = e.vendor and e.kind == "sell"
      if (e.kind == "buy" or e.kind == "sell") and (pass == 2) == (vendorSale or false) and (not from or e.t >= from)
        and not (id and ids[id]) and (id or e.name) then
        local key = id and "item:" .. id or "name:" .. e.name
        local item = byKey[key]
        if not item and pass == 1 then
          item = { id = id, name = e.name or Name(id), bought = 0, spent = 0, sold = 0, got = 0,
            out = id and ns.FlowMarked(id) == false or false }
          byKey[key] = item
          table.insert(list, item)
        end
        if item and e.kind == "buy" then
          item.bought, item.spent = item.bought + e.n, item.spent + e.money
        elseif item then
          item.sold, item.got = item.sold + e.n, item.got + e.money
        end
      end
    end
  end
  table.sort(list, function(a, b)
    if a.spent + a.got ~= b.spent + b.got then return a.spent + a.got > b.spent + b.got end
    return a.name < b.name
  end)
  return list
end

-- A row's details, in the shape ns.RecipeDetails gives (Core.lua): a verdict when it has stock and a price today
-- (whether selling at that price loses), what you have as figures (stock, average cost, today's price, margin), how to
-- sell it (the break-even price, the last sale and return), the period's sales (`days` its days, nil: since recording
-- began), the same by origin, the latest sales, and under More detail what explains them. "~" after a cost: part of it
-- is an estimate.
local HOW = { expired = L["expired"], cancelled = L["cancelled"] }
function ns.FlowDetails(row, days)
  local money, day, C = ns.FormatMoney, ns.DAY_FORMAT, ns.DetailColors
  local d = { title = row.name, alerts = {}, figures = {}, sections = {}, lines = {}, more = L["More detail"] }
  local function Note(text, ...) table.insert(d.lines, string.format(text, ...)) end
  local rows
  local function Section(title) rows = {} table.insert(d.sections, { title = title, rows = rows }) end
  local function Row(label, value, note) table.insert(rows, { label, value, note }) end
  local function Est(text, est) return est and text .. " " .. C.grey("~") or text end
  local function Pct(fraction) return string.format("%d%%", math.floor(fraction * 100 + 0.5)) end
  local NONE = C.grey("-")
  -- Selling at today's price loses when it pays less than the stock cost (a margin under 0); at 0, no verdict.
  local priced = row.stock > 0 and row.margin and row.todayNet and row.avgCost
  local loses = priced and row.margin < 0
  if loses then
    d.verdict = { text = L["Don't sell at today's price"], tone = "bad", reason = row.minPrice
      and string.format(L["list at %s or more not to lose"], money(row.minPrice)) or "" }
  elseif priced and row.margin > 0 then
    d.verdict = { text = L["Sells at a profit today"], tone = "good", reason = "" } -- (the margin is a figure)
  end
  local margin = row.todayNet and row.avgCost and row.todayNet - row.avgCost
  -- (without stock, no cost each nor margin: only today's price)
  d.figures = { { L["Stock"], tostring(row.stock) },
    { L["Today, after the cut"], row.todayNet and money(row.todayNet) or C.grey(L["no price"]) } }
  if row.stock > 0 then
    table.insert(d.figures, 2, { L["Cost each"], row.avgCost and Est(money(row.avgCost), row.stockEst) or NONE })
    table.insert(d.figures, { L["Margin each"], margin and ns.SignedMoney(margin)
      .. (row.margin and "  " .. Pct(row.margin) or "") or NONE })
  end
  if row.today then Note(L["Today's price is after the auction house's cut: it lists at %s."], money(row.today)) end

  Section(L["Sell"])
  if row.minPrice and not loses then
    Row(L["Break-even price"], money(row.minPrice))
    Note("%s", L["Break-even price: the lowest price that pays back what one cost, after the cut."])
  end
  if row.lastSold then
    Row(L["Last sale"], money(row.lastSold.price) .. (row.lastSold.t and " · " .. date(day, row.lastSold.t) or ""))
  end
  local back = row.lastReturned
  if back then
    Row(L["Last return"], money(back.price) .. (back.t and " · " .. date(day, back.t) or "")
      .. (HOW[back.how] and " · " .. HOW[back.how] or ""))
  end

  Section(days and string.format(L["Last %d days"], days) or L["Since recording began"])
  local ahSold, ahGot = row.sold - row.vendorSold, row.got - row.vendorGot
  local function Sold(n, got) return n .. " · " .. money(got) .. (n > 1 and " " .. C.grey(string.format(L["(%s each)"],
    money(got / n))) or "") end
  if ahSold > 0 then Row(L["Sold"], Sold(ahSold, ahGot)) end
  if row.vendorSold > 0 then Row(L["To vendors"], Sold(row.vendorSold, row.vendorGot)) end
  if ahSold > 0 then Note("%s", L["Sold: what came after the auction house's cut."]) end
  if row.cost then
    local known = row.sold - row.unknownSold
    Row(L["Cost"], Est(money(row.cost), row.est) .. (known > 1 and " " .. C.grey(string.format(L["(%s each)"],
      money(row.cost / known))) or ""))
    Note("%s", L["Cost: what the ones sold cost, the oldest first."])
    if row.unknownSold > 0 then
      Row(L["No known cost"], row.unknownSold .. " · " .. money(row.unknown))
      Note("%s", L["No known cost: not seen bought or made since recording began, so Profit leaves out what they " ..
        "sold for."])
    end
    Row(row.profit < 0 and L["Loss"] or L["Profit"], ns.SignedMoney(row.profit)
      .. (row.profitMargin and "  " .. Pct(row.profitMargin) or ""))
  elseif row.sold > 0 then
    Row(L["Cost"], C.grey(L["not known"]))
    Note("%s", L["No cost known: TiboCraftProfit didn't see these bought or made since it began recording."])
  end
  if row.deposits > 0 then Row(L["Deposits lost"], C.red(money(row.deposits))) end
  if row.writtenOff > 0 then Row(L["Written off"], C.red(tostring(row.writtenOff))) end
  if row.lost > 0 then
    Row(L["Lost"], C.red(Est(money(row.lost), row.lostEst)))
    Note("%s", L["Lost: the cost of what was written off or disenchanted for nothing."])
  end
  if row.deposits > 0 then Note("%s", L["Deposits lost: on auctions that came back unsold."]) end

  -- By origin: one row a kind of lot, what it has left (else what it sold) as its value, the rest under it, where
  -- disenchanted ones came from included: a kind's name is long, its value has little room. With one kind, only which,
  -- under More detail: the rest is the figures' and the period's.
  Section(L["By origin"])
  for _, part in ipairs(row.kinds) do
    local parts = {}
    if part.stock > 0 then
      table.insert(parts, string.format(L["%d left at %s"], part.stock, money(part.stockCost / part.stock)))
    end
    if part.sold > 0 then
      table.insert(parts, string.format(L["sold %d"], part.sold) .. (part.profit and " · "
        .. ns.SignedMoney(part.profit) or ""))
    end
    local names = {}
    for _, source in ipairs(part.sources) do
      table.insert(names, string.format("%s (%d)", Name(source.itemID), source.n))
    end
    local from = #names > 0 and string.format(L["from %s"], table.concat(names, ", ")) or nil
    if #row.kinds > 1 then
      local under = { parts[2] }
      table.insert(under, from)
      Row(part.via, parts[1] or "", #under > 0 and table.concat(under, " · ") or nil)
    else
      Note(L["Origin: %s."], part.via .. (from and ", " .. from or ""))
    end
  end

  if #row.sales > 0 then
    local first, last = date(day, row.first), date(day, row.last)
    Section(first == last and string.format(L["Sales, %s"], first) or string.format(L["Sales, %s to %s"], first, last))
    for i = 1, math.min(5, #row.sales) do
      local sale = row.sales[i]
      Row(date(day, sale.t), sale.n .. " · " .. money(sale.money) .. (sale.vendor and " " .. C.grey(L["(vendor)"])
        or ""))
    end
  end
  if row.est or row.stockEst or row.lostEst then
    Note("%s", L["~: estimated, as some materials weren't seen bought: they count at their price when you crafted."])
  end
  for i = #d.sections, 1, -1 do
    if #d.sections[i].rows == 0 then table.remove(d.sections, i) end
  end
  return d
end

