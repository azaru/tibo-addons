-- Development tool, not part of the addon: draws the configuration window
-- outside the game. It loads the addon against a recording stand-in for the
-- WoW widget API, resolves the anchors and sizes the addon sets, and writes
-- one SVG per tab. Icons are coloured squares and text widths are estimates,
-- so it shows layout (overlaps, alignment, crossing lines), not the real look.
-- License: GPL-3.0-or-later.
--
-- Usage (from the project root, needs LuaJIT or Lua 5.1):
--   luajit tools/preview.lua <outDir> [locale] [CLASS] [knownIds] [select] [mouse] [keyboard]
-- Writes one SVG per tab, and overlay.svg with one overlay key in each state.
--     knownIds: comma-separated spell IDs the character knows, or "all"
--     select:   keycap label (e.g. E) or mouse button id (e.g. G7) to select
--     mouse:    mouse profile id (G502X or GENERIC5)
--     keyboard: keyboard layout id (ES_ISO, US_ANSI, UK_ISO, FR_AZERTY or DE_QWERTZ)
local OUT, LOCALE, CLASS = arg[1] or ".", arg[2] or "enUS", arg[3] or "ROGUE"
local KNOWN, SELECT, MOUSE = arg[4] or "all", arg[5] or "E", arg[6] or "G502X"
local KEYBOARD = arg[7] -- nil: the default for the locale
local known = {}
for id in KNOWN:gmatch("%d+") do known[tonumber(id)] = true end
local function IsKnown(id) return KNOWN == "all" or known[id] or false end

local all, order = {}, 0
local LAYER = { BACKGROUND = 1, BORDER = 2, ARTWORK = 3, OVERLAY = 4 }
local CHAR = 6.2 -- estimated width of one character of the small font, in pixels
-- The sizes of the game fonts the addon uses; a FontString may change its
-- own with SetFont.
local FONT_SIZE = { GameFontNormalLarge = 15, GameFontNormal = 12 }
local function FontSize(w) return w._size or FONT_SIZE[w._font] or 10.5 end
-- Estimated width of `text` in the font of the FontString `w`: a character
-- of UTF-8 counts once, an inline texture (|T...|t) as one wide character.
local function TextWidth(w, text)
    local icons
    text, icons = text:gsub("|T.-|t", "")
    local _, characters = text:gsub("[^\128-\191]", "")
    return (characters + icons * 1.6) * CHAR * FontSize(w) / 10.5
end

-- `text` without its escape codes: colours, links (their shown part stays)
-- and textures (TextWidth counts those); "||" is a "|".
local function Clean(text)
    return (text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|H.-|h(.-)|h", "%1"):gsub("||", "|"))
end

-- The widget methods the mock answers, by name: a name not here reads nil,
-- as in the game, so a guard (`if frame.X then`) takes its fallback and a
-- call fails with Lua's own "attempt to call method". Each name carries where
-- this client is shown to have it:
--   a  called, outside any guard, pcall or other client's branch, by an
--      installed addon whose .toc declares only `## Interface: 16001` (or by
--      Questie's Forever .toc): its file:line under Interface/AddOns
--   b  seen in game, or documented for 1.60.1, as this repository notes it
--   c  unverified: still answered, and written to the file that
--      $TIBO_UNVERIFIED_METHODS names when read (tools/check.sh lists them)
-- Flat by name: it does not tell which widget type has a method, and script
-- names (SetScript("OnX")) and events are not checked. A method a tool sets
-- on a frame itself is a field of that frame and never asked here.
local METHODS = {
    AddLine = "a LFGForever/core/minimap.lua:104",
    ClearAllPoints = "a LFGForever/core/raidmanager_grid.lua:590",
    ClearFocus = "a ForeverDungeonJournal/Systems/SettingsPanel.lua:1336",
    CreateFontString = "a LFGForever/core/filterpanel_shared.lua:247",
    CreateTexture = "a LFGForever/core/filterpanel.lua:1113",
    Disable = "a ForeverLevelingBiS/Widgets.lua:3687",
    Enable = "a ForeverLevelingBiS/Widgets.lua:3687",
    EnableKeyboard = "a ForeverLevelingBiS/WeightsEditor.lua:294",
    EnableMouse = "a LFGForever/core/raidmanager_grid.lua:846",
    EnableMouseWheel = "a SkillUpForever/UI/Buffs.lua:546",
    GetBottom = "a ForeverFishing/JournalStyle.lua:334",
    GetCenter = "a LFGForever/core/minimap.lua:202",
    GetChecked = "a ForeverDungeonJournal/Systems/SettingsPanel.lua:1193",
    GetEffectiveScale = "a LFGForever/core/minimap.lua:203",
    GetFont = "a ForeverLevelingBiS/QuestWindow.lua:74",
    GetFontString = "a ForeverLevelingBiS/Options.lua:192",
    GetFrameLevel = "a ForeverLevelingBiS/UI.lua:5112",
    GetHeight = "a LFGForever/core/minimap.lua:173",
    GetHighlightTexture = "a ForeverLevelingBiS/Widgets.lua:3674",
    GetItem = "a Questie/Modules/Tooltips/TooltipHandler.lua:73",
    GetLeft = "a ForeverLevelingBiS/Widgets.lua:2063",
    GetLineHeight = "a ForeverCore/UI/Report.lua:635",
    GetMinMaxValues = "a ForeverDungeonJournal/Systems/SettingsPanel.lua:1574",
    GetName = "a ForeverFishing/GuideMap.lua:176",
    GetNormalTexture = "a ForeverLevelingBiS/Widgets.lua:3674",
    GetNumLetters = "a RareScanner/ExternalLibs/AceGUI-3.0/widgets/AceGUIWidget-MultiLineEditBox.lua:122",
    GetNumPoints = "a ForeverDungeonJournal/Systems/WorldMapOverlay.lua:106",
    GetObjectType = "a SkillUpForever/UI/RecipePreview.lua:139",
    GetParent = "a ForeverLevelingBiS/CharacterPanel.lua:313",
    GetPoint = "a ForeverDungeonJournal/Systems/RunLogUI.lua:3408",
    GetRight = "a ForeverLevelingBiS/UI.lua:204",
    GetScale = "a ForeverDungeonJournal/Systems/SettingsPanel.lua:1674",
    GetScript = "a ForeverLevelingBiS/Widgets.lua:3663",
    GetSize = "a LFGForever/core/window.lua:522",
    GetStringHeight = "a LFGForever/core/filterpanel_shared.lua:256",
    GetStringWidth = "a LFGForever/core/filterpanel.lua:1179",
    GetText = "a ForeverLevelingBiS/Widgets.lua:669",
    GetThumbTexture = "a ForeverLevelingBiS/Widgets.lua:3618",
    GetTop = "a ForeverDungeonJournal/Systems/SettingsPanel.lua:1656",
    GetValue = "a ForeverDungeonJournal/Systems/SettingsPanel.lua:1571",
    GetVerticalScroll = "a ForeverLevelingBiS/UI.lua:4875",
    GetVerticalScrollRange = "a ForeverLevelingBiS/WeightsPanel.lua:431",
    GetWidth = "a LFGForever/core/filterpanel.lua:1041",
    HasFocus = "a ForeverDungeonJournal/Core/Journal.lua:16589",
    Hide = "a LFGForever/core/filterpanel.lua:1073",
    HighlightText = "a SkillUpForever/UI/ShoppingList.lua:92",
    HookScript = "a LFGForever/core/filterpanel_miscellaneous.lua:405",
    IsEnabled = "a ForeverLevelingBiS/Widgets.lua:523",
    IsMouseOver = "a ForeverLevelingBiS/EnchantsView.lua:497",
    IsShown = "a ForeverDungeonJournal/Core/Journal.lua:16802",
    IsVisible = "a ForeverFishing/BlizzardUIVisibility.lua:340",
    RegisterEvent = "a LFGForever/core/blizzardlisting.lua:80",
    RegisterForClicks = "a LFGForever/core/minimap.lua:240",
    RegisterForDrag = "a LFGForever/core/minimap.lua:241",
    SetAllPoints = "a LFGForever/core/playerratings.lua:537",
    SetAlpha = "a LFGForever/core/filterpanel.lua:1117",
    SetAttribute = "a ForeverLevelingBiS/Widgets.lua:2862",
    SetAutoFocus = "a SkillUpForever/UI/AuctionSearch.lua:493",
    SetBagItem = "b TiboQoL/QuestItems.lua, seen in game (/tibo check, 2026-12-09: on the game's GameTooltip itself)",
    SetBlendMode = "a ForeverCore/UI/ContextMenu.lua:425",
    SetChecked = "a LFGForever/core/blizzardtab.lua:111",
    SetClampedToScreen = "a SkillUpForever/UI/ShoppingList.lua:292",
    SetColorTexture = "a LFGForever/core/main.lua:1769",
    SetCooldown = "a ForeverFishing/FishingBar.lua:58",
    SetCooldownFromDurationObject = "b TiboRoleBind/HUD.lua:128, seen in game (/trb check)",
    SetDesaturated = "a ForeverLevelingBiS/QuestsTab.lua:438",
    SetEnabled = "a ForeverDungeonJournal/Systems/LootFilter.lua:1159",
    SetFocus = "a SkillUpForever/UI/ShoppingList.lua:91",
    SetFont = "a SkillUpForever/UI/RecipePreview.lua:201",
    SetFontObject = "a SkillUpForever/UI/RecipePreview.lua:196",
    SetFontString = "a LFGForever/core/filterpanel_shared.lua:249",
    SetFrameLevel = "a LFGForever/core/filterpanel_search.lua:1103",
    SetFrameStrata = "a LFGForever/core/minimap.lua:236",
    SetHeight = "a LFGForever/core/filterpanel.lua:1024",
    SetHideCountdownNumbers = "a ForeverFishing/FishingBar.lua:72",
    SetHighlightTexture = "a LFGForever/core/main.lua:2225",
    SetHyperlink = "a ForeverLevelingBiS/BlacklistUI.lua:263",
    SetJustifyH = "a LFGForever/core/listpanel.lua:936",
    SetJustifyV = "a SkillUpForever/UI/Buffs.lua:383",
    SetMaxLetters = "a SkillUpForever/UI/AuctionSearch.lua:495",
    SetMaxLines = "a QuestieTrace/Modules/Export/ExportUI.lua:225",
    SetMinMaxValues = "a ForeverDungeonJournal/Systems/LootFilter.lua:2317",
    SetMovable = "a LFGForever/core/window.lua:976",
    SetMultiLine = "a SkillUpForever/UI/ShoppingList.lua:66",
    SetNonSpaceWrap = "a RareScanner/RareScanner.lua:201",
    SetObeyStepOnDrag = "a ForeverFishing/Settings.lua:578",
    SetOrientation = "a ForeverLevelingBiS/Widgets.lua:3610",
    SetOwner = "a LFGForever/core/filterpanel_miscellaneous.lua:560",
    SetPoint = "a LFGForever/core/blizzardtab.lua:107",
    SetResizable = "a LFGForever/core/window.lua:1010",
    SetResizeBounds = "a LFGForever/core/window.lua:1011",
    SetRotation = "a ForeverLevelingBiS/UI.lua:5478",
    SetScale = "a ForeverLevelingBiS/UI.lua:5114",
    SetScript = "a LFGForever/core/blizzardlisting.lua:82",
    SetScrollChild = "a LFGForever/core/raidmanager.lua:534",
    SetShown = "a LFGForever/core/filterpanel_shared.lua:927",
    SetSize = "a LFGForever/core/filterpanel.lua:1107",
    SetSpacing = "a ForeverLevelingBiS/WeightsPanel.lua:522",
    SetTexCoord = "a SkillUpForever/UI/Buffs.lua:415",
    SetText = "a LFGForever/core/filterpanel.lua:1178",
    SetTextColor = "a SkillUpForever/Integrations/Trainer.lua:387",
    SetTextInsets = "a ForeverLevelingBiS/Widgets.lua:1011",
    SetTexture = "a LFGForever/core/filterpanel.lua:773",
    SetThumbTexture = "a ForeverLevelingBiS/Widgets.lua:3617",
    SetToplevel = "a LFGForever/core/window.lua:974",
    SetValue = "a ForeverDungeonJournal/Systems/LootFilter.lua:2318",
    SetValueStep = "a ForeverLevelingBiS/Widgets.lua:3612",
    SetVertexColor = "a LFGForever/core/main.lua:1784",
    SetVerticalScroll = "a ForeverLevelingBiS/QuestsTab.lua:844",
    SetWidth = "a LFGForever/core/filterpanel.lua:1334",
    SetWordWrap = "a LFGForever/core/listpanel.lua:450",
    Show = "a LFGForever/core/filterpanel_miscellaneous.lua:566",
    StartMoving = "a ForeverLevelingBiS/WishList.lua:1881",
    StartSizing = "a Sparkles_Forever/UI/Options.lua:1079",
    StopMovingOrSizing = "a ForeverLevelingBiS/WishList.lua:1883",
    UnregisterEvent = "a ForeverDungeonJournal/Systems/ClientNames.lua:243",
}
-- Reads `name` from the list: nil when the game lacks it; notes an unverified
-- name once per run.
local Method
do
    local noted, file = {}, os.getenv("TIBO_UNVERIFIED_METHODS")
    function Method(name)
        local evidence = METHODS[name]
        if evidence and evidence:sub(1, 1) == "c" and file and not noted[name] then
            noted[name] = true
            local handle = assert(io.open(file, "a"))
            handle:write(name, "\n")
            handle:close()
        end
        return evidence
    end
end

local function Widget(kind, parent, layer)
    order = order + 1
    local w = { _kind = kind, _parent = parent, _layer = LAYER[layer or ""] or 0, _order = order,
        _shown = true, _scripts = {}, _text = "", _points = {} }
    -- (the game shows a HIGHLIGHT layer only under the mouse: for the render tool)
    w._highlight = layer == "HIGHLIGHT" or nil
    all[#all + 1] = w
    local m = {}
    function m.SetText(s, t) s._text = tostring(t) end
    function m.GetText(s) return s._text end
    function m.GetStringWidth(s) return TextWidth(s, Clean(s._text)) end
    function m.GetFont(s) return "font", FONT_SIZE[s._font] or 10, "" end
    function m.SetFont(s, _, size, flags) s._size, s._outline = size, flags == "OUTLINE" end
    function m.SetJustifyH(s, v) s._justify = v end
    function m.GetHeight(s) return s._h end
    function m.SetWidth(s, v) s._w = v end
    function m.SetHeight(s, v) s._h = v end
    function m.GetWidth(s) return s._w end
    function m.GetSize(s) return s._w, s._h end
    function m.SetSize(s, a, b) s._w, s._h = a, b end
    function m.Show(s) s._shown = true end
    function m.Hide(s) s._shown = false end
    function m.SetShown(s, shown) s._shown = shown and true or false end
    function m.IsShown(s) return s._shown end
    function m.IsVisible(s) return s._shown end
    function m.IsMouseOver() return false end
    function m.GetName(s) return s._name end
    function m.SetScript(s, n, f) s._scripts[n] = f end
    function m.CreateTexture(s, _, l) return Widget("Texture", s, l) end
    function m.CreateFontString(s, _, l, font) local f = Widget("FontString", s, l); f._font = font; return f end
    function m.ClearAllPoints(s) s._points = {}; s._all = nil end
    -- (`_all`: the frame it covers, or true for its parent)
    function m.SetAllPoints(s, target) s._all = target or true end
    function m.SetPoint(s, point, a, b, c, d)
        local p = { point = point }
        if type(a) == "table" then
            p.rel, p.relPoint, p.x, p.y = a, b or point, c or 0, d or 0
        else
            p.rel, p.relPoint, p.x, p.y = s._parent, point, a or 0, b or 0
        end
        s._points[#s._points + 1] = p
    end
    function m.SetColorTexture(s, r, g, b, a) s._c, s._tex = { r, g, b, a or 1 }, nil end
    function m.SetTexture(s, t) s._tex, s._c = t, nil end
    function m.SetVertexColor(s, r, g, b, a) s._vc = { r, g, b, a } end
    -- Recorded for the render tool (TiboRoleBind/tools/draw.lua) alone: the
    -- piece of a texture and how it is blended, strata, level, a scroll
    -- frame's child, a slider's orientation and an edit box's font and lines.
    function m.SetTexCoord(s, ...) s._coord = { ... } end
    function m.SetBlendMode(s, mode) s._blend = mode end
    function m.SetFrameStrata(s, v) s._strata = v end
    function m.SetFrameLevel(s, v) s._level = v end
    function m.SetScrollChild(s, child) s._child = child; child._scrollFrame = s end
    function m.SetOrientation(s, v) s._orientation = v end
    function m.SetFontObject(s, font) if type(font) == "string" then s._font = font end end
    function m.SetMultiLine(s, v) s._multiLine = v end
    function m.SetDesaturated(s, v) s._grey = v end
    function m.SetCooldown(s, start, duration) s._cd = { start, duration } end
    function m.SetAlpha(s, v) s._alpha = v end
    -- Scale: the layout below draws everything at 1, whatever is set.
    function m.SetScale(s, v) s._scale = v end
    function m.GetScale(s) return s._scale or 1 end
    function m.GetEffectiveScale(s) return (s._scale or 1) * (s._parent and s._parent:GetEffectiveScale() or 1) end
    -- A slider keeps its range (0 to 0 until set) and its value (0), and
    -- its thumb sits where the value is. SetValue keeps the value inside the
    -- range: inferred from ForeverLevelingBiS/Settings.lua:75, whose mouse
    -- wheel passes it any value; not seen in game. SetMinMaxValues does not
    -- move the value (that addon puts it back in range by hand,
    -- Settings.lua:368; what the game does is not known). No
    -- OnValueChanged: the mock runs no script.
    function m.SetMinMaxValues(s, low, high) s._low, s._high = low, high end
    function m.GetMinMaxValues(s) return s._low or 0, s._high or 0 end
    function m.SetThumbTexture(s, thumb) s._thumb = thumb end
    function m.SetValue(s, value)
        value = math.max(s._low or 0, math.min(s._high or 0, value))
        s._value = value
        local at = (value - s._low) / (s._high - s._low) * s._w
        s._thumb._points = { { point = "CENTER", rel = s, relPoint = "LEFT", x = at, y = 0 } }
    end
    function m.GetValue(s) return s._value or 0 end
    function m.SetTextColor(s, r, g, b) s._tc = { r, g, b } end
    function m.SetWordWrap(s, v) s._nowrap = (v == false) end
    function m.SetMaxLines(s, v) s._maxLines = v end
    function m.GetFrameLevel() return 1 end
    function m.GetPoint() return "CENTER", nil, "CENTER", 0, 0 end
    return setmetatable(w, { __index = function(_, k)
        if not Method(k) then return nil end
        return m[k] or function() end
    end })
end

-- For the render tool (tools/draw.lua), which the cuts below leave out of
-- reach: every widget made, and how text is measured.
PREVIEW_MOCK = { all = all, TextWidth = TextWidth, FontSize = FontSize, Clean = Clean }

-- Stand-in for the game API the addon calls.
UIParent = Widget("Frame"); UIParent._w, UIParent._h = 1366, 768
function CreateFrame(kind, name, parent, template)
    local w = Widget(kind, parent or UIParent)
    w._name, w._frame, w._template = name, true, template
    if name then _G[name] = w end
    return w
end
UISpecialFrames = {}; tinsert = table.insert
GameTooltip = Widget("GameTooltip", UIParent); GameTooltip._shown = false
GetLocale = function() return LOCALE end
UnitClass = function() return CLASS, CLASS end
InCombatLockdown = function() return false end
GetTime = function() return 0 end
time = os.time
wipe = function(t) for k in pairs(t) do t[k] = nil end return t end
UnitLevel = function() return 60 end
-- What TiboQoL's rested XP reads at login: a character at the top level.
UnitName = function() return "Preview" end
GetRealmName = function() return "Realm" end
UnitFactionGroup = function() return "Alliance" end
GetMaxPlayerLevel = function() return 60 end
UnitXPMax = function() return 0 end
GetXPExhaustion = function() return nil end
IsResting = function() return false end
C_Timer = { After = function(_, fn) fn() end }
-- The target, as tests set it: nil for none, else a table of what it is
-- ({} a live enemy NPC; `player`, `controlled` by a player, `friend`, `dead`).
TARGET = nil
local function Target(unit, field) return unit == "target" and TARGET ~= nil and (field == nil or TARGET[field]) or false end
UnitExists = function(unit) return unit == "player" or Target(unit) end
UnitCanAttack = function(_, unit) return Target(unit) and not TARGET.friend end
UnitIsDead = function(unit) return Target(unit, "dead") end
UnitIsPlayer = function(unit) return unit == "player" or Target(unit, "player") end
UnitPlayerControlled = function(unit) return unit == "player" or Target(unit, "player") or Target(unit, "controlled") end
C_Spell = {
    GetSpellInfo = function(x)
        if type(x) == "number" then return { name = "Spell " .. x } end
        local id = tonumber(x:match("(%d+)$"))
        return id and IsKnown(id) and { name = x } or nil
    end,
    GetSpellTexture = function(id) return id end,
    -- The highest rank's subtext, by spell name (SPELL_RANKS: tests).
    GetSpellSubtext = function(x) return SPELL_RANKS and SPELL_RANKS[x] end,
    GetSpellLevelLearned = function(id) return id == 24275 and 44 or 0 end,
    IsSpellUsable = function() return true end,
    GetSpellCooldown = function() return nil end,
}
C_SpellBook = { FindSpellBookSlotForSpell = function(id) return IsKnown(id) and 1 or nil end }
C_Item = {
    GetItemIconByID = function() return 1 end,
    GetItemNameByID = function(id) return "Item " .. id end,
    GetItemInfoInstant = function() return 1, "", "", "", 1, 2, 7 end,
    -- Tests set ITEM_COOLDOWNS[id] = { start, duration } and ITEM_UNUSABLE[id].
    GetItemCooldown = function(id) local cd = ITEM_COOLDOWNS[id] return cd and cd[1] or 0, cd and cd[2] or 0, 1, 1 end,
    IsUsableItem = function(id) return not ITEM_UNUSABLE[id], false end,
}
ITEM_COOLDOWNS, ITEM_UNUSABLE = {}, {}
GetInventoryItemID = function() return 5 end
GetNumShapeshiftForms = function() return 0 end
GetShapeshiftFormInfo = function() end
SecureCmdOptionParse = function(options) return options:match("(%d+)%s*$") end
ClearOverrideBindings = function() end
SetOverrideBindingSpell = function() end
CLICKS = {} -- key -> button name, for the tests
SetOverrideBindingClick = function(_, _, key, name) CLICKS[key] = name end
OVERRIDES = {} -- key -> command, for the tests
SetOverrideBinding = function(_, _, key, command) OVERRIDES[key] = command end
GetCVarBool = function() return false end
-- Two keys per command, as the game's defaults have.
local MOVE_KEYS = { MOVEFORWARD = { "W", "UP" }, MOVEBACKWARD = { "S", "DOWN" }, TURNLEFT = { "A", "LEFT" },
    TURNRIGHT = { "D", "RIGHT" }, STRAFELEFT = { "Q" }, STRAFERIGHT = { "E" } }
GetBindingKey = function(command) return unpack(MOVE_KEYS[command] or {}) end
-- The player's own keybinds under TiboRoleBind's keys (the Share tab lists them).
local OWN_KEYS = { Q = "Strafe Left", E = "Strafe Right", ["1"] = "Action Button 1", ["2"] = "Action Button 2",
    ["3"] = "Action Button 3", ["4"] = "Action Button 4", ["5"] = "Action Button 5", R = "Reply to Whisper",
    C = "Toggle Character Pane", V = "Show Nameplates", X = "Sit / Stand", Z = "Sheathe Weapon",
    MOUSEWHEELUP = "Zoom In", MOUSEWHEELDOWN = "Zoom Out", BUTTON4 = "Toggle Autorun" }
GetBindingAction = function(key) return OWN_KEYS[key] or "" end
SlashCmdList = {}
print = function() end

-- TiboKit first, as the game loads a dependency: its own addon table, from
-- the folder next to this one.
local kitNs = {}
for line in io.lines("../TiboKit/TiboKit.toc") do
    if line:match("%.lua$") then assert(loadfile("../TiboKit/" .. line))("TiboKit", kitNs) end
end
-- TiboHub the same way, as a player who has it installed loads it.
for line in io.lines("../TiboHub/TiboHub.toc") do
    if line:match("%.lua$") then assert(loadfile("../TiboHub/" .. line))("TiboHub", {}) end
end
local ns = {}
for line in io.lines("TiboRoleBind.toc") do
    if line:match("%.lua$") then assert(loadfile(line))("TiboRoleBind", ns) end
end
for _, w in ipairs(all) do
    if w._frame and w._scripts.OnEvent and not w._name then w._scripts.OnEvent(w, "ADDON_LOADED", "TiboRoleBind") end
end
TiboRoleBindDB.mouse = MOUSE
TiboRoleBindDB.keyboard = KEYBOARD or TiboRoleBindDB.keyboard
ns.ApplyBindings()
SlashCmdList.TIBOROLEBIND("")
local L = ns.L

-- Layout: a rect is { left, bottom, right, top } in WoW coordinates (y up).
local Rect
local function Size(w)
    local width, height = w._w, w._h
    if w._kind == "FontString" then
        local natural = TextWidth(w, Clean(w._text))
        local lines = 1
        for _ in w._text:gmatch("\n") do lines = lines + 1 end
        if width and not w._nowrap and natural > width then
            lines = lines + math.ceil(natural / width) - 1
        end
        width = width or natural
        height = height or (w._text == "" and 0 or math.floor(FontSize(w) * 1.15 + 0.5) * lines)
    end
    return width or 0, height or 0
end
local function Anchor(r, point)
    local fx = point:find("LEFT") and 0 or point:find("RIGHT") and 1 or 0.5
    local fy = point:find("BOTTOM") and 0 or point:find("TOP") and 1 or 0.5
    return r[1] + (r[3] - r[1]) * fx, r[2] + (r[4] - r[2]) * fy
end
function Rect(w)
    if w == UIParent then return { 0, 0, 1366, 768 } end
    if w._all then return Rect(w._parent) end
    local width, height = Size(w)
    local l, r, b, t, cx, cy
    for _, p in ipairs(w._points) do
        local px, py = Anchor(Rect(p.rel or w._parent), p.relPoint)
        px, py = px + p.x, py + p.y
        if p.point:find("LEFT") then l = px elseif p.point:find("RIGHT") then r = px else cx = px end
        if p.point:find("TOP") then t = py elseif p.point:find("BOTTOM") then b = py else cy = py end
    end
    if not (l and r) then
        if l then r = l + width elseif r then l = r - width else cx = cx or 0; l, r = cx - width / 2, cx + width / 2 end
    end
    if not (t and b) then
        if t then b = t - height elseif b then t = b + height else cy = cy or 0; b, t = cy - height / 2, cy + height / 2 end
    end
    return { l, b, r, t }
end
local function Visible(w)
    while w and w ~= UIParent do
        if not w._shown then return false end
        w = w._parent
    end
    return true
end
local function Inside(w, ancestor)
    while w do
        if w == ancestor then return true end
        w = w._parent
    end
end
local function FrameOf(w)
    while w and not w._frame do w = w._parent end
    return w
end
local function Hex(c)
    return ("#%02x%02x%02x"):format(c[1] * 255, c[2] * 255, c[3] * 255)
end

-- The opacity of a widget: its own alpha times its ancestors'.
local function Alpha(w)
    local alpha = 1
    while w and w ~= UIParent do
        alpha = alpha * (w._alpha or 1)
        w = w._parent
    end
    return alpha
end

-- `root`: the frame to draw (the window by default); `zoom`: output scale.
local function Render(file, root, zoom)
    root, zoom = root or TiboRoleBindFrame, zoom or 1
    local window = Rect(root)
    local ox, oy = window[1] - 10, window[4] + 10
    local width, height = window[3] - window[1] + 20, window[4] - window[2] + 20
    local list = {}
    for _, w in ipairs(all) do
        if Inside(w, root) and Visible(w) then
            if not w._frame then
                list[#list + 1] = { w = w, z = FrameOf(w)._order * 10 + w._layer }
            elseif w._template == "InputBoxTemplate" then
                list[#list + 1] = { w = w, z = w._order * 10, box = true }
            end
        end
    end
    table.sort(list, function(a, b)
        if a.z ~= b.z then return a.z < b.z end
        return a.w._order < b.w._order
    end)
    local out = { ('<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" viewBox="0 0 %d %d">')
        :format(width * zoom, height * zoom, width, height), ('<rect width="%d" height="%d" fill="#3b4a3a"/>'):format(width, height) }
    for _, item in ipairs(list) do
        local w = item.w
        local r = Rect(w)
        local x, y, rw, rh = r[1] - ox, oy - r[4], r[3] - r[1], r[4] - r[2]
        if item.box then
            out[#out + 1] = ('<rect x="%.1f" y="%.1f" width="%.1f" height="%.1f" fill="#000" stroke="#777"/>'):format(x, y, rw, rh)
        elseif w._kind == "Texture" then
            if w._tex then
                -- A stand-in for the icon: a hue per spell, grey when
                -- desaturated, multiplied by the vertex colour.
                local hue = ((tonumber(w._tex) or 40 / 47) * 47) % 360
                local tint = w._vc or { 1, 1, 1 }
                out[#out + 1] = ('<rect x="%.1f" y="%.1f" width="%.1f" height="%.1f" fill="hsl(%d,%d%%,55%%)" fill-opacity="%.2f"/>')
                    :format(x, y, rw, rh, hue, w._grey and 0 or 55, Alpha(w))
                if tint[1] ~= 1 or tint[2] ~= 1 or tint[3] ~= 1 then
                    out[#out + 1] = ('<rect x="%.1f" y="%.1f" width="%.1f" height="%.1f" fill="%s" style="mix-blend-mode:multiply"/>')
                        :format(x, y, rw, rh, Hex(tint))
                end
            elseif w._c then
                out[#out + 1] = ('<rect x="%.1f" y="%.1f" width="%.1f" height="%.1f" fill="%s" fill-opacity="%.2f"/>')
                    :format(x, y, rw, rh, Hex(w._c), w._c[4] * Alpha(w))
            end
        elseif w._text ~= "" then
            local fontSize = FontSize(w)
            local char = CHAR * fontSize / 10.5
            local step = math.floor(fontSize * 1.15 + 0.5)
            local color = w._tc and Hex(w._tc) or "#ffffff"
            local maxChars = (w._w and not w._nowrap) and math.max(1, math.floor(w._w / char)) or 1e9
            local lines = {}
            for paragraph in (w._text .. "\n"):gmatch("(.-)\n") do
                local line, length = "", 0
                for word in paragraph:gmatch("%S+") do
                    local size = #Clean(word)
                    if length + size + 1 > maxChars and line ~= "" then
                        lines[#lines + 1] = line
                        line, length = word, size
                    else
                        line = (line == "" and word) or (line .. " " .. word)
                        length = length + size + 1
                    end
                end
                lines[#lines + 1] = line
            end
            -- Where the text sits in its box: the anchors alone for a box
            -- without a width, the justification otherwise.
            local first = #w._points > 0 and w._points[1].point or ""
            local align = w._justify or (first == "CENTER" and "CENTER") or (first:find("RIGHT") and not w._w and "RIGHT") or "LEFT"
            if w._justify == nil and #w._points == 2 then align = "LEFT" end
            local tx = align == "CENTER" and (x + rw / 2) or align == "RIGHT" and (x + rw) or x
            local anchor = align == "CENTER" and ' text-anchor="middle"' or align == "RIGHT" and ' text-anchor="end"' or ""
            local weight = (w._font == "GameFontNormal" or w._font == "GameFontNormalLarge") and ' font-weight="600"' or ""
            local outline = w._outline and ' stroke="#000" stroke-width="2.4" paint-order="stroke" stroke-linejoin="round"' or ""
            for index, line in ipairs(lines) do
                if w._nowrap and w._w and #Clean(line) * char > w._w then
                    line = Clean(line):sub(1, math.max(1, math.floor(w._w / char) - 1)) .. "…"
                end
                -- Colour codes become spans of their own colour.
                local body = line:gsub("&", "&amp;"):gsub("<", "&lt;")
                body = body:gsub("|c%x%x(%x%x%x%x%x%x)(.-)|r", '<tspan fill="#%1">%2</tspan>')
                body = Clean(body)
                out[#out + 1] = ('<text x="%.1f" y="%.1f" font-family="Helvetica Neue, Helvetica, Arial" font-size="%.1f" fill="%s" fill-opacity="%.2f"%s%s%s>%s</text>'):format(
                    tx, y + fontSize * 0.85 + (index - 1) * step, fontSize, color, Alpha(w), anchor, weight, outline, body)
            end
        end
    end
    out[#out + 1] = "</svg>"
    local handle = assert(io.open(file, "w"))
    handle:write(table.concat(out, "\n"))
    handle:close()
end

local function Button(text)
    for _, w in ipairs(all) do
        if w._frame and w.text and w.text._text == text and w._scripts.OnClick and Inside(w, TiboRoleBindFrame) then return w end
    end
    error("no button labelled " .. text)
end
local function Select()
    for _, w in ipairs(all) do
        if Visible(w) and ((w.keyDef and w.keyDef[1] == SELECT) or (w.mouseDef and w.mouseDef.id == SELECT)) then
            w._scripts.OnClick(w, "LeftButton")
        end
    end
end

Select()
Render(OUT .. "/keyboard.svg")
Button(L["Mouse"])._scripts.OnClick()
Select()
Render(OUT .. "/mouse.svg")
Button(L["Roles"])._scripts.OnClick()
Render(OUT .. "/roles.svg")
Button(L["Visuals"])._scripts.OnClick()
Render(OUT .. "/visuals.svg")
Button(L["Share"])._scripts.OnClick()
Render(OUT .. "/share.svg")
Button(L["General"])._scripts.OnClick()
Render(OUT .. "/general.svg")

-- The overlay, with one icon in each state so the looks can be compared:
-- cannot be cast, no power, out of range, recommended, just pressed,
-- recommended with Shift.
do
    local icons = {}
    for _, w in ipairs(all) do
        if w.ring and w.tex and Visible(w) and w.spell and #icons < 5 then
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
    -- And one recommended on the Shift layer, when the class has such a key.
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
    Render(OUT .. "/overlay.svg", TiboRoleBindHUD, 3)
end
