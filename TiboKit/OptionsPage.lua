-- TiboKit options page: an addon's page in the game's options
-- (Kit.OptionsPage), a line of text and a button that opens the addon's own
-- settings, which the Tibo addons keep in their own windows.
-- License: GPL-3.0-or-later.
local Kit = TiboKit

-- Hides `frame`, one of the game's options windows, when it is open.
local function Close(frame)
    if frame and frame:IsShown() then
        if HideUIPanel then
            HideUIPanel(frame)
        else
            frame:Hide()
        end
    end
end

-- Lists a page named `name` in the game's options (AddOns): `text`, and
-- under it a button labelled `buttonText` that closes the game's options,
-- since they close every other window while open, then runs `open()`.
-- Listed with the Settings API where the client has it,
-- InterfaceOptions_AddCategory otherwise; with neither, made and not
-- listed. Call it once for an addon. Returns the page, with `text` and
-- `button`. Settings.RegisterCanvasLayoutCategory(frame, name) returns the
-- category, which RegisterAddOnCategory takes: Blizzard's UI source for
-- 1.60.1. Not tested in game.
function Kit.OptionsPage(name, text, buttonText, open)
    local page = CreateFrame("Frame")
    page.name = name
    page.text = page:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    page.text:SetPoint("TOPLEFT", 16, -16)
    page.text:SetText(text)
    page.button = Kit.FlatButton(page, 160, "", function()
        Close(SettingsPanel)
        Close(InterfaceOptionsFrame)
        open()
    end)
    Kit.SetLabel(page.button, buttonText, 160)
    page.button:SetHeight(22)
    page.button:SetPoint("TOPLEFT", page.text, "BOTTOMLEFT", 0, -12)
    if Settings and Settings.RegisterCanvasLayoutCategory and Settings.RegisterAddOnCategory then
        Settings.RegisterAddOnCategory(Settings.RegisterCanvasLayoutCategory(page, name))
    elseif InterfaceOptions_AddCategory then
        InterfaceOptions_AddCategory(page)
    end
    return page
end
