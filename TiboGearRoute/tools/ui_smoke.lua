-- Development tool, not part of the addon: loads TiboKit and the addon
-- against the widget mock of TiboRoleBind's preview tool and tools/fakes.lua,
-- opens the window and its settings, runs the slash commands, checks the
-- window's old saved place is handed to TiboKit, checks the bar (each
-- chip's pop-up, the Filters button, More's line, both resets, a gone open
-- section), the switch for a character's own settings (its copy apart from
-- the account's, kept when off, defaulted when lacking a key, read only
-- once the name is known), the shopping list (Buy's pop-up, empty and with items, the list
-- Make list makes, the route worked out again after new prices, and "only my
-- last scan" after a full scan), what the price caps leave out (its group,
-- its rows' gold per point and tooltip; a craft's, by its materials, not in
-- Buy's pop-up), the route worked out again when SkillUp says it has
-- loaded, what the levels rule skips (its switch, its group, not in Buy's
-- pop-up), and fires every script of every frame. Exits non-zero if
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
    filtersFolded = true, advancedOpen = true, multiSpec = true, specMix = true }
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
    assert(not shop:IsShown(), "the pop-up stays open after Make list")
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
    Click(frame.shop)
    Click(shop.ticks[at])
    Click(shop.make)
    assert(#Fake.lists[name] == #shop.items, "Make list leaves out an item left out by price once ticked")
    Fake.level = 20
    ns.Core.Defaults(ns.UI.FILTERS)
    ns.db.auction, ns.db.vendors, ns.db.showPerPoint = true, true, false
    ns.Core.Refresh()
    Pump()
end
Check("what the price caps leave out")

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
    Pump()
end
Check("what the levels rule skips")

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
ns.UI.Frame().vetoed._scripts.OnClick(ns.UI.Frame().vetoed, "LeftButton")
FireAll("vetoed list")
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
