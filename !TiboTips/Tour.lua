-- The tour of the main window: what TiboKit's tour cards (Kit.Tour) say the first
-- time it opens, and again from the Look card in Options. Texts are read as it starts.
-- License: GPL-3.0-or-later.
local _, ns = ...
local L = ns.L

-- The cards for `frame`, in order, each as Kit.Tour takes it.
function ns.TourSteps(frame)
    return {
        { title = L["Welcome to TiboTips"],
            text = L["See which addon added each line of a tooltip."],
            show = function()
                local tab = frame.tabs.Item
                if tab:IsShown() then tab:GetScript("OnClick")(tab) end
            end,
            target = function() return frame.panel end,
            task = L["point at an item in your bags."],
            state = function() return frame.capture end },
        { title = L["Line by line"],
            text = L["Untick a line to hide it from the next tooltip, or drag it to move it."],
            target = function() return frame.panel end },
        { title = L["Addon by addon"],
            text = L["A switch for each. Right-click one to see its lines only while you hold a key."],
            target = function() return frame.list end },
        { title = L["Each kind apart"],
            text = L["Items, units, spells...: what you switch off on one stays on the others."],
            target = function()
                for _, tab in pairs(frame.tabs) do
                    if tab:IsShown() and tab.state == "active" then return tab end
                end
            end,
            task = L["open another tab."],
            state = function()
                for id, tab in pairs(frame.tabs) do
                    if tab:IsShown() and tab.state == "active" then return id end
                end
            end },
        { title = L["Something missing?"],
            text = L["This brings back every addon and every hidden line. Options, above, has this tour again."],
            target = function() return frame.allOn end },
    }
end
