-- TiboHub: Shortest Path Forever as the provider of Travel (Travel.lua), from
-- its public API (ShortestPathForever.API, its docs/api.md): Estimate and
-- NavigateRoute. Its places are 0 to 1, and "player" as a place to leave from
-- came with minor 13 of version 2. Not tested in game.
-- License: GPL-3.0-or-later.
local Hub = TiboHub

local P = { key = "ShortestPathForever", name = "Shortest Path Forever" }

function P.Api()
    local api = type(ShortestPathForever) == "table" and ShortestPathForever.API
    return type(api) == "table" and api or nil
end

function P.Has(api)
    return api.version == 2 and (api.minor or 0) >= 13 and api.Estimate ~= nil and api.NavigateRoute ~= nil
end

function P.Old(api)
    return (api.version or 0) < 2 or api.version == 2 and (api.minor or 0) < 13
end

function P.ApiVersion(api)
    return api.version
end

-- Seconds from any place ("legs"); routes only in the order given (no "tour").
function P.Capable(name)
    if name == "legs" then return true end
    return false, "no " .. tostring(name)
end

function P.Seconds(from, to)
    local api = P.Api()
    if not from then return api.Estimate("player", nil, nil, to.map, to.x / 100, to.y / 100) end
    return api.Estimate(from.map, from.x / 100, from.y / 100, to.map, to.x / 100, to.y / 100)
end

function P.Go(owner, stops)
    local list = {}
    for i, stop in ipairs(stops) do
        list[i] = { map = stop.map, x = stop.x / 100, y = stop.y / 100, title = stop.title, tooltip = stop.note,
            npc = stop.npc }
    end
    return P.Api().NavigateRoute(owner, list) == true
end

Hub.Registry.Add("travel", P)
