-- Keyboard tab: key layout, keyboard switch and calibration (started from
-- the General tab).
-- License: GPL-3.0-or-later.
local _, ns = ...
local L = ns.L
local UI = ns.UI
local GAP, NOT_BINDABLE, UNIT = UI.GAP, UI.NOT_BINDABLE, UI.UNIT
local keyPool = UI.keyPool
local Calibration, CreateDiagramButton, FlatButton = UI.Calibration, UI.CreateDiagramButton, UI.FlatButton

-- Calibration ----------------------------------------------------------------

local function StopCalibration()
    UI.calibrating = false
    if UI.capture then
        UI.capture:Hide()
    end
    UI.Refresh()
end
UI.StopCalibration = StopCalibration

local function CalibrateKey(button)
    if NOT_BINDABLE[button.keyDef[2] or ""] then
        return -- Shift, Ctrl, Esc...: named keys that are never bound
    end
    if InCombatLockdown() then
        print(L["RoleBind: calibration is not available in combat."])
        return
    end
    if not UI.capture then
        UI.capture = CreateFrame("Frame", nil, UI.frame)
        UI.capture:EnableKeyboard(true)
        -- Never swallow keys once a fight starts.
        UI.capture:RegisterEvent("PLAYER_REGEN_DISABLED")
        UI.capture:SetScript("OnEvent", StopCalibration)
        UI.capture:SetScript("OnKeyDown", function(self, key)
            if NOT_BINDABLE[key] and key ~= "ESCAPE" then
                return -- a modifier on its own is not a key name
            end
            if key ~= "ESCAPE" then
                Calibration()[self.label] = key
            end
            self:Hide() -- stay in calibration mode for the next key
            UI.Refresh()
        end)
    end
    UI.capture.label = button.keyDef[1]
    UI.capture:Show()
    UI.hintText:SetText(L["Press the physical key labelled  %s  (Esc cancels)."]:format(button.keyDef[1]))
end
UI.CalibrateKey = CalibrateKey

-- Lays out the keys of the selected keyboard; called again when it changes.
local function LayoutKeyboard(parent)
    local keyboard = ns.KEYBOARDS[RoleBindDB.keyboard]
    local count = 0
    UI.keyButtons = {}
    for rowIndex, row in ipairs(keyboard.rows) do
        local x = 0
        for _, keyDef in ipairs(row) do
            local width = (keyDef[3] or 1) * UNIT - GAP
            count = count + 1
            local button = keyPool[count]
            if not button then
                button = CreateDiagramButton(parent, width, UNIT - GAP)
                button.label:SetPoint("TOPLEFT", 3, -3)
                button.tag:SetPoint("TOPRIGHT", -3, -3)
                button.icon:SetSize(26, 26)
                button.icon:SetPoint("BOTTOMRIGHT", -3, 3)
                button.role:SetPoint("BOTTOMRIGHT", -8, 4)
                keyPool[count] = button
            end
            button.keyDef = keyDef
            button:SetSize(width, UNIT - GAP)
            button:ClearAllPoints()
            button:SetPoint("TOPLEFT", parent, "TOPLEFT", x, -(rowIndex - 1) * UNIT)
            button.label:SetText(keyDef[1])
            button:Show()
            UI.keyButtons[count] = button
            x = x + (keyDef[3] or 1) * UNIT
        end
    end
    for index = count + 1, #keyPool do
        keyPool[index]:Hide()
    end
end
UI.LayoutKeyboard = LayoutKeyboard

local function NextKeyboard(page)
    local ids = {}
    for id in pairs(ns.KEYBOARDS) do
        ids[#ids + 1] = id
    end
    table.sort(ids)
    for index, id in ipairs(ids) do
        if id == RoleBindDB.keyboard then
            ns.SetKeyboard(ids[index % #ids + 1])
            break
        end
    end
    if UI.calibrating then
        StopCalibration()
    end
    UI.selected = nil
    LayoutKeyboard(page)
    ns.RequestApply() -- calibrated key names belong to each keyboard
    UI.Refresh()
end

local function CreateKeyboardPage(page)
    LayoutKeyboard(page)
    UI.keyboardButton = FlatButton(page, 220, "", function()
        NextKeyboard(page)
    end)
    UI.keyboardButton:SetPoint("TOPRIGHT", UI.bindBar, "TOPRIGHT", 0, 0)
    -- Only while calibrating, which is started from the General tab.
    UI.calibrateButton = FlatButton(page, 180, L["Finish calibration"], StopCalibration)
    UI.calibrateButton:SetPoint("RIGHT", UI.keyboardButton, "LEFT", -8, 0)
    UI.SetState(UI.calibrateButton, "active")
end
UI.CreateKeyboardPage = CreateKeyboardPage
