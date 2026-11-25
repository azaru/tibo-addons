-- Hunter spell table for WoW Forever. License: GPL-3.0-or-later.
-- Format: see ClassData/Rogue.lua.
--
-- IDs checked against wowhead.com/forever on 2026-11-24 (page opened, name
-- matched; the pages do not show the rank, so "rank 1" is assumed from the
-- Classic rank 1 ID).
-- The hunter has no interrupt: the role holds Scatter Shot (disorient).
-- Pet abilities are not listed: the spellbook check only sees player spells.
-- Wyvern Sting is on neither the wiki's nor method.gg's Forever list.
-- Cross-checked against method.gg/wow-forever/all-class-spells/hunter, which
-- marks rank 1 entries; it agrees on every ID below.
-- Strider Kick, Sniper Shot, Summon Hawk (new talents) and Tranquilizing
-- Shot come from the wiki and method.gg; their Wowhead pages were not opened.
-- TODO (sources disagree, not listed): Trueshot Aura is 19506 on Wowhead,
-- 1299346 on method.gg.
-- 2026-11-25 (docs/research-phase5.md): Strider Kick is a plain melee
-- strike, not an interrupt.
-- TODO (sources disagree): Intimidation (19577) reads as a crit buff on its
-- Wowhead Forever page and as a 3 s pet stun (plus crit) on the wiki, whose
-- page may be out of date. It is in stun_main on the wiki's word; check in
-- game.

RoleBindClassData = RoleBindClassData or {}

RoleBindClassData.HUNTER = {
    petAttack = true, -- attack macros also send the pet
    autoAttack = true,
    spells = {
        RAPTOR_STRIKE         = { id = 2973 },
        ARCANE_SHOT           = { id = 3044 },
        MULTI_SHOT            = { id = 2643 },
        AIMED_SHOT            = { id = 19434 },
        MONGOOSE_BITE         = { id = 1495 },
        SERPENT_STING         = { id = 1978 },
        SCORPID_STING         = { id = 3043 },
        VIPER_STING           = { id = 3034 },
        VOLLEY                = { id = 1510 },
        CONCUSSIVE_SHOT       = { id = 5116 },
        WING_CLIP             = { id = 2974 },
        FREEZING_TRAP         = { id = 1499 },
        FROST_TRAP            = { id = 13809 },
        IMMOLATION_TRAP       = { id = 13795 },
        EXPLOSIVE_TRAP        = { id = 13813 },
        SCARE_BEAST           = { id = 1513 },
        DISTRACTING_SHOT      = { id = 20736 },
        DISENGAGE             = { id = 781 },
        FLARE                 = { id = 1543 },
        RAPID_FIRE            = { id = 3045 },
        FEIGN_DEATH           = { id = 5384 },
        HUNTERS_MARK          = { id = 1130 },
        ASPECT_OF_THE_MONKEY  = { id = 13163 },
        ASPECT_OF_THE_HAWK    = { id = 13165 },
        ASPECT_OF_THE_CHEETAH = { id = 5118 },
        ASPECT_OF_THE_BEAST   = { id = 13161 },
        ASPECT_OF_THE_PACK    = { id = 13159 },
        ASPECT_OF_THE_WILD    = { id = 20043 },
        MEND_PET              = { id = 136 },
        DETERRENCE            = { id = 19263, talent = true },
        COUNTERATTACK         = { id = 19306, talent = true },
        INTIMIDATION          = { id = 19577, talent = true },
        BESTIAL_WRATH         = { id = 19574, talent = true },
        SCATTER_SHOT          = { id = 19503, talent = true },
        STRIDER_KICK          = { id = 1317257, talent = true },
        SNIPER_SHOT           = { id = 1310687, talent = true },
        SUMMON_HAWK           = { id = 1293241, talent = true },
        TRANQUILIZING_SHOT    = { id = 19801 },
    },
    roles = {
        interrupt       = { { spell = "SCATTER_SHOT", mouseover = "harm" } },
        -- Intimidation makes the pet stun on its next hit (wiki): needs a pet
        -- that is attacking the target.
        stun_main       = { { spell = "INTIMIDATION", cond = "harm,nodead" } },
        cc_quick        = { "CONCUSSIVE_SHOT" },
        -- Long cooldowns are guarded so a stray press cannot waste them:
        -- defensive ones need combat, offensive ones a live enemy target.
        defensive_major = { { spell = "DETERRENCE", cond = "combat" } },
        panic           = { { spell = "FEIGN_DEATH", stopcasting = true } },
        mobility        = { "ASPECT_OF_THE_CHEETAH" },
        cc_long         = { "FREEZING_TRAP" },
        defensive_minor = { "DISENGAGE" },
        builder         = { "ARCANE_SHOT", "RAPTOR_STRIKE" },
        finisher        = { "AIMED_SHOT" },
        maintain_buff   = { { spell = "ASPECT_OF_THE_HAWK", toggle = true }, { spell = "ASPECT_OF_THE_MONKEY", toggle = true } },
        dot             = { "SERPENT_STING" },
        opener          = { { spell = "HUNTERS_MARK", attack = true } },
        aoe             = { { spell = "MULTI_SHOT", attack = true } },
        cd_offensive    = {
            { spell = "BESTIAL_WRATH", cond = "harm,nodead" },
            { spell = "RAPID_FIRE", cond = "harm,nodead" },
        },
        utility         = { { spell = "WING_CLIP", attack = true } },
        self_heal_ooc   = { "MEND_PET" },
        -- Free slots: abilities with no role of their own, most used first
        -- (docs/research-phase5.md). A design choice; each character can
        -- replace them in the Roles tab.
        extra_1         = { { spell = "SNIPER_SHOT", attack = true }, { spell = "MONGOOSE_BITE", attack = true } },
        extra_2         = { { spell = "STRIDER_KICK", attack = true } },
        extra_3         = { { spell = "SUMMON_HAWK", attack = true } },
        extra_4         = { "IMMOLATION_TRAP" },
        extra_5         = { { spell = "TRANQUILIZING_SHOT", stopcasting = true }, "VIPER_STING" },
        extra_6         = { "FLARE", "SCARE_BEAST" },
    },
}
