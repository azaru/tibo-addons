local _, ns = ...

-- The minimap button: click opens or closes the window, right-click opens it
-- with its settings, dragging moves the button around the minimap's edge
-- (ns.db.minimapAngle). Display's "Minimap button" hides it. The button is
-- the kit's (Kit.MinimapButton), and so is the look of its tooltip. The
-- game's addon menu opens the window too. Its tooltip is in the player's
-- language (ns.L).
-- License: GPL-3.0-or-later.

local Map = {}
ns.Minimap = Map

local W, L = ns.W, ns.L
local Kit = TiboKit
local ICON = "Interface\\Icons\\INV_Misc_Map_01"

local button

-- What the kit's button reads and writes, kept where they have always been:
-- `shown` is ns.db.minimap, `angle` is ns.db.minimapAngle.
local state = setmetatable({}, {
    __index = function(_, key)
        if key == "shown" then return ns.db.minimap end
        if key == "angle" then return ns.db.minimapAngle or 205 end
    end,
    __newindex = function(_, key, value)
        if key == "angle" then ns.db.minimapAngle = value end
    end,
})

local function OnClick(which)
    if which == "RightButton" then
        local frame = ns.UI.Frame()
        if not (frame and frame:IsShown()) then ns.UI.Toggle() end
        ns.Settings.Show()
    else
        ns.UI.Toggle()
    end
end

-- (the kit draws it as every Tibo button's tip, and adds its line on dragging)
local TOOLTIP = { "TiboGearRoute", L["Click: the gear route"], L["Right-click: with its settings"] }

-- Shows or hides the button as the setting says.
function Map.Update()
    if not (ns.db and Minimap) then return end
    if ns.db.minimap and not button then
        button = Kit.MinimapButton("TiboGearRouteMinimapButton", ICON, state, W.Safe(OnClick), TOOLTIP)
    end
    if button then button:Refresh() end
end

-- (the game's addon menu, by the minimap)
function TiboGearRoute_OnAddonCompartmentClick()
    W.Safe(ns.UI.Toggle)()
end

local loader = CreateFrame("Frame")
loader:RegisterEvent("PLAYER_LOGIN")
W.On(loader, "OnEvent", Map.Update)
