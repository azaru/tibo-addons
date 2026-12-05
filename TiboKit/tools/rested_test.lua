-- Offline test of TiboKit's rested XP (Rested.lua) and /tibo (Commands.lua),
-- not part of the addon. Loads the kit against TiboRoleBind's game mock (the top
-- of keybindings/tools/preview.lua, up to where it loads the addons), and
-- Profit's Known.lua beside it when the repository has it, then fakes two
-- characters logging in after one another and a ProfitDB from before the
-- kit, and checks that /tibo rested shows the lines Profit's own
-- ns.RestedLines makes from the same data.
-- Usage (from the TiboKit folder, needs LuaJIT or Lua 5.1):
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
local preview = assert(Read("../keybindings/tools/preview.lua"), "run from the TiboKit folder")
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

-- Every frame made, to fire events at them; a slider gets GetValue, which
-- Kit.Scroll reads.
local made = {}
local MockCreateFrame = CreateFrame
function CreateFrame(kind, name, parent, template)
    local frame = MockCreateFrame(kind, name, parent, template)
    made[#made + 1] = frame
    if kind == "Slider" then
        local SetValue = frame.SetValue
        function frame:SetValue(value)
            self._value = value
            SetValue(self, value)
        end
        function frame:GetValue() return self._value or 0 end
    end
    return frame
end
local function EventFrames(from)
    local list = {}
    for index = from, #made do
        if made[index]._scripts.OnEvent then
            list[#list + 1] = made[index]
        end
    end
    return list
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

local function Fire(frames, event, arg1)
    for _, frame in ipairs(frames) do
        frame._scripts.OnEvent(frame, event, arg1)
    end
end

-- Profit's data from before the kit: Alta (an old reading), Charlie away
-- from an inn, Echo resting long enough to be full, Delta never read, Bravo
-- at the top level, and Hordie on the other faction.
ProfitDB = { wellRested = 2, characters = {
    ["Forever-Alliance"] = {
        Alta = { class = "MAGE", skills = {}, known = {}, rested = { xp = 100, bar = 5000, level = 18, resting = true,
            at = NOW - 5 * DAY } },
        Bravo = { class = "WARRIOR", rested = { max = true } },
        Charlie = { class = "ROGUE", items = { [2589] = { 3, 0 } }, rested = { xp = 1200, bar = 8800, level = 24,
            resting = false, at = NOW - 3 * DAY } },
        Delta = { class = "PRIEST", skills = { Tailoring = 75 } },
        Echo = { class = "MAGE", rested = { xp = 30000, bar = 40000, level = 40, resting = true, at = NOW - 20 * DAY } },
    },
    ["Forever-Horde"] = {
        Hordie = { class = "SHAMAN", rested = { xp = 0, bar = 9000, level = 25, resting = true, at = NOW - DAY } },
    },
} }

-- The kit, as the game loads it -------------------------------------------------

for line in io.lines("TiboKit.toc") do
    if line:match("%.lua$") then
        assert(loadfile(line))("TiboKit", {})
    end
end
local kitFrames = EventFrames(1)
Check(#kitFrames >= 1, "the kit has an event frame")
Check(SlashCmdList.TIBO ~= nil and SLASH_TIBO1 == "/tibo", "/tibo is registered")
Check(#TiboKit.RestedLines() == 0, "no lines before login")

-- First login, Alta: the import, then her reading.
player = { name = "Alta", class = "MAGE", level = 20, bar = 7400, xp = 2600, resting = true }
local before = Serialize(ProfitDB)
Fire(kitFrames, "PLAYER_LOGIN")
Check(Serialize(ProfitDB) == before, "the import leaves ProfitDB as it was")
local kitDB = TiboKitDB
Check(kitDB.importedProfit == true, "the import is marked done")
Check(kitDB.wellRested == 2, "the Well Rested rank is imported")
local alliance, horde = kitDB.characters["Forever-Alliance"], kitDB.characters["Forever-Horde"]
Check(alliance.Charlie and alliance.Charlie.rested.xp == 1200, "Charlie is imported")
Check(alliance.Charlie and alliance.Charlie.rested ~= ProfitDB.characters["Forever-Alliance"].Charlie.rested,
    "copied, not shared")
Check(alliance.Charlie and alliance.Charlie.items == nil, "only class and rested are imported")
Check(alliance.Delta and alliance.Delta.rested == nil and alliance.Delta.class == "PRIEST", "Delta is imported, unread")
Check(horde and horde.Hordie and horde.Hordie.rested.bar == 9000, "the other faction's character is imported")
Check(alliance.Alta.rested.xp == 2600 and alliance.Alta.rested.at == NOW and alliance.Alta.rested.level == 20,
    "Alta's own reading replaces Profit's old one")

-- Her XP moves while she plays: each recording event takes a new reading.
for _, event in ipairs({ "PLAYER_ENTERING_WORLD", "PLAYER_UPDATE_RESTING", "PLAYER_XP_UPDATE", "PLAYER_LEVEL_UP",
    "UPDATE_EXHAUSTION" }) do
    NOW = NOW + 60
    player.xp = player.xp + 50
    Fire(kitFrames, event)
    Check(alliance.Alta.rested.xp == player.xp and alliance.Alta.rested.at == NOW, event .. " records a reading")
end
NOW = NOW + HOUR
player.xp = 2900
Fire(kitFrames, "UPDATE_EXHAUSTION")

-- Profit beside it, when this repository has it -------------------------------

local profit = {}
local known = Read("../profit/Known.lua")
if known then
    profit.ns = { Recipes = {}, ProfessionNames = {}, Refresh = function() end }
    local from = #made + 1
    assert(loadstring(known, "=Known.lua"))("Profit", profit.ns)
    profit.frames = EventFrames(from)
    if profit.ns.RestedLines and profit.ns.SetWellRested then
        Fire(profit.frames, "ADDON_LOADED", "Profit")
        Fire(profit.frames, "PLAYER_LOGIN")
    else
        profit = {} -- Profit no longer has the feature: nothing to compare with
    end
end

-- What the window shows, and what Profit prints for the same data.
local function WindowLines()
    local lines = {}
    for _, line in ipairs(TiboKitRestedFrame.lines) do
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
    Check(TiboKitRestedFrame._shown, label .. ": the window is shown")
    io.write("-- ", label, "\n")
    for _, line in ipairs(mine) do
        io.write("  ", Plain(line), "\n")
    end
    if not profit.ns then
        return
    end
    local theirs = profit.ns.RestedLines()
    Check(#mine == #theirs, label .. ": " .. #mine .. " lines, Profit " .. #theirs)
    for index = 1, math.max(#mine, #theirs) do
        -- The only text that differs: the command that sets the rank.
        local want = theirs[index] and theirs[index]:gsub("/prof rested <0%-5>", "/tibo rested <0-5>")
        Check(mine[index] == want, label .. ", line " .. index .. ":\n  kit:    " .. tostring(mine[index]) ..
            "\n  Profit: " .. tostring(want))
        compared = compared + 1
    end
end

Compare("Alta playing, resting, Well Rested 2")
for _, line in ipairs(WindowLines()) do
    Check(not line:find("Hordie", 1, true), "the other faction's character isn't listed")
end

-- Alta logs out (the XP bar is gone by then: her last reading stays) ----------

player.bar = 0
Fire(kitFrames, "PLAYER_LOGOUT")
if profit.frames then
    Fire(profit.frames, "PLAYER_LOGOUT")
end
Check(alliance.Alta.rested.xp == 2900 and alliance.Alta.rested.bar == 7400, "logout keeps the last reading")

-- Ten hours later, Foxtrot: away from an inn --------------------------------------

NOW = NOW + 10 * HOUR
player = { name = "Foxtrot", class = "WARRIOR", level = 33, bar = 21700, xp = 4000, resting = false }
Fire(kitFrames, "PLAYER_LOGIN")
if profit.frames then
    Fire(profit.frames, "PLAYER_LOGIN")
end
Check(alliance.Foxtrot.rested.xp == 4000 and alliance.Foxtrot.class == "WARRIOR", "Foxtrot's reading")
Compare("Foxtrot playing, not resting, Well Rested 2")

-- The rank, from /tibo rested <0-5> and Profit's own setter.
NOW = NOW + 2 * HOUR
SlashCmdList.TIBO("rested 0")
Check(kitDB.wellRested == nil, "/tibo rested 0 clears the rank")
if profit.ns then
    profit.ns.SetWellRested(0)
end
Compare("Foxtrot, two hours on, no Well Rested")
SlashCmdList.TIBO("rested 5")
Check(kitDB.wellRested == 5, "/tibo rested 5 sets the rank")
if profit.ns then
    profit.ns.SetWellRested(5)
end
Compare("Foxtrot, Well Rested 5")
local count = #printed
SlashCmdList.TIBO("rested 7")
Check(kitDB.wellRested == 5 and printed[count + 1]
    and printed[count + 1]:find("/tibo rested <0-5>", 1, true) ~= nil, "a rank out of range is refused")

-- A later login doesn't import again: the rank set to 0 stays 0.
SlashCmdList.TIBO("rested 0")
if profit.ns then
    profit.ns.SetWellRested(0)
end
Fire(kitFrames, "PLAYER_LOGIN")
Check(kitDB.wellRested == nil, "no second import")
Compare("Foxtrot after a second login")

-- /tibo alone, and an unknown command, list the commands.
count = #printed
SlashCmdList.TIBO("")
Check(printed[count + 2] and printed[count + 2]:find("/tibo rested [0-5]", 1, true) ~= nil, "/tibo lists rested")
count = #printed
SlashCmdList.TIBO("nope")
Check(printed[count + 1] == "TiboKit: no command \"nope\"", "an unknown command is named")

io.write(profit.ns and ("compared " .. compared .. " lines with Profit's ns.RestedLines\n")
    or "Profit's Known.lua or its ns.RestedLines not found: nothing compared with it\n")
io.write(failures == 0 and "all rested checks passed\n" or (failures .. " check(s) failed\n"))
os.exit(failures == 0 and 0 or 1)
