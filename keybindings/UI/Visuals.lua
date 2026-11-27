-- Visuals tab: how the on-screen overlay looks.
-- License: GPL-3.0-or-later.
local _, ns = ...
local L = ns.L
local UI = ns.UI

-- Seventeen rows in two cards fill the page at this row height. Everything
-- is account-wide except the first two rows.
local ROW = 26

-- A swatch for one of the overlay's colours (ns.HUDColor).
local function ColorOf(name, tip)
    return { tip, function() return ns.HUDColor(name) end, function(r, g, b) ns.SetHUDColor(name, r, g, b) end }
end
-- One on/off button for the overlay cell of each modifier.
local function ModToggles()
    local toggles = {}
    for index, def in ipairs(ns.HUD_MODIFIERS) do
        toggles[index] = { function() return def[2], ns.HUDModShown(def[1]) end,
            function() ns.ToggleHUDMod(def[1]) end }
    end
    return toggles
end

local function CreateVisualsPage(page)
    UI.SettingsCards(page, {
        { "Overlay", {
            { "On-screen overlay", "The icons that show what each key casts while you play. This character only.",
                function() return RoleBindCharDB.hud.shown and L["Shown"] or L["Hidden"], RoleBindCharDB.hud.shown end,
                function() ns.ToggleHUD() end },
            { "Overlay position", "Puts the overlay back under the middle of the screen. You move it by dragging its \"RoleBind\" label.",
                function() return L["Reset position"], false end,
                function() ns.ResetHUDPosition() end },
            { "Overlay size", "How big the overlay is drawn on screen.",
                slider = { 60, 160, 5, "%d %%",
                    function() return math.floor((RoleBindDB.hudScale or 1) * 100 + 0.5) end,
                    function(value) ns.SetHUDOption("hudScale", value / 100) end } },
            { "Overlay opacity", "How see-through the overlay is. Lower values keep it out of the way.",
                slider = { 20, 100, 5, "%d %%",
                    function() return math.floor((RoleBindDB.hudAlpha or 1) * 100 + 0.5) end,
                    function(value) ns.SetHUDOption("hudAlpha", value / 100) end } },
            { "Icon spacing", "The gap between the icons, in pixels.",
                slider = { 0, 12, 1, "%d px",
                    function() return RoleBindDB.hudGap or 4 end,
                    function(value) ns.SetHUDOption("hudGap", value) end } },
            { "Only in combat", "Hides the overlay until a fight starts, and again when it ends.",
                function() return RoleBindDB.hudCombatOnly and L["On"] or L["Off"], RoleBindDB.hudCombatOnly end,
                function() ns.ToggleHUDCombatOnly() end },
            { "Overlay order", "Which group is drawn on the left. Mouse first suits a left-handed mouse.",
                function() return RoleBindDB.hudMouseFirst and L["Mouse, keyboard"] or L["Keyboard, mouse"], false end,
                function() ns.SwapHUD() end },
            { "Movement keys", "Draws your movement keys on the overlay as dim empty cells, so you can see where your hand rests.",
                function() return RoleBindDB.hudMovement and L["Shown"] or L["Hidden"], RoleBindDB.hudMovement end,
                function() ns.ToggleHUDMovement() end },
            { "Keys without a spell", "Keys whose role has nothing to cast on this character, drawn as dim empty cells.",
                function() return RoleBindDB.hudHideEmpty and L["Hidden"] or L["Shown"], not RoleBindDB.hudHideEmpty end,
                function() ns.SetHUDOption("hudHideEmpty", not RoleBindDB.hudHideEmpty or nil) end },
            { "Modifier keys", "Which modifiers get a small cell on the overlay. A cell lights up while you hold the key and when the recommended spell needs it.",
                toggles = ModToggles() },
            { "\"RoleBind\" label", "The small text above the overlay. Hidden, you can still drag the overlay from that spot.",
                function() return RoleBindDB.hudHideTitle and L["Hidden"] or L["Shown"], not RoleBindDB.hudHideTitle end,
                function() ns.SetHUDOption("hudHideTitle", not RoleBindDB.hudHideTitle or nil) end },
        } },
        { "Icons", {
            { "Key highlight", "How the overlay marks the key to press, and its three colours. Dashes, glow and burst need LibCustomGlow, which Hekili Forever brings.",
                function() return L["highlight." .. ns.HintStyle()], false end,
                function() ns.CycleHintStyle() end,
                swatches = { ColorOf("Primary", "Rotation colour"), ColorOf("Defensives", "Defensive colour"),
                    ColorOf("Interrupts", "Interrupt colour") } },
            { "Highlight offset", "How far outside the icon the highlight runs. Raise it if the glow sits over the icon.",
                slider = { 0, 8, 1, "%d px",
                    function() return RoleBindDB.hudGlowOffset or 3 end,
                    function(value) ns.SetHUDOption("hudGlowOffset", value) end } },
            { "Key names", "The name of the key in the corner of each icon.",
                function() return RoleBindDB.hudHideLabels and L["Hidden"] or L["Shown"], not RoleBindDB.hudHideLabels end,
                function() ns.SetHUDOption("hudHideLabels", not RoleBindDB.hudHideLabels or nil) end },
            { "Key name size", "How big the key names are written.",
                slider = { 8, 16, 1, "%d",
                    function() return RoleBindDB.hudLabelSize or 10 end,
                    function(value) ns.SetHUDOption("hudLabelSize", value) end } },
            { "Press flash", "A gold border for a moment on the key you press.",
                function() return RoleBindDB.hudNoFlash and L["Off"] or L["On"], not RoleBindDB.hudNoFlash end,
                function() ns.SetHUDOption("hudNoFlash", not RoleBindDB.hudNoFlash or nil) end,
                swatches = { ColorOf("flash", "Flash colour") } },
            { "Cooldown numbers", "The seconds left, written over the cooldown sweep by the game.",
                function() return RoleBindDB.hudHideNumbers and L["Hidden"] or L["Shown"], not RoleBindDB.hudHideNumbers end,
                function() ns.SetHUDOption("hudHideNumbers", not RoleBindDB.hudHideNumbers or nil) end },
            { "Out-of-range tint", "Icons turn red when the spell cannot reach your target.",
                function() return RoleBindDB.hudNoRange and L["Off"] or L["On"], not RoleBindDB.hudNoRange end,
                function() ns.SetHUDOption("hudNoRange", not RoleBindDB.hudNoRange or nil) end },
        } },
    }, ROW)
end
UI.CreateVisualsPage = CreateVisualsPage
