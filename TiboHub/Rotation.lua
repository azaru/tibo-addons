-- TiboHub: what a rotation helper recommends casting, and the talent tree it
-- settled on, and the buttons other addons give it to show their keys
-- (Providers/Hekili.lua today).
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

-- (also Rotation.Status(need), Rotation.Ok(need), Rotation.Version(),
-- Rotation.Statuses(need), Rotation.Provider(name): Registry.Surface. Ok() is
-- whether a helper can be listened to now.)
local Live = Hub.Registry.Surface("rotation", Rotation, { whole = true })

-- The provider it reads, else its first one even while that addon is not
-- loaded (each of its functions guards itself), or nil.
local function Any()
    return (Hub.Registry.Pick("rotation"))
end

-- Calls fn(displayId, spellID or nil) on every update of a display (nil: it
-- recommends nothing). True when the helper took it; false while none is
-- loaded. Subscribe again after a helper loads late. A helper that can keeps
-- the three displays computed while the subscription lasts, even while the
-- player hides its own (so no update is missed, at the cost of its work);
-- one that cannot reports them only while they are shown.
function Rotation.Subscribe(fn)
    local p = Live("Subscribe")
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
-- nothing for it, nil when it offers no way to set one. A helper may keep it
-- as the player's own pick, which its own choice from the talents then no
-- longer replaces on that tree (the provider's header says whether it does).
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

-- Button sources ------------------------------------------------------------

-- Gives the helper a source of buttons, under `name` (the caller's addon
-- name), so it can show their keys beside its recommendations and highlight
-- the buttons. The helper calls `scan(add)` whenever it reads buttons again,
-- maybe in combat, and the source calls add(kind, id, binding, button) once
-- for each thing a key or a button casts:
--   kind      "spell" or "item"
--   id        the spell's or the item's ID
--   binding   the key as GetBindingKey names it ("SHIFT-1"), or nil
--   button    a frame to highlight, or nil
-- A key given here is read before the helper's own action bars. Registering
-- `name` again replaces its scan. True when the helper took it; false when it
-- refused it or none is loaded; nil when the loaded helper takes no buttons.
function Rotation.RegisterButtons(name, scan)
    local p = Live("RegisterButtons")
    if p then return p.RegisterButtons(name, scan) end
    if Live() then return nil end
    return false
end

-- Takes source `name` away from the helper.
function Rotation.UnregisterButtons(name)
    local p = Any()
    if p and p.UnregisterButtons then p.UnregisterButtons(name) end
end

-- Tells the helper a source's buttons or keys changed: it scans them again
-- soon (many calls in a burst cost one scan).
function Rotation.ButtonsChanged()
    local p = Live("ButtonsChanged")
    if p then p.ButtonsChanged() end
end
