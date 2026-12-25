local _, ns = ...
local L = ns.L

-- The tour of the main window: what TiboKit's tour cards (Kit.Tour) say the first time it opens, and again from the
-- settings' Look card. It goes through Crafts, on a real recipe, then through each of the other views, opening it.
-- Texts are read as it starts.
-- License: GPL-3.0-or-later.

-- What a card runs first: opens view `key` (ns.ShowView), its first row selected with `select`.
local function View(key, select)
  return function() ns.ShowView(key, select) end
end

-- The cards for window `f`, in order (Kit.Tour's fields).
function ns.TourSteps(f)
  -- Where the list is: from the control line down, left of the details; and its columns' titles, at its top.
  local list = f.tourList or CreateFrame("Frame", nil, f)
  local titles = f.tourTitles or CreateFrame("Frame", nil, f)
  f.tourList, f.tourTitles = list, titles
  list:SetPoint("TOPLEFT", f.bar, "BOTTOMLEFT", 0, -6)
  list:SetPoint("BOTTOMRIGHT", f.card, "BOTTOMLEFT", -8, 0)
  titles:SetPoint("TOPLEFT", list)
  titles:SetPoint("TOPRIGHT", list)
  titles:SetHeight(20)
  local function List() return list end
  local function Details() return f.card end

  local cards = {
    { title = L["Welcome to TiboCraftProfit"],
      text = L["Your professions' recipes, priced at today's auctions: what pays most is on top. Click one to see " ..
        "whether to make it."],
      show = View("crafts"),
      target = List,
      task = L["click a recipe."],
      state = function() return f.detailTitle:IsShown() and f.detailTitle:GetText() end },
    { title = L["Is it worth making?"],
      text = L["The answer first: Craft it, With care or Don't craft it, and why. Then what you make, what you'd get " ..
        "if it doesn't sell, the price to list it at and where to get each material."],
      show = View("crafts", true),
      target = Details },
    { title = L["What the columns say"],
      text = L["Profit already has the auction house's cut off. Stock: how many days it would take to sell. Conf, 0 " ..
        "to 10: how far to trust the profit. Click a title to sort by it, or point at it for what it means."],
      show = View("crafts"),
      target = function() return titles end },
    { title = L["How many to make"],
      text = L["A number of crafts, the gold you want to spend or to earn, or Best batch: it stops where the next " ..
        "one's materials get too dear, or where you'd have more than sells."],
      show = View("crafts"),
      target = function() return f.batchDropdown end },
    { title = L["Where you sell"],
      text = L["At the auction house, to a vendor, or to whichever pays more. Safe counts on the auction house only " ..
        "for what sells fast, at no more than its usual price."],
      show = View("crafts"),
      target = function() return f.sellDropdown end },
    { title = L["Buy the materials"],
      text = L["Makes an Auctionator list with what the batch needs, less what you already have. Search it at the " ..
        "auction house and buy."],
      show = View("crafts", true),
      target = function() return f.shopping end },
    { title = L["Prices you can trust"],
      text = L["With the auction house open, this reads every auction of the materials, so a batch costs what all of " ..
        "it costs, not what the cheapest one does."],
      show = View("crafts"),
      target = function() return f.scanButton end },
    { title = L["More ways to make gold"],
      text = L["Crafts is only one of the views. The next cards open the others one by one."],
      target = function() return f.view end,
      task = L["pick another view here."],
      state = function() return f.view.text:GetText() end },
    { title = L["What to do"],
      text = L["If you only look at one view, this one. Your plan is on top: what to do now with the gold you have, " ..
        "from crafts, gear to disenchant, things to resell and what's in your bags."],
      show = View("advice"),
      target = List },
    { title = L["Step by step"],
      text = L["Each row of the plan has its steps in order: what to buy, make, mail, disenchant and sell, and with " ..
        "which of your characters."],
      show = View("advice", true),
      target = Details },
    { title = L["How much to risk"],
      text = L["Safest counts on low prices and small batches; Most profit, on high ones and big batches. At its " ..
        "sides: whether your other characters help, and the most to spend."],
      show = View("advice"),
      target = function() return f.adviceGoalDropdown end },
    { title = L["Cooldowns"],
      text = L["Transmutes, Mooncloth and the like, by what they make a day. In gold, the ones to make: of those that " ..
        "share a cooldown, only the best."],
      show = View("cooldowns"),
      target = List },
  }
  local function Add(card) cards[#cards + 1] = card end
  if ns.OffersView("disenchant") then
    Add({ title = L["Disenchant (crafted)"],
      text = L["The same crafts, but disenchanted, their dust and essences sold: at times it makes more than the " ..
        "item. The details say which of your characters can."],
      show = View("disenchant"),
      target = List })
  end
  if ns.OffersView("deals") then
    Add({ title = L["Disenchant from the AH"],
      text = L["Gear on sale for less than its materials are worth. Click one with the auction house open to search " ..
        "for it."],
      show = View("deals"),
      target = List })
  end
  Add({ title = L["Resell"],
    text = L["Recipes a vendor sells for less than the auction house asks: who has them, where, and what you make on " ..
      "each. Show on the map takes you to the vendor."],
    show = View("resell"),
    target = List })
  if f.jobsTask and ns.OffersView("flow") then
    Add({ title = L["Your jobs"],
      text = L["Add to jobs, in a recipe's details, brings it here with all that's left to do: buy, craft, mail and " ..
        "sell. What you craft and disenchant is ticked off by itself."],
      show = View("flow"),
      target = function() return f.jobsTask:IsVisible() and list or nil end })
  end
  if ns.OffersView("flow") then
    Add({ title = L["What you really made"],
      text = L["Also in Flow: for each item, what it cost you, what it sold for and the lowest price that gets your " ..
        "gold back. It needs Journalator, which notes what you buy and sell."],
      show = View("flow"),
      target = function() return f.flowShowDropdown end })
  end
  Add({ title = L["Settings"],
    text = L["Which columns to show, which addons give the prices and what counts as already yours. The tour is in " ..
      "General, Look, to see it again."],
    show = View("crafts"),
    target = function() return f.settings end })
  return cards
end
