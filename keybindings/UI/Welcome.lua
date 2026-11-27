-- First-run welcome panel: what RoleBind changed, keyboard and mouse choice,
-- and a way to keep the mouse wheel for camera zoom.
-- License: GPL-3.0-or-later.
local _, ns = ...
local L = ns.L
local UI = ns.UI
local C_EDGE, C_EDGE_STRONG, C_GOLD, C_HEADER = UI.C_EDGE, UI.C_EDGE_STRONG, UI.C_GOLD, UI.C_HEADER
local C_MUTED, C_WINDOW, HEADER = UI.C_MUTED, UI.C_WINDOW, UI.HEADER
local Color, FlatButton, SetLabel, SetState, Skin, Text = UI.Color, UI.FlatButton, UI.SetLabel, UI.SetState, UI.Skin, UI.Text

local WIDTH = 540
local BASE_HEIGHT = 225  -- without the mouse wheel block
local WHEEL_HEIGHT = 135 -- the mouse wheel block
local PAD = 20

local frame
local Update -- defined below; the buttons call it

-- The id after `current` in the sorted keys of `map`.
local function NextId(map, current)
    local ids = {}
    for id in pairs(map) do
        ids[#ids + 1] = id
    end
    table.sort(ids)
    for index, id in ipairs(ids) do
        if id == current then
            return ids[index % #ids + 1]
        end
    end
    return ids[1]
end

-- Same switch as the Keyboard tab; the tab's key layout is redrawn when it
-- already exists.
local function NextKeyboard()
    ns.SetKeyboard(NextId(ns.KEYBOARDS, RoleBindDB.keyboard))
    if UI.frame then
        if UI.calibrating then
            UI.StopCalibration()
        end
        UI.selected = nil
        if UI.LayoutKeyboard then
            UI.LayoutKeyboard(UI.pages.Keyboard)
        end
    end
    ns.RequestApply() -- calibrated key names belong to each keyboard
    ns.RefreshUI()
    Update()
end

-- Same switch as the Mouse tab.
local function NextMouse()
    RoleBindDB.mouse = NextId(ns.MICE, RoleBindDB.mouse)
    UI.selected = nil
    ns.RequestApply()
    ns.RefreshUI()
    Update()
end

local function IsWheel(entry)
    return entry.mouse == "WHEEL_UP" or entry.mouse == "WHEEL_DOWN"
        or (entry.key or ""):find("MOUSEWHEEL") ~= nil
end

-- The role on the plain wheel up / down, or nil.
local function WheelRole(id)
    for _, entry in ipairs(ns.Template()) do
        if entry.mouse == id and not entry.mod then
            return entry.role
        end
    end
end

local function HasWheelEntries()
    for _, entry in ipairs(ns.Template()) do
        if IsWheel(entry) then
            return true
        end
    end
    return false
end

local function KeepWheelForZoom()
    -- The account template, not this character's merged view of it.
    local kept = {}
    for _, entry in ipairs(RoleBindDB.template) do
        if not IsWheel(entry) then
            kept[#kept + 1] = entry
        end
    end
    ns.SetAccountTemplate(kept) -- keeps a backup: can be undone in Share
    ns.RequestApply() -- deferred while in combat
    ns.RefreshUI()
    -- This character's own key changes are not touched.
    frame.wheelText:SetText(HasWheelEntries()
        and L["This character still has wheel keys of its own: change them in the Mouse tab."]
        or L["The wheel zooms again."])
    frame.wheelButton.text:SetText(L["Done"])
    SetState(frame.wheelButton, "disabled")
end

function Update()
    SetLabel(frame.keyboardButton, L["Keyboard: %s"]:format(L[ns.KEYBOARDS[RoleBindDB.keyboard].name]), 220)
    SetLabel(frame.mouseButton, L["Mouse: %s"]:format(L[ns.MICE[RoleBindDB.mouse].name]), 200)
    local up, down = WheelRole("WHEEL_UP"), WheelRole("WHEEL_DOWN")
    if HasWheelEntries() then
        frame.wheel:Show()
        frame:SetHeight(BASE_HEIGHT + WHEEL_HEIGHT)
        if up and down then
            frame.wheelText:SetText(L["Wheel up now casts %s and wheel down casts %s. To zoom, hold Shift and turn the wheel."]
                :format(UI.RoleName(up), UI.RoleName(down)))
        else
            frame.wheelText:SetText(L["The mouse wheel now casts roles. To zoom, hold Shift and turn the wheel."])
        end
        frame.wheelButton.text:SetText(L["Keep the wheel for zoom"])
        SetState(frame.wheelButton, "normal")
    else
        frame.wheel:Hide()
        frame:SetHeight(BASE_HEIGHT)
    end
end

local function Create()
    frame = CreateFrame("Frame", "RoleBindWelcomeFrame", UIParent)
    frame:SetSize(WIDTH, BASE_HEIGHT + WHEEL_HEIGHT)
    frame:SetPoint("CENTER")
    frame:SetFrameStrata("DIALOG")
    frame:EnableMouse(true)
    tinsert(UISpecialFrames, "RoleBindWelcomeFrame") -- Esc closes it
    Skin(frame, C_WINDOW, C_EDGE_STRONG)
    -- Any way of closing it counts as seen.
    frame:SetScript("OnHide", function()
        RoleBindDB.welcomed = true
    end)

    -- Header bar, as in the main window.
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
    title:SetPoint("TOPLEFT", PAD, -12)
    title:SetText(L["Welcome to RoleBind"])

    local intro = Text(frame)
    intro:SetPoint("TOPLEFT", PAD, -(HEADER + 16))
    intro:SetWidth(WIDTH - 2 * PAD)
    intro:SetJustifyH("LEFT")
    intro:SetText(L["RoleBind now handles a set of your keys by role: interrupt, stun, builder and so on. Your own keybinds are not modified and come back if you turn RoleBind off."])

    local pick = Text(frame, "GameFontHighlightSmall", C_MUTED)
    pick:SetPoint("TOPLEFT", intro, "BOTTOMLEFT", 0, -14)
    pick:SetWidth(WIDTH - 2 * PAD)
    pick:SetJustifyH("LEFT")
    pick:SetText(L["Pick the keyboard and mouse you have, so the keys match your hardware:"])

    frame.keyboardButton = FlatButton(frame, 220, "", NextKeyboard)
    frame.keyboardButton:SetPoint("TOPLEFT", pick, "BOTTOMLEFT", 0, -8)
    frame.mouseButton = FlatButton(frame, 200, "", NextMouse)
    frame.mouseButton:SetPoint("LEFT", frame.keyboardButton, "RIGHT", 8, 0)

    -- Mouse wheel block; hidden when the template has no wheel entry.
    local wheel = CreateFrame("Frame", nil, frame)
    frame.wheel = wheel
    wheel:SetSize(WIDTH - 2 * PAD, WHEEL_HEIGHT - 20)
    wheel:SetPoint("TOPLEFT", frame.keyboardButton, "BOTTOMLEFT", 0, -16)
    local heading = Text(wheel, "GameFontNormal", C_GOLD)
    heading:SetPoint("TOPLEFT", 0, 0)
    heading:SetText(L["Mouse wheel"])
    frame.wheelText = Text(wheel)
    frame.wheelText:SetPoint("TOPLEFT", heading, "BOTTOMLEFT", 0, -6)
    frame.wheelText:SetWidth(WIDTH - 2 * PAD)
    frame.wheelText:SetJustifyH("LEFT")
    local note = Text(wheel, "GameFontHighlightSmall", C_MUTED)
    note:SetPoint("TOPLEFT", frame.wheelText, "BOTTOMLEFT", 0, -6)
    note:SetWidth(WIDTH - 2 * PAD)
    note:SetJustifyH("LEFT")
    note:SetText(L["Those roles then have no key until you assign one in the Mouse tab."])
    frame.wheelButton = FlatButton(wheel, 220, "", KeepWheelForZoom)
    frame.wheelButton:SetPoint("TOPLEFT", note, "BOTTOMLEFT", 0, -10)

    -- Footer.
    local close = FlatButton(frame, 100, L["Close"], function() frame:Hide() end)
    close:SetPoint("BOTTOMRIGHT", -PAD, 16)
    local open = FlatButton(frame, 140, L["Open settings"], function()
        frame:Hide()
        if not (UI.frame and UI.frame:IsShown()) then
            ns.ToggleUI()
        end
    end)
    open:SetPoint("RIGHT", close, "LEFT", -8, 0)
    local back = Text(frame, "GameFontHighlightSmall", C_MUTED)
    back:SetPoint("BOTTOMLEFT", PAD, 20)
    back:SetText(L["Type /rolebind to come back."])
end

function ns.ShowWelcome()
    if not frame then
        Create()
    end
    Update()
    frame:Show()
end

-- Once per account: RoleBindDB exists after ADDON_LOADED, so by PLAYER_LOGIN
-- it is safe to read. A plain frame can be shown in combat.
local starter = CreateFrame("Frame")
starter:RegisterEvent("PLAYER_LOGIN")
starter:SetScript("OnEvent", function(self)
    self:UnregisterEvent("PLAYER_LOGIN")
    if RoleBindDB and not RoleBindDB.welcomed then
        local ok, message = pcall(ns.ShowWelcome)
        if not ok then
            ns.ReportError("welcome", message)
        end
    end
end)
