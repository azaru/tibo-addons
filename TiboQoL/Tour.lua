-- The tour of TiboQoL's window: what TiboKit's tour cards (Kit.Tour) say the first
-- time it opens, and again from the Look card on General. Texts are read as it starts.
-- License: GPL-3.0-or-later.
local _, ns = ...
local L = ns.L

-- The cards for `frame`, in order, each as Kit.Tour takes it.
function ns.TourSteps(frame)
    return {
        { title = L["Welcome to TiboQoL"],
            text = L["Small helpers for every day. Each line is one, with its own switch."],
            target = function() return frame.list end,
            task = L["click a module."],
            state = function() return ns.Store().selected end },
        { title = L["Its page"],
            text = L["What it does, and its settings. Switched off, it does nothing at all."],
            target = function()
                for _, page in pairs(frame.pages) do
                    if page:IsShown() then return page end
                end
            end },
        { title = L["General"],
            text = L["The minimap button, the look of every Tibo window, and this tour again."],
            target = function() return frame.generalRow end },
    }
end
