local NAME, ns = ...

-- Where items come from, read at run time from other addons' public data:
--   * QuestieDB (ItemDB, QuestDB, NpcDB globals): quest rewards and vendors;
--   * Dungeon Journal (ForeverDungeonJournal_NS): boss loot and dungeon
--     quest rewards;
--   * SkillUp Forever (SkillUpForever.API): crafted gear;
--   * Auctionator (Auctionator.API.v1): what its scans saw at the auction house.
-- Each is used if it is there (Sources.Addons says which are).
-- Nothing is copied into this addon. Which kinds count, and from what level,
-- is the player's choice (Core.lua: ns.db).

local Sources = {}
ns.Sources = Sources

---------------------------------------------------------------- the addons it reads

-- None is a hard dependency: the addon loads without them and says what is
-- missing (the window, and the settings' Addons section). Forever Leveling
-- BiS is the one it can't do without; of the other three it uses those
-- there are.
local ADDONS = {
    { key = "bis", name = "Forever Leveling BiS", folder = "ForeverLevelingBiS", required = true,
        gives = "item scores, specs and stat weights", without = "there is no route at all",
        has = function() return ForeverLevelingBiS_API ~= nil and (ForeverLevelingBiS_API.version or 1) >= 4 end,
        old = function() return ForeverLevelingBiS_API ~= nil end },
    { key = "questie", name = "QuestieDB", folder = "QuestieDB",
        gives = "quest rewards and vendor gear", without = "no open-world quests and no vendors are planned",
        has = function() return ItemDB ~= nil and QuestDB ~= nil and NpcDB ~= nil end },
    { key = "journal", name = "Dungeon Journal", folder = "ForeverDungeonJournal",
        gives = "dungeon loot, dungeon quests and the list of dungeons", without = "no dungeon loot is planned",
        has = function() return type(_G.ForeverDungeonJournal_NS) == "table" end },
    { key = "skillup", name = "SkillUp Forever", folder = "SkillUpForever",
        gives = "crafted gear and profession quests", without = "no crafted gear is planned",
        has = function() return type(SkillUpForever) == "table" and SkillUpForever.API ~= nil end },
    -- (only wanted while the auction house is a source or its prices show)
    { key = "auctionator", name = "Auctionator", folder = "Auctionator",
        gives = "the prices its scans saw at the auction house", without = "nothing is planned from the auction house",
        wanted = function() return ns.db and (ns.db.auction or ns.db.auctionHint) or false end,
        has = function()
            local api = type(Auctionator) == "table" and Auctionator.API and Auctionator.API.v1
            return api and api.GetAuctionPriceByItemID ~= nil and api.GetAuctionAgeByItemID ~= nil or false
        end },
}

-- An addon's state in words, after its name.
Sources.STATE = { ok = "is enabled", old = "is too old a version: update it", disabled = "is installed but not enabled",
    absent = "is not installed" }

-- Whether addon `key` ("bis", "questie", "journal", "skillup", "auctionator") is there to read.
function Sources.Has(key)
    for _, a in ipairs(ADDONS) do
        if a.key == key then return a.has() end
    end
    return false
end

-- The addons this one reads, each { key, name, folder, required, gives,
-- without, state, version, missing }; state: "ok", "old" (there, but too old
-- a version), "disabled" (installed, not loaded) or "absent"; missing: not
-- "ok" and wanted (Auctionator isn't while no setting uses it).
function Sources.Addons()
    local Exists = C_AddOns and C_AddOns.DoesAddOnExist
    local Meta = (C_AddOns and C_AddOns.GetAddOnMetadata) or GetAddOnMetadata
    local out = {}
    for i, a in ipairs(ADDONS) do
        local state = a.has() and "ok" or (a.old and a.old()) and "old"
            or (Exists and Exists(a.folder)) and "disabled" or "absent"
        out[i] = { key = a.key, name = a.name, folder = a.folder, required = a.required, gives = a.gives,
            without = a.without, state = state, version = state ~= "absent" and Meta and Meta(a.folder, "Version") or nil,
            missing = state ~= "ok" and (not a.wanted or a.wanted()) }
    end
    return out
end

local band = bit.band
local Info = (C_Item and C_Item.GetItemInfo) or GetItemInfo

---------------------------------------------------------------- Dungeon Journal

-- Boss loot and dungeon quest rewards by item ID. Empty without the addon.
--   loot[id] = { { dungeon, boss, from (the dungeon's lowest level), bossLevel } }
--   quests[id] = { { quest, name, level, requires, faction ("A", "H" or nil), dungeon } }
--   questDungeon[quest ID] = its dungeon; list = { { name, from, level ("24-32") } }, lowest first
local journal
local function Journal()
    if journal then return journal end
    journal = { loot = {}, quests = {}, questDungeon = {}, list = {} }
    local fdj = _G.ForeverDungeonJournal_NS
    local levels = type(fdj) == "table" and type(fdj.BOSS_LEVELS) == "table" and fdj.BOSS_LEVELS or {}
    for name, d in pairs(type(fdj) == "table" and type(fdj.DB) == "table" and fdj.DB or {}) do
        local from = type(d) == "table" and tonumber(tostring(d.level or ""):match("^(%d+)")) or nil
        if from then journal.list[#journal.list + 1] = { name = name, from = from, level = tostring(d.level) } end
        for _, boss in ipairs(from and type(d.bosses) == "table" and d.bosses or {}) do
            local bossLevel = type(levels[name]) == "table" and tonumber(levels[name][boss.name]) or nil
            for _, loot in ipairs(type(boss.loot) == "table" and boss.loot or {}) do
                local id = type(loot) == "table" and tonumber(loot[1])
                if id then
                    journal.loot[id] = journal.loot[id] or {}
                    table.insert(journal.loot[id], { dungeon = name, boss = boss.name, from = from, bossLevel = bossLevel })
                end
            end
        end
        for _, q in ipairs(from and type(d.quests) == "table" and d.quests or {}) do
            for _, reward in ipairs(type(q.rewardItems) == "table" and q.rewardItems or {}) do
                local id = type(reward) == "table" and tonumber(reward[1])
                if id and tonumber(q.id) then
                    journal.questDungeon[tonumber(q.id)] = name
                    journal.quests[id] = journal.quests[id] or {}
                    table.insert(journal.quests[id], {
                        dungeon = name,
                        quest = tonumber(q.id), name = q.name, level = tonumber(q.level) or from,
                        requires = tonumber(q.requires) or 0,
                        faction = q.faction == "Alliance" and "A" or q.faction == "Horde" and "H" or nil,
                    })
                end
            end
        end
    end
    table.sort(journal.list, function(a, b)
        if a.from ~= b.from then return a.from < b.from end
        return a.name < b.name
    end)
    return journal
end

-- Dungeon Journal's dungeons, lowest first: { { name, from, level } }.
function Sources.DungeonList()
    return Journal().list
end

local TRASH = "Trash Drops" -- (Dungeon Journal's name for a dungeon's ordinary enemies)

---------------------------------------------------------------- SkillUp Forever

-- Crafted items: item ID -> { { recipe, skillLine, skill } }; nil until
-- SkillUp Forever has loaded its data (without the addon: {}).
local crafted
local function Crafted()
    if crafted then return crafted end
    local api = type(SkillUpForever) == "table" and SkillUpForever.API
    if not api then
        crafted = {}
        return crafted
    end
    local recipes, why = api.Recipes()
    if not recipes then
        if why == "none" then crafted = {} end
        return crafted
    end
    crafted = {}
    for _, recipe in ipairs(recipes) do
        local details = api.Recipe(recipe)
        local id = details and details.output and details.output.itemID
        if id then
            local need = api.RecipeRequirement(recipe)
            crafted[id] = crafted[id] or {}
            table.insert(crafted[id], { recipe = recipe, skillLine = details.skillLineID, skill = need and need.skill })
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
    local api = type(SkillUpForever) == "table" and SkillUpForever.API
    for _, p in ipairs(api and api.Professions({ steps = 1, recipes = 1 }) or {}) do
        if p.skillLineID then mine[p.skillLineID] = p.name or true end
    end
    return mine
end

-- The first of the account's characters that knows recipe `recipe` now (its
-- key as SkillUp Forever records it, when that character opens its
-- profession), or nil.
local function KnownBy(recipe)
    local api = type(SkillUpForever) == "table" and SkillUpForever.API
    for _, key in ipairs(api and api.Characters() or {}) do
        if api.Knows(key, recipe) then return key end
    end
end

-- Notes this character's profession skills in `db.professions` (character
-- name -> { [skill line ID] = skill }), as SkillUp Forever gives them: the
-- other characters' are whatever was noted when they last played.
function Sources.RecordProfessions(db)
    local api = type(SkillUpForever) == "table" and SkillUpForever.API
    local list = api and api.Professions({ steps = 1, recipes = 1 })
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
-- db.craftSkillAhead points of it; nil when none is.
local function LearnableBy(c, db)
    if not c.skill then return nil end
    for name, skills in pairs(type(db.professions) == "table" and db.professions or {}) do
        if skills[c.skillLine] and skills[c.skillLine] + db.craftSkillAhead >= c.skill then return name end
    end
end

-- Whether this character's profession `skillLine` is at `value` or more (as
-- noted in db.professions; unknown without SkillUp Forever).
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

---------------------------------------------------------------- QuestieDB

local function QuestDone(id)
    local Done = (C_QuestLog and C_QuestLog.IsQuestFlaggedCompleted) or IsQuestFlaggedCompleted
    return Done and Done(id) or false
end

-- Whether a quest giver of `quest` is friendly to faction `faction` ("A" or
-- "H"); true too when its givers aren't NPCs or their side isn't known.
local function GiverFriendly(quest, faction)
    local starts = QuestDB.startedBy(quest)
    local npcs = type(starts) == "table" and starts[1]
    if type(npcs) ~= "table" or not npcs[1] then return true end
    for _, npc in ipairs(npcs) do
        local friendly = NpcDB.friendlyToFaction(npc)
        if not friendly or friendly:find(faction, 1, true) then return true end
    end
    return false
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
    for _, npc in ipairs(Sources.Has("questie") and ItemDB.Exists(id) and ItemDB.vendors(id) or {}) do
        local friendly = NpcDB.friendlyToFaction(npc)
        if not friendly or friendly:find(faction, 1, true) then
            first = first or npc
            local title = NpcDB.subName and NpcDB.subName(npc) or ""
            local found = title:find("Supply Officer", 1, true) and "battleground"
                or (PVP_TITLE[title] or Ranked(NpcDB.name(npc) or "")) and "pvp" or nil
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

-- What Auctionator's scans last saw of item `id` at the auction house: its
-- lowest price (copper) and how many days ago; nil when it never saw it, or
-- not in the last three weeks (Auctionator gives no age past that). Not live:
-- it is as fresh as the player's last scan. Under a plain item ID Auctionator
-- keeps the cheapest of the item's "of the ..." variants.
function Sources.Auction(id)
    if not Sources.Has("auctionator") then return end
    local api = Auctionator.API.v1
    local price = api.GetAuctionPriceByItemID(NAME, id)
    local age = price and api.GetAuctionAgeByItemID(NAME, id)
    if age then return price, age end
end

-- How many days ago the newest sighting in Auctionator's data is: the day
-- of the player's last scan (Sources.AuctionIds finds it; nil before).
local lastScan

-- Whether a sighting (`price`, `age`) passes settings `db`: how old (the
-- last scan's day only, or a number of days) and how dear (gold; 0: any price).
local function Passes(price, age, db)
    if db.auctionMaxPrice > 0 and price > db.auctionMaxPrice * 10000 then return false end
    if db.auctionLastScan then return age == lastScan end
    return age <= db.auctionMaxAge
end

-- Sources.Auction, if it passes settings `db`.
local function Auctioned(id, db)
    local price, age = Sources.Auction(id)
    if price and Passes(price, age, db) then return price, age end
end

-- An item with a random suffix ("... of the Bear") is another item for its
-- stats, and Auctionator keeps each suffix's price apart, but not in its API:
-- by item ID, or by a link whose suffix it never saw, it answers with the
-- cheapest of any suffix. So the suffixes seen are read from its own tables
-- (Auctionator.Database.db, keys "gr:<item ID>:<label>", and
-- Auctionator.Utilities.SuffixBonusIDs, bonus ID -> label). Without those
-- tables (another version of Auctionator) there are no variants, and such
-- an item counts as its plain self.
--   variants[item ID] = { { suffix (bonus ID), price, age } }, seen in the last three weeks
local variants = {}

local function ReadVariants(tick)
    variants = {}
    local counts = { items = 0, variants = 0 }
    local base = type(Auctionator) == "table" and Auctionator.Database
    local labels = type(Auctionator) == "table" and type(Auctionator.Utilities) == "table" and Auctionator.Utilities.SuffixBonusIDs
    if not (type(base) == "table" and type(base.db) == "table" and type(base.GetPrice) == "function"
        and type(base.GetPriceAge) == "function" and type(labels) == "table") then
        counts.unreadable = true
        return counts
    end
    local suffixOf = {}
    for bonus, label in pairs(labels) do suffixOf[tostring(label)] = bonus end
    for key in pairs(base.db) do
        tick()
        local id, label = tostring(key):match("^gr:(%d+):(%d+)$")
        local suffix = label and suffixOf[label]
        local price = suffix and base:GetPrice(key)
        local age = price and base:GetPriceAge(key)
        if age then
            id = tonumber(id)
            if not variants[id] then
                variants[id] = {}
                counts.items = counts.items + 1
            end
            table.insert(variants[id], { suffix = suffix, price = price, age = age })
            counts.variants = counts.variants + 1
        end
    end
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
    return ("item:%d::::::::::::1:%d"):format(id, suffix)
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
    if not (Sources.Has("questie") and ItemDB.Exists(id)) then return false end
    local quests, vendors = ItemDB.questRewards(id), ItemDB.vendors(id)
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
        list[#list + 1] = { type = "craft", recipe = c.recipe, skillLine = c.skillLine, skill = c.skill }
    end
    local seen = {}
    for _, quest in ipairs(Sources.Has("questie") and ItemDB.Exists(id) and ItemDB.questRewards(id) or {}) do
        seen[quest] = true
        local classes = QuestDB.Exists(quest) and QuestDB.requiredClasses(quest)
        if QuestDB.Exists(quest) and MaskAllows(QuestDB.requiredRaces(quest), player.raceMask)
            and MaskAllows(classes, player.classMask) and GiverFriendly(quest, player.faction) then
            local skill = QuestDB.requiredSkill(quest)
            local rep = QuestDB.requiredMinRep and QuestDB.requiredMinRep(quest)
            list[#list + 1] = { type = "quest", quest = quest, name = QuestDB.name(quest), dungeon = j.questDungeon[quest],
                requires = QuestDB.requiredLevel(quest) or 0, questLevel = QuestDB.questLevel(quest) or 0,
                skill = type(skill) == "table" and (skill[1] or 0) > 0 and skill or nil,
                rep = type(rep) == "table" and (rep[1] or 0) > 0 and rep or nil,
                class = classes and classes ~= 0 or nil,
                repeatable = band(QuestDB.specialFlags and QuestDB.specialFlags(quest) or 0, 1) ~= 0 or nil,
                raid = band(QuestDB.questFlags and QuestDB.questFlags(quest) or 0, 64) ~= 0 or nil }
        end
    end
    -- (dungeon quests QuestieDB doesn't list)
    for _, q in ipairs(j.quests[id] or {}) do
        if not seen[q.quest] and (not q.faction or q.faction == player.faction) then
            list[#list + 1] = { type = "quest", quest = q.quest, name = q.name, dungeon = q.dungeon,
                requires = q.requires, questLevel = q.level }
        end
    end
    if Crafted() then raw[id] = list end -- (not kept while SkillUp Forever's data isn't in)
    return list
end

-- Forgets what was read (for /gearroute reset).
function Sources.Forget()
    raw, vendorOf = {}, {}
end

-- The ways `player` ({ faction = "A"|"H", raceMask, classMask }) can still get
-- item `id` under settings `db`, each with the level it can be had and worn
-- from (`reqLevel`: the item's own):
--   { type = "quest"|"vendor"|"dungeon"|"craft"|"auction", level, quest, name, ... }
-- (auction: price in copper, age in days; an item seen with random suffixes
-- has a source per suffix instead, each with `suffix`: another item for its
-- score, which is the caller's to work out).
-- Also returns true when a vendor's answer waits for the game to load the item.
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
                local by, learn
                if db.craftBy == "known" then
                    by = KnownBy(r.recipe)
                    if not by and db.craftLearnable then
                        by = LearnableBy(r, db)
                        learn = by ~= nil
                    end
                elseif db.craftBy == "mine" then
                    mine = mine or MyProfessions()
                end
                if (db.craftBy == "known" and by) or (mine and mine[r.skillLine]) or db.craftBy == "anyone" then
                    crafted = true
                    out[#out + 1] = { type = "craft", level = reqLevel, recipe = r.recipe, skill = r.skill, by = by,
                        learn = learn, -- (the recipe isn't known yet: its skill is there to learn it)
                        profession = mine and type(mine[r.skillLine]) == "string" and mine[r.skillLine] or nil }
                end
            end
        elseif db.quests and not QuestDone(r.quest) and not (r.dungeon and (not db.dungeonQuests or off[r.dungeon])) then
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
        loading = unsure and not (db.vendorReputation == db.vendorOrdinary and db.vendorOrdinary == db.vendorLimited) or false
        if kind and db[VENDOR_SETTING[kind]] then
            local zone = NpcDB.zoneID and NpcDB.zoneID(npc)
            out[#out + 1] = { type = "vendor", level = reqLevel, name = NpcDB.name(npc), kind = kind,
                title = NpcDB.subName and NpcDB.subName(npc) or nil,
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
