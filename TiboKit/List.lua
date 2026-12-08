-- TiboKit lists that draw only the rows in view: column titles, rows and the
-- scroll bar beside them. The caller keeps the data, sorts it, fills the rows
-- and moves them as the bar moves.
-- License: GPL-3.0-or-later.
local Kit = TiboKit
local Color, Text, ShowTip, HideTip = Kit.Color, Kit.Text, Kit.ShowTip, Kit.HideTip
local C_CONTROL, C_GOLD = Kit.C_CONTROL, Kit.C_GOLD
local C_TEXT, C_MUTED, C_WHITE = Kit.C_TEXT, Kit.C_MUTED, Kit.C_WHITE

local function Paint(text, color)
    text:SetTextColor(color[1], color[2], color[3])
end

-- A column's title, `width` by `height`: grey text from its left edge
-- (button.text, which the caller writes), white under the mouse, where it
-- explains itself as any control does (tipTitle, see ShowTip). Takes left
-- and right clicks: onClick(self, mouseButton).
function Kit.ColumnTitle(parent, width, height, onClick)
    local button = CreateFrame("Button", nil, parent)
    button:SetSize(width, height)
    button.text = Text(button, "GameFontNormalSmall", C_MUTED)
    button.text:SetAllPoints()
    button.text:SetJustifyH("LEFT")
    button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    button:SetScript("OnClick", onClick)
    button:SetScript("OnEnter", function(self)
        Paint(self.text, C_TEXT)
        ShowTip(self)
    end)
    button:SetScript("OnLeave", function(self)
        Paint(self.text, C_MUTED)
        HideTip(self)
    end)
    return button
end

-- A row of a list, `width` by `height`: lighter under the mouse, and tinted
-- gold with a gold bar on its left while selected (row:SetSelected(on));
-- lit as the game's quest log in the classic theme.
-- Its scripts are the caller's.
function Kit.ListRow(parent, width, height)
    local row = CreateFrame("Button", nil, parent)
    row:SetSize(width, height)
    local hover = row:CreateTexture(nil, "HIGHLIGHT")
    hover:SetAllPoints()
    row.tint = row:CreateTexture(nil, "BACKGROUND")
    row.tint:SetAllPoints()
    if Kit.Theme() == "classic" then
        -- The quest log's light, and tinted gold for the selected row.
        row.look = "row"
        Kit.Light(hover)
        Kit.Light(row.tint)
        row.tint:SetVertexColor(C_GOLD[1], C_GOLD[2], C_GOLD[3])
    else
        Color(hover, C_WHITE, 0.035)
        Color(row.tint, C_GOLD, 0.08)
    end
    row.mark = row:CreateTexture(nil, "BORDER")
    Color(row.mark, C_GOLD)
    row.mark:SetPoint("TOPLEFT")
    row.mark:SetPoint("BOTTOMLEFT")
    row.mark:SetWidth(2)
    function row:SetSelected(on)
        if on then
            self.tint:Show()
            self.mark:Show()
        else
            self.tint:Hide()
            self.mark:Hide()
        end
    end
    row:SetSelected(false)
    return row
end

-- The scroll bar of such a list, `height` tall: a thin track with a thumb,
-- as Kit.Scroll's (Kit.ScrollThumb). Set its range and place with
-- SetMinMaxValues and SetValue; onChange(value) gets the value, whole, as it
-- moves. The mouse wheel over the list is the caller's.
function Kit.ListScrollBar(parent, height, onChange)
    local bar = CreateFrame("Slider", nil, parent)
    bar:SetOrientation("VERTICAL")
    bar:SetSize(6, height)
    local track = bar:CreateTexture(nil, "BACKGROUND")
    Color(track, C_CONTROL)
    track:SetAllPoints()
    bar:SetThumbTexture(Kit.ScrollThumb(bar))
    bar:SetMinMaxValues(0, 0)
    bar:SetValueStep(1)
    bar:SetValue(0)
    bar:SetScript("OnValueChanged", function(_, value) onChange(math.floor(value + 0.5)) end)
    return bar
end
