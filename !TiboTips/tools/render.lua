-- Development tool, not part of the addon: draws TiboTips' windows for the
-- render tool (tools/render.sh at the repository root), with fixed data:
-- sixteen made-up addons that registered tooltip callbacks (eleven on item
-- tooltips, one of them switched off for items, two for every kind, three with
-- line calls), two registrations no addon could be named for and three of the
-- game's; five item tooltips and a unit tooltip hovered with the window open,
-- through the addon's own gate (the newest item: four lines of the game's, five
-- addons' blocks, one repeating another's line, and the one off). Pictures: the
-- Items tab, the same at the window's least size and at 1300 by 800, the Items
-- tab with one line hidden by its check box, with a line behind Ctrl, an addon
-- behind Shift for items and the repeated line hidden (also at the least size),
-- a line's right-click menu open, the options panel open, the Units tab, the
-- Spells tab with nothing hovered yet, Game's own lines, the Items tab after
-- /tibotips off with labels on, and the report.
-- Loads TiboKit and the addon against TiboRoleBind's game mock (the top of
-- its tools/preview.lua) and its render engine (TiboRoleBind/tools/draw.lua),
-- with stand-ins of its own for TooltipDataProcessor (keeping the gated
-- callbacks, to run them), debugstack, C_AddOns and the tooltips.
-- Usage (from the addon's folder, needs LuaJIT or Lua 5.1):
--   luajit tools/render.lua <outDir> [locale] [theme]
-- Writes <outDir>/!TiboTips/*.svg and index.part.html.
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
local Draw = dofile("../TiboRoleBind/tools/draw.lua").Setup({ out = OUT .. "/!TiboTips", addon = "!TiboTips",
    locale = LOCALE })

-- The game's registration functions, keeping each callback with its kind; the
-- addon folder the next registration comes from; TiboKit loaded before this addon.
local got = {}
TooltipDataProcessor = { AllTypes = "ALL" }
for _, name in ipairs({ "AddTooltipPostCall", "AddLinePreCall", "AddLinePostCall" }) do
    TooltipDataProcessor[name] = function(kind, fn) got[#got + 1] = { func = name, kind = kind, fn = fn } end
end
local folder
debugstack = function()
    return '[string "@Interface/AddOns/!TiboTips/Core.lua"]:120: in function <...>\n'
        .. (folder and ('[string "@Interface/AddOns/' .. folder .. '/Tips.lua"]:12: in main chunk')
        or '[string "/run print(1)"]:1: in main chunk')
end
local ADDONS = { "TiboKit", "!TiboTips" }
local TITLES = { Pricelens = "|cff33ff99Price|r Lens", Ledgerline = "Ledger Line", Questmark = "Questmark",
    Shardcount = "Shard Count", Vendorly = "Vendorly", Craftnote = "Craft Notes", Statlens = "Stat Lens",
    Dropwatch = "Drop Watch", Bagwise = "Bagwise: Bags, Bank and Alts", Mountling = "Mountling",
    Tidyline = "Tidy Line", Rolecall = "Role Call", Threatline = "Threat Line", Petpal = "Pet Pal",
    Rankwise = "Rankwise", Herbwatch = "Herb Watch" }
local ICONS = { Pricelens = "Interface\\Icons\\INV_Misc_Coin_01", Questmark = "Interface\\Icons\\INV_Misc_Book_08",
    Bagwise = "Interface\\Icons\\INV_Misc_Bag_08" }
C_AddOns = {
    GetNumAddOns = function() return #ADDONS end,
    GetAddOnInfo = function(i) return ADDONS[i] end,
    IsAddOnLoaded = function(i) return i <= 2 end,
    GetAddOnMetadata = function(name, field)
        return (field == "Title" and TITLES or field == "IconTexture" and ICONS or {})[name]
    end,
}
Enum = { TooltipDataType = { Item = 0, Spell = 1, Unit = 2, Corpse = 3, Object = 4, Currency = 5, Macro = 12,
    Mount = 21, BattlePet = 24 } }

local kit = {}
for line in io.lines("../TiboKit/TiboKit.toc") do
    if line:match("%.lua$") then assert(loadfile("../TiboKit/" .. (line:gsub("\\", "/"))))("TiboKit", kit) end
end
Draw.Theme(THEME)
local ns = {}
for line in io.lines("!TiboTips.toc") do
    if line:match("%.lua$") then assert(loadfile((line:gsub("\\", "/"))))("!TiboTips", ns) end
end
TiboTipsDB = { off = { AddonOld = true }, offKinds = { Shardcount = { [0] = true } } }
Draw.Fire("ADDON_LOADED", "TiboKit")
Draw.Fire("ADDON_LOADED", "!TiboTips")
Draw.Fire("PLAYER_LOGIN")

-- What each addon's callback adds to a tooltip of each kind: ADDS[kind][folder] =
-- { { left, right, colour }, ... }; nothing where none.
local GREEN, GREY, YELLOW = { 0.12, 1, 0 }, { 0.6, 0.6, 0.6 }, { 1, 0.82, 0 }
local ADDS = {
    [0] = {
        Pricelens = { { "Auction", "1g 80s" }, { "Disenchant", "42s", GREY } },
        Ledgerline = { { "Bought at", "1g 12s" }, { "Sold 3 this week", "avg 1g 95s" } },
        Questmark = { { "Needed for: The Defias Brotherhood", nil, YELLOW } },
        Shardcount = { { "Shards: 2-3 Strange Dust" } },
        Bagwise = { { "Bags 2 · Bank 1 · Alts 4", nil, GREY } },
        Dropwatch = { { "Needed for: The Defias Brotherhood", nil, YELLOW }, { "Drops from: Defias Pillager" } },
        ["?"] = { { "Item level 24", nil, YELLOW } },
    },
    [2] = {
        Questmark = { { "Red Silk Bandanas: 3/6", nil, YELLOW } },
        Rolecall = { { "Role: tank", nil, GREY } },
        Threatline = { { "Threat", "0%" } },
    },
}

-- { folder (nil: no addon), registration function, kind }, in order.
local REGISTRATIONS = {
    { "Pricelens", "AddTooltipPostCall", 0 }, { "Ledgerline", "AddTooltipPostCall", 0 },
    { nil, "AddTooltipPostCall", 0 }, { "Shardcount", "AddTooltipPostCall", 0 }, { "Questmark", "AddTooltipPostCall", "ALL" },
    { "Vendorly", "AddTooltipPostCall", 0 }, { "Craftnote", "AddTooltipPostCall", 0 },
    { "Statlens", "AddTooltipPostCall", 0 }, { "Statlens", "AddTooltipPostCall", 2 },
    { "Statlens", "AddLinePreCall", 1 }, { "Dropwatch", "AddTooltipPostCall", 0 },
    { "Bagwise", "AddTooltipPostCall", 0 }, { "Mountling", "AddTooltipPostCall", 0 },
    { "Mountling", "AddTooltipPostCall", 21 }, { "Tidyline", "AddTooltipPostCall", "ALL" },
    { "Tidyline", "AddLinePostCall", 0 }, { "Rolecall", "AddTooltipPostCall", 2 },
    { "Threatline", "AddTooltipPostCall", 2 }, { "Petpal", "AddTooltipPostCall", 2 },
    { "Petpal", "AddTooltipPostCall", 24 }, { "Rankwise", "AddTooltipPostCall", 1 },
    { "Rankwise", "AddLinePreCall", 2 }, { "Herbwatch", "AddTooltipPostCall", 4 },
    { nil, "AddLinePreCall", 1 },
    { "Blizzard_SharedXML", "AddTooltipPostCall", 0 }, { "Blizzard_SharedXML", "AddLinePreCall", 1 },
    { "Blizzard_UIPanels_Game", "AddTooltipPostCall", 4 },
}
for _, entry in ipairs(REGISTRATIONS) do
    folder = entry[1]
    local owner = folder or "?"
    TooltipDataProcessor[entry[2]](entry[3], function(tooltip, data)
        local adds = type(data) == "table" and ADDS[data.type] and ADDS[data.type][owner]
        if entry[2] ~= "AddTooltipPostCall" or not adds then
            return
        end
        for _, line in ipairs(adds) do
            local c = line[3] or { 1, 1, 1 }
            if line[2] then
                tooltip:AddDoubleLine(line[1], line[2], c[1], c[2], c[3], 1, 1, 1)
            else
                tooltip:AddLine(line[1], c[1], c[2], c[3])
            end
        end
    end)
end

-- A text the game keeps secret, as a unit tooltip's can be on this client.
local SECRET = setmetatable({}, { __tostring = function() return "secret" end })
issecretvalue = function(value) return rawequal(value, SECRET) end

-- A game tooltip named GameTooltip: its lines, read back through font strings in the
-- globals as the game's are.
local tip = { lines = {} }
function tip:GetName() return "GameTooltip" end
function tip:NumLines() return #self.lines end
function tip:AddLine(text, r, g, b) self.lines[#self.lines + 1] = { text, nil, { r or 1, g or 1, b or 1 } } end
function tip:AddDoubleLine(left, right, r, g, b)
    self.lines[#self.lines + 1] = { left, right, { r or 1, g or 1, b or 1 } }
end
for index = 1, 40 do
    for side = 1, 2 do
        _G["GameTooltipText" .. (side == 1 and "Left" or "Right") .. index] = {
            IsShown = function() return tip.lines[index] ~= nil and tip.lines[index][side] ~= nil end,
            GetText = function() return tip.lines[index] and tip.lines[index][side] end,
            GetTextColor = function()
                local c = side == 1 and tip.lines[index] and tip.lines[index][3] or { 1, 1, 1 }
                return c[1], c[2], c[3], 1
            end,
        }
    end
end

-- Shows the tooltip of kind `kind` with the game's lines `lines` ({ left, right,
-- colour }) and runs every callback for it, as the game does.
local function Hover(kind, lines)
    local Tooltip = GameTooltip
    GameTooltip = tip
    tip.lines = {}
    for _, line in ipairs(lines) do
        tip.lines[#tip.lines + 1] = { line[1], line[2], line[3] or { 1, 1, 1 } }
    end
    local data = { type = kind }
    for _, entry in ipairs(got) do
        if entry.func == "AddTooltipPostCall" and (entry.kind == kind or entry.kind == "ALL") then
            pcall(entry.fn, tip, data)
        end
    end
    GameTooltip = Tooltip
end

local function Shot(name, tab, root)
    Draw.Pump()
    Draw.Settle()
    Draw.Render(name, { window = "/tibotips", tab = tab, roots = { root }, scale = 1 })
end

SlashCmdList.TIBOTIPS("")
for _, name in ipairs({ "Linen Cloth", "Rough Stone", "Copper Ore", "Worn Shortsword" }) do
    Hover(0, { { name }, { "Sell Price:", "1c" } })
end
Hover(0, { { "Shadowhide Mace", nil, GREEN }, { "One-Hand", "Mace" }, { "21 - 40 Damage" },
    { "Sell Price:", "14s 22c" } })
Hover(2, { { "Grimtooth" }, { SECRET }, { "Level 30 Elite Humanoid" }, { "Defias Brotherhood", nil, GREEN } })
TiboTipsFrame.ticker._scripts.OnUpdate(TiboTipsFrame.ticker, 1)
Shot("main", "Items, an item hovered", TiboTipsFrame)
-- The same at the window's least size and at a large one (as the player would have
-- saved with its grip; the large one on a screen big enough for it).
local function Sized(name, width, height)
    TiboKitDB = TiboKitDB or {}
    TiboKitDB.sizes = { TiboTipsFrame = { width, height } }
    TiboTipsFrame:Fit()
    Shot(name, ("Items, %d by %d"):format(width, height), TiboTipsFrame)
end
Sized("min", 860, 520)
UIParent._w, UIParent._h = 2838, 1200
Sized("large", 1300, 800)
UIParent._w, UIParent._h = 1366, 768
TiboKitDB.sizes = nil
TiboTipsFrame:Fit()
-- One line hidden by its check box, Pricelens' Disenchant, and the item hovered again.
for _, row in ipairs(TiboTipsFrame.lines) do
    if row:IsShown() and row.line and row.line.left == "Disenchant" then
        row.check._scripts.OnClick(row.check, "LeftButton")
    end
end
Hover(0, { { "Shadowhide Mace", nil, GREEN }, { "One-Hand", "Mace" }, { "21 - 40 Damage" },
    { "Sell Price:", "14s 22c" } })
TiboTipsFrame.ticker._scripts.OnUpdate(TiboTipsFrame.ticker, 1)
Shot("hidden", "Items, one line hidden", TiboTipsFrame)
ns.SetLineHidden("Pricelens", "Disenchant", false)
-- A line behind Ctrl, an addon behind Shift for items, repeated lines hidden; the
-- item hovered again (the repeat is found as the tooltip is built).
local MACE = { { "Shadowhide Mace", nil, GREEN }, { "One-Hand", "Mace" }, { "21 - 40 Damage" },
    { "Sell Price:", "14s 22c" } }
ns.SetTidy("duplicates", true)
ns.SetLineRule("Ledgerline", "Sold 3 this week", "CTRL")
ns.SetRule("Bagwise", 0, "SHIFT")
Hover(0, MACE)
TiboTipsFrame.ticker._scripts.OnUpdate(TiboTipsFrame.ticker, 1)
UIParent._w, UIParent._h = 2838, 1200
Sized("keys", 1300, 800)
UIParent._w, UIParent._h = 1366, 768
Sized("keys-min", 860, 520)
TiboKitDB.sizes = nil
TiboTipsFrame:Fit()
-- The right-click menu of Ledger Line's line behind Ctrl.
for _, row in ipairs(TiboTipsFrame.lines) do
    if row:IsShown() and row.line and row.line.left == "Sold 3 this week" then
        row._scripts.OnMouseUp(row, "RightButton")
    end
end
Draw.Pump()
Draw.Settle()
Draw.Render("menu", { window = "/tibotips", tab = "A line's right-click menu", roots = { TiboTipsFrame, TiboTipsMenu },
    scale = 1 })
TiboTipsMenu:Hide()
-- The options beside the window.
TiboTipsFrame.options._scripts.OnClick(TiboTipsFrame.options, "LeftButton")
Draw.Pump()
Draw.Settle()
Draw.Render("options", { window = "/tibotips", tab = "Options", roots = { TiboTipsFrame, TiboTipsFrame.side },
    scale = 1 })
TiboTipsFrame.options._scripts.OnClick(TiboTipsFrame.options, "LeftButton")
ns.SetTidy("duplicates", false)
ns.SetLineRule("Ledgerline", "Sold 3 this week", nil)
ns.SetRule("Bagwise", 0, nil)
Hover(0, MACE)
TiboTipsFrame.tabs.Unit._scripts.OnClick(TiboTipsFrame.tabs.Unit, "LeftButton")
Shot("units", "Units, a creature hovered", TiboTipsFrame)
TiboTipsFrame.tabs.Spell._scripts.OnClick(TiboTipsFrame.tabs.Spell, "LeftButton")
Shot("empty", "Spells, nothing hovered yet", TiboTipsFrame)
TiboTipsFrame.tabs.Lines._scripts.OnClick(TiboTipsFrame.tabs.Lines, "LeftButton")
Shot("lines", "Game's own lines", TiboTipsFrame)
TiboTipsFrame.tabs.Item._scripts.OnClick(TiboTipsFrame.tabs.Item, "LeftButton")
Draw.Tour(TiboTipsFrame, "window", "/tibotips")
TiboTipsFrame.labels._scripts.OnClick(TiboTipsFrame.labels, "LeftButton")
SlashCmdList.TIBOTIPS("off ledgerline")
Shot("off", "After /tibotips off, labels on", TiboTipsFrame)
TiboTipsFrame:Hide()
SlashCmdList.TIBOTIPS("report")
Shot("report", "The report", TiboTipsReportFrame)
Draw.Finish()
