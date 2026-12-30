-- Development tool, not part of the addon: draws TiboQoL's settings window,
-- with General, the flight bar, the PvP alert, the disenchant button, XP
-- and gold, the quest leftovers and the quest types selected, at its base
-- height (540, kept as a size the player saved: on the render screen the
-- kit would make it 702), and with the PvP alert selected at its smallest
-- and tallest heights (400 and 900) and 1100 wide (its page and card
-- wider); and its flight
-- bar for the render tool (tools/render.sh at the repository root), with
-- fixed data: the bar on a flight resumed from the saved
-- variables (to Stormwind, a minute and a half flown of three and a half),
-- on a flight whose time is not known, and as the sample shown while placing
-- it; and the PvP alert's list, after four made-up enemy players, and its
-- big messages, three stacked after two more, and their samples while
-- placing them; the disenchant button with an item chosen; and the XP and
-- gold window, with its page in the settings window, on a session of an
-- hour and 23 minutes; and the undercut panel: a bait price and a
-- vendor paying more, a price chosen, the cheapest the player's own, and a long random suffix;
-- and the quest leftovers window with all four groups, against a small
-- TiboHub of made-up quests, and the same window without TiboHub; and the
-- quest types window with every group (a quest whose reward is in a gear
-- plan among them), and without dungeon data; and the rested XP window with
-- four made-up characters, at its own size and at one the player gave it.
-- Loads TiboKit and the addon against TiboRoleBind's game mock
-- (the top of its tools/preview.lua) and its render engine
-- (TiboRoleBind/tools/draw.lua).
-- Usage (from the addon's folder, needs LuaJIT or Lua 5.1):
--   luajit tools/render.lua <outDir> [locale] [theme]
-- Writes <outDir>/TiboQoL/*.svg and index.part.html.
-- License: GPL-3.0-or-later.

local OUT = assert(arg[1], "usage: luajit tools/render.lua <outDir> [locale] [theme]")
local LOCALE, THEME = arg[2] or "enUS", arg[3] or "dark"

local function Read(path)
    local file = assert(io.open(path, "rb"))
    local text = file:read("*a")
    file:close()
    return text
end

-- The mock is the part of the preview tool before it loads TiboKit and TiboRoleBind.
local preview = Read("../TiboRoleBind/tools/preview.lua")
local cut = assert(preview:find("\n-- TiboKit first", 1, true), "mock marker not found in preview.lua")
arg = { [0] = "render", OUT, LOCALE } -- (the mock reads its locale from arg)
assert(loadstring(preview:sub(1, cut), "=mock"))()
local FakeFeatures = dofile("tools/fake_hub.lua")
local Draw = dofile("../TiboRoleBind/tools/draw.lua").Setup({ out = OUT .. "/TiboQoL", addon = "TiboQoL",
    locale = LOCALE })

-- A fixed clock, on a taxi, and the minimap the button sits on.
local NOW, clock = 1764000000, 5000
time = function() return NOW + math.floor(clock - 5000) end
GetTime = function() return clock end
geterrorhandler = function() return function(message) error(message, 0) end end
hooksecurefunc = function() end
UnitOnTaxi = function() return true end
Minimap = CreateFrame("Frame", "Minimap")
Minimap:SetSize(140, 140)
-- The enemy players the PvP alert sees, by nameplate token.
local units = {}
UnitIsPlayer = function(unit) return unit == "player" or units[unit] ~= nil end
UnitIsEnemy = function(_, unit) return units[unit] ~= nil end
UnitLevel = function(unit) return units[unit] and units[unit][3] or 60 end
UnitClass = function(unit)
    if units[unit] then return units[unit][2], units[unit][4] end
    return "Rogue", "ROGUE"
end
UnitGUID = function(unit) return units[unit] and "Player-" .. units[unit][1] end
local PlayerName = UnitName
UnitName = function(unit) return units[unit] and units[unit][1] or PlayerName(unit) end
IsInInstance = function() return false, "none" end
C_CVar = { GetCVar = function() return "1" end }
RAID_CLASS_COLORS = { ROGUE = { r = 1, g = 0.96, b = 0.41 }, MAGE = { r = 0.25, g = 0.78, b = 0.92 },
    WARRIOR = { r = 0.78, g = 0.61, b = 0.43 }, PRIEST = { r = 1, g = 1, b = 1 },
    HUNTER = { r = 0.67, g = 0.83, b = 0.45 }, WARLOCK = { r = 0.53, g = 0.53, b = 0.93 } }

local kit, ns = {}, {}
for line in io.lines("../TiboKit/TiboKit.toc") do
    if line:match("%.lua$") then assert(loadfile("../TiboKit/" .. (line:gsub("\\", "/"))))("TiboKit", kit) end
end
Draw.Theme(THEME)
for line in io.lines("TiboQoL.toc") do
    if line:match("%.lua$") then assert(loadfile((line:gsub("\\", "/"))))("TiboQoL", ns) end
end
local L = ns.L

-- A flight saved 90 seconds before, of 210.
TiboQoLCharDB = { flight = { destination = "Stormwind, Elwynn", total = 210, start = NOW - 90 } }
Draw.Fire("ADDON_LOADED", "TiboKit")
Draw.Fire("ADDON_LOADED", "TiboQoL")
Draw.Fire("PLAYER_LOGIN")
Draw.Fire("PLAYER_ENTERING_WORLD")
local bar = ns.modules[1].bar

local function Bar(file, tab)
    Draw.Pump()
    Draw.Settle()
    Draw.Render(file, { window = L["Flight bar"], tab = tab, roots = { bar }, zoom = 2, free = true })
end
Bar("bar", "In flight, drawn twice as big")

-- A flight whose legs are not all in the table: the time flown, no fill.
TiboQoLCharDB.flight = nil
ns.SetEnabled(ns.modules[1], false)
ns.SetEnabled(ns.modules[1], true)
TiboQoLCharDB.flight = { destination = "Nowhere, Nowhere", start = NOW - 65 }
Draw.Fire("PLAYER_ENTERING_WORLD")
Bar("bar-unknown", "A flight of unknown time, drawn twice as big")

-- The window, one picture per entry selected in its list, at its base
-- height: the size a player would have saved with its grip.
ns.SetEnabled(ns.modules[1], false)
ns.SetEnabled(ns.modules[1], true)
TiboKitDB = TiboKitDB or {}
TiboKitDB.sizes = { TiboQoLFrame = { 720, 540 } }
SlashCmdList.TIBO("qol")
local function Window(file, key, tab)
    local row = TiboQoLFrame.generalRow
    for _, each in ipairs(TiboQoLFrame.rows) do
        if each.key == key then row = each end
    end
    row._scripts.OnClick(row)
    Draw.Pump()
    Draw.Settle()
    Draw.Render(file, { window = L["Quality of life"] .. " (/tibo qol)", tab = tab, roots = { TiboQoLFrame },
        scale = 1 })
end
Window("settings-general", "general", L["General"])
Window("settings-pvp-alert", "pvpAlert", L["PvP alert"])
Window("settings-flight-bar", "flightBar", L["Flight bar"])
Window("settings-disenchant", "disenchant", L["Disenchant button"])
Window("settings-xp-gold", "xpGold", L["XP and gold"])
Window("settings-rested", "rested", L["Rested XP"])
Window("settings-quest-items", "questItems", L["Quest leftovers"])
Window("settings-quest-types", "questTypes", L["Quest types"])
-- Its smallest and tallest heights, the PvP alert's page longest of all,
-- and wider than its base: the list as it was, the page and its card wider.
for _, height in ipairs({ 400, 900 }) do
    TiboKitDB.sizes.TiboQoLFrame = { 720, height }
    TiboQoLFrame:Fit()
    Window("settings-pvp-alert-" .. height, "pvpAlert", L["PvP alert"] .. (", %d high"):format(height))
end
TiboKitDB.sizes.TiboQoLFrame = { 1100, 540 }
TiboQoLFrame:Fit()
Window("settings-pvp-alert-wide", "pvpAlert", L["PvP alert"] .. ", 1100 wide")
TiboKitDB.sizes.TiboQoLFrame = { 720, 540 }
TiboQoLFrame:Fit()
-- The bar being placed (its sample, not flying).
for _, w in ipairs(PREVIEW_MOCK.all) do
    if w._kind == "Button" and w.tipTitle == L["Place the bar"] and w._scripts.OnClick then
        w._scripts.OnClick(w)
    end
end
Bar("bar-sample", "Being placed, drawn twice as big")

-- The PvP alert: four enemies seen, the last a moment ago.
local pvp
for _, module in ipairs(ns.modules) do
    if module.key == "pvpAlert" then pvp = module end
end
for index, enemy in ipairs({ { "Brightwing", "Priest", 60, "PRIEST" }, { "Coldmoor", "Mage", 57, "MAGE" },
        { "Dunstan", "Warrior", -1, "WARRIOR" }, { "Zedrik", "Rogue", 58, "ROGUE" } }) do
    units["nameplate" .. index] = enemy
    Draw.Fire("NAME_PLATE_UNIT_ADDED", "nameplate" .. index)
    clock = clock + 40
end
clock = clock - 39
Draw.Pump(2)
Draw.Settle()
Draw.Render("pvp-list", { window = L["PvP alert"], tab = "List of enemies seen", roots = { pvp.list }, zoom = 2,
    free = true })
-- Two more a moment apart: three big messages, the newest on top.
for index, enemy in ipairs({ { "Ashveil", "Warlock", 59, "WARLOCK" }, { "Thornwick", "Hunter", 60, "HUNTER" } }) do
    units["nameplate" .. (4 + index)] = enemy
    Draw.Fire("NAME_PLATE_UNIT_ADDED", "nameplate" .. (4 + index))
    clock = clock + 0.5
end
Draw.Pump()
Draw.Settle()
Draw.Render("pvp-message", { window = L["PvP alert"], tab = "Big messages, three at once", roots = { pvp.message },
    free = true })
-- Placing them: the samples on their faint fill.
for _, w in ipairs(PREVIEW_MOCK.all) do
    if w._kind == "Button" and w.tipTitle == L["Place the messages"] and w._scripts.OnClick then
        w._scripts.OnClick(w)
    end
end
Draw.Pump()
Draw.Settle()
Draw.Render("pvp-message-place", { window = L["PvP alert"], tab = "Big messages, being placed", roots = { pvp.message },
    free = true })

-- The disenchant button: an item chosen, three copies of it in the bags.
local disenchant
for _, module in ipairs(ns.modules) do
    if module.key == "disenchant" then disenchant = module end
end
local bags = { [0] = { 7, 100, 100 }, [1] = { 100 } }
C_Container = {
    GetContainerNumSlots = function(bag) return bags[bag] and 4 or 0 end,
    GetContainerItemID = function(bag, slot) return bags[bag] and bags[bag][slot] end,
}
C_SpellBook.FindSpellBookSlotForSpell = function() return 1 end
TiboQoLCharDB.disenchant = 100
Draw.Fire("BAG_UPDATE_DELAYED")
Draw.Pump()
Draw.Settle()
Draw.Render("disenchant", { window = L["Disenchant button"], tab = "Three copies left, drawn twice as big",
    roots = { disenchant.button }, zoom = 2, free = true })

-- The XP and gold window: a session of an hour and 23 minutes at level 42.
local meter
for _, module in ipairs(ns.modules) do
    if module.key == "xpGold" then meter = module end
end
UnitLevel = function() return 42 end
UnitXP = function() return 61200 end
UnitXPMax = function() return 98000 end
ns.SetEnabled(meter, false)
TiboQoLCharDB.xpGold = { start = time() - 4980, xp = 38250, gold = 127450 }
ns.SetEnabled(meter, true)
Draw.Pump()
Draw.Settle()
Draw.Render("xp-gold", { window = L["XP and gold"], tab = "A session of 1 h 23 min, drawn twice as big",
    roots = { meter.window }, zoom = 2, free = true })

-- The undercut panel: a price far under the next one, and the price in the
-- game's box under a vendor's.
local undercut
for _, module in ipairs(ns.modules) do
    if module.key == "undercut" then undercut = module end
end
AuctionHouseFrame = CreateFrame("Frame", "AuctionHouseFrame", UIParent)
AuctionHouseFrame:SetSize(800, 538)
AuctionHouseFrame:SetPoint("LEFT", 20, 0)
local sell = CreateFrame("Frame", nil, AuctionHouseFrame)
sell.item = { IsValid = function() return true end }
sell.GetItem = function(self) return self.item end
sell.PriceInput = { GetAmount = function() return 1150 end }
AuctionHouseFrame.CommoditiesSellFrame = sell
AuctionHouseFrame.ItemSellFrame = CreateFrame("Frame", nil, AuctionHouseFrame)
AuctionHouseFrame.ItemSellFrame:Hide()
C_Item = C_Item or {}
C_Item.GetItemID = function() return 100 end
C_Item.GetItemLink = function() return "item:100" end
C_Item.GetItemInfo = function() return "Thing", nil, 1, 1, 1, "", "", 1, "", 1, 1500 end
local offers = { { unitPrice = 1150 }, { unitPrice = 12340 } }
C_AuctionHouse = {
    GetNumCommoditySearchResults = function() return #offers end,
    GetCommoditySearchResultInfo = function(_, index) return offers[index] end,
}
TiboQoLDB.modules.undercut.amount = 150
Draw.Fire("ADDON_LOADED", "Blizzard_AuctionHouseUI")
local function Undercut(file, tab)
    Draw.Fire("COMMODITY_SEARCH_RESULTS_UPDATED", 100)
    Draw.Pump()
    Draw.Settle()
    Draw.Render(file, { window = L["Undercut"], tab = tab, roots = { undercut.panel }, zoom = 2, free = true })
end
Undercut("undercut-bait", "A bait price, and a vendor paying more, drawn twice as big")
offers = { { unitPrice = 123400 }, { unitPrice = 125000 } }
sell.PriceInput.GetAmount = function() return 117230 end
Undercut("undercut", "The percentage chosen, drawn twice as big")
offers = { { unitPrice = 123400, containsOwnerItem = true } }
Undercut("undercut-yours", "The cheapest is the player's, drawn twice as big")
offers = { { unitPrice = 8000 }, { unitPrice = 16767 } }
C_Item.GetItemNameByID = function(item) return item == 100 and "Lupine Vest" or "Lupine Vest of Nature Protection" end
Undercut("undercut-suffix", "An item with a long random suffix, drawn twice as big")
C_Item.GetItemNameByID = nil

-- The quest leftovers window: every group, against a small TiboHub.
local questItems
for _, module in ipairs(ns.modules) do
    if module.key == "questItems" then questItems = module end
end
local slots = { [0] = { 2001, 2002, 2003, 2004 }, [1] = { 2005, 2006, 2007, 2008 } }
local counts = { [2001] = 4, [2004] = 12 }
C_Container = {
    GetContainerNumSlots = function(bag) return slots[bag] and 4 or 0 end,
    GetContainerItemID = function(bag, slot) return slots[bag] and slots[bag][slot] end,
    GetContainerItemInfo = function(bag, slot)
        local id = slots[bag] and slots[bag][slot]
        return id and { stackCount = counts[id] or 1, isLocked = false, quality = 1, iconFileID = id }
    end,
}
local names = { [2001] = "Gnoll Paw", [2002] = "Sealed Letter to the Magistrate",
    [2003] = "Ironforge Mining Pick", [2004] = "Scorpid Stinger", [2005] = "Torn Journal Page",
    [2006] = "Rusty Strongbox Key", [2007] = "Unmarked Vial", [2008] = "Whelp Egg Shard" }
C_Item.GetItemInfo = function(id) return names[id], nil, 1, 1, 1, "", "", 1, "", 1, 0 end
C_Item.GetItemInfoInstant = function(id) return id, "", "", "", 1, 12, 0 end
C_Item.GetItemSpell = function() return nil end
local done = { [1] = true, [2] = true, [3] = true, [5] = true }
C_QuestLog = { IsQuestFlaggedCompleted = function(quest) return done[quest] or false end,
    IsOnQuest = function() return false end }
UnitRace = function() return "Human", "Human", 1 end
UnitClass = function() return "Rogue", "ROGUE", 4 end
local uses = { [2001] = { 1 }, [2002] = { 2, 3 }, [2003] = { 4 }, [2004] = { 5 }, [2005] = { 6, 7 },
    [2006] = { 8 } }
local quests = { { name = "Gnolls in the Fields" }, { name = "A Letter Home" }, { name = "The Magistrate's Reply" },
    { name = "The Lost Pick", classes = 8 }, { name = "Stingers Again", repeatable = true },
    { name = "The Torn Journal" }, { name = "The Journal's End" }, { name = "The Strongbox" } }
TiboHub = {
    Items = { Available = function() return true end, TeachesSpell = function() return nil end,
        QuestUsesComplete = function() return true end,
        QuestUses = function(id)
            local list = {}
            for _, quest in ipairs(uses[id] or {}) do
                list[#list + 1] = { quest = quest, role = (id == 2005 and quest == 6) and "starts" or "objective" }
            end
            return list[1] and list or nil
        end },
    Quests = { Available = function() return true end, Get = function(quest) return quests[quest] end,
        Rewarding = function(id) return id == 2006 and { 8 } or nil end,
        RaceMask = function(race) return 2 ^ (race - 1) end,
        MaskAllows = function(mask, value) return not mask or mask == 0 or mask % (2 * value) >= value end },
}
FakeFeatures(TiboHub)
local function QuestItems(file, tab)
    questItems.Command()
    Draw.Pump()
    Draw.Settle()
    Draw.Render(file, { window = L["Quest leftovers"] .. " (/tibo qol items)", tab = tab,
        roots = { questItems.window }, scale = 1 })
end
QuestItems("quest-items", "Every group")
TiboHub = nil
QuestItems("quest-items-missing", "Without TiboHub")

-- The quest types window: every group, against a small TiboHub; then
-- without its dungeon data. (The confirmation is the game's dialog box,
-- which the render does not draw.)
local questTypes
for _, module in ipairs(ns.modules) do
    if module.key == "questTypes" then questTypes = module end
end
local log = {}
for _, quest in ipairs({ { 0, "Westfall" }, { 301, "The Defias Brotherhood", 18 }, { 302, "Attunement to the Core", 60 },
        { 303, "Red Silk Bandanas", 16 }, { 304, "A Side Errand", 15 }, { 305, "The Shieldsmith", 20 },
        { 306, "Elixir of Fortitude", 22 }, { 307, "Westfall Stew", 14 }, { 308, "The Killing Fields", 18 },
        { 309, "Wanted: Gath'Ilzogg", 20 }, { 310, "Hallow's Eve Treats", 12 }, { 311, "Fortune Awaits", 14 } }) do
    log[#log + 1] = quest[1] == 0 and { title = quest[2], isHeader = true }
        or { questID = quest[1], title = quest[2], level = quest[3] }
end
local questTags, questKinds = { [309] = 1 }, { [305] = "class", [306] = "profession", [310] = "event" }
C_QuestLog = { GetNumQuestLogEntries = function() return #log end, GetInfo = function(i) return log[i] end,
    GetQuestTagInfo = function(id) return questTags[id] and { tagID = questTags[id] } end,
    IsComplete = function(id) return id == 308 end }
GetNumQuestLogChoices = function(id) return id == 309 and 1 or 0 end
GetQuestLogChoiceInfo = function() return "Reward", 1, 1, 1, true, 6001 end
local dungeonsOn = true
TiboHub = {
    Quests = { Available = function() return true end,
        Get = function(quest) return quest == 312 and { name = "Fortune's Second Card" } or nil end,
        Sort = function(quest) return 12, questKinds[quest] end,
        Followups = function(quest) return quest == 307 and { 312 } or nil end },
    Dungeons = { Available = function() return dungeonsOn end, Status = function() return { name = "Dungeon Journal" } end,
        QuestIndex = function()
            return { dungeon = { [301] = "The Deadmines" }, raid = { [302] = "Molten Core" }, hidden = {},
                leadsTo = { [303] = { { quest = 301, name = "The Defias Brotherhood", dungeon = "The Deadmines" } },
                    [304] = { { quest = 301, name = "The Defias Brotherhood", dungeon = "The Deadmines", optional = true } } } }
        end },
    Scores = { Gain = function(item) return item == 6001 and 4.2 or nil end },
    GearPlan = { Quest = function(quest)
        return quest == 301 and { { character = "Aldric", item = 6002, level = 20 } } or {}
    end },
}
FakeFeatures(TiboHub)
TiboQoLCharDB.questTypesKeep = { [311] = true }
local function QuestTypes(file, tab)
    questTypes.Command()
    Draw.Pump()
    Draw.Settle()
    Draw.Render(file, { window = L["Quest types"] .. " (/tibo qol quests)", tab = tab,
        roots = { questTypes.window }, scale = 1 })
end
QuestTypes("quest-types", "Every group")
dungeonsOn = false
QuestTypes("quest-types-no-dungeons", "Without dungeon data")

SlashCmdList.TIBO("qol")
Draw.Tour(TiboQoLFrame, "window", "Settings window (/tibo qol)")
TiboQoLFrame:Hide()

-- The rested XP window: this character at the top level, and three alts on
-- the same realm and faction (made up), one resting with its Well Rested
-- rank read, one away, one never scanned; the rank set by hand for the
-- others.
local rested
for _, module in ipairs(ns.modules) do
    if module.key == "rested" then rested = module end
end
UnitLevel = function() return 60 end
RAID_CLASS_COLORS.PALADIN = { colorStr = "fff48cba" }
RAID_CLASS_COLORS.ROGUE.colorStr, RAID_CLASS_COLORS.WARRIOR.colorStr = "fffff468", "ffc69b6d"
local saved = ns.Settings("rested")
saved.wellRested = 2
saved.characters = { ["Realm-Alliance"] = {
    Brightwing = { class = "PALADIN", wellRested = 5,
        rested = { xp = 21000, bar = 48000, level = 34, resting = true, at = time() - 30 * 3600 } },
    Coldmoor = { class = "ROGUE",
        rested = { xp = 4000, bar = 98000, level = 52, resting = false, at = time() - 50 * 3600 } },
    Dunstan = { class = "WARRIOR" },
} }
local function Rested(file, tab)
    rested.Command()
    Draw.Pump()
    Draw.Settle()
    Draw.Render(file, { window = L["Rested XP"] .. " (/tibo rested)", tab = tab, roots = { rested.window }, scale = 1 })
end
Rested("rested", "As tall as its lines")
-- Narrower, with room for these lines, and two of them in view, the rest
-- scrolled.
TiboKitDB.sizes.TiboQoLRestedFrame = { 900, TiboKit.HEADER + 34 + 32 + 2 * 18 }
Rested("rested-resized", "Resized with its grip to 900 wide, two lines tall")

Draw.Finish()
