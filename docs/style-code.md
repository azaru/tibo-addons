# Code style

The standard for every addon here. Where the code does not meet it yet, that is listed under "Not there yet" at
the end: new code follows the standard, and a file is brought to it whole, in a change of its own, not in passing.

## Lua

- Lua 5.1, as the game runs it: no `goto`, no integer division, no bit operators; `unpack` and `loadstring`
  are globals. The offline tools run under LuaJIT.
- Four spaces, no tabs.
- Double quotes for strings. Lines up to about 120 columns; comments wrap where the file's other comments do
  (around 80 in TiboKit, TiboHub, TiboGearRoute and TiboRoleBind, 120 in TiboCraftProfit).
- No library is embedded and nothing is downloaded: what an addon needs is in this repository or is another
  installed addon read through its seam.

## A file

1. A comment that says what the file holds, the shape of the data it owns (saved variable keys, table fields),
   and what it leaves to other files. It ends with `-- License: GPL-3.0-or-later.`, every
   addon's licence (its `LICENSE`).
2. `local _, ns = ...`, or `local addonName, ns = ...` when the file uses the addon's name; no other name for
   it. TiboKit's files start `local Kit = TiboKit` instead, then `local L = select(2, ...).L` when they show a
   text (its `Locale.lua` makes `ns.L`). TiboHub's start `local Hub = TiboHub` (`Registry.lua`, loaded first,
   makes `TiboHub`).
3. Locals for what the file uses from `ns`, the kit and its palette.
4. Constants, then the code. Long files are cut into sections with a ruled comment:
   `-- Buttons ----------------------------------------------------------------`.

A new file is listed in the `.toc`, after the files it reads from.

## Names

| What | Form | Example |
|---|---|---|
| Functions, local or shared | `PascalCase` | `PaintButton`, `ns.Evaluate`, `Kit.FlatButton` |
| Local variables, arguments, table fields, saved variable keys | `camelCase` | `minimapAngle`, `tipTitle` |
| Constants of a file | `UPPER_SNAKE` | `ROW_H`, `NOT_BINDABLE` |
| Palette colours | `C_NAME` | `C_GOLD` |
| Globals | the addon's name first | `TiboRoleBindDB`, `SLASH_TIBOGEARROUTE1`, `TiboRoleBind_OnAddonCompartmentClick` |

- Names say what the thing is to the player or the data, in full words: `missing`, `baseline`, `pending`.
- What a file shares goes on `ns` (or `Kit` in the kit, `Hub` in the hub). In the kit a function used inside its
  own file is a local first, then published: `local function Skin(...) ... end` and `Kit.Skin = Skin`.
- One addon's seam to another addon is asked what it can do (`Market.Has`, `Prices.Ok`), never which addon it is.

## Comments

- Above a function: what it is and does for its caller, its arguments in backticks, what it returns. Not how.
- Above data: its shape, one line per key or field.
- Inside code: why, when the reason is not in the code (a quirk of the game, an order that matters).
- Where a fact about the game comes from: "Seen in game (`/trb check`, 2026-11-26)", "documented for 1.60.1
  (warcraft.wiki.gg)", `TODO:` with what is still unverified, "Not tested in game".
- No comment that repeats the line under it, and none about the change being made ("now", "new", "fixed"): that
  is the commit's.
- Plain words, short sentences. The same in `README.md` and `docs/`.

## Guarding calls

- A game function that may not exist in this client: check it before calling (`if C_Spell and
  C_Spell.GetSpellInfo then`), or `pcall`, and keep a fallback.
- Another addon's API: TiboHub's surfaces do not catch its errors, so a caller that must survive them wraps the
  call in `pcall`.
- A handler that redraws a window shows its failure in a window rather than leaving that one stale, and not in
  the chat. `TiboRoleBind/UI/Window.lua` and `W.On` in `TiboGearRoute/Widgets.lua` were written before that rule
  and still report it in chat: to move.
- Saved variables are read as a player's old file may have left them: default what is missing, keep reading an
  old shape.

## Text the player reads

- English in the code, and every addon in English and Spanish at least, through `ns.L` as TiboHekiliPacks does:
  its `Locale.lua`, listed before the files that read it, makes `ns.L`, where a text with no translation reads as
  its key, and sets the Spanish once for both `esES` and `esMX`. The English sentence is its own key
  (`L["Keep mine"]`), with `%s` and `%d` for what varies, the same ones in the same order in every language.
  `tools/locale_check.lua` checks it ([checking.md](checking.md)). TiboRoleBind is the exception: its languages,
  French and German too, are in `Locales/`, and its own `tools/test.lua` checks them. TiboKit translates its own
  texts (`/tibo`, its chat lines, the rested XP window), in French and German too since TiboRoleBind's windows
  show them (its `tools/theme_test.lua` checks those against the Spanish), and shows an addon's as it is given.
- The language is the one the player chose for every Tibo addon on the kit's Look card, not necessarily the
  client's: an addon's `Locale.lua` picks the texts it shows by `TiboKit.Language()` (a `GetLocale()` code: the
  choice, else the client's), and keeps `GetLocale()` only for what follows the client's own data, such as the
  names of items, skills or professions the game gives in its language.
- Nothing goes to the chat, the answer to a typed command included: there it is noise, hard to read, and cannot
  be copied and pasted. The answer to a command, what a click did, why it could not, and what the player should
  know go into a window; text to read or copy, a debug report included, into the kit's text window
  (`Kit.TextWindow`, [style-ui.md](style-ui.md)); an error, to the game's error handler (but a redraw's, above).
  Code written before this rule still prints, in TiboKit, TiboCraftProfit, TiboGearRoute, TiboRoleBind and TiboQoL:
  to move.
- TiboCraftProfit: money is copper, shown with `ns.FormatMoney`.
- Release notes are written for players, newest first, in the addon's `CHANGELOG.md`, under the `.toc`'s version.
  TiboCraftProfit's are in `Changelog.lua` instead, which the game also shows as "what's new": one place, not both.

## Tools and tests

- A development tool lives in the addon's `tools/`, is not in the `.toc`, and starts with what it is, where to
  run it from and its usage line.
- Its output is the same on every run: fixed data, sorted keys, a fixed clock.
- A widget method new to the code goes on the mock's list with its evidence ([checking.md](checking.md)); without
  evidence it is listed as unverified, guarded in the code, and said to the player as something to try in game.
- A behaviour change comes with its case (`TiboRoleBind/tools/test_cases.lua`, `TiboHekiliPacks/tools/test.lua`)
  or its changed golden output, read before it is written back.
- A golden run is `tools/golden.lua`, its expected output `tools/golden.expected`, compared with
  `luajit tools/golden.lua | diff -u tools/golden.expected -`. A smoke run of the windows is `tools/ui_smoke.lua`.

## Commits

One subject line in the imperative, saying what changes for whoever uses the addon, with the addon first when it
is in one: `TiboGearRoute: add a switch for open world quests`. No prefix when it spans several.

## Not there yet

- **Indentation**: TiboCraftProfit is written with two spaces. Keep two inside its files until it is reindented
  whole.
- **Category colours**: TiboGearRoute's `W.SOURCE` has a yellow and a blue close to the kit's gold and blue
  ([style-ui.md](style-ui.md)).
