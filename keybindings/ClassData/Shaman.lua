-- Shaman spell table for WoW Forever. License: GPL-3.0-or-later.
-- Format: see ClassData/Rogue.lua.
--
-- Sources, 2026-11-24:
--   * wowhead.com/forever spell page opened, name matched (rank not shown);
--   * method.gg/wow-forever/all-class-spells/shaman, which marks rank 1
--     entries. It agrees with every Wowhead ID below. Entries marked
--     "method.gg only" were not opened on Wowhead (requests were refused);
--   * warcraft.wiki.gg ability pages, whose /forever/ links carry the same
--     IDs as method.gg for all of those except Grounding Totem, Cure Poison,
--     Cure Disease and Nature's Swiftness (no Forever link there).
-- The shaman has no stun: that role stays empty. No offensive cooldown was
-- identified (Elemental Mastery and Bloodlust are on neither list).
-- Water Shield, Riptide and Fire Nova use Forever-specific IDs.
-- Not listed: Call of the Elements/Ancestors/Spirits (66842-66844, each
-- places a set of totems), Totemic Call (437009, moves totems to you).
-- TODO: what the talent Rage of the Farseer (425336) does.
-- 2026-11-25 (docs/research-phase5.md): Rage of the Farseer (wiki: +30%
-- attack speed, 3 min) fills cd_offensive.
-- TODO: Fire Nova needs a Fire totem already down; that is not checked.
-- TODO (docs/research-phase7.md, A.2): Elemental's defining spell is Lava
-- Burst 408490, seen only in a warcrafttavern.com guide link (no rank, not on
-- method.gg); not listed until a second source shows it. It would be a talent
-- (31 points, Blizzard) in front of Lightning Bolt in builder.

RoleBindClassData = RoleBindClassData or {}

RoleBindClassData.SHAMAN = {
    -- Tree names in talent tab order, as Hekili_Shaman v0.11.0 lists them. No
    -- candidate depends on the tree here: the selector only feeds Hekili.
    specs = { "Elemental", "Enhancement", "Restoration" },
    autoAttack = true,
    spells = {
        LIGHTNING_BOLT          = { id = 403 },
        EARTH_SHOCK             = { id = 8042 },
        EARTHBIND_TOTEM         = { id = 2484 },
        STONECLAW_TOTEM         = { id = 5730 },
        FLAME_SHOCK             = { id = 8050 },
        SEARING_TOTEM           = { id = 3599 },
        PURGE                   = { id = 370 },
        FROST_SHOCK             = { id = 8056 },
        TOTEMIC_RECALL          = { id = 36936 },
        MAGMA_TOTEM             = { id = 8190 },
        CHAIN_LIGHTNING         = { id = 421 },
        ROCKBITER_WEAPON        = { id = 8017 },
        STONESKIN_TOTEM         = { id = 8071 },
        LIGHTNING_SHIELD        = { id = 324 },
        FLAMETONGUE_WEAPON      = { id = 8024 },
        STRENGTH_OF_EARTH_TOTEM = { id = 8075 },
        FROSTBRAND_WEAPON       = { id = 8033 },
        GHOST_WOLF              = { id = 2645 },
        -- method.gg only from here on
        HEALING_WAVE            = { id = 331 },
        FIRE_NOVA               = { id = 408341 },
        CURE_POISON             = { id = 526 },
        TREMOR_TOTEM            = { id = 8143 },
        LESSER_HEALING_WAVE     = { id = 8004 },
        HEALING_STREAM_TOTEM    = { id = 5394 },
        WATER_SHIELD            = { id = 408510 },
        CURE_DISEASE            = { id = 2870 },
        MANA_SPRING_TOTEM       = { id = 5675 },
        GROUNDING_TOTEM         = { id = 8177 },
        WINDFURY_WEAPON         = { id = 8232 },
        WINDFURY_TOTEM          = { id = 8512 },
        CHAIN_HEAL              = { id = 1064 },
        STORMSTRIKE             = { id = 17364, talent = true },
        MANA_TIDE_TOTEM         = { id = 16190, talent = true },
        NATURES_SWIFTNESS       = { id = 16188, talent = true },
        RIPTIDE                 = { id = 408521, talent = true },
        RAGE_OF_THE_FARSEER = { id = 425336, talent = true }, -- new in Forever
        TOTEMIC_CALL = { id = 437009 }, -- new in Forever
    },
    roles = {
        interrupt       = { { spell = "EARTH_SHOCK", stopcasting = true, mouseover = "harm" } },
        -- Shocks and heals are refused in Ghost Wolf: leave it first.
        cc_quick        = { { spell = "FROST_SHOCK", cancelform = true } },
        defensive_major = { { spell = "GROUNDING_TOTEM", stopcasting = true } },
        panic           = { { spell = "LESSER_HEALING_WAVE", target = "player", cancelform = true } },
        mobility        = { "GHOST_WOLF" },
        cc_long         = { { spell = "EARTHBIND_TOTEM", stopcasting = true } },
        defensive_minor = { "STONECLAW_TOTEM" },
        builder         = { "STORMSTRIKE", "LIGHTNING_BOLT" },
        finisher        = { "CHAIN_LIGHTNING" },
        maintain_buff   = { "LIGHTNING_SHIELD" },
        dot             = { "FLAME_SHOCK" },
        opener          = { "SEARING_TOTEM" },
        aoe             = { "MAGMA_TOTEM", "FIRE_NOVA" },
        -- A long cooldown: only with a live enemy target.
        cd_offensive    = { { spell = "RAGE_OF_THE_FARSEER", cond = "harm,nodead" } },
        utility         = { { spell = "PURGE", mouseover = "harm" } },
        self_heal_ooc   = { { spell = "HEALING_WAVE", target = "player", cancelform = true } },
        -- Free slots: abilities with no role of their own, most used first
        -- (docs/research-phase5.md). A design choice; each character can
        -- replace them in the Roles tab.
        extra_1         = { "WINDFURY_WEAPON", "ROCKBITER_WEAPON" },
        extra_2         = { "WATER_SHIELD" },
        extra_3         = { "WINDFURY_TOTEM", "STRENGTH_OF_EARTH_TOTEM" },
        extra_4         = { "TOTEMIC_CALL", "TOTEMIC_RECALL" },
        extra_5         = { "TREMOR_TOTEM" },
        extra_6         = { "HEALING_STREAM_TOTEM", "MANA_SPRING_TOTEM" },
    },
}
