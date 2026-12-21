-- TiboHub: the gear the account's characters plan to wear, from an addon
-- that plans gear and registers itself as this surface's provider
-- (Registry.Add "gearplan"). A character is named as the provider keeps
-- it (its name in the game, without realm). Every function answers nil
-- while no provider is loaded. Errors of the provider are not caught: a
-- caller that wants them caught wraps the call in pcall.
-- License: GPL-3.0-or-later.
local Hub = TiboHub

local GearPlan = {}
Hub.GearPlan = GearPlan

-- (also GearPlan.Status(need), GearPlan.Ok(need), GearPlan.Version(),
-- GearPlan.Statuses(need), GearPlan.Provider(name): Registry.Surface)
local Live = Hub.Registry.Surface("gearplan", GearPlan)

-- Who plans to wear item `itemID`: { { character, level }, ... }, level the
-- one the plan puts it on at (a character once, at its lowest such level);
-- empty when nobody does.
function GearPlan.Item(itemID)
    local p = Live("Item")
    if not p then return nil end
    return p.Item(itemID)
end

-- The planned items that are rewards of quest `questID`:
-- { { character, item (its item ID), level }, ... }, a character and item
-- once, at the lowest level; empty when none is.
function GearPlan.Quest(questID)
    local p = Live("Quest")
    if not p then return nil end
    return p.Quest(questID)
end
