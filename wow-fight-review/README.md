# wow-fight-review

Local web viewer of the PvP fights recorded in the World of Warcraft combat logs (`Logs/WoWCombatLog-*.txt`).
It reads the logs straight from the game folder, finds every exchange with hostile players and draws each fight
as a timeline: presses with energy, failed presses, each opponent's casts, control and bleeds with their real
duration, life of both sides and gaps without a press.

## Use

```bash
node server.js
```

Then open <http://localhost:4517>. No dependencies; needs Node 20 or later.

- Logs folder: first argument or `WOW_LOGS` (default `/Applications/World of Warcraft/_forever_/Logs`).
- Port: `PORT` (default 4517).
- The game must be writing the log: `/combatlog` in game, with advanced combat logging on. The client writes it
  in blocks, so a fight shows up after a `/reload`, a logout or a while; press "Actualizar" to read again.

## What it crosses the log with

Both are looked for next to the logs folder, and both are optional.

- **TiboRoleBind's class data** (`Interface/AddOns/TiboRoleBind/ClassData`): the spells its macros try on their own
  before a key's spell (`first = ...`, `npcFirst = ...`). Their "cannot do that yet" failures are the macro's doing
  and are kept out of the count of failed presses.
- **TiboRoleBind's recording** (`/trb record` in game, kept in the character's `SavedVariables/TiboRoleBind.lua`): what
  Hekili asked for at each moment, the player's casts and the game's loss-of-control notices. With it each press
  is marked as what Hekili asked for or not, each gap shows what Hekili was asking for, and the game's own notices
  of control over the player are added to the hand-made list. It is written on `/reload` or logout, like the log. Fights from before
  the recording was on cannot be crossed. `WOW_RECORD=<file>` uses one recording file for every character.

## Check

```bash
node check.js
```

Compares the parser against four fights whose numbers are known, plus made-up lines for a hostile pet and a made-up
recording. It needs the logs of 2026-12-03 and 2026-12-04 in the logs folder.

## Limits

- Energy is only known at each press; nothing is modelled in between.
- Which debuffs count as control is a hand-made list in `lib/parser.js` (`CONTROL`); the log does not say what a
  debuff does. A recording adds the game's notices for the player; for the opponents it is always that list.
- A gap is only taken as justified by control or Stealth; range, facing and energy fails are shown as notes.
- The recording side has only been tried with made-up rows: TiboRoleBind's recorder has not run in game yet.
- The owner's own pets are not followed.
