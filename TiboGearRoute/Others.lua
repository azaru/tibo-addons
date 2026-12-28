local _, ns = ...

-- The account's other characters: what each needs, as of the last route
-- worked out on it, so that it can be looked at from any of them, and what
-- this one is to craft for them. Kept in ns.db.chars[name].route:
--   at          when it was worked out (Unix time)
--   level, maxLevel, twink, weightsTo, specs, average, steps   Core.result's; of a
--               craft by the character itself, source.by is its name
--   marks       item ID -> "made" (crafted by another character, to be sent)
--               or "done" (here already, or crossed out), for its crafts
-- Like the rest of the addon's data by character, names aren't told apart
-- by realm (Sources.IsMe). Not tested in game.
-- License: GPL-3.0-or-later.

local Others = {}
ns.Others = Others

local Sources, L = ns.Sources, ns.L

local function Copy(value)
    if type(value) ~= "table" then return value end
    local out = {}
    for k, v in pairs(value) do out[k] = Copy(v) end
    return out
end

-- The route kept for character `name`, or nil.
function Others.Route(name)
    local entry = type(ns.db.chars) == "table" and ns.db.chars[name]
    local route = type(entry) == "table" and entry.route
    return type(route) == "table" and type(route.steps) == "table" and route or nil
end

-- The account's other characters that have opened the addon, by name, with a
-- route kept or not.
function Others.Names()
    local names, me = {}, UnitName("player")
    for name in pairs(type(ns.db.chars) == "table" and ns.db.chars or {}) do
        if name ~= me then names[#names + 1] = name end
    end
    table.sort(names)
    return names
end

-- The crafts of `route` at its character's level (a twink's final set: all), once each.
local function Crafts(route)
    local crafts, seen = {}, {}
    for _, step in ipairs(route.steps) do
        if step.source.type == "craft" and step.level <= (route.twink or route.level) and not seen[step.id] then
            seen[step.id] = true
            crafts[#crafts + 1] = step
        end
    end
    return crafts
end

-- Keeps this character's route, `result` (Core.result), with the
-- marks of what it still plans to have crafted.
function Others.Save(result)
    local me = UnitName("player")
    local old = Others.Route(me)
    local route = { at = time(), level = result.level, maxLevel = result.maxLevel, twink = result.twink,
        weightsTo = result.weightsTo, specs = Copy(result.specs), average = result.average, steps = Copy(result.steps), marks = {} }
    for _, step in ipairs(route.steps) do
        local s = step.source
        if s.type == "craft" and not s.by and s.profession then s.by = me end
    end
    for _, step in ipairs(Crafts(route)) do
        route.marks[step.id] = old and old.marks and old.marks[step.id]
    end
    ns.db.chars[me].route = route
end
Others.Save = ns.Measure.Timed("Others.Save", Others.Save) -- (for the dump: Measure.lua)

-- How many of item `id` this character holds, its bank's too; 0 where the
-- client can't tell.
function Others.Held(id)
    local Count = (C_Item and C_Item.GetItemCount) or GetItemCount
    return Count and Count(id, true) or 0
end

-- What this character is to craft, or has crafted and is to send:
-- { { id, recipe, to (who wears it), learn (its recipe wasn't known when
-- the route was worked out), made }, ... }.
function Others.Orders()
    local orders = {}
    for _, name in ipairs(Others.Names()) do
        local route = Others.Route(name)
        for _, step in ipairs(route and Crafts(route) or {}) do
            local s, mark = step.source, route.marks and route.marks[step.id]
            if s.by and Sources.IsMe(s.by) and mark ~= "done" then
                orders[#orders + 1] = { id = step.id, recipe = s.recipe, to = name, learn = s.learn, made = mark == "made" }
            end
        end
    end
    return orders
end

-- Marks item `id` of character `name`'s route: "made" or "done".
function Others.Mark(name, id, mark)
    local route = Others.Route(name)
    if not route then return end
    route.marks = route.marks or {}
    route.marks[id] = mark
end

-- What is left to do for `order`, in the player's language: to send it, to
-- learn its recipe, or how many of its materials are here.
function Others.State(order)
    if order.made then return L["made: send it"] end
    if order.learn and not Sources.Knows(order.recipe) then return L["learn the recipe first"] end
    local materials = Sources.Materials(order.recipe)
    if not materials then return L["materials not known"] end
    local here = 0
    for _, m in ipairs(materials) do
        if Others.Held(m.itemID) >= m.count then here = here + 1 end
    end
    return here == #materials and L["materials ready"] or L["%d of %d materials"]:format(here, #materials)
end

-- The crafts of this character's route that it has by now are done.
local function Sweep()
    local me = UnitName("player")
    local route = Others.Route(me)
    for _, step in ipairs(route and Crafts(route) or {}) do
        if Others.Held(step.id) > 0 then Others.Mark(me, step.id, "done") end
    end
end

-- The player cast `spell`: when it is an order's recipe, that order is made.
local function Crafted(spell)
    for _, order in ipairs(Others.Orders()) do
        if order.recipe == spell and not order.made then
            Others.Mark(order.to, order.id, "made")
            ns.UI.Update()
            return
        end
    end
end

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")
events:RegisterEvent("BAG_UPDATE_DELAYED")
-- (the player's casts only, not every unit's around; Not tested in game)
if events.RegisterUnitEvent then
    events:RegisterUnitEvent("UNIT_SPELLCAST_SUCCEEDED", "player")
else
    events:RegisterEvent("UNIT_SPELLCAST_SUCCEEDED")
end
ns.W.On(events, "OnEvent", function(_, event, unit, _, spell)
    if not ns.db then return end
    if event == "PLAYER_LOGIN" then
        Sweep()
    elseif event == "BAG_UPDATE_DELAYED" then
        Sweep()
        -- (an open window says which materials are here)
        -- (and the auction house's tab how many are left to buy)
        if ns.AuctionTab.IsShown() or ns.UI.IsShown() and Others.Orders()[1] then ns.UI.Update() end
    elseif unit == "player" then
        Crafted(spell)
    end
end)
