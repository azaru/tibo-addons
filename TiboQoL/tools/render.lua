-- Development tool, not part of the addon: draws TiboQoL's settings window,
-- with General, the flight bar, the PvP alert, the disenchant button and
-- XP and gold selected, at its base
-- height (540, kept as a size the player saved: on the render screen the
-- kit would make it 702), and with the PvP alert selected at its smallest
-- and tallest heights (400 and 900); and its flight
-- bar for the render tool (tools/render.sh at the repository root), with
-- fixed data: the bar on a flight resumed from the saved
-- variables (to Stormwind, a minute and a half flown of three and a half),
-- on a flight whose time is not known, and as the sample shown while placing
-- it; and the PvP alert's list, after four made-up enemy players, and its
-- big messages, three stacked after two more, and their samples while
-- placing them; the disenchant button with an item chosen; and the XP and
-- gold window, with its page in the settings window, on a session of an
-- hour and 23 minutes; and the undercut panel: a bait price and a
-- vendor paying more, a price chosen, and the cheapest the player's own.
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
-- Its smallest and tallest heights, the PvP alert's page longest of all.
for _, height in ipairs({ 400, 900 }) do
    TiboKitDB.sizes.TiboQoLFrame = { 720, height }
    TiboQoLFrame:Fit()
    Window("settings-pvp-alert-" .. height, "pvpAlert", L["PvP alert"] .. (", %d high"):format(height))
end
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
    Draw.Fire("COMMODITY_SEARCH_RESULTS_UPDATED")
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

Draw.Finish()
