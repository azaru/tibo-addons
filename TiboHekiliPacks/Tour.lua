-- The tour of the window: what TiboKit's tour cards (Kit.Tour) say the first
-- time it opens, and again from its Tour button. Texts are read as it starts.
-- License: GPL-3.0-or-later.
local _, ns = ...
local L = ns.L

-- What the priorities change, for each class with some (Recipes.lua).
local CHANGES = {
    ROGUE = L["Against monsters they follow Hekili's list. Against an enemy player they switch by themselves to "
        .. "a stunlock, or, in Subtlety + PvP Death Mark, to a burst."],
    PALADIN = L["Righteous Fury is recommended also when you play alone, and Templar's Bulwark only at 40% "
        .. "health or less."],
    WARRIOR = L["Alone, it doesn't recommend Sunder Armor on a target about to die. In a group it is the same as "
        .. "Hekili's."],
}

-- The cards for `frame`, in order, each as Kit.Tour takes it.
function ns.TourSteps(frame)
    local _, class = UnitClass("player")
    local function List() return frame.scroll end
    local function Priority() return frame.cards[1] end
    local cards = {}
    local function Add(title, text, target)
        cards[#cards + 1] = { title = title, text = text, target = target }
    end
    Add(L["Your Hekili priorities"], L["Hekili's own priorities, copied with a few changes. Hekili's stay as they are. There is a card "
        .. "here for each one your class has."], List)
    if CHANGES[class] then
        Add(L["What they change"], CHANGES[class], List)
    end
    Add(L["Use one"], L["/hekili opens Hekili's options: go to your specialization and choose the priority by the name on "
        .. "its card."], Priority)
    Add(L["When Hekili updates"], L["The copy is made again from the new version. The card says which one, and what actions Hekili "
        .. "added or dropped, until you close the window."], Priority)
    Add(L["Your own edits"], L["Change a priority in Hekili's options as you like: your edits go back by themselves after each "
        .. "update. Discard my edits leaves it as it came."], Priority)
    Add(L["When one can't go back"], L["If Hekili changed the same line as you, the card shows both: Keep mine puts yours back, Use "
        .. "Hekili's leaves the new one. Nothing is lost until you choose."], List)
    if class == "ROGUE" then
        Add(L["Targets immune to bleeds"], L["The first time a target is immune to Garrote or Rupture, its name is kept and that bleed "
            .. "isn't recommended on it again. They show here, each with Forget."], List)
    end
    Add(L["Does it need you?"], L["Here, how many edits wait for your answer. The window opens by itself, out of combat, when there "
        .. "is something to tell you."], function() return frame.line end)
    return cards
end
