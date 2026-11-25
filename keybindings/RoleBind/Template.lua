-- Default role -> key template. License: GPL-3.0-or-later.
local _, ns = ...

-- One entry per bind. Exactly one of:
--   mouse = <button id from the active mouse profile>
--   key   = <WoW key name, modifiers as ALT-CTRL-SHIFT-KEY>
-- Optional: target = unit for a generated "/cast [@unit]" macro.
-- Optional: mod = "SHIFT-" | "CTRL-" | "ALT-" for a mouse entry.
-- The saved copy lives in RoleBindDB.template (account-wide).
--
-- Placement assumes WASD movement and a right-handed mouse (a design choice,
-- not something measured):
--   thumb buttons   cost no movement finger: the two most pressed roles
--   wheel           fast but imprecise: reactions (interrupt, stun)
--   E / Q / R / F   index and ring finger, next to WASD: frequent or timed
--   1-3, V, C       a stretch: planned or rare presses
--   wheel tilt, G7, G8   awkward: rare presses
-- Which thumb button is easier depends on the grip; no source settles it.
-- The builder is on the back one at the player's request.
-- Free slot 1 holds each class's most used ability without a role (Shank,
-- Sunder Armor...), so it sits on F, next to the movement keys; utility, a
-- situational role, moved to 4. The other free slots take the best keys that
-- were left, in the order keybinding guides rank them
-- (docs/research-phase5.md): 5 / T / G, then X / Z.
ns.DEFAULT_TEMPLATE = {
    { role = "builder",         mouse = "THUMB_BACK" },
    { role = "finisher",        mouse = "THUMB_FRONT" },
    { role = "interrupt",       mouse = "WHEEL_UP" },
    { role = "stun_main",       mouse = "WHEEL_DOWN" },
    { role = "defensive_minor", mouse = "MIDDLE" },
    { role = "panic",           mouse = "G6" },
    { role = "mobility",        mouse = "TILT_LEFT" },
    { role = "cc_long",         mouse = "TILT_RIGHT" },
    { role = "potion",          mouse = "G7" },
    { role = "opener",          key = "Q" },
    { role = "cc_quick",        key = "E" },
    { role = "aoe",             key = "R" },
    { role = "extra_1",         key = "F" },
    { role = "cd_offensive",    key = "1" },
    { role = "dot",             key = "2" },
    { role = "maintain_buff",   key = "3" },
    { role = "defensive_major", key = "V" },
    { role = "self_heal_ooc",   key = "C" },
    { role = "mount",           key = "SHIFT-Z" },
    { role = "utility",         key = "4" },
    { role = "extra_2",         key = "5" },
    { role = "extra_3",         key = "T" },
    { role = "extra_4",         key = "G" },
    { role = "extra_5",         key = "X" },
    { role = "extra_6",         key = "Z" },
    { role = "interrupt",       mouse = "WHEEL_UP", mod = "SHIFT-", target = "focus" },
}
