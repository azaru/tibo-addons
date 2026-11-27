# Changelog

## 0.1.0 (unreleased)

First beta.

- Role-based layout applied as override bindings, for the nine classic classes.
- Generated macros: auto-target, auto-attack, mouseover-first, stance and form handling, guarded cooldowns.
- Config window: Keyboard, Mouse, Roles, Share and General tabs, with Shift / Ctrl / Alt layers.
- On-screen overlay with live icons, cooldowns and movement keys.
- Per-character spell, item and macro overrides.
- Fifteen free slots per class: six on plain keys, pre-filled with the most used abilities that fit no role, and nine on the Shift layer for the other version of a key, cooldowns and preparation (the druid needs none).
- "Chained spells" setting: off, no key casts a second spell first and those spells get a key of their own.
- Keyboard and Mouse tabs: free-slot chips show the icon of what they cast, a gold corner marks keys that have a role on another layer, the layer buttons count their roles, and an Undo button takes back the last change (single key edits included).
- "Second layer" in the General tab moves the Shift layer to Ctrl, Alt or Cmd (the Mac Command key); the window has a Cmd layer too.
- While a modifier is held, the overlay draws the keys with nothing on that layer as empty.
- The overlay has a small cell for Shift, Ctrl, Alt and (on a Mac) Cmd; each can be hidden. A cell lights up while held, and together with the key when the recommended spell needs it.
- Racial abilities placed on the role of their function, or on an empty key when the class already fills it.
- Keyboard profiles: Spanish ISO, English US (ANSI), English UK (ISO). Mouse profiles: generic 5-button, Logitech G502 X Plus.
- Layout export and import.
- English and Spanish interface; one file per language under `Locales/`.
- First-run welcome panel: pick keyboard and mouse, keep the wheel for zoom.
- Warrior: the utility key goes to Defensive Stance from the other stances. Shaman: Elemental Mastery and, for Enhancement, Flametongue Weapon have keys. A bear druid's tree is detected.
- Warrior: Bloodrage has a key of its own (free slot 6) in every stance.
- Paladin: Swift Judgement rides along with the builder key.
- Shift + wheel zooms the camera while a role sits on the wheel; interrupt on focus moved to Ctrl + wheel up.
- Per-character key changes on top of the account layout.
- "Restore previous layout" after an import, a reset or discarding changes.
- The key inspector shows what the key does in the game's own bindings.
- Talent tree awareness for mage and paladin, detected or chosen by hand.
- More keys follow the talent tree (mage, priest, shaman, warlock, druid), checked against Hekili Forever's priorities.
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
- `/rolebind check`: a copyable report of what the game answers to the calls RoleBind relies on.
- "Open or close RoleBind" in the game's Key Bindings screen.
- French and German interface (machine-made, not reviewed).
- Offline tests for every class and language (`tools/test.lua`).
- Key calibration is started from the General tab, with an explanation; the Keyboard tab shows "Finish calibration" while it runs.
- The automatic talent tree comes from Hekili Forever: the game does not give addons the points per tree directly.
- Fixes from a code review: imported layouts cannot take the left click, Enter or Escape; an unknown saved mouse profile no longer breaks the window; an overlay error no longer makes an apply look failed.
- The key highlight has four looks to choose from (moving dashes, the game glow, a burst, a plain ring) instead of the thick frame.
- Overlay looks: outlined key names, darker grey for what cannot be cast, and keys without a spell drawn as dim empty cells.
- New Visuals tab for the overlay: sliders for size, opacity and icon spacing, and switches for empty keys, the title label, key names and their size, the press flash, cooldown numbers and the range tint.
- Highlights run along the icon border instead of over the icon, with a slider for how far out; colour pickers for the three highlight colours and the press flash.

