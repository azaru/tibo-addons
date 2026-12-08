-- TiboHub: what a rotation helper recommends casting, and the talent tree it
-- settled on (Providers/Hekili.lua today).
-- Displays: a helper groups its recommendations in displays; the surface
-- reports three, by these ids, and a provider maps its own displays onto
-- them (and drops the others):
--   "Primary"     the rotation
--   "Defensives"  defensive spells
--   "Interrupts"  interrupts
-- Tree keys: a talent tree's English name in lowercase, "_" for spaces
-- ("combat", "beast_mastery"); the druid's Feral covers cat and bear.
-- One subscriber at a time: a second Subscribe takes the place of the first.
-- Errors of the provider's API are not caught here; the provider guards its
-- own calls.
-- License: GPL-3.0-or-later.
local Hub = TiboHub

local Rotation = {}
Hub.Rotation = Rotation

-- The display ids, in this order.
Rotation.DISPLAYS = { "Primary", "Defensives", "Interrupts" }

-- (also Rotation.Status(need), Rotation.Ok(need), Rotation.Version():
-- Registry.Surface. Ok() is whether a helper can be listened to now.)
local Live = Hub.Registry.Surface("rotation", Rotation)

-- The provider it reads, else its first one even while that addon is not
-- loaded (each of its functions guards itself), or nil.
local function Any()
    return (Hub.Registry.Pick("rotation"))
end

-- Calls fn(displayId, spellID or nil) on every update of a display (nil: it
-- recommends nothing). True when the helper took it; false while none is
-- loaded. Subscribe again after a helper loads late.
function Rotation.Subscribe(fn)
    local p = Live()
    if not p then return false end
    return p.Subscribe(fn)
end

-- Stops calling `fn` (only if it is the subscriber).
function Rotation.Unsubscribe(fn)
    local p = Any()
    if p then p.Unsubscribe(fn) end
end

-- The tree the helper settled on, as a tree key, or nil.
function Rotation.Spec()
    local p = Any()
    if not p then return nil end
    return p.Spec()
end

-- Asks the helper to use tree `key`: true when it took it, false when it has
-- nothing for it, nil when it offers no way to set one.
function Rotation.SetSpec(key)
    local p = Any()
    if not p then return nil end
    return p.SetSpec(key)
end

-- The helper's own details, one line for diagnostics; nil with no provider.
function Rotation.Describe()
    local p = Any()
    return p and p.Describe() or nil
end

-- The helper's own answer for the tree, unchanged, for diagnostics; nil with
-- no provider.
function Rotation.DescribeSpec()
    local p = Any()
    return p and p.DescribeSpec() or nil
end
