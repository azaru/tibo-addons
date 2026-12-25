-- Window shell: tabs, redraw, creation, ns.RefreshUI and ns.ToggleUI. The
-- window is resizable with the kit's grip, its size remembered
-- (TiboKitDB.sizes): never under its base size, where the drawings fit;
-- Layout lays it out at any size.
-- License: GPL-3.0-or-later.
local _, ns = ...
local L = ns.L
local Kit = TiboKit
local UI = ns.UI
local AREA_W, C_GOLD, C_MUTED, HEADER = UI.AREA_W, UI.C_GOLD, UI.C_MUTED, UI.HEADER
local HEIGHT, UNIT, WIDTH = UI.HEIGHT, UI.UNIT, UI.WIDTH
local FOOTER = UI.FOOTER
local chips, detail, layerButtons, pages = UI.chips, UI.detail, UI.layerButtons, UI.pages
local settingRows, tabButtons = UI.settingRows, UI.tabButtons
local CreateBindBar, CreateGeneralPage = UI.CreateBindBar, UI.CreateGeneralPage
local CreateInspector, CreateKeyboardPage = UI.CreateInspector, UI.CreateKeyboardPage
local CreateMousePage, CreateRolesPage = UI.CreateMousePage, UI.CreateRolesPage
local CreateSharePage, FindEntry = UI.CreateSharePage, UI.FindEntry
local SetState, SlotOf = UI.SetState, UI.SlotOf
local StopCalibration, Text, UpdateDiagramButton = UI.StopCalibration, UI.Text, UI.UpdateDiagramButton
local UpdateInspector, UpdateMouse, UpdateRolesPage = UI.UpdateInspector, UI.UpdateMouse, UI.UpdateRolesPage

local TABS = { "Keyboard", "Mouse", "Roles", "Visuals", "Share", "General" }
local ICON = "Interface\\Icons\\INV_Misc_Key_03" -- the minimap button's
-- What each tab is for: the status bar's line there, as locale keys.
local SELECT_KEY = "Select a key and choose its role below, or drag a spell or an item onto a key."
local TAB_LINES = {
    Keyboard = SELECT_KEY,
    Mouse = SELECT_KEY,
    Roles = "Choose what each role casts on this character: a spell, an item or your own macro.",
    Visuals = "How the on-screen overlay looks and what it shows.",
    Share = "Send your key layout to another player, or load theirs.",
    General = "Settings for this character and for the whole account.",
}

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

UI.SelectTab = SelectTab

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
    UI.hintText:SetWidth(UI.frame:GetWidth() - 64 - (InCombatLockdown() and 340 or 0)) -- room for the notice
    for _, redraw in ipairs(settingRows) do
        redraw()
    end
    UI.keyboardButton.text:SetText(L["Keyboard: %s"]:format(L[ns.KEYBOARDS[TiboRoleBindDB.keyboard].name]))
    SetShown(UI.calibrateButton, UI.calibrating)
    -- The status bar: a one-off message, or what the tab is for.
    if UI.calibrating then
        UI.statusText = L["Calibrating: click a dark key on the drawing, then press that key on your keyboard. Press Finish calibration when you are done."]
    else
        UI.statusText = UI.hint or L[TAB_LINES[UI.tab]]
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

UI.PaintTab = Kit.PaintTab

-- The key icon of the minimap button, on the header of every window of
-- TiboRoleBind (the welcome panel's, the check box's).
UI.ICON = ICON

-- Lays the window out at `width` by `height`, in its own units: the pages
-- but Keyboard's and Mouse's (their drawing a fixed size) fill it, then
-- each part that follows the size (UI.resizers) is told.
local function Layout(width, height)
    for name, page in pairs(pages) do
        if name ~= "Keyboard" and name ~= "Mouse" then
            page:SetSize(width - 40, height - HEADER - FOOTER - 28)
        end
    end
    UI.hintText:SetWidth(width - 64 - (InCombatLockdown() and 340 or 0))
    for _, resize in ipairs(UI.resizers) do
        resize(width, height)
    end
end

local function CreateUI()
    -- Movable, closed by Esc, fades in; the spellbook and bags can sit on
    -- top, to drag spells and items into the Roles tab. The shell draws the
    -- header (icon, title, close) and the status bar; the tabs go in the
    -- header below.
    -- Resizable from its base size up: the keyboard and mouse drawings and
    -- the settings cards do not shrink.
    local frame = Kit.Shell("TiboRoleBindFrame", {
        width = WIDTH, height = HEIGHT, title = "TiboRoleBind", icon = ICON, status = true,
        resize = { minWidth = WIDTH, minHeight = HEIGHT, maxWidth = 4000, maxHeight = 4000,
            onResize = function(_, width, height) Layout(width, height) end },
    })
    UI.frame = frame
    Kit.Tour(frame, UI.TourSteps)
    frame:SetScript("OnHide", function()
        UI.CloseMenu()
        if UI.calibrating then
            StopCalibration()
        end
    end)
    local title = frame.title

    -- This character's keys on or off, at hand on every tab (the same
    -- setting as "Keybinds" in the General tab).
    local power = UI.Switch(frame, function()
        TiboRoleBindCharDB.enabled = not TiboRoleBindCharDB.enabled
        ns.RequestApply()
        Refresh()
    end)
    power:SetPoint("RIGHT", frame.close, "LEFT", -16, 0)
    UI.power = power
    power.tipTitle = L["Keybinds"]
    power.tipText = L["TiboRoleBind's keys work on this character. Off gives every key back to your own bindings."]
    power.tipAnchor = "ANCHOR_BOTTOMLEFT"
    power.onTip = UI.ShowHelp
    local powerState = Text(frame, "GameFontHighlightSmall", C_MUTED)
    powerState:SetPoint("RIGHT", power, "LEFT", -8, 0)
    local powerLabel = Text(frame, "GameFontHighlightSmall", C_MUTED)
    powerLabel:SetPoint("RIGHT", powerState, "LEFT", -6, 0)
    powerLabel:SetText(L["Keybinds"] .. ":")
    Kit.TitleBefore(title, powerLabel)
    settingRows[#settingRows + 1] = function()
        local on = TiboRoleBindCharDB.enabled
        power:SetOn(on)
        powerState:SetText(on and L["On"] or L["Off"])
        local color = on and C_GOLD or C_MUTED
        powerState:SetTextColor(color[1], color[2], color[3])
    end

    for index, name in ipairs(TABS) do
        local button = Kit.Tab(frame, L[name], 0, HEADER, function() SelectTab(name) end)
        button.tabId = name
        tabButtons[index] = button

        -- The Keyboard and Mouse pages sit below the layer bar.
        local binding = name == "Keyboard" or name == "Mouse"
        local page = CreateFrame("Frame", nil, frame)
        page:SetSize(binding and AREA_W or (WIDTH - 40), binding and (6 * UNIT) or (HEIGHT - HEADER - FOOTER - 28))
        page:SetPoint("TOPLEFT", 20, -(HEADER + (binding and 48 or 14)))
        pages[name] = page
    end
    Kit.PlaceTabs(frame, tabButtons)

    -- Status bar: what to do next, or the help of the control under the
    -- mouse (UI.SetStatus); on its right, the combat notice.
    UI.statusDot, UI.hintText, UI.combatNotice = frame.statusDot, frame.statusLine, frame.statusNotice

    CreateBindBar(frame)
    CreateInspector(frame)
    CreateKeyboardPage(pages.Keyboard)
    CreateMousePage(pages.Mouse)
    CreateRolesPage(pages.Roles)
    CreateSharePage(pages.Share)
    CreateGeneralPage(pages.General)
    UI.CreateVisualsPage(pages.Visuals)
    Layout(frame:GetWidth(), frame:GetHeight()) -- a saved size is already the window's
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
