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

-- A page in the game's options that leads to the window.
-- Blizzard's UI source for 1.60.1: Settings.RegisterCanvasLayoutCategory(frame,
-- name) returns the category first, and RegisterAddOnCategory(category)
-- returns nothing (docs/research-phase8.md, part 7).
local function AddSettingsPage()
    if not (Settings and Settings.RegisterCanvasLayoutCategory and Settings.RegisterAddOnCategory) then
        return
    end
    local panel = CreateFrame("Frame")
    local title = panel:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", 16, -16)
    title:SetText("TiboRoleBind")
    local text = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    text:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -10)
    text:SetText(L["TiboRoleBind has its own window. Type /trb or use the button below."])
    local open = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    open:SetSize(180, 24)
    open:SetPoint("TOPLEFT", text, "BOTTOMLEFT", 0, -12)
    open:SetText(L["Open settings"])
    open:SetScript("OnClick", function()
        if not (ns.UI.frame and ns.UI.frame:IsShown()) then
            ns.ToggleUI()
        end
    end)
    local category = Settings.RegisterCanvasLayoutCategory(panel, "TiboRoleBind")
    Settings.RegisterAddOnCategory(category)
end

-- Lets Masque skin the overlay icons, when the player has it. From its wiki
-- (github.com/SFX-WoW/Masque/wiki): LibStub("Masque", true),
-- Masque:Group(addon, group) and Group:AddButton(button, regions, type,
-- strict); "Aura" is its type for a plain icon, and `strict` keeps it to the
-- regions passed.
-- TODO: the wiki does not say whether a plain Frame (not a Button) is
-- accepted. A failure is reported once and skinning stops.
local masqueGroup
function ns.SkinIcon(icon)
    if masqueGroup == false then
        return
    end
    if not masqueGroup then
        local masque = LibStub and LibStub("Masque", true)
        masqueGroup = masque and masque:Group("TiboRoleBind", "Overlay") or false
        if not masqueGroup then
            return
        end
    end
    local ok, message = pcall(masqueGroup.AddButton, masqueGroup, icon, { Icon = icon.tex, Cooldown = icon.cooldown }, "Aura", true)
    if not ok then
        masqueGroup = false
        ns.ReportError("Masque", message)
    end
end

-- The overlay's highlight marks other than its own plain ring (HUD.lua), from
-- LibCustomGlow-1.0 when some addon has loaded it (Hekili Forever ships it).
--   ns.Glow.STYLES               the marks it draws, in the order they cycle
--   ns.Glow.Available()          true while the library is there and has not failed
--   ns.Glow.Start(frame, style, rgba)  draws the mark around `frame`; false
--                                when it could not (the first failure is
--                                reported, and it is not available from then on)
--   ns.Glow.Stop(frame, style)
-- Calls as read in that library (v1.0, MIT): PixelGlow_Start(frame, color, N,
-- frequency, length, thickness, xOffset, yOffset, border, key),
-- ButtonGlow_Start(frame, color, frequency), ProcGlow_Start(frame, { color,
-- key, startAnim }), and their _Stop.
local Glow = { STYLES = { "pixel", "glow", "proc" } }
ns.Glow = Glow
local glowFailed = false

local function GlowLib()
    return not glowFailed and LibStub and LibStub("LibCustomGlow-1.0", true) or nil
end

local START = {
    pixel = function(glow, frame, color) glow.PixelGlow_Start(frame, color, 8, 0.25, nil, 2, 0, 0, false, "TiboRoleBind") end,
    glow = function(glow, frame, color) glow.ButtonGlow_Start(frame, color, 0.125) end,
    proc = function(glow, frame, color)
        glow.ProcGlow_Start(frame, { color = color, key = "TiboRoleBind", startAnim = false })
    end,
}
local STOP = {
    pixel = function(glow, frame) glow.PixelGlow_Stop(frame, "TiboRoleBind") end,
    glow = function(glow, frame) glow.ButtonGlow_Stop(frame) end,
    proc = function(glow, frame) glow.ProcGlow_Stop(frame, "TiboRoleBind") end,
}

function Glow.Available()
    return GlowLib() ~= nil
end

function Glow.Start(frame, style, rgba)
    local glow = GlowLib()
    if not (glow and START[style]) then
        return false
    end
    local ok, message = pcall(START[style], glow, frame, rgba)
    if not ok then
        glowFailed = true
        ns.ReportError("glow", message)
    end
    return ok
end

function Glow.Stop(frame, style)
    local glow = GlowLib()
    if glow and STOP[style] then
        pcall(STOP[style], glow, frame)
    end
end

-- A launcher for broker bars (Titan Panel, ElvUI data texts...), when some
-- other addon has loaded LibDataBroker-1.1. Fields from its data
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
