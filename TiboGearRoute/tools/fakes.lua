-- Development tool, not part of the addon: a small, fixed world for the
-- offline tools (golden.lua, ui_smoke.lua). It sets the game API the addon's
-- logic reads (items, the player, quests, containers, a clock) and the other
-- addons' globals (QuestieDB, Dungeon Journal, SkillUp Forever, Auctionator,
-- Forever Leveling BiS), filled with a few made-up items, quests, vendors,
-- dungeons, recipes, prices and scores. Every answer is a pure function of the
-- tables below, so the route comes out the same on every run.
-- Loaded with dofile; returns the helpers (the clock, item loading, timers).
-- License: GPL-3.0-or-later.

local Fake = { errors = {}, callers = {} }

---------------------------------------------------------------- the clock

-- Virtual time: GetTime moves only when a tool pumps the frames; the profiler
-- moves one millisecond a call, so the addon's 12 ms frame budget yields on a
-- fixed rhythm.
local now, profiler = 1000, 0
GetTime = function() return now end
debugprofilestop = function() profiler = profiler + 1 return profiler end
time = function() return 1700000000 + math.floor(now) end
date = function(format) return os.date(format, 1700000000) end
GetBuildInfo = function() return "1.16.1", "60001", "Dec 1 2026", 16001 end
GetMaxPlayerLevel = function() return 60 end
-- (English, unless the game mock loaded first has set a language: ui_smoke.lua's)
GetLocale = GetLocale or function() return "enUS" end

local timers = {}
C_Timer = { After = function(seconds, fn) timers[#timers + 1] = { at = now + seconds, fn = fn } end }

-- Errors the addon hands to the game's handler (W.Safe, the job's Step).
geterrorhandler = function()
    return function(err) Fake.errors[#Fake.errors + 1] = tostring(err) end
end

---------------------------------------------------------------- items

-- id = { name, quality, reqLevel, equipLoc, classID, subclassID, bind }
-- (bind: 0 none, 1 on pickup, 2 on equip; armor subclass 1 cloth .. 4 plate)
local ITEMS = {
    -- worn
    [2001] = { "Worn Cap", 1, 10, "INVTYPE_HEAD", 4, 3, 2 },
    [2002] = { "Worn Leggings", 1, 10, "INVTYPE_LEGS", 4, 3, 2 },
    [2003] = { "Worn Axe", 2, 12, "INVTYPE_2HWEAPON", 2, 1, 2 },
    [2004] = { "Worn Ring", 2, 12, "INVTYPE_FINGER", 4, 0, 2 },
    -- quest rewards (QuestieDB)
    [1001] = { "Ridge Helm", 2, 22, "INVTYPE_HEAD", 4, 3, 1 },
    [1002] = { "Horde Helm", 2, 21, "INVTYPE_HEAD", 4, 3, 1 },
    [1003] = { "Ogre Legguards", 2, 44, "INVTYPE_LEGS", 4, 4, 1 },
    [1004] = { "Pauldrons of Rep", 3, 25, "INVTYPE_SHOULDER", 4, 3, 1 },
    [1005] = { "Skill Gauntlets", 2, 20, "INVTYPE_HAND", 4, 3, 1 },
    [1006] = { "Repeat Ring", 2, 15, "INVTYPE_FINGER", 4, 0, 1 },
    [1007] = { "Raid Trinket", 4, 40, "INVTYPE_TRINKET", 4, 0, 1 },
    [1008] = { "Done Boots", 2, 18, "INVTYPE_FEET", 4, 3, 1 },
    [1009] = { "Slow Bracers", 2, 24, "INVTYPE_WRIST", 4, 3, 1 },
    -- dungeons (Dungeon Journal)
    [1101] = { "Rhahk'Zor Hammer", 3, 16, "INVTYPE_2HWEAPON", 2, 5, 1 },
    [1102] = { "Cobrahn Shield", 3, 18, "INVTYPE_SHIELD", 4, 6, 1 },
    [1103] = { "Trash Cloak", 2, 17, "INVTYPE_CLOAK", 4, 1, 2 },
    [1104] = { "Bandana Chest", 2, 18, "INVTYPE_CHEST", 4, 3, 1 },
    [1105] = { "Depths Helm", 4, 52, "INVTYPE_HEAD", 4, 4, 1 },
    [1106] = { "Plate Bracers", 2, 10, "INVTYPE_WRIST", 4, 4, 1 },
    [1107] = { "Cobrahn Blade", 3, 19, "INVTYPE_WEAPON", 2, 7, 1 },
    -- crafted (SkillUp Forever)
    [1201] = { "Copper Chain Belt", 2, 12, "INVTYPE_WAIST", 4, 3, 2 },
    [1202] = { "Linen Robe", 1, 10, "INVTYPE_ROBE", 4, 1, 2 },
    [1203] = { "Runed Copper Bracers", 2, 18, "INVTYPE_WRIST", 4, 3, 2 },
    [1204] = { "Bronze Greaves", 2, 26, "INVTYPE_FEET", 4, 3, 2 },
    [1205] = { "Skulker's Shoes", 2, 20, "INVTYPE_FEET", 4, 2, 1 },
    [1206] = { "Bound Copper Bracers", 2, 18, "INVTYPE_WRIST", 4, 3, 1 },
    [1207] = { "Late Bronze Belt", 2, 20, "INVTYPE_WAIST", 4, 3, 2 },
    [1208] = { "Bound Leather Belt", 2, 16, "INVTYPE_WAIST", 4, 2, 1 },
    -- vendors (QuestieDB)
    [1301] = { "Footman Boots", 1, 15, "INVTYPE_FEET", 4, 3, 0 },
    [1302] = { "Fine Gloves", 2, 19, "INVTYPE_HAND", 4, 3, 2 },
    [1303] = { "Quartermaster Cloak", 3, 20, "INVTYPE_CLOAK", 4, 1, 1 },
    [1304] = { "Sergeant's Cape", 3, 20, "INVTYPE_CLOAK", 4, 1, 1 },
    [1305] = { "Supply Ring", 3, 20, "INVTYPE_FINGER", 4, 0, 1 },
    [1306] = { "Late Belt", 2, 21, "INVTYPE_WAIST", 4, 3, 0 },
    -- the auction house alone (Auctionator)
    [1401] = { "Auction Sword", 2, 20, "INVTYPE_WEAPON", 2, 7, 2 },
    [1402] = { "Auction Leggings", 2, 21, "INVTYPE_LEGS", 4, 3, 2 },
    [1404] = { "Old Auction Cap", 2, 20, "INVTYPE_HEAD", 4, 3, 2 },
    -- bags and bank
    [1502] = { "Bag Bracers", 2, 19, "INVTYPE_WRIST", 4, 3, 2 },
    [1503] = { "Bank Gauntlets", 2, 20, "INVTYPE_HAND", 4, 3, 2 },
    -- never loads
    [1601] = { "Ghost Bracers", 2, 20, "INVTYPE_WRIST", 4, 3, 1 },
    -- not gear
    [9001] = { "Linen Cloth", 1, 0, "", 7, 5, 0 },
}
Fake.ITEMS = ITEMS

-- Random suffixes: bonus ID -> Auctionator's index and the name's ending.
local SUFFIXES = { [12722] = { 7, "of the Bear" }, [12691] = { 4, "of the Owl" }, [12723] = { 8, "of the Gorilla" } }

-- Items the game hasn't loaded: GetItemInfo answers nothing until it has
-- (RequestLoadItemDataByID loads them a second later). `never`: never loads.
local unloaded = { [1306] = true, [1207] = true }
local never = { [1601] = true }
local loads = {} -- { at, id }
Fake.loaded = function(id) return not unloaded[id] and not never[id] end

-- An item ID, link or item string as its ID and its first bonus ID.
local function Parse(item)
    if type(item) == "number" then return item end
    local s = tostring(item):match("item:([%-%d:]*)")
    if not s then return nil end
    local fields = {}
    for f in (s .. ":"):gmatch("([^:]*):") do fields[#fields + 1] = tonumber(f) or false end
    return fields[1] or nil, (fields[13] or 0) > 0 and fields[14] or nil
end
Fake.Parse = Parse

local function ItemString(id, bonus)
    return bonus and ("item:%d::::::::::::1:%d"):format(id, bonus) or ("item:%d"):format(id)
end

local function Name(id, bonus)
    local i = ITEMS[id]
    return i[1] .. (bonus and SUFFIXES[bonus] and (" " .. SUFFIXES[bonus][2]) or "")
end

local function GetItemInfo(item)
    local id, bonus = Parse(item)
    local i = id and ITEMS[id]
    if not i or not Fake.loaded(id) then return nil end
    local name = Name(id, bonus)
    local link = ("|cff1eff00|H%s|h[%s]|h|r"):format(ItemString(id, bonus), name)
    return name, link, i[2], 20, i[3], "Armor", "Mail", 1, i[4], id, 100, i[5], i[6], i[7]
end

local function GetItemInfoInstant(item)
    local id = Parse(item)
    local i = id and ITEMS[id]
    if not i then return nil end
    return id, "Armor", "Mail", i[4], id, i[5], i[6]
end

GetItemInfo, GetItemInfoInstant = GetItemInfo, GetItemInfoInstant
C_Item = C_Item or {}
C_Item.GetItemInfo, C_Item.GetItemInfoInstant = GetItemInfo, GetItemInfoInstant
C_Item.GetItemIconByID = function(id) return id end
C_Item.IsItemDataCachedByID = function(id) return Fake.loaded(id) end
C_Item.RequestLoadItemDataByID = function(id)
    if unloaded[id] then loads[#loads + 1] = { at = now + 1, id = id } end
end
ITEM_QUALITY_COLORS = {}
for q = 0, 5 do ITEM_QUALITY_COLORS[q] = { r = 1, g = 1, b = 1, hex = "|cffffffff" } end

---------------------------------------------------------------- the player

Fake.level = 20
UnitName = function() return "Tester" end
UnitLevel = function() return Fake.level end
UnitRace = function() return "Human", "Human", 1 end
UnitClass = function() return "Warrior", "WARRIOR", 1 end
UnitFactionGroup = function() return "Alliance", "Alliance" end

-- slot -> link
local WORN = {
    [1] = ItemString(2001), [7] = ItemString(2002), [16] = ItemString(2003), [11] = ItemString(2004, 12722),
}
GetInventoryItemLink = function(_, slot) return WORN[slot] end
GetInventoryItemID = function(_, slot) return WORN[slot] and (Parse(WORN[slot])) or nil end

-- bag -> { links }; -1 is the bank.
local BAGS = { [0] = { ItemString(1402, 12723), ItemString(1502), ItemString(9001) }, [-1] = { ItemString(1503) } }
NUM_BAG_SLOTS, NUM_BANKBAGSLOTS, BANK_CONTAINER = 4, 0, -1
C_Container = {
    GetContainerNumSlots = function(bag) return BAGS[bag] and #BAGS[bag] or 0 end,
    GetContainerItemLink = function(bag, slot) return BAGS[bag] and BAGS[bag][slot] end,
}

local DONE = { [508] = true }
C_QuestLog = { IsQuestFlaggedCompleted = function(id) return DONE[id] or false end }
-- faction -> reputation earned
local REP = { [72] = 1500, [59] = 9500 }
GetFactionInfoByID = function(id) return "Faction " .. id, "", 4, 0, 3000, REP[id] end
C_Map = { GetAreaInfo = function(zone) return ({ [12] = "Elwynn Forest", [40] = "Westfall" })[zone] end }
C_Spell = C_Spell or {}
C_Spell.GetSpellName = function(id) return "Recipe " .. id end

---------------------------------------------------------------- addons

-- folder -> { version, loaded }: what the game's addon list says.
Fake.addons = {
    ForeverLevelingBiS = { "1.12.0" }, QuestieDB = { "4.2.1" }, ForeverDungeonJournal = { "2.0.3" },
    SkillUpForever = { "1.16.0" }, Auctionator = { "11.0.5" },
}
C_AddOns = {
    DoesAddOnExist = function(folder) return Fake.addons[folder] ~= nil end,
    GetAddOnMetadata = function(folder, field)
        return field == "Version" and Fake.addons[folder] and Fake.addons[folder][1] or nil
    end,
}

---------------------------------------------------------------- QuestieDB

-- quest -> { name, requiredLevel, questLevel, races, classes, giver npc, skill, rep, specialFlags, questFlags }
local QUESTS = {
    [501] = { "Ridge Trouble", 20, 24, 0, 0, 701 },
    [502] = { "For the Horde", 19, 22, 0, 0, 702 },
    [503] = { "Ogre Bashing", 40, 46, 0, 1, 701 },
    [504] = { "A Friend in Need", 22, 26, 0, 0, 701, nil, { 72, 3000 } },
    [505] = { "Smithing Trial", 20, 22, 0, 0, 701, { 164, 100 } },
    [506] = { "Again and Again", 12, 15, 0, 0, 701, nil, nil, 1 },
    [507] = { "Into the Raid", 38, 40, 0, 0, 701, nil, nil, 0, 64 },
    [508] = { "Already Done", 16, 18, 0, 0, 701 },
    [509] = { "Gnome Only", 22, 24, 64, 0, 701 },
    [510] = { "Late Quest", 22, 24, 0, 0, 703 },
    [511] = { "Ghost Quest", 20, 21, 0, 0, 701 },
}
-- item -> quests that give it
local REWARDS = { [1001] = { 501 }, [1002] = { 502 }, [1003] = { 503 }, [1004] = { 504 }, [1005] = { 505 },
    [1006] = { 506 }, [1007] = { 507 }, [1008] = { 508 }, [1009] = { 509, 510 },
    [1601] = { 511 } }
-- npc -> { name, title, friendly, zone }
local NPCS = {
    [701] = { "Marshal Dughan", "", "A", 12 }, [702] = { "Grunt Kor", "", "H", 12 }, [703] = { "Wanderer", "" },
    [801] = { "Smith Argus", "Armor Merchant", "AH", 12 },
    [802] = { "Kurran Steele", "Armor Merchant", "A", 40 },
    [803] = { "Quartermaster Miranda", "Argent Dawn", nil, 40 },
    [804] = { "Sergeant Major Clate", "Officer Accessories Quartermaster", "A", 12 },
    [805] = { "Thanthaldis", "Stormpike Supply Officer", "A", 40 },
    [806] = { "Horde Smith", "Armor Merchant", "H", 40 },
}
-- item -> vendor npcs
local SOLD = { [1301] = { 806, 801 }, [1302] = { 802 }, [1303] = { 803 }, [1304] = { 804 }, [1305] = { 805 },
    [1306] = { 801 } }

local ALL_IDS = {}
for id in pairs(ITEMS) do ALL_IDS[#ALL_IDS + 1] = id end
table.sort(ALL_IDS)
ALL_IDS[#ALL_IDS + 1] = 9999 -- (an ID the game doesn't have)

function Fake.Questie()
    ItemDB = {
        GetAllIds = function() local out = {} for i, id in ipairs(ALL_IDS) do out[i] = id end return out end,
        Exists = function(id) return ITEMS[id] ~= nil end,
        name = function(id) return ITEMS[id] and ITEMS[id][1] end,
        requiredLevel = function(id) return ITEMS[id] and ITEMS[id][3] end,
        questRewards = function(id) return REWARDS[id] end,
        vendors = function(id) return SOLD[id] end,
    }
    QuestDB = {
        Exists = function(q) return QUESTS[q] ~= nil end,
        name = function(q) return QUESTS[q][1] end,
        requiredLevel = function(q) return QUESTS[q][2] end,
        questLevel = function(q) return QUESTS[q][3] end,
        requiredRaces = function(q) return QUESTS[q][4] end,
        requiredClasses = function(q) return QUESTS[q][5] end,
        startedBy = function(q) return { { QUESTS[q][6] } } end,
        requiredSkill = function(q) return QUESTS[q][7] end,
        requiredMinRep = function(q) return QUESTS[q][8] end,
        specialFlags = function(q) return QUESTS[q][9] or 0 end,
        questFlags = function(q) return QUESTS[q][10] or 0 end,
    }
    NpcDB = {
        name = function(n) return NPCS[n] and NPCS[n][1] end,
        subName = function(n) return NPCS[n] and NPCS[n][2] end,
        friendlyToFaction = function(n) return NPCS[n] and NPCS[n][3] end,
        zoneID = function(n) return NPCS[n] and NPCS[n][4] end,
    }
    LibQuestieDB = { Enum = { raceMaskById = { [1] = 1, [2] = 2, [3] = 4, [4] = 8 } } }
end

---------------------------------------------------------------- Dungeon Journal

function Fake.Journal()
    ForeverDungeonJournal_NS = {
        DB = {
            ["The Deadmines"] = { level = "17-26", bosses = {
                { name = "Rhahk'Zor", loot = { { 1101 } } },
                { name = "Trash Drops", loot = { { 1103 } } } },
                quests = { { id = 601, name = "Red Silk Bandanas", level = 17, requires = 14, faction = "Alliance",
                    rewardItems = { { 1104 } } },
                    { id = 602, name = "Horde Business", level = 18, faction = "Horde", rewardItems = { { 1107 } } } } },
            ["Wailing Caverns"] = { level = "15-25", bosses = {
                { name = "Lord Cobrahn", loot = { { 1102 }, { 1107 } } } } },
            ["Blackrock Depths"] = { level = "52-60", bosses = { { name = "Emperor", loot = { { 1105 } } } } },
            ["Old Mine"] = { level = "10-14", bosses = { { name = "Foreman", loot = { { 1106 } } } } },
        },
        BOSS_LEVELS = { ["The Deadmines"] = { ["Rhahk'Zor"] = 19 }, ["Wailing Caverns"] = { ["Lord Cobrahn"] = 20 } },
    }
end

---------------------------------------------------------------- SkillUp Forever

-- recipe -> { skill line, output item, required skill, pattern item (nil: a trainer teaches it) }
-- (1205, 1206 and 1208 bind when picked up; 1207 doesn't, and the game loads it late;
-- 3009 is a second recipe for 1204, listed after 3004)
local RECIPES = { [3001] = { 164, 1201, 35 }, [3002] = { 197, 1202, 70 }, [3003] = { 164, 1203, 125 },
    [3004] = { 164, 1204, 160, 4004 }, [3005] = { 165, 1205, 90, 4005 }, [3006] = { 164, 1206, 100 },
    [3007] = { 164, 1207, 150 }, [3008] = { 165, 1208, 80, 4008 }, [3009] = { 164, 1204, 200, 4009 } }
local KNOWS = { ["Tester-Realm"] = { [3001] = true }, ["Tester Surname-6950"] = { [3006] = true },
    ["Alt-Realm"] = { [3002] = true, [3005] = true, [3007] = true } }
-- recipe -> where its pattern comes from (RecipeSources): 3004's only drops,
-- 3005's only the other faction's vendor sells, 3008's is a world drop (and
-- at the auction house: PRICES), 3009's a vendor of the player's faction sells.
local PATTERNS = {
    [3004] = { itemID = 4004, vendors = {}, quests = {}, world = false,
        drops = { { npcID = 901, name = "Defias Smith", zone = "Westfall", usable = true, chance = 2 } } },
    [3005] = { itemID = 4005, quests = {}, drops = {}, world = false,
        vendors = { { npcID = 806, name = "Horde Smith", zone = "Westfall", usable = false } } },
    [3008] = { itemID = 4008, vendors = {}, quests = {}, drops = {}, world = true },
    [3009] = { itemID = 4009, quests = {}, drops = {}, world = false,
        vendors = { { npcID = 801, name = "Smith Argus", zone = "Elwynn Forest", usable = true } } },
}
Fake.skillUpLoading = false

-- `sources`: a SkillUp recent enough to have RecipeSources.
function Fake.SkillUp(sources)
    local api = { version = 1, minor = 16 }
    function api.Recipes()
        if Fake.skillUpLoading then return nil, "loading" end
        local out = {}
        for id in pairs(RECIPES) do out[#out + 1] = id end
        table.sort(out)
        return out
    end
    function api.Recipe(id)
        local r = RECIPES[id]
        return r and { skillLineID = r[1], output = { itemID = r[2], quantity = 1 }, reagents = {} } or nil, "none"
    end
    function api.RecipeRequirement(id)
        local r = RECIPES[id]
        if r and r[4] then return { skill = r[3], source = "item", recipeItem = r[4] } end
        return r and { skill = r[3], source = "trainer", trainerFee = 100 } or nil, "none"
    end
    if sources then
        function api.RecipeSources(id)
            if Fake.skillUpLoading then return nil, "loading" end
            if PATTERNS[id] then return PATTERNS[id] end
            return nil, "none"
        end
    end
    function api.Professions()
        return { { skillLineID = 164, name = "Blacksmithing", rank = 120, reagents = {} } }
    end
    function api.Characters() return { "Alt-Realm", "Tester-Realm", "Tester Surname-6950" } end
    function api.Knows(key, id) return KNOWS[key] and KNOWS[key][id] == true or false end
    SkillUpForever = { API = api }
end

---------------------------------------------------------------- Auctionator

-- db key -> { price (copper), age (days; nil: older than three weeks) }
local PRICES = {
    ["1401"] = { 24000, 0 }, ["1402"] = { 9000, 1 }, ["gr:1402:7"] = { 15000, 1 }, ["gr:1402:4"] = { 9000, 3 },
    ["gr:1402:99"] = { 100, 0 }, ["1001"] = { 52000, 2 }, ["1404"] = { 3000 }, ["1302"] = { 90000, 0 },
    ["1103"] = { 12000, 9 },
    ["4008"] = { 250000, 1 }, -- (a recipe's pattern: no gear)
}

function Fake.Auctionator()
    local db = { suffixes = true }
    for key, p in pairs(PRICES) do db[key] = { m = p[1], age = p[2], a = { ["19000"] = 3, ["19001"] = 5 } } end
    local database = { db = db }
    function database:GetPrice(key) return self.db[key] and self.db[key].m end
    function database:GetPriceAge(key) return self.db[key] and self.db[key].age end
    local v1 = {}
    function v1.GetAuctionPriceByItemID(caller, id)
        Fake.callers[caller] = true
        return database:GetPrice(tostring(id))
    end
    function v1.GetAuctionAgeByItemID(caller, id)
        Fake.callers[caller] = true
        return database:GetPriceAge(tostring(id))
    end
    Fake.dbUpdates = {}
    function v1.RegisterForDBUpdate(caller, fn)
        Fake.callers[caller] = true
        Fake.dbUpdates[#Fake.dbUpdates + 1] = fn
    end
    local bonusIDs = {}
    for bonus, s in pairs(SUFFIXES) do bonusIDs[bonus] = s[1] end
    local labels = {}
    for _, s in pairs(SUFFIXES) do labels[s[1]] = s[2] end
    Auctionator = { API = { v1 = v1 }, Database = database,
        Utilities = { SuffixBonusIDs = bonusIDs, SuffixLabels = labels },
        SavedState = { TimeOfLastBrowseScan = 1699990000, TimeOfLastGetAllScan = 1699900000 } }
end

---------------------------------------------------------------- Forever Leveling BiS

-- item -> score for the main spec (Arms); the off spec (Protection) has its
-- own where listed. Gear the class can wear only later (plate before 40)
-- has no gain now, and a gain "later".
local SCORE = {
    [2001] = 5, [2002] = 4, [2003] = 10, [2004] = 2,
    [1001] = 9.5, [1002] = 9.7, [1003] = 18.5, [1004] = 11.25, [1005] = 7.5, [1006] = 4.75, [1007] = 14,
    [1008] = 6, [1009] = 6.6,
    [1101] = 16.5, [1102] = 6.25, [1103] = 3.5, [1104] = 10.5, [1105] = 30, [1106] = 3.25, [1107] = 8.8,
    [1201] = 4.5, [1202] = 3.75, [1203] = 5.25, [1204] = 8.25, [1207] = 3,
    [1301] = 4.25, [1302] = 6.75, [1303] = 5.5, [1304] = 6.5, [1305] = 7.25, [1306] = 5.75,
    [1401] = 9.25, [1402] = 7.75, [1404] = 5.4,
    [1502] = 4.4, [1503] = 6.9, [1601] = 5,
}
local PROT = { [1102] = 12.5, [1107] = 9.9, [1401] = 8.1, [1003] = 21, [1105] = 33 }
local SUFFIX_SCORE = { [12722] = 3.3, [12691] = 1.1, [12723] = 2.2 }
local PLATE_LATER = { [1003] = true, [1105] = true, [1106] = true }
-- (items whose scores are still loading: they load once the game is asked)
local scoreLoading = { [1009] = true }

Fake.scoreCalls = 0
function Fake.BiS(version)
    local api = { version = version or 5 }
    local listeners = {}
    function api.OnChanged(fn) listeners[#listeners + 1] = fn end
    function api.Fire() for _, fn in ipairs(listeners) do fn() end end
    function api.GetSpec() return "Arms", "twohand", "WARRIOR" end
    function api.GetSpecLines()
        return { { spec = "Arms", setup = "twohand", weights = "Arms default", label = "Arms" },
            { spec = "Protection", setup = "shield", weights = "Protection default", label = "Prot" } }
    end
    function api.GetWeights(_, spec)
        if spec == "Protection" then return { sta = 1, str = 0.6, armor = 0.05 }, { toLevel = 60 } end
        return { str = 1, sta = 0.5, crit = 12.25 }, { toLevel = 30 }
    end
    function api.ScoreItem(item, offHand, line)
        Fake.scoreCalls = Fake.scoreCalls + 1
        local id, bonus = Parse(item)
        if not (id and SCORE[id]) then return nil end
        if never[id] then return nil, true end
        if scoreLoading[id] then
            if scoreLoading[id] == true then
                scoreLoading[id] = "asked"
                loads[#loads + 1] = { at = now + 1.5, id = id, score = true }
            end
            return nil, true
        end
        local s = line == 2 and PROT[id] or SCORE[id]
        s = s + (bonus and SUFFIX_SCORE[bonus] or 0)
        if offHand then s = s * 0.6 end
        return s
    end
    function api.GetGain(item, line, opts)
        local id = Parse(item)
        if not (id and SCORE[id]) then return nil end
        if never[id] or scoreLoading[id] then return nil, true end
        if PLATE_LATER[id] and Fake.level < 40 then
            if type(opts) == "table" and opts.later then return 1 end
            return nil
        end
        if (opts and opts.later) then return nil end
        return (line == 2 and PROT[id] or SCORE[id]) - 3
    end
    ForeverLevelingBiS_API = api
    ForeverLevelingBiSDB = { classArmorOnly = true }
end

---------------------------------------------------------------- driving

-- Everything there, as in a full install.
function Fake.All()
    Fake.Questie()
    Fake.Journal()
    Fake.SkillUp()
    Fake.Auctionator()
    Fake.BiS()
end

-- Moves the clock `dt` seconds: items asked for arrive (the `send(event,
-- id, success)` the tool gives), due timers run.
function Fake.Advance(dt, send)
    now = now + dt
    local keep = {}
    for _, l in ipairs(loads) do
        if l.at <= now then
            if l.score then scoreLoading[l.id] = nil else unloaded[l.id] = nil end
            send("GET_ITEM_INFO_RECEIVED", l.id, true)
        else
            keep[#keep + 1] = l
        end
    end
    loads = keep
    local due = {}
    for i = #timers, 1, -1 do
        if timers[i].at <= now then due[#due + 1] = table.remove(timers, i) end
    end
    for i = #due, 1, -1 do due[i].fn() end
end

-- Whether anything is still due (an item load or a timer).
function Fake.Busy()
    return loads[1] ~= nil or timers[1] ~= nil
end

-- Puts the items that load back as they were before the first run.
function Fake.Unload()
    unloaded = { [1306] = true, [1207] = true }
    scoreLoading = { [1009] = true }
    loads = {}
end

return Fake
