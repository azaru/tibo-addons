local addonName, ns = ...

-- "What's new" popup, shown once after an update. Add an entry at the top for each release, and its Spanish to
-- ns.ChangelogSpanish: [version] = { note, ... }, a note for each English one, in the same order. A note is too long
-- to be its own key in Locale.lua, so a version's Spanish is kept whole, beside it; read in Spanish (ns.Spanish, the
-- language chosen, else the client's), and the English where a version has none.
-- TiboCraftProfitDB.changelogSeen is the newest version the player has been shown; a fresh install
-- skips the popup and just records it.
-- License: GPL-3.0-or-later.
local L = ns.L

ns.Changelog = {
  { "0.3.5", {
    "TiboCraftProfit is based on Profit, by seth, and is now an addon of its own. Its commands are /tcp and " ..
      "/tibocraftprofit, not /prof or /profit. The Auctionator shopping list it makes is named " ..
      "\"TiboCraftProfit\". It doesn't read Profit's saved data (favorites, settings, recordings): open " ..
      "each profession window once again.",
    "TiboCraftProfit now needs TiboKit, which draws the windows of every Tibo addon: install it. Every " ..
      "TiboCraftProfit window has its look.",
    "A tour: the first time the window opens, its cards take you through a recipe, from whether to make it to buying " ..
      "its materials, and then through every view, and some ask you to try it. It goes on where you left it until you finish or skip it. The settings' General page, Look, shows it " ..
      "again. Not tested in game.",
    "What to do, a view of the window: on top, your plan: what to do now, all of it, with the gold you have and " ..
      "without selling more of a thing than people buy, and what it leaves in all; under it, what else pays: crafts to " ..
      "sell or to disenchant (each at its best batch and the better of the two), gear to buy and disenchant, and " ..
      "vendor recipes to resell. Its details say every step: what to buy, make, mail, disenchant and sell, " ..
      "character by character. With all your characters, one makes the materials of another's craft. Dust, essences and " ..
      "shards are got by disenchanting gear, bought or made, when that's cheaper. A batch is never more than a " ..
      "part of what sells in a day, and a recipe to resell counts by how often you saw its vendor have it. Choose this " ..
      "character or all of yours, the most to spend and the goal (safest counts on low prices, small batches and little gold in each " ..
      "item; balanced and most profit on more, but never on what loses gold on average); and in Filters, which kinds to list and the limits: the least gold an hour (your time counts), " ..
      "the longest time, the least profit (on average, or in %, which cuts a batch to what still makes it) and the least Confidence.",
    "What to do also looks for gold outside your professions: recipes worth learning (from a trainer, a vendor or the " ..
      "auction house, when the first batch pays for them), auctions far under the next one and the usual price to list " ..
      "again, auctions under what a vendor pays, bids worth making, vendor goods worth more at the auction house, essences to turn into " ..
      "greater or lesser ones, what your bags hold, and the zones that paid you best (it counts what you loot, from " ..
      "now on). It never asks for more gold than you have; Most to spend can be half or a quarter of it. Under the best one, " ..
      "what would pay every day if you raised a profession or got a recipe that isn't sold for gold; and over the rest, how many your limits leave out. What can't be " ..
      "counted on comes last, under Doubtful and why: no sales data, a vendor you never saw with it, something listed here at over 3 times what " ..
      "it sells for over the region (with TradeSkillMaster), a craft that pays today and hardly ever did " ..
      "(the details say on how many of the days you scanned it would have paid). A recipe to learn or a " ..
      "profession to raise is only for a character with the level and specialization it takes: log in once on each. The cross at a " ..
      "row's end hides it; the Hidden button over the list shows what you hid, to have it back. The auctions to list again need a full scan from the last 6 hours.",
    "Jobs: what you set out to make, in View: Flow, which opens on them. Add to jobs, in the details of a recipe or of a " ..
      "What to do row, and Add the plan, for all of it at once: they stay as they are whatever you spend. By task puts " ..
      "together what every job needs: what is left to buy, less what you hold, then each character's crafts, the mail, " ..
      "the disenchants and the sales. By job shows each one with its steps, to change how many it makes, finish it or " ..
      "delete it. One Shopping list has what they all miss, less what you hold or have in the mail, what you just bought " ..
      "included; Copy list gives it as a line to paste into AHledger. What to do leaves out what your jobs have, sets " ..
      "aside the gold they are to spend and counts what they are to sell. Crafts and disenchants count by themselves, on any of your " ..
      "characters; mails are marked by hand. With Journalator, sales count too when you open their mail: what you made " ..
      "says how many to list, at what price each beside the one planned, and from which one you don't lose, what is on the auction house, " ..
      "what sold and when its mail arrives (once you open the auction house's Auctions tab), what came back and when to open the mail to know; and each job says what it has really made so far, by what its materials cost you, beside what was expected. " ..
      "What Flow showed before is in Show, under Results. Not tested in game.",
    "Watch list, a button of What to do: an Auctionator list with the materials of what your characters craft, each with " ..
      "the most to pay for it so that a recipe pays. Search it whenever you are at the auction house: only those cheap " ..
      "enough come out, and What to do then counts on the new prices. Not tested in game.",
    "Whether today is a good time to buy or to sell an item, in its tooltip and, as Timing, in a recipe's details, for " ..
      "what it makes and for each material: a scale of five, by its price today against that of the last 14 days, and how " ..
      "often that was right in three weeks of one player's scans. A recipe worth crafting also says when today is a good day " ..
      "for it, its materials cheap and its item dear, or when to wait, its materials dear; and, for what is very cheap " ..
      "today, a price to list it at if you can wait. It needs AHledger, the item seen in a scan today and at least 5 days scanned before. Not tested in game.",
    "Disenchant (crafted), a view of the window: every craft priced as if you disenchanted it and sold the " ..
      "materials (Sell: AH, or Safe with AHledger), in place of Crafts' Disenchant column. Its Enchanting column " ..
      "says whether the item binds on pickup or on equip, in green when one of your characters can disenchant " ..
      "it. One result only keeps the crafts that always give the same material. Disenchant from the AH lists what " ..
      "each item gives, in green what your SkillUp Forever Enchanting route still needs.",
    "Flow view: what you hold and what each sale really made, first in, first out. TiboCraftProfit logs your " ..
      "crafts and disenchants, and Journalator your purchases, sales, deposits and returns, so materials bought, " ..
      "crafted, mailed to an enchanter, disenchanted and sold as dust carry the cost of the whole chain. One row " ..
      "per item: how many you have, what one cost you on average, what one sells for today and the margin that " ..
      "leaves, the lowest price to list it at not to lose, the price of the last one sold and of the last one that " ..
      "came back unsold, and how many sold in the period with their profit. The status bar sums up your stock at " ..
      "cost and at today's price, and the period's sales, profit and net. Pick all time or the last 7 or 30 days. " ..
      "Right-click an item to take it out of the flow (gear you wear), one after another. Select one for all of it " ..
      "spelled out, by where it came from, or to write off stock that left without a sale (it asks how many, and " ..
      "Undo takes it back). Results: not in the flow lists what you bought or sold that it leaves out, and what you " ..
      "took out: right-click one there to put it back in. A right-click on Profit's title shows it for each one " ..
      "sold instead of all of them.",
    "More professions: a rogue's Poisons, those that can be sold (Blinding Powder), and the camp items of Fishing, " ..
      "Herbalism and Skinning.",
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
      "The details then name the vendor materials, and the crafted item is searched too, to refresh its price.",
    "Recipe details open with the batch's figures (profit, materials, sale, gold per hour, what you'd make if it " ..
      "doesn't sell) and a Confidence score from 0 to 10 (also a Conf column), then the materials and whether it " ..
      "will sell: a suggested price, how long to post for, what you get back if it doesn't sell, " ..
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
      "Enchanting can.",
    "The Professions window shows how many crafts Create All makes and how long they take.",
    "Until Auctionator has scanned and your professions are read, the window says which step is missing. " ..
      "Point at a column's title or a dropdown for what it means.",
    "Settings: a panel beside the window, on its right, or on its left when the screen has no room there; " ..
      "with room on neither side, the window moves over for it. Open " ..
      "it with Settings at the top of the window, /tcp config or a right-click on the minimap button. Its pages " ..
      "are Filters (the window's view's), Prices (Craft materials, Best batch's limits, what shopping lists leave " ..
      "out), " ..
      "Selling (AHledger's Stock colors and prices), Layout (which columns and details show) and General " ..
      "(tooltips, the minimap button, a switch for each optional addon, and TiboKit's Look: the size and theme " ..
      "of every Tibo window); point at a setting for what it does. Left open, it opens again with the window.",
    "One line above the list has the search, which recipes it lists, the profession, Batch, Sell and Scan " ..
      "materials, at the same place in every view. The view's other filters (Profitable only, Skill-ups only, " ..
      "Confident only, One result only) are on the Filters page of Settings, which the line's Filters " ..
      "button opens: its number is how many of them you've changed, and pointing at it names them. Reset, shown " ..
      "only then, sets back every filter of the view. The recipe's name is the list's first column, and Cost, Sells " ..
      "for and Time start hidden: the details give them, and Layout in Settings shows them.",
    "Every Tibo window fits the screen and opens where you left it. /tibo scale 70-150, or Window size on the " ..
      "General page of Settings, sets how big they are all drawn; a window shrinks further when the screen has " ..
      "no room for it.",
    "The minimap button is now drawn by TiboKit, like the other Tibo addons' buttons, and keeps its place. " ..
      "TiboCraftProfit no longer uses LibDBIcon, so minimap button collectors no longer gather it. The game's " ..
      "addon menu, by the minimap, opens the window too.",
    "Updated for client build 70959 and its November hotfixes: tailoring bags take one more bolt, campsite " ..
      "recipes turn grey sooner, and crafted bind on pickup armor sells to vendors for about half. Vendor " ..
      "prices and the materials of recipes you know come from the game when they differ from the data. Any " ..
      "enchanter can disenchant anything in WoW Forever, so Disenchant from the AH no longer leaves out gear above " ..
      "your skill, and three brackets of gear give Forever's own disenchant results.",
    "Auctionator is now optional: TiboCraftProfit needs TiboKit and TiboHub, which reads Auctionator, AHledger " ..
      "and Journalator for it. Without an auction price addon it still lists your recipes, without prices, and " ..
      "the window says one is needed.",
    "/tcp path works on a client in another language than English: SkillUp Forever's professions are told " ..
      "apart by their skill line, not their name.",
    "When SkillUp Forever's routes or recipes change, TiboCraftProfit reads its trainer levels and pattern " ..
      "sources again, and an open /tcp path window is drawn again.",
    "With Journalator and Auctionator, your last sale and return in recipe details follow a new sale or posting " ..
      "at once, not a minute later.",
    "Your professions are read on a client in Spanish too, so what needs them works there: your recipes, your " ..
      "skill, the trainer levels it records, and Disenchant from the AH, which needs Enchanting.",
    "Your Master Chef and Bartering ranks (Legacy perks) are read from the character you play, not set in " ..
      "Settings: Master Chef's extra items count in Cooking's profit, and Bartering's discount in vendor prices.",
    "Resell, a new view of the window: recipes a vendor sells for gold that the auction house " ..
      "asks at least 1 gold more for, after the cut, seen there in the last 7 days, with today's price beside the " ..
      "usual one: the middle of AHledger's sales when it has them, else of each day's lowest price Auctionator saw. " ..
      "Recipes whose vendors want a reputation your character doesn't have are left out and counted. Select one for " ..
      "every vendor that sells it, with its zone and coordinates (from QuestieDB, if installed) and what it had when " ..
      "you last opened its window (a recipe it was sold out of says so), the reputation it needs and yours, how fast " ..
      "it sells (with AHledger) and the deposit a listing loses if it doesn't sell. Show on the map marks the vendor " ..
      "with the game's waypoint. A Listed column can be turned on in Settings, General.",
    "Resell, with Shortest Path Forever (optional): how long each vendor takes to reach from where you " ..
      "are, to sort by, and a route in the quickest order through the vendors of the recipes you tick with a " ..
      "right-click, or all at once with the tick over them.",
    "Resell also with Mapzeroth, when Shortest Path Forever isn't loaded: how long each vendor takes to " ..
      "reach from where you are, and a route through the ones you tick, which Mapzeroth puts in its own quickest " ..
      "order (it measures only from where you are). The details list the vendors and what to buy at each, and its " ..
      "window shows the order; a single vendor's route shows its time, as with Shortest Path Forever.",
    "An alert when the vendor you open sells a recipe worth reselling, across the screen and with a sound, " ..
      "and a green border on it in the vendor's window, with the gold it makes. The others the vendor has few of get " ..
      "a yellow one, with a ? when there's no auction price yet. Settings, General turns each off and " ..
      "has the least profit and the oldest auction price to list, alert of or mark.",
    "Point at an item's icon, in the list or in the details, for its tooltip: on Crafts and Disenchant, the item a " ..
      "recipe makes.",
    "One Auctionator shopping list, \"TiboCraftProfit\", replaced each time, instead of one for each recipe. Settings, " ..
      "Prices, Shopping lists made (or /tcp lists) deletes every one it made, the old ones too, after asking. Your own and other addons' stay.",
    "Epics of item level 61 and up count as 1 Nexus Crystal when disenchanted, as WoW Forever gives, instead of " ..
      "1 to 2, so crafts and auction house deals that only paid with 2 crystals no longer rank at the top.",
    "More disenchant results as WoW Forever gives them: blue weapons and armor of item level 16 to 20 give Greater " ..
      "Magic Essence and Strange Dust instead of a shard (armor's, mostly dust, is a guess: none was recorded), blue " ..
      "gear of 56 and up never gives a Nexus Crystal, and WoW Forever's own epic armor drops of item level 65 and up " ..
      "(from Hyjal Summit or Barrow Deeps; not crafted ones) give a Nexus Crystal and a Malleable Essence of Nature, " ..
      "each most times.",
    "Recipe tooltips, of every profession: where the recipe is had. One a vendor sells for gold names the vendor, " ..
      "where it stands and its price (limited when vendors have few), the reputation it needs, and a red line with " ..
      "the auction house's price when it asks more than the vendor. Others show where they drop, the quest that " ..
      "gives them, or the currency a vendor takes. Hold Shift for every vendor, with its place and what it had on " ..
      "your last visit.",
    "Settings, Prices, Legacy perks: try other Master Chef and Bartering ranks than your character's, to see " ..
      "whether spending the points pays. Off at first; while on, every calculation uses them, Resell " ..
      "and tooltips too, and a Cooking recipe's details say the Master Chef rank is tried.",
    "Other addons can ask TiboCraftProfit, through TiboHub, what an item a recipe makes costs in materials, as " ..
      "TiboCraftProfit prices it: TiboGearRoute's crafted gear costs that when both are installed.",
    "Whether an item sells comes from the market's data, from several sources at once: AHledger's pace on this " ..
      "auction house and TradeSkillMaster's share of auctions that sell across the region (no better than slow for " ..
      "a batch that would take long at its sold a day per auction house). Confidence starts from their mean when " ..
      "they agree and from the lowest when they don't, and a recipe's details show each one. Sell: Safe doesn't " ..
      "count the auction house when another source says the item doesn't sell. Your own auctions that came back no " ..
      "longer lower Confidence or the suggested price: they're only shown. TradeSkillMaster can be switched off in " ..
      "Settings, General.",
    "How fast an item sells comes from AHledger and TradeSkillMaster together: the auctions gone a day from this " ..
      "auction house, cancelled ones too, times the share of auctions that sell over the region. Before, all those gone " ..
      "counted as sold and nearly everything looked fast. Stock, Best batch, What to do, Sell: Safe and Confidence go by " ..
      "it, so they advise less and smaller batches. A ? in Stock: only AHledger says, or the two don't agree, and then " ..
      "the lower counts. Point at a recipe for how it comes out. What's listed is the total the auction house gives: " ..
      "when you search for an item, and in a quick scan that starts by itself after each full scan (keep the auction " ..
      "house open), as a full scan's auctions lack some. Not tested in game.",
    "A profession you unlearn takes its recipes with it: their materials no longer count as crafted by you (Iron " ..
      "Bars after dropping Mining, say), here or for your other characters.",
    "A recipe's details read at a glance: first a verdict (Craft it, With care or Don't craft it, with the " ..
      "confidence out of 10 and its main reason), then the warnings that change it, the batch's profit, what not " ..
      "selling costs, its materials and gold per hour as four figures, the best batch size under them, then short " ..
      "label and value lines for selling it (the price to list at, what you get, how fast it sells, how long to " ..
      "post and the deposit), the materials (for the whole batch now, with how many you hold) and the skill. The " ..
      "other details read the same way. On Flow: whether selling an item at today's price loses (with the price not to go " ..
      "under) or makes a profit, its stock, cost each, today's price and margin, then the last sale and return, the " ..
      "period, where it came from and the latest sales. In Resell: the profit each, the vendor's price, " ..
      "the lowest auction and the usual price, then each vendor with what it had on your last visit and its place " ..
      "under it, then how it sells. In Disenchant from the AH: the profit, the price, the value and the skill, " ..
      "then each material. Every explanation the details gave is still there, under More detail.",
    "The texts follow the language chosen in Settings, General, Look, for every Tibo addon: Automatic (the " ..
      "game's, the default), English or Español, after the reload it offers. Names the game gives, of items and " ..
      "professions, stay in the game's language.",
    "Every TiboCraftProfit window can be resized from its bottom right corner, in width and height, and opens " ..
      "at that size next time; a double click on the corner gives it its first size back. The main window's list " ..
      "gets wider and shows more rows; /tcp path's steps and the what's new text wrap wider.",
    "Prices without Auctionator: an item Auctionator has no price for, or every item without Auctionator, takes " ..
      "its price from TradeSkillMaster (its desktop app's data), else from AHledger. A recipe's details say which " ..
      "prices came from another addon than the first, or from AHledger's bundled data before its first sync, with " ..
      "AHledger's credit line, which Settings, General shows too. Those prices have no date: Confidence counts one " ..
      "as a price two days old, and Disenchant from the AH and Resell, which want a recent one, leave their " ..
      "items out; shopping lists and searches still need Auctionator. An addon switched off in Settings gives no " ..
      "prices either, as its switch's help says.",
    "With SkillUp Forever, where a pattern is learned also comes from What's Training?'s recipe sources, for the " ..
      "recipes SkillUp knows nothing of: their vendors in Resell, the tooltip and the details. That data " ..
      "is loaded the first time it is needed, if What's Training? is loaded.",
    "Recipes with a cooldown (transmutes, Mooncloth and others): never more than one craft in a batch, whatever " ..
      "Batch is set to, and no gold per hour. In the list they have a clock before the name, its tooltip the " ..
      "cooldown, and Gold/h says how often they can be made (1 / 23 h). Their details say it too, and for the " ..
      "transmutes, which share one cooldown, which of those you know pays the most a day of it. As a material, one " ..
      "cast at most in a craft or a batch, the rest bought: a recipe needing 4 Gold Bars counts one transmuted and " ..
      "three bought, and the transmutes share one cooldown, so only one of them is counted. The cooldown is assumed " ..
      "ready; the times come from the game's data.",
    "View, a drop-down at the top of the window, picks what it lists, one activity each: Crafts, Cooldowns, " ..
      "Disenchant (crafted), Disenchant from the AH, Resell and Flow; the two Disenchant ones while disenchanting " ..
      "is shown, the one from the AH for enchanters. Cooldowns is new: " ..
      "only the recipes with a cooldown, one craft each, ranked by profit a day of cooldown; the ones to make " ..
      "together are in gold (the best of the transmutes' shared cooldown and each with a cooldown of its own that " ..
      "pays), with what they make a day in all, and the list is in sections: one per shared cooldown, make one of " ..
      "it, then those with a cooldown of their own, make every one that pays. Disenchant from AH, a choice of the " ..
      "Filter before, is now the view Disenchant from the AH, as before; the Filter keeps only which recipes. A " ..
      "window left on it opens there.",
    "With Syndicator (optional): the materials you and your other characters on this realm and faction hold come " ..
      "from it, kept up to date, instead of what TiboCraftProfit saw at each one's last logout. The settings still " ..
      "say what counts: bags, the bank and other characters; mail, auctions and worn gear don't. DataStore stands " ..
      "in for it only with In the bank off, since it gives no bank count yet, and for your other characters only " ..
      "with DataStore_Characters; otherwise TiboCraftProfit counts as before. Switch it off in Settings, General.",
    "Cooldowns, ready or not: a recipe that makes a material with a cooldown, such as Delicate Arcanite Converter " ..
      "with an Arcanite Bar you transmute, now has the clock too, and its details say which cooldown it needs and " ..
      "the profit without it. The clock is green when the cooldown is ready and red while it isn't; the details and " ..
      "the row's tooltip say how long is left. Open each profession's window once for TiboCraftProfit to read it. " ..
      "While a material's cooldown isn't ready, profits count buying it instead.",
    "The window no longer stops the game while it opens or changes: what it lists is worked out a little in each " ..
      "frame (it says \"Calculating...\" meanwhile), each price is asked for once, and choosing a row or another " ..
      "order calculates nothing again. Journalator's log is read a piece at a time, a few seconds after the window " ..
      "opens: your own purchases and sales show in the details once it's read.",
    "After a visit to a vendor that asks far more than an item's own vendor price, such as the Black Market's for an " ..
      "Arcane Crystal, TiboCraftProfit no longer takes the item as cheap: it counts at the auction house's price, up to what that vendor asks.",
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

ns.ChangelogSpanish = {
  ["0.3.5"] = {
    "TiboCraftProfit se basa en Profit, de seth, y ahora es un addon propio. Sus comandos son /tcp y " ..
      "/tibocraftprofit, no /prof ni /profit. La lista de compras de Auctionator que crea se llama " ..
      "\"TiboCraftProfit\". No lee los datos guardados de Profit (favoritas, ajustes, registros): vuelve a " ..
      "abrir cada ventana de profesión.",
    "TiboCraftProfit necesita ahora TiboKit, que dibuja las ventanas de todos los addons Tibo: instálalo. Todas " ..
      "las ventanas de TiboCraftProfit tienen su aspecto.",
    "Una visita guiada: la primera vez que se abre la ventana, sus tarjetas te llevan por una receta, desde si " ..
      "compensa hacerla hasta comprar sus materiales, y luego por cada vista; algunas te piden probarlo. Sigue donde la dejaste hasta que la terminas o la omites. La página " ..
      "General de los ajustes, en Aspecto, la repite. Sin probar en el juego.",
    "Qué hacer, una vista de la ventana: arriba, tu plan: lo que hacer ahora, todo, con el oro que tienes y sin " ..
      "vender de una cosa más de lo que la gente compra, y lo que deja en total; debajo, lo demás que compensa: " ..
      "fabricaciones para vender o para desencantar (cada una con su mejor lote y lo que más deje de las dos), " ..
      "equipo que comprar y desencantar, y recetas de vendedor que revender. Sus detalles dicen cada paso: qué " ..
      "comprar, hacer, enviar, desencantar y vender, personaje a personaje. Con todos tus personajes, uno hace los " ..
      "materiales de lo que fabrica otro. El polvo, las esencias y los fragmentos se sacan desencantando equipo, " ..
      "comprado o fabricado, cuando sale más barato. Un lote nunca es más que una parte de lo que se vende en un día, y " ..
      "una receta para revender cuenta según las veces que viste que su vendedor la tenía. Elige este personaje o todos los tuyos, el " ..
      "gasto máximo y el objetivo (más segura cuenta con precios bajos, lotes pequeños y poco oro en cada objeto; " ..
      "equilibrado y más beneficio, con más, pero nunca con lo que de media pierde oro); y en Filtros, qué tipos salen y los límites: el mínimo de oro por " ..
      "hora (tu tiempo cuenta), el tiempo máximo, el beneficio mínimo (de media, o en %, que recorta el lote a lo que aún lo deja) y la Confianza mínima.",
    "Qué hacer busca también oro fuera de tus profesiones: recetas que compensa aprender (de un instructor, un " ..
      "vendedor o la casa de subastas, cuando el primer lote ya las paga), subastas muy por debajo de la siguiente y " ..
      "del precio habitual para volver a ponerlas a la venta, subastas por debajo de lo que paga un vendedor, " ..
      "pujas que compensan, artículos de vendedor que valen más en la casa de subastas, esencias que convertir en superiores o inferiores, " ..
      "lo que llevas en las bolsas, y las zonas que más te han rendido (cuenta lo que saqueas, a partir de ahora). " ..
      "Nunca pide más oro del que tienes, y el Gasto máximo puede ser la mitad o un cuarto de él. Debajo de la mejor, " ..
      "lo que te daría oro cada día si subieras una profesión o consiguieras una receta que no se vende por oro; y sobre el resto, cuántas dejan fuera tus límites. Lo que no es " ..
      "de fiar va al final, en Dudoso y con su motivo: sin datos de ventas, un vendedor al que nunca se lo has visto, algo que aquí se anuncia a más " ..
      "del triple de lo que se vende en la región (con TradeSkillMaster), o algo que da dinero hoy y casi nunca antes " ..
      "(los detalles dicen en cuántos de los días que escaneaste lo habría dado). Una receta que " ..
      "aprender o una profesión que subir es solo para un personaje con el nivel y la especialización que piden: entra una vez con cada uno. La cruz al " ..
      "final de una fila la oculta; el botón Ocultas, sobre la lista, muestra lo que ocultaste, para recuperarlo. Las subastas para revender necesitan un escaneo completo de las " ..
      "últimas 6 horas.",
    "Encargos: lo que te propones fabricar, en Vista: Flujo, que se abre con ellos. Añadir a encargos, en los detalles " ..
      "de una receta o de una fila de Qué hacer, y Añadir el plan, para todo a la vez: se quedan como están gastes lo " ..
      "que gastes. Por tarea junta lo que necesitan todos: lo que queda por comprar, menos lo que tienes, y luego las " ..
      "fabricaciones de cada personaje, el correo, los desencantamientos y las ventas. Por encargo muestra cada uno con " ..
      "sus pasos, para cambiar cuántos hace, terminarlo o borrarlo. Una sola Lista de compras tiene lo que les falta a " ..
      "todos, menos lo que tienes o te espera en el correo, también lo que acabas de comprar; Copiar lista la da en una " ..
      "línea para pegarla en AHledger. Qué hacer deja fuera lo que ya está en tus encargos, aparta el oro que les queda " ..
      "por gastar y cuenta lo que van a vender. Las fabricaciones y los desencantamientos se cuentan solos, con cualquiera de tus personajes; los envíos " ..
      "se marcan a mano. Con Journalator, las ventas cuentan también al abrir su correo: lo que fabricaste dice cuántos " ..
      "poner a la venta, a qué precio cada uno junto al previsto, desde cuál no pierdes, lo que está en subasta, lo que " ..
      "se vendió y cuándo llega su correo (al abrir la pestaña Subastas de la casa de subastas), lo que " ..
      "volvió y cuándo abrir el correo para saberlo; y cada " ..
      "encargo dice lo que lleva ganado de verdad, según lo que te costaron sus materiales, junto a lo previsto. Lo que Flujo mostraba antes está en Ver, en Resultados. Sin probar en el juego.",
    "Vigilancia, un botón de Qué hacer: una lista de Auctionator con los materiales de lo que fabrican tus personajes, cada " ..
      "uno con lo máximo que pagar por él para que una receta compense. Búscala siempre que estés en la casa de " ..
      "subastas: solo salen los que están lo bastante baratos, y Qué hacer cuenta entonces con los precios nuevos. Sin probar en el juego.",
    "Si hoy es buen momento para comprar o vender un objeto, en su tooltip y, como Momento, en los detalles de una " ..
      "receta, para lo que fabrica y para cada material: una escala de cinco, según su precio de hoy frente al de los últimos " ..
      "14 días, y cuántas veces acertó en tres semanas de escaneos de un jugador. Una receta que vale la pena también dice si hoy " ..
      "es buen día para fabricarla, con los materiales baratos y el objeto caro, o si es mejor esperar, con los materiales caros; y " ..
      "si está muy barato, a qué precio ponerlo si puedes esperar. Necesita AHledger, haber visto el objeto en un " ..
      "escaneo de hoy y al menos 5 días escaneados antes. Sin probar en el juego.",
    "Desencantar (fabricado), una vista de la ventana: cada fabricación valorada como si la desencantaras y " ..
      "vendieras los materiales (Venta: subasta, o segura con AHledger), en lugar de la columna Desencantar de " ..
      "Fabricaciones. Su columna Encantamiento dice si el objeto se liga al recogerlo o al equiparlo, en verde " ..
      "cuando uno de tus personajes puede desencantarlo. Solo un resultado deja solo las fabricaciones que siempre " ..
      "dan el mismo material. Desencantar de la subasta muestra lo que da cada objeto, en verde lo que aún necesita " ..
      "tu ruta de Encantamiento de SkillUp Forever.",
    "Vista Flujo: lo que tienes y lo que ganó de verdad cada venta, por orden de llegada: lo primero que entra " ..
      "es lo primero que sale. TiboCraftProfit registra tus fabricaciones y desencantamientos, y Journalator tus " ..
      "compras, ventas, depósitos y devoluciones, así que los materiales comprados, fabricados, enviados por correo " ..
      "a un encantador, desencantados y vendidos como polvo llevan el coste de toda la cadena. Una fila por objeto: " ..
      "cuántos tienes, lo que te costó uno de media, por cuánto se vende uno hoy y el margen que deja, el precio más " ..
      "bajo al que ponerlo para no perder, el precio del último vendido y del último que volvió sin venderse, y " ..
      "cuántos se vendieron en el periodo con su beneficio. La barra de estado resume tu stock a su coste y al " ..
      "precio de hoy, y las ventas, el beneficio y el neto del periodo. Elige todo o los últimos 7 o 30 días. " ..
      "Haz clic derecho en un objeto para sacarlo del flujo (equipo que llevas), uno tras otro. Selecciona uno para " ..
      "verlo todo explicado, por su origen, o para dar de baja stock que salió sin venderse (pregunta cuántos, y " ..
      "Deshacer lo anula). Resultados: fuera del flujo lista lo que compraste o vendiste y el flujo deja fuera, y lo que " ..
      "sacaste: haz clic derecho en uno allí para volver a meterlo. Un clic derecho en el título de Beneficio lo " ..
      "muestra por unidad vendida en vez de para todas.",
    "Más profesiones: los Venenos del pícaro que se pueden vender (Polvo cegador), y los objetos de campamento de " ..
      "Pesca, Herboristería y Desuello.",
    "Con AHledger: una columna Stock (los días que tarda en venderse lo que hay en venta más tu lote), el precio " ..
      "habitual en los detalles de la receta, un ^ rojo en un precio muy por encima de él, y Venta: segura, que " ..
      "cuenta la casa de subastas solo para objetos que se venden rápido, a no más de su precio habitual, y el " ..
      "vendedor en los demás, así que ordenar por Beneficio pone delante las fabricaciones de poco riesgo.",
    "Lotes: el dinero de la lista es el de un lote, fijado como un número de fabricaciones, oro a gastar, oro a " ..
      "ganar o Mejor lote; haz clic derecho en el título de una columna de dinero para verlo por fabricación. " ..
      "Nuevas columnas Oro/h, Tiempo, % (beneficio sobre el coste) y Cant. Un ! rojo indica que había en venta " ..
      "menos materiales de los que necesita el lote.",
    "Mejor lote: dónde dejar de comprar, en lo primero que llegue: un salto en el precio de un material, un margen " ..
      "que se estrecha, tu oro, los materiales en venta y, con AHledger, lo que se vende en pocos días. Los " ..
      "detalles de la receta muestran los tamaños de lote y qué límite lo detuvo.",
    "Profundidad del mercado: TiboCraftProfit guarda cada subasta que ve de cada material y valora un lote " ..
      "empezando por la más barata, así que una sola subasta barata no fija el precio de todo un lote. Buscar " ..
      "materiales, con la casa de subastas abierta, busca cada material de las recetas de la lista.",
    "Hacer materiales: Más barato fabrica tú mismo un material cuando sale más barato, Mejor oro/h solo cuando " ..
      "rinde más por hora, Más rápido lo compra todo.",
    "Lista de compras, en los detalles de una receta: llena la lista de Auctionator con los materiales de subasta " ..
      "del lote, menos lo que tienes tú y tus otros personajes, con lo que puedes fabricar desglosado cuando sale " ..
      "más barato. Los detalles dicen entonces los materiales de vendedor, y también se busca el objeto fabricado, para actualizar " ..
      "su precio.",
    "Los detalles de la receta empiezan por las cifras del lote (beneficio, materiales, venta, oro por hora, lo que " ..
      "ganarías si no se vende) y una puntuación de Confianza de 0 a 10 (también una columna Conf.), y siguen con los " ..
      "materiales y si se venderá: un precio sugerido, cuánto tiempo publicarlo, lo que " ..
      "recuperas si no se vende y un aviso cuando un precio es de un día anterior. Con Journalator, tu última venta " ..
      "y devolución y lo que pagaste por cada material. También los materiales fabricados por el camino y cuántas " ..
      "fabricaciones pagan la tarifa de un instructor.",
    "Filtros: De mis personajes (las recetas de tus otros personajes, cada uno añadido al conectarse), " ..
      "Disponibles (lo que puedes aprender ya de un instructor o de una receta a la venta) en lugar de Conocidas + " ..
      "entrenables, y Solo rentables, Solo suben habilidad y Solo fiables. La columna Habilidad dice de dónde viene " ..
      "una receta, con un libro cuando un instructor puede enseñártela ya y una moneda cuando su receta está en la " ..
      "casa de subastas. La ventana guarda sus filtros, su orden y su lote para cada personaje.",
    "Con SkillUp Forever: los niveles y tarifas de instructor y el origen de las recetas que TiboCraftProfit no ha " ..
      "registrado, y /tcp path, que sube Encantamiento y otra profesión a la vez, desencantando tus fabricaciones " ..
      "en cuanto Encantamiento puede.",
    "La ventana de profesiones muestra cuántas fabricaciones hace Crear todo y cuánto tardan.",
    "Hasta que Auctionator haya escaneado y se hayan leído tus profesiones, la ventana dice qué paso falta. Señala " ..
      "el título de una columna o un desplegable para ver qué significa.",
    "Ajustes: un panel junto a la ventana, a su derecha, o a su izquierda cuando no hay sitio en la pantalla; sin " ..
      "sitio a ningún lado, la ventana se aparta para él. Ábrelo con Ajustes, arriba en la ventana, /tcp config o " ..
      "un clic derecho en el botón del minimapa. Sus páginas son Filtros (los de la vista de la " ..
      "ventana), Precios (Hacer materiales, los límites de Mejor lote, lo que dejan fuera las listas de " ..
      "compras), Venta (los colores de Stock y los " ..
      "precios de AHledger), Diseño (qué columnas y detalles se ven) y General (tooltips, el botón del minimapa, " ..
      "un interruptor para cada addon opcional, y el Aspecto de TiboKit: el tamaño y el tema de todas las " ..
      "ventanas Tibo); señala un ajuste para ver qué hace. Si lo dejas abierto, se vuelve a abrir con la ventana.",
    "Una línea sobre la lista tiene la búsqueda, qué recetas muestra, la profesión, Lote, Venta y Buscar " ..
      "materiales, en el mismo sitio en todas las vistas. Los demás filtros de la vista (Solo rentables, Solo " ..
      "suben habilidad, Solo fiables, Solo un resultado) están en la página Filtros de " ..
      "Ajustes, que abre el botón Filtros de la línea: su número es cuántos has cambiado, y al señalarlo los nombra. " ..
      "Limpiar, que solo sale cuando has cambiado alguno, devuelve todos los filtros de la vista a su estado " ..
      "inicial. El nombre de la receta es la primera columna de la lista, y Coste, Venta y Tiempo empiezan ocultas: " ..
      "las dan los detalles, y Diseño, en Ajustes, las muestra.",
    "Todas las ventanas Tibo caben en la pantalla y se abren donde las dejaste. /tibo scale 70-150, o Tamaño de " ..
      "ventana en la página General de Ajustes, fija el tamaño al que se dibujan todas; una ventana se encoge más " ..
      "cuando no cabe en la pantalla.",
    "El botón del minimapa lo dibuja ahora TiboKit, como los botones de los demás addons Tibo, y conserva su sitio. " ..
      "TiboCraftProfit ya no usa LibDBIcon, así que los recolectores de botones del minimapa ya no lo recogen. El " ..
      "menú de addons del juego, junto al minimapa, también abre la ventana.",
    "Actualizado para la versión 70959 del cliente y sus correcciones de noviembre: las bolsas de sastrería llevan " ..
      "un rollo más, las recetas de campamento se vuelven grises antes y la armadura fabricada que se liga al " ..
      "recogerla se vende a los vendedores por la mitad, más o menos. Los precios de vendedor y los materiales de " ..
      "las recetas que conoces vienen del juego cuando no coinciden con los datos. En WoW Forever cualquier " ..
      "encantador puede desencantar cualquier cosa, así que Desencantar de la subasta ya no deja fuera el equipo " ..
      "por encima de tu habilidad, y tres tramos de equipo dan los resultados de desencantamiento propios de Forever.",
    "Auctionator pasa a ser opcional: TiboCraftProfit necesita TiboKit y TiboHub, que lee Auctionator, AHledger " ..
      "y Journalator por él. Sin un addon de precios de subasta sigue listando tus recetas, sin precios, y la " ..
      "ventana dice que hace falta uno.",
    "/tcp path funciona en un cliente en otro idioma que el inglés: las profesiones de SkillUp Forever se " ..
      "distinguen por su línea de habilidad, no por su nombre.",
    "Cuando cambian las rutas o las recetas de SkillUp Forever, TiboCraftProfit vuelve a leer sus niveles de " ..
      "instructor y de dónde salen las recetas clásicas, y una ventana de /tcp path abierta se vuelve a dibujar.",
    "Con Journalator y Auctionator, tu última venta y devolución en los detalles de la receta siguen al momento " ..
      "una venta o una subasta nueva, no un minuto después.",
    "Tus profesiones se leen también en un cliente en español, así que lo que las necesita funciona ahí: tus " ..
      "recetas, tu habilidad, los niveles de instructor que registra y Desencantar de la subasta, que necesita " ..
      "Encantamiento.",
    "Tus rangos de Master Chef y Bartering (ventajas de Legacy) se leen del personaje que juegas, ya no se fijan " ..
      "en Ajustes: los objetos extra de Master Chef cuentan en el beneficio de Cocina, y el descuento de Bartering " ..
      "en los precios de vendedor.",
    "Reventa, una vista nueva de la ventana: recetas que un vendedor vende por oro y por las " ..
      "que en la casa de subastas piden al menos 1 de oro más, tras la comisión, vistas allí en los últimos 7 días, " ..
      "con el precio de hoy junto al habitual: la mediana de las ventas de AHledger si las tiene, si no la del precio " ..
      "más bajo de cada día que Auctionator vio. Las recetas cuyos vendedores piden una reputación que tu personaje " ..
      "no tiene se quedan fuera y se cuentan. Selecciona una para ver todos los vendedores que la tienen, con su " ..
      "zona y coordenadas (de QuestieDB, si lo tienes) y lo que tenían cuando abriste su ventana por última vez (si " ..
      "una estaba agotada, lo dice), la reputación que pide y la tuya, lo rápido que se vende (con AHledger) y el " ..
      "depósito que pierde una subasta si no se vende. Ver en el mapa marca al vendedor con la marca de ruta del " ..
      "juego. Una columna En venta se puede activar en Ajustes, General.",
    "Reventa, con Shortest Path Forever (opcional): cuánto se tarda en llegar a cada vendedor desde donde " ..
      "estás, para ordenar por ello, y una ruta en el orden más rápido por los vendedores de las recetas que marques " ..
      "con clic derecho, o todas a la vez con la marca de encima.",
    "Reventa también con Mapzeroth, cuando Shortest Path Forever no está cargado: cuánto se tarda en llegar " ..
      "a cada vendedor desde donde estás, y una ruta por los que marques, que Mapzeroth pone en su propio orden más " ..
      "rápido (solo mide desde donde estás). Los detalles listan los vendedores y qué comprar en cada uno, y su " ..
      "ventana muestra el orden; la ruta a un solo vendedor muestra su tiempo, como con Shortest Path Forever.",
    "Un aviso cuando el vendedor que abres vende una receta que merece la pena revender, en mitad de la " ..
      "pantalla y con un sonido, y un borde verde en ella en la ventana del vendedor, con el oro que da. Las demás " ..
      "de las que tiene pocas llevan uno amarillo, con un ? si aún no hay precio de subasta. En Ajustes, " ..
      "General se quita cada cosa y se eligen el beneficio mínimo y el precio de subasta más antiguo para mostrar, " ..
      "avisar o marcar.",
    "Pasa el ratón por el icono de un objeto, en la lista o en los detalles, para ver su descripción: en " ..
      "Fabricaciones y Desencantar, el objeto que hace la receta.",
    "Una sola lista de compras en Auctionator, \"TiboCraftProfit\", que se sustituye cada vez, en lugar de una por " ..
      "receta. Ajustes, Precios, Listas de compras creadas (o /tcp lists) borra todas las que creó, también las " ..
      "antiguas, tras preguntar. Las tuyas y las " ..
      "de otros addons se quedan.",
    "Los épicos de nivel de objeto 61 o más cuentan 1 Cristal de nexo al desencantarlos, como da WoW Forever, en " ..
      "lugar de 1 a 2, así que las fabricaciones y las gangas de la casa de subastas que solo salían a cuenta con 2 " ..
      "cristales ya no quedan arriba.",
    "Más resultados de desencantar como los da WoW Forever: las armas y armaduras azules de nivel de objeto 16 a " ..
      "20 dan Esencia mágica superior y Polvo extraño en lugar de un fragmento (lo de las armaduras, sobre todo " ..
      "polvo, es una suposición: no se registró ninguna), el equipo azul de 56 o más nunca da un Cristal de nexo, y " ..
      "las armaduras épicas propias de WoW Forever que caen con nivel de objeto 65 o más (de Hyjal Summit o Barrow " ..
      "Deeps; no las fabricadas) dan un Cristal de nexo y una Malleable Essence of Nature, cada uno la mayoría de las " ..
      "veces.",
    "Tooltips de recetas, de todas las profesiones: dónde se consigue la receta. Una que un vendedor vende por oro " ..
      "nombra al vendedor, dónde está y su precio (limitada si los vendedores tienen pocas), la reputación que " ..
      "necesita, y una línea roja con el precio de la casa de subastas cuando pide más que el vendedor. Las demás " ..
      "dicen dónde caen, la misión que las da o la moneda que pide un vendedor. Mantén Mayús para ver cada " ..
      "vendedor, con su lugar y lo que tenía en tu última visita.",
    "Ajustes, Precios, Ventajas de Legacy: prueba otros rangos de Master Chef y Bartering que los de tu personaje, " ..
      "para ver si compensa gastar los puntos. Apagado al principio; encendido, todos los cálculos los usan, también " ..
      "Reventa y los tooltips, y los detalles de una receta de Cocina dicen que el rango de Master Chef es " ..
      "probado.",
    "Otros addons pueden preguntar a TiboCraftProfit, a través de TiboHub, lo que cuesta en materiales un objeto " ..
      "que hace una receta, como lo valora TiboCraftProfit: el equipo fabricado de TiboGearRoute cuesta eso cuando " ..
      "los dos están instalados.",
    "Si un objeto se vende sale de los datos del mercado, de varias fuentes a la vez: el ritmo de AHledger en esta " ..
      "casa de subastas y la parte de las subastas que se venden en toda la región según TradeSkillMaster (como " ..
      "mucho lento para una tanda que tardaría en venderse a lo que se vende al día por casa de subastas). La " ..
      "Confianza parte de su media cuando coinciden y de la más baja cuando no, y los detalles de una receta " ..
      "muestran cada una. Venta: segura no cuenta la casa de subastas cuando otra fuente dice que el objeto no se " ..
      "vende. Tus subastas que volvieron ya no bajan la Confianza ni el precio sugerido: solo se muestran. " ..
      "TradeSkillMaster se puede desactivar en Ajustes, General.",
    "Lo rápido que se vende un objeto sale de AHledger y TradeSkillMaster juntos: los anuncios que desaparecen al día " ..
      "de esta subasta, también los cancelados, por la parte de los anuncios que se vende en la región. Antes todos " ..
      "contaban como vendidos y casi todo parecía rápido. Stock, Mejor lote, Qué hacer, Venta: segura y Confianza van " ..
      "por ahí, así que aconsejan menos y en lotes más pequeños. Un ? en Stock: solo lo dice AHledger, o los dos no " ..
      "cuadran, y entonces cuenta la cifra más baja. Pasa el ratón por una receta para ver de dónde sale. Lo que hay en " ..
      "venta es el total que da la casa de subastas: al buscar un objeto, y en un escaneo rápido que empieza solo tras " ..
      "cada escaneo completo (deja abierta la casa de subastas), porque a los anuncios de un escaneo completo le faltan " ..
      "algunos. No probado en el juego.",
    "Una profesión que olvidas se lleva sus recetas: sus materiales ya no cuentan como fabricados por ti (las " ..
      "Barras de hierro tras dejar Minería, por ejemplo), ni aquí ni para tus otros personajes.",
    "Los detalles de una receta se leen de un vistazo: primero un veredicto (Fabrícala, Con cuidado o No la " ..
      "fabriques, con la confianza sobre 10 y su motivo principal), luego los avisos que lo cambian, el beneficio " ..
      "del lote, lo que cuesta no venderlo, sus materiales y el oro por hora como cuatro cifras, el mejor tamaño de " ..
      "lote debajo, y después líneas cortas de etiqueta y valor para venderlo (el precio al que ponerlo, lo que " ..
      "recibes, lo rápido que se vende, cuánto tiempo publicarlo y el depósito), los materiales (ahora para todo el " ..
      "lote, con cuántos tienes) y la habilidad. Los demás detalles se leen igual. En Flujo: si vender un objeto al " ..
      "precio de hoy pierde (con el precio por debajo del que no bajar) o deja beneficio, su stock, coste c/u, " ..
      "precio de hoy y margen, y luego la última venta y devolución, el periodo, de dónde vino y las últimas " ..
      "ventas. En Reventa: el beneficio por una, el precio del vendedor, la subasta más barata y el precio " ..
      "habitual, y luego cada vendedor con lo que tenía en tu última visita y su lugar debajo, y cómo se vende. En " ..
      "Desencantar de la subasta: el beneficio, el precio, el valor y la habilidad, y luego cada material. Todas " ..
      "las explicaciones que daban los detalles siguen ahí, en Más detalle.",
    "Los textos siguen el idioma elegido en Ajustes, General, Aspecto, para todos los addons Tibo: Automático " ..
      "(el del juego, por defecto), English o Español, tras la recarga que ofrece. Los nombres que da el juego, de " ..
      "objetos y profesiones, siguen en el idioma del juego.",
    "Todas las ventanas de TiboCraftProfit cambian de tamaño desde su esquina inferior derecha, a lo ancho y a lo " ..
      "alto, y se abren con ese tamaño la próxima vez; un doble clic en la esquina les devuelve su primer tamaño. La " ..
      "lista de la ventana principal se ensancha y muestra más filas; los pasos de /tcp path y el texto de novedades " ..
      "ocupan más ancho.",
    "Precios sin Auctionator: un objeto para el que Auctionator no tiene precio, o todos sin Auctionator, toman " ..
      "su precio de TradeSkillMaster (los datos de su aplicación de escritorio), y si no de AHledger. Los detalles " ..
      "de una receta dicen qué precios vienen de otro addon que el primero, o de los datos que trae AHledger antes " ..
      "de su primera sincronización, con la línea de crédito de AHledger, que también muestra Ajustes, General. " ..
      "Esos precios no tienen fecha: la Confianza cuenta uno como un precio de hace dos días, y Desencantar de la " ..
      "subasta y Reventa, que quieren uno reciente, dejan fuera sus objetos; las listas de la compra y las " ..
      "búsquedas siguen necesitando Auctionator. Un addon desactivado en Ajustes tampoco da precios, como dice la " ..
      "ayuda de su interruptor.",
    "Con SkillUp Forever, dónde se aprende un patrón viene también de las fuentes de recetas de What's Training?, " ..
      "para las recetas de las que SkillUp no sabe nada: sus vendedores en Reventa, el tooltip y los " ..
      "detalles. Esos datos se cargan la primera vez que hacen falta, si What's Training? está cargado.",
    "Recetas con tiempo de reutilización (transmutaciones, tela lunar y otras): nunca más de una fabricación en un " ..
      "lote, se ponga como se ponga Lote, y sin oro por hora. En la lista llevan un reloj delante del nombre, con el " ..
      "tiempo en su tooltip, y Oro/h dice cada cuánto se pueden hacer (1 / 23 h). Sus detalles también lo dicen y, " ..
      "para las transmutaciones, que comparten un tiempo, cuál de las que conoces rinde más por día de él. Como " ..
      "material, una vez como mucho en una fabricación o un lote, el resto comprado: una receta que pide 4 barras de " ..
      "oro cuenta una transmutada y tres compradas, y las transmutaciones comparten un tiempo de reutilización, así " ..
      "que solo se cuenta una de ellas. El tiempo se da por listo; los tiempos vienen de los datos del juego.",
    "Vista, un desplegable arriba en la ventana, elige lo que muestra, una actividad cada una: Fabricaciones, " ..
      "Reutilización, Desencantar (fabricado), Desencantar de la subasta, Reventa y Flujo; las dos de Desencantar " ..
      "mientras se muestra el desencantamiento, la de la subasta para encantadores. Reutilización es nueva: solo " ..
      "las recetas con tiempo de reutilización, una fabricación cada una, por beneficio al día de reutilización; " ..
      "las que hacer juntas van en dorado (la mejor del tiempo compartido de las transmutaciones y cada una de " ..
      "tiempo propio que da beneficio), con lo que ganan al día en total, y la lista va por secciones: una por " ..
      "tiempo compartido, del que hacer una, y después las de tiempo propio, de las que hacer todas las que dan " ..
      "beneficio. Para desencantar, antes una opción del Filtro, es ahora la vista Desencantar de la subasta, como " ..
      "antes; el Filtro se queda solo con qué recetas. Una ventana que se dejó en ella se abre allí.",
    "Con Syndicator (opcional): los materiales que tienen tú y tus otros personajes de este reino y facción vienen " ..
      "de él, al día, en lugar de lo que TiboCraftProfit vio en la última salida de cada uno. Los ajustes siguen " ..
      "diciendo qué cuenta: bolsas, banco y otros personajes; el correo, las subastas y el equipo puesto no. " ..
      "DataStore lo sustituye solo con En el banco apagado, porque aún no da el banco, y para tus otros personajes " ..
      "solo con DataStore_Characters; si no, TiboCraftProfit cuenta como antes. Se apaga en Ajustes, General.",
    "Tiempos de reutilización, listos o no: una receta que hace un material con tiempo de reutilización, como " ..
      "Delicate Arcanite Converter con una Arcanite Bar que transmutas, lleva ahora también el reloj, y sus " ..
      "detalles dicen qué tiempo de reutilización necesita y el beneficio sin él. El reloj es verde cuando está " ..
      "listo y rojo mientras no; los detalles y la descripción de la fila dicen cuánto queda. Abre una vez la " ..
      "ventana de cada profesión para que TiboCraftProfit lo lea. Mientras el de un material no esté listo, los beneficios cuentan comprarlo.",
    "La ventana ya no para el juego al abrirse ni al cambiar: lo que lista se calcula un poco en cada fotograma " ..
      "(mientras, dice \"Calculando...\"), cada precio se pregunta una sola vez, y elegir una fila u otro orden no " ..
      "vuelve a calcular nada. El registro de Journalator se lee por trozos, unos segundos después de abrir la " ..
      "ventana: tus compras y ventas salen en los detalles cuando está leído.",
    "Tras visitar a un vendedor que pide mucho más que el precio de vendedor de un objeto, como el del Mercado Negro por un " ..
      "Arcane Crystal, TiboCraftProfit ya no lo cuenta como barato: cuenta el precio de la casa de subastas, hasta lo que pide ese vendedor.",
  },
  ["0.3.4"] = {
    "Coste de fabricación en los tooltips de objetos: cualquier objeto que fabrica una profesión muestra lo que " ..
      "cuesta fabricarlo, con la receta más barata que conoces, o la más barata de todas (marcada \"no conocida\") " ..
      "si no conoces ninguna. Mantén Mayús para ver los materiales y el beneficio de venderlo en la casa de " ..
      "subastas. /tcp tooltip lo desactiva junto con los valores de desencantamiento.",
  },
  ["0.3.3"] = {
    "Dónde aprender recetas: los detalles de la receta dicen ahora dónde cae una receta, qué vendedor la vende o " ..
      "qué misión la da, según la base de datos de recetas de WoW Forever de Zockify.",
    "Unas 250 recetas que Profit solo podía suponer que enseñaban los instructores están ahora confirmadas, la " ..
      "mayoría con la habilidad necesaria para aprenderlas, y las recetas que vienen de botines o misiones ya no " ..
      "aparecen como enseñadas por un instructor.",
    "Actualizado para la versión 70888 del cliente y las correcciones de noviembre: Minor Arcane Elixir e Iron " ..
      "Grenade se venden por menos, Coarse Grinding Stone da subidas de habilidad hasta 90 y Tanning Rack se " ..
      "aprende a 125.",
  },
  ["0.3.2"] = {
    "Actualizado para el lanzamiento de WoW Forever (versión 70790): los niveles y colores de habilidad de las " ..
      "recetas, las herramientas y los objetos coinciden ahora con el juego.",
    "El botón del minimapa usa ahora la biblioteca estándar LibDBIcon, así que los recolectores de botones del " ..
      "minimapa (y el compartimento de addons, donde lo hay) pueden recogerlo como los botones de otros addons. " ..
      "Conserva su sitio en el minimapa.",
  },
  ["0.3.1"] = {
    "Ventas a vendedor: una nueva opción \"Venta\" junto al filtro de profesión. \"Venta: vendedor\" ordena las " ..
      "fabricaciones por lo que paga un vendedor en lugar de la casa de subastas, y \"Venta: mejor\" usa lo que " ..
      "pague más, marcando los precios de vendedor con \"(vendedor)\".",
    "Los materiales que puedes fabricar tú mismo se valoran a su coste de fabricación cuando sale más barato que " ..
      "comprarlos, p. ej. Bolt of Woolen Cloth a partir de Wool Cloth. Los detalles de la receta muestran de qué se " ..
      "fabrican.",
    "Favoritas: señala una receta y haz clic en la estrella a su izquierda (o haz clic derecho en la receta), y " ..
      "luego elige \"Favoritas\" en el filtro para ver solo esas. Las favoritas se guardan por personaje.",
  },
  ["0.3.0"] = {
    "¡Desencantar! Los tooltips de objetos muestran el valor estimado de desencantar armas y armaduras, según los " ..
      "precios de Auctionator de los materiales. Mantén Mayús para ver cada material con su probabilidad y su " ..
      "precio. Desactívalo con /tcp tooltip.",
    "Los encantadores tienen la opción \"Para desencantar\" en el filtro: equipo de la casa de subastas que vale " ..
      "más desencantado de lo que cuesta, según tu último escaneo de Auctionator, sin los objetos por encima de tu " ..
      "habilidad de Encantamiento. Haz clic en un objeto con la casa de subastas abierta para buscarlo.",
    "Nueva columna Desencantar: el beneficio de fabricar un objeto para desencantarlo en lugar de venderlo.",
    "Los detalles de la receta muestran en qué se desencanta el equipo fabricado y dicen cuándo desencantar sale " ..
      "mejor que vender.",
    "TiboCraftProfit registra lo que dan tus desencantamientos. Si uno da algo que no esperaba, te pide que " ..
      "compartas tu /tcp export para corregir los datos. /tcp testdisenchant muestra esa ventana tras tu próximo " ..
      "desencantamiento, para probarla.",
    "La columna Beneficio se ajusta a sus números, lo que deja más sitio a los nombres de las recetas, y su título " ..
      "ya no se mete en el siguiente.",
    "/tcp debug abre una ventana desde la que puedes copiar, e incluye la versión del addon.",
    "Más objetos de vendedor registrados, entre ellos varios peces y recetas. Datos actualizados para la versión " ..
      "70245 del cliente.",
  },
  ["0.2.3"] = {
    "Nuevo filtro \"Conocidas + entrenables\": las recetas que conoces más las que un instructor enseña a tu " ..
      "habilidad, sin las que solo se aprenden de una receta.",
    "Esta ventana: las novedades de cada actualización. Vuelve a abrirla con /tcp changelog.",
    "Niveles de habilidad de instructor para 32 recetas de Herrería y 12 de Minería.",
    "Unos cuantos objetos de vendedor más (Thunder Ale, Rhapsody Malt y algunas recetas) se valoran al precio del " ..
      "vendedor.",
  },
  ["0.2.2"] = {
    "/tcp debug muestra qué funciones del juego puede usar TiboCraftProfit en tu cliente; inclúyelo en los " ..
      "informes de errores.",
    "Datos de recetas y objetos actualizados para la versión 70170 del cliente.",
  },
  ["0.2.1"] = {
    "Niveles de habilidad de instructor para 25 recetas de Sastrería, de los registros de un jugador.",
  },
  ["0.2.0"] = {
    "Desplegables para el filtro y la profesión, con la opción \"Profesiones principales\".",
    "La ventana se abre en Solo conocidas, con la columna Beneficio primero.",
    "La columna Habilidad muestra si una receta viene de un instructor, de una receta o de los dos.",
    "Los precios usan iconos de oro, plata y cobre.",
  },
}

local window

local function Text(entries)
  local lines = {}
  for _, entry in ipairs(entries) do
    if #lines > 0 then table.insert(lines, " ") end
    table.insert(lines, string.format(L["|cffffd100Version %s|r"], entry[1]))
    local notes = ns.Spanish and ns.ChangelogSpanish[entry[1]] or entry[2]
    for _, change in ipairs(notes) do table.insert(lines, "- " .. change) end
  end
  return table.concat(lines, "\n")
end

-- The text at the window's width, wrapped, and the scroll fitted to its height.
local function Fit()
  local width = window:GetWidth() - 50 -- the scroll's, less its bar's room
  window.scroll.content:SetWidth(width)
  window.text:SetWidth(width)
  window.scroll:Fit(window.text:GetStringHeight() + 4)
end

-- The window, resizable with the kit's grip: the text wraps to its width and scrolls in its height, the title cut
-- with "..." when narrower than its base.
local function Create()
  local f = ns.Window("TiboCraftProfitChangelogWindow", 420, 300 + ns.BAND_HEIGHT - 26,
    L["TiboCraftProfit: what's new"], "DIALOG", nil, nil,
    { minWidth = 320, minHeight = 200, maxWidth = 4000, maxHeight = 4000, onResize = Fit })
  local scroll = TiboKit.Scroll(f, 60)
  scroll:SetPoint("TOPLEFT", 14, -(ns.BAND_HEIGHT + 6))
  scroll:SetPoint("BOTTOMRIGHT", -24, 44)
  f.text = TiboKit.Text(scroll.content, "GameFontHighlight")
  f.text:SetPoint("TOPLEFT")
  f.text:SetJustifyH("LEFT")
  f.text:SetSpacing(3)
  f.scroll = scroll

  local close = TiboKit.FlatButton(f, 100, L["Got it"], function() f:Hide() end, "primary")
  close:SetHeight(22)
  close:SetPoint("BOTTOM", 0, 14)
  window = f
end

-- Show the given entries (default: all of them).
function ns.ShowChangelog(entries)
  if not window then Create() end
  window.text:SetText(Text(entries or ns.Changelog))
  Fit()
  window:Show()
  TiboCraftProfitDB.changelogSeen = ns.Changelog[1][1]
end

local frame = CreateFrame("Frame")
frame:RegisterEvent("PLAYER_LOGIN")
frame:SetScript("OnEvent", function()
  local seen = TiboCraftProfitDB.changelogSeen
  if ns.FreshInstall then
    TiboCraftProfitDB.changelogSeen = ns.Changelog[1][1]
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
