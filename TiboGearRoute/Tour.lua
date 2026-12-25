-- The tour of the window: what TiboKit's tour cards (Kit.Tour) say the first
-- time it opens, and again from the Look card in the settings. Texts are read as it starts.
-- License: GPL-3.0-or-later.
local _, ns = ...
local L = ns.L

-- The cards for `frame`, in order, each as Kit.Tour takes it.
function ns.TourSteps(frame)
    return {
        { title = L["Welcome to TiboGearRoute"],
            text = L["Your gear up to the level cap with as few swaps as possible: what to get, from which level "
                .. "and where."],
            target = function() return frame.list end },
        { title = L["Where items come from"],
            text = L["Turn each source on or off, and its arrow opens its options. The route follows."],
            target = function() return frame.bar end },
        { title = L["Other lists"],
            text = L["The cross on an item vetoes it. Here are the vetoed ones, to take back, and what to craft."],
            target = function() return frame.what end,
            task = L["pick another list here."],
            state = function() return frame.what.text:GetText() end },
        { title = L["Buying it"],
            text = L["Makes a shopping list with what the route buys and the materials of its crafts."],
            target = function() return frame.shop end },
        { title = L["Settings"],
            text = L["How easily to swap an item, and which addons are missing. Look has this tour again."],
            target = function() return frame.settings end },
    }
end
