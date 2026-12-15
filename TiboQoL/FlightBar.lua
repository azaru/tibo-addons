-- The flight bar module: a bar with the destination and the time left on a
-- flight-master flight, filled as the flight goes. A click on a flight
-- master's destination (the TakeTaxiNode hook) arms a flight with its route;
-- it starts when the player is on the taxi within TAKEOFF seconds, and ends
-- when they are off it. The time is the route's legs (FlightData.lua) at
-- SPEED, shorter with the Legacy perk Frequent Flier.
--
-- Settings, in TiboQoLDB.modules.flightBar (Core.lua):
--   enabled = whether the module is on (default true)
--   place = { point, relativePoint, x, y }: where the player dragged the bar,
--     anchored to UIParent (nil: DEFAULT_PLACE)
-- Per character, in TiboQoLCharDB:
--   flight = { destination, total, start, flown }: the flight in progress,
--     kept for a reload or login mid-flight; destination is the game's name
--     of the last node, total the seconds the flight takes (nil: not known),
--     start its takeoff as time(), flown the seconds flown when last looked
--     at (nil: read from start). Cleared on landing.
-- License: GPL-3.0-or-later.
local _, ns = ...
local Kit, L = TiboKit, ns.L
local Data = ns.FlightData

-- Yards a second of a flight. Fitted to 51 of 55 routes timed on this
-- client, their legs inferred (the direct path when there is one, else the
-- shortest chain): off by 0.8 s (median), 8.3 s at most; no time added per
-- stop fitted better. Of the 4 left out, two were timed at their first leg
-- only (see LANDING); two are unexplained and the bar is far off on them:
-- Undercity to Kargath (about 492 s here, 336 s timed) and Tarren Mill to
-- The Sepulcher (about 99 s here, 75 s timed).
local SPEED = 29.7
-- Frequent Flier (WoW Forever's Legacy, Adventure tree): the flight mount
-- 20% faster. Node 110300 and the 20% come from outside sources: not tested
-- in game.
local FREQUENT_FLIER, FREQUENT_FLIER_NODE, ADVENTURE_TREE = 1.2, 110300, 1188
local TAKEOFF = 10 -- seconds from the click for the taxi to leave
local STEP = 0.2 -- seconds between two looks at the taxi and the bar
-- Seconds off the taxi before a flight counts as landed. UnitOnTaxi may be
-- false for a moment at a stop on the way: ForeverDungeonJournal's flight
-- times on this client, polled every 0.5 s, timed two flights with stops
-- (Ratchet to Gadgetzan, Camp Mojache to Camp Taurajo) at exactly their
-- first leg. Not tested in game.
local LANDING = 3
local WIDTH, HEIGHT, INSET = 260, 44, 10
local TRACK_Y, TRACK_H = 26, 8
local DEFAULT_PLACE = { "TOP", "TOP", 0, -140 }
local SAMPLE_LEFT, SAMPLE_TOTAL = 150, 250 -- the sample bar's seconds left, of its total

local module = { key = "flightBar", defaults = { enabled = true } }
module.title = L["Flight bar"]
module.summary = L["Time left on a flight"]
module.description = L["While you fly from a flight master, a bar shows where to and the time left."]

local settings, active, hooked, placing
-- The flight clicked, not flown yet: { destination, total, at = GetTime() of
-- the click }, and `start` and `flown` when it is a flight saved before a
-- reload.
local armed
local flight -- the flight in progress, as saved (see above)
local since -- GetTime() at the flight's takeoff
local offSince -- GetTime() when UnitOnTaxi was first seen false in a flight
local slotsOpened -- slot -> node id, read as the flight master's map opened
local bar, watcher

-- The game ----------------------------------------------------------------------

-- Whether the player is on a taxi. UnitOnTaxi is called unguarded on this
-- client by OpenMap (Map/Flights.lua:126). Not tested in game.
local function OnTaxi()
    if not UnitOnTaxi then
        return false
    end
    local ok, onTaxi = pcall(UnitOnTaxi, "player")
    return ok and onTaxi and true or false
end

-- slot -> node id of the flight master's map now open, from
-- C_TaxiMap.GetAllTaxiNodes (entries with nodeID and slotIndex), as
-- RXPGuides reads it on this client at TAXIMAP_OPENED (Timers.lua:143-174);
-- nil without it. Not tested in game, nor whether it still answers in the
-- TakeTaxiNode hook (the map read at TAXIMAP_OPENED is kept for that).
local function ReadSlots()
    if not (C_TaxiMap and C_TaxiMap.GetAllTaxiNodes and C_Map and C_Map.GetBestMapForUnit) then
        return nil
    end
    local okMap, map = pcall(C_Map.GetBestMapForUnit, "player")
    if not (okMap and map) then
        return nil
    end
    local ok, nodes = pcall(C_TaxiMap.GetAllTaxiNodes, map)
    if not (ok and type(nodes) == "table") then
        return nil
    end
    local slots, any = {}, false
    for _, node in pairs(nodes) do
        if type(node) == "table" and node.slotIndex and node.nodeID then
            slots[node.slotIndex], any = node.nodeID, true
        end
    end
    return any and slots or nil
end

-- The game's name of flight master `slot`, or nil: as ForeverDungeonJournal
-- reads it on this client (Systems/MapMarkers.lua:3626-3631), refusing a
-- secret value and anything but a non-empty string.
local function SlotName(slot)
    if not (TaxiNodeName and slot) then
        return nil
    end
    local ok, name = pcall(TaxiNodeName, slot)
    if not ok or (type(issecretvalue) == "function" and issecretvalue(name)) then
        return nil
    end
    return type(name) == "string" and name ~= "" and name or nil
end

-- The node id of flight master `slot` by its name in FlightData's English
-- names, among the nodes of the player's faction (and class, for a class's
-- own); nil unless exactly one fits. Only an English client's names match.
-- Not tested in game.
local function NodeByName(slot)
    local name = SlotName(slot)
    if not name then
        return nil
    end
    local faction = UnitFactionGroup and UnitFactionGroup("player")
    local bit = faction == "Alliance" and 1 or faction == "Horde" and 2 or nil
    local class = UnitClass and select(2, UnitClass("player"))
    local found
    for id, node in pairs(Data.nodes) do
        if node[1] == name and (node[2] == 3 or node[2] == bit) and (not node[3] or node[3] == class) then
            if found then
                return nil
            end
            found = id
        end
    end
    return found
end

-- What a click on flight master `slot` will fly: { destination, total },
-- total the seconds of its legs before Frequent Flier, nil when a leg is not
-- in FlightData. GetNumRoutes and TaxiGetNodeSlot (source and destination
-- slot of each hop) are read in this hook on this client by
-- ForeverDungeonJournal (Systems/MapMarkers.lua:3751-3757), TaxiNodeName by
-- OpenMap (Map/Flights.lua:146). Not tested in game.
local function Route(slot)
    local slots = ReadSlots() or slotsOpened or {}
    local function Node(at)
        return at and slots[at] or NodeByName(at)
    end
    local hops = 0
    if GetNumRoutes then
        local ok, count = pcall(GetNumRoutes, slot)
        hops = ok and tonumber(count) or 0
    end
    local yards = hops > 0 and TaxiGetNodeSlot and 0 or nil
    for hop = 1, yards and hops or 0 do
        local okFrom, from = pcall(TaxiGetNodeSlot, slot, hop, true)
        local okTo, to = pcall(TaxiGetNodeSlot, slot, hop, false)
        from, to = okFrom and Node(from), okTo and Node(to)
        local leg = from and to and Data.legs[from] and Data.legs[from][to]
        if not leg then
            yards = nil
            break
        end
        yards = yards + leg
    end
    return { destination = SlotName(slot) or "", total = yards and yards / SPEED }
end

-- Whether this character has Frequent Flier, as SkillUpForever reads another
-- Legacy node on this client (Core/Core.lua:378-414). Not tested in game.
local function FrequentFlier()
    if not (type(C_Traits) == "table" and C_Traits.GetConfigIDByTreeID and C_Traits.GetNodeInfo) then
        return false
    end
    local legacy = type(Constants) == "table" and Constants.LegacyConsts
    local tree = type(legacy) == "table" and legacy.LEGACY_TREE_ADVENTURE_ID or ADVENTURE_TREE
    local okConfig, configID = pcall(C_Traits.GetConfigIDByTreeID, tree)
    if not (okConfig and configID) then
        return false
    end
    local ok, node = pcall(C_Traits.GetNodeInfo, configID, FREQUENT_FLIER_NODE)
    return ok and type(node) == "table" and (tonumber(node.activeRank) or 0) > 0
end

-- The bar ---------------------------------------------------------------------

local function Clock(seconds)
    seconds = math.max(0, math.floor(seconds + 0.5))
    return ("%d:%02d"):format(math.floor(seconds / 60), seconds % 60)
end

-- Fills `fraction` (0 to 1) of the track; nil: no fill.
local function Fill(fraction)
    if fraction and fraction > 0 then
        bar.fill:SetWidth(math.max(1, math.floor((WIDTH - 2 * INSET) * math.min(1, fraction) + 0.5)))
        bar.fill:Show()
    else
        bar.fill:Hide()
    end
end

-- Draws the flight in progress, or the sample while placing; hidden with
-- neither.
local function Paint()
    if not bar then
        return
    end
    if flight then
        local flown = GetTime() - since
        bar.destination:SetText(flight.destination)
        if flight.total then
            bar.time:SetText(Clock(flight.total - flown))
            Fill(flown / flight.total)
        else
            bar.time:SetText(L["%s flown"]:format(Clock(flown)))
            Fill(nil)
        end
    elseif placing then
        bar.destination:SetText(L["Drag the bar"])
        bar.time:SetText(Clock(SAMPLE_LEFT))
        Fill(1 - SAMPLE_LEFT / SAMPLE_TOTAL)
    end
    bar:SetShown(active and (flight ~= nil or placing) or false)
end

local function Place()
    local at = settings and settings.place
    if not (type(at) == "table" and type(at[1]) == "string" and type(at[2]) == "string"
            and type(at[3]) == "number" and type(at[4]) == "number") then
        at = DEFAULT_PLACE
    end
    bar:ClearAllPoints()
    bar:SetPoint(at[1], UIParent, at[2], at[3], at[4])
end

-- Not tested in game: GetPoint after a drag, which may name no frame (the
-- screen) and another point; the place is put back against UIParent.
local function SavePlace()
    local point, _, relativePoint, x, y = bar:GetPoint()
    if settings and point and relativePoint and x and y then
        settings.place = { point, relativePoint, x, y }
    end
end

-- The bar's frame: a surface as the kit's cards are (the tooltip border in
-- the classic theme, flat in the dark), the destination and the time on a
-- line, and under them a flat track filled in gold, as the kit's slider is.
local function Build()
    bar = CreateFrame("Frame", nil, UIParent)
    bar:SetSize(WIDTH, HEIGHT)
    bar:SetFrameStrata("MEDIUM")
    bar:SetClampedToScreen(true)
    bar:SetMovable(true)
    bar:RegisterForDrag("LeftButton")
    bar:SetScript("OnDragStart", bar.StartMoving)
    bar:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        SavePlace()
    end)
    if Kit.Theme() == "classic" then
        Kit.Framed(bar, "tooltip", Kit.C_WINDOW)
    else
        Kit.Skin(bar, Kit.C_WINDOW, Kit.C_EDGE_STRONG)
    end
    bar.time = Kit.Text(bar, "GameFontHighlightSmall", Kit.C_TEXT, 12)
    bar.time:SetPoint("TOPRIGHT", -INSET, -9)
    bar.time:SetJustifyH("RIGHT")
    bar.destination = Kit.Text(bar, "GameFontNormal", Kit.C_GOLD, 12)
    bar.destination:SetPoint("TOPLEFT", INSET, -9)
    bar.destination:SetPoint("TOPRIGHT", bar.time, "TOPLEFT", -8, 0)
    bar.destination:SetJustifyH("LEFT")
    bar.destination:SetWordWrap(false)
    bar.track = bar:CreateTexture(nil, "ARTWORK")
    Kit.Color(bar.track, Kit.C_CONTROL)
    bar.track:SetPoint("TOPLEFT", INSET, -TRACK_Y)
    bar.track:SetPoint("TOPRIGHT", -INSET, -TRACK_Y)
    bar.track:SetHeight(TRACK_H)
    bar.fill = bar:CreateTexture(nil, "OVERLAY")
    Kit.Color(bar.fill, Kit.C_GOLD)
    bar.fill:SetPoint("TOPLEFT", bar.track, "TOPLEFT")
    bar.fill:SetHeight(TRACK_H)
    bar:EnableMouse(false)
    bar:Hide()
    module.bar = bar
    Place()
end

-- The flight ------------------------------------------------------------------

-- Looks at the taxi while a flight is armed or in progress: a frame of its
-- own, never drawn, shown only then, since a hidden frame (the bar, while
-- armed) gets no OnUpdate. Not a C_Timer loop: the offline mock runs its
-- callbacks at once.
local function Watch()
    watcher:SetShown(active and (armed ~= nil or flight ~= nil) or false)
end

local function TakeOff()
    local total, start, flown = armed.total, armed.start, armed.flown
    if not start then
        start, flown = time(), 0
        if total and FrequentFlier() then
            total = total / FREQUENT_FLIER
        end
    end
    -- After a logout the flight goes on from where it was, so the seconds
    -- flown count, not the time since takeoff: as seen in Classic, not
    -- tested on this client.
    flown = flown or math.max(0, time() - start)
    flight = { destination = armed.destination, total = total, start = start, flown = flown }
    since = GetTime() - flown
    armed = nil
    ns.Character().flight = flight
end

local function Land()
    flight, since, offSince = nil, nil, nil
    ns.Character().flight = nil
end

local wait = 0
local function OnUpdate(_, elapsed)
    wait = wait - (elapsed or 0)
    if wait > 0 then
        return
    end
    wait = STEP
    local onTaxi = OnTaxi()
    if armed then
        if onTaxi then
            TakeOff()
        elseif GetTime() - armed.at > TAKEOFF then
            -- Never left: a click that did not fly, or a saved flight that
            -- has landed while away.
            if armed.start then
                ns.Character().flight = nil
            end
            armed = nil
        end
    elseif flight and not onTaxi then
        offSince = offSince or GetTime()
        if GetTime() - offSince >= LANDING then
            Land()
        end
    elseif flight then
        offSince = nil
        flight.flown = GetTime() - since
    end
    Paint()
    Watch()
end

local function OnTakeTaxiNode(slot)
    if not active or flight then
        return
    end
    local ok, route = pcall(Route, slot)
    if ok and route then
        armed = route
        armed.at = GetTime()
        Watch()
    end
end

-- After a login or reload: the flight saved, when the player is still on it.
-- Given the same TAKEOFF seconds as a click, in case UnitOnTaxi answers late
-- after a loading screen (not tested in game).
local function Resume()
    local saved = ns.Character().flight
    if flight or armed or type(saved) ~= "table" or type(saved.start) ~= "number" then
        return
    end
    armed = { destination = tostring(saved.destination or ""), total = tonumber(saved.total), start = saved.start,
        flown = tonumber(saved.flown), at = GetTime() }
    Watch()
end

local function OnEvent(_, event)
    if event == "TAXIMAP_OPENED" then
        slotsOpened = ReadSlots()
    elseif event == "PLAYER_ENTERING_WORLD" then
        Resume()
    end
end

-- The module ------------------------------------------------------------------

function module.Enable(moduleSettings)
    settings, active = moduleSettings, true
    if not bar then
        Build()
        watcher = CreateFrame("Frame")
        watcher:Hide()
        watcher:SetScript("OnUpdate", OnUpdate)
        watcher:SetScript("OnEvent", OnEvent)
    end
    -- hooksecurefunc cannot be undone: the hook stays, inert while off.
    if not hooked and hooksecurefunc and TakeTaxiNode then
        hooksecurefunc("TakeTaxiNode", OnTakeTaxiNode)
        hooked = true
    end
    -- TAXIMAP_OPENED: registered on this client by OpenMap
    -- (Map/Flights.lua:382) and RXPGuides (Timers.lua:143).
    watcher:RegisterEvent("TAXIMAP_OPENED")
    watcher:RegisterEvent("PLAYER_ENTERING_WORLD")
    Place()
    Paint()
end

function module.Disable()
    active, armed, flight, since, offSince, placing, slotsOpened = false, nil, nil, nil, nil, false, nil
    if TiboQoLCharDB then
        ns.Character().flight = nil
    end
    if watcher then
        watcher:UnregisterEvent("TAXIMAP_OPENED")
        watcher:UnregisterEvent("PLAYER_ENTERING_WORLD")
        watcher:Hide()
    end
    if bar then
        bar:EnableMouse(false)
        bar:Hide()
    end
end

-- Placing: the bar shows (a sample when not flying) and takes the mouse, to
-- be dragged; its place is saved as it is dropped.
local function SetPlacing(on)
    placing = active and on or false
    if bar then
        bar:EnableMouse(placing)
    end
    Paint()
end

function module.Rows()
    return {
        { L["Place the bar"], L["Shows the bar, with a sample flight when you are not flying, to drag where you "
            .. "want it. Click again when it is in place."],
            function() return placing and L["Done"] or L["Move"], placing end,
            function() SetPlacing(not placing) end, action = true },
    }
end

function module.WindowHidden()
    SetPlacing(false)
end

ns.AddModule(module)
