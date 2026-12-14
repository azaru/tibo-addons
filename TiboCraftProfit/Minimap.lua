local addonName, ns = ...

-- Minimap button: TiboKit's (Kit.MinimapButton). Click opens the window, right-click the options, drag moves it. The
-- game's addon menu, by the minimap, opens the window too (the .toc's AddonCompartmentFunc).
-- TiboCraftProfitDB.minimap keeps the shape the minimap library TiboCraftProfit used before gave it: { minimapPos = degrees
-- counter-clockwise from the right, as the kit's angle, hide = bool, lock = bool (no dragging) }.
-- License: GPL-3.0-or-later.

local L = ns.L
local ICON = ns.ICON -- (Theme.lua)
local button

local function Settings()
  local settings = TiboCraftProfitDB.minimap or {}
  TiboCraftProfitDB.minimap = settings
  -- Older versions drew their own button and saved its position as "angle".
  if settings.angle then
    settings.minimapPos, settings.angle = settings.angle % 360, nil
  end
  settings.minimapPos = settings.minimapPos or 200
  return settings
end

-- What the kit's button reads and writes, kept in TiboCraftProfitDB.minimap: shown is not hide, angle is minimapPos.
local state = setmetatable({}, {
  __index = function(_, key)
    if key == "shown" then return not Settings().hide end
    if key == "angle" then return Settings().minimapPos end
  end,
  __newindex = function(_, key, value)
    local settings = Settings()
    if key == "angle" and not settings.lock then settings.minimapPos = value % 360 end
  end,
})

local function OnClick(mouseButton)
  if mouseButton == "RightButton" then ns.OpenOptions() else ns.ToggleWindow() end
end

-- Its tip, as every Tibo button's: the name, then what a click does (the kit adds dragging).
local TOOLTIP = { "TiboCraftProfit", L["Click: open or close the window"], L["Right-click: settings"] }

-- Shows or hides the button as the setting says (made the first time it's shown).
local function Update()
  if not Minimap then return end
  if state.shown and not button then
    button = TiboKit.MinimapButton("TiboCraftProfitMinimapButton", ICON, state, OnClick, TOOLTIP)
  end
  if button then button.Refresh() end
end

-- Whether the button is shown (for Options).
function ns.MinimapButtonShown()
  return not Settings().hide
end

-- quiet: from the Options checkbox, which shows the setting itself.
function ns.ToggleMinimapButton(quiet)
  local settings = Settings()
  settings.hide = not settings.hide
  Update()
  if quiet then return end
  print(settings.hide and L["TiboCraftProfit: minimap button hidden; /tcp minimap to show it again"]
    or L["TiboCraftProfit: minimap button shown"])
end

-- The game's addon menu, by the minimap, calls this (named in the .toc), as it does TiboGearRoute's and TiboRoleBind's.
-- Not tested in game.
function TiboCraftProfit_OnAddonCompartmentClick()
  ns.ToggleWindow()
end

local frame = CreateFrame("Frame")
frame:RegisterEvent("PLAYER_LOGIN")
frame:SetScript("OnEvent", Update)
