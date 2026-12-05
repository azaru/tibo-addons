-- Builds Hekili Forever priorities for the rogue that switch to a stunlock
-- list while the target is an enemy player, from the priorities the
-- installed Hekili ships, and a Death Mark burst for Subtlety. Nothing of
-- Hekili is modified: the result is four import strings (one per talent tree,
-- and the Death Mark one) written to a Markdown file.
-- Usage (from the project root, needs LuaJIT or Lua 5.1):
--   luajit tools/hekili_pvp.lua "<path to Interface/AddOns>" docs/hekili/rogue-pvp-stunlock.md
-- License: GPL-3.0-or-later.
local ADDONS, OUT = assert(arg[1], "path to Interface/AddOns"):gsub("/*$", "/"), assert(arg[2], "output file")

-- Hekili's own serialization libraries, loaded as they are.
strmatch, strfind, strsub, strlen, strbyte, strchar, format, gsub, tinsert, tconcat =
    string.match, string.find, string.sub, string.len, string.byte, string.char, string.format, string.gsub,
    table.insert, table.concat
geterrorhandler = function() return print end
dofile(ADDONS .. "Hekili/Libs/LibStub/LibStub.lua")
dofile(ADDONS .. "Hekili/Libs/LibDeflate/LibDeflate.lua")
dofile(ADDONS .. "Hekili/Libs/AceSerializer-3.0/AceSerializer-3.0.lua")
local Deflate, Serializer = LibStub("LibDeflate"), LibStub("AceSerializer-3.0")

-- The format of Hekili's "share" strings (Options.lua, TableToString with
-- forChat): "Hekili:" + print-encoded deflate of the serialized table.
local function Decode(text)
    local ok, value = Serializer:Deserialize(Deflate:DecompressDeflate(Deflate:DecodeForPrint(text:sub(8))))
    assert(ok, value)
    return value
end
local function Encode(value)
    return "Hekili:" .. Deflate:EncodeForPrint(Deflate:CompressDeflate(Serializer:Serialize(value), { level = 9 }))
end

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

-- For a dry run of the list (tools use): the entries as written; the
-- pre-pull line first, with the fight's clock standing in for "precombat".
if arg[3] == "list" then
    print(OPENER.action .. "\t0\t" .. OPENER.criteria .. "&time=0")
    for _, entry in ipairs(arg[4] == "deathmark" and DEATHMARK or STUNLOCK) do
        print(entry.action .. "\t" .. (entry.use_off_gcd and "1" or "0") .. "\t" .. entry.criteria)
    end
    return
end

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

local function Same(a, b)
    if type(a) ~= "table" or type(b) ~= "table" then
        return a == b
    end
    for k, v in pairs(a) do
        if not Same(v, b[k]) then
            return false
        end
    end
    for k in pairs(b) do
        if a[k] == nil then
            return false
        end
    end
    return true
end

-- The SimC-style text Hekili keeps next to the lists (payload.profile).
local function Profile(lists)
    local lines, names = {}, {}
    for name in pairs(lists) do
        names[#names + 1] = name
    end
    table.sort(names)
    for _, name in ipairs(names) do
        for index, entry in ipairs(lists[name]) do
            local parts, keys = { entry.action }, {}
            for key in pairs(entry) do
                if key ~= "action" and key ~= "criteria" and key ~= "enabled" then
                    keys[#keys + 1] = key
                end
            end
            table.sort(keys)
            for _, key in ipairs(keys) do
                parts[#parts + 1] = (key == "list_name" and "name" or key) .. "=" .. tostring(entry[key])
            end
            if entry.criteria and entry.criteria ~= "" then
                parts[#parts + 1] = "if=" .. entry.criteria:gsub("||", "|")
            end
            lines[#lines + 1] = "actions" .. (name == "default" and "" or ("." .. name))
                .. (index == 1 and "=" or "+=/") .. table.concat(parts, ",")
        end
    end
    return table.concat(lines, "\n")
end

local file = assert(io.open(ADDONS .. "Hekili_Rogue/Rogue.lua"))
local source = file:read("*a")
file:close()
local out = { "# Hekili Forever: rogue priorities with a PvP stunlock list", "",
    "Generated by `tools/hekili_pvp.lua` from the priorities of the installed Hekili Forever. Import the one of your",
    "talent tree in Hekili (Priorities, Import), then choose it as the priority of that tree.", "",
    "Against an enemy player the `pvp` list runs: Cheap Shot from stealth, builders, Kidney Shot at three or more",
    "points as Cheap Shot ends, Gouge between stuns, then Blind, Vanish and Cheap Shot again. Everything else runs the",
    "shipped list (`pve`), with its Vanish line off. Vanish, Premeditation, Preparation and Cold Blood need Hekili's",
    "cooldowns toggle on. Not tested in game.", "" }
local count = 0
-- One pack: the shipped priority `pack` (named `name`) against everything
-- else, and `list` against an enemy player.
local function AddPack(pack, name, date, list, label, desc)
    local lists = pack.payload.lists
    local pvp = {}
    -- The shipped priority's own defensive lines (Evasion, healthstone, potion) open the PvP list too.
    for _, entry in ipairs(lists.default) do
        if (entry.criteria or ""):find("settings.", 1, true) and (entry.criteria or ""):find("health.pct", 1, true) then
            pvp[#pvp + 1] = Copy(entry)
        end
    end
    for _, entry in ipairs(list) do
        entry = Copy(entry)
        entry.enabled = true
        pvp[#pvp + 1] = entry
    end
    lists.pve = lists.default
    -- Vanish stays out of the PvE list, at the player's request: with the
    -- ability enabled in Hekili, only the PvP list recommends it.
    for _, entry in ipairs(lists.pve) do
        if entry.action == "vanish" then
            entry.enabled = false
        end
    end
    lists.pvp = pvp
    -- The engine keeps walking a list after a called one returns nothing, so
    -- `default` holds only the two calls and each has its own condition.
    lists.default = {
        { action = "call_action_list", list_name = "pvp", criteria = PVP, enabled = true },
        { action = "call_action_list", list_name = "pve", criteria = PVE, enabled = true },
    }
    -- The shipped pre-pull lines belong to PvE; against a player the
    -- pre-pull is Stealth and the opener Cheap Shot.
    lists.precombat = lists.precombat or {}
    for _, entry in ipairs(lists.precombat) do
        entry.criteria = (entry.criteria and entry.criteria ~= "") and ("(" .. entry.criteria .. ")&(" .. PVE .. ")") or PVE
    end
    local opener = Copy(OPENER)
    opener.enabled = true
    table.insert(lists.precombat, 1, opener)
    pack.name = name:match("^(%a+)") .. " + " .. label
    pack.date = tonumber(date) + 1
    pack.payload.date, pack.payload.version = pack.date, pack.date
    pack.payload.desc = name .. " against everything else, and " .. desc .. " while the target is an enemy player."
    pack.payload.author = "TiboRoleBind tools/hekili_pvp.lua, from " .. tostring(pack.payload.author)
    pack.payload.profile = Profile(lists)
    out[#out + 1] = "## " .. pack.name
    out[#out + 1] = ""
    out[#out + 1] = "```text"
    out[#out + 1] = Encode(pack)
    out[#out + 1] = "```"
    out[#out + 1] = ""
end

local DEATHMARK_NOTE = { "Subtlety + PvP Death Mark: against an enemy player, Cheap Shot, Rupture, Shank, Ghostly Strike,",
    "Garrote and Death Mark with both bleeds ticking; Preparation brings Premeditation and Shank back for a Kidney",
    "Shot that holds the target while the mark pays out. Against a mage (it removes curses) the mark goes right",
    "after Cheap Shot and Kidney Shot follows Cheap Shot. If Ghostly Strike does not land, the mark goes with Rupture",
    "alone. Preparation and Premeditation need Hekili's cooldowns toggle on. Not tested in game.", "" }

local count = 0
for name, date, text in source:gmatch('RegisterPack%(%s*"([^"]+)",%s*(%d+),%s*%[%[(Hekili:.-)%]%]') do
    local pack = Decode(text)
    -- The encoding must give back what it was given before anything is built on it.
    assert(Same(Decode(Encode(pack)), pack), "round trip of " .. name)
    local plain = Copy(pack)
    AddPack(pack, name, date, STUNLOCK, "PvP stunlock", "a stunlock list")
    count = count + 1
    if name:match("^Subtlety") then
        for _, line in ipairs(DEATHMARK_NOTE) do
            out[#out + 1] = line
        end
        AddPack(plain, name, date, DEATHMARK, "PvP Death Mark", "a Death Mark burst")
        count = count + 1
    end
end
assert(count > 0, "no priorities found in Hekili_Rogue/Rogue.lua")
local result = assert(io.open(OUT, "w"))
result:write(table.concat(out, "\n"))
result:close()
print(count .. " priorities written to " .. OUT)
