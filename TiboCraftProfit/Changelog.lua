local addonName, ns = ...

-- "What's new" popup, shown once after an update. Add an entry at the top for each release.
-- TiboCraftProfitDB.changelogSeen is the newest version the player has been shown; a fresh install
-- skips the popup and just records it.

ns.Changelog = {
  { "0.3.5", {
    "Profit is now called TiboCraftProfit. Its commands are /tcp and /tibocraftprofit; /prof and /profit no " ..
      "longer work. The Auctionator shopping lists it makes are now named \"TiboCraftProfit: <recipe>\". " ..
      "Profit's saved data (favorites, settings, recordings) is only read once copied to the new name, which " ..
      "tools/migrate-saved-variables.sh in the source repository does with the game closed; otherwise " ..
      "TiboCraftProfit starts afresh: open each profession window once again.",
    "TiboCraftProfit now needs TiboKit, which draws the windows of every Tibo addon: install it along with " ..
      "Auctionator. Every TiboCraftProfit window has its look (not tested in game).",
    "Upgrades tab, with Forever Leveling BiS: every way to upgrade each of your characters' gear, bought on the " ..
      "auction house today or crafted by one of your characters, with its gain, its gain as a share of what it " ..
      "replaces, and its gain per gold. Each character is scored when it logs in. Filters for the character, " ..
      "the slot, the most gold, recipes you can learn now, the best per slot, the cheaper way and lighter armor. " ..
      "An item with random suffixes gets a row for each suffix, with its own gain and price.",
    "Disenchant tab: every craft priced as if you disenchanted it and sold the materials (Sell: AH, or Safe " ..
      "with AHledger), in place of the Crafts tab's Disenchant column. Its Enchanting column says whether the " ..
      "item binds on pickup or on equip, in green when one of your characters can disenchant it. One result " ..
      "only keeps the crafts that always give the same material. Disenchant from AH lists what each item " ..
      "gives, in green what your SkillUp Forever Enchanting route still needs. Not tested in game.",
    "Flow tab: what each sale really made, first in, first out. TiboCraftProfit logs your crafts and " ..
      "disenchants, and Journalator your purchases and sales, so materials bought, crafted, mailed to an " ..
      "enchanter, disenchanted and sold as dust show the profit of the whole chain. Not tested in game.",
    "With AHledger: a Stock column (days for what's listed, plus your batch, to sell), the usual price in " ..
      "recipe details, a red ^ on a price well above it, and Sell: Safe, which counts the auction house only " ..
      "for items that sell fast, at no more than their usual price, and the vendor otherwise, so sorting by " ..
      "Profit ranks low-risk crafts.",
    "Batches: the list's money is for a batch, set as a number of crafts, gold to spend, gold to earn or Best " ..
      "batch; right-click a money column's title for one craft instead. New Gold/h, Time, % (profit over " ..
      "cost) and Crafts columns. A red ! means fewer materials were listed than the batch needs.",
    "Best batch: where to stop buying, at the first of a material's price jump, a thinning margin, your gold, " ..
      "the materials listed and, with AHledger, what sells in a few days. Recipe details show the batch sizes " ..
      "and which limit stopped it.",
    "Market depth: TiboCraftProfit keeps every auction it sees of each material and prices a batch cheapest " ..
      "first, so one cheap listing doesn't set the price of a whole batch. Scan materials, with the auction " ..
      "house open, searches each material of the listed recipes.",
    "Craft materials: Cheapest makes a material yourself when that's cheaper, Best gold/h only when that pays " ..
      "more per hour, Fastest buys everything.",
    "Shopping list, in a recipe's details: fills Auctionator's list with the batch's auction materials, less " ..
      "what you and your other characters hold, with what you can make broken down when that's cheaper. " ..
      "Vendor materials go to chat, and the crafted item is searched too, to refresh its price.",
    "Recipe details open with the batch's profit, then whether it will sell: a Confidence score from 0 to 10 " ..
      "(also a Conf column), a suggested price, how long to post for, what you get back if it doesn't sell, " ..
      "and a warning when a price is from a previous day. With Journalator, your last sale and return and what " ..
      "you paid for each material. Also the materials made along the way, and how many crafts pay back a " ..
      "trainer's fee.",
    "Filters: Known by my characters (your other characters' recipes, each added when it logs in), Known + " ..
      "available (what you can learn now from a trainer or a pattern on sale) in place of Known + trainable, " ..
      "and Profitable only, Skill-ups only and Confident only. The Skill column names where a pattern comes " ..
      "from, with a book when a trainer can teach it now and a coin when its pattern is on the auction house. " ..
      "The window keeps its filters, sort and batch for each character.",
    "With SkillUp Forever: the trainer levels, fees and pattern sources TiboCraftProfit hasn't recorded, and " ..
      "/tcp path, which levels Enchanting and another profession together, disenchanting your crafts once " ..
      "Enchanting can. Not tested in game.",
    "The Professions window shows how many crafts Create All makes and how long they take.",
    "Until Auctionator has scanned and your professions are read, the window says which step is missing. " ..
      "Point at a column's title or a dropdown for what it means. Not tested in game.",
    "Settings: a panel beside the window, on its right, or on its left when the screen has no room there; " ..
      "with room on neither side, the window moves over for it. Open " ..
      "it with Settings at the top of the window, /tcp config or a right-click on the minimap button. Its pages " ..
      "are Prices (Best batch's limits, your Master Chef and Bartering ranks, what shopping lists leave out), " ..
      "Selling (AHledger's Stock colors and prices), Layout (which columns, details and filters show) and " ..
      "General (tooltips, the minimap button, the window's size, a switch for each optional addon); point at " ..
      "a setting for what it does. Left open, it opens again with the window. Not tested in game.",
    "The window's filters sit on labelled lines above the list: Recipes and Batch, or Upgrades and Only on the " ..
      "Upgrades tab. Scan materials is on the Batch line. Reset, after the filters, sets back the ones that " ..
      "narrow the list. You pick a filter's choice in the window; the Layout page of Settings shows or hides " ..
      "it (Craft materials starts hidden). Not tested in game.",
    "Every Tibo window fits the screen and opens where you left it. /tibo scale 70-150, or Window size on the " ..
      "General page of Settings, sets how big they are all drawn; a window shrinks further when the screen has " ..
      "no room for it. Not tested in game.",
    "Rested XP: /tcp rested opens TiboKit's /tibo rested, every character's rested XP and when it's full, " ..
      "counting your Well Rested rank.",
    "The minimap button is now drawn by TiboKit, like the other Tibo addons' buttons, and keeps its place. " ..
      "TiboCraftProfit no longer uses LibDBIcon, so minimap button collectors no longer gather it.",
    "Updated for client build 70959 and its November hotfixes: tailoring bags take one more bolt, campsite " ..
      "recipes turn grey sooner, and crafted bind on pickup armor sells to vendors for about half. Vendor " ..
      "prices and the materials of recipes you know come from the game when they differ from the data. Any " ..
      "enchanter can disenchant anything in WoW Forever, so Disenchant from AH no longer leaves out gear above " ..
      "your skill, and three brackets of gear give Forever's own disenchant results.",
  } },
  { "0.3.4", {
    "Craft costs in item tooltips: any item a profession makes shows what it costs to craft, from the " ..
      "cheapest recipe you know, or the cheapest of any (marked \"not known\") if you know none. " ..
      "Hold Shift for the reagents and the profit from selling it on the auction house. " ..
      "/tcp tooltip turns this off along with disenchant values.",
  } },
  { "0.3.3", {
    "Where to learn recipes: recipe details now say where a recipe or its pattern drops, which vendor " ..
      "sells it, or which quest gives it, from Zockify's WoW Forever recipe database.",
    "About 250 recipes Profit could only guess were taught by trainers are now confirmed, most with " ..
      "the skill needed to learn them, and recipes that come from drops or quests are no longer listed " ..
      "as trainable.",
    "Updated for client build 70888 and the November hotfixes: Minor Arcane Elixir and Iron Grenade " ..
      "sell for less, Coarse Grinding Stone gives skill-ups to 90, and Tanning Rack is learned at 125.",
  } },
  { "0.3.2", {
    "Updated for the live release of WoW Forever (build 70790): recipe skill levels and colors, " ..
      "tools and items now match the live game.",
    "The minimap button now uses the standard LibDBIcon library, so minimap button collectors " ..
      "(and the addon compartment, where there is one) can tidy it away like other addons' buttons. " ..
      "It keeps its place on the minimap.",
  } },
  { "0.3.1", {
    "Vendor flips: a new \"Sell\" choice next to the profession filter. \"Sell: Vendor\" ranks crafts by " ..
      "what a vendor pays for them instead of the auction house, and \"Sell: Highest\" uses whichever pays " ..
      "more, marking prices from a vendor with \"(vendor)\".",
    "Materials you can make yourself are priced at their crafting cost when that's cheaper than buying " ..
      "them, e.g. Bolts of Woolen Cloth from Wool Cloth. Recipe details show what they're crafted from.",
    "Favorites: point at a recipe and click the star on its left (or right-click the recipe), then pick " ..
      "\"Favorites\" in the filter to see just those. Favorites are saved per character.",
  } },
  { "0.3.0", {
    "Disenchanting! Item tooltips show the estimated disenchant value of weapons and armor, based on " ..
      "Auctionator prices for the materials. Hold Shift to see each material with its chance and price. " ..
      "Turn it off with /tcp tooltip.",
    "Enchanters get a \"Disenchant from AH\" choice in the filter: gear on the auction house worth more " ..
      "disenchanted than it costs, from your last Auctionator scan, leaving out items above your " ..
      "Enchanting skill. Click an item with the auction house open to search for it.",
    "New Disenchant column: the profit from crafting an item to disenchant instead of selling it.",
    "Recipe details list what crafted gear disenchants into, and say when disenchanting beats selling.",
    "TiboCraftProfit records what your disenchants give. If one gives something it didn't expect, it asks " ..
      "you to share your /tcp export so the data can be fixed. /tcp testdisenchant shows that popup " ..
      "after your next disenchant, to try it.",
    "The Profit column fits its numbers, leaving more room for recipe names, and its header no longer " ..
      "runs into the next one.",
    "/tcp debug opens a window you can copy from, and includes the addon version.",
    "More vendor items recorded, including several fish and patterns. Data updated for client build 70245.",
  } },
  { "0.2.3", {
    "New \"Known + trainable\" filter: recipes you know plus ones a trainer teaches at your skill, " ..
      "leaving out recipes only learned from patterns.",
    "This window: what's new in each update. Reopen it with /tcp changelog.",
    "Trainer skill levels for 32 Blacksmithing and 12 Mining recipes.",
    "A few more vendor items (Thunder Ale, Rhapsody Malt and some patterns) are priced at the vendor.",
  } },
  { "0.2.2", {
    "/tcp debug shows which game features TiboCraftProfit can use on your client; include it in bug reports.",
    "Recipe and item data updated for client build 70170.",
  } },
  { "0.2.1", {
    "Trainer skill levels for 25 Tailoring recipes, from a player's recordings.",
  } },
  { "0.2.0", {
    "Dropdowns for the filter and profession, with a \"Main professions\" choice.",
    "The window opens on Known only, with the Profit column first.",
    "The Skill column shows whether a recipe comes from a trainer, a pattern or both.",
    "Prices use gold, silver and copper icons.",
  } },
}

local window

local function Text(entries)
  local lines = {}
  for _, entry in ipairs(entries) do
    if #lines > 0 then table.insert(lines, " ") end
    table.insert(lines, "|cffffd100Version " .. entry[1] .. "|r")
    for _, change in ipairs(entry[2]) do table.insert(lines, "- " .. change) end
  end
  return table.concat(lines, "\n")
end

local function Create()
  local f = ns.Window("TiboCraftProfitChangelogWindow", 420, 300 + ns.BAND_HEIGHT - 26, "TiboCraftProfit: what's new", "DIALOG")
  local scroll = TiboKit.Scroll(f, 60)
  scroll:SetPoint("TOPLEFT", 14, -(ns.BAND_HEIGHT + 6))
  scroll:SetPoint("BOTTOMRIGHT", -24, 44)
  scroll.content:SetWidth(370)
  f.text = TiboKit.Text(scroll.content, "GameFontHighlight")
  f.text:SetPoint("TOPLEFT")
  f.text:SetWidth(370)
  f.text:SetJustifyH("LEFT")
  f.text:SetSpacing(3)
  f.scroll = scroll

  local close = TiboKit.FlatButton(f, 100, "Got it", function() f:Hide() end, "primary")
  close:SetHeight(22)
  close:SetPoint("BOTTOM", 0, 14)
  window = f
end

-- Show the given entries (default: all of them).
function ns.ShowChangelog(entries)
  if not window then Create() end
  window.text:SetText(Text(entries or ns.Changelog))
  window.scroll:Fit(window.text:GetStringHeight() + 4)
  window:Show()
  TiboCraftProfitDB.changelogSeen = ns.Changelog[1][1]
end

local frame = CreateFrame("Frame")
frame:RegisterEvent("PLAYER_LOGIN")
frame:SetScript("OnEvent", function()
  local seen = TiboCraftProfitDB.changelogSeen
  if ns.FreshInstall then
    TiboCraftProfitDB.changelogSeen = ns.Changelog[1][1]
    C_Timer.After(3, function()
      print("TiboCraftProfit: type /tcp or click the coin on the minimap. The window says how to start.")
    end)
    return
  end
  -- Entries newer than the last one shown; players from before the popup existed get the newest.
  local unseen = {}
  for _, entry in ipairs(ns.Changelog) do
    if entry[1] == seen then break end
    table.insert(unseen, entry)
  end
  if not seen then unseen = { ns.Changelog[1] } end
  if #unseen > 0 then
    C_Timer.After(3, function() ns.ShowChangelog(unseen) end) -- after the login screen settles
  end
end)
