-- Immune.lua: learns which targets are immune to a bleed, per spell, and tells Hekili through the conditions
-- `tibo_immune_garrote` and `tibo_immune_rupture` (Recipes.lua puts them on the PvE lines of those spells).
-- The client gives an addon no combat log: what it has is the player's own casts (UNIT_SPELLCAST_SUCCEEDED) and the
-- target's combat feedback (UNIT_COMBAT, which names no spell and no source). So a verdict is a pairing:
--   * IMMUNE on the target within PAIR seconds of our cast of the spell: the target's name is remembered for it
--     (in the combat logs of 2026-12, 31 of 31 came on the cast's own timestamp; PAIR is Hekili's own window);
--   * a later IMMUNE or another refusal (a dodge, a parry, a miss...) within LANDED seconds: no verdict;
--   * none of them LANDED seconds after the cast, on the same target: the spell landed, and a name remembered
--     for it is forgotten (the immunity was a passing one).
-- In a group somebody else's immune spell can be taken for ours; the window lists the names and forgets one on a
-- click. Players are never remembered. Not tested in game.
-- Kept in TiboHekiliPacksImmune[spell][name], for every character.
-- License: GPL-3.0-or-later.
local _, ns = ...

local PAIR, LANDED = 0.2, 1
-- Hekili's action name -> a spell id of any rank (Hekili_Rogue/Rogue.lua), for the spell's name.
local SPELLS = { garrote = 703, rupture = 1943 }
local REFUSED = { MISS = true, DODGE = true, PARRY = true, BLOCK = true, RESIST = true, EVADE = true, DEFLECT = true }

local Immune = { SPELLS = SPELLS }
ns.Immune = Immune

-- The pairing, apart from the game ------------------------------------------

local pending -- our latest cast of a watched spell: { spell, name, at }

-- We cast `spell` on the target called `name` (nil: none we may remember).
function Immune.Cast(spell, name, now)
    pending = name and { spell = spell, name = name, at = now } or nil
end

-- The target called `name` showed `action`. True when `store` changed.
function Immune.Feedback(store, action, name, now)
    if not pending or name ~= pending.name or not (action == "IMMUNE" or REFUSED[action]) then
        return false
    end
    local spell, age = pending.spell, now - pending.at
    pending = nil
    if action == "IMMUNE" and age <= PAIR then
        store[spell] = store[spell] or {}
        if not store[spell][name] then
            store[spell][name] = true
            return true
        end
    end
    return false
end

-- The target changed or went away: the cast's outcome will not be seen.
function Immune.Lost()
    pending = nil
end

-- Time passed. True when `store` changed (the cast landed on a remembered name).
function Immune.Settle(store, now)
    if not pending or now - pending.at < LANDED then
        return false
    end
    local spell, name = pending.spell, pending.name
    pending = nil
    if store[spell] and store[spell][name] then
        store[spell][name] = nil
        return true
    end
    return false
end

-- The remembered names as { spell, name } rows, by spell and name.
function Immune.List(store)
    local rows = {}
    for spell in pairs(SPELLS) do
        for name in pairs(store[spell] or {}) do
            rows[#rows + 1] = { spell = spell, name = name }
        end
    end
    table.sort(rows, function(a, b)
        if a.spell ~= b.spell then return a.spell < b.spell end
        return a.name < b.name
    end)
    return rows
end

-- In the game ---------------------------------------------------------------

local function Store()
    if type(TiboHekiliPacksImmune) ~= "table" then
        TiboHekiliPacksImmune = {}
    end
    return TiboHekiliPacksImmune
end
Immune.Store = Store

local function SpellName(id)
    if C_Spell and C_Spell.GetSpellName then
        return C_Spell.GetSpellName(id)
    end
    return GetSpellInfo and (GetSpellInfo(id)) or nil
end
-- Hekili's action name -> the spell's name, kept once the client has it (it may answer nil before its spell data).
local names = {}
function Immune.SpellName(spell)
    names[spell] = names[spell] or SpellName(SPELLS[spell])
    return names[spell] or spell
end

-- What the conditions answer: Hekili runs them in its own environment, so they read nothing but this.
local flags = {}
for spell in pairs(SPELLS) do
    flags[spell] = false
end

-- The target's name, or nil for none, a player or a name the client keeps secret.
local function Target()
    if not (UnitExists and UnitExists("target")) or UnitIsPlayer("target") then
        return
    end
    local name = UnitName("target")
    if type(name) ~= "string" or (issecretvalue and issecretvalue(name)) then
        return
    end
    return name
end

local function Flag()
    local store, name = Store(), Target()
    for spell in pairs(SPELLS) do
        flags[spell] = (name and store[spell] and store[spell][name]) and true or false
    end
end

-- The window's button: `name` is no longer immune to `spell`.
function Immune.Forget(spell, name)
    local store = Store()
    if store[spell] then
        store[spell][name] = nil
    end
    Flag()
end

local all = Hekili.Class and Hekili.Class.specs and Hekili.Class.specs[0]
if not (all and all.RegisterStateExpr) then
    return
end
for spell in pairs(SPELLS) do
    all:RegisterStateExpr("tibo_immune_" .. spell, function() return flags[spell] end)
end

local function Settle()
    if Immune.Settle(Store(), GetTime()) then
        Flag()
    end
end

local frame = CreateFrame("Frame")
frame:RegisterEvent("PLAYER_LOGIN")
frame:RegisterEvent("PLAYER_TARGET_CHANGED")
frame:RegisterUnitEvent("UNIT_SPELLCAST_SUCCEEDED", "player")
frame:RegisterUnitEvent("UNIT_COMBAT", "target")
frame:SetScript("OnEvent", function(_, event, _, action, spellID)
    if event == "UNIT_SPELLCAST_SUCCEEDED" then
        if type(spellID) ~= "number" or (issecretvalue and issecretvalue(spellID)) then
            return
        end
        local cast = SpellName(spellID)
        for spell in pairs(SPELLS) do
            if cast and cast == Immune.SpellName(spell) then
                Immune.Cast(spell, Target(), GetTime())
                C_Timer.After(LANDED + 0.1, Settle)
            end
        end
    elseif event == "UNIT_COMBAT" then
        -- Every hit on the target comes here: with no cast awaiting its feedback, nothing else to read.
        if not pending then
            return
        end
        if type(action) == "string" and not (issecretvalue and issecretvalue(action)) and Immune.Feedback(Store(), action, Target(), GetTime()) then
            Flag()
        end
    else
        if event == "PLAYER_TARGET_CHANGED" then
            Immune.Lost()
        end
        Flag()
    end
end)
