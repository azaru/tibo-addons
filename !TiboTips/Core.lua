-- TiboTips: before any other addon loads but TiboKit, its dependency (the "!" sorts
-- its folder first), it wraps the game's three tooltip callback registrations,
-- TooltipDataProcessor's AddTooltipPostCall, AddLinePreCall and AddLinePostCall, notes
-- which addon folder registers each callback, and runs an addon's callbacks only while
-- that addon, or that kind of tooltip for it, is not switched off. It reads a
-- tooltip's lines only while the main window asks it to (ns.SetCapturing, set while
-- the window shows), to show who added which line; with labels on it counts them,
-- and adds one line under what an addon's tooltip post-call added; while any rule
-- needs the blocks' places (an order, a line rule, a key rule, the duplicates or
-- blanks option: `active`) it reads the labels of the lines each post-call added and
-- hands that block to Lines.lua (ns.Lines.Add), which plans, hides and orders them
-- when the tooltip shows. This file holds no player text and no window, so that
-- nothing can fail before the wrapping: /tibotips and its windows are UI.lua's, which
-- reads what this file puts on `ns` (at its end).
--
-- A rule: nil (shown), true (never) or a key name of KEYS (shown only while that key
-- is held). A callback's rule (RuleOf): true when the whole addon's or its kind's is
-- true (the callback is skipped); else its kind's own, else the whole addon's: a key
-- runs the callback and its lines wait for that key. Line calls ("lines") have no key:
-- one is stored as true, and an addon's key leaves its line calls running. A line's
-- rule: its own (hiddenLines), else its block's key.
--
-- A line's label, what a hidden line is remembered by: its left text, shown, with
-- colour (|c...|r, |cn...:) and texture (|T...|t, |A...|a) codes taken out and
-- spaces trimmed; its right text the same way when the left one is empty. A line
-- whose shown text is secret (issecretvalue, checked before any string operation) or
-- not a string, or that has no text, has no label: it can never be matched nor
-- chosen. A line whose text varies (a name, a quest) is hidden only with that text.
-- For the duplicates option a line is compared by its label and its right text as a
-- label (LineKey); a line without a label, or whose right text is secret, is never one.
--
-- Who registered is the first addon folder on the call stack other than this one. A
-- Blizzard_ folder there is the game; no folder, or a stack that cannot be read, is "?".
-- Only a named addon's callback is wrapped; the game's and "?"'s reach the game untouched.
--
-- A callback's kind, the key its switch is read under when it runs: for a tooltip
-- post-call registered for one kind, that kind (a value of Enum.TooltipDataType); for
-- one registered for every kind (any first argument that is not a plain number), the
-- `type` field of the data the game passes it (fn(tooltip, data)), read only while
-- the owner has a kind switched off or the window captures; for a line pre- or
-- post-call, "lines" (LINES).
--
-- A capture (while the window shows; GameTooltip and ItemRefTooltip only, by identity,
-- so not the comparison tooltips) is one tooltip as its post-calls built it:
--   { kind = its kind, seq = n (higher is newer), game = { line, ... } the lines there
--     before the first gated callback, blocks = { block, ... } in the order they came }
--   block = { owner = folder, lines = { line, ... } } what that owner's callback added
--     ({} when nothing); with off = true (no lines) when it was skipped; keyed = <key>
--     when its callback ran under a key rule; with raised =
--     true when it raised, its lines those found at the next callback; or { outside =
--     true, lines } for lines that came between two callbacks from no gated callback
--   line = { left = text, right = text, leftColor = { r, g, b }, rightColor = ... },
--     each field there only when read; leftHidden or rightHidden = true where the text
--     was secret or not a string (never kept). A line that cannot be read is left out.
--     In an owner's block also label = its label (above; none when it has none), and
--     what its rule makes of it (its text read before anything is blanked): dropped =
--     true (rule true), keyed = <key> (it waits for that key), or duplicate = true (the
--     option on, the same as an earlier line still shown: the game's, an earlier
--     block's or its own block's; a line flagged is not compared with).
-- A new capture starts when a gated call's tooltip or data is not the last one's, or the
-- tooltip has fewer lines than the last recorded end. The last KEPT of each kind are kept,
-- newest first; one whose first line and kind equal the newest's replaces it.
--
-- Account-wide, in TiboTipsDB (SavedVariables/!TiboTips.lua, named after the folder):
--   off[folder] = rule: the whole addon's rule (true: all its callbacks skipped; a key:
--     its post-calls' lines wait for it); anything else is dropped at load
--   offKinds[folder][kind] = rule: its rule for callbacks of that kind (kind as above: a
--     tooltip kind's number, or "lines", whose rule is only ever true)
--   labels = true: each addon's tooltip post-call additions are signed with its folder
--     name, in its colour (off unless exactly true); no label for a block wholly hidden
--   hiddenLines[folder][label] = rule: a line that addon's tooltip post-calls add, by
--     its label (above): true hidden from the next tooltip, a key shown only while it is
--     held; an owner with none has no table
--   ownerOrder = { folder, ... }: the order of the addons' blocks in a tooltip (listed
--     ones first, in this order; every other after, as they came)
--   lineOrder[folder] = { label, ... }: the order of that addon's lines in its block
--     (listed labels first, the rest as they came); none when empty
--   tidy = { duplicates, blanks, hint }: duplicates and blanks on only when true, the
--     hint unless false (Lines.lua's header says what each does)
--   colors[folder] = n: the owner's colour, PALETTE[n] (1 to 12), kept so that owners
--     keep theirs and take a free one while any is left
--   minimap = { shown = false to hide the minimap button (else true), angle = its place
--     on the minimap's edge in degrees, there once dragged } (Minimap.lua, the kit's state)
--   probe = what this session saw, rewritten at logout (a /reload writes it to disk):
--     loadedBefore = { name, ... }: addons already loaded when this file ran, sorted (should
--       be TiboKit alone, its one dependency); a string saying why when it could not be read
--     wrap[name] = "wrapped", "missing", "failed: <why>" or "no TooltipDataProcessor", for
--       each of the three registration functions
--     game = how many registrations came from the game
--     registrations = { { owner, func, kind, all, stack }, ... }, in order: owner the addon
--       folder or "?"; func the registration function's name; kind its first argument (the
--       tooltip data type or line type), a number or its tostring; all = true for a tooltip
--       post-call for every kind; stack, for "?" only, the call stack's start or why it
--       could not be read
--     calls[owner] = { ran = n, skipped = n }: how often its callbacks ran or were skipped
--     captures[kind] = { capture, ... }: the captures kept this session, as above
-- License: GPL-3.0-or-later.
local addonName, ns = ...

local FUNCTIONS = { "AddTooltipPostCall", "AddLinePreCall", "AddLinePostCall" }
local UNNAMED = "?"
local LINES = "lines"
local SNIPPET = 200
local LABEL = 0.5 -- the grey of a label line's left side, each colour channel
local KEPT = 8
local SIDES = { "Left", "Right" }
local OWN = addonName:lower()
-- The modifier keys a rule can wait for, in the order a hint lists them.
local KEYS = { "CTRL", "ALT", "SHIFT", "LCTRL", "RCTRL", "LALT", "RALT", "LSHIFT", "RSHIFT" }
local KEYSET = {}
for _, key in ipairs(KEYS) do
    KEYSET[key] = true
end
-- The tidy options, and whether each is on when not saved.
local TIDY = { duplicates = false, blanks = false, hint = true }

-- The owners' colours (ns.Color): readable on the dark window, and none meant for the
-- kit's gold, red, green or blue.
local PALETTE = {
    { 0.176, 0.831, 0.749 }, { 0.404, 0.910, 0.976 }, { 0.506, 0.549, 0.973 }, { 0.655, 0.545, 0.980 },
    { 0.910, 0.475, 0.976 }, { 0.984, 0.478, 0.659 }, { 0.984, 0.573, 0.235 }, { 0.745, 0.949, 0.392 },
    { 0.784, 0.584, 0.416 }, { 0.580, 0.639, 0.722 }, { 0.435, 0.659, 0.627 }, { 0.690, 0.478, 0.631 },
}

-- TiboTipsDB, its `off`, `offKinds`, `hiddenLines` and `colors` once the saved
-- variables load; read by each callback when it runs.
local db, off, offKinds, hidden, colors = {}, {}, {}, {}, {}
-- Its `ownerOrder`, `lineOrder` and `tidy`; and whether any rule needs the blocks'
-- places (Refresh).
local ownerOrder, lineOrder, tidy, active = {}, {}, {}, false
local wrap, registrations, calls, game = {}, {}, {}, 0
local loadedBefore = {}
local processor = TooltipDataProcessor
-- Capturing: the captures by kind, the last one's number, a count that grows with each
-- change (ns.CaptureVersion), and the last gated call (tooltip, data, capture, ended:
-- the line count its last callback left; open, openBefore: a block whose callback has
-- not returned yet, and the count before it). The tooltip and data are never kept in a
-- capture.
local capturing = false
local captures, sequence, version = {}, 0, 0
local last = {}

local function Secret(value)
    return type(issecretvalue) == "function" and issecretvalue(value) and true or false
end

-- Rules and order -----------------------------------------------------------------

-- `value` as a rule: true, a key name, or nil for anything else.
local function Valid(value)
    if value == true then
        return true
    end
    if type(value) == "string" and KEYSET[value] then
        return value
    end
    return nil
end

-- Whether the tidy option `name` is on: "hint" unless saved false, the others only
-- when saved true.
local function Tidy(name)
    if name == "hint" then
        return tidy.hint ~= false
    end
    return TIDY[name] ~= nil and tidy[name] == true
end

-- Whether any rule needs each gated block's place on a tooltip: an order, a line
-- rule, a key rule of an addon or a kind, or the duplicates or blanks option. Kept
-- in `active`, read by the gate.
local function Refresh()
    local any = next(ownerOrder) ~= nil or next(lineOrder) ~= nil or Tidy("duplicates") or Tidy("blanks")
        or next(hidden) ~= nil
    if not any then
        for _, rule in pairs(off) do
            any = any or type(Valid(rule)) == "string"
        end
        for _, kinds in pairs(offKinds) do
            for _, rule in pairs(type(kinds) == "table" and kinds or {}) do
                any = any or type(Valid(rule)) == "string"
            end
        end
    end
    active = any and true or false
end

local function Copy(list)
    local copy = {}
    for at, value in ipairs(list) do
        copy[at] = value
    end
    return copy
end

-- The strings of `list` (a table, else none), each once, in order.
local function Distinct(list)
    local seen, copy = {}, {}
    for _, value in ipairs(type(list) == "table" and list or {}) do
        if type(value) == "string" and value ~= "" and not seen[value] then
            seen[value] = true
            copy[#copy + 1] = value
        end
    end
    return copy
end

local function Natural(count)
    local list = {}
    for at = 1, count do
        list[at] = at
    end
    return list
end

-- The order of `items` by a place in `order` (value = rank) of each one's key
-- (`keyOf(item)`, nil for none): ranked ones first, by rank, the rest after, each
-- group in the order given. Returns the items' indexes.
local function Ranked(items, keyOf, order)
    local rank = {}
    for at, key in ipairs(order) do
        if rank[key] == nil then
            rank[key] = at
        end
    end
    local list = Natural(#items)
    local place = {}
    for at, item in ipairs(items) do
        local key = keyOf(item)
        place[at] = key ~= nil and rank[key] or #order + 1
    end
    table.sort(list, function(a, b)
        if place[a] ~= place[b] then
            return place[a] < place[b]
        end
        return a < b
    end)
    return list
end

-- The order of a tooltip's `blocks` (ownerOf(block): its owner, nil for lines from no
-- gated callback): by ownerOrder (Ranked).
local function BlockOrder(blocks, ownerOf)
    return Ranked(blocks, ownerOf, ownerOrder)
end

-- The order of `owner`'s `lines` in its block (labelOf(line): its label or nil): by
-- lineOrder[owner] (Ranked).
local function LineOrderOf(owner, lines, labelOf)
    local order = type(lineOrder[owner]) == "table" and lineOrder[owner] or {}
    return Ranked(lines, labelOf, order)
end

-- Labels ----------------------------------------------------------------------------

-- `text` as a label: "" for nil, nil when secret or not a string, else without colour
-- and texture codes, trimmed.
local function Label(text)
    if Secret(text) then
        return
    end
    if text == nil then
        return ""
    end
    if type(text) ~= "string" then
        return
    end
    text = text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|cn[^:|]*:", ""):gsub("|r", ""):gsub("|T.-|t", "")
        :gsub("|A.-|a", "")
    return (text:match("^%s*(.-)%s*$"))
end

-- The label of a line whose shown texts are `left` and `right` (nil where a side is
-- not shown), or nil when it has none.
local function LineLabel(left, right)
    local label = Label(left)
    if label == "" then
        label = Label(right)
    end
    if label ~= "" then
        return label
    end
end

-- The text font string `region` shows: nil when it is not shown or missing, false when
-- it cannot be read; secret or not a string comes back as is, for Label to refuse.
local function ShownText(region)
    if type(region) ~= "table" then
        return
    end
    local ok, shown = pcall(region.IsShown, region)
    if not ok or Secret(shown) then
        return false
    end
    if not shown then
        return
    end
    local read, text = pcall(region.GetText, region)
    if not read then
        return false
    end
    return text
end

-- The label of line `index` of the tooltip named `name`, or nil. Its right side is read
-- only while shown: a hidden one may keep an earlier tooltip's text.
local function LabelAt(name, index)
    local label = Label(ShownText(_G[name .. "TextLeft" .. index]))
    if label == "" then
        label = Label(ShownText(_G[name .. "TextRight" .. index]))
    end
    if label ~= "" then
        return label
    end
end

-- Who registered ----------------------------------------------------------------

-- The call stack's start without this addon's own frames and the C ones above them.
local function Snippet(stack)
    local from = 1
    for line, after in stack:gmatch("([^\n]*)\n?()") do
        if not (line:lower():find(OWN, 1, true) or line:find("^%[C%]")) then
            break
        end
        from = after
    end
    return stack:sub(from, from + SNIPPET - 1)
end

-- The caller of a registration function. Returns its addon folder; nil and true for the
-- game; or nil, false and the stack's start (or why it could not be read) for "?".
local function Registrant()
    -- The level and counts are an installed addon's, which finds a tooltip line's addon the
    -- same way; under pcall the levels may shift, so every folder is scanned and our own
    -- skipped. The stack can be a secret value on this client: an installed addon notes it
    -- seen in game (2026-12-12); not seen by this addon. Seen in game (2026-12-20): fifteen
    -- addons named by their folders, a symlinked one and ones hosted by another addon too,
    -- none left unnamed.
    local ok, stack = pcall(debugstack, 2, 20, 0)
    if not ok then
        return nil, false, "no stack: " .. tostring(stack)
    elseif type(stack) ~= "string" then
        return nil, false, "the stack is a " .. type(stack)
    elseif Secret(stack) then
        return nil, false, "the stack is secret"
    end
    local lower, init = stack:lower(), 1
    while true do
        local _, last = lower:find("interface[/\\]addons[/\\]", init)
        if not last then
            break
        end
        local folder = stack:match('^([^/\\%]"\n:<>]+)[/\\]', last + 1)
        if folder and folder:lower() ~= OWN then
            if folder:lower():find("^blizzard_") then
                return nil, true
            end
            return folder
        end
        init = last + 1
    end
    return nil, false, Snippet(stack)
end

-- Switches -------------------------------------------------------------------------

-- The rule a callback of `owner` of kind `key` (nil: a kind not known) runs under:
-- true (skipped) when the whole addon's rule or the kind's is true; else the kind's
-- own rule when it has one, else the whole addon's. A line call's (LINES) is never a
-- key: its lines cannot be revealed later, so a key rule of the whole addon runs it.
local function RuleOf(owner, key)
    local whole = Valid(off[owner])
    if whole == true then
        return true
    end
    local kinds = offKinds[owner]
    local own = key ~= nil and type(kinds) == "table" and Valid(kinds[key]) or nil
    if key == LINES then
        return own == true or nil
    end
    if own ~= nil then
        return own
    end
    return whole
end

-- Whether `owner`'s callbacks of kind `key` (nil: a kind not known) are skipped.
local function IsOff(owner, key)
    if off[owner] == true then
        return true
    end
    local kinds = offKinds[owner]
    return key ~= nil and type(kinds) == "table" and kinds[key] == true
end

-- The kind of a tooltip from the data the game passed its post-call: its `type`
-- field, when that is a plain number; nil otherwise.
local function DataKind(data)
    if Secret(data) or type(data) ~= "table" then
        return
    end
    local ok, kind = pcall(function() return data.type end)
    if ok and not Secret(kind) and type(kind) == "number" then
        return kind
    end
end

-- Reading a tooltip -------------------------------------------------------------

-- How many lines `tooltip` has, or nil: not a tooltip (a table with NumLines and
-- AddDoubleLine), a count that fails, or one that is not a plain number.
local function LineCount(tooltip)
    if type(tooltip) ~= "table" then
        return
    end
    local ok, isTooltip = pcall(function()
        return type(tooltip.NumLines) == "function" and type(tooltip.AddDoubleLine) == "function"
    end)
    if not (ok and isTooltip) then
        return
    end
    local counted, count = pcall(tooltip.NumLines, tooltip)
    if not counted or Secret(count) or type(count) ~= "number" then
        return
    end
    return count
end

local function Number(value)
    return not Secret(value) and type(value) == "number"
end

-- Line `index` of the tooltip named `name`, as a capture keeps it (the header), from
-- its font strings <name>TextLeft<index> and TextRight<index>: a side's text and colour
-- only while it is shown. Nil when a step fails: the line is left out. That a hidden
-- right side may keep an earlier tooltip's text (so it is read only when shown), and
-- GetTextColor's answer on a tooltip's font strings: called so by an installed addon on
-- this client (seen in its code, with IsShown); not tested in game.
local function Line(name, index)
    local line = {}
    for _, side in ipairs(SIDES) do
        local region = _G[name .. "Text" .. side .. index]
        if type(region) == "table" then
            local key = side == "Left" and "left" or "right"
            local ok, shown = pcall(region.IsShown, region)
            if not ok then
                return
            end
            if Secret(shown) or shown then
                local read, text = pcall(region.GetText, region)
                if not read then
                    return
                end
                if Secret(text) or (text ~= nil and type(text) ~= "string") then
                    line[key .. "Hidden"] = true
                elseif text ~= nil and text ~= "" then
                    line[key] = text
                    local colored, r, g, b = pcall(region.GetTextColor, region)
                    if colored and Number(r) and Number(g) and Number(b) then
                        line[key .. "Color"] = { r, g, b }
                    end
                end
            end
        end
    end
    return line
end

-- The name of `tooltip` (a table), or nil.
local function NameOf(tooltip)
    local ok, name = pcall(tooltip.GetName, tooltip)
    if ok and not Secret(name) and type(name) == "string" then
        return name
    end
end

-- Lines `from` to `to` of `tooltip`, those that can be read; for an owner's block
-- (`owned`), each with its label, then `flag(line)` called (under pcall) to set what
-- the rules make of it.
local function Lines(tooltip, from, to, owned, flag)
    local list = {}
    local name = NameOf(tooltip)
    if not name then
        return list
    end
    for index = from, to do
        local read, line = pcall(Line, name, index)
        if read and line then
            if owned then
                local labelled, label = pcall(LabelAt, name, index)
                line.label = labelled and label or nil
                if flag then
                    pcall(flag, line)
                end
            end
            list[#list + 1] = line
        end
    end
    return list
end

-- Line rules ----------------------------------------------------------------------

-- The rule of `owner`'s line labelled `label` (nil for none) in a block whose callback
-- ran under the key `blockKey` (nil for none): the line's own rule, else the block's.
local function LineRuleOf(owner, label, blockKey)
    local labels = hidden[owner]
    local own = label ~= nil and type(labels) == "table" and Valid(labels[label]) or nil
    if own ~= nil then
        return own
    end
    return blockKey
end

-- What a line is compared by for the duplicates option, from its shown texts `left`
-- and `right` (nil where a side is not shown): its label and its right text as a
-- label, or nil when it has no label or its right text is secret or not a string.
local function LineKey(left, right)
    local label = LineLabel(left, right)
    local other = Label(right)
    if label and other then
        return label .. "\n" .. other
    end
end

-- The same for a line as a capture keeps it.
local function CapturedKey(line)
    if line.leftHidden or line.rightHidden then
        return
    end
    return LineKey(line.left, line.right)
end

-- Captures -------------------------------------------------------------------------

-- Whether `tooltip` is one of the two whose lines are captured.
local function IsMain(tooltip)
    return tooltip ~= nil and (rawequal(tooltip, GameTooltip) or rawequal(tooltip, ItemRefTooltip))
end

-- Keeps `capture` under its kind, newest first.
local function Keep(capture)
    local list = captures[capture.kind]
    if not list then
        list = {}
        captures[capture.kind] = list
    end
    local newest, first = list[1], capture.game[1]
    local same = newest and first and newest.game[1]
    if same and same.left ~= nil and same.left == first.left and same.leftHidden == first.leftHidden then
        list[1] = capture
    else
        table.insert(list, 1, capture)
        list[KEPT + 1] = nil
    end
    capture.kept = true
end

-- Notes a gated call on `tooltip` with `data`, which has `before` lines, of kind `key`:
-- closes the block of a callback that raised, starts a capture or notes the lines that
-- came from no callback since the last. Returns the capture.
local function Begin(tooltip, data, before, key)
    local open = last.open
    if open then
        last.open = nil
        open.raised = true
        if rawequal(tooltip, last.tooltip) and rawequal(data, last.data) and before >= last.openBefore then
            open.lines = Lines(tooltip, last.openBefore + 1, before, true)
            last.ended = before
        else
            open.lines = {}
        end
    end
    local capture = last.capture
    if not capture or not rawequal(tooltip, last.tooltip) or not rawequal(data, last.data)
        or before < last.ended then
        sequence = sequence + 1
        capture = { kind = key, seq = sequence, game = Lines(tooltip, 1, before), blocks = {} }
        last.tooltip, last.data, last.capture, last.ended = tooltip, data, capture, before
    elseif before > last.ended then
        capture.blocks[#capture.blocks + 1] = { outside = true, lines = Lines(tooltip, last.ended + 1, before) }
        last.ended = before
    end
    if capture.kind == nil then
        capture.kind = key
    end
    if capture.kind ~= nil and not capture.kept then
        Keep(capture)
    end
    version = version + 1
    return capture
end

-- The label line naming `owner` under its block on `tooltip`. Returns whether the
-- tooltip took it.
local function AddLabel(owner, tooltip)
    local color = ns.Color(owner)
    return (pcall(tooltip.AddDoubleLine, tooltip, " ", owner, LABEL, LABEL, LABEL, color[1], color[2], color[3]))
end

-- A function that flags each line of `owner`'s block in `capture` as the rules make
-- it (the block's callback under `blockKey`): dropped (rule true), keyed = <key>, or
-- duplicate (the option on, the same as an earlier line still shown: the game's,
-- other blocks', this block's). A line flagged is not compared with.
local function Flagger(owner, capture, blockKey)
    local seen
    if Tidy("duplicates") then
        seen = {}
        for _, line in ipairs(capture.game) do
            local key = CapturedKey(line)
            if key then
                seen[key] = true
            end
        end
        for _, block in ipairs(capture.blocks) do
            for _, line in ipairs(type(block.lines) == "table" and block.lines or {}) do
                local key = not (line.dropped or line.keyed or line.duplicate) and CapturedKey(line)
                if key then
                    seen[key] = true
                end
            end
        end
    end
    return function(line)
        local rule = LineRuleOf(owner, line.label, blockKey)
        if rule == true then
            line.dropped = true
        elseif rule then
            line.keyed = rule
        elseif seen then
            local key = line.label and CapturedKey(line)
            if key and seen[key] then
                line.duplicate = true
            elseif key then
                seen[key] = true
            end
        end
    end
end

-- After `owner`'s tooltip post-call on `tooltip`, which had `before` lines, ran (under
-- the key `blockKey`, nil for none): when `block` is given (capturing), its lines read
-- into it and flagged; with labels on, its label added unless every line it added is
-- hidden outright; while any rule needs it (`active`), its block handed to Lines.lua
-- (ns.Lines.Add, under pcall: from, to, the label line's index, the key, each line's
-- label by index); the capture's recorded end moved after them.
local function Track(owner, tooltip, before, blockKey, block)
    if block then
        last.open = nil
        block.lines = {}
    end
    local after = LineCount(tooltip)
    if not after then
        return
    end
    if block then
        last.ended = after
        version = version + 1
    end
    if after <= before then
        return
    end
    local name = active and NameOf(tooltip)
    local labels, outright = {}, 0
    if name then
        for index = before + 1, after do
            local label = LabelAt(name, index)
            labels[index] = label
            if LineRuleOf(owner, label, nil) == true then
                outright = outright + 1
            end
        end
    end
    if block then
        block.lines = Lines(tooltip, before + 1, after, true, Flagger(owner, last.capture or { game = {}, blocks = {} },
            blockKey))
    end
    local labelAt
    if db.labels == true and outright < after - before and AddLabel(owner, tooltip) then
        local now = LineCount(tooltip)
        if now and now > after then
            labelAt = after + 1
            if block then
                last.ended = now
            end
        end
    end
    local engine = ns.Lines
    if name and type(engine) == "table" and type(engine.Add) == "function" then
        pcall(engine.Add, tooltip, { owner = owner, from = before + 1, to = after, labelAt = labelAt,
            key = blockKey, labels = labels })
    end
end

-- Track under pcall, then the callback's values, all of them, as given. A failure
-- marks nothing, adds nothing and raises nothing.
local function After(owner, tooltip, before, blockKey, block, ...)
    pcall(Track, owner, tooltip, before, blockKey, block)
    return ...
end

-- Wrapping ----------------------------------------------------------------------

-- A tooltip post-call of `owner` on a main tooltip while capturing: as the gate runs
-- it (skipped when `skip`, counted in `count`; its lines waiting for `blockKey`), its
-- block recorded in the capture.
local function Captured(owner, key, skip, blockKey, count, fn, ...)
    local tooltip, data = ...
    local before = LineCount(tooltip)
    local capture
    if before then
        local ok, result = pcall(Begin, tooltip, data, before, key)
        capture = ok and result or nil
    end
    if skip then
        count.skipped = count.skipped + 1
        if capture then
            capture.blocks[#capture.blocks + 1] = { owner = owner, off = true }
        end
        return
    end
    count.ran = count.ran + 1
    if not capture then
        if before and (db.labels == true or active) then
            return After(owner, tooltip, before, blockKey, nil, fn(...))
        end
        return fn(...)
    end
    local block = { owner = owner, keyed = blockKey }
    capture.blocks[#capture.blocks + 1] = block
    last.open, last.openBefore = block, before
    return After(owner, tooltip, before, blockKey, block, fn(...))
end

-- `fn` as the game will call it: nothing while `owner`'s rule for the callback's kind
-- (RuleOf, read as it runs) is true, else `fn` itself with every argument and return
-- value (a line pre-call returns true to hide the game's line). No pcall: an error
-- reaches the game's handler as it would without this addon. That skipping a callback
-- takes its lines off the next tooltip: Seen in game (2026-12-20). `func` is the
-- registration function, `kind` its first argument (`isAll`: registered for every
-- kind). A key rule runs a tooltip post-call, its lines handed to Lines.lua to show
-- only while the key is held. For a tooltip post-call, with labels on, the tooltip's
-- lines are counted before and after `fn`, and one line naming `owner` in its colour
-- goes under what it added: after the block, since a line cannot go above lines
-- already there nor come off if the addon adds nothing. Whether the label shows where
-- expected (and the tooltip grows to hold it), and what it does to an addon that
-- places textures by line index or rewrites the tooltip afterwards: Not tested in
-- game. While any rule needs the blocks' places (`active`: an order, a line rule, a
-- key rule, the duplicates or blanks option), every post-call's lines are counted the
-- same way and handed to Lines.lua (Track). While capturing, a post-call on a main
-- tooltip goes through Captured. With labels off, no such rule and no capture the
-- tooltip is not even counted.
local function Gate(owner, fn, func, kind, isAll)
    local count = calls[owner]
    local signs = func == "AddTooltipPostCall"
    local key = signs and kind or LINES
    return function(...)
        local now = key
        if isAll then
            now = (offKinds[owner] or capturing) and DataKind((select(2, ...))) or nil
        end
        local rule = RuleOf(owner, now)
        local skip = rule == true
        local blockKey = signs and type(rule) == "string" and rule or nil
        if signs and capturing and IsMain((...)) then
            return Captured(owner, now, skip, blockKey, count, fn, ...)
        end
        if skip then
            count.skipped = count.skipped + 1
            return
        end
        count.ran = count.ran + 1
        if not (signs and (db.labels == true or active)) then
            return fn(...)
        end
        local tooltip = ...
        local before = LineCount(tooltip)
        if not before then
            return fn(...)
        end
        return After(owner, tooltip, before, blockKey, nil, fn(...))
    end
end

-- The registration function `name` in place of `original`: the same arguments reach it,
-- with a named addon's callback gated. No installed addon on this client registers for
-- every kind (TooltipDataProcessor.AllTypes), so its value is not known: any tooltip
-- post-call kind that is not a plain number counts as every kind. Not tested in game.
local function Wrapper(name, original)
    return function(kind, fn, ...)
        if type(fn) ~= "function" then
            return original(kind, fn, ...)
        end
        local owner, isGame, stack = Registrant()
        if isGame then
            game = game + 1
            return original(kind, fn, ...)
        end
        local plain = not Secret(kind) and type(kind) == "number"
        local isAll = name == "AddTooltipPostCall" and not plain or nil
        registrations[#registrations + 1] = { owner = owner or UNNAMED, func = name,
            kind = plain and kind or Secret(kind) and "secret" or tostring(kind), all = isAll, stack = stack }
        if not owner then
            return original(kind, fn, ...)
        end
        calls[owner] = calls[owner] or { ran = 0, skipped = 0 }
        return original(kind, Gate(owner, fn, name, plain and kind or nil, isAll), ...)
    end
end

-- Whether replacing these fields from an addon taints the game's own tooltip code: no
-- "action blocked" message in a short session in game (2026-12-20: tooltips over items
-- and units, the auction house open), but the client kept no taint log, so there is no
-- written evidence either way.
for _, name in ipairs(FUNCTIONS) do
    if type(processor) ~= "table" then
        wrap[name] = "no TooltipDataProcessor"
    elseif type(processor[name]) ~= "function" then
        wrap[name] = "missing"
    else
        local wrapper = Wrapper(name, processor[name])
        local ok, why = pcall(function() processor[name] = wrapper end)
        if not ok then
            wrap[name] = "failed: " .. tostring(why)
        elseif processor[name] ~= wrapper then
            wrap[name] = "failed: the field did not take"
        else
            wrap[name] = "wrapped"
        end
    end
end

-- The addons the game loaded before this file: TiboKit alone, its dependency, as the "!"
-- sorts it before every other. Seen in game (2026-12-20).
if C_AddOns and C_AddOns.GetNumAddOns and C_AddOns.GetAddOnInfo and C_AddOns.IsAddOnLoaded then
    local ok, why = pcall(function()
        for i = 1, C_AddOns.GetNumAddOns() do
            local name = C_AddOns.GetAddOnInfo(i)
            if name and name ~= addonName and C_AddOns.IsAddOnLoaded(i) then
                loadedBefore[#loadedBefore + 1] = name
            end
        end
    end)
    if ok then
        table.sort(loadedBefore)
    else
        loadedBefore = "not read: " .. tostring(why)
    end
else
    loadedBefore = "not read: no C_AddOns"
end

-- Saved variables ---------------------------------------------------------------

local events = CreateFrame("Frame")
events:RegisterEvent("ADDON_LOADED")
events:RegisterEvent("PLAYER_LOGOUT")
events:SetScript("OnEvent", function(_, event, name)
    if event == "ADDON_LOADED" and name == addonName then
        if type(TiboTipsDB) ~= "table" then
            TiboTipsDB = {}
        end
        if type(TiboTipsDB.off) ~= "table" then
            TiboTipsDB.off = {}
        end
        if type(TiboTipsDB.offKinds) ~= "table" then
            TiboTipsDB.offKinds = {}
        end
        for owner, rule in pairs(TiboTipsDB.off) do
            TiboTipsDB.off[owner] = Valid(rule)
        end
        for owner, kinds in pairs(TiboTipsDB.offKinds) do
            if type(kinds) == "table" then
                for kind, rule in pairs(kinds) do
                    rule = Valid(rule)
                    kinds[kind] = kind == LINES and rule ~= nil or rule
                end
            end
            if type(kinds) ~= "table" or next(kinds) == nil then
                TiboTipsDB.offKinds[owner] = nil
            end
        end
        if type(TiboTipsDB.hiddenLines) ~= "table" then
            TiboTipsDB.hiddenLines = {}
        end
        for owner, labels in pairs(TiboTipsDB.hiddenLines) do
            if type(labels) == "table" then
                for label, rule in pairs(labels) do
                    if type(label) ~= "string" or Valid(rule) == nil then
                        labels[label] = nil
                    end
                end
            end
            if type(owner) ~= "string" or type(labels) ~= "table" or next(labels) == nil then
                TiboTipsDB.hiddenLines[owner] = nil
            end
        end
        if type(TiboTipsDB.colors) ~= "table" then
            TiboTipsDB.colors = {}
        end
        for owner, index in pairs(TiboTipsDB.colors) do
            if type(owner) ~= "string" or type(index) ~= "number" or index < 1 or index > #PALETTE
                or index % 1 ~= 0 then
                TiboTipsDB.colors[owner] = nil
            end
        end
        if type(TiboTipsDB.minimap) ~= "table" then
            TiboTipsDB.minimap = {}
        end
        if type(TiboTipsDB.minimap.shown) ~= "boolean" then
            TiboTipsDB.minimap.shown = true
        end
        if type(TiboTipsDB.minimap.angle) ~= "number" then
            TiboTipsDB.minimap.angle = nil
        end
        TiboTipsDB.ownerOrder = Distinct(TiboTipsDB.ownerOrder)
        if type(TiboTipsDB.lineOrder) ~= "table" then
            TiboTipsDB.lineOrder = {}
        end
        for owner, list in pairs(TiboTipsDB.lineOrder) do
            list = Distinct(list)
            TiboTipsDB.lineOrder[owner] = type(owner) == "string" and #list > 0 and list or nil
        end
        if type(TiboTipsDB.tidy) ~= "table" then
            TiboTipsDB.tidy = {}
        end
        for name, on in pairs(TiboTipsDB.tidy) do
            if TIDY[name] == nil or type(on) ~= "boolean" then
                TiboTipsDB.tidy[name] = nil
            end
        end
        db, off, offKinds = TiboTipsDB, TiboTipsDB.off, TiboTipsDB.offKinds
        hidden, colors = TiboTipsDB.hiddenLines, TiboTipsDB.colors
        ownerOrder, lineOrder, tidy = TiboTipsDB.ownerOrder, TiboTipsDB.lineOrder, TiboTipsDB.tidy
        Refresh()
    elseif event == "PLAYER_LOGOUT" and type(TiboTipsDB) == "table" then
        local probe = ns.Probe()
        probe.captures = captures
        TiboTipsDB.probe = probe
    end
end)

-- For UI.lua ----------------------------------------------------------------------

ns.FUNCTIONS, ns.UNNAMED, ns.LINES = FUNCTIONS, UNNAMED, LINES

-- What this session saw, in TiboTipsDB.probe's shape (above), without the captures.
function ns.Probe()
    return { loadedBefore = loadedBefore, wrap = wrap, game = game, registrations = registrations, calls = calls }
end

-- Whether `owner`'s callbacks of kind `key` are skipped; with no `key`, whether all of
-- them are.
function ns.IsOff(owner, key)
    return IsOff(owner, key)
end

-- Whether any of `owner`'s callbacks are skipped.
function ns.AnyOff(owner)
    return off[owner] == true or #ns.OffKinds(owner) > 0
end

-- The kinds `owner` has switched off one by one, sorted (numbers first).
function ns.OffKinds(owner)
    local list = {}
    for key, isOff in pairs(type(offKinds[owner]) == "table" and offKinds[owner] or {}) do
        if isOff == true then
            list[#list + 1] = key
        end
    end
    table.sort(list, function(a, b)
        if type(a) ~= type(b) then
            return type(a) == "number"
        end
        return a < b
    end)
    return list
end

-- Owner `owner`'s colour, { r, g, b }, the same every time: the one kept in `colors`;
-- for an owner not kept yet, the one its folder name hashes to when no kept owner has
-- it, else the next free one, wrapping round; the hashed one again when all are taken.
-- Saved variables load at this addon's ADDON_LOADED, before any other addon runs: a
-- colour given before then is given again from the saved table.
function ns.Color(owner)
    local index = colors[owner]
    if type(index) == "number" and PALETTE[index] then
        return PALETTE[index]
    end
    local hash = 0
    owner = tostring(owner)
    for at = 1, #owner do
        hash = (hash * 31 + owner:byte(at)) % 65521
    end
    local taken = {}
    for _, kept in pairs(colors) do
        taken[kept] = true
    end
    index = hash % #PALETTE + 1
    for step = 0, #PALETTE - 1 do
        local candidate = (index - 1 + step) % #PALETTE + 1
        if not taken[candidate] then
            index = candidate
            break
        end
    end
    colors[owner] = index
    return PALETTE[index]
end

local function ByName(a, b)
    local la, lb = a:lower(), b:lower()
    if la ~= lb then
        return la < lb
    end
    return a < b
end

-- Whether each addon's tooltip post-call additions are signed.
function ns.Labels()
    return db.labels == true
end

-- Signs them from the next tooltip when `on`, not otherwise.
function ns.SetLabels(on)
    db.labels = on and true or nil
end

-- Every addon that registered a callback this session or has something switched off,
-- sorted.
local function Owners()
    local seen, list = {}, {}
    for owner in pairs(calls) do
        seen[owner] = true
    end
    for _, map in ipairs({ off, offKinds }) do
        for owner, value in pairs(map) do
            if type(owner) == "string" and value then
                seen[owner] = true
            end
        end
    end
    for owner in pairs(seen) do
        list[#list + 1] = owner
    end
    table.sort(list, ByName)
    return list
end
ns.Owners = Owners

-- Every kind `owner`'s callbacks can have this session: its post-calls' kinds, "lines"
-- for its line calls and, for one registered for every kind, every number in
-- Enum.TooltipDataType, every kind another addon registered for and every kind
-- captured.
local function Keys(owner)
    local set, every = {}, false
    for _, entry in ipairs(registrations) do
        if entry.owner == owner then
            if entry.func ~= "AddTooltipPostCall" then
                set[LINES] = true
            elseif entry.all then
                every = true
            else
                set[entry.kind] = true
            end
        end
    end
    if every then
        local types = type(Enum) == "table" and Enum.TooltipDataType
        if type(types) == "table" then
            pcall(function()
                for _, value in pairs(types) do
                    if type(value) == "number" then
                        set[value] = true
                    end
                end
            end)
        end
        for _, entry in ipairs(registrations) do
            if entry.func == "AddTooltipPostCall" and not entry.all then
                set[entry.kind] = true
            end
        end
        for kind in pairs(captures) do
            set[kind] = true
        end
    end
    return set
end

-- Skips all of `owner`'s callbacks from the next tooltip when `isOff`; runs all of them
-- otherwise, each kind switched on again too.
local function SetOff(owner, isOff)
    off[owner] = isOff and true or nil
    if not isOff then
        offKinds[owner] = nil
    end
    Refresh()
end
ns.SetOff = SetOff

-- Skips `owner`'s callbacks of kind `key` from the next tooltip when `isOff`, runs them
-- otherwise. Switching one kind on for an owner wholly off leaves its other kinds
-- (Keys) off, one by one.
function ns.SetKindOff(owner, key, isOff)
    ns.SetRule(owner, key, isOff and true or nil)
end

-- Runs every addon's callbacks again, of every kind and with no key, and shows every
-- hidden line, from the next tooltip. Lines waiting for a key, and the orders, stay.
function ns.AllOn()
    for _, map in ipairs({ off, offKinds }) do
        for owner in pairs(map) do
            map[owner] = nil
        end
    end
    for owner, labels in pairs(hidden) do
        for label, rule in pairs(type(labels) == "table" and labels or {}) do
            if rule == true then
                labels[label] = nil
            end
        end
        if type(labels) ~= "table" or next(labels) == nil then
            hidden[owner] = nil
        end
    end
    Refresh()
end

-- The label of a line whose shown texts are `left` and `right`, or nil (above).
ns.LineLabel, ns.LabelAt = LineLabel, LabelAt

-- Whether `owner`'s line labelled `label` is hidden.
function ns.IsLineHidden(owner, label)
    local labels = hidden[owner]
    return type(labels) == "table" and labels[label] == true
end

-- Hides `owner`'s lines labelled `label` from the next tooltip when `isHidden`, shows
-- them otherwise (SetLineRule with true or nil).
function ns.SetLineHidden(owner, label, isHidden)
    ns.SetLineRule(owner, label, isHidden and true or nil)
end

-- How many lines are hidden, of every owner.
function ns.HiddenCount()
    local count = 0
    for _, labels in pairs(hidden) do
        if type(labels) == "table" then
            for _, isHidden in pairs(labels) do
                if isHidden == true then
                    count = count + 1
                end
            end
        end
    end
    return count
end

-- Switches the owner `folder` names, in any case, among Owners(): skipped from
-- the next tooltip when `isOff`, run again otherwise. Returns the owner as
-- registered, or nil when no owner has that name.
function ns.Switch(folder, isOff)
    folder = folder:lower()
    for _, owner in ipairs(Owners()) do
        if owner:lower() == folder then
            SetOff(owner, isOff)
            return owner
        end
    end
end

-- Reads the main tooltips' lines into captures while `on`; stops, and forgets the
-- last tooltip seen (the captures stay), otherwise.
function ns.SetCapturing(on)
    capturing = on and true or false
    if not capturing then
        last = {}
    end
end

-- The captures of kind `kind`, newest first (an empty list when none).
function ns.Captures(kind)
    return captures[kind] or {}
end

-- Every kind with a capture.
function ns.CaptureKinds()
    local list = {}
    for kind in pairs(captures) do
        list[#list + 1] = kind
    end
    return list
end

-- A number that grows with each change to the captures.
function ns.CaptureVersion()
    return version
end

-- Rules, order and tidying ------------------------------------------------------

ns.KEYS = KEYS

-- The rule of `owner`'s callbacks: of kind `kind`, its own (not merged with the
-- whole addon's); with no `kind`, the whole addon's. Nil (always run), true (never)
-- or a key name (KEYS: its lines shown only while that key is held).
function ns.Rule(owner, kind)
    if kind == nil then
        return Valid(off[owner])
    end
    local kinds = offKinds[owner]
    return type(kinds) == "table" and Valid(kinds[kind]) or nil
end

-- Sets that rule from the next tooltip (`rule` as Rule gives it; anything else is
-- nil). The line calls' kind, "lines", has no key rule: one is stored as true.
-- Setting the whole addon's rule to nil clears its kinds' rules too (as SetOff);
-- setting a kind's rule on an addon wholly off (true) turns that into its other
-- kinds, off one by one (as SetKindOff).
function ns.SetRule(owner, kind, rule)
    if type(owner) ~= "string" then
        return
    end
    rule = Valid(rule)
    if kind == nil then
        off[owner] = rule
        if rule == nil then
            offKinds[owner] = nil
        end
    else
        if kind == LINES and rule ~= nil then
            rule = true
        end
        if off[owner] == true then
            if rule == true then
                return Refresh()
            end
            off[owner] = nil
            offKinds[owner] = Keys(owner)
        end
        local kinds = type(offKinds[owner]) == "table" and offKinds[owner] or {}
        kinds[kind] = rule
        offKinds[owner] = next(kinds) ~= nil and kinds or nil
    end
    Refresh()
end

-- The rule of `owner`'s lines labelled `label`: nil, true or a key name.
function ns.LineRule(owner, label)
    local labels = hidden[owner]
    return type(labels) == "table" and Valid(labels[label]) or nil
end

-- Sets it from the next tooltip. A label that is not a non-empty string changes
-- nothing.
local function SetLineRule(owner, label, rule)
    if type(owner) ~= "string" or type(label) ~= "string" or label == "" then
        return
    end
    local labels = type(hidden[owner]) == "table" and hidden[owner] or {}
    labels[label] = Valid(rule)
    hidden[owner] = next(labels) ~= nil and labels or nil
    Refresh()
end
ns.SetLineRule = SetLineRule

-- How many rules wait for a key: lines, addons and addons' kinds.
function ns.KeyCount()
    local count = 0
    for _, map in ipairs({ hidden, offKinds }) do
        for _, rules in pairs(map) do
            if type(rules) == "table" then
                for _, rule in pairs(rules) do
                    if type(Valid(rule)) == "string" then
                        count = count + 1
                    end
                end
            end
        end
    end
    for _, rule in pairs(off) do
        if type(Valid(rule)) == "string" then
            count = count + 1
        end
    end
    return count
end

-- Every rule that waits for a key, { { owner, kind, label, rule }, ... }: kind nil for
-- the whole addon's, label set for a line's; sorted by owner, then the whole addon's,
-- the kinds' (numbers first), the lines'.
function ns.KeyRules()
    local list = {}
    local function Add(owner, kind, label, rule)
        rule = Valid(rule)
        if type(owner) == "string" and type(rule) == "string" then
            list[#list + 1] = { owner = owner, kind = kind, label = label, rule = rule }
        end
    end
    for owner, rule in pairs(off) do
        Add(owner, nil, nil, rule)
    end
    for owner, kinds in pairs(offKinds) do
        for kind, rule in pairs(type(kinds) == "table" and kinds or {}) do
            Add(owner, kind, nil, rule)
        end
    end
    for owner, labels in pairs(hidden) do
        for label, rule in pairs(type(labels) == "table" and labels or {}) do
            Add(owner, nil, label, rule)
        end
    end
    local function Group(entry)
        return entry.label and 3 or entry.kind ~= nil and 2 or 1
    end
    table.sort(list, function(a, b)
        if a.owner ~= b.owner then
            return ByName(a.owner, b.owner)
        end
        if Group(a) ~= Group(b) then
            return Group(a) < Group(b)
        end
        if a.label then
            return a.label < b.label
        end
        if a.kind ~= nil and type(a.kind) ~= type(b.kind) then
            return type(a.kind) == "number"
        end
        return a.kind ~= nil and a.kind < b.kind
    end)
    return list
end

-- A copy of the addons' order in a tooltip, { folder, ... }.
function ns.OwnerOrder()
    return Copy(ownerOrder)
end

-- Sets it from the next tooltip: `list` of folder names, the first place of each kept.
function ns.SetOwnerOrder(list)
    db.ownerOrder = Distinct(list)
    ownerOrder = db.ownerOrder
    Refresh()
end

-- A copy of the order of `owner`'s lines in its block, { label, ... }.
function ns.LineOrder(owner)
    return Copy(type(lineOrder[owner]) == "table" and lineOrder[owner] or {})
end

-- Sets it from the next tooltip; an empty list removes it.
function ns.SetLineOrder(owner, list)
    if type(owner) ~= "string" then
        return
    end
    list = Distinct(list)
    lineOrder[owner] = #list > 0 and list or nil
    Refresh()
end

-- `capture`'s blocks in the order the tooltip shows them, as Lines.lua orders it. The
-- engine is handed only an owner's block whose callback ran, did not raise and added
-- lines, and takes every line above the first of those for the game's: every block
-- before it stays on top, as it came. From it on, blocks of the owners on the order
-- first, in its order, then every other in the order they came (a raised block's lines
-- count as lines from no callback); a handed block's lines in their order, the others'
-- as they came. When that first block starts at line 1 (no game line, no line before
-- it) the blocks stay as they came, and the lines too unless line 1 stays first in its
-- block (the engine never moves line 1) and has no rule (hidden or behind a key, held
-- or not). Each a shallow copy whose `lines` are in that order. The capture is not
-- changed.
function ns.Arrange(capture)
    local blocks = type(capture) == "table" and type(capture.blocks) == "table" and capture.blocks or {}
    local function LinesOf(block)
        return type(block.lines) == "table" and block.lines or {}
    end
    local function Handed(block)
        return not (block.outside or block.off or block.raised) and type(block.owner) == "string"
            and #LinesOf(block) > 0
    end
    local first = #blocks + 1
    local above = type(capture) == "table" and type(capture.game) == "table" and #capture.game or 0
    for at, block in ipairs(blocks) do
        if Handed(block) then
            first = at
            break
        end
        above = above + #LinesOf(block)
    end
    local orders, ranked = {}, Natural(#blocks)
    for at, block in ipairs(blocks) do
        orders[at] = Handed(block) and LineOrderOf(block.owner, LinesOf(block), function(line) return line.label end)
            or Natural(#LinesOf(block))
    end
    if first <= #blocks and above == 0 then
        local block = blocks[first]
        if orders[first][1] ~= 1 or LineRuleOf(block.owner, LinesOf(block)[1].label, block.keyed) ~= nil then
            for at, block in ipairs(blocks) do
                orders[at] = Natural(#LinesOf(block))
            end
        end
    elseif first <= #blocks then
        local rest = {}
        for at = first, #blocks do
            rest[#rest + 1] = blocks[at]
        end
        for at, index in ipairs(BlockOrder(rest, function(block)
            return not (block.outside or block.raised) and block.owner or nil
        end)) do
            ranked[first - 1 + at] = first - 1 + index
        end
    end
    local list = {}
    for _, at in ipairs(ranked) do
        local block, copy = blocks[at], {}
        for key, value in pairs(block) do
            copy[key] = value
        end
        local lines = LinesOf(block)
        copy.lines = {}
        for _, index in ipairs(orders[at]) do
            copy.lines[#copy.lines + 1] = lines[index]
        end
        list[#list + 1] = copy
    end
    return list
end

-- Whether the tidy option `name` ("duplicates", "blanks" or "hint") is on.
function ns.Tidy(name)
    return Tidy(name)
end

-- Turns it on or off from the next tooltip.
function ns.SetTidy(name, on)
    if TIDY[name] == nil then
        return
    end
    tidy[name] = on and true or false
    Refresh()
end

-- For Lines.lua: a line's rule in its block, what duplicates compare, the orders.
ns.LineRuleOf, ns.LineKey, ns.BlockOrder, ns.LineOrderOf = LineRuleOf, LineKey, BlockOrder, LineOrderOf
