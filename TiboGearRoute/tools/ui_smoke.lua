-- Development tool, not part of the addon: loads TiboKit and the addon
-- against the widget mock of TiboRoleBind's preview tool and tools/fakes.lua,
-- opens the window and its settings, runs the slash commands, checks the
-- window's old saved place is handed to TiboKit, checks the bar (each
-- chip's pop-up, the Filters button, More's line, both resets, a gone open
-- section), the switch for a character's own settings (its copy apart from
-- the account's, kept when off, defaulted when lacking a key, read only
-- once the name is known), the shopping list (Buy's pop-up, empty and with items, the list
-- Make list makes, the route worked out again after new prices, and "only my
-- last scan" after a full scan), the auction house's tab (its two views, on a stand-in of the library that adds
-- it), crafts' materials in Buy, another
-- character's route and what this one crafts for it (Others.lua) and TiboHub.GearPlan's answers from the kept
-- routes (Hub.lua), the auction house's, the crafting addon's and the scoring addon's state beside a price addon with
-- no ages, recipe sources alone and Pawn alone (`few`), what the price caps leave out (its group,
-- its rows' gold per point and tooltip; a craft's, by its materials, not in
-- Buy's pop-up), the route worked out again when SkillUp says it has
-- loaded, what the levels rule skips (its switch, its group, not in Buy's
-- pop-up), the window's size (its default without one saved, a drag of the
-- kit's grip to the smallest size and a larger one with the list's rows,
-- the bar's lines and the status bar following, every view, list and chip
-- pop-up at both with the settings docked, the size saved and taken by a
-- window made again, a double click back to the default), and fires every
-- script of every frame. Exits non-zero if
-- anything raised an error or a check failed.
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
    Fake.SkillUp(true, true) -- (a SkillUp with RecipeSources and Subscribe)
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

-- TiboKit and TiboHub, then the addon, as the game loads them.
local kit = {}
for line in io.lines("../TiboKit/TiboKit.toc") do
    if line:match("%.lua$") then assert(loadfile("../TiboKit/" .. line))("TiboKit", kit) end
end
for line in io.lines("../TiboHub/TiboHub.toc") do
    if line:match("%.lua$") then assert(loadfile("../TiboHub/" .. line))("TiboHub", {}) end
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

-- Picks `text` in the window's list of what shows.
local function Pick(text)
    local what = ns.UI.Frame().what
    what._scripts.OnClick(what, "LeftButton")
    for _, f in ipairs(frames) do
        if f._shown and f.value and f.mark and f.text and (f.text._text == text or f.text._text:find(text .. " (", 1, true)) then return f._scripts.OnClick(f, "LeftButton") end
    end
    error("not in the list of what shows: " .. text)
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
-- (no size saved: the window opens at its default size)
assert(ns.UI.Frame():GetWidth() == 580 and ns.UI.Frame():GetHeight() == 642
    and not (TiboKitDB.sizes and TiboKitDB.sizes.TiboGearRouteFrame), "the window doesn't open at its default size")

-- Reopened with nothing changed, the window shows the last route; a price
-- scan or a quest turned in while it was closed works it out again.
do
    local runs, refresh = 0, ns.Core.Refresh
    ns.Core.Refresh = function(...) runs = runs + 1 return refresh(...) end
    local function Reopen()
        runs = 0
        ns.UI.Toggle()
        assert(not ns.UI.IsShown(), "the window doesn't close")
        return function() ns.UI.Toggle() Pump() return runs end
    end
    assert(Reopen()() == 0, "reopening with nothing changed works the route out again")
    if Fake.dbUpdates and Fake.dbUpdates[1] then
        local open = Reopen()
        for _, fn in ipairs(Fake.dbUpdates) do fn() end
        Pump()
        assert(open() == 1, "reopening after a price scan doesn't work the route out again")
    end
    local open = Reopen()
    Send("QUEST_TURNED_IN")
    assert(open() == 1, "reopening after a quest turned in doesn't work the route out again")
    assert(Reopen()() == 0, "reopening after that run works the route out again")
    ns.Core.Refresh = refresh
end
Check("reopening")

---------------------------------------------------------------- every view and section

for _, view in ipairs({ "level", "slot", "source", "dungeon" }) do
    for _, range in ipairs({ "all", "now", "soon" }) do
        ns.db.view, ns.db.range = view, range
        ns.UI.Update()
        Check(("view %s, %s"):format(view, range))
    end
end
local SECTIONS = { "addons", "swapping", "display", "look", "" }
for _, key in ipairs(SECTIONS) do
    ns.db.settingsOpen = key
    ns.Settings.Update()
    Check("settings section " .. key)
end
-- (an open section an older version saved, gone since: Swapping opens)
ns.db.settingsOpen = "quests"
ns.Settings.Update()
Check("settings section quests, gone")
assert(ns.db.settingsOpen == "swapping", "an open section that is gone doesn't fall back to Swapping")

---------------------------------------------------------------- the bar and the resets

local frame, DEFAULTS = ns.UI.Frame(), ns.Core.DEFAULTS
local bar = frame.bar
local function Click(f)
    f._scripts.OnClick(f, "LeftButton")
    Pump(400)
    Check("a click")
end

-- Every setting is the bar's (UI.FILTERS), the settings panel's
-- (Settings.KEYS) or where things were left, the specs' or the panel's own:
-- one of them, and never two.
local LEFT = { view = true, folded = true, settingsOpen = true, panelOpen = true, minimapAngle = true,
    filtersFolded = true, advancedOpen = true, multiSpec = true, specMix = true,
    auctionTabView = true, auctionTabOrder = true, auctionTabMaxPrice = true,
    auctionTabMinGain = true, auctionTabBudget = true }
local owner = {}
for _, key in ipairs(ns.UI.FILTERS) do
    assert(not owner[key] and not LEFT[key] and DEFAULTS[key] ~= nil, "bar filter " .. key)
    owner[key] = "bar"
end
for _, key in ipairs(ns.Settings.KEYS) do
    assert(not owner[key] and not LEFT[key] and DEFAULTS[key] ~= nil, "setting " .. key)
    owner[key] = "settings"
end
for key in pairs(DEFAULTS) do assert(owner[key] or LEFT[key], key .. " is in no reset and not left alone") end

-- Each chip's chevron opens its pop-up, which stays open while a tick in it
-- changes its setting, and marks the chevron; a second click closes it.
ns.Core.Defaults(ns.UI.FILTERS)
ns.db.auction, ns.db.vendors = true, true
ns.UI.Update()
for _, chip in ipairs(bar.sources) do
    assert(not chip.chevron.disabled, chip.kind .. ": the chevron is grey with its kind on")
    assert(not chip.chevron.marked, chip.kind .. ": the chevron is marked with its options at their defaults")
    Click(chip.chevron)
    assert(chip.popup:IsShown(), chip.kind .. ": the chevron opens no pop-up")
    local tick
    for _, c in ipairs(chip.popup.form.controls) do
        if not tick and c.key and type(ns.db[c.key]) == "boolean" and c.frame:IsShown() then tick = c end
    end
    assert(tick, chip.kind .. ": no tick in its pop-up")
    local before = ns.db[tick.key]
    Click(tick.frame)
    assert(ns.db[tick.key] == not before, chip.kind .. ": a tick doesn't change " .. tick.key)
    assert(chip.popup:IsShown(), chip.kind .. ": the pop-up closes on a tick")
    assert(chip.chevron.marked, chip.kind .. ": the chevron isn't marked with " .. tick.key .. " off its default")
    assert(bar.reset:IsShown() and frame.filters.dot:IsShown(), chip.kind .. ": no Reset or no dot with a filter changed")
    Click(tick.frame)
    Click(chip.chevron)
    assert(not chip.popup:IsShown(), chip.kind .. ": a second click doesn't close the pop-up")
end
-- (grey with its kind off; the dungeon list counts for dungeon quests too)
for _, chip in ipairs(bar.sources) do
    if chip.kind == "vendor" then
        ns.db.vendors = false
        ns.UI.Update()
        assert(chip.chevron.disabled, "vendor: the chevron isn't grey with vendors off")
        ns.db.vendors = true
    elseif chip.kind == "dungeon" and ns.Sources.DungeonList()[1] then
        ns.db.dungeons = false
        ns.UI.Update()
        assert(not chip.chevron.disabled, "dungeon: the dungeon list is out of reach with dungeon loot off")
        ns.db.dungeons = true
    end
end
ns.UI.Update()

-- A price cap takes what is typed in its box (gold, a decimal comma, coins,
-- rounded to the silver; junk changes nothing, empty is no cap), and its -
-- and + move from a typed price to the steps on either side of it.
for _, chip in ipairs(bar.sources) do
    if chip.kind == "auction" then
        local row, box, minus, plus
        for _, c in ipairs(chip.popup.form.controls) do
            if c.key == "auctionMaxPrice" then row = c.frame end
        end
        for _, f in ipairs(frames) do
            if f._parent == row and f._kind == "EditBox" then box = f end
            if f._parent == row and f.text and f.text:GetText() == "-" then minus = f end
            if f._parent == row and f.text and f.text:GetText() == "+" then plus = f end
        end
        assert(row and box and minus and plus, "auction: no price box or no - and + on the price cap")
        local function Type(text)
            box:SetText(text)
            box:Commit()
            return ns.db.auctionMaxPrice
        end
        assert(Type("1,5") == 1.5 and box:GetText() == ns.L["%dg %ds"]:format(1, 50), "price box: 1,5")
        assert(Type("2g 25s") == 2.25, "price box: coins")
        assert(Type("1o 3p") == 1.03, "price box: Spanish coins")
        assert(Type("0.123") == 0.12, "price box: not rounded to the silver")
        assert(Type("junk") == 0.12 and box:GetText() == ns.L["%ds"]:format(12), "price box: junk changed the price")
        assert(Type("-3") == 0, "price box: below 0")
        assert(Type("1.37") == 1.37, "price box: 1.37")
        Click(plus)
        assert(ns.db.auctionMaxPrice == 1.5, "price cap: + from a typed price")
        Type("1.37")
        Click(minus)
        assert(ns.db.auctionMaxPrice == 1, "price cap: - from a typed price")
        Type("99999")
        Click(plus)
        assert(ns.db.auctionMaxPrice == 99999, "price cap: + past the last step")
        assert(Type("") == 0 and box:GetText() == "0", "price box: empty")
    end
end
ns.UI.Update()

-- The header's Filters button folds the bar away and back.
Click(frame.filters)
assert(ns.db.filtersFolded == true and not bar:IsShown(), "Filters doesn't fold the bar away")
Click(frame.filters)
assert(ns.db.filtersFolded == false and bar:IsShown(), "Filters doesn't bring the bar back")

-- More opens its line; its slots open their pop-up.
Click(bar.more)
assert(ns.db.advancedOpen == true and bar.slots:IsShown() and bar.armor:IsShown(), "More doesn't open its line")
Click(bar.slots)
assert(bar.slots.popup:IsShown(), "Slots opens no pop-up")
Click(bar.more)
assert(ns.db.advancedOpen == false and not bar.slots:IsShown() and not bar.slots.popup:IsShown(), "More doesn't close its line")

-- The bar's Reset puts its filters back and leaves the settings, the
-- grouping and the specs; the settings' Reset to defaults the other way round.
ns.db.vendors, ns.db.slotsOff.HEAD, ns.db.tolerance, ns.db.view, ns.db.multiSpec = false, true, 40, "slot", true
ns.UI.Update()
-- (More's count: slotsOff is the one of its line off its default)
local count = ns.L["More"] .. "  " .. TiboKit.Hex(TiboKit.C_DIFF) .. "1|r"
assert(bar.reset:IsShown() and frame.filters.dot:IsShown() and bar.more.text:GetText() == count,
    "no Reset, dot or More's count with filters changed")
Click(bar.reset)
assert(ns.db.vendors == DEFAULTS.vendors and next(ns.db.slotsOff) == nil, "the bar's Reset leaves a filter")
assert(ns.db.tolerance == 40 and ns.db.view == "slot" and ns.db.multiSpec == true, "the bar's Reset changes a setting")
assert(not bar.reset:IsShown() and not frame.filters.dot:IsShown() and bar.more.text:GetText() == ns.L["More"],
    "Reset, the dot or More's count shows with every filter at its default")
local defaults
for _, f in ipairs(frames) do
    if f.tipTitle == ns.L["Reset to defaults"] then defaults = f end
end
assert(defaults, "no Reset to defaults in the settings")
ns.db.vendors = false
Click(defaults)
assert(ns.db.tolerance == DEFAULTS.tolerance, "the settings' Reset to defaults leaves a setting")
assert(ns.db.vendors == false and ns.db.view == "slot" and ns.db.multiSpec == true, "the settings' Reset to defaults changes a filter")
ns.db.view, ns.db.multiSpec = "level", false
ns.db.auction, ns.db.vendors = true, true
ns.UI.Update()
Check("the bar")

---------------------------------------------------------------- this character's own settings

-- The panel's switch: on, this character's filters and settings are its own
-- copy, started from the account's, which stay as they were; what is left
-- where it was stays the account's. Off, the account's read back; on again,
-- the copy is back. A copy lacking a key gets its default, on the switch
-- and at the next login.
local account = TiboGearRouteDB
local own
for _, f in ipairs(frames) do
    if f.tipTitle == ns.L["This character uses its own settings"] then own = f end
end
assert(own and not ns.Core.Own(), "no switch for this character's own settings, or it starts on")
ns.db.tolerance = 30
Click(own)
assert(ns.Core.Own() and ns.db.tolerance == 30, "own settings don't turn on, or don't start from the account's")
ns.db.tolerance, ns.db.slotsOff.HEAD, ns.db.vendors, ns.db.view = 50, true, false, "slot"
assert(account.tolerance == 30 and account.slotsOff.HEAD == nil and account.vendors == true,
    "own settings write to the account's")
assert(account.view == "slot", "a setting left where it was isn't the account's")
Click(own)
assert(not ns.Core.Own() and ns.db.tolerance == 30 and ns.db.slotsOff.HEAD == nil and ns.db.vendors == true,
    "the account's settings don't read back with own settings off")
Click(own)
assert(ns.db.tolerance == 50 and ns.db.slotsOff.HEAD == true and ns.db.vendors == false,
    "the character's copy isn't back with own settings on again")
-- (the account's away from the defaults: a default read is the copy's)
account.minLast, account.minGain = 7, 9
local copy = account.chars[UnitName("player")].settings
copy.tolerance, copy.minLast = nil, "3"
Click(own)
Click(own)
assert(ns.Core.Own() and ns.db.tolerance == DEFAULTS.tolerance and ns.db.minLast == DEFAULTS.minLast,
    "a copy lacking a key doesn't get its default on the switch")
copy.minGain = nil
-- (the next login: Core's ADDON_LOADED alone, the name not known yet: the
-- account's are read until it is)
local Name = UnitName
UnitName = function() return nil end
for _, f in ipairs(frames) do
    if f._events.ADDON_LOADED and f._events.BANKFRAME_OPENED then f._scripts.OnEvent(f, "ADDON_LOADED", "TiboGearRoute") end
end
assert(not ns.Core.Own() and ns.db.minGain == 9, "own settings without the character's name")
UnitName = Name
assert(ns.Core.Own() and ns.db.minGain == DEFAULTS.minGain and ns.db.slotsOff.HEAD == true,
    "a copy lacking a key doesn't get its default at login")
Click(own)
assert(not ns.Core.Own(), "own settings don't turn off")
account.tolerance, account.minLast, account.minGain = DEFAULTS.tolerance, DEFAULTS.minLast, DEFAULTS.minGain
account.view = "level"
ns.UI.Update()
Check("own settings")

---------------------------------------------------------------- the shopping list

-- With Auctionator, the header's Shopping list opens a pop-up with the
-- route's auction house items at the character's level, ticked; Make list
-- makes the list of the ticked ones. Without it the button is hidden.
if few then
    assert(not frame.shop:IsShown(), "Shopping list shows without an auction addon")
    -- (price addons with no ages, TradeSkillMaster's and AHledger's stand-ins:
    -- nothing to plan from the auction house, so its addon still reads as missing)
    TSM_API = { GetCustomPriceValue = function() return 100 end }
    AHledgerAPI = { GetPrice = function() return { minBuyout = 100 } end }
    assert(TiboHub.Prices.Price("TiboGearRoute", 1001) == 100, "the price stand-ins don't answer")
    assert(not ns.Sources.Has("auction"), "prices with no ages count as the auction house's")
    for _, a in ipairs(ns.Sources.Addons()) do
        if a.key == "auction" then
            assert(a.state ~= "ok" and a.name == "Auctionator" and a.missing,
                "the auction house's addon not said missing beside prices with no ages")
        end
    end
    TSM_API, AHledgerAPI = nil, nil
    -- (What's Training's recipe sources loaded, a stand-in, without SkillUp: no crafted gear from it, so the
    -- crafting addon still reads as missing)
    WhatsTraining_RecipeSourcesData = { sources = {}, recipes = {} }
    assert(TiboHub.Crafting.Supports("RecipeSources"), "the recipe sources stand-in isn't read")
    assert(not ns.Sources.Has("crafting"), "recipe sources alone count as the crafting addon")
    for _, a in ipairs(ns.Sources.Addons()) do
        if a.key == "crafting" then
            assert(a.state ~= "ok" and a.name == "SkillUp Forever", "the crafting addon not said missing beside recipe sources")
        end
    end
    WhatsTraining_RecipeSourcesData = nil
    -- (Pawn alone, a stand-in, with Forever Leveling BiS away: it has no main spec, no weapon setup and no gain for
    -- gear that is no upgrade, so no route; the scoring addon still reads as missing, by its name)
    local bis = ForeverLevelingBiS_API
    ForeverLevelingBiS_API = nil
    PawnIsReady = function() return true end
    PawnGetAllScalesEx = function() return { { Name = "\"Classic\":WARRIOR1", LocalizedName = "Arms", IsVisible = true } } end
    PawnGetItemData = function() return { ID = 1001 } end
    PawnGetSingleValueFromItem = function() return 10 end
    PawnGetAllStatValues = function() return {} end
    assert(TiboHub.Scores.Score(1001) == 10, "the Pawn stand-in isn't read")
    assert(not ns.Sources.Has("scores"), "Pawn counts as the scoring addon")
    for _, a in ipairs(ns.Sources.Addons()) do
        if a.key == "scores" then
            assert(a.state ~= "ok" and a.name == "Forever Leveling BiS" and a.missing,
                "the scoring addon not said missing beside Pawn")
        end
    end
    PawnIsReady, PawnGetAllScalesEx, PawnGetItemData, PawnGetSingleValueFromItem, PawnGetAllStatValues =
        nil, nil, nil, nil, nil
    ForeverLevelingBiS_API = bis
else
    assert(frame.shop:IsShown(), "no Shopping list with Auctionator")
    -- (the route here buys nothing at the auction house: an empty pop-up)
    Click(frame.shop)
    local shop = frame.shop.popup
    assert(shop and shop:IsShown() and not shop.items[1] and not shop.make:IsShown(),
        "Shopping list opens no pop-up, or one with something to buy")
    Click(frame.shop)
    assert(not shop:IsShown(), "a second click on Shopping list doesn't close its pop-up")
    -- (with the auction house the only source, it buys there)
    ns.db.quests, ns.db.dungeons, ns.db.crafting, ns.db.vendors, ns.db.owned = false, false, false, false, false
    ns.Core.Refresh()
    Pump()
    Click(frame.shop)
    assert(shop:IsShown() and shop.items[1] and shop.make:IsShown(), "Shopping list lists nothing to buy")
    for _, item in ipairs(shop.items) do
        assert(item.price, "a shopping list item without a price")
    end
    -- (one unticked, when there are two)
    local left = #shop.items
    if left > 1 then
        Click(shop.ticks[1])
        left = left - 1
    end
    Click(shop.make)
    local name = "TiboGearRoute: " .. UnitName("player")
    assert(Fake.lists[name] and #Fake.lists[name] == left, "Make list doesn't make the list of the ticked items")
    assert(shop:IsShown() and shop.result._text:find(name, 1, true), "the pop-up doesn't say the list is made")
    Click(frame.shop)
    -- A scan that no longer sees an item, told several times: once quiet, the
    -- route is worked out again and the open pop-up follows.
    Click(frame.shop)
    local gone
    for _, item in ipairs(shop.items) do
        if not item.suffix then gone = item.id end
    end
    assert(gone, "no plain item in the shopping list to take off the auction house")
    local entry = Auctionator.Database.db[tostring(gone)]
    Auctionator.Database.db[tostring(gone)] = nil
    assert(Fake.dbUpdates[1], "TiboGearRoute doesn't follow the prices")
    for _ = 1, 3 do
        for _, fn in ipairs(Fake.dbUpdates) do fn() end
        Fake.Advance(1, function() end)
    end
    Pump()
    Check("new prices")
    assert(shop:IsShown(), "the pop-up closes when the prices change")
    for _, item in ipairs(shop.items) do
        assert(item.id ~= gone, "an item the last scan didn't see stays in the shopping list")
    end
    Auctionator.Database.db[tostring(gone)] = entry
    for _, fn in ipairs(Fake.dbUpdates) do fn() end
    -- "Only my last scan" after a full scan: only what it listed, whatever
    -- was seen earlier the same day; after a newer quick scan, that day's.
    ns.db.auctionLastScan = true
    ns.Core.Refresh()
    Pump()
    assert(shop:IsShown() and shop.items[1], "nothing to buy with only the last scan")
    local function Scan(items)
        local entries = {}
        for _, item in ipairs(items) do
            entries[#entries + 1] = { replicateInfo = { [17] = item.id }, itemLink = Fake.ItemString(item.id, item.suffix) }
        end
        Fake.FullScan(entries)
        for _, fn in ipairs(Fake.dbUpdates) do fn() end
        Pump()
        Check("a full scan")
    end
    local before = shop.items
    -- (a full scan that lists them all: they stay)
    Scan(before)
    assert(ns.db.fullScan and ns.db.fullScan.ids[before[1].id], "the full scan isn't kept")
    assert(ns.Sources.FullScanText():match("in use$"), "/tgr debug doesn't say the kept full scan is in use")
    assert(#shop.items == #before, "an item the last full scan listed is left out")
    -- (one that lists none: they go, though the prices still saw them today)
    Scan({})
    assert(not shop.items[1], "an item the last full scan didn't list stays with only my last scan")
    local dropped = before[1]
    -- (a random suffix counts only when an auction's link carries it, in the
    -- game's own link layout: the same item with another suffix doesn't)
    local function Suffixes()
        local found = {}
        for _, source in ipairs(ns.Sources.Of(1402, 21, { faction = "A", raceMask = 1, classMask = 1 }, ns.db)) do
            if source.type == "auction" and source.suffix then found[#found + 1] = source.suffix end
        end
        table.sort(found)
        return table.concat(found, " ")
    end
    local function ScanLinks(links)
        local entries = {}
        for i, link in ipairs(links) do entries[i] = { replicateInfo = { [17] = 1402 }, itemLink = link } end
        Fake.FullScan(entries)
        Pump() -- (read over frames)
    end
    ScanLinks({ "|cff1eff00|Hitem:1402::::::::40:1488::1:1:12722:1:28:4522:::::|h[Auction Leggings of the Bear]|h|r" })
    assert(Suffixes() == "12722", "a suffix the last full scan listed doesn't count, or one it didn't does: " .. Suffixes())
    ScanLinks({ "item:1402::::::::40:1488::1:1:12723:1:28:4522:::::" })
    assert(Suffixes() == "", "the same item with another suffix counts: " .. Suffixes())
    ScanLinks({ "item:1402::::::::40:1488::1:1:12691:1:28:4522:::::", "item:1402::::::::40:1488::1:1:12722:1:28:4522:::::" })
    assert(Suffixes() == "12691 12722", "two suffixes listed don't both count: " .. Suffixes())
    Scan({})
    local function Has(key)
        for _, item in ipairs(shop.items) do
            if item.key == key then return true end
        end
        return false
    end
    local browse = Auctionator.SavedState.TimeOfLastBrowseScan
    Auctionator.SavedState.TimeOfLastBrowseScan = time() + 60
    ns.Core.Refresh()
    Pump()
    assert(Has(dropped.key), "after a newer quick scan, the day's sightings don't count again")
    assert(ns.Sources.FullScanText():match("not used$"), "/tgr debug doesn't say the kept full scan is older")
    SlashCmdList.TIBOGEARROUTE("debug")
    Check("/tgr debug with a full scan kept")
    Auctionator.SavedState.TimeOfLastBrowseScan = browse
    ns.db.fullScan = nil
    Click(frame.shop)
    ns.Core.Defaults(ns.UI.FILTERS)
    ns.db.auction, ns.db.vendors = true, true
    ns.Core.Refresh()
    Pump()
end
Check("the shopping list")

---------------------------------------------------------------- the auction house's tab

-- The tab (AuctionTab.lua), added through the library's stand-in when the
-- auction house opens: none without the library or with its setting off, one
-- however often it opens. Its two views, the ticks, the total, Make list and
-- Search, the offers worked out only once wanted, and the route followed
-- while only the tab shows.
do
    local Tab, L, LibStubWas = ns.AuctionTab, ns.L, LibStub
    local added = {}
    local lib = { CreateTab = function(_, id, panel, text)
        assert(AuctionHouseFrame and not added[id], "the tab is added twice, or before the auction house")
        added[id] = { panel = panel, text = text }
        panel:Hide()
    end, DoesIDExist = function(_, id) return added[id] ~= nil end }
    AuctionHouseFrame = CreateFrame("Frame", "AuctionHouseFrame", UIParent)
    AuctionHouseFrame:SetSize(800, 538)
    local function OpenHouse()
        Send("AUCTION_HOUSE_SHOW")
        Fake.Advance(1, Send)
        Pump()
        Check("the auction house opening")
    end
    LibStub = nil
    OpenHouse()
    assert(not next(added), "a tab without the library")
    LibStub = function(name) return name == "LibAHTab-1-0" and lib or nil end
    ns.db.auctionTab = false
    OpenHouse()
    assert(not next(added), "a tab with its setting off")
    ns.db.auctionTab = true
    OpenHouse()
    OpenHouse()
    local panel = added.TiboGearRoute and added.TiboGearRoute.panel
    assert(panel and added.TiboGearRoute.text == L["Route"] and not Tab.IsShown(), "no tab, or it shows unpicked")
    panel.GetWidth, panel.GetHeight = function() return 792 end, function() return 489 end -- (the mock places nothing)

    -- (the window closed: the tab alone)
    if ns.UI.Frame():IsShown() then ns.UI.Toggle() end
    local function Pick(view)
        panel:Hide()
        ns.db.auctionTabView = view
        panel:Show()
        panel._scripts.OnShow(panel)
        Pump()
        Check("the auction house's tab, " .. view)
    end
    local function Rows(list)
        local out = {}
        for _, row in ipairs(list.rows) do if row:IsShown() then out[#out + 1] = row end end
        return out
    end
    local function Hover(list)
        for _, row in ipairs(Rows(list)) do row._scripts.OnEnter(row) row._scripts.OnLeave(row) end
    end
    if few then
        Pick("route")
        assert(#Rows(panel.left) == 0 and panel.message:GetText() ~= "" and not panel.search:IsShown(),
            "the tab doesn't say the auction addon is missing")
        Pick("value")
        assert(#Rows(panel.left) == 0 and panel.message:GetText() ~= "", "the offers without the auction addon")
    else
        local searched
        Auctionator.API.v1.MultiSearchExact = function(_, names) searched = names end
        local level, minGain = Fake.level, ns.db.minGain
        Fake.level, ns.db.minGain = 22, 1
        ns.db.quests, ns.db.dungeons, ns.db.vendors, ns.db.crafting = false, false, false, false
        ns.Core.Stale("test")
        Pick("route")
        assert(Tab.IsShown() and ns.UI.IsShown() and not ns.UI.Frame():IsShown(), "the tab alone doesn't count as showing")
        assert(ns.Core.result.level == 22 and ns.Core.result.offers == nil, "the tab doesn't work the route out, or the offers unasked")
        local rows = Rows(panel.left)
        assert(#rows > 0 and #rows == #ns.Shopping.Items(ns.Core.result), "the tab doesn't list what the route buys")
        Hover(panel.left)
        local total = panel.total:GetText()
        Click(panel.search)
        assert(searched and #searched == #rows, "Search doesn't search what is ticked")
        Click(rows[1].check)
        assert(panel.total:GetText() ~= total, "the total doesn't follow a tick")
        searched = nil
        Click(rows[1].search)
        assert(searched and #searched == 1, "a line's Search doesn't search it")
        Fake.lists = {}
        Click(rows[1].check)
        Click(panel.list)
        assert(#(Fake.lists["TiboGearRoute: " .. UnitName("player")] or {}) == #rows and panel.said:GetText() ~= "",
            "the tab's Make list doesn't make it, or doesn't say so")

        -- (a scan: the addon's own, and the word that it can't now)
        assert(not panel.scan:IsShown(), "Scan shows without the auction addon's scan")
        local scans = 0
        Auctionator.Config = { Options = { REPLICATE_SCAN = "replicate" }, Get = function() return true end }
        local full = { CanInitiate = function() return scans == 0 end, InitiateScan = function() scans = scans + 1 end }
        Auctionator.State = { FullScanFrameRef = full, IncrementalScanFrameRef = { InitiateScan = function() error("the other scan") end } }
        Tab.Update()
        assert(panel.scan:IsShown(), "no Scan with the auction addon's scan")
        Click(panel.scan)
        assert(scans == 1 and panel.said:GetText() == L["Scanning: the list changes once it ends."], "Scan doesn't start one")
        Click(panel.scan)
        assert(scans == 1 and panel.said:GetText() ~= L["Scanning: the list changes once it ends."], "a second scan at once")
        Auctionator.Config, Auctionator.State = nil, nil

        -- (new prices with only the tab showing: the route again)
        local runs, refresh = 0, ns.Core.Refresh
        ns.Core.Refresh = function(...) runs = runs + 1 return refresh(...) end
        for _, fn in ipairs(Fake.dbUpdates) do fn() end
        Fake.Advance(5, Send)
        Pump()
        assert(runs == 1, "new prices don't work the route out again with only the tab showing")
        ns.Core.Refresh = refresh

        -- (each slot's best, its alternatives, and a pick among them. The leggings of the bags put away: both
        -- suffixes are better than those worn)
        local bags = Fake.bags[0]
        Fake.bags[0] = {}
        ns.Core.Stale("test")
        Pick("value")
        assert(ns.Core.result.offers and ns.Core.result.offers.LEGS and #ns.Core.result.offers.LEGS == 2,
            "the offers aren't worked out once wanted, or not each suffix apart")
        local Modified = IsModifiedClick
        IsModifiedClick = function() return false end -- (a plain click)
        local legs
        for _, row in ipairs(Rows(panel.left)) do
            if row.line.step.group == "LEGS" then legs = row end
        end
        assert(legs and #Rows(panel.left) > 1, "a slot with something for sale isn't listed")
        Click(legs)
        local offers = Rows(panel.right)
        assert(#offers == 2 and offers[1].line.lit and not offers[2].line.lit, "the slot's offers don't show, its best lit")
        Hover(panel.left)
        Hover(panel.right)
        local first, second = legs.line.step.suffix, offers[2].line.step.suffix
        Click(offers[2])
        for _, row in ipairs(Rows(panel.left)) do
            if row.line.step.group == "LEGS" then legs = row end
        end
        IsModifiedClick = Modified
        assert(first ~= second and legs.line.step.suffix == second, "an offer picked doesn't take the first one's place")
        Click(panel.search)
        assert(#searched == #Rows(panel.left), "Search doesn't search each slot's best")
        local auction = ns.db.auctionMaxPrice
        ns.db.auctionTabMaxPrice = 1.2
        Tab.Update()
        for _, row in ipairs(Rows(panel.left)) do assert(row.line.price <= 12000, "an offer over the view's price cap") end
        assert(ns.db.auctionMaxPrice == auction, "the view's price cap changes the route's")
        ns.db.auctionTabMaxPrice = 0
        panel.right.rows[1].line.pick() -- (the first put in, then taken out: nothing of the player's left)
        Tab.Update()
        if panel.right.rows[1].line.sub:find(L["your pick"], 1, true) then
            panel.right.rows[1].line.pick()
            Tab.Update()
        end
        for _, row in ipairs(Rows(panel.right)) do
            assert(not row.line.sub:find(L["your pick"], 1, true), "a pick taken out still shows as the player's")
        end
        -- (each order's own first; the cheapest per point is not the best for its price)
        local Cost = { cheap = function(o) return o.source.price / o.gain end, gain = function(o) return -o.gain end,
            value = function(o) return -o.value end }
        for _, order in ipairs({ "gain", "cheap", "value" }) do
            ns.db.auctionTabOrder = order
            Tab.Update()
            for _, list in ipairs({ panel.left, panel.right }) do
                local before
                for _, row in ipairs(Rows(list)) do
                    local cost = Cost[order](row.line.step)
                    assert(not before or cost >= before, "the offers aren't in the order picked: " .. order)
                    before = cost
                end
            end
            Check("the offers by " .. order)
        end
        -- (the smallest gain: of what is replaced, an empty slot always in)
        local all = #Rows(panel.left)
        ns.db.auctionTabMinGain = 100
        Tab.Update()
        local few, empty = Rows(panel.left), false
        for _, row in ipairs(few) do
            local o = row.line.step
            assert(o.gain >= o.base, "an offer under the smallest gain")
            empty = empty or o.base == 0
        end
        assert(#few > 0 and #few < all and empty, "the smallest gain leaves out nothing, or an empty slot")
        ns.db.auctionTabMinGain = 5
        -- (a budget: never passed; what is put in or unticked stays, and the rest goes around it)
        local function Spent()
            Tab.Update()
            local sum, on = 0, {}
            for _, row in ipairs(Rows(panel.left)) do
                if row.check.on then sum, on[row.line.step.group] = sum + row.line.price, row end
            end
            return sum, on
        end
        local sum = Spent()
        ns.db.auctionTabBudget = 9
        local within, on = Spent()
        assert(within <= 90000 and within > 0 and within < sum and on.LEGS, "the budget is passed, or not used")
        assert(panel.total:GetText():find(L["%s left of the budget"]:format(ns.W.Money(90000 - within)), 1, true),
            "the total doesn't say what is left")
        Click(on.LEGS.check)
        within, on = Spent()
        assert(within <= 90000 and not on.LEGS and next(on), "a slot unticked is bought, or its gold not spent elsewhere")
        local kept = false
        for _, row in ipairs(Rows(panel.left)) do
            local legs = row.line.step.group == "LEGS"
            kept = kept or legs
            assert(row.check.on or legs, "a slot the budget leaves out is listed")
        end
        assert(kept, "a slot the player unticked is gone from the list")
        -- (what the whole budget can't buy isn't listed)
        ns.db.auctionTabBudget = 0
        Spent()
        local prices = {}
        for _, row in ipairs(Rows(panel.left)) do prices[#prices + 1] = row.line.price end
        table.sort(prices)
        local budget = prices[2]
        assert(budget < prices[#prices], "no slot's best is dearer than the budget to try")
        ns.db.auctionTabBudget = budget / 10000
        Spent()
        for _, list in ipairs({ panel.left, panel.right }) do
            assert(#Rows(list) > 0, "nothing listed within the budget")
            for _, row in ipairs(Rows(list)) do
                assert(row.line.price <= budget, "an offer the whole budget can't buy is listed")
            end
        end
        -- (ticked by the player, both are bought, over it)
        ns.db.auctionTabBudget = 0
        Spent()
        for i = 1, #Rows(panel.left) do
            Click(Rows(panel.left)[i].check)
            if not Rows(panel.left)[i].check.on then Click(Rows(panel.left)[i].check) end
        end
        ns.db.auctionTabBudget = budget / 10000
        within = Spent()
        assert(within > budget and panel.total:GetText():find(L["%s over the budget"]:format(ns.W.Money(within - budget)), 1, true),
            "what is ticked over the budget isn't bought, or isn't said")
        ns.db.auctionTabMaxPrice = 0.01
        Tab.Update()
        assert(#Rows(panel.left) == 0 and panel.message:GetText() ~= "", "nothing within the limits isn't said")
        ns.db.auctionTabMaxPrice, ns.db.auctionTabBudget = 0, 0
        Tab.Update()

        -- (a two-hander first for the main hand: nothing ticked for the other; two specs: whose offers they are)
        local real, specs, helm = ns.Core.result.offers, ns.Core.result.specs, ns.Core.result.offers.HEAD[1]
        local function Weapon(group, twoHand)
            return setmetatable({ group = group, twoHand = twoHand }, { __index = helm })
        end
        for _, two in ipairs({ true, false }) do
            ns.Core.result.offers = { MAINHAND = { Weapon("MAINHAND", two) }, OFFHAND = { Weapon("OFFHAND", false) } }
            ns.Core.result.specs = { "One", "Two" }
            Tab.Update()
            local hands = Rows(panel.left)
            assert(#hands == 2, "a hand's offers aren't listed")
            for _, row in ipairs(hands) do
                assert(row.check.on == not (two and row.line.step.group == "OFFHAND"), "the off hand's tick beside a two-hander")
            end
            assert(panel.left.notes[1]:IsShown() and panel.left.notes[1]:GetText() == L["By your first spec, %s."]:format("One"),
                "Best for gold doesn't say whose spec it goes by")
        end
        ns.Core.result.offers, ns.Core.result.specs = real, specs

        -- (another character's kept route, which never has the offers)
        local me = UnitName("player")
        assert(ns.db.chars[me].route and ns.db.chars[me].route.offers == nil, "the offers are kept with the route")
        ns.db.chars.Planner = { route = { at = time() - 3 * 86400, level = 30, specs = {}, steps = {
            { group = "HEAD", id = helm.id, level = 28, score = 9, gain = 4, base = 5,
                source = { type = "auction", price = 52000, age = 1 } } } } }
        Pick("route")
        local function PickWho(name)
            Click(panel.who)
            for i = 1, #frames do
                local f = frames[i]
                if f.value == name and f.mark and f.hover and f:IsShown() then return Click(f) end
            end
            error("the list of characters lacks " .. name)
        end
        PickWho("Planner")
        rows = Rows(panel.left)
        assert(#rows == 1 and rows[1].line.under == ns.Shopping.AuctionText(52000, 4),
            "another character's route doesn't show, or its prices' age is as of then")
        Click(panel.list)
        assert(#(Fake.lists["TiboGearRoute: Planner"] or {}) == 1, "Make list isn't the character's whose route shows")
        PickWho("")
        ns.db.chars.Planner = nil

        Fake.bags[0], Fake.level, ns.db.minGain = bags, level, minGain
        ns.db.quests, ns.db.dungeons, ns.db.vendors, ns.db.crafting = true, true, true, true
    end
    panel:Hide()
    assert(not Tab.IsShown() and not ns.Core.WantsOffers(), "the tab counts as showing once left")
    LibStub, AuctionHouseFrame = LibStubWas, nil
    Send("AUCTION_HOUSE_CLOSED")
    ns.UI.Toggle()
    ns.Core.Refresh()
    Pump()
end
Check("the auction house's tab")

-- A right-click on a step, while the auction house is open, puts its name
-- in the game's search bar and searches; closed, or a left click, doesn't.
if not few then
    local row
    for _, f in ipairs(frames) do
        if f._shown and f.step and not f.suffix and f.id then row = f break end
    end
    assert(row, "no step in the list to click")
    local function RightClick() row._scripts.OnClick(row, "RightButton") end
    local box = { SetText = function(self, text) self.text = text end, GetText = function(self) return self.text end }
    AuctionHouseFrame = { SearchBar = { SearchBox = box, IsVisible = function() return true end,
        StartSearch = function() Fake.searched = { box.text } end } }
    Fake.searched = nil
    RightClick()
    assert(Fake.searched == nil, "a right-click searches with the auction house closed")
    Send("AUCTION_HOUSE_SHOW")
    row._scripts.OnEnter(row)
    RightClick()
    local name = (C_Item and C_Item.GetItemInfo or GetItemInfo)(row.id) or ns.Catalog.Name(row.id)
    assert(Fake.searched and Fake.searched[1] == name and #Fake.searched == 1,
        "a right-click with the auction house open doesn't search the item by its name")
    Fake.searched = nil
    Click(row)
    assert(Fake.searched == nil, "a left click searches")
    Send("AUCTION_HOUSE_CLOSED")
    RightClick()
    assert(Fake.searched == nil, "a right-click searches after the auction house closed")
    AuctionHouseFrame = nil
end
Check("a right-click searches the auction house")

---------------------------------------------------------------- what the price caps leave out

-- At level 21 a 1 gold cap leaves out leggings with a suffix at 1g 50s,
-- a little better than those in the bags (and compared with those worn):
-- with "Show what the caps leave out" they are a group of their own under
-- Now, with their gold per point, not in the route, and in Buy's pop-up
-- unticked: in the list it makes only once ticked.
if not few then
    local L = ns.L
    Fake.level = 21
    ns.db.auctionMaxPrice, ns.db.auctionMissed, ns.db.showPerPoint, ns.db.range = 1, true, true, "now"
    ns.Core.Refresh()
    Pump()
    local missed = ns.Core.result.missed
    assert(missed and missed[1], "a 1 gold cap leaves nothing out")
    for _, m in ipairs(missed) do
        for _, step in ipairs(ns.Core.result.steps) do
            assert(not (step.id == m.id and step.suffix == m.suffix), "an item left out by price is in the route too")
        end
    end
    local header, row
    for _, f in ipairs(frames) do
        if f._shown and f.title and f.title._text == L["Left out by price"] then header = f end
        if f._shown and f.step and f.step.missed then row = f end
    end
    assert(header, "no Left out by price group in the list")
    assert(row and row.lasts._text:find(L["%s/point"]:format(""), 1, true), "a left-out row without its gold per point")
    row._scripts.OnEnter(row)
    Click(frame.shop)
    local shop, at = frame.shop.popup, nil
    for i, item in ipairs(shop.items) do
        if item.id == missed[1].id and item.suffix == missed[1].suffix then at = i end
    end
    assert(at and shop.items[at].missed, "Buy doesn't list an item left out by price")
    local name = "TiboGearRoute: " .. UnitName("player")
    Fake.lists[name] = nil
    Click(shop.make)
    assert(#(Fake.lists[name] or {}) == #shop.items - 1, "Make list takes an item left out by price that isn't ticked")
    Click(shop.ticks[at])
    Click(shop.make)
    assert(#Fake.lists[name] == #shop.items, "Make list leaves out an item left out by price once ticked")
    Click(frame.shop)
    Fake.level = 20
    ns.Core.Defaults(ns.UI.FILTERS)
    ns.db.auction, ns.db.vendors, ns.db.showPerPoint = true, true, false
    ns.Core.Refresh()
    Pump()
end
Check("what the price caps leave out")

-- Of the next five levels too: listed with Next 5, each row saying its level,
-- and with Now neither shown nor ever in Buy's pop-up.
if not few then
    local L = ns.L
    Fake.level = 17
    ns.db.auctionMaxPrice, ns.db.auctionMissed, ns.db.range = 0.01, true, "soon"
    ns.Core.Refresh()
    Pump()
    local ahead
    for _, m in ipairs(ns.Core.result.missed) do
        assert(m.level <= 22, "an item past the next five levels is left out by price")
        if m.level > 17 and m.source.type == "auction" then ahead = m end
    end
    assert(ahead, "nothing of the next five levels is left out by price")
    local function RowOf(step)
        for _, f in ipairs(frames) do
            if f._shown and f.step == step then return f end
        end
    end
    local row = RowOf(ahead)
    assert(row and row.sub._text:find(L["Level %d"]:format(ahead.level), 1, true), "its row doesn't say its level")
    row._scripts.OnEnter(row)
    for _, item in ipairs(ns.Shopping.Items(ns.Core.result)) do
        assert(item.step ~= ahead, "Buy lists an item for a later level left out by price")
    end
    ns.db.range = "now"
    ns.UI.Update()
    assert(not RowOf(ahead), "Now shows an item for a later level left out by price")
    Fake.level = 20
    ns.Core.Defaults(ns.UI.FILTERS)
    ns.db.auction, ns.db.vendors = true, true
    ns.Core.Refresh()
    Pump()
end
Check("what the price caps leave out of the next levels")

-- SkillUp telling its answers changed, the window open: the route is worked
-- out again after a while when the last run found its recipes loading.
if not few then
    assert(#Fake.craftingListeners == 1, "TiboGearRoute doesn't follow SkillUp's changes")
    Fake.skillUpLoading = true
    Fake.CraftingChanged()
    ns.Core.Refresh()
    Pump()
    Fake.skillUpLoading = false
    local runs, refresh = 0, ns.Core.Refresh
    ns.Core.Refresh = function(...) runs = runs + 1 return refresh(...) end
    Fake.CraftingChanged()
    Pump()
    ns.Core.Refresh = refresh
    assert(runs == 1, "SkillUp's change didn't work the route out again")
end
Check("SkillUp's answers changed")

-- Crafts priced by their materials (Fake.CraftCosts), at level 21 under a
-- 1 gold cap: shoulders whose materials cost 5 gold are left out by price,
-- listed with their cost, and not in Buy's pop-up (nothing to buy there).
if not few then
    local L = ns.L
    Fake.CraftCosts()
    Fake.CraftingChanged()
    Fake.level = 21
    ns.db.auctionMaxPrice, ns.db.auctionMissed, ns.db.range = 1, true, "now"
    ns.Core.Reset()
    Pump()
    local craft
    for _, m in ipairs(ns.Core.result.missed or {}) do
        if m.source.type == "craft" then craft = m end
    end
    assert(craft and craft.source.price == 50000, "a craft over the cap isn't left out by price")
    local row
    for _, f in ipairs(frames) do
        if f._shown and f.step == craft then row = f end
    end
    assert(row and row.sub._text:find(L["%s, materials %s"]:format("", ""), 1, true),
        "a craft left out by price doesn't say what its materials cost")
    row._scripts.OnEnter(row)
    Click(frame.shop)
    local shop = frame.shop.popup
    assert(shop:IsShown(), "Buy's pop-up doesn't open with a craft left out by price")
    for _, item in ipairs(shop.items) do
        assert(item.id ~= craft.id, "Buy lists a craft left out by price")
    end
    Click(frame.shop)
    Fake.level = 20
    ns.Core.Defaults(ns.UI.FILTERS)
    ns.db.auction, ns.db.vendors = true, true
    ns.Core.Refresh()
    Pump()
end
Check("crafts priced by their materials")

-- Crafts in Buy's pop-up: Make list takes their materials, added up. The
-- route is kept for the account's other characters: another one can look at
-- it and make its list, and sees on top of its own what it is to craft,
-- made once the recipe is cast and done once the one it is for has it.
if not few then
    local L, wearer, Name = ns.L, UnitName("player"), UnitName
    local printed, Print = {}, print
    print = function(text) printed[#printed + 1] = text end
    Fake.level = 21
    ns.db.owned, ns.db.quests, ns.db.dungeons, ns.db.vendors, ns.db.auction = false, false, false, false, false
    ns.Core.Refresh()
    Pump()
    local shop = frame.shop.popup
    -- (makes the list and checks it holds the materials of every craft listed; returns their number)
    local function MakeAndCheck()
        Click(frame.shop)
        local needs, crafts = {}, 0
        for _, item in ipairs(shop.items) do
            assert(item.craft, "something to buy with the auction house off")
            crafts = crafts + 1
            for _, m in ipairs(ns.Sources.Materials(item.craft.recipe)) do needs[m.itemID] = (needs[m.itemID] or 0) + m.count end
        end
        assert(crafts == #shop.items and shop.note._text ~= L["The route has nothing to buy or craft at the character's level."],
            "Buy says there is nothing to craft")
        assert(crafts > 1 and (needs[9003] or 0) > 4, "Buy doesn't list the route's crafts")
        Fake.lists = {}
        Click(shop.make)
        local terms = {}
        for _, term in ipairs(Fake.lists["TiboGearRoute: " .. wearer] or {}) do terms[term] = true end
        for id, count in pairs(needs) do
            assert(terms[('"%s";%d'):format((C_Item.GetItemInfo(id)), count)], "a craft's material isn't in the list, added up: " .. id)
        end
        assert(shop:IsShown() and shop.result._text:find("TiboGearRoute: " .. wearer, 1, true) and #printed == 0,
            "the pop-up doesn't say the list is made, or the chat does")
        Click(frame.shop)
        return crafts
    end
    local crafts = MakeAndCheck()
    assert(not frame.who:IsShown() and #ns.Others.Orders() == 0, "another character's route with only one character")
    local kept = ns.Others.Route(wearer)
    assert(kept and #kept.steps == #ns.Core.result.steps and kept.steps ~= ns.Core.result.steps, "the route isn't kept")
    -- (TiboHub.GearPlan, which this addon fills: the kept routes' items, and
    -- with a made-up character's route, its quest rewards, each once at its
    -- lowest level)
    do
        local Plan, first = TiboHub.GearPlan, kept.steps[1]
        local found
        for _, who in ipairs(Plan.Item(first.id)) do
            if who.character == wearer then found = who.level end
        end
        assert(found and found <= first.level, "GearPlan doesn't say who wears a kept route's item")
        assert(#Plan.Item(999999) == 0 and #Plan.Quest(999999) == 0, "GearPlan answers for what no route plans")
        ns.db.chars.Planner = { route = { level = 30, steps = {
            { id = 777001, level = 34, source = { type = "quest", quest = 888001 } },
            { id = 777002, level = 32, source = { type = "quest", quest = 888001 } },
            { id = 777001, level = 31, source = { type = "quest", quest = 888001 } },
            { id = 777003, level = 33, source = { type = "dungeon", dungeon = 1 } } } } }
        local quest = Plan.Quest(888001)
        assert(#quest == 2 and quest[1].character == "Planner" and quest[1].item == 777001 and quest[1].level == 31
            and quest[2].item == 777002 and quest[2].level == 32, "GearPlan.Quest doesn't list a quest's planned rewards")
        local item = Plan.Item(777003)
        assert(#item == 1 and item[1].character == "Planner" and item[1].level == 33, "GearPlan.Item misses a dungeon's item")
        ns.db.chars.Planner = nil
    end

    -- (now as the other character, who crafts them)
    for _, step in ipairs(kept.steps) do
        if step.source.type == "craft" then step.source.by = "Alt-Realm" end
    end
    UnitName = function(unit) if unit == "player" then return "Alt" end return Name(unit) end
    printed, Fake.held = {}, { [9003] = 4 }
    Send("PLAYER_LOGIN")
    Fake.Advance(10, function() end)
    Pump()
    assert(#printed == 0, "something in chat at login")
    ns.UI.Update()
    -- (those whose materials aren't known too, which Buy leaves out)
    local orders, planned = ns.Others.Orders(), 0
    for _, step in ipairs(kept.steps) do
        if step.source.type == "craft" and step.level <= kept.level then planned = planned + 1 end
    end
    assert(#orders == planned and planned >= crafts, "the crafter isn't told of every craft")
    local function Shown(id)
        for _, f in ipairs(frames) do
            if f._shown and f.order and f.order.id == id and f.done then return f end
        end
    end
    assert(not Shown(orders[1].id), "what to craft for others is in the route")
    Pick(L["Crafts"])
    Check("what to craft for others")
    local ready, waiting
    for _, order in ipairs(orders) do
        local state = ns.Others.State(order)
        if state == L["materials ready"] then ready = order
        elseif state ~= L["materials not known"] then waiting = order end
        local row = Shown(order.id)
        assert(row and row.done:IsShown() and not row.veto:IsShown(), "an order isn't in the crafter's list")
        assert(row.sub._text:find(state, 1, true), "an order doesn't say what is left to do")
        row._scripts.OnEnter(row)
    end
    assert(ready and waiting, "no order with its materials here, or none without")
    -- (the bar: only what changes this list)
    do
        local bar = frame.bar
        for _, chip in ipairs(bar.sources) do
            assert(chip:IsShown() == (chip.kind == "craft"), "in Crafts, the bar's " .. chip.kind .. " chip")
        end
        assert(bar:IsShown() and bar.range:IsShown() and not bar.view:IsShown() and not bar.more:IsShown(),
            "in Crafts, the bar has filters the list doesn't use, or lacks the levels")
    end
    -- (Buy is for this list: its materials, less what is here, of what is ticked)
    do
        Click(frame.shop)
        local shop, known = frame.shop.popup, {}
        for _, order in ipairs(orders) do
            if ns.Sources.Materials(order.recipe) then known[#known + 1] = order end
        end
        local listed = 0
        for _, item in ipairs(shop.items) do
            assert(item.craft, "Buy lists something to buy whole in Crafts")
            if item.craft.to then listed = listed + 1 end
        end
        assert(listed == #known and listed > 1, "Buy doesn't list what to craft for the others")
        local function Made(picked)
            local needs = {}
            for i, item in ipairs(shop.items) do
                -- (all start ticked but those for a later level; picked: the others unticked, one by one)
                if not picked and item.later or picked and item.craft ~= picked then Click(shop.ticks[i]) end
                for _, m in ipairs((item.craft == picked or not picked) and ns.Sources.Materials(item.craft.recipe) or {}) do
                    needs[m.itemID] = (needs[m.itemID] or 0) + m.count
                end
            end
            Fake.lists = {}
            Click(shop.make)
            local terms, wanted = {}, 0
            for _, term in ipairs(Fake.lists["TiboGearRoute: Alt"] or {}) do terms[term] = true end
            for id, count in pairs(needs) do
                count = count - ns.Others.Held(id)
                if count > 0 and not ns.Sources.VendorKind(id, "A") then
                    wanted = wanted + 1
                    assert(terms[('"%s";%d'):format((C_Item.GetItemInfo(id)), count)], "a material isn't in Crafts' list: " .. id)
                end
            end
            assert(wanted == #(Fake.lists["TiboGearRoute: Alt"] or {}), "Crafts' list has more than what is ticked needs")
            assert(shop.result._text ~= "", "Crafts' pop-up doesn't say what it did")
        end
        Made()
        Made(shop.items[1].craft)
        Click(frame.shop)
    end
    Send("UNIT_SPELLCAST_SUCCEEDED", "player", "cast", ready.recipe)
    assert(Shown(ready.id).sub._text:find(L["made: send it"], 1, true), "casting the recipe doesn't mark its order made")
    Click(Shown(waiting.id).done)
    assert(not Shown(waiting.id) and #ns.Others.Orders() == planned - 1, "Done doesn't cross the order out")

    -- (the other's route looked at from here, and its list made)
    assert(frame.who:IsShown(), "no list of characters with another's route kept")
    assert(frame.title.before == frame.who, "the title isn't cut before the list of characters")
    Pick(L["Route"])
    ns.UI.View(wearer)
    Check("another character's route")
    assert(frame.who.text._text == wearer and frame.note._text:find(wearer, 1, true), "it doesn't say whose route shows")
    assert(not Shown(ready.id), "orders show over another character's route")
    local steps = 0
    for _, f in ipairs(frames) do
        if f._shown and f.step and f.done then
            steps = steps + 1
            assert(not f.veto:IsShown(), "another character's item can be vetoed")
            f._scripts.OnEnter(f)
        end
    end
    assert(steps > 0, "another character's route lists nothing")
    Pick(L["Crafts"])
    local made = 0
    for _, f in ipairs(frames) do
        if f._shown and f.step and f.done then
            made = made + 1
            assert(f.step.source.type == "craft", "something not crafted in the crafts' list")
        end
    end
    assert(made >= crafts and not Shown(ready.id), "another character's crafts aren't those of its route")
    local function OwnFilters()
        for _, chip in ipairs(frame.bar.sources) do if chip:IsShown() then return true end end
        return frame.bar.more:IsShown() or frame.bar.multi:IsShown()
    end
    assert(not OwnFilters() and frame.bar.range:IsShown() and not frame.bar.view:IsShown(), "filters another's crafts don't use show")
    Pick(L["Route"])
    assert(not OwnFilters() and frame.bar.range:IsShown() and frame.bar.view:IsShown(), "filters another's route doesn't use show")
    -- (one whose route was never worked out is listed too, and says what to do)
    ns.db.chars.Newcomer = {}
    ns.UI.View("Newcomer")
    Check("a character without a route")
    assert(frame.who:IsShown() and frame.message._text:find("Newcomer", 1, true) and not frame.shop:IsShown(),
        "a character without a route doesn't say how to get it")
    ns.db.chars.Newcomer = nil
    ns.UI.View(wearer)
    assert(MakeAndCheck() == crafts, "Buy doesn't list another character's crafts")
    ns.UI.View(nil)

    -- (back on the one it is for: what was made stays so on a new run, and is done once it has it)
    UnitName = Name
    ns.Core.Refresh()
    Pump()
    assert(ns.Others.Route(wearer).marks[ready.id] == "made", "a new run forgets what was made")
    Fake.held = { [ready.id] = 1 }
    Send("BAG_UPDATE_DELAYED")
    assert(ns.Others.Route(wearer).marks[ready.id] == "done", "a craft isn't done once the one it is for has it")
    Fake.held, print, Fake.level = {}, Print, 20
    ns.Core.Defaults(ns.UI.FILTERS)
    ns.db.auction, ns.db.vendors = true, true
    ns.Core.Refresh()
    Pump()
end
Check("what is crafted for another character")

---------------------------------------------------------------- what the levels rule skips

-- At level 42 the route skips leggings with a suffix at the auction house,
-- better ones coming at 44, within Swapping's 3 levels. "Show skipped
-- upgrades", in Swapping while a levels rule applies, lists them as a group
-- of their own under Now, with the level the better one comes at; the switch
-- only redraws the list. Off, no group; Buy's pop-up never lists them.
if not few then
    local L = ns.L
    Fake.level = 42
    ns.Core.Refresh()
    Pump()
    local skipped = ns.Core.result.skipped
    assert(skipped and skipped[1] and skipped[1].source.type == "auction", "the levels rule skips nothing to buy at level 42")
    local function Shown()
        local header, row
        for _, f in ipairs(frames) do
            if f._shown and f.title and f.title._text == L["Skipped for a better one"] then header = f end
            if f._shown and f.step and f.step.skipped then row = f end
        end
        return header, row
    end
    local header, row = Shown()
    assert(not header and not row, "the skipped group shows with its switch off")
    ns.db.settingsOpen = "swapping"
    Open()
    ns.Settings.Update()
    local switch
    for _, f in ipairs(frames) do
        if f.tipTitle == L["Show skipped upgrades"] then switch = f end
    end
    assert(switch and switch._shown, "no Show skipped upgrades in Swapping")
    ns.db.minLast = 0
    ns.Settings.Update()
    assert(not switch._shown, "Show skipped upgrades shows with no levels rule")
    ns.db.auctionMinLast = 4
    ns.Settings.Update()
    assert(switch._shown, "Show skipped upgrades hides with only Bought gear lasts set")
    ns.db.minLast, ns.db.auctionMinLast = DEFAULTS.minLast, DEFAULTS.auctionMinLast
    ns.Settings.Update()
    local runs, refresh = 0, ns.Core.Refresh
    ns.Core.Refresh = function(...) runs = runs + 1 return refresh(...) end
    Click(switch)
    ns.Core.Refresh = refresh
    assert(ns.db.showSkipped == true and runs == 0, "Show skipped upgrades doesn't turn on, or works the route out again")
    header, row = Shown()
    assert(header, "no Skipped for a better one group with its switch on")
    assert(row and row.lasts._text:find(L["a better one at level %d"]:format(row.step.betterLevel), 1, true),
        "a skipped row doesn't say when the better one comes")
    row._scripts.OnEnter(row)
    Click(frame.shop)
    local shop = frame.shop.popup
    assert(shop:IsShown(), "Buy's pop-up doesn't open with something skipped")
    for _, item in ipairs(shop.items) do
        for _, s in ipairs(skipped) do
            assert(not (item.id == s.id and item.suffix == s.suffix), "Buy lists an item the levels rule skips")
        end
    end
    Click(frame.shop)
    Click(switch)
    header, row = Shown()
    assert(ns.db.showSkipped == false and not header and not row, "the skipped group stays with its switch off")
    Fake.level = 20
    ns.Core.Refresh()
    assert(frame.note._text == L["Working out the route again..."], "the window says the route is complete while it is worked out again")
    Pump()
    assert(frame.note._text ~= L["Working out the route again..."], "the window still says it works once done")
end
Check("what the levels rule skips")

-- A setting changed halfway through a run: the new run takes its place at
-- once, and the route is the one a whole run gives.
if not few then
    local frame = ns.UI.Frame()
    local function Text()
        local out = {}
        for _, s in ipairs(ns.Core.result.steps) do
            out[#out + 1] = table.concat({ s.level, s.id, tostring(s.suffix), s.source.type }, ":")
        end
        return table.concat(out, " ")
    end
    local function Run(auction)
        ns.db.auction = auction
        ns.Core.Refresh()
        Pump()
        return Text()
    end
    local kept = ns.db.auction
    local with, without = Run(true), Run(false)
    assert(with ~= without, "the auction house gives nothing to this character: the check says nothing")
    for _, count in ipairs({ 1, 3, 10, 30, 100 }) do
        ns.db.auction = true
        ns.Core.Refresh()
        Pump(count)
        ns.db.auction = false
        ns.Core.Refresh()
        assert(ns.Core.status == "working" and frame.note._text ~= "", "a run in place of another doesn't say it works")
        Pump()
        assert(ns.Core.status == "done" and Text() == without,
            ("a setting changed %d frames into a run gives another route"):format(count))
    end
    assert(Run(true) == with, "the auction house's prices are lost after runs cut short")
    Run(kept)
end
Check("a setting changed halfway through a run")

-- A full scan is read over several frames, and one that comes meanwhile takes its place.
if not few then
    local entries = {}
    for i = 1, 500 do entries[i] = { replicateInfo = { [17] = 1301 } } end
    local before = ns.db.fullScan
    Fake.FullScan(entries)
    Pump(1)
    assert(ns.db.fullScan == before, "a full scan is read in one frame")
    Fake.FullScan({ { replicateInfo = { [17] = 1402 } } })
    Pump()
    assert(ns.db.fullScan ~= before and ns.db.fullScan.ids[1402] and not ns.db.fullScan.ids[1301],
        "of two full scans, the last isn't the one kept")
    ns.db.fullScan = before
    ns.Sources.ForgetPrices()
end
Check("a full scan over frames")

---------------------------------------------------------------- a twink's final set

-- The bar's Goal makes this character a twink of 29: the list becomes its set,
-- each piece with its enchant's line under it, Buy has the enchants and every
-- craft, whatever its level, and Level up brings the route back.
do
    if not few then
        Fake.Enchants()
        Fake.CraftingChanged()
    end
    local db = ns.db
    local was = { view = db.view, range = db.range, auction = db.auction, owned = db.owned, folded = db.folded }
    db.view, db.range, db.auction, db.owned, db.folded = "level", "all", true, true, {}
    ns.UI.List("route")
    ns.UI.View(nil)
    ns.Core.Refresh()
    Pump()
    local before = #ns.Core.result.steps
    local function Goal(value)
        Click(bar.goal)
        for _, f in ipairs(frames) do
            if f._shown and f.mark and f.value == value then Click(f) Pump() return end
        end
        error("not in the goal's list: " .. value)
    end
    assert(bar.goal:IsShown() and bar.goal.text:GetText() == ns.L["Level up"], "no goal on the bar")
    Goal(29)
    local result = ns.Core.result
    assert(ns.Core.Twink() == 29 and result.twink == 29 and result.maxLevel == 29, "the goal makes no twink")
    assert(bar.goal.text:GetText() == ns.L["Twink at %d"]:format(29), "the goal's name")
    assert(ns.Others.Route(UnitName("player")).twink == 29, "the kept route isn't a twink's")
    -- (two of its pieces as an item set: their tooltip says what it adds)
    local data, pair = ns.SetData, {}
    for _, s in ipairs(result.steps) do
        if #pair < 2 and not s.fixed and s.source.where ~= "worn" then pair[#pair + 1] = s.id end
    end
    ns.SetData = { [7] = { items = pair, bonuses = { { 2, { str = 5 } } } } }
    ns.Core.Refresh()
    Pump()
    result = ns.Core.result
    local slots, enchants, worn, quests, insignia, arcanum, together = {}, 0, 0, 0, nil, nil, 0
    for _, s in ipairs(result.steps) do
        if s.set then
            together = together + 1
            assert(s.set.pieces == 2 and s.set.score == 5, "an item set's bonus")
        end
        assert(s.final and s.source.level <= 29 and not slots[s.group .. s.slot], "a slot twice in the set, or too late")
        slots[s.group .. s.slot] = true
        if s.enchant then enchants = enchants + 1 end
        if s.enchant and s.enchant.quest then arcanum = s.enchant end
        if s.source.where == "worn" then worn = worn + 1 end
        if s.source.type == "quest" then quests = quests + 1 end
        if s.fixed then insignia = s end
    end
    assert(together == 2, "the item set's pieces aren't told")
    assert(insignia and insignia.id == 274445 and insignia.source.honor, "no PvP trinket in the set")
    assert(arcanum and arcanum.item == 11642, "no arcanum in the set")
    assert(worn > 0 and quests > 0 and enchants > 0, "the set lacks a worn piece, a quest's or an enchant")
    for _, view in ipairs({ "slot", "source", "dungeon", "level" }) do
        db.view = view
        ns.UI.Update()
        local lines, warned = 0, 0
        for _, row in ipairs(frame.rows) do
            if row._shown then
                row._scripts.OnEnter(row)
                -- (a click on a line with alternatives opens them: below)
                if not row.fold then row._scripts.OnClick(row, "LeftButton") end
                row._scripts.OnLeave(row)
                if row.enchant then
                    lines = lines + 1
                    assert(not row.veto:IsShown(), "an enchant can be vetoed")
                    assert(not row.enchant.quest or not row.enchant.quest.level
                        or row.sub:GetText():find(ns.L["asks for level %d"]:format(50), 1, true), "the arcanum's quest")
                elseif row.step.source.where == "worn" then
                    assert(not row.veto:IsShown() and row.gain:GetText() == "", "a worn piece as one to get")
                elseif row.step.fixed then
                    assert(row.veto:IsShown() and row.gain:GetText() == "" and row.lasts:GetText() == ns.L["for PvP"],
                        "the PvP trinket as a scored piece")
                elseif row.lasts:GetText():find(ns.L["gives experience"], 1, true) then
                    warned = warned + 1
                end
            end
        end
        assert(lines == enchants and warned == quests, view .. ": enchants or quests' warnings missing")
        Check("the set by " .. view)
    end
    if not few then
        Click(frame.shop)
        local shop = frame.shop.popup
        local kit, enchant
        for _, item in ipairs(shop.items) do
            assert(not (item.enchant and item.enchant.quest), "an arcanum to buy")
            if item.enchant and item.enchant.buy then kit = item elseif item.enchant then enchant = item end
        end
        assert(kit and kit.id == 4265 and kit.count > 1, "the kit to buy, once for its pieces")
        assert(enchant and enchant.craft.recipe, "no enchant by its materials")
        Click(shop.make)
        local terms = table.concat(Fake.lists["TiboGearRoute: Tester"], " ")
        assert(terms:find('"Heavy Armor Kit";' .. kit.count, 1, true) and terms:find('"Strange Dust";3', 1, true),
            "the list lacks the kits or an enchant's materials: " .. terms)
        Click(frame.shop)
    end
    -- (each line with alternatives opens them under it, and closes them; each has its tooltip, what it
    -- changes and Use, which puts it in the set, its line then the way back; another character's have no Use)
    do
        local function Row(find)
            for _, row in ipairs(frame.rows) do
                if row._shown and find(row) then return row end
            end
        end
        local function Choices()
            local n = 0
            for _, row in ipairs(frame.rows) do
                if row._shown and row.choice then
                    n = n + 1
                    row._scripts.OnEnter(row)
                    row._scripts.OnClick(row, "LeftButton")
                    row._scripts.OnLeave(row)
                    assert(row.use:IsShown() and not row.veto:IsShown() and not row.accept:IsShown(), "an alternative's buttons")
                    assert(row.choice.fixed or row.gain:GetText():find(("%+.1f"):format(row.choice.diff), 1, true), "what an alternative changes")
                end
            end
            return n
        end
        local Modified = IsModifiedClick
        IsModifiedClick = function() return false end
        assert(Choices() == 0, "alternatives open by themselves")
        local expected, opened = 0, {}
        while true do
            local row = Row(function(r) return r.fold and not opened[r.fold] end)
            if not row then break end
            assert(row.sign:GetText() == "+", "a closed line's sign")
            opened[row.fold] = true
            expected = expected + #(row.enchant and row.enchant.more or row.step.alternatives)
            row._scripts.OnClick(row, "LeftButton")
        end
        assert(expected > 0 and Choices() == expected, "the alternatives shown: " .. Choices() .. " of " .. expected)
        Check("the set's alternatives")
        for _, enchant in ipairs({ false, true }) do
            local row = Row(function(r) return r.choice and (r.enchant ~= nil) == enchant end)
            if row then
                local id, spell, group, slot = row.choice.id, row.choice.spell, row.step.group, row.step.slot
                local function InSet(like)
                    for _, s in ipairs(ns.Core.result.steps) do
                        if s.group == group and s.slot == slot then
                            local of = enchant and s.enchant or s
                            return (enchant and of.spell == spell or not enchant and of.id == id) == like and of
                        end
                    end
                end
                Click(row.use)
                Pump()
                local of = InSet(true)
                assert(of and of.instead, "Use doesn't put it in the set")
                local own = Row(function(r) return not r.choice and (enchant and r.enchant or not enchant and not r.enchant and r.step) == of end)
                assert(own.lasts:GetText():find(ns.L["your pick"], 1, true), "the player's pick isn't told")
                own._scripts.OnEnter(own)
                own._scripts.OnLeave(own)
                local back = Row(function(r) return r.choice and r.choice.original end)
                assert(back and back.lasts:GetText():find(ns.L["the set's first pick"], 1, true), "no way back to the set's own")
                Check("the player's pick")
                Click(back.use)
                Pump()
                assert(InSet(false) and next(ns.Core.Swaps()) == nil, "the set's own doesn't come back")
            else
                assert(few, "no alternative to use")
            end
        end
        for place in pairs(opened) do
            local row = Row(function(r) return r.fold == place end)
            if row then row._scripts.OnClick(row, "LeftButton") end
        end
        assert(Choices() == 0, "the alternatives don't close")
        IsModifiedClick = Modified
    end
    -- (what the set looks for: on the bar while there is a PvP build to lean it by)
    do
        local api = ForeverLevelingBiS_API
        local version = api.version
        assert(not bar.lean:IsShown(), "a lean with no PvP build")
        api.version = 9
        ns.UI.Update()
        assert(bar.lean:IsShown(), "no lean on the bar")
        Check("what the set looks for")
        ns.Core.SetLean("stamina")
        ns.Core.Refresh()
        Pump()
        assert(ns.Core.Lean() == "stamina" and ns.Twink.Stamina(ns.Core.Lines()[1], 29) > 0, "Stamina weighs no more")
        ns.Core.SetLean(nil)
        assert(ns.Core.Lean() == "balanced", "the lean's default")
        api.version = version
        ns.Core.Refresh()
        Pump()
        result = ns.Core.result
    end
    -- (a piece that takes a profession the character lacks says so)
    for _, row in ipairs(frame.rows) do
        if row._shown and row.step and not row.enchant and row.step.source.type == "quest" then
            row.step.source.needs = { 356, 1 }
        end
    end
    ns.UI.Update()
    local told = 0
    for _, row in ipairs(frame.rows) do
        if row._shown and row.step and not row.enchant and row.step.source.needs then
            assert(row.sub:GetText():find(ns.L["needs %s (%d)"]:format(ns.L["Fishing"], 1), 1, true), "the profession a piece needs")
            told = told + 1
        end
    end
    assert(told > 0, "no piece that needs a profession")
    ns.SetData = data
    ns.Core.Veto(274445, true)
    ns.Core.Refresh()
    Pump()
    for _, s in ipairs(ns.Core.result.steps) do assert(not s.fixed, "a vetoed PvP trinket still in the set") end
    ns.Core.Veto(274445, false)
    Goal(0)
    assert(ns.Core.Twink() == nil and not ns.Core.result.twink and #ns.Core.result.steps == before,
        "Level up doesn't bring the route back")
    for k, v in pairs(was) do db[k] = v end
    ns.Core.Refresh()
    Pump()
    Check("the twink's set")
end

---------------------------------------------------------------- the window's size

-- The kit's grip resizes the window on both axes: drawn again while it is
-- held (the list's rows and the bar's lines as wide as the window lets
-- them), the size saved as it is let go and taken by a window made again,
-- every view and list sound at the smallest size and a larger one, with the
-- settings docked beside it; a double click forgets the size. (The list
-- follows the height by its anchors, which the mock doesn't resolve.)
do
    Open()
    frame._scripts.OnShow(frame) -- (the mock's Show runs no OnShow, which the kit lays the window out in)
    Pump()
    -- What lies on the list (its rows and headers) all as wide as it.
    local function ListFollows(width)
        local n = 0
        for _, f in ipairs(frames) do
            if f._parent == frame.list.content and f._shown then
                n = n + 1
                if f:GetWidth() ~= width - 34 then return false end
            end
        end
        return n > 0 and frame.list.content:GetWidth() == width - 34 and frame.message:GetWidth() == width - 94
    end
    -- Every control of the bar shown within it, More and Reset clear of
    -- the line they end, Buy and Undo veto clear of the grip's corner, and
    -- the status line's right end clear of them.
    local function Fits(width)
        for _, c in pairs(bar) do
            if type(c) == "table" and c.barX and c._shown and c.barX + c:GetWidth() > width - 2 * 12 - 8 + 0.01 then
                return false
            end
        end
        if bar.view.barY == bar.more.barY and bar.view.barX + bar.view:GetWidth() > bar.reset.barX - 4 then
            return false
        end
        local left = -22
        for _, b in ipairs({ frame.shop, frame.undo }) do
            if b._shown then
                local x = b._points[#b._points].x
                if x > -22 then return false end
                left = math.min(left, x - b:GetWidth())
            end
        end
        local note -- (the mock adds a point at each SetPoint: the last one counts)
        for _, p in ipairs(frame.note._points) do
            if p.point == "BOTTOMRIGHT" then note = p.x end
        end
        return note ~= nil and note <= left
    end
    local panel
    for _, f in ipairs(frames) do
        if f._parent == frame and f.close and f.scroll then panel = f end
    end
    assert(panel, "no settings panel")
    frame.GetLeft, frame.GetTop = function() return 100 end, function() return 700 end -- (the mock places nothing)
    local grip = frame.grip
    local function Drag(width, height)
        grip._scripts.OnMouseDown(grip, "LeftButton")
        frame:SetSize(width, height) -- (the game sizing it, and its OnSizeChanged)
        frame._scripts.OnSizeChanged(frame, width, height)
        grip._scripts.OnUpdate(grip, 0.016)
        assert(ListFollows(width) and Fits(width), ("the window held at %dx%d isn't drawn at that size"):format(width, height))
        grip._scripts.OnMouseUp(grip, "LeftButton")
        local size = TiboKitDB.sizes and TiboKitDB.sizes.TiboGearRouteFrame
        assert(size and size[1] == width and size[2] == height and frame:GetWidth() == width
            and frame:GetHeight() == height, ("let go at %dx%d, the size isn't saved"):format(width, height))
        Check(("resized to %dx%d"):format(width, height))
    end
    -- (the bar at its tallest: several specs, their mix, More's line and Reset)
    ns.db.multiSpec, ns.db.specMix, ns.db.advancedOpen, ns.db.maxQuality = true, "average", true, 3
    for _, line in ipairs(ns.Core.Lines()) do ns.Core.SelectLine(line.key, true) end
    ns.Core.Refresh()
    Pump()
    local barRows = {}
    for _, size in ipairs({ { 544, 460 }, { 760, 700 } }) do
        local width = size[1]
        Drag(width, size[2])
        barRows[width] = frame.bar:GetHeight()
        for _, docked in ipairs({ false, true }) do
            if docked then ns.Settings.Show() else ns.Settings.Hide() end
            assert(panel:IsShown() == docked, "the settings panel isn't " .. (docked and "shown" or "hidden"))
            for _, view in ipairs({ "level", "slot", "source", "dungeon" }) do
                for _, range in ipairs({ "all", "now", "soon" }) do
                    ns.db.view, ns.db.range = view, range
                    ns.UI.Update()
                    Check(("view %s, %s at %dx%d, the settings %s"):format(view, range, width, size[2],
                        docked and "docked" or "hidden"))
                end
            end
        end
        for _, chip in ipairs(bar.sources) do
            Click(chip.chevron)
            local at = chip.popup._points[#chip.popup._points] -- (the mock keeps every point: the last one counts)
            assert(chip.popup:IsShown() and Fits(width) and at.x + chip.popup:GetWidth() <= width - 2 * 12,
                "a chip's pop-up at " .. width .. ", or past the bar's right edge")
            Click(chip.chevron)
        end
        assert(ListFollows(width) and Fits(width), "a view isn't drawn at " .. width)
        if frame.shop:IsShown() then
            Click(frame.shop)
            assert(frame.shop.popup:IsShown(), "Buy's pop-up at " .. width)
            Click(frame.shop)
        end
        Click(frame.filters)
        Click(frame.filters)
        ns.Core.Veto(1104, true)
        Pick(ns.L["Vetoed (%d)"]:format(1))
        assert(ListFollows(width), "the vetoed list isn't drawn at " .. width)
        Pick(ns.L["Crafts"])
        Pick(ns.L["Route"])
        ns.Core.Veto(1104, false)
        ns.UI.Update()
        Check(("every list at %dx%d"):format(width, size[2]))
    end
    assert(barRows[760] < barRows[544], "the bar's lines don't take a wider window's room")
    ns.db.multiSpec, ns.db.specMix, ns.db.advancedOpen = DEFAULTS.multiSpec, DEFAULTS.specMix, DEFAULTS.advancedOpen
    ns.db.maxQuality, ns.db.view, ns.db.range = DEFAULTS.maxQuality, DEFAULTS.view, DEFAULTS.range
    ns.Core.SelectLine(ns.Core.Lines()[1].key, true)
    ns.Core.Refresh()
    Pump()

    -- A window made again (UI.lua loaded once more, on a table of its own)
    -- takes the saved size, its list as wide as that.
    local made, panelOpen = #frames, ns.db.panelOpen
    local globals = { SlashCmdList.TIBOGEARROUTE, SLASH_TIBOGEARROUTE1, SLASH_TIBOGEARROUTE2, TiboGearRouteFrame }
    local again = setmetatable({}, { __index = ns })
    ns.db.panelOpen = false
    assert(loadfile("UI.lua"))("TiboGearRoute", again)
    again.UI.Toggle()
    local remade = again.UI.Frame()
    remade._scripts.OnShow(remade) -- (its first showing: the kit lays it out at the saved size)
    Pump()
    Check("a window made again, shown")
    assert(remade ~= frame and remade:GetWidth() == 760 and remade:GetHeight() == 700
        and remade.list.content:GetWidth() == 760 - 34, "a window made again doesn't take the saved size")
    Check("a window made again")
    remade:Hide()
    for i = #frames, made + 1, -1 do
        frames[i]._events = {}
        frames[i] = nil
    end
    SlashCmdList.TIBOGEARROUTE, SLASH_TIBOGEARROUTE1, SLASH_TIBOGEARROUTE2, TiboGearRouteFrame = unpack(globals, 1, 4)
    ns.db.panelOpen = panelOpen

    -- A double click on the grip: the default size again, the size forgotten.
    grip._scripts.OnDoubleClick(grip, "LeftButton")
    ns.UI.Update()
    assert(frame:GetWidth() == 580 and frame:GetHeight() == 642 and TiboKitDB.sizes.TiboGearRouteFrame == nil
        and ListFollows(580) and Fits(580), "a double click on the grip doesn't give the window its default size back")
    frame.GetLeft, frame.GetTop = nil, nil
    Check("the window's size")
end

---------------------------------------------------------------- open-world drops

-- A step whose piece an open-world creature drops, and one exchanged for what it drops, in every view.
do
    local step, view = ns.Core.result.steps[1], ns.db.view
    local source = step.source
    for _, case in ipairs({ { { type = "drop", level = 1, name = "Swiftmane", rank = 2, zone = "The Barrens" }, ns.L["rare elite"] },
        { { type = "drop", level = 1, name = "Nightveiled Rotheap", rank = 1, token = 279537, to = "Rethiel", tokenPrice = 2250 }, "Rethiel" } }) do
        step.source = case[1]
        for _, v in ipairs({ "slot", "source", "dungeon", "level" }) do
            ns.db.view = v
            ns.UI.Update()
            local told = false
            for _, row in ipairs(ns.UI.Frame().rows) do
                if row._shown and row.step == step then
                    row._scripts.OnEnter(row)
                    row._scripts.OnLeave(row)
                    local text = row.sub:GetText()
                    told = told or text:find(ns.L["Open-world drop"], 1, true) and text:find(case[1].name, 1, true) and text:find(case[2], 1, true)
                end
            end
            assert(told, v .. ": an open-world drop isn't told")
        end
    end
    step.source, ns.db.view = source, view
    ns.UI.Update()
    Check("open-world drops")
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

for _, key in ipairs({ "swapping", "addons", "display" }) do
    ns.db.settingsOpen = key
    ns.Settings.Update()
    FireAll("section " .. key)
end
-- (the vetoed list: its rows' Accept buttons)
ns.Core.Veto(1104, true)
ns.Core.Veto("1402:12722", true)
Pick(ns.L["Vetoed (%d)"]:format(2))
assert(not ns.UI.Frame().shop:IsShown() and not ns.UI.Frame().bar:IsShown(), "Buy or the filters show over the vetoed list")
FireAll("vetoed list")
Pick(ns.L["Route"])
assert(ns.UI.Frame().bar:IsShown() and ns.UI.Frame().bar.view:IsShown() and ns.UI.Frame().bar.more:IsShown(), "the filters don't come back with the route")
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
