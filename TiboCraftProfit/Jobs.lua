local addonName, ns = ...

-- The jobs: what the player set out to make, from What to do's rows or a batch of any recipe, followed to its sale.
-- What a job takes is written down when it's added, so it stays as it was while the gold and the prices change; what is
-- left of it is worked out from what you hold (ns.Owned) or have in the mail (ns.InMail) and from the crafts and disenchants Record.lua notes.
-- TiboCraftProfitDB.jobs["realm-faction"] = { last = the latest id given, then the jobs, oldest first }. A job:
--   { id, t (when it was added), key (its row's: a recipe's spell ID, or "item:<id>"), name, itemID (its icon's), n (how
--     many to make or buy now), base (how many its steps, cost and profit were worked out for), cost, profit (nil: not
--     known), learn (what learning its recipe was to cost, in cost), steps, closed (when it was finished, nil while it's open) }
-- A step, in the order to do them, its counts for `base`:
--   { act, n (how many times, or of the item), done, was (what `done` was before it was marked as done by hand), who (the
--     character), item (what it makes, mails, disenchants or sells), spellID, to (a mail's), vendor (true: sold to one),
--     about (true: `n` is an average), price (a sale's: what each was to be listed at, Planned's), from (where its vendor stands), fee (what a trainer asks to teach it), uses = { { itemID, count (for all n), vendor (true:
--     bought from one), made (true: an earlier step gives it, or you have it already: never bought) } } }
--   act: "learn" (a recipe), "craft", "convert" (by using items), "mail", "disenchant" or "sell".
-- Crafts and disenchants count themselves, on any of your characters; the oldest job that wants one gets it. Sales do
-- too with a ledger addon (ns.JobFlow, Flow.lua, which also says what a job really cost and made; ns.YourAuctions, what
-- is listed), when their mail is opened. Mails and conversions, and sales without one, are marked by hand.
-- License: GPL-3.0-or-later.

local L = ns.L
local Market, Lists = ns.Adapters.Market, ns.Adapters.Lists

-- This realm and faction's jobs; with `make`, begun when there are none.
local NONE = {}
local function Jobs(make)
  local key = (GetRealmName() or "") .. "-" .. (UnitFactionGroup("player") or "")
  if make then
    TiboCraftProfitDB.jobs = TiboCraftProfitDB.jobs or {}
    TiboCraftProfitDB.jobs[key] = TiboCraftProfitDB.jobs[key] or { last = 0 }
  end
  return TiboCraftProfitDB.jobs and TiboCraftProfitDB.jobs[key] or NONE
end
ns.Jobs = Jobs

local function Changed() if ns.RefreshJobs then ns.RefreshJobs() end end

-- How many times a step is to be done, at the job's number now.
local function Times(job, step) return math.max(1, math.ceil(step.n * job.n / job.base - 1e-9)) end
local function Left(job, step) return math.max(0, Times(job, step) - step.done) end

-- Closes a job once nothing is left of it.
local function Settle(job)
  for _, step in ipairs(job.steps) do if Left(job, step) > 0 then return end end
  job.closed = job.closed or time()
end

-- Adding one ---------------------------------------------------------------------------------------------------------

-- A craft's steps from its chain (Advice.lua's Chain): each recipe with what it uses, and a mail to each other character
-- that needs some of what it makes.
local function ChainSteps(steps, chain, batch, crafter)
  local vendor = {}
  for _, m in ipairs(batch.vendor) do vendor[m.itemID] = true end
  for i, link in ipairs(chain) do
    local who, uses = link.who or crafter, {}
    for _, m in ipairs(link.bought) do
      table.insert(uses, { itemID = m.itemID, count = m.count, vendor = vendor[m.itemID] })
    end
    for _, m in ipairs(link.made) do table.insert(uses, { itemID = m.step.item, count = m.count, made = true }) end
    table.insert(steps, { act = link.spellID and "craft" or link.convert and "convert" or "disenchant", spellID = link.spellID,
      item = link.item, n = math.ceil(link.times), done = 0, who = who, uses = uses })
    local mails = {}
    for later = i + 1, #chain do
      local to = chain[later].who or crafter
      for _, m in ipairs(chain[later].made) do
        if m.step == link and to ~= who then
          if not mails[to] then
            mails[to] = { act = "mail", item = link.item, n = 0, done = 0, who = who, to = to,
              uses = { { itemID = link.item, count = 0, made = true } } }
            table.insert(steps, mails[to])
          end
          mails[to].n = mails[to].n + math.ceil(m.count)
          mails[to].uses[1].count = mails[to].n
        end
      end
    end
  end
end

-- What each of what a job sells was to be listed at, by its cost and profit when it was added, and whether that's an
-- estimate; nil when not known, or for a vendor. Of what a disenchant gives, the main material's share of it, by today's
-- prices: exact when it gives nothing else, or on the day (AddJob keeps it; jobs from before that don't have it).
local function Planned(job)
  local step, before = job.steps[#job.steps], job.steps[#job.steps - 1]
  if step.price then return step.price, false end
  if step.act ~= "sell" or step.vendor or not (job.cost and job.profit) then return nil end
  local got = (job.cost + job.profit) / (1 - ns.AH_CUT)
  if not step.about then return got / step.n, false end
  local _, outcomes = ns.DisenchantValue(before.item)
  local all, main = 0, nil
  for _, o in ipairs(outcomes or {}) do
    if not o.price then return nil end
    all = all + o.chance / 100 * (o.min + o.max) / 2 * o.price
    if o.itemID == step.item then main = o.price end
  end
  if not main or all <= 0 then return nil end
  return main * got / before.n / all, #outcomes > 1
end

-- The steps of a row (ns.Advice's shape), nil for a kind that is no job: a zone to farm, a bid that may be lost, a
-- profession to raise first.
local NO_JOB = { farm = true, bid = true, goal = true }
local function Steps(row)
  if NO_JOB[row.kind] or row.gone then return nil end
  local steps, r, me = {}, row.spellID and ns.Recipes[row.spellID], ns.MyName()
  local function Sell(item, count, who, uses, about)
    table.insert(steps, { act = "sell", item = item, n = math.max(1, math.floor(count + 1e-9)), done = 0, who = who,
      vendor = row.soldTo == "vendor" or nil, about = about, uses = uses or {} })
  end
  local function Disenchant(item, count, who, uses)
    table.insert(steps, { act = "disenchant", item = item, n = count, done = 0, who = who, uses = uses })
    local main, each = ns.DisenchantMain(item)
    Sell(row.saleItem or main or item, (each or 1) * count, who, nil, true)
  end
  local function Made(item, count) return { { itemID = item, count = count, made = true } } end
  if r and row.chain then
    local crafter = row.crafter or me
    if row.learn then
      table.insert(steps, { act = "learn", spellID = row.spellID, item = row.pattern or r.m[1], n = 1, done = 0,
        who = crafter, fee = not row.pattern and row.learn or nil, uses = row.pattern and { { itemID = row.pattern, count = 1,
          vendor = ns.VendorSupply(row.pattern) and true or nil } } or {} })
    end
    ChainSteps(steps, row.chain, row.batch, crafter)
    local item, count = r.m[1], math.max(1, math.floor(ns.Yield(r) * row.crafts + 1e-9))
    if row.soldTo == "disenchant" then
      local who = row.who or crafter
      if who ~= crafter then
        table.insert(steps, { act = "mail", item = item, n = count, done = 0, who = crafter, to = who, uses = Made(item, count) })
      end
      Disenchant(item, count, who, Made(item, count))
    else
      Sell(item, count, crafter, Made(item, count))
    end
    return steps
  end
  if not row.itemID then return nil end
  local count, who = row.count or 1, row.who or me
  local vendor = (row.kind == "goods" or row.kind == "resell") or nil
  local uses = { { itemID = row.itemID, count = count, vendor = vendor, made = row.kind == "have" or nil } }
  if row.kind == "deal" or row.soldTo == "disenchant" then
    Disenchant(row.itemID, count, who, uses)
  elseif row.kind == "convert" then
    table.insert(steps, { act = "convert", item = row.saleItem, n = row.times, done = 0, who = who, uses = uses })
    Sell(row.saleItem, row.saleCount or 1, who, Made(row.saleItem, row.saleCount or 1))
  else
    Sell(row.itemID, count, who, uses)
  end
  local place = vendor and row.vendor
  steps[1].from = place and place.name .. (ns.VendorPlace(place) and " · " .. ns.VendorPlace(place) or "") or nil
  return steps
end
function ns.CanJob(row) return not (NO_JOB[row.kind] or row.gone) end

-- Whether an open job has a row's key.
function ns.HasJob(key)
  for _, job in ipairs(Jobs()) do if job.key == key and not job.closed then return true end end
  return false
end

-- Adds a row of ns.Advice as a job, and returns it; nil when it can't be one.
function ns.AddJob(row)
  local steps = Steps(row)
  if not steps then return nil end
  local jobs, n = Jobs(true), row.crafts or row.count or 1
  jobs.last = jobs.last + 1
  local r = row.spellID and ns.Recipes[row.spellID]
  local job = { id = jobs.last, t = time(), key = row.key, name = row.name, itemID = r and r.m[1] or row.itemID, n = n,
    base = n, cost = row.cost, profit = row.profit, learn = row.learn, steps = steps }
  steps[#steps].price = Planned(job)
  table.insert(jobs, job)
  Changed()
  return job
end

-- Adds the rows of What to do's plan (`list`) that no open job has yet: how many it added, and how many it had.
function ns.AddPlan(list)
  local added, had = 0, 0
  for _, row in ipairs(list) do
    if row.plan and ns.HasJob(row.key) then had = had + 1
    elseif row.plan and ns.AddJob(row) then added = added + 1 end
  end
  return added, had
end

-- What one craft is to sell for, its price today counted at the usual one at most (never under a vendor's), and how many
-- times that today's is, when over. Sell: Safe has its own limit.
local function AtMostUsual(e, sellTo)
  if e.soldTo == "disenchant" and sellTo ~= "desafe" then
    e = ns.AtUsual(e)
    return e.revenue, e.atUsual
  elseif e.soldTo == "auction" and sellTo ~= "safe" then
    local item = e.recipe.m[1]
    local usual, price = ns.UsualPrice(item), ns.AuctionPrice(item)
    if usual and price > usual then return math.max(e.revenue * usual / price, e.vendorValue or 0), price / usual end
  end
  return e.revenue
end

-- Adds `crafts` crafts of a recipe, sold as `sellTo` says (ns.Evaluate's); `who` makes them when you know it's not this
-- character. The job, and a line to say when today's price was over the usual one; nil and why when it can't be a job.
function ns.AddRecipeJob(spellID, crafts, sellTo, who)
  local r = ns.Recipes[spellID]
  if not r.m then return nil, L["It makes nothing to sell."] end
  local e = ns.Evaluate(spellID, sellTo, crafts)
  local batch, crafter = e.batch or ns.Batch(spellID, crafts), who or ns.MyName()
  local chain = ns.CraftChain(batch, spellID, crafter, crafts)
  if not chain then return nil, L["One of its materials binds to who makes it, and another character needs it."] end
  local revenue, over = AtMostUsual(e, sellTo)
  local profit = revenue and batch.cost and revenue * crafts - batch.cost or nil
  return ns.AddJob({ key = spellID, spellID = spellID, name = r.n, kind = "craft", chain = chain, batch = batch,
    crafts = crafts, crafter = crafter, soldTo = e.soldTo, cost = batch.cost,
    who = e.soldTo == "disenchant" and select(3, ns.WhoDisenchants(r.m[1], spellID)) or nil,
    profit = profit }), over and profit and string.format(L["Counted at the usual price, as today's is %d%% above it: %s in all."],
    math.floor((over - 1) * 100 + 0.5), ns.SignedMoney(math.floor(profit + 0.5))) or nil
end

-- Changing them ------------------------------------------------------------------------------------------------------

-- One craft of a recipe made, or one item disenchanted (Record.lua): the oldest open job that wants one counts it.
local function Count(act, field, id)
  for _, job in ipairs(Jobs()) do
    for _, step in ipairs(not job.closed and job.steps or NONE) do
      if step.act == act and step[field] == id and Left(job, step) > 0 then
        step.done, step.was = step.done + 1, nil
        Settle(job)
        return Changed()
      end
    end
  end
end
function ns.JobCrafted(spellID) Count("craft", "spellID", spellID) end
function ns.JobDisenchanted(itemID)
  for _, job in ipairs(Jobs()) do
    for _, step in ipairs(not job.closed and job.steps or NONE) do
      for _, use in ipairs(step.act == "disenchant" and Left(job, step) > 0 and step.uses or NONE) do
        if use.itemID == itemID then
          step.done, step.was = step.done + 1, nil
          Settle(job)
          return Changed()
        end
      end
    end
  end
end

-- Marks a row's steps (ns.JobRows') as done, or takes that back (always with `undo`): whether they are done now.
function ns.MarkJob(row, undo)
  local left = false
  for _, s in ipairs(undo and NONE or row.steps) do left = left or Left(s.job, s.step) > 0 end
  for _, s in ipairs(row.steps) do
    local job, step = s.job, s.step
    if left and Left(job, step) > 0 then
      step.was, step.done = step.done, Times(job, step)
      Settle(job)
    elseif not left and (step.was or not undo) then
      step.done, step.was, job.closed = step.was or 0, nil, nil
    end
  end
  Changed()
  return left
end

-- Sets how many a job makes; its steps, cost and profit follow in proportion.
function ns.SetJobCount(job, n)
  job.n = math.max(1, math.min(999, math.floor(n)))
  job.closed = nil
  Settle(job)
  Changed()
end

-- Finishes a job as it is, or opens it again.
function ns.CloseJob(job)
  job.closed = not job.closed and time() or nil
  Changed()
end

function ns.DeleteJob(job)
  local jobs = Jobs()
  for i, other in ipairs(jobs) do
    if other == job then table.remove(jobs, i) break end
  end
  Changed()
end

-- What they really made -----------------------------------------------------------------------------------------------

local function SellStep(job) return job.steps[#job.steps] end
-- A step's count without what was marked by hand.
local function Seen(step) return step.was or step.done end

-- What each job can count as its own in the ledger's replay (ns.JobFlow's `jobs`), and a stamp of it.
local function Trackers()
  local list, stamp = {}, {}
  for _, job in ipairs(Jobs()) do
    local sell, maker, craft = SellStep(job), nil, nil
    for i = #job.steps - 1, 1, -1 do
      local step = job.steps[i]
      if step.act ~= "mail" and step.act ~= "learn" then maker = maker or step end
      if step.act == "craft" then craft = craft or step end
    end
    local units = Times(job, sell)
    local track = { id = job.id, t = job.t, crafts = {}, disenchants = {}, buys = {}, loose = {},
      unit = ((job.cost or 0) - (job.learn or 0)) / math.max(1, sell.n) }
    if craft then track.crafts[craft.spellID] = Seen(craft) end
    local bought = not maker and sell or maker and maker.act == "disenchant" and not craft and maker or nil
    for _, use in ipairs(bought and bought.uses or NONE) do
      if not use.made then track.buys[use.itemID] = Times(job, bought) end
    end
    for _, use in ipairs(maker and maker.act == "disenchant" and maker.uses or NONE) do
      track.disenchants[use.itemID] = Seen(maker)
    end
    -- What no event tells: made some other way and marked so, or yours from before. Not of a job given up.
    local loose = maker and (maker.done - Seen(maker)) * sell.n / maker.n
      or not maker and sell.uses[1] and sell.uses[1].made and units or 0
    if loose > 0 and not (job.closed and Left(job, sell) > 0) then track.loose[sell.item] = math.ceil(loose) end
    table.insert(list, track)
    table.insert(stamp, table.concat({ "", job.id, job.t, job.n, job.closed and 1 or 0 }, ":"))
    for _, step in ipairs(job.steps) do table.insert(stamp, step.done .. "," .. Seen(step)) end
  end
  return list, table.concat(stamp, " ")
end

-- What the ledger says of the jobs: ns.JobFlow's, each with `extra` (how many it has to sell that no event tells:
-- Trackers' loose), nil when there's nothing to ask or it can't say; and whether sales are seen at all.
local function Followed()
  if #Jobs() == 0 or not ns.JobFlow then return nil, false end
  local trackers, stamp = Trackers()
  local extra = {}
  for _, track in ipairs(trackers) do extra[track.id] = select(2, next(track.loose)) or 0 end -- (used up as it reads)
  local flow, reading = ns.JobFlow(trackers, stamp)
  for id, r in pairs(flow and flow.jobs or NONE) do r.extra = extra[id] end
  return flow and flow.jobs, flow ~= nil and flow.source ~= nil, reading
end

-- How many a job has made or bought and not sold yet, by its part of the ledger (`r`): of what it sells (`only`), or of
-- all that disenchanting gave.
local function Unsold(job, step, r, only)
  local left, own = r and r.extra or 0, {}
  for _, before in ipairs(job.steps) do -- (the gear it disenchants isn't for sale)
    for _, use in ipairs(before.act == "disenchant" and before.uses or NONE) do own[use.itemID] = true end
  end
  for itemID, item in pairs(r and r.items or NONE) do
    if not own[itemID] and (step.about and not only or itemID == step.item) then left = left + item.made - item.sold end
  end
  return math.max(0, left)
end

-- What a job really made, from its part of the ledger: { profit (of what sold, less deposits lost and what learning the
-- recipe took), cost, got, sold, est, deposits, all (true: all it made has sold) }; nil while nothing of it has.
local function Real(job, followed)
  local r = followed and followed[job.id]
  if not r or r.sold == 0 then return nil end
  local learned = 0
  for _, step in ipairs(job.steps) do
    if step.act == "learn" and step.done > 0 then learned = job.learn or step.fee or 0 end
  end
  return { profit = r.got - r.cost - r.deposits - learned, cost = r.cost + learned, got = r.got, sold = r.sold, est = r.est,
    deposits = r.deposits, all = Left(job, SellStep(job)) == 0 and Unsold(job, SellStep(job), r) == 0, items = r.items }
end

-- What a job should make at its number now, nil when not known.
local function Expected(job) return job.profit and job.profit * job.n / job.base end

-- Counts the sales the ledger saw, in the steps not marked by hand.
local function CountSales(followed)
  for _, job in ipairs(Jobs()) do
    local step, r = SellStep(job), followed[job.id]
    local item = r and r.items[step.item]
    if step.was == nil and not job.closed and r and r.sold > 0 then
      if step.about then -- (how many it gives isn't known before: all of it sold, once it's all disenchanted)
        local over = Unsold(job, step, r) == 0
        for i = 1, #job.steps - 1 do over = over and Left(job, job.steps[i]) == 0 end
        if over then step.done = Times(job, step) end
      elseif item then
        step.done = math.max(step.done, math.min(Times(job, step), item.sold))
      end
      Settle(job)
    end
  end
end

-- What to list it at --------------------------------------------------------------------------------------------------

-- The least to list one of an item at not to lose, when it cost `cost`.
local function Least(cost) return cost and math.max(1, math.ceil(cost / (1 - ns.AH_CUT) - 1e-6)) or nil end

-- What one of a step's item cost: what the ledger saw it cost, else what it was to cost; nil when neither is known (what
-- a disenchant is still to give).
local function UnitCost(job, step, followed)
  local r = followed and followed[job.id]
  local item = r and r.items[step.item]
  if item and item.made > 0 then return item.madeCost / item.made, item.est end
  if step.about or not job.cost then return nil end
  return (job.cost - (job.learn or 0)) / step.n, true
end

-- What to list one at: { price, least (not to lose), low (the lowest auction now), loses (true: that one is under
-- `least`, so `price` is `least`), usual (true: the usual price, under the lowest auction), vendor (what a vendor pays, when it's more than the auction leaves) }; nil without a
-- price nor a cost. `own`: the price of your cheapest auction of it: when that is the lowest, the same again.
local function ListAt(itemID, cost, own)
  local suggested, least, low = ns.SuggestedPrice(itemID), Least(cost), ns.AuctionPrice(itemID)
  if not (suggested or least) then return nil end
  local price = suggested and suggested.price
  if suggested and suggested.under and own and own <= low then price = low end
  local loses = price and least and price < least or nil
  return { price = price and not loses and price or least, least = least, low = low, loses = loses,
    usual = suggested and suggested.capBy and not loses or nil,
    vendor = suggested and suggested.vendor and ns.SellValue(itemID) or nil }
end

-- What your characters have of an item on the auction house: { on (how many), back (true: the last thing heard of it is
-- that some came back unsold), own (the price of the cheapest), sold (how many sold, their mail not there yet), arrives
-- (when it is, nil: not known), over (how many ran out of time or sold, and their mail, which the game keeps 30 days,
-- hasn't been taken), came (of those, how many the Auctions tab had as sold), seen (when the Auctions tab said so, the oldest; nil: only the ledger did) }. What was posted and
-- hasn't sold or come back is the ledger's, which knows only by the mail taken; which of it is up or sold, the Auctions
-- tab's as last seen (ns.AuctionsSeen), and for what was posted since, or by who hasn't opened it, how long it lasts.
local MAIL_DAYS, JUST_POSTED = 30, 60 -- (seconds: the tab may not have it yet)
local function Listed(itemID)
  local mine, out, last, tabs = ns.YourAuctions(itemID), { on = 0, sold = 0, over = 0, came = 0 }, 0, {}
  local from = time() - ns.AuctionHours(itemID) * 3600
  for _, lot in ipairs(mine and mine.posted or NONE) do
    local tab = lot.who and tabs[lot.who]
    if tab == nil and lot.who then
      tab = ns.AuctionsSeen(itemID, lot.who) or false
      tabs[lot.who] = tab
    end
    local recent = lot.t > from - MAIL_DAYS * 86400
    if tab and lot.t <= tab.t then
      if recent then
        tab.left = (tab.left or 0) + lot.left
        if lot.t > tab.t - JUST_POSTED then tab.new = (tab.new or 0) + lot.left end
        if lot.left > 0 and lot.price then tab.own = math.min(tab.own or lot.price, lot.price) end
      end
    elseif lot.t > from then
      out.on = out.on + lot.left
      if lot.left > 0 and lot.price then out.own = math.min(out.own or lot.price, lot.price) end
    elseif recent then
      out.over = out.over + lot.left
    end
    last = math.max(last, lot.t)
  end
  for _, tab in pairs(tabs) do
    if tab and tab.left then
      local on = math.min(tab.on, tab.left)
      local sold = math.min(tab.sold, tab.left - on)
      local new = math.min(tab.new or 0, tab.left - on - sold)
      out.on, out.sold, out.over = out.on + on + new, out.sold + sold, out.over + tab.left - on - sold - new
      -- (those not sold then may be in the mail too: only what is left over them is sure to have sold)
      out.came = out.came + math.min(tab.came, math.max(0, tab.left - tab.unsold - sold - new))
      if on + new > 0 and tab.own then out.own = math.min(out.own or tab.own, tab.own) end
      if sold > 0 then
        if tab.arrives then out.arrives = math.max(out.arrives or 0, tab.arrives) else out.unknown = true end
      end
      out.seen = math.min(out.seen or tab.t, tab.t)
    end
  end
  if out.unknown then out.arrives = nil end
  out.back = mine and mine.returned and mine.returned.time > last or false
  return out
end

-- What is left -------------------------------------------------------------------------------------------------------

-- What each open step can count on, the oldest job first and nothing counted twice: { [step] = { need = { [itemID] = for
-- what's left }, have = { [itemID] = of it, what you hold }, here = { [itemID] = of that, on who does the step }, ready
-- (how many times it can be done with all that), now (and with what is on who does it), mail (true: some of it is in the
-- mail), and of a sale at the auction
-- house, with a ledger: listed (how many are on it), back (true: some came back), sent (how many sold, their mail
-- on its way), arrives (when it's there), over (how many ran out of time or sold and
-- whose mail is still to take: Listed), came (of those, how many are known to have sold) } }, and what to buy, in the
-- order it's first needed: { { itemID, vendor, need, have, from, steps = { { job, step, need } } } }.
-- `followed`: Followed's, nil without a ledger. Third value: what no job counts on of what you hold, { [itemID] = { [name]
-- = count } }, only of the items some job asked for.
local function State(followed)
  local states, buys, byItem, pool, mail, listed = {}, {}, {}, {}, {}, {}
  -- Up to `count` of an item: from who needs it, then from their mail, then from the others and theirs. How many, and of
  -- them those on who needs it and those in the mail.
  local function Take(itemID, who, count)
    if not pool[itemID] then
      pool[itemID], mail[itemID] = {}, {}
      for name, held in pairs(select(2, ns.Owned(itemID))) do pool[itemID][name] = held end
      for name, held in pairs(select(2, ns.InMail(itemID))) do mail[itemID][name] = held end
    end
    local taken = 0
    local function From(held, name)
      local n = math.min(count - taken, held[name] or 0)
      if n > 0 then held[name], taken = held[name] - n, taken + n end
      return n
    end
    local here, mailed = From(pool[itemID], who), From(mail[itemID], who)
    for _, held in ipairs({ pool[itemID], mail[itemID] }) do
      local names = {}
      for name in pairs(held) do table.insert(names, name) end
      table.sort(names)
      for _, name in ipairs(names) do
        local n = From(held, name)
        if held == mail[itemID] then mailed = mailed + n end
      end
    end
    return taken, here, mailed
  end
  for _, job in ipairs(Jobs()) do
    for _, step in ipairs(not job.closed and job.steps or NONE) do
      if step.act == "learn" and step.done == 0 and step.who == ns.MyName() and ns.IsKnown(step.spellID) then
        step.done = 1
        Settle(job)
      end
      local left = Left(job, step)
      if left > 0 then
        local s = { need = {}, have = {}, here = {}, ready = left, now = left }
        states[step] = s
        -- What is for sale: some of it on the auction house, and the rest to list, whoever has it.
        local seen, toList = step.act == "sell" and followed and not step.vendor, nil
        if seen then
          local r = followed[job.id]
          if not listed[step.item] then listed[step.item] = Listed(step.item) end
          local on = listed[step.item]
          toList = Unsold(job, step, r, true) -- (yours from before, or to wear, aren't the job's)
          if not step.about then toList = math.min(left, toList) end
          s.listed = math.min(toList, on.on)
          on.on, toList = on.on - s.listed, toList - s.listed
          s.sent = math.min(toList, on.sold)
          on.sold, toList = on.sold - s.sent, toList - s.sent
          s.arrives = s.sent > 0 and on.arrives or nil
          s.ready = Take(step.item, step.who, toList)
          s.now, s.back = s.ready, on.back and s.ready > 0 or nil
          s.over = math.min(toList - s.ready, on.over) -- (what you hold isn't waiting anywhere)
          s.came = math.min(s.over, on.came)
          on.over, on.came = on.over - s.over, on.came - s.came
        end
        if step.about and not seen then -- (what its disenchants have given, by the average)
          local before = job.steps[#job.steps - 1]
          Take(step.item, step.who, math.floor(Times(job, step) * before.done / Times(job, before)))
        end
        for _, use in ipairs(step.uses) do
          local each = use.count / step.n
          local need, have, here = math.ceil(each * left - 1e-9), nil, nil
          if seen then -- (bought to sell as it is: what the ledger saw bought needs no buying, wherever it is)
            local r = followed[job.id]
            local got = r and r.items[use.itemID] and r.items[use.itemID].made or 0
            have = need - math.min(need, math.max(0, Times(job, step) - got))
            here = have
          else
            local mailed
            have, here, mailed = Take(use.itemID, step.who, need)
            s.mail = s.mail or mailed > 0 or nil
            if have < need then s.ready = math.min(s.ready, math.floor(have / each + 1e-9)) end
            if here < need then s.now = math.min(s.now, math.floor(here / each + 1e-9)) end
          end
          s.need[use.itemID], s.have[use.itemID], s.here[use.itemID] = need, have, here
          if not use.made then
            local buy = byItem[use.itemID]
            if not buy then
              buy = { itemID = use.itemID, vendor = use.vendor, need = 0, have = 0, steps = {} }
              byItem[use.itemID] = buy
              table.insert(buys, buy)
            end
            buy.need, buy.have, buy.from = buy.need + need, buy.have + have, buy.from or step.from
            table.insert(buy.steps, { job = job, step = step, need = need, have = have })
          end
        end
      end
    end
  end
  return states, buys, pool
end

-- What the materials still missing cost now, one at its price today: copper, and whether some has no price.
local function Missing(buy)
  local price = ns.BuyPrice(buy.itemID) or buy.vendor and ns.Items[buy.itemID] and ns.Items[buy.itemID].b or nil
  if price == 0 then price = nil end
  return price and price * (buy.need - buy.have), price
end

-- What the open jobs have taken already, for What to do (Advice.lua) not to count on it again: { cost (what they still
-- have to spend: copper), sells = { [itemID] = how many they are still to list }, buys = { [itemID] = how many they
-- are still to buy at the auction house }, uses = { [key] = true } (Advice.lua's Uses: a recipe until it's all crafted, an
-- item until it's all bought, a cooldown with who has it), free(itemID, who, count) (how many of `count` in someone's
-- bags no job counts on) }.
function ns.JobsHold()
  local followed, seen = Followed()
  if followed and seen then CountSales(followed) end
  local states, buys, pool = State(seen and followed or nil)
  local hold = { cost = 0, sells = {}, buys = {}, uses = {} }
  for _, buy in ipairs(buys) do
    local count = buy.need - buy.have
    if count > 0 then
      hold.cost = hold.cost + (Missing(buy) or 0)
      if not buy.vendor then hold.buys[buy.itemID] = count end
      for _, s in ipairs(buy.steps) do
        if s.need > s.have then
          if type(s.job.key) ~= "number" then hold.uses[s.job.key] = true end
          if s.step.act == "disenchant" then hold.uses["item:" .. buy.itemID] = true end
        end
      end
    end
  end
  for _, job in ipairs(Jobs()) do
    for _, step in ipairs(not job.closed and job.steps or NONE) do
      local left, s = Left(job, step), states[step]
      if left > 0 and step.act == "sell" then
        local r = step.about and s.listed and followed[job.id]
        local sold = r and r.items[step.item] and r.items[step.item].sold or 0 -- (those by count are out of `left`)
        left = left - (s.listed or 0) - (s.sent or 0) - sold
        if not step.vendor and left > 0 then hold.sells[step.item] = (hold.sells[step.item] or 0) + left end
      elseif left > 0 then
        if type(job.key) == "number" then hold.uses[tostring(job.key)] = true end
        if step.act == "learn" then hold.cost = hold.cost + (step.fee or 0) end
        local cooldown = step.act == "craft" and select(2, ns.Cooldown(step.spellID))
        if cooldown then hold.uses[cooldown .. " " .. step.who] = true end
      end
    end
  end
  function hold.free(itemID, who, count)
    return pool[itemID] and math.min(count, pool[itemID][who] or 0) or count
  end
  return hold
end

-- Drawing them -------------------------------------------------------------------------------------------------------

local Kit = TiboKit -- (no Kit.Hex in tools/golden.lua, which loads none of it)
local function Paint(color, text) return Kit and Kit.Hex and Kit.Hex(Kit[color]) .. text .. "|r" or text end
local function First(name) return ns.FirstName(name) end
local function JobName(job) return job.n > 1 and job.n .. " " .. job.name or job.name end

-- What a step's section is called with the tasks together, and what comes before its item with the jobs apart.
local TITLES = { learn = L["%s: learn"], craft = L["%s: craft"], convert = L["%s: convert"],
  mail = L["Mail to %s"], disenchant = L["%s: disenchant"] }
local ACTS = { learn = L["Learn"], craft = L["Craft"], convert = L["Convert"], mail = L["Mail"],
  disenchant = L["Disenchant"], sell = L["Sell"] }
local VERBS = { learn = L["Learn: %s"], craft = L["Craft: %s"], convert = L["Convert into: %s"], mail = L["Mail: %s"],
  disenchant = L["Disenchant: %s"], sell = L["Sell: %s"] }
local ORDER = { learn = 1, craft = 2, convert = 3, mail = 4, disenchant = 5, sell = 6 }

local function Verb(step) return step.vendor and L["Sell to a vendor: %s"] or VERBS[step.act] end
local function StepName(step)
  return step.spellID and ns.Recipes[step.spellID].n or ns.ItemName(step.item)
end

-- How a task stands: the text of its State column. `s`: its steps' states added up.
local function Standing(act, left, s, who)
  if left == 0 then return Paint("C_BOUND", L["done"]) end
  if s.listed and (s.ready > 0 or s.listed > 0 or s.sent > 0 or s.over > 0) then -- (at what price, when there is something to list)
    local parts = {}
    if s.ready > 0 then
      parts[1] = Paint("C_GOLD", string.format(s.back and L["list again: %d"] or L["to list: %d"], s.ready))
        .. (s.price and " " .. string.format(L["at %s"], ns.FormatMoney(s.price)) or "")
    end
    if s.over > 0 then table.insert(parts, Paint("C_GOLD", string.format(L["open the mail: %d"], s.over))) end
    if s.sent > 0 then
      local wait = s.arrives and s.arrives - time()
      table.insert(parts, Paint("C_BOUND", wait and wait > 0 and string.format(L["sold: %d, mail in %s"], s.sent, ns.Ago(wait))
        or string.format(L["sold: %d, mail on its way"], s.sent)))
    end
    if s.listed > 0 then table.insert(parts, Paint("C_MUTED", string.format(L["%d listed"], s.listed))) end
    return table.concat(parts, ", ")
  end
  if act == "learn" then return s.now > 0 and Paint("C_BOUND", L["ready"]) or L["waiting for the recipe"] end
  if act == "sell" and s.about and (s.waits or not s.listed) then return s.waits and L["waiting for the disenchants"] or Paint("C_BOUND", L["ready"]) end
  if s.now >= left then return Paint("C_BOUND", L["ready"]) end
  if s.now > 0 then return Paint("C_BOUND", string.format(L["ready: %d"], s.now)) end
  if s.ready > 0 then return s.mail and L["take it from the mail"] or string.format(L["not on %s yet"], First(who)) end
  return Paint("C_MUTED", act == "craft" and L["waiting for materials"] or L["not ready yet"])
end

-- How far a step is: how many are done, of how many, and whether that is an average (what disenchanting is still to
-- give). A sale counts what sold, its mail taken (the ledger's) or not (`state`'s sent and came); once all is disenchanted,
-- what that gave is known. Only to show: step.done is what closes a job.
local function Progress(job, step, state, followed)
  local done, times = math.min(step.done, Times(job, step)), Times(job, step)
  if step.act ~= "sell" or step.was ~= nil or done == times then return done, times, step.about end
  local r, about = followed and followed[job.id], step.about
  if about and r and r.items[step.item] then
    done, about = r.items[step.item].sold, nil
    for i = 1, #job.steps - 1 do about = about or Left(job, job.steps[i]) > 0 or nil end
    if not about then times = math.max(1, done + Unsold(job, step, r, true)) end
  end
  if state and state.listed then done = done + state.sent + state.came end
  return math.min(done, times), times, about
end
local function ProgressText(done, times, about) return done .. " / " .. (about and "~" or "") .. times end

-- A row of the list for some steps that are one task: { task = true, key, act, who, itemID, spellID, name, steps, stock
-- ("8 / 20"), gives (how it stands), yellow (what for), marked (true:
-- all done by hand, which can be taken back), byHand (true: it can be done now, and nothing sees it done but the player),
-- indent (true: under its job), profit and real (by task, a sale's: what its jobs should make, and { profit, est }, what
-- they have made, nil while nothing sold), and of a sale the ledger follows: listed, back, sent, over, seen (when the Auctions tab was), at (ListAt's) }.
local function StepRow(key, steps, states, name, followed)
  local first = steps[1].step
  local row = { task = true, key = key, act = first.act, who = first.who, spellID = first.spellID, name = name,
    itemID = first.act ~= "learn" and first.spellID and ns.Recipes[first.spellID].m[1] or first.item, steps = steps,
    times = 0, done = 0, left = 0, now = 0, ready = 0, marked = true }
  local sum = { now = 0, ready = 0 }
  for _, s in ipairs(steps) do
    local state, left = states[s.step], Left(s.job, s.step)
    local done, times, about = Progress(s.job, s.step, state, followed)
    row.times, row.done, row.left, s.left = row.times + times, row.done + done, row.left + left, times - done
    row.average = row.average or about
    row.marked = row.marked and s.step.was ~= nil
    if state then sum.now, sum.ready, sum.mail = sum.now + state.now, sum.ready + state.ready, sum.mail or state.mail end
    if state and state.listed then
      sum.listed, sum.back = (sum.listed or 0) + state.listed, sum.back or state.back
      sum.over, sum.sent = (sum.over or 0) + state.over, (sum.sent or 0) + state.sent
      sum.arrives = state.arrives or sum.arrives
      local cost, est = UnitCost(s.job, s.step, followed)
      if cost and cost > (row.unit or 0) then row.unit, row.unitEst = cost, est end -- (the dearest: none of them loses)
    end
    if s.step.about then -- (what a disenchant gives: there once those are done)
      sum.about = true
      for _, before in ipairs(s.job.steps) do
        if before.act == "disenchant" and Left(s.job, before) > 0 then sum.waits = true end
      end
    end
  end
  row.about, row.now, row.ready, row.listed, row.back = sum.about, sum.now, sum.ready, sum.listed, sum.back
  row.over, row.sent = sum.over, sum.sent
  if sum.listed then
    local on = Listed(row.itemID)
    row.at, row.seen = ListAt(row.itemID, row.unit, on.own), on.seen
    sum.price = row.at and row.at.price
  end
  row.stock = ProgressText(row.done, row.times, row.average)
  row.gives = Standing(row.act, row.left, sum, row.who)
  row.byHand = row.left > 0 and (row.now > 0 and not (row.about and sum.waits))
    and (row.act == "mail" or row.act == "convert" or row.act == "sell" and not row.listed) or nil
  return row
end

local function For(steps)
  local seen, names = {}, {}
  for _, s in ipairs(steps) do
    if not seen[s.job] then seen[s.job] = true table.insert(names, JobName(s.job)) end
  end
  return names[1] .. (#names > 1 and " +" .. #names - 1 or "")
end

local function BuyRow(key, buy, name)
  local cost, price = Missing(buy)
  return { task = true, key = key, act = "buy", itemID = buy.itemID, name = name, steps = buy.steps, buy = buy,
    stock = buy.have .. " / " .. buy.need, gives = Paint("C_GOLD", string.format(L["missing %d"], buy.need - buy.have)),
    yellow = For(buy.steps), missing = cost, price = price }
end

-- The list: ns.Flow's place with Show: jobs. `group`: "task" (every job's tasks of a kind together) or "job" (each job
-- with its own under it). Returns its rows, with header rows ({ header, title, value }), and { open, closed, profit (what
-- the open ones should make), soFar (what they have made, nil while nothing of them has sold), missing (what's left to buy costs), unpriced (true: more than that), buys (how many
-- things), real and planned (what the finished ones whose sales were seen made, and should have), toList (how many
-- items), reading (true: the ledger's log isn't ready) }.
function ns.JobRows(group, search)
  local followed, seen, reading = Followed()
  if followed and seen then CountSales(followed) end
  local states, buys = State(seen and followed or nil)
  local jobs, rows = Jobs(), {}
  local info = { open = 0, closed = 0, profit = 0, missing = 0, buys = 0, toList = 0, reading = reading }
  search = (search or ""):lower()
  local function Found(name) return search == "" or name:lower():find(search, 1, true) ~= nil end
  for _, job in ipairs(jobs) do
    local sold = states[SellStep(job)]
    if sold and sold.listed then info.toList = info.toList + sold.ready end
    if job.closed then
      info.closed = info.closed + 1
      local real = Real(job, followed)
      if real and job.profit then
        info.real, info.planned = (info.real or 0) + real.profit, (info.planned or 0) + Expected(job)
      end
    else
      local real = Real(job, followed)
      info.open, info.profit = info.open + 1, info.profit + (Expected(job) or 0)
      if real then info.soFar = (info.soFar or 0) + real.profit end
    end
  end
  for _, buy in ipairs(buys) do
    if buy.have < buy.need then
      local cost = Missing(buy)
      info.buys, info.missing, info.unpriced = info.buys + 1, info.missing + (cost or 0), info.unpriced or not cost
    end
  end
  local function Section(title, list, value)
    if #list == 0 then return end
    table.insert(rows, { header = true, title = title, value = value and value > 0 and value or nil })
    for _, row in ipairs(list) do table.insert(rows, row) end
  end
  local function JobRow(job)
    local left, times, progress = 0, #job.steps, {}
    for i, step in ipairs(job.steps) do
      if Left(job, step) > 0 then left = left + 1 end
      progress[i] = ProgressText(Progress(job, step, states[step], followed))
    end
    return { task = true, key = "job:" .. job.id, job = job, progress = progress, real = Real(job, followed), itemID = job.itemID, name = Paint("C_GOLD", JobName(job)),
      stock = times - left .. " / " .. times, gives = job.closed and Paint("C_MUTED", left > 0 and L["finished by hand"] or L["finished"])
        or left == 1 and L["1 step left"] or string.format(L["%d steps left"], left),
      profit = Expected(job) }
  end
  if group == "job" then
    for _, job in ipairs(jobs) do
      if not job.closed then
        local own, found = { JobRow(job) }, Found(job.name)
        for _, buy in ipairs(buys) do
          local part = { itemID = buy.itemID, vendor = buy.vendor, from = buy.from, need = 0, have = 0, steps = {} }
          for _, s in ipairs(buy.steps) do
            if s.job == job then
              part.need, part.have = part.need + s.need, part.have + s.have
              table.insert(part.steps, s)
            end
          end
          if part.have < part.need then
            local name = ns.ItemName(buy.itemID)
            found = found or Found(name)
            local row = BuyRow("job:" .. job.id .. ":buy:" .. buy.itemID, part, string.format(L["Buy: %s"], name))
            row.indent = true
            row.yellow = First(part.steps[1].step.who)
            table.insert(own, row)
          end
        end
        for i, step in ipairs(job.steps) do
          found = found or Found(StepName(step))
          local row = StepRow("job:" .. job.id .. ":" .. i, { { job = job, step = step } }, states,
            string.format(Verb(step), StepName(step)), followed)
          row.indent = true
          row.yellow = step.act == "mail" and First(step.who) .. " > " .. First(step.to) or First(step.who)
          table.insert(own, row)
        end
        for _, row in ipairs(found and own or {}) do table.insert(rows, row) end
      end
    end
  else
    local lists, costs = { {}, {} }, { 0, 0 } -- the auction house's, the vendors'
    for _, buy in ipairs(buys) do
      local name, at = ns.ItemName(buy.itemID), buy.vendor and 2 or 1
      if buy.have < buy.need and Found(name) then
        table.insert(lists[at], BuyRow("buy:" .. buy.itemID, buy, name))
        costs[at] = costs[at] + (lists[at][#lists[at]].missing or 0)
      end
    end
    Section(L["Buy at the auction house"], lists[1], costs[1])
    Section(L["Buy from vendors"], lists[2], costs[2])
    -- One section for each kind of step and character, and in it a row for each thing, whichever jobs it's for.
    local sections, byKey = {}, {}
    for at, job in ipairs(jobs) do
      for _, step in ipairs(not job.closed and job.steps or NONE) do
        if Left(job, step) > 0 and Found(StepName(step)) then
          local who = step.act == "mail" and step.to or step.act ~= "sell" and step.who or step.vendor and "vendor" or ""
          local key = step.act .. ":" .. who
          local section = byKey[key]
          if not section then
            section = { act = step.act, who = who, at = at, tasks = {} }
            byKey[key] = section
            table.insert(sections, section)
          end
          local id = key .. ":" .. (step.spellID or step.item) .. (step.act == "mail" and ":" .. step.who or "")
            .. (step.about and ":about" or "")
          if not section.tasks[id] then
            section.tasks[id] = { key = id, name = StepName(step), steps = {} }
            table.insert(section.tasks, section.tasks[id])
          end
          table.insert(section.tasks[id].steps, { job = job, step = step })
        end
      end
    end
    local me = ns.MyName()
    table.sort(sections, function(a, b)
      if a.act ~= b.act then return ORDER[a.act] < ORDER[b.act] end
      if (a.who == me) ~= (b.who == me) then return a.who == me end
      return a.who < b.who
    end)
    for _, section in ipairs(sections) do
      local list = {}
      for _, task in ipairs(section.tasks) do
        local row = StepRow(task.key, task.steps, states, task.name, followed)
        row.yellow = For(task.steps)
        for _, s in ipairs(section.act == "sell" and task.steps or NONE) do -- (what its jobs make: each has one sale)
          local real, expected = Real(s.job, followed), Expected(s.job)
          if real then
            row.real = row.real or { profit = 0 }
            row.real.profit, row.real.est = row.real.profit + real.profit, row.real.est or real.est
          end
          if expected then row.profit = (row.profit or 0) + expected end
        end
        table.insert(list, row)
      end
      Section(section.act == "sell" and (section.who == "vendor" and L["Sell to a vendor"] or L["Sell at the auction house"])
        or string.format(TITLES[section.act], First(section.who)), list)
    end
  end
  local closed = {}
  for i = #jobs, 1, -1 do
    if jobs[i].closed and Found(jobs[i].name) then table.insert(closed, JobRow(jobs[i])) end
  end
  Section(L["Finished"], closed)
  return rows, info
end

-- The list's columns (UI.lua's FLOW_COLUMNS, the same shape, but a title may be a function), over the rows' fields.
function ns.JobColumns(money, signed)
  return {
    name = { L["Task"], tip = L["What is left to do. Click one for which jobs it's for and what it takes; with the " ..
      "auction house open, something to buy or sell is searched there too, and a craft of yours opens in your profession window."] },
    stock = { L["Progress"], tip = L["How many are done, of how many; of something to buy, how many you hold, of how many the " ..
      "crafts still to make take. ~: what disenchanting gives on average."], width = 72 },
    gives = { L["State"], tip = L["Whether it can be done now with what you hold: ready: 5, five of them. Not on Khamul " ..
      "yet: another of your characters has what it takes. To list: what isn't on the auction house yet, and at what " ..
      "price, each; list again: some came back unsold. Sold, by the auction house's Auctions tab as you last had it: its mail is on its way."] },
    yellow = { function() return ns.JobsByJob() and L["Who"] or L["For"] end, tip = function()
      return ns.JobsByJob() and L["Which of your characters does it."] or L["The job it's for, and how many more."]
    end, width = 210 },
    profit = { L["Expected"], function(e) return e.profit and signed(math.floor(e.profit + 0.5)) or "" end,
      tip = L["What the job should make once all of it sells, by the prices of when you added it."] },
    revenue = { L["Made"], function(e)
      if e.real then return signed(math.floor(e.real.profit + 0.5)) .. (e.real.est and " " .. Paint("C_MUTED", "~") or "") end
      return e.job and e.job.closed and Paint("C_MUTED", "?") or ""
    end, tip = L["What it has really made so far: what sold, after the cut, less what that cost you. A sale counts when " ..
      "you open its mail. ?: finished, and its sales weren't seen. ~: part of its cost is an estimate."] },
    perHour = { L["To buy"], function(e) return e.missing and money(e.missing) or "" end,
      tip = L["What the ones you still miss cost at today's lowest price."] },
  }
end

local function Money(copper) return copper and ns.FormatMoney(math.floor(copper + 0.5)) or "-" end
local function Held(itemID)
  local total, where = ns.Holding(itemID)
  return total > 0 and total .. " (" .. where .. ")" or "0"
end

-- What an item could sell at on another day, by its lowest auction on each of the last days scanned: { price (what at
-- least half of them reached; when that's under `least`, `least`), days (how many reached it), of (how many are known) },
-- the price nil when none reached `least`; nil with too few days known. An estimate: nothing says those days come back.
-- A week, no more: over two, a price that is falling reads as one that comes back.
local SPAN, SPAN_LEAST = 7, 4
local function OtherDays(itemID, least)
  local lows, newest = ns.DailyLows(itemID)
  local list, days = {}, 0
  for day, low in pairs(lows) do if day > newest - SPAN then table.insert(list, low) end end
  if #list < SPAN_LEAST then return nil end
  table.sort(list)
  local price = math.max(list[math.floor(#list / 2) + 1], least or 0)
  for _, low in ipairs(list) do if low >= price then days = days + 1 end end
  return { price = days > 0 and price or nil, days = days, of = #list }
end

-- The price of what a sale's row sells: rows for the one you listed it at (the last since the job was added), the one its
-- jobs counted on, today's, when that's another, what other days say and what it sells for over the region, each with what it leaves; and the verdict: whether it's still worth
-- selling, nil when what they cost isn't known.
local function Prices(row, at)
  local rows, sum, units, about, since = {}, 0, 0, nil, math.huge
  for _, s in ipairs(row.steps) do
    local price, est = Planned(s.job)
    local n = Left(s.job, s.step)
    if price and n > 0 then sum, units, about = sum + price * n, units + n, about or est end
    since = math.min(since, s.job.t)
  end
  local planned, posted = units > 0 and sum / units or nil, nil
  local mine = ns.YourAuctions(row.itemID)
  for _, lot in ipairs(mine and mine.posted or NONE) do
    if lot.price and lot.t >= since and (not posted or lot.t >= posted.t) then posted = lot end
  end
  local function Leaves(price)
    return (row.unitEst and "~" or "") .. ns.SignedMoney(math.floor(price * (1 - ns.AH_CUT) - row.unit + 0.5))
  end
  local function Add(label, price, note)
    table.insert(rows, { label, Money(price), note .. (row.unit and " " .. string.format(L["Each leaves %s."], Leaves(price)) or "") })
  end
  if posted then Add(L["You listed it at"], posted.price, string.format(L["The last time, %s ago."], ns.Ago(time() - posted.t))) end
  if planned then
    Add(L["The job counted on"], planned, about and L["An estimate: the job is from before this was kept."] or L["When you added it."])
  end
  local now, age = at.loses and at.low or at.price, at.low and ns.AuctionAge(row.itemID)
  local known = posted and posted.price or planned
  if not known or math.abs(known - now) >= 1 or (age or 0) > 0 then
    Add(L["Now"], now, (at.usual and L["The usual one: the lowest auction asks more."] or L["By the lowest auction."])
      .. (age and " " .. (age == 0 and L["Seen today."] or string.format(L["Seen %d days ago: scan again."], age)) or ""))
  end
  local other, usual = OtherDays(row.itemID, at.least), ns.UsualPrice(row.itemID)
  local days = usual and select(3, ns.UsualPrice(row.itemID))
  usual = usual and string.format(L["Its median over %d days, by %s: %s."], days, ns.Adapters.Pace.name, Money(usual))
  if other and other.price then
    Add(L["On another day"], other.price, string.format(L["An estimate: the lowest auction was at that or more on %d of the last %d days scanned."],
      other.days, other.of) .. (now >= other.price and " " .. L["Today it is too."] or "") .. (usual and " " .. usual or ""))
  elseif other then
    table.insert(rows, { L["On another day"], "-", string.format(L["On none of the last %d days scanned did it reach what these cost."], other.of)
      .. (usual and " " .. usual or "") })
  elseif usual then
    Add(L["On another day"], (ns.UsualPrice(row.itemID)), usual)
  end
  -- The only one of sales, not of what others ask; but over every auction house of the region.
  local sold, addon = ns.RegionPrice(row.itemID)
  if sold then Add(L["Sold over the region at"], sold, string.format(L["What it really sold for on average, by %s."], addon)) end
  if at.vendor then
    return rows, { tone = "care", text = L["Better to a vendor"], reason = string.format(L["A vendor pays more for one: %s."], Money(at.vendor)) }
  elseif at.loses then
    return rows, { tone = "bad", text = L["Not at today's price"], reason = string.format(L["The lowest auction, %s, is under " ..
      "what these cost: wait, or list at %s or more."], Money(at.low), Money(at.least)) }
  elseif row.unit then
    local less = planned and now < planned * 0.9
    return rows, { tone = less and "care" or "good", text = less and L["Still pays, but less"] or L["Still pays"],
      reason = string.format(L["Each leaves %s at today's price."], Leaves(now))
        .. (planned and " " .. string.format(L["The job counted on %s."], Leaves(planned)) or "") }
  end
  return rows
end

-- What a row's details say (ns.RecipeDetails' shape, Core.lua).
function ns.JobDetails(row)
  local d = { title = row.name, alerts = {}, figures = {}, sections = {}, lines = {} }
  if row.job then
    local job, steps, real = row.job, {}, row.real
    local part = job.n / job.base
    local planned = job.profit and math.floor(job.profit * part + 0.5)
    d.figures = { { L["Profit expected"], planned and ns.SignedMoney(planned) or "-" },
      { L["Cost expected"], Money(job.cost and job.cost * part) } }
    if real then
      local profit, about = math.floor(real.profit + 0.5), real.est and " " .. Paint("C_MUTED", "~") or ""
      table.insert(d.figures, 1, { real.all and L["Profit made"] or L["Profit so far"], ns.SignedMoney(profit) .. about })
      table.insert(d.figures, 2, { L["Sold for"], Money(real.got) })
      if real.all and planned then
        local over = profit - planned
        d.verdict = { tone = profit <= 0 and "bad" or over < 0 and "care" or "good",
          text = string.format(profit < 0 and L["It lost %s"] or L["It made %s"], Money(math.abs(profit))),
          reason = string.format(over < 0 and L["%s less than expected."] or L["%s more than expected."], Money(math.abs(over))) }
      end
      local sold, ids = {}, {}
      for itemID, item in pairs(real.items) do if item.sold > 0 then table.insert(ids, itemID) end end
      table.sort(ids)
      for _, itemID in ipairs(ids) do
        local item = real.items[itemID]
        table.insert(sold, { ns.ItemName(itemID), item.sold .. " · " .. Money(item.got), string.format(L["They cost %s."],
          Money(item.cost)) })
      end
      if real.deposits > 0 then table.insert(sold, { L["Deposits lost"], Money(real.deposits) }) end
      table.insert(d.sections, { title = L["What sold"], rows = sold })
      if real.est then table.insert(d.lines, L["~: estimated, as some materials weren't seen bought: they count at their " ..
        "price when you crafted."]) end
    end
    for i, step in ipairs(job.steps) do
      table.insert(steps, { i .. ". " .. (step.vendor and L["Sell to a vendor"] or ACTS[step.act]), row.progress[i], StepName(step) .. " · " .. (step.act == "mail" and string.format(L["From %s to %s."],
        First(step.who), First(step.to)) or First(step.who) .. (step.from and ". " .. step.from or "")) })
    end
    table.insert(d.sections, { title = L["Steps"], rows = steps })
    table.insert(d.lines, string.format(L["Added %s ago, at the prices of then."], ns.Ago(time() - job.t)))
    return d
  end
  local wanted = {}
  for _, s in ipairs(row.steps) do
    local text = s.need and string.format(L["%d of them"], s.need) or string.format(L["%d left"], s.left)
    table.insert(wanted, { JobName(s.job), text })
  end
  if row.act == "buy" then
    local buy = row.buy
    d.figures = { { L["Missing"], tostring(buy.need - buy.have) }, { L["One costs now"], Money(row.price) } }
    table.insert(d.sections, { title = L["For"], rows = wanted })
    table.insert(d.sections, { title = L["What you have"], rows = { { L["You hold"], Held(buy.itemID) },
      { L["The jobs take"], tostring(buy.need) } } })
    if buy.from then table.insert(d.lines, buy.from) end
    table.insert(d.lines, L["Bags and banks count, as Settings, Prices says, and so does what you bought or have in the mail."])
    return d
  end
  local at = row.at
  if row.listed then
    d.figures = { { L["To list"], tostring(row.ready) }, { L["Listed now"], tostring(row.listed) },
      { L["List each at"], Money(at and at.price) }, { L["Not to lose, from"], (at and at.least and Money(at.least) or "-")
        .. (row.unitEst and at and at.least and " " .. Paint("C_MUTED", "~") or "") } }
    if row.real then
      table.insert(d.figures, { L["Profit so far"], ns.SignedMoney(math.floor(row.real.profit + 0.5))
        .. (row.real.est and " " .. Paint("C_MUTED", "~") or "") })
      table.insert(d.figures, { L["Profit expected"], row.profit and ns.SignedMoney(math.floor(row.profit + 0.5)) or "-" })
    end
    if row.back then table.insert(d.alerts, L["Some came back unsold: list them again."]) end
    if row.over > 0 then
      table.insert(d.alerts, string.format(L["The auction of %d is over, sold or not: their mail says. Once you take it, the " ..
        "sold count and the rest are to list again."], row.over))
    end
  else
    d.figures = { { L["Done"], row.stock }, { L["Ready now"], row.about and "-" or tostring(row.now) } }
  end
  if at and at.price and row.left > 0 then
    local prices, verdict = Prices(row, at)
    d.verdict = verdict
    table.insert(d.sections, { title = L["Price of each"], rows = prices })
  end
  table.insert(d.sections, { title = L["For"], rows = wanted })
  local takes, order = {}, {}
  for _, s in ipairs(row.steps) do
    local left = Left(s.job, s.step)
    for _, use in ipairs(left > 0 and not row.listed and s.step.uses or NONE) do
      if not takes[use.itemID] then takes[use.itemID] = 0 table.insert(order, use.itemID) end
      takes[use.itemID] = takes[use.itemID] + math.ceil(use.count / s.step.n * left - 1e-9)
    end
  end
  local materials = {}
  for _, itemID in ipairs(order) do
    table.insert(materials, { ns.ItemName(itemID), tostring(takes[itemID]), string.format(L["You hold %s."], Held(itemID)) })
  end
  if #materials > 0 then table.insert(d.sections, { title = L["What is left takes"], rows = materials }) end
  local fee = row.steps[1].step.fee
  if fee then table.insert(d.lines, L["From a trainer."] .. " " .. ns.FormatMoney(fee)) end
  if row.act == "craft" or row.act == "disenchant" then
    table.insert(d.lines, L["It counts by itself as you make them, on any of your characters."])
  elseif row.listed then
    table.insert(d.sections, { title = L["What you have"], rows = { { L["You hold"], Held(row.itemID) },
      { L["Sold"], row.stock } } })
    if row.sent > 0 then
      table.insert(d.sections[#d.sections].rows, { L["Sold, mail on its way"], tostring(row.sent) })
    end
    local deposit, hours = ns.Deposit(row.itemID, math.max(1, row.ready))
    if deposit and deposit > 0 then
      table.insert(d.sections[#d.sections].rows, { L["Deposit"], string.format(L["%d h · %s"], hours, Money(deposit)) })
    end
    table.insert(d.lines, string.format(L["The price is 1c under the lowest auction (the same, when that is yours), or the " ..
      "usual one when that's lower, and never one that loses. Sales, listings and returns come from %s: a sale's money counts when you open its mail."],
      ns.Adapters.Ledger.name))
    table.insert(d.lines, row.seen and string.format(L["What is up and what sold: by the auction house's Auctions tab, as you had it %s ago."],
      ns.Ago(time() - row.seen)) or L["Open the auction house's Auctions tab to know what sold before its mail arrives."])
  elseif row.act == "sell" then
    table.insert(d.lines, row.steps[1].step.vendor and L["Mark it as done once it's sold."]
      or string.format(L["Mark it as done once it's sold. With %s loaded, sales count by themselves."], ns.Adapters.Ledger.name))
  end
  return d
end

-- The details with nothing selected.
function ns.JobsIdle()
  return L["Jobs are what you set out to make. Add them from What to do (the whole plan, or one of its rows) or from any " ..
    "recipe's details: Add to jobs.\n\nBy task puts together what every job needs: one trip to the auction house, then one " ..
    "character's crafts after another's. By job shows each one with its own steps, to change how many it makes, finish " ..
    "it or delete it.\n\nCrafts and disenchants count by themselves, on any of your characters. Sales do too, with a " ..
    "ledger addon, when you open their mail; mails are marked by hand. What you hold is given to the oldest job first.\n\nShow has the Results too: what you hold and what " ..
    "each sale really made."]
end

-- The status bar's line. `info`: ns.JobRows'.
local function Made(info)
  if info.reading then return " " .. string.format(L["Reading what %s logged..."], ns.Adapters.Ledger.name) end
  return info.real and " " .. string.format(L["The finished ones made %s, of %s expected."],
    ns.SignedMoney(math.floor(info.real + 0.5)), ns.FormatMoney(math.floor(info.planned + 0.5))) or ""
end
function ns.JobsStatus(info)
  if info.open == 0 then
    return L["No open jobs. Add them from What to do or from a recipe's details."]
      .. (info.closed > 0 and " " .. string.format(L["%d finished."], info.closed) or "") .. Made(info)
  end
  return string.format(info.open == 1 and L["%d open job, %s of profit expected."] or L["%d open jobs, %s of profit expected."],
    info.open, ns.FormatMoney(math.floor(info.profit + 0.5))) .. " "
    .. (info.soFar and string.format(L["Made so far: %s."], ns.SignedMoney(math.floor(info.soFar + 0.5))) .. " " or "")
    .. (info.buys == 0 and L["Nothing left to buy."]
    or string.format(L["Left to buy: about %s."], ns.FormatMoney(math.floor(info.missing + 0.5)))
      .. (info.unpriced and " " .. L["Some of it has no price."] or ""))
    .. (info.toList > 0 and " " .. string.format(L["To list: %d."], info.toList) or "") .. Made(info)
end

-- What the open jobs still miss: from the auction house, { { itemID, count } } and as text, and from vendors, as text.
local function ToBuy()
  local followed, seen = Followed()
  local _, buys = State(seen and followed or nil)
  local items, names, vendors = {}, {}, {}
  for _, buy in ipairs(buys) do
    local count = buy.need - buy.have
    if count > 0 then
      table.insert(buy.vendor and vendors or names, count .. "x " .. ns.ItemName(buy.itemID))
      if not buy.vendor then table.insert(items, { itemID = buy.itemID, count = count }) end
    end
  end
  return items, names, vendors
end

-- The same list as a line to paste into the addon that takes them so (TiboHub.Lists), nil when nothing is missing; and
-- whether there is such an addon, not switched off. Named by the minute: a list with an old one's name would keep what
-- that one counted as bought.
function ns.CanCopyJobs()
  return TiboHub.Has("lists.Line") == true and not (TiboCraftProfitDB.off or NONE)[Lists.key]
end
function ns.JobsLine()
  return Lists.Line(addonName .. " " .. date("%m-%d %H.%M"), (ToBuy()))
end

-- One shopping list in the auction addon with what every open job still misses from the auction house, in place of the
-- last one of the jobs: its name is its own (one ns.OwnLists knows), for a recipe's list not to take its place. Returns the lines that say what it did.
function ns.JobsListName() return addonName .. ": " .. L["jobs"] end
function ns.JobsShopping()
  local items, names, vendors = ToBuy()
  local terms, said = {}, {}
  for _, item in ipairs(items) do table.insert(terms, Market.SearchTerm(ns.ItemName(item.itemID), item.count)) end
  if #terms > 0 then
    Market.MakeList(ns.JobsListName(), terms)
    table.insert(said, string.format(L["%s list \"%s\" for every open job: %s"], Market.name, ns.JobsListName(),
      table.concat(names, ", ")))
  else
    table.insert(said, L["The open jobs need nothing from the auction house."])
  end
  if #vendors > 0 then table.insert(said, string.format(L["From vendors: %s"], table.concat(vendors, ", "))) end
  return said
end

-- What you hold changed: what is left to buy and what can be made now did too.
local frame = CreateFrame("Frame")
pcall(frame.RegisterEvent, frame, "BAG_UPDATE_DELAYED")
frame:SetScript("OnEvent", Changed)
