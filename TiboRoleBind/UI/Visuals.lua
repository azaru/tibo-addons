-- Visuals tab: how the on-screen overlay looks.
-- License: GPL-3.0-or-later.
local _, ns = ...
local L = ns.L
local UI = ns.UI

-- Two cards side by side (UI.SettingsCard). The first two rows are this
-- character's; the rest are the overlay looks, the account's or this
-- character's own copy (ns.opt, switched in the General tab). At any
-- size of the window the two columns share the page's width (the sample
-- card moving and widening with the right one, its drawing its size), and
-- the help panel under them takes the page's width and the rest of its
-- height.

-- A swatch for one of the overlay's colours (ns.HUDColor).
local function ColorOf(name, tip)
    return { tip, function() return ns.HUDColor(name) end, function(r, g, b)
        ns.SetHUDColor(name, r, g, b)
        UI.Refresh() -- the sample wears the colour
    end }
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

-- A sample of the overlay inside the tab: six of the character's keys drawn
-- with the look being set (spacing, key names, opacity). Three of them wear
-- the highlight in its colours and in the style in use, animated as on the
-- overlay, and a fourth repeats the press flash.
local sample, sampleCard
local SAMPLE_MARKS = { "Primary", "Defensives", "Interrupts", "flash" }
local FLASH, FLASH_EVERY = 0.3, 1.5 -- seconds the flash lasts, and between two

local function RedrawSample()
    if not sample then
        return
    end
    local rows = {}
    for _, row in ipairs(ns.Plan()) do
        if row.key and row.action and #rows < #sample.cells then
            rows[#rows + 1] = row
        end
    end
    local gap, out = ns.opt.hudGap or 4, ns.opt.hudGlowOffset or 3
    sample.holder:SetAlpha(ns.opt.hudAlpha or 1)
    for index, cell in ipairs(sample.cells) do
        local row = rows[index]
        cell:ClearAllPoints()
        cell:SetPoint("LEFT", (index - 1) * (36 + gap + 8), 0)
        local mark = row and SAMPLE_MARKS[index]
        cell.flashing = mark == "flash" and not ns.opt.hudNoFlash
        cell.ring:ClearAllPoints()
        cell.ring:SetPoint("TOPLEFT", -math.max(out, 2), math.max(out, 2))
        cell.ring:SetPoint("BOTTOMRIGHT", math.max(out, 2), -math.max(out, 2))
        cell.glowBox:SetSize(36 + 2 * out, 36 + 2 * out)
        if cell.out ~= out then
            cell.out, cell.hintShown = out, false -- redrawn at the new size
        end
        if mark and mark ~= "flash" then
            ns.SampleHint(cell, ns.HUDColor(mark))
        else
            ns.SampleHint(cell)
        end
        if cell.flashing then
            local r, g, b = ns.HUDColor("flash")
            cell.ring:SetColorTexture(r, g, b, 1)
            cell.wash:SetColorTexture(r, g, b, 1)
            cell.ring:Show()
            cell.wash:Show()
        else
            cell.wash:Hide()
            if not cell.hintStyle then
                cell.ring:Hide()
            end
        end
        if row then
            cell.tex:SetTexture(UI.ActionIcon(row.action))
            cell.label:SetText(UI.ShortKey(row.entry) or "")
            if cell.labelFont then
                cell.label:SetFont(cell.labelFont, ns.opt.hudLabelSize or 10, "OUTLINE")
            end
            if ns.opt.hudHideLabels then
                cell.label:Hide()
            else
                cell.label:Show()
            end
            cell:Show()
        else
            cell:Hide()
        end
    end
end

-- Every frame the tab is open: the plain ring breathes as on the overlay
-- (the other styles animate themselves) and the flash cell is "pressed"
-- again every FLASH_EVERY seconds.
local function AnimateSample(_, delta)
    sample.time = (sample.time or 0) + delta
    local breath = 0.55 + 0.45 * math.abs(math.sin(sample.time * 4))
    local flash = math.max(0, 1 - (sample.time % FLASH_EVERY) / FLASH)
    for _, cell in ipairs(sample.cells) do
        if cell.flashing then
            cell.ring:SetAlpha(flash)
            cell.wash:SetAlpha(flash * 0.3)
        elseif cell.hintStyle == "ring" then
            cell.ring:SetAlpha(breath)
        end
    end
end

local function CreateSample(page, x, y, width, height)
    local card = UI.Card(page, width, height, L["On-screen overlay"])
    card:SetPoint("TOPLEFT", x, -y)
    sampleCard = card
    sample = { cells = {} }
    sample.holder = CreateFrame("Frame", nil, card)
    sample.holder:SetSize(width - 44, 44)
    sample.holder:SetPoint("TOPLEFT", 22, -(42 + (height - 42 - 44) / 2))
    for index = 1, 6 do
        local cell = CreateFrame("Frame", nil, sample.holder)
        cell:SetSize(36, 36)
        cell.ring = cell:CreateTexture(nil, "BACKGROUND")
        cell.glowBox = CreateFrame("Frame", nil, cell)
        cell.glowBox:SetPoint("CENTER")
        cell.bg = cell:CreateTexture(nil, "BORDER")
        cell.bg:SetPoint("TOPLEFT", -1, 1)
        cell.bg:SetPoint("BOTTOMRIGHT", 1, -1)
        UI.Color(cell.bg, UI.C_WINDOW)
        cell.tex = cell:CreateTexture(nil, "ARTWORK")
        cell.tex:SetAllPoints()
        cell.tex:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        cell.wash = cell:CreateTexture(nil, "OVERLAY")
        cell.wash:SetAllPoints()
        cell.label = cell:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        cell.label:SetPoint("TOPLEFT", 1, -1)
        cell.labelFont = cell.label:GetFont()
        sample.cells[index] = cell
    end
    sample.holder:SetScript("OnUpdate", AnimateSample)
    UI.settingRows[#UI.settingRows + 1] = RedrawSample
end

-- The setters of the sliders and the swatches: they do not redraw the
-- window, so the sample is redrawn here.
local function Option(name, value)
    ns.SetHUDOption(name, value)
    RedrawSample()
end

local function CreateVisualsPage(page)
    local half = (UI.WIDTH - 40 - 12) / 2
    local tall = (page:GetHeight() or 572)
    CreateSample(page, half + 12, 284, half, 116)
    UI.HelpCard(page, "Visuals", 412, tall - 412)
    local _, overlay = UI.SettingsCard(page, 0, 0, half, "Overlay", {
        { "On-screen overlay", "The icons that show what each key casts while you play. This character only.",
            function() return TiboRoleBindCharDB.hud.shown and L["Shown"] or L["Hidden"], TiboRoleBindCharDB.hud.shown end,
            function() ns.ToggleHUD() end },
        { "Overlay position", "Puts the overlay back under the middle of the screen. You move it by dragging its \"TiboRoleBind\" label.",
            function() return L["Reset position"], false end,
            function() ns.ResetHUDPosition() end, action = true },
        { "Overlay size", "How big the overlay is drawn on screen.",
            slider = { 60, 160, 5, "%d %%",
                function() return math.floor((ns.opt.hudScale or 1) * 100 + 0.5) end,
                function(value) Option("hudScale", value / 100) end } },
        { "Overlay opacity", "How see-through the overlay is. Lower values keep it out of the way.",
            slider = { 20, 100, 5, "%d %%",
                function() return math.floor((ns.opt.hudAlpha or 1) * 100 + 0.5) end,
                function(value) Option("hudAlpha", value / 100) end } },
        { "Icon spacing", "The gap between the icons, in pixels.",
            slider = { 0, 12, 1, "%d px",
                function() return ns.opt.hudGap or 4 end,
                function(value) Option("hudGap", value) end } },
        { "Only in combat", "Hides the overlay until a fight starts, and again when it ends.",
            function() return ns.opt.hudCombatOnly and L["On"] or L["Off"], ns.opt.hudCombatOnly end,
            function() ns.ToggleHUDCombatOnly() end },
        { "Overlay order", "Which group is drawn on the left. Mouse first suits a left-handed mouse.",
            toggles = {
                { function() return L["Keyboard, mouse"], not ns.opt.hudMouseFirst end,
                    function()
                        if ns.opt.hudMouseFirst then
                            ns.SwapHUD()
                        end
                    end },
                { function() return L["Mouse, keyboard"], ns.opt.hudMouseFirst end,
                    function()
                        if not ns.opt.hudMouseFirst then
                            ns.SwapHUD()
                        end
                    end },
            } },
        { "Movement keys", "Draws your movement keys on the overlay as dim empty cells, so you can see where your hand rests.",
            function() return ns.opt.hudMovement and L["Shown"] or L["Hidden"], ns.opt.hudMovement end,
            function() ns.ToggleHUDMovement() end },
        { "Keys without a spell", "Keys whose role has nothing to cast on this character, drawn as dim empty cells.",
            function() return ns.opt.hudHideEmpty and L["Hidden"] or L["Shown"], not ns.opt.hudHideEmpty end,
            function() ns.SetHUDOption("hudHideEmpty", not ns.opt.hudHideEmpty or nil) end },
        { "Modifier keys", "Which modifiers get a small cell on the overlay. It lights up while held and when the recommended spell needs it.",
            toggles = ModToggles() },
        { "\"TiboRoleBind\" label", "The small text above the overlay. Hidden, you can still drag the overlay from that spot.",
            function() return ns.opt.hudHideTitle and L["Hidden"] or L["Shown"], not ns.opt.hudHideTitle end,
            function() ns.SetHUDOption("hudHideTitle", not ns.opt.hudHideTitle or nil) end },
    })
    local _, icons = UI.SettingsCard(page, half + 12, 0, half, "Icons", {
        { "Key highlight", L["How the overlay marks the key to press, and its three colours. Dashes, glow and burst need %s, which rotation helpers usually bring."]:format(
            select(2, TiboHub.SourceKey("glow.Start")) or "?"),
            choices = {
                function()
                    local items = {}
                    for index, style in ipairs(ns.HINT_STYLES) do
                        items[index] = { style, L["highlight." .. style], style == ns.HintStyle() }
                    end
                    return items
                end,
                function(style) ns.SetHintStyle(style) end,
                function() return L["highlight." .. ns.HintStyle()] end,
            },
            swatches = { ColorOf("Primary", "Rotation colour"), ColorOf("Defensives", "Defensive colour"),
                ColorOf("Interrupts", "Interrupt colour") } },
        { "Highlight offset", "How far outside the icon the highlight runs. Raise it if the glow sits over the icon.",
            slider = { 0, 8, 1, "%d px",
                function() return ns.opt.hudGlowOffset or 3 end,
                function(value) Option("hudGlowOffset", value) end } },
        { "Key names", "The name of the key in the corner of each icon.",
            function() return ns.opt.hudHideLabels and L["Hidden"] or L["Shown"], not ns.opt.hudHideLabels end,
            function() ns.SetHUDOption("hudHideLabels", not ns.opt.hudHideLabels or nil) end },
        { "Key name size", "How big the key names are written.",
            slider = { 8, 16, 1, "%d",
                function() return ns.opt.hudLabelSize or 10 end,
                function(value) Option("hudLabelSize", value) end } },
        { "Press flash", "A gold border for a moment on the key you press.",
            function() return ns.opt.hudNoFlash and L["Off"] or L["On"], not ns.opt.hudNoFlash end,
            function() ns.SetHUDOption("hudNoFlash", not ns.opt.hudNoFlash or nil) end,
            swatches = { ColorOf("flash", "Flash colour") } },
        { "Cooldown numbers", "The seconds left, written over the cooldown sweep by the game.",
            function() return ns.opt.hudHideNumbers and L["Hidden"] or L["Shown"], not ns.opt.hudHideNumbers end,
            function() ns.SetHUDOption("hudHideNumbers", not ns.opt.hudHideNumbers or nil) end },
        { "Out-of-range tint", "Icons turn red when the spell cannot reach your target.",
            function() return ns.opt.hudNoRange and L["Off"] or L["On"], not ns.opt.hudNoRange end,
            function() ns.SetHUDOption("hudNoRange", not ns.opt.hudNoRange or nil) end },
    })
    UI.resizers[#UI.resizers + 1] = function()
        local column = (page:GetWidth() - 12) / 2
        overlay:SetCardWidth(column)
        icons:SetCardWidth(column)
        icons:ClearAllPoints()
        icons:SetPoint("TOPLEFT", column + 12, 0)
        sampleCard:SetWidth(column)
        sampleCard:ClearAllPoints()
        sampleCard:SetPoint("TOPLEFT", column + 12, -284)
    end
end
UI.CreateVisualsPage = CreateVisualsPage
