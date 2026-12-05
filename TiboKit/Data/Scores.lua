-- TiboKit data: item scores for the player's specs, from a gear-scoring addon
-- (Data/Providers/ForeverLevelingBiS.lua today). Every function answers nil
-- while no provider is loaded, and passes the provider's answers on whole
-- (every value it returns). Errors of the provider's API are not caught: a
-- caller that wants them caught wraps the call in pcall.
-- Spec lines: the main spec is line 1 (or nil), the off specs set up in the
-- provider are 2, 3...; their order is SpecLines'.
-- License: GPL-3.0-or-later.
local Data = TiboKit.Data

local Scores = {}
Data.Scores = Scores

-- (also Scores.Status(need), Scores.Ok(need), Scores.Version(): Registry.Surface;
-- need = { minVersion = n }, n the provider API's version)
local Live = Data.Registry.Surface("scores", Scores)

-- The provider API's version number, or nil (none loaded, or it has none).
function Scores.ApiVersion()
    local p = Live()
    if not p then return nil end
    return p.ApiVersion(p.Api())
end

-- The main spec: spec, weapon setup ("twohand", "dualwield", "shield",
-- "held", "onehand"), class file.
function Scores.Spec()
    local p = Live()
    if not p then return nil end
    return p.Spec()
end

-- The spec lines: { { spec, setup, weights (their name), label, ... } }, main
-- spec first; nil before the provider knows the player.
function Scores.SpecLines()
    local p = Live()
    if not p then return nil end
    return p.SpecLines()
end

-- Stat weights of `spec` with `setup` at `level` (nil: the player's), and
-- what they are: weights ({ stat = weight }), info ({ toLevel, hitCaps, ... }).
function Scores.Weights(classFile, spec, level, setup)
    local p = Live()
    if not p then return nil end
    return p.Weights(classFile, spec, level, setup)
end

-- What item `item` (an ID or link) gains over what spec line `line` wears:
-- gain, loading. gain nil: not an upgrade it can use; loading true: the game
-- is still loading the item. opts: the provider's (e.g. { later = true }).
function Scores.Gain(item, line, opts)
    local p = Live()
    if not p then return nil end
    return p.Gain(item, line, opts)
end

-- Item `item`'s score for spec line `line` (`offHand`: as an off-hand
-- weapon): score, loading. A nil score with loading true: ask again once the
-- game has the item; without loading: it can't be scored (not gear the line
-- uses).
function Scores.Score(item, offHand, line)
    local p = Live()
    if not p then return nil end
    return p.Score(item, offHand, line)
end

-- Calls func() whenever scores may have changed (gear, level, spec,
-- weights). Several addons may subscribe. True if subscribed (a provider is
-- loaded and can tell): subscribe at PLAYER_LOGIN or later.
function Scores.OnChanged(func)
    local p = Live()
    return p and p.OnChanged(func) or false
end

-- Whether GainAnyArmor can score both ways (the provider has a "class armor
-- type only" setting it can flip).
function Scores.BothArmorTypes()
    local p = Live()
    return p and p.BothArmorTypes() or false
end

-- The main spec's gain for item `item` with any armor type: gain, whether
-- only lighter armor than the class's makes it one, loading. Scored with the
-- provider's armor-type setting off and on, the player's setting put back
-- right after (errors caught, so that it always is).
function Scores.GainAnyArmor(item)
    local p = Live()
    if not p then return nil, false, false end
    return p.GainAnyArmor(item)
end
