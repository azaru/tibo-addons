-- TiboTips' minimap button, the kit's (Kit.MinimapButton): a click opens or closes
-- the main window, a right-click opens the report, dragging moves it around the
-- minimap's edge. Its state is TiboTipsDB.minimap itself ({ shown, angle }, made and
-- checked by Core.lua at ADDON_LOADED), which the kit reads and writes. Built at
-- PLAYER_LOGIN, the first time it is shown, behind an existence check and a pcall:
-- this file runs after Core.lua's wrapping, and a failure here leaves no button and
-- nothing else changed. /tibotips minimap (UI.lua) shows or hides it. Its place and
-- look on the minimap: Not tested in game.
-- License: GPL-3.0-or-later.
local _, ns = ...
local Kit = TiboKit
local L = ns.L

-- Its tip, as every Tibo button's: the name, a click, a right-click (the kit adds dragging).
local TOOLTIP = { "TiboTips", L["Click: open or close the window"], L["Right-click: the report"] }

local button

local function OnClick(mouseButton)
    if mouseButton == "RightButton" then
        ns.ShowReport()
    else
        ns.Toggle()
    end
end

-- The saved state, or nil before the saved variables load.
local function State()
    return type(TiboTipsDB) == "table" and type(TiboTipsDB.minimap) == "table" and TiboTipsDB.minimap or nil
end

-- Shows or hides the button as the state says, making it the first time it shows.
local function Update()
    local state = State()
    if not state then
        return
    end
    if state.shown and not button and Minimap and type(Kit.MinimapButton) == "function" then
        local ok, made = pcall(Kit.MinimapButton, "TiboTipsMinimapButton", ns.ICON, state, OnClick, TOOLTIP)
        button = ok and made or nil
    end
    if button then
        pcall(button.Refresh)
    end
end

-- Whether the button is shown (/tibotips minimap).
function ns.MinimapShown()
    local state = State()
    return state ~= nil and state.shown
end

-- Shows (`on`) or hides the button, and remembers it.
function ns.SetMinimapShown(on)
    local state = State()
    if state then
        state.shown = on and true or false
        Update()
    end
end

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")
events:SetScript("OnEvent", Update)
