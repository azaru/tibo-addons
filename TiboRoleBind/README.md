# TiboRoleBind

Role-based keybinds for **WoW Forever** (Interface 16001).

You bind keys to *roles* (interrupt, stun, builder, finisher, panic button…) once, and TiboRoleBind fills each role with the right spell for whatever character you log in with. The nine classic classes are covered.

> **Status: 0.1.0, beta.** It has been played on very few characters and one hardware setup. Expect rough edges and please report them.

## What it does

- **One layout for every character.** The key for "interrupt" is Kick on a rogue, Pummel on a warrior and Counterspell on a mage.
- **Leaves your own keybinds alone.** TiboRoleBind uses override bindings, so turning it off (or removing the addon) gives every key back exactly as it was.
- **Writes the macros for you.** Auto-target and auto-attack on strikes, mouseover-first interrupts, stance dancing for warriors, leaving form before a heal for druids, and long cooldowns guarded against stray presses. No macro slots are used.
- **Config window** with a keyboard view, a mouse view, the role list and general settings. Assign by clicking or dragging, with Shift / Ctrl / Alt layers.
- **On-screen overlay** that shows the icon each key would cast right now, with cooldowns, laid out like your keyboard and mouse. Its size, opacity, spacing, highlight style and details are set in the Visuals tab.
- **Per-character overrides.** Put any spell, item or your own macro text on a role, and move keys for one character without touching the shared layout.
- **Works with Hekili Forever.** If that addon is installed, the overlay rings the key of the spell it recommends next.
- **Open to other addons.** A small public API (`TiboRoleBind.API.v1`, see [docs/api.md](docs/api.md)), an entry in the minimap addon menu and the game options, a LibDataBroker launcher, and Masque skins for the overlay when you have those addons.
- **A key of your own to open it.** "Open or close TiboRoleBind" appears in the game's Key Bindings screen.
- **Share a layout** as a single line of text (export / import).
- **Shows what it covers.** The Share tab lists your own game keybinds that sit under a TiboRoleBind key.
- English, Spanish (esES, esMX), French and German interface. The language is chosen on the Look card of the General tab, for every Tibo addon: Automatic (the default) follows the game's, or English or Español; French and German show with Automatic on a French or German game. The French and German texts are machine-made and not reviewed by a native player.

![Keyboard tab](docs/preview/keyboard.png)
![Mouse tab](docs/preview/mouse.png)
![Roles tab](docs/preview/roles.png)
![Overlay](docs/preview/overlay.png)
![Visuals tab](docs/preview/visuals.png)
![General tab](docs/preview/general.png)
![Share tab](docs/preview/share.png)

These images are layout previews rendered outside the game: coloured squares stand in for spell icons and the fonts are not the game's. The overlay image shows one key in each state: cannot be cast (M4), no power (M5), out of range (Up), recommended (Dn) and just pressed (Mid).

## Install

1. Download the release zip and extract it into the Forever AddOns folder, so that you end up with `…/AddOns/TiboRoleBind/TiboRoleBind.toc`:
   - Windows: `C:\Program Files (x86)\World of Warcraft\_forever_\Interface\AddOns\`
   - macOS: `/Applications/World of Warcraft/_forever_/Interface/AddOns/`

   TiboRoleBind needs TiboKit, the look and widgets every Tibo addon shares, and TiboHub, through which it reads Hekili Forever and Masque: put them there too (`…/AddOns/TiboKit/TiboKit.toc`, `…/AddOns/TiboHub/TiboHub.toc`).
2. Restart the game and enable TiboRoleBind in the addon list.
3. Type `/trb`, or click the minimap button.

## Good to know before you start

- **The mouse wheel alone stops zooming.** The default layout puts interrupt and stun on wheel up and down; Shift + wheel zooms the camera instead (two roles of their own, movable like any other). The welcome panel shown on first login can give the plain wheel back to the zoom.
- **The default layout assumes** WASD movement, a QWERTY keyboard and a right-handed mouse. Everything can be reassigned.
- **Nothing changes in combat.** The game forbids it; changes are applied when combat ends.
- **Potion and mount start empty.** In the Roles tab, drag a potion from your bags onto the potion role, and a mount from the game's mount collection (or a mount item from your bags) onto the mount role.

## Supported hardware

| | Profiles |
|---|---|
| Keyboard | Spanish ISO, English US (ANSI), English UK (ISO), French (AZERTY), German (QWERTZ) |
| Mouse | Generic 5-button, Logitech G502 X Plus |

The keyboard profile only changes the drawing and the key labels. Keys the addon cannot name by itself (punctuation, Ñ) are drawn dark and can be taught to it with *Key calibration* in the General tab.

The default layout follows the keyboard: on AZERTY it uses `A` and `W` where QWERTY has `Q` and `Z`, so nothing lands on the ZQSD movement keys, and on QWERTZ it uses `Y` for `Z`. On AZERTY the number row has no key names until it is calibrated, so the roles on `1` to `5` need a key of your choice.

The game only sees five mouse buttons by itself. For the extra buttons of the G502 X, assign these keys in G HUB (*Assignments → Keys*), in a profile for World of Warcraft. G HUB must be running, and the mouse must not be in on-board memory mode.

| Button | Name in G HUB | Key |
|---|---|---|
| Wheel tilt left | G7 | F8 |
| Wheel tilt right | G8 | F9 |
| Far end of the thumb | G5 | F10 |
| By left click, near | G11 | F11 |
| By left click, far | G10 | F12 |
| Behind the wheel (lower one) | G9 (printed on the button) | F7 |

## Commands

| Command | What it does |
|---|---|
| `/trb` (or `/tiborolebind`) | Opens or closes the window. Every command below also works with `/tiborolebind` |
| `/trb list` | Prints every key with its role and spell |
| `/trb apply` | Applies the binds again |
| `/trb on` / `off` | Turns the binds on or off for this character |
| `/trb set <role> spell:<id>`, `item:<id>` or `none` | Puts a spell or an item on a role for this character; `none` goes back to the class default |
| `/trb mouse <profile>` | Picks the mouse profile; without one, lists them |
| `/trb hud` | Shows or hides the overlay |
| `/trb hud swap` | Swaps the keyboard and mouse halves of the overlay |
| `/trb minimap` | Shows or hides the minimap button |
| `/trb welcome` | Opens the welcome panel again |
| `/trb setup` | Lists the keys to assign in the mouse software |
| `/trb check` | Opens a report of what the game answers to the calls TiboRoleBind relies on, already selected to copy into a bug report |
| `/trb debug` | Prints the internal state, for bug reports |
| `/trb record` | Turns on or off (and erases) a recording of what Hekili asked for and what you cast, kept in this character's saved variables to review fights outside the game. Off by default |

`/trb help`, or any word `/trb` does not know, lists these commands in the chat.

The window opens where you left it, at the size you left it: drag the grip in its bottom right corner to make it wider or taller (never smaller than its default size), double-click the grip for the default size again. The welcome panel and the `/trb check` window are resized the same way. `/tibo scale 70-150`, from TiboKit, sets how big every Tibo window is drawn; a window shrinks further when the screen has no room for it. The *Look* card at the end of the General tab sets the same size, and the theme of every Tibo window (dark, or classic as the game's own windows).

## Known limits

- Pet abilities (pet attack and follow are roles for hunters and warlocks), ranged weapon shots for warriors and rogues, and several talents that are new in Forever are not in the class tables yet.
- AZERTY and QWERTZ support rests on an untested assumption about how the game names keys (see Supported hardware).
- Spells that need a position or a reagent (Garrote, Shred, Vanish) are bound without checking for it.

## Reporting a problem

Run `/console scriptErrors 1`, reproduce the problem, and include the report of `/trb check`, the output of `/trb debug`, your class and level, and your keyboard and mouse.

## More

- API for addon authors: [docs/api.md](docs/api.md)
- Full manual (Spanish): [docs/manual.es.md](docs/manual.es.md)
- In-game test checklist (Spanish): [docs/test-checklist.es.md](docs/test-checklist.es.md)
- Research notes and sources for the class tables: [docs/](docs)
- [Changelog](CHANGELOG.md)

## Building

From the repository root, `tools/package.sh TiboRoleBind` writes `dist/TiboRoleBind-<version>.zip`: the `TiboRoleBind` folder (its `.toc` and the files it lists, `Bindings.xml`, `LICENSE`, `README.md` and `CHANGELOG.md`) with the TiboKit and TiboHub folders beside it; `tools/package.sh install <AddOns folder> TiboRoleBind` copies the addon, TiboKit and TiboHub into the game. `luajit tools/test.lua` runs the offline tests (every class in every language); they also run on GitHub for each push. `luajit tools/hekili_keys.lua <AddOns folder>` needs Hekili Forever installed and lists the spells its priorities ask for that no key casts in the state they ask for it. Tagged releases are packaged by the BigWigs packager (`.pkgmeta`, `.github/workflows/release.yml`).

## License

GPL-3.0-or-later. See [LICENSE](LICENSE).
