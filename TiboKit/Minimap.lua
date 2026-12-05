-- TiboKit minimap button: a round button on the minimap's edge, in the
-- game's own minimap button look, that can be dragged around that edge.
-- License: GPL-3.0-or-later.
local Kit = TiboKit

-- The standard round look. The texture IDs, sizes and offsets are the ones
-- LibDBIcon-1.0 uses in other addons that run on Forever:
-- 136430 = Interface\\Minimap\\MiniMap-TrackingBorder (the round ring),
-- 136467 = Interface\\Minimap\\UI-Minimap-Background,
-- 136477 = Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight.
local RING, BACKGROUND, HIGHLIGHT = 136430, 136467, 136477
local RADIUS = 5 -- how far outside the minimap edge the button sits
local ANGLE = 225 -- where it sits while the state has no angle

-- A button named `name` (a global frame name) showing `icon` (a texture
-- path or file ID). `state` is a table the caller owns and may save: the
-- button reads `state.shown` and `state.angle` (degrees, counter-clockwise
-- from the right) each time, and writes `state.angle` while it is dragged.
-- `onClick(mouseButton)` gets "LeftButton" or "RightButton"; `tooltip(tip)`
-- fills GameTooltip (SetText, AddLine) when the button is pointed at. Both
-- may be nil. Call button:Refresh() to show or hide it as `state.shown`
-- says, at `state.angle`. Needs the game's Minimap frame.
function Kit.MinimapButton(name, icon, state, onClick, tooltip)
    local button = CreateFrame("Button", name, Minimap)
    button:SetSize(31, 31)
    button:SetFrameStrata("MEDIUM")
    button:SetFrameLevel(8)
    button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    button:RegisterForDrag("LeftButton")
    button:SetHighlightTexture(HIGHLIGHT)

    local ring = button:CreateTexture(nil, "OVERLAY")
    ring:SetSize(53, 53)
    ring:SetTexture(RING)
    ring:SetPoint("TOPLEFT")
    local background = button:CreateTexture(nil, "BACKGROUND")
    background:SetSize(20, 20)
    background:SetTexture(BACKGROUND)
    background:SetPoint("TOPLEFT", 7, -5)
    local picture = button:CreateTexture(nil, "ARTWORK")
    picture:SetSize(17, 17)
    picture:SetTexture(icon)
    picture:SetPoint("TOPLEFT", 7, -6)

    local function Place()
        local angle = math.rad(state.angle or ANGLE)
        local radius = Minimap:GetWidth() / 2 + RADIUS
        button:ClearAllPoints()
        button:SetPoint("CENTER", Minimap, "CENTER", math.cos(angle) * radius, math.sin(angle) * radius)
    end

    -- While dragging, the button follows the cursor around the minimap edge.
    -- GetCursorPosition is tagged for Forever on warcraft.wiki.gg (it ignores
    -- the UI scale, hence the division) and GetEffectiveScale is in Blizzard's
    -- frame API documentation for 1.60.1.
    local function FollowCursor()
        local scale = Minimap:GetEffectiveScale()
        local cursorX, cursorY = GetCursorPosition()
        local centerX, centerY = Minimap:GetCenter()
        state.angle = math.deg(math.atan2(cursorY / scale - centerY, cursorX / scale - centerX))
        Place()
    end

    if onClick then
        button:SetScript("OnClick", function(_, mouseButton) onClick(mouseButton) end)
    end
    button:SetScript("OnDragStart", function(self) self:SetScript("OnUpdate", FollowCursor) end)
    button:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)
    if tooltip then
        button:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_LEFT")
            tooltip(GameTooltip)
            GameTooltip:Show()
        end)
        button:SetScript("OnLeave", function() GameTooltip:Hide() end)
    end

    function button.Refresh()
        if state.shown then
            Place()
            button:Show()
        else
            button:Hide()
        end
    end
    return button
end
