-- Development tool, not part of the addon: loads TiboKit and the addon
-- against the widget mock of TiboRoleBind's preview tool, with a stand-in for
-- Hekili holding the priorities the installed Hekili Forever ships. It opens
-- the window with a report, an edit waiting for an answer and edits to
-- discard, and clicks every button; drags its grip on both axes (its base size
-- on any screen first, the cards following, the least size, the size saved and
-- taken when the window is made again). Exits non-zero if anything raised an
-- error, a size or a layout is not as expected, or the window's title is not in
-- the run's language.
-- Usage (from the addon's folder, needs LuaJIT or Lua 5.1):
--   luajit tools/ui_smoke.lua "<path to Interface/AddOns>" [esES]
-- License: GPL-3.0-or-later.
local ADDONS, LOCALE = assert(arg[1], "path to Interface/AddOns"):gsub("/*$", "/"), arg[2] or "enUS"

local function Read(path)
    local file = assert(io.open(path, "rb"))
    local text = file:read("*a")
    file:close()
    return text
end

-- The mock is the part of the preview tool before it loads TiboKit and TiboRoleBind.
local preview = Read("../TiboRoleBind/tools/preview.lua")
local cut = assert(preview:find("\n-- TiboKit first", 1, true), "mock marker not found in preview.lua")
arg = { [0] = arg[0], ".", LOCALE, "ROGUE" } -- (the mock reads its locale and class from arg)
assert(loadstring(preview:sub(1, cut), "=mock"))()

local frames = {}
local Create = CreateFrame
function CreateFrame(...)
    local w = Create(...)
    w._events = {}
    w.RegisterEvent = function(self, event) self._events[event] = true end
    w.UnregisterEvent = function(self, event) self._events[event] = nil end
    frames[#frames + 1] = w
    return w
end
geterrorhandler = function() return function(message) error(message, 0) end end
hooksecurefunc = function() end

-- Hekili: the rogue's built-ins, decoded with Hekili's own libraries.
strmatch, strfind, strsub, strlen, strbyte, strchar, format, gsub, tconcat =
    string.match, string.find, string.sub, string.len, string.byte, string.char, string.format, string.gsub, table.concat
dofile(ADDONS .. "Hekili/Libs/LibStub/LibStub.lua")
dofile(ADDONS .. "Hekili/Libs/LibDeflate/LibDeflate.lua")
dofile(ADDONS .. "Hekili/Libs/AceSerializer-3.0/AceSerializer-3.0.lua")
local Deflate, Serializer = LibStub("LibDeflate"), LibStub("AceSerializer-3.0")
local packs, specs = {}, {}
for name, date, text in Read(ADDONS .. "Hekili_Rogue/Rogue.lua"):gmatch('RegisterPack%(%s*"([^"]+)",%s*(%d+),%s*%[%[(.-)%]%]') do
    local ok, value = Serializer:Deserialize(Deflate:DecompressDeflate(Deflate:DecodeForPrint(text:gsub("%s", ""):sub(8))))
    assert(ok, value)
    local pack = value.payload
    pack.builtIn, pack.version = true, tonumber(date)
    packs[name], specs[pack.spec] = pack, true
end
Hekili = {
    DB = { profile = { packs = packs }, GetCurrentProfile = function() return "Default" end },
    Class = { specs = specs },
    RestoreDefaults = function() end, LoadScripts = function() end, EmbedPackOptions = function() end,
}

local kitNs, ns = {}, {}
for line in io.lines("../TiboKit/TiboKit.toc") do
    if line:match("%.lua$") then assert(loadfile("../TiboKit/" .. (line:gsub("\\", "/"))))("TiboKit", kitNs) end
end
for line in io.lines("TiboHekiliPacks.toc") do
    if line:match("%.lua$") then assert(loadfile(line))("TiboHekiliPacks", ns) end
end

local function Send(event)
    for _, f in ipairs(frames) do
        if f._events[event] and f._scripts.OnEvent then f._scripts.OnEvent(f, event) end
    end
end
-- Every button of the window now shown, clicked once; returns how many.
local function ClickAll()
    local clicked = 0
    for _, f in ipairs(frames) do
        if f._kind == "Button" and f._shown and f._scripts.OnClick and f._parent ~= TiboHekiliPacksFrame then
            local owner = f._parent
            while owner and owner ~= TiboHekiliPacksFrame do owner = owner._parent end
            if owner then
                f._scripts.OnClick(f)
                clicked = clicked + 1
            end
        end
    end
    return clicked
end
local function Find(list, action)
    for index, entry in ipairs(list) do
        if entry.action == action then return entry, index end
    end
end

-- Login: the priorities are built and the window opens with its reports.
Send("PLAYER_ENTERING_WORLD")
assert(TiboHekiliPacksFrame and TiboHekiliPacksFrame:IsShown(), "the window did not open at login")
TiboHekiliPacksFrame._scripts.OnHide(TiboHekiliPacksFrame)

-- The player edits a line; Hekili then ships a version that changes it and drops another the player added after.
local SOURCE, NAME = "Combat (wowsims.com)", "Combat + PvP stunlock"
local lists = packs[NAME].lists
Find(lists.pve, "riposte").criteria = "mine.riposte"
Find(lists.pve, "garrote").criteria = "mine.garrote"
table.insert(lists.pve, select(2, Find(lists.pve, "kick")) + 1, { action = "feint", criteria = "mine.feint", enabled = true })
Find(packs[SOURCE].lists.default, "riposte").criteria = "hekili.riposte"
table.remove(packs[SOURCE].lists.default, select(2, Find(packs[SOURCE].lists.default, "kick")))
packs[SOURCE].version = packs[SOURCE].version + 1
TiboHekiliPacksImmune = { garrote = { Skeleton = true } } -- a learned immunity: its Forget button is clicked below
InCombatLockdown = function() return true end
Send("PLAYER_ENTERING_WORLD")
InCombatLockdown = function() return false end
Send("PLAYER_REGEN_ENABLED")
assert(#TiboHekiliPacksDB.Default[NAME].pending == 2, "expected two edits waiting")

-- The window's size: its base until the player drags the grip, on any screen; a
-- drag on both axes saved, the cards laid out at the new width; at the least
-- width every row of answer buttons still inside its card.
TiboKitDB = TiboKitDB or {}
-- Whether `w` is `width` by `height` with its column of cards, their lines and
-- their buttons at that width (a card's lines and buttons end INSET, 14, in).
local function Sized(w, width, height)
    local column = width - 42
    local ok = w:GetWidth() == width and w:GetHeight() == height and w.scroll.content:GetWidth() == column
    for _, card in ipairs(w.cards) do
        if card._shown then
            ok = ok and card:GetWidth() == column
            for _, part in ipairs(card.texts) do
                ok = ok and (not part._shown or part._points[1].x + part:GetWidth() == column - 14)
            end
            for _, part in ipairs(card.buttons) do
                ok = ok and (not part._shown or part._points[1].x + part:GetWidth() <= column - 14)
            end
        end
    end
    return ok
end
local window = TiboHekiliPacksFrame
-- (the mock's Show runs no OnShow, where the kit sizes the window and starts telling onResize)
window._scripts.OnShow(window)
assert(Sized(window, 640, 480), "the window does not open at its base size, 640 by 480")
UIParent._w, UIParent._h = 2838, 1200
window:Fit()
assert(Sized(window, 640, 480), "a big screen gave the window another size than its base")
local list = {}
for _, p in ipairs(window.scroll._points) do list[p.point] = p.rel == window end
assert(list.TOPLEFT and list.BOTTOMRIGHT, "the list does not follow the window's edges")
window.GetLeft, window.GetTop = function() return 100 end, function() return 1000 end -- (the mock places nothing)
-- The player drags the grip to `width` by `height` and lets go.
local function Drag(width, height)
    local grip = window.grip
    grip._scripts.OnMouseDown(grip, "LeftButton")
    window:SetSize(width, height) -- (the game sizing it, and its OnSizeChanged)
    window._scripts.OnSizeChanged(window, width, height)
    grip._scripts.OnUpdate(grip, 0.016)
    grip._scripts.OnMouseUp(grip, "LeftButton")
end
local function SavedAt(width, height)
    local size = TiboKitDB.sizes and TiboKitDB.sizes.TiboHekiliPacksFrame
    return size and size[1] == width and size[2] == height
end
Drag(1000, 700)
assert(Sized(window, 1000, 700) and SavedAt(1000, 700), "a drag to 1000 by 700 did not lay out or save the window")
Drag(300, 200)
assert(Sized(window, 400, 300) and SavedAt(400, 300), "a drag under the least size did not stop at 400 by 300,"
    .. " its buttons inside the cards")
Drag(800, 560)
assert(Sized(window, 800, 560) and SavedAt(800, 560), "a drag to 800 by 560 did not lay out or save the window")
window.GetLeft, window.GetTop = nil, nil
UIParent._w, UIParent._h = 1366, 768
local shown = 0
for _, f in ipairs(frames) do
    if f._kind == "Button" and f._shown and f._scripts.OnClick then shown = shown + 1 end
end
-- Answers and discards redraw the window, so click until nothing is left to click but what stays.
local total = 0
for _ = 1, 6 do
    total = total + ClickAll()
end
assert(total > 0, "no button was clicked")
assert(#TiboHekiliPacksDB.Default[NAME].pending == 0, "the answers were not taken")
assert(not TiboHekiliPacksImmune.garrote.Skeleton, "the immune target was not forgotten")
SlashCmdList.TIBO("hekili")
-- The window drawn in the client's language (none chosen in TiboKitDB).
local title = LOCALE == "esES" and "Prioridades de Hekili" or "Hekili priorities"
local titled = false
for _, w in ipairs(PREVIEW_MOCK.all) do
    titled = titled or w._kind == "FontString" and w._text == title
end
assert(titled, "the window's title is not " .. title)
-- Made again, as after a reload: the size the player saved.
local again = {}
for line in io.lines("TiboHekiliPacks.toc") do
    if line:match("%.lua$") then assert(loadfile(line))("TiboHekiliPacks", again) end
end
SlashCmdList.TIBO("hekili")
assert(TiboHekiliPacksFrame ~= window, "the window was not made again")
window = TiboHekiliPacksFrame
window._scripts.OnShow(window)
assert(Sized(window, 800, 560), "made again, the window does not take its saved size, 800 by 560")
io.write(("ok: %d clicks, %s\n"):format(total, LOCALE))
