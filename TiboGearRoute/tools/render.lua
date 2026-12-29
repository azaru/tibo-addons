-- Development tool, not part of the addon: draws the window for the render
-- tool (tools/render.sh at the repository root), in the small fixed world of
-- tools/fakes.lua: the window in each view, resized to its smallest size and
-- to a larger one, with a chip's pop-up open (then
-- the longer pop-ups alone), with More's line (one of its filters changed,
-- for its count) and its slots' pop-up, with
-- the bar folded away, the auction house's tab in both views, then with the route settings docked beside it, each
-- section open in turn. Loads TiboKit and the addon
-- against TiboRoleBind's game mock (the top of its tools/preview.lua) and its
-- render engine (TiboRoleBind/tools/draw.lua).
-- Usage (from TiboGearRoute/, needs LuaJIT or Lua 5.1):
--   luajit tools/render.lua <outDir> [locale] [theme]
-- Writes <outDir>/TiboGearRoute/*.svg and index.part.html.
-- License: GPL-3.0-or-later.

local OUT = assert(arg[1], "usage: luajit tools/render.lua <outDir> [locale] [theme]")
local LOCALE, THEME = arg[2] or "enUS", arg[3] or "dark"

local function Read(path)
    local file = assert(io.open(path))
    local text = file:read("*a")
    file:close()
    return text
end

-- The mock is the part of the preview tool before it loads TiboKit and TiboRoleBind.
local preview = Read("../TiboRoleBind/tools/preview.lua")
local cut = assert(preview:find("\n-- TiboKit first", 1, true), "mock marker not found in preview.lua")
arg = { [0] = "render", OUT, LOCALE, "WARRIOR" } -- (the mock reads its locale and class from arg)
assert(loadstring(preview:sub(1, cut), "=mock"))()
local Fake = dofile("tools/fakes.lua")
Fake.All()
local Draw = dofile("../TiboRoleBind/tools/draw.lua").Setup({ out = OUT .. "/TiboGearRoute", addon = "TiboGearRoute",
    locale = LOCALE })

-- What tools/ui_smoke.lua gives the minimap button and item links.
Minimap = CreateFrame("Frame", "Minimap")
Minimap._w, Minimap._h = 140, 140
Minimap.GetCenter = function() return 1200, 650 end
GetCursorPosition = function() return 1150, 600 end
IsModifiedClick = function() return true end
IsShiftKeyDown = function() return false end
ChatEdit_InsertLink = function() end

-- Runs the frames' OnUpdate scripts until none is left (the route is worked
-- out and the window has faded in), as tools/ui_smoke.lua does.
local function Pump()
    local all = PREVIEW_MOCK.all
    for _ = 1, 20000 do
        local ran = false
        for index = 1, #all do
            local w = all[index]
            if w._frame and w._scripts.OnUpdate then
                ran = true
                w._scripts.OnUpdate(w, 0.05)
            end
        end
        if not ran and not Fake.Busy() then return end
        Fake.Advance(0.05, Draw.Fire)
    end
end

-- TiboKit and TiboHub, then the addon, as the game loads them.
local kit, ns = {}, {}
for line in io.lines("../TiboKit/TiboKit.toc") do
    if line:match("%.lua$") then assert(loadfile("../TiboKit/" .. (line:gsub("\\", "/"))))("TiboKit", kit) end
end
for line in io.lines("../TiboHub/TiboHub.toc") do
    if line:match("%.lua$") then assert(loadfile("../TiboHub/" .. (line:gsub("\\", "/"))))("TiboHub", {}) end
end
Draw.Theme(THEME)
for line in io.lines("TiboGearRoute.toc") do
    if line:match("%.lua$") then assert(loadfile((line:gsub("\\", "/"))))("TiboGearRoute", ns) end
end
Draw.Fire("ADDON_LOADED", "TiboKit")
Draw.Fire("ADDON_LOADED", "TiboGearRoute")
Draw.Fire("PLAYER_LOGIN")
ns.db.auction, ns.db.vendors = true, true
ns.db.panelOpen = false

local function Shot(file, window, tab, roots)
    Pump()
    Draw.Settle()
    if Fake.errors[1] or ns.db.uiError or ns.Core.status == "error" then
        error(("render: %s"):format(tostring(Fake.errors[1] or ns.db.uiError or ns.Core.error)))
    end
    Draw.Render(file, { window = window, tab = tab, roots = roots, scale = 1 })
end

-- The window, in each view.
SlashCmdList.TIBOGEARROUTE("")
Pump()
local frame = ns.UI.Frame()
for _, view in ipairs({ "level", "slot", "source", "dungeon" }) do
    ns.db.view = view
    ns.UI.Update()
    Shot("window-" .. view, "Window (/tgr)", "View: " .. view, { frame })
end
ns.db.view = "level"
ns.UI.Update()

Draw.Tour(frame, "window", "Window (/tgr)")

-- The window at its smallest size and at a larger one, dragged by the kit's
-- grip as tools/ui_smoke.lua drags it, then at its default size again.
frame._scripts.OnShow(frame) -- (the mock's Show runs no OnShow, which the kit lays the window out in)
frame.GetLeft, frame.GetTop = function() return 100 end, function() return 700 end -- (the mock places nothing)
for _, size in ipairs({ { 544, 460 }, { 900, 700 } }) do
    frame.grip._scripts.OnMouseDown(frame.grip, "LeftButton")
    frame:SetSize(size[1], size[2])
    frame._scripts.OnSizeChanged(frame, size[1], size[2])
    frame.grip._scripts.OnMouseUp(frame.grip, "LeftButton")
    Shot(("window-%dx%d"):format(size[1], size[2]), "Window (/tgr)", ("Resized to %d by %d"):format(size[1], size[2]),
        { frame })
end
frame.grip._scripts.OnDoubleClick(frame.grip, "LeftButton")
frame.GetLeft, frame.GetTop = nil, nil

-- Both specs at once, in one route by their mean: the specs' line of the bar.
ns.db.multiSpec, ns.db.specMix = true, "average"
for _, line in ipairs(ns.Core.Lines()) do ns.Core.SelectLine(line.key, true) end
ns.Core.Refresh()
Shot("window-average", "Window (/tgr)", "Both specs, one route by their mean", { frame })
ns.db.multiSpec, ns.db.specMix = false, "each"
ns.Core.SelectLine(ns.Core.Lines()[1].key, true)
ns.Core.Refresh()
Pump()

-- The bar: a chip's pop-up open, over the window once, then each of the
-- longer ones alone; More's line with its slots' pop-up; the bar folded away.
local function Click(f)
    f._scripts.OnClick(f, "LeftButton")
    Pump()
end
for _, chip in ipairs(frame.bar.sources) do
    if chip.kind == "quest" then
        Click(chip.chevron)
        Shot("bar-popup", "Window (/tgr)", "Pop-up open over the window", { frame })
        Click(chip.chevron)
    end
end
for _, chip in ipairs(frame.bar.sources) do
    if chip.kind == "quest" or chip.kind == "dungeon" or chip.kind == "craft" or chip.kind == "auction" then
        Click(chip.chevron)
        Shot("bar-popup-" .. chip.kind, "Chip pop-up", chip.kind, { chip.popup })
        Click(chip.chevron)
    end
end
-- (More's line with one of its filters changed, for the count after More's
-- name; only the bar is drawn again, the route stays the defaults')
ns.db.maxQuality = 3
Click(frame.bar.more)
Shot("bar-more", "Window (/tgr)", "More's line open", { frame })
ns.db.maxQuality = ns.Core.DEFAULTS.maxQuality
ns.UI.UpdateSettings()
Click(frame.bar.slots)
Shot("bar-popup-slots", "Chip pop-up", "slots", { frame.bar.slots.popup })
Click(frame.bar.slots)
Click(frame.bar.more)
Click(frame.filters)
Shot("bar-folded", "Window (/tgr)", "Filters folded away", { frame })
Click(frame.filters)

-- With its route settings, each section open (tools/ui_smoke.lua's list).
ns.Settings.Show()
local panel
for _, w in ipairs(PREVIEW_MOCK.all) do
    if w._frame and w._parent == frame and w.close and w.scroll then panel = w end
end
assert(panel, "no settings panel")
for _, key in ipairs({ "addons", "swapping", "display" }) do
    ns.db.settingsOpen = key
    ns.Settings.Update()
    Shot("settings-" .. key, "Window with its route settings", "Section open: " .. key, { frame, panel })
end

panel:Hide()

-- The auction house's tab, both views, in a stand-in of the game's window.
do
    local house = CreateFrame("Frame", "AuctionHouseFrame", UIParent)
    AuctionHouseFrame = house
    house:SetSize(800, 538)
    house:SetPoint("LEFT", 20, 0)
    local Stub, panel = LibStub, nil
    LibStub = function(name)
        return name == "LibAHTab-1-0" and { DoesIDExist = function() return false end,
            CreateTab = function(_, _, frame) panel = frame end } or Stub and Stub(name)
    end
    Auctionator.API.v1.MultiSearchExact = function() end
    Auctionator.Config = { Options = { REPLICATE_SCAN = "replicate" }, Get = function() return true end }
    Auctionator.State = { FullScanFrameRef = { InitiateScan = function() end },
        IncrementalScanFrameRef = { InitiateScan = function() end } }
    ns.AuctionTab.Attach()
    LibStub = Stub
    panel.GetWidth, panel.GetHeight = function() return 792 end, function() return 489 end
    local db, bags, minGain, Materials = ns.db, Fake.bags[0], ns.db.minGain, ns.Sources.Materials
    -- (the fake SkillUp knows no materials for these recipes)
    ns.Sources.Materials = function() return { { itemID = 9003, count = 4 }, { itemID = 9006, count = 1 } } end
    Fake.level, Fake.bags[0], db.minGain = 22, {}, 1
    db.quests, db.dungeons, db.vendors = false, false, false
    db.chars.Khamul = {} -- (for the list of characters)
    for _, view in ipairs({ "route", "value" }) do
        db.auctionTabView = view
        ns.Core.Stale("render")
        panel:Hide()
        panel:Show()
        panel._scripts.OnShow(panel)
        Pump()
        Shot("auction-" .. view, "Auction house tab", "View: " .. view, { house })
    end
    db.auctionTabBudget = 7
    ns.AuctionTab.Update()
    Shot("auction-budget", "Auction house tab", "View: value, with a budget", { house })
    db.auctionTabBudget = 0
    panel:Hide()
    db.chars.Khamul, ns.Sources.Materials = nil, Materials
    Fake.level, Fake.bags[0], db.minGain, db.auctionTabView = 20, bags, minGain, "route"
    db.quests, db.dungeons, db.vendors = true, true, true
    AuctionHouseFrame, Auctionator.Config, Auctionator.State = nil, nil, nil
    ns.Core.Refresh()
    Pump()
end

-- The account's other characters: one's route looked at, with Buy's pop-up,
-- and what this one is to craft for them. Last, as the
-- fake SkillUp's recipes it adds stay.
do
    local held, db, Materials = Fake.held, ns.db, ns.Sources.Materials
    -- (the fake SkillUp knows no materials for these recipes)
    ns.Sources.Materials = function() return { { itemID = 9003, count = 4 }, { itemID = 9006, count = 1 } } end
    Fake.SkillUp(true, true)
    Fake.CraftCosts()
    Fake.CraftingChanged()
    Fake.level = 21
    db.quests, db.dungeons, db.vendors, db.owned, db.auction = false, false, false, false, false
    ns.Core.Reset()
    Pump()
    db.chars.Khamul = { route = ns.Others.Route(UnitName("player")) }
    db.quests, db.dungeons, db.vendors, db.owned, db.auction = true, true, true, true, true
    Fake.level, Fake.held = 20, { [9003] = 5 }
    ns.Core.Refresh()
    Pump()
    ns.UI.Update()
    -- (a row of the list of what shows, open)
    local function Row(text)
        for _, w in ipairs(PREVIEW_MOCK.all) do
            if w.value and w.mark and w.text and (w.text._text == text or w.text._text:find(text .. " (", 1, true)) then return w end
        end
    end
    Click(frame.what)
    Shot("what", "Window (/tgr)", "The list of what shows, open", { frame, Row(ns.L["Crafts"]):GetParent() })
    -- (with crafts of its own in the route too)
    db.quests, db.dungeons, db.vendors, db.owned, db.auction = false, false, false, false, false
    ns.Core.Refresh()
    Pump()
    Click(Row(ns.L["Crafts"]))
    Shot("crafts", "Window (/tgr)", "Crafts, for this character and the others", { frame })
    Click(frame.shop)
    Shot("crafts-buy", "Window (/tgr)", "Crafts, Buy open", { frame, frame.shop.popup })
    Click(frame.shop)
    ns.Core.Veto(1104, true)
    Click(frame.what)
    Click(Row(ns.L["Vetoed"]))
    Shot("vetoed", "Window (/tgr)", "The vetoed items", { frame })
    ns.Core.Veto(1104, false)
    Click(frame.what)
    Click(Row(ns.L["Route"]))
    db.quests, db.dungeons, db.vendors, db.owned, db.auction = true, true, true, true, true
    ns.Core.Refresh()
    Pump()
    ns.UI.View("Khamul")
    frame.shop._scripts.OnClick(frame.shop, "LeftButton")
    Shot("others-route", "Window (/tgr)", "Another character's route, Buy open", { frame, frame.shop.popup })
    Click(frame.shop.popup.make)
    Shot("others-made", "Window (/tgr)", "Another character's route, its list made", { frame, frame.shop.popup })
    frame.shop._scripts.OnClick(frame.shop, "LeftButton")
    ns.UI.View(nil)
    db.chars.Khamul, Fake.held, ns.Sources.Materials = nil, held, Materials
    ns.Core.Refresh()
    Pump()
end

-- A twink's final set, with its enchants, Buy open and an enchant's tooltip text's line.
do
    Fake.SkillUp(true, true)
    Fake.Enchants()
    Fake.CraftingChanged()
    ns.Core.SetTwink(29)
    ForeverLevelingBiS_API.version = 9 -- (with a PvP build to lean the set by)
    ns.Core.Refresh()
    Pump()
    ns.UI.Update()
    Shot("twink", "Window (/tgr)", "A twink's final set", { frame })
    -- (the alternatives of the first piece and the first enchant that have some, open)
    local function Fold()
        IsModifiedClick = function() return false end
        for _, enchant in ipairs({ false, true }) do
            for _, row in ipairs(frame.rows) do
                if row:IsShown() and row.fold and (row.enchant ~= nil) == enchant then Click(row) break end
            end
        end
    end
    Fold()
    Shot("twink-alternatives", "Window (/tgr)", "A twink's final set, alternatives open", { frame })
    Fold()
    Click(frame.bar.goal)
    for _, w in ipairs(PREVIEW_MOCK.all) do
        if w.value == 29 and w.mark then Shot("twink-goal", "Window (/tgr)", "The goal's list, open", { frame, w:GetParent() }) break end
    end
    Click(frame.bar.goal)
    Click(frame.shop)
    Shot("twink-buy", "Window (/tgr)", "A twink's final set, Buy open", { frame, frame.shop.popup })
    Click(frame.shop)
    ns.Core.SetTwink(nil)
end

Draw.Finish()
