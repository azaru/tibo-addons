-- The tour of the window: what TiboKit's tour cards (Kit.Tour) say the first
-- time it opens, and again from its Tour button. Texts are read as it starts.
-- License: GPL-3.0-or-later.
local _, ns = ...
local L = ns.L

-- The cards for `frame`, in order, each as Kit.Tour takes it.
function ns.TourSteps(frame)
    return {
        { title = L["Your Hekili priorities"],
            text = L["Copies of Hekili's own with changes on top, rebuilt when Hekili updates them. Choose one by "
                .. "its name in Hekili's options."],
            target = function() return frame.scroll end },
        { title = L["Your own edits"],
            text = L["Change them in Hekili as you like: your edits are put back after each rebuild. If one can't "
                .. "be, its card asks you."],
            target = function() return frame.scroll end },
        { title = L["What waits for you"],
            text = L["How many edits need your answer. The window opens by itself when there is something new."],
            target = function() return frame.line end },
    }
end
