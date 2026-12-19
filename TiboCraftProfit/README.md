# TiboCraftProfit

A WoW Forever addon that ranks profession crafts by profit, using Auctionator's prices for the
materials and the crafted items. Based on Profit, by seth.

**Requires** TiboKit (the Tibo addons' shared look, `TiboKit/` in this repository) and TiboHub (which reads the other
addons for it, `TiboHub/`). **Uses** Auctionator, AHledger and Journalator when installed. **Optional:** each one adds
features, and all but Auctionator can be switched off in `/tcp config`. Without Auctionator, which gives every price,
the window lists your recipes unpriced and says a price addon is needed.

| Addon | Adds |
|---|---|
| Auctionator | Every auction price, shopping lists, searches from the window, market depth from its scans |
| [AHledger](https://ahledger.com) | Selling pace (Stock), usual prices, Sell: Safe, how long to post |
| Journalator | Your last sale and return of each craft, what you paid for each material, the Flow tab's purchases and sales |
| SkillUp Forever | Trainer levels and fees, pattern sources, `/tcp path` |

## Install (development)

Link the repo into the AddOns folder. The link must be named `TiboCraftProfit` to match `TiboCraftProfit.toc`:

```sh
ln -s "$PWD" "/Applications/World of Warcraft/_forever_/Interface/AddOns/TiboCraftProfit"
```

## Usage

Run an Auctionator scan, then `/tcp` (or click the minimap button). Settings are in a panel docked beside
the window: its **Settings** button, `/tcp config`, a right-click on the minimap button, or Options > AddOns >
TiboCraftProfit. Besides what's
named below, they set the seconds to switch recipe, the Stock colors' limits, the usual price's period (7 or 30
days) and the size and theme of every Tibo window (also `/tibo scale 70-150`
and `/tibo theme`), and forget the saved auctions. The window opens where you left it. Your Master Chef and Bartering
ranks (Legacy perks) are read from the character you play: Master Chef's extra items count in Cooking's profit, and
Bartering's discount in vendor prices. The slash commands are in [COMMANDS.md](COMMANDS.md).

Until Auctionator has scanned and TiboCraftProfit has read your professions (open each one's window once), the window says
which step is missing. Point at a column's title or a dropdown for what it means.

### The window

One line above the list, on every tab, has the search, what the list shows and how it's priced. The tab's other
filters are on the settings' **Filters** page, which the line's **Filters** button opens and closes: the number on it
counts those that aren't as they start, and pointing at it names them.

- **Which recipes**, beside the search: Favorites (star a recipe in its row), Known only, Known by my characters,
  Known + available (what you can learn now from a trainer or a pattern on sale), or All recipes.
- **Profession:** all, your main ones, or one.
- **Sell:**
  - **AH:** the lowest auction, after the cut.
  - **Vendor**, or **Highest** (whichever pays more).
  - **Safe** (AHledger): the auction house only for items that sell fast, at no more than their usual price;
    else the vendor. Sorting by Profit then ranks low-risk crafts. The settings can count instead the lower of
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
- **Filters** page:
  - **Profitable only** hides recipes that make no profit or can't make their batch.
  - **Skill-ups only** hides the ones that can't give a skill point anymore (with "Known by my characters", at
    that character's skill).
  - **Confident only** keeps a Conf of 7 or more.
- **Reset**, beside Filters, shows when some of the tab's filters aren't as they start, the Filters page's too, and sets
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
| Gold/h | Profit over the batch's time (cast times, plus a few seconds per recipe switch) |
| Stock | Days for what's listed, plus your batch, to sell (AHledger): green, white, yellow, grey |
| Conf | 0 to 10: how far to trust the profit, from how fast it sells and how fresh its price is |
| Skill | Where an unlearned recipe comes from, with a book when you can train it now and a coin when its pattern is on the AH (dim when it was seen only before the last full scan) |

### Recipe details

- **The batch's figures**, first: its profit (and as a share of the cost), materials, sale, gold per hour and time, and
  what you'd make if it doesn't sell.
- **Confidence:** how far to trust the profit, and why; then warnings, such as a vendor paying more or a price from a
  previous day (none listed since).
- **Cost per craft:** today's prices next to what you paid.
- **Materials:** with what you paid for each on average (Journalator), marked green or red against today's
  price, and which character already holds them.
- **Will it sell?** Stock, the usual price, and your own last sale and return.
- **Suggested price:** just under the cheapest auction, never above the usual price (AHledger) or one of yours
  that just came back (Journalator); "vendor it" when vendors pay more. Sell: Safe counts this same price.
- **Post for** (AHledger): the shortest duration that runs through the evening, when most buyers are on, so the
  deposit doesn't pay for empty hours.
- **What it sells for:** where, what vendors pay, and what you'd get back if it doesn't sell (the vendor price, less the
  deposit).
- **Batch sizes:** where each material gets dearer, what those crafts cost and the best size. Without sales data
  (AHledger) no size is called best: only how far the materials are worth buying.
- **Disenchant:** what it gives, and whether that beats selling it.
- **Learn:** the trainer, vendor, drop or quest, with what training costs and how many crafts pay it back.

**Shopping list** fills Auctionator's "TiboCraftProfit" list with the batch's auction materials, less what you
hold. The settings say what counts: bags, the bank (as of each character's last visit) and your other characters.
Costs and profit never count it.

- A material you can make (like bolts of cloth) is replaced by what it's made from, when making that many is
  cheaper than buying them.
- The details then say what the list has, what to buy from vendors and what you already hold.
- The crafted item is added last, without a quantity, so searching the list also refreshes what it sells for.
  From the Disenchant tab, so is what it disenchants into.
- There is one list, replaced each time. **Shopping lists made**, in the settings' Prices page, or `/tcp lists`, deletes every
  one TiboCraftProfit made, the old ones of each recipe too; your own and other addons' stay.

### Auction depth

TiboCraftProfit keeps every auction it sees of each material and prices a batch cheapest first, so one cheap listing doesn't
set the price of the whole batch. It sees them:

- in Auctionator's full scan, with "Use alternate slower scan mode" on;
- when you select a material in Auctionator's results;
- with **Scan materials**, which searches each material of the listed recipes.

A red **!** means fewer were listed than the batch needs.

### Other tabs

- **Disenchant:** every craft priced as if disenchanted and its materials sold (Sell: AH or Safe). The
  Enchanting column says the skill each item needs and whether it binds on pickup or on equip, in green when one
  of your characters can disenchant it: for an item that binds on pickup, one who knows the recipe, since the
  crafter has to. The details say who. **One result only** (Filters page) keeps the crafts that disenchant into the same
  material every time (or all but 1 in 100), mostly blue and epic gear: green gear gives dust, an essence or a
  shard by chance.
- **Disenchant from AH** (filter, enchanters): gear on the auction house worth more disenchanted than it costs,
  with what each item gives; in green, what your SkillUp Forever Enchanting route still needs. Click an item with
  the auction house open to search for it.
- **Recipes to resell** (filter): recipes a vendor sells for gold that the auction house asks well over that for, for
  any character, whatever its professions. Each row says who sells it (the vendor Show on the map, Trip and the route
  go to), the zone and the coordinates, what the vendor had on your last visit (**few** before a visit, for a recipe
  vendors keep few of), its price (the one a vendor's window showed when the game's data has none), today's lowest
  auction and the usual one, and what one makes after the cut, at the lower of those two prices. The usual price is
  the middle one of AHledger's sales when it has them, else of the lowest prices of each day Auctionator saw it; the
  details say which, and with AHledger how fast it sells. Only those that make 1 gold or more and whose lowest
  auction was seen at most 7 days ago (both in Settings, General), and none that bind on pickup. A recipe whose
  vendors want a reputation the character is known not to have is left out, and counted in the status bar; one
  whose standing can't be read (a client not in English, a faction under a closed header of the reputation list)
  stays. The search finds a recipe's name and any of its vendors' names and zones. Select one for all its vendors,
  your faction's first, how many are listed, the reputation it needs and yours, and the deposit one listing loses if
  it doesn't sell; **Show on the map** marks the first with the game's waypoint (not in combat). A **Listed** column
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
  - Click an item for its details: the same figures spelled out with the dates of the last sale and return, then the
    period's sales, costs, deposits lost and write-offs, the same by where it came from (bought, crafted, or
    disenchanting what you crafted, bought or had, and from what), and the latest sales. There:
    - **Take out of the flow**, for what you don't sell (gear you wear, what you use): its purchases and sales stop
      counting. **Show: Not in the flow** lists those, and whatever you bought or sold that no recipe or disenchant
      uses; select one and **Put in the flow** to count it. A right-click on an item's row does either at once,
      without opening it, so several go one after another.
    - **Write off...**, for stock that left without a sale (traded, mailed away, used, destroyed): it asks how many,
      all of it to start with, oldest first. They stop counting as stock and their cost counts as lost. **Undo the
      last write-off** takes it back.
  - TiboCraftProfit records your crafts and disenchants, on every character it's loaded on. Purchases, sales, deposits
    and returns (auction house and vendors) come from Journalator's logs, when you open the mail. Nothing from before
    recording began is counted. Without Journalator the tab says so, and nothing counts as sold.
  - Your characters on the realm share one stock, so mailing between them changes nothing.
  - Not counted: Cooking's extra items, and what leaves without a sale until you write it off.

### Elsewhere

- **Item tooltips:** what crafting the item costs now, by the cheapest recipe you know (or the cheapest of any,
  marked "not known"), and the disenchant value of green, blue and epic weapons and armor. Hold Shift for the
  reagents, the profit from selling it, and each disenchant material with its chance and price.
- **Professions window:** how many crafts Create All makes and how long they take.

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
