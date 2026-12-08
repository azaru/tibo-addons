local addonName, ns = ...

-- Where items come from, read at run time from other addons' public data,
-- each through an adapter:
--   * the item catalog, quest rewards and vendors: ns.Catalog,
--     ns.QuestSource, ns.VendorSource (TiboHub.Items, .Quests,
--     .Vendors; Data.lua);
--   * boss loot and dungeon quest rewards: ns.DungeonSource
--     (TiboHub.Dungeons; Data.lua);
--   * crafted gear, and where its recipes' patterns come from:
--     TiboHub.Crafting;
--   * what the auction house scans saw: TiboHub.Prices.
-- Each is used if it is there (Sources.Addons says which are).
-- Nothing is copied into this addon. Which kinds count, and from what level,
-- is the player's choice (Core.lua: ns.db).

local Sources = {}
ns.Sources = Sources

local L = ns.L
local Data = TiboHub
local Crafting, Prices = Data.Crafting, Data.Prices
local Catalog, QuestSource, VendorSource, DungeonSource = ns.Catalog, ns.QuestSource, ns.VendorSource, ns.DungeonSource

---------------------------------------------------------------- the addons it reads

-- None is a hard dependency: the addon loads without them and says what is
-- missing (the window, and the settings' Addons section). The scores are the
-- one it can't do without; of the other three it uses those there are.
-- Each is a TiboHub surface (with what this addon needs of it) or a
-- surface's registered `provider`; their names, states and
-- versions are TiboHub.Registry's. `gives` and `without` are only
-- shown, in the player's language.
local ADDONS = {
    { key = "bis", surface = Data.Scores, need = { minVersion = 4 }, required = true,
        gives = L["item scores, specs and stat weights"], without = L["there is no route at all"] },
    { key = "questie", provider = Catalog.provider,
        gives = L["quest rewards and vendor gear"],
        without = L["no open-world quests and no vendors are planned"] },
    { key = "journal", provider = DungeonSource.provider,
        gives = L["dungeon loot, dungeon quests and the list of dungeons"], without = L["no dungeon loot is planned"] },
    { key = "skillup", surface = Crafting,
        gives = L["crafted gear and profession quests"], without = L["no crafted gear is planned"] },
    -- (only wanted while the auction house is a source, its prices show, or
    -- recipes to learn count patterns seen there)
    { key = "auctionator", surface = Prices,
        gives = L["the prices its scans saw at the auction house"],
        without = L["nothing is planned from the auction house and no pattern counts as sold there"],
        wanted = function()
            local db = ns.db
            return db and (db.auction or db.auctionHint
                or (db.crafting and db.craftBy == "known" and db.craftLearnable and db.craftObtainable)) or false
        end },
}

local function Status(a)
    if a.surface then return a.surface.Status(a.need) end
    return Data.Registry.Status(a.provider)
end

-- An addon's state in words, after its name, in the player's language.
Sources.STATE = { ok = L["is enabled"], old = L["is too old a version: update it"],
    disabled = L["is installed but not enabled"], absent = L["is not installed"] }

-- Whether addon `key` ("bis", "questie", "journal", "skillup", "auctionator") is there to read.
function Sources.Has(key)
    for _, a in ipairs(ADDONS) do
        if a.key == key then
            if a.surface then return a.surface.Ok(a.need) end
            return Data.Registry.Ok(a.provider)
        end
    end
    return false
end

-- The addons this one reads, each { key, name, folder, required, gives,
-- without, state, version, missing }; state: "ok", "old" (there, but too old
-- a version), "disabled" (installed, not loaded) or "absent"; missing: not
-- "ok" and wanted (the price addon isn't while no setting uses it).
function Sources.Addons()
    local out = {}
    for i, a in ipairs(ADDONS) do
        local s = Status(a)
        local state = s.state
        out[i] = { key = a.key, name = s.name, folder = s.key, required = a.required, gives = a.gives,
            without = a.without, state = state, version = s.version,
            missing = state ~= "ok" and (not a.wanted or a.wanted()) }
    end
    return out
end

local band = bit.band
local Info = (C_Item and C_Item.GetItemInfo) or GetItemInfo

---------------------------------------------------------------- dungeons

local Journal = DungeonSource.Journal

-- The dungeons, lowest first: { { name, from, level } }.
function Sources.DungeonList()
    return Journal().list
end

local TRASH = DungeonSource.TRASH -- (a dungeon's ordinary enemies, as a boss)

---------------------------------------------------------------- crafting

-- Crafted items: item ID -> { { recipe, skillLine, skill, source, recipeItem } };
-- nil until the crafting addon has loaded its data (without the addon: {}).
-- source: where the recipe is learned ("trainer" or "item"); recipeItem: the
-- item ID of its pattern, with "item".
local crafted
local function Crafted()
    if crafted then return crafted end
    if not Crafting.Ok() then
        crafted = {}
        return crafted
    end
    local recipes, why = Crafting.Recipes()
    if not recipes then
        if why == "none" then crafted = {} end
        return crafted
    end
    crafted = {}
    for _, recipe in ipairs(recipes) do
        local details = Crafting.Recipe(recipe)
        local id = details and details.output and details.output.itemID
        if id then
            local need = Crafting.RecipeRequirement(recipe)
            crafted[id] = crafted[id] or {}
            table.insert(crafted[id], { recipe = recipe, skillLine = details.skillLineID, skill = need and need.skill,
                source = need and need.source, recipeItem = need and need.recipeItem })
        end
    end
    return crafted
end

-- Whether every source kind's data is in (false: ask again later).
function Sources.Ready()
    return Crafted() ~= nil
end

-- The player's own professions: skill line ID -> name. Empty when unknown.
local function MyProfessions()
    local mine = {}
    for _, p in ipairs(Crafting.Professions({ steps = 1, recipes = 1 }) or {}) do
        if p.skillLineID then mine[p.skillLineID] = p.name or true end
    end
    return mine
end

-- Whether character key `key` (the crafting addon's) is this character's.
-- The crafting surface doesn't give this character's key, so it is matched
-- by name: what comes before the first "-" is "Name" or "Name Surname"
-- (SkillUp Forever's keys, ForeverCore's Core/Character.lua). One
-- character's saved data holds both shapes, so the surname isn't asked of
-- UnitName. A character of the same name on another realm or server, or
-- with another surname, matches too. Not tested in game.
local function IsMe(key)
    local name = UnitName("player")
    local who = key:match("^[^-]+")
    if not (name and who) then return false end
    return who == name or who:sub(1, #name + 1) == name .. " "
end

-- The first of the account's characters that knows recipe `recipe` now (its
-- key as the crafting addon records it, when that character opens its
-- profession), or nil. `onlyMe`: this character or nil.
local function KnownBy(recipe, onlyMe)
    for _, key in ipairs(Crafting.Characters() or {}) do
        if (not onlyMe or IsMe(key)) and Crafting.Knows(key, recipe) then return key end
    end
end

-- Notes this character's profession skills in `db.professions` (character
-- name -> { [skill line ID] = skill }), as the crafting addon gives them: the
-- other characters' are whatever was noted when they last played.
function Sources.RecordProfessions(db)
    local list = Crafting.Professions({ steps = 1, recipes = 1 })
    if not list then return end
    local skills = {}
    for _, p in ipairs(list) do
        if p.skillLineID and tonumber(p.rank) then skills[p.skillLineID] = tonumber(p.rank) end
    end
    db.professions = type(db.professions) == "table" and db.professions or {}
    db.professions[UnitName("player")] = skills
end

-- The first character (db.professions) with the profession of crafted entry
-- `c` whose skill is high enough to learn its recipe, or within
-- db.craftSkillAhead points of it; nil when none is. `onlyMe`: this
-- character or nil.
local function LearnableBy(c, db, onlyMe)
    if not c.skill then return nil end
    local me = onlyMe and UnitName("player")
    for name, skills in pairs(type(db.professions) == "table" and db.professions or {}) do
        if (not me or name == me) and skills[c.skillLine]
            and skills[c.skillLine] + db.craftSkillAhead >= c.skill then return name end
    end
end

-- Whether this character's profession `skillLine` is at `value` or more (as
-- noted in db.professions; unknown without the crafting addon).
local function HasSkill(db, skillLine, value)
    local mine = type(db.professions) == "table" and db.professions[UnitName("player")]
    return mine and (mine[skillLine] or -1) >= (value or 0) or false
end

-- Whether the character's reputation with faction `faction` is at `value`
-- points or more (0: neutral, 3000: friendly, 9000: honored...).
local function HasReputation(faction, value)
    if not GetFactionInfoByID then return false end
    local _, _, _, _, _, earned = GetFactionInfoByID(faction)
    return earned ~= nil and earned >= (value or 0)
end

---------------------------------------------------------------- quests

local function QuestDone(id)
    local Done = (C_QuestLog and C_QuestLog.IsQuestFlaggedCompleted) or IsQuestFlaggedCompleted
    return Done and Done(id) or false
end

local function MaskAllows(mask, bitValue)
    return not mask or mask == 0 or band(mask, bitValue) ~= 0
end

---------------------------------------------------------------- vendors

-- The data has no vendor kinds; they are told apart by the item and by who
-- sells it (names and titles as the English client gives them):
--   ordinary      common gear sold for money (it doesn't bind when picked up)
--   limited       better gear that doesn't bind either: merchants' special
--                 stock, often limited
--   pvp           the PvP halls' officers: gear that asks for a PvP rank
--   battleground  battleground factions' supply officers: their reputation
--   reputation    any other gear that binds when picked up: a faction's
--                 quartermaster, as a rule
local VENDOR_SETTING = { ordinary = "vendorOrdinary", limited = "vendorLimited", pvp = "vendorPvP",
    battleground = "vendorBattleground", reputation = "vendorReputation" }
local PVP_TITLE = { ["Accessories Quartermaster"] = true, ["Officer Accessories Quartermaster"] = true,
    ["Armor Quartermaster"] = true, ["Weapons Quartermaster"] = true }
local PVP_RANK = { "Private", "Corporal", "Sergeant", "Senior Sergeant", "Master Sergeant", "Sergeant Major",
    "First Sergeant", "Knight", "Lieutenant", "Captain", "Stone Guard", "Blood Guard", "Legionnaire", "Centurion", "Brave" }

local function Ranked(name)
    for _, rank in ipairs(PVP_RANK) do
        if name:sub(1, #rank + 1) == rank .. " " then return true end
    end
    return false
end

-- The kind of vendor that sells item `id` to faction `faction` ("A" or "H")
-- and the vendor NPC to name; nil when none sells it to that faction. The
-- third value is true while the game hasn't loaded the item and the kind
-- ("reputation" meanwhile) is only a guess.
function Sources.VendorKind(id, faction)
    local first, kind, at
    for _, npc in ipairs(VendorSource.Sellers(id) or {}) do
        local friendly = VendorSource.Friendly(npc)
        if not friendly or friendly:find(faction, 1, true) then
            first = first or npc
            local title = VendorSource.Title(npc) or ""
            local found = title:find("Supply Officer", 1, true) and "battleground"
                or (PVP_TITLE[title] or Ranked(VendorSource.Name(npc) or "")) and "pvp" or nil
            if found and not kind then kind, at = found, npc end
        end
    end
    if not first then return nil end
    local _, _, quality, _, _, _, _, _, _, _, _, _, _, bind = Info(id)
    if bind and bind ~= 1 then return (quality or 0) <= 1 and "ordinary" or "limited", first end
    if kind then return kind, at end
    return "reputation", first, bind == nil
end

---------------------------------------------------------------- auction house

-- What the price addon's scans last saw of item `id` at the auction house: its
-- lowest price (copper) and how many days ago; nil when it never saw it, or
-- not in the last three weeks (no age is kept past that). Not live:
-- it is as fresh as the player's last scan. Under a plain item ID the addon
-- keeps the cheapest of the item's "of the ..." variants.
function Sources.Auction(id)
    if not Sources.Has("auctionator") then return end
    local price = Prices.Price(addonName, id)
    local age = price and Prices.Age(addonName, id)
    if age then return price, age end
end

-- How many days ago the newest sighting in the prices is: the day
-- of the player's last scan (Sources.AuctionIds finds it; nil before).
local lastScan

-- Whether a sighting `age` days old is recent enough for settings `db`: the
-- last scan's day only, or a number of days.
local function Recent(age, db)
    if db.auctionLastScan then return age == lastScan end
    return age <= db.auctionMaxAge
end

-- Whether a sighting (`price`, `age`) passes settings `db`: how old (Recent)
-- and how dear (gold; 0: any price).
local function Passes(price, age, db)
    if db.auctionMaxPrice > 0 and price > db.auctionMaxPrice * 10000 then return false end
    return Recent(age, db)
end

-- Sources.Auction, if it passes settings `db`.
local function Auctioned(id, db)
    local price, age = Sources.Auction(id)
    if price and Passes(price, age, db) then return price, age end
end

-- An item with a random suffix ("... of the Bear") is another item for its
-- stats, and the price addon keeps each suffix's price apart, but by item ID
-- it answers with the cheapest of any suffix. So the suffixes seen are read
-- apart (TiboHub.Prices.Variants). Without them (a price addon that
-- doesn't keep them that way) there are no variants, and such an item counts
-- as its plain self.
--   variants[item ID] = { { suffix (bonus ID), price, age } }, seen in the last three weeks
local variants = {}

local function ReadVariants(tick)
    local found, counts = Prices.Variants(tick)
    variants = found
    return counts
end

-- The random suffixes of item `id` seen at the auction house (as last read
-- by Sources.AuctionIds): { { suffix, price, age } }, or nil for none.
function Sources.AuctionVariants(id)
    return variants[id]
end

-- The item string of item `id` with random suffix `suffix` (a bonus ID):
-- what the game's item functions take for it.
function Sources.ItemString(id, suffix)
    return Prices.ItemString(id, suffix)
end

-- Of item IDs `ids`, those the auction house is a source for under `db`
-- (a list), how many of `ids` had a price at all, how many days ago the last
-- scan was (the newest sighting among `ids`: pass every ID known), and what
-- was read of random suffixes ({ items, variants, unreadable }).
-- Never cached: the prices change with every scan. `tick` is called after
-- each ID.
function Sources.AuctionIds(ids, db, tick)
    local counts = ReadVariants(tick)
    local seen, newest = {}, nil
    for _, id in ipairs(ids) do
        tick()
        local _, age = Sources.Auction(id)
        if age then
            seen[#seen + 1] = id
            newest = math.min(newest or age, age)
        end
    end
    lastScan = newest
    local out = {}
    -- (an item with suffixes: its plain price is its cheapest suffix's, so this never leaves one out)
    for _, id in ipairs(seen) do
        if Auctioned(id, db) then out[#out + 1] = id end
    end
    return out, #seen, newest, counts
end

---------------------------------------------------------------- recipes to learn

-- Where a recipe's pattern comes from, as far as it matters here: recipe ->
-- { item (its item ID), vendor (true: a vendor this character's faction can
-- use sells it) }, or false when the crafting addon has no answer. Read once
-- a session; not kept while the crafting addon is still reading it (it starts
-- on the first ask): the next run asks again.
local patterns = {}
local patternsWaiting = false -- a pattern was still being read since the last PatternsWaiting

-- (the crafting addon's RecipeSources: an older version lacks it. Not tested in game)
local function Pattern(recipe)
    if patterns[recipe] ~= nil then return patterns[recipe] or nil end
    if not Crafting.Supports("RecipeSources") then return nil end
    local ok, where, why = pcall(Crafting.RecipeSources, recipe)
    if ok and why == "loading" then patternsWaiting = true end
    if not ok or why == "loading" then return nil end
    local p = false
    if type(where) == "table" then
        p = { item = where.itemID, vendor = false }
        for _, v in ipairs(type(where.vendors) == "table" and where.vendors or {}) do
            if v.usable ~= false then p.vendor = true end
        end
    end
    patterns[recipe] = p
    return p or nil
end

-- Whether a recipe's pattern was still being read by the crafting addon
-- since the last call (so a later run may count it); clears the flag.
function Sources.PatternsWaiting()
    local waiting = patternsWaiting
    patternsWaiting = false
    return waiting
end

-- Whether pattern item `item` was seen at the auction house as recently as
-- settings `db` ask, at any price.
local function Seen(item, db)
    if not item then return false end
    local price, age = Sources.Auction(item)
    return price ~= nil and Recent(age, db)
end

-- Whether crafted entry `c`'s recipe can be had now (always, with
-- db.craftObtainable off): a trainer teaches it, a vendor this character's
-- faction can use sells its pattern, or the auction house had the pattern.
-- Patterns that only drop or come from quests don't count.
local function Obtainable(c, db)
    if not db.craftObtainable or c.source == "trainer" or Seen(c.recipeItem, db) then return true end
    local p = Pattern(c.recipe)
    return p and (p.vendor or (p.item ~= c.recipeItem and Seen(p.item, db))) or false
end

---------------------------------------------------------------- bags and bank

-- The links of what is in containers `bags`.
local function Links(bags)
    local C, out = C_Container, {}
    if not (C and C.GetContainerNumSlots and C.GetContainerItemLink) then return out end
    for _, bag in ipairs(bags) do
        for slot = 1, C.GetContainerNumSlots(bag) or 0 do
            local link = C.GetContainerItemLink(bag, slot)
            if link then out[#out + 1] = link end
        end
    end
    return out
end

-- The links of every item in the player's bags.
function Sources.BagLinks()
    local bags = {}
    for bag = 0, NUM_TOTAL_EQUIPPED_BAG_SLOTS or NUM_BAG_SLOTS or 4 do bags[#bags + 1] = bag end
    return Links(bags)
end

-- The links of every item in the player's bank: the game only tells while
-- the bank is open (the caller keeps them for later).
function Sources.BankLinks()
    local index, bags, seen = Enum and Enum.BagIndex or {}, {}, {}
    local function Add(bag)
        if bag and not seen[bag] then seen[bag], bags[#bags + 1] = true, bag end
    end
    Add(index.Bank or BANK_CONTAINER or -1)
    for name, bag in pairs(index) do
        if type(name) == "string" and name:find("^CharacterBankTab_") then Add(bag) end
    end
    local first = (NUM_TOTAL_EQUIPPED_BAG_SLOTS or NUM_BAG_SLOTS or 4) + 1
    for bag = first, first + (NUM_BANKBAGSLOTS or 0) - 1 do Add(bag) end
    return Links(bags)
end

---------------------------------------------------------------- answers

-- Whether item `id` has any source at all, whatever the settings.
function Sources.Any(id)
    local j = Journal()
    if j.loot[id] or j.quests[id] or (Crafted() or {})[id] then return true end
    local quests, vendors = QuestSource.Rewarding(id), VendorSource.Sellers(id)
    return (quests and quests[1] ~= nil) or (vendors and vendors[1] ~= nil) or false
end

-- Every item ID the optional addons know a source for (as a set).
function Sources.ExtraIds()
    local ids, j = {}, Journal()
    for id in pairs(j.loot) do ids[id] = true end
    for id in pairs(j.quests) do ids[id] = true end
    for id in pairs(Crafted() or {}) do ids[id] = true end
    return ids
end

-- What the data says of item `id`'s sources for `player`, whatever the
-- settings: read once a session (the data doesn't change, and reading it is
-- the slow part), so that a changed setting only filters it again.
local raw = {}      -- item ID -> { { type, ... } }
local vendorOf = {} -- item ID -> { kind, npc }, or false for none; once the game has loaded the item

local function Raw(id, player)
    local list = raw[id]
    if list then return list end
    list = {}
    local j = Journal()
    for _, s in ipairs(j.loot[id] or {}) do
        list[#list + 1] = { type = "dungeon", dungeon = s.dungeon, boss = s.boss, from = s.from, bossLevel = s.bossLevel }
    end
    for _, c in ipairs((Crafted() or {})[id] or {}) do
        list[#list + 1] = { type = "craft", recipe = c.recipe, skillLine = c.skillLine, skill = c.skill,
            source = c.source, recipeItem = c.recipeItem }
    end
    local seen = {}
    for _, quest in ipairs(QuestSource.Rewarding(id) or {}) do
        seen[quest] = true
        local q = QuestSource.Get(quest)
        if q and MaskAllows(q.races, player.raceMask)
            and MaskAllows(q.classes, player.classMask) and QuestSource.OpenTo(quest, player.faction) then
            list[#list + 1] = { type = "quest", quest = quest, name = q.name, dungeon = j.questDungeon[quest],
                requires = q.requires, questLevel = q.questLevel, skill = q.skill, rep = q.rep,
                class = q.classes and q.classes ~= 0 or nil,
                repeatable = q.repeatable or nil,
                raid = q.raid or nil }
        end
    end
    -- (dungeon quests the quest source doesn't list)
    for _, q in ipairs(j.quests[id] or {}) do
        if not seen[q.quest] and (not q.faction or q.faction == player.faction) then
            list[#list + 1] = { type = "quest", quest = q.quest, name = q.name, dungeon = q.dungeon,
                requires = q.requires, questLevel = q.level }
        end
    end
    if Crafted() then raw[id] = list end -- (not kept while the crafting addon's data isn't in)
    return list
end

-- Forgets what was read (for /tgr reset).
function Sources.Forget()
    raw, vendorOf, patterns = {}, {}, {}
end

-- The ways `player` ({ faction = "A"|"H", raceMask, classMask }) can still get
-- item `id` under settings `db`, each with the level it can be had and worn
-- from (`reqLevel`: the item's own):
--   { type = "quest"|"vendor"|"dungeon"|"craft"|"auction", level, quest, name, ... }
-- (auction: price in copper, age in days; an item seen with random suffixes
-- has a source per suffix instead, each with `suffix`: another item for its
-- score, which is the caller's to work out).
-- A crafted item that binds when picked up is only this character's craft.
-- A recipe to learn counts only if it can be had now (Obtainable).
-- Also returns true when a vendor's or a craft's answer waits for the game to
-- load the item.
function Sources.Of(id, reqLevel, player, db)
    local out, loading, off = {}, false, db.dungeonsOff
    local crafted, mine = false, nil
    for _, r in ipairs(Raw(id, player)) do
        if r.type == "dungeon" then
            if db.dungeons and not off[r.dungeon] and (db.trash or r.boss ~= TRASH) then
                local level = r.bossLevel and math.max(r.from, r.bossLevel - db.dungeonBelow) or r.from
                out[#out + 1] = { type = "dungeon", level = math.max(reqLevel, level), dungeon = r.dungeon, boss = r.boss }
            end
        elseif r.type == "craft" then
            if db.crafting and not crafted then
                -- (an item that binds when picked up is only worn by its crafter and
                -- is never at the auction house: only this character's craft counts.
                -- Also while the game hasn't loaded it (bind nil). Not tested in game)
                local bind = db.craftBy ~= "mine" and select(14, Info(id))
                local onlyMe = bind == 1 or bind == nil
                local by, learn
                if db.craftBy == "known" then
                    by = KnownBy(r.recipe, onlyMe)
                    if not by and db.craftLearnable then
                        by = LearnableBy(r, db, onlyMe)
                        if by and not Obtainable(r, db) then by = nil end
                        learn = by ~= nil
                    end
                elseif db.craftBy == "mine" or onlyMe then
                    mine = mine or MyProfessions()
                end
                if bind == nil and not ((db.craftBy == "known" and by) or (mine and mine[r.skillLine]))
                    and (db.craftBy == "anyone" or KnownBy(r.recipe)
                        or (db.craftLearnable and LearnableBy(r, db) and Obtainable(r, db))) then
                    -- (another character makes it, unless it binds when picked up: ask again once it has loaded)
                    loading = true
                end
                if (db.craftBy == "known" and by) or (mine and mine[r.skillLine])
                    or (db.craftBy == "anyone" and not onlyMe) then
                    crafted = true
                    out[#out + 1] = { type = "craft", level = reqLevel, recipe = r.recipe, skill = r.skill, by = by,
                        learn = learn, -- (the recipe isn't known yet: its skill is there to learn it)
                        profession = mine and type(mine[r.skillLine]) == "string" and mine[r.skillLine] or nil }
                end
            end
        elseif db.quests and not QuestDone(r.quest) and (r.dungeon or db.worldQuests)
            and not (r.dungeon and (not db.dungeonQuests or off[r.dungeon])) then
            local needsRep = r.rep and not HasReputation(r.rep[1], r.rep[2]) or false
            if not (r.skill and not (db.questProfession and HasSkill(db, r.skill[1], r.skill[2])))
                and not (needsRep and db.questRep ~= "always") and not (r.rep and db.questRep == "never")
                and (db.questClass or not r.class) and (db.questRepeatable or not r.repeatable)
                and (db.questRaid or not r.raid) then
                out[#out + 1] = { type = "quest", level = math.max(reqLevel, r.requires, r.questLevel - db.questBelow),
                    quest = r.quest, name = r.name, dungeon = r.dungeon,
                    reputation = needsRep or nil } -- (a reputation you don't have yet)
            end
        end
    end
    if db.vendors then
        local kind, npc, unsure
        local known = vendorOf[id]
        if known == nil then
            kind, npc, unsure = Sources.VendorKind(id, player.faction)
            if not unsure then vendorOf[id] = kind and { kind, npc } or false end
        elseif known then
            kind, npc = known[1], known[2]
        end
        -- (an item the game hasn't loaded: its kind may still change)
        loading = loading
            or (unsure and not (db.vendorReputation == db.vendorOrdinary and db.vendorOrdinary == db.vendorLimited))
            or false
        if kind and db[VENDOR_SETTING[kind]] then
            local zone = VendorSource.Zone(npc)
            out[#out + 1] = { type = "vendor", level = reqLevel, name = VendorSource.Name(npc), kind = kind,
                title = VendorSource.Title(npc) or nil,
                zone = zone and C_Map and C_Map.GetAreaInfo and C_Map.GetAreaInfo(zone) or nil }
        end
    end
    if db.auction and not (db.auctionOnlyAlone and Sources.Any(id)) then
        -- (the cap per level: by the level the item asks for)
        local cap = db.auctionPerLevel > 0 and db.auctionPerLevel * 10000 * math.max(reqLevel, 1) or math.huge
        if variants[id] then
            for _, v in ipairs(variants[id]) do
                if Passes(v.price, v.age, db) and v.price <= cap then
                    out[#out + 1] = { type = "auction", level = reqLevel, price = v.price, age = v.age,
                        minLast = db.auctionMinLast, suffix = v.suffix }
                end
            end
        else
            local price, age = Auctioned(id, db)
            if price and price <= cap then
                out[#out + 1] = { type = "auction", level = reqLevel, price = price, age = age, minLast = db.auctionMinLast }
            end
        end
    end
    return out, loading
end

-- How many items each optional addon gave a source for (the debug dump's).
function Sources.Counts()
    local n = { loot = 0, dungeonQuests = 0, crafted = 0 }
    local j = Journal()
    for _ in pairs(j.loot) do n.loot = n.loot + 1 end
    for _ in pairs(j.quests) do n.dungeonQuests = n.dungeonQuests + 1 end
    for _ in pairs(Crafted() or {}) do n.crafted = n.crafted + 1 end
    return n
end
