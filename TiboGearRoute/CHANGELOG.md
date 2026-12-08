# Changelog

## 0.3.0 (unreleased)

- Every filter is on the bar above the list. Each kind of source (Quests, Dungeons, Crafted, Vendors, Auction, Owned) has an arrow at the right of its chip that opens its own options, which were sections of the settings; a blue dot on the arrow says they are not the defaults. The specs are only picked on the bar. More opens a line with the slots planned, the best quality and the heaviest armor type; the blue number after More says how many of them are not their defaults, as on TiboCraftProfit's Advanced. Not tested in game.
- Filters, in the header, folds the bar away; its blue dot says a filter is not its default. Reset, on the bar while a filter differs, puts the filters back (not the view, the specs or the settings); Reset to defaults, in the settings, only puts back what the settings hold.
- The settings keep Addons, Swapping and Display ("Show auction prices" moved there) and end with TiboKit's Look card: the size of every Tibo window (as `/tibo scale`) and the theme.
- The Refresh button is gone: `/tgr refresh` does the same. The header shows the levels planned without the character's name, and the status bar counts the missing addons in red (the settings' Addons section says which).
- In TiboKit's classic theme (`/tibo theme classic`) the rows of the list and of the settings light up as in the game's quest log, and an open settings section is ruled off with the game's divider. Not tested in game.
- In Spanish when the game is in Spanish (esES or esMX): the window, its settings, the minimap button's tooltip and the addon's description in the addon list (that one not tested in game). `/tgr debug` stays in English, for bug reports.
- Renamed from Forever Gear Route to TiboGearRoute: the addon folder and `.toc` are `TiboGearRoute` and the saved variables are `TiboGearRouteDB`, and the commands are `/tgr` and `/tibogearroute` (`/gearroute` and `/groute` are gone). `tools/migrate-saved-variables.sh`, in the repository, copies the old settings over.
- The window is drawn with TiboKit, now a required addon, and the minimap button is TiboKit's.
- Prices, item scores, crafted gear, QuestieDB and Dungeon Journal are read through TiboHub, also a new required addon: its `TiboHub` folder goes into the AddOns folder too.
- A switch for open world quests, in the Quests chip's options.
- The item list is only taken as complete once its scan has ended.
- `/tgr refresh` or `/tgr reset` while the route is still being worked out no longer ends in an error that showed the route as failed until the next run.
- The window and its settings fit the screen and follow `/tibo scale`; the window still opens where you left it. Not tested in game.
- Crafted gear that binds when picked up is only planned when this character can make it, not another of your characters.
- A recipe to learn only counts when a trainer teaches it, or a vendor of your faction or the auction house has its pattern: patterns that only drop or come from quests are left out. A switch under "and recipes they can learn" in the Crafted chip's options turns this off. SkillUp Forever reads where patterns come from only once asked: an open window works the route out again a few seconds later to count them. Not tested in game.
