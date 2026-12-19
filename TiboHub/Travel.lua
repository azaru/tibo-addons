-- TiboHub: how long it takes to get somewhere, and guidance there, from a
-- travel addon (Providers/ShortestPathForever.lua today). A place:
--   { map (the game's map ID), x, y (on that map, 0 to 100) }
-- A stop is a place with { title, note (text for its tooltip), npc (the NPC
-- to find there) }, all optional. Every function answers nil while no
-- provider is loaded. Errors of the provider's API are not caught: a caller
-- that wants them caught wraps the call in pcall.
-- Not tested in game.
-- License: GPL-3.0-or-later.
local Hub = TiboHub

local Travel = {}
Hub.Travel = Travel

-- (also Travel.Status(need), Travel.Ok(need), Travel.Version(): Registry.Surface)
local Live = Hub.Registry.Surface("travel", Travel)

-- The seconds from place `from` (nil: where the player is) to place `to`, by
-- whatever the character can take, an estimate. Else nil and why:
-- "unreachable" (no way known), "invalid" (not a place), or it can't say now, "combat", "loading" or
-- "unavailable" (the player is on a flight or in an instance).
function Travel.Seconds(from, to)
    local p = Live()
    if not p then return nil, "unavailable" end
    return p.Seconds(from, to)
end

-- Guides the player through `stops` in their order, in place of any guidance
-- under way. `owner`: the calling addon's name. Whether it started: not in
-- combat.
function Travel.Go(owner, stops)
    local p = Live()
    if not p then return nil end
    return p.Go(owner, stops)
end
