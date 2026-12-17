-- Development tool, not part of the addon: draws the window for the render
-- tool (tools/render.sh at the repository root), in the small fixed world of
-- tools/fakes.lua: the window in each view, with a chip's pop-up open (then
-- the longer pop-ups alone), with More's line (one of its filters changed,
-- for its count) and its slots' pop-up, with
-- the bar folded away, then with the route settings docked beside it, each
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

Draw.Finish()
