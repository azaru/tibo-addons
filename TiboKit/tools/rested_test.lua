-- Offline test of TiboKit's rested XP (Rested.lua) and /tibo (Commands.lua),
-- not part of the addon. Loads the kit against TiboRoleBind's game mock (the top
-- of TiboRoleBind/tools/preview.lua, up to where it loads the addons), then
-- fakes two characters logging in after one another and a TiboCraftProfitDB from
-- before the kit, and checks that /tibo rested shows the lines
-- TiboCraftProfit's rested command made from the same data (its
-- ns.RestedLines, compared live until rested XP left TiboCraftProfit; its
-- lines are kept below as they were). Then a character on the other faction
-- whose Well Rested rank is read from a faked Legacy tree (C_Traits), beside
-- one using the rank set by hand. The window's buttons 0 to 5 set that rank
-- too and redraw the lines. Last, the kit loaded again on an esES
-- client: /tibo and the rested window in Spanish (Locale.lua).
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
local preview = assert(Read("../TiboRoleBind/tools/preview.lua"), "run from the TiboKit folder")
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

-- Every frame made, to fire events at them.
local made = {}
local MockCreateFrame = CreateFrame
function CreateFrame(kind, name, parent, template)
    local frame = MockCreateFrame(kind, name, parent, template)
    made[#made + 1] = frame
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

local function Fire(frames, event, arg1)
    for _, frame in ipairs(frames) do
        frame._scripts.OnEvent(frame, event, arg1)
    end
end

-- TiboCraftProfit's data from before the kit: Alta (an old reading), Charlie away
-- from an inn, Echo resting long enough to be full, Delta never read, Bravo
-- at the top level, and Hordie on the other faction.
TiboCraftProfitDB = { wellRested = 2, characters = {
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

local kitNs = {} -- (the game gives every file of an addon the same private table)
for line in io.lines("TiboKit.toc") do
    if line:match("%.lua$") then
        assert(loadfile(line))("TiboKit", kitNs)
    end
end
local kitFrames = EventFrames(1)
Check(#kitFrames >= 1, "the kit has an event frame")
Check(SlashCmdList.TIBO ~= nil and SLASH_TIBO1 == "/tibo", "/tibo is registered")
Check(#TiboKit.RestedLines() == 0, "no lines before login")

-- First login, Alta: the import, then her reading.
player = { name = "Alta", class = "MAGE", level = 20, bar = 7400, xp = 2600, resting = true }
local before = Serialize(TiboCraftProfitDB)
Fire(kitFrames, "PLAYER_LOGIN")
Check(Serialize(TiboCraftProfitDB) == before, "the import leaves TiboCraftProfitDB as it was")
local kitDB = TiboKitDB
Check(kitDB.importedTiboCraftProfit == true, "the import is marked done")
Check(kitDB.wellRested == 2, "the Well Rested rank is imported")
local alliance, horde = kitDB.characters["Forever-Alliance"], kitDB.characters["Forever-Horde"]
Check(alliance.Charlie and alliance.Charlie.rested.xp == 1200, "Charlie is imported")
Check(alliance.Charlie and alliance.Charlie.rested ~= TiboCraftProfitDB.characters["Forever-Alliance"].Charlie.rested,
    "copied, not shared")
Check(alliance.Charlie and alliance.Charlie.items == nil, "only class and rested are imported")
Check(alliance.Delta and alliance.Delta.rested == nil and alliance.Delta.class == "PRIEST", "Delta is imported, unread")
Check(horde and horde.Hordie and horde.Hordie.rested.bar == 9000, "the other faction's character is imported")
Check(alliance.Alta.rested.xp == 2600 and alliance.Alta.rested.at == NOW and alliance.Alta.rested.level == 20,
    "Alta's own reading replaces TiboCraftProfit's old one")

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
    local theirs = assert(EXPECTED[label], label)
    Check(#mine == #theirs, label .. ": " .. #mine .. " lines, TiboCraftProfit " .. #theirs)
    for index = 1, math.max(#mine, #theirs) do
        Check(mine[index] == theirs[index], label .. ", line " .. index .. ":\n  kit:    " .. tostring(mine[index]) ..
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
Fire(kitFrames, "PLAYER_LOGOUT")
Check(alliance.Alta.rested.xp == 2900 and alliance.Alta.rested.bar == 7400, "logout keeps the last reading")

-- Ten hours later, Foxtrot: away from an inn --------------------------------------

NOW = NOW + 10 * HOUR
player = { name = "Foxtrot", class = "WARRIOR", level = 33, bar = 21700, xp = 4000, resting = false }
Fire(kitFrames, "PLAYER_LOGIN")
Check(alliance.Foxtrot.rested.xp == 4000 and alliance.Foxtrot.class == "WARRIOR", "Foxtrot's reading")
Compare("Foxtrot playing, not resting, Well Rested 2")

-- The rank, from /tibo rested <0-5>.
NOW = NOW + 2 * HOUR
SlashCmdList.TIBO("rested 0")
Check(kitDB.wellRested == nil, "/tibo rested 0 clears the rank")
Compare("Foxtrot, two hours on, no Well Rested")
SlashCmdList.TIBO("rested 5")
Check(kitDB.wellRested == 5, "/tibo rested 5 sets the rank")
Compare("Foxtrot, Well Rested 5")
local count = #printed
SlashCmdList.TIBO("rested 7")
Check(kitDB.wellRested == 5 and printed[count + 1]
    and printed[count + 1]:find("/tibo rested <0-5>", 1, true) ~= nil, "a rank out of range is refused")

-- The rank, from the window's buttons 0 to 5: each shows the saved rank, and
-- a click saves it and redraws the lines (read without /tibo rested, which
-- would redraw them itself).
local window = TiboKitRestedFrame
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
Check(kitDB.wellRested == 2, "a click on 2 saves the rank")
Check(Chosen() == "2", "a click on 2 lights it alone: " .. Chosen())
local clicked = WindowLines()
Check(clicked[1] and Plain(clicked[1]) == "Well Rested rank 2 for characters not read yet", "a click redraws the lines")
Check(clicked[2] and Plain(clicked[2]):find("/ 11988)", 1, true) ~= nil,
    "the unread characters' cap follows the rank clicked: " .. tostring(clicked[2] and Plain(clicked[2])))
window.ranks[1]._scripts.OnClick(window.ranks[1], "LeftButton")
Check(kitDB.wellRested == nil, "a click on 0 clears the rank")
Check(Chosen() == "0", "a click on 0 lights it alone: " .. Chosen())
clicked = WindowLines()
Check(#clicked == 6 and clicked[1]:find("Alta", 1, true) ~= nil, "with no rank, no line about it")
SlashCmdList.TIBO("rested 3")
Check(kitDB.wellRested == 3 and Chosen() == "3", "/tibo rested 3 lights the button 3: " .. Chosen())

-- A later login doesn't import again: the rank set to 0 stays 0.
SlashCmdList.TIBO("rested 0")
Fire(kitFrames, "PLAYER_LOGIN")
Check(kitDB.wellRested == nil, "no second import")
Compare("Foxtrot after a second login")

-- /tibo alone, and an unknown command, list the commands.
count = #printed
SlashCmdList.TIBO("")
local listed = false
for index = count + 1, #printed do
    listed = listed or printed[index]:find("/tibo rested [0-5]", 1, true) ~= nil
end
Check(listed, "/tibo lists rested")
count = #printed
SlashCmdList.TIBO("nope")
Check(printed[count + 1] == "TiboKit: no command \"nope\"", "an unknown command is named")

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
player = { name = "Hotel", class = "MAGE", level = 30, bar = 10000, xp = 0, resting = true }
Fire(kitFrames, "PLAYER_LOGIN")
Check(horde.Hotel and horde.Hotel.wellRested == 4, "the rank read at login is stored on the character")
Check(horde.Hordie.wellRested == nil, "only on the character played")
PlainLines("Hotel read, Hordie by hand", {
    "Well Rested rank 2 for characters not read yet",
    "Hordie: level 25 [||||||||||] 15% (0.3 levels, 2252 / 14580) full in 8.5 days logged out resting",
    "Hotel: level 30 [||||||||||] 0% (0.0 levels, 0 / 17400) Well Rested 4 full in 10.0 days resting",
})

-- What doesn't answer, or isn't Well Rested, keeps the last reading.
legacy = nil
Fire(kitFrames, "TRAIT_CONFIG_UPDATED")
Check(horde.Hotel.wellRested == 4, "no config yet keeps the last rank")
legacy = { activeRank = 1, maxRanks = 3 }
Fire(kitFrames, "TRAIT_NODE_CHANGED")
Check(horde.Hotel.wellRested == 4, "a node without 5 ranks is ignored")
legacy = { activeRank = 2, maxRanks = 5 }
issecretvalue = function() return true end
Fire(kitFrames, "TRAIT_NODE_CHANGED")
Check(horde.Hotel.wellRested == 4, "a secret value is ignored")
issecretvalue = nil

-- India, alone on a third faction and read: no line about the rank set by
-- hand, which no character uses.
faction = "Neutral"
legacy = { activeRank = 3, maxRanks = 5 }
player = { name = "India", class = "MAGE", level = 10, bar = 2000, xp = 0, resting = true }
Fire(kitFrames, "PLAYER_LOGIN")
PlainLines("India read, rank set by hand unused", {
    "India: level 10 [||||||||||] 0% (0.0 levels, 0 / 3360) Well Rested 3 full in 10.0 days resting",
})
faction = "Horde"
player = { name = "Hotel", class = "MAGE", level = 30, bar = 10000, xp = 0, resting = true }
legacy = { activeRank = 4, maxRanks = 5 }
Fire(kitFrames, "PLAYER_LOGIN")

-- Rank 0 is a reading: no bonus, not the rank set by hand.
legacy = { activeRank = 0, maxRanks = 5 }
Fire(kitFrames, "TRAIT_NODE_CHANGED")
Check(horde.Hotel.wellRested == 0, "a trait event reads the rank again, 0 too")
PlainLines("Hotel read at 0", {
    "Well Rested rank 2 for characters not read yet",
    "Hordie: level 25 [||||||||||] 15% (0.3 levels, 2252 / 14580) full in 8.5 days logged out resting",
    "Hotel: level 30 [||||||||||] 0% (0.0 levels, 0 / 15000) full in 10.0 days resting",
})

-- No rank set by hand: no line about it; Hordie without a bonus.
legacy = { activeRank = 4, maxRanks = 5 }
Fire(kitFrames, "TRAIT_CONFIG_UPDATED")
Check(horde.Hotel.wellRested == 4, "TRAIT_CONFIG_UPDATED reads the rank again")
SlashCmdList.TIBO("rested 0")
PlainLines("Hotel read, none by hand", {
    "Hordie: level 25 [||||||||||] 15% (0.2 levels, 2085 / 13500) full in 8.5 days logged out resting",
    "Hotel: level 30 [||||||||||] 0% (0.0 levels, 0 / 17400) Well Rested 4 full in 10.0 days resting",
})
C_Traits, legacy, faction, player = nil, nil, "Alliance", foxtrot

-- The kit's own texts in Spanish: the kit loaded again, on an esES client ---------

GetLocale = function() return "esES" end
local spanishFrames, spanishNs = #made + 1, {}
for line in io.lines("TiboKit.toc") do
    if line:match("%.lua$") then
        assert(loadfile(line))("TiboKit", spanishNs)
    end
end
Fire(EventFrames(spanishFrames), "PLAYER_LOGIN")
count = #printed
SlashCmdList.TIBO("nope")
Check(printed[count + 1] == "TiboKit: no hay ningún comando \"nope\"", "Spanish: an unknown command is named")
Check(printed[count + 2] == "|cffffd100TiboKit|r, comandos:", "Spanish: the list of commands")
count = #printed
SlashCmdList.TIBO("scale")
Check(printed[count + 1] == "TiboKit: las ventanas Tibo se dibujan al 100%", "Spanish: /tibo scale")
SlashCmdList.TIBO("rested")
Check(TiboKitRestedFrame.title._text == "XP de descanso", "Spanish: the window's title")
Check(TiboKitRestedFrame.rankLabel._text == "Rango de Well Rested (Legacy) de los personajes aún no leídos"
    and TiboKitRestedFrame.ranks[1].tipText:find("^El rango"), "Spanish: the rank's label and tip")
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

io.write("compared " .. compared .. " lines with TiboCraftProfit's ns.RestedLines (as it was)\n")
io.write(failures == 0 and "all rested checks passed\n" or (failures .. " check(s) failed\n"))
os.exit(failures == 0 and 0 or 1)
