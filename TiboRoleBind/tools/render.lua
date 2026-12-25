-- Development tool, not part of the addon: draws TiboRoleBind's windows for
-- the render tool (tools/render.sh at the repository root): the window on
-- each tab (a rogue knowing every spell, the E key or the mouse's G7 button
-- selected, as tools/preview.lua draws it), the Keyboard and Roles tabs
-- again at a size a player could drag it to (1280 by 720), the overlay with
-- a key in each state, the welcome panel and the /trb check box. Loads TiboKit, TiboHub
-- and the addon against the game mock (the top of tools/preview.lua) and the
-- render engine (tools/draw.lua).
-- Usage (from the project root, needs LuaJIT or Lua 5.1):
--   luajit tools/render.lua <outDir> [locale] [theme]
-- Writes <outDir>/TiboRoleBind/*.svg and index.part.html.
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
local preview = Read("tools/preview.lua")
local cut = assert(preview:find("\n-- TiboKit first", 1, true), "mock marker not found in preview.lua")
arg = { [0] = "render", OUT, LOCALE, "ROGUE" } -- (the mock reads its locale and class from arg)
assert(loadstring(preview:sub(1, cut), "=mock"))()
local Draw = dofile("tools/draw.lua").Setup({ out = OUT .. "/TiboRoleBind", addon = "TiboRoleBind", locale = LOCALE })
local NOW = 1764000000
time = function() return NOW end
date = function(format) return os.date("!" .. (format or "%c"):gsub("^!", ""), NOW) end

-- TiboKit, TiboHub, then the addon, as the game loads them.
local kitNs, ns = {}, {}
for line in io.lines("../TiboKit/TiboKit.toc") do
    if line:match("%.lua$") then assert(loadfile("../TiboKit/" .. (line:gsub("\\", "/"))))("TiboKit", kitNs) end
end
Draw.Theme(THEME)
for line in io.lines("../TiboHub/TiboHub.toc") do
    if line:match("%.lua$") then assert(loadfile("../TiboHub/" .. line))("TiboHub", {}) end
end
for line in io.lines("TiboRoleBind.toc") do
    if line:match("%.lua$") then assert(loadfile((line:gsub("\\", "/"))))("TiboRoleBind", ns) end
end
Draw.Fire("ADDON_LOADED", "TiboKit")
Draw.Fire("ADDON_LOADED", "TiboRoleBind")
Draw.Fire("PLAYER_LOGIN")
TiboRoleBindDB.mouse = "G502X"
TiboRoleBindDB.welcomed = true -- (the welcome panel is drawn on its own below)
ns.ApplyBindings()
local L = ns.L

-- The window, on each tab.
local function Tab(name)
    for _, w in ipairs(PREVIEW_MOCK.all) do
        if w._frame and w.text and w.text._text == L[name] and w._scripts.OnClick and w.tabId == name then
            return w
        end
    end
    error("no tab " .. name)
end
-- Selects the E key or the G7 button, where shown.
local function Select()
    for _, w in ipairs(PREVIEW_MOCK.all) do
        if w._frame and w:IsVisible() and ((w.keyDef and w.keyDef[1] == "E") or (w.mouseDef and w.mouseDef.id == "G7")) then
            w._scripts.OnClick(w, "LeftButton")
        end
    end
end
local function Shot(file, tab)
    Draw.Pump()
    Draw.Settle()
    Draw.Render(file, { window = "Main window (/trb)", tab = L[tab], roots = { TiboRoleBindFrame }, scale = 1 })
end
SlashCmdList.TIBOROLEBIND("")
for _, tab in ipairs({ "Keyboard", "Mouse", "Roles", "Visuals", "Share", "General" }) do
    local button = Tab(tab)
    button._scripts.OnClick(button, "LeftButton")
    if tab == "Keyboard" or tab == "Mouse" then
        Select()
    end
    Shot(tab:lower(), tab)
end
Draw.Tour(TiboRoleBindFrame, "window", "Main window (/trb)")
-- Larger, as saved by the grip, then back to its base size.
TiboKitDB = TiboKitDB or {}
TiboKitDB.sizes = TiboKitDB.sizes or {}
TiboKitDB.sizes.TiboRoleBindFrame = { 1280, 720 }
TiboRoleBindFrame:Fit()
for _, tab in ipairs({ "Keyboard", "Roles" }) do
    local button = Tab(tab)
    button._scripts.OnClick(button, "LeftButton")
    Draw.Pump()
    Draw.Settle()
    Draw.Render(tab:lower() .. "-1280", { window = "Main window (/trb)", tab = L[tab] .. ", 1280 by 720",
        roots = { TiboRoleBindFrame }, scale = 1 })
end
TiboKitDB.sizes.TiboRoleBindFrame = nil
TiboRoleBindFrame:Fit()

-- The overlay, with one icon in each state so the looks can be compared:
-- cannot be cast, no power, out of range, recommended, just pressed,
-- recommended with Shift (as tools/preview.lua draws it).
do
    local icons = {}
    for _, w in ipairs(PREVIEW_MOCK.all) do
        if w.ring and w.tex and w:IsVisible() and w.spell and #icons < 5 then
            icons[#icons + 1] = w
        end
    end
    local state = {}
    for index, name in ipairs({ "unusable", "nopower", "range" }) do
        state[icons[index].spell] = name
    end
    C_Spell.IsSpellUsable = function(name)
        return state[name] == nil or state[name] == "range", state[name] == "nopower"
    end
    C_Spell.IsSpellInRange = function(name) return state[name] ~= "range" end
    TiboRoleBind.API.v1.SetHint("preview", icons[4].spell)
    local plain = {}
    for _, row in ipairs(ns.Plan()) do
        if row.key and row.action and row.action.kind == "spell" and not row.key:find("^SHIFT%-") then
            plain[(row.action.clauses or { row.action })[1].name] = true
        end
    end
    for _, row in ipairs(ns.Plan()) do
        local name = row.action and row.action.kind == "spell" and (row.action.clauses or { row.action })[1].name
        if row.key and row.key:find("^SHIFT%-") and name and not plain[name] then
            TiboRoleBind.API.v1.SetHint("preview shift", name, 0.35, 1, 0.45)
            break
        end
    end
    ns.UpdateHUD(ns.Plan())
    for _, row in ipairs(ns.Plan()) do
        if row.key and row.action and row.action.clauses and row.action.clauses[1].name == icons[5].spell then
            ns.FlashKey(row.key)
            break
        end
    end
    Draw.Settle()
    Draw.Render("overlay", { window = "Overlay", tab = "drawn 3 times as big", roots = { TiboRoleBindHUD }, zoom = 3,
        free = true })
end

-- The welcome panel (/trb welcome) and the check box (/trb check), each on
-- its own.
TiboRoleBindFrame:Hide()
TiboRoleBindHUD:Hide()
ns.ShowWelcome()
Draw.Pump()
Draw.Settle()
Draw.Render("welcome", { window = "Welcome panel (/trb welcome)", roots = { TiboRoleBindWelcomeFrame }, scale = 1 })
TiboRoleBindWelcomeFrame:Hide()
ns.ShowCheck()
Draw.Pump()
Draw.Settle()
Draw.Render("check", { window = "Check box (/trb check)", roots = { TiboRoleBindCheckFrame }, scale = 1 })

Draw.Finish()
