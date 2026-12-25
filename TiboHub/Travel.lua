-- TiboHub: how long it takes to get somewhere, and guidance there, from a
-- travel addon (Providers/ShortestPathForever.lua, then
-- Providers/Mapzeroth.lua while that one is not loaded). A place:
--   { map (the game's map ID), x, y (on that map, 0 to 100) }
-- A stop is a place with { title, note (text for its tooltip), npc (the NPC
-- to find there) }, all optional. Every function answers nil while no
-- provider is loaded. Not every travel addon measures between any two
-- places or orders stops itself: ask Has(capability), which asks the
-- provider's Capable(capability) (true, or false and "no <what>"):
--   "legs"  Seconds from any place, not only from the player's
--   "tour"  Tour: guidance through stops in the order it finds quickest
-- Errors of the provider's API are not caught, unless its file says so: a
-- caller that wants them caught wraps the call in pcall.
-- Not tested in game.
-- License: GPL-3.0-or-later.
local Hub = TiboHub

local Travel = {}
Hub.Travel = Travel

-- (also Travel.Status(need), Travel.Ok(need), Travel.Version(), Travel.Statuses(need),
-- Travel.Provider(name): Registry.Surface)
local Live = Hub.Registry.Surface("travel", Travel, {
    whole = true,
    can = { legs = {}, tour = { "Tour" } },
})

-- The seconds from place `from` (nil: where the player is) to place `to`, by
-- whatever the character can take, an estimate. Else nil and why:
-- "unreachable" (no way known), "invalid" (not a place), or it can't say now, "combat", "loading" or
-- "unavailable" (the player is on a flight or in an instance; also, from a
-- provider without "legs", any `from` but nil).
function Travel.Seconds(from, to)
    local p = Live("Seconds")
    if not p then return nil, "unavailable" end
    return p.Seconds(from, to)
end

-- Guides the player through `stops` in their order, in place of any guidance
-- under way. `owner`: the calling addon's name. Whether it started: not in
-- combat.
function Travel.Go(owner, stops)
    local p = Live("Go")
    if not p then return nil end
    return p.Go(owner, stops)
end

-- Whether the provider that answers Seconds can do `name` ("legs", "tour"):
-- true, or false and why.
function Travel.Has(name)
    local p = Live("Seconds")
    if not p then return false, "no addon for it" end
    if not p.Capable then return false, "no " .. name end
    return p.Capable(name)
end

-- Guides the player through `stops` in the order the travel addon finds
-- quickest, in place of any guidance under way: Go's, from the provider
-- that answers Seconds when it has "tour". Whether it started: not in combat;
-- nil when that provider has no Tour.
function Travel.Tour(owner, stops)
    local p = Live("Seconds")
    if not (p and p.Tour) then return nil end
    return p.Tour(owner, stops)
end
