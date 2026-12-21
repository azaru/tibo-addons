-- TiboHub: Pawn as a provider of Scores (Scores.lua), below Forever
-- Leveling BiS (priority -1). It answers only SpecLines, Score and
-- Signature, three functions that provider also has: Live(name) finds that
-- one first for each while its addon is loaded, so Pawn is read only while
-- it is not, as a whole, and spec lines of one addon never meet scores of
-- the other. A function only this file had would be read beside it: keep it
-- to those three, or add a Supports that asks Registry.Pick.
-- Read from Pawn's global functions (Pawn.lua's "Pawn API" heading, and
-- PawnGetItemData beside it), Pawn 2.14.12 for Forever; it has no API
-- version (ApiVersion: none) and no callback when its scales or the gear
-- change (OnChanged: none). Its data is there once PawnIsReady() (its
-- PLAYER_LOGIN): nothing is asked before. Its own failures print a chat line
-- and answer nil, so every call is made only with what it takes (a ready
-- Pawn, a scale name from its own list, an item link, an item table), and
-- under pcall, an error answering nil.
--   SpecLines  its visible scales, in its order: { spec = scale name,
--              weights = scale name, label = its localized name }, no
--              setup (Pawn has no weapon setup). A scale name is not a spec
--              key: Weights has none for it. Pawn has no main spec (Forever
--              has no specs, so its automatic pick is off; a character's
--              first login shows every scale of its class): line 1, and
--              line nil, are its first visible scale, not the one played.
--   Score      PawnGetSingleValueFromItem on that scale, in Pawn's units:
--              0 for gear with no stat the scale values, and for gear the
--              scale marks unusable (Pawn's own rule). nil with loading
--              true while the game hasn't the item; nil for what isn't
--              gear, and for `offHand` (Pawn scores a weapon one way).
--   Signature  the character and every visible scale with its stat values
--              (PawnGetAllStatValues): what changes Score with nothing
--              telling. Not in it, being internal to Pawn: a scale's
--              normalization and Pawn's other options.
-- Not answered: Spec (no main spec, no weapon setup), Weights (Pawn's stat
-- names are not Forever Leveling BiS's), Gain (Pawn's upgrade is a fraction
-- over the best item it keeps, and it answers nothing for gear that is no
-- upgrade, where Gain's nil means gear the line can't wear; no gain for gear
-- worn only later), GainAnyArmor, BothArmorTypes, the wish lists, Totals.
-- Licence CC BY-NC-ND 3.0: only called at run time, nothing copied.
-- Not tested in game: read in Pawn's code (2.14.12), not installed here.
-- License: GPL-3.0-or-later.
local Hub = TiboHub

local P = { key = "Pawn", name = "Pawn", priority = -1 }

local api = {} -- (its functions now: filled by Api, kept to spare a table per call)

function P.Api()
    if type(PawnIsReady) ~= "function" or type(PawnGetAllScalesEx) ~= "function"
        or type(PawnGetItemData) ~= "function" or type(PawnGetSingleValueFromItem) ~= "function"
        or type(PawnGetAllStatValues) ~= "function" then
        return nil
    end
    api.IsReady, api.GetAllScalesEx, api.GetItemData = PawnIsReady, PawnGetAllScalesEx, PawnGetItemData
    api.GetSingleValueFromItem, api.GetAllStatValues = PawnGetSingleValueFromItem, PawnGetAllStatValues
    return api
end

-- Its functions once its data is there; else nil.
local function Ready()
    local a = P.Api()
    if not a then return nil end
    local ok, ready = pcall(a.IsReady)
    return ok and ready == true and a or nil
end

-- Its visible scales, in its order: { { Name, LocalizedName } }.
local function Visible(a)
    local ok, all = pcall(a.GetAllScalesEx)
    local out = {}
    if not (ok and type(all) == "table") then return out end
    for _, scale in ipairs(all) do
        if type(scale) == "table" and scale.IsVisible and type(scale.Name) == "string" and scale.Name ~= "" then
            out[#out + 1] = scale
        end
    end
    return out
end

-- Whether the game has item `id` (nil: it can't tell).
local function Cached(id)
    local Is = C_Item and C_Item.IsItemDataCachedByID
    if not (Is and id) then return nil end
    return Is(id) and true or false
end

-- `item` (an ID or a link) as an item link Pawn takes, and its ID; nil and
-- true while the game hasn't the item, nil alone for anything else.
local function Link(item)
    if type(item) == "number" or type(item) == "string" and item:find("^%d+$") then
        local id = tonumber(item)
        local Info = (C_Item and C_Item.GetItemInfo) or GetItemInfo
        local link = Info and select(2, Info(id))
        if type(link) == "string" then return link, id end
        return nil, Cached(id) == false
    end
    if type(item) ~= "string" then return nil end
    local id = item:match("|Hitem:(%-?%d+)") or item:match("^item:(%-?%d+)")
    if not id then return nil end
    return item, tonumber(id)
end

function P.SpecLines()
    local a = Ready()
    if not a then return nil end
    local out = {}
    for i, scale in ipairs(Visible(a)) do
        out[i] = { spec = scale.Name, weights = scale.Name, label = scale.LocalizedName or scale.Name }
    end
    return out[1] and out or nil
end

function P.Score(item, offHand, line)
    if offHand then return nil end
    if line ~= nil and not (type(line) == "number" and line >= 1 and line % 1 == 0) then return nil end
    local a = Ready()
    if not a then return nil end
    local scale = Visible(a)[line or 1]
    if not scale then return nil end
    local link, id = Link(item) -- (no link: id is whether the game is still loading it)
    if not link then return nil, id == true or nil end
    local ok, data = pcall(a.GetItemData, link)
    if not ok then return nil end
    if type(data) ~= "table" then
        if Cached(id) == false then return nil, true end
        return nil
    end
    local okValue, value = pcall(a.GetSingleValueFromItem, data, scale.Name)
    if not (okValue and type(value) == "number") then return nil end
    return value
end

-- `value` as text, a table's keys sorted (pairs' order changes).
local function Text(value)
    if type(value) ~= "table" then return tostring(value) end
    local keys = {}
    for k in pairs(value) do keys[#keys + 1] = k end
    table.sort(keys, function(x, y) return tostring(x) < tostring(y) end)
    local parts = {}
    for i, k in ipairs(keys) do parts[i] = tostring(k) .. "=" .. tostring(value[k]) end
    return "{" .. table.concat(parts, ",") .. "}"
end

function P.Signature()
    local a = Ready()
    if not a then return nil end
    local parts = { tostring(UnitName and UnitName("player")) }
    for _, scale in ipairs(Visible(a)) do
        local ok, values = pcall(a.GetAllStatValues, scale.Name)
        parts[#parts + 1] = scale.Name .. "=" .. (ok and Text(values) or "?")
    end
    return table.concat(parts, "|")
end

Hub.Registry.Add("scores", P)
