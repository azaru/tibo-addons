-- TiboKit: a palette colour as a text colour code, for a string that mixes
-- colours ("|cffrrggbb" ... "|r").
-- License: GPL-3.0-or-later.
local Kit = TiboKit

-- One of the C_ colours (any { r, g, b } with values from 0 to 1) ->
-- "|cffrrggbb", each channel rounded to the nearest of 0..255.
function Kit.Hex(color)
    return ("|cff%02x%02x%02x"):format(math.floor(color[1] * 255 + 0.5), math.floor(color[2] * 255 + 0.5),
        math.floor(color[3] * 255 + 0.5))
end
