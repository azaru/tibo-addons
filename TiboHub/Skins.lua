-- TiboHub: skins for an addon's buttons and icons from a skinning addon
-- (Providers/Masque.lua today), which the player sets up in that addon's
-- options, by group. Errors of the provider's API are not caught: a caller
-- that wants them caught wraps the call in pcall.
-- License: GPL-3.0-or-later.
local Hub = TiboHub

local Skins = {}
Hub.Skins = Skins

-- (also Skins.Status(need), Skins.Ok(need), Skins.Version(), Skins.Statuses(need),
-- Skins.Provider(name): Registry.Surface)
local Live = Hub.Registry.Surface("skins", Skins)

-- Skins `button` (a Button or a plain Frame) as a plain icon, in group
-- `group` of `owner` (the caller's addon name, as the skinning addon lists
-- it). regions: the button's parts to skin, { Icon = texture, Cooldown =
-- cooldown frame }; only these are touched. True when handed to the skinning
-- addon; false while none is loaded or it has no such group.
function Skins.AddButton(owner, group, button, regions)
    local p = Live("AddButton")
    if not p then return false end
    return p.AddButton(owner, group, button, regions)
end
