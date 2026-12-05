-- TiboKit data: Forever Leveling BiS as the provider of Scores
-- (Data/Scores.lua), from its public API, ForeverLevelingBiS_API (version 1:
-- OnChanged; 2: GetSpec, GetWeights, ScoreItem, GetGain; 4: GetSpecLines and
-- spec lines for ScoreItem and GetGain). The one thing outside that API is
-- its "class armor type only" setting (ForeverLevelingBiSDB.classArmorOnly),
-- flipped by GainAnyArmor alone and always put back.
-- License: GPL-3.0-or-later.
local Data = TiboKit.Data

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

function F.Spec() return Call("GetSpec") end
function F.SpecLines() return Call("GetSpecLines") end
function F.Weights(classFile, spec, level, setup) return Call("GetWeights", classFile, spec, level, setup) end
function F.Gain(item, line, opts) return Call("GetGain", item, line, opts) end
function F.Score(item, offHand, line) return Call("ScoreItem", item, offHand, line) end

-- (its API keeps every listener: several callers may subscribe)
function F.OnChanged(func)
    local api = F.Api()
    if not (api and api.OnChanged) then return false end
    api.OnChanged(func)
    return true
end

function F.BothArmorTypes()
    return type(ForeverLevelingBiSDB) == "table" and type(ForeverLevelingBiSDB.classArmorOnly) == "boolean"
end

-- The player's setting goes first: the addon keeps the gear it compares with
-- (the best in the bags, for some specs) under it.
function F.GainAnyArmor(item)
    local api = F.Api()
    if not (api and api.GetGain) then return nil, false, false end
    if not F.BothArmorTypes() then
        local ok, gain, loading = pcall(api.GetGain, item)
        return ok and gain, false, ok and loading
    end
    local db = ForeverLevelingBiSDB
    local was = db.classArmorOnly
    local ok, gain, loading = pcall(api.GetGain, item)
    db.classArmorOnly = not was
    local okOther, other, otherLoading = pcall(api.GetGain, item)
    db.classArmorOnly = was
    if not (ok and okOther) then return nil, false, false end
    local any, class = gain, other -- not `was and gain or other`: a nil gain would fall through to the other
    if was then any, class = other, gain end
    return any, any and class == nil, loading or otherLoading
end

Data.Registry.Add("scores", F)
