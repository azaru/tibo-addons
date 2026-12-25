-- The tour of the main window: what TiboKit's tour cards (Kit.Tour) say the
-- first time it opens, after the welcome panel (UI/Welcome.lua), and again
-- from the Look card in the General tab. It goes through every tab.
-- License: GPL-3.0-or-later.
local _, ns = ...
local L, UI = ns.L, ns.UI

-- What a card runs first: opens tab `name`, unless it is open (opening one
-- clears the key selected).
local function Tab(name)
    return function()
        if UI.tab ~= name then
            UI.SelectTab(name)
        end
    end
end

local function Page(name)
    return function() return UI.pages[name] end
end

-- The cards, in order, each as Kit.Tour takes it.
function UI.TourSteps()
    return {
        { title = L["Your keys, by role"],
            text = L["Each key has a role, not a spell: the interrupt key is Kick on a rogue and Counterspell on "
                .. "a mage. Learn your keys once, for every character."],
            show = Tab("Keyboard"),
            target = Page("Keyboard"),
            task = L["click a key."],
            state = function() return UI.selected end },
        { title = L["The key you picked"],
            text = L["Here you see its role and what it casts now. Drop a spell or an item from your bags on a "
                .. "key and it casts that, on this character only."],
            show = Tab("Keyboard"),
            target = function() return UI.inspector end },
        { title = L["Give it a role"],
            text = L["With a key selected, click one of these and the key has that role. The free slots at the "
                .. "end are for whatever you like."],
            show = Tab("Keyboard"),
            target = function() return UI.palette end },
        { title = L["For all, or only this one"],
            text = L["All characters changes the key everywhere. This character changes it only here, and the "
                .. "others keep theirs."],
            show = Tab("Keyboard"),
            target = function() return UI.scopeChar end },
        { title = L["Made a mistake?"],
            text = L["Undo takes back the last key change. Try things without fear: your own keybinds in the "
                .. "game are never touched."],
            show = Tab("Keyboard"),
            target = function() return UI.undoButton end },
        { title = L["More with Shift, Ctrl and Alt"],
            text = L["The same key can have another role with each of them. The number says how many keys it "
                .. "already has."],
            show = Tab("Keyboard"),
            target = function() return UI.bindBar end,
            task = L["pick another one here."],
            state = function() return UI.layer end },
        { title = L["Your mouse"],
            text = L["Its buttons and the wheel work like keys. As it comes, the wheel interrupts and stuns, and "
                .. "Shift + wheel zooms. Choose your mouse model on the right."],
            show = Tab("Mouse"),
            target = Page("Mouse") },
        { title = L["What each role casts"],
            text = L["Every role, with its key and the spell this character has for it."],
            show = Tab("Roles"),
            target = Page("Roles"),
            task = L["click another role."],
            state = function() return UI.detailRole end },
        { title = L["Change what it casts"],
            text = L["Click another spell, drop an item, or write your own macro. Potion and mount start empty: "
                .. "drop yours here."],
            show = Tab("Roles"),
            target = function() return UI.detail.card end },
        { title = L["Your keys on screen"],
            text = L["The overlay shows what each key would cast right now, with its cooldown: a help until you "
                .. "know them by heart. Here you change its size, its opacity and what it shows, or hide it."],
            show = Tab("Visuals"),
            target = Page("Visuals") },
        { title = L["Share your keys"],
            text = L["Your whole layout in one line of text: Export it to keep a copy or give it to a friend, "
                .. "and Import loads one."],
            show = Tab("Share"),
            target = Page("Share") },
        { title = L["Everything else"],
            text = L["Dark keys on the drawing? Calibrate them here. At the bottom, which of your own game "
                .. "keybinds wait under these keys. Look has this tour again."],
            show = Tab("General"),
            target = Page("General") },
        { title = L["On or off"],
            text = L["Off gives every key back to your own keybinds at once. In combat nothing changes: it waits "
                .. "until the fight ends."],
            target = function() return UI.power end },
    }
end
