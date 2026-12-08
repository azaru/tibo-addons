# TiboHub

One place for any addon to read other addons' data, each kind behind one interface. A standalone addon (not a
LibStub library), published for any addon to use, Tibo or not. The repository's rules and map are in
[../CLAUDE.md](../CLAUDE.md); the outside addons it reads are listed in
[../docs/architecture.md](../docs/architecture.md).

- `TiboHub.toc` is the load order; each file's header says what it holds. `Registry.lua` loads first and creates
  `TiboHub`, its only global; the other files start `local Hub = TiboHub`. No saved variables, no frames, no
  dependency: it needs neither TiboKit nor any addon it reads.
- A *surface* (`Prices.lua`, `Scores.lua`, `Crafting.lua`, `Items.lua`, `Quests.lua`, `Vendors.lua`,
  `Dungeons.lua`, `Rotation.lua`, `Skins.lua`, `AuctionHouse.lua`, `Sales.lua`, `Ledger.lua`, `Glow.lua`) is
  `TiboHub.<Name>`: one kind of data, whichever addon has it. It reads from the first of its providers whose addon
  is loaded, answers nil, or empty, while none is, and does not catch the provider's errors. (`Rotation`'s tree and diagnostic functions ask its first provider even then: each
  guards its own calls, as the code it came from did. So does `AuctionHouse.Has`, to name what is missing.)
- A *provider* (`Providers/<Addon>.lua`) is the only file that names its outside addon's globals: one file per
  outside addon, listed in the `.toc` after the surfaces, registered with `Hub.Registry.Add` (an addon behind two
  surfaces has a provider table for each in its one file: `QuestieDB.lua`, `Auctionator.lua`). Every lookup is lazy,
  so TiboHub loads before or after the addons it reads; nothing runs at load time.
- TiboHub never names an addon that uses it, in code or comments: what a caller needs is asked through the
  surface's functions and `need` tables.
- The surfaces are a public API that addons outside this repository may call: a function keeps its arguments and
  answers. A breaking change goes beside the old function under a new name, never in its place; grep the other
  folders before changing one.
- Files carry `-- License: GPL-3.0-or-later.` in their header. Code adapted from MIT-licensed code keeps its notice
  in `NOTICE`, which names those files; each also says so in its header. What a player or an addon author would notice goes
  into `CHANGELOG.md`; `README.md` is for them.

Checks: `tools/check.sh` runs its syntax, `tools/package.sh --check TiboHub` and the locale skip. Its surfaces and
providers have no test of their own here; other folders' runs load the real files
([../docs/checking.md](../docs/checking.md)):

- `Registry`, `Prices`, `Scores`, `Crafting`: TiboGearRoute's `tools/adapters.lua`, their addons present and missing.
- `Items`, `Quests`, `Vendors`, `Dungeons`: TiboGearRoute's `tools/golden.lua` (QuestieDB and Dungeon Journal
  present and missing) and `tools/ui_smoke.lua` (`few`: without Dungeon Journal).
- `AuctionHouse`, `Sales`, `Ledger`: TiboCraftProfit's `tools/golden.lua` and `tools/ui_smoke.lua` with their
  addons, `ui_smoke.lua bare` without.
- `Rotation`, `Skins`, `Glow`: TiboRoleBind's `tools/test.lua`, with stand-ins for Hekili, Masque and
  LibCustomGlow, present and missing.

None reaches `Available()` of `Items`, `Quests`, `Vendors` and `Dungeons`, the event handler the Auctionator
provider's `OnQuickScan` registers, or the LibCustomGlow provider's stop for the `"glow"` style.
