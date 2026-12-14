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
-- 2026-11-25 (docs/research-phase7.md): Seal of Fury 1311649 (rank 1, level
-- 10, not a talent: method.gg, Blizzard, Tavern) is the tank seal and goes
-- first in maintain_buff for the Protection tree (`spec = 2`). `specs` names
-- the trees for the Roles tab selector. Seal of Wisdom and the mounts are
-- listed (method.gg).
-- TODO: the 1/2/3 order is the Classic one (every source agrees, none says
-- "Forever's window"); check with the selector and in game.
-- New talents (docs/research-phase8.md, part 9): Swift Judgement 1310994
-- (Protection, a second Judgement on its own 60 s cooldown, used to taunt
-- again; method.gg, Tavern and Hekili_Paladin v0.11.0 agree) skips the global
-- cooldown too, so it rides along with the builder after Judgement, at the
-- player's request. Not listed: Oath of
-- Light 1328548 (Holy, a heal also reaches a second ally; whether it is cast
-- is not stated).
-- TODO (sources disagree): Light's Vigil, Holy's area heal, is 1310911 on
-- method.gg and 1310909 in Tavern's guide.
-- The paladin has no taunt of its own: the Tavern guide taunts with
-- Judgement under Seal of Fury.
-- TODO: Seal of Command (20375) is `talent = true` on a search summary only;
-- method.gg marks rank 1 as "not a talent". If it is a base spell,
-- maintain_buff picks it for every tree: check with a non-Retribution
-- paladin of level 20 or more.
-- TODO: Holy has no seal prescribed (Blizzard); nothing is set for it.
-- 2026-11-25 (docs/research-phase5.md): Holy Shock 1311606 is rank 1
-- (20473 is rank 2, level 40). Hammer of Justice is a stun, Repentance an
-- incapacitate, Cleanse a dispel, Blessing of Protection an immunity and
-- Hammer of Wrath an execute: the roles follow that now. The class mounts
-- fill the mount role.

TiboRoleBindClassData = TiboRoleBindClassData or {}

TiboRoleBindClassData.PALADIN = {
    gear = { "shield" },
    autoAttack = true,
    specs = { "Holy", "Protection", "Retribution" },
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
        SEAL_OF_FURY           = { id = 1311649 }, -- rank 1 (method.gg); 1311656 rank 2, 20163 rank 3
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
        SWIFT_JUDGEMENT = { id = 1310994, talent = true }, -- new in Forever
        SEAL_OF_WISDOM = { id = 20166 },
        RETRIBUTION_AURA = { id = 7294 }, -- Hekili_Paladin v0.11.0 only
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
        defensive_minor = { { spell = "FLASH_OF_LIGHT", mouseover = "help" } },
        -- In Forever Judgement skips the global cooldown and keeps the seal
        -- (guides), so it rides along with every strike.
        builder         = { { spell = "HOLY_STRIKE", first = { "JUDGEMENT", "SWIFT_JUDGEMENT" } } },
        -- The execute is the finisher; Judgement already rides along with the
        -- builder, and holds the key until Hammer of Wrath is learned (44).
        finisher        = { { spell = "JUDGEMENT", solo = true }, { spell = "HAMMER_OF_WRATH", first = "JUDGEMENT" }, "JUDGEMENT" },
        cd_offensive    = { { spell = "SWIFT_JUDGEMENT", solo = true } },
        maintain_buff   = { { spell = "SEAL_OF_FURY", spec = 2 }, "SEAL_OF_COMMAND", "SEAL_OF_RIGHTEOUSNESS", "SEAL_OF_RIGHTEOUSNESS_M" },
        dot             = { { spell = "EXORCISM", first = "JUDGEMENT" } },
        -- Guides: Seal of the Crusader before the pull, then Judgement.
        opener          = { "SEAL_OF_THE_CRUSADER" },
        aoe             = { { spell = "CONSECRATION", attack = true } },
        utility         = { { spell = "CLEANSE", mouseover = "help" }, { spell = "PURIFY", mouseover = "help" } },
        mount           = { "SUMMON_CHARGER", "SUMMON_FORSAKEN_CHARGER", "SUMMON_WARHORSE", "SUMMON_WARHORSE_H" },
        self_heal_ooc   = { { spell = "HOLY_LIGHT", mouseover = "help" } },
        -- Free slots: abilities with no role of their own, most used first
        -- (docs/research-phase5.md). A design choice; each character can
        -- replace them in the Roles tab.
        -- Free slots, by the key the default layout gives each (2026-11-28):
        -- 1 F, 2 the mouse button by the left click (far), 3 T, 4 G, 5 "5",
        -- 6 V, 7 X, 8 Z, then the Shift layer: 9 T, 10 R, 11 F, 12 "2", 13 C,
        -- 14 V, 15 X. Older comments below may name a slot by its old number.
        -- Holy Shock heals a friend and hurts an enemy.
        extra_1         = { { spell = "HOLY_SHOCK", mouseover = "any" } },
        -- Hammer of Wrath moved to the finisher; the tank's threat buff takes
        -- the slot for the Protection tree, and it stays empty for the others.
        extra_7         = { { spell = "RIGHTEOUS_FURY", spec = 2 } },
        extra_3         = { { spell = "BLESSING_OF_PROTECTION", mouseover = "help" } },
        extra_4         = { { spell = "BLESSING_OF_KINGS", mouseover = "help" }, { spell = "BLESSING_OF_MIGHT", mouseover = "help" } },
        extra_2         = { { spell = "HOLY_SHIELD", gear = "shield" }, "HOLY_WRATH" },
        extra_6         = { "DIVINE_FAVOR", "SEAL_OF_WISDOM" },
        -- Shift layer (2026-11-27): the other version of the key underneath,
        -- cooldowns and preparation, so every spell Hekili's priorities ask
        -- for has a key. `solo` candidates only count with chaining off.
        -- Hammer of Wrath's key with chaining off: a slot of its own, since
        -- Holy Shield takes free slot 2 whenever a shield is worn.
        extra_9         = { { spell = "HAMMER_OF_WRATH", solo = true } },
        extra_12        = { "SEAL_OF_RIGHTEOUSNESS", "SEAL_OF_RIGHTEOUSNESS_M" },
        extra_13        = { "RETRIBUTION_AURA" },
        extra_5         = { { spell = "TEMPLARS_BULWARK", cond = "combat" } },
    },
}
