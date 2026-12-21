local addonName, ns = ...

-- What TiboCraftProfit gives other addons through TiboHub: it registers itself as the provider of TiboHub.CraftCost
-- (TiboHub/CraftCost.lua), answered with Core.lua's own per-item cost (ns.CraftCost: vendor materials at their price
-- with Bartering, the rest at Auctionator's, the sub-crafts this character knows when cheaper, as the Craft materials
-- setting allows, a sub-craft with a cooldown cast once per craft and the rest bought, divided by the recipe's
-- yield). A recipe is its spell ID, as Data/Recipes.lua and TiboHub.Crafting
-- key it. Not tested in game.
-- License: GPL-3.0-or-later.

local provider = { key = addonName, name = "TiboCraftProfit" }

-- Ready once both saved variables are loaded (Record.lua and Known.lua, at ADDON_LOADED).
function provider.Api()
  return TiboCraftProfitDB and TiboCraftProfitCharDB and TiboCraftProfitCharDB.known and provider or nil
end

-- What one item made by recipe `recipe` costs in materials, in whole copper; nil for a recipe not in the data, one
-- that makes no item (enchants), or one a material of which has no price.
function provider.Recipe(recipe)
  local r = ns.Recipes[recipe]
  if not (r and r.m and r.r) then return nil end
  local cost = ns.CraftCost(recipe, { [r.m[1]] = true })
  return cost and math.floor(cost + 0.5) or nil
end

TiboHub.Registry.Add("craftcost", provider)
