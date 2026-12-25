local _, ns = ...
local L = ns.L

-- The tour of the main window: what TiboKit's tour cards (Kit.Tour) say the first time it opens, and again from the
-- settings' Look card. Texts are read as it starts.
-- License: GPL-3.0-or-later.

-- The cards for window `f`, in order (Kit.Tour's fields).
function ns.TourSteps(f)
  -- Where the list is: from the control line down, left of the details.
  local list = f.tourList or CreateFrame("Frame", nil, f)
  f.tourList = list
  list:SetPoint("TOPLEFT", f.bar, "BOTTOMLEFT", 0, -6)
  list:SetPoint("BOTTOMRIGHT", f.card, "BOTTOMLEFT", -8, 0)
  return {
    { title = L["Welcome to TiboCraftProfit"],
      text = L["What you can make gold with: what each line costs, what it sells for and what is left."],
      target = function() return list end,
      task = L["click a line."],
      state = function() return f.detailTitle:IsShown() and f.detailTitle:GetText() end },
    { title = L["The details"],
      text = L["Whether it pays and why, the best batch and the price to list it at."],
      target = function() return f.card end },
    { title = L["What to look at"],
      text = L["What to do now with your gold, crafts, cooldowns, disenchanting, reselling and your sales."],
      target = function() return f.view end,
      task = L["pick another view here."],
      state = function() return f.view.text:GetText() end },
    { title = L["A shorter list"],
      text = L["Search, or choose what to list and where you sell. Filters has the rest."],
      target = function() return f.bar end },
    { title = L["Settings"],
      text = L["Prices, columns and the addons it reads. General, Look, has this tour again."],
      target = function() return f.settings end },
  }
end
