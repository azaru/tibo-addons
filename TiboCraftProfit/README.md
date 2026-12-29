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
| TradeSkillMaster | The share of auctions that sell across the region and how many sell a day per auction house: another say on whether an item sells, in Confidence and Sell: Safe. The price of an item Auctionator has none for (its desktop app's lowest buyout on your realm) |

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
which step is missing. A rogue's Poisons (those that can be sold) and the camp items of Fishing, Herbalism and Skinning
count too, and need no window opened. Point at a column's title or a dropdown for what it means.

A price TradeSkillMaster or AHledger gives in Auctionator's place has no date: a recipe's details name the addon it
came from (and show AHledger's credit line, also in Settings, General), or AHledger's bundled data before its first
sync; Confidence counts such a price as one two days old, and Disenchant from the AH and Resell, which want a
recent price, leave such items out. An addon switched off in Settings gives no prices either.

### The window

**View**, the drop-down at the top of the window, picks what it lists, one activity each: **What to do**, **Crafts**, **Cooldowns**,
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
    else the vendor, and the vendor too when another source (TradeSkillMaster's region) says the
    item doesn't sell. Sorting by Profit then ranks low-risk crafts. The settings can count instead the lower of the 7 and 30 day medians, or the lowest price in 30 days.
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
    made instead (1 / 23 h; sorted after the recipes with a figure). The clock is green when the cooldown is ready, red
    while it isn't, and plain until you open that profession's window once (or craft it). A recipe that makes a
    material with a cooldown (Delicate Arcanite Converter, its Arcanite Bar transmuted) has the clock too. The
    figures don't count on a material's cooldown while it isn't ready (the bar is bought); the recipe's own is taken
    as ready. The Cooldowns view ranks them by profit a day.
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
| Stock | Days for what's listed, plus your batch, to sell: green, white, yellow, grey. Sold a day is the auctions gone from this house (AHledger) times the share that sell over the region (TradeSkillMaster); what's listed, the total the auction house gives in a search, or in the quick scan TiboCraftProfit starts by itself after a full one (for an hour), else your last full scan's count when it's as recent as AHledger's (a full scan lacks some). A **?**: only AHledger says, or the two are over 4 times apart (the lower counts). Select the row for the sum, under More detail |
| Conf | 0 to 10: how far to trust the profit, from how fast it sells and how fresh its price is |
| Skill | Where an unlearned recipe comes from, with a book when you can train it now and a coin when its pattern is on the AH (dim when it was seen only before the last full scan) |

### Recipe details

Top to bottom, so the first screen answers whether to craft it, how many, at what price and the one risk:

- **The verdict:** "Craft it" (confidence 7 to 10, green), "With care" (4 to 6, orange) or "Don't craft it" (0 to 3,
  red), the confidence out of 10 and its main reason. The confidence says how far to trust the profit. The chance it
  sells comes from every source at once, one per kind: this house's pace (AHledger) and the region's share of auctions
  that sell (TradeSkillMaster; no better than slow when your batch would take long at its sold a day per auction
  house): their mean when they agree, the lowest when they don't, each one named under More detail. Your own sales and
  returns don't count. A profit whose chance of selling is only a guess (no sales data, or
  only AHledger's bundled table) says "Unknown if it sells" in orange instead of "Don't craft it", the score the
  same. With no price, the band says what's missing instead.
- **Warnings** that change the decision, right under it: a vendor paying more, a price from a previous day (none
  listed since), a price well over the usual, fewer materials listed than the batch needs. A recipe with a cooldown
  says how often it can be made; for one shared with other recipes (the transmutes), whether it is the best use of
  that cooldown among those you know, by profit a day of cooldown, or which one pays more. It also says
  whether the cooldown is ready or how long is left, and the same for a cooldown one of its materials needs, with
  the profit without it.
- **Four figures:** the batch's profit (and as a share of the cost), what you'd make if it doesn't sell (the vendor
  price, less the deposit), its materials' cost, and gold per hour (the time it counts under More detail). Under them,
  across, the best batch size. Without sales data (AHledger) no size is called best: only how far the materials are
  worth buying.
- **Sell:** the price to list at and what you get after the cut, what the batch sells for, its sales pace and how long
  what's listed plus yours would take to sell (Stock), how long to post for and the deposit, the usual price and its
  30-day range, what a vendor pays, your own last sale and return. The suggested price is just under the cheapest
  auction, never above the usual price (AHledger); "vendor it" when vendors pay more. Sell: Safe counts this same price. Post for (AHledger) is the shortest duration that runs through
  the evening, when most buyers are on, so the deposit doesn't pay for empty hours.
- **Materials,** for the batch: each one's price and where it comes from (auction, vendor, crafted, with what a
  crafted one is made from under it; one made by a recipe with a cooldown is made once in the batch and the rest
  bought, and the transmutes share one cooldown, so only one of them counts), how many you already hold, under each
  one you bought what you paid on average and, in green or red, how much cheaper or dearer it is today (Journalator),
  and the cost per craft today and at your purchase prices. A vendor you visited that asks well over an item's own vendor
  price (the Black Market) only caps it: it counts at the auction house's price, up to that vendor's.
- **Timing,** a row under Sell and a note under each auction material: whether today is a good time to sell what it
  makes or to buy the material, as five squares from Buy to Sell with today's lit. It is one axis, from cheap to dear: what
  is good to sell is bad to buy. It compares today's lowest price with the middle one
  of the 14 days before:

  | Step | Today's price | Right |
  |---|---|---|
  | Good time to buy | 5% under or less | 59% to 71% |
  | As usual | within 5% | |
  | Fair time to sell | up to 20% over | 63% to 67% |
  | Good time to sell | up to 60% over | 63% to 77% |
  | Best time to sell | more than 60% over | 76% to 91% |

  Right is how often the price then rose (to buy) or fell (to sell) over the next 7 days, in three weeks of one player's scans:
  one auction house, so a guide, not a promise. The least is for recipe materials, and the details give each item's.
  There is one step to buy because a price 40% under rose no more often than one 8% under. A good time to buy is for what
  you need, not to sell it again: the cut takes most of the gain. And a price far over the usual may find no buyer. "Not
  enough data" when the item wasn't seen in a scan today or on 5 of the days before, sells under 20 a day (AHledger) or is
  worth under 1s.
  When what it makes is 20% under its usual price or less, a row under Timing gives a price **if you can wait**, 20% over today's: in
  those scans the item came to it within 3 days 62% of the times, and 28% it was then lower than today's. That it came to it
  doesn't mean yours sells, so list only a part. Above that there is no such row: waiting gained next to nothing, or lost.

  When the verdict is to craft it, a line under it says whether today is the day: **Good day** when its materials cost 5% under
  their usual or less and it sells for over 5% more than its own, **Better wait** when its materials cost over 5% more. In those
  scans, making it on a good day left more than waiting a few days 68% of the times, and waiting left more 60% of the times on
  the others. It says nothing on any other day, of a recipe that leaves under 10% at the lower of today's price and the
  usual one, or of one with a cooldown.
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
- There is one list, replaced each time (the jobs and What to do's Watch list have their own). **Shopping lists made**, in the settings' Prices page, or `/tcp lists`, deletes every
  one TiboCraftProfit made, the old ones of each recipe too; your own and other addons' stay.

### Auction depth

TiboCraftProfit keeps every auction it sees of each material and prices a batch cheapest first, so one cheap listing doesn't
set the price of the whole batch. It sees them:

- in Auctionator's full scan, with "Use alternate slower scan mode" on;
- when you select a material in Auctionator's results;
- with **Scan materials**, which searches each material of the listed recipes.

A red **!** means fewer were listed than the batch needs.

### Other views

- **What to do:** on top, **your plan**: what to do now, all of it, with the gold you have, and what it leaves in
  all. The best of it is first and already selected. Its cost counts the deposits to list it. Under it, what also pays:
  it needs the same gold or sells to the same buyers as the plan, or takes no planning (zones to farm, and bids, which
  hold your gold for hours and seldom win), or pays under 5 gold an hour, with Least gold an hour off. A search, or what you hid, has no plan. It looks at crafts to sell
  or to disenchant (each recipe once, its better way, at its best batch), gear to buy from the auction house and
  disenchant, vendor recipes and goods to resell, and the ways below that take no profession. The details list the steps in order: what to buy, make, mail, disenchant
  and sell, and with which character. On the line:
  - **Characters:** this one, or all of yours on this realm and faction: one can make the materials of another's
    craft. The steps go character by character, in the order of the Who column: each one buys what its own crafts take,
    makes its part and mails it to the next; point at a row to see them. Who can make it themselves does, and a cooldown over on any
    of them counts (as last read on it: open its profession window). All of it is priced with the played character's
    Legacy perks and gold, so it's approximate.
  - **Goal:** how much risk to take. All three rank by what each leaves on average, your time paid, and never list what
    loses gold on average; they differ in what they count on:

    | | Safest | Balanced | Most profit |
    |---|---|---|---|
    | Counted at most at | a low price of the last two weeks (3 days in 4 were dearer) | their usual price | a quarter over it |
    | Batch, at most: of what sells here in a day | a tenth | a quarter | half |
    | and of a day's sales over the region (TradeSkillMaster) | 30% | 60% | all of them |
    | Still loses nothing if it sells for | 20% less | 10% less | what's counted |
    | Of your gold, in one item | a quarter | half | all of it |
    | Lists | what sales data says sells, Confidence 7 or more | what sells at least half of the times | what sells slower too |

    A **?** beside Confidence means there is no sales data, so the chance is a guess; Safest never lists those.
  - **Most to spend:** a batch that costs more is cut to what this buys. Half or a quarter of your gold follow what you
    have, so that one that goes wrong costs you little. Nothing that costs more than this character has is listed.

  What can't be counted on comes last and is never in the plan, under **Doubtful** and its reason: a vendor you have never seen with it, no sales
  data, something that sells slowly or seldom (each goal its own limit), that leaves little for what it
  risks, or that a small drop in its price would turn into a loss. So does what is counted at over 3 times what it sells for on average over the region (from TradeSkillMaster,
  with its desktop app): the auction house here lists it at that, which doesn't mean anyone pays it; the last step says the
  region's price. So does a craft that pays today and hardly ever did: the details say on how many of the days your own scans
  saw it would have paid, at each day's prices, and Safest asks for 7 days in 10. A price no sale backs is never taken at its word, however long the auction has been there. A recipe to
  learn, or a profession to raise, is listed only for a character whose level and specialization allow it: log in once
  on each for its level to be known.

  **Total profit** is the whole batch's if all of it sells, in the list and at the top of the details, and **%** the same
  on what it costs. That can be less than Crafts or Disenchant show for the same recipe: a batch's last crafts pay dearer
  materials, and a price over the usual counts as the usual one. **On average**
  counts that it may not: it's a week of listing what's left each day just under the lowest, the deposits
  of what doesn't sell lost, and the rest sold to a vendor. A big batch is counted to
  sell less of itself: 85% in 3 days up to 30% of what the region sells in a day, 80% up to 60% and 60% up to all of it,
  listed just under the lowest. Listed 13% to 19% over it, one player's big batches came back. What several
  rows of the plan sell of the same item counts as one batch, with what your characters have listed or sold of it
  in the last 24 hours (from Journalator). The
  plan adds up On average. The **Filters** page has the rest, kept for each character:
  - **Crafts to sell**, **Crafts to disenchant**, **Gear to buy and disenchant**, **Vendor goods to resell**,
    **Recipes to learn**, **Auctions to resell**, **Auctions to bid on**, **Essences to convert**, **What is in your bags**, **Zones to
    farm:** turn off those you don't want.
  - **Least gold an hour** (5 to start with): what makes less is left out, and the rest is ranked by what it leaves once
    your time is paid at this. The time is the crafts' or the trip's (15 minutes while it isn't known), and 2 minutes for
    each character in it to buy, mail and list.
  - **Longest time** (30 minutes to start with): a batch is cut to about this, and a vendor further away is left out.
  - **Least average profit:** the least in the On average column, which counts that it may not sell.
  - **Least profit, %:** the least total profit on what it costs, the **%** column. A batch that makes less is cut to as many
    crafts as still make it, and left out only when no size does.
  - **Least Confidence.**

  The cross at a row's end hides that recommendation, on every character. **Hidden: N**, beside the filters while there is
  any, lists everything you hid, also what your filters would leave out; the green tick there has one back.

  The status bar says how many these limits leave out, and how many you hid.

  **Watch list** fills an Auctionator list of its own, "TiboCraftProfit: watch", with the auction house materials of what
  your characters craft, each with the most to pay for it. Search it in Auctionator whenever you are at the auction
  house: only the materials at or under that price come out. The search also brings their prices up to date, so look at What to
  do again before you buy.
  - The limit is the price at which What to do would still recommend the recipe, by your Characters, Goal, Least gold
    an hour and Least profit, %. While a recipe pays, all its materials can go up to their limits together; while it
    doesn't, each limit takes the others at today's price.
  - It has only materials that were at or under their limit on some of the last 14 days, when a batch then makes 1 gold or more (or your Least
    average profit). What you hid, and crafts switched off in Filters, aren't in it.
  - The details list each limit beside today's price and the recipe it is for. Make it again every day or so: the limits
    follow what the crafts sell for.

  Besides your crafts and gear, it looks for:
  - **Recipes to learn:** those you could learn now (from a trainer, a vendor or the auction house) and none of the
    characters chosen knows, only when the first batch also pays for learning them.
  - **Professions to raise:** under the best one, up to 5 recipes that would leave the most each day (1 gold at least) if
    you raised the profession, with the skill they ask for and yours, or got the recipe from a vendor who doesn't take
    gold for it (Merchant's Favor) or whose price isn't known. What that costs isn't counted. Your limits in Filters
    leave these out too, without counting them in the status bar.
  - **Auctions to list again:** those far under the next one. You buy every one cheaper than your price, which is just
    under the next auction and never over the usual price. Never more than a fifth of what's listed: when more is
    cheap, the price has fallen. It needs a full scan of the last 6 hours, since only it sees
    every auction, and leaves out gear with random suffixes.
  - **Auctions under what a vendor pays,** by 5% or more: no risk, and usually little gold.
  - **Bids** far under what a vendor pays or the item usually sells for, from a full scan of the last 2 hours. Counted at
    a 30% chance (a guess) that nobody bids more; if somebody does, your gold comes back by mail.
  - **Vendor goods** the auction house asks more for, counted at ten times the vendor's price at most. One the vendor keeps few
    of counts by how many of your visits it was there (half the times until you've seen it), and is left out for 6 hours
    after you find it sold out.
  - **Essences:** three lesser ones into a greater one, or back, when that sells for more. A craft's essences are got
    so too when that's cheaper.
  - **What is in your bags** and isn't bound, when the auction house leaves more than a vendor; with all your
    characters, also what the others carried when you logged out of them.
  - **Zones to farm:** TiboCraftProfit counts what you loot in each zone and says what it makes at today's prices. A
    zone is listed from half an hour of looting on, and an item you got fewer than 3 times counts at a vendor's price.

  An item whose price today is over what its goal counts on (the table above) is counted at that, in the list and in
  its details, which say so: list it just under today's lowest all the same. Those prices are each day's lowest in your
  own scans of the last 14 days it was seen; with fewer than 5, the usual price. An auction to list again isn't
  bought when its price was already falling. It doesn't recommend buying what got cheap to
  wait until it's dear again: in 44 days of real prices that lost gold 3 to 5 times in 10.

  A batch is at most a share of what sells in a day (the table above), since others sell it too, and never more than your
  bags hold; 5 items with no
  sales data; and about half an hour of crafting (**Longest time**). Materials are
  made when that's cheaper, even with Craft materials set to Fastest, your time counted at Least gold an hour (5 gold
  when it's off).

  A recipe that vendors may have few of counts by the chance it's there: until you visit the vendor, by how many of
  those you saw elsewhere had no limit (80% at most), then by how many of your visits it was there. A vendor found
  without it is left out for 6 hours. Safest lists only recipes with no limit or that you've seen at their vendor on
  most visits, and leaves out a craft whose cooldown isn't known: open that
  profession's window once on the character. What's worth under 1% of the best is left out.

  With an enchanter (this character, or any of yours), a craft's dust, essences and shards can come from disenchanting:
  gear from today's auctions, or something you can make, when it gives that material at least half of the times and
  costs at least a tenth less than buying it. The amounts are what it gives on average: if you get less, buy the rest.
  Anything else it gives is yours and isn't counted. Each auction is used once, and Safest doesn't count on this.

  A price well over the usual counts as the usual one. A craft whose cooldown isn't ready is left out, and the plan
  uses each shared cooldown once: the other recipes you know that pay with it (the transmutes) are listed outside the
  plan, and their details name the one ranked above. The time and cost of mailing and the time selling takes aren't counted.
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
  shows the order.
- **Alert at a vendor** (Settings, General): when the vendor you open sells one of those recipes, across the
  screen and with a sound. In the vendor's window each has a green border and the gold it makes; the others the vendor
  has few of have a yellow one, with a ? when there's no auction price yet (none that bind on pickup). The alert, its
  sound and the marks can be turned off one by one.
- **Flow:** opens on your **jobs**, what you set out to make; **Show** has the **Results** too, below.
  - **Add to jobs**, in the details of any recipe (for its batch) and of a What to do row, adds one; **Add the plan**, on a
    row of the plan, adds all of it, less what an open job already has. A job keeps its steps, cost and expected profit as
    they were then, whatever you spend later. A recipe's counts what it sells at the usual price at most (AHledger's
    median), and says so when today's is over it; its details warn when that is by much, also of the material it
    disenchants into. A zone to farm, a bid and a profession to raise can't be jobs.
  - **By task** puts together what every open job needs, in the order to do it: what to buy at the auction house and
    from vendors, then what each character learns, crafts and converts, the mail, the disenchants and the sales.
    **State** says what can be done now with what you hold, and whether another of your characters has it. **By job**
    shows each job with its own steps: click it to change how many it makes, **Finish** it or **Delete** it.
  - What is left to buy is what the crafts still to make take, less what you hold: bags, banks and your other characters
    as the settings' Prices page says, the oldest job first and nothing counted twice. What you just bought at the
    auction house and what waits in your mailbox (as of your last visit) count too, here and in a recipe's own
    Shopping list. Journalator isn't needed. A material the job makes on the way is still to be made though you
    hold some: mark its craft as done, or part of it is made for nothing.
  - **Shopping list** fills an Auctionator list of its own, "TiboCraftProfit: jobs", with what every open job still
    misses, in place of the jobs' last one: a recipe's Shopping list doesn't touch it. **Copy list** (with AHledger) gives the same as a line of text: copy it, type `/ahl list import` and
    paste it there, and AHledger counts what you buy. Each copy is a list of its own there: delete the old one.
  - Crafts and disenchants count by themselves, on any of your characters, for the oldest job that wants them. Mails
    and conversions are marked by hand: **Mark as done**, for every job the row is of; **Undo** right after, or By job later, takes it back. A job whose steps are all done
    goes to **Finished**, at the end of the list, where it can be opened again.
  - **Selling** (with Journalator; without it, sales are marked by hand): what you made for a job says how many are
    **to list** and at what price each, how many are listed, and whether some came back (**list again**). The price is
    1c under the lowest auction (the same, when that is yours), or the usual one when that's lower, and never under what
    gets back what they cost after the cut: when the lowest auction is, it says so. What sold counts in the row's
    progress as soon as that tab says so, its mail taken or not; its money, and closing the job, wait for you to open its
    mail. What is up and what sold comes from the auction house's Auctions tab, as each character last had it open:
    "sold: 5, mail in 40 min" until that mail arrives. Until you open that tab, what is listed is what Journalator saw posted and
    neither sold nor back, while the auction lasts (as long as you last posted that item for). Once it's over, or gone
    from the tab, it says "open the mail": sold or not, only its mail tells. Take it, and
    the sold ones count and the rest are to list again, the deposit lost taken off the job's profit.
    The details say whether it still pays, with what each leaves at the price you listed it at, at the one the job counted
    on when you added it, and at today's when that's another. **On another day** is an estimate from the lowest auction
    of the last 7 days scanned (Auctionator): what at least half of them reached, or the least that doesn't lose when
    that's more, and how many days reached it; with the median AHledger has, which stands in for it with too few days
    scanned. **Sold over the region at** is TradeSkillMaster's average of real sales, over every auction house of the region.
  - **What a job really made:** what its things sold for after the cut, less what their materials cost you (what you paid,
    the oldest first), the deposits lost on returns and what learning the recipe took. **Made** in the list has it, from the
    first sale on, beside **Expected**; by task, on the sale's row. Also in the details and, added up, in the status bar. Things a job made count as sold before others of the
    same item you had; the Results stay first in, first out. **~**: some materials weren't seen bought, so they count at
    their price then. **?**: none of its sales were seen.
  - **What to do** takes the open jobs into account: it leaves out what they have (a recipe until it's crafted, an item
    until it's bought, a cooldown), sets aside the gold they still have to spend, counts what they are to sell in what the
    market takes in a day, and doesn't offer to sell what your bags hold for them. Its status bar says how many it left
    out and how much gold it set aside.
- **Flow, Results:** what each sale really made, first in, first out. What you buy goes into your stock at its price, a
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
      counting. **Results: not in the flow** lists those, and whatever you bought or sold that no recipe or disenchant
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
  marked "not known"), and the disenchant value of green, blue and epic weapons and armor. Whether today is a good time to buy or sell the item, on a scale of five, and how often that was
  right (Timing, in a recipe's details; no line when there isn't enough data). On a recipe item, of any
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
- **Disenchants:** what each item gave, but for the quest items of the enchanting quests. A result the data didn't predict shows a popup asking for an export.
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
