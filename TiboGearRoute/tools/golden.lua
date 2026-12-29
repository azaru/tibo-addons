-- Development tool, not part of the addon: the addon's logic (everything but
-- its window) run outside the game against tools/fakes.lua, printing the
-- routes it builds and what Sources answers, as stable text. A change that
-- should not change behaviour must leave the output identical.
-- Usage (from TiboGearRoute/, needs LuaJIT or Lua 5.1):
--   luajit tools/golden.lua | diff -u tools/golden.expected - && echo identical
-- License: GPL-3.0-or-later.

local Fake = dofile("tools/fakes.lua")
-- The kit is not loaded here: its language as with nothing chosen, the
-- client's (Locale.lua reads it).
TiboKit = { Language = function() return GetLocale() end }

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
local SKIP = { ["Widgets.lua"] = true, ["Others.lua"] = true, ["Shopping.lua"] = true, ["UI.lua"] = true,
    ["AuctionTab.lua"] = true, ["Settings.lua"] = true, ["Minimap.lua"] = true }
local function Noop() end

-- A session: TiboHub's files, then the addon's, as the game loads them,
-- with saved variables `db` (nil: none yet).
local function Load(db)
    frames = {}
    TiboGearRouteDB = db
    for line in io.lines("../TiboHub/TiboHub.toc") do
        if line:match("%.lua$") then assert(loadfile("../TiboHub/" .. line))("TiboHub", {}) end
    end
    local ns = { UI = { Update = Noop, Progress = Noop, IsShown = function() return false end },
        Others = { Save = Noop, Route = Noop } }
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

-- ("%.<n>f"):format(v), but an exact tie (4.25 to 1 place) rounded away from
-- zero: two LuaJIT builds (Homebrew's, Ubuntu's) break it differently. v is a
-- tie when v * 2^(n+1) is an odd integer; nothing else changes.
local function Fixed(v, n)
    local m = v * 2 ^ (n + 1)
    if m == math.floor(m) and m % 2 == 1 then v = v + (v < 0 and -0.25 or 0.25) * 10 ^ -n end
    return ("%." .. n .. "f"):format(v)
end

-- A value as stable text: numbers rounded (Fixed), table keys sorted.
local function Show(v)
    if type(v) == "number" then
        if v == math.floor(v) and math.abs(v) < 1e15 then return ("%d"):format(v) end
        return (Fixed(v, 4):gsub("0+$", ""))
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
    if s.perSpec then text = text .. " | perSpec " .. Show(s.perSpec) end
    if s.set then text = text .. " | set " .. Show(s.set) end
    if s.enchant then text = text .. " | enchant " .. Show(s.enchant) end
    return text
end

local function RouteText(ns)
    local lines = {}
    for i, s in ipairs(ns.Core.result and ns.Core.result.steps or {}) do lines[i] = StepText(s) end
    return table.concat(lines, "\n")
end

local DEBUG_KEYS = { "status", "complete", "scoresApi", "catalogItems", "dungeons", "crafting", "sources", "specs",
    "itemsWithSource", "judged", "wearable", "loading", "setAside", "missing", "weightsTo", "heavierArmorFrom",
    "auction", "owned", "addons", "vendorKinds", "vendorSample", "setAsideSample", "vetoed", "multiSpec", "route", "skipped" }

-- A line of the dump's route or skipped (Core.Dump's StepLines, from step `s`)
-- with its two scores, which the addon writes with %.1f, written again with
-- Fixed: found by the addon's own text, or the run stops.
local function DumpLine(line, s)
    local function Swap(at, old, new)
        local i = line:find(old, at, true)
        if not i then error(("score %q not found in dump line %q"):format(old, line)) end
        line = line:sub(1, i - 1) .. new .. line:sub(i + #old)
        return i + #new
    end
    local at = Swap(1, (") %.1f <- "):format(s.score), ") " .. Fixed(s.score, 1) .. " <- ")
    Swap(at, (" (%s) %.1f | "):format(tostring(s.prevId), s.prevScore),
        " (" .. tostring(s.prevId) .. ") " .. Fixed(s.prevScore, 1) .. " | ")
    return line
end

local function Report(ns, title)
    local C = ns.Core
    P("== " .. title)
    P("status", C.status, C.error and Strip(C.error) or "")
    local r = C.result
    if r then
        P("result", Show({ complete = r.complete, loading = r.loading, level = r.level, maxLevel = r.maxLevel,
            weightsTo = r.weightsTo, specs = r.specs, several = r.several, average = r.average }))
        P(RouteText(ns))
        -- (with auctionMissed: what the price caps leave out now)
        for _, m in ipairs(r.missed or {}) do P("missed " .. StepText(m)) end
        -- (what the levels rule skips now, and the better one it waits for)
        for _, s in ipairs(r.skipped or {}) do
            P(("skipped %s | better %d%s at %d"):format(StepText(s), s.betterId,
                s.betterSuffix and (":" .. s.betterSuffix) or "", s.betterLevel))
        end
    end
    P("cache", C.timing and C.timing.cache)
    if ns.db.debug then ns.Core.Dump(true) end -- (with the vendor gear)
    local d = ns.db.debug or {}
    -- (the steps the dump's route and skipped were written from, line for line)
    local steps = { route = r and r.steps, skipped = r and r.skipped }
    for _, k in ipairs(DEBUG_KEYS) do
        if type(d[k]) == "table" and k ~= "sources" and k ~= "auction" and k ~= "owned" and k ~= "vendorKinds" then
            P("dump." .. k)
            for i, line in ipairs(d[k]) do
                P("  " .. (steps[k] and DumpLine(line, steps[k][i]) or tostring(line)))
            end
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
local PLAYER = { faction = "A", raceMask = 1, classMask = 1, level = 20 }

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
    ns.Sources.StartRun() -- (what it keeps is for one run)
    for _, id in ipairs(ids or IDS) do
        local sources, loading = ns.Sources.Of(id, Fake.ITEMS[id][3], PLAYER, db)
        P(id, Show(BySuffix(sources)), loading)
    end
end

-- What TiboHub answers of what quests use items for, their kinds and the
-- quests after them (nil each without QuestieDB).
local function QuestUses()
    P("quest uses complete", Show(TiboHub.Items.QuestUsesComplete()))
    for _, id in ipairs({ 9101, 9102, 9103, 9002, 1001 }) do
        P("quest uses", id, Show(TiboHub.Items.QuestUses(id)))
    end
    for _, quest in ipairs({ 521, 523, 524, 525, 526, 527, 999 }) do
        P("sort", quest, Show({ TiboHub.Quests.Sort(quest) }))
    end
    for _, quest in ipairs({ 501, 502, 506, 521, 523 }) do
        P("followups", quest, Show(TiboHub.Quests.Followups(quest)))
    end
    P("quest uses complete, walked", Show(TiboHub.Items.QuestUsesComplete()))
end

-- What TiboHub's real files answer from the fakes, beyond what the route
-- asks: drops, the quest an item begins, NPC levels and flags, the quests'
-- own rules, the journal's kinds of loot and quests, its raids and chains.
local function HubAnswers(title)
    local H = TiboHub
    P("== TiboHub answers: " .. title)
    P("items", Show({ npcDrops = H.Items.NpcDrops(1106), objectDrops = H.Items.ObjectDrops(1103),
        startQuest = H.Items.StartQuest(9002), noQuest = H.Items.StartQuest(1001) or false,
        teaches = H.Items.TeachesSpell(4004), npc = H.Items.Npc(901), noNpc = H.Items.Npc(999) or false,
        object = H.Items.Object(1901), noObject = H.Items.Object(1) or false }))
    for _, quest in ipairs({ 512, 513, 514, 515, 516, 517, 518 }) do P("quest", quest, Show(H.Quests.Get(quest))) end
    P("race masks", Show({ H.Quests.RaceMask(95), H.Quests.RaceMask(96) }), "allows",
        Show({ H.Quests.MaskAllows(2 ^ 32, 2 ^ 32), H.Quests.MaskAllows(2 ^ 32, 1), H.Quests.MaskAllows(2 ^ 33 + 1, 1),
            H.Quests.MaskAllows(nil, nil), H.Quests.MaskAllows(4, nil) }))
    P("flags", Show({ H.Vendors.HasFlag(801, "REPAIR"), H.Vendors.HasFlag(802, "REPAIR"), H.Vendors.HasFlag(807, "VENDOR"),
        H.Vendors.HasFlag(703, "VENDOR") == nil, H.Vendors.HasFlag(801, "NO_SUCH_FLAG") == nil, H.Vendors.HasFlag(901, "NONE") }))
    QuestUses()
end

-- Dungeons.QuestIndex: its four tables, a line each.
local function QuestIndex()
    local q = TiboHub.Dungeons.QuestIndex()
    for _, k in ipairs({ "dungeon", "raid", "hidden", "leadsTo" }) do P("quest index", k, Show(q[k])) end
end

-- What TiboHub reads of Dungeon Journal: trash and loot chests, shared loot,
-- random enchants, "choose one" rewards and the quests before them, what isn't
-- indexed, and the raids and chains apart.
local function JournalAnswers()
    local D = TiboHub.Dungeons
    local j = D.Journal()
    P("== TiboHub answers: Dungeon Journal")
    for _, id in ipairs({ 1103, 1108, 1110, 1111, 1201, 1109 }) do P("loot", id, Show(j.loot[id])) end
    for _, id in ipairs({ 1112, 1113, 1114, 1115 }) do P("quests", id, Show(j.quests[id])) end
    P("raids", Show(D.Raids().list), Show(D.Raids().loot))
    P("chains", Show(D.Chains().list), Show(D.Chains().quests))
    QuestIndex()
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
HubAnswers("QuestieDB's globals")
JournalAnswers()
-- (1207 is not loaded yet: the first run loads it)
Of(ns, "crafted, before the game loads 1207", ns.db, { 1205, 1206, 1207 })

Run(ns, "run: defaults (Arms)")
local defaults = Copy(TiboGearRouteDB)
Of(ns, "defaults", defaults)
-- (the quests' own rules: a race past 2^32 refused to a Human and given to its
-- own race; the highest level a quest is taken at. What Sources read of an
-- item is kept for the session, for one player: forgotten around the others)
local QUEST_RULED = { 1010, 1011, 1012, 1013, 1014, 1015, 1016 }
for _, other in ipairs({ { "a Skyborne player (race 95)", { raceMask = ns.QuestSource.RaceMask(95) } },
    { "a race 96 player", { raceMask = ns.QuestSource.RaceMask(96) } }, { "a level 14 player", { level = 14 } } }) do
    local player = Copy(PLAYER)
    for k, v in pairs(other[2]) do player[k] = v end
    ns.Sources.Forget()
    P("== Sources.Of: quests' own rules, " .. other[1])
    for _, id in ipairs(QUEST_RULED) do P(id, Show(ns.Sources.Of(id, Fake.ITEMS[id][3], player, defaults))) end
end
ns.Sources.Forget()

local everything = Copy(TiboGearRouteDB)
for k, v in pairs({ vendors = true, vendorReputation = true, vendorBattleground = true, vendorPvP = true,
    questRep = "always", questRaid = true, craftBy = "anyone", auction = true }) do everything[k] = v end
P("== Sources.AuctionIds")
local ids, priced, last, counts = ns.Sources.AuctionIds(IDS, everything)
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
-- (an empty slot takes a free item replaced a level later, not one that costs
-- money: bought, or a craft whose materials have a price)
for _, case in ipairs({ { false }, { 100 }, { 100, "craft" } }) do
    local price, kind = case[1], case[2]
    local g = { key = "NECK", tolerance = 0.1, worn = { { score = 0 } }, candidates = {
        { id = 1, score = 10, sources = { { level = 20, price = price or nil, minLast = 5, type = kind } } },
        { id = 2, score = 20, sources = { { level = 21, price = price or nil, minLast = 5, type = kind } } } } }
    local got = {}
    for _, s in ipairs(ns.Route.Build({ g }, 20, 30, 0, 3)) do got[#got + 1] = s.level .. ":" .. s.id end
    P("== Route.Build, empty slot, price " .. tostring(price) .. (kind and (", a " .. kind) or ""), table.concat(got, " "))
end
-- (a cap per score point: an upgrade too dear for what it adds is passed over,
-- for the item's next source or the next item)
for _, perPoint in ipairs({ 0, 1000 }) do
    local g = { key = "LEGS", tolerance = 0.1, worn = { { id = 9, score = 10 } }, candidates = {
        { id = 1, score = 20, sources = { { level = 20, price = 50000 } } },
        { id = 2, score = 15, sources = { { level = 20, price = 1000 } } },
        { id = 3, score = 18, sources = { { level = 20, price = 100000 }, { level = 25, quest = 77 } } } } }
    local got = {}
    for _, s in ipairs(ns.Route.Build({ g }, 20, 30, 0, 0, nil, perPoint)) do got[#got + 1] = s.level .. ":" .. s.id end
    P("== Route.Build, " .. perPoint .. " copper per point", table.concat(got, " "))
end
-- (a cap per level worn: leggings 1 at 3 gold, replaced by 3 at 22, last 2
-- levels: over 1 gold per level they are passed over, and 2 at 1.5 gold,
-- within the tolerance of 1, is taken (it lasts until 22 too). 4, at 1000
-- gold, nothing replaces: worn until 30, 7 levels, it is passed over under
-- any cap. The same for a craft with a price)
local function PerUse(title, kind, perUse, second, noQuest)
    local first = { { level = 20, price = 30000, type = kind } }
    if not noQuest then first[2] = { level = 21, quest = 78 } end
    local g = { key = "LEGS", tolerance = 0.1, worn = { { id = 9, score = 10 } }, candidates = {
        { id = 1, score = 20, sources = first },
        { id = 2, score = second, sources = { { level = 20, price = 15000, type = kind } } },
        { id = 3, score = 30, sources = { { level = 22, quest = 77 } } },
        { id = 4, score = 40, sources = { { level = 23, price = 10000000, type = kind } } } } }
    local got = {}
    for _, s in ipairs(ns.Route.Build({ g }, 20, 30, 0, 0, nil, 0, perUse)) do
        got[#got + 1] = s.level .. ":" .. s.id .. ":" .. tostring(s.source.type)
    end
    P("== Route.Build, " .. title .. kind .. ", " .. perUse .. " copper per level worn", table.concat(got, " "))
end
for _, kind in ipairs({ "auction", "craft" }) do
    for _, perUse in ipairs({ 0, 10000, 20000 }) do PerUse("", kind, perUse, 19) end
end
-- (2 at 15 instead, which 1 would replace: 1 at 3 gold, open at 20 and passed
-- over, doesn't count, so 2 lasts until 3 at 22 and is taken; with its quest
-- at 21, 1 still comes then, so 2 lasts a level and is passed over too, and
-- at 21 leggings 1 come from their quest)
PerUse("a better one passed over doesn't count, ", "auction", 10000, 15, true)
PerUse("a better one passed over, from its quest a level later, ", "auction", 10000, 15)
-- (at the last level planned no level is left to wear an item: a copper is over
-- the cap per level worn)
do
    local g = { key = "LEGS", tolerance = 0.1, worn = { { id = 9, score = 10 } }, candidates = {
        { id = 1, score = 20, sources = { { level = 30, price = 1 } } } } }
    local got = {}
    for _, perUse in ipairs({ 0, 10000 }) do
        got[#got + 1] = perUse .. ": " .. #ns.Route.Build({ g }, 30, 30, 0, 0, nil, 0, perUse) .. " steps"
    end
    P("== Route.Build, at the last level planned, 1 copper", table.concat(got, ", "))
end
-- (an item the cap per level worn leaves out even worn until the last level
-- planned never replaces another: chest 2 at 1000 gold opens at 29, a level
-- before the end, so chest 1 at 9.5 gold lasts 10 levels, not 9, and passes
-- 1 gold per level)
do
    local g = { key = "CHEST", tolerance = 0.1, worn = { { id = 9, score = 10 } }, candidates = {
        { id = 1, score = 20, sources = { { level = 20, price = 95000 } } },
        { id = 2, score = 40, sources = { { level = 29, price = 10000000 } } } }, dear = {} }
    local steps = ns.Route.Build({ g }, 20, 30, 0, 0, nil, 0, 10000)
    local got = {}
    for _, s in ipairs(steps) do got[#got + 1] = s.level .. ":" .. s.id .. " until " .. tostring(s.untilLevel) end
    for _, m in ipairs(ns.Route.Missed({ g }, steps, 20, 30, 0, 0, 0, 10000)) do got[#got + 1] = "missed " .. m.id end
    P("== Route.Build, one the cap can never take replaces nothing", table.concat(got, ", "))
end
-- (two rings, at 1 gold per level worn, ring 1 (20) going into the worse
-- slot (10) at 20: rings 2 (30) at 21 and 3 (40) at 25 come from quests.
-- Worn 12 beside it, ring 2 replaces the 12 and ring 1 lasts until ring 3,
-- 5 levels: at 1.5 gold it is taken; at 6 gold it is passed over, and listed
-- until 25. Worn 25 beside it, ring 1 is the worse of the two and ring 2
-- replaces it at 21: 1 level, so at 1.5 gold it is passed over, and listed)
for _, case in ipairs({ { 12, 15000 }, { 25, 15000 }, { 12, 60000 } }) do
    local beside, price = case[1], case[2]
    local g = { key = "FINGER", tolerance = 0.1, worn = { { id = 9, score = 10 }, { id = 8, score = beside } },
        candidates = {
            { id = 1, score = 20, sources = { { level = 20, price = price, type = "auction" } } },
            { id = 2, score = 30, sources = { { level = 21, quest = 81 } } },
            { id = 3, score = 40, sources = { { level = 25, quest = 82 } } } }, dear = {} }
    local steps = ns.Route.Build({ g }, 20, 30, 0, 0, nil, 0, 10000)
    local got = {}
    for _, s in ipairs(steps) do got[#got + 1] = s.level .. ":" .. s.slot .. ":" .. s.id end
    for _, m in ipairs(ns.Route.Missed({ g }, steps, 20, 30, 0, 0, 0, 10000)) do
        got[#got + 1] = ("missed %d over %d at %d until %s"):format(m.id, m.prevId, m.perPoint, tostring(m.untilLevel))
    end
    P(("== Route.Build, two rings, worn %d beside, ring 1 at %d copper, 10000 copper per level worn"):format(
        beside, price), table.concat(got, ", "))
end
-- (the hands judged together: a hand's tolerance is of both hands' score; a
-- two-hander beats both and empties the other hand; a worn two-hander keeps
-- the other hand empty until a one-hander and what the other hand can take
-- beat it together)
local function Hands(title, main, off, level)
    main.key, off.key, main.pair, off.pair = "MAINHAND", "OFFHAND", "OFFHAND", "MAINHAND"
    main.tolerance, off.tolerance = 0.15, 0.15
    local got = {}
    for _, s in ipairs(ns.Route.Build({ main, off }, level or 20, 30, 0, 0)) do
        got[#got + 1] = ("%d:%s:%d gain %s of %s until %s"):format(s.level, s.group, s.id, Show(s.gain), Show(s.base),
            tostring(s.untilLevel))
    end
    P("== Route.Build, hands: " .. title, table.concat(got, ", "))
end
Hands("+4 of 40 isn't 15%, +7 is",
    { worn = { { id = 9, score = 20 } }, candidates = { { id = 1, score = 24, sources = { { level = 20 } } },
        { id = 2, score = 27, sources = { { level = 25 } } } } },
    { worn = { { id = 8, score = 20 } }, candidates = {} })
Hands("a two-hander beats both hands, and empties the other",
    { worn = { { id = 9, score = 20 } }, candidates = {
        { id = 1, score = 30, twoHand = true, sources = { { level = 20 } } },
        { id = 2, score = 42, twoHand = true, sources = { { level = 24 } } } } },
    { worn = { { id = 8, score = 15 } }, candidates = {} })
Hands("a worn two-hander, for a one-hander and a shield",
    { worn = { { id = 9, score = 30, twoHand = true } }, candidates = { { id = 1, score = 20, sources = { { level = 20 } } } } },
    { worn = { { score = 0 } }, candidates = { { id = 2, score = 15, sources = { { level = 20 } } } } })
Hands("a worn two-hander, kept: a one-hander and a shield don't beat it",
    { worn = { { id = 9, score = 40, twoHand = true } }, candidates = { { id = 1, score = 20, sources = { { level = 20 } } } } },
    { worn = { { score = 0 } }, candidates = { { id = 2, score = 15, sources = { { level = 20 } } } } })

-- (what the caps leave out: each priced item past a cap that beats what is
-- worn as a swap must and is better than what the route has the slot hold
-- now, the cheapest per point first, three at most)
for _, perPoint in ipairs({ 0, 1000 }) do
    local g = { key = "LEGS", tolerance = 0.1, worn = { { id = 9, score = 10 } }, candidates = {
        { id = 2, score = 13, sources = { { level = 20, price = 1000 } } },
        { id = 7, score = 16, sources = { { level = 20, price = 20000 } } } }, dear = {
        { id = 4, score = 18, sources = { { level = 20, price = 60000, dear = true } } },
        { id = 5, score = 25, sources = { { level = 20, price = 900000, dear = true } } },
        { id = 6, score = 14, sources = { { level = 20, price = 50000, dear = true } } },
        { id = 8, score = 30, sources = { { level = 22, price = 70000, dear = true } } } } }
    local steps = ns.Route.Build({ g }, 20, 30, 2, 0, nil, perPoint)
    local got = {}
    for _, s in ipairs(steps) do got[#got + 1] = s.level .. ":" .. s.id end
    for _, m in ipairs(ns.Route.Missed({ g }, steps, 20, 30, 2, perPoint)) do
        got[#got + 1] = ("missed %d over %d at %d until %s"):format(m.id, m.prevId, m.perPoint, tostring(m.untilLevel))
    end
    P("== Route.Missed, " .. perPoint .. " copper per point", table.concat(got, ", "))
end
-- (the cap per level worn: leggings 1 at 3 gold last until 22, 2 levels;
-- over 1 gold per level they are left out and listed, under 2 gold the route
-- takes them)
for _, perUse in ipairs({ 10000, 20000 }) do
    local g = { key = "LEGS", tolerance = 0.1, worn = { { id = 9, score = 10 } }, candidates = {
        { id = 1, score = 20, sources = { { level = 20, price = 30000, type = "auction" } } },
        { id = 3, score = 30, sources = { { level = 22, quest = 77 } } } }, dear = {} }
    local steps = ns.Route.Build({ g }, 20, 30, 0, 0, nil, 0, perUse)
    local got = {}
    for _, s in ipairs(steps) do got[#got + 1] = s.level .. ":" .. s.id end
    for _, m in ipairs(ns.Route.Missed({ g }, steps, 20, 30, 0, 0, 0, perUse)) do
        got[#got + 1] = ("missed %d over %d at %d until %s"):format(m.id, m.prevId, m.perPoint, tostring(m.untilLevel))
    end
    P("== Route.Missed, " .. perUse .. " copper per level worn", table.concat(got, ", "))
end
-- (a belt a cap takes out of the route, for one not 20% worse: still listed,
-- kept until the better belt the route takes at 33)
do
    local g = { key = "WAIST", tolerance = 0.2, worn = { { id = 9, score = 12.9 } }, candidates = {
        { id = 2, score = 17, sources = { { level = 27, price = 5000 } } },
        { id = 4, score = 26, sources = { { level = 33, quest = 88 } } } }, dear = {
        { id = 3, score = 19.6, sources = { { level = 27, price = 41000, dear = true } } } } }
    local steps = ns.Route.Build({ g }, 27, 40, 2, 0)
    local got = {}
    for _, s in ipairs(steps) do got[#got + 1] = s.level .. ":" .. s.id end
    for _, m in ipairs(ns.Route.Missed({ g }, steps, 27, 40, 2, 0)) do
        got[#got + 1] = ("missed %d over %d at %d until %s"):format(m.id, m.prevId, m.perPoint, tostring(m.untilLevel))
    end
    P("== Route.Missed, a belt taken out by a cap", table.concat(got, ", "))
end
-- (an item the levels rule skips, not a cap: better leggings come at 22, within
-- `minLast` levels of 20. Only listed while the rule wouldn't skip it: minLast 0
-- or 2. Second: the item also has a craft under the caps, which the route
-- skipped for the same rule; a craft's cost counts as a price)
for _, case in ipairs({ { 3, false }, { 2, false }, { 0, false }, { 3, true }, { 0, true } }) do
    local minLast, cheap = case[1], case[2]
    local dearSources = { { level = 20, price = 60000, dear = true, type = "auction" } }
    local g = { key = "LEGS", tolerance = 0.1, worn = { { id = 9, score = 10 } }, candidates = {
        { id = 2, score = 20, sources = { { level = 22, quest = 91 } } } }, dear = {
        { id = 4, score = 15, sources = dearSources } } }
    if cheap then
        table.insert(g.candidates, { id = 4, score = 15, sources = { { level = 20, price = 1000, type = "craft" } } })
        table.insert(dearSources, 1, { level = 20, price = 1000, type = "craft" })
    end
    local steps = ns.Route.Build({ g }, 20, 30, 0, minLast)
    local got = {}
    for _, s in ipairs(steps) do got[#got + 1] = s.level .. ":" .. s.id end
    for _, m in ipairs(ns.Route.Missed({ g }, steps, 20, 30, 0, 0, minLast)) do
        got[#got + 1] = ("missed %d over %d at %d"):format(m.id, m.prevId, m.perPoint)
    end
    P(("== Route.Missed, minLast %d%s"):format(minLast, cheap and ", a craft under the caps too" or ""),
        table.concat(got, ", "))
end
-- (into an empty slot the rule skips what costs money: neither an auction
-- sighting nor a craft over a cap is listed)
for _, kind in ipairs({ "auction", "craft" }) do
    local g = { key = "LEGS", tolerance = 0.1, worn = { { score = 0 } }, candidates = {
        { id = 2, score = 20, sources = { { level = 22, quest = 91 } } } }, dear = {
        { id = 4, score = 15, sources = { { level = 20, price = 60000, dear = true, type = kind } } } } }
    local steps = ns.Route.Build({ g }, 20, 30, 0, 3)
    local got = {}
    for _, s in ipairs(steps) do got[#got + 1] = s.level .. ":" .. s.id end
    for _, m in ipairs(ns.Route.Missed({ g }, steps, 20, 30, 0, 0, 3)) do
        got[#got + 1] = ("missed %d into an empty slot at %d"):format(m.id, m.perPoint)
    end
    P("== Route.Missed, minLast 3, an empty slot, " .. kind, table.concat(got, ", "))
end
-- (what the caps leave out of the next five levels, each against what the route
-- holds by then: at 32 the route takes two-hander 2, which empties the other
-- hand. Two-hander 3 opens at 35, 4 at 37 and 5 at 38, a level too late; 6 at
-- 34 is worse than what is held, and 7, open already, is Missed's. In the
-- window: those of level 32 with Now, up to 37 with Next 5)
do
    local function Sword(id, score, level, price)
        return { id = id, score = score, twoHand = true, sources = { { level = level, price = price, type = "auction" } } }
    end
    local main = { key = "MAINHAND", pair = "OFFHAND", tolerance = 0.05, worn = { { id = 9, score = 170 } }, dear = {},
        candidates = { { id = 2, score = 460, twoHand = true, sources = { { level = 30, type = "dungeon" } } },
            { id = 8, score = 766, twoHand = true, sources = { { level = 45, type = "dungeon" } } },
            Sword(3, 697, 35, 1350000), Sword(4, 720, 37, 1500000), Sword(5, 740, 38, 1500000), Sword(6, 400, 34, 900000),
            Sword(7, 600, 31, 1200000) } }
    local off = { key = "OFFHAND", pair = "MAINHAND", tolerance = 0.05, worn = { { id = 10, score = 80 } }, dear = {},
        candidates = {} }
    local groups = { main, off }
    local steps = ns.Route.Build(groups, 32, 60, 0, 0, nil, 0, 5000)
    local got, missed = {}, ns.Route.Missed(groups, steps, 32, 60, 0, 0, 0, 5000)
    for _, s in ipairs(steps) do got[#got + 1] = s.level .. ":" .. s.id end
    for _, m in ipairs(ns.Route.MissedAhead(groups, steps, 32, 60, 0, 0, 0, 5000)) do missed[#missed + 1] = m end
    for _, m in ipairs(missed) do
        got[#got + 1] = ("missed %d at level %d over %d for %d until %s"):format(m.id, m.level, m.prevId, m.gain, tostring(m.untilLevel))
    end
    P("== Route.MissedAhead", table.concat(got, ", "))
    for _, range in ipairs({ "now", "soon" }) do
        local ids = {}
        for _, line in ipairs((ns.View.Lines(steps, { view = "level", range = range, level = 32, folded = {}, missed = missed }))) do
            if line.step and line.step.missed then ids[#ids + 1] = line.step.id end
        end
        P("== View.Lines, left out by price, " .. range, table.concat(ids, ", "))
    end
end
-- (the hand a two-hander empties: the route takes 2 at once, so two-hander 3 is
-- against it alone, not against it and the shield it takes off, which together
-- beat it; and shields 4 and 5, over the caps, aren't listed: that hand is taken)
do
    local function Dear(id, score, level, twoHand)
        return { id = id, score = score, twoHand = twoHand, sources = { { level = level, price = 900000, dear = true, type = "auction" } } }
    end
    local groups = { { key = "MAINHAND", pair = "OFFHAND", tolerance = 0.05, worn = { { id = 9, score = 170 } },
        dear = { Dear(3, 600, 30, true) }, candidates = { { id = 2, score = 460, twoHand = true, sources = { { level = 30, type = "dungeon" } } } } },
        { key = "OFFHAND", pair = "MAINHAND", tolerance = 0.05, worn = { { id = 10, score = 200 } },
            dear = { Dear(4, 260, 30), Dear(5, 280, 34) }, candidates = {} } }
    local steps = ns.Route.Build(groups, 32, 60, 0, 0)
    local got, missed = {}, ns.Route.Missed(groups, steps, 32, 60, 0, 0, 0)
    for _, s in ipairs(steps) do got[#got + 1] = s.level .. ":" .. s.id end
    for _, m in ipairs(ns.Route.MissedAhead(groups, steps, 32, 60, 0, 0, 0)) do missed[#missed + 1] = m end
    for _, m in ipairs(missed) do got[#got + 1] = ("missed %d at level %d for %d"):format(m.id, m.level, m.gain) end
    P("== Route.Missed, a shield the route's two-hander takes off", table.concat(got, ", "))
end
-- (what the levels rule skips at the character's level: the item the route
-- would have taken then, with the best better one and the level it comes at
-- (not the first to come, which may be skipped in turn); a skip at
-- a later level isn't listed, nor an empty slot's free item, which it takes;
-- a craft with a price is skipped as an item to buy is)
local function Skipped(title, groups, level, minLast)
    local steps, skipped = ns.Route.Build(groups, level, 30, 0, minLast)
    local got = {}
    for _, s in ipairs(steps) do got[#got + 1] = s.level .. ":" .. s.group .. ":" .. s.id end
    for _, s in ipairs(skipped) do
        got[#got + 1] = ("skipped L%d %s/%d %d over %s gain %s of %s, %d better at %d (%s)"):format(s.level, s.group,
            s.slot, s.id, tostring(s.prevId), Show(s.gain), Show(s.base), s.betterId, s.betterLevel, tostring(s.source.type))
    end
    P("== Route.Build, skipped: " .. title, table.concat(got, ", "))
end
Skipped("a free item, the best better one named, a later skip not listed",
    { { key = "LEGS", tolerance = 0.1, worn = { { id = 9, score = 10 } }, candidates = {
        { id = 1, score = 15, sources = { { level = 20, quest = 1, type = "quest" } } },
        { id = 2, score = 30, sources = { { level = 22, quest = 2, type = "quest" } } },
        { id = 5, score = 22, sources = { { level = 21, type = "dungeon" } } },
        { id = 3, score = 40, sources = { { level = 26, type = "dungeon" } } },
        { id = 4, score = 60, sources = { { level = 27, type = "dungeon" } } } } } }, 20, 3)
Skipped("minLast 0: nothing skipped",
    { { key = "LEGS", tolerance = 0.1, worn = { { id = 9, score = 10 } }, candidates = {
        { id = 1, score = 15, sources = { { level = 20, quest = 1, type = "quest" } } },
        { id = 2, score = 30, sources = { { level = 22, quest = 2, type = "quest" } } } } } }, 20, 0)
Skipped("an auction item, by its own minLast",
    { { key = "HEAD", tolerance = 0.1, worn = { { id = 9, score = 10 } }, candidates = {
        { id = 1, score = 15, sources = { { level = 20, price = 100, minLast = 5, type = "auction" } } },
        { id = 2, score = 30, sources = { { level = 23, quest = 2, type = "quest" } } } } } }, 20, 0)
Skipped("a craft with a price, by its own minLast",
    { { key = "HEAD", tolerance = 0.1, worn = { { id = 9, score = 10 } }, candidates = {
        { id = 1, score = 15, sources = { { level = 20, price = 100, minLast = 5, type = "craft" } } },
        { id = 2, score = 30, sources = { { level = 23, quest = 2, type = "quest" } } } } } }, 20, 0)
Skipped("an empty slot takes a free item",
    { { key = "NECK", tolerance = 0.1, worn = { { score = 0 } }, candidates = {
        { id = 1, score = 10, sources = { { level = 20, type = "quest", quest = 1 } } },
        { id = 2, score = 20, sources = { { level = 21, type = "quest", quest = 2 } } } } } }, 20, 3)
Skipped("an empty slot waits past an item to buy",
    { { key = "NECK", tolerance = 0.1, worn = { { score = 0 } }, candidates = {
        { id = 1, score = 10, sources = { { level = 20, type = "auction", price = 100 } } },
        { id = 2, score = 20, sources = { { level = 21, type = "quest", quest = 2 } } } } } }, 20, 3)
-- (something a little better at each level: what a pick waits for has to be
-- taken when it comes, not waited past in its turn, so each lasts 2 levels)
local function Ladder(from)
    local cands = {}
    for n = from, 5 do
        cands[#cands + 1] = { id = n, score = 10 * 1.5 ^ n, sources = { { level = 20 + n, price = 100, type = "auction" } } }
    end
    return cands
end
Skipped("a better one at each level, from 20", { { key = "WAIST", tolerance = 0.1, worn = { { score = 0 } },
    candidates = Ladder(0) } }, 20, 2)
Skipped("a better one at each level, from 21", { { key = "WAIST", tolerance = 0.1, worn = { { score = 0 } },
    candidates = Ladder(1) } }, 21, 2)
-- (nor is one the cap per level worn passes over, 1 gold for the 9 levels left, waited for)
do
    local steps, skipped = ns.Route.Build({ { key = "WAIST", tolerance = 0.1, worn = { { score = 0 } }, candidates = {
        { id = 1, score = 10, sources = { { level = 20, price = 100, type = "craft" } } },
        { id = 2, score = 20, sources = { { level = 21, price = 10000, type = "auction" } } },
        { id = 3, score = 40, sources = { { level = 24, quest = 1, type = "quest" } } } } } }, 20, 30, 0, 2, nil, 0, 2000)
    local got = {}
    for _, s in ipairs(steps) do got[#got + 1] = s.level .. ":" .. s.id end
    P("== Route.Build, nothing waited for that the cap per level worn passes over", table.concat(got, ", "), #skipped)
end
-- (how long an item lasts: what a looser cap lets in shortens it only when
-- the route takes that: 2, for 3 levels at most, never is; of the two of the
-- same score the cheaper goes)
for _, perUse in ipairs({ 1000, 1500, 3500 }) do
    local steps = ns.Route.Build({ { key = "WRIST", tolerance = 0.1, worn = { { score = 0 } }, candidates = {
        { id = 1, score = 10, sources = { { level = 20, price = 6000, type = "auction" } } },
        { id = 4, score = 10, sources = { { level = 20, price = 5900, type = "auction" } } },
        { id = 2, score = 15, sources = { { level = 23, price = 10000, type = "auction" } } },
        { id = 3, score = 20, sources = { { level = 26, quest = 1, type = "quest" } } } } } }, 20, 30, 0, 0, nil, 0, perUse)
    local got = {}
    for _, s in ipairs(steps) do got[#got + 1] = s.level .. ":" .. s.id end
    P("== Route.Build, " .. perUse .. " copper per level worn, a dear one to come", table.concat(got, ", "))
end
Skipped("a craft over a worn item, and one into an empty slot",
    { { key = "WRIST", tolerance = 0.1, worn = { { id = 9, score = 10 } }, candidates = {
        { id = 1, score = 15, sources = { { level = 20, price = 1000, type = "craft" } } },
        { id = 2, score = 30, sources = { { level = 22, quest = 2, type = "quest" } } } } },
      { key = "FEET", tolerance = 0.1, worn = { { score = 0 } }, candidates = {
        { id = 3, score = 15, sources = { { level = 20, price = 1000, type = "craft" } } },
        { id = 4, score = 30, sources = { { level = 22, quest = 4, type = "quest" } } } } } }, 20, 3)
Skipped("the hands: a two-hander over both, waiting for a better one",
    { { key = "MAINHAND", pair = "OFFHAND", tolerance = 0.15, worn = { { id = 9, score = 20 } }, candidates = {
        { id = 1, score = 42, twoHand = true, sources = { { level = 20, type = "dungeon" } } },
        { id = 2, score = 55, twoHand = true, sources = { { level = 22, type = "dungeon" } } } } },
      { key = "OFFHAND", pair = "MAINHAND", tolerance = 0.15, worn = { { id = 8, score = 15 } }, candidates = {
        { id = 3, score = 19, sources = { { level = 20, type = "quest", quest = 3 } } } } } }, 20, 3)
Skipped("two rings: one slot filled, the other skips",
    { { key = "FINGER", tolerance = 0.1, worn = { { id = 9, score = 10 }, { score = 0 } }, candidates = {
        { id = 1, score = 12, sources = { { level = 20, type = "quest", quest = 1 } } },
        { id = 2, score = 16, sources = { { level = 20, type = "dungeon" } } },
        { id = 3, score = 30, sources = { { level = 21, type = "dungeon" } } } } } }, 20, 3)
do
    local db = Copy(everything)
    db.auctionMaxPrice, db.auctionPerLevel = 1, 0.05
    P("== Sources.Of: over a price cap, apart")
    ns.Sources.StartRun()
    for _, id in ipairs(AUCTIONED) do
        local sources, _, cut = ns.Sources.Of(id, Fake.ITEMS[id][3], PLAYER, db, true)
        P(id, Show(BySuffix(sources)), Show(BySuffix(cut)))
    end
end
for _, q in ipairs({ { "rep never", { questRep = "never" } }, { "no class quests", { questClass = false } },
    { "no profession quests", { questProfession = false } }, { "no repeatable", { questRepeatable = false } },
    { "no dungeon quests", { dungeonQuests = false } }, { "no world quests", { worldQuests = false } },
    { "Deadmines off", { dungeonsOff = { ["The Deadmines"] = true } } }, { "no trash", { trash = false } }, { "below 0", { questBelow = 0, dungeonBelow = 0 } } }) do
    local db = Copy(everything)
    for k, v in pairs(q[2]) do db[k] = v end
    -- (1015: a quest that takes either of two professions; 1108: a loot chest
    -- the journal flags as trash; 1118: trash the journal doesn't flag)
    Of(ns, q[1], db, { 1001, 1003, 1004, 1005, 1006, 1007, 1009, 1015, 1101, 1103, 1104, 1107, 1108, 1118 })
end

ns.db.auction = true
Run(ns, "run: auction house on")
-- (at level 21 the route wears leggings from the bags; those with another
-- suffix at 1g 50s add 1.1 points over them)
Fake.level = 21
ns.db.auctionMaxPrice, ns.db.auctionMissed = 1, true
Run(ns, "run: level 21, auction under 1 gold, what it leaves out")
ns.db.auctionMaxPrice, ns.db.auctionPerPoint = 0, 0.1
Run(ns, "run: level 21, auction under 10 silver per point, what it leaves out")
ns.db.auctionPerPoint, ns.db.auctionMissed = 0, false
Fake.level = 20
ns.db.vendors, ns.db.vendorReputation, ns.db.vendorBattleground, ns.db.vendorPvP = true, true, true, true
Run(ns, "run: vendors too")
ns.db.multiSpec = true
for _, line in ipairs(ns.Core.Lines()) do ns.Core.SelectLine(line.key, true) end
P("== lines", Show(ns.Core.Lines()))
Run(ns, "run: both specs")
ns.db.specMix = "average"
Run(ns, "run: both specs, one route by their mean")
ns.db.specMix = "each"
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
-- (one route by the mean of both specs, Prot's scores scaled by both specs'
-- best candidates of each slot (x0.958 here, whatever is worn: Prot's worn
-- armor scores twice Arms'), Prot can't wear the gauntlets 1005 (they count
-- 0 for it: 3.75, under the bank's 1503), and the specs' best suffix of the
-- auction leggings differ: Arms' Bear 11.05, Prot's Owl 15.75; each is scored
-- for the other spec too, so Bear blends to (11.05 + 14.35 * 0.958) / 2 = 12.4
-- and Owl to (8.85 + 15.75 * 0.958) / 2 = 11.97)
ns.db.multiSpec, ns.db.specMix = true, "average"
for _, line in ipairs(ns.Core.Lines()) do ns.Core.SelectLine(line.key, true) end
Fake.prot[2001], Fake.prot[2002], Fake.prot[2004] = 10, 8, 4
Fake.protSuffix[12722], Fake.protSuffix[12691], Fake.protSuffix[12723] = 6.6, 8, 1
Fake.protNone[1005] = true
Run(ns, "run: both specs by their mean, on other scales", true)
Fake.prot[2001], Fake.prot[2002], Fake.prot[2004] = nil, nil, nil
Fake.protSuffix[12722], Fake.protSuffix[12691], Fake.protSuffix[12723] = nil, nil, nil
Fake.protNone[1005] = nil
ns.Core.Defaults()
Run(ns, "run: defaults again, fresh", true)
-- (a Forever Leveling BiS setting that changes scores without telling, the
-- Enemy type: the scores start over, and again once it is put back, as one
-- set of scores is kept per spec line)
local bisChar = ForeverLevelingBiSDB.chars[ForeverLevelingBiSChar.key]
for _, target in ipairs({ "beast", "humanoid" }) do
    bisChar.target = target
    ns.Core.Refresh()
    Pump()
    P("== scores after the Enemy type is " .. target, ns.Core.timing.cache)
    Errors()
end

---------------------------------------------------------------- the auction house's offers

-- (Core.WantsOffers: each group's offers against what is worn and owned, and
-- the same route as without them, with the auction house as a source or not)
do
    local function Offers(title)
        P("== offers: " .. title)
        for _, g in ipairs(ns.Core.GROUPS) do
            for _, o in ipairs(ns.Core.result.offers[g.key] or {}) do
                P(StepText(o), "value", Fixed(o.value * 10000, 4))
            end
        end
    end
    local auction, price = ns.db.auction, ns.db.auctionMaxPrice
    -- (what is priced asks for 21 and 22; the leggings with one suffix are 1.1 better than those in the bags)
    local minGain = ns.db.minGain
    Fake.level, ns.db.minGain = 22, 1
    for _, on in ipairs({ true, false }) do
        ns.db.auction, ns.db.auctionMaxPrice = on, 1
        ns.Core.WantsOffers = function() return false end
        ns.Core.Refresh()
        Pump()
        local plain = RouteText(ns)
        assert(ns.Core.result.offers == nil, "offers worked out unasked")
        ns.Core.WantsOffers = function() return true end
        ns.Core.Open()
        Pump()
        assert(RouteText(ns) == plain, "the offers change the route")
        Offers("the auction house a source " .. tostring(on) .. ", over a price cap of 1 gold")
    end
    ns.Core.WantsOffers = function() return false end
    ns.db.auction, ns.db.auctionMaxPrice = auction, price
    Fake.level, ns.db.minGain = 20, minGain
    ns.Core.Refresh()
    Pump()

    -- (the rule alone: hands, two rings, gear owned)
    local function One(id, score, price, twoHand)
        return { id = id, score = score, price = price, age = 0, twoHand = twoHand }
    end
    local function Owned(id, score, twoHand)
        return { id = id, score = score, twoHand = twoHand, sources = { { type = "owned", level = 1, owned = true } } }
    end
    local function Rule(title, groups)
        for _, g in ipairs(groups) do g.tolerance, g.candidates = 0.15, g.candidates or {} end
        P("== offers: " .. title)
        local found = ns.Route.Offers(groups, 20, 30, 2, 3)
        for _, g in ipairs(groups) do
            for _, o in ipairs(found[g.key] or {}) do P(StepText(o), "value", Fixed(o.value * 10000, 4)) end
        end
    end
    local function Pair(main, off)
        main.key, off.key, main.pair, off.pair = "MAINHAND", "OFFHAND", "OFFHAND", "MAINHAND"
        return { main, off }
    end
    Rule("a two-hander against both hands", Pair(
        { worn = { { id = 1, score = 10 } }, offers = { One(2, 17, 10000, true), One(3, 20, 10000, true), One(4, 13, 10000) } },
        { worn = { { id = 5, score = 6 } }, offers = { One(6, 9, 10000) } }))
    Rule("one hand against a worn two-hander, with the shield owned", Pair(
        { worn = { { id = 1, score = 15, twoHand = true } }, offers = { One(4, 13, 10000), One(7, 7, 10000) } },
        { worn = { { score = 0 } }, candidates = { Owned(5, 6) }, offers = { One(6, 9, 10000) } }))
    Rule("the worse ring, one owned", { { key = "FINGER", worn = { { id = 1, score = 3 }, { id = 2, score = 5 } },
        candidates = { Owned(3, 6), { id = 9, score = 20, sources = { { type = "quest", level = 24 } } } },
        offers = { One(4, 6, 100), One(5, 8, 100), One(6, 9, 1000000) } } })

    -- (a budget: against every combination there is, on small worlds made by a fixed sequence; prices of few
    -- different sums, so the shares keep the exact best)
    local seed = 7
    local function Next(n)
        seed = (seed * 1103515245 + 12345) % 2147483648
        return math.floor(seed / 65536) % n + 1
    end
    local function Sold(id, price, gain, twoHand, prevId, prevScore)
        return { id = id, gain = gain, twoHand = twoHand, prevId = prevId, prevScore = prevScore or 5,
            source = { type = "auction", price = price * 100 } }
    end
    local function Sum(plan)
        local price, gain = 0, 0
        for _, o in pairs(plan) do price, gain = price + o.source.price, gain + o.gain end
        return price, gain
    end
    local function Both(plan, heldTwo)
        local main, off = plan.MAINHAND, plan.OFFHAND
        return main and off and (main.twoHand or heldTwo or main.id == off.id)
    end
    for world = 1, 200 do
        local heldTwo, lists, keys = world % 3 == 0, {}, { "HEAD", "LEGS", "MAINHAND", "OFFHAND" }
        for _, key in ipairs(keys) do
            lists[key] = {}
            for n = 1, Next(4) do
                lists[key][n] = Sold(Next(12), Next(20), Next(30), key == "MAINHAND" and Next(3) == 1 or nil,
                    heldTwo and 99 or 1, heldTwo and key == "OFFHAND" and 0 or 5)
            end
        end
        local musts = world % 4 == 0 and { MAINHAND = lists.MAINHAND[1] } or world % 5 == 0 and { HEAD = lists.HEAD[1] } or {}
        local budget, best = (20 + Next(30)) * 100, 0
        local function Try(i, plan)
            local price, gain = Sum(plan)
            if price > budget or Both(plan, heldTwo) then return end
            if i > #keys then best = math.max(best, gain) return end
            if not musts[keys[i]] then Try(i + 1, plan) end
            for _, o in ipairs(musts[keys[i]] and { musts[keys[i]] } or lists[keys[i]]) do
                plan[keys[i]] = o
                Try(i + 1, plan)
                plan[keys[i]] = nil
            end
        end
        Try(1, {})
        local plan = ns.Route.Spend(lists, musts, budget)
        local price, gain = Sum(plan)
        assert(price <= budget and not Both(plan, heldTwo), "a budget passed, or both hands beside a two-hander")
        assert(gain == best, ("a budget not spent on the best: %d, not %d (world %d)"):format(gain, best, world))
        for key, o in pairs(musts) do assert(plan[key] == o, "what must be bought isn't") end
    end
    local dear = Sold(1, 500, 3)
    local plan = ns.Route.Spend({ HEAD = { dear }, LEGS = { Sold(2, 1, 1) } }, { HEAD = dear }, 100 * 100)
    assert(plan.HEAD == dear and not plan.LEGS, "what must be bought over the budget doesn't stop the rest")
    -- (as many offers as a full auction house: near the best, within the budget, and how long it takes)
    local many = {}
    for _, g in ipairs(ns.Core.GROUPS) do
        many[g.key] = {}
        for n = 1, 60 do many[g.key][n] = Sold(n, Next(30000), Next(300) / 10) end
    end
    local at = os.clock()
    plan = ns.Route.Spend(many, {}, 200000)
    io.stderr:write(("a budget over %d slots: %.1f ms\n"):format(#ns.Core.GROUPS, (os.clock() - at) * 1000))
    assert(Sum(plan) <= 200000, "a budget passed with many offers")
end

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

local saved = TiboGearRouteDB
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
P("== TiboHub answers: QuestieDB absent")
QuestUses()
Run(ns, "run: too little")
Auctionator = nil
Fake.addons.Auctionator = nil
ForeverLevelingBiS_API = nil
ForeverDungeonJournal_NS = nil
Fake.addons.ForeverDungeonJournal = nil
Addons(ns, "none")
P("dungeons", Show(ns.Sources.DungeonList()), "counts", Show(ns.Sources.Counts()))
-- (the journal is read once a session: a new one, to read it absent)
Load(nil)
P("== TiboHub answers: Dungeon Journal absent")
QuestIndex()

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
-- (a quest chain page's quests stand in for QuestieDB's: open-world quests)
Of(ns, "the journal's quests without QuestieDB", ns.db, { 1104, 1112, 1117 })
ns.db.worldQuests = false
Of(ns, "...open-world quests off", ns.db, { 1104, 1117 })
ns.db.worldQuests = true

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
    local db = Copy(TiboGearRouteDB)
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
-- (the profiler stopped: the runs never use up a frame, and the three end before the timer is due)
local profiler = debugprofilestop
debugprofilestop = function() return 0 end
for _ = 1, 3 do
    refresh()
    Pump(JobDone)
end
debugprofilestop = profiler
P("three runs before the later one: later runs so far", runs)
Pump()
P("three runs before the later one: later runs", runs)
Errors()

---------------------------------------------------------------- SkillUp telling its answers changed

-- A SkillUp with Subscribe, followed from the first run: what Sources kept of
-- its answers is dropped when it tells; an open window runs again then only
-- when the last run found something still loading, and the polling stands
-- down.
Fake.All()
Fake.addons.QuestieDB, Fake.addons.Auctionator = { "4.2.1" }, { "11.0.5" }
Fake.Unload()
Fake.SkillUp(true, true)
ns = Load(nil)
P("== SkillUp's Subscribe", "listeners before a run", #Fake.craftingListeners)
ns.Core.Refresh()
Pump()
P("listeners after a run", #Fake.craftingListeners)
Errors()
local learner = Copy(TiboGearRouteDB)
learner.professions = { Tester = { [164] = 300 } }
Of(ns, "1203's recipe from a trainer", learner, { 1203 })
Fake.RECIPES[3003][4] = 4003 -- (its recipe now from a pattern nobody sells)
Of(ns, "...from a pattern now, SkillUp silent: kept", learner, { 1203 })
Fake.CraftingChanged()
Of(ns, "...SkillUp told", learner, { 1203 })
Fake.RECIPES[3003][4] = nil
Fake.CraftingChanged()
ns.UI.IsShown = function() return true end
runs, refresh = 0, ns.Core.Refresh
ns.Core.Refresh = function(...) runs = runs + 1 return refresh(...) end
Fake.CraftingChanged()
Fake.CraftingChanged()
Pump()
P("SkillUp told twice, nothing loading: later runs", runs)
do
    local api = SkillUpForever.API
    local RecipeSources = api.RecipeSources
    api.RecipeSources = function() return nil, "loading" end
    Of(ns, "a pattern still loading", learner, { 1204 })
    api.RecipeSources = RecipeSources
end
refresh()
Pump()
P("a run after it, SkillUp followed: no polling, later runs", runs)
Fake.CraftingChanged()
Pump()
P("SkillUp told, a pattern was loading: later runs", runs)
Fake.skillUpLoading = true
Fake.CraftingChanged()
Pump()
P("SkillUp told, loading its recipes again: later runs", runs)
refresh()
Pump()
Fake.skillUpLoading = false
Fake.CraftingChanged()
Pump()
P("SkillUp told, its recipes were loading: later runs", runs)
Errors()

-- (the gathering professions by skill line ID, where the client has C_SkillInfo)
C_SkillInfo = { GetNumSkillLines = function() return 2 end, GetSkillLineInfo = function(i)
    return ({ { name = "Profesiones", isHeader = true }, { name = "Desuello", skillID = 393, rank = 140 } })[i]
end }
do
    local db = {}
    ns.Sources.RecordProfessions(db)
    P("== professions noted, C_SkillInfo", Show(db.professions))
end
C_SkillInfo = nil

---------------------------------------------------------------- QuestieDB through GetLibQuestieDB

-- QuestieDB 1.1.13 hands its tables out through GetLibQuestieDB(6, ...),
-- without the globals; one that refuses the contract counts as not loaded.
Fake.All()
Fake.Unload()
Fake.Questie(6)
ns = Load(nil)
Addons(ns, "QuestieDB through GetLibQuestieDB")
HubAnswers("QuestieDB's GetLibQuestieDB")
P("asked", table.concat(Fake.questieAsked, ", "))
do
    local db = Copy(TiboGearRouteDB)
    db.vendors = true
    Of(ns, "QuestieDB through GetLibQuestieDB", db, { 1001, 1010, 1011, 1016, 1301, 1302 })
end
Errors()
Fake.Unload()
GetLibQuestieDB = function() error("QuestieDB: contract refused") end
ns = Load(nil)
Addons(ns, "QuestieDB refusing the contract")
P("items", tostring(TiboHub.Items.Ids()), "rewarding", tostring(TiboHub.Quests.Rewarding(1001)))
Errors()
GetLibQuestieDB = nil

---------------------------------------------------------------- crafts priced by their materials

-- (Fake.CraftCosts: each craft's materials at the auction house's prices. With
-- the auction house on, a craft costs that: the route takes it or the auction
-- house, whichever is cheaper, and the price caps apply to it, and "Bought gear
-- lasts" (minLast); of two recipes, the cheaper. A cost not known whole is
-- none, as before)
Fake.CraftCosts()
Fake.All()
Fake.Unload()
Fake.SkillUp(true, true)
ns = Load(nil)
local COSTED = { 1209, 1210, 1211, 1212, 1213, 1214, 1215 }
local function Costs(title, changes, dear)
    local db = Copy(TiboGearRouteDB)
    db.auction = true
    for k, v in pairs(changes) do db[k] = v end
    P("== Sources.Of: crafts' costs, " .. title)
    ns.Sources.StartRun()
    for _, id in ipairs(COSTED) do
        local sources, loading, cut = ns.Sources.Of(id, Fake.ITEMS[id][3], PLAYER, db, dear)
        P(id, Show(sources), loading, Show(cut))
    end
end
Costs("auction house on", {})
Costs("auction house off", { auction = false, auctionMaxPrice = 1, auctionPerLevel = 0.05 })
Costs("at most 1 gold, what it leaves out", { auctionMaxPrice = 1 }, true)
Costs("at most 1 gold, without what it leaves out", { auctionMaxPrice = 1 })
Costs("at most 10 silver per level, what it leaves out", { auctionPerLevel = 0.1 }, true)
Costs("only what nothing else gives", { auctionOnlyAlone = true, auctionMaxPrice = 1 }, true)
Costs("bought gear lasts 4, at most 1 gold", { auctionMinLast = 4, auctionMaxPrice = 1 }, true)
ns.db.auction = true
Run(ns, "run: crafts' costs, auction house on")
Fake.level = 21
ns.db.auctionMaxPrice, ns.db.auctionMissed = 1, true
Run(ns, "run: crafts' costs, level 21, at most 1 gold, what it leaves out")
ns.db.auctionMaxPrice, ns.db.auctionPerPoint = 0, 0.05
Run(ns, "run: crafts' costs, level 21, at most 5 silver per point, what it leaves out")
-- (5 silver per level worn: the leggings at 1.5 gold, replaced at 44, are
-- left out; the crafts and the cloak, which nothing replaces (mail isn't
-- swapped out when plate opens at 40), count until the last level planned)
ns.db.auctionPerPoint, ns.db.auctionPerUse = 0, 0.05
Run(ns, "run: crafts' costs, level 21, at most 5 silver per level worn, what it leaves out")
ns.db.auctionPerUse, ns.db.auctionPerPoint = 0, 0.05
ns.db.auction = false
Run(ns, "run: crafts' costs, level 21, auction house off, 5 silver per point kept")
Fake.level = 20
-- (SkillUp without RequiredMaterials, then Auctionator gone: no cost)
Fake.SkillUp(true)
Costs("a SkillUp without RequiredMaterials", {})
Fake.SkillUp(true, true)
Auctionator, Fake.addons.Auctionator = nil, nil
Costs("Auctionator absent", {})
-- (another addon registered on TiboHub.CraftCost: its answer is the cost where
-- it has one, 3010 (1209) dearer and 3015 (1213, a material unpriced) priced;
-- where it answers nil (3013, 3014) or fails (3017) the materials' as before)
Fake.All()
Fake.Unload()
Fake.SkillUp(true, true)
ns = Load(nil)
TiboHub.Registry.Add("craftcost", { key = "CostAddon", name = "CostAddon", Api = function() return {} end,
    Recipe = function(recipe)
        if recipe == 3017 then error("CostAddon failed") end
        return ({ [3010] = 7777.4, [3015] = 2500 })[recipe]
    end })
Costs("a craft cost provider", {})
-- (a TiboHub older than this addon, without CraftCost: the materials' cost)
local craftCost = TiboHub.CraftCost
TiboHub.CraftCost = nil
Costs("a TiboHub without CraftCost", {})
TiboHub.CraftCost = craftCost

---------------------------------------------------------------- an item's level not known yet

-- (Fake.UnknownLevels: two items scored but not loaded, whose level QuestieDB
-- gives as 0 or not at all, priced over the cap per level at level 1. The
-- first route leaves them out and asks the game for them; once they load,
-- each counts at its own level: 1702 a step at 24, under the cap there; 1701
-- over the cap at 43, not now, so not listed)
Fake.All()
Fake.Unload()
Fake.UnknownLevels()
ns = Load(nil)
ns.db.auction, ns.db.auctionPerLevel, ns.db.auctionMissed = true, 0.1, true
Fake.level = 21
ns.Core.Refresh()
Pump(function() return ns.Core.status == "done" end)
Report(ns, "run: levels not known yet, the first route")
Pump()
Report(ns, "run: levels not known yet, once loaded")
Fake.level = 20

---------------------------------------------------------------- armor the class wears only from 40

-- (the plate bracers 1106 ask for level 10 and beat every other: a warrior
-- takes them at 40, not now, dropped by a boss or already in the bags)
Fake.All()
Fake.score[1106] = 20
ns = Load(nil)
Run(ns, "run: plate that asks for level 10")
table.insert(Fake.bags[0], "item:1106")
Run(ns, "run: plate that asks for level 10, in the bags")
table.remove(Fake.bags[0])
Fake.score[1106] = 3.25

---------------------------------------------------------------- gear out of the character's reach

-- (Fake.OutOfReach: at 15 the route takes the polearm at 20, and never the
-- other faction's dungeon's hood, the Skyborne's gloves nor the paladin's pauldrons)
Fake.All()
Fake.OutOfReach()
ns = Load(nil)
Fake.level = 15
Run(ns, "run: level 15, gear out of reach")
P("== dungeons", Show(ns.Sources.DungeonList()))
Fake.level = 20

---------------------------------------------------------------- an older QuestieDB

-- (before 1.1.15 it has no Quest.GetAllIds: QuestUses knows only "starts"
-- and "related", Followups nothing, and QuestUsesComplete says so)
Fake.All()
Fake.Questie(nil, true)
ns = Load(nil)
P("== TiboHub answers: QuestieDB without Quest.GetAllIds")
QuestUses()

---------------------------------------------------------------- items the game drops again

-- (the game drops 1207, which another character makes, as soon as it has said
-- it loaded it: what it told then stands, in this run and the next)
Fake.All()
Fake.Unload()
ns = Load(nil)
do
    local plain = Send
    Send = function(event, id, ...)
        plain(event, id, ...)
        if id == 1207 then Fake.Drop(id) end
    end
    for _, title in ipairs({ "as it arrives", "before the next run" }) do
        ns.Core.Refresh()
        Pump()
        Of(ns, "crafted, 1207 dropped " .. title, ns.db, { 1207 })
        P("complete", ns.Core.result.complete, "untold", ns.Core.untold)
    end
    Send = plain
end

---------------------------------------------------------------- a twink's final set

-- (Route.Set alone, a character of 12 for 19: each case's worn and candidates
-- by group; what it answers: "<level>:<group>/<slot>:<id>", its source's kind
-- and, for one worn already, "worn")
do
    local function Source(level, kind, more)
        local s = { level = level, type = kind or "dungeon" }
        for k, v in pairs(more or {}) do s[k] = v end
        return s
    end
    local function Set(title, groups, perPoint)
        for _, g in ipairs(groups) do g.tolerance = 0.15 end
        local got = {}
        for _, s in ipairs(ns.Route.Set(groups, 12, 19, nil, perPoint)) do
            got[#got + 1] = ("%d:%s/%d:%d %s %s"):format(s.level, s.group, s.slot, s.id, s.source.where or s.source.type,
                Show(s.gain)) .. (s.set and (" set %d:%d +%s"):format(s.set.id, s.set.pieces, Show(s.set.score)) or "")
        end
        P("== Route.Set, " .. title, table.concat(got, ", "))
    end
    -- (no tolerance: 10.5 beats 10; what opens at 20 is out of reach)
    Set("a little better, and one too late", { { key = "HEAD", worn = { { id = 9, score = 10 } }, candidates = {
        { id = 1, score = 10.5, sources = { Source(18) } }, { id = 2, score = 30, sources = { Source(20) } } } } })
    Set("nothing better, and an empty slot", { { key = "HEAD", worn = { { id = 9, score = 10, effect = 66 } },
        candidates = { { id = 1, score = 10, sources = { Source(5) } } } },
        { key = "NECK", worn = { { score = 0 } }, candidates = {} } })
    -- (the free source over the bought one, and of two free ones the first to open)
    Set("one item, three sources", { { key = "HEAD", worn = { { score = 0 } }, candidates = { { id = 1, score = 5,
        sources = { Source(12, "auction", { price = 100 }), Source(18), Source(15, "quest", { quest = 7 }) } } } } })
    -- (one quest gives one of its rewards)
    Set("two rewards of a quest", { { key = "HEAD", worn = { { score = 0 } }, candidates = { { id = 1, score = 5,
        sources = { Source(15, "quest", { quest = 7 }) } } } }, { key = "LEGS", worn = { { score = 0 } }, candidates = {
        { id = 2, score = 5, sources = { Source(15, "quest", { quest = 7 }) } }, { id = 3, score = 2, sources = { Source(14) } } } } })
    Set("two rings, one worn stays", { { key = "FINGER", worn = { { id = 8, score = 2 }, { id = 9, score = 20 } }, candidates = {
        { id = 1, score = 15, sources = { Source(18) } }, { id = 2, score = 12, sources = { Source(16) } } } } })
    -- (a piece the set has whatever it scores: in an empty slot before one that scores nothing either, else in
    -- the worst one's, the best of the rest in the other; or where it is worn, never taken twice)
    local function Fixed(title, first, second, candidates)
        Set(title, { { key = "TRINKET", worn = { first, second }, candidates = candidates or {},
            fixed = { { id = 7, source = Source(10, "vendor") } } } })
    end
    Fixed("a fixed trinket, an empty slot", { id = 8, score = 0 }, { score = 0 })
    Fixed("a fixed trinket, both worn", { id = 8, score = 2 }, { id = 9, score = 3 },
        { { id = 1, score = 15, sources = { Source(18) } }, { id = 2, score = 12, sources = { Source(16) } } })
    Fixed("a fixed trinket worn already", { id = 8, score = 2 }, { id = 7, score = 0 },
        { { id = 1, score = 15, sources = { Source(18) } }, { id = 7, score = 20, sources = { Source(16) } } })
    local function Hands(mainWorn, offWorn, main, off)
        return { { key = "MAINHAND", pair = "OFFHAND", worn = { mainWorn }, candidates = main },
            { key = "OFFHAND", pair = "MAINHAND", worn = { offWorn }, candidates = off } }
    end
    Set("a two-hander over both hands", Hands({ id = 8, score = 10 }, { id = 9, score = 4 },
        { { id = 1, score = 20, twoHand = true, sources = { Source(17) } } }, {}))
    Set("a two-hander that doesn't beat both", Hands({ id = 8, score = 10 }, { id = 9, score = 12 },
        { { id = 1, score = 20, twoHand = true, sources = { Source(17) } } }, {}))
    Set("both hands over a worn two-hander", Hands({ id = 8, score = 20, twoHand = true }, { score = 0 },
        { { id = 1, score = 15, sources = { Source(17) } } }, { { id = 2, score = 8, sources = { Source(14) } } }))
    Set("a cap per point", { { key = "HEAD", worn = { { score = 0 } }, candidates = {
        { id = 1, score = 10, sources = { Source(18, "auction", { price = 50000 }) } },
        { id = 2, score = 6, sources = { Source(18, "auction", { price = 600 }) } } } } }, 1000)
    -- (item sets: 11 to 14, one a group, each scoring `least` under the group's best, 21 to 24; 2 pieces add 3
    -- points, 3 more add 5; a piece worn, 11, counts)
    local function Pieces(least, more)
        local groups = {}
        for i, key in ipairs({ "HEAD", "HANDS", "LEGS", "FEET" }) do
            groups[i] = { key = key, worn = { { score = 0 } }, candidates = {
                { id = 10 + i, score = 10 - least[i], sources = { Source(12 + i, more and more[i] and "auction", more and more[i]) } },
                { id = 20 + i, score = 10, sources = { Source(12 + i) } } } }
        end
        groups.sets = { { id = 7, items = { [11] = true, [12] = true, [13] = true, [14] = true },
            bonuses = { { pieces = 2, score = 3 }, { pieces = 3, score = 5 } } } }
        return groups
    end
    Set("a set's third piece makes up for what it lacks", Pieces({ -1, -1, 4, 9 }))
    Set("...and doesn't", Pieces({ -1, -1, 6, 9 }))
    Set("two pieces that only pay together", Pieces({ 1, 1, 9, 9 }))
    Set("three, where two don't pay", Pieces({ 2, 2, 2, 9 }))
    Set("a set not worth it", Pieces({ 4, 4, 4, 4 }))
    Set("the piece worn counts", (function()
        local groups = Pieces({ 1, 1, 9, 9 })
        groups[1].worn, groups[1].candidates[1] = { { id = 11, score = 9 } }, nil
        groups[1].candidates = { { id = 21, score = 10, sources = { Source(13) } } }
        return groups
    end)())
    -- (its share of the bonus counts for the cap per point: 10.5 points at 1000 each)
    Set("a piece over the cap per point", Pieces({ 1, 1, 9, 9 }, { nil, { price = 20000 } }), 1000)
    Set("...and one within it with its share", Pieces({ 1, 1, 9, 9 }, { nil, { price = 10500 } }), 1000)
    -- (one quest gives both: only one of them)
    Set("two pieces of one quest", (function()
        local groups = Pieces({ 1, 1, 9, 9 })
        for i = 1, 2 do groups[i].candidates[1].sources = { Source(15, "quest", { quest = 7 }) } end
        return groups
    end)())
    -- (two fixed ones: one worn, in its slot, the other in what is left)
    Set("two fixed trinkets", { { key = "TRINKET", worn = { { id = 8, score = 2 }, { id = 7, score = 0 } }, candidates = {
        { id = 1, score = 15, sources = { Source(18) } } }, fixed = { { id = 6, source = Source(10, "craft") }, { id = 7, source = Source(10, "vendor") } } } })

    -- (what else could go in each slot, and the player's picks: each piece still to get, what it is there for, and its
    -- alternatives with what they change, "easier" or "cheaper", and "back" for the set's own)
    local function Others(title, groups, swaps, perPoint)
        for _, g in ipairs(groups) do g.tolerance = 0 end
        P("== alternatives, " .. title)
        for _, s in ipairs(ns.Route.Set(groups, 12, 19, nil, perPoint, swaps)) do
            local text = {}
            for i, a in ipairs(s.alternatives or {}) do
                text[i] = ("%s %s%s%s"):format(ns.Route.Key(a), Show(a.diff), a.easier and " " .. a.easier or "", a.original and " back" or "")
            end
            P(("  %s/%d %s %s%s%s%s"):format(s.group, s.slot, ns.Route.Key(s), Show(s.score), s.hard and " hard" or "",
                s.instead and " for " .. s.instead.id or "", s.set and " set " .. s.set.pieces or ""), table.concat(text, ", "))
        end
    end
    local function Head(worn, extra)
        local list = { { id = 1, score = 10, sources = { Source(1, "quest", { needs = { 356, 1 } }) } },
            { id = 2, score = 9, sources = { Source(18, "dungeon", { chance = 1 }) } },
            { id = 3, score = 8, sources = { Source(18, "vendor", { kind = "reputation" }) } },
            { id = 4, score = 7, sources = { Source(18, "dungeon", { chance = 30 }) } },
            { id = 5, suffix = 11, score = 6, sources = { Source(18, "auction", { price = 500 }) } } }
        for _, c in ipairs(extra or {}) do list[#list + 1] = c end
        return { { key = "HEAD", worn = { worn or { score = 0 } }, candidates = list } }
    end
    Others("a hard piece: the next best, and the best easier one", Head())
    Others("only what beats the one worn", Head({ id = 9, score = 8.5 }))
    Others("the worn one the best", Head({ id = 9, score = 20 }))
    Others("the worn one the second best", Head({ id = 9, score = 9.5 }))
    Others("...picked, and the way back", Head({ id = 9, score = 9.5 }), { ["HEAD:1"] = "9" })
    Others("...with a random suffix", Head({ id = 9, suffixes = { 12 }, score = 9.5 }), { ["HEAD:1"] = "9:12" })
    Others("the player's pick, and the way back", Head(), { ["HEAD:1"] = "4" })
    Others("...with a random suffix", Head(), { ["HEAD:1"] = "5:11" })
    Others("...worn since", Head({ id = 4, score = 7 }), { ["HEAD:1"] = "4" })
    Others("...that can't be had any more", Head(), { ["HEAD:1"] = "77" })
    Others("...instead of one the player has", Head(nil, { { id = 6, score = 11, sources = { Source(12, "owned", { owned = true }) } } }),
        { ["HEAD:6"] = "4" })
    Others("one in the bags", Head({ id = 9, score = 7.5 }, { { id = 6, score = 11, sources = { Source(12, "owned", { owned = true }) } } }))
    Others("...instead of the one worn, the best", Head({ id = 9, score = 20 }), { ["HEAD:9"] = "4" })
    local function Rings()
        return { { key = "FINGER", worn = { { id = 8, score = 10 }, { id = 9, score = 8 } }, candidates = {
            { id = 1, score = 7, sources = { Source(15) } }, { id = 2, score = 6, sources = { Source(15) } } } } }
    end
    Others("two rings worn, both the best", Rings())
    Others("...another instead of the better one", Rings(), { ["FINGER:8"] = "1" })
    Others("...instead of one the set doesn't have", Head(), { ["HEAD:2"] = "4" })
    -- (dear: half the price or less and a gold saved; not a few silver)
    local function Dear(price, other)
        return { { key = "HEAD", worn = { { score = 0 } }, candidates = { { id = 1, score = 10, sources = { Source(18, "auction", { price = price }) } },
            { id = 2, score = 9, sources = { Source(18, "auction", { price = price - 1 }) } },
            { id = 3, score = 8, sources = { Source(18, "auction", { price = price }) } },
            { id = 4, score = 7, sources = { Source(18, "auction", { price = other }) } } } } }
    end
    Others("a dear piece", Dear(50000, 20000))
    Others("...a few silver", Dear(5000, 200))
    Others("...over the cap per point", Dear(50000, 20000), nil, 2000)
    -- (the other rewards of the quest the piece comes from are no alternative; two rings share theirs)
    Others("one quest, and two rings", { { key = "FINGER", worn = { { score = 0 }, { score = 0 } }, candidates = {
        { id = 1, score = 10, sources = { Source(15, "quest", { quest = 7 }) } }, { id = 2, score = 9, sources = { Source(15, "quest", { quest = 7 }) } },
        { id = 3, score = 8, sources = { Source(15) } }, { id = 4, score = 7, sources = { Source(15) } } } } })
    Others("one ring for another", { { key = "FINGER", worn = { { score = 0 }, { score = 0 } }, candidates = {
        { id = 1, score = 10, sources = { Source(15) } }, { id = 2, score = 9, sources = { Source(15) } },
        { id = 3, score = 8, sources = { Source(15) } }, { id = 4, score = 7, sources = { Source(15) } } } } }, { ["FINGER:1"] = "4" })
    -- (a piece of a set: what it loses counts the bonus; without it the others are chosen again)
    Others("a set's pieces", Pieces({ 1, 1, 9, 9 }))
    Others("...one of them swapped", Pieces({ 1, 1, 9, 9 }), { ["HEAD:11"] = "21" })
    -- (a two-hander's are two-handers; a one-hander's, what goes with the other hand)
    Others("weapons", Hands({ id = 8, score = 10 }, { id = 9, score = 4 }, { { id = 1, score = 20, twoHand = true, sources = { Source(17) } },
        { id = 2, score = 18, twoHand = true, sources = { Source(17) } }, { id = 3, score = 15, sources = { Source(17) } } }, {}))
    -- (a fixed one, for what scores; and back)
    local function Trinkets()
        return { { key = "TRINKET", worn = { { score = 0 }, { score = 0 } }, candidates = { { id = 1, score = 2, sources = { Source(18) } } },
            fixed = { { id = 6, source = Source(10, "craft") }, { id = 7, source = Source(10, "vendor") } } } }
    end
    Others("fixed trinkets", Trinkets())
    Others("...one of them swapped", Trinkets(), { ["TRINKET:6"] = "1" })
end

-- (whole runs, at 20 for 29: one spec, both by their mean, each its own; then
-- with what the character owns alone, the bag's bracers with the best enchant
-- on them already and the leggings with another. For 19, passed already,
-- the route to the cap again)
Fake.All()
Fake.Unload()
Fake.SkillUp(true, true)
Fake.Enchants()
ns = Load(nil)
do
    P("== twink", tostring(ns.Core.Twink()))
    ns.Core.SetTwink(29)
    P("== twink", tostring(ns.Core.Twink()))
    -- (kept for the session once read: they only count once the weights of 29 are others, below)
    Fake.stats = { [1006] = { ITEM_MOD_STAMINA_SHORT = 2 }, [1201] = { ITEM_MOD_STAMINA_SHORT = 1 },
        [1101] = { ITEM_MOD_STRENGTH_SHORT = 5, ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 12 } }
    Run(ns, "run: a twink of 29 at 20")
    P("== its list, by level")
    for _, line in ipairs((ns.View.Lines(ns.Core.result.steps, { view = "level", range = "all", level = 20, folded = {} }))) do
        P(line.header and (line.title .. " " .. line.count) or line.enchant and ("    enchant " .. line.enchant.spell)
            or ("  " .. line.step.id))
    end
    -- (at 29 stamina weighs 2, not 0.5, and the hammer's DPS 0.5: the ring gains 3 points, the belt of 4.5 points 1.5
    -- and the hammer 6; and a set whose third piece, that belt, adds 5 to the 2 of the first two, more than the 3 it
    -- lacks to the best one)
    local data = ns.SetData
    Fake.weightsAt[29] = { str = 1, sta = 2, crit = 12.25, dps = 0.5 }
    Run(ns, "run: a twink of 29 at 20, by the weights of 29")
    ns.SetData = { [7] = { items = { 1006, 1104, 1201 }, bonuses = { { 2, { sta = 1 } }, { 3, { str = 5 } } } },
        [8] = { items = { 1209, 1211 }, bonuses = { { 2, { fishing = 5 } } } } }
    Run(ns, "run: ...with an item set")
    ns.db.multiSpec, ns.db.specMix = true, "average"
    for _, line in ipairs(ns.Core.Lines()) do ns.Core.SelectLine(line.key, true) end
    Run(ns, "run: ...two specs by their mean")
    Fake.weightsAt, ns.SetData = {}, data
    Run(ns, "run: a twink of 29 at 20, two specs by their mean")
    ns.db.specMix = "each"
    Run(ns, "run: a twink of 29 at 20, two specs, each its own")
    ns.db.multiSpec = false
    local bags = Fake.bags[0]
    Fake.bags[0] = { (bags[1]:gsub("^item:1402:", "item:1402:15")), "item:1502:66", "item:274445" }
    ns.db.quests, ns.db.dungeons, ns.db.crafting = false, false, false
    ns.Core.SelectLine(ns.Core.Lines()[1].key, true)
    Run(ns, "run: a twink of 29 at 20, of what it owns")
    Fake.bags[0] = bags
    ns.Core.SetTwink(19)
    P("== twink of 19 at 20", tostring(ns.Core.Twink()))
    ns.Core.SetTwink(nil)

    -- (two enchants worth the same: the one with a price, or the one on the piece already)
    Fake.ENCHANT_SCORE[7418] = Fake.ENCHANT_SCORE[7457]
    for _, on in ipairs({ 0, 41 }) do
        local step = { id = 1502, group = "WRIST", source = { type = "owned", effect = on } }
        ns.Enchants.Attach({ step }, { { spec = "Arms", setup = "twohand", label = "Arms" } }, 19)
        P("== equal enchants, " .. on .. " on it", step.enchant.spell, tostring(step.enchant.done), step.enchant.more[1].spell)
    end

    -- (a kit that asks for more than the twink's level: another character puts it on, so it is hard to get)
    do
        local arcanum = Fake.ENCHANT_SCORE[15389]
        Fake.ENCHANT_SCORE[15389] = nil
        local step = { id = 1402, group = "LEGS", source = { type = "owned" } }
        ns.Enchants.Attach({ step }, { { spec = "Arms", setup = "twohand", label = "Arms" } }, 19)
        local e = step.enchant
        P("== a kit above the level", e.spell, tostring(e.above), tostring(e.hard), "or", e.more[1].spell,
            tostring(e.more[1].above), tostring(e.more[1].easier))
        Fake.ENCHANT_SCORE[15389] = arcanum
    end

    -- (arcanums: the quest that gives the best one, and of the next best the last makes way for the best that no
    -- quest gives; without a quest addon the arcanum still counts, its quest untold)
    for spell, score in pairs({ [15391] = 3.9, [15397] = 3.8, [15400] = 3.7, [15402] = 3.6 }) do
        Fake.ENCHANT_SCORE[spell] = score
    end
    local Get = ns.QuestSource.Get
    for _, told in ipairs({ true, false }) do
        if not told then ns.QuestSource.Get = function() end end
        local step = { id = 1402, group = "LEGS", source = { type = "owned" } }
        ns.Enchants.Attach({ step }, { { spec = "Arms", setup = "twohand", label = "Arms" } }, 29)
        local e, more = step.enchant, {}
        for i, m in ipairs(e.more) do more[i] = m.spell end
        P("== arcanums", e.spell, e.item, tostring(e.quest.name), tostring(e.quest.level), tostring(e.price),
            "then", table.concat(more, " "))
    end
    ns.QuestSource.Get = Get
    -- (the player's pick instead of the best one: it is there first, to go back to; on the piece already, the best one stays)
    for _, on in ipairs({ 0, 1503 }) do
        local step = { id = 1402, group = "LEGS", source = { type = "owned", effect = on } }
        ns.Enchants.Attach({ step }, { { spec = "Arms", setup = "twohand", label = "Arms" } }, 29, { ["LEGS:enchant:15389"] = 2833 })
        local more = {}
        for i, m in ipairs(step.enchant.more) do more[i] = m.spell .. " " .. Show(m.diff) .. (m.original and " back" or "") end
        P("== the enchant picked, " .. on .. " on it", step.enchant.spell, tostring(step.enchant.instead), table.concat(more, ", "))
    end
    for _, spell in ipairs({ 15391, 15397, 15400, 15402 }) do Fake.ENCHANT_SCORE[spell] = nil end

    -- (a vendor's piece that binds and asks for no level, of item level 60: from 55)
    Fake.ITEMS[1303][3], Fake.ITEMS[1303][8] = 0, 60
    ns = Load(nil)
    ns.db.vendors, ns.db.vendorReputation = true, true
    for _, s in ipairs(ns.Sources.Of(1303, 0, { faction = "A", raceMask = 1, classMask = 1, level = 20 }, ns.db)) do
        P("== a vendor's piece with no level", s.type, s.kind, s.level)
    end
end

-- (a session that starts with the scores kept and none of the items loaded, as
-- the game drops each again once it has told of it: the weights of 29 count all the same)
Fake.All()
Fake.Unload()
Fake.SkillUp(true, true)
Fake.Enchants()
ns = Load(nil)
do
    local function Pieces(title)
        ns.Core.Refresh()
        Pump()
        P("== " .. title, ns.Core.result.complete)
        for _, s in ipairs(ns.Core.result.steps) do P("  " .. s.id, Fixed(s.score, 2)) end
    end
    Fake.stats = { [1006] = { ITEM_MOD_STAMINA_SHORT = 2 }, [1201] = { ITEM_MOD_STAMINA_SHORT = 1 },
        [1101] = { ITEM_MOD_STRENGTH_SHORT = 5, ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 12 } }
    ns.Core.SetTwink(29)
    Fake.weightsAt[29] = { str = 1, sta = 2, crit = 12.25, dps = 0.5 }
    Pieces("a twink of 29 at 20, its items loaded")
    ns = Load(TiboGearRouteDB)
    for id in pairs(Fake.stats) do Fake.Drop(id) end
    local plain = Send
    Send = function(event, id, ...)
        plain(event, id, ...)
        if Fake.stats[id] then Fake.Drop(id) end
    end
    Pieces("a twink of 29 at 20, its items not loaded")
    Send = plain
    -- (leaned to Stamina: in the PvP build it weighs as much as strength; at 29 a fifth of it. The enchants that give it too)
    Fake.weightsAt[29] = { str = 1, sta = 0.2, crit = 12.25, dps = 0.5 }
    Fake.BiS(9)
    for _, lean in ipairs({ "damage", "balanced", "stamina" }) do
        ns.Core.SetLean(lean)
        P("== leaned to " .. lean, ns.Core.Lean(), Fixed(ns.Twink.Stamina(ns.Core.Lines()[1], 29), 2))
        Pieces("a twink of 29 at 20, " .. lean)
        for _, s in ipairs(ns.Core.result.steps) do
            if s.enchant then P("  enchant " .. s.id, s.enchant.spell, Fixed(s.enchant.score, 2)) end
        end
    end
    -- (a caster's: by spell power, its attributes weighing next to nothing at that level)
    ns.Core.SetLean("balanced")
    local pvp = Fake.pvpWeights
    Fake.weightsAt[29], Fake.pvpWeights = { int = 0.1, splpwr = 1, sta = 0.2 }, { int = 0.5, splpwr = 1, sta = 1 }
    P("== a caster leaned", Fixed(ns.Twink.Stamina(ns.Core.Lines()[1], 29), 2))
    Fake.pvpWeights = pvp
    ns.Core.SetLean(nil)
    Fake.weightsAt, Fake.stats = {}, {}
end

---------------------------------------------------------------- what asks for more than the last level planned

-- (Fake.HighLevels: for a twink of 29, the ring of 44 is never asked of the
-- game nor scored; the two QuestieDB gives too high a level are, and make the
-- set. With the plan to the cap again, the first is too)
Fake.All()
Fake.Unload()
Fake.HighLevels()
ns = Load(nil)
ns.db.auction = true
do
    local function Rings(title)
        P("== " .. title, "to " .. ns.Core.result.maxLevel, "complete", ns.Core.result.complete)
        for _, id in ipairs({ 1801, 1802, 270001 }) do P("  asked", id, Fake.asks[id], "loaded", Fake.loaded(id)) end
        for _, s in ipairs(ns.Core.result.steps) do
            if s.group == "FINGER" then P("  step " .. s.id .. " at " .. s.level) end
        end
    end
    for _, twink in ipairs({ 29, false }) do
        ns.Core.SetTwink(twink or nil)
        ns.Core.Refresh()
        Pump()
        Rings("planned")
    end
    -- (a new session: the scores are the saved ones, so the first route goes by QuestieDB's levels; the game's,
    -- once told, have it worked out again. Without 1601, which never loads: waiting for it ends in another route too)
    Fake.score[1601] = nil
    Fake.HighLevelsAgain()
    ns = Load(TiboGearRouteDB)
    ns.UI.IsShown = function() return true end
    ns.Core.Refresh()
    Pump(function() return ns.Core.status == "done" end)
    Rings("saved scores, the first route")
    Pump()
    Rings("...once the game told the levels")
    -- (another session: it kept them, so its first route has them and is the only one)
    Fake.HighLevelsAgain()
    ns = Load(TiboGearRouteDB)
    ns.UI.IsShown = function() return true end
    local runs, Refresh = 0, ns.Core.Refresh
    ns.Core.Refresh = function(...) runs = runs + 1 return Refresh(...) end
    ns.Core.Refresh()
    Pump(function() return ns.Core.status == "done" end)
    Rings("the levels kept, the first route")
    Pump()
    Rings("...once the game told them again")
    P("  runs", runs)
end

---------------------------------------------------------------- what takes a profession the character lacks

-- (Fake.Professions: a twink of 29 has the hat, the chest, the gloves and the legs, each but the last with what it
-- needs, not what asks for more than 225 nor what the class can't wield; the route to the cap has none of them)
Fake.All()
Fake.Unload()
Fake.SkillUp(true, true)
local skillData = Fake.Professions()
ns = Load(nil)
ns.SkillData, ns.db.auction = skillData, true
for _, case in ipairs({ { 29, "known" }, { 29, "anyone" }, { 29, "mine" }, { nil, "anyone" } }) do
    ns.Core.SetTwink(case[1])
    ns.db.craftBy = case[2]
    ns.Core.Refresh()
    Pump()
    P("== what takes a profession, to " .. ns.Core.result.maxLevel, "crafted by " .. ns.db.craftBy, "complete", ns.Core.result.complete)
    for _, s in ipairs(ns.Core.result.steps) do
        if s.id >= 1951 and s.id <= 1957 then
            P("  " .. s.id, s.group, "at " .. s.level, s.source.type, Show(s.source.needs), "learn", s.source.learn, "age", s.source.age)
        end
    end
end
Errors()

---------------------------------------------------------------- a twink of 19's trinkets, and a pick of the player's

-- (Fake.Trinket: Engineering's trinket, for its use, bought or crafted, needing the skill; not for a twink of 29. A
-- drop's chance is told only to a twink. And a pick kept for the character, through a whole run and taken back)
Fake.All()
Fake.Unload()
Fake.SkillUp(true, true)
Fake.Trinket()
Fake.level = 12
ns = Load(nil)
ns.db.auction, ns.db.craftBy = true, "anyone"
do
    local function Trinkets(title)
        ns.Core.Refresh()
        Pump()
        P("== " .. title, "complete", ns.Core.result.complete)
        for _, s in ipairs(ns.Core.result.steps) do
            local others = {}
            for i, a in ipairs(s.alternatives or {}) do others[i] = ns.Route.Key(a) .. (a.original and " back" or "") end
            P("  " .. s.group, ns.Route.Key(s), s.source.type, Show(s.source.price), Show(s.source.needs), "chance", Show(s.source.chance),
                s.fixed and "fixed" or "", s.instead and "for " .. s.instead.id or "", "or " .. table.concat(others, ", "))
        end
    end
    ns.Core.SetTwink(19)
    Trinkets("a twink of 19 at 12")
    ns.Core.Swap("TRINKET:4381", "1958")
    for _, s in ipairs(ns.Core.result.steps) do
        if s.group == "CHEST" and s.alternatives then ns.Core.Swap(ns.Route.Place(s.group, s), ns.Route.Key(s.alternatives[1])) end
    end
    Trinkets("...with picks of the player's")
    for place in pairs(ns.Core.Swaps()) do ns.Core.Swap(place, nil) end
    ns.db.crafting, ns.db.auction = false, false
    Trinkets("...nowhere to get the trinket")
    ns.db.crafting, ns.db.auction = true, true
    ns.Core.SetTwink(29)
    Trinkets("a twink of 29 at 12")
end
Fake.level = 20
Errors()

---------------------------------------------------------------- open-world drops

Fake.All()
Fake.Unload()
Fake.WorldDrops()
ns = Load(nil)
do
    local function Drops(title, player, change)
        local db = setmetatable(change or {}, { __index = ns.db })
        ns.Sources.StartRun()
        P("== drops: " .. title)
        for _, id in ipairs({ 1821, 1822, 1823, 1824, 1825, 282283 }) do
            P("  " .. id, ns.Sources.Any(id), Show((ns.Sources.Of(id, Fake.ITEMS[id][3], player, db))))
        end
    end
    local ally, horde = { faction = "A", raceMask = 1, classMask = 1, level = 20 }, { faction = "H", raceMask = 2, classMask = 1, level = 20 }
    Run(ns, "run: open-world drops")
    Drops("the Alliance", ally)
    Drops("with the auction house, from the creature's level", ally, { auction = true, dungeonBelow = 0 })
    Drops("off", ally, { worldDrops = false })
    ns.Sources.Forget()
    Drops("the Horde", horde)
    ns.Sources.Forget()
    for _, s in ipairs({ { type = "drop", rank = 1 }, { type = "drop", rank = 2 }, { type = "drop", rank = 1, tokenPrice = 5 } }) do
        P("  effort", ns.Route.Effort(s))
    end
    -- (a relic with no score takes the empty slot, for a twink)
    ns.Core.SetTwink(29)
    Run(ns, "run: a twink of 29 with open-world drops and a relic")
    ns.Core.SetTwink(nil)
end
Errors()

io.write(table.concat(out, "\n"), "\n")
