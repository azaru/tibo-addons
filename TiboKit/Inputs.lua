-- TiboKit inputs: a check box with its label and an edit box for one value.
-- License: GPL-3.0-or-later.
local Kit = TiboKit
local Color, Text, Skin, SetSkin = Kit.Color, Kit.Text, Kit.Skin, Kit.SetSkin
local ShowTip, HideTip = Kit.ShowTip, Kit.HideTip
local C_CONTROL, C_DISABLED, C_EDGE, C_EDGE_STRONG = Kit.C_CONTROL, Kit.C_DISABLED, Kit.C_EDGE, Kit.C_EDGE_STRONG
local C_GOLD, C_GOLD_BG, C_TEXT, C_FAINT = Kit.C_GOLD, Kit.C_GOLD_BG, Kit.C_TEXT, Kit.C_FAINT

-- A check box and its label, as wide as both: a small box, gold with a gold
-- square in it when on; in the classic theme the game's check box.
-- check:SetOn(on, disabled) draws it; a disabled one is grey and takes no
-- clicks. A click runs onClick(self, not on): the caller keeps the setting
-- and draws the box again. It explains itself on hover (tipTitle, see
-- ShowTip). check:SetLabel(text) changes the label.
function Kit.Check(parent, text, onClick)
    local check = CreateFrame("Button", nil, parent)
    check.box = CreateFrame("Frame", nil, check)
    check.box:SetSize(12, 12)
    check.box:SetPoint("LEFT")
    if Kit.Theme() == "classic" then
        check.look = "check"
        check.art, check.mark = Kit.CheckArt(check, 20, check.box)
    else
        Skin(check.box, C_CONTROL, C_EDGE_STRONG)
        check.mark = check.box:CreateTexture(nil, "ARTWORK")
        Color(check.mark, C_GOLD)
        check.mark:SetSize(6, 6)
        check.mark:SetPoint("CENTER")
    end
    check.label = Text(check)
    check.label:SetPoint("LEFT", check.box, "RIGHT", 6, 0)
    function check:SetLabel(label)
        self.label:SetText(label)
        local width = label ~= "" and (self.label:GetStringWidth() or 60) + 18 or 0
        self:SetSize(12 + width, 18)
    end
    function check:SetOn(on, disabled)
        self.on = on and true or false
        if self.look then
            self.art:SetDesaturated(disabled and true or false)
            self.mark:SetDesaturated(disabled and true or false)
        elseif disabled then
            SetSkin(self.box, C_DISABLED, C_EDGE)
        elseif on then
            SetSkin(self.box, C_GOLD_BG, C_GOLD)
        else
            SetSkin(self.box, C_CONTROL, C_EDGE_STRONG)
        end
        if on then
            self.mark:Show()
        else
            self.mark:Hide()
        end
        if not self.look then
            Color(self.mark, disabled and C_FAINT or C_GOLD)
        end
        local color = disabled and C_FAINT or C_TEXT
        self.label:SetTextColor(color[1], color[2], color[3])
        self:EnableMouse(not disabled)
    end
    check:SetScript("OnClick", function(self) onClick(self, not self.on) end)
    check:SetScript("OnEnter", ShowTip)
    check:SetScript("OnLeave", HideTip)
    check:SetLabel(text)
    check:SetOn(false)
    return check
end

-- An edit box for one value (a number, a name), `width` wide: it shows
-- read(), and on Enter or when it loses the focus hands its text to
-- commit(text), then shows read() again, so the caller clamps or refuses
-- what was typed. box:Commit() does that at once. Escape, and the kit's
-- letting go of the focus as a fight starts (box:Cancel()), show read()
-- again and hand nothing. It explains itself on hover (tipTitle, see
-- ShowTip).
function Kit.ValueBox(parent, width, read, commit)
    local box = Kit.EditBox(parent, width, 24)
    box:SetTextInsets(6, 6, 0, 0)
    function box:Commit()
        commit(self:GetText())
        self:SetText(read())
    end
    -- Marks the focus lost that ClearFocus brings as no commit; only on a
    -- box with the focus, as a fight starting reaches every box and the
    -- mark must not wait there for the next Enter. ClearFocus running
    -- OnEditFocusLost (as Enter's commit needs too): not tested in game.
    function box:Cancel()
        if self:HasFocus() then
            self.cancelled = true
            self:SetText(read())
        end
        self:ClearFocus()
    end
    box:SetScript("OnEnterPressed", box.ClearFocus)
    box:HookScript("OnEditFocusLost", function(self)
        if self.cancelled then
            self.cancelled = nil
        else
            self:Commit()
        end
    end)
    box:SetScript("OnEnter", ShowTip)
    box:SetScript("OnLeave", HideTip)
    box:SetText(read())
    return box
end
