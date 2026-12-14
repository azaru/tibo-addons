-- Record.lua: an opt-in recording (`/trb record`) of what Hekili Forever asked for, what the player cast and
-- when the game took control away, for reviewing a fight outside the game next to the combat log.
-- Kept in TiboRoleBindCharDB.record as plain strings, "<wall clock seconds>|<kind>|<fields>":
--   C|spell                  the player cast it (UNIT_SPELLCAST_SUCCEEDED)
--   R|display|spell          the first recommendation of a Hekili display changed (empty spell: none)
--   L|type|spell|seconds     a loss of control (C_LossOfControl), written when it ends, timed on this addon's clock
-- The clock is time() - GetTime() taken once, so it is right to about a second; the reader lines it up with the
-- combat log through the casts both saw. Not tested in game.
-- Seen in game: in combat startTime is a secret value, so no time of the game's is read. The counting that takes
-- its place is not tested in game.
-- License: GPL-3.0-or-later.
local _, ns = ...

local MAX = 6000 -- rows kept from one session to the next
local base = time() - GetTime() -- wall clock at GetTime() == 0
local shown = {} -- display -> spell recorded last
-- The losses of control under way, in the game's order: { at = GetTime() when first seen, type, spell }.
local active = {}

local function Add(at, kind, fields)
    local log = TiboRoleBindCharDB and TiboRoleBindCharDB.record
    if log then
        log[#log + 1] = ("%.2f|%s|%s"):format(base + at, kind, fields)
    end
end

-- Called by the recommendation listener (Recommendations.lua) with the spell a display recommends first.
function ns.RecordHint(display, name)
    name = name or ""
    if shown[display] ~= name then
        shown[display] = name
        Add(GetTime(), "R", display .. "|" .. name)
    end
end

-- Turns the recording on or off for this character; returns the new state.
function ns.ToggleRecord()
    TiboRoleBindCharDB.record = not TiboRoleBindCharDB.record and {} or nil
    wipe(shown)
    wipe(active)
    return TiboRoleBindCharDB.record ~= nil
end

-- `value` when it is a `kind` and not one of the client's secret values, else nil.
local function Plain(value, kind)
    if type(value) ~= kind or (issecretvalue and issecretvalue(value)) then
        return nil
    end
    return value
end

-- Only the count is trusted: a loss is timed from when the count grows to when it shrinks. Limits: a loss that
-- ends in the same frame another begins is missed (the count does not change); the entries are taken to keep
-- their order, so when one in the middle ends, the last one's type and spell are written; a secret type is
-- written "?", and the viewer then does not exempt roots.
local function OnLossOfControl()
    local api = C_LossOfControl
    if not (api and api.GetActiveLossOfControlData and api.GetActiveLossOfControlDataCount) then
        return
    end
    local count = Plain(api.GetActiveLossOfControlDataCount(), "number")
    if not count then
        return
    end
    local now = GetTime()
    for index = #active + 1, count do
        local data = api.GetActiveLossOfControlData(index)
        local entry = { at = now }
        if type(data) == "table" then
            entry.type = Plain(data.locType, "string")
            local id = Plain(data.spellID, "number")
            entry.spell = id and Plain(ns.SpellName(id), "string")
        end
        active[index] = entry
    end
    for index = #active, count + 1, -1 do
        local entry = active[index]
        Add(entry.at, "L", ("%s|%s|%.1f"):format(entry.type or "?", entry.spell or "", now - entry.at))
        active[index] = nil
    end
end

local frame = CreateFrame("Frame")
frame:SetScript("OnEvent", function(_, event, unit, _, spellID)
    if not (TiboRoleBindCharDB and TiboRoleBindCharDB.record) then
        return
    end
    if event == "PLAYER_LOGIN" then
        -- Trimmed here only, never in combat.
        local log = TiboRoleBindCharDB.record
        local extra = #log - MAX
        if extra > 0 then
            local kept = {}
            for index = extra + 1, #log do
                kept[#kept + 1] = log[index]
            end
            TiboRoleBindCharDB.record = kept
        end
    elseif event == "UNIT_SPELLCAST_SUCCEEDED" then
        local name = unit == "player" and spellID and ns.SpellName(spellID)
        if name then
            Add(GetTime(), "C", name)
        end
    else
        OnLossOfControl()
    end
end)
-- Registered one by one: an event this client does not have must not stop the others.
for _, event in ipairs({ "PLAYER_LOGIN", "UNIT_SPELLCAST_SUCCEEDED", "LOSS_OF_CONTROL_ADDED", "LOSS_OF_CONTROL_UPDATE" }) do
    pcall(frame.RegisterEvent, frame, event)
end
