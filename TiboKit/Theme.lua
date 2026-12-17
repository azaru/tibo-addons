-- TiboKit: the shared look of the Tibo addons. This file: the palette, the
-- two themes every Tibo window may be drawn in (Kit.SetTheme), and the
-- drawing helpers every widget is made of, with the classic theme's art.
--
-- Account-wide, in TiboKitDB (the kit's SavedVariables; its other keys are
-- Window.lua's, Rested.lua's and Check.lua's):
--   theme = "classic", or nil for the dark theme
-- License: GPL-3.0-or-later.
local Kit = {}
TiboKit = Kit -- the kit's only global

-- Theme ----------------------------------------------------------------------
-- The dark theme draws everything with colour textures (SetColorTexture with
-- an alpha): no image files. Depth comes from stacked translucent layers.
Kit.C_WINDOW = { 0.043, 0.047, 0.063 }
Kit.C_HEADER = { 0.067, 0.071, 0.094 }
Kit.C_PANEL = { 0.071, 0.075, 0.102 }
Kit.C_CONTROL = { 0.110, 0.118, 0.153 }
Kit.C_HOVER = { 0.165, 0.176, 0.227 }
Kit.C_DISABLED = { 0.059, 0.063, 0.082 }
Kit.C_EDGE = { 0.157, 0.169, 0.216 }
Kit.C_EDGE_STRONG = { 0.282, 0.298, 0.361 }
Kit.C_GOLD = { 0.965, 0.776, 0.341 }
Kit.C_GOLD_LIGHT = { 1, 0.851, 0.478 }
Kit.C_GOLD_BG = { 0.212, 0.173, 0.071 }
Kit.C_GOLD_HOVER = { 0.282, 0.231, 0.094 }
Kit.C_INK = { 0.086, 0.071, 0.027 } -- text on a gold fill
Kit.C_BOUND = { 0.290, 0.741, 0.490 }
Kit.C_EMPTY = { 0.878, 0.345, 0.329 }
Kit.C_DANGER_BG = { 0.216, 0.086, 0.086 }
Kit.C_DIFF = { 0.388, 0.616, 0.894 } -- something changed from its default
Kit.C_TEXT = { 0.902, 0.906, 0.929 }
Kit.C_MUTED = { 0.561, 0.576, 0.639 }
Kit.C_FAINT = { 0.345, 0.357, 0.412 }
Kit.C_WHITE, Kit.C_BLACK = { 1, 1, 1 }, { 0, 0, 0 }

local C_PANEL, C_EDGE, C_GOLD, C_TEXT = Kit.C_PANEL, Kit.C_EDGE, Kit.C_GOLD, Kit.C_TEXT
local C_EDGE_STRONG = Kit.C_EDGE_STRONG
local C_WHITE, C_BLACK = Kit.C_WHITE, Kit.C_BLACK

-- The themes: the palette's values in each, by colour name; dark's are the
-- values above, kept here as they load. Classic is the look of the game's
-- own windows: its frames are the game's art (below), its surfaces warm
-- darks under that art, its gold the gold of the game's fonts. Text
-- colours, and what each colour means, are the same in both.
local THEMES = { dark = {}, classic = {
    C_WINDOW = { 0.031, 0.027, 0.024 },
    C_HEADER = { 0.075, 0.063, 0.047 },
    C_PANEL = { 0.071, 0.063, 0.055 },
    C_CONTROL = { 0.133, 0.110, 0.082 },
    C_HOVER = { 0.200, 0.165, 0.118 },
    C_DISABLED = { 0.063, 0.059, 0.055 },
    C_EDGE = { 0.290, 0.255, 0.204 },
    C_EDGE_STRONG = { 0.490, 0.427, 0.318 },
    C_GOLD = { 1, 0.820, 0 },
    C_GOLD_LIGHT = { 1, 0.910, 0.502 },
    C_GOLD_BG = { 0.224, 0.169, 0.020 },
    C_GOLD_HOVER = { 0.302, 0.227, 0.027 },
} }
for name, color in pairs(Kit) do
    if name:find("^C_") then
        THEMES.dark[name] = { color[1], color[2], color[3] }
    end
end

local theme, loaded, built = "dark", false, nil

-- The theme Tibo windows are drawn in now: "dark" or "classic".
function Kit.Theme()
    return theme
end

-- The theme the windows of this session are built in: the one put on when
-- the game read TiboKitDB (below); before that, the theme now.
function Kit.BuiltTheme()
    return built or theme
end

-- Writes theme `name`'s values into the palette's own tables, which the
-- addons keep from when they load.
local function Apply(name)
    for key, values in pairs(THEMES.dark) do
        local own, color = THEMES[name][key] or values, Kit[key]
        color[1], color[2], color[3] = own[1], own[2], own[3]
    end
    theme = name
end

-- Sets the theme every Tibo window is drawn in, "dark" or "classic", and
-- keeps it in TiboKitDB once the game has read that; false, and nothing
-- changed, for any other name. A widget is built of its theme's parts when
-- it is made and keeps them: a window made before shows only the colours it
-- paints again until a /reload. The player's choice goes through
-- Kit.ChooseTheme (Window.lua), which offers that reload.
function Kit.SetTheme(name)
    if type(name) ~= "string" or not THEMES[name] then
        return false
    end
    Apply(name)
    if loaded and type(TiboKitDB) ~= "table" then
        TiboKitDB = {}
    end
    if type(TiboKitDB) == "table" then
        TiboKitDB.theme = name ~= "dark" and name or nil
    end
    return true
end

-- The saved theme is put on at the first ADDON_LOADED or PLAYER_LOGIN the
-- kit sees, when the game has read TiboKitDB (the first is the kit's own),
-- before any window is made. A name the kit doesn't know reads as dark.
local events = CreateFrame("Frame")
events:RegisterEvent("ADDON_LOADED")
events:RegisterEvent("PLAYER_LOGIN")
events:SetScript("OnEvent", function()
    if loaded then
        return
    end
    loaded = true
    local saved = type(TiboKitDB) == "table" and TiboKitDB.theme
    if saved ~= nil and saved ~= false then
        Apply(THEMES[saved] and saved or "dark")
    end
    built = theme
end)

-- Drawing helpers ------------------------------------------------------------

local function Color(region, color, alpha)
    region:SetColorTexture(color[1], color[2], color[3], alpha or 1)
end
Kit.Color = Color

-- `size` changes the size of the game font (GetFont and SetFont); `outline`
-- draws it with a dark outline, for text that sits on an icon.
local function Text(parent, font, color, size, outline)
    local text = parent:CreateFontString(nil, "OVERLAY", font or "GameFontHighlightSmall")
    color = color or C_TEXT
    text:SetTextColor(color[1], color[2], color[3])
    if size then
        local path, _, flags = text:GetFont()
        if path then
            text:SetFont(path, size, outline and "OUTLINE" or flags or "")
        end
    end
    return text
end
Kit.Text = Text

local function SetSkin(target, background, edge)
    Color(target.bg, background)
    for _, texture in ipairs(target.edges) do
        Color(texture, edge)
    end
end
Kit.SetSkin = SetSkin

-- Gives a frame a flat background, a 1px border and a faint light line
-- under its top edge, which reads as a raised surface.
local function Skin(target, background, edge)
    target.bg = target:CreateTexture(nil, "BACKGROUND")
    target.bg:SetAllPoints()
    target.edges = {}
    for index = 1, 4 do
        target.edges[index] = target:CreateTexture(nil, "BORDER")
    end
    local top, bottom, left, right = unpack(target.edges)
    top:SetPoint("TOPLEFT")
    top:SetPoint("TOPRIGHT")
    top:SetHeight(1)
    bottom:SetPoint("BOTTOMLEFT")
    bottom:SetPoint("BOTTOMRIGHT")
    bottom:SetHeight(1)
    left:SetPoint("TOPLEFT")
    left:SetPoint("BOTTOMLEFT")
    left:SetWidth(1)
    right:SetPoint("TOPRIGHT")
    right:SetPoint("BOTTOMRIGHT")
    right:SetWidth(1)
    target.sheen = target:CreateTexture(nil, "BORDER")
    Color(target.sheen, C_WHITE, 0.045)
    target.sheen:SetPoint("TOPLEFT", 1, -1)
    target.sheen:SetPoint("TOPRIGHT", -1, -1)
    target.sheen:SetHeight(1)
    SetSkin(target, background, edge)
end
Kit.Skin = Skin

-- A soft shadow around a frame: one-pixel rings outside it, fainter the
-- further out. Rings, so nothing is drawn over the frame itself.
local function Shadow(frame, size)
    size = size or 5
    for step = 1, size do
        local alpha = 0.34 * (1 - (step - 1) / size)
        local down = step + 2 -- the shadow falls a little below the frame
        for side = 1, 4 do
            local ring = frame:CreateTexture(nil, "BACKGROUND")
            Color(ring, C_BLACK, alpha)
            if side == 1 then
                ring:SetPoint("BOTTOMLEFT", frame, "TOPLEFT", -step, step - 1)
                ring:SetPoint("BOTTOMRIGHT", frame, "TOPRIGHT", step, step - 1)
                ring:SetHeight(1)
            elseif side == 2 then
                ring:SetPoint("TOPLEFT", frame, "BOTTOMLEFT", -step, -(down - 1))
                ring:SetPoint("TOPRIGHT", frame, "BOTTOMRIGHT", step, -(down - 1))
                ring:SetHeight(1)
            elseif side == 3 then
                ring:SetPoint("TOPRIGHT", frame, "TOPLEFT", -(step - 1), step - 1)
                ring:SetPoint("BOTTOMRIGHT", frame, "BOTTOMLEFT", -(step - 1), -(down - 1))
                ring:SetWidth(1)
            else
                ring:SetPoint("TOPLEFT", frame, "TOPRIGHT", step - 1, step - 1)
                ring:SetPoint("BOTTOMLEFT", frame, "BOTTOMRIGHT", step - 1, -(down - 1))
                ring:SetWidth(1)
            end
        end
    end
end
Kit.Shadow = Shadow

-- A vertical fade of one colour, made of strips: from `alphaTop` at `top`
-- pixels under the parent's top edge to `alphaBottom`, `height` pixels below.
local function Fade(parent, layer, top, height, color, alphaTop, alphaBottom, inset)
    local steps = math.max(2, math.floor(height / 3))
    local stripHeight = height / steps
    for step = 0, steps - 1 do
        local strip = parent:CreateTexture(nil, layer)
        Color(strip, color, alphaTop + (alphaBottom - alphaTop) * step / (steps - 1))
        strip:SetPoint("TOPLEFT", inset or 0, -(top + step * stripHeight))
        strip:SetPoint("TOPRIGHT", -(inset or 0), -(top + step * stripHeight))
        strip:SetHeight(stripHeight)
    end
end
Kit.Fade = Fade

-- The classic theme's art ----------------------------------------------------
-- The game's own textures, by path: no image of the kit's, no template. A
-- widget made while the theme is classic is built of these and keeps
-- `look`, which says how it is drawn; its paint functions follow that, not
-- the theme. Above each path, an installed addon that draws it on this
-- client (file:line under Interface/AddOns, its .toc declaring only 16001
-- unless noted); "by number": it names the file by its number, with the
-- path, or only the file's name where said, in a comment beside it. Not
-- tested in game: the whole classic theme.
local ART = {
    -- Hekili/Libs/AceGUI-3.0-SharedMediaWidgets/prototypes.lua:149
    -- and ForeverDungeonJournal/Core/Bootstrap.lua:86
    dialog = [[Interface\DialogFrame\UI-DialogBox-Border]],
    -- Hekili/Libs/AceGUI-3.0-SharedMediaWidgets/prototypes.lua:148
    dialogFill = [[Interface\DialogFrame\UI-DialogBox-Background-Dark]],
    -- ForeverDungeonJournal/Systems/BugReport.lua:15
    tooltip = [[Interface\Tooltips\UI-Tooltip-Border]],
    -- ForeverCore/UI/ContextMenu.lua:107, drawn 13 tall at :438
    divider = [[Interface\Common\UI-TooltipDivider-Transparent]],
    -- ForeverCore/UI/ContextMenu.lua:108, added (ADD) at :424-425
    rowLight = [[Interface\QuestFrame\UI-QuestTitleHighlight]],
    -- ForeverLevelingBiS/Widgets.lua:26 by number (name only), cut as at
    -- :545; the path: LayerSwap/LayerSwap.lua:5962 (.toc: 11509, 16001,
    -- 20506), with -Disabled
    button = [[Interface\Buttons\UI-Panel-Button-Up]],
    buttonOff = [[Interface\Buttons\UI-Panel-Button-Disabled]],
    -- ForeverLevelingBiS/Widgets.lua:26 and :27 by number, no name or path
    -- seen: their folder is the two above's
    buttonDown = [[Interface\Buttons\UI-Panel-Button-Down]],
    buttonLight = [[Interface\Buttons\UI-Panel-Button-Highlight]],
    -- ForeverFishing/JournalSearch.lua:428
    close = [[Interface\Buttons\UI-Panel-MinimizeButton-Up]],
    -- Questie/Modules/Tracker/LinePool/SpokenPlayButton.lua:88 (.toc:
    -- Questie_Forever.toc, 16001)
    closeLight = [[Interface\Buttons\UI-Panel-MinimizeButton-Highlight]],
    -- ForeverDungeonJournal/Systems/TierSets.lua:1112
    check = [[Interface\Buttons\UI-CheckBox-Up]],
    -- ForeverDungeonJournal/Systems/TierSets.lua:1116
    checkMark = [[Interface\Buttons\UI-CheckBox-Check]],
    -- RareScanner/ExternalLibs/AceGUI-3.0/widgets/AceGUIWidget-CheckBox.lua:168
    -- by number; the path:
    -- BagBrother/libs/Sushi-3.2/classes/checks/Check.lua:49 (.toc: 11509 to
    -- 120107, 16001 among them)
    checkLight = [[Interface\Buttons\UI-CheckBox-Highlight]],
    -- RareScanner/ExternalLibs/AceGUI-3.0/widgets/AceGUIWidget-CheckBox.lua:154
    -- by number, cut in four as there
    radio = [[Interface\Buttons\UI-RadioButton]],
    -- ForeverDungeonJournal/Systems/SettingsPanel.lua:1232, :1231, :1236
    slider = [[Interface\Buttons\UI-SliderBar-Border]],
    sliderFill = [[Interface\Buttons\UI-SliderBar-Background]],
    sliderThumb = [[Interface\Buttons\UI-SliderBar-Button-Horizontal]],
    -- ForeverLevelingBiS/Widgets.lua:31 by number (name only), cut as at
    -- :3623; the folder: its scroll arrows' at ForeverFishing/UI.lua:865
    knob = [[Interface\Buttons\UI-ScrollBar-Knob]],
    -- ForeverLevelingBiS/Widgets.lua:42 by number (name only), cut as at
    -- :1006; the path: Auctionator/Imports_LegacyAH/SecureUIPanelTemplates.xml:10
    -- (.toc: 11508 to 120107, 16001 among them)
    input = [[Interface\Common\Common-Input-Border]],
    -- Hekili/Libs/AceGUI-3.0-SharedMediaWidgets/prototypes.lua:67, cut as
    -- ForeverLevelingBiS/Widgets.lua:829 cuts it
    dropdown = [[Interface\Glues\CharacterCreate\CharacterCreate-LabelFrame]],
    -- Hekili/Libs/AceGUI-3.0-SharedMediaWidgets/prototypes.lua:101, :103, :104
    arrow = [[Interface\ChatFrame\UI-ChatIcon-ScrollDown-Up]],
    arrowOff = [[Interface\ChatFrame\UI-ChatIcon-ScrollDown-Disabled]],
    arrowLight = [[Interface\Buttons\UI-Common-MouseHilight]],
    -- Hekili/Libs/AceGUI-3.0/widgets/AceGUIContainer-TabGroup.lua:263, :245,
    -- :286, cut as there
    tab = [[Interface\OptionsFrame\UI-OptionsFrame-InActiveTab]],
    tabOn = [[Interface\OptionsFrame\UI-OptionsFrame-ActiveTab]],
    tabLight = [[Interface\PaperDollInfoFrame\UI-Character-Tab-Highlight]],
    -- ForeverDungeonRoutes/Window.lua:1419, :1423 (up, lit) and
    -- Sparkles_Forever/UI/Options.lua:1076-1078 (up, down, lit): a resize grip
    grip = [[Interface\ChatFrame\UI-ChatIM-SizeGrabber-Up]],
    gripDown = [[Interface\ChatFrame\UI-ChatIM-SizeGrabber-Down]],
    gripLight = [[Interface\ChatFrame\UI-ChatIM-SizeGrabber-Highlight]],
}

-- Draws art `key` on `texture`: the part from `left` to `right` and `top`
-- to `bottom` (fractions of the file) when given.
local function Art(texture, key, left, right, top, bottom)
    texture:SetTexture(ART[key])
    if left then
        texture:SetTexCoord(left, right, top, bottom)
    end
end
Kit.Art = Art

-- Adds `texture` to what is under it, as the game draws its highlights
-- (SetBlendMode("ADD"), called on this client at
-- ForeverCore/UI/ContextMenu.lua:425). A texture without SetBlendMode is
-- half seen instead.
local function Glow(texture)
    if texture.SetBlendMode then
        texture:SetBlendMode("ADD")
    else
        texture:SetAlpha(0.5)
    end
end
Kit.Glow = Glow

-- Art `key` as a highlight on `texture`: the quest log's lit row.
local function Light(texture)
    Art(texture, "rowLight")
    Glow(texture)
end
Kit.Light = Light

-- Calls `method` with the values given on each texture of `textures`.
local function Each(textures, method, ...)
    for _, texture in ipairs(textures) do
        texture[method](texture, ...)
    end
end
Kit.Each = Each

local function SliceArt(slice, key)
    for index, texture in ipairs(slice) do
        Art(texture, key, unpack(slice.coords[index]))
    end
end
Kit.SliceArt = SliceArt

-- Art `key` across `owner` in three: `box` ({ left, right, top, bottom }
-- in texels of a `w` by `h` file) with its ends `cap` texels wide drawn
-- `capWidth` wide, and the middle stretched. As tall as `owner`, or
-- `height` from `y` over its bottom. Returns the three textures, left to
-- right; Kit.SliceArt(slice, key) draws another file with the same cut.
local function Slice(owner, layer, key, w, h, box, cap, capWidth, height, y)
    local cuts = { box[1], box[1] + cap, box[2] - cap, box[2] }
    local slice = { coords = {} }
    for index = 1, 3 do
        slice[index] = owner:CreateTexture(nil, layer)
        slice.coords[index] = { cuts[index] / w, cuts[index + 1] / w, box[3] / h, box[4] / h }
    end
    local left, middle, right = slice[1], slice[2], slice[3]
    left:SetPoint("BOTTOMLEFT", 0, y or 0)
    right:SetPoint("BOTTOMRIGHT", 0, y or 0)
    if height then
        left:SetSize(capWidth, height)
        right:SetSize(capWidth, height)
    else
        left:SetPoint("TOPLEFT")
        right:SetPoint("TOPRIGHT")
        left:SetWidth(capWidth)
        right:SetWidth(capWidth)
    end
    middle:SetPoint("TOPLEFT", left, "TOPRIGHT")
    middle:SetPoint("BOTTOMRIGHT", right, "BOTTOMLEFT")
    SliceArt(slice, key)
    return slice
end
Kit.Slice = Slice

-- A border of edge file `key` around `target`, cut as the game's backdrops
-- cut one (Blizzard's Backdrop.lua; the same order and crop at
-- ForeverFishing/JournalStyle.lua:160-183): eight pieces in a row, the left,
-- right, top and bottom sides then the four corners, each 1/8 of the file
-- wide less a texel at each side, from 1/16 to 15/16 of its height; the top
-- and bottom pieces lie on their side (SetTexCoord's eight values, as at
-- SkillUpForever/UI/Buffs.lua:554). Pieces are `size` pixels, reach `out`
-- pixels outside `target`; its sides repeat their piece along them with
-- `tile` (SetTexture's "REPEAT", as at ForeverLevelingBiS/Widgets.lua:4197),
-- are stretched otherwise. Returns the eight textures.
local function Border(target, key, size, out, tile, layer)
    local pieces = {}
    for index = 1, 8 do
        pieces[index] = target:CreateTexture(nil, layer)
        if tile then
            pieces[index]:SetTexture(ART[key], "REPEAT", "REPEAT")
        else
            Art(pieces[index], key)
        end
    end
    local left, right, top, bottom, topLeft, topRight, bottomLeft, bottomRight = unpack(pieces)
    local function From(index) -- the first and last column of piece `index`
        return (index - 1) / 8 + 1 / 128, index / 8 - 1 / 128
    end
    for index, point in ipairs({ "TOPLEFT", "TOPRIGHT", "BOTTOMLEFT", "BOTTOMRIGHT" }) do
        local corner, x0, x1 = pieces[4 + index], From(4 + index)
        corner:SetSize(size, size)
        corner:SetPoint(point, point:find("LEFT") and -out or out, point:find("TOP") and out or -out)
        corner:SetTexCoord(x0, x1, 1 / 16, 15 / 16)
    end
    left:SetPoint("TOPLEFT", topLeft, "BOTTOMLEFT")
    left:SetPoint("BOTTOMRIGHT", bottomLeft, "TOPRIGHT")
    right:SetPoint("TOPLEFT", topRight, "BOTTOMLEFT")
    right:SetPoint("BOTTOMRIGHT", bottomRight, "TOPRIGHT")
    top:SetPoint("TOPLEFT", topLeft, "TOPRIGHT")
    top:SetPoint("BOTTOMRIGHT", topRight, "BOTTOMLEFT")
    bottom:SetPoint("TOPLEFT", bottomLeft, "TOPRIGHT")
    bottom:SetPoint("BOTTOMRIGHT", bottomRight, "BOTTOMLEFT")
    -- How many pieces fit along a side `length` pixels long; one stretched
    -- without `tile` or before the side has a size.
    local function Repeats(length)
        return tile and length and math.max(1, (length + 2 * out) / size - 2) or 1
    end
    local function Cut()
        local across, along = Repeats(target:GetWidth()) - 1 / 16, Repeats(target:GetHeight()) - 1 / 16
        local x0, x1 = From(1)
        left:SetTexCoord(x0, x1, 1 / 16, along)
        x0, x1 = From(2)
        right:SetTexCoord(x0, x1, 1 / 16, along)
        x0, x1 = From(3)
        top:SetTexCoord(x0, across, x1, across, x0, 1 / 16, x1, 1 / 16)
        x0, x1 = From(4)
        bottom:SetTexCoord(x0, across, x1, across, x0, 1 / 16, x1, 1 / 16)
    end
    Cut()
    if tile then
        target:HookScript("OnSizeChanged", Cut)
    end
    return pieces
end
Kit.Border = Border

-- A rule in the classic theme: the game's tooltip divider, 13 pixels tall,
-- centred on the dark theme's 1-pixel line (from `point`, "TOP" or
-- "BOTTOM", `x` in from each side and `y` up).
local function Divider(rule, point, x, y)
    local middle = point == "TOP" and 6 or -6
    Art(rule, "divider")
    rule:SetPoint(point .. "LEFT", x, y + middle)
    rule:SetPoint(point .. "RIGHT", -x, y + middle)
    rule:SetHeight(13)
end
Kit.Divider = Divider

-- A surface in the classic theme: Skin's `bg`, flat `background` (SetSkin
-- paints it; `edges` is empty), under the game's art, and that art's
-- border in `border`. `look`: "dialog", a window's, the dialog border 6
-- pixels out over its dark background; "tooltip", a card's or a list's,
-- the tooltip's border, tinted as an edge.
local function Framed(target, look, background)
    target.look, target.edges = look, {}
    -- (sublevels, as ForeverLevelingBiS/Widgets.lua:324 sets one: the art
    -- over the flat fill)
    target.bg = target:CreateTexture(nil, "BACKGROUND", nil, -8)
    Color(target.bg, background)
    if look == "dialog" then
        -- (4 in: under the border's metal, not past its rounded corners)
        target.bg:SetPoint("TOPLEFT", 4, -4)
        target.bg:SetPoint("BOTTOMRIGHT", -4, 4)
        local fill = target:CreateTexture(nil, "BACKGROUND", nil, -7)
        Art(fill, "dialogFill")
        fill:SetAllPoints(target.bg)
        target.border = Border(target, "dialog", 32, 6, true, "OVERLAY")
    else
        target.bg:SetPoint("TOPLEFT", 3, -3)
        target.bg:SetPoint("BOTTOMRIGHT", -3, 3)
        target.border = Border(target, "tooltip", 16, 0, false, "BORDER")
        Each(target.border, "SetVertexColor", C_EDGE_STRONG[1], C_EDGE_STRONG[2], C_EDGE_STRONG[3])
    end
end
Kit.Framed = Framed

-- The game's check box on `owner`, `size` pixels, centred on `anchor`
-- (`owner` without one), lit under the mouse. Returns the box and its mark,
-- which the caller shows when on.
local function CheckArt(owner, size, anchor)
    local box = owner:CreateTexture(nil, "ARTWORK")
    local mark = owner:CreateTexture(nil, "OVERLAY")
    local light = owner:CreateTexture(nil, "HIGHLIGHT")
    for _, texture in ipairs({ box, mark, light }) do
        texture:SetSize(size, size)
        texture:SetPoint("CENTER", anchor or owner)
    end
    Art(box, "check")
    Art(mark, "checkMark")
    Art(light, "checkLight")
    Glow(light)
    return box, mark
end
Kit.CheckArt = CheckArt

-- A panel of a window: a card with an optional gold title.
local function Card(parent, width, height, title)
    local card = CreateFrame("Frame", nil, parent)
    card:SetSize(width, height)
    if theme == "classic" then
        Framed(card, "tooltip", C_PANEL)
    else
        Skin(card, C_PANEL, C_EDGE)
    end
    if title then
        card.title = Text(card, "GameFontNormal", C_GOLD)
        card.title:SetPoint("TOPLEFT", 14, -12)
        card.title:SetText(title)
        local rule = card:CreateTexture(nil, "ARTWORK")
        card.rule = rule
        if card.look then
            Divider(rule, "TOP", 14, -32)
        else
            Color(rule, C_EDGE)
            rule:SetPoint("TOPLEFT", 14, -32)
            rule:SetPoint("TOPRIGHT", -14, -32)
            rule:SetHeight(1)
        end
    end
    return card
end
Kit.Card = Card
