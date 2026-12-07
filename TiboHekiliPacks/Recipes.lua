-- The personal priorities, each as a recipe: a built-in priority of Hekili
-- Forever (`source`) and what to change in a copy of it (`build`). Core.lua
-- rebuilds a recipe's priority whenever its built-in changes version or
-- REVISION below changes, so raise REVISION after editing anything here.
-- License: GPL-3.0-or-later.
local _, ns = ...

ns.REVISION = 2

local function Copy(value)
    if type(value) ~= "table" then
        return value
    end
    local copy = {}
    for k, v in pairs(value) do
        copy[k] = Copy(v)
    end
    return copy
end
ns.Copy = Copy

---------------------------------------------------------------------------
-- Rogue: a PvP list while the target is an enemy player.
-- tools/pvp_sim.lua runs these lists dry.
---------------------------------------------------------------------------
-- Every term below is one the shipped priorities use or one read in Hekili's
-- State.lua / Hekili_Rogue (target.is_player, target.is_friendly, stealthed.all).
local PVP = "target.is_player&!target.is_friendly"
local PVE = "!target.is_player||target.is_friendly"
-- Hekili's simulation does not apply Cheap Shot, Kidney Shot, Gouge or Blind
-- to the target (their handlers only give the combo points), so the icons
-- after the first one cannot rely on those debuffs. The lines time each
-- effect from its ability's cooldown instead, which the simulation and the
-- game both know: Gouge lasts 4 of its 10 s, Kidney Shot at least 4 of its
-- 20 s, Blind 10 s of its cooldown. Cheap Shot has no cooldown: the action
-- right after it is never a control.
-- An effect only counts while its ability was the last action on the global
-- cooldown (`prev_gcd`: Hekili's `prev` also counts Evasion or a potion,
-- which do not replace a Gouge): anything cast since has already replaced it.
local NOT_GOUGED = "(!prev_gcd.1.gouge||cooldown.gouge.remains<=6)"
local NOT_BLINDED = "(!prev_gcd.1.blind||cooldown.blind.remains<=cooldown.blind.duration-10)"
local NOT_KIDNEYED = "cooldown.kidney_shot.remains<=16"
-- Damage breaks Gouge, Blind and Sap: nothing that hits while one is up.
local HIT = NOT_GOUGED .. "&" .. NOT_BLINDED .. "&!debuff.sap.up"
-- Kidney Shot exists on this character and is off cooldown.
local KIDNEY = "action.kidney_shot.known&cooldown.kidney_shot.ready"
-- A builder never spends the energy of a control that is due: with Kidney
-- Shot ready and three points it needs energy for both, and so it does with
-- Gouge ready while Kidney Shot is on cooldown.
local function Build(action)
    local cost = "action." .. action .. ".cost"
    return "combo_points.current<5&" .. HIT .. "&(!(" .. KIDNEY .. ")||combo_points.current<3||energy.lo>=action.kidney_shot.cost+" .. cost
        .. ")&(!action.kidney_shot.known||cooldown.kidney_shot.ready||!cooldown.gouge.ready||energy.lo>=action.gouge.cost+" .. cost .. ")"
end

-- The stunlock, in the classic order: Cheap Shot from stealth, build points
-- during it, Kidney Shot as it ends, Gouge after Kidney Shot, then Blind,
-- Vanish and Cheap Shot again. No bleeds (they break Gouge and Blind) and no
-- positional attacks. Costs, durations and cooldowns are the ones Hekili
-- Forever states from the client's data (Cheap Shot 60 energy and 4 s, Kidney
-- Shot 25 energy and 20 s cooldown, Gouge 45 energy, 4 s and 10 s cooldown):
-- 100 energy pays Cheap Shot, one builder and Kidney Shot at three points,
-- which is why Kidney Shot goes at three and not at four.
-- Every line that needs an ability the character may not have yet names it
-- with `action.<name>.known`, as the shipped priorities do, so the list
-- works at any level: without Kidney Shot it is Cheap Shot (once known) and
-- plain damage, and Gouge is left to the player.
-- Levels (warcraft.wiki.gg, Rogue abilities (Forever)): Gouge 6, Vanish 22,
-- Shank 24, Cheap Shot 26, Kidney Shot 30, Blind 34.
-- Diminishing returns: one Forever-labelled guide (Mobalytics, read only
-- through search excerpts) puts Cheap Shot and Kidney Shot in separate
-- categories, Gouge and Sap together, and Blind in none, which is what this
-- order assumes. No official statement was found.
local STUNLOCK = {
    -- A target that casts is not under a control: Kick first. Not from
    -- stealth, where Cheap Shot stops the cast as well. As in the built-in
    -- lists, it needs Hekili's interrupts toggle on.
    { action = "kick", criteria = "target.casting&!stealthed.all" },
    { action = "premeditation", use_off_gcd = 1, criteria = "stealthed.all&combo_points.current<=3" },
    { action = "cheap_shot", criteria = "stealthed.all" },
    -- At three points or more, once the action after Cheap Shot is done and
    -- (when the game shows it) Cheap Shot is about to end; from a Gouge, in
    -- its last second.
    { action = "kidney_shot", criteria = "combo_points.current>=3&!prev_gcd.1.cheap_shot&debuff.cheap_shot.remains<=1&(!prev_gcd.1.gouge||cooldown.gouge.remains<=7)&"
        .. NOT_BLINDED .. "&!debuff.sap.up" },
    -- After Kidney Shot has run out, while it is on cooldown: four seconds
    -- of control and of energy.
    { action = "gouge", criteria = "action.kidney_shot.known&!cooldown.kidney_shot.ready&" .. NOT_KIDNEYED .. "&!prev_gcd.1.cheap_shot&"
        .. NOT_BLINDED .. "&!debuff.sap.up" },
    -- After that Gouge, with Kidney Shot still more than four seconds away.
    { action = "blind", criteria = "action.kidney_shot.known&cooldown.kidney_shot.remains>4&" .. NOT_KIDNEYED .. "&!cooldown.gouge.ready&"
        .. NOT_GOUGED .. "&!prev_gcd.1.cheap_shot&!debuff.sap.up" },
    { action = "vanish", use_off_gcd = 1, criteria = "action.cheap_shot.known&prev_gcd.1.blind&cooldown.blind.remains>cooldown.blind.duration-10"
        .. "&!stealthed.all" },
    { action = "preparation", criteria = "action.kidney_shot.known&!cooldown.kidney_shot.ready&(!action.vanish.known||!cooldown.vanish.ready)&"
        .. HIT },
    { action = "cold_blood", use_off_gcd = 1, criteria = "combo_points.current>=5&" .. HIT },
    { action = "eviscerate", criteria = "combo_points.current>=5&" .. HIT
        .. "&(!action.kidney_shot.known||cooldown.kidney_shot.remains>3)" },
    -- Shank costs 5 energy and gives 15 back (warcraft.wiki.gg, Shank; no
    -- combo point), so it pays for the next builder. It breaks stealth.
    { action = "shank", criteria = "!stealthed.all&" .. HIT },
    { action = "ghostly_strike", criteria = Build("ghostly_strike") },
    { action = "hemorrhage", criteria = Build("hemorrhage") },
    { action = "sinister_strike", criteria = "!action.hemorrhage.known&" .. Build("sinister_strike") },
}
-- Subtlety's Death Mark burst (the player's build: Premeditation, Initiative,
-- Dirty Deeds, Ghostly Strike, Boot Knife 5/5, Death Mark, Preparation).
-- Death Mark stores part of the damage done in its 6 s, bleeds at twice the
-- rate, and deals it when it ends (Hekili_Rogue: aura 1325758, 6 s; the
-- storing from foreverbattlegrounds.com). Its payout should land while the
-- target is stunned, so Kidney Shot goes when the mark has no more seconds
-- left than the stun has (Kidney Shot lasts as many seconds as its points:
-- 3.0 s at three and 2.0 s and 2.1 s at two in the combat log, level 40,
-- 2026-12-04).
-- Two orders:
-- * Most players: Cheap Shot, Rupture, Shank, Ghostly Strike, Garrote, then
--   the mark with both bleeds ticking (the order the player brought);
--   Preparation brings Premeditation and Shank back for a Kidney Shot of four
--   points over the payout.
-- * Mage (it removes curses, and Death Mark is one per one guide): the mark
--   right after Cheap Shot, Kidney Shot as Cheap Shot ends. The druid was
--   here too; it gets the first order now, at the player's request: in the
--   combat log of 2026-12-04 a feral druid removed neither of two marks, and
--   the one with Garrote ticking paid 279 against 153 for the one without.
-- A Ghostly Strike that does not land gives no Garrote and is on cooldown all
-- the same (combat log, 2026-12-03): the mark then goes with Rupture alone.
-- No Sprint line for a target that walks away (the druid did, as Cheap Shot
-- ended): too situational for the list, the player's call. It would belong
-- only with Improved Sprint while rooted, and Hekili's lists cannot see a
-- root on the player (State.lua reads loss of control for school lockouts
-- only).
-- Gouge and Blind have no place here: the bleeds would break them.
-- Hekili gives Premeditation no Stealth requirement; Classic had one, not
-- checked in Forever.
local DECURSER = "(target.class='mage')"
local DEATHMARK = {
    -- As in the stunlock list.
    { action = "kick", criteria = "target.casting&!stealthed.all" },
    { action = "premeditation", use_off_gcd = 1, criteria = "stealthed.all&combo_points.current<=3" },
    { action = "cheap_shot", criteria = "stealthed.all" },
    { action = "death_mark", criteria = DECURSER .. "&combo_points.current>=5&prev_gcd.1.cheap_shot" },
    { action = "kidney_shot", criteria = "debuff.death_mark.up&combo_points.current>=3"
        .. "&debuff.death_mark.remains<=combo_points.current&debuff.cheap_shot.remains<=1" },
    { action = "rupture", criteria = "!" .. DECURSER .. "&combo_points.current>=5&!debuff.rupture.up&!debuff.death_mark.up" },
    { action = "death_mark", criteria = "!" .. DECURSER .. "&combo_points.current>=5&debuff.rupture.up&debuff.garrote.up" },
    { action = "death_mark", criteria = "!" .. DECURSER .. "&combo_points.current>=5&debuff.rupture.up&!debuff.garrote.up"
        .. "&!buff.ghostly_strike_next.up&!cooldown.ghostly_strike.ready" },
    -- With the mark up, Kidney Shot ready and no points coming.
    { action = "preparation", criteria = "debuff.death_mark.up&combo_points.current<3&cooldown.kidney_shot.ready"
        .. "&cooldown.shank.remains>1&!cooldown.ghostly_strike.ready&!buff.ghostly_strike_next.up" },
    { action = "premeditation", use_off_gcd = 1, criteria = "debuff.death_mark.up&combo_points.current<=3&cooldown.kidney_shot.ready" },
    { action = "shank", criteria = "!stealthed.all&combo_points.current<=3" },
    { action = "ghostly_strike", criteria = "!stealthed.all&combo_points.current<5" },
    { action = "garrote", criteria = "!debuff.garrote.up&buff.ghostly_strike_next.up" },
    { action = "eviscerate", criteria = "combo_points.current>=5&!debuff.death_mark.up&(debuff.rupture.up||" .. DECURSER .. ")" },
    { action = "hemorrhage", criteria = "!stealthed.all&combo_points.current<5" },
    { action = "sinister_strike", criteria = "!action.hemorrhage.known&!stealthed.all&combo_points.current<5" },
}

-- Before the fight, in the open: Stealth first, so it starts with Cheap
-- Shot. A pre-pull line: it goes in the `precombat` list, which the engine
-- walks before `default` and drops once combat starts.
local OPENER = { action = "stealth", criteria = PVP .. "&action.cheap_shot.known&!stealthed.all" }

-- For tools/pvp_sim.lua.
ns.lists = { stunlock = STUNLOCK, deathmark = DEATHMARK, opener = OPENER }

-- `pack` (a copy of the built-in) with its `default` list moved to `pve` and
-- `list` run instead against an enemy player.
local function PvP(list)
    return function(pack)
        local lists = pack.lists
        local pvp = {}
        -- The built-in's own defensive lines (Evasion, healthstone, potion) open the PvP list too.
        for _, entry in ipairs(lists.default) do
            local criteria = entry.criteria or ""
            if criteria:find("settings.", 1, true) and criteria:find("health.pct", 1, true) then
                pvp[#pvp + 1] = Copy(entry)
            end
        end
        for _, entry in ipairs(list) do
            entry = Copy(entry)
            entry.enabled = true
            pvp[#pvp + 1] = entry
        end
        lists.pve = lists.default
        -- Vanish stays out of the PvE list: only the PvP list recommends it.
        for _, entry in ipairs(lists.pve) do
            if entry.action == "vanish" then
                entry.enabled = false
            end
        end
        lists.pvp = pvp
        -- The engine keeps walking a list after a called one returns nothing,
        -- so `default` holds only the two calls and each has its own condition.
        lists.default = {
            { action = "call_action_list", list_name = "pvp", criteria = PVP, enabled = true },
            { action = "call_action_list", list_name = "pve", criteria = PVE, enabled = true },
        }
        -- The built-in's pre-pull lines belong to PvE.
        lists.precombat = lists.precombat or {}
        for _, entry in ipairs(lists.precombat) do
            entry.criteria = (entry.criteria and entry.criteria ~= "") and ("(" .. entry.criteria .. ")&(" .. PVE .. ")") or PVE
        end
        local opener = Copy(OPENER)
        opener.enabled = true
        table.insert(lists.precombat, 1, opener)
    end
end

---------------------------------------------------------------------------
-- Tanks: lines that only run in a group or under a solo exception.
---------------------------------------------------------------------------
-- Each gate adds `&(when)` to the entries of `list` whose action is `action`
-- (and whose criteria contains `match`, when given). It must find exactly
-- `count` entries (1 when omitted): a built-in that changed shape fails the
-- rebuild, and Core.lua keeps the previous priority and says so.
local function Gates(gates)
    return function(pack)
        for _, gate in ipairs(gates) do
            local found = 0
            for _, entry in ipairs(pack.lists[gate.list] or {}) do
                local criteria = entry.criteria or ""
                if entry.action == gate.action and (not gate.match or criteria:find(gate.match, 1, true)) then
                    entry.criteria = (criteria ~= "" and ("(" .. criteria .. ")&") or "") .. "(" .. gate.when .. ")"
                    found = found + 1
                end
            end
            local count = gate.count or 1
            if found ~= count then
                error(("the gate on %s found %d lines in %s, expected %d"):format(gate.action, found, gate.list, count), 0)
            end
        end
    end
end

ns.recipes = {
    { class = "ROGUE", source = "Combat (wowsims.com)", name = "Combat + PvP stunlock", build = PvP(STUNLOCK),
        desc = "%s against everything else, and a stunlock list while the target is an enemy player." },
    { class = "ROGUE", source = "Assassination (wowsims.com)", name = "Assassination + PvP stunlock", build = PvP(STUNLOCK),
        desc = "%s against everything else, and a stunlock list while the target is an enemy player." },
    { class = "ROGUE", source = "Subtlety (wowsims.com)", name = "Subtlety + PvP stunlock", build = PvP(STUNLOCK),
        desc = "%s against everything else, and a stunlock list while the target is an enemy player." },
    { class = "ROGUE", source = "Subtlety (wowsims.com)", name = "Subtlety + PvP Death Mark", build = PvP(DEATHMARK),
        desc = "%s against everything else, and a Death Mark burst while the target is an enemy player." },
    {
        class = "PALADIN", source = "Protection (wowsims.com)", name = "Paladin Protection (contextual)",
        desc = "Context-aware copy of %s: identical in a group.",
        build = Gates({
            -- hekili-sim: solo, Righteous Fury only changes damage taken, and only through these two talents
            { list = "precombat", action = "righteous_fury", match = "!buff.righteous_fury.up",
                when = "group||talent.improved_righteous_fury.enabled||talent.iron_creed.enabled" },
        }),
    },
    {
        class = "WARRIOR", source = "Protection (wowsims.com)", name = "Warrior Protection (contextual)",
        desc = "Context-aware copy of %s: identical in a group.",
        build = Gates({
            -- hekili-sim (apls/warrior_protection/ttd_sunder): no Sunder Armor on a target about to die
            { list = "default", action = "sunder_armor", count = 3, when = "group||target.time_to_die>10" },
        }),
    },
}
