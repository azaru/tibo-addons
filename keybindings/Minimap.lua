-- Minimap button: opens the window, toggles the overlay, can be dragged
-- around the minimap and hidden (RoleBindDB.minimap, account-wide).
-- License: GPL-3.0-or-later.
local _, ns = ...
local L = ns.L
local C_GOLD = TiboKit.C_GOLD

-- The standard round look. The texture IDs, sizes and offsets are the ones
-- LibDBIcon-1.0 uses in other addons that run on Forever:
-- 136430 = Interface\\Minimap\\MiniMap-TrackingBorder (the round ring),
-- 136467 = Interface\\Minimap\\UI-Minimap-Background,
-- 136477 = Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight.
local RING, BACKGROUND, HIGHLIGHT = 136430, 136467, 136477
-- A key: this file path is used by other addons installed on Forever.
local ICON = "Interface\\Icons\\INV_Misc_Key_03"
local RADIUS = 5 -- how far outside the minimap edge the button sits

local button

local function Place()
    local angle = math.rad(RoleBindDB.minimap.angle)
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
    RoleBindDB.minimap.angle = math.deg(math.atan2(cursorY / scale - centerY, cursorX / scale - centerX))
    Place()
end

local function Create()
    button = CreateFrame("Button", "RoleBindMinimapButton", Minimap)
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
    local icon = button:CreateTexture(nil, "ARTWORK")
    icon:SetSize(17, 17)
    icon:SetTexture(ICON)
    icon:SetPoint("TOPLEFT", 7, -6)

    button:SetScript("OnClick", function(_, mouseClick)
        if mouseClick == "RightButton" then
            ns.ToggleHUD()
        else
            ns.ToggleUI()
        end
    end)
    button:SetScript("OnDragStart", function(self) self:SetScript("OnUpdate", FollowCursor) end)
    button:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)
    button:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:AddLine("RoleBind", unpack(C_GOLD))
        GameTooltip:AddLine(L["Left-click: settings"], 1, 1, 1)
        GameTooltip:AddLine(L["Right-click: overlay on or off"], 1, 1, 1)
        GameTooltip:AddLine(L["Drag: move around the minimap"], 1, 1, 1)
        GameTooltip:Show()
    end)
    button:SetScript("OnLeave", function() GameTooltip:Hide() end)
end

-- Shows or hides the button to match the saved setting.
function ns.UpdateMinimapButton()
    if not Minimap then
        return
    end
    if RoleBindDB.minimap.shown then
        if not button then
            Create()
        end
        Place()
        button:Show()
    elseif button then
        button:Hide()
    end
end

function ns.ToggleMinimapButton()
    RoleBindDB.minimap.shown = not RoleBindDB.minimap.shown
    ns.UpdateMinimapButton()
    if ns.RefreshUI then
        ns.RefreshUI()
    end
    return RoleBindDB.minimap.shown
end
