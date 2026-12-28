-- The tour of the window: what TiboKit's tour cards (Kit.Tour) say the first
-- time it opens, and again from the Look card in the settings: a step of the
-- route, the filters, the other lists and the buying. Texts are read as it starts.
-- License: GPL-3.0-or-later.
local _, ns = ...
local L = ns.L

-- The cards for `frame`, in order, each as Kit.Tour takes it.
function ns.TourSteps(frame)
    local bar = frame.bar
    local cards = {}
    local function Add(card)
        cards[#cards + 1] = card
    end
    -- (the parts are the route's: the veto list has no filters and no Buy)
    local function Route() ns.UI.List("route") end
    -- The first step the list shows, or nil.
    local function Step()
        for _, row in ipairs(frame.rows) do
            if row:IsVisible() and row.step then return row end
        end
    end
    Add({ title = L["Welcome to TiboGearRoute"],
        text = L["The gear to get from your level to the cap, in order, with as few swaps as possible: only "
            .. "items that last or that are much better than yours."],
        show = Route,
        target = function() return frame.list end })
    Add({ title = L["How to read a step"],
        text = L["On the left, the item, its slot and where it comes from. On the right, the points it adds and "
            .. "the level it lasts to. Point at it for everything else: the quest, the boss, the vendor."],
        target = Step })
    Add({ title = L["You don't want it?"],
        text = L["This cross vetoes the item: the route is worked out again without it, and something else takes "
            .. "its place. You can take the veto back."],
        target = function()
            local row = Step()
            return row and row.veto
        end })
    Add({ title = L["Where items may come from"],
        text = L["Turn off what you won't do: no dungeons, say, or nothing from the auction house. The arrow on "
            .. "each has its own options: elite quests, which dungeons, a top price, who crafts it."],
        target = function() return bar.sources[1] and bar end })
    Add({ title = L["A twink?"],
        text = L["If this character is to stay at 19, 29 or another bracket's last level, say so here: the list "
            .. "becomes its final set there, each piece with its best enchantment."],
        target = function() return bar.goal end })
    Add({ title = L["One spec or several"],
        text = L["Pick the spec the gear is for. With Several, each gets its own route, or one set of armor "
            .. "serves them all."],
        target = function() return bar.multi end })
    Add({ title = L["Look at it another way"],
        text = L["By level is the order to follow. By dungeon says what to go for in each one; by slot, how one "
            .. "piece changes; by source, all your quests together."],
        target = function() return bar.view end })
    Add({ title = L["Only what matters now"],
        text = L["Now leaves the steps for your level; Next 5, those of the next five levels. The route itself "
            .. "doesn't change."],
        target = function() return bar.range end })
    Add({ title = L["More filters"],
        text = L["Leave a slot out if you're happy with what you wear there, or plan nothing above rare or "
            .. "uncommon."],
        target = function() return bar.more end })
    Add({ title = L["Crafts and vetoed items"],
        text = L["Crafts has what the route needs made, with its materials, and what this character can make for "
            .. "your others. Vetoed has the items to take back."],
        target = function() return frame.what end,
        task = L["pick another list here."],
        state = function() return frame.what.text:GetText() end })
    Add({ title = L["Your other characters"],
        text = L["See from here what another character needs, and make its shopping list. Open /tgr once on each "
            .. "one first."],
        target = function() return frame.who end })
    if ns.Market.Has("shoppingList") then
        Add({ title = L["Buy what's missing"],
            text = L["Lists what the route buys at the auction house for your level and the materials of its "
                .. "crafts. Untick what you don't want, and Make list sends it to Auctionator."],
            show = Route,
            target = function() return frame.shop end })
    end
    if ns.Market.Has("search") and ns.db.auctionTab then
        Add({ title = L["At the auction house"],
            text = L["Its window gets a Route tab. My route has what to buy; Best for gold, the best on sale for "
                .. "each slot, and what gives you most for a budget you type."] })
    end
    Add({ title = L["Fewer swaps, or more"],
        text = L["Too many swaps, or too few? In Settings, Swapping says how much better an item must be to "
            .. "change and how long it must last. The tour is there too, in Look."],
        show = Route,
        target = function() return frame.settings end })
    return cards
end
