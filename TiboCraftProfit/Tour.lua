local _, ns = ...
local L = ns.L

-- The tour of the main window: what TiboKit's tour cards (Kit.Tour) say the first time it opens, and again from the
-- settings' Look card. Texts are read as it starts.
-- License: GPL-3.0-or-later.

-- The cards for window `f`, in order, each { title, text, target }.
function ns.TourSteps(f)
  return {
    { title = L["Welcome to TiboCraftProfit"],
      text = L["It works out which of your crafts make gold: what the materials cost, what the item sells for and " ..
        "what is left. This tour shows where to look."] },
    { title = L["Before you start"],
      text = L["Scan the auction house with your auction addon, for the prices, and open each of your profession " ..
        "windows once, for your recipes. Until then, this line says what is missing."],
      target = function() return f.status end },
    { title = L["What to look at"],
      text = L["Crafts by profit, what to do now with the gold you have, cooldowns, what to disenchant or resell, " ..
        "and what your sales really made."],
      target = function() return f.view end },
    { title = L["Narrow the list"],
      text = L["Search, choose which recipes to list and where you sell. Filters opens the rest, and Reset puts " ..
        "them back."],
      target = function() return f.bar end },
    { title = L["The columns"],
      text = L["Click a title to sort by it, and point at it for what it means. Right-click one with gold to " ..
        "switch between one craft and the whole batch."],
      target = function() return f.headers.profit end },
    { title = L["The details"],
      text = L["Click a row and they show here: whether to craft it and why, the best batch, the price to list it " ..
        "at and where to get what it takes."],
      target = function() return f.card end },
    { title = L["Settings"],
      text = L["Prices, selling, columns, the other addons it reads and the minimap button. This tour is on its " ..
        "General page, under Look."],
      target = function() return f.settings end },
  }
end
