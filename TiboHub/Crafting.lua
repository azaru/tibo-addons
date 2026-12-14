-- TiboHub: professions and recipes, from a profession-planning addon
-- (Providers/SkillUpForever.lua today). Each function answers what the
-- provider does, every value it returns (often a value and the reason there
-- is none: "loading", "none"); nil while no provider is loaded or when it
-- lacks that function. Errors of the provider's API are not caught: a caller
-- that wants them caught wraps the call in pcall.
-- License: GPL-3.0-or-later.
local Hub = TiboHub

local Crafting = {}
Hub.Crafting = Crafting

-- (also Crafting.Status(need), Crafting.Ok(need), Crafting.Version(): Registry.Surface)
local Live = Hub.Registry.Surface("crafting", Crafting)

-- Whether the provider loaded now has function `name` (one of this file's).
function Crafting.Supports(name)
    local p = Live()
    return p and p.Supports(name) or false
end

local function Call(name, ...)
    local p = Live()
    if not (p and p.Supports(name)) then return nil end
    return p[name](...)
end

-- Calls `callback(changes)` on the frame after the provider's answers go
-- stale, once per burst: a route planned again, a recipe learned, its pattern
-- sources finished loading (an answer that was "loading" may be ready now).
-- changes: { professions = true, shopping = true }, what moved. Returns the
-- function that unsubscribes (safe to call twice). The provider calls back
-- through its own error handler. Not tested in game.
function Crafting.Subscribe(callback) return Call("Subscribe", callback) end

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
function Crafting.Professions(limits) return Call("Professions", limits) end

-- The recipe IDs (of skill line `skillLineID`, or all), reason.
function Crafting.Recipes(skillLineID) return Call("Recipes", skillLineID) end

-- Recipe `recipeID`: { skillLineID, output = { itemID, quantity } or false, reagents }, reason.
function Crafting.Recipe(recipeID) return Call("Recipe", recipeID) end

-- Where recipe `recipeID` is learned and at what skill: { skill, source
-- ("trainer", "item"), trainerFee, recipeItem }, reason.
function Crafting.RecipeRequirement(recipeID) return Call("RecipeRequirement", recipeID) end

-- Recipe `recipeID`'s skill colours, as base skill: { orange, yellow, green,
-- grey, chanceBonus (percentage points), chanceMultiplier (the factor its
-- skill-up chance gets; nil from an older provider) }, reason.
function Crafting.RecipeSkill(recipeID) return Call("RecipeSkill", recipeID) end

-- Where recipe `recipeID`'s pattern comes from: { itemID, vendors, quests, drops, world }, reason.
function Crafting.RecipeSources(recipeID) return Call("RecipeSources", recipeID) end

-- The crafts that make recipe `recipeID`'s materials for `crafts` crafts, deepest first, reason.
function Crafting.SubComponents(recipeID, crafts) return Call("SubComponents", recipeID, crafts) end

-- What `crafts` crafts (a whole number, default 1) of recipe `recipeID` take
-- to buy or gather, after its sub-crafts: { { itemID, count } }, reason
-- ("none": an unknown recipe or a bad count).
function Crafting.RequiredMaterials(recipeID, crafts) return Call("RequiredMaterials", recipeID, crafts) end

-- The shopping lists of the tracked professions' routes (of skill line
-- `skillLineID`, or every one), empty while loading:
--   { { profession, skillLine, target (base skill), total (copper of the
--     priced missing items), unpriced (missing items with no price),
--     supplySummary, items = { { itemID, need, have, missing, source
--     ("gather", "vendor", "auction", "unknown"), price, priceAge (days),
--     cost, alt = { { name, count } }, inventoryScope } } } }
function Crafting.ShoppingList(skillLineID) return Call("ShoppingList", skillLineID) end

-- The account's characters the provider has recorded (their keys), reason.
function Crafting.Characters() return Call("Characters") end

-- Whether character `characterKey` (Characters') knows recipe `recipeID`, reason.
function Crafting.Knows(characterKey, recipeID) return Call("Knows", characterKey, recipeID) end
