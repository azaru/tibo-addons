local _, ns = ...

-- The route itself: pure logic, no game API (tested outside the game).
--
-- For each slot group the plan holds what you wear until the best item you
-- can get beats it by more than the group's tolerance (and by at least
-- `minGain` points), and then takes that best item, unless a rule on how long
-- an item lasts passes it over: with `minLast`, one that lasts fewer levels
-- (an empty slot takes what there is, unless it costs money: bought, or
-- crafted from priced materials); with `perUse`, a source that costs more
-- than that for each level the item lasts. With `perPoint`, a source that
-- costs more than that for each score point it adds over what it would
-- replace is passed over too. An item lasts until the plan itself replaces
-- it, by these same rules (Outlook), not until something better merely
-- exists: what the plan would never take, too dear or itself too short-lived,
-- shortens nothing, so a looser cap doesn't take out an item a stricter one
-- let in because of something neither buys. One nothing replaces lasts until
-- `maxLevel` (at `maxLevel` itself, no level: nothing priced passes
-- `perUse`). The two hands (groups that name each other as `pair`) are
-- judged together, level by level: a hand's tolerance is of both hands'
-- score, as Forever Leveling BiS's tooltip shares a weapon's gain, and a
-- two-hander has to beat both.
-- License: GPL-3.0-or-later.

local Route = {}
ns.Route = Route

-- How many levels ahead the window's "Next 5" looks (View.InRange), and MissedAhead with it.
Route.SOON = 5

-- Called often while a route is worked out: Core.lua's spreads it over frames.
function Route.Breathe() end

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

-- What tells a candidate from the others: its item, and its random suffix if
-- it has one (a candidate's is kept in it: Prepare).
local function Key(c)
    return c.key or c.suffix and (c.id .. ":" .. c.suffix) or c.id
end

-- The score that replaces an item of score `score` (`other`: the other hand's, for a hand).
local function Need(score, other, g, ctx)
    return math.max(score + (score + other) * g.tolerance, score + ctx.minGain)
end

-- The levels an item from `source` has to last to go into slot `w` (nil: a
-- slot with something in it): a source can ask for more (what is bought should
-- last longer); an empty slot takes what there is, but doesn't pay for it: a
-- craft's price, its materials', is paid as a purchase is. 0: any.
local function MinLast(source, w, ctx)
    if source.owned or not (not w or w.id or source.price) then return 0 end
    return math.max(ctx.minLast, source.minLast or 0)
end

-- Group state `st`'s candidates that can be had by level `l`, best first
-- (each one's first source is its earliest); worked out once a level, each
-- from the next one's, which has them all.
local function OpenAt(st, l, maxLevel)
    local list = st.open[l]
    if not list then
        list = {}
        for _, c in ipairs(l < maxLevel and OpenAt(st, l + 1, maxLevel) or st.cands) do
            if c.sources[1] and c.sources[1].level <= l then list[#list + 1] = c end
        end
        st.open[l] = list
    end
    return list
end

-- What the route takes of group state `st` at each level to come, whatever it
-- holds then: { st, other (the other hand's score), ctx, [level] = { { c
-- (candidate), price (its cheapest source's that passes, 0: free) }, ... },
-- best first }. A level's list is made when first asked for, from the later
-- ones': an item passes when it lasts long enough (minLast) and is cheap
-- enough for how long (perUse), and how long is asked of the levels after it.
-- Only the best of each, where nothing asks for the next one. perPoint
-- depends on what is replaced: asked then (Gone).
local Gone

local function Passing(look, l)
    local list = look[l]
    if list then return list end
    Route.Breathe()
    local st, ctx = look.st, look.ctx
    local onlyBest = #st.slots == 1 and ctx.perPoint == 0 and not st.g.pair
    list = {}
    for _, c in ipairs(OpenAt(st, l, ctx.maxLevel)) do
        -- (nothing to come replaces anything with one no better than the slots hold)
        if c.score <= look.least then break end
        if not ctx.taken[Key(c)] and not (c.lastLevel and l > c.lastLevel) then
            local gone, asked, price = nil, false, nil
            for _, s in ipairs(c.sources) do
                if s.level > l then break end
                local minLast, capped = MinLast(s, nil, ctx), ctx.perUse > 0 and s.price ~= nil
                if not Spent(s, c.id, ctx.usedQuests) and not (price and price <= (s.price or 0))
                    and not (capped and s.price > ctx.perUse * (ctx.maxLevel - l)) then
                    if not asked and (capped or minLast > 0) then
                        asked, gone = true, Gone(look, st.slots, look.slot, c, c.twoHand and 0 or look.other, l)
                    end
                    if not (capped and s.price > ctx.perUse * ((gone or ctx.maxLevel) - l))
                        and not (gone and gone - l < minLast) then
                        price = s.price or 0
                    end
                end
            end
            if price then
                list[#list + 1] = { c = c, price = price }
                if onlyBest then break end
            end
        end
    end
    look[l] = list
    return list
end

-- The level after `l` (up to ctx.maxLevel) when the route replaces candidate
-- `pick`, put into slot `slot` of `slots` ({ score }, as they hold now), and
-- the candidate that does; nil when it doesn't by then. What passes at each
-- level goes into the worst slot it beats, so with several slots a better one
-- may replace another slot. `other`: the other hand's score, for a hand.
function Gone(look, slots, slot, pick, other, l)
    Route.Breathe()
    local g, ctx, held, used = look.st.g, look.ctx, {}, { [pick] = true }
    for i, s in ipairs(slots) do held[i] = s.score or 0 end
    held[slot] = pick.score
    for at = l + 1, ctx.maxLevel do
        local list = Passing(look, at)
        while list[1] do
            local worst = 1
            for i = 2, #held do
                if held[i] < held[worst] then worst = i end
            end
            local need, found = Need(held[worst], other, g, ctx), nil
            for _, e in ipairs(list) do
                if e.c.score <= need then break end
                -- (a two-hander has to beat both hands)
                if not used[e.c] and e.c.score - (e.c.twoHand and other or 0) > need and not (ctx.perPoint > 0
                    and e.price > ctx.perPoint * (e.c.score - held[worst] - (e.c.twoHand and other or 0))) then
                    found = e.c
                    break
                end
            end
            if not found then break end
            if worst == slot then return at, found end
            held[worst], used[found] = found.score, true
        end
    end
end

-- Group state `st`'s outlook, made again when what the route took since
-- changes it (ctx.version) or the other hand's score did. `slot`: the slot to fill.
local function Outlook(st, slot, other, ctx)
    local look = st.look
    if not (look and look.version == ctx.version and look.other == other and look.slot == slot) then
        look = { st = st, slot = slot, other = other, ctx = ctx, version = ctx.version, least = math.huge }
        for _, s in ipairs(st.slots) do look.least = math.min(look.least, s.score or 0) end
        st.look = look
    end
    return look
end

-- The first way to get candidate `c` at level `l` for `gain` points: its
-- sources are sorted by level; a quest gives one reward, so a quest already
-- planned for another item is skipped, and so is a source too dear.
local function Open(c, l, ctx, gain)
    for _, s in ipairs(c.sources) do
        if s.level > l then return nil end
        if not Spent(s, c.id, ctx.usedQuests) and not Dear(s, gain, ctx.perPoint) then return s end
    end
end

-- The same, at a source that also passes the rules on how long `c` lasts in
-- slot `slot` of group state `st`; `other`: the other hand's score then,
-- `now`: as it is. Without one, nil and, when `minLast` alone is why, what it
-- leaves out: { source, level (when a better one comes), better }.
local function SourceAt(c, l, ctx, gain, st, slot, other, now)
    local gone, better, asked, short = nil, nil, false, nil
    for _, s in ipairs(c.sources) do
        if s.level > l then break end
        if not Spent(s, c.id, ctx.usedQuests) and not Dear(s, gain, ctx.perPoint) then
            local minLast, capped = MinLast(s, st.slots[slot], ctx), ctx.perUse > 0 and s.price ~= nil
            if not (capped or minLast > 0) then return s end
            if not asked then
                asked, gone, better = true, Gone(Outlook(st, slot, now, ctx), st.slots, slot, c, other, l)
            end
            if not (capped and s.price > ctx.perUse * ((gone or ctx.maxLevel) - l)) then
                if not (gone and gone - l < minLast) then return s end
                short = short or { source = s, level = gone, better = better }
            end
        end
    end
    return nil, short
end

-- groups: { { key = "HEAD", tolerance = 0.15 (holds an item while the best
--   obtainable is within 15% of it), worn = { { id = 1, score = 3.2 }, ... }
--   (one per slot of the group; id nil for an empty slot; effect: the enchant
--   ID on it, for Set; suffixes: the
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
-- Returns the steps in level order: { level, group, slot, id, suffix, score, twoHand, source,
--   prevId, prevScore, untilLevel (nil: to the end), gain (the score it adds:
--   for a two-hander, over both hands), base (what that gain is a share of:
--   what it replaces, both hands' score for a hand) }.
-- And second, what the levels rule (`minLast`) skips at `level`: per group,
--   the item the route would have taken then had no better one come within
--   those levels, shaped as a step (no untilLevel) with `skipped = true`,
--   `betterId`, `betterSuffix` (the best better one the route takes within
--   those levels: Waits) and `betterLevel` (when it comes). An empty slot only skips what
--   costs money, and what a price cap leaves out is never the pick: neither is listed.
-- `minGain`: swaps worth fewer score points than this are ignored.
-- `minLast`: an item that a better one the route takes would replace within this many levels is skipped (0: none is).
-- `usedQuests` (optional): the quests planned so far, quest ID -> item ID,
--   kept between calls: a second route (another spec's) can take the same
--   item from a quest, but not another of its rewards.
-- `perPoint` (optional): the most a source's price may be for each score
--   point the item adds (copper; 0 or nil: no cap).
-- `perUse` (optional): the most a source's price may be for each level the
--   item would be worn there (copper; 0 or nil: no cap): until the route
--   replaces it (Gone), or until `maxLevel` when it doesn't.

-- A group made ready for Build: its slots as worn (worn items taken), its
-- candidates best first, each one's sources sorted.
local function Prepare(g, level, taken)
    local st = { g = g, slots = {}, last = {}, cands = {}, open = {} }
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
        c.key = Key(c)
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
    for _, c in ipairs(OpenAt(st, l, ctx.maxLevel)) do
        local key = Key(c)
        if key ~= but and not ctx.taken[key] and not (c.lastLevel and l > c.lastLevel)
            and Open(c, l, ctx, c.score) then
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
        Route.Breathe()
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
        local pick, source, extra, short
        -- (a worn two-hander: the most the other hand could add, for when to stop looking)
        local most = w.twoHand and partner and Best(partner, l, ctx) or 0
        for _, c in ipairs(OpenAt(st, l, ctx.maxLevel)) do
            if c.score + most <= math.min(need, needTwo) or pick and c.score < pick.score then break end
            local key = Key(c)
            if not ctx.taken[key] and not (c.lastLevel and l > c.lastLevel) then
                -- (a one-hander for a worn two-hander: with what the other hand could then take)
                extra = w.twoHand and partner and Best(partner, l, ctx, key) or 0
                local lost = c.twoHand and other or 0
                if c.score + extra > (c.twoHand and needTwo or need) then
                    local from, tooShort = SourceAt(c, l, ctx, c.score + extra - w.score - lost, st, worst,
                        c.twoHand and 0 or other + extra, other)
                    -- (of equal scores, the cheapest)
                    if from and (not pick or (from.price or 0) < (source.price or 0)) then pick, source = c, from end
                    if tooShort and not short then
                        short = tooShort
                        short.c, short.lost = c, lost
                    end
                end
            end
        end
        -- (at the character's level: what the route skips now, for the window; once,
        -- as one slot filled with something less asks again)
        if short and l == ctx.level and not ctx.told[Key(short.c)] and not (pick and pick.score >= short.c.score) then
            local c = short.c
            ctx.told[Key(c)] = true
            ctx.skipped[#ctx.skipped + 1] = { level = l, group = g.key, slot = worst, id = c.id,
                suffix = c.suffix, score = c.score, source = short.source, prevId = w.id, prevScore = w.score,
                gain = c.score - w.score - short.lost, base = base, skipped = true, betterLevel = short.level,
                betterId = short.better.id, betterSuffix = short.better.suffix }
        end
        if not pick then break end
        local lost = pick.twoHand and other or 0
        -- (in a group of one slot, an item taken changes nothing of what is better
        -- than it, but for the quest it takes and the hand a two-hander empties)
        if #slots > 1 or source.quest or pick.twoHand then ctx.version = ctx.version + 1 end
        ctx.taken[Key(pick)] = true
        if source.quest then ctx.usedQuests[source.quest] = pick.id end
        if last[worst] then last[worst].untilLevel = l end
        local step = { level = l, group = g.key, slot = worst, id = pick.id, suffix = pick.suffix, score = pick.score,
            twoHand = pick.twoHand, source = source, prevId = w.id, prevScore = w.score, gain = pick.score - w.score - lost, base = base }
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
        minGain = minGain, minLast = minLast, maxLevel = maxLevel, level = level, skipped = {}, told = {}, version = 0 }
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

-- An item Final is to take: more than any score.
local WANTED = 1e6

-- Slot group `g` (`worn`: as Final has it) made to take item `want` ({ id, share }):
-- its worn slots and its candidates, that item's scored WANTED more. A source
-- over the cap per point still doesn't count: `share` is what the item brings
-- besides its own score (its part of its set's bonuses).
local function Prefer(g, worn, want, perPoint)
    local slots, cands, least = {}, {}, math.huge
    for i, w in ipairs(g.worn) do least = math.min(least, w.score or 0) end
    for i, w in ipairs(worn) do
        slots[i] = w.id == want.id and { id = w.id, suffixes = w.suffixes, twoHand = w.twoHand, score = (w.score or 0) + WANTED } or w
    end
    for i, c in ipairs(g.candidates) do
        cands[i] = c
        if c.id == want.id and not c.suffix then
            local sources = {}
            for _, s in ipairs(c.sources) do
                if not Dear(s, c.score - least + want.share, perPoint) then sources[#sources + 1] = s end
            end
            cands[i] = { id = c.id, score = c.score + WANTED, twoHand = c.twoHand, lastLevel = c.lastLevel, sources = sources }
        end
    end
    return slots, cands
end

-- Set's pieces for one choice of the items it is to have whatever they score
-- (`wanted`: group key -> { id, share }), the sets' bonuses not counted.
local function Final(groups, now, level, usedQuests, perPoint, wanted)
    local plain, cands, kept = {}, {}, {} -- (kept: group -> the slot of its fixed piece)
    for i, g in ipairs(groups) do
        local worn, candidates = g.worn, g.candidates
        if g.fixed then
            local at
            for k, w in ipairs(g.worn) do
                if w.id == g.fixed.id then at = k break end
                local least = at and g.worn[at]
                if not at or (w.score or 0) < (least.score or 0)
                    or (w.score or 0) == (least.score or 0) and least.id and not w.id then at = k end
            end
            -- (nothing beats it there, so Build leaves its slot alone)
            worn = {}
            for k, w in ipairs(g.worn) do worn[k] = k == at and { id = g.fixed.id, score = math.huge } or w end
            kept[g.key] = at
        end
        if wanted[g.key] then worn, candidates = Prefer(g, worn, wanted[g.key], perPoint or 0) end
        plain[i] = { key = g.key, worn = worn, pair = g.pair, tolerance = 0, candidates = candidates }
        for _, c in ipairs(candidates) do cands[g.key .. ":" .. Key(c)] = c end
    end
    -- (at that level alone: what one taken there replaces again is no piece of the set)
    local taken, twoHand = {}, {} -- "<group>:<slot>" -> its step; group -> true: a two-hander went in
    for _, s in ipairs((Route.Build(plain, level, level, 0, 0, usedQuests, perPoint, 0))) do
        if not s.untilLevel then
            if s.score >= WANTED then s.score, s.gain = s.score - WANTED, s.gain - WANTED end
            taken[s.group .. ":" .. s.slot] = s
            twoHand[s.group] = cands[s.group .. ":" .. Key(s)].twoHand
        end
    end
    local out = {}
    for _, g in ipairs(groups) do
        for i, w in ipairs(g.worn) do
            local s = taken[g.key .. ":" .. i]
            if kept[g.key] == i and w.id ~= g.fixed.id then
                s = { level = math.max(g.fixed.source.level, now), group = g.key, slot = i, id = g.fixed.id, score = 0,
                    source = g.fixed.source, prevId = w.id, prevScore = w.score or 0, gain = 0, base = 0 }
            elseif s then
                -- (Build takes the cheapest source at `level`: of those as cheap, the one that opens first)
                for _, source in ipairs(cands[g.key .. ":" .. Key(s)].sources) do
                    if source.level < s.source.level and (source.price or 0) == (s.source.price or 0)
                        and not Spent(source, s.id, usedQuests) then
                        s.source = source
                    end
                end
                if s.source.quest then usedQuests[s.source.quest] = s.id end
                if s.prevId ~= w.id then
                    s.prevId, s.prevScore, s.gain, s.base = w.id, w.score or 0, s.score - (w.score or 0), w.score or 0
                end
                s.level = math.max(s.source.level, now)
            elseif w.id and not (g.pair and twoHand[g.pair]) then
                s = { level = now, group = g.key, slot = i, id = w.id, suffix = w.suffixes and w.suffixes[1],
                    score = w.score or 0, prevId = w.id, prevScore = w.score or 0, gain = 0, base = w.score or 0,
                    source = { type = "owned", where = "worn", owned = true, level = now, effect = w.effect } }
            end
            if s then
                s.final, s.fixed = true, kept[g.key] == i or nil
                out[#out + 1] = s
            end
        end
    end
    for i, s in ipairs(out) do s.order = i end
    table.sort(out, function(a, b)
        if a.level ~= b.level then return a.level < b.level end
        return a.order < b.order
    end)
    return out
end

-- How many pieces of item set `set` (Set's) `steps` have, and what its bonuses for them are worth.
local function Together(set, steps)
    local pieces, score, seen = 0, 0, {}
    for _, s in ipairs(steps) do
        if set.items[s.id] and not seen[s.id] then pieces, seen[s.id] = pieces + 1, true end
    end
    for _, bonus in ipairs(set.bonuses) do
        if pieces >= bonus.pieces then score = score + bonus.score end
    end
    return pieces, score
end

-- The pieces of item set `set` that can be had by `level`, the best of each
-- group (one a group: two rings of one set aren't asked for together), those
-- `steps` lacks the least by first: { { group, id, score, lack, has }, ... }.
local function Pieces(set, groups, steps, level)
    local out, held, least = {}, {}, {}
    for _, s in ipairs(steps) do
        held[s.id], least[s.group] = true, math.min(least[s.group] or math.huge, s.score)
    end
    for i, g in ipairs(groups) do
        local best
        local function Take(id, score)
            if set.items[id] and (not best or score > best.score) then best = { group = g.key, order = i, id = id, score = score } end
        end
        for _, w in ipairs(g.worn) do Take(w.id or 0, w.score or 0) end
        for _, c in ipairs(g.candidates) do
            for _, s in ipairs(not c.suffix and c.sources or {}) do
                if s.level <= level then Take(c.id, c.score) break end
            end
        end
        if best then
            best.has = held[best.id] or false
            best.lack = best.has and -math.huge or (least[g.key] or 0) - best.score
            out[#out + 1] = best
        end
    end
    table.sort(out, function(a, b)
        if a.lack ~= b.lack then return a.lack < b.lack end
        return a.order < b.order
    end)
    return out
end

-- The final set at `level`, instead of a route up to it: in each slot the best
-- item of `groups` (Build's; their tolerance doesn't count) that can be had by
-- then, or what is worn there while nothing beats it. `groups.sets` (optional):
-- what wearing several pieces of an item set adds, { { id, items = { [item ID] =
-- true }, bonuses = { { pieces, score }, ... } }, ... }: a piece that scores less
-- goes in when its set's bonuses make up for it (one set and bonus at a time,
-- while the total grows, so not every mix of two sets is tried). `now`: the character's
-- level; `usedQuests` and `perPoint` as Build's. Returns its pieces shaped as
-- steps, in level order, each with `final = true`; `level` is the one its
-- source opens at, `now` at the least; `prevId`,
-- `prevScore`, `gain` and `base` are against what is worn. A piece worn already
-- has the source { type = "owned", where = "worn", owned = true, level,
-- effect (the enchant ID on it) } and gains 0.
-- A group's `fixed` (optional: { id, source }) is a piece the set has whatever
-- it scores: in the slot it is worn in, else in place of the piece worn there
-- that scores least (an empty slot first). Its step has `fixed = true` and,
-- unless it is worn, scores and gains 0. A piece whose set gives a bonus has
-- `set = { id, pieces (how many are in), score (all of them together) }`; its
-- own score and gain don't count it.
function Route.Set(groups, now, level, usedQuests, perPoint)
    usedQuests = usedQuests or {}
    local function Try(wanted)
        Route.Breathe()
        local quests = {}
        for quest, id in pairs(usedQuests) do quests[quest] = id end
        local try = { steps = Final(groups, now, level, quests, perPoint, wanted), quests = quests, wanted = wanted, worth = 0 }
        for _, s in ipairs(try.steps) do try.worth = try.worth + s.score end
        for _, set in ipairs(groups.sets or {}) do try.worth = try.worth + select(2, Together(set, try.steps)) end
        return try
    end
    local best = Try({})
    local better
    repeat
        better = nil
        for _, set in ipairs(groups.sets or {}) do
            local pieces = Pieces(set, groups, best.steps, level)
            for _, bonus in ipairs(set.bonuses) do
                local last = pieces[bonus.pieces]
                if last and not last.has then
                    local wanted = {}
                    for key, want in pairs(best.wanted) do wanted[key] = want end
                    for i = 1, bonus.pieces do
                        wanted[pieces[i].group] = { id = pieces[i].id, share = bonus.score / bonus.pieces }
                    end
                    local try = Try(wanted)
                    if try.worth > (better or best).worth + 1e-6 then better = try end
                end
            end
        end
        best = better or best
    until not better
    for quest, id in pairs(best.quests) do usedQuests[quest] = id end
    for _, set in ipairs(groups.sets or {}) do
        local pieces, score = Together(set, best.steps)
        for _, s in ipairs(score > 0 and best.steps or {}) do
            if set.items[s.id] then s.set = { id = set.id, pieces = pieces, score = score } end
        end
    end
    return best.steps
end

-- What each of `groups` holds once those of `steps` up to `level` are made:
-- group key -> its slots, each { id, suffixes, score, twoHand }.
local function HeldAt(groups, steps, level)
    local held, pair = {}, {}
    for _, g in ipairs(groups) do
        local slots = {}
        for i, w in ipairs(g.worn) do
            slots[i] = { id = w.id, suffixes = w.suffixes, score = w.score or 0, twoHand = w.twoHand }
        end
        held[g.key], pair[g.key] = slots, g.pair
    end
    for _, s in ipairs(steps) do
        if s.level <= level and held[s.group] then
            held[s.group][s.slot] = { id = s.id, suffixes = s.suffix and { s.suffix }, score = s.score, twoHand = s.twoHand }
            -- (a two-hander empties the other hand)
            local other = s.twoHand and held[pair[s.group]] or {}
            for i in ipairs(other) do other[i] = { score = 0 } end
        end
    end
    return held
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
-- route has the group hold (Gone; none: until `maxLevel`); and that would
-- last there the levels `minLast` asks (optional: Build's, or the source's
-- own if higher). Up to MISSED_PER_GROUP per group, the cheapest per point
-- first; none for a hand while the route has a two-hander in the other, as
-- Build takes none. (An item a cap takes out of the route is always among them:
-- what the route takes instead is worse, and may be close enough that the
-- item wouldn't beat it by the tolerance.)
-- Returns them shaped as steps, cheapest per point first, each replacing what
-- is worn (the group's worst slot), as the route's own steps at that level
-- do and as the BiS addon's tooltip compares: `prevId`, `prevScore` and
-- `perPoint` are against it. Each with
-- `missed = true` and `untilLevel`: the first level up to `maxLevel` the
-- route would replace it (Gone; nil: it wouldn't).
-- `from` (optional): only the sources that open at that level or later (MissedAhead's).
local MISSED_PER_GROUP = 3

function Route.Missed(groups, steps, level, maxLevel, minGain, perPoint, minLast, perUse, from)
    perUse, from = perUse or 0, from or 0
    local taken, takenNow = {}, {}
    local ctx = { version = 0, taken = takenNow, usedQuests = {}, perPoint = perPoint, perUse = perUse, minGain = minGain,
        minLast = minLast or 0, maxLevel = maxLevel }
    for _, s in ipairs(steps) do
        taken[Key(s)] = true
        if s.level <= level then takenNow[Key(s)] = true end
    end
    -- (what a group's slots hold together: as worn, and once the steps up to `level` are made)
    local held, wornOf, nowOf, twoHanded = HeldAt(groups, steps, level), {}, {}, {}
    for _, g in ipairs(groups) do
        wornOf[g.key], nowOf[g.key] = 0, 0
        for i, slot in ipairs(held[g.key]) do
            wornOf[g.key] = wornOf[g.key] + (g.worn[i].score or 0)
            nowOf[g.key] = nowOf[g.key] + slot.score
            twoHanded[g.key] = twoHanded[g.key] or slot.twoHand
        end
    end
    local out = {}
    for _, g in ipairs(groups) do
        Route.Breathe()
        -- (a hand: the other hand's score counts, as in Build)
        local otherWorn, otherNow = g.pair and wornOf[g.pair] or 0, g.pair and nowOf[g.pair] or 0
        local slots, worn = held[g.key], nil
        for i, w in ipairs(g.worn) do
            if not worn or (w.score or 0) < (g.worn[worn].score or 0) then worn = i end
            if w.id then
                taken[w.id], takenNow[w.id] = true, true
                for _, suffix in ipairs(w.suffixes or {}) do
                    taken[w.id .. ":" .. suffix], takenNow[w.id .. ":" .. suffix] = true, true
                end
            end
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
        -- (how long one would last, as Build has it: what the route holds now, g's candidates best first)
        local best = {}
        for i, c in ipairs(g.candidates) do best[i] = c end
        table.sort(best, function(a, b) return a.score > b.score end)
        local st = { g = g, slots = slots, cands = best, open = {} }
        for _, list in ipairs(g.pair and twoHanded[g.pair] and {} or { g.dear or {}, g.candidates }) do
            for _, c in ipairs(list) do
                local key = Key(c)
                if c.score > (c.twoHand and needTwo or need) and not taken[key] and not seen[key]
                    and not (c.lastLevel and level > c.lastLevel) then
                    local gain, cheapest = c.score - wornScore - (c.twoHand and otherWorn or 0), nil
                    -- (`c` into the worst slot of what the route holds now; worked out once)
                    local gone, known = nil, false
                    local function WornFor()
                        if not known then
                            gone, known = Gone(Outlook(st, worst, otherNow, ctx), slots, worst, c,
                                c.twoHand and 0 or otherNow, level), true
                        end
                        return (gone or maxLevel) - level
                    end
                    for _, s in ipairs(c.sources) do
                        if s.price and s.level <= level and s.level >= from and (not cheapest or s.price < cheapest.price)
                            and (s.dear or Dear(s, gain, perPoint) or perUse > 0 and s.price > perUse * WornFor()) then
                            cheapest = s
                        end
                    end
                    -- (one too short-lived even with no cap isn't left out by price)
                    if cheapest and WornFor() < MinLast(cheapest, nil, ctx) and gone then cheapest = nil end
                    if cheapest then
                        seen[key] = true
                        found[#found + 1] = { level = level, group = g.key, slot = wornSlot, id = c.id, suffix = c.suffix,
                            score = c.score, source = cheapest, prevId = worn.id, prevScore = wornScore, missed = true,
                            gain = gain, base = base, perPoint = cheapest.price / gain,
                            untilLevel = gone }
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

-- What the price caps leave out of what opens in the Route.SOON levels after
-- `level`: Missed's answer at each of them for the sources that open there
-- (an item that opened before was judged then), as one list in level order.
-- Each is against what the route has the slot hold by then, as its own steps
-- of that level are. The arguments are Missed's.
function Route.MissedAhead(groups, steps, level, maxLevel, minGain, perPoint, minLast, perUse)
    local opens = {} -- level -> true
    for _, g in ipairs(groups) do
        for _, list in ipairs({ g.dear or {}, g.candidates }) do
            for _, c in ipairs(list) do
                for _, s in ipairs(c.sources) do
                    if s.price then opens[s.level] = true end
                end
            end
        end
        Route.Breathe()
    end
    local out = {}
    for l = level + 1, math.min(level + Route.SOON, maxLevel) do
        if opens[l] then
            -- (the groups as the route has them when level `l` comes)
            local held, at = {}, HeldAt(groups, steps, l - 1)
            for i, g in ipairs(groups) do
                held[i] = { key = g.key, pair = g.pair, tolerance = g.tolerance, worn = at[g.key],
                    candidates = g.candidates, dear = g.dear }
            end
            for _, m in ipairs(Route.Missed(held, steps, l, maxLevel, minGain, perPoint, minLast, perUse, l)) do
                out[#out + 1] = m
            end
        end
    end
    return out
end

---------------------------------------------------------------- the auction house's offers

-- What an offer's worth is divided by besides its price, in copper times the
-- character's level squared (40 silver at 10, 14 gold 40 at 60): a price that
-- small for the level hardly counts, so that a few points for coppers don't
-- come before a real upgrade that is still cheap. A guess, not a measure.
local BASE_PRICE = 40

-- What group state `st` holds with the gear owned put on: the best `twoHand`
-- (true or nil) item among what is worn and what is owned and can be worn at
-- `level`, as a slot.
local function BestHeld(st, twoHand, level)
    local best = { score = 0 }
    for _, s in ipairs(st.slots) do
        if not s.twoHand == not twoHand and s.score > best.score then best = s end
    end
    for _, c in ipairs(st.cands) do
        local s = c.sources[1]
        if s and s.owned and s.level <= level and not c.twoHand == not twoHand and c.score > best.score then
            best = { id = c.id, suffix = c.suffix, score = c.score, twoHand = c.twoHand }
        end
    end
    return best
end

-- What the auction house has at `level` that beats what the character wears
-- and owns (the owned gear counts as worn), whatever its price and whether
-- the route takes it. `groups`: Route.Build's, each group also with `offers`:
-- { { id, suffix, score, twoHand, price, age }, ... }, all wearable now. The
-- other arguments are the route's rules (Route.Build), for how long each
-- would last. Of the hands, a two-hander is against both, and a one-hander
-- or off-hand item against both too, with the best owned in the other hand:
-- no pair to buy is proposed.
-- Returns group key -> list of offers, shaped as steps: { level, group,
-- slot, id, suffix, score, twoHand, source = { type = "auction", price,
-- age }, prevId, prevScore, gain, base, value, untilLevel (when the route
-- would replace it; nil: not by `maxLevel`) }. value: the gain over the price
-- and BASE_PRICE's, for sorting only. A group without any has no entry.
function Route.Offers(groups, level, maxLevel, minGain, minLast, perPoint, perUse)
    local ctx = { version = 0, taken = {}, usedQuests = {}, perPoint = perPoint or 0, perUse = perUse or 0,
        minGain = minGain, minLast = minLast, maxLevel = maxLevel, level = level }
    local states, out = {}, {}
    for _, g in ipairs(groups) do states[g.key] = Prepare(g, level, ctx.taken) end
    for _, g in ipairs(groups) do
        local st = states[g.key]
        local partner = g.pair and states[g.pair]
        if not (partner or g.key == "MAINHAND" or g.key == "OFFHAND") then
            -- (best first: each goes into the worst slot it beats)
            for _, c in ipairs(st.cands) do
                local worst = 1
                for i = 2, #st.slots do
                    if st.slots[i].score < st.slots[worst].score then worst = i end
                end
                local s = c.sources[1]
                if s and s.owned and s.level <= level and c.score > st.slots[worst].score then
                    st.slots[worst] = { id = c.id, suffix = c.suffix, score = c.score }
                end
            end
        elseif not st.one then
            local main, off = st, partner
            if g.key == "OFFHAND" then main, off = partner, st end
            local one = main and BestHeld(main, nil, level) or { score = 0 }
            local two = main and BestHeld(main, true, level) or { score = 0 }
            local other = off and BestHeld(off, nil, level) or { score = 0 }
            local both = math.max(two.score, one.score + other.score)
            local twoHand = two.score > one.score + other.score
            -- (rest: what the other hand would hold beside a one-hander)
            if main then main.one, main.rest, main.both, main.slots = true, other.score, both, { twoHand and two or one } end
            if off then off.one, off.rest, off.both, off.slots = true, one.score, both, { twoHand and { id = two.id, score = 0 } or other } end
        end
    end
    for _, g in ipairs(groups) do
        for _, s in ipairs(states[g.key].slots) do
            if s.id then ctx.taken[Key(s)] = true end
        end
    end
    for _, g in ipairs(groups) do
        local st, list = states[g.key], {}
        local worst = 1
        for i = 2, #st.slots do
            if st.slots[i].score < st.slots[worst].score then worst = i end
        end
        local held = st.slots[worst]
        for _, c in ipairs(g.offers or {}) do
            Route.Breathe()
            local base = st.both or held.score
            local rest = not c.twoHand and st.rest or 0
            local gain = c.score + rest - base
            if gain > 0 and gain >= minGain then
                list[#list + 1] = { level = level, group = g.key, slot = worst, id = c.id, suffix = c.suffix,
                    score = c.score, twoHand = c.twoHand, source = { type = "auction", price = c.price, age = c.age },
                    prevId = held.id, prevScore = held.score, gain = gain, base = base,
                    value = gain / (c.price + BASE_PRICE * level * level),
                    untilLevel = Gone(Outlook(st, worst, rest, ctx), st.slots, worst, c, rest, level) }
            end
        end
        if list[1] then out[g.key] = list end
    end
    return out
end

-- Whether offers `main` and `off` (Route.Offers', of the two hands) add up
-- when both are bought: not beside a two-hander, bought or in hand (each is
-- against it then, alone), nor for one item in both.
local function Together(main, off)
    return not main.twoHand and not (off.prevId and off.prevScore == 0) and main.id ~= off.id
end

-- Those of `options` ({ { price, gain, [slot group] = offer }, ... }) that no
-- cheaper one matches, cheapest first.
local function Frontier(options)
    table.sort(options, function(a, b)
        if a.price ~= b.price then return a.price < b.price end
        return a.gain > b.gain
    end)
    local out, best = {}, 0
    for _, o in ipairs(options) do
        if o.gain > best then
            out[#out + 1], best = o, o.gain
        end
    end
    return out
end

-- What to buy with `budget` copper: at most one offer of each slot group, the
-- most score points between them all, never over it. `lists`: slot group ->
-- offers (Route.Offers' shape); `musts`: slot group -> the offer to buy
-- there whatever it costs, first out of the budget. Returns slot group ->
-- offer. The sums kept are the best of each of STEPS shares of the budget: the
-- exact best while few come close to each other, else within a hair of it.
local STEPS = 500
function Route.Spend(lists, musts, budget)
    local out, left = {}, budget
    for key, o in pairs(musts) do
        out[key], left = o, left - o.source.price
    end
    if left <= 0 then return out end
    local options = {}
    -- (one, for the hands: no two-hander, nor item `but`, the other hand's)
    local function Options(key, one, but)
        local list = {}
        for _, o in ipairs(not musts[key] and lists[key] or {}) do
            local other = key == "MAINHAND" and musts.OFFHAND or key == "OFFHAND" and musts.MAINHAND or nil
            if o.source.price <= left and not (one and o.twoHand) and o.id ~= but and (not other or Together(key == "MAINHAND" and o or other, key == "OFFHAND" and o or other)) then
                list[#list + 1] = { price = o.source.price, gain = o.gain, [key] = o }
            end
        end
        return Frontier(list)
    end
    local keys = {}
    for key in pairs(lists) do
        if key ~= "MAINHAND" and key ~= "OFFHAND" then keys[#keys + 1] = key end
    end
    table.sort(keys) -- (the same answer every time)
    for _, key in ipairs(keys) do options[#options + 1] = Options(key) end
    -- (the hands are one choice: either, or both where they add up, each of the best for one with the best for
    -- the other that go with it)
    local hands, offs = Options("MAINHAND"), Options("OFFHAND")
    local function Pair(main, off)
        if Together(main.MAINHAND, off.OFFHAND) then
            hands[#hands + 1] = { price = main.price + off.price, gain = main.gain + off.gain,
                MAINHAND = main.MAINHAND, OFFHAND = off.OFFHAND }
        end
    end
    for _, main in ipairs(Options("MAINHAND", true)) do
        for _, off in ipairs(Options("OFFHAND", true, main.MAINHAND.id)) do Pair(main, off) end
    end
    for _, off in ipairs(offs) do
        for _, main in ipairs(Options("MAINHAND", true, off.OFFHAND.id)) do Pair(main, off) end
    end
    for _, off in ipairs(offs) do hands[#hands + 1] = off end
    options[#options + 1] = Frontier(hands)

    -- sums[share of the budget] = { price, gain, option, before (the sum it adds to) }
    local sums = { [0] = { price = 0, gain = 0 } }
    for _, list in ipairs(options) do
        local new = {}
        for share = 0, STEPS do new[share] = sums[share] end
        local most = -1
        for share = 0, STEPS do
            local sum = sums[share]
            if sum and sum.gain > most then -- (else a cheaper one gives as much)
                most = sum.gain
                for _, o in ipairs(list) do
                    local price, gain = sum.price + o.price, sum.gain + o.gain
                    if price > left then break end
                    local at = math.floor(price / left * STEPS)
                    local old = new[at]
                    if not old or gain > old.gain or gain == old.gain and price < old.price then
                        new[at] = { price = price, gain = gain, option = o, before = sum }
                    end
                end
            end
        end
        sums = new
    end
    local best = sums[0]
    for share = 1, STEPS do
        if sums[share] and sums[share].gain > best.gain then best = sums[share] end
    end
    while best.option do
        for key, o in pairs(best.option) do
            if key ~= "price" and key ~= "gain" then out[key] = o end
        end
        best = best.before
    end
    return out
end
