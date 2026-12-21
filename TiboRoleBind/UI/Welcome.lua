-- First-run welcome panel: what TiboRoleBind changed, keyboard and mouse choice,
-- and a way to keep the mouse wheel for camera zoom. Resizable with the
-- kit's grip, the size remembered (TiboKitDB.sizes): its texts follow the
-- width; its base height is with or without the mouse wheel block
-- (frame:SetBaseSize), never under it.
-- License: GPL-3.0-or-later.
local _, ns = ...
local L = ns.L
local Kit = TiboKit
local UI = ns.UI
local C_GOLD, C_MUTED, HEADER = UI.C_GOLD, UI.C_MUTED, UI.HEADER
local FlatButton, SetState, Text = UI.FlatButton, UI.SetState, UI.Text

local WIDTH = 540
local BASE_HEIGHT = 400  -- without the mouse wheel block
local WHEEL_HEIGHT = 135 -- the mouse wheel block
local PAD = 20

local frame
local Update -- defined below; the buttons call it

-- The entries of `map` (ns.KEYBOARDS or ns.MICE) by name, for a list.
local function Items(map, current)
    local items = {}
    for id, device in pairs(map) do
        items[#items + 1] = { id, L[device.name], id == current }
    end
    table.sort(items, function(a, b) return a[1] < b[1] end)
    return items
end

-- Same choice as the Keyboard tab; the tab's key layout is redrawn when it
-- already exists.
local function PickKeyboard(id)
    if id == TiboRoleBindDB.keyboard then
        return
    end
    ns.SetKeyboard(id)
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

-- Same choice as the Mouse tab.
local function PickMouse(id)
    if id == TiboRoleBindDB.mouse then
        return
    end
    TiboRoleBindDB.mouse = id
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
    for _, entry in ipairs(TiboRoleBindDB.template) do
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
    frame.keyboardButton.text:SetText(L["Keyboard: %s"]:format(L[ns.KEYBOARDS[TiboRoleBindDB.keyboard].name]))
    frame.mouseButton.text:SetText(L["Mouse: %s"]:format(L[ns.MICE[TiboRoleBindDB.mouse].name]))
    -- What a new player would otherwise have to find out alone.
    local layer = ""
    for _, def in ipairs(ns.HUD_MODIFIERS) do
        if def[1] == ns.LayerModifier() then
            layer = def[2]
        end
    end
    local notes = {
        L["An overlay on screen shows what each key casts. Drag its \"TiboRoleBind\" label to move it."],
        L["Holding %s gives a second set of keys. The General tab can move it to another modifier."]:format(layer),
        L["A key TiboRoleBind uses does only what the overlay shows: nothing while its role has no spell on this character, and nothing with a modifier it has no spell on."],
        L["Your own game keybinds on those keys do nothing while TiboRoleBind is on. The General tab lists them, and \"Empty keys\" there gives them back."],
    }
    for _, def in ipairs(ns.MICE[TiboRoleBindDB.mouse].buttons) do
        if def.ghub then
            notes[5] = L["This mouse needs some buttons assigned in its own software first: the Mouse tab says which."]
        end
    end
    frame.notes:SetText("- " .. table.concat(notes, "\n- "))
    local up, down = WheelRole("WHEEL_UP"), WheelRole("WHEEL_DOWN")
    if HasWheelEntries() then
        frame.wheel:Show()
        frame:SetBaseSize(WIDTH, BASE_HEIGHT + WHEEL_HEIGHT)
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
        frame:SetBaseSize(WIDTH, BASE_HEIGHT)
    end
end

-- The texts as wide as the window, `width` in its own units; what is under
-- them hangs from them, and the footer from the bottom.
local function Layout(width)
    for _, text in ipairs(frame.wide) do
        text:SetWidth(width - 2 * PAD)
    end
end

local function Create()
    -- A kit window with its header and close button, as the main window
    -- (dragged, closed by Esc or its X, kept on the screen and where it was
    -- left), above the main window. No minimum given: each is the base size
    -- (Update's), so the wheel block always fits; the dropdowns side by
    -- side need the base width.
    frame = Kit.Shell("TiboRoleBindWelcomeFrame", { width = WIDTH, height = BASE_HEIGHT + WHEEL_HEIGHT,
        title = L["Welcome to TiboRoleBind"], icon = UI.ICON, strata = "DIALOG",
        resize = { maxWidth = 4000, maxHeight = 4000, onResize = function(_, width) Layout(width) end } })
    -- Any way of closing it counts as seen.
    frame:SetScript("OnHide", function()
        TiboRoleBindDB.welcomed = true
    end)

    local intro = Text(frame)
    intro:SetPoint("TOPLEFT", PAD, -(HEADER + 16))
    intro:SetWidth(WIDTH - 2 * PAD)
    intro:SetJustifyH("LEFT")
    intro:SetText(L["TiboRoleBind now handles a set of your keys by role: interrupt, stun, builder and so on. Your own keybinds are not modified and come back if you turn TiboRoleBind off."])

    local pick = Text(frame, "GameFontHighlightSmall", C_MUTED)
    pick:SetPoint("TOPLEFT", intro, "BOTTOMLEFT", 0, -14)
    pick:SetWidth(WIDTH - 2 * PAD)
    pick:SetJustifyH("LEFT")
    pick:SetText(L["Pick the keyboard and mouse you have, so the keys match your hardware:"])

    frame.keyboardButton = UI.Dropdown(frame, 246, function()
        return Items(ns.KEYBOARDS, TiboRoleBindDB.keyboard)
    end, PickKeyboard)
    frame.keyboardButton:SetPoint("TOPLEFT", pick, "BOTTOMLEFT", 0, -8)
    frame.mouseButton = UI.Dropdown(frame, 246, function()
        return Items(ns.MICE, TiboRoleBindDB.mouse)
    end, PickMouse)
    frame.mouseButton:SetPoint("LEFT", frame.keyboardButton, "RIGHT", 8, 0)

    -- A fixed height, so the wheel block under it does not move.
    frame.notes = Text(frame, "GameFontHighlightSmall", C_MUTED)
    frame.notes:SetPoint("TOPLEFT", frame.keyboardButton, "BOTTOMLEFT", 0, -14)
    frame.notes:SetSize(WIDTH - 2 * PAD, 146)
    frame.notes:SetJustifyH("LEFT")
    frame.notes:SetJustifyV("TOP")

    -- Mouse wheel block; hidden when the template has no wheel entry.
    local wheel = CreateFrame("Frame", nil, frame)
    frame.wheel = wheel
    wheel:SetSize(WIDTH - 2 * PAD, WHEEL_HEIGHT - 20)
    wheel:SetPoint("TOPLEFT", frame.notes, "BOTTOMLEFT", 0, -14)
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
    local open = FlatButton(frame, 140, L["Open settings"], function()
        frame:Hide()
        if not (UI.frame and UI.frame:IsShown()) then
            ns.ToggleUI()
        end
    end, "primary")
    open:SetPoint("BOTTOMRIGHT", -(PAD + 10), 16) -- clear of the grip
    local back = Text(frame, "GameFontHighlightSmall", C_MUTED)
    back:SetPoint("BOTTOMLEFT", PAD, 20)
    back:SetText(L["Type /trb to come back."])

    frame.wide = { intro, pick, frame.notes, wheel, frame.wheelText, note }
    Layout(frame:GetWidth())
end

function ns.ShowWelcome()
    if not frame then
        Create()
    end
    Update()
    frame:Show()
end

-- Once per account: TiboRoleBindDB exists after ADDON_LOADED, so by PLAYER_LOGIN
-- it is safe to read. A plain frame can be shown in combat.
local starter = CreateFrame("Frame")
starter:RegisterEvent("PLAYER_LOGIN")
starter:SetScript("OnEvent", function(self)
    self:UnregisterEvent("PLAYER_LOGIN")
    if TiboRoleBindDB and not TiboRoleBindDB.welcomed then
        local ok, message = pcall(ns.ShowWelcome)
        if not ok then
            ns.ReportError("welcome", message)
        end
    end
end)
