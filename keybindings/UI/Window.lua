-- Window shell: tabs, redraw, creation, ns.RefreshUI and ns.ToggleUI.
-- License: GPL-3.0-or-later.
local _, ns = ...
local L = ns.L
local UI = ns.UI
local AREA_W, C_EDGE, C_EDGE_STRONG, C_EMPTY = UI.AREA_W, UI.C_EDGE, UI.C_EDGE_STRONG, UI.C_EMPTY
local C_GOLD, C_HEADER, C_MUTED, C_WINDOW, HEADER = UI.C_GOLD, UI.C_HEADER, UI.C_MUTED, UI.C_WINDOW, UI.HEADER
local HEIGHT, UNIT, WIDTH = UI.HEIGHT, UI.UNIT, UI.WIDTH
local C_TEXT, FOOTER = UI.C_TEXT, UI.FOOTER
local chips, detail, layerButtons, pages = UI.chips, UI.detail, UI.layerButtons, UI.pages
local settingRows, tabButtons = UI.settingRows, UI.tabButtons
local Color, CreateBindBar, CreateGeneralPage = UI.Color, UI.CreateBindBar, UI.CreateGeneralPage
local CreateInspector, CreateKeyboardPage = UI.CreateInspector, UI.CreateKeyboardPage
local CreateMousePage, CreateRolesPage = UI.CreateMousePage, UI.CreateRolesPage
local CreateSharePage, FindEntry, FlatButton = UI.CreateSharePage, UI.FindEntry, UI.FlatButton
local SetState, Skin, SlotOf = UI.SetState, UI.Skin, UI.SlotOf
local StopCalibration, Text, UpdateDiagramButton = UI.StopCalibration, UI.Text, UI.UpdateDiagramButton
local UpdateInspector, UpdateMouse, UpdateRolesPage = UI.UpdateInspector, UI.UpdateMouse, UI.UpdateRolesPage

local TABS = { "Keyboard", "Mouse", "Roles", "Visuals", "Share", "General" }

local Refresh

-- Window ---------------------------------------------------------------------

local function SetShown(region, shown)
    if shown then
        region:Show()
    else
        region:Hide()
    end
end

local function SelectTab(name)
    UI.tab = name
    UI.selected = nil
    UI.templateArmed = false
    if UI.calibrating then
        UI.calibrating = false
        if UI.capture then
            UI.capture:Hide()
        end
    end
    UI.shareBox:ClearFocus()
    detail.macro:ClearFocus()
    UI.CloseMenu()
    Refresh()
end

-- Calibration starts from the General tab and happens on the keyboard.
function UI.StartCalibration()
    SelectTab("Keyboard")
    UI.calibrating = true
    Refresh()
end

local function RefreshNow()
    local binding = UI.tab == "Keyboard" or UI.tab == "Mouse"
    for name, page in pairs(pages) do
        SetShown(page, name == UI.tab)
    end
    for _, button in ipairs(tabButtons) do
        button.on = button.tabId == UI.tab
        UI.PaintTab(button, false)
    end
    SetShown(UI.bindBar, binding)
    SetShown(UI.palette, binding)
    SetShown(UI.inspector, binding)

    wipe(UI.layerRoles) -- filled again by the diagram buttons
    UpdateMouse(pages.Mouse)
    for _, button in ipairs(UI.keyButtons) do
        UpdateDiagramButton(button)
    end
    UpdateInspector()
    UpdateRolesPage(pages.Roles)

    for _, button in ipairs(layerButtons) do
        SetState(button, button.prefix == UI.layer and "active" or "normal")
    end
    -- The chip of the selected key's role is lit; the roles with no key on
    -- this layer are written in grey.
    local _, entry = FindEntry(UI.selected and SlotOf(UI.selected))
    for _, chip in ipairs(chips) do
        chip.dim = not UI.layerRoles[chip.roleId]
        SetState(chip, entry and chip.roleId == entry.role and "active" or "normal")
    end
    UI.UpdateBindBar()
    UI.combatNotice:SetText(InCombatLockdown() and L["In combat: key changes apply when combat ends."] or "")
    UI.hintText:SetWidth(WIDTH - 64 - (InCombatLockdown() and 340 or 0)) -- room for the notice
    for _, redraw in ipairs(settingRows) do
        redraw()
    end
    UI.keyboardButton.text:SetText(L["Keyboard: %s"]:format(L[ns.KEYBOARDS[RoleBindDB.keyboard].name]))
    SetShown(UI.calibrateButton, UI.calibrating)
    -- The status bar: a one-off message, or what the tab is for (the
    -- settings tabs have a help panel instead).
    if UI.calibrating then
        UI.statusText = L["Calibrating: click a dark key on the drawing, then press that key on your keyboard. Press Finish calibration when you are done."]
    elseif binding then
        UI.statusText = UI.hint or L["Select a key and choose its role below, or drag a spell or an item onto a key."]
    else
        UI.statusText = UI.hint or ""
    end
    SetShown(UI.statusDot, UI.statusText ~= "")
    UI.SetStatus(nil)
    UI.hint = nil
end

-- A failure while redrawing is reported in chat instead of leaving the
-- window silently out of date.
Refresh = function()
    if not UI.frame then
        return
    end
    local ok, message = pcall(RefreshNow)
    if not ok then
        ns.ReportError("window", message)
    end
end

UI.Refresh = Refresh

-- A tab of the header: gold with a line under it when it is the one shown,
-- white under the mouse, grey otherwise.
function UI.PaintTab(button, hover)
    local color = button.on and C_GOLD or hover and C_TEXT or C_MUTED
    button.text:SetTextColor(color[1], color[2], color[3])
    SetShown(button.underline, button.on)
end

-- The header of a window: a bar a little lighter at the top, the key icon
-- and a gold title. Shared with the welcome panel and the check box.
function UI.Header(frame, text)
    UI.Shadow(frame, 6)
    local header = frame:CreateTexture(nil, "BORDER")
    Color(header, C_HEADER)
    header:SetPoint("TOPLEFT", 1, -1)
    header:SetPoint("TOPRIGHT", -1, -1)
    header:SetHeight(HEADER - 1)
    UI.Fade(frame, "ARTWORK", 1, 24, UI.C_WHITE, 0.05, 0, 1)
    local accent = frame:CreateTexture(nil, "OVERLAY")
    Color(accent, C_GOLD, 0.9)
    accent:SetPoint("TOPLEFT", 1, -1)
    accent:SetPoint("TOPRIGHT", -1, -1)
    accent:SetHeight(1)
    local rule = frame:CreateTexture(nil, "ARTWORK")
    Color(rule, C_EDGE)
    rule:SetPoint("TOPLEFT", 1, -HEADER)
    rule:SetPoint("TOPRIGHT", -1, -HEADER)
    rule:SetHeight(1)

    -- The same key icon as the minimap button, in a thin gold frame.
    local rim = frame:CreateTexture(nil, "ARTWORK")
    Color(rim, C_GOLD, 0.55)
    rim:SetSize(28, 28)
    rim:SetPoint("TOPLEFT", 18, -12)
    local icon = frame:CreateTexture(nil, "OVERLAY")
    icon:SetTexture("Interface\\Icons\\INV_Misc_Key_03")
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    icon:SetPoint("TOPLEFT", rim, "TOPLEFT", 1, -1)
    icon:SetPoint("BOTTOMRIGHT", rim, "BOTTOMRIGHT", -1, 1)

    local title = Text(frame, "GameFontNormalLarge", C_GOLD, 17)
    title:SetPoint("LEFT", rim, "RIGHT", 10, 0)
    title:SetText(text)
    return title
end

local function CreateUI()
    local frame = CreateFrame("Frame", "RoleBindFrame", UIParent)
    UI.frame = frame
    frame:SetSize(WIDTH, HEIGHT)
    frame:SetPoint("CENTER")
    -- Not DIALOG: the spellbook and bags must be able to sit on top, to drag
    -- spells and items into the Roles tab.
    -- SetToplevel is in Blizzard's frame API documentation for 1.60.1.
    frame:SetFrameStrata("MEDIUM")
    frame:SetToplevel(true)
    frame:EnableMouse(true)
    frame:SetMovable(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", frame.StartMoving)
    frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
    -- The window fades in when it opens.
    local function FadeIn(self, delta)
        local alpha = math.min(1, (self.fade or 0) + delta / 0.12)
        self.fade = alpha
        self:SetAlpha(alpha)
        if alpha >= 1 then
            self:SetScript("OnUpdate", nil)
        end
    end
    frame:SetScript("OnShow", function(self)
        self.fade = 0
        self:SetAlpha(0)
        self:SetScript("OnUpdate", FadeIn)
    end)
    frame:SetScript("OnHide", function()
        UI.CloseMenu()
        if UI.calibrating then
            StopCalibration()
        end
    end)
    tinsert(UISpecialFrames, "RoleBindFrame") -- Esc closes it
    Skin(frame, C_WINDOW, C_EDGE_STRONG)

    -- Header bar: icon, title, tabs, close.
    local title = UI.Header(frame, "RoleBind")

    -- Own button instead of Blizzard's close template: it only hides the
    -- window, with no panel management in between.
    local close = FlatButton(frame, 26, "X", function() frame:Hide() end, "danger")
    close:SetPoint("TOPRIGHT", -14, -14)

    -- This character's keys on or off, at hand on every tab (the same
    -- setting as "Keybinds" in the General tab).
    local power = UI.Switch(frame, function()
        RoleBindCharDB.enabled = not RoleBindCharDB.enabled
        ns.RequestApply()
        Refresh()
    end)
    power:SetPoint("RIGHT", close, "LEFT", -16, 0)
    power.tipTitle = L["Keybinds"]
    power.tipText = L["RoleBind's keys work on this character. Off gives every key back to your own bindings."]
    power.tipAnchor = "ANCHOR_BOTTOMLEFT"
    local powerState = Text(frame, "GameFontHighlightSmall", C_MUTED)
    powerState:SetPoint("RIGHT", power, "LEFT", -8, 0)
    local powerLabel = Text(frame, "GameFontHighlightSmall", C_MUTED)
    powerLabel:SetPoint("RIGHT", powerState, "LEFT", -6, 0)
    powerLabel:SetText(L["Keybinds"] .. ":")
    settingRows[#settingRows + 1] = function()
        local on = RoleBindCharDB.enabled
        power:SetOn(on)
        powerState:SetText(on and L["On"] or L["Off"])
        local color = on and C_GOLD or UI.C_EMPTY
        powerState:SetTextColor(color[1], color[2], color[3])
    end

    local x = 46 + 10 + (title:GetStringWidth() or 80) + 28
    for index, name in ipairs(TABS) do
        local button = CreateFrame("Button", nil, frame)
        button.text = Text(button, "GameFontNormal", C_MUTED)
        button.text:SetPoint("CENTER", 0, -1)
        button.text:SetText(L[name])
        local width = (button.text:GetStringWidth() or 60) + 26
        button:SetSize(width, HEADER - 2)
        button:SetPoint("TOPLEFT", x, -2)
        button.underline = button:CreateTexture(nil, "OVERLAY")
        Color(button.underline, C_GOLD)
        button.underline:SetPoint("BOTTOMLEFT", 4, -1)
        button.underline:SetPoint("BOTTOMRIGHT", -4, -1)
        button.underline:SetHeight(2)
        button:SetScript("OnClick", function() SelectTab(name) end)
        button:SetScript("OnEnter", function(self) UI.PaintTab(self, true) end)
        button:SetScript("OnLeave", function(self) UI.PaintTab(self, false) end)
        button.tabId = name
        tabButtons[index] = button
        x = x + width + 2

        -- The Keyboard and Mouse pages sit below the layer bar.
        local binding = name == "Keyboard" or name == "Mouse"
        local page = CreateFrame("Frame", nil, frame)
        page:SetSize(binding and AREA_W or (WIDTH - 40), binding and (6 * UNIT) or (HEIGHT - HEADER - FOOTER - 28))
        page:SetPoint("TOPLEFT", 20, -(HEADER + (binding and 48 or 14)))
        pages[name] = page
    end

    -- Status bar: what to do next, or the help of the control under the
    -- mouse (UI.SetStatus); on its right, the combat notice.
    local footer = frame:CreateTexture(nil, "BORDER")
    Color(footer, C_HEADER)
    footer:SetPoint("BOTTOMLEFT", 1, 1)
    footer:SetPoint("BOTTOMRIGHT", -1, 1)
    footer:SetHeight(FOOTER - 1)
    local footRule = frame:CreateTexture(nil, "ARTWORK")
    Color(footRule, C_EDGE)
    footRule:SetPoint("BOTTOMLEFT", 1, FOOTER)
    footRule:SetPoint("BOTTOMRIGHT", -1, FOOTER)
    footRule:SetHeight(1)
    local dot = frame:CreateTexture(nil, "ARTWORK")
    UI.statusDot = dot
    Color(dot, C_GOLD)
    dot:SetSize(4, 4)
    dot:SetPoint("BOTTOMLEFT", 20, 12)
    UI.combatNotice = Text(frame, "GameFontHighlightSmall", C_EMPTY)
    UI.combatNotice:SetPoint("BOTTOMRIGHT", -20, 9)
    UI.hintText = Text(frame, "GameFontHighlightSmall", C_MUTED)
    UI.hintText:SetPoint("BOTTOMLEFT", 32, 9)
    UI.hintText:SetWidth(WIDTH - 64)
    UI.hintText:SetJustifyH("LEFT")
    UI.hintText:SetWordWrap(false)

    CreateBindBar(frame)
    CreateInspector(frame)
    CreateKeyboardPage(pages.Keyboard)
    CreateMousePage(pages.Mouse)
    CreateRolesPage(pages.Roles)
    CreateSharePage(pages.Share)
    CreateGeneralPage(pages.General)
    UI.CreateVisualsPage(pages.Visuals)
end

-- For settings changed from outside the window (minimap button, slash).
function ns.RefreshUI()
    if UI.frame and UI.frame:IsShown() then
        Refresh()
    end
end

function ns.ToggleUI()
    if not UI.frame then
        CreateUI()
    elseif UI.frame:IsShown() then
        UI.frame:Hide()
        return
    end
    UI.frame:Show()
    Refresh()
end
