-- Share tab: template export and import, and the game keybinds RoleBind covers.
-- License: GPL-3.0-or-later.
local _, ns = ...
local L = ns.L
local UI = ns.UI
local C_EDGE, C_MUTED, C_PANEL, WIDTH = UI.C_EDGE, UI.C_MUTED, UI.C_PANEL, UI.WIDTH
local FlatButton, SetState, Skin, Text = UI.FlatButton, UI.SetState, UI.Skin, UI.Text

-- Share tab ------------------------------------------------------------------

local function CreateSharePage(page)
    local card = CreateFrame("Frame", nil, page)
    card:SetSize(WIDTH - 40, 186)
    card:SetPoint("TOPLEFT")
    Skin(card, C_PANEL, C_EDGE)

    local y = 14
    for _, text in ipairs({
        "Export writes the whole template as one line: copy it with Ctrl+C (Cmd+C on macOS).",
        "To import, paste a line here and press Import. It replaces the whole template.",
        "Only the template travels: calibration and character choices do not.",
        "Export includes this character's own key changes. Import replaces the account layout only.",
        "Import, reset to default and discarding differences can be undone with Restore previous layout.",
    }) do
        local label = Text(card, "GameFontHighlightSmall", C_MUTED)
        label:SetPoint("TOPLEFT", 14, -y)
        label:SetText(L[text])
        y = y + 18
    end

    UI.shareBox = CreateFrame("EditBox", nil, card, "InputBoxTemplate")
    UI.shareBox:SetSize(WIDTH - 40 - 34, 22)
    UI.shareBox:SetPoint("TOPLEFT", 20, -(y + 10))
    UI.shareBox:SetAutoFocus(false)
    UI.shareBox:SetScript("OnEscapePressed", UI.shareBox.ClearFocus)
    -- A focused edit box swallows every key: never keep it into a fight.
    UI.shareBox:RegisterEvent("PLAYER_REGEN_DISABLED")
    UI.shareBox:SetScript("OnEvent", UI.shareBox.ClearFocus)
    UI.shareBox:SetScript("OnEditFocusGained", function(self)
        if InCombatLockdown() then
            self:ClearFocus()
        end
    end)

    local export = FlatButton(card, 120, L["Export"], function()
        UI.shareBox:SetText(ns.ExportTemplate())
        UI.shareBox:SetFocus()
        UI.shareBox:HighlightText()
    end)
    export:SetPoint("TOPLEFT", 14, -(y + 44))

    local import = FlatButton(card, 120, L["Import"], function()
        -- On success the second result is how many of this character's own
        -- key changes still sit on top; on failure it is the reason.
        local count, second = ns.ImportTemplate(UI.shareBox:GetText())
        UI.shareBox:ClearFocus()
        if count then
            local message = L["RoleBind: imported %d entries."]:format(count) .. " "
                .. L["You can undo this in the Share tab (Restore previous layout)."]
            if second > 0 then
                message = message .. " " .. L["This character still has its own key changes on top of it (%d)."]:format(second)
            end
            print(message)
            UI.UpdateShare()
            UI.Refresh()
        else
            print(L["RoleBind: import failed, template unchanged: %s."]:format(second))
        end
    end)
    import:SetPoint("LEFT", export, "RIGHT", 8, 0)

    -- Swaps the current and the saved layout, so a second press goes back.
    local restore = FlatButton(card, 200, L["Restore previous layout"], function()
        if ns.RestoreTemplate() then
            print(L["RoleBind: previous layout restored. Press the button again to go back."])
            ns.RequestApply()
            UI.Refresh()
            UI.UpdateShare() -- the list of covered keybinds follows the layout
        end
    end)
    restore:SetPoint("LEFT", import, "RIGHT", 8, 0)
    -- The player's own keybinds that sit on a key RoleBind is using: they do
    -- nothing while RoleBind is on. Three columns of twelve; the rest is counted.
    local covered = CreateFrame("Frame", nil, page)
    covered:SetSize(WIDTH - 40, 266)
    covered:SetPoint("TOPLEFT", card, "BOTTOMLEFT", 0, -12)
    Skin(covered, C_PANEL, C_EDGE)
    local heading = Text(covered, "GameFontNormal", UI.C_GOLD)
    heading:SetPoint("TOPLEFT", 14, -12)
    heading:SetText(L["Game keybinds covered by RoleBind"])
    local summary = Text(covered, "GameFontHighlightSmall", C_MUTED)
    summary:SetPoint("TOPLEFT", 14, -34)
    local cells = {}
    for index = 1, 36 do
        local cell = Text(covered, "GameFontHighlightSmall")
        cell:SetPoint("TOPLEFT", 14 + math.floor((index - 1) / 12) * 290, -(56 + (index - 1) % 12 * 16))
        cell:SetWidth(280)
        cell:SetJustifyH("LEFT")
        cell:SetWordWrap(false)
        cells[index] = cell
    end

    local function UpdateCovered()
        local lines, seen = {}, {}
        for _, row in ipairs(ns.Plan()) do
            local command = row.key and row.action and not seen[row.key] and UI.GameCommand(row.entry)
            if command then
                seen[row.key] = true
                lines[#lines + 1] = "|cfff0c75e" .. UI.ShortKey(row.entry) .. "|r  " .. command
            end
        end
        local shown = math.min(#lines, #cells)
        for index, cell in ipairs(cells) do
            cell:SetText(lines[index] or "")
        end
        if #lines == 0 then
            summary:SetText(L["None of the keys RoleBind uses has a game keybind of yours."])
        else
            summary:SetText(L["These do nothing on these keys while RoleBind is on, and come back when it is off."]
                .. (#lines > shown and (" " .. L["%d more not shown."]:format(#lines - shown)) or ""))
        end
    end

    -- Enabled only when there is something to restore. The page is shown on
    -- every visit to the tab, after any change that makes a backup.
    local function UpdateRestore()
        SetState(restore, ns.HasBackup() and "normal" or "disabled")
        UpdateCovered()
    end
    page:SetScript("OnShow", UpdateRestore)
    UI.UpdateShare = UpdateRestore
    UpdateRestore()
end
UI.CreateSharePage = CreateSharePage
