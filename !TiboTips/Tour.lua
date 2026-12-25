-- The tour of the main window: what TiboKit's tour cards (Kit.Tour) say the first
-- time it opens, and again from the Look card in Options. Texts are read as it starts.
-- License: GPL-3.0-or-later.
local _, ns = ...
local L = ns.L

-- The cards for `frame`, in order, each { title, text, target, show }.
function ns.TourSteps(frame)
    return {
        { title = L["Welcome to TiboTips"],
            text = L["It shows which addon added each line of a tooltip, and lets you hide the ones you don't "
                .. "want."] },
        { title = L["A tab for each kind of tooltip"],
            text = L["Items, units, spells... What you switch off on one kind stays on the others."],
            target = function()
                for _, tab in pairs(frame.tabs) do
                    if tab:IsShown() and tab.state == "active" then return tab end
                end
            end },
        { title = L["The addons"],
            text = L["Every addon that adds lines to this kind, with its switch. Right-click a switch to show "
                .. "its lines only while you hold a key."],
            target = function() return frame.list end },
        { title = L["The last tooltip"],
            text = L["With this window open, point at an item or a creature: its tooltip shows here, split by "
                .. "addon. Untick a line to hide it, or drag it to move it."],
            target = function() return frame.panel end },
        { title = L["Options"],
            text = L["Repeated and blank lines, each addon's name on its lines, the minimap button, and this "
                .. "tour."],
            target = function() return frame.options end },
        { title = L["Is something missing?"],
            text = L["All on turns every addon on again and shows every hidden line."],
            target = function() return frame.allOn end },
    }
end
