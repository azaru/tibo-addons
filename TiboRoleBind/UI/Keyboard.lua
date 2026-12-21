-- Keyboard tab: key layout, keyboard switch and calibration (started from
-- the General tab).
-- License: GPL-3.0-or-later.
local _, ns = ...
local L = ns.L
local UI = ns.UI
local GAP, NOT_BINDABLE, SIDE_W, UNIT = UI.GAP, UI.NOT_BINDABLE, UI.SIDE_W, UI.UNIT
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
        print(L["TiboRoleBind: calibration is not available in combat."])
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
    local keyboard = ns.KEYBOARDS[TiboRoleBindDB.keyboard]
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
                button.label:SetPoint("TOPLEFT", 4, -3)
                button.tag:SetPoint("BOTTOMLEFT", 4, 6)
                button.icon:SetSize(30, 30)
                button.icon:SetPoint("BOTTOMRIGHT", -3, 6) -- above the front of the keycap
                button.role:SetPoint("CENTER", 0, -3)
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

-- The keyboards, by name, for the list of the tab.
local function KeyboardItems()
    local items = {}
    for id, keyboard in pairs(ns.KEYBOARDS) do
        items[#items + 1] = { id, L[keyboard.name], id == TiboRoleBindDB.keyboard }
    end
    table.sort(items, function(a, b) return a[1] < b[1] end)
    return items
end

local function PickKeyboard(page, id)
    if id == TiboRoleBindDB.keyboard then
        return
    end
    ns.SetKeyboard(id)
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
    UI.keyboardButton = UI.Dropdown(page, SIDE_W, KeyboardItems, function(id)
        PickKeyboard(page, id)
    end)
    UI.keyboardButton:SetPoint("TOPRIGHT", UI.bindBar, "TOPRIGHT", 0, 0)
    -- Only while calibrating, which is started from the General tab.
    -- At the foot of the key panel, which is empty meanwhile.
    UI.calibrateButton = FlatButton(UI.inspector, SIDE_W - 24, L["Finish calibration"], StopCalibration, "primary")
    UI.calibrateButton:SetPoint("BOTTOMLEFT", 12, 12)
    -- As wide as the inspector under them (Binding.lua).
    UI.resizers[#UI.resizers + 1] = function(windowWidth)
        local side = windowWidth - 40 - UI.AREA_W - 12
        UI.keyboardButton:SetWidth(side)
        UI.calibrateButton:SetWidth(side - 24)
    end
end
UI.CreateKeyboardPage = CreateKeyboardPage
