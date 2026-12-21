-- Share tab: template export and import, and the game keybinds TiboRoleBind covers.
-- Both cards follow the window's width, the second its height too; the
-- columns of roles keep their place.
-- License: GPL-3.0-or-later.
local _, ns = ...
local L = ns.L
local UI = ns.UI
local C_MUTED, WIDTH = UI.C_MUTED, UI.WIDTH
local FlatButton, SetState, Text = UI.FlatButton, UI.SetState, UI.Text

-- Share tab ------------------------------------------------------------------

local function CreateSharePage(page)
    local card = UI.Card(page, WIDTH - 40, 236, L["Share"])
    card:SetPoint("TOPLEFT")

    local y = 44
    for _, text in ipairs({
        "1. Press Export and copy the text with Ctrl+C (Cmd+C on macOS).",
        "2. Whoever receives it pastes it here and presses Import. It replaces their whole key layout.",
        "What travels: which role is on each key. What does not: chosen spells, macros, calibration and the overlay look.",
        "Export includes this character's own key changes. Import replaces the account layout only.",
        "An import can be undone with the button on the right, Undo last key change.",
    }) do
        local label = Text(card, "GameFontHighlightSmall", C_MUTED)
        label:SetPoint("TOPLEFT", 14, -y)
        label:SetText(L[text])
        y = y + 18
    end

    -- A plain edit box in the window's own skin, like the macro box.
    UI.shareBox = TiboKit.EditBox(card, WIDTH - 40 - 28, 26)
    UI.shareBox:SetPoint("TOPLEFT", 14, -(y + 10))
    UI.shareBox:SetTextInsets(8, 8, 0, 0)

    local export = FlatButton(card, 120, L["Export"], function()
        UI.shareBox:SetText(ns.ExportTemplate())
        UI.shareBox:SetFocus()
        UI.shareBox:HighlightText()
    end, "primary")
    export:SetPoint("TOPLEFT", 14, -(y + 48))

    local import = FlatButton(card, 120, L["Import"], function()
        -- On success the second result is how many of this character's own
        -- key changes still sit on top; on failure it is the reason.
        local count, second = ns.ImportTemplate(UI.shareBox:GetText())
        UI.shareBox:ClearFocus()
        if count then
            local message = L["TiboRoleBind: imported %d entries."]:format(count) .. " "
                .. L["You can undo this with Undo, in the Keyboard, Mouse and Share tabs."]
            if second > 0 then
                message = message .. " " .. L["This character still has its own key changes on top of it (%d)."]:format(second)
            end
            ns.Say(message)
            UI.UpdateShare()
            UI.Refresh()
        else
            print(L["TiboRoleBind: import failed, template unchanged: %s."]:format(second))
        end
    end)
    import:SetPoint("LEFT", export, "RIGHT", 8, 0)

    -- Swaps the current and the saved layout, so a second press goes back.
    local restore = FlatButton(card, 200, "", function()
        if ns.RestoreTemplate() then
            ns.Say(L["TiboRoleBind: previous layout restored. Press the button again to go back."])
            ns.RequestApply()
            UI.Refresh()
            UI.UpdateShare()
        end
    end)
    UI.SetLabel(restore, L["Undo last key change"], 200)
    restore:SetPoint("LEFT", import, "RIGHT", 8, 0)
    -- Enabled only when there is something to restore. The page is shown on
    -- every visit to the tab, after any change that makes a backup.
    -- Under it, the layout that travels: every role and the keys it is on
    -- for this character, in the order and colours of the palette.
    local summary = UI.Card(page, WIDTH - 40, (page:GetHeight() or 572) - 248, L["Key template"])
    summary:SetPoint("TOPLEFT", 0, -248)
    local lines = {}
    local perColumn = math.ceil(#UI.ROLE_ORDER / 3)
    for index, role in ipairs(UI.ROLE_ORDER) do
        local x = 16 + math.floor((index - 1) / perColumn) * 300
        local y = 44 + ((index - 1) % perColumn) * 19
        local dot = summary:CreateTexture(nil, "ARTWORK")
        UI.Color(dot, UI.roleColor[role] or UI.C_GOLD)
        dot:SetSize(6, 6)
        dot:SetPoint("TOPLEFT", x, -(y + 4))
        local name = Text(summary, "GameFontHighlightSmall", UI.C_TEXT)
        name:SetPoint("TOPLEFT", x + 14, -y)
        name:SetWidth(130)
        name:SetJustifyH("LEFT")
        name:SetWordWrap(false)
        name:SetText(UI.RoleName(role))
        local keys = Text(summary, "GameFontHighlightSmall", UI.C_GOLD)
        keys:SetPoint("TOPLEFT", x + 150, -y)
        keys:SetWidth(130)
        keys:SetJustifyH("LEFT")
        keys:SetWordWrap(false)
        lines[role] = keys
    end
    local function UpdateRestore()
        SetState(restore, ns.HasBackup() and "normal" or "disabled")
        local bound = UI.BoundKeys()
        for role, keys in pairs(lines) do
            keys:SetText(bound[role] or UI.Hex(UI.C_FAINT) .. "-|r")
        end
    end
    page:SetScript("OnShow", UpdateRestore)
    UI.UpdateShare = UpdateRestore
    UpdateRestore()
    UI.resizers[#UI.resizers + 1] = function()
        local width = page:GetWidth()
        card:SetWidth(width)
        UI.shareBox:SetWidth(width - 28)
        summary:SetSize(width, page:GetHeight() - 248)
    end
end
UI.CreateSharePage = CreateSharePage
