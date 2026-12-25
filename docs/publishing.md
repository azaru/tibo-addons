# Publishing

How a release goes out. Nothing has been published from this repository yet: what is still to be decided or done by
the owner is under "Before the first release".

## What goes where

One CurseForge project per addon. Its description is the addon's `CURSEFORGE.md`, pasted by hand; its file is the
addon's zip from `tools/package.sh --alone`, without the other addons' folders, since CurseForge installs the
required ones itself (a zip with TiboKit in it would overwrite the player's with an older or newer copy). The zips of
`tools/package.sh`, with everything the addon needs, are for players who install by hand (GitHub Releases).

TiboKit first, then TiboHub, then the rest: a project can only name as a dependency one that exists.

| Addon | Required dependencies | Optional dependencies |
|---|---|---|
| TiboKit | | |
| TiboHub | | |
| `!TiboTips` | TiboKit | |
| TiboQoL | TiboKit | TiboHub, QuestieDB, Dungeon Journal |
| TiboRoleBind | TiboKit, TiboHub | Hekili Forever, Masque |
| TiboGearRoute | TiboKit, TiboHub, Forever Leveling BiS | QuestieDB, Dungeon Journal, SkillUp Forever, Auctionator |
| TiboCraftProfit | TiboKit, TiboHub | Auctionator, AHledger, Journalator, TradeSkillMaster, SkillUp Forever, Syndicator |
| TiboHekiliPacks | TiboKit, Hekili Forever | |

The game's `.toc` does not require Forever Leveling BiS (the addon loads and says it is missing), but without it there
is no route.

## A release, step by step

1. `git status` is clean and `tools/check.sh` passes; what changed has been seen in the game.
2. In the addon's `CHANGELOG.md`, the top heading loses its "(unreleased)" and is the `.toc`'s `## Version:`; no
   bullet says "Not tested in game". TiboCraftProfit: the top entry of `Changelog.lua`, English and Spanish, whose
   version its zip takes.
3. Commit (`TiboKit: release 0.1.0`), and push `main`.
4. `tools/package.sh --alone <Addon>`, and the zip in `dist/alone/` uploaded to its project: release type, the game
   version of WoW Forever, the dependencies of the table, and the version's notes as the changelog.
5. The tag `<Addon>-<version>` (`TiboKit-0.1.0`) on that commit, pushed.
6. The next change opens a new heading, `## <next version> (unreleased)`, and raises the `.toc`'s version with it.

A change to TiboKit or TiboHub that another addon needs is released before that addon.

## Before the first release

- [ ] The eight projects on CurseForge, made with the owner's account. Then each project's ID in its `.toc`
      (`## X-Curse-Project-ID`).
- [ ] Pictures of each window taken in the game: a listing without them is hardly opened. The ones in
      `TiboRoleBind/docs/preview/` are drawings.
- [ ] The tours seen once in the game (step 13c of [checking.md](checking.md)).
- [ ] The repository is private: made public, or the listings don't link to it.

`.pkgmeta` in TiboCraftProfit and TiboRoleBind is for the BigWigs packager, which ran in their own repositories; this
procedure doesn't use it. Uploading by a workflow is worth setting up once the projects and their IDs exist.
