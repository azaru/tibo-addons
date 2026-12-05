local _, ns = ...

-- The route itself: pure logic, no game API (tested outside the game).
--
-- For each slot group the plan holds what you wear until the best item you
-- can get beats it by more than the group's tolerance (and by at least
-- `minGain` points), and then takes that best item; unless, with `minLast`,
-- a better one still would replace that within `minLast` levels: then it waits
-- for the better one (an empty slot takes what there is). With one set of weights the best obtainable score
-- only grows with level, so taking the best item at each forced change is the
-- chain with the fewest changes that never falls further behind than the
-- tolerance.

local Route = {}
ns.Route = Route

-- Whether source `s` of item `id` is a quest already planned for another
-- item (usedQuests: quest ID -> the item planned from it).
local function Spent(s, id, usedQuests)
    return s.quest and usedQuests[s.quest] and usedQuests[s.quest] ~= id
end

-- The lowest level candidate `c` can be had at, by a quest not planned yet
-- for another item; nil when there is no such way.
local function FirstLevel(c, usedQuests)
    for _, s in ipairs(c.sources) do
        if not Spent(s, c.id, usedQuests) then return s.level end
    end
end

-- The first way to get candidate `c` at level `level`: its sources are sorted
-- by level; a quest gives one reward, so a quest already planned for another
-- item is skipped.
local function SourceAt(c, level, usedQuests)
    for _, s in ipairs(c.sources) do
        if s.level > level then return nil end
        if not Spent(s, c.id, usedQuests) then return s end
    end
end

-- groups: { { key = "HEAD", tolerance = 0.15 (holds an item while the best
--   obtainable is within 15% of it), worn = { { id = 1, score = 3.2 }, ... }
--   (one per slot of the group; id nil for an empty slot; suffixes: the
--   worn copy's bonus IDs, if any, a random suffix's among them),
--   candidates = { { id, score, sources = { { level, quest = id or nil,
--     price (optional: it costs money), minLast (optional: its own, if higher),
--     owned (optional: the player has it already, so how long it lasts doesn't matter), ... } },
--     lastLevel (optional: not picked past this level), suffix (optional:
--     this candidate is the item with that random suffix: another item
--     than the plain one and than its other suffixes) } } } }
-- Returns the steps in level order: { level, group, slot, id, suffix, score, source,
--   prevId, prevScore, untilLevel (nil: to the end) }.
-- `minGain`: swaps worth fewer score points than this are ignored.
-- `minLast`: an item that a better one would replace within this many levels is skipped (0: none is).
-- `usedQuests` (optional): the quests planned so far, quest ID -> item ID,
--   kept between calls: a second route (another spec's) can take the same
--   item from a quest, but not another of its rewards.
-- What tells a candidate from the others: its item, and its random suffix if it has one.
local function Key(c)
    return c.suffix and (c.id .. ":" .. c.suffix) or c.id
end

function Route.Build(groups, level, maxLevel, minGain, minLast, usedQuests)
    local steps, taken = {}, {}
    usedQuests = usedQuests or {}
    for _, g in ipairs(groups) do
        local slots, last, tolerance = {}, {}, g.tolerance
        for i, w in ipairs(g.worn) do
            slots[i] = { id = w.id, score = w.score or 0 }
            if w.id then
                taken[w.id] = true
                for _, suffix in ipairs(w.suffixes or {}) do taken[w.id .. ":" .. suffix] = true end
            end
        end
        local cands = {}
        for _, c in ipairs(g.candidates) do
            -- (at the same level, or both open already, a source that costs money comes last)
            table.sort(c.sources, function(a, b)
                local la, lb = math.max(a.level, level), math.max(b.level, level)
                if la ~= lb then return la < lb end
                return (a.price or 0) < (b.price or 0)
            end)
            cands[#cands + 1] = c
        end
        table.sort(cands, function(a, b)
            if a.score ~= b.score then return a.score > b.score end
            return a.id < b.id
        end)
        for l = level, maxLevel do
            while true do
                local worst = 1
                for i = 2, #slots do
                    if slots[i].score < slots[worst].score then worst = i end
                end
                local w = slots[worst]
                local need = math.max(w.score * (1 + tolerance), w.score + minGain)
                local pick, source
                for _, c in ipairs(cands) do
                    if c.score <= need then break end
                    if not taken[Key(c)] and not (c.lastLevel and l > c.lastLevel) then
                        source = SourceAt(c, l, usedQuests)
                        if source then pick = c break end
                    end
                end
                if not pick then break end
                -- (a source can ask for more: what is bought should last longer)
                local minLast = source.owned and 0 or math.max(minLast, source.minLast or 0)
                if minLast > 0 and w.id then
                    -- (candidates are best first: the better ones come before the pick)
                    local beats, wait = math.max(pick.score * (1 + tolerance), pick.score + minGain), false
                    for _, c in ipairs(cands) do
                        if c.score <= beats then break end
                        local from = not taken[Key(c)] and FirstLevel(c, usedQuests)
                        if from and from > l and from < l + minLast and from <= maxLevel
                            and not (c.lastLevel and from > c.lastLevel) then
                            wait = true
                            break
                        end
                    end
                    if wait then break end
                end
                taken[Key(pick)] = true
                if source.quest then usedQuests[source.quest] = pick.id end
                if last[worst] then last[worst].untilLevel = l end
                local step = { level = l, group = g.key, slot = worst, id = pick.id, suffix = pick.suffix, score = pick.score,
                    source = source, prevId = w.id, prevScore = w.score }
                last[worst] = step
                steps[#steps + 1] = step
                slots[worst] = { id = pick.id, score = pick.score }
            end
        end
    end
    -- (stable by level: a group's steps stay in order)
    for i, s in ipairs(steps) do s.order = i end
    table.sort(steps, function(a, b)
        if a.level ~= b.level then return a.level < b.level end
        return a.order < b.order
    end)
    return steps
end
