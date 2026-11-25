-- Priest spell table for WoW Forever. License: GPL-3.0-or-later.
-- Format: see ClassData/Rogue.lua.
--
-- IDs checked against wowhead.com/forever on 2026-11-24 (page opened, name
-- matched; the pages do not show the rank, so "rank 1" is assumed from the
-- Classic rank 1 ID).
-- The priest has no stun and no movement spell: those roles stay empty.
-- Cross-checked against method.gg/wow-forever/all-class-spells/priest, which
-- marks rank 1 entries; it agrees on every ID below.
-- TODO (IDs from method.gg only, Wowhead page not opened, not listed):
-- Shadow Word: Death 1309595, Penance 402174, Prayer of Mending 401859,
-- and the new racial spells Divine Grace 1277370, Dark Sacrifice 1277324,
-- Confounding Flash 1277455, Contingency Plan 1277462, Chastise 1277331.
-- TODO: Feedback is listed as 13896, but its page also mentions 6347.
-- 2026-11-25 (docs/research-phase5.md): Devouring Plague, Shadow Word:
-- Death and Vampiric Embrace are every-fight Shadow spells and go to the
-- free slots. Shadow Word: Death hurts the caster when the target survives.

RoleBindClassData = RoleBindClassData or {}

RoleBindClassData.PRIEST = {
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
        PENANCE = { id = 402174, talent = true }, -- new in Forever, method.gg + wiki
    },
    roles = {
        interrupt       = { { spell = "SILENCE", stopcasting = true, mouseover = "harm" } },
        cc_quick        = { { spell = "PSYCHIC_SCREAM", stopcasting = true } },
        defensive_major = { { spell = "POWER_WORD_SHIELD", target = "player", stopcasting = true } },
        -- Desperate Prayer (a long cooldown) only in combat; out of combat
        -- the key is a plain Flash Heal on yourself.
        panic           = {
            { spell = "DESPERATE_PRAYER", stopcasting = true, cond = "combat" },
            { spell = "FLASH_HEAL", target = "player" },
        },
        cc_long         = { { spell = "SHACKLE_UNDEAD", mouseover = "harm" } },
        defensive_minor = { { spell = "FADE", stopcasting = true } },
        builder         = { { spell = "MIND_FLAY", channel = true }, "SMITE" },
        finisher        = { "MIND_BLAST" },
        maintain_buff   = { "INNER_FIRE" },
        dot             = { "SHADOW_WORD_PAIN" },
        opener          = { "HOLY_FIRE" },
        aoe             = { "HOLY_NOVA" },
        cd_offensive    = { "POWER_INFUSION", "INNER_FOCUS" },
        utility         = { "DISPEL_MAGIC" },
        self_heal_ooc   = {
            { spell = "HEAL", target = "player" },
            { spell = "LESSER_HEAL", target = "player" },
        },
        -- Free slots: abilities with no role of their own, most used first
        -- (docs/research-phase5.md). A design choice; each character can
        -- replace them in the Roles tab.
        extra_1         = { { spell = "DEVOURING_PLAGUE", attack = true } },
        extra_2         = { { spell = "SHADOW_WORD_DEATH", stopcasting = true } },
        extra_3         = { "VAMPIRIC_EMBRACE" },
        extra_4         = { "SHADOWFORM", "PENANCE" },
        extra_5         = { { spell = "RENEW", target = "player" } },
        -- Wand on an enemy, the previous spell of this slot otherwise. "!Shoot"
        -- keeps shooting when the key is mashed (wiki "Making a macro").
        extra_6         = { { spell = "SHOOT", cond = "harm,nodead", toggle = true }, { spell = "POWER_WORD_FORTITUDE", mouseover = "help" } },
    },
}
