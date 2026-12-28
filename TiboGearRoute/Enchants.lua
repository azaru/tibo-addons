local _, ns = ...

-- The best enchant for each piece of a twink's final set (Route.Set), scored
-- at the twink's level (TiboHub.Scores.EnchantScore), of those that go on the
-- piece (EnchantData.lua: the client's own rules). Left on each step as
-- step.enchant, nil when nothing scores:
--   { spell, item (what is used on the piece: a kit, a scope, an arcanum;
--     nil: an enchanter's), effect (its enchant ID), score, done (the piece has it
--     already), other (the piece has another one, which it would replace),
--     more = { <the next best, shaped alike, without done, other and more>, ... },
--     recipe (what makes the item, or the enchant itself), skill, by (who of
--     the account knows it), price (copper: the item's at the auction house
--     with `buy`, else its materials'; nil: not known), buy, age (days, with
--     `buy`), quest (an arcanum's: { name, level (it asks for) } of the quest
--     that gives it, empty while no quest addon tells) }
-- Of those only quests or reputation give, the arcanums alone (no mantles, no
-- Zandalar's).
-- Not tested in game.
-- License: GPL-3.0-or-later.

local Enchants = {}
ns.Enchants = Enchants

local Sources, Scores = ns.Sources, TiboHub.Scores
local Instant = (C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant
local Info = (C_Item and C_Item.GetItemInfo) or GetItemInfo

local MORE = 3          -- how many of the next best are kept
local LEAST = 0.05      -- the score under which an enchant is worth nothing (Forever Leveling BiS's own)

-- Equip location -> the game's inventory type, as EnchantData.lua's masks count it.
local TYPE = { INVTYPE_HEAD = 1, INVTYPE_NECK = 2, INVTYPE_SHOULDER = 3, INVTYPE_CHEST = 5, INVTYPE_WAIST = 6,
    INVTYPE_LEGS = 7, INVTYPE_FEET = 8, INVTYPE_WRIST = 9, INVTYPE_HAND = 10, INVTYPE_FINGER = 11,
    INVTYPE_TRINKET = 12, INVTYPE_WEAPON = 13, INVTYPE_SHIELD = 14, INVTYPE_RANGED = 15, INVTYPE_CLOAK = 16,
    INVTYPE_2HWEAPON = 17, INVTYPE_ROBE = 20, INVTYPE_WEAPONMAINHAND = 21, INVTYPE_WEAPONOFFHAND = 22,
    INVTYPE_HOLDABLE = 23, INVTYPE_THROWN = 25, INVTYPE_RANGEDRIGHT = 26, INVTYPE_RELIC = 28 }

-- Whether bit `n` of `mask` is set (a mask of 0: any).
local function Has(mask, n)
    return mask == 0 or math.floor(mask / 2 ^ n) % 2 == 1
end

-- Whether enchant `e` (EnchantData.lua's) goes on item `id` for a character of
-- level `level`. An item whose own level the game hasn't told passes for none
-- that asks for one.
local function Fits(e, id, level)
    local _, _, _, loc, _, class, subclass = Instant(id)
    if class ~= e[2] or not TYPE[loc] or not Has(e[3], TYPE[loc]) or not Has(e[4], subclass) then return false end
    if (e.level or 0) > level then return false end
    return not e.itemLevel or (select(4, Info(id)) or 0) >= e.itemLevel
end

-- What enchant `spell` takes: the fields from `recipe` on (above). `quest`:
-- a quest gives `item`.
local function Cost(spell, item, quest)
    if quest then
        local id = (ns.QuestSource.Rewarding(item) or {})[1]
        local q = id and ns.QuestSource.Get(id)
        return { quest = q and { name = q.name, level = q.requires } or {} }
    end
    local made
    for _, recipe in ipairs(item and Sources.RecipesFor(item) or { spell }) do
        local one = Sources.Craft(recipe)
        if not made or one.price and (not made.price or one.price < made.price) then made = one end
    end
    made = made or {}
    local price, age
    if item then price, age = Sources.Auction(item) end
    if price and not (made.price and made.price < price) then
        made.price, made.age, made.buy = price, age, true
    end
    return made
end

-- Puts the best enchant on each of `steps` (Route.Set's, maybe merged), at
-- `level`, for spec lines `lines` ({ spec, setup, label }): a step's own ones
-- (step.specs), else all of them, by their mean score.
function Enchants.Attach(steps, lines, level)
    local kept, costs = {}, {} -- "<line>:<spell>:<off hand>" -> score, false for none; spell -> Cost's
    local function Score(n, spell, offHand)
        local key = n .. ":" .. spell .. ":" .. tostring(offHand)
        if kept[key] == nil then
            Sources.Breathe()
            kept[key] = Scores.EnchantScore(nil, lines[n].spec, level, lines[n].setup, spell, offHand) or false
        end
        return kept[key] or 0
    end
    for _, step in ipairs(steps) do
        local mine = {}
        for n, line in ipairs(lines) do
            local its = not step.specs
            for _, own in ipairs(step.specs or {}) do its = its or own.label == line.label end
            if its then mine[#mine + 1] = n end
        end
        local found = {}
        for spell, e in pairs(ns.EnchantData) do
            if Fits(e, step.id, level) then
                local sum = 0
                for _, n in ipairs(mine) do sum = sum + Score(n, spell, step.group == "OFFHAND") end
                if sum / #mine > LEAST then
                    found[#found + 1] = { spell = spell, item = e.item, effect = e[1], score = sum / #mine,
                        quest = e.quest }
                end
            end
        end
        -- (of equal scores, the one on the piece already, else the cheapest:
        -- told once each has its price)
        local on = step.source.effect
        local function Better(a, b)
            if a.score ~= b.score then return a.score > b.score end
            if (a.effect == on) ~= (b.effect == on) then return a.effect == on end
            if a.price ~= b.price then return (a.price or math.huge) < (b.price or math.huge) end
            return a.spell < b.spell
        end
        table.sort(found, Better)
        -- (all kept from quests: the last of them makes way for the best that isn't)
        local other
        for i, one in ipairs(found) do
            if not one.quest then other = i break end
        end
        if other and other > 1 + MORE then found[1 + MORE] = found[other] end
        for i = 1, math.min(#found, 1 + MORE) do
            local one = found[i]
            costs[one.spell] = costs[one.spell] or Cost(one.spell, one.item, one.quest)
            for k, v in pairs(costs[one.spell]) do one[k] = v end
        end
        for i = #found, 2 + MORE, -1 do found[i] = nil end
        table.sort(found, Better)
        local best = found[1]
        if best then
            best.done, best.other = on == best.effect or nil, on ~= nil and on ~= best.effect or nil
            best.more = {}
            for i = 2, math.min(#found, 1 + MORE) do best.more[i - 1] = found[i] end
        end
        step.enchant = best
    end
end
