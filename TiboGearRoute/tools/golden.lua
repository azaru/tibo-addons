-- Development tool, not part of the addon: the addon's logic (everything but
-- its window) run outside the game against tools/fakes.lua, printing the
-- routes it builds and what Sources answers, as stable text. A change that
-- should not change behaviour must leave the output identical.
-- Usage (from TiboGearRoute/, needs LuaJIT or Lua 5.1):
--   luajit tools/golden.lua | diff -u tools/golden.expected - && echo identical
-- License: GPL-3.0-or-later.

local Fake = dofile("tools/fakes.lua")

---------------------------------------------------------------- frames and events

local frames = {}
function CreateFrame()
    local f = { scripts = {}, events = {} }
    function f:RegisterEvent(event) self.events[event] = true end
    function f:UnregisterEvent(event) self.events[event] = nil end
    function f:SetScript(name, fn) self.scripts[name] = fn end
    function f:GetScript(name) return self.scripts[name] end
    frames[#frames + 1] = f
    return f
end

local function Send(event, ...)
    for _, f in ipairs(frames) do
        if f.events[event] and f.scripts.OnEvent then f.scripts.OnEvent(f, event, ...) end
    end
end

-- Runs frames' OnUpdate scripts, a twentieth of a second apart, until
-- nothing runs and nothing is due, or `stop()` says so.
local function Pump(stop)
    for _ = 1, 200000 do
        if stop and stop() then return end
        local ran = false
        for _, f in ipairs(frames) do
            if f.scripts.OnUpdate then
                ran = true
                f.scripts.OnUpdate(f, 0.05)
            end
        end
        if not ran and not Fake.Busy() then return end
        Fake.Advance(0.05, Send)
    end
    error("the job never ended")
end

---------------------------------------------------------------- loading the addon

-- The window's files aren't loaded: the logic only asks it to redraw.
local SKIP = { ["Widgets.lua"] = true, ["UI.lua"] = true, ["Settings.lua"] = true, ["Minimap.lua"] = true }
local function Noop() end

-- A session: TiboHub's files, then the addon's, as the game loads them,
-- with saved variables `db` (nil: none yet).
local function Load(db)
    frames = {}
    TiboGearRouteDB = db
    for line in io.lines("../TiboHub/TiboHub.toc") do
        if line:match("%.lua$") then assert(loadfile("../TiboHub/" .. line))("TiboHub", {}) end
    end
    local ns = { UI = { Update = Noop, Progress = Noop, IsShown = function() return false end } }
    for line in io.lines("TiboGearRoute.toc") do
        if line:match("%.lua$") and not SKIP[line] then
            assert(loadfile(line))("TiboGearRoute", ns)
        end
    end
    Send("ADDON_LOADED", "TiboGearRoute")
    Send("PLAYER_LOGIN")
    return ns
end

---------------------------------------------------------------- output

local out = {}
local function P(...)
    local parts = {}
    for i = 1, select("#", ...) do parts[i] = tostring((select(i, ...))) end
    out[#out + 1] = table.concat(parts, " ")
end

-- A value as stable text: numbers rounded, table keys sorted.
local function Show(v)
    if type(v) == "number" then
        if v == math.floor(v) and math.abs(v) < 1e15 then return ("%d"):format(v) end
        return (("%.4f"):format(v):gsub("0+$", ""))
    elseif type(v) == "string" then
        return ("%q"):format(v)
    elseif type(v) ~= "table" then
        return tostring(v)
    end
    local keys = {}
    for k in pairs(v) do keys[#keys + 1] = k end
    table.sort(keys, function(a, b)
        if type(a) ~= type(b) then return type(a) == "number" end
        return a < b
    end)
    local parts = {}
    for _, k in ipairs(keys) do parts[#parts + 1] = (type(k) == "string" and k or ("[" .. Show(k) .. "]")) .. "=" .. Show(v[k]) end
    return "{" .. table.concat(parts, ",") .. "}"
end

-- An error without where it happened (line numbers move with any edit).
local function Strip(err)
    return (tostring(err):gsub("^[^\n]-:%d+: ", ""):gsub("\n.*", ""))
end

local function Errors()
    for _, e in ipairs(Fake.errors) do P("  ERROR", Strip(e)) end
    Fake.errors = {}
end

local function StepText(s)
    local text = ("L%d %s/%d %d%s %s <- %s %s until %s | %s"):format(s.level, s.group, s.slot, s.id,
        s.suffix and (":" .. s.suffix) or "", Show(s.score), tostring(s.prevId), Show(s.prevScore),
        tostring(s.untilLevel), Show(s.source))
    if s.specs then text = text .. " | specs " .. Show(s.specs) .. (s.all and " all" or "") end
    return text
end

local function RouteText(ns)
    local lines = {}
    for i, s in ipairs(ns.Core.result and ns.Core.result.steps or {}) do lines[i] = StepText(s) end
    return table.concat(lines, "\n")
end

local DEBUG_KEYS = { "status", "complete", "bisApi", "questieItems", "dungeonJournal", "skillUp", "sources", "specs",
    "itemsWithSource", "judged", "wearable", "loading", "setAside", "missing", "weightsTo", "heavierArmorFrom",
    "auction", "owned", "addons", "vendorKinds", "vendorSample", "setAsideSample", "vetoed", "multiSpec", "route" }

local function Report(ns, title)
    local C = ns.Core
    P("== " .. title)
    P("status", C.status, C.error and Strip(C.error) or "")
    local r = C.result
    if r then
        P("result", Show({ complete = r.complete, loading = r.loading, level = r.level, maxLevel = r.maxLevel,
            weightsTo = r.weightsTo, specs = r.specs, several = r.several }))
        P(RouteText(ns))
    end
    P("cache", C.timing and C.timing.cache)
    local d = ns.db.debug or {}
    for _, k in ipairs(DEBUG_KEYS) do
        if type(d[k]) == "table" and k ~= "sources" and k ~= "auction" and k ~= "owned" and k ~= "vendorKinds" then
            P("dump." .. k)
            for _, line in ipairs(d[k]) do P("  " .. tostring(line)) end
        else
            P("dump." .. k, Show(d[k]))
        end
    end
    Errors()
end

local function Run(ns, title, fresh)
    ns.Core.Refresh(fresh)
    Pump()
    Report(ns, title)
end

---------------------------------------------------------------- what Sources answers

local IDS = {}
for id in pairs(Fake.ITEMS) do IDS[#IDS + 1] = id end
table.sort(IDS)
local PLAYER = { faction = "A", raceMask = 1, classMask = 1 }

local function Copy(t)
    local c = {}
    for k, v in pairs(t) do c[k] = type(v) == "table" and Copy(v) or v end
    return c
end

-- A list with its random-suffix entries in suffix order, where they stand:
-- the addon lists them in Auctionator's table order (pairs), which varies.
local function BySuffix(list)
    if not list then return nil end
    local at, entries, copy = {}, {}, {}
    for i, v in ipairs(list) do
        copy[i] = v
        if v.suffix then at[#at + 1], entries[#entries + 1] = i, v end
    end
    table.sort(entries, function(a, b) return a.suffix < b.suffix end)
    for n, i in ipairs(at) do copy[i] = entries[n] end
    return copy
end

local function Of(ns, title, db, ids)
    P("== Sources.Of: " .. title)
    for _, id in ipairs(ids or IDS) do
        local sources, loading = ns.Sources.Of(id, Fake.ITEMS[id][3], PLAYER, db)
        P(id, Show(BySuffix(sources)), loading)
    end
end

local function Addons(ns, title)
    P("== addons: " .. title)
    for _, a in ipairs(ns.Sources.Addons()) do
        P(a.key, a.state, tostring(a.version), tostring(a.missing), "has=" .. tostring(ns.Sources.Has(a.key)))
    end
end

---------------------------------------------------------------- session 1: everything there

Fake.All()
local ns = Load(nil)
Addons(ns, "all there")

P("== Sources: lists")
P("dungeons", Show(ns.Sources.DungeonList()))
P("ready", ns.Sources.Ready(), "counts", Show(ns.Sources.Counts()))
P("extra ids", Show(ns.Sources.ExtraIds()))
for _, id in ipairs(IDS) do
    local kind, npc, unsure = ns.Sources.VendorKind(id, "A")
    local price, age = ns.Sources.Auction(id)
    P(id, "any=" .. tostring(ns.Sources.Any(id)), "vendor=" .. Show({ kind, npc, unsure }),
        "auction=" .. Show({ price, age }))
end
P("item string", ns.Sources.ItemString(1402, 12722))
-- (1207 is not loaded yet: the first run loads it)
Of(ns, "crafted, before the game loads 1207", ns.db, { 1205, 1206, 1207 })

Run(ns, "run: defaults (Arms)")
local defaults = Copy(ns.db)
Of(ns, "defaults", defaults)

local everything = Copy(ns.db)
for k, v in pairs({ vendors = true, vendorReputation = true, vendorBattleground = true, vendorPvP = true,
    questRep = "always", questRaid = true, craftBy = "anyone", auction = true }) do everything[k] = v end
P("== Sources.AuctionIds")
local ids, priced, last, counts = ns.Sources.AuctionIds(IDS, everything, Noop)
P(Show(ids), priced, last, Show(counts))
for _, id in ipairs({ 1401, 1402, 1404, 1001 }) do P("variants", id, Show(BySuffix(ns.Sources.AuctionVariants(id)))) end
Of(ns, "everything", everything)

local CRAFTED = { 1201, 1202, 1203, 1204, 1205, 1206, 1207, 1208 }
for _, c in ipairs({ { "known" }, { "known", false }, { "known", true, 5 }, { "mine" }, { "anyone" } }) do
    local db = Copy(defaults)
    db.professions.Alt = { [165] = 300 } -- (could learn 1208's recipe, which nobody knows; it binds when picked up)
    db.craftBy, db.craftLearnable, db.craftSkillAhead = c[1], c[2] ~= false, c[3] or 0
    Of(ns, ("crafted by %s, learnable %s, ahead %d"):format(c[1], tostring(db.craftLearnable), db.craftSkillAhead), db, CRAFTED)
end

local AUCTIONED = { 1001, 1103, 1302, 1401, 1402, 1404 }
for _, a in ipairs({ { "last scan only", { auctionLastScan = true } }, { "max 2 days", { auctionMaxAge = 2 } },
    { "max 1 gold", { auctionMaxPrice = 1 } }, { "0.5 gold per level", { auctionPerLevel = 0.5 } },
    { "only alone", { auctionOnlyAlone = true } }, { "lasts 4", { auctionMinLast = 4 } } }) do
    local db = Copy(everything)
    for k, v in pairs(a[2]) do db[k] = v end
    Of(ns, "auction, " .. a[1], db, AUCTIONED)
end
for _, q in ipairs({ { "rep never", { questRep = "never" } }, { "no class quests", { questClass = false } },
    { "no profession quests", { questProfession = false } }, { "no repeatable", { questRepeatable = false } },
    { "no dungeon quests", { dungeonQuests = false } }, { "no world quests", { worldQuests = false } },
    { "Deadmines off", { dungeonsOff = { ["The Deadmines"] = true } } }, { "no trash", { trash = false } }, { "below 0", { questBelow = 0, dungeonBelow = 0 } } }) do
    local db = Copy(everything)
    for k, v in pairs(q[2]) do db[k] = v end
    Of(ns, q[1], db, { 1001, 1003, 1004, 1005, 1006, 1007, 1009, 1101, 1103, 1104, 1107 })
end

ns.db.auction = true
Run(ns, "run: auction house on")
ns.db.vendors, ns.db.vendorReputation, ns.db.vendorBattleground, ns.db.vendorPvP = true, true, true, true
Run(ns, "run: vendors too")
ns.db.multiSpec = true
for _, line in ipairs(ns.Core.Lines()) do ns.Core.SelectLine(line.key, true) end
P("== lines", Show(ns.Core.Lines()))
Run(ns, "run: both specs")
ns.Core.Veto(1104, true)
ns.Core.Veto("1402:12722", true)
P("== vetoed", Show(ns.Core.Vetoed()))
Run(ns, "run: two vetoes")
ns.Core.Veto(1104, false)
ns.Core.Veto("1402:12722", false)
Send("BANKFRAME_OPENED")
Send("BANKFRAME_CLOSED")
Run(ns, "run: bank seen")
Fake.level = 42
Run(ns, "run: level 42")
Fake.level = 20
ns.db.multiSpec = false
ns.Core.SelectLine(ns.Core.Lines()[2].key, true)
Run(ns, "run: Prot alone")
ns.Core.Defaults()
Run(ns, "run: defaults again, fresh", true)

---------------------------------------------------------------- a fresh start while the job runs

-- `how` starts over (Core.Refresh(true) or Core.Reset) once the running job
-- has scored a few items; the route must be the one an undisturbed run makes.
local function Race(title, how)
    ns.Core.Refresh(true)
    Pump()
    local clean = RouteText(ns)
    Errors()
    ns.Core.Refresh(true)
    local calls = Fake.scoreCalls
    Pump(function() return Fake.scoreCalls >= calls + 5 end)
    P("== race: " .. title, "(status " .. ns.Core.status .. ")")
    how()
    Pump()
    P("errors", #Fake.errors, "status", ns.Core.status, "same route as an undisturbed run:", RouteText(ns) == clean)
    Errors()
end
Race("Refresh(true) mid-run", function() ns.Core.Refresh(true) end)
Race("Reset mid-run", function() ns.Core.Reset() end)

---------------------------------------------------------------- session 2: the saved caches

local saved = ns.db
Fake.Unload()
ns = Load(saved)
Run(ns, "session 2: saved scores")

---------------------------------------------------------------- the other addons missing

Fake.Unload()
Fake.Auctionator()
Auctionator.API.v1 = {}
Fake.BiS(3)
SkillUpForever = nil
ItemDB, QuestDB, NpcDB, LibQuestieDB = nil, nil, nil, nil
Fake.addons.QuestieDB = nil
ns = Load(nil)
ns.db.auction = true
Addons(ns, "old BiS, Auctionator without its API, SkillUp disabled, QuestieDB absent")
Run(ns, "run: too little")
Auctionator = nil
Fake.addons.Auctionator = nil
ForeverLevelingBiS_API = nil
ForeverDungeonJournal_NS = nil
Fake.addons.ForeverDungeonJournal = nil
Addons(ns, "none")
P("dungeons", Show(ns.Sources.DungeonList()), "counts", Show(ns.Sources.Counts()))

-- SkillUp Forever still loading its data: no crafted items yet, and the scan isn't kept.
Fake.All()
Fake.addons.QuestieDB, Fake.addons.Auctionator, Fake.addons.ForeverDungeonJournal = { "4.2.1" }, { "11.0.5" }, { "2.0.3" }
Fake.Unload()
Fake.skillUpLoading = true
ns = Load(nil)
P("== SkillUp loading", "ready", ns.Sources.Ready(), "counts", Show(ns.Sources.Counts()))
Run(ns, "run: SkillUp loading")
P("scan kept", ns.db.cache and ns.db.cache.scan ~= nil)
Fake.skillUpLoading = false
Run(ns, "run: SkillUp loaded")
P("scan kept", ns.db.cache and ns.db.cache.scan ~= nil)

local callers = {}
for caller in pairs(Fake.callers) do callers[#callers + 1] = caller end
table.sort(callers)
P("== Auctionator callers", table.concat(callers, ", "))

---------------------------------------------------------------- a working run with some addons absent

-- The keys the saved caches are kept under: a change to them makes every
-- player's caches start over.
local function Keys(db, title)
    P("== cache keys: " .. title)
    local cache = db.cache or {}
    P("scan", cache.scan and cache.scan.key)
    local names = {}
    for name in pairs(cache.scores or {}) do names[#names + 1] = name end
    table.sort(names)
    for _, name in ipairs(names) do
        local lines = {}
        for key in pairs(cache.scores[name]) do lines[#lines + 1] = key end
        table.sort(lines, function(a, b) return tostring(a) < tostring(b) end)
        for _, key in ipairs(lines) do P("sig", name, key, cache.scores[name][key].sig) end
    end
end
Keys(saved, "session 2")

Fake.Unload()
Auctionator, SkillUpForever = nil, nil
ItemDB, QuestDB, NpcDB, LibQuestieDB = nil, nil, nil, nil
Fake.addons.QuestieDB, Fake.addons.Auctionator = nil, nil
ns = Load(nil)
ns.db.auction = true
Addons(ns, "Forever Leveling BiS and Dungeon Journal only")
Run(ns, "run: BiS and Dungeon Journal only, auction house on")
Keys(ns.db, "BiS and Dungeon Journal only")

---------------------------------------------------------------- recipes to learn: whether they can be had

-- Tester could learn every blacksmithing and leatherworking recipe nobody
-- knows: 1203's a trainer teaches; 1204's 3004 only drops, and its second
-- recipe 3009 a vendor of Tester's faction sells; 1205's only the other
-- faction's vendor sells; 1208's was seen at the auction house a day ago.
-- 1205 and 1208 bind when picked up: Tester's skill is the one that counts.
-- A fresh session whose run has the auction house off as a gear source, and
-- "only my last scan" on: the run still finds the last scan's day.
Fake.All()
Fake.addons.QuestieDB, Fake.addons.Auctionator = { "4.2.1" }, { "11.0.5" }
Fake.Unload()
ns = Load(nil)
ns.db.auctionLastScan = true
ns.Core.Refresh()
Pump()
Errors()
local function Patterns(title, changes)
    local db = Copy(ns.db)
    db.auctionLastScan = false
    db.professions = { Tester = { [164] = 300, [165] = 300 } }
    for k, v in pairs(changes or {}) do db[k] = v end
    Of(ns, "patterns, " .. title, db, { 1203, 1204, 1205, 1208 })
end
Patterns("this SkillUp lacks RecipeSources")
Fake.SkillUp(true)
Fake.skillUpLoading = true
Patterns("RecipeSources still loading")
Fake.skillUpLoading = false
Patterns("RecipeSources loaded")
Patterns("switch off", { craftObtainable = false })
Patterns("seen today only", { auctionMaxAge = 0 })
Patterns("whatever the gear price caps", { auctionMaxPrice = 1, auctionPerLevel = 0.5 })
Patterns("last scan only (seen a day before it)", { auctionLastScan = true })
Auctionator.Database.db["4008"].age = 0
Patterns("last scan only (seen that day)", { auctionLastScan = true })
Auctionator, Fake.addons.Auctionator = nil, nil
Patterns("Auctionator absent")

-- Sources tells when a pattern was still being read; a run that saw one asks
-- an open window for a later run, three at most a session.
P("== later runs while patterns are read")
Fake.SkillUp(true)
ns.Sources.Forget()
ns.Sources.PatternsWaiting()
Fake.skillUpLoading = true
Patterns("RecipeSources loading again")
P("waiting after a loading answer", ns.Sources.PatternsWaiting(), "then", ns.Sources.PatternsWaiting())
Fake.skillUpLoading = false
Patterns("RecipeSources loaded again")
P("waiting after a loaded answer", ns.Sources.PatternsWaiting())
ns.UI.IsShown = function() return true end
local runs, refresh, waiting = 0, ns.Core.Refresh, ns.Sources.PatternsWaiting
ns.Core.Refresh = function(...) runs = runs + 1 return refresh(...) end
ns.Sources.PatternsWaiting = function() return true end
ns.Core.Refresh()
Pump()
P("patterns always waiting: later runs", runs - 1)
ns.Sources.PatternsWaiting = waiting
Errors()

-- Runs made before the later one is due (the player clicking settings) leave
-- all three: each is let finish, the timer still waiting.
ns = Load(nil)
ns.Core.Refresh()
Pump()
ns.UI.IsShown = function() return true end
ns.Sources.PatternsWaiting = function() return true end
runs, refresh = 0, ns.Core.Refresh
ns.Core.Refresh = function(...) runs = runs + 1 return refresh(...) end
local function JobDone()
    for _, f in ipairs(frames) do
        if f.scripts.OnUpdate then return false end
    end
    return true
end
for _ = 1, 3 do
    refresh()
    Pump(JobDone)
end
P("three runs before the later one: later runs so far", runs)
Pump()
P("three runs before the later one: later runs", runs)
Errors()

io.write(table.concat(out, "\n"), "\n")
