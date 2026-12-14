-- Development tool, not part of the addon: loads TiboKit and the addon
-- against the widget mock of TiboRoleBind's preview tool, with a stand-in for
-- Hekili holding the priorities the installed Hekili Forever ships. It opens
-- the window with a report, an edit waiting for an answer and edits to
-- discard, and clicks every button. Exits non-zero if anything raised an error.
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
io.write(("ok: %d clicks, %s\n"):format(total, LOCALE))
