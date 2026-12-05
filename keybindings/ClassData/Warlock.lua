-- Warlock spell table for WoW Forever. License: GPL-3.0-or-later.
-- Format: see ClassData/Rogue.lua.
--
-- IDs checked against wowhead.com/forever on 2026-11-24 (page opened, name
-- matched; the pages do not show the rank, so "rank 1" is assumed from the
-- Classic rank 1 ID). Curse of Agony/Doom are named Bane of Agony/Doom.
-- The warlock's own kit has no interrupt, stun, movement spell or offensive
-- cooldown. The interrupt is the Felhunter's Spell Lock (19244, the Classic
-- rank 1 ID, not verified for Forever), cast by name as the macro guides do;
-- it only resolves while that pet is out.
-- TODO: pet abilities stay unlisted. warcrafttavern.com's guides link Devour
-- Magic 19736, Sacrifice 19443 and Seduction 6358 (no ranks); Spell Lock is
-- 19244 here and 19647 there, both Classic IDs. None is seen on a Forever
-- page (docs/research-phase7.md, B.3).
-- Cross-checked against method.gg/wow-forever/all-class-spells/warlock, which
-- marks rank 1 entries; it agrees on every ID below. The entries marked
-- "method.gg only" were not opened on Wowhead.
-- 2026-11-25 (docs/research-phase5.md): Conflagrate's two IDs are ranks
-- of one spell (1293817 = rank 1), so it is listed now.
-- 2026-11-25 (docs/research-phase7.md, A.2): Wrack 1316697 (a level 40
-- Affliction talent, method.gg) is the Affliction filler, so it goes before
-- Shadow Bolt in builder.
-- TODO: Conflagrate needs your Immolate on the target; not checked. Drain
-- Life as self_heal_ooc needs an enemy target.
-- TODO (A.3, build, not tree): Demonology fire builds use Searing Pain and
-- Immolate, shadow builds Shadow Bolt; builder gives Incinerate then Shadow
-- Bolt either way.

TiboRoleBindClassData = TiboRoleBindClassData or {}

TiboRoleBindClassData.WARLOCK = {
    -- Tree names in talent tab order, as Hekili_Warlock v0.11.0 lists them. A
    -- candidate with `spec` is only used in that tree, and only where that
    -- tree's Hekili priorities never ask for the spell it pushes down
    -- (2026-11-27); with no tree known the rows resolve as without them.
    specs = { "Affliction", "Demonology", "Destruction" },
    petAttack = true, -- attack macros also send the pet
    spells = {
        SHOOT = { id = 5019 }, -- wand; ID from the wiki's Wowhead link, not opened
        SHADOW_BOLT           = { id = 686 },
        CORRUPTION            = { id = 172 },
        CURSE_OF_WEAKNESS     = { id = 702 },
        LIFE_TAP              = { id = 1454 },
        BANE_OF_AGONY         = { id = 980 },
        FEAR                  = { id = 5782 },
        DRAIN_SOUL            = { id = 1120 },
        CURSE_OF_RECKLESSNESS = { id = 704 },
        DRAIN_LIFE            = { id = 689 },
        DRAIN_MANA            = { id = 5138 },
        CURSE_OF_TONGUES      = { id = 1714 },
        HOWL_OF_TERROR        = { id = 5484 },
        DEATH_COIL            = { id = 6789 },
        BANE_OF_DOOM          = { id = 603 },
        DEMON_SKIN            = { id = 687 },
        CREATE_HEALTHSTONE    = { id = 6201 },
        HEALTH_FUNNEL         = { id = 755 },
        DEMON_ARMOR           = { id = 706 },
        BANISH                = { id = 710 },
        SUBJUGATE_DEMON       = { id = 1098 },
        SHADOW_WARD           = { id = 6229 },
        IMMOLATE              = { id = 348 },
        SEARING_PAIN          = { id = 5676 },
        RAIN_OF_FIRE          = { id = 5740 },
        HELLFIRE              = { id = 1949 },
        SOUL_FIRE             = { id = 6353 },
        SIPHON_LIFE           = { id = 18265, talent = true },
        CURSE_OF_EXHAUSTION   = { id = 18223, talent = true },
        SHADOWBURN            = { id = 17877, talent = true },
        FEL_DOMINATION        = { id = 18708, talent = true },
        SOUL_LINK             = { id = 19028, talent = true },
        AMPLIFY_CURSE         = { id = 18288, talent = true },
        CURSE_OF_THE_ELEMENTS = { id = 440892, talent = true },  -- method.gg only
        INCINERATE            = { id = 412758, talent = true },  -- method.gg only
        WRACK                 = { id = 1316697, talent = true }, -- method.gg only
        BANE_OF_HAVOC         = { id = 1225228, talent = true }, -- method.gg only
        DEMONIC_SACRIFICE     = { id = 18788, talent = true },   -- method.gg only
        CONFLAGRATE = { id = 1293817, talent = true }, -- rank 1; 17962 is rank 3 (method.gg, wiki)
        SPELL_LOCK            = { id = 19244 }, -- Felhunter; Classic rank 1 ID, not verified for Forever
    },
    roles = {
        -- The Felhunter's Spell Lock, cast by name like the guides do. It
        -- only resolves while that pet is out.
        interrupt       = { { spell = "SPELL_LOCK", pet = true, mouseover = "harm" } },
        cc_quick        = { { spell = "DEATH_COIL", stopcasting = true } },
        panic           = { { spell = "HOWL_OF_TERROR", stopcasting = true } },
        cc_long         = { { spell = "FEAR", mouseover = "harm" } },
        defensive_minor = { "SHADOW_WARD" },
        -- Affliction fills with Shadow Bolt; its Wrack stays on extra_4.
        builder         = { { spell = "SHADOW_BOLT", spec = 1 }, "INCINERATE", "WRACK", "SHADOW_BOLT" },
        finisher        = { "SHADOWBURN" },
        maintain_buff   = { "DEMON_ARMOR", "DEMON_SKIN" },
        dot             = { "CORRUPTION" },
        opener          = { { spell = "IMMOLATE", attack = true } },
        aoe             = { "RAIN_OF_FIRE" },
        utility         = { "LIFE_TAP" },
        self_heal_ooc   = { "DRAIN_LIFE" },
        -- Free slots: abilities with no role of their own, most used first
        -- (docs/research-phase5.md). A design choice; each character can
        -- replace them in the Roles tab.
        -- Free slots, by the key the default layout gives each (2026-11-28):
        -- 1 F, 2 the mouse button by the left click (far), 3 T, 4 G, 5 "5",
        -- 6 V, 7 X, 8 Z, then the Shift layer: 9 T, 10 R, 11 F, 12 "2", 13 C,
        -- 14 V, 15 X. Older comments below may name a slot by its old number.
        extra_1         = { { spell = "BANE_OF_AGONY", attack = true } },
        -- Affliction uses neither; Siphon Life is hidden behind Wrack there.
        extra_2         = { { spell = "SIPHON_LIFE", spec = 1 }, "CONFLAGRATE", "SEARING_PAIN" },
        extra_3         = { "CURSE_OF_THE_ELEMENTS", "CURSE_OF_WEAKNESS" },
        extra_4         = { "WRACK", "SIPHON_LIFE", "DRAIN_SOUL" },
        extra_7         = { "BANE_OF_HAVOC", "CURSE_OF_EXHAUSTION", "CURSE_OF_TONGUES" },
        -- Wand on an enemy, the previous spell of this slot otherwise. "!Shoot"
        -- keeps shooting when the key is mashed (wiki "Making a macro").
        extra_8         = { { spell = "SHOOT", cond = "harm,nodead", toggle = true }, "CREATE_HEALTHSTONE" },
        -- Shift layer (2026-11-27): the other version of the key underneath,
        -- cooldowns and preparation, so every spell Hekili's priorities ask
        -- for has a key. `solo` candidates only count with chaining off.
        extra_9         = { "CURSE_OF_RECKLESSNESS" },
        extra_10        = { "HELLFIRE" },
        extra_11        = { "BANE_OF_DOOM" },
        extra_12        = { "SOUL_FIRE" },
        extra_13        = { "AMPLIFY_CURSE" },
        extra_6         = { "SEARING_PAIN" },
        -- Destruction's second filler (its builder is Incinerate).
        extra_5         = { { spell = "SHADOW_BOLT", spec = 3 } },
        extra_15        = { "CURSE_OF_WEAKNESS" },
    },
}
