-- Hooks into the game's own addon places and into optional addons. Nothing
-- here is needed for TiboRoleBind to work, and no library is embedded: each part
-- runs only when its target exists.
-- License: GPL-3.0-or-later.
local _, ns = ...
local L = ns.L

-- The same key icon as the minimap button (Minimap.lua).
local ICON = "Interface\\Icons\\INV_Misc_Key_03"

-- The minimap's addon menu calls this (named in the .toc).
-- Blizzard's UI source for 1.60.1 loads the compartment for Forever and reads
-- `AddonCompartmentFunc` from the .toc; it calls the function with the addon
-- name and the mouse button (docs/research-phase8.md, part 7).
function TiboRoleBind_OnAddonCompartmentClick()
    ns.ToggleUI()
end

-- Bindings.xml: the names the Key Bindings screen shows, and what the key
-- runs. Blizzard's own modules for 1.60.1 use the same file and globals
-- (docs/research-phase8.md, part 1).
-- TODO: the `category="ADDONS"` attribute was not seen in a Forever source.
BINDING_HEADER_TIBOROLEBIND = "TiboRoleBind"
BINDING_NAME_TIBOROLEBIND_TOGGLE = L["Open or close TiboRoleBind"]
function TiboRoleBind_ToggleWindow()
    ns.ToggleUI()
end

-- A page in the game's options that leads to the window: the kit's, which
-- closes the game's options first (Kit.OptionsPage; how it is listed, and
-- what is documented of it, is in TiboKit's OptionsPage.lua).
local function AddSettingsPage()
    TiboKit.OptionsPage("TiboRoleBind", L["TiboRoleBind has its own window. Type /trb or use the button below."],
        L["Open settings"], function()
            if not (ns.UI.frame and ns.UI.frame:IsShown()) then
                ns.ToggleUI()
            end
        end)
end

-- Lets a skinning addon skin the overlay icons, when the player has one
-- (TiboHub.Skins), in its group "TiboRoleBind" / "Overlay". A failure is
-- reported once and skinning stops.
local skinFailed = false
function ns.SkinIcon(icon)
    if skinFailed or not TiboHub.Has("skins.AddButton") then
        return
    end
    local ok, message = pcall(TiboHub.Skins.AddButton, "TiboRoleBind", "Overlay", icon,
        { Icon = icon.tex, Cooldown = icon.cooldown })
    if not ok then
        skinFailed = true
        ns.ReportError(select(2, TiboHub.SourceKey("skins.AddButton")) or "skins", message)
    end
end

-- The overlay's highlight marks other than its own plain ring (HUD.lua), from
-- a glow library when some addon has loaded one (TiboHub.Glow; LibCustomGlow,
-- which Hekili Forever ships), under the key "TiboRoleBind".
--   ns.Glow.STYLES               the marks it draws, in the order they cycle
--   ns.Glow.Available()          true while the library is there and has not failed
--   ns.Glow.Start(frame, style, rgba)  draws the mark around `frame`; false
--                                when it could not (the first failure is
--                                reported, and it is not available from then on)
--   ns.Glow.Stop(frame, style)
local Glow = { STYLES = { "pixel", "glow", "proc" } }
ns.Glow = Glow
local glowFailed = false

function Glow.Available()
    return not glowFailed and TiboHub.Has("glow.Start")
end

function Glow.Start(frame, style, rgba)
    if not Glow.Available() then
        return false
    end
    local ok, drawn = pcall(TiboHub.Glow.Start, "TiboRoleBind", frame, style, rgba)
    if not ok then
        glowFailed = true
        ns.ReportError("glow", drawn)
    end
    return ok and drawn
end

function Glow.Stop(frame, style)
    if Glow.Available() then
        pcall(TiboHub.Glow.Stop, "TiboRoleBind", frame, style)
    end
end

-- A launcher for broker bars (Titan Panel, ElvUI data texts...), when some
-- other addon has loaded LibDataBroker-1.1: read here, not through TiboHub,
-- since that library is itself the shared standard. Fields from its data
-- specifications: github.com/tekkub/libdatabroker-1-1/wiki/Data-Specifications
local function AddBroker()
    local broker = LibStub and LibStub("LibDataBroker-1.1", true)
    if not broker then
        return
    end
    broker:NewDataObject("TiboRoleBind", {
        type = "launcher",
        text = "TiboRoleBind",
        icon = ICON,
        OnClick = function(_, mouseClick)
            if mouseClick == "RightButton" then
                ns.ToggleHUD()
            else
                ns.ToggleUI()
            end
        end,
        OnTooltipShow = function(tooltip)
            tooltip:AddLine("TiboRoleBind", unpack(TiboKit.C_GOLD))
            tooltip:AddLine(L["Left-click: settings"], 1, 1, 1)
            tooltip:AddLine(L["Right-click: overlay on or off"], 1, 1, 1)
        end,
    })
end

-- At login every addon and library that loads at start is there.
local starter = CreateFrame("Frame")
starter:RegisterEvent("PLAYER_LOGIN")
starter:SetScript("OnEvent", function(self)
    self:UnregisterEvent("PLAYER_LOGIN")
    for where, add in pairs({ ["settings page"] = AddSettingsPage, broker = AddBroker }) do
        local ok, message = pcall(add)
        if not ok then
            ns.ReportError(where, message)
        end
    end
end)
