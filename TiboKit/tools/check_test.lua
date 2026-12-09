-- Offline test of TiboKit's /tibo check (Check.lua) and of the comparison it
-- feeds (tools/methods_check.lua), not part of the addon. Loads the kit
-- against TiboRoleBind's game mock (the top of TiboRoleBind/tools/preview.lua,
-- up to where it loads the addons) and runs /tibo check: what it stores, that
-- it passes CreateFrame no template, that it moves and saves no window, the
-- listing of a widget whose __index is a table chained to another (the
-- mock's is a function, which it cannot list), and of the functions stored
-- on each widget itself, the game's GameTooltip given one here. Then runs
-- methods_check.lua on saved variables it writes in the game's format, in a
-- folder of its own under the repository's tmp/, removed at the end.
-- Usage (from the TiboKit folder, needs LuaJIT or Lua 5.1):
--   luajit tools/check_test.lua
-- License: GPL-3.0-or-later.

local function Read(path)
    local file = io.open(path)
    if not file then
        return nil
    end
    local text = file:read("*a")
    file:close()
    return text
end

local LUAJIT = arg[-1] or "luajit"
-- The mock: everything in preview.lua before it loads TiboKit and TiboRoleBind.
local preview = assert(Read("../TiboRoleBind/tools/preview.lua"), "run from the TiboKit folder")
local cut = assert(preview:find("\n-- TiboKit first", 1, true), "mock marker not found in preview.lua")
arg = { [0] = "preview" } -- (the mock reads its options from `arg`; defaults)
assert(loadstring(preview:sub(1, cut), "=mock"))()

local failures, checks = 0, 0
local function Check(ok, what)
    checks = checks + 1
    if not ok then
        failures = failures + 1
        io.write("FAIL: ", what, "\n")
    end
end
local function Same(a, b)
    if type(a) ~= "table" or type(b) ~= "table" then
        return a == b
    end
    for key, value in pairs(a) do
        if not Same(value, b[key]) then
            return false
        end
    end
    for key in pairs(b) do
        if a[key] == nil then
            return false
        end
    end
    return true
end

-- What the mock leaves out ------------------------------------------------------

-- Frames answer GetObjectType, GetNumPoints, GetPoint (the first point set)
-- and GetScript; RegisterEvent refuses the made-up event, as the game may.
-- A template, which the kit never passes, is kept in `templates`.
local CONTROL = "TIBOKIT_NO_SUCH_EVENT"
local made, templates = {}, {}
local MockCreateFrame = CreateFrame
function CreateFrame(kind, name, parent, template)
    if template ~= nil then
        templates[#templates + 1] = kind .. " (" .. tostring(template) .. ")"
    end
    local frame = MockCreateFrame(kind, name, parent, template)
    made[#made + 1] = frame
    function frame:GetObjectType() return kind end
    function frame:GetNumPoints() return #self._points end
    function frame:GetPoint()
        local p = self._points[1]
        if p then
            return p.point, p.rel, p.relPoint, p.x, p.y
        end
    end
    function frame:GetScript(script) return self._scripts[script] end
    function frame:RegisterEvent(event)
        if event == CONTROL then
            error("Attempt to register unknown event \"" .. event .. "\"", 0)
        end
    end
    return frame
end
GetBuildInfo = function() return "1.60.1", "70959", "Jan 1 2026", 16001 end

local printed = {}
print = function(...)
    local parts = {}
    for index = 1, select("#", ...) do
        parts[index] = tostring((select(index, ...)))
    end
    printed[#printed + 1] = table.concat(parts, " ")
end

local function Fire(event, arg1)
    for _, frame in ipairs(made) do
        if frame._scripts.OnEvent then
            frame._scripts.OnEvent(frame, event, arg1)
        end
    end
end

-- The kit, as the game loads it -------------------------------------------------

TiboKitDB = nil
local files = {}
local kitNs = {} -- (the game gives every file of an addon the same private table)
for line in io.lines("TiboKit.toc") do
    if line:match("%.lua$") then
        files[#files + 1] = line
        assert(loadfile(line))("TiboKit", kitNs)
    end
end
local Kit = TiboKit
Check(TiboKitCheckWindow == nil, "nothing is made as the kit loads")
Fire("ADDON_LOADED", "TiboKit")
Fire("PLAYER_LOGIN")

-- The events the kit's other files register under pcall, from their source:
-- each a list, `ipairs({ ... }) do pcall(<frame>.RegisterEvent`.
local events = {}
for _, file in ipairs(files) do
    if file ~= "Check.lua" then
        local source = assert(Read(file))
        local _, guarded = source:gsub("pcall%(%w+%.RegisterEvent", "")
        local lists = 0
        for list in source:gmatch("ipairs(%b())%s*do%s*pcall%(%w+%.RegisterEvent") do
            lists = lists + 1
            for event in list:gmatch("\"([%w_]+)\"") do
                events[#events + 1] = event
            end
        end
        Check(lists == guarded, file .. ": every event registered under pcall is in a list this test reads")
    end
end
Check(#events > 0, "the kit's lists of events registered under pcall are found")
events[#events + 1] = CONTROL

-- Every value a string, a number, a boolean or a table of them.
local function Plain(value)
    if type(value) ~= "table" then
        return type(value) == "string" or type(value) == "number" or type(value) == "boolean"
    end
    for key, item in pairs(value) do
        if not (type(key) == "string" or type(key) == "number") or not Plain(item) then
            return false
        end
    end
    return true
end

-- A first run: no Minimap, no C_EventUtils ---------------------------------------

local LABELS = { "Frame", "Button", "CheckButton", "EditBox", "ScrollFrame", "Slider", "Cooldown", "Texture",
    "FontString", "GameTooltip", "Minimap", "the game's GameTooltip" }
local LIVE = "the game's GameTooltip"
-- Each record's `own`: on every frame, what this test's CreateFrame stores
-- on it; nothing on a texture or a font string; on the game's tooltip, the
-- function stored on it here, as a template's mixin or another addon would.
local FRAME_OWN = { "GetNumPoints", "GetObjectType", "GetPoint", "GetScript", "RegisterEvent" }
local OWN = { Texture = {}, FontString = {}, [LIVE] = { "GetItem" } }
GameTooltip.GetItem = function() end
Minimap = nil
local count = #printed
local ok, err = pcall(Kit.RunCommand, "check")
Check(ok, "/tibo check runs: " .. tostring(err))
local check = type(TiboKitDB) == "table" and TiboKitDB.check
Check(type(check) == "table", "/tibo check writes TiboKitDB.check")
check = type(check) == "table" and check or { objects = {}, events = {}, window = {} }
Check(Plain(check), "only strings, numbers and booleans are stored")
Check(check.build == "1.60.1, 70959, Jan 1 2026, 16001" and type(check.at) == "number", "the build and the time")
Check(#check.objects == #LABELS, "one record per widget: " .. #check.objects)
for index, label in ipairs(LABELS) do
    local record = check.objects[index] or {}
    Check(record.label == label, "widget " .. index .. " is " .. label .. ": " .. tostring(record.label))
    if label == "Minimap" then
        Check(tostring(record.error):find("no Minimap$") and record.live == true and record.meta == nil,
            "no Minimap: its error recorded: " .. tostring(record.error))
        Check(record.own == nil and record.ownError == nil, "no Minimap: nothing stored on it read")
    else
        Check(record.error == nil, label .. ": no error: " .. tostring(record.error))
        Check(record.meta == "table" and record.index == "function" and record.methods == nil
            and record.live == (label == LIVE or nil), label .. ": the mock's __index is a function: nothing listed")
        Check(Same(record.own, OWN[label] or FRAME_OWN) and record.ownError == nil,
            label .. ": the functions stored on it, sorted: " .. table.concat(record.own or { "nil" }, ", "))
    end
end
Check(check.objects[1].type == "Frame" and check.objects[4].type == "EditBox" and check.objects[8].type == nil,
    "GetObjectType's answer, left out when nil")
Check(#templates == 0, "no template passed to CreateFrame: " .. table.concat(templates, ", "))
Check(#check.events == #events, "one record per event: " .. #check.events)
for index, name in ipairs(events) do
    local record = check.events[index] or {}
    Check(record.name == name, "event " .. index .. " is " .. name .. ": " .. tostring(record.name))
    if name == CONTROL then
        Check(record.registered == false and record.error == "Attempt to register unknown event \"" .. CONTROL .. "\"",
            "the made-up event is refused, its error recorded")
    else
        Check(record.registered == true and record.error == nil, name .. " registers")
    end
    Check(record.valid == nil and record.validError == nil, name .. ": no C_EventUtils, no validity")
end
local window = check.window
Check(window.error == nil, "the window probe runs: " .. tostring(window.error))
Check(window.numPoints == 1 and window.point == "CENTER" and window.relativeTo == "UIParent"
    and window.relativePoint == "CENTER" and window.x == 0 and window.y == 0, "the window's place")
Check(window.scale == 1 and window.effectiveScale == 1 and window.screenScale == 1, "the window's scale")
Check(window.ownStop == true and window.dragStop == true, "the kit's drag stop is in place")
Check(TiboKitCheckWindow and not TiboKitCheckWindow:IsShown(), "the window is never shown")
Check(TiboKitDB.windows == nil and TiboKitDB.scale == nil, "no place and no scale saved")
Check(#printed == count + 2, "two lines in chat")
Check(printed[count + 1] == "TiboKit: /tibo check recorded 0 widget methods from 0 of 12 widgets; failed: "
    .. "Frame (__index function), Button (__index function), CheckButton (__index function), EditBox (__index "
    .. "function), ScrollFrame (__index function), Slider (__index function), Cooldown (__index function), Texture "
    .. "(__index function), FontString (__index function), GameTooltip (__index function), Minimap (no Minimap), "
    .. "the game's GameTooltip (__index function)",
    "the counts and what failed: " .. tostring(printed[count + 1]))
Check(printed[count + 2] and printed[count + 2]:find("/reload", 1, true) and printed[count + 2]:find("tools/check.sh"),
    "/reload and tools/check.sh are named")

-- A second run: a Minimap whose __index is a table chained to another --------------

-- Its own table, then one it chains to, which chains to itself (the walk
-- stops there): Hide is in both, `zoom` is no function.
local function Noop() end
local parent = { GetObjectType = function() return "Minimap" end, Show = Noop, Hide = Noop }
setmetatable(parent, { __index = parent })
Minimap = setmetatable({}, { __index = setmetatable({ SetZoom = Noop, Hide = Noop, zoom = 3 }, { __index = parent }) })
C_EventUtils = { IsEventValid = function(event) return event ~= CONTROL end }
local windows = { TiboKitTestKept = { "TOP", "TOP", 0, -40 } }
TiboKitDB.windows, TiboKitDB.scale = windows, 120
local first, frames = check, #made
count = #printed
ok, err = pcall(Kit.RunCommand, "check")
Check(ok, "/tibo check runs again: " .. tostring(err))
check = TiboKitDB.check
Check(check ~= first and Plain(check), "a second run replaces the first")
Check(#made == frames, "the widgets, the spare frame and the window are made once")
local minimap = {}
for _, record in ipairs(check.objects) do
    if record.label == "Minimap" then
        minimap = record
    end
end
Check(minimap.label == "Minimap" and minimap.type == "Minimap" and minimap.live == true and minimap.meta == "table"
    and minimap.index == "table" and minimap.error == nil, "the Minimap's record")
Check(Same(minimap.own, {}), "nothing stored on the Minimap itself: an empty list, not left out")
Check(Same(minimap.methods, { "GetObjectType", "Hide", "SetZoom", "Show" }) and minimap.count == 4,
    "its functions, both tables', once each and sorted")
Check(minimap.levels == 2, "two tables read: " .. tostring(minimap.levels))
for _, record in ipairs(check.objects) do
    Check(record.error == nil, record.label .. ": no error on the second run")
end
for _, record in ipairs(check.events) do
    Check(record.valid == (record.name ~= CONTROL), record.name .. ": C_EventUtils.IsEventValid's answer")
end
Check(TiboKitDB.windows == windows and Same(windows, { TiboKitTestKept = { "TOP", "TOP", 0, -40 } })
    and TiboKitDB.scale == 120, "the saved places and scale are left as they were")
Check(printed[count + 1] and printed[count + 1]:find("recorded 4 widget methods from 1 of 12 widgets", 1, true),
    "the counts of the second run: " .. tostring(printed[count + 1]))

-- methods_check.lua ----------------------------------------------------------------

-- The mock's list, as methods_check.lua takes it.
local stand = assert(preview:find("\n-- Stand-in for the game API", 1, true))
local METHODS = assert(loadstring(preview:sub(1, stand) .. "\nreturn METHODS", "=mock"))()
local names = {}
for name in pairs(METHODS) do
    names[#names + 1] = name
end
table.sort(names)

-- `value` in the game's saved variables format: no indent, `["key"] = value,`
-- and bare array items (and lines ending in \r\n, written below).
local function Serialize(value, out)
    if type(value) ~= "table" then
        out[#out + 1] = type(value) == "string" and string.format("%q", value) or tostring(value)
        return
    end
    out[#out + 1] = "{\n"
    for _, item in ipairs(value) do
        Serialize(item, out)
        out[#out + 1] = ",\n"
    end
    local keys = {}
    for key in pairs(value) do
        if type(key) == "string" then
            keys[#keys + 1] = key
        end
    end
    table.sort(keys)
    for _, key in ipairs(keys) do
        out[#out + 1] = string.format("[%q] = ", key)
        Serialize(value[key], out)
        out[#out + 1] = ",\n"
    end
    out[#out + 1] = "}"
end

local DIR = "../tmp/check_test." .. os.time()
-- Writes `db` as TiboKitDB to a file in DIR, runs methods_check.lua on it;
-- returns its exit status and output.
local function Compare(file, db)
    local path = DIR .. "/" .. file
    local out = { "\nTiboKitDB = " }
    Serialize(db, out)
    local handle = assert(io.open(path, "wb"))
    handle:write((table.concat(out):gsub("\n", "\r\n")), "\r\n")
    handle:close()
    local pipe = assert(io.popen(LUAJIT .. " tools/methods_check.lua '" .. path .. "' 2>&1; echo \"exit=$?\""))
    local output = pipe:read("*a")
    pipe:close()
    local status = tonumber(output:match("exit=(%d+)%s*$"))
    return status, output:gsub("exit=%d+%s*$", "")
end
local function LastLine(text)
    return text:match("([^\n]*)\n?$")
end
local function Dump(objects)
    return { windows = {}, check = { build = "1.60.1, 70959, Jan 1 2026, 16001", at = 1796600000, objects = objects } }
end

local done, problem = pcall(function()
    assert(os.execute("mkdir -p '" .. DIR .. "'"))
    -- Every name on the list, split between two widgets: seen by union.
    local half, rest = {}, {}
    for index, name in ipairs(names) do
        table.insert(index % 2 == 0 and half or rest, name)
    end
    local status, output = Compare("all.lua", Dump({
        { label = "Frame", type = "Frame", meta = "table", index = "table", methods = half, levels = 1,
            count = #half },
        { label = "Button", type = "Button", meta = "table", index = "table", methods = rest, levels = 1,
            count = #rest },
        { label = "Minimap", live = true, error = "no Minimap" },
    }))
    Check(status == 0, "every name present: ok (" .. tostring(status) .. ")\n" .. output)
    Check(output:find(#names .. " of " .. #names .. " names on the mock's list seen, on 2 of 3 widgets", 1, true),
        "every name present: the count")
    Check(output:find("/tibo check of 2026-12-06 ", 1, true) and output:find("build 1.60.1, 70959", 1, true),
        "the dump's date and build")
    Check(output:find("not listed in game: Minimap (no Minimap)", 1, true), "the widget not listed is named")
    for _, name in ipairs(names) do
        if METHODS[name]:sub(1, 1) ~= "a" then
            Check(output:find("in the dump: " .. name .. " (its evidence: " .. METHODS[name] .. ")", 1, true),
                name .. " (evidence b or c) is listed as in the dump")
        end
    end

    -- Names stored on a widget itself: `alone` (evidence b or c when the list
    -- has one) only on the game's tooltip, `twice` on it and on the Frame,
    -- `both` in the Frame's metatable too. Seen, the first two printed with
    -- where they are; the Button's record has no `own`, as one from before it
    -- was recorded.
    local alone = names[1]
    for _, name in ipairs(names) do
        if METHODS[name]:sub(1, 1) ~= "a" then
            alone = name
        end
    end
    local others = {}
    for _, name in ipairs(names) do
        if name ~= alone then
            others[#others + 1] = name
        end
    end
    local twice, both = others[1], others[2]
    local meta = { unpack(others, 2) }
    status, output = Compare("own.lua", Dump({
        { label = "Frame", meta = "table", index = "table", methods = meta, own = { twice } },
        { label = "Button", meta = "table", index = "table", methods = {} },
        { label = LIVE, live = true, meta = "table", index = "table", methods = {}, own = { both, twice, alone } },
    }))
    Check(status == 0, "names only stored on a widget itself: seen (" .. tostring(status) .. ")\n" .. output)
    Check(output:find(#names .. " of " .. #names .. " names on the mock's list seen, on 3 of 3 widgets", 1, true),
        "names only stored on a widget itself: the count")
    Check(output:find("only stored on the widget itself, in no metatable: " .. alone .. " on the game's GameTooltip "
        .. "(live: another addon may have put it there)\n", 1, true), "a name only on the game's tooltip:\n" .. output)
    Check(output:find("only stored on the widget itself, in no metatable: " .. twice .. " on Frame, the game's "
        .. "GameTooltip (live: another addon may have put it there)\n", 1, true), "a name on two widgets themselves")
    Check(not output:find(": " .. both .. " on ", 1, true), "a name also in a metatable is not printed as stored")
    if METHODS[alone]:sub(1, 1) ~= "a" then
        Check(not output:find("in the dump: " .. alone .. " ", 1, true), "a stored name is not printed as in the dump")
    end

    -- One name missing.
    local gone = table.remove(rest, 1)
    status, output = Compare("missing.lua", Dump({
        { label = "Frame", meta = "table", index = "table", methods = half },
        { label = "Button", meta = "table", index = "table", methods = rest },
    }))
    Check(status == 1, "a name missing: FAIL (" .. tostring(status) .. ")")
    Check(output:find("FAIL: " .. gone .. " is on no widget of the dump; its evidence: " .. METHODS[gone], 1, true),
        "the missing name with its evidence:\n" .. output)
    Check(output:find((#names - 1) .. " of " .. #names .. " names", 1, true), "a name missing: the count")

    -- The listing failed in game.
    status, output = Compare("unlisted.lua", Dump({
        { label = "Frame", type = "Frame", meta = "table", index = "function" },
        { label = "Texture", error = "Interface/AddOns/TiboKit/Check.lua:9: no Frame" },
    }))
    Check(status == 77, "nothing listed: a skip (" .. tostring(status) .. ")")
    Check(LastLine(output) == "no widget method listed in the /tibo check of 2026-12-06 23:33 UTC: "
        .. "Frame (__index function), Texture (Interface/AddOns/TiboKit/Check.lua:9: no Frame)",
        "nothing listed: the reason on the last line: " .. LastLine(output))

    -- No /tibo check in the file.
    status, output = Compare("none.lua", { windows = {} })
    Check(status == 77 and LastLine(output):find("run /tibo check in game, then /reload", 1, true),
        "no check: a skip that says what to do (" .. tostring(status) .. "): " .. output)
end)
os.execute("rm -rf '" .. DIR .. "'")
Check(done, "methods_check.lua's cases run: " .. tostring(problem))

if failures > 0 then
    io.write(failures, " of ", checks, " check checks failed\n")
    os.exit(1)
end
io.write("all ", checks, " check checks passed\n")
