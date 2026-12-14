-- TiboHub: SkillUp Forever as the provider of Crafting
-- (Crafting.lua), from its public API, SkillUpForever.API, whose
-- functions have the same names as Crafting's and are passed on whole: their
-- answers are SkillUp's own tables (fresh on every call, the caller's to keep).
-- Each is there only while that API has it (by its `minor`: 2 ShoppingList,
-- 4 RequiredMaterials, 5 Subscribe, 18 RecipeSkill's chanceMultiplier).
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
    "Characters", "Knows", "Subscribe", "RecipeSkill", "RequiredMaterials", "ShoppingList" }) do
    S[name] = function(...) return S.Api()[name](...) end
end

Hub.Registry.Add("crafting", S)
