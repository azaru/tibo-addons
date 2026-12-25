-- TiboHub: professions and recipes, from a profession-planning addon
-- (Providers/SkillUpForever.lua today; for RecipeSources, also
-- Providers/WhatsTraining.lua after it). Each function answers what the
-- provider does, every value it returns (often a value and the reason there
-- is none: "loading", "none"); nil while no provider loaded has that
-- function. What is asked of one recipe (Recipe, RecipeRequirement,
-- RecipeSkill, RecipeSources) is asked of the next provider when one has no
-- answer ("none"). Errors of the provider's API are not caught: a caller
-- that wants them caught wraps the call in pcall.
-- License: GPL-3.0-or-later.
local Hub = TiboHub

local Crafting = {}
Hub.Crafting = Crafting

-- (also Crafting.Status(need), Crafting.Ok(need), Crafting.Version(), Crafting.Statuses(need),
-- Crafting.Provider(name): Registry.Surface)
local Live, Each, Ask = Hub.Registry.Surface("crafting", Crafting, {
    fill = { "Recipe", "RecipeRequirement", "RecipeSkill", "RecipeSources" },
    with = { Knows = "Characters" }, -- (a character's key is its addon's)
})

-- Whether a provider loaded now has function `name` (one of this file's).
function Crafting.Supports(name)
    return Live(name) and true or false
end

-- Calls `callback(changes)` on the frame after the provider's answers go
-- stale, once per burst: a route planned again, a recipe learned, its pattern
-- sources finished loading (an answer that was "loading" may be ready now).
-- changes: { professions = true, shopping = true }, what moved. Returns the
-- function that unsubscribes (safe to call twice). The provider calls back
-- through its own error handler. Not tested in game.
function Crafting.Subscribe(callback) return Ask("Subscribe", callback) end

-- This character's professions with their next steps, reason. limits:
-- { steps, recipes }, each 1 to 25 (default 3 and 5). Each entry:
--   { name, skillLineID, icon, rank, maxRank, title,
--     steps = { { kind ("craft", "buy", "gather", "train"), text, detail,
--       itemID, spellID, questID, count, cost (copper), nav } },
--     recipes = { { spellID, itemID, name, count, fromRank, toRank, learned,
--       color ("red", "orange", "yellow", "green", "grey" at fromRank),
--       trainAt (the base skill the route learns it at), cost (its fee or
--       pattern's price, copper); both nil when the route learns nothing } },
--     reagents = { { itemID, need, have, source ("gather", "vendor",
--       "auction", "craft", or nil) } }, sourceEvidence, recipeEvidence }
function Crafting.Professions(limits) return Ask("Professions", limits) end

-- The recipe IDs (of skill line `skillLineID`, or all), reason.
function Crafting.Recipes(skillLineID) return Ask("Recipes", skillLineID) end

-- Recipe `recipeID`: { skillLineID, output = { itemID, quantity } or false, reagents }, reason.
function Crafting.Recipe(recipeID) return Ask("Recipe", recipeID) end

-- Where recipe `recipeID` is learned and at what skill: { skill, source
-- ("trainer", "item"), trainerFee, recipeItem }, reason.
function Crafting.RecipeRequirement(recipeID) return Ask("RecipeRequirement", recipeID) end

-- Recipe `recipeID`'s skill colours, as base skill: { orange, yellow, green,
-- grey, chanceBonus (percentage points), chanceMultiplier (the factor its
-- skill-up chance gets; nil from an older provider) }, reason.
function Crafting.RecipeSkill(recipeID) return Ask("RecipeSkill", recipeID) end

-- Where recipe `recipeID`'s pattern comes from: { itemID, vendors, quests, drops, world }, reason.
-- The first provider's answer; when it has none and says why not ("none":
-- it doesn't know the recipe, or knows no source), the next one's (which
-- may lack itemID). Never past "loading": the first may answer soon, and a
-- caller keeps what it gets. With no answer, the first provider's reason.
-- Third value, with an answer: who gave it, a new { key, name } (to name it
-- beside what it says).
-- Not tested in game.
function Crafting.RecipeSources(recipeID)
    local why
    for p in Each("RecipeSources") do
        local answer, reason = p.RecipeSources(recipeID)
        if answer ~= nil then return answer, reason, { key = p.key, name = p.name } end
        if reason == "loading" then return nil, reason end
        if why == nil then why = reason end
    end
    return nil, why
end

-- The crafts that make recipe `recipeID`'s materials for `crafts` crafts, deepest first, reason.
function Crafting.SubComponents(recipeID, crafts) return Ask("SubComponents", recipeID, crafts) end

-- What `crafts` crafts (a whole number, default 1) of recipe `recipeID` take
-- to buy or gather, after its sub-crafts: { { itemID, count } }, reason
-- ("none": an unknown recipe or a bad count).
function Crafting.RequiredMaterials(recipeID, crafts) return Ask("RequiredMaterials", recipeID, crafts) end

-- The shopping lists of the tracked professions' routes (of skill line
-- `skillLineID`, or every one), empty while loading:
--   { { profession, skillLine, target (base skill), total (copper of the
--     priced missing items), unpriced (missing items with no price),
--     supplySummary, items = { { itemID, need, have, missing, source
--     ("gather", "vendor", "auction", "unknown"), price, priceAge (days),
--     cost, alt = { { name, count } }, inventoryScope } } } }
function Crafting.ShoppingList(skillLineID) return Ask("ShoppingList", skillLineID) end

-- The account's characters the provider has recorded (their keys), reason.
function Crafting.Characters() return Ask("Characters") end

-- Whether character `characterKey` (Characters') knows recipe `recipeID`, reason.
function Crafting.Knows(characterKey, recipeID) return Ask("Knows", characterKey, recipeID) end
