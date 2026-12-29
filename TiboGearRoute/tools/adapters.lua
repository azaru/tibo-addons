-- Development tool, not part of the addon: checks TiboHub's Registry and its
-- Prices, Scores and Crafting surfaces and providers against
-- tools/fakes.lua, the parts the golden run doesn't reach: two subscribers
-- at once, the functions only a second addon calls (listed counts, suffix
-- labels, scoring both armor types, wish lists and totals), the scores'
-- signature, SkillUp's Subscribe and RequiredMaterials, several providers
-- of one surface (their order, one that lacks a function, Prices asking the
-- next for an item, an age only from the price's provider, the price chain
-- of Auctionator, TradeSkillMaster and AHledger through stand-ins (which
-- answers, Source and Credit naming it, whether it dates its prices and a
-- bundled table, no age from the last two, a caller's skip set), Sales' credit
-- from the one that gives rows, an auction house provider with one
-- function, every provider's state), Sales' evidence from every provider at
-- once (AHledger and TradeSkillMaster through stand-ins, present, missing and
-- raising, TradeSkillMaster's fractions through its whole-number API and
-- the player's own record, and made-up providers: two raising, one with
-- only Row),
-- What's Training's recipe sources behind SkillUp's (through stand-ins of its
-- data and the game's addon calls: loaded on demand, each kind of source,
-- names, alone, missing, a failed load), Travel's Mapzeroth provider through
-- a stand-in (seconds only from the player, Has, Tour, present, missing, an
-- older API, raising, before login, in combat) and Shortest Path Forever's
-- ahead of it, Scores' Pawn provider through stand-ins of its functions
-- (behind Forever Leveling BiS and never asked, alone, a scale hidden, bad
-- input never reaching it, before it is ready, raising, its signature),
-- Inventory's Syndicator and DataStore providers through stand-ins of their
-- APIs (each alone, both with Syndicator answering, neither, a DataStore
-- module missing, before ready then ready with OnChange firing, a bad item,
-- raising, a faction or realm that can't be told, the same character keyed
-- the same by both, with regional names and without), CraftCost and GearPlan
-- with no
-- provider and CraftCost with a made-up one, and each of the three surfaces
-- with its addon missing.
-- Exits non-zero on the first failure.
-- Usage (from TiboGearRoute/, needs LuaJIT or Lua 5.1):
--   luajit tools/adapters.lua
-- License: GPL-3.0-or-later.

local Fake = dofile("tools/fakes.lua")
Fake.All()
for line in io.lines("../TiboHub/TiboHub.toc") do
    if line:match("%.lua$") then assert(loadfile("../TiboHub/" .. line))("TiboHub", {}) end
end
local D = TiboHub

local checks = 0
local function Is(got, want, what)
    checks = checks + 1
    if got ~= want then error(("%s: got %s, want %s"):format(what, tostring(got), tostring(want)), 2) end
end

---------------------------------------------------------------- registry

Is(D.Scores.Status({ minVersion = 4 }).state, "ok", "BiS v6 for 4")
Is(D.Scores.Status({ minVersion = 7 }).state, "old", "BiS v6 for 7")
Is(D.Scores.Status().version, "1.16.1", "BiS addon version")
Is(D.Scores.Status().apiVersion, 6, "BiS API version")
Is(D.Prices.Status().state, "ok", "Auctionator")
Is(D.Crafting.Status().name, "SkillUp Forever", "SkillUp name")
Is(D.Crafting.Version(), "1.13.0", "SkillUp version")
Is(#D.Registry.Providers("prices"), 3, "three price providers: Auctionator, TradeSkillMaster, AHledger")
local questie = { key = "QuestieDB", name = "QuestieDB", Api = function() return ItemDB end }
Is(D.Registry.Status(questie).state, "ok", "a descriptor of the caller's own")

Is(D.Has("scores.Totals"), true, "BiS v6 gives totals")
do
    local totals = ForeverLevelingBiS_API.GetTotals
    ForeverLevelingBiS_API.GetTotals = nil
    Is(select(2, D.Has("scores.Totals")), "old", "...an older one doesn't")
    ForeverLevelingBiS_API.GetTotals = totals
end

---------------------------------------------------------------- prices

Fake.callers = {}
Is(D.Prices.Price("SecondAddon", 1401), 24000, "price")
Is(D.Prices.Age("SecondAddon", 1402), 1, "age")
Is(Fake.callers.SecondAddon, true, "the caller's name passed on")
local heard = {}
Is(D.Prices.OnChanged("FirstAddon", function() heard[#heard + 1] = "first" end), true, "first price subscriber")
Is(D.Prices.OnChanged("SecondAddon", function() heard[#heard + 1] = "second" end), true, "second price subscriber")
for _, fn in ipairs(Fake.dbUpdates) do fn() end
Is(table.concat(heard, ","), "first,second", "both price subscribers called")
local ids = D.Prices.ItemIds()
table.sort(ids)
Is(table.concat(ids, ","), "1001,1103,1302,1401,1402,1404,4008", "priced item IDs (no suffix keys)")
Is(D.Prices.Listed(1401), 5, "listed: the latest day's count")
Is(D.Prices.Listed(4242), nil, "listed: never seen")
Is(D.Prices.LastScan(), 1699990000, "last full scan")
local variants, counts = D.Prices.Variants()
Is(#variants[1402], 2, "two suffixes of 1402 (the unknown index left out)")
Is(counts.variants, 2, "variant count")
local price, age = D.Prices.VariantPrice(1402, 12722)
Is(price, 15000, "suffix price by bonus ID")
Is(age, 1, "suffix age by bonus ID")
Is(D.Prices.VariantPrice(1402, 12723), nil, "a suffix never seen")
Is(D.Prices.SuffixLabel(12722), "of the Bear", "suffix label")
Is(D.Prices.SuffixLabel(1), nil, "not a suffix")
Is(D.Prices.ItemString(1402, 12722), "item:1402::::::::::::1:12722", "suffix item string")
Is(D.Prices.Source("SecondAddon", 1401).key, "Auctionator", "Source: Auctionator's price")
Is(D.Prices.Credit("SecondAddon", 1401), nil, "...which asks for no credit")
Is(D.Prices.Source("SecondAddon", 4242), nil, "Source: no price, no one")

---------------------------------------------------------------- price chain

-- (TradeSkillMaster and AHledger through stand-ins of their APIs, taken away
-- at the end of the section; TradeSkillMaster's DBMinBuyout for "i:<itemID>",
-- rounded to a whole number and nil for 0, as its API does)
do
    local minBuyout = { [1401] = 11, [4242] = 333.4, [4343] = 0 }
    local chainTsm = { GetCustomPriceValue = function(source, item)
        local id = type(source) == "string" and type(item) == "string" and tonumber(item:match("^i:(%d+)$"))
        if not id then error("Invalid argument") end
        local value = source == "DBMinBuyout" and minBuyout[id]
        value = value and math.floor(value + 0.5)
        if value and value > 0 then return value end
        return nil, "no value"
    end }
    local chainLedger = { CREDIT = "ledger credit", GetPrice = function(itemID)
        return ({ [1401] = { minBuyout = 22, updated = 1699990000 }, [4242] = { minBuyout = 44, snapshot = true },
            [4343] = { minBuyout = 55, updated = 1699990000 }, [4444] = { quantity = 3 } })[itemID]
    end }
    local order = {}
    for i, p in ipairs(D.Registry.Providers("prices")) do order[i] = p.key end
    Is(table.concat(order, ","), "Auctionator,TradeSkillMaster,AHledger", "price providers in order")
    TSM_API, AHledgerAPI = chainTsm, chainLedger
    Is(D.Prices.Price("SecondAddon", 1401), 24000, "all three: Auctionator's price")
    Is(D.Lists.Line("My: list", { { itemID = 2589, count = 20 }, { itemID = 4289, count = 2 } }),
        "AHL-LIST:1:My  list:2589x20,4289x2", "a list as AHledger's line")
    Is(D.Lists.Line("Empty", {}), nil, "...none of nothing")
    Is(D.Lists.How(), "/ahl list import", "...and where it goes")
    Is(D.Prices.Source("SecondAddon", 1401).name, "Auctionator", "...Source names it")
    Is(D.Prices.Age("SecondAddon", 1402), 1, "...and its age")
    Is(D.Prices.Price("SecondAddon", 4242), 333, "Auctionator has none: TradeSkillMaster's, rounded")
    local source = D.Prices.Source("SecondAddon", 4242)
    Is(source.key .. "/" .. source.name, "TradeSkillMaster/TradeSkillMaster", "...Source names it")
    Is(D.Prices.Credit("SecondAddon", 4242), nil, "...no credit")
    local fakeAge = Auctionator.API.v1.GetAuctionAgeByItemID
    Auctionator.API.v1.GetAuctionAgeByItemID = function() return 5 end
    Is(D.Prices.Age("SecondAddon", 4242), nil, "...no age, though Auctionator's Age answers for any item")
    Auctionator.API.v1.GetAuctionAgeByItemID = fakeAge
    Is(D.Prices.Price("SecondAddon", 4343), 55, "TradeSkillMaster's 0 (nil): AHledger's")
    Is(D.Prices.Source("SecondAddon", 4343).key, "AHledger", "...Source names it")
    Is(D.Prices.Credit("SecondAddon", 4343), "ledger credit", "...with its credit")
    Is(D.Prices.Age("SecondAddon", 4343), nil, "...no age from its table's date")
    Is(D.Prices.Source("SecondAddon", 4343).dated, false, "...Source says it gives no dates")
    Is(D.Prices.Source("SecondAddon", 4343).bundled, nil, "...nor is it its bundled table")
    Is(D.Prices.Source("SecondAddon", 1401).dated, true, "Auctionator's price: dated")
    Is(D.Prices.Source("SecondAddon", 4242).dated, false, "TradeSkillMaster's: not dated")
    -- (skip: a caller leaving providers out, as its player switched them off)
    local skipTsm = { TradeSkillMaster = true }
    Is(D.Prices.Price("SecondAddon", 4242, skipTsm), 44, "TradeSkillMaster skipped: AHledger's")
    source = D.Prices.Source("SecondAddon", 4242, skipTsm)
    Is(source.key, "AHledger", "...Source names it")
    Is(source.bundled, true, "...from the table it ships with")
    Is(D.Prices.Credit("SecondAddon", 4242, skipTsm), "ledger credit", "...with its credit")
    Is(D.Prices.Age("SecondAddon", 4242, skipTsm), nil, "...no age")
    Is(D.Prices.Price("SecondAddon", 1401, { Auctionator = true }), 11, "Auctionator skipped: TradeSkillMaster's")
    Is(D.Prices.Age("SecondAddon", 1401, { Auctionator = true }), nil, "...not Auctionator's age")
    Is(D.Prices.Price("SecondAddon", 4242, { TradeSkillMaster = true, AHledger = true }), nil, "both skipped: none")
    Is(D.Prices.Source("SecondAddon", 4242, { TradeSkillMaster = true, AHledger = true }), nil, "...no Source")
    Is(D.Prices.Price("SecondAddon", 4242, {}), 333, "an empty skip: as without")
    Is(D.Prices.Price("SecondAddon", 4444), nil, "an AHledger row without minBuyout: no price")
    Is(D.Prices.Source("SecondAddon", 4444), nil, "...no one")
    Is(D.Prices.Listed(4444), nil, "...nor listed: neither gives Listed")
    local saved = Auctionator
    Auctionator = nil
    Is(D.Prices.Price("SecondAddon", 1401), 11, "without Auctionator: TradeSkillMaster's")
    Is(D.Prices.Source("SecondAddon", 1401).key, "TradeSkillMaster", "...Source names it")
    Is(D.Prices.Ok(), true, "...a price provider is loaded")
    Is(D.Prices.Provider().key, "TradeSkillMaster", "...the first loaded")
    TSM_API = nil
    Is(D.Prices.Price("SecondAddon", 1401), 22, "without both: AHledger's")
    Is(D.Prices.Source("SecondAddon", 1401).key, "AHledger", "...Source names it")
    Is(D.Prices.Credit("SecondAddon", 1401), "ledger credit", "...with its credit")
    Is(D.Prices.Age("SecondAddon", 1401), nil, "...no age")
    TSM_API = chainTsm
    chainTsm.GetCustomPriceValue = function() error("TSM stand-in raising") end
    Is(D.Prices.Price("SecondAddon", 1401), 22, "TradeSkillMaster raising: caught, AHledger's")
    TSM_API, AHledgerAPI = nil, nil
    Is(D.Prices.Price("SecondAddon", 1401), nil, "nothing loaded: no price")
    Is(D.Prices.Source("SecondAddon", 1401), nil, "...no Source")
    Is(D.Prices.Credit("SecondAddon", 1401), nil, "...no credit")
    Is(D.Prices.Age("SecondAddon", 1401), nil, "...no age")
    Is(D.Prices.Ok(), false, "...no price provider")
    Auctionator = saved
end

---------------------------------------------------------------- scores

heard = {}
Is(D.Scores.OnChanged(function() heard[#heard + 1] = "first" end), true, "first score subscriber")
Is(D.Scores.OnChanged(function() heard[#heard + 1] = "second" end), true, "second score subscriber")
ForeverLevelingBiS_API.Fire()
Is(table.concat(heard, ","), "first,second", "both score subscribers called")
local score, loading = D.Scores.Score(1009)
Is(score, nil, "a score still loading")
Is(loading, true, "...says so")
Is(select("#", D.Scores.Score(1001)), 1, "a score alone")
Is(D.Scores.Spec(), "Arms", "spec")
Is(#D.Scores.SpecLines(), 2, "two spec lines")
-- (what changes scores without OnChanged: a cache's key)
local signature = D.Scores.Signature()
Is(signature, "Tester-Realm|20|humanoid|nil|{item={1007=Raid Trinket}}|nil", "signature")
ForeverLevelingBiSDB.chars["Tester-Realm"].target = "beast"
Is(D.Scores.Signature() ~= signature, true, "the signature follows the Enemy type")
ForeverLevelingBiSDB.chars["Tester-Realm"].target = "humanoid"
ForeverLevelingBiSDB.chars["Tester-Realm"].biome = { place = "snowy", time = "night" }
Is(D.Scores.Signature(), "Tester-Realm|20|humanoid|{place=snowy,time=night}|{item={1007=Raid Trinket}}|nil",
    "...and the Biome pick")
ForeverLevelingBiSDB.chars["Tester-Realm"].biome = nil
Fake.level = 21
Is(D.Scores.Signature() ~= signature, true, "...and the level")
Fake.level = 20
Is(D.Scores.Signature(), signature, "...and comes back")
Is(#D.Scores.WishList(), 2, "the open wish list")
Is(D.Scores.WishList()[2].itemString, "item:1402::::::::::::1:12722", "a wished suffix")
Is(D.Scores.WishLists()[2].items[1].by, "Alt", "an account list's item, by whom")
Is(D.Scores.Totals(2).worn, 30, "the off spec's worn total")
Is(D.Scores.Totals(9), nil, "no such line")
Is(D.Scores.EnchantScore(nil, "Arms", 29, "twohand", 20034), 7, "an enchant at another level")
Is(D.Scores.EnchantScore(nil, "Arms", 19, "dualwield", 20034, true), 3, "...in the off hand")
Is(D.Scores.EnchantScore(nil, "Arms", 19, "twohand", 1), nil, "...one it can't price")
Is(D.Scores.DropChances(1101)["Rhahk'Zor"], 33.3, "how often a boss drops an item")
Is(D.Scores.DropChances(1103)[D.Dungeons.TRASH], 2.5, "...a dungeon's ordinary enemies")
Is(D.Scores.DropChances(1102), nil, "...with no percent")
Is(D.Scores.DropChances(1), nil, "...an item it doesn't know")
heard = {}
Is(D.Scores.OnWishListChanged(function() heard[#heard + 1] = "first" end), true, "first wish list subscriber")
Is(D.Scores.OnWishListChanged(function() heard[#heard + 1] = "second" end), true, "second wish list subscriber")
ForeverLevelingBiS_API.FireWishList()
Is(table.concat(heard, ","), "first,second", "both wish list subscribers called")

-- (1202, cloth, is an upgrade only while the character's own armor filter,
-- which comes before the account's old switch, lets it wear lighter armor)
local api, db = ForeverLevelingBiS_API, ForeverLevelingBiSDB
local entry = db.chars["Tester-Realm"]
Is(D.Scores.BothArmorTypes(), true, "both armor types")
local gain, lighter = D.Scores.GainAnyArmor(1202)
Is(gain, 0.75, "gain with any armor")
Is(lighter, true, "only lighter armor makes it one")
Is(entry.armorOn, false, "the character's filter put back")
Is(db.classArmorOnly, true, "the account's switch put back")
entry.armorOn = true
Is(D.Scores.Gain(1202), nil, "no gain with class armor only")
Is((D.Scores.GainAnyArmor(1202)), 0.75, "gain with any armor, the filter on")
Is(entry.armorOn, true, "the filter put back on")
local Gain = api.GetGain
api.GetGain = function() if entry.armorOn == false then error("boom") end return 1 end
Is(D.Scores.GainAnyArmor(1202), nil, "an error in the second call")
Is(entry.armorOn, true, "the filter put back after an error")
api.GetGain = Gain
entry.armorOn = false
ForeverLevelingBiSChar = nil
Is(D.Scores.BothArmorTypes(), false, "the character's entry not found")
ForeverLevelingBiSChar = { key = "Tester-Realm" }
ForeverLevelingBiSDB = nil
Is(D.Scores.BothArmorTypes(), false, "no setting to flip")
Is(D.Scores.GainAnyArmor(1001), 6.5, "one way only")
Is(D.Scores.Signature(), nil, "no signature without the saved variables")
Fake.BiS(5)
Is(D.Scores.WishList(), nil, "no wish list before API 6")
Is(D.Scores.Totals(1), nil, "no totals before API 6")
Is(D.Scores.EnchantScore(nil, "Arms", 19, "twohand", 20034), nil, "no enchant score before API 6")
Is(D.Scores.DropChances(1101), nil, "...nor drop chances")
Is(D.Scores.PvPWeights(nil, "Arms", "twohand"), nil, "no PvP build's weights before API 9")
Is(D.Scores.PvPEnchantScore(nil, "Arms", "twohand", 1328948), nil, "...nor its enchants' scores")
Fake.BiS(9)
Is(D.Scores.PvPWeights(nil, "Arms", "twohand").sta, 2, "a PvP build's weights")
Is(D.Scores.PvPWeights(nil, "Protection", "shield"), nil, "...a spec with none")
Is(D.Scores.PvPEnchantScore(nil, "Arms", "twohand", 1328948), 40, "an enchant's score for a PvP build")
Is(D.Scores.EnchantScore(nil, "Arms", 19, "twohand", 1328948), nil, "...which the spec alone doesn't price")
Fake.BiS(5)
Is(D.Scores.OnWishListChanged(print), false, "no wish list subscription before API 6")

---------------------------------------------------------------- crafting

Is(D.Crafting.Supports("Recipes"), true, "SkillUp has Recipes")
Is(D.Crafting.Supports("RecipeSources"), false, "this older SkillUp lacks RecipeSources")
Is(D.Crafting.RecipeSources(3001), nil, "...so it answers nil")
Is(#D.Crafting.Recipes(), 9, "recipes")
Is(D.Crafting.Knows("Tester-Realm", 3001), true, "knows")
Is(D.Crafting.RecipeRequirement(3003).skill, 125, "requirement")
Fake.skillUpLoading = true
local recipes, why = D.Crafting.Recipes()
Is(recipes, nil, "recipes while loading")
Is(why, "loading", "...and why")
Fake.skillUpLoading = false
Is(D.Crafting.Supports("Subscribe"), false, "this older SkillUp lacks Subscribe")
Is(D.Crafting.Subscribe(print), nil, "...so it answers nil")
Is(D.Crafting.Supports("RequiredMaterials"), false, "this older SkillUp lacks RequiredMaterials")
Is(D.Crafting.RequiredMaterials(3001, 1), nil, "...so it answers nil")
Fake.SkillUp(true, true)
Fake.CraftCosts()
local materials = D.Crafting.RequiredMaterials(3015, 2)
Is(#materials, 2, "RequiredMaterials, today's SkillUp")
Is(materials[2].itemID .. " x" .. materials[2].count, "9006 x2", "...for two crafts")
local noMaterials, whyNot = D.Crafting.RequiredMaterials(3016, 1)
Is(noMaterials, nil, "...none listed")
Is(whyNot, "none", "...and why")
Is(D.Crafting.Supports("RecipeSources"), true, "a recent SkillUp has RecipeSources")
Is(D.Crafting.RecipeSources(3009).itemID, 4009, "...and answers it")
heard = {}
local unsubscribe = D.Crafting.Subscribe(function(changes) heard[#heard + 1] = tostring(changes.professions) end)
Is(type(unsubscribe), "function", "Subscribe gives the way out")
Fake.CraftingChanged()
Is(table.concat(heard, ","), "true", "the subscriber told")
unsubscribe()
unsubscribe()
Fake.CraftingChanged()
Is(#heard, 1, "...and no more once unsubscribed (twice is safe)")

---------------------------------------------------------------- What's Training's recipe sources

-- (WhatsTraining_RecipeSources through stand-ins of its data, its names and
-- the game's addon calls, all taken away at the end: loadable and not
-- loaded, loaded by the provider when first asked, an entry in each source
-- kind its data has; behind SkillUp, alone, missing, and a load that fails
-- last, since the provider doesn't try again)
do
    local addOns, wt = C_AddOns, "WhatsTraining_RecipeSources"
    local parentLoaded, loadable, gives, loads = true, false, true, 0
    local data = { sources = {
        { kind = "npc", id = 801, name = "Smith Argus", side = "Alliance",
            places = { { area = 12, map = 1429, pins = { 41.2, 65.8 } } } },
        { kind = "npc", id = 806, name = "Horde Smith", side = "Horde", places = { { area = 40 } } },
        { kind = "object", id = 9001, name = "Dusty Chest", places = { { area = 12 } } },
        { kind = "item", id = 9002, name = "Old Satchel" },
        { kind = "container", id = 9003, name = "Footlocker" },
        { kind = "npc", id = 901, name = "Defias Smith", places = { { area = 40, map = 1436, cells = { 1, 2 } } } },
        { kind = "npc", id = 902 },
    }, recipes = {
        [3001] = { trainers = { 1 } },
        [3002] = { vendors = { 1, 2, 3, 7 }, quests = { { name = "Smithing Trial", level = 20, alternatives = {
            { id = 505, sides = { "Alliance" } }, { id = 506, sides = { "Horde" } }, { areas = { 12 } } } } } },
        [3003] = { drops = { { category = "world", levels = { 20, 30 } }, { category = "boss", instance = 1, sources = { 6 } },
            { category = "object", sources = { 3 } }, { category = "container", sources = { 5 } },
            { category = "zone", area = 40, method = "fishing" },
            { category = "specific", method = "pickpocket", sources = { 4, 6 } } } },
        [3004] = { vendors = { 1 } },
    } }
    C_AddOns = setmetatable({
        IsAddOnLoaded = function(name) return name == "WhatsTraining" and parentLoaded end,
        IsAddOnLoadable = function(name) return name == wt and loadable end,
        LoadAddOn = function(name)
            loads = loads + 1
            if name == wt and loadable and gives then WhatsTraining_RecipeSourcesData = data end
            return gives
        end }, { __index = addOns })
    Is(D.Crafting.RecipeSources(3009).itemID, 4009, "SkillUp's answer")
    Is(select(3, D.Crafting.RecipeSources(3009)).name, "SkillUp Forever", "...which its third value names")
    Is(D.Crafting.RecipeSources(3004).drops[1].name, "Defias Smith", "...SkillUp's for a recipe both know")
    Is(loads, 0, "...What's Training's never loaded for them")
    local where, why = D.Crafting.RecipeSources(3002)
    Is(where == nil and why, "none", "not loadable: SkillUp's none")
    loadable = true
    InCombatLockdown = function() return true end
    where, why = D.Crafting.RecipeSources(3002)
    Is(where == nil and why, "loading", "loadable, in combat: loading")
    Is(loads, 0, "...not loaded in combat")
    InCombatLockdown = nil
    where = D.Crafting.RecipeSources(3002)
    Is(loads, 1, "SkillUp has none: What's Training's loaded once asked")
    Is(where.itemID, nil, "...no pattern item")
    Is(select(3, D.Crafting.RecipeSources(3002)).key, wt, "...the third value names it")
    Is(select("#", D.Crafting.RecipeSources(3001)), 2, "no answer: no third value")
    Is(#where.vendors, 2, "...the NPC vendors with a name (an object and a nameless NPC left out)")
    Is(where.vendors[1].npcID .. " " .. where.vendors[1].name .. ", " .. where.vendors[1].zone, "801 Smith Argus, Elwynn Forest",
        "...a vendor, its zone by area")
    Is(where.vendors[1].usable, true, "...of the player's faction")
    Is(where.vendors[2].usable, false, "...and one of the other")
    Is(#where.quests, 2, "...each quest alternative with an ID")
    Is(where.quests[1].questID .. " " .. where.quests[1].title, "505 Smithing Trial", "...a quest")
    Is(where.quests[2].usable, false, "...the other faction's alternative")
    WhatsTraining_RecipeSourcesNames = { npc = { [801] = "Herrero Argus" }, quest = { [505] = "Prueba de herrería" } }
    where = D.Crafting.RecipeSources(3002)
    Is(where.vendors[1].name, "Herrero Argus", "names in the client's language")
    Is(where.quests[1].title, "Prueba de herrería", "...quest titles too")
    Is(where.vendors[2].name, "Horde Smith", "...English where it has none")
    Is(data.sources[1].name, "Smith Argus", "...its data not written into")
    WhatsTraining_RecipeSourcesNames = nil
    where = D.Crafting.RecipeSources(3003)
    Is(where.world, true, "a world drop")
    Is(#where.drops, 2, "...drops only from NPCs (objects, items, containers and fishing left out)")
    Is(where.drops[1].npcID .. " " .. where.drops[1].zone, "901 Westfall", "...a boss")
    Is(where.drops[1].usable, true, "...either faction's")
    Is(where.drops[1].chance, nil, "...no drop chance")
    for _, id in ipairs({ 3003, 3002 }) do
        for _, list in ipairs({ "vendors", "quests", "drops" }) do
            for _, row in ipairs(D.Crafting.RecipeSources(id)[list]) do
                Is(type(row.name or row.title), "string", "every row has a name (callers format it)")
            end
        end
    end
    where, why = D.Crafting.RecipeSources(3001)
    Is(where == nil and why, "none", "only trainers: no pattern source")
    where, why = D.Crafting.RecipeSources(4242)
    Is(where == nil and why, "none", "a recipe neither knows")
    Is(loads, 1, "...loaded once")
    Fake.skillUpLoading = true
    where, why = D.Crafting.RecipeSources(3002)
    Is(where == nil and why, "loading", "SkillUp still loading: never past it")
    Fake.skillUpLoading = false
    local skillUp = SkillUpForever
    SkillUpForever = nil
    Is(D.Crafting.RecipeSources(3002).vendors[1].npcID, 801, "without SkillUp: What's Training's")
    Is(D.Crafting.Provider("RecipeSources").key, wt, "...which Provider names")
    Is(D.Crafting.Supports("Recipes"), false, "...and nothing else of Crafting")
    Is(D.Crafting.Provider("Recipes"), nil, "...no one answers Recipes")
    SkillUpForever = skillUp
    WhatsTraining_RecipeSourcesData, parentLoaded = nil, false
    where, why = D.Crafting.RecipeSources(3002)
    Is(where == nil and why, "none", "What's Training not loaded: SkillUp's none")
    Is(loads, 1, "...nothing loaded")
    parentLoaded, gives = true, false
    where, why = D.Crafting.RecipeSources(3002)
    Is(where == nil and why, "none", "a load that gives no data: none")
    D.Crafting.RecipeSources(3002)
    Is(loads, 2, "...not tried again")
    Is(D.Crafting.Provider("RecipeSources").key, "SkillUpForever", "...nor asked")
    C_AddOns = addOns
end

---------------------------------------------------------------- several providers

-- (made-up providers, loaded only while `fakesOn`: none is left for the
-- checks below; `absent` lists those whose addon is not loaded)
local R = D.Registry
local fakesOn, absent = true, { Absent = true }
local function Provider(key, priority, functions)
    functions.key, functions.name, functions.priority = key, key, priority
    function functions.Api() if fakesOn and not absent[key] then return {} end end
    return functions
end
local T = {}
local Live, Each = R.Surface("test", T)
local function Keys(iterator)
    local keys = {}
    for p in iterator do keys[#keys + 1] = p.key end
    return table.concat(keys, ",")
end
Is(R.Pick("test"), nil, "a surface with no provider")
Is(Live(), nil, "...none live")
Is(T.Provider(), nil, "...none to name")
Is(#T.Statuses(), 0, "...no states")
R.Add("test", Provider("Absent", nil, { Name = function() return "absent" end }))
R.Add("test", Provider("Partial", nil, { Other = function() return "partial" end }))
R.Add("test", Provider("Second", nil, { Name = function() return "second" end }))
fakesOn = false
local first, isLive = R.Pick("test")
Is(first.key, "Absent", "none loaded: Pick names the first")
Is(isLive, false, "...as not live")
Is(Live("Name"), nil, "none loaded: no one has Name")
Is(T.Provider().key, "Absent", "none loaded: Provider names the first")
Is(T.Provider("Name"), nil, "...and none that answers Name")
fakesOn = true
Is(Live().key, "Partial", "the first one's addon absent: the next")
Is(Live("Name").key, "Second", "...and the next lacking Name: the one after")
Is(Keys(Each("Name")), "Second", "the loaded ones with Name")
absent.Absent = nil
Is(Keys(Each("Name")), "Absent,Second", "...its addon loaded, the first too")
absent.Absent = true
local asked = {}
R.Add("test", Provider("Asked", 1, {
    Supports = function(name) asked[#asked + 1] = name return name == "Other" end,
    Name = function() return "asked" end, Other = function() return "asked" end }))
R.Add("test", Provider("Late", 1, { Name = function() return "late" end }))
R.Add("test", Provider("Low", -1, { Name = function() return "low" end }))
local order = {}
for i, p in ipairs(R.Providers("test")) do order[i] = p.key end
Is(table.concat(order, ","), "Asked,Late,Absent,Partial,Second,Low", "by priority, equal ones as added")
Is(Live().key, "Asked", "the first by priority")
Is(Live("Other").key, "Asked", "one with Supports, for what it supports")
Is(Live("Name").key, "Late", "...not for what it doesn't, though it has the function")
Is(table.concat(asked, ","), "Other,Name", "...asked through Supports")
Is(Keys(Each("Name")), "Late,Second,Low", "the loaded ones with Name, in order")
Is(T.Provider("Name").key, "Late", "Provider: the one that answers Name")
Is(T.Provider("Other").key, "Asked", "...and Other")
Is(T.Provider("Nothing"), nil, "...none for a function no one has")
local states = {}
for i, status in ipairs(T.Statuses()) do states[i] = status.key .. "=" .. status.state end
Is(table.concat(states, ","), "Asked=ok,Late=ok,Absent=absent,Partial=ok,Second=ok,Low=ok",
    "every provider's state, in order")
Is(T.Statuses()[1].surface, "test", "...each its own Status")
Is(T.Statuses() ~= T.Statuses(), true, "...a new list each call")
Is(T.Status().key, "Asked", "Status: still the first loaded one only")

-- (the rules a surface gives: a surface of made-up providers, some too old
-- (Has false), `reason` what the first says when it has no answer)
do
    local U, reason, on = {}, "none", { A = true, B = true }
    local LiveU, _, AskU = R.Surface("rules", U, { fill = { "Fact" }, with = { Detail = "List" }, own = { "Own" },
        from = { Work = { "Fact", "List" } }, can = { fly = { "Fly" }, swim = {} } })
    local function Made(key, functions)
        functions.key, functions.name = key, "Addon " .. key
        function functions.Api() if on[key] then return { old = on[key] == "old" } end end
        function functions.Has(api) return not api.old end
        function functions.Old(api) return api.old end
        R.Add("rules", functions)
        return functions
    end
    function U.Fact(...) return AskU("Fact", ...) end
    function U.List() return AskU("List") end
    function U.Detail() return AskU("Detail") end
    function U.Fly() return AskU("Fly") end
    function U.Work() end
    function U.Own() end
    function U.Has(name)
        local p = LiveU("Fly") or R.Pick("rules")
        return p.Capable ~= nil and p.Capable(name)
    end
    Is(select(2, D.Has("rules.Fact")), "absent", "a feature no addon is known to give")
    Is(D.Source("rules.Fact"), nil, "...no one to name")
    Made("A", { Fact = function(id) if id == 1 then return "a", nil, "third" end return nil, reason end,
        List = function() return "a's" end, Fly = function() return "a flies" end,
        Capable = function(name) return name == "fly" end })
    local b = Made("B", { Fact = function(id, x) if id ~= 9 then return "b" .. tostring(x) end return nil, "b's" end,
        Detail = function() return "b's" end, List = function() return "b's" end, Late = function() end })
    Is(select("#", U.Fact(1)) .. select(3, U.Fact(1)), "3third", "fill: every value of the first's answer")
    Is(U.Fact(2, "x"), "bx", "...nil: the next one's, its arguments passed on")
    Is(select(2, U.Fact(9)), "none", "...neither: the first's reason")
    reason = "loading"
    Is(U.Fact(2), nil, "...never past loading")
    Is(select(2, U.Fact(2)), "loading", "...which it says")
    reason = "none"
    Is(U.Detail(), nil, "with: not from another than List's")
    Is(D.Has("rules.Detail"), false, "...nor is it a feature then")
    Is(D.Has("rules.List"), true, "a feature an addon answers")
    Is(D.Has("rules.Work") and D.Has("rules.Own") and D.Has("rules"), true, "the surface's own work, and the surface")
    Is(D.Has("rules.fly") and D.Has("rules.Fly"), true, "a capability, and the function that needs it")
    Is(select(2, D.Has("rules.swim")), "unsupported", "a capability it lacks")
    Is(select(2, D.Has("rules.Nothing")), "unknown", "a function the surface has not")
    Is(select(2, D.Has("rules.Status")), "unknown", "...nor one that only tells about it")
    Is(select(2, D.Has("nowhere.Fact")), "unknown", "...nor a surface there is not")
    on.A = "old"
    Is(U.List(), "b's", "the first too old: the next that serves")
    Is(U.Detail(), "b's", "...with its detail")
    Is(R.Pick("rules").key .. D.Source("rules.List").key, "BB", "...which Pick and Source name")
    Is(select(2, D.Has("rules.Fly")), "old", "only one too old has it")
    Is(D.Source("rules.Fly").state .. D.Source("rules.Fly").key, "oldA", "...which Source names")
    Is(U.Fly(), "a flies", "...still asked: it guards itself")
    on.A = nil
    Is(select(2, D.Has("rules.Fly")), "absent", "its addon gone")
    Is(D.Source("rules.Fly").name, "Addon A", "...named, to install")
    on.A = true
    Is(D.Source("rules.List").key .. D.Source("rules.List", { A = true }).key, "AB", "Source leaves out one switched off")
    Is(table.concat({ D.SourceKey("rules.List", { A = true }) }, " "), "B Addon B ok", "...SourceKey the same")
    on.A = nil
    Is(D.Source("rules.List", { B = true }).key, "B", "...unless no other answers")
    b.Loading = function() return true end
    b.Credit = function() return "by B" end
    Is(select(2, D.Has("rules.List")), "loading", "there, its data still coming")
    Is(D.Source("rules.List").credit, "by B", "the credit line it asks for")
    Made("B", { List = function() end }) -- (a second table of one addon)
    local names = {}
    for i, source in ipairs(D.Sources("rules.List")) do names[i] = source.key .. "=" .. source.state end
    Is(table.concat(names, ","), "A=absent,B=ok", "every source, each addon once")
    Is(D.Features()["rules.List"], true, "Features: one there")
    Is(D.Features()["rules.Fly"], false, "...one not")
    Is(D.Features()["rules.swim"], false, "...a capability")
    Is(D.Features()["rules.Status"], nil, "...only features")

    -- (listeners: told of what changed, on an addon loading or registering)
    local events, script = {}, nil
    local Create = CreateFrame
    CreateFrame = function()
        return { RegisterEvent = function(_, event) events[event] = true end,
            SetScript = function(_, _, func) script = func end }
    end
    local told, handled = {}, nil
    local Handler = geterrorhandler
    geterrorhandler = function() return function(err) handled = err end end
    Is(D.OnFeatures("Asker"), false, "OnFeatures: no function")
    Is(D.OnFeatures("Asker", function(changed) told[#told + 1] = changed end), true, "OnFeatures")
    Is(D.OnFeatures("Another", function() error("made-up listener") end), true, "...a second listener")
    CreateFrame = Create
    Is(events.ADDON_LOADED and events.PLAYER_LOGIN, true, "...listening to addons loading")
    script()
    Is(#told, 0, "nothing changed: not told")
    on.A = true
    script()
    Is(#told, 1, "an addon loaded: told once")
    Is(told[1]["rules.Fly"], true, "...of the feature that came")
    Is(told[1]["rules.List"], nil, "...not of one that was there")
    Is(handled ~= nil, true, "a listener's error to the handler, the others still told")
    Made("C", { Fly = function() end, Detail = function() end })
    Is(#told, 1, "a provider that adds nothing: not told")
    on.A, on.B, on.C = nil, nil, nil
    script()
    Is(told[2].rules, false, "all gone: told so")
    geterrorhandler = Handler
end

-- (every feature an addon of this repository names is one there is: a
-- misspelt one would read as missing for ever)
do
    local named = 0
    for _, folder in ipairs({ "TiboCraftProfit", "TiboGearRoute", "TiboRoleBind", "TiboQoL" }) do
        for file in io.lines("../" .. folder .. "/" .. folder .. ".toc") do
            file = file:gsub("\\", "/"):match("^([^#].-%.lua)%s*$")
            local open = file and assert(io.open("../" .. folder .. "/" .. file, "rb"))
            for key, name in (open and open:read("*a") or ""):gmatch('"(%l+)%.(%a+)"') do
                if R.surfaces[key] then
                    named = named + 1
                    Is(select(2, D.Has(key .. "." .. name)) ~= "unknown", true,
                        folder .. "/" .. file .. ": feature " .. key .. "." .. name)
                end
            end
            if open then open:close() end
        end
    end
    Is(named > 20, true, "the addons' features found: " .. named)
end

-- (the vendors of both kinds of addon in one list; an item's usual price by
-- its days)
do
    local List, Sellers, Sources = D.Vendors.List, D.Vendors.Sellers, D.Crafting.RecipeSources
    local Describe, History = D.Vendors.Describe, D.Prices.History
    D.Vendors.Sellers = function(id) return id == 1 and { 10, 11, 12 } or nil end
    D.Vendors.Describe = function(npc)
        if npc == 12 then error("made-up vendor data") end
        return { npc = npc, name = "Npc " .. npc, x = npc, y = 1, zone = "There", usable = npc ~= 11 }
    end
    D.Crafting.RecipeSources = function(id)
        if id == 6 then return nil, "loading" end
        return { vendors = { { npcID = 10, name = "Npc 10" }, { npcID = 13, name = "Npc 13", zone = "Here" },
            { name = "Nobody", zone = "Here", usable = false } } }
    end
    local function Names(...)
        local out = {}
        for i, v in ipairs((List(...))) do
            out[i] = v.name .. ":" .. tostring(v.x) .. ":" .. tostring(v.zone) .. ":" .. tostring(v.usable)
        end
        return table.concat(out, " ")
    end
    Is(Names(1), "Npc 10:10:There:true Npc 11:11:There:false", "the vendor data's, one that errors left out")
    Is(Names(1, 5), "Npc 10:10:There:true Npc 11:11:There:false Npc 13:13:There:true Nobody:nil:Here:false",
        "...the recipe's sources beside them, each once, placed by the vendor data")
    Is(Names(nil, 5), "Npc 10:nil:nil:nil Npc 13:nil:Here:nil Nobody:nil:Here:false", "...without the vendor data")
    Is(select(2, List(1, 6)), "loading", "...the sources still coming")
    Is(#List(2), 0, "...nobody")
    D.Vendors.Sellers, D.Vendors.Describe, D.Crafting.RecipeSources = Sellers, Describe, Sources
    D.Prices.History = function(id)
        return id == 1 and { { low = 9 }, { low = 1 }, { low = 5 }, { low = 7 } } or id == 2 and {} or nil
    end
    Is(table.concat({ D.Prices.Usual(1) }, " "), "5 4", "the usual price: the middle of the days' lowest")
    Is(D.Prices.Usual(2), nil, "...no days")
    Is(D.Prices.Usual(3), nil, "...never seen")
    D.Prices.History = History
end

-- (sales: the credit goes with the rows, never from another provider)
R.Add("sales", Provider("RowsOnly", 1, { Row = function() return { perDay = 3 } end }))
R.Add("sales", Provider("CreditToo", nil, { Row = function() return { perDay = 9 } end,
    Credit = function() return "credit" end }))
Is(D.Sales.Row(1401).perDay, 3, "a sales row from the first")
Is(D.Sales.Credit(), nil, "Credit: none from the one that gives rows, none from the next")
R.Add("sales", Provider("CreditOnly", 3, { Credit = function() return "credit only" end }))
R.Add("sales", Provider("Both", 2, { Row = function() return { perDay = 5 } end,
    Credit = function() return "both" end }))
Is(D.Sales.Row(1401).perDay, 5, "a row from the first that has Row")
Is(D.Sales.Credit(), "both", "...and its credit, not the first one's that gives no rows")
Is(D.Sales.Provider("Row").key, "Both", "...which Provider names")

Is(D.Prices.FromScans(), true, "a scan fills the prices of the auction addon loaded")
do
    local Api = Auctionator.API
    Auctionator.API = nil
    Is(D.Prices.FromScans(), false, "...nothing without it")
    Auctionator.API = Api
    R.Add("prices", Provider("ByAnother", 5, { Price = function() return 1 end }))
    Is(D.Prices.FromScans(), false, "...not those of a price addon that isn't it")
    Is(D.Prices.FromScans({ ByAnother = true }), true, "...unless that one is left out")
    absent.ByAnother = true
end
-- (an auction house provider with one function, no Capable; Auctionator's
-- global hidden meanwhile, so nothing else answers)
local saved = Auctionator
R.Add("auctionhouse", Provider("OneThing", 1, { PostHours = function() return 8 end }))
Is(select(2, D.AuctionHouse.Has("search")) ~= "no search", true, "a capability asked of the one that answers its functions")
Auctionator = nil
local has, why = D.AuctionHouse.Has("search")
Is(has, false, "no Capable: no capability")
Is(why, "no search", "...and what is missing")
Is(select(2, D.Has("auctionhouse.search")), "disabled", "...the feature: the addon that has it is not loaded")
Is(D.AuctionHouse.PostHours(), 8, "the one function it has")
Is(D.AuctionHouse.CanMakeLists(), false, "lacking the others: as with no provider")
Is(D.AuctionHouse.SearchTerm("SecondAddon", "Linen Cloth"), nil, "...a term")
Is(D.AuctionHouse.ListNames(), nil, "...list names")
D.AuctionHouse.MakeList("SecondAddon", "List", {})
D.AuctionHouse.Search("SecondAddon", { "Linen Cloth" })
D.AuctionHouse.OnFullScan(print)
Auctionator = saved
Is(D.AuctionHouse.CanMakeLists(), true, "Auctionator back: the functions it lacks from Auctionator")
Is(D.AuctionHouse.Provider("PostHours").key, "OneThing", "...the one it has from it still")

-- (a second price provider, after Auctionator: it knows item 4242, which
-- Auctionator never saw, and has no Age)
R.Add("prices", Provider("MorePrices", nil, {
    Price = function(_, itemID) return ({ [4242] = 777, [1401] = 1 })[itemID] end,
    VariantPrice = function() return 5, 0 end, LastScan = function() return 1 end }))
Is(#R.Providers("prices"), 5, "a price provider more")
Is(D.Prices.Price("SecondAddon", 1401), 24000, "a price from the first")
Is(D.Prices.Price("SecondAddon", 4242), 777, "...from the second when the first has none")
Is(D.Prices.Price("SecondAddon", 9999), nil, "...nil when neither has one")
Is(D.Prices.Age("SecondAddon", 4242), nil, "an age: the second lacks Age")
Is(D.Prices.VariantPrice(1402, 12723), nil, "a suffix's price from the first only")
Is(D.Prices.LastScan(), 1699990000, "the last scan from the first only")
-- (an age only from the provider that gives the price: one ahead with Age and
-- no price, one ahead with a price and a nil age, one behind with both)
R.Add("prices", Provider("AgeOnly", 2, {
    Price = function() return nil end, Age = function() return 9 end }))
R.Add("prices", Provider("NilAge", 1, {
    Price = function(_, itemID) return ({ [5151] = 50 })[itemID] end, Age = function() return nil end }))
R.Add("prices", Provider("Aged", -1, {
    Price = function(_, itemID) return ({ [5151] = 60, [6161] = 70 })[itemID] end,
    Age = function(_, itemID) return ({ [5151] = 3, [6161] = 2 })[itemID] end }))
Is(D.Prices.Age("SecondAddon", 4242), nil, "an age: the price-giver behind lacks Age, not the one ahead's")
Is(D.Prices.Price("SecondAddon", 5151), 50, "a price from the one ahead")
Is(D.Prices.Age("SecondAddon", 5151), nil, "...its nil age, not the one behind's")
Is(D.Prices.Price("SecondAddon", 6161), 70, "a price only the last knows")
Is(D.Prices.Age("SecondAddon", 6161), 2, "...and its age")
Is(D.Prices.Age("SecondAddon", 1402), 1, "Auctionator's age for its price still")
Is(D.Prices.Age("SecondAddon", 9999), nil, "no age where no one has a price")
fakesOn = false
Is(D.AuctionHouse.Has("shoppingList"), true, "fakes gone: Auctionator's capabilities")
has, why = D.AuctionHouse.Has("search")
Is(has, false, "...one it lacks")
Is(why, "no Auctionator.API.v1.MultiSearchExact", "...and what it lacks")

---------------------------------------------------------------- sales evidence

-- (AHledger and TradeSkillMaster through stand-ins of their APIs, taken
-- away at the end of the section; TradeSkillMaster's numbers by source, for
-- "i:<itemID>" only, answered as its API does: "<source>" or
-- "<source> * 1000", rounded to a whole number, nil for 0)
local tsm = { DBRegionSoldPerDay = { [1401] = 11633.946, [1404] = 0.3 },
    DBRegionSaleRate = { [1401] = 0.906, [1402] = 0.5, [1404] = 0.27 },
    DBRegionSaleAvg = { [1401] = 850 }, DBNumAuctions = { [1401] = 24, [1403] = 7 }, SaleRate = { [1404] = 0.43, [1405] = 0.8 } }
local tsmRaises = false
local tsmApi = { GetCustomPriceValue = function(source, item)
    if tsmRaises then error("TSM stand-in raising") end
    local id = type(source) == "string" and type(item) == "string" and tonumber(item:match("^i:(%d+)$"))
    if not id then error("Invalid argument") end
    local name, scale = source:match("^(%w+) %* 1000$"), 1000
    if not name then name, scale = source, 1 end
    local value = tsm[name] and tsm[name][id]
    value = value and math.floor(value * scale + 0.5)
    if value and value > 0 then return value end
    return nil, "no value"
end }
local ahledgerApi = { CREDIT = "ledger credit", GetPrice = function(itemID)
    return ({ [1401] = { quantity = 6, soldPerDay = 2.5, median7d = 100, updated = 1699990000, snapshot = true },
        [1402] = { quantity = 1, soldPerDay = 1, updated = 1699990001, snapshot = false },
        [1403] = { quantity = 3, median7d = 50, snapshot = false } })[itemID]
end }
TSM_API, AHledgerAPI = tsmApi, ahledgerApi
local evidence = D.Sales.Evidence(1401)
Is(#evidence, 2, "evidence: AHledger's and TradeSkillMaster's")
Is(evidence[1].key .. "/" .. evidence[1].name, "AHledger/AHledger", "...AHledger's first, by its key and name")
Is(evidence[1].scope, "house", "...this auction house's")
Is(evidence[1].perDay, 2.5, "...sold a day")
Is(evidence[1].listed, 6, "...listed")
Is(evidence[1].updated, 1699990000, "...when")
Is(evidence[1].seed, true, "...from the table it ships with")
Is(evidence[1].rate, nil, "...no sale rate")
Is(evidence[2].key .. "/" .. evidence[2].name, "TradeSkillMaster/TradeSkillMaster", "...then TradeSkillMaster's")
Is(evidence[2].scope, "region", "...the region's")
Is(evidence[2].perDay, 11633.946, "...sold a day")
Is(evidence[2].rate, 0.906, "...its sale rate, 0 to 1")
Is(evidence[2].price, 850, "...what one sells for there")
Is(evidence[1].price, nil, "...which AHledger does not say")
Is(evidence[2].listed, 24, "...this auction house's auctions")
Is(evidence[2].updated, nil, "...no date")
Is(evidence[2].seed, nil, "...not a bundled table")
evidence = D.Sales.Evidence(1402)
Is(#evidence, 2, "a sale rate alone is evidence")
Is(evidence[1].seed, nil, "...AHledger's synced data: no seed")
Is(evidence[2].perDay, nil, "...TradeSkillMaster's with no sold a day")
Is(evidence[2].listed, nil, "...nor auctions")
Is(#D.Sales.Evidence(1403), 0, "neither sold a day nor a sale rate: no evidence")
Is(#D.Sales.Evidence(9999), 0, "an item no one knows: an empty list")
Is(D.Sales.Row(1401).perDay, 2.5, "Sales.Row still AHledger's")
Is(D.Sales.Credit(), "ledger credit", "...and its credit")
Is(D.Sales.Provider("Row").key, "AHledger", "...which Provider names")
Is(D.Sales.Provider("Evidence").key, "AHledger", "the first that has Evidence")
evidence = D.Sales.Evidence(1404)
Is(#evidence, 2, "TradeSkillMaster's region and your record, no AHledger")
Is(evidence[1].scope .. "/" .. evidence[1].key, "region/TradeSkillMaster", "...the region's first")
Is(evidence[1].rate, 0.27, "...a fractional sale rate, not rounded away")
Is(evidence[1].perDay, 0.3, "...under half a unit a day, not lost")
Is(evidence[2].scope .. "/" .. evidence[2].key .. "/" .. evidence[2].name, "yours/TradeSkillMaster/TradeSkillMaster",
    "...then yours, under the same key and name")
Is(evidence[2].rate, 0.43, "...your sale rate, 0 to 1")
Is(evidence[2].days, 180, "...over 180 days")
Is(evidence[2].perDay == nil and evidence[2].listed == nil, true, "...and nothing else")
evidence = D.Sales.Evidence(1405)
Is(#evidence .. evidence[1].scope, "1yours", "your record alone, no region numbers")
Is(evidence[1].days, 180, "...over 180 days")
for _, e in ipairs(D.Sales.Evidence(1401)) do
    Is(e.scope ~= "yours", true, "no sale of yours: no entry for your record")
end
tsmRaises = true
evidence = D.Sales.Evidence(1401)
Is(#evidence .. evidence[1].key, "1AHledger", "TradeSkillMaster raising: skipped, AHledger's kept")
for _, p in ipairs(R.Providers("sales")) do
    if p.key == "TradeSkillMaster" then Is(p.Evidence(1401), nil, "...its provider catches it: nil") end
end
tsmRaises = false
TSM_API = nil
evidence = D.Sales.Evidence(1401)
Is(#evidence .. evidence[1].key, "1AHledger", "TradeSkillMaster missing: AHledger's alone")
TSM_API, AHledgerAPI = tsmApi, nil
Is(D.Sales.Row(1401), nil, "AHledger missing: no row")
Is(D.Sales.Credit(), nil, "...no credit")
Is(D.Sales.Provider("Row"), nil, "...no one gives rows")
evidence = D.Sales.Evidence(1401)
Is(#evidence .. evidence[1].key, "1TradeSkillMaster", "...TradeSkillMaster's evidence still")
AHledgerAPI = ahledgerApi

-- (made-up providers ahead of those, loaded only while `evidenceOn`: one
-- whose Evidence raises, one whose Row raises, one with only Row, one whose
-- Evidence gives the same table each call)
local evidenceOn = true
local function Made(key, priority, functions)
    functions.key, functions.name, functions.priority = key, key, priority
    function functions.Api() if evidenceOn then return {} end end
    return functions
end
local row = { perDay = 4, listed = 2, median7d = 9 }
local given = { scope = "region", rate = 0.25 }
R.Add("sales", Made("Raising", 6, { Evidence = function() error("made-up provider raising") end }))
R.Add("sales", Made("RowRaising", 6, { Row = function() error("made-up row raising") end }))
R.Add("sales", Made("RowOnly", 5, { Row = function() return row end }))
R.Add("sales", Made("Given", 4, { Evidence = function() return given end }))
evidence = D.Sales.Evidence(1401)
local keys = {}
for i, e in ipairs(evidence) do keys[i] = e.key end
Is(table.concat(keys, ","), "RowOnly,Given,AHledger,TradeSkillMaster", "those raising skipped, the others in order")
Is(evidence[1].scope, "house", "only Row: this auction house's")
Is(evidence[1].perDay .. "/" .. evidence[1].listed, "4/2", "...its row's sold a day and listed")
Is(evidence[1].median7d, nil, "...and nothing else of it")
Is(row.key == nil and row.scope == nil, true, "...its row not written into")
Is(evidence[2] ~= given and given.key == nil, true, "a table of its own, the provider's not written into")
Is(evidence[2].rate, 0.25, "...with its numbers")
local again = D.Sales.Evidence(1401)
Is(again ~= evidence and again[1] ~= evidence[1], true, "a new list and new entries each call")
evidenceOn = false
TSM_API, AHledgerAPI = nil, nil
Is(#D.Sales.Evidence(1401), 0, "every sales addon gone: an empty list")

---------------------------------------------------------------- travel

-- (Mapzeroth through a stand-in of MapzerothAPI: seconds only from where the
-- player is, a tour in its own order; then Shortest Path Forever's stand-in
-- ahead of it. Map 1: no position; map 2: a hole; x over 1: a bad point)
local mzCalls, mzRaises = {}, false
local mzApi = { version = 3, MAX_POINTS = 50 }
function mzApi.TimeTo(point)
    if mzRaises then error("made-up Mapzeroth raising") end
    mzCalls[#mzCalls + 1] = ("time %d %.2f %.2f"):format(point.mapID, point.x, point.y)
    if point.mapID == 1 then return nil, "no position" end
    if point.mapID == 2 then return nil end
    if point.x > 1 then return nil, "bad point 1" end
    return 100 + point.mapID
end
function mzApi.RouteTo(points, name, options)
    if mzRaises then error("made-up Mapzeroth raising") end
    local list = {}
    for i, p in ipairs(points) do list[i] = ("%s %d %.2f %.2f"):format(p.name, p.mapID, p.x, p.y) end
    mzCalls[#mzCalls + 1] = ("route %s start=%s inOrder=%s: %s"):format(name, tostring(options.start),
        tostring(options.inOrder), table.concat(list, " > "))
    return true
end
local T = D.Travel
local to = { map = 1413, x = 50, y = 25 }
local stops = { { map = 1413, x = 10, y = 20, title = "A" }, { map = 1417, x = 30, y = 40, title = "B" } }
Is(#R.Providers("travel"), 2, "two travel providers: Shortest Path Forever, Mapzeroth")
Is(R.Providers("travel")[2].key, "Mapzeroth", "...Mapzeroth below")
Is(T.Seconds(nil, to), nil, "no travel addon: no seconds")
Is(select(2, T.Seconds(nil, to)), "unavailable", "...it can't say")
Is(T.Has("legs"), false, "...no legs")
Is(T.Tour("Caller", stops), nil, "...no tour")
Is(T.Go("Caller", stops), nil, "...no route")
MapzerothAPI = mzApi
Is(T.Status().key, "Mapzeroth", "Mapzeroth alone: the one read")
Is(T.Status().state .. T.Status().apiVersion, "ok3", "...its API 3")
Is(T.Seconds(nil, to), 1513, "seconds from the player")
Is(mzCalls[1], "time 1413 0.50 0.25", "...the place 0 to 1")
local seconds, why = T.Seconds({ map = 1413, x = 1, y = 1 }, to)
Is(tostring(seconds) .. " " .. why, "nil unavailable", "from another place: it can't say")
Is(#mzCalls, 1, "...not asked")
Is(select(2, T.Seconds(nil, { map = 1, x = 1, y = 1 })), "unavailable", "no position: it can't say now")
Is(select(2, T.Seconds(nil, { map = 2, x = 1, y = 1 })), "unreachable", "no time for the point: unreachable")
Is(select(2, T.Seconds(nil, { map = 1413, x = 150, y = 1 })), "invalid", "a bad point: invalid")
Is(select(2, T.Seconds(nil, { map = 1413 })), "invalid", "not a place: invalid")
Is(#mzCalls, 4, "...not asked")
Is(T.Has("legs"), false, "only from the player: no legs")
Is(T.Has("tour"), true, "...a tour")
mzCalls = {}
Is(T.Go("Caller", stops), true, "a route")
Is(mzCalls[1], "route Caller start=true inOrder=true: A 1413 0.10 0.20 > B 1417 0.30 0.40", "...in the order given")
Is(T.Tour("Caller", stops), true, "a tour")
Is(mzCalls[2], "route Caller start=true inOrder=false: A 1413 0.10 0.20 > B 1417 0.30 0.40", "...in its own order")
InCombatLockdown = function() return true end
Is(T.Go("Caller", stops), false, "in combat: no route")
Is(T.Tour("Caller", stops), false, "...no tour")
InCombatLockdown = nil
IsLoggedIn = function() return false end
Is(select(2, T.Seconds(nil, to)), "loading", "before login: loading")
Is(T.Tour("Caller", stops), false, "...no tour")
IsLoggedIn = function() return true end
Is(T.Seconds(nil, to), 1513, "logged in: seconds")
IsLoggedIn = nil
Is(#mzCalls, 3, "in combat and before login: not asked")
mzRaises = true
Is(select(2, T.Seconds(nil, to)), "unavailable", "raising: it can't say")
Is(T.Go("Caller", stops), false, "...no route")
Is(T.Tour("Caller", stops), false, "...no tour")
mzRaises = false
mzApi.version = 2
Is(T.Status().state, "old", "API 2: old")
Is(select(2, T.Seconds(nil, to)), "unavailable", "...it can't say")
Is(T.Tour("Caller", stops), false, "...no tour")
Is(#mzCalls, 3, "...not asked")
mzApi.version = 3
ShortestPathForever = { API = { version = 2, minor = 13, Estimate = function() return 7 end,
    NavigateRoute = function() return true end } }
Is(T.Provider("Seconds").key, "ShortestPathForever", "both loaded: Shortest Path Forever answers")
Is(T.Seconds({ map = 1413, x = 1, y = 1 }, to), 7, "...from any place")
Is(T.Has("legs"), true, "...legs")
Is(T.Has("tour"), false, "...no tour")
Is(T.Tour("Caller", stops), nil, "...Tour: nil")
Is(T.Go("Caller", stops), true, "...its route")
Is(#mzCalls, 3, "...Mapzeroth not asked")
ShortestPathForever, MapzerothAPI = nil, nil

---------------------------------------------------------------- scores: Pawn

-- (Pawn through stand-ins of its global functions, taken away at the end:
-- two visible scales and a hidden one; 1001 valued, 1306 still loading,
-- 4242 not gear. A call Pawn would answer with a chat line, before it is
-- ready or with what it doesn't take, is counted as `failed`)
local pawnCalls, pawnFailed, pawnReady, pawnRaises, pawnItems = 0, {}, false, false, 0
local W1, W2, W3 = "\"Classic\":WARRIOR1", "\"Classic\":WARRIOR2", "\"Classic\":WARRIOR3"
local pawnScales = { { Name = W1, LocalizedName = "Warrior: arms", IsVisible = true },
    { Name = W2, LocalizedName = "Warrior: fury", IsVisible = true },
    { Name = W3, LocalizedName = "Warrior: protection", IsVisible = false } }
local pawnStats = { [W1] = { Strength = 2, Stamina = 1 }, [W2] = { Strength = 2, Agility = 1.5 }, [W3] = {} }
local pawnValues = { [W1] = { [1001] = 12.5 }, [W2] = { [1001] = 8 } }
local function PawnAsked(ok, why)
    pawnCalls = pawnCalls + 1
    if pawnRaises then error("made-up Pawn raising") end
    if not pawnReady or not ok then pawnFailed[#pawnFailed + 1] = why end
end
local function PawnStandIns()
    function PawnIsReady() pawnCalls = pawnCalls + 1 return pawnReady end
    function PawnGetAllScalesEx()
        PawnAsked(true, "scales")
        local out = {}
        for i, s in ipairs(pawnScales) do out[i] = { Name = s.Name, LocalizedName = s.LocalizedName, IsVisible = s.IsVisible } end
        return out
    end
    function PawnGetItemData(link)
        pawnItems = pawnItems + 1
        PawnAsked(type(link) == "string" and link:find("item:%d") ~= nil, "item data " .. tostring(link))
        local id = tonumber(tostring(link):match("item:(%d+)"))
        if id == 1306 or id == 4242 then return nil end
        return { ID = id }
    end
    function PawnGetSingleValueFromItem(item, scale)
        PawnAsked(type(item) == "table" and pawnStats[scale] ~= nil, "value " .. tostring(scale))
        return pawnValues[scale] and pawnValues[scale][item.ID] or 0
    end
    function PawnGetAllStatValues(scale)
        PawnAsked(pawnStats[scale] ~= nil, "stats " .. tostring(scale))
        return pawnStats[scale]
    end
end
local S = D.Scores
Is(R.Providers("scores")[2].key, "Pawn", "Pawn below Forever Leveling BiS")
Is(S.Status().key, "ForeverLevelingBiS", "Pawn not loaded: Forever Leveling BiS named")
PawnStandIns()
Fake.addons.Pawn = { "2.14.12" }
pawnReady = true
Is(S.Provider("Score").key, "ForeverLevelingBiS", "both loaded: Forever Leveling BiS answers")
Is(S.Score(1001), 9.5, "...its score")
Is(#S.SpecLines(), 2, "...its spec lines")
S.Signature()
Is(pawnCalls, 0, "...Pawn never asked")
local bis = ForeverLevelingBiS_API
ForeverLevelingBiS_API = nil
Is(S.Status().key .. " " .. S.Status().state, "Pawn ok", "Pawn alone: the one read")
Is(S.Version(), "2.14.12", "...its version")
Is(S.ApiVersion(), nil, "...no API version, and no error")
Is(S.Spec(), nil, "...no main spec")
Is(S.Gain(1001), nil, "...no gain")
Is(S.Weights("WARRIOR", W1), nil, "...no weights")
Is(S.OnChanged(print), false, "...nothing to subscribe to")
Is(S.Totals(1), nil, "...no totals")
Is(S.WishList(), nil, "...no wish list")
local lines = S.SpecLines()
Is(#lines, 2, "the visible scales as spec lines, the hidden one left out")
Is(lines[2].spec .. " " .. lines[2].label .. " " .. tostring(lines[2].setup), W2 .. " Warrior: fury nil",
    "...a scale's name and label, no weapon setup")
Is(S.Score(1001), 12.5, "a score on the first visible scale")
Is(S.Score(1001, false, 1), 12.5, "...line 1 the same")
Is(S.Score(1001, false, 2), 8, "...line 2 the second scale")
Is(S.Score(1001, false, 3), nil, "...no line for the hidden scale")
Is(S.Score(Fake.ItemString(1001), false, 2), 8, "...from an item string")
Is(S.Score(1001, true), nil, "no off-hand score")
local score, loading = S.Score(1306)
Is(tostring(score) .. " " .. tostring(loading), "nil true", "an item still loading")
score, loading = S.Score("item:4242")
Is(tostring(score) .. " " .. tostring(loading), "nil nil", "not gear")
local before = pawnItems
for _, bad in ipairs({ { "not a link" }, { {} }, { true }, { nil }, { 1001, false, 0 }, { 1001, false, "2" },
    { 1001, false, 1.5 } }) do
    Is(S.Score(bad[1], bad[2], bad[3]), nil, "bad input: nil")
end
Is(pawnItems - before, 0, "...no item asked of Pawn")
Is(#pawnFailed, 0, "...nothing Pawn would fail on reached it")
local signature = S.Signature()
Is(signature, "Tester|" .. W1 .. "={Stamina=1,Strength=2}|" .. W2 .. "={Agility=1.5,Strength=2}", "signature")
pawnStats[W1].Stamina = 1.2
Is(S.Signature() ~= signature, true, "...follows a scale's values")
pawnStats[W1].Stamina = 1
pawnScales[3].IsVisible = true
Is(S.Signature() ~= signature, true, "...and a scale shown")
Is(#S.SpecLines(), 3, "...as a line too")
pawnScales[3].IsVisible = false
Is(S.Signature(), signature, "...and comes back")
pawnReady = false
before = pawnCalls
Is(S.SpecLines(), nil, "before Pawn is ready: no spec lines")
Is(S.Score(1001), nil, "...no score")
Is(S.Signature(), nil, "...no signature")
Is(pawnCalls - before, 3, "...only PawnIsReady asked")
Is(#pawnFailed, 0, "...nothing it would fail on")
pawnReady, pawnRaises = true, true
Is(S.SpecLines(), nil, "raising: no spec lines")
Is(S.Score(1001), nil, "...no score")
pawnRaises = false
PawnGetItemData = function() error("made-up Pawn raising") end
Is(S.Score(1001), nil, "its item data raising: no score")
PawnIsReady, PawnGetAllScalesEx, PawnGetItemData, PawnGetSingleValueFromItem, PawnGetAllStatValues =
    nil, nil, nil, nil, nil
Fake.addons.Pawn = nil
Is(S.Status().key .. " " .. S.Status().state, "ForeverLevelingBiS disabled", "neither loaded: Forever Leveling BiS named")
Is(S.Score(1001), nil, "...no score")
ForeverLevelingBiS_API = bis

---------------------------------------------------------------- inventory

-- (Syndicator and DataStore through stand-ins of their APIs, shaped as their
-- code defines them, taken away at the end, with the game's
-- RegionalUniqueNamesEnabled and surname separator. One account's characters:
-- Tester Stone (this one) and Altone Hill on this realm and faction, Hordey
-- Ash of the other faction, Faraway Dune on another realm, each holding item
-- 2589 as `WORLD` says; under regional names the realms are rulesets in
-- Syndicator. DataStore also lists a character of an imported account.)
local I = D.Inventory
local SEPARATOR = "_" -- the game's separator, made up: a space in the key
local regional = true
local WORLD = {
    { first = "Tester", surname = "Stone", realm = "Test Realm", ruleset = "PvP", faction = "Alliance",
        bags = 2, reagentBag = 1, bank = 5, mail = 1, auctions = 2, equipped = 0, void = 9 },
    { first = "Altone", surname = "Hill", realm = "Test Realm", ruleset = "PvP", faction = "Alliance",
        bags = 7, reagentBag = 0, bank = 0, mail = 4, auctions = 0, equipped = 0, void = 0 },
    { first = "Hordey", surname = "Ash", realm = "Test Realm", ruleset = "PvP", faction = "Horde",
        bags = 10, reagentBag = 0, bank = 0, mail = 0, auctions = 0, equipped = 0, void = 0 },
    { first = "Faraway", surname = "Dune", realm = "Other Realm", ruleset = "PvE", faction = "Alliance",
        bags = 2, reagentBag = 0, bank = 0, mail = 0, auctions = 0, equipped = 0, void = 0 },
}
local ME = WORLD[1]
-- Syndicator's name and realm of a character, as its Utilities and summaries
-- keep them: "<name><separator><surname>" and the ruleset under regional
-- names, else the name alone and GetNormalizedRealmName()'s realm.
local function SynName(c)
    if regional then return c.first .. SEPARATOR .. c.surname, c.ruleset end
    return c.first, (c.realm:gsub(" ", ""))
end
local synReady, synRaises, synCalls, synCallbacks = false, false, 0, {}
local function SyndicatorStandIn()
    Syndicator = { Search = {}, Utilities = {}, API = {}, CallbackRegistry = {} }
    function Syndicator.CallbackRegistry:RegisterCallback(event, func, owner)
        synCallbacks[event] = synCallbacks[event] or {}
        synCallbacks[event][owner] = func
    end
    local api = Syndicator.API
    function api.IsReady() return synReady end
    function api.GetCurrentCharacter()
        local name, realm = SynName(ME)
        return name .. "-" .. realm
    end
    -- GetTooltipInfo's result: rows of the characters holding it, on the
    -- connected realms (the ruleset under regional names) and of this
    -- faction when asked.
    function api.GetInventoryInfoByItemID(itemID, sameConnectedRealm, sameFaction)
        synCalls = synCalls + 1
        if synRaises then error("made-up Syndicator raising") end
        local result = { characters = {}, guilds = { { guild = "Guild", realmNormalized = "PvP", bank = 50 } },
            warband = { 0 } }
        local _, myRealm = SynName(ME)
        for _, c in ipairs(itemID == 2589 and WORLD or {}) do
            local name, realm = SynName(c)
            if (not sameConnectedRealm or realm == myRealm) and (not sameFaction or c.faction == ME.faction) then
                table.insert(result.characters, { character = name, realmNormalized = realm, className = "MAGE",
                    race = "Human", sex = 2, bags = c.bags + c.reagentBag, bank = c.bank, mail = c.mail,
                    equipped = c.equipped, void = c.void, auctions = c.auctions })
            end
        end
        return result
    end
end
local function SynFire(event, ...)
    for owner, func in pairs(synCallbacks[event] or {}) do func(owner, ...) end
end
-- DataStore: its methods found by name through its metatable (nil while a
-- module isn't loaded), called with the character's key; its keys
-- "<account>.<GetRealmName()>.<first last>".
local dsCalls, dsMethods, dsListeners = 0, {}, {}
local function DSKey(c) return "Default." .. c.realm .. "." .. c.first .. " " .. c.surname end
local function DSChar(key)
    for _, c in ipairs(WORLD) do if DSKey(c) == key then return c end end
end
local function DataStoreStandIn()
    local function Counted(fn) return function(key, ...) dsCalls = dsCalls + 1 return fn(key, ...) end end
    dsMethods = {
        GetContainerItemCount = Counted(function(key, id)
            local c = DSChar(key)
            if id ~= 2589 or not c then return 0, 0, 0 end
            return c.bags, c.bank, c.reagentBag
        end),
        GetMailItemCount = Counted(function(key, id) return id == 2589 and DSChar(key).mail or 0 end),
        GetAuctionHouseItemCount = Counted(function(key, id) return id == 2589 and DSChar(key).auctions or 0 end),
        GetInventoryItemCount = Counted(function(key, id) return id == 2589 and DSChar(key).equipped or 0 end),
        GetCharacterFaction = Counted(function(key)
            local c = DSChar(key)
            return c.faction, c.faction
        end),
    }
    local ds = { ThisAccount = "Default", ThisRealm = ME.realm, ThisCharKey = DSKey(ME), ThisCharID = 1 }
    function ds:IterateCharacters(callback)
        callback("Imported.Test Realm.Someone Else", 9)
        for i, c in ipairs(WORLD) do callback(DSKey(c), i) end
    end
    DataStore = setmetatable(ds, { __index = function(_, name)
        return dsMethods[name] and function(_, key, ...) return dsMethods[name](key, ...) end
    end })
    AddonFactory = { ListenToEvent = function(_, scope, event, callback)
        dsListeners[event] = dsListeners[event] or {}
        dsListeners[event][scope] = callback
    end }
end
-- Each entry as "<key>:<me><bags>/<bank>/<mail>/<auctions>/<equipped>",
-- "-" for a place not counted, and the total.
local function Counts(itemID, need)
    local total, entries, places = I.Count(itemID, need)
    if not total then return "nil " .. tostring(entries) end
    local out = {}
    for _, e in ipairs(entries) do
        local parts = {}
        for _, place in ipairs({ "bags", "bank", "mail", "auctions", "equipped" }) do
            parts[#parts + 1] = places[place] and tostring(e[place]) or "-"
            Is(e[place] ~= nil, places[place] == true, "a place given exactly when counted: " .. place)
        end
        out[#out + 1] = e.key .. ":" .. (e.me and "me " or "") .. table.concat(parts, "/")
    end
    return total .. " " .. table.concat(out, ", ")
end
RegionalUniqueNamesEnabled = function() return regional end
Constants = { CharacterNameSeparatorConsts = { CHARACTERNAME_SURNAME_SEPARATOR = SEPARATOR } }
local SAME = { realm = true, faction = true }

Is(#R.Providers("inventory"), 2, "two inventory providers: Syndicator, DataStore")
Is(R.Providers("inventory")[2].key, "DataStore", "...DataStore below")
Is(Counts(2589), "nil unavailable", "neither loaded: nil, unavailable")
Is(I.OnChange("SecondAddon", print), false, "...no change signal")
Is(I.Status().key, "Syndicator", "...Syndicator named")

SyndicatorStandIn()
Is(I.Status().key .. " " .. I.Status().state, "Syndicator ok", "Syndicator alone: the one read")
Is(Counts(2589), "nil loading", "before it is ready: loading")
Is(synCalls, 0, "...its counts not asked")
local heard = 0
Is(I.OnChange("SecondAddon", function() heard = heard + 1 end), true, "its change signal")
Is(I.OnChange("SecondAddon", function() heard = heard + 10 end), true, "...a later func for the same owner")
SynFire("Ready") -- as Syndicator: before IsReady() turns true
Is(heard, 10, "Ready fires the owner's func once, the later one")
Is(Counts(2589, SAME), "22 Altone Hill:7/0/4/0/0, Tester Stone:me 3/5/1/2/0",
    "ready: this realm and faction (void and guild left out)")
synReady = true
Is(Counts(2589), "34 Altone Hill:7/0/4/0/0, Faraway Dune:2/0/0/0/0, Hordey Ash:10/0/0/0/0, "
    .. "Tester Stone:me 3/5/1/2/0", "the whole account")
Is(Counts(2589, { faction = true }), "24 Altone Hill:7/0/4/0/0, Faraway Dune:2/0/0/0/0, Tester Stone:me 3/5/1/2/0",
    "...of this faction")
Is(Counts(4242), "0 ", "an item no one holds")
SynFire("BagCacheUpdate", "Tester_Stone-PvP", {})
Is(heard, 20, "a bag update fires it")
local before = synCalls
for _, bad in ipairs({ "2589", 0, -1, 1.5, {}, nil }) do Is(Counts(bad), "nil invalid", "not an item ID") end
Is(synCalls - before, 0, "...Syndicator not asked")
synRaises = true
Is(Counts(2589), "nil failed", "raising: nil, failed")
synRaises = false
local synKeys = Counts(2589)

DataStoreStandIn()
Is(I.Provider("Count").key, "Syndicator", "both loaded: Syndicator answers")
Is(Counts(2589), synKeys, "...its counts")
Is(dsCalls, 0, "...DataStore not asked")
local syndicator = Syndicator
Syndicator = nil
Is(I.Status().key .. " " .. I.Status().state, "DataStore ok", "DataStore alone: the one read")
Is(Counts(2589, SAME), "nil realm", "under regional names: its realm can't be told")
Is(Counts(2589, { faction = true }), "19 Altone Hill:7/-/4/0/0, Faraway Dune:2/-/0/0/0, Tester Stone:me 3/-/1/2/0",
    "...its faction still")
Is(Counts(2589), "29 Altone Hill:7/-/4/0/0, Faraway Dune:2/-/0/0/0, Hordey Ash:10/-/0/0/0, Tester Stone:me 3/-/1/2/0",
    "the whole account, the imported one's left out")
local function KeysOf(text) -- the keys of Counts' text
    local keys = {}
    for key in text:gmatch("([^,:]+):") do keys[#keys + 1] = key:gsub("^%d+ ", ""):gsub("^%s+", "") end
    return table.concat(keys, ",")
end
Is(KeysOf(Counts(2589)), "Altone Hill,Faraway Dune,Hordey Ash,Tester Stone", "the keys under regional names")
Is(KeysOf(synKeys), KeysOf(Counts(2589)), "...the same from Syndicator")
regional = false
local dsKeys = KeysOf(Counts(2589))
Is(dsKeys, "Altone-TestRealm,Faraway-OtherRealm,Hordey-TestRealm,Tester-TestRealm", "the keys without regional names")
Syndicator = syndicator
Is(KeysOf(Counts(2589)), dsKeys, "...the same from Syndicator")
Syndicator = nil
Is(Counts(2589, SAME), "17 Altone-TestRealm:7/-/4/0/0, Tester-TestRealm:me 3/-/1/2/0",
    "without regional names, this realm and faction: the reagent bag with the bags, no bank")
rawset(DataStore, "ThisRealm", "")
Is(Counts(2589, SAME), "nil realm", "...its realm empty: can't be told")
rawset(DataStore, "ThisRealm", ME.realm)
local mails = dsMethods.GetMailItemCount
dsMethods.GetMailItemCount = nil
Is(Counts(2589, SAME), "12 Altone-TestRealm:7/-/-/0/0, Tester-TestRealm:me 3/-/-/2/0",
    "DataStore_Mails not loaded: no mail")
dsMethods.GetMailItemCount = mails
local faction = dsMethods.GetCharacterFaction
dsMethods.GetCharacterFaction = nil
Is(Counts(2589, SAME), "nil faction", "DataStore_Characters not loaded: its faction can't be told")
Is(Counts(2589, { realm = true }),
    "27 Altone-TestRealm:7/-/4/0/0, Hordey-TestRealm:10/-/0/0/0, Tester-TestRealm:me 3/-/1/2/0",
    "...this realm alone still")
dsMethods.GetCharacterFaction = function() error("made-up DataStore raising") end
Is(Counts(2589, SAME), "nil faction", "its faction raising: can't be told")
dsMethods.GetCharacterFaction = faction
local containers = dsMethods.GetContainerItemCount
dsMethods.GetContainerItemCount = function() error("made-up DataStore raising") end
Is(Counts(2589), "nil failed", "its counts raising: nil, failed")
dsMethods.GetContainerItemCount = containers
rawset(DataStore, "ThisCharID", nil)
Is(Counts(2589), "nil loading", "before it loads its characters: loading")
rawset(DataStore, "ThisCharID", 1)
heard = 0
Is(I.OnChange("SecondAddon", function() heard = heard + 1 end), true, "its change signal")
Is(I.OnChange("ThirdAddon", function() error("made-up listener raising") end), true, "...a second owner's")
local errors = #Fake.errors
for _, scopes in pairs(dsListeners) do
    for _, callback in pairs(scopes) do callback("DATASTORE_CONTAINER_UPDATED", 0, 1) end
end
Is(heard, 4, "each of its four events fires it")
Is(#Fake.errors - errors, 4, "...a raising func to the error handler, not into DataStore's scan")
Syndicator, DataStore, AddonFactory, RegionalUniqueNamesEnabled, Constants = nil, nil, nil, nil, nil
Is(Counts(2589), "nil unavailable", "neither loaded again: nil, unavailable")

---------------------------------------------------------------- surfaces an addon fills itself

-- (CraftCost and GearPlan have no provider in TiboHub: the addon that has the
-- data registers itself. None here, then a made-up one for CraftCost)
Is(D.CraftCost.Recipe(3010), nil, "no craft cost provider: nil")
Is(D.GearPlan.Item(1001), nil, "no gear plan provider: no item answer")
Is(D.GearPlan.Quest(5001), nil, "...and no quest answer")
Is(D.CraftCost.Provider(), nil, "...none to name")
local costsOn = true
R.Add("craftcost", { key = "CostAddon", name = "CostAddon", Api = function() return costsOn and {} or nil end,
    Recipe = function(recipe) return ({ [3010] = 1234 })[recipe] end })
Is(D.CraftCost.Recipe(3010), 1234, "a craft cost from the provider")
Is(D.CraftCost.Recipe(3011), nil, "...nil where it has none")
Is(D.CraftCost.Provider("Recipe").key, "CostAddon", "...which Provider names")
costsOn = false
Is(D.CraftCost.Recipe(3010), nil, "its addon not loaded: nil")

---------------------------------------------------------------- every addon missing

Auctionator, ForeverLevelingBiS_API, SkillUpForever = nil, nil, nil
Fake.addons.Auctionator = nil
Is(D.Prices.Status().state, "absent", "Auctionator absent")
Is(select(2, D.Has("prices.ItemIds")), "absent", "...its features too")
Is(D.Source("prices.ItemIds").name, "Auctionator", "...naming it")
Is(select(2, D.Has("scores.Spec")), "disabled", "BiS's features: installed, not loaded")
Is(D.Scores.Status().state, "disabled", "BiS installed, not loaded")
Is(D.Prices.Price("SecondAddon", 1401), nil, "no price")
Is(D.Prices.ItemIds(), nil, "no item IDs")
Is(D.Prices.LastScan(), 0, "no last scan")
Is(D.Prices.OnChanged("SecondAddon", print), false, "no price subscription")
local none, unreadable = D.Prices.Variants()
Is(next(none), nil, "no variants")
Is(unreadable.unreadable, true, "...unreadable")
Is(D.Prices.SuffixLabel(12722), nil, "no suffix label")
Is(D.Scores.Score(1001), nil, "no score")
Is(D.Scores.SpecLines(), nil, "no spec lines")
Is(D.Scores.ApiVersion(), nil, "no API version")
Is(D.Scores.OnChanged(print), false, "no score subscription")
Is(D.Scores.GainAnyArmor(1001), nil, "no gain")
Is(D.Crafting.Recipes(), nil, "no recipes")
Is(D.Crafting.Characters(), nil, "no characters")
Is(D.Crafting.Supports("Recipes"), false, "supports nothing")
Is(D.Crafting.Subscribe(print), nil, "no crafting subscription")
Is(D.Crafting.RequiredMaterials(3010, 1), nil, "no materials")
Is(D.Scores.Signature(), nil, "no signature")
Is(D.Scores.WishList(), nil, "no wish list")

io.write(("adapters: ok, %d checks\n"):format(checks))
