# Changelog

## 0.1.0 (unreleased)

First beta.

- Role-based layout applied as override bindings, for the nine classic classes.
- Generated macros: auto-target, auto-attack, mouseover-first, stance and form handling, guarded cooldowns.
- Config window: Keyboard, Mouse, Roles, Share and General tabs, with Shift / Ctrl / Alt layers.
- On-screen overlay with live icons, cooldowns and movement keys.
- Per-character spell, item and macro overrides.
- Six free slots per class, pre-filled with the most used abilities that fit no role.
- Racial abilities placed on the role of their function, or on an empty key when the class already fills it.
- Keyboard profiles: Spanish ISO, English US (ANSI), English UK (ISO). Mouse profiles: generic 5-button, Logitech G502 X Plus.
- Layout export and import.
- English and Spanish interface; one file per language under `Locales/`.
- First-run welcome panel: pick keyboard and mouse, keep the wheel for zoom.
- Per-character key changes on top of the account layout.
- "Restore previous layout" after an import, a reset or discarding changes.
- The key inspector shows what the key does in the game's own bindings.
- Talent tree awareness for mage and paladin, detected or chosen by hand.
- Chat notice when learning a spell changes what a key casts.
- Overlay size, opacity, combat-only mode and an out-of-range tint.
- Cannibalize and two Skyborne racials.
- The Roles tab says which spell takes a role over next and at what level (can be hidden).
- Paladin: Hammer of Wrath is the finisher (Judgement until it is learned).
- With Hekili Forever installed, the overlay rings the key of the spell it recommends next (can be turned off).
- Paladin: Righteous Fury on Free 2 for the Protection tree.
- A talent tree picked by hand in the Roles tab is passed on to Hekili Forever.
- The Hekili Forever rings also mark its interrupt (red) and its defensive (green).
- Overlay icons turn blue when only mana, rage or energy is missing.
- The Share tab lists the game keybinds that RoleBind covers.
- Keyboard profiles: French (AZERTY) and German (QWERTZ).
- Hunter and warlock: "Pet attack" and "Pet back" roles, with no default key.
- Priest: the heal keys leave Shadowform first.
- Warrior: Thunder Clap on Free 5 without Sweeping Strikes. Hunter: Raptor Strike on Free 2 without Strider Kick.
- Every class has the talent tree selector; outside mage and paladin it only tells Hekili Forever.
- Public API for other addons: `RoleBind.API.v1` (keys of a role or a spell, change and key press events, overlay hints).
- Entry in the minimap addon menu and a page in the game options.
- Optional, nothing embedded: LibDataBroker launcher and Masque skins for the overlay icons.
- The default layout follows the keyboard profile: AZERTY uses A and W for Q and Z, QWERTZ uses Y for Z.
- G502 X: the button behind the wheel is named G9.
