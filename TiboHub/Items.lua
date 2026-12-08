-- TiboHub: the game's items, their IDs, names and required levels,
-- from an item database addon (Providers/QuestieDB.lua today). Every
-- function but Name answers nil while no provider is loaded; Name asks the
-- registered provider even then (it may have the names alone). Errors of
-- the provider's API are not caught: a caller that wants them caught wraps
-- the call in pcall.
-- Items.provider is the provider registered for it (set by that provider's
-- file), for TiboHub.Registry's Status, Ok and AddonVersion.
-- License: GPL-3.0-or-later.
local Hub = TiboHub

local Items = {}
Hub.Items = Items

-- (also Items.Status(need), Items.Ok(need), Items.Version(): Registry.Surface)
local Live = Hub.Registry.Surface("items", Items)

-- Whether a provider is loaded.
function Items.Available() return Items.Ok() end

-- Every item ID the data knows (a new list each call).
function Items.Ids()
    local p = Live()
    if not p then return nil end
    return p.Ids()
end

-- Item `id`'s name, if the data has it.
function Items.Name(id)
    local p = Hub.Registry.Pick("items")
    if not p then return nil end
    return p.Name(id)
end

-- The level item `id` asks for, if the data has it.
function Items.RequiredLevel(id)
    local p = Live()
    if not p then return nil end
    return p.RequiredLevel(id)
end
