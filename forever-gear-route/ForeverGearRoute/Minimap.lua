local _, ns = ...

-- The minimap button: click opens or closes the window, right-click opens it
-- with its settings, dragging moves the button around the minimap's edge
-- (ns.db.minimapAngle). Display's "Minimap button" hides it. Drawn with the
-- game's own minimap button art. The game's addon menu opens the window too.

local Map = {}
ns.Minimap = Map

local W = ns.W
local Kit = TiboKit
local ICON = "Interface\\Icons\\INV_Misc_Map_01"

local button

local function Place()
    local angle = math.rad(ns.db.minimapAngle or 205)
    local radius = Minimap:GetWidth() / 2 + 5
    button:ClearAllPoints()
    button:SetPoint("CENTER", Minimap, "CENTER", math.cos(angle) * radius, math.sin(angle) * radius)
end

local function Create()
    button = CreateFrame("Button", "ForeverGearRouteMinimapButton", Minimap)
    button:SetSize(31, 31)
    button:SetFrameStrata("MEDIUM")
    button:SetFrameLevel(8)
    button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    button:RegisterForDrag("LeftButton")
    local back = button:CreateTexture(nil, "BACKGROUND")
    back:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
    back:SetSize(24, 24)
    back:SetPoint("CENTER")
    local icon = button:CreateTexture(nil, "ARTWORK")
    icon:SetTexture(ICON)
    icon:SetSize(20, 20)
    icon:SetPoint("CENTER")
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    local border = button:CreateTexture(nil, "OVERLAY")
    border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
    border:SetSize(53, 53)
    border:SetPoint("TOPLEFT")
    button:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
    W.On(button, "OnClick", function(_, which)
        if which == "RightButton" then
            if not ns.UI.IsShown() then ns.UI.Toggle() end
            ns.Settings.Show()
        else
            ns.UI.Toggle()
        end
    end)
    W.On(button, "OnDragStart", function(self)
        W.On(self, "OnUpdate", function()
            local x, y = GetCursorPosition()
            local scale = Minimap:GetEffectiveScale()
            local cx, cy = Minimap:GetCenter()
            ns.db.minimapAngle = math.deg(math.atan2(y / scale - cy, x / scale - cx))
            Place()
        end)
    end)
    W.On(button, "OnDragStop", function(self) W.On(self, "OnUpdate", nil) end)
    W.On(button, "OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:SetText("Forever Gear Route", 1, 1, 1)
        GameTooltip:AddLine("Click: the gear route. Right-click: with its settings.", Kit.C_GOLD[1], Kit.C_GOLD[2], Kit.C_GOLD[3])
        GameTooltip:AddLine("Drag to move.", Kit.C_MUTED[1], Kit.C_MUTED[2], Kit.C_MUTED[3])
        GameTooltip:Show()
    end)
    W.On(button, "OnLeave", function() GameTooltip:Hide() end)
end

-- Shows or hides the button as the setting says.
function Map.Update()
    if not (ns.db and Minimap) then return end
    if ns.db.minimap and not button then Create() end
    if not button then return end
    button:SetShown(ns.db.minimap and true or false)
    if ns.db.minimap then Place() end
end

-- (the game's addon menu, by the minimap)
function ForeverGearRoute_OnAddonCompartmentClick()
    W.Safe(ns.UI.Toggle)()
end

local loader = CreateFrame("Frame")
loader:RegisterEvent("PLAYER_LOGIN")
W.On(loader, "OnEvent", Map.Update)
