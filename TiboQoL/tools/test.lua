-- Offline test, not part of the addon: loads TiboKit and TiboQoL against the
-- widget mock of TiboRoleBind's preview tool (the part above "-- TiboKit
-- first"), with stand-ins of its own for the taxi API, hooksecurefunc,
-- C_TaxiMap, C_Map, C_Traits, Constants, UnitOnTaxi, the minimap and a clock
-- the test moves; for the PvP alert, the units by token, issecretvalue,
-- IsInInstance, PlaySound, SOUNDKIT and C_CVar. Runs the flight bar through
-- its cases (routes of one and two legs, Frequent Flier, a leg not in the
-- table, a click that never flies, landing, a moment off the taxi at a stop,
-- a reload mid-flight, the name fallback with its faction filter, the module
-- turned off); the PvP alert through its (an enemy alerted on one line,
-- friends and NPCs not, the repeat time, secret identities and filters, its
-- two filters, instances, the sound chosen and the old switch read, big
-- messages stacked, placed and sized, the list's most and its time apart
-- from the repeat, turned off); then the settings window: its list (General and
-- the modules, their summaries and switches), selecting a row and its page,
-- a module turned off and on from its row and from its page, the
-- nameplates line, the bar's Move button, the minimap button, the selection
-- kept across a reload, and with 15 made-up modules more the list scrolling
-- in a window of the same size and a page taller than it scrolling. Prints
-- one line per failed case and a summary; exits non-zero on a failure or an
-- error.
-- Usage (from the addon's folder, needs LuaJIT or Lua 5.1):
--   luajit tools/test.lua [locale]
-- With every window in the classic theme:
--   luajit ../TiboKit/tools/themed.lua classic tools/test.lua
-- License: GPL-3.0-or-later.
local LOCALE = arg[1] or "enUS"
local say = print -- (the mock silences print)

local function Read(path)
    local file = assert(io.open(path, "rb"))
    local text = file:read("*a")
    file:close()
    return text
end

-- The mock is the part of the preview tool before it loads TiboKit and TiboRoleBind.
local preview = Read("../TiboRoleBind/tools/preview.lua")
local cut = assert(preview:find("\n-- TiboKit first", 1, true), "mock marker not found in preview.lua")
arg = { [0] = arg[0], ".", LOCALE, "ROGUE" } -- (the mock reads its locale and class from arg)
assert(loadstring(preview:sub(1, cut), "=mock"))()

-- Every frame made, with the events it registers, for Send and Pump.
local frames = {}
local Create = CreateFrame
function CreateFrame(...)
    local w = Create(...)
    w._events = {}
    w.RegisterEvent = function(self, event) self._events[event] = true end
    w.UnregisterEvent = function(self, event) self._events[event] = nil end
    frames[#frames + 1] = w
    return w
end
-- An error a handler reports (xpcall with the game's handler) is counted:
-- raised from inside the handler, xpcall would drop it.
local errors = {}
geterrorhandler = function()
    return function(message)
        errors[#errors + 1] = tostring(message)
        say("ERROR " .. tostring(message))
        return message
    end
end

-- The clock: GetTime in seconds, time() from a fixed day.
local EPOCH, clock = 1764000000, 1000
GetTime = function() return clock end
time = function() return EPOCH + math.floor(clock) end

-- The game's stand-ins ---------------------------------------------------------

local hooks = {}
hooksecurefunc = function(name, hook) hooks[name] = hook end
TakeTaxiNode = function() end

-- The flight master's map the player stands at: its slots (slot -> node id
-- and the name the game shows), the hops to each slot ({ source slot,
-- destination slot } each), and whether C_TaxiMap answers.
local taxi = { slots = {}, routes = {}, noMap = false }
local onTaxi, frequentFlier = false, false
GetNumRoutes = function(slot) return taxi.routes[slot] and #taxi.routes[slot] or 0 end
TaxiGetNodeSlot = function(slot, hop, source)
    local step = taxi.routes[slot] and taxi.routes[slot][hop]
    return step and step[source and 1 or 2]
end
TaxiNodeName = function(slot) return taxi.slots[slot] and taxi.slots[slot][2] or "INVALID" end
C_Map = { GetBestMapForUnit = function() return 1426 end }
C_TaxiMap = {
    GetAllTaxiNodes = function(map)
        assert(map == 1426)
        if taxi.noMap then
            return {}
        end
        local nodes = {}
        for slot, node in pairs(taxi.slots) do
            nodes[#nodes + 1] = { nodeID = node[1], slotIndex = slot, name = node[2] }
        end
        return nodes
    end,
}
UnitOnTaxi = function(unit) return unit == "player" and onTaxi end
Constants = { LegacyConsts = { LEGACY_TREE_ADVENTURE_ID = 1188 } }
C_Traits = {
    GetConfigIDByTreeID = function(tree) return tree == 1188 and 77 or nil end,
    GetNodeInfo = function(config, node)
        if config == 77 and node == 110300 then
            return { activeRank = frequentFlier and 1 or 0, maxRanks = 1 }
        end
    end,
}
local faction = "Alliance"
UnitFactionGroup = function() return faction end
Minimap = CreateFrame("Frame", "Minimap")
Minimap:SetSize(140, 140)
GetCursorPosition = function() return 0, 0 end
local optionsPage
InterfaceOptions_AddCategory = function(page) optionsPage = page end

-- Loading ------------------------------------------------------------------------

local kitNs, ns = {}, {}
for line in io.lines("../TiboKit/TiboKit.toc") do
    if line:match("%.lua$") then assert(loadfile("../TiboKit/" .. (line:gsub("\\", "/"))))("TiboKit", kitNs) end
end
local function LoadAddon()
    ns = {}
    for line in io.lines("TiboQoL.toc") do
        if line:match("%.lua$") then assert(loadfile((line:gsub("\\", "/"))))("TiboQoL", ns) end
    end
end
LoadAddon()

local function Send(event, ...)
    for _, f in ipairs(frames) do
        if f._events[event] and f._scripts.OnEvent then f._scripts.OnEvent(f, event, ...) end
    end
end
local function Visible(w)
    while w do
        if not w._shown then return false end
        w = w._parent
    end
    return true
end
-- Moves the clock `seconds` on, in steps, running OnUpdate on the shown
-- frames only, as the game does.
local function Pump(seconds)
    local step = 0.1
    for _ = 1, math.floor(seconds / step + 0.5) do
        clock = clock + step
        for _, f in ipairs(frames) do
            local update = f._scripts.OnUpdate
            if update and Visible(f) then update(f, step) end
        end
    end
end

local failures, cases = 0, 0
local function Check(ok, what)
    cases = cases + 1
    if not ok then
        failures = failures + 1
        say("FAIL  " .. what)
    end
end
local function Near(a, b) return type(a) == "number" and math.abs(a - b) < 0.01 end

Send("ADDON_LOADED", "TiboKit")
Send("ADDON_LOADED", "TiboQoL")
Send("PLAYER_LOGIN")
Send("PLAYER_ENTERING_WORLD")

local L = ns.L
local module = ns.modules[1]
local bar = module.bar
local data = ns.FlightData
local function Watching()
    for _, f in ipairs(frames) do
        if f._scripts.OnUpdate and f ~= bar and Visible(f) and f._parent == UIParent and not f._name then
            return true
        end
    end
    return false
end
local function Clock(seconds)
    seconds = math.max(0, math.floor(seconds + 0.5))
    return ("%d:%02d"):format(math.floor(seconds / 60), seconds % 60)
end
-- Whether `text` is Clock(seconds), give or take `slack` seconds: the bar
-- looks at the taxi every 0.2 s, and a resumed flight's start is a time(),
-- whole seconds.
local function About(text, seconds, slack)
    for at = seconds - slack, seconds + slack, 0.1 do
        if text == Clock(at) then return true end
    end
    return false
end

-- The data as copied: what the cases below lean on.
do
    local nodes, legs = 0, 0
    for _ in pairs(data.nodes) do nodes = nodes + 1 end
    for _, to in pairs(data.legs) do
        for _ in pairs(to) do legs = legs + 1 end
    end
    Check(nodes == 69 and legs == 290, ("data: 69 nodes and 290 legs, got %d and %d"):format(nodes, legs))
    Check(data.legs[6][2] == 6103 and data.legs[2][4] == 2290 and data.legs[2][19] == 7278 and data.legs[20][18] == 2419,
        "data: the legs the cases use")
end
Check(module.key == "flightBar" and TiboQoLDB.modules.flightBar.enabled == true, "the flight bar is on by default")
Check(bar and not bar._shown and not Watching(), "nothing shows or watches before a flight")
Check((bar.look == "tooltip") == (TiboKit.Theme() == "classic"), "the bar is drawn in the theme's look")

-- At Ironforge (node 6): Stormwind (2), Sentinel Hill (4) through Stormwind,
-- Booty Bay (Alliance's, 19) through Stormwind, and a node not in the table.
local function AtIronforge()
    faction = "Alliance"
    taxi.noMap = false
    taxi.slots = { { 6, "Ironforge, Dun Morogh" }, { 2, "Stormwind, Elwynn" }, { 4, "Sentinel Hill, Westfall" },
        { 19, "Booty Bay, Stranglethorn" }, { 9999, "Nowhere, Nowhere" } }
    taxi.routes = { [2] = { { 1, 2 } }, [3] = { { 1, 2 }, { 2, 3 } }, [4] = { { 1, 2 }, { 2, 4 } }, [5] = { { 1, 5 } } }
end
AtIronforge()

local function Click(slot)
    TakeTaxiNode(slot)
    hooks.TakeTaxiNode(slot)
end
-- A flight to `slot`: clicked, a second on the ground, then on the taxi.
local function Fly(slot)
    Click(slot)
    Pump(1)
    onTaxi = true
    Pump(0.5)
    return TiboQoLCharDB.flight
end
-- Off the taxi, past the bar's wait before it counts as landed (3 s).
local function Landing()
    onTaxi = false
    Pump(3.5)
end

-- One leg ---------------------------------------------------------------------
do
    local saved = Fly(2)
    local total = 6103 / 29.7
    Check(saved and Near(saved.total, total), ("one leg: %.2f s, got %s"):format(total, tostring(saved and saved.total)))
    Check(saved and saved.destination == "Stormwind, Elwynn" and saved.start == EPOCH + math.floor(clock - 0.5),
        "one leg: the destination and takeoff saved")
    Check(bar._shown and bar.destination:GetText() == "Stormwind, Elwynn", "one leg: the bar shows the destination")
    Pump(100)
    Check(About(bar.time:GetText(), total - 100.5, 0.2), ("one leg: %s left, got %s"):format(Clock(total - 100.5),
        bar.time:GetText()))
    Check(bar.fill._shown and Near(bar.fill._w, math.floor(240 * 100.5 / total + 0.5)), "one leg: the fill follows")
    Pump(200)
    Check(bar.time:GetText() == "0:00" and bar._shown, "one leg: 0:00 past the total, until landing")
    Landing()
    Check(not bar._shown and TiboQoLCharDB.flight == nil and not Watching(), "landing hides the bar and clears it")
end

-- Off the taxi for a moment at a stop on the way --------------------------------
do
    local saved = Fly(3)
    Pump(20)
    onTaxi = false
    Pump(2)
    Check(bar._shown and TiboQoLCharDB.flight == saved, "a stop: off the taxi under 3 s keeps the flight")
    onTaxi = true
    Pump(1)
    onTaxi = false
    Pump(2)
    Check(bar._shown and TiboQoLCharDB.flight == saved, "a stop: back on the taxi starts the wait again")
    Pump(1.5)
    Check(not bar._shown and TiboQoLCharDB.flight == nil, "off the taxi for 3 s or more: landed")
end

-- Two legs, then with Frequent Flier ---------------------------------------
do
    local saved = Fly(3)
    Check(saved and Near(saved.total, (6103 + 2290) / 29.7), "two legs: the sum of both legs")
    Landing()
    frequentFlier = true
    saved = Fly(3)
    Check(saved and Near(saved.total, (6103 + 2290) / 29.7 / 1.2), "Frequent Flier: the time divided by 1.2")
    Landing()
    frequentFlier = false
end

-- A leg not in the table: elapsed time, no fill -----------------------------
do
    local saved = Fly(5)
    Check(saved and saved.total == nil and saved.destination == "Nowhere, Nowhere", "unknown leg: no total")
    Pump(65)
    local flown = bar.time:GetText():match("^(.-) ") -- (both languages put the time first)
    Check(bar._shown and bar.time:GetText() == L["%s flown"]:format(flown) and About(flown, 65.5, 0.2)
        and not bar.fill._shown, "unknown leg: the time flown, no fill, got " .. tostring(bar.time:GetText()))
    Landing()
end

-- A click that never flies -------------------------------------------------------
do
    Click(2)
    Check(Watching(), "a click arms a flight and watches")
    Pump(11)
    Check(not Watching() and not bar._shown and TiboQoLCharDB.flight == nil, "never took off: dropped after 10 s")
    onTaxi = true
    Pump(1)
    Check(not bar._shown and TiboQoLCharDB.flight == nil, "never took off: a later taxi shows nothing")
    onTaxi = false
end

-- The name fallback, with the faction filter -----------------------------------
do
    taxi.noMap = true
    local saved = Fly(4)
    Check(saved and Near(saved.total, (6103 + 7278) / 29.7), "by name: Alliance's Booty Bay (19), not the Horde's")
    Landing()
    -- Horde, at Grom'gol (20): its Booty Bay is 18.
    faction = "Horde"
    taxi.slots = { { 20, "Grom'gol, Stranglethorn" }, { 18, "Booty Bay, Stranglethorn" } }
    taxi.routes = { [2] = { { 1, 2 } } }
    saved = Fly(2)
    Check(saved and Near(saved.total, 2419 / 29.7), "by name: the Horde's Booty Bay (18)")
    Landing()
    -- The map read as the flight master opened, when it cannot be read at the click.
    AtIronforge()
    Send("TAXIMAP_OPENED")
    taxi.noMap = true
    taxi.slots[2][2], taxi.slots[1][2] = "Renamed", "Renamed too"
    saved = Fly(2)
    Check(saved and Near(saved.total, 6103 / 29.7), "the slots read at TAXIMAP_OPENED")
    Landing()
    AtIronforge()
end

-- Reload mid-flight ---------------------------------------------------------------
-- A reload: the frames of the session before stop, the saved variables stay
-- and the files load again.
local function Reload()
    for _, f in ipairs(frames) do
        f._events, f._scripts.OnUpdate = {}, nil
    end
    LoadAddon()
    module = ns.modules[1]
    Send("ADDON_LOADED", "TiboQoL")
    Send("PLAYER_LOGIN")
    bar = module.bar or { _shown = false } -- (no bar while the module is off)
end
do
    local saved = Fly(2)
    local total = saved.total
    Pump(49.5)
    Reload()
    Check(not bar._shown, "reload: nothing before entering the world")
    Send("PLAYER_ENTERING_WORLD")
    Pump(0.5)
    Check(bar._shown and bar.destination:GetText() == "Stormwind, Elwynn"
        and About(bar.time:GetText(), total - 51, 1), ("reload: resumed, %s left, got %s"):format(Clock(total - 51),
        tostring(bar.time:GetText())))
    Landing()
    Check(not bar._shown and TiboQoLCharDB.flight == nil, "reload: landing clears it")

    -- A login after time away: the flight goes on from where it was.
    saved = Fly(2)
    Pump(29.5)
    Reload()
    clock = clock + 600
    Send("PLAYER_ENTERING_WORLD")
    Pump(0.5)
    Check(bar._shown and About(bar.time:GetText(), saved.total - 30.5, 0.5),
        ("login after time away: %s left, got %s"):format(Clock(saved.total - 30.5), tostring(bar.time:GetText())))
    Landing()

    -- Saved, but no longer on the taxi: dropped once the wait is over.
    Fly(2)
    onTaxi = false
    local before = TiboQoLCharDB.flight
    Reload()
    Send("PLAYER_ENTERING_WORLD")
    Pump(5)
    Check(TiboQoLCharDB.flight == before and not bar._shown, "reload off the taxi: kept while waiting")
    Pump(6)
    Check(TiboQoLCharDB.flight == nil and not bar._shown and not Watching(), "reload off the taxi: dropped")

    -- On a taxi with nothing saved: nothing shows.
    onTaxi = true
    Reload()
    Send("PLAYER_ENTERING_WORLD")
    Pump(2)
    Check(not bar._shown and TiboQoLCharDB.flight == nil, "on a taxi with nothing saved: nothing shows")
    onTaxi = false
end

-- Turned off ------------------------------------------------------------------------
do
    Fly(2)
    ns.SetEnabled(module, false)
    Check(not bar._shown and TiboQoLCharDB.flight == nil and not Watching() and TiboQoLDB.modules.flightBar.enabled == false,
        "off mid-flight: hidden, cleared, not watching")
    Landing()
    Fly(2)
    Pump(5)
    Check(not bar._shown and TiboQoLCharDB.flight == nil and not Watching(), "off: a flight shows nothing")
    Landing()
    Reload()
    Send("PLAYER_ENTERING_WORLD")
    Fly(2)
    Check(not bar._shown and TiboQoLCharDB.flight == nil, "off after a reload: still nothing")
    Landing()
end

-- PvP alert ------------------------------------------------------------------------
-- Units the game names, by token, and what each answers; a value made with
-- Hidden is secret (issecretvalue), shown as its text by SetText.
local units, cvars, inside, sounds = {}, { nameplateShowEnemies = "1" }, false, 0
local function Hidden(value)
    return setmetatable({ secret = value }, { __tostring = function() return tostring(value) end })
end
issecretvalue = function(value)
    return type(value) == "table" and getmetatable(value) ~= nil and rawget(value, "secret") ~= nil
end
do
    local Name, Class, Level = UnitName, UnitClass, UnitLevel
    local function Field(unit, name) return units[unit] and units[unit][name] end
    UnitIsPlayer = function(unit) return unit == "player" or Field(unit, "player") or false end
    UnitIsEnemy = function(_, unit) return Field(unit, "enemy") or false end
    UnitCanAttack = function(_, unit) return Field(unit, "attack") or false end
    UnitIsPVP = function(unit) return Field(unit, "pvp") or false end
    UnitLevel = function(unit) if units[unit] then return units[unit].level end return Level(unit) end
    UnitClass = function(unit) if units[unit] then return units[unit].class, units[unit].token end return Class(unit) end
    UnitName = function(unit) if units[unit] then return units[unit].name end return Name(unit) end
    UnitGUID = function(unit) return Field(unit, "guid") end
end
IsInInstance = function() return inside, inside and "party" or "none" end
-- Three of the five sounds the alert offers: the others are left out of the
-- choice. Every sound played counts; the last is kept.
SOUNDKIT = { RAID_WARNING = 8959, ALARM_CLOCK_WARNING_3 = 12889, MAP_PING = 3175 }
local played
PlaySound = function(kit)
    sounds, played = sounds + 1, kit
end
C_CVar = { GetCVar = function(name) return cvars[name] end }
RAID_CLASS_COLORS = { ROGUE = { r = 1, g = 0.96, b = 0.41 } }

local pvp
for _, candidate in ipairs(ns.modules) do
    if candidate.key == "pvpAlert" then pvp = candidate end
end
local alertSettings = TiboQoLDB.modules.pvpAlert
local function Enemy(fields)
    local unit = { player = true, enemy = true, attack = true, pvp = true, level = 58, class = "Rogue", token = "ROGUE",
        name = "Zed", guid = "Player-1-A" }
    for key, value in pairs(fields or {}) do unit[key] = value end
    return unit
end
-- `unit` shown as nameplate `token`; returns how many alerts sounded.
local function Plate(token, unit)
    units[token] = unit
    local before = sounds
    Send("NAME_PLATE_UNIT_ADDED", token)
    return sounds - before
end
local UNIT_OF = { PLAYER_TARGET_CHANGED = "target", UPDATE_MOUSEOVER_UNIT = "mouseover", PLAYER_FOCUS_CHANGED = "focus" }
local function Sees(event, unit)
    units[UNIT_OF[event]] = unit
    local before = sounds
    Send(event)
    return sounds - before
end
do
    Check(pvp and alertSettings.enabled == true and alertSettings.minutes == 5 and alertSettings.sound == "raidWarning"
        and alertSettings.message and alertSettings.list and alertSettings.onlyAttackable == false
        and alertSettings.levelsBelow == 0 and alertSettings.messages == 3 and alertSettings.listMax == 8
        and alertSettings.listMinutes == 5, "PvP alert: on by default, with its defaults")
    Check(Plate("nameplate1", Enemy()) == 1 and played == SOUNDKIT.RAID_WARNING,
        "PvP: a hostile player's nameplate sounds the alert, the raid warning")
    local message, list = pvp.message, pvp.list
    local line = message and message.lines[1]
    Check(message and message._shown and #message.lines == 1
        and line.name:GetText() == "Zed" and line.detail:GetText() == "— Rogue 58",
        "PvP: the big message, one line: the name, the class and level")
    Check(line and line.name._tc and line.name._tc[1] == 1 and line.name._tc[3] == 0.41,
        "PvP: the name in its class's colour")
    -- Centred as a whole: the name moved left by half the detail's width, the detail hanging off its right.
    local shift = line and line.name._points[1]
    Check(shift and shift.point == "CENTER" and Near(shift.x, -line.detail:GetStringWidth() / 2)
        and line.prefix == nil and line.detail._points[1].rel == line.name
        and line.detail._points[1].relPoint == "RIGHT", "PvP: the message's line is centred, its parts side by side")
    Check(list and list._shown and list.rows[1].name:GetText() == "Zed"
        and list.rows[1].ago:GetText() == L["%d s"]:format(0), "PvP: the enemy on the list")
    Check((list.look == "tooltip") == (TiboKit.Theme() == "classic"), "PvP: the list is drawn in the theme's look")
    Pump(5)
    Check(not message._shown, "PvP: the big message fades away")
    local ago = list.rows[1].ago:GetText() -- (redrawn every second)
    Check(list._shown and (ago == L["%d s"]:format(4) or ago == L["%d s"]:format(5)),
        "PvP: the list says how long ago, got " .. tostring(ago))

    Check(Plate("nameplate2", Enemy({ enemy = false, attack = false, guid = "Player-1-F", name = "Friend" })) == 0,
        "PvP: a friendly player: no alert")
    Check(Plate("nameplate3", Enemy({ player = false, guid = "Creature-1", name = "Boar" })) == 0, "PvP: an NPC: no alert")

    -- Seen again: not before the enemy has gone unseen for the repeat time.
    Check(Plate("nameplate4", Enemy()) == 0, "PvP: the same player again: no alert")
    clock = clock + 240
    Check(Sees("PLAYER_TARGET_CHANGED", Enemy()) == 0, "PvP: targeted 4 min later: no alert, seen again")
    clock = clock + 240
    Check(Sees("UPDATE_MOUSEOVER_UNIT", Enemy()) == 0, "PvP: 4 min after being seen: still no alert")
    clock = clock + 301
    Pump(1.1)
    Check(not list._shown, "PvP: the list hides once everyone on it is gone")
    Check(Sees("PLAYER_FOCUS_CHANGED", Enemy()) == 1, "PvP: unseen for 5 min: alerted again")
    -- Known by name when the GUID is secret.
    Check(Plate("nameplate5", Enemy({ guid = Hidden("Player-1-B"), name = "Byname" })) == 1
        and Plate("nameplate6", Enemy({ guid = Hidden("Player-1-B"), name = "Byname" })) == 0,
        "PvP: a secret GUID: known by its name")

    -- GUID and name both secret: one alert per appearance of the plate, the name still shown.
    local shade = Enemy({ guid = Hidden("Player-1-C"), name = Hidden("Shade") })
    Check(Plate("nameplate7", shade) == 1 and message.lines[1].name._text == "Shade"
        and message.lines[1].detail:GetText() == "— Rogue 58",
        "PvP: secret identity: alerted, its name shown on its line, set alone")
    Check(Plate("nameplate7", shade) == 1, "PvP: secret identity: a new appearance of the plate alerts again")
    Check(Sees("PLAYER_TARGET_CHANGED", shade) == 0, "PvP: secret identity off a nameplate: no alert")

    -- A secret answer to a filter: unknown, no alert.
    Check(Plate("nameplate8", Enemy({ player = Hidden(true), guid = "Player-1-D" })) == 0,
        "PvP: UnitIsPlayer secret: no alert")
    Check(Plate("nameplate8", Enemy({ enemy = Hidden(true), guid = "Player-1-D" })) == 0,
        "PvP: UnitIsEnemy secret: no alert")

    -- Only if attackable.
    alertSettings.onlyAttackable = true
    Check(Plate("nameplate9", Enemy({ attack = false, guid = "Player-1-E1" })) == 0,
        "only attackable: not attackable, no alert")
    Check(Plate("nameplate9", Enemy({ pvp = false, guid = "Player-1-E2" })) == 0, "only attackable: not flagged, no alert")
    Check(Plate("nameplate9", Enemy({ pvp = Hidden(false), guid = "Player-1-E3" })) == 1,
        "only attackable: a secret PvP flag is not held against it")
    Check(Plate("nameplate9", Enemy({ attack = Hidden(true), guid = "Player-1-E4" })) == 0,
        "only attackable: a secret UnitCanAttack: no alert")
    alertSettings.onlyAttackable = false
    Check(Plate("nameplate9", Enemy({ attack = false, pvp = false, guid = "Player-1-E5" })) == 1,
        "any hostile player by default, attackable or not")

    -- Levels below.
    alertSettings.levelsBelow = 10
    Check(Plate("nameplate10", Enemy({ level = 45, guid = "Player-1-L1" })) == 0, "levels: 15 below a 60: ignored")
    Check(Plate("nameplate10", Enemy({ level = 50, guid = "Player-1-L2" })) == 1, "levels: 10 below: alerted")
    Check(Plate("nameplate10", Enemy({ level = -1, guid = "Player-1-L3" })) == 1
        and message.lines[1].detail:GetText() == "— Rogue ??", "levels: a skull is never ignored")
    Check(Plate("nameplate10", Enemy({ level = Hidden(55), guid = "Player-1-L4" })) == 0,
        "levels: a secret level: no alert")
    alertSettings.levelsBelow = 0

    -- The three ways, each off.
    alertSettings.sound, alertSettings.message, alertSettings.list = "none", false, false
    Pump(5)
    list:Hide()
    local before = sounds
    Plate("nameplate11", Enemy({ guid = "Player-1-W" }))
    Check(sounds == before and not message._shown and not list._shown, "sound, message and list off: nothing shows")
    alertSettings.sound, alertSettings.message, alertSettings.list = "raidWarning", true, true

    -- The sound: a choice of those the client has, played as it is chosen.
    local soundRow
    for _, row in ipairs(pvp.Rows(alertSettings)) do
        if row[1] == L["Sound"] then soundRow = row end
    end
    local items = soundRow and soundRow.choices[1]() or {}
    local keys = {}
    for _, item in ipairs(items) do keys[#keys + 1] = item[1] .. (item[3] and "*" or "") end
    Check(table.concat(keys, " ") == "raidWarning* alarm mapPing none" and soundRow.choices[3]() == L["Raid warning"],
        "sound: the choice lists the client's sounds and None, the raid warning chosen; got " .. table.concat(keys, " "))
    played = nil
    soundRow.choices[2]("alarm")
    Check(alertSettings.sound == "alarm" and played == SOUNDKIT.ALARM_CLOCK_WARNING_3
        and soundRow.choices[3]() == L["Alarm clock"], "sound: choosing one saves and plays it")
    played = nil
    Plate("nameplate14", Enemy({ guid = "Player-1-S1" }))
    Check(played == SOUNDKIT.ALARM_CLOCK_WARNING_3, "sound: an alert plays the one chosen")
    soundRow.choices[2]("none")
    before = sounds
    Plate("nameplate14", Enemy({ guid = "Player-1-S2" }))
    Check(alertSettings.sound == "none" and sounds == before and message.lines[1].name:GetText() == "Zed"
        and soundRow.choices[3]() == L["None"], "sound: None, an alert without sound")
    -- The old switch: false is None, true the raid warning; a sound no longer there, the raid warning.
    for _, case in ipairs({ { false, "none" }, { true, "raidWarning" }, { "gone", "raidWarning" } }) do
        alertSettings.sound = case[1]
        ns.SetEnabled(pvp, false)
        ns.SetEnabled(pvp, true)
        Check(alertSettings.sound == case[2], ("sound: an old %s is read as %s, got %s"):format(tostring(case[1]),
            case[2], tostring(alertSettings.sound)))
    end

    -- Several at once: stacked, the newest on top; a fourth takes the oldest's place.
    Pump(5)
    for index = 1, 3 do Plate("nameplate15", Enemy({ guid = "Player-1-M" .. index, name = "Many" .. index })) end
    local lines = message.lines
    Check(#lines == 3 and lines[1].name:GetText() == "Many3" and lines[3].name:GetText() == "Many1"
        and lines[1]._points[1].y == 0 and lines[2]._points[1].y < 0 and lines[3]._points[1].y < lines[2]._points[1].y,
        "messages: three at once, the newest on top")
    Plate("nameplate15", Enemy({ guid = "Player-1-M4", name = "Many4" }))
    Check(#lines == 3 and lines[1].name:GetText() == "Many4" and lines[3].name:GetText() == "Many2",
        "messages: a fourth takes the oldest's place")
    -- Each fades on its own.
    Pump(5)
    Plate("nameplate15", Enemy({ guid = "Player-1-M5", name = "Many5" }))
    Pump(2)
    Plate("nameplate15", Enemy({ guid = "Player-1-M6", name = "Many6" }))
    Pump(2.6)
    Check(message._shown and #lines == 1 and lines[1].name:GetText() == "Many6" and lines[1]._points[1].y == 0,
        "messages: each fades on its own, the one left moves to the top")
    alertSettings.messages = 1
    Pump(5)
    Plate("nameplate15", Enemy({ guid = "Player-1-M7", name = "Many7" }))
    Plate("nameplate15", Enemy({ guid = "Player-1-M8", name = "Many8" }))
    Check(#lines == 1 and lines[1].name:GetText() == "Many8", "messages: one at a time when set to 1")
    alertSettings.messages = 3

    -- The list: as many as set, and kept as long as set, apart from the repeat.
    ns.SetEnabled(pvp, false)
    ns.SetEnabled(pvp, true)
    alertSettings.listMax = 2
    for index = 1, 3 do Plate("nameplate16", Enemy({ guid = "Player-1-N" .. index, name = "Listed" .. index })) end
    local function Rows()
        local names = {}
        for _, row in ipairs(list.rows) do
            if row.name._shown then names[#names + 1] = row.name:GetText() end
        end
        return table.concat(names, " ")
    end
    Check(Rows() == "Listed3 Listed2", "list: at most as many as set, the latest seen first; got " .. Rows())
    alertSettings.listMax = 8
    ns.SetEnabled(pvp, false)
    ns.SetEnabled(pvp, true)
    alertSettings.listMinutes, alertSettings.minutes = 1, 5
    Plate("nameplate16", Enemy({ guid = "Player-1-P", name = "Brief" }))
    clock = clock + 61
    Pump(1.1)
    Check(not list._shown, "list: an enemy unseen for the list's time leaves it")
    Check(Plate("nameplate16", Enemy({ guid = "Player-1-P", name = "Brief" })) == 0,
        "repeat: off the list, still not alerted again before the repeat time")
    alertSettings.listMinutes, alertSettings.minutes = 10, 1
    Plate("nameplate16", Enemy({ guid = "Player-1-Q", name = "Long" }))
    clock = clock + 61
    Pump(1.1)
    Check(list._shown and Rows():find("Long", 1, true), "list: kept for its own time, past the repeat")
    Check(Plate("nameplate16", Enemy({ guid = "Player-1-Q", name = "Long" })) == 1 and select(2, Rows():gsub("Long", ""))
        == 1, "repeat: alerted again after its own time, listed once")
    alertSettings.listMinutes, alertSettings.minutes = 5, 5
    Pump(5)

    -- Inside an instance: nothing.
    inside = true
    Check(Plate("nameplate12", Enemy({ guid = "Player-1-I" })) == 0, "inside an instance: no alert")
    inside = false

    -- Off: nothing, frames hidden, list cleared.
    Check(Plate("nameplate13", Enemy({ guid = "Player-1-O1" })) == 1 and list._shown, "before off: an alert")
    ns.SetEnabled(pvp, false)
    Check(not message._shown and not list._shown and alertSettings.enabled == false,
        "off: the message and the list hidden")
    Check(Plate("nameplate13", Enemy({ guid = "Player-1-O2" })) == 0
        and Sees("PLAYER_TARGET_CHANGED", Enemy({ guid = "Player-1-O3" })) == 0, "off: no alert")
    ns.SetEnabled(pvp, true)
    Check(Plate("nameplate13", Enemy({ guid = "Player-1-O1" })) == 1, "on again: the list was cleared, alerted again")
    list:Hide()
    message:Hide()
end

-- The settings window ---------------------------------------------------------------
-- The button under TiboQoLFrame whose tip is `title` (a settings row's
-- controls carry their row's label), shown.
local function Control(title)
    for _, f in ipairs(frames) do
        if f._kind == "Button" and f.tipTitle == title and Visible(f) then
            local owner = f._parent
            while owner and owner ~= TiboQoLFrame do owner = owner._parent end
            if owner then return f end
        end
    end
end
local function HasText(text)
    for _, w in ipairs(PREVIEW_MOCK.all) do
        if w._kind == "FontString" and w._text == text and Visible(w) then return true end
    end
    return false
end
local function HasPart(part)
    for _, w in ipairs(PREVIEW_MOCK.all) do
        if w._kind == "FontString" and w._text:find(part, 1, true) and Visible(w) then return true end
    end
    return false
end
-- The list's row of entry `key` ("general" or a module's key), shown; nil
-- when it is not in view.
local function Row(key)
    if TiboQoLFrame.generalRow.key == key then return TiboQoLFrame.generalRow end
    for _, row in ipairs(TiboQoLFrame.rows) do
        if row._shown and row.key == key then return row end
    end
end
local function Select(key)
    local row = Row(key)
    row._scripts.OnClick(row)
end
-- Whether only the page of `key` shows, and only its row is selected.
local function Shows(key)
    for name, page in pairs(TiboQoLFrame.pages) do
        if page._shown ~= (name == key) then return false end
    end
    for _, row in ipairs({ TiboQoLFrame.generalRow, unpack(TiboQoLFrame.rows) }) do
        if row._shown and row.mark._shown ~= (row.key == key) then return false end
    end
    return true
end
-- The switch on the page of `module`, at its top.
local function PageSwitch(module)
    for _, f in ipairs(frames) do
        if f._kind == "Button" and f.tipTitle == module.title and f ~= Row(module.key).switch then
            local owner = f._parent
            while owner and owner ~= TiboQoLFrame.pages[module.key] do owner = owner._parent end
            if owner then return f end
        end
    end
end
-- Whether `switch` is drawn on: its knob at the right, or in classic the
-- check box's mark shown.
local function On(switch)
    if switch.look then return switch.knob._shown end
    return switch.knob._points[1].point == "RIGHT"
end
local width, height
do
    Check(TiboQoLMinimapButton and TiboQoLMinimapButton._shown, "minimap button: shown by default")
    TiboQoLMinimapButton._scripts.OnClick(TiboQoLMinimapButton, "LeftButton")
    Check(TiboQoLFrame and TiboQoLFrame._shown, "minimap button: a click opens the window")
    TiboQoLMinimapButton._scripts.OnClick(TiboQoLMinimapButton, "LeftButton")
    Check(not TiboQoLFrame._shown, "minimap button: a click again closes it")
    SlashCmdList.TIBO("qol")
    Check(TiboQoLFrame._shown, "/tibo qol opens the window")
    width, height = TiboQoLFrame:GetWidth(), TiboQoLFrame:GetHeight()

    -- The list: General, then the modules in their order, each with its
    -- summary and its switch; no scroll bar for so few.
    local flight, alert = Row("flightBar"), Row("pvpAlert")
    Check(Row("general") and flight and alert and #TiboQoLFrame.rows == 2 and TiboQoLFrame.rows[1] == flight,
        "the list: General, the flight bar, the PvP alert")
    Check(flight.title:GetText() == L["Flight bar"] and flight.summary:GetText() == L["Time left on a flight"]
        and alert.summary:GetText() == L["Enemy players nearby"] and flight.switch and alert.switch
        and not Row("general").switch, "the list: titles, summaries and switches, in " .. LOCALE)
    Check(not TiboQoLFrame.listBar._shown, "the list: no scroll bar for three entries")
    Check(Shows("general") and HasText(L["Minimap button"]) and HasText(kitNs.L["Look"]),
        "General is shown at first, with the minimap button and the Look card")
    if LOCALE == "esES" then
        Check(HasText("Barra de vuelo") and HasText("Botón del minimapa") and HasText("Aviso JcJ")
            and HasText("Jugadores enemigos cerca"), "esES: the window is in Spanish")
    end

    -- Selecting a row shows its page; the PvP alert's: the enemy nameplates
    -- line follows the game's setting.
    Select("pvpAlert")
    Check(TiboQoLDB.selected == "pvpAlert" and Shows("pvpAlert"), "a click on a row selects it and shows its page")
    Check(HasText(L["PvP alert"]) and HasText(pvp.description)
        and HasText(L["Only if attackable"]) and HasText(L["List of enemies"]) and not HasText(L["Minimap button"]),
        "PvP alert: its page, its description and its rows")
    Check(HasText(L["on"]) and not HasPart(L["off in the game's settings"]), "PvP alert: enemy nameplates on")
    cvars.nameplateShowEnemies = "0"
    TiboQoLFrame:Hide()
    SlashCmdList.TIBO("qol")
    Check(Shows("pvpAlert"), "the selection stays as the window opens again")
    Check(HasPart(L["off in the game's settings"]), "PvP alert: the page says enemy nameplates are off")
    cvars.nameplateShowEnemies = "1"
    local attackable = Control(L["Only if attackable"])
    attackable._scripts.OnClick(attackable)
    Check(alertSettings.onlyAttackable == true, "PvP alert: the Only if attackable switch")
    attackable._scripts.OnClick(attackable)
    -- The list's switch hides the list at once, and shows it again with its enemies.
    Plate("nameplate20", Enemy({ guid = "Player-1-LS", name = "Listed" }))
    local listSwitch, shownList = Control(L["List of enemies"]), pvp.list
    Check(listSwitch and shownList._shown, "PvP alert: an enemy on the list, before its switch")
    listSwitch._scripts.OnClick(listSwitch)
    Check(alertSettings.list == false and not shownList._shown, "PvP alert: the list's switch off hides the list")
    listSwitch._scripts.OnClick(listSwitch)
    Check(alertSettings.list == true and shownList._shown, "PvP alert: the list's switch on shows it again")

    -- The page's switch turns the module off and on, the row's switch drawn
    -- with it.
    local pageSwitch = PageSwitch(pvp)
    Check(pageSwitch and On(pageSwitch) and On(alert.switch), "PvP alert: its page's switch, on")
    pageSwitch._scripts.OnClick(pageSwitch)
    Check(alertSettings.enabled == false and not On(pageSwitch) and not On(alert.switch)
        and Plate("nameplate20", Enemy({ guid = "Player-1-W1" })) == 0, "the page's switch turns the module off")
    pageSwitch._scripts.OnClick(pageSwitch)
    Check(alertSettings.enabled == true and On(alert.switch)
        and Plate("nameplate21", Enemy({ guid = "Player-1-W2" })) == 1, "the page's switch turns it on again")
    pvp.list:Hide()
    pvp.message:Hide()

    -- Placing the big messages: Move shows samples, not fading, and the frame
    -- takes the mouse; a drop saves the place.
    local message = pvp.message
    message.EnableMouse = function(self, on) self._mouseOn = on and true or false end
    Plate("nameplate22", Enemy({ guid = "Player-1-PL1", name = "Before" }))
    local place = Control(L["Place the messages"])
    Check(place and place.text:GetText() == L["Move"], "placing: the Place the messages row, Move")
    place._scripts.OnClick(place)
    Check(place.text:GetText() == L["Done"] and message._shown and message._mouseOn and #message.samples == 3
        and #message.lines == 0 and message.samples[1].name:GetText() == "Zedrik"
        and message.samples[1].name._tc[1] == 1 and message.samples[1].detail:GetText() == "— Rogue 58"
        and message._scripts.OnDragStart, "placing: Move shows three samples, the frame dragged, the messages before gone")
    Pump(6)
    Check(message._shown and #message.samples == 3 and message.samples[3]._alpha == 1,
        "placing: the samples do not fade")
    Check(Plate("nameplate22", Enemy({ guid = "Player-1-PL2", name = "During" })) == 1 and #message.lines == 0
        and #message.samples == 3, "placing: an alert sounds, its message left out while placing")
    message.GetPoint = function() return "TOPLEFT", UIParent, "TOPLEFT", 100, -50 end
    message._scripts.OnDragStop(message)
    local at = alertSettings.messagePlace
    Check(type(at) == "table" and at[1] == "TOPLEFT" and at[2] == "TOPLEFT" and at[3] == 100 and at[4] == -50,
        "placing: a drop saves the place")
    place._scripts.OnClick(place)
    Check(place.text:GetText() == L["Move"] and not message._shown and not message._mouseOn
        and #message.samples == 0, "placing: Done hides the samples")
    Check(Plate("nameplate22", Enemy({ guid = "Player-1-PL3", name = "After" })) == 1 and message._shown
        and message.lines[1].name:GetText() == "After", "placing: after Done an alert shows as usual")
    -- Closing the window, and the module turned off, end it too.
    place._scripts.OnClick(place)
    TiboQoLFrame:Hide()
    TiboQoLFrame._scripts.OnHide(TiboQoLFrame)
    Check(not message._shown and #message.samples == 0, "placing: closing the window ends it")
    SlashCmdList.TIBO("qol")
    place._scripts.OnClick(place)
    ns.SetEnabled(pvp, false)
    Check(not message._shown and #message.samples == 0 and not message._mouseOn, "placing: the module off ends it")
    ns.SetEnabled(pvp, true)

    -- The size: 100% at first, applied at once, the place kept in the
    -- screen's units at any size, limits kept.
    local size = Control(L["Size of the messages, %"]) or nil
    for _, f in ipairs(frames) do
        if f._kind == "Slider" and f.tipTitle == L["Size of the messages, %"] and Visible(f) then size = f end
    end
    Check(alertSettings.messageScale == 100 and message:GetScale() == 1 and size,
        "size: 100% at first, its slider on the page")
    size._scripts.OnValueChanged(size, 150)
    local point = message._points[1]
    Check(alertSettings.messageScale == 150 and message:GetScale() == 1.5 and point.point == "TOPLEFT"
        and Near(point.x, 100 / 1.5) and Near(point.y, -50 / 1.5), "size: 150% at once, the place kept")
    place._scripts.OnClick(place)
    Check(message.samples[1]._parent == message and message:GetScale() == 1.5, "size: the samples drawn at it")
    message.GetPoint = function() return "TOPLEFT", UIParent, "TOPLEFT", 60, -40 end
    message._scripts.OnDragStop(message)
    at = alertSettings.messagePlace
    Check(Near(at[3], 90) and Near(at[4], -60), "size: a drop at 150% saved in the screen's units")
    place._scripts.OnClick(place)
    size._scripts.OnValueChanged(size, 300)
    Check(alertSettings.messageScale == 200 and message:GetScale() == 2, "size: kept to 200% at most")
    alertSettings.messageScale = 20
    ns.SetEnabled(pvp, false)
    ns.SetEnabled(pvp, true)
    Check(message:GetScale() == 0.5, "size: a saved 20% is read as 50%")
    alertSettings.messageScale = nil
    ns.SetEnabled(pvp, false)
    ns.SetEnabled(pvp, true)
    Check(message:GetScale() == 1, "size: a save without it is read as 100%")
    -- A malformed place: the default one.
    local saved = alertSettings.messagePlace
    alertSettings.messagePlace = { "TOP", 5 }
    ns.SetEnabled(pvp, false)
    ns.SetEnabled(pvp, true)
    point = message._points[1]
    Check(point.point == "TOP" and point.rel == UIParent and point.relPoint == "CENTER" and point.x == 0
        and point.y == 240, "placing: a malformed place falls back to the default")
    alertSettings.messagePlace, alertSettings.messageScale = saved, 150
    Pump(6)

    -- A row's switch turns its module on and off without selecting it, and
    -- the bar works (it was turned off above).
    Check(not On(flight.switch), "the flight bar's row: off, as turned off above")
    flight.switch._scripts.OnClick(flight.switch)
    Check(TiboQoLDB.modules.flightBar.enabled == true and On(flight.switch) and Shows("pvpAlert"),
        "the row's switch turns the module on, the selection kept")
    bar = module.bar
    Fly(2)
    Check(bar._shown, "on again: the bar shows a flight")
    flight.switch._scripts.OnClick(flight.switch)
    Check(not bar._shown and TiboQoLCharDB.flight == nil and not Watching()
        and TiboQoLDB.modules.flightBar.enabled == false and not On(flight.switch),
        "the row's switch, off mid-flight: hidden, cleared, not watching")
    Landing()
    Fly(2)
    Pump(5)
    Check(not bar._shown and TiboQoLCharDB.flight == nil and not Watching(), "off from the row: a flight shows nothing")
    Landing()
    flight.switch._scripts.OnClick(flight.switch)
    Check(TiboQoLDB.modules.flightBar.enabled == true, "the row's switch turns it on again")

    -- Move: the sample shows and can be dragged; closing the window ends it.
    Select("flightBar")
    Check(Shows("flightBar") and HasText(L["Place the bar"]) and On(PageSwitch(module)), "the flight bar's page")
    local move = Control(L["Place the bar"])
    move._scripts.OnClick(move)
    Check(bar._shown and bar.destination:GetText() == L["Drag the bar"] and move.text:GetText() == L["Done"],
        "Move: the sample bar shows")
    bar._scripts.OnDragStop(bar)
    local place = TiboQoLDB.modules.flightBar.place
    Check(type(place) == "table" and place[1] == "CENTER" and place[3] == 0, "Move: the place is saved as dropped")
    TiboQoLFrame:Hide()
    TiboQoLFrame._scripts.OnHide(TiboQoLFrame)
    Check(not bar._shown, "Move: closing the window ends it")
    SlashCmdList.TIBO("qol")

    -- The minimap switch hides the button.
    Select("general")
    local minimap = Control(L["Minimap button"])
    minimap._scripts.OnClick(minimap)
    Check(TiboQoLDB.minimap.shown == false and not TiboQoLMinimapButton._shown, "the minimap switch hides the button")
    minimap._scripts.OnClick(minimap)
    Check(TiboQoLMinimapButton._shown, "the minimap switch shows it again")

    -- The game's options page opens the window.
    TiboQoLFrame:Hide()
    Check(optionsPage and optionsPage.name == "TiboQoL", "the options page is listed")
    optionsPage.button._scripts.OnClick(optionsPage.button)
    Check(TiboQoLFrame._shown, "the options page opens the window")

    -- The selection is kept across a reload, in the saved variables.
    Select("pvpAlert")
    TiboQoLFrame:Hide()
    Reload()
    SlashCmdList.TIBO("qol")
    Check(TiboQoLFrame._shown and Shows("pvpAlert"), "after a reload the window shows the entry selected before")
    TiboQoLFrame:Hide()
    -- The big messages after the reload: where they were dropped, at their size.
    for _, candidate in ipairs(ns.modules) do
        if candidate.key == "pvpAlert" then pvp = candidate end
    end
    Plate("nameplate23", Enemy({ guid = "Player-1-RL", name = "Reloaded" }))
    local point = pvp.message and pvp.message._points[1]
    Check(point and pvp.message:GetScale() == 1.5 and point.point == "TOPLEFT" and Near(point.x, 60)
        and Near(point.y, -40), "after a reload the big messages are where they were dropped, at their size")
    Pump(6)
    pvp.list:Hide()
end

-- Many modules: the window keeps its size, the list scrolls ------------------------
do
    Reload()
    local fakes = 15
    for index = 1, fakes do
        local key = "fake" .. index
        ns.AddModule({ key = key, title = "Fake " .. index, defaults = { enabled = index % 2 == 0 },
            summary = index % 3 ~= 0 and ("Made up, number " .. index) or nil,
            description = "A module made up for the test, number " .. index .. ", its description long enough "
                .. "to be cut on its row.",
            Enable = function() end, Disable = function() end })
    end
    -- The first with more settings than its page has room for.
    ns.modules[3].Rows = function()
        local list = {}
        for index = 1, 14 do
            list[index] = { "Setting " .. index, "A made-up setting.", function() return "", false end, function() end }
        end
        return list
    end
    local total = #ns.modules
    TiboQoLDB.selected = "fake" .. fakes
    SlashCmdList.TIBO("qol")
    local rows, scrollBar, list = TiboQoLFrame.rows, TiboQoLFrame.listBar, TiboQoLFrame.list
    local shown = #rows
    Check(TiboQoLFrame:GetWidth() == width and TiboQoLFrame:GetHeight() == height,
        ("many modules: the window keeps its size, %sx%s, got %sx%s"):format(tostring(width), tostring(height),
        tostring(TiboQoLFrame:GetWidth()), tostring(TiboQoLFrame:GetHeight())))
    local _, high = scrollBar:GetMinMaxValues()
    Check(shown > 2 and shown < total and scrollBar._shown and high == total - shown,
        ("many modules: %d rows in view of %d, the bar shown up to %d"):format(shown, total, high))
    Check(Row("fake" .. fakes) and Shows("fake" .. fakes) and rows[shown].key == "fake" .. fakes
        and scrollBar:GetValue() == high, "many modules: the selected one, last, is in view and shown")
    Check(Row("fake9") and Row("fake9").summary:GetText() == ns.modules[2 + 9].description,
        "many modules: without a summary, the description")
    -- The wheel up to the top, then down to the end.
    for _ = 1, total do list._scripts.OnMouseWheel(list, 1) end
    Check(rows[1].key == "flightBar" and Row("general") and scrollBar:GetValue() == 0 and not Row("fake" .. fakes),
        "many modules: the wheel up shows the first ones")
    list._scripts.OnMouseWheel(list, -1)
    Check(rows[1].key == ns.modules[3].key and scrollBar:GetValue() == 2,
        "many modules: one turn of the wheel down moves two rows")
    -- A row scrolled into view: its switch and a click work on its module.
    local row = rows[shown]
    local target = row.module
    local was = TiboQoLDB.modules[target.key].enabled
    row.switch._scripts.OnClick(row.switch)
    Check(TiboQoLDB.modules[target.key].enabled == not was and On(row.switch) == not was,
        "many modules: a scrolled row's switch turns its own module")
    row._scripts.OnClick(row)
    Check(TiboQoLDB.selected == target.key and Shows(target.key), "many modules: a scrolled row selects its own")
    for _ = 1, total do list._scripts.OnMouseWheel(list, -1) end
    Check(rows[shown].key == "fake" .. fakes and scrollBar:GetValue() == high,
        "many modules: the wheel down stops at the last")
    -- A page taller than the window scrolls; a short one does not.
    local function PageRange(key)
        for _, f in ipairs(frames) do
            if f._kind == "Slider" and f._parent == TiboQoLFrame.pages[key] then
                local _, top = f:GetMinMaxValues()
                return top, f._shown
            end
        end
    end
    local long, longShown = PageRange("fake1")
    local short, shortShown = PageRange("fake2")
    Check(long and long > 0 and longShown and short == 0 and not shortShown,
        ("a page of 14 settings scrolls (%s more), a short one not (%s)"):format(tostring(long), tostring(short)))
    TiboQoLFrame:Hide()
end

Check(#errors == 0, ("no error reported by a handler, got %d"):format(#errors))
say(("%d cases, %d failed (%s, %s)"):format(cases, failures, LOCALE, TiboKit.Theme()))
os.exit(failures == 0 and 0 or 1)
