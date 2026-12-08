-- TiboHub: Hekili Forever as the provider of Rotation (Rotation.lua), from
-- its global Hekili: RegisterRecommendationListener and
-- UnregisterRecommendationListener for the recommendations, State.spec.key
-- and SetSpecChoice for the tree. Through the hub: not tested in game.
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

local subscriber -- the function given to Subscribe

-- Seen in its code (v0.11.0, and v0.12.1 Integrations/Recommendations.lua):
-- Hekili:RegisterRecommendationListener(fn) calls fn(display, payload) after
-- every update of its five displays (Interrupts, Defensives, Cooldowns,
-- Primary, AOE) and returns true once registered; payload[1].actionID is the
-- spell ID of the first recommendation, nil when there is none. Interrupts
-- and defensives come in displays of their own unless the player merged them
-- into Primary there.
local function Listener(display, payload)
    local id = DISPLAYS[display]
    if not (subscriber and id) then
        return
    end
    local spell = payload and payload[1] and payload[1].actionID
    subscriber(id, type(spell) == "number" and spell > 0 and spell or nil)
end

function H.Subscribe(fn)
    if not (H.Api() and H.Has(Hekili)) then
        return false
    end
    subscriber = fn
    local ok, registered = pcall(Hekili.RegisterRecommendationListener, Hekili, Listener)
    return ok and registered == true
end

function H.Unsubscribe(fn)
    if fn ~= subscriber then
        return
    end
    subscriber = nil
    if Hekili and Hekili.UnregisterRecommendationListener then
        pcall(Hekili.UnregisterRecommendationListener, Hekili, Listener)
    end
end

function H.Describe()
    return "SetSpecChoice " .. tostring(Hekili and Hekili.SetSpecChoice ~= nil)
end

-- The game cannot tell the trees apart; Hekili Forever has a table of every
-- talent and publishes its answer as Hekili.State.spec.key (seen in game:
-- "combat" gave the rogue's tree 2). Its keys are the lowercase English tree
-- names with "_" for spaces (seen in the nine Hekili_<Class> v0.11.0), the
-- surface's keys, except that it splits the druid's Feral tree into cat and
-- bear.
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

-- As `/hekili spec <key>` would; Hekili keeps the choice in its own settings
-- for this character. Hekili:SetSpecChoice was read in its code: it returns
-- the spec, or nil when it has none for the key.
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

Hub.Registry.Add("rotation", H)
