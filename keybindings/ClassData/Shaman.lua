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
-- identified on those lists; Elemental Mastery was added later from Hekili.
-- Water Shield, Riptide and Fire Nova use Forever-specific IDs.
-- Not listed: Call of the Elements/Ancestors/Spirits (66842-66844, each
-- places a set of totems), Totemic Call (437009, moves totems to you).
-- Rage of the Farseer (425336): Enhancement's last talent, a personal
-- Bloodlust (Tavern's Enhancement guide).
-- 2026-11-25 (docs/research-phase5.md): Rage of the Farseer (wiki: +30%
-- attack speed, 3 min) fills cd_offensive.
-- TODO: Fire Nova needs a Fire totem already down; that is not checked.
-- TODO (docs/research-phase7.md, A.2): Elemental's defining spell is Lava
-- Burst 408490, seen only in a warcrafttavern.com guide link (no rank, not on
-- method.gg); not listed until a second source shows it. It would be a talent
-- (31 points, Blizzard) in front of Lightning Bolt in builder.

TiboRoleBindClassData = TiboRoleBindClassData or {}

TiboRoleBindClassData.SHAMAN = {
    -- Tree names in talent tab order, as Hekili_Shaman v0.11.0 lists them. A
    -- candidate with `spec` is only used in that tree, and only where that
    -- tree's Hekili priorities never ask for the spell it pushes down
    -- (2026-11-27); with no tree known the rows resolve as without them.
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
        ELEMENTAL_MASTERY = { id = 16166, talent = true }, -- Hekili_Shaman v0.11.0 only, at the player's request
        TOTEMIC_CALL = { id = 437009 }, -- new in Forever
    },
    roles = {
        interrupt       = { { spell = "EARTH_SHOCK", stopcasting = true, mouseover = "harm" } },
        -- Shocks and heals are refused in Ghost Wolf: leave it first.
        cc_quick        = { { spell = "FROST_SHOCK", cancelform = true } },
        defensive_major = { { spell = "GROUNDING_TOTEM", stopcasting = true } },
        panic           = { { spell = "LESSER_HEALING_WAVE", mouseover = "help", cancelform = true } },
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
        cd_offensive    = {
            { spell = "ELEMENTAL_MASTERY", spec = 1, cond = "harm,nodead" },
            { spell = "RAGE_OF_THE_FARSEER", cond = "harm,nodead" },
            { spell = "ELEMENTAL_MASTERY", cond = "harm,nodead" },
        },
        utility         = { { spell = "PURGE", mouseover = "harm" } },
        self_heal_ooc   = { { spell = "HEALING_WAVE", mouseover = "help", cancelform = true } },
        -- Free slots: abilities with no role of their own, most used first
        -- (docs/research-phase5.md). A design choice; each character can
        -- replace them in the Roles tab.
        -- Enhancement's priorities imbue with Rockbiter, never Windfury.
        -- Free slots, by the key the default layout gives each (2026-11-28):
        -- 1 F, 2 the mouse button by the left click (far), 3 T, 4 G, 5 "5",
        -- 6 V, 7 X, 8 Z, then the Shift layer: 9 T, 10 R, 11 F, 12 "2", 13 C,
        -- 14 V, 15 X. Older comments below may name a slot by its old number.
        extra_7         = { { spell = "ROCKBITER_WEAPON", spec = 2 }, "WINDFURY_WEAPON", "ROCKBITER_WEAPON" },
        extra_4         = { "WATER_SHIELD" },
        extra_3         = { "WINDFURY_TOTEM", "STRENGTH_OF_EARTH_TOTEM" },
        -- Enhancement casts Lightning Bolt between strikes, and Stormstrike
        -- takes its builder. Totemic Call is on the Shift layer (extra_15).
        extra_1         = { { spell = "LIGHTNING_BOLT", spec = 2 }, { spell = "CURE_POISON", mouseover = "help" }, { spell = "CURE_DISEASE", mouseover = "help" } },
        extra_6         = { "TREMOR_TOTEM" },
        -- Elemental and Enhancement drop Mana Spring, never Healing Stream.
        extra_5         = {
            { spell = "MANA_SPRING_TOTEM", spec = 1 },
            { spell = "MANA_SPRING_TOTEM", spec = 2 },
            "HEALING_STREAM_TOTEM",
            "MANA_SPRING_TOTEM",
        },
        -- Shift layer (2026-11-27): the other version of the key underneath,
        -- cooldowns and preparation, so every spell Hekili's priorities ask
        -- for has a key. `solo` candidates only count with chaining off.
        extra_9         = { "STRENGTH_OF_EARTH_TOTEM" },
        extra_2         = { "FIRE_NOVA" },
        -- The second imbue, over the first one's key.
        extra_8         = { "FLAMETONGUE_WEAPON", "FROSTBRAND_WEAPON" },
        extra_12        = { "MANA_TIDE_TOTEM" },
        extra_15        = { "TOTEMIC_CALL", "TOTEMIC_RECALL" },
    },
}
