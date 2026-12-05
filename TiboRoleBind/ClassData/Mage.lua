-- Mage spell table for WoW Forever. License: GPL-3.0-or-later.
-- Format: see ClassData/Rogue.lua.
--
-- IDs checked against wowhead.com/forever on 2026-11-24 (page opened, name
-- matched; the pages do not show the rank, so "rank 1" is assumed from the
-- Classic rank 1 ID) and cross-checked against
-- method.gg/wow-forever/all-class-spells/mage, which marks rank 1 entries.
-- The entries marked "method.gg only" were not opened on Wowhead.
-- The mage has no stun and no damage-over-time spell: those roles stay empty.
-- Ice Block is 11958 on both sources (the wiki gives that ID to Cold Snap).
-- Missile Barrage (400588) is a talent proc, not a spell that is cast: no key
-- (docs/research-phase7.md, B.4).
-- 2026-11-25 (docs/research-phase5.md): Arcane Blast 400574 is rank 1
-- (1239696 and 1239697 are higher ranks), so it is listed now.
-- 2026-11-25 (docs/research-phase7.md, A.1 and A.2): the builder follows the
-- Forever guides: Fireball for the Fire tree (`spec = 2`, first so that the
-- selector always wins), else Arcane Blast (a talent) if known, else
-- Frostbolt. `specs` names the trees, in the order of the
-- talent window, for the Roles tab selector.
-- TODO: the 1/2/3 order is the Classic one (every source agrees, none says
-- "Forever's window"); check with the selector and in game. Frostfire Bolt
-- 401502 is the guides' alternative Fire main spell: not bound.

TiboRoleBindClassData = TiboRoleBindClassData or {}

TiboRoleBindClassData.MAGE = {
    specs = { "Arcane", "Fire", "Frost" },
    spells = {
        SHOOT = { id = 5019 }, -- wand; ID from the wiki's Wowhead link, not opened
        FIREBALL            = { id = 133 },
        FROSTBOLT           = { id = 116 },
        FROST_NOVA          = { id = 122 },
        FIRE_BLAST          = { id = 2136 },
        ARCANE_MISSILES     = { id = 5143 },
        POLYMORPH           = { id = 118 },
        ARCANE_EXPLOSION    = { id = 1449 },
        FLAMESTRIKE         = { id = 2120 },
        BLIZZARD            = { id = 10 },
        SCORCH              = { id = 2948 },
        CONE_OF_COLD        = { id = 120 },
        COUNTERSPELL        = { id = 2139 },
        BLINK               = { id = 1953 },
        MANA_SHIELD         = { id = 1463 },
        EVOCATION           = { id = 12051 },
        FIRE_WARD           = { id = 543 },
        FROST_WARD          = { id = 6143 },
        REMOVE_LESSER_CURSE = { id = 475 },
        DAMPEN_MAGIC        = { id = 604 },
        AMPLIFY_MAGIC       = { id = 1008 },
        SLOW_FALL           = { id = 130 },
        ARCANE_INTELLECT    = { id = 1459 },
        FROST_ARMOR         = { id = 168 },
        ICE_ARMOR           = { id = 7302 },
        MAGE_ARMOR          = { id = 6117 },
        FROSTFIRE_BOLT      = { id = 401502 },                  -- method.gg only
        PRESENCE_OF_MIND    = { id = 12043, talent = true },
        ARCANE_POWER        = { id = 12042, talent = true },
        PYROBLAST           = { id = 11366, talent = true },
        COMBUSTION          = { id = 11129, talent = true },
        BLAST_WAVE          = { id = 11113, talent = true },
        ICE_BARRIER         = { id = 11426, talent = true },
        ICE_BLOCK           = { id = 11958, talent = true },
        COLD_SNAP           = { id = 12472, talent = true },   -- method.gg only
        ICE_LANCE           = { id = 1312002, talent = true }, -- method.gg only
        ARCANE_WRATH        = { id = 1326079, talent = true }, -- wiki and method.gg only
        ARCANE_BLAST = { id = 400574, talent = true }, -- rank 1 (method.gg, wiki)
    },
    roles = {
        interrupt       = { { spell = "COUNTERSPELL", stopcasting = true, mouseover = "harm" } },
        cc_quick        = { { spell = "FROST_NOVA", stopcasting = true } },
        -- Long cooldowns are guarded so a stray press cannot waste them:
        -- defensive ones need combat, offensive ones a live enemy target.
        defensive_major = { { spell = "ICE_BLOCK", stopcasting = true, cond = "combat" } },
        panic           = { { spell = "ICE_BARRIER", toggle = true } },
        mobility        = { { spell = "BLINK", stopcasting = true } },
        cc_long         = { { spell = "POLYMORPH", mouseover = "harm" } },
        defensive_minor = { { spell = "MANA_SHIELD", toggle = true } },
        builder         = { { spell = "FIREBALL", spec = 2 }, "ARCANE_BLAST", "FROSTBOLT", "FIREBALL" },
        finisher        = { { spell = "FIRE_BLAST", stopcasting = true } },
        maintain_buff   = { "MAGE_ARMOR", "ICE_ARMOR", "FROST_ARMOR" },
        opener          = { "PYROBLAST", "FIREBALL" },
        aoe             = { "ARCANE_EXPLOSION" },
        cd_offensive    = {
            { spell = "ARCANE_POWER", cond = "harm,nodead" },
            { spell = "COMBUSTION", cond = "harm,nodead" },
            { spell = "PRESENCE_OF_MIND", cond = "harm,nodead" },
        },
        utility         = { { spell = "REMOVE_LESSER_CURSE", mouseover = "help" } },
        self_heal_ooc   = { "EVOCATION" },
        -- Free slots: abilities with no role of their own, most used first
        -- (docs/research-phase5.md). A design choice; each character can
        -- replace them in the Roles tab.
        -- Free slots, by the key the default layout gives each (2026-11-28):
        -- 1 F, 2 the mouse button by the left click (far), 3 T, 4 G, 5 "5",
        -- 6 V, 7 X, 8 Z, then the Shift layer: 9 T, 10 R, 11 F, 12 "2", 13 C,
        -- 14 V, 15 X. Older comments below may name a slot by its old number.
        extra_1         = { "SCORCH" },
        -- By tree (Hekili's priorities, 2026-11-27): only Frost uses Ice
        -- Lance and only Arcane uses Arcane Wrath.
        extra_2         = {
            { spell = "ARCANE_MISSILES", spec = 1, channel = true },
            { spell = "ARCANE_MISSILES", spec = 2, channel = true },
            "ICE_LANCE",
            { spell = "ARCANE_MISSILES", channel = true },
        },
        extra_3         = { { spell = "CONE_OF_COLD", spec = 3 }, "ARCANE_WRATH", "CONE_OF_COLD" },
        extra_4         = { "BLIZZARD", "FLAMESTRIKE" },
        extra_7         = { { spell = "COLD_SNAP", stopcasting = true, cond = "combat" }, "FROST_WARD" },
        -- Wand on an enemy, the previous spell of this slot otherwise. "!Shoot"
        -- keeps shooting when the key is mashed (wiki "Making a macro").
        extra_8         = { { spell = "SHOOT", cond = "harm,nodead", toggle = true }, { spell = "ARCANE_INTELLECT", mouseover = "help" } },
        -- Shift layer (2026-11-27): the other version of the key underneath,
        -- cooldowns and preparation, so every spell Hekili's priorities ask
        -- for has a key. `solo` candidates only count with chaining off.
        -- The second filler of Arcane and Fire (their builder is another).
        extra_6         = { { spell = "FROSTBOLT", spec = 1 }, { spell = "ARCANE_BLAST", spec = 2 } },
        extra_11        = { "FROSTFIRE_BOLT" },
        extra_5         = { { spell = "PRESENCE_OF_MIND", cond = "harm,nodead" } },
    },
}
