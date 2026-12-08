-- Development tool, not part of the addon: loads TiboKit and the addon
-- against the widget mock of TiboRoleBind's preview tool and tools/fakes.lua,
-- opens the window and its settings, runs the slash commands, checks the
-- window's old saved place is handed to TiboKit and fires every script of
-- every frame. Exits non-zero if anything raised an error.
-- In another language than English it also fails on a text the run reads
-- that has no translation, and on a translation whose placeholders aren't its
-- key's or that doesn't format with what its key takes (every one, read or
-- not: the run doesn't reach every state).
-- Usage (from TiboGearRoute/, needs LuaJIT or Lua 5.1):
--   luajit tools/ui_smoke.lua             (every addon it reads there)
--   luajit tools/ui_smoke.lua few         (only Forever Leveling BiS and QuestieDB)
--   luajit tools/ui_smoke.lua [few] esES  (the game in Spanish, or another locale)
-- License: GPL-3.0-or-later.

local function Read(path)
    local file = assert(io.open(path))
    local text = file:read("*a")
    file:close()
    return text
end

-- The mock is the part of the preview tool before it loads TiboKit and TiboRoleBind.
local preview = Read("../TiboRoleBind/tools/preview.lua")
local cut = assert(preview:find("\n-- TiboKit first", 1, true), "mock marker not found in preview.lua")
local few, locale = false, "enUS"
for _, word in ipairs(arg or {}) do
    if word == "few" then
        few = true
    elseif word:match("^%l%l%u%u$") then
        locale = word
    else
        error("ui_smoke: unknown argument " .. word)
    end
end
arg = { [0] = arg and arg[0], ".", locale, "WARRIOR" } -- (the mock reads its locale and class from arg)
assert(loadstring(preview:sub(1, cut), "=mock"))()

local Fake = dofile("tools/fakes.lua")
if few then
    Fake.Questie()
    Fake.BiS()
else
    Fake.All()
end

-- Every frame made, and the events each registers.
local frames = {}
local Create = CreateFrame
function CreateFrame(...)
    local w = Create(...)
    w._events = {}
    w.RegisterEvent = function(self, event) self._events[event] = true end
    w.UnregisterEvent = function(self, event) self._events[event] = nil end
    w.GetScript = function(self, name) return self._scripts[name] end
    w.GetRight = function() return 900 end
    -- (sliders: the mock places the thumb but doesn't keep the value)
    w.SetValue = function(self, value) self._value = value end
    w.GetValue = function(self) return self._value or 0 end
    w.GetMinMaxValues = function(self) return self._low or 0, self._high or 0 end
    frames[#frames + 1] = w
    return w
end
Minimap = CreateFrame("Frame", "Minimap")
Minimap._w, Minimap._h = 140, 140
Minimap.GetEffectiveScale = function() return 1 end
Minimap.GetCenter = function() return 1200, 650 end
GetCursorPosition = function() return 1150, 600 end
IsModifiedClick = function() return true end
IsShiftKeyDown = function() return false end
ChatEdit_InsertLink = function() end

local function Send(event, ...)
    for _, f in ipairs(frames) do
        if f._events[event] and f._scripts.OnEvent then f._scripts.OnEvent(f, event, ...) end
    end
end

-- Runs the frames' OnUpdate scripts until none is left (the job has ended
-- and the window has faded in), at most `limit` times.
local function Pump(limit)
    for _ = 1, limit or 20000 do
        local ran = false
        for i = 1, #frames do
            local f = frames[i]
            if f._scripts.OnUpdate then
                ran = true
                f._scripts.OnUpdate(f, 0.05)
            end
        end
        if not ran and not Fake.Busy() then return end
        Fake.Advance(0.05, Send)
    end
end

-- TiboKit, then the addon, as the game loads them.
local kit = {}
for line in io.lines("../TiboKit/TiboKit.toc") do
    if line:match("%.lua$") then assert(loadfile("../TiboKit/" .. line))("TiboKit", kit) end
end
local ns = {}
local untranslated = {} -- key -> true: read in another language, and no translation answered
for line in io.lines("TiboGearRoute.toc") do
    if line:match("%.lua$") then assert(loadfile(line))("TiboGearRoute", ns) end
    -- (before the files that read texts as they load)
    if line == "Locale.lua" and locale ~= "enUS" then
        assert(next(ns.L), "ui_smoke: no translation for " .. locale)
        setmetatable(ns.L, { __index = function(_, key)
            untranslated[key] = true
            return key
        end })
    end
end
Send("ADDON_LOADED", "TiboGearRoute")
Send("PLAYER_LOGIN")
ns.db.auction, ns.db.vendors = true, true
-- (a place saved by this addon before TiboKit kept it: handed to the kit
-- when the window is made)
ns.db.window = { "TOPLEFT", "TOPLEFT", 40, -60 }

local fired = 0
local function Check(what)
    if Fake.errors[1] or ns.db.uiError or ns.Core.status == "error" then
        io.stderr:write(("ui_smoke: failed at %s\n"):format(what))
        for _, e in ipairs(Fake.errors) do io.stderr:write(e, "\n") end
        if ns.db.uiError then io.stderr:write(tostring(ns.db.uiError), "\n") end
        if ns.Core.status == "error" then io.stderr:write(tostring(ns.Core.error), "\n") end
        os.exit(1)
    end
end

-- The window and its settings panel open, whatever the last script closed.
local function Open()
    if not ns.UI.IsShown() then ns.UI.Toggle() end
    ns.Settings.Show()
end

---------------------------------------------------------------- slash commands

for _, command in ipairs({ "", "", "refresh", "debug", "shot", "reset" }) do
    SlashCmdList.TIBOGEARROUTE(command)
    Pump()
    Check("/tgr " .. command)
end
local at = TiboKitDB and TiboKitDB.windows and TiboKitDB.windows.TiboGearRouteFrame
assert(ns.db.window == nil and at and at[1] == "TOPLEFT" and at[2] == "TOPLEFT" and at[3] == 40 and at[4] == -60,
    "the window's old place was not handed to TiboKit")
local point = ns.UI.Frame()._points[1]
assert(point and point.point == "TOPLEFT" and point.x == 40 and point.y == -60, "the window doesn't open at its old place")
Open()
Pump()
Check("opening")
assert(ns.Core.result and #ns.Core.result.steps > 0, "no route was drawn")

---------------------------------------------------------------- every view and section

for _, view in ipairs({ "level", "slot", "source", "dungeon" }) do
    for _, range in ipairs({ "all", "now", "soon" }) do
        ns.db.view, ns.db.range = view, range
        ns.UI.Update()
        Check(("view %s, %s"):format(view, range))
    end
end
local SECTIONS = { "addons", "specs", "owned", "quests", "dungeons", "crafting", "vendors", "auction", "swapping",
    "slots", "display", "" }
for _, key in ipairs(SECTIONS) do
    ns.db.settingsOpen = key
    ns.Settings.Update()
    Check("settings section " .. key)
end

---------------------------------------------------------------- every script

local ARGS = { OnClick = { "LeftButton" }, OnMouseDown = { "LeftButton" }, OnMouseUp = { "LeftButton" },
    OnMouseWheel = { -1 }, OnValueChanged = { 1 }, OnVerticalScroll = { 0 } }
local SKIP = { OnEvent = true, OnUpdate = true }

local function FireAll(pass)
    local list = {}
    for i, f in ipairs(frames) do list[i] = f end
    for _, f in ipairs(list) do
        local names = {}
        for name in pairs(f._scripts) do
            if not SKIP[name] then names[#names + 1] = name end
        end
        table.sort(names)
        for _, name in ipairs(names) do
            local run = f._scripts[name]
            if run then
                run(f, unpack(ARGS[name] or {}))
                fired = fired + 1
                Pump(400)
                Check(("%s: %s of %s"):format(pass, name, tostring(f._name or f._kind)))
                if name == "OnDragStart" and f._scripts.OnDragStop then f._scripts.OnDragStop(f) end
                Open()
            end
        end
    end
end

for _, key in ipairs({ "quests", "auction", "dungeons" }) do
    ns.db.settingsOpen = key
    ns.Settings.Update()
    FireAll("section " .. key)
end
-- (the vetoed list: its rows' Accept buttons)
ns.Core.Veto(1104, true)
ns.Core.Veto("1402:12722", true)
ns.UI.Frame().vetoed._scripts.OnClick(ns.UI.Frame().vetoed, "LeftButton")
FireAll("vetoed list")
Pump()
Check("the end")

---------------------------------------------------------------- the translations

-- The placeholders of format string `text`, in order ("sd" for "%s ... %d"),
-- and arguments that fill them.
local function Placeholders(text)
    local kinds, args = {}, {}
    for spec in text:gsub("%%%%", ""):gmatch("%%[-+ #0]*%d*%.?%d*(%a)") do
        kinds[#kinds + 1] = spec
        args[#args + 1] = (spec == "s" or spec == "q") and "x" or 1
    end
    return table.concat(kinds), args
end

local translated = 0
if locale ~= "enUS" then
    local problems = {}
    for key in pairs(untranslated) do problems[#problems + 1] = ("no translation: %q"):format(key) end
    for key, text in pairs(ns.L) do
        translated = translated + 1
        local want, args = Placeholders(key)
        local got = Placeholders(text)
        if got ~= want then
            problems[#problems + 1] = ("placeholders %q, its key's %q: %q"):format(got, want, key)
        elseif not pcall(string.format, text, unpack(args)) then
            problems[#problems + 1] = ("doesn't format: %q"):format(key)
        end
    end
    if problems[1] then
        table.sort(problems)
        io.stderr:write(("ui_smoke: %s:\n"):format(locale), table.concat(problems, "\n"), "\n")
        os.exit(1)
    end
end

io.write(("ui_smoke%s%s: ok, %d frames, %d scripts fired%s\n"):format(few and " few" or "",
    locale ~= "enUS" and " " .. locale or "", #frames, fired,
    locale ~= "enUS" and (", %d translations checked"):format(translated) or ""))
