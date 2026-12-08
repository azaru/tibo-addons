-- Development tool, not part of the addon: checks TiboHub's Registry and its
-- Prices, Scores and Crafting surfaces and providers against
-- tools/fakes.lua, the parts the golden run doesn't reach: two subscribers
-- at once, the functions only a second addon calls (listed counts, suffix
-- labels, scoring both armor types), and each of the three surfaces with
-- its addon missing. Exits non-zero on the first failure.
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

Is(D.Scores.Status({ minVersion = 4 }).state, "ok", "BiS v5 for 4")
Is(D.Scores.Status({ minVersion = 6 }).state, "old", "BiS v5 for 6")
Is(D.Scores.Status().version, "1.12.0", "BiS addon version")
Is(D.Scores.Status().apiVersion, 5, "BiS API version")
Is(D.Prices.Status().state, "ok", "Auctionator")
Is(D.Crafting.Status().name, "SkillUp Forever", "SkillUp name")
Is(D.Crafting.Version(), "1.16.0", "SkillUp version")
Is(#D.Registry.Providers("prices"), 1, "one price provider")
local questie = { key = "QuestieDB", name = "QuestieDB", Api = function() return ItemDB end }
Is(D.Registry.Status(questie).state, "ok", "a descriptor of the caller's own")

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
-- (an item only lighter armor than the class's makes an upgrade: no gain with class armor only)
local api, db = ForeverLevelingBiS_API, ForeverLevelingBiSDB
local Gain = api.GetGain
api.GetGain = function(item) if db.classArmorOnly then return nil end return 4, false end
Is(D.Scores.BothArmorTypes(), true, "both armor types")
local gain, lighter = D.Scores.GainAnyArmor(1202)
Is(gain, 4, "gain with any armor")
Is(lighter, true, "only lighter armor makes it one")
Is(db.classArmorOnly, true, "the setting put back")
api.GetGain = function() if not db.classArmorOnly then error("boom") end return 1 end
Is(D.Scores.GainAnyArmor(1202), nil, "an error in the second call")
Is(db.classArmorOnly, true, "the setting put back after an error")
api.GetGain = Gain
ForeverLevelingBiSDB = nil
Is(D.Scores.BothArmorTypes(), false, "no setting to flip")
Is(D.Scores.GainAnyArmor(1001), 6.5, "one way only")

---------------------------------------------------------------- crafting

Is(D.Crafting.Supports("Recipes"), true, "SkillUp has Recipes")
Is(D.Crafting.Supports("RecipeSources"), false, "this SkillUp lacks RecipeSources")
Is(D.Crafting.RecipeSources(3001), nil, "...so it answers nil")
Is(#D.Crafting.Recipes(), 9, "recipes")
Is(D.Crafting.Knows("Tester-Realm", 3001), true, "knows")
Is(D.Crafting.RecipeRequirement(3003).skill, 125, "requirement")
Fake.skillUpLoading = true
local recipes, why = D.Crafting.Recipes()
Is(recipes, nil, "recipes while loading")
Is(why, "loading", "...and why")
Fake.skillUpLoading = false

---------------------------------------------------------------- every addon missing

Auctionator, ForeverLevelingBiS_API, SkillUpForever = nil, nil, nil
Fake.addons.Auctionator = nil
Is(D.Prices.Status().state, "absent", "Auctionator absent")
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

io.write(("adapters: ok, %d checks\n"):format(checks))
