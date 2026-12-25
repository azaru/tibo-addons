-- TiboHub: what can be asked of it now, for callers to use as feature flags,
-- without knowing which addon answers. A feature is a text:
--   "prices"          surface "prices" has some addon to read
--   "prices.Age"      its function Prices.Age has one that answers it
--   "travel.legs"     a capability of a surface that has them (AuctionHouse,
--                     Travel: their headers list them)
-- the surface's key as Registry.Add takes it, then the function's name as the
-- surface has it, or the capability's.
--   Hub.Has(feature)              whether it is there: the flag
--   Hub.Source(feature, skip)     who gives it, or would: to name it
--   Hub.SourceKey(feature, skip)  the same without a table: to ask it often
--   Hub.Sources(feature)          everyone that gives it, or would
--   Hub.Features()                every feature, and whether it is there
--   Hub.OnFeatures(owner, func)   a call when any of them changes
-- They read each surface's own rules (Registry.Surface), so a flag says what
-- the call will do. A feature says that an addon answers, not that it has an
-- answer for an item, nor that its data is in (Has's second value).
-- License: GPL-3.0-or-later.
local Hub = TiboHub

local Registry = Hub.Registry

-- Functions every surface has or that tell about it: no features.
local ABOUT = { Status = true, Ok = true, Version = true, Statuses = true, Provider = true, Available = true,
    Has = true, Supports = true, ApiVersion = true }

local function Listed(list, name)
    for _, one in ipairs(list or {}) do
        if one == name then return true end
    end
    return false
end

-- Feature `feature` as it is answered, or nil when there is no such one:
--   { surface (Registry.surfaces' entry), names (the providers' functions,
--     any of which answers it; nil: the surface itself), with (the function
--     whose provider must be the one), own (true: needs none), can (the
--     capability it needs) }
local known = {} -- (kept: Has is asked often)
local function Resolve(feature)
    if known[feature] then return known[feature] end
    local key, name = tostring(feature):match("^(%l+)%.(%a+)$")
    local surface = Registry.surfaces[key or feature]
    if not surface then return nil end
    local f = { surface = surface }
    if key then
        local rules = surface.rules
        for can, names in pairs(rules.can or {}) do
            if can == name or Listed(names, name) then
                f.can = can
                -- (one no function needs, "legs": the surface's provider's)
                f.names = names[1] and (can == name and names or { name }) or nil
            end
        end
        if not f.can then
            if type(surface.api[name]) ~= "function" or ABOUT[name] then return nil end
            f.own = Listed(rules.own, name)
            f.with = rules.with and rules.with[name]
            f.names = rules.from and rules.from[name] or { name }
        end
    end
    known[feature] = f
    return f
end

local function Gives(f, p)
    for _, name in ipairs(f.names or {}) do
        if Registry.Gives(p, name) then return true end
    end
    return f.names == nil
end

-- Whether provider `p` would give it with its addon there and recent enough.
local function Defines(f, p)
    for _, name in ipairs(f.names or {}) do
        if type(p[name]) == "function" or Registry.Gives(p, name) then return true end
    end
    return f.names == nil
end

-- The provider that answers it now, or nil. `skip` (optional): provider keys
-- to leave out.
local function Answering(f, skip)
    local key, whole = f.surface.key, f.surface.rules.whole
    local old
    for _, p in ipairs(Registry.lists[key] or {}) do
        if not (skip and skip[p.key]) and p.Api() then
            local gives
            if f.with then gives = Registry.Gives(p, f.with) else gives = whole or Gives(f, p) end
            if gives then
                if Registry.Ok(p) then
                    old = p
                    break
                end
                old = old or p
            end
        end
    end
    return old and Gives(f, old) and old or nil
end

-- The state of provider `p`, which doesn't answer: loaded, it is too old.
local function Short(p) return p.Api() and "old" or Registry.Status(p).state end

-- The provider that answers it, else the first that would, and its state:
-- "ok", "old", "unsupported" (loaded, and can't), "disabled" or "absent"; nil
-- and "absent" when no addon is known to give it.
local function Look(f, skip)
    local p = Answering(f, skip)
    if p then
        if f.can and not f.surface.api.Has(f.can) then return p, "unsupported" end
        return p, Registry.Ok(p) and "ok" or "old"
    end
    if skip then return Look(f) end
    for _, q in ipairs(Registry.lists[f.surface.key] or {}) do
        if Defines(f, q) then return q, Short(q) end
    end
    return nil, "absent"
end

-- Whether feature `feature` is there: true, and "loading" while the addon that
-- answers has its data still coming (for the addons that tell); or false and
-- why:
--   "absent"       no addon that gives it is installed
--   "disabled"     the one Source names is installed and not loaded
--   "old"          ...is loaded, too old a version for it
--   "unsupported"  ...is loaded and can't do it
--   "unknown"      no such feature: misspelt, or this TiboHub is too old
-- Cheap enough to ask per item.
function Hub.Has(feature)
    local f = Resolve(feature)
    if not f then return false, "unknown" end
    if f.own then return true end
    local p, state = Look(f)
    if state ~= "ok" then return false, state end
    if p.Loading and p.Loading() then return true, "loading" end
    return true
end

-- Provider `p`'s entry for Source and Sources, in state `state`.
local function Entry(p, state)
    local entry = Registry.Status(p)
    entry.state = state
    if p.Credit then
        local ok, credit = pcall(p.Credit)
        entry.credit = ok and type(credit) == "string" and credit ~= "" and credit or nil
    end
    return entry
end

-- Who gives feature `feature` now, else the first addon that would, to tell
-- the player what to install: a new { key (its folder name), name (for
-- players), surface, state ("ok", or Has's reason), version, apiVersion,
-- credit (the line it asks to be shown beside its data) }; nil for one that
-- is unknown, needs no addon, or that no addon is known to give.
-- `skip` (optional): a set of keys (skip[key] true) to leave out while
-- another answers, for a caller whose player switched an addon off.
function Hub.Source(feature, skip)
    local f = Resolve(feature)
    if not f or f.own then return nil end
    local p, state = Look(f, skip)
    return p and Entry(p, state) or nil
end

-- Source's key, name and state as three values, making no table: for a caller
-- that asks per item. nil as Source is.
function Hub.SourceKey(feature, skip)
    local f = Resolve(feature)
    if not f or f.own then return nil end
    local p, state = Look(f, skip)
    if not p then return nil end
    return p.key, p.name, state
end

-- Every addon that gives feature `feature`, or would, in the order they are
-- asked, each once: Source's entries (a new list; empty as Source is nil).
function Hub.Sources(feature)
    local f, out, seen = Resolve(feature), {}, {}
    if not f or f.own then return out end
    for _, p in ipairs(Registry.lists[f.surface.key] or {}) do
        if Defines(f, p) and not seen[p.key] then
            seen[p.key] = true
            out[#out + 1] = Entry(p, Registry.Ok(p) and Gives(f, p) and "ok" or Short(p))
        end
    end
    return out
end

-- Every feature there is: a new { [feature] = whether it is there }.
function Hub.Features()
    local out = {}
    for key, surface in pairs(Registry.surfaces) do
        out[key] = (Hub.Has(key))
        for name, value in pairs(surface.api) do
            if type(value) == "function" and not ABOUT[name] then
                out[key .. "." .. name] = (Hub.Has(key .. "." .. name))
            end
        end
        for can in pairs(surface.rules.can or {}) do out[key .. "." .. can] = (Hub.Has(key .. "." .. can)) end
    end
    return out
end

-- Changes --------------------------------------------------------------------

local callbacks = {} -- owner -> func
local last           -- Features() as last seen; nil until someone listens
local frame

-- Calls the listeners when a feature came or went since the last look.
local function Tell()
    if not last then return end
    local now, changed = Hub.Features(), {}
    for feature, there in pairs(now) do
        if last[feature] ~= there then changed[feature] = there end
    end
    last = now
    if next(changed) == nil then return end
    local owners = {}
    for owner in pairs(callbacks) do owners[#owners + 1] = owner end
    table.sort(owners)
    for _, owner in ipairs(owners) do
        local ok, err = pcall(callbacks[owner], changed)
        if not ok and geterrorhandler then geterrorhandler()(err) end
    end
end
Registry.Changed = Tell

-- Calls `func(changed)` when features come or go: an addon loaded late, or one
-- that registered itself. changed: { [feature] = whether it is there }, those
-- that changed (shared by the listeners: not to be written). `owner`: the
-- calling addon's name; one func per owner, a later one in its place. True
-- when it will be called. An error in func goes to the game's error handler.
-- Not called when an addon's data comes in: the surfaces' own OnChange,
-- OnChanged and Subscribe tell that. Not tested in game.
function Hub.OnFeatures(owner, func)
    if type(owner) ~= "string" or type(func) ~= "function" then return false end
    callbacks[owner] = func
    if not frame then
        last = Hub.Features()
        frame = CreateFrame("Frame")
        frame:RegisterEvent("ADDON_LOADED")
        frame:RegisterEvent("PLAYER_LOGIN")
        frame:SetScript("OnEvent", Tell)
    end
    return true
end
