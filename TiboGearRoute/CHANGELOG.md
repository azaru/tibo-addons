# Changelog

## 0.3.0 (unreleased)

- In TiboKit's classic theme (`/tibo theme classic`) the rows of the list and of the settings light up as in the game's quest log, and an open settings section is ruled off with the game's divider. Not tested in game.
- In Spanish when the game is in Spanish (esES or esMX): the window, its settings, the minimap button's tooltip and the addon's description in the addon list (that one not tested in game). `/tgr debug` stays in English, for bug reports.
- Renamed from Forever Gear Route to TiboGearRoute: the addon folder and `.toc` are `TiboGearRoute` and the saved variables are `TiboGearRouteDB`, and the commands are `/tgr` and `/tibogearroute` (`/gearroute` and `/groute` are gone). `tools/migrate-saved-variables.sh`, in the repository, copies the old settings over.
- The window is drawn with TiboKit, now a required addon, and the minimap button is TiboKit's.
- Prices, item scores and crafted gear are read through TiboKit.
- A switch for open world quests in the settings' Quests section.
- The item list is only taken as complete once its scan has ended.
- Refresh, `/tgr refresh` or `/tgr reset` while the route is still being worked out no longer ends in an error that showed the route as failed until the next run.
- The window and its settings fit the screen and follow `/tibo scale`; the window still opens where you left it. Not tested in game.
- Crafted gear that binds when picked up is only planned when this character can make it, not another of your characters.
- A recipe to learn only counts when a trainer teaches it, or a vendor of your faction or the auction house has its pattern: patterns that only drop or come from quests are left out. A switch under "and recipes they can learn" in the settings' Crafting section turns this off.
