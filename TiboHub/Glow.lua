-- TiboHub: highlight marks drawn around a frame, from a glow library some
-- addon has loaded (Providers/LibCustomGlow.lua today). Styles:
--   "pixel"  dashes running round the frame's edge
--   "glow"   the game's spell-alert glow
--   "proc"   the game's proc burst
-- Errors of the provider's API are not caught: a caller that wants them
-- caught wraps the call in pcall.
-- License: GPL-3.0-or-later.
local Hub = TiboHub

local Glow = {}
Hub.Glow = Glow

-- (also Glow.Status(need), Glow.Ok(need), Glow.Version(), Glow.Statuses(need),
-- Glow.Provider(name): Registry.Surface)
local Live = Hub.Registry.Surface("glow", Glow, { whole = true })

-- Draws mark `style` around `frame`, in colour rgba ({ r, g, b, a }), under
-- key `owner` (the caller's addon name, so two addons' marks on one frame
-- stay apart). True when drawn; false while no provider is loaded or for a
-- style it does not draw.
function Glow.Start(owner, frame, style, rgba)
    local p = Live()
    if not (p and p.START[style]) then return false end
    p.START[style](p.Api(), owner, frame, rgba)
    return true
end

-- Takes mark `style` that `owner` drew away from `frame`.
function Glow.Stop(owner, frame, style)
    local p = Live()
    if p and p.STOP[style] then
        p.STOP[style](p.Api(), owner, frame)
    end
end
