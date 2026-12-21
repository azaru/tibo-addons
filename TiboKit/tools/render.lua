-- Development tool, not part of the addon: draws the kit's own window,
-- /tibo rested, with four made-up characters, at its own size and at one
-- the player gave it, for the render tool (tools/render.sh at the
-- repository root). Loads the kit against
-- TiboRoleBind's game mock (the top of TiboRoleBind/tools/preview.lua) and
-- its render engine (TiboRoleBind/tools/draw.lua).
-- Usage (from the TiboKit folder, needs LuaJIT or Lua 5.1):
--   luajit tools/render.lua <outDir> [locale] [theme]
-- Writes <outDir>/TiboKit/*.svg and index.part.html.
-- License: GPL-3.0-or-later.

local OUT = assert(arg[1], "usage: luajit tools/render.lua <outDir> [locale] [theme]")
local LOCALE, THEME = arg[2] or "enUS", arg[3] or "dark"

local function Read(path)
    local file = assert(io.open(path))
    local text = file:read("*a")
    file:close()
    return text
end

-- The mock: everything in preview.lua before it loads TiboKit and TiboRoleBind.
local preview = Read("../TiboRoleBind/tools/preview.lua")
local cut = assert(preview:find("\n-- TiboKit first", 1, true), "mock marker not found in preview.lua")
arg = { [0] = "render", OUT, LOCALE } -- (the mock reads its locale from arg)
assert(loadstring(preview:sub(1, cut), "=mock"))()
local Draw = dofile("../TiboRoleBind/tools/draw.lua").Setup({ out = OUT .. "/TiboKit", addon = "TiboKit",
    locale = LOCALE })

-- A fixed clock, and the game's class colours for the names.
local NOW = 1764000000
time = function() return NOW end
RAID_CLASS_COLORS = { MAGE = { colorStr = "ff3fc7eb" }, ROGUE = { colorStr = "fffff468" },
    PALADIN = { colorStr = "fff48cba" }, WARRIOR = { colorStr = "ffc69b6d" } }
UnitClass = function() return "Mage", "MAGE" end
UnitXPMax = function() return 1 end -- (the mock's 0 reads as an XP bar not loaded yet)

local kit = {}
for line in io.lines("TiboKit.toc") do
    if line:match("%.lua$") then assert(loadfile((line:gsub("\\", "/"))))("TiboKit", kit) end
end
Draw.Theme(THEME)

-- The account: this character at the top level, and three alts on the same
-- realm and faction (made up), one resting with its Well Rested rank read,
-- one away, one never scanned; the rank set by hand for the others.
TiboKitDB = { wellRested = 2, characters = { ["Realm-Alliance"] = {
    Preview = { class = "MAGE" },
    Brightwing = { class = "PALADIN", wellRested = 5,
        rested = { xp = 21000, bar = 48000, level = 34, resting = true, at = NOW - 30 * 3600 } },
    Coldmoor = { class = "ROGUE", rested = { xp = 4000, bar = 98000, level = 52, resting = false, at = NOW - 50 * 3600 } },
    Dunstan = { class = "WARRIOR" },
} } }
Draw.Fire("ADDON_LOADED", "TiboKit")
Draw.Fire("PLAYER_LOGIN")

TiboKit.ShowRested()
Draw.Pump()
Draw.Settle()
Draw.Render("rested", { window = "/tibo rested", roots = { TiboKitRestedFrame }, scale = 1 })

-- The same window at a size the player gave it with its grip: narrower,
-- with room for these lines, and two of them in view, the rest scrolled.
TiboKitDB.sizes = { TiboKitRestedFrame = { 900, TiboKit.HEADER + 34 + 32 + 2 * 18 } }
TiboKit.ShowRested()
Draw.Pump()
Draw.Settle()
Draw.Render("rested-resized", { window = "/tibo rested", tab = "Resized with its grip to 900 wide, two lines tall",
    roots = { TiboKitRestedFrame }, scale = 1 })
Draw.Finish()
