-- TiboHub: what every character of the account holds, from an inventory
-- addon (Providers/Syndicator.lua, then Providers/DataStore.lua while that
-- one is not loaded). Every function reads the first loaded provider whole
-- (Live() without a name): one item's counts never come from two addons.
-- A character's key, the same from every provider for one character:
--   where the game has regional unique names (RegionalUniqueNamesEnabled()),
--   "<first name> <surname>" (one space; the first name alone without a
--   surname): such names are unique across the region, so no realm;
--   else "<first name>-<realm>", the realm without spaces or hyphens
--   (GetNormalizedRealmName's form): a first name is unique on its realm.
--   The addons store the realm differently (Syndicator its ruleset under
--   regional names, DataStore GetRealmName()), so neither realm is in the
--   first form. Which form applies on Forever: not tested in game.
-- "This character" is told by the provider (its own key for the character
-- logged in): `me` in an entry. "Same realm" and "same faction" are
-- need.realm and need.faction, told by the provider: Syndicator by its
-- connected realms (its ruleset under regional names) and its record of
-- each character's faction, DataStore by the realm in its key and its
-- Characters module's faction. A provider that can't tell a faction or a
-- realm answers nil, "faction" or "realm" rather than guess.
-- An entry of Count:
--   { key, name ("<first name> <surname>", or the first name alone as the
--     addon has it), me (true for this character), bags, bank, mail,
--     auctions, equipped }
-- A place the provider doesn't count is nil (Count's `places` says which it
-- counts):
--   bags      the bags carried, the reagent bag and keyring included
--   bank      the bank, as of its last visit
--   mail      the mailbox, as of its last visit
--   auctions  the character's own auctions
--   equipped  what it wears
-- Guild banks are left out: they aren't a character's.
-- A provider has Count(itemID, need), answering its entries (any order, any
-- zeros) and its places, or nil and why; OnChange(owner, func); and calls
-- the addon's API under pcall (its file says how).
-- Not tested in game.
-- License: GPL-3.0-or-later.
local Hub = TiboHub

local Inventory = {}
Hub.Inventory = Inventory

-- (also Inventory.Status(need), Inventory.Ok(need), Inventory.Version(),
-- Inventory.Statuses(need), Inventory.Provider(name): Registry.Surface)
local Live = Hub.Registry.Surface("inventory", Inventory, { whole = true, own = { "Key" } })

local PLACES = { "bags", "bank", "mail", "auctions", "equipped" }

-- How many of item `itemID` the account's characters hold: the total, the
-- entries of the characters that hold some (see above), by key, and the
-- places counted ({ [place] = true }). The total and an entry's holding are
-- over those places. `need` (optional): { realm = true } only characters on
-- this character's realm, { faction = true } only those of its faction.
-- Else nil and why: "unavailable" (no provider loaded), "loading" (its data
-- not there yet: before login), "invalid" (not an item ID), "faction" or
-- "realm" (it can't tell the characters' factions or realms), "failed" (its
-- addon raised).
function Inventory.Count(itemID, need)
    local p = Live()
    if not p then return nil, "unavailable" end
    if type(itemID) ~= "number" or itemID < 1 or itemID % 1 ~= 0 then return nil, "invalid" end
    local entries, places = p.Count(itemID, type(need) == "table" and need or {})
    if type(entries) ~= "table" then return nil, places end
    local counted, total, out = {}, 0, {}
    for _, place in ipairs(PLACES) do counted[place] = places and places[place] and true or nil end
    for _, entry in ipairs(entries) do
        local held = 0
        for place in pairs(counted) do
            local n = tonumber(entry[place]) or 0
            entry[place] = n
            held = held + n
        end
        for _, place in ipairs(PLACES) do
            if not counted[place] then entry[place] = nil end
        end
        if held > 0 and entry.key then
            total = total + held
            out[#out + 1] = entry
        end
    end
    table.sort(out, function(a, b) return a.key < b.key end)
    return total, out, counted
end

-- Calls `func()` when the provider's counts change, and once when its data
-- becomes ready. `owner`: the calling addon's name; one func per owner, a
-- later one in its place. Answers whether it will: false while no provider
-- is loaded or it has no such signal. An error in func goes to the game's
-- error handler.
function Inventory.OnChange(owner, func)
    local p = Live()
    if not (p and p.OnChange) then return false end
    return p.OnChange(owner, func) and true or false
end

-- The key of a character (see above) named `first`, with surname `surname`
-- (nil or "" for none), on realm `realm` as its addon stores it; nil
-- without a first name. For providers, and for a caller that has a name.
function Inventory.Key(first, surname, realm)
    if type(first) ~= "string" or first == "" then return nil end
    local Regional = RegionalUniqueNamesEnabled
    local ok, regional = pcall(function() return Regional and Regional() end)
    if ok and regional then
        return type(surname) == "string" and surname ~= "" and first .. " " .. surname or first
    end
    return first .. "-" .. (type(realm) == "string" and (realm:gsub("[%s%-]", "")) or "")
end
