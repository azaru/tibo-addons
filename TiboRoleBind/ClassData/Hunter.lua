-- Hunter spell table for WoW Forever. License: GPL-3.0-or-later.
-- Format: see ClassData/Rogue.lua.
--
-- IDs checked against wowhead.com/forever on 2026-11-24 (page opened, name
-- matched; the pages do not show the rank, so "rank 1" is assumed from the
-- Classic rank 1 ID).
-- The hunter has no interrupt: the role holds Scatter Shot (disorient).
-- Pet abilities are not listed: the spellbook check only sees player spells.
-- TODO: the only Forever source with pet ability IDs is warcrafttavern.com's
-- pet families guide (beta tests, no ranks, no word on which are manual);
-- nothing is bound. Auto Shot 75 (method.gg) and Shoot Crossbow 7919 (a
-- Classic ID, the wiki) are not bound either; Kill Command is not on any
-- page read.
-- Wyvern Sting is on neither the wiki's nor method.gg's Forever list.
-- Cross-checked against method.gg/wow-forever/all-class-spells/hunter, which
-- marks rank 1 entries; it agrees on every ID below.
-- Strider Kick, Sniper Shot, Summon Hawk (new talents) and Tranquilizing
-- Shot come from the wiki and method.gg; their Wowhead pages were not opened.
-- Trueshot Aura is a talent with several ranks, not a conflict: 1299346 is
-- rank 1 (method.gg; 1299348 rank 2, 19506 rank 3, 20905 and 20906 ranks 4
-- and 5). Listed; no role takes it (docs/research-phase7.md, B.4).
-- A.3: Raptor Strike stops resolving in builder once Arcane Shot is known;
-- the Survival guide uses it in melee range, so it is also the fallback of
-- extra_2 for a hunter without Strider Kick.
-- 2026-11-25 (docs/research-phase5.md): Strider Kick is a plain melee
-- strike, not an interrupt.
-- TODO (sources disagree): Intimidation (19577, rank 1, level 30, talent):
-- Blizzard and the Tavern hunter guide say a guaranteed pet crit only, the
-- Tavern Beast Mastery guide adds a stun, and so did the wiki. It stays in
-- stun_main; check in game.

TiboRoleBindClassData = TiboRoleBindClassData or {}

TiboRoleBindClassData.HUNTER = {
    -- Tree names in talent tab order, as Hekili_Hunter v0.11.0 lists them. No
    -- candidate depends on the tree here: the selector only feeds Hekili.
    specs = { "Beast Mastery", "Marksmanship", "Survival" },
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
        TRUESHOT_AURA         = { id = 1299346, talent = true }, -- rank 1 (method.gg)
        STRIDER_KICK          = { id = 1317257, talent = true },
        SNIPER_SHOT           = { id = 1310687, talent = true },
        SUMMON_HAWK           = { id = 1293241, talent = true },
        TRANQUILIZING_SHOT    = { id = 19801 },
        CALL_PET              = { id = 883 }, -- Hekili_Hunter v0.11.0 only
        REVIVE_PET            = { id = 982 }, -- Hekili_Hunter v0.11.0 only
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
        -- Free slots, by the key the default layout gives each (2026-11-28):
        -- 1 F, 2 the mouse button by the left click (far), 3 T, 4 G, 5 "5",
        -- 6 V, 7 X, 8 Z, then the Shift layer: 9 T, 10 R, 11 F, 12 "2", 13 C,
        -- 14 V, 15 X. Older comments below may name a slot by its old number.
        extra_1         = { { spell = "SNIPER_SHOT", attack = true }, { spell = "MONGOOSE_BITE", attack = true } },
        -- Raptor Strike never resolves in builder (Arcane Shot comes first);
        -- the Survival guide uses it in melee (research-phase7.md, A.3).
        extra_2         = { { spell = "STRIDER_KICK", attack = true }, { spell = "RAPTOR_STRIKE", attack = true } },
        extra_3         = { { spell = "SUMMON_HAWK", attack = true } },
        extra_4         = { "IMMOLATION_TRAP" },
        extra_7         = { { spell = "TRANQUILIZING_SHOT", stopcasting = true }, "VIPER_STING" },
        extra_8         = { "FLARE", "SCARE_BEAST" },
        -- Shift layer (2026-11-27): the other version of the key underneath,
        -- cooldowns and preparation, so every spell Hekili's priorities ask
        -- for has a key. `solo` candidates only count with chaining off.
        extra_9         = { { spell = "RAPTOR_STRIKE", attack = true } },
        extra_11        = { { spell = "MONGOOSE_BITE", attack = true } },
        extra_5         = { { spell = "RAPID_FIRE", cond = "harm,nodead" } },
        extra_13        = { "CALL_PET" },
        extra_14        = { "REVIVE_PET" },
        extra_15        = { { spell = "ASPECT_OF_THE_BEAST", toggle = true } },
    },
}
