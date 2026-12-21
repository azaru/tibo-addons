local addonName, ns = ...

-- What this addon gives other addons through TiboHub: it registers itself
-- as the provider of TiboHub.GearPlan (TiboHub/GearPlan.lua), answered from
-- the routes kept per character (Others.lua: this character's and the
-- others'), every step of each: a route is kept as it was last worked out
-- on its character, so one that has gained levels since still lists what
-- it has passed.
-- Not tested in game.
-- License: GPL-3.0-or-later.

local provider = { key = addonName, name = "TiboGearRoute" }

-- Ready once the saved variables are loaded (Core.lua: ns.db).
function provider.Api()
    return ns.db and provider or nil
end

-- The steps of every kept route, as { character, step } in character order
-- and the route's own order. All of them: what a character has passed
-- since its route was kept can't be told from what is kept.
local function Steps()
    local out, names = {}, {}
    for name in pairs(type(ns.db.chars) == "table" and ns.db.chars or {}) do names[#names + 1] = name end
    table.sort(names)
    for _, name in ipairs(names) do
        local route = ns.Others.Route(name)
        for _, step in ipairs(route and route.steps or {}) do
            if type(step) == "table" and step.id and step.level then
                out[#out + 1] = { character = name, step = step }
            end
        end
    end
    return out
end

-- Who plans to wear item `itemID`: { { character, level }, ... }, each
-- character once, at its lowest level for it.
function provider.Item(itemID)
    local out, at = {}, {}
    for _, s in ipairs(Steps()) do
        if s.step.id == itemID then
            local entry = at[s.character]
            if not entry then
                entry = { character = s.character, level = s.step.level }
                at[s.character], out[#out + 1] = entry, entry
            elseif s.step.level < entry.level then
                entry.level = s.step.level
            end
        end
    end
    return out
end

-- The planned items that are rewards of quest `questID`:
-- { { character, item, level }, ... }, each character and item once, at
-- its lowest level.
function provider.Quest(questID)
    local out, at = {}, {}
    for _, s in ipairs(Steps()) do
        local source = s.step.source
        if type(source) == "table" and source.type == "quest" and source.quest == questID then
            local key = s.character .. ":" .. s.step.id
            local entry = at[key]
            if not entry then
                entry = { character = s.character, item = s.step.id, level = s.step.level }
                at[key], out[#out + 1] = entry, entry
            elseif s.step.level < entry.level then
                entry.level = s.step.level
            end
        end
    end
    return out
end

TiboHub.Registry.Add("gearplan", provider)
