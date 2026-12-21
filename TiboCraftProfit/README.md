# TiboCraftProfit

A WoW Forever addon that ranks profession crafts by profit, using Auctionator's prices for the
materials and the crafted items. Based on Profit, by seth.

**Requires** TiboKit (the Tibo addons' shared look, `TiboKit/` in this repository) and TiboHub (which reads the other
addons for it, `TiboHub/`). **Uses** Auctionator, AHledger and Journalator when installed. **Optional:** each one adds
features, and all but Auctionator can be switched off in `/tcp config`. Without Auctionator, which gives every price,
TradeSkillMaster's and then AHledger's prices stand in for it (below); without any of them the window lists your
recipes unpriced and says a price addon is needed.

| Addon | Adds |
|---|---|
| Auctionator | Every auction price, shopping lists, searches from the window, market depth from its scans |
| [AHledger](https://ahledger.com) | Selling pace (Stock), usual prices, Sell: Safe, how long to post; the price of an item neither Auctionator nor TradeSkillMaster has one for, its credit line in the details |
| Journalator | Your last sale and return of each craft, what you paid for each material, the Flow view's purchases and sales |
| SkillUp Forever | Trainer levels and fees, pattern sources, `/tcp path` |
| What's Training? (its Recipe Sources) | With SkillUp Forever: the pattern sources and vendors of recipes SkillUp knows nothing of (loaded when first needed) |
| TradeSkillMaster | The share of auctions that sell across the region and how many sell a day per auction house, and your own record of sales (when Journalator has too few of your auctions): another say on whether an item sells, in Confidence and Sell: Safe. The price of an item Auctionator has none for (its desktop app's lowest buyout on your realm) |

## Install

Copy the `TiboCraftProfit` folder into `World of Warcraft/_forever_/Interface/AddOns/`, together with the `TiboKit`
folder (its look and widgets) and the `TiboHub` folder (how it reads the addons above), both required dependencies
that its zip holds too, and enable them in the game's addon list.

From the repository root, `tools/package.sh TiboCraftProfit` builds that zip in `dist/`, and
`tools/package.sh install <AddOns folder> TiboCraftProfit` copies the three folders into the game's AddOns folder.

## Usage

Run an Auctionator scan, then `/tcp` (or click the minimap button). Settings are in a panel docked beside
the window: its **Settings** button, `/tcp config`, a right-click on the minimap button, or Options > AddOns >
TiboCraftProfit. Besides what's
named below, they set the seconds to switch recipe, the Stock colors' limits, the usual price's period (7 or 30
days) and the size and theme of every Tibo window (also `/tibo scale 70-150`
and `/tibo theme`), and forget the saved auctions. The window opens where you left it, at the size you gave it: drag
its bottom right corner to make it wider (a wider list) or taller (more rows), and double-click that corner for its
first size again; `/tcp path` and the "what's new" window too. Your Master Chef and Bartering
ranks (Legacy perks) are read from the character you play: Master Chef's extra items count in Cooking's profit, and
Bartering's discount in vendor prices. To see whether spending the points pays, Settings, Prices, Legacy perks can try
other ranks instead (off at first): every calculation uses them, the Resell view and tooltips too. The slash commands are in [COMMANDS.md](COMMANDS.md).

Until Auctionator has scanned and TiboCraftProfit has read your professions (open each one's window once), the window says
which step is missing. Point at a column's title or a dropdown for what it means.

A price TradeSkillMaster or AHledger gives in Auctionator's place has no date: a recipe's details name the addon it
came from (and show AHledger's credit line, also in Settings, General), or AHledger's bundled data before its first
sync; Confidence counts such a price as one two days old, and Disenchant from the AH and Resell, which want a
recent price, leave such items out. An addon switched off in Settings gives no prices either.

### The window

**View**, the drop-down at the top of the window, picks what it lists, one activity each: **Crafts**, **Cooldowns**,
**Disenchant (crafted)**, **Disenchant from the AH**, **Resell** and **Flow** (the others than Crafts under
[Other views](#other-views)); the closed drop-down names the one shown, in gold. The two Disenchant views show while
disenchanting does (Settings, Layout), and the one from the AH only for an enchanter. One line above the list, in
every view, has the search, what the list shows and how it's priced. The view's other filters are on the settings'
**Filters** page, which the line's **Filters** button opens and closes: the number on it
counts those that aren't as they start, and pointing at it names them.

- **Which recipes**, beside the search (Crafts, Cooldowns and Disenchant (crafted)): Favorites (star a recipe in its row), Known only, Known by my characters,
  Known + available (what you can learn now from a trainer or a pattern on sale), or All recipes.
- **Profession:** all, your main ones, or one.
- **Sell:**
  - **AH:** the lowest auction, after the cut.
  - **Vendor**, or **Highest** (whichever pays more).
  - **Safe** (AHledger): the auction house only for items that sell fast, at no more than their usual price;
    else the vendor, and the vendor too when another source (TradeSkillMaster's region, your own auctions in
    Journalator) says the item doesn't sell. Sorting by Profit then ranks low-risk crafts. The settings can count instead the lower of
    the 7 and 30 day medians, or the lowest price in 30 days.
- **Batch:**
  - **Crafts:** a set number.
  - **Gold to spend:** as many as fit in that much gold.
  - **Gold to earn:** the fewest crafts that make that much.
  - **Best batch:** where to stop buying, at the first of:
    - a price jump: one more craft would cost 10% more than the one before;
    - a thinner margin: the next craft would make under half the first craft's margin (the share is a setting), or
      under 10%;
    - your gold;
    - the materials your last scan listed;
    - with AHledger, what sells in the Stock's steady days.

    With AHledger, a sale price over the usual one by more than the "inflated price" setting counts at that much:
    it may not hold for a whole batch. The percentages are set in the settings' Prices page, and the details say
    which limit stopped it.

    A recipe with a cooldown (transmutes, Mooncloth and others) is one craft, whatever the batch, and has no gold
    per hour: it has a clock before its name (its tooltip says the cooldown), and Gold/h says how often it can be
    made instead (1 / 23 h; sorted after the recipes with a figure). The cooldown is taken as ready; its time comes
    from the game's data, not your character. The Cooldowns view ranks them by profit a day.
- **Filters** page:
  - **Profitable only** hides recipes that make no profit or can't make their batch.
  - **Skill-ups only** hides the ones that can't give a skill point anymore (with "Known by my characters", at
    that character's skill).
  - **Confident only** keeps a Conf of 7 or more.
- **Reset**, beside Filters, shows when some of the view's filters aren't as they start, the Filters page's too, and sets
  them all back; Sell, Batch and the search stay.
- **Craft materials** (the settings' Prices page):
  - **Cheapest:** make what you can when that's cheaper.
  - **Best gold/h:** make it only when that gives more gold per hour.
  - **Fastest:** buy everything.

Click a column to sort. Right-click a column's title to switch between per craft and the whole batch. Click a
recipe for its details; if you know it, it also opens in your profession window.

Cost, Sells for and Time start hidden, since the details give them: the settings' Layout page shows and hides columns.
Skill isn't shown with Known only.

| Column | What it is |
|---|---|
| Profit, Cost, Sells for | For the batch or per craft. A red **^** means the price is well above its usual |
| % | Profit as a share of the cost |
| Gold/h | Profit over the batch's time (cast times, plus a few seconds per recipe switch); for a recipe with a cooldown, how often it can be made |
| Stock | Days for what's listed, plus your batch, to sell (AHledger): green, white, yellow, grey |
| Conf | 0 to 10: how far to trust the profit, from how fast it sells and how fresh its price is |
| Skill | Where an unlearned recipe comes from, with a book when you can train it now and a coin when its pattern is on the AH (dim when it was seen only before the last full scan) |

### Recipe details

Top to bottom, so the first screen answers whether to craft it, how many, at what price and the one risk:

- **The verdict:** "Craft it" (confidence 7 to 10, green), "With care" (4 to 6, orange) or "Don't craft it" (0 to 3,
  red), the confidence out of 10 and its main reason. The confidence says how far to trust the profit. The chance it
  sells comes from every source at once, one per kind: this house's pace (AHledger), the region's share of auctions
  that sell (TradeSkillMaster; no better than slow when your batch would take long at its sold a day per auction
  house) and your own auctions sold against those that expired (Journalator, from 3 on; else TradeSkillMaster's share
  of yours sold, only a hint since it counts cancelled ones as unsold): their mean when they agree, the lowest when
  they don't, each one named under More detail. A profit whose chance of selling is only a guess (no sales data, or
  only a hint) says "Unknown if it sells" in orange instead of "Don't craft it", the score the same. With no price, the band
  says what's missing instead.
- **Warnings** that change the decision, right under it: a vendor paying more, a price from a previous day (none
  listed since), a price well over the usual, fewer materials listed than the batch needs. A recipe with a cooldown
  says how often it can be made; for one shared with other recipes (the transmutes), whether it is the best use of
  that cooldown among those you know, by profit a day of cooldown, or which one pays more.
- **Four figures:** the batch's profit (and as a share of the cost), what you'd make if it doesn't sell (the vendor
  price, less the deposit), its materials' cost, and gold per hour (the time it counts under More detail). Under them,
  across, the best batch size. Without sales data (AHledger) no size is called best: only how far the materials are
  worth buying.
- **Sell:** the price to list at and what you get after the cut, what the batch sells for, its sales pace and how long
  what's listed plus yours would take to sell (Stock), how long to post for and the deposit, the usual price and its
  30-day range, what a vendor pays, your own last sale and return. The suggested price is just under the cheapest
  auction, never above the usual price (AHledger) or one of yours that just came back (Journalator); "vendor it" when
  vendors pay more. Sell: Safe counts this same price. Post for (AHledger) is the shortest duration that runs through
  the evening, when most buyers are on, so the deposit doesn't pay for empty hours.
- **Materials,** for the batch: each one's price and where it comes from (auction, vendor, crafted, with what a
  crafted one is made from under it; one made by a recipe with a cooldown is made once in the batch and the rest
  bought, and the transmutes share one cooldown, so only one of them counts), how many you already hold, under each
  one you bought what you paid on average and, in green or red, how much cheaper or dearer it is today (Journalator),
  and the cost per craft today and at your purchase prices.
- **Batch:** what each craft costs as the cheaper auctions run out.
- **Disenchant:** what it gives, who can, and whether that beats selling it.
- **Skill** and **Learn:** who knows it and its skill-up colours; the trainer, vendor, drop or quest, with what
  training costs and how many crafts pay it back.
- **More detail:** the why of all the above, in words: where each price comes from, the chance it sells, why a batch
  stops where it does, the sources' credits.

**Shopping list** fills Auctionator's "TiboCraftProfit" list with the batch's auction materials, less what you
hold. The settings say what counts: bags, the bank (as of each character's last visit) and your other characters.
Costs and profit never count it. With Syndicator (optional), what you hold comes from it, kept up to date, still as
the settings say (never mail, auctions or worn gear). DataStore stands in for it only with "In the bank" off (it gives
no bank count yet), and for your other characters only with DataStore_Characters; otherwise TiboCraftProfit counts as
before. Switch it off in Settings, General.

- A material you can make (like bolts of cloth) is replaced by what it's made from, when making that many is
  cheaper than buying them.
- The details then say what the list has, what to buy from vendors and what you already hold.
- The crafted item is added last, without a quantity, so searching the list also refreshes what it sells for.
  From Disenchant (crafted), so is what it disenchants into.
- There is one list, replaced each time. **Shopping lists made**, in the settings' Prices page, or `/tcp lists`, deletes every
  one TiboCraftProfit made, the old ones of each recipe too; your own and other addons' stay.

### Auction depth

TiboCraftProfit keeps every auction it sees of each material and prices a batch cheapest first, so one cheap listing doesn't
set the price of the whole batch. It sees them:

- in Auctionator's full scan, with "Use alternate slower scan mode" on;
- when you select a material in Auctionator's results;
- with **Scan materials**, which searches each material of the listed recipes.

A red **!** means fewer were listed than the batch needs.

### Other views

- **Cooldowns:** only the recipes with a cooldown (transmutes, Mooncloth, Refined Scale of Onyxia and a few
  others), one craft each, under the same Which recipes, Profession and Sell, ranked by **A day**: one craft's profit
  for each day of its cooldown, as if made every time the cooldown allows and all of it sold. Of the ones you know,
  those in gold are the ones to make together: the best of each shared cooldown and every one with a cooldown of its
  own that makes a profit; the status bar adds up what they make a day. The others you know are grey: they would use
  a cooldown one in gold uses (the transmutes all share one), or make no profit; a row's tooltip says which. The list
  is in sections, each under a header line: one per shared cooldown, named as the game names it ("Transmute -
  Alchemy: make one, they share the cooldown", with the best one's profit a day), the one that pays most first, then
  **Its own cooldown: make every one that pays**, with what those in gold make a day together. Sorting a column sorts
  inside each section. Select one for its details, as on Crafts.
- **Disenchant (crafted):** every craft priced as if disenchanted and its materials sold (Sell: AH or Safe). The
  Enchanting column says the skill each item needs and whether it binds on pickup or on equip, in green when one
  of your characters can disenchant it: for an item that binds on pickup, one who knows the recipe, since the
  crafter has to. The details say who. **One result only** (Filters page) keeps the crafts that disenchant into the same
  material every time (or all but 1 in 100), mostly blue and epic gear: green gear gives dust, an essence or a
  shard by chance.
- **Disenchant from the AH** (enchanters): gear on the auction house worth more disenchanted than it costs, with what
  each item gives; in green, what your SkillUp Forever Enchanting route still needs. Select one for its
  profit, its price, what its materials sell for after the cut and the Enchanting it needs, then each material with
  its chance and price. Click an item with the auction house open to search for it.
- **Resell:** recipes a vendor sells for gold that the auction house asks well over that for, for
  any character, whatever its professions. Each row says who sells it (the vendor Show on the map, Trip and the route
  go to), the zone and the coordinates, what the vendor had on your last visit (**few** before a visit, for a recipe
  vendors keep few of), its price (the one a vendor's window showed when the game's data has none), today's lowest
  auction and the usual one, and what one makes after the cut, at the lower of those two prices. The usual price is
  the middle one of AHledger's sales when it has them, else of the lowest prices of each day Auctionator saw it; the
  details say which, and with AHledger how fast it sells. Only those that make 1 gold or more and whose lowest
  auction was seen at most 7 days ago (both in Settings, General), and none that bind on pickup. A recipe whose
  vendors want a reputation the character is known not to have is left out, and counted in the status bar; one
  whose standing can't be read (a client not in English, a faction under a closed header of the reputation list)
  stays. The search finds a recipe's name and any of its vendors' names and zones. Select one for its profit each,
  the vendor's price, the lowest auction and the usual price at the top, then all its vendors, your faction's first
  (the other faction's in red), each with what it had on your last visit and its place under it, then when the
  auction price was seen, how many are listed, how fast it sells, the deposit one listing loses if it doesn't sell,
  and the reputation it needs and yours; where each price comes from under More detail. **Show on the map** marks the first with the game's waypoint (not in combat). A **Listed** column
  (how many are listed, and with AHledger the days for those and one of yours to sell) can be turned on in Settings,
  General: it takes room from the vendor's name and place. Vendors with few
  of a recipe seem not to show it once sold out: the list says when it wasn't there on your last visit. Places come from
  QuestieDB; without it, only the vendors' names, or the zone when SkillUp Forever knows it. Auction prices are what
  sellers ask, not what buyers paid: list one at a time.
  With Shortest Path Forever, **Trip** (in place of Cost, which the details keep) is about how long each vendor takes
  to reach from where you are; right-click recipes to tick them, or the tick over them for all, and **Route** has it
  guide you through their vendors, up to 10, in the quickest order, and lists the stops with what to buy at each in
  the details. With none ticked, **Take me there** goes to the selected one's. Shortest Path Forever walks everywhere
  until you open a flight master's map, once on each continent: that's how it learns your flights.
  Without Shortest Path Forever, Mapzeroth does the same, but it measures only from where you are, so **Route** hands
  it the vendors to put in its own quickest order: the details list them with what to buy at each, and its window
  shows the order. Not tested in game.
- **Alert at a vendor** (Settings, General): when the vendor you open sells one of those recipes, across the
  screen and with a sound. In the vendor's window each has a green border and the gold it makes; the others the vendor
  has few of have a yellow one, with a ? when there's no auction price yet (none that bind on pickup). The alert, its
  sound and the marks can be turned off one by one.
- **Flow:** what each sale really made, first in, first out. What you buy goes into your stock at its price, a
  craft passes its materials' cost on to what it makes, a disenchant to what it gives, and a sale takes the oldest
  first: so materials bought, crafted, mailed to an enchanter, disenchanted and sold as dust show the profit of
  the whole chain.
  - Each row is an item, its money for one of it: **Have** (how many you still have), **Cost each** (what one cost
    you on average), **Today each** (one at today's lowest auction, before the cut), **Margin** (what one makes sold
    at that, after the cut, as a share of its cost: green a gain, red a loss), **Min. price** (the lowest price to
    list one at that gets its cost back after the cut), **Last sold** and **Last returned** (what one went for the
    last time one sold on the auction house, and what one was listed at the last time one came back unsold), then
    for the period **Sold** (how many) and **Profit** (all of them; a right-click on its title shows it for each one). Figures from a gold on are shown to the silver, and
    from a thousand gold to the gold; the details give them to the copper. The list starts with what holds the most gold at cost. Click a column's
    title to sort by it, or point at it for what it means.
  - The status bar: your stock at what it cost and at today's prices after the cut, and the period's sales, profit
    and **net** (the profit less deposits lost on auctions that came back, what was written off, and the materials of
    crafts that make no item, such as enchants).
  - **Period**: all time, or the last 7 or 30 days, for Sold, Profit and the status bar's totals. **Show**: what
    sold in the period, what you still have, or everything (also what lost a deposit or was written off).
  - **~**: part of the cost is an estimate. Materials TiboCraftProfit didn't see bought (farmed, or held from before) count
    at their price when you crafted. **?**: sold without having been bought or made since, so no cost is known and
    the profit leaves it out.
  - Click an item for its details: with stock and a price today, whether selling at that price loses (red, with the
    price not to go under) or makes a profit (green); its stock, cost each, today's price after the cut and margin;
    the break-even price and the last sale and return, with their dates; then the period's sales, costs, profit,
    deposits lost and write-offs, the same by where it came from (bought, crafted, or disenchanting what you crafted,
    bought or had, and from what), and the latest sales; what each figure means under More detail. There:
    - **Take out of the flow**, for what you don't sell (gear you wear, what you use): its purchases and sales stop
      counting. **Show: Not in the flow** lists those, and whatever you bought or sold that no recipe or disenchant
      uses; select one and **Put in the flow** to count it. A right-click on an item's row does either at once,
      without opening it, so several go one after another.
    - **Write off...**, for stock that left without a sale (traded, mailed away, used, destroyed): it asks how many,
      all of it to start with, oldest first. They stop counting as stock and their cost counts as lost. **Undo the
      last write-off** takes it back.
  - TiboCraftProfit records your crafts and disenchants, on every character it's loaded on. Purchases, sales, deposits
    and returns (auction house and vendors) come from Journalator's logs, when you open the mail. Nothing from before
    recording began is counted. Without Journalator the view says so, and nothing counts as sold.
  - Your characters on the realm share one stock, so mailing between them changes nothing.
  - Not counted: Cooking's extra items, and what leaves without a sale until you write it off.

### Elsewhere

- **Item tooltips:** what crafting the item costs now, by the cheapest recipe you know (or the cheapest of any,
  marked "not known"), and the disenchant value of green, blue and epic weapons and armor. On a recipe item, of any
  profession, where it is had: the vendor that sells it for gold, where it stands and its price (limited when vendors
  have few), the reputation it needs, and a red line with the auction price when the auction house asks more than
  the vendor; else where it drops, the quest or the currency a vendor takes. Hold Shift for the reagents, the profit
  from selling it, each disenchant material with its chance and price, and every vendor of a recipe with its place
  and stock on your last visit.
- **Professions window:** how many crafts Create All makes and how long they take.
- **Other addons:** what one item a recipe makes costs in materials, as the craft cost in item tooltips prices it,
  through TiboHub's `CraftCost` (TiboGearRoute prices its crafted gear with it). It counts the sub-crafts the
  character you are on knows.

## Recipe data

`Data/*.lua` and `export/recipes.json` are generated from the client's DB2 tables (CSV from
[wago.tools](https://wago.tools)). Never edit them by hand; regenerate after each client build:

```sh
python3 tools/build_recipes.py                         # latest Forever build
python3 tools/build_recipes.py --build 1.60.1.70124    # a given build
```

Tables are cached in `tools/.cache/<build>/`; `--refresh` downloads them again.

- **Hotfixes:** `tools/hotfixes.py` holds server hotfixes the tables don't have yet. The build says when an
  entry can go. In game, TiboCraftProfit also prefers the game's own vendor prices and recipe materials over the data's.
- **Where recipes are learned:** taken from [Zockify](https://www.zockify.com/forever/) (`tools/zockify.py`;
  `--no-zockify` leaves it out). It only replaces guessed sources; in-game recordings win.
- **Disenchanting:** results are server loot, not client data, so `tools/disenchant.py` keeps them by hand.

| Source | Meaning |
|---|---|
| `trainer` | Seen at a trainer or listed by Zockify, or learned with the profession |
| `item` | Taught by a recipe item |
| `drop`, `vendor`, `quest` | From Zockify |
| `trainer_inferred` | No recipe item exists, so probably a trainer |
| `unknown` | The client data looks incomplete; likely not obtainable |

## Recording

TiboCraftProfit records into `TiboCraftProfitDB` when these windows open:

- **Trainers:** the skill needed for each recipe.
- **Merchants:** what they sell, and whether stock is limited.
- **Disenchants:** what each item gave. A result the data didn't predict shows a popup asking for an export.
  `/tcp testdisenchant` tries the popup out.

To ship recordings, log out (so WoW writes the saved variables), then:

```sh
python3 tools/import_recorded.py   # merges SavedVariables/TiboCraftProfit.lua into export/recorded.json
python3 tools/build_recipes.py
```

Strings from other players' `/tcp export` go in a text file, one per line:
`python3 tools/import_recorded.py strings.txt`. Commit `export/recorded.json` with the regenerated data.

## SkillUp Forever patches (local)

`tools/patch_skillup.py` applies local patches to your copy of SkillUp Forever. Run it again after each SkillUp
update:

- the thresholds bar fix;
- `/surank`;
- the route's average cost in its header.

`/tcp debug` says whether they're applied. Don't publish the patched SkillUp.

```sh
python3 tools/patch_skillup.py
```

The disenchant-value patch (`tools/skillup_patch.lua`) is kept but no longer applied: the lowest auction rarely
sells.

## License

GPL-3.0-or-later ([LICENSE](LICENSE)). Based on Profit, by seth, whose MIT notice is in [NOTICE](NOTICE).
