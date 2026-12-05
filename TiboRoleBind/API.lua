-- Public API for other addons: the global TiboRoleBind.API.v1.
-- License: GPL-3.0-or-later.
--
-- Shape taken from other Forever addons (Auctionator.API.v1): the version is
-- part of the path, and every function takes the caller's name first, so a
-- report can say who asked. Callers should list TiboRoleBind in `## OptionalDeps`
-- and call through pcall. Functions of v1 keep their meaning; changes that
-- would break a caller go to a v2 beside it. Documented in docs/api.md.
-- Nothing here changes a keybind: other addons read, listen and hint.
local _, ns = ...

local v1 = {}
TiboRoleBind = { API = { v1 = v1 } }

local EVENTS = { PLAN_CHANGED = {}, KEY_PRESSED = {} } -- event -> callerID -> function

local function Check(callerID, name)
    if type(callerID) ~= "string" or callerID == "" then
        error("TiboRoleBind.API.v1." .. name .. ": callerID must be a non-empty string", 3)
    end
end

-- One failing listener never stops the others, nor TiboRoleBind.
local function Fire(event, ...)
    -- A copy first: a listener may register or unregister while it runs.
    local callers = {}
    for callerID in pairs(EVENTS[event]) do
        callers[#callers + 1] = callerID
    end
    for _, callerID in ipairs(callers) do
        local callback = EVENTS[event][callerID]
        if callback then
            local ok, message = pcall(callback, ...)
            if not ok then
                EVENTS[event][callerID] = nil
                ns.ReportError("API listener of " .. callerID, message)
            end
        end
    end
end

-- The spell names a key can cast: every clause, and the spells cast first.
local function SpellsOf(action)
    local names = {}
    if action.kind == "macro" then
        names[1] = ns.MacroSpell(action.text)
    elseif action.kind == "spell" then
        for _, clause in ipairs(action.clauses or { action }) do
            names[#names + 1] = clause.name
            for _, first in ipairs(clause.first or {}) do
                names[#names + 1] = first
            end
        end
    end
    return names
end

-- { key = <WoW key name, e.g. "BUTTON4" or "SHIFT-Q">, label = <short name, e.g. "M4"> }
local function KeyOf(row)
    return { key = row.key, label = ns.UI.ShortKey(row.entry) }
end

-- The role ids, in the addon's order.
function v1.GetRoles(callerID)
    Check(callerID, "GetRoles")
    local roles = {}
    for index, role in ipairs(ns.ROLES) do
        roles[index] = role
    end
    return roles
end

-- What a role casts on this character: nil, or
-- { kind = "spell"|"item"|"macro", name = <text>, spells = { <spell names> } }.
function v1.GetRoleAction(callerID, role)
    Check(callerID, "GetRoleAction")
    local action = ns.ROLE_SET[role] and ns.ResolveRole(role)
    if not action then
        return nil
    end
    return { kind = action.kind, name = action.name, spells = SpellsOf(action) }
end

-- The keys bound to a role, in template order (see KeyOf); empty when none.
function v1.GetKeysForRole(callerID, role)
    Check(callerID, "GetKeysForRole")
    local keys = {}
    for _, row in ipairs(ns.Plan()) do
        if row.entry.role == role and row.key and row.action then
            keys[#keys + 1] = KeyOf(row)
        end
    end
    return keys
end

-- The keys that cast a spell (a spell ID of any rank, or its name).
function v1.GetKeysForSpell(callerID, spell)
    Check(callerID, "GetKeysForSpell")
    local name = type(spell) == "number" and ns.SpellName(spell) or spell
    local keys = {}
    for _, row in ipairs(type(name) == "string" and ns.Plan() or {}) do
        if row.key and row.action then
            for _, cast in ipairs(SpellsOf(row.action)) do
                if cast == name then
                    keys[#keys + 1] = KeyOf(row)
                    break
                end
            end
        end
    end
    return keys
end

-- Events: "PLAN_CHANGED" (no arguments: the keys or what they cast changed)
-- and "KEY_PRESSED" (the WoW key name). One listener per caller and event.
function v1.RegisterCallback(callerID, event, callback)
    Check(callerID, "RegisterCallback")
    if not EVENTS[event] or type(callback) ~= "function" then
        error("TiboRoleBind.API.v1.RegisterCallback: unknown event or callback is not a function", 2)
    end
    EVENTS[event][callerID] = callback
end

function v1.UnregisterCallback(callerID, event)
    Check(callerID, "UnregisterCallback")
    if EVENTS[event] then
        EVENTS[event][callerID] = nil
    end
end

-- Rings the overlay key of a spell (ID or name) in the caller's colour
-- (0..1 each; light blue when left out). One hint per caller.
function v1.SetHint(callerID, spell, r, g, b)
    Check(callerID, "SetHint")
    local name = type(spell) == "number" and ns.SpellName(spell) or spell
    ns.SetHint("api:" .. callerID, type(name) == "string" and name or nil, tonumber(r), tonumber(g), tonumber(b))
end

function v1.ClearHint(callerID)
    Check(callerID, "ClearHint")
    ns.SetHint("api:" .. callerID, nil)
end

-- Every apply is a plan change; every press of a TiboRoleBind key is told.
local applyBindings = ns.ApplyBindings
function ns.ApplyBindings()
    local rows = applyBindings()
    Fire("PLAN_CHANGED")
    return rows
end

local flashKey = ns.FlashKey
function ns.FlashKey(key)
    flashKey(key)
    Fire("KEY_PRESSED", key)
end
