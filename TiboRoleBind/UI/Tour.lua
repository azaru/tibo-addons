-- The tour of the main window: what TiboKit's tour cards (Kit.Tour) say the
-- first time it opens, after the welcome panel (UI/Welcome.lua), and again
-- from the Look card in the General tab.
-- License: GPL-3.0-or-later.
local _, ns = ...
local L, UI = ns.L, ns.UI

-- Opens the Keyboard tab, which clears the key selected on another.
local function Keyboard()
    if UI.tab ~= "Keyboard" then
        UI.SelectTab("Keyboard")
    end
end

-- The cards, in order, each as Kit.Tour takes it.
function UI.TourSteps()
    return {
        { title = L["Your keys, by role"],
            text = L["Each key has a role, and casts the spell this character has for it."],
            show = Keyboard,
            target = function() return UI.pages.Keyboard end,
            task = L["click a key."],
            state = function() return UI.selected end },
        { title = L["Give it a role"],
            text = L["Click a role to put it on the selected key. Undo, over them, takes the last change back."],
            show = Keyboard,
            target = function() return UI.palette end },
        { title = L["More with Shift, Ctrl and Alt"],
            text = L["Each of them gives every key another role."],
            show = Keyboard,
            target = function() return UI.bindBar end,
            task = L["pick another one here."],
            state = function() return UI.layer end },
        { title = L["What each role casts"],
            text = L["There you change a role's spell for another, an item or a macro of your own."],
            show = Keyboard,
            target = function()
                for _, tab in ipairs(UI.tabButtons) do
                    if tab.tabId == "Roles" then return tab end
                end
            end,
            task = L["open the Roles tab."],
            state = function() return UI.tab end },
        { title = L["On or off"],
            text = L["Off gives every key back to your own keybinds. The General tab has this tour again."],
            target = function() return UI.power end },
    }
end
