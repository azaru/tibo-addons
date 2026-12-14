-- TiboHub: Hekili Forever as the provider of Rotation (Rotation.lua), from
-- its global Hekili: RegisterRecommendationListener and
-- UnregisterRecommendationListener for the recommendations, State.spec.key
-- and SetSpecChoice for the tree, RegisterButtonProvider,
-- UnregisterButtonProvider and ButtonsChanged for the button sources.
-- SetSpecChoice pins: Hekili makes the tree's priority the player's own
-- choice (ActivatePack, packManual), so its own pick from the talents no
-- longer replaces it on that tree until the player picks another priority
-- there (`/hekili priority default` hands the choice back, and also puts the
-- tree on Hekili's built-in default priority, off any personal one). Hekili
-- v1.0.3 has no call that sets the tree without pinning. Through the hub: not
-- tested in game.
-- License: GPL-3.0-or-later.
local Hub = TiboHub

local H = { key = "Hekili", name = "Hekili Forever" }

function H.Api()
    return type(Hekili) == "table" and Hekili or nil
end

-- Listened to only through RegisterRecommendationListener.
function H.Has(api)
    return api.RegisterRecommendationListener ~= nil
end

-- Hekili's display -> the surface's display id. Its other two displays
-- (Cooldowns, AOE) are dropped.
local DISPLAYS = { Primary = "Primary", Defensives = "Defensives", Interrupts = "Interrupts" }
local ORDER = { "Primary", "Defensives", "Interrupts" }

local subscriber -- the function given to Subscribe
local kept = 0 -- displays Hekili took as kept computed, for Describe

-- Read in its code (v1.0.3 Integrations/Recommendations.lua):
-- Hekili:RegisterRecommendationListener(fn, display) calls fn(display,
-- payload) after every update of its five displays (Interrupts, Defensives,
-- Cooldowns, Primary, AOE) and returns true once registered; payload[1]
-- .actionID is the spell ID of the first recommendation, nil when there is
-- none. Interrupts and defensives come in displays of their own unless the
-- player merged them into Primary there. With `display`, fn hears that
-- display only and Hekili computes it even while the player hides it or it
-- fades out of combat (without one it computes only visible displays, and a
-- skipped one publishes nothing); at most 8 such listeners, false past them.
-- The same fn registered again moves to the new display: one function per
-- display. An older Hekili ignores `display` and calls every listener for
-- all five, so each function hears its own display only.
local listeners = {} -- Hekili's display -> the function registered for it
for _, display in ipairs(ORDER) do
    local id = DISPLAYS[display]
    listeners[display] = function(name, payload)
        if name ~= display or not subscriber then
            return
        end
        local spell = payload and payload[1] and payload[1].actionID
        subscriber(id, type(spell) == "number" and spell > 0 and spell or nil)
    end
end

local function Register(fn, display)
    local ok, registered = pcall(Hekili.RegisterRecommendationListener, Hekili, fn, display)
    return ok and registered == true
end

local function UnregisterAll()
    if Hekili and Hekili.UnregisterRecommendationListener then
        for _, display in ipairs(ORDER) do
            pcall(Hekili.UnregisterRecommendationListener, Hekili, listeners[display])
        end
    end
    kept = 0
end

-- Each display kept computed; one Hekili refuses (its 8 such listeners
-- taken) is heard while visible, as without a display. True only when all
-- three are registered: else none is.
function H.Subscribe(fn)
    if not (H.Api() and H.Has(Hekili)) then
        return false
    end
    subscriber = fn
    kept = 0
    for _, display in ipairs(ORDER) do
        if Register(listeners[display], display) then
            kept = kept + 1
        elseif not Register(listeners[display]) then
            UnregisterAll()
            return false
        end
    end
    return true
end

function H.Unsubscribe(fn)
    if fn ~= subscriber then
        return
    end
    subscriber = nil
    UnregisterAll()
end

function H.Describe()
    return ("SetSpecChoice %s | displays kept %d/%d | buttons %s"):format(tostring(Hekili and Hekili.SetSpecChoice ~= nil),
        kept, #ORDER, tostring(Hekili and Hekili.ButtonProviderAPI))
end

-- The game cannot tell the trees apart; Hekili Forever has a table of every
-- talent and publishes its answer as Hekili.State.spec.key (seen in game:
-- "combat" gave the rogue's tree 2). Its keys are the lowercase English tree
-- names with "_" for spaces (seen in the nine Hekili_<Class> v0.11.0), the
-- surface's keys, except that it splits the druid's Feral tree into cat and
-- bear. Hekili.Engine.Output.status.specKey says the same, and is published
-- as it changes; each recommendation already reads this one.
local function RawSpecKey()
    return Hekili.State.spec.key
end

function H.Spec()
    local ok, key = pcall(RawSpecKey)
    if not (ok and type(key) == "string") then
        return nil
    end
    return key == "guardian" and "feral" or key
end

-- As `/hekili spec <key>` would, and it pins (see the header). Read in its
-- code (v1.0.3 Engine/Schema/Spec/Activation.lua): Hekili:SetSpecChoice
-- returns the spec, or nil when no single spec matches the key; Hekili keeps
-- the choice for this character and the talent tree that is dominant now.
function H.SetSpec(key)
    if not (Hekili and Hekili.SetSpecChoice) then
        return nil
    end
    local ok, spec = pcall(Hekili.SetSpecChoice, Hekili, key)
    return (ok and spec) and true or false
end

function H.DescribeSpec()
    local ok, key = pcall(RawSpecKey)
    return ok and tostring(key) or ("error: " .. tostring(key))
end

-- Button sources. Read in its code (v1.0.3 Integrations/Buttons.lua):
-- Hekili:RegisterButtonProvider(name, { api = 1, Scan = fn }) returns true
-- (also for the same table under the same name), false with a notice for
-- another contract or a name another table holds, false past 16; it raises
-- on a malformed table. Each scan, debounced 0.2 s after
-- Hekili:ButtonsChanged() (or its own spell and spec events), calls Scan(add)
-- under pcall, with add(button, kind, id, binding, page, class): a binding on
-- page nil is "on screen now", the first page Hekili reads a key from.
-- Written for contract 1: with another, not offered (Hekili would refuse it
-- with a notice at every registration).
local BUTTON_API = 1
local sources = {} -- name -> { api, Scan, scan = the caller's function }

function H.RegisterButtons(name, scan)
    if not (Hekili and Hekili.RegisterButtonProvider) then
        return nil
    end
    if Hekili.ButtonProviderAPI ~= BUTTON_API then
        return false
    end
    local source = sources[name]
    if not source then
        source = { api = BUTTON_API }
        function source.Scan(add)
            source.scan(function(kind, id, binding, button)
                add(button, kind, id, binding)
            end)
        end
        sources[name] = source
    end
    source.scan = scan
    local ok, registered = pcall(Hekili.RegisterButtonProvider, Hekili, name, source)
    return ok and registered == true
end

function H.UnregisterButtons(name)
    if Hekili and Hekili.UnregisterButtonProvider then
        pcall(Hekili.UnregisterButtonProvider, Hekili, name)
    end
end

function H.ButtonsChanged()
    if Hekili and Hekili.ButtonsChanged then
        pcall(Hekili.ButtonsChanged, Hekili)
    end
end

Hub.Registry.Add("rotation", H)
