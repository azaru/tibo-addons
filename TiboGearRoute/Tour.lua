-- The tour of the window: what TiboKit's tour cards (Kit.Tour) say the first
-- time it opens, and again from the Look card in the settings. Texts are read as it starts.
-- License: GPL-3.0-or-later.
local _, ns = ...
local L = ns.L

-- The cards for `frame`, in order, each { title, text, target, show }.
function ns.TourSteps(frame)
    return {
        { title = L["Welcome to TiboGearRoute"],
            text = L["It plans your gear from your level to the cap with as few swaps as possible: items that "
                .. "last, from quests, dungeons, professions, vendors and, if you want, the auction house."] },
        { title = L["Your route"],
            text = L["What to get, from which level and where. Point at an item for its details; the cross at "
                .. "its right vetoes it, and the route is worked out without it."],
            target = function() return frame.list end },
        { title = L["Where items may come from"],
            text = L["Turn each source on or off here; the arrow on one opens its own options. Filters, above, "
                .. "folds this bar away."],
            target = function() return frame.bar end },
        { title = L["What the window lists"],
            text = L["The route, the items you vetoed, or what there is to craft for you and for your other "
                .. "characters."],
            target = function() return frame.what end },
        { title = L["Buying it"],
            text = L["Makes a shopping list with what the route buys at the auction house and the materials of "
                .. "what it crafts."],
            target = function() return frame.shop end },
        { title = L["Settings"],
            text = L["How easily to swap an item and how far ahead to plan. Addons, there, says which addons "
                .. "the route is read from and which are missing. This tour is under Look."],
            target = function() return frame.settings end },
    }
end
