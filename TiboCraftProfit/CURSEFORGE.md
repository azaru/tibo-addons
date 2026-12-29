# TiboCraftProfit

TiboCraftProfit shows which of your profession crafts actually make gold: what the materials cost, what the item sells for and the profit left, from Auctionator's auction house prices.

*   **Requires TiboKit** (the look every Tibo addon shares) **and TiboHub** (which reads the other addons for it); **uses Auctionator, AHledger and Journalator when installed**. Auctionator gives every price; for an item it has none for, or without it, TradeSkillMaster's and then AHledger's prices stand in (named in the details, with no date, so Confidence counts them as two days old). Without any of them TiboCraftProfit lists your recipes unpriced. Built for WoW Forever.
*   **In English and Spanish, but it reads your professions on English clients only for now:** on a client in another language TiboCraftProfit lists recipes only with All recipes picked beside the search. The language is chosen in Settings, General, Look: Automatic (the game's, by default), English or Español, for every Tibo addon.
*   **Optional:** AHledger, Journalator, TradeSkillMaster, SkillUp Forever and Syndicator each add features when installed, and each can be switched off in the settings.

## How to use

1.  Install **Auctionator** and run a scan at the auction house: TiboCraftProfit takes every price from it.
2.  Open each of your profession windows once, so TiboCraftProfit knows your skill and recipes.
3.  Type **/tcp**, or click the minimap button.

Until the first two are done, the window says which one is missing.

## The window

Each row is a recipe: what its materials cost, what it sells for and the profit left, at your last Auctionator scan's prices.

*   Click a recipe for its details: a verdict first (craft it, with care or don't, from the confidence out of 10, and why), the warnings that change it, the batch's profit, risk, cost and gold per hour with the best batch size under them, then the price to list at, how fast it sells, how long to post, the materials and where to learn it. One you know also opens in your profession window.
*   Point at a column's title, or at a dropdown, for what it means.
*   Click a column's title to sort by it. Right-click it to switch between per craft and the whole batch.
*   **Which recipes**, beside the search: your favorites (the star on a recipe's left), the recipes you know, the ones your characters know, the ones you know plus what you can learn now (from a trainer, or a pattern on sale from a vendor or on the auction house), or all recipes.
*   **Profession:** all, your main ones, or one.
*   **Sell:** the auction house (after the cut), a vendor, whichever pays more, or **Safe** (AHledger): the auction house only for items that sell fast, at no more than their usual price, and the vendor otherwise (also when TradeSkillMaster's region says the item doesn't sell).
*   **Batch:** a number of crafts, the gold you want to spend, the profit you want to make, or **Best batch**: where to stop buying, before the materials get dearer, the margin gets thin, your gold runs out or (AHledger) you make more than sells in a few days.
*   **Cooldowns:** transmutes, Mooncloth and other recipes with a cooldown carry a clock, are one craft whatever the batch, and show how often they can be made instead of gold per hour. The clock is green when the cooldown is ready and red while it isn't, on recipes whose materials need one too. As a material, only one is made, the rest bought; the details say which transmute you know pays the most a day of its shared cooldown. The Cooldowns view ranks them all.
*   **Profitable only**, **Skill-ups only** and **Confident only** (a Confidence of 7 or more). The first two together show what levels a profession at a profit.
*   **Filters:** one line above the list has the search, which recipes, the profession, Sell and Batch. The **Filters** button opens the view's other filters in a panel beside the window, with how many of them you've changed. **Reset** sets back every filter you've changed.
*   **Shopping list** fills an Auctionator shopping list with the batch's materials, less what you already hold. One click in the settings deletes every list it made.
*   **Scan materials** searches the auction house for each material of the listed recipes.

## What it counts

*   **Material cost:** auction prices, vendor prices for vendor materials like thread, dye and vials, or what it costs to make a material yourself (like bolts of cloth) when that's cheaper. The **Craft materials** setting, on the settings' Prices page, picks between cheapest, best gold per hour and fastest. Your Master Chef and Bartering ranks (Legacy perks) are read from each character: Bartering's discount counts in vendor prices, Master Chef's extra items in Cooking's profit. To see whether spending the points pays, the settings' Prices page can try other ranks instead (off at first).
*   **Market depth:** a batch's materials are priced from every auction TiboCraftProfit has seen of them, cheapest first, so one cheap listing doesn't set the price of the whole batch.
*   **Time** and **gold per hour**, from the cast times of the recipe and of the materials you make yourself.
*   **Confidence:** 0 to 10, how far to trust the profit: the chance it sells against what you lose if it doesn't. The chance comes from every source at once: AHledger's pace on your auction house and TradeSkillMaster's share of auctions that sell across the region (no better than slow when your batch would take long at its sold a day per auction house); their mean when they agree, the lowest when they don't, each one shown. Your own sales and returns don't count.
*   **Stock** (AHledger): how many days what's listed of an item, plus your batch, takes to sell, with TradeSkillMaster counting only the share of auctions that sell across the region, a ? when the two don't agree, and a red ^ when its price is far above the usual one.
*   **Suggested price:** what to list at, just under the cheapest auction and never above the usual price, or "vendor it" when vendors pay more. With AHledger, how long to post it for.
*   **Your own sales** (Journalator): your last sale and return of each craft, and what you paid for each material against today's price.
*   **All your characters:** what your other characters on the realm can craft, and the materials each one holds in bags and bank, so the details say what you already have and shopping lists leave it out. With Syndicator, those counts come from it, kept up to date (DataStore too, but only with "In the bank" off for now).
*   **Skill color** at your skill. Grey recipes are listed too: they can still be profitable.
*   **Where to learn it:** the trainer (with the skill needed and the cost), the pattern (with its vendor or auction price), the drop or the quest. SkillUp Forever fills in what TiboCraftProfit hasn't recorded, and What's Training?'s recipe sources what SkillUp doesn't know.
*   **Settings**, in a panel beside the window (its Settings button, `/tcp config`, right-click the minimap button, or Options > AddOns > TiboCraftProfit): which columns and details the window shows, the Stock colors, what counts as an inflated price, tooltips, the size and theme of every Tibo window (also `/tibo scale 70-150` and `/tibo theme`) and the minimap button. The window opens where you left it, at the size you dragged its corner to (wider for a wider list, taller for more rows), and remembers its filters, sort and batch for each character.

## Other views

A drop-down at the top of the window, **View**, picks what it lists: Crafts or one of these.


*   **What to do:** your plan on top: what to do now, all of it, with the gold you have, and what it leaves in all; what else pays is under it. It looks at crafts to sell or to disenchant, gear to buy and disenchant, vendor recipes and goods to resell, recipes worth learning, professions worth raising, auctions far under the next one to list again, auctions under what a vendor pays, bids worth making, essences to convert, what your bags hold and the zones that paid you best. How many to craft is a part of what sells in a day, and a recipe to resell counts by how often you saw its vendor have it. What can't be counted on (no sales data, a vendor never seen with it, a price here far over what it sells for in the region, a craft that pays today and hardly ever before) comes last, with the reason. Recipes to learn respect each character's level and specialization. Your time counts too: set the least gold an hour, the longest time and the least Confidence, and turn off the kinds you don't want. Its details list every step: what to buy, make, mail, disenchant and sell, and with which character. With all your characters, one makes the materials of another's craft, and the steps say what to mail to whom. Dust, essences and shards are got by disenchanting gear, bought or made, when that's cheaper than buying them. Choose this character or all of yours, the goal (safest, balanced or most profit: how high a price, how big a batch and how much of your gold in one item it counts on) and the most gold to spend, which can be half or a quarter of what you have. Right-click a recommendation to hide it. **Watch list** makes an Auctionator list of your crafts' materials, each with the most to pay for it so that a recipe pays: search it and only those cheap enough come out.
*   **Cooldowns:** only the recipes with a cooldown, one craft each, ranked by profit a day of cooldown. The ones to make together are in gold (the best of each shared cooldown, the transmutes', and every one with a cooldown of its own that pays), with what they make a day in all; the rest you know are grey. The list is in sections: one per shared cooldown ("make one"), then those with a cooldown of their own ("make every one that pays").
*   **Disenchant (crafted):** every craft priced as if you disenchanted it and sold the materials, so you see what pays best to craft for disenchanting. Its Enchanting column says the skill each item needs, in green when one of your characters can disenchant it. **One result only** keeps the crafts that always disenchant into the same material, and the shopping list also searches what a craft disenchants into, to refresh those prices.
*   **Disenchant from the AH** (for enchanters): gear on the auction house worth more disenchanted than it costs: select one for its profit, price and what it disenchants into. Click an item with the auction house open to search for it.
*   **Resell:** recipes a vendor sells for gold that go for much more on the auction house, with who sells each, its zone and coordinates (QuestieDB), what the vendor had on your last visit, today's price, the usual one (from AHledger's sales when it has them) and what one makes, at a glance at the top of its details. Recipes that want a reputation your character lacks are left out, and so are prices older than a week (adjustable). A button marks the vendor on the map. With Shortest Path Forever, also how long each takes to reach and a route through the ones you pick; with Mapzeroth instead, the same, the route in the order Mapzeroth finds quickest. An alert says when the vendor you open has one, and a green border marks it in the vendor's window (yellow: one of a few, that doesn't pay or has no price yet).
*   **Flow:** your jobs: what you set out to make, added from a recipe or from What to do, the whole plan at once. By task, it puts together what they all need: what is left to buy, each character's crafts, the mail, the disenchants and the sales; by job, each one with its steps. One Auctionator shopping list has everything they miss, less what you hold or have in the mail; with AHledger, also as a line to paste into it. What to do leaves out what your jobs have and sets their gold aside. Crafts and disenchants count by themselves; mails are marked by hand. With Journalator, sales count too: it says how many to list, at what price each and from which one you don't lose, what is listed and what came back, and what each job really made beside what was expected.
*   **Flow, Results** (Journalator): what you hold and what each sale really made, first in, first out. Buy materials, craft, mail to your enchanter, disenchant and sell the dust: each item's row carries the cost of the whole chain. One row per item: how many you have, what one cost you on average, what one sells for today and the margin that leaves, the lowest price to list it at not to lose, the last price it sold at and the last it came back unsold at, and how many sold for all time or the last 7 or 30 days with their profit (in all, or for each one with a right-click on its title). The status bar sums up your stock at cost and at today's price, and the period's sales, profit and net of lost deposits and write-offs. Take out of the flow what you don't sell (a right-click on its row), put back in what it leaves out (a right-click under Results: not in the flow), and write off stock that left without a sale. An item's details say at a glance whether selling it at today's price loses, and the break-even price. TiboCraftProfit records your crafts and disenchants; purchases, sales and deposits come from Journalator.

## Elsewhere

*   **Item tooltips:** what an item costs to craft right now, the disenchant value of green, blue and epic weapons and armor, whether today is a good time to buy or sell the item (with AHledger), and where a recipe of any profession is had: the vendor and its price, with a red warning when the auction house asks more. Hold **Shift** for the details.
*   **Professions window:** how many crafts Create All makes and about how long they take.
*   **Other addons:** TiboGearRoute prices its crafted gear with TiboCraftProfit's craft costs, through TiboHub, when both are installed.

## Commands

`/tibocraftprofit` works too, wherever `/tcp` is written below.

*   `/tcp`: open the window
*   `/tcp config`: TiboCraftProfit's settings, beside the window
*   `/tcp top [count] [profession]`: most profitable crafts, in chat
*   `/tcp <recipe>`: breakdown of one recipe, in chat
*   `/tcp path` (SkillUp Forever): level Enchanting and your other profession together, step by step, disenchanting your crafts once Enchanting can
*   `/tcp tooltip`: show or hide TiboCraftProfit's lines in item tooltips
*   `/tcp minimap`: show or hide the minimap button
*   `/tcp changelog`: what's new in each update
*   `/tcp help`: this list, in game

For bug reports and sharing data:

*   `/tcp export`: share what you've recorded (see below)
*   `/tcp debug`: details to include in a bug report

## Help fill in the data

Some information isn't in the game files, like the skill needed to learn trainer recipes, which vendors sell what, and what disenchanting gives. TiboCraftProfit records this automatically when you open trainer and merchant windows and when you disenchant. When the data is missing, TiboCraftProfit says so instead of guessing. If a disenchant gives something TiboCraftProfit didn't expect, a popup asks you to share it. To help everyone, type `/tcp export`, copy the text, and post it as a comment on this page.

## Notes

*   Faction auction houses only (5% cut).
*   Disenchant results use the Classic loot tables; WoW Forever may differ, which is why TiboCraftProfit records what your disenchants actually give.
*   Please report any issues in the comments.
*   Based on Profit, by seth (MIT License). TiboCraftProfit is GPL-3.0-or-later.
