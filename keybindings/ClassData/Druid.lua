-- Druid spell table for WoW Forever. License: GPL-3.0-or-later.
-- Format: see ClassData/Rogue.lua.
--
-- Sources, 2026-11-24:
--   * wowhead.com/forever spell page opened, name matched (rank not shown);
--   * method.gg/wow-forever/all-class-spells/druid, which marks rank 1
--     entries. It agrees with every Wowhead ID below. Entries marked
--     "method.gg only" were not opened on Wowhead (requests were refused);
--   * warcraft.wiki.gg ability pages, whose /forever/ links carry the same
--     IDs as method.gg for all of those except Frenzied Regeneration, Cure
--     Poison, Abolish Poison, Innervate and Rebirth (no Forever link there).
-- Forms: candidates with `form` are only cast in that form (see
-- ClassData/Rogue.lua); the candidate without `form` covers caster form.
-- Form requirements come from the Wowhead and wiki pages. Pounce and Ravage
-- also need Prowl; Shred (behind the target) is unassigned.
-- Ferocious Bite and Feral Charge use Forever-specific IDs.
-- Tiger's Fury is on neither the wiki's nor method.gg's Forever list.
-- Feral Charge (wiki): in bear form it immobilises and interrupts for 4 s;
-- in cat form it leaps behind the target. Poised (1328829) is passive.
-- 2026-11-25 (docs/research-phase5.md): Primal Bite (bear, 6 s cooldown)
-- is the bear finisher and Lacerate the bear dot; Shred, Shifting Power
-- and the bear upkeep buttons go to the free slots.
-- TODO: Shred, Pounce and Ravage need to be behind the target; not checked.
-- TODO (docs/research-phase7.md, A.3; position, not tree): the Feral guide
-- builds with Shred and falls back to Claw when it cannot get behind; the
-- table has Claw first and Shred in extra_1.
-- TODO (sources disagree): Lacerate 1328617 is a talent on method.gg, the
-- wiki and Tavern's Feral guide, and a base level 42 ability for Blizzard;
-- `talent = true` works either way.

TiboRoleBindClassData = TiboRoleBindClassData or {}

local BEAR = { "DIRE_BEAR_FORM", "BEAR_FORM" }
local CAT = "CAT_FORM"

TiboRoleBindClassData.DRUID = {
    -- Tree names in talent tab order, as Hekili_Druid v0.11.0 lists them. A
    -- candidate with `spec` is only used in that tree, and only where that
    -- tree's Hekili priorities never ask for the spell it pushes down
    -- (2026-11-27); with no tree known the rows resolve as without them.
    -- Hekili splits tree 2 into "feral" and "guardian"; only the first is passed.
    specs = { "Balance", "Feral", "Restoration" },
    autoAttack = true,
    spells = {
        WRATH                 = { id = 5176 },
        MOONFIRE              = { id = 8921 },
        THORNS                = { id = 467 },
        ENTANGLING_ROOTS      = { id = 339 },
        NATURES_GRASP         = { id = 16689 },
        FAERIE_FIRE           = { id = 770 },
        HIBERNATE             = { id = 2637 },
        STARFIRE              = { id = 2912 },
        SOOTHE_ANIMAL         = { id = 2908 },
        HURRICANE             = { id = 16914 },
        BARKSKIN              = { id = 22812 },
        BEAR_FORM             = { id = 5487 },
        DEMORALIZING_ROAR     = { id = 99 },
        GROWL                 = { id = 6795 },
        MAUL                  = { id = 6807 },
        ENRAGE                = { id = 5229 },
        BASH                  = { id = 5211 },
        AQUATIC_FORM          = { id = 1066 },
        SWIPE                 = { id = 779 },
        CAT_FORM              = { id = 768 },
        CLAW                  = { id = 1082 },
        PROWL                 = { id = 5215 },
        RIP                   = { id = 1079 },
        SHRED                 = { id = 5221 },
        RAKE                  = { id = 1822 },
        DASH                  = { id = 1850 },
        CHALLENGING_ROAR      = { id = 5209 },
        COWER                 = { id = 8998 },
        -- method.gg only from here on
        HEALING_TOUCH         = { id = 5185 },
        MARK_OF_THE_WILD      = { id = 1126 },
        REJUVENATION          = { id = 774 },
        REGROWTH              = { id = 8936 },
        CURE_POISON           = { id = 8946 },
        REBIRTH               = { id = 20484 },
        REMOVE_CURSE          = { id = 2782 },
        FEROCIOUS_BITE        = { id = 1328618 },
        ABOLISH_POISON        = { id = 2893 },
        TRAVEL_FORM           = { id = 783 },
        TRANQUILITY           = { id = 740 },
        RAVAGE                = { id = 6785 },
        POUNCE                = { id = 9005 },
        FRENZIED_REGENERATION = { id = 22842 },
        DIRE_BEAR_FORM        = { id = 9634 },
        INNERVATE             = { id = 29166 },
        FERAL_CHARGE          = { id = 1238122, talent = true },
        INSECT_SWARM          = { id = 5570, talent = true },
        SWIFTMEND             = { id = 18562, talent = true },
        LACERATE              = { id = 1328617, talent = true },
        NATURES_SWIFTNESS     = { id = 17116, talent = true },
        MOONKIN_FORM          = { id = 24858, talent = true },
        WILD_GROWTH           = { id = 408120, talent = true },
        SHIFTING_POWER        = { id = 1322605, talent = true },
        PRIMAL_BITE           = { id = 407995, talent = true },
    },
    roles = {
        -- Bear: Feral Charge (it skips the global cooldown and only
        -- interrupts in bear form) and then Bash, which stuns.
        interrupt       = { { spell = "BASH", form = BEAR, first = "FERAL_CHARGE", mouseover = "harm" } },
        stun_main       = { { spell = "POUNCE", form = CAT, stealth = true }, { spell = "BASH", form = BEAR } },
        cc_quick        = { "NATURES_GRASP" },
        defensive_major = { "BARKSKIN" },
        -- Heals and other caster spells are refused in animal forms: the
        -- macro leaves the form first (not when a bear or cat spell applies).
        panic           = {
            -- Only in combat: both have cooldowns that a stray press wastes.
            { spell = "FRENZIED_REGENERATION", form = BEAR, first = "ENRAGE", cond = "combat" },
            { spell = "REGROWTH", mouseover = "help", cancelform = true },
        },
        -- Feral Charge rides along with Bash (interrupt); with chaining off it
        -- is the bear's mobility key.
        mobility        = { { spell = "FERAL_CHARGE", form = BEAR, solo = true }, { spell = "DASH", form = CAT }, "TRAVEL_FORM" },
        -- Not on these two: an accidental press must not drop bear form.
        cc_long         = { { spell = "ENTANGLING_ROOTS", mouseover = "harm" } },
        defensive_minor = { { spell = "REJUVENATION", mouseover = "help" } },
        builder         = { { spell = "CLAW", form = CAT }, { spell = "MAUL", form = BEAR }, "WRATH" },
        -- Maul is queued on the next swing and skips the global cooldown, so
        -- it rides along with the other bear strikes.
        finisher        = {
            { spell = "FEROCIOUS_BITE", form = CAT },
            { spell = "RIP", form = CAT },
            { spell = "PRIMAL_BITE", form = BEAR, first = "MAUL" },
            "STARFIRE",
        },
        maintain_buff   = { { spell = "MARK_OF_THE_WILD", mouseover = "help", cancelform = true } },
        dot             = {
            { spell = "RAKE", form = CAT },
            { spell = "LACERATE", form = BEAR, first = "MAUL" },
            "MOONFIRE",
        },
        -- Caster: Cat Form. Cat: Prowl. Cat and prowling: Ravage.
        opener          = {
            { spell = "RAVAGE", form = CAT, stealth = true },
            { spell = "PROWL", form = CAT, toggle = true },
            "CAT_FORM",
        },
        aoe             = { { spell = "SWIPE", form = BEAR }, "HURRICANE" },
        -- Balance never uses the bear forms.
        utility         = { { spell = "MOONKIN_FORM", spec = 1 }, "DIRE_BEAR_FORM", "BEAR_FORM" },
        self_heal_ooc   = { { spell = "HEALING_TOUCH", mouseover = "help", cancelform = true } },
        -- Free slots: abilities with no role of their own, most used first
        -- (docs/research-phase5.md). A design choice; each character can
        -- replace them in the Roles tab.
        -- Free slots, by the key the default layout gives each (2026-11-28):
        -- 1 F, 2 the mouse button by the left click (far), 3 T, 4 G, 5 "5",
        -- 6 V, 7 X, 8 Z, then the Shift layer: 9 T, 10 R, 11 F, 12 "2", 13 C,
        -- 14 V, 15 X. Older comments below may name a slot by its old number.
        extra_1         = {
            { spell = "SHRED", form = CAT, attack = true },
            { spell = "DEMORALIZING_ROAR", form = BEAR },
            "FAERIE_FIRE",
        },
        extra_2         = {
            { spell = "SHIFTING_POWER", form = CAT },
            { spell = "GROWL", form = BEAR, mouseover = "harm" },
            "THORNS",
        },
        extra_3         = { { spell = "RIP", form = CAT }, { spell = "ENRAGE", form = BEAR }, "INSECT_SWARM" },
        extra_4         = {
            { spell = "COWER", form = CAT },
            { spell = "CHALLENGING_ROAR", form = BEAR },
            { spell = "INNERVATE", cancelform = true, mouseover = "help" },
        },
        extra_7         = { { spell = "REMOVE_CURSE", cancelform = true, mouseover = "help" }, "ABOLISH_POISON" },
        extra_8         = { "HIBERNATE", "SOOTHE_ANIMAL" },
    },
}
