-- Window shell: tabs, redraw, creation, ns.RefreshUI and ns.ToggleUI.
-- License: GPL-3.0-or-later.
local _, ns = ...
local L = ns.L
local UI = ns.UI
local AREA_W, C_EDGE, C_EDGE_STRONG, C_EMPTY = UI.AREA_W, UI.C_EDGE, UI.C_EDGE_STRONG, UI.C_EMPTY
local C_GOLD, C_HEADER, C_MUTED, C_WINDOW, HEADER = UI.C_GOLD, UI.C_HEADER, UI.C_MUTED, UI.C_WINDOW, UI.HEADER
local HEIGHT, UNIT, WIDTH = UI.HEIGHT, UI.UNIT, UI.WIDTH
local chips, detail, layerButtons, pages = UI.chips, UI.detail, UI.layerButtons, UI.pages
local settingRows, tabButtons = UI.settingRows, UI.tabButtons
local Color, CreateBindBar, CreateGeneralPage = UI.Color, UI.CreateBindBar, UI.CreateGeneralPage
local CreateInspector, CreateKeyboardPage = UI.CreateInspector, UI.CreateKeyboardPage
local CreateMousePage, CreateRolesPage = UI.CreateMousePage, UI.CreateRolesPage
local CreateSharePage, FindEntry, FlatButton = UI.CreateSharePage, UI.FindEntry, UI.FlatButton
local SetLabel, SetState, Skin, SlotOf = UI.SetLabel, UI.SetState, UI.Skin, UI.SlotOf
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
        local on = button.tabId == UI.tab
        local color = on and C_GOLD or C_MUTED
        button.text:SetTextColor(color[1], color[2], color[3])
        SetShown(button.underline, on)
    end
    SetShown(UI.bindBar, binding)
    SetShown(UI.palette, binding)
    SetShown(UI.inspector, binding)
    SetShown(UI.hintText, binding)

    UpdateMouse(pages.Mouse)
    for _, button in ipairs(UI.keyButtons) do
        UpdateDiagramButton(button)
    end
    UpdateInspector()
    UpdateRolesPage(pages.Roles)

    for _, button in ipairs(layerButtons) do
        SetState(button, button.prefix == UI.layer and "active" or "normal")
    end
    -- The chip of the selected key's role is highlighted.
    local _, entry = FindEntry(UI.selected and SlotOf(UI.selected))
    for _, chip in ipairs(chips) do
        SetState(chip, entry and chip.roleId == entry.role and "active" or "normal")
    end
    UI.UpdateBindBar()
    UI.combatNotice:SetText(InCombatLockdown() and L["In combat: key changes apply when combat ends."] or "")
    for _, row in ipairs(settingRows) do
        if row.swatch then
            row.swatch:Update()
        elseif row.slider then
            row.slider:SetShownValue(row.get())
        else
            local text, on = row.read()
            row.button.text:SetText(text)
            SetState(row.button, on and "active" or "normal")
        end
    end
    SetLabel(UI.keyboardButton, L["Keyboard: %s"]:format(L[ns.KEYBOARDS[RoleBindDB.keyboard].name]), 220)
    SetShown(UI.calibrateButton, UI.calibrating)
    if UI.calibrating then
        UI.hintText:SetText(L["Calibrating: click a dark key on the drawing, then press that key on your keyboard. Press Finish calibration when you are done."])
    else
        UI.hintText:SetText(UI.hint or L["Select a key, then choose its role below. With none selected, a role shows where it is."])
    end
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
    frame:SetScript("OnHide", function()
        if UI.calibrating then
            StopCalibration()
        end
    end)
    tinsert(UISpecialFrames, "RoleBindFrame") -- Esc closes it
    Skin(frame, C_WINDOW, C_EDGE_STRONG)

    -- Header bar: title, tabs, overlay switch, close.
    local header = frame:CreateTexture(nil, "BORDER")
    Color(header, C_HEADER)
    header:SetPoint("TOPLEFT", 1, -1)
    header:SetPoint("TOPRIGHT", -1, -1)
    header:SetHeight(HEADER - 1)
    local rule = frame:CreateTexture(nil, "ARTWORK")
    Color(rule, C_EDGE)
    rule:SetPoint("TOPLEFT", 1, -HEADER)
    rule:SetPoint("TOPRIGHT", -1, -HEADER)
    rule:SetHeight(1)

    local title = Text(frame, "GameFontNormalLarge", C_GOLD)
    title:SetPoint("TOPLEFT", 20, -12)
    title:SetText("RoleBind")

    UI.combatNotice = Text(frame, "GameFontHighlightSmall", C_EMPTY)
    UI.combatNotice:SetPoint("TOPRIGHT", -44, -14)

    -- Own button instead of Blizzard's close template: it only hides the
    -- window, with no panel management in between.
    local close = FlatButton(frame, 24, "X", function() frame:Hide() end)
    close:SetPoint("TOPRIGHT", -8, -9)

    local x = 130
    for index, name in ipairs(TABS) do
        local button = CreateFrame("Button", nil, frame)
        button.text = Text(button, "GameFontNormal", C_MUTED)
        button.text:SetPoint("CENTER")
        button.text:SetText(L[name])
        local width = (button.text:GetStringWidth() or 60) + 20
        button:SetSize(width, HEADER - 2)
        button:SetPoint("TOPLEFT", x, -1)
        button.underline = button:CreateTexture(nil, "ARTWORK")
        Color(button.underline, C_GOLD)
        button.underline:SetPoint("BOTTOMLEFT", 6, 0)
        button.underline:SetPoint("BOTTOMRIGHT", -6, 0)
        button.underline:SetHeight(2)
        button:SetScript("OnClick", function() SelectTab(name) end)
        button.tabId = name
        tabButtons[index] = button
        x = x + width + 6

        -- The Keyboard and Mouse pages sit below the layer bar.
        local binding = name == "Keyboard" or name == "Mouse"
        local page = CreateFrame("Frame", nil, frame)
        page:SetSize(binding and AREA_W or (WIDTH - 40), binding and (6 * UNIT + 64) or (HEIGHT - HEADER - 30))
        page:SetPoint("TOPLEFT", 20, -(HEADER + (binding and 44 or 14)))
        pages[name] = page
    end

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
