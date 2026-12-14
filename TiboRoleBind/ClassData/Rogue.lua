-- Rogue spell table for WoW Forever. License: GPL-3.0-or-later.
--
-- This file is self-contained on purpose: it only touches the global
-- TiboRoleBindClassData table, so another addon can ship a copy of it.
--
-- spells: key -> { id = <rank 1 spell ID>, talent = true|nil }
--   Casting by name always casts the highest known rank, so one ID per spell
--   is enough to get the localized name.
-- roles:  role -> ordered candidates; the first one the character knows wins.
--   A candidate is a spell key, or
--   { spell = key, target = unit, form = F, stealth = true }.
--   `gear` ("dagger" or "shield") skips the candidate unless the character
--   wears it (detected, or set by hand in the Roles tab). The table's
--   `gear` list names the kinds the class uses, for that selector.
--   `spec` (1..3) skips the candidate unless the character's talent tree is
--   that one (the most points spent, or set by hand in the Roles tab); with
--   the tree unknown the candidate is skipped. The table's `specs` lists the
--   three tree names, in talent window order, and shows that selector.
--   Macro options of a candidate, taken from the Forever macro guides
--   (docs/research-phase6.md):
--     first       = key or list: spells tried on their own /cast line
--                   before this one (reactive or off the global cooldown)
--     npcFirst    = key or list: spells cast on their own /cast line before
--                   this one, on the target, only while the General setting
--                   (`npcFirst`) is on and the target is a live enemy that
--                   is neither a player nor controlled by one; the keys
--                   follow the target out of combat only. Not tied to
--                   chaining (`first`). Only for a clause cast on the target.
--                   The line has the clause's condition and `harm,nodead`.
--     npcFirstCond = extra condition of that line alone, e.g. "stealth" on
--                    a strike cast in and out of stealth
--     sequence    = key or list: spells cast by the next presses, after
--                   this one (/castsequence); `reset` = seconds without a
--                   press that start it over
--     stopcasting = true: "/stopcasting" first (interrupts, emergencies)
--     stopattack  = true: "/stopattack" first (control that breaks on damage)
--     cancelform  = true: "/cancelform" first (caster spells from a form)
--     toggle      = true: cast as "!Name", never toggled off by a re-press
--     channel     = true: not recast while it is being channelled
--     mouseover   = "harm" | "help" | "any": the unit under the cursor first, then
--                   the target (and yourself for "help" and "any", "any"
--                   being a spell cast on friend and enemy); a General setting
--                   turns this off
--     cond        = extra macro condition, e.g. "combat" / "nocombat"
--     attack      = true: the target and auto-attack lines of builder,
--                   finisher and dot, for a strike in another role
--     pet         = true: a pet ability, known through the pet's spellbook
--   The table's `petAttack = true` also sends the pet in those attack lines.
--   The table's `autoAttack = true` adds "/startattack" to the builder,
--   finisher and dot macros (melee classes and the hunter).
--   `stealth` restricts the candidate to stealth (rogue Stealth, druid
--   Prowl) through the [stealth] macro condition; it combines with `form`
--   and follows the same rules.
--   `form` (a stance/form spell key, or a list of them) restricts the
--   candidate to that stance or form: the role then casts the first known
--   candidate of the current form, else the first known one without `form`.
--   The search stops at the first known candidate without `form`, so
--   candidates listed after it are only fallbacks for when it is unknown.
--
-- IDs checked against wowhead.com/forever on 2026-11-24.
-- Cross-checked on 2026-11-24 against
-- method.gg/wow-forever/all-class-spells/rogue, which marks rank 1 entries.
-- It agrees on every ID below.
-- Venom is not on method.gg's list.
-- Death Mark 1316709 (rank 1, level 40, talent) is verified on method.gg
-- (other ranks 1325756-1325758); the wiki puts it in Subtlety
-- (docs/research-phase7.md, B.4).
-- TODO (sources disagree on Mutilate): 399956 is rank 1 on method.gg (1241582
-- is its rank 2); warcrafttavern.com links 1310707, with no rank. 399956 is
-- listed as before; not settled.
-- 2026-11-25 (docs/research-phase5.md): Shank's two IDs are ranks of one
-- spell (1329283 = rank 1, 1329549 = rank 2, warcraft.wiki.gg); rank 1 is
-- listed. Mutilate, Death Mark and the talents added then come from
-- method.gg and the wiki.
-- TODO: Garrote needs to be behind the target and Vanish needs a reagent
-- (guides); neither is checked.
-- TODO (docs/research-phase7.md, A.3; depend on weapon, position or build,
-- not on the tree): Combat guides use Backstab with a dagger and Sinister
-- Strike otherwise (the table puts Sinister Strike first); the Assassination
-- guide says not to use Rupture while the dot role resolves to it.

TiboRoleBindClassData = TiboRoleBindClassData or {}

TiboRoleBindClassData.ROGUE = {
    -- Tree names in talent tab order, as Hekili_Rogue v0.11.0 lists them. No
    -- candidate depends on the tree here: the selector only feeds Hekili.
    specs = { "Assassination", "Combat", "Subtlety" },
    autoAttack = true,
    gear = { "dagger" },
    spells = {
        KICK            = { id = 1766 },
        KIDNEY_SHOT     = { id = 408 },
        GOUGE           = { id = 1776 },
        EVASION         = { id = 5277 },
        VANISH          = { id = 1856 },
        SPRINT          = { id = 2983 },
        BLIND           = { id = 2094 },
        FEINT           = { id = 1966 },
        SINISTER_STRIKE = { id = 1752 },
        BACKSTAB        = { id = 53 },
        EVISCERATE      = { id = 2098 },
        SLICE_AND_DICE  = { id = 5171 },
        RUPTURE         = { id = 1943 },
        GARROTE         = { id = 703 },
        CHEAP_SHOT      = { id = 1833 },
        AMBUSH          = { id = 8676 },
        BLADE_FLURRY    = { id = 13877, talent = true },
        ADRENALINE_RUSH = { id = 13750, talent = true },
        COLD_BLOOD      = { id = 14177, talent = true },
        SAP             = { id = 6770 },
        STEALTH         = { id = 1784 },
        SHANK           = { id = 1329283 },
        MUTILATE = { id = 399956, talent = true },
        HEMORRHAGE = { id = 16511, talent = true },
        GHOSTLY_STRIKE = { id = 14278, talent = true },
        RIPOSTE = { id = 14251, talent = true },
        DEATH_MARK = { id = 1316709, talent = true },
        PREMEDITATION = { id = 14183, talent = true },
        PREPARATION = { id = 14185, talent = true },
        EXPOSE_ARMOR = { id = 8647 },
        DISTRACT = { id = 1725 },
        -- TODO: 921 is the Classic ID, not checked against a Forever page.
        PICK_POCKET = { id = 921 },
    },
    roles = {
        interrupt       = { { spell = "KICK", mouseover = "harm" } },
        stun_main       = { { spell = "CHEAP_SHOT", stealth = true, npcFirst = "PICK_POCKET" }, "KIDNEY_SHOT" },
        cc_quick        = { { spell = "GOUGE", stopattack = true } },
        -- Long cooldowns are guarded so a stray press cannot waste them:
        -- defensive ones need combat, offensive ones a live enemy target.
        defensive_major = { { spell = "EVASION", cond = "combat" } },
        -- Vanish only in combat and out of stealth, so it is never wasted;
        -- out of combat the same key just enters Stealth.
        panic           = {
            { spell = "VANISH", cond = "combat,nostealth", stopattack = true },
            { spell = "STEALTH", cond = "nostealth" },
        },
        mobility        = { "SPRINT" },
        cc_long         = { { spell = "BLIND", stopattack = true, mouseover = "harm" } },
        defensive_minor = { "FEINT" },
        -- Mutilate (Assassination) and Hemorrhage (Subtlety) replace Sinister
        -- Strike for whoever has the talent. Riposte is tried first: it only
        -- goes off after a parry. Pick Pocket in stealth (see opener).
        builder         = {
            { spell = "MUTILATE", npcFirst = "PICK_POCKET", npcFirstCond = "stealth" },
            { spell = "HEMORRHAGE", npcFirst = "PICK_POCKET", npcFirstCond = "stealth" },
            { spell = "SINISTER_STRIKE", first = "RIPOSTE", npcFirst = "PICK_POCKET", npcFirstCond = "stealth" },
            { spell = "BACKSTAB", npcFirst = "PICK_POCKET", npcFirstCond = "stealth" },
        },
        finisher        = { "EVISCERATE" },
        maintain_buff   = { "SLICE_AND_DICE" },
        -- Garrote is on Ghostly Strike's key (extra_2), at the player's request.
        dot             = { "RUPTURE" },
        -- Out of stealth the opener key enters stealth. In stealth: Ambush
        -- with a dagger (the stun key already has Cheap Shot), else Cheap Shot.
        -- TODO: the dagger requirement is the Classic one, not read from a
        -- Forever page. Backstab also needs a dagger, and to be behind the
        -- target, so it stays a fallback.
        -- Pick Pocket goes first, with the General setting on (`npcFirst`), at
        -- the player's request ("always from stealth, except in PvP"): on the
        -- stealth openers (here, Cheap Shot on the stun key, Garrote) and, in
        -- stealth only, on the direct strikes (builder, Shank, Death Mark).
        -- Not before Sap: that goes to the unit under the cursor, Pick Pocket
        -- to the target. Nor before finishers, control or buffs. Seen in game
        -- (2026-12-14): Pick Pocket and Cheap Shot, and Pick Pocket and
        -- Ambush, both go off on one press; on a beast Pick Pocket is refused
        -- ("No pockets to pick") and Ambush still goes off. TODO: not seen
        -- with a builder, Shank or Death Mark, nor on a target already picked.
        opener          = {
            { spell = "AMBUSH", stealth = true, gear = "dagger", npcFirst = "PICK_POCKET" },
            { spell = "CHEAP_SHOT", stealth = true, npcFirst = "PICK_POCKET" },
            "STEALTH",
        },
        aoe             = { { spell = "BLADE_FLURRY", cond = "harm,nodead" } },
        cd_offensive    = {
            { spell = "ADRENALINE_RUSH", cond = "harm,nodead" },
            { spell = "COLD_BLOOD", cond = "harm,nodead" },
        },
        -- Sap only works from stealth. Out of combat the key enters Stealth
        -- first, so a press before stealth registers cannot spend combo
        -- points; in combat it casts Expose Armor.
        utility         = {
            { spell = "SAP", stealth = true, mouseover = "harm" },
            { spell = "STEALTH", cond = "nocombat,nostealth" },
            "EXPOSE_ARMOR",
        },
        -- self_heal_ooc: bandage item, set per character in the Roles tab
        -- Free slots: abilities with no role of their own, most used first
        -- (docs/research-phase5.md). A design choice; each character can
        -- replace them in the Roles tab.
        -- Free slots, by the key the default layout gives each (2026-11-28):
        -- 1 F, 2 the mouse button by the left click (far), 3 T, 4 G, 5 "5",
        -- 6 V, 7 X, 8 Z, then the Shift layer: 9 T, 10 R, 11 F, 12 "2", 13 C,
        -- 14 V, 15 X. Older comments below may name a slot by its old number.
        extra_1         = { { spell = "SHANK", attack = true, npcFirst = "PICK_POCKET", npcFirstCond = "stealth" } },
        -- Ghostly Strike's landing lets the next Garrote go without Stealth
        -- (7 s, one charge; Hekili_Rogue, aura 1329326), which no macro
        -- condition can see, and a Garrote refused for lack of Stealth blocks
        -- the casts after it (seen in game). So out of stealth the key is a
        -- sequence: Ghostly Strike, then Garrote on the next press, starting
        -- over after the aura's 7 s without a press.
        -- TODO: a Ghostly Strike that does not land leaves the key on a
        -- Garrote the game refuses until 7 s pass without a press.
        -- In stealth the key casts Garrote, with or without the talent.
        extra_2         = {
            { spell = "GARROTE", stealth = true, npcFirst = "PICK_POCKET" },
            { spell = "GHOSTLY_STRIKE", attack = true, sequence = "GARROTE", reset = 7 },
            { spell = "RIPOSTE", attack = true },
        },
        extra_3         = {
            { spell = "DEATH_MARK", attack = true, npcFirst = "PICK_POCKET", npcFirstCond = "stealth" },
        },
        -- Premeditation alone: Hekili Forever asks for it out of stealth too
        -- (it gives the spell no Stealth requirement; not checked in game),
        -- and a key shared with Preparation spent that one instead.
        extra_4         = { "PREMEDITATION" },
        -- Pick Pocket only works from stealth; out of it the key casts
        -- Preparation, guarded like the other long cooldowns. Not on the last
        -- plain free slot (extra_8): that is where a rogue's racial lives.
        extra_6         = { { spell = "PICK_POCKET", stealth = true }, { spell = "PREPARATION", cond = "combat" } },
        extra_7         = { "DISTRACT" },
        -- Shift layer (2026-11-27): the other version of the key underneath,
        -- cooldowns and preparation, so every spell Hekili's priorities ask
        -- for has a key. `solo` candidates only count with chaining off.
        extra_9         = { { spell = "RIPOSTE", solo = true, attack = true } },
        extra_5         = { { spell = "COLD_BLOOD", cond = "harm,nodead" } },
    },
}
