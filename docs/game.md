# The game on this machine

- Client: WoW Forever, `/Applications/World of Warcraft/_forever_/`. Addons declare `## Interface: 16001`.
- AddOns folder: `/Applications/World of Warcraft/_forever_/Interface/AddOns`. The Tibo addons there are
  **symlinks to this repository's folders**, so an edit here is what the game loads after `/reload`. A new addon
  folder (TiboHub, from 2026-12-08) needs its link made once: `ln -s "$PWD/TiboHub" "<AddOns folder>/TiboHub"` from
  the repository root. Nothing has to be copied or built to try a change;
  `tools/package.sh install <AddOns folder>` is for other machines, and refuses this one's symlinks.
- The other addons the Tibo ones read (Hekili, Auctionator, QuestieDB, ...) are installed in that same folder.
  Their code can be read there to check an API; it is not ours to change.
- Saved variables: `_forever_/WTF/Account/<account>/SavedVariables/<Addon>.lua` for the account, and
  `.../<account>/<realm>/<character>/SavedVariables/<Addon>.lua` for a character. Written on `/reload` or logout.
- Combat logs: `_forever_/Logs/WoWCombatLog-*.txt` (`/combatlog` in game, advanced logging on), read by
  `wow-fight-review` and `TiboRoleBind/tools/combat_log_fights.lua`.
- Lua errors in game: `/console scriptErrors 1`.

Only the player can run the game. For anything that needs it, give the exact steps and the slash command to type
(`/trb check`, `/trb debug`, `/tcp debug` and `/tgr debug` give what to report back). What is to be reported is
shown in a window to copy from, or read from the saved variables after a `/reload`, never asked from the chat;
the commands that still print there were written before that rule.
