-- Minimap button: opens the window, toggles the overlay, can be dragged
-- around the minimap and hidden (ns.opt.minimap: { shown, angle }, the
-- account's or this character's, Settings.lua). The button itself is
-- TiboKit's (Kit.MinimapButton).
-- License: GPL-3.0-or-later.
local _, ns = ...
local L = ns.L

-- A key: this file path is used by other addons installed on Forever.
local ICON = "Interface\\Icons\\INV_Misc_Key_03"

local button

-- What the kit's button reads and writes: it keeps this table, so the table
-- stays the same and forwards to the minimap settings in use, which change
-- when the addon settings go from the account to this character.
local state = setmetatable({}, {
    __index = function(_, key) return ns.opt.minimap[key] end,
    __newindex = function(_, key, value) ns.opt.minimap[key] = value end,
})

local function OnClick(mouseClick)
    if mouseClick == "RightButton" then
        ns.ToggleHUD()
    else
        ns.ToggleUI()
    end
end

-- Shows or hides the button to match the saved setting.
function ns.UpdateMinimapButton()
    if not Minimap then
        return
    end
    if ns.opt.minimap.shown and not button then
        -- The tip every Tibo button shows; the kit adds its line for dragging.
        button = TiboKit.MinimapButton("TiboRoleBindMinimapButton", ICON, state, OnClick,
            { "TiboRoleBind", L["Left-click: settings"], L["Right-click: overlay on or off"] })
    end
    if button then
        button:Refresh()
    end
end

function ns.ToggleMinimapButton()
    ns.opt.minimap.shown = not ns.opt.minimap.shown
    ns.UpdateMinimapButton()
    if ns.RefreshUI then
        ns.RefreshUI()
    end
    return ns.opt.minimap.shown
end
