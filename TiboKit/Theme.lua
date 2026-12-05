-- TiboKit: the shared look of the Tibo addons. This file: the palette and
-- the drawing helpers every widget is made of.
-- License: GPL-3.0-or-later.
local Kit = {}
TiboKit = Kit -- the kit's only global

-- Theme ----------------------------------------------------------------------
-- Everything is drawn with colour textures (SetColorTexture with an alpha):
-- no image files. Depth comes from stacked translucent layers.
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
local C_WHITE, C_BLACK = Kit.C_WHITE, Kit.C_BLACK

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

-- A panel of a window: a card with an optional gold title.
local function Card(parent, width, height, title)
    local card = CreateFrame("Frame", nil, parent)
    card:SetSize(width, height)
    Skin(card, C_PANEL, C_EDGE)
    if title then
        card.title = Text(card, "GameFontNormal", C_GOLD)
        card.title:SetPoint("TOPLEFT", 14, -12)
        card.title:SetText(title)
        local rule = card:CreateTexture(nil, "ARTWORK")
        Color(rule, C_EDGE)
        rule:SetPoint("TOPLEFT", 14, -32)
        rule:SetPoint("TOPRIGHT", -14, -32)
        rule:SetHeight(1)
    end
    return card
end
Kit.Card = Card
