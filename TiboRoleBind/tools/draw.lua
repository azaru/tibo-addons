-- Development tool, not part of any addon: the engine of the render tool
-- (tools/render.sh at the repository root). Each addon's tools/render.lua
-- loads the game mock (the top of tools/preview.lua), then this file with
-- dofile, and calls Draw.Setup before the addons load. From then on the
-- mock's frames behave more as the game's do while windows are built: Show
-- and Hide run OnShow and OnHide, a new size runs OnSizeChanged, OnUpdate
-- runs when pumped, events reach the frames that registered them, and a
-- frame's edges, size and points are answered from the layout. The layout
-- is worked out at each frame's effective scale, in UIParent's units.
-- Draw.Render writes one SVG of a window (and its docked side panel) and
-- lists what looks wrong in it: text that does not fit its box (or the lines
-- SetMaxLines allows, then cut with "...") or runs past its frame, sibling
-- controls and texts on top of each other in the same strata, a frame out of
-- its window, a window off the screen or not at scale 1. Text widths are
-- estimates (tools/preview.lua's TextWidth) and the font is not the game's;
-- a texture set by file path is a stand-in with the path in its <title>:
-- one of the game's files the classic theme draws (FILES) an approximation
-- of what the file mostly looks like, cut by its texture coordinates, tinted
-- and blended as set; any other a fill with a thin outline, an icon a hue of
-- its own. One by path in the HIGHLIGHT layer, the game's light under the
-- mouse, is left out (colour ones are drawn).
-- Draw.Finish writes the folder's part of index.html (index.part.html),
-- which tools/render.sh puts together, and prints the problems.
-- License: GPL-3.0-or-later.

local MOCK = assert(PREVIEW_MOCK, "load the game mock first (the top of TiboRoleBind/tools/preview.lua)")
local all, TextWidth, FontSize, Clean = MOCK.all, MOCK.TextWidth, MOCK.FontSize, MOCK.Clean

local Draw = {}

local STRATA = { BACKGROUND = 1, LOW = 2, MEDIUM = 3, HIGH = 4, DIALOG = 5, FULLSCREEN = 6, FULLSCREEN_DIALOG = 7,
    TOOLTIP = 8 }
local CONTROLS = { Button = true, CheckButton = true, EditBox = true, Slider = true }
local MARGIN = 10 -- around a window, in the picture
local SLACK = 1 -- pixels of overlap or overflow that are not reported

local out, addon, part -- the folder written to, the addon's name, the run's part
local entries, notes = {}, {} -- what Draw.Render drew, Draw.Note's lines

-- Layout ---------------------------------------------------------------------

local cache -- [widget] = rect or false while a picture is drawn; nil: none

local function Visible(w)
    while w and w ~= UIParent do
        if not w._shown then
            return false
        end
        w = w._parent
    end
    return true
end

local function FrameOf(w)
    while w and not w._frame and w ~= UIParent do
        w = w._parent
    end
    return w
end

-- The effective scale of `w` (a region's is its frame's).
local function Scale(w)
    local scale = 1
    w = FrameOf(w)
    while w and w ~= UIParent do
        scale = scale * (w._scale or 1)
        w = w._parent
    end
    return scale
end

local function LineStep(w)
    return math.floor(FontSize(w) * 1.15 + 0.5)
end

-- The lines `text` is drawn on in the font of `w` in a box `width` wide (nil:
-- no wrapping), as the game breaks them: at spaces, and at "\n" or "|n".
local function Wrap(w, text, width)
    local lines = {}
    text = text:gsub("|n", "\n")
    for paragraph in (text .. "\n"):gmatch("(.-)\n") do
        if not width or w._nowrap then
            lines[#lines + 1] = paragraph
        else
            local line = ""
            for word in paragraph:gmatch("%S+") do
                local longer = line == "" and word or line .. " " .. word
                if line ~= "" and TextWidth(w, Clean(longer)) > width + 0.5 then
                    lines[#lines + 1] = line
                    line = word
                else
                    line = longer
                end
            end
            lines[#lines + 1] = line
        end
    end
    return lines
end

-- How many of `count` lines `w` shows: at most its SetMaxLines (0: all).
local function Shown(w, count)
    local most = w._maxLines
    return most and most > 0 and math.min(count, most) or count
end

-- The widest line of `w`'s text, unwrapped, in its own units.
local function NaturalWidth(w)
    local widest = 0
    for _, line in ipairs(Wrap(w, w._text or "")) do
        widest = math.max(widest, TextWidth(w, Clean(line)))
    end
    return widest
end

-- Whether `w` is drawn with text: a font string, or an edit box.
local function HasText(w)
    return w._kind == "FontString" or w._kind == "EditBox"
end

local function Fraction(point, low, high)
    return point:find(low) and 0 or point:find(high) and 1 or 0.5
end

local Rect

-- `w`'s points: SetAllPoints' two, then the ones set after it.
local function Points(w)
    local list = {}
    if w._all then
        local target = w._all == true and w._parent or w._all
        list[1] = { point = "TOPLEFT", rel = target, relPoint = "TOPLEFT", x = 0, y = 0 }
        list[2] = { point = "BOTTOMRIGHT", rel = target, relPoint = "BOTTOMRIGHT", x = 0, y = 0 }
    end
    for _, p in ipairs(w._points or {}) do
        list[#list + 1] = p
    end
    return list
end

-- Whether `w`'s width is fixed (by SetWidth or two points), so text wraps.
local function FixedWidth(w)
    local xs = {}
    for _, p in ipairs(Points(w)) do
        xs[Fraction(p.point, "LEFT", "RIGHT")] = true
    end
    return (w._w and w._w > 0) or (xs[0] and xs[1]) or false
end

local function FixedHeight(w)
    local ys = {}
    for _, p in ipairs(Points(w)) do
        ys[Fraction(p.point, "BOTTOM", "TOP")] = true
    end
    return (w._h and w._h > 0) or (ys[0] and ys[1]) or false
end

-- One side of a rect: `at` holds the anchored edges (0, 1) or middle (0.5).
local function Span(at, size)
    if at[0] and at[1] then
        return at[0], at[1]
    elseif at[0] then
        return at[0], at[0] + size
    elseif at[1] then
        return at[1] - size, at[1]
    end
    return at[0.5] - size / 2, at[0.5] + size / 2
end

local function Compute(w)
    if w == UIParent then
        return { 0, 0, UIParent._w, UIParent._h }
    end
    local scale = Scale(w)
    local xs, ys = {}, {}
    local points = Points(w)
    if #points == 0 then
        -- A scroll child hangs from its scroll frame's top left, moved up by
        -- the scroll; any other frame without a point is not drawn.
        local scroll = w._scrollFrame
        local r = scroll and Rect(scroll)
        if not r then
            return nil
        end
        xs[0], ys[1] = r[1], r[4] + (scroll._scroll or 0) * Scale(scroll)
    end
    for _, p in ipairs(points) do
        local r = Rect(p.rel or w._parent)
        if not r then
            return nil
        end
        local relPoint = p.relPoint or p.point
        xs[Fraction(p.point, "LEFT", "RIGHT")] = r[1] + (r[3] - r[1]) * Fraction(relPoint, "LEFT", "RIGHT")
            + (tonumber(p.x) or 0) * scale
        ys[Fraction(p.point, "BOTTOM", "TOP")] = r[2] + (r[4] - r[2]) * Fraction(relPoint, "BOTTOM", "TOP")
            + (tonumber(p.y) or 0) * scale
    end
    local width = w._w
    if not width and w._kind == "FontString" then
        width = NaturalWidth(w)
    end
    local left, right = Span(xs, (width or 0) * scale)
    local height = w._h
    if not FixedHeight(w) and HasText(w) and (w._kind == "FontString" or w._multiLine) then
        local box = FixedWidth(w) and (right - left) / scale or nil
        height = (w._text or "") == "" and 0 or Shown(w, #Wrap(w, w._text, box)) * LineStep(w)
    end
    local bottom, top = Span(ys, (height or 0) * scale)
    if w._clamped then
        -- Kept on the screen, as the game keeps a frame clamped to it (the
        -- left and top edges first when it is bigger).
        local dx = left < 0 and -left or right > UIParent._w and math.max(-left, UIParent._w - right) or 0
        local dy = top > UIParent._h and UIParent._h - top or bottom < 0 and math.min(UIParent._h - top, -bottom) or 0
        left, right, bottom, top = left + dx, right + dx, bottom + dy, top + dy
    end
    return { left, bottom, right, top }
end

local busy = {}
-- Where `w` is, { left, bottom, right, top } in UIParent's units (y up), or
-- nil when it has no place.
function Rect(w)
    if cache and cache[w] ~= nil then
        return cache[w] or nil
    end
    if busy[w] then
        return nil -- anchored in a loop
    end
    busy[w] = true
    local r = Compute(w)
    busy[w] = nil
    if cache then
        cache[w] = r or false
    end
    return r
end

-- The frame level of `w`: its own, or one above its parent's.
local function Level(w)
    if w == UIParent or not w then
        return 0
    end
    return w._level or (Level(w._parent) + 1)
end

local function Strata(w)
    while w and w ~= UIParent do
        if w._strata then
            return STRATA[w._strata] or 3
        end
        w = w._parent
    end
    return STRATA.MEDIUM
end

-- The game's frames, as the windows need them --------------------------------

-- Places a slider's thumb where its value is, along its length.
local function PlaceThumb(slider)
    local thumb = slider._thumb
    if type(thumb) ~= "table" then
        return
    end
    local low, high, value = slider._low or 0, slider._high or 0, slider._value or 0
    local share = high > low and (value - low) / (high - low) or 0
    local r = Rect(slider)
    local scale = Scale(slider)
    thumb._all = nil
    if slider._orientation == "VERTICAL" then
        local room = r and ((r[4] - r[2]) / scale - (thumb._h or 0)) or 0
        thumb._points = { { point = "TOP", rel = slider, relPoint = "TOP", x = 0, y = -share * math.max(0, room) } }
    else
        local room = r and ((r[3] - r[1]) / scale - (thumb._w or 0)) or 0
        thumb._points = { { point = "LEFT", rel = slider, relPoint = "LEFT", x = share * math.max(0, room), y = 0 } }
    end
end

local function Run(frame, script, ...)
    local run = frame._scripts[script]
    if run then
        run(frame, ...)
    end
end

-- Sizes in a frame's own units, from the layout; nil without a place.
local function Size(w)
    local r = Rect(w)
    if not r then
        return nil
    end
    local scale = Scale(w)
    return (r[3] - r[1]) / scale, (r[4] - r[2]) / scale
end

-- What a font string answers that the mock does not.
local function TextRegion(text)
    function text.GetStringHeight(s)
        local box = FixedWidth(s) and ((Size(s)) or s._w) or nil
        return (s._text or "") == "" and 0 or Shown(s, #Wrap(s, s._text, box)) * LineStep(s)
    end
    function text.GetLineHeight(s) return LineStep(s) end
    function text.GetWidth(s) return (Size(s)) or s._w or NaturalWidth(s) end
    function text.GetHeight(s) return select(2, Size(s)) or s._h or s:GetStringHeight() end
    function text.SetJustifyV(s, v) s._justifyV = v end
    return text
end

local function Edge(index)
    return function(self)
        local r = Rect(self)
        return r and r[index] / Scale(self)
    end
end

-- Gives `frame` the game's behaviour the windows rely on (fields over the
-- mock's methods, all of them names on its list).
local function GameFrame(frame)
    function frame.Show(s)
        if s._shown then
            return
        end
        s._shown = true
        if Visible(s) then
            Run(s, "OnShow")
        end
    end
    function frame.Hide(s)
        if not s._shown then
            return
        end
        local was = Visible(s)
        s._shown = false
        if was then
            Run(s, "OnHide")
        end
    end
    function frame.SetShown(s, shown)
        if shown then s:Show() else s:Hide() end
    end
    function frame.IsVisible(s) return Visible(s) end
    function frame.GetScript(s, name) return s._scripts[name] end
    function frame.HookScript(s, name, hook)
        local run = s._scripts[name]
        s._scripts[name] = run and function(...)
            run(...)
            hook(...)
        end or hook
    end
    local function Resize(s, width, height)
        local old = { s._w, s._h }
        s._w, s._h = width, height
        if (old[1] ~= width or old[2] ~= height) and s._scripts.OnSizeChanged then
            Run(s, "OnSizeChanged", width or 0, height or 0)
        end
    end
    function frame.SetSize(s, width, height) Resize(s, width, height) end
    function frame.SetWidth(s, width) Resize(s, width, s._h) end
    function frame.SetHeight(s, height) Resize(s, s._w, height) end
    function frame.GetWidth(s) return (Size(s)) or s._w end
    function frame.GetHeight(s) return select(2, Size(s)) or s._h end
    function frame.GetSize(s) return s:GetWidth(), s:GetHeight() end
    frame.GetLeft, frame.GetBottom, frame.GetRight, frame.GetTop = Edge(1), Edge(2), Edge(3), Edge(4)
    function frame.GetCenter(s)
        local r = Rect(s)
        if r then
            local scale = Scale(s)
            return (r[1] + r[3]) / 2 / scale, (r[2] + r[4]) / 2 / scale
        end
    end
    function frame.GetNumPoints(s) return #s._points end
    function frame.GetPoint(s, index)
        local p = s._points[index or 1]
        if p then
            return p.point, p.rel, p.relPoint, p.x, p.y
        end
    end
    function frame.GetFrameLevel(s) return Level(s) end
    function frame.SetClampedToScreen(s, clamped) s._clamped = clamped end
    function frame.GetObjectType(s) return s._kind end
    function frame.GetParent(s) return s._parent end
    function frame.SetMinMaxValues(s, low, high)
        s._low, s._high = low, high
        if s._value and (s._value < low or s._value > high) then
            s:SetValue(s._value)
        end
    end
    function frame.SetValue(s, value)
        value = math.max(s._low or 0, math.min(s._high or 0, tonumber(value) or 0))
        local changed = value ~= s._value
        s._value = value
        PlaceThumb(s)
        if changed then
            Run(s, "OnValueChanged", value, false)
        end
    end
    function frame.SetVerticalScroll(s, value) s._scroll = value end
    function frame.GetVerticalScroll(s) return s._scroll or 0 end
    function frame.GetVerticalScrollRange(s)
        local child = s._child
        local _, height = s:GetSize()
        return child and math.max(0, (child:GetHeight() or 0) - (height or 0)) or 0
    end
    if rawget(frame, "RegisterEvent") == nil then
        frame._events = frame._events or {}
        function frame.RegisterEvent(s, event) s._events[event] = true end
        function frame.UnregisterEvent(s, event) s._events[event] = nil end
    end
    local CreateFontString = frame.CreateFontString
    function frame.CreateFontString(...)
        return TextRegion(CreateFontString(...))
    end
    return frame
end

-- Makes the frames made from now on behave as the game's, on a `width` by
-- `height` UIParent (1920 by 1080), and GetLocale answer `locale`.
-- `options`: { out, addon, locale, width, height, part }; `out` is the
-- folder the pictures go to, `addon` the folder's name in index.html,
-- `part` names this run's part of the index when the addon has two runs.
function Draw.Setup(options)
    out, addon, part = options.out, options.addon, options.part
    UIParent._w, UIParent._h = options.width or 1920, options.height or 1080
    if options.locale then
        GetLocale = function() return options.locale end
    end
    local Create = CreateFrame
    function CreateFrame(...)
        return GameFrame(Create(...))
    end
    os.execute(("mkdir -p '%s'"):format((out:gsub("'", "'\\''"))))
    return Draw
end

-- Draws in `theme` from now on: TiboKit.SetTheme(theme) when the kit has
-- it; call it after TiboKit loads and before any window is made. Without
-- it, only "dark" (the kit's look) can be drawn; a note says so.
function Draw.Theme(theme)
    if TiboKit and type(TiboKit.SetTheme) == "function" then
        TiboKit.SetTheme(theme)
    elseif theme ~= "dark" then
        Draw.Note(("TiboKit has no SetTheme yet: drawn in the dark theme, not %s."):format(theme))
    end
    -- No window's tour starts by itself over the pictures: Draw.Tour draws them.
    TiboKitDB = TiboKitDB or {}
    TiboKitDB.tours = setmetatable({}, { __index = function() return true end })
end

-- Sends `event` to the frames that registered it, oldest first.
function Draw.Fire(event, ...)
    local frames = {}
    for _, w in ipairs(all) do
        if w._events and w._events[event] and w._scripts.OnEvent then
            frames[#frames + 1] = w
        end
    end
    for _, w in ipairs(frames) do
        w._scripts.OnEvent(w, event, ...)
    end
end

-- Runs the OnUpdate scripts of the shown frames `times` times (10), each
-- `elapsed` seconds (0.05) apart: enough for a window to fade in.
function Draw.Pump(times, elapsed)
    for _ = 1, times or 10 do
        for index = 1, #all do
            local w = all[index]
            local run = w._frame and w._scripts.OnUpdate
            if run and Visible(w) then
                run(w, elapsed or 0.05)
            end
        end
    end
end

-- Runs OnSizeChanged on the shown frames whose size the layout changed since
-- the last time, as the game does once a frame is laid out, until no size
-- changes.
function Draw.Settle()
    for _ = 1, 8 do
        local changed = false
        for index = 1, #all do
            local w = all[index]
            if w._frame and w._scripts.OnSizeChanged and Visible(w) then
                local width, height = Size(w)
                if width and (math.abs(width - (w._seenW or -1)) > 0.01 or math.abs(height - (w._seenH or -1)) > 0.01) then
                    w._seenW, w._seenH = width, height
                    Run(w, "OnSizeChanged", width, height)
                    changed = true
                end
            end
        end
        if not changed then
            return
        end
    end
end

-- A line for the index above this folder's pictures (and printed).
function Draw.Note(text)
    notes[#notes + 1] = text
end

-- Drawing ---------------------------------------------------------------------

local function Hex(c)
    local function Byte(v) return math.floor(math.max(0, math.min(1, v or 0)) * 255 + 0.5) end
    return ("#%02x%02x%02x"):format(Byte(c[1]), Byte(c[2]), Byte(c[3]))
end

local function Escape(text)
    return (text:gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;"):gsub('"', "&quot;"))
end

-- The opacity of `w`: its own alpha times its ancestors'.
local function Alpha(w)
    local alpha = 1
    while w and w ~= UIParent do
        alpha = alpha * (w._alpha or 1)
        w = w._parent
    end
    return alpha
end

-- The rect of every scroll frame `w` is in, intersected: what of it shows.
local function Clip(w)
    local clip
    local v = w._parent
    while v and v ~= UIParent do
        if v._kind == "ScrollFrame" then
            local r = Rect(v)
            if r then
                clip = clip and { math.max(clip[1], r[1]), math.max(clip[2], r[2]), math.min(clip[3], r[3]),
                    math.min(clip[4], r[4]) } or r
            end
        end
        v = v._parent
    end
    return clip
end

local function Intersect(a, b)
    if not b then
        return a
    end
    local r = { math.max(a[1], b[1]), math.max(a[2], b[2]), math.min(a[3], b[3]), math.min(a[4], b[4]) }
    if r[3] - r[1] <= 0 or r[4] - r[2] <= 0 then
        return nil
    end
    return r
end

-- The coin icons of a money text, as letters in the coin's colour.
local COINS = { GoldIcon = { "g", "ffd100" }, SilverIcon = { "s", "c7c7cf" }, CopperIcon = { "c", "c7753a" } }

-- `line` (with the game's escape codes) as SVG text: colour codes become
-- spans, an inline texture a mark. `color` is the colour code still open
-- from the line before; returns the text and the one left open after it.
local function Spans(line, color)
    local body, open = {}, color
    local function Put(text)
        if text == "" then
            return
        end
        text = Escape(Clean(text))
        body[#body + 1] = open and ('<tspan fill="#%s">%s</tspan>'):format(open, text) or text
    end
    local at = 1
    while true do
        local s, e, code, arg = line:find("|([cTr])(.-)", at)
        if not s then
            break
        end
        Put(line:sub(at, s - 1))
        if code == "c" then
            local hex = line:match("^%x%x(%x%x%x%x%x%x)", e + 1)
            if hex then
                open = hex:lower()
                at = e + 9
            else
                Put("|c")
                at = e + 1
            end
        elseif code == "r" then
            open = nil
            at = e + 1
        else
            local path, stop = line:match("^(.-)|t()", e + 1)
            if path then
                local coin
                for key, value in pairs(COINS) do
                    if path:find(key, 1, true) then
                        coin = value
                    end
                end
                body[#body + 1] = coin and ('<tspan fill="#%s">%s</tspan>'):format(coin[2], coin[1])
                    or '<tspan fill="#9a9a9a">&#9632;</tspan>'
                at = stop
            else
                Put("|T")
                at = e + 1
            end
        end
    end
    Put(line:sub(at))
    return table.concat(body), open
end
-- (Spans reads "|c", "|r" and "|T" itself; "||" stays for Clean, as "|".)

-- `line` cut to `width` (its own units) with "...", as the game cuts it,
-- its escape codes kept.
local function Cut(w, line, width)
    if TextWidth(w, Clean(line)) <= width + 0.5 then
        return line
    end
    local kept, shown, at = {}, "", 1
    while at <= #line do
        local rest = line:sub(at)
        local code = rest:match("^|c%x%x%x%x%x%x%x%x") or rest:match("^|r") or rest:match("^|H.-|h")
            or rest:match("^|h")
        local piece = code or rest:match("^|T.-|t") or rest:match("^||") or rest:match("^[^\128-\191][\128-\191]*")
            or rest:sub(1, 1)
        if not code then
            local longer = shown .. piece
            if TextWidth(w, Clean(longer) .. "...") > width then
                break
            end
            shown = longer
        end
        kept[#kept + 1] = piece
        at = at + #piece
    end
    return table.concat(kept) .. "..."
end

-- What a text `w` draws: its lines, each line's estimated width, the box
-- (rect) and where the lines sit in it (rect), and its problems.
local function Layout(w, r)
    local scale = Scale(w)
    local fixedWidth = FixedWidth(w)
    local box = fixedWidth and (r[3] - r[1]) / scale or nil
    local oneLine = w._kind == "EditBox" and not w._multiLine -- (it scrolls across instead)
    local lines = Wrap(w, w._text, not oneLine and box or nil)
    local step = LineStep(w)
    local issues = {}
    local short = Clean((w._text:gsub("|T.-|t", "#"):gsub("\n", " ")))
    if #short > 48 then
        short = short:sub(1, 45):gsub("[\192-\255][\128-\191]*$", "") .. "..."
    end
    if box then
        for index, line in ipairs(lines) do
            local width = TextWidth(w, Clean(line))
            if width > box + SLACK then
                if w._nowrap or oneLine then
                    issues[#issues + 1] = (oneLine and "text longer than its box: %q needs %d px, has %d"
                        or "text cut: %q needs %d px, has %d"):format(short, width, box)
                    lines[index] = Cut(w, line, box)
                else
                    issues[#issues + 1] = ("a word wider than its box: %q needs %d px, has %d"):format(short, width, box)
                end
            end
        end
    end
    local most = Shown(w, #lines)
    if most < #lines then
        issues[#issues + 1] = ("text cut: %q needs %d lines, has %d"):format(short, #lines, most)
        for index = #lines, most + 1, -1 do
            table.remove(lines, index)
        end
        lines[most] = Cut(w, lines[most] .. "...", box or 1e9)
    end
    local boxHeight = (r[4] - r[2]) / scale
    if FixedHeight(w) and HasText(w) and #lines * step > boxHeight + SLACK + 2 then
        local room = math.max(1, math.floor((boxHeight + 2) / step))
        if room < #lines then
            issues[#issues + 1] = ("text cut: %q needs %d lines, has room for %d"):format(short, #lines, room)
            for index = #lines, room + 1, -1 do
                table.remove(lines, index)
            end
            lines[room] = Cut(w, lines[room] .. "...", box or 1e9)
        end
    end
    -- Where the lines sit: across by the justification (the game's default
    -- is the middle), down by the vertical one (the middle too). An edit box
    -- starts at its left, and a multi-line one at its top.
    local widest = 0
    for _, line in ipairs(lines) do
        widest = math.max(widest, TextWidth(w, Clean(line)))
    end
    local edit = w._kind == "EditBox"
    local justify = w._justify or (edit and "LEFT") or "CENTER"
    local justifyV = w._justifyV or (edit and w._multiLine and "TOP") or "MIDDLE"
    local width, height = widest * scale, #lines * step * scale
    local left = justify == "LEFT" and r[1] or justify == "RIGHT" and r[3] - width or (r[1] + r[3] - width) / 2
    local top = justifyV == "TOP" and r[4] or justifyV == "BOTTOM" and r[2] + height or (r[2] + r[4] + height) / 2
    return { lines = lines, justify = justify, scale = scale, step = step, short = short, issues = issues,
        extent = { left, top - height, left + width, top } }
end

-- Stand-ins for the game's files the classic theme draws (TiboKit/Theme.lua's
-- ART), by lower-case path: approximations from what the classic game's
-- interface looks like, as the files are in the client's archives, not here.
-- Each is { w = , h = , shapes = } in the file's texels (y down, as
-- SetTexCoord's): { "rect", x, y, width, height, fill, radius },
-- { "circle", x, y, radius, fill }, { "poly", { x1, y1, x2, y2, ... }, fill };
-- a fill is "rrggbb" or "rrggbbaa", or a gradient { "v" (down) or "h"
-- (across), fill, fill, ... }, its stops evenly spaced.
local FILES = {}
local function File(path, w, h, shapes)
    FILES[path:lower()] = { key = path:lower(), w = w, h = h, shapes = shapes }
end

-- A backdrop's edge file (Kit.Border cuts it): eight square pieces `size`
-- texels in a row, left, right, top, bottom, then the top left, top right,
-- bottom left and bottom right corners; the top piece is the left one
-- turned, the bottom the right one. `stripes`, { width, fill } outermost
-- first, run along each piece's outer sides from where the cut starts, a
-- sixteenth in; the corners are chamfered.
local function EdgeFile(size, stripes)
    local shapes, cut = {}, size / 16 * 2 + size / 4 -- (the chamfer: x + y = cut)
    -- Points given in a top left piece, put in piece `piece`, mirrored.
    local function Put(piece, flipX, flipY, points)
        local list = {}
        for index = 1, #points, 2 do
            list[index] = (piece - 1) * size + (flipX and size - points[index] or points[index])
            list[index + 1] = flipY and size - points[index + 1] or points[index + 1]
        end
        return list
    end
    local at = size / 16
    for _, stripe in ipairs(stripes) do
        local a, b, fill = at, at + stripe[1], stripe[2]
        for piece, flip in ipairs({ false, true, false, true }) do
            shapes[#shapes + 1] = { "poly", Put(piece, flip, false, { a, 0, b, 0, b, size, a, size }), fill }
        end
        -- The band round the outer corner, without what is past the chamfer.
        local outer = 2 * a < cut and { cut - a, a, a, cut - a } or { a, a }
        local inner = 2 * b < cut and { b, cut - b, cut - b, b } or { b, b }
        local points = { size, a }
        for _, list in ipairs({ outer, { a, size, b, size }, inner, { size, b } }) do
            for _, value in ipairs(list) do
                points[#points + 1] = value
            end
        end
        for index, flips in ipairs({ { false, false }, { true, false }, { false, true }, { true, true } }) do
            shapes[#shapes + 1] = { "poly", Put(4 + index, flips[1], flips[2], points), fill }
        end
        at = b
    end
    return 8 * size, size, shapes
end

-- Windows: the dialog box's grey metal edge over its dark fill.
File([[Interface\DialogFrame\UI-DialogBox-Border]], EdgeFile(32, { { 1, "121212" }, { 1.5, "505050" },
    { 2, "8e8e8e" }, { 2, "c4c4c4" }, { 1.5, "a2a2a2" }, { 1.5, "6c6c6c" }, { 1.5, "2a2a2a" } }))
File([[Interface\DialogFrame\UI-DialogBox-Background-Dark]], 64, 64, { { "rect", 0, 0, 64, 64, "000000c0" } })
-- Cards, lists, menus and tall edit boxes: the tooltip's thin light edge,
-- which the kit tints.
File([[Interface\Tooltips\UI-Tooltip-Border]], EdgeFile(16, { { 0.8, "484848" }, { 1.8, "e6e6e6" },
    { 1.4, "949494" } }))
File([[Interface\Common\UI-TooltipDivider-Transparent]], 128, 16, { { "rect", 0, 7, 128, 1.6,
    { "h", "8c8c8c00", "8c8c8cc8", "8c8c8cc8", "8c8c8cc8", "8c8c8cc8", "8c8c8cc8", "8c8c8c00" } } })
-- A soft light across a row, added (the kit tints a picked row gold).
File([[Interface\QuestFrame\UI-QuestTitleHighlight]], 128, 16, { { "rect", 0, 0, 128, 16,
    { "v", "1c1c20", "4c4c54", "1c1c20" } } })

-- The red panel button, its face the top left 80 by 22 texels: a dark
-- outline, a gold rim lit from above, the face; the light is added.
local function PanelButton(rim, face, shine)
    local shapes = {
        { "rect", 0.5, 0.5, 79, 21, "1a0a04", 3.5 },
        { "rect", 1.5, 1.5, 77, 19, { "v", rim[1], rim[2] }, 3 },
        { "rect", 3, 3, 74, 16, { "v", face[1], face[2], face[3] }, 2 },
    }
    if shine then
        shapes[4] = { "rect", 4, 3.6, 72, 2.4, shine, 1.2 }
    end
    return 128, 32, shapes
end
File([[Interface\Buttons\UI-Panel-Button-Up]], PanelButton({ "d8b458", "86661f" }, { "b81c10", "8a0e08", "540604" },
    "ff806040"))
File([[Interface\Buttons\UI-Panel-Button-Down]], PanelButton({ "a88a40", "6a5220" }, { "460504", "720b07", "8a1008" }))
File([[Interface\Buttons\UI-Panel-Button-Disabled]], PanelButton({ "6e6e6e", "464646" },
    { "3c3c3c", "2a2a2a", "1e1e1e" }))
File([[Interface\Buttons\UI-Panel-Button-Highlight]], 128, 32, {
    { "rect", 1.5, 1.5, 77, 19, "8a7038", 3 },
    { "rect", 3, 3, 74, 16, { "v", "302810", "100c06", "302810" }, 2 },
})
-- The close button: red, a gold rim and a gold cross.
File([[Interface\Buttons\UI-Panel-MinimizeButton-Up]], 32, 32, {
    { "rect", 6, 6, 20, 20, "140804", 4 },
    { "rect", 7, 7, 18, 18, { "v", "d0ac50", "7a5c20" }, 3.5 },
    { "rect", 8.5, 8.5, 15, 15, { "v", "b01c10", "5a0604" }, 2.5 },
    { "poly", { 11, 12.6, 12.6, 11, 21, 19.4, 19.4, 21 }, "f6d04a" },
    { "poly", { 19.4, 11, 21, 12.6, 12.6, 21, 11, 19.4 }, "f6d04a" },
})
File([[Interface\Buttons\UI-Panel-MinimizeButton-Highlight]], 32, 32, { { "rect", 6, 6, 20, 20, "5a3c18", 4 } })
-- A resize grip: three pale strokes across its bottom right corner, darker
-- pressed, white added under the mouse.
local function Grabber(fill)
    local shapes = {}
    for index, at in ipairs({ 4, 8, 12 }) do
        shapes[index] = { "poly", { at, 16, 16, at, 16, at + 1.6, at + 1.6, 16 }, fill }
    end
    return 16, 16, shapes
end
File([[Interface\ChatFrame\UI-ChatIM-SizeGrabber-Up]], Grabber("c8c4b4"))
File([[Interface\ChatFrame\UI-ChatIM-SizeGrabber-Down]], Grabber("7a7668"))
File([[Interface\ChatFrame\UI-ChatIM-SizeGrabber-Highlight]], Grabber("ffffff70"))
-- The check box: dark, a bronze rim; its yellow check reaches out of it.
File([[Interface\Buttons\UI-CheckBox-Up]], 32, 32, {
    { "rect", 5, 5, 22, 22, "0a0806", 2.5 },
    { "rect", 6, 6, 20, 20, { "v", "b49a5c", "584222" }, 2 },
    { "rect", 8, 8, 16, 16, { "v", "040302", "1e1a14" }, 1 },
})
File([[Interface\Buttons\UI-CheckBox-Check]], 32, 32, {
    { "poly", { 6, 15.8, 10.6, 11.6, 14.6, 16.8, 24.4, 4.6, 28.8, 8.2, 15, 25.6 }, "3c2a04" },
    { "poly", { 8.2, 15.9, 10.8, 13.8, 14.7, 18.9, 24.6, 6.8, 26.8, 8.4, 15, 23.2 }, "ffd200" },
})
File([[Interface\Buttons\UI-CheckBox-Highlight]], 32, 32, { { "rect", 6, 6, 20, 20, "4a3c1c", 2 } })
-- The radio button's four 16-texel parts: the button, its dot and its
-- light (both added), unused.
File([[Interface\Buttons\UI-RadioButton]], 64, 16, {
    { "circle", 8, 8, 6.2, "0e0a06" },
    { "circle", 8, 8, 5.4, { "v", "c4a462", "584220" } },
    { "circle", 8, 8, 3.8, { "v", "050403", "1c1812" } },
    { "circle", 24, 8, 2.8, "c8b470" },
    { "circle", 40, 8, 6, "4a3c1c" },
})
-- The options slider: a thin grey edge round a dark bar, a silver knob.
File([[Interface\Buttons\UI-SliderBar-Border]], EdgeFile(8, { { 0.6, "282828" }, { 1, "a0a0a0" }, { 0.9, "585858" } }))
File([[Interface\Buttons\UI-SliderBar-Background]], 16, 16, { { "rect", 0, 0, 16, 16, "000000a8" } })
File([[Interface\Buttons\UI-SliderBar-Button-Horizontal]], 32, 32, {
    { "rect", 10.5, 7, 11, 18, "1a1a1a", 3 },
    { "rect", 11.5, 8, 9, 16, { "h", "8a8a8a", "e4e4e4", "9a9a9a" }, 2.5 },
})
-- The scroll bar's knob: a bronze pill.
File([[Interface\Buttons\UI-ScrollBar-Knob]], 32, 32, {
    { "rect", 8.5, 5, 15, 22, "1a1208", 5 },
    { "rect", 9.5, 6, 13, 20, { "h", "6a5230", "d0b070", "6a5230" }, 4.5 },
})
-- An edit box's frame, the top 20 texels: a light grey rim the kit tints
-- (gold with the focus) round a dark inside.
File([[Interface\Common\Common-Input-Border]], 128, 32, {
    { "rect", 0.5, 0.5, 127, 19, "1a1a1a", 4 },
    { "rect", 1.5, 1.5, 125, 17, { "v", "c8c8c8", "7a7a7a" }, 3.5 },
    { "rect", 3, 3, 122, 14, "0a0a0ae6", 2 },
})
-- A drop-down's frame (the kit cuts 17 to 112 across, 16 to 43 down): a
-- dull gold rim round a dark slot; its arrow, a gold-rimmed button.
File([[Interface\Glues\CharacterCreate\CharacterCreate-LabelFrame]], 128, 64, {
    { "rect", 17, 16, 95, 27, "0e0a06", 3.5 },
    { "rect", 18, 17, 93, 25, { "v", "b89848", "6a5426" }, 3 },
    { "rect", 19.8, 18.8, 89.4, 21.4, { "v", "1a140c", "0c0906" }, 2 },
})
local function ChatArrow(outline, rim, face, arrow)
    return 32, 32, {
        { "rect", 3, 3, 26, 26, outline, 5 },
        { "rect", 4, 4, 24, 24, { "v", rim[1], rim[2] }, 4.5 },
        { "rect", 6, 6, 20, 20, { "v", face[1], face[2] }, 3.5 },
        { "poly", { 10, 12.5, 22, 12.5, 16, 20 }, arrow },
    }
end
File([[Interface\ChatFrame\UI-ChatIcon-ScrollDown-Up]], ChatArrow("120a04", { "d0ac50", "6a5020" },
    { "4a2a10", "24140a" }, "ffd200"))
File([[Interface\ChatFrame\UI-ChatIcon-ScrollDown-Disabled]], ChatArrow("101010", { "8a8a8a", "484848" },
    { "343434", "1c1c1c" }, "6a6a6a"))
File([[Interface\Buttons\UI-Common-MouseHilight]], 32, 32, { { "rect", 4, 4, 24, 24, "5a4a2a", 5 } })
-- The header's tabs: brown, rounded at the top and open below, the open
-- one lighter with a gold rim.
local function OptionsTab(rim, face)
    return 128, 24, {
        { "rect", 3, 3, 122, 30, "140c06", 6 },
        { "rect", 4, 4, 120, 30, { "v", rim[1], rim[2] }, 5.5 },
        { "rect", 6, 6, 116, 30, { "v", face[1], face[2] }, 4 },
    }
end
File([[Interface\OptionsFrame\UI-OptionsFrame-InActiveTab]], OptionsTab({ "7e6c48", "4a3c26" }, { "3a2412", "1c1209" }))
File([[Interface\OptionsFrame\UI-OptionsFrame-ActiveTab]], OptionsTab({ "dcbc62", "8c6e30" }, { "6e4624", "3c2614" }))
File([[Interface\PaperDollInfoFrame\UI-Character-Tab-Highlight]], 128, 24, { { "rect", 4, 4, 120, 20, "5a4a2a", 5 } })

-- This picture's stand-in patterns: their SVG, and [file, tint, grey] = id.
local patterns, patternIds = {}, {}

-- The id of a pattern of `file`, its colours greyed with `grey` and
-- multiplied by `tint`: the whole file in one unit square, repeated.
local function Pattern(file, tint, grey)
    local key = ("%s|%.3f,%.3f,%.3f|%s"):format(file.key, tint[1], tint[2], tint[3], tostring(grey))
    if patternIds[key] then
        return patternIds[key]
    end
    local id = "s" .. (#patterns + 1)
    patternIds[key] = id
    local function Shade(hex)
        local c = {}
        for index = 1, 4 do
            c[index] = tonumber(hex:sub(index * 2 - 1, index * 2), 16)
            c[index] = c[index] and c[index] / 255 or 1
        end
        if grey then -- (as SetDesaturated: the colour's lightness)
            c[1] = 0.3 * c[1] + 0.59 * c[2] + 0.11 * c[3]
            c[2], c[3] = c[1], c[1]
        end
        return Hex({ c[1] * tint[1], c[2] * tint[2], c[3] * tint[3] }), c[4]
    end
    local gradients, body = {}, {}
    local function Fill(fill)
        if type(fill) == "string" then
            local color, alpha = Shade(fill)
            return alpha < 1 and ('fill="%s" fill-opacity="%.2f"'):format(color, alpha) or ('fill="%s"'):format(color)
        end
        local stops = {}
        for index = 2, #fill do
            local color, alpha = Shade(fill[index])
            stops[#stops + 1] = ('<stop offset="%.3g" stop-color="%s" stop-opacity="%.2f"/>')
                :format((index - 2) / (#fill - 2), color, alpha)
        end
        local gradient = ("%s-%d"):format(id, #gradients + 1)
        gradients[#gradients + 1] = ('<linearGradient id="%s" x2="%d" y2="%d">%s</linearGradient>')
            :format(gradient, fill[1] == "h" and 1 or 0, fill[1] == "v" and 1 or 0, table.concat(stops))
        return ('fill="url(#%s)"'):format(gradient)
    end
    for _, shape in ipairs(file.shapes) do
        if shape[1] == "rect" then
            body[#body + 1] = ('<rect x="%g" y="%g" width="%g" height="%g" rx="%g" %s/>')
                :format(shape[2], shape[3], shape[4], shape[5], shape[7] or 0, Fill(shape[6]))
        elseif shape[1] == "circle" then
            body[#body + 1] = ('<circle cx="%g" cy="%g" r="%g" %s/>'):format(shape[2], shape[3], shape[4], Fill(shape[5]))
        else
            local points = {}
            for index = 1, #shape[2], 2 do
                points[#points + 1] = ("%g,%g"):format(shape[2][index], shape[2][index + 1])
            end
            body[#body + 1] = ('<polygon points="%s" %s/>'):format(table.concat(points, " "), Fill(shape[3]))
        end
    end
    patterns[#patterns + 1] = ('<pattern id="%s" patternUnits="userSpaceOnUse" width="1" height="1" viewBox="0 0 %g %g" preserveAspectRatio="none">%s%s</pattern>')
        :format(id, file.w, file.h, table.concat(gradients), table.concat(body))
    return id
end

-- The SVG of texture `w` drawn with stand-in `file`: the part of the file
-- its texture coordinates name (four values, or eight for a turned piece),
-- mapped onto the box at x, y, repeated past the file's edges (as "REPEAT"
-- does); an added (SetBlendMode "ADD") one lightens what is under it.
local function StandInSVG(w, file, tint, x, y, width, height, opacity, clip, title)
    local c = w._coord or {}
    local ul, ll, ur, lr
    if #c >= 8 then
        ul, ll, ur, lr = { c[1], c[2] }, { c[3], c[4] }, { c[5], c[6] }, { c[7], c[8] }
    else
        local left, right, top, bottom = c[1] or 0, c[2] or 1, c[3] or 0, c[4] or 1
        ul, ll, ur, lr = { left, top }, { left, bottom }, { right, top }, { right, bottom }
    end
    -- The file's point at the box's top left, and its steps across and down.
    local a1, b1, a2, b2 = ur[1] - ul[1], ur[2] - ul[2], ll[1] - ul[1], ll[2] - ul[2]
    local det = a1 * b2 - a2 * b1
    if math.abs(det) < 1e-12 then
        return nil
    end
    local A, B, C, D = width * b2 / det, -height * b1 / det, -width * a2 / det, height * a1 / det
    local E, F = x - (A * ul[1] + C * ul[2]), y - (B * ul[1] + D * ul[2])
    local u0, u1 = math.min(ul[1], ll[1], ur[1], lr[1]), math.max(ul[1], ll[1], ur[1], lr[1])
    local v0, v1 = math.min(ul[2], ll[2], ur[2], lr[2]), math.max(ul[2], ll[2], ur[2], lr[2])
    local add = w._blend == "ADD" and ' style="mix-blend-mode:screen;mix-blend-mode:plus-lighter"' or ""
    return ('<g opacity="%.2f"%s%s><title>%s</title><rect x="%.6g" y="%.6g" width="%.6g" height="%.6g" transform="matrix(%.6g %.6g %.6g %.6g %.6g %.6g)" fill="url(#%s)"/></g>')
        :format(opacity, clip, add, Escape(title), u0, v0, u1 - u0, v1 - v0, A, B, C, D, E, F,
            Pattern(file, tint, w._grey))
end

-- The SVG of a texture `w` at x, y (size width, height), or nil.
local function TextureSVG(w, x, y, width, height, opacity, clip)
    local tint = w._vc or { 1, 1, 1, 1 }
    opacity = opacity * (tint[4] or 1)
    local box = ('x="%.1f" y="%.1f" width="%.1f" height="%.1f"%s'):format(x, y, width, height, clip)
    if w._c then
        local c = { w._c[1] * tint[1], w._c[2] * tint[2], w._c[3] * tint[3] }
        return ('<rect %s fill="%s" fill-opacity="%.2f"/>'):format(box, Hex(c), w._c[4] * opacity)
    end
    local path = tostring(w._tex)
    local title = path
    if w._coord then
        local coord = {}
        for index, value in ipairs(w._coord) do
            coord[index] = ("%.3g"):format(value)
        end
        title = title .. ", SetTexCoord(" .. table.concat(coord, ", ") .. ")"
    end
    local file = FILES[(path:lower():gsub("/", "\\"))]
    if file then
        return StandInSVG(w, file, tint, x, y, width, height, opacity, clip, title)
    end
    -- By file path or ID: an icon a hue of its own, anything else neutral,
    -- both outlined and tinted by the vertex colour. A piece cut with
    -- SetTexCoord keeps its own place and size.
    local icon = type(w._tex) == "number" or path:lower():find("^interface[\\/]icons[\\/]")
    local base
    if icon then
        local hue = 0
        for index = 1, #path do
            hue = (hue * 31 + path:byte(index)) % 360
        end
        local grey = w._grey and 0 or 45
        base = { hue = hue, saturation = grey }
    end
    local fill
    if base then
        fill = ("hsl(%d,%d%%,%d%%)"):format(base.hue, base.saturation, 45)
        if tint[1] ~= 1 or tint[2] ~= 1 or tint[3] ~= 1 then
            fill = Hex({ 0.55 * tint[1], 0.55 * tint[2], 0.55 * tint[3] })
        end
    else
        fill = Hex({ 0.33 * tint[1], 0.33 * tint[2], 0.34 * tint[3] })
    end
    return ('<rect %s fill="%s" fill-opacity="%.2f" stroke="#a8a8a8" stroke-opacity="%.2f" stroke-width="0.5"><title>%s</title></rect>')
        :format(box, fill, opacity, opacity, Escape(title))
end

-- The SVG of a text `w` laid out as `layout`.
local function TextSVG(w, layout, ToX, ToY, clip)
    local size = FontSize(w) * layout.scale
    local color = w._tc and Hex(w._tc) or "#ffffff"
    local anchor = layout.justify == "CENTER" and ' text-anchor="middle"' or layout.justify == "RIGHT"
        and ' text-anchor="end"' or ""
    local e = layout.extent
    local x = layout.justify == "LEFT" and e[1] or layout.justify == "RIGHT" and e[3] or (e[1] + e[3]) / 2
    local weight = (w._font == "GameFontNormal" or w._font == "GameFontNormalLarge") and ' font-weight="600"' or ""
    local outline = w._outline and ' stroke="#000" stroke-width="2.4" paint-order="stroke" stroke-linejoin="round"' or ""
    local svg, open = {}, nil
    for index, line in ipairs(layout.lines) do
        local body
        body, open = Spans(line, open)
        -- Drawn as wide as it is estimated, so the picture shows what the
        -- problems are measured on.
        local length = TextWidth(w, Clean(line)) * layout.scale
        local stretch = length > 0 and (' textLength="%.1f" lengthAdjust="spacingAndGlyphs"'):format(length) or ""
        svg[#svg + 1] = ('<text x="%.1f" y="%.1f" font-family="Verdana, Geneva, DejaVu Sans, sans-serif" font-size="%.1f" fill="%s" fill-opacity="%.2f"%s%s%s%s%s>%s</text>')
            :format(ToX(x), ToY(e[4]) + size * 0.85 + (index - 1) * layout.step * layout.scale, size, color,
                Alpha(w), anchor, weight, outline, stretch, clip, body)
    end
    return table.concat(svg, "\n")
end

-- Whether `w` is `ancestor` or inside it.
local function Inside(w, ancestor)
    while w do
        if w == ancestor then
            return true
        end
        w = w._parent
    end
    return false
end

local function Overlap(a, b)
    return math.min(a[3], b[3]) - math.max(a[1], b[1]) > SLACK and math.min(a[4], b[4]) - math.max(a[2], b[2]) > SLACK
end

local function Outside(r, bounds)
    return r[1] < bounds[1] - SLACK or r[3] > bounds[3] + SLACK or r[2] < bounds[2] - SLACK or r[4] > bounds[4] + SLACK
end

-- A name a human can find `w` by: its global name, its label or its kind.
local function Describe(w)
    if w._name then
        return w._name
    end
    local label = w.text and type(w.text) == "table" and w.text._text or w.label and type(w.label) == "table"
        and w.label._text
    if HasText(w) and w._text ~= "" then
        label = w._text
    end
    if label and label ~= "" then
        label = Clean(label:gsub("|T.-|t", "#"):gsub("\n", " "))
        if #label > 32 then
            label = label:sub(1, 29):gsub("[\192-\255][\128-\191]*$", "") .. "..."
        end
        return ("%s %q"):format(w._kind, label)
    end
    return w._kind
end

-- Draws the frames `spec.roots` (a window, then its docked panel) with all
-- they hold that is shown into `<out>/<name>.svg`, and lists its problems
-- under the headings `spec.window` and `spec.tab`. With `spec.screen` the
-- picture is the whole screen (UIParent) instead of the window. A window
-- whose scale is not `spec.scale` (default 1) is a problem; `spec.zoom`
-- magnifies the picture; `spec.free` skips the window-bounds and
-- text-edge checks (for frames placed loose on the screen). Returns the
-- problems, each { text, x, y, width, height } in the picture's pixels.
function Draw.Render(name, spec)
    local roots = spec.roots
    for _, w in ipairs(all) do
        if w._thumb and w._frame then
            PlaceThumb(w)
        end
    end
    cache = {}
    local problems = {}
    local function Problem(text, r)
        problems[#problems + 1] = { text = text, rect = r }
    end

    -- The picture: the windows and a margin, or the screen.
    local view
    for _, root in ipairs(roots) do
        local r = Rect(root)
        if r then
            view = view and { math.min(view[1], r[1]), math.min(view[2], r[2]), math.max(view[3], r[3]),
                math.max(view[4], r[4]) } or { r[1], r[2], r[3], r[4] }
        end
    end
    assert(view, "nothing to draw for " .. name)
    if spec.screen then
        view = { 0, 0, UIParent._w, UIParent._h }
    else
        view = { view[1] - MARGIN, view[2] - MARGIN, view[3] + MARGIN, view[4] + MARGIN }
    end
    local function ToX(x) return x - view[1] end
    local function ToY(y) return view[4] - y end
    local function Box(r) return { ToX(r[1]), ToY(r[4]), r[3] - r[1], r[4] - r[2] } end

    -- What is drawn, in the game's order: strata, frame level, frame, layer.
    local function Root(w)
        local found
        for _, root in ipairs(roots) do
            if Inside(w, root) and (not found or Inside(root, found)) then
                found = root
            end
        end
        return found
    end
    local list = {}
    for _, w in ipairs(all) do
        local root = Root(w)
        if root and Visible(w) then
            local r = Rect(w)
            local clip = r and Clip(w)
            local shown = r and Intersect(r, clip)
            local drawn = Alpha(w) > 0 and (w._kind == "Texture" and (w._c or w._tex and not w._highlight)
                or HasText(w) and (w._text or "") ~= "")
            if shown and (drawn or w._frame) then
                local frame = FrameOf(w)
                list[#list + 1] = { w = w, r = r, clip = clip, shown = shown, root = root, drawn = drawn,
                    strata = Strata(frame), level = Level(frame), frame = frame._order,
                    layer = w._frame and 5 or w._layer, order = w._order }
            end
        end
    end
    table.sort(list, function(a, b)
        if a.strata ~= b.strata then return a.strata < b.strata end
        if a.level ~= b.level then return a.level < b.level end
        if a.frame ~= b.frame then return a.frame < b.frame end
        if a.layer ~= b.layer then return a.layer < b.layer end
        return a.order < b.order
    end)

    local width, height = view[3] - view[1], view[4] - view[2]
    local zoom = spec.zoom or 1
    local svg = { ('<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" viewBox="0 0 %d %d">')
        :format(width * zoom, height * zoom, width, height) }
    svg[#svg + 1] = ('<rect width="%d" height="%d" fill="#3b4a3a"/>'):format(width, height)
    if spec.screen then
        svg[#svg + 1] = ('<rect x="0.5" y="0.5" width="%d" height="%d" fill="none" stroke="#d0d0d0"/>')
            :format(width - 1, height - 1)
    end
    local clips, defs = {}, {}
    patterns, patternIds = {}, {}
    local function ClipRef(clip)
        if not clip then
            return ""
        end
        local box = Box(clip)
        local key = ("%.1f,%.1f,%.1f,%.1f"):format(box[1], box[2], box[3], box[4])
        if not clips[key] then
            defs[#defs + 1] = key
            clips[key] = "c" .. #defs
        end
        return (' clip-path="url(#%s)"'):format(clips[key])
    end
    local body = {}
    local texts = {}
    for _, item in ipairs(list) do
        local w, r = item.w, item.r
        local clip = ClipRef(item.clip)
        if w._kind == "Texture" and item.drawn then
            local b = Box(r)
            body[#body + 1] = TextureSVG(w, b[1], b[2], b[3], b[4], Alpha(w), clip)
        elseif HasText(w) and item.drawn then
            local layout = Layout(w, r)
            texts[w] = layout
            body[#body + 1] = TextSVG(w, layout, ToX, ToY, clip)
            for _, issue in ipairs(layout.issues) do
                Problem(issue, Intersect(r, item.clip) or r)
            end
        end
    end
    if #defs > 0 or #patterns > 0 then
        svg[#svg + 1] = "<defs>"
        for index, key in ipairs(defs) do
            local x, y, w, h = key:match("([^,]+),([^,]+),([^,]+),([^,]+)")
            svg[#svg + 1] = ('<clipPath id="c%d"><rect x="%s" y="%s" width="%s" height="%s"/></clipPath>')
                :format(index, x, y, w, h)
        end
        for _, pattern in ipairs(patterns) do
            svg[#svg + 1] = pattern
        end
        svg[#svg + 1] = "</defs>"
    end
    for _, line in ipairs(body) do
        svg[#svg + 1] = line
    end
    svg[#svg + 1] = "</svg>"
    local file = assert(io.open(out .. "/" .. name .. ".svg", "w"))
    file:write(table.concat(svg, "\n"), "\n")
    file:close()

    -- Problems. A text past an edge: across, of the nearest frame it is in
    -- that has a size; either way, of the nearest surface (a frame with the
    -- kit's skin, or the window). A text wholly outside its frame was put
    -- there (a label beside a slider); a frame's height is often nominal (a
    -- row's, its text wrapping under it).
    local function Surface(w)
        return w.bg ~= nil or w == Root(w)
    end
    local function Holder(w, test)
        local v = w._parent
        while v and v ~= UIParent do
            local r = Rect(v)
            if r and r[3] - r[1] >= 2 and r[4] - r[2] >= 2 and test(v) then
                return v, r
            end
            v = v._parent
        end
    end
    for _, item in ipairs(list) do
        -- (an edit box is a frame: out of its window, below)
        local layout = not spec.free and not item.w._frame and texts[item.w]
        if layout and #layout.issues == 0 and not (item.clip and Outside(layout.extent, item.clip)) then
            local e = layout.extent
            local frame, r = Holder(item.w, function() return true end)
            local past = frame and Intersect(e, r) and (e[1] < r[1] - SLACK or e[3] > r[3] + SLACK)
            if not past then
                frame, r = Holder(item.w, Surface)
                past = frame and Intersect(e, r) and Outside(e, r)
            end
            if past then
                Problem(("text past the edge of %s: %q"):format(Describe(frame), layout.short),
                    Intersect(e, item.clip) or e)
            end
        end
    end
    -- On top of each other, by what each shows: a text or a control with a
    -- text or a control (not one in the other); surfaces, and a surface and
    -- a control, that share a parent. Only in the same strata: the game
    -- draws a higher one over a lower one (a pop-up over its window).
    -- (a control stands for the texts in it: one sticking out of it is past
    -- its edge)
    local function Control(w)
        return w._frame and (CONTROLS[w._kind] or w._scripts.OnClick) and true or false
    end
    local function InControl(w)
        local v = w._parent
        while v and v ~= UIParent do
            if Control(v) then
                return true
            end
            v = v._parent
        end
        return false
    end
    local shapes = {}
    for _, item in ipairs(list) do
        local w = item.w
        local kind = texts[w] and not w._frame and not InControl(w) and "text" or Control(w) and "control"
            or w._frame and w.bg and "surface"
        local shape = kind == "text" and Intersect(texts[w].extent, item.clip) or kind and item.shown
        if shape and w ~= item.root then
            shapes[#shapes + 1] = { w = w, r = shape, kind = kind, strata = item.strata }
        end
    end
    for i = 1, #shapes do
        local a = shapes[i]
        for j = i + 1, #shapes do
            local b = shapes[j]
            local pair = a.kind ~= "surface" and b.kind ~= "surface"
                or a.w._parent == b.w._parent and (a.kind ~= "text" and b.kind ~= "text")
            if pair and a.strata == b.strata and Overlap(a.r, b.r) and not Inside(a.w, b.w) and not Inside(b.w, a.w) then
                Problem(("overlap: %s and %s"):format(Describe(a.w), Describe(b.w)), Intersect(a.r, b.r))
            end
        end
    end
    -- A frame out of its window (or docked panel), the outermost only, and
    -- not one a scroll frame cuts; a window off the screen.
    local out_ = {}
    for _, item in ipairs(list) do
        local w = item.w
        if not spec.free and w._frame and w ~= item.root and not item.clip and item.r[3] - item.r[1] > 0
            and item.r[4] - item.r[2] > 0 then
            local outer = false
            for parent in pairs(out_) do
                if Inside(w, parent) then
                    outer = true
                end
            end
            local bounds = Rect(item.root)
            if not outer and Root(w) == item.root and Outside(item.r, bounds) then
                out_[w] = true
                Problem(("out of its window: %s"):format(Describe(w)), item.r)
            end
        end
    end
    local screen = { 0, 0, UIParent._w, UIParent._h }
    for _, root in ipairs(roots) do
        local r = Rect(root)
        if r and Outside(r, screen) then
            Problem(("off the screen: %s"):format(Describe(root)), r)
        end
        if spec.scale and math.abs(Scale(root) - spec.scale) > 0.001 then
            Problem(("drawn at %d%%, not %d%%: %s"):format(Scale(root) * 100 + 0.5, spec.scale * 100 + 0.5,
                Describe(root)), r)
        end
    end
    cache = nil

    -- Sorted, in the picture's pixels, without repeats.
    local seen, sorted = {}, {}
    for _, p in ipairs(problems) do
        local b = Box(p.rect)
        local key = p.text .. ("@%d,%d"):format(b[1], b[2])
        if not seen[key] then
            seen[key] = true
            sorted[#sorted + 1] = { text = p.text, x = b[1], y = b[2], width = b[3], height = b[4] }
        end
    end
    table.sort(sorted, function(a, b)
        if math.floor(a.y) ~= math.floor(b.y) then return a.y < b.y end
        if math.floor(a.x) ~= math.floor(b.x) then return a.x < b.x end
        return a.text < b.text
    end)
    local scales = {}
    for _, root in ipairs(roots) do
        scales[#scales + 1] = math.floor(Scale(root) * 100 + 0.5)
    end
    entries[#entries + 1] = { name = name, window = spec.window, tab = spec.tab, problems = sorted,
        width = width, height = height, scale = scales[1], screen = spec.screen }
    return sorted
end

-- The index ------------------------------------------------------------------

-- Draws every card of the tour of `frame` (TiboKit's Kit.Tour), shown now,
-- as <prefix>-tour-<n>, under the heading `window`.
function Draw.Tour(frame, prefix, window)
    TiboKit.StartTour(frame)
    local card
    for _, w in ipairs(all) do
        if w._frame and w._parent == frame and w.skip and w.count then
            card = w
        end
    end
    local index = 1
    while card:IsShown() do
        Draw.Pump()
        Draw.Settle()
        Draw.Render(("%s-tour-%d"):format(prefix, index), { window = window,
            tab = ("Tour %d: %s"):format(index, card.title:GetText()), roots = { frame, card }, scale = 1 })
        card.next._scripts.OnClick(card.next, "LeftButton")
        index = index + 1
    end
end

-- Writes `<out>/index.part.html` (index.<part>.part.html with Setup's
-- `part`): the notes, headings, pictures and problems of this run, for
-- tools/render.sh to put under the addon's heading; and prints the problems.
function Draw.Finish()
    local html = {}
    for _, note in ipairs(notes) do
        html[#html + 1] = ('<p class="note">%s</p>'):format(Escape(note))
        io.write(addon, ": ", note, "\n")
    end
    local window
    for _, entry in ipairs(entries) do
        if entry.window ~= window then
            window = entry.window
            html[#html + 1] = ("<h3>%s</h3>"):format(Escape(window))
        end
        local file = addon .. "/" .. entry.name .. ".svg"
        local heading = entry.tab and Escape(entry.tab) or ""
        local facts = ("%d x %d px%s"):format(entry.width, entry.height,
            entry.screen and ", the whole screen" or "")
        if entry.scale ~= 100 then
            facts = facts .. (", window at %d%%"):format(entry.scale)
        end
        html[#html + 1] = ('<h4>%s <small>%s</small></h4>'):format(heading, facts)
        html[#html + 1] = ('<div class="shot"><a href="%s"><img src="%s" alt="%s" loading="lazy"></a>')
            :format(file, file, Escape(entry.window .. (entry.tab and ", " .. entry.tab or "")))
        for index, p in ipairs(entry.problems) do
            html[#html + 1] = ('<span class="mark" style="left:%.2f%%;top:%.2f%%;width:%.2f%%;height:%.2f%%">%d</span>')
                :format(p.x / entry.width * 100, p.y / entry.height * 100, math.max(0.4, p.width / entry.width * 100),
                    math.max(0.4, p.height / entry.height * 100), index)
        end
        html[#html + 1] = "</div>"
        local where = entry.window .. (entry.tab and ", " .. entry.tab or "")
        if #entry.problems > 0 then
            html[#html + 1] = "<ol class=\"problems\">"
            for _, p in ipairs(entry.problems) do
                html[#html + 1] = ("<li>%s <small>at %d, %d</small></li>"):format(Escape(p.text), p.x, p.y)
                io.write(("%s, %s: %s (at %d, %d)\n"):format(addon, where, p.text, p.x, p.y))
            end
            html[#html + 1] = "</ol>"
        else
            html[#html + 1] = '<p class="clean">No problem found.</p>'
        end
    end
    local file = assert(io.open(out .. "/index." .. (part and part .. "." or "") .. "part.html", "w"))
    file:write(table.concat(html, "\n"), "\n")
    file:close()
    io.write(("%s%s: %d picture%s\n"):format(addon, part and " (" .. part .. ")" or "", #entries,
        #entries == 1 and "" or "s"))
end

return Draw
