-- TiboHub: DataStore as a provider of Inventory (Inventory.lua), below
-- Syndicator (priority -1): it answers Count and OnChange, the functions
-- that provider has too, so it is read whole, only while Syndicator is not
-- loaded. Its modules (DataStore_Containers, _Mails, _Auctions, _Inventory,
-- _Characters) are one addon family, each optional: a place is counted only
-- while the module that has it is loaded. Read from the global DataStore,
-- version 2026.10.14 for 16001, which has no API version (ApiVersion: none):
--   A module's method is not a field: DataStore's metatable finds it by
--   name, nil while its module isn't loaded, and turns a character key into
--   that module's record of it (nil for a key it lacks). Every one is
--   called as DataStore:Method(key, ...), under pcall.
--   Characters: IterateCharacters(callback(key)), keys
--   "<account>.<GetRealmName()>.<name>", the name "<first> <last>" where
--   UnitName gives a surname (AddonFactory:GetPlayerName); only its own
--   account ("Default", ThisAccount) is listed: an imported account's
--   characters aren't the player's to mail. This character is ThisCharKey;
--   same realm, the realm in the key against ThisRealm, but not where the
--   game has regional unique names or ThisRealm is empty (GetRealmName() may
--   be, there): its realm is no ruleset, so nil, "realm"; same faction,
--   GetCharacterFaction(key) (DataStore_Characters, from the race; without
--   that module, or when it fails for a character, nil, "faction").
--   bags      GetContainerItemCount(key, id): its first answer (bags 0 to 4,
--             the keyring) and third (bag 5, the reagent bag on Forever as
--             on retail: Syndicator counts it with the bags there too)
--   mail      GetMailItemCount(key, id), with mail the account's other
--             characters sent it until its mailbox is read again
--   auctions  GetAuctionHouseItemCount(key, id)
--   equipped  GetInventoryItemCount(key, id)
--   bank      not counted. On 16001 DataStore takes its old-bank path (the
--             28 main slots, and NUM_BANKBAGSLOTS bags from 6 on), while
--             Syndicator reads Forever's bank as character bank tabs: which
--             of the two is right is not seen, and a bank count missing the
--             tabs would be wrong, not short. To add once seen in game.
--   OnChange  AddonFactory:ListenToEvent for DATASTORE_CONTAINER_UPDATED,
--             _MAILBOX_UPDATED, _AUCTIONS_UPDATED, _INVENTORY_SLOT_UPDATED.
--             AddonFactory calls its listeners without pcall, inside
--             DataStore's own scans: ours are guarded.
-- Its data is there from its load on (its ThisCharID, set when it loads; no
-- signal needed): this character's bags as of its last logout until it
-- scans them, 3 seconds after login.
-- Licence "All Rights Reserved unless otherwise explicitly stated": only
-- called at run time, nothing copied.
-- Not tested in game: read in DataStore's code (its GitHub head of
-- 2026-12-21), not installed here.
-- License: GPL-3.0-or-later.
local Hub = TiboHub

local P = { key = "DataStore", name = "DataStore", priority = -1 }

local EVENTS = { "DATASTORE_CONTAINER_UPDATED", "DATASTORE_MAILBOX_UPDATED", "DATASTORE_AUCTIONS_UPDATED",
    "DATASTORE_INVENTORY_SLOT_UPDATED" }
local SCOPE = "TiboHub.Inventory" -- AddonFactory's scope for our listeners

function P.Api()
    if type(DataStore) ~= "table" or type(rawget(DataStore, "IterateCharacters")) ~= "function" then return nil end
    return DataStore
end

-- Method `name` of a loaded module, or nil.
local function Method(name)
    local ok, method = pcall(function() return DataStore[name] end)
    return ok and type(method) == "function" and method or nil
end

local function Number(n) return tonumber(n) or 0 end

function P.Loading()
    local ds = P.Api()
    return ds ~= nil and (rawget(ds, "ThisCharID") == nil or type(rawget(ds, "ThisCharKey")) ~= "string")
end

function P.Count(itemID, need)
    local ds = DataStore
    local me, account, myRealm = rawget(ds, "ThisCharKey"), rawget(ds, "ThisAccount"), rawget(ds, "ThisRealm")
    if rawget(ds, "ThisCharID") == nil or type(me) ~= "string" then return nil, "loading" end
    if need.realm then
        -- Its realm is GetRealmName()'s, which may be empty under regional
        -- names, and is not the ruleset that holds such characters together.
        local ok, regional = pcall(function() return RegionalUniqueNamesEnabled and RegionalUniqueNamesEnabled() end)
        if (ok and regional) or type(myRealm) ~= "string" or myRealm == "" then return nil, "realm" end
    end
    local Faction = need.faction and Method("GetCharacterFaction")
    if need.faction and not Faction then return nil, "faction" end
    local myFaction = UnitFactionGroup and UnitFactionGroup("player")
    local Containers, Mail, Auctions, Worn = Method("GetContainerItemCount"), Method("GetMailItemCount"),
        Method("GetAuctionHouseItemCount"), Method("GetInventoryItemCount")
    local keys = {}
    if not pcall(ds.IterateCharacters, ds, function(key) keys[#keys + 1] = key end) then return nil, "failed" end
    local out = {}
    for _, key in ipairs(keys) do
        local keyAccount, realm, name
        if type(key) == "string" then keyAccount, realm, name = key:match("^([^.]*)%.([^.]*)%.(.+)$") end
        local keep = keyAccount and keyAccount == account and (not need.realm or realm == myRealm)
        if keep and need.faction and key ~= me then
            local ok, faction = pcall(Faction, ds, key)
            if not ok or type(faction) ~= "string" or faction == "" then return nil, "faction" end
            keep = faction == myFaction
        end
        if keep then
            local first, surname = name:match("^(%S+)%s+(.-)%s*$")
            first = first or name
            local entry = { key = Hub.Inventory.Key(first, surname, realm), name = name, me = key == me }
            if Containers then
                local ok, bags, _, reagentBag = pcall(Containers, ds, key, itemID)
                if not ok then return nil, "failed" end
                entry.bags = Number(bags) + Number(reagentBag)
            end
            for place, Read in pairs({ mail = Mail, auctions = Auctions, equipped = Worn }) do
                local ok, count = pcall(Read, ds, key, itemID)
                if not ok then return nil, "failed" end
                entry[place] = Number(count)
            end
            out[#out + 1] = entry
        end
    end
    return out, { bags = Containers and true or nil, mail = Mail and true or nil,
        auctions = Auctions and true or nil, equipped = Worn and true or nil }
end

-- OnChange ----------------------------------------------------------------

local callbacks, listening = {}, false -- callbacks: owner -> func

-- AddonFactory's listeners get the event's name and arguments: not passed on.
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
        local factory = AddonFactory
        if not (type(factory) == "table" and type(factory.ListenToEvent) == "function") then return false end
        for _, event in ipairs(EVENTS) do
            if pcall(factory.ListenToEvent, factory, SCOPE, event, Fire) then listening = true end
        end
        if not listening then return false end
    end
    callbacks[owner] = func
    return true
end

Hub.Registry.Add("inventory", P)
