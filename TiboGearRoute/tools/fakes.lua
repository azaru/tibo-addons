-- Development tool, not part of the addon: a small, fixed world for the
-- offline tools (golden.lua, ui_smoke.lua). It sets the game API the addon's
-- logic reads (items, the player, quests, containers, a clock, a stack) and the other
-- addons' globals (QuestieDB, Dungeon Journal, SkillUp Forever, Auctionator,
-- Forever Leveling BiS), filled with a few made-up items, quests, vendors,
-- dungeons, recipes, prices and scores; Auctionator's shopping lists are
-- kept in Fake.lists, and Fake.FullScan(entries) ends a full scan;
-- Fake.CraftingChanged() is SkillUp telling its subscribers its answers
-- changed; Fake.CraftCosts() adds crafts whose materials are priced;
-- Fake.UnknownLevels() items whose level only the game knows;
-- Fake.HighLevels() items past a plan's last level, or not as QuestieDB says;
-- Fake.Professions() gear that takes a profession the player lacks;
-- Fake.Trinket() a twink of 19's second trinket;
-- Fake.WorldDrops() what open-world creatures drop, Fake.Enchants() what a twink's enchants take. Each
-- addon's fake has the fields TiboHub's provider for it reads (QuestieDB
-- through its globals or, with Fake.Questie(6), its GetLibQuestieDB). Every answer is a pure function of the tables below, so
-- the route comes out the same on every run.
-- Loaded with dofile; returns the helpers (the clock, item loading, timers).
-- License: GPL-3.0-or-later.

local Fake = { errors = {}, callers = {} }

---------------------------------------------------------------- the clock

-- Virtual time: GetTime moves only when a tool pumps the frames; the profiler
-- moves one millisecond a call, so the addon's frame budget (Core.lua) yields on a
-- fixed rhythm.
local now, profiler = 1000, 0
GetTime = function() return now end
debugprofilestop = function() profiler = profiler + 1 return profiler end
-- (any stack text will do: Measure.lua only trims it)
debugstack = function() return debug.traceback() end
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

-- id = { name, quality, reqLevel, equipLoc, classID, subclassID, bind, itemLevel (20 without one) }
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
    -- quest rewards a quest's own rules take away or allow (QuestieDB; not scored)
    [1010] = { "Skyborne Mantle", 2, 20, "INVTYPE_SHOULDER", 4, 3, 1 },
    [1011] = { "Closed Gloves", 2, 18, "INVTYPE_HAND", 4, 3, 1 },
    [1012] = { "Youth Belt", 2, 12, "INVTYPE_WAIST", 4, 3, 1 },
    [1013] = { "Open Cloak", 2, 18, "INVTYPE_CLOAK", 4, 1, 1 },
    [1014] = { "Exalted Bracers", 3, 20, "INVTYPE_WRIST", 4, 3, 1 },
    [1015] = { "Herbal Gloves", 2, 20, "INVTYPE_HAND", 4, 3, 1 },
    [1016] = { "Defias Shirt", 2, 20, "INVTYPE_CHEST", 4, 3, 1 },
    -- dungeons (Dungeon Journal)
    [1101] = { "Rhahk'Zor Hammer", 3, 16, "INVTYPE_2HWEAPON", 2, 5, 1 },
    [1102] = { "Cobrahn Shield", 3, 18, "INVTYPE_SHIELD", 4, 6, 1 },
    [1103] = { "Trash Cloak", 2, 17, "INVTYPE_CLOAK", 4, 1, 2 },
    [1104] = { "Bandana Chest", 2, 18, "INVTYPE_CHEST", 4, 3, 1 },
    [1105] = { "Depths Helm", 4, 52, "INVTYPE_HEAD", 4, 4, 1 },
    [1106] = { "Plate Bracers", 2, 10, "INVTYPE_WRIST", 4, 4, 1 },
    [1107] = { "Cobrahn Blade", 3, 19, "INVTYPE_WEAPON", 2, 7, 1 },
    -- the journal's other kinds of loot and quests (1112 and 1113: one quest's
    -- rewards, the player's pick of one; only those two are scored)
    [1108] = { "Tribute Gloves", 2, 18, "INVTYPE_HAND", 4, 3, 1 },
    [1109] = { "Twin Blade", 3, 20, "INVTYPE_WEAPON", 2, 7, 1 },
    [1110] = { "Shared Pendant", 2, 18, "INVTYPE_NECK", 4, 0, 1 },
    [1111] = { "Mystery Boots", 2, 17, "INVTYPE_FEET", 4, 3, 2 },
    [1112] = { "Choice Boots", 2, 20, "INVTYPE_FEET", 4, 3, 1 },
    [1113] = { "Choice Belt", 2, 20, "INVTYPE_WAIST", 4, 3, 1 },
    [1114] = { "Also Ring", 2, 20, "INVTYPE_FINGER", 4, 0, 1 },
    [1115] = { "Later Cloak", 2, 25, "INVTYPE_CLOAK", 4, 1, 1 },
    [1116] = { "Raid Helm", 4, 60, "INVTYPE_HEAD", 4, 4, 1 },
    [1117] = { "Proposition Gloves", 3, 55, "INVTYPE_HAND", 4, 3, 1 },
    [1118] = { "Mine Trash Belt", 2, 11, "INVTYPE_WAIST", 4, 3, 2 },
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
    -- the PvP trinket of a twink's set (no source lists it)
    [274445] = { "Greater Insignia of the Alliance", 3, 0, "INVTYPE_TRINKET", 4, 0, 1, 1 },
    -- bags and bank
    [1502] = { "Bag Bracers", 2, 19, "INVTYPE_WRIST", 4, 3, 2 },
    [1503] = { "Bank Gauntlets", 2, 20, "INVTYPE_HAND", 4, 3, 2 },
    -- never loads
    [1601] = { "Ghost Bracers", 2, 20, "INVTYPE_WRIST", 4, 3, 1 },
    -- not gear
    [9001] = { "Linen Cloth", 1, 0, "", 7, 5, 0 },
    [9002] = { "Torn Letter", 1, 0, "", 12, 0, 1 }, -- (begins quest 515)
}
Fake.ITEMS = ITEMS

-- item -> the level QuestieDB gives where it isn't ITEMS' (false: none;
-- Fake.UnknownLevels)
local QUESTIE_LEVEL = {}

-- Random suffixes: bonus ID -> Auctionator's index and the name's ending.
local SUFFIXES = { [12722] = { 7, "of the Bear" }, [12691] = { 4, "of the Owl" }, [12723] = { 8, "of the Gorilla" } }

-- Items the game hasn't loaded: GetItemInfo answers nothing until it has
-- (RequestLoadItemDataByID loads them a second later). `never`: never loads.
local unloaded = { [1306] = true, [1207] = true }
local never = { [1601] = true }
local loads = {} -- { at, id }
-- (item -> whether GetItemInfo was asked for it: the first time it makes the
-- game load it, as in the client; Fake.HighLevels' alone)
Fake.asks = {}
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
Fake.ItemString = ItemString

local function Name(id, bonus)
    local i = ITEMS[id]
    return i[1] .. (bonus and SUFFIXES[bonus] and (" " .. SUFFIXES[bonus][2]) or "")
end

local function GetItemInfo(item)
    local id, bonus = Parse(item)
    local i = id and ITEMS[id]
    if i and Fake.asks[id] == false then
        Fake.asks[id] = true
        C_Item.RequestLoadItemDataByID(id)
    end
    if not i or not Fake.loaded(id) then return nil end
    local name = Name(id, bonus)
    local link = ("|cff1eff00|H%s|h[%s]|h|r"):format(ItemString(id, bonus), name)
    return name, link, i[2], i[8] or 20, i[3], "Armor", "Mail", 1, i[4], id, 100, i[5], i[6], i[7]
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
-- (item -> how many the player holds)
Fake.held = {}
C_Item.GetItemCount = function(id) return Fake.held[id] or 0 end
C_Item.IsItemDataCachedByID = function(id) return Fake.loaded(id) end
-- (item -> its stats, by the game's keys: Twink.lua; an empty table for one it hasn't loaded)
Fake.stats = {}
C_Item.GetItemStats = function(item)
    local id = Parse(item)
    if id and not Fake.loaded(id) then return {} end
    return id and Fake.stats[id] or nil
end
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
Fake.worn = WORN
GetInventoryItemLink = function(_, slot) return WORN[slot] end
GetInventoryItemID = function(_, slot) return WORN[slot] and (Parse(WORN[slot])) or nil end

-- bag -> { links }; -1 is the bank.
local BAGS = { [0] = { ItemString(1402, 12723), ItemString(1502), ItemString(9001) }, [-1] = { ItemString(1503) } }
Fake.bags = BAGS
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

-- The character's skill list, as the game's GetSkillLineInfo answers it:
-- { name, isHeader, isExpanded, rank }. (No C_SkillInfo: the classic calls.)
local SKILL_LINES = { { "Professions", true, true, 0 }, { "Blacksmithing", false, nil, 120 },
    { "Herbalism", false, nil, 75 }, { "Secondary Skills", true, true, 0 }, { "Fishing", false, nil, 30 },
    { "Weapon Skills", true, false, 0 } }
GetNumSkillLines = function() return #SKILL_LINES end
GetSkillLineInfo = function(i)
    local s = SKILL_LINES[i]
    if s then return s[1], s[2], s[3], s[4] end
end

---------------------------------------------------------------- addons

-- folder -> { version, loaded }: what the game's addon list says (SkillUp's:
-- Fake.SkillUp sets it).
Fake.addons = {
    ForeverLevelingBiS = { "1.16.1" }, QuestieDB = { "4.2.1" }, ForeverDungeonJournal = { "2.0.3" },
    SkillUpForever = { "1.13.0" }, Auctionator = { "11.0.5" },
}
C_AddOns = {
    DoesAddOnExist = function(folder) return Fake.addons[folder] ~= nil end,
    GetAddOnMetadata = function(folder, field)
        return field == "Version" and Fake.addons[folder] and Fake.addons[folder][1] or nil
    end,
}

---------------------------------------------------------------- QuestieDB

-- quest -> { name, requiredLevel, questLevel, races, classes, giver npc, skill, rep, specialFlags, questFlags, zone }
-- (races 2^32 and 2^33: the Skyborne races, past what a 32-bit band keeps)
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
    [512] = { "Skyborne Call", 18, 20, 2 ^ 32, 0, 701 },
    [513] = { "Closed Door", 16, 18, 0, 0, 701 },
    [514] = { "Young Hands", 10, 12, 0, 0, 701 },
    [515] = { "Open Road", 16, 18, 0, 0, 701 },
    [516] = { "Friends Before", 18, 20, 0, 0, 701 },
    [517] = { "Herb Trial", 18, 20, 0, 0, 701, { 164, 300 } },
    [518] = { "Two Ways", 18, 20, 2 ^ 33 + 1, 0, 701 },
    [607] = { "An Earnest Proposition", 55, 58, 0, 0, 701 },
    [699] = { "Libram of Constitution", 50, 55, 0, 0, 701, nil, nil, 1 },
    -- what quests use items for, and their kinds (Items.QuestUses, Quests.Sort and Followups)
    [521] = { "Bandit Bounty", 14, 16, 0, 0, 701, nil, nil, 0, 0, 12 },
    [522] = { "Sealed Orders", 14, 16, 0, 0, 701, nil, nil, 0, 0, 12 },
    [523] = { "Warrior's Calling", 10, 12, 0, 1, 701, nil, nil, 0, 0, -81 },
    [524] = { "Herbal Remedy", 10, 12, 0, 0, 701, nil, nil, 0, 0, -24 },
    [525] = { "Hallow's Treats", 10, 12, 0, 0, 701, nil, nil, 0, 0, -21 },
    [526] = { "Friends of the Court", 10, 12, 0, 0, 701, nil, nil, 0, 0, -367 },
    [527] = { "Nobody's Kind", 10, 12, 0, 0, 701, nil, nil, 0, 0, -9999 },
    [530] = { "Badge Collector", 14, 16, 0, 0, 701, nil, nil, 0, 0, 12 },
}
-- quest -> what else QuestieDB 1.1.13 keeps of it (each nil when the quest
-- has none; requiredMaxLevel 0 is QuestieDB's "none")
local QUEST_RULES = {
    [513] = { exclusiveTo = { 508 } },                 -- closed: 508 is done
    [514] = { requiredMaxLevel = 15 },
    [515] = { requiredMaxLevel = 0, preQuestGroup = { -501, 502 }, preQuestSingle = { 506 }, breadcrumbs = { 516 } },
    [516] = { requiredMaxRep = { 59, 9000 } },         -- reputation 9500 with 59: past it
    [517] = { requiredRanks = { { 182, 50 }, { 186, 100 } } }, -- Herbalism 75 is enough
    [518] = { exclusiveTo = { 519 } },                 -- 519 isn't done
    -- (QuestieDB 1.1.15's objectives: six groups, the third { item, text, count })
    [521] = { objectives = { {}, {}, { { 9101, "Bandit Badge", 8 } } }, childQuests = { 526 } },
    [522] = { objectives = { nil, nil, { { 9102, nil, 1 } } }, sourceItemId = 9102, requiredSourceItems = { 9103 } },
    [523] = { preQuestSingle = { 521 } },
}
-- item -> quests that give it
local REWARDS = { [1001] = { 501 }, [1002] = { 502 }, [1003] = { 503 }, [1004] = { 504 }, [1005] = { 505 },
    [1006] = { 506 }, [1007] = { 507 }, [1008] = { 508 }, [1009] = { 509, 510 }, [1010] = { 512 }, [1011] = { 513 },
    [1012] = { 514 }, [1013] = { 515 }, [1014] = { 516 }, [1015] = { 517 }, [1016] = { 518 }, [1117] = { 607 },
    [1601] = { 511 } }
-- npc -> { name, title, friendly, zone, npcFlags (4 vendor, 16384 repair, 2 quest giver), minLevel, maxLevel, rank, place }
local NPCS = {
    [701] = { "Marshal Dughan", "", "A", 12, 2 }, [702] = { "Grunt Kor", "", "H", 12, 2 }, [703] = { "Wanderer", "" },
    [801] = { "Smith Argus", "Armor Merchant", "AH", 12, 16388 },
    [802] = { "Kurran Steele", "Armor Merchant", "A", 40, 4 },
    [803] = { "Quartermaster Miranda", "Argent Dawn", nil, 40, 4 },
    [804] = { "Sergeant Major Clate", "Officer Accessories Quartermaster", "A", 12, 4 },
    [805] = { "Thanthaldis", "Stormpike Supply Officer", "A", 40, 4 },
    [806] = { "Horde Smith", "Armor Merchant", "H", 40, 4 },
    [807] = { "Event Herald", "", "A", 12, 2 }, -- (listed as selling 1302, and no vendor by its flags)
    [12781] = { "Master Sergeant Biggins", "Officer Accessories Quartermaster", "A", 12, 4 },
    [901] = { "Defias Smith", "", nil, 40, 0, 18, 19, 1 },
}
-- item -> vendor npcs
local SOLD = { [1301] = { 806, 801 }, [1302] = { 807, 802 }, [1303] = { 803 }, [1304] = { 804 }, [1305] = { 805 },
    [1306] = { 801 } }
-- item -> who drops it, the quest it begins and the spell it teaches
local NPC_DROPS = { [1106] = { 901 }, [4004] = { 901 } }
local OBJECT_DROPS = { [1103] = { 1901 } }
local START_QUEST = { [9002] = 515 }
-- item -> QuestieDB's relatedQuests (9101 is 521's objective; 9002 begins 515)
local RELATED = { [9101] = { 521, 530 }, [9002] = { 515 } }
local TEACHES = { [4004] = 3004 }
-- object -> { name, zone }
local OBJECTS = { [1901] = { "Dusty Chest", 40 } }

local ALL_IDS = {}
for id in pairs(ITEMS) do ALL_IDS[#ALL_IDS + 1] = id end
table.sort(ALL_IDS)
ALL_IDS[#ALL_IDS + 1] = 9999 -- (an ID the game doesn't have)

local function Rule(field)
    return function(q) return QUEST_RULES[q] and QUEST_RULES[q][field] end
end

-- QuestieDB's globals, as an older QuestieDB has them; with `contract`, its
-- GetLibQuestieDB alone (1.1.13's), which hands out the same tables for
-- contract 6 and refuses any other (Fake.questieAsked: what it was asked).
-- With `older`, as a QuestieDB before 1.1.15: no Quest.GetAllIds.
function Fake.Questie(contract, older)
    local Item = {
        GetAllIds = function() local out = {} for i, id in ipairs(ALL_IDS) do out[i] = id end return out end,
        Exists = function(id) return ITEMS[id] ~= nil end,
        name = function(id) return ITEMS[id] and ITEMS[id][1] end,
        requiredLevel = function(id)
            if QUESTIE_LEVEL[id] ~= nil then return QUESTIE_LEVEL[id] or nil end
            return ITEMS[id] and ITEMS[id][3]
        end,
        questRewards = function(id) return REWARDS[id] end,
        vendors = function(id) return SOLD[id] end,
        npcDrops = function(id) return NPC_DROPS[id] end,
        objectDrops = function(id) return OBJECT_DROPS[id] end,
        startQuest = function(id) return START_QUEST[id] or 0 end,
        teachesSpell = function(id) return TEACHES[id] or 0 end,
        relatedQuests = function(id) return RELATED[id] end,
    }
    local Quest = {
        GetAllIds = function()
            local out = {}
            for q in pairs(QUESTS) do out[#out + 1] = q end
            table.sort(out)
            return out
        end,
        Exists = function(q) return QUESTS[q] ~= nil end,
        name = function(q) return QUESTS[q][1] end,
        requiredLevel = function(q) return QUESTS[q][2] end,
        questLevel = function(q) return QUESTS[q][3] end,
        requiredRaces = function(q) return QUESTS[q][4] end,
        requiredClasses = function(q) return QUESTS[q][5] end,
        startedBy = function(q) return { { QUESTS[q][6] } } end,
        zoneOrSort = function(q) return QUESTS[q][11] or 0 end,
        requiredSkill = function(q) return QUESTS[q][7] end,
        requiredMinRep = function(q) return QUESTS[q][8] end,
        specialFlags = function(q) return QUESTS[q][9] or 0 end,
        questFlags = function(q) return QUESTS[q][10] or 0 end,
        exclusiveTo = Rule("exclusiveTo"),
        preQuestGroup = Rule("preQuestGroup"),
        preQuestSingle = Rule("preQuestSingle"),
        breadcrumbs = Rule("breadcrumbs"),
        requiredMaxLevel = function(q) return QUEST_RULES[q] and QUEST_RULES[q].requiredMaxLevel or 0 end,
        requiredMaxRep = Rule("requiredMaxRep"),
        requiredRanks = Rule("requiredRanks"),
        objectives = Rule("objectives"),
        sourceItemId = Rule("sourceItemId"),
        requiredSourceItems = Rule("requiredSourceItems"),
        childQuests = Rule("childQuests"),
    }
    if older then Quest.GetAllIds = nil end
    local function Npc(i) return function(n) return NPCS[n] and NPCS[n][i] end end
    local function Spawns(n) return NPCS[n] and NPCS[n][9] and { [NPCS[n][4]] = { NPCS[n][9] } } end
    local NpcTable = {
        Exists = function(n) return NPCS[n] ~= nil end,
        name = Npc(1), subName = Npc(2), friendlyToFaction = Npc(3), zoneID = Npc(4), npcFlags = Npc(5),
        minLevel = Npc(6), maxLevel = Npc(7), rank = Npc(8), spawns = Spawns,
    }
    local Object = {
        Exists = function(o) return OBJECTS[o] ~= nil end,
        name = function(o) return OBJECTS[o] and OBJECTS[o][1] end,
        zoneID = function(o) return OBJECTS[o] and OBJECTS[o][2] end,
    }
    local Enum = { raceMaskById = { [1] = 1, [2] = 2, [3] = 4, [4] = 8, [95] = 2 ^ 32, [96] = 2 ^ 33 },
        npcFlags = { NONE = 0, VENDOR = 4, REPAIR = 16384 },
        sortKeys = { WARRIOR = -81, HERBALISM = -24, HALLOWS_END = -21, REPUTATION = -367 } }
    if contract then
        ItemDB, QuestDB, NpcDB, ObjectDB, LibQuestieDB = nil, nil, nil, nil, nil
        Fake.questieAsked = {}
        GetLibQuestieDB = function(asked, addonName)
            Fake.questieAsked[#Fake.questieAsked + 1] = asked .. " " .. tostring(addonName)
            if asked ~= 6 then error("QuestieDB: contract " .. tostring(asked) .. " is not supported") end
            return { Item = Item, Quest = Quest, Npc = NpcTable, Object = Object, Enum = Enum }
        end
        return
    end
    GetLibQuestieDB = nil
    ItemDB, QuestDB, NpcDB, ObjectDB, LibQuestieDB = Item, Quest, NpcTable, Object, { Enum = Enum }
end

---------------------------------------------------------------- Dungeon Journal

-- Dungeon Journal 3.0.7's ForeverDungeonJournal_NS, as far as TiboHub reads
-- it: a recipes pseudo-boss and a boss sharing its parent's loot (neither
-- indexed), loot chests flagged trash that aren't, loot shared by bosses, a
-- random enchant, a quest with "choose one" rewards and its chain of quests
-- before it, and a raid page and a quest chain page (in Raids and Chains,
-- not in Journal). And, as 3.0.13 has them, for QuestIndex: quests without
-- rewards, one kept off its page's list, one on two pages, a raid's quest,
-- chains with an item step, a breadcrumb step and an optional one, a guide
-- chain, a chain page's chain and a quest's breadcrumbs.
function Fake.Journal()
    ForeverDungeonJournal_NS = {
        DB = {
            ["The Deadmines"] = { level = "17-26", bosses = {
                { name = "Rhahk'Zor", loot = { { 1101 } } },
                { name = "Trash Drops", trash = true, loot = { { 1103 } } },
                { name = "Tribute Chest", trash = true, lootChest = true, loot = { { 1108 } } },
                { name = "Recipes & Patterns", recipeTab = true, loot = { { 1201 } } },
                { name = "Twin", childOf = "Twins", loot = { { 1109 } } } },
                quests = { { id = 601, name = "Red Silk Bandanas", level = 17, requires = 14, faction = "Alliance",
                    rewardItems = { { 1104 } } },
                    { id = 602, name = "Horde Business", level = 18, faction = "Horde", rewardItems = { { 1107 } } },
                    { id = 603, name = "The Defias Brotherhood", level = 22, requires = 14, faction = "Alliance",
                        rewardChoice = true, rewardItems = { { 1112 }, { 1113 } }, additionalRewardItems = { { 1114 } },
                        noteRewardItems = { { 1115 } } },
                    { id = 609, name = "Collecting Memories", level = 18 },
                    { id = 610, name = "Speak with Shoni", level = 15, hideFromMainList = true },
                    { id = 613, name = "A Shared Errand", level = 16 },
                    { id = 618, name = "Punch Cards", level = 25 } } },
            ["Wailing Caverns"] = { level = "15-25", bosses = {
                { name = "Lord Cobrahn", loot = { { 1102 }, { 1107 }, { 1111, nil, nil, nil, nil, "RANDOM_ENCHANT" } } } },
                quests = { { id = 609, name = "Collecting Memories", level = 18 } } },
            ["Blackrock Depths"] = { level = "52-60", bosses = { { name = "Emperor", loot = { { 1105 } } } } },
            -- (its trash without the flag, as an older journal: told by the name)
            ["Old Mine"] = { level = "10-14", bosses = { { name = "Foreman", loot = { { 1106 } } },
                { name = "Trash Drops", loot = { { 1118 } } } },
                quests = { { id = 613, name = "A Shared Errand", hideFromMainList = true } } },
            ["Molten Core"] = { level = "60", raidPage = true, bosses = { { name = "Lucifron", loot = { { 1116 } } } },
                quests = { { id = 614, name = "Attunement to the Core" } } },
            ["Tier 0.5"] = { level = "58+", questChainPage = true, quests = {
                { id = 607, name = "An Earnest Proposition", level = 58, requires = 55, rewardItems = { { 1117 } } },
                { id = 617, name = "Chain Page Quest", level = 58 } } },
        },
        BOSS_LEVELS = { ["The Deadmines"] = { ["Rhahk'Zor"] = 19 }, ["Wailing Caverns"] = { ["Lord Cobrahn"] = 20 } },
        SHARED_BY_BOSS = { ["The Deadmines"] = { ["Rhahk'Zor"] = { { 1110 } } } },
        QUEST_PREREQ_CHAINS = { [603] = { { id = 601, name = "Red Silk Bandanas" },
            { id = 604, name = "Westfall Stew", choice = "g" }, { id = 605, name = "Poor Old Blanchy", choice = "g" },
            { id = 606, name = "A Side Errand", optional = true }, { id = 603, name = "The Defias Brotherhood" } },
            [609] = { { id = 609001, name = "Old Locket", itemStep = true }, { id = 611, name = "A Lost Memory" },
                { id = 612, name = "Tinkee", breadcrumb = true }, { id = 601, name = "Red Silk Bandanas", optional = true } },
            [614] = { { id = 615, name = "Into the Depths" } },
            [617] = { { id = 616, name = "Chain Page Step" } },
            [618] = { { id = 619, name = "Guide Step" } } },
        QUEST_GUIDE_CHAINS = { [618] = true },
        QUEST_BREADCRUMBS = { [609] = { { id = 610, name = "Speak with Shoni" } } },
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
-- recipe -> { { itemID, count } }: what one craft takes (RequiredMaterials,
-- today's SkillUp only); none for a recipe not listed. Fake.CraftCosts fills it.
local MATERIALS = {}
Fake.RECIPES = RECIPES
Fake.skillUpLoading = false

-- What SkillUp's Subscribe was given, kept here for a later Fake.SkillUp
-- (Fake.Unload forgets them); Fake.CraftingChanged() calls each back as its
-- hub does, a burst's changes in one call.
Fake.craftingListeners = {}
function Fake.CraftingChanged()
    for _, fn in ipairs(Fake.craftingListeners) do fn({ professions = true, shopping = true }) end
end

-- Without arguments, an older SkillUp (1.13.0) that lacks RecipeSources;
-- `sources`: one recent enough to have it (1.14.0). `subscribe`: today's
-- (1.22.3, API minor 19), with Subscribe and RequiredMaterials too. Real
-- SkillUps have had Subscribe since API minor 5 and RequiredMaterials since
-- 4: the other two leave them out, for the polling that stands in for
-- Subscribe and for a SkillUp without RequiredMaterials. Fake.addons follows.
function Fake.SkillUp(sources, subscribe)
    local api = { version = 1, minor = subscribe and 19 or sources and 15 or 14 }
    Fake.addons.SkillUpForever = { subscribe and "1.22.3" or sources and "1.14.0" or "1.13.0" }
    if subscribe then
        -- (SkillUp 1.22.3's answer: a fresh list of { itemID, count }, or nil and "none")
        function api.RequiredMaterials(id, crafts)
            if not MATERIALS[id] then return nil, "none" end
            local out = {}
            for i, m in ipairs(MATERIALS[id]) do out[i] = { itemID = m[1], count = m[2] * (crafts or 1) } end
            return out
        end
        function api.Subscribe(fn)
            local list = Fake.craftingListeners
            list[#list + 1] = fn
            return function()
                for i, other in ipairs(list) do
                    if other == fn then table.remove(list, i) return end
                end
            end
        end
    end
    function api.Recipes()
        if Fake.skillUpLoading then return nil, "loading" end
        local out = {}
        for id in pairs(RECIPES) do out[#out + 1] = id end
        table.sort(out)
        return out
    end
    function api.Recipe(id)
        local r = RECIPES[id]
        return r and { skillLineID = r[1], output = r[2] and { itemID = r[2], quantity = 1 }, reagents = {} } or nil, "none"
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
    -- (shopping lists: Fake.lists[name] = its terms)
    Fake.lists = {}
    function v1.ConvertToSearchString(caller, term)
        Fake.callers[caller] = true
        return '"' .. term.searchString .. '"' .. (term.quantity and (";" .. term.quantity) or "")
    end
    function v1.CreateShoppingList(caller, name, terms)
        Fake.callers[caller] = true
        Fake.lists[name] = terms
    end
    local bonusIDs = {}
    for bonus, s in pairs(SUFFIXES) do bonusIDs[bonus] = s[1] end
    local labels = {}
    for _, s in pairs(SUFFIXES) do labels[s[1]] = s[2] end
    -- (full scans: Fake.FullScan(entries) tells every receiver registered for ScanComplete)
    local receivers = {}
    local bus = {}
    function bus:Register(receiver, events)
        for _, event in ipairs(events) do
            if event == "full scan complete" then receivers[#receivers + 1] = receiver end
        end
    end
    function Fake.FullScan(entries)
        for _, r in ipairs(receivers) do r:ReceiveEvent("full scan complete", entries) end
    end
    Auctionator = { API = { v1 = v1 }, Database = database, EventBus = bus,
        FullScan = { Events = { ScanComplete = "full scan complete" } },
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
    [1112] = 8, [1113] = 9,
    [1201] = 4.5, [1202] = 3.75, [1203] = 5.25, [1204] = 8.25, [1207] = 3,
    [1301] = 4.25, [1302] = 6.75, [1303] = 5.5, [1304] = 6.5, [1305] = 7.25, [1306] = 5.75,
    [1401] = 9.25, [1402] = 7.75, [1404] = 5.4,
    [1502] = 4.4, [1503] = 6.9, [1601] = 5,
}
local PROT = { [1102] = 12.5, [1107] = 9.9, [1401] = 8.1, [1003] = 21, [1105] = 33 }
local SUFFIX_SCORE = { [12722] = 3.3, [12691] = 1.1, [12723] = 2.2 }
-- (what a test may change of the off spec's scores: its item scores, its own
-- suffix scores, and items it can't wear)
Fake.prot, Fake.protSuffix, Fake.protNone = PROT, {}, {}
Fake.score = SCORE -- (the main spec's)
Fake.asksSkill = {} -- (item -> true: asks for a profession the player lacks; Fake.Professions)
Fake.polearm = {} -- (item -> true: wielded only from 20; Fake.OutOfReach)
local PLATE_LATER = { [1003] = true, [1105] = true, [1106] = true }
-- (items whose scores are still loading: they load once the game is asked)
local scoreLoading = { [1009] = true }
-- (items not scored until the game has them: Fake.HighLevels)
local scoreWaits = {}

-- (cloth: only an upgrade while the character's armor filter lets it wear
-- lighter armor than its class's)
local LIGHTER = { [1202] = true }

-- Forever Leveling BiS 1.16.1's saved variables, as far as TiboHub reads
-- them: the character's entry (its armor filter, Enemy type, blacklist).
local BIS_KEY = "Tester-Realm"

-- enchant spell -> its score for Arms; Protection's is a point more, and
-- both grow a tenth a level past 19. Every other one can't be priced.
--   7457 Enchant Bracer - Minor Stamina (enchant ID 66), 7418 the same slot's
--   Inferior; 20034 Enchant Weapon - Crusader; 7771 Enchant Cloak - Minor
--   Protection; 2832 and 2833 the Medium and Heavy Armor Kits (items 2313 and
--   4265, level 5 and 20); 15389 the Lesser Arcanum of Constitution (item 11642)
-- Of run speed (1328948 Enchant Boots - Speed) only Arms' PvP build has a price.
local ENCHANT_SCORE = { [7457] = 1.5, [7418] = 0.5, [20034] = 6, [7771] = 0.01, [2832] = 1.25, [2833] = 2.5, [15389] = 4 }
Fake.ENCHANT_SCORE = ENCHANT_SCORE

-- item -> its drop, as GetSources gives it: a boss's, the ordinary enemies', one with no percent
Fake.dropChance = { [1101] = { type = "drop", npc = "Rhahk'Zor", pct = 33.3 }, [1103] = { type = "drop", npc = "Trash", pct = 2.5 },
    [1102] = { type = "drop", npc = "Lord Cobrahn" } }

Fake.scoreCalls = 0
-- (level -> stat -> what it weighs at that level, asked for by its number, for both specs)
Fake.weightsAt = {}
Fake.pvpWeights = { str = 2, sta = 2 } -- (Arms' PvP build's)
-- API version `version` (default 6, 1.16.1's): GetWishList, GetWishLists,
-- OnWishListChanged (api.FireWishList() calls its listeners) and GetTotals;
-- below 4 there is no GetSpecLines; from 9 Arms has a PvP build ("Armspvp").
function Fake.BiS(version)
    local api = { version = version or 6 }
    local listeners, wishListeners = {}, {}
    function api.OnChanged(fn) listeners[#listeners + 1] = fn end
    function api.Fire() for _, fn in ipairs(listeners) do fn() end end
    function api.GetSpec() return "Arms", "twohand", "WARRIOR" end
    function api.GetSpecLines()
        return { { spec = "Arms", setup = "twohand", weights = "Arms default", label = "Arms" },
            { spec = "Protection", setup = "shield", weights = "Protection default", label = "Prot" } }
    end
    function api.GetWeights(_, spec, level)
        if spec == "Armspvp" then return Fake.pvpWeights, { toLevel = 60 } elseif spec:find("pvp$") then return nil end
        if Fake.weightsAt[level] then return Fake.weightsAt[level], { toLevel = 60 } end
        if spec == "Protection" then return { sta = 1, str = 0.6, armor = 0.05 }, { toLevel = 60 } end
        return { str = 1, sta = 0.5, crit = 12.25 }, { toLevel = 30 }
    end
    function api.ScoreItem(item, offHand, line)
        Fake.scoreCalls = Fake.scoreCalls + 1
        local id, bonus = Parse(item)
        if not (id and SCORE[id]) then return nil end
        if never[id] or scoreWaits[id] and unloaded[id] then return nil, true end
        if scoreLoading[id] then
            if scoreLoading[id] == true then
                scoreLoading[id] = "asked"
                loads[#loads + 1] = { at = now + 1.5, id = id, score = true }
            end
            return nil, true
        end
        if line == 2 and Fake.protNone[id] then return nil end
        local s = line == 2 and PROT[id] or SCORE[id]
        s = s + (bonus and (line == 2 and Fake.protSuffix[bonus] or SUFFIX_SCORE[bonus]) or 0)
        if offHand then s = s * 0.6 end
        return s
    end
    -- (the armor filter as BiS reads it: the character's armorOn, else the
    -- account's classArmorOnly)
    local function ClassArmorOnly()
        local db = ForeverLevelingBiSDB
        if type(db) ~= "table" then return false end
        local entry = type(db.chars) == "table" and db.chars[BIS_KEY]
        if type(entry) == "table" and entry.armorOn ~= nil then return entry.armorOn end
        return db.classArmorOnly == true
    end
    function api.GetGain(item, line, opts)
        local id = Parse(item)
        if not (id and SCORE[id]) then return nil end
        if never[id] or scoreLoading[id] then return nil, true end
        if line == 2 and Fake.protNone[id] then return nil end
        if LIGHTER[id] and ClassArmorOnly() then return nil end
        if Fake.asksSkill[id] then return nil end
        if PLATE_LATER[id] and Fake.level < 40 or Fake.polearm[id] and Fake.level < 20 then
            if type(opts) == "table" and opts.later then return 1 end
            return nil
        end
        if (opts and opts.later) then return nil end
        return (line == 2 and PROT[id] or SCORE[id]) - 3
    end
    if api.version < 4 then api.GetSpecLines = nil end
    if api.version >= 6 then
        local lists = { { name = "Leveling", open = true, items = { { id = 1003 }, { id = 1402, itemString = ItemString(1402, 12722) } } },
            { name = "Account", account = true, items = { { id = 1105, by = "Alt" } } } }
        function api.GetEnchantScore(_, spec, level, _, spell, offHand)
            if spec == "Armspvp" then return spell == 1328948 and 40 or nil end
            local s = ENCHANT_SCORE[spell]
            if not s then return nil end
            s = s + (spec == "Protection" and 1 or 0) + (level - 19) / 10
            return offHand and s * 0.5 or s
        end
        -- (of a few drops, how often: a boss's, and one of a dungeon's ordinary enemies)
        function api.GetSources(item)
            local id = Parse(item)
            return Fake.dropChance[id] and { { type = "quest", id = 1 }, Fake.dropChance[id] } or SCORE[id] and {} or nil
        end
        function api.GetWishList() return lists[1].items end
        function api.GetWishLists() return lists end
        function api.OnWishListChanged(fn) wishListeners[#wishListeners + 1] = fn end
        function api.FireWishList() for _, fn in ipairs(wishListeners) do fn() end end
        function api.GetTotals(line)
            if line ~= nil and line ~= 1 and line ~= 2 then return nil end
            return { worn = line == 2 and 30 or 21, best = 80 }
        end
    end
    ForeverLevelingBiS_API = api
    ForeverLevelingBiSChar = { key = BIS_KEY }
    -- (armorOn false: this character wears any armor, whatever the account's old switch says)
    ForeverLevelingBiSDB = { classArmorOnly = true, chars = { [BIS_KEY] = { armorOn = false, target = "humanoid",
        blacklist = { item = { [1007] = "Raid Trinket" } } } } }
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

-- Adds crafts whose materials have prices, for the runs that price crafts
-- (to Auctionator's prices too, if it is there; the materials only come with
-- Fake.SkillUp(true, true), and a SkillUp already read must say its answers
-- changed: Fake.CraftingChanged). Every recipe is
-- blacksmithing, known by Tester, at skill 50:
--   3010 makes 1209:  4 x 9003 =  2000, and 1209 is at the auction house for 5000
--   3011 makes 1210:  2 x 9004 = 12000, and 1210 is at the auction house for 8000
--   3012 makes 1211: 10 x 9005 = 50000
--   3013 and 3014 make 1212: 9 x 9007 = 9000, then 6 x 9003 = 3000
--   3015 makes 1213: 2 x 9003 and a 9006, which has no price; 1213 is at the
--     auction house for 4000
--   3016 makes 1214: SkillUp lists no materials
--   3017 and 3018 make 1215: 2 x 9003 = 1000, then a 9006
-- Not undone.
function Fake.CraftCosts()
    local items = {
        [1209] = { "Copper Mail Gloves", 2, 19, "INVTYPE_HAND", 4, 3, 2 },
        [1210] = { "Woolen Cape", 2, 19, "INVTYPE_CLOAK", 4, 1, 2 },
        [1211] = { "Heavy Iron Pauldrons", 2, 20, "INVTYPE_SHOULDER", 4, 3, 2 },
        [1212] = { "Twice Made Belt", 2, 18, "INVTYPE_WAIST", 4, 3, 2 },
        [1213] = { "Unpriced Gem Boots", 2, 18, "INVTYPE_FEET", 4, 3, 2 },
        [1214] = { "Listless Bracers", 2, 18, "INVTYPE_WRIST", 4, 3, 2 },
        [1215] = { "Half Priced Helm", 2, 18, "INVTYPE_HEAD", 4, 3, 2 },
        [9003] = { "Copper Bar", 1, 0, "", 7, 7, 0 }, [9004] = { "Wool Bolt", 1, 0, "", 7, 5, 0 },
        [9005] = { "Iron Bar", 1, 0, "", 7, 7, 0 }, [9006] = { "Rare Gem", 2, 0, "", 7, 4, 0 },
        [9007] = { "Coal", 1, 0, "", 7, 7, 0 },
    }
    for id, item in pairs(items) do ITEMS[id] = item end
    local recipes = { [3010] = 1209, [3011] = 1210, [3012] = 1211, [3013] = 1212, [3014] = 1212, [3015] = 1213,
        [3016] = 1214, [3017] = 1215, [3018] = 1215 }
    for recipe, item in pairs(recipes) do
        RECIPES[recipe] = { 164, item, 50 }
        KNOWS["Tester-Realm"][recipe] = true
    end
    local materials = { [3010] = { { 9003, 4 } }, [3011] = { { 9004, 2 } }, [3012] = { { 9005, 10 } },
        [3013] = { { 9007, 9 } }, [3014] = { { 9003, 6 } }, [3015] = { { 9003, 2 }, { 9006, 1 } },
        [3017] = { { 9003, 2 } }, [3018] = { { 9006, 1 } } }
    for recipe, list in pairs(materials) do MATERIALS[recipe] = list end
    local prices = { ["9003"] = { 500, 0 }, ["9004"] = { 6000, 1 }, ["9005"] = { 5000, 0 }, ["9007"] = { 1000, 2 },
        ["1209"] = { 5000, 0 }, ["1210"] = { 8000, 1 }, ["1213"] = { 4000, 0 } }
    for key, p in pairs(prices) do
        PRICES[key] = p
        if Auctionator and Auctionator.Database then
            Auctionator.Database.db[key] = { m = p[1], age = p[2], a = { ["19000"] = 3, ["19001"] = 5 } }
        end
    end
    local scores = { [1209] = 9, [1210] = 7, [1211] = 12.5, [1213] = 9 }
    for id, score in pairs(scores) do SCORE[id] = score end
end

-- Adds what the enchants of ENCHANT_SCORE take, for a twink's runs (as
-- Fake.CraftCosts: the materials only with Fake.SkillUp(true, true)):
--   7457: 3 x 9010 = 300, which Alt knows; 7418: no materials listed
--   20034: 2 x 9011 = 80000, skill 300
--   the Heavy Armor Kit: 4 x 9012 = 2000 to craft (3020), 1500 at the auction house
--   the Lesser Arcanum of Constitution: quest 699, level 50
--   the Medium Armor Kit: 1 x 9012 = 500 to craft (3021), 900 at the auction house
-- Not undone.
function Fake.Enchants()
    ITEMS[11642] = { "Lesser Arcanum of Constitution", 2, 0, "", 0, 0, 4 }
    REWARDS[11642] = { 699 }
    ITEMS[2313] = { "Medium Armor Kit", 1, 5, "", 0, 0, 0 }
    ITEMS[4265] = { "Heavy Armor Kit", 1, 20, "", 0, 0, 0 }
    ITEMS[9010] = { "Strange Dust", 1, 0, "", 7, 12, 0 }
    ITEMS[9011] = { "Righteous Orb", 3, 0, "", 7, 12, 0 }
    ITEMS[9012] = { "Heavy Leather", 1, 0, "", 7, 6, 0 }
    RECIPES[7457], RECIPES[7418], RECIPES[20034] = { 333, false, 50 }, { 333, false, 1 }, { 333, false, 300 }
    RECIPES[3020], RECIPES[3021] = { 165, 4265, 150 }, { 165, 2313, 100 }
    KNOWS["Alt-Realm"][7457] = true
    MATERIALS[7457], MATERIALS[20034] = { { 9010, 3 } }, { { 9011, 2 } }
    MATERIALS[3020], MATERIALS[3021] = { { 9012, 4 } }, { { 9012, 1 } }
    local prices = { ["9010"] = { 100, 0 }, ["9011"] = { 40000, 1 }, ["9012"] = { 500, 0 }, ["4265"] = { 1500, 0 },
        ["2313"] = { 900, 0 } }
    for key, p in pairs(prices) do
        PRICES[key] = p
        if Auctionator and Auctionator.Database then
            Auctionator.Database.db[key] = { m = p[1], age = p[2], a = { ["19000"] = 3, ["19001"] = 5 } }
        end
    end
end

-- Adds what open-world creatures drop, for a run of its own:
--   1821 ring, binds, from a rare elite of 21 (911): 40; 1822 the same, not binding
--   1823 ring, binds, from a common creature; 1824 from an elite with no place on a map (a dungeon's)
--   1825 relic, binds, from that rare elite, worth nothing by its stats
--   282283 ring, binds, for the Rotheap Innards (279537, 2250 at the auction house) an elite of 31 drops, from an NPC of the Alliance
-- Not undone.
function Fake.WorldDrops()
    NPCS[911] = { "Swiftmane", "", "AH", 17, 0, 21, 21, 2, { 61, 34 } }
    NPCS[912] = { "Savannah Prowler", "", nil, 17, 0, 14, 15, 0, { 50, 50 } }
    NPCS[913] = { "Nightveiled Rotheap", "", nil, 11, 0, 31, 32, 1, { 15, 23 } }
    NPCS[914] = { "Deep Guard", "", nil, 40, 0, 20, 20, 1, { -1, -1 } }
    NPCS[1244] = { "Rethiel the Greenwarden", "", "A", 11, 2, 30, 30, 0, { 56, 40 } }
    for id, i in pairs({ [1821] = { 18, 1, 911, 40 }, [1822] = { 18, 2, 911, 41 }, [1823] = { 10, 1, 912, 42 },
        [1824] = { 10, 1, 914, 43 }, [282283] = { 1, 1, nil, 30 }, [1825] = { 0, 1, 911, 0 } }) do
        ITEMS[id] = { "Drop " .. id, 3, i[1], id == 1825 and "INVTYPE_RELIC" or "INVTYPE_FINGER", 4, 0, i[2] }
        NPC_DROPS[id], SCORE[id] = i[3] and { i[3] }, i[4]
    end
    ITEMS[279537] = { "Rotheap Innards", 1, 0, "", 12, 0, 0 }
    NPC_DROPS[279537] = { 913 }
    PRICES["279537"] = { 2250, 0 }
    if Auctionator and Auctionator.Database then
        Auctionator.Database.db["279537"] = { m = 2250, age = 0, a = { ["19000"] = 3 } }
    end
    for _, id in ipairs({ 1821, 1822, 1823, 1824, 1825, 282283 }) do table.insert(ALL_IDS, #ALL_IDS, id) end
end

-- Adds three rings neither loaded by the game nor scored until it has them,
-- at the auction house only, for a plan to 29 (Core's Beyond):
--   1801 asks for 44, as QuestieDB says
--   1802 asks for 28, though QuestieDB says 33 (within the margin)
--   270001, one of Forever's own, asks for no level, though QuestieDB says 45
-- They load a second after the game is asked, GetItemInfo included. Call it
-- after Fake.Unload. Not undone.
function Fake.HighLevels()
    for id, i in pairs({ [1801] = { 44, 44, 90 }, [1802] = { 28, 33, 80 }, [270001] = { 0, 45, 70 } }) do
        ITEMS[id] = { "Ring " .. id, 2, i[1], "INVTYPE_FINGER", 4, 0, 2 }
        QUESTIE_LEVEL[id], SCORE[id], unloaded[id], scoreWaits[id] = i[2], i[3], true, true
        Fake.asks[id] = false
        PRICES[tostring(id)] = { 5000, 0 }
        Auctionator.Database.db[tostring(id)] = { m = 5000, age = 0, a = { ["19000"] = 3, ["19001"] = 5 } }
    end
    table.insert(ALL_IDS, #ALL_IDS, 1801)
    table.insert(ALL_IDS, #ALL_IDS, 1802)
    table.insert(ALL_IDS, 270001)
end

-- The same rings in a new session, their scores saved: scored at once, but
-- the game has none of them loaded.
function Fake.HighLevelsAgain()
    for _, id in ipairs({ 1801, 1802, 270001 }) do unloaded[id], scoreWaits[id], Fake.asks[id] = true, nil, false end
end

-- Adds two items scored but not loaded by the game (as when the scores come
-- from the saved cache), at the auction house only, whose level QuestieDB
-- doesn't tell (to Auctionator's prices too, if it is there):
--   1701 asks for 43, QuestieDB says 0; at the auction house for 50000
--   1702 asks for 24, QuestieDB has no level; at the auction house for 5000
-- They load a second after the game is asked. Call it after Fake.Unload,
-- which forgets they haven't loaded. Not undone.
function Fake.UnknownLevels()
    ITEMS[1701] = { "Stormcloth Headband", 2, 43, "INVTYPE_HEAD", 4, 1, 2 }
    ITEMS[1702] = { "Stormcloth Pants", 2, 24, "INVTYPE_LEGS", 4, 1, 2 }
    QUESTIE_LEVEL[1701], QUESTIE_LEVEL[1702] = 0, false
    unloaded[1701], unloaded[1702] = true, true
    -- (before 9999, the ID the game doesn't have, to keep the list sorted)
    table.insert(ALL_IDS, #ALL_IDS, 1701)
    table.insert(ALL_IDS, #ALL_IDS, 1702)
    local prices = { ["1701"] = { 50000, 0 }, ["1702"] = { 5000, 0 } }
    for key, p in pairs(prices) do
        PRICES[key] = p
        if Auctionator and Auctionator.Database then
            Auctionator.Database.db[key] = { m = p[1], age = p[2], a = { ["19000"] = 3, ["19001"] = 5 } }
        end
    end
    SCORE[1701], SCORE[1702] = 30, 15
end

-- Adds gear better than any other that the player (a human warrior) can't have
-- when its own level says, or ever: 1901 a polearm that asks for 15 (a weapon
-- master teaches it at 20), 1902 from Ragefire Chasm, inside the Horde's
-- city, 1903 from a Zephras Isle quest QuestieDB leaves open to any race, and
-- 1904 from a dungeon quest only the journal lists for it and QuestieDB knows
-- as a paladin's. Call it after Fake.All. Not undone.
function Fake.OutOfReach()
    ITEMS[1901] = { "Deadmines Harpoon", 3, 15, "INVTYPE_2HWEAPON", 2, 6, 1 }
    ITEMS[1902] = { "Ragefire Hood", 3, 15, "INVTYPE_HEAD", 4, 3, 1 }
    ITEMS[1903] = { "Zephras Gloves", 3, 15, "INVTYPE_HAND", 4, 3, 1 }
    ITEMS[1904] = { "Paladin's Pauldrons", 3, 15, "INVTYPE_SHOULDER", 4, 3, 1 }
    for id = 1901, 1904 do
        table.insert(ALL_IDS, #ALL_IDS, id)
        SCORE[id] = 60
    end
    Fake.polearm[1901] = true
    QUESTS[520] = { "Zephras Trouble", 10, 13, 0, 0, 703, nil, nil, 0, 0, 16593 }
    QUESTS[608] = { "The Vindicated", 14, 17, 0, 2, 703 }
    REWARDS[1903] = { 520 }
    local db = ForeverDungeonJournal_NS.DB
    table.insert(db["The Deadmines"].bosses, { name = "Captain Greenskin", loot = { { 1901 } } })
    table.insert(db["The Deadmines"].quests, { id = 608, name = "The Vindicated", level = 17, requires = 14,
        rewardItems = { { 1904 } } })
    db["Ragefire Chasm"] = { level = "13-18", bosses = { { name = "Taragaman", loot = { { 1902 } } } } }
end

-- Adds gear better than any other that takes a profession the player (a
-- blacksmith) lacks, but for what stands in the way of each:
--   1951 a hat worn with Fishing 1, from a quest; 1952 goggles worn with
--   Engineering 260, crafted; 1953 a wand worn with Engineering 100, which no
--   warrior wields; 1954 a chest that binds, made with Leatherworking 100;
--   1955 one that binds, made with 230; 1956 gloves from a quest that asks for
--   Leatherworking 100; 1957 legs at the auction house alone, last seen 12 days ago
-- Returns the SkillData.lua of it. Call it after Fake.All. Not undone.
function Fake.Professions()
    ITEMS[1951] = { "Angler Hat", 2, 0, "INVTYPE_HEAD", 4, 1, 1 }
    ITEMS[1952] = { "Bright Goggles", 2, 0, "INVTYPE_HEAD", 4, 1, 2 }
    ITEMS[1953] = { "Spark Wand", 2, 0, "INVTYPE_RANGEDRIGHT", 2, 19, 2 }
    ITEMS[1954] = { "Trapper Armor", 3, 15, "INVTYPE_CHEST", 4, 3, 1 }
    ITEMS[1955] = { "Master Pauldrons", 3, 15, "INVTYPE_SHOULDER", 4, 3, 1 }
    ITEMS[1956] = { "Tanner Gloves", 3, 15, "INVTYPE_HAND", 4, 3, 1 }
    ITEMS[1957] = { "Rare Leggings", 3, 20, "INVTYPE_LEGS", 4, 3, 2 }
    for id = 1951, 1957 do
        table.insert(ALL_IDS, #ALL_IDS, id)
        SCORE[id] = 70
        Fake.asksSkill[id] = id <= 1953 or nil
    end
    QUESTS[541] = { "Rare Fish", 1, 60, 0, 0, 701 }
    QUESTS[542] = { "Hides", 14, 16, 0, 0, 701, { 165, 100 } }
    REWARDS[1951], REWARDS[1956] = { 541 }, { 542 }
    RECIPES[3021], RECIPES[3022] = { 202, 1952, 260 }, { 202, 1953, 100 }
    RECIPES[3023], RECIPES[3024] = { 165, 1954, 100 }, { 165, 1955, 230 }
    PRICES["1957"] = { 30000, 12 }
    Auctionator.Database.db["1957"] = { m = 30000, age = 12, a = { ["19000"] = 3, ["19001"] = 5 } }
    return { [1951] = { 356, 1 }, [1952] = { 202, 260 }, [1953] = { 202, 100 } }
end

-- Adds what a twink of 19's second trinket is about: the Minor Recombobulator (item 4381, no score, Engineering
-- 140), crafted (3025) or at the auction house, and a quest's trinket with a small score (1958). Not undone.
function Fake.Trinket()
    ITEMS[4381] = { "Minor Recombobulator", 2, 0, "INVTYPE_TRINKET", 4, 0, 2, 28 }
    ITEMS[1958] = { "Small Spyglass", 2, 18, "INVTYPE_TRINKET", 4, 0, 1 }
    for _, id in ipairs({ 1958, 4381 }) do table.insert(ALL_IDS, #ALL_IDS, id) end
    SCORE[1958] = 0.6
    QUESTS[543] = { "Look Far", 18, 20, 0, 0, 701 }
    REWARDS[1958] = { 543 }
    RECIPES[3025] = { 202, 4381, 140 }
    Fake.asksSkill[4381] = true
    PRICES["4381"] = { 5000, 0 }
    Auctionator.Database.db["4381"] = { m = 5000, age = 0, a = { ["19000"] = 3, ["19001"] = 5 } }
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

-- Drops item `id` from what the game has loaded, as the client does with
-- those it hasn't shown for a while.
function Fake.Drop(id)
    unloaded[id] = true
end

-- Puts the items that load back as they were before the first run, and
-- forgets SkillUp's listeners and QuestieDB's GetLibQuestieDB (a session
-- that wants it asks Fake.Questie(6) again).
function Fake.Unload()
    unloaded = { [1306] = true, [1207] = true }
    scoreLoading = { [1009] = true }
    loads = {}
    Fake.craftingListeners = {}
    GetLibQuestieDB = nil
end

return Fake
