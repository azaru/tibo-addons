-- The tour of the main window: what TiboKit's tour cards (Kit.Tour) say the first
-- time it opens, and again from the Look card in Options. Texts are read as it starts.
-- License: GPL-3.0-or-later.
local _, ns = ...
local L = ns.L

-- The cards for `frame`, in order, each as Kit.Tour takes it.
function ns.TourSteps(frame)
    -- The tab open, and its kind's id.
    local function Open()
        for id, tab in pairs(frame.tabs) do
            if tab:IsShown() and tab.state == "active" then return tab, id end
        end
    end
    local function Items()
        local tab = frame.tabs.Item
        if tab:IsShown() then tab:GetScript("OnClick")(tab) end
    end
    return {
        { title = L["Welcome to TiboTips"],
            text = L["Leave this window open and point at anything: its tooltip shows here, each addon's lines "
                .. "under its name and in its colour."],
            show = Items,
            target = function() return frame.panel end,
            task = L["point at an item in your bags."],
            state = function() return frame.capture end },
        { title = L["A line you don't want"],
            text = L["Untick it, and it's gone from every tooltip from the next one on. Here it stays, struck "
                .. "through, to tick it back."],
            target = function() return frame.panel end },
        { title = L["In your order"],
            text = L["Drag a line up or down, or an addon's name to move all its lines. What matters most to you "
                .. "can go first."],
            target = function() return frame.panel end },
        { title = L["A whole addon"],
            text = L["Its switch takes everything it adds off this kind of tooltip. Under its name, how many "
                .. "lines it put in the one on the right."],
            target = function() return frame.list end },
        { title = L["Only when you ask"],
            text = L["Right-click an addon or a line and choose Ctrl, Alt or Shift: it hides, and comes back "
                .. "while you hold that key. Good for what you only check now and then."],
            target = function() return frame.list end },
        { title = L["The ones before"],
            text = L["The last 8 tooltips of each kind are kept: go back to one without looking for the item "
                .. "again."],
            target = function() return frame.older end },
        { title = L["Each kind apart"],
            text = L["Items, units, spells... An addon you switch off on items goes on adding its lines to the "
                .. "others."],
            target = function() return (Open()) end,
            task = L["open another tab."],
            state = function() return select(2, Open()) end },
        { title = L["Tidier tooltips"],
            text = L["Options can hide repeated lines, merge blank ones and sign each addon's lines with its "
                .. "name. This tour is there too, in Look."],
            target = function() return frame.options end },
        { title = L["Something looks wrong?"],
            text = L["Report has what each addon did to your tooltips, as text ready to copy: send it to the "
                .. "addon's author."],
            target = function() return frame.report end },
        { title = L["Start over"],
            text = L["All on brings back every addon and every line you hid. What waits for a key, and your "
                .. "order, stay."],
            target = function() return frame.allOn end },
    }
end
