# Changelog

## 0.3.0 (unreleased)

- Renamed from Forever Gear Route to TiboGearRoute: the addon folder and `.toc` are `TiboGearRoute` and the saved variables are `TiboGearRouteDB`. `tools/migrate-saved-variables.sh`, in the repository, copies the old settings over.
- The window is drawn with TiboKit, now a required addon, and the minimap button is TiboKit's.
- Prices, item scores and crafted gear are read through TiboKit.
- A switch for open world quests in the settings' Quests section.
- The item list is only taken as complete once its scan has ended.
- The window and its settings fit the screen and follow `/tibo scale`; the window still opens where you left it.
