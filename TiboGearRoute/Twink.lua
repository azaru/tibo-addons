local _, ns = ...

-- What a twink's final set (Route.Set) needs besides the scores of now: Forever
-- Leveling BiS scores an item by the stat weights of the character's level
-- (ScoreItem takes no level), and one piece at a time.
--   Twink.Shift   what an item's score changes by at the twink's level: its
--                 stats, as the game gives them, by the difference between the
--                 weights of the two levels. A weapon's speed and what procs
--                 are worth stay as scored now: the game's stats have neither.
--   Twink.Read    keeps an item's stats as it arrives: the game may have dropped
--                 it by the next Shift.
--   Twink.Sets    what wearing several pieces of an item set adds (SetData.lua),
--                 by the weights of that level.
--   Twink.SkillCap   how far a profession goes by that level: what one gives
--                 counts whether the character has it yet or not.
-- Seen in game: a hunter of 11's set for 19 takes the pieces the weights of 19
-- put first. Not tested in game: that the sets' bonuses are what the game gives,
-- and how far a profession goes by level.
-- License: GPL-3.0-or-later.

local Twink = {}
ns.Twink = Twink

local Scores = TiboHub.Scores
local GetStats = (C_Item and C_Item.GetItemStats) or GetItemStats
local Info = (C_Item and C_Item.GetItemInfo) or GetItemInfo
local Instant = (C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant

-- The game's stat keys -> { the weights' key, how much of the game's makes 1 of
-- it }, as Forever Leveling BiS reads them (its Equipped.lua, v1.22.1): hit,
-- crit... come as ratings, at the level 60 rate.
local KEYS = {
    ITEM_MOD_STRENGTH_SHORT = { "str" }, ITEM_MOD_AGILITY_SHORT = { "agi" }, ITEM_MOD_STAMINA_SHORT = { "sta" },
    ITEM_MOD_INTELLECT_SHORT = { "int" }, ITEM_MOD_SPIRIT_SHORT = { "spi" }, RESISTANCE0_NAME = { "armor" },
    ITEM_MOD_ATTACK_POWER_SHORT = { "atkpwr" }, ITEM_MOD_RANGED_ATTACK_POWER_SHORT = { "rgdatkpwr" },
    ITEM_MOD_FERAL_ATTACK_POWER_SHORT = { "feratkpwr" }, ITEM_MOD_MELEE_ATTACK_POWER_SHORT = { "feratkpwr" },
    ITEM_MOD_SPELL_POWER_SHORT = { "splpwr" }, ITEM_MOD_SPELL_DAMAGE_DONE_SHORT = { "spldmg" },
    ITEM_MOD_SPELL_HEALING_DONE_SHORT = { "splheal" }, ITEM_MOD_SPELL_PENETRATION_SHORT = { "splpen" },
    ITEM_MOD_ARCANE_DAMAGE_DONE_SHORT = { "arcsplpwr" }, ITEM_MOD_FIRE_DAMAGE_DONE_SHORT = { "firsplpwr" },
    ITEM_MOD_FROST_DAMAGE_DONE_SHORT = { "frosplpwr" }, ITEM_MOD_HOLY_DAMAGE_DONE_SHORT = { "holsplpwr" },
    ITEM_MOD_NATURE_DAMAGE_DONE_SHORT = { "natsplpwr" }, ITEM_MOD_SHADOW_DAMAGE_DONE_SHORT = { "shasplpwr" },
    ITEM_MOD_DEFENSE_SKILL_RATING_SHORT = { "defrtng" }, ITEM_MOD_BLOCK_VALUE_SHORT = { "block" },
    ITEM_MOD_MANA_REGENERATION_SHORT = { "manargn" }, ITEM_MOD_POWER_REGEN0_SHORT = { "manargn" },
    ITEM_MOD_HEALTH_REGEN_SHORT = { "healthrgn" },
    ITEM_MOD_HIT_RATING_SHORT = { "hitPct", 10 }, ITEM_MOD_CRIT_RATING_SHORT = { "critPct", 14 },
    ITEM_MOD_EXPERTISE_RATING_SHORT = { "expPct", 10 }, ITEM_MOD_HASTE_RATING_SHORT = { "hastePct", 10 },
    ITEM_MOD_DODGE_RATING_SHORT = { "dodgePct", 12 }, ITEM_MOD_PARRY_RATING_SHORT = { "parryPct", 15 },
    ITEM_MOD_BLOCK_RATING_SHORT = { "blockPct", 5 },
}
local DPS = "ITEM_MOD_DAMAGE_PER_SECOND_SHORT"
local RANGED = { INVTYPE_RANGED = true, INVTYPE_RANGEDRIGHT = true, INVTYPE_THROWN = true }

-- Item string or link -> { stat = amount, dps } in the weights' keys, kept for
-- the session (the game drops items it has loaded).
local known = {}
local function Stats(item)
    if known[item] then return known[item] end
    local raw = GetStats and GetStats(item)
    -- (no answer, or an empty one: still loading, or an item with no stats, never kept)
    local empty = not raw or next(raw) == nil
    if empty and not Info(item) then return nil end
    local out = {}
    for key, value in pairs(raw or {}) do
        local to = KEYS[key]
        if to then out[to[1]] = value / (to[2] or 1) end
    end
    out.dps = raw and raw[DPS]
    if not empty then known[item] = out end
    return out
end

-- Keeps the stats of `item` (a string or link), which the game has just loaded.
Twink.Read = Stats

-- How many items' stats are kept (the dump's).
function Twink.Known()
    local n = 0
    for _ in pairs(known) do n = n + 1 end
    return n
end

-- What each stat weighs more for spec line `line` at level `level` than now,
-- { stat = weight }, or nil while the weights of either aren't known.
local function Difference(line, level)
    local now, later = Scores.Weights(nil, line.spec, nil, line.setup), Scores.Weights(nil, line.spec, level, line.setup)
    if not (now and later) then return nil end
    local out = {}
    for stat, weight in pairs(later) do out[stat] = weight end
    for stat, weight in pairs(now) do out[stat] = (out[stat] or 0) - weight end
    return out
end

-- How spec line `line`'s scores change from now to level `level`:
-- function(item, offHand) -> what to add to the score of `item` (an item
-- string or link; `offHand`: as an off-hand weapon), or nil while the game is
-- still loading it. Nil when the weights of that level aren't known.
function Twink.Shift(line, level)
    local more = Difference(line, level)
    if not more then return nil end
    return function(item, offHand)
        local stats = Stats(item)
        if not stats then return nil end
        local sum = 0
        for stat, amount in pairs(stats) do
            if stat ~= "dps" then sum = sum + amount * (more[stat] or 0) end
        end
        if stats.dps then
            local loc = select(4, Instant(item))
            -- (an off hand with no weight of its own counts half: Forever Leveling BiS's Weights.lua)
            local weight = RANGED[loc] and more.rangedDps or offHand and (more.ohDps or (more.dps or 0) / 2)
                or not RANGED[loc] and more.dps
            sum = sum + stats.dps * (weight or 0)
        end
        return sum
    end
end

-- The skill a profession can be trained to by level `level`, by Classic's
-- trainers, as Forever Leveling BiS has it.
function Twink.SkillCap(level)
    return level >= 35 and 300 or level >= 20 and 225 or level >= 10 and 150 or 75
end

-- What the item sets add for spec line `line` at level `level`, as Route.Set
-- takes them (`groups.sets`): { { id, items = { [item ID] = true }, bonuses =
-- { { pieces, score }, ... } }, ... } in set ID order; only the bonuses worth something.
function Twink.Sets(line, level)
    local weights, out = Scores.Weights(nil, line.spec, level, line.setup), {}
    for id, set in pairs(weights and ns.SetData or {}) do
        local bonuses = {}
        for _, bonus in ipairs(set.bonuses) do
            local score = 0
            for stat, amount in pairs(bonus[2]) do score = score + amount * (weights[stat] or 0) end
            if score > 0 then bonuses[#bonuses + 1] = { pieces = bonus[1], score = score } end
        end
        if bonuses[1] then
            local items = {}
            for _, item in ipairs(set.items) do items[item] = true end
            out[#out + 1] = { id = id, items = items, bonuses = bonuses }
        end
    end
    table.sort(out, function(a, b) return a.id < b.id end)
    return out
end
