-- TiboKit window parts: the window frame, its header, header tabs, the
-- panel docked beside it and the status bar along its bottom.
-- License: GPL-3.0-or-later.
local Kit = TiboKit
local Color, Text, Skin, Shadow, Fade = Kit.Color, Kit.Text, Kit.Skin, Kit.Shadow, Kit.Fade
local C_WINDOW, C_HEADER, C_EDGE, C_EDGE_STRONG = Kit.C_WINDOW, Kit.C_HEADER, Kit.C_EDGE, Kit.C_EDGE_STRONG
local C_GOLD, C_EMPTY, C_TEXT, C_MUTED, C_WHITE = Kit.C_GOLD, Kit.C_EMPTY, Kit.C_TEXT, Kit.C_MUTED, Kit.C_WHITE

local function SetShown(region, shown)
    if shown then
        region:Show()
    else
        region:Hide()
    end
end

-- The window fades in when it opens.
local function FadeIn(self, delta)
    local alpha = math.min(1, (self.fade or 0) + delta / 0.12)
    self.fade = alpha
    self:SetAlpha(alpha)
    if alpha >= 1 then
        self:SetScript("OnUpdate", nil)
    end
end

-- A window in the middle of the screen, dragged with the left button. Its
-- global name `name` lets Esc close it. Not DIALOG: the spellbook and bags
-- must be able to sit on top, to drag spells and items into it.
function Kit.Window(name, width, height)
    local frame = CreateFrame("Frame", name, UIParent)
    frame:SetSize(width, height)
    frame:SetPoint("CENTER")
    -- SetToplevel is in Blizzard's frame API documentation for 1.60.1.
    frame:SetFrameStrata("MEDIUM")
    frame:SetToplevel(true)
    frame:EnableMouse(true)
    frame:SetMovable(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", frame.StartMoving)
    frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
    frame:SetScript("OnShow", function(self)
        self.fade = 0
        self:SetAlpha(0)
        self:SetScript("OnUpdate", FadeIn)
    end)
    tinsert(UISpecialFrames, name) -- Esc closes it
    Skin(frame, C_WINDOW, C_EDGE_STRONG)
    return frame
end

-- The header of a window, `height` pixels tall: a bar a little lighter at
-- the top, a gold line on it, `icon` in a thin gold frame and a gold title.
-- Returns the title.
function Kit.Header(frame, text, icon, height)
    Shadow(frame, 6)
    local header = frame:CreateTexture(nil, "BORDER")
    Color(header, C_HEADER)
    header:SetPoint("TOPLEFT", 1, -1)
    header:SetPoint("TOPRIGHT", -1, -1)
    header:SetHeight(height - 1)
    Fade(frame, "ARTWORK", 1, 24, C_WHITE, 0.05, 0, 1)
    local accent = frame:CreateTexture(nil, "OVERLAY")
    Color(accent, C_GOLD, 0.9)
    accent:SetPoint("TOPLEFT", 1, -1)
    accent:SetPoint("TOPRIGHT", -1, -1)
    accent:SetHeight(1)
    local rule = frame:CreateTexture(nil, "ARTWORK")
    Color(rule, C_EDGE)
    rule:SetPoint("TOPLEFT", 1, -height)
    rule:SetPoint("TOPRIGHT", -1, -height)
    rule:SetHeight(1)

    local rim = frame:CreateTexture(nil, "ARTWORK")
    Color(rim, C_GOLD, 0.55)
    rim:SetSize(28, 28)
    rim:SetPoint("TOPLEFT", 18, -12)
    local image = frame:CreateTexture(nil, "OVERLAY")
    image:SetTexture(icon)
    image:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    image:SetPoint("TOPLEFT", rim, "TOPLEFT", 1, -1)
    image:SetPoint("BOTTOMRIGHT", rim, "BOTTOMRIGHT", -1, 1)

    local title = Text(frame, "GameFontNormalLarge", C_GOLD, 17)
    title:SetPoint("LEFT", rim, "RIGHT", 10, 0)
    title:SetText(text)
    return title
end

-- A panel docked beside `window`, `width` wide and as tall as it: the
-- window's surface, a header (`title`, `icon` and `height` as Kit.Header's)
-- and a close button that runs `onClose`. It starts hidden. panel:Dock()
-- puts it on the window's right, or on its left when the screen has no room
-- there: call it before showing the panel.
function Kit.SidePanel(window, width, title, icon, height, onClose)
    local panel = CreateFrame("Frame", nil, window)
    panel:SetWidth(width)
    panel:EnableMouse(true)
    panel:Hide()
    Skin(panel, C_WINDOW, C_EDGE_STRONG)
    panel.title = Kit.Header(panel, title, icon, height)
    local close = Kit.FlatButton(panel, 26, "X", onClose, "danger")
    close:SetPoint("TOPRIGHT", -14, -14)
    function panel:Dock()
        self:ClearAllPoints()
        -- (the window's edge is in its own scale, the screen's width is not)
        local right, screen, scale = window:GetRight(), UIParent:GetWidth(), window:GetScale() or 1
        if right and screen and (right + width + 4) * scale > screen then
            self:SetPoint("TOPRIGHT", window, "TOPLEFT", -4, 0)
            self:SetPoint("BOTTOMRIGHT", window, "BOTTOMLEFT", -4, 0)
        else
            self:SetPoint("TOPLEFT", window, "TOPRIGHT", 4, 0)
            self:SetPoint("BOTTOMLEFT", window, "BOTTOMRIGHT", 4, 0)
        end
    end
    return panel
end

-- A tab of the header: gold with a line under it when it is the one shown
-- (`button.on`), white under the mouse, grey otherwise.
local function PaintTab(button, hover)
    local color = button.on and C_GOLD or hover and C_TEXT or C_MUTED
    button.text:SetTextColor(color[1], color[2], color[3])
    SetShown(button.underline, button.on)
end
Kit.PaintTab = PaintTab

-- One tab in a header `height` pixels tall, `x` pixels from its left edge.
-- Returns the tab and its width; the caller sets `on` and paints it.
function Kit.Tab(parent, text, x, height, onClick)
    local button = CreateFrame("Button", nil, parent)
    button.text = Text(button, "GameFontNormal", C_MUTED)
    button.text:SetPoint("CENTER", 0, -1)
    button.text:SetText(text)
    local width = (button.text:GetStringWidth() or 60) + 26
    button:SetSize(width, height - 2)
    button:SetPoint("TOPLEFT", x, -2)
    button.underline = button:CreateTexture(nil, "OVERLAY")
    Color(button.underline, C_GOLD)
    button.underline:SetPoint("BOTTOMLEFT", 4, -1)
    button.underline:SetPoint("BOTTOMRIGHT", -4, -1)
    button.underline:SetHeight(2)
    button:SetScript("OnClick", onClick)
    button:SetScript("OnEnter", function(self) PaintTab(self, true) end)
    button:SetScript("OnLeave", function(self) PaintTab(self, false) end)
    return button, width
end

-- The status bar along the bottom of a window, `height` pixels tall: a gold
-- dot and a line of grey text on the left, a red notice on the right.
-- Returns the dot, the line and the notice; the caller fills them.
function Kit.StatusBar(frame, height)
    local footer = frame:CreateTexture(nil, "BORDER")
    Color(footer, C_HEADER)
    footer:SetPoint("BOTTOMLEFT", 1, 1)
    footer:SetPoint("BOTTOMRIGHT", -1, 1)
    footer:SetHeight(height - 1)
    local rule = frame:CreateTexture(nil, "ARTWORK")
    Color(rule, C_EDGE)
    rule:SetPoint("BOTTOMLEFT", 1, height)
    rule:SetPoint("BOTTOMRIGHT", -1, height)
    rule:SetHeight(1)
    local dot = frame:CreateTexture(nil, "ARTWORK")
    Color(dot, C_GOLD)
    dot:SetSize(4, 4)
    dot:SetPoint("BOTTOMLEFT", 20, 12)
    local notice = Text(frame, "GameFontHighlightSmall", C_EMPTY)
    notice:SetPoint("BOTTOMRIGHT", -20, 9)
    local line = Text(frame, "GameFontHighlightSmall", C_MUTED)
    line:SetPoint("BOTTOMLEFT", 32, 9)
    line:SetWidth(frame:GetWidth() - 64)
    line:SetJustifyH("LEFT")
    line:SetWordWrap(false)
    return dot, line, notice
end
