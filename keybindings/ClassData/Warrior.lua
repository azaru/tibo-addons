-- Warrior spell table for WoW Forever. License: GPL-3.0-or-later.
-- Format: see ClassData/Rogue.lua.
--
-- IDs checked against wowhead.com/forever on 2026-11-24 (page opened, name
-- matched; the pages do not show the rank, so "rank 1" is assumed from the
-- Classic rank 1 ID). Victory Rush uses a Forever-specific ID.
-- Stances: candidates with `form` are only cast in that stance (see
-- ClassData/Rogue.lua); the stance requirements come from the Wowhead pages.
-- Stance requirements seen on the pages: Pummel, Intercept, Whirlwind,
-- Recklessness, Berserker Rage = Berserker; Shield Wall, Shield Block, Taunt,
-- Revenge, Disarm = Defensive; Charge, Overpower, Retaliation = Battle.
-- Cross-checked against method.gg/wow-forever/all-class-spells/warrior, which
-- marks rank 1 entries; it agrees on every ID below.
-- Method lists Last Stand as a level 20 spell, not a talent.
-- Impale (an Arms talent, passive) has no ID seen and needs no key.
-- TODO (no ID found): other new talents.
-- docs/research-phase7.md, A.2: Thunder Clap 6343 stops resolving in aoe once
-- Cleave is known (Cleave comes first) and a Protection warrior wants it kept
-- up; the guide mentions it as upkeep, not as a filler, so it has a key of
-- its own on the Shift layer (extra_10) and aoe is unchanged.
-- TODO: the shield requirement (`gear = "shield"`: Shield Bash, Shield
-- Block, Shield Wall, Shield Slam) is the Classic one, not read from a
-- Forever page.
-- 2026-11-25 (docs/research-phase5.md): Slam's two IDs are ranks of one
-- spell (1240193 = rank 1, 1464 = rank 2), so it is listed now.

TiboRoleBindClassData = TiboRoleBindClassData or {}

TiboRoleBindClassData.WARRIOR = {
    -- Tree names in talent tab order, as Hekili_Warrior v0.11.0 lists them. No
    -- candidate depends on the tree here: the selector only feeds Hekili.
    specs = { "Arms", "Fury", "Protection" },
    autoAttack = true,
    gear = { "shield" },
    spells = {
        HEROIC_STRIKE      = { id = 78 },
        BATTLE_STANCE      = { id = 2457 },
        DEFENSIVE_STANCE   = { id = 71 },
        BERSERKER_STANCE   = { id = 2458 },
        BATTLE_SHOUT       = { id = 6673 },
        CHARGE             = { id = 100 },
        REND               = { id = 772 },
        THUNDER_CLAP       = { id = 6343 },
        HAMSTRING          = { id = 1715 },
        OVERPOWER          = { id = 7384 },
        MOCKING_BLOW       = { id = 694 },
        RETALIATION        = { id = 20230 },
        CLEAVE             = { id = 845 },
        DEMORALIZING_SHOUT = { id = 1160 },
        INTIMIDATING_SHOUT = { id = 5246 },
        EXECUTE            = { id = 5308 },
        CHALLENGING_SHOUT  = { id = 1161 },
        BERSERKER_RAGE     = { id = 18499 },
        INTERCEPT          = { id = 20252 },
        WHIRLWIND          = { id = 1680 },
        PUMMEL             = { id = 6552 },
        RECKLESSNESS       = { id = 1719 },
        BLOODRAGE          = { id = 2687 },
        TAUNT              = { id = 355 },
        SUNDER_ARMOR       = { id = 7386 },
        SHIELD_BASH        = { id = 72 },
        REVENGE            = { id = 6572 },
        SHIELD_BLOCK       = { id = 2565 },
        DISARM             = { id = 676 },
        SHIELD_WALL        = { id = 871 },
        VICTORY_RUSH       = { id = 402927 },
        SWEEPING_STRIKES   = { id = 12292, talent = true },
        MORTAL_STRIKE      = { id = 12294, talent = true },
        DEATH_WISH         = { id = 12328, talent = true },
        BLOODTHIRST        = { id = 23881, talent = true },
        PIERCING_HOWL      = { id = 12323, talent = true },
        LAST_STAND         = { id = 12975, talent = true },
        CONCUSSION_BLOW    = { id = 12809, talent = true },
        SHIELD_SLAM        = { id = 23922, talent = true },
        SPEARING_STRIKE    = { id = 1310222, talent = true }, -- method.gg only, unassigned
        SLAM = { id = 1240193 }, -- rank 1; 1464 is rank 2 (method.gg, wiki)
    },
    roles = {
        -- Stance dancing, as the Forever guides write it: in the wrong stance
        -- the first press switches and the second casts.
        interrupt       = {
            { spell = "PUMMEL", form = "BERSERKER_STANCE", stopcasting = true, mouseover = "harm" },
            { spell = "SHIELD_BASH", gear = "shield", stopcasting = true, mouseover = "harm" },
            "BERSERKER_STANCE",
        },
        stun_main       = { "CONCUSSION_BLOW" },
        cc_quick        = { "PIERCING_HOWL", { spell = "HAMSTRING", attack = true } },
        -- Long cooldowns are guarded so a stray press cannot waste them:
        -- defensive ones need combat, offensive ones a live enemy target.
        defensive_major = { { spell = "SHIELD_WALL", gear = "shield", cond = "combat" } },
        panic           = { { spell = "LAST_STAND", cond = "combat" } },
        mobility        = { { spell = "INTERCEPT", form = "BERSERKER_STANCE" }, "BERSERKER_STANCE" },
        cc_long         = { { spell = "INTIMIDATING_SHOUT", stopattack = true } },
        defensive_minor = {
            { spell = "SHIELD_BLOCK", form = "DEFENSIVE_STANCE", gear = "shield" },
            { spell = "BERSERKER_RAGE", form = "BERSERKER_STANCE" },
        },
        builder         = { "MORTAL_STRIKE", "BLOODTHIRST", { spell = "SHIELD_SLAM", gear = "shield" }, "HEROIC_STRIKE" },
        finisher        = { "EXECUTE" },
        maintain_buff   = { "BATTLE_SHOUT" },
        dot             = { "REND" },
        -- Charge out of combat from Battle Stance, Intercept in combat from
        -- Berserker Stance; otherwise the press goes to the stance needed.
        opener          = {
            { spell = "CHARGE", form = "BATTLE_STANCE", cond = "nocombat", attack = true },
            { spell = "INTERCEPT", form = "BERSERKER_STANCE", cond = "combat", attack = true },
            { spell = "BATTLE_STANCE", cond = "nocombat" },
            "BERSERKER_STANCE",
        },
        aoe             = {
            { spell = "WHIRLWIND", form = "BERSERKER_STANCE", attack = true },
            { spell = "CLEAVE", attack = true },
            "THUNDER_CLAP",
        },
        -- Recklessness and Retaliation are on Shift over this key (extra_11).
        cd_offensive    = { { spell = "DEATH_WISH", cond = "harm,nodead" } },
        -- Outside Defensive Stance the press goes to it, as the interrupt
        -- does with Berserker Stance.
        utility         = { { spell = "TAUNT", form = "DEFENSIVE_STANCE", mouseover = "harm" }, "DEFENSIVE_STANCE" },
        self_heal_ooc   = { { spell = "VICTORY_RUSH", attack = true } },
        -- Free slots: abilities with no role of their own, most used first
        -- (docs/research-phase5.md). A design choice; each character can
        -- replace them in the Roles tab.
        -- Free slots, by the key the default layout gives each (2026-11-28):
        -- 1 F, 2 the mouse button by the left click (far), 3 T, 4 G, 5 "5",
        -- 6 V, 7 X, 8 Z, then the Shift layer: 9 T, 10 R, 11 F, 12 "2", 13 C,
        -- 14 V, 15 X. Older comments below may name a slot by its old number.
        extra_1         = { { spell = "SUNDER_ARMOR", attack = true } },
        extra_2         = {
            { spell = "OVERPOWER", form = "BATTLE_STANCE", attack = true },
            { spell = "REVENGE", form = "DEFENSIVE_STANCE", attack = true },
        },
        -- Heroic Strike keeps a key of its own: a talent strike takes the
        -- builder and every tree still dumps rage with it. Cleave, its area
        -- version, is on Shift over it (extra_7).
        extra_3         = { { spell = "HEROIC_STRIKE", attack = true } },
        extra_4         = { { spell = "SPEARING_STRIKE", attack = true } },
        extra_5         = { { spell = "SLAM", attack = true } },
        -- Bloodrage in every stance, at the player's request: behind Taunt it
        -- could not be reached in Defensive Stance.
        extra_6         = { "BLOODRAGE" },
        -- Shift layer (2026-11-27, laid out against Hekili_Warrior's three
        -- priorities so each spell they ask for has a key): the area or
        -- upkeep version of the key underneath, the stance cooldowns under
        -- Death Wish, and the three stances.
        extra_9         = { { spell = "CLEAVE", attack = true } },
        extra_10        = { "SWEEPING_STRIKES" },
        extra_8         = { "DEMORALIZING_SHOUT" },
        extra_7         = { "THUNDER_CLAP" },
        extra_11        = {
            { spell = "RECKLESSNESS", form = "BERSERKER_STANCE", cond = "harm,nodead" },
            { spell = "RETALIATION", form = "BATTLE_STANCE", cond = "harm,nodead" },
        },
        extra_12        = { "CHALLENGING_SHOUT" },
        extra_13        = { "BATTLE_STANCE" },
        extra_14        = { "DEFENSIVE_STANCE" },
        extra_15        = { "BERSERKER_STANCE" },
    },
}
