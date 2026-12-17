local _, ns = ...

-- The route itself: pure logic, no game API (tested outside the game).
--
-- For each slot group the plan holds what you wear until the best item you
-- can get beats it by more than the group's tolerance (and by at least
-- `minGain` points), and then takes that best item; unless, with `minLast`,
-- a better one still would replace that within `minLast` levels: then it waits
-- for the better one (an empty slot takes what there is, unless it costs
-- money: bought, or crafted from priced materials). With one set of weights
-- the best obtainable score only grows with level, so taking the best item
-- at each forced change is the chain with the fewest changes that never
-- falls further behind than the tolerance. The two hands (groups that name each other as `pair`) are
-- judged together, level by level: a hand's tolerance is of both hands'
-- score, as Forever Leveling BiS's tooltip shares a weapon's gain, and a
-- two-hander has to beat both. With `perPoint`, a source that costs more than that for each
-- score point the item adds over what it would replace is passed over. With
-- `perUse`, so is one that costs more than that for each level the item
-- would be worn: until the candidates not taken, coming in as they open into
-- the group's worst slot, replace that item itself (GoneAt), those judged by
-- the other caps only, so that the cap doesn't ask itself, and not counting
-- a priced source already open: the route has just passed it over; an item
-- nothing replaces by `maxLevel` is worn until then (at `maxLevel` itself,
-- no level: nothing priced passes).
-- License: GPL-3.0-or-later.

local Route = {}
ns.Route = Route

-- Whether source `s` of item `id` is a quest already planned for another
-- item (usedQuests: quest ID -> the item planned from it).
local function Spent(s, id, usedQuests)
    return s.quest and usedQuests[s.quest] and usedQuests[s.quest] ~= id
end

-- Whether source `s` costs more than `perPoint` (copper; 0: no cap) for
-- each of the `gain` score points it brings.
local function Dear(s, gain, perPoint)
    return perPoint > 0 and s.price ~= nil and s.price > perPoint * gain
end

-- Whether priced source `s` costs more than `perUse` (copper; 0: no cap)
-- for each of the `levels` levels the item would be worn (nil: not asked).
local function ShortLived(s, levels, perUse)
    return perUse > 0 and levels and s.price ~= nil and s.price > perUse * levels
end

-- The lowest level candidate `c` can be had at, by a quest not planned yet
-- for another item and not too dear for `gain` points; nil when there is no
-- such way. With `after`, a priced source open by that level doesn't count
-- either. The cap per level worn (`perUse`, optional) is asked only of what
-- it leaves out even worn from when it opens (not before `level`) until
-- `maxLevel`: the route can never take that. Asked in full it would need
-- GoneAt, which asks this.
local function FirstLevel(c, usedQuests, gain, perPoint, after, perUse, level, maxLevel)
    for _, s in ipairs(c.sources) do
        if not Spent(s, c.id, usedQuests) and not Dear(s, gain, perPoint)
            and not (after and s.price and s.level <= after)
            and not ShortLived(s, perUse and maxLevel - math.max(s.level, level), perUse or 0) then
            return s.level
        end
    end
end

-- What tells a candidate from the others: its item, and its random suffix if it has one.
local function Key(c)
    return c.suffix and (c.id .. ":" .. c.suffix) or c.id
end

-- The level after `level` (up to `maxLevel`) when a candidate of group `g`
-- not in `taken` would replace an item of score `score` (`other`: the other
-- hand's, for a hand), of lighter armor after `lastLevel` (optional); nil
-- when none would. A candidate counts from its first source not planned in
-- `usedQuests` (optional) nor over `perPoint`, nor one `perUse` (optional)
-- leaves out even worn until `maxLevel` (FirstLevel). Every candidate is held to the one-hand threshold, from its
-- own group only, and replaces the item itself, not a worse one in another
-- slot of the group (the until level Missed shows; the cap per level worn
-- asks GoneAt).
local function ReplacedAt(g, score, other, lastLevel, level, maxLevel, minGain, perPoint, taken, usedQuests, perUse)
    local need, at = math.max(score + (score + other) * g.tolerance, score + minGain), nil
    for _, c in ipairs(g.candidates) do
        if c.score > need and not taken[Key(c)] then
            local from = FirstLevel(c, usedQuests or {}, c.score - score, perPoint, nil, perUse, level, maxLevel)
            if from and not (c.lastLevel and from > c.lastLevel) then
                from = math.max(from, level + 1)
                if from <= maxLevel and (not at or from < at) then at = from end
            end
        end
    end
    if lastLevel and lastLevel < maxLevel and (not at or lastLevel + 1 < at) then at = math.max(lastLevel + 1, level + 1) end
    return at
end

-- The cap per level worn's question: the level after `level` (up to
-- `maxLevel`) when candidate `pick`, put into slot `slot` of group `g`'s
-- `slots` ({ score }, as they hold now), would itself be replaced
-- (`other`: the other hand's score, for a hand); nil when it isn't by then.
-- The candidates not in `taken` (nor `pick`) come in as they open (at the same level best
-- first, as Advance takes them), each into the worst slot when it beats it
-- as a swap must; so with several slots a better one may replace another
-- slot. A candidate counts from its first source not planned in `usedQuests`
-- (optional) nor over `perPoint` for what it adds over the worst slot now,
-- nor one `perUse` (optional) leaves out even worn until `maxLevel`,
-- and not from a priced source already open at `level`: candidates are
-- scanned best first, so the route has just passed that over (a cap), and as
-- the levels it would last only shrink it stays passed over. Lighter armor
-- isn't replaced by heavier armor opening: the route keeps it. With one
-- slot, ReplacedAt's level without `lastLevel`, priced sources open aside.
local function GoneAt(g, slots, slot, pick, other, level, maxLevel, minGain, perPoint, taken, usedQuests, perUse)
    local held = {}
    for i, s in ipairs(slots) do held[i] = s.score or 0 end
    held[slot] = pick.score
    local least, own = math.min(unpack(held)), Key(pick)
    local coming = {}
    for _, c in ipairs(g.candidates) do
        local key = Key(c)
        if c.score > least and key ~= own and not taken[key] then
            local from = FirstLevel(c, usedQuests or {}, c.score - least, perPoint, level, perUse, level, maxLevel)
            if from and not (c.lastLevel and from > c.lastLevel) then
                from = math.max(from, level + 1)
                if from <= maxLevel then coming[#coming + 1] = { c = c, from = from } end
            end
        end
    end
    table.sort(coming, function(a, b)
        if a.from ~= b.from then return a.from < b.from end
        if a.c.score ~= b.c.score then return a.c.score > b.c.score end
        return a.c.id < b.c.id
    end)
    for _, e in ipairs(coming) do
        local worst = 1
        for i = 2, #held do
            if held[i] < held[worst] then worst = i end
        end
        local w = held[worst]
        if e.c.score > math.max(w + (w + other) * g.tolerance, w + minGain) then
            if worst == slot then return e.from end
            held[worst] = e.c.score
        end
    end
end

-- Whether, at level `l`, a better candidate than `pick` comes within
-- `minLast` levels, so that `pick` is skipped and waited past: one of
-- `cands` (best first) that beats `pick` as a swap must, not in ctx.taken,
-- open after `l` and before `l + minLast` (and by ctx.maxLevel), at a source
-- not too dear for what it adds over `wScore` (what the slot holds; `lost`:
-- the other hand's score a two-hander gives up; `other`: the other hand's).
-- ctx: { taken, usedQuests, perPoint, perUse, minGain, maxLevel }.
-- Returns the level the best such candidate comes at, and that candidate
-- (the best, not the first to come: one sooner may be skipped in turn); nil
-- when none does. The cap per level worn is asked only of what it leaves out
-- even worn until ctx.maxLevel (FirstLevel): `pick` may wait for one that
-- cap then passes over, and be taken late.
local function Waits(cands, pick, l, wScore, lost, other, tolerance, minLast, ctx)
    -- (waited for, a better one replaces what the slot holds now)
    local held = pick.score + (pick.twoHand and 0 or other)
    local beats = math.max(pick.score + held * tolerance, pick.score + ctx.minGain)
    for _, c in ipairs(cands) do
        if c.score <= beats then return nil end
        local from = not ctx.taken[Key(c)] and FirstLevel(c, ctx.usedQuests, c.score - wScore - lost, ctx.perPoint,
            nil, ctx.perUse, l, ctx.maxLevel)
        if from and from > l and from < l + minLast and from <= ctx.maxLevel
            and not (c.lastLevel and from > c.lastLevel) then
            return from, c
        end
    end
    return nil
end

-- The first way to get candidate `c` at level `level` for `gain` points: its
-- sources are sorted by level; a quest gives one reward, so a quest already
-- planned for another item is skipped, and so is a source too dear. With
-- group state `st` (else that cap isn't asked), also a source over
-- ctx.perUse for the levels `c` would last in its slot `slot` (GoneAt, or
-- until ctx.maxLevel; `other`: the other hand's score).
-- ctx: { usedQuests, perPoint, perUse, taken, minGain, maxLevel }.
local function SourceAt(c, level, ctx, gain, st, slot, other)
    -- (how long `c` lasts; worked out once, at its first priced source, as
    -- it costs a scan)
    local levels
    for _, s in ipairs(c.sources) do
        if s.level > level then return nil end
        if not Spent(s, c.id, ctx.usedQuests) and not Dear(s, gain, ctx.perPoint) then
            if st and ctx.perUse > 0 and s.price and levels == nil then
                levels = (GoneAt(st.g, st.slots, slot, c, other, level, ctx.maxLevel, ctx.minGain, ctx.perPoint,
                    ctx.taken, ctx.usedQuests, ctx.perUse) or ctx.maxLevel) - level
            end
            if not ShortLived(s, levels, ctx.perUse) then return s end
        end
    end
end

-- groups: { { key = "HEAD", tolerance = 0.15 (holds an item while the best
--   obtainable is within 15% of it), worn = { { id = 1, score = 3.2 }, ... }
--   (one per slot of the group; id nil for an empty slot; suffixes: the
--   worn copy's bonus IDs, if any, a random suffix's among them; twoHand:
--   a two-hander, which keeps the other hand empty),
--   pair (optional: the key of the other hand's group),
--   candidates = { { id, score, sources = { { level, quest = id or nil,
--     price (optional: it costs money, a craft's its materials'),
--     minLast (optional: its own, if higher),
--     owned (optional: the player has it already, so how long it lasts doesn't matter), ... } },
--     lastLevel (optional: not picked past this level), suffix (optional:
--     this candidate is the item with that random suffix: another item
--     than the plain one and than its other suffixes), twoHand (optional:
--     a two-hander: it takes both hands) } } } }
-- Returns the steps in level order: { level, group, slot, id, suffix, score, source,
--   prevId, prevScore, untilLevel (nil: to the end), gain (the score it adds:
--   for a two-hander, over both hands), base (what that gain is a share of:
--   what it replaces, both hands' score for a hand) }.
-- And second, what the levels rule (`minLast`) skips at `level`: per group,
--   the item the route would have taken then had no better one come within
--   those levels, shaped as a step (no untilLevel) with `skipped = true`,
--   `betterId`, `betterSuffix` (the best better one coming within those
--   levels: Waits) and `betterLevel` (when it comes). An empty slot only skips what
--   costs money, and what a price cap leaves out is never the pick: neither is listed.
-- `minGain`: swaps worth fewer score points than this are ignored.
-- `minLast`: an item that a better one would replace within this many levels is skipped (0: none is).
-- `usedQuests` (optional): the quests planned so far, quest ID -> item ID,
--   kept between calls: a second route (another spec's) can take the same
--   item from a quest, but not another of its rewards.
-- `perPoint` (optional): the most a source's price may be for each score
--   point the item adds (copper; 0 or nil: no cap).
-- `perUse` (optional): the most a source's price may be for each level the
--   item would be worn there (copper; 0 or nil: no cap): until GoneAt, a
--   better candidate's priced source open already not counted (passed over),
--   or until `maxLevel` when none replaces it.

-- A group made ready for Build: its slots as worn (worn items taken), its
-- candidates best first, each one's sources sorted.
local function Prepare(g, level, taken)
    local st = { g = g, slots = {}, last = {}, cands = {} }
    for i, w in ipairs(g.worn) do
        st.slots[i] = { id = w.id, score = w.score or 0, twoHand = w.twoHand }
        if w.id then
            taken[w.id] = true
            for _, suffix in ipairs(w.suffixes or {}) do taken[w.id .. ":" .. suffix] = true end
        end
    end
    for _, c in ipairs(g.candidates) do
        -- (at the same level, or both open already, a source that costs money comes last)
        table.sort(c.sources, function(a, b)
            local la, lb = math.max(a.level, level), math.max(b.level, level)
            if la ~= lb then return la < lb end
            return (a.price or 0) < (b.price or 0)
        end)
        st.cands[#st.cands + 1] = c
    end
    table.sort(st.cands, function(a, b)
        if a.score ~= b.score then return a.score > b.score end
        return a.id < b.id
    end)
    return st
end

-- The score of what group state `st`'s slots hold, together.
local function Held(st)
    local n = 0
    for _, slot in ipairs(st.slots) do n = n + slot.score end
    return n
end

-- The best candidate of group state `st` that could be had at level `l`
-- into an empty slot, other than `but` (a key): its score, or 0. An
-- estimate: the cap per level worn isn't asked, as for what comes later.
local function Best(st, l, ctx, but)
    for _, c in ipairs(st.cands) do
        local key = Key(c)
        if key ~= but and not ctx.taken[key] and not (c.lastLevel and l > c.lastLevel)
            and SourceAt(c, l, ctx, c.score) then
            return c.score
        end
    end
    return 0
end

-- Takes, at level `l`, what group state `st` swaps (Build's rules), into
-- ctx.steps. With `partner` (the other hand's state: the hands are judged
-- together), the tolerance is of both hands' score; a two-hander picked
-- (c.twoHand) must beat both hands and empties the other; and while this
-- hand holds a two-hander the other takes nothing, and a one-hander that
-- replaces it counts the best item the other hand could then take.
local function Advance(st, l, ctx, partner)
    local g, slots, last, tolerance, minGain = st.g, st.slots, st.last, st.g.tolerance, ctx.minGain
    if partner and partner.slots[1] and partner.slots[1].twoHand then return end
    while true do
        local worst = 1
        for i = 2, #slots do
            if slots[i].score < slots[worst].score then worst = i end
        end
        local w = slots[worst]
        local other = partner and Held(partner) or 0
        -- (the hands' total before the swap: what its share is of)
        local base = w.score + other
        local need = math.max(w.score + base * tolerance, w.score + minGain)
        local needTwo = math.max(base * (1 + tolerance), base + minGain) -- (a two-hander takes both hands)
        local pick, source, extra
        -- (a worn two-hander: the most the other hand could add, for when to stop looking)
        local most = w.twoHand and partner and Best(partner, l, ctx) or 0
        for _, c in ipairs(st.cands) do
            if c.score + most <= math.min(need, needTwo) then break end
            local key = Key(c)
            if not ctx.taken[key] and not (c.lastLevel and l > c.lastLevel) then
                -- (a one-hander for a worn two-hander: with what the other hand could then take)
                extra = w.twoHand and partner and Best(partner, l, ctx, key) or 0
                local lost = c.twoHand and other or 0
                if c.score + extra > (c.twoHand and needTwo or need) then
                    source = SourceAt(c, l, ctx, c.score + extra - w.score - lost, st, worst,
                        c.twoHand and 0 or other + extra)
                    if source then pick = c break end
                end
            end
        end
        if not pick then break end
        local lost = pick.twoHand and other or 0
        -- (a source can ask for more: what is bought should last longer;
        -- an empty slot takes what there is, but doesn't pay for it: a
        -- craft's price, its materials', is paid as a purchase is)
        local minLast = source.owned and 0 or math.max(ctx.minLast, source.minLast or 0)
        local at, better
        if minLast > 0 and (w.id or source.price) then
            at, better = Waits(st.cands, pick, l, w.score, lost, other, tolerance, minLast, ctx)
        end
        if at then
            -- (at the character's level: what the route skips now, for the window)
            if l == ctx.level then
                ctx.skipped[#ctx.skipped + 1] = { level = l, group = g.key, slot = worst, id = pick.id,
                    suffix = pick.suffix, score = pick.score, source = source, prevId = w.id, prevScore = w.score,
                    gain = pick.score - w.score - lost, base = base, skipped = true, betterLevel = at,
                    betterId = better.id, betterSuffix = better.suffix }
            end
            break
        end
        ctx.taken[Key(pick)] = true
        if source.quest then ctx.usedQuests[source.quest] = pick.id end
        if last[worst] then last[worst].untilLevel = l end
        local step = { level = l, group = g.key, slot = worst, id = pick.id, suffix = pick.suffix, score = pick.score,
            source = source, prevId = w.id, prevScore = w.score, gain = pick.score - w.score - lost, base = base }
        last[worst] = step
        ctx.steps[#ctx.steps + 1] = step
        slots[worst] = { id = pick.id, score = pick.score, twoHand = pick.twoHand }
        -- (a two-hander empties the other hand)
        if pick.twoHand and partner then
            for i, slot in ipairs(partner.slots) do
                if partner.last[i] then partner.last[i].untilLevel = l end
                partner.last[i] = nil
                partner.slots[i] = { score = 0 }
            end
        end
    end
end

function Route.Build(groups, level, maxLevel, minGain, minLast, usedQuests, perPoint, perUse)
    local ctx = { steps = {}, taken = {}, usedQuests = usedQuests or {}, perPoint = perPoint or 0, perUse = perUse or 0,
        minGain = minGain, minLast = minLast, maxLevel = maxLevel, level = level, skipped = {} }
    local byKey, done = {}, {}
    for _, g in ipairs(groups) do byKey[g.key] = g end
    for _, g in ipairs(groups) do
        if not done[g] then
            -- (the hands: their own group each, judged together, level by level)
            local other = g.pair and byKey[g.pair]
            done[g] = true
            local st = Prepare(g, level, ctx.taken)
            local partner = other and not done[other] and Prepare(other, level, ctx.taken)
            if partner then done[other] = true end
            for l = level, maxLevel do
                Advance(st, l, ctx, partner)
                if partner then Advance(partner, l, ctx, st) end
            end
        end
    end
    -- (stable by level: a group's steps stay in order)
    local steps = ctx.steps
    for i, s in ipairs(steps) do s.order = i end
    table.sort(steps, function(a, b)
        if a.level ~= b.level then return a.level < b.level end
        return a.order < b.order
    end)
    return steps, ctx.skipped
end

-- What the price caps leave out at `level`, after route `steps` (Route.Build's
-- for `groups`, each group also with `dear` candidates: those whose auction
-- sources are over a price cap, each source with `dear = true`): per group,
-- the candidates not in the route that the route would take with no cap (they
-- beat what is worn as a swap must: tolerance, `minGain`) and that are better
-- than what the route has the slot hold at that level (its worst slot once
-- the steps up to `level` are made), whose cheapest source a cap leaves out: a
-- dear one, or one over `perPoint` (copper per point; 0: none) for what it
-- adds over what is worn, or over `perUse` (copper per level worn, optional;
-- 0: none) for the levels it would be worn in the worst slot of what the
-- route has the group hold (GoneAt; none: until `maxLevel`); and that the levels
-- rule (`minLast`, optional:
-- Build's, or the source's own if higher) wouldn't skip anyway, a better
-- candidate coming within that many levels. Up to MISSED_PER_GROUP per
-- group, the cheapest per point first. (An item a cap takes out of the route is always among them:
-- what the route takes instead is worse, and may be close enough that the
-- item wouldn't beat it by the tolerance.)
-- Returns them shaped as steps, cheapest per point first, each replacing what
-- is worn (the group's worst slot), as the route's own steps at that level
-- do and as the BiS addon's tooltip compares: `prevId`, `prevScore` and
-- `perPoint` are against it. Each with
-- `missed = true` and `untilLevel`: the first level up to `maxLevel` an
-- affordable candidate the route hasn't taken by `level` would replace it
-- (nil: none would); for one left out by `perUse` alone, the level that cap
-- judged by (GoneAt; nil: worn until `maxLevel`), so that the row says why.
local MISSED_PER_GROUP = 3

function Route.Missed(groups, steps, level, maxLevel, minGain, perPoint, minLast, perUse)
    perUse = perUse or 0
    local taken, takenNow = {}, {}
    local wait = { taken = takenNow, usedQuests = {}, perPoint = perPoint, perUse = perUse, minGain = minGain,
        maxLevel = maxLevel }
    for _, s in ipairs(steps) do
        taken[Key(s)] = true
        if s.level <= level then takenNow[Key(s)] = true end
    end
    -- (what a group's slots hold: as worn, and once the steps up to `level` are made)
    local byKey, wornOf, nowOf = {}, {}, {}
    for _, g in ipairs(groups) do
        byKey[g.key] = g
        local worn, now = 0, {}
        for i, w in ipairs(g.worn) do
            worn = worn + (w.score or 0)
            now[i] = w.score or 0
        end
        for _, s in ipairs(steps) do
            if s.group == g.key and s.level <= level then now[s.slot] = s.score end
        end
        wornOf[g.key], nowOf[g.key] = worn, 0
        for _, score in ipairs(now) do nowOf[g.key] = nowOf[g.key] + score end
    end
    local out = {}
    for _, g in ipairs(groups) do
        -- (a hand: the other hand's score counts, as in Build)
        local otherWorn = g.pair and byKey[g.pair] and wornOf[g.pair] or 0
        local otherNow = g.pair and byKey[g.pair] and nowOf[g.pair] or 0
        local slots, worn = {}, nil
        for i, w in ipairs(g.worn) do
            slots[i] = { id = w.id, score = w.score or 0 }
            if not worn or slots[i].score < slots[worn].score then worn = i end
            if w.id then
                taken[w.id], takenNow[w.id] = true, true
                for _, suffix in ipairs(w.suffixes or {}) do
                    taken[w.id .. ":" .. suffix], takenNow[w.id .. ":" .. suffix] = true, true
                end
            end
        end
        for _, s in ipairs(steps) do
            if s.group == g.key and s.level <= level then slots[s.slot] = { id = s.id, score = s.score } end
        end
        local worst = 1
        for i = 2, #slots do
            if slots[i].score < slots[worst].score then worst = i end
        end
        local w, wornSlot = slots[worst], worn
        worn = g.worn[worn]
        local wornScore = worn.score or 0
        local base = wornScore + otherWorn
        local need = math.max(wornScore + base * g.tolerance, wornScore + minGain, w.score)
        -- (a two-hander takes both hands: it beats both, worn and as the route has them)
        local needTwo = math.max(base * (1 + g.tolerance), base + minGain, w.score + otherNow)
        local found, seen = {}, {}
        -- (the levels rule, as Build has it: g's candidates best first)
        local best = {}
        for i, c in ipairs(g.candidates) do best[i] = c end
        table.sort(best, function(a, b) return a.score > b.score end)
        for _, list in ipairs({ g.dear or {}, g.candidates }) do
            for _, c in ipairs(list) do
                local key = Key(c)
                if c.score > (c.twoHand and needTwo or need) and not taken[key] and not seen[key]
                    and not (c.lastLevel and level > c.lastLevel) then
                    local gain, cheapest = c.score - wornScore - (c.twoHand and otherWorn or 0), nil
                    -- (the level the cap per level worn judges by, as Build has it:
                    -- `c` into the worst slot of what the route holds now; worked out once)
                    local gone, known = nil, false
                    local function WornFor()
                        if not known then
                            gone, known = GoneAt(g, slots, worst, c, c.twoHand and 0 or otherWorn, level, maxLevel,
                                minGain, perPoint, takenNow, nil, perUse), true
                        end
                        return (gone or maxLevel) - level
                    end
                    -- (byUse: the cheapest is left out by the cap per level worn alone)
                    local byUse = false
                    for _, s in ipairs(c.sources) do
                        if s.price and s.level <= level and (not cheapest or s.price < cheapest.price) then
                            if s.dear or Dear(s, gain, perPoint) then
                                cheapest, byUse = s, false
                            elseif perUse > 0 and ShortLived(s, WornFor(), perUse) then
                                cheapest, byUse = s, true
                            end
                        end
                    end
                    -- (one the levels rule would skip even with no cap isn't left out by
                    -- price; it has a price, so an empty slot skips it too)
                    local lasts = cheapest and math.max(minLast or 0, cheapest.minLast or 0) or 0
                    if lasts > 0 and Waits(best, c, level, wornScore, c.twoHand and otherWorn or 0, otherWorn,
                        g.tolerance, lasts, wait) then
                        cheapest = nil
                    end
                    if cheapest then
                        seen[key] = true
                        local untilLevel = gone
                        if not byUse then
                            untilLevel = ReplacedAt(g, c.score, c.twoHand and 0 or otherWorn, c.lastLevel, level,
                                maxLevel, minGain, perPoint, takenNow, nil, perUse)
                        end
                        found[#found + 1] = { level = level, group = g.key, slot = wornSlot, id = c.id, suffix = c.suffix,
                            score = c.score, source = cheapest, prevId = worn.id, prevScore = wornScore, missed = true,
                            gain = gain, base = base, perPoint = cheapest.price / gain,
                            untilLevel = untilLevel }
                    end
                end
            end
        end
        table.sort(found, function(a, b)
            if a.perPoint ~= b.perPoint then return a.perPoint < b.perPoint end
            return tostring(Key(a)) < tostring(Key(b))
        end)
        for i = 1, math.min(#found, MISSED_PER_GROUP) do out[#out + 1] = found[i] end
    end
    table.sort(out, function(a, b)
        if a.perPoint ~= b.perPoint then return a.perPoint < b.perPoint end
        return tostring(Key(a)) < tostring(Key(b))
    end)
    return out
end
