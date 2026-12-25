-- For tools/test.lua and tools/render.lua: gives a small fake TiboHub (a table
-- of surfaces) the real one's Has and Source, answered from those surfaces: a
-- function it lacks is "unknown", one whose surface's Available (Prices: Ok)
-- says no is "absent", and the source's name is its Status's.
-- License: GPL-3.0-or-later.
return function(hub)
    local surfaces = { items = "Items", quests = "Quests", dungeons = "Dungeons", prices = "Prices" }
    local function Of(feature)
        local key, name = feature:match("^(%l+)%.(%a+)$")
        local surface = hub[surfaces[key]]
        return surface and surface[name] and surface or nil
    end
    function hub.Has(feature)
        local surface = Of(feature)
        if not surface then return false, "unknown" end
        if not (surface.Available or surface.Ok)() then return false, "absent" end
        return true
    end
    function hub.Source(feature)
        local surface = Of(feature)
        return surface and surface.Status and surface.Status() or nil
    end
    return hub
end
