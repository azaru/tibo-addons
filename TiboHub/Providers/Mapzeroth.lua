-- TiboHub: Mapzeroth as a provider of Travel (Travel.lua), below Shortest Path
-- Forever, so read only while that addon is not loaded. From its public API
-- (MapzerothAPI, the header of its API.lua): TimeTo and RouteTo, version 3 on
-- (RouteTo's inOrder). Its places are 0 to 1. TimeTo measures only from where
-- the player stands: Capable("legs") is false, and Seconds with a `from`
-- answers "unavailable". RouteTo can pick the order itself: Tour. Its travel
-- graph is built at PLAYER_LOGIN, so nothing is asked before IsLoggedIn().
-- Neither call is guarded past its points: both run under pcall here, an
-- error answering as "can't say now". No licence ships with it: only its API
-- is called. Not tested in game.
-- License: GPL-3.0-or-later.
local Hub = TiboHub

local P = { key = "Mapzeroth", name = "Mapzeroth", priority = -1 }

function P.Api()
    local api = MapzerothAPI
    return type(api) == "table" and api or nil
end

function P.Has(api)
    return type(api.version) == "number" and api.version >= 3 and type(api.TimeTo) == "function"
        and type(api.RouteTo) == "function"
end

function P.Old(api)
    return type(api.version) ~= "number" or api.version < 3
end

function P.ApiVersion(api)
    return api.version
end

-- "legs": the seconds between any two places, not only from the player's.
-- "tour": guidance through stops in the order the addon finds quickest.
function P.Capable(name)
    if name == "tour" then return true end
    return false, "no " .. tostring(name)
end

function P.Loading() return type(IsLoggedIn) == "function" and not IsLoggedIn() end

-- Its API, when it serves and its data can be there: else nil.
local function Ready()
    local api = P.Api()
    if not (api and P.Has(api)) then return nil end
    if type(IsLoggedIn) == "function" and not IsLoggedIn() then return nil, "loading" end
    return api
end

function P.Seconds(from, to)
    local api, why = Ready()
    if not api then return nil, why or "unavailable" end
    if from then return nil, "unavailable" end
    if type(to) ~= "table" or not (tonumber(to.map) and tonumber(to.x) and tonumber(to.y)) then
        return nil, "invalid"
    end
    local ok, seconds, said = pcall(api.TimeTo, { mapID = to.map, x = to.x / 100, y = to.y / 100 })
    if not ok then return nil, "unavailable" end
    if type(seconds) == "number" then return seconds end
    if said == nil then return nil, "unreachable" end
    if said == "no position" then return nil, "unavailable" end
    return nil, "invalid" -- "bad point N", "no points", "too many points"
end

local function Route(owner, stops, inOrder)
    local api = Ready()
    if not api or type(InCombatLockdown) == "function" and InCombatLockdown() then return false end
    local points = {}
    for i, stop in ipairs(stops) do
        points[i] = { mapID = stop.map, x = stop.x / 100, y = stop.y / 100, name = stop.title }
    end
    local ok, started = pcall(api.RouteTo, points, owner, { start = true, inOrder = inOrder })
    return ok and started == true
end

function P.Go(owner, stops)
    return Route(owner, stops, true)
end

function P.Tour(owner, stops)
    return Route(owner, stops, false)
end

Hub.Registry.Add("travel", P)
