-- The tour of TiboQoL's window: what TiboKit's tour cards (Kit.Tour) say the first
-- time it opens, and again from the Look card on General. Texts are read as it starts.
-- License: GPL-3.0-or-later.
local _, ns = ...
local L = ns.L

-- The cards for `frame`, in order, each { title, text, target, show }.
function ns.TourSteps(frame)
    return {
        { title = L["Welcome to TiboQoL"],
            text = L["Small helpers for every day, each on its own. This tour shows where they are; you can see "
                .. "it again from General."] },
        { title = L["The modules"],
            text = L["One line each. Click one to read what it does and change its settings."],
            target = function() return frame.list end },
        { title = L["On or off"],
            text = L["The switch turns a module on or off at once. One that is off does nothing at all."],
            target = function() return frame.rows[1] and frame.rows[1].switch end },
        { title = L["Its page"],
            text = L["What the module you picked does, and its settings. The ones with a window of their own "
                .. "open it from here."],
            target = function()
                for _, page in pairs(frame.pages) do
                    if page:IsShown() then return page end
                end
            end },
        { title = L["General"],
            text = L["The minimap button, the size, theme and language of every Tibo window, and this tour."],
            target = function() return frame.generalRow end },
    }
end
