-- The tour of the settings window: what TiboKit's tour cards (Kit.Tour) say the
-- first time it opens, and again from the Look card in General: a card per
-- module, on its page. Texts are read as it starts.
-- License: GPL-3.0-or-later.
local _, ns = ...
local L = ns.L

-- What a module's card says, by its key: how to use it, since its page
-- already says what it is. A module with none has no card.
local USE = {
    flightBar = L["On your next flight, a bar says where to and the time left. Move, on this page, shows a "
        .. "sample one: drag it to where you want it."],
    pvpAlert = L["It sees enemies by their nameplates, so turn on the game's enemy ones. Here you choose the "
        .. "sound, the message, the list, and from how many levels below you to ignore them."],
    disenchant = L["Drop an item on the button on your screen, and each click disenchants another copy from your "
        .. "bags. Here you can give it a key. Only a character who knows Disenchant sees it."],
    fastLoot = L["With the game's auto loot on, a corpse is emptied at once instead of item by item. There is "
        .. "nothing to set."],
    cooldowns = L["Point at a potion or a healthstone in your bags: a new line says what else you can't use "
        .. "after it, and for how long."],
    xpGold = L["A small window with what you gain an hour and the time to your next level: good for comparing "
        .. "places to level or farm. Drag it to move it; Reset starts counting again."],
    rested = L["Open lists your characters with their rested XP and when it will be full, to know which one to "
        .. "play. Each appears once you have logged in on it. Also /tibo rested."],
    undercut = L["At the auction house, put an item in the Sell tab: a panel beside it has the cheapest auction, "
        .. "and one click sets your price just under it."],
    questItems = L["Open lists the old quest items filling your bags, from those that are surely useless to the "
        .. "doubtful ones. Nothing is deleted until you click. It needs TiboHub and QuestieDB."],
    questTypes = L["Is your quest log full? Open sorts it by kind: dungeon, class, profession, chain. Mark the "
        .. "ones to keep and abandon the rest by group; it always asks first. It needs TiboHub and QuestieDB."],
}

-- The cards for `frame`, in order, each as Kit.Tour takes it.
function ns.TourSteps(frame)
    local cards = {
        { title = L["Welcome to TiboQoL"],
            text = L["Small helpers for every day. Each line is one: its switch turns it on or off, and a click "
                .. "opens its page. The next cards go through them."],
            target = function() return frame.list end,
            task = L["click a module."],
            state = function() return ns.Store().selected end },
    }
    -- A card on the page of entry `key`, opened first.
    local function Add(key, title, text)
        cards[#cards + 1] = { title = title, text = text,
            show = function() ns.ShowEntry(key) end,
            target = function() return frame.pages[key] end }
    end
    for _, module in ipairs(ns.modules) do
        if USE[module.key] then
            Add(module.key, module.title, USE[module.key])
        end
    end
    Add("general", L["General"], L["The minimap button, and the size, theme and language of every Tibo window. This tour "
        .. "is here too, in Look."])
    return cards
end
