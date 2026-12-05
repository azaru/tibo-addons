-- The rotation helper TiboRoleBind listens to, behind two small interfaces. This
-- is the only file that touches Hekili Forever; another helper is another
-- file that fills the same two tables.
--
-- ns.Recommender, the recommendation source:
--   NAME                  short name, for /trb check
--   DISPLAYS              the display ids it reports: "Primary", "Defensives"
--                         and "Interrupts". They are TiboRoleBind's words (Record.lua
--                         writes them, the overlay colours are keyed by them),
--                         so another helper maps its own displays onto these.
--   OFF_SETTING           the TiboRoleBindDB key of the player's "off" switch for it
--   IsAvailable()         true when the helper is loaded and can be listened to
--   Subscribe(fn)         calls fn(displayId, spellID or nil) on every update of
--                         a display; true when it took. One subscriber.
--   Unsubscribe(fn)
--   Describe()            its own details, for /trb check
-- ns.SpecProvider, the talent tree the helper settled on:
--   CurrentSpecKey()      the tree as TiboRoleBind's key (ns.SpecKey), or nil
--   SetSpec(key)          true when the helper took the tree, false when it has
--                         nothing for it, nil when it offers no way to set one
--   Describe()            its own answer, unchanged, for /trb check
-- License: GPL-3.0-or-later.
local _, ns = ...

local Recommender = {
    NAME = "Hekili",
    DISPLAYS = { "Primary", "Defensives", "Interrupts" },
    OFF_SETTING = "noHekili",
}
local SpecProvider = {}
ns.Recommender, ns.SpecProvider = Recommender, SpecProvider

local DISPLAY_SET = {}
for _, display in ipairs(Recommender.DISPLAYS) do
    DISPLAY_SET[display] = true
end

local subscriber -- the function given to Subscribe

-- Seen in its code (v0.11.0, and v0.12.1 Integrations/Recommendations.lua):
-- Hekili:RegisterRecommendationListener(fn) calls fn(display, payload) after
-- every update of its five displays (Interrupts, Defensives, Cooldowns,
-- Primary, AOE) and returns true once registered; payload[1].actionID is the
-- spell ID of the first recommendation, nil when there is none. Interrupts
-- and defensives come in displays of their own unless the player merged them
-- into Primary there.
local function Listener(display, payload)
    if not (subscriber and DISPLAY_SET[display]) then
        return
    end
    local id = payload and payload[1] and payload[1].actionID
    subscriber(display, type(id) == "number" and id > 0 and id or nil)
end

function Recommender.IsAvailable()
    return (Hekili and Hekili.RegisterRecommendationListener) and true or false
end

function Recommender.Subscribe(fn)
    if not Recommender.IsAvailable() then
        return false
    end
    subscriber = fn
    local ok, registered = pcall(Hekili.RegisterRecommendationListener, Hekili, Listener)
    return ok and registered == true
end

function Recommender.Unsubscribe(fn)
    if fn ~= subscriber then
        return
    end
    subscriber = nil
    if Hekili and Hekili.UnregisterRecommendationListener then
        pcall(Hekili.UnregisterRecommendationListener, Hekili, Listener)
    end
end

function Recommender.Describe()
    return "SetSpecChoice " .. tostring(Hekili and Hekili.SetSpecChoice ~= nil)
end

-- The game cannot tell the trees apart (Apply.lua, ns.DetectSpec); Hekili
-- Forever has a table of every talent and publishes its answer as
-- Hekili.State.spec.key (seen in game: "combat" gave the rogue's tree 2). Its
-- keys are the lowercase English tree names with "_" for spaces (seen in the
-- nine Hekili_<Class> v0.11.0), TiboRoleBind's own keys, except that it splits
-- the druid's Feral tree into cat and bear.
local function RawSpecKey()
    return Hekili.State.spec.key
end

function SpecProvider.CurrentSpecKey()
    local ok, key = pcall(RawSpecKey)
    if not (ok and type(key) == "string") then
        return nil
    end
    return key == "guardian" and "feral" or key
end

-- As `/hekili spec <key>` would; Hekili keeps the choice in its own settings
-- for this character. Hekili:SetSpecChoice was read in its code: it returns
-- the spec, or nil when it has none for the key.
function SpecProvider.SetSpec(key)
    if not (Hekili and Hekili.SetSpecChoice) then
        return nil
    end
    local ok, spec = pcall(Hekili.SetSpecChoice, Hekili, key)
    return (ok and spec) and true or false
end

function SpecProvider.Describe()
    local ok, key = pcall(RawSpecKey)
    return ok and tostring(key) or ("error: " .. tostring(key))
end
