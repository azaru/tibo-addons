-- Paladin spell table for WoW Forever. License: GPL-3.0-or-later.
-- Format: see ClassData/Rogue.lua.
--
-- IDs checked against wowhead.com/forever on 2026-11-24.
-- Forever has no paladin interrupt and no offensive cooldown; Avenging Wrath
-- and Blessing of Sanctuary/Light/Salvation do not exist.
-- Cross-checked on 2026-11-24 against
-- method.gg/wow-forever/all-class-spells/paladin, which marks rank 1
-- entries. It agrees on every ID below except two:
--   * Seal of Righteousness: 21084 on Wowhead, 20154 on method.gg. Both are
--     listed as candidates, since either resolves to the same spell name.
--   * Holy Shock: 20473 on Wowhead, 1311606 on method.gg (unassigned).
-- TODO (method.gg only, not listed): Seal of Fury 1311649, Seal of Wisdom
-- 20166, Summon Warhorse 13819 / 1279399, Summon Charger 23214 / 1296534,
-- new talents Oath of Light, Swift Judgement, Templar's Bulwark, Light's Vigil.
-- 2026-11-25 (docs/research-phase5.md): Holy Shock 1311606 is rank 1
-- (20473 is rank 2, level 40). Hammer of Justice is a stun, Repentance an
-- incapacitate, Cleanse a dispel, Blessing of Protection an immunity and
-- Hammer of Wrath an execute: the roles follow that now. The class mounts
-- fill the mount role.

RoleBindClassData = RoleBindClassData or {}

RoleBindClassData.PALADIN = {
    autoAttack = true,
    spells = {
        HAMMER_OF_JUSTICE      = { id = 853 },
        REPENTANCE             = { id = 20066, talent = true },
        PURIFY                 = { id = 1152 },
        CLEANSE                = { id = 4987 },
        DIVINE_SHIELD          = { id = 642 },
        DIVINE_PROTECTION      = { id = 498 },
        LAY_ON_HANDS           = { id = 633 },
        BLESSING_OF_FREEDOM    = { id = 1044 },
        BLESSING_OF_PROTECTION = { id = 1022 },
        FLASH_OF_LIGHT         = { id = 19750 },
        HOLY_LIGHT             = { id = 635 },
        HOLY_STRIKE            = { id = 679 },
        JUDGEMENT              = { id = 20271 },
        SEAL_OF_RIGHTEOUSNESS  = { id = 21084 },
        SEAL_OF_RIGHTEOUSNESS_M = { id = 20154 }, -- method.gg's rank 1 ID
        SEAL_OF_THE_CRUSADER   = { id = 21082 },
        SEAL_OF_JUSTICE        = { id = 20164 },
        SEAL_OF_LIGHT          = { id = 20165 },
        SEAL_OF_COMMAND        = { id = 20375, talent = true },
        EXORCISM               = { id = 879 },
        HAMMER_OF_WRATH        = { id = 24275 },
        CONSECRATION           = { id = 26573 },
        BLESSING_OF_MIGHT      = { id = 19740 },
        BLESSING_OF_WISDOM     = { id = 19742 },
        BLESSING_OF_KINGS      = { id = 20217 },
        BLESSING_OF_SACRIFICE  = { id = 6940 },
        HOLY_SHOCK             = { id = 1311606, talent = true },
        DIVINE_FAVOR           = { id = 20216, talent = true },
        RIGHTEOUS_FURY         = { id = 25780 },
        HOLY_WRATH = { id = 2812 },
        HOLY_SHIELD = { id = 20925, talent = true },
        TEMPLARS_BULWARK = { id = 1311015, talent = true }, -- new in Forever
        SEAL_OF_WISDOM = { id = 20166 },
        SUMMON_WARHORSE = { id = 13819 }, -- Alliance, method.gg only
        SUMMON_WARHORSE_H = { id = 1279399 }, -- Horde, method.gg only
        SUMMON_CHARGER = { id = 23214 }, -- Alliance, method.gg only
        SUMMON_FORSAKEN_CHARGER = { id = 1296534 }, -- Horde, method.gg only
    },
    roles = {
        -- The paladin has no interrupt: the role stays empty and the stun is
        -- what stops a cast. No instant short control either.
        stun_main       = { { spell = "HAMMER_OF_JUSTICE", stopcasting = true, mouseover = "harm" } },
        -- Long cooldowns are guarded so a stray press cannot waste them:
        -- defensive ones need combat, offensive ones a live enemy target.
        defensive_major = {
            { spell = "DIVINE_SHIELD", stopcasting = true, cond = "combat" },
            { spell = "TEMPLARS_BULWARK", cond = "combat" },
            -- Until Divine Shield is learned (level 34).
            { spell = "DIVINE_PROTECTION", stopcasting = true, cond = "combat" },
        },
        panic           = { { spell = "LAY_ON_HANDS", stopcasting = true, mouseover = "help", cond = "combat" } },
        mobility        = { { spell = "BLESSING_OF_FREEDOM", mouseover = "help" } },
        cc_long         = { { spell = "REPENTANCE", mouseover = "harm" } },
        defensive_minor = { { spell = "FLASH_OF_LIGHT", target = "player" } },
        -- In Forever Judgement skips the global cooldown and keeps the seal
        -- (guides), so it rides along with every strike.
        builder         = { { spell = "HOLY_STRIKE", first = "JUDGEMENT" } },
        finisher        = { "JUDGEMENT" },
        maintain_buff   = { "SEAL_OF_COMMAND", "SEAL_OF_RIGHTEOUSNESS", "SEAL_OF_RIGHTEOUSNESS_M" },
        dot             = { { spell = "EXORCISM", first = "JUDGEMENT" } },
        -- Guides: Seal of the Crusader before the pull, then Judgement.
        opener          = { "SEAL_OF_THE_CRUSADER" },
        aoe             = { { spell = "CONSECRATION", attack = true } },
        utility         = { { spell = "CLEANSE", mouseover = "help" }, { spell = "PURIFY", mouseover = "help" } },
        mount           = { "SUMMON_CHARGER", "SUMMON_FORSAKEN_CHARGER", "SUMMON_WARHORSE", "SUMMON_WARHORSE_H" },
        self_heal_ooc   = { "HOLY_LIGHT" },
        -- Free slots: abilities with no role of their own, most used first
        -- (docs/research-phase5.md). A design choice; each character can
        -- replace them in the Roles tab.
        extra_1         = { "HOLY_SHOCK" },
        extra_2         = { { spell = "HAMMER_OF_WRATH", first = "JUDGEMENT" } },
        extra_3         = { { spell = "BLESSING_OF_PROTECTION", mouseover = "help" } },
        extra_4         = { { spell = "BLESSING_OF_KINGS", mouseover = "help" }, { spell = "BLESSING_OF_MIGHT", mouseover = "help" } },
        extra_5         = { { spell = "HOLY_SHIELD", gear = "shield" }, "HOLY_WRATH" },
        extra_6         = { "DIVINE_FAVOR", "SEAL_OF_WISDOM" },
    },
}
