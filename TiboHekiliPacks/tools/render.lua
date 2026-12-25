-- Development tool, not part of the addon: draws the window for the render
-- tool (tools/render.sh at the repository root), fed as tools/ui_smoke.lua
-- feeds it: a rogue's priorities from the installed Hekili Forever, first as
-- the window opens at login with what the first build did, then with two of
-- the player's edits waiting for an answer after Hekili changed the lines
-- under them. Loads TiboKit and the addon against TiboRoleBind's game mock
-- (the top of its tools/preview.lua) and its render engine
-- (TiboRoleBind/tools/draw.lua).
-- Usage (from the addon's folder, needs LuaJIT or Lua 5.1):
--   luajit tools/render.lua <outDir> "<path to Interface/AddOns>" [locale] [theme]
-- Writes <outDir>/TiboHekiliPacks/*.svg and index.part.html.
-- License: GPL-3.0-or-later.

local OUT = assert(arg[1], 'usage: luajit tools/render.lua <outDir> "<path to Interface/AddOns>" [locale] [theme]')
local ADDONS = assert(arg[2], "path to Interface/AddOns"):gsub("/*$", "/")
local LOCALE, THEME = arg[3] or "enUS", arg[4] or "dark"

local function Read(path)
    local file = assert(io.open(path, "rb"))
    local text = file:read("*a")
    file:close()
    return text
end

-- The mock is the part of the preview tool before it loads TiboKit and TiboRoleBind.
local preview = Read("../TiboRoleBind/tools/preview.lua")
local cut = assert(preview:find("\n-- TiboKit first", 1, true), "mock marker not found in preview.lua")
arg = { [0] = "render", OUT, LOCALE, "ROGUE" } -- (the mock reads its locale and class from arg)
assert(loadstring(preview:sub(1, cut), "=mock"))()
local Draw = dofile("../TiboRoleBind/tools/draw.lua").Setup({ out = OUT .. "/TiboHekiliPacks", addon = "TiboHekiliPacks",
    locale = LOCALE })
local NOW = 1764000000
time = function() return NOW end
date = function(format) return os.date("!" .. (format or "%c"):gsub("^!", ""), NOW) end
geterrorhandler = function() return function(message) error(message, 0) end end
hooksecurefunc = function() end

-- Hekili: the rogue's built-ins, decoded with Hekili's own libraries (as
-- tools/ui_smoke.lua builds it).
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
Draw.Theme(THEME)
for line in io.lines("TiboHekiliPacks.toc") do
    if line:match("%.lua$") then assert(loadfile((line:gsub("\\", "/"))))("TiboHekiliPacks", ns) end
end
Draw.Fire("ADDON_LOADED", "TiboKit")
Draw.Fire("ADDON_LOADED", "TiboHekiliPacks")
Draw.Fire("PLAYER_LOGIN")

local function Shot(file, tab)
    Draw.Pump()
    Draw.Settle()
    Draw.Render(file, { window = "Hekili priorities (/tibo hekili)", tab = tab, roots = { TiboHekiliPacksFrame },
        scale = 1 })
end

-- Login: the priorities are built and the window opens with its reports.
Draw.Fire("PLAYER_ENTERING_WORLD")
assert(TiboHekiliPacksFrame and TiboHekiliPacksFrame:IsShown(), "the window did not open at login")
Shot("login", "At login, after the first build")
TiboHekiliPacksFrame:Hide()

-- The player edits a line; Hekili then ships a version that changes it and
-- drops another the player added after (tools/ui_smoke.lua's edits).
local function Find(list, action)
    for index, entry in ipairs(list) do
        if entry.action == action then return entry, index end
    end
end
local SOURCE, NAME = "Combat (wowsims.com)", "Combat + PvP stunlock"
local lists = packs[NAME].lists
Find(lists.pve, "riposte").criteria = "mine.riposte"
Find(lists.pve, "garrote").criteria = "mine.garrote"
table.insert(lists.pve, select(2, Find(lists.pve, "kick")) + 1, { action = "feint", criteria = "mine.feint", enabled = true })
Find(packs[SOURCE].lists.default, "riposte").criteria = "hekili.riposte"
table.remove(packs[SOURCE].lists.default, select(2, Find(packs[SOURCE].lists.default, "kick")))
packs[SOURCE].version = packs[SOURCE].version + 1
InCombatLockdown = function() return true end
Draw.Fire("PLAYER_ENTERING_WORLD")
InCombatLockdown = function() return false end
Draw.Fire("PLAYER_REGEN_ENABLED")
assert(TiboHekiliPacksFrame:IsShown(), "the window did not open after the rebuild")
Shot("pending", "After a Hekili update, two edits waiting for an answer")

Draw.Tour(TiboHekiliPacksFrame, "window", "The window (/tibo hekili)")

Draw.Finish()
