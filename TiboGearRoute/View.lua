local _, ns = ...

-- What the window lists: pure logic, no game API (tested outside the game).
-- The route's steps, filtered by level range and grouped under headers by
-- level, by slot, by kind of source or by dungeon. These choices only change what is
-- shown, never the route. Names and titles are in the player's language
-- (ns.L); the keys beside them are not.
-- License: GPL-3.0-or-later.

local View = {}
ns.View = View

local L = ns.L

View.SLOT_ORDER = { "HEAD", "NECK", "SHOULDER", "BACK", "CHEST", "WRIST", "HANDS", "WAIST", "LEGS", "FEET",
    "FINGER", "TRINKET", "MAINHAND", "OFFHAND", "RANGED" }
View.SLOT_NAME = {
    HEAD = L["Head"], NECK = L["Neck"], SHOULDER = L["Shoulder"], BACK = L["Back"], CHEST = L["Chest"],
    WRIST = L["Wrist"], HANDS = L["Hands"], WAIST = L["Waist"], LEGS = L["Legs"], FEET = L["Feet"],
    FINGER = L["Ring"], TRINKET = L["Trinket"], MAINHAND = L["Main hand"], OFFHAND = L["Off hand"],
    RANGED = L["Ranged"],
}
View.SOURCE_ORDER = { "quest", "dungeon", "drop", "craft", "vendor", "auction", "owned" }
View.SOURCE_NAME = { quest = L["Quests"], dungeon = L["Dungeons"], drop = L["Open-world drops"], craft = L["Crafted"], vendor = L["Vendors"],
    auction = L["Auction"], owned = L["Owned"] }

local RANK = {}
for i, key in ipairs(View.SLOT_ORDER) do RANK[key] = i end
for i, key in ipairs(View.SOURCE_ORDER) do RANK[key] = i end

-- Whether `level` is in level range `range` (below) of a character of level `now`.
function View.InRange(level, range, now)
    return range == "all" or level <= now + (range == "soon" and ns.Route.SOON or 0)
end

-- steps: the route's (Route.Build), in level order.
-- o: { view = "level"|"slot"|"source"|"dungeon", range = "all"|"now"|"soon"
--   (the next five levels), level (the character's), folded = { [header key]
--   = true }, dungeons = { [name] = its level range as text } (optional),
--   missed = { <step>, ... } (optional: what the price caps leave out now and
--   in the next levels; the range filters it too),
--   skipped = { <step>, ... } (optional: what the levels rule skips now) }.
-- The dungeon view has a group per dungeon (its loot and its quests), lowest
-- dungeon first (those of the same level in the order the route sends you
-- there), and one for every other step, last. What the price caps leave out
-- is a group of its own, "missed", after Now's in the level view (first when
-- there is none) and last in the others; its steps aren't counted as shown.
-- What the levels rule skips is another, "skipped", right after it.
-- What a twink's final set (Route.Set) has worn already is the last group,
-- "worn", in every view but the slots'.
-- Returns the lines, top to bottom: { header = true, key, title, note (the
--   dungeon's levels), count, folded, source (the kind whose colour it
--   takes), muted (no kind's colour: the skipped group) } or
--   { step = <step> }, followed by { enchant = <step.enchant>, step = <step> }
--   when it has one, each with its alternatives after it while `o.open` (optional) has
--   its place ("<group>:<slot>", an enchant's with ":enchant"): { choice =
--   <one of step.alternatives>, step } or { choice = <one of enchant.more>, enchant, step };
--   and how many steps passed the range.
function View.Lines(steps, o)
    local groups, order, shown = {}, {}, 0
    local worn = { key = "worn", title = L["You wear it already"], steps = {}, source = "owned" }
    for _, s in ipairs(steps) do
        if View.InRange(s.level, o.range, o.level) then
            shown = shown + 1
            local key, title, rank, source, note
            local have = s.source.where == "worn" and o.view ~= "slot"
            if o.view == "dungeon" then
                key = s.source.dungeon
                if key then
                    note = o.dungeons and o.dungeons[key]
                    title, source = key, "dungeon"
                    rank = (tonumber(tostring(note or ""):match("^%d+")) or 999) + shown / 100000
                else
                    key, title, rank = "", L["Not from dungeons"], math.huge
                end
            elseif o.view == "slot" then
                key, title, rank = s.group, View.SLOT_NAME[s.group] or s.group, RANK[s.group] or 99
            elseif o.view == "source" then
                key = s.source.type
                title, rank, source = View.SOURCE_NAME[key] or key, RANK[key] or 99, key
            else
                local now = s.level <= o.level
                key, title, rank = now and 0 or s.level, now and L["Now"] or L["Level %d"]:format(s.level), now and 0 or s.level
            end
            local g = have and worn or groups[key]
            if not g then
                g = { key = o.view .. ":" .. tostring(key), title = title, rank = rank, steps = {},
                    source = source, note = note }
                groups[key] = g
                order[#order + 1] = g
            end
            g.steps[#g.steps + 1] = s
        end
    end
    table.sort(order, function(a, b) return a.rank < b.rank end)
    local at = #order + 1
    if o.view == "level" then at = order[1] and order[1].rank == 0 and 2 or 1 end
    local missed = {}
    for _, s in ipairs(o.missed or {}) do
        if View.InRange(s.level, o.range, o.level) then missed[#missed + 1] = s end
    end
    if missed[1] then
        table.insert(order, at, { key = "missed", title = L["Left out by price"], steps = missed, source = "auction" })
        at = at + 1
    end
    if o.skipped and o.skipped[1] then
        table.insert(order, at, { key = "skipped", title = L["Skipped for a better one"], steps = o.skipped, muted = true })
    end
    if worn.steps[1] then order[#order + 1] = worn end
    local lines = {}
    for _, g in ipairs(order) do
        local folded = o.folded[g.key] and true or false
        lines[#lines + 1] = { header = true, key = g.key, title = g.title, note = g.note, count = #g.steps,
            folded = folded, source = g.source, muted = g.muted }
        if not folded then
            for _, s in ipairs(g.steps) do
                lines[#lines + 1] = { step = s }
                local open, place = o.open or {}, s.group .. ":" .. s.slot
                for _, a in ipairs(open[place] and s.alternatives or {}) do lines[#lines + 1] = { choice = a, step = s } end
                if s.enchant then lines[#lines + 1] = { enchant = s.enchant, step = s } end
                for _, a in ipairs(open[place .. ":enchant"] and s.enchant and s.enchant.more or {}) do
                    lines[#lines + 1] = { choice = a, enchant = s.enchant, step = s }
                end
            end
        end
    end
    return lines, shown
end
