-- TiboHub: LibCustomGlow-1.0 as the provider of Glow (Glow.lua). A library,
-- not an addon: it is there when some addon that carries it has loaded it
-- (LibStub("LibCustomGlow-1.0", true)), so Glow.Version() is usually nil.
-- Calls as read in that library (the copy in Hekili Forever v1.0.3: toc
-- v1.0.3, minor 25; its LICENSE file is MIT, though its toc's X-License says
-- BSD; this file only calls it): PixelGlow_Start(frame, color, N,
-- frequency, length, thickness, xOffset, yOffset, border, key),
-- ButtonGlow_Start(frame, color, frequency), ProcGlow_Start(frame, { color,
-- key, startAnim }), and their _Stop. ButtonGlow takes no key: one per frame.
-- License: GPL-3.0-or-later.
local Hub = TiboHub

local G = { key = "LibCustomGlow-1.0", name = "LibCustomGlow" }

function G.Api()
    return LibStub and LibStub("LibCustomGlow-1.0", true) or nil
end

-- (its styles are tables: the surface's functions over them)
function G.Supports(name) return name == "Start" or name == "Stop" end

-- style -> function(lib, owner, frame, color)
G.START = {
    pixel = function(lib, owner, frame, color) lib.PixelGlow_Start(frame, color, 8, 0.25, nil, 2, 0, 0, false, owner) end,
    glow = function(lib, owner, frame, color) lib.ButtonGlow_Start(frame, color, 0.125) end,
    proc = function(lib, owner, frame, color)
        lib.ProcGlow_Start(frame, { color = color, key = owner, startAnim = false })
    end,
}
-- style -> function(lib, owner, frame)
G.STOP = {
    pixel = function(lib, owner, frame) lib.PixelGlow_Stop(frame, owner) end,
    glow = function(lib, owner, frame) lib.ButtonGlow_Stop(frame) end,
    proc = function(lib, owner, frame) lib.ProcGlow_Stop(frame, owner) end,
}

Hub.Registry.Add("glow", G)
