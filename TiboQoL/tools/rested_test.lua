-- Offline test of the rested XP module (Rested.lua), not part of the addon.
-- Loads TiboKit and TiboQoL against TiboRoleBind's game mock (the top of
-- TiboRoleBind/tools/preview.lua, up to where it loads the addons), with the
-- readings TiboKit kept before the module did in TiboKitDB: they are taken
-- once, with the rank and the window's place. Two characters log in after one
-- another, and /tibo rested shows the lines TiboCraftProfit's rested command
-- once made from the same data (kept below as they were). Then a character on
-- the other faction whose Well Rested rank is read from a faked Legacy tree
-- (C_Traits), beside one using the rank set by hand. The window's buttons 0
-- to 5 and the slider on the module's page set that rank too and redraw each
-- other; the window follows a drag of its grip. Turned off: nothing recorded,
-- the readings kept, the window hidden, the commands opening the page. Last,
-- the addons loaded again on an esES client: the window in Spanish.
-- Usage (from the TiboQoL folder, needs LuaJIT or Lua 5.1):
--   luajit tools/rested_test.lua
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

-- The mock: everything in preview.lua before it loads TiboKit and TiboRoleBind.
local preview = assert(Read("../TiboRoleBind/tools/preview.lua"), "run from the TiboQoL folder")
local cut = assert(preview:find("\n-- TiboKit first", 1, true), "mock marker not found in preview.lua")
arg = { [0] = "preview" } -- (the mock reads its options from `arg`; defaults)
assert(loadstring(preview:sub(1, cut), "=mock"))()

local failures = 0
local function Check(ok, what)
    if not ok then
        failures = failures + 1
        io.write("FAIL: ", what, "\n")
    end
end

-- What the mock leaves out ------------------------------------------------------

-- Every frame made, with the events it registers.
local made = {}
local MockCreateFrame = CreateFrame
function CreateFrame(kind, name, parent, template)
    local frame = MockCreateFrame(kind, name, parent, template)
    frame._events = {}
    frame.RegisterEvent = function(self, event) self._events[event] = true end
    frame.UnregisterEvent = function(self, event) self._events[event] = nil end
    made[#made + 1] = frame
    return frame
end
local function Send(event, ...)
    for index = 1, #made do
        local frame = made[index]
        if frame._events[event] and frame._scripts.OnEvent then
            frame._scripts.OnEvent(frame, event, ...)
        end
    end
end
geterrorhandler = function()
    return function(message) Check(false, "error: " .. tostring(message)) end
end

local printed = {}
print = function(...)
    local parts = {}
    for index = 1, select("#", ...) do
        parts[index] = tostring((select(index, ...)))
    end
    printed[#printed + 1] = table.concat(parts, " ")
end

local NOW = 1700000000
time = function() return NOW end
local HOUR, DAY = 3600, 86400
local faction = "Alliance"
GetRealmName = function() return "Forever" end
UnitFactionGroup = function() return faction end
GetMaxPlayerLevel = function() return 60 end
RAID_CLASS_COLORS = { MAGE = { colorStr = "ff3fc7eb" }, WARRIOR = { colorStr = "ffc69b6d" },
    ROGUE = { colorStr = "fffff468" }, PRIEST = { colorStr = "ffffffff" } }
local player -- the character logged in
UnitName = function() return player.name end
UnitClass = function() return player.class:lower(), player.class end
UnitLevel = function() return player.level end
UnitXPMax = function() return player.bar end
GetXPExhaustion = function() return player.xp end
IsResting = function() return player.resting end
-- The Legacy tree, given to the kit as C_Traits only in the Well Rested cases
-- below: `legacy` is what it answers for Well Rested (nil: no config yet).
local legacy
local TRAITS = {
    GetConfigIDByTreeID = function(tree) return tree == 1188 and legacy and 7 or nil end,
    GetNodeInfo = function(config, node) return config == 7 and node == 110301 and legacy or nil end,
}

local function Serialize(value)
    if type(value) ~= "table" then
        return type(value) == "string" and string.format("%q", value) or tostring(value)
    end
    local keys = {}
    for key in pairs(value) do
        keys[#keys + 1] = key
    end
    table.sort(keys, function(a, b) return tostring(a) < tostring(b) end)
    local parts = {}
    for _, key in ipairs(keys) do
        parts[#parts + 1] = "[" .. Serialize(key) .. "]=" .. Serialize(value[key])
    end
    return "{" .. table.concat(parts, ",") .. "}"
end

-- The kit's readings from before the module: Alta (an old reading), Charlie away
-- from an inn, Echo resting long enough to be full, Delta never read, Bravo
-- at the top level, and Hordie on the other faction.
TiboKitDB = { wellRested = 2, windows = { TiboKitRestedFrame = { "CENTER", "CENTER", 15, -41 } }, characters = {
    ["Forever-Alliance"] = {
        Alta = { class = "MAGE", rested = { xp = 100, bar = 5000, level = 18, resting = true,
            at = NOW - 5 * DAY } },
        Bravo = { class = "WARRIOR", rested = { max = true } },
        Charlie = { class = "ROGUE", rested = { xp = 1200, bar = 8800, level = 24,
            resting = false, at = NOW - 3 * DAY } },
        Delta = { class = "PRIEST" },
        Echo = { class = "MAGE", rested = { xp = 30000, bar = 40000, level = 40, resting = true, at = NOW - 20 * DAY } },
    },
    ["Forever-Horde"] = {
        Hordie = { class = "SHAMAN", rested = { xp = 0, bar = 9000, level = 25, resting = true, at = NOW - DAY } },
    },
} }

-- The addons, as the game loads them ---------------------------------------------

local loggedIn = false
IsLoggedIn = function() return loggedIn end
local ns, module
local function LoadFiles(folder, name)
    local private = {} -- (the game gives every file of an addon the same private table)
    for line in io.lines(folder .. "/" .. name .. ".toc") do
        if line:match("%.lua$") then
            assert(loadfile(folder .. "/" .. line))(name, private)
        end
    end
    return private
end
-- Logs `character` in: both addons loaded again, on the saved variables as
-- the last session left them.
local function Login(character)
    for _, frame in ipairs(made) do
        frame._events = {}
    end
    loggedIn, player = false, character
    LoadFiles("../TiboKit", "TiboKit")
    ns = LoadFiles(".", "TiboQoL")
    for _, each in ipairs(ns.modules) do
        module = each.key == "rested" and each or module
    end
    Send("ADDON_LOADED", "TiboKit")
    Send("ADDON_LOADED", "TiboQoL")
    loggedIn = true
    Send("PLAYER_LOGIN")
    Send("PLAYER_ENTERING_WORLD", true, false)
end

-- First login, Alta: the kit's readings taken, then her own.
local before = Serialize(TiboKitDB.characters["Forever-Horde"])
Login({ name = "Alta", class = "MAGE", level = 20, bar = 7400, xp = 2600, resting = true })
local saved = TiboQoLDB.modules.rested
Check(saved.enabled == true, "the module is on by default")
Check(saved.wellRested == 2, "the kit's Well Rested rank is taken")
local alliance, horde = saved.characters["Forever-Alliance"], saved.characters["Forever-Horde"]
Check(alliance.Charlie and alliance.Charlie.rested.xp == 1200, "Charlie is taken")
Check(alliance.Delta and alliance.Delta.rested == nil and alliance.Delta.class == "PRIEST", "Delta is taken, unread")
Check(horde and Serialize(horde) == before, "the other faction's character is taken as it was")
Check(alliance.Alta.rested.xp == 2600 and alliance.Alta.rested.at == NOW and alliance.Alta.rested.level == 20,
    "Alta's own reading replaces the old one")
Check(TiboKitDB.windows.TiboQoLRestedFrame and TiboKitDB.windows.TiboQoLRestedFrame[4] == -41,
    "the window opens where the kit's was left")

-- Her XP moves while she plays: each recording event takes a new reading.
for _, event in ipairs({ "PLAYER_ENTERING_WORLD", "PLAYER_UPDATE_RESTING", "PLAYER_XP_UPDATE", "PLAYER_LEVEL_UP",
    "UPDATE_EXHAUSTION" }) do
    NOW = NOW + 60
    player.xp = player.xp + 50
    Send(event)
    Check(alliance.Alta.rested.xp == player.xp and alliance.Alta.rested.at == NOW, event .. " records a reading")
end
NOW = NOW + HOUR
player.xp = 2900
Send("UPDATE_EXHAUSTION")

-- What TiboCraftProfit's ns.RestedLines made from the same data, at each check (the
-- command that sets the rank written as /tibo's, and its rank line worded as the
-- kit's, which reads each character's own): the lines the kit's must be.
local EXPECTED = {
    ["Alta playing, resting, Well Rested 2"] = {
        "|cffa0a0a0Well Rested rank 2 for characters not read yet|r",
        "|cff3fc7ebAlta|r: |cffa0a0a0level 20|r |cffa0a0a0[|r|cff40c040|||||r|cffa0a0a0||||||||||||||||]|r |cffffffff24%|r |cffa0a0a0(0.4 levels, 2900 / 11988)|r full in |cffffffff7.6 days|r |cff40c040resting|r",
        "|cffc69b6dBravo|r: |cffa0a0a0top level, no rested XP|r",
        "|cfffff468Charlie|r: |cffa0a0a0level 24|r |cffa0a0a0[|r|cff40c040|||||r|cffa0a0a0||||||||||||||||]|r |cffffffff16%|r |cffa0a0a0(0.3 levels, 2285 / 14256)|r full in |cffffffff33.6 days|r |cffff8040logged out away from an inn|r|cffa0a0a0 (8.4 in an inn)|r",
        "|cffffffffDelta|r: |cffa0a0a0no data yet: log in on it once|r",
        "|cff3fc7ebEcho|r: |cffa0a0a0level 40|r |cffa0a0a0[|r|cff40c040|||||||||||||||||||||r|cffa0a0a0]|r |cff40c040100%|r |cffa0a0a0(1.6 levels, 64800 / 64800)|r |cff40c040full|r",
    },
    ["Foxtrot playing, not resting, Well Rested 2"] = {
        "|cffa0a0a0Well Rested rank 2 for characters not read yet|r",
        "|cff3fc7ebAlta|r: |cffa0a0a0level 20|r |cffa0a0a0[|r|cff40c040|||||||r|cffa0a0a0||||||||||||||]|r |cffffffff28%|r |cffa0a0a0(0.5 levels, 3399 / 11988)|r full in |cffffffff7.2 days|r |cff40c040logged out resting|r",
        "|cffc69b6dBravo|r: |cffa0a0a0top level, no rested XP|r",
        "|cfffff468Charlie|r: |cffa0a0a0level 24|r |cffa0a0a0[|r|cff40c040|||||r|cffa0a0a0||||||||||||||||]|r |cffffffff17%|r |cffa0a0a0(0.3 levels, 2433 / 14256)|r full in |cffffffff33.2 days|r |cffff8040logged out away from an inn|r|cffa0a0a0 (8.3 in an inn)|r",
        "|cffffffffDelta|r: |cffa0a0a0no data yet: log in on it once|r",
        "|cff3fc7ebEcho|r: |cffa0a0a0level 40|r |cffa0a0a0[|r|cff40c040|||||||||||||||||||||r|cffa0a0a0]|r |cff40c040100%|r |cffa0a0a0(1.6 levels, 64800 / 64800)|r |cff40c040full|r",
        "|cffc69b6dFoxtrot|r: |cffa0a0a0level 33|r |cffa0a0a0[|r|cff40c040|||r|cffa0a0a0||||||||||||||||||]|r |cffffffff11%|r |cffa0a0a0(0.2 levels, 4000 / 35154)|r full in |cffffffff35.4 days|r |cffff8040not resting|r|cffa0a0a0 (8.9 in an inn)|r",
    },
    ["Foxtrot, two hours on, no Well Rested"] = {
        "|cff3fc7ebAlta|r: |cffa0a0a0level 20|r |cffa0a0a0[|r|cff40c040|||||||r|cffa0a0a0||||||||||||||]|r |cffffffff31%|r |cffa0a0a0(0.5 levels, 3455 / 11100)|r full in |cffffffff6.9 days|r |cff40c040logged out resting|r",
        "|cffc69b6dBravo|r: |cffa0a0a0top level, no rested XP|r",
        "|cfffff468Charlie|r: |cffa0a0a0level 24|r |cffa0a0a0[|r|cff40c040|||||r|cffa0a0a0||||||||||||||||]|r |cffffffff18%|r |cffa0a0a0(0.3 levels, 2369 / 13200)|r full in |cffffffff32.8 days|r |cffff8040logged out away from an inn|r|cffa0a0a0 (8.2 in an inn)|r",
        "|cffffffffDelta|r: |cffa0a0a0no data yet: log in on it once|r",
        "|cff3fc7ebEcho|r: |cffa0a0a0level 40|r |cffa0a0a0[|r|cff40c040|||||||||||||||||||||r|cffa0a0a0]|r |cff40c040100%|r |cffa0a0a0(1.5 levels, 60000 / 60000)|r |cff40c040full|r",
        "|cffc69b6dFoxtrot|r: |cffa0a0a0level 33|r |cffa0a0a0[|r|cff40c040|||r|cffa0a0a0||||||||||||||||||]|r |cffffffff12%|r |cffa0a0a0(0.2 levels, 4000 / 32550)|r full in |cffffffff35.1 days|r |cffff8040not resting|r|cffa0a0a0 (8.8 in an inn)|r",
    },
    ["Foxtrot, Well Rested 5"] = {
        "|cffa0a0a0Well Rested rank 5 for characters not read yet|r",
        "|cff3fc7ebAlta|r: |cffa0a0a0level 20|r |cffa0a0a0[|r|cff40c040|||||||r|cffa0a0a0||||||||||||||]|r |cffffffff27%|r |cffa0a0a0(0.5 levels, 3566 / 13320)|r full in |cffffffff7.3 days|r |cff40c040logged out resting|r",
        "|cffc69b6dBravo|r: |cffa0a0a0top level, no rested XP|r",
        "|cfffff468Charlie|r: |cffa0a0a0level 24|r |cffa0a0a0[|r|cff40c040|||||r|cffa0a0a0||||||||||||||||]|r |cffffffff16%|r |cffa0a0a0(0.3 levels, 2603 / 15840)|r full in |cffffffff33.4 days|r |cffff8040logged out away from an inn|r|cffa0a0a0 (8.4 in an inn)|r",
        "|cffffffffDelta|r: |cffa0a0a0no data yet: log in on it once|r",
        "|cff3fc7ebEcho|r: |cffa0a0a0level 40|r |cffa0a0a0[|r|cff40c040|||||||||||||||||||||r|cffa0a0a0]|r |cff40c040100%|r |cffa0a0a0(1.8 levels, 72000 / 72000)|r |cff40c040full|r",
        "|cffc69b6dFoxtrot|r: |cffa0a0a0level 33|r |cffa0a0a0[|r|cff40c040|||r|cffa0a0a0||||||||||||||||||]|r |cffffffff10%|r |cffa0a0a0(0.2 levels, 4000 / 39060)|r full in |cffffffff35.9 days|r |cffff8040not resting|r|cffa0a0a0 (9.0 in an inn)|r",
    },
    ["Foxtrot after a second login"] = {
        "|cff3fc7ebAlta|r: |cffa0a0a0level 20|r |cffa0a0a0[|r|cff40c040|||||||r|cffa0a0a0||||||||||||||]|r |cffffffff31%|r |cffa0a0a0(0.5 levels, 3455 / 11100)|r full in |cffffffff6.9 days|r |cff40c040logged out resting|r",
        "|cffc69b6dBravo|r: |cffa0a0a0top level, no rested XP|r",
        "|cfffff468Charlie|r: |cffa0a0a0level 24|r |cffa0a0a0[|r|cff40c040|||||r|cffa0a0a0||||||||||||||||]|r |cffffffff18%|r |cffa0a0a0(0.3 levels, 2369 / 13200)|r full in |cffffffff32.8 days|r |cffff8040logged out away from an inn|r|cffa0a0a0 (8.2 in an inn)|r",
        "|cffffffffDelta|r: |cffa0a0a0no data yet: log in on it once|r",
        "|cff3fc7ebEcho|r: |cffa0a0a0level 40|r |cffa0a0a0[|r|cff40c040|||||||||||||||||||||r|cffa0a0a0]|r |cff40c040100%|r |cffa0a0a0(1.5 levels, 60000 / 60000)|r |cff40c040full|r",
        "|cffc69b6dFoxtrot|r: |cffa0a0a0level 33|r |cffa0a0a0[|r|cff40c040|||r|cffa0a0a0||||||||||||||||||]|r |cffffffff12%|r |cffa0a0a0(0.2 levels, 4000 / 32550)|r full in |cffffffff35.1 days|r |cffff8040not resting|r|cffa0a0a0 (8.8 in an inn)|r",
    },
}

-- What the window shows, against what TiboCraftProfit printed for the same data.
local function WindowLines()
    local lines = {}
    for _, line in ipairs(TiboQoLRestedFrame.lines) do
        if line._shown then
            lines[#lines + 1] = line._text
        end
    end
    return lines
end
local function Plain(text)
    return (text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("||", "|"))
end
local compared = 0
local function Compare(label)
    SlashCmdList.TIBO("rested")
    local mine = WindowLines()
    Check(TiboQoLRestedFrame._shown, label .. ": the window is shown")
    io.write("-- ", label, "\n")
    for _, line in ipairs(mine) do
        io.write("  ", Plain(line), "\n")
    end
    local theirs = assert(EXPECTED[label], label)
    Check(#mine == #theirs, label .. ": " .. #mine .. " lines, TiboCraftProfit " .. #theirs)
    for index = 1, math.max(#mine, #theirs) do
        Check(mine[index] == theirs[index], label .. ", line " .. index .. ":\n  module: " .. tostring(mine[index]) ..
            "\n  TiboCraftProfit: " .. tostring(theirs[index]))
        compared = compared + 1
    end
end

Compare("Alta playing, resting, Well Rested 2")
for _, line in ipairs(WindowLines()) do
    Check(not line:find("Hordie", 1, true), "the other faction's character isn't listed")
end

-- Alta logs out (the XP bar is gone by then: her last reading stays) ----------

player.bar = 0
Send("PLAYER_LOGOUT")
Check(alliance.Alta.rested.xp == 2900 and alliance.Alta.rested.bar == 7400, "logout keeps the last reading")

-- Ten hours later, Foxtrot: away from an inn --------------------------------------

NOW = NOW + 10 * HOUR
Login({ name = "Foxtrot", class = "WARRIOR", level = 33, bar = 21700, xp = 4000, resting = false })
Check(alliance.Foxtrot.rested.xp == 4000 and alliance.Foxtrot.class == "WARRIOR", "Foxtrot's reading")
Compare("Foxtrot playing, not resting, Well Rested 2")

-- The rank, from /tibo rested <0-5>.
NOW = NOW + 2 * HOUR
SlashCmdList.TIBO("rested 0")
Check(saved.wellRested == 0, "/tibo rested 0 clears the rank")
Compare("Foxtrot, two hours on, no Well Rested")
SlashCmdList.TIBO("rested 5")
Check(saved.wellRested == 5, "/tibo rested 5 sets the rank")
Compare("Foxtrot, Well Rested 5")
SlashCmdList.TIBO("rested 7")
SlashCmdList.TIBO("rested abc")
Check(saved.wellRested == 5 and #printed == 0, "a rank out of range is ignored, nothing said in the chat")

-- The rank, from the window's buttons 0 to 5: each shows the saved rank, and
-- a click saves it and redraws the lines (read without /tibo rested, which
-- would redraw them itself).
local window = TiboQoLRestedFrame
local function Chosen()
    local active = {}
    for index, button in ipairs(window.ranks) do
        if button.state == "active" then
            active[#active + 1] = index - 1
        end
    end
    return table.concat(active, ",")
end
Check(#window.ranks == 6 and window.ranks[1].text._text == "0" and window.ranks[6].text._text == "5",
    "the window has a button per rank, 0 to 5")
Check(window.ranks[1].tipTitle == "Well Rested (Legacy)" and window.ranks[6].tipText:find("/tibo rested", 1, true),
    "the buttons explain themselves")
Check(window.rankLabel._text == "Well Rested rank (Legacy) of the characters not read yet", "the buttons' label")
Check(Chosen() == "5", "the button of the saved rank, 5, is lit: " .. Chosen())
Check(math.abs(window:GetHeight() - (TiboKit.HEADER + 34 + 32 + 7 * 18)) < 0.01,
    "the window's height counts the rank's row: " .. window:GetHeight())
window.ranks[3]._scripts.OnClick(window.ranks[3], "LeftButton")
Check(saved.wellRested == 2, "a click on 2 saves the rank")
Check(Chosen() == "2", "a click on 2 lights it alone: " .. Chosen())
local clicked = WindowLines()
Check(clicked[1] and Plain(clicked[1]) == "Well Rested rank 2 for characters not read yet", "a click redraws the lines")
Check(clicked[2] and Plain(clicked[2]):find("/ 11988)", 1, true) ~= nil,
    "the unread characters' cap follows the rank clicked: " .. tostring(clicked[2] and Plain(clicked[2])))
window.ranks[1]._scripts.OnClick(window.ranks[1], "LeftButton")
Check(saved.wellRested == 0, "a click on 0 clears the rank")
Check(Chosen() == "0", "a click on 0 lights it alone: " .. Chosen())
clicked = WindowLines()
Check(#clicked == 6 and clicked[1]:find("Alta", 1, true) ~= nil, "with no rank, no line about it")
SlashCmdList.TIBO("rested 3")
Check(saved.wellRested == 3 and Chosen() == "3", "/tibo rested 3 lights the button 3: " .. Chosen())

-- A later login doesn't take the kit's again: the rank set to 0 stays 0.
SlashCmdList.TIBO("rested 0")
Login(player)
Check(TiboKitDB.wellRested == 2 and saved.wellRested == 0 and TiboQoLDB.modules.rested == saved,
    "the kit's readings are taken once")
Compare("Foxtrot after a second login")

-- /tibo lists it; /tibo qol rested opens it too.
SlashCmdList.TIBO("")
local listed = false
for _, line in ipairs(printed) do
    listed = listed or line:find("/tibo rested [0-5]", 1, true) ~= nil
end
Check(listed, "/tibo lists rested")
TiboQoLRestedFrame:Hide()
SlashCmdList.TIBO("qol rested")
Check(TiboQoLRestedFrame._shown, "/tibo qol rested opens the window")

-- The module's page: its slider and the window's buttons follow each other.
window = TiboQoLRestedFrame
SlashCmdList.TIBO("qol")
local slider
for _, frame in ipairs(made) do
    if frame._kind == "Slider" and frame.tipTitle == "Well Rested (Legacy)" then
        slider = frame
    end
end
Check(slider ~= nil, "the page has the rank's slider")
if slider then
    slider._scripts.OnValueChanged(slider, 4)
    Check(saved.wellRested == 4 and Chosen() == "4", "the slider sets the rank and lights the window's button: " .. Chosen())
    window.ranks[2]._scripts.OnClick(window.ranks[2], "LeftButton")
    Check(slider.text._text == "1", "a click in the window moves the slider: " .. tostring(slider.text._text))
end
local rows = module.Rows(saved)
window:Hide()
Check(rows[1][3]() == "Open", "the page's row says Open")
rows[1][4]()
Check(window._shown, "the page's Open opens the window")
SlashCmdList.TIBO("rested 0")

-- Its grip, dragged: the lines follow the width, the rest scrolled -------------------

local Kit = TiboKit
local function Size(width, height) return window:GetWidth() == width and window:GetHeight() == height end
local function Drag(width, height)
    local grip = window.grip
    window.GetLeft, window.GetTop = function() return 100 end, function() return 740 end
    grip._scripts.OnMouseDown(grip, "LeftButton")
    window:SetSize(width, height)
    window._scripts.OnSizeChanged(window, width, height)
    grip._scripts.OnUpdate(grip, 0.016)
    grip._scripts.OnMouseUp(grip, "LeftButton")
    window.GetLeft, window.GetTop = nil, nil
end
local tall = Kit.HEADER + 34 + 32 + #WindowLines() * 18
-- (what the mock leaves out: OnShow, where the kit tells the window its
-- size, and the height of a list sized by its points)
window._scripts.OnShow(window)
window.list.GetHeight = function() return window:GetHeight() - (Kit.HEADER + 16 + 32) - 16 end
Check(Size(1020, tall), "as tall as its lines")
Drag(700, tall + 90)
Check(window.lines[1]._w == 700 - 52 and window.list.content._w == 700 - 52
    and window.rankLabel._w == 700 - 60 - window.rankWidth, "dragged: its lines follow the width")
SlashCmdList.TIBO("rested")
Check(Size(700, tall + 90), "shown again: the size the player gave, not its lines'")
local bar
for _, frame in ipairs(made) do
    if frame._kind == "Slider" and frame._points[1] and frame._points[1].rel == window.list then
        bar = frame
    end
end
Drag(1020, Kit.HEADER + 34 + 32 + 2 * 18)
Check(bar._shown and math.abs(bar._high - (#WindowLines() * 18 - (2 * 18 + 2))) < 0.01,
    "dragged to two lines tall: the rest scrolled")
window.grip._scripts.OnDoubleClick(window.grip, "LeftButton")
Check(Size(1020, tall) and not bar._shown, "a double click: as tall as its lines again, no scroll bar")

-- Turned off and on ------------------------------------------------------------------

local reading = Serialize(saved.characters)
ns.SetEnabled(module, false)
Check(not window._shown and saved.enabled == false, "off: the window hidden")
player.xp = 4100
Send("PLAYER_XP_UPDATE")
Send("PLAYER_LOGOUT")
Check(Serialize(saved.characters) == reading, "off: nothing recorded, the readings kept")
Check(rows[1][3]() == "Off", "off: the page's row says so")
TiboQoLFrame:Hide()
TiboQoLDB.selected = nil
SlashCmdList.TIBO("rested")
Check(not window._shown and TiboQoLFrame._shown and TiboQoLDB.selected == "rested", "off: /tibo rested opens its page")
ns.SetEnabled(module, true)
Check(alliance.Foxtrot.rested.xp == 4100, "on again while playing: a reading at once")
player.xp = 4000
Send("PLAYER_XP_UPDATE")

-- Well Rested read from each character's Legacy tree -----------------------------

local function PlainLines(label, expected)
    SlashCmdList.TIBO("rested")
    local mine = WindowLines()
    Check(#mine == #expected, label .. ": " .. #mine .. " lines, " .. #expected .. " expected")
    for index = 1, math.max(#mine, #expected) do
        local line = mine[index] and Plain(mine[index])
        Check(line == expected[index], label .. ", line " .. index .. ": " .. tostring(line))
    end
end

-- Hotel, on the other faction, logs in with rank 4: stored, and used for her
-- cap (10000 * 1.5 * 1.16). Hordie, not read, uses the rank set by hand, 2
-- (9000 * 1.5 * 1.08), and the line saying so shows.
local foxtrot = player
SlashCmdList.TIBO("rested 2")
C_Traits = TRAITS
legacy = { activeRank = 4, maxRanks = 5 }
faction = "Horde"
Login({ name = "Hotel", class = "MAGE", level = 30, bar = 10000, xp = 0, resting = true })
Check(horde.Hotel and horde.Hotel.wellRested == 4, "the rank read at login is stored on the character")
Check(horde.Hordie.wellRested == nil, "only on the character played")
PlainLines("Hotel read, Hordie by hand", {
    "Well Rested rank 2 for characters not read yet",
    "Hordie: level 25 [||||||||||] 15% (0.3 levels, 2252 / 14580) full in 8.5 days logged out resting",
    "Hotel: level 30 [||||||||||] 0% (0.0 levels, 0 / 17400) Well Rested 4 full in 10.0 days resting",
})

-- What doesn't answer, or isn't Well Rested, keeps the last reading.
legacy = nil
Send("TRAIT_CONFIG_UPDATED")
Check(horde.Hotel.wellRested == 4, "no config yet keeps the last rank")
legacy = { activeRank = 1, maxRanks = 3 }
Send("TRAIT_NODE_CHANGED")
Check(horde.Hotel.wellRested == 4, "a node without 5 ranks is ignored")
legacy = { activeRank = 2, maxRanks = 5 }
issecretvalue = function() return true end
Send("TRAIT_NODE_CHANGED")
Check(horde.Hotel.wellRested == 4, "a secret value is ignored")
issecretvalue = nil

-- India, alone on a third faction and read: no line about the rank set by
-- hand, which no character uses.
faction = "Neutral"
legacy = { activeRank = 3, maxRanks = 5 }
Login({ name = "India", class = "MAGE", level = 10, bar = 2000, xp = 0, resting = true })
PlainLines("India read, rank set by hand unused", {
    "India: level 10 [||||||||||] 0% (0.0 levels, 0 / 3360) Well Rested 3 full in 10.0 days resting",
})
faction = "Horde"
legacy = { activeRank = 4, maxRanks = 5 }
Login({ name = "Hotel", class = "MAGE", level = 30, bar = 10000, xp = 0, resting = true })

-- Rank 0 is a reading: no bonus, not the rank set by hand.
legacy = { activeRank = 0, maxRanks = 5 }
Send("TRAIT_NODE_CHANGED")
Check(horde.Hotel.wellRested == 0, "a trait event reads the rank again, 0 too")
PlainLines("Hotel read at 0", {
    "Well Rested rank 2 for characters not read yet",
    "Hordie: level 25 [||||||||||] 15% (0.3 levels, 2252 / 14580) full in 8.5 days logged out resting",
    "Hotel: level 30 [||||||||||] 0% (0.0 levels, 0 / 15000) full in 10.0 days resting",
})

-- No rank set by hand: no line about it; Hordie without a bonus.
legacy = { activeRank = 4, maxRanks = 5 }
Send("TRAIT_CONFIG_UPDATED")
Check(horde.Hotel.wellRested == 4, "TRAIT_CONFIG_UPDATED reads the rank again")
SlashCmdList.TIBO("rested 0")
PlainLines("Hotel read, none by hand", {
    "Hordie: level 25 [||||||||||] 15% (0.2 levels, 2085 / 13500) full in 8.5 days logged out resting",
    "Hotel: level 30 [||||||||||] 0% (0.0 levels, 0 / 17400) Well Rested 4 full in 10.0 days resting",
})
C_Traits, legacy, faction, player = nil, nil, "Alliance", foxtrot

-- In Spanish: the addons loaded again, on an esES client --------------------------

GetLocale = function() return "esES" end
Login(player)
SlashCmdList.TIBO("rested")
Check(TiboQoLRestedFrame.title._text == "XP de descanso", "Spanish: the window's title")
Check(TiboQoLRestedFrame.rankLabel._text == "Rango de Well Rested (Legacy) de los personajes aún no leídos"
    and TiboQoLRestedFrame.ranks[1].tipText:find("^El rango"), "Spanish: the rank's label and tip")
local SPANISH = {
    "Alta: nivel 20 [||||||||||] 31% (0.5 niveles, 3455 / 11100) llena en 6.9 días desconectado descansando",
    "Bravo: nivel máximo, sin XP de descanso",
    "Charlie: nivel 24 [||||||||||] 18% (0.3 niveles, 2369 / 13200) llena en 32.8 días desconectado fuera de una"
        .. " posada (8.2 en una posada)",
    "Delta: aún sin datos: conéctate con él una vez",
    "Echo: nivel 40 [||||||||||] 100% (1.5 niveles, 60000 / 60000) llena",
    "Foxtrot: nivel 33 [||||||||||] 12% (0.2 niveles, 4000 / 32550) llena en 35.1 días sin descansar (8.8 en una"
        .. " posada)",
}
local spanish = WindowLines()
Check(#spanish == #SPANISH, "Spanish: " .. #spanish .. " lines, " .. #SPANISH .. " expected")
for index = 1, math.max(#spanish, #SPANISH) do
    local line = spanish[index] and Plain(spanish[index])
    Check(line == SPANISH[index], "Spanish, line " .. index .. ": " .. tostring(line))
end

io.write("compared " .. compared .. " lines with TiboCraftProfit's old ones\n")
io.write(failures == 0 and "all rested checks passed\n" or (failures .. " check(s) failed\n"))
os.exit(failures == 0 and 0 or 1)
