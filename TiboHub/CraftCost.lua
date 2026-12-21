-- TiboHub: what a craft costs in materials, from an addon that prices them
-- and registers itself as this surface's provider (Registry.Add
-- "craftcost"). A recipe is the same recipe key Crafting.lua takes. Every
-- function answers nil while no provider is loaded. Errors of the provider
-- are not caught: a caller that wants them caught wraps the call in pcall.
-- License: GPL-3.0-or-later.
local Hub = TiboHub

local CraftCost = {}
Hub.CraftCost = CraftCost

-- (also CraftCost.Status(need), CraftCost.Ok(need), CraftCost.Version(),
-- CraftCost.Statuses(need), CraftCost.Provider(name): Registry.Surface)
local Live = Hub.Registry.Surface("craftcost", CraftCost)

-- What one item made by recipe `recipe` costs in materials, in copper (a
-- whole number), as the provider prices them; nil when it can't tell it
-- whole, or no provider is loaded.
function CraftCost.Recipe(recipe)
    local p = Live("Recipe")
    if not p then return nil end
    return p.Recipe(recipe)
end
