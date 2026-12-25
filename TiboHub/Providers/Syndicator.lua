-- TiboHub: Syndicator as the provider of Inventory (Inventory.lua), ahead of
-- DataStore. Read from its public API (Syndicator.API, its API/Main.lua),
-- version 296 for Forever 1.60.1, which has no API version (ApiVersion:
-- none):
--   Count     GetInventoryInfoByItemID(itemID, sameConnectedRealm,
--             sameFaction): a row per character holding the item, with
--             character (its name: "<name><separator><surname>" under
--             regional unique names, the name alone otherwise),
--             realmNormalized (its ruleset under regional names, else
--             GetNormalizedRealmName()), bags, bank, mail, equipped,
--             auctions (and void, not counted here). Rows carry no faction:
--             need.faction is passed to it. Characters the player hides in
--             Syndicator are left out by it. The row of this character is
--             the one whose "<character>-<realm>" (the name alone with an
--             empty realm) is GetCurrentCharacter(). The separator is the
--             game's (Constants.CharacterNameSeparatorConsts), turned into
--             one space for the key.
--   OnChange  its CallbackRegistry (on the global, not in API/Main.lua):
--             BagCacheUpdate, MailCacheUpdate, EquippedCacheUpdate,
--             AuctionsCacheUpdate, CharacterDeleted, and Ready.
-- Its data is there from its PLAYER_LOGIN on: IsReady() turns true there,
-- but only after it fires Ready, so a func called on Ready would still read
-- "loading"; hearing Ready counts as ready. GetInventoryInfoByItemID raises
-- on a bad saved row and answers nil before its summaries are set up: every
-- call is under pcall, an error answering nil, "failed".
-- Licence "All Rights Reserved": only called at run time, nothing copied.
-- Not tested in game: read in Syndicator's code (296), not installed here.
-- License: GPL-3.0-or-later.
local Hub = TiboHub

local P = { key = "Syndicator", name = "Syndicator" }

local PLACES = { bags = true, bank = true, mail = true, auctions = true, equipped = true }
local EVENTS = { "BagCacheUpdate", "MailCacheUpdate", "EquippedCacheUpdate", "AuctionsCacheUpdate",
    "CharacterDeleted" }
local OWNER = "TiboHub.Inventory" -- its registry's owner for our callbacks

function P.Api()
    local api = type(Syndicator) == "table" and type(Syndicator.API) == "table" and Syndicator.API
    if not api or type(api.GetInventoryInfoByItemID) ~= "function" or type(api.IsReady) ~= "function"
        or type(api.GetCurrentCharacter) ~= "function" then
        return nil
    end
    return api
end

local heardReady = false

local function Ready(api)
    if heardReady then return true end
    local ok, ready = pcall(api.IsReady)
    return ok and ready == true
end

function P.Loading()
    local api = P.Api()
    return api ~= nil and not Ready(api)
end

-- A row's name as its first name and surname (nil without one).
local function Split(character)
    local consts = type(Constants) == "table" and Constants.CharacterNameSeparatorConsts
    local separator = type(consts) == "table" and consts.CHARACTERNAME_SURNAME_SEPARATOR
    if type(separator) == "string" and separator ~= "" then
        local at = character:find(separator, 1, true)
        if at then return character:sub(1, at - 1), character:sub(at + #separator) end
    end
    local first, surname = character:match("^(%S+)%s+(.-)%s*$")
    if first then return first, surname end
    return character, nil
end

function P.Count(itemID, need)
    local api = P.Api()
    if not Ready(api) then return nil, "loading" end
    local ok, info = pcall(api.GetInventoryInfoByItemID, itemID, need.realm == true, need.faction == true)
    if not ok then return nil, "failed" end
    if type(info) ~= "table" then return nil, "loading" end
    local okMe, me = pcall(api.GetCurrentCharacter)
    me = okMe and type(me) == "string" and me or nil
    local out = {}
    for _, row in ipairs(type(info.characters) == "table" and info.characters or {}) do
        if type(row) == "table" and type(row.character) == "string" and row.character ~= "" then
            local realm = type(row.realmNormalized) == "string" and row.realmNormalized or ""
            local first, surname = Split(row.character)
            out[#out + 1] = { key = Hub.Inventory.Key(first, surname, realm),
                name = surname and surname ~= "" and first .. " " .. surname or first,
                me = me ~= nil and row.character .. (realm ~= "" and "-" .. realm or "") == me,
                bags = row.bags, bank = row.bank, mail = row.mail, auctions = row.auctions,
                equipped = row.equipped }
        end
    end
    return out, PLACES
end

-- OnChange ----------------------------------------------------------------

local callbacks, listening = {}, false -- callbacks: owner -> func

local function Fire()
    local owners = {}
    for owner in pairs(callbacks) do owners[#owners + 1] = owner end
    table.sort(owners)
    for _, owner in ipairs(owners) do
        local ok, err = pcall(callbacks[owner])
        if not ok and geterrorhandler then geterrorhandler()(err) end
    end
end

function P.OnChange(owner, func)
    if type(owner) ~= "string" or type(func) ~= "function" then return false end
    if not listening then
        local registry = Syndicator.CallbackRegistry
        if not (type(registry) == "table" and type(registry.RegisterCallback) == "function") then return false end
        local ok = pcall(registry.RegisterCallback, registry, "Ready", function()
            heardReady = true
            Fire()
        end, OWNER)
        if not ok then return false end
        for _, event in ipairs(EVENTS) do pcall(registry.RegisterCallback, registry, event, Fire, OWNER) end
        listening = true
    end
    callbacks[owner] = func
    return true
end

Hub.Registry.Add("inventory", P)
