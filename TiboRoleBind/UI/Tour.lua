-- The tour of the main window: what TiboKit's tour cards (Kit.Tour) say the
-- first time it opens, after the welcome panel (UI/Welcome.lua), and again
-- from the Look card in the General tab.
-- License: GPL-3.0-or-later.
local _, ns = ...
local L, UI = ns.L, ns.UI

-- The cards, in order, each { title, text, target, show }.
function UI.TourSteps()
    return {
        { title = L["Your keys, by role"],
            text = L["Each key has a role (interrupt, stun, builder...), and TiboRoleBind puts on it the "
                .. "spell this character has for that role. This tour shows where to change it."] },
        { title = L["The keyboard"],
            text = L["Every key shows what it casts. Click one to give it a role, or drag a spell or an "
                .. "item onto it. The Mouse tab does the same for your mouse."],
            show = function() UI.SelectTab("Keyboard") end,
            target = function() return UI.pages.Keyboard end },
        { title = L["The roles"],
            text = L["With a key selected, click a role to put it there. Undo, over them, takes the last "
                .. "change back."],
            show = function() UI.SelectTab("Keyboard") end,
            target = function() return UI.palette end },
        { title = L["Modifiers"],
            text = L["Shift, Ctrl and Alt give every key more roles: pick here which ones the drawing "
                .. "shows."],
            show = function() UI.SelectTab("Keyboard") end,
            target = function() return UI.bindBar end },
        { title = L["What each role casts"],
            text = L["The spells of this character for each role. Change one for another spell, an item or "
                .. "a macro of your own."],
            show = function() UI.SelectTab("Roles") end,
            target = function() return UI.pages.Roles end },
        { title = L["The overlay on screen"],
            text = L["It shows what your keys cast while you play. Here you choose how it looks and what "
                .. "it shows."],
            show = function() UI.SelectTab("Visuals") end,
            target = function() return UI.pages.Visuals end },
        { title = L["Settings"],
            text = L["For this character and for the whole account. This tour is here too, under Look."],
            show = function() UI.SelectTab("General") end,
            target = function() return UI.pages.General end },
        { title = L["On or off"],
            text = L["Off gives every key back to your own keybinds on this character. Nothing of yours is "
                .. "changed."],
            target = function() return UI.power end },
    }
end
