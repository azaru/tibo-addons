-- TiboTips' engine for lines already in a tooltip: Core.lua hands it each gated
-- tooltip post-call's block (ns.Lines.Add, under pcall) while any rule needs them (an
-- order, a line rule, a key rule, the duplicates or blanks option), and this file,
-- each time the tooltip shows, plans which of those lines show and in which order,
-- blanks the others, hangs the lines in that order, and puts everything back when
-- the tooltip is cleared or hidden. A modifier key pressed or let go plans a shown
-- tooltip again in place. Nothing here runs for a tooltip no block was handed for,
-- and a failure here never reaches Core.lua's wrappers nor an owner's callback.
--
-- A tooltip's lines are its font strings <name>TextLeft<i> and TextRight<i>, pooled
-- and reused by the next tooltip of any kind; each left one hangs by its TOP from the
-- BOTTOM of the left one above, the right one from its left. Hooks, installed once
-- per tooltip the first time a block is handed for it: Show (hooksecurefunc: the game
-- shows a tooltip after its post-calls ran, and code that adds lines later shows it
-- again), OnTooltipCleared and OnHide (HookScript, each only where HasScript says the
-- tooltip has it). That the game's tooltip and its font strings have every method
-- called here: listed by /tibo check on this client (2026-12-09). What they do to a
-- tooltip's size and layout, the order, the keys and the hint: Not tested in game.
--
-- State per tooltip, in a weak-keyed table:
--   blocks = { block, ... }: this build's gated blocks, as Core hands them: { owner,
--     from, to (its lines), labelAt = the label line's index or nil, key = the key its
--     callback ran under or nil, labels[index] = label or nil }; a block that starts
--     at or above the last one's end begins a new build (the tooltip was rebuilt
--     without OnTooltipCleared)
--   loose[index] = true: a line of a block that is no longer the line handed (its
--     label changed, or it was written to while blanked): shown, never hidden again
--   dropped[index] = { Left = side, Right = side }: lines blanked, side = { region,
--     text, shown } as they were before (to put back on a key or on hiding)
--   moved = { { region, index, points }, ... }: the points a line had before this file
--     moved it, point = { point, relativeTo, relativePoint, x, y }
--   faded[region] = alpha: a region hanging from a blanked line, set to alpha 0
--   hint = { region, text, shown, wrote }: the first line's right side as it was
--     before the hint `wrote` went into it
--   keyed: some line of the last plan has a key rule (a modifier change plans again)
--   walk, walkKey: the tooltip's regions and children (and theirs), and the line font
--     strings among them (lines[region] = index), rebuilt when their counts change
--   busy: during this file's own Show; pending: a pass waits for the next frame;
--   cleared: OnTooltipCleared is hooked; broken: the Show hook could not be installed
--
-- A pass, from the Show hook or a modifier change (not while busy, and only with a
-- block, a blanked line or the hint): undo its own moves, fades and hint; forget a
-- blanked line past NumLines() or whose font strings were written to since (secret
-- counts as written), putting nothing back over another text; plan; put back each
-- blanked line the plan shows; blank each line it hides; hang the lines in its order;
-- fade what hangs from a blanked line; write the hint; then, when anything changed or
-- had, Show again, busy, so the tooltip takes its size from the lines still shown,
-- and one more pass on the next frame if NumLines() changed during that Show.
--
-- The plan: the game's lines (those above the first block) always show, first, in
-- place. A block's line whose label is still the one handed (a blanked one keeps it)
-- follows its rule (ns.LineRuleOf: the line's own, else the block's key): true hides
-- it; a key hides it unless that key is held. Duplicates (option): in the order built,
-- a block's line with a label whose label and right text (ns.LineKey) equal an earlier
-- line still shown is hidden; the game's lines and lines from no gated callback count
-- and are never hidden. A label line shows while a line of its block shows. The order:
-- the blocks, and the runs of lines from no gated callback between and after them, by
-- ns.BlockOrder (an owner's two blocks on one tooltip are two blocks, each at the
-- owner's place, in the order built); a block's lines by ns.LineOrderOf, its label
-- line last; when the first block starts at line 1 (line 1 hangs from the tooltip
-- itself) no block is ranked, and a block's lines keep the order built while line 1
-- has a rule (hidden or not, so a key pressed never reorders them). Blanks (option):
-- in that order below the game's lines, a blank line (no text or only spaces on both
-- sides) right after another shown blank one is hidden, and so is a blank one left
-- last.
--
-- Hanging: each shown line whose predecessor in the order is not the line above it
-- takes, for each of its points relative to the line above, the same point on that
-- predecessor, offsets kept; set in the order shown and put back by index, so no
-- anchor loops while the first line shown is the lowest shown: line 1 never moves
-- (the order is dropped when it would), and with line 1 blanked (by the blanks option
-- too) the order is not tried. A blanked last line is parked: its TOP points become
-- BOTTOM ones on the BOTTOM of the last line shown (x kept, y 0), since lines added
-- later hang from it. When a point cannot be read (secret, or the line is not hung
-- from the one above) the order is dropped and only the hidden lines are taken out;
-- when that fails too, every blanked line is parked under the last shown line above
-- it instead. A first line blanked with no shown line above leaves the next one in
-- place. Only left font strings are moved.
--
-- The hint (option, on unless off): while lines wait for a key not held, the first
-- line's right side, when empty, shown or not, and not secret, says faintly
-- "<key> +N" per key (ns.KeyName(key) when the window set it, else the key's name),
-- and gets its text and shown state back once nothing waits or on clearing or hiding,
-- if it still holds the hint.
--
-- Keys: IsControlKeyDown, IsAltKeyDown, IsShiftKeyDown and their Left and Right
-- siblings, each looked up when read (a missing one reads as not held); the event
-- MODIFIER_STATE_CHANGED (on a frame of this file, registered under pcall) plans every
-- shown tooltip with a keyed line again. Not tested in game.
-- License: GPL-3.0-or-later.
local _, ns = ...

local DEPTH = 5 -- how far an anchor chain is followed to find a blanked line
local SIDES = { "Left", "Right" }
local HINT = "|cff808080%s|r"
-- The game's function that says whether each key is held.
local HELD = {
    CTRL = "IsControlKeyDown", ALT = "IsAltKeyDown", SHIFT = "IsShiftKeyDown",
    LCTRL = "IsLeftControlKeyDown", RCTRL = "IsRightControlKeyDown", LALT = "IsLeftAltKeyDown",
    RALT = "IsRightAltKeyDown", LSHIFT = "IsLeftShiftKeyDown", RSHIFT = "IsRightShiftKeyDown",
}

local states = setmetatable({}, { __mode = "k" })

local function Secret(value)
    return type(issecretvalue) == "function" and issecretvalue(value) and true or false
end

-- `object`'s method `method` called under pcall: true and its values, or false.
local function Try(object, method, ...)
    if type(object) ~= "table" then
        return false
    end
    return pcall(object[method], object, ...)
end

-- A plain number read from `object`'s method `method`, or nil.
local function Number(object, method)
    local ok, value = Try(object, method)
    if ok and not Secret(value) and type(value) == "number" then
        return value
    end
end

local function Region(name, side, index)
    local region = _G[name .. "Text" .. side .. index]
    return type(region) == "table" and region or nil
end

-- Whether key `key` is held: false when its function is missing, fails or answers a
-- secret.
local function Held(key)
    local fn = _G[HELD[key] or ""]
    if type(fn) ~= "function" then
        return false
    end
    local ok, down = pcall(fn)
    return ok and not Secret(down) and down ~= nil and down ~= false
end

-- Anchors ------------------------------------------------------------------------

-- `region`'s points, { { point, relativeTo, relativePoint, x, y }, ... }, or nil when
-- any cannot be read.
local function Points(region)
    local count = Number(region, "GetNumPoints")
    if not count then
        return
    end
    local list = {}
    for at = 1, count do
        local ok, point, relative, relativePoint, x, y = Try(region, "GetPoint", at)
        if not ok or Secret(point) or Secret(relative) or Secret(relativePoint) or Secret(x) or Secret(y)
            or type(point) ~= "string" then
            return
        end
        list[at] = { point, relative, relativePoint or point, tonumber(x) or 0, tonumber(y) or 0 }
    end
    return list
end

-- Sets `region`'s points to `list` (Points' shape).
local function Place(region, list)
    Try(region, "ClearAllPoints")
    for _, point in ipairs(list) do
        Try(region, "SetPoint", point[1], point[2], point[3], point[4], point[5])
    end
end

-- Notes that line `index`'s left font string `region`, whose points were `points`,
-- is moved (the first time only), then sets its points to `list`.
local function Move(state, region, index, points, list)
    local seen = false
    for _, entry in ipairs(state.moved) do
        seen = seen or rawequal(entry.region, region)
    end
    if not seen then
        state.moved[#state.moved + 1] = { region = region, index = index, points = points }
    end
    Place(region, list)
end

-- Puts back what the last pass moved, by index (each line hangs from one above it),
-- and faded.
local function Undo(state)
    table.sort(state.moved, function(a, b) return a.index < b.index end)
    for _, entry in ipairs(state.moved) do
        Place(entry.region, entry.points)
    end
    for region, alpha in pairs(state.faded) do
        Try(region, "SetAlpha", alpha)
    end
    state.moved, state.faded = {}, {}
end

-- The last shown line above line `index`, or nil.
local function ShownAbove(state, index)
    for at = index - 1, 1, -1 do
        if not state.dropped[at] then
            return at
        end
    end
end

-- Hangs blanked line `index` by its bottom from the bottom of line `above`.
local function Park(state, name, index, above)
    local region = Region(name, "Left", index)
    local target = above and Region(name, "Left", above)
    local points = target and region and Points(region)
    if not points then
        return
    end
    local list = {}
    for at, point in ipairs(points) do
        local rest = point[1]:match("^TOP(.*)$")
        if rest then
            local side = tostring(point[3]):match("(LEFT)$") or tostring(point[3]):match("(RIGHT)$") or ""
            list[at] = { "BOTTOM" .. rest, target, "BOTTOM" .. side, point[4], 0 }
        else
            list[at] = point
        end
    end
    Move(state, region, index, points, list)
end

-- Hangs the lines of `shown` (indexes, in the order they show) each from the one
-- before it (header). Returns false, moving nothing, when a point it needs cannot be
-- read.
local function Chain(state, name, shown)
    local steps = {}
    for at = 2, #shown do
        local index, before = shown[at], shown[at - 1]
        if before ~= index - 1 then
            local region, above = Region(name, "Left", index), Region(name, "Left", index - 1)
            local points = region and above and Points(region)
            local hung = false
            for _, point in ipairs(points or {}) do
                hung = hung or rawequal(point[2], above)
            end
            if not hung then
                return false
            end
            steps[#steps + 1] = { region = region, index = index, points = points, above = above,
                target = Region(name, "Left", before) }
        end
    end
    for _, step in ipairs(steps) do
        local list = {}
        for at, point in ipairs(step.points) do
            list[at] = rawequal(point[2], step.above) and { point[1], step.target, point[3], point[4], point[5] }
                or point
        end
        Move(state, step.region, step.index, step.points, list)
    end
    return true
end

-- Hangs the lines in the plan's `order` (every line's index), those blanked left out
-- (header), up to `count`.
local function Hang(state, name, order, count)
    local dropped = state.dropped
    local function Shown(list)
        local shown = {}
        for _, index in ipairs(list) do
            if not dropped[index] then
                shown[#shown + 1] = index
            end
        end
        return shown
    end
    local natural = {}
    for index = 1, count do
        natural[index] = index
    end
    -- (a blanked line 1 with the order would leave a line hung from one below it that
    -- still hangs from it)
    for _, list in ipairs(dropped[1] and { natural } or { order, natural }) do
        local shown = Shown(list)
        if Chain(state, name, shown) then
            if dropped[count] and #shown > 0 then
                Park(state, name, count, shown[#shown])
            end
            return
        end
    end
    for index = 1, count do
        if dropped[index] then
            Park(state, name, index, ShownAbove(state, index))
        end
    end
end

-- Regions hanging from a line --------------------------------------------------------

-- Every value of `...` that is a table, added to `list`.
local function AddAll(list, ok, ...)
    if not ok then
        return
    end
    for at = 1, select("#", ...) do
        local value = select(at, ...)
        if type(value) == "table" then
            list[#list + 1] = value
        end
    end
end

-- The tooltip's regions and children and their regions (walk), and its line font
-- strings (lines[region] = index), kept until their counts change.
local function Walk(state, tip, name)
    local regions, children = Number(tip, "GetNumRegions"), Number(tip, "GetNumChildren")
    local key = regions and children and (regions .. ":" .. children)
    if key and state.walkKey == key and state.walk then
        return state.walk, state.lines
    end
    local list, kids = {}, {}
    AddAll(list, Try(tip, "GetRegions"))
    AddAll(kids, Try(tip, "GetChildren"))
    for _, child in ipairs(kids) do
        list[#list + 1] = child
        AddAll(list, Try(child, "GetRegions"))
    end
    local lines, index = {}, 1
    while true do
        local left, right = Region(name, "Left", index), Region(name, "Right", index)
        if not (left or right) then
            break
        end
        for _, region in ipairs({ left or false, right or false }) do
            if region then
                lines[region] = index
            end
        end
        index = index + 1
    end
    state.walk, state.lines, state.walkKey = list, lines, key
    return list, lines
end

-- Whether `object`'s anchors lead, within DEPTH steps, to a blanked line. A line font
-- string ends the chain: blanked or not; so does the tooltip itself.
local function Hangs(state, object, lines, tip, depth)
    if depth >= DEPTH then
        return false
    end
    for _, point in ipairs(Points(object) or {}) do
        local relative = point[2]
        if type(relative) == "table" and not rawequal(relative, tip) then
            local index = lines[relative]
            if index then
                if state.dropped[index] then
                    return true
                end
            elseif Hangs(state, relative, lines, tip, depth + 1) then
                return true
            end
        end
    end
    return false
end

-- Fades every region or child that hangs from a blanked line.
local function Fade(state, tip, name)
    local list, lines = Walk(state, tip, name)
    for _, object in ipairs(list) do
        if not lines[object] and state.faded[object] == nil and Hangs(state, object, lines, tip, 0) then
            local alpha = Number(object, "GetAlpha")
            if alpha and Try(object, "SetAlpha", 0) then
                state.faded[object] = alpha
            end
        end
    end
end

-- Blanking ---------------------------------------------------------------------------

-- Whether line `index`'s font strings were written to since they were blanked.
local function Written(name, index)
    for _, side in ipairs(SIDES) do
        local region = Region(name, side, index)
        if region then
            local ok, text = Try(region, "GetText")
            if not ok or Secret(text) or (text ~= nil and text ~= "") then
                return true
            end
        end
    end
    return false
end

-- Blanks line `index`: both font strings emptied and hidden. Returns what they were
-- (dropped's shape), or nil when a side cannot be read (nothing changed then).
local function Blank(name, index)
    local saved = {}
    for _, side in ipairs(SIDES) do
        local region = Region(name, side, index)
        if region then
            local read, text = Try(region, "GetText")
            local ok, shown = Try(region, "IsShown")
            if not (read and ok) or Secret(text) or Secret(shown) then
                return
            end
            saved[side] = { region = region, text = text, shown = shown and true or false }
        end
    end
    if not saved.Left then
        return
    end
    for _, side in ipairs(SIDES) do
        if saved[side] then
            Try(saved[side].region, "SetText", "")
            Try(saved[side].region, "Hide")
        end
    end
    return saved
end

-- Puts blanked line `saved` (dropped's shape) back: each side's text and shown state.
local function Restore(saved)
    for _, side in ipairs(SIDES) do
        local was = saved[side]
        if was then
            Try(was.region, "SetText", was.text)
            Try(was.region, was.shown and "Show" or "Hide")
        end
    end
end

-- The shown texts of line `index`, left and right (nil where a side is not shown,
-- false where it cannot be read or is secret): a blanked line's as they were.
local function Texts(state, name, index)
    local saved = state.dropped[index]
    local texts = {}
    for at, side in ipairs(SIDES) do
        if saved then
            local was = saved[side]
            texts[at] = was and was.shown and was.text or nil
        else
            local region = Region(name, side, index)
            local ok, shown = Try(region, "IsShown")
            if region and (not ok or Secret(shown)) then
                texts[at] = false
            elseif shown then
                local read, text = Try(region, "GetText")
                if read and not Secret(text) then
                    texts[at] = text
                else
                    texts[at] = false
                end
            end
        end
    end
    return texts[1], texts[2]
end

-- Whether a side's shown text `text` is blank: nil, or a string of spaces (never
-- secret or unreadable text).
local function Empty(text)
    if Secret(text) then
        return false
    end
    return text == nil or (type(text) == "string" and text:find("^%s*$") ~= nil)
end

-- The hint ----------------------------------------------------------------------------

-- Takes the hint off when the first line's right side still holds it.
local function Unhint(state)
    local hint = state.hint
    state.hint = nil
    if not hint then
        return
    end
    local ok, text = Try(hint.region, "GetText")
    if ok and not Secret(text) and text == hint.wrote then
        Try(hint.region, "SetText", hint.text)
        Try(hint.region, hint.shown and "Show" or "Hide")
    end
end

-- The name shown for `key`: ns.KeyName's when it gives a string, else the key itself.
local function KeyName(key)
    if type(ns.KeyName) == "function" then
        local ok, text = pcall(ns.KeyName, key)
        if ok and not Secret(text) and type(text) == "string" and text ~= "" then
            return text
        end
    end
    return key
end

-- Writes the hint for `waiting` (key = lines waiting) into line 1's right side.
local function Hint(state, name, waiting)
    if next(waiting) == nil or state.dropped[1] or type(ns.Tidy) ~= "function" or not ns.Tidy("hint") then
        return
    end
    local parts = {}
    for _, key in ipairs(ns.KEYS or {}) do
        if waiting[key] then
            parts[#parts + 1] = KeyName(key) .. " +" .. waiting[key]
        end
    end
    local region = Region(name, "Right", 1)
    local read, text = Try(region, "GetText")
    local ok, shown = Try(region, "IsShown")
    if #parts == 0 or not (read and ok) or Secret(text) or Secret(shown) or (text ~= nil and text ~= "") then
        return
    end
    local wrote = HINT:format(table.concat(parts, "  "))
    state.hint = { region = region, text = text, shown = shown and true or false, wrote = wrote }
    Try(region, "SetText", wrote)
    Try(region, "Show")
end

-- The plan ----------------------------------------------------------------------------

-- The plan for `count` lines of the tooltip named `name` (header). Returns hide
-- (index = true for each line to hide), order (every line's index, in the order
-- they show), waiting (key = how many lines wait for it, not held) and whether any
-- line has a key rule.
local function Plan(state, name, count)
    local blocks, loose, dropped = state.blocks, state.loose, state.dropped
    local hide, waiting, keyed = {}, {}, false
    local owned, labelLine, first = {}, {}, nil
    for _, block in ipairs(blocks) do
        first = first or block.from
        for index = block.from, math.min(block.to, count) do
            owned[index] = block
        end
        if block.labelAt and block.labelAt <= count then
            labelLine[block.labelAt] = block
        end
    end
    first = first or count + 1
    -- Which lines are still those handed, and their rules.
    local held = {}
    for index = first, count do
        local block = owned[index] or labelLine[index]
        if block and not loose[index] and not dropped[index] then
            local want = block.owner
            if owned[index] then
                want = block.labels[index]
            end
            if ns.LabelAt(name, index) ~= want then
                loose[index] = true
            end
        end
        local own = owned[index]
        if own and not loose[index] then
            local rule = ns.LineRuleOf(own.owner, own.labels[index], own.key)
            if rule == true then
                hide[index] = true
            elseif rule then
                keyed = true
                if held[rule] == nil then
                    held[rule] = Held(rule)
                end
                if not held[rule] then
                    hide[index] = true
                    waiting[rule] = (waiting[rule] or 0) + 1
                end
            end
        end
    end
    -- Duplicates, in the order built.
    if ns.Tidy("duplicates") then
        local seen = {}
        for index = 1, count do
            local own = owned[index] and not loose[index] and owned[index]
            if not hide[index] and not labelLine[index] then
                local left, right = Texts(state, name, index)
                local key = left ~= false and right ~= false and ns.LineKey(left, right) or nil
                if key and own and own.labels[index] and seen[key] then
                    hide[index] = true
                elseif key then
                    seen[key] = true
                end
            end
        end
    end
    -- Label lines: shown while a line of their block shows.
    for index, block in pairs(labelLine) do
        if not loose[index] then
            local any = false
            for at = block.from, math.min(block.to, count) do
                any = any or not hide[at]
            end
            hide[index] = not any or nil
        end
    end
    -- The order.
    local order = {}
    for index = 1, math.min(first - 1, count) do
        order[#order + 1] = index
    end
    local own1 = first == 1 and not loose[1] and owned[1]
    local built = own1 and ns.LineRuleOf(own1.owner, own1.labels[1], own1.key) ~= nil
    local runs, index = {}, first
    while index <= count do
        local block = owned[index]
        local run = { owner = block and block.owner, lines = {} }
        if block then
            local items = {}
            for at = block.from, math.min(block.to, count) do
                items[#items + 1] = at
            end
            if built then
                run.lines = items
            else
                for _, at in ipairs(ns.LineOrderOf(block.owner, items, function(at)
                    return not loose[at] and block.labels[at] or nil
                end)) do
                    run.lines[#run.lines + 1] = items[at]
                end
            end
            index = math.min(block.to, count) + 1
            if block.labelAt == index then
                run.lines[#run.lines + 1] = index
                index = index + 1
            end
        else
            while index <= count and not owned[index] do
                run.lines[#run.lines + 1] = index
                index = index + 1
            end
        end
        runs[#runs + 1] = run
    end
    local ranked = first > 1 and ns.BlockOrder(runs, function(run) return run.owner end) or nil
    for at = 1, #runs do
        for _, line in ipairs(runs[ranked and ranked[at] or at].lines) do
            order[#order + 1] = line
        end
    end
    -- Blanks, in that order below the game's lines.
    if ns.Tidy("blanks") then
        local after, last = false, nil
        for at = first, #order do
            local line = order[at]
            if not hide[line] then
                local left, right = Texts(state, name, line)
                local blank = Empty(left) and Empty(right)
                if blank and after then
                    hide[line] = true
                else
                    after, last = blank, line
                end
            end
        end
        if after and last then
            hide[last] = true
        end
    end
    return hide, order, waiting, keyed
end

-- A pass ------------------------------------------------------------------------------

local Pass

-- One pass over `tip` (header).
function Pass(tip)
    local state = states[tip]
    if not state or state.busy or (#state.blocks == 0 and next(state.dropped) == nil and not state.hint) then
        return
    end
    local had = #state.moved > 0 or next(state.dropped) ~= nil or state.hint ~= nil
    Undo(state)
    Unhint(state)
    local ok, name = Try(tip, "GetName")
    local count = Number(tip, "NumLines")
    if not ok or Secret(name) or type(name) ~= "string" or not count then
        return
    end
    for index in pairs(state.dropped) do
        if index > count or Written(name, index) then
            state.dropped[index], state.loose[index] = nil, true
        end
    end
    local hide, order, waiting, keyed = Plan(state, name, count)
    state.keyed = keyed
    for index, saved in pairs(state.dropped) do
        if not hide[index] then
            Restore(saved)
            state.dropped[index] = nil
        end
    end
    for index in pairs(hide) do
        if not state.dropped[index] then
            state.dropped[index] = Blank(name, index)
        end
    end
    if next(state.dropped) ~= nil or #order > 0 then
        Hang(state, name, order, count)
    end
    if next(state.dropped) ~= nil then
        Fade(state, tip, name)
    end
    Hint(state, name, waiting)
    if not (had or #state.moved > 0 or next(state.dropped) ~= nil or state.hint) then
        return
    end
    state.busy = true
    pcall(tip.Show, tip)
    state.busy = false
    local now = Number(tip, "NumLines")
    if now and now ~= count and not state.pending and type(C_Timer) == "table"
        and type(C_Timer.After) == "function" then
        state.pending = true
        -- (pending is cleared after the pass, so that an After that runs at once
        -- cannot start another)
        pcall(C_Timer.After, 0, function()
            if states[tip] == state then
                pcall(Pass, tip)
            end
            state.pending = false
        end)
    end
end

-- On OnTooltipCleared: moves, fades and the hint put back, the blocks and blanked
-- lines forgotten, their texts not put back (the lines are about to be reused).
local function Cleared(tip)
    local state = states[tip]
    if state then
        Undo(state)
        Unhint(state)
        state.blocks, state.loose, state.dropped = {}, {}, {}
    end
end

-- On OnHide: moves, fades and the hint put back, and each blanked side's text and
-- shown state where its font string is still empty. The blocks stay for a tooltip
-- shown again as it is, unless it has no OnTooltipCleared to clear them.
local function Hidden(tip)
    local state = states[tip]
    if not state then
        return
    end
    Undo(state)
    Unhint(state)
    for _, saved in pairs(state.dropped) do
        for _, side in ipairs(SIDES) do
            local was = saved[side]
            local ok, text = Try(was and was.region, "GetText")
            if ok and not Secret(text) and (text == nil or text == "") then
                Try(was.region, "SetText", was.text)
                Try(was.region, was.shown and "Show" or "Hide")
            end
        end
    end
    state.dropped = {}
    if not state.cleared then
        state.blocks, state.loose = {}, {}
    end
end

-- On a modifier key pressed or let go: a pass over every shown tooltip whose last
-- plan had a keyed line.
local function Modifier()
    for tip, state in pairs(states) do
        if state.keyed and not state.busy then
            local ok, shown = Try(tip, "IsShown")
            if ok and not Secret(shown) and shown then
                pcall(Pass, tip)
            end
        end
    end
end

-- Installs the hooks on `tip` (header). Returns false when Show cannot be hooked.
local function Hook(tip, state)
    if type(hooksecurefunc) ~= "function" then
        return false
    end
    if not pcall(hooksecurefunc, tip, "Show", function(self) pcall(Pass, self) end) then
        return false
    end
    for script, handler in pairs({ OnTooltipCleared = Cleared, OnHide = Hidden }) do
        local ok, has = Try(tip, "HasScript", script)
        if ok and has == true and Try(tip, "HookScript", script, function(self) pcall(handler, self) end) then
            state.cleared = state.cleared or script == "OnTooltipCleared"
        end
    end
    return true
end

if type(CreateFrame) == "function" then
    local ok, frame = pcall(CreateFrame, "Frame")
    if ok and type(frame) == "table" then
        Try(frame, "RegisterEvent", "MODIFIER_STATE_CHANGED")
        Try(frame, "SetScript", "OnEvent", function() pcall(Modifier) end)
    end
end

-- For Core.lua ---------------------------------------------------------------------

ns.Lines = {}

-- Hands `block` of `tip`'s build to the engine (its shape in the header). The first
-- time, installs its hooks.
function ns.Lines.Add(tip, block)
    if type(tip) ~= "table" or type(block) ~= "table" or type(block.owner) ~= "string"
        or type(block.from) ~= "number" or type(block.to) ~= "number" or block.to < block.from then
        return
    end
    local state = states[tip]
    if not state then
        state = { blocks = {}, loose = {}, dropped = {}, moved = {}, faded = {} }
        states[tip] = state
        state.broken = not Hook(tip, state)
    end
    if state.broken then
        return
    end
    local lastBlock = state.blocks[#state.blocks]
    if lastBlock and block.from <= (lastBlock.labelAt or lastBlock.to) then
        state.blocks, state.loose = {}, {}
    end
    state.blocks[#state.blocks + 1] = { owner = block.owner, from = block.from, to = block.to,
        labelAt = type(block.labelAt) == "number" and block.labelAt or nil,
        key = type(block.key) == "string" and block.key or nil,
        labels = type(block.labels) == "table" and block.labels or {} }
end
