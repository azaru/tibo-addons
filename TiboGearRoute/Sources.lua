local addonName, ns = ...

-- Where items come from, read at run time from other addons' public data,
-- each through an adapter:
--   * the item catalog, open-world creatures' drops, quest rewards and
--     vendors: ns.Catalog, ns.QuestSource, ns.VendorSource (TiboHub.Items,
--     .Quests, .Vendors; Data.lua);
--   * boss loot, dungeon quest rewards and quest chains' rewards:
--     ns.DungeonSource (TiboHub.Dungeons; Data.lua);
--   * crafted gear, and where its recipes' patterns come from:
--     TiboHub.Crafting; the gathering professions it leaves out: the game's
--     skill list;
--   * what the auction house scans saw: TiboHub.Prices, and the auctions
--     of the last full scan: TiboHub.AuctionHouse (ns.Market); a craft's
--     cost is TiboHub.CraftCost's where it answers, else its materials'
--     (TiboHub.Crafting) at those prices.
-- Each is used if it is there (Sources.Addons says which are). A few of
-- their calls, and Sources.Of, are timed for the dump (Measure.lua).
-- Nothing is copied into this addon. Which kinds count, and from what level,
-- is the player's choice (Core.lua: ns.db).
-- License: GPL-3.0-or-later.

local Sources = {}
ns.Sources = Sources

-- Called often while something long is read: Core.lua's spreads it over frames.
function Sources.Breathe() end

local L = ns.L
local Data = TiboHub
-- (the calls the dump times: Measure.lua)
local Crafting = ns.Measure.Proxy("Crafting", Data.Crafting, { "Professions", "RequiredMaterials" })
local Prices = ns.Measure.Proxy("Prices", Data.Prices, { "Variants", "ItemIds" })
local Catalog, QuestSource, VendorSource, DungeonSource = ns.Catalog, ns.QuestSource, ns.VendorSource, ns.DungeonSource

---------------------------------------------------------------- the addons it reads

-- None is a hard dependency: the addon loads without them and says what is
-- missing (the window, and the settings' Addons section). The scores are the
-- one it can't do without; of the other four it uses those there are.
-- Each is a kind of data asked of TiboHub by its features (TiboHub.Has), all
-- needed: which addon gives it is the hub's to know, and its name, state and
-- version are asked when shown (TiboHub.Source). `gives` and `without` are
-- only shown, in the player's language.
local KINDS = {
    -- (the planner needs a main spec, spec lines, weapon setups and a gain for
    -- any gear it can wear, ever: a scoring addon without them won't do)
    { key = "scores", features = { "scores.Spec", "scores.SpecLines" }, required = true,
        gives = L["item scores, specs and stat weights"], without = L["there is no route at all"] },
    { key = "catalog", features = { "items.Ids" },
        gives = L["quest rewards, vendor gear and open-world drops"],
        without = L["no open-world quests, vendors or drops are planned"] },
    { key = "dungeons", features = { "dungeons.Journal" },
        gives = L["dungeon loot, dungeon quests and the list of dungeons"], without = L["no dungeon loot is planned"] },
    { key = "crafting", features = { "crafting.Recipes" },
        gives = L["crafted gear and profession quests"], without = L["no crafted gear is planned"] },
    -- (prices with a date. Only wanted while the auction house is a source,
    -- its prices show, or recipes to learn count patterns seen there; crafts'
    -- costs alone don't ask for it: without them crafts plan as they always did)
    { key = "auction", features = { "prices.Age" },
        gives = L["the prices its scans saw at the auction house, and a shopping list of what to buy there"],
        without = L["nothing is planned from the auction house and no pattern counts as sold there"],
        wanted = function()
            local db = ns.db
            return db and (db.auction or db.auctionHint
                or (db.crafting and db.craftBy == "known" and db.craftLearnable and db.craftObtainable)) or false
        end },
}
local KIND = {}
for _, kind in ipairs(KINDS) do KIND[kind.key] = kind end

-- An addon's state in words, after its name, in the player's language.
Sources.STATE = { ok = L["is enabled"], old = L["is too old a version: update it"],
    disabled = L["is installed but not enabled"], absent = L["is not installed"] }

-- Whether there is data of kind `key` ("scores", "catalog", "dungeons",
-- "crafting", "auction") to read.
function Sources.Has(key)
    for _, feature in ipairs(KIND[key].features) do
        if not Data.Has(feature) then return false end
    end
    return true
end

-- The name of the addon that gives TiboHub's feature `feature`, or would, for
-- the texts that name it. Asked when shown: another may answer by then.
function Sources.Name(feature)
    local source = Data.Source(feature)
    return source and source.name or "?"
end

-- The addons this one reads, one for each kind of data, each { key, name,
-- folder, required, gives, without, state, version, missing }; state: "ok",
-- "old" (there, but too old a version), "disabled" (installed, not loaded) or
-- "absent"; missing: not "ok" and wanted (the price addon isn't while no
-- setting uses it).
function Sources.Addons()
    local out = {}
    for i, kind in ipairs(KINDS) do
        local s
        for _, feature in ipairs(kind.features) do
            s = Data.Source(feature)
            if s.state ~= "ok" then break end
        end
        out[i] = { key = kind.key, name = s.name, folder = s.key, required = kind.required, gives = kind.gives,
            without = kind.without, state = s.state, version = s.version,
            missing = s.state ~= "ok" and (not kind.wanted or kind.wanted()) }
    end
    return out
end

local Info = (C_Item and C_Item.GetItemInfo) or GetItemInfo

-- Item `id`'s quality, the level it asks for, how it binds (1: when picked
-- up) and its item level, each nil until the game has told it once this session. Remembered: the
-- game drops items it has loaded, and an answer of nothing the second time
-- would take back from the route what the first had put in it.
local qualities, levels, binds, itemLevels = {}, {}, {}, {}
function Sources.Facts(id)
    if binds[id] == nil then
        local _, _, quality, itemLevel, level, _, _, _, _, _, _, _, _, bind = Info(id)
        itemLevels[id] = itemLevel or itemLevels[id]
        qualities[id], levels[id], binds[id] = quality or qualities[id], level or levels[id], bind
    end
    return qualities[id], levels[id], binds[id], itemLevels[id]
end

---------------------------------------------------------------- what is kept

-- What is asked again for one item after another, kept so that it is read once:
--   for one run of the route (StartRun), in `run`:
--     characters  the crafting addon's characters: { all = { key, ... }, me = { key, ... } }
--     all, me     recipe -> who knows it of those (KnownBy), false for nobody
--     professions MyProfessions'
--     fullScan    the kept full scan while it counts (FullScan), false while not
--   until the prices may have changed (ForgetPrices): at the auction house, for one run
--     prices      item ID -> { price, age }, or false (Auction)
--     costs       recipe -> its materials' cost, or false (CraftCost)
--     scanned     AuctionIds' reading: { ids, seen, newest, counts }, nil while not read
local run = {}
local prices, costs, scanned = {}, {}, nil
local atAuctionHouse = true -- (until UI.lua says otherwise: AtAuctionHouse)
local pricesRead = 0        -- (raised when what is being read is out of date already)
local pricesHour            -- the hour they were read in: an age is in days

function Sources.ForgetPrices()
    prices, costs, scanned, pricesRead = {}, {}, nil, pricesRead + 1
    run.fullScan = nil
end

-- Says whether the player is at the auction house: single prices change there
-- without the price addon telling.
function Sources.AtAuctionHouse(open)
    atAuctionHouse = open
    Sources.ForgetPrices()
end

-- A new run of the route starts (Core.lua).
function Sources.StartRun()
    run = {}
    local hour = math.floor(time() / 3600)
    if atAuctionHouse or hour ~= pricesHour then Sources.ForgetPrices() end
    pricesHour = hour
end

---------------------------------------------------------------- dungeons

local Journal = ns.Measure.Timed("Dungeons.Journal", DungeonSource.Journal)
-- (quest chains that are no dungeon's: Tier 0.5, a battleground's, an
-- attunement. Their quests are open-world quests, which the quest database
-- lists too; read for when it isn't there. Raids() isn't read: Dungeon
-- Journal notes their loot is incomplete)
local Chains = DungeonSource.Chains

-- Whether faction `faction` ("A" or "H") goes to dungeon or loot entry `d` of
-- the journal's: not one inside the other faction's city.
local function Reaches(d, faction)
    return not d.faction or d.faction == faction
end

-- The dungeons the player's faction goes to, lowest first: { { name, from, level } }.
function Sources.DungeonList()
    local out, faction = {}, UnitFactionGroup("player") == "Horde" and "H" or "A"
    for _, d in ipairs(Journal().list) do
        if Reaches(d, faction) then out[#out + 1] = d end
    end
    return out
end

---------------------------------------------------------------- crafting

-- Crafted items: item ID -> { { recipe, skillLine, skill, source, recipeItem } };
-- nil until the crafting addon has loaded its data (without the addon: {}),
-- and again once it says its answers changed (Sources.WatchCrafting).
-- source: where the recipe is learned ("trainer" or "item"); recipeItem: the
-- item ID of its pattern, with "item".
local crafted
local craftedRead = 0 -- (raised when what is being read is out of date already)
local recipesWaiting = false -- the crafting addon was still loading its recipes at the last ask
local function Crafted()
    if crafted then return crafted end
    if not Sources.Has("crafting") then
        crafted = {}
        return crafted
    end
    local recipes, why = Crafting.Recipes()
    recipesWaiting = why == "loading"
    if not recipes then
        if why == "none" then crafted = {} end
        return crafted
    end
    local read, out = craftedRead, {}
    for _, recipe in ipairs(recipes) do
        Sources.Breathe()
        local details = Crafting.Recipe(recipe)
        local id = details and details.output and details.output.itemID
        if id then
            local need = Crafting.RecipeRequirement(recipe)
            out[id] = out[id] or {}
            table.insert(out[id], { recipe = recipe, skillLine = details.skillLineID, skill = need and need.skill,
                source = need and need.source, recipeItem = need and need.recipeItem })
        end
    end
    if read == craftedRead then crafted = out end
    return out
end

-- Whether every source kind's data is in (false: ask again later).
function Sources.Ready()
    return Crafted() ~= nil
end

-- The player's own professions: skill line ID -> name. Empty when unknown.
local function MyProfessions()
    if run.professions then return run.professions end
    local mine = {}
    run.professions = mine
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
function Sources.IsMe(key)
    local name = UnitName("player")
    local who = key:match("^[^-]+")
    if not (name and who) then return false end
    return who == name or who:sub(1, #name + 1) == name .. " "
end

-- The first of the account's characters that knows recipe `recipe` now (its
-- key as the crafting addon records it, when that character opens its
-- profession), or nil. `onlyMe`: this character or nil.
local function KnownBy(recipe, onlyMe)
    local who = onlyMe and "me" or "all"
    if not run.characters then
        run.characters, run.all, run.me = { all = Crafting.Characters() or {}, me = {} }, {}, {}
        for _, key in ipairs(run.characters.all) do
            if Sources.IsMe(key) then table.insert(run.characters.me, key) end
        end
    end
    if run[who][recipe] == nil then
        run[who][recipe] = false
        for _, key in ipairs(run.characters[who]) do
            if Crafting.Knows(key, recipe) then run[who][recipe] = key break end
        end
    end
    return run[who][recipe] or nil
end

-- Whether this character knows recipe `recipe`, as of the last time it
-- opened its profession. (Read now, not what the last run kept.)
function Sources.Knows(recipe)
    for _, key in ipairs(Crafting.Characters() or {}) do
        if Sources.IsMe(key) and Crafting.Knows(key, recipe) then return true end
    end
    return false
end

-- What one craft of recipe `recipe` takes to buy or gather, after its
-- sub-crafts: { { itemID, count }, ... }, as read in SkillUp Forever 1.22.3
-- (Core/Plan.lua, ns.RecipeMaterials); nil when the crafting addon lacks
-- RequiredMaterials (an older version) or has no answer. Not tested in game.
function Sources.Materials(recipe)
    if not Data.Has("crafting.RequiredMaterials") then return nil end
    local ok, materials = pcall(Crafting.RequiredMaterials, recipe, 1)
    if not ok or type(materials) ~= "table" or not materials[1] then return nil end
    for _, m in ipairs(materials) do
        if not (type(m) == "table" and tonumber(m.itemID) and tonumber(m.count)) then return nil end
    end
    return materials
end

-- What one craft of recipe `recipe` costs in materials (copper). First as
-- TiboHub.CraftCost's provider prices one item of it, when one is loaded and
-- answers: its own way (vendor materials at their price, sub-crafts where
-- cheaper), and it counts only the sub-crafts the logged-in character knows,
-- while the route may price a craft another character makes. Else each
-- material the crafting addon lists, after its sub-crafts, at its lowest price
-- seen at the auction house in the last three weeks (Sources.Auction, however
-- recent within them). No pattern or trainer fee. Nil when that can't be told
-- whole: no answer (Sources.Materials), or a material has no such price.
-- Either is kept until the prices may have changed (Sources.ForgetPrices) or
-- the crafting addon's answers change (Sources.WatchCrafting).
local function CraftCost(recipe)
    if costs[recipe] ~= nil then return costs[recipe] or nil end
    -- (a TiboHub older than this addon, zipped apart, has no CraftCost)
    local hub = Data.CraftCost
    local ok, priced
    if hub and hub.Recipe then ok, priced = pcall(hub.Recipe, recipe) end
    if ok and tonumber(priced) then
        costs[recipe] = math.floor(tonumber(priced) + 0.5)
        return costs[recipe]
    end
    local materials = Sources.Has("auction") and Sources.Materials(recipe)
    if not materials then return nil end
    local cost = 0
    for _, m in ipairs(materials) do
        local price = Sources.Auction(m.itemID)
        if not price then
            costs[recipe] = false
            return nil
        end
        cost = cost + price * m.count
    end
    costs[recipe] = math.floor(cost + 0.5)
    return costs[recipe]
end

-- What is known of craft `recipe`, an enchant too, for Enchants.lua: a new
-- { recipe, skill, by (the first of the account's characters that knows it),
-- price (CraftCost) }, each but the recipe nil when unknown.
function Sources.Craft(recipe)
    local need = Sources.Has("crafting") and Crafting.RecipeRequirement(recipe) or nil
    return { recipe = recipe, skill = need and need.skill, by = KnownBy(recipe), price = CraftCost(recipe) }
end

-- The recipes that make item `id`, none while unknown.
function Sources.RecipesFor(id)
    local out = {}
    for i, c in ipairs((Crafted() or {})[id] or {}) do out[i] = c.recipe end
    return out
end

-- The gathering professions the crafting addon leaves out of its list, by
-- skill line ID, with their names in the game's skill list: English, then
-- Spanish (as Questie's Localization/Translations/Professions.lua has them;
-- the classic esES client calls Herbalism "Botánica").
local GATHERING = { [182] = { "Herbalism", "Herboristería", "Botánica" }, [356] = { "Fishing", "Pesca" },
    [393] = { "Skinning", "Desuello" } }
local GATHERING_ID = {} -- name -> skill line ID
for id, names in pairs(GATHERING) do
    for _, name in ipairs(names) do GATHERING_ID[name] = id end
end

-- Adds the gathering professions' skills to `skills` (skill line ID ->
-- skill), from the game's skill list: by skill line ID where the client has
-- C_SkillInfo (as Questie reads it), else matched by name, as the classic
-- GetSkillLineInfo has no IDs; a folded header hides its lines. Not tested
-- in game.
local function GatheringSkills(skills)
    local S = C_SkillInfo
    if S and S.GetNumSkillLines and S.GetSkillLineInfo then
        for i = 1, S.GetNumSkillLines() or 0 do
            local line = S.GetSkillLineInfo(i)
            local id = type(line) == "table" and not line.isHeader and line.skillID
            if id and GATHERING[id] and tonumber(line.rank) then skills[id] = tonumber(line.rank) end
        end
        return
    end
    if not (GetNumSkillLines and GetSkillLineInfo) then return end
    for i = 1, GetNumSkillLines() or 0 do
        local name, isHeader, _, rank = GetSkillLineInfo(i)
        local id = not isHeader and GATHERING_ID[name]
        if id and tonumber(rank) then skills[id] = tonumber(rank) end
    end
end

-- Notes this character's profession skills in `db.professions` (character
-- name -> { [skill line ID] = skill }), as the crafting addon gives them and,
-- for the gathering ones it leaves out, the game's skill list: the other
-- characters' are whatever was noted when they last played.
function Sources.RecordProfessions(db)
    local list = Crafting.Professions({ steps = 1, recipes = 1 })
    if not list then return end
    local skills = {}
    for _, p in ipairs(list) do
        if p.skillLineID and tonumber(p.rank) then skills[p.skillLineID] = tonumber(p.rank) end
    end
    GatheringSkills(skills)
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

Sources.HasSkill = HasSkill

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

-- Whether quest source `r` (Raw's) can no longer be taken by `player`: a
-- quest exclusive to it is done, the player is past its highest level, or
-- has the reputation it closes at. Prerequisites not done yet don't close
-- it: the player can still do them.
local function Closed(r, player)
    if r.maxLevel and player.level and player.level > r.maxLevel then return true end
    if r.maxRep and HasReputation(r.maxRep[1], r.maxRep[2]) then return true end
    for _, other in ipairs(r.exclusiveTo or {}) do
        if QuestDone(other) then return true end
    end
    return false
end

-- Whether this character has the profession quest source `r` asks for: its
-- skill, or any one of its ranks (alternatives to it).
local function Skilled(db, r)
    if r.skill and HasSkill(db, r.skill[1], r.skill[2]) then return true end
    for _, rank in ipairs(r.ranks or {}) do
        if HasSkill(db, rank[1], rank[2]) then return true end
    end
    return false
end

-- The first of the skills quest source `r` asks for that this character can
-- reach by the level it is to stay at ({ skill line ID, skill }), or nil.
local function ToLearn(db, r)
    for _, need in ipairs(db.skillCap and (r.skill and { r.skill } or r.ranks) or {}) do
        if (need[2] or 0) <= db.skillCap then return { need[1], need[2] or 1 } end
    end
end

---------------------------------------------------------------- vendors

-- The data has no vendor kinds (the NPC flags have none for a PvP officer, a
-- supply officer or a quartermaster); they are told apart by the item and by
-- who sells it (names and titles as the English client gives them):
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
    local first, kind, at, unflagged
    for _, npc in ipairs(VendorSource.Sellers(id) or {}) do
        local friendly = VendorSource.Friendly(npc)
        if not friendly or friendly:find(faction, 1, true) then
            -- (an NPC whose flags say it is no vendor is named only when no
            -- other sells it: the data's flags may be incomplete. Not tested
            -- in game)
            if VendorSource.HasFlag(npc, "VENDOR") == false then
                unflagged = unflagged or npc
            else
                first = first or npc
            end
            local title = VendorSource.Title(npc) or ""
            local found = title:find("Supply Officer", 1, true) and "battleground"
                or (PVP_TITLE[title] or Ranked(VendorSource.Name(npc) or "")) and "pvp" or nil
            if found and not kind then kind, at = found, npc end
        end
    end
    first = first or unflagged
    if not first then return nil end
    local quality, _, bind = Sources.Facts(id)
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
    local kept = prices[id]
    if kept == nil then
        if not Sources.Has("auction") then return end
        local price = Prices.Price(addonName, id)
        local age = price and Prices.Age(addonName, id)
        kept = age and { price, age } or false
        prices[id] = kept
    end
    if kept then return kept[1], kept[2] end
end

-- How many days ago the newest sighting in the prices is: the day
-- of the player's last scan (Sources.AuctionIds finds it; nil before).
local lastScan

-- The price addon keeps its sightings by day: an item sold after an earlier
-- scan the same day still counts as seen that day. So what the last full
-- scan listed is kept too (its every auction: AuctionHouse.OnFullScan), and
-- "only my last scan" asks it while it is the newest scan of the whole
-- auction house (Prices.LastScan). Saved, one realm and faction at a time:
-- ns.db.fullScan = { realm ("<realm>-<faction>"), time, ids = { [item ID] =
-- true }, bonuses = { ["<item ID>:<bonus ID>"] = true } (each bonus ID of
-- each auction's link: a random suffix is one), unsure = { [item ID] = true }
-- (an auction without a link) }, gear and recipes only. A link, as seen in
-- game: "item:9891::::::::40:1488::1:1:12733:1:28:4522:::::", field 13 how
-- many bonus IDs follow (12733, "of ..."). Not tested in game.
local Instant = (C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant
local KEPT_CLASS = { [2] = true, [4] = true, [9] = true } -- weapons, armor, recipes

local function RealmKey()
    return (GetRealmName and GetRealmName() or "") .. "-" .. (UnitFactionGroup and UnitFactionGroup("player") or "")
end

-- The bonus IDs in item link `link`, as a list; nil when it isn't one.
local function LinkBonuses(link)
    local text = type(link) == "string" and link:match("item:([%-%d:]*)")
    if not text then return nil end
    local fields = {}
    for field in (text .. ":"):gmatch("([^:]*):") do fields[#fields + 1] = tonumber(field) or false end
    local list = {}
    for i = 14, 13 + (fields[13] or 0) do
        if fields[i] then list[#list + 1] = fields[i] end
    end
    return list
end

local KEEP_MS = 4 -- of each frame: a full scan is tens of thousands of auctions
local keeper = CreateFrame("Frame")

local function ReadFullScan(entries, at, tick)
    local scan = { realm = RealmKey(), time = at, ids = {}, bonuses = {}, unsure = {} }
    for _, entry in ipairs(type(entries) == "table" and entries or {}) do
        tick()
        local info = type(entry) == "table" and (entry.replicateInfo or entry.auctionInfo)
        local id = type(info) == "table" and info[17]
        local class = id and select(6, Instant(id))
        if class and KEPT_CLASS[class] then
            scan.ids[id] = true
            local bonuses = LinkBonuses(entry.itemLink)
            if not bonuses then scan.unsure[id] = true end
            for _, bonus in ipairs(bonuses or {}) do scan.bonuses[id .. ":" .. bonus] = true end
        end
    end
    ns.db.fullScan = scan
end

-- Follows the price addon's full scans (call at PLAYER_LOGIN), each read over
-- as many frames as it takes; a newer one takes its place. `onKept` is called
-- once it is kept. (W.Safe: an error here is kept and shown, and never stops
-- the price addon telling the other addons that listen after this one)
function Sources.WatchFullScans(onKept)
    ns.Market.OnFullScan(ns.W.Safe(function(entries)
        local deadline
        local at = time()
        local reading = coroutine.create(function()
            ReadFullScan(entries, at, function()
                if debugprofilestop() > deadline then coroutine.yield() end
            end)
        end)
        keeper:SetScript("OnUpdate", ns.W.Safe(function()
            deadline = debugprofilestop() + KEEP_MS
            local ok, err = coroutine.resume(reading)
            if ok and coroutine.status(reading) ~= "dead" then return end
            keeper:SetScript("OnUpdate", nil)
            if not ok then error(err, 0) end
            onKept()
        end))
    end))
end

-- The kept full scan, for /tgr debug (English): when, how much, and whether
-- "only my last scan" uses it.
function Sources.FullScanText()
    local scan = ns.db.fullScan
    if type(scan) ~= "table" then return "full scan: none kept" end
    local ids, bonuses, unsure = 0, 0, 0
    for _ in pairs(scan.ids or {}) do ids = ids + 1 end
    for _ in pairs(scan.bonuses or {}) do bonuses = bonuses + 1 end
    for _ in pairs(scan.unsure or {}) do unsure = unsure + 1 end
    local used = type(scan.bonuses) ~= "table" and "kept by an older version, not used"
        or scan.realm ~= RealmKey() and "another realm, not used"
        or (scan.time or 0) < Prices.LastScan() and "older than the last scan, not used" or "in use"
    return ("full scan: %s, %d items, %d with a bonus, %d unsure, %s"):format(date("%H:%M:%S", scan.time or 0), ids,
        bonuses, unsure, used)
end

-- Whether item `id` (with random suffix `suffix`, if any) was listed in the
-- last full scan; nil when that can't be told: no full scan kept for this
-- realm (or one kept by an older version), a newer scan since (a quick
-- one), or an auction of it without a link. A suffix counts under any bonus
-- ID of the same words (Prices.SuffixBonuses).
local function Listed(id, suffix)
    if run.fullScan == nil then
        local kept = ns.db.fullScan
        run.fullScan = type(kept) == "table" and type(kept.bonuses) == "table" and kept.realm == RealmKey()
            and (kept.time or 0) >= Prices.LastScan() and kept
    end
    local scan = run.fullScan
    if not scan then return nil end
    if not suffix then return scan.ids[id] == true end
    if scan.unsure[id] then return nil end
    for _, bonus in ipairs(Prices.SuffixBonuses(suffix)) do
        if scan.bonuses[id .. ":" .. bonus] then return true end
    end
    return false
end

-- Whether a sighting `age` days old of item `id` (`suffix`: its random
-- suffix) is recent enough for settings `db`: only what the last scan saw
-- (Listed, else the last scan's day), or a number of days.
local function Recent(age, db, id, suffix)
    if db.auctionLastScan then
        local listed = Listed(id, suffix)
        if listed ~= nil then return listed end
        return age == lastScan
    end
    return age <= db.auctionMaxAge
end

-- Whether a sighting (`price`, `age`) of item `id` (`suffix`: its random
-- suffix) passes settings `db`: how old (Recent) and how dear (gold; 0: any
-- price).
local function Passes(price, age, db, id, suffix)
    if db.auctionMaxPrice > 0 and price > db.auctionMaxPrice * 10000 then return false end
    return db.anySighting or Recent(age, db, id, suffix)
end

-- Sources.Auction, if it passes settings `db`.
local function Auctioned(id, db)
    local price, age = Sources.Auction(id)
    if price and Passes(price, age, db, id) then return price, age end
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

-- What item `id` is for sale at the auction house for, whatever the price
-- caps and whether it is a source of the route, seen recently enough for
-- settings `db`: { { suffix (nil: the plain item), price, age } }, each random
-- suffix seen apart.
function Sources.Offers(id, db)
    local sightings, out = variants[id], {}
    if not sightings then
        local price, age = Sources.Auction(id)
        sightings = { price and { price = price, age = age } or nil }
    end
    for _, v in ipairs(sightings) do
        if Recent(v.age, db, id, v.suffix) then out[#out + 1] = v end
    end
    return out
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
-- The prices are read again only when they may have changed (ForgetPrices).
function Sources.AuctionIds(ids, db)
    local tick = Sources.Breathe
    local s = scanned
    if not (s and s.ids == ids) then
        local read = pricesRead
        s = { ids = ids, seen = {}, counts = ReadVariants(tick) }
        -- (only those the price addon has, when it can say: most have no price)
        local list, priced = Prices.ItemIds(tick), {}
        for _, id in ipairs(list or {}) do priced[id] = true end
        for _, id in ipairs(ids) do
            if not list or priced[id] then
                tick()
                local _, age = Sources.Auction(id)
                if age then
                    s.seen[#s.seen + 1] = id
                    s.newest = math.min(s.newest or age, age)
                end
            end
        end
        if read == pricesRead then scanned = s end
    end
    lastScan = s.newest
    local out = {}
    -- (an item with suffixes: its plain price is its cheapest suffix's, so this never leaves one out)
    for _, id in ipairs(s.seen) do
        tick()
        if Auctioned(id, db) then out[#out + 1] = id end
    end
    return out, #s.seen, s.newest, s.counts
end

---------------------------------------------------------------- recipes to learn

-- Where a recipe's pattern comes from, as far as it matters here: recipe ->
-- { item (its item ID), vendor (true: a vendor this character's faction can
-- use sells it) }, or false when nothing is known of it. Read once
-- a session, or until the crafting addon says its answers changed
-- (Sources.WatchCrafting); not kept while the crafting addon is still
-- reading it (it starts on the first ask): the next run asks again.
local patterns = {}
local patternsWaiting = false -- a pattern was still being read since the last PatternsWaiting

-- (`item`: the pattern as the recipe itself names it, if it does. Its vendors
-- are those of every addon that knows any. Not tested in game)
local function Pattern(recipe, item)
    if patterns[recipe] ~= nil then return patterns[recipe] or nil end
    local ok, where, why = pcall(Crafting.RecipeSources, recipe)
    if ok and why == "loading" then patternsWaiting = true end
    if not ok or why == "loading" then return nil end
    where = type(where) == "table" and where or nil
    local p = where and { item = where.itemID, vendor = false } or false
    for _, v in ipairs(Data.Vendors.List(where and where.itemID or item, recipe)) do
        if v.usable ~= false then
            p = p or {}
            p.vendor = true
        end
    end
    -- (not kept while no addon tells sources: one may load later)
    if Data.Has("crafting.RecipeSources") then patterns[recipe] = p end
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
    return price ~= nil and Recent(age, db, item)
end

-- Whether crafted entry `c`'s recipe can be had now (always, with
-- db.craftObtainable off): a trainer teaches it, a vendor this character's
-- faction can use sells its pattern, or the auction house had the pattern.
-- Patterns that only drop or come from quests don't count.
local function Obtainable(c, db)
    if not db.craftObtainable or c.source == "trainer" or Seen(c.recipeItem, db) then return true end
    local p = Pattern(c.recipe, c.recipeItem)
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

---------------------------------------------------------------- open-world drops

-- Gear someone gives for what a creature drops, which no addon lists: item ID
-- -> { token (what drops), to (the NPC who takes it, friendly to one faction) }.
-- Read in guides, not seen in game.
local EXCHANGED = { [282283] = { token = 279537, to = 1244 } } -- (Malignant Root, for Rotheap Innards)

-- An item more creatures than these drop is no creature's own.
local FEW = 5

-- The elites, rares and bosses out of dungeons that drop item `id`, or what
-- it is exchanged for: { { name, level, rank (TiboHub.Items.Npc's), zone, token, to } }.
-- (an NPC in a dungeon has no place on a map)
local function Drops(id)
    local out, exchange = {}, EXCHANGED[id]
    local npcs = Catalog.NpcDrops(exchange and exchange.token or id) or {}
    for _, npc in ipairs(#npcs <= FEW and npcs or {}) do
        local n = Catalog.Npc(npc)
        if n and (n.rank or 0) > 0 and select(2, VendorSource.Position(npc)) then
            out[#out + 1] = { name = n.name, level = n.maxLevel or n.minLevel, rank = n.rank, zone = n.zone,
                token = exchange and exchange.token, to = exchange and exchange.to }
        end
    end
    return out
end

---------------------------------------------------------------- answers

-- Whether another addon lists a source for item `id` but open-world drops.
local function Elsewhere(id)
    local j = Journal()
    if j.loot[id] or j.quests[id] or Chains().quests[id] or (Crafted() or {})[id] then return true end
    local quests, vendors = QuestSource.Rewarding(id), VendorSource.Sellers(id)
    return (quests and quests[1] ~= nil) or (vendors and vendors[1] ~= nil) or false
end

-- Whether item `id` has any source at all, whatever the settings. (One that
-- drops, while the game hasn't told how it binds, may have: Sources.Of.)
function Sources.Any(id)
    if Elsewhere(id) then return true end
    if not Drops(id)[1] then return false end
    local bind = select(3, Sources.Facts(id)) -- (asked last: it makes the game load the item)
    return bind == nil or bind == 1
end

-- Every item ID the optional addons know a source for (as a set).
function Sources.ExtraIds()
    local ids, j = {}, Journal()
    for id in pairs(j.loot) do ids[id] = true end
    for id in pairs(j.quests) do ids[id] = true end
    for id in pairs(Chains().quests) do ids[id] = true end
    for id in pairs(Crafted() or {}) do ids[id] = true end
    return ids
end

-- What the data says of item `id`'s sources for `player`, whatever the
-- settings: read once a session (the data doesn't change, and reading it is
-- the slow part; a crafted item's again once the crafting addon says its
-- answers changed), so that a changed setting only filters it again.
local raw = {}      -- item ID -> { { type, ... } }
local vendorOf = {} -- item ID -> { kind, npc }, or false for none; once the game has loaded the item

-- The level the game lets a character into a dungeon at, by the journal's name
-- up to its ":", for a twink (db.dungeonEntry): the journal's first level is
-- the one it recommends. From the client's MapDifficulty table (build
-- 1.60.1.71346, "You must be at least level %d to enter."); the new dungeons
-- have none there, so theirs stays the journal's. Not tested in game.
local ENTRY = { ["Ragefire Chasm"] = 10, ["The Deadmines"] = 10, ["Wailing Caverns"] = 10, ["Shadowfang Keep"] = 11,
    ["The Stockade"] = 15, ["Blackfathom Deeps"] = 15, ["Gnomeregan"] = 19, ["Scarlet Monastery"] = 20,
    ["Razorfen Kraul"] = 25, ["Maraudon"] = 25, ["Uldaman"] = 30, ["Dire Maul"] = 31, ["Scholomance"] = 33,
    ["Razorfen Downs"] = 35, ["Stratholme"] = 37, ["Zul'Farrak"] = 39, ["Blackrock Depths"] = 42,
    ["Sunken Temple"] = 45, ["Lower Blackrock Spire"] = 48, ["Upper Blackrock Spire"] = 48 }

local function Raw(id, player)
    local list = raw[id]
    if list then return list end
    list = {}
    local j = Journal()
    for _, s in ipairs(j.loot[id] or {}) do
        if Reaches(s, player.faction) then
            list[#list + 1] = { type = "dungeon", dungeon = s.dungeon, boss = s.boss, from = s.from,
                bossLevel = s.bossLevel, trash = s.trash }
        end
    end
    for _, c in ipairs((Crafted() or {})[id] or {}) do
        list[#list + 1] = { type = "craft", recipe = c.recipe, skillLine = c.skillLine, skill = c.skill,
            source = c.source, recipeItem = c.recipeItem }
    end
    local cities = {} -- dungeon name -> the faction whose city it is in, for those in one
    for _, d in ipairs(j.list) do cities[d.name] = d.faction end
    local seen = {}
    -- Adds quest `quest`, which the quest source knows as `q`, if it is the player's to do.
    local function Add(quest, q)
        local dungeon = j.questDungeon[quest]
        -- (MaskAllows: the Skyborne races' bits are past what bit.band keeps)
        if QuestSource.MaskAllows(q.races, player.raceMask) and QuestSource.MaskAllows(q.classes, player.classMask)
            and QuestSource.OpenTo(quest, player.faction) and Reaches({ faction = cities[dungeon] }, player.faction) then
            list[#list + 1] = { type = "quest", quest = quest, name = q.name, dungeon = dungeon,
                requires = q.requires, questLevel = q.questLevel, skill = q.skill, rep = q.rep,
                class = q.classes and q.classes ~= 0 or nil,
                repeatable = q.repeatable or nil,
                raid = q.raid or nil,
                exclusiveTo = q.exclusiveTo, maxLevel = q.requiredMaxLevel, maxRep = q.requiredMaxRep,
                ranks = q.requiredRanks }
        end
    end
    for _, quest in ipairs(QuestSource.Rewarding(id) or {}) do
        seen[quest] = true
        local q = QuestSource.Get(quest)
        if q then Add(quest, q) end
    end
    -- (dungeon quests, and chain quests, the quest source doesn't list for the
    -- item; a chain's are open-world quests, without a dungeon. Where the quest
    -- source knows the quest, its rules count: the journal has no class or race)
    for _, from in ipairs({ j, Chains() }) do
        for _, q in ipairs(from.quests[id] or {}) do
            if not seen[q.quest] and (not q.faction or q.faction == player.faction) then
                seen[q.quest] = true
                local known = QuestSource.Get(q.quest)
                if known then
                    Add(q.quest, known)
                elseif Reaches({ faction = from == j and cities[q.dungeon] or nil }, player.faction) then
                    list[#list + 1] = { type = "quest", quest = q.quest, name = q.name,
                        dungeon = from == j and q.dungeon or nil, requires = q.requires, questLevel = q.level }
                end
            end
        end
    end
    -- (what drops in the open world: for what nothing else gives)
    if not Elsewhere(id) then
        for _, d in ipairs(Drops(id)) do
            local friend = d.to and VendorSource.Friendly(d.to)
            if not d.to or friend and friend:find(player.faction, 1, true) then
                d.type = "drop"
                list[#list + 1] = d
            end
        end
    end
    if Crafted() then raw[id] = list end -- (not kept while the crafting addon's data isn't in)
    return list
end

-- Forgets what was read (for /tgr reset).
function Sources.Forget()
    raw, vendorOf, patterns, run = {}, {}, {}, {}
    Sources.ForgetPrices()
end

-- Follows the crafting addon's changes where it tells them (its Subscribe: a
-- recipe learned, its recipes or its patterns' sources done loading, a
-- requirement that moved from a trainer to a pattern; also, as one signal,
-- bags, zone and prices): each forgets what was kept of its answers, the
-- crafted items with what Raw copied of them and the patterns, read again on
-- the next run, and calls `onChange` when that run may count more: the last
-- one found its recipes or a pattern still loading. True when followed;
-- false: PatternsWaiting is the caller's to poll. Not tested in game.
function Sources.WatchCrafting(onChange)
    if not Data.Has("crafting.Subscribe") then return false end
    Crafting.Subscribe(function()
        local waiting = patternsWaiting or recipesWaiting
        patternsWaiting, recipesWaiting = false, false
        for id in pairs(crafted or {}) do raw[id] = nil end
        crafted, patterns, costs, craftedRead = nil, {}, {}, craftedRead + 1
        if waiting then onChange() end
    end)
    return true
end

-- The ways `player` ({ faction = "A"|"H", raceMask, classMask, level }) can still get
-- item `id` under settings `db`, each with the level it can be had and worn
-- from (`reqLevel`: the item's own):
--   { type = "quest"|"vendor"|"dungeon"|"drop"|"craft"|"auction", level, quest, name, ... }
-- (auction: price in copper, age in days; an item seen with random suffixes
-- has a source per suffix instead, each with `suffix`: another item for its
-- score, which is the caller's to work out. craft: recipe, skill, by, learn,
-- profession, price: its materials' cost, CraftCost; none when unknown.
-- quest and craft: needs, { skill line ID, skill } this character lacks.
-- drop: an open-world creature's, of what binds when picked up (the rest is
-- the auction house's): name, rank, zone (its name); of what is exchanged,
-- token (its item ID), to (who takes it) and, with the auction house on, the
-- token's tokenPrice there.
-- auction, and a craft with a price while the auction house is on: minLast,
-- the Auction chip's "Bought gear lasts").
-- A crafted item that binds when picked up is only this character's craft.
-- For a twink (Core.lua's Gather), `db` also has skillCap, the skill a
-- profession reaches by its level: what takes one the character doesn't have
-- counts up to it; and anySighting: an auction counts however old its sighting,
-- `old` when it isn't as recent as the settings ask. A dungeon's source then has
-- its `chance` to drop too (%), when known.
-- A recipe to learn counts only if it can be had now (Obtainable). Of an
-- item's recipes that count, one: with every one's cost known, the
-- cheapest; else the first, unpriced.
-- With the auction house on, its price caps (most, and per level) leave out
-- an auction source or a craft that costs more.
-- Also returns true when a vendor's or a craft's answer waits for the game to
-- load the item. With `dear`, also the auction sources recent enough and the
-- craft over a price cap (each with `dear = true`), as a third answer.
function Sources.Of(id, reqLevel, player, db, dear)
    local out, loading, off = {}, false, db.dungeonsOff
    local mine, cut = nil, nil
    -- (the recipes that qualify, in order: the first, where it goes in `out`,
    -- the cheapest so far; whether one's cost is unknown, or the choice is made)
    local firstCraft, craftAt, cheapest, unknownCost, crafted = nil, nil, nil, false, false
    -- (the price caps, with the auction house on: the cap per level by the
    -- level the item asks for)
    local cap = math.huge
    if db.auction then
        cap = db.auctionPerLevel > 0 and db.auctionPerLevel * 10000 * math.max(reqLevel, 1) or math.huge
        if db.auctionMaxPrice > 0 then cap = math.min(cap, db.auctionMaxPrice * 10000) end
    end
    for _, r in ipairs(Raw(id, player)) do
        if r.type == "dungeon" then
            if db.dungeons and not off[r.dungeon] and (db.trash or not r.trash) then
                local from = db.dungeonEntry and ENTRY[r.dungeon:match("^[^:]+")] or r.from
                local level = r.bossLevel and math.max(from, r.bossLevel - db.dungeonBelow) or from
                -- (how often it drops, asked once and only for a twink's set, which says it)
                if db.skillCap and r.chance == nil then
                    r.chance = (TiboHub.Scores.DropChances(id) or {})[r.boss] or false
                end
                out[#out + 1] = { type = "dungeon", level = math.max(reqLevel, level), dungeon = r.dungeon, boss = r.boss,
                    chance = db.skillCap and r.chance or nil }
            end
        elseif r.type == "drop" then
            if db.worldDrops then
                local bind = select(3, Sources.Facts(id))
                if bind == 1 then
                    out[#out + 1] = { type = "drop", level = math.max(reqLevel, (r.level or 0) - db.dungeonBelow),
                        name = r.name, rank = r.rank,
                        zone = r.zone and C_Map and C_Map.GetAreaInfo and C_Map.GetAreaInfo(r.zone) or nil,
                        token = r.token, to = r.to and VendorSource.Name(r.to),
                        tokenPrice = r.token and db.auction and Auctioned(r.token, db) or nil }
                end
                loading = loading or bind == nil
            end
        elseif r.type == "craft" then
            if db.crafting and not crafted then
                -- (an item that binds when picked up is only worn by its crafter and
                -- is never at the auction house: only this character's craft counts.
                -- Also while the game hasn't loaded it (bind nil). Not tested in game)
                local bind = db.craftBy ~= "mine" and select(3, Sources.Facts(id))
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
                    mine = MyProfessions()
                end
                -- (for a twink, one that takes a profession or a skill it doesn't have yet counts too)
                local toLearn = bind == 1 and not (by or mine and mine[r.skillLine])
                    and db.skillCap and r.skill and r.skill <= db.skillCap
                    and (db.craftBy == "anyone" or db.craftLearnable and Obtainable(r, db)) or nil
                if not firstCraft and bind == nil
                    and not ((db.craftBy == "known" and by) or (mine and mine[r.skillLine]))
                    and (db.craftBy == "anyone" or KnownBy(r.recipe)
                        or (db.craftLearnable and LearnableBy(r, db) and Obtainable(r, db))) then
                    -- (another character makes it, unless it binds when picked up: ask again once it has loaded)
                    loading = true
                end
                if (db.craftBy == "known" and by) or (mine and mine[r.skillLine])
                    or (db.craftBy == "anyone" and not onlyMe) or toLearn then
                    local source = { type = "craft", level = reqLevel, recipe = r.recipe, skill = r.skill, by = by,
                        learn = learn or toLearn, -- (the recipe isn't known yet: its skill is there to learn it)
                        needs = toLearn and { r.skillLine, r.skill },
                        profession = mine and type(mine[r.skillLine]) == "string" and mine[r.skillLine] or nil }
                    if not firstCraft then firstCraft, craftAt = source, #out + 1 end
                    -- (the recipe whose materials cost least; once a recipe's cost is
                    -- unknown, the first, unpriced)
                    local cost = CraftCost(r.recipe)
                    if not cost then
                        unknownCost, crafted = true, true
                    elseif not cheapest or cost < cheapest.price then
                        source.price, cheapest = cost, source
                    end
                end
            end
        elseif db.quests and not QuestDone(r.quest) and (r.dungeon or db.worldQuests)
            and not (r.dungeon and (not db.dungeonQuests or off[r.dungeon])) and not Closed(r, player) then
            local needsRep = r.rep and not HasReputation(r.rep[1], r.rep[2]) or false
            local toLearn = (r.skill or r.ranks) and not Skilled(db, r) and ToLearn(db, r) or nil
            if not ((r.skill or r.ranks) and not (db.questProfession and (toLearn or Skilled(db, r))))
                and not (needsRep and db.questRep ~= "always") and not (r.rep and db.questRep == "never")
                and (db.questClass or not r.class) and (db.questRepeatable or not r.repeatable)
                and (db.questRaid or not r.raid) then
                out[#out + 1] = { type = "quest", level = math.max(reqLevel, r.requires, r.questLevel - db.questBelow),
                    quest = r.quest, name = r.name, dungeon = r.dungeon,
                    reputation = needsRep or nil, -- (a reputation you don't have yet)
                    needs = toLearn }
            end
        end
    end
    if firstCraft then
        local pick = firstCraft
        if cheapest and not unknownCost then pick = cheapest else pick.price = nil end
        -- (a craft that costs gold is bought gear to the levels rule, as an auction is)
        if db.auction and pick.price then pick.minLast = db.auctionMinLast end
        if not pick.price or pick.price <= cap then
            table.insert(out, craftAt, pick)
        elseif dear then
            pick.dear = true
            cut = { pick }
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
            -- (a piece that binds and asks for no level, as a level 60 set's that a vendor only gives again
            -- to who did its quests: the data doesn't say what it takes, so the level a piece of its
            -- item level asks for)
            local level = reqLevel
            if level == 0 and kind == "reputation" then level = math.max(0, (select(4, Sources.Facts(id)) or 0) - 5) end
            out[#out + 1] = { type = "vendor", level = level, name = VendorSource.Name(npc), kind = kind,
                title = VendorSource.Title(npc) or nil,
                zone = zone and C_Map and C_Map.GetAreaInfo and C_Map.GetAreaInfo(zone) or nil }
        end
    end
    if db.auction and not (db.auctionOnlyAlone and Sources.Any(id)) then
        local sightings = variants[id]
        if not sightings then
            local price, age = Sources.Auction(id)
            sightings = { price and { price = price, age = age } or nil }
        end
        for _, v in ipairs(sightings) do
            local recent = Recent(v.age, db, id, v.suffix)
            if db.anySighting or recent then
                local source = { type = "auction", level = reqLevel, price = v.price, age = v.age,
                    minLast = db.auctionMinLast, suffix = v.suffix, old = not recent or nil }
                if v.price <= cap then
                    out[#out + 1] = source
                elseif dear then
                    source.dear = true
                    cut = cut or {}
                    cut[#cut + 1] = source
                end
            end
        end
    end
    return out, loading, cut
end
Sources.Of = ns.Measure.Timed("Sources.Of", Sources.Of)

-- How many items each optional addon gave a source for (the debug dump's).
function Sources.Counts()
    local n = { loot = 0, dungeonQuests = 0, chainQuests = 0, crafted = 0 }
    local j = Journal()
    for _ in pairs(j.loot) do n.loot = n.loot + 1 end
    for _ in pairs(j.quests) do n.dungeonQuests = n.dungeonQuests + 1 end
    for _ in pairs(Chains().quests) do n.chainQuests = n.chainQuests + 1 end
    for _ in pairs(Crafted() or {}) do n.crafted = n.crafted + 1 end
    return n
end
