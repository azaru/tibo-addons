-- TiboHub: Forever Leveling BiS as the provider of Scores
-- (Scores.lua), from its public API, ForeverLevelingBiS_API (version 1:
-- OnChanged; 2: GetSpec, GetWeights, ScoreItem, GetGain; 4: GetSpecLines and
-- spec lines for ScoreItem and GetGain; 6: GetWishList, GetWishLists,
-- OnWishListChanged, GetTotals, GetEnchantScore, GetSources). Each function is called
-- only while the API has it.
-- Outside that API, read from its saved variables (internals, no public
-- API; every step guarded, read as v1.16.1 keeps them):
--   ForeverLevelingBiSChar.key          the character's entry in chars
--   ForeverLevelingBiSDB.classArmorOnly the account's armor switch of before,
--                                       which decides while armorOn is nil
--   ForeverLevelingBiSDB.chars[key]:
--     armorOn, armorByType, armorHide   the character's armor filter
--     target                            the Enemy type picked
--     biome                             the Biome pick (its 1.17.0 on):
--                                       { place, time }, nil with none
--     blacklist                         { [kind] = { [key] = name or true } }
--     talentStats                       typed talent hit and defense:
--                                       { ["CLASS:spec"] =
--                                         { hit, spellHit, defense } }
-- GainAnyArmor alone writes: it flips armorOn, armorByType and
-- classArmorOnly, and always puts the player's values back. Signature reads.
-- Not tested in game: the per-character flip and Signature, read from
-- BiS's code only.
-- License: GPL-3.0-or-later.
local Hub = TiboHub

local F = { key = "ForeverLevelingBiS", name = "Forever Leveling BiS" }

function F.Api()
    local api = ForeverLevelingBiS_API
    return type(api) == "table" and api or nil
end

function F.Has(api, need)
    return (api.version or 1) >= (need.minVersion or 1)
end

function F.Old() return true end

function F.ApiVersion(api) return api.version end

-- (each function only while the API has it: older versions lack some)
local function Call(name, ...)
    local api = F.Api()
    local fn = api and api[name]
    if not fn then return nil end
    return fn(...)
end

-- The API's function behind each of the surface's.
local BEHIND = { Spec = "GetSpec", SpecLines = "GetSpecLines", Weights = "GetWeights", Gain = "GetGain",
    Score = "ScoreItem", WishList = "GetWishList", WishLists = "GetWishLists", Totals = "GetTotals",
    OnChanged = "OnChanged", OnWishListChanged = "OnWishListChanged", GainAnyArmor = "GetGain",
    PvPWeights = "GetWeights", PvPEnchantScore = "GetEnchantScore", EnchantScore = "GetEnchantScore", DropChances = "GetSources" }

function F.Supports(name)
    if type(F[name]) ~= "function" then return false end
    local api = F.Api()
    return not BEHIND[name] or api ~= nil and type(api[BEHIND[name]]) == "function"
end

function F.Spec() return Call("GetSpec") end
function F.SpecLines() return Call("GetSpecLines") end
function F.Weights(classFile, spec, level, setup) return Call("GetWeights", classFile, spec, level, setup) end
-- (version 9 on: "<spec>pvp", from 60; one is its own)
local function PvPBuild(spec)
    local api = F.Api()
    if not (spec and api and (api.version or 1) >= 9) then return nil end
    return spec:match("pvp$") and spec or spec .. "pvp"
end
function F.PvPWeights(classFile, spec, setup)
    local build = PvPBuild(spec)
    return build and (Call("GetWeights", classFile, build, 60, setup))
end
function F.PvPEnchantScore(classFile, spec, setup, spell)
    local build = PvPBuild(spec)
    return build and Call("GetEnchantScore", classFile, build, 60, setup, spell)
end
function F.Gain(item, line, opts) return Call("GetGain", item, line, opts) end
function F.Score(item, offHand, line) return Call("ScoreItem", item, offHand, line) end
-- Not tested in game: the five below, read from API.md (version 6).
function F.EnchantScore(classFile, spec, level, setup, spell, offHand)
    return Call("GetEnchantScore", classFile, spec, level, setup, spell, offHand)
end
function F.DropChances(item)
    local out
    for _, s in ipairs(Call("GetSources", item) or {}) do
        local chance = s.type == "drop" and s.npc and tonumber(s.pct)
        if chance then
            local name = s.npc == "Trash" and Hub.Dungeons.TRASH or s.npc
            out = out or {}
            out[name] = math.max(out[name] or 0, chance)
        end
    end
    return out
end
function F.WishList() return Call("GetWishList") end
function F.WishLists() return Call("GetWishLists") end
function F.Totals(line) return Call("GetTotals", line) end

-- (its API keeps every listener: several callers may subscribe)
function F.OnChanged(func)
    local api = F.Api()
    if not (api and api.OnChanged) then return false end
    api.OnChanged(func)
    return true
end

-- Not tested in game (API.md, version 6).
function F.OnWishListChanged(func)
    local api = F.Api()
    if not (api and api.OnWishListChanged) then return false end
    api.OnWishListChanged(func)
    return true
end

-- Saved variables -----------------------------------------------------------

-- Its saved table, and the character's entry in it (nil while not found: the
-- character's key isn't settled yet, or a version without entries); nil for
-- both while there is no saved table.
local function Saved()
    local db = ForeverLevelingBiSDB
    if type(db) ~= "table" then return nil end
    local char = type(ForeverLevelingBiSChar) == "table" and ForeverLevelingBiSChar
    local key = char and char.key
    local entry = key ~= nil and type(db.chars) == "table" and db.chars[key]
    return db, type(entry) == "table" and entry or nil
end

-- The armor rule as BiS works it out from them (its ns.ArmorFilter and
-- ns.ArmorRule): true for Class armor, false for any armor, "types" for
-- armor types unticked in its list.
local function ArmorRule(db, entry)
    local on = entry and entry.armorOn
    if on == nil then on = db.classArmorOnly == true end
    if not on then return false end
    if not (entry and entry.armorByType == true) then return true end
    local hide = type(entry.armorHide) == "table" and entry.armorHide or {}
    for sc = 1, 4 do
        if hide[sc] then return "types" end
    end
    return false
end

-- Whether GainAnyArmor can score both ways: the character's entry is found,
-- or (a version without entries) the account's switch has been set. Not
-- while there are entries and this character's isn't settled: the one BiS
-- reads then may keep a filter of its own.
function F.BothArmorTypes()
    local db, entry = Saved()
    if not db then return false end
    if entry then return true end
    return type(db.chars) ~= "table" and type(db.classArmorOnly) == "boolean"
end

-- GetGain with Class armor (`on`) or any armor, every place the filter is
-- kept set so. Errors caught: the caller puts the values back after.
local function GainWith(api, item, db, entry, on)
    db.classArmorOnly = on
    if entry then entry.armorOn, entry.armorByType = on, nil end
    return pcall(api.GetGain, item)
end

-- The player's setting goes first: the addon keeps the gear it compares with
-- (the best in the bags, for some specs) under the setting it was built with.
-- A rule that is already one of the two passes stands for it.
function F.GainAnyArmor(item)
    local api = F.Api()
    if not (api and api.GetGain) then return nil, false, false end
    if not F.BothArmorTypes() then
        local ok, gain, loading = pcall(api.GetGain, item)
        return ok and gain, false, ok and loading
    end
    local db, entry = Saved()
    local rule = ArmorRule(db, entry)
    local wasSwitch = db.classArmorOnly
    local wasOn, wasByType
    if entry then wasOn, wasByType = entry.armorOn, entry.armorByType end
    local ok, gain, loading = pcall(api.GetGain, item)
    local okAny, any, anyLoading, okClass, class, classLoading
    if rule == true then
        okClass, class, classLoading = ok, gain, loading
    else
        okClass, class, classLoading = GainWith(api, item, db, entry, true)
    end
    if rule == false then
        okAny, any, anyLoading = ok, gain, loading
    else
        okAny, any, anyLoading = GainWith(api, item, db, entry, false)
    end
    db.classArmorOnly = wasSwitch
    if entry then entry.armorOn, entry.armorByType = wasOn, wasByType end
    if not (okAny and okClass) then return nil, false, false end
    return any, any and class == nil, anyLoading or classLoading
end

-- Signature ------------------------------------------------------------------

-- `value` as text, a table's keys sorted (pairs' order changes), `depth`
-- levels down at most.
local function Text(value, depth)
    if type(value) ~= "table" then return tostring(value) end
    if depth <= 0 then return "{}" end
    local keys = {}
    for k in pairs(value) do keys[#keys + 1] = k end
    table.sort(keys, function(a, b) return tostring(a) < tostring(b) end)
    local parts = {}
    for i, k in ipairs(keys) do parts[i] = tostring(k) .. "=" .. Text(value[k], depth - 1) end
    return "{" .. table.concat(parts, ",") .. "}"
end

-- What changes GetGain and ScoreItem without OnChanged firing or GetWeights
-- changing (v1.22.0's BagMarks.lua fires OnChanged on the armor filter, the
-- Weapons box, weights, the tank slider, spec lines and gear, not on these):
-- the Enemy type, the Biome pick, the blacklist and typed talent hit and
-- defense; and the character and its level, for a cache keyed on the weights
-- (OnChanged fires on a level up, but some item effects grow with the level
-- inside one weight bracket). Nil while the character's entry isn't found.
function F.Signature()
    local _, entry = Saved()
    if not entry then return nil end
    local level = UnitLevel and UnitLevel("player")
    return table.concat({ tostring(ForeverLevelingBiSChar.key), tostring(level), tostring(entry.target),
        Text(entry.biome, 1), Text(entry.blacklist, 3), Text(entry.talentStats, 3) }, "|")
end

Hub.Registry.Add("scores", F)
