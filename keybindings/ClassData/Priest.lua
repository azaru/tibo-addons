-- Priest spell table for WoW Forever. License: GPL-3.0-or-later.
-- Format: see ClassData/Rogue.lua.
--
-- IDs checked against wowhead.com/forever on 2026-11-24 (page opened, name
-- matched; the pages do not show the rank, so "rank 1" is assumed from the
-- Classic rank 1 ID).
-- The priest has no stun and no movement spell: those roles stay empty.
-- Cross-checked against method.gg/wow-forever/all-class-spells/priest, which
-- marks rank 1 entries; it agrees on every ID below.
-- Shadow Word: Death 1309595, Penance 402174 and Prayer of Mending 401859 are
-- rank 1 on method.gg (docs/research-phase7.md, B.4); Prayer of Mending is
-- listed, no role takes it.
-- New racial spells, not listed (IDs from method.gg, uses from Tavern's
-- priest guide; docs/research-phase8.md, part 9): Divine Grace 1277370
-- (Human, removes Weakened Soul), Confounding Flash 1277455 (Gnome,
-- emergency crowd control), Contingency Plan 1277462 (Gnome, shield and heal
-- on a long cooldown), Chastise 1277331 (Dwarf, control of humanoids), Dark
-- Sacrifice 1277324 (Undead, mana).
-- TODO: no source gives their exact effect. Dark Sacrifice has a key on the
-- Shift layer because Hekili's Shadow priority asks for it; the others have
-- no role yet.
-- TODO: Feedback is listed as 13896 (method.gg, rank 1), but a Wowhead page
-- also showed 6347; not settled.
-- docs/research-phase7.md, A.3 (a state, not a tree): in Shadowform heals
-- cannot be cast, so the heal keys leave the form first (`cancelform`).
-- 2026-11-25 (docs/research-phase5.md): Devouring Plague, Shadow Word:
-- Death and Vampiric Embrace are every-fight Shadow spells and go to the
-- free slots. Shadow Word: Death hurts the caster when the target survives.

TiboRoleBindClassData = TiboRoleBindClassData or {}

TiboRoleBindClassData.PRIEST = {
    -- Tree names in talent tab order, as Hekili_Priest v0.11.0 lists them. A
    -- candidate with `spec` is only used in that tree, and only where that
    -- tree's Hekili priorities never ask for the spell it pushes down
    -- (2026-11-27); with no tree known the rows resolve as without them.
    specs = { "Discipline", "Holy", "Shadow" },
    spells = {
        SHOOT                = { id = 5019 }, -- wand; ID from the wiki's Wowhead link, not opened
        POWER_WORD_FORTITUDE = { id = 1243 },
        POWER_WORD_SHIELD    = { id = 17 },
        SMITE                = { id = 585 },
        LESSER_HEAL          = { id = 2050 },
        RENEW                = { id = 139 },
        SHADOW_WORD_PAIN     = { id = 589 },
        FADE                 = { id = 586 },
        MIND_BLAST           = { id = 8092 },
        PSYCHIC_SCREAM       = { id = 8122 },
        INNER_FIRE           = { id = 588 },
        DISPEL_MAGIC         = { id = 527 },
        SHACKLE_UNDEAD       = { id = 9484 },
        MANA_BURN            = { id = 8129 },
        DIVINE_SPIRIT        = { id = 14752 },
        LEVITATE             = { id = 1706 },
        CURE_DISEASE         = { id = 528 },
        HEAL                 = { id = 2054 },
        FLASH_HEAL           = { id = 2061 },
        HOLY_FIRE            = { id = 14914 },
        PRAYER_OF_HEALING    = { id = 596 },
        ABOLISH_DISEASE      = { id = 552 },
        GREATER_HEAL         = { id = 2060 },
        MIND_CONTROL         = { id = 605 },
        SHADOW_PROTECTION    = { id = 976 },
        MIND_SOOTHE          = { id = 453 },
        DEVOURING_PLAGUE     = { id = 2944 },
        FEAR_WARD            = { id = 6346 },
        DESPERATE_PRAYER     = { id = 13908 }, -- Dwarf
        STARSHARDS           = { id = 10797 }, -- Night Elf
        ELUNES_GRACE         = { id = 2651 },  -- Night Elf
        FEEDBACK             = { id = 13896 }, -- Human
        SHADOWGUARD          = { id = 18137 }, -- Troll
        HEX_OF_WEAKNESS      = { id = 9035 },  -- Troll
        TOUCH_OF_WEAKNESS    = { id = 2652 },  -- Undead
        MIND_FLAY            = { id = 15407, talent = true },
        SILENCE              = { id = 15487, talent = true },
        SHADOWFORM           = { id = 15473, talent = true },
        VAMPIRIC_EMBRACE     = { id = 15286, talent = true },
        INNER_FOCUS          = { id = 14751, talent = true },
        POWER_INFUSION       = { id = 10060, talent = true },
        HOLY_NOVA            = { id = 15237, talent = true },
        SHADOW_WORD_DEATH = { id = 1309595 }, -- new in Forever, method.gg + wiki
        PRAYER_OF_MENDING = { id = 401859 }, -- rank 1 (method.gg)
        PENANCE = { id = 402174, talent = true }, -- new in Forever, method.gg + wiki
        DARK_SACRIFICE = { id = 1277324 }, -- Undead; method.gg and Hekili_Priest v0.11.0
    },
    roles = {
        interrupt       = { { spell = "SILENCE", stopcasting = true, mouseover = "harm" } },
        cc_quick        = { { spell = "PSYCHIC_SCREAM", stopcasting = true } },
        defensive_major = { { spell = "POWER_WORD_SHIELD", mouseover = "help", stopcasting = true } },
        -- Desperate Prayer (a long cooldown) only in combat; out of combat
        -- the key is a plain Flash Heal. Heals go to the friend under the
        -- cursor, else a friendly target, else yourself (in a group they were
        -- self-casts only; player report, 2026-12-04).
        -- Heals are refused in Shadowform (research-phase7.md, A.3): the
        -- macro leaves the form first, as the druid's do. One `cancelform`
        -- writes the line for the whole key, Desperate Prayer included.
        panic           = {
            { spell = "DESPERATE_PRAYER", stopcasting = true, cond = "combat" },
            { spell = "FLASH_HEAL", mouseover = "help", cancelform = true },
        },
        cc_long         = { { spell = "SHACKLE_UNDEAD", mouseover = "harm" } },
        defensive_minor = { { spell = "FADE", stopcasting = true } },
        builder         = { { spell = "MIND_FLAY", channel = true }, "SMITE" },
        finisher        = { "MIND_BLAST" },
        maintain_buff   = { "INNER_FIRE" },
        dot             = { "SHADOW_WORD_PAIN" },
        opener          = { "HOLY_FIRE" },
        aoe             = { "HOLY_NOVA" },
        -- Shadow never uses Power Infusion.
        cd_offensive    = { { spell = "INNER_FOCUS", spec = 3 }, "POWER_INFUSION", "INNER_FOCUS" },
        utility         = { "DISPEL_MAGIC" },
        self_heal_ooc   = {
            { spell = "HEAL", mouseover = "help", cancelform = true },
            { spell = "LESSER_HEAL", mouseover = "help", cancelform = true },
        },
        -- Free slots: abilities with no role of their own, most used first
        -- (docs/research-phase5.md). A design choice; each character can
        -- replace them in the Roles tab.
        -- Free slots, by the key the default layout gives each (2026-11-28):
        -- 1 F, 2 the mouse button by the left click (far), 3 T, 4 G, 5 "5",
        -- 6 V, 7 X, 8 Z, then the Shift layer: 9 T, 10 R, 11 F, 12 "2", 13 C,
        -- 14 V, 15 X. Older comments below may name a slot by its old number.
        extra_1         = { { spell = "DEVOURING_PLAGUE", attack = true } },
        extra_2         = { { spell = "SHADOW_WORD_DEATH", stopcasting = true } },
        extra_3         = { "VAMPIRIC_EMBRACE" },
        -- Shadowform is preparation: on the Shift layer (extra_15).
        extra_4         = { "PENANCE" },
        extra_7         = { { spell = "RENEW", mouseover = "help", cancelform = true } },
        -- Wand on an enemy, the previous spell of this slot otherwise. "!Shoot"
        -- keeps shooting when the key is mashed (wiki "Making a macro").
        extra_8         = { { spell = "SHOOT", cond = "harm,nodead", toggle = true }, { spell = "POWER_WORD_FORTITUDE", mouseover = "help" } },
        -- Shift layer (2026-11-27): the other version of the key underneath,
        -- cooldowns and preparation, so every spell Hekili's priorities ask
        -- for has a key. `solo` candidates only count with chaining off.
        -- The racial spells, one per race: the ones Hekili asks for, then the rest.
        extra_9         = { "ELUNES_GRACE", "HEX_OF_WEAKNESS", "TOUCH_OF_WEAKNESS", "FEEDBACK" },
        extra_5         = { "STARSHARDS", "SHADOWGUARD", "DARK_SACRIFICE" },
        extra_15        = { "SHADOWFORM" },
    },
}
