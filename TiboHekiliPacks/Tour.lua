-- The tour of the window: what TiboKit's tour cards (Kit.Tour) say the first
-- time it opens, and again from its Tour button. Texts are read as it starts.
-- License: GPL-3.0-or-later.
local _, ns = ...
local L = ns.L

-- The cards for `frame`, in order, each { title, text, target, show }.
function ns.TourSteps(frame)
    return {
        { title = L["Your Hekili priorities"],
            text = L["TiboHekiliPacks builds its own priorities on top of the ones Hekili ships, and builds "
                .. "them again when Hekili updates its own. Choose one by its name in Hekili's options to use "
                .. "it."] },
        { title = L["A card for each one"],
            text = L["Which of Hekili's versions it was built on, and what Hekili added or dropped since the "
                .. "last time."],
            target = function() return frame.scroll end },
        { title = L["Your own edits"],
            text = L["Change them in Hekili's options as you like: your edits are put back after each rebuild. "
                .. "When one can't go back by itself, its card asks you what to do."],
            target = function() return frame.scroll end },
        { title = L["What waits for you"],
            text = L["How many priorities are kept up to date, and how many edits wait for your answer. The "
                .. "window opens by itself when there is something new; /tibo hekili opens it too."],
            target = function() return frame.line end },
    }
end
