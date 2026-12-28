local addonName, ns = ...

-- The What to do view's logic: every way of making gold now that TiboCraftProfit can price, in one ranking. It plans
-- nothing of its own: crafts to sell or to disenchant come from ns.Rank (at their best batch, the materials they make on
-- the way included, and here also those got by disenchanting: Extract), gear to disenchant from ns.DisenchantDeals, recipes to resell from ns.VendorRecipes,
-- and what takes no profession from ns.Trades (Trades.lua); recipes to learn are crafts whose first batch also pays for learning them.
-- ns.Advice(opts) -> rows: first the plan's (plan), which the character's gold pays for all together, no market or
-- auction counted twice (Fit; none in a search or among what's hidden, as it's of everything), then the others, then the doubtful ones (doubt), each by worth; and { plan = { count,
-- cost, expected, seconds } (the plan's in all, the deposits in cost), waiting = crafts left out because a cooldown isn't ready, limited = items
-- left out by the limits (rate to seconds), limitedBest = the most one of those leaves on average, goals = recipes that
-- would pay with more skill, or whose vendor asks for something else than gold or for how much isn't known, within the limits too (not in `limited`), by perDay (kind
-- "goal", their learn not in cost: perDay, and skill and needs, or from, the vendor as the data has it), stops = every resale's, to ask their trips,
-- jobs = the rows left out because an open job has them, or their cooldown or auction, kept = the gold set aside for what
-- the open jobs still have to buy }. What those are to sell counts against the market as what you have listed does
-- (ns.JobsHold, in SIZES' `jobs` while it plans).
-- opts: { who ("me", or "all": your other characters' recipes, for the materials too, and Enchanting), goal (ns.AdviceGoals' key), max (the
--   most copper to spend on one; nil: any), search, off ({ [kind] = true }: the kinds not wanted), rate (what an hour of
--   your time is worth, in copper: taken from what each makes; nil: nothing), least (the least it makes on average, in
--   copper), margin (the least total profit, in % of the cost: a batch is cut to what still makes it), sure (the least Confidence), seconds (the longest: a batch is cut to it, a trip over it left out; nil: a
--   batch of half an hour, any trip), hidden (true: only the rows the player hid, ns.HideAdvice) }
-- A row, its money for the whole batch in copper:
--   { key (as the other views': a recipe's spell ID, or "item:<id>"), name, kind ("craft", "disenchant": crafted, then
--     disenchanted; "deal": bought, then disenchanted; "resell"; "learn": a recipe to learn and craft; and ns.Trades'
--     "flip", "vendor", "bid", "convert", "goods", "have" and "farm", with its fields), spellID, itemID (what isn't a craft's), known,
--     color, cooldowns (as ns.Rank's), sellTo, soldTo (ns.Evaluate's), crafts, crafter (who makes it), who
--     (who disenchants it), cost, revenue, profit, chance (that it sells, 0 to 1), guess (true: no evidence of that),
--     worth (what it's ranked by: expected less
--     its time at `rate`), timed (the same, at HOUR without a rate: what the plan goes by), hourly (expected an hour, its time with HANDLING's), loss (what's lost if it doesn't, listed again
--     for less: Back; under 0 when that still pays), expected (profit and loss, each by its chance, and by `stocked`), confidence, why (the reasons
--     of its chance: a list), seconds (nil: not known),
--     sells (the chance that it sells at all, whatever the price), deposit (what listing it takes), fallen (what it
--     leaves if the sale brings SIZES' `falls` less), fewer (the same with fewer crafts: Sized), saleItem (a deal's or a resale's: what's listed), usual (true: counted at the usual price, today's being well
--     over it), batch (ns.Batch's), chain (a craft's steps, Chain's), stop, vendor (a resale's, ns.VendorRecipes'),
--     unsure (true: it takes a cooldown not known to be ready), instead (the name of the row above that takes its cooldown: out of the plan), size (SIZES' it was planned with), stocked (a resale's: the chance the vendor has it, 0 to 1), had, visits
--     (ns.VendorOdds'), together (true: planned with all your characters; nil: with the played one alone, which "all" lists too when that's better), extracted (true: disenchanting gives some of its materials; plain
--     is then the same row without it, nil when that doesn't pay), learn (what learning it costs, in cost and
--     loss), pattern (the item that teaches it, nil: a trainer), doubt (why it's no solid advice, nil when it is: Doubt), paid and days (on how many of the
--     days scanned a craft would have paid: Paid; nil when too few are known), path (the names of who takes part, in order),
--     casters ([spellID] = who casts it, of the chain's crafts), plan (true: in the plan), bought (what the plan's rows
--     before it buy, { [itemID] = count }, when it was planned after them), ahead (how many of what it sells the open
--     jobs are still to list, nil: none), again (a craft's: again(n) is the row for n
--     crafts, or nil) }
-- What it takes as it is today: another character's crafts are priced with the played one's Legacy perks and gold
-- (ns.Rank); reselling, from where the played one stands.
-- License: GPL-3.0-or-later.

local L = ns.L

-- How much risk to take: { key, label }. All three rank by what a row leaves on average; SIZES says how each counts it.
-- "safe" also lists only what evidence says sells and is worth the risk (SAFE).
ns.AdviceGoals = { { "safe", L["Goal: safest"] }, { "balanced", L["Goal: balanced"] },
  { "profit", L["Goal: most profit"] } }
-- What each goal counts on, in ns.planSize while it plans. The sale: at most `over` times the `quantile` of the last days'
-- lowest prices (Core.lua's ns.UsualHeld; ns.PriceHolds says what that brings). `falls`: how much of it the sale can lose
-- and the row still not lose gold. The batch: `share` of what sells in a day, as others sell it too; `blind` units with no sales data;
-- `seconds` of casting. `stake`: the share of the character's gold that may go into what one item sells for. `sells`: the
-- least chance that it sells at all (ns.SellChance: 0.4 is what takes 3 days to 2 weeks to sell). `region`: the same
-- share, of what sells in a day per auction house over the region (SOLD says how much of that sold).
local SIZES = {
  safe = { falls = 0.2, quantile = 0.25, over = 1, share = 0.1, region = 0.3, stake = 0.25, sells = 0.6, blind = 5, seconds = 1800 },
  balanced = { falls = 0.1, quantile = 0.5, over = 1, share = 0.25, region = 0.6, stake = 0.5, sells = 0.5, blind = 5, seconds = 1800 },
  profit = { falls = 0, quantile = 0.5, over = 1.25, share = 0.5, region = 1, stake = 1, sells = 0.35, blind = 5, seconds = 1800 } }
-- What an auction to list again brings when its price doesn't come back (ns.DIP_HOLDS), as a share of it. In one
-- player's scans, the best price of the 3 days after one that didn't hold was 0.87 times it half of the times, and 0.79
-- or less a quarter of them.
local DROP = 0.8
-- What an hour is worth in copper while the player sets no rate, to choose whether to make a material and what goes in
-- the plan: nobody wants an hour of clicks for 2 gold in it. The window's rate to start with (UI.lua's adviceRate).
local HOUR = 50000
-- The time counted on top of a row's own for each character in it, to log in, buy, mail and list; and a trip's while it isn't known. Both estimates, not
-- measured in game.
local HANDLING, TRIP = 120, 900
local TRIPS = { resell = true, goods = true } -- the kinds whose seconds are a trip's
-- Rows worth less than this share of the best the played character does alone are left out, or than ENOUGH (copper) when
-- that's less: small change isn't worth the clicks. Rows made with the others don't count, for "all" to list all that "me" does.
local LEAST, ENOUGH = 0.05, 10000
local GOALS, WORTHY = 5, 10000 -- how many recipes to raise a profession for or to get are listed, and the least one leaves a day, in copper
local SAFE = 7 -- the least Confidence of a safe one: the greens, as the Crafts view's Confident only

local function First(name) return name and (name:match("^(%S+)") or name) or "?" end
ns.FirstName = First

-- Fills in what depends on the sale: `loss` is what's lost if it doesn't sell at that price. The Confidence is in making
-- gold: when listing it again for less still pays, only not selling at all (row.sells) spoils it.
local function Weigh(row, chance, loss, guess, why)
  row.chance, row.loss, row.guess, row.why = chance, loss, guess or nil, why
  row.expected = chance * row.profit - (1 - chance) * loss
  row.confidence = loss > 0 and ns.ConfidenceScore(chance, loss / (loss + row.profit))
    or ns.ConfidenceScore(row.sells or chance, 0)
  return row
end

-- The share of a batch sold within 3 days, by its size as a share of what sells in a day per auction house over the
-- region: { up to, sold }. For what is listed at the lowest price: one player's 87 lots within 10% of it nearly all
-- sold (175 shards, 0.46 of that day, in 12 hours), and big ones 13% to 19% over it came back. Only two were past 0.3, so
-- a little under that, and less past 0.6.
local SOLD = { { 0.3, 0.85 }, { 0.6, 0.8 }, { 1, 0.6 }, { math.huge, 0.35 } }
-- What you have listed or sold today counts in it, and what your open jobs are to sell (Yours). Second value: the most of
-- it that sells as well as `count` does.
local function Yours(item)
  return ns.YoursToday(item) + (ns.planSize.jobs and ns.planSize.jobs.sells[item] or 0)
end
local function SoldShare(item, count)
  local region, listed = ns.RegionPerDay(item), Yours(item)
  for _, s in ipairs(region and SOLD or {}) do
    if (count + listed) / region <= s[1] + 0.001 then return s[2], region * s[1] - listed end
  end
  return 1, math.huge -- (the evidence alone says)
end

-- The same for an auction house sale of `count` of an item, for row.revenue: `chance` is that it sells at all
-- (ns.SellChance). On average, up to a WEEK of listing it each day just under the lowest: as much sells each day as makes
-- `chance` in 3, no more than SoldShare, and the deposit of the rest is lost; what a vendor pays more for than another
-- day of it goes there, for `vendor` copper in all. After the first when nothing says that it sells.
local WEEK = 7
local function Auctioned(row, item, count, vendor, chance, guess, why)
  local holds, pays = ns.PriceHolds(item)
  if row.holds then holds, pays = math.min(holds, row.holds), row.holds + (1 - row.holds) * DROP end
  chance = math.min(chance, SoldShare(item, count))
  row.deposit = ns.Deposit(item, count) or 0
  local day = guess and chance or 1 - (1 - chance) ^ (1 / 3)
  local function Leaves(sale)
    local worth = vendor
    for _ = 1, guess and 1 or WEEK do worth = math.max(vendor, day * sale + (1 - day) * (worth - row.deposit)) end
    return worth - row.cost
  end
  local leaves = Leaves(row.revenue * pays)
  row.sells, row.fallen = chance, Leaves(row.revenue * pays * (1 - ns.planSize.falls))
  chance = chance * holds
  -- (what's left when it doesn't go as counted: whatever makes that the average)
  return Weigh(row, chance, (chance * row.profit - leaves) / (1 - chance), guess, why)
end

-- What share of its materials' price today disenchanting an item is counted at: none over its usual price.
local function UsualShare(itemID)
  local _, outcomes = ns.DisenchantValue(itemID)
  local today, counted = 0, 0
  for _, o in ipairs(outcomes or {}) do
    local each, usual = o.chance / 100 * (o.min + o.max) / 2, ns.UsualHeld(o.itemID)
    today = today + each * (o.price or 0)
    counted = counted + each * math.min(o.price or 0, usual or math.huge)
  end
  return today > 0 and counted / today or 1
end

-- ns.Evaluate's `e` with its sale counted at the usual price when today's is well over it (`atUsual`: how many times;
-- never under the vendor's); `e` itself when it isn't.
function ns.AtUsual(e)
  local revenue, over = e.revenue, nil
  if revenue and e.soldTo == "auction" and e.overUsual then
    revenue, over = math.max(revenue / e.overUsual, e.vendorValue or 0), e.overUsual
  elseif revenue and e.soldTo == "disenchant" then
    local share = UsualShare(e.recipe.m[1])
    revenue, over = revenue * share, share < 1 and 1 / share or nil
  end
  if not over then return e end
  return setmetatable({ revenue = revenue, profit = e.cost and revenue - e.cost, overUsual = false, atUsual = over },
    { __index = e })
end

-- The best enchanter among your characters, the played one when it's as good: name, skill.
local function Enchanter(who)
  local best, skill = ns.MyName(), ns.SkillLevel("Enchanting")
  for name, entry in pairs(who == "all" and ns.OtherCharacters() or {}) do
    local theirs = entry.skills and entry.skills.Enchanting
    if theirs and (not skill or theirs > skill or theirs == skill and best ~= ns.MyName() and name < best) then
      best, skill = name, theirs
    end
  end
  if skill then return best, skill end
end

-- Why ns.Rank gives a recipe no best batch, yet one craft of it can be recommended: nothing says how many to make.
local ONE_CRAFT = { flat = true }
-- And why it can still be when disenchanting gives its materials for less.
local ONE_CHEAPER = { flat = true, loss = true, thin = true }

-- Materials got by disenchanting, for the crafts' plans (Core.lua's Plan asks ns.planDisenchant while it's set). Only
-- for one that comes out at least LIKELY % of the times, and when it costs at most WORTH of buying it: it takes more
-- steps and some luck. What else comes out isn't counted.
local LIKELY, WORTH = 50, 0.9
-- The chance that nobody outbids you: an estimate, not tested in game.
local WIN = 0.3
-- One converted from another (ns.Conversions) is got the same way, and is no luck: `convert` in its node and its source.
-- Of the last ns.Advice, by ns.planAll (false: what this character does alone): { enchanter (nil when nobody disenchants
-- or it's switched off), sources }.
local means = {}
local function Means() return means[ns.planAll or false] end
-- `sources`: what to disenchant, by material: { craft = { itemID, each }, the item to make that gives it cheapest (`each`: how many
-- on average), gear = { { itemID, cost, each } }, the auctions of ns.DisenchantDeals, one of each, the cheapest for what
-- they give first, convert = its entry of ns.Conversions }. With `deals` nil, only the conversions.
local function ReadSources(deals, skill)
  local sources = {}
  for _, c in ipairs(ns.Conversions) do sources[c[3]] = { gear = {}, convert = c } end
  if not deals then return sources end
  local function Give(gearID, fn) -- fn(the material's sources, each) for what it mostly gives
    local _, outcomes = ns.DisenchantValue(gearID)
    for _, o in ipairs(outcomes or {}) do
      if o.chance >= LIKELY then
        sources[o.itemID] = sources[o.itemID] or { gear = {} }
        fn(sources[o.itemID], o.chance / 100 * (o.min + o.max) / 2)
      end
    end
  end
  for spellID, r in pairs(ns.Recipes) do
    ns.Breathe()
    local need = r.m and not r.x and not r.cd and ns.CanMake(spellID) and ns.DisenchantSkill(r.m[1])
    local cost = need and need <= skill and not ns.BindsOnPickup(r.m[1]) and ns.CraftCost(spellID)
    if cost then
      Give(r.m[1], function(from, each)
        local best, unit = from.craft, cost / each
        if not best or unit < best.unit or unit == best.unit and r.m[1] < best.itemID then
          from.craft = { itemID = r.m[1], each = each, unit = unit }
        end
      end)
    end
  end
  for _, deal in ipairs(deals) do
    Give(deal.itemID, function(from, each)
      table.insert(from.gear, { itemID = deal.itemID, cost = deal.cost, each = each })
    end)
  end
  for _, from in pairs(sources) do
    table.sort(from.gear, function(a, b)
      if a.cost * b.each ~= b.cost * a.each then return a.cost * b.each < b.cost * a.each end
      return a.itemID < b.itemID
    end)
  end
  return sources
end

-- ns.planDisenchant: the plan (as Core.lua's Plan returns) of getting `count` of a material by disenchanting, or nil
-- when buying or making it, `cost`, is as good. `plan(itemID, count)` plans something to disenchant.
local function Extract(itemID, count, cost, used, plan)
  local from, best = Means().sources[itemID], nil
  if not from then return nil end
  local function Try(way)
    if (not cost or way.cost <= cost * WORTH) and (not best or way.cost < best.cost) then best = way end
  end
  if from.craft then
    local pieces = math.ceil(count / from.craft.each)
    local sub = plan(from.craft.itemID, pieces)
    if sub.node.spellID and sub.cost then
      Try({ cost = sub.cost, buys = sub.buys, casts = sub.casts, seconds = sub.seconds, cooldowns = sub.cooldowns,
        node = { itemID = itemID, count = count, cost = sub.cost, pieces = pieces, children = { sub.node } } })
    end
  end
  if from.convert then
    local other, need, _, gives = unpack(from.convert)
    local times = math.ceil(count / gives)
    local sub = plan(other, times * need)
    if not sub.node.children and sub.cost then
      Try({ cost = sub.cost, buys = sub.buys, casts = {}, seconds = 0, cooldowns = {}, node = { itemID = itemID,
        count = count, cost = sub.cost, pieces = times, convert = true, children = { sub.node } } })
    end
  end
  local got, total, buys, children = 0, 0, {}, {}
  for _, gear in ipairs(from.gear) do
    if got >= count then break end
    if not used[gear.itemID] then
      got, total = got + gear.each, total + gear.cost
      table.insert(buys, { itemID = gear.itemID, count = 1 })
      table.insert(children, { itemID = gear.itemID, count = 1, cost = gear.cost })
    end
  end
  if got >= count then
    Try({ cost = total, buys = buys, casts = {}, seconds = 0, cooldowns = {},
      node = { itemID = itemID, count = count, cost = total, pieces = #children, children = children } })
  end
  return best
end
-- fn(...) with ns[field] set to `value` while it runs.
local function With(field, value, fn, ...)
  local before = ns[field]
  local function Restore(ok, ...)
    ns[field] = before
    if not ok then error((...), 0) end
    return ...
  end
  ns[field] = value
  if ns.InWork() then return Restore(true, fn(...)) end -- (no pcall: Work.lua, which clears it after an error)
  return Restore(pcall(fn, ...))
end
local function Extracting(fn, ...) return With("planDisenchant", Extract, fn, ...) end
-- fn(...) with a row's materials got as the row counts them: by whom, disenchanted or not, and after what else is bought.
function ns.AsAdvised(row, fn, ...)
  local function Run(...)
    if row.extracted then return Extracting(fn, ...) end
    return With("planBought", row.bought, fn, ...)
  end
  if row.together then return With("planSize", row.size, ns.PlanAll, Run, ...) end
  return With("planSize", row.size, Run, ...)
end

-- Counts `count` of an item in a list of { itemID, count }.
local function Add(list, itemID, count)
  for _, m in ipairs(list) do
    if m.itemID == itemID then m.count = m.count + count return end
  end
  table.insert(list, { itemID = itemID, count = count })
end

-- A batch's crafts in the order to make them, each recipe once, those it needs before it and one character's together
-- where that allows: { spellID, item (what it gives), who, times, bought = { { itemID, count } }, made = { { step, count } }
-- (what other steps give it) }, the recipe's own last, `crafter`'s; without a spellID, `times` items disenchanted for
-- `count` of `item`. A material goes to who needs it when they can make it
-- themselves (ns.MakerOf). nil when one that binds on pickup would have to change hands.
local function Chain(batch, spellID, crafter, crafts)
  local steps, by = {}, {}
  local own = { spellID = spellID, item = ns.Recipes[spellID].m[1], who = crafter, times = crafts, bought = {}, made = {} }
  local bound = false
  local function Need(step, node) -- (Plan's tree)
    if not node.children then return Add(step.bought, node.itemID, node.count) end
    local key = node.spellID or "disenchant " .. node.itemID
    local maker = by[key]
    if not maker then
      maker = { spellID = node.spellID, item = node.itemID, times = 0, count = 0, bought = {}, made = {},
        convert = node.convert,
        who = node.convert and step.who or node.pieces and Means().enchanter or ns.MakerOf(node.spellID, step.who) }
      by[key] = maker
      table.insert(steps, maker)
    end
    maker.times, maker.count = maker.times + (node.times or node.pieces), maker.count + node.count
    table.insert(step.made, { step = maker, count = node.count - (node.rest or 0) })
    bound = bound or maker.who ~= step.who and ns.BindsOnPickup(node.itemID)
    for _, child in ipairs(node.children) do Need(child.bought and step or maker, child) end
  end
  for _, node in ipairs(batch.nodes) do Need(own, node) end
  if bound then return nil end
  table.insert(steps, own)
  local order, done, last = {}, {}, ns.MyName()
  while #steps > 0 do
    local pick
    for i, step in ipairs(steps) do
      local ready = true
      for _, m in ipairs(step.made) do ready = ready and done[m.step] end
      if ready and (not pick or step.who == last and steps[pick].who ~= last) then pick = i end
    end
    local step = table.remove(steps, pick or 1)
    done[step], last = true, step.who
    table.insert(order, step)
  end
  return order
end
ns.CraftChain = Chain -- (Jobs.lua's, for a recipe outside What to do)

-- On how many of the days before the last scanned a batch would have paid, at each day's prices, and of how many (those
-- with a price for all it buys and for what it makes): a profit that is there every day is no luck. In 19 days of one
-- player's scans, what paid on 90% of the days before paid the next one 97 times in 100; under 25% (RARELY), 44.
local RARELY, OFTEN, DAYS = 0.25, 0.7, 5
local lows -- of this ns.Advice: { [itemID] = ns.DailyLows' }
-- `outs`: what it sells, { { itemID, count } }, the one worth most first.
local function Paid(batch, outs)
  local function Lows(id)
    if not lows[id] then lows[id] = { ns.DailyLows(id) } end
    return lows[id][1], lows[id][2]
  end
  local sold, newest = Lows(outs[1].itemID)
  local rest = batch.cost -- (the vendors', and what its dearer auctions add)
  for _, m in ipairs(batch.auction) do rest = rest - (ns.AuctionPrice(m.itemID) or 0) * m.count end
  local paid, days = 0, 0
  for day in pairs(sold) do
    local cost, revenue = day ~= newest and math.max(0, rest), 0
    for _, m in ipairs(outs) do
      local each = Lows(m.itemID)[day]
      cost, revenue = each and cost, revenue + (each or 0) * m.count
    end
    for _, m in ipairs(cost and batch.auction or {}) do
      local each = Lows(m.itemID)[day]
      cost = cost and each and cost + each * m.count
    end
    if cost then
      days = days + 1
      if revenue * (1 - ns.AH_CUT) > cost then paid = paid + 1 end
    end
  end
  if days >= DAYS then return paid, days end
end

-- ns.Rank's entry `e` evaluated again for `n` crafts, as the materials are got now.
local function Again(e, sellTo, n)
  local way = ns.Evaluate(e.key, sellTo, n)
  for _, field in ipairs({ "key", "known", "color", "enchanting", "deCan", "deWho", "deBop", "learner" }) do way[field] = e[field] end
  return way
end

-- A crafted row from ns.Rank's `e` (with `learner`, { who, cost, pattern }, for one to learn first), `n` crafts of it; nil when it doesn't pay or can't be done, and true with it when
-- only a cooldown isn't over.
local function Crafted(e, sellTo, opts, n)
  local id, first, all = e.key, e, ns.planAll
  if not (n and e.batch and e.batch.cost and #e.batch.short == 0) then return nil end
  local crafter, who, color, known = e.learner and e.learner.who or ns.MakerOf(e.key), nil, e.color, e.known
  if sellTo == "disenchant" then
    local mine = (ns.SkillLevel("Enchanting") or -1) >= (e.enchanting or 0)
    if mine and (not e.deBop or known) then who = ns.MyName() elseif ns.planAll and e.deCan then who = e.deWho end
    if not who then return nil end
    if e.deBop then crafter = ns.CooldownState(id, who) ~= "waiting" and who or nil end -- it can't be passed on
  end
  local learn, pattern = e.learner and e.learner.cost or 0, e.learner and e.learner.pattern
  if learn > 0 and ns.CooldownState(id, crafter) == "waiting" then return nil, true end -- (a cooldown it shares)
  if opts.max and e.batch.cost + learn > opts.max then
    n = opts.max > learn and ns.CraftsFor(id, sellTo, "spend", opts.max - learn)
    if not n then return nil end
    e = Again(e, sellTo, n)
  end
  e = ns.AtUsual(e)
  local revenue, usual = e.revenue, e.atUsual and true or nil
  local profit = revenue and e.batch.cost and revenue * n - e.batch.cost
  if not profit or profit <= 0 then return nil end
  profit = profit - learn -- (the first batch pays for it, or it isn't recommended)
  if profit <= 0 then return nil end
  if not crafter then return nil, true end
  local chain, unsure = Chain(e.batch, id, crafter, n), nil
  if not chain then return nil end
  for _, step in ipairs(chain) do
    unsure = unsure or step.spellID and ns.Cooldown(step.spellID) and not ns.CooldownState(step.spellID, step.who) or nil
  end
  local item, count = ns.SaleItem(e, n)
  local paid, days
  if e.soldTo ~= "vendor" and #e.batch.auction > 0 and not ns.planDisenchant then
    local outs = { { itemID = item, count = count } }
    for _, o in ipairs(e.soldTo == "disenchant" and e.disenchant or {}) do
      if o.itemID ~= item then
        table.insert(outs, { itemID = o.itemID, count = o.chance / 100 * (o.min + o.max) / 2 * ns.Yield(e.recipe) * n })
      end
    end
    paid, days = Paid(e.batch, outs)
  end
  local row = { key = id, spellID = id, name = e.recipe.n, chain = chain, paid = paid, days = days,
    together = all, size = ns.planSize, unsure = unsure, learn = learn > 0 and learn or nil, pattern = pattern,
    kind = learn > 0 and "learn" or sellTo == "disenchant" and "disenchant" or "craft",
    known = known, color = color, cooldowns = e.cooldowns, sellTo = sellTo, soldTo = e.soldTo, crafts = n,
    crafter = crafter, who = who, cost = e.batch.cost + learn, revenue = revenue * n, profit = profit,
    seconds = e.batch.seconds and e.batch.seconds + ns.SellSeconds(e, n), usual = usual, batch = e.batch,
    again = function(m)
      return With("planAll", all, function() return (Crafted(Again(first, sellTo, m), sellTo, opts, m)) end)
    end }
  if e.soldTo == "vendor" then return Weigh(row, 1, 0, nil, {}) end
  local why = {}
  local chance, guess = ns.SellChance(item, count, why)
  return Auctioned(row, item, count, e.soldTo == "auction" and (e.vendorValue or 0) * n or 0, chance, guess, why)
end

-- Whether a plan's tree buys something that disenchanting gives, or (`done`) disenchants.
local function Extractable(nodes, done)
  for _, node in ipairs(nodes) do
    if done and node.pieces or not done and not node.children and Means().sources[node.itemID] then return true end
    if node.children and Extractable(node.children, done) then return true end
  end
  return false
end

-- The same row with some of its materials disenchanted, when that's cheaper; nil otherwise.
local function Extracted(e, sellTo, opts, n)
  if not (e.batch and Extractable(e.batch.nodes)) then return nil end
  return Extracting(function()
    local way = Again(e, sellTo, n)
    if not Extractable(way.batch.nodes, true) then return nil end
    local row = Crafted(way, sellTo, opts, n)
    if row and Extractable(row.batch.nodes, true) then
      row.extracted, row.again = true, nil -- (its gear is single auctions: no other size of it is worth planning)
      return row
    end
  end)
end

-- A row for one item bought to sell again: as it is (`saleItem` itself), or what it disenchants into. `vendor`: what
-- one pays for it all.
local function Bought(row, saleItem, count, vendor)
  local why = {}
  local chance, guess = ns.SellChance(saleItem, count, why)
  return Auctioned(row, saleItem, count, vendor, chance, guess, why)
end

-- The chance that a vendor you never saw with a recipe it keeps few of has it: low, as others buy them first. An
-- estimate: what you did see at vendors says nothing of what wasn't there.
local UNSEEN = 0.2
-- The chance that vendor `v` (ns.RecipeVendors') has recipe item `itemID` in stock, 0 to 1, and on how many of how many
-- visits it had it: from your visits, starting at UNSEEN; the last one alone for as long as it says
-- something. How soon a vendor restocks isn't known: RESTOCK is an estimate, not tested in game.
local RESTOCK = 6 * 3600
local function Stocked(itemID, v)
  if v and v.stock == true or ns.VendorSupply(itemID) == "unlimited" then return 1 end
  local had, visits = 0, 0
  if v and v.npc then had, visits = ns.VendorOdds(v.npc, itemID) end
  if v and v.seen and time() - v.seen < RESTOCK then return v.stock == 0 and 0 or 0.9, had, visits end
  return (had + 2 * UNSEEN) / (visits + 2), had, visits
end

local THIN = 0.05 -- what it leaves on average is at least this share of its cost: under it, a small change loses gold
-- Counted at over this many times what it sells for over the region, an item is overpriced here: in one player's
-- auction house, 9 in 10 items usually go for less than 3 to 6 times that, half for less than 1.2.
local RICH = 3
-- What a row's sale depends on selling, and what one is counted at, before the cut; nil for a zone's.
local function Sold(row)
  local item, count = row.saleItem, row.saleCount or 1
  if not item and row.spellID then item, count = ns.SaleItem({ soldTo = row.soldTo, recipe = ns.Recipes[row.spellID] }, row.crafts or 1) end
  if not item then return nil end
  if row.soldTo ~= "disenchant" then return item, row.revenue / count / (1 - ns.AH_CUT) end
  return item, math.min(ns.AuctionPrice(item) or 0, ns.UsualHeld(item) or math.huge)
end
-- Why a row is no solid advice, listed under those that are; nil when it is. What nobody can count on isn't mixed with
-- what the market says sells.
local function Doubt(row)
  if (row.stocked or 1) < 0.5 then
    return (row.visits or 0) > 0 and L["The vendor rarely has it"] or L["You've never seen the vendor have it"]
  end
  if row.kind == "farm" or row.soldTo == "vendor" then return nil end
  local item, each = Sold(row)
  local region = item and ns.RegionPrice(item)
  if region and each > region * RICH then return L["In the region it sells for far less"] end
  if row.guess then return L["No sales data says it sells"] end
  if row.sells < ns.planSize.sells then return L["It sells slowly or seldom"] end
  if row.days and row.paid < row.days * RARELY then return L["It hardly ever paid on the days before"] end
  if row.expected < row.cost * THIN then return L["Leaves little for what it risks"] end
  if row.fallen < 0 then return L["A small drop in its price would lose gold"] end
end

-- How many of what a row sells at the auction house it sells, and what that is; nil for a vendor's or a zone's.
local function Selling(row)
  if row.soldTo == "vendor" or row.kind == "farm" then return nil end
  if row.saleItem then return row.saleItem, row.saleCount or 1 end
  return ns.SaleItem({ soldTo = row.soldTo, recipe = ns.Recipes[row.spellID] }, row.crafts)
end

-- A crafted row, or the same with fewer crafts when that leaves more on average, or is no longer doubtful: a batch over
-- one of SOLD's shares of the region's day sells less of itself, and of what you have listed or sold today, which counts
-- against it. The bigger one keeps the smallest (fewer), for when there isn't gold for everything. nil when no size of
-- it leaves more than it takes from what's listed.
local function Sized(row)
  local item, count = nil, nil
  if row and row.again then item, count = Selling(row) end
  local region = item and ns.RegionPerDay(item)
  if not region then return row end
  local yours, each, before = Yours(item), row.revenue / count, SoldShare(item, 0)
  local function Value(way)
    return way.expected - yours * each * math.max(0, before - SoldShare(item, count * way.crafts / row.crafts))
  end
  local best, value, least = row, Value(row), nil
  for _, sold in ipairs(SOLD) do
    local n = math.floor(row.crafts * (sold[1] * region - yours) / count)
    local way = n >= 1 and n < row.crafts and row.again(n)
    if way then
      local solid, now = not Doubt(way), not Doubt(best)
      if solid and not now or solid == now and Value(way) > value then best, value = way, Value(way) end
      least = least or solid and way or nil
    end
  end
  if yours > 0 and value <= 0 then return nil end
  if least ~= best then best.fewer = least end
  return best
end

-- Whether a row's total profit is under `margin` % of its cost.
local function Under(row, margin) return row.profit * 100 < margin * row.cost end

-- A crafted row, or when it makes under `margin` %, its biggest batch that makes it: a batch goes on while one more
-- craft pays at all, dear materials included, so its first crafts make more. The same row when no size does.
local function Cut(row, margin)
  if not (row and row.again and margin and Under(row, margin)) then return row end
  local best, lo, hi = nil, 0, row.crafts
  while hi - lo > 1 do
    ns.Breathe()
    local n = math.floor((lo + hi) / 2)
    local way = row.again(n)
    if way and not Under(way, margin) then best, lo = way, n else hi = n end
  end
  if not best then return row end
  if row.fewer and row.fewer.crafts < best.crafts then best.fewer = row.fewer end
  return best
end

-- The auctions a row buys: { { itemID, count } }.
local BUYS = { flip = true, vendor = true, bid = true, convert = true, deal = true }
local function Buying(row)
  return row.batch and row.batch.auction or BUYS[row.kind] and { { itemID = row.itemID, count = row.count or 1 } } or {}
end

-- What a row uses up, so that no other can use it too: its recipe or item, the cooldowns its makers take, and the gear
-- bought to disenchant (one auction, which a deal's row has too).
local function Uses(row)
  local uses = { tostring(row.key) }
  for _, step in ipairs(row.chain or {}) do
    local key = step.spellID and select(2, ns.Cooldown(step.spellID))
    if key then table.insert(uses, key .. " " .. step.who) end
    for _, m in ipairs(step.spellID and {} or step.bought) do table.insert(uses, "item:" .. m.itemID) end
  end
  return uses
end

-- Who takes part in a row, in order: one after another who's another.
local function Path(row)
  local path = {}
  local function Then(name) if name and name ~= path[#path] then table.insert(path, name) end end
  for _, step in ipairs(row.chain or {}) do Then(step.who) end
  Then(row.who)
  return path
end

local function Advice(opts)
  local rows, info, waiting = {}, {}, {}
  local jobs = ns.planSize.jobs
  lows = {}
  local best = { mode = "best", amount = 0 }
  info.stops = {}
  local sales, off = {}, opts.off or {}
  if not off.craft then table.insert(sales, "highest") end
  if ns.ShowDisenchant() and not off.disenchant then table.insert(sales, "disenchant") end
  local goals = {}
  -- The recipes, made by all your characters while ns.planAll is set, else by this one alone. Returns who disenchants,
  -- their skill and the gear to.
  local function Recipes()
    local enchanter, skill
    if ns.ShowDisenchant() then enchanter, skill = Enchanter(ns.planAll and "all" or "me") end
    local deals = skill and ns.DisenchantDeals(nil, skill) or {}
    -- (Safest doesn't count on what disenchanting gives; whole before it takes the last one's place, which the window's
    -- details read meanwhile)
    means[ns.planAll or false] = { enchanter = enchanter,
      sources = ReadSources(skill and opts.goal ~= "safe" and deals or nil, skill) }
    for _, sellTo in ipairs(sales) do
      for _, e in ipairs(ns.Rank(ns.planAll and "characters" or "known", nil, opts.search, sellTo, best)) do
        ns.Breathe()
        local row, wait = Crafted(e, sellTo, opts, e.crafts or ONE_CRAFT[e.noBatch] and 1)
        if wait then waiting[e.key] = true end
        row = Cut(Sized(row), opts.margin)
        local n = row and row.crafts or e.crafts or ONE_CHEAPER[e.noBatch] and 1
        local cheaper = n and not wait and Extracted(e, sellTo, opts, n)
        if cheaper then cheaper.plain, row = row, cheaper end
        if row then table.insert(rows, row) end
      end
    end
    -- Recipes one of those counted could learn now, or with more skill (`goals`), and none knows, sold as they are; a pattern from the auction house
    -- only while it's there.
    local learners = {}
    local function Learnable(spellID)
      if off.learn and off.goal or ns.IsKnown(spellID) or ns.CanMake(spellID) then return false end
      if opts.who == "all" and not ns.planAll and ns.KnownByOther(spellID) then return false end
      local cost, pattern = ns.LearnCost(spellID)
      if not cost then
        local from
        for _, line in ipairs(ns.Recipes[spellID].w or {}) do from = from or line:match("^Vendor %((.+)%)$") end
        local who = from and not off.goal and ns.Learner(spellID, ns.planAll, nil, true)
        learners[spellID] = who and { who = who, cost = 0, from = from } or nil
        return learners[spellID] ~= nil
      end
      if pattern and not ns.VendorSupply(pattern) and ns.AuctionAge(pattern) ~= 0 then return false end
      local who = ns.Learner(spellID, ns.planAll)
      if who and not off.learn then
        learners[spellID] = { who = who, cost = cost, pattern = pattern }
      elseif not off.goal and not ns.Learner(spellID, opts.who == "all") then
        local skill, needs
        who, skill, needs = ns.Learner(spellID, ns.planAll, true)
        learners[spellID] = who and { who = who, cost = 0, price = cost, pattern = pattern, skill = skill, needs = needs }
      end
      return learners[spellID] ~= nil
    end
    for _, e in ipairs(ns.Rank(Learnable, nil, opts.search, "highest", best)) do
      ns.Breathe()
      e.learner = learners[e.key]
      local row, stocked = Cut(Sized((Crafted(e, "highest", opts, e.crafts or ONE_CRAFT[e.noBatch] and 1))), opts.margin), 1
      if row and row.pattern and ns.VendorSupply(row.pattern) then
        row.vendor = ns.RecipeVendors(row.pattern)[1]
        stocked, row.had, row.visits = Stocked(row.pattern, row.vendor)
        if row.vendor and row.vendor.usable == false then stocked = 0 end -- (only the other faction's)
        row.stocked, row.expected = stocked, row.expected * stocked
      end
      if row and (e.learner.needs or e.learner.from) then
        row.kind, row.skill, row.needs, row.learn = "goal", e.learner.skill, e.learner.needs, e.learner.price
        row.from = e.learner.from
        -- (a batch is a share of what sells in a day; a cooldown's one craft, once each time it's ready)
        row.perDay = row.expected * math.min(1, 86400 / (ns.Cooldown(row.spellID) or 86400))
        if row.perDay >= WORTHY and not Doubt(row) and (opts.goal ~= "safe" or row.confidence >= SAFE) then
          table.insert(goals, row)
        end
      elseif row and stocked > 0 then
        table.insert(rows, row)
      end
    end
    return enchanter, skill, deals
  end
  -- (with the others, first what this one does alone: their help, or their turns, can leave a recipe under a limit that
  -- it passes without them. The better way of each stays)
  if opts.who == "all" then
    With("planAll", nil, Recipes)
    waiting = {} -- (another's cooldown may be over)
  end
  local enchanter, skill, deals = Recipes()
  for _, e in ipairs(ns.Trades(opts, ns.planSize, off, enchanter, skill)) do
    if e.kind == "farm" then -- (its chance is its items')
    elseif e.soldTo == "vendor" then
      Weigh(e, 1, 0, nil, {})
    else
      Bought(e, e.saleItem, e.saleCount, ns.SellValue(e.saleItem) * e.saleCount)
    end
    if e.stop then e.seconds = ns.Trip(e.stop) or nil table.insert(info.stops, e.stop) end
    if e.stocked then e.expected = e.expected * e.stocked end -- (nothing lost when it isn't there)
    if e.kind == "bid" then e.expected = e.expected * WIN end -- (outbid, the gold comes back)
    -- (what you hold: only when it leaves more than selling it to a vendor would)
    if e.kind ~= "have" or e.expected > ns.SellValue(e.itemID) * e.count then table.insert(rows, e) end
  end
  for _, e in ipairs(off.deal and {} or skill and (opts.search or "") ~= "" and ns.DisenchantDeals(opts.search, skill) or deals) do
    local main, each = ns.DisenchantMain(e.itemID)
    local revenue = e.deValue * UsualShare(e.itemID)
    if revenue > e.cost and main then
      table.insert(rows, Bought({ key = e.key, itemID = e.itemID, name = e.name, kind = "deal", who = enchanter,
        cost = e.cost, revenue = revenue, profit = revenue - e.cost, usual = revenue < e.deValue or nil,
        soldTo = "disenchant", saleItem = main, saleCount = each }, main, each, 0))
    end
  end
  for _, e in ipairs(off.resell and {} or (ns.VendorRecipes(opts.search))) do
    table.insert(info.stops, e.stop)
    local stocked, had, visits = Stocked(e.itemID, e.vendor)
    if stocked > 0 then
      local row = Bought({ key = e.key, itemID = e.itemID, spellID = e.spellID, name = e.name, kind = "resell",
        who = ns.MyName(), cost = e.cost, revenue = e.profit + e.cost, profit = e.profit, stop = e.stop,
        vendor = e.vendor, seconds = ns.Trip(e.stop) or nil, usual = e.usual and e.usual < e.today or nil,
        saleItem = e.itemID, stocked = stocked, had = had, visits = visits }, e.itemID, 1, ns.SellValue(e.itemID))
      row.expected = row.expected * stocked -- (nothing lost when it isn't there)
      table.insert(rows, row)
    end
  end
  local function Time(row)
    for _, r in ipairs({ row, row.plain }) do
      local hours = ((r.seconds or TRIPS[r.kind] and TRIP or 0)
        + (r.learn and (not r.pattern or r.vendor) and TRIP or 0) + HANDLING * math.max(1, #Path(r))) / 3600
      r.worth, r.hourly = r.expected - (opts.rate or 0) * hours, r.expected / hours
      r.timed = r.expected - (opts.rate or HOUR) * hours
    end
  end
  for i, row in ipairs(rows) do
    Time(row)
    -- (materials disenchanted take more steps and some luck: only when they leave a good deal more)
    if row.plain and row.worth * WORTH < row.plain.worth then rows[i] = row.plain end
  end
  local function Limited(row)
    return opts.rate and row.worth < 0 or opts.least and row.expected < opts.least
      or opts.margin and Under(row, opts.margin)
      or opts.sure and row.confidence < opts.sure
      or opts.seconds and TRIPS[row.kind] and (row.seconds or 0) > opts.seconds
  end
  local function Fits(row)
    return (not opts.max or row.cost <= opts.max) and row.expected >= 1
      and (opts.goal ~= "safe" or not row.guess and row.confidence >= SAFE and not row.unsure
        and (not row.days or row.paid >= row.days * OFTEN)
        and (not row.stocked or row.stocked == 1 or row.visits > 0 and row.stocked > 0.5)) -- (seen there, not supposed)
  end
  local function Before(a, b)
    if (a.doubt == nil) ~= (b.doubt == nil) then return a.doubt == nil end
    if a.plan ~= b.plan then return a.plan == true end
    if a.worth ~= b.worth then return a.worth > b.worth end
    if a.name ~= b.name then return a.name < b.name end
    if a.kind ~= b.kind then return a.kind < b.kind end
    return tostring(a.key) < tostring(b.key)
  end
  local list, used, out, hidden = {}, {}, {}, TiboCraftProfitDB.adviceHidden or {}
  local limited, put, taken = {}, {}, {} -- (by key: a recipe has a row for each way of selling it)
  -- Whether an open job has it already; what the player hid is listed all the same.
  local function Taken(row)
    if not jobs or opts.hidden or row.kind == "have" then return false end -- (of what you hold, only what's free)
    for _, key in ipairs(Uses(row)) do if jobs.uses[key] then return true end end
    return false
  end
  for _, row in ipairs(rows) do
    if row.plain and (not Fits(row) or Limited(row) or Doubt(row) and not Doubt(row.plain) or Taken(row)) then row = row.plain end
    if row and Fits(row) and (hidden[row.key] or false) ~= (opts.hidden or false) then
      if hidden[row.key] and not Limited(row) then put[row.key] = true end
    elseif row and Fits(row) and Taken(row) then
      if not Limited(row) then taken[row.key] = true end
    elseif row and Fits(row) then
      if Limited(row) then limited[row.key] = row.expected else table.insert(list, row) end
    end
  end
  for _, row in ipairs(list) do limited[row.key], row.doubt = nil, Doubt(row) end
  info.hidden, info.limited, info.jobs, info.kept = 0, 0, 0, opts.kept or 0
  for _ in pairs(taken) do info.jobs = info.jobs + 1 end
  for _ in pairs(put) do info.hidden = info.hidden + 1 end
  for _, leaves in pairs(limited) do
    info.limited, info.limitedBest = info.limited + 1, math.max(info.limitedBest or leaves, leaves)
  end
  table.sort(list, Before)
  -- Each recipe sold its best way, each cooldown spent once and each auction bought once: a row whose gear another takes
  -- goes back to its place without disenchanting, and a known recipe whose own cooldown another takes stays out of the
  -- plan (`instead`), for the player to choose which to make.
  local top = list[1] -- the best one done alone, or the best when none is
  for _, row in ipairs(list) do
    local path = Path(row)
    if not row.together and (#path == 0 or #path == 1 and path[1] == ns.MyName()) then top = row break end
  end
  local i, least = 1, top and math.min(top.worth * LEAST, ENOUGH)
  while list[i] do
    local row = list[i]
    local uses, free, rival = Uses(row), row.worth >= least, nil
    local own = row.spellID and not row.learn and select(2, ns.Cooldown(row.spellID))
    own = own and own .. " " .. row.crafter
    for _, key in ipairs(uses) do
      if key == own then rival = used[key] else free = free and not used[key] end
    end
    if free then
      row.instead = rival and rival.name
      for i, key in ipairs(uses) do if i == 1 or not rival then used[key] = row end end -- (first, its recipe or item)
      row.path, row.casters = Path(row), {}
      for _, step in ipairs(row.chain or {}) do if step.spellID then row.casters[step.spellID] = step.who end end
      table.insert(out, row)
    elseif row.plain and Fits(row.plain) and not Limited(row.plain) then
      row.plain.doubt = Doubt(row.plain)
      local at = i + 1
      while list[at] and Before(list[at], row.plain) do at = at + 1 end
      table.insert(list, at, row.plain)
    end
    i = i + 1
  end
  -- The plan: what the gold pays for together, what leaves most for each copper first. What the rows before a row buy
  -- and sell counts: its materials get dearer (ns.planBought) and its market smaller, so a craft is planned again
  -- smaller (`again`); what doesn't fit stays out of the plan, and so do zones (they take no gold) and bids (they
  -- hold it for hours, for one auction in three).
  -- What sells the same item shares `stake` of the gold (opts.max), for its price to fall on part of it alone.
  local left, bought, sold, spent
  -- Another size of a row, as the row was weighed; whether it can take its place.
  local function Replaces(way, row)
    for _, field in ipairs({ "vendor", "stocked", "had", "visits" }) do way[field] = row[field] end
    way.expected = way.expected * (way.stocked or 1)
    Time(way)
    return way.worth >= least and way.timed > 0 and Fits(way) and not Limited(way) and not Doubt(way)
  end
  local function Fit(row)
    local item, count = Selling(row)
    -- (only what sells as well as the rows before it were counted to: more would make them all sell less)
    local room = item and sold[item]
      and math.min(ns.SalesRoom(item, ns.planSize), (select(2, SoldShare(item, sold[item])))) - sold[item] or math.huge
    local left = math.min(left, item and spent[item] and opts.max and opts.max - spent[item] or left)
    local shared = false
    for _, m in ipairs(Buying(row)) do shared = shared or bought[m.itemID] ~= nil end
    local cost = row.cost + (row.deposit or 0)
    if cost <= left and (not item or count <= room) and not shared then return row end
    if not row.again or room <= 0 or left <= 0 then return nil end
    local most = math.min(1, cost > 0 and left / cost or 1, item and room / count or 1) * row.crafts
    return With("planBought", bought, function()
      local best
      for part = 4, 1, -1 do
        local n = math.floor(most * part / 4)
        local way = n >= 1 and row.again(n)
        if way and Replaces(way, row) and way.cost + (way.deposit or 0) <= left and (not best or way.timed > best.timed) then
          best = way
        end
      end
      if best then
        best.bought = {}
        for item, n in pairs(bought) do best.bought[item] = n end
      end
      return best
    end)
  end
  local order = {}
  for at, row in ipairs((opts.hidden or (opts.search or "") ~= "") and {} or out) do
    if not row.doubt and not row.instead and row.kind ~= "farm" and row.kind ~= "bid" and row.timed > 0 then
      table.insert(order, { at = at, row = row, fewer = row.fewer and Replaces(row.fewer, row) and row.fewer or row })
    end
  end
  local function Planned(size)
    left, bought, sold, spent = opts.gold or math.huge, {}, {}, {}
    for item, n in pairs(jobs and jobs.buys or {}) do bought[item] = n end -- (the open jobs buy theirs first)
    local plan, rows = { count = 0, cost = 0, expected = 0, seconds = 0 }, {}
    local worth = 0
    for _, entry in ipairs(order) do
      ns.Breathe()
      local row = Fit(entry[size])
      if row then
        local cost = row.cost + (row.deposit or 0)
        rows[entry], left, worth = row, left - cost, worth + row.timed
        for _, m in ipairs(Buying(row)) do bought[m.itemID] = (bought[m.itemID] or 0) + m.count end
        local item, count = Selling(row)
        if item then sold[item], spent[item] = (sold[item] or 0) + count, (spent[item] or 0) + cost end
        plan.count, plan.cost, plan.expected = plan.count + 1, plan.cost + cost, plan.expected + row.expected
        plan.seconds = plan.seconds + (row.seconds or 0)
      end
    end
    return plan, rows, worth
  end
  -- (with little gold, a small row that pays well for its cost can crowd out one that leaves more, or a big batch several
  -- small ones: each way is tried)
  local plan, planned, worth
  for _, way in ipairs({ { "row", true }, { "row" }, { "fewer", true } }) do
    local size, perCopper = way[1], way[2]
    table.sort(order, function(a, b)
      local x, y = a[size].timed, b[size].timed
      if perCopper then x, y = x * math.max(1, b[size].cost), y * math.max(1, a[size].cost) end
      if x ~= y then return x > y end
      return a.at < b.at
    end)
    local other, rows, more = Planned(size)
    if not worth or more > worth then plan, planned, worth = other, rows, more end
  end
  for entry, row in pairs(planned) do
    row.plan, row.path, row.casters = true, entry.row.path, entry.row.casters
    out[entry.at] = row
  end
  table.sort(out, Before)
  for _, row in ipairs(jobs and out or {}) do
    local item = Selling(row)
    row.ahead = item and jobs.sells[item]
  end
  info.plan = plan
  -- The best recipes to raise a profession for or to get: one of each cooldown.
  table.sort(goals, function(a, b)
    if a.perDay ~= b.perDay then return a.perDay > b.perDay end
    return a.key < b.key
  end)
  info.goals = {}
  for _, row in ipairs(goals) do
    local key = select(2, ns.Cooldown(row.spellID)) or row.key
    Time(row)
    if #info.goals < GOALS and not Limited(row) and not used["goal:" .. key] and (hidden[row.key] or false) == (opts.hidden or false) then
      used["goal:" .. key] = true
      row.path, row.casters = Path(row), {}
      table.insert(info.goals, row)
    end
  end
  info.waiting = 0
  for _ in pairs(waiting) do info.waiting = info.waiting + 1 end
  return out, info
end
-- Leaves a row out of What to do from now on, on every character, or takes it back.
function ns.HideAdvice(row)
  TiboCraftProfitDB.adviceHidden = TiboCraftProfitDB.adviceHidden or {}
  TiboCraftProfitDB.adviceHidden[row.key] = not TiboCraftProfitDB.adviceHidden[row.key] or nil
end

function ns.HiddenCount()
  local count = 0
  for _ in pairs(TiboCraftProfitDB.adviceHidden or {}) do count = count + 1 end
  return count
end

-- What the player hid that `rows` lack (it doesn't pay now, or the filters leave it out), to have it back all the same: { key, name, spellID or itemID
-- (nil: a zone, kind "farm"), path (empty), gone = true }, by name.
function ns.HiddenGone(rows, search)
  local there, gone = {}, {}
  for _, row in ipairs(rows) do there[row.key] = true end
  for key in pairs(TiboCraftProfitDB.adviceHidden or {}) do
    local recipe = ns.Recipes[key]
    local itemID = not recipe and tonumber(tostring(key):match("^item:(%d+)")) or nil
    local name = recipe and recipe.n or itemID and ns.ItemDisplayName(itemID) or (tostring(key):gsub("^farm:", ""))
    if not there[key] and name:lower():find((search or ""):lower(), 1, true) then
      table.insert(gone, { key = key, name = name, spellID = recipe and key or nil, itemID = itemID, path = {},
        kind = not recipe and not itemID and "farm" or nil, gone = true })
    end
  end
  table.sort(gone, function(x, y) return x.name < y.name end)
  return gone
end

-- The Most to spend choice as copper: gold, or "half" or "quarter" of what this character has; nil for any.
function ns.AdviceMax(choice)
  local share = choice == "half" and 0.5 or choice == "quarter" and 0.25
  if share then return math.floor((ns.Money() or 0) * share) end
  return choice and choice * 10000 or nil
end

-- ns.planSize for a goal: its SIZES, and what the player's time takes.
local function SizeOf(opts)
  local size = { held = {} }
  for k, v in pairs(SIZES[opts.goal]) do size[k] = v end
  size.seconds, size.lambda = opts.seconds or size.seconds, (opts.rate or HOUR) / 3600
  return size
end

-- The watch list: the auction house materials of what your characters can craft, each with the most to pay for it
-- (`limit`). A recipe's materials may cost, at most, what leaves its sale, counted as What to do counts it, solid advice (Doubt)
-- and worth the time (`lambda`). While they cost less, each may go up in the same proportion, so that with all of them
-- under their limits it pays; while they cost more, each has to come down on its own, the others as they are. The recipe
-- that can pay most for a material sets its limit. Only prices it has been down to in the last days, and what then makes
-- ENOUGH (or `least`) in a batch: { itemID, limit, spellID, price (today's), gain (that batch's) }, the most gain first.
local WATCH, WATCH_DAYS = 5, 14 -- crafts priced together (one of a cooldown), and those last days
local function Watch(opts)
  local by, list, size, off, hidden = {}, {}, ns.planSize, opts.off or {}, TiboCraftProfitDB.adviceHidden or {}
  local sales = {}
  if not off.craft then table.insert(sales, "highest") end
  if ns.ShowDisenchant() and not off.disenchant then table.insert(sales, "disenchant") end
  local least = {} -- [itemID] = the lowest of the last days
  local function Least(itemID)
    if not least[itemID] then
      local lows, newest = ns.DailyLows(itemID)
      least[itemID] = ns.AuctionPrice(itemID)
      for day, low in pairs(lows) do if day > newest - WATCH_DAYS then least[itemID] = math.min(least[itemID], low) end end
    end
    return least[itemID]
  end
  for _, sellTo in ipairs(sales) do
    for _, e in ipairs(ns.Rank(ns.planAll and "characters" or "known", nil, nil, sellTo, WATCH)) do
      ns.Breathe()
      e = ns.AtUsual(e)
      local n = e.crafts or e.mostCrafts and WATCH -- (short of materials today: they may be listed when it's cheap)
      if n and not hidden[e.key] and e.revenue and e.batch.cost and e.seconds and #e.batch.auction > 0 and (sellTo ~= "disenchant" or e.deCan) then
        local revenue = e.revenue * n
        local row = { spellID = e.key, soldTo = e.soldTo, crafts = n, cost = 0, revenue = revenue, profit = revenue }
        local day = ns.Cooldown(e.key) and 1 or size.seconds / e.seconds * n -- how many crafts a batch has at most
        if e.soldTo == "vendor" then
          Weigh(row, 1, 0, nil, {})
        else
          local item, count = ns.SaleItem(e, n)
          local why = {}
          local chance, guess = ns.SellChance(item, count, why)
          Auctioned(row, item, count, e.soldTo == "auction" and (e.vendorValue or 0) * n or 0, chance, guess, why)
          day = math.min(day, (ns.RegionPerDay(item) or size.blind) * size.region * n / count)
        end
        local bought = 0
        for _, m in ipairs(e.batch.auction) do bought = bought + ns.AuctionCost(m.itemID, 0, m.count) end
        local most = math.min(row.expected / (1 + THIN), row.fallen or math.huge, revenue / (1 + (opts.margin or 0) / 100))
          - e.seconds * size.lambda - (e.batch.cost - bought)
        for _, m in ipairs(not Doubt(row) and most > 0 and e.batch.auction or {}) do
          local cost = ns.AuctionCost(m.itemID, 0, m.count)
          local limit = math.floor((most > bought and cost * most / bought or cost + most - bought) / m.count)
          local gain = (limit - Least(m.itemID)) * m.count / n * day
          if gain >= (opts.least or ENOUGH) and (not by[m.itemID] or limit > by[m.itemID].limit) then
            by[m.itemID] = { itemID = m.itemID, limit = limit, spellID = e.key, price = ns.AuctionPrice(m.itemID), gain = gain }
          end
        end
      end
    end
  end
  for _, w in pairs(by) do table.insert(list, w) end
  table.sort(list, function(a, b) if a.gain ~= b.gain then return a.gain > b.gain end return a.itemID < b.itemID end)
  return list
end
-- opts: ns.Advice's who, goal, rate, seconds, least, margin and off.
function ns.WatchList(opts)
  if opts.who == "all" then return With("planSize", SizeOf(opts), ns.PlanAll, Watch, opts) end
  return With("planSize", SizeOf(opts), Watch, opts)
end
-- Replaces the auction addon's list of its own with it: searched, it shows only what is under its limit, and brings every
-- price up to date for What to do (read in Auctionator's code, not tested in game). Returns the lines that say so.
function ns.MakeWatchList(opts)
  local Market, name, terms, said = ns.Adapters.Market, addonName .. ": " .. L["watch"], {}, {}
  for i, w in ipairs(ns.WatchList(opts)) do
    terms[i] = Market.SearchTerm(ns.ItemName(w.itemID), nil, w.limit)
    said[i] = string.format(w.price <= w.limit and L["%s: up to %s, cheap enough now at %s (%s)"] or L["%s: up to %s, now %s (%s)"],
      ns.ItemName(w.itemID), ns.FormatMoney(w.limit), ns.FormatMoney(w.price), ns.Recipes[w.spellID].n)
  end
  if #terms == 0 then
    Market.DeleteList(name) -- (the last one's limits no longer hold)
    return { L["Nothing to watch: no recipe would pay at the lowest prices of the last days, with these choices."] }
  end
  Market.MakeList(name, terms)
  table.insert(said, 1, string.format(L["%s list \"%s\": %d materials, each with the most to pay for it."], Market.name, name, #terms))
  table.insert(said, 2, L["Search it at the auction house: only those cheap enough for their recipe to pay come out. Then look " ..
    "here again, at the new prices, before you buy."])
  return said
end

function ns.Advice(opts)
  local size, money = SizeOf(opts), ns.Money() -- (nobody spends what they don't have)
  size.jobs = ns.JobsHold and ns.JobsHold() or nil
  if money then
    local kept = math.min(money, math.floor((size.jobs and size.jobs.cost or 0) + 0.5)) -- (what the open jobs are to spend)
    money = money - kept
    opts = setmetatable({ gold = money, kept = kept, max = math.min(opts.max or math.huge, math.floor(money * size.stake)) }, { __index = opts })
  end
  if opts.who == "all" then return With("planSize", size, ns.PlanAll, Advice, opts) end
  return With("planSize", size, Advice, opts)
end

-- A row's verdict (ns.RecipeDetails' shape): what it leaves on average, and why.
function ns.AdviceVerdict(row)
  local reason = row.kind == "farm" and L["Nothing to lose but the time."]
    or row.soldTo == "vendor" and L["A vendor always buys it."]
  if not reason then
    reason = string.format(row.guess and L["Chance it sells at the price counted: %d%%, a guess."]
      or L["Chance it sells at the price counted: %d%%."], math.floor(row.chance * 100 + 0.5)) .. " "
      .. string.format(L["If it does, you make %s."], ns.FormatMoney(row.profit)) .. " "
      .. string.format(row.loss <= 0 and L["If not, listed again for less it still leaves about %s."]
        or L["If not, you lose about %s, listed again for less or sold to a vendor."], ns.FormatMoney(math.abs(row.loss)))
  end
  if row.doubt then reason = row.doubt .. ". " .. reason end
  if row.instead then
    reason = string.format(L["It shares its cooldown with %s, which is ranked above: make only one of them."], row.instead) .. " " .. reason
  end
  if row.soldTo ~= "vendor" and #row.why > 0 then reason = reason .. " (" .. table.concat(row.why, "; ") .. ")" end
  if row.days then
    reason = reason .. " " .. string.format(L["It would have paid on %d of the last %d days scanned."], row.paid, row.days)
  end
  if (row.stocked or 1) < 1 then
    reason = reason .. " " .. string.format(L["Counted at a %d%% chance that the vendor has it."],
      math.floor(row.stocked * 100 + 0.5))
  end
  if row.kind == "bid" then
    reason = reason .. " " .. string.format(L["Counted at a %d%% chance that nobody outbids you: if they do, the mail " ..
      "brings your gold back."], math.floor(WIN * 100 + 0.5))
  end
  return { tone = row.doubt and "bad" or row.confidence >= SAFE and "good" or row.expected > 0 and "care" or "bad", score = row.confidence,
    text = string.format(L["%s on average"], ns.FormatMoney(row.expected)), reason = reason }
end

-- A row's figures, for the whole of it (ns.RecipeDetails' shape).
function ns.AdviceFigures(row)
  return { { row.kind == "goal" and L["Profit each time"] or L["Total profit"], ns.SignedMoney(row.profit)
      .. (row.cost > 0 and string.format("  %d%%", math.floor(row.profit / row.cost * 100 + 0.5)) or "") },
    { L["On average"], ns.SignedMoney(row.expected) },
    { L["Cost"], ns.FormatMoney(row.cost) }, row.perDay and { L["A day, on average"], ns.SignedMoney(row.perDay) }
      or { L["Gold per hour"], ns.SignedMoney(row.hourly) } }
end

-- The details of a row that is an item of no other view (ns.RecipeDetails' shape): AdviceSteps says the rest.
function ns.TradeDetails(row)
  if row.kind == "resell" or row.kind == "deal" or row.spellID then return nil end
  if row.kind == "farm" then
    local rows = {}
    for i = 1, math.min(12, #row.items) do
      local m = row.items[i]
      table.insert(rows, { string.format("%.1f %s", m.count, ns.ItemName(m.itemID)), ns.FormatMoney(m.value),
        m.sold == 0 and L["Sold to a vendor."]
          or m.sold < m.count and string.format(L["%.1f at the auction house, the rest to a vendor."], m.sold) or nil })
    end
    table.insert(rows, { L["Coins"], ns.FormatMoney(row.coins) })
    return { title = "|cffffd100" .. row.name .. "|r", alerts = {},
      sections = { { title = string.format(L["What %s gives there"], ns.TripText(row.seconds)), rows = rows } },
      lines = { string.format(L["Measured from the %s you have looted there: corpses, nodes and fishing. An item you " ..
        "got fewer than 3 times counts at a vendor's price: luck isn't a wage. What you do now weighs more than what " ..
        "you did hours ago."], ns.TripText(row.measured)) }, more = L["More detail"] }
  end
  local today, usual = ns.AuctionPrice(row.saleItem), ns.UsualPrice(row.saleItem) or ns.UsualLow(row.saleItem)
  local prices = { { L["Lowest auction"], ns.FormatMoney(today) }, { L["Usual price"], ns.FormatMoney(usual) } }
  local vendor = ns.SellValue(row.saleItem)
  if vendor > 0 then table.insert(prices, { L["A vendor pays"], ns.FormatMoney(vendor) }) end
  return { title = "|cffffd100" .. row.name .. "|r", alerts = {},
    sections = { { title = ns.ItemDisplayName(row.saleItem), rows = prices } },
    lines = { L["Click the item with the auction house open to search for it."] }, more = L["More detail"] }
end

-- The steps of a row, in order, as sections of its details (ns.RecipeDetails' shape), one for each turn of a character:
-- what to buy, make, disenchant and sell on it, and what to mail to the next. Each buys what its own crafts take.
function ns.AdviceSteps(row)
  local sections, count, steps, me = {}, 0, nil, ns.MyName()
  local function On(who) -- (the steps that follow are its)
    if steps and sections[#sections].who == who then return end
    steps = {}
    table.insert(sections, { who = who, rows = steps, title = #sections > 0 and string.format(L["Then, on %s"], First(who))
      or (row.path[2] or who ~= me) and string.format(L["What to do: on %s"], First(who)) or L["What to do"] })
  end
  local function Step(label, value, note)
    count = count + 1
    table.insert(steps, { count .. ". " .. label, value or "", note })
  end
  local function List(items)
    local parts = {}
    for _, m in ipairs(items) do table.insert(parts, math.ceil(m.count) .. " " .. ns.ItemName(m.itemID)) end
    return table.concat(parts, ", ")
  end
  local function Mail(from, to, what)
    if from ~= to then Step(string.format(L["Mail to %s"], First(to)), "", what) end
  end
  local cost = ns.FormatMoney(row.cost - (not row.needs and row.learn or 0))
  if row.needs then
    On(row.crafter)
    Step(string.format(L["Raise %s to %d"], ns.ProfessionText(ns.Recipes[row.spellID].p), row.needs),
      string.format(L["%d now"], row.skill), L["What raising it costs isn't counted. A high skill also asks for a character level."])
  end
  if row.from then
    On(row.crafter)
    Step(L["Get the recipe"], "", string.format(L["Vendor: %s. What it costs isn't counted: it isn't gold, or isn't known."], row.from))
  end
  if row.learn then
    local vendors = row.pattern and ns.VendorSupply(row.pattern) and ns.RecipeVendors(row.pattern) or {}
    On(row.crafter)
    Step(L["Learn the recipe"], ns.FormatMoney(row.learn), row.pattern
      and string.format(vendors[1] and L["%s, from %s."] or ns.VendorSupply(row.pattern) and L["%s, from a vendor."]
        or L["%s, from the auction house."], ns.ItemName(row.pattern), vendors[1] and vendors[1].name
        .. (ns.VendorPlace(vendors[1]) and " · " .. ns.VendorPlace(vendors[1]) or "")) or L["From a trainer."])
  end
  if row.batch then
    local batch, r = row.batch, ns.Recipes[row.spellID]
    local vendor, buyers, buying, paid = {}, {}, 0, false
    for _, m in ipairs(batch.vendor) do vendor[m.itemID] = true end
    for _, step in ipairs(row.chain) do
      if #step.bought > 0 and not buyers[step.who] then buyers[step.who], buying = true, buying + 1 end
    end
    local function Buy(label, items)
      if #items == 0 then return end
      Step(label, paid and L["(included)"] or buying > 1 and string.format(L["%s in all"], cost) or cost, List(items))
      paid = true
    end
    -- One character's crafts after another's: what they take bought first, and what others need of them mailed after.
    local i = 1
    while i <= #row.chain do
      local who, last = row.chain[i].who, i
      while row.chain[last + 1] and row.chain[last + 1].who == who do last = last + 1 end
      local auctions, vendors = {}, {}
      for n = i, last do
        for _, m in ipairs(row.chain[n].bought) do
          Add(vendor[m.itemID] and vendors or auctions, m.itemID, m.count)
        end
      end
      On(who)
      Buy(L["Buy at the auction house"], auctions)
      Buy(L["Buy from vendors"], vendors)
      for n = i, last do
        local step = row.chain[n]
        if step.spellID then
          local cooldown = not row.needs and ns.Cooldown(step.spellID) and (ns.CooldownStateText(step.spellID, step.who)
            or L["Only if its cooldown is ready: it isn't known for this character."])
          Step(string.format(L["Craft with %s"], First(who)), step.times .. "x",
            ns.Recipes[step.spellID].n .. (cooldown and ". " .. cooldown or ""))
        elseif step.convert then
          Step(string.format(L["Convert with %s"], First(who)), step.times .. "x", string.format(L["%s, by using them."],
            ns.ItemName(step.item)))
        else
          local gear = {}
          for _, m in ipairs(step.bought) do Add(gear, m.itemID, m.count) end
          for _, m in ipairs(step.made) do Add(gear, m.step.item, m.count) end
          Step(string.format(L["Disenchant with %s"], First(who)), step.times .. "x", string.format(L["%s, for %s on " ..
            "average. If you get less, buy the rest."], List(gear), List({ { itemID = step.item, count = step.count } })))
        end
      end
      local makes, takers, taken = {}, {}, {}
      for n = i, last do makes[row.chain[n]] = true end
      for n = last + 1, #row.chain do
        local to = row.chain[n].who
        for _, m in ipairs(row.chain[n].made) do
          if makes[m.step] and to ~= who then
            if not taken[to] then taken[to] = {} table.insert(takers, to) end
            Add(taken[to], m.step.item, m.count)
          end
        end
      end
      for _, to in ipairs(takers) do Mail(who, to, List(taken[to])) end
      i = last + 1
    end
    if row.kind == "disenchant" then
      Mail(row.crafter, row.who, List({ { itemID = r.m[1], count = ns.Yield(r) * row.crafts } }))
      On(row.who)
      Step(string.format(L["Disenchant with %s"], First(row.who)), math.floor(ns.Yield(r) * row.crafts + 0.5) .. "x",
        ns.ItemName(r.m[1]))
    end
  elseif row.kind == "deal" then
    On(row.who)
    Step(L["Buy at the auction house"], cost, row.name)
    Step(string.format(L["Disenchant with %s"], First(row.who)), "1x", row.name)
  elseif row.kind == "farm" then
    local best = {}
    for i = 1, math.min(3, #row.items) do table.insert(best, ns.ItemName(row.items[i].itemID)) end
    On(row.who)
    Step(string.format(L["Loot in %s"], row.name), ns.TripText(row.seconds), table.concat(best, ", "))
    Step(L["Sell what it gives"], ns.FormatMoney(row.revenue), L["Each at the auction house or to a vendor, whichever " ..
      "leaves more."])
    return sections
  elseif row.kind == "have" then
    On(row.who)
    if row.soldTo == "disenchant" then
      Step(string.format(L["Disenchant with %s"], First(row.who)), row.count .. "x", row.name)
    else
      Step(L["Take it from your bags"], row.count .. "x", row.name)
    end
  elseif row.kind == "goods" then
    local v = row.vendor
    On(me)
    Step(L["Buy from a vendor"], cost, row.count .. " " .. row.name .. " · " .. (v and v.name .. " · "
      .. (ns.VendorPlace(v) or L["place unknown"]) or L["place unknown"]) .. (row.seconds and " · "
      .. ns.TripText(row.seconds) or "") .. (row.stocked < 1 and ". " .. L["The vendor keeps few: there may be none."] or ""))
  elseif row.count then
    On(me)
    Step(row.kind == "bid" and L["Bid at the auction house"] or L["Buy at the auction house"], cost,
      row.count .. " " .. row.name .. (row.kind == "flip" and row.count > 1
      and ". " .. L["All those cheaper than your price: one left would sell before yours."] or "")
      .. (row.seen and " " .. string.format(L["Seen %s ago."], ns.Ago(time() - row.seen)) or ""))
    if row.kind == "convert" then
      Step(string.format(L["Convert with %s"], First(me)), row.times .. "x", string.format(L["%s, by using them."],
        row.saleCount .. " " .. ns.ItemName(row.saleItem)))
    end
  else
    local v = row.vendor
    On(me)
    Step(L["Buy from a vendor"], cost, (v and v.name .. " · " .. (ns.VendorPlace(v) or L["place unknown"])
      or L["place unknown"]) .. (row.seconds and " · " .. ns.TripText(row.seconds) or "")
      .. (row.stocked == 1 and "" or ". " .. (row.visits > 0
        and string.format(L["In stock on %d of your %d visits."], row.had, row.visits)
        or L["You haven't visited this vendor yet: it may not have it."])))
  end
  local note
  if row.kind == "disenchant" or row.kind == "deal" or row.soldTo == "disenchant" then
    note = string.format(L["What it gives on average, mostly %s."], ns.ItemName(row.saleItem
      or (ns.DisenchantMain(ns.Recipes[row.spellID].m[1]))))
  elseif row.soldTo ~= "vendor" then
    local item, counted = Sold(row)
    local low = ns.AuctionPrice(item)
    note = row.each and string.format(L["List each at about %s."], ns.FormatMoney(row.each))
      or low and string.format(L["List each just under the lowest auction, %s now."], ns.FormatMoney(low))
    if row.usual then
      note = (note and note .. " " or "") .. string.format(L["Counted at %s each: today's price may not last. Unsold, list it again at about that."],
        ns.FormatMoney(counted))
    end
  end
  if row.usual and row.soldTo == "disenchant" then
    note = note .. " " .. L["Counted at its usual price: today's is over it."]
  end
  local item = Sold(row)
  local pace = row.soldTo ~= "vendor" and ns.Pace(item)
  if pace then
    note = (note and note .. " " or "") .. string.format(L["About %s sell a day, %d listed now."],
      pace.perDay >= 10 and string.format("%d", pace.perDay) or string.format("%.1f", pace.perDay), pace.listed)
    local region, addon = ns.RegionPerDay(item)
    if region then
      note = note .. " " .. string.format(L["%s: %s a day over the region."], addon,
        region >= 10 and string.format("%d", region) or string.format("%.1f", region))
    end
  end
  local listed = row.soldTo ~= "vendor" and item and ns.YoursToday(item) or 0
  if listed > 0 then
    note = (note and note .. " " or "") .. string.format(L["You have %d listed or sold today: this batch counts them in what sells in a day."], listed)
  end
  if row.ahead then
    note = (note and note .. " " or "") .. string.format(L["Your open jobs have %d more to sell: they count too."], row.ahead)
  end
  local region, addon = nil, nil
  if row.soldTo ~= "vendor" and item then region, addon = ns.RegionPrice(item) end
  if region then
    note = (note and note .. " " or "") .. string.format(L["%s: over the region, one sells for %s on average."], addon,
      ns.FormatMoney(region))
  end
  Step(row.soldTo == "vendor" and L["Sell to a vendor"] or L["Sell at the auction house"],
    ns.FormatMoney(row.revenue), note)
  return sections
end

-- The same steps as the tooltip of a row that takes several characters, over `owner`.
function ns.AdviceTip(owner, row)
  GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
  GameTooltip:SetText(row.name)
  for _, section in ipairs(ns.AdviceSteps(row)) do
    GameTooltip:AddLine(section.title)
    for _, step in ipairs(section.rows) do
      GameTooltip:AddLine(step[1] .. (step[3] and ": " .. step[3] or ""), 1, 1, 1, true)
    end
  end
  GameTooltip:Show()
end
