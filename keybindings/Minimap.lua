-- Minimap button: opens the window, toggles the overlay, can be dragged
-- around the minimap and hidden (TiboRoleBindDB.minimap, account-wide). The
-- button itself is TiboKit's (Kit.MinimapButton).
-- License: GPL-3.0-or-later.
local _, ns = ...
local L = ns.L
local C_GOLD = TiboKit.C_GOLD

-- A key: this file path is used by other addons installed on Forever.
local ICON = "Interface\\Icons\\INV_Misc_Key_03"

local button

local function OnClick(mouseClick)
    if mouseClick == "RightButton" then
        ns.ToggleHUD()
    else
        ns.ToggleUI()
    end
end

local function Tooltip(tip)
    tip:AddLine("TiboRoleBind", unpack(C_GOLD))
    tip:AddLine(L["Left-click: settings"], 1, 1, 1)
    tip:AddLine(L["Right-click: overlay on or off"], 1, 1, 1)
    tip:AddLine(L["Drag: move around the minimap"], 1, 1, 1)
end

-- Shows or hides the button to match the saved setting.
function ns.UpdateMinimapButton()
    if not Minimap then
        return
    end
    if TiboRoleBindDB.minimap.shown and not button then
        button = TiboKit.MinimapButton("TiboRoleBindMinimapButton", ICON, TiboRoleBindDB.minimap, OnClick, Tooltip)
    end
    if button then
        button:Refresh()
    end
end

function ns.ToggleMinimapButton()
    TiboRoleBindDB.minimap.shown = not TiboRoleBindDB.minimap.shown
    ns.UpdateMinimapButton()
    if ns.RefreshUI then
        ns.RefreshUI()
    end
    return TiboRoleBindDB.minimap.shown
end
