-- TiboHub: SkillUp Forever as the provider of Crafting
-- (Crafting.lua), from its public API, SkillUpForever.API, whose
-- functions have the same names as Crafting's.
-- License: GPL-3.0-or-later.
local Hub = TiboHub

local S = { key = "SkillUpForever", name = "SkillUp Forever" }

function S.Api()
    return type(SkillUpForever) == "table" and SkillUpForever.API or nil
end

function S.ApiVersion(api) return api.version end

function S.Supports(name)
    local api = S.Api()
    return api ~= nil and type(api[name]) == "function"
end

for _, name in ipairs({ "Professions", "Recipes", "Recipe", "RecipeRequirement", "RecipeSources", "SubComponents",
    "Characters", "Knows" }) do
    S[name] = function(...) return S.Api()[name](...) end
end

Hub.Registry.Add("crafting", S)
