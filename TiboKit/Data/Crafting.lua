-- TiboKit data: professions and recipes, from a profession-planning addon
-- (Data/Providers/SkillUpForever.lua today). Each function answers what the
-- provider does, every value it returns (often a value and the reason there
-- is none: "loading", "none"); nil while no provider is loaded or when it
-- lacks that function. Errors of the provider's API are not caught: a caller
-- that wants them caught wraps the call in pcall.
-- License: GPL-3.0-or-later.
local Data = TiboKit.Data

local Crafting = {}
Data.Crafting = Crafting

-- (also Crafting.Status(need), Crafting.Ok(need), Crafting.Version(): Registry.Surface)
local Live = Data.Registry.Surface("crafting", Crafting)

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

-- This character's professions with their next steps: { { skillLineID, name,
-- rank, reagents, ... } }, reason. limits: { steps, recipes }.
function Crafting.Professions(limits) return Call("Professions", limits) end

-- The recipe IDs (of skill line `skillLineID`, or all), reason.
function Crafting.Recipes(skillLineID) return Call("Recipes", skillLineID) end

-- Recipe `recipeID`: { skillLineID, output = { itemID, quantity } or false, reagents }, reason.
function Crafting.Recipe(recipeID) return Call("Recipe", recipeID) end

-- Where recipe `recipeID` is learned and at what skill: { skill, source
-- ("trainer", "item"), trainerFee, recipeItem }, reason.
function Crafting.RecipeRequirement(recipeID) return Call("RecipeRequirement", recipeID) end

-- Where recipe `recipeID`'s pattern comes from: { itemID, vendors, quests, drops, world }, reason.
function Crafting.RecipeSources(recipeID) return Call("RecipeSources", recipeID) end

-- The crafts that make recipe `recipeID`'s materials for `crafts` crafts, deepest first, reason.
function Crafting.SubComponents(recipeID, crafts) return Call("SubComponents", recipeID, crafts) end

-- The account's characters the provider has recorded (their keys), reason.
function Crafting.Characters() return Call("Characters") end

-- Whether character `characterKey` (Characters') knows recipe `recipeID`, reason.
function Crafting.Knows(characterKey, recipeID) return Call("Knows", characterKey, recipeID) end
