-- TiboTips' windows and /tibotips. Nothing goes to the chat.
--
-- A rule (Core.lua's) is nil (always shown), true (never) or a key name of ns.KEYS
-- (shown only while that key is held). Everywhere here it is drawn three ways: on,
-- off, and behind a key, which is on-coloured in C_DIFF (a switch's knob in the
-- middle, a check box's mark blue) with a small badge naming the key (KeyName).
--
-- The main window (/tibotips), a resizable Kit.Shell: its size the kit's (65% of the
-- room on the screen on both axes, the kit's `auto`, never under WIDTH by HEIGHT, until
-- the player drags its grip, that size remembered), never under MIN_W by MIN_H;
-- Layout lays it out again at each size (the columns' widths and height, the hint's).
--   header   the title, a muted summary (how many addons add to tooltips, how many
--            have something off, how many lines are hidden, how many rules wait for
--            a key), Options (the side panel, below) and Report
--   tabs     one button per kind of tooltip that has owners, each with its count:
--            Items, Units, Spells, World objects (Enum.TooltipDataType's Item, Unit,
--            Spell and Object, else 0, 2, 1 and 4), Other (every other kind, one row
--            per owner and kind) and Game's own lines (owners with line pre- or
--            post-calls). An owner registered for every kind is under every kind.
--   left     LEFT_SHARE of the width: the tab's owners, sorted by title, in a
--            Kit.Scroll (as many rows in view as fit): a stripe in the owner's
--            colour (Core.lua's ns.Color), its icon (its ## IconTexture, else a
--            square of its colour), its ## Title without colour codes (else its
--            folder), a muted line about the breakdown on the right, a key's badge
--            and its switch for this kind. A left click on the switch turns it off,
--            or on when off (ns.SetKindOff; a row behind a key counts as on); a
--            right click on the row or its switch opens the rule menu (below). Off
--            rows dimmed.
--   right    the rest: the tooltip of this kind last captured (Core.lua's captures,
--            newest first; < and > walk the ones kept), drawn as a tooltip up to the
--            column's height, scrolling past it, in the order the tooltip shows
--            (ns.Arrange): the game's own lines in their colours, then a block per
--            owner (a stripe and its name in its colour, a key's badge, then its
--            lines), an owner off as a dimmed "<name> · off", lines from no callback
--            muted, secret text as a placeholder. Each line is its own row object
--            (row.line, row.block). An owner's line with a label has a small check
--            box at its left: a left click hides it, or shows it when hidden (a line
--            behind a key counts as shown); a right click on the box or the line opens
--            the rule menu with Move up and Move down. A hidden line is faint and ruled
--            through; one behind a key dimmer than shown, with its key's badge; a
--            repeated one (Core.lua's `duplicate`) as a hidden one with a "repeated"
--            badge. A line with a label drags up and down inside its block, a block
--            by its heading among the owners' blocks (ns.SetLineOrder,
--            ns.SetOwnerOrder through ns.Reorder); a gold line shows where it drops.
--            The game's lines and the blocks from no callback do not move. With no
--            capture, a line saying how to get one; on Game's own lines, what those
--            addons do. Under it three notes: < and >, right click and dragging, and
--            that a line is known by its exact text.
--   footer   a hint or what a command changed, and All on (ns.AllOn, hidden lines
--            too), clear of the kit's resize grip.
-- While it shows, Core.lua captures (ns.SetCapturing); a child frame's OnUpdate
-- follows a drag every frame and otherwise redraws at most every REDRAW seconds when
-- a capture changed. It is drawn again when shown and when a rule changes.
--
-- The rule menu: built here as the kit's drop-down list is drawn (its own list is not
-- public), above everything, closed by a click outside it. Its rows: Always show,
-- Only while Ctrl / Alt / Shift is held, the left and right keys (two to a row,
-- smaller), Never show, and for a line or a block Move up and Move down. On Game's own
-- lines only Always and Never (a key there is stored as never).
--
-- The options, Kit.SidePanel docked beside the window (the Options button, gold while
-- it shows): a card of check boxes, each with a line saying what it does (signing each
-- addon's lines, hiding repeated lines, merging blank lines, the hint for lines behind
-- a key, the minimap button), then the kit's Look card.
--
-- The report (/tibotips report, and the button), as text to select and copy in the
-- kit's text window (Kit.TextWindow): one line per addon (on, off or partly off, how
-- many it registered and of which kinds), how many no addon could be named for, how
-- many the game registered, each registration function's wrap, the addons loaded
-- before, the rules that wait for a key, both orders and the tidy options. A wrong
-- command shows it under the usage.
--
-- Each window is built when first shown, after any switch is made: a failure here
-- leaves Core.lua's wrapping and the switch alone.
-- License: GPL-3.0-or-later.
local _, ns = ...
local Kit = TiboKit
local L = ns.L

local ICON = "Interface\\Icons\\INV_Misc_Note_01"
ns.ICON = ICON -- (Minimap.lua's button too)
-- The main window's base size, its least (the kit's resize bounds) and its most
-- (the kit keeps it within the screen too).
local WIDTH, HEIGHT = 860, 560
local MIN_W, MIN_H = 860, 520
local MAX_W, MAX_H = 4000, 3000
local PAD, GAP = 14, 12
local LEFT_SHARE = 0.45 -- of the room between the pads: the list's column, its scroll bar included
local BAR = 10 -- room for a scroll bar: 4 apart, 6 wide
local GRIP = 28 -- the footer's right end, clear of the kit's resize grip
local TABS_Y = Kit.HEADER + 10
local TITLE_Y = TABS_Y + 24 + 14 -- the columns' titles
local BODY_Y = TITLE_Y + 20
local FOOT = Kit.FOOTER_TALL
local HINT_H = 84 -- under the tooltip panel: its three notes, the last two up to two lines each
local CHECK_W = 18 -- a line's check box and the room after it
local ROW_H, ROW_GAP = 40, 4
local TIP_PAD = 10
local TIP_MIN = 120 -- the panel's least height, with nothing in it
local INDENT = 10 -- a block's lines, past its stripe
local HEADING = 16 -- a block's heading
local DRAG_START = 4 -- how far the cursor moves before a press becomes a drag
local SIDE_W = 320 -- the options panel
local MENU_ROW, MENU_MINOR, MENU_W = 22, 18, 150
-- A list row's and a breakdown line's widths at the window's size (Layout's).
local rowW, lineW = 1, 1
local REDRAW = 0.25
local DIM = 0.45
local KEYED = 0.6 -- a line behind a key, beside a shown one
local SHORT = { AddTooltipPostCall = "TooltipPostCall", AddLinePreCall = "LinePreCall",
    AddLinePostCall = "LinePostCall" }
-- Core.lua's fixed probe values, as the player reads them.
local SAID = { wrapped = L["wrapped"], missing = L["missing"],
    ["no TooltipDataProcessor"] = L["no TooltipDataProcessor"] }
local HINT = L["Changes apply from the next tooltip."]

-- The keys a rule can wait for (Core.lua's ns.KEYS), as the player reads them; the
-- three either-side ones first in the menu, the others after, smaller.
local KEY_NAMES = { CTRL = L["Ctrl"], ALT = L["Alt"], SHIFT = L["Shift"], LCTRL = L["Left Ctrl"],
    RCTRL = L["Right Ctrl"], LALT = L["Left Alt"], RALT = L["Right Alt"], LSHIFT = L["Left Shift"],
    RSHIFT = L["Right Shift"] }
local MAIN_KEYS = { "CTRL", "ALT", "SHIFT" }
local SIDE_KEYS = { "LCTRL", "RCTRL", "LALT", "RALT", "LSHIFT", "RSHIFT" }

-- A key's short name, for the badges, the menu, the report and Lines.lua's hint.
local function KeyName(key)
    return KEY_NAMES[key] or tostring(key)
end
ns.KeyName = KeyName

-- The tabs, in order: `kind` the Enum.TooltipDataType name and the number without it;
-- `tab` its button, `list` the left column's title, `shown` the right one's, `empty`
-- what the panel says with no capture.
local MAIN = {
    { id = "Item", fallback = 0, tab = L["Items"], list = L["Addons that add to item tooltips"],
        shown = L["Last item you hovered: who added what"],
        empty = L["Hover an item with this window open and it shows here."] },
    { id = "Unit", fallback = 2, tab = L["Units"], list = L["Addons that add to unit tooltips"],
        shown = L["Last unit you hovered: who added what"],
        empty = L["Hover a player or a creature with this window open and it shows here."] },
    { id = "Spell", fallback = 1, tab = L["Spells"], list = L["Addons that add to spell tooltips"],
        shown = L["Last spell you hovered: who added what"],
        empty = L["Hover a spell with this window open and it shows here."] },
    { id = "Object", fallback = 4, tab = L["World objects"], list = L["Addons that add to world object tooltips"],
        shown = L["Last world object you hovered: who added what"],
        empty = L["Hover a chest, a herb or a mailbox with this window open and it shows here."] },
}
local OTHER = { id = "Other", tab = L["Other"], list = L["Addons that add to other tooltips"],
    shown = L["Last other tooltip you saw: who added what"],
    empty = L["Open any other tooltip (a currency, a mount...) with this window open and it shows here."] }
local LINES = { id = "Lines", tab = L["Game's own lines"], list = L["Addons that change the game's own lines"],
    shown = L["What these addons do"],
    about = L["These addons change or hide lines the game itself writes, on any kind of tooltip, as it is built."
        .. " Switched off, the game's own lines come back from the next tooltip. Which lines each one changes"
        .. " cannot be shown here."] }
local ORDER = { MAIN[1], MAIN[2], MAIN[3], MAIN[4], OTHER, LINES }

-- Order -------------------------------------------------------------------------

-- Where `moved` lands in a kept order (ns.OwnerOrder, or one owner's ns.LineOrder).
-- `order`: the list kept; `shown`: the keys of the tooltip in view, in the order it
-- shows them (each once); `moved` is dropped before `before` among them (nil: after
-- the last). Returns the new list kept: `shown` in its new order, as one run where its
-- first key stood in `order` (at the end when none of them is there), the keys of
-- `order` not on this tooltip kept around it in their order. `order` unchanged (a
-- copy) when `moved` is not shown. A pure function: ask it without a mouse.
local function Reorder(order, shown, moved, before)
    local onTip, at = {}, nil
    for _, key in ipairs(shown) do
        onTip[key] = true
    end
    local result = {}
    if not onTip[moved] or moved == before then
        for index, key in ipairs(order) do
            result[index] = key
        end
        return result
    end
    local run = {}
    for _, key in ipairs(shown) do
        if key == before then
            run[#run + 1] = moved
        end
        if key ~= moved then
            run[#run + 1] = key
        end
    end
    if before == nil or not onTip[before] then
        run[#run + 1] = moved
    end
    local seen = {}
    for _, key in ipairs(order) do
        if onTip[key] then
            if not at then
                at = #result + 1
                for _, item in ipairs(run) do
                    result[#result + 1] = item
                    seen[item] = true
                end
            end
        elseif not seen[key] then
            seen[key] = true
            result[#result + 1] = key
        end
    end
    if not at then
        for _, item in ipairs(run) do
            if not seen[item] then
                seen[item] = true
                result[#result + 1] = item
            end
        end
    end
    return result
end
ns.Reorder = Reorder

-- The slot a drag at `offset` (pixels down from the content's top) drops before:
-- `slots` { { key, top, bottom }, ... } in order, top to bottom; the first whose middle
-- is below the cursor, else #slots + 1 (after the last).
local function DropIndex(slots, offset)
    for index, slot in ipairs(slots) do
        if offset < (slot.top + slot.bottom) / 2 then
            return index
        end
    end
    return #slots + 1
end
ns.DropIndex = DropIndex

-- `key`'s neighbour to drop before for a move of one place, `step` -1 (up) or 1
-- (down), in `list`; ok is false when it cannot move that way.
local function Neighbour(list, key, step)
    for index, item in ipairs(list) do
        if item == key then
            if step < 0 then
                return index > 1, list[index - 1]
            end
            return index < #list, list[index + 2]
        end
    end
    return false
end

-- The labels of an arranged block's lines, each once, in order.
local function LabelsOf(block)
    local list, seen = {}, {}
    for _, line in ipairs(block and block.lines or {}) do
        if line.label and not seen[line.label] then
            seen[line.label] = true
            list[#list + 1] = line.label
        end
    end
    return list
end

-- The owners of arranged blocks (ns.Arrange's) the breakdown draws (off, or with lines),
-- each once, in order; none from no callback.
local function OwnersOf(blocks)
    local list, seen = {}, {}
    for _, block in ipairs(blocks or {}) do
        local drawn = block.off or (block.lines and block.lines[1])
        if drawn and not block.outside and block.owner and not seen[block.owner] then
            seen[block.owner] = true
            list[#list + 1] = block.owner
        end
    end
    return list
end

-- The rule `owner`'s callbacks of kind `key` run under, as Core.lua reads it: never
-- when the whole addon's or the kind's rule is; else the kind's own, else the whole
-- addon's; the game's own lines (ns.LINES) only on or off.
local function RowRule(owner, key)
    local whole = ns.Rule(owner)
    if whole == true then
        return true
    end
    local own = ns.Rule(owner, key)
    if key == ns.LINES then
        return own == true or nil
    end
    if own ~= nil then
        return own
    end
    return whole
end

-- The report ----------------------------------------------------------------------

-- A wrap status or a "not read" reason as the player reads it: the reason after
-- "failed: " or "not read: " is the game's or Lua's, kept as given.
local function Said(value)
    local why = value:match("^failed: (.*)$")
    if why then
        return L["failed: %s"]:format(why)
    end
    why = value:match("^not read: (.*)$")
    if why then
        return L["not read: %s"]:format(why)
    end
    return SAID[value] or value
end

-- A tooltip kind as the player reads it: "every tooltip" for a registration for every
-- kind (`all`), the name Enum.TooltipDataType gives it, else as given. (Core.lua keeps
-- a kind that is not a number as its tostring.)
local function KindName(kind, all)
    if all then
        return L["every tooltip"]
    end
    local types = type(Enum) == "table" and Enum.TooltipDataType
    if type(types) == "table" then
        for name, value in pairs(types) do
            if value == kind and type(name) == "string" then
                return name
            end
        end
    end
    return tostring(kind)
end

local function OnOff(on)
    return on and L["on"] or L["off"]
end

-- The report's rules, orders and tidy options, appended to `lines`.
local function ReportRules(lines)
    lines[#lines + 1] = ""
    local rules = type(ns.KeyRules) == "function" and ns.KeyRules() or {}
    for _, entry in ipairs(rules) do
        local key = KeyName(entry.rule)
        if entry.label then
            lines[#lines + 1] = L["Behind a key: %s, the line \"%s\", only while %s is held."]:format(entry.owner,
                entry.label, key)
        elseif entry.kind == nil then
            lines[#lines + 1] = L["Behind a key: %s, every kind, only while %s is held."]:format(entry.owner, key)
        else
            lines[#lines + 1] = L["Behind a key: %s, %s, only while %s is held."]:format(entry.owner,
                KindName(entry.kind), key)
        end
    end
    if #rules == 0 then
        lines[#lines + 1] = L["No rule waits for a key."]
    end
    local owners = ns.OwnerOrder()
    lines[#lines + 1] = #owners > 0 and L["Addons' order in tooltips: %s."]:format(table.concat(owners, ", "))
        or L["Addons' order in tooltips: as they come."]
    for _, owner in ipairs(ns.Owners()) do
        local order = ns.LineOrder(owner)
        if #order > 0 then
            lines[#lines + 1] = L["Order of %s's lines: %s."]:format(owner, table.concat(order, " | "))
        end
    end
    lines[#lines + 1] = L["Hide repeated lines: %s."]:format(OnOff(ns.Tidy("duplicates")))
    lines[#lines + 1] = L["Merge blank lines: %s."]:format(OnOff(ns.Tidy("blanks")))
    lines[#lines + 1] = L["Hint for lines behind a key: %s."]:format(OnOff(ns.Tidy("hint")))
end

-- The report's text, one line per fact.
local function Report()
    local probe, owners, lines = ns.Probe(), ns.Owners(), {}
    for _, owner in ipairs(owners) do
        local count, kinds, listed = 0, {}, {}
        for _, entry in ipairs(probe.registrations) do
            if entry.owner == owner then
                count = count + 1
                local kind = SHORT[entry.func] .. "(" .. tostring(entry.kind) .. ")"
                if not listed[kind] then
                    listed[kind] = true
                    kinds[#kinds + 1] = kind
                end
            end
        end
        local isOff, partly = ns.IsOff(owner), ns.OffKinds(owner)
        for index, key in ipairs(partly) do
            partly[index] = tostring(key)
        end
        if count == 0 then
            lines[#lines + 1] = (isOff and L["%s, off, nothing registered this session."]
                or L["%s, on, nothing registered this session."]):format(owner)
        elseif not isOff and partly[1] then
            lines[#lines + 1] = L["%s, partly off (%s), %d registered: %s."]:format(owner,
                table.concat(partly, ", "), count, table.concat(kinds, ", "))
        else
            lines[#lines + 1] = (isOff and L["%s, off, %d registered: %s."] or L["%s, on, %d registered: %s."])
                :format(owner, count, table.concat(kinds, ", "))
        end
    end
    if #owners == 0 then
        lines[#lines + 1] = L["No addon has registered a tooltip callback."]
    end
    lines[#lines + 1] = ""
    local unnamed = 0
    for _, entry in ipairs(probe.registrations) do
        if entry.owner == ns.UNNAMED then
            unnamed = unnamed + 1
        end
    end
    if unnamed > 0 then
        lines[#lines + 1] = L["%d registered by no addon that could be named, left untouched (TiboTipsDB.probe after a"
            .. " /reload)."]:format(unnamed)
    end
    lines[#lines + 1] = L["%d registered by the game, left untouched."]:format(probe.game)
    lines[#lines + 1] = ""
    for _, name in ipairs(ns.FUNCTIONS) do
        lines[#lines + 1] = name .. ": " .. Said(probe.wrap[name])
    end
    local before = probe.loadedBefore
    if type(before) == "table" then
        before = #before > 0 and table.concat(before, ", ") or L["none"]
    else
        before = Said(before)
    end
    lines[#lines + 1] = L["Addons loaded before this one: %s."]:format(before)
    ReportRules(lines)
    return table.concat(lines, "\n")
end

-- The report's window ----------------------------------------------------------

local reportWindow

-- Opens the report's window, or refreshes it when open, `status` (if any) its first
-- line. That the text copies and pastes whole: Seen in game (2026-12-20). Whether a
-- window open behind another comes to the front (no Raise: it is not on the mock's
-- list; the kit's DIALOG strata and toplevel are all there is): Not tested in game.
local function ShowReport(status)
    reportWindow = reportWindow or Kit.TextWindow("TiboTipsReportFrame", { width = 640, height = 420,
        title = "TiboTips", icon = ICON })
    local text = Report()
    if status then
        text = status .. "\n\n" .. text
    end
    reportWindow:ShowText(text, nil, L["All of the text is selected: press Ctrl+C (Cmd+C on macOS) to copy it."])
end

-- What the window shows ---------------------------------------------------------

-- The number of main tab `def`'s kind on this client.
local function KindOf(def)
    local types = type(Enum) == "table" and Enum.TooltipDataType
    local kind = type(types) == "table" and types[def.id]
    return type(kind) == "number" and kind or def.fallback
end

local function Meta(owner, field)
    local Read = C_AddOns and C_AddOns.GetAddOnMetadata
    if type(Read) ~= "function" then
        return
    end
    local ok, value = pcall(Read, owner, field)
    if ok and not (type(issecretvalue) == "function" and issecretvalue(value)) then
        return value
    end
end

-- `owner`'s ## Title, without colour codes or icons; its folder when it has none.
-- That GetAddOnMetadata answers for a folder found on the call stack: Not tested in game.
local titles = {}
local function Title(owner)
    if titles[owner] then
        return titles[owner]
    end
    local title = Meta(owner, "Title")
    if type(title) == "string" then
        title = title:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", ""):gsub("|A.-|a", "")
        title = title:match("^%s*(.-)%s*$")
    end
    if type(title) ~= "string" or title == "" then
        title = owner
    end
    titles[owner] = title
    return title
end

-- `owner`'s ## IconTexture, a path or a file number, or nil. That the field reads on
-- this client: called so by an installed addon (seen in its code); not tested in game.
local function Icon(owner)
    local icon = Meta(owner, "IconTexture")
    if (type(icon) == "string" and icon ~= "") or type(icon) == "number" then
        return icon
    end
end

local function ByTitle(a, b)
    local ta, tb = Title(a.owner):lower(), Title(b.owner):lower()
    if ta ~= tb then
        return ta < tb
    end
    return a.owner < b.owner
end

-- What each owner registered this session: by[owner] = { kinds = { [kind] = true },
-- all = true for every kind, lines = true for line calls }.
local function Registered()
    local by = {}
    for _, entry in ipairs(ns.Probe().registrations) do
        local owner = entry.owner
        if owner ~= ns.UNNAMED then
            local info = by[owner] or { kinds = {} }
            by[owner] = info
            if entry.func ~= "AddTooltipPostCall" then
                info.lines = true
            elseif entry.all then
                info.all = true
            else
                info.kinds[entry.kind] = true
            end
        end
    end
    return by
end

-- What `owner` adds to, in words, from `info` (Registered's).
local function Summary(info)
    local kinds = {}
    if info.all then
        kinds[1] = L["every tooltip"]
    end
    for kind in pairs(info.kinds) do
        kinds[#kinds + 1] = KindName(kind)
    end
    table.sort(kinds)
    if #kinds > 0 then
        local list = table.concat(kinds, ", ")
        return info.lines and L["Adds to %s, and changes the game's own lines"]:format(list)
            or L["Adds to %s"]:format(list)
    end
    return L["Changes the game's own lines"]
end

-- The tabs that have owners, in order: { def, kind (a main tab's), kinds (Other's),
-- rows = { { owner, key }, ... }, count = owners }.
local function Tabs(by)
    local tabs, main = {}, {}
    for _, def in ipairs(MAIN) do
        local kind = KindOf(def)
        main[kind] = true
        local rows = {}
        for owner, info in pairs(by) do
            if info.all or info.kinds[kind] then
                rows[#rows + 1] = { owner = owner, key = kind }
            end
        end
        table.sort(rows, ByTitle)
        if rows[1] then
            tabs[#tabs + 1] = { def = def, kind = kind, rows = rows, count = #rows }
        end
    end
    local kinds, seen, every = {}, {}, false
    local function Add(kind)
        if kind ~= nil and not main[kind] and not seen[kind] then
            seen[kind] = true
            kinds[#kinds + 1] = kind
        end
    end
    for _, info in pairs(by) do
        every = every or info.all
        for kind in pairs(info.kinds) do
            Add(kind)
        end
    end
    if every then
        for _, kind in ipairs(ns.CaptureKinds()) do
            Add(kind)
        end
    end
    table.sort(kinds, function(a, b)
        if type(a) ~= type(b) then
            return type(a) == "number"
        end
        return a < b
    end)
    local rows, owners, count = {}, {}, 0
    for _, kind in ipairs(kinds) do
        local group = {}
        for owner, info in pairs(by) do
            if info.all or info.kinds[kind] then
                group[#group + 1] = { owner = owner, key = kind, kindName = KindName(kind) }
                if not owners[owner] then
                    owners[owner], count = true, count + 1
                end
            end
        end
        table.sort(group, ByTitle)
        for _, row in ipairs(group) do
            rows[#rows + 1] = row
        end
    end
    if rows[1] then
        tabs[#tabs + 1] = { def = OTHER, kinds = kinds, rows = rows, count = count }
    end
    rows = {}
    for owner, info in pairs(by) do
        if info.lines then
            rows[#rows + 1] = { owner = owner, key = ns.LINES }
        end
    end
    table.sort(rows, ByTitle)
    if rows[1] then
        tabs[#tabs + 1] = { def = LINES, rows = rows, count = #rows }
    end
    return tabs
end

-- The captures tab `tab` walks, newest first: its kind's, or for Other every other
-- kind's, merged; none on Game's own lines.
local function TabCaptures(tab)
    if tab.def == LINES then
        return {}
    elseif tab.def ~= OTHER then
        return ns.Captures(tab.kind)
    end
    local list = {}
    for _, kind in ipairs(tab.kinds) do
        for _, capture in ipairs(ns.Captures(kind)) do
            list[#list + 1] = capture
        end
    end
    table.sort(list, function(a, b) return a.seq > b.seq end)
    for index = #list, 9, -1 do
        list[index] = nil
    end
    return list
end

-- How a line of `owner`'s block in a tooltip of kind `kind` is drawn now: "hidden"
-- (its rule never), "repeated" (Core.lua found it repeats an earlier line, and Hide
-- repeated lines is on), "keyed" with the key and whether the key is the line's own
-- (not its block's), or "shown". A line's own rule beats its block's.
local function LineState(owner, kind, line)
    local rule = line.label and ns.LineRule(owner, line.label)
    local own = rule ~= nil
    if rule == nil then
        local block = RowRule(owner, kind)
        rule = type(block) == "string" and block or nil
    end
    if rule == true then
        return "hidden"
    elseif line.duplicate and ns.Tidy("duplicates") then
        return "repeated"
    elseif rule then
        return "keyed", rule, own
    end
    return "shown"
end

-- The muted line of `row` (Tabs') about `capture` (or none).
local function Detail(row, capture, by)
    if row.key == ns.LINES then
        return ns.IsOff(row.owner, row.key) and L["Off"] or L["Changes or hides the game's own lines"]
    end
    local text
    local rule = RowRule(row.owner, row.key)
    if rule == true then
        text = L["Off"]
    elseif not capture then
        text = by[row.owner].all and L["On every kind of tooltip"] or L["Nothing hovered yet"]
    elseif capture.kind == row.key then
        local found, wasOff, count, dropped, repeated, keyed = false, false, 0, 0, 0, {}
        for _, block in ipairs(capture.blocks) do
            if block.owner == row.owner and not block.outside then
                found = true
                wasOff = wasOff or block.off
                for _, line in ipairs(block.lines or {}) do
                    local state, key = LineState(row.owner, row.key, line)
                    if state == "hidden" then
                        dropped = dropped + 1
                    elseif state == "repeated" then
                        repeated = repeated + 1
                    elseif state == "keyed" then
                        keyed[key] = (keyed[key] or 0) + 1
                    else
                        count = count + 1
                    end
                end
            end
        end
        local hasKeyed = next(keyed) ~= nil
        if not found then
            text = L["Not on this tooltip"]
        elseif count + dropped + repeated > 0 or hasKeyed then
            text = count == 1 and L["1 line on this tooltip"] or L["%d lines on this tooltip"]:format(count)
            if dropped > 0 then
                text = text .. " · " .. (dropped == 1 and L["1 hidden"] or L["%d hidden"]:format(dropped))
            end
            if repeated > 0 then
                text = text .. " · " .. (repeated == 1 and L["1 repeated"] or L["%d repeated"]:format(repeated))
            end
            for _, key in ipairs(ns.KEYS) do
                if keyed[key] then
                    text = text .. " · " .. L["%d with %s"]:format(keyed[key], KeyName(key))
                end
            end
        elseif wasOff then
            text = L["Off when this tooltip was shown"]
        else
            text = L["Nothing on this tooltip"]
        end
    end
    if row.kindName then
        return text and (row.kindName .. " · " .. text) or row.kindName
    end
    return text or ""
end

-- The main window ------------------------------------------------------------------

local window
local selected -- the tab shown: its def's id
local pinned = {} -- [tab id] = the capture in view when not the newest
local seen = -1 -- the capture version last drawn
local drag -- the drag under way (BeginDrag)
local Refresh, Arranged

local function Paint(text, color)
    text:SetTextColor(color[1], color[2], color[3])
end

-- A small badge: a key's name (C_DIFF) or "repeated" (C_FAINT), boxed.
local function Badge(parent)
    local badge = CreateFrame("Frame", nil, parent)
    badge:SetSize(30, 14)
    Kit.Skin(badge, Kit.C_CONTROL, Kit.C_DIFF)
    badge.text = Kit.Text(badge, "GameFontHighlightSmall", Kit.C_DIFF, 10)
    badge.text:SetPoint("CENTER", 0, 0)
    badge.text:SetWordWrap(false)
    badge:Hide()
    return badge
end

-- Shows `badge` with `text` in `color`; returns its width.
local function SetBadge(badge, text, color)
    badge.text:SetText(text)
    Paint(badge.text, color)
    Kit.SetSkin(badge, Kit.C_CONTROL, color)
    local width = math.floor((badge.text:GetStringWidth() or 24) + 10 + 0.5)
    badge:SetWidth(width)
    badge:Show()
    return width
end

-- Draws a kit switch or check box as behind a key (dark theme: knob in the middle or
-- mark in C_DIFF; classic: on, the badge beside it saying the rest).
local function PaintKeyed(control, isSwitch)
    control:SetOn(true)
    if control.look then
        return
    end
    if isSwitch then
        control.knob:ClearAllPoints()
        control.knob:SetPoint("CENTER")
        Kit.SetSkin(control, Kit.C_CONTROL, Kit.C_DIFF)
        Kit.Color(control.knob, Kit.C_DIFF)
    else
        Kit.SetSkin(control.box, Kit.C_CONTROL, Kit.C_DIFF)
        Kit.Color(control.mark, Kit.C_DIFF)
    end
end

-- Lets `button` (a kit switch or check box, or a row) take right clicks too, where the
-- game has RegisterForClicks (on the mock's list).
local function BothButtons(button)
    if button.RegisterForClicks then
        button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    end
end

-- The rule menu -------------------------------------------------------------------

local menu, catcher

local function CloseMenu()
    if menu then
        menu:Hide()
        catcher:Hide()
        menu.items = nil
    end
end

local function MenuRow(index)
    local row = menu.rows[index]
    if not row then
        row = CreateFrame("Button", nil, menu)
        row:SetHeight(MENU_ROW)
        row.hover = row:CreateTexture(nil, "BACKGROUND")
        row.hover:SetAllPoints()
        if menu.look then
            Kit.Light(row.hover)
        else
            Kit.Color(row.hover, Kit.C_HOVER)
        end
        row.hover:Hide()
        row.mark = row:CreateTexture(nil, "ARTWORK")
        Kit.Color(row.mark, Kit.C_GOLD)
        row.mark:SetPoint("TOPLEFT", 0, -3)
        row.mark:SetPoint("BOTTOMLEFT", 0, 3)
        row.mark:SetWidth(2)
        row.text = Kit.Text(row)
        row.text:SetPoint("LEFT", 10, 0)
        row.text:SetPoint("RIGHT", -6, 0)
        row.text:SetJustifyH("LEFT")
        row.text:SetWordWrap(false)
        row:SetScript("OnEnter", function(self)
            if self.item and self.item.pick and not self.item.disabled then
                self.hover:Show()
            end
        end)
        row:SetScript("OnLeave", function(self) self.hover:Hide() end)
        row:SetScript("OnClick", function(self)
            local item = self.item
            CloseMenu()
            if item and item.pick and not item.disabled then
                item.pick()
            end
        end)
        menu.rows[index] = row
    end
    return row
end

-- Opens the menu under `anchor` (`x` in from its left): `title` muted on top, then
-- `items` { { text, pick = function, current, disabled, minor (two to a row, small),
-- caption (a small muted line), rule (a line above it) }, ... }. A pick runs after the
-- menu closes; each one holds what it changes, not the row it came from (rows are
-- drawn again).
local function OpenMenu(anchor, x, title, items)
    if not menu then
        catcher = CreateFrame("Button", nil, UIParent)
        catcher:SetFrameStrata("FULLSCREEN")
        catcher:SetAllPoints(UIParent)
        BothButtons(catcher)
        catcher:SetScript("OnClick", CloseMenu)
        catcher:Hide()
        menu = CreateFrame("Frame", "TiboTipsMenu", UIParent)
        menu:SetFrameStrata("FULLSCREEN_DIALOG")
        menu:SetClampedToScreen(true)
        menu:EnableMouse(true)
        if Kit.Theme() == "classic" then
            Kit.Framed(menu, "tooltip", Kit.C_HEADER)
        else
            Kit.Skin(menu, Kit.C_HEADER, Kit.C_EDGE_STRONG)
            Kit.Shadow(menu, 4)
        end
        menu.title = Kit.Text(menu, "GameFontNormalSmall", Kit.C_MUTED)
        menu.title:SetJustifyH("LEFT")
        menu.title:SetWordWrap(false)
        menu.rules = {}
        menu.rows = {}
        if window then
            window.menu = menu
        end
    end
    menu.items = items
    -- (the menu hangs from UIParent: follow a window that has its own scale)
    menu:SetScale((anchor:GetEffectiveScale() or 1) / (UIParent:GetEffectiveScale() or 1))
    local side, top = menu.look and 5 or 1, menu.look and 6 or 4
    menu.title:SetText(title or "")
    local width = math.max(MENU_W, math.min(260, (menu.title:GetStringWidth() or 60) + 20))
    -- The widest text sets the width: a minor one counts twice, two share a row.
    for index, item in ipairs(items) do
        local row = MenuRow(index)
        row.text:SetText(item.text)
        local textWidth = (row.text:GetStringWidth() or 60) + 22
        width = math.max(width, item.minor and 2 * textWidth or textWidth)
    end
    width = width + 2 * side
    local y, ruleIndex, half = top, 0, nil
    if title then
        menu.title:ClearAllPoints()
        menu.title:SetPoint("TOPLEFT", side + 10, -(y + 5))
        menu.title:SetPoint("TOPRIGHT", -(side + 10), -(y + 5))
        menu.title:Show()
        y = y + 20
    else
        menu.title:Hide()
    end
    for index, item in ipairs(items) do
        local row = MenuRow(index)
        row.item = item
        if item.rule then
            ruleIndex = ruleIndex + 1
            local rule = menu.rules[ruleIndex]
            if not rule then
                rule = menu:CreateTexture(nil, "ARTWORK")
                rule:SetHeight(1)
                Kit.Color(rule, Kit.C_EDGE)
                menu.rules[ruleIndex] = rule
            end
            rule:ClearAllPoints()
            rule:SetPoint("TOPLEFT", side + 6, -(y + 3))
            rule:SetPoint("TOPRIGHT", -(side + 6), -(y + 3))
            rule:Show()
            y = y + 7
            half = nil
        end
        local small = item.minor or item.caption
        local height = small and MENU_MINOR or MENU_ROW
        local path, _, flags = row.text:GetFont()
        if path then
            row.text:SetFont(path, small and 10 or 12, flags or "")
        end
        local color = item.disabled and Kit.C_FAINT or item.caption and Kit.C_FAINT
            or item.current and Kit.C_GOLD or item.minor and Kit.C_MUTED or Kit.C_TEXT
        Paint(row.text, color)
        row.mark:SetShown(item.current and true or false)
        row.hover:Hide()
        row:SetHeight(height)
        row:ClearAllPoints()
        local inner = width - 2 * side
        if item.minor and half then
            -- (the second of two: the right half of the row above)
            row:SetPoint("TOPLEFT", side + math.floor(inner / 2), -(y - height))
            row:SetWidth(inner - math.floor(inner / 2))
            half = nil
        elseif item.minor then
            row:SetPoint("TOPLEFT", side, -y)
            row:SetWidth(math.floor(inner / 2))
            half = true
            y = y + height
        else
            row:SetPoint("TOPLEFT", side, -y)
            row:SetWidth(inner)
            half = nil
            y = y + height
        end
        row:EnableMouse(not item.caption)
        row:Show()
    end
    for index = #items + 1, #menu.rows do
        menu.rows[index]:Hide()
        menu.rows[index].item = nil
    end
    for index = ruleIndex + 1, #menu.rules do
        menu.rules[index]:Hide()
    end
    menu:SetSize(width, y + top)
    menu:ClearAllPoints()
    menu:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", x or 0, -2)
    catcher:Show()
    menu:Show()
end

-- The menu's rule rows for `current` (a rule), each pick calling `set(rule)`; on the
-- game's own lines (`twoState`) only Always and Never.
local function RuleItems(current, set, twoState)
    local items = { { text = L["Always show"], current = current == nil, pick = function() set(nil) end } }
    if not twoState then
        for _, key in ipairs(MAIN_KEYS) do
            items[#items + 1] = { text = L["Only while %s is held"]:format(KeyName(key)), current = current == key,
                pick = function() set(key) end }
        end
        items[#items + 1] = { text = L["Only the left or the right key:"], caption = true }
        for _, key in ipairs(SIDE_KEYS) do
            items[#items + 1] = { text = KeyName(key), minor = true, current = current == key,
                pick = function() set(key) end }
        end
    end
    items[#items + 1] = { text = L["Never show"], current = current == true, pick = function() set(true) end,
        rule = not twoState }
    return items
end

-- Move up and Move down for `key` in `list`, each pick calling `move(before)`.
local function MoveItems(items, list, key, move)
    local canUp, upBefore = Neighbour(list, key, -1)
    local canDown, downBefore = Neighbour(list, key, 1)
    items[#items + 1] = { text = L["Move up"], disabled = not canUp, rule = true,
        pick = function() move(upBefore) end }
    items[#items + 1] = { text = L["Move down"], disabled = not canDown, pick = function() move(downBefore) end }
    return items
end

-- Changes a rule from the window: the change, then the hint and a redraw.
local function Changed()
    window.hint:SetText(HINT)
    Refresh()
end

-- Puts `owner`'s line `moved` before `before` among the block's labels `shown`.
local function MoveLine(owner, shown, moved, before)
    ns.SetLineOrder(owner, Reorder(ns.LineOrder(owner), shown, moved, before))
    Changed()
end

-- Puts the block of `moved` before `before`'s among the owners `shown`.
local function MoveOwner(shown, moved, before)
    ns.SetOwnerOrder(Reorder(ns.OwnerOrder(), shown, moved, before))
    Changed()
end

-- The menu of `owner`'s rule for kind `key` under `anchor`; with `blocks` (the arranged
-- tooltip in view), Move up and Move down for its block too.
local function OpenOwnerMenu(anchor, x, owner, key, blocks)
    local items = RuleItems(RowRule(owner, key), function(rule)
        ns.SetRule(owner, key, rule)
        Changed()
    end, key == ns.LINES)
    if blocks then
        local shown = OwnersOf(blocks)
        MoveItems(items, shown, owner, function(before) MoveOwner(shown, owner, before) end)
    end
    OpenMenu(anchor, x, Title(owner), items)
end

-- The menu of breakdown line `row`'s rule, with Move up and Move down.
local function OpenLineMenu(row)
    local block, line = row.block, row.line
    if not (block and block.owner and not block.outside and line and line.label) then
        return
    end
    local owner, label = block.owner, line.label
    local items = RuleItems(ns.LineRule(owner, label), function(rule)
        ns.SetLineRule(owner, label, rule)
        Changed()
    end)
    local shown = LabelsOf(block)
    MoveItems(items, shown, label, function(before) MoveLine(owner, shown, label, before) end)
    OpenMenu(row, CHECK_W, label, items)
end

-- Dragging --------------------------------------------------------------------------
-- A press on a line with a label, or on a block's heading, starts a drag once the
-- cursor has moved DRAG_START; the ticker follows it every frame and a gold line
-- shows where it drops; letting go drops it (ns.Reorder). The slots are the content
-- offsets DrawBreakdown worked out. GetCursorPosition and IsMouseButtonDown are
-- checked before use; GetTop and GetEffectiveScale are on the mock's list. That
-- OnMouseUp reaches the frame pressed when the cursor has left it: Not tested in game
-- (the ticker also drops when IsMouseButtonDown says the button is up).

-- The cursor's offset in pixels down from the breakdown content's top, or nil.
local function CursorOffset()
    if type(GetCursorPosition) ~= "function" then
        return
    end
    local content = window.breakdown.content
    local _, y = GetCursorPosition()
    local scale, top = content:GetEffectiveScale(), content:GetTop()
    if type(y) ~= "number" or not scale or scale == 0 or not top then
        return
    end
    return top - y / scale
end

-- The drop slots of a drag of `kind` ("line": `row`'s block's lines with labels;
-- "block": the owners' blocks), each { key, top, bottom }, and the keys in order.
local function Slots(kind, row)
    local slots, keys, at = {}, {}, {}
    if kind == "line" then
        for _, other in ipairs(window.lines) do
            if other:IsShown() and other.block == row.block and other.line and other.line.label then
                local key = other.line.label
                if not at[key] then
                    at[key] = #slots + 1
                    slots[#slots + 1] = { key = key, top = other.top, bottom = other.top + other.height }
                    keys[#keys + 1] = key
                end
            end
        end
    else
        for _, frame in ipairs(window.blocks) do
            if frame:IsShown() and frame.block and not frame.block.outside then
                local key = frame.block.owner
                if at[key] then
                    slots[at[key]].bottom = frame.bottom
                else
                    at[key] = #slots + 1
                    slots[#slots + 1] = { key = key, top = frame.top, bottom = frame.bottom }
                    keys[#keys + 1] = key
                end
            end
        end
    end
    return slots, keys
end

local function StopDrag()
    if drag then
        if drag.source then
            drag.source:SetAlpha(drag.alpha or 1)
        end
        window.insert:Hide()
    end
    drag = nil
end

-- Lets go of the drag, dropping it where the gold line was when `drop`.
local function EndDrag(drop)
    local current = drag
    StopDrag()
    if not (current and current.active and drop and current.index) then
        return
    end
    -- (dropped where it was: before itself or the one after it, nothing to change)
    for at, key in ipairs(current.keys) do
        if key == current.key and (current.index == at or current.index == at + 1) then
            return
        end
    end
    local slot = current.slots[current.index]
    local before = slot and slot.key or nil
    if current.kind == "line" then
        MoveLine(current.owner, current.keys, current.key, before)
    else
        MoveOwner(current.keys, current.key, before)
    end
end

-- Starts following a press on `source` (a line row or a block's heading) of `kind`.
local function BeginDrag(kind, source, owner, key, row)
    local offset = CursorOffset()
    if not offset then
        return
    end
    local slots, keys = Slots(kind, row)
    if #slots < 2 then
        return
    end
    -- (the alpha it goes back to: a block switched off is dimmed)
    local alpha = kind == "block" and source.block and source.block.off and DIM or 1
    drag = { kind = kind, source = source, owner = owner, key = key, slots = slots, keys = keys, start = offset,
        x = kind == "line" and INDENT or 0, alpha = alpha }
end

-- Follows the cursor (the ticker, each frame while a drag is under way).
local function FollowDrag()
    if type(IsMouseButtonDown) == "function" and not IsMouseButtonDown("LeftButton") then
        return EndDrag(true)
    end
    local offset = CursorOffset()
    if not offset then
        return
    end
    if not drag.active then
        if math.abs(offset - drag.start) < DRAG_START then
            return
        end
        drag.active = true
        drag.source:SetAlpha(0.5)
    end
    local index = DropIndex(drag.slots, offset)
    drag.index = index
    local slots = drag.slots
    local y = index <= #slots and slots[index].top - 2 or slots[#slots].bottom + 1
    window.insert:ClearAllPoints()
    window.insert:SetPoint("TOPLEFT", drag.x, -y)
    window.insert:SetWidth(lineW - drag.x)
    window.insert:Show()
end

-- The list's rows ---------------------------------------------------------------

-- A row of the list: stripe, icon, title, detail, badge and switch. row.entry is its
-- { owner, key }.
local function Row(content)
    local row = CreateFrame("Button", nil, content)
    row:SetSize(rowW, ROW_H)
    Kit.Skin(row, Kit.C_PANEL, Kit.C_EDGE)
    local hover = row:CreateTexture(nil, "HIGHLIGHT")
    hover:SetPoint("TOPLEFT", 1, -1)
    hover:SetPoint("BOTTOMRIGHT", -1, 1)
    if Kit.Theme() == "classic" then
        Kit.Light(hover)
    else
        Kit.Color(hover, Kit.C_WHITE, 0.035)
    end
    row.stripe = row:CreateTexture(nil, "ARTWORK")
    row.stripe:SetPoint("TOPLEFT")
    row.stripe:SetPoint("BOTTOMLEFT")
    row.stripe:SetWidth(3)
    row.icon = row:CreateTexture(nil, "ARTWORK")
    row.icon:SetSize(22, 22)
    row.icon:SetPoint("LEFT", 12, 0)
    local function Menu()
        local entry = row.entry
        if entry then
            OpenOwnerMenu(row.switch, 0, entry.owner, entry.key)
        end
    end
    row.switch = Kit.Switch(row, function(_, button)
        local entry = row.entry
        if button == "RightButton" then
            return Menu()
        end
        if entry then
            -- (a row behind a key counts as on: a click turns it off)
            ns.SetKindOff(entry.owner, entry.key, RowRule(entry.owner, entry.key) ~= true)
            Changed()
        end
    end)
    BothButtons(row.switch)
    row.switch:SetPoint("RIGHT", -10, 0)
    BothButtons(row)
    row:SetScript("OnClick", function(_, button)
        if button == "RightButton" then
            Menu()
        end
    end)
    -- (the badge beside the title, so that the detail keeps its room)
    row.badge = Badge(row)
    row.badge:SetPoint("TOPRIGHT", -(10 + 36 + 6), -6)
    row.name = Kit.Text(row, "GameFontHighlight", Kit.C_TEXT)
    row.detail = Kit.Text(row, "GameFontHighlightSmall", Kit.C_MUTED)
    for _, text in ipairs({ row.name, row.detail }) do
        text:SetJustifyH("LEFT")
        text:SetWordWrap(false)
    end
    row:SetScript("OnEnter", Kit.ShowTip)
    row:SetScript("OnLeave", Kit.HideTip)
    return row
end

local function FillRow(row, entry, capture, by)
    row.entry = entry
    local owner, color = entry.owner, ns.Color(entry.owner)
    local rule = RowRule(owner, entry.key)
    local on = rule ~= true
    local alpha = on and 1 or DIM
    local title = Title(owner)
    row.name:SetText(title)
    Paint(row.name, on and Kit.C_TEXT or Kit.C_MUTED)
    row.detail:SetText(Detail(entry, capture, by))
    Paint(row.detail, on and Kit.C_MUTED or Kit.C_FAINT)
    Kit.Color(row.stripe, color, alpha)
    local icon = Icon(owner)
    if icon then
        row.icon:SetTexture(icon)
        row.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        row.icon:SetVertexColor(1, 1, 1, alpha)
    else
        row.icon:SetTexCoord(0, 1, 0, 1)
        row.icon:SetVertexColor(1, 1, 1, 1)
        Kit.Color(row.icon, color, alpha)
    end
    -- The title ends before the badge when there is one, the detail before the switch.
    local right = 10 + 36 + 8
    local nameRight = right
    if type(rule) == "string" then
        nameRight = right + SetBadge(row.badge, KeyName(rule), Kit.C_DIFF) - 2
        PaintKeyed(row.switch, true)
    else
        row.badge:Hide()
        row.switch:SetOn(on)
    end
    for index, text in ipairs({ row.name, row.detail }) do
        local top = index == 1 and -7 or -23
        text:ClearAllPoints()
        text:SetPoint("TOPLEFT", 44, top)
        text:SetPoint("TOPRIGHT", -(index == 1 and nameRight or right), top)
    end
    local tip = owner ~= title and (owner .. "\n" .. Summary(by[owner])) or Summary(by[owner])
    row.tipTitle, row.tipText = title, tip
    row.switch.tipTitle = title
    if entry.key == ns.LINES then
        row.switch.tipText = L["Turns this addon's changes to the game's own lines on or off, from the next tooltip."]
    else
        row.switch.tipText = L["Turns what this addon adds to this kind of tooltip on or off, from the next tooltip."]
            .. " " .. L["Right-click: only while a key is held, or never."]
        if type(rule) == "string" then
            row.switch.tipText = L["Shown only while %s is held."]:format(KeyName(rule)) .. " " .. row.switch.tipText
        end
    end
end

-- The breakdown's lines -----------------------------------------------------------

-- One line of the breakdown: its left and right texts, and on an owner's line that
-- has a label a check box at its left and a badge after it when it waits for a key or
-- repeats another; a rule through it while hidden. row.line is the capture's line,
-- row.block its arranged block (nil for the game's own lines); row.top and row.height
-- its place in the content (DrawBreakdown's), for dragging.
local function LineRow(content)
    local row = CreateFrame("Frame", nil, content)
    row:SetSize(lineW, 15)
    row.left = Kit.Text(row, "GameFontHighlight", Kit.C_TEXT, 12)
    row.left:SetPoint("TOPLEFT")
    row.left:SetJustifyH("LEFT")
    row.right = Kit.Text(row, "GameFontHighlight", Kit.C_TEXT, 12)
    row.right:SetPoint("TOPRIGHT")
    row.right:SetJustifyH("RIGHT")
    row.right:SetWordWrap(false)
    row.check = Kit.Check(row, "", function() end)
    -- (the kit's check box passes no mouse button: its click is set again here)
    BothButtons(row.check)
    row.check:SetScript("OnClick", function(_, button)
        local block, line = row.block, row.line
        if button == "RightButton" then
            return OpenLineMenu(row)
        end
        if block and block.owner and line and line.label then
            -- (a line behind a key counts as shown: a click hides it)
            ns.SetLineRule(block.owner, line.label, ns.LineRule(block.owner, line.label) ~= true or nil)
            Changed()
        end
    end)
    -- (no taller than a line, so that the boxes of two lines do not overlap)
    row.check:SetHeight(14)
    row.check:SetPoint("TOPLEFT", 0, 0)
    row.check:Hide()
    row.badge = Badge(row)
    row.strike, row.strikeRight = row:CreateTexture(nil, "OVERLAY"), row:CreateTexture(nil, "OVERLAY")
    for _, strike in ipairs({ row.strike, row.strikeRight }) do
        strike:SetHeight(1)
        strike:Hide()
    end
    -- A press drags it (a line with a label); a right click opens its menu.
    row:EnableMouse(true)
    row:SetScript("OnMouseDown", function(self, button)
        if button == "LeftButton" and self.movable then
            BeginDrag("line", self, self.block.owner, self.line.label, self)
        end
    end)
    row:SetScript("OnMouseUp", function(self, button)
        if button == "RightButton" then
            OpenLineMenu(self)
        elseif drag and drag.source == self then
            EndDrag(true)
        end
    end)
    return row
end

-- A side's text as shown: the text, a placeholder where it was hidden, or "".
local function SideText(line, side)
    if line[side .. "Hidden"] then
        return L["(hidden by the game)"], Kit.C_FAINT
    end
    return line[side] or "", line[side .. "Color"]
end

-- Draws capture line `line` into `row`, `width` wide, its left text `size` points;
-- `muted` greys both sides. An owner's line (`owner`, its folder, in a tooltip of kind
-- `kind`) starts past the room of a check box, which it has when it has a label:
-- ticked while it shows, blue while it waits for a key (a badge with the key, the line
-- dimmer), unticked with the line faint and ruled through while hidden; a repeated
-- line is drawn as a hidden one with a "repeated" badge. Returns the row's height.
local function FillLine(row, line, width, size, muted, owner, kind)
    local left, leftColor = SideText(line, "left")
    local right, rightColor = SideText(line, "right")
    local choosable = owner ~= nil and line.label ~= nil
    local state, key, own = "shown", nil, false
    if owner then
        state, key, own = LineState(owner, kind, line)
    end
    local dropped = state == "hidden" or state == "repeated"
    local path, _, flags = row.left:GetFont()
    if path then
        row.left:SetFont(path, size, flags or "")
    end
    local x = owner and CHECK_W or 0
    if state == "keyed" and own then
        -- (a key of the whole block is on its heading, not on each line)
        row.badge:ClearAllPoints()
        row.badge:SetPoint("TOPLEFT", x, 0)
        x = x + SetBadge(row.badge, KeyName(key), Kit.C_DIFF) + 4
    elseif state == "repeated" then
        row.badge:ClearAllPoints()
        row.badge:SetPoint("TOPLEFT", x, 0)
        x = x + SetBadge(row.badge, L["repeated"], Kit.C_FAINT) + 4
    else
        row.badge:Hide()
    end
    row.left:ClearAllPoints()
    row.left:SetPoint("TOPLEFT", x, 0)
    row.left:SetText(left)
    row.right:SetText(right)
    local faint = dropped and Kit.C_FAINT
    Paint(row.left, faint or muted and Kit.C_MUTED or leftColor or Kit.C_TEXT)
    Paint(row.right, faint or muted and Kit.C_MUTED or rightColor or Kit.C_TEXT)
    local alpha = state == "keyed" and KEYED or 1
    row.left:SetAlpha(alpha)
    row.right:SetAlpha(alpha)
    row.check:SetShown(choosable)
    row.movable = choosable
    if choosable then
        local rule = ns.LineRule(owner, line.label)
        if type(rule) == "string" then
            PaintKeyed(row.check)
        else
            row.check:SetOn(rule ~= true)
        end
        -- a ticked box stays quiet beside the line's own colours; any other is the news
        row.check:SetAlpha(rule == nil and 0.6 or 1)
        row.check.tipTitle = line.label
        local tip
        if rule == true then
            tip = L["Hidden: this line of %s is taken off every tooltip, from the next one."]:format(owner)
        elseif rule then
            tip = L["Shown only while %s is held. A click hides it."]:format(KeyName(rule))
        else
            tip = L["Shown. Untick to take this line of %s off every tooltip, from the next one."]:format(owner)
        end
        if state == "repeated" then
            tip = tip .. " " .. L["Hidden here as it repeats a line above it (Options: Hide repeated lines)."]
        end
        row.check.tipText = tip .. " " .. L["A line is known by its exact text."] .. "\n"
            .. L["Right-click: only while a key is held, never, or move it. Drag the line to move it."]
    end
    local height
    if right ~= "" then
        row.left:SetWordWrap(false)
        row.left:SetWidth(math.max(20, width - x - (row.right:GetStringWidth() or 0) - 12))
        height = size + 3
    else
        row.left:SetWordWrap(true)
        row.left:SetWidth(width - x)
        height = math.max(size + 3, (row.left:GetStringHeight() or size) + 2)
    end
    -- a rule through each side's text (the first line of a wrapped left side)
    local middle = -math.floor(size / 2 + 1)
    row.strike:SetShown(dropped)
    row.strikeRight:SetShown(dropped and right ~= "")
    if dropped then
        row.strike:ClearAllPoints()
        row.strike:SetPoint("TOPLEFT", x - 1, middle)
        row.strike:SetWidth(math.min(row.left:GetWidth() or width, row.left:GetStringWidth() or 0) + 2)
        Kit.Color(row.strike, Kit.C_MUTED)
        if right ~= "" then
            row.strikeRight:ClearAllPoints()
            row.strikeRight:SetPoint("TOPRIGHT", 1, middle)
            row.strikeRight:SetWidth((row.right:GetStringWidth() or 0) + 2)
            Kit.Color(row.strikeRight, Kit.C_MUTED)
        end
    end
    row:SetSize(width, height)
    return height
end

-- A block's frame: its stripe, its heading (a press drags the block, a right click
-- opens its owner's menu) and a key's badge. frame.block is its arranged block;
-- frame.top and frame.bottom its place in the content.
local function BlockFrame(content)
    local block = CreateFrame("Frame", nil, content)
    block:SetSize(lineW, HEADING)
    block.stripe = block:CreateTexture(nil, "ARTWORK")
    block.stripe:SetPoint("TOPLEFT")
    block.stripe:SetPoint("BOTTOMLEFT")
    block.stripe:SetWidth(3)
    block.heading = CreateFrame("Frame", nil, block)
    block.heading:SetPoint("TOPLEFT")
    block.heading:SetPoint("TOPRIGHT")
    block.heading:SetHeight(HEADING)
    block.heading:EnableMouse(true)
    block.heading:SetScript("OnMouseDown", function(_, button)
        local arranged = block.block
        if button == "LeftButton" and arranged and not arranged.outside then
            BeginDrag("block", block, arranged.owner, arranged.owner)
        end
    end)
    block.heading:SetScript("OnMouseUp", function(_, button)
        local arranged = block.block
        if button == "RightButton" and arranged and not arranged.outside and window.tab then
            OpenOwnerMenu(block.heading, INDENT, arranged.owner, window.capture.kind, window.arranged)
        elseif drag and drag.source == block then
            EndDrag(true)
        end
    end)
    block.heading.tipText = L["Drag it to move this addon's lines among the others'. Right-click: only while a key is"
        .. " held, never, or move it."]
    block.heading:SetScript("OnEnter", Kit.ShowTip)
    block.heading:SetScript("OnLeave", Kit.HideTip)
    block.badge = Badge(block)
    block.badge:SetPoint("TOPRIGHT", 0, -1)
    block.title = Kit.Text(block, "GameFontNormalSmall", Kit.C_MUTED)
    block.title:SetJustifyH("LEFT")
    block.title:SetWordWrap(false)
    return block
end

-- The tooltip's blocks in the order it shows them (Core.lua's ns.Arrange), or as
-- captured when that fails.
function Arranged(capture)
    local ok, blocks = pcall(ns.Arrange, capture)
    if ok and type(blocks) == "table" then
        return blocks
    end
    return capture.blocks
end

-- Draws `capture` (or the panel's text when none) in the tooltip panel.
local function DrawBreakdown(tab, capture)
    local content = window.breakdown.content
    local lineIndex, blockIndex, y = 0, 0, 0
    local function NextLine()
        lineIndex = lineIndex + 1
        window.lines[lineIndex] = window.lines[lineIndex] or LineRow(content)
        local row = window.lines[lineIndex]
        row:ClearAllPoints()
        row:Show()
        return row
    end
    window.message:SetShown(capture == nil and tab.def.empty ~= nil)
    window.message:SetText(tab.def.empty or "")
    window.arranged = capture and Arranged(capture) or nil
    if capture then
        for index, line in ipairs(capture.game) do
            local row = NextLine()
            row.line, row.block = line, nil
            row:SetPoint("TOPLEFT", 0, -y)
            local height = FillLine(row, line, lineW, index == 1 and 14 or 12)
            row.top, row.height = y, height
            y = y + height
        end
        for _, block in ipairs(window.arranged) do
            local lines = block.lines or {}
            if block.off or block.outside or lines[1] then
                blockIndex = blockIndex + 1
                window.blocks[blockIndex] = window.blocks[blockIndex] or BlockFrame(content)
                local frame = window.blocks[blockIndex]
                frame.block = block
                local top = y + 8
                local color = block.outside and Kit.C_FAINT or ns.Color(block.owner)
                local title
                local rule = not block.outside and RowRule(block.owner, capture.kind)
                if block.outside then
                    title = L["Added by other means: cannot be switched here"]
                elseif block.off then
                    title = L["%s · off"]:format(Title(block.owner))
                elseif block.raised then
                    title = L["%s · stopped with an error"]:format(Title(block.owner))
                else
                    title = Title(block.owner)
                end
                frame.title:SetText(title)
                Paint(frame.title, block.outside and Kit.C_MUTED or color)
                local titleRight = 0
                if type(rule) == "string" then
                    titleRight = SetBadge(frame.badge, KeyName(rule), Kit.C_DIFF) + 6
                else
                    frame.badge:Hide()
                end
                frame.title:ClearAllPoints()
                frame.title:SetPoint("TOPLEFT", INDENT, -2)
                frame.title:SetPoint("TOPRIGHT", -titleRight, -2)
                frame.heading.tipTitle = not block.outside and Title(block.owner) or nil
                local alpha = block.off and DIM or 1
                Kit.Color(frame.stripe, color, alpha)
                frame:SetAlpha(alpha)
                local inner = top + HEADING
                for _, line in ipairs(lines) do
                    local row = NextLine()
                    row.line, row.block = line, block
                    row:SetPoint("TOPLEFT", INDENT, -inner)
                    local height = FillLine(row, line, lineW - INDENT, 12, block.outside,
                        not block.outside and block.owner or nil, capture.kind)
                    row.top, row.height = inner, height
                    inner = inner + height
                end
                frame:ClearAllPoints()
                frame:SetPoint("TOPLEFT", 0, -top)
                frame:SetSize(lineW, inner - top + 2)
                frame.top, frame.bottom = top, inner + 2
                frame:Show()
                y = inner + 2
            end
        end
    end
    for index = lineIndex + 1, #window.lines do
        local row = window.lines[index]
        row:Hide()
        row.check:Hide()
        row.line, row.block, row.movable = nil, nil, nil
    end
    for index = blockIndex + 1, #window.blocks do
        window.blocks[index]:Hide()
        window.blocks[index].block = nil
    end
    -- The panel fits what it holds, as a tooltip does, up to the column's height
    -- (scrolling only past that).
    local most = window.layout.most
    local height = math.max(TIP_MIN, math.min(most, y + 2 + 2 * TIP_PAD))
    window.panel:SetHeight(height)
    window.breakdown:SetHeight(height - 2 * TIP_PAD)
    window.breakdown:Fit(y + 2)
end

-- Draws everything from what Core.lua knows now.
function Refresh()
    seen = ns.CaptureVersion()
    local by = Registered()
    local tabs = Tabs(by)
    local tab
    for _, candidate in ipairs(tabs) do
        if candidate.def.id == selected then
            tab = candidate
        end
    end
    tab = tab or tabs[1]
    selected = tab and tab.def.id
    window.tab = tab

    -- The header's summary.
    local owners, offCount = 0, 0
    for owner in pairs(by) do
        owners = owners + 1
        if ns.AnyOff(owner) then
            offCount = offCount + 1
        end
    end
    local summary = owners == 1 and L["1 addon adds to your tooltips"]
        or L["%d addons add to your tooltips"]:format(owners)
    if offCount > 0 then
        summary = summary .. "  ·  " .. (offCount == 1 and L["1 off"] or L["%d off"]:format(offCount))
    end
    local dropped = ns.HiddenCount()
    if dropped > 0 then
        summary = summary .. "  ·  " .. (dropped == 1 and L["1 line hidden"] or L["%d lines hidden"]:format(dropped))
    end
    local keyed = ns.KeyCount()
    if keyed > 0 then
        summary = summary .. "  ·  " .. L["%d behind a key"]:format(keyed)
    end
    window.summary:SetText(summary)

    -- The tabs.
    local x, present = PAD, {}
    for _, candidate in ipairs(tabs) do
        present[candidate.def.id] = candidate
    end
    for _, def in ipairs(ORDER) do
        local button, shown = window.tabs[def.id], present[def.id]
        button:SetShown(shown ~= nil)
        if shown then
            Kit.SetLabel(button, def.tab .. " · " .. shown.count, 60)
            Kit.SetState(button, def.id == selected and "active" or "normal")
            button:ClearAllPoints()
            button:SetPoint("TOPLEFT", x, -TABS_Y)
            x = x + button:GetWidth() + 6
        end
    end

    window.none:SetShown(tab == nil)
    for _, part in ipairs({ window.listTitle, window.list, window.shownTitle }) do
        part:SetShown(tab ~= nil)
    end
    window.panel:SetShown(tab ~= nil and tab.def ~= LINES)
    window.about:SetShown(tab ~= nil and tab.def == LINES)
    for _, note in ipairs(window.notes) do
        note:Hide()
    end
    window.RefreshOptions()
    if not tab then
        for _, row in ipairs(window.rows) do
            row:Hide()
        end
        for _, button in ipairs({ window.newer, window.older, window.position }) do
            button:Hide()
        end
        window.list:Fit(0)
        return
    end

    -- The capture in view.
    local list = TabCaptures(tab)
    local index = 1
    if pinned[selected] then
        index = nil
        for at, capture in ipairs(list) do
            if capture == pinned[selected] then
                index = at
            end
        end
        if not index then
            pinned[selected], index = nil, 1
        end
    end
    local capture = list[index]
    window.index, window.count, window.capture = index, #list, capture
    local walk = #list > 1
    for _, part in ipairs({ window.newer, window.older, window.position }) do
        part:SetShown(walk)
    end
    if walk then
        window.position:SetText(L["%d of %d"]:format(index, #list))
        Kit.SetState(window.newer, index > 1 and "normal" or "disabled")
        Kit.SetState(window.older, index < #list and "normal" or "disabled")
    end

    -- The list.
    local content = window.list.content
    window.listTitle:SetText(tab.def.list)
    for at, entry in ipairs(tab.rows) do
        window.rows[at] = window.rows[at] or Row(content)
        local row = window.rows[at]
        row:SetWidth(rowW)
        row:ClearAllPoints()
        row:SetPoint("TOPLEFT", 0, -((at - 1) * (ROW_H + ROW_GAP)))
        FillRow(row, entry, capture, by)
        row:Show()
    end
    for at = #tab.rows + 1, #window.rows do
        window.rows[at]:Hide()
        window.rows[at].entry = nil
    end
    window.list:Fit(#tab.rows * (ROW_H + ROW_GAP) - ROW_GAP)

    -- The breakdown.
    window.shownTitle:SetText(tab.def.shown)
    for _, note in ipairs(window.notes) do
        note:SetShown(capture ~= nil)
    end
    DrawBreakdown(tab, capture)
end

-- Moves the capture in view `step` (1: older, -1: newer).
local function Walk(step)
    local tab = window.tab
    if not tab then
        return
    end
    local list = TabCaptures(tab)
    local index = math.max(1, math.min(#list, (window.index or 1) + step))
    pinned[selected] = index > 1 and list[index] or nil
    Refresh()
end

-- The options ---------------------------------------------------------------------

-- The options' check boxes: { field on the window or nil, label, what it does, read(),
-- set(on) }. The minimap's are Minimap.lua's, loaded after this file: read when used.
local OPTIONS = {
    { "labels", L["Sign each addon's lines"], L["A line with the addon's name, in its colour, under its lines."],
        function() return ns.Labels() end, function(on) ns.SetLabels(on) end },
    { nil, L["Hide repeated lines"], L["A line that repeats one above it is hidden."],
        function() return ns.Tidy("duplicates") end, function(on) ns.SetTidy("duplicates", on) end },
    { nil, L["Merge blank lines"], L["Empty lines in a row show as one."],
        function() return ns.Tidy("blanks") end, function(on) ns.SetTidy("blanks", on) end },
    { nil, L["Show a hint for lines behind a key"], L["The first line shows, say, Ctrl +2 while lines wait for it."],
        function() return ns.Tidy("hint") end, function(on) ns.SetTidy("hint", on) end },
    { nil, L["Minimap button"], L["Click: this window. Right-click: the report."],
        function() return ns.MinimapShown and ns.MinimapShown() or false end,
        function(on) if ns.SetMinimapShown then ns.SetMinimapShown(on) end end },
}

-- The options panel, docked beside the window (Kit.SidePanel): a card of check boxes,
-- each with what it does under it, then the kit's Look card. The labels' box is
-- window.labels. Its own Kit.Scroll for a short window.
local function BuildOptions()
    local panel = Kit.SidePanel(window, SIDE_W, L["Options"], ICON, Kit.HEADER, function()
        window.side:Hide()
        Kit.SetState(window.options, "normal")
    end)
    window.side = panel
    local inner = SIDE_W - 2 * PAD - BAR
    panel.scroll = Kit.Scroll(panel, 40)
    panel.scroll:SetPoint("TOPLEFT", PAD, -(Kit.HEADER + 10))
    panel.scroll:SetPoint("BOTTOMRIGHT", -(PAD + BAR), 14)
    local content = panel.scroll.content
    content:SetWidth(inner)
    local card = Kit.Card(content, inner, 100, L["In tooltips"])
    card:SetPoint("TOPLEFT")
    local y, checks = 42, {}
    for index, def in ipairs(OPTIONS) do
        local check = Kit.Check(card, def[2], function(_, on)
            def[5](on)
            window.hint:SetText(HINT)
            Refresh()
        end)
        check:SetPoint("TOPLEFT", 14, -y)
        check.tipTitle, check.tipText = def[2], def[3]
        local about = Kit.Text(card, "GameFontHighlightSmall", Kit.C_MUTED)
        about:SetPoint("TOPLEFT", 14 + 18, -(y + 20))
        about:SetWidth(inner - 14 - 18 - 12)
        about:SetJustifyH("LEFT")
        about:SetText(def[3])
        y = y + 20 + math.max(12, about:GetStringHeight() or 12) + 10
        checks[index] = check
        if def[1] then
            window[def[1]] = check
        end
    end
    card:SetHeight(y)
    local redraws = {}
    local lookHeight = Kit.LookCard(content, 0, y + 8, inner, { redraws = redraws,
        onChanged = function() for _, redraw in ipairs(redraws) do redraw() end end })
    panel.scroll:Fit(y + 8 + lookHeight)
    function window.RefreshOptions()
        for index, def in ipairs(OPTIONS) do
            checks[index]:SetOn(def[4]())
        end
        if panel:IsShown() then
            for _, redraw in ipairs(redraws) do
                redraw()
            end
        end
    end
end

-- Opens the options beside the window, or closes them.
local function ToggleOptions()
    local panel = window.side
    if panel:IsShown() then
        panel:Hide()
    else
        panel:Dock()
        panel:Show()
    end
    Kit.SetState(window.options, panel:IsShown() and "active" or "normal")
    window.RefreshOptions()
end

-- Lays the main window out at `width` by `height`, its own units: the list's column
-- LEFT_SHARE of the room between the pads, the tooltip panel's the rest, both as tall
-- as the room between the columns' titles and the footer; the hint as wide as All on
-- leaves. What it worked out is window.layout: { left, right (the columns' widths),
-- body (their height), most (the panel's most height), rows (how many list rows fit
-- in view) }. The rows and the breakdown take the new widths as they are drawn
-- (Refresh).
local function Layout(width, height)
    local left = math.floor((width - 2 * PAD - GAP) * LEFT_SHARE + 0.5)
    local rightX = PAD + left + GAP
    local right = width - rightX - PAD
    local body = height - BODY_Y - FOOT - 12
    rowW, lineW = left - BAR, right - 2 * TIP_PAD - BAR
    window.layout = { left = left, right = right, body = body, most = body - HINT_H,
        rows = math.floor((body + ROW_GAP) / (ROW_H + ROW_GAP)) }
    window.listTitle:SetWidth(left - 4)
    window.list:SetSize(rowW, body)
    window.list.content:SetWidth(rowW)
    window.none:SetWidth(width - 2 * PAD)
    window.shownTitle:ClearAllPoints()
    window.shownTitle:SetPoint("TOPLEFT", rightX + 2, -TITLE_Y)
    window.shownTitle:SetWidth(right - 110)
    window.panel:ClearAllPoints()
    window.panel:SetPoint("TOPLEFT", rightX, -BODY_Y)
    window.panel:SetWidth(right)
    window.breakdown:SetWidth(lineW)
    window.breakdown.content:SetWidth(lineW)
    window.message:SetWidth(right - 60)
    window.about:ClearAllPoints()
    window.about:SetPoint("TOPLEFT", rightX + 2, -BODY_Y)
    window.about:SetWidth(right - 4)
    for _, note in ipairs(window.notes) do
        note:SetWidth(right - 4)
    end
    window.hint:SetWidth(width - (PAD + 2) - 14 - window.allOn:GetWidth() - GRIP)
end

local function Build()
    -- Its size the kit's (65% of the screen, `auto`, or the player's drag of its
    -- grip, kept in TiboKitDB.sizes), laid out again whenever it changes.
    window = Kit.Shell("TiboTipsFrame", { width = WIDTH, height = HEIGHT, title = "TiboTips", icon = ICON,
        resize = { minWidth = MIN_W, minHeight = MIN_H, maxWidth = MAX_W, maxHeight = MAX_H, auto = true,
            onResize = function(_, width, height)
                Layout(width, height)
                Refresh()
            end } })
    Kit.Tour(window, function() return ns.TourSteps(window) end)
    window.Refresh = Refresh
    window.menu = menu

    -- Header: the summary, then Options and Report before the close button.
    window.report = Kit.FlatButton(window, 80, "", function() ShowReport() end)
    Kit.SetLabel(window.report, L["Report"], 80)
    window.report.tipTitle = L["Report"]
    window.report.tipText = L["What this session saw, as text to copy: every addon's registrations, the game's, and"
        .. " whether the wrapping worked."]
    window.report:SetPoint("TOPRIGHT", -(14 + 26 + 8), -14)
    window.options = Kit.FlatButton(window, 80, "", function() ToggleOptions() end)
    Kit.SetLabel(window.options, L["Options"], 80)
    window.options.tipTitle = L["Options"]
    window.options.tipText = L["Signing each addon's lines, repeated and blank lines, the hint for lines behind a key,"
        .. " the minimap button and the look of every Tibo window."]
    window.options:SetPoint("RIGHT", window.report, "LEFT", -6, 0)
    Kit.TitleBefore(window.title, window.options)
    window.summary = Kit.Text(window, "GameFontHighlightSmall", Kit.C_MUTED)
    window.summary:SetPoint("LEFT", window.title, "RIGHT", 14, -1)
    window.summary:SetPoint("RIGHT", window.options, "LEFT", -12, 0)
    window.summary:SetJustifyH("LEFT")
    window.summary:SetWordWrap(false)

    -- The tabs.
    window.tabs = {}
    for _, def in ipairs(ORDER) do
        local button = Kit.FlatButton(window, 60, def.tab, function()
            selected = def.id
            Refresh()
        end)
        button.tipTitle, button.tipText = def.tab, def.list
        button:Hide()
        window.tabs[def.id] = button
    end

    -- Left: the owners.
    window.listTitle = Kit.Text(window, "GameFontNormalSmall", Kit.C_MUTED)
    window.listTitle:SetPoint("TOPLEFT", PAD + 2, -TITLE_Y)
    window.listTitle:SetJustifyH("LEFT")
    window.listTitle:SetWordWrap(false)
    window.list = Kit.Scroll(window, ROW_H + ROW_GAP)
    window.list:SetPoint("TOPLEFT", PAD, -BODY_Y)
    window.rows = {}
    window.none = Kit.Text(window, "GameFontHighlight", Kit.C_MUTED)
    window.none:SetPoint("TOPLEFT", PAD + 2, -TITLE_Y)
    window.none:SetJustifyH("LEFT")
    window.none:SetText(L["No addon has registered a tooltip callback."])

    -- Right: the capture, < and > to walk them.
    window.older = Kit.FlatButton(window, 22, ">", function() Walk(1) end)
    window.older:SetHeight(20)
    window.older:SetPoint("TOPRIGHT", -PAD, -(TITLE_Y - 5))
    window.older.tipTitle = L["Older"]
    window.older.tipText = L["The tooltip you saw before this one."]
    window.position = Kit.Text(window, "GameFontHighlightSmall", Kit.C_MUTED)
    window.position:SetPoint("RIGHT", window.older, "LEFT", -8, 0)
    window.newer = Kit.FlatButton(window, 22, "<", function() Walk(-1) end)
    window.newer:SetHeight(20)
    window.newer:SetPoint("RIGHT", window.position, "LEFT", -8, 0)
    window.newer.tipTitle = L["Newer"]
    window.newer.tipText = L["The tooltip you saw after this one."]
    window.shownTitle = Kit.Text(window, "GameFontNormalSmall", Kit.C_MUTED)
    window.shownTitle:SetJustifyH("LEFT")
    window.shownTitle:SetWordWrap(false)
    -- (the game's tooltip is black: a card in the classic theme is its border)
    window.panel = Kit.Card(window, 1, TIP_MIN)
    if not window.panel.look then
        Kit.SetSkin(window.panel, Kit.C_BLACK, Kit.C_EDGE_STRONG)
    end
    window.breakdown = Kit.Scroll(window.panel, 45)
    window.breakdown:SetPoint("TOPLEFT", TIP_PAD, -TIP_PAD)
    window.breakdown:SetSize(1, TIP_MIN - 2 * TIP_PAD)
    window.lines, window.blocks = {}, {}
    window.insert = window.breakdown.content:CreateTexture(nil, "OVERLAY")
    window.insert:SetHeight(2)
    Kit.Color(window.insert, Kit.C_GOLD)
    window.insert:Hide()
    window.message = Kit.Text(window.panel, "GameFontHighlight", Kit.C_MUTED)
    window.message:SetPoint("CENTER")
    window.about = Kit.Text(window, "GameFontHighlight", Kit.C_MUTED)
    window.about:SetJustifyH("LEFT")
    window.about:SetSpacing(3)
    window.about:SetText(LINES.about)
    -- Under the panel: < and >, right click and dragging, a line's exact text.
    window.notes = {}
    for index, text in ipairs({ L["Up to 8 of each kind are kept: < and > walk through them."],
        L["Right-click a switch or a line for more choices; drag a line, or an addon's name, to move it."],
        L["A line is hidden by its exact text: one that changes, such as a name or a quest, is hidden only with that"
            .. " text."] }) do
        local note = Kit.Text(window, "GameFontHighlightSmall", Kit.C_FAINT)
        if index == 1 then
            note:SetPoint("TOPLEFT", window.panel, "BOTTOMLEFT", 2, -6)
            note:SetWordWrap(false)
        else
            note:SetPoint("TOPLEFT", window.notes[index - 1], "BOTTOMLEFT", 0, -4)
            note:SetWordWrap(true)
        end
        note:SetJustifyH("LEFT")
        note:SetText(text)
        window.notes[index] = note
    end
    window.note, window.moreNote, window.lineNote = window.notes[1], window.notes[2], window.notes[3]

    -- Footer: the hint, All on (clear of the grip).
    local dot
    dot, window.hint = Kit.StatusBar(window, FOOT)
    dot:Hide()
    window.allOn = Kit.FlatButton(window, 80, "", function()
        ns.AllOn()
        window.hint:SetText(L["Every addon and every line is on from the next tooltip."])
        Refresh()
    end)
    Kit.SetLabel(window.allOn, L["All on"], 80)
    window.allOn.tipTitle = L["All on"]
    window.allOn.tipText = L["Turns every addon on again, for every kind of tooltip, and shows every hidden line,"
        .. " from the next tooltip. Lines that wait for a key, and the order you set, stay."]
    window.allOn:SetPoint("BOTTOMRIGHT", -GRIP, (FOOT - 24) / 2)
    window.hint:ClearAllPoints()
    window.hint:SetPoint("LEFT", window, "BOTTOMLEFT", PAD + 2, FOOT / 2)
    window.hint:SetJustifyH("LEFT")
    -- Two lines at most, for a long folder name in a command's answer.
    window.hint:SetWordWrap(true)
    window.hint:SetHeight(FOOT - 6)
    BuildOptions()
    Layout(window:GetWidth(), window:GetHeight())

    -- Capturing while shown; redrawn when a capture changed; a drag followed.
    local ticker, waited = CreateFrame("Frame", nil, window), 0
    ticker:SetScript("OnUpdate", function(_, elapsed)
        if drag then
            return FollowDrag()
        end
        waited = waited + (elapsed or 0)
        if waited >= REDRAW then
            waited = 0
            if ns.CaptureVersion() ~= seen then
                Refresh()
            end
        end
    end)
    window.ticker = ticker
    window:HookScript("OnShow", function() ns.SetCapturing(true) end)
    window:SetScript("OnHide", function()
        ns.SetCapturing(false)
        CloseMenu()
        StopDrag()
    end)
end

-- Opens the main window, or refreshes it when open, `status` (if any) in its footer
-- instead of the hint. How it looks in game, the tabs, the wheel over both columns,
-- a switch taking an addon's lines off the next tooltip of that kind, the capture
-- shown while a bag item is hovered and walked with < and >, its redraw while
-- open, a line's check box hiding that line from the next tooltip, the grip, the
-- size taken from the screen and the size remembered across sessions, the right
-- click and its menu, dragging, and the options panel: Not tested in game.
local function Show(status)
    if not window then
        Build()
    end
    window.hint:SetText(status or HINT)
    ns.SetCapturing(true)
    window:Show()
    Refresh()
end

-- Opens the main window, or closes it when shown (the minimap button's click).
function ns.Toggle()
    if window and window:IsShown() then
        window:Hide()
    else
        Show()
    end
end

-- Opens the report's window (the minimap button's right-click).
function ns.ShowReport()
    ShowReport()
end

-- /tibotips -----------------------------------------------------------------------

SLASH_TIBOTIPS1 = "/tibotips"
SlashCmdList.TIBOTIPS = function(message)
    local verb, folder = (message or ""):match("^%s*(%S*)%s*(.-)%s*$")
    verb = verb:lower()
    if (verb == "off" or verb == "on") and folder ~= "" then
        -- (switched before the window is built, which cannot undo it)
        local owner = ns.Switch(folder, verb == "off")
        local status
        if not owner then
            status = L["No addon called %s has registered a tooltip callback."]:format(folder)
        elseif verb == "off" then
            status = L["%s is off from the next tooltip."]:format(owner)
        else
            status = L["%s is on from the next tooltip."]:format(owner)
        end
        Show(status)
    elseif verb == "minimap" and folder == "" and ns.SetMinimapShown then
        -- (Minimap.lua's, loaded after this file)
        local shown = not ns.MinimapShown()
        ns.SetMinimapShown(shown)
        Show(shown and L["The minimap button is shown."]
            or L["The minimap button is hidden: /tibotips minimap shows it again."])
    elseif verb == "report" and folder == "" then
        ShowReport()
    elseif verb == "" then
        Show()
    else
        ShowReport(L["/tibotips opens the window; /tibotips off <folder> and /tibotips on <folder> switch one addon;"
            .. " /tibotips minimap shows or hides the minimap button; /tibotips report shows this report."])
    end
end
