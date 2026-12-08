# TiboCraftProfit

A WoW Forever addon that ranks profession crafts by profit, using Auctionator's prices for the
materials and the crafted items.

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
| Forever Leveling BiS | The Upgrades tab |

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
days), your Master Chef and Bartering ranks and the size and theme of every Tibo window (also `/tibo scale 70-150`
and `/tibo theme`), and forget the saved auctions. The window opens where you left it. The slash commands are in [COMMANDS.md](COMMANDS.md).

Until Auctionator has scanned and TiboCraftProfit has read your professions (open each one's window once), the window says
which step is missing. Point at a column's title or a dropdown for what it means.

### The window

The filters are on a card above the list: what it lists on the first line, how it's priced on the next.
**Advanced** opens a line with the ones you rarely change (marked "advanced" below); the number after it counts
those that narrow the list now. **Filters**, at the top of the window, folds the card away for a shorter window; a
blue dot on it means a filter still narrows the list. Both stay as you left them.

- **Filter:** Favorites (star a recipe in its row), Known only, Known by my characters, Known + available (what
  you can learn now from a trainer or a pattern on sale), or All recipes.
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
- **Checkboxes:**
  - **Profitable only** hides recipes that make no profit or can't make their batch.
  - **Skill-ups only** hides the ones that can't give a skill point anymore (with "Known by my characters", at
    that character's skill).
  - **Confident only** (advanced) keeps a Conf of 7 or more.
- **Reset**, at the card's right end, shows when some filters aren't as they start, advanced or folded away ones
  too, and sets them all back; Sell, Batch, Craft materials and the search stay.
- **Craft materials** (advanced):
  - **Cheapest:** make what you can when that's cheaper.
  - **Best gold/h:** make it only when that gives more gold per hour.
  - **Fastest:** buy everything.

Click a column to sort. Right-click a column's title to switch between per craft and the whole batch. Click a
recipe for its details; if you know it, it also opens in your profession window.

| Column | What it is |
|---|---|
| Profit, Cost, Sells for | For the batch or per craft. A red **^** means the price is well above its usual |
| % | Profit as a share of the cost |
| Gold/h | Profit over the batch's time (cast times, plus a few seconds per recipe switch) |
| Stock | Days for what's listed, plus your batch, to sell (AHledger): green, white, yellow, grey |
| Conf | 0 to 10: how far to trust the profit, from how fast it sells and how fresh its price is |
| Skill | Where an unlearned recipe comes from, with a book when you can train it now and a coin when its pattern is on the AH (dim when it was seen only before the last full scan) |

### Recipe details

- **Profit:** the batch's profit, sale and materials, with a warning when a vendor would pay more or when the
  price is from a previous day (none listed since).
- **Will it sell?** Stock, the usual price, and your own last sale and return.
- **If it doesn't sell:** what you'd get back (the vendor price, less the deposit).
- **Suggested price:** just under the cheapest auction, never above the usual price (AHledger) or one of yours
  that just came back (Journalator); "vendor it" when vendors pay more. Sell: Safe counts this same price.
- **Post for** (AHledger): the shortest duration that runs through the evening, when most buyers are on, so the
  deposit doesn't pay for empty hours.
- **Materials:** with what you paid for each on average (Journalator), marked green or red against today's
  price, and which character already holds them.
- **Cost per craft:** the batch at today's prices next to what you paid.
- **Batch sizes:** where each material gets dearer, what those crafts cost and the best size. Without sales data
  (AHledger) no size is called best: only how far the materials are worth buying.
- **Disenchant:** what it gives, and whether that beats selling it.
- **Learn:** the trainer, vendor, drop or quest, with what training costs and how many crafts pay it back.

**Shopping list** fills Auctionator's "TiboCraftProfit: \<recipe\>" list with the batch's auction materials, less what you
hold. The settings say what counts: bags, the bank (as of each character's last visit) and your other characters.
Costs and profit never count it.

- A material you can make (like bolts of cloth) is replaced by what it's made from, when making that many is
  cheaper than buying them.
- Vendor materials are listed in chat.
- The crafted item is added last, without a quantity, so searching the list also refreshes what it sells for.
  From the Disenchant tab, so is what it disenchants into.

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
  crafter has to. The details say who. **One result only** (advanced) keeps the crafts that disenchant into the same
  material every time (or all but 1 in 100), mostly blue and epic gear: green gear gives dust, an essence or a
  shard by chance.
- **Disenchant from AH** (filter, enchanters): gear on the auction house worth more disenchanted than it costs,
  with what each item gives; in green, what your SkillUp Forever Enchanting route still needs. Click an item with
  the auction house open to search for it.
- **Upgrades** (Forever Leveling BiS): every way to upgrade each character's gear, bought or crafted, with its gain
  and gain per gold. Each character is scored when it logs in.
  - Pick a character or a slot, and (advanced) the most you want to pay.
  - **Best per slot** (advanced) keeps the biggest upgrade in each slot (the hands count as one), or the best value for
    the gold.
  - Checkboxes add recipes your characters can learn now, keep only the cheaper way to get each item (crafting
    stays when it gives skill) and (advanced) count armor lighter than the wearer's class.
  - Weapons follow the weapon setup picked in Forever Leveling BiS: no two-handers for a sword-and-board tank.
  - An item with random suffixes is listed once per suffix on the auction house ("of the Bear"), each with its
    own gain and price.
- **Flow:** what each sale really made, first in, first out. What you buy goes into your stock at its price, a
  craft passes its materials' cost on to what it makes, a disenchant to what it gives, and a sale takes the oldest
  first: so materials bought, crafted, mailed to an enchanter, disenchanted and sold as dust show the profit of
  the whole chain.
  - Each row is an item and where it came from (bought, crafted, or disenchanting what), with how many you sold,
    for how much after the cut, what they cost, the profit, its share of the cost, and how many are left.
  - TiboCraftProfit records your crafts and disenchants, on every character it's loaded on. Purchases and sales (auction
    house and vendors) come from Journalator's logs, when you open the mail. Nothing from before recording began
    is counted.
  - Your characters on the realm share one stock, so mailing between them changes nothing.
  - **~**: part of the cost is an estimate. Materials TiboCraftProfit didn't see bought (farmed, or held from before) count
    at their price when you crafted. **?**: sold without having been bought or made since, so no cost is known.
  - Not counted: deposits of auctions that didn't sell, Cooking's extra items, and what leaves without a sale
    (traded, mailed away, used or destroyed), which stays in Left.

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
